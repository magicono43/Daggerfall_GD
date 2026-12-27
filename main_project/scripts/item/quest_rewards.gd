extends RefCounted
## ITEM's private incoming units. Escrow is deliberately outside all
## collection indexes. Delivery moves the reserved ID or reports its merge.
const A = preload("res://scripts/item/accounting.gd")
const Merchant = preload("res://scripts/item/merchant_plan.gd")
var _owner: WeakRef
var held := {}
var deliveries := {}

func _init(owner: RefCounted) -> void:
	_owner = weakref(owner)

func reset() -> void:
	held.clear()
	deliveries.clear()

func reserve(r, op: Dictionary) -> Dictionary:
	var a = _owner.get_ref()
	if not r.rewards.authorized(op) or a._core.get_ref().quests!=r or op.entry.verb!="item": return {}
	if held.has(op.id): return held[op.id].record.duplicate(true) if held[op.id].input==op else {}
	if deliveries.has(op.id) or not a._begin(op): return {}
	var result := _construct(a,op)
	if not result.is_empty() and r.rewards.authorized(op):
		held[op.id] = {"input":op.duplicate(true),"record":result}
		return a._end(result.duplicate(true))
	return a._end({})

func _construct(a, op: Dictionary) -> Dictionary:
	var e: Dictionary = op.entry
	var info: Dictionary = a._profile(e.profile)
	if not info.ok or not preload("res://scripts/quest/reward_spec.gd").valid_profile(e,info.profile): return {}
	var p: Dictionary = info.profile
	var request := {"profile":e.profile,"quantity":e.quantity,"body":p.bodies[0],"category":"weapon" if p.type=="weapon" else "neutral"}
	if op.material!="-": request.material = op.material
	var built: Dictionary = a._calculate(request,{"pool":[e.profile],"worn":false})
	if not built.ok: return {}
	var record: Dictionary = built.record
	var allocated: Dictionary = a._allocator.allocate(record.identity_category)
	if not allocated.ok: return {}
	record.id = allocated.id
	record.revision = 1
	record.custody = {"owner":"quest","context":"reward"}
	return record

func _guard(r, op: Dictionary, access: Dictionary) -> Dictionary:
	var a = _owner.get_ref()
	if not r.rewards.authorized(op) or a._core.get_ref().quests!=r: return A.fail("stale_session")
	var live: Dictionary = a.quest.inventory()
	if live.is_empty() or live.player!=access.player or live.container.id!=access.container.id or live.container.revision!=access.container.revision: return A.fail("stale_world_access")
	if op.entry.verb=="item" and held.get(op.id,{}).get("input")!=op: return A.fail("obsolete")
	return {"ok":true}

func apply(r, op: Dictionary, reconcile: bool) -> Dictionary:
	var a = _owner.get_ref()
	if not r.rewards.authorized(op) or a._core.get_ref().quests!=r: return A.fail("obsolete")
	if op.entry.verb!="item" and not r.rewards.economy.accepts(op): return A.fail("unauthorized")
	if deliveries.has(op.id):
		var old: Dictionary = deliveries[op.id]
		return old.result.duplicate(true) if old.input==op else A.fail("conflict")
	if reconcile: return A.fail("absent")
	var access: Dictionary = a.quest.inventory()
	if access.is_empty(): return A.fail("access")
	var req: Dictionary = access.context.merged({"action":"quest","request":op.id},true)
	if not a._begin(req): return A.fail("busy")
	var result := _plan(a,r,op,access,req)
	if result.get("committed",false):
		deliveries[op.id] = {"input":op.duplicate(true),"result":result.duplicate(true)}
		held.erase(op.id)
	return a._end(result)

