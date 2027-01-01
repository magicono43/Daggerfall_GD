extends RefCounted
## Semantic DATA adapter. Reader records remain structural, never globally enabled.
const DOMAIN := "item.construction"
const VERSION := "item-construction-v1"
const ALCHEMY = preload("res://scripts/data/alchemy.gd")
const READABLES = preload("res://scripts/data/readables.gd")
const LIGHT = preload("res://scripts/item/portable_light.gd")
const SPECIAL_TYPES := ["drug","ingredient","potion","recipe","book","map","religious","accessory","light","oil","goods"]
const OPEN_SPELLBOOK := "open-spellbook"
const N = preload("res://scripts/data/actor_input_formats.gd")
const Paths = preload("res://scripts/mod/package_library.gd")
var classic: RefCounted
var visual_checks := 0
static func sources() -> Array:
	# Explicit supported appearance inventory. Added providers/archives must declare
	# their own early reader support; runtime coordinate guessing is unavailable.
	var result: Array = []
	for archive in [200,201,202,204,205,206,207,208,209,210,211,213,216,254,233,234,235,236,237,238,239,240,241,242,245,246,247,248,249,250,251,252]:
		result.append({"file":"TEXTURE.%03d" % archive,"format":"classic-texture-v1"})
	return result
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"reference_domains":[DOMAIN,"item-spell.inputs","magic.definitions","magic.health","magic.timed","magic.conditions"],"operations":["add","replace","patch"],"required_resources":["profiles"],"capabilities":["data."+VERSION],"classic_sources":sources()}
func validate_resource_path(path: String) -> String:
	return "" if path == "profiles" else "Construction uses profiles."
func bundled_contributions() -> Array:
	var result := []
	for file in ["construction.json","object_supplies.json","religious.json","portable_lights.json","accessories.json","alchemy.json","drugs.json","readables.json","goods.json","relic_bases.json"]: result.append({"root":"res://content/items","file":file,"version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/items/"+file)})
	return result
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary:
	var value := previous.merged(fields,true).duplicate(true)
	# Permit single-property edits without erasing independent profile choices.
	if previous.get("type") in ["light","oil","religious","drug"] and previous.get("special") is Dictionary and fields.get("special") is Dictionary:
		value.special = previous.special.merged(fields.special,true).duplicate(true)
		var paths := fields.keys()
		paths.erase("special")
		for key: String in fields.special: paths.append("special."+key)
		return {"ok":true,"value":value,"field_paths":paths}
	return {"ok":true,"value":value}
static func keys(v: Variant) -> bool:
	if not v is Array or v.is_empty() or v.size() > 1024: return false
	var seen := {}
	for id in v:
		if not id is String or not Paths.valid_id(id) or seen.has(id): return false
		seen[id] = true
	return true
static func selector_reason(p: Variant) -> String:
	if not p is Dictionary or p.size() != 8 or p.get("mode") != "legacy-strict" or not keys(p.get("materials")) or not keys(p.get("categories")): return "Complete strict selector required."
	if not p.get("entries") is Array or p.entries.size() != p.materials.size() or not p.get("chances") is Array or p.chances.size() != p.categories.size(): return "Complete selector mappings required."
	for key in ["pivot","below","above"]:
		if not N.integer(p.get(key),0,1000): return "Unsafe level policy."
	var sum := 0
	for n in p.entries:
		if not N.integer(n,0,1000000): return "Invalid legacy entry."
		sum += int(n)
	if sum < 256: return "Uncovered clamp endpoint."
	sum = 0
	for n in p.chances:
		if not N.integer(n,0,100): return "Invalid category chance."
		sum += int(n)
	return "" if sum == 100 else "Category chances must cover 100 draws."
