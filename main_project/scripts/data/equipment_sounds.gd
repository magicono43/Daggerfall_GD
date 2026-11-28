extends RefCounted
const KEYS = ["short-blade","long-blade","two-handed-blade","staff","clothing","jewellery","mace","flail","axe","bow","leather","chain","plate"]
const N = preload("res://scripts/data/actor_input_formats.gd")
const Paths = preload("res://scripts/mod/package_library.gd")
static func validate(id: String, v: Dictionary) -> String:
	if id != "equip-sounds" or v.size() != 8 or not v.get("clips") is Dictionary or v.clips.size() != KEYS.size(): return "Complete supported equipment sound palette required."
	for key in KEYS:
		if not N.integer(v.clips.get(key),0,4095): return "Explicit DAGGER.SND ordinal required."
	for field in ["weapons","armor","types"]:
		if not v.get(field) is Dictionary or v[field].is_empty() or v[field].size() > 256: return "Bounded equipment sound mappings required."
		for key in v[field]:
			if not Paths.valid_id(key) or v[field][key] not in KEYS: return "Stable equipment sound mapping required."
	if not v.get("plate_profiles") is Array or v.plate_profiles.size() > 256: return "Explicit forced-plate profiles required."
	var seen := {}
	for profile in v.plate_profiles:
		if not profile is String or not Paths.valid_id(profile) or seen.has(profile): return "Unique equipment sound profiles required."
		seen[profile] = true
	return ""
