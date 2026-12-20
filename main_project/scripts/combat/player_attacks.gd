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
var _displaced := {} # Current per-item recovery displaced by bow load policy.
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
var bow_mode := "press"
var _bow := BowRecovery.new()
var _controlled_bow := false
var _controlled_restore := {} # One controlled setup only while its recovery remains useful.
var _contacts := preload("res://scripts/combat/player_contacts.gd").new()
var _contact_enabled := false
var _real_settlement := false
var _continuation_packet := {}
var _continuation_done := false
signal input_reset
signal changed
## Live successful draw transition only. Not emitted by restore, passive
## visibility changes, equipment reconciliation, hand switching or sheathing.
signal weapon_readied(event: Dictionary)
## Live countdown completion only, including a hand emptied by unequipping.
signal hand_equipped(session: String, hand: String)

func _init(core: RefCounted) -> void: _core = weakref(core)
func failure(kind: String) -> Dictionary: return {"ok":false,"kind":kind}
func service_binding() -> Dictionary:
	return {"role":"player-attacks","owner":"COMBAT","provider":self,"lifetime":"session","ready":true,"required":true,"random_purposes":["combat"],"formula_hooks":Timing.HOOKS.duplicate()}
func bind(scope: String, services: Array) -> Dictionary:
	var selected := services.filter(func(s: Dictionary): return s.get("player_combat",false))
	if selected.size() > 1: return failure("ambiguous_player_combat")
	_scope = scope; _provider = null; _actor = ""; _real_settlement = false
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
	_contact_enabled = s.get("contact_contract","") == "player-contact-v1"
	if s.has("settlement_contract"):
		if s.settlement_contract != "physical-settlement-v1" or not _contact_enabled or not _core.get_ref().physical.binding_matches(s.provider): return failure("unqualified_player_settlement")
		_real_settlement = true
	if s.has("contact_contract") and not _contact_enabled: return failure("unsupported_player_contact_contract")
	if _contact_enabled:
		if not s.get("contact_world") is RefCounted or not s.provider.has_method("player_attack_contact"): return failure("missing_player_contact_binding")
		var contact_binding: Dictionary = _contacts.bind(scope,s.contact_world)
		if not contact_binding.ok: return contact_binding
	return {"ok":true,"available":true}
func available() -> bool: return _provider != null and is_instance_valid(_provider.get_ref())
func participates(scope: String, actor: String) -> bool: return available() and scope == _scope and actor == _actor
func current() -> bool:
	var core: RefCounted = _core.get_ref()
	return available() and core.snapshot().session == _scope and core.snapshot().ready and core.player_actor == _actor and not core.busy()
## Scalar presentation check; do not copy an attack/contact tree for this fact.
func drawn_intent() -> bool: return current() and _drawn
func hand_preparation(scope: String, actor: String) -> Dictionary:
	return _delay.duplicate() if participates(scope,actor) else {}
func spell_transition_busy(scope: String, actor: String) -> bool:
	if scope != _scope or actor != _actor or not _unfinished(): return false
	# Both weapons can yield between settled intervals. Bow cooldown
	# limits weapon input only. Never interrupt an issued cost or release.
	return _busy or _calling or (not _packet.is_empty() and not _packet_done)
func _call(method: String, request: Dictionary) -> Dictionary:
	if _real_settlement and method in ["player_attack_marker","player_attack_contact"]:
		if _calling: return failure("player_provider_reentry")
		var captured_scope := _scope
		_calling = true
		var physical: Dictionary = _core.get_ref().physical.commit_player(self,request) if method == "player_attack_marker" else _core.get_ref().physical.player_contact(self,request)
		_calling = false
		if _scope != captured_scope or _core.get_ref().snapshot().session != captured_scope: return failure("stale_physical_delivery")
		return physical
	if not current(): return failure("player_combat_unavailable")
	if _calling: return failure("player_provider_reentry")
	var original_scope := _scope
	var monitor := preload("res://scripts/rule/formula_error_monitor.gd").new()
	_calling = true
	OS.add_logger(monitor)
	var value: Variant = _provider.get_ref().call(method,request.duplicate(true))
	OS.remove_logger(monitor)
	_calling = false
	if _scope != original_scope or not current() or not monitor.errors.is_empty() or not value is Dictionary or value.get("ok") != true: return failure("player_provider_failure")
	return value
func profile() -> Dictionary:
	var read := _owned_profile()
	if read.ok: read.value = read.value.duplicate(true)
	return read
func _owned_profile() -> Dictionary:
	if not current(): return failure("player_combat_unavailable")
	if _profile.is_empty():
		var read: Dictionary = _core.get_ref().actors.definitions.query(Data.DOMAIN,"profiles",_profile_id)
		if not read.ok: return read
		_profile = read.record.value.duplicate(true)
	return {"ok":true,"value":_profile}
func recognition_profile() -> Dictionary:
	var read := _owned_profile()
	if not read.ok: return read
	var values := {}
	for key in ["directions","sectors","window","threshold","neutral","activation"]: values[key] = _profile[key]
	return {"ok":true,"value":values.duplicate(true)}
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
	var own_depletion: bool = _real_settlement and not _active.is_empty() and _core.get_ref().physical.continuation(_active.id)
	if r.paralyzed or r.climbing or (not facts.voluntary_allowed and not own_depletion):
		cancel("actor_restricted"); input_reset.emit()
	if _unfinished() and not same_source(_active.source,src.source): cancel("source_changed"); input_reset.emit()
	var visible: bool = _drawn and not _cooling() and not r.paralyzed and not r.climbing and not r.casting and not r.ready_spell and not r.disabled and _delay[_hand] == 0
	return {"ok":true,"drawn":_drawn,"hand":_hand,"source":src.source,"visible":visible,"available":visible and facts.voluntary_allowed and not _unfinished() and not _cooling(),"restrictions":r,"facts":facts,"preparation_ns":_delay.duplicate(),"bow_recovery":_bow.projection()}
