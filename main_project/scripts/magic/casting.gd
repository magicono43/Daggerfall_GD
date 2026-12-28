extends RefCounted
## Current preparation, one unfinished release/caster, released delivery and recast.
## Completed casts leave only useful recast/recovery state, never a receipt history.
const D = preload("res://scripts/magic/definitions.gd")
const Rules = preload("res://scripts/data/casting_rules.gd")
const Local = preload("res://scripts/magic/local_delivery.gd")
const Costs = preload("res://scripts/rule/spell_cost.gd")
var _core: WeakRef
var world: RefCounted
var _scope := ""
var _serial := 0
var _automatic_sequence := 0 # Scoped UI handoff cursor; never restored input.
var _packet := -1
var _ready := {}
var _casts := {}
var _last := {}
var _flights := {}
var _policy := {}
var _has_custom_delivery := false
var _models := {}
# Only immutable DATA provider names. Never retain recipient, price or availability.
var _npc_effect_providers := {}
var _content := -1
var _registry_id := 0
var _receiver: WeakRef # Explicit application composition, not a session receipt.
var _receiver_id := ""
var _controlled := false
var _requester: WeakRef
var _busy := false
var _work := {} # Exact payment/practice/delivery obligation until completion.
var _step := {} # One unfinished CORE interval, only until its consumers finish.
var _immediate := "" # Zero-windup cast awaiting technical release recovery only.
var _hold := 0
var last_result := {}
var _av_sequence := 0 # Scoped notification cursor; no completed-cast receipts.
var _av_current := {} # Only during synchronous presentation notification.
var admission_probe := {} # DEV totals for the two release checks only.
var announcing_release := false
var release_probe := {} # DEV only, elapsed microseconds for named casters in one interval.
var _admission_offsets := {} # Newly admitted AI time, until this interval consumes it.
signal changed(actor: String)
signal started(event: Dictionary)
signal released(event: Dictionary)
signal presentation_cue(event: Dictionary)
signal ready_cleared(session: String)
signal routine_notice(session: String, descriptor: Dictionary)
func feedback(actor: String, result: Dictionary, origin := "") -> void:
	if actor != _core.get_ref().player_actor or result.get("reason","").is_empty(): return
	# A first recast or abort can be refused before any spell owns a scope.
	var session: String = _scope if origin.is_empty() else origin
	if session.is_empty() or session != _core.get_ref().snapshot().session or _hold != 0: return
	if not result.get("door","").is_empty():
		routine_notice.emit(session,{"key":"magic.door","context":"ready" if result.ok else result.reason,"action":result.door,"order":_serial+1})
		return
	routine_notice.emit(session,{"key":"magic.ready" if result.ok else "magic.blocked","context":result.get("kind","casting"),"casting_result":result.get("kind","casting"),"text":result.reason,"group":"magic"})
func cue_current(event: Dictionary) -> bool: return not event.is_empty() and event == _av_current and event.session == _core.get_ref().snapshot().session
func _cue(kind: String, descriptor: Dictionary) -> void:
	if descriptor.get("session") != _core.get_ref().snapshot().session: return
	_av_sequence += 1
	_av_current = descriptor.merged({"kind":kind,"sequence":_av_sequence,"interval":int(_core.get_ref()._calendar_current.get("interval",-1))},true)
	presentation_cue.emit(_av_current.duplicate(true)); _av_current = {}
## Narrow current facts for AV. No captured settings/power, rolls or receipts.
func visible_flights() -> Dictionary:
	var result := {}
	if _scope != _core.get_ref().snapshot().session or not _core.get_ref().snapshot().ready: return result
	for id: String in _flights:
		var f: Dictionary = _flights[id]
		if f.flight.kind=="field" or f.has("impact") or f.get("expired",false): continue
		result[id] = {"session":_scope,"cast":id,"caster":f.payload.caster,"spell":f.payload.selection.spell,"element":f.payload.selection.settings.element,"mode":f.flight.mode,"position":f.flight.position.duplicate(),"remaining_ns":f.remaining_ns}
	return result
func _init(core: RefCounted) -> void:
	_core = weakref(core)
	core.state_changed.connect(_core_state)
func _core_state(_previous: Dictionary, current: Dictionary, _reason: String) -> void:
	if current.session == _scope and current.status == "dead": actor_died(_scope,_core.get_ref().player_actor)
func actor_died(scope: String, actor: String) -> void:
	if scope != _scope: return
	_ready.erase(actor)
	if _casts.get(actor,{}).get("phase") == "windup":
		_admission_offsets.erase(_casts[actor].id); _casts.erase(actor)
	if actor == _core.get_ref().player_actor: _discard_door_flights(actor)

# A terminal caster cannot receive a later door refund or practice. The
# receiver may still be publishing the lethal effect. Retry after it finishes.
func _discard_door_flights(actor: String) -> void:
	for id: String in _flights.keys():
		var f: Dictionary = _flights[id]
		if f.payload.caster == actor and f.flight.has("door") and not f.has("impact"):
			if _receive("delivery_cancel",[f.prepared.ticket]).ok: _flights.erase(id)

func retire_caster(scope: String, actor: String) -> void:
	actor_died(scope,actor)
	if scope == _scope: _last.erase(actor)
func npc_removed(owner: Object, scope: String, actor: String) -> void:
	var c: RefCounted = _core.get_ref()
	if owner != c.enemies or scope != _scope or actor == c.player_actor or c.enemies.sensory_actor(scope,actor).ok: return
	retire_caster(scope,actor)
	# In-step committing/recovery still supplies the newly released flight's
	# exact elapsed remainder. That consumer removes it at this step's finish.
	if _step.is_empty() and _casts.get(actor,{}).get("phase") == "recovery": _casts.erase(actor)
func actor_defeated(fact: Dictionary) -> void: npc_removed(_core.get_ref().enemies,fact.session,fact.actor)
func fail(kind: String, reason: String) -> Dictionary: return D.fail(kind,reason)
func service_binding() -> Dictionary:
	return {"role":"magic-casting","owner":"MAGIC","lifetime":"session","ready":true,"required":true,"provider":self,"vital_intake":"magic-casting","rest_participant":{"id":"magic-casting","version":1,"required":true,"fallback":"block","roles":["guard"]}}
func bind_health_receiver(owner: RefCounted) -> void:
	if owner != _core.get_ref().health_effects or not _scope.is_empty(): return
	_receiver = weakref(owner); _receiver_id = owner.ID; _controlled = false
func _requester_current(owner: Object, actor := "", action := "") -> bool:
	var c: RefCounted = _core.get_ref()
	if owner == c.enemy_spells: return not _controlled and owner.authorized(actor,action)
	return owner == c.provider and (not _controlled or (_requester != null and owner == _requester.get_ref()))
## A triggered classic spell has no purchased cost, practice or learned
## selection. Resolve the winning legacy mapping and use the ordinary effect
## receiver, including defenses, traversal, timed effects and CHAR intake.
var _trap_payload := {}
func dungeon_spell(owner: Node, op: Dictionary, level: int) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if _busy or not _trap_payload.is_empty() or _controlled or owner != c.placement.assembly.mechanism_owner() or not owner.script_current(op) or op.kind != 9 or owner.scope() != c.snapshot().session or _scope not in ["",owner.scope()]:
		return fail("stale_trap","Current dungeon spell operation required.")
	var policy_read := _load()
	if not policy_read.ok: return policy_read
	_scope = owner.scope()
	var read: Dictionary = c.actors.definitions.point_query("magic.definitions",{"op":"classic","legacy":int(op.patch.get("spell",op.index))})
	if not read.ok: return read
	var supported: Dictionary = c.health_effects.compatibility(read.spell)
	if not supported.ok: return supported
	if _serial >= 9007199254740990: return fail("sequence_exhausted","Cast identity exhausted.")
	_serial += 1
	var source := "trap-"+str(op.source)
	_trap_payload = {"session":_scope,"cast":"cast-"+str(_serial),"caster":c.player_actor if read.spell.target == "self" else source,
		"selection":{"settings":read.spell,"spell":read.id,"entry":source,"fingerprint":read.fingerprint},"power":{"level":level},
		"controlled":false,"receiver":_receiver_id,"payment":{"cost":0,"debit":0},"effect_rules":supported.fingerprint,"trap":source}
	var self_cast: bool = read.spell.target == "self"
	var point: Vector3 = op.origin+c.world.spatial.translation
	var delivery := {"kind":"trap","mode":"self","targets":[c.player_actor],"origin":[point.x,point.y,point.z]}
	if not self_cast:
		# DFU starts the missile 40 classic units above the source. The
		# trajectory aims from the source pivot. Touch uses a ranged hit.
		var start := point+Vector3.UP*40.0*preload("res://scripts/data/layout_geometry_frame.gd").CLASSIC_METRES
		var toward: Vector3 = c.placement.frame_position()+c.world.spatial.translation-point
		if not toward.is_finite():
			_trap_payload = {}
			return fail("stale_trap","Current player pose required.")
		var direction := toward.normalized() if not toward.is_zero_approx() else Vector3.DOWN
		var policy: Dictionary = _policy.flight
		delivery = {"ok":true,"kind":"flight","mode":"area-range" if read.spell.target in ["area-self","area-range"] else "projectile",
			"position":[start.x,start.y,start.z],"direction":[direction.x,direction.y,direction.z],
			"radius":float(policy.radius),"speed":float(policy.speed),"area_radius":float(policy.area_radius)}
	var result: Dictionary = c.health_effects.delivery_prepare(_trap_payload,delivery)
	if result.ok:
		if self_cast:
			var ticket: Dictionary = result.ticket
			result = c.health_effects.delivery_commit(ticket,_trap_payload,delivery)
			if result.ok: result = c.health_effects.delivery_finish(ticket)
			else: c.health_effects.delivery_cancel(ticket)
		else:
			_flights[_trap_payload.cast] = {"flight":delivery,"prepared":result,"payload":_trap_payload,
				"remaining_ns":int(_policy.flight.lifetime_ms)*1000000}
			_cue("release",{"session":_scope,"cast":_trap_payload.cast,"caster":source,"spell":read.id,"element":read.spell.element,
				"mode":delivery.mode,"source":delivery.position.duplicate(),"point":delivery.position.duplicate(),"flight":true})
	_trap_payload = {}
	return result

## A released trap has no actor spellbook. The visit must settle this
## short flight before capture or retirement, just as for an active prompt.
func dungeon_pending() -> bool:
	if not _trap_payload.is_empty() or not _trap_drain.is_empty(): return true
	for flight: Dictionary in _flights.values():
		if flight.payload.has("trap"): return true
	return false

