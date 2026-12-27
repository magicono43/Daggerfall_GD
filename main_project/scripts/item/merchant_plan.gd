extends RefCounted
## ITEM stages all physical deltas under one scoped collection authority.
const A = preload("res://scripts/item/accounting.gd")
const IDs = preload("res://scripts/item/identity_allocator.gd")

static func rate_for(terms: Dictionary, paper: Dictionary, area: String, unit: String) -> Dictionary:
	if not terms.regions.has(area): return {}
	var pair: Array = terms.regions[area]
	return {"region":area,"institution":terms.institution,"issuer":paper.issuer,"provider":paper.provider,
		"face_unit":paper.unit,"local_unit":unit,"numerator":int(pair[0]),"denominator":int(pair[1]),"rounding":terms.rounding}

# Both reads and writes build new records. No plan survives this call.
static func preview(a, trade, lines: Array, price: Dictionary, area: String) -> Dictionary:
	return _run(a,trade,lines,price,area,{})

static func settle(a, trade, offer: Dictionary) -> Dictionary:
	if not a.stock._posted.is_empty() or not trade.committing(offer): return A.fail("obsolete")
	return _run(a,trade,offer.lines,offer.price,offer.terms.area,offer)

static func storage(a, name: String) -> Dictionary:
	var c: RefCounted = a._core.get_ref()
	var view: Dictionary = c.interactions.player_inventory_context(a._scope,c.player_actor)
	if not view.ok or view.requester.get_ref()!=c.provider: return A.fail("unauthorized")
	var req := {"session":a._scope,"context":view.context.context,"request":"merchant-storage"}
	var id: Dictionary = view.context.inventory
	if name!="carried":
		id = {}
		for container in a.collections._containers.values():
			if container.context!=name: continue
			if not id.is_empty(): return A.fail("unauthorized")
			id = container.id
		if id.is_empty(): return A.fail("wagon_unavailable")
		req.context = name
	var result: Dictionary = a.collections._container(c.provider,req,id)
	if not result.ok: return result
	var auth: Dictionary = result.authorization
	var binding: Dictionary = auth.get("capacity",{})
	if auth.id!=req.context or binding.get("kind")!=("carried" if name=="carried" else "wagon"): return A.fail("unauthorized")
	if binding.actor!=c.player_actor or (name=="carried" and auth.custody!="m2-player"): return A.fail("unauthorized")
	return result

static func _run(a, trade, lines: Array, price: Dictionary, area: String, accepted: Dictionary) -> Dictionary:
	var c: RefCounted = a._core.get_ref()
	if c.world.trade!=trade or not trade.planning() or not a._operation.is_empty() or a.visit_custody.paused(): return A.fail("busy")
	var binding: int = c.interactions.player_inventory_binding()
	var rev: int = a.inventory_revision()
	var writing := not accepted.is_empty()
	if binding==0 or (writing and rev!=accepted.inventory_revision): return A.fail("obsolete")
	var options: Dictionary = trade.options()
	var buy: bool = price.direction=="buy"
	var pay: String = options.funding if buy else options.proceeds
	var goods: String = options.delivery if buy else options.sale_source
	var req := {"session":a._scope,"request":"merchant-"+str(trade.sequence())+"-"+str(trade._serial),"action":"merchant","actor":c.player_actor}
	if writing:
		if not a._begin(req): return A.fail("busy")
	else:
		a._operation = {"session":a._scope,"request":req.request,"serial":rev}
	var wallet := storage(a,pay)
	var dest := wallet if goods==pay else storage(a,goods)
	var result := A.fail("unauthorized")
	if wallet.ok and dest.ok and trade.planning():
		req.context = wallet.record.context
		var sources := {}
		for line in lines:
			if buy: sources[line.custody.context] = line.custody.container
			elif line.disposition.mode=="buyback": sources[line.disposition.context] = line.disposition.inventory
		a.stock.exchange = {"request":req.duplicate(),"lock":a._operation.duplicate(),"sources":sources}
		var work := {"plan":{},"categories":[],"moves":[],"issued":[],"originals":{},"options":options,"writing":writing}
		result = _plan(a,c.provider,req,wallet,dest,lines,price,area,work)
		if result.ok and writing:
			if result!=accepted.terms: result = A.fail("stale_admission")
			else: result = _commit(a,trade,req,work,accepted,binding)
	else: result = wallet if not wallet.ok else (dest if not dest.ok else result)
	a.stock.exchange = {}
	if writing: return a._end(result)
	a._operation = {}
	if not trade.planning() or c.interactions.player_inventory_binding()!=binding: return A.fail("obsolete")
	return result