func validate_record(_id: String, v: Dictionary) -> String:
	if v.get("schema") != VERSION or not v.get("provenance") is Dictionary or v.provenance.is_empty(): return "Version and provenance required."
	if v.get("kind") == "spellbook":
		if v.size() != (5 if v.has("default_action") else 4) or not Paths.valid_id(v.get("template","")) or v.get("default_action",OPEN_SPELLBOOK) not in [OPEN_SPELLBOOK,"none"]:
			return "Explicit mundane spellbook source template and supported default action required."
		return ""
	if v.get("kind") == "utility-supply":
		var s: Variant = v.get("supply")
		if v.size() != 5 or not Paths.valid_id(v.get("template","")) or not s is Dictionary or s.size() != 5 or s.get("type") != "soul-container" or not N.integer(s.get("capacity"),0,1000000000) or not N.integer(s.get("priority"),-1000000,1000000) or not keys(s.get("knowledge")) or not s.get("label") is String or s.label.is_empty() or s.label.length() > 256: return "Explicit individual soul-container supply policy required."
		return ""
	if v.get("kind") == "policy":
		if v.size() != 10 or not keys(v.get("dyes")) or not keys(v.get("bodies")) or not keys(v.get("clothing_dyes")) or not v.get("categories") is Dictionary: return "Complete construction policy required."
		var error := selector_reason(v.get("selector"))
		if not error.is_empty(): return error
		if not v.get("dye_adapters") is Dictionary or v.dye_adapters.size() != v.dyes.size(): return "Complete dye adapters required."
		for dye in v.dyes:
			var mapping: Variant = v.dye_adapters.get(dye)
			if not mapping is Dictionary or mapping.size() != 2 or mapping.get("provider") != "classic-dye-v1" or not N.integer(mapping.get("code"),0,25) or int(mapping.code) in [10,11,12,13,14,17]: return "Unsupported dye provider/code."
		var generation: Variant = v.get("generation")
		if not generation is Dictionary or generation.size() != 5 or generation.get("template") != "uniform" or generation.get("style") != "uniform" or generation.get("dye") != "uniform" or not N.integer(generation.get("ammo_min"),1,2147483647) or not N.integer(generation.get("ammo_max"),generation.ammo_min,2147483647): return "Complete supported generation distribution required."
		for dye in v.clothing_dyes:
			if dye not in v.dyes: return "Missing clothing dye."
		for id in v.categories:
			if id == "semantic": return "Category 'semantic' is reserved for ITEM semantic intake."
			var category: Variant = v.categories[id]
			if not Paths.valid_id(id) or not category is Dictionary or category.size() != 2 or category.get("mode") not in ["leather","chain","material","neutral"] or category.get("dye") not in v.dyes: return "Unsupported category adapter."
		for id in v.selector.categories:
			if not v.categories.has(id): return "Unmapped selected category."
		return ""
	if v.get("kind") == "material":
		if v.size() != 7 or not v.get("coefficients") is Dictionary or v.coefficients.size() != 3 or not v.get("dye") is String or v.get("provider") != "builtin.properties-v1": return "Complete supported material provider required."
		for key in ["value","weight","condition"]:
			if not N.integer(v.coefficients.get(key),1,1000000): return "Unsafe material coefficient."
		if v.get("pending_consumers") != ["combat","equipment","save"]: return "Construction cannot certify future consumers."
		return ""
	if v.get("kind") != "template" or v.size() != 13 + int(v.has("special")) or v.get("provider") != "builtin.properties-v1" or v.get("type") not in ["weapon","armor","clothing","ammo"] + SPECIAL_TYPES or v.get("identity") not in ["item","stack"]: return "Complete supported template profile required."
	if not v.get("materials") is Array or (v.type in ["weapon","armor"] and not keys(v.materials)) or (v.type == "clothing" and not v.materials.is_empty()) or (v.type == "ammo" and not v.materials.is_empty() and not keys(v.materials)): return "Explicit compatible material inventory required."
	if not Paths.valid_id(v.get("template","")) or not keys(v.get("bodies")) or not keys(v.get("dyes")) or not v.get("styles") is Dictionary or v.styles.is_empty() or not v.get("visual") is Dictionary: return "Definition and complete appearance mapping required."
	if v.get("default_dye") not in v.dyes: return "Supported explicit default dye required."
	if v.visual.size() != 3 or v.visual.get("provider") != "classic-item-appearance-v1" or not v.visual.get("archives") is Dictionary or v.visual.archives.size() != v.bodies.size() or not N.integer(v.visual.get("record"),0,127): return "Unsupported visual provider."
	for body in v.bodies:
		if not N.integer(v.visual.archives.get(body),0,511): return "Required body archive missing."
	for category in v.styles:
		if category == "semantic": return "Category 'semantic' is reserved for ITEM semantic intake."
		if (v.type == "weapon" and category != "weapon") or (v.type in ["ammo","clothing"] and category != "neutral") or (v.type == "armor" and category in ["weapon","neutral"]): return "Incompatible template/category mapping."
		if not Paths.valid_id(category) or not v.styles[category] is Dictionary or v.styles[category].is_empty(): return "Compatible style mappings required."
		for style in v.styles[category]:
			if not Paths.valid_id(style) or style == "default" or not N.integer(v.styles[category][style],0,254): return "Stable style key and explicit resource variant required."
	if v.type == "ammo" and (v.identity != "stack" or v.styles.keys() != ["neutral"]): return "Ordinary arrows are neutral stacks."
	if v.type in SPECIAL_TYPES:
		if not v.materials.is_empty() or v.styles.keys() != ["neutral"]: return "Special possessions require neutral construction."
		if v.type == "light": return LIGHT.reason(v)
		if v.identity != ("stack" if v.type in ["drug","ingredient","potion","book","oil"] else "item"): return "Unsupported special possession identity."
		match v.type:
			"drug","ingredient","potion","recipe": return ALCHEMY.reason(v)
			"book","map": return READABLES.reason(v)
			"religious","oil": return LIGHT.reason(v)
			"accessory":
				if v.has("special") and (not v.special is Dictionary or v.special.size() != 1 or typeof(v.special.get("slotless")) != TYPE_BOOL):
					return "Expected an explicit boolean slotless accessory declaration."
				return ""
	elif v.type != "ammo" and v.identity != "item": return "Equipment has individual identity."
	if v.has("special"): return "Unexpected special item policy."
	return ""
