extends RefCounted
## CHAR's current exhaustion obligation, handed off from a settled MAGIC intake.
## The original receipt is released; only the unfinished collapse remains here.
const Data = preload("res://scripts/data/resource_consequence_rules.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const ID := "resource-exhaustion"
const HOUR := 3600000
var _owner: WeakRef
var _episode := {}
var _lethal := {}
var _busy := false
var _recovering := false
var _hold := 0
var _policy := {}
var _content := -1
var faults := {} # Failure-only qualification; never a content success path.
signal changed
func _init(owner: RefCounted) -> void: _owner = weakref(owner)
func core() -> RefCounted: return _owner.get_ref()._core.get_ref()
func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"resource_consequence_recovery","reason":reason}
func service_binding() -> Dictionary:
	return {"role":"resource-exhaustion","owner":"CHAR","lifetime":"session","ready":true,"required":true,"provider":self,"vital_intake":ID,"calendar_activity":ID}
func _load() -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	if a.definitions == null: return fail("Published exhaustion policy unavailable.")
	if _content == a.definitions.content_ticket(): return {"ok":true}
	var read: Dictionary = a.definitions.query(Data.DOMAIN,"profiles","default")
	if not read.ok: return read
	_policy = read.record.value; _content = a.definitions.content_ticket()
	return {"ok":true}
func _source_current(owner: Object, request: Dictionary) -> bool:
	var c := core()
	if request.get("session") != c.snapshot().session: return false
	if owner == c.health_effects: return owner.resource_request_current(request)
	if owner == c.health_effects.periodic: return owner.resource_current(request)
	if owner == c.conditions: return owner.vital_operation_current(request)
	return false
func admit(owner: Object, request: Dictionary) -> Dictionary:
	if not _source_current(owner,request): return fail("Exact current resource request required.")
	var loaded := _load()
	if not loaded.ok: return loaded
	var view: Dictionary = _owner.get_ref().vital_projection(request.session,request.actor)
	if not view.ok: return view
	if request.pool == "fatigue" and request.action in ["damage","drain"] and request.amount >= view.current.fatigue and view.current.fatigue > 0 and request.actor != core().player_actor:
		return {"ok":true,"allowed":false,"reason":"unsupported-npc-fatigue-depletion"}
	return {"ok":true,"allowed":true}
func settle(owner: Object, request: Dictionary, result: Dictionary) -> Dictionary:
	if not _source_current(owner,request): return fail("Exact current resource consequence required.")
	if not result.get("transition_pending",false): return {"ok":true,"terminal":result.get("phase") == "dead","interrupted":false}
	if request.actor != core().player_actor: return fail("No NPC exhaustion behavior adapter is qualified.")
	var during_hour := _during_protected_hour()
	if _busy and not during_hour: return fail("Exhaustion admission is already running.")
	var a: RefCounted = _owner.get_ref()
	var receipt: Dictionary = a._actors.get(request.actor,{}).get("record",{}).get("vitals",{}).get("receipts",{}).get(request.caller,{}).get(request.operation,{})
	if receipt.get("request") != request or receipt.get("result") != result: return fail("Actual committed fatigue depletion required.")
	if _episode.is_empty():
		_episode = {"session":request.session,"actor":request.actor,"id":"collapse-"+Hash.digest([request.actor,request.caller,request.operation]),"source":request.attribution.duplicate(true),"source_request":request.duplicate(true),"phase":"classify","reason":"Exhaustion context is required.","hour":{},"elapsed_ms":0}
	elif _episode.get("source_request") != request:
		if _episode.actor != request.actor or _episode.session != request.session or _episode.has("source_request") or _episode.has("source_modifier"): return fail("The earlier exhaustion handoff is still outstanding.")
		# Recovery and a later genuine depletion can occur during the protected
		# hour. Its current episode absorbs the handoff without another hour.
		_episode.source_request = request.duplicate(true)
	if owner == core().conditions and not _episode.has("physical"):
		var parent: Dictionary = owner.physical_resource_handoff(request)
		if not parent.is_empty(): _episode["physical"] = parent
	if during_hour: return {"ok":true,"terminal":false,"interrupted":false}
	_busy = true
	var resolved := _classify()
	_busy = false
	if not resolved.ok: return resolved
	return {"ok":true,"terminal":core().snapshot().status == "dead","interrupted":_episode.get("phase") != "hour"}
