extends RefCounted
## RULE-011: raw remaining-hidden percent. NPC owns eligibility and one roll.
const HOOK := "npc.remaining-hidden"
const CONTRACT := "stealth-formula-v1"
static func valid_input(v: Variant) -> bool:
	return v is Dictionary and v.size() == 3 and preload("res://scripts/data/enemy_archetypes.gd").number(v.get("distance"),0,16384) and preload("res://scripts/data/enemy_archetypes.gd").number(v.get("classic_scale"),0.000001,1) and typeof(v.get("skill")) == TYPE_INT and abs(v.skill) <= 1000000
func calculate(v: Dictionary) -> int:
	var distance_steps := int(float(v.distance)/float(v.classic_scale))
	# Product is bounded below 2^54. Integer quotient/remainder preserves signed floor.
	var product: int = distance_steps*v.skill
	@warning_ignore("integer_division")
	var quotient: int = product/1024
	if product < 0 and product%1024 != 0: quotient -= 1
	return 2*quotient