static func _commit(a, trade, req: Dictionary, work: Dictionary, offer: Dictionary, binding: int) -> Dictionary:
	var c: RefCounted = a._core.get_ref()
	var fence := func():
		if not trade.final_current(offer) or c.interactions.player_inventory_binding()!=binding: return A.fail("stale_admission")
		for key in work.originals:
			if a._possessions.get(key)!=work.originals[key]: return A.fail("stale_item")
		return {"ok":true}
	var guard := func(): return A.fail("stale_admission") if trade._interrupted("guard") else {"ok":true}
	var posted: Dictionary = a.collections._commit(c.provider,req,work.plan,work.categories,"merchant",guard,fence,work.capacity)
	if not posted.ok: return posted
	# _commit has replaced provisional IDs on these exact staged records.
	var transfers := []
	for move in work.moves:
		transfers.append({"source":move.line.id.duplicate(),"quantity":move.line.quantity,"from":move.line.custody.duplicate(true),
			"id":move.entry.get("id",move.line.id).duplicate(),"to":move.entry.get("custody",{"retired":true}).duplicate(true)})
	var payout := []
	for entry in work.issued:
		payout.append({"id":entry.id.duplicate(),"quantity":entry.quantity,"money":entry.money.duplicate(true),"to":entry.custody.duplicate(true)})
	a.stock._posted = {"operation":offer.operation,"result":{"ok":true,"transfers":transfers,"issued":payout,"serial":posted.serial}}
	return {"ok":true,"committed":true}

