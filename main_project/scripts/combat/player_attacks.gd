extends RefCounted
## Session player admission/timeline. ITEM/CHAR remain authoritative for sources
## and vitals; a timing acknowledgement never represents damage/cost settlement.
const Data = preload("res://scripts/data/player_attacks.gd")
const Timing = preload("res://scripts/rule/player_timing.gd")
const BowRecovery = preload("res://scripts/combat/captured_bow_recovery.gd")
const E = preload("res://scripts/data/enemy_archetypes.gd")
const MAX_ATTACKS := 65536
var _core: WeakRef
var _provider: WeakRef
var _scope := ""
var _actor := ""
var _profile_id := "stock"
var _profile := {}
var _profile_origin := {}
var _operation := {}
var _serial := 0
var _drawn := false
var _hand := "right"
var _delay := {"left":0,"right":0} # eligible nanoseconds
var _active := {}
var _receipts := {}
var _transitions := {}
var _packet := {}
var _packet_done := false
var _progressed := false
var _busy := false
var _calling := false
var retired_obligations := {}
var left_hand_bows := false # Application preference; never restored from character SAVE.
var _bow := BowRecovery.new()
var _controlled_bow := false
var _bow_restores := {}
signal input_reset
signal changed

func _init(core: RefCounted) -> void: _core = weakref(core)
func failure(kind: String) -> Dictionary: return {"ok":false,"kind":kind}
func service_binding() -> Dictionary:
	return {"role":"player-attacks","owner":"COMBAT","provider":self,"lifetime":"session","ready":true,"required":true,"random_purposes":["combat"],"formula_hooks":Timing.HOOKS.duplicate()}
func bind(scope: String, services: Array) -> Dictionary:
	var selected := services.filter(func(s: Dictionary): return s.get("player_combat",false))
	if selected.size() > 1: return failure("ambiguous_player_combat")
	_scope = scope; _provider = null; _actor = ""
	if selected.is_empty(): return {"ok":true,"available":false}
	var s: Dictionary = selected[0]
	if s.get("owner") != "COMBAT" or s.get("lifetime") != "session" or not s.get("ready",false) or not is_instance_valid(s.get("provider")) or not E.IDs.valid_id(s.get("actor")) or not E.IDs.valid_id(s.get("profile","stock")): return failure("invalid_player_combat")
	var players := services.filter(func(entry: Dictionary): return entry.has("player_actor"))
	if players.size() != 1 or players[0].get("provider") != _core.get_ref().actors or players[0].player_actor != s.actor: return failure("player_actor_binding_mismatch")
	for method in ["player_attack_restrictions","player_abort_ready_spell","player_attack_marker"]:
		if not s.provider.has_method(method): return failure("missing_player_combat_method")
	var definitions: RefCounted = _core.get_ref().actors.definitions
	if definitions == null: return failure("player_definitions_unavailable")
	var selected_profile: Dictionary = definitions.query(Data.DOMAIN,"profiles",s.get("profile","stock"))
	if not selected_profile.ok: return failure("selected_player_profile_unavailable")
	_profile = selected_profile.record.value.duplicate(true)
	_profile_origin = {"content":definitions.content_ticket(),"fields":selected_profile.record.get("fields",{}).duplicate(true),"contributors":selected_profile.record.get("contributors",[]).duplicate(true)}
	_provider = weakref(s.provider); _actor = s.actor; _profile_id = s.get("profile","stock")
	_controlled_bow = s.get("controlled_player_bow_lifecycle",false) == true
	return {"ok":true,"available":true}
func available() -> bool: return _provider != null and is_instance_valid(_provider.get_ref())
func participates(scope: String, actor: String) -> bool: return available() and scope == _scope and actor == _actor
func current() -> bool:
	var core: RefCounted = _core.get_ref()
	return available() and core.snapshot().session == _scope and core.snapshot().ready and core.player_actor == _actor and not core.busy()
func _call(method: String, request: Dictionary) -> Dictionary:
	if not current(): return failure("player_combat_unavailable")
	if _calling: return failure("player_provider_reentry")
	var monitor := preload("res://scripts/rule/formula_error_monitor.gd").new()
	_calling = true
	OS.add_logger(monitor)
	var value: Variant = _provider.get_ref().call(method,request.duplicate(true))
	OS.remove_logger(monitor)
	_calling = false
	if not current() or not monitor.errors.is_empty() or not value is Dictionary or value.get("ok") != true: return failure("player_provider_failure")
	return value
