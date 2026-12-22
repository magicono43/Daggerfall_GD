extends RefCounted
## Pure RULE-012/013/014 primitives. Supplied draws are zero-based, retained by
## COMBAT; these functions never obtain randomness or call a mutation provider.
const F = preload("res://scripts/rule/actor_formulas.gd")
const PARTS = preload("res://scripts/data/equipment_protection.gd").PARTS
const LIMIT := 1000000

static func failure(kind: String) -> Dictionary: return {"ok":false,"kind":kind}
static func integer(v: Variant, low := -LIMIT, high := LIMIT) -> bool:
	return F.integer(v,low,high)
static func trunc_ratio(n: int, d: int) -> int:
	@warning_ignore("integer_division")
	var result: int = n/d
	return result
static func range_valid(v: Variant, positive := false) -> bool:
	return v is Array and v.size() == 2 and integer(v[0],1 if positive else 0) and integer(v[1],v[0])
static func prefer_natural(weapon: Variant, first: Variant, active: Variant, policy := "stronger-average") -> Dictionary:
	if policy not in ["stronger-average","weapon","natural"] or not range_valid(weapon) or typeof(active) != TYPE_BOOL or (active and not range_valid(first,true)): return failure("invalid_route_context")
	if policy != "stronger-average": return {"ok":true,"natural":active and policy == "natural"}
	return {"ok":true,"natural":active and trunc_ratio(first[0]+first[1],2) > trunc_ratio(weapon[0]+weapon[1],2)} if active else {"ok":true,"natural":false}
static func material(route: String, rank: Variant, required: Variant, bypass: Variant) -> Dictionary:
	if route not in ["weapon","humanoid","monster"] or not integer(required,0) or typeof(bypass) != TYPE_BOOL: return failure("invalid_material_context")
	if route != "weapon" and bypass: return {"ok":true,"eligible":true,"kind":"bypass"}
	if not integer(rank,0): return failure("invalid_material_rank")
	return {"ok":true,"eligible":rank >= required,"kind":"eligible" if rank >= required else "ineffective"}
static func part(weights: Variant, draw: Variant) -> Dictionary:
	if not weights is Dictionary or weights.size() != PARTS.size(): return failure("invalid_body_table")
	var total := 0
	for id in PARTS:
		if not integer(weights.get(id),0): return failure("invalid_body_table")
		total += int(weights[id])
	if total == 0 or not integer(draw,0,total-1): return failure("invalid_body_draw")
	var cursor := int(draw)
	for id in PARTS:
		cursor -= int(weights[id])
		if cursor < 0: return {"ok":true,"part":id}
	return failure("invalid_body_draw")
static func percentile(chance: Variant, draw: Variant) -> Dictionary:
	if not integer(chance) or not integer(draw,0,99): return failure("invalid_percentile")
	return {"ok":true,"success":int(draw) < clampi(chance,0,100)}
static func proficiency(skill: String, attacker: Dictionary, offense: Dictionary) -> Dictionary:
	if skill not in attacker.expertise: return {"hit":0,"damage":0}
	return {"hit":int(attacker.level)*int(offense.expertise_hit),
		"damage":trunc_ratio(attacker.level,offense.expertise_divisor)+int(offense.expertise_offset)}

static func group_damage(attacker: Dictionary, target: String, offense: Dictionary) -> int:
	return int(attacker.level)*int(attacker.group_modifiers.get(target,0))*int(offense.group_damage)

static func adrenaline(v: Dictionary, p: Dictionary) -> int:
	return int(p.adrenaline_improved if v.improved else p.adrenaline_bonus) if v.adrenaline and v.health < trunc_ratio(v.maximum,p.adrenaline_divisor) else 0
static func actor_valid(v: Variant) -> bool:
	if not v is Dictionary: return false
	for key in ["luck","agility","dodging","critical","accuracy","biography"]:
		if not integer(v.get(key)): return false
	if not integer(v.get("health"),0,1000000000) or not integer(v.get("maximum"),1,1000000000) or v.health > v.maximum: return false
	return typeof(v.get("adrenaline")) == TYPE_BOOL and typeof(v.get("improved")) == TYPE_BOOL and v.get("class") in ["player","humanoid","monster"]
static func accuracy(route_modifier: Variant, armor: Variant, attacker: Dictionary, defender: Dictionary, critical: Variant, p: Dictionary) -> Dictionary:
	if not integer(route_modifier) or not integer(armor) or not actor_valid(attacker) or not actor_valid(defender) or typeof(critical) != TYPE_BOOL: return failure("invalid_accuracy_context")
	var problem := validate_policy(p)
	if not problem.is_empty(): return failure(problem)
	var stages := {"route":route_modifier,"armor":armor,"adrenaline":adrenaline(attacker,p)-adrenaline(defender,p),"accuracy":attacker.accuracy,"luck":trunc_ratio(attacker.luck-defender.luck,p.stat_divisor),"agility":trunc_ratio(attacker.agility-defender.agility,p.stat_divisor),"dodging":-trunc_ratio(defender.dodging,p.dodge_divisor),"critical":trunc_ratio(attacker.critical,p.critical_divisor) if critical and p.critical_mode in ["accuracy","both"] else 0,"biography":-defender.biography if defender["class"] == "player" else 0,"monster":p.monster_bonus if defender["class"] == "monster" else 0,"baseline":p.baseline}
	var raw := 0
	for amount in stages.values(): raw += int(amount)
	return {"ok":true,"raw":raw,"chance":clampi(raw,p.hit_min,p.hit_max),"stages":stages}