func validate_references(resources: Dictionary) -> Array:
	var records: Dictionary = resources.get(DOMAIN+":profiles",{}).get("records",{})
	var policy: Dictionary = records.get("policy",{}).get("value",{})
	if policy.get("kind") != "policy": return [{"source":DOMAIN,"reason":"Construction policy missing."}]
	var issues: Array = ALCHEMY.issues(resources)
	var checked_visuals := {}
	visual_checks = 0
	for id in policy.selector.materials:
		if records.get(id,{}).get("value",{}).get("kind") != "material": issues.append({"source":id,"reason":"Material mapping missing."})
	for id in records:
		var v: Dictionary = records[id].value
		if v.kind in ["spellbook","utility-supply"]:
			var book: Dictionary = resources.get("item-spell.inputs:catalog",{}).get("records",{}).get(v.template,{}).get("value",{})
			if book.get("kind") != "item" or book.has("behavior") or not N.integer(book.get("data",{}).get("basePrice"),0,1000000000) or not N.integer(book.data.get("hitPoints"),0,1000000000) or not N.integer(float(book.data.get("baseWeight",-1))*500000,0,500000000): issues.append({"source":id,"reason":"Required ordinary spellbook properties unavailable."})
			continue
		if v.kind == "material" and v.dye not in policy.dyes: issues.append({"source":id,"reason":"Material dye missing."})
		if v.kind != "template": continue
		if v.type == "light" and not v.special.refuel.is_empty():
			var bottle: Dictionary = records.get(v.special.refuel,{}).get("value",{})
			if bottle.get("kind") != "template" or bottle.get("type") != "oil":
				var fields: Dictionary = records[id].get("fields",{})
				var source: Dictionary = fields.get("special.refuel",fields.get("special",{}))
				var token: String = source.get("token","")
				issues.append({"source":id,"referring":records[id].get("identity",{}),"target":v.special.refuel,"provider":source,
					"token":token,"omittable":not token.is_empty() and not str(source.get("provider","")).begins_with("@shipped/"),
					"reason":"A refillable light requires a resolved oil profile: "+v.special.refuel})
		var base: Dictionary = resources.get("item-spell.inputs:catalog",{}).get("records",{}).get(v.template,{})
		if base.get("value",{}).get("kind") != "item" or base.value.has("behavior") or not N.integer(base.value.data.get("basePrice"),0,1000000000) or not N.integer(base.value.data.get("hitPoints"),0,1000000000) or not N.integer(float(base.value.data.get("baseWeight",-1))*500000,0,500000000):
			issues.append({"source":id,"reason":"Unsupported base definition/properties/provider."})
			continue
		for body in v.bodies:
			if body not in policy.bodies: issues.append({"source":id,"reason":"Missing body mapping."})
		for dye in v.dyes:
			if dye not in policy.dyes: issues.append({"source":id,"reason":"Missing dye mapping."})
		var uses_material: bool = v.type == "weapon" or (v.type == "ammo" and not v.materials.is_empty()) or v.styles.keys().any(func(category): return policy.categories.get(category,{}).get("mode") == "material")
		for material in v.materials:
			var mapped: Dictionary = records.get(material,{}).get("value",{})
			if mapped.get("kind") != "material": issues.append({"source":id,"reason":"Compatible material mapping missing."})
			elif uses_material and mapped.dye not in v.dyes: issues.append({"source":id,"reason":"Compatible material default dye is outside template dye inventory: "+material+"/"+mapped.dye})
		for category in v.styles:
			if category not in ["neutral","weapon"] and not policy.categories.has(category): issues.append({"source":id,"reason":"Missing category mapping."})
			var category_policy: Dictionary = policy.categories.get(category,{})
			if v.type == "armor" and not category_policy.is_empty() and category_policy.mode != "material" and category_policy.dye not in v.dyes: issues.append({"source":id,"reason":"Category default dye is outside template dye inventory: "+category+"/"+category_policy.dye})
			for variant in v.styles[category].values():
				if int(variant) >= maxi(1,int(base.value.data.variants)) or int(v.visual.record)+int(variant) > 127: issues.append({"source":id,"reason":"Visual variant outside template inventory."})
				for archive in v.visual.archives.values():
					var tuple := "%d:%d" % [int(archive),int(v.visual.record)+int(variant)]
					if checked_visuals.has(tuple): continue
					checked_visuals[tuple] = true
					visual_checks += 1
					var visual: Dictionary = classic.read_record("TEXTURE.%03d" % int(archive),{"record":int(v.visual.record)+int(variant),"frame":0}) if classic != null else {"ok":false}
					if not visual.ok: issues.append({"source":id,"reason":"Required classic appearance unavailable: "+tuple})
	return issues
