extends RefCounted
## One accepted QUEST reward operation. The quest keeps this object only
## while the payable is outstanding, and advances its own phase on delivery.
var _owner: WeakRef
var _intent := {}
var _payable := {}
var _closed := false

func _init(owner: RefCounted, binding: Dictionary) -> void:
	_owner = weakref(owner)
	_intent = binding.duplicate(true)

func _valid(owner: RefCounted) -> bool:
	return not _closed and owner!=null and _owner.get_ref()==owner and _intent.get("issuer") is String \
		and _intent.get("operation") is String and not _intent.operation.is_empty() \
		and _intent.get("amount") is int and _intent.amount>=0 and _intent.amount<=2147483647 \
		and _intent.get("mode") in ["generated","fixed","ranged"] and owner.guild_reward_current(_intent.duplicate(true))

func settle(owner: RefCounted, benefits: RefCounted) -> Dictionary:
	if not _valid(owner): return {"ok":false}
	if not _payable.is_empty(): return _payable.duplicate(true)
	var result: Dictionary = benefits.adjusted(_intent.issuer,_intent.amount,_intent.mode)
	if not result.ok or not owner.guild_reward_current(_intent.duplicate(true)): return {"ok":false}
	_payable = result.merged({"operation":_intent.operation})
	return _payable.duplicate(true)

func pending(owner: RefCounted) -> Dictionary:
	if _owner.get_ref()!=owner or _closed: return {}
	return {"intent":_intent.duplicate(true),"payable":_payable.duplicate(true)}

func restore(owner: RefCounted, saved: Dictionary) -> bool:
	if not _valid(owner) or saved.size()!=2 or saved.get("intent")!=_intent or not _payable.is_empty(): return false
	var p: Variant = saved.get("payable")
	if not p is Dictionary or p.get("issuer")!=_intent.issuer or p.get("operation")!=_intent.operation or p.get("base")!=_intent.amount or not p.get("price") is int or p.price<0 or p.price>2147483647 or p.get("adjustment")!=p.price-_intent.amount: return false
	if p.size()!=8 or p.get("ok")!=true or p.get("set") not in ["ordinary","vampire"] or not p.get("sources") is Array or (_intent.mode=="generated" and p.price==0): return false
	var seen := {}
	for row in p.sources:
		if not row is Dictionary or row.size()!=3 or not row.get("guild") is String or seen.has(row.guild): return false
		if not row.get("rank") is int or row.rank<0 or not row.get("instance") is int or row.instance<=0: return false
		seen[row.guild] = true
	_payable = p.duplicate(true)
	return true

func acknowledge(owner: RefCounted, delivered: Dictionary) -> bool:
	if _closed or owner!=_owner.get_ref() or _payable.is_empty() or delivered!=_payable: return false
	_payable = {}
	_intent = {}
	_closed = true
	return true