func profile() -> Dictionary:
	if not current(): return failure("player_combat_unavailable")
	if _profile.is_empty():
		var read: Dictionary = _core.get_ref().actors.definitions.query(Data.DOMAIN,"profiles",_profile_id)
		if not read.ok: return read
		_profile = read.record.value.duplicate(true)
	return {"ok":true,"value":_profile.duplicate(true)}
func _restrictions() -> Dictionary:
	var read := _call("player_attack_restrictions",{"session":_scope,"actor":_actor})
	if not read.ok: return read
	if not E.keys(read,["ok","paralyzed","climbing","casting","ready_spell","disabled","provenance"]) or not read.provenance is String or read.provenance.is_empty(): return failure("invalid_player_restrictions")
	for key in ["paralyzed","climbing","casting","ready_spell","disabled"]:
		if typeof(read[key]) != TYPE_BOOL: return failure("invalid_player_restrictions")
	return read
func source() -> Dictionary:
	if not current(): return failure("player_combat_unavailable")
	return _core.get_ref().items.equipment.player_hand_source(_scope,_actor,_hand)
func _unfinished() -> bool: return not _active.is_empty() and _active.phase not in ["finished","cancelled"]
func _cooling() -> bool:
	var state: Dictionary = _bow.projection()
	return state.get("recovering",false) and state.get("remaining_ns",0) > 0
func readiness() -> Dictionary:
	var r := _restrictions()
	if not r.ok: return r
	var facts: Dictionary = _core.get_ref().actors.ground_capabilities(_scope,_actor)
	if not facts.ok: return facts
	var src := source()
	if not src.ok: return src
	if r.paralyzed or r.climbing or not facts.voluntary_allowed:
		cancel("actor_restricted"); input_reset.emit()
	if _unfinished() and not same_source(_active.source,src.source): cancel("source_changed"); input_reset.emit()
	var visible: bool = _drawn and not r.paralyzed and not r.climbing and not r.casting and not r.ready_spell and not r.disabled and _delay[_hand] == 0
	return {"ok":true,"drawn":_drawn,"hand":_hand,"source":src.source,"visible":visible,"available":visible and facts.voluntary_allowed and not _unfinished() and not _cooling(),"restrictions":r,"facts":facts,"preparation_ns":_delay.duplicate(),"bow_recovery":_bow.projection()}
static func same_source(captured: Dictionary, actual: Dictionary) -> bool:
	# Ordinary positive-condition wear does not remove/replace the source. Preserve
	# admission's captured condition/revision; break/removal still invalidates it.
	for key in ["kind","id","actor","hand","role","profile","material"]:
		if captured.get(key) != actual.get(key): return false
	return actual.get("condition",1) > 0
func request_ready() -> Dictionary:
	var r := _restrictions()
	if not r.ok: return r
	if not _core.get_ref().gates.gameplay_input() or _unfinished() or _cooling() or r.paralyzed or r.climbing or r.casting or r.disabled: return failure("ready_rejected")
	if r.ready_spell:
		var aborted := _call("player_abort_ready_spell",{"session":_scope,"actor":_actor})
		if not aborted.ok: return aborted
		_drawn = true
	else: _drawn = not _drawn
	input_reset.emit(); changed.emit()
	return {"ok":true,"drawn":_drawn}
func request_hand() -> Dictionary:
	var r := _restrictions()
	if not r.ok: return r
	if not _core.get_ref().gates.gameplay_input() or _unfinished() or _cooling() or r.paralyzed or r.climbing or r.casting or r.ready_spell or r.disabled: return failure("hand_rejected")
	var p := profile()
	if not p.ok: return p
	var destination := "left" if _hand == "right" else "right"
	var delay := int(ceil(float(p.value.switch_ticks)*1000000000.0/980.0))
	if int(_delay[destination])+delay > 1000000000000000: return failure("preparation_capacity")
	_hand = destination
	_delay[_hand] += delay # Stock zero; explicit mod cost cannot bypass remaining recovery.
	input_reset.emit(); changed.emit()
	return {"ok":true,"hand":_hand}
