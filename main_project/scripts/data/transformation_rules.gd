extends RefCounted
const Policy = preload("res://scripts/data/actor_baseline.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
const IDs = preload("res://scripts/mod/package_library.gd")
const FIELDS := ["schema","kind","family","label","appearance","compatible","priority","attributes","skills","abilities","form_abilities","immunity","hazards","minimum_rank","suppress","provenance"]
const ART := {"SCBG08I0.IMG":"VAMP00I0.CIF","WOLF00I0.IMG":"WERE01I0.IMG","BOAR00I0.IMG":"WERE00I0.IMG"}
const RACES := ["breton","redguard","nord","dark-elf","high-elf","wood-elf","khajiit","argonian"]

static func reason(id: String, v: Dictionary) -> String:
	if v.size()!=FIELDS.size() or not v.has_all(FIELDS) or v.family not in ["vampire","lycanthrope"]: return "Complete supported transformation required."
	if not v.label is String or v.label.strip_edges().is_empty() or v.label.length()>64 or not N.integer(v.priority,0,100000): return "Invalid identity label or priority."
	var art: Variant = v.appearance
	if not art is Dictionary or art.size()!=2 or not ART.has(art.get("background")) or ART[art.background]!=art.get("head") or (v.family=="vampire")!=art.head.ends_with(".CIF"): return "Matching head and background required."
	if not N.integer(v.minimum_rank,0,10) or not N.integer(v.immunity,0,127): return "Unsupported form protection."
	for field in ["compatible","abilities","form_abilities","hazards","suppress"]:
		if not v[field] is Array or v[field].size()>64: return "Bounded list required."
		var seen := {}
		for key in v[field]:
			if not IDs.valid_id(key) or seen.has(key): return "Distinct stable identities required."
			seen[key] = true
	if id in v.compatible or v.hazards.any(func(key): return key not in ["holy","sun"]) or v.suppress.any(func(key): return key not in ["swimming","climbing","weapon","defense"]): return "Unknown inherited trait or cyclic identity."
	if v.family=="lycanthrope" and "classic-spell-084" not in v.abilities: return "Both forms require the Morph Self entitlement."
	for field in ["attributes","skills"]:
		var allowed: Array = Policy.ATTRIBUTES if field=="attributes" else Policy.SKILLS
		if not v[field] is Dictionary: return "Explicit grant map required."
		for key in v[field]:
			if key not in allowed or not N.integer(v[field][key],0,1000): return "Invalid transformation grant."
	return ""
