extends RefCounted
## Sole TIME timestamp writer; due_work retains chronological settlement.
signal committed(outcome: Dictionary)
signal settled(outcome: Dictionary)
const Calendar = preload("res://scripts/time/calendar.gd")
const Policy = preload("res://scripts/data/calendar_policy.gd")
const FRACTION_SCALE := 1000000000000 # ns input × rate millionths -> game ms.
var definitions: RefCounted
var _core: WeakRef
var _scope := ""
var _policy: Dictionary = {}
var _timestamp := 0
var _fraction := 0
var _receipts: Dictionary = {}
var _ordinary_receipts: Dictionary = {} # interval -> packed immutable numeric receipt.
var _ordinary_closed := 0 # Delivered cursor; no historical set.
var _busy := false
var _ordinary: WeakRef
var _activities: Dictionary = {}
var _required_work := false
var _compatibility := ""
var scheduler: RefCounted
var _settlement_hold := 0
const SETTLEMENT_OWNER := "time:settlement"
var _scheduled_receipts: Dictionary = {}
var _content_ticket := -1
var _definitions_id := 0
var _restored := false
var _continuous_effects := false # Qualified built-in timed owner, not arbitrary due owners.
var _notification := {} # Only while synchronous committed listeners consume it.
var _fresh_origin := 0 # Absolute calendar ms; fresh activity uses elapsed ms.

static func compatibility(policy: Dictionary) -> String:
	var weekday: Dictionary = policy.weekday
	var seasons: Dictionary = policy.seasons
	return JSON.stringify(["fixed-360-millisecond-v1",weekday.rule,weekday.get("anchor_day",0),weekday.get("index",0),seasons.winter,seasons.spring,seasons.summer,seasons.fall]).sha256_text()

static func activity_hold_owner(id: String) -> String:
	# Valid activity IDs cannot contain ':'. This namespace cannot alias CORE
	# focus/shutdown/operation or UI window owners, even for an ID like "focus".
	return "time-activity:"+id

func _init(core: RefCounted) -> void:
	_core = weakref(core)
	scheduler = preload("res://scripts/time/due_work.gd").new(self)

func _failure(reason: String, kind := "rejected") -> Dictionary:
	return {"ok":false,"kind":kind,"reason":reason,"scheduler_ready":false}

func _resolved_policy() -> Dictionary:
	if definitions == null: return _failure("Resolved DATA unavailable.")
	var resolved: Dictionary = definitions.query(Policy.DOMAIN,"policy","world")
	if not resolved.ok: return resolved
	var error := Policy.reason(resolved.record.value)
	if not error.is_empty(): return _failure(error)
	return {"ok":true,"policy":Policy.normalized(resolved.record.value)}

## LOC prepares fresh exterior art before replacement. Read the candidate's
## date without publishing a clock or consulting a departing character.
func opening_context(ticket: Dictionary, registry: RefCounted, content: int) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if core == null or ticket.is_empty() or core.ticket() != ticket or core.snapshot().phase != "preflight" or core.last_intent.get("mode") != "new":
		return _failure("Current New Game preflight required.")
	if registry == null or registry != definitions or registry.content_ticket() != content:
		return _failure("Opening calendar publication changed.")
	var resolved := _resolved_policy()
	if not resolved.ok: return resolved
	var policy: Dictionary = resolved.policy
	return {"ok":true,"calendar":Calendar.context(Calendar.encode(policy.opening).timestamp,policy)}

func preflight(mode: String, restored: Variant) -> Dictionary:
	var resolved := _resolved_policy()
	if not resolved.ok: return resolved
	var compatible := compatibility(resolved.policy)
	return validate_snapshot(restored,compatible) if mode == "load" else {"ok":mode == "new"}

