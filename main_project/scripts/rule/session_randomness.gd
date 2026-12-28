extends RefCounted
## CORE owns this participant. Domain consumers receive revocable source handles,
## never candidate sources or generator state. No owner attempt/result history lives here.
const Seeds = preload("res://scripts/rule/seed_derivation.gd")
const Handle = preload("res://scripts/rule/session_random_source.gd")
const CONTRACT := "session-rng-v1"
var _gates: SessionGates
var _material_provider: Callable
var _candidate: Dictionary = {}
var _active: Dictionary = {}
var _consumers: Dictionary = {}
var _epoch := 0
var _suspended := false
var _disposed := false
var _core: WeakRef

## Return uses the same generators as the live session. One covered
## candidate isolates only the three construction purposes from a failed
## crossing. Ordinary active handles are suspended until decision.
func begin_visit(owner: RefCounted, ticket: Dictionary) -> bool:
	var c: RefCounted = _core.get_ref()
	if owner != c.world.visit or _disposed or not _candidate.is_empty() or _active.get("scope") != ticket.get("scope") or not c.visit_entry_current(c.provider,ticket): return false
	var sources := {}
	for purpose: String in ["npc-generation","npc-population","loot"]:
		var source: RefCounted = _active.sources[purpose]
		if not source.has_method("branch"): return false
		sources[purpose] = source.branch()
	_candidate = {"ticket":ticket.duplicate(true),"mode":"visit","sources":sources,"suspended":_suspended}
	_suspended = true
	return true

func finish_visit(owner: RefCounted, ticket: Dictionary, publish: bool) -> void:
	if owner != _core.get_ref().world.visit or _candidate.get("mode") != "visit" or _candidate.get("ticket") != ticket: return
	if publish: _active.sources.merge(_candidate.sources,true)
	_suspended = _candidate.suspended
	_candidate.clear()

## The candidate source never escapes the synchronous TIME initialization.
func initial_intervals(owner: RefCounted, ticket: Dictionary) -> bool:
	if _disposed or _core==null or _candidate.get("mode")!="new": return false
	var c: RefCounted = _core.get_ref()
	if c==null or owner!=c.climate or not c.fresh_entry_current(c.provider,ticket) or not c.layout_operation_owns(_candidate.ticket): return false
	if _candidate.has("intervals_drawn") or not c.world._state.weather.groups.is_empty(): return false
	var clock: Dictionary = c.calendar.query()
	_candidate.intervals_drawn = true
	return owner.start_intervals(c.world._state.weather,clock.timestamp,clock.calendar.season,_candidate.sources.weather)

## The new game's TIME owner can establish its first local sky under cover.
func initial_weather(owner: RefCounted, ticket: Dictionary) -> String:
	if _disposed or _core == null: return ""
	var c: RefCounted = _core.get_ref()
	if c == null or owner != c.climate or _candidate.get("mode") != "new": return ""
	if not c.fresh_entry_current(c.provider,ticket) or not c.layout_operation_owns(_candidate.ticket): return ""
	if c.world.outdoors():
		if not c.world.visit.unvisited(c.world._state) or not c.world.playable(ticket.scope): return ""
	elif c.world._state.get("area",{}).get("kind")!="dungeon": return ""
	if c.world._state.weather.groups.size()!=c.world._state.weather.intervals.size() or _candidate.has("weather_drawn"): return ""
	# One synchronous weighted choice. No RNG handle escapes into play.
	var row: Dictionary = owner.initial_row(ticket)
	if row.is_empty(): return ""
	_candidate.weather_drawn = true
	return preload("res://scripts/time/exterior_climate.gd").select(row,_candidate.sources.weather)

