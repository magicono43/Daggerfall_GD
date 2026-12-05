extends RefCounted
## Explicit pre-M3 setup, replaceable at the scenario's ordinary DATA boundary.
const VERSION := "pre-m3-melee-kit-v1"
const MAX_ENTRIES := 16 # Bounded PH four-family / ten-material review roster.
const E = preload("res://scripts/data/enemy_archetypes.gd")
static func reason(v: Variant) -> String:
	if not E.keys(v,["schema","id","entries","provenance"]) or v.schema != VERSION or not E.IDs.valid_id(v.id) or not v.provenance is Dictionary or v.provenance.is_empty(): return "Explicit versioned pre-M3 kit and provenance required."
	if not v.entries is Array or v.entries.is_empty() or v.entries.size() > MAX_ENTRIES: return "A slice kit requires one to sixteen ordinary melee entries."
	var seen := {}
	for entry: Variant in v.entries:
		if not E.keys(entry,["id","profile","material","body"]) or not E.IDs.valid_id(entry.id) or seen.has(entry.id): return "Unique stable kit entry required."
		for field in ["profile","material","body"]:
			if not E.IDs.valid_id(entry[field]): return "Explicit kit construction identity required."
		seen[entry.id] = true
	return ""
static func pool(v: Dictionary) -> Array:
	var result := []
	for entry: Dictionary in v.entries:
		if entry.profile not in result: result.append(entry.profile)
	result.sort(); return result
static func reference_reason(resources: Dictionary, v: Dictionary) -> String:
	for entry: Dictionary in v.entries:
		var p: Dictionary = resources.get("item.construction:profiles",{}).get("records",{}).get(entry.profile,{}).get("value",{})
		var material: Dictionary = resources.get("item.construction:profiles",{}).get("records",{}).get(entry.material,{}).get("value",{})
		var equip: Dictionary = resources.get("item.equipment:profiles",{}).get("records",{}).get("stock-"+entry.profile,{}).get("value",{})
		if p.get("kind") != "template" or p.get("type") != "weapon" or entry.material not in p.get("materials",[]) or entry.body not in p.get("bodies",[]) or material.get("kind") != "material": return "Kit requires resolved ordinary weapon/material/body definitions."
		if equip.get("hand_role") not in ["weapon","two-handed"] or not equip.get("powers",[]).is_empty(): return "Kit requires supported nonmagical melee equipment."
	return ""
static func actor_reason(resources: Dictionary, v: Dictionary, career: Dictionary) -> String:
	var decoded: Dictionary = preload("res://scripts/char/preset_career.gd").equipment_restrictions(career.get("data",{}).get("flags",{}))
	if not decoded.ok: return "Kit requires supported actor equipment restrictions."
	for entry: Dictionary in v.entries:
		var mapping: Dictionary = resources.get("item.equipment:profiles",{}).get("records",{}).get("stock-"+entry.profile,{}).get("value",{})
		for restriction in mapping.get("restrictions",[])+mapping.get("categories",{}).get("weapon",[])+mapping.get("materials",{}).get(entry.material,[]):
			if restriction in decoded.restrictions: return "Slice actor career forbids a declared review weapon."
	return ""