func initialize(ticket: Dictionary, mode: String, restored: Variant = null) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if _busy or core == null or core.ticket() != ticket or core.snapshot().phase != "baseline" or core.gates.simulation(): return _failure("Current gated baseline ticket required.")
	if definitions == null: return _failure("Resolved DATA calendar unavailable.")
	var resolved := _resolved_policy()
	if not resolved.ok: return resolved
	var candidate: Dictionary = resolved.policy
	var compatible := compatibility(candidate)
	var timestamp: int = Calendar.encode(candidate.opening).timestamp
	var fraction := 0
	if mode == "load":
		var checked := validate_snapshot(restored,compatible)
		if not checked.ok: return checked
		timestamp = restored.timestamp
		fraction = restored.fraction
	elif mode != "new": return _failure("Unsupported initialization mode.")
	# Publish only after complete candidate validation. Start-only/rate changes
	# never rewrite restored instants or absolute deadlines.
	_scope = ticket.scope
	_policy = candidate
	_compatibility = compatible
	_content_ticket = definitions.content_ticket()
	_definitions_id = definitions.get_instance_id()
	_restored = mode == "load"
	_timestamp = timestamp
	_fresh_origin = timestamp
	_fraction = fraction
	_receipts.clear()
	_ordinary_receipts.clear()
	_ordinary_closed = 0
	_activities.clear()
	scheduler.retire()
	_scheduled_receipts.clear()
	_required_work = false
	return {"ok":true,"timestamp":_timestamp,"elapsed_origin":_timestamp,"fraction":_fraction,"scheduler_ready":false}

