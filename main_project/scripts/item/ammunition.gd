extends RefCounted
## ITEM's finite carried units. Only genuinely unfinished consume/recovery
## deliveries are retained; COMBAT releases each after accepting the result.
var _owner: WeakRef
var _deliveries := {}
func _init(owner: RefCounted) -> void: _owner = weakref(owner)
func authority() -> RefCounted: return _owner.get_ref()
func core() -> RefCounted: return authority()._core.get_ref()
func fail(kind: String) -> Dictionary: return {"ok":false,"kind":kind}
func _authorized(owner: Object, request: Dictionary) -> bool:
	return owner == core().archery and owner.item_request_current(request) and request.get("session") == authority()._scope
static func eligibility(r: Dictionary, policy: Dictionary, now: int) -> String:
	if r.kind != "ammo" or not policy.ammo.has(r.profile) or r.state.quest or r.quantity <= 0 or (r.state.summoned and int(r.state.expiry) <= now): return "ineligible"
	if r.state.enchanted or not r.state.bindings.is_empty() or not r.state.resources.is_empty() or not r.state.contents.is_empty(): return "required-provider"
	return "eligible"
func select(scope: String, actor: String, policy: Dictionary) -> Dictionary:
	var a := authority()
	if scope != a._scope or scope != core().snapshot().session: return fail("stale_ammunition")
	var access: Dictionary = a.utility._access(actor)
	if not access.ok: return access
	if not access.available: return {"ok":true,"available":false,"units":[]}
	var rows := []; var now: int = core().calendar.query().timestamp
	for key: String in a.collections._members.get(a.collections._key(access.inventory),{}):
		var r: Dictionary = a._possessions[key]
		var eligible := eligibility(r,policy,now)
		if eligible == "ineligible": continue
		# Required payload executors cannot be silently dropped by physical ammo.
		if eligible == "required-provider": return fail("required_ammo_payload_provider")
		rows.append({"key":key,"record":r,"tier":0 if r.state.summoned else 1,"priority":int(r.state.expiry) if r.state.summoned else int(policy.ammo[r.profile])})
	rows.sort_custom(func(x,y): return x.tier < y.tier if x.tier != y.tier else x.priority < y.priority if x.priority != y.priority else a._allocator.less(x.record.id,y.record.id))
	var units := []
	for row: Dictionary in rows:
		for i in mini(int(row.record.quantity),int(policy.volley)-units.size()):
			units.append({"key":row.key,"id":row.record.id.duplicate(true),"profile":row.record.profile,"state":row.record.state.duplicate(true),"inventory":access.inventory.duplicate(true)})
		if units.size() == int(policy.volley): break
	return {"ok":true,"available":not units.is_empty() and (policy.partial or units.size() == int(policy.volley)),"units":units}
func consume(owner: Object, request: Dictionary) -> Dictionary:
	if not _authorized(owner,request): return fail("unauthorized_arrow_consumption")
	if _deliveries.has(request.operation): return _deliveries[request.operation].result.duplicate(true) if _deliveries[request.operation].request == request else fail("changed_arrow_consumption")
	var a := authority(); var unit: Dictionary = request.unit
	var record: Dictionary = a._possessions.get(unit.key,{})
	if record.is_empty() or record.id != unit.id or record.profile != unit.profile or record.state != unit.state or record.custody.container != unit.inventory or record.quantity <= 0: return fail("release_ammunition_changed")
	if record.state.quest or (record.state.summoned and int(record.state.expiry) <= int(core().calendar.query().timestamp)): return fail("release_ammunition_changed")
	if not a._begin(request): return fail("ammunition_owner_busy")
	var payload: Dictionary = record.duplicate(true); payload.quantity = 1
	# The spent unit has a distinct identity even when split from a stack. Its
	# possession record is held by the flight, never simultaneously in custody.
	var allocated: Dictionary = a._allocator.allocate(record.identity_category)
	if not allocated.ok: return a._end(allocated)
	payload.id = allocated.id; payload.custody = {}; payload.revision = 1
	record.quantity -= 1; record.revision += 1
	if record.quantity == 0:
		a._possessions.erase(unit.key); a.collections._members[a.collections._key(unit.inventory)].erase(unit.key); a.utility.retire_identity(unit.key)
	a.collections._containers[a.collections._key(unit.inventory)].revision += 1
	a.utility._reorder(unit.inventory)
	var result := {"ok":true,"payload":payload}
	_deliveries[request.operation] = {"request":request.duplicate(true),"result":result}
	a._end({"ok":true})
	if owner._fault("ammo_after_consume"): return fail("arrow_consumption_ack_lost")
	return result.duplicate(true)
func recover(owner: Object, request: Dictionary) -> Dictionary:
	if not _authorized(owner,request): return fail("unauthorized_arrow_recovery")
	if _deliveries.has(request.operation): return _deliveries[request.operation].result.duplicate(true) if _deliveries[request.operation].request == request else fail("changed_arrow_recovery")
	var payload: Dictionary = request.payload
	if payload.state.summoned: return {"ok":true,"kind":"summoned-loss"}
	var a := authority(); var access: Dictionary = a.utility._access(request.target)
	if not access.ok: return access
	if not access.available: return {"ok":true,"kind":"no-receiving-custody"}
	if not a._begin(request): return fail("ammunition_owner_busy")
	var record: Dictionary = payload.duplicate(true)
	record.custody = {"owner":access.custody,"context":access.context,"container":access.inventory.duplicate(true)}
	var key: String = a.collections._key(record.id)
	if a._possessions.has(key): return a._end(fail("duplicate_arrow_identity"))
	var admitted: Dictionary = a.capacity.validate(access.owner.get_ref(),{"session":request.session,"context":access.context},{key:record})
	if a._scope != request.session: return fail("retired_arrow_receiving_custody")
	if not admitted.ok: return a._end(admitted) # Technical/rejected intake is explicit.
	var fresh: Dictionary = a.utility._access(request.target)
	# _access creates a new WeakRef wrapper for NPCs. Compare the actual owner
	# and stable custody, never wrapper object identity.
	if not owner.item_request_current(request) or not fresh.get("ok",false) or not fresh.get("available",false) or fresh.owner.get_ref() != access.owner.get_ref() or fresh.context != access.context or fresh.custody != access.custody or fresh.inventory != access.inventory: return a._end(fail("arrow_receiving_custody_changed"))
	a._possessions[key] = record; a.collections._members[a.collections._key(access.inventory)][key] = true
	a.collections._containers[a.collections._key(access.inventory)].revision += 1; a.utility._reorder(access.inventory)
	var result := {"ok":true,"kind":"recovered","item":record.id.duplicate(true),"target":request.target}
	_deliveries[request.operation] = {"request":request.duplicate(true),"result":result}
	a._end({"ok":true})
	if owner._fault("ammo_after_recovery"): return fail("arrow_recovery_ack_lost")
	return result.duplicate(true)
func release(owner: Object, request: Dictionary) -> bool:
	if not _authorized(owner,request): return false
	if _deliveries.has(request.operation) and _deliveries[request.operation].request != request: return false
	_deliveries.erase(request.operation); return true
func retire(_scope: String) -> void: _deliveries.clear()
