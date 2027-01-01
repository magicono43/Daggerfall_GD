extends "res://tests/magic_timed_cases.gd"
## Focused production casts and single-authority physical movement. Input is
## simulated through the stock action boundary; real devices are not qualified.
class FlightEntry extends HealthEntry:
	var pusher := preload("res://tests/controlled_mechanism.gd").new("flight-push","MOVE",["motion"])
	func _install_laboratory() -> void:
		super._install_laboratory()
		_inventory_services.append(pusher.binding())

func result() -> Dictionary:
	var r := super.result(); r.fixture = "magic-traversal-v1"; return r
func install_timed() -> void:
	super.install_timed()
	var root: String = host.controller.mods.root.path_join("Mods/Traversal")
	var package := manifest("traversal.fixture")
	package.dependencies = [{"id":"timed.fixture","version":"1.0.0"}]
	package.content = ["scenario.json","spells.json","models.json","costs.json"]
	package.capabilities = ["data.m2-scenario-v1","data.magic-definitions-v1","data.magic-timed-v1","data.magic-casting-v1"]
	var grants: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry.json")).entries[0].value.magic.grants
	for id: String in ["starter-slow-fall","starter-levitation","starter-water-walking","starter-water-breathing","starter-recall"]:
		if not grants.any(func(r: Dictionary): return r.spell == id): grants.append({"spell":id,"source":"traversal-fixture","protected":false})
	var template: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/movement_models.json")).entries.filter(func(r: Dictionary): return r.id=="levitation")[0].value
	var definition: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/movement_spells.json")).entries.filter(func(r: Dictionary): return r.id == "levitation")[0].value
	template.value.stacking = "independent"; template.value.traversal.speed = 2.0; definition.classic = []
	definition.variants = ["review-flight.default"]; definition.label = "Custom Flight"
	write(root.path_join("models.json"),JSON.stringify({"domain":"magic.timed","path":"profiles","operation":"add","entries":[{"id":"review-flight","value":template}]}))
	write(root.path_join("spells.json"),JSON.stringify({"domain":"magic.definitions","path":"catalog","operation":"add","entries":[{"id":"review-flight","value":definition},authored("review-flight-spell","self","magic",[{"effect":"review-flight","variant":"review-flight.default","settings":{"duration":{"base":3,"plus":0,"per_level":1}}}])]}))
	write(root.path_join("costs.json"),JSON.stringify({"domain":"magic.casting","path":"profiles","operation":"add","entries":[{"id":"review-flight","value":{"schema":"magic-casting-v1","kind":"effect","value":{"school":"thaumaturgy","components":{"duration":{"offset":0,"a":0,"b":1}},"fixed":0},"provenance":{"fixture":"Custom affordable flight"}}}]}))
	grants.append({"spell":"review-flight-spell","source":"traversal-fixture","protected":false})
	package.content.append("recall.json"); package.capabilities.append("data.magic-counter-v1")
	var return_model: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/recall_models.json")).entries[0].value
	return_model.value.recall.consume = false
	write(root.path_join("recall.json"),JSON.stringify({"domain":"magic.counter","path":"profiles","operation":"add","entries":[{"id":"review-return","value":return_model}]}))
	var return_def: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/movement_spells.json")).entries.filter(func(r: Dictionary): return r.id == "recall")[0].value
	return_def.classic = []
	return_def.variants = ["review-return.default"]
	var spell_data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("spells.json")))
	spell_data.entries.append({"id":"review-return","value":return_def})
	spell_data.entries.append(authored("review-return-spell","self","magic",[{"effect":"review-return","variant":"review-return.default","settings":{}}]))
	write(root.path_join("spells.json"),JSON.stringify(spell_data))
	var cost_data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("costs.json")))
	cost_data.entries.append({"id":"review-return","value":{"schema":"magic-casting-v1","kind":"effect","value":{"school":"mysticism","components":{},"fixed":5},"provenance":{"fixture":"Custom reusable Recall policy"}}})
	write(root.path_join("costs.json"),JSON.stringify(cost_data))
	grants.append({"spell":"review-return-spell","source":"traversal-fixture","protected":false})
	write(root.path_join("scenario.json"),JSON.stringify({"domain":"session.scenarios","path":"catalog","operation":"patch","entries":[{"id":"privateers-hold-geometry","value":{"magic":{"grants":grants}}}]}))
	# Real loose precedence changes custom speed; unsupported values are rejected
	# by the same candidate publication, before the owner consumes any profile.
	template.value.traversal.speed = -1.0 if stage == "invalid" else 3.0
	if stage != "installed": write(host.controller.mods.root.path_join("Overrides/traversal-speed.json"),JSON.stringify({"domain":"magic.timed","path":"profiles","operation":"patch","entries":[{"id":"review-flight","value":{"value":template.value}}]}))
	write(root.path_join("mod.json"),JSON.stringify(package)); host.controller.mods.rescan()
	if not host.controller.mods.pending().entries.any(func(r: Dictionary): return r.id == "traversal.fixture" and r.enabled): host.controller.mods.edit("traversal.fixture","toggle")
