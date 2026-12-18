extends RefCounted
## Bridges actual CHAR traits and already-accounted ordinary TIME intervals to
## MOVE's performed-work proof. Never advances the calendar a second time.
var _core: WeakRef
var _shell: WeakRef
var id := "native-local-motion"
var scope := ""
var actor := ""
var game := 0
var simulated := 0
var remainder_ns := 0
var serial := 0
var _proposal := {}
var _proofs := {}
var _last_interval := -1
var traits: RefCounted
var _inactive_fall_speed := 0.0
var _trait_facts := {}
var _trait_revision := 0
var _restriction_facts := {}
var _restriction_revision := 0
var faults := {} # Controlled failure-only delivery qualification; never success.
class Traits extends RefCounted:
	var id := "native-local-traits"
	var owner: WeakRef
	func ground_traits(context: Dictionary) -> Dictionary: return owner.get_ref().ground_traits(context)
	func air_traits(context: Dictionary) -> Dictionary: return owner.get_ref().air_traits(context)
	func climbing_traits(context: Dictionary) -> Dictionary: return owner.get_ref().climbing_traits(context)
	func traversal_traits(context: Dictionary) -> Dictionary: return owner.get_ref().traversal_traits(context)
	func activity_current(request: Dictionary) -> bool: return owner.get_ref().activity_current(request)

func _init(core: RefCounted, shell: RefCounted) -> void: _core = weakref(core); _shell = weakref(shell)
func bind(session: String, player: String) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	var read: Dictionary = core.actors.projection(session,player)
	if not read.ok: return read
	var air: Dictionary = core.actors.definitions.query("move.air","policy","player")
	if not air.ok: return air
	_inactive_fall_speed = air.record.value.maximum_downward_speed
	scope = session; actor = player
	traits = Traits.new(); traits.owner = weakref(self)
	var state: Dictionary = read.record.get("activity",core.actors.activity.empty(read.record))
	game = int(state.game); simulated = int(state.simulation)
	# New local entry has no restored MOVE payload; start from actual CHAR clocks.
	var retained: Dictionary = core.placement.persistence.restored_clock(session)
	if not retained.is_empty():
		if retained.game != game or retained.simulation != simulated: return {"ok":false,"reason":"Saved performed clock differs from CHAR."}
		remainder_ns = int(retained.remainder_ns); serial = int(retained.serial)
	return {"ok":true}

func native_capture(session: String) -> Dictionary:
	if not _current() or session != scope or not _proposal.is_empty() or not _proofs.is_empty(): return {"ok":false,"reason":"Settled native motion clock required."}
	return {"ok":true,"state":{"schema":"native-local-clock-v1","game":game,"simulation":simulated,"remainder_ns":remainder_ns,"serial":serial}}
func time_binding() -> Dictionary: return {"role":"native-motion-time","owner":"TIME","provider":self,"lifetime":"session","ready":true,"actor_activity":{"id":id,"roles":["interval","time"]}}
func trait_binding() -> Dictionary:
	# One provider declaration may span CHAR/TIME roles under their shared
	# owner contract; CORE validates each domain, so use a separate CHAR id.
	return {"role":"native-motion-traits","owner":"CHAR","provider":traits,"lifetime":"session","ready":true,"actor_activity":{"id":"native-local-traits","roles":["traits"]}}
func _current() -> bool:
	var core: RefCounted = _core.get_ref()
	return core != null and not scope.is_empty() and core.snapshot().session == scope
func ground_traits(context: Dictionary) -> Dictionary:
	if not _current() or context.session != scope or context.actor != actor: return {"ok":false}
	var facts: Dictionary = _core.get_ref().actors.native_ground_traits(scope,actor)
	if not facts.get("ok",false): return facts
	# These are narrow projection revisions, not CHAR's whole-record revision.
	# Fatigue settlement must not invalidate an unchanged athleticism/race fact.
	var current: Dictionary = facts.duplicate(); current.erase("revision")
	current.traversal = preload("res://scripts/magic/traversal.gd").capabilities(_core.get_ref().timed_effects,actor)
	if current != _trait_facts:
		_trait_facts = current; _trait_revision += 1
	facts.revision = _trait_revision
	return facts
func ground_restrictions(context: Dictionary) -> Dictionary:
	if not _current() or context.session != scope or context.actor != actor: return {"ok":false}
	var facts: Dictionary = _core.get_ref().actors.ground_capabilities(scope,actor)
	if not facts.ok: return facts
	var current := {"ok":true,"voluntary":facts.voluntary_allowed and not _core.get_ref().timed_effects.statuses(actor).paralyzed,"run":"allow"}
	if current != _restriction_facts:
		_restriction_facts = current.duplicate(); _restriction_revision += 1
	current.revision = _restriction_revision
	return current
func air_traits(context: Dictionary) -> Dictionary:
	var facts := ground_traits(context)
	if not facts.get("ok",false): return facts
	var magic := traversal_traits(context)
	if not magic.ok: return magic
	return {"ok":true,"revision":facts.revision,"enhanced":magic.capabilities.jumping,"slow_fall":magic.capabilities.slow_fall,"slow_fall_speed":magic.capabilities.slow_fall_speed if magic.capabilities.slow_fall else _inactive_fall_speed}
