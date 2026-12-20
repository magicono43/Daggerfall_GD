extends RefCounted
## COMBAT retains admission, clock, marker and resolution obligations. NPC owns
## fresh decisions; rendering observes this owner and cannot trigger outcomes.
const Data = preload("res://scripts/data/enemy_attacks.gd")
const E = preload("res://scripts/data/enemy_archetypes.gd")
const Contact = preload("res://scripts/combat/melee_contact.gd")
const Policy = preload("res://scripts/rule/enemy_melee_policy.gd")
const WaitingRead = preload("res://scripts/session/enemy_waiting_read.gd")
## A committed actor swing that never enters physical settlement. Presentation
## may observe this edge only. No gameplay callback or delivery obligation.
signal melee_missed(session: String, actor: String, attack: String, profile: String)

var _core: WeakRef
var _provider: WeakRef
var _scope := ""
var _states := {}
var _profiles := {}
var _packet := {}
var _result := {}
var _busy := false
var _serial := 0
var _content := -1
var retired_obligations := {}
var _outcomes := {} # Bounded compact receipts, independently addressable by ID.
const MAX_ATTACKS := 65536
var faults := {} # Isolated failure-only fixture seam; never a player preference.
var _real_settlement := false
var _waiting_read: RefCounted # Current callback-free waiting run only; never SAVE.
var _character_reads := {} # Current CHAR ports for this owner's live actor states.

func _init(core: RefCounted) -> void: _core = weakref(core)
func failure(kind: String) -> Dictionary: return {"ok":false,"kind":kind}
func rest_quiet() -> bool:
	if _busy or not retired_obligations.is_empty() or not _outcomes.is_empty(): return false
	for state: Dictionary in _states.values():
		if not state.get("attack",{}).is_empty() or not state.get("admission",{}).is_empty() or not state.get("draws",{}).is_empty(): return false
	return true
func service_binding() -> Dictionary:
	return {"role":"enemy-attacks","owner":"COMBAT","provider":self,"lifetime":"session","ready":true,"required":true,"random_purposes":["combat"]}
func bind(scope: String, services: Array) -> Dictionary:
	var selected := services.filter(func(s: Dictionary): return s.get("enemy_attack_resolution",false))
	if selected.size() > 1: return failure("ambiguous_attack_provider")
	_scope = scope; _provider = null; _real_settlement = false
	if selected.is_empty(): return {"ok":true,"available":false}
	var s: Dictionary = selected[0]
	if s.get("owner") != "COMBAT" or s.get("lifetime") != "session" or not s.get("ready",false) or not is_instance_valid(s.get("provider")): return failure("invalid_attack_provider")
	for method in ["attack_restrictions","attack_resolve","attack_door"]:
		if not s.provider.has_method(method): return failure("missing_attack_method")
	_provider = weakref(s.provider)
	if s.has("settlement_contract"):
		if s.settlement_contract != "physical-settlement-v1" or not _core.get_ref().physical.binding_matches(s.provider): return failure("unqualified_enemy_settlement")
		_real_settlement = true
	return {"ok":true,"available":true}
func real_settlement() -> bool: return _real_settlement
func settlement_request_current(owner: Object, request: Dictionary) -> bool:
	var a: Dictionary = _states.get(request.get("intent",{}).get("actor"),{}).get("attack",{})
	return owner == _core.get_ref().physical and _real_settlement and _scope == request.get("session") and not a.is_empty() and a.pending == request
func available() -> bool: return _provider != null and is_instance_valid(_provider.get_ref())
## Attacks, admission, draws and pending deliveries all belong to these states.
func updates_covered_by(selected: Dictionary) -> bool:
	return get_script().resource_path == "res://scripts/combat/enemy_attacks.gd" and selected.has_all(_states.keys())
func required_updates() -> Array:
	var result := []
	for actor: String in _states:
		var s: Dictionary = _states[actor]
		if not s.attack.is_empty() or not s.get("admission",{}).is_empty() or not s.draws.is_empty(): result.append(actor)
	return result
func requires_actor_boundary(packet: Dictionary) -> bool:
	if not _real_settlement or packet.get("session") != _scope: return false
	var core: RefCounted = _core.get_ref()
	var elapsed := int(packet.get("elapsed_ns",0))
	var physical: Variant = core.get("physical")
	if get_script().resource_path == "res://scripts/combat/enemy_attacks.gd" and physical is Object and physical.has_method("owns_actor_boundaries") and physical.owns_actor_boundaries() == true: return false
	# Settle performed player work before a possible attack admission/contact.
	# Sleeping actors cannot admit attacks. Relevance still schedules unfinished
	# COMBAT obligations, including delivery retries, irrespective of distance.
	for actor in core.sensing.relevance.scheduled(_scope,packet):
		var s: Dictionary = _states.get(actor,{})
		if s.is_empty(): return true
		var a: Dictionary = s.attack
		if not a.is_empty() and not a.pending.is_empty(): return true
		if not a.is_empty() and a.phase not in ["finished","cancelled"]:
			if _due(a,elapsed): return true
			continue # Settled recovery only advances its existing clock.
		if not s.get("admission",{}).is_empty() or not s.get("draws",{}).is_empty(): return true
		if int(s.remaining_ns) > elapsed: continue
		# Use the same DATA opportunity phase as _advance_actor, rather than
		# treating an expired cooldown as a new opportunity every physics tick.
		var id: String = core.sensing.relevance.attack_profile(actor)
		var p: Dictionary
		if _content == core.actors.definitions.content_ticket() and _profiles.has(id):
			p = _profiles[id]
		else:
			var read := profile(actor)
			if not read.ok: return true
			p = read.value
		var opportunity := int(p.opportunity_ns)
		var first := opportunity-int(s.phase_ns)
		if first < int(s.remaining_ns):
			first += ceili(float(int(s.remaining_ns)-first)/float(opportunity))*opportunity
		if first <= elapsed: return true
	return false
func current() -> bool:
	var core: RefCounted = _core.get_ref()
	return core != null and core.snapshot().session == _scope and core.snapshot().ready and not core.busy() and core.gates.simulation() and available()
