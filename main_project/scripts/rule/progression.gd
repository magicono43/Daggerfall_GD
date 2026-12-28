extends RefCounted
## RULE-007. Pure calculations shared by CHAR, DATA validation and the sheet.
const F = preload("res://scripts/rule/actor_formulas.gd")
const Reflex = preload("res://scripts/char/reflex_parameters.gd")
const TIERS := ["primary","major","minor"]
const MODES := ["vanilla-ranked-v1","live-ranked-v1"]
const MAX_LEVEL := 1024

static func valid_mode(policy: Variant) -> bool:
	return policy is Dictionary and policy.size() == 2 and policy.get("schema") == "captured-progression-policy-v1" and policy.get("mode") in MODES

static func rank(skills: Dictionary, tiers: Dictionary, counts: Dictionary) -> Dictionary:
	var sum := 0
	var selected := {}
	for group: String in TIERS:
		var ids: Array = tiers[group].duplicate()
		ids.sort_custom(func(a,b): return a < b if skills[a] == skills[b] else skills[a] > skills[b])
		selected[group] = ids.slice(0,int(counts[group]))
		for id: String in selected[group]: sum += int(skills[id])
	return {"sum":sum,"selected":selected}

static func candidate(total: int, baseline: int, rules: Dictionary) -> int:
	return F.floor_ratio(total-baseline+int(rules.offset),int(rules.step))

static func earned(previous: int, total: int, baseline: int, rules: Dictionary) -> int:
	return maxi(previous,candidate(total,baseline,rules))

static func progress(p: Dictionary, rules: Dictionary) -> Dictionary:
	var step := int(rules.step)
	var target: int = p.s0+step*(p.earned_target+1)-int(rules.offset)
	return {"actual":p.actual_level,"earned":p.earned_target,"pending":p.pending.size() if p.has("pending") else p.earned_target-p.actual_level,
		"next_level":p.earned_target+1,"target":target,"remaining":target-p.current_sum,
		"progress":clampi(p.current_sum-target+step,0,step),"step":step,"offset":int(rules.offset),
		"sum":p.current_sum,"baseline":p.s0,"mode":p.policy.mode}

# Growth and scale use thousandths, the career uses unsigned Q16. Near a
# boundary, multiply in base 1000 and discard fractional limbs before the
# final integer division. This avoids rounding exact multiples down by one.
static func _exact(skill: int, k: int, career: int, scale: int, growth: int, level: int) -> int:
	var digits := [1]
	var factors := [skill,k,career,scale]
	if growth == 1000: level = 0
	for i in level: factors.append(growth)
	for factor: int in factors:
		var carry := 0
		for i in digits.size():
			var product: int = digits[i]*factor+carry
			digits[i] = product%1000
			carry = F.floor_ratio(product,1000)
		while carry > 0:
			digits.append(carry%1000)
			carry = F.floor_ratio(carry,1000)
	var whole := 0
	for i in range(digits.size()-1,level,-1): whole = whole*1000+digits[i]
	return F.floor_ratio(whole,65536)

static func requirement(skill: int, k: int, career: int, level: int, reflex: Dictionary, rules: Dictionary) -> Dictionary:
	var growth := int(rules.growth_milli)
	var scale := int(rules.scale_milli)
	if skill < 0 or skill > 1000000 or k < 1 or k > 10000 or career < 1 or career > 4294967295 or level < 1 or level > MAX_LEVEL or growth < 1000 or growth > 2000 or scale < 1 or scale > 10000 or not Reflex.integer(reflex.get("practice_q16"),1,1048576):
		return {"ok":false,"reason":"Invalid skill requirement inputs."}
	var value := float(skill)*k*career/65536.0*pow(growth/1000.0,level)*scale/1000.0
	# Leaves room for the exact numerator and the Q16 ceiling below.
	if not is_finite(value) or value > 70000000000000.0: return {"ok":false,"reason":"Unsupported practice threshold."}
	var whole := floori(value)
	if skill > 0 and absf(value-round(value)) <= value*0.000000000001:
		whole = _exact(skill,k,career,scale,growth,level)
	var threshold := whole+1
	var raw := F.floor_ratio(threshold*65536+int(reflex.practice_q16)-1,int(reflex.practice_q16))
	return {"ok":true,"threshold":threshold,"raw":raw}

static func stage(skills: Dictionary, practice: Dictionary, ids: Array, level: int, context: Dictionary, policy: Dictionary) -> Dictionary:
	var rules: Dictionary = policy.progression
	var primary: Array = context.tiers.primary
	var limited := false
	if rules.restrict:
		for id in primary:
			if skills[id] >= rules.mastery: limited = true
	var gains := {}
	var consumed := {}
	var mastery := []
	for id: String in ids:
		var raw: int = practice[id]
		if raw == 0: continue
		var value: int = skills[id]
		var cap := mini(int(rules.cap),int(policy.skills[id].max))
		if limited: cap = mini(cap,int(rules.restricted_at))
		for i in int(rules.max_gains):
			var cost := requirement(value,int(rules.factors[id]),context.career,level,context.reflex,rules)
			if not cost.ok: return cost
			var effective := Reflex.effective_practice(raw,context.reflex)
			if not effective.ok: return effective
			if effective.value < cost.threshold: break
			if value < cap or rules.consume_blocked:
				raw = raw-cost.raw if rules.carryover else 0
				consumed[id] = raw
			if value >= cap: break
			value += 1
			if raw == 0: break
		if value > skills[id]:
			gains[id] = value
			if id in primary and skills[id] < rules.mastery and value >= rules.mastery: mastery.append(id)
	return {"ok":true,"gains":gains,"consumed":consumed,"mastery":mastery}

# A registered char.growth replacement owns the modifier. DATA tunes the
# built-in. The minimum and inclusive roll bounds apply to both.
static func growth_modifier(endurance: int, reward: Dictionary, selected: Dictionary) -> int:
	if selected.provider != "@builtin": return selected.value
	return F.floor_ratio(endurance,int(reward.endurance_divisor))+int(reward.hp_offset)

static func gain(roll: int, modifier: int, reward: Dictionary) -> int:
	return maxi(int(reward.hp_min),roll+modifier)

static func health(roll: int, endurance: int, reward: Dictionary) -> int:
	return gain(roll,growth_modifier(endurance,reward,{"provider":"@builtin"}),reward)