func formula_operation_current(operation: Dictionary) -> bool: return current() and not _operation.is_empty() and operation == _operation
func admit(direction := "") -> Dictionary:
	if _busy: return failure("player_combat_busy")
	var ready := readiness()
	if not ready.ok: return ready
	if not ready.available or not _core.get_ref().gates.gameplay_input(): return failure("attack_rejected")
	if ready.source.get("role") == "bow": return failure("bow_not_delivered")
	var p := profile()
	if not p.ok: return p
	if not direction.is_empty() and direction not in p.value.directions: return failure("unsupported_direction")
	if not p.value.practice_policy.source_skills.has(ready.source.profile): return failure("missing_practice_source")
	if _receipts.size() >= MAX_ATTACKS: return failure("player_attack_capacity")
	var facts: Dictionary = _core.get_ref().actors.attack_capabilities(_scope,_actor)
	if not facts.ok: return facts
	_busy = true
	# Timing is validated before direction RNG. Its pure contract receives the
	# explicit request direction (empty = automatic); it cannot select direction.
	_operation = {"session":_scope,"attack":"player-melee-"+str(_serial+1)}
	var input := {"speed":facts.speed,"profile":p.value,"source":ready.source,"hand":_hand,"direction":direction}
	var frame: Dictionary = _core.get_ref().formulas.invoke(Timing.HOOKS[0],input,_core.get_ref(),self,_scope,_operation)
	var bow: Dictionary = _core.get_ref().formulas.invoke(Timing.HOOKS[1],input,_core.get_ref(),self,_scope,_operation) if frame.ok else frame
	_operation.clear()
	if not frame.ok or not bow.ok: _busy = false; return frame if not frame.ok else bow
	var draw := {}
	if direction.is_empty():
		var lease: Dictionary = _core.get_ref().randomness.source(_scope,self,"combat")
		if not lease.ok: _busy = false; return lease
		draw = lease.source.bounded(p.value.directions.size())
		if not draw.ok: _busy = false; return draw
		direction = p.value.directions[draw.value]
	_serial += 1
	var frame_ns := maxi(1,int(ceil(float(frame.value)*1000000000.0)))
	_active = {"id":"player-melee-"+str(_serial),"session":_scope,"actor":_actor,"source":ready.source.duplicate(true),"hand":_hand,"direction":direction,"speed":facts.speed,"actor_revision":facts.revision,"profile":p.value.duplicate(true),"profile_id":_profile_id,"profile_origin":_profile_origin.duplicate(true),"providers":{"frame":frame.provider,"bow":bow.provider},"frame_ns":frame_ns,"marker_ns":frame_ns*int(p.value.marker),"duration_ns":frame_ns*int(p.value.frames),"bow_cooldown_ns":int(ceil(float(bow.value)*1000000000.0)),"elapsed_ns":0,"phase":"windup","marker":false,"cancelled":false,"pending":{},"outcome":{},"draw":draw.duplicate(true),"obligations":{"fatigue":p.value.fatigue,"practice":p.value.practice,"settled":false}}
	_active.obligations.merge({"practice_skill":p.value.practice_policy.source_skills[ready.source.profile],"critical_skill":p.value.practice_policy.critical_skill,"target_policy":p.value.practice_policy.target_policy,"fatigue_unit":p.value.practice_policy.fatigue_unit,"practice_unit":p.value.practice_policy.practice_unit,"exhaustion_order":p.value.practice_policy.exhaustion_order,"fatigue_once_per_attack":true,"practice_per_distinct_target":true})
	_retain(); _busy = false; changed.emit()
	return {"ok":true,"kind":"admitted","attack":_active.id,"direction":direction}
func _retain() -> void:
	if not _active.is_empty():
		_active["elapsed_ms"] = Timing.elapsed_milliseconds(int(_active.elapsed_ns)).value
		_receipts[_active.id] = _active.duplicate(true)
func result(scope: String, id: String) -> Dictionary:
	return {"ok":true,"receipt":_receipts[id].duplicate(true)} if scope == _scope and _receipts.has(id) else failure("obsolete_player_attack")
