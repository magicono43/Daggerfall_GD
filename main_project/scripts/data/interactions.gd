extends RefCounted
## Run-locked interaction policies. Distances are metres in the LOC frame.
const DOMAIN := "move.interactions"
const VERSION := "world-interaction-v1"
const E = preload("res://scripts/data/enemy_archetypes.gd")
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"reference_domains":[DOMAIN],"operations":["add","replace","patch"],"required_resources":["profiles"],"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path == "profiles" else "Interaction policies use profiles."
func bundled_contributions() -> Array:
	return [{"root":"res://content/move","file":"interactions.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/move/interactions.json")}]
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary: return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}
func validate_record(id: String, v: Dictionary) -> String:
	if not E.keys(v,["schema","kind","reach","info_reach","modes","mode_labels","description","private_prompt","feedback","arrow_shortcut","access","provenance"]) or v.schema != VERSION or v.kind != "interaction" or not v.provenance is Dictionary or v.provenance.is_empty(): return "Complete interaction policy required."
	for field in ["reach","info_reach"]:
		if not v[field] is Dictionary or not E.keys(v[field],["ordinary","corpse","npc","door"]): return "Explicit category distances required."
		for distance in v[field].values():
			if not E.number(distance,0.05,32): return "Finite reach in 0.05..32 metres required."
	if not v.modes is Dictionary or not E.keys(v.modes,["steal","grab","info","talk"]) or v.modes.info != "describe": return "Four explicit mappings with pure Info required."
	for mode in ["steal","talk"]:
		if v.modes[mode] != "unavailable": return "Unsupported criminal/dialogue mappings cannot become loot."
	if v.modes.grab not in ["inspect","unavailable"] or typeof(v.arrow_shortcut) != TYPE_BOOL or v.access not in ["ordinary-nonprivate-nonquest","participant"]: return "Explicit access and shortcut policy required."
	if id == "npc-visible" and v.modes.grab != "unavailable": return "Visible NPCs support descriptive Info only; NPC inventory access is unavailable."
	if not v.feedback is Dictionary or not E.keys(v.feedback,["unavailable","far","empty","stale","full","partial","taken"]): return "Complete feedback required."
	if not v.description is Dictionary or not E.keys(v.description,["ordinary","corpse","npc","door"]): return "Explicit permitted category descriptions required."
	if not v.mode_labels is Dictionary or not E.keys(v.mode_labels,["steal","grab","info","talk"]): return "Four mode labels required."
	for text in v.description.values()+v.mode_labels.values()+[v.private_prompt]+v.feedback.values():
		if not text is String or text.is_empty() or text.length() > 512: return "Bounded disclosed presentation text required."
	return ""
func validate_references(_resources: Dictionary) -> Array: return []
