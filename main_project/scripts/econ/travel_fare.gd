extends RefCounted
## ECON-018. Only one accepted service can be awaiting ITEM delivery.
## Before confirmation pricing is pure and holds no coin.
var _core: WeakRef
var revision := 0
var _pending := {}

func _init(core: RefCounted) -> void: _core = weakref(core)
func retire() -> void: _pending = {}

static func price(segments: Array, inn: bool, rate: int, waived := {}) -> Dictionary:
	if rate<0 or rate>1000000: return {"ok":false}
	var result := {"ok":true,"slots":0,"waived":0,"gold":0,"rate":rate,"tender":"carried"}
	if not inn: return result
	var elapsed := 0
	var next := 0
	for leg: Dictionary in segments:
		if leg.mode!="land": continue
		if leg.minutes<0 or leg.minutes>0x7fffffff-elapsed: return {"ok":false}
		elapsed += leg.minutes
		if next>=elapsed: continue
		# All slots in [next, elapsed) use this leg's region. A slow modded
		# journey still needs just the counts, never one allocation per day.
		var count := 1+(elapsed-next-1)/1440
		result.slots += count
		if waived.get(leg.region,false): result.waived += count
		else: result.gold += count*rate
		next += count*1440
	return result

func terms(scope: String, actor: String, line: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	var payer: Dictionary = c.interactions.player_inventory_context(scope,actor)
	if not payer.ok or payer.requester.get_ref()!=c.provider: return {"ok":false}
	var context: Dictionary = payer.context
	var wallet: Dictionary = c.items.money.wallet(c.provider,context,context.inventory)
	var unit: Dictionary = c.items.money.gold_formula_amount(c.provider,context,1)
	var total: Dictionary = c.items.money.gold_formula_amount(c.provider,context,line.gold)
	if not wallet.ok or not unit.ok or unit.value<=0 or not total.ok: return {"ok":false}
	var carried: int = wallet.totals.get(unit.unit,0)
	return line.merged({"unit":unit.unit,"amount":total.value,"funds":carried/unit.value,
		"covered":carried>=total.value,"inventory":context.inventory,"context":context.context})

func quote(owner: Object, request: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if owner!=c.provider or _pending.get("request")!=request or not c.travel.paying(request.session,request.request): return {"ok":false}
	return {"ok":true,"quote":_pending.quote.duplicate(true)}

func accepts(owner: Object, request: Dictionary, q: Dictionary) -> bool:
	return quote(owner,request).get("quote")==q and q.recipient=={"service":"virtual-inn","custody":"econ.travel"}

func complete(owner: Object, outcome: Dictionary) -> Dictionary:
	if _pending.is_empty() or not accepts(owner,_pending.request,outcome.get("quote",{})) or outcome.get("coin_debit")!=_pending.quote.price or not outcome.get("committed",false): return {"ok":false}
	_pending.acknowledged = true
	return {"ok":true,"acknowledged":true}

func settle(owner: Object, scope: String, id: String, line: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if owner!=c.travel or not owner.paying(scope,id): return {"ok":false}
	if line.amount==0: return {"ok":true}
	var item: RefCounted = c.items.money
	if _pending.is_empty():
		revision += 1
		var request := {"session":scope,"context":line.context,"request":id,"sequence":revision}
		_pending = {"request":request,"acknowledged":false,"quote":{"id":id,"sequence":revision,"revision":revision,
			"price":line.amount,"fees":0,"unit":line.unit,"region":"overland","institution":"virtual-inn",
			"provider":"builtin.physical-coins-v1","coin_offer":0,"tender":"exact","wagon":false,"rates":[],
			"sources":[line.inventory],"recipient":{"service":"virtual-inn","custody":"econ.travel"},
			"destination":line.inventory,"outputs":[],"change":[]}}
		var plan: Dictionary = item.prepare(c.provider,request)
		if not plan.ok:
			_pending = {}
			return plan
		_pending.plan = plan
	if _pending.request.session!=scope or _pending.request.request!=id: return {"ok":false,"committed":true}
	# If the reply was lost even after our callback, ITEM still owns the
	# unsettled delivery. Its exact retry returns the committed plan and
	# only redelivers an outstanding acknowledgment.
	if not _pending.get("delivered",false):
		var result: Dictionary = item.commit(c.provider,_pending.request,_pending.plan)
		if not result.ok:
			if not result.get("committed",false): _pending = {}
			return result
		_pending.delivered = true
	if not _pending.acknowledged or not item.release_delivery(c.provider,_pending.request).ok:
		return {"ok":false,"committed":true}
	_pending = {}
	return {"ok":true}