func step_motion(count := 1) -> Dictionary:
	return step_motion_interval(1.0/60.0,count)

func step_motion_interval(delta: float, count := 1) -> Dictionary:
	var last_step := {}
	core.gates.release(hold,"casting-test"); hold = 0
	shell.deliver_input()
	for i in count:
		if not shell.advance_calendar(delta): last_step = {"ok":false,"reason":"Calendar failed"}; break
		last_step = shell.ground.physics_step(delta)
		if not last_step.ok: break
	var settled: Dictionary = shell.ground.retry_activity()
	if not settled.ok: last_step = settled
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
	if not last_step.get("ok",false): observations.motion_failure = last_step
	return last_step
func clear_traversal(action := "") -> void:
	var rows: Dictionary = core.timed_effects._states.get(core.player_actor,{})
	var ids: Array = rows.keys().filter(func(id: String): return action.is_empty() or rows[id].model.action == action)
	if not ids.is_empty(): selected_remove(ids,"traversal-remove-"+str(core.timed_effects._revision))
func run(h: Control, input: Dictionary) -> Dictionary:
	configure(h); host.set_physics_process(false); install_timed()
	host.controller.select_folder(input.classic_source)
	check("whole traversal candidate validation",stage != "invalid",host.controller.prepared_content.ok)
	if stage == "invalid":
		invalid_flight()
		return result()
	if not host.controller.prepared_content.ok:
		observations.publication = host.controller.prepared_content
		return result()
	host.controller.continue_to_menu("save" if stage in ["native","flight-writer","flight-reader"] else "run"); host.render(); shell.synchronize_startup()
	core.provider = FlightEntry.new(shell) if stage=="basic" and input.fixture=="magic-traversal-v1" else HealthEntry.new(shell)
	core.provider.laboratory = lab
	lab.core = weakref(core)
	core.health_effects.applied.connect(observe); core.health_effects.resolved.connect(resolved)
	core.casting.started.connect(started); core.state_changed.connect(entry_state); core.state_changed.connect(hold_native)
	if stage in ["phase-reader","flight-reader"]:
		if stage=="flight-reader": await flight_reader()
		else: await call("water_reader")
		if hold: core.gates.release(hold,"casting-test"); hold = 0
		if core.snapshot().ready: await return_title()
		return result()
	start_scenario(); await wait_entry(); await frames(3)
	check("ordinary production PH enters",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.entry = {"state":core.snapshot(),"message":shell.message}; return result()
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
	if DisplayServer.get_name() != "headless": shell.focus_changed(true)
	observations.start_pose = shell.placement.snapshot()
	await movement_checks()
	core.gates.release(hold,"casting-test"); hold = 0
	await return_title()
	return result()
func invalid_flight() -> void:
	var controller: RefCounted = host.controller
	var rejected: Dictionary = controller.prepared_content.duplicate(true)
	observations.publication = rejected
	var issues: Array = rejected.get("issues",[])
	check("speed rejection names loose winner",true,issues.size()==1 and issues[0].get("record")=="review-flight" \
		and issues[0].get("provider",{}).get("file")=="traversal-speed.json" and issues[0].provider.provider=="@loose" \
		and issues[0].reason.contains("finite positive physical speed"))
	var data: RefCounted = controller.providers.definitions
	check("no partial publication",true,not rejected.ok and controller.providers.magic_data._index.is_empty() \
		and data.query("magic.timed","profiles","review-flight").kind=="before_readiness")
	var profile: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/movement_models.json")).entries.filter(func(r): return r.id=="levitation")[0].value.value
	for speed in [0,-1,INF,NAN,100.001,"4",null,0.25,100]:
		profile.traversal.speed = speed
		check("speed domain "+str(speed),speed in [0.25,100],preload("res://scripts/magic/traversal_profiles.gd").validate(profile).is_empty())
	# Loose bytes stay fixed until restart. Only explicit omission can
	# expose the installed profile again within this launch.
	if not result().ok: return
	check("omit only the invalid override",true,data.omit(issues[0].token,rejected.ticket,controller.mods).ok)
	check("spent omission ticket rejected","stale",data.omit(issues[0].token,rejected.ticket,controller.mods).get("kind"))
	var retry: Dictionary = controller.check_content()
	if not controller.prepared_content.ok:
		observations.recovery = retry
	check("valid recovery rebuilds whole candidate",true,controller.prepared_content.ok)
	if not controller.prepared_content.ok: return
	controller.continue_to_menu("run")
	var read: Dictionary = data.query("magic.timed","profiles","review-flight")
	check("recovered installed speed committed",true,read.ok and read.record.value.value.traversal.speed==2 and data.preparation_gate().get("kind")=="locked")
	var ticket: int = data.content_ticket()
	check("live publication refuses rebuild","locked",data.prepare(controller.mods,false).get("kind"))
	check("winner survives rejected rebuild",true,ticket==data.content_ticket() and data.query("magic.timed","profiles","review-flight")==read)

func flight_keys(codes: Array, count: int, expected: Vector3, label: String) -> void:
	var p: Node = core.placement
	var start: Vector3 = p._actor.position
	var height: float = p._shape.shape.height
	for code in codes: key(code,true)
	var result_ := step_motion(count)
	for code in codes: key(code,false)
	var distance: Vector3 = p._actor.position-start
	observations.flight[label] = [distance,result_.get("velocity"),result_.get("collisions"),p._shape.shape.height]
	# Allow 1 mm for float32 accumulation at PH coordinates over <= 48 fragments.
	check(label,true,result_.ok and result_.get("collisions")==0 and distance.distance_to(expected*count/60.0)<0.001 and height==p._shape.shape.height)
	check(label+" release",true,step_motion().ok and p.air.velocity.is_zero_approx())

func controls() -> void:
	observations.flight = {}
	var activity: Dictionary = core.actors.activity_projection(core.gates.session,core.player_actor)
	var scope: String = core.snapshot().session
	var p: Node = core.placement
	for angles in [Vector2(0,30),Vector2(90,-30),Vector2(-45,0)]:
		shell.view.place_facing(scope,{"version":1,"yaw":angles.x,"pitch":angles.y})
		var camera: Basis = shell.view.camera.global_basis
		var tag := str(angles)
		var at: Vector3 = p._actor.position
		check("sustained neutral "+tag,true,step_motion(30).ok and p._actor.position.distance_to(at)<0.0001)
		flight_keys([KEY_W],6,-camera.z*4,"forward "+tag)
		flight_keys([KEY_S],6,camera.z*4,"backward "+tag)
		flight_keys([KEY_D],4,camera.x*4,"strafe "+tag)
		flight_keys([KEY_A],4,-camera.x*4,"left "+tag)
	shell.view.place_facing(scope,{"version":1,"yaw":0,"pitch":30})
	step_motion()
	var forward: Vector3 = -shell.view.camera.global_basis.z
	flight_keys([KEY_W,KEY_SPACE,KEY_SHIFT],6,(forward+Vector3.UP).normalized()*4,"run combined cap")
	flight_keys([KEY_S,KEY_CTRL,KEY_ALT],6,(-forward+Vector3.DOWN).normalized()*4,"sneak combined cap")
	flight_keys([KEY_W,KEY_SPACE,KEY_PAGEDOWN],4,forward*4,"opposed vertical retains pitch")
	flight_keys([KEY_S],4,-forward*4,"return")
	flight_keys([KEY_PAGEUP],4,Vector3.UP*4,"Float Up")
	flight_keys([KEY_PAGEDOWN],4,Vector3.DOWN*4,"Float Down")
	flight_keys([KEY_SPACE,KEY_PAGEUP],4,Vector3.UP*4,"aliases")
	flight_keys([KEY_CTRL],4,Vector3.DOWN*4,"Toggle descent")
	flight_keys([KEY_CTRL,KEY_SPACE],4,Vector3.ZERO,"opposed")
	var config := preload("res://scripts/input/binding_configuration.gd").defaults()
	config.response.crouch_mode = "hold"
	check("hold configured",true,shell.ground.gait.configure(config))
	flight_keys([KEY_CTRL],4,Vector3.DOWN*4,"Hold descent")
	flight_keys([KEY_SPACE],4,Vector3.UP*4,"Hold ascent")
	config.response.crouch_mode = "toggle"
	shell.ground.gait.configure(config)
	shell.view.place_facing(scope,{"version":1,"yaw":0,"pitch":0})
	var after: Dictionary = core.actors.activity_projection(scope,core.player_actor)
	check("ordinary clock and fatigue only",true,after.game>activity.game and after.current.fatigue<=activity.current.fatigue and after.fatigue_remainder!=activity.fatigue_remainder)
	for skill in ["running","jumping","climbing"]:
		check("no flight practice "+skill,activity.practice.get(skill),after.practice.get(skill))

func key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	if code in [KEY_CTRL,KEY_SHIFT,KEY_ALT]: event.location = KEY_LOCATION_LEFT
	host.get_viewport().push_input(event)

func movement_checks() -> void:
	var actor: String = core.player_actor
	check("dry actual breathing projection",false,core.placement.traversal_water_context().submerged)
	await cast_checked("starter-levitation")
	var caps := preload("res://scripts/magic/traversal.gd").capabilities(core.timed_effects,actor)
	check("actual cast authorizes flight",true,caps.levitation)
	check("baseline flight speed is explicit",4.0,caps.levitation_speed)
	var before: Vector3 = core.placement._actor.position
	check("actual hover step succeeds",true,step_motion().ok)
	check("real MOVE mode is levitation","levitation",core.placement.snapshot().physical.mode)
	check("neutral hover cancels prior fall momentum",Vector3.ZERO,core.placement.air.velocity)
	check("hover does not drift",true,before.distance_to(core.placement._actor.position) < 0.0001)
	key(KEY_SPACE,true)
	check("fresh contextual ascent",true,step_motion(12).ok)
	key(KEY_SPACE,false)
	check("ascent moves the actual capsule",true,core.placement._actor.position.y > before.y+0.5)
	check("contextual ascent has no ordinary jump",0,shell.ground._jump_sequence)
	check("released ascent stops immediately",true,step_motion().ok and core.placement.air.velocity.length() < 0.0001)
	if DisplayServer.get_name() != "headless": await frames(2); await shot("traversal-hover")
	if stage == "flight-writer":
		await flight_writer()
		return
	if stage == "native":
		await traversal_native_checks()
		return # Native restore correctly replaces the controlled test-vital provider.
	if stage == "basic":
		controls()
	await cast_checked("review-flight-spell")
	var speed := 2.0 if stage=="installed" else 3.0
	check("published custom speed reaches actual sources",speed,core.timed_effects.model("review-flight").value.traversal.speed)
	if stage in ["basic","installed"]:
		if not observations.has("flight"): observations.flight = {}
		flight_keys([KEY_SPACE],3,Vector3.UP*4,"overlap at stock speed")
	check("multiple sources choose maximum",4.0,preload("res://scripts/magic/traversal.gd").capabilities(core.timed_effects,actor).levitation_speed)
	var baseline_ids: Array = core.timed_effects._states[actor].keys().filter(func(id: String): return core.timed_effects._states[actor][id].effect == "levitation")
	selected_remove(baseline_ids,"traversal-drop-fast-source")
	check("surviving custom source remains active",speed,preload("res://scripts/magic/traversal.gd").capabilities(core.timed_effects,actor).levitation_speed)
	check("removing one flight source retains real hover",true,step_motion().ok and core.placement.snapshot().physical.mode == "levitation")
	if stage in ["basic","installed"]:
		var controls_owner: RefCounted = host.controller.controls
		controls_owner.begin()
		check("reassign Float Down",true,controls_owner.propose("float_down","keyboard",0,{"kind":"key","code":KEY_E}).ok)
		check("publish binding",true,controls_owner.apply().applied)
		step_motion()
		flight_keys([KEY_PAGEDOWN],3,Vector3.ZERO,"former key")
		flight_keys([KEY_E],6,Vector3.DOWN*speed,"surviving source with rebound key")
	clear_traversal("levitation")
	check("last source ends actual hover",true,step_motion().ok)
	check("last source selects unsupported falling","airborne",core.placement.snapshot().physical.mode)
	check("new fall has no old damaging distance",true,core.placement.air.peak-(core.placement._actor.position.y-core.placement._shape.shape.height*0.5) < 0.01)
	await cast_checked("starter-slow-fall")
	check("Slow Fall enters real air traits",true,shell.ground.traits_owner.air_traits({"session":core.snapshot().session,"actor":actor}).slow_fall)
	check("protected fall advances",true,step_motion(20).ok)
	check("real descent is capped",true,core.placement.air.velocity.y >= -1.00001)
	check("protected descent erases damaging segment",true,core.placement.air.protections.has("@effect/slow-fall") or not core.placement.air.airborne)
	check("MAGIC current sources validate natively",true,core.timed_effects.persistence.save_validate(core.timed_effects.persistence.capture_state()).ok)
	clear_traversal()
	check("source removals leave no processing record",true,core.timed_effects.capture_ready())
	if stage == "basic": await flight_boundaries()
	if stage == "recall": await recall_checks()
func collision_block(offset: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var solid := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	solid.shape = box
	body.add_child(solid)
	core.placement.add_child(body)
	body.position = core.placement._actor.position+offset
	return body

func flight_boundaries() -> void:
	var p: Node = core.placement
	var actor: String = core.player_actor
	# Catch the real descent after the Slow Fall check, with no pose edits.
	check("actual incoming descent",true,p.air.airborne and p.air.velocity.y<0)
	if not await cast_checked("starter-levitation"): return
	var peak: float = p.air.peak
	key(KEY_SPACE,true)
	check("already pressed at entry",true,step_motion(2).ok and p.air.velocity.is_zero_approx() and p.air.peak<=peak+0.001)
	key(KEY_SPACE,false)
	flight_keys([KEY_SPACE],1,Vector3.UP*4,"release and fresh tap")
	key(KEY_SPACE,true)
	shell.focus_changed(false)
	var now: int = core.calendar.query().timestamp
	check("focus pauses",true,step_motion().get("suspended",false) and core.calendar.query().timestamp==now)
	shell.focus_changed(true)
	key(KEY_SPACE,false)
	check("focus resumes neutral",true,step_motion().ok and p.air.velocity.is_zero_approx())
	var a: RefCounted = shell.action_input
	a.connection_changed(73,true)
	a.select_controller(73)
	for strength in [-0.575,0.0]:
		var axis := InputEventJoypadMotion.new()
		axis.device = 73
		axis.axis = JOY_AXIS_LEFT_Y
		axis.axis_value = strength
		a.observe(axis)
		a.accept(axis)
		check("proportional stick "+str(strength),true,step_motion().ok and absf(p.air.velocity.length()-(2.0 if strength else 0.0))<0.002)
	a.select_controller(-1)
	a.connection_changed(73,false)
	var ceiling := collision_block(Vector3.UP*(p._shape.shape.height*0.5+0.25),Vector3(3,0.1,3))
	var wall := collision_block(Vector3.FORWARD*(p._shape.shape.radius+0.25),Vector3(3,3,0.1))
	await frames(2)
	for code in [KEY_SPACE,KEY_W]:
		key(code,true)
		var hit := step_motion(8)
		key(code,false)
		check("swept obstruction "+str(code),true,hit.ok and hit.collisions>0 and not hit.contact_recovery)
		var stopped: Vector3 = p._actor.position
		check("no stored impulse",true,step_motion(2).ok and p._actor.position.distance_to(stopped)<0.001)
	flight_keys([KEY_S],3,Vector3.BACK*4,"wall retreat")
	flight_keys([KEY_CTRL],3,Vector3.DOWN*4,"ceiling retreat")
	ceiling.free()
	wall.free()
	await frames(2)
	var original: Dictionary = effect_rows("levitation")[0].duplicate(true)
	if not await cast_checked("starter-levitation"): return
	check("recast extends same source",true,effect_rows("levitation").size()==1 and effect_rows("levitation")[0].id==original.id and effect_rows("levitation")[0].expires_ms>original.expires_ms)
	var learned: Dictionary = core.magic.learn(core.provider,core.gates.session,{"spell":"timed-self-paralysis","source":"traversal-fixture","protected":false})
	check("restriction setup",true,learned.ok)
	if learned.ok and await cast_checked("timed-self-paralysis"):
		check("genuine paralysis",true,core.casting.conditions(actor).paralyzed)
		flight_keys([KEY_SPACE,KEY_W],4,Vector3.ZERO,"paralysis retains hover")
		clear_traversal("paralysis")
	clear_traversal("levitation")
	for i in 90:
		if not p.air.airborne or not step_motion().ok: break
	check("first landing",false,p.air.airborne)
	var config := preload("res://scripts/input/binding_configuration.gd").defaults()
	config.response.crouch_mode = "hold"
	shell.ground.gait.configure(config)
	key(KEY_CTRL,true)
	check("crouched on ground",true,step_motion(2).ok and p.snapshot().physical.posture=="crouched")
	if not await cast_checked("starter-levitation"): return
	var before: Vector3 = p._actor.position
	check("held Ctrl cannot descend",true,step_motion(2).ok and p._actor.position.distance_to(before)<0.001)
	key(KEY_CTRL,false)
	check("retain crouch with space to stand",true,step_motion(3).ok and p.snapshot().physical.posture=="crouched" and p._actor.position.distance_to(before)<0.001)
	ceiling = collision_block(Vector3.UP*0.8,Vector3(3,0.1,3))
	await frames(2)
	clear_traversal("levitation")
	check("ground expiry defers blocked stand",true,step_motion().ok and not p.air.airborne and p.snapshot().physical.posture=="crouched" and p.snapshot().pending_stand)
	ceiling.free()
	await frames(2)
	check("clearance resumes stand",true,step_motion().ok and p.snapshot().physical.posture=="standing")
	if not await cast_checked("starter-levitation"): return
	step_motion()
	flight_keys([KEY_SPACE],10,Vector3.UP*4,"lift before expiry")
	expire_hover()
	if not await cast_checked("starter-levitation"): return
	step_motion()
	flight_keys([KEY_SPACE],6,Vector3.UP*4,"lift for push")
	if not await cast_checked("timed-self-paralysis"): return
	var provider: RefCounted = core.provider.pusher
	provider.geometry = collision_block(Vector3.LEFT*(p._shape.shape.radius+0.07),Vector3(0.1,2,2))
	await frames(2)
	var bound: Dictionary = shell.ground.bind_mechanism(provider,provider.id,"carry-push")
	check("moving wall authorized",true,bound.ok)
	if not bound.ok: return
	var start: Vector3 = p._actor.position
	provider.velocity = Vector3.RIGHT*0.6
	key(KEY_W,true)
	var pushed := step_motion(6)
	key(KEY_W,false)
	observations.push = [pushed.get("passive_displacement"),p._actor.position-start,pushed.get("mechanism_failure")]
	check("paralyzed hover receives only the real push",true,pushed.ok and core.casting.conditions(actor).paralyzed and p._actor.position.x>start.x+0.03 and pushed.passive_displacement.x>0 and pushed.voluntary_displacement.is_zero_approx())
	provider.velocity = Vector3.ZERO
	check("stopped wall leaves no impulse",true,step_motion().ok and p.air.velocity.is_zero_approx())

func expire_hover() -> void:
	var rows: Array = core.timed_effects._states.get(core.player_actor,{}).values()
	var end: int = rows[0].expires_ms
	for i in 900:
		if end-core.calendar.query().timestamp<=2400: break
		if not step_motion_interval(0.1).ok: return
	var p: Node = core.placement
	key(KEY_W,true)
	key(KEY_SPACE,true)
	check("travel until the final round boundary",true,step_motion().ok and p.air.velocity.z < -2.0 and p.air.velocity.y>2.0)
	key(KEY_W,false)
	key(KEY_SPACE,false)
	var velocity: Vector3 = p.air.velocity
	var segment: int = p.air.segment
	# Observe the exact handoff between the real TIME deadline and the first
	# gravity fragment. The PH courses also run both in one stock host tick.
	check("clock reaches deadline",true,tick(250).ok and not core.timed_effects.traversal_for(core.player_actor).levitation)
	var ended: Dictionary = p.end_traversal(shell.ground,core.gates.session,"standing",shell.ground.profile.surface)
	check("one fresh fall retains horizontal velocity only",true,ended.ok and p.air.segment==segment+1 and p.air.velocity==Vector3(velocity.x,0,velocity.z))
	check("first unsupported step",true,step_motion().ok)
	check("TIME ends physical support at deadline",true,core.calendar.query().timestamp>=end and not core.placement.air.protections.has("@effect/levitation") and core.timed_effects.capture_ready())
	check("gravity follows expiry",true,core.placement.air.velocity.y<0)
	for i in 90:
		if not core.placement.air.airborne or not step_motion().ok: break
	check("fresh fall lands",false,core.placement.air.airborne)

func flight_facts() -> Dictionary:
	var p: Node = core.placement
	return {"clock":core.calendar.query().timestamp,"sources":core.timed_effects.persistence.capture_state(),
		"vitals":core.actors.vital_projection(core.gates.session,core.player_actor).current,
		"physical":p.snapshot().physical.posture,"height":p._shape.shape.height,
		"position":preload("res://scripts/save/native_context.gd").vector(p._actor.position)}

func flight_writer() -> void:
	var map_ready: Dictionary = core.automap.ensure()
	check("visit ready for save",true,map_ready.ok)
	if not map_ready.ok: return
	# Retain the paid custom source alone for a real compatible mod restore.
	if not await cast_checked("review-flight-spell"): return
	selected_remove([effect_rows("levitation")[0].id],"drop-stock-before-save")
	if not step_motion().ok: return
	var expected := flight_facts()
	var captured: Dictionary = core.placement.persistence.capture_records(core.provider,core.gates.session)
	check("MOVE captures real support",true,captured.ok)
	if not captured.ok: return
	var motion: Dictionary = captured.payload
	var orphan := {"base/movement":motion,"base/world":{"layout":motion.layout,"area":{"visit":motion.visit}},"base/character":{"player":motion.player.actor}}
	var rejection: Dictionary = core.placement.persistence.save_validate_links(orphan)
	check("missing source refuses hover",true,not rejection.ok and rejection.reason.contains("source owner"))
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	var slot := await save_named("Paid flight")
	check("hover writer",true,not slot.is_empty())
	if slot.is_empty(): return
	expected.slot = slot
	write(sandbox.path_join("flight.json"),JSON.stringify(expected,"",true,true))
	if shell.save_picker.active(): shell.save_picker.back()
	if shell.windows.top().get("window")=="pause": shell.windows.close(shell.windows.top().id)

func flight_reader() -> void:
	var decoded: Dictionary = preload("res://scripts/save/bounded_json.gd").new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("flight.json")))
	check("read flight facts",true,decoded.ok)
	if not decoded.ok: return
	var expected: Dictionary = decoded.value
	_pause_native = true
	_native_origin = ""
	await load_slot(expected.slot)
	check("fresh Load Game ready",true,core.snapshot().ready)
	if not core.snapshot().ready:
		observations.failure = shell.message
		return
	expected.erase("slot")
	check("matching clock, sources, pose, costs and posture",expected,flight_facts())
	check("no new delivery or cast",[[],[]],[outcomes,ai_starts])
	var at: Vector3 = core.placement._actor.position
	check("neutral authorized restore",true,step_motion(12).ok and core.placement.snapshot().physical.mode=="levitation" and at.distance_to(core.placement._actor.position)<0.0001)
	check("restored custom speed",3.0,core.timed_effects.traversal_for(core.player_actor).levitation_speed)
	expire_hover()

