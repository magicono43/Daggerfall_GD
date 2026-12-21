extends RefCounted
## Bounded declarative PH rest policy. No executable hooks in definition values.
const DOMAIN := "time.rest"
const VERSION := "rest-policy-v1"
const N = preload("res://scripts/data/calendar_policy.gd")
const MODES := ["timed","healed","loiter"]
const REASONS := ["complete","stopped","threat","unverified","unrecoverable","dead","restricted","site","clock-limit"]
const E = preload("res://scripts/data/enemy_archetypes.gd")
var include_m2 := false
var views: RefCounted
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"reference_domains":[DOMAIN,"npc.archetypes"],"reference_projection":{"npc.archetypes":"values"},"operations":["add","replace","patch"],"required_resources":["policies"],"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path == "policies" else "Only rest policies supported."
func bundled_contributions() -> Array:
	var bytes := FileAccess.get_file_as_bytes("res://content/time/rest.json")
	if not include_m2:
		var data: Dictionary = JSON.parse_string(bytes.get_string_from_utf8())
		data.entries[0].value.erase("encounters")
		bytes = JSON.stringify(data).to_utf8_buffer()
	return [{"root":"res://content/time","file":"rest.json","version":VERSION,"bytes":bytes}]
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary:
	var result := previous.duplicate(true); result.merge(fields,true)
	# Tuning one radius or switch preserves other winners. A change between
	# policy shapes must still supply the complete replacement.
	if fields.get("safety") is Dictionary and previous.get("safety") is Dictionary:
		var change: Dictionary = fields.safety
		var prior: Dictionary = previous.safety
		if not change.has("pursuit") and change.get("rule",prior.get("rule")) == prior.get("rule"):
			result.safety = prior.merged(change,true)
	var paths := fields.keys()
	if fields.get("encounters") is Dictionary:
		# Keep the existing top-level attribution and the actual winners when
		# an unrelated patch changes odds, modes or another dungeon table.
		for field in fields.encounters:
			if field == "tables" and fields.encounters.tables is Dictionary:
				for key in fields.encounters.tables: paths.append("encounters/tables/"+str(key))
			else: paths.append("encounters/"+str(field))
	if fields.get("encounters") is Dictionary and previous.get("encounters") is Dictionary:
		result.encounters = previous.encounters.merged(fields.encounters,true)
		if fields.encounters.get("tables") is Dictionary:
			result.encounters.tables = previous.encounters.tables.merged(fields.encounters.tables,true)
	return {"ok":true,"value":result,"field_paths":paths}