static func same_source(captured: Dictionary, actual: Dictionary) -> bool:
	# Ordinary positive-condition wear does not remove/replace the source. Preserve
	# admission's captured condition/revision; break/removal still invalidates it.
	for key in ["kind","id","actor","hand","role","profile","material"]:
		if captured.get(key) != actual.get(key): return false
	return actual.get("condition",1) > 0
func request_ready() -> Dictionary:
	var was_drawn := _drawn
	var r := _restrictions()
	if not r.ok: return r
	if not _core.get_ref().gates.gameplay_input() or _unfinished() or _cooling() or r.paralyzed or r.climbing or r.casting or r.disabled: return failure("ready_rejected")
	if r.ready_spell:
		var aborted := _call("player_abort_ready_spell",{"session":_scope,"actor":_actor})
		if not aborted.ok: return aborted
		_drawn = true
	else: _drawn = not _drawn
	input_reset.emit(); changed.emit()
	if not was_drawn and _drawn and current():
		var selected := source()
		if selected.ok:
			weapon_readied.emit({"session":_scope,"actor":_actor,"source":selected.source.duplicate(true)})
	return {"ok":true,"drawn":_drawn}
func request_hand() -> Dictionary:
	var r := _restrictions()
	if not r.ok: return r
	if not _core.get_ref().gates.gameplay_input() or _unfinished() or _cooling() or r.paralyzed or r.climbing or r.casting or r.ready_spell or r.disabled: return failure("hand_rejected")
	var p := _owned_profile()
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
	if ready.source.get("role") == "bow": return _admit_bow(ready)
	var p := _owned_profile()
	if not p.ok: return p
	if not direction.is_empty() and direction not in p.value.directions: return failure("unsupported_direction")
	if not p.value.practice_policy.source_skills.has(ready.source.profile): return failure("missing_practice_source")
	if _receipts.size() >= MAX_ATTACKS: return failure("player_attack_capacity")
	var facts: Dictionary = _core.get_ref().actors.attack_capabilities(_scope,_actor)
	if not facts.ok: return facts
	_busy = true
	var art: Dictionary = _core.get_ref().items.equipment.presentation_source(_scope,_actor,ready.source)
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
	var captured_profile: Dictionary = p.value.duplicate()
	var selected_contact := {}
	if _contact_enabled:
		selected_contact = preload("res://scripts/data/player_contact_profile.gd").select(p.value.contact,ready.source.profile,direction)
		captured_profile.contact = {"schema":"player-contact-v1","default":selected_contact.id,"profiles":{selected_contact.id:selected_contact.value},"mappings":{}}
	_active = {"id":"player-melee-"+str(_serial),"session":_scope,"actor":_actor,"source":ready.source.duplicate(true),"hand":_hand,"direction":direction,"speed":facts.speed,"actor_revision":facts.revision,"profile":captured_profile.duplicate(true),"profile_id":_profile_id,"profile_origin":_profile_origin.duplicate(true),"providers":{"frame":frame.provider,"bow":bow.provider},"frame_ns":frame_ns,"marker_ns":frame_ns*int(p.value.marker),"duration_ns":frame_ns*int(p.value.frames),"bow_cooldown_ns":int(ceil(float(bow.value)*1000000000.0)),"elapsed_ns":0,"phase":"windup","marker":false,"cancelled":false,"pending":{},"outcome":{},"draw":draw.duplicate(true),"obligations":{"fatigue":int(p.value.fatigue),"practice":int(p.value.practice),"settled":false}}
	_active["visual_source"] = art.get("source",ready.source).duplicate(true)
	if _contact_enabled:
		_active.contact_profile = selected_contact.duplicate(true)
		_active.contacts = {}; _active.aim = {}; _active.contact_pending = {}; _active.preflight_next = 0
		_active.preflight_aims = {}
	_active.obligations.merge({"practice_skill":p.value.practice_policy.source_skills[ready.source.profile],"critical_skill":p.value.practice_policy.critical_skill,"target_policy":p.value.practice_policy.target_policy,"fatigue_unit":p.value.practice_policy.fatigue_unit,"practice_unit":p.value.practice_policy.practice_unit,"exhaustion_order":p.value.practice_policy.exhaustion_order,"fatigue_once_per_attack":true,"practice_per_distinct_target":true})
	_retain(); _busy = false; changed.emit()
	return {"ok":true,"kind":"admitted","attack":_active.id,"direction":direction}
func _retain() -> void:
	if not _active.is_empty():
		if _active.phase in ["finished","cancelled"] and _active.pending.is_empty() and _active.get("contact_pending",{}).is_empty() and (not _real_settlement or not _active.marker or _active.obligations.settled):
			_receipts.erase(_active.id); _active = {}; return
		_active["elapsed_ms"] = Timing.elapsed_milliseconds(int(_active.elapsed_ns)).value
		# One owner-held record. Public result/projection detach at their boundary;
		# copying the whole uncapped initial/completed list after every target
		# would make an N-target swing quadratic merely to retain its receipt.
		_receipts[_active.id] = _active
