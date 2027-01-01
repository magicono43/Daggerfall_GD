extends RefCounted
## Presentation only; keys identify current WORLD locations, never infer visits.
const DOMAIN := "ui.status"
const VERSION := "status-profile-v1"
const KEYS := ["location","location_region","unknown_location","time","legal","unknown_legal","healthy","unknown_health","pools"]
const VALUES := {
	"location":["location","region"], "location_region":["location","region"],
	"time":["hour","minute","weekday","day","ordinal","month","year"],
	"legal":["jurisdiction","standing"],
	"pools":["health","max_health","fatigue","max_fatigue","magicka","max_magicka"]}
var views: RefCounted
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"reference_domains":[DOMAIN],"operations":["add","replace","patch"],"required_resources":["profiles"],"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path == "profiles" else "Status profiles required."
func bundled_contributions() -> Array:
	return [{"root":"res://content/ui","file":"status.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/ui/status.json")}]
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary: return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}
static func words(v: Variant, maximum := 300) -> bool: return v is String and not v.strip_edges().is_empty() and v.length() <= maximum
func validate_record(id: String, v: Dictionary) -> String:
	if v.has("details_first") and typeof(v.details_first) != TYPE_BOOL: return "Status details_first must be a boolean."
	var required := ["schema","view","weekdays","months","ordinals","locations","templates"]
	if id != "default" or not v.has_all(required) or v.size() != required.size()+int(v.has("details_first")) or v.schema != VERSION or not preload("res://scripts/mod/package_library.gd").valid_id(v.view): return "Complete supported Status profile required."
	for pair in [["weekdays",7],["months",12],["ordinals",4]]:
		if not v.get(pair[0]) is Array or v[pair[0]].size() != pair[1]: return "Complete calendar labels required."
		for label in v[pair[0]]:
			if not words(label,80): return "Readable calendar label required."
	if not v.get("locations") is Dictionary or v.locations.size() > 1024: return "Bounded location display map required."
	for location in v.locations:
		var value: Variant = v.locations[location]
		if not words(location,200) or not value is Dictionary or value.size() != 2 or not words(value.get("name")) or not value.get("region") is String or value.region.length() > 300: return "Stable location name/optional region required."
	if not v.get("templates") is Dictionary or v.templates.size() != KEYS.size() or not v.templates.has_all(KEYS): return "Complete Status templates required."
	for key in KEYS:
		if not words(v.templates[key],2000): return "Readable Status template required."
		var pattern := RegEx.create_from_string("\\{([^{}]+)\\}")
		for match_ in pattern.search_all(v.templates[key]):
			if match_.get_string(1) not in VALUES.get(key,[]): return "Unavailable Status placeholder for " + key + "."
		var remainder := pattern.sub(v.templates[key],"",true)
		if remainder.contains("{") or remainder.contains("}"): return "Malformed Status placeholder."
	return ""
func validate_references(resources: Dictionary) -> Array:
	var record: Dictionary = resources.get(DOMAIN+":profiles",{}).get("records",{}).get("default",{})
	return [] if not record.is_empty() and views != null and views.available(record.value.view) else [{"source":DOMAIN,"reason":"Selected Status view unavailable."}]
