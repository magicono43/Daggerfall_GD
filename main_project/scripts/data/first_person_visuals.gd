extends RefCounted
## Versioned view-only definitions. Owner-selected sources never originate here.
const DOMAIN := "av.first-person"
const VERSION := "first-person-visuals-v1"
const E = preload("res://scripts/data/enemy_archetypes.gd")
const CLASSIC_DIRECTIONS := ["idle","down","down-left","left","right","down-right","up"]
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"reference_domains":[DOMAIN,"media.assets","item.construction"],"operations":["add","replace","patch"],"required_resources":["profiles"],"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path == "profiles" else "First-person visuals use profiles."
func bundled_contributions() -> Array:
	return [{"root":"res://content/combat","file":"first_person.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/combat/first_person.json")}]
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary: return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}
func validate_record(_id: String, v: Dictionary) -> String:
	if not E.keys(v,["schema","sources","profiles","materials","sway","provenance"]) or v.schema != VERSION or not v.provenance is Dictionary or v.provenance.is_empty(): return "Complete versioned visual mapping required."
	if not v.sources is Dictionary or v.sources.is_empty() or v.sources.size() > 256 or not v.profiles is Dictionary or v.profiles.size() > 256 or not v.materials is Dictionary or v.materials.size() > 256: return "Bounded explicit visual tables required."
	# Validate the whole profile table before following cross-profile references.
	for id in v.profiles:
		if not E.IDs.valid_id(id) or not v.profiles[id] is Dictionary: return "Stable profile identity and object value required."
	for id in v.sources:
		if not E.IDs.valid_id(id): return "Stable source identity required."
		var mapping: Variant = v.sources[id]
		if mapping is Dictionary:
			if not E.keys(mapping,["left","right"]) or not v.profiles.has(mapping.left) or not v.profiles.has(mapping.right): return "Dedicated hand mappings require both profiles."
		elif not mapping is String or not v.profiles.has(mapping): return "Source requires a declared visual profile."
	for material in v.materials:
		var remap: Variant = v.materials[material]
		if not E.IDs.valid_id(material) or not remap is Array or remap.size() != 16: return "Material requires sixteen palette replacements."
		for index in remap:
			if not E.N.integer(index,0,255): return "Byte palette index required."
	for id in v.profiles:
		var p: Variant = v.profiles[id]
		if p is Dictionary and p.has("sway"):
			var invalid_sway := sway_reason(p.sway)
			if not invalid_sway.is_empty(): return invalid_sway
			p = p.duplicate(); p.erase("sway")
		if p is Dictionary and p.has("fallback"):
			if not p.fallback is String or not v.profiles.has(p.fallback) or p.fallback == id or v.profiles[p.fallback].has("fallback"): return "Fallback must name a compatible terminal profile."
			p = p.duplicate(); p.erase("fallback")
		if p is Dictionary and p.get("kind") in ["sprite","model"]:
			var invalid := media_profile(p)
			if not invalid.is_empty(): return invalid
			continue
		if not E.IDs.valid_id(id) or not E.keys(p,["file","directions","alignment","offset","mirror_left","required"]) or typeof(p.required) != TYPE_BOOL: return "Explicit classic profile required."
		if not p.mirror_left is Array or p.mirror_left.size() > 65: return "Explicit mirror-compatible directions required."
		for direction in p.mirror_left:
			if not p.directions is Dictionary or not p.directions.has(direction): return "Unknown mirror direction."
		if not p.file is String or p.file.length() > 64 or p.file.contains("\\") or p.file.contains(":") or p.file.get_file() != p.file or not p.file.begins_with("WEAPO") or not p.file.ends_with(".CIF"): return "Bounded classic weapon source required."
		if not direction_map(p.directions): return "Bounded stable direction map including idle required."
		var legacy: bool = p.alignment is Array and p.offset is Array
		if legacy:
			if p.alignment.size() != 7 or p.offset.size() != 7: return "Seven legacy classic anchors required."
			for direction in p.directions:
				if direction not in CLASSIC_DIRECTIONS: return "Additional classic directions require keyed alignment and offset."
		elif not p.alignment is Dictionary or not p.offset is Dictionary or not E.keys(p.alignment,p.directions.keys()) or not E.keys(p.offset,p.directions.keys()): return "Classic anchors must match declared direction identities."
		for key in p.directions:
			if not E.N.integer(p.directions[key],0,31): return "Bounded record required."
		for alignment in p.alignment if legacy else p.alignment.values():
			if alignment not in ["left","right","center"]: return "Declared anchor required."
		for offset in p.offset if legacy else p.offset.values():
			if not E.number(offset,0,1): return "Bounded normalized offset required."
	return sway_reason(v.sway)
static func direction_map(v: Variant) -> bool:
	if not v is Dictionary or not v.has("idle") or v.size() > 65: return false
	for id in v:
		if not E.IDs.valid_id(id): return false
	return true