## Same candidate npc-generation stream, guarded on every draw by CORE's exact
## initialization operation. Activation retains all draws without reseeding.
func initialization_source(ticket: Dictionary, scope: String, consumer: Object, permit: Callable, purpose := "npc-generation") -> Dictionary:
	if _core == null or _core.get_ref() == null or _disposed or _candidate.get("ticket",{}) != ticket or not _candidate.has("sources") or not is_instance_valid(consumer) or not permit.is_valid() or not permit.call(): return {"ok":false,"error":"stale_initialization_source"}
	var core: RefCounted = _core.get_ref()
	if not ((consumer == core.enemies and purpose == "npc-generation") or (consumer == core.world.population and purpose == "npc-population" and core.visit_entry_current(core.provider,core.world.population._entry)) or (consumer == core.items and purpose == "loot" and core.item_initialization_current(scope))): return {"ok":false,"error":"unauthorized_initialization_purpose"}
	return {"ok":true,"source":preload("res://scripts/rule/initialization_random_source.gd").new(self,ticket,scope,permit,purpose)}

func initialization_draw(ticket: Dictionary, scope: String, permit: Callable, bounded: bool, bound: Variant = 0, purpose := "npc-generation") -> Dictionary:
	if _disposed or _candidate.get("ticket",{}) != ticket or not _candidate.has("sources") or scope != _gates.session or not permit.is_valid() or not permit.call(): return {"ok":false,"error":"stale_initialization_source"}
	if purpose not in ["npc-generation","npc-population","loot"]: return {"ok":false,"error":"unauthorized_initialization_purpose"}
	var generator: RefCounted = _candidate.sources[purpose]
	return generator.bounded(bound) if bounded else generator.raw()

func _init(gates: SessionGates, material_provider: Callable = Callable(), core: RefCounted = null) -> void:
	_gates = gates
	_material_provider = material_provider
	_core = weakref(core) if core != null else null

func prepare(ticket: Dictionary, mode: String) -> Dictionary:
	if _disposed or not _candidate.is_empty() or mode not in ["new", "load"]:
		return {"ok": false, "reason": "Random preparation unavailable."}
	_candidate = {"ticket": ticket.duplicate(true), "mode": mode}
	var supplied: Variant = {"ok": false}
	if _material_provider.is_null():
		supplied = Seeds.material_from_os()
	elif _material_provider.is_valid():
		supplied = _material_provider.call(ticket.duplicate(true), mode)
	# The entropy boundary may reenter CORE; cancelled work cannot reappear afterward.
	if _disposed or _candidate.get("ticket", {}) != ticket:
		return {"ok": false, "reason": "Obsolete random preparation."}
	if not supplied is Dictionary or supplied.get("ok") != true or not Seeds.validate_material(supplied.get("material")).ok:
		_candidate.clear()
		return {"ok": false, "reason": "Random initialization material unavailable or malformed."}
	var sources: Dictionary = {}
	for purpose: String in Seeds.PURPOSES:
		var derived := Seeds.derive(supplied.material, purpose)
		if not derived.ok or derived.source == null:
			_candidate.clear()
			return {"ok": false, "reason": "Random derivation failed: " + purpose}
		sources[purpose] = derived.source
	_candidate.merge({"sources": sources, "material_hex": supplied.material.hex_encode()})
	return {"ok": true}

func activate(ticket: Dictionary, scope: String, services: Array) -> Dictionary:
	if _disposed or _candidate.get("ticket", {}) != ticket or not _candidate.has("sources") or scope.is_empty() or not _active.is_empty():
		return {"ok": false, "reason": "Random candidate cannot be activated."}
	var consumers: Dictionary = {}
	for service: Dictionary in services:
		var purposes: Variant = service.get("random_purposes", [])
		if not purposes is Array:
			return {"ok": false, "reason": "Invalid random purpose declaration."}
		if purposes.is_empty():
			continue
		var consumer: Object = service.get("provider")
		if service.get("lifetime") != "session" or not service.get("ready", false) or not is_instance_valid(consumer):
			return {"ok": false, "reason": "Random consumers must be ready session owners."}
		var id := consumer.get_instance_id()
		if not consumers.has(id):
			consumers[id] = {"reference": weakref(consumer), "purposes": []}
		for purpose: Variant in purposes:
			if not purpose is String or purpose not in Seeds.PURPOSES or purpose in consumers[id].purposes:
				return {"ok": false, "reason": "Unknown or duplicate random purpose."}
			consumers[id].purposes.append(purpose)
	_epoch += 1
	_candidate.erase("weather_drawn")
	_candidate.erase("intervals_drawn")
	_active = _candidate
	_active.scope = scope
	_candidate = {}
	_consumers = consumers
	return {"ok": true}

