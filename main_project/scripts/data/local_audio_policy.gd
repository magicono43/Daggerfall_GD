extends RefCounted
## Replaceable AV engineering policy. No hearing, geometry or cue eligibility.
const DOMAIN := "av.local-audio"
const VERSION := "local-audio-v1"
const E = preload("res://scripts/data/enemy_archetypes.gd")
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"reference_domains":[DOMAIN],"operations":["add","replace","patch"],"required_resources":["profiles"],"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path == "profiles" else "Local audio uses profiles."
func bundled_contributions() -> Array:
	return [{"root":"res://content/av","file":"local_audio.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/av/local_audio.json")}]
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary: return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}
func validate_record(_id: String, p: Dictionary) -> String:
	if not E.keys(p,["schema","routing","gain","near_metres","far_metres","exponent","muffling","obstructed_gain","cutoff_hz","response_seconds","max_seconds","priority","provenance"]) or p.schema != VERSION: return "Complete local audio profile required."
	if p.routing not in ["world","listener","interface"] or typeof(p.muffling) != TYPE_BOOL or not p.provenance is Dictionary or p.provenance.is_empty(): return "Explicit routing, muffling and provenance required."
	for bounds in [["gain",0,2],["near_metres",0.1,100],["far_metres",0.2,500],["exponent",0.1,8],["obstructed_gain",0,1],["cutoff_hz",100,20000],["response_seconds",0.02,2],["max_seconds",0.1,120]]:
		if not E.number(p[bounds[0]],bounds[1],bounds[2]): return "Invalid local audio tuning: "+bounds[0]
	if p.far_metres <= p.near_metres or not E.N.integer(p.priority,0,8): return "Ordered falloff and bounded priority required."
	return ""
func validate_references(resources: Dictionary) -> Array:
	var records: Dictionary = resources.get(DOMAIN+":profiles",{}).get("records",{})
	var issues: Array = []
	for id in ["player-step","player-landing","player-swing","world-impact","creature-voice","interface"]:
		if not records.has(id): issues.append({"source":DOMAIN,"target":id,"reason":"Required stock audio profile missing."})
	return issues
