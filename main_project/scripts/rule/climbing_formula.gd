extends RefCounted
## RULE-011 raw passing-this-check percent; geometry and RNG belong to MOVE.
const HOOK := "move.climbing-chance"
const CONTRACT := "climbing-formula-v1"
static func valid_input(v: Variant) -> bool:
	if not v is Dictionary or v.size() != 6 or not preload("res://scripts/data/climb_policy.gd").reason(v.get("profile")).is_empty(): return false
	for field in ["climbing","luck"]:
		if typeof(v.get(field)) != TYPE_INT or v[field] < -1000000 or v[field] > 1000000: return false
	return typeof(v.get("khajiit")) == TYPE_BOOL and typeof(v.get("enhanced")) == TYPE_BOOL and typeof(v.get("base")) == TYPE_INT and v.base >= 0 and v.base <= 100
func calculate(v: Dictionary) -> int:
	var p: Dictionary = v.profile
	var skill := (float(v.climbing)+(float(p.racial_bonus) if v.khajiit else 0.0))*(float(p.enhanced_skill) if v.enhanced else 1.0)
	skill = clampf(skill,p.minimum_skill,p.maximum_skill)
	return int(lerpf(float(v.base),100.0,clampf(skill/100.0,0.0,1.0))+float(p.luck_bonus)*clampf(float(v.luck)/100.0,0.0,1.0))