func _classify() -> Dictionary:
	var c := core(); var a: RefCounted = _owner.get_ref()
	if _episode.phase == "classify":
		var loaded := _load()
		if not loaded.ok: return loaded
		if not is_instance_valid(c.placement): return fail("Current MOVE exhaustion context unavailable.")
		var water: Dictionary = c.placement.traversal_water_context()
		if not water.ok: return water
		var threat: Dictionary = c.sensing.exhaustion_threat(_episode.session,_episode.actor,_policy.threat)
		if not threat.ok: return threat
		var pose: Dictionary = c.placement.snapshot()
		var swimming: bool = pose.get("physical",{}).get("mode") == "swimming"
		var ready: Dictionary = a.activity.prepare()
		if not ready.ok: return ready
		var branch: String = a.activity._policy.recovery.outcomes["swimming" if swimming else "threat" if threat.blocked else "safe"]
		_episode.phase = "lethal" if branch == "lethal" else "hour-pending"
		_episode.reason = "Exhaustion requires normal lethal handling." if branch == "lethal" else "You collapse from exhaustion."
		if _hold == 0: _hold = c.gates.acquire(preload("res://scripts/time/calendar_clock.gd").activity_hold_owner(ID),_episode.session,["simulation","input","save"])
	if _episode.phase == "lethal":
		if _lethal.is_empty():
			var v: Dictionary = a.vital_projection(_episode.session,_episode.actor)
			if not v.ok: return v
			_lethal = {"schema":"vital-intake-v1","session":_episode.session,"actor":_episode.actor,"caller":ID,"operation":_episode.id,"content":v.content,"revision":v.revision,"action":"drain","pool":"health","unit":"points","amount":v.current.health,"attribution":_episode.source.duplicate(true)}
		var outcome: Dictionary = a.vital_intake(self,_lethal)
		if outcome.get("phase") not in ["dead","prevented"]: return fail("Exhaustion lethal prevention/death remains unfinished.")
		if outcome.phase == "prevented":
			var acknowledged: Dictionary = a.acknowledge_vital(self,_lethal)
			if not acknowledged.ok: return acknowledged
		var released: Dictionary = a.release_vital(self,_lethal)
		if not released.ok: return released
		_lethal.clear()
		_episode.phase = "dead" if outcome.phase == "dead" else "incapacitated"
		_episode.reason = "Confirmed death." if outcome.phase == "dead" else "Death was prevented; fatigue remains exhausted."
	changed.emit()
	return {"ok":true}
func vital_operation_current(request: Dictionary) -> bool: return _busy and not _lethal.is_empty() and request == _lethal and _episode.get("phase") == "lethal"
func handed(request: Dictionary) -> bool:
	return not _episode.is_empty() and _episode.get("source_request") == request and _episode.phase != "classify"
func release_source(request: Dictionary) -> void:
	if handed(request):
		_episode.erase("source_request")
		if _episode.phase == "dead": _clear()
## A signed source may deplete fatigue by reducing its derived maximum. Its
## exact published CHAR replacement proves the transition; no vital is replayed.
func settle_modifiers(owner: Object, request: Dictionary) -> Dictionary:
	var c := core(); var a: RefCounted = _owner.get_ref()
	var pending: Dictionary = a.magic_modifiers._pending
	if owner != c.timed_effects or not owner.modifier_request_current(request) or pending.get("request") != request or not pending.get("published",false): return fail("Exact published modifier replacement required.")
	var transition := {}
	for event: Dictionary in pending.events:
		if event.pool == "fatigue" and event.pending: transition = event; break
	if transition.is_empty(): return {"ok":true}
	if request.actor != c.player_actor: return fail("NPC source-induced fatigue depletion requires a qualified behavior adapter.")
	var during_hour := _during_protected_hour()
	if _busy and not during_hour: return fail("Exhaustion admission is already running.")
	var context: Dictionary = owner.modifier_consequence_context(request)
	if not context.ok: return context
	if _episode.is_empty():
		var operation: String = str(owner._change.get("operation","source-reconciliation"))
		_episode = {"session":request.session,"actor":request.actor,"id":"collapse-"+Hash.digest([request.actor,operation,request.projection.revision]),"source":context.attribution.duplicate(true),"source_modifier":request.duplicate(true),"transition":transition.transition,"phase":"classify","reason":"Exhaustion context is required.","hour":{},"elapsed_ms":0}
	elif _episode.get("source_modifier") != request:
		if _episode.actor != request.actor or _episode.session != request.session or _episode.has("source_request") or _episode.has("source_modifier"): return fail("The earlier exhaustion handoff is still outstanding.")
		_episode.source_modifier = request.duplicate(true); _episode.transition = transition.transition
	if not context.physical.is_empty() and not _episode.has("physical"): _episode["physical"] = context.physical.duplicate(true)
	if during_hour: return {"ok":true,"terminal":false,"interrupted":false}
	_busy = true
	var result := _classify()
	_busy = false
	return result if not result.ok else {"ok":true,"terminal":c.snapshot().status == "dead","interrupted":_episode.get("phase") != "hour"}