func _admit_bow(ready: Dictionary) -> Dictionary:
	if not _real_settlement: return failure("physical_bow_composition_required")
	var c: RefCounted = _core.get_ref()
	var owned := _owned_profile()
	if not owned.ok: return owned
	var selected: Dictionary = c.archery.policy()
	if not selected.ok: return selected
	var ammo: Dictionary = c.archery.available(_scope,_actor,ready.source,selected.value)
	if not ammo.ok: return ammo
	if not ammo.available: return failure("no_ammunition")
	var facts: Dictionary = c.actors.attack_capabilities(_scope,_actor)
	if not facts.ok: return facts
	_operation = {"session":_scope,"attack":"player-bow-"+str(_serial+1)}
	var timed: Dictionary = c.formulas.invoke(Timing.HOOKS[1],{"speed":facts.speed,"profile":_profile,"source":ready.source,"hand":_hand,"direction":"down"},c,self,_scope,_operation)
	_operation.clear()
	if not timed.ok: return timed
	var art: Dictionary = c.items.equipment.presentation_source(_scope,_actor,ready.source)
	if not art.ok: return art
	_serial += 1
	var p: Dictionary = selected.value
	if not _profile.practice_policy.source_skills.has(ready.source.profile): return failure("required_bow_practice_mapping")
	var cooldown := maxi(1,int(ceil(float(timed.value)*1e9)))
	_bow = BowRecovery.new()
	var captured: Dictionary = _bow.capture(_scope,"player-bow-"+str(_serial),cooldown)
	if not captured.ok: return captured
	_active = {"id":"player-bow-"+str(_serial),"session":_scope,"actor":_actor,"source":ready.source.duplicate(true),"visual_source":art.source,"hand":_hand,"direction":"down","bow":true,"mode":bow_mode,"held":bow_mode == "hold","hold_ns":0,"bow_profile":p.duplicate(true),"frame_ns":int(p.step_ns),"elapsed_ns":0,"marker_ns":int(p.step_ns)*int(p.release_frame),"duration_ns":int(p.step_ns)*int(p.frames),"phase":"windup","marker":false,"cancelled":false,"pending":{},"outcome":{},"obligations":{"settled":true},"fatigue":int(_profile.fatigue),"practice":int(_profile.practice),"skills":[_profile.practice_policy.source_skills[ready.source.profile],_profile.practice_policy.critical_skill]}
	_retain(); changed.emit()
	return {"ok":true,"kind":"admitted","attack":_active.id}
func held_bow() -> bool: return _unfinished() and _active.get("bow",false) and _active.held and not _active.marker
func bow_input_release() -> void:
	if held_bow(): _active.held = false; _active.phase = "windup"; changed.emit()
func bow_context_lost(_reason := "") -> void:
	if held_bow(): cancel("bow_context_lost")
func bow_activate() -> bool:
	# Let MAGIC own Activate while targeting or playing the casting hands.
	if not held_bow() or _spell_holds_weapon(): return false
	cancel("bow_activate"); return true
func configure_bow_mode(mode: String) -> void:
	if mode != bow_mode:
		# COMBAT-007 cancels obsolete held input, but an already progressing
		# press/early-release sequence keeps its captured mode and timing.
		if held_bow(): cancel("bow_mode_changed")
		bow_mode = mode
func bow_release_current(request: Dictionary) -> bool:
	return current() and _active.get("bow",false) and not _active.pending.is_empty() and _active.pending == request
func _advance_preparation(elapsed_ns: int) -> void:
	_advance_displaced(elapsed_ns)
	var right: int = _delay.right
	var left: int = _delay.left
	if right == 0 and left == 0: return
	_delay.right = maxi(0,right-elapsed_ns)
	_delay.left = maxi(0,left-elapsed_ns)
	# Both countdowns are current before presentation receives either edge.
	var session := _scope
	if right > 0 and _delay.right == 0: hand_equipped.emit(session,"right")
	if left > 0 and _delay.left == 0: hand_equipped.emit(session,"left")
func _advance_bow(packet: Dictionary, paused: bool) -> Dictionary:
	if not _progressed:
		_advance_preparation(int(packet.elapsed_ns))
		var state: Dictionary = _bow.projection()
		if not state.is_empty():
			var elapsed: Dictionary = _bow.advance(_scope,int(packet.interval),packet.elapsed_ns)
			if not elapsed.ok: return elapsed
		# Spell hands suspend the bow and its full-draw timer. Equipment
		# delays and any existing cooldown still consume eligible time.
		if _unfinished() and not paused:
			_active.elapsed_ns += int(packet.elapsed_ns)
			var draw_ns: int = int(_active.bow_profile.draw_frames)*int(_active.frame_ns)
			if _active.held and _active.elapsed_ns >= draw_ns:
				_active.hold_ns += int(_active.elapsed_ns)-draw_ns; _active.elapsed_ns = draw_ns; _active.phase = "held"
				if int(_active.hold_ns) >= int(_active.bow_profile.hold_ns): cancel("bow_timeout")
		_progressed = true
	if not paused and _unfinished() and not _active.held and (not _active.pending.is_empty() or (not _active.marker and int(_active.elapsed_ns) >= int(_active.marker_ns))):
		if _active.pending.is_empty():
			_active.pending = {"session":_scope,"attack":_active.id,"actor":_actor,"source":_active.source.duplicate(true),"policy":_active.bow_profile.duplicate(true),"player":true,"fatigue":_active.fatigue,"practice":_active.practice,"skills":_active.skills.duplicate()}
		var shot: Dictionary = _core.get_ref().archery.release(self,_active.pending)
		if not shot.ok:
			if shot.get("kind") == "no_release_ammunition": _active.pending.clear(); cancel("no_release_ammunition")
			else: return shot
		else:
			if not _core.get_ref().archery.accept_release(self,_active.pending): return failure("arrow_release_ack_pending")
			_active.pending.clear(); _active.marker = true; _active.phase = "recovery"
			if _active.cancelled: _active.phase = "cancelled"
	if not paused and _unfinished() and _active.elapsed_ns >= _active.duration_ns:
		_bow.finish_or_cancel(_scope,_active.id); _active.phase = "finished"
	_retain(); _packet_done = true; changed.emit()
	return {"ok":true}
