extends RefCounted
## SAVE coordinates phases; each participant validates and writes only its facts.
## This phase course deliberately cannot release CORE entry or report Restored.
const Interfaces = preload("res://scripts/item/accounting.gd")
const Plain = preload("res://scripts/save/bounded_json.gd")
const PHASES := ["early","geometry","hydrate","link","placement","verify"]
var _core: WeakRef
var _plan := {}
var _work := {}
var _serial := 0
var _calling := false
var _preparing := false
var measure := false
var preflight_cost := {}

func _init(core: RefCounted) -> void:
	_core = weakref(core)

func failure(kind: String, reason: String) -> Dictionary:
	return {"ok":false,"kind":kind,"reason":reason}

## Read-only qualification of the exact retained payload, before any teardown.
## Merely having initialize(), or promising ready=true, is never sufficient.
func prepare(owner: Object, ticket: Dictionary, token: int) -> Dictionary:
	if _preparing: return failure("busy","Reconstruction validation is already active.")
	_preparing = true
	var checked := _prepare(owner,ticket,token)
	_preparing = false
	return checked

func _prepare(owner: Object, ticket: Dictionary, token: int) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if not _plan.is_empty() or not _work.is_empty(): return failure("busy","A reconstruction course is already retained.")
	if core == null or core.provider != owner or core.ticket() != ticket: return failure("reconstruction_unavailable","Native entry context changed; the current session is unchanged.")
	var input: Dictionary = core.saves.restore.prepared(owner,ticket,token)
	if not input.ok: return input
	var profile: Dictionary = core.saves.restore.reconstruction_profile(owner,ticket,token)
	var steps := []
	var ids: Array = profile.keys()
	# TIME has initialized. Supply geography and standing before people,
	# and ordinary owners before QUEST joins, including final scene checks.
	ids.sort()
	for id in ["base/placed","base/standing","base/world","base/rules"]:
		if id in ids:
			ids.erase(id)
			ids.push_front(id)
	if "base/quest" in ids:
		ids.erase("base/quest")
		ids.append("base/quest")
	for id: String in ids:
		if not input.payloads.has(id): continue # Only previously disclosed owner omissions.
		# Free-form pending requirements have no qualified native execution schema
		# yet. Do not silently convert them into optional work via generic phases.
		if not input.declarations[id].later.is_empty(): return failure("unsupported_reconstruction","Required owner obligations lack a qualified reconstruction contract: "+id)
		# The only playable QUEST declaration is a validated empty section.
		# There are no identities or phases to install for that declaration.
		if id==core.quests.persistence.RECORD and profile[id].owner==core.quests.persistence and input.payloads[id].state=={}: continue
		var participant: Object = profile[id].owner
		for method in ["save_reconstruction_validate","save_reconstruct"]:
			if not Interfaces.signature(participant,method,1,TYPE_DICTIONARY): return failure("missing_reconstruction_owner","Native reconstruction interface unavailable: "+id)
		var packet := {"ticket":ticket.duplicate(true),"participant":id,"payload":input.payloads[id].duplicate(true),"selection":input.selection.duplicate(true)}
		var checked: Variant = participant.save_reconstruction_validate(packet.duplicate(true))
		if core.ticket() != ticket or core.provider != owner: return failure("stale_candidate","Reconstruction validation retired its request.")
		if not checked is Dictionary or checked.get("ok") != true or checked.get("request") != packet or checked.get("phases") != _phases(id): return failure("unsupported_reconstruction","Required native phases unavailable: "+id)
		steps.append({"id":id,"owner":participant})
	if not Interfaces.signature(owner,"save_restore_services",1,TYPE_DICTIONARY) or not Interfaces.signature(owner,"item_restore_links",1,TYPE_DICTIONARY): return failure("missing_reconstruction_owner","Actual ITEM requester and link composition is required.")
	var attested: Dictionary = core.saves.restore.attest(owner,ticket,token)
	if not attested.ok: return attested
	if core._operation.intent.get("reconstruction_course") != "phase-only-v1":
		if not input.payloads.get("base/quest",{}).get("state",{}).is_empty(): return failure("unsupported_reconstruction","QUEST recovery is not playable.")
		var completion: Dictionary = core.completion.prepare(owner,ticket,token)
		if not completion.ok: return completion
	_plan = {"ticket":ticket.duplicate(true),"owner":weakref(owner),"steps":steps,"token":token}
	return {"ok":true}

