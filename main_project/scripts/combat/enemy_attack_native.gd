extends RefCounted
## COMBAT's settled native melee contract. No admission, draw or world callback.
const E = preload("res://scripts/data/enemy_archetypes.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
const V = preload("res://scripts/save/native_vectors.gd")
const Limit := 9007199254740991

static func fail() -> Dictionary: return {"ok":false,"kind":"invalid_native_enemy_attack_history"}
static func operation(id: Variant, serial: int) -> bool:
	if not id is String or not id.begins_with("enemy-melee-"): return false
	var suffix: String = id.trim_prefix("enemy-melee-")
	return suffix.is_valid_int() and str(int(suffix)) == suffix and int(suffix) >= 1 and int(suffix) <= serial

static func validate(p: Dictionary) -> Dictionary:
	if p.outcomes != {}: return fail()
	for actor in p.states:
		var s: Variant = p.states[actor]
		if not E.IDs.valid_id(actor) or not s is Dictionary or not E.keys(s,["remaining_ns","phase_ns","attack"]) or not N.integer(s.remaining_ns,0,1000000000000000) or not N.integer(s.phase_ns,0,10000000000) or s.get("attack") != {}: return fail()
	return {"ok":true}