func _during_protected_hour() -> bool:
	var c := core()
	return _busy and _episode.get("phase") == "hour" and c.calendar.pending() and c.calendar.scheduler.operation.owner.get_ref() == self
func release_modifiers(owner: Object, request: Dictionary) -> Dictionary:
	var c := core(); var a: RefCounted = _owner.get_ref()
	if owner != c.timed_effects or not owner.modifier_request_current(request): return fail("Exact fulfilled modifier replacement required.")
	if _episode.get("source_modifier") != request: return {"ok":true}
	if _episode.phase == "classify": return fail("The source-induced exhaustion handoff is unfinished.")
	var record: Dictionary = a._actors.get(request.actor,{}).get("record",{})
	var events: Dictionary = record.get("vitals",{}).get("transitions",{})
	var event: Dictionary = events.get(_episode.transition,{})
	if not event.is_empty():
		if event.pool != "fatigue" or event.context.get("kind") != "magic-source-reconciliation": return fail("The source-induced fatigue transition differs.")
		events.erase(_episode.transition); record.vitals.pending_count -= 1
	_episode.erase("source_modifier"); _episode.erase("transition")
	a._sync_vital_hold(request.actor)
	if _episode.phase == "dead": _clear()
	return {"ok":true}
func active() -> bool: return not _episode.is_empty()
## Only this already-admitted physical component can finish through our own
## collapse hold. New attacks and independent suspension remain blocked.
func physical_continuation(owner: Object, scope: String, operation: String, component: String, actor: String) -> bool:
	var parent: Dictionary = _episode.get("physical",{})
	return owner == core().physical and _episode.get("phase") in ["hour-pending","incapacitated"] and not parent.is_empty() and parent.session == scope and parent.operation == operation and parent.component == component and parent.target == actor
func physical_holds(owner: Object, scope: String, operation: String, component: String, actor: String) -> Dictionary:
	return {"activity":_hold,"vital":_owner.get_ref()._vital_holds.get(actor,0)} if physical_continuation(owner,scope,operation,component,actor) else {}
func release_physical(owner: Object, scope: String, operation: String) -> void:
	if owner == core().physical and _episode.get("physical",{}).get("session") == scope and _episode.physical.operation == operation: _episode.erase("physical")
func owns_calendar() -> bool: return _episode.get("phase") == "hour" and not _episode.get("hour",{}).is_empty()
func capture_ready() -> bool: return not active() and _lethal.is_empty() and not _busy
func projection() -> Dictionary:
	return {} if _episode.is_empty() else {"session":_episode.session,"actor":_episode.actor,"phase":_episode.phase,"reason":_episode.reason,"elapsed_ms":_episode.elapsed_ms}
func calendar_activity_current(request: Dictionary) -> bool:
	return not _episode.is_empty() and request == _episode.hour and request.session == core().snapshot().session and _episode.phase == "hour"
