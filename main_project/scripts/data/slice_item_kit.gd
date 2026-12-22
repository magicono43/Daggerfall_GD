extends RefCounted
## Explicit pre-M3 setup, replaceable at the scenario's ordinary DATA boundary.
const VERSION := "pre-m3-melee-kit-v1"
const MAX_ENTRIES := 16 # Bounded explicit review roster; never a catalog product.
const E = preload("res://scripts/data/enemy_archetypes.gd")
static func reason(v: Variant) -> String:
	var kit_fields := ["schema","id","entries","provenance"]
	if v is Dictionary and v.has("coins"): kit_fields.append("coins")
	if v is Dictionary and v.has("supplies"): kit_fields.append("supplies")
	if not E.keys(v,kit_fields) or v.schema != VERSION or not E.IDs.valid_id(v.id) or not v.provenance is Dictionary or v.provenance.is_empty(): return "Explicit versioned pre-M3 kit and provenance required."
	if not v.entries is Array or v.entries.is_empty() or v.entries.size() > MAX_ENTRIES: return "A slice kit requires one to sixteen supported equipment or portable supply entries."
	var seen := {}
	for entry: Variant in v.entries:
		var fields := ["id","profile","material","body"] if entry is Dictionary and not entry.has("category") else ["id","profile","category","body","style"]
		if entry is Dictionary and entry.has("category") and entry.has("material"): fields.append("material")
		if entry is Dictionary and entry.has("quantity"):
			fields.append("quantity")
			if not E.N.integer(entry.quantity,1,1000000): return "Positive bounded starting stack quantity required."
		if not E.keys(entry,fields) or not E.IDs.valid_id(entry.id) or seen.has(entry.id): return "Unique stable kit entry with explicit construction facts required."
		for field in fields:
			if field == "quantity": continue
			if not E.IDs.valid_id(entry[field]): return "Explicit kit construction identity required."
		seen[entry.id] = true
	if not v.get("supplies",[]) is Array or v.get("supplies",[]).size() > 16: return "Bounded explicit mundane supplies required."
	for supply: Variant in v.get("supplies",[]):
		if not E.keys(supply,["id","profile"]) or not E.IDs.valid_id(supply.id) or not E.IDs.valid_id(supply.profile) or seen.has(supply.id): return "Distinct supply identity and profile required."
		seen[supply.id] = true
	if not v.get("coins",[]) is Array or v.get("coins",[]).size() > 16: return "Bounded explicit starting coins required."
	for coin: Variant in v.get("coins",[]):
		if not E.keys(coin,["id","profile","quantity"]) or not E.IDs.valid_id(coin.id) or seen.has(coin.id) or not E.IDs.valid_id(coin.profile) or not E.N.integer(coin.quantity,1,2147483647): return "Distinct starting coin identity, denomination and positive quantity required."
		seen[coin.id] = true
	return ""
static func construction(entry: Dictionary) -> Dictionary:
	var result := {"profile":entry.profile,"body":entry.body,"category":entry.get("category","weapon"),"quantity":entry.get("quantity",1)}
	for field in ["material","style","dye"]:
		if entry.has(field): result[field] = entry[field]
	return result
static func pool(v: Dictionary) -> Array:
	var result := []
	for entry: Dictionary in v.entries:
		if entry.profile not in result: result.append(entry.profile)
	for entry: Dictionary in v.get("supplies",[]):
		if entry.profile not in result: result.append(entry.profile)
	result.sort(); return result