func _call(method: String, request: Dictionary) -> Dictionary:
	_waiting_read = null
	if _real_settlement and method == "attack_resolve":
		var captured_scope := _scope
		var physical: Dictionary = _core.get_ref().physical.enemy_contact(self,request)
		return physical if _scope == captured_scope and _core.get_ref().snapshot().session == captured_scope else failure("stale_physical_delivery")
	if not current(): return failure("attack_provider_unavailable")
	var monitor := preload("res://scripts/rule/formula_error_monitor.gd").new()
	OS.add_logger(monitor)
	var value: Variant = _provider.get_ref().call(method,request.duplicate(true))
	OS.remove_logger(monitor)
	if not current() or not monitor.errors.is_empty() or not value is Dictionary or value.get("ok") != true: return failure("attack_technical_failure")
	return value
func profile(actor: String) -> Dictionary:
	var read := _profile(actor)
	return {"ok":true,"value":read.value.duplicate(true)} if read.ok else read
## Current bound setup, borrowed only inside this owner. No mutable profile is
## passed to a provider; admitted attacks still capture their own timing profile.
func _profile(actor: String) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	var runtime: RefCounted = core.enemies.runtime_actor(_scope,actor) if core.enemies.has_method("runtime_actor") else null
	var actor_info: Dictionary = runtime.movement if runtime != null else core.enemies.movement_actor(_scope,actor,true)
	if not actor_info.ok: return actor_info
	var ticket: int = core.actors.definitions.content_ticket()
	if ticket != _content: _profiles.clear(); _content = ticket
	if not _profiles.has(actor_info.attack):
		var read: Dictionary = core.actors.definitions.query(Data.DOMAIN,"profiles",actor_info.attack)
		if not read.ok: return read
		_profiles[actor_info.attack] = read.record.value.duplicate(true)
	return {"ok":true,"value":_profiles[actor_info.attack]}
func projection(scope: String, actor: String) -> Dictionary:
	if scope != _scope or not _states.has(actor): return failure("attack_absent")
	return {"ok":true,"state":_states[actor].duplicate(true)}

func _cadence_state(actor: String, p: Dictionary, elapsed_ns: int) -> Dictionary:
	if not _states.has(actor):
		var relevance: RefCounted = _core.get_ref().sensing.relevance
		_states[actor] = {"remaining_ns":0,"phase_ns":relevance.initial_phase(actor,int(p.opportunity_ns),elapsed_ns),"attack":{},"packet":-1,"progressed":-1,"draws":{}}
		relevance.phase_assigned(actor)
	return _states[actor]

## NPC visits opportunities before COMBAT advances this packet. Read the
## interval at its beginning and compare against each exact opportunity offset.
func melee_remaining_ns(actor: String) -> int:
	return int(_states[actor].remaining_ns) if _states.has(actor) else 0

## Yield only to an actual COMBAT opportunity in this packet. No admission,
## phase change, source capture or roll. COMBAT rechecks contact and Speed.
func tactical_melee_available(actor: String, target: String, packet: Dictionary, offset_ns: int) -> bool:
	return tactical_melee_with_poses(actor,target,packet,offset_ns,{})

## Only the exact stock NPC/COMBAT composition may pass a same-decision
## contact context. This is a prospective check, never attack admission.
func tactical_melee_with_poses(actor: String, target: String, packet: Dictionary, offset_ns: int, touch: Dictionary) -> bool:
	var core: RefCounted = _core.get_ref()
	if _busy or not current() or packet != core._calendar_current or packet.get("session") != _scope: return false
	var s: Dictionary = _states.get(actor,{})
	if s.get("progressed",-1) == packet.interval or not s.get("attack",{}).is_empty() or s.has("admission"): return false
	var profile_read := _profile(actor)
	if not profile_read.ok: return false
	var p: Dictionary = profile_read.value
	var step := int(p.opportunity_ns)
	var phase: int = core.sensing.relevance.initial_phase(actor,step,packet.elapsed_ns) if s.is_empty() else s.phase_ns
	var first := step-phase
	var remaining := int(s.get("remaining_ns",0))
	if first < remaining: first += ceili(float(remaining-first)/float(step))*step
	if first < offset_ns or first > int(packet.elapsed_ns): return false
	var info: Dictionary = core.enemies.movement_actor(_scope,actor,true)
	if not info.ok: return false
	var contact := _contact({"actor":actor,"target":target,"purpose":"actor-melee"},true,p,info.layout_ticket,touch)
	return contact.ok and contact.kind == "contact"

static func _remaining_after_start(p: Dictionary, context: Dictionary, roll: int, elapsed_since_start: int) -> int:
	var interval := Policy.interval_ns(p,int(p.interval_min)+roll,int(context.level),int(context.adjustment))
	return maxi(0,interval-elapsed_since_start)

## Final synchronous admission step before MAGIC publishes a new cast.
## No provider call or fallible work follows the draw. Only the current
## interval survives. COMBAT's later pass must not subtract this time again.
func start_spell_cooldown(owner: Object, actor: String, packet: Dictionary, offset_ns: int) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if owner != core.enemy_spells or not owner.authorized(actor,"attempt") or _busy or not current():
		return failure("unauthorized_spell_cooldown")
	# A retained NPC retry can cross a hold's eligibility change. Require
	# the exact settled packet, as in advance(), without admitting new time.
	if packet != core._calendar_current or packet.session != _scope or not core.calendar.ordinary_interval_settled(packet):
		return failure("stale_spell_cooldown")
	if packet.interval <= int(_packet.get("interval",-1)) or offset_ns < 1 or offset_ns > packet.elapsed_ns:
		return failure("stale_spell_cooldown")
	var profile_read := profile(actor)
	if not profile_read.ok: return profile_read
	var context: Dictionary = core.actors.enemy_cadence_context(_scope)
	if not context.ok: return context
	var p: Dictionary = profile_read.value
	var s := _cadence_state(actor,p,packet.elapsed_ns)
	if s.progressed == packet.interval or s.remaining_ns > offset_ns or not s.attack.is_empty() or s.has("admission") or not s.draws.is_empty():
		return failure("physical_action_busy")
	if faults.get("before_spell_interval",false): return failure("controlled_spell_interval_failure")
	var interval := _draw(s,"interval",int(p.interval_max)-int(p.interval_min)+1)
	if not interval.ok: return interval
	s.remaining_ns = _remaining_after_start(p,context,interval.value,int(packet.elapsed_ns)-offset_ns)
	s.draws.clear()
	s.phase_ns = (int(s.phase_ns)+int(packet.elapsed_ns)) % int(p.opportunity_ns)
	s.eligible_offsets = []
	s.progressed = packet.interval
	return {"ok":true}

