extends RefCounted
const CONTRACT := "player-timing-v1"
const HOOKS := ["combat.melee-frame","combat.bow-cooldown"]
static func valid_input(v: Variant) -> bool:
	return v is Dictionary and preload("res://scripts/data/enemy_archetypes.gd").keys(v,["speed","profile","source","hand","direction"]) and preload("res://scripts/data/enemy_archetypes.gd").N.integer(v.speed,0,1000000) and v.source is Dictionary and v.hand in ["left","right"] and v.direction is String and v.profile is Dictionary and preload("res://scripts/data/player_attacks.gd").new().validate_record("stock",v.profile).is_empty()
func melee(v: Dictionary) -> float:
	return maxf(float(v.profile.melee_min),float(v.profile.melee_factor)*(float(v.profile.melee_anchor)-float(v.speed))/float(v.profile.divisor))
func bow(v: Dictionary) -> float:
	return maxf(float(v.profile.bow_min),(float(v.profile.bow_factor)*(float(v.profile.bow_anchor)-float(v.speed))+float(v.profile.bow_add))/float(v.profile.divisor))
static func valid_output(hook: String, v: Dictionary, result: Variant) -> bool:
	return typeof(result) == TYPE_FLOAT and is_finite(result) and result >= float(v.profile.melee_min if hook == HOOKS[0] else v.profile.bow_min) and result <= 1000000.0

@warning_ignore("integer_division")
static func elapsed_milliseconds(eligible_ns: int) -> Dictionary:
	if eligible_ns < 0 or eligible_ns > 256001000000000000: return {"ok":false,"kind":"elapsed_capacity"}
	return {"ok":true,"value":eligible_ns / 1000000} # Truncate once; retain ns independently.