func projection() -> Dictionary:
	return {"session":_scope,"actor":_actor,"drawn":_drawn,"hand":_hand,"preparation_ns":_delay.duplicate(),"attack":_active.duplicate(true),"bow_recovery":_bow.projection()}
func cancel(reason: String) -> void:
	if not _unfinished(): return
	_active.cancelled = true; _active["cancellation"] = reason
	_active.phase = "cancelled" if _active.pending.is_empty() else "settlement"
	_retain(); input_reset.emit(); changed.emit()
func _deliver() -> Dictionary:
	if _active.pending.is_empty(): return {"ok":true}
	var ack := _call("player_attack_marker",_active.pending)
	if not ack.ok: return ack
	if not E.keys(ack,["ok","operation","kind","controlled","provenance"]) or ack.operation != _active.id or ack.kind != "timing-only" or ack.controlled != true or not ack.provenance is String or ack.provenance.is_empty(): return failure("invalid_player_marker_receipt")
	_active.outcome = ack.duplicate(true); _active.pending.clear()
	_active.phase = "cancelled" if _active.cancelled else "recovery"
	_retain()
	return {"ok":true}
func advance(packet: Dictionary) -> Dictionary:
	if _busy: return failure("player_combat_busy")
	_busy = true
	var value := _advance(packet)
	_busy = false
	return value
func _advance(packet: Dictionary) -> Dictionary:
	if not current(): return failure("player_combat_unavailable")
	var core: RefCounted = _core.get_ref()
	if not core.calendar.ordinary_interval_settled(packet) or packet != core._calendar_current or (packet != _packet and not core.calendar_interval_current(packet) and not core.combat.settled_interval(packet)): return failure("unsettled_player_interval")
	if packet == _packet and _packet_done: return {"ok":true,"kind":"retained"}
	if packet != _packet:
		if not _packet.is_empty() and not _packet_done: return failure("pending_player_interval")
		if not E.N.integer(packet.get("elapsed_ns"),1,1000000000) or int(packet.get("interval",-1)) <= int(_packet.get("interval",-1)): return failure("stale_player_interval")
		_packet = packet.duplicate(true); _progressed = false; _packet_done = false
	var ready := readiness()
	if not ready.ok: return ready
	if not _progressed:
		for hand in _delay: _delay[hand] = maxi(0,int(_delay[hand])-int(packet.elapsed_ns))
		if not _bow.projection().is_empty():
			var recovery: Dictionary = _bow.advance(_scope,int(packet.interval),packet.elapsed_ns)
			if not recovery.ok: return recovery
		if _unfinished(): _active.elapsed_ns += int(packet.elapsed_ns)
		_progressed = true
	if _unfinished():
		if not _active.pending.is_empty():
			var delivered := _deliver()
			if not delivered.ok: return delivered
		if not _active.cancelled and not _active.marker and _active.elapsed_ns >= _active.marker_ns:
			_active.marker = true; _active.phase = "settlement"
			_active.pending = {"session":_scope,"operation":_active.id,"actor":_actor,"source":_active.source.duplicate(true),"direction":_active.direction,"timing_only":true,"obligations":_active.obligations.duplicate(true)}
			_retain()
			var delivered := _deliver()
			if not delivered.ok: return delivered
		if not _active.cancelled and _active.elapsed_ns >= _active.duration_ns: _active.phase = "finished"
	_retain(); _packet_done = true; changed.emit()
	return {"ok":true,"kind":_active.get("phase","idle")}

## ITEM supplies checked source records/hand occupancy; COMBAT never reads its
## custody dictionaries. Preparation retains nanoseconds alongside v1 integer ms.
func equipment_prepare(t: Dictionary) -> Dictionary:
	if not participates(t.get("session",""),t.get("actor","")) or t.get("contract") != "equipment-transition-v1" or t.get("phase") != "prepare": return failure("invalid_player_transition")
	if _transitions.size() >= MAX_ATTACKS: return failure("transition_capacity")
	var p := profile()
	if not p.ok: return p
	var plan: Dictionary = _core.get_ref().items.equipment.player_transition_sources(t)
	if not plan.ok: return plan
	var ns := {"left":0,"right":0}
	var timing := {"left":{"outgoing_ms":0,"incoming_ms":0},"right":{"outgoing_ms":0,"incoming_ms":0}}
	for hand in ns:
		for stage in ["outgoing","incoming"]:
			for profile_id in plan[hand][stage]:
				if not p.value.preparation_ticks.has(profile_id): return failure("missing_preparation_profile")
				var ticks: int = p.value.preparation_ticks[profile_id]
				var duration := int(ceil(float(ticks)*1000000000.0/980.0))
				if int(_delay[hand])+int(ns[hand])+duration > 1000000000000000: return failure("preparation_capacity")
				ns[hand] += duration
				timing[hand][stage+"_ms"] += int(ceil(float(ticks)*1000.0/980.0))
	return {"ok":true,"contract":"equipment-transition-v1","timing":timing,"eligible_ns":ns}
