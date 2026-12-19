extends RefCounted
## Signed accuracy inputs, never damage reduction. All arithmetic is published DATA.
const PARTS := ["head","right-arm","left-arm","chest","hands","legs","feet"]
const N = preload("res://scripts/data/actor_input_formats.gd")

static func validate(v: Dictionary) -> String:
	if v.get("kind") == "protection-policy":
		return "" if v.size() == 6 and v.get("composition") in ["sum","lowest"] and N.integer(v.get("base"),-1000000,1000000) and N.integer(v.get("display_divisor"),1,1000000) else "Explicit signed protection composition required."
	if v.size() != 6 or v.get("kind") != "protection" or v.get("dependencies") != ["category","material"]: return "Explicit protection dependencies required."
	if not v.get("coverage") is Array or v.coverage.size() > PARTS.size(): return "Bounded explicit coverage required."
	var seen := {}
	for part in v.coverage:
		if part not in PARTS or seen.has(part): return "Unique supported body parts required."
		seen[part] = true
	if not v.get("values") is Dictionary or v.values.is_empty() or v.values.size() > 256: return "Explicit category/material values required."
	for category in v.values:
		if not preload("res://scripts/mod/package_library.gd").valid_id(category) or not v.values[category] is Dictionary or v.values[category].is_empty() or v.values[category].size() > 256: return "Explicit material values required."
		for material in v.values[category]:
			if not preload("res://scripts/mod/package_library.gd").valid_id(material) or not N.integer(v.values[category][material],-1000000,1000000): return "Bounded signed armor value required."
	return ""

static func compose(sources: Dictionary, policy: Dictionary) -> Dictionary:
	var totals := {}
	for part in PARTS: totals[part] = int(policy.base)
	for source: Dictionary in sources.values():
		for part in source.coverage:
			if policy.composition == "sum": totals[part] += int(source.value)
			else: totals[part] = mini(totals[part],int(policy.base)+int(source.value))
	if policy.has("enemy_ceiling"):
		for part in PARTS: totals[part] = mini(totals[part],int(policy.enemy_ceiling))
	return totals
