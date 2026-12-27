extends RefCounted
## ITEM preview only. ECON proves each remote source. Check admission on
## detached carried changes using pending keys, never physical allocation.
const A = preload("res://scripts/item/accounting.gd")
const IDs = preload("res://scripts/item/identity_allocator.gd")

static func rate_for(terms: Dictionary, paper: Dictionary, area: String, unit: String) -> Dictionary:
	if not terms.regions.has(area): return {}
	var pair: Array = terms.regions[area]
	return {"region":area,"institution":terms.institution,"issuer":paper.issuer,"provider":paper.provider,
		"face_unit":paper.unit,"local_unit":unit,"numerator":int(pair[0]),"denominator":int(pair[1]),"rounding":terms.rounding}

static func preview(a, trade, lines: Array, price: Dictionary, area: String) -> Dictionary:
	var c: RefCounted = a._core.get_ref()
	if c.world.trade!=trade or not trade.planning() or not a._operation.is_empty() or a.visit_custody.paused(): return A.fail("busy")
	var binding: int = c.interactions.player_inventory_binding()
	var view: Dictionary = c.interactions.player_inventory_context(a._scope,c.player_actor)
	if not view.ok or view.requester.get_ref()!=c.provider or binding==0: return A.fail("unauthorized")
	var request := {"session":a._scope,"context":view.context.context,"request":"merchant-quote","action":"tender"}
	var dest: Dictionary = a.collections._container(c.provider,request,view.context.inventory)
	if not dest.ok: return dest
	var auth: Dictionary = dest.authorization
	if auth.custody!="m2-player" or auth.id!=request.context or auth.get("capacity",{}).get("kind")!="carried" or not auth.has("money") or not a.money.permits(auth.money,"tender") or "merchant-letter" not in auth.money.letters: return A.fail("unauthorized")
	# An exclusive read operation admits stack formulas without advancing
	# inventory_revision, invalidating capture proofs or creating receipts.
	a._operation = {"session":a._scope,"request":"merchant-quote","serial":a.inventory_revision()}
	var result := _plan(a,c.provider,request,dest,lines,price,area)
	a._operation = {}
	if not trade.planning() or c.interactions.player_inventory_binding()!=binding: return A.fail("obsolete")
	return result