func equipment_complete(t: Dictionary) -> Dictionary:
	if not participates(t.get("session",""),t.get("actor","")) or t.get("contract") != "equipment-transition-v1" or t.get("phase") != "complete": return failure("invalid_player_transition")
	var key: String = t.operation
	if _transitions.has(key): return {"ok":true,"kind":"retained"} if _transitions[key] == t else failure("transition_identity_conflict")
	if _transitions.size() >= MAX_ATTACKS: return failure("transition_capacity")
	var source_change := {"ok":true,"changed":false}
	if _unfinished():
		source_change = _core.get_ref().items.equipment.player_transition_source_changed(t,_active.source)
		if not source_change.ok: return source_change
	if t.action not in ["break","reconcile"]:
		var prep: Variant = t.get("player_preparation")
		if not prep is Dictionary or not prep.get("eligible_ns") is Dictionary: return failure("missing_player_preparation")
		for hand in _delay:
			if not E.N.integer(prep.eligible_ns.get(hand),0,1000000000000000-int(_delay[hand])): return failure("preparation_capacity")
		for hand in _delay: _delay[hand] += int(prep.eligible_ns[hand])
		if t.get("initial_hand_selection") in ["left","right"]: _hand = t.initial_hand_selection
	_transitions[key] = t.duplicate(true)
	if t.action == "reconcile" and t.get("source_changes",{}).is_empty(): return {"ok":true}
	if source_change.changed: cancel("equipment_changed")
	input_reset.emit(); changed.emit()
	return {"ok":true}
func cancel_unreleased_for_restore(scope: String) -> Dictionary:
	if scope != _scope: return failure("stale_player_scope")
	cancel("load_cancelled"); input_reset.emit()
	var bow_state: Dictionary = _bow.projection()
	if not bow_state.is_empty(): _bow.finish_or_cancel(scope,bow_state.attack)
	return {"ok":true,"native_save":false}

## Explicit controlled lifecycle seam. It cannot admit a bow attack, release,
## ammo or settlement. Real SAVE/IMP-041 must replace this binding with their
## qualified capture/restore entry; no fixture callable is a script-mod runtime.
func controlled_bow_restore(provider: Object, operation: String, state: Dictionary) -> Dictionary:
	if not current() or not _controlled_bow or provider != _provider.get_ref() or not E.IDs.valid_id(operation) or state.get("session") != _scope: return failure("unauthorized_bow_lifecycle")
	if _bow_restores.has(operation): return {"ok":true,"native_save":false} if _bow_restores[operation] == state else failure("bow_restore_conflict")
	if _bow_restores.size() >= MAX_ATTACKS: return failure("bow_restore_capacity")
	var value: Dictionary = _bow.restore(state)
	if value.ok: _bow_restores[operation] = state.duplicate(true); input_reset.emit()
	return value
func retire_scope(scope: String) -> void:
	if scope != _scope: return
	if not _active.get("pending",{}).is_empty(): retired_obligations[_active.id] = _active.pending.duplicate(true)
	input_reset.emit()
	_scope = ""; _actor = ""; _provider = null; _profile.clear(); _profile_origin.clear(); _operation.clear(); _active.clear(); _receipts.clear(); _transitions.clear(); _packet.clear()
	_drawn = false; _hand = "right"; _delay = {"left":0,"right":0}; _serial = 0; _busy = false; _packet_done = false
	_bow = BowRecovery.new(); _bow_restores.clear(); _controlled_bow = false
