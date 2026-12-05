extends RefCounted
## Narrow ordinary-material disclosure, not identification or magical naming.
const Catalog = preload("res://scripts/data/text_catalog.gd")
const Tokens = preload("res://scripts/data/text_tokens.gd")
const Paths = preload("res://scripts/mod/package_library.gd")
const FORMAT := ["material:string:plain","weapon:string:plain"]

static func text_reference(v: Variant) -> bool:
	return v is Dictionary and v.size() == 2 and v.get("collection") is String and Paths.valid_id(v.collection) and v.get("key") is String and Tokens.identifier(v.key)

static func validate(v: Dictionary) -> String:
	if v.size() != 6 or not text_reference(v.get("format")) or not v.get("profiles") is Dictionary or v.profiles.is_empty() or v.profiles.size() > 256 or not v.get("materials") is Dictionary or v.materials.is_empty() or v.materials.size() > 256: return "Bounded weapon display profiles, material text and format required."
	for profile in v.profiles:
		if not Paths.valid_id(profile) or v.profiles[profile] not in ["ordinary-material","hidden-material"]: return "Explicit supported material disclosure required."
	for material in v.materials:
		if not Paths.valid_id(material) or not text_reference(v.materials[material]): return "Explicit material text reference required."
	return ""

static func text_reason(resources: Dictionary, ref: Dictionary, required: Array) -> String:
	var v: Dictionary = resources.get(Catalog.DOMAIN+":"+ref.collection,{}).get("records",{}).get(ref.key,{}).get("value",{})
	if v.is_empty() or v.get("optional",true) or v.get("required") != required: return "Required weapon display text/signature missing."
	var entry: Dictionary = v.get("entries",{}).get(v.get("base",""),{})
	if not entry.get("usable",false) or entry.get("suppressed",false) or not Tokens.require_structure(entry.get("tokens",[]),[]).ok: return "Usable literal base display text required."
	return ""

static func references(resources: Dictionary, v: Dictionary) -> Array:
	var issues: Array = []
	var construction: Dictionary = resources.get("item.construction:profiles",{}).get("records",{})
	var reason := text_reason(resources,v.format,FORMAT)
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
	return issues
