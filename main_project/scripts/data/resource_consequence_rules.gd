extends RefCounted
## CHAR's exhaustion adapter policy. A policy cannot claim an absent NPC owner.
const D = preload("res://scripts/magic/definitions.gd")
const DOMAIN := "actor.resource-consequences"
const VERSION := "resource-consequences-v1"
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"operations":["add","replace","patch"],"required_resources":["profiles"],"reference_domains":[DOMAIN],"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path == "profiles" else "Resource consequence profiles required."
func bundled_contributions() -> Array:
	return [{"root":"res://content/actors","file":"resource_consequences.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/actors/resource_consequences.json")}]
func patch_record(old: Dictionary, fields: Dictionary) -> Dictionary: return {"ok":true,"value":old.merged(fields,true).duplicate(true)}
func validate_record(id: String, p: Dictionary) -> String:
	if id != "default" or not D.keys(p,["schema","npc_depletion","threat","environment","provenance"]) or p.schema != VERSION or p.npc_depletion != "unsupported" or p.environment not in ["light","darkness"] or not p.provenance is Dictionary or p.provenance.is_empty(): return "Complete supported exhaustion policy required; NPC depletion requires a separately qualified behavior adapter."
	if not D.keys(p.threat,["near_metres","aware_metres","pursuit"]): return "Explicit exhaustion-purpose threat criteria required."
	for key in ["near_metres","aware_metres"]:
		if not preload("res://scripts/data/casting_rules.gd").number(p.threat[key],0,10000): return "Bounded threat distances required."
	return "" if p.threat.pursuit is bool else "Explicit pursuit criterion required."
func validate_references(resources: Dictionary) -> Array:
	return [] if resources.get(DOMAIN+":profiles",{}).get("records",{}).has("default") else [{"source":DOMAIN,"reason":"Required exhaustion policy absent."}]
