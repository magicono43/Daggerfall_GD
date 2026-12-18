extends RefCounted
## RULE-019. All adjustments are score points on one 200-outcome draw.
const SOCIAL := ["etiquette","streetwise"]
const LANGUAGES := SOCIAL + ["orcish","harpy","giantish","dragonish","nymph","daedric","spriggan","centaurian","impish"]

static func score(skill: String, value: int, personality: int, sheathed: bool, bonus: int, p: Dictionary) -> int:
	var social := skill in SOCIAL
	var skill_points := int(value/int(p.social_skill_divisor)) if social else value
	var personality_points := int(personality/int(p.social_personality_divisor if social else p.personality_divisor))
	return clampi(skill_points+personality_points+int(p.sheathed if sheathed else p.drawn)+bonus,0,200)

static func practice(skill: String, success: bool, p: Dictionary) -> int:
	return int(p.success if success else p.social_failure if skill in SOCIAL else p.failure)