## A physical strike already established the recipient and positive damage.
## Allocate one ordinary cast ID without targeting a second time or charging MP.
func contact_cast(owner: RefCounted, request: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if _busy or _controlled or owner != c.conditions or not c.physical.effect_request_current(owner,request) or _scope not in ["",request.session]:
		return fail("stale_contact","Current creature strike required.")
	var loaded := _load()
	if not loaded.ok: return loaded
	if _serial >= 9007199254740990: return fail("sequence_exhausted","Cast identity exhausted.")
	_scope = request.session
	_serial += 1
	return {"ok":true,"cast":"cast-"+str(_serial),"receiver":_receiver_id}

func effect_request_current(payload: Dictionary) -> bool:
	var c: RefCounted = _core.get_ref()
	if payload.get("session") == c.snapshot().session and payload.get("receiver") == _receiver_id:
		if payload.has("contact"): return c.conditions.contacts.payload_current(payload)
		if not _trap_payload.is_empty() and _trap_payload == payload: return true
		if c.health_effects.potions.payload_current(payload): return true
		if c.items.enchantments.payload_current(payload): return true
	if payload.get("session") != _scope or _scope != _core.get_ref().snapshot().session or payload.get("receiver") != _receiver_id: return false
	var flight: Dictionary = _flights.get(Local.key(payload.return_path) if payload.has("return_path") else payload.get("cast"),{})
	if not flight.is_empty(): return flight.payload == payload and not _step.is_empty()
	return _busy and _casts.get(payload.get("caster"),{}).get("id") == payload.get("cast")
func effect_restore_current(payload: Dictionary) -> bool:
	return _core.get_ref().busy() and not _core.get_ref().snapshot().ready and _flights.get(payload.get("cast"),{}).get("payload") == payload and payload.get("session") == _scope
## This guard covers only current casting/delivery work. It is not a timed-effect
## participant or a healthy-condition proof. Uncast readiness does not veto rest.
func rest_current(scope: String, version: int) -> bool:
	var c: RefCounted = _core.get_ref()
	return version == 1 and c.snapshot().session == scope and c.snapshot().ready and c.magic.definitions != null
func rest_quiet() -> bool:
	return not _busy and _casts.is_empty() and _flights.is_empty() and _work.is_empty() and _step.is_empty() and _immediate.is_empty() and _hold == 0
func exterior_sweeps(seconds: float) -> Array:
	return flight_demand(_flights,seconds)

## Streaming also needs the live MOVE envelope. A following field's
## last sampled centre can be far from its caster by the next pulse.
const NO_BOUNDS := {}
func anchor_bounds() -> Dictionary:
	if not _has_custom_delivery or (_flights.is_empty() and _casts.is_empty()): return NO_BOUNDS
	var bounds := {}
	for active: Dictionary in _flights.values():
		if active.flight.get("following",false):
			var actor: String = active.payload.caster
			bounds[actor] = maxf(bounds.get(actor,0.0),Rules.Delivery.bound(active.flight.profile))
	for actor: String in _casts:
		var cast: Dictionary = _casts[actor]
		if cast.phase!="windup" or cast.selection.settings.target!="area-self": continue
		var p := delivery_policy(cast.selection.spell)
		if not p.is_empty(): bounds[actor] = maxf(bounds.get(actor,0.0),Rules.Delivery.bound(p))
	return bounds

func flight_demand(flights: Dictionary, seconds: float) -> Array:
	var result := []
	for active: Dictionary in flights.values():
		var f: Dictionary = active.flight
		result.append({"position":preload("res://scripts/data/layout_geometry_frame.gd").vector(f.position),
			"radius":f.radius+f.speed*seconds+Rules.Delivery.bound(f.get("profile",f))})
	return result

func frame_ready() -> bool:
	return not _busy and _work.is_empty() and _step.is_empty() and _immediate.is_empty() and _hold == 0 and _flights.values().all(func(f: Dictionary): return not f.has("impact"))

func translate_frame(delta: Vector3) -> void:
	var geometry := preload("res://scripts/combat/magic_contact_world.gd")
	for flight: Dictionary in _flights.values():
		flight.flight.position = geometry.vector(geometry.point(flight.flight.position)+delta)
	for r: Dictionary in _ready.values():
		if not r.aim.is_empty(): r.aim.origin += delta

func crossing_ready() -> bool:
	if not frame_ready() or _casts.has(_core.get_ref().player_actor): return false
	# Keep a potentially refundable direct attempt on its original geometry
	# until the ordinary impact or expiry receiver settles it.
	for active: Dictionary in _flights.values():
		if active.flight.has("door"): return false
	return true
func leave_geometry(owner: Object, ticket: Dictionary) -> bool:
	var core: RefCounted = _core.get_ref()
	if owner != core.world.crossing or not core.crossing_current(ticket) or not crossing_ready(): return false
	for id: String in _flights.keys():
		if not _receive("delivery_cancel",[_flights[id].prepared.ticket]).ok: return false
		_flights.erase(id)
	return true
func rest_query(_packet: Dictionary) -> Dictionary:
	var quiet := rest_quiet()
	return {"kind":"allowed" if quiet else "blocked","revision":maxi(1,_serial),"reason":"complete" if quiet else "restricted","cutoff":-1}
## Only the actual entry coordinator installs a controlled receiver. Real effect
## admission requires IMP-058; this does not advertise an executable family.
func install_receiver(owner: Object, id: String, receiver: RefCounted, controlled: bool) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if owner != c.provider or c.busy() or c.snapshot().ready or not _scope.is_empty() or _controlled or not controlled or not D.IDs.valid_id(id): return fail("receiver_unavailable","One explicit pre-entry controlled receiver composition is required.")
	for method in ["delivery_prepare","delivery_commit","delivery_finish","delivery_cancel","delivery_restore"]:
		var count: int = 2 if method == "delivery_prepare" else 3 if method in ["delivery_commit","delivery_restore"] else 1
		if receiver == null or not preload("res://scripts/item/accounting.gd").signature(receiver,method,count,TYPE_DICTIONARY): return fail("receiver_unavailable","Complete typed delivery prepare/commit/release contract required.")
		for signature: Dictionary in receiver.get_method_list():
			if signature.name == method:
				for argument: Dictionary in signature.args:
					if argument.type != TYPE_DICTIONARY: return fail("receiver_unavailable","Delivery arguments must be explicit dictionaries.")
	_receiver = weakref(receiver); _receiver_id = id; _requester = weakref(owner); _controlled = true
	return {"ok":true,"controlled":true}
func _receive(method: String, args: Array) -> Dictionary:
	if not receiver_available(): return fail("receiver_unavailable","The required delivery receiver is unavailable.")
	var monitor := preload("res://scripts/rule/formula_error_monitor.gd").new()
	OS.add_logger(monitor)
	var result: Variant = _receiver.get_ref().callv(method,args)
	OS.remove_logger(monitor)
	return result if monitor.errors.is_empty() and result is Dictionary and result.get("ok") is bool and preload("res://scripts/save/bounded_json.gd").plain(result) else fail("receiver_callback_failed","Delivery callback failed; preserve the current phase for recovery.")
func receiver_available() -> bool: return _receiver != null and _receiver.get_ref() != null
func _load() -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if c.magic.definitions == null: return fail("casting_unavailable","MAGIC content is unavailable.")
	# Publication tickets are local to the registry that issued them.
	var registry: RefCounted = c.magic.definitions
	var ticket: int = registry.content_ticket()
	if ticket == _content and registry.get_instance_id() == _registry_id: return {"ok":true}
	var p: Dictionary = registry.query(Rules.DOMAIN,"profiles","default")
	if not p.ok: return p
	_policy = preload("res://scripts/save/bounded_json.gd").normalize(p.record.value.value)
	_has_custom_delivery = _policy.spells.values().any(func(s: Dictionary): return s.has("delivery"))
	_models.clear()
	_npc_effect_providers.clear()
	_registry_id = registry.get_instance_id()
	_content = ticket
	return {"ok":true}
func model(effect: String) -> Dictionary:
	var loaded := _load()
	if not loaded.ok: return loaded
	var read := _published_model(effect)
	return {"ok":true,"value":read.value.duplicate(true)} if read.ok else read

## Only the stock quote and signature readers borrow these locked terms.
## A caller editing a detached projection must not change an existing signature.
func _cost_model(effect: String) -> Dictionary:
	if get_script().resource_path != "res://scripts/magic/casting.gd": return model(effect)
	return _published_model(effect)

func _published_model(effect: String) -> Dictionary:
	if _models.has(effect): return {"ok":true,"value":_models[effect]}
	var read: Dictionary = _core.get_ref().magic.definitions.query(Rules.DOMAIN,"profiles",effect)
	if not read.ok or read.record.value.kind != "effect": return fail("missing_cost_model","Required complete effect cost model unavailable.")
	_models[effect] = read.record.value.value
	return {"ok":true,"value":_models[effect]}
## Narrow immutable cost compatibility for future effect absorption valuation.
func effect_cost_signature(spell: Dictionary, pending_practice := false) -> Dictionary:
	var loaded := _load()
	if not loaded.ok: return loaded
	var models := {}
	for entry: Dictionary in spell.effects:
		var read := _cost_model(entry.effect)
		if not read.ok: return read
		models[entry.effect] = read.value
	var terms := {"models":models,"minimum":_policy.minimum,"origin":_policy.skill_origin,"divisor":_policy.skill_divisor,"targets":_policy.targets}
	if pending_practice: terms["practice"] = _policy.practice
	return {"ok":true,"fingerprint":preload("res://scripts/data/variant_resolution.gd").digest_plain(terms)}
static func _item(selection: Dictionary) -> bool:
	return selection.get("source",{}) is Dictionary and selection.get("source",{}).get("kind") == "item"
func _valid(selection: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	return c.items.enchantments.validate_selection(selection) if _item(selection) else c.magic.validate(selection)
func selection_quote(selection: Dictionary) -> Dictionary:
	var checked := _valid(selection)
	if not checked.ok: return checked
	return quote(selection.actor,selection.settings)
func quote(actor: String, spell: Dictionary) -> Dictionary:
	return _quote(actor,spell,null)

func _quote(actor: String, spell: Dictionary, facts: Variant, direct_release := false) -> Dictionary:
	var checked := _load()
	if not checked.ok: return checked
	var schools := []
	for e: Dictionary in spell.effects:
		var read := _cost_model(e.effect)
		if not read.ok: return read
		schools.append(read.value.school)
	# The same schools can be used by several prospective spells. Spell
	# cost, composition, discounts and eligibility remain individual.
	var context: Dictionary
	if facts != null and facts.has(schools):
		context = facts[schools]
	else:
		context = _core.get_ref().actors.magic_context(_core.get_ref().snapshot().session,actor,schools)
		if facts != null: facts[schools] = context
	if not context.ok: return context
	# The release may reuse published provider IDs, never a tactical skill
	# or magicka snapshot. Both release checks get their own CHAR context.
	var result := _quote_power(spell,context.skills,true) if facts != null or direct_release else quote_power(spell,context.skills)
	return result.merged({"context":context}) if result.ok else result
## Identify has disjoint cost buckets. Each nonempty bucket uses ordinary
## RULE-018 rounding/minimum; other entries retain their ordinary quote.
## The Identify bucket is paid by a genuine selected batch, never refunded.
func quote_power(spell: Dictionary, skills: Dictionary) -> Dictionary:
	return _quote_power(spell,skills,false)

func _quote_power(spell: Dictionary, skills: Dictionary, prepared_ids: bool) -> Dictionary:
	var loaded := _load()
	if not loaded.ok: return loaded
	var models := {}; var deferred := []; var immediate := []; var delayed := {}
	for slot in spell.effects.size():
		var entry: Dictionary = spell.effects[slot]
		var read := _cost_model(entry.effect)
		if not read.ok: return read
		models[entry.effect] = read.value
		var provider: String
		if prepared_ids and _npc_effect_providers.has(entry.effect):
			provider = _npc_effect_providers[entry.effect]
		else:
			var definition: Dictionary = _core.get_ref().magic.definitions.query(D.DOMAIN,"catalog",entry.effect)
			if not definition.ok: return definition
			provider = definition.record.value.get("provider","")
			if prepared_ids: _npc_effect_providers[entry.effect] = provider
		if provider in ["magic.open","magic.lock","magic.identify"]: delayed[slot] = provider.trim_prefix("magic.")
		if provider == "magic.identify": deferred.append(entry)
		else: immediate.append(entry)
	var result: Dictionary = Costs.quote(spell,models,skills,_policy)
	if not result.ok: return result
	if not delayed.is_empty():
		result["delayed"] = delayed
		if spell.target != "self" and delayed.get(0) in ["open","lock"]: result["door"] = delayed[0]
	if deferred.is_empty(): return result
	if deferred.size() != 1: return fail("unsupported_payment_split","One deferred Identify entry per spell is supported.")
	var immediate_spell: Dictionary = spell.duplicate(); immediate_spell.effects = immediate
	var deferred_spell: Dictionary = spell.duplicate(); deferred_spell.effects = deferred
	var release_quote: Dictionary = Costs.quote(immediate_spell,models,skills,_policy)
	var batch_quote: Dictionary = Costs.quote(deferred_spell,models,skills,_policy)
	if not release_quote.ok: return release_quote
	if not batch_quote.ok: return batch_quote
	if int(release_quote.cost)+int(batch_quote.cost) > Costs.LIMIT: return fail("cost_overflow","Split Identify cost exceeds the safe domain.")
	result["release_cost"] = int(release_quote.cost); result["deferred_cost"] = int(batch_quote.cost)
	result.cost = int(release_quote.cost)+int(batch_quote.cost)
	return result
func conditions(actor: String) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if not c.provider.has_method("magic_restrictions"): return fail("restrictions_unavailable","Required caster restriction owner unavailable.")
	var result: Variant = c.provider.magic_restrictions({"session":c.snapshot().session,"actor":actor})
	if not result is Dictionary or not D.keys(result,["ok","living","silenced","paralyzed","climbing","health","provenance"]) or result.ok != true or not D.N.integer(result.health,0,1000000000) or not result.provenance is String or result.provenance.is_empty(): return fail("restrictions_unavailable","Complete caster restrictions required.")
	for flag in ["living","silenced","paralyzed","climbing"]:
		if not result[flag] is bool: return fail("restrictions_unavailable","Explicit restriction flags required.")
	return result
# Older replacement policies use one paralysis flag for every caster.
func _restricted(actor: String, status: Dictionary) -> bool:
	var flags: Dictionary = _policy.interrupt
	if status.climbing and flags.climbing: return true
	if not status.paralyzed: return false
	return flags.paralyzed if actor == _core.get_ref().player_actor else flags.get("npc_paralyzed",flags.paralyzed)

func _admission(selection: Dictionary, template: String, readiness := false, prospect := false) -> Dictionary:
	return _check_admission(selection,template,readiness,prospect,null)

func _check_admission(selection: Dictionary, template: String, readiness: bool, prospect: bool, facts: Variant, direct_release := false) -> Dictionary:
	var c: RefCounted = _core.get_ref(); var actor: String = selection.actor
	# Only the pure NPC batch has facts. All other reads, including custom
	# restrictions, ready, attempt and release, keep both capture barriers.
	var prepared := facts != null or direct_release
	var checked: Dictionary = c.magic.validate_npc_prospect(selection) if prepared else _valid(selection)
	if not checked.ok: return checked
	if not receiver_available(): return fail("effect_admission_unavailable","Casting requires its qualified payload receiver.")
	if not _controlled:
		var supported: Dictionary = c.health_effects.quote_support(selection.settings) if prospect else c.health_effects.compatibility(selection.settings)
		if not supported.ok: return supported
		var actor_support: Dictionary = c.health_effects.actor_eligibility(actor,selection.settings)
		if not actor_support.ok: return actor_support
	if actor == c.player_actor and not _item(selection):
		var access: Dictionary = c.magic.access(selection.session,actor)
		if not access.get("allowed",false): return fail("source_blocked",access.get("reason","Spell source unavailable."))
	var q := _quote(actor,selection.settings,facts,direct_release) if prepared else quote(actor,selection.settings)
	if not q.ok: return q
	var r: Dictionary = facts.conditions if facts != null and facts.has("conditions") else conditions(actor)
	if facts != null: facts.conditions = r
	if selection.session != c.snapshot().session: return fail("stale_selection","Caster/source retired during restriction validation.")
	if facts == null:
		var current: Dictionary = c.magic.validate_npc_prospect(selection) if direct_release else _valid(selection)
		if not current.ok: return fail("stale_selection","Caster/source retired during restriction validation.")
	if not r.ok: return r
	if actor != c.player_actor and template != q.context.template: return fail("invalid_npc_template","NPC affordability selector must match its actual CHAR template.")
	if not r.living: return fail("dead","A living caster is required.")
	if r.silenced: return fail("silenced","Silence prevents casting; free payment is not a bypass.")
	if _restricted(actor,r): return fail("restricted","Current casting restrictions prevent this attempt.")
	if _item(selection):
		q.cost = 0
		q.release_cost = 0
		return {"ok":true,"quote":q,"conditions":r,"mode":"item","mode_source":selection.entry,"debit":0,"preparation":readiness}
	var resolved: Dictionary = {"mode":"full","source":"player"} if actor == c.player_actor else Rules.npc_policy(_policy,template,selection.spell)
	var mode: String = resolved.mode
	var m: int = q.context.magicka
	var payment: Dictionary = Rules.payment(mode,m,int(q.get("release_cost",q.cost)))
	if not payment.allowed: return fail("insufficient_magicka","Current magicka is insufficient; the selection remains available.")
	return {"ok":true,"quote":q,"conditions":r,"mode":mode,"mode_source":resolved.source,"debit":payment.debit,"preparation":readiness}
func selection_intent(raw: Dictionary) -> Dictionary:
	var selection := raw.duplicate(true); selection.erase("sequence")
	return ready(_core.get_ref().magic,selection)
func custom_delivery(spell := "") -> bool:
	if not _load().ok: return false
	if not spell.is_empty(): return _policy.spells.get(spell,{}).has("delivery")
	return _has_custom_delivery

func delivery_policy(spell := "") -> Dictionary:
	if not _load().ok: return {}
	var overrides: Dictionary = _policy.spells.get(spell,{}).get("delivery",{})
	if overrides.is_empty(): return _policy.flight.duplicate()
	return _policy.flight.merged(overrides,true).duplicate(true)
## The tactical owner may group reads only when no custom restriction, book,
## effect or contact callback can change facts between two candidates.
func prepared_npc_queries() -> bool:
	var c: RefCounted = _core.get_ref()
	return (get_script().resource_path == "res://scripts/magic/casting.gd" and not _controlled
		and c.provider.get_script() != null
		and c.provider.get_script().resource_path in ["res://scripts/session/m2_entry_provider.gd","res://scripts/session/native_local_provider.gd"]
		and c.magic.get_script() == preload("res://scripts/magic/spellbook.gd")
		and c.magic.definitions == c.actors.definitions and c.magic.prepared_npc_queries()
		and world != null and world.get_script() == preload("res://scripts/combat/magic_contact_world.gd")
		and world.prepared_tactical_queries()
		and c.health_effects.get_script() == preload("res://scripts/magic/health_effects.gd")
		and c.health_effects.prepared_npc_queries())

## Direct releases can elide duplicate reads only with the same known
## callback-free composition as stock tactical scans. Recheck on impact.
func direct_npc_queries(actor: String) -> bool:
	var c: RefCounted = _core.get_ref()
	if actor == c.player_actor or c.casting != self or get_script().resource_path != "res://scripts/magic/casting.gd": return false
	if _controlled or _receiver == null or _receiver.get_ref() != c.health_effects: return false
	var npc: Script = c.enemy_spells.get_script() if c.enemy_spells != null else null
	return (npc != null and npc.resource_path == "res://scripts/npc/spellcasting.gd"
		and c.enemy_spells.prepared_release_queries() and world.stock_release_geometry())

func npc_affordable(selection: Dictionary, template: String) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	var prospect: bool = (get_script().resource_path == "res://scripts/magic/casting.gd"
		and not _controlled and c.health_effects != null
		and c.health_effects.get_script() == preload("res://scripts/magic/health_effects.gd"))
	return _affordability(_admission(selection,template,true,prospect))

## The stock tactical scan creates a fresh dictionary per actor/opportunity.
## Never passed to ready(), attempt(), payment, technical retry or release.
func grouped_npc_affordable(selection: Dictionary, template: String, facts: Dictionary) -> Dictionary:
	return _affordability(_check_admission(selection,template,true,true,facts))

func _affordability(result: Dictionary) -> Dictionary:
	# Project the actual full/reduced/free debit for tactical conservation.
	# Neither the quote nor this projection authorizes payment.
	if result.ok: return {"ok":true,"allowed":true,"debit":result.debit,"remaining":int(result.quote.context.magicka)-int(result.debit)}
	if result.get("kind") in ["insufficient_magicka","dead","silenced","restricted","source_blocked","stale_selection"]: return {"ok":true,"allowed":false}
	return result
## NPC coordinator supplies its stable template selector and explicit release aim.
## It may prepare any actor's actually granted entry, never player skills/grants.
func ready(owner: Object, selection: Dictionary, template := "", aim := {}) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if not D.IDs.valid_id(selection.get("actor")): return fail("invalid_caster","Explicit caster identity required.")
	var player: bool = selection.get("actor") == c.player_actor
	var authorized: bool = owner == c.magic if player else _requester_current(owner,selection.actor,"ready")
	if _item(selection):
		authorized = player and owner == c.items.enchantments and owner.selecting(selection)
	if _busy or not _step.is_empty() or not _work.is_empty() or not authorized: return fail("unauthorized_cast","Current source owner/requester required.")
	if not player and (not D.IDs.valid_id(template) or not valid_aim(aim)): return fail("invalid_npc_aim","NPC casts require explicit own template and release aim.")
	var actor: String = selection.get("actor","")
	if _casts.has(actor): return fail("casting_busy","Cast wind-up/recovery is still active; requests are not queued.")
	var read := _admission(selection,template,true)
	if not read.ok: return read
	_scope = selection.session
	if player and _ready.has(actor): ready_cleared.emit(_scope)
	var automatic: bool = player and not read.quote.has("door") and _policy.spells.get(selection.spell,{}).get("automatic",_policy.automatic[selection.settings.target])
	if _item(selection):
		var plan: Dictionary = c.items.enchantments.use_plan(selection)
		if not plan.ok: return plan
		if plan.indices.size() > 1: automatic = not plan.aimed
	_automatic_sequence += 1
	var handoff := {"session":_scope,"actor":actor,"entry":selection.entry,"sequence":_automatic_sequence}
	_ready[actor] = {"selection":selection.duplicate(true),"template":template,"aim":aim.duplicate(true),"automatic":automatic,"handoff":handoff,"requests":{"input":0,"selection":0,"coordinator":0}}
	changed.emit(actor)
	return {"ok":true,"kind":"readied","actor":actor,"automatic":automatic,"handoff":handoff.duplicate(true),"cost":read.quote.get("release_cost",read.quote.cost),"reason":"Spell readied.","door":read.quote.get("door","")}
static func valid_aim(a: Variant) -> bool:
	return D.keys(a,["origin","direction"]) and a.origin is Vector3 and a.origin.is_finite() and a.direction is Vector3 and a.direction.is_finite() and absf(a.direction.length()-1.0) < 0.00001
func update_npc_aim(owner: Object, scope: String, actor: String, cast: String, aim: Dictionary) -> Dictionary:
	if _busy or scope != _scope or scope != _core.get_ref().snapshot().session or not _requester_current(owner,actor,"aim") or _casts.get(actor,{}).get("id") != cast or _casts.get(actor,{}).get("phase") != "windup" or not _ready.has(actor) or not valid_aim(aim) or actor == _core.get_ref().player_actor: return fail("invalid_npc_aim","Current NPC requester, session/cast and explicit release aim required.")
	_ready[actor].aim = aim.duplicate(true)
	return {"ok":true}
func ready_context(scope: String, actor: String) -> Dictionary:
	if scope != _core.get_ref().snapshot().session or scope != _scope or not _ready.has(actor): return {}
	return _ready[actor].handoff.duplicate(true)
func cancel(scope: String, actor: String, context: Dictionary) -> Dictionary:
	if scope != _core.get_ref().snapshot().session or (not _scope.is_empty() and scope != _scope) or (_ready.has(actor) and context != _ready[actor].handoff): return fail("stale_cancel","The canceled preparation is no longer current.")
	if not _busy and _casts.get(actor,{}).get("phase") == "windup" and _step.is_empty() and _work.is_empty() and actor == _core.get_ref().player_actor and _ready.has(actor) and quote(actor,_ready[actor].selection.settings).has("door"):
		_admission_offsets.erase(_casts[actor].id); _casts.erase(actor)
	if _busy or _casts.has(actor): return fail("casting_busy","Actual casting cannot be canceled as an uncast selection.")
	_ready.erase(actor); changed.emit(actor)
	if actor == _core.get_ref().player_actor: ready_cleared.emit(scope)
	return {"ok":true,"kind":"cancelled"}
func casting(actor: String) -> bool: return _casts.has(actor)
## NPC relationship changes may withdraw an unpaid intended attack. Released
## flights/recovery are independent gameplay facts and are never revoked here.
func interrupt_unreleased(owner: Object, scope: String, actor: String, cast_id: String) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if owner != c.enemy_spells or not c.enemy_spells.cancellation_current(scope,actor,cast_id): return fail("unauthorized_interrupt","Current NPC relationship cancellation required.")
	var cast: Dictionary = _casts.get(actor,{})
	if cast.is_empty(): return {"ok":true,"cancelled":false}
	if cast.id != cast_id or cast.phase != "windup": return {"ok":true,"cancelled":false}
	if _work.get("cast",{}).get("id") == cast_id: return fail("release_pending","Finish the already committing release before relationship cleanup.")
	_admission_offsets.erase(cast_id); _casts.erase(actor); _ready.erase(actor)
	changed.emit(actor)
	return {"ok":true,"cancelled":true}
func readied(actor: String) -> bool: return _ready.has(actor)
func attempt(owner: Object, request: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if not D.keys(request,["session","actor","ready","origin","sequence"]) or not D.IDs.valid_id(request.actor) or not request.ready is Dictionary or request.session != _scope or request.session != c.snapshot().session or request.origin not in ["input","selection","coordinator"] or not D.N.integer(request.sequence,1,9007199254740990): return fail("stale_cast_request","Exact current scoped cast request required.")
	var actor: String = request.actor
	var coordinator: bool = _requester_current(owner,actor,"attempt")
	if (request.origin == "coordinator" and not coordinator) or (request.origin != "coordinator" and (owner != c.magic or actor != c.player_actor)): return fail("unauthorized_cast","Current caster requester required.")
	if not _ready.has(actor) or request.ready != _ready[actor].handoff: return fail("stale_cast_request","This request's source selection was replaced or retired.")
	if int(request.sequence) <= int(_ready[actor].requests[request.origin]): return fail("stale_cast_request","This deliberate cast request was already consumed.")
	var previous_sequence: int = _ready[actor].requests[request.origin]
	_ready[actor].requests[request.origin] = int(request.sequence)
	if _busy or not _step.is_empty() or _casts.has(actor) or not _work.is_empty() or not c.gates.gameplay_input(): return fail("casting_busy","Casting is busy or gameplay input is suspended.")
	if not _ready.has(actor): return fail("no_ready_spell","No spell is readied.")
	if actor == c.player_actor and c.player_combat.spell_transition_busy(c.snapshot().session,actor): return fail("physical_action_busy","Finish the current weapon action/recovery before casting.")
	if actor != c.player_actor and c.combat.presentation(c.snapshot().session,actor).get("active",false): return fail("physical_action_busy","The NPC's current melee action must finish before casting.")
	var r: Dictionary = _ready[actor]; r.automatic = false
	var admitted := _admission(r.selection,r.template)
	if not admitted.ok: last_result = admitted; return admitted
	if world == null: return fail("delivery_unavailable","Required checked delivery world is unavailable.")
	# Touch gets actual release validation again after wind-up. This early query
	# supports MOVE-018 first refusal without probing hidden defenses.
	if r.selection.settings.target == "touch":
		var touch := _contact(r,admitted.quote)
		if not touch.ok: return touch
	if _serial >= 9007199254740990: return fail("sequence_exhausted","Cast identity exhausted.")
	var offset := {}
	if owner == c.enemy_spells:
		# Commit the shared interval only after ordinary admission can no
		# longer reject the spell, and before any observer sees the start.
		var accepted: Dictionary = c.enemy_spells.admit_cast(self,request)
		if not accepted.ok:
			if accepted.get("kind") != "physical_action_busy" and _ready.get(actor,{}).get("handoff") == request.ready:
				r.requests[request.origin] = previous_sequence
			return accepted
		offset = accepted.offset
	_serial += 1
	var timing: Dictionary = _policy.timing.player if actor == c.player_actor else _policy.timing.npc
	_casts[actor] = {"id":"cast-"+str(_serial),"actor":actor,"phase":"windup","elapsed_ns":0,"windup_ns":int(timing.windup_ms)*1000000,"recovery_ns":int(timing.recovery_ms)*1000000,"health":admitted.conditions.health,"selection":r.selection.duplicate(true)}
	var cast_id: String = _casts[actor].id
	if not offset.is_empty(): _admission_offsets[cast_id] = offset
	started.emit({"session":_scope,"actor":actor,"cast":cast_id,"request":request.duplicate(true)})
	changed.emit(actor)
	if _scope != c.snapshot().session or not _casts.has(actor): return fail("interrupted","The admitted unpaid cast was retired.")
	var result := {"ok":true,"kind":"windup","cast":_casts[actor].id}
	if int(timing.windup_ms) == 0 and offset.is_empty():
		_immediate = actor
		result = _release(_casts[actor])
		if result.ok and _casts.has(actor) and int(timing.recovery_ms) == 0: _casts.erase(actor)
		if result.ok or not _casts.has(actor): _immediate = ""
		result = _recover(result) if not _immediate.is_empty() or not _work.is_empty() else result
	return result
func automatic_handoff(handoff := {}, announce := true) -> Dictionary:
	var c: RefCounted = _core.get_ref(); var r: Dictionary = _ready.get(c.player_actor,{})
	if r.is_empty() or not r.automatic: return {"ok":true,"kind":"none"}
	if handoff.is_empty() or handoff != r.handoff or handoff.session != c.snapshot().session: return fail("stale_handoff","This selection's UI handoff is no longer current.")
	_ready[c.player_actor].automatic = false
	var result := attempt(c.magic,{"session":_scope,"actor":c.player_actor,"ready":handoff,"origin":"selection","sequence":handoff.sequence}) if c.gates.gameplay_input() else fail("automatic_blocked","Selection's one automatic attempt was suspended; fresh input is required.")
	if announce and not result.ok: feedback(c.player_actor,result,handoff.session)
	return result
func recast() -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if not _last.has(c.player_actor): return fail("no_last_spell","No ordinary released spell is available to recast.")
	var result := ready(c.magic,_last[c.player_actor])
	if result.ok and result.automatic: return automatic_handoff(result.handoff,false)
	return result
## A carried candle's own burn advances its ITEM revision even while aiming.
## Follow only that one transition on the original, still-unpaid selection.
## Movement, transfer, new powers or a stale revision never get refreshed here.
func item_expired(owner: RefCounted, id: Dictionary) -> void:
	var c: RefCounted = _core.get_ref()
	if owner != c.items.utility or _scope != c.items._scope or not _ready.has(c.player_actor): return
	var selection: Dictionary = _ready[c.player_actor].selection
	if _item(selection) and selection.source.id == id: invalidate(selection)

func light_burned(owner: RefCounted, record: Dictionary, exhausted: bool) -> void:
	var core: RefCounted = _core.get_ref()
	var actor: String = core.player_actor
	if owner != core.items.light or _scope != core.items._scope or not _ready.has(actor): return
	var selection: Dictionary = _ready[actor].selection
	if not _item(selection) or selection.source.id != record.id: return
	if exhausted:
		invalidate(selection)
		return
	if selection.entry_revision + 1 != record.revision or selection.source.power != record.state.provenance.power: return
	var cast: Dictionary = _casts.get(actor,{})
	if not cast.is_empty():
		if cast.phase != "windup" or cast.selection != selection: return
		cast.selection.entry_revision = record.revision
	selection.entry_revision = record.revision

func invalidate(selection: Dictionary) -> void:
	var actor: String = selection.actor
	if _ready.get(actor,{}).get("selection") == selection:
		_ready.erase(actor)
		if actor == _core.get_ref().player_actor: ready_cleared.emit(_scope)
		if _casts.get(actor,{}).get("phase") == "windup":
			_admission_offsets.erase(_casts[actor].id); _casts.erase(actor)
	if _last.get(actor) == selection: _last.erase(actor)
## Wind-up, recovery and empty-space flight do not write the player's CHAR
## state. Stock caster payment and recipient intakes own their exact barriers;
## unqualified/custom receivers keep the legacy conservative pre-step flush.
func requires_actor_boundary() -> bool:
	if _casts.is_empty() and _flights.is_empty(): return false
	if get_script().resource_path != "res://scripts/magic/casting.gd" or _controlled or _receiver == null: return true
	var receiver: RefCounted = _receiver.get_ref()
	return receiver == null or not receiver.has_method("owns_actor_boundaries") or receiver.owns_actor_boundaries() != true
func advance(packet: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if not (c.calendar_interval_current(packet) or c.combat.settled_interval(packet) or c.enemy_spells.settled_interval(packet)) or not c.gates.simulation(): return fail("stale_interval","Eligible exact CORE interval required.")
	if int(packet.interval) <= _packet: return {"ok":true,"kind":"already-advanced"}
	if not _step.is_empty() or not _work.is_empty(): return fail("release_recovery","Finish the outstanding interval first.")
	if _casts.is_empty() and _flights.is_empty(): _packet = int(packet.interval); return {"ok":true}
	var actors: Array = _casts.keys(); actors.sort()
	_step = {"packet":packet.duplicate(true),"flights":_ordered_flights(),"flight_index":0,"actors":actors,"actor_index":0,"actor_phase":"start"}
	return _recover(_run_step())
func _recover(result: Dictionary) -> Dictionary:
	if result.get("kind") == "retired_interval": return result
	var pending: bool = not _step.is_empty() or not _work.is_empty() or not _immediate.is_empty()
	if not result.ok and pending and _hold == 0: _hold = _core.get_ref().gates.acquire("magic-release",_scope,["simulation","input","save"])
	if (result.ok or not pending) and _hold != 0: _core.get_ref().gates.release(_hold,"magic-release"); _hold = 0
	return result
func retry_timing() -> Dictionary:
	if _busy: return fail("busy","Magic publication is active.")
	var result := _run_step() if not _step.is_empty() else retry_release() if not _work.is_empty() else _release(_casts[_immediate]) if not _immediate.is_empty() and _casts.has(_immediate) else {"ok":true}
	if not _immediate.is_empty() and (result.ok or not _casts.has(_immediate)):
		if _casts.has(_immediate) and _casts[_immediate].recovery_ns == 0: _casts.erase(_immediate)
		_immediate = ""
	return _recover(result)
func _ordered_flights() -> Array:
	var ids := _flights.keys()
	# Native object order is not an execution order. Use numeric cast
	# order then the stable branch key, with the original event first.
	if ids.size() > 1:
		ids.sort_custom(func(a,b):
			var left: String = _flights[a].payload.cast
			var right: String = _flights[b].payload.cast
			return a < b if left == right else int(left.trim_prefix("cast-")) < int(right.trim_prefix("cast-")))
	return ids

func _run_step() -> Dictionary:
	var ns: int = _step.packet.elapsed_ns
	var packet: Dictionary = _step.packet
	while _step.flight_index < _step.flights.size():
		var moved := _fly(_step.flights[_step.flight_index],ns)
		if _step.is_empty() or _scope != packet.session or _step.get("packet") != packet: return fail("retired_interval","The casting interval retired during delivery.")
		if not moved.ok: return moved
		_step.flight_index += 1
		if _core.get_ref().snapshot().status == "dead":
			_discard_door_flights(_core.get_ref().player_actor)
			_packet = int(_step.packet.interval); _step.clear(); return {"ok":true}
	while _step.actor_index < _step.actors.size():
		var actor: String = _step.actors[_step.actor_index]
		if not _casts.has(actor): _step.actor_index += 1; _step.actor_phase = "start"; continue
		var cast: Dictionary = _casts[actor]
		if _step.actor_phase == "start":
			if cast.phase == "windup":
				var status := conditions(actor); var valid := _valid(cast.selection)
				if _step.is_empty() or _scope != packet.session or _step.get("packet") != packet: return fail("retired_interval","The casting interval retired during restriction validation.")
				if not status.ok: return status
				if not valid.ok or not status.living or _restricted(actor,status) or (_policy.interrupt.damage and status.health < cast.health):
					_admission_offsets.erase(cast.id); _casts.erase(actor)
					if not valid.ok or not status.living: _ready.erase(actor)
					last_result = fail("interrupted","Unpaid cast wind-up was interrupted."); feedback(actor,last_result); changed.emit(actor); continue
			var elapsed := ns
			var offset: Dictionary = _admission_offsets.get(cast.id,{})
			if offset.get("interval") == _step.packet.interval: elapsed = maxi(0,ns-int(offset.offset_ns))
			cast.elapsed_ns += elapsed; _admission_offsets.erase(cast.id); _step.actor_phase = "release"
		if _step.actor_phase == "release":
			if (cast.phase == "windup" and cast.elapsed_ns >= cast.windup_ns) or not _work.is_empty():
				var began := Time.get_ticks_usec() if release_probe.has(actor) else 0
				var result := retry_release() if not _work.is_empty() else _release(cast)
				if began and release_probe.has(actor): release_probe[actor] = Time.get_ticks_usec()-began
				if _step.is_empty() or _scope != packet.session or _step.get("packet") != packet: return fail("retired_interval","The casting interval retired during release.")
				last_result = result
				if not result.ok and _casts.has(actor): return result
				if not result.ok: feedback(actor,result)
				if _core.get_ref().snapshot().status == "dead":
					_discard_door_flights(_core.get_ref().player_actor)
					_packet = int(_step.packet.interval); _step.clear(); return {"ok":true}
				if not _casts.has(actor): continue
			_step.actor_phase = "flight"
		if _step.actor_phase == "flight":
			if _step.has("group_flights"):
				var pending: Array = _step.group_flights
				while not pending.is_empty():
					var flown := _fly(pending.front(),maxi(0,cast.elapsed_ns-cast.windup_ns))
					if _step.is_empty() or _scope != packet.session or _step.get("packet") != packet: return fail("retired_interval","The group retired during initial flight.")
					if not flown.ok: return flown
					pending.pop_front()
				_step.erase("group_flights")
			elif _flights.has(cast.id) and cast.id not in _step.flights:
				var flown := _fly(cast.id,maxi(0,cast.elapsed_ns-cast.windup_ns))
				if _step.is_empty() or _scope != packet.session or _step.get("packet") != packet: return fail("retired_interval","The casting interval retired during initial flight.")
				if not flown.ok: return flown
			_step.actor_phase = "finish"
		if cast.phase == "recovery" and (cast.elapsed_ns >= cast.windup_ns+cast.recovery_ns or (actor != _core.get_ref().player_actor and not _core.get_ref().enemies.sensory_actor(_scope,actor).ok)): _casts.erase(actor); changed.emit(actor)
		_step.actor_index += 1; _step.actor_phase = "start"
	_packet = int(_step.packet.interval); _step.clear()
	return {"ok":true}
func _contact(r: Dictionary, price: Dictionary) -> Dictionary:
	var selection: Dictionary = r.selection
	var policy := delivery_policy(selection.spell)
	var geometry := policy.merged({"door":price.door}) if price.has("door") else policy
	var delivery: Dictionary
	if r.has("group_aim"):
		delivery = world.prepare_group(selection.actor,selection.settings,r.group_aim,geometry)
	else:
		delivery = world.prepare(selection.actor,selection.settings,r.aim,geometry)
	if not delivery.ok: return delivery
	if delivery.kind=="flight":
		delivery["profile"] = policy
		if policy.has("range") or policy.has("pierce"): delivery["distance"] = Local.Geo.travel(policy)
		if policy.has("pierce"): delivery["hits"] = []
	elif delivery.has("distances"):
		var qualified: Dictionary = world.qualify(delivery,selection.actor,selection.settings)
		if not qualified.ok: return qualified
	if not price.has("door"): return delivery
	if delivery.kind == "flight":
		delivery["door"] = price.door
	else:
		var admission: String = _core.get_ref().interactions.spell_admission(delivery.get("door",{}),price.door)
		if admission != "eligible": return D.fail("door_refused",admission,{"door":price.door})
	return delivery

func _cancel_npc_release(actor: String) -> Dictionary:
	_casts.erase(actor)
	changed.emit(actor)
	return fail("npc_release_cancelled","The retained NPC spell target or shot is no longer eligible.")

func _release_admission(selection: Dictionary, template: String, direct: bool) -> Dictionary:
	var began := Time.get_ticks_usec() if not admission_probe.is_empty() else 0
	var result := _check_admission(selection,template,false,true,null,true) if direct else _admission(selection,template)
	if began and not admission_probe.is_empty():
		admission_probe.calls += 1
		if direct: admission_probe.prepared += 1
		admission_probe.usec += Time.get_ticks_usec()-began
	return result

func _release(cast: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref(); var actor: String = cast.actor
	if not c.provider.has_method("magic_actor_boundary"): return fail("actor_boundary_unavailable","Required caster activity settlement owner unavailable.")
	var boundary: Dictionary = c.provider.magic_actor_boundary({"session":_scope,"actor":actor})
	if cast.selection.session != _scope or _scope != c.snapshot().session or _casts.get(actor,{}).get("id") != cast.id: return fail("retired_interval","The unpaid caster retired during activity settlement.")
	if not boundary.get("ok",false): return boundary
	var group := {}
	if _item(cast.selection):
		var plan: Dictionary = c.items.enchantments.use_plan(cast.selection)
		if not plan.ok:
			_casts.erase(actor)
			return plan
		if plan.indices.size() > 1:
			if not world.has_method("capture_group_aim") or not world.has_method("prepare_group"):
				_casts.erase(actor)
				return fail("delivery_unavailable","Shared release geometry unavailable.")
			var ray: Dictionary = world.capture_group_aim(actor)
			if not ray.ok: return ray
			group = {"aim":ray,"remaining":plan.indices.slice(1)}
	var prepared := _prepare_release(cast,group)
	if not prepared.ok: return prepared
	return retry_release()

func _prepare_release(cast: Dictionary, group: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	var actor: String = cast.actor
	var r: Dictionary = _ready.get(actor,{}) if group.is_empty() else {"selection":cast.selection,"group_aim":group.aim}
	var mode: String = cast.selection.settings.target
	var direct := mode in ["self","touch","area-self"] and direct_npc_queries(actor)
	# Both admission barriers still validate source, models, power, payment
	# and restrictions. Only payload construction and receiver preparation
	# need matching compatibility fingerprints for direct stock encounters.
	var read := _release_admission(cast.selection,r.get("template",""),direct)
	if not read.ok:
		if cast.phase == "windup": _casts.erase(actor)
		return read
	var practice := {"ok":true,"awards":{}} if _item(cast.selection) else practice_awards(read.quote,int(read.debit),actor)
	if not practice.ok: _casts.erase(actor); return practice
	var delivery := {}
	if actor != c.player_actor:
		var single_contact: bool = direct and mode in ["touch","area-self"] and not read.quote.has("door")
		var tactical: Dictionary
		if single_contact: tactical = c.enemy_spells.release_contact_intent(self,cast)
		else: tactical = c.enemy_spells.release_aim(self,cast)
		if not tactical.ok: return tactical
		if tactical.get("managed",false):
			if not tactical.get("eligible",false): return _cancel_npc_release(actor)
			if single_contact:
				# Keep the old ready aim until fresh contact passes. A wall,
				# absent victim or different first actor cancels without payment.
				var target: String = tactical.get("required_target","")
				if target.is_empty(): return _cancel_npc_release(actor)
				delivery = _contact({"selection":cast.selection,"aim":tactical.aim},read.quote)
				if not delivery.ok and delivery.get("kind") not in ["no_touch_target","touch_blocked"]: return delivery
				if not delivery.ok or target not in delivery.get("targets",[]): return _cancel_npc_release(actor)
				if mode == "touch" and delivery.targets != [target]: return _cancel_npc_release(actor)
			r.aim = tactical.aim
	if delivery.is_empty(): delivery = _contact(r,read.quote)
	if not delivery.ok:
		if cast.phase == "windup" and delivery.get("kind") in ["no_touch_target","touch_blocked","invalid_release_aim","door_refused"]: _casts.erase(actor)
		return delivery
	var source_origin: Array = delivery.get("source_origin",delivery.get("position",delivery.get("origin",[])))
	delivery.erase("source_origin") # Presentation context never changes payload/native flight shapes.
	var effect_rules: String = ""
	if not _controlled:
		var supported: Dictionary = c.health_effects.compatibility(cast.selection.settings)
		if not supported.ok:
			if cast.phase == "windup": _casts.erase(actor)
			return supported
		effect_rules = supported.fingerprint
	var payload := {"session":_scope,"cast":cast.id,"caster":actor,"selection":cast.selection.duplicate(true),"power":read.quote.context.duplicate(true),"controlled":_controlled,"receiver":_receiver_id,"payment":{"cost":int(read.quote.cost),"debit":int(read.debit)},"effect_rules":effect_rules}
	var was_busy := _busy
	_busy = true
	var prepared: Dictionary = _receive("delivery_prepare",[payload.duplicate(true),delivery.duplicate(true)])
	_busy = was_busy
	if _scope!=payload.session or c.snapshot().session!=_scope or not _casts.has(actor): return fail("retired_release","The caster retired during preparation.")
	if not D.keys(prepared,["ok","ticket"]) or not prepared.get("ok",false) or prepared.get("ticket") != {"session":payload.session,"cast":cast.id,"receiver":_receiver_id}:
		_receive("delivery_cancel",[{"session":payload.session,"cast":cast.id,"receiver":_receiver_id}])
		if cast.phase == "windup": _casts.erase(actor)
		return fail("delivery_preparation_failed","No cost or delivery committed: payload preparation failed.")
	var fresh := _release_admission(cast.selection,r.get("template",""),direct and direct_npc_queries(actor))
	if not fresh.ok or fresh.quote.context != read.quote.context or fresh.conditions != read.conditions:
		_receive("delivery_cancel",[prepared.ticket])
		if cast.phase == "windup": _casts.erase(actor)
		return fail("release_context_changed","Preparation changed required caster context; no payment committed.")
	_work = {"cast":cast.duplicate(true),"payload":payload,"delivery":delivery,"prepared":prepared,"quote":read.quote,"awards":practice.awards,"debit":read.debit,"phase":"payment","request":{},"av":{"session":_scope,"cast":cast.id,"caster":actor,"spell":cast.selection.spell,"element":cast.selection.settings.element,"mode":cast.selection.settings.target,"source":source_origin.duplicate(),"point":delivery.get("origin",source_origin).duplicate(),"flight":delivery.kind == "flight"}}
	if not group.is_empty(): _work.group = group
	return {"ok":true}
func practice_awards(quote: Dictionary, debit: int, actor: String) -> Dictionary:
	var awards := {}
	if actor != _core.get_ref().player_actor: return {"ok":true,"awards":awards}
	var mode: String = _policy.practice.mode
	var delayed: Dictionary = quote.get("delayed",{})
	var pending := {}
	for i in quote.schools.size():
		var school: String = quote.schools[i]
		var batch: bool = delayed.get(i) == "identify"
		var cost: int = int(quote.deferred_cost) if batch else int(quote.get("release_cost",quote.cost))
		var basis := cost if mode == "calculated-cost" else (cost if batch else debit) if mode == "actual-debit" else 1
		var amount := int(basis*int(_policy.practice.numerator)/int(_policy.practice.denominator))
		var total: int = int(awards.get(school,0))+amount if mode == "per-effect" else maxi(int(awards.get(school,0)),amount)
		if total > 1000000: return fail("unsupported_practice_amount","Calculated practice exceeds CHAR's supported action domain; no release/payment committed.")
		if delayed.has(i):
			if amount > 0: pending[i] = {school:amount}
		else: awards[school] = total
	# A same-school immediate entry still trains. Distinct-school awards
	# already earned by that entry must not recur on deferred use.
	if mode != "per-effect":
		for i in pending.keys():
			if awards.has(quote.schools[i]) and (mode == "distinct-school" or delayed[i] != "identify"): pending.erase(i)
	return {"ok":true,"awards":awards,"pending":pending}

func deferred_award(payload: Dictionary, component: int) -> Dictionary:
	if _item(payload.selection): return {"ok":true,"awards":{},"shared":false}
	var q := quote_power(payload.selection.settings,payload.power.skills)
	if not q.ok: return q
	var plan := practice_awards(q,int(payload.payment.debit),payload.caster)
	if not plan.ok: return plan
	return {"ok":true,"awards":plan.get("pending",{}).get(component,{}),"shared":_policy.practice.mode != "per-effect"}
var _trap_drain := {}
func dungeon_drain(owner: Node, op: Dictionary, amount: int) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if _busy or not _trap_drain.is_empty() or owner != c.placement.assembly.mechanism_owner() or not owner.script_current(op) or op.kind != 28 or owner.scope() != c.snapshot().session or _scope not in ["",owner.scope()]:
		return fail("stale_trap","Current magicka drain required.")
	_scope = owner.scope()
	var v: Dictionary = c.actors.vital_projection(_scope,c.player_actor)
	if not v.ok: return v
	var source := "trap-"+str(op.source)
	var operation := "drain-"+JSON.stringify([owner.visit(),op.key,v.revision,source]).sha256_text()
	_trap_drain = {"schema":"vital-intake-v1","session":_scope,"actor":c.player_actor,"caller":"magic-casting",
		"operation":operation,"content":v.content,"revision":v.revision,"action":"drain","pool":"magicka","unit":"points","amount":amount,
		"attribution":{"source":source,"cause":"dungeon-trap","component":operation}}
	var result: Dictionary = c.actors.vital_intake(self,_trap_drain)
	if result.ok:
		result = c.actors.acknowledge_vital(self,_trap_drain)
		if result.ok: result = c.actors.release_vital(self,_trap_drain)
	_trap_drain = {}
	return result

func vital_operation_current(r: Dictionary) -> bool:
	if not _trap_drain.is_empty() and r == _trap_drain: return true
	return not _work.is_empty() and _work.get("request") == r and _work.phase == "payment"
func practice_current(r: Dictionary) -> bool: return not _work.is_empty() and _work.get("practice") == r and _work.phase == "practice"
func retry_release() -> Dictionary:
	if _busy or _work.is_empty(): return fail("no_release","No outstanding release.")
	_busy = true
	var result := _resume_release()
	_busy = false
	return result

## One wind-up/recovery for the group. Each member has its own cast ID,
## receiver ticket and payment. Keep only unpaid/prepared work for retry.
func _resume_release() -> Dictionary:
	while _work.has("group"):
		var group: Dictionary = _work.group
		var actor: String = _work.cast.actor
		var live: Dictionary = _casts.get(actor,{})
		if live.is_empty(): return fail("retired_release","Group caster retired.")
		if _work.phase != "next-member":
			var result := _continue_release()
			if not result.ok or group.remaining.is_empty(): return result
			if not _casts.has(actor) or live.selection.session != _scope: return fail("retired_release","The group retired after commitment.")
			var next: Dictionary = _core.get_ref().items.enchantments.next_use(live.selection,group.remaining.pop_front())
			if not next.ok:
				result.stopped = next.kind
				return result
			if _serial >= 9007199254740990:
				result.stopped = "sequence_exhausted"
				return result
			_serial += 1
			_work = {"phase":"next-member","cast":{"actor":actor,"id":"cast-"+str(_serial),"selection":next.selection,"phase":"committing"},"group":group}
		var candidate: Dictionary = _work.cast
		var previous: String = live.id
		live.id = candidate.id
		var checked := _prepare_release(candidate,group)
		if not checked.ok:
			live.id = previous
			if checked.kind in ["delivery_preparation_failed","magic_geometry_unavailable","delivery_unavailable","restrictions_unavailable","release_context_changed"]:
				return checked
			_work.clear()
			return {"ok":true,"kind":"released","cast":previous,"stopped":checked.kind,"controlled":_controlled}
		live.selection = candidate.selection
	return _continue_release()
## A final-condition item finishes its released payload before cleanup. The
## condition participant owns retry of this callback and all later phases.
func deliver_item_release(owner: Object, work: Dictionary) -> Dictionary:
	if owner != _core.get_ref().items.enchantments or not _busy or not is_same(_work,work) or work.phase != "payment" or not _item(work.cast.selection): return fail("stale_release","The item release is no longer active.")
	if work.delivery.kind == "flight":
		_flights[work.cast.id] = Local.launch(work)
		return {"ok":true}
	return _direct_delivery(work)

func _direct_delivery(work: Dictionary) -> Dictionary:
	var delivered := _receive("delivery_commit",[work.prepared.ticket,work.payload.duplicate(true),work.delivery.duplicate(true)])
	if delivered.ok and not _flights.is_empty(): Local.publish_budget(self,work.payload.cast,int(delivered.get("budget",0)))
	if delivered.ok and work.get("delivery",{}).get("profile",{}).has("field"):
		work["field"] = {"active":{"payload":work.payload.duplicate(true),"prepared":work.prepared.duplicate(true)},"delivery":work.delivery,"budget":delivered.get("budget",0)}
	return delivered
func delivering_cast(fact: Dictionary) -> bool:
	return _busy and _work.get("phase")=="quest-release" and is_same(fact,_work.get("observation"))

# A release can outlive its full selection. Preserve only the predicates
# needed by current subscriptions across payment and receiver cleanup.
func _observe_player(c: RefCounted, cast: Dictionary, source: String) -> void:
	if cast.actor!=c.player_actor or c.quests.casts.waiting.is_empty(): return
	var effects := {}
	for entry in cast.selection.settings.effects: effects[entry.effect] = true
	_work.observation = {"session":_scope,"actor":cast.actor,"cast":cast.id,"source":source,
		"spell":cast.selection.spell,"effects":effects}

func _continue_release() -> Dictionary:
	var c: RefCounted = _core.get_ref(); var cast: Dictionary = _work.cast; var actor: String = cast.actor
	if _work.phase == "payment" and _item(cast.selection):
		_casts[actor].phase = "committing"
		var charged: Dictionary = c.items.enchantments.pay_cast(self,_work)
		if not charged.ok: return charged
		if _work.is_empty() or not _casts.has(actor) or c.snapshot().session != _scope: return fail("retired_release","The item release retired during payment.")
		_observe_player(c,cast,"player-item")
		_casts[actor].phase = "committing"
		_work.phase = "receiver-finish"
	if _work.phase == "payment":
		var vital: Dictionary = c.actors.vital_projection(_scope,actor)
		_work.request = {"schema":"vital-intake-v1","session":_scope,"actor":actor,"caller":"magic-casting","operation":cast.id,"content":vital.content,"revision":vital.revision,"pool":"magicka","unit":"points","action":"spend","amount":_work.debit,"attribution":{"source":actor,"cause":cast.id,"component":"spell-cost"}}
		var paid: Dictionary = c.actors.vital_intake(self,_work.request)
		if _work.is_empty() or c.snapshot().session != _scope: return fail("retired_release","The paid operation's scope retired; no replacement-session delivery is permitted.")
		if not paid.get("ok",false): return paid
		_work.phase = "delivery"; _casts[actor].phase = "committing"
	if _work.phase == "delivery":
		if _work.delivery.kind == "flight":
			_flights[cast.id] = Local.launch(_work)
		else:
			var delivered := _direct_delivery(_work)
			if _work.is_empty() or c.snapshot().session != _scope: return fail("retired_release","Delivery's scope retired.")
			if not delivered.get("ok",false): return fail("delivery_recovery","Paid release requires same-ticket delivery recovery; no refund or replay.")
		_work.phase = "practice"
	if _work.phase == "practice":
		if actor == c.player_actor and not c.actors.vital_projection(_scope,actor).get("zero_health",true):
			if not _work.awards.is_empty():
				_work["practice"] = {"session":_scope,"actor":actor,"cast":cast.id,"awards":_work.awards}
				var practiced: Dictionary = c.actors.magic_practice(self,_work.practice)
				if not practiced.ok: return practiced
			if c.magic.validate(cast.selection).ok: _last[actor] = cast.selection.duplicate(true)
		if cast.selection.source.kind in ["learned","condition"]: _observe_player(c,cast,"player-learned")
		_work.phase = "vital-finish"
		_work.erase("awards"); _work.erase("practice")
		_work.quote = {"cost":_work.quote.cost}; _work.payload = {}; _work.delivery = {"kind":_work.delivery.kind}; _work.cast = {"id":cast.id,"actor":actor}
	if _work.phase == "vital-finish":
		var acknowledged: Dictionary = c.actors.acknowledge_vital(self,_work.request)
		if not acknowledged.ok: return acknowledged
		var freed: Dictionary = c.actors.release_vital(self,_work.request)
		if not freed.ok: return freed
		_work.erase("request")
		_work.phase = "receiver-finish"
	if _work.phase=="receiver-finish" and _work.delivery.kind != "flight":
		var finished := _receive("delivery_finish",[_work.prepared.ticket])
		if not finished.get("ok",false): return fail("delivery_cleanup_recovery","Delivered release awaits receiver cleanup; payment and practice are already complete.")
	if _work.has("field"):
		Local.field(self,_work.field.active,_work.field.delivery,_work.field.budget)
		_work.erase("field")
	if _work.has("observation"):
		_work.phase = "quest-release"
		if not c.quests.casts.receive(self,_work.observation):
			return fail("observation_recovery","Committed release awaits quest delivery.")
		_work.erase("observation")
	var event := {"session":_scope,"actor":actor,"cast":cast.id,"cost":_work.quote.cost,"spent":_work.debit,"controlled":_controlled}
	var visual: Dictionary = _work.av.duplicate(true)
	if _work.has("group") and not _step.is_empty() and _flights.has(cast.id):
		if not _step.has("group_flights"): _step.group_flights = []
		_step.group_flights.append(cast.id)
	_casts[actor].phase = "recovery"
	if _ready.erase(actor) and actor == c.player_actor and not _work.quote.has("door"): ready_cleared.emit(_scope)
	_work.clear()
	announcing_release = true
	released.emit(event)
	announcing_release = false
	changed.emit(actor)
	_cue("release",visual)
	if not visual.flight: _cue("impact",visual)
	if actor != c.player_actor and _step.is_empty() and not c.enemies.sensory_actor(_scope,actor).ok: _casts.erase(actor)
	return {"ok":true,"kind":"released","cast":cast.id,"controlled":_controlled}
func _fly(id: String, ns: int) -> Dictionary:
	return Local.advance(self,id,ns)

static func _presentation_timing(cast: Dictionary) -> Dictionary:
	var timing := {}
	for key in ["id","phase","elapsed_ns","windup_ns","recovery_ns"]:
		if cast.has(key): timing[key] = cast[key]
	return timing

## Detached current timeline for world sprites. Hand policy is first-person only.
func sprite_timing(scope: String, actor: String) -> Dictionary:
	if scope != _scope or not _casts.has(actor): return {}
	return _presentation_timing(_casts[actor])

## Current art selection only. No release, aim, handoff or mutable spell.
func ready_art(actor: String) -> Dictionary:
	if not _ready.has(actor): return {}
	var selection: Dictionary = _ready[actor].selection
	var element: String = selection.settings.element
	return {"session":_scope,"spell":selection.spell,"element":element,"target":selection.settings.target,"hands":_policy.hands[element].duplicate(true)}

func presentation(actor: String) -> Dictionary:
	var cast: Dictionary = _casts.get(actor,{})
	return {"visible":not cast.is_empty(),"session":_scope,"cast":_presentation_timing(cast),"policy":_policy.get("hands",{}).get(cast.get("selection",{}).get("settings",{}).get("element",""),{}).duplicate(true)}
func native_state() -> Dictionary:
	var p := {"schema":"magic-casting-native-v2","serial":_serial,"ready":_ready.duplicate(true),"casts":_casts.duplicate(true),"last":_last.duplicate(true),"flights":_flights.duplicate(true),"receiver":_receiver_id if not _ready.is_empty() or not _casts.is_empty() or not _last.is_empty() or not _flights.is_empty() else ""}
	for r: Dictionary in p.ready.values():
		r.erase("handoff")
		r.erase("requests")
		if not r.aim.is_empty(): r.aim = {"origin":preload("res://scripts/combat/magic_contact_world.gd").vector(r.aim.origin),"direction":preload("res://scripts/combat/magic_contact_world.gd").vector(r.aim.direction)}
	return p
static func numeric_vector(v: Variant) -> bool:
	if not v is Array or v.size() != 3: return false
	for n in v:
		if not Rules.number(n,-10000000,10000000): return false
	return true
func validate_native(p: Dictionary, actors: Dictionary) -> Dictionary:
	if not D.keys(p,["schema","serial","ready","casts","last","flights","receiver"]) or p.schema != "magic-casting-native-v2" or not D.N.integer(p.serial,0,9007199254740990): return fail("invalid_casting_state","Complete current casting state required.")
	for field in ["ready","casts","last","flights"]:
		if not p[field] is Dictionary: return fail("invalid_casting_state","Explicit current owner maps required.")
	if p.receiver == "" and (not p.ready.is_empty() or not p.casts.is_empty() or not p.last.is_empty() or not p.flights.is_empty()): return fail("missing_delivery_receiver","Current casting facts require their delivery contract.")
	if not p.receiver is String or (not p.receiver.is_empty() and (p.receiver != _receiver_id or not receiver_available())): return fail("missing_delivery_receiver","Required controlled delivery contract is unavailable.")
	var cast_ids := {}
	for field in ["ready","casts","last"]:
		for actor: String in p[field]:
			var recovery: bool = field == "casts" and p[field][actor] is Dictionary and p[field][actor].get("phase") == "recovery"
			if not recovery and not actors.has(actor): return fail("missing_casting_actor","Casting references unknown learned actor state.")
			var value: Variant = p[field][actor]
			if not value is Dictionary: return fail("invalid_casting_state","Malformed current caster state.")
			var selection: Variant = value if field == "last" else value.get("selection")
			if not valid_selection_shape(selection): return fail("invalid_casting_state","Exact source selection required.")
			if selection.actor != actor: return fail("invalid_casting_state","Captured actor attribution mismatch.")
			if _item(selection):
				var c: RefCounted = _core.get_ref()
				if field == "ready" and (not c.items.enchantments.valid_source(selection) or not c.items.enchantments.use_plan(selection).ok or value.get("aim") != {}): return fail("invalid_casting_state","A ready item requires its first member and a fresh aim.")
				var definition: Dictionary = c.magic.definition(selection.spell)
				if field == "last" or not c.items.enchantments.valid_source(selection) or not definition.ok or definition.fingerprint != selection.fingerprint or definition.spell != selection.settings: return fail("incompatible_payload","Required item power settings changed.")
			elif recovery:
				var definition: Dictionary = _core.get_ref().magic.definition(selection.spell)
				if not definition.ok or definition.fingerprint != selection.fingerprint or definition.spell != selection.settings: return fail("incompatible_payload","Required paid recovery definition/provider changed.")
			else:
				var entry: Dictionary = actors[actor].entries.get(selection.get("entry"),{})
				if entry.is_empty() or selection.spell != entry.spell or selection.variant != entry.variant or selection.settings != entry.settings or selection.fingerprint != entry.fingerprint or selection.source != entry.source or selection.entry_revision != entry.revision: return fail("invalid_casting_state","Required selected knowledge/settings/source changed.")
			if field == "ready":
				if not D.keys(value,["selection","template","aim","automatic"]) or not value.automatic is bool or not value.template is String or not value.aim is Dictionary: return fail("invalid_casting_state","Complete uncast preparation required.")
				if not value.aim.is_empty() and (not D.keys(value.aim,["origin","direction"]) or not numeric_vector(value.aim.origin) or not numeric_vector(value.aim.direction) or absf(preload("res://scripts/combat/magic_contact_world.gd").point(value.aim.direction).length()-1.0) > 0.00001): return fail("invalid_casting_state","Invalid saved NPC aim.")
			if field == "casts":
				if not D.keys(value,["id","actor","phase","elapsed_ns","windup_ns","recovery_ns","health","selection"]) or value.actor != actor or value.phase not in ["windup","recovery"] or not cast_id(value.id,int(p.serial)): return fail("invalid_casting_state","Complete live cast phase required.")
				if cast_ids.has(value.id): return fail("invalid_casting_state","A cast cannot belong to two casters.")
				cast_ids[value.id] = actor
				for key in ["elapsed_ns","windup_ns","recovery_ns","health"]:
					if not D.N.integer(value[key],0,120000000000): return fail("invalid_casting_state","Invalid eligible phase timing.")
				if value.elapsed_ns >= value.windup_ns+value.recovery_ns and value.phase == "recovery": return fail("invalid_casting_state","Completed recovery must be released.")
				if (value.phase == "windup" and (value.elapsed_ns >= value.windup_ns or p.ready.get(actor,{}).get("selection") != selection)) or (value.phase == "recovery" and value.elapsed_ns < value.windup_ns): return fail("invalid_casting_state","Saved casting phase is incoherent.")
	var balances := {}
	for id: String in p.flights:
		var f: Variant = p.flights[id]
		if not D.keys(f,["payload","prepared","flight","remaining_ns"]) or not D.N.integer(f.remaining_ns,1,60000000000): return fail("invalid_casting_state","Complete live released flight required.")
		var flight: Variant = f.flight
		if not flight is Dictionary or not numeric_vector(flight.get("position")): return fail("invalid_casting_state","Invalid saved local position.")
		if flight.get("kind")!="field" and (not numeric_vector(flight.get("direction")) or absf(Local.Geo.point(flight.direction).length()-1.0)>0.00001): return fail("invalid_casting_state","Saved direction must be normalized.")
		if not f.payload is Dictionary: return fail("invalid_casting_state","Missing payload.")
		var repeated: bool = f.payload.has("event")
		var returning: bool = f.payload.has("return_path")
		if not cast_id(f.payload.get("cast"),int(p.serial)) or (returning and (not repeated or _controlled)): return fail("invalid_casting_state","Invalid live flight identity.")
		var paid: String = f.payload.cast
		if not D.keys(f.prepared,["ok","ticket"]) or f.prepared.ok!=true or not D.keys(f.prepared.ticket,["session","cast","receiver"]+(["event"] if repeated else [])+(["return_id"] if returning else [])) or f.prepared.ticket.cast!=paid or f.prepared.ticket.receiver!=p.receiver: return fail("invalid_casting_state","Required released delivery ticket mismatch.")
		if not D.keys(f.payload,["session","cast","caster","selection","power","controlled","receiver","payment","effect_rules"]+(["event","budget"] if repeated else [])+(["return_path"] if returning else [])) or (not returning and paid!=id) or f.payload.receiver!=p.receiver or f.payload.controlled!=_controlled or not D.keys(f.payload.payment,["cost","debit"]): return fail("invalid_casting_state","Complete captured source/power/payment required.")
		for amount in f.payload.payment.values():
			if not D.N.integer(amount,0,1000000000): return fail("invalid_casting_state","Invalid captured payment domain.")
		if f.payload.payment.debit > f.payload.payment.cost or not f.payload.controlled is bool or not f.payload.effect_rules is String or (_controlled and f.payload.effect_rules != ""): return fail("invalid_casting_state","Invalid captured payment or effect-rule context.")
		if repeated and (not D.N.integer(f.payload.event,1,9007199254740990) or f.prepared.ticket.event!=f.payload.event or not D.N.integer(f.payload.budget,0,f.payload.payment.debit)): return fail("invalid_casting_state","Invalid pending delivery identity or absorption budget.")
		if f.prepared.ticket.session != f.payload.session or not D.IDs.valid_id(f.payload.session): return fail("invalid_casting_state","Required released scope attribution mismatch.")
		if cast_ids.has(paid) and cast_ids[paid] != f.payload.caster: return fail("invalid_casting_state","Released flight/cast attribution mismatch.")
		if not valid_selection_shape(f.payload.selection) or not flight.has("kind") or not flight.has("mode") or f.payload.selection.session!=f.payload.session: return fail("invalid_casting_state","Missing release attribution.")
		var locked := delivery_policy(f.payload.selection.spell)
		var terms := [f.payload.get("budget",f.payload.payment.debit),f.payload.payment,f.payload.caster,f.payload.selection,f.payload.power]
		if balances.has(paid) and balances[paid] != terms: return fail("invalid_casting_state","Conflicting cast-wide refund or release terms.")
		balances[paid] = terms
		if locked.is_empty() or not (Local.valid_return(self,id,f) if returning else Local.valid_object(f,locked)): return fail("incompatible_payload","Required delivery profile or local progress changed.")
		if f.payload.selection.actor != f.payload.caster or (not returning and f.payload.selection.settings.get("target") != flight.mode): return fail("invalid_casting_state","Captured caster/target attribution mismatch.")
		if _item(f.payload.selection) and (not _core.get_ref().items.enchantments.valid_source(f.payload.selection) or f.payload.payment != {"cost":0,"debit":0}): return fail("incompatible_payload","Released item power changed.")
		var door := ""
		if not _controlled:
			var compatible: Dictionary = _core.get_ref().health_effects.compatibility(f.payload.selection.settings)
			door = compatible.get("door","")
			if not compatible.ok or compatible.fingerprint != f.payload.effect_rules: return fail("incompatible_payload","Required released effect policy changed.")
		var spell: Dictionary = _core.get_ref().magic.definition(f.payload.selection.get("spell",""))
		if not spell.ok or spell.fingerprint != f.payload.selection.get("fingerprint") or spell.spell != f.payload.selection.get("settings"): return fail("incompatible_payload","Required released effect/provider/settings unavailable.")
		if not f.payload.power is Dictionary or not f.payload.power.get("skills") is Dictionary or not D.N.integer(f.payload.power.get("level"),1,1000000): return fail("invalid_casting_state","Required captured caster power missing.")
		if door != "" or flight.has("door"):
			var q := quote_power(spell.spell,f.payload.power.skills)
			if not q.ok or q.get("door","") != flight.get("door","") or q.has("door") != flight.has("door"): return fail("invalid_casting_state","Released delivery operation changed.")
			if q.has("door"):
				if door != q.door: return fail("invalid_casting_state","Door operation disagrees with its retained receiver.")
				var s: Dictionary = f.payload.selection
				var e: Dictionary = actors.get(s.actor,{}).get("entries",{}).get(s.entry,{})
				if e.is_empty() or e.spell != s.spell or e.source != s.source or e.revision != s.entry_revision or s.variant != e.variant or s.session != f.payload.session or f.payload.payment != {"cost":q.cost,"debit":q.cost}: return fail("invalid_casting_state","Exact door release, source and debit required.")
				var power: Dictionary = f.payload.power
				if not D.keys(power,["ok","living","revision","template","skills","level","magicka"]) or power.ok != true or power.living != true or power.template != "" or not D.N.integer(power.revision,1,9007199254740990) or not D.N.integer(power.magicka,q.cost,1000000000) or not D.keys(power.skills,[q.schools[0]]): return fail("invalid_casting_state","Invalid captured player practice or payment terms.")
	return {"ok":true}
static func valid_selection_shape(s: Variant) -> bool:
	if not D.keys(s,["schema","session","actor","entry","spell","variant","source","settings","entry_revision","content","fingerprint"]) or s.schema != "magic-selection-v1" or not s.settings is Dictionary or not s.source is Dictionary: return false
	for key in ["session","actor","entry","spell","variant"]:
		if not D.IDs.valid_id(s[key]): return false
	return D.N.integer(s.content,0,9007199254740990) and D.N.integer(s.entry_revision,1,9007199254740990)
static func cast_id(id: Variant, serial: int) -> bool:
	if not id is String or not id.begins_with("cast-"): return false
	var suffix: String = id.trim_prefix("cast-")
	return suffix.is_valid_int() and str(int(suffix)) == suffix and int(suffix) > 0 and int(suffix) <= serial
func restore_native(scope: String, p: Dictionary) -> Dictionary:
	_scope = scope; _serial = int(p.serial); _packet = -1
	_ready = p.ready.duplicate(true); _casts = p.casts.duplicate(true); _last = p.last.duplicate(true); _flights = p.flights.duplicate(true)
	var c: RefCounted = _core.get_ref()
	for field in [_ready,_casts,_last]:
		for actor: String in field:
			var selection: Dictionary = field[actor] if field == _last else field[actor].selection
			selection.session = scope; selection.content = c.magic.definitions.content_ticket()
	for actor: String in _ready:
		_ready[actor].automatic = false
		_automatic_sequence += 1
		_ready[actor]["handoff"] = {"session":scope,"actor":actor,"entry":_ready[actor].selection.entry,"sequence":_automatic_sequence}
		_ready[actor]["requests"] = {"input":0,"selection":0,"coordinator":0}
		var aim: Dictionary = _ready[actor].aim
		if not aim.is_empty(): _ready[actor].aim = {"origin":preload("res://scripts/combat/magic_contact_world.gd").point(aim.origin),"direction":preload("res://scripts/combat/magic_contact_world.gd").point(aim.direction)}
	for actor: String in _casts.keys():
		if _casts[actor].phase == "windup": _casts.erase(actor)
	for flight: Dictionary in _flights.values():
		flight.payload.session = scope
		flight.payload.selection.session = scope; flight.payload.selection.content = c.magic.definitions.content_ticket()
		flight.prepared.ticket.session = scope
		# Later events acquire a fresh ticket only at their own deadline.
		if flight.payload.has("event"): continue
		var restored: Dictionary = _receive("delivery_restore",[flight.prepared.ticket,flight.payload.duplicate(true),flight.flight.duplicate(true)])
		if not restored.get("ok",false): return fail("delivery_restore_failed","Required released payload reconstruction failed.")
	return _load()
func retire(scope: String) -> void:
	if scope != _scope: return
	if _hold != 0: _core.get_ref().gates.release(_hold,"magic-release"); _hold = 0
	var tickets := {}
	for flight: Dictionary in _flights.values(): tickets[flight.prepared.ticket.get("return_id",flight.payload.cast)] = flight.prepared.ticket
	if _work.has("prepared"): tickets[_work.cast.id] = _work.prepared.ticket
	for ticket: Dictionary in tickets.values(): _receive("delivery_cancel",[ticket])
	_scope = ""; _ready.clear(); _casts.clear(); _last.clear(); _flights.clear(); _work.clear(); _step.clear(); _immediate = ""; _serial = 0; _automatic_sequence = 0; _packet = -1; _busy = false
	_av_sequence = 0; _av_current = {}; _admission_offsets.clear()
	release_probe.clear()
	admission_probe.clear()
	_npc_effect_providers.clear()