static func _plan(a, owner, req: Dictionary, wallet: Dictionary, dest: Dictionary, lines: Array, price: Dictionary, area: String, work: Dictionary) -> Dictionary:
	var auth: Dictionary = wallet.authorization
	if not auth.has("money") or not a.money.permits(auth.money,"tender"): return A.fail("unauthorized")
	var mapping: Dictionary = a.money.gold_formula_amount(owner,req,price.amount)
	if not mapping.ok: return mapping
	var profiles: RefCounted = a.capacity
	var paper: Dictionary = profiles.policy("merchant-letter","letter")
	var terms: Dictionary = profiles.policy("merchant-rates","merchant-rates")
	var money: Dictionary = profiles.policy(auth.money.profile,"money")
	if not paper.ok or not terms.ok or not money.ok: return A.fail("missing_definition")
	var buying: bool = price.direction=="buy"
	var fee: Dictionary = a.money.gold_formula_amount(owner,req,price.policy.fee if buying else 0)
	if not fee.ok: return fee
	var total := A.add(mapping.value,fee.value)
	if not total.ok: return total
	var rate := rate_for(terms.value,paper.value,area,mapping.unit)
	var plan: Dictionary = work.plan
	var inventory: Dictionary = wallet.record.id
	var records: Array = []
	for key in a.collections._members[a.collections._key(inventory)]:
		var r: Dictionary = a._possessions[key]
		if not r.has("money") or (buying and r.money.form not in work.options.forms): continue
		if not a.collections.access(owner,req,r).ok or not a.collections._state_check(owner,req,r,"tender").ok: return A.fail("unauthorized")
		records.append(r)
		if work.get("writing",false): work.originals[key] = r.duplicate(true)
	records.sort_custom(func(x,y):return IDs.less(x.id,y.id))
	var funding: Dictionary = a.money.funding(records,money.value,total.value if buying else 0,[] if rate.is_empty() else [rate])
	if not funding.ok: return funding.merged({"fees":fee.value,"price":mapping.value,"total":total.value,"unit":mapping.unit})
	var result := {"ok":true,"destination":(dest.record.id if buying else inventory).duplicate(),"context":req.context,"area":area,"institution":terms.value.institution,
		"available":funding.available,"coins":funding.coins,"price":mapping.value,"unit":mapping.unit,"fees":fee.value,"options":work.options,
		"total":total.value,"coin_debit":funding.offered,"face_debits":funding.debits,"payments":[],"change":0,"wallet":inventory.duplicate(),
		"form":"none","amount":0,"coin_count":0,"revision":wallet.record.revision,"goods_revision":dest.record.revision}
	for debit in funding.debits:
		var r: Dictionary = a._possessions[a._id_key(debit.id)]
		a.money._reduce(r,debit.face,plan)
		debit.remaining = r.money.remaining-debit.face
		debit.revision = r.revision
	for r in records:
		if r.money.form!="coin": continue
		var count := mini(r.quantity,funding.selected.get(r.profile,0))
		if count==0: continue
		a.money._reduce(r,count,plan)
		result.payments.append({"id":r.id.duplicate(),"quantity":count,"profile":r.profile,"revision":r.revision})
		funding.selected[r.profile] -= count
	for line in lines:
		var staged := _goods(a,owner,req,dest,line,buying,work)
		if not staged.ok: return staged
	if buying or total.value==0: return _admit(a,owner,req,work,result)
	var mode: String = work.options.payout
	if mode=="auto":
		var gold := _payout(a,owner,req,wallet,work,result,rate,paper,total.value)
		if gold.ok or gold.kind not in ["admission_rejected","entry_limit","quantity_overflow","overflow","unsupported_unit"]: return gold
		mode = "letter"
	var cash: int = total.value if mode=="coin" else 0
	if mode=="split":
		cash = total.value*work.options.split/100
		if cash==0: return A.fail("unsupported_unit")
	return _payout(a,owner,req,wallet,work,result,rate,paper,cash)

static func _goods(a, owner, req: Dictionary, dest: Dictionary, line: Dictionary, buying: bool, work: Dictionary) -> Dictionary:
	var key: String = a._id_key(line.id)
	var r: Dictionary = a._possessions.get(key,{})
	if r.is_empty() or r.custody!=line.custody or r.revision!=line.revision or line.quantity<1 or r.quantity<line.quantity: return A.fail("obsolete")
	if work.get("writing",false): work.originals[key] = r.duplicate(true)
	var local := req.merged({"context":r.custody.context},true)
	if not a.collections.access(owner,local,r).ok: return A.fail("unauthorized")
	var state: Dictionary = a.collections._state_check(owner,local,r,"merchant-offer")
	if not state.ok: return state
	var target: Dictionary = dest.record
	var move := {"line":line,"entry":{}}
	work.moves.append(move)
	if not buying:
		if r.custody.container!=dest.record.id: return A.fail("unauthorized")
		if line.disposition.mode=="retire":
			var policy: Dictionary = a.collections._policy(r)
			if not policy.ok or (line.quantity<r.quantity and not policy.eligible): return A.fail("unsupported_split")
			a.money._reduce(r,line.quantity,work.plan)
			return {"ok":true}
		var found: Dictionary = a.collections._container(owner,req,line.disposition.inventory)
		if not found.ok: return found
		target = found.record
	var incoming := {}
	var moved: Dictionary = a.collections._move_plan(owner,local.merged({"mode":"no_stack","quantity":line.quantity}),r,target,incoming,work.categories)
	if not moved.ok: return moved
	for id in incoming:
		var entry: Dictionary = incoming[id]
		work.plan[id] = entry
		if entry.is_empty() or entry.custody.container!=target.id: continue
		move.entry = entry
		var p: Dictionary = entry.state.provenance
		if buying:
			if p.has("stock-soul"): p["contained-soul"] = p["stock-soul"]
			for tag in ["stock-soul","stock-day","merchandise","merchant-sold","sold-day","sold-by"]: p.erase(tag)
		else:
			p["merchant-sold"] = target.context
			p["sold-day"] = str(line.disposition.day)
			p["sold-by"] = line.disposition.seller
	return {"ok":not move.entry.is_empty(),"kind":"invalid"}