func discard(ticket: Dictionary) -> void:
	if _candidate.get("ticket", {}) == ticket:
		_candidate.clear()

func suspend_operation(value: bool) -> void:
	_suspended = value

func replace_mechanisms(owner: RefCounted, ticket: Dictionary, previous_id: int, service: Dictionary) -> void:
	if owner != _core.get_ref() or not owner.crossing_current(ticket) or ticket.scope != _active.scope: return
	_consumers.erase(previous_id)
	if not service.is_empty():
		var provider: Object = service.provider
		_consumers[provider.get_instance_id()] = {"reference":weakref(provider),"purposes":service.random_purposes.duplicate()}

func retire(scope: String) -> void:
	if not _active.is_empty() and _active.scope == scope:
		_epoch += 1
		_active.clear()
		_consumers.clear()

## A synchronous FACT transaction. The branch is discarded on rejection.
## Fresh assignment runs after activation but before CORE opens ordinary draws.
func _political_authorized(owner: Object, scope: String, dispatch: Dictionary) -> bool:
	if _disposed or _core==null or _core.get_ref()==null or scope=="" or scope!=_gates.session or _active.get("scope")!=scope: return false
	var c: RefCounted = _core.get_ref()
	if owner!=c.factions or not owner._busy or not owner.current(scope): return false
	if dispatch.is_empty():
		return _suspended and _active.mode=="new" and _active.ticket==c._operation.get("random_ticket") and owner.revision==0
	if not c.timed_effects._due_authorized(dispatch,false) or not owner.matches(dispatch): return false
	# TIME-004 keeps world updates at the committed instant eligible after
	# a lethal tick. This exception never issues a general draw handle.
	var terminal: bool = dispatch.get("interrupted")==true and c.snapshot().status=="dead" and dispatch.timestamp==c.calendar.query().timestamp
	return _check(scope,owner,"fact-politics",_epoch,terminal).ok and (not dispatch.occurrence.begins_with("fact-market-") or _check(scope,owner,"economy",_epoch,terminal).ok)

# Only the bound ECON participant, under covered fresh entry or this exact
# TIME head, may use the independent market stream. No ordinary source lease.
func market_source(provider: RefCounted, scope: String, dispatch: Dictionary) -> RefCounted:
	var f: RefCounted = _core.get_ref().factions
	if provider!=f.politics.market.provider or not _political_authorized(f,scope,dispatch): return null
	if not dispatch.is_empty() and not dispatch.occurrence.begins_with("fact-market-"): return null
	return _active.sources.economy

func political_branch(owner: Object, scope: String, dispatch: Dictionary) -> RefCounted:
	if not _political_authorized(owner,scope,dispatch): return null
	return _active.sources["fact-politics"].branch()

func commit_politics(owner: Object, scope: String, dispatch: Dictionary, branch: RefCounted) -> bool:
	if branch==null or not _political_authorized(owner,scope,dispatch): return false
	_active.sources["fact-politics"] = branch
	return true

func source(scope: String, consumer: Object, purpose: String) -> Dictionary:
	if purpose in ["fact-politics","economy"]: return {"ok":false,"error":"requires_political_transaction"}
	var checked := _check(scope, consumer, purpose, _epoch)
	if not checked.ok:
		return checked
	return {"ok": true, "source": Handle.new(self, scope, consumer, purpose, _epoch)}