func result(scope: String, id: String) -> Dictionary:
	return {"ok":true,"receipt":_receipts[id].duplicate(true)} if scope == _scope and _receipts.has(id) else failure("obsolete_player_attack")
func projection() -> Dictionary:
	return {"session":_scope,"actor":_actor,"drawn":_drawn,"hand":_hand,"preparation_ns":_delay.duplicate(),"attack":_active.duplicate(true),"bow_recovery":_bow.projection()}
func _spell_holds_weapon() -> bool:
	# The pre-step MOVE decision and actual progression must agree even
	# when a replacement restriction provider omits an active spell.
	var magic: RefCounted = _core.get_ref().casting
	return magic.readied(_actor) or magic.casting(_actor)
func requires_actor_boundary(packet: Dictionary) -> bool:
	# Costs and contact practice write CHAR. Settle prior performed MOVE work
	# before capturing those writes' revisions, including retained deliveries.
	if not _real_settlement or packet.get("session") != _scope or not _unfinished(): return false
	if not _active.pending.is_empty() or (_active.has("contact_pending") and not _active.contact_pending.is_empty()): return true
	if not _active.marker and _active.elapsed_ns + int(packet.get("elapsed_ns",0)) < _active.marker_ns: return false
	if not _packet_done and not _packet.is_empty(): return true
	# Aiming can outlast the attack. Avoid flushing movement every tick for
	# a frozen marker, but preserve outstanding settlement barriers.
	if _active.marker and not _active.obligations.settled: return true
	return not _spell_holds_weapon()
## AV samples only captured scalar timing/source facts. Contact histories,
## callbacks and retained settlement records never cross this per-frame boundary.
func presentation() -> Dictionary:
	# readiness() is an input/simulation reconciliation path and may cancel an
	# attack. Rendering must never call it: take detached observations only.
	if not current(): return failure("player_combat_unavailable")
	var restrictions := _restrictions()
	if not restrictions.ok: return restrictions
	var selected := source()
	if not selected.ok: return selected
	var visible: bool = _drawn and not _cooling() and _delay[_hand] == 0 and not restrictions.paralyzed and not restrictions.climbing and not restrictions.casting and not restrictions.ready_spell and not restrictions.disabled
	if _unfinished() and not same_source(_active.source,selected.source): visible = false
	var attack := {}
	for key in ["id","hand","direction","elapsed_ns","marker_ns","duration_ns","marker","cancelled","phase","bow","frame_ns"]:
		if _active.has(key): attack[key] = _active[key]
	var art: Dictionary = {"ok":true,"source":_active.get("visual_source",_active.get("source",{}))} if _unfinished() else _core.get_ref().items.equipment.presentation_source(_scope,_actor,selected.source)
	if not art.ok: return art
	var source: Dictionary = art.source
	return {"ok":true,"session":_scope,"visible":visible,"hand":_active.hand if _unfinished() else _hand,"source":source.duplicate(true),"attack":attack}

