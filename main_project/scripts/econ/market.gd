extends RefCounted
## One per government. The exchange owns its cursor, staging and publication.
## Keep only an unacknowledged assignment. A release is reconciled against
## the exchange's still-current request and never against a receipt log.
const POLICY := "regional-prices-v1"
const Map = preload("res://scripts/rule/random_mapping.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
const DEFAULT := {"initial_low":750,"initial_high":1250,"floor":250,"ceiling":4000,
	"low":500,"high":2000,"power_divisor":5,"offset":50,"center":1000,
	"price_divisor":25,"rise":51,"fall":49,"scale":50,"days":1}
var _core: WeakRef
var _exchange: WeakRef
var _rules := {}
var _scope := ""
var held := {}
var dispatch := {}
var _source: RefCounted

func begin_slice(packet: Dictionary) -> bool:
	if not dispatch.is_empty(): return false
	_source = _core.get_ref().randomness.market_source(self,_scope,packet)
	if _source==null: return false
	dispatch = packet
	return true

func end_slice() -> void:
	dispatch = {}
	_source = null

static func resolve(patch: Variant) -> Dictionary:
	if not patch is Dictionary: return {}
	var p := DEFAULT.duplicate()
	for key in patch:
		if not p.has(key) or not N.integer(patch[key],-100000 if key=="offset" else 1,100000): return {}
		p[key] = int(patch[key])
	if p.floor>p.initial_low or p.initial_low>p.initial_high or p.initial_high>p.ceiling: return {}
	if p.floor>p.low or p.low>p.high or p.high>p.ceiling or p.days>36500: return {}
	if p.fall>p.scale or p.rise<p.scale: return {}
	return p

static func chance(m: int, province: int, previous: int, p: Dictionary) -> int:
	return (m-province)/int(p.power_divisor)+int(p.offset)-(previous-int(p.center))/int(p.price_divisor)

static func step(previous: int, rise: bool, p: Dictionary) -> int:
	return clampi(previous*int(p.rise if rise else p.fall)/int(p.scale),p.floor,p.ceiling)

func configure(c, exchange, scope: String, rules: Dictionary) -> void:
	_core = weakref(c)
	_exchange = weakref(exchange)
	_scope = scope
	_rules = rules

func initial(scope: String, _now: int, ids: Array) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if _scope!=scope or _exchange.get_ref().day!=-1: return {}
	var source: RefCounted = c.randomness.market_source(self,scope,{})
	if source==null: return {}
	var prices := {}
	for id in ids:
		var roll: Dictionary = source.bounded(_rules.initial_high-_rules.initial_low+1)
		if not roll.ok: return {}
		prices[id] = _rules.initial_low+roll.value
	return prices

func current(req: Dictionary) -> bool:
	var exchange: RefCounted = _exchange.get_ref()
	return exchange!=null and exchange.pending.get("request")==req and req.get("session")==_scope

func formula_operation_current(operation: Dictionary) -> bool:
	return not dispatch.is_empty() and current(operation) and _exchange.get_ref().pending.phase=="uncertain"

func assign(req: Dictionary) -> Dictionary:
	if not current(req): return {}
	if not held.is_empty(): return outcome(req)
	var c: RefCounted = _core.get_ref()
	if dispatch.is_empty() or _exchange.get_ref().pending.phase!="uncertain": return {}
	var odds := chance(req.merchant_power,req.power,req.previous,_rules)
	if not c.formulas.trade_builtin("trade.rise-score"):
		var custom: Dictionary = c.formulas.invoke("trade.rise-score",{"baseline":odds,"merchant":req.merchant_power,
			"province":req.power,"previous":req.previous},c,self,_scope,req)
		if not custom.ok: return {}
		odds = custom.value
	var draw := Map.percentile(odds,_source)
	if not draw.ok: return {}
	held = {"request":req,"kind":"assigned","value":step(req.previous,draw.success,_rules)}
	return held.duplicate(true)

func outcome(req: Dictionary) -> Dictionary:
	if not current(req): return {}
	if held.is_empty(): return {"request":req,"kind":"unassigned"}
	return held.duplicate(true) if held.request==req else {}

func release(req: Dictionary) -> Dictionary:
	if not current(req) or held.get("request")!=req: return {}
	held = {}
	return {"request":req,"kind":"released"}

func released(req: Dictionary) -> Dictionary:
	if not current(req): return {}
	return {"request":req,"kind":"released" if held.is_empty() else "held"}
