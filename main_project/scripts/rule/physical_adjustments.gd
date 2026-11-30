extends RefCounted
## RULE-015 replacement hooks. Eligible milliseconds are captured by COMBAT.
const CONTRACT := "physical-adjustment-v1"
const HOOKS := ["combat.weapon-hit","combat.weapon-damage"]
const E = preload("res://scripts/data/enemy_archetypes.gd")
func passthrough(v: Dictionary) -> int: return v.value
static func valid_input(v: Variant) -> bool:
	if not E.keys(v,["value","elapsed_ms","attacker","target","source","component","numeric"]): return false
	return preload("res://scripts/rule/physical_hit.gd").integer(v.value,-1000000000,1000000000) and preload("res://scripts/rule/physical_hit.gd").integer(v.elapsed_ms,0,1000000000000) and E.IDs.valid_id(v.attacker) and E.IDs.valid_id(v.target) and E.IDs.valid_id(v.component) and v.source is Dictionary and v.numeric is Dictionary and preload("res://scripts/combat/physical_numeric.gd").valid_input(v.numeric)
static func valid_output(hook: String, value: Variant) -> bool:
	var limit := 1000000000 if hook == "combat.weapon-damage" else 1000000
	return hook in HOOKS and preload("res://scripts/rule/physical_hit.gd").integer(value,-limit,limit)
func declare(registry: RefCounted) -> Dictionary:
	for hook in HOOKS:
		var declared: Dictionary = registry.declare_physical_hook(hook,passthrough)
		if not declared.ok: return declared
	return {"ok":true}
