extends RefCounted
const DOMAIN := "move.traversal"
const VERSION := "traversal-motion-v1"
const D = preload("res://scripts/magic/definitions.gd")
func declaration() -> Dictionary: return {"id":VERSION,"domain":DOMAIN,"reference_domains":[DOMAIN],"operations":["add","replace","patch"],"required_resources":["policy"],"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path == "policy" else "Traversal policy required."
func bundled_contributions() -> Array: return [{"root":"res://content/move","file":"traversal.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/move/traversal.json")}]
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary: return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}
static func reason(p: Variant) -> String:
	var ranges := {"swim_height":[0.7,2.0],"swim_eye":[0.4,1.9],"entry_depth":[0.1,1.5],"exit_depth":[0.05,1.4],"receiving_depth":[0.5,3.0],"submerge_margin":[0.001,0.05],"skill_divisor":[1.0,1000000.0],"skill_add":[0.001,10.0],"maximum_speed":[0.01,100.0]}
	if not p is Dictionary or p.size() != ranges.size()+2 or p.get("schema") != VERSION or not p.get("provenance") is Dictionary or p.provenance.is_empty(): return "Complete source-aware traversal motion policy required."
	for k in ranges:
		if not (p.get(k) is float or p.get(k) is int) or not is_finite(float(p[k])) or p[k] < ranges[k][0] or p[k] > ranges[k][1]: return "Invalid traversal motion parameter: "+k
	if p.swim_eye >= p.swim_height or p.exit_depth >= p.entry_depth: return "Swim eye must fit the shape and exit depth must be below entry depth."
	return ""
func validate_record(id: String, p: Dictionary) -> String: return reason(p) if id == "player" else "Only the player motor is qualified."
func validate_references(resources: Dictionary) -> Array: return [] if resources.get(DOMAIN+":policy",{}).get("records",{}).has("player") else [{"source":DOMAIN,"reason":"Traversal motion policy missing."}]