func calendar_release_current(request: Dictionary) -> bool: return calendar_activity_current(request)
func progress() -> Dictionary:
	if _busy: return fail("Exhaustion progression is already running.")
	if not active(): return {"ok":true}
	var c := core(); var a: RefCounted = _owner.get_ref()
	if c.snapshot().session != _episode.session: return fail("Exhaustion scope retired.")
	if c.snapshot().status == "dead": _clear(); return {"ok":true,"terminal":true}
	if _episode.has("source_request") or _episode.has("source_modifier") or _episode.has("physical") or c.busy(): return {"ok":true,"pending":true}
	if _episode.phase == "incapacitated":
		var v: Dictionary = a.vital_projection(_episode.session,_episode.actor)
		if not v.ok: return v
		if v.current.fatigue > 0: _clear(); return {"ok":true}
		return {"ok":true,"pending":true,"incapacitated":true}
	if _episode.phase not in ["hour-pending","hour","recovery"]: return fail(_episode.reason)
	_busy = true
	var result := _progress_hour()
	_busy = false
	return result
func _progress_hour() -> Dictionary:
	var c := core(); var a: RefCounted = _owner.get_ref()
	if _episode.phase == "hour-pending":
		if c.calendar.pending(): return {"ok":true,"pending":true}
		_episode.hour = {"session":_episode.session,"owner":ID,"operation":_episode.id,"reason":"exhaustion","duration_ms":HOUR}
		_episode.phase = "hour"
	if _episode.phase == "hour":
		var suspension: Dictionary = c.calendar.activity_suspension(self,_episode.hour)
		if not suspension.ok: return suspension
		if suspension.suspended: return {"ok":true,"pending":true}
		var scope: String = _episode.session
		var outcome: Dictionary = c.calendar.continue_pending(self,c.calendar.scheduler.ticket()) if c.calendar.pending() else c.calendar.activity(self,_episode.hour)
		if _episode.get("session") != scope or c.snapshot().session != scope: return fail("The collapse scope retired during required time delivery.")
		if not outcome.ok: return outcome
		_episode.elapsed_ms = outcome.get("actual_ms",0)
		if outcome.get("kind") == "pending-budget": return {"ok":true,"pending":true}
		if outcome.get("kind") not in ["completed","interrupted"]: return fail("Exhaustion hour requires chronological settlement.")
		var released: Dictionary = c.calendar.release_activity(self,_episode.hour)
		if not released.ok: return released
		_episode.erase("hour") # The requester consumed this advance; no completed receipt survives incapacity.
		if c.snapshot().status == "dead": _clear(); return {"ok":true,"terminal":true}
		if outcome.kind != "completed" or int(_episode.elapsed_ms) != HOUR:
			_episode.phase = "incapacitated"; _episode.reason = "Collapse was interrupted before a complete recovery hour."
			changed.emit(); return {"ok":true,"pending":true}
		_episode.phase = "recovery"
	if _episode.phase == "recovery":
		var site: Dictionary = c.world.nonmagical_context(_episode.session)
		if not site.ok or c.rest.policy.is_empty(): return fail("Current recovery environment/providers unavailable.")
		var packet := {"session":_episode.session,"actor":_episode.actor,"activity":_episode.id,"mode":"hours","timestamp":c.calendar.query().timestamp,"phase":"continue","content":a.definitions.content_ticket(),"site":site}
		var guards: Dictionary = c.rest.participants.guards(packet,c.rest.policy)
		if not guards.ok: return guards
		var context: Dictionary = a.rest.context(_episode.session,_episode.actor,guards.recovery,_policy.environment)
		if not context.ok: return context
		_recovering = true
		var recovered: Dictionary = a.complete_resource_collapse(self,_episode.actor,context)
		_recovering = false
		if not recovered.ok: return recovered
		if a._actors[_episode.actor].record.current.fatigue > 0:
			_clear()
		else:
			_episode.phase = "incapacitated"; _episode.reason = "Exhaustion remains after the completed recovery hour."
			changed.emit()
	return {"ok":true,"pending":active()}
func recovery_current(actor: String) -> bool: return _busy and _recovering and _episode.get("phase") == "recovery" and _episode.get("actor") == actor
func _clear() -> void:
	var c := core()
	_episode.clear(); _lethal.clear()
	if _hold != 0: c.gates.release(_hold,preload("res://scripts/time/calendar_clock.gd").activity_hold_owner(ID)); _hold = 0
	changed.emit()
func retire(scope: String) -> void:
	if _episode.get("session") == scope: _clear()