## No histories, RNG, callbacks or provider reads. Pause preserves this timeline.
func presentation_attack_id(scope: String, actor: String) -> String:
	if scope != _scope or not _states.has(actor): return ""
	var state: Dictionary = _states[actor]
	if not state.has("attack"): return ""
	var a: Dictionary = state.attack
	return "" if a.is_empty() or a.cancelled or a.phase in ["finished","cancelled"] else a.id

func presentation(scope: String, actor: String) -> Dictionary:
	if scope != _scope: return failure("stale")
	var a: Dictionary = _states.get(actor,{}).get("attack",{})
	if a.is_empty(): return {"ok":true,"active":false}
	var view := {"ok":true,"active":not a.cancelled and a.phase not in ["finished","cancelled"],"id":a.id,"phase":a.phase,"elapsed_ns":a.elapsed_ns,"windup_ns":a.windup_ns,"recovery_ns":a.recovery_ns,"marker":a.marker,"cancelled":a.cancelled}
	if a.has("sequence"):
		var sequence: Dictionary = a.sequence
		var step := mini(sequence.frames.size()-1,int(a.elapsed_ns/a.frame_ns))
		view.merge({"sequence":sequence.id,"image_slot":int(sequence.frames[step]),"markers_committed":a.cursor,"marker_count":sequence.markers.size()})
	return view
func result(scope: String, attack: String) -> Dictionary:
	return {"ok":true,"receipt":_outcomes[attack].duplicate(true)} if scope == _scope and _outcomes.has(attack) else failure("obsolete_attack")
func _retain(a: Dictionary) -> void:
	if a.phase in ["finished","cancelled"] and a.pending.is_empty():
		_outcomes.erase(a.id); return
	_outcomes[a.id] = {"id":a.id,"intent":a.intent.duplicate(true),"phase":a.phase,"marker":a.marker,"outcome":a.outcome.duplicate(true),"cancelled":a.cancelled,"cancellation":a.get("cancellation",""),"windup_ns":a.windup_ns,"recovery_ns":a.recovery_ns,"draws":a.draws.duplicate(true)}
func movement_permission(actor: String) -> Dictionary:
	var attack: Dictionary = _states.get(actor,{}).get("attack",{})
	if attack.is_empty() or attack.phase in ["finished","cancelled"]: return {"mode":"free","multiplier":1.0}
	return {"mode":attack.profile.movement,"multiplier":float(attack.profile.movement_multiplier)}
func _restrictions(actor: String) -> Dictionary:
	var value := _call("attack_restrictions",{"session":_scope,"actor":actor})
	if not value.ok: return value
	if not E.keys(value,["ok","paralyzed","disabled","knockback","block_start","interrupt","provenance"]) or not value.provenance is String or value.provenance.is_empty(): return failure("invalid_attack_restrictions")
	for field in ["paralyzed","disabled","knockback","block_start","interrupt"]:
		if typeof(value[field]) != TYPE_BOOL: return failure("invalid_attack_restrictions")
	value.knockback = value.knockback or _core.get_ref().movement.knocked_back(actor)
	return value
func tactical_restrictions(actor: String) -> Dictionary: return _restrictions(actor)

## For consecutive stock NPC clocks with no opportunity due. Only the
## disabled/paralyzed flags can change phase progression between decisions.
func tactical_waiting_read(scope: String) -> RefCounted:
	if scope != _scope or not current() or not _real_settlement: return null
	var provider: RefCounted = _provider.get_ref()
	if provider.get_script() != preload("res://scripts/session/m2_encounter_facts.gd"): return null
	return provider.attack_waiting_read(scope)

## The step port shares only the stock context proof. Actor flags are read
## again for each participant. Drop it before intent, contact or delivery and
## on every exit from advance. A plain waiting port never covers these reads.
func _stock_step_provider() -> bool:
	if not _real_settlement or get_script().resource_path != "res://scripts/combat/enemy_attacks.gd": return false
	var provider: Object = _provider.get_ref()
	return provider != null and provider.get_script() != null and provider.get_script().resource_path == "res://scripts/session/m2_encounter_facts.gd"

func _prepare_step_read() -> void:
	if _waiting_read != null or not _stock_step_provider(): return
	var c: RefCounted = _core.get_ref()
	if c.combat == self and current(): _waiting_read = _provider.get_ref().attack_step_read(c,_scope)

func _step_restrictions(actor: String) -> Dictionary:
	if _waiting_read is WaitingRead and _waiting_read.restrictions.is_valid() and _stock_step_provider():
		var flags: Dictionary = _waiting_read.restrictions.call(actor)
		if flags.ok: return flags
	return _restrictions(actor)

func _source_valid(actor: String, source: Dictionary) -> Dictionary:
	if _real_settlement: return _core.get_ref().physical.source_valid(actor,source)
	var read: Dictionary = _core.get_ref().items.equipment.attack_sources(_scope,actor)
	if not read.ok: return read
	return {"ok":true,"valid":source in read.sources}
func _cancel(s: Dictionary, reason: String) -> void:
	if s.attack.is_empty() or s.attack.phase in ["finished","cancelled"]: return
	# A released owner obligation survives interruption and has its own receipt.
	s.attack.cancelled = true
	if s.attack.pending.is_empty(): s.attack.phase = "cancelled"
	s.attack.cancellation = reason
	_retain(s.attack)
