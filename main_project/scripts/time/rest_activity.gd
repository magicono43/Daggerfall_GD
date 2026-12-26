extends RefCounted
## TIME owns one current rest and only unfinished segment/hour/end delivery.
signal changed
signal observed(event: String, projection: Dictionary)
const Policy = preload("res://scripts/data/rest_policy.gd")
const Calendar = preload("res://scripts/time/calendar.gd")
const HOUR := 3600000
const ID := "rest"
var _core: WeakRef
var scope := ""
var policy := {}
var participants := preload("res://scripts/time/rest_participants.gd").new()
var capabilities := {}
var _content := -1
var _hold := 0
var _save_hold := 0
var _cover_hold := 0
var _serial := 0
var _work := {}
var _outcome := {} # Presentation delivery only; released on dismiss/window close.
var _busy := false
var _pace := 0.0
func _init(core: RefCounted) -> void: _core = weakref(core)
func fail(reason := "unverified") -> Dictionary: return {"ok":false,"kind":"failed","reason":reason}
func environment() -> String:
	var c: RefCounted = _core.get_ref()
	if c.world.outdoors(): return "light" if c.timed_effects.career.in_light() else "darkness"
	return "light" if policy.environment == "interior-light" else "darkness"
func service_binding() -> Dictionary:
	return {"role":"rest-activity","owner":"TIME","provider":self,"lifetime":"session","ready":true,"required":true,"calendar_activity":ID}
func bind(session: String, services: Array) -> Dictionary:
	retire(scope)
	var c: RefCounted = _core.get_ref()
	if c.actors.definitions == null: return {"ok":true,"available":false}
	var read: Dictionary = c.actors.definitions.query(Policy.DOMAIN,"policies","dungeon")
	if not read.ok: return {"ok":true,"available":false} # Deliberately undeclared legacy fixture profile.
	var error := Policy.reason(read.record.value)
	if not error.is_empty(): return fail()
	var bound: Dictionary = participants.bind(session,services)
	if not bound.ok: return bound
	scope = session; policy = read.record.value; _content = c.actors.definitions.content_ticket()
	capabilities = {"recovery":"CHAR/RULE hourly","threat":"current NPC/COMBAT/CHAR","checkpoint":"inactive: no CHAR participant","reroll":"inactive: MAGIC/ITEM eligible effects not delivered","lodging":"inactive: dungeon and authorized hall sleep in place only","encounters":"dungeon-rest" if policy.get("encounters",{}).get("enabled",false) else "inactive","elapsed_owners":[]}
	for action: Dictionary in participants.end_actions(true,true): capabilities[action.purpose] = action.id
	for service: Dictionary in services:
		if service.get("calendar_due_work",false): capabilities.elapsed_owners.append(service.role)
	return {"ok":true,"available":true}
func current() -> bool:
	var c: RefCounted = _core.get_ref()
	return not scope.is_empty() and c.snapshot().session == scope and (c.snapshot().ready or c.snapshot().status == "dead") and c.gates.safe and not c.busy() and c.actors.definitions.content_ticket() == _content
func active() -> bool: return not _work.is_empty()
func pending() -> bool: return active()
func open_menu() -> Dictionary:
	if _busy or not current() or active() or _hold != 0: return fail()
	var c: RefCounted = _core.get_ref()
	# The Rest view holds input only. TIME owns the pause for both the
	# selection window and the message shown when rest is unavailable.
	_hold = c.gates.acquire_menu_pause(c.calendar.activity_hold_owner(ID),scope)
	_outcome.clear()
	return {"ok":true}
func close_menu(on_dismiss: Callable = Callable()) -> Dictionary:
	if _busy or active(): return fail()
	var c: RefCounted = _core.get_ref()
	_busy = true
	if _hold != 0: c.gates.release(_hold,c.calendar.activity_hold_owner(ID)); _hold = 0
	# Keep the settled endpoint available only through synchronous delivery.
	# No view-supplied reason, saved ticket or later opening can stand in for it.
	if on_dismiss.is_valid(): on_dismiss.call()
	_outcome.clear()
	_busy = false
	return {"ok":true}

