extends SceneTree
## Small equivalence and rejection probes, independent of PH loading.
const Library = preload("res://scripts/mod/package_library.gd")
const Policy = preload("res://scripts/data/ground_policy.gd")
const Formula = preload("res://scripts/rule/ground_formulas.gd")
const Gait = preload("res://scripts/move/ground_gait.gd")
var checks := 0
var failures := []

class InitialState extends RefCounted:
	func activity_projection(_scope: String, _actor: String) -> Dictionary:
		return {"game":0,"simulation":0,"content":1,"revision":1}

static func segment() -> Dictionary:
	var fixture: RefCounted = load("res://tests/ordinary_activity_cases.gd").new()
	fixture.actors = InitialState.new()
	fixture.scope = "session-1"
	fixture.owners = {"motion":{"id":"ground-motion"},"interval":{"id":"native-local-motion"},"traits":{"id":"movement-traits"}}
	return fixture.request("player","segment",199992,16666,true)

class Intent extends RefCounted:
	func movement() -> Vector2: return Vector2.UP
	func continuous_held(_action: String) -> bool: return false

func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if actual != expected: failures.append([label,str(expected),str(actual)])

static func original_id(value: Variant) -> bool:
	if not value is String or value.is_empty() or value.length() > 128: return false
	var regex := RegEx.new()
	regex.compile("^[a-z0-9][a-z0-9._-]*$")
	return regex.search(value) != null

func ids() -> void:
	var samples := [null,1,0.5,true,{},[],&"valid","","a","9","a".repeat(128),"a".repeat(129),
		".a","_a","-a","a.-_","0.1-2_3","A","aB"," a","a ","a b","\ta","a\t",
		"a\n","a".repeat(127)+"\n","a".repeat(128)+"\n","a\nb","a\r\n","a\n\n","a\u0001","a\u007f","é","aé","a界"]
	for i in range(1,128):
		samples.append(String.chr(i)+"a")
		samples.append("a"+String.chr(i))
	for pass_index in 2:
		for i in samples.size():
			check("ID %d/%d" % [pass_index,i],original_id(samples[i]),Library.valid_id(samples[i]))
	check("original final LF exception",true,original_id("a\n"))
	var manifest := preload("res://tests/mod_cases.gd").new().manifest("valid.id")
	manifest.dependencies = [{"id":"provider-1"}]
	manifest.capabilities = ["data.ground-motor-v1"]
	check("complete manifest","",Library.validate_manifest(manifest))
	for key in ["id","capabilities","dependencies"]:
		var bad := manifest.duplicate(true)
		match key:
			"id": bad.id = &"valid.id"
			"capabilities": bad.capabilities[0] = "BAD"
			"dependencies": bad.dependencies[0].id = ".bad"
		check("invalid manifest "+key,false,Library.validate_manifest(bad).is_empty())

static func stock() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://content/move/ground.json")).entries[0].value

func ground() -> void:
	for bounds: Dictionary in [Policy.MOVEMENT_BOUNDS,Policy.SURFACE_BOUNDS]:
		check("schema read-only",true,bounds.is_read_only())
		for field in bounds:
			check("limits read-only "+field,true,bounds[field].is_read_only())
	var full := stock()
	check("stock","",Policy.reason(full))
	check("connector catalog excluded",false,Policy.gait_reason(full).is_empty())
	var patched: Dictionary = Policy.new().patch_record(full,{"divisor":40,"run_base":1.5,"maximum":80}).value
	check("patched full","",Policy.reason(patched))
	for profile: Dictionary in [full,patched]:
		profile.erase("connectors")
		check("projection is not a complete policy",false,Policy.reason(profile).is_empty())
		check("projection","",Policy.gait_reason(profile))
		gaits(profile)
	var npc := preload("res://scripts/data/npc_movement.gd").new()
	var movement: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/movement.json")).entries[0].value
	check("NPC stock surface","",npc.validate_record("stock",movement))
	movement.surface.motion_margin = movement.surface.contact_gap
	check("NPC incompatible margin","Incompatible surface/eye bounds.",npc.validate_record("stock",movement))
	for bad in [false,"39.5",NAN,INF,-INF,0.00099,1000001]:
		var broken := full.duplicate(true)
		broken.divisor = bad
		broken.walk_add = -1
		reject(broken,"Unsupported finite ground profile field: divisor")
	for bad in [true,"0.5",NAN,INF,-INF,0.00099,0.50001]:
		var broken := full.duplicate(true)
		broken.divisor = -1
		broken.surface.step_up = bad
		broken.surface.step_down = -1
		reject(broken,"Invalid surface tuning: step_up")
	for limit in [0.001,1000000]:
		var edge := full.duplicate(true)
		edge.divisor = limit
		edge.surface.step_up = 0.001 if limit < 1 else 0.5
		check("inclusive bounds","",Policy.gait_reason(edge))
	for changes in [{"standing_eye":0.7},{"crouched_eye":0.9},{"support_degrees":44},{"motion_margin":0.02}]:
		var broken := full.duplicate(true)
		broken.surface.merge(changes,true)
		reject(broken,"Incompatible surface/eye bounds.")
	reject(full.merged({"extra":0}),"Complete gait profile and provenance required.")
	reject(full.merged({"surface":{}},true),"Complete surface tuning required.")
	reject(full.merged({"crouch_add":2.0},true),"Nonpositive crouched Sneak baseline.")
	reject(full.merged({"walk_add":100,"drag":1,"drag_threshold":0},true),"Profile must produce positive Walk/Sneak throughout the supported stat domain.")

