extends RefCounted
## Pure COMBAT-012 proposal and eligible-time integral. Metres and seconds.
const E = preload("res://scripts/data/enemy_archetypes.gd")
static func reason(p: Variant) -> String:
	if p is Dictionary and p.has("combination"):
		if p.combination not in ["stronger","replace"]: return "Unsupported non-additive force combination."
		p = p.duplicate(); p.erase("combination")
	if not E.keys(p,["enabled","resistance","conversion","damage_factor","strength_factor","minimum","maximum","speed_cap","decay","direction_epsilon"] ) or typeof(p.enabled) != TYPE_BOOL: return "Explicit knockback policy required."
	for key in ["conversion","damage_factor","strength_factor","minimum","maximum","speed_cap","decay","direction_epsilon"]:
		if not E.number(p[key],0.000001,1000): return "Positive bounded knockback coefficient required."
	if not E.number(p.resistance,0,1) or p.minimum > p.maximum or p.speed_cap > p.maximum: return "Ordered force bounds/resistance required."
	return ""
static func propose(damage: int, weight: int, direction: Vector3, mode: String, p: Dictionary) -> Dictionary:
	if not reason(p).is_empty() or damage < 0 or damage > 1000000000 or mode not in ["ground","air","aquatic"] or not direction.is_finite(): return {"ok":false,"kind":"invalid_impulse_input"}
	if not p.enabled or p.resistance == 1 or damage == 0: return {"ok":true,"kind":"ineligible","strength":0.0}
	if weight <= 0 or weight > 1000000000: return {"ok":false,"kind":"required_valid_body_weight"}
	if mode == "ground": direction.y = 0
	if direction.length_squared() <= float(p.direction_epsilon)*float(p.direction_epsilon): return {"ok":true,"kind":"no-direction","strength":0.0}
	# Algebraically stable form of DFU's damage/weight equation. Float64 bounded
	# arithmetic avoids subtractive cancellation; explicit native-scale tuning.
	var d := float(damage)
	var force := float(p.strength_factor)*d*d/((float(weight)+float(p.damage_factor)*d)*float(p.conversion))
	return {"ok":true,"kind":"proposed","strength":clampf(force,float(p.minimum),float(p.maximum))*(1.0-float(p.resistance)),"direction":direction.normalized()}
static func integrate(strength: float, seconds: float, p: Dictionary) -> Dictionary:
	var duration := minf(seconds,strength/float(p.decay))
	var capped := minf(duration,maxf(0,(strength-float(p.speed_cap))/float(p.decay)))
	var at_cap := strength-float(p.decay)*capped
	var rest := duration-capped
	return {"distance":float(p.speed_cap)*capped+at_cap*rest-0.5*float(p.decay)*rest*rest,"remaining":maxf(0,strength-float(p.decay)*seconds)}