static func _radius(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(value) and value >= 0.1 and value <= 256

## Older complete encounter replacements retain their contributor semantics.
static func shared_alerts(policy: Dictionary) -> bool:
	return policy.get("encounters",{}).get("alert_mode","contributors") == "shared"

static func encounter_reason(p: Variant) -> String:
	if not p is Dictionary: return "Dungeon encounter policy required."
	var fields := ["enabled","modes","require_alert","alert_on_denial","period_minutes","window_minutes","numerator","denominator","min_metres","max_metres","attempts","living_limit","tables"]
	if p.has("alert_mode"):
		if p.alert_mode not in ["shared","contributors"]: return "Use shared or contributors for the encounter alert mode."
		fields.append("alert_mode")
	if not E.keys(p,fields):
		return "Complete dungeon encounter policy required."
	for field in ["enabled","require_alert","alert_on_denial"]:
		if not p[field] is bool: return "Boolean encounter switches required."
	if not E.ids(p.modes): return "Unique encounter modes required."
	for mode in p.modes:
		if mode not in MODES: return "Unknown encounter mode."
	if not N.json_integer(p.period_minutes,1,525600) or not N.json_integer(p.window_minutes,1,int(p.period_minutes)):
		return "Encounter window must fit the positive minute period."
	if not N.json_integer(p.denominator,1,2147483647) or not N.json_integer(p.numerator,0,int(p.denominator)):
		return "Encounter probability must be an exact fraction between zero and one."
	if not _radius(p.min_metres) or not _radius(p.max_metres) or p.max_metres < p.min_metres or not N.json_integer(p.attempts,1,256) or not N.json_integer(p.living_limit,0,256):
		return "Invalid encounter distance, placement budget or living limit."
	if not p.tables is Dictionary or p.tables.is_empty() or p.tables.size() > 256: return "Dungeon encounter tables required."
	for key in p.tables:
		if not key is String or not key.is_valid_int() or str(int(key)) != key or int(key) < 0 or int(key) > 255: return "Use a numeric dungeon type key."
		var table: Variant = p.tables[key]
		if not table is Array or table.is_empty() or table.size() > 256: return "Encounter tables require 1–256 level slots."
		for id in table:
			if id != "" and not E.IDs.valid_id(id): return "Use an enemy archetype ID or an empty unavailable slot."
	return ""

static func reason(v: Variant) -> String:
	if not v is Dictionary or v.size() != 13+int(v.has("encounters")) or v.get("schema") != VERSION or not preload("res://scripts/mod/package_library.gd").valid_id(v.get("view")) or v.get("environment") not in ["interior-darkness","interior-light"] or v.get("partial_hour") != "discard" or v.get("loiter_recovery") != false: return "Supported complete rest policy required; executable/partial/loiter recovery policies are unsupported."
	if not N.json_integer(v.get("segment_ms"),1,600000) or not N.json_integer(v.get("reroll_hours"),1,10000) or typeof(v.get("checkpoint")) != TYPE_BOOL: return "Checked rest segment and end routing required."
	if not v.get("modes") is Dictionary or v.modes.size() != 3: return "Three explicit rest modes required."
	for mode in MODES:
		var m: Variant = v.modes.get(mode)
		if not m is Dictionary or m.size() != 3 or typeof(m.get("enabled")) != TYPE_BOOL or not N.json_integer(m.get("limit"),0 if mode == "healed" else 1,0 if mode == "healed" else 10000): return "Explicit mode limit/enabled policy required; heal-until has no duration limit."
		if not (m.get("pace_seconds") is int or m.get("pace_seconds") is float) or not is_finite(m.pace_seconds) or m.pace_seconds < 0.001 or m.pace_seconds > 60: return "Finite responsive rest pacing required."
	if v.has("encounters"):
		var error := encounter_reason(v.encounters)
		if not error.is_empty(): return error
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
	var resource: Dictionary = resources.get(DOMAIN+":policies",{})
	var record: Dictionary = resource.get("records",{}).get("dungeon",{})
	if record.is_empty() or views == null or not views.available(record.value.view): return [{"source":DOMAIN,"reason":"Required dungeon rest policy/view unavailable."}]
	var catalog: Dictionary = resources.get("npc.archetypes:catalog",{}).get("records",{})
	var tables: Dictionary = record.value.get("encounters",{}).get("tables",{})
	for key: String in tables:
		for id: String in tables[key]:
			if id.is_empty(): continue
			var actor: Dictionary = catalog.get(id,{}).get("value",{})
			if actor.get("kind") != "archetype" or actor.get("reaction") != "hostile":
				return [_table_issue(resource,record,key,id,"Dungeon encounter requires a resolved hostile archetype.")]
			var body: Dictionary = catalog.get(actor.body,{}).get("value",{})
			if body.get("kind") != "body" or body.get("water") != "dry" or body.get("locomotion") not in ["ground","flying"]:
				return [_table_issue(resource,record,key,id,"Rest placement requires a dry ground or flying body.")]
	return []

static func _table_issue(resource: Dictionary, record: Dictionary, key: String, id: String, reason: String) -> Dictionary:
	var path := "encounters/tables/"+key
	# Complete add/replace contributions precede all surviving leaf patches.
	var contributors: Array = record.get("contributors",[])
	var baseline: Dictionary = resource.get("replacement_source",{} if contributors.is_empty() else contributors.front())
	return {"source":"dungeon","record":"dungeon","target":id,"reason":reason,
		"referring":DOMAIN+":policies#dungeon/"+path,"provider":record.get("fields",{}).get(path,baseline)}