func reject(profile: Dictionary, reason: String) -> void:
	check("DATA "+reason,reason,Policy.gait_reason(profile))
	check("RULE "+reason,false,Formula.valid_input({"profile":profile,"gait":"walk","speed":50,"running":10}))
	var gait := Gait.new()
	gait.formula = func(_v: Dictionary):
		failures.append("malformed profile reached callback")
		return {"ok":true,"value":1.0}
	check("MOVE "+reason,false,gait.resolve(Intent.new(),{"speed":50,"running":10},profile).ok)

func gaits(profile: Dictionary) -> void:
	var original := profile.duplicate(true)
	var gait := Gait.new()
	var calls := []
	var capabilities := {"speed":50,"running":10}
	gait.formula = func(v: Dictionary):
		check("RULE input",true,Formula.valid_input(v))
		check("fresh callback profile",original,v.profile)
		calls.append([v.gait,v.posture])
		var speed := Formula.new().calculate(v)
		v.profile.surface.clear()
		v.profile.divisor = 0
		return {"ok":true,"value":speed}
	for posture in ["standing","crouched"]:
		for name in ["walk","run","sneak"]:
			calls.clear()
			var result := gait.resolve(Intent.new(),capabilities,profile,name,posture)
			check("MOVE accepted",true,result.ok)
			var expected := [[name,posture]]
			if name != "walk" or posture != "standing": expected.append(["walk","standing"])
			check("selected and reference calls",expected,calls)
			check("profile detached",original,profile)
			var base := 200.0 if posture == "standing" else 100.0
			if name == "run": base *= profile.run_base+10.0/200.0
			elif name == "sneak": base = (175.0 if posture == "standing" else base)/2.0-1.0
			elif posture == "standing": base = 175.0
			check("resolved "+name+" "+posture,true,is_equal_approx(result.get("target_metres_per_second",-1.0),base/profile.divisor))
			check("standing reference",true,is_equal_approx(result.get("reference_metres_per_second",-1.0),175.0/profile.divisor))
	capabilities.speed = 60
	check("live speed",true,is_equal_approx(gait.resolve(Intent.new(),capabilities,profile).target_metres_per_second,190.0/profile.divisor))
	for failure in ["run","walk"]:
		calls.clear()
		gait.formula = func(v: Dictionary):
			calls.append(v.gait)
			return {"ok":false} if v.gait == failure else {"ok":true,"value":1.0}
		check("failure stops "+failure,false,gait.resolve(Intent.new(),capabilities,profile,"run").ok)
		check("no fallback",["run"] if failure == "run" else ["run","walk"],calls)

class RetainingValidator extends RefCounted:
	var retained: Dictionary
	var allow := true
	func activity_request_valid(value: Dictionary) -> bool:
		retained = value
		return allow