static func sway_reason(v: Variant) -> String:
	if not v is Dictionary: return "Explicit sway profile required."
	var fields := ["amplitude","response"]
	if v.has("phase_weights"):
		fields.append("phase_weights")
		if not E.keys(v.phase_weights,["idle","windup","recovery"]): return "Explicit sway phase weights required."
		for weight in v.phase_weights.values():
			if not E.number(weight,0,1): return "Sway phase weights must be in 0..1."
	if not E.keys(v,fields) or not E.number(v.amplitude,0,0.05) or not E.number(v.response,0,20): return "Sway is bounded to five percent of the logical view."
	return ""
func validate_references(resources: Dictionary) -> Array:
	var records: Dictionary = resources.get(DOMAIN+":profiles",{}).get("records",{})
	var issues: Array = []
	if not records.has("stock"): issues.append({"source":"first-person","target":"stock","reason":"Stock visual map required."})
	for id in records:
		var invalid := validate_record(id,records[id].value)
		if not invalid.is_empty(): issues.append({"source":id,"reason":invalid}); continue
		var visual: Dictionary = records[id].value
		var templates: Dictionary = resources.get("item.construction:profiles",{}).get("records",{})
		for source in visual.sources:
			# AV's explicit enchanted source suffix has the base weapon's material
			# inventory. Prefer an exact template ID if one is actually registered.
			var template_id: String = source if templates.has(source) else source.trim_suffix("-enchanted")
			var template: Dictionary = templates.get(template_id,{}).get("value",{})
			if template.get("type") != "weapon": continue
			var mapping: Variant = visual.sources[source]
			var profiles: Array = [mapping] if mapping is String else mapping.values()
			var classic := false
			for profile in profiles:
				var p: Dictionary = visual.profiles[profile]
				classic = classic or p.get("kind") not in ["sprite","model"]
				if p.has("fallback"): classic = classic or visual.profiles[p.fallback].get("kind") not in ["sprite","model"]
			if classic:
				for material in template.materials:
					if not visual.materials.has(material): issues.append({"source":source,"target":material,"reason":"Required classic weapon material remap absent."})
		for p in records[id].value.profiles.values():
			if p.get("kind") not in ["sprite","model"]: continue
			var references: Array = [p.asset] if p.kind == "model" else []
			if p.kind == "sprite":
				for sequence in p.sequences.values(): references.append_array(sequence)
			for reference in references:
				var export: Dictionary = resources.get("media.assets:exports/"+reference.provider,{}).get("records",{}).get(reference.key,{})
				if export.get("value",{}).get("type") != ("model" if p.kind == "model" else "image") or (p.kind == "model" and export.get("value",{}).get("profile") != "animated-view-glb-v1"): issues.append({"source":id,"target":reference.provider+"/"+reference.key,"reason":"Required compatible first-person media export absent."})
	return issues
static func media_reference(v: Variant) -> bool:
	return E.keys(v,["provider","key"]) and v.provider is String and not v.provider.is_empty() and E.IDs.valid_id(v.key)
static func media_profile(p: Dictionary) -> String:
	var common := ["kind","placements","required","strike"]
	common.append_array(["asset","clips","fov"] if p.kind == "model" else ["sequences"])
	if not E.keys(p,common) or typeof(p.required) != TYPE_BOOL or not E.number(p.strike,0.01,0.99) or not E.keys(p.placements,["left","right"]): return "Explicit media placement, strike alignment and requiredness required."
	for hand in p.placements:
		var placement: Variant = p.placements[hand]
		if p.kind == "model":
			if not E.keys(placement,["position","rotation","scale"]): return "Model TRS placement required."
			for key in ["position","rotation","scale"]:
				if not placement[key] is Array or placement[key].size() != 3: return "Three-component placement required."
				for value in placement[key]:
					if not E.number(value,0.001 if key == "scale" else -3,3): return "Bounded view-relative transform required."
		else:
			if not E.keys(placement,["anchor","scale","mirror"]) or not placement.anchor is Array or placement.anchor.size() != 2 or not E.number(placement.scale,0.1,4) or typeof(placement.mirror) != TYPE_BOOL: return "Explicit sprite anchor/scale/mirror required."
			for value in placement.anchor:
				if not E.number(value,0,1): return "Normalized sprite anchor required."
	var map: Variant = p.clips if p.kind == "model" else p.sequences
	if not direction_map(map): return "Bounded stable action presentation bindings including idle required."
	if p.kind == "model":
		if not media_reference(p.asset) or not E.number(p.fov,50,100): return "Animated model export and 50..100 degree view FOV required."
		for name in map.values():
			if not name is String or name.is_empty(): return "Named visual clips required."
	else:
		for sequence in map.values():
			if not sequence is Array or sequence.is_empty() or sequence.size() > 256: return "Bounded sprite sequence required."
			for image in sequence:
				if not media_reference(image): return "Exact image export required."
	return ""