func _phases(id: String) -> Array:
	match id:
		"base/world": return ["early","geometry","hydrate","link"]
		"base/rules","base/standing": return ["early","hydrate","link"]
		"base/placed","base/quest": return ["early","hydrate","link","verify"]
		"base/civilians": return ["hydrate","link","verify"]
		"base/movement": return ["hydrate","link","placement"]
	return ["hydrate","link"]

func begin(owner: Object, ticket: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if core == null or core.ticket() != ticket or core.snapshot().phase != "baseline" or _plan.is_empty() or not _work.is_empty() or _plan.owner.get_ref() != owner or ticket.id != _plan.ticket.id or ticket.generation != _plan.ticket.generation: return failure("stale_candidate","Current reconstruction baseline required.")
	var input: Dictionary = core.saves.restore.reconstruction_input(owner,ticket)
	if not input.ok: return input
	_work = {"ticket":ticket.duplicate(true),"input":input,"phase":0,"next":0,"awaiting":{},"registrations":{},"references":[],"outcomes":[],"result":{},"item_published":false}
	if measure: _work.cost = {"start":Time.get_ticks_usec(),"bytes":OS.get_static_memory_usage()}
	_advance()
	return {"ok":true,"pending":true}

func _current() -> bool:
	var core: RefCounted = _core.get_ref()
	return core != null and not _work.is_empty() and core.ticket() == _work.ticket and core.provider == _plan.owner.get_ref() and core.snapshot().phase in ["baseline","initializing"] and not core.snapshot().ready and not core.gates.simulation() and core.saves.restore.attest_reconstruction(core.provider,_work.ticket).ok

func resume(ticket: Dictionary) -> Dictionary:
	if not _current() or _core.get_ref().snapshot().phase != "initializing" or _work.ticket != ticket or _work.phase != 1 or not _work.awaiting.is_empty(): return failure("stale_candidate","Early context must precede baseline completion.")
	_advance()
	return {"ok":true,"pending":true}

func _advance() -> void:
	if not _current():
		_fail_stale_active()
		return
	if not _work.awaiting.is_empty() or not _work.result.is_empty(): return
	while _work.phase < PHASES.size():
		var phase: String = PHASES[_work.phase]
		while _work.next < _plan.steps.size():
			var step: Dictionary = _plan.steps[_work.next]
			_work.next += 1
			if phase not in _phases(step.id): continue
			_serial += 1
			var packet := {"ticket":_work.ticket.duplicate(true),"serial":_serial,"participant":step.id,"phase":phase,"content":_work.input.content,"selection":_work.input.selection.duplicate(true),"payload":_work.input.payloads[step.id].duplicate(true)}
			if phase=="verify": packet.geometry = _work.geometry.duplicate(true)
			_work.participant = step.id
			_work.awaiting = {"request":packet,"owner":step.owner}
			_work.awaiting.dispatched = false
			var core: RefCounted = _core.get_ref()
			core.reconstruction_progress(_work.ticket,phase,step.id)
			if not _current():
				_fail_stale_active()
				return
			_work.awaiting.dispatched = true
			_calling = true
			var result: Variant = step.owner.save_reconstruct(packet.duplicate(true))
			_calling = false
			if result is Dictionary and result.get("pending") == true:
				if result != {"pending":true,"request":packet}: _fail("invalid_phase_result","Malformed pending reconstruction result.")
			else:
				complete(step.owner,packet,result if result is Dictionary else {})
			return
		if phase == "hydrate":
			if not _publish_item(): return
			for reference: Dictionary in _work.references:
				if not _work.registrations.has(_identity(reference.participant,reference)):
					_fail("required_link_failed",("Missing "+JSON.stringify(_identity(reference.participant,reference))).left(1024))
					return
			if _work.has("cost"):
				_work.cost.edges = _work.references.size()
				_work.cost.ids = _work.registrations.size()
			_work.references.clear()
			_work.registrations.clear()
			_work.input.declarations.clear()
		if measure and _work.has("cost"):
			var at := Time.get_ticks_usec()
			_work.cost[phase] = {"us":at-_work.cost.start,"net":OS.get_static_memory_usage()-_work.cost.bytes}
			_work.cost.start = at
			_work.cost.bytes = OS.get_static_memory_usage()
		_work.phase += 1
		_work.next = 0
		if phase == "early":
			_core.get_ref().reconstruction_early_ready(_work.ticket)
			return
	# No CORE readiness completion, RNG activation, input release or reveal here.
	_work.result = {"ok":true,"kind":"reconstructed_gated","ticket":_work.ticket.duplicate(true),"selection":_work.input.selection.duplicate(true),"content":_work.input.content,"provider":_plan.owner.get_ref().get_instance_id(),"geometry":_work.geometry.duplicate(true),"outcomes":_work.outcomes.duplicate(true),"entry_ready":false}
	_work.input.clear()
	_work.outcomes.clear()
	_core.get_ref().complete_reconstruction(_work.ticket,_work.result.duplicate(true))

## Async owners return the original full packet. Duplicate/stale/wrong owners
## never consume another phase, even if their session happens to match.
func complete(owner: Object, request: Dictionary, result: Dictionary) -> bool:
	if _work.is_empty() or _work.awaiting.is_empty() or _work.awaiting.owner != owner or _work.awaiting.request != request or not _work.awaiting.dispatched: return false
	if not _current():
		_fail_stale_active()
		return false
	if _calling:
		return false
	_work.awaiting = {}
	if not Plain.plain(result,0,[],[0],true):
		_fail("invalid_phase_result","Required reconstruction returned a malformed owner result.")
		return true
	if result.get("ok") != true or result.get("request") != request:
		var kind: Variant = result.get("kind","reconstruction_failed")
		var reason: Variant = result.get("reason","Required reconstruction phase failed.")
		_fail(kind if kind is String and kind.length() <= 128 else "reconstruction_failed",reason if reason is String and reason.length() <= 2048 else "Required reconstruction phase failed.")
		return true
	if request.phase == "hydrate":
		if not _register(request.participant,result.get("identities")): return true
	elif request.phase == "verify":
		if result.get("verified")!=true or result.get("geometry")!=_work.geometry:
			_fail("placement_failed","Required scene bindings changed after MOVE placement.")
			return true
	elif request.phase == "link":
		if result.get("linked") != true:
			_fail("required_link_failed","Owner did not resolve its required runtime bindings.")
			return true
	elif request.phase == "geometry":
		if not result.get("geometry") is Dictionary or not result.geometry.has_all(["layout","visit","geometry_version","context_version"]) or result.get("collision_ready") != true:
			_fail("geometry_failed","Explicit scoped geometry/collision outcome required.")
			return true
		_work.geometry = result.geometry.duplicate(true)
	elif request.phase == "placement":
		if result.get("geometry") != _work.get("geometry") or not result.get("placement") is Dictionary or result.placement.get("committed") != true or result.placement.get("session") != _work.ticket.scope:
			_fail("placement_failed","Saved placement must commit against the same ready layout/visit.")
			return true
	var receipt := result.duplicate()
	if request.phase!="placement": receipt.erase("request")
	receipt.erase("identities")
	_work.outcomes.append({"phase":request.phase,"participant":request.participant,"provider":owner.get_instance_id(),"result":receipt.duplicate(true)})
	call_deferred("_advance")
	return true

func _register(participant: String, installed: Variant) -> bool:
	var declarations: Dictionary = _work.input.declarations[participant]
	var check := register_batch(participant,declarations.identities,installed,_work.registrations)
	if not check.ok:
		_fail(check.kind,check.reason)
		return false
	_work.references.append_array(declarations.references)
	return true

# Validate the entire batch before exposing a single key to the next owner.
static func register_batch(participant: String, declared: Array, installed: Variant, seen: Dictionary) -> Dictionary:
	var bad := {"ok":false,"kind":"registration_failed","reason":"Count or scope mismatch for "+participant}
	if not installed is Array or installed.size()!=declared.size(): return bad
	var expected := {}
	for identity: Dictionary in declared: expected[_identity(participant,identity)] = false
	for identity in installed:
		if not identity is Dictionary or identity.size()!=3 or not identity.has_all(["scope","kind","id"]): return bad
		var key := _identity(participant,identity)
		if not expected.has(key):
			bad.reason = ("Foreign registration "+JSON.stringify(key)).left(1024)
			return bad
		if expected[key] or seen.has(key): return {"ok":false,"kind":"duplicate_registration","reason":("Duplicate "+JSON.stringify(key)).left(1024)}
		expected[key] = true
	seen.merge(expected)
	return {"ok":true}

func quest_section(owner: Object, packet: Dictionary, key: String) -> Variant:
	var c: RefCounted = _core.get_ref()
	if not participant_current(owner,packet): return null
	if (key=="people" and owner==c.placed_people.persistence) or (key=="foes" and owner==c.enemies.persistence):
		var state: Dictionary = _work.input.payloads.get("base/quest",{}).get("state",{})
		return state[key].duplicate(true) if state.has(key) else null
	return null

static func _identity(participant: String, value: Dictionary) -> Array:
	return [participant,value.scope,value.kind,value.id]

func publishing_items(ticket: Dictionary) -> bool:
	return _current() and ticket==_work.ticket and _work.participant=="base/item" and not _work.item_published and _work.awaiting.is_empty() and _work.get("declarations_open",false)

func _publish_item() -> bool:
	if _work.item_published: return true
	_work.participant = "base/item"
	var core: RefCounted = _core.get_ref()
	var provider: Object = _plan.owner.get_ref()
	var services: Dictionary = provider.save_restore_services(_work.ticket.duplicate(true))
	if not _current():
		_fail_stale_active()
		return false
	if not services.get("ok",false) or not services.get("services") is Array or services.services.size() > 128 or services.services.any(func(service): return not service is Dictionary):
		_fail("missing_required_owner","Saved ITEM requester declarations unavailable.")
		return false
	var bound: Dictionary = core.bind_item_restore_participants(_work.ticket,services.services)
	if not bound.ok:
		_fail(bound.get("kind","item_binding_failed"),bound.get("reason","ITEM requester reconstruction failed."))
		return false
	var published: Dictionary = core.items.persistence.publish(provider,_work.ticket,_work.input.item_candidate,provider)
	if not _current():
		_fail_stale_active()
		return false
	if not published.ok:
		_fail(published.kind,published.reason)
		return false
	if _work.input.declarations.has("base/item"):
		var state: Dictionary = _work.input.payloads["base/quest"].state
		_work.declarations_open = true
		var installed: Dictionary = core.items.persistence.install_quest_work(self,_work.ticket,core.quests.persistence.unpack(state.items.duplicate(true),[]))
		_work.declarations_open = false
		if not installed.ok:
			_fail(installed.kind,installed.reason)
			return false
		if not _register("base/item",installed.identities): return false
	_work.item_published = true
	return true

func _fail(kind: String, reason: String) -> void:
	var ticket: Dictionary = _work.ticket.duplicate(true)
	_work.result = failure(kind,reason)
	_work.result.phase = PHASES[_work.phase]
	_work.result.participant = _work.get("participant","")
	_core.get_ref().complete_reconstruction(ticket,_work.result.duplicate(true))

func _fail_stale_active() -> void:
	var core: RefCounted = _core.get_ref()
	if core != null and not _work.is_empty() and core.ticket() == _work.ticket and core.snapshot().phase in ["baseline","initializing"]:
		_fail("stale_candidate","Native replacement lost its required provider, input lease or locked content.")

func result(ticket: Dictionary) -> Dictionary:
	return _work.result.duplicate(true) if not _work.is_empty() and _work.ticket == ticket else {}

func participant_current(owner: Object, packet: Dictionary) -> bool:
	return Thread.is_main_thread() and _current() and not _work.awaiting.is_empty() and _work.awaiting.owner == owner and _work.awaiting.request == packet and _work.awaiting.dispatched

## WORLD needs the current in-flight positions before geometry is sealed.
## Project only owner-validated, unfinished work from this reconstruction.
func exterior_demand(owner: Object, packet: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if owner != core.world or packet.phase != "geometry" or not participant_current(owner,packet):
		return failure("stale_candidate","Stale exterior geometry request.")
	var records: Dictionary = _work.input.payloads
	var arrows: Dictionary = records.get("base/arrows",{}).get("flights",{})
	var spells: Dictionary = records.get("base/magic",{}).get("casting",{}).get("flights",{})
	var people: Dictionary = records.get("base/civilians",{})
	var offset: Vector3 = core.world.spatial.translation
	return {"ok":true,"sweeps":core.archery.flight_demand(arrows,0.0)+core.casting.flight_demand(spells,0.0)+core.civilians.persistence.sweeps(people,offset)}

func early_ready(ticket: Dictionary) -> bool:
	return _current() and _work.ticket == ticket and _work.phase == 1 and _work.next == 0 and _work.awaiting.is_empty()

func retire(ticket: Dictionary) -> void:
	if not _work.is_empty():
		if _work.ticket != ticket: return
		_work.clear()
	elif not _plan.is_empty() and _plan.ticket != ticket: return
	_plan.clear()

func dispose() -> void:
	_plan.clear()
	_work.clear()
