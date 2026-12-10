extends RefCounted
## MAGIC owns finite pools. A prepared debit exists only while CHAR is settling
## that exact health request, including unfinished lethal prevention. No receipt
## remains here after health commitment, cancellation or scope retirement.
var _owner: WeakRef
var _pending := {}
func _init(owner: RefCounted) -> void: _owner = weakref(owner)
func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"shield_boundary","reason":reason}
static func category(domain: String, request: Dictionary) -> String:
	return "magic" if domain == "MAGIC" else "fall" if domain == "MOVE" and request.attribution.cause == "fall" else "physical"
static func valid_summary(value: Variant, amount: int) -> bool:
	var N = preload("res://scripts/data/actor_input_formats.gd")
	return value is Dictionary and value.size() == 3 and value.has_all(["absorbed","damage","category"]) and N.integer(value.absorbed,1,amount) and N.integer(value.damage,0,amount) and int(value.absorbed)+int(value.damage) == amount and value.category in ["physical","magic","fall"]
func prepare(caller: Object, request: Dictionary, domain: String) -> Dictionary:
	var a: RefCounted = _owner.get_ref(); var c: RefCounted = a._core.get_ref()
	if caller != c.actors or not caller.protection_request_current(request,"prepare"): return fail("Current CHAR preparation required.")
	if not _pending.is_empty():
		return {"ok":true,"amount":_pending.summary.damage,"shield":_pending.summary.duplicate(true)} if _pending.request == request else fail("A previous protected health boundary still needs settlement.")
	if request.action != "damage" or request.pool != "health" or request.amount == 0: return {"ok":true,"amount":request.amount}
	var records: Dictionary = a._states.get(request.actor,{})
	var kind := category(domain,request); var ids := []
	for id: String in a.effective_ids(records):
		var r: Dictionary = records[id]
		if r.model.action == "shield" and kind in r.model.shield.coverage and int(r.shield.remaining) > 0: ids.append(id)
	if ids.is_empty(): return {"ok":true,"amount":request.amount}
	if not a._change.is_empty() or a._publishing or a._revision >= 9007199254740990: return fail("Settle source publication before Shield intake.")
	ids.sort_custom(func(x: String,y: String): return int(records[x].model.shield.priority) < int(records[y].model.shield.priority) if records[x].model.shield.priority != records[y].model.shield.priority else int(records[x].order) < int(records[y].order))
	var left: int = request.amount; var debits := []
	for id: String in ids:
		var r: Dictionary = records[id]; var amount := mini(left,int(r.shield.remaining))
		if amount == 0: break
		debits.append({"id":id,"before":int(r.shield.remaining),"amount":amount}); left -= amount
	var summary := {"absorbed":int(request.amount)-left,"damage":left,"category":kind}
	_pending = {"request":request.duplicate(true),"summary":summary,"revision":a._revision,"debits":debits}
	return {"ok":true,"amount":left,"shield":summary.duplicate(true)}
func commit(caller: Object, request: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref(); var c: RefCounted = a._core.get_ref()
	if caller != c.actors or not caller.protection_request_current(request,"commit"): return fail("Current CHAR commitment required.")
	if _pending.is_empty(): return {"ok":true}
	if _pending.request != request or a._revision != _pending.revision: return fail("Exact protected health commitment required.")
	var records: Dictionary = a._states.get(request.actor,{})
	for debit: Dictionary in _pending.debits:
		if not records.has(debit.id) or int(records[debit.id].shield.remaining) != debit.before: return fail("Prepared Shield source changed before health commitment.")
	# No callback or fallible operation follows this owner write before CHAR's
	# corresponding local health publication. Mutate only these records: an
	# enclosing periodic pulse may still hold another contribution's reference.
	for debit: Dictionary in _pending.debits:
		var r: Dictionary = records[debit.id]
		r.shield.remaining = int(r.shield.remaining)-int(debit.amount)
		if r.shield.remaining == 0 and r.model.shield.depletion == "expire": records.erase(debit.id)
	if records.is_empty(): a._states.erase(request.actor)
	a._revision += 1; a._reindex(request.actor); _pending.clear()
	return {"ok":true}
func notify(caller: Object, request: Dictionary) -> void:
	var a: RefCounted = _owner.get_ref()
	if caller == a._core.get_ref().actors and caller.protection_request_current(request,"notify"): a.changed.emit(request.actor)
func cancel(caller: Object, request: Dictionary) -> void:
	if caller == _owner.get_ref()._core.get_ref().actors and caller.protection_request_current(request,"cancel") and _pending.get("request") == request: _pending.clear()
func retire() -> void: _pending.clear()