static func _plan(a, owner, req: Dictionary, dest: Dictionary, lines: Array, price: Dictionary, area: String) -> Dictionary:
	var auth: Dictionary = dest.authorization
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
	var plan := {}
	var inventory: Dictionary = dest.record.id
	var records: Array = []
	for key in a.collections._members[a.collections._key(inventory)]:
		var r: Dictionary = a._possessions[key]
		if not r.has("money"): continue
		if not a.collections.access(owner,req,r).ok or not a.collections._state_check(owner,req,r,"tender").ok: return A.fail("unauthorized")
		records.append(r)
	records.sort_custom(func(x,y):return IDs.less(x.id,y.id))
	var funding: Dictionary = a.money.funding(records,money.value,total.value if buying else 0,[] if rate.is_empty() else [rate])
	if not funding.ok: return funding.merged({"fees":fee.value,"price":mapping.value,"total":total.value,"unit":mapping.unit})
	var result := {"ok":true,"destination":inventory.duplicate(),"context":req.context,"area":area,"institution":terms.value.institution,
		"available":funding.available,"coins":funding.coins,"price":mapping.value,"unit":mapping.unit,"fees":fee.value,
		"total":total.value,"coin_debit":funding.offered,"face_debits":funding.debits,"payments":[],"change":0,
		"form":"none","amount":0,"revision":dest.record.revision}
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
	var pending := []
	for line in lines:
		var r: Dictionary = a._possessions.get(a._id_key(line.id),{})
		if r.is_empty() or r.custody!=line.custody or r.revision!=line.revision or r.quantity<line.quantity: return A.fail("obsolete")
		var state: Dictionary = a.collections._state_check(owner,req,r,"merchant-offer")
		if not state.ok: return state
		if buying:
			# Plan an explicit no-stack arrival. Source removal belongs to the
			# checked merchant line, never a general player transfer from a shelf.
			var move := req.merged({"mode":"no_stack","quantity":line.quantity})
			var incoming := {}
			var moved: Dictionary = a.collections._move_plan(owner,move,r,dest.record,incoming,pending)
			if not moved.ok: return moved
			for key in incoming:
				var next: Dictionary = incoming[key]
				if next.is_empty() or next.custody.container!=inventory: continue
				# Full moves would touch remote custody in ordinary admission.
				# Project them under a provisional carried-only key instead.
				next.id = {"category":next.id.category,"number":"pending-"+str(plan.size())}
				plan[a._id_key(next.id)] = next
		else:
			if r.custody.container!=inventory or not a.collections.access(owner,req,r).ok: return A.fail("unauthorized")
			var policy: Dictionary = a.collections._policy(r)
			if not policy.ok or (line.quantity<r.quantity and not policy.eligible): return A.fail("unsupported_split")
			a.money._reduce(r,line.quantity,plan)
	if buying or total.value==0:
		return _admit(a,owner,req,plan,result)
	var coin: Dictionary = profiles.policy("gold","denomination")
	if not coin.ok or coin.value.unit!=mapping.unit or "gold" not in auth.money.coins: return A.fail("unsupported_unit")
	var count: int = total.value/int(coin.value.value)
	if total.value%int(coin.value.value)==0 and A.integer(count,1,2147483647):
		var gold := _payout(a,owner,req,dest,plan,result,coin,"gold","coin",count,0)
		if gold.ok or gold.kind not in ["admission_rejected","entry_limit","quantity_overflow","overflow"]: return gold
	if rate.is_empty() or paper.value.unit!="gold" or paper.value.provider!=auth.money.provider: return A.fail("unsupported_rate")
	var face := face_for(total.value,rate)
	if not face.ok: return face
	var letter := _payout(a,owner,req,dest,plan,result,paper,"merchant-letter","letter",1,face.value)
	if letter.ok: letter.rate = rate
	return letter

# Full local proceeds must be representable in exact face lots.
static func face_for(total: int, rate: Dictionary) -> Dictionary:
	if rate.is_empty() or total%int(rate.numerator)!=0: return A.fail("unsupported_rate")
	return A.multiply(total/int(rate.numerator),int(rate.denominator))

static func _payout(a, owner, req, dest, plan: Dictionary, result: Dictionary, policy: Dictionary, profile: String, form: String, quantity: int, face: int) -> Dictionary:
	var copy := plan.duplicate()
	var built: Dictionary = a.money._instrument_record(req.merged({"profile":profile,"quantity":quantity,"face":face}),dest.authorization,policy,form)
	var r: Dictionary = built.record
	r.id = {"category":r.identity_category,"number":"pending-0"}
	r.custody.container = dest.record.id
	copy[a._id_key(r.id)] = r
	return _admit(a,owner,req,copy,result.merged({"form":form,"amount":face if face else quantity,"issuer":policy.value.get("issuer",""),"profile":profile,"weight":int(r.weight_nanokg)},true))

static func _admit(a, owner, req, plan: Dictionary, result: Dictionary) -> Dictionary:
	if plan.size()>a.collections.MAX_PLAN_ENTRIES: return A.fail("entry_limit")
	var accepted: Dictionary = a.collections._admit(owner,req,plan)
	if not accepted.ok: return accepted
	var capacity: Dictionary = a.capacity.validate(owner,req,plan,true)
	if not capacity.ok: return capacity.merged({"price":result.price,"fees":result.fees,"total":result.total,
		"available":result.available,"unit":result.unit})
	var fact: Dictionary = capacity.facts[a.collections._key(result.destination)]
	return result.merged({"before":fact.load,"after":fact.planned_load,"capacity":fact.capacity})
