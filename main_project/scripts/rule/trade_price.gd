extends RefCounted
## RULE-021. Integer division truncates, signed right shifts floor. The
## caller supplies constructed unit values, never template base prices.
const A = preload("res://scripts/item/accounting.gd")
const DEFAULT := {"condition":"ignore","buy_min":1,"sell_min":0,"quality_center":10,
	"quality_scale":100,"base_factor":2,"merchant_base":50,"merchant_scale":5,
	"buy_skill":192,"buy_personality":64,"sell_skill":179,"sell_personality":51,
	"fee":0,"rounding":"truncate-shift-v1"}
const HOOKS := ["trade.buy-unit","trade.sell-unit","trade.buy-basket","trade.sell-basket","trade.rise-score","trade.practice"]
const LIMIT := 1000000000000000

static func resolve(patch: Variant) -> Dictionary:
	if not patch is Dictionary: return {}
	var p := DEFAULT.duplicate()
	for key in patch:
		if not p.has(key): return {}
		match key:
			"condition":
				if patch[key] not in ["ignore","durable-ratio"]: return {}
				p[key] = patch[key]
			"rounding":
				if patch[key] not in [DEFAULT.rounding,"floor-quality-v1"]: return {}
				p[key] = patch[key]
			"fee","buy_min","sell_min":
				if not A.integer(patch[key],0,1000000000): return {}
				p[key] = int(patch[key])
			_:
				if not A.integer(patch[key],1 if key in ["quality_scale","base_factor"] else 0,1024): return {}
				p[key] = int(patch[key])
	if p.quality_scale<=p.quality_center: return {}
	return p

static func contract(hook: String) -> String:
	return hook+"-v1"

func declare(registry: RefCounted) -> Dictionary:
	for hook in HOOKS:
		var declared: Dictionary = registry.declare_trade_hook(hook,baseline)
		if not declared.ok: return declared
	return {"ok":true}

func baseline(input: Dictionary) -> int: return input.baseline

static func valid_input(hook: String, v: Variant) -> bool:
	if hook not in HOOKS or not v is Dictionary or not v.get("baseline") is int or not A.integer(v.baseline,-LIMIT,LIMIT): return false
	if hook=="trade.practice":
		return v.size()==7 and v.has_all(["direction","unit","value","fees","face","change","baseline"]) and v.direction in ["buy","sell"] and v.unit is String and A.integer(v.value) and A.integer(v.fees) and A.integer(v.face) and A.integer(v.change) and A.integer(v.baseline,0,1000000000)
	if hook=="trade.rise-score":
		return v.size()==4 and A.integer(v.get("merchant"),-1000000000) and A.integer(v.get("province"),-1000000000) and A.integer(v.get("previous"),1,100000)
	if v.get("direction")!=hook.get_slice(".",1).get_slice("-",0) or not A.integer(v.get("quality"),0,255) or not A.integer(v.get("region"),1,100000): return false
	if hook.ends_with("-unit"):
		return v.size()==8 and v.baseline>=0 and A.integer(v.get("value")) and A.integer(v.get("condition")) and A.integer(v.get("maximum")) and v.get("profile") is String
	return v.size()==7 and A.integer(v.get("base")) and A.integer(v.get("skill"),-1000000000,1000000000) and A.integer(v.get("personality"),-1000000000,1000000000)

static func valid_output(hook: String, v: Variant) -> bool:
	if hook=="trade.practice": return v is int and A.integer(v,0,1000000000)
	return v is int and A.integer(v,0 if hook.ends_with("-unit") else -LIMIT,LIMIT)

static func _stage(hook: String, input: Dictionary, invoke: Callable) -> Dictionary:
	if not valid_input(hook,input): return A.fail("price_domain")
	if invoke.is_null(): return {"ok":true,"value":input.baseline,"provider":"@builtin"}
	return invoke.call(hook,input)

static func evaluate(lines: Array, direction: String, r: int, q: int, skill: int, personality: int, policy := DEFAULT, invoke := Callable()) -> Dictionary:
	return _evaluate(lines,direction,r,q,skill,personality,resolve(policy),invoke,{},-1)

# An edit to a validated, still-current preview can reuse the other
# unit results. Reviews and submissions always start from original inputs.
static func edit(previous: Dictionary, slot: int, row: Dictionary, skill: int, personality: int) -> Dictionary:
	return _evaluate([row],previous.direction,previous.region,previous.quality,skill,personality,previous.policy,Callable(),previous,slot)

