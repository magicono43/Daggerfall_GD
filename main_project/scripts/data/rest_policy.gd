extends RefCounted
## Bounded declarative PH rest policy. No executable hooks in definition values.
const DOMAIN := "time.rest"
const VERSION := "rest-policy-v1"
const N = preload("res://scripts/data/calendar_policy.gd")
const MODES := ["timed","healed","loiter"]
const REASONS := ["complete","stopped","threat","unverified","unrecoverable","dead","restricted","site","clock-limit"]
var views: RefCounted
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"reference_domains":[DOMAIN],"operations":["add","replace","patch"],"required_resources":["policies"],"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path == "policies" else "Only rest policies supported."
func bundled_contributions() -> Array:
	return [{"root":"res://content/time","file":"rest.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/time/rest.json")}]
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary:
	var result := previous.duplicate(true); result.merge(fields,true)
	# Tuning one radius or switch preserves other winners. A change between
	# policy shapes must still supply the complete replacement.
	if fields.get("safety") is Dictionary and previous.get("safety") is Dictionary:
		var change: Dictionary = fields.safety
		var prior: Dictionary = previous.safety
		if not change.has("pursuit") and change.get("rule",prior.get("rule")) == prior.get("rule"):
			result.safety = prior.merged(change,true)
	return {"ok":true,"value":result}
static func _radius(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(value) and value >= 0.1 and value <= 256

static func reason(v: Variant) -> String:
	if not v is Dictionary or v.size() != 13 or v.get("schema") != VERSION or not preload("res://scripts/mod/package_library.gd").valid_id(v.get("view")) or v.get("environment") not in ["interior-darkness","interior-light"] or v.get("partial_hour") != "discard" or v.get("loiter_recovery") != false: return "Supported complete rest policy required; executable/partial/loiter recovery policies are unsupported."
	if not N.json_integer(v.get("segment_ms"),1,600000) or not N.json_integer(v.get("reroll_hours"),1,10000) or typeof(v.get("checkpoint")) != TYPE_BOOL: return "Checked rest segment and end routing required."
	if not v.get("modes") is Dictionary or v.modes.size() != 3: return "Three explicit rest modes required."
	for mode in MODES:
		var m: Variant = v.modes.get(mode)
		if not m is Dictionary or m.size() != 3 or typeof(m.get("enabled")) != TYPE_BOOL or not N.json_integer(m.get("limit"),0 if mode == "healed" else 1,0 if mode == "healed" else 10000): return "Explicit mode limit/enabled policy required; heal-until has no duration limit."
		if not (m.get("pace_seconds") is int or m.get("pace_seconds") is float) or not is_finite(m.pace_seconds) or m.pace_seconds < 0.001 or m.pace_seconds > 60: return "Finite responsive rest pacing required."
	if not v.get("safety") is Dictionary: return "Rest safety policy required."
	var safety: Dictionary = v.safety
	if not _radius(safety.get("near_metres")): return "Bounded rest proximity in metres required."
	if safety.get("rule") == "target-sight":
		if safety.size() != 4 or typeof(safety.get("require_spawn_band")) != TYPE_BOOL or typeof(safety.get("sight_blocks")) != TYPE_BOOL:
			return "Explicit spawn-band and current sight switches required."
	elif safety.size() != 3 or safety.get("pursuit") != "simulation-memory" or not _radius(safety.get("aware_metres")) or safety.aware_metres < safety.near_metres:
		return "Use target-sight or the complete legacy simulation-memory policy."
	if not v.get("reasons") is Dictionary or v.reasons.size() > 64 or not v.reasons.has_all(REASONS): return "Complete stable rest reasons required."
	for id in v.reasons:
		if not preload("res://scripts/mod/package_library.gd").valid_id(id): return "Stable rest reason identity required."
		var r: Variant = v.reasons.get(id)
		if not r is Dictionary or r.size() != 2 or not N.json_integer(r.get("priority"),0,10000) or not r.get("message") is String or r.message.is_empty() or r.message.length() > 500: return "Stable rest reason priority and message required."
	if not v.get("labels") is Dictionary or v.labels.size() != 10: return "Complete rest labels required."
	for key in ["timed","healed","loiter","stop","back","hours","elapsed","retry","confirm","cancel"]:
		if not v.labels.get(key) is String or v.labels[key].is_empty() or v.labels[key].length() > 160: return "Readable rest label required."
	if not v.get("shortcuts") is Dictionary or v.shortcuts.size() != 4: return "Rest dialog shortcuts required."
	var keys := []
	for key in ["timed","healed","loiter","stop"]:
		var s: Variant = v.shortcuts.get(key)
		if not s is String or s.length() != 1 or s not in "ABCDEFGHIJKLMNOPQRSTUVWXYZ" or s in keys: return "Distinct ASCII dialog shortcuts required."
		keys.append(s)
	return ""
func validate_record(id: String, value: Dictionary) -> String: return reason(value) if id == "dungeon" else "Only the qualified dungeon rest profile is supported."
func validate_references(resources: Dictionary) -> Array:
	var record: Dictionary = resources.get(DOMAIN+":policies",{}).get("records",{}).get("dungeon",{})
	return [] if not record.is_empty() and views != null and views.available(record.value.view) else [{"source":DOMAIN,"reason":"Required dungeon rest policy/view unavailable."}]
