extends RefCounted
## Session-activated DATA policy; normal mod/loose precedence, no UI switch.
const DOMAIN := "save.policy"
const VERSION := "save-policy-v1"

static func defaults() -> Dictionary:
	return {"schema":VERSION,"quicksave":"default","prompt_manual":true,"prompt_quick":true,"provenance":{"source":"SAVE-004/SAVE-005 approved baseline"}}

func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"reference_domains":[DOMAIN],"operations":["add","replace","patch"],"required_resources":["policies"],"capabilities":["data."+VERSION]}

func validate_resource_path(path: String) -> String:
	return "" if path == "policies" else "Save policy uses policies."

func bundled_contributions() -> Array:
	return [{"root":"res://content/save","file":"policy.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/save/policy.json")}]

func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary:
	return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}

static func reason(value: Variant) -> String:
	if not value is Dictionary or value.size() != 5 or value.get("schema") != VERSION or value.get("quicksave") not in ["default","append"] or typeof(value.get("prompt_manual")) != TYPE_BOOL or typeof(value.get("prompt_quick")) != TYPE_BOOL or not value.get("provenance") is Dictionary or value.provenance.is_empty(): return "Explicit default/append policy, independent Boolean prompts and provenance are required."
	return ""

func validate_record(id: String, value: Dictionary) -> String:
	return reason(value) if id == "native" else "The active save policy has stable ID native."

func validate_references(resources: Dictionary) -> Array:
	return [] if resources.get(DOMAIN+":policies",{}).get("records",{}).has("native") else [{"source":DOMAIN,"reason":"The native save policy is required."}]
