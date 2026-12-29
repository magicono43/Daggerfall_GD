extends RefCounted
## NPC selects routes/tactics; MOVE alone writes body pose. Optional owner facts
## are supplied explicitly. Missing providers never imply permissive effects/media.
const Data = preload("res://scripts/data/npc_movement.gd")
const Doorway = preload("res://scripts/rule/npc_doorway.gd")
const E = preload("res://scripts/data/enemy_archetypes.gd")
var _core: WeakRef
var _door_request := {} # Only the synchronous current opening handoff.
func door_request_current(request: Dictionary) -> bool: return current() and not _door_request.is_empty() and _door_request == request
var _provider: WeakRef
var _timed_preparation := false
var _scope := ""
var _states := {}
var _profiles := {}
var _content := -1
var _packet := {}
var _result := {}
var _busy := false
var _elapsed := 0
var measure_updates := false # Opt-in DEV timing; latest interval only, never SAVE.
var update_measurements := {}
var retired_contacts := {} # Unacknowledged contact obligations only, never completed history.
# This unsupported retired-contact recovery path blocks capture until real owner
# completion/cancellation is qualified. Do not copy it as a diagnostic archive.
var _bash_intents := {}
var falls: RefCounted
var _impulses := {}
var _impulse_receipts := {}

func knocked_back(actor: String) -> bool:
	return float(_impulses.get(actor,{}).get("strength",0)) > 0

## Every possible route, choice, delivery and impulse already has a consumer.
## Recheck live keys each time, including work admitted by earlier owners.
func updates_covered_by(selected: Dictionary) -> bool:
	return (get_script().resource_path == "res://scripts/npc/movement.gd"
		and selected.has_all(_states.keys()) and selected.has_all(_impulses.keys())
		and (falls.active.is_empty() or selected.has_all(falls.active.keys()))
		and (falls.checks.is_empty() or selected.has_all(falls.checks.keys())))

func required_updates() -> Array:
	var actors := {}
	for actor: String in _impulses: actors[actor] = true
	for actor: String in falls.active: actors[actor] = true
	for actor: String in falls.checks: actors[actor] = true
	for actor: String in _states:
		var s: Dictionary = _states[actor]
		if not s.get("complete",false) or not s.pending.is_empty() or not s.pending_media.is_empty() or not s.choice.is_empty() or s.has_route or (s.has("wings") and transforming(actor)):
			actors[actor] = true
	return actors.keys()

