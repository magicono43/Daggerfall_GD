extends SceneTree
const Data = preload("res://scripts/data/npc_movement.gd")
const Turn = preload("res://scripts/rule/npc_turning.gd")
const Vectors = preload("res://scripts/save/native_vectors.gd")
var checks := 0
var failures := []
func _init() -> void: call_deferred("run")
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func run() -> void:
	var adapter := Data.new()
	var profile: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/movement.json")).entries[0].value
	var before := profile.duplicate(true)
	var policy: Dictionary = Data.turning_policy(profile)
	check("legacy raw movement profile stays valid","",adapter.validate_record("stock",profile))
	check("legacy profile resolves explicit DFU-inspired default","stepped",policy.mode)
	check("reading effective defaults does not mutate native profile",before,profile)
	var patch: Dictionary = adapter.patch_record(profile,{"turning":{"step_degrees":10.0}}).value
	check("partial turning patch remains valid","",adapter.validate_record("stock",patch))
	check("partial patch changes selected step",10.0,patch.turning.step_degrees)
	check("partial patch preserves interval",62500000,patch.turning.interval_ns)
	patch = adapter.patch_record(patch,{"turning":{"idle_tolerance_degrees":30.0}}).value
	check("later patch preserves externally changed step",10.0,patch.turning.step_degrees)
	var instant := profile.merged({"turning":{"mode":"instant"}},true)
	check("explicit instant opt-out is valid","",adapter.validate_record("stock",instant))
	for bad: Variant in [false,{}, {"mode":"other"}, {"mode":"stepped"},policy.merged({"interval_ns":0},true),policy.merged({"step_degrees":NAN},true),policy.merged({"step_degrees":181.0},true),policy.merged({"idle_tolerance_degrees":-1.0},true),policy.merged({"typo":1},true)]:
		check("malformed policy rejects without script fault "+str(bad),true,not adapter.validate_record("stock",profile.merged({"turning":bad},true)).is_empty())
	var period: int = policy.interval_ns
	var start := Vector3.FORWARD; var desired := Vector3.RIGHT
	check("no early turning before cadence",start,Turn.step(start,desired,0,period-1,policy,false))
	var first := Turn.step(start,desired,period-1,period,policy,false)
	check("first opportunity turns exactly twenty degrees",true,absf(rad_to_deg(start.angle_to(first))-20.0) < 0.0001)
	check("turn goes toward target",true,first.angle_to(desired) < start.angle_to(desired))
	check("fast strafe can expose a non-front directional image",true,preload("res://scripts/av/enemy_visuals.gd").orientation(first,desired) != 0)
	check("no repeated step within same cadence",first,Turn.step(first,desired,period,period+1,policy,false))
	var second := Turn.step(first,desired,period,period*2,policy,false)
	check("next cadence advances another bounded step",true,absf(rad_to_deg(first.angle_to(second))-20.0) < 0.0001)
	check("long admitted packet handles actual crossed opportunities",true,Turn.step(start,desired,0,period*5,policy,false).is_equal_approx(desired))
	var nearby := start.rotated(Vector3.UP,deg_to_rad(12))
	check("idle angle tolerance retains heading",start,Turn.step(start,nearby,0,period,policy,true))
	check("moving tighter tolerance permits small turn without overshoot",true,Turn.step(start,nearby,0,period,policy,false).is_equal_approx(nearby))
	var small := start.rotated(Vector3.UP,deg_to_rad(4))
	check("moving deadband retains heading",start,Turn.step(start,small,0,period,policy,false))
	check("instant opt-out restores former heading behavior",desired,Turn.step(start,desired,0,1,Data.turning_policy(instant),false))
	# The actual native vector/plain codec preserves the existing heading/elapsed
	# facts; turning introduces no new state or phase reset on continuation.
	var saved := {"elapsed":period*2-1,"forward":first}
	var encoded: Dictionary = Vectors.portable(saved,"course",1)
	var bytes: PackedByteArray = preload("res://scripts/save/generation_bundle.gd").json_bytes(encoded)
	var read: Dictionary = preload("res://scripts/save/bounded_json.gd").new().decode(bytes)
	check("native scalar/vector envelope decodes",true,read.ok)
	var restored: Dictionary = Vectors.decode(read.value,{})
	check("native heading preserved exactly",saved.forward,restored.forward)
	check("turn phase continues across native codec",Turn.step(first,desired,saved.elapsed,saved.elapsed+1,policy,false),Turn.step(restored.forward,desired,int(restored.elapsed),int(restored.elapsed)+1,policy,false))
	check("sleeping receives only present interval opportunities",first,Turn.step(first,desired,period*1000+1,period*1000+2,policy,false))
	print(JSON.stringify({"suite":"npc-turning","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
