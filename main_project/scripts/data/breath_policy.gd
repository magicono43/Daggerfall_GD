extends RefCounted
## Authored survival baseline. CHAR owns phase/reserve and lethal settlement.
const D = preload("res://scripts/magic/definitions.gd")
const DOMAIN := "actor.breath"
const VERSION := "breath-policy-v1"
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"operations":["add","replace","patch"],"required_resources":["policy"],
		"reference_domains":[DOMAIN],"capabilities":["data."+VERSION]}
func bundled_contributions() -> Array:
	return [{"root":"res://content/actors","file":"breath.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/actors/breath.json")}]
func validate_resource_path(path: String) -> String: return "" if path == "policy" else "Breath policy required."
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary: return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}
func validate_record(_id: String, v: Dictionary) -> String:
	if not D.keys(v,["schema","decrement_usec","amount","racial_restore","zero","provenance"]) or v.schema != VERSION or not D.N.integer(v.decrement_usec,1000,1000000000) or not D.N.integer(v.amount,1,1000000) or v.zero != "lethal" or not v.provenance is Dictionary or v.provenance.is_empty(): return "Complete bounded breath consumption/zero policy required."
	if not D.keys(v.racial_restore,["numerator","denominator"]) or not D.N.integer(v.racial_restore.denominator,1,1000000) or not D.N.integer(v.racial_restore.numerator,0,v.racial_restore.denominator): return "Exact inherited racial restoration odds required."
	return ""
func validate_references(resources: Dictionary) -> Array:
	return [] if resources.get(DOMAIN+":policy",{}).get("records",{}).has("player") else [{"source":DOMAIN,"reason":"Player breath policy required."}]
