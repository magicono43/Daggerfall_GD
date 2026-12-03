extends RefCounted
## Replaceable nonmagical LOC policy. Source bytes remain immutable inputs.
const DOMAIN := "loc.mechanisms"
const VERSION := "nonmagical-mechanisms-v1"
const E = preload("res://scripts/data/enemy_archetypes.gd")
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"reference_domains":[DOMAIN],"operations":["add","replace","patch"],"required_resources":["profiles","layouts"],"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path in ["profiles","layouts"] else "Mechanism profiles/layouts required."
func bundled_contributions() -> Array:
	return ["mechanism_profiles.json","mechanism_layouts.json"].map(func(file: String): return {"root":"res://content/loc","file":file,"version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/loc/"+file)})
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary: return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}
func validate_record(_id: String, v: Dictionary) -> String:
	if not preload("res://scripts/save/bounded_json.gd").plain(v) or v.get("schema") != VERSION or not v.get("provenance") is Dictionary or v.provenance.is_empty(): return "Versioned policy and provenance required."
	if v.get("kind") == "layout":
		if not E.keys(v,["schema","kind","layout","profile","secrets","overrides","provenance"]) or not v.layout is String or not E.IDs.valid_id(v.profile) or not v.secrets is Array or v.secrets.size() > 64 or not v.overrides is Dictionary or v.overrides.size() > 1024: return "Complete bounded layout mechanism admission required."
		var seen := {}
		for s: Variant in v.secrets:
			if not s is Dictionary or not E.keys(s,["key","model","action","trigger","link","sweep_contacts"]) or not s.key is String or seen.has(s.key) or not E.N.integer(s.model,0,999999) or not E.N.integer(s.action,1,255) or not E.N.integer(s.trigger,0,255) or not s.link is String or not s.sweep_contacts is Array or s.sweep_contacts.size() > 16: return "Explicit distinct guarded secret binding required."
			var contacts := {}
			for contact: Variant in s.sweep_contacts:
				if not contact is Dictionary or not E.keys(contact,["key","record_sha256","resource_sha256"]) or not contact.key is String or contact.key == s.key or contacts.has(contact.key): return "Distinct authored sweep contact required."
				for digest: Variant in [contact.record_sha256,contact.resource_sha256]:
					if not digest is String or digest.length() != 64 or not digest.is_valid_hex_number(false): return "Exact source/geometry contact guards required."
				contacts[contact.key] = true
			seen[s.key] = true
		for key in v.overrides:
			var o: Variant = v.overrides[key]
			if not key is String or not o is Dictionary or not E.keys(o,["model","raw_lock","lock"]) or not E.N.integer(o.model,0,999999) or not E.N.integer(o.raw_lock,0,4294967295) or not E.N.integer(o.lock,0,19): return "Guarded physical lock override required."
		return ""
	if v.get("kind") != "profile" or not E.keys(v,["schema","kind","duration","angle_degrees","lock_lookup","pick","bash","sounds","show_exact","difficulty_labels","modes","collision","provenance"]): return "Complete door profile required."
	if not v.modes is Dictionary or not E.keys(v.modes,["steal","grab","info","talk"]) or v.modes.info != "info": return "Explicit door modes with pure Info required."
	for mode in ["steal","grab","talk"]:
		if v.modes[mode] not in ["toggle","pick","unavailable"]: return "Unsupported door mode mapping."
	var c: Variant = v.collision
	if not c is Dictionary or not E.keys(c,["motion","open","closed","target_open","target_moving"]) or c.motion != "nonblocking" or c.open != "nonblocking" or c.closed != "clear-solid-occupants" or typeof(c.target_open) != TYPE_BOOL or typeof(c.target_moving) != TYPE_BOOL: return "Qualified nonblocking motion/open and occupant-clearance collision policy required. Other physical policies need their qualified owner."
	if typeof(v.show_exact) != TYPE_BOOL or not v.difficulty_labels is Array or v.difficulty_labels.is_empty() or v.difficulty_labels.size() > 16: return "Explicit lock description policy required."
	var threshold := -1
	for label: Variant in v.difficulty_labels:
		if not label is Dictionary or not E.keys(label,["minimum","text"]) or not E.N.integer(label.minimum,0,100) or label.minimum <= threshold or (threshold == -1 and label.minimum != 0) or not label.text is String or label.text.is_empty() or label.text.length() > 256: return "Ordered bounded qualitative thresholds starting at zero required."
		threshold = int(label.minimum)
	if not E.number(v.duration,0.05,30) or not E.number(v.angle_degrees,-180,180) or absf(float(v.angle_degrees)) < 1 or not v.lock_lookup is Array or v.lock_lookup.size() != 16: return "Finite motion and sixteen-entry source lock lookup required."
	for lock in v.lock_lookup:
		if not E.N.integer(lock,0,255): return "Invalid source lock interpretation."
	if not v.pick is Dictionary or not E.keys(v.pick,["skill","level","difficulty","offset","minimum","maximum","practice"]) or not v.bash is Dictionary or not E.keys(v.bash,["offset","difficulty"]): return "Integer chance parameters required."
	for n in v.pick.values()+v.bash.values():
		if not E.N.integer(n,-1000000,1000000): return "Bounded integer coefficients required; no fractional rounding."
	if v.pick.minimum < 0 or v.pick.maximum > 100 or v.pick.minimum > v.pick.maximum or v.pick.practice < 0: return "Invalid pick chance/practice bounds."
	if not v.sounds is Dictionary or not E.keys(v.sounds,["open","close","bash","unlock"]): return "Explicit source sound selectors required."
	for n in v.sounds.values():
		if not E.N.integer(n,0,511): return "Invalid sound selector."
	return ""
func validate_references(resources: Dictionary) -> Array:
	var issues := []
	for r: Dictionary in resources.get(DOMAIN+":layouts",{}).get("records",{}).values():
		if r.value.get("kind") != "layout" or resources.get(DOMAIN+":profiles",{}).get("records",{}).get(r.value.get("profile",""),{}).get("value",{}).get("kind") != "profile": issues.append({"source":DOMAIN+":layouts","target":r.value.get("profile",""),"reason":"Required mechanism profile missing."})
	return issues
