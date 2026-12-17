extends RefCounted
const N = preload("res://scripts/data/actor_input_formats.gd")
const Rule = preload("res://scripts/rule/progression.gd")

static func validate(r: Variant, skills: Dictionary) -> String:
	if not r is Dictionary or r.size() != 15: return "Complete progression profile required."
	if not r.get("factors") is Dictionary or r.factors.size() != skills.size(): return "One practice factor per skill required."
	for id in skills:
		if not N.integer(r.factors.get(id),1,10000): return "Missing or invalid practice factor for "+id
	if not N.integer(r.get("interval_minutes"),0,1000000) or not N.integer(r.get("growth_milli"),1000,2000) or not N.integer(r.get("scale_milli"),1,10000): return "Unsupported check interval, growth or scale."
	for flag in ["restrict","carryover","consume_blocked"]:
		if not r.get(flag) is bool: return "Missing progression switch "+flag
	if not N.integer(r.get("cap"),1,1000000) or not N.integer(r.get("mastery"),1,int(r.cap)) or not N.integer(r.get("restricted_at"),0,int(r.mastery)): return "Incompatible advancement and mastery bounds."
	if not N.integer(r.get("max_gains"),1,1000 if r.carryover else 1): return "Reset allows one gain. Carryover requires a finite gain count."
	if not r.get("counts") is Dictionary or r.counts.size() != 3: return "Explicit contribution counts required."
	var count := 0
	for tier: String in Rule.TIERS:
		if not N.integer(r.counts.get(tier),0,6 if tier == "minor" else 3): return "Unsupported ranked count for "+tier
		count += int(r.counts[tier])
	if count == 0 or not N.integer(r.get("step"),1,12000000) or not N.integer(r.get("offset"),int(r.step),2*int(r.step)-1): return "Contributors and a level-one starting threshold required."
	if Rule.candidate(count*int(r.cap),0,r) > Rule.MAX_LEVEL: return "Level range exceeds supported progression arithmetic."
	var reward: Variant = r.get("reward")
	if not reward is Dictionary or not reward.get("automatic") is bool or not reward.get("defer") is bool: return "Explicit claim and deferral switches required."
	if reward.size() != (10 if reward.has("rest_requires_safety") else 9) or not reward.get("rest_requires_safety",false) is bool: return "Invalid rest reward safety setting."
	if not N.integer(reward.get("pool_min"),0,10000) or not N.integer(reward.get("pool_max"),int(reward.pool_min),10000) or not N.integer(reward.get("artifact_points"),0,10000): return "Invalid point pool."
	if not N.integer(reward.get("hp_min"),1,10000) or not N.integer(reward.get("hp_offset"),-10000,10000) or not N.integer(reward.get("hp_divisor"),1,65535) or not N.integer(reward.get("endurance_divisor"),1,10000): return "Invalid health formula."
	return ""

static func career_error(policy: Dictionary, career: Dictionary) -> String:
	var rules: Dictionary = policy.progression
	var factor := int(career.advancement_fixed_16_16)
	if factor <= 0 or career.hit_points_per_level <= 0: return "Positive playable career advancement and HP required."
	var distinct := {}
	var count := 0
	for tier in Rule.TIERS:
		count += int(rules.counts[tier])
		for id in career.skills[tier]:
			if distinct.has(int(id)): return "Playable career skill tiers overlap."
			distinct[int(id)] = true
	var level := Rule.candidate(count*int(rules.cap),0,rules)
	for id in policy.skills:
		var requirement := Rule.requirement(int(policy.skills[id].max),int(rules.factors[id]),factor,level,{"practice_q16":65536},rules)
		if not requirement.ok: return requirement.reason+" Check "+id+"."
	if Rule.health(int(career.hit_points_per_level),int(policy.attributes.endurance.max),rules.reward)*level > 999000000: return "Unsupported cumulative health range."
	return ""