static func reference_reason(resources: Dictionary, v: Dictionary) -> String:
	for supply: Dictionary in v.get("supplies",[]):
		if resources.get("item.construction:profiles",{}).get("records",{}).get(supply.profile,{}).get("value",{}).get("kind") not in ["spellbook","utility-supply"]: return "A supply requires its actual qualified ITEM provider."
	var policies: Dictionary = resources.get("item.capacity-tender:profiles",{}).get("records",{})
	for coin: Dictionary in v.get("coins",[]):
		if policies.get(coin.profile,{}).get("value",{}).get("kind") != "denomination" or coin.profile not in policies.get("baseline-money",{}).get("value",{}).get("order",[]): return "Starting coins require a resolved custody denomination."
	for entry: Dictionary in v.entries:
		var p: Dictionary = resources.get("item.construction:profiles",{}).get("records",{}).get(entry.profile,{}).get("value",{})
		var category: String = entry.get("category","weapon")
		var mode: String = "material" if category == "weapon" else resources.get("item.construction:profiles",{}).get("records",{}).get("policy",{}).get("value",{}).get("categories",{}).get(category,{}).get("mode","")
		var material: Dictionary = resources.get("item.construction:profiles",{}).get("records",{}).get(entry.get("material",""),{}).get("value",{})
		var equip: Dictionary = resources.get("item.equipment:profiles",{}).get("records",{}).get("stock-"+entry.profile,{}).get("value",{})
		if p.get("kind") == "template" and p.get("type") in ["light","oil","ammo"]:
			if p.type != "ammo":
				if entry.has("material") or category != "neutral" or entry.body not in p.bodies or not p.styles.neutral.has(entry.get("style","")):
					return "Portable lights and oil require a supported neutral appearance."
				if entry.get("quantity",1) > 1 and p.identity != "stack": return "Individual light entries require quantity one."
				continue
			if category != "neutral" or entry.body not in p.get("bodies",[]) or not p.get("styles",{}).get("neutral",{}).has(entry.get("style","")): return "Compatible ordinary ammo kit entry required."
			if (p.materials.is_empty() and entry.has("material")) or (not p.materials.is_empty() and (entry.get("material","") not in p.materials or material.get("kind") != "material")): return "Explicit compatible ammo material required."
			continue
		if entry.get("quantity",1) != 1: return "Equipment kit entries have quantity one."
		if p.get("kind") != "template" or p.get("type") not in ["weapon","armor"] or entry.body not in p.get("bodies",[]) or not p.get("styles",{}).has(category): return "Kit requires resolved ordinary equipment/category/body definitions."
		if p.type == "weapon" and category != "weapon": return "Weapon kit entry requires weapon category."
		if entry.has("style") and not p.styles[category].has(entry.style): return "Kit requires a compatible explicit style."
		if mode == "material":
			if entry.get("material","") not in p.get("materials",[]) or material.get("kind") != "material": return "Kit requires an explicit compatible material."
		elif mode not in ["leather","chain"] or entry.has("material"): return "Nonmetal armor kit entries must omit material."
		if equip.get("kind") != "item" or not equip.get("categories",{}).has(category) or not equip.get("materials",{}).has(entry.get("material","none")) or not equip.get("powers",[]).is_empty(): return "Kit requires explicit nonmagical equipment mappings."
		if (p.type == "weapon" and equip.get("hand_role") not in ["weapon","two-handed","bow"]) or (p.type == "armor" and equip.get("hand_role") not in ["none","shield"]): return "Kit requires qualified physical weapons or body armor/shields."
	return ""
static func actor_reason(resources: Dictionary, v: Dictionary, career: Dictionary) -> String:
	var decoded: Dictionary = preload("res://scripts/char/preset_career.gd").equipment_restrictions(career.get("data",{}).get("flags",{}))
	if not decoded.ok: return "Kit requires supported actor equipment restrictions."
	for entry: Dictionary in v.entries:
		var mapping: Dictionary = resources.get("item.equipment:profiles",{}).get("records",{}).get("stock-"+entry.profile,{}).get("value",{})
		for restriction in mapping.get("restrictions",[])+mapping.get("categories",{}).get(entry.get("category","weapon"),[])+mapping.get("materials",{}).get(entry.get("material","none"),[]):
			if restriction in decoded.restrictions: return "Slice actor career forbids declared review equipment."
	return ""