static func face_for(total: int, rate: Dictionary) -> Dictionary:
	if rate.is_empty() or total%int(rate.numerator)!=0: return A.fail("unsupported_rate")
	return A.multiply(total/int(rate.numerator),int(rate.denominator))

static func _payout(a, owner, req, wallet, work: Dictionary, terms: Dictionary, rate: Dictionary, paper: Dictionary, cash: int) -> Dictionary:
	var result := terms.duplicate()
	var attempt := work.duplicate()
	attempt.plan = work.plan.duplicate()
	attempt.categories = work.categories.duplicate()
	attempt.issued = []
	var auth: Dictionary = wallet.authorization
	if cash>0:
		var coin: Dictionary = a.capacity.policy("gold","denomination")
		if not coin.ok or coin.value.unit!=result.unit or "gold" not in auth.money.coins or cash%int(coin.value.value)!=0: return A.fail("unsupported_unit")
		var count: int = cash/int(coin.value.value)
		if not A.integer(count,1,2147483647): return A.fail("quantity_overflow")
		_issue(a,req,wallet,attempt,coin,"gold","coin",count,0)
		result.form = "coin"
		result.coin_count = count
		result.amount = count
	if cash<result.total:
		if rate.is_empty() or paper.value.unit!="gold" or paper.value.provider!=auth.money.provider or "merchant-letter" not in auth.money.letters: return A.fail("unsupported_rate")
		var face := face_for(result.total-cash,rate)
		if not face.ok: return face
		_issue(a,req,wallet,attempt,paper,"merchant-letter","letter",1,face.value)
		result.form = "letter" if cash==0 else "split"
		result.rate = rate
		result.amount = face.value
		result.issuer = paper.value.issuer
	result.weight = int(attempt.issued.back().weight_nanokg)
	result.profile = attempt.issued.back().profile
	var accepted := _admit(a,owner,req,attempt,result)
	if accepted.ok: work.merge(attempt,true)
	return accepted

static func _issue(a, req, wallet, work, policy, profile, form, quantity, face) -> void:
	var r: Dictionary = a.money._instrument_record(req.merged({"profile":profile,"quantity":quantity,"face":face}),wallet.authorization,policy,form).record
	r.id = {"category":r.identity_category,"number":"pending-"+str(work.categories.size())}
	work.categories.append(r.identity_category)
	r.custody.container = wallet.record.id
	work.plan[a._id_key(r.id)] = r
	work.issued.append(r)

static func _admit(a, owner, req, work: Dictionary, result: Dictionary) -> Dictionary:
	if work.plan.size()>a.collections.MAX_PLAN_ENTRIES: return A.fail("entry_limit")
	var accepted: Dictionary = a.collections._admit(owner,req,work.plan)
	if not accepted.ok: return accepted
	var capacity: Dictionary = a.capacity.validate(owner,req,work.plan,true)
	if not capacity.ok: return capacity.merged({"price":result.price,"fees":result.fees,"total":result.total,
		"available":result.available,"unit":result.unit})
	work.capacity = capacity
	var key: String = a.collections._key(result.destination)
	if capacity.facts.is_empty(): return A.fail("capacity_unbound")
	var fact: Dictionary = capacity.facts.get(key,capacity.facts.values().front())
	return result.merged({"before":fact.load,"after":fact.planned_load,"capacity":fact.capacity,"loads":capacity.facts})
