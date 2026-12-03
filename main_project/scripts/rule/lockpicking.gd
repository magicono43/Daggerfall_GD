extends RefCounted
const CONTRACT := "lockpicking-formula-v1"
const HOOKS := ["loc.lockpick-raw","loc.lockpick-chance"]
static func valid_input(v: Variant) -> bool:
	if not v is Dictionary or v.size() not in [4,5] or not v.has_all(["skill","level","difficulty","policy"]): return false
	for key in ["skill","level","difficulty"]:
		if typeof(v[key]) != TYPE_INT or abs(v[key]) > 1000000: return false
	if v.has("raw") and (typeof(v.raw) != TYPE_INT or absi(v.raw) > 1000000000000000): return false
	if not v.policy is Dictionary or not v.policy.has_all(["skill","level","difficulty","offset","minimum","maximum"]): return false
	for value in v.policy.values():
		if not preload("res://scripts/data/actor_input_formats.gd").integer(value,-1000000,1000000): return false
	return int(v.policy.minimum) >= 0 and int(v.policy.maximum) <= 100 and v.policy.minimum <= v.policy.maximum
func raw(v: Dictionary) -> int:
	var p: Dictionary = v.policy
	return int(p.skill)*v.skill+int(p.level)*v.level+int(p.difficulty)*v.difficulty+int(p.offset)
func chance(v: Dictionary) -> int: return clampi(int(v.raw),int(v.policy.minimum),int(v.policy.maximum))
