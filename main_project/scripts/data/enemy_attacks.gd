extends RefCounted
const DOMAIN := "combat.enemy-attacks"
const VERSION := "enemy-attacks-v1"
const E = preload("res://scripts/data/enemy_archetypes.gd")
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"reference_domains":[DOMAIN],"operations":["add","replace","patch"],"required_resources":["profiles"],"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path == "profiles" else "Attacks use profiles."
func bundled_contributions() -> Array:
	return [{"root":"res://content/combat","file":"enemy_attacks.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/combat/enemy_attacks.json")}]
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary: return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}
func validate_record(_id: String, v: Dictionary) -> String:
	if not E.keys(v,["schema","interval_min","interval_max","level_factor","level_anchor","interval_divisor","opportunity_ns","speed_floor","gate_divisor","gate_offset","windup_ns","recovery_ns","timing_min","timing_max","reach","metres_per_reference","start_degrees","commit_degrees","prediction_metres","movement","movement_multiplier","provenance"]): return "Complete typed melee policy required."
	if v.schema != VERSION or v.movement not in ["hold","reduced"] or not v.provenance is Dictionary or v.provenance.is_empty(): return "Versioned melee policy required."
	for key in ["interval_min","interval_max","level_factor","level_anchor","gate_offset"]:
		if not E.N.integer(v[key],0,1000000): return "Unsupported integer policy."
	if v.interval_min > v.interval_max: return "Ordered inclusive interval required."
	for key in ["interval_divisor","gate_divisor","speed_floor"]:
		if not E.N.integer(v[key],1,1000000): return "Positive bounded divisor/floor required."
	# Check every operand before conversion: a script error would otherwise return
	# the String default (empty), which the registry interprets as validation success.
	if float(v.interval_max+1000000+v.level_factor*maxi(0,int(v.level_anchor)-1))/float(v.interval_divisor) > 1000000: return "Interval exceeds supported million eligible seconds."
	for key in ["opportunity_ns","windup_ns","recovery_ns"]:
		if not E.N.integer(v[key],1000000,10000000000): return "Positive bounded eligible nanoseconds required."
	for key in ["timing_min","timing_max","metres_per_reference"]:
		if not E.number(v[key],0.001,100): return "Positive bounded timing/scale required."
	if v.timing_min > v.timing_max: return "Ordered timing clamp required."
	if not E.number(v.reach,0.01,16) or not E.number(v.prediction_metres,0,1) or not E.number(v.movement_multiplier,0,1): return "Bounded reach/prediction/movement required."
	for key in ["start_degrees","commit_degrees"]:
		if not E.number(v[key],0.01,180): return "Strict horizontal cone required."
	return ""
func validate_references(_resources: Dictionary) -> Array: return []
