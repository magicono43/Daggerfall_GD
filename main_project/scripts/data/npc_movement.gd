extends RefCounted
const DOMAIN := "npc.movement"
const VERSION := "npc-movement-v1"
const E = preload("res://scripts/data/enemy_archetypes.gd")
# Optional additive policy. Pinned DFU EnemyMotor.TurnToTarget / GameManager
# classic interval, MIT reference. Legacy raw profiles stay byte-for-byte valid
# for native definition matching; effective defaults belong to DATA, not MOVE.
const DEFAULT_TURNING := {"mode":"stepped","interval_ns":62500000,"step_degrees":20.0,"moving_tolerance_degrees":5.625,"idle_tolerance_degrees":22.5}
# DFU EnemySenses prediction tick and EnemyMotor detour retention (MIT).
static func preparation_interval(profile: Dictionary) -> int: return int(profile.get("preparation_ns",62500000))
static func route_interval(profile: Dictionary) -> int: return int(profile.get("route_ns",750000000))

## Explicit search fields retain the full authored grid, even if a mod
## chose the same numbers as stock. Do not change saved profile values.
static func local_flight_search(profile: Dictionary, definitions: RefCounted, id: String) -> bool:
	if not profile.has("flight") or profile.flight.vertical_step != 0.4 or profile.flight.vertical_probes != 6: return false
	if profile.detour_probes != 8 or profile.detour_metres != 2: return false
	var read: Dictionary = definitions.query(DOMAIN,"profiles",id)
	if not read.ok: return false
	for field in ["flight","detour_probes","detour_metres"]:
		if read.record.fields.get(field,{}).get("provider") != "@shipped/"+VERSION: return false
	return true

## Only an exhausted air search gets the slower stock retry. Keep the
## published retry for successful waypoint lifetime, native profile matching
## and authored overrides (including a mod that explicitly selects 250 ms).
static func blocked_flight_interval(profile: Dictionary, definitions: RefCounted, id: String) -> int:
	var interval := int(profile.retry_ns)
	if interval != 250000000 or not profile.has("flight"): return interval
	var read: Dictionary = definitions.query(DOMAIN,"profiles",id)
	if read.ok and read.record.fields.get("retry_ns",{}).get("provider") == "@shipped/"+VERSION:
		return 500000000
	return interval

static func turning_policy(profile: Dictionary) -> Dictionary:
	return DEFAULT_TURNING.merged(profile.get("turning",{}),true)
static func turning_reason(value: Variant) -> String:
	if not value is Dictionary or value.get("mode") not in ["instant","stepped"]: return "Explicit instant/stepped turning mode required."
	for key in value:
		if key not in DEFAULT_TURNING: return "Unknown turning field."
	if value.mode == "stepped" and value.size() != DEFAULT_TURNING.size(): return "Complete stepped turning policy required."
	if value.has("interval_ns") and not E.N.integer(value.interval_ns,1000000,10000000000): return "Bounded turning nanoseconds required."
	if value.has("step_degrees") and not E.number(value.step_degrees,0.01,180): return "Bounded turning step in degrees required."
	for key in ["moving_tolerance_degrees","idle_tolerance_degrees"]:
		if value.has(key) and not E.number(value[key],0,180): return "Bounded turning tolerance in degrees required."
	return ""
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"reference_domains":[DOMAIN],"operations":["add","replace","patch"],"required_resources":["profiles"],"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path == "profiles" else "Movement uses profiles."
func bundled_contributions() -> Array:
	return [{"root":"res://content/npc","file":"movement.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/npc/movement.json")}]
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary:
	var result := previous.merged(fields,true).duplicate(true)
	# A legacy speed-only patch promises a fixed metres/second value.
	if fields.has("speed") and not fields.has("speed_per_point") and result.has("speed_per_point"):
		result.speed_per_point = 0
	if fields.get("turning") is Dictionary:
		var policy := DEFAULT_TURNING.duplicate(true)
		if previous.get("turning") is Dictionary: policy.merge(previous.turning,true)
		policy.merge(fields.turning,true); result.turning = policy
	return {"ok":true,"value":result}
func validate_record(_id: String, v: Dictionary) -> String:
	if v.has("enhanced_slowdown_only"):
		if not v.enhanced_slowdown_only is bool: return "Boolean Enhanced slowdown switch required."
		v = v.duplicate(); v.erase("enhanced_slowdown_only")
	if v.has("speed_per_point"):
		if not E.number(v.speed_per_point,0,1): return "Bounded movement per Speed point required."
		v = v.duplicate(); v.erase("speed_per_point")
	var transforms := v.has("wings")
	if transforms:
		var w: Variant = v.wings
		if v.get("mode") != "ground" or not v.has("flight") or not E.keys(w,["target_ns","transition_ns"]) or not E.N.integer(w.target_ns,1,600000000000) or not E.N.integer(w.transition_ns,1,60000000000):
			return "Wing transformation requires ground, flight and bounded nanosecond clocks."
		v = v.duplicate(); v.erase("wings")
	if v.has("flight"):
		var flight: Variant = v.flight
		if (not transforms and v.get("mode") != "air") or not E.keys(flight,["vertical_step","vertical_probes"]) or not E.number(flight.vertical_step,0.05,1) or not E.N.integer(flight.vertical_probes,1,8) or float(flight.vertical_step)*int(flight.vertical_probes) > 4: return "Bounded air-only vertical detour policy required."
		v = v.duplicate(); v.erase("flight")
	for field in ["preparation_ns","route_ns"]:
		if not v.has(field): continue
		if not E.N.integer(v[field],1000000,10000000000): return "Bounded decision preparation/route nanoseconds required."
		v = v.duplicate(); v.erase(field)
	if v.has("turning"):
		var invalid := turning_reason(v.turning)
		if not invalid.is_empty(): return invalid
		v = v.duplicate(); v.erase("turning")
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
