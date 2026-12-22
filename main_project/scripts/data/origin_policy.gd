extends RefCounted
## WORLD-002. Moddable triggers, fixed collision/precision limits.
const DOMAIN := "world.origin"
const VERSION := "world-origin-v1"
const LIMIT_XZ := 512.0
const LIMIT_Y := 256.0
const ROOT := "res://content/scenarios"

func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"reference_domains":[DOMAIN],"operations":["add","replace","patch"],
		"required_resources":["policy"],"capabilities":["data."+VERSION]}

func bundled_contributions() -> Array:
	return [{"root":ROOT,"file":"origin.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes(ROOT+"/origin.json")}]

func validate_resource_path(path: String) -> String:
	return "" if path == "policy" else "WORLD uses the shared policy resource."

func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary:
	return {"ok":true,"value":previous.merged(fields,true)}

func validate_record(id: String, value: Dictionary) -> String:
	if id != "active" or value.size() != 4 or value.get("schema") != VERSION or not value.get("provenance") is String or value.provenance.strip_edges().is_empty():
		return "Complete versioned active origin policy and provenance required."
	for field: String in ["horizontal_m","vertical_m"]:
		var n: Variant = value.get(field)
		var maximum := LIMIT_XZ * 0.5 if field == "horizontal_m" else LIMIT_Y * 0.5
		if not (n is float or n is int) or not is_finite(float(n)) or n < 0.5 or n > maximum:
			return "%s must be a finite distance in metres from 0.5 through %.1f." % [field,maximum]
	return ""

func validate_references(_resources: Dictionary) -> Array:
	return []

func validate_replace(_previous: Dictionary, entries: Array) -> Dictionary:
	return {"ok":entries.size() == 1 and entries[0] is Dictionary and entries[0].get("id") == "active","reason":"Keep the active origin policy."}