static func _evaluate(lines: Array, direction: String, r: int, q: int, skill: int, personality: int, p: Dictionary, invoke: Callable, previous: Dictionary, slot: int) -> Dictionary:
	if p.is_empty() or direction not in ["buy","sell"] or lines.is_empty() or not A.integer(r,1,100000) or not A.integer(q,0,255) or not A.integer(skill,-1000000000,1000000000) or not A.integer(personality,-1000000000,1000000000): return A.fail("price_domain")
	var base := 0
	var parts := []
	if not previous.is_empty():
		parts = previous.lines.duplicate()
		base = previous.base
		if slot<0 or slot>parts.size(): return A.fail("price_domain")
		if slot<parts.size(): base -= int(parts[slot].subtotal)
	var context := {"quality":q,"region":r,"direction":direction}
	var prefix := "trade."+direction
	for row in lines:
		if not row is Dictionary or not A.integer(row.get("quantity"),1,2147483647) or not A.integer(row.get("value")) or not A.integer(row.get("condition",0)) or not A.integer(row.get("maximum",0)) or row.get("condition",0)>row.get("maximum",0): return A.fail("price_domain")
		var adjusted := int(row.value)
		var maximum := int(row.get("maximum",0))
		var condition := int(row.get("condition",0))
		if p.condition=="durable-ratio" and maximum>0:
			var scaled := A.multiply(adjusted,condition)
			if not scaled.ok: return scaled
			adjusted = scaled.value/maximum
		var b0 := maxi(1,adjusted)
		var regional := A.multiply(b0,r)
		if not regional.ok: return regional
		var b1 := maxi(1,regional.value/1000)
		var delta: int = q-p.quality_center
		if not A.multiply(b1,absi(delta)).ok: return A.fail("overflow")
		var numerator: int = b1*delta
		var adjustment: int = numerator/int(p.quality_scale)
		if p.rounding=="floor-quality-v1" and numerator<0 and numerator%int(p.quality_scale)!=0: adjustment -= 1
		var shop := A.multiply(b1+adjustment,p.base_factor)
		if not shop.ok: return shop
		var chosen := _stage(prefix+"-unit",context.merged({"baseline":shop.value,"value":int(row.value),
			"condition":condition,"maximum":maximum,"profile":row.get("profile","")}),invoke)
		if not chosen.ok: return chosen
		var product := A.multiply(chosen.value,row.quantity)
		if not product.ok: return product
		var total := A.add(base,product.value)
		if not total.ok: return total
		base = total.value
		var part := {"value":int(row.value),"adjusted":adjusted,"b0":b0,"b1":b1,"b2":shop.value,"unit":chosen.value,
			"quantity":row.quantity,"subtotal":product.value,"provider":chosen.provider}
		if slot>=0 and slot<parts.size(): parts[slot] = part
		else: parts.append(part)
	# q <= 255, coefficients <= 1024 and absolute S/P <= 10^9
	# bound the factor products to < 2e15, before the basket multiply.
	var m: int = p.merchant_scale*(q-p.quality_center)+p.merchant_base
	var buying := direction=="buy"
	var a := (m if buying else 100-m)*256/200+128
	var dm := (a*((100-skill if buying else skill)*256/200+128))>>8
	var dp := (a*((100-personality if buying else personality)*256/200+128))>>8
	var skill_factor: int = (dm*int(p[direction+"_skill"]))>>8
	var personality_factor: int = (dp*int(p[direction+"_personality"]))>>8
	var factor := skill_factor+personality_factor
	var checked := A.multiply(absi(factor),base)
	if not checked.ok: return checked
	var raw: int = (factor*base)>>8
	var quote := _stage(prefix+"-basket",context.merged({"baseline":raw,"base":base,"skill":skill,"personality":personality}),invoke)
	if not quote.ok: return quote
	var minimum: int = p[direction+"_min"]
	return context.merged({"ok":true,"lines":parts,"base":base,"skill":skill,"personality":personality,"merchant":m,
		"dm":dm,"dp":dp,"skill_factor":skill_factor,"personality_factor":personality_factor,"raw":raw,
		"selected":quote.value,"provider":quote.provider,"minimum":minimum,"policy":p,"amount":maxi(minimum,maxi(0,quote.value))})