func dismissing_sleep(session: String, actor: String, endpoint: int) -> bool:
	return _busy and _hold == 0 and _outcome.get("settled",false) and current() \
		and _outcome.session == session and _outcome.actor == actor and _outcome.endpoint == endpoint \
		and _outcome.terminal in ["completed","stopped","interrupted"] and _outcome.mode != "loiter" and _outcome.elapsed_ms > 0

func projection() -> Dictionary:
	if not active(): return _outcome.duplicate(true)
	var c: RefCounted = _core.get_ref()
	var elapsed: int = c.calendar.query().timestamp-_work.start
	return {"session":scope,"activity":_work.id,"actor":_work.actor,"mode":_work.mode,"phase":_work.phase,"terminal": "recovery" if _work.phase == "failed" else _work.get("terminal",""),"start":_work.start,"endpoint":c.calendar.query().timestamp,"elapsed_ms":elapsed,"completed_sleep_hours":0 if _work.mode == "loiter" else elapsed/HOUR,"recovered_hours":_work.hours,"remaining_hours":maxi(0,(_work.target-c.calendar.query().timestamp+HOUR-1)/HOUR) if _work.target >= 0 else -1,"reason":_work.get("reason","complete"),"settled":false}
func _notify(event: String) -> void:
	var packet := projection()
	participants.observe(event,packet)
	packet.make_read_only()
	observed.emit(event,packet); changed.emit()
func query(mode: String) -> Dictionary:
	if not current() or mode not in Policy.MODES: return fail()
	var c: RefCounted = _core.get_ref()
	if c.snapshot().status != "alive": return {"ok":true,"kind":"blocked","reason":"dead"}
	if not policy.modes[mode].enabled: return {"ok":true,"kind":"blocked","reason":"restricted"}
	var site: Dictionary = c.world.nonmagical_context(scope)
	if not site.ok or c.world.outdoors(): return {"ok":true,"kind":"blocked","reason":"site"}
	if mode!="loiter" and c.world._state.area.kind=="building":
		var room: RefCounted = c.placed_people.live
		if room==null or not c.factions.membership.benefits.hall(scope,room.rule,"rest"):
			return {"ok":true,"kind":"blocked","reason":"site"}
	var vital: Dictionary = c.actors.vital_projection(scope,c.player_actor)
	if not vital.ok: return fail()
	if vital.zero_health: return {"ok":true,"kind":"blocked","reason":"dead"}
	if vital.pending_outcomes > 0: return fail()
	if not c.player_combat.rest_quiet() or not c.combat.rest_quiet() or not c.archery.rest_quiet(): return {"ok":true,"kind":"blocked","reason":"threat"}
	var threat: Dictionary = c.sensing.rest_threat(scope,c.player_actor,policy.safety)
	if not threat.ok: return fail()
	var packet := {"session":scope,"actor":c.player_actor,"activity":_work.get("id","admission"),"mode":mode,"timestamp":c.calendar.query().timestamp,"phase":"continue" if active() else "start","content":_content}
	packet.site = site
	var guards: Dictionary = participants.guards(packet,policy)
	if not guards.ok: return fail()
	if threat.blocked:
		if guards.kind != "blocked" or policy.reasons.threat.priority > policy.reasons[guards.reason].priority or (policy.reasons.threat.priority == policy.reasons[guards.reason].priority and "threat" < guards.reason): return {"ok":true,"kind":"blocked","reason":"threat"}
	if guards.kind == "blocked": return guards
	if mode != "loiter":
		var recovery: Dictionary = c.actors.rest.inspect(scope,c.player_actor,guards.recovery,environment())
		if not recovery.ok: return fail()
		guards.healing = recovery
		if mode == "healed" and not recovery.unrecoverable.is_empty(): return {"ok":true,"kind":"blocked","reason":"unrecoverable","pool":recovery.unrecoverable}
	return guards