static func hand_range(skill: Variant, p: Dictionary) -> Dictionary:
	if not integer(skill) or not validate_policy(p).is_empty(): return failure("invalid_hand_context")
	return {"ok":true,"range":[maxi(1,trunc_ratio(skill,p.hand_min_divisor)+p.hand_offset),maxi(1,trunc_ratio(skill,p.hand_max_divisor)+p.hand_offset)]}
## pre-adjustment weapon stages are separate so RULE-015 executes exactly after
## enemy-type adjustment, before backstab/critical/minimum. Natural/humanoid
## callers do not acquire the weapon hook or player-only Strength implicitly.
static func ordinary_damage(route: String, base: Variant, supplied: Variant, strength: Variant, material_bonus: Variant, enemy_bonus: Variant, player: Variant, factors: Array) -> Dictionary:
	if route not in ["weapon","humanoid","monster"] or typeof(player) != TYPE_BOOL or not integer(base,0) or not integer(supplied) or not integer(strength) or not integer(material_bonus) or not integer(enemy_bonus) or factors.size() > 32: return failure("invalid_damage_context")
	var value := int(base)+int(supplied)
	if route == "weapon":
		for factor in factors:
			if not factor is Dictionary or factor.size() != 2 or not integer(factor.get("numerator"),0,1000) or not integer(factor.get("denominator"),1,1000): return failure("invalid_creature_adjustment")
			value = trunc_ratio(value*int(factor.numerator),int(factor.denominator))
			if absi(value) > 1000000000: return failure("damage_overflow")
		value += int(strength)+int(material_bonus)
		if value < 1: value = 0
	elif not factors.is_empty() or material_bonus != 0 or (route == "monster" and strength != 0) or (route == "humanoid" and not player and strength != 0): return failure("inapplicable_damage_modifier")
	elif route == "humanoid" and player: value += int(strength)
	value += int(enemy_bonus)
	return {"ok":true,"value":value} if absi(value) <= 1000000000 else failure("damage_overflow")
static func finish_damage(ordinary: Variant, backstab: Variant, critical: Variant, p: Dictionary) -> Dictionary:
	if not integer(ordinary,-1000000000,1000000000) or typeof(backstab) != TYPE_BOOL or typeof(critical) != TYPE_BOOL or not validate_policy(p).is_empty(): return failure("invalid_damage_finish")
	var value := int(ordinary)*int(p.backstab_multiplier) if backstab else int(ordinary)
	value = maxi(0,value)
	if critical and p.critical_mode in ["damage","both"]:
		var product := float(value)*float(p.critical_multiplier)
		if not is_finite(product) or product > 1000000000: return failure("damage_overflow")
		value = int(floor(product))
	value = maxi(value,int(p.minimum))
	if value > 1000000000: return failure("damage_overflow")
	return {"ok":true,"damage":value,"kind":"positive" if value > 0 else "zero"}
static func validate_policy(p: Dictionary) -> String:
	var expected := ["hit_min","hit_max","stat_divisor","dodge_divisor","critical_divisor","adrenaline_divisor","adrenaline_bonus","adrenaline_improved","monster_bonus","baseline","critical_mode","critical_multiplier","minimum","backstab_threshold","backstab_multiplier","hand_min_divisor","hand_max_divisor","hand_offset"]
	if p.size() != expected.size(): return "invalid_physical_policy"
	for key in expected:
		if not p.has(key): return "invalid_physical_policy"
	for key in ["stat_divisor","dodge_divisor","critical_divisor","adrenaline_divisor","hand_min_divisor","hand_max_divisor"]:
		if not integer(p[key],1): return "invalid_physical_policy"
	for key in ["adrenaline_bonus","adrenaline_improved","monster_bonus","minimum","backstab_threshold","backstab_multiplier","hand_offset"]:
		if not integer(p[key],0): return "invalid_physical_policy"
	if p.hand_min_divisor < p.hand_max_divisor or not integer(p.baseline) or not integer(p.hit_min,0,100) or not integer(p.hit_max,p.hit_min,100): return "invalid_physical_policy"
	if p.critical_mode not in ["accuracy","damage","both"] or typeof(p.critical_multiplier) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(p.critical_multiplier)) or p.critical_multiplier < 0 or p.critical_multiplier > 1000: return "invalid_physical_policy"
	return ""