func activity(actors: RefCounted) -> void:
	var sample := segment()
	check("segment",true,actors.activity_request_valid(sample))
	var coordinator = preload("res://scripts/move/ground_coordinator.gd")
	var replacement := RetainingValidator.new()
	var expected_proposal := sample.duplicate(true)
	check("stock ground proposal",true,coordinator._valid_ground_proposal(actors,sample))
	check("replacement admission",true,coordinator._valid_ground_proposal(replacement,sample))
	replacement.retained.clock.end_sim += 1
	replacement.retained.context.motion.clear()
	check("retained argument cannot change MOVE proof",expected_proposal,sample)
	replacement.allow = false
	check("replacement rejection",false,coordinator._valid_ground_proposal(replacement,sample))
	var math = preload("res://scripts/char/activity_math.gd")
	var policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/actors/activity.json")).entries[0].value
	var motion: Dictionary = sample.context.motion.duplicate()
	for order in [policy.priority,["swimming","running","climbing","ordinary"]]:
		policy.priority = order
		for mask in 16:
			motion.running = (mask & 1) != 0
			motion.voluntary_motion = (mask & 2) != 0
			motion.climbing = (mask & 4) != 0
			motion.swimming = (mask & 8) != 0
			var expected := "ordinary"
			if order[0] == "climbing" and motion.climbing: expected = "climbing"
			elif order[0] == "swimming" and motion.swimming: expected = "swimming"
			elif motion.running and motion.voluntary_motion: expected = "running"
			elif motion.climbing: expected = "climbing"
			elif motion.swimming: expected = "swimming"
			check("selection "+str([order,mask]),expected,math.select_activity(order,motion))
			check("validated arithmetic "+str([order,mask]),expected,math.segment(policy,motion,0,0,0,0,false).get("selected"))
	check_fields(actors,sample,sample,"")
	var extended := sample.duplicate(true)
	extended.context.breath = {"holding":false,"breathable":true,"water_breathing":true}
	check("extended breath",true,actors.activity_request_valid(extended))
	check_fields(actors,extended,extended.context.breath,"context.breath.")
	for path in ["session","actor","operation","caller","source.source","source.cause","source.component","context.event","providers.traits.id"]:
		malformed(actors,sample,path,"Bad")
	var exhaust := sample.duplicate(true)
	exhaust.kind = "exhaustion"
	exhaust.context = {"action":"advance","transition":"1"}
	exhaust.clock = {}
	check("exhaustion",true,actors.activity_request_valid(exhaust))
	check_fields(actors,exhaust,exhaust.context,"context.")

# StringName can compare equal to String. Exercise the actual keys and leaves
# at every level, including optional breath and the distinct exhaustion branch.
func check_fields(actors: RefCounted, sample: Dictionary, fields: Dictionary, prefix: String) -> void:
	for field: String in fields:
		var path := prefix+field
		var changed := sample.duplicate(true)
		var target := changed
		for part in prefix.split(".",false): target = target[part]
		var value: Variant = target[field]
		target.erase(field)
		target[StringName(field)] = value
		check("non-String key "+path,false,actors.activity_request_valid(changed))
		if value is Dictionary:
			check_fields(actors,sample,value,path+".")
		else:
			if value is String: malformed(actors,sample,path,StringName(value))
			for bad in [INF,NAN,1.0,null,{},[],Vector2.ZERO]:
				malformed(actors,sample,path,bad)

func malformed(actors: RefCounted, sample: Dictionary, path: String, value: Variant) -> void:
	var r := sample.duplicate(true)
	var parts := path.split(".")
	var target := r
	for i in parts.size()-1: target = target[parts[i]]
	target[parts[-1]] = value
	check("changed "+path+" "+type_string(typeof(value)),false,actors.activity_request_valid(r))
	check("prior segment remains valid",true,actors.activity_request_valid(sample))

func ground_gates(core: RefCounted) -> void:
	core._state.session = "local"
	var actors: RefCounted = core.actors
	var record := {"session":"local","content":1,"revision":1,"progression":{"activity_baseline":{"instant":2}},
		"current":{"health":10,"fatigue":10},"vitals":{"pending_count":0},"activity":{"resolved_count":0}}
	var skill := {"live":42}
	var derived := {"attributes":{"speed":skill},"skills":{"running":skill,"jumping":skill,"swimming":skill},"limits":{},"units":{}}
	actors._actors.hero = {"record":record,"derived":derived}
	for case in [[10,10,0,0],[0,10,0,0],[10,0,0,0],[10,10,1,0],[10,10,1,1]]:
		record.current.health = case[0]; record.current.fatigue = case[1]
		record.vitals.pending_count = case[2]; record.activity.resolved_count = case[3]
		record.revision += 1; skill.live += 1
		var full: Dictionary = actors.vital_projection("local","hero")
		var narrow: Dictionary = actors.ground_capabilities("local","hero")
		check("live gates "+str(case),[full.content,full.revision,skill.live,not full.zero_health and not full.zero_fatigue and full.pending_outcomes == 0],
			[narrow.content,narrow.revision,narrow.speed,narrow.voluntary_allowed])
	record.lethal = {"active":{"pending":true}}
	check("lethal blocks travel",false,actors.ground_capabilities("local","hero").voluntary_allowed)
	check("obsolete scope rejects",false,actors.ground_capabilities("old","hero").ok)
	actors._actors.clear()

func _init() -> void:
	ids()
	ground()
	var core: RefCounted = load("res://scripts/session/session_lifecycle.gd").new()
	activity(core.actors)
	ground_gates(core)
	core.dispose()
	print(JSON.stringify({"suite":"validation-policy","display":DisplayServer.get_name(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