func _plan(a, r, op: Dictionary, access: Dictionary, req: Dictionary) -> Dictionary:
	var plan := {}
	var categories := []
	var terms := {}
	var e: Dictionary = op.entry
	if e.verb=="item":
		if held.get(op.id,{}).get("input")!=op: return A.fail("obsolete")
		var record: Dictionary = held[op.id].record
		terms = {"source":record.id,"quantity":record.quantity,"profile":record.profile,"material":record.material}
		var move := _insert(a,access,req,record,plan,categories)
		if not move.ok: return move
	else:
		var auth: Dictionary = a.context(access.player,req)
		if not auth.ok or auth.value.custody!="m2-player" or not auth.value.has("money") or not a.money.permits(auth.value.money,"tender"): return A.fail("unauthorized")
		var money: Dictionary = a.capacity.policy(auth.value.money.profile,"money")
		if not money.ok: return money
		if e.verb=="gold":
			var coin: Dictionary = a.capacity.policy("gold","denomination")
			var amount: Dictionary = a.money.gold_formula_amount(access.player,req,op.amount)
			if not amount.ok or not coin.ok or "gold" not in auth.value.money.coins or amount.unit!=coin.value.unit or amount.value%int(coin.value.value)!=0: return A.fail("invalid_money")
			var count: int = amount.value/int(coin.value.value)
			if count<1 or count>2147483647: return A.fail("overflow")
			var fresh: Dictionary = a.money._instrument_record(req.merged({"quantity":count,"profile":"gold"},true),auth.value,coin,"coin").record
			fresh.id = {"category":"stack","number":"pending-0"}
			categories.append("stack")
			var move := _insert(a,access,req,fresh,plan,categories)
			if not move.ok: return move
			if not plan.has(a._id_key(fresh.id)): categories.clear()
			terms = {"amount":op.amount,"quantity":count,"unit":amount.unit,"value":amount.value}
		elif e.verb=="pay":
			var quote := _payment(a,access,req,op,money.value,plan)
			if not quote.ok: return quote
			terms = quote.terms
			if terms!=op.get("accepted"): return {"ok":false,"kind":"confirm","quote":terms}
		else: return A.fail("unauthorized")
	var result: Dictionary = a.collections._commit(access.player,req,plan,categories,"quest",Callable(),_guard.bind(r,op,access))
	if result.ok: result.terms = terms
	return result

func _insert(a, access: Dictionary, req: Dictionary, record: Dictionary, plan: Dictionary, categories: Array) -> Dictionary:
	var move: Dictionary = a.collections._move_plan(access.player,req.merged({"quantity":record.quantity,"mode":"automatic"},true),record,access.container,plan,categories)
	# A full merge retires the escrow ID. There is no indexed source row.
	var key: String = a._id_key(record.id)
	if plan.get(key,{}).is_empty(): plan.erase(key)
	return move

func _payment(a, access: Dictionary, req: Dictionary, op: Dictionary, money: Dictionary, plan: Dictionary) -> Dictionary:
	var e: Dictionary = op.entry
	var total: Dictionary = a.money.gold_formula_amount(access.player,req,e.price+e.fees)
	if not total.ok: return total
	var records: Array = a.collections._records(access.container.id).filter(func(v):return v.has("money") and (v.money.form=="coin" or e.tender=="tender"))
	var rates := []
	if e.tender=="tender" and records.any(func(v):return v.money.form=="letter"):
		var terms: Dictionary = a.capacity.policy("merchant-rates","merchant-rates")
		if not terms.ok: return terms
		var paper: Dictionary = a.capacity.policy(terms.value.letter,"letter")
		if not paper.ok: return paper
		var region: String = op.region
		if region=="": region = a._core.get_ref().world.regional(op.session).get("region","")
		var rate := Merchant.rate_for(terms.value,paper.value,region,money.unit)
		if not rate.is_empty(): rates.append(rate)
	var funded: Dictionary = a.money.funding(records,money,total.value,rates)
	if not funded.ok: return funded
	var covered: int = funded.offered
	for debit in funded.debits:
		var unit: Dictionary = a._possessions[a._id_key(debit.id)]
		if not a.collections.access(access.player,req,unit).ok: return A.fail("access")
		a.money._reduce(unit,debit.face,plan)
		debit.revision = unit.revision
		covered += debit.local
	var coins := []
	for record in records:
		var count := mini(record.quantity,funded.selected.get(record.profile,0))
		if count==0: continue
		if not a.collections.access(access.player,req,record).ok: return A.fail("access")
		a.money._reduce(record,count,plan)
		coins.append({"id":record.id,"quantity":count,"revision":record.revision,"profile":record.profile})
		funded.selected[record.profile] -= count
	if covered!=total.value or funded.selected.values().any(func(n):return n!=0): return A.fail("incomplete")
	return {"ok":true,"terms":{"recipient":op.target,"unit":money.unit,"price":e.price,"fees":e.fees,"change":0,
		"coins":coins,"debits":funded.debits,"cash":funded.offered,"total":covered,"container":access.container.id}}

func acknowledge(op: Dictionary, result: Dictionary) -> bool:
	var prior: Dictionary = deliveries.get(op.id,{})
	return prior.get("input")==op and prior.result==result and deliveries.erase(op.id)