func cancel_protected_target(owner: Object, scope: String, actor: String, target: String) -> Dictionary:
	if owner != _core.get_ref().sensing or scope != _scope: return failure("unauthorized_social_cancellation")
	var s: Dictionary = _states.get(actor,{})
	if not s.is_empty() and s.get("admission",{}).get("intent",{}).get("target") == target:
		s.erase("admission"); s.draws.clear()
	if not s.is_empty() and not s.attack.is_empty() and s.attack.intent.get("target") == target and _has_marker(s.attack):
		s.remaining_ns = maxi(int(s.remaining_ns),int(s.attack.windup_ns)+int(s.attack.recovery_ns)-int(s.attack.elapsed_ns))
		_cancel(s,"pacified")
	return {"ok":true}
func _draw(s: Dictionary, key: String, bound: int) -> Dictionary:
	if s.draws.has(key): return {"ok":true,"value":s.draws[key]}
	var lease: Dictionary = _core.get_ref().randomness.source(_scope,self,"combat")
	if not lease.ok: return lease
	var value: Dictionary = lease.source.bounded(bound)
	if value.ok: s.draws[key] = value.value
	return value
func _door(intent: Dictionary, start: bool, profile_value: Dictionary, ticket: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	var value := _call("attack_door",{"session":_scope,"actor":intent.actor,"door":intent.target,"revision":intent.door_revision,"start":start,"layout_ticket":ticket})
	if not value.ok: return value
	if not E.keys(value,["ok","id","revision","closed","moving","eligible","position","provenance"]) or value.id != intent.target or not E.N.integer(value.revision,1,1000000000) or not value.position is Vector3 or not value.position.is_finite() or not value.provenance is String or value.provenance.is_empty(): return failure("invalid_door_contact")
	for field in ["closed","moving","eligible"]:
		if typeof(value[field]) != TYPE_BOOL: return failure("invalid_door_contact")
	if not value.closed or value.moving:
		core.movement.bash_unavailable(self,_scope,intent.actor,intent.target)
		return {"ok":true,"kind":"door_skipped"}
	if not value.eligible or (start and value.revision != intent.door_revision):
		core.movement.bash_unavailable(self,_scope,intent.actor,intent.target)
		return {"ok":true,"kind":"door_ineligible"}
	var pose: Dictionary = core.enemies.placement.sensory_pose(_scope,intent.actor,ticket)
	if not pose.ok: return pose
	var delta: Vector3 = value.position-pose.position
	if delta.length() > float(profile_value.reach)*float(profile_value.metres_per_reference) or not Contact.within_cone(pose.forward,delta,profile_value.start_degrees if start else profile_value.commit_degrees): return {"ok":true,"kind":"miss"}
	var space: PhysicsDirectSpaceState3D = core.enemies.placement.assembly.placement_space(ticket)
	if space == null: return failure("door_geometry_unavailable")
	var ray := PhysicsRayQueryParameters3D.create(pose.position,value.position)
	ray.exclude = [pose.rid]; ray.hit_from_inside = true
	var obstacle: Dictionary = space.intersect_ray(ray)
	if not obstacle.is_empty() and obstacle.position.distance_to(value.position) > 0.00001: return {"ok":true,"kind":"blocked"}
	# Door owner must attest the particular surface and blocking geometry at the
	# eventual IMP-042 joint. This provider remains explicitly controlled today.
	return {"ok":true,"kind":"contact","point":value.position,"door_revision":value.revision}
func _contact(intent: Dictionary, start: bool, p: Dictionary, ticket: Dictionary, touch: Dictionary = {}) -> Dictionary:
	if intent.purpose == "door-bash": return _door(intent,start,p,ticket)
	if _core.get_ref().sensing.protects(intent.actor,intent.target): return {"ok":true,"kind":"protected"}
	var vital: Dictionary = _core.get_ref().actors.vital_projection(_scope,intent.target)
	if not vital.ok or vital.zero_health: return {"ok":true,"kind":"miss"}
	return Contact.query(_core.get_ref(),_scope,intent.actor,intent.target,ticket,p,start,touch)
func _deliver(a: Dictionary) -> Dictionary:
	if a.pending.is_empty(): return {"ok":true}
	var value := _call("attack_resolve",a.pending)
	if not value.ok: return value
	var operation: String = a.pending.operation
	var fields := ["ok","operation","kind","controlled","completed","provenance"]
	if _real_settlement: fields.append_array(["contract","settlement"])
	if not E.keys(value,fields) or value.operation != operation or value.kind not in ["hit","miss","blocked","ineffective","zero","door-request","interrupted"] or typeof(value.controlled) != TYPE_BOOL or not E.ids(value.completed) or not value.provenance is String or value.provenance.is_empty(): return failure("invalid_resolution_receipt")
	if _real_settlement and (value.controlled or value.contract != "physical-settlement-v1" or value.settlement.get("schema") != "physical-settlement-v1" or value.settlement.get("operation") != operation): return failure("invalid_real_enemy_receipt")
	if _real_settlement:
		var released: Dictionary = _core.get_ref().physical.release_target(self,operation)
		if not released.ok: return released
		if value.settlement.stop_attack:
			a.cancelled = true
			a.cancellation = value.settlement.termination
	a.outcome = {"ok":true,"kind":value.kind} if _real_settlement else value.duplicate(true)
	a.pending.clear()
	a.phase = "cancelled" if a.cancelled else _after_marker(a)
	_retain(a)
	return {"ok":true}
func _has_marker(a: Dictionary) -> bool:
	return a.cursor < a.sequence.markers.size() if a.has("sequence") else not a.marker

func _due(a: Dictionary, extra_ns := 0) -> bool:
	if a.cancelled or not _has_marker(a): return false
	var due: int = int(a.sequence.markers[a.cursor])*a.frame_ns if a.has("sequence") else a.windup_ns
	return a.elapsed_ns+extra_ns >= due

func _after_marker(a: Dictionary) -> String:
	return "follow-through" if _has_marker(a) else "recovery"

## Elapsed time can cross several contacts. Advance the cursor before dispatch,
## drain an issued delivery before the next contact, and never replay a miss.
func _cross_markers(actor: String, s: Dictionary) -> Dictionary:
	var a: Dictionary = s.attack
	while _due(a):
		if a.marker:
			var core: RefCounted = _core.get_ref()
			if _real_settlement and (core.snapshot().status == "dead" or core.resource_consequences.active()):
				_cancel(s,"target_unavailable")
				break
			var flags := _restrictions(actor)
			if not flags.ok: return flags
			if flags.paralyzed or flags.disabled or flags.interrupt:
				_cancel(s,"actor_restricted")
				break
		var committed := _marker(actor,s)
		if not committed.ok: return committed
	return {"ok":true}

func _marker(actor: String, s: Dictionary) -> Dictionary:
	var a: Dictionary = s.attack
	var valid := _source_valid(actor,a.intent.source)
	if not valid.ok: return valid
	if not valid.valid: _cancel(s,"source_changed"); return {"ok":true}
	var contact := _contact(a.intent,false,a.profile,a.ticket)
	if not contact.ok: return contact
	a.marker = true
	var operation: String = a.id
	if a.has("sequence"):
		a.cursor += 1
		if a.cursor > 1: operation += "-m"+str(a.cursor)
	if contact.kind != "contact":
		a.outcome = contact.duplicate(true); a.phase = _after_marker(a)
		_retain(a)
		if a.intent.purpose == "actor-melee" and contact.kind in ["miss","blocked"]:
			melee_missed.emit(_scope,actor,operation,a.intent.source.get("profile","natural"))
		return {"ok":true}
	a.pending = {"session":_scope,"operation":operation,"intent":a.intent.duplicate(true),"contact":contact.duplicate(true),"layout_ticket":a.ticket.duplicate(true)}
	if _real_settlement:
		a.pending["attack"] = a.id
		# A long packet must give each sequence marker its own authored
		# timestamp at formula hooks, independent of the update frequency.
		var at_ns: int = int(a.sequence.markers[a.cursor-1])*a.frame_ns if a.has("sequence") else a.elapsed_ns
		a.pending["elapsed_ms"] = int(at_ns/1000000)
	a.phase = "settling"
	return _deliver(a)

func advance(packet: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if _real_settlement: core.physical.observe(packet)
	if _real_settlement and not _busy and packet == _packet and packet == core._calendar_current and core.calendar.ordinary_interval_settled(packet) and _result.get("pending",false) and core.physical.current(true):
		# Redeliver only obligations issued in this retained interval. No cadence,
		# new intent or elapsed time is admitted under a physical/prevention hold.
		for state: Dictionary in _states.values():
			if not state.attack.is_empty() and not state.attack.pending.is_empty():
				var recovered := _deliver(state.attack)
				if not recovered.ok: return recovered
		if core.snapshot().status == "dead":
			_result = {"ok":true,"kind":"terminal-obligations-settled"}
			return _result.duplicate(true)
		if core.resource_consequences.active():
			# This exact interval's issued work is consumed. The collapse owns
			# subsequent time; admitting more cadence here would cross its hold.
			_result = {"ok":true,"kind":"resource-obligations-settled"}
			return _result.duplicate(true)
	if _busy or not current(): return failure("attack_ineligible_or_stale")
	# Exact retained replay may cross a pause/focus eligibility generation. It
	# cannot cross another TIME packet, modify input, progress twice or reroll.
	var replay: bool = (packet == _packet and packet == core._calendar_current) or core.enemy_spells.settled_interval(packet)
	if not core.calendar.ordinary_interval_settled(packet) or (not replay and (not core.calendar_interval_current(packet) or core.sensing._last_packet != packet)): return failure("unsettled_attack_interval")
	if packet == _packet and _result.get("ok",false): return _result.duplicate(true)
	if packet != _packet:
		if _result.get("pending",false): return failure("pending_attack_interval")
		if int(packet.get("interval",-1)) <= int(_packet.get("interval",-1)) or not E.N.integer(packet.get("elapsed_ns"),1,1000000000): return failure("attack_interval_capacity_or_stale")
		_packet = packet.duplicate(true); _result = {"pending":true}
	if faults.get("after_packet_capture",false): return failure("controlled_attack_packet_failure")
	_busy = true
	_waiting_read = null
	var results := {}
	var roster: Array = core.sensing.relevance.residents(_scope,packet)
	for actor in _states.keys():
		if actor not in roster:
			var old: Dictionary = _states[actor]
			_cancel(old,"actor_retired")
			if not old.attack.is_empty() and not old.attack.pending.is_empty():
				var delivered := _deliver(old.attack)
				if not delivered.ok: _busy = false; return delivered
			_states.erase(actor)
			_character_reads.erase(actor)
	var scheduled: Array = core.sensing.relevance.scheduled(_scope,packet)
	for actor in _states:
		if actor in roster and actor not in scheduled:
			_prepare_step_read()
			var advanced := _advance_idle(actor,packet)
			if not advanced.ok: _busy = false; _waiting_read = null; return advanced
	for actor in scheduled:
		_prepare_step_read()
		var value := _advance_actor(actor)
		results[actor] = value
		if not value.ok: _busy = false; _waiting_read = null; return value
		# A lethal marker closes ordinary simulation immediately. Do not
		# request fresh decisions from a now-terminal session.
		if core.resource_consequences.active() or (_real_settlement and not core.gates.simulation() and core.snapshot().status == "dead"): break
	_busy = false
	_waiting_read = null
	_result = {"ok":true,"actors":results}
	return _result.duplicate(true)

## Sleeping is not retirement. Retain and advance current cooldown/phase without
## attack admission, discarded opportunity arrays or any missed-roll replay.
func _advance_idle(actor: String, packet: Dictionary) -> Dictionary:
	var s: Dictionary = _states[actor]
	if s.progressed == packet.interval: return {"ok":true}
	if not s.attack.is_empty() or not s.get("admission",{}).is_empty() or not s.draws.is_empty(): return failure("required_attack_work_not_scheduled")
	var restrictions := _step_restrictions(actor)
	if not restrictions.ok: return restrictions
	var id: String = _core.get_ref().sensing.relevance.attack_profile(actor)
	if not _profiles.has(id): return failure("idle_attack_profile_unavailable")
	if not restrictions.paralyzed and not restrictions.disabled:
		s.remaining_ns = maxi(0,int(s.remaining_ns)-int(packet.elapsed_ns))
		s.phase_ns = (int(s.phase_ns)+int(packet.elapsed_ns)) % int(_profiles[id].opportunity_ns)
	s.eligible_offsets = []; s.progressed = packet.interval; s.packet = packet.interval
	return {"ok":true}

## Later owners can finish this exact already-settled CORE packet after an
## earlier attack recovery crossed an eligibility generation. No new time/input.
func settled_interval(packet: Dictionary) -> bool:
	var core: RefCounted = _core.get_ref()
	return not _busy and not _scope.is_empty() and core.snapshot().session == _scope and core.snapshot().ready and packet == _packet and _result.get("ok",false) and packet == core._calendar_current and core.calendar.ordinary_interval_settled(packet)
## Reject only a fresh, ordinary player melee opportunity. The step read
## proves the stock participants and current WORLD/ITEM context. Preserve
## source errors even for distant actors. A weapon still needs preference
## and condition checks, while a sole natural source needs no selection.
func _outside_start_reach(actor: String, profile_value: Dictionary) -> bool:
	if not (_waiting_read is WaitingRead and _waiting_read.restrictions.is_valid() and _stock_step_provider()): return false
	var core: RefCounted = _core.get_ref()
	var provider: RefCounted = _provider.get_ref()
	if not core.physical.binding_matches(provider) or core.sensing.protects(actor,core.player_actor): return false
	var ticket: Dictionary = core.movement.player_melee_ticket(_scope,actor,provider)
	if ticket.is_empty() or not Contact.outside_player_reach(core,_scope,actor,ticket,profile_value): return false
	if not core.actors.vital_projection(_scope,core.player_actor).ok: return false
	var items: Dictionary = core.items.equipment.attack_sources(_scope,actor)
	if not items.ok or items.sources.is_empty(): return false
	var source: Dictionary = items.sources.front()
	if items.sources.size() != 1 or source.kind != "natural":
		var choice: Dictionary = provider.movement_attack_source({"session":_scope,"actor":actor,"target":core.player_actor,"sources":items.sources})
		if not choice.ok: return false
		source = choice.source
	var captured: Dictionary = core.physical.capture_source(_scope,actor,source)
	if not captured.ok: return false
	if source.kind == "natural": return true
	var valid: Dictionary = _source_valid(actor,captured.source)
	return valid.ok and valid.valid

func _advance_actor(actor: String) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	var p: Dictionary
	var stock: bool = get_script().resource_path == "res://scripts/combat/enemy_attacks.gd"
	if stock and _states.has(actor):
		var waiting := _advance_waiting(actor,_states[actor])
		if waiting.has("due_profile"): p = waiting.due_profile
		elif not waiting.is_empty(): return waiting
	if not (_waiting_read is WaitingRead and _waiting_read.restrictions.is_valid()): _waiting_read = null
	if p.is_empty():
		var p_result := _profile(actor) if stock else profile(actor)
		if not p_result.ok: return p_result
		p = p_result.value
	var s := _cadence_state(actor,p,_packet.elapsed_ns)
	if s.packet == _packet.interval: return {"ok":true,"kind":"retained"}
	var character: RefCounted = core.actors.runtime_read(_scope,actor) if core.actors.has_method("runtime_read") else null
	var facts: Dictionary = character.attack_capabilities() if character != null else core.actors.attack_capabilities(_scope,actor)
	if not facts.ok: return facts
	var restrictions := _step_restrictions(actor)
	if not restrictions.ok: return restrictions
	if not facts.living or restrictions.paralyzed or restrictions.disabled or restrictions.interrupt:
		_cancel(s,"actor_restricted")
		s.erase("admission"); s.draws.clear()
	if not s.attack.is_empty() and s.attack.phase not in ["finished","cancelled"]:
		var source := _source_valid(actor,s.attack.intent.source)
		if not source.ok: return source
		if not source.valid: _cancel(s,"source_changed")
	var frozen: bool = restrictions.paralyzed or restrictions.disabled
	if not s.attack.is_empty() and s.attack.phase in ["finished","cancelled"] and s.attack.pending.is_empty():
		_outcomes.erase(s.attack.id); s.attack = {}
	var had_attack: bool = not s.attack.is_empty() and s.attack.phase not in ["finished","cancelled"]
	if s.progressed != _packet.interval:
		s.eligible_offsets = []
		if not frozen:
			var previous_remaining: int = s.remaining_ns
			var first: int = int(p.opportunity_ns)-int(s.phase_ns)
			if first < previous_remaining:
				first += ceili(float(previous_remaining-first)/float(p.opportunity_ns))*int(p.opportunity_ns)
			s.remaining_ns = maxi(0,int(s.remaining_ns)-int(_packet.elapsed_ns))
			# At most sixteen chronological eligible opportunities, no queued debt.
			# Stock 16 Hz fits every supported <=1-second packet. Faster authored
			# ticks explicitly coalesce surplus unsuccessful opportunities.
			for index in 16:
				var offset: int = first+index*int(p.opportunity_ns)
				if offset > int(_packet.elapsed_ns): break
				s.eligible_offsets.append(offset)
			s.phase_ns = (int(s.phase_ns)+int(_packet.elapsed_ns)) % int(p.opportunity_ns)
			if had_attack: s.attack.elapsed_ns += int(_packet.elapsed_ns)
		s.progressed = _packet.interval
	if had_attack:
		var a: Dictionary = s.attack
		if not a.pending.is_empty() or _due(a): _waiting_read = null
		if not a.pending.is_empty():
			var recovered := _deliver(a)
			if not recovered.ok: return recovered
		if _due(a):
			var committed := _cross_markers(actor,s)
			if not committed.ok: return committed
		if a.pending.is_empty() and a.elapsed_ns >= a.windup_ns+a.recovery_ns and not a.cancelled: a.phase = "finished"
		_retain(a)
		if a.phase in ["finished","cancelled"] and a.pending.is_empty(): s.attack = {}
		s.packet = _packet.interval
		return {"ok":true,"kind":a.phase}
	if frozen or not facts.living or restrictions.knockback or restrictions.block_start or restrictions.interrupt or s.remaining_ns > 0 or s.eligible_offsets.is_empty() or core.sensing._last_packet != _packet or core.casting.casting(actor) or core.enemy_spells.blocks_melee(actor,_packet):
		s.packet = _packet.interval; return {"ok":true,"kind":"waiting"}
	var admission: Dictionary = s.get("admission",{})
	if admission.is_empty() and s.draws.is_empty() and _outside_start_reach(actor,p):
		s.packet = _packet.interval
		return {"ok":true,"kind":"miss"}
	_waiting_read = null
	var proposed: Dictionary = core.movement.attack_intent(actor) if admission.is_empty() else {"ok":true,"available":true,"intent":admission.intent.duplicate(true)}
	if not proposed.ok: return proposed
	if not proposed.get("available",false): s.packet = _packet.interval; return {"ok":true,"kind":"no_intent"}
	var intent: Dictionary = proposed.intent
	if not E.keys(intent,["actor","source","target","purpose","door_revision"]) or intent.actor != actor or not intent.source is Dictionary or not E.IDs.valid_id(intent.target) or intent.target == actor or intent.purpose not in ["actor-melee","door-bash"] or not E.N.integer(intent.door_revision,0,1000000000): return failure("invalid_attack_intent")
	var info: Dictionary = core.enemies.movement_actor(_scope,actor,true)
	if not info.ok: return failure("obsolete_attack_actor")
	if not admission.is_empty():
		if info.layout_ticket != admission.ticket: s.erase("admission"); s.draws.clear(); s.packet = _packet.interval; return {"ok":true,"kind":"admission_obsolete"}
		p = admission.profile.duplicate(true)
	var source := _source_valid(actor,intent.source)
	if not source.ok: return source
	if not source.valid: s.erase("admission"); s.draws.clear(); s.packet = _packet.interval; return {"ok":true,"kind":"source_rejected"}
	var contact := _contact(intent,true,p,info.layout_ticket)
	if not contact.ok: return contact
	if contact.kind != "contact": s.erase("admission"); s.draws.clear(); s.packet = _packet.interval; return {"ok":true,"kind":contact.kind}
	var context: Dictionary = core.actors.enemy_cadence_context(_scope) if admission.is_empty() else admission.context.duplicate(true)
	if not context.ok: return context
	if _outcomes.size() >= MAX_ATTACKS: return failure("attack_retention_capacity")
	# Final admission checks precede gate, then interval. Retain both on retry.
	var pacing: Dictionary = facts if admission.is_empty() else admission.facts
	var speed := maxi(int(p.speed_floor),int(pacing.speed))
	s.admission = {"intent":intent.duplicate(true),"profile":p.duplicate(true),"facts":pacing.duplicate(true),"context":context.duplicate(true),"ticket":info.layout_ticket.duplicate(true)}
	var admitted_offset := -1
	for offset: int in s.eligible_offsets:
		var gate := _draw(s,"gate-"+str(offset),speed)
		if not gate.ok: return gate
		if Policy.opportunity_passes(p,speed,int(gate.value)): admitted_offset = offset; break
	if admitted_offset < 0: s.erase("admission"); s.draws.clear(); s.packet = _packet.interval; return {"ok":true,"kind":"opportunity_failed"}
	var interval := _draw(s,"interval",int(p.interval_max)-int(p.interval_min)+1)
	if not interval.ok: return interval
	var sequence := {}
	if intent.purpose == "actor-melee" and p.has("sequences"):
		var draw := 0
		if p.sequences.size() > 1:
			var total := 0
			for option: Dictionary in p.sequences: total += int(option.weight)
			var selected := _draw(s,"sequence",total)
			if not selected.ok: return selected
			draw = selected.value
		sequence = Policy.choose(p.sequences,draw)
	_serial += 1
	var timing := Policy.timing(p,int(pacing.permanent_speed),speed,sequence)
	var after_start: int = int(_packet.elapsed_ns)-admitted_offset
	s.remaining_ns = _remaining_after_start(p,context,interval.value,after_start)
	s.attack = {"id":"enemy-melee-"+str(_serial),"intent":intent.duplicate(true),"ticket":info.layout_ticket.duplicate(true),"profile":p.duplicate(true),"windup_ns":timing.windup_ns,"recovery_ns":timing.recovery_ns,"elapsed_ns":after_start,"phase":"windup","marker":false,"pending":{},"outcome":{},"cancelled":false,"draws":s.draws.duplicate(true),"cadence":context.duplicate(true),"speed":speed,"start_offset_ns":admitted_offset}
	if not sequence.is_empty():
		s.attack.merge({"sequence":sequence,"frame_ns":timing.frame_ns,"cursor":0})
	_retain(s.attack)
	s.draws.clear(); s.erase("admission")
	if _due(s.attack):
		var committed := _cross_markers(actor,s)
		if not committed.ok: return committed
		if s.attack.cancelled:
			s.attack = {}
		elif after_start >= s.attack.windup_ns+s.attack.recovery_ns:
			s.attack.phase = "finished"; _retain(s.attack); s.attack = {}
	s.packet = _packet.interval
	return {"ok":true,"kind":"admitted","attack":"enemy-melee-"+str(_serial)}

## Identical clock transition when there is no eligible attack opportunity and
## no unfinished work. No intent/source/contact query or RNG was due here.
func _advance_waiting(actor: String, s: Dictionary) -> Dictionary:
	if s.packet == _packet.interval or s.progressed == _packet.interval or not s.attack.is_empty() or not s.get("admission",{}).is_empty() or not s.draws.is_empty(): return {}
	var c: RefCounted = _core.get_ref()
	if not c.enemies.has_method("runtime_actor"): return {}
	var binding: RefCounted = c.enemies.runtime_actor(_scope,actor)
	if binding == null or binding.content != _content or not _profiles.has(binding.movement.attack): return {}
	var opportunity: int = _profiles[binding.movement.attack].opportunity_ns
	var first: int = opportunity-int(s.phase_ns)
	if first < int(s.remaining_ns): first += ceili(float(int(s.remaining_ns)-first)/float(opportunity))*opportunity
	if first <= int(_packet.elapsed_ns):
		# The stock port already checked live residency and content to read
		# this exact opportunity period. No callback or clock write intervenes.
		if _waiting_read is WaitingRead and _waiting_read.restrictions.is_valid() and _stock_step_provider():
			return {"due_profile":_profiles[binding.movement.attack]}
		return {}
	if _waiting_read == null:
		var provider: RefCounted = _provider.get_ref()
		if not provider.has_method("attack_waiting_read"): return {}
		_waiting_read = provider.attack_waiting_read(_scope)
		if _waiting_read == null or not current() or not binding.current(): _waiting_read = null; return {}
	var character: RefCounted = _character_reads.get(actor)
	if character == null:
		if not c.actors.has_method("runtime_read"): return {}
		character = c.actors.runtime_read(_scope,actor)
		if character == null: return {}
		_character_reads[actor] = character
	var frozen: int = _waiting_read.frozen(actor,character)
	if frozen < 0: _character_reads.erase(actor); _waiting_read = null; return {}
	if frozen == 0:
		s.remaining_ns = maxi(0,int(s.remaining_ns)-int(_packet.elapsed_ns))
		s.phase_ns = (int(s.phase_ns)+int(_packet.elapsed_ns)) % opportunity
	s.eligible_offsets = []; s.progressed = _packet.interval; s.packet = _packet.interval
	return {"ok":true,"kind":"waiting"}

## Controlled restore seam only. Native SAVE binding is deliberately absent.
func cancel_unreleased_for_restore(scope: String) -> Dictionary:
	if scope != _scope: return failure("stale_attack_scope")
	for s: Dictionary in _states.values():
		_cancel(s,"load_cancelled")
		s.phase_ns = 0; s.prior_phase = 0; s.draws.clear()
	return {"ok":true,"native_save":false}
func retire_scope(scope: String) -> void:
	if scope != _scope: return
	_waiting_read = null; _character_reads.clear()
	for actor in _states:
		var a: Dictionary = _states[actor].attack
		if not a.is_empty() and not a.pending.is_empty(): retired_obligations[a.id] = a.duplicate(true)
	_states.clear(); _profiles.clear(); _packet.clear(); _result.clear(); _outcomes.clear(); _scope = ""; _provider = null
	faults.clear()

## actor_unavailable cancels a resident's wind-up or recovery. A marker
## already handed to another owner must settle before that actor can go.
func departure_ready(scope: String) -> bool:
	if _busy or scope != _scope: return false
	for s: Dictionary in _states.values():
		if s.has("admission") or not s.draws.is_empty() or not s.attack.get("pending",{}).is_empty(): return false
	return true

func native_capture() -> Dictionary:
	if _busy: return failure("unsettled_native_enemy_attack")
	var states := {}
	for actor in _states:
		var s: Dictionary = _states[actor]
		# An issued settlement or partial admission is recovered by ordinary COMBAT,
		# never completed, cancelled or rerolled by capture. Completed attacks have
		# already been released; only current cooldown/cadence crosses SAVE.
		if s.has("admission") or not s.draws.is_empty() or (not s.attack.is_empty() and (not s.attack.pending.is_empty() or s.attack.phase not in ["finished","cancelled"])): return failure("unfinished_native_enemy_attack")
		states[actor] = {"remaining_ns":s.remaining_ns,"phase_ns":s.phase_ns,"attack":s.attack.duplicate(true)}
	var schema := "enemy-attacks-native-idle-v1" if states.is_empty() and _outcomes.is_empty() else "enemy-attacks-native-settled-v1"
	var payload := preload("res://scripts/save/native_vectors.gd").portable({"schema":schema,"states":states,"outcomes":_outcomes,"profiles":_profiles,"serial":_serial},_scope,_core.get_ref().actors.definitions.content_ticket())
	var checked := native_validate(payload)
	return {"ok":true,"payload":payload} if checked.ok else checked

func native_revision() -> int:
	return hash([_scope,_busy,_states,_outcomes,_serial])

func native_validate(payload: Dictionary) -> Dictionary:
	var records = preload("res://scripts/save/native_records.gd")
	var schema: String = payload.get("schema","")
	if schema not in ["enemy-attacks-native-idle-v1","enemy-attacks-native-settled-v1"] or not records.shape(payload,schema,["states","outcomes","profiles"],["serial"]): return failure("invalid_native_enemy_attack")
	if schema == "enemy-attacks-native-idle-v1" and (not payload.states.is_empty() or not payload.outcomes.is_empty()): return failure("required_native_active_enemy_attack_provider")
	if not records.definitions(_core.get_ref().actors.definitions,Data.DOMAIN,"profiles",payload.profiles): return failure("incompatible_native_enemy_attack_policy")
	if schema == "enemy-attacks-native-settled-v1": return preload("res://scripts/combat/enemy_attack_native.gd").validate(payload)
	return {"ok":true}

func native_hydrate(owner: Object, packet: Dictionary, payload: Dictionary, layouts: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if owner != core.physical.persistence or not core.reconstruction.participant_current(owner,packet) or packet.phase != "hydrate": return failure("unauthorized_native_enemy_attack_hydration")
	var checked := native_validate(payload)
	if not checked.ok: return checked
	_scope = packet.ticket.scope; _content = packet.content; _provider = weakref(core.provider)
	_serial = int(payload.serial); _profiles = payload.profiles.duplicate(true); _real_settlement = true
	var state: Dictionary = preload("res://scripts/save/native_vectors.gd").runtime(payload,packet.ticket.scope,packet.content,layouts)
	_outcomes = state.outcomes
	_states.clear(); _packet.clear(); _result.clear()
	for actor in state.states:
		var s: Dictionary = state.states[actor]
		# TIME packet numbers are runtime capabilities, not durable attack IDs.
		# Keep eligible opportunity phase and interval; no old packet is replayed.
		_states[actor] = s.merged({"packet":-1,"progressed":-1,"draws":{}},true)
	return {"ok":true}

func actor_unavailable(owner: RefCounted, scope: String, actor: String) -> void:
	if owner != _core.get_ref().enemies or scope != _scope or not _states.has(actor): return
	_character_reads.erase(actor)
	_cancel(_states[actor],"actor_retired")
	if _states[actor].attack.is_empty() or _states[actor].attack.pending.is_empty(): _states.erase(actor)
