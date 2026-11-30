extends RefCounted
const DOMAIN := "npc.movement"
const VERSION := "npc-movement-v1"
const E = preload("res://scripts/data/enemy_archetypes.gd")
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"reference_domains":[DOMAIN],"operations":["add","replace","patch"],"required_resources":["profiles"],"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path == "profiles" else "Movement uses profiles."
func bundled_contributions() -> Array:
	return [{"root":"res://content/npc","file":"movement.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/npc/movement.json")}]
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary: return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}
func validate_record(_id: String, v: Dictionary) -> String:
	if v.has("knockback"):
		var invalid := preload("res://scripts/rule/knockback.gd").reason(v.knockback)
		if not invalid.is_empty(): return invalid
		v = v.duplicate(); v.erase("knockback")
	if not E.keys(v,["schema","mode","enhanced_positioning","level_retreat","strafe_chance","speed","spacing","crowded","approach_multiplier","decision_ns","retry_ns","detour_metres","detour_probes","strafe_multiplier","backstep_multiplier","attack_multiplier","automatic_clearance","clearance_height","open_doors","bash_doors","door_reach","hazard_policy","surface","provenance"]): return "Complete movement profile required."
	if v.schema != VERSION or v.mode not in ["ground","aquatic","air"] or v.hazard_policy not in ["contact","avoid"] or not v.provenance is Dictionary or v.provenance.is_empty(): return "Unsupported traversal/hazard policy."
	for field in ["enhanced_positioning","level_retreat","automatic_clearance","open_doors","bash_doors"]:
		if typeof(v[field]) != TYPE_BOOL: return "Explicit capability required."
	if not E.keys(v.strafe_chance,["numerator","denominator"]) or not E.N.integer(v.strafe_chance.denominator,1,1000000) or not E.N.integer(v.strafe_chance.numerator,0,v.strafe_chance.denominator): return "Bounded rational strafe chance required."
	for field in ["speed","spacing","crowded","detour_metres","clearance_height","door_reach"]:
		if not E.number(v[field],0.05,8): return "Bounded metres/metres per second required."
	if v.crowded >= v.spacing: return "Ordered spacing bands required."
	if not E.number(v.approach_multiplier,1,8): return "Bounded approach spacing multiplier required."
	for field in ["strafe_multiplier","backstep_multiplier","attack_multiplier"]:
		if not E.number(v[field],0,1): return "Bounded movement fraction required."
	for field in ["decision_ns","retry_ns"]:
		if not E.N.integer(v[field],1000000,10000000000): return "Bounded eligible nanoseconds required."
	# Interval sampling uses RULE's unsigned-32 bounded primitive, including +1.
	if v.decision_ns > 4000000000: return "Tactical decision window exceeds the supported random bound."
	if not E.N.integer(v.detour_probes,0,16): return "Bounded detour count required."
	return preload("res://scripts/data/ground_policy.gd").surface_reason(v.surface)
func validate_references(_resources: Dictionary) -> Array: return []
