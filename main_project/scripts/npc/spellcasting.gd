extends RefCounted
## One tactical opportunity at a time. MAGIC owns cast phases/payment/delivery.
const Data = preload("res://scripts/data/npc_spellcasting.gd")
const Contact = preload("res://scripts/combat/magic_contact_world.gd")
const Choice = preload("res://scripts/rule/npc_spell_choice.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
var _core: WeakRef
var _provider: WeakRef
var _scope := ""
var _bindings := {} # Immutable current resident assignment only.
var _policies := {}
var _purposes := {}
var _states := {} # Current fractional cadence; intent exists only until release.
var _packet := {}
var _operation := {} # Unfinished roster/index only until this interval settles.
var _decision := {} # One selected opportunity/result needed for technical retry.
var _claims := {} # Only this interval's spell choices, including failed starts.
var _calling_actor := ""
var _calling_action := ""
var _busy := false
var _hold := 0
var measure_updates := false # Opt-in DEV timing; latest interval only, never SAVE.
var compare_actors: Array[String] = [] # Isolated DEV pairing, never enabled for ordinary timings.
var update_measurements := {}
var _queries := {} # DEV only, reset for each measured actor.
var last_result := {}
var faults := {} # Isolated verification only; no content or SAVE interface.
var persistence: RefCounted
var _cancellation := {} # Synchronous permission only; no completed cancellation history.
func cancellation_current(scope: String, actor: String, cast_id: String) -> bool:
	return scope == _scope and _cancellation == {"actor":actor,"cast":cast_id}
func cancel_unreleased_to(owner: Object, actor: String, target: String) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	var magic: RefCounted = c.timed_effects.utility
	var social: bool = magic.social_current(magic._social) and magic._social.get("target") == actor and magic._social.get("caster") == target
	if owner != c.sensing or not (social or c.sensing.language_cancellation_current(actor,target)): return fail("unauthorized_relationship_cancellation")
	var intent: Dictionary = _states.get(actor,{}).get("intent",{})
	if intent.is_empty() or intent.get("target") != target: return {"ok":true,"cancelled":false}
	var cast_id: String = intent.get("cast","")
	_cancellation = {"actor":actor,"cast":cast_id}
	var result: Dictionary = c.casting.interrupt_unreleased(self,_scope,actor,cast_id)
	_cancellation.clear()
	if result.ok and _states.has(actor): _states[actor].intent.clear()
	return result
func _init(core: RefCounted) -> void:
	_core = weakref(core)
	persistence = preload("res://scripts/npc/spellcasting_native.gd").new(self)
	core.casting.started.connect(_started)
	core.casting.released.connect(_released)
func fail(kind: String, reason := "") -> Dictionary: return {"ok":false,"kind":kind,"reason":reason}
func service_binding() -> Dictionary:
	return {"role":"npc-spellcasting","owner":"NPC","lifetime":"session","ready":true,"required":true,"provider":self,"random_purposes":["npc-tactics","combat"]}
func bind(scope: String, services: Array) -> Dictionary:
	if _scope != scope: retire_scope(_scope)
	_scope = scope; _provider = null
	var c: RefCounted = _core.get_ref()
	var selected: Array = services.filter(func(s: Dictionary): return s.get("npc_spellcasting",false))
	if selected.is_empty() or c.magic.definitions == null: return {"ok":true,"available":false}
	if selected.size() != 1 or selected[0].get("provider") != c.provider or selected[0].get("owner") != "NPC" or selected[0].get("lifetime") != "session" or selected[0].get("ready") != true or not c.combat.available(): return fail("invalid_npc_spellcasting_context")
	_provider = weakref(c.provider)
	# Native MAGIC discards unpaid wind-up. Its old uncast preparation must not
	# become an implicit new tactical attempt after hydration.
	for actor: String in _states:
		if c.casting.readied(actor) and not c.casting.casting(actor): c.casting.cancel(scope,actor,c.casting.ready_context(scope,actor))
	return {"ok":true,"available":true}
func available() -> bool: return _provider != null and _provider.get_ref() == _core.get_ref().provider
func native_capture() -> Dictionary:
	if _busy or not _operation.is_empty() or not _decision.is_empty(): return fail("unsettled_npc_spellcasting")
	return {"ok":true,"payload":persistence.capture_state()}
func current() -> bool:
	var c: RefCounted = _core.get_ref()
	return available() and _scope == c.snapshot().session and c.snapshot().ready and not c.busy()
func authorized(actor: String, action: String) -> bool:
	return current() and _calling_actor == actor and _calling_action == action
func _call_magic(action: String, actor: String, args: Array) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	_calling_actor = actor; _calling_action = action
	var value: Dictionary
	match action:
		"grant": value = c.magic.initialize_npc(self,_scope,actor,args[0])
		"retire": value = c.magic.release_npc(self,_scope,actor)
		"ready": value = c.casting.ready(self,args[0],args[1],args[2])
		"attempt": value = c.casting.attempt(self,args[0])
		_: value = fail("unsupported_npc_magic_request")
	_calling_actor = ""; _calling_action = ""
	return value
func _policy(id: String) -> Dictionary:
	if not _policies.has(id):
		var read: Dictionary = _core.get_ref().magic.definitions.query(Data.DOMAIN,"profiles",id)
		if not read.ok or read.record.value.kind != "tactics": return fail("npc_casting_policy_unavailable")
		_policies[id] = read.record.value
	return {"ok":true,"value":_policies[id]}
func _purpose(spell: String) -> Dictionary:
	if not _purposes.has(spell):
		var read: Dictionary = _core.get_ref().magic.definitions.query(Data.DOMAIN,"profiles",spell)
		if not read.ok or read.record.value.kind != "spell": return fail("npc_spell_purpose_unavailable")
		_purposes[spell] = read.record.value
	return {"ok":true,"value":_purposes[spell]}
## Rest can settle and SAVE before the first eligible AI interval. Materialize
## actual assigned spells and their zero phase together, without a decision.
func prepare_ambient(owner: Object, actor: String) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if owner != c.enemies.ambient or owner._pending.get("actor") != actor or not c.rest.encounter_current(owner,owner._pending.batch):
		return fail("stale_ambient_grant")
	return _prepare_grant(actor)

## Only the unpublished candidate for this covered return. NPC rolls back
## the book and cadence with its resident if a later assignment fails.
func prepare_return(owner: Object, ticket: Dictionary, actor: String) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if owner != c.world.population or not c.crossing_current(ticket) or not c.visit_entry_current(c.provider,ticket) or owner._entry != ticket or owner._work.get("actor") != actor:
		return fail("stale_population_grant")
	return _prepare_grant(actor)

func _prepare_grant(actor: String) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	var read: Dictionary = c.enemies.spell_assignment(_scope,actor)
	if not read.ok: return read
	if read.spells.is_empty() or read.policy == "none": return {"ok":true}
	if not current() or _busy or not _operation.is_empty(): return fail("unavailable_ambient_grant")
	_bindings[actor] = read
	var bound := _binding(actor)
	return {"ok":true} if bound.ok else bound

func _binding(actor: String) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if not _bindings.has(actor):
		var read: Dictionary = c.enemies.spell_assignment(_scope,actor)
		if not read.ok: return read
		_bindings[actor] = read
	var b: Dictionary = _bindings[actor]
	if b.policy == "none": return {"ok":true,"enabled":false}
	var policy := _policy(b.policy)
	if not policy.ok: return policy
	if not c.magic.initialized(_scope,actor):
		var grants := []
		for spell: String in b.spells: grants.append({"spell":spell,"source":"enemy-ai","protected":true})
		var granted := _call_magic("grant",actor,[grants])
		if not granted.ok: return granted
	if not _states.has(actor): _states[actor] = {"phase_ns":0,"policy":b.policy,"signature":Hash.digest(policy.value),"intent":{},"progressed":-1,"offsets":[],"offset_index":0}
	return {"ok":true,"enabled":true,"binding":b,"policy":policy.value}
func updates_covered_by(selected: Dictionary) -> bool:
	if get_script().resource_path != "res://scripts/npc/spellcasting.gd": return false
	if not _decision.is_empty() and not selected.has(_decision.actor): return false
	if _states.is_empty(): return true
	# Custom casting reads may call out even for already selected actors.
	var casting: RefCounted = _core.get_ref().casting
	return casting != null and casting.get_script() != null and casting.get_script().resource_path == "res://scripts/magic/casting.gd" and selected.has_all(_states.keys())
func required_updates() -> Array:
	var result := []
	for actor: String in _states:
		if not _states[actor].intent.is_empty() or _core.get_ref().casting.casting(actor): result.append(actor)
	if not _decision.is_empty() and _decision.actor not in result: result.append(_decision.actor)
	return result
func blocks_melee(actor: String, packet: Dictionary) -> bool:
	if packet.is_empty() or packet != _packet: return false
	if _states.has(actor) and "melee" not in _policies[_states[actor].policy].order: return true
	return _claims.has(actor)
func movement_permission(actor: String) -> Dictionary:
	if _states.has(actor) and (_core.get_ref().casting.casting(actor) or _states[actor].intent.get("kind") == "bow"): return _policies[_states[actor].policy].movement.duplicate()
	return {"mode":"free","multiplier":1.0}
func admit_cast(owner: Object, request: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	var actor: String = request.actor
	if owner != c.casting or not authorized(actor,"attempt") or _decision.get("request") != request or not _states.has(actor):
		return fail("stale_cast_request")
	var p: Dictionary = _policies[_states[actor].policy]
	if _decision.chosen.category in p.get("melee_cooldown",[]):
		var started: Dictionary = c.combat.start_spell_cooldown(self,actor,_packet,_decision.offset_ns)
		if not started.ok: return started
	return {"ok":true,"offset":{"interval":_packet.interval,"offset_ns":_decision.offset_ns}}
func _started(event: Dictionary) -> void:
	if event.session != _scope or not authorized(event.actor,"attempt") or _decision.get("request") != event.request or not _states.has(event.actor): return
	_states[event.actor].intent.cast = event.cast
	_decision["started"] = event.cast
func _released(event: Dictionary) -> void:
	if event.session == _scope and _states.get(event.actor,{}).get("intent",{}).get("cast") == event.cast: _states[event.actor].intent.clear()
func _draw(purpose: String, bound: int) -> Dictionary:
	var lease: Dictionary = _core.get_ref().randomness.source(_scope,self,purpose)
	return lease.source.bounded(bound) if lease.ok else lease
static func facing(pose: Dictionary, target: Vector3, degrees: float) -> bool:
	var delta := Vector3(target.x-pose.position.x,0,target.z-pose.position.z)
	return delta.length_squared() < 0.00000001 or pose.forward.dot(delta.normalized()) > cos(deg_to_rad(degrees))
## Predicted and current sweeps may diverge. Either can contain blockers.
static func _crosses_lane(pose: Dictionary, origin: Vector3, end: Vector3, current: Vector3, lead: bool, radius: float) -> bool:
	if Contact.capsule_fraction(origin,end,pose,radius) <= 1.0: return true
	return lead and Contact.capsule_fraction(origin,current,pose,radius) <= 1.0

func _aim(actor: String, target: String, category: String, spell: Dictionary, policy: Dictionary) -> Dictionary:
	return _check_aim(actor,target,category,spell,policy,false)

func _check_aim(actor: String, target: String, category: String, spell: Dictionary, policy: Dictionary, grouped: bool, prepared: Dictionary = {}, defer_contact := false) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	var world: RefCounted = c.casting.world
	var narrow: bool = world.has_method("prepared_tactical_queries") and world.prepared_tactical_queries() == true
	var ctx: Dictionary
	if grouped and category == "self" and prepared.has("touch"):
		if not _queries.is_empty(): _queries.touch_for_self = true
		ctx = prepared.touch
	else:
		ctx = world.target_context(actor,target) if narrow else world.context()
	if not ctx.ok: return ctx
	if not ctx.poses.has(actor) or not ctx.poses.has(target): return {"ok":true,"eligible":false}
	var own: Dictionary = ctx.poses[actor]; var victim: Dictionary = ctx.poses[target]
	if category == "self": return {"ok":true,"eligible":true,"aim":{"origin":own.eye,"direction":own.forward}}
	if grouped: prepared.erase("touch") # Another lane may invoke perception again.
	var sight: Dictionary = c.sensing.spell_observation(_scope,actor,target)
	if not sight.ok or not sight.eligible: return sight
	# Perception can call providers. No earlier physical grant crosses that
	# boundary; reread both current bodies before range/facing and release aim.
	if narrow:
		ctx = world.target_context(actor,target)
		if not ctx.ok: return ctx
		if not ctx.poses.has(actor) or not ctx.poses.has(target): return {"ok":true,"eligible":false}
		own = ctx.poses[actor]; victim = ctx.poses[target]
	var distance: float = own.position.distance_to(victim.position)
	var ranged: bool = category in ["ranged","bow"]
	var lane: Dictionary = policy.bow if category == "bow" else policy.ranged
	if ranged and (distance <= float(lane.minimum) or distance >= float(lane.maximum)): return {"ok":true,"eligible":false}
	if not facing(own,victim.position,float(lane.yaw if ranged else policy.close.yaw)): return {"ok":true,"eligible":false}
	if narrow and ranged:
		# Full current blockers are required only for a range/facing-qualified
		# lane. The stock batch is synchronous and never retained by tactics.
		ctx = world.context()
		if not ctx.ok: return ctx
		if not ctx.poses.has(actor) or not ctx.poses.has(target): return {"ok":true,"eligible":false}
		own = ctx.poses[actor]; victim = ctx.poses[target]
		distance = own.position.distance_to(victim.position)
		if distance <= float(lane.minimum) or distance >= float(lane.maximum) or not facing(own,victim.position,float(lane.yaw)): return {"ok":true,"eligible":false}
	var point: Vector3 = victim.position
	var flight: Dictionary = spell if category == "bow" else (c.casting.delivery_policy(spell.delivery_id) if spell.has("delivery_id") else c.casting.delivery_policy())
	if flight.is_empty(): return fail("npc_delivery_policy_unavailable")
	if category!="bow" and spell.has("delivery_id"):
		var allowed: Dictionary = world.potential(ctx,actor,target,spell,flight)
		if not allowed.ok or not allowed.eligible: return allowed
	if ranged and c.sensing.enhanced and policy.lead.enabled and sight.velocity.length() <= float(policy.lead.speed):
		var seconds: float = c.sensing.intercept_seconds(point-own.eye,sight.velocity,float(flight.speed))
		if seconds > 0 and seconds <= float(policy.lead.seconds) and (sight.velocity*seconds).length() <= float(policy.lead.distance): point += sight.velocity*seconds
	var direction: Vector3 = (point-own.eye).normalized()
	if direction.length_squared() < 0.9: return {"ok":true,"eligible":false}
	var aim := {"origin":own.eye,"direction":direction}
	if category == "close":
		# MAGIC's immediately following contact must include this actor.
		# Nothing from the earlier selection or wind-up counts as contact.
		var review_area: bool = spell.target=="area-self" and spell.has("delivery_id") and c.casting.custom_delivery(spell.delivery_id) and policy.ally_risk!="ignore"
		if defer_contact and not review_area and spell.target in ["touch","area-self"]:
			return {"ok":true,"eligible":true,"aim":aim,"required_target":target}
		var contact: Dictionary
		if grouped and spell.target == "touch":
			contact = world.tactical_touch(actor,spell,aim,flight,prepared)
		else:
			# A custom perception or pose callback may have rebound the world.
			contact = c.casting.world.prepare(actor,spell,aim,flight)
		if not contact.ok: return {"ok":true,"eligible":false} if contact.get("kind") in ["no_touch_target","touch_blocked"] else contact
		if review_area:
			var safe := _area_safety(actor,spell,contact)
			if not safe.ok or not safe.eligible: return safe
		return {"ok":true,"eligible":target in contact.targets,"aim":aim,"required_target":target}
	# Predict with actual spell radius. Invisible friendly bodies are unknown
	# tactical blockers, while the real released sweep always includes them.
	var planning: Dictionary = ctx.duplicate()
	planning.poses = ctx.poses.duplicate()
	var end: Vector3 = own.eye+direction*(own.eye.distance_to(point)+float(victim.shape.height)+float(flight.radius))
	if category!="bow" and spell.has("delivery_id"):
		if not world.people(planning,own.eye,end,flight.radius): return fail("npc_geometry_unavailable")
		var filtered: Dictionary = world.filter_lane(planning,actor,flight,[])
		if not filtered.ok: return filtered
		if not planning.poses.has(target): return {"ok":true,"eligible":false}
		var reach: float = Contact.travel(flight)
		if own.eye.distance_to(point)>reach+float(victim.shape.radius)+flight.radius: return {"ok":true,"eligible":false}
		end = own.eye+direction*minf(own.eye.distance_to(end),reach)
	for other: String in planning.poses.keys():
		if planning.poses[other].has("person"): continue
		if other in [actor,target]: continue
		# Only a capsule crossing a tested segment can affect the shot.
		# Keep every world exclusion, including ignored invisible allies.
		# Bow fallback, custom reads and release retain full dispatch.
		if grouped and category == "ranged":
			if not _crosses_lane(ctx.poses[other],own.eye,end,victim.position,point != victim.position,flight.radius):
				planning.poses.erase(other)
				continue
			if not _queries.is_empty(): _queries.ally += 1
		var friendly: Dictionary = c.sensing.visible_ally(_scope,actor,other)
		if not friendly.ok: return friendly
		if friendly.ally and (policy.ally_risk == "ignore" or not friendly.visible): planning.poses.erase(other)
	if category == "bow" and point != victim.position:
		# A moving target need not occupy the predicted point yet. Do not
		# reject it because of a wall beyond the intercept. Keep both the
		# current lane and any actor blocking the prediction authoritative.
		var direct: Dictionary = world.sweep(planning,actor,own.eye,victim.position,float(flight.radius))
		if direct.actor != target: return {"ok":true,"eligible":false}
		for attempt in 2:
			var predicted: Dictionary = world.sweep(planning,actor,own.eye,point,float(flight.radius))
			if not predicted.hit or predicted.actor == target:
				return {"ok":true,"eligible":true,"aim":{"origin":own.eye,"direction":(point-own.eye).normalized()}}
			if not predicted.actor.is_empty(): return {"ok":true,"eligible":false}
			# A solid can stop the projected motion. Try half lead once,
			# then use the already clear current position.
			point = victim.position.lerp(point,0.5)
		return {"ok":true,"eligible":true,"aim":{"origin":own.eye,"direction":(victim.position-own.eye).normalized()}}
	var hit: Dictionary = c.casting.world.sweep(planning,actor,own.eye,end,float(flight.radius))
	# Leading can put the present capsule behind the aim point. Validate the
	# intended actor lane first; its later motion is handled by real delivery.
	if hit.actor != target and point == victim.position: return {"ok":true,"eligible":false}
	if point != victim.position:
		var current_lane: Dictionary = c.casting.world.sweep(planning,actor,own.eye,victim.position,float(flight.radius))
		if current_lane.actor != target: return {"ok":true,"eligible":false}
		if hit.hit and hit.actor != target: return {"ok":true,"eligible":false}
	if policy.ally_risk!="ignore" and spell.has("delivery_id") and c.casting.custom_delivery(spell.delivery_id):
		if spell.target=="area-range":
			var area: Dictionary = world.blast(world.context(),hit.point if hit.hit else point,actor,spell.target,flight)
			if not area.ok: return area
			var safe := _area_safety(actor,spell,area)
			if not safe.ok or not safe.eligible: return safe
		if flight.has("pierce"):
			# Reuse the complete lane, including actors beyond the ordinary
			# aim endpoint. A nearer wall still shields a visible ally.
			var path: Dictionary = world.context()
			if not path.ok: return path
			var limit: Vector3 = own.eye+direction*Contact.travel(flight)
			if not world.people(path,own.eye,limit,flight.radius): return fail("npc_geometry_unavailable")
			var filtered: Dictionary = world.filter_lane(path,actor,flight,[target])
			if not filtered.ok: return filtered
			for i in int(flight.pierce):
				var next: Dictionary = world.sweep(path,actor,own.eye,limit,flight.radius)
				if next.actor=="" or path.poses[next.actor].has("person"): break
				var ally: Dictionary = c.sensing.visible_ally(_scope,actor,next.actor)
				if not ally.ok: return ally
				if ally.ally and ally.visible: return {"ok":true,"eligible":false}
				path.poses.erase(next.actor)
	return {"ok":true,"eligible":true,"aim":aim}

func _area_safety(actor: String, spell: Dictionary, area: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	var qualified: Dictionary = c.casting.world.qualify(area,actor,spell)
	if not qualified.ok: return qualified
	for other: String in area.targets:
		if other==actor: continue
		var ally: Dictionary = c.sensing.visible_ally(_scope,actor,other)
		if not ally.ok: return ally
		if not ally.ally or not ally.visible: continue
		for entry: Dictionary in spell.effects:
			if not Contact.Delivery.accepts(area.profile,"ally",entry.effect): continue
			var model: Dictionary = c.health_effects.model(entry.effect)
			if not model.ok: return model
			if model.value.action=="damage": return {"ok":true,"eligible":false}
	return {"ok":true,"eligible":true}

func _candidates(actor: String, b: Dictionary, p: Dictionary, cooling := false, prepared: Dictionary = {}) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	var intent: Dictionary = c.sensing.movement_intent(_scope,actor)
	if not intent.ok: return intent
	if intent.target.is_empty() or intent.track.get("remaining",0) <= 0: return {"ok":true,"candidates":[]}
	var categories := {"bow":[],"ranged":[],"close":[],"self":[]}
	if b.get("archery","none") != "none" and "bow" in p.order:
		var bow: Dictionary = c.archery.policy(b.archery)
		if not bow.ok: return bow
		var source: Dictionary = c.items.equipment.npc_bow(_scope,actor,bow.value)
		if not source.ok: return source
		if source.available:
			var ammo: Dictionary = c.archery.available(_scope,actor,source.source,bow.value)
			if not ammo.ok: return ammo
			if ammo.available:
				var shot := _aim(actor,intent.target,"bow",bow.value,p)
				if not shot.ok: return shot
				if shot.eligible: categories.bow.append({"category":"bow","target":intent.target,"source":source.source,"policy":bow.value,"aim":shot.aim})
	var settings := Choice.tuning(p,c.sensing.enhanced) if not b.spells.is_empty() else {}
	var groups := {}
	var touch_only := false
	if not b.spells.is_empty() and _can_group(c):
		var index: Dictionary = c.magic.npc_groups(_scope,actor,b.spells)
		if not index.ok: return index
		groups = index.groups
		touch_only = index.touch_only
		if not _queries.is_empty():
			_queries.books += 1
			if index.rebuilt: _queries.builds += 1
	elif not b.spells.is_empty():
		# A custom read can change the next selection, utility, cost or aim.
		# Keep its original interleaved stable-ID order and per-spell dispatch.
		var ids: Array = b.spells.duplicate(); ids.sort()
		for spell: String in ids:
			var selected: Dictionary = c.magic.npc_selection(_scope,actor,spell)
			if not selected.ok: return selected
			var category := _category(selected.intent.settings.target)
			if cooling and category in p.melee_cooldown: continue
			var result := _consider(actor,intent.target,b,p,category,selected.intent,categories[category],null,settings)
			if not result.ok: return result
	# A higher-priority bow still wins. Never restore an omitted category
	# or move an action past the authored melee fallback.
	var self_index: int = p.order.find("self")
	var melee_index: int = p.order.find("melee")
	var self_reachable: bool = self_index >= 0 and (melee_index < 0 or self_index < melee_index)
	var allow_self: bool = self_reachable and not (cooling and "self" in p.melee_cooldown)
	var check_health: bool = not settings.is_empty() and allow_self and int(settings.emergency_below) > 0 and (groups.has("self") or not categories["self"].is_empty())
	# A single pure opportunity may share caster facts across categories.
	# Aims and recipient vitals remain separate. No callback reads this data.
	var scan := {"actor":actor,"target":intent.target,"binding":b,"policy":p,"settings":settings,
		"groups":groups,"individual":categories,"facts":{},"prepared":prepared}
	var context := {}
	var tried_heal := false
	for category: String in p.order:
		if category == "melee": break
		if category == "bow":
			if not categories.bow.is_empty(): return {"ok":true,"candidates":categories.bow}
			continue
		if cooling and category in p.melee_cooldown: continue
		if check_health:
			check_health = false
			var vital: Dictionary = c.actors.vital_projection(_scope,actor)
			if not vital.ok: return vital
			if not groups.is_empty(): scan.facts.self_vital = vital
			if Choice.below(vital,settings.emergency_below):
				tried_heal = true
				context.critical = Choice.below(vital,settings.critical_below)
				var urgent := _options(scan,"self",context,"heal")
				if not urgent.ok or not urgent.candidates.is_empty(): return urgent
		if not groups.has(category) and categories[category].is_empty(): continue
		if groups.has(category) and category != "self" and _lane_impossible(c,actor,intent.target,p,category,touch_only): continue
		if category == "self" and not settings.is_empty():
			context = c.sensing.defensive_context(_scope,actor,intent.target,settings.near_metres)
		var filter := "buff" if category == "self" and tried_heal else ""
		var result := _options(scan,category,context,filter)
		if not result.ok: return result
		if result.candidates.is_empty(): continue
		if category == "close" and not settings.is_empty():
			# Only matched defenses can compete with a viable close attack.
			if allow_self and self_index > p.order.find("close") and (groups.has("self") or not categories["self"].is_empty()):
				context = c.sensing.defensive_context(_scope,actor,intent.target,settings.near_metres)
				var defense := _options(scan,"self",context,"defense")
				if not defense.ok: return defense
				result.candidates.append_array(defense.candidates)
			if melee_index >= 0 and settings.melee_percent > 0:
				result.melee_percent = int(settings.melee_percent)
		return result
	return {"ok":true,"candidates":[]}

static func _matches(metadata: Dictionary, context: Dictionary, filter: String) -> bool:
	match filter:
		"heal": return metadata.purpose == "heal-self"
		"buff": return metadata.purpose == "buff-self"
		"defense": return metadata.purpose == "buff-self" and context.get(metadata.get("preference",""),false)
	return true

## Custom providers already ran in stable interleaved order. Only pure
## providers can filter by purpose before copying the learned settings.
func _options(scan: Dictionary, category: String, context: Dictionary, filter: String) -> Dictionary:
	var choices := []
	if scan.groups.has(category):
		var ids: Array = scan.groups[category]
		if not filter.is_empty():
			var selected := []
			for spell: String in ids:
				var metadata := _purpose(spell)
				if not metadata.ok: return metadata
				if _matches(metadata.value,context,filter): selected.append(spell)
			ids = selected
		if ids.is_empty(): return {"ok":true,"candidates":[]}
		var read: Dictionary = _core.get_ref().magic.npc_selections(_scope,scan.actor,ids)
		if not read.ok: return read
		if not _queries.is_empty(): _queries.selections += read.selections.size()
		var batch := {"lanes":{},"facts":scan.facts,"prepared":scan.prepared}
		for selection: Dictionary in read.selections:
			var result := _consider(scan.actor,scan.target,scan.binding,scan.policy,category,selection,choices,batch,scan.settings)
			if not result.ok: return result
	else:
		for candidate: Dictionary in scan.individual[category]:
			if _matches(_purposes[candidate.selection.spell],context,filter): choices.append(candidate)
	if not scan.settings.is_empty():
		for candidate: Dictionary in choices:
			candidate.weight = Choice.weight(_purposes[candidate.selection.spell],scan.settings,context)
	return {"ok":true,"candidates":choices}

## Only a reachable, assigned health spell warrants a reserve. This scan
## is needed only when a paid non-heal would dip into the protected pool.
func _reserve_needed(binding: Dictionary, policy: Dictionary) -> Dictionary:
	var index: int = policy.order.find("self")
	if index < 0 or ("melee" in policy.order and policy.order.find("melee") < index): return {"ok":true,"needed":false}
	if binding.has("has_heal"): return {"ok":true,"needed":binding.has_heal}
	for spell: String in binding.spells:
		var metadata := _purpose(spell)
		if not metadata.ok: return metadata
		if metadata.value.purpose == "heal-self":
			binding.has_heal = true
			return {"ok":true,"needed":true}
	binding.has_heal = false
	return {"ok":true,"needed":false}

static func _category(mode: String) -> String:
	return preload("res://scripts/magic/spellbook.gd").npc_category(mode)

## Rejection only. A possible hit still needs sight, current poses,
## obstruction and actor priority in _aim and again at release.
func _lane_impossible(c: RefCounted, actor: String, target: String, p: Dictionary, category: String, touch_only: bool) -> bool:
	if category=="close" and c.casting.has_method("custom_delivery") and c.casting.custom_delivery(): return false
	var ctx: Dictionary = c.casting.world.target_context(actor,target)
	if not ctx.ok or not ctx.poses.has(actor) or not ctx.poses.has(target): return false
	var own: Dictionary = ctx.poses[actor]
	var victim: Dictionary = ctx.poses[target]
	if not facing(own,victim.position,p[category].yaw): return true
	if category == "ranged":
		var distance: float = own.position.distance_to(victim.position)
		return distance <= float(p.ranged.minimum) or distance >= float(p.ranged.maximum)
	var flight: Dictionary = c.casting.delivery_policy()
	if flight.is_empty(): return false
	if not touch_only:
		for witness: Vector3 in preload("res://scripts/combat/melee_contact.gd").contacts(own.position,victim):
			if own.position.distance_to(witness) <= float(flight.area_radius): return false
	var direction: Vector3 = (victim.position-own.eye).normalized()
	var end: Vector3 = own.eye+direction*float(flight.touch_reach)
	return Contact.capsule_fraction(own.eye,end,victim,flight.touch_radius) > 1.0

## Only known pure owners may reorder reads. Check the live composition each
## opportunity, including the restriction, perception and point-query providers.
func prepared_release_queries() -> bool:
	var c: RefCounted = _core.get_ref()
	var sensing: Script = c.sensing.get_script() if c.sensing != null else null
	return sensing != null and sensing.resource_path == "res://scripts/npc/sensing.gd" and _can_group(c)

func _can_group(c: RefCounted) -> bool:
	if get_script().resource_path != "res://scripts/npc/spellcasting.gd": return false
	if c.player_combat.get_script() != preload("res://scripts/combat/player_attacks.gd") or c.combat.get_script() != preload("res://scripts/combat/enemy_attacks.gd"): return false
	if not c.enemies.has_method("_prepared_residency_queries") or not c.enemies._prepared_residency_queries(c): return false
	if not c.sensing.has_method("prepared_spell_queries") or not c.sensing.prepared_spell_queries(): return false
	return c.casting.has_method("prepared_npc_queries") and c.casting.prepared_npc_queries()

func _consider(actor: String, opponent: String, binding: Dictionary, policy: Dictionary, category: String, selection: Dictionary, choices: Array, batch: Variant, tuning: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	var lanes: Variant = batch.lanes if batch != null else null
	var settings: Dictionary = selection.settings
	# Only geometrically and semantically identical prospects may share a lane.
	var custom: bool = c.casting.has_method("custom_delivery") and c.casting.custom_delivery(selection.spell)
	if custom: settings = settings.merged({"delivery_id":selection.spell})
	var lane: String = "spell/"+selection.spell if custom or settings.target=="touch" else (settings.target if category=="close" else category)
	if lanes != null and lanes.has(lane) and not lanes[lane].eligible: return {"ok":true}
	var metadata := _purpose(selection.spell)
	if not metadata.ok: return metadata
	var target := actor if category == "self" else opponent
	if not _queries.is_empty(): _queries.utility += 1
	var useful: Dictionary
	if batch == null: useful = c.health_effects.ai_useful(_scope,actor,target,settings,metadata.value,selection)
	else: useful = c.health_effects.grouped_ai_useful(_scope,actor,target,settings,metadata.value,selection,batch.facts)
	if not useful.ok or not useful.useful: return useful
	if not _queries.is_empty(): _queries.cost += 1
	var affordable: Dictionary
	if batch == null: affordable = c.casting.npc_affordable(selection,binding.archetype)
	else: affordable = c.casting.grouped_npc_affordable(selection,binding.archetype,batch.facts)
	if not affordable.ok or not affordable.allowed: return affordable
	if metadata.value.purpose != "heal-self" and Choice.conserve(affordable,int(tuning.get("reserve_magicka",0))):
		var reserve := _reserve_needed(binding,policy)
		if not reserve.ok or reserve.needed: return reserve
	var shot: Dictionary
	if lanes != null and lanes.has(lane):
		shot = lanes[lane]
	else:
		if not _queries.is_empty(): _queries.aim += 1
		if lanes == null: shot = _aim(actor,target,category,settings,policy)
		else: shot = _check_aim(actor,target,category,settings,policy,true,batch.prepared)
		if not shot.ok: return shot
		if lanes != null: lanes[lane] = shot
	if shot.eligible: choices.append({"selection":selection,"target":target,"category":category,"aim":shot.aim})
	return {"ok":true}

func release_aim(owner: Object, cast: Dictionary) -> Dictionary:
	return _release_aim(owner,cast,false)

## Only MAGIC's stock direct release can finish checking contact itself.
## Other callers of release_aim still receive a fully checked answer.
func release_contact_intent(owner: Object, cast: Dictionary) -> Dictionary:
	return _release_aim(owner,cast,true)

func _release_aim(owner: Object, cast: Dictionary, defer_contact: bool) -> Dictionary:
	var actor: String = cast.actor
	if owner != _core.get_ref().casting or not _states.has(actor): return {"ok":true,"managed":false}
	var intent: Dictionary = _states[actor].intent
	if intent.is_empty() or intent.get("cast") != cast.id: return {"ok":true,"managed":false}
	var restrictions: Dictionary = _core.get_ref().combat.tactical_restrictions(actor)
	if not _states.has(actor) or _states[actor].intent != intent or cast.selection.session != _scope: return fail("retired_npc_spell_release")
	if not restrictions.ok: return restrictions
	# block_start includes this very cast. Release checks interruption/physical
	# restrictions; it must not reject its own successful admission as busy.
	if restrictions.disabled or restrictions.paralyzed or restrictions.interrupt or restrictions.knockback: return {"ok":true,"managed":true,"eligible":false}
	var p: Dictionary = _policies[_states[actor].policy]
	var useful: Dictionary = _core.get_ref().health_effects.ai_useful(_scope,actor,intent.target,cast.selection.settings,_purposes[intent.spell],cast.selection)
	if not useful.ok: return useful
	if not useful.useful: return {"ok":true,"managed":true,"eligible":false}
	var shot: Dictionary
	if defer_contact:
		shot = _check_aim(actor,intent.target,intent.category,cast.selection.settings.merged({"delivery_id":cast.selection.spell}),p,false,{},true)
	else:
		shot = _aim(actor,intent.target,intent.category,cast.selection.settings.merged({"delivery_id":cast.selection.spell}),p)
	return shot.merged({"managed":true})
## Prepare viable choices only. This step must never assign a random draw.
func _prepare_choice(actor: String, bound: Dictionary, cooling: bool, offset: int) -> Dictionary:
	# No physics object enters the retained decision, callbacks or retries.
	var prepared := {}
	var result := _candidates(actor,bound.binding,bound.policy,cooling,prepared)
	if not result.ok or result.candidates.is_empty(): return result
	var melee := 0
	if result.has("melee_percent") and not _claims.has(actor):
		var combat: RefCounted = _core.get_ref().combat
		var target: String = result.candidates[0].target
		var available_now: bool
		if prepared.has("touch"):
			if not _queries.is_empty(): _queries.touch_for_melee = true
			available_now = combat.tactical_melee_with_poses(actor,target,_packet,offset,prepared.touch)
		else:
			available_now = combat.tactical_melee_available(actor,target,_packet,offset)
		if available_now: melee = result.melee_percent
	result.distribution = Choice.distribution(result.candidates,melee)
	return result

## DEV only. Paired, interleaved warm reads at the same live opportunity.
## Only the pure grouped composition qualifies. No gate, RNG or admission.
func _compare_choices(actor: String, bound: Dictionary, cooling: bool, offset: int, viable: bool) -> void:
	if _queries.has("pair") or not _can_group(_core.get_ref()) or bound.binding.get("archery","none") != "none": return
	var measured := _queries
	_queries = {}
	var uniform := bound.duplicate()
	uniform.policy = bound.policy.merged({"selection":{"mode":"uniform"}},true)
	var samples := [[],[]]
	# Once per selected actor per interval. Use one pair for the
	# frequent cooling checks and twelve for each infrequent active choice.
	for i in (12 if viable else 1):
		for j in 2:
			var slot := (i+j+int(_packet.interval))%2
			var policy: Dictionary = uniform if slot == 0 else bound
			var start := Time.get_ticks_usec()
			var check := _prepare_choice(actor,policy,cooling,offset)
			var elapsed := Time.get_ticks_usec()-start
			if check.ok: samples[slot].append(elapsed)
	_queries = measured
	_queries.pair = samples

func _progress_actor(actor: String) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	var bound := _binding(actor)
	if not bound.ok or not bound.enabled: return bound
	var s: Dictionary = _states[actor]; var p: Dictionary = bound.policy
	var restrictions: Dictionary = c.combat.tactical_restrictions(actor)
	if not restrictions.ok: return restrictions
	if s.intent.get("kind") == "bow":
		_claims[actor] = true
		return _progress_bow(actor,s,p,restrictions)
	if s.progressed != _packet.interval:
		s.offsets = []; s.offset_index = 0; s.progressed = _packet.interval
		if not restrictions.paralyzed and not restrictions.disabled:
			var first: int = int(p.opportunity_ns)-int(s.phase_ns)
			for offset in range(first,int(_packet.elapsed_ns)+1,int(p.opportunity_ns)): s.offsets.append(offset)
			s.phase_ns = (int(s.phase_ns)+int(_packet.elapsed_ns))%int(p.opportunity_ns)
	if _decision.get("actor") == actor and _decision.has("started"):
		_decision.clear(); return {"ok":true} # Exact lost admission acknowledgement.
	if c.casting.casting(actor) or c.combat.presentation(_scope,actor).get("active",false): return {"ok":true}
	if _decision.is_empty() and not s.intent.is_empty(): s.intent.clear()
	if restrictions.paralyzed or restrictions.disabled or restrictions.knockback or restrictions.block_start or restrictions.interrupt: return {"ok":true}
	while s.offset_index < s.offsets.size():
		if _decision.is_empty():
			var remaining: int = c.combat.melee_remaining_ns(actor) if p.has("melee_cooldown") and not p.melee_cooldown.is_empty() else 0
			var cooling: bool = remaining > s.offsets[s.offset_index]
			var began := Time.get_ticks_usec() if measure_updates else 0
			var offset := int(s.offsets[s.offset_index])
			var candidates := _prepare_choice(actor,bound,cooling,offset)
			if not candidates.ok: return candidates
			if measure_updates:
				_queries.prepare_usec = Time.get_ticks_usec()-began
				if actor in compare_actors: _compare_choices(actor,bound,cooling,offset,not candidates.candidates.is_empty())
			if candidates.candidates.is_empty():
				# The timer can expire between two opportunities in a long
				# packet. Earlier offsets were still available to ranged AI.
				if not cooling: break
				while s.offset_index < s.offsets.size() and s.offsets[s.offset_index] < remaining:
					s.offset_index += 1
				continue
			_decision = {"actor":actor,"offset_ns":offset,"stage":"choice","candidates":candidates.candidates,"distribution":candidates.distribution}
		if _decision.stage == "choice":
			var choice := _draw("npc-tactics",_decision.distribution.bound)
			if not choice.ok: return choice
			var index := Choice.index(_decision.candidates,_decision.distribution,choice.value)
			if not _queries.is_empty():
				_queries.choice = {"count":_decision.candidates.size(),"bound":_decision.distribution.bound,"physical":_decision.distribution.physical,"draw":choice.value,"index":index}
			_decision.erase("distribution")
			_decision.chosen = {"category":"melee"} if index < 0 else _decision.candidates[index]
			_decision.erase("candidates")
			_decision.stage = "gate"
			if faults.get("after_choice",false): return fail("controlled_choice_ack_failure")
		if _decision.chosen.category == "melee":
			# No spell claim. COMBAT now owns this packet, including a
			# possible Speed failure. A retry cannot reroll the handoff.
			_decision.clear()
			return {"ok":true}
		_claims[actor] = true
		if _decision.stage == "gate":
			var odds: Dictionary = p[_decision.chosen.category].odds
			var gate := _draw("combat",int(odds.denominator))
			if not gate.ok: return gate
			if int(gate.value) >= int(odds.numerator): _decision.clear(); s.offset_index += 1; continue
			_decision.stage = "ready"
		if _decision.stage == "ready":
			var chosen: Dictionary = _decision.chosen
			if chosen.category == "bow":
				var profile: Dictionary = c.combat.profile(actor)
				var facts: Dictionary = c.actors.attack_capabilities(_scope,actor)
				if not profile.ok: return profile
				if not facts.ok: return facts
				var timing: Dictionary = preload("res://scripts/rule/enemy_melee_policy.gd").timing(profile.value,int(facts.permanent_speed),int(facts.speed))
				var id: String = "npc-bow-"+str(_packet.interval)+"-"+actor
				s.intent = {"kind":"bow","id":id,"target":chosen.target,"source":chosen.source.duplicate(true),"profile":chosen.policy.duplicate(true),"elapsed_ns":int(_packet.elapsed_ns)-int(_decision.offset_ns),"marker_ns":timing.windup_ns,"duration_ns":timing.windup_ns+timing.recovery_ns,"released":false,"request":{},"interval":int(_packet.interval)}
				_decision.clear(); return _progress_bow(actor,s,p,restrictions)
			var ready := _call_magic("ready",actor,[chosen.selection,bound.binding.archetype,chosen.aim])
			if not current() or not _states.has(actor) or _decision.is_empty(): return fail("retired_npc_spell_decision")
			if not ready.ok:
				if _ordinary(ready): _decision.clear(); break
				return ready
			_decision.request = {"session":_scope,"actor":actor,"ready":ready.handoff,"origin":"coordinator","sequence":1}
			s.intent = {"cast":"","spell":chosen.selection.spell,"target":chosen.target,"category":chosen.category}
			_decision.stage = "attempt"
			if faults.get("after_ready",false): return fail("controlled_ready_ack_failure")
		if _decision.stage == "attempt":
			if not _decision.has("started"):
				var started := _call_magic("attempt",actor,[_decision.request])
				if not current() or not _states.has(actor) or _decision.is_empty(): return fail("retired_npc_spell_decision")
				if not started.ok and not _decision.has("started"):
					if _ordinary(started): s.intent.clear(); _decision.clear(); break
					return started
			if faults.get("after_start",false): return fail("controlled_start_ack_failure")
			_decision.clear(); break # At most one admitted action in this interval.
	return {"ok":true}
func bow_release_current(request: Dictionary) -> bool:
	return current() and _states.get(request.get("actor"),{}).get("intent",{}).get("request") == request
func _progress_bow(actor: String, s: Dictionary, p: Dictionary, restrictions: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref(); var w: Dictionary = s.intent
	# An already issued technical release completes exactly; ordinary restriction
	# cancellation may discard only an unissued wind-up, never committed units.
	if w.request.is_empty() and (restrictions.paralyzed or restrictions.disabled or restrictions.knockback or restrictions.interrupt): s.intent.clear(); return {"ok":true}
	if w.interval != _packet.interval: w.elapsed_ns += int(_packet.elapsed_ns); w.interval = int(_packet.interval)
	if not w.released and (w.elapsed_ns >= w.marker_ns or not w.request.is_empty()):
		if w.request.is_empty():
			var source: Dictionary = c.items.equipment.npc_bow(_scope,actor,w.profile)
			if not source.ok: return source
			if not source.available or source.source.id != w.source.id: s.intent.clear(); return {"ok":true}
			var shot := _aim(actor,w.target,"bow",w.profile,p)
			if not shot.ok: return shot
			if not shot.eligible: s.intent.clear(); return {"ok":true}
			w.request = {"session":_scope,"attack":w.id,"actor":actor,"source":w.source.duplicate(true),"policy":w.profile.duplicate(true),"player":false,"aim":shot.aim}
		var result: Dictionary = c.archery.release(self,w.request)
		if not result.ok:
			if result.get("kind") == "no_release_ammunition": s.intent.clear(); return {"ok":true}
			return result
		if not c.archery.accept_release(self,w.request): return fail("npc_arrow_release_ack_pending")
		w.request.clear(); w.released = true
	if w.elapsed_ns >= w.duration_ns: s.intent.clear()
	return {"ok":true}
func bow_presentation(scope: String, actor: String) -> Dictionary:
	var w: Dictionary = _states.get(actor,{}).get("intent",{})
	if scope != _scope or w.get("kind") != "bow": return {"active":false}
	return {"active":true,"id":w.id,"elapsed_ns":w.elapsed_ns,"windup_ns":w.marker_ns,"recovery_ns":w.duration_ns-w.marker_ns}
static func _ordinary(r: Dictionary) -> bool:
	return r.get("kind") in ["insufficient_magicka","blocked","source_blocked","interrupted","invalid_release_aim","no_touch_target","touch_blocked","stale_selection","stale_cast_request","physical_action_busy","casting_busy","dead","silenced","restricted"]
func advance(packet: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if not available(): return {"ok":true,"kind":"unavailable"}
	if _busy or not current() or not c.calendar_interval_current(packet) or not c.calendar.ordinary_interval_settled(packet) or c.sensing._last_packet != packet: return fail("stale_npc_spell_interval")
	if packet == _packet: return last_result.duplicate(true)
	if not _operation.is_empty(): return fail("pending_npc_spell_interval")
	_packet = packet.duplicate(true); _claims.clear()
	var roster: Array = c.enemies.sensory_members(_scope,_bindings.keys()) if c.enemies.has_method("sensory_members") else c.enemies.sensory_roster(_scope)
	for actor: String in _bindings.keys():
		if actor not in roster: actor_unavailable(_scope,actor)
	_operation = {"actors":c.sensing.relevance.scheduled(_scope,packet),"index":0}
	return _recover(_run())

## Advance only an already assigned fractional clock. A due offset, a bow,
## an unfinished decision or a non-stock provider takes the ordinary path.
func _between_opportunities(c: RefCounted, actor: String, waiting: RefCounted) -> RefCounted:
	var s: Dictionary = _states.get(actor,{})
	if s.is_empty() or not s.intent.is_empty() or s.progressed == _packet.interval or not _decision.is_empty(): return null
	if not _bindings.has(actor) or not _policies.has(s.policy) or not c.magic.initialized(_scope,actor): return null
	var next: int = int(s.phase_ns)+int(_packet.elapsed_ns)
	if next >= int(_policies[s.policy].opportunity_ns): return null
	if waiting == null:
		if c.combat.get_script().resource_path != "res://scripts/combat/enemy_attacks.gd": return null
		waiting = c.combat.tactical_waiting_read(_scope)
		if waiting == null: return null
	var character: RefCounted = c.actors.runtime_read(_scope,actor)
	if character == null: return null
	var frozen: int = waiting.frozen(actor,character)
	if frozen < 0: return null
	if frozen == 0: s.phase_ns = next
	s.offsets.clear()
	s.offset_index = 0
	s.progressed = _packet.interval
	return waiting

func _run() -> Dictionary:
	_busy = true
	var scope := _scope
	var c: RefCounted = _core.get_ref()
	# advance() already checked current membership and released unavailable
	# bindings. Stock immutable assignments with no ability or unfinished work
	# have no tactical operation; custom providers keep both availability reads.
	var pure: bool = get_script().resource_path == "res://scripts/npc/spellcasting.gd" and c.enemies.has_method("_prepared_residency_queries") and c.enemies._prepared_residency_queries(c)
	var waiting: RefCounted
	update_measurements.clear()
	while int(_operation.index) < _operation.actors.size():
		var actor: String = _operation.actors[int(_operation.index)]
		var started: int = Time.get_ticks_usec() if measure_updates else 0
		if pure and _bindings.get(actor,{}).get("policy") == "none" and not _states.has(actor) and not _claims.has(actor) and _decision.get("actor") != actor:
			if measure_updates: update_measurements[actor] = {"usec":Time.get_ticks_usec()-started,"policy":"none","intent":"","skipped":true}
			_operation.index += 1; continue
		if not _core.get_ref().enemies.sensory_actor(scope,actor,true).ok:
			waiting = null
			actor_unavailable(scope,actor); _operation.index += 1; continue
		if pure and c.magic.get_script() == preload("res://scripts/magic/spellbook.gd"):
			waiting = _between_opportunities(c,actor,waiting)
			if waiting != null:
				if measure_updates: update_measurements[actor] = {"usec":Time.get_ticks_usec()-started,"policy":_states[actor].policy,"intent":"","waiting":true}
				_operation.index += 1
				continue
		waiting = null
		if measure_updates: _queries = {"utility":0,"cost":0,"aim":0,"books":0,"builds":0,"selections":0,"ally":0}
		var result := _progress_actor(actor)
		var measured := _queries
		if measure_updates: _queries = {}
		if _scope != scope or _operation.is_empty(): _busy = false; return fail("retired_npc_spell_decision")
		if not _core.get_ref().enemies.sensory_actor(scope,actor,true).ok:
			actor_unavailable(scope,actor); _operation.index += 1; continue
		if measure_updates: update_measurements[actor] = {"usec":Time.get_ticks_usec()-started,"policy":_bindings.get(actor,{}).get("policy",""),"intent":_states.get(actor,{}).get("intent",{}).get("kind",""),"queries":measured}
		if not result.ok: _busy = false; return result
		_operation.index += 1
	_operation.clear(); _decision.clear(); _busy = false
	return {"ok":true,"kind":"settled"}
func _recover(result: Dictionary) -> Dictionary:
	if not current(): return result
	last_result = result.duplicate(true)
	if not result.ok and _hold == 0: _hold = _core.get_ref().gates.acquire("npc-spellcasting",_scope,["simulation","input","save"])
	if result.ok and _hold != 0: _core.get_ref().gates.release(_hold,"npc-spellcasting"); _hold = 0
	return result
func retry() -> Dictionary:
	if _busy or _operation.is_empty() or not current(): return fail("no_npc_spell_recovery")
	# Permit only this retained request; no new eligible time or opportunity.
	if _hold != 0: _core.get_ref().gates.release(_hold,"npc-spellcasting"); _hold = 0
	return _recover(_run())
func settled_interval(packet: Dictionary) -> bool:
	var c: RefCounted = _core.get_ref()
	return current() and not _busy and _operation.is_empty() and last_result.get("ok",false) and packet == _packet and packet == c._calendar_current and c.calendar.ordinary_interval_settled(packet)
func finish_interval(owner: Object, packet: Dictionary) -> void:
	var c: RefCounted = _core.get_ref()
	if c._calendar_owner == null or owner != c._calendar_owner.get_ref() or packet != _packet or not _operation.is_empty(): return
	_claims.clear()
	for actor: String in _states:
		var s: Dictionary = _states[actor]
		s.offsets.clear(); s.offset_index = 0
		if not s.intent.is_empty() and s.intent.get("kind") != "bow" and not c.casting.casting(actor): s.intent.clear()
func actor_defeated(event: Dictionary) -> void: actor_unavailable(event.session,event.actor)
func actor_unavailable(scope: String, actor: String) -> void:
	if scope != _scope: return
	if _bindings.has(actor) and _bindings[actor].policy != "none" and current(): _call_magic("retire",actor,[])
	_bindings.erase(actor); _states.erase(actor); _claims.erase(actor)
	if _decision.get("actor") == actor: _decision.clear()
func retire_scope(scope: String) -> void:
	if scope != _scope: return
	compare_actors.clear()
	update_measurements.clear()
	if _hold != 0: _core.get_ref().gates.release(_hold,"npc-spellcasting"); _hold = 0
	_scope = ""; _provider = null; _bindings.clear(); _policies.clear(); _purposes.clear(); _states.clear(); _claims.clear(); _packet.clear(); _operation.clear(); _decision.clear()
	_calling_actor = ""; _calling_action = ""; _busy = false; last_result.clear()
