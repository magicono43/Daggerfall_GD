extends RefCounted
## Pure preparation and interpretation; the effect owner retains authorized draws.
const N = preload("res://scripts/data/actor_input_formats.gd")
const LIMIT := 1000000000
static func magnitude_bound(settings: Dictionary, level: int) -> bool:
	return level >= 1 and settings.per_level >= 1 and int(settings.base_max)+int(settings.plus_max)*(level/int(settings.per_level)) <= LIMIT
static func language_score(settings: Dictionary, level: int) -> int:
	# Score points live on a 200-outcome scale, without a percentile cap.
	return int(settings.base)+int(settings.plus)*(level/int(settings.per_level))
static func chance(settings: Dictionary, level: int) -> int:
	return clampi(int(settings.base)+int(settings.plus)*(level/int(settings.per_level)),0,100)
static func magnitude(settings: Dictionary, level: int, base: int, increase: int) -> int:
	return base+increase*(level/int(settings.per_level))
## DFU EntityEffectManager checks the specific condition before ordinary
## saves. A weakness to that condition removes the racial hard block only.
static func hard_immune(context: Dictionary, action: String) -> bool:
	var bit := 1 if action == "paralysis" else 64 if action == "disease" else 0
	if bit == 0: return false
	var career: Dictionary = context.career
	if int(career.immunity) & bit: return true
	var weakness := int(career.low_tolerance) | int(career.critical_weakness)
	return (int(context.racial.immunity) & bit) != 0 and (weakness & bit) == 0

static func save_score(context: Dictionary, bit: int, policy: Dictionary, modifier: int) -> Dictionary:
	var score: int = int(policy.base)
	var racial: Dictionary = context.racial
	if int(racial.resistance)&bit: score += int(policy.racial_resistant)
	if int(racial.immunity)&bit: score = int(policy.racial_immunity)
	if int(racial.low_tolerance)&bit: score += int(policy.racial_low)
	if int(racial.critical_weakness)&bit: score += int(policy.racial_critical)
	var career: Dictionary = context.career
	for pair in [["immunity","career_immune"],["critical_weakness","career_critical"],["low_tolerance","career_low"],["resistance","career_resistant"]]:
		if int(career[pair[0]])&bit: score += int(policy[pair[1]])
	var biography: Dictionary = context.get("biography_modifiers",{})
	for mask in [2,4,64]:
		if bit & mask: score += int(biography.get({2:"magic_modifier",4:"poison_modifier",64:"disease_modifier"}[mask],0))
	score += int(context.biography)+modifier
	if score >= int(policy.early): return {"early":true,"score":score,"percentage":0}
	return {"early":false,"score":clampi(score+floori(float(context.willpower)/float(policy.willpower_divisor)),int(policy.minimum),int(policy.maximum))}
static func retained(score: int, roll: int, margin: int) -> int:
	return 100 if roll > score else clampi(100-margin*(score-roll),0,100)
static func scaled(amount: int, percentage: int) -> int: return amount*percentage/100
