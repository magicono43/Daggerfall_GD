extends RefCounted
## Metres, seconds, raw percent. Whole records pass shipped → MOD → loose.
const DOMAIN := "move.climb"
const VERSION := "climb-policy-v1"
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"reference_domains":[DOMAIN],"operations":["add","replace","patch"],"required_resources":["policy"],"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path == "policy" else "Only climbing policy is supported."
func bundled_contributions() -> Array:
	return [{"root":"res://content/move","file":"climb.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/move/climb.json")}]
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary:
	var result := previous.duplicate(true)
	for field in fields: result[field] = fields[field]
	return {"ok":true,"value":result}
static func reason(p: Variant) -> String:
	var bounds := {"entry_seconds":[0.1,5.0],"continue_seconds":[0.1,5.0],"recovery_seconds":[0.1,5.0],"grab_seconds":[0.1,5.0],"start_chance":[0,100],"continue_chance":[0,100],"grab_chance":[0,100],"recovery_chance":[0,100],"racial_bonus":[-1000,1000],"enhanced_skill":[0.01,10.0],"minimum_skill":[-1000,1000],"maximum_skill":[-1000,1000],"luck_bonus":[0,1000],"speed_divisor":[1.0,100.0],"enhanced_speed":[0.01,10.0],"maximum_speed":[0.05,10.0],"wall_y":[0.0,0.5],"reach":[0.01,0.12],"gap":[0.004,0.03],"stride":[0.005,0.03],"entry_degrees":[1.0,45.0],"top_out_speed":[0.05,12.0],"intent":[0.05,0.9],"release_intent":[0.0,0.2],"join_tolerance":[0.002,0.03],"exit_up":[0.1,5.0],"exit_out":[0.1,5.0],"rappel_seconds":[0.2,2.0],"rappel_drop":[0.5,2.5],"rappel_reach":[0.1,1.5],"rappel_min_drop":[1.0,4.0],"rappel_speed":[0.5,6.0]}
	if not p is Dictionary or p.size() != bounds.size()+2 or p.get("schema") != VERSION or not p.get("provenance") is Dictionary or p.provenance.is_empty(): return "Complete climbing policy required."
	for field in bounds:
		var value: Variant = p.get(field)
		if not (value is float or value is int) or not is_finite(float(value)) or value < bounds[field][0] or value > bounds[field][1]: return "Invalid climbing policy: "+field
	for field in ["start_chance","continue_chance","grab_chance","recovery_chance"]:
		if p[field] != floor(p[field]): return "Integral base chances required."
	if p.minimum_skill > p.maximum_skill or p.release_intent >= p.intent or p.gap >= p.reach: return "Inconsistent climbing limits."
	return ""
func validate_record(id: String, value: Dictionary) -> String: return reason(value) if id == "player" else "Only player climbing policy supported."
func validate_references(resources: Dictionary) -> Array:
	return [] if resources.get(DOMAIN+":policy",{}).get("records",{}).has("player") else [{"source":DOMAIN,"reason":"Required climbing policy missing."}]