func duration(mode: String, text: String) -> Dictionary:
	if policy.is_empty() or mode not in ["timed","loiter"]: return fail()
	if text.is_empty() or text.length() > 8: return {"ok":false,"kind":"invalid","reason":"Enter whole hours from 1 to %d (0 cancels)." % policy.modes[mode].limit}
	for digit in text:
		if digit not in "0123456789": return {"ok":false,"kind":"invalid","reason":"Enter a whole number of hours."}
	var hours := int(text)
	if hours == 0: return {"ok":true,"kind":"cancelled","hours":0}
	if hours > policy.modes[mode].limit: return {"ok":false,"kind":"invalid","reason":"The limit is %d hours." % policy.modes[mode].limit}
	return {"ok":true,"kind":"valid","hours":hours}
func denied_by_enemy() -> void:
	if not current() or active() or _hold == 0: return
	var p: Dictionary = policy.get("encounters",{})
	if p.get("enabled",false) and p.alert_on_denial:
		_core.get_ref().sensing.rest_denied(self,scope)

func start(mode: String, text := "") -> Dictionary:
	if _busy or active() or _hold == 0: return fail()
	var hours := 0
	if mode != "healed":
		var input := duration(mode,text)
		if not input.ok or input.kind == "cancelled": return input
		hours = input.hours
	var eligible := query(mode)
	if not eligible.ok or eligible.kind != "allowed":
		if eligible.get("reason") == "threat": denied_by_enemy()
		return eligible
	var c: RefCounted = _core.get_ref()
	if c.gates.blocked_except("simulation",c.calendar.activity_hold_owner(ID),scope): return fail()
	var now: int = c.calendar.query().timestamp
	if hours > (Calendar.MAX-now)/HOUR: return fail()
	_serial += 1; _pace = 0; _outcome.clear()
	_work = {"id":"rest-"+str(_serial),"actor":c.player_actor,"mode":mode,"start":now,"target":now+hours*HOUR if mode != "healed" else -1,"phase":"advancing","hours":0,"segment":{},"segment_result":{},"tick":{},"tick_result":{},"stop":false,"reason":"complete","actions":[],"action_cursor":0,"end_request":{},"end_result":{},"uncertain":false}
	# Active sleep or loiter is no longer just a menu. Keep the original
	# TIME suspension token so calendar admission still excludes only it.
	_save_hold = c.gates.acquire("rest:settlement",scope,["save","admission","suspend_menu_audio"])
	_notify("started")
	if mode == "healed" and eligible.healing.full: _finish("complete")
	return {"ok":true,"kind":"started","activity":_work.get("id",_outcome.get("activity",""))}
func stop(activity: String) -> Dictionary:
	if not active() or _work.id != activity: return fail()
	_work.stop = true
	var clock: RefCounted = _core.get_ref().calendar
	if clock.pending() and clock.scheduler.operation.owner.get_ref() == self: clock.scheduler.operation.interrupted = true
	if not _busy and _work.segment.is_empty() and _work.tick.is_empty() and _work.phase == "advancing": _finish("stopped")
	return {"ok":true}
func calendar_activity_current(request: Dictionary) -> bool:
	if not active() or request != _work.segment or _work.phase != "segment" or not current(): return false
	var checked := query(_work.mode)
	return checked.ok and checked.kind == "allowed" and (checked.cutoff < 0 or request.endpoint <= checked.cutoff)
func recovery_current(request: Dictionary) -> bool:
	return active() and request == _work.tick and _work.phase == "hour" and current()
func calendar_release_current(request: Dictionary) -> bool:
	return active() and request == _work.segment and not _work.segment_result.is_empty() and _work.phase == "segment" and current()
func end_current(owner: Object, request: Dictionary) -> bool:
	if not active() or not current() or _work.end_request != request or _work.action_cursor >= _work.actions.size(): return false
	var action: Dictionary = _work.actions[_work.action_cursor]
	return participants.entries.has(action.id) and participants.entries[action.id].provider.get_ref() == owner and _work.phase in ["ending","failed"]
func _can_advance() -> bool:
	var c: RefCounted = _core.get_ref()
	return current() and not c.gates.blocked_except("simulation",c.calendar.activity_hold_owner(ID),scope)
