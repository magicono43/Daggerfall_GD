extends RefCounted
const DOMAIN := "npc.sensing"
const VERSION := "npc-sensing-v1"
const E = preload("res://scripts/data/enemy_archetypes.gd")
static func prediction_interval(profile: Dictionary) -> int: return int(profile.get("prediction_interval_ns",62500000))
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"reference_domains":[DOMAIN],"operations":["add","replace","patch"],"required_resources":["policies"],"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path == "policies" else "Sensing uses policies."
func bundled_contributions() -> Array:
	return [{"root":"res://content/npc","file":"sensing.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/npc/sensing.json")}]
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary: return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}
func validate_record(_id: String, v: Dictionary) -> String:
	if v.has("language"):
		var p: Variant = v.language
		if p is Dictionary and p.has("disclosure"):
			if p.disclosure not in ["all","sight"]: return "Language disclosure must be all or sight."
			p = p.duplicate()
			p.erase("disclosure")
		if not E.keys(p,["enabled","feedback","break_on_hostile","sheathed","drawn","social_skill_divisor","social_personality_divisor","personality_divisor","success","failure","social_failure"]): return "Complete language encounter policy required."
		for field in ["enabled","feedback","break_on_hostile"]:
			if not p[field] is bool: return "Explicit language permission required."
		for field in ["sheathed","drawn"]:
			if not E.N.integer(p[field],-1000000,1000000): return "Bounded language score adjustment required."
		for field in ["social_skill_divisor","social_personality_divisor","personality_divisor"]:
			if not E.N.integer(p[field],1,1000000): return "Positive language divisor required."
		for field in ["success","failure","social_failure"]:
			if not E.N.integer(p[field],0,100): return "Bounded language practice required."
		v = v.duplicate(); v.erase("language")
	if v.has("stealth_requires_clear_path"):
		if typeof(v.stealth_requires_clear_path) != TYPE_BOOL: return "Boolean Stealth obstruction rule required."
		v = v.duplicate(); v.erase("stealth_requires_clear_path")
	if v.has("prediction_interval_ns"):
		if not E.N.integer(v.prediction_interval_ns,1000000,10000000000): return "Bounded prediction sampling nanoseconds required."
		v = v.duplicate(); v.erase("prediction_interval_ns")
	if not E.keys(v,["schema","sight_range","full_cone_degrees","hearing_range","hearing_radius","hearing_grid","noise_acquisition","alternate","reassessment_ns","illusion_ns","chameleon_percent","shadow_percent","stealth_range","classic_scale","slow_threshold","slow_even_minutes","stealth_minutes","practice_amount","pursuit_ns","prediction_ns","prediction_distance","prediction_speed","prediction_pursuer_speed","alert_minutes","score_radius","visible_bonus","untargeted_bonus","retaliation","infighting_policy","ally_exception","current_on_tie","provenance"]): return "Complete explicit sensing policy required."
	for field in ["chameleon_percent","shadow_percent"]:
		if not E.N.integer(v[field],0,100): return "Bounded illusion percentile required."
	if v.schema != VERSION or v.alternate not in ["none","presence","area","exact"] or v.retaliation not in ["local-clue","disabled"] or not v.provenance is Dictionary or v.provenance.is_empty(): return "Unsupported policy/provenance."
	if v.infighting_policy not in ["different-team","all-teams","disabled"] or not E.N.integer(v.stealth_minutes,1,60): return "Declared eligibility/cadence required."
	for field in ["noise_acquisition","slow_even_minutes","ally_exception","current_on_tie"]:
		if typeof(v[field]) != TYPE_BOOL: return "Boolean policy required."
	for field in ["sight_range","hearing_range","stealth_range","score_radius"]:
		if not E.number(v[field],0.001,512): return "Finite bounded metre range required."
	for field in ["visible_bonus","untargeted_bonus","prediction_distance","prediction_speed","prediction_pursuer_speed"]:
		if not E.number(v[field],0,512): return "Finite bounded weight/prediction required."
	for field in ["reassessment_ns","illusion_ns","pursuit_ns","prediction_ns"]:
		if not E.N.integer(v[field],1,60000000000): return "Positive bounded nanosecond interval required."
	if not E.number(v.full_cone_degrees,1,360) or not E.number(v.classic_scale,0.000001,1) or not E.number(v.slow_threshold,0,1) or not E.number(v.hearing_grid,0.01,32) or not E.number(v.hearing_radius,float(v.hearing_grid),64) or not E.N.integer(v.alert_minutes,1,1000000) or not E.N.integer(v.practice_amount,0,100): return "Invalid angle, scale, uncertainty or cadence."
	return ""
func validate_references(_resources: Dictionary) -> Array: return []
