extends RefCounted
## Ordinary material names and guarded equipment images.
const Catalog = preload("res://scripts/data/text_catalog.gd")
const Tokens = preload("res://scripts/data/text_tokens.gd")
const Paths = preload("res://scripts/mod/package_library.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
const FORMAT := ["material:string:plain","weapon:string:plain"]
const ARMOR_FORMAT := ["armor:string:plain","material:string:plain"]

static func text_reference(v: Variant) -> bool:
	return v is Dictionary and v.size() == 2 and v.get("collection") is String and Paths.valid_id(v.collection) and v.get("key") is String and Tokens.identifier(v.key)

static func validate(v: Dictionary) -> String:
	var field_count := 6+int(v.has("armor"))+int(v.has("inventory_records"))
	if v.size() != field_count or not text_reference(v.get("format")) or not v.get("profiles") is Dictionary or v.profiles.size() > 256 or not v.get("materials") is Dictionary or v.materials.size() > 256: return "Bounded weapon display profiles, material text and format required."
	var reason := validate_images(v.get("inventory_records",{}))
	if not reason.is_empty(): return reason
	if not v.has("armor") and (v.profiles.is_empty() or v.materials.is_empty()): return "Weapon-only display requires explicit profiles and material text."
	for profile in v.profiles:
		if not Paths.valid_id(profile) or v.profiles[profile] not in ["ordinary-material","hidden-material"]: return "Explicit supported material disclosure required."
	for material in v.materials:
		if not Paths.valid_id(material) or not text_reference(v.materials[material]): return "Explicit material text reference required."
	if v.has("armor"):
		var armor: Variant = v.armor
		if not armor is Dictionary or armor.size() != 3 or not text_reference(armor.get("format")) or not armor.get("profiles") is Dictionary or armor.profiles.size() > 256 or not armor.get("categories") is Dictionary or armor.categories.size() > 256: return "Bounded armor display profiles, category text and format required."
		for profile in armor.profiles:
			if not Paths.valid_id(profile) or armor.profiles[profile] not in ["ordinary-material","hidden-material"]: return "Explicit armor disclosure required, including helms and shields."
		for category in armor.categories:
			if not Paths.valid_id(category) or not text_reference(armor.categories[category]): return "Explicit armor category text required."
	return ""

static func validate_images(icons: Variant) -> String:
	if not icons is Dictionary or icons.size() > 256: return "Bounded equipment image mappings required."
	for profile in icons:
		var mapping: Variant = icons[profile]
		if not profile is String or not Paths.valid_id(profile) or not mapping is Dictionary or mapping.size() != 3+int(mapping.has("dye_target")) or not N.integer(mapping.get("expected"),0,127) or not N.integer(mapping.get("record"),0,127):
			return "Equipment image requires a profile and bounded source and replacement records."
		if mapping.has("dye_target") and mapping.dye_target not in ["clothing","metal"]:
			return "Equipment dye target must be clothing or metal."
		var archives: Variant = mapping.get("archives")
		if not archives is Array or archives.is_empty() or archives.size() > 512: return "Equipment image requires source archives."
		var seen := {}
		for archive in archives:
			if not N.integer(archive,0,511) or seen.has(int(archive)): return "Equipment image requires unique bounded source archives."
			seen[int(archive)] = true
	return ""

static func text_reason(resources: Dictionary, ref: Dictionary, required: Array) -> String:
	var v: Dictionary = resources.get(Catalog.DOMAIN+":"+ref.collection,{}).get("records",{}).get(ref.key,{}).get("value",{})
	if v.is_empty() or v.get("optional",true) or v.get("required") != required: return "Required weapon display text/signature missing."
	var entry: Dictionary = v.get("entries",{}).get(v.get("base",""),{})
	if not entry.get("usable",false) or entry.get("suppressed",false) or not Tokens.require_structure(entry.get("tokens",[]),[]).ok: return "Usable literal base display text required."
	if required.is_empty():
		var literal := ""
		for token: Dictionary in entry.get("tokens",[]):
			if token.kind == "text": literal += token.text
		if literal.strip_edges().is_empty(): return "Required display label must contain visible literal text."
	return ""

static func image_references(construction: Dictionary, source: String, images: Dictionary) -> Array:
	var issues: Array = []
	for profile in images:
		var template: Dictionary = construction.get(profile,{}).get("value",{})
		if template.get("kind") != "template" or template.get("type") not in ["weapon","ammo","armor","clothing"]:
			issues.append({"source":source,"target":profile,"reason":"Image requires an equipment construction template."})
	return issues

static func references(resources: Dictionary, v: Dictionary) -> Array:
	var construction: Dictionary = resources.get("item.construction:profiles",{}).get("records",{})
	var issues := image_references(construction,"weapon-display",v.get("inventory_records",{}))
	var reason := text_reason(resources,v.format,FORMAT) if not v.profiles.is_empty() else ""
	if not reason.is_empty(): issues.append({"source":"weapon-display","reason":reason})
	for material in v.materials:
		if construction.get(material,{}).get("value",{}).get("kind") != "material": issues.append({"source":material,"reason":"Display material missing."})
		reason = text_reason(resources,v.materials[material],[])
		if not reason.is_empty(): issues.append({"source":material,"reason":reason})
	for profile in v.profiles:
		var p: Dictionary = construction.get(profile,{}).get("value",{})
		if p.get("type") != "weapon": issues.append({"source":profile,"reason":"Display weapon template missing."}); continue
		if v.profiles[profile] != "ordinary-material": continue
		for material in p.materials:
			if not v.materials.has(material): issues.append({"source":profile,"reason":"Disclosed weapon material name missing: "+material})
	if v.has("armor"):
		# Hidden/unlisted profiles return their base name before reading a format.
		var disclosed: bool = v.armor.profiles.values().has("ordinary-material")
		reason = text_reason(resources,v.armor.format,ARMOR_FORMAT) if disclosed else ""
		if not reason.is_empty(): issues.append({"source":"armor-display","reason":reason})
		var categories: Dictionary = construction.get("policy",{}).get("value",{}).get("categories",{})
		for category in v.armor.categories:
			if not categories.has(category): issues.append({"source":category,"reason":"Display armor category missing."})
			reason = text_reason(resources,v.armor.categories[category],[])
			if not reason.is_empty(): issues.append({"source":category,"reason":reason})
		for profile in v.armor.profiles:
			var p: Dictionary = construction.get(profile,{}).get("value",{})
			if p.get("type") != "armor": issues.append({"source":profile,"reason":"Display armor template missing."}); continue
			if v.armor.profiles[profile] != "ordinary-material": continue
			for category in p.styles:
				if not v.armor.categories.has(category): issues.append({"source":profile,"reason":"Disclosed armor category name missing: "+category})
				if categories.get(category,{}).get("mode") == "material":
					for material in p.materials:
						if not v.materials.has(material): issues.append({"source":profile,"reason":"Disclosed armor material name missing: "+material})
	return issues