func advance(seconds: float, foreground: bool) -> void:
	if _busy or not active() or _work.phase == "failed": return
	var c: RefCounted = _core.get_ref()
	if not foreground and _cover_hold == 0: _cover_hold = c.gates.acquire("rest:covered",scope,["simulation"])
	elif foreground and _cover_hold != 0: c.gates.release(_cover_hold,"rest:covered"); _cover_hold = 0
	_busy = true
	if _work.phase == "advancing" and _core.get_ref().actors.vital_projection(scope,_work.actor).get("zero_health",true):
		_finish("dead"); _busy = false; return
	if _work.phase == "segment": _segment_result()
	elif _work.phase == "encounter": _settle_encounter()
	elif _work.phase == "hour": _settle_hour()
	elif _work.phase == "ending": _settle_end()
	elif foreground and _can_advance():
		_pace += clampf(seconds,0,0.05)
		if _pace >= policy.modes[_work.mode].pace_seconds:
			_pace = 0; _next_segment()
	_busy = false
func _next_segment() -> void:
	var c: RefCounted = _core.get_ref()
	var checked := query(_work.mode)
	if not checked.ok: _technical("guard"); return
	if checked.kind != "allowed": _finish(checked.reason); return
	if _work.stop: _finish("stopped"); return
	if _work.mode == "healed" and checked.healing.full: _finish("complete"); return
	var now: int = c.calendar.query().timestamp
	var endpoint: int = now+mini(int(policy.segment_ms),Calendar.MAX-now)
	var next_hour: int = (_work.hours+1)*HOUR
	if next_hour <= Calendar.MAX-_work.start: endpoint = mini(endpoint,_work.start+next_hour)
	if _work.target >= 0: endpoint = mini(endpoint,_work.target)
	if checked.cutoff >= 0: endpoint = mini(endpoint,checked.cutoff)
	# A mod can shorten alert lifetime to less than one rest segment.
	# Deliver the last eligible minute before a later batch expires it.
	var p: Dictionary = policy.get("encounters",{})
	if p.get("enabled",false) and p.require_alert and _work.mode in p.modes:
		var site: Dictionary = c.world.nonmagical_context(scope)
		if not site.ok: _technical("guard"); return
		var last: int = c.sensing.alert_deadline(scope,site.visit)
		if last >= 0 and now < last*60000 and endpoint >= (last+1)*60000: endpoint = last*60000
	if endpoint <= now: _finish("clock-limit"); return
	_work.segment = {"session":scope,"owner":ID,"operation":_work.id+"-"+str(now-_work.start),"reason":"loiter" if _work.mode == "loiter" else "sleep","duration_ms":endpoint-now,"context":"dungeon-rest","start":now,"endpoint":endpoint}
	_work.phase = "segment"
	_segment_result()
func _segment_result() -> void:
	var c: RefCounted = _core.get_ref()
	if _work.stop and c.calendar.query().timestamp == _work.segment.start and not c.calendar.pending() and _work.segment_result.is_empty():
		_work.segment = {}; _finish("stopped"); return
	var result: Dictionary
	if not _work.segment_result.is_empty(): result = _work.segment_result
	elif c.calendar.pending():
		if c.calendar.scheduler.operation.failed: _technical("segment"); return
		result = c.calendar.continue_pending(self,c.calendar.scheduler.ticket())
	else: result = c.calendar.activity(self,_work.segment)
	if result.get("kind") == "pending-budget": return
	if not result.ok: _technical("segment"); return
	_work.segment_result = result.duplicate(true)
	# TIME retains the exact advance only until this consumer accepts it.
	if not c.calendar.release_activity(self,_work.segment).ok: _technical("segment"); return
	var start: int = _work.segment.start
	var end: int = c.calendar.query().timestamp
	_work.segment = {}; _work.segment_result = {}; _work.phase = "advancing"
	@warning_ignore("integer_division")
	var minute: int = end/60000
	if policy.has("encounters"):
		c.sensing.expire_alerts(scope,minute)
		@warning_ignore("integer_division")
		if c.world._state.area.kind=="dungeon" and result.kind != "interrupted" and minute > start/60000 and c.snapshot().status == "alive":
			_work.batch = {"session":scope,"activity":_work.id,"start":start,"end":end,"mode":_work.mode}
			_work.phase = "encounter"
			_settle_encounter()
			return
	_boundary(result.kind == "interrupted")