func _check(scope: String, consumer: Object, purpose: String, epoch: int, terminal_world_update := false) -> Dictionary:
	if _disposed or _active.is_empty() or epoch != _epoch or scope != _active.scope or scope != _gates.session:
		return {"ok": false, "error": "stale_random_source"}
	var opening := false
	if not _gates.ready and purpose=="quest" and _core!=null:
		var c: RefCounted = _core.get_ref()
		opening = c!=null and c.quests==consumer and c.quests._busy and c.quests.opening.producing and c.quests.opening.current()
	if _suspended or (not _gates.ready and not opening and not terminal_world_update) or not _gates.safe:
		return {"ok": false, "error": "random_session_not_ready"}
	if not is_instance_valid(consumer) or not _consumers.has(consumer.get_instance_id()):
		return {"ok": false, "error": "random_consumer_not_bound"}
	var binding: Dictionary = _consumers[consumer.get_instance_id()]
	if binding.reference.get_ref() != consumer or purpose not in binding.purposes:
		return {"ok": false, "error": "random_purpose_not_bound"}
	if purpose in ["npc-generation","npc-population","loot"] and _core != null and _core.get_ref() != null and _core.get_ref().world.visit.reserving():
		return {"ok":false,"error":"unfinished_dungeon_assignment"}
	return {"ok": true}

func draw(scope: String, consumer: Object, purpose: String, epoch: int, bounded: bool, bound: Variant = 0) -> Dictionary:
	if purpose in ["fact-politics","economy"]: return {"ok":false,"error":"requires_political_transaction"}
	var checked := _check(scope, consumer, purpose, epoch)
	if not checked.ok:
		return checked
	var generator: RefCounted = _active.sources[purpose]
	var result: Dictionary = generator.bounded(bound) if bounded else generator.raw()
	return result

# Only the actual stream limbs are needed for continuation.
func stage_quest(owner: Object, packet: Dictionary, saved: Dictionary) -> bool:
	var c: RefCounted = _core.get_ref()
	if owner!=c.quests.persistence or packet.phase!="hydrate" or not c.reconstruction.participant_current(owner,packet): return false
	if _candidate.get("ticket")!=c._operation.random_ticket or not _active.is_empty() or not _suspended or not owner.Checks.valid_rng(saved): return false
	var source := preload("res://scripts/rule/pcg32.gd").new()
	source._state = saved.state.duplicate()
	source._increment = saved.increment.duplicate()
	source._initialized = true
	_candidate.sources.quest = source
	return source.continuation()==saved

# Compare the same dormant stream on both sides of runtime activation.
func staged_quest(packet: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if not _suspended or not c.completion.participant_current(c.provider,packet,"runtime"): return {}
	var state := _candidate if _active.is_empty() else _active
	if state.get("ticket")!=c._operation.random_ticket: return {}
	var source: RefCounted = state.get("sources",{}).get("quest")
	return source.continuation() if source!=null else {}

func quest_continuation(scope: String) -> Dictionary:
	if _active.get("scope")!=scope or not _candidate.is_empty() or _suspended: return {}
	var source: RefCounted = _active.sources.get("quest")
	return source.continuation() if source!=null and source.has_method("continuation") else {}

func snapshot() -> Dictionary:
	var result := {"contract": CONTRACT, "epoch": _epoch, "scope": "", "sources": {}, "candidate": {}, "disposed": _disposed}
	if not _active.is_empty():
		result.scope = _active.scope
		result.mode = _active.mode
		result.material_hex = _active.material_hex
		result.operation = _active.ticket.duplicate(true)
		for purpose: String in Seeds.PURPOSES:
			var generator: RefCounted = _active.sources[purpose]
			result.sources[purpose] = {"raw_count": generator.raw_count, "logical_count": generator.logical_count}
	if not _candidate.is_empty():
		result.candidate = {"operation": _candidate.ticket.duplicate(true), "mode": _candidate.mode,
			"material_hex": _candidate.get("material_hex", ""), "initialized": _candidate.has("sources")}
	return result # Detached values only; observing or mutating them cannot draw or reseed.

func dispose() -> void:
	_disposed = true
	_epoch += 1
	_active.clear()
	_candidate.clear()
	_consumers.clear()
	_material_provider = Callable()