func traversal_traits(context: Dictionary) -> Dictionary:
	if not _current() or context.session != scope or context.actor != actor: return {"ok":false}
	return {"ok":true,"capabilities":preload("res://scripts/magic/traversal.gd").capabilities(_core.get_ref().timed_effects,actor)}
func climbing_traits(context: Dictionary) -> Dictionary:
	if not _current() or context.session != scope or context.actor != actor: return {"ok":false}
	var placement: Node3D = _core.get_ref().placement
	var environment: Dictionary = placement.assembly.actor_environment(placement.snapshot().ticket)
	if not environment.get("ok",false) or environment.get("water") != "dry": return {"ok":false,"reason":"Climbing requires an actual qualified dry/effect context."}
	return _core.get_ref().actors.native_climbing_traits(scope,actor)
func ground_interval(context: Dictionary, delta: float) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	var packet: Dictionary = core._calendar_current
	if not _current() or not core.gates.simulation() or context.session != scope or not core.calendar.ordinary_interval_settled(packet) or packet.interval == _last_interval: return {"ok":false}
	var elapsed := int(round(delta*1000000000.0))
	if absi(elapsed-int(packet.elapsed_ns)) > 1: return {"ok":false}
	elapsed = int(packet.elapsed_ns) # TIME's exact settled integer interval owns this proof.
	var rate: Dictionary = core.calendar.query()
	var numerator: int = int(rate.rate_units)
	var denominator: int = int(rate.rate_scale)
	var a := numerator; var b := denominator
	while b != 0:
		var r := a%b; a = b; b = r
	numerator /= a; denominator /= a
	if numerator > 1000000 or denominator != 1: return {"ok":false}
	var quantum := 1000*denominator
	var ticks := (elapsed+remainder_ns)/quantum
	_proposal = {"packet":packet.duplicate(true),"remainder":(elapsed+remainder_ns)%quantum,"game":game+ticks*numerator,"sim":simulated+ticks*denominator}
	var operation := "native-ground-"+str(serial+1)
	# Provider facts are stable for this scoped binding. The packet interval below
	# fences consumption; changing this revision per frame prevents MOVE batching.
	return {"ok":true,"provider":{"id":id,"revision":1},"clock":{"domain":"eligible-activity","interval":operation,"start_game":game,"end_game":_proposal.game,"start_sim":simulated,"end_sim":_proposal.sim,"game_unit":"game-microsecond","simulation_unit":"simulated-microsecond","numerator":numerator,"denominator":denominator,"ownership":"ordinary"}}
func capture_ground(request: Dictionary) -> bool:
	if not _current() or _proposal.is_empty() or request.session != scope or request.actor != actor or request.clock.end_game != _proposal.game or request.clock.end_sim != _proposal.sim: return false
	if _proofs.size() >= 2 and not _proofs.has(request.operation): return false
	_proofs[request.operation] = request.duplicate(true)
	game = int(_proposal.game); simulated = int(_proposal.sim); remainder_ns = int(_proposal.remainder); _last_interval = int(_proposal.packet.interval)
	serial += 1
	_proposal.clear()
	return true
func capture_ground_event(request: Dictionary) -> bool:
	if not _current() or request.session != scope or request.actor != actor or request.kind not in ["jump","climb-check","rappel-complete"] or request.clock.start_game != game or request.clock.end_game != game or request.clock.start_sim != simulated or request.clock.end_sim != simulated: return false
	if _proofs.has(request.operation): return _proofs[request.operation] == request
	if _proofs.size() >= 2: return false
	_proofs[request.operation] = request.duplicate(true)
	return true
func activity_current(request: Dictionary) -> bool:
	if not _current() or request.session != scope or request.actor != actor: return false
	var retained: Dictionary = _proofs.get(request.operation,{}).duplicate(true)
	if retained.is_empty(): return false
	retained.revision = request.revision
	return retained == request
func release_activity(receipt: Dictionary) -> bool:
	var r: Dictionary = receipt.request
	if not _current() or r.session != scope or r.actor != actor or r.caller != id: return false
	# CHAR's one pending result proves admission under the original performed
	# proof. Erasure is idempotent if a prior release completed before a retry.
	if _core.get_ref().actors.activity_receipt(scope,actor,id,r.operation) != receipt: return false
	if _proofs.has(r.operation) and not activity_current(r): return false
	_proofs.erase(r.operation)
	if r.kind == "climb-check" and faults.get("lost_climb_release_once",false):
		faults.erase("lost_climb_release_once")
		return false # Actual proof release succeeded; CHAR retains its result.
	return true
func discard_ground_proposal(owner: RefCounted, session: String) -> bool:
	if not _current() or session != scope or owner != _shell.get_ref().ground or not _core.get_ref().activity_owner(scope,owner,"ground-motion","motion") or not _proofs.is_empty(): return false
	if not _proposal.is_empty():
		_last_interval = int(_proposal.packet.interval)
		_proposal.clear() # No physical interval was performed; no clock/cost replay.
	return true
func retire() -> void: scope = ""; _proofs.clear(); _proposal.clear()