func encounter_current(owner: Object, batch: Dictionary) -> bool:
	var c: RefCounted = _core.get_ref()
	return _busy and current() and owner == c.enemies.ambient and _work.get("phase") == "encounter" and _work.batch == batch and c.calendar.query().timestamp == batch.end and c.snapshot().status == "alive"

func _settle_encounter() -> void:
	var result: Dictionary = _core.get_ref().enemies.ambient.settle(self,_work.batch)
	if not result.ok: _technical("encounter"); return
	_work.erase("batch")
	_work.phase = "advancing"
	if result.kind == "encounter": _finish("threat"); return
	if result.kind == "unverified": _finish("unverified"); return
	_boundary(false)

func _boundary(interrupted: bool) -> void:
	var c: RefCounted = _core.get_ref()
	var checked := query(_work.mode)
	if not checked.ok: _technical("boundary"); return
	if checked.kind != "allowed": _finish(checked.reason); return
	if interrupted: _finish("stopped" if _work.stop else "restricted"); return
	var elapsed: int = c.calendar.query().timestamp-_work.start
	if _work.mode != "loiter" and elapsed/HOUR > _work.hours:
		_work.tick = {"session":scope,"activity":_work.id,"actor":_work.actor,"mode":_work.mode,"hour":_work.hours+1,"start":_work.start,"endpoint":c.calendar.query().timestamp,"elapsed_ms":elapsed}
		_work.phase = "hour"; _settle_hour()
	else:
		if _work.mode == "loiter": _work.hours = elapsed/HOUR
		_after_boundary()
func _settle_hour() -> void:
	var c: RefCounted = _core.get_ref()
	if _work.tick_result.is_empty():
		var retained: Dictionary = c.actors.rest.reconcile_hour(self,_work.tick)
		if retained.ok: _work.tick_result = retained
	if _work.tick_result.is_empty():
		var checked := query(_work.mode)
		if not checked.ok: _technical("hour"); return
		if checked.kind != "allowed": _work.tick = {}; _finish(checked.reason); return
		var result: Dictionary = c.actors.rest.apply_hour(self,_work.tick,checked.recovery,environment())
		if not result.ok: _technical("hour"); return
		_work.tick_result = result
	if not c.actors.rest.release_hour(self,_work.tick).ok: _technical("hour"); return
	_work.hours += 1; _work.tick = {}; _work.tick_result = {}; _work.phase = "advancing"
	_after_boundary()
func _after_boundary() -> void:
	_notify("progress")
	var c: RefCounted = _core.get_ref()
	var checked := query(_work.mode)
	if not checked.ok: _technical("boundary"); return
	if checked.kind != "allowed": _finish(checked.reason); return
	if _work.stop: _finish("stopped")
	elif (_work.target >= 0 and c.calendar.query().timestamp >= _work.target) or (_work.mode == "healed" and checked.healing.full): _finish("complete")
func _finish(reason: String) -> void:
	if not active() or _work.phase == "ending": return
	_work.reason = reason; _work.phase = "ending"
	_work.terminal = "completed" if reason == "complete" else "stopped" if reason == "stopped" else "death" if reason == "dead" else "interrupted"
	var p := projection()
	var living: bool = reason != "dead"
	_work.actions = participants.end_actions(living and _work.mode != "loiter" and p.elapsed_ms > 0 and policy.checkpoint,living and _work.mode != "loiter" and p.completed_sleep_hours >= policy.reroll_hours)
	_settle_end()