func traversal_native_checks() -> void:
	check("visit prepared",true,core.automap.ensure().ok)
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	var before_effects: Dictionary = core.timed_effects.persistence.capture_state()
	var before_air: Dictionary = core.placement.air.snapshot()
	var before_position: Vector3 = core.placement._actor.position
	var before_pools: Dictionary = core.actors.vital_projection(core.snapshot().session,core.player_actor).current
	var slot := await save_named("Current levitation")
	check("real hovering native snapshot commits",true,not slot.is_empty())
	if slot.is_empty(): observations.save_failure = {"state":core.snapshot(),"message":shell.message}; return
	if shell.save_picker.active(): shell.save_picker.back()
	if shell.windows.top().get("window") == "pause": shell.windows.close(shell.windows.top().id)
	_native_origin = core.snapshot().session; _pause_native = true
	await load_slot(slot)
	check("real hovering native restore ready",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.restore_failure = {"state":core.snapshot(),"message":shell.message}; return
	check("restore retains exact active flight sources",before_effects,core.timed_effects.persistence.capture_state())
	check("restore retains actual airborne history",before_air,core.placement.air.snapshot())
	check("restore retains physical hovering position",true,before_position.distance_to(core.placement._actor.position) < 0.00001)
	check("restore does not recharge character pools",before_pools,core.actors.vital_projection(core.snapshot().session,core.player_actor).current)
	check("restored mode is real levitation","levitation",core.placement.snapshot().physical.mode)
	check("restored hover advances without new entry",true,step_motion().ok)
func recall_cast(spell := "starter-recall") -> bool:
	refill()
	var paid := begin_spell(spell)
	check("Recall starts through normal casting",true,paid.ok)
	if not paid.ok: observations.recall_cast_failure = paid; return false
	check("Recall release uses actual casting",true,tick(200).ok)
	shell.sync_magic_choices(); shell.render(); await frames(2)
	check("paid Recall opens stock picker","magic-choice",shell.windows.top().get("window"))
	check("Recall unresolved choice blocks SAVE",true,core.gates.blocked("save"))
	return core.recall.choice_projection().active
func recall_checks() -> void:
	# Finish actual descent before a location choice; recalled displacement never
	# creates a landing impact or replays resources from the original anchor.
	for i in 120:
		if not core.placement.air.airborne: break
		if not step_motion().ok: return
	if not await recall_cast(): return
	var hud: Control = shell.gameplay_hud
	var missing_cost := mana()
	check("no anchor refuses",false,shell.respond_magic_choice(shell.windows.top(),"teleport").ok)
	for frame in 5: await host.get_tree().process_frame
	check("visible no-anchor feedback","No Recall anchor has been set.",hud.canvas._announcement.text)
	check("no-anchor attempt remains paid",missing_cost,mana())
	if DisplayServer.get_name() != "headless": await shot("recall-no-anchor")
	if not tick(100).ok or not await recall_cast(): return
	var submitted: int = hud.submitted
	var paid_mana := mana()
	var token: Dictionary = core.recall.choice_projection().token
	var time_before: int = core.calendar.query().timestamp
	check("choice wall delay does not simulate",true,shell.advance_calendar(0.5))
	check("choice retains exact calendar time",time_before,core.calendar.query().timestamp)
	if DisplayServer.get_name() != "headless": await shot("recall-paid-choice")
	check("cancel stock Recall picker",true,shell.respond_magic_choice(shell.windows.top(),"").ok)
	check("cancel stays quiet",submitted,hud.submitted)
	check("canceled Recall retains committed cost",paid_mana,mana())
	check("canceled Recall creates no anchor",{},core.recall.current_anchor())
	check("stale Recall callback rejects",false,core.recall.choose(token,"anchor").ok)
	check("canceled Recall recovery resumes",true,tick(100).ok)
	if not await recall_cast(): return
	check("actual anchor choice succeeds",true,shell.respond_magic_choice(shell.windows.top(),"anchor").ok)
	var anchor: Dictionary = core.recall.current_anchor()
	for frame in 5: await host.get_tree().process_frame
	check("visible capture","Anchor set.",hud.canvas._announcement.text)
	check("current anchor is retained",true,not anchor.is_empty())
	check("MOVE rejects arrival outside the owner's paid arrival phase",false,core.placement.recall_arrival(core.recall,anchor).ok)
	check("anchor choice has no old character snapshot",false,anchor.has("vitals") or anchor.has("effects"))
	check("anchor Recall recovery resumes",true,tick(100).ok)
	await cast_checked("starter-levitation")
	check("flight before local Recall advances",true,step_motion().ok)
	key(KEY_SPACE,true); check("actual departure ascent",true,step_motion(6).ok); key(KEY_SPACE,false); step_motion()
	check("departure really differs from anchor",true,core.placement._actor.position.distance_to(preload("res://scripts/save/native_context.gd").unpack(anchor.position)) > 0.2)
	if not await recall_cast(): return
	var obstruction := StaticBody3D.new()
	var solid := CollisionShape3D.new(); var box := BoxShape3D.new(); box.size = Vector3(2,4,2); solid.shape = box; obstruction.add_child(solid)
	core.placement.add_child(obstruction); obstruction.position = preload("res://scripts/save/native_context.gd").unpack(anchor.position)
	await frames(2)
	paid_mana = mana()
	var rejected: Dictionary = shell.respond_magic_choice(shell.windows.top(),"teleport")
	check("current full capsule obstruction rejects arrival",false,rejected.ok)
	check("obstruction reached rather than a pending provider",true,rejected.get("reason","").contains("obstructed"))
	for frame in 5: await host.get_tree().process_frame
	check("visible blocked destination","Recall blocked. Your anchor remains set.",hud.canvas._announcement.text)
	check("failed arrival preserves selected anchor",anchor,core.recall.current_anchor())
	check("failed arrival retains committed payment",paid_mana,mana())
	obstruction.free(); await frames(2)
	check("failed arrival recovery resumes",true,tick(100).ok)
	if not await recall_cast(): return
	paid_mana = mana()
	var arrived: Dictionary = shell.respond_magic_choice(shell.windows.top(),"teleport")
	check("current-location Recall commits validated placement",true,arrived.ok)
	if not arrived.ok: observations.recall_arrival = arrived; return
	for frame in 5: await host.get_tree().process_frame
	check("visible successful arrival","You return to your anchor.",hud.canvas._announcement.text)
	check("successful default Recall consumes its anchor",{},core.recall.current_anchor())
	check("actual placement reaches intended anchor",true,core.placement._actor.position.distance_to(preload("res://scripts/save/native_context.gd").unpack(anchor.position)) < 0.00001)
	check("arrival retains current paid magicka",paid_mana,mana())
	check("arrival retains current flight sources",true,preload("res://scripts/magic/traversal.gd").capabilities(core.timed_effects,core.player_actor).levitation)
	check("Recall restarts no old momentum",Vector3.ZERO,core.placement.air.velocity)
	check("arrival recovery resumes",true,tick(100).ok)
	if not await recall_cast("review-return-spell"): return
	check("custom reusable anchor sets through real picker",true,shell.respond_magic_choice(shell.windows.top(),"anchor").ok)
	anchor = core.recall.current_anchor()
	check("custom Recall source identity persists","review-return",anchor.effect)
	check("custom anchor recovery resumes",true,tick(100).ok)
	if not await recall_cast("review-return-spell"): return
	check("custom reusable arrival succeeds",true,shell.respond_magic_choice(shell.windows.top(),"teleport").ok)
	check("nondefault consumption policy reaches real owner",anchor,core.recall.current_anchor())
	check("custom arrival recovery resumes",true,tick(100).ok)
	var saved := {"schema":core.recall.VERSION,"serial":core.recall._serial,"anchor":anchor}
	check("committed custom anchor validates natively",true,core.recall.save_validate(saved).ok)
	var incompatible: Dictionary = saved.duplicate(true); incompatible.anchor.signature = "0".repeat(64)
	check("changed required anchor definition rejects without mutation",false,core.recall.save_validate(incompatible).ok)
	check("rejected compatibility preserves current anchor",anchor,core.recall.current_anchor())
	clear_traversal()
	check("Recall native fixture resolves actual support",true,step_motion().ok)
	await recall_native_checks()
func recall_native_checks() -> void:
	# Host physics is suspended by this controlled clock.
	var map_ready: Dictionary = core.automap.ensure()
	check("current automap visit prepared for native capture",true,map_ready.ok)
	if not map_ready.ok: return
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	var motion: Dictionary = core.movement.native_capture()
	check("real post-choice NPC preparation captures against sensing clock",true,motion.ok)
	if motion.ok:
		var corrupted: Dictionary = motion.payload.duplicate(true)
		var rows: Array = corrupted.states.values().filter(func(r: Dictionary): return not r.get("preparation",{}).get("observed",{}).is_empty())
		check("real choice course retains an observed NPC preparation",true,not rows.is_empty())
		if not rows.is_empty():
			rows[0].preparation.observed.sample_ns = int(core.sensing._elapsed)+1
			check("future observation beyond sensing clock rejects",false,preload("res://scripts/npc/movement.gd").native_observation_clock(corrupted,int(core.sensing._elapsed)).ok)
			check("rejected NPC observation leaves live preparation unchanged",motion,core.movement.native_capture())
	var anchor: Dictionary = core.recall.current_anchor()
	var pools: Dictionary = core.actors.vital_projection(core.snapshot().session,core.player_actor).current
	var slot := await save_named("Current Recall anchor")
	check("current committed anchor snapshot saves",true,not slot.is_empty())
	if slot.is_empty(): observations.anchor_save_failure = {"state":core.snapshot(),"message":shell.message}; return
	if shell.save_picker.active(): shell.save_picker.back()
	if shell.windows.top().get("window") == "pause": shell.windows.close(shell.windows.top().id)
	_native_origin = core.snapshot().session; _pause_native = true
	await load_slot(slot)
	check("committed anchor native restore ready",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.anchor_restore_failure = {"state":core.snapshot(),"message":shell.message}; return
	check("native restore preserves exact committed anchor",anchor,core.recall.current_anchor())
	check("native restore reopens no Recall picker",false,core.recall.choice_projection().active)
	check("native restore repeats no Recall charge",pools,core.actors.vital_projection(core.snapshot().session,core.player_actor).current)
