extends RefCounted
## Replaceable nonmagical LOC policy. Source bytes remain immutable inputs.
const DOMAIN := "loc.mechanisms"
const VERSION := "nonmagical-mechanisms-v1"
## Optional on existing complete profiles. Patches replace the whole text group.
const LOCK_TEXT := {
	"held":"This is a magically held lock...",
	"retry":"Your Lockpicking skill must improve before another attempt.",
	"picked":"The lock clicks open.",
	"pick_failed":"It does not unlock.",
	"opened":"Unlock Successful.",
	"open_failed":"Lock is too powerful.",
	"locked":"Lock Successful.",
	"lock_failed":"Door is already locked."
}
const E = preload("res://scripts/data/enemy_archetypes.gd")
var classic: RefCounted
func _init(source: RefCounted = null) -> void: classic = source
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"reference_domains":[DOMAIN,"move.mechanism","media.assets"],"operations":["add","replace","patch"],"required_resources":["profiles","layouts"],"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path in ["profiles","layouts"] else "Mechanism profiles/layouts required."
func bundled_contributions() -> Array:
	return ["mechanism_profiles.json","mechanism_layouts.json"].map(func(file: String): return {"root":"res://content/loc","file":file,"version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/loc/"+file)})
## An edit addresses an existing placed identity, never an array ordinal.
## Keep original order and guard fields. Ordinary replacement remains supported.
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary:
	var value := previous.merged(fields,true).duplicate(true)
	if not fields.has("secret_edits"):
		if fields.has("secrets"): return {"ok":true,"value":value,"clear_field_prefix":"secrets/"}
		return {"ok":true,"value":value}
	var edits: Variant = fields.secret_edits
	if previous.get("kind") != "layout" or fields.has("secrets") or not edits is Dictionary or edits.is_empty() or edits.size() > 64:
		return {"ok":false,"reason":"Use one bounded secret_edits object or the entire secrets array."}
	value.erase("secret_edits")
	var positions := {}
	for entry: Dictionary in value.secrets: positions[entry.key] = entry
	var paths := fields.keys()
	paths.erase("secret_edits")
	var keys: Array = edits.keys()
	keys.sort()
	for key: String in keys:
		var patch: Variant = edits[key]
		if not positions.has(key) or not patch is Dictionary or patch.is_empty() or patch.has("key"):
			return {"ok":false,"reason":"Expected an existing stable mechanism key and nonempty fields: "+key}
		var entry: Dictionary = positions[key]
		var names: Array = patch.keys()
		names.sort()
		for field: String in names:
			var path := "secrets/"+key+"/"+field
			if field == "motion":
				if not entry.has("motion") or not patch.motion is Dictionary or patch.motion.is_empty():
					return {"ok":false,"reason":"Existing motion and nonempty motion fields required: "+key}
				var subfields: Array = patch.motion.keys()
				subfields.sort()
				for name: String in subfields:
					entry.motion[name] = patch.motion[name]
					paths.append(path+"/"+name)
			else:
				entry[field] = patch[field]
				paths.append(path)
	return {"ok":true,"value":value,"field_paths":paths}