func _settle_end() -> void:
	var c: RefCounted = _core.get_ref()
	if not c.quests.book.settle_one(c.calendar.committed_ms(scope)): return
	# Revalidate living state before each required end mutation.
	if c.actors.vital_projection(scope,_work.actor).get("zero_health",true):
		_work.reason = "dead"
		_work.terminal = "death"
		if _work.end_request.is_empty(): _work.action_cursor = _work.actions.size()
	if _work.action_cursor < _work.actions.size():
		var action: Dictionary = _work.actions[_work.action_cursor]
		if _work.end_request.is_empty():
			_work.end_request = projection(); _work.end_request.phase = "end"; _work.end_request.purpose = action.purpose
		if _work.end_result.is_empty():
			var called := participants.call_checked(action.id,"rest_end_outcome" if _work.uncertain else "rest_apply_end",_work.end_request)
			_work.uncertain = true
			if not called.ok: _technical("ending"); return
			var v: Dictionary = called.value
			if v.get("request") != _work.end_request or v.get("kind") not in ["completed","not-applied"]: _technical("ending"); return
			if v.kind == "not-applied":
				if v.get("retry_authorized") != true: _technical("ending"); return
				if _work.reason == "dead":
					_work.action_cursor = _work.actions.size(); _work.end_request = {}; _work.uncertain = false; return
				_work.uncertain = false; return
			_work.end_result = v
		var released := participants.call_checked(action.id,"rest_release_end",_work.end_request)
		if not released.ok or released.value.get("ok") != true: _technical("ending"); return
		_work.action_cursor += 1; _work.end_request = {}; _work.end_result = {}; _work.uncertain = false
		return # Bounded one action per update, no accumulated result list.
	_outcome = projection(); _outcome.phase = "settled"; _outcome.settled = true
	_work.clear()
	if _cover_hold != 0: c.gates.release(_cover_hold,"rest:covered"); _cover_hold = 0
	if _save_hold != 0: c.gates.release(_save_hold,"rest:settlement"); _save_hold = 0
	_notify("settled")
func _technical(phase: String) -> void:
	_work.retry_phase = phase; _work.phase = "failed"; _work.failure_reason = "unverified"
	_notify("recovery")
func retry() -> Dictionary:
	if _busy or not active() or _work.phase != "failed" or not current(): return fail()
	var retry_phase: String = _work.retry_phase
	_work.phase = "ending" if retry_phase == "ending" else "hour" if retry_phase == "hour" else "encounter" if retry_phase == "encounter" else "segment" if retry_phase == "segment" else "advancing"
	if retry_phase == "segment" and _core.get_ref().calendar.pending():
		var clock: RefCounted = _core.get_ref().calendar
		var result: Dictionary = clock.scheduler.recover(self,clock.scheduler.ticket())
		if not result.ok: _technical("segment"); return fail()
	elif retry_phase in ["guard","boundary"]:
		var checked := query(_work.mode)
		if not checked.ok: _technical(retry_phase); return fail()
		# Verification failure never silently resumes the activity.
		if checked.kind == "blocked": _finish(checked.reason)
		elif retry_phase == "boundary" and _work.mode != "loiter" and (_core.get_ref().calendar.query().timestamp-_work.start)/HOUR > _work.hours:
			_work.stop = true
			_work.tick = {"session":scope,"activity":_work.id,"actor":_work.actor,"mode":_work.mode,"hour":_work.hours+1,"start":_work.start,"endpoint":_core.get_ref().calendar.query().timestamp,"elapsed_ms":_core.get_ref().calendar.query().timestamp-_work.start}
			_work.phase = "hour"; _settle_hour()
		else: _finish("stopped")
	changed.emit()
	return {"ok":true}
func retire(session: String) -> void:
	if session != scope: return
	var c: RefCounted = _core.get_ref()
	if _hold != 0: c.gates.release(_hold,c.calendar.activity_hold_owner(ID))
	if _save_hold != 0: c.gates.release(_save_hold,"rest:settlement")
	if _cover_hold != 0: c.gates.release(_cover_hold,"rest:covered")
	_hold = 0; _save_hold = 0; _cover_hold = 0; _work.clear(); _outcome.clear(); policy.clear(); capabilities.clear()
	participants.retire(session); scope = ""; _content = -1

func dispose() -> void:
	retire(scope)
	for event: Signal in [changed,observed]:
		for connection: Dictionary in event.get_connections(): event.disconnect(connection.callable)