## Required physical obligation, independent of any AV subscription. COMBAT
## attests the exact retained request; duplicates never refresh remaining force.
func physical_impulse(owner: Object, r: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if owner != core.physical or not owner.impulse_current(r) or r.session != _scope: return failure("unauthorized_impulse")
	if _impulse_receipts.has(r.operation):
		var retained: Dictionary = _impulse_receipts[r.operation]
		return retained.result.duplicate(true) if retained.request == r else failure("impulse_identity_conflict")
	if _impulse_receipts.size() >= 65536: return failure("impulse_capacity")
	var result := {"ok":true,"kind":"ineligible"}
	var a: Dictionary = core.enemies.movement_actor(_scope,r.actor,true)
	var living: Dictionary = core.actors.vital_projection(_scope,r.actor)
	if a.ok and living.ok and not living.zero_health and a.layout_ticket == r.layout:
		var pose: Dictionary = core.enemies.placement.sensory_pose(_scope,r.actor,r.layout)
		if not pose.ok: return pose
		if pose.position != r.position: result.kind = "relocated"
		else:
			var selected := _profile(r.actor)
			if not selected.ok: return selected
			if not selected.value.has("knockback"): result.kind = "unqualified-legacy-policy"
			else:
				var properties: Dictionary = core.actors.enemy_properties(_scope,r.actor)
				if not properties.ok: return properties
				var proposed := preload("res://scripts/rule/knockback.gd").propose(r.Dp,properties.base_weight_classic,r.direction,"air" if winged(r.actor) else selected.value.mode,selected.value.knockback)
				if not proposed.ok: return proposed
				result.kind = proposed.kind
				if proposed.strength > 0:
					if _provider == null or not is_instance_valid(_provider.get_ref()): return failure("required_knockback_movement_provider")
					if selected.value.knockback.get("combination","stronger") == "replace" or proposed.strength > float(_impulses.get(r.actor,{}).get("strength",0)):
						_impulses[r.actor] = {"strength":proposed.strength,"direction":proposed.direction,"ticket":r.layout.duplicate(true),"policy":selected.value.knockback.duplicate(true),"interval":int(core._calendar_current.get("interval",-1))}
						result.kind = "replaced"
					else: result.kind = "weaker-or-equal"
	_impulse_receipts[r.operation] = {"request":r.duplicate(true),"result":result.duplicate(true)}
	return result

func bash_unavailable(owner: RefCounted, scope: String, actor: String, door: String) -> void:
	if owner != _core.get_ref().combat or scope != _scope: return
	if _bash_intents.get(actor,{}).get("door") == door: _bash_intents.erase(actor)

## Only for the stock combat step. A pending bash can address a different
## target, so never use player distance to reject it.
func player_melee_ticket(scope: String, actor: String, provider: RefCounted) -> Dictionary:
	if scope != _scope or not current() or _provider.get_ref() != provider or _bash_intents.has(actor): return {}
	var core: RefCounted = _core.get_ref()
	if core.sensing.get_script() != preload("res://scripts/npc/sensing.gd") or not core.sensing.pursuing_player(scope,actor): return {}
	var binding: RefCounted = core.enemies.runtime_actor(scope,actor)
	if binding == null or not binding.movement.activated or not _profile(actor,binding.movement).ok: return {}
	return binding.movement.layout_ticket # Recursively frozen by NPC. No intent escapes.

## NPC submits fresh intent, with controlled RULE source selection until IMP-019.
## Durable active target/source/timing belongs exclusively to COMBAT.
func attack_intent(actor: String) -> Dictionary:
	if not current(): return failure("npc_attack_unavailable")
	var core: RefCounted = _core.get_ref()
	var intent: Dictionary = core.sensing.movement_intent(_scope,actor)
	if not intent.ok: return intent
	if intent.target.is_empty() or intent.destination.is_empty(): return {"ok":true,"available":false}
	var sources: Dictionary = core.items.equipment.attack_sources(_scope,actor)
	if not sources.ok: return sources
	if not _provider.get_ref().has_method("movement_attack_source"): return failure("required_attack_route_selector")
	var chosen := _call("movement_attack_source",{"session":_scope,"actor":actor,"target":intent.target,"sources":sources.sources.duplicate(true)})
	if not chosen.ok: return chosen
	if not chosen.get("source") is Dictionary or chosen.source not in sources.sources: return failure("invalid_attack_source_choice")
	if core.combat.real_settlement():
		var captured: Dictionary = core.physical.capture_source(_scope,actor,chosen.source)
		if not captured.ok: return captured
		chosen.source = captured.source
	var bash: Dictionary = _bash_intents.get(actor,{})
	var policy := _profile(actor)
	if not policy.ok: return policy
	var visible: bool = intent.track.get("observation",{}).get("sense") == "sight" and intent.track.get("observation",{}).get("simulation_ns") == core.sensing._elapsed
	if not bash.is_empty() and policy.value.bash_doors and not visible and bash.target == intent.target and bash.layout_ticket == core.enemies.movement_actor(_scope,actor,true).get("layout_ticket"):
		return {"ok":true,"available":true,"intent":{"actor":actor,"source":chosen.source.duplicate(true),"target":bash.door,"purpose":"door-bash","door_revision":bash.revision}}
	# Awareness is a decision input, never proof of current physical contact.
	return {"ok":true,"available":true,"intent":{"actor":actor,"source":chosen.source.duplicate(true),"target":intent.target,"purpose":"actor-melee","door_revision":0}}

func frame_ready() -> bool:
	if _busy or not retired_contacts.is_empty() or not falls.pending.is_empty(): return false
	for state: Dictionary in _states.values():
		if not state.pending.is_empty() or not state.pending_media.is_empty(): return false
	return true

func translate_frame(delta: Vector3) -> void:
	for state: Dictionary in _states.values():
		state.erase("preparation")
		if state.has_route: state.route += delta
		if state.has("air_route"):
			for i in state.air_route.size(): state.air_route[i] += delta
	for history: RefCounted in falls.active.values(): history.origin_y -= delta.y

func _init(core: RefCounted) -> void:
	_core = weakref(core)
	falls = preload("res://scripts/move/npc_falls.gd").new(core)
func failure(kind: String) -> Dictionary: return {"ok":false,"kind":kind}
func service_binding() -> Dictionary:
	return {"role":"npc-movement","owner":"NPC","provider":self,"lifetime":"session","ready":true,"required":true,"random_purposes":["npc-tactics"]}
func bind(scope: String, services: Array) -> Dictionary:
	var selected := services.filter(func(s: Dictionary): return s.get("npc_movement",false))
	if selected.size() > 1: return failure("ambiguous_movement_provider")
	_scope = scope
	_provider = null; _timed_preparation = false
	if selected.is_empty(): return {"ok":true,"available":false}
	var s: Dictionary = selected[0]
	if s.get("owner") != "NPC" or s.get("lifetime") != "session" or not s.get("ready",false) or not is_instance_valid(s.get("provider")): return failure("invalid_movement_provider")
	if typeof(s.get("npc_decision_preparation",false)) != TYPE_BOOL: return failure("invalid_decision_preparation_capability")
	for method in ["movement_context","movement_media","movement_door","movement_open","movement_bash","movement_contact"]:
		if not s.provider.has_method(method): return failure("missing_movement_method")
	_provider = weakref(s.provider)
	_timed_preparation = s.get("npc_decision_preparation",false) == true
	return {"ok":true,"available":true}
func current() -> bool:
	var core: RefCounted = _core.get_ref()
	return core != null and core.snapshot().session == _scope and core.snapshot().ready and core.gates.simulation() and not core.busy() and _provider != null and is_instance_valid(_provider.get_ref())
func _call(method: String, r: Dictionary) -> Dictionary:
	if not current(): return failure("provider_unavailable")
	var monitor := preload("res://scripts/rule/formula_error_monitor.gd").new()
	OS.add_logger(monitor)
	var value: Variant = _provider.get_ref().call(method,r.duplicate(true))
	OS.remove_logger(monitor)
	if not current() or not monitor.errors.is_empty() or not value is Dictionary or typeof(value.get("ok")) != TYPE_BOOL or not value.ok: return failure("provider_failure")
	return value
func profile(actor: String) -> Dictionary:
	var read := _profile(actor)
	return {"ok":true,"value":read.value.duplicate(true)} if read.ok else read

## MOVE must validate every incoming capsule, even a sleeping resident
## whose policy has never been used. A placement-only read must not add
## that definition to the saved set of motion profiles.
func placement_surface(actor: String) -> Dictionary:
	var read := _profile(actor,{},false)
	return {"ok":true,"surface":read.value.surface.duplicate(true)} if read.ok else read

## Owner-internal borrowed definition. Never passed to a provider or mutated.
func _profile(actor: String, supplied_actor: Dictionary = {}, retain := true) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	# A caller may reuse its current read only before a callback/commit. No actor
	# projection or binding authorization is kept with the definition cache.
	var a: Dictionary = core.enemies.movement_actor(_scope,actor,true) if supplied_actor.is_empty() else supplied_actor
	if not a.ok: return a
	var content: int = core.actors.definitions.content_ticket()
	if content != _content: _profiles.clear(); _content = content
	if not _profiles.has(a.movement):
		var read: Dictionary = core.actors.definitions.query(Data.DOMAIN,"profiles",a.movement)
		if not read.ok: return read
		if not retain: return {"ok":true,"value":read.record.value}
		_profiles[a.movement] = read.record.value.duplicate(true)
	return {"ok":true,"value":_profiles[a.movement]}
func _decision_request(actor: String, intent: Dictionary) -> Dictionary:
	var request := {"session":_scope,"actor":actor,"target":intent.target,"observation":intent.track.get("observation",{}),"interval":_packet.duplicate(true)}
	if _timed_preparation and _states.has(actor):
		request.prepare_observed = _elapsed >= int(_states[actor].get("preparation",{}).get("next_ns",0))
	return request

func _decision_context(c: Dictionary, actor: String, intent: Dictionary) -> Dictionary:
	var checked := _checked_context(c,intent,actor)
	return _prepare_decision(checked,actor,intent,{})

func _prepare_decision(checked: Dictionary, actor: String, intent: Dictionary, profile_value: Dictionary) -> Dictionary:
	if not checked.ok or not _timed_preparation or not _states.has(actor): return checked
	var s: Dictionary = _states[actor]
	var seen: Dictionary = intent.track.get("observation",{})
	if seen.get("sense") != "sight" or seen.get("simulation_ns") != _core.get_ref().sensing._elapsed:
		s.erase("preparation"); return checked
	if _elapsed >= int(s.get("preparation",{}).get("next_ns",0)):
		if profile_value.is_empty():
			var policy := _profile(actor)
			if not policy.ok: return policy
			profile_value = policy.value
		s.preparation = {"next_ns":_elapsed+Data.preparation_interval(profile_value),"observed":checked.observed.duplicate(true)}
	else:
		# Only NPC decision facts are retained. Restrictions, combat permission
		# and dry/hazard authority are freshly read on every movement fragment.
		checked.observed = s.preparation.observed.duplicate(true)
	return checked

func _context(actor: String, intent: Dictionary) -> Dictionary:
	return _decision_context(_call("movement_context",_decision_request(actor,intent)),actor,intent)

func _checked_context(c: Dictionary, intent: Dictionary, actor: String) -> Dictionary:
	if not c.ok: return c
	if not E.keys(c,["ok","paralyzed","knockback","mode","attack_movement","attack_multiplier","observed","provenance"]) or c.mode not in ["profile","ground","aquatic","air"] or c.attack_movement not in ["free","hold","reduced"] or not E.number(c.attack_multiplier,0,1) or not c.observed is Dictionary or not c.provenance is String or c.provenance.is_empty(): return failure("invalid_movement_context")
	for field in ["paralyzed","knockback"]:
		if typeof(c[field]) != TYPE_BOOL: return failure("invalid_forced_state")
	if not c.observed.is_empty():
		if not E.keys(c.observed,["sample_ns","level","paralyzed","facing_away","bow","weapon_sheathed"]) or c.observed.sample_ns != intent.track.get("observation",{}).get("simulation_ns") or intent.track.get("observation",{}).get("sense") != "sight" or not E.N.integer(c.observed.level,1,1000000): return failure("unobserved_target_facts")
		if c.observed.sample_ns == _core.get_ref().sensing._elapsed:
			var level: Dictionary = _core.get_ref().actors.enemy_generation_context(_scope,intent.target)
			if not level.ok or level.level != c.observed.level: return failure("observed_level_owner_mismatch")
		for field in ["paralyzed","facing_away","bow","weapon_sheathed"]:
			if typeof(c.observed[field]) != TYPE_BOOL: return failure("invalid_observed_state")
	return _permissions(c,actor)

func _permissions(c: Dictionary, actor: String) -> Dictionary:
	var combat: RefCounted = _core.get_ref().combat
	if combat.available():
		var permission: Dictionary = combat.movement_permission(actor)
		c.attack_movement = permission.mode
		c.attack_multiplier = permission.multiplier
	var spell_permission: Dictionary = _core.get_ref().enemy_spells.movement_permission(actor)
	if spell_permission.mode != "free":
		c.attack_movement = "hold" if spell_permission.mode == "stop" else "reduced"
		c.attack_multiplier = spell_permission.multiplier
		c["casting"] = true # Owner-derived; not an extra provider intake field.
	return c

func _media(actor: String, ticket: Dictionary, from: Vector3, to: Vector3, mode: String, p: Dictionary, planning := true, path: Array = [], shape: Dictionary = {}, contact: Dictionary = {}) -> Dictionary:
	var points: Array = [from,to] if path.is_empty() else path
	if shape.is_empty():
		var physical: Dictionary = _core.get_ref().enemies.placement.sensory_pose(_scope,actor,ticket)
		if not physical.ok: return physical
		shape = physical.shape
	var c := _call("movement_media",{"session":_scope,"actor":actor,"layout_ticket":ticket,"from":from,"to":to,"path":points.duplicate(),"shape":shape.duplicate(),"mode":mode,"planning":planning,"contact":contact.duplicate(true)})
	return _checked_media(c,ticket,points,shape,mode,p,planning)

func _media_record(c: Dictionary) -> Dictionary:
	if not c.ok: return c
	if not E.keys(c,["ok","revision","bounds","water","hazards","provenance"]) or not E.N.integer(c.revision,1,1000000000) or not c.bounds is AABB or not c.water is Array or c.water.size() > 64 or not E.ids(c.hazards) or not c.provenance is String or c.provenance.is_empty(): return failure("invalid_medium")
	for volume in [c.bounds]+c.water:
		if not volume is AABB or not volume.position.is_finite() or not volume.size.is_finite() or volume.size.x <= 0 or volume.size.y <= 0 or volume.size.z <= 0 or volume.position.abs().length() > 16384 or volume.size.length() > 32768: return failure("invalid_medium_bounds")
	return c

func _checked_media(c: Dictionary, ticket: Dictionary, points: Array, shape: Dictionary, mode: String, p: Dictionary, planning: bool) -> Dictionary:
	var record := _media_record(c)
	if not record.ok: return record
	var extent := Vector3(float(shape.radius),float(shape.height)*0.5,float(shape.radius))
	var geometry: Object = _core.get_ref().enemies.placement.assembly
	var loaded: Dictionary = geometry.actor_environment_facts(ticket) if geometry.has_method("actor_environment_facts") else geometry.actor_environment(ticket)
	if not loaded.get("ok",false): return failure("loaded_geometry_unavailable")
	for position: Vector3 in points:
		if not loaded.bounds.has_point(position-extent) or not loaded.bounds.has_point(position+extent): return failure("outside_loaded_geometry")
		if not c.bounds.has_point(position-extent) or not c.bounds.has_point(position+extent): return failure("outside_media_scope")
	if mode == "aquatic":
		var enclosed := false
		for water in c.water:
			if not water is AABB: return failure("invalid_water")
			var all_inside := true
			for position: Vector3 in points:
				if not water.has_point(position-extent) or not water.has_point(position+extent): all_inside = false; break
			if all_inside: enclosed = true
		if not enclosed: return failure("water_boundary")
	if planning and p.hazard_policy == "avoid" and not c.hazards.is_empty(): return failure("hazard_avoided")
	return c

## Same-operation owner facts. The exact encounter implementation reads the
## level directly from CHAR. No external observation needs corroboration here.
## The loaded environment came from the same LOC view as the initial MOVE pose.
func _stock_fragment(actor: String, a: Dictionary, intent: Dictionary, p: Dictionary, pose: Dictionary, idle: bool) -> Dictionary:
	if not current(): return failure("provider_unavailable")
	var prepare: bool = not _timed_preparation or _elapsed >= int(_states[actor].get("preparation",{}).get("next_ns",0))
	var plan: Dictionary = _provider.get_ref().movement_fragment(_scope,actor,intent.target,intent.track.get("observation",{}),prepare,a.layout_ticket,pose,idle)
	if not current() or (idle and not plan.ok): return failure("provider_failure")
	if not plan.ok: return plan
	plan.context = _prepare_decision(_permissions(plan.context,actor),actor,intent,p)
	if not plan.context.ok: return plan.context
	if not idle:
		var media := _media_record(plan.media)
		if not media.ok: return media
		if p.mode not in ["ground","air"] or not media.water.is_empty() or not media.hazards.is_empty(): plan.media = {}
	return plan

## Invocation-local context/media read. The selected provider explicitly opts in
## to route-independent pure facts. No read survives a later provider handoff.
func _fragment_context(actor: String, a: Dictionary, intent: Dictionary, p: Dictionary, idle := false) -> Dictionary:
	var provider: RefCounted = _provider.get_ref()
	var no_pursuit: bool = intent.target.is_empty() or intent.get("destination",{}).is_empty() or intent.track.get("remaining",0) <= 0
	var waiting: bool = _elapsed < int(_states.get(actor,{}).get("retry",0))
	if idle and (no_pursuit or waiting) and not knocked_back(actor) and provider.has_method("prepared_idle_movement_queries") and provider.prepared_idle_movement_queries() == true:
		var current := _context(actor,intent)
		return {"ok":true,"context":current,"media":{}} if current.ok else current
	if not _provider.get_ref().has_method("movement_plan_context"):
		var c := _context(actor,intent)
		return {"ok":true,"context":c,"media":{}} if c.ok else c
	var request := _decision_request(actor,intent); request.layout_ticket = a.layout_ticket
	var plan := _call("movement_plan_context",request)
	if not plan.ok: return plan
	if typeof(plan.get("available")) == TYPE_BOOL and not plan.available and E.keys(plan,["ok","available"]):
		var c := _context(actor,intent)
		return {"ok":true,"context":c,"media":{}} if c.ok else c
	if not E.keys(plan,["ok","context","media"]) or not plan.context is Dictionary or not plan.media is Dictionary: return failure("invalid_movement_plan_context")
	if typeof(plan.context.get("ok")) != TYPE_BOOL or typeof(plan.media.get("ok")) != TYPE_BOOL: return failure("invalid_movement_plan_context")
	var restrictions := _decision_context(plan.context,actor,intent)
	if not restrictions.ok: return restrictions
	var mode: String = p.mode if restrictions.mode == "profile" else restrictions.mode
	# Validate the record, not an unplanned route. Nonempty/other-mode media must
	# reach the ordinary route-specific checks rather than reject the whole domain.
	var media := _checked_media(plan.media,a.layout_ticket,[],a.body,"ground",p,false)
	if not media.ok: return media
	return {"ok":true,"context":restrictions,"media":media if mode in ["ground","air"] and media.water.is_empty() and media.hazards.is_empty() else {}}

## Local bookkeeping and RULE draws precede this operation. There is no provider
## callback from fragment context through the full physical probe/commit.
func _try_direct(actor: String, a: Dictionary, s: Dictionary, intent: Dictionary, media: Dictionary, p: Dictionary, mode: String, motion: Vector3, ns: int, desired: Vector3, actual: Dictionary, clean_intent: bool) -> Dictionary:
	if media.is_empty(): return {"ok":true,"available":false}
	var core: RefCounted = _core.get_ref()
	# On the first fragment with no pending contact, only owner reads, local
	# bookkeeping, pure provider facts and RULE draws followed the initial intent.
	# Later fragments/recovered callbacks still refresh prediction/pursuit.
	if not clean_intent:
		var latest: Dictionary = core.sensing.movement_intent(_scope,actor)
		if not latest.ok or latest.target != intent.target or latest.destination != intent.destination or latest.track.get("remaining",0) <= 0: return failure("pursuit_changed")
	var start_ns: int = _elapsed-int(_packet.elapsed_ns)+int(s.done)
	var forward: Vector3 = preload("res://scripts/rule/npc_turning.gd").step(actual.forward,desired,start_ns,start_ns+ns,Data.turning_policy(p),motion.length_squared() < 1e-12)
	var request := {"session":_scope,"actor":actor,"layout_ticket":a.layout_ticket,"sequence":s.sequence+1,"from":actual.position,"motion":motion,"forward":forward,"mode":mode}
	var result: Dictionary = core.enemies.placement.try_advance_actor(self,request,p.surface,media.bounds)
	if result.ok:
		result.forward = forward
		# This pure dry proof spans the entire atomic commit, without a callback.
		# There is no contact work to create or classify a second time afterward.
		result.media_settled = result.get("committed",false)
	return result

func _recover_contact(actor: String, s: Dictionary, p: Dictionary) -> Dictionary:
	if not s.pending_media.is_empty():
		var segment: Dictionary = s.pending_media
		var contacted := _media(actor,s.ticket,segment.from,segment.to,segment.mode,p,false,segment.path,segment.shape,segment.clock)
		if not contacted.ok: return contacted
		if not contacted.hazards.is_empty():
			s.pending = {"session":_scope,"actor":actor,"layout_ticket":s.ticket.duplicate(true),"id":segment.id,"position":segment.to,"path":segment.path.duplicate(),"shape":segment.shape.duplicate(),"clock":segment.clock.duplicate(true),"hazards":contacted.hazards.duplicate(),"revision":contacted.revision}
		s.pending_media.clear()
	if not s.pending.is_empty():
		var ack := _call("movement_contact",s.pending)
		if not ack.ok: return ack
		s.pending.clear()
	return {"ok":true}

func _draw(s: Dictionary, key: String, bound: int) -> Dictionary:
	if s.draws.has(key): return {"ok":true,"value":s.draws[key]}
	var lease: Dictionary = _core.get_ref().randomness.source(_scope,self,"npc-tactics")
	if not lease.ok: return lease
	var result: Dictionary = lease.source.bounded(bound)
	if result.ok: s.draws[key] = result.value
	return result

func _tactic(s: Dictionary, intent: Dictionary, c: Dictionary, p: Dictionary, a: Dictionary, position: Vector3, destination: Vector3) -> Dictionary:
	var delta := destination-position
	if (p.mode if c.mode == "profile" else c.mode) == "ground": delta.y = 0
	var forward := Vector3(delta.x,0,delta.z).normalized()
	if forward.length_squared() < 0.5: forward = s.forward
	var distance := delta.length()
	var base := {"ok":true,"motion":delta.normalized(),"forward":forward,"multiplier":1.0,"kind":"approach"}
	if not _core.get_ref().sensing.enhanced or not p.enhanced_positioning:
		if distance <= float(p.spacing): base.motion = Vector3.ZERO; base.kind = "face"
		return base
	var observed: Dictionary = c.observed
	var fresh_visible: bool = intent.track.get("observation",{}).get("sense") == "sight" and intent.track.get("observation",{}).get("simulation_ns") == _core.get_ref().sensing._elapsed
	var forced := not fresh_visible
	if fresh_visible and not observed.is_empty(): forced = observed.paralyzed or observed.facing_away or (intent.target == _core.get_ref().player_actor and (observed.bow or observed.weapon_sheathed))
	if forced and distance > float(p.spacing): return base
	if distance < float(p.crowded) and not forced: return base.merged({"motion":-delta.normalized(),"kind":"backstep","multiplier":float(p.backstep_multiplier)},true)
	if distance > float(p.spacing)*float(p.approach_multiplier) and s.choice.get("kind") != "retreat": return base
	if s.choice.is_empty():
		var strafe := _draw(s,"strafe",int(p.strafe_chance.denominator))
		if not strafe.ok: return strafe
		var interval := _draw(s,"interval",int(p.decision_ns)+1)
		if not interval.ok: return interval
		var side := _draw(s,"side",2)
		if not side.ok: return side
		var kind := "approach"
		var retreat := 1.0
		if not forced and p.level_retreat:
			if observed.is_empty(): return failure("visible_target_facts_unavailable")
			var roll := _draw(s,"level",10)
			if not roll.ok: return roll
			var m := clampi(int(float(a.level-int(observed.level))/2.0),-4,4)
			var r := m+int(roll.value)
			if r <= 4: kind = "retreat"; retreat = 2.25*(1.0+0.25*(2-r))
		if int(strafe.value) < int(p.strafe_chance.numerator): kind = "strafe"
		s.choice = {"kind":kind,"side":int(side.value)*2-1,"retreat":retreat}
		s.until = _elapsed+int(p.decision_ns)+int(interval.value)
	var chosen: Dictionary = s.choice
	match chosen.kind:
		"strafe": return base.merged({"motion":forward.cross(Vector3.UP)*chosen.side,"kind":"strafe","multiplier":float(p.strafe_multiplier)},true)
		"retreat":
			if forced:
				if distance <= float(p.spacing): base.motion = Vector3.ZERO; base.kind = "face"
				return base # Reinterpret the retained choice without a new draw.
			if distance < float(p.spacing)*float(chosen.retreat): return base.merged({"motion":-delta.normalized(),"kind":"retreat","multiplier":float(p.backstep_multiplier)},true)
			return base.merged({"motion":Vector3.ZERO,"kind":"hold"},true)
	if distance <= float(p.spacing): base.motion = Vector3.ZERO; base.kind = "face"
	return base

func _probe(actor: String, ticket: Dictionary, motion: Vector3, p: Dictionary, mode: String, clearance_height := 0.0, require_clear_route := false) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	var pose: Dictionary = core.enemies.placement.sensory_pose(_scope,actor,ticket)
	if not pose.ok: return pose
	var physical: Dictionary = core.enemies.placement.probe_motion(self,_scope,actor,ticket,motion,p.surface,mode,clearance_height)
	if not physical.ok: return physical
	if require_clear_route and physical.get("deflected",false): return failure("route_deflected")
	var medium := _media(actor,ticket,physical.path[0],physical.position,mode,p,true,physical.path,physical.shape)
	return physical.merged({"media":medium},true) if medium.ok else medium

static func _detour_motion(direct: Vector3, index: int, metres: float) -> Vector3:
	var angle := (1 if index%2 == 0 else -1)*float(index/2+1)*PI/8.0
	return direct.rotated(Vector3.UP,angle)*metres

static func _can_resize(a: Dictionary, p: Dictionary) -> bool:
	return p.automatic_clearance and float(a.body.height) > float(p.clearance_height) and float(p.clearance_height) >= float(a.body.radius)*2

## After a failed dry step, only a callback-free first fragment may keep
## planning facts. Door, clearance and provider routes retain priority.
func _stock_ground_route(actor: String, a: Dictionary, p: Dictionary, start: Vector3, destination: Vector3, bounds: AABB) -> Dictionary:
	var delta := destination-start
	delta.y = 0
	if delta.length_squared() <= 1e-12 or p.detour_probes == 0 or _provider.get_ref().has_method("movement_route"):
		return {"ok":true,"available":false}
	var direct := delta.normalized()
	var options: Array[Vector3] = []
	for index in int(p.detour_probes): options.append(_detour_motion(direct,index,p.detour_metres))
	return _core.get_ref().enemies.placement.first_ground_route(self,_scope,actor,a.layout_ticket,start,options,p.surface,bounds)

## At a reached waypoint, avoid immediately sliding back along the same
## low edge. Count the direct leg in the budget, then turn toward the
## side just travelled. No wall history or clearance survives this query.
func _continue_edge(actor: String, a: Dictionary, p: Dictionary, start: Vector3, destination: Vector3, waypoint: Vector3, bounds: AABB) -> Dictionary:
	var direct := (destination-start).slide(Vector3.UP)
	var heading := (waypoint-start).slide(Vector3.UP)
	if direct.length() <= p.spacing or heading.is_zero_approx(): return {}
	var turn := direct.signed_angle_to(heading,Vector3.UP)
	if absf(turn) < PI/8 or absf(turn) > PI*0.875: return {}
	var leg := direct.limit_length(float(p.detour_metres))
	var options: Array[Vector3] = [leg]
	for index in range(1,mini(int(p.detour_probes),7)):
		options.append(leg.rotated(Vector3.UP,signf(turn)*index*PI/8))
	return _core.get_ref().enemies.placement.first_ground_route(self,_scope,actor,a.layout_ticket,start,options,p.surface,bounds,true)

## Clearance and first-solid door handling have already had their turn.
## Requalify after the last handoff. No medium, body, support or space
## observation from the direct attempt is valid for this search.
func _ground_after_obstruction(actor: String, a: Dictionary, p: Dictionary, start: Vector3, destination: Vector3) -> Dictionary:
	if p.detour_probes == 0: return {}
	var medium := _dry_after_obstruction(actor,a)
	if medium.is_empty(): return {}
	var search := _stock_ground_route(actor,a,p,start,destination,medium.bounds)
	return search if search.ok and search.available else {}

func _dry_after_obstruction(actor: String, a: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if not current() or core.movement != self or knocked_back(actor): return {}
	var provider: RefCounted = _provider.get_ref()
	if (provider.get_script() == null or provider.get_script().resource_path != "res://scripts/session/m2_encounter_facts.gd"
			or not provider.prepared_movement_queries(core)): return {}
	var medium := _media_record(provider.movement_media({"session":_scope,"actor":actor,"layout_ticket":a.layout_ticket}))
	if not medium.ok or not medium.water.is_empty() or not medium.hazards.is_empty(): return {}
	return medium

func _blocked(actor: String, s: Dictionary, intent: Dictionary, p: Dictionary, a: Dictionary, destination: Vector3, checked: Dictionary, exhausted_flight := false) -> Dictionary:
	var door := _doors(actor,s,intent,p,a,destination)
	if not door.ok: return door
	var delay := int(p.retry_ns)
	if exhausted_flight:
		delay = Data.blocked_flight_interval(p,_core.get_ref().actors.definitions,a.movement)
	s.retry = _elapsed+delay
	return _finish(s,{"ok":true,"kind":"blocked_wait","reason":checked.get("kind","blocked"),"door":door})

func _doors(actor: String, s: Dictionary, intent: Dictionary, p: Dictionary, a: Dictionary, destination: Vector3) -> Dictionary:
	_bash_intents.erase(actor)
	var core: RefCounted = _core.get_ref()
	var pose: Dictionary = core.enemies.placement.sensory_pose(_scope,actor,a.layout_ticket)
	if not pose.ok: return pose
	var r := {"session":_scope,"actor":actor,"target":intent.target,"layout_ticket":a.layout_ticket,"position":pose.position,"destination":destination}
	var door := _call("movement_door",r)
	if not door.ok: return door
	var fresh: Dictionary = core.enemies.movement_actor(_scope,actor,true)
	var pursuit: Dictionary = core.sensing.movement_intent(_scope,actor)
	if not fresh.ok or fresh.layout_ticket != a.layout_ticket or not pursuit.ok or pursuit.target != intent.target or pursuit.destination.is_empty(): return failure("stale_door_route")
	if typeof(door.get("found")) != TYPE_BOOL: return failure("invalid_door")
	if not door.found: return {"ok":true,"kind":"no_door"}
	if not E.keys(door,["ok","found","id","revision","position","closed","moving","locked","held","bash_eligible","useful","provenance"]) or not E.IDs.valid_id(door.id) or not E.N.integer(door.revision,1,1000000000) or not door.position is Vector3 or not door.position.is_finite(): return failure("invalid_door")
	if not door.provenance is String or door.provenance.is_empty(): return failure("invalid_door")
	for field in ["found","closed","moving","locked","held","bash_eligible","useful"]:
		if typeof(door[field]) != TYPE_BOOL: return failure("invalid_door")
	if not door.useful or pose.position.distance_to(door.position) > float(p.door_reach) or not door.closed or door.moving: return {"ok":true,"kind":"door_wait"}
	var kind := ""
	if p.open_doors and not door.locked and not door.held: kind = "open"
	var visible: bool = intent.track.get("observation",{}).get("sense") == "sight" and intent.track.get("observation",{}).get("simulation_ns") == core.sensing._elapsed
	if p.bash_doors and core.sensing.enhanced and door.locked and door.bash_eligible and not visible: kind = "bash"
	if kind.is_empty(): return {"ok":true,"kind":"door_ineligible"}
	# Stable request across callbacks/retry. COMBAT alone admits a new cadence.
	var key: String = str(_packet.get("interval",core.sensing._last_packet.get("interval",-1)))+":"+door.id+":"+str(door.revision)+":"+kind
	if s.doors.has(key): return s.doors[key].duplicate(true)
	r.merge({"door":door.id,"revision":door.revision,"purpose":kind,"request":actor+":"+key},true)
	if kind == "bash" and core.combat.available():
		_bash_intents[actor] = r.duplicate(true)
		return {"ok":true,"kind":"combat_bash_intent","admitted":false}
	_door_request = r.duplicate(true)
	var response := _call("movement_"+kind,r)
	_door_request.clear()
	if response.ok: s.doors[key] = response.duplicate(true)
	return response

## DFU EnemyMotor.FindDetour tilts the intended direction up/down and
## turns in 45 degree increments. Keep a deterministic order, omit repeat
## headings and include one steep diagonal for full-body stair clearance.
static func _flight_directions(delta: Vector3, across: Vector3, preferred: float, metres: float) -> Array[Vector3]:
	var options: Array[Vector3] = []
	var heading := delta.normalized()
	# Directly above/below, rotating the same vertical vector would
	# repeat the blocked step. Use the current facing for alternatives.
	if Vector2(heading.x,heading.z).length_squared() < 0.000001: heading = across.normalized()
	for sign_y: float in [preferred,-preferred]:
		options.append((heading+Vector3.UP*0.3*sign_y).normalized()*metres)
	options.append(across+Vector3.UP*preferred*across.length())
	# A reverse waypoint followed by a direct approach oscillates at
	# narrow headers. Stay within the forward hemisphere and check both sides.
	for step: int in [1,-1,2,-2]:
		options.append(heading.rotated(Vector3.UP,step*PI/4.0)*metres)
	return options

## Returns true when a route was selected or all options including level
## flight have been checked. Otherwise the caller still tries level flight.
## A vertical waypoint followed by a level crossing gets below headers before
## approaching an elevated clue again. It grants no door operation or awareness.
func _flight_detour(actor: String, a: Dictionary, s: Dictionary, p: Dictionary, position: Vector3, destination: Vector3, direct: Vector3, dry_bounds: Variant, pace: float, recheck_dry := false) -> bool:
	if not p.has("flight"): return false
	var horizontal := Vector3(destination.x-position.x,0,destination.z-position.z)
	if horizontal.length_squared() < 0.000001: horizontal = s.forward
	var across := horizontal.normalized()*minf(float(p.detour_metres),horizontal.length())
	if across.length() < 0.1: across = horizontal.normalized()*float(p.detour_metres)
	var preferred := -1.0 if destination.y <= position.y else 1.0
	var core: RefCounted = _core.get_ref()
	if (dry_bounds != null or recheck_dry) and Data.local_flight_search(p,core.actors.definitions,a.movement):
		# Door handling is a callback boundary for flyers such as imps.
		# No previous space, media or collision result can cover that handoff.
		var bounds: Variant = dry_bounds if dry_bounds != null else _dry_after_obstruction(actor,a).get("bounds")
		if bounds != null:
			var lift := Vector3.UP*preferred*float(p.flight.vertical_step)
			var lifts: Array[Vector3] = [lift,-lift]
			var turns: Array[float] = [0.0,PI/8.0,-PI/8.0,PI/4.0,-PI/4.0]
			var directions := _flight_directions(destination-position,across,preferred,p.detour_metres)
			var level: Array[Vector3] = []
			var local: Dictionary = core.enemies.placement.first_air_route(self,_scope,actor,a.layout_ticket,position,across,lifts,turns,p.surface,bounds,level,directions)
			if local.ok and local.available:
				if not local.has("route"): return true
				return _flight_waypoint(s,p,pace,local.route,local.length,local.get("end"))
	# Retain the complete grid for authored search fields and ordinary
	# providers. Keep the original method signature for their batch calls.
	var offsets: Array[Vector3] = []
	var angles: Array[float] = [0.0]
	for index in int(p.flight.vertical_probes):
		for sign_y: float in [preferred,-preferred]:
			offsets.append(Vector3.UP*sign_y*float(index+1)*float(p.flight.vertical_step))
	for lateral in range(1,int(p.detour_probes)+1):
		angles.append((1 if lateral%2 == 1 else -1)*float((lateral+1)/2)*PI/8.0)
	if dry_bounds != null:
		var placement: Node = core.enemies.placement
		var level: Array[Vector3] = []
		for index in int(p.detour_probes): level.append(_detour_motion(direct,index,p.detour_metres))
		var plan: Dictionary = placement.first_air_route(self,_scope,actor,a.layout_ticket,position,across,offsets,angles,p.surface,dry_bounds,level)
		if plan.ok and plan.available:
			if not plan.has("route"): return true # Includes the final level search.
			if plan.get("level",false):
				s.route = plan.route; s.has_route = true; s.route_until = _elapsed+Data.route_interval(p)
				return true
			return _flight_waypoint(s,p,pace,plan.route,plan.length,plan.get("end"))
	# Route-specific media, custom providers and clearance keep every callback.
	for offset: Vector3 in offsets:
		var align := position+offset
		var crossing := across.limit_length(8.0-position.distance_to(align))
		var placement: Node = _core.get_ref().enemies.placement
		if not placement.probe_air_route(self,_scope,actor,a.layout_ticket,[align],p.surface).ok: continue
		for angle: float in angles:
			var next := align+crossing.rotated(Vector3.UP,angle)
			var candidate: Dictionary = placement.probe_air_route(self,_scope,actor,a.layout_ticket,[align,next],p.surface)
			if not candidate.ok: continue
			if not _media(actor,a.layout_ticket,position,candidate.position,"air",p,true,candidate.path,candidate.shape).ok: continue
			return _flight_waypoint(s,p,pace,align,position.distance_to(align)+crossing.length(),next)
	# A rising diagonal can fit a stair tunnel when neither square turn fits.
	for offset: Vector3 in offsets:
		for angle: float in angles:
			var next := position+across.rotated(Vector3.UP,angle)+offset
			var candidate: Dictionary = _core.get_ref().enemies.placement.probe_air_route(self,_scope,actor,a.layout_ticket,[next],p.surface)
			if not candidate.ok: continue
			if not _media(actor,a.layout_ticket,position,candidate.position,"air",p,true,candidate.path,candidate.shape).ok: continue
			return _flight_waypoint(s,p,pace,next,position.distance_to(next))
	return false

func _flight_waypoint(s: Dictionary, p: Dictionary, pace: float, point: Vector3, length: float, end: Variant = null) -> bool:
	s.route = point; s.has_route = true
	if end != null: s.air_route = [end]
	else: s.erase("air_route")
	s.route_until = _elapsed+mini(10000000000,maxi(Data.route_interval(p),int(ceil(length/pace*1e9))+int(p.retry_ns)))
	return true

## Death can retire both the actor and its sensing packet during CHAR
## delivery. A retry finishes that exact handoff without asking AI to move.
func finish_retired_landing(packet: Dictionary) -> Dictionary:
	if falls.pending.is_empty(): return {"ok":true,"kind":"sensing-interval-retired"}
	var core: RefCounted = _core.get_ref()
	if _busy or packet != _packet or packet != core._calendar_current or not core.sensing.interval_retired(packet) or _states.has(falls.pending.actor): return failure("unsettled_retired_landing")
	_busy = true
	var result: Dictionary = falls.settle()
	_busy = false
	return result

func advance(packet: Dictionary) -> Dictionary:
	if _busy or not current(): return failure("ineligible_or_stale")
	var core: RefCounted = _core.get_ref()
	if not core.calendar.ordinary_interval_settled(packet) or not (core.calendar_interval_current(packet) or core.combat.settled_interval(packet)) or core.sensing._last_packet != packet: return failure("unsettled_interval")
	if packet == _packet and _result.get("ok",false): return _result.duplicate(true)
	if packet != _packet:
		if packet.interval <= int(_packet.get("interval",-1)) or packet.elapsed_ns <= 0 or packet.elapsed_ns > 1000000000: return failure("interval_capacity_or_stale")
		_packet = packet.duplicate(true)
		_elapsed += int(packet.elapsed_ns)
		for state: Dictionary in _states.values():
			if _elapsed >= int(state.get("preparation",{}).get("next_ns",0)): state.erase("preparation")
			if _elapsed >= int(state.get("route_until",0)): state.has_route = false; state.erase("air_route"); state.erase("route_until")
		_result = {}
	_busy = true
	var results := {}
	update_measurements.clear()
	var scheduled: Array = core.sensing.relevance.scheduled(_scope,packet)
	if not falls.pending.is_empty():
		# Finish contact and the prior landing before any other body can land.
		scheduled = scheduled.duplicate()
		scheduled.erase(falls.pending.actor)
		scheduled.push_front(falls.pending.actor)
	for actor in scheduled:
		var started: int = Time.get_ticks_usec() if measure_updates else 0
		var moved := _advance_actor(actor)
		if measure_updates: update_measurements[actor] = {"usec":Time.get_ticks_usec()-started,"kind":moved.get("kind","")}
		results[actor] = moved
		if not moved.ok:
			_busy = false
			return moved
	_busy = false
	_result = {"ok":true,"actors":results}
	return _result.duplicate(true)

## Only after a rejected dry step. Consult the same current MOVE poses as
## collision, never the previous physics snapshot or a shared door queue.
func _crowded_step(actor: String, a: Dictionary, intent: Dictionary, start: Vector3, destination: Vector3, motion: Vector3, opening: Dictionary, p: Dictionary, mode: String) -> Vector3:
	var passage := Doorway.crossing(opening,start,destination,a.body,p,mode)
	if passage.is_empty(): return motion
	var core: RefCounted = _core.get_ref()
	var margin: float = p.surface.motion_margin
	var radius: float = a.body.radius
	var extent := Vector3(radius,a.body.height*0.5,radius)+Vector3.ONE*margin
	var bounds := AABB(start-extent,extent*2).merge(AABB(start+motion-extent,extent*2))
	var nearest := {}
	var neighbour := ""
	var yielded: bool = _states[actor].get("result",{}).get("kind") == "doorway_yield"
	for other: Dictionary in core.enemies.placement.source_occupants(_scope,a.layout_ticket,bounds):
		if other.actor == actor or opening.size.x >= 2.0*(radius+other.radius+2.0*margin): continue
		if not preload("res://scripts/move/actor_placement.gd").capsule_route_overlaps(start,start+motion,a.body.height,radius,other.position,other.height,other.radius,margin): continue
		# Allow the first turn of a simultaneous arrival. An inactive
		# neighbour must not hold the passage via a stale pursuit clue.
		var prior: Dictionary = _states.get(other.actor,{})
		if prior.is_empty():
			if yielded: continue
		else:
			if prior.interval < _packet.interval-1 or prior.has_route or prior.retry > _elapsed: continue
			var last: Dictionary = prior.get("result",{})
			if last.get("kind") == "doorway_yield":
				if yielded: continue # Mutual waiting must fall back to ordinary avoidance.
			elif last.get("tactic") != "approach" or last.get("travel",Vector3.ZERO) == Vector3.ZERO: continue
		var read: Dictionary = core.sensing.runtime_movement_read(_scope,other.actor)
		var clue: Dictionary = read.intent
		if not clue.ok or clue.target != intent.target or clue.track.get("remaining",0) <= 0: continue
		var goal: Variant = clue.destination.get("position",clue.destination.get("centre"))
		if not goal is Vector3: continue
		var policy: Dictionary = _profiles.get(read.actor.movement,{})
		if policy.is_empty() or policy.detour_probes == 0: continue
		var peer := Doorway.crossing(opening,other.position,goal,other,policy,prior.get("mode",policy.mode),true)
		if peer.is_empty() or passage.side != peer.side: continue
		if nearest.is_empty() or Doorway.precedes(peer,other.actor,nearest,neighbour):
			nearest = peer
			neighbour = other.actor
	if nearest.is_empty(): return motion
	return Doorway.merge_step(opening.frame,passage,nearest,Doorway.precedes(passage,actor,nearest,neighbour),motion)

## NPC owns transformation time. A negative phase is the original form,
## [0,1) is the non-looping transition and 1 is permanent flight.
func wing_phase(actor: String) -> float:
	if not _states.has(actor) or not _states[actor].has("wings"): return -1.0
	var state: Dictionary = _states[actor].wings
	var w: Dictionary = _profiles[state.profile].wings
	if int(state.elapsed) < int(w.target_ns): return -1.0
	return float(int(state.elapsed)-int(w.target_ns))/float(w.transition_ns)

func winged(actor: String) -> bool:
	return wing_phase(actor) == 1.0

func transforming(actor: String) -> bool:
	var phase := wing_phase(actor)
	return phase >= 0.0 and phase < 1.0

static func advance_wings(state: Dictionary, w: Dictionary, elapsed_ns: int, targets_player: bool, hurt: bool) -> void:
	var end := int(w.target_ns)+int(w.transition_ns)
	var now := int(state.elapsed)
	if now >= end: return
	if now < int(w.target_ns):
		if not targets_player: return
		if hurt: now = int(w.target_ns)
	state.elapsed = mini(end,now+elapsed_ns)

static func flight_profile(base: Dictionary) -> Dictionary:
	var effective := base.duplicate()
	effective.mode = "air"
	effective.automatic_clearance = false
	return effective

func _advance_actor(actor: String) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	var sampled: Dictionary = core.sensing.runtime_movement_read(_scope,actor) if core.sensing.has_method("runtime_movement_read") else core.sensing.movement_read(_scope,actor)
	var a: Dictionary = sampled.actor
	var intent: Dictionary = sampled.intent
	if not a.ok: _retire_actor_state(actor); return {"ok":true,"kind":"unavailable"}
	var vital: Dictionary = sampled.vital
	if not vital.ok: return vital
	if not vital.living: _retire_actor_state(actor); return {"ok":true,"kind":"unavailable"}
	if not intent.ok: return intent # Technical sensing failure retains the maneuver.
	if a.get("level") != vital.level:
		a = a.duplicate(); a.level = vital.level
	var read := _profile(actor,a)
	if not read.ok: return read
	var p: Dictionary = read.value
	var prior: Dictionary = _states.get(actor,{})
	var clean_intent: bool = prior.is_empty() or (prior.pending_media.is_empty() and prior.pending.is_empty())
	var provider: RefCounted = _provider.get_ref() if _provider != null else null
	var stock: bool = (clean_intent and provider != null
		and get_script().resource_path == "res://scripts/npc/movement.gd"
		and provider.get_script() != null and provider.get_script().resource_path == "res://scripts/session/m2_encounter_facts.gd"
		and not knocked_back(actor) and provider.prepared_movement_queries(core) and core.movement == self)
	var idle := false
	var pose: Dictionary
	if stock:
		# A changed binding clears the retry below. Never suppress its due plan.
		var waiting: bool = not prior.is_empty() and not prior.has("wings") and _elapsed < int(prior.retry) and prior.target == intent.target and prior.ticket == a.layout_ticket
		var stopped: bool = intent.target.is_empty() or intent.destination.is_empty() or intent.track.get("remaining",0) <= 0
		idle = stopped or waiting
		# A target can remain selected without a useful destination. First
		# heading, possible sight preparation and retry/area checks need pose.
		var needs_transform: bool = prior.is_empty() or not stopped or intent.track.get("observation",{}).get("sense") == "sight"
		pose = core.enemies.placement.movement_pose(_scope,actor,a.layout_ticket,not idle,needs_transform)
	else:
		pose = core.enemies.placement.sensory_pose(_scope,actor,a.layout_ticket)
	if not pose.ok: return pose
	if not _states.has(actor): _states[actor] = {"target":"","ticket":a.layout_ticket.duplicate(true),"mode":"","enhanced":core.sensing.enhanced,"choice":{},"draws":{},"until":0,"retry":0,"sequence":0,"interval":-1,"done":0,"forward":pose.forward,"doors":{},"pending_media":{},"pending":{},"route":Vector3.ZERO,"has_route":false}
	var s: Dictionary = _states[actor]
	if not stock: clean_intent = s.pending_media.is_empty() and s.pending.is_empty()
	var recovered := _recover_contact(actor,s,p)
	if not recovered.ok: return recovered
	if falls.pending.get("actor") == actor:
		var landing: Dictionary = falls.settle()
		if not landing.ok: return landing
		if not _states.has(actor): return {"ok":true,"kind":"defeated"}
		if s.done == _packet.elapsed_ns: return _finish(s,{"ok":true,"kind":"landed"})
	if s.interval == _packet.interval and s.get("complete",false): return s.result.duplicate(true)
	if s.interval != _packet.interval:
		if p.has("wings"):
			if not s.has("wings"): s.wings = {"elapsed":0,"profile":a.movement}
			var targets_player: bool = intent.target == core.player_actor
			var hurt := false
			if targets_player and int(s.wings.elapsed) < int(p.wings.target_ns):
				var health: Dictionary = core.actors.vital_projection(_scope,actor)
				if not health.ok: return health
				hurt = health.current.health < health.maximum.health
			advance_wings(s.wings,p.wings,int(_packet.elapsed_ns),targets_player,hurt)
			if winged(actor) and s.mode != "air":
				s.mode = "air"
				s.choice.clear(); s.draws.clear(); s.has_route = false
				s.until = 0; s.retry = 0; s.erase("preparation"); s.erase("route_until")
		s.interval = _packet.interval; s.done = 0; s.complete = false; s.doors.clear()
	if s.has("wings") and winged(actor): p = flight_profile(p)
	if s.ticket != a.layout_ticket or s.target != intent.target:
		s.ticket = a.layout_ticket.duplicate(true); s.target = intent.target; s.choice.clear(); s.draws.clear(); s.has_route = false; s.erase("air_route"); s.until = 0; s.retry = 0; s.erase("preparation"); s.erase("route_until")
	if not stock:
		idle = clean_intent and (intent.target.is_empty() or intent.destination.is_empty() or intent.track.get("remaining",0) <= 0 or _elapsed < int(s.retry))
	var fragment := _stock_fragment(actor,a,intent,p,pose,idle) if stock else _fragment_context(actor,a,intent,p,idle)
	if not fragment.ok: return fragment
	var c: Dictionary = fragment.context
	var check_flight: bool = falls.checks.erase(actor) and (p.mode if c.mode == "profile" else c.mode) == "air" and c.paralyzed
	if knocked_back(actor) or falls.active.has(actor) or check_flight: return _advance_impulse(actor,s,a,c,p)
	if c.paralyzed or c.knockback:
		s.choice.clear(); s.draws.clear(); s.has_route = false; s.erase("air_route"); s.until = 0; s.retry = 0; s.erase("preparation"); s.erase("route_until")
		return _finish(s,{"ok":true,"kind":"forced_state"})
	if intent.target.is_empty() or intent.destination.is_empty() or intent.track.get("remaining",0) <= 0:
		s.choice.clear(); s.draws.clear(); s.has_route = false; s.erase("air_route"); s.retry = 0; s.erase("preparation"); s.erase("route_until")
		return _finish(s,{"ok":true,"kind":"pursuit_stopped"})
	if s.has("wings") and transforming(actor): return _finish(s,{"ok":true,"kind":"transforming"})
	if c.attack_movement == "hold": return _finish(s,{"ok":true,"kind":"attack_hold"})
	var destination: Variant = intent.destination.get("position",intent.destination.get("centre"))
	if not destination is Vector3 or not destination.is_finite(): return failure("destination_precision")
	if intent.destination.get("precision") == "area" and pose.position.distance_to(destination) <= float(intent.destination.get("radius",0)):
		return _search_area(actor,s,intent,p,pose,destination,c,stock)
	var mode: String = p.mode if c.mode == "profile" else c.mode
	if s.mode != mode or s.enhanced != core.sensing.enhanced:
		s.mode = mode; s.enhanced = core.sensing.enhanced; s.choice.clear(); s.draws.clear(); s.has_route = false; s.erase("air_route"); s.until = 0; s.retry = 0; s.erase("preparation"); s.erase("route_until")
	if _elapsed >= int(s.until): s.choice.clear(); s.draws.clear(); s.until = _elapsed+int(p.decision_ns)
	if _elapsed < int(s.retry): return _finish(s,{"ok":true,"kind":"wait"})
	# Sample the same CHAR read as level. Never mutate the cached profile.
	# The supported locomotion envelope remains 0.05..8 m/s.
	var pace: float = float(p.speed)
	if p.get("speed_per_point",0) > 0:
		if not E.number(vital.get("speed"),-1000000,1000000): return failure("missing_live_speed")
		pace = clampf(pace+float(p.speed_per_point)*float(vital.speed),0.05,8.0)
	var last := {"ok":true,"kind":"hold"}
	var first_fragment := true
	while s.done < int(_packet.elapsed_ns):
		var stock_start := first_fragment and stock
		if not first_fragment or not stock:
			pose = core.enemies.placement.sensory_pose(_scope,actor,a.layout_ticket)
			if not pose.ok: return pose
		# Since the context above, only local bookkeeping and this pure MOVE
		# projection ran. Reuse it for the first fragment. Later fragments and
		# the pre-commit check still refresh after every provider/movement handoff.
		if not first_fragment:
			fragment = _fragment_context(actor,a,intent,p)
			if not fragment.ok: return fragment
			c = fragment.context
			clean_intent = false
		first_fragment = false
		if c.paralyzed or c.knockback:
			s.choice.clear(); s.draws.clear(); s.has_route = false; s.erase("air_route"); s.until = 0; s.retry = 0; s.erase("preparation"); s.erase("route_until")
			return _finish(s,{"ok":true,"kind":"forced_state"})
		if c.attack_movement == "hold": return _finish(s,{"ok":true,"kind":"attack_hold"})
		mode = p.mode if c.mode == "profile" else c.mode
		if s.mode != mode:
			s.mode = mode; s.choice.clear(); s.draws.clear(); s.has_route = false; s.erase("air_route"); s.until = 0; s.retry = 0; s.erase("preparation"); s.erase("route_until")
		if not s.has_route: s.erase("air_route")
		if s.has_route and _elapsed >= int(s.get("route_until",0)): s.has_route = false; s.erase("air_route"); s.erase("route_until")
		# A high ray can also clear a stair riser. Keep ordinary steering
		# for clues outside the body's vertical span plus one ground step.
		var local_edge: bool = (s.has_route and mode == "ground" and stock_start and not fragment.media.is_empty()
				and not provider.has_method("movement_route")
				and destination.y <= pose.position.y+a.body.height*0.5+p.surface.step_up
				and destination.y >= pose.position.y-a.body.height*0.5-p.surface.step_down)
		if s.has_route and pose.position.distance_to(s.route) < (0.05 if mode == "air" else 0.3):
			if mode == "air" and not s.get("air_route",[]).is_empty(): s.route = s.air_route.pop_front()
			elif local_edge and p.detour_probes >= 2 and provider.movement_opening(_scope,a.layout_ticket,pose.position).is_empty():
				var next := _continue_edge(actor,a,p,pose.position,destination,s.route,fragment.media.bounds)
				if not next.get("ok",true): return next
				s.has_route = next.has("route")
				if s.has_route:
					s.route = next.route
					s.route_until = _elapsed+Data.route_interval(p)
				else: s.erase("route_until")
			else: s.has_route = false; s.erase("air_route"); s.erase("route_until")
		var route_destination: Vector3 = s.route if s.has_route else destination
		var tactic: Dictionary
		if s.has_route:
			var direction: Vector3 = route_destination-pose.position
			if mode == "ground": direction.y = 0
			tactic = {"ok":true,"motion":direction.normalized(),"forward":Vector3(direction.x,0,direction.z).normalized(),"multiplier":1.0,"kind":"detour"}
			if tactic.forward.length_squared() < 0.5: tactic.forward = s.forward
			# A lateral step can otherwise turn a visible opponent behind
			# us and immediately lose the route to an area search. Keep
			# facing the accepted visual clue while moving away from it.
			if local_edge:
				var visual: Dictionary = intent.track.get("observation",{})
				var bearing: Vector3 = (destination-pose.position).slide(Vector3.UP)
				if visual.get("sense") == "sight" and not bearing.is_zero_approx() and direction.dot(bearing) <= 0:
					tactic.forward = bearing.normalized()
		else: tactic = _tactic(s,intent,c,p,a,pose.position,route_destination)
		if not tactic.ok: return tactic
		# Keep the tactical clock and draws. At melee spacing a wall can
		# still separate us from a lost sighting. Approach only that point
		# until the line clears. Crowd occlusion keeps normal positioning.
		var point_distance := 0.0
		if mode == "ground" and tactic.kind in ["face","strafe"]:
			var seen: Dictionary = intent.track.get("observation",{})
			if seen.get("sense") == "sight" and seen.simulation_ns < core.sensing._elapsed:
				var distance := Vector2(destination.x-pose.position.x,destination.z-pose.position.z).length()
				if distance > 0.3:
					var barrier: Dictionary = core.enemies.placement.static_route_blocker(self,_scope,actor,a.layout_ticket,pose.position,destination)
					if not barrier.ok: return barrier
					if barrier.blocked:
						point_distance = distance
						tactic.kind = "approach"; tactic.motion = tactic.forward; tactic.multiplier = 1.0
		var ns := mini(50000000,int(_packet.elapsed_ns)-int(s.done))
		var speed: float = pace*float(tactic.multiplier)
		if c.attack_movement == "reduced" and (core.sensing.enhanced or not p.get("enhanced_slowdown_only",false)): speed *= float(c.attack_multiplier)*(1.0 if c.get("casting",false) else float(p.attack_multiplier))
		var motion: Vector3 = tactic.motion*speed*(float(ns)/1e9)
		if mode == "ground": motion.y = 0
		elif s.has_route: motion = motion.limit_length(pose.position.distance_to(s.route))
		if point_distance > 0.0: motion = motion.limit_length(point_distance)
		elif tactic.kind == "approach": motion = motion.limit_length(maxf(0,pose.position.distance_to(destination)-float(p.spacing)))
		# Correct only an ordinary approach. Keep the same speed, tactical
		# clock and full MOVE admission, including on a failed correction.
		var opening: Dictionary
		if (stock_start and tactic.kind == "approach" and not fragment.media.is_empty()
				and p.detour_probes > 0 and not provider.has_method("movement_route") and not motion.is_zero_approx()):
			opening = provider.movement_opening(_scope,a.layout_ticket,pose.position)
			if not opening.is_empty():
				var adjusted := Doorway.step(opening,pose.position,destination,motion,a.body,p,mode)
				if adjusted != motion:
					motion = adjusted
					tactic.forward = Vector3(motion.x,0,motion.z).normalized()
		var attempt := _try_direct(actor,a,s,intent,fragment.media,p,mode,motion,ns,tactic.forward,pose,clean_intent)
		if not attempt.ok: return attempt
		if not opening.is_empty() and attempt.get("available",false) and not attempt.committed and attempt.checked.get("kind") in ["occupied","blocked"]:
			var merge := _crowded_step(actor,a,intent,pose.position,destination,motion,opening,p,mode)
			if merge.is_zero_approx(): return _finish(s,{"ok":true,"kind":"doorway_yield"})
			if merge != motion:
				motion = merge
				if motion.dot(destination-pose.position) > 0.0:
					tactic.forward = Vector3(motion.x,0,motion.z).normalized()
				attempt = _try_direct(actor,a,s,intent,fragment.media,p,mode,motion,ns,tactic.forward,pose,true)
				if not attempt.ok: return attempt
		if (stock_start and attempt.get("available",false) and not attempt.committed
				and mode == "ground" and tactic.kind in ["approach","detour"]
				and not (_can_resize(a,p) or p.open_doors or p.bash_doors)):
			var search := _stock_ground_route(actor,a,p,pose.position,destination,fragment.media.bounds)
			if not search.ok: return search
			if search.available:
				s.has_route = search.has("route"); s.erase("air_route"); s.erase("route_until")
				if not s.has_route: return _blocked(actor,s,intent,p,a,destination,attempt.checked)
				s.route = search.route; s.route_until = _elapsed+Data.route_interval(p)
				# The first step can fail even on a clear long route. Preserve the
				# original desired facing, including on a route refresh.
				var route_delta: Vector3 = s.route-pose.position
				route_delta.y = 0
				motion = route_delta.normalized()*speed*(float(ns)/1e9)
				attempt = _try_direct(actor,a,s,intent,fragment.media,p,mode,motion,ns,tactic.forward,pose,true)
				if not attempt.ok: return attempt
				if not attempt.committed: return _blocked(actor,s,intent,p,a,destination,attempt.checked)
				tactic.kind = "detour"
		var dry_flight: Variant = null
		if (mode == "air" and stock_start and attempt.get("available",false) and not attempt.committed
				and not _can_resize(a,p) and not p.open_doors and not p.bash_doors and not provider.has_method("movement_route")):
			dry_flight = fragment.media.bounds
		fragment.media = {} # Authorization is consumed before any fallback callback.
		var forward: Vector3 = attempt.get("forward",tactic.forward)
		var checked: Dictionary = attempt.checked if attempt.get("available",false) else _probe(actor,a.layout_ticket,motion,p,mode)
		if attempt.get("committed",false): last = attempt.result
		else:
			if not checked.ok and _can_resize(a,p):
				var smaller := _probe(actor,a.layout_ticket,motion,p,mode,float(p.clearance_height))
				if smaller.ok:
					var resized: Dictionary = core.enemies.placement.clearance(self,_scope,actor,a.layout_ticket,float(p.clearance_height),p.surface)
					if resized.ok: checked = smaller
			if not checked.ok and s.has_route: s.has_route = false; s.erase("air_route"); s.erase("route_until")
			if not checked.ok and tactic.kind in ["approach","detour"]:
				# A useful closed door takes precedence over skirting its frame.
				# Keep the first-solid LOC query and existing capability/reach rules.
				if p.open_doors or p.bash_doors:
					var door := _doors(actor,s,intent,p,a,destination)
					if not door.ok: return door
					if door.get("kind") in ["moving","combat_bash_intent"]:
						s.retry = _elapsed+int(p.retry_ns)
						return _finish(s,{"ok":true,"kind":"blocked_wait","reason":checked.get("kind","blocked"),"door":door})
				var direct: Vector3 = destination-pose.position
				if mode == "ground": direct.y = 0
				direct = direct.normalized()
				if s.has_route and pose.position.distance_to(s.route) < 0.3: s.has_route = false; s.erase("air_route")
				if not s.has_route and _provider.get_ref().has_method("movement_route"):
					var extension := _call("movement_route",{"session":_scope,"actor":actor,"target":intent.target,"layout_ticket":a.layout_ticket,"content":_content,"from":pose.position,"destination":intent.destination.duplicate(true),"mode":mode})
					if not extension.ok: return extension
					if not extension.get("points") is Array or extension.points.size() > 16: return failure("invalid_route_extension")
					for point in extension.points:
						if not point is Vector3 or not point.is_finite() or point.distance_to(pose.position) > 8.0: return failure("invalid_route_extension")
					if not extension.points.is_empty():
						var candidate := _probe(actor,a.layout_ticket,extension.points[0]-pose.position,p,mode,0.0,true)
						if candidate.ok and candidate.position.distance_to(pose.position) > 0.3: s.route = candidate.position; s.has_route = true; s.route_until = _elapsed+Data.route_interval(p)
				var searched := false
				if not s.has_route and mode == "air":
					var recheck_dry: bool = dry_flight == null and stock and not _can_resize(a,p) and not _provider.get_ref().has_method("movement_route")
					# Level options must not retain a blocked pitch.
					direct = Vector3(direct.x,0,direct.z).normalized()
					searched = _flight_detour(actor,a,s,p,pose.position,destination,direct,dry_flight,pace,recheck_dry)
				if not s.has_route and mode == "ground" and stock_start and (_can_resize(a,p) or p.open_doors or p.bash_doors):
					var plan := _ground_after_obstruction(actor,a,p,pose.position,destination)
					searched = not plan.is_empty()
					if plan.has("route"):
						s.route = plan.route; s.has_route = true; s.route_until = _elapsed+Data.route_interval(p)
				if not s.has_route and not searched:
					for index in int(p.detour_probes):
						var candidate := _probe(actor,a.layout_ticket,_detour_motion(direct,index,p.detour_metres),p,mode,0.0,true)
						if candidate.ok and candidate.position.distance_to(pose.position) > 0.3: s.route = candidate.position; s.has_route = true; s.route_until = _elapsed+Data.route_interval(p); break
				if s.has_route:
					var route_delta: Vector3 = Vector3(s.route)-pose.position
					if mode == "ground": route_delta.y = 0
					motion = route_delta.normalized()*speed*(float(ns)/1e9)
					if mode == "air": motion = motion.limit_length(route_delta.length())
					checked = _probe(actor,a.layout_ticket,motion,p,mode)
					if checked.ok: tactic.kind = "detour"
			if not checked.ok:
				var exhausted_flight: bool = mode == "air" and not s.has_route and tactic.kind in ["approach","detour"]
				return _blocked(actor,s,intent,p,a,destination,checked,exhausted_flight)
			var actual: Dictionary = core.enemies.placement.sensory_pose(_scope,actor,a.layout_ticket)
			if not actual.ok: return actual
			var latest: Dictionary = core.sensing.movement_intent(_scope,actor)
			if not latest.ok or latest.target != intent.target or latest.destination != intent.destination or latest.track.get("remaining",0) <= 0: return failure("pursuit_changed")
			var restrictions := _context(actor,latest)
			if not restrictions.ok or restrictions != c: return failure("movement_context_changed")
			var start_ns: int = _elapsed-int(_packet.elapsed_ns)+int(s.done)
			forward = preload("res://scripts/rule/npc_turning.gd").step(actual.forward,tactic.forward,start_ns,start_ns+ns,Data.turning_policy(p),motion.length_squared() < 1e-12)
			var request := {"session":_scope,"actor":actor,"layout_ticket":a.layout_ticket,"sequence":s.sequence+1,"from":actual.position,"motion":motion,"forward":forward,"mode":mode}
			last = core.enemies.placement.advance_actor(self,request,p.surface)
			if not last.ok: return last
		s.sequence += 1; s.done += ns; s.forward = forward
		if not core.enemies.placement.release_motion(self,_scope,actor,s.sequence): return failure("motion_delivery_changed")
		last.tactic = tactic.kind
		# Restoration keeps the same sole, only after a full expanded volume check.
		if not native_height_matches(float(last.shape.height),float(a.body.height)):
			core.enemies.placement.clearance(self,_scope,actor,a.layout_ticket,float(a.body.height),p.surface)
		if last.travel.length_squared() > 0 and not attempt.get("media_settled",false):
			s.pending_media = {"from":last.position-last.travel,"to":last.position,"path":last.path.duplicate(),"shape":last.shape.duplicate(),"mode":mode,"id":actor+":"+str(s.sequence),"clock":{"interval":_packet.duplicate(true),"offset_ns":s.done,"duration_ns":ns,"eligible_ns":_elapsed-int(_packet.elapsed_ns)+int(s.done)}}
			var contact := _recover_contact(actor,s,p)
			if not contact.ok: return contact
		# A slide can enter the search area on the very step that touches
		# a door. Stop here before asking for passage or planning more travel.
		if intent.destination.get("precision") == "area" and last.position.distance_to(destination) <= float(intent.destination.radius):
			s.has_route = false; s.erase("air_route"); s.erase("route_until")
			return _finish(s,last)
		# Successful wall sliding still represents an obstruction. Ask before
		# lateral drift loses the door ray. Performed media work is settled first;
		# this callback cannot authorize or erase already committed movement.
		if checked.get("deflected",false) and tactic.kind in ["approach","detour"] and (p.open_doors or p.bash_doors):
			var door := _doors(actor,s,intent,p,a,destination)
			if not door.ok: return door
			if door.get("kind") in ["moving","combat_bash_intent"]:
				s.has_route = false; s.erase("air_route"); s.erase("route_until")
				s.retry = _elapsed+int(p.retry_ns)
				last.door = door
				return _finish(s,last)
	return _finish(s,last)

## Reaching a search area ends travel. Face the clue so a sound behind
## the observer can enter its ordinary sight cone on a later sample.
func _search_area(actor: String, s: Dictionary, intent: Dictionary, p: Dictionary, pose: Dictionary, destination: Vector3, context: Dictionary, stock: bool) -> Dictionary:
	var result := {"ok":true,"kind":"search_area"}
	var bearing := destination-Vector3(pose.position)
	bearing.y = 0
	s.has_route = false; s.erase("air_route"); s.erase("route_until"); s.retry = 0
	if bearing.length_squared() <= 1e-12: return _finish(s,result)
	var start_ns: int = _elapsed-int(_packet.elapsed_ns)+int(s.done)
	var heading: Vector3 = preload("res://scripts/rule/npc_turning.gd").step(pose.forward,bearing.normalized(),start_ns,_elapsed,Data.turning_policy(p),true)
	if heading.is_equal_approx(pose.forward): return _finish(s,result)
	var core: RefCounted = _core.get_ref()
	if not stock:
		var latest: Dictionary = core.sensing.movement_intent(_scope,actor)
		if not latest.ok or latest.target != intent.target or latest.destination != intent.destination or latest.track.get("remaining",0) <= 0: return failure("pursuit_changed")
		var restrictions := _context(actor,latest)
		if not restrictions.ok or restrictions != context: return failure("movement_context_changed")
	var request := {"session":_scope,"actor":actor,"layout_ticket":s.ticket,"sequence":s.sequence+1,"from":pose.position,"motion":Vector3.ZERO,"forward":heading}
	var turned: Dictionary = core.enemies.placement.turn_actor(self,request)
	if not turned.ok: return turned
	s.sequence += 1; s.forward = heading; s.done = _packet.elapsed_ns
	if not core.enemies.placement.release_motion(self,_scope,actor,s.sequence): return failure("motion_delivery_changed")
	return _finish(s,result)

## CapsuleShape3D stores float32 height. Compare its actual representable value,
## preserving genuine one-ULP clearance changes without restoring 0.85 to 0.85.
static func native_height_matches(actual: float, requested: float) -> bool:
	return actual == PackedFloat32Array([requested])[0]

func _finish(s: Dictionary, result: Dictionary) -> Dictionary:
	s.complete = true; s.result = result.duplicate(true)
	return result

func _advance_impulse(actor: String, s: Dictionary, a: Dictionary, c: Dictionary, p: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	var impulse: Dictionary = _impulses.get(actor,{})
	var mode: String = p.mode if c.mode == "profile" else c.mode
	if not impulse.is_empty() and impulse.ticket != a.layout_ticket:
		_impulses.erase(actor)
		return _finish(s,{"ok":true,"kind":"impulse-layout-retired"})
	# Newly admitted force cannot spend the interval preceding the hit. An
	# existing fall still owns that time, even when a second strike arrives.
	var push: bool = not impulse.is_empty() and int(impulse.interval) < int(_packet.interval)
	var caps: Dictionary = falls.control(actor,mode == "air",c.paralyzed)
	var lost_flight: bool = mode == "air" and not caps.controlled
	var forced: bool = mode == "ground" or lost_flight
	if lost_flight and not falls.active.has(actor):
		# Reindexing another timed contribution while already resting is
		# not a second landing. Only probe on loss of flight or a new push.
		lost_flight = not core.enemies.placement.resting_on_ground(self,_scope,actor,a.layout_ticket,p.surface)
	var direction := Vector3.ZERO
	if push:
		direction = impulse.direction
		if forced: direction.y = 0
		if direction == Vector3.ZERO:
			_impulses.erase(actor)
			push = false
		else: direction = direction.normalized()
	s.choice.clear(); s.draws.clear(); s.has_route = false; s.erase("air_route"); s.erase("route_until"); s.erase("preparation")
	s.until = 0; s.retry = 0
	var last := {"ok":true,"kind":"new-impulse" if not impulse.is_empty() else "flight-control"}
	while s.done < int(_packet.elapsed_ns) and (push or falls.active.has(actor) or lost_flight):
		var ns := mini(50000000,int(_packet.elapsed_ns)-int(s.done))
		var request_in_air: bool = falls.active.has(actor) or lost_flight
		if push:
			# Even a custom high speed cannot step over a gap between two
			# supported endpoints. The ordinary 60 Hz stride is already shorter.
			var segment_metres := minf(float(a.body.radius)*0.5,0.25) if forced else 7.999
			var speed_bound := minf(impulse.strength,impulse.policy.speed_cap)
			if speed_bound*ns > segment_metres*1e9:
				ns = maxi(1,int(floor(segment_metres/speed_bound*1e9)))
		var seconds := float(ns)/1e9
		var step := preload("res://scripts/rule/knockback.gd").integrate(impulse.strength,seconds,impulse.policy) if push else {"distance":0.0}
		var pose: Dictionary = core.enemies.placement.sensory_pose(_scope,actor,a.layout_ticket)
		if not pose.ok: return pose
		var request := {"session":_scope,"actor":actor,"layout_ticket":a.layout_ticket,"sequence":s.sequence+1,"from":pose.position,"motion":direction*float(step.distance),"forward":pose.forward,"mode":mode}
		var speed := 0.0
		if forced:
			request.airborne = request_in_air
			request.drop = 0.0
			if request.airborne:
				var descent: Dictionary = falls.descent(actor,pose.position.y-pose.shape.height*0.5,seconds,caps)
				if not descent.ok: return descent
				if caps.levitation and not push:
					last.airborne = true
					break
				request.drop = descent.drop
				speed = descent.speed
			last = core.enemies.placement.advance_forced(self,request,p.surface)
		else:
			last = core.enemies.placement.advance_actor(self,request,p.surface)
		if not last.ok: return last
		s.sequence += 1; s.done += ns
		if push:
			impulse.strength = step.remaining
			if impulse.strength <= 0:
				_impulses.erase(actor)
				push = false
		if not core.enemies.placement.release_motion(self,_scope,actor,s.sequence): return failure("motion_delivery_changed")
		if forced:
			var updated: Dictionary = falls.performed(request,last,speed)
			if not updated.ok: return updated
			lost_flight = false
		if last.travel.length_squared() > 0:
			s.pending_media = {"from":last.position-last.travel,"to":last.position,"path":last.path.duplicate(),"shape":last.shape.duplicate(),"mode":mode,"id":actor+":"+str(s.sequence),"clock":{"interval":_packet.duplicate(true),"offset_ns":s.done,"duration_ns":ns,"eligible_ns":_elapsed-int(_packet.elapsed_ns)+int(s.done)}}
			var contact := _recover_contact(actor,s,p)
			if not contact.ok: return contact
		if not falls.pending.is_empty():
			var settled: Dictionary = falls.settle()
			if not settled.ok: return settled
			if not _states.has(actor): return {"ok":true,"kind":"defeated"}
	return _finish(s,last)

func projection(scope: String, actor: String) -> Dictionary:
	if scope != _scope or not _states.has(actor): return failure("stale")
	var s: Dictionary = _states[actor]
	return {"ok":true,"target":s.target,"choice":s.choice.duplicate(true),"result":s.get("result",{}).duplicate(true),"sequence":s.sequence,"native_save_ready":false}
func retire_scope(scope: String) -> void:
	if scope != _scope: return
	update_measurements.clear()
	_states.clear(); _profiles.clear(); _packet.clear(); _result.clear(); _bash_intents.clear(); _scope = ""; _provider = null; _elapsed = 0
	retired_contacts.clear()
	_impulses.clear(); _impulse_receipts.clear()
	falls.clear()

## A form change keeps the body and therefore its delivered MOVE sequence.
## Discard the former maneuver without retiring this actor's cursor.
func form_changed(owner: Object, scope: String, actor: String) -> void:
	if owner!=_core.get_ref().enemies or scope!=_scope: return
	var prior: Dictionary = _states.get(actor,{})
	_retire_actor_state(actor)
	if prior.is_empty(): return
	_states[actor] = {"target":"","ticket":prior.ticket,"mode":"","enhanced":prior.enhanced,
		"choice":{},"draws":{},"until":0,"retry":0,"sequence":prior.sequence,
		"interval":-1,"done":0,"forward":prior.forward,"doors":{},"pending_media":{},
		"pending":{},"route":Vector3.ZERO,"has_route":false,"complete":true,"result":{"ok":true}}

func actor_unavailable(owner: Object, scope: String, actor: String) -> void:
	if owner != _core.get_ref().enemies or scope != _scope: return
	_retire_actor_state(actor)

func _retire_actor_state(actor: String) -> void:
	_impulses.erase(actor)
	falls.active.erase(actor)
	falls.checks.erase(actor)
	if not _states.has(actor): return
	if not _states[actor].pending.is_empty() or not _states[actor].pending_media.is_empty(): retired_contacts[actor] = {"contact":_states[actor].pending.duplicate(true),"classification":_states[actor].pending_media.duplicate(true)}
	_states.erase(actor)
	_result.clear()

func native_capture() -> Dictionary:
	# MOVE captures live descent with the body. Only a contact already
	# awaiting settlement must stay fenced until its consequence is released.
	if not falls.pending.is_empty(): return failure("unfinished_native_npc_fall")
	if _busy or not retired_contacts.is_empty(): return failure("unsettled_native_npc_motion")
	for state: Dictionary in _states.values():
		if not state.get("complete",false) or not state.pending.is_empty() or not state.pending_media.is_empty(): return failure("unfinished_native_npc_motion")
	var schema := "npc-motion-native-idle-v1" if _states.is_empty() and _bash_intents.is_empty() else "npc-motion-native-settled-v1"
	var payload := preload("res://scripts/save/native_vectors.gd").portable({"schema":schema,"states":_states,"bash":_bash_intents,"impulses":_impulses,"impulse_receipts":_impulse_receipts,"profiles":_profiles,"elapsed":_elapsed},_scope,_core.get_ref().actors.definitions.content_ticket())
	if schema == "npc-motion-native-settled-v1":
		# Completed packet handles cannot authorize work in a new TIME runtime.
		# Preserve results, maneuvers and clocks; force is eligible next real tick.
		for state: Dictionary in payload.states.values(): state.interval = -1
		# Free-space waypoints are transient geometry plans. Preserve current pose,
		# pursuit, heading and clocks; rebuild the route against incoming geometry.
		for state: Dictionary in payload.states.values():
			if state.mode == "air": state.has_route = false; state.route = preload("res://scripts/save/native_vectors.gd").encode(Vector3.ZERO); state.erase("air_route"); state.erase("route_until")
		for impulse: Dictionary in payload.impulses.values(): impulse.interval = -1
	var checked := native_validate(payload)
	if checked.ok: checked = native_observation_clock(payload,_core.get_ref().sensing._elapsed)
	return {"ok":true,"payload":payload} if checked.ok else checked

## Observed timestamps belong to NPC sensing, whose phase can precede MOVE
## when a paid spell choice suspends the rest of an interval. Snapshot links
## validate against that owner, never MOVE's independently delivered clock.
static func native_observation_clock(payload: Dictionary, sensing_elapsed: int) -> Dictionary:
	for state: Dictionary in payload.get("states",{}).values():
		var observed: Dictionary = state.get("preparation",{}).get("observed",{})
		if not observed.is_empty() and not E.N.integer(observed.get("sample_ns"),0,sensing_elapsed): return {"ok":false,"kind":"invalid_native_observation_clock"}
	return {"ok":true}

func native_revision() -> int:
	return hash([_scope,_busy,_states,_bash_intents,_impulses,_impulse_receipts,_elapsed,retired_contacts,falls.active.keys(),falls.pending])

func native_validate(payload: Dictionary) -> Dictionary:
	var records = preload("res://scripts/save/native_records.gd")
	var schema: String = payload.get("schema","")
	if schema not in ["npc-motion-native-idle-v1","npc-motion-native-settled-v1"] or not records.shape(payload,schema,["states","bash","impulses","impulse_receipts","profiles"],["elapsed"]): return failure("invalid_native_npc_motion")
	if not payload.bash.is_empty() or (schema == "npc-motion-native-idle-v1" and not payload.states.is_empty()): return failure("required_native_active_npc_motion_provider")
	if not records.definitions(_core.get_ref().actors.definitions,Data.DOMAIN,"profiles",payload.profiles): return failure("incompatible_native_npc_motion_policy")
	var decoded: Dictionary = preload("res://scripts/save/native_vectors.gd").decode(payload,{})
	for actor in decoded.states:
		var s: Variant = decoded.states[actor]
		if not E.IDs.valid_id(actor) or not s is Dictionary or not E.keys(_without_preparation(s),["target","ticket","mode","enhanced","choice","draws","until","retry","sequence","interval","done","forward","doors","pending_media","pending","route","has_route","complete","result"]): return failure("invalid_native_npc_motion_state")
		if s.has("wings"):
			if not E.keys(s.wings,["profile","elapsed"]) or not E.IDs.valid_id(s.wings.profile): return failure("invalid_native_npc_wings")
			var w: Dictionary = decoded.profiles.get(s.wings.profile,{}).get("wings",{})
			if w.is_empty() or not E.N.integer(s.wings.elapsed,0,int(w.target_ns)+int(w.transition_ns)): return failure("invalid_native_npc_wing_clock")
			if (s.mode == "air") != (int(s.wings.elapsed) == int(w.target_ns)+int(w.transition_ns)): return failure("invalid_native_npc_wing_mode")
		if not s.target is String or (not s.target.is_empty() and not E.IDs.valid_id(s.target)) or s.mode not in ["","ground","air","aquatic"] or typeof(s.enhanced) != TYPE_BOOL or typeof(s.has_route) != TYPE_BOOL or s.complete != true: return failure("invalid_native_npc_motion_state")
		for field in ["choice","draws","doors","pending_media","pending","result"]:
			if not s[field] is Dictionary: return failure("invalid_native_npc_motion_state")
		if not s.pending.is_empty() or not s.pending_media.is_empty() or not s.doors.is_empty() or s.result.get("ok") != true: return failure("unfinished_native_npc_motion")
		for field in ["until","retry","sequence","done"]:
			if not E.N.integer(s[field],0,9007199254740991): return failure("invalid_native_npc_motion_clock")
		if not E.N.integer(s.interval,-1,9007199254740991) or not s.forward is Vector3 or not s.forward.is_finite() or absf(s.forward.length()-1) > 0.000001 or absf(s.forward.y) > 0.000001 or not s.route is Vector3 or not preload("res://scripts/data/layout_geometry_frame.gd").bounded(s.route): return failure("invalid_native_npc_motion_pose")
		if not s.choice.is_empty() and (not E.keys(s.choice,["kind","side","retreat"]) or s.choice.kind not in ["approach","retreat","strafe"] or s.choice.side not in [-1,1] or not E.number(s.choice.retreat,1,16)): return failure("invalid_native_npc_motion_choice")
		for key in s.draws:
			if key not in ["strafe","interval","side","level"] or not E.N.integer(s.draws[key],0,10000000000): return failure("invalid_native_npc_motion_draw")
		if s.has("route_until") and not E.N.integer(s.route_until,0,mini(9007199254740991,int(payload.elapsed)+10000000000)): return failure("invalid_native_route_clock")
		if s.has("preparation"):
			var prepared: Variant = s.preparation
			if not prepared is Dictionary or not E.keys(prepared,["next_ns","observed"]) or not E.N.integer(prepared.next_ns,0,mini(9007199254740991,int(payload.elapsed)+10000000000)) or not prepared.observed is Dictionary: return failure("invalid_native_decision_preparation")
			var observed: Dictionary = prepared.observed
			if not observed.is_empty():
				if not E.keys(observed,["sample_ns","level","paralyzed","facing_away","bow","weapon_sheathed"]) or not E.N.integer(observed.sample_ns,0,9007199254740991) or not E.N.integer(observed.level,1,1000000): return failure("invalid_native_observed_preparation")
				for field in ["paralyzed","facing_away","bow","weapon_sheathed"]:
					if typeof(observed[field]) != TYPE_BOOL: return failure("invalid_native_observed_preparation")
		var ticket: Dictionary = payload.states[actor].ticket
		if ticket.size() != 1 or not ticket.has(preload("res://scripts/save/native_vectors.gd").LAYOUT): return failure("invalid_native_npc_motion_layout")
	if not payload.impulse_receipts.is_empty(): return failure("unfinished_native_npc_impulse_delivery")
	for actor in decoded.impulses:
		var impulse: Variant = decoded.impulses[actor]
		if not decoded.states.has(actor) or not E.keys(impulse,["strength","direction","ticket","policy","interval"]): return failure("invalid_native_npc_impulse")
		if payload.impulses[actor].ticket != payload.states[actor].ticket or impulse.interval != -1: return failure("invalid_native_npc_impulse")
		if not impulse.direction is Vector3 or not impulse.direction.is_finite() or absf(impulse.direction.length()-1) > 0.000001: return failure("invalid_native_npc_impulse")
		if not preload("res://scripts/rule/knockback.gd").reason(impulse.policy).is_empty() or not impulse.policy.enabled or impulse.policy.resistance >= 1: return failure("invalid_native_npc_force_policy")
		var maximum: float = impulse.policy.maximum*(1.0-impulse.policy.resistance)
		if not E.number(impulse.strength,0,maximum+1e-9) or impulse.strength <= 0: return failure("invalid_native_npc_force_strength")
	return {"ok":true}

func native_hydrate(owner: Object, packet: Dictionary, payload: Dictionary, layouts: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if owner != core.physical.persistence or not core.reconstruction.participant_current(owner,packet) or packet.phase != "hydrate": return failure("unauthorized_native_npc_motion_hydration")
	var checked := native_validate(payload)
	if not checked.ok: return checked
	var state: Dictionary = preload("res://scripts/save/native_vectors.gd").runtime(payload,packet.ticket.scope,packet.content,layouts)
	_scope = packet.ticket.scope; _content = packet.content; _provider = weakref(core.provider)
	_elapsed = int(state.elapsed); _impulses = state.impulses; _impulse_receipts = state.impulse_receipts; _profiles = state.profiles
	_states = state.states; _bash_intents = state.bash; _packet.clear(); _result.clear()
	for s: Dictionary in _states.values(): s.interval = -1
	# Saved eligible force starts on the next real packet, with no offline time.
	for impulse: Dictionary in _impulses.values(): impulse.interval = -1
	return {"ok":true}

func release_impulse(owner: Object, request: Dictionary) -> bool:
	if owner != _core.get_ref().physical or request.get("session") != _scope or not owner.impulse_current(request): return false
	var receipt: Dictionary = _impulse_receipts.get(request.operation,{})
	if not receipt.is_empty() and receipt.request != request: return false
	_impulse_receipts.erase(request.operation)
	return true # Active impulse strength/direction remain until motion consumes them.

func _without_preparation(state: Dictionary) -> Dictionary:
	var copy := state.duplicate(); copy.erase("preparation"); copy.erase("route_until"); copy.erase("wings"); return copy