func validate_record(_id: String, v: Dictionary) -> String:
	if not preload("res://scripts/save/bounded_json.gd").plain(v) or v.get("schema") != VERSION or not v.get("provenance") is Dictionary or v.provenance.is_empty(): return "Versioned policy and provenance required."
	if v.get("kind") == "layout":
		if not E.keys(v,["schema","kind","layout","profile","secrets","overrides","provenance"]) or not v.layout is String or not E.IDs.valid_id(v.profile) or not v.secrets is Array or v.secrets.size() > 64 or not v.overrides is Dictionary or v.overrides.size() > 1024: return "Complete bounded layout mechanism admission required."
		var seen := {}
		for s: Variant in v.secrets:
			if not s is Dictionary or not E.keys(s,["key","model","action","trigger","link","sweep_contacts"]+(["motion"] if s.has("motion") else [])+(["label"] if s.has("label") else [])) or not s.key is String or seen.has(s.key) or not E.N.integer(s.model,0,999999) or not E.N.integer(s.action,1,255) or not E.N.integer(s.trigger,0,255) or not s.link is String or not s.sweep_contacts is Array or s.sweep_contacts.size() > 16: return "Explicit distinct guarded secret binding required."
			if s.has("label") and (s.has("motion") or not s.label is String or s.label.is_empty() or s.label.length() > 256): return "A non-motion mechanism label must contain 1 to 256 characters."
			if s.has("motion"):
				var issue := preload("res://scripts/data/mechanism_actions.gd").reason(s.motion)
				if not issue.is_empty(): return issue
				if s.motion.family == "translation" and not s.sweep_contacts.is_empty(): return "Source translation qualifies continuous solid sweeps without authored static-interpenetration exclusions."
			var contact_error := contact_reason(s.key,s.sweep_contacts)
			if not contact_error.is_empty(): return contact_error
			seen[s.key] = true
		for key in v.overrides:
			var o: Variant = v.overrides[key]
			if not key is String or not o is Dictionary or not E.keys(o,["model","raw_lock","lock"]+(["magic_protected"] if o.has("magic_protected") else [])) or not o.get("magic_protected",false) is bool or not E.N.integer(o.model,0,999999) or not E.N.integer(o.raw_lock,0,4294967295) or not E.N.integer(o.lock,0,19): return "Guarded physical lock override required."
		return ""
	var fields := ["schema","kind","duration","angle_degrees","lock_lookup","pick","bash","sounds","show_exact","difficulty_labels","modes","collision","provenance"]
	if v.has("panel_enemy_obstruction"):
		fields.append("panel_enemy_obstruction")
		if v.panel_enemy_obstruction not in ["inherit","pass","block"]: return "Panel enemy obstruction must inherit, pass or block."
	if v.has("direct_modes"):
		fields.append("direct_modes")
		if not v.direct_modes is Array or v.direct_modes.size() > 4: return "Explicit direct mechanism modes required."
		for mode in v.direct_modes:
			if mode not in ["grab","talk","info","steal"] or v.direct_modes.count(mode) != 1: return "Unique supported direct mechanism modes required."
	if v.has("lock_text"):
		fields.append("lock_text")
		if not E.keys(v.lock_text,LOCK_TEXT.keys()): return "Complete lock_text responses required."
		for text in v.lock_text.values():
			if not text is String or text.strip_edges().is_empty() or text.length() > 256: return "Bounded nonempty lock_text required."
	if v.get("kind") != "profile" or not E.keys(v,fields): return "Complete door profile required."
	if not E.keys(v.modes,["steal","grab","info","talk"]) or v.modes.info not in ["info","toggle_unlocked"]: return "Info can inspect or toggle ordinary unlocked doors only."
	for mode in ["steal","grab","talk"]:
		if v.modes[mode] not in ["toggle","pick","unavailable"]: return "Unsupported door mode mapping."
	var c: Variant = v.collision
	if not c is Dictionary or not E.keys(c,["motion","open","closed","target_open","target_moving"]) or c.motion != "nonblocking" or c.open != "nonblocking" or c.closed != "clear-solid-occupants" or typeof(c.target_open) != TYPE_BOOL or typeof(c.target_moving) != TYPE_BOOL: return "Qualified nonblocking motion/open and occupant-clearance collision policy required. Other physical policies need their qualified owner."
	if typeof(v.show_exact) != TYPE_BOOL or not v.difficulty_labels is Array or v.difficulty_labels.is_empty() or v.difficulty_labels.size() > 16: return "Explicit lock description policy required."
	var threshold := -1
	for label: Variant in v.difficulty_labels:
		if not label is Dictionary or not E.keys(label,["minimum","text"]) or not E.N.integer(label.minimum,0,100) or label.minimum <= threshold or (threshold == -1 and label.minimum != 0) or not label.text is String or label.text.strip_edges().is_empty() or label.text.length() > 256: return "Ordered bounded qualitative thresholds starting at zero required."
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
	var sounds := {} # Invocation-local checks of the active external archive.
	for r: Dictionary in resources.get(DOMAIN+":layouts",{}).get("records",{}).values():
		if r.value.get("kind") != "layout" or resources.get(DOMAIN+":profiles",{}).get("records",{}).get(r.value.get("profile",""),{}).get("value",{}).get("kind") != "profile": issues.append({"source":DOMAIN+":layouts","target":r.value.get("profile",""),"reason":"Required mechanism profile missing."})
		for s: Dictionary in r.value.get("secrets",[]):
			if s.has("motion"):
				var policy: Dictionary = resources.get("move.mechanism:policy",{}).get("records",{}).get(s.motion.policy,{}).get("value",{})
				if policy.get("shape") != "source-mesh-group" or policy.get("crush",true): issues.append({"source":DOMAIN+":layouts","target":s.motion.policy,"reason":"Required qualified source mesh nonlethal policy missing."})
				var sound: Variant = s.motion.sound
				if classic != null and (sound is Dictionary and sound.has("classic_id") or (sound is int or sound is float) and sound > 0):
					var key := JSON.stringify(sound)
					if not sounds.has(key):
						var selected: Variant = int(sound.classic_id) if sound is Dictionary else {"ordinal":int(sound)}
						var raw: Dictionary = classic.read_record("DAGGER.SND",selected)
						sounds[key] = raw.ok and not raw.get("bytes",PackedByteArray()).is_empty()
					if not sounds[key]: issues.append({"source":DOMAIN+":layouts","target":key,"reason":"Required classic mechanism sound missing or empty."})
				if sound is Dictionary and sound.has("provider") and resources.get("media.assets:exports/"+sound.provider,{}).get("records",{}).get(sound.key,{}).get("value",{}).get("type") != "audio": issues.append({"source":DOMAIN+":layouts","target":sound.provider+"/"+sound.key,"reason":"Required mechanism audio export missing."})
				if sound is Dictionary and sound.has("target") and resources.get("media.assets:targets",{}).get("records",{}).get(sound.target,{}).get("value",{}).get("type") != "audio": issues.append({"source":DOMAIN+":layouts","target":sound.target,"reason":"Required mechanism audio target missing."})
		var plan := preload("res://scripts/data/mechanism_plan.gd").build(r.value.get("secrets",[]),r.value.layout)
		if not plan.ok: issues.append({"source":DOMAIN+":layouts","target":plan.key,"reason":plan.reason})
	return issues

static func contact_reason(key: String, peers: Array) -> String:
	var seen := {}
	for contact: Variant in peers:
		if not contact is Dictionary or not E.keys(contact,["key","record_sha256","resource_sha256"]) or not contact.key is String or contact.key == key or seen.has(contact.key): return "Distinct authored sweep contact required."
		for digest: Variant in [contact.record_sha256,contact.resource_sha256]:
			if not digest is String or digest.length() != 64 or not digest.is_valid_hex_number(false): return "Exact source/geometry contact guards required."
		seen[contact.key] = true
	return ""