func native_presentation(owner: Object, packet: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if not core.completion.participant_current(owner,packet,"presentation") or _scope != packet.ticket.scope or _unfinished(): return failure("unready_native_presentation")
	if native_capture() == {"ok":true,"payload":{"schema":"player-attacks-native-v2","disabled":true}}:
		return {"ok":true,"session":_scope,"visible":false}
	var selected: Dictionary = core.items.equipment.player_hand_source(_scope,_actor,_hand)
	if not selected.ok: return selected
	var art: Dictionary = core.items.equipment.presentation_source(_scope,_actor,selected.source)
	if not art.ok: return art
	var facts: Dictionary = core.actors.ground_capabilities(_scope,_actor)
	if not facts.ok: return facts
	return {"ok":true,"session":_scope,"visible":_drawn and not _cooling() and _delay[_hand] == 0 and facts.voluntary_allowed,"hand":_hand,"source":art.source,"attack":{}}
func cancel(reason: String) -> void:
	if not _unfinished(): return
	if _active.get("bow",false): _bow.finish_or_cancel(_scope,_active.id)
	_active.cancelled = true; _active["cancellation"] = reason
	_active.phase = "cancelled" if _active.pending.is_empty() and _active.get("contact_pending",{}).is_empty() else "settlement"
	_retain(); input_reset.emit(); changed.emit()
func _deliver() -> Dictionary:
	if _active.pending.is_empty(): return {"ok":true}
	var ack := _call("player_attack_marker",_active.pending)
	if not ack.ok: return ack
	var kind := "physical-commitment-v1" if _real_settlement else ("contact-commitment-v1" if _contact_enabled else "timing-only")
	var fields := ["ok","operation","kind","controlled","provenance"]
	if _real_settlement: fields.append_array(["contract","cost"])
	if not E.keys(ack,fields) or ack.operation != _active.id or ack.kind != kind or ack.controlled != (not _real_settlement) or not ack.provenance is String or ack.provenance.is_empty(): return failure("invalid_player_marker_receipt")
	if _real_settlement and (ack.contract != "physical-settlement-v1" or not ack.cost is Dictionary or ack.cost.get("schema") != "combat-cost-outcome-v1"): return failure("invalid_physical_cost_receipt")
	_active.outcome = {"ok":true} if _real_settlement else ack.duplicate(true)
	_active.pending.clear()
	_active.phase = "cancelled" if _active.cancelled else "recovery"
	_retain()
	return {"ok":true}

func _capture_contacts() -> Dictionary:
	# Capture once, before any roster/geometry callback. A failed acquisition can
	# retry against this aim; a missing marker-time aim cannot be invented later.
	if _active.has("capture_failure"): return failure(_active.capture_failure)
	if _active.has("acquisition_failure"): return failure(_active.acquisition_failure)
	var p: Dictionary = _active.contact_profile.value
	if _active.aim.is_empty():
		var aim: Dictionary = _contacts.capture(_actor,p)
		if not aim.ok: _active.capture_failure = aim.kind; _retain(); return aim
		_active.aim = aim.duplicate(true); _retain()
	if _active.contacts.is_empty():
		var acquired: Dictionary = _contacts.acquire(_active.aim,p)
		if not acquired.ok:
			# A later physics observation cannot reconstruct the marker's initial
			# list. Fail closed; recovery cancels unissued work, never reacquires.
			_active.acquisition_failure = acquired.kind; _retain(); return acquired
		_active.contacts = acquired; _retain()
	return {"ok":true}

func _contact_ack() -> Dictionary:
	if _active.contact_pending.is_empty(): return {"ok":true}
	var request: Dictionary = _active.contact_pending.duplicate(true)
	var ack := _call("player_attack_contact",request)
	if not ack.ok: return ack
	var fields := ["ok","operation","target","kind","controlled","provenance"]
	if _real_settlement: fields.append_array(["contract","settlement"])
	if not E.keys(ack,fields) or ack.operation != request.operation or ack.target != request.target or ack.kind != ("physical-contact-v1" if _real_settlement else "contact-only-v1") or ack.controlled != (not _real_settlement) or not ack.provenance is String or ack.provenance.is_empty(): return failure("invalid_player_contact_receipt")
	if _real_settlement and (ack.contract != "physical-settlement-v1" or ack.settlement.get("schema") != "physical-settlement-v1" or ack.settlement.get("operation") != request.operation): return failure("invalid_physical_contact_receipt")
	if _real_settlement:
		var released: Dictionary = _core.get_ref().physical.release_target(self,request.operation)
		if not released.ok: return released
	if request.session != _scope or _active.get("id") != request.attack: return failure("retired_contact_release")
	if not _real_settlement: _active.contacts.completed.append({"target":request.target,"status":"acknowledged","request":request,"outcome":ack.duplicate(true)})
	_active.contacts.next += 1; _active.contact_pending.clear(); _retain()
	if _real_settlement and ack.settlement.stop_attack: cancel("physical_source_or_attacker_interrupted")
	if _active.cancelled: _active.phase = "cancelled"; _retain()
	return {"ok":true}

func _progress_contacts() -> Dictionary:
	if not _contact_enabled or not _active.marker or (_real_settlement and _active.obligations.settled): return {"ok":true}
	var ack := _contact_ack()
	if not ack.ok: return ack
	if _active.cancelled: return {"ok":true}
	if _real_settlement and _active.outcome.is_empty():
		if _active.pending.is_empty():
			_active.pending = {"session":_scope,"operation":_active.id,"actor":_actor,"source":_active.source.duplicate(true),"direction":_active.direction,"contract":"player-contact-v1","obligations":_active.obligations.duplicate(true)}
			_retain()
		var committed := _deliver()
		if not committed.ok: return committed
	var captured := _capture_contacts()
	if not captured.ok: return captured
	if _active.outcome.is_empty():
		_active.pending = {"session":_scope,"operation":_active.id,"actor":_actor,"source":_active.source.duplicate(true),"direction":_active.direction,"contract":"player-contact-v1","aim":_active.aim.duplicate(true),"purpose":_active.contacts.purpose,"initial":_active.contacts.initial.duplicate(true),"central":_active.contacts.central.duplicate(true),"obligations":_active.obligations.duplicate(true)}
		_retain()
		var delivered := _deliver()
		if not delivered.ok: return delivered
	var p: Dictionary = _active.contact_profile.value
	var work: Dictionary = _active.contacts
	var current_frame := int((_active.elapsed_ns-_active.marker_ns)/_active.frame_ns)
	while work.sample_next < p.samples.size():
		var sample: Dictionary = p.samples[work.sample_next]
		if sample.frame > current_frame: break
		if sample.frame < 0: work.sample_next += 1; continue
		var stop: Dictionary = _contacts.wall_stop(_active.aim,p,sample)
		if not stop.ok: return stop
		if stop.stopped:
			work.wall_stop = stop.duplicate(true); cancel("contact_wall_stop"); return {"ok":true}
		var list: Array = work.initial if work.purpose == "enemy" else ([work.central] if work.central.get("found",false) else [])
		while work.next < list.size():
			var target: Dictionary = list[work.next]
			if work.purpose == "enemy" and target.frame > sample.frame: break
			var ready := readiness() # Includes immediate source/restriction mutation.
			if not ready.ok: return ready
			if _active.cancelled: return {"ok":true}
			var value: Dictionary = _contacts.contact(target.actor,_active.aim,p,int(sample.frame)) if work.purpose == "enemy" else _contacts.central_current(_active.aim,p,target)
			if not value.ok: return value
			var id: String = target.actor if work.purpose == "enemy" else target.target
			if not value.found:
				work.completed.append({"target":id,"status":"skipped","reason":value.get("reason","central-changed")}); work.next += 1; _retain(); continue
			if _real_settlement and work.purpose == "central" and value.contact.get("handling") not in ["static-impact","mechanism"]:
				# No owner operation has been issued. Keep committed swing cost,
				# but never invent door/action/civilian execution or pending debt.
				work.completed.append({"target":id,"status":"not-issued","reason":"environment-owner-required","contact":value.contact.duplicate(true)})
				work.next += 1; _retain(); continue
			_active.contact_pending = {"session":_scope,"operation":_active.id+"-target-"+str(work.next),"attack":_active.id,"actor":_actor,"target":id,"index":work.next,"purpose":work.purpose,"source":_active.source.duplicate(true),"direction":_active.direction,"aim":_active.aim.duplicate(true),"contact":value.contact.duplicate(true),"contract":"player-contact-v1"}
			if _real_settlement: _active.contact_pending["elapsed_ms"] = Timing.elapsed_milliseconds(_active.elapsed_ns).value
			_retain()
			var delivered := _contact_ack()
			if not delivered.ok: return delivered
		work.sample_next += 1; _retain()
	return {"ok":true}

func settlement_request_current(owner: Object, request: Dictionary) -> bool:
	return owner == _core.get_ref().physical and _real_settlement and _scope == request.get("session") and not _active.is_empty() and (request == _active.pending or request == _active.get("contact_pending",{}))
func continuation_settled(packet: Dictionary) -> bool: return packet.get("session") != _scope or (packet == _continuation_packet and _continuation_done)
func advance_continuation(packet: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if not _real_settlement or _busy or packet != core._combat_continuation_current or packet.get("session") != _scope or packet.get("attack") != _active.get("id"): return failure("stale_attack_continuation")
	if packet == _continuation_packet and _continuation_done: return {"ok":true,"kind":"retained"}
	if not core.physical.continuation_time_allowed(_active.id): return failure("attack_continuation_suspended")
	_busy = true
	if packet != _continuation_packet:
		_active.elapsed_ns += int(packet.elapsed_ns)
		_continuation_packet = packet.duplicate(true); _continuation_done = false
	var result := readiness()
	if result.ok: result = _progress_contacts()
	if result.ok: result = _finish_settlement()
	if result.ok:
		_continuation_done = true
		if _active.cancelled: _active.phase = "cancelled"
	_busy = false; _retain(); changed.emit()
	return result
func _finish_settlement() -> Dictionary:
	if not _real_settlement or _active.is_empty() or _active.obligations.settled or not _active.marker or _active.outcome.is_empty() or not _active.pending.is_empty() or not _active.get("contact_pending",{}).is_empty(): return {"ok":true}
	var done: bool = _active.cancelled or (not _active.contacts.is_empty() and int(_active.contacts.sample_next) >= _active.contact_profile.value.samples.size())
	if not done: return {"ok":true}
	var original: String = _active.id
	var original_scope := _scope
	var finished: Dictionary = _core.get_ref().physical.finish_player(self,original)
	if _scope != original_scope or _active.get("id") != original: return failure("retired_attack_finish")
	if finished.ok:
		var released: Dictionary = _core.get_ref().physical.release_player(self,_active.id)
		if not released.ok: return released
		_active.obligations.settled = true
		_active.contacts = {}; _active.aim = {}; _active.preflight_aims = {}
	return finished

func _preflight_contacts() -> Dictionary:
	if not _contact_enabled or _active.marker or _active.cancelled: return {"ok":true}
	var p: Dictionary = _active.contact_profile.value
	while _active.preflight_next < p.samples.size():
		var sample: Dictionary = p.samples[_active.preflight_next]
		if sample.frame >= 0 or _active.elapsed_ns < _active.marker_ns+int(sample.frame)*_active.frame_ns: break
		var index: int = _active.preflight_next
		if not _active.preflight_aims.has(index):
			var captured := _contacts.capture(_actor,p)
			if not captured.ok: return captured
			_active.preflight_aims[index] = captured.duplicate(true); _retain()
		var aim: Dictionary = _active.preflight_aims[index]
		var stop := _contacts.wall_stop(aim,p,sample)
		if not stop.ok: return stop
		_active.preflight_next += 1
		if stop.stopped: _active.precommit_stop = stop; cancel("precommit_wall_stop"); break
	return {"ok":true}
func advance(packet: Dictionary) -> Dictionary:
	if _real_settlement: _core.get_ref().physical.observe(packet)
	if _busy: return failure("player_combat_busy")
	_busy = true
	var value := _advance(packet)
	_busy = false
	return value
func _advance(packet: Dictionary) -> Dictionary:
	if _real_settlement and packet == _packet and not _packet_done and _core.get_ref().physical.current(true) and _core.get_ref().snapshot().status == "dead":
		# Drain only exact issued obligations after unrelated authoritative death.
		var delivered := _deliver()
		if not delivered.ok: return delivered
		delivered = _contact_ack()
		if not delivered.ok: return delivered
		cancel("player-dead")
		delivered = _finish_settlement()
		if delivered.ok: _packet_done = true; _retain()
		return delivered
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
	# Readiness already reconciled forced cancellation and source changes.
	# Pause only new attack time, never an issued marker/contact retry. The
	# interval that finishes the spell still belongs to the casting hands.
	var paused: bool = not _progressed and _unfinished() and (
		ready.restrictions.ready_spell or ready.restrictions.casting or _spell_holds_weapon())
	if _active.get("bow",false): return _advance_bow(packet,paused)
	var finished := _finish_settlement()
	if not finished.ok: return finished
	if not _progressed:
		_advance_preparation(int(packet.elapsed_ns))
		if not _bow.projection().is_empty():
			var recovery: Dictionary = _bow.advance(_scope,int(packet.interval),packet.elapsed_ns)
			if not recovery.ok: return recovery
			if _bow.projection().recovering and _bow.projection().remaining_ns == 0:
				_bow = BowRecovery.new(); _controlled_restore.clear()
		if _unfinished() and not paused: _active.elapsed_ns += int(packet.elapsed_ns)
		_progressed = true
	if _unfinished() and not paused:
		if not _active.pending.is_empty():
			var delivered := _deliver()
			if not delivered.ok: return delivered
		var preflight := _preflight_contacts()
		if not preflight.ok: return preflight
		if not _active.cancelled and not _active.marker and _active.elapsed_ns >= _active.marker_ns:
			_active.marker = true; _active.phase = "settlement"
			if not _contact_enabled: _active.pending = {"session":_scope,"operation":_active.id,"actor":_actor,"source":_active.source.duplicate(true),"direction":_active.direction,"timing_only":true,"obligations":_active.obligations.duplicate(true)}
			_retain()
			var delivered := _deliver()
			if not delivered.ok: return delivered
		var contacts := _progress_contacts()
		if not contacts.ok: return contacts
		finished = _finish_settlement()
		if not finished.ok: return finished
		if not _active.cancelled and _active.elapsed_ns >= _active.duration_ns: _active.phase = "finished"
	_retain(); _packet_done = true; changed.emit()
	return {"ok":true,"kind":_active.get("phase","idle")}

## ITEM supplies checked source records/hand occupancy; COMBAT never reads its
## custody dictionaries. Preparation retains nanoseconds alongside v1 integer ms.
func equipment_prepare(t: Dictionary) -> Dictionary:
	if not participates(t.get("session",""),t.get("actor","")) or t.get("contract") != "equipment-transition-v1" or t.get("phase") != "prepare": return failure("invalid_player_transition")
	if _transitions.size() >= MAX_ATTACKS: return failure("transition_capacity")
	var p := _owned_profile()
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
	if not t.incoming.is_empty():
		var key: String = _core.get_ref().items._id_key(t.incoming.id)
		if _displaced.has(key):
			for hand: String in ns:
				if not plan[hand].incoming.is_empty(): ns[hand] += int(_displaced[key])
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
	if t.action not in ["break","expiry","reconcile"]:
		var prep: Variant = t.get("player_preparation")
		if not prep is Dictionary or not prep.get("eligible_ns") is Dictionary: return failure("missing_player_preparation")
		for hand in _delay:
			if not E.N.integer(prep.eligible_ns.get(hand),0,1000000000000000-int(_delay[hand])): return failure("preparation_capacity")
		for hand in _delay: _delay[hand] += int(prep.eligible_ns[hand])
		if not t.incoming.is_empty(): _displaced.erase(_core.get_ref().items._id_key(t.incoming.id))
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
	if not _controlled_restore.is_empty():
		if _controlled_restore.operation != operation: return failure("unfinished_controlled_bow_recovery")
		return {"ok":true,"native_save":false} if _controlled_restore.state == state else failure("bow_restore_conflict")
	var value: Dictionary = _bow.restore(state)
	if value.ok: _controlled_restore = {"operation":operation,"state":state.duplicate(true)}; input_reset.emit()
	return value
func retire_scope(scope: String) -> void:
	if scope != _scope: return
	if not _active.get("pending",{}).is_empty(): retired_obligations[JSON.stringify([scope,_active.id,"marker"])] = _active.pending.duplicate(true)
	if not _active.get("contact_pending",{}).is_empty(): retired_obligations[JSON.stringify([scope,_active.id,"contact"])] = _active.contact_pending.duplicate(true)
	_contacts.retire(); _contact_enabled = false
	input_reset.emit()
	_scope = ""; _actor = ""; _provider = null; _profile.clear(); _profile_origin.clear(); _operation.clear(); _active.clear(); _receipts.clear(); _transitions.clear(); _packet.clear()
	_drawn = false; _hand = "right"; _delay = {"left":0,"right":0}; _serial = 0; _busy = false; _packet_done = false
	_bow = BowRecovery.new(); _controlled_restore.clear(); _controlled_bow = false
	_real_settlement = false; _continuation_packet.clear(); _continuation_done = false
	_displaced.clear()
func _advance_displaced(ns: int) -> void:
	for key: String in _displaced.keys():
		_displaced[key] = maxi(0,int(_displaced[key])-ns)
		var parts := key.split(":")
		if _displaced[key] == 0 or parts.size() != 2 or not _core.get_ref().items.inspect(_scope,{"category":parts[0],"number":parts[1]}).ok: _displaced.erase(key)
func native_bow_adjustment_valid(owner: Object, packet: Dictionary, p: Dictionary) -> bool:
	var c: RefCounted = _core.get_ref()
	return owner == c.items.equipment and c.completion.participant_current(c.provider,packet,"derived") and not _unfinished() and _delay == p.from_delay
func native_bow_adjustment(owner: Object, packet: Dictionary, p: Dictionary) -> void:
	if not native_bow_adjustment_valid(owner,packet,p): return
	_delay = p.delay.duplicate(true); _displaced = p.displaced.duplicate(true); _hand = p.hand

func rest_quiet() -> bool:
	return not _unfinished() and _active.is_empty() and not _busy and not _calling and _operation.is_empty() and _receipts.is_empty() and _transitions.is_empty() and _bow.projection().is_empty()

func native_capture() -> Dictionary:
	var bow_capture: bool = _active.get("bow",false) and _active.pending.is_empty()
	if (not _active.is_empty() and not bow_capture) or (not _receipts.is_empty() and not bow_capture) or not _transitions.is_empty() or _busy or _calling or not _operation.is_empty() or not _controlled_restore.is_empty() or (not _continuation_packet.is_empty() and not _continuation_done): return failure("unfinished_native_player_attack")
	if _provider == null and _actor.is_empty() and _profile.is_empty() and _profile_origin.is_empty() and not _contact_enabled and _receipts.is_empty() and _transitions.is_empty() and _active.is_empty() and _serial == 0 and not _drawn and _delay == {"left":0,"right":0}:
		return {"ok":true,"payload":{"schema":"player-attacks-native-v2","disabled":true}}
	var cooldown: Dictionary = _bow.projection()
	if not cooldown.is_empty(): cooldown.recovering = true; cooldown.last_interval = -1
	var payload := preload("res://scripts/save/native_vectors.gd").portable({"schema":"player-attacks-native-v3","delay":_delay,"serial":_serial,"bow":cooldown,"displaced":_displaced,"configuration":{"actor":_actor,"profile_id":_profile_id,"profile":_profile,"drawn":_drawn,"hand":_hand}},_scope,_core.get_ref().actors.definitions.content_ticket())
	return {"ok":true,"payload":payload} if native_validate(payload).ok else failure("invalid_native_player_attack")

func native_revision() -> int:
	return hash([_scope,_busy,_operation,_serial,_drawn,_hand,_delay,_displaced,_bow.projection(),_active,_receipts,_transitions,_profile_id,_profile])

func native_validate(payload: Dictionary) -> Dictionary:
	if payload == {"schema":"player-attacks-native-v2","disabled":true}: return {"ok":true}
	var n = preload("res://scripts/data/actor_input_formats.gd")
	if not preload("res://scripts/save/native_records.gd").shape(payload,"player-attacks-native-v3",["delay","configuration","bow","displaced"],["serial"]): return failure("invalid_native_player_schema")
	if payload.displaced.size() > 256: return failure("invalid_displaced_recovery")
	for key: String in payload.displaced:
		var parts := key.split(":")
		if parts.size() != 2 or parts[0] != "item" or not preload("res://scripts/item/identity_allocator.gd").valid(parts[1]) or not E.N.integer(payload.displaced[key],1,1000000000000000): return failure("invalid_displaced_recovery")
	if not payload.bow.is_empty():
		var saved: Dictionary = payload.bow.duplicate(true)
		saved.session = _scope if not _scope.is_empty() else "native-validation"
		if not BowRecovery.new().restore(saved).ok: return failure("invalid_native_bow_recovery")
	var configuration: Dictionary = payload.configuration
	if configuration.size() != 5 or not configuration.get("actor") is String or not configuration.get("profile_id") is String or not configuration.get("profile") is Dictionary or typeof(configuration.get("drawn")) != TYPE_BOOL or configuration.get("hand") not in ["left","right"]: return failure("invalid_native_player_configuration")
	var read: Dictionary = _core.get_ref().actors.definitions.query(Data.DOMAIN,"profiles",configuration.profile_id)
	if not read.ok or not n.equal_input(configuration.profile,read.record.value): return failure("incompatible_native_player_profile")
	if payload.delay.size() != 2 or not n.integer(payload.delay.get("left"),0,1000000000000000) or not n.integer(payload.delay.get("right"),0,1000000000000000): return failure("invalid_native_preparation_delay")
	return {"ok":true}

func native_hydrate(owner: Object, packet: Dictionary, payload: Dictionary, layouts: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if owner != core.physical.persistence or not core.reconstruction.participant_current(owner,packet) or packet.phase != "hydrate" or not _receipts.is_empty() or not _active.is_empty(): return failure("unauthorized_native_player_hydration")
	var checked := native_validate(payload)
	if not checked.ok: return checked
	if payload.get("disabled",false): return {"ok":native_capture() == {"ok":true,"payload":payload}}
	var state: Dictionary = preload("res://scripts/save/native_vectors.gd").runtime(payload,packet.ticket.scope,packet.content,layouts)
	_scope = packet.ticket.scope; _provider = weakref(core.provider); _actor = state.configuration.actor
	_profile_id = state.configuration.profile_id; _profile = state.configuration.profile; _drawn = state.configuration.drawn; _hand = state.configuration.hand
	_receipts.clear(); _transitions.clear(); _delay = state.delay; _active.clear(); _serial = int(state.serial)
	_displaced = state.displaced
	_bow = BowRecovery.new()
	if not state.bow.is_empty():
		var restored: Dictionary = _bow.restore(state.bow)
		if not restored.ok: return restored
	_real_settlement = true
	return {"ok":true}

func release_condition_transition(owner: Object, id: String) -> void:
	if owner == _core.get_ref().items.condition: _transitions.erase(id)

func release_equipment_transition(owner: Object, id: String) -> void:
	if owner == _core.get_ref().items.equipment: _transitions.erase(id)