## CHAR activity is an elapsed microsecond domain, separate from the absolute
## year-based calendar. Supplying calendar-epoch ms here would overflow its
## bounded exact-integer activity representation at the stock opening date.
## Native restore retains the saved CHAR/MOVE clocks and never uses this route.
func fresh_actor_clock(ticket: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if core == null or _restored or _scope != ticket.get("scope") or core.ticket() != ticket or core.snapshot().phase != "baseline" or core.last_intent.get("mode") != "new" or core.gates.simulation(): return _failure("Exact fresh baseline TIME clock required.")
	return {"ok":true,"clock":{"unit":"game-millisecond","provider":"time-session-elapsed-v1","instant":_timestamp-_fresh_origin}}

func bind_ordinary(owner: RefCounted) -> bool:
	if _ordinary != null and is_instance_valid(_ordinary.get_ref()) and _ordinary.get_ref() != owner: return false
	_ordinary = weakref(owner)
	return true

func bind_activities(services: Array) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if core == null or core.snapshot().session != _scope or not core.busy() or core.snapshot().phase != "initializing": return _failure("CORE initializing binding boundary required.")
	var bindings := {}
	var required := false
	for service: Dictionary in services:
		if service.has("calendar_due_work"):
			if typeof(service.calendar_due_work) != TYPE_BOOL: return _failure("Explicit due-work requirement must be boolean.")
			required = required or service.calendar_due_work
		if not service.has("calendar_activity"): continue
		var id: Variant = service.calendar_activity
		var owner: Variant = service.get("provider")
		if not id is String or not preload("res://scripts/mod/package_library.gd").valid_id(id) or bindings.has(id) or not is_instance_valid(owner) or not owner.has_method("calendar_activity_current") or service.get("lifetime") != "session" or service.get("ready") != true: return _failure("Current declared calendar activity provider required.")
		if id=="sentence" and service.get("owner")!="LAW": return _failure("Sentence requires LAW.")
		bindings[id] = weakref(owner)
	_activities = bindings
	_required_work = required
	var declared: Array = services.filter(func(service): return service.get("calendar_due_work",false))
	_continuous_effects = declared.size()==1 and declared[0].get("provider")==core.timed_effects and declared[0].get("calendar_schedule")==core.timed_effects.service_binding().calendar_schedule and core.quests.book.session==_scope
	if not declared.is_empty() and declared.all(func(service): return service.has("calendar_schedule")):
		if _restored and not _continuous_effects: return _failure("Scheduler owner capture/restore is not qualified; a clock-only snapshot cannot reconstruct enabled due owners.")
		for service: Dictionary in services:
			if not _continuous_effects and service.get("actor_activity") is Dictionary and "motion" in service.actor_activity.get("roles",[]): return _failure("Native TIME/MOVE/CHAR partial-interval reconciliation is not qualified for scheduler profiles.")
		var scheduled: Dictionary = scheduler.bind(services)
		if not scheduled.ok: return scheduled
	return {"ok":true,"scheduler_ready":false}

func query() -> Dictionary:
	if _scope.is_empty(): return _failure("No calendar session.")
	var result := {"ok":true,"session":_scope,"timestamp":_timestamp,"fraction":_fraction,"fraction_scale":FRACTION_SCALE,"calendar":Calendar.context(_timestamp,_policy),"rate_units":_policy.rate_units,"rate_scale":Policy.RATE_SCALE,"scheduler_ready":not scheduler.bindings.is_empty(),"settled":not scheduler.active()}
	result.make_read_only()
	return result

func regional_holidays(region: Variant, timestamp: Variant) -> Dictionary:
	return preload("res://scripts/rule/regional_holidays.gd").query(definitions,region,timestamp)

func capture_snapshot() -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if _busy or ((_required_work or not scheduler.bindings.is_empty()) and not _continuous_effects) or scheduler.active() or (_continuous_effects and not core.timed_effects.capture_ready()) or not _current() or core == null or _scope.is_empty() or core.snapshot().session != _scope or not core.gates.safe or core.gates.simulation() or core.gates.blocked("save") or core.busy(): return _failure("Settled supported owner save boundary required.")
	return {"ok":true,"state":{"schema":"calendar-clock-state-v1","timestamp":_timestamp,"fraction":_fraction,"fraction_scale":FRACTION_SCALE,"compatibility":_compatibility,"rate_units":_policy.rate_units,"settled":true}}

## JSON transport keeps TIME's full signed-64 nonnegative timestamp domain.
## Other fields already fit the participant's exact JSON integer domain.
static func encode_snapshot(state: Dictionary) -> Dictionary:
	var payload := state.duplicate(true)
	payload["schema"] = "calendar-clock-json-v1"
	payload["timestamp"] = str(state.timestamp)
	return payload

func capture_payload() -> Dictionary:
	var captured := capture_snapshot()
	return {"ok":true,"payload":encode_snapshot(captured.state)} if captured.ok else captured

static func decode_payload(payload: Dictionary, compatible: String) -> Dictionary:
	if payload.get("schema") != "calendar-clock-json-v1" or not payload.get("timestamp") is String: return {"ok":false,"kind":"unsupported_time_schema"}
	var timestamp: String = payload.timestamp
	if timestamp.is_empty() or timestamp.length() > 19 or (timestamp.length() > 1 and timestamp[0] == "0") or (timestamp.length() == 19 and timestamp > "9223372036854775807"): return {"ok":false,"kind":"invalid_time_timestamp"}
	for digit in timestamp:
		if digit not in "0123456789": return {"ok":false,"kind":"invalid_time_timestamp"}
	var state := payload.duplicate(true)
	state["schema"] = "calendar-clock-state-v1"
	state["timestamp"] = int(timestamp)
	var checked := validate_snapshot(state,compatible)
	return {"ok":true,"state":state} if checked.ok else {"ok":false,"kind":"invalid_time_payload","reason":checked.get("reason","")}

static func validate_payload(payload: Dictionary, compatible: String) -> Dictionary:
	var checked := decode_payload(payload,compatible)
	return {"ok":true} if checked.ok else checked

static func validate_snapshot(value: Variant, compatible: String) -> Dictionary:
	if not value is Dictionary or value.size() != 7 or value.get("schema") != "calendar-clock-state-v1" or value.get("fraction_scale") != FRACTION_SCALE or typeof(value.get("fraction_scale")) != TYPE_INT or value.get("settled") != true or typeof(value.get("settled")) != TYPE_BOOL: return {"ok":false,"reason":"Unsupported complete settled clock snapshot required."}
	if not Calendar.integer(value.get("timestamp"),0,Calendar.MAX) or not Calendar.integer(value.get("fraction"),0,FRACTION_SCALE-1) or not Calendar.integer(value.get("rate_units"),1,1000000000000) or value.get("compatibility") != compatible: return {"ok":false,"reason":"Malformed or incompatible clock snapshot."}
	return {"ok":true}

func _current() -> bool:
	var core: RefCounted = _core.get_ref()
	return core != null and definitions != null and definitions.get_instance_id() == _definitions_id and definitions.content_ticket() == _content_ticket and not _scope.is_empty() and core.snapshot().session == _scope and (core.snapshot().ready or (core.snapshot().status == "dead" and scheduler.active())) and core.gates.safe and not core.busy()

func committing() -> bool:
	return _busy

## Narrow read for owner checks during dispatch, custody commit and hydration.
func committed_ms(scope: String) -> int:
	return _timestamp if not scope.is_empty() and scope == _scope else -1

func ordinary(owner: RefCounted, request: Dictionary) -> Dictionary:
	if not _current() or _ordinary == null or _ordinary.get_ref() != owner: return _failure("Stale ordinary scope/provider.")
	if _busy: return _failure("Clock commitment in progress.","busy")
	if request.size() != 5 or request.get("session") != _scope or not Calendar.integer(request.get("interval"),1,Calendar.MAX) or not Calendar.integer(request.get("elapsed_ns"),0,Calendar.MAX) or not Calendar.integer(request.get("eligibility"),0,Calendar.MAX) or not Calendar.integer(request.get("provider"),1,Calendar.MAX): return _failure("Current integer elapsed interval required.")
	var core: RefCounted = _core.get_ref()
	if not core.calendar_source_current(request.provider): return _failure("Retired ordinary provider generation.")
	var key := "ordinary:"+str(request.interval)
	if request.interval <= _ordinary_closed: return _failure("Ordinary interval already released.")
	if _scheduled_receipts.has(key): return _scheduled_retry(key,request)
	if scheduler.active(): return scheduler.progress(key,request)
	if _ordinary_receipts.has(request.interval):
		var retained: PackedInt64Array = _ordinary_receipts[request.interval]
		if request.elapsed_ns != retained[0] or request.eligibility != retained[1] or request.provider != retained[2]: return _failure("Identity reused with changed intent.")
		return _outcome(retained[3],retained[4],retained[5],"eligible-simulation",str(request.interval),retained[0],retained[4]-retained[3])
	if not core.calendar_interval_current(request): return _failure("Obsolete interval or eligibility generation.")
	if not core.gates.simulation(): return _failure("Ordinary progression suspended.")
	if _required_work and scheduler.bindings.is_empty(): return _failure("Required due-work scheduler unavailable.","deferred")
	var scaled := product(request.elapsed_ns,_policy.rate_units,_fraction)
	if not scaled.ok or scaled.whole > Calendar.MAX-_timestamp: return _failure("Calendar endpoint overflow.")
	if _continuous_effects:
		var boundary: Dictionary = core.timed_effects.before_time(_timestamp+scaled.whole)
		if not boundary.ok: return boundary
		# Cleanup or MOVE settlement can notify external consumers. Revalidate the
		# exact interval after those callbacks, including on the no-due fast path.
		if not _current() or not core.calendar_source_current(request.provider) or not core.calendar_interval_current(request): return _failure("Ordinary scope or eligibility changed during effect preparation.")
		var due: Dictionary = core.timed_effects.calendar_next_due({"endpoint":_timestamp+scaled.whole,"reason":"eligible-simulation"})
		if due.kind == "none":
			# The direct commit already resolves an exact endpoint before
			# notifying consumers. Only an earlier boundary needs a split.
			if core.climate.next_change(_timestamp)>=_timestamp+scaled.whole:
				return _commit(key,request,scaled.whole,scaled.fraction,"eligible-simulation")
			return scheduler.begin(key,request,scaled.whole,scaled.fraction,"eligible-simulation",owner,true)
	if not scheduler.bindings.is_empty() and scaled.whole > 0: return scheduler.begin(key,request,scaled.whole,scaled.fraction,"eligible-simulation",owner)
	return _commit(key,request,scaled.whole,scaled.fraction,"eligible-simulation")

func activity(owner: RefCounted, request: Dictionary) -> Dictionary:
	if not _current(): return _failure("Stale activity session.")
	if _busy: return _failure("Clock is owned by another commitment.","busy")
	var expected_fields := 5+(1 if request.has("context") else 0)+(2 if request.has("start") or request.has("endpoint") else 0)
	if request.size() != expected_fields or (request.has("context") and (not request.context is String or not preload("res://scripts/mod/package_library.gd").valid_id(request.context))) or request.get("session") != _scope or not request.get("owner") is String or not request.get("operation") is String or request.operation.is_empty() or request.operation.length() > 160 or not request.get("reason") is String or request.reason.is_empty() or request.reason.length() > 160 or not Calendar.integer(request.get("duration_ms"),1,Calendar.MAX): return _failure("Complete explicit activity request required.")
	if request.has("start") or request.has("endpoint"):
		if not Calendar.integer(request.get("start"),0,Calendar.MAX) or not Calendar.integer(request.get("endpoint"),0,Calendar.MAX) or request.endpoint <= request.start or request.endpoint-request.start != request.duration_ms: return _failure("Checked forward native endpoints required.")
	var binding: WeakRef = _activities.get(request.owner)
	if binding == null or binding.get_ref() != owner: return _failure("Undeclared activity owner.")
	if request.reason=="sentence":
		var law: WeakRef = _core.get_ref().factions._law
		if request.owner!="sentence" or law==null or law.get_ref()!=owner: return _failure("Unqualified sentence exemption.")
	var key: String = "activity:"+request.owner+":"+request.operation
	if _scheduled_receipts.has(key): return _scheduled_retry(key,request)
	if scheduler.active(): return scheduler.progress(key,request)
	if _receipts.has(key): return _retry(key,request)
	if request.has("start") and request.start != _timestamp: return _failure("Native request start is not the current committed endpoint.")
	var core: RefCounted = _core.get_ref()
	if is_instance_valid(core.placement) and is_instance_valid(core.placement.assembly) and core.placement.assembly.has_method("mechanism_owner"):
		var mechanisms: Node = core.placement.assembly.mechanism_owner()
		if mechanisms != null and not mechanisms.time_skip_status().ok: return _failure(mechanisms.time_skip_status().reason)
	if _activity_blocked(request): return _failure("Independent suspension blocks activity.")
	if _required_work and scheduler.bindings.is_empty(): return _failure("Required due-work scheduler unavailable.","deferred")
	if request.duration_ms > Calendar.MAX-_timestamp: return _failure("Calendar endpoint overflow.")
	var captured := request.duplicate(true)
	if _continuous_effects:
		var boundary: Dictionary = core.timed_effects.before_activity(request.duration_ms)
		if not boundary.ok: return boundary
	_busy = true
	var monitor := preload("res://scripts/rule/formula_error_monitor.gd").new()
	OS.add_logger(monitor)
	var valid: Variant = owner.call("calendar_activity_current",request.duplicate(true))
	OS.remove_logger(monitor)
	_busy = false
	if not monitor.errors.is_empty(): return _failure("Activity authorization callback failed.")
	if request != captured or typeof(valid) != TYPE_BOOL or not valid or not _current() or _activity_blocked(captured) or binding.get_ref() != owner: return _failure("Activity authorization expired.")
	if not scheduler.bindings.is_empty(): return scheduler.begin(key,request,request.duration_ms,_fraction,request.reason,owner)
	return _commit(key,request,request.duration_ms,_fraction,request.reason)

func pending() -> bool:
	return scheduler.active()

## Read-only proof for consumers of CORE's accounted ordinary simulation interval.
## Minting an interval is not proof that its game-time commitment completed.
func ordinary_interval_settled(request: Dictionary) -> bool:
	if request.size() != 5 or request.get("session") != _scope or not Calendar.integer(request.get("interval"),1,Calendar.MAX) or scheduler.active() or _busy: return false
	if not _ordinary_receipts.has(request.interval): return false
	var retained: PackedInt64Array = _ordinary_receipts[request.interval]
	return request.get("elapsed_ns") == retained[0] and request.get("eligibility") == retained[1] and request.get("provider") == retained[2]

## Reauthorize only the fully consumed ordinary interval after the built-in
## timed-effect hold. No arbitrary scheduler/partial MOVE course uses this.
func continuous_continuation(owner: Object, packet: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if not _continuous_effects or owner != c or packet != c._calendar_current or scheduler.active() or not c.gates.simulation() or not _ordinary_receipts.has(packet.get("interval")): return _failure("Exact completed continuous-expiry interval required.")
	var key := "ordinary:"+str(packet.interval)
	if not _scheduled_receipts.get(key) is PackedInt64Array or _scheduled_receipts[key][0] != 0: return _failure("Only a fully completed expiry interval can continue.")
	var next: Dictionary = packet.duplicate(true)
	next.eligibility = c._calendar_eligibility
	var receipt: PackedInt64Array = _ordinary_receipts[packet.interval]
	receipt[1] = next.eligibility; _ordinary_receipts[packet.interval] = receipt
	return {"ok":true,"packet":next}

func continue_pending(owner: Object, ticket: Dictionary) -> Dictionary:
	if _busy: return _failure("Clock callback reentrancy.","busy")
	return scheduler.process(owner,ticket)

func _scheduled_retry(key: String, request: Dictionary) -> Dictionary:
	if _scheduled_receipts[key] is PackedInt64Array:
		var metadata: PackedInt64Array = _scheduled_receipts[key]
		var retained: PackedInt64Array = _ordinary_receipts[request.interval]
		if request.elapsed_ns != retained[0] or request.eligibility != retained[1] or request.provider != retained[2]: return _failure("Identity reused with changed intent.")
		return {"ok":true,"kind":"completed" if metadata[0] == 0 else "interrupted","reason":"","session":_scope,"operation":str(request.interval),"old":retained[3],"new":retained[4],"requested_endpoint":retained[3]+metadata[1],"requested_ms":metadata[1],"actual_ms":retained[4]-retained[3],"remaining_ms":metadata[2],"eligible_ns":retained[0],"fraction":retained[5],"target_fraction":metadata[3],"scheduler_ready":true,"required_due_work":true,"settled":true,"continuation":{"session":_scope,"operation":metadata[4],"pass":metadata[5]},"outstanding":metadata[6],"segment":metadata[7],"planning_remaining":0,"reconciliation_required":false,"tail":"consumed" if metadata[0] == 0 else "discarded"}
	return _scheduled_receipts[key].result.duplicate(true) if _scheduled_receipts[key].request == request else _failure("Identity reused with changed intent.")

## Preserve delivered controls across a pure weather split. The ordinary
## gate still blocks new actions, saves and simulation until settlement.
func weather_split(scope: String, channel: String) -> bool:
	if scope!=_scope or not scheduler.operation.get("weather_only",false): return false
	return not _core.get_ref().gates.blocked_except(channel,SETTLEMENT_OWNER,scope)

func _scheduler_hold(acquire: bool) -> void:
	var core: RefCounted = _core.get_ref()
	if acquire:
		_settlement_hold = core.gates.acquire(SETTLEMENT_OWNER,_scope,["simulation","input","save"])
	elif _settlement_hold != 0:
		core.gates.release(_settlement_hold,SETTLEMENT_OWNER)
		_settlement_hold = 0

func _scheduler_can_advance(request: Dictionary) -> bool:
	if not _current(): return false
	var owners: Array = [SETTLEMENT_OWNER]
	if request.has("owner"): owners.append(activity_hold_owner(request.owner))
	var exact := {}
	exact[SETTLEMENT_OWNER] = _settlement_hold
	var protected_holds := _protected_activity_holds(request)
	for id: String in protected_holds:
		owners.append(id); exact[id] = protected_holds[id]
	return not _core.get_ref().gates.blocked_except_scoped("simulation",owners,_scope,exact)

## The built-in collapse may progress under the depleted actor's exact CHAR
## gate. Other actor, pause, focus, shutdown and recovery holds remain binding.
func _protected_activity_holds(request: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if request.get("owner") != "resource-exhaustion" or not c.resource_consequences.calendar_activity_current(request): return {}
	var token: int = int(c.actors._vital_holds.get(c.player_actor,0))
	return {"CHAR:vitals:"+c.player_actor:token} if token > 0 else {}
func _activity_blocked(request: Dictionary) -> bool:
	var extra := _protected_activity_holds(request)
	var owners: Array = [activity_hold_owner(request.owner)]+extra.keys()
	return _core.get_ref().gates.blocked_except_scoped("simulation",owners,_scope,extra)

## Read-only suspension projection for an already admitted activity. A pause
## during a budgeted protected hour retains its uncommitted tail; it does not
## authorize another owner or turn ordinary focus loss into an interruption.
func activity_suspension(owner: Object, request: Dictionary) -> Dictionary:
	var binding: WeakRef = _activities.get(request.get("owner",""))
	if binding == null or binding.get_ref() != owner or request.get("session") != _scope or not _current() or not owner.calendar_activity_current(request): return _failure("Exact current activity suspension query required.")
	var extra := _protected_activity_holds(request)
	var owners: Array = [activity_hold_owner(request.owner)]+extra.keys()
	if scheduler.active():
		if scheduler.operation.owner.get_ref() != owner or scheduler.operation.request != request: return {"ok":true,"suspended":true}
		owners.append(SETTLEMENT_OWNER); extra[SETTLEMENT_OWNER] = _settlement_hold
	return {"ok":true,"suspended":_core.get_ref().gates.blocked_except_scoped("simulation",owners,_scope,extra)}

func _scheduler_authorize_segment(operation: Dictionary) -> bool:
	var request: Dictionary = operation.request
	var owner: Object = operation.owner.get_ref()
	if owner == null or not _current(): return false
	if request.has("elapsed_ns"):
		return _ordinary != null and _ordinary.get_ref() == owner and _core.get_ref().calendar_source_current(request.provider)
	var binding: WeakRef = _activities.get(request.owner)
	if binding == null or binding.get_ref() != owner: return false
	var monitor := preload("res://scripts/rule/formula_error_monitor.gd").new()
	_busy = true
	OS.add_logger(monitor)
	var detached := request.duplicate(true)
	detached.make_read_only()
	var current: Variant = owner.call("calendar_activity_current",detached)
	OS.remove_logger(monitor)
	_busy = false
	return monitor.errors.is_empty() and typeof(current) == TYPE_BOOL and current and _current() and binding.get_ref() == owner

func _scheduler_segment(operation: Dictionary, endpoint: int) -> void:
	var previous := _timestamp
	_timestamp = endpoint
	# An ordinary chronological boundary is an exact whole-ms consumption point.
	# The admitted final fractional numerator belongs to the retained backlog,
	# and is installed only on completion (discarded explicitly on interruption).
	if operation.request.has("elapsed_ns"): _fraction = 0
	operation.segment += 1
	var outcome := _outcome(previous,endpoint,_fraction,operation.reason,str(operation.serial),0,operation.duration)
	outcome.scheduler_ready = true
	outcome.settled = false
	outcome.segment = operation.segment
	outcome.make_read_only()
	_busy = true
	_notification = outcome
	_core.get_ref().climate._tick(outcome)
	committed.emit(outcome)
	_notification = {}
	_busy = false

func _scheduler_finish(operation: Dictionary, result: Dictionary) -> void:
	# The uncommitted ordinary tail/fraction is explicitly discarded on interruption.
	if operation.request.has("elapsed_ns"):
		var request: Dictionary = operation.request
		_ordinary_receipts[request.interval] = PackedInt64Array([request.elapsed_ns,request.eligibility,request.provider,operation.start,_timestamp,_fraction])
		_scheduled_receipts[operation.key] = PackedInt64Array([0 if result.kind == "completed" else 1,operation.duration,result.remaining_ms,operation.fraction,operation.serial,result.continuation.pass,result.outstanding,result.segment])
	else:
		_scheduled_receipts[operation.key] = {"request":operation.request.duplicate(true),"result":result.duplicate(true)}
	var notification := result.duplicate(true)
	notification.make_read_only()
	_busy = true
	settled.emit(notification)
	_busy = false
	_scheduler_hold(false)

func _retry(key: String, request: Dictionary) -> Dictionary:
	return _receipts[key].result.duplicate(true) if _receipts[key].request == request else _failure("Identity reused with changed intent.")

func _commit(key: String, request: Dictionary, duration: int, fraction: int, reason: String) -> Dictionary:
	var previous := _timestamp
	_timestamp += duration
	_fraction = fraction
	var result := _outcome(previous,_timestamp,_fraction,reason,request.get("operation",str(request.get("interval",""))),request.get("elapsed_ns",0),request.get("duration_ms",duration))
	if request.has("elapsed_ns"):
		# All ordinary receipt facts are numeric except run-constant labels/scope.
		# Keep six packed int64 values, not two deep per-frame Dictionaries.
		_ordinary_receipts[request.interval] = PackedInt64Array([request.elapsed_ns,request.eligibility,request.provider,previous,_timestamp,_fraction])
	else:
		_receipts[key] = {"request":request.duplicate(true),"result":result.duplicate(true)}
	_busy = true
	if duration > 0:
		var outcome := result.duplicate(true)
		outcome.make_read_only()
		_notification = outcome
		_core.get_ref().climate._tick(outcome)
		committed.emit(outcome)
		_notification = {}
	_busy = false
	return result

func _outcome(previous: int, endpoint: int, fraction: int, reason: String, operation: String, eligible_ns: int, requested_ms: int) -> Dictionary:
	return {"ok":true,"kind":"completed","session":_scope,"old":previous,"new":endpoint,"requested_ms":requested_ms,"actual_ms":endpoint-previous,"eligible_ns":eligible_ns,"operation":operation,"reason":reason,"fraction":fraction,"scheduler_ready":false,"required_due_work":false}
func timed_notification_current(owner: Object, event: Dictionary) -> bool:
	return owner == _core.get_ref().timed_effects and _busy and not _notification.is_empty() and event == _notification and event.session == _scope

func receipt_count() -> int:
	return _ordinary_receipts.size()+_receipts.size()

## Required consumers accepted the interval; later work owns its own proof.
func release_ordinary(owner: Object, request: Dictionary) -> Dictionary:
	if _ordinary == null or _ordinary.get_ref() != owner or request.get("session") != _scope or scheduler.active(): return _failure("Current settled ordinary consumer required.")
	if not _ordinary_receipts.has(request.get("interval")): return {"ok":request.get("interval",-1) <= _ordinary_closed}
	var key := "ordinary:"+str(request.interval)
	_ordinary_receipts.erase(request.interval); _scheduled_receipts.erase(key)
	_ordinary_closed = maxi(_ordinary_closed,request.interval)
	scheduler.release_completed(owner)
	return {"ok":true}

func release_activity(owner: Object, request: Dictionary) -> Dictionary:
	var binding: WeakRef = _activities.get(request.get("owner"))
	if binding == null or binding.get_ref() != owner or request.get("session") != _scope or scheduler.active() or _busy: return _failure("Current settled activity consumer required.")
	var key: String = "activity:"+request.owner+":"+request.operation
	var receipt: Dictionary = _scheduled_receipts.get(key,_receipts.get(key,{}))
	if receipt.is_empty(): return {"ok":owner.has_method("calendar_release_current") and owner.calendar_release_current(request)}
	if receipt.request != request: return _failure("Exact pending advance required.")
	_receipts.erase(key); _scheduled_receipts.erase(key)
	scheduler.release_completed(owner)
	return {"ok":true}

## Exact nonnegative multiply/divide with prechecked quotient growth. Fast path
## for ordinary frames; bounded binary decomposition for long intervals.
static func product(elapsed: int, rate: int, fraction: int) -> Dictionary:
	if elapsed <= (Calendar.MAX-fraction)/rate:
		var total := elapsed*rate+fraction
		return {"ok":true,"whole":total/FRACTION_SCALE,"fraction":total%FRACTION_SCALE}
	var whole := 0
	var rest := fraction
	var part_whole: int = elapsed/FRACTION_SCALE
	var part_rest: int = elapsed%FRACTION_SCALE
	var multiplier := rate
	while multiplier > 0:
		if multiplier%2 == 1:
			var carry: int = (rest+part_rest)/FRACTION_SCALE
			if part_whole > Calendar.MAX-whole-carry: return {"ok":false}
			whole += part_whole+carry
			rest = (rest+part_rest)%FRACTION_SCALE
		multiplier /= 2
		if multiplier == 0: break
		var carry: int = (part_rest*2)/FRACTION_SCALE
		if part_whole > (Calendar.MAX-carry)/2: return {"ok":false}
		part_whole = part_whole*2+carry
		part_rest = (part_rest*2)%FRACTION_SCALE
	return {"ok":true,"whole":whole,"fraction":rest}

func retire(scope: String) -> void:
	if scope != _scope: return
	_scheduler_hold(false)
	scheduler.retire()
	_scheduled_receipts.clear()
	_scope = ""
	_policy.clear()
	_receipts.clear()
	_ordinary_receipts.clear()
	_activities.clear()
	_timestamp = 0
	_fraction = 0
	_compatibility = ""

func dispose() -> void:
	retire(_scope)
	for connection: Dictionary in committed.get_connections(): committed.disconnect(connection.callable)
	for connection: Dictionary in settled.get_connections(): settled.disconnect(connection.callable)
	_ordinary = null
	definitions = null
