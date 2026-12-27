extends RefCounted
## Only the missing pricing decision. ECON owns staging, bands and publication.
const POLICY := "test-market-1"
const DAY := 86400000
var failure := 0
var held := {}
var trace := []
var core: WeakRef
var checks := []
var lost := false
var dropped := false

func initial(_scope: String, _now: int, ids: Array) -> Dictionary:
	var prices := {}
	for id in ids: prices[id] = 1000
	return prices

func assign(req: Dictionary) -> Dictionary:
	if not held.is_empty(): return {}
	# Give the last political boundary three High inputs, then three Low.
	var value := 1000
	if req.index<3: value = 499 if req.at/DAY%38==0 else 2001
	held = {"kind":"assigned","request":req,"value":value}
	trace.append([req.at,req.index,req.region,req.power,req.merchant_power,req.revision,req.previous,value])
	if req.at==failure and req.index==1 and not lost:
		lost = true
		return {}
	return held.duplicate(true)

func outcome(req: Dictionary) -> Dictionary:
	var c: RefCounted = core.get_ref()
	var f: RefCounted = c.factions
	var m: RefCounted = f.politics.market
	var current: Dictionary = f.regional(req.session,req.region)
	checks.append(req==held.request and current.revision==req.revision and not current.market.ready and
		current.market.value==2001 and m.day==req.at/DAY-1 and m.pending.index==1 and f.capture_blocked()
		and c.calendar.pending() and not c.gates.gameplay_input() and f.politics.diplomacy>req.at)
	return held.duplicate(true)

func release(req: Dictionary) -> Dictionary:
	if held.get("request")!=req: return {}
	held = {}
	if lost and not dropped:
		dropped = true
		return {}
	return {"request":req,"kind":"released"}

func released(req: Dictionary) -> Dictionary:
	checks.append(held.is_empty() and req.at==failure and req.index==1)
	return {"request":req,"kind":"released"}
