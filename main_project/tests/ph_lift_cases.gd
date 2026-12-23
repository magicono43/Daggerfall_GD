extends "res://tests/ph_movement_cases.gd"
## Focused actual-source mechanism course. Navigation/input helpers are shared
## with the door course; this fixture never replaces the production lift.
var lift_stage := ""
var saves := []
var riding_probe := false
var passive_frames := 0
var passive_running := false
var active_physics_usec := []
var test_obstruction: StaticBody3D
var mod_course: RefCounted
var physical_course := preload("res://tests/ph_lift_physics_cases.gd").new()
var retired_motion_provider: RefCounted
var retired_packet := {}
var npc_volume_samples := 0
var npc_volume_clear := true
var npc_contact_depth := 0.0
var npc_reported := false
func observe_flying_volumes() -> void:
	if core == null or shell == null or not core.snapshot().ready or not core.gates.simulation(): return
	for actor: String in core.enemies.placement._bodies:
		var body: Dictionary = core.enemies.placement._bodies[actor]
		if body.body.locomotion != "flying" or not is_instance_valid(body.node) or body.node.collision_layer == 0: continue
		var query := PhysicsShapeQueryParameters3D.new(); query.shape = body.motor._shape.shape; query.transform.origin = body.node.global_position; query.margin = 0.0; query.exclude = [body.node.get_rid()]
		var space: PhysicsDirectSpaceState3D = body.node.get_world_3d().direct_space_state
		npc_volume_samples += 1
		if space.intersect_shape(query,1).is_empty(): continue
		var separating := preload("res://scripts/move/npc_kinematic_motor.gd").separating_members(shell.dungeon_assembly,body.layout_ticket,space,query)
		if not separating.is_empty():
			query.exclude = query.exclude + separating
			if space.intersect_shape(query,1).is_empty(): continue
		var points := space.collide_shape(query,32); var depth := 0.0
		for index in range(0,points.size()-1,2): depth = maxf(depth,points[index].distance_to(points[index+1]))
		npc_contact_depth = maxf(npc_contact_depth,depth)
		if points.is_empty() or points.size() >= 64 or depth > 0.001:
			if npc_volume_clear:
				var hits := []
				for hit: Dictionary in space.intersect_shape(query,16):
					hits.append({"class":hit.collider.get_class(),"record":shell.dungeon_assembly._hit_record(hit.collider,int(hit.shape)) if hit.collider is StaticBody3D else str(hit.collider.name)})
				observations.invalid_flying_volume = {"actor":actor,"position":body.node.global_position,"depth_metres":depth,"contacts":points.size()/2,"hits":hits,"source":shell.dungeon_assembly.mechanism_owner().snapshot(),"health":core.actors.vital_projection(core.snapshot().session,core.player_actor).current.health}
			npc_volume_clear = false
func observe_lift(m: Dictionary) -> void:
	if riding_probe and m.get("surface_distance",0.0) < 0.00001:
		passive_frames += int(m.get("passive_displacement",Vector3.ZERO).length() > 0.00001)
		passive_running = passive_running or m.get("gait",{}).get("moving",false)
		active_physics_usec.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000000.0)
func run(h: Control, fixture: Dictionary) -> Dictionary:
	lift_stage = fixture.stage
	if lift_stage in ["mod-review","mod-speed"]:
		host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox
		mod_course = preload("res://tests/ph_lift_mod_cases.gd").new()
		if not mod_course.prepare(self,fixture): return result()
	if lift_stage == "incompatible":
		var value: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/loc/mechanism_layouts.json")).entries[0].value
		for secret: Dictionary in value.secrets:
			if secret.get("motion",{}).get("family") == "translation": secret.motion.duration = 8.0
		write(h.controller.mods.root.path_join("Overrides/lift-incompatible.json"),JSON.stringify({"domain":"loc.mechanisms","path":"layouts","operation":"patch","entries":[{"id":"privateers-hold","value":{"secrets":value.secrets}}]}))
	var selected := fixture.duplicate(true)
	selected.stage = "reader" if lift_stage == "reader" else "mechanism-probe"
	h.get_tree().physics_frame.connect(observe_flying_volumes)
	var outcome := await super.run(h,selected)
	h.get_tree().physics_frame.disconnect(observe_flying_volumes)
	return outcome
func result() -> Dictionary:
	if not npc_reported:
		npc_reported = true
		check("independent committed flying NPC capsules stay within existing precision",true,npc_volume_clear and npc_volume_samples > 0)
		check("fulfilled NPC physical deliveries release their results",true,core.enemies.placement._bodies.values().all(func(body: Dictionary): return body.last.is_empty()))
		observations.flying_volume = {"samples":npc_volume_samples,"maximum_contact_depth_metres":npc_contact_depth}
	var r := super.result(); r.fixture = "ph-lift-v1"; r.stage = lift_stage; return r
func content_profile_choice() -> String: return "save" if lift_stage in ["mod-review","mod-speed"] else "run"

func incompatible_native() -> void:
	start_scenario("survey-1"); await wait_entry(); await frames(3)
	check("incompatible override has an ordinary outgoing session",true,core.snapshot().ready)
	if not core.snapshot().ready: return
	shell.pause(); await frames(2)
	var old_scope: String = core.snapshot().session
	var old_position: Vector3 = shell.placement.snapshot().position
	var owner: Node = shell.dungeon_assembly.mechanism_owner()
	var old_state: Dictionary = owner.snapshot()
	check("mechanically incompatible override is the actual effective winner",8.0,owner._states["placement-00001/record-00304"].motion_definition.duration)
	var expected: Dictionary = preload("res://scripts/save/bounded_json.gd").new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("lift-native-expected.json")))
	check("incompatible course reads an actual committed generation",true,expected.ok and not expected.value.is_empty())
	if not expected.ok or expected.value.is_empty(): return
	await load_slot(expected.value[0].identity)
	check("incompatible effective motion rejects before outgoing replacement",true,core.snapshot().ready and core.snapshot().session == old_scope)
	check("incompatible load preserves actual outgoing pose",old_position,shell.placement.snapshot().position)
	check("incompatible load preserves source state and incarnation",true,owner == shell.dungeon_assembly.mechanism_owner() and preload("res://scripts/data/actor_input_formats.gd").equal_input(old_state,owner.snapshot()))
	check("incompatible load preserves the independent pause",false,core.gates.simulation())
	observations.incompatible_load = core._receipts.get(core.last_intent.id,{})
	await return_title()
func aim_at(point: Vector3) -> void: aim(point)
func labelled_capture(name: String, label: String) -> void:
	if DisplayServer.get_name() == "headless": return
	# Readback waits for render frames. Keep ordinary physics inputs aligned
	# with the headless course regardless of GPU speed or layout latency.
	var hold: int = core.gates.acquire("lift-capture",core.snapshot().session,["simulation"])
	var panel := PanelContainer.new(); panel.position = Vector2(12,12)
	var caption := Label.new(); caption.text = label+"\n"+str(shell.placement.snapshot().position)+" m | PH throne lift"
	panel.add_child(caption); host.add_child(panel); await capture(host,name); panel.free()
	# The caller schedules input on physics_frame. Returning on a render
	# frame would drop the first eligible interval of its next wait.
	await host.get_tree().physics_frame
	core.gates.release(hold,"lift-capture")
func begin_cost_sample() -> void:
	var provider: RefCounted = shell.dungeon_assembly.mechanism_owner().motion_provider
	provider.costs.clear(); provider.measure_motion = true
	shell.ground.source_costs.clear(); shell.ground.measure_source_motion = true
func finish_cost_sample(label: String) -> void:
	var provider: RefCounted = shell.dungeon_assembly.mechanism_owner().motion_provider
	observations[label] = {"provider":provider.costs.duplicate(true),"coordinator":shell.ground.source_costs.duplicate(true)}
	provider.measure_motion = false; provider.costs.clear()
	shell.ground.measure_source_motion = false; shell.ground.source_costs.clear()
func ordinary_approach(destination: Vector3) -> bool:
	for attempt in 3:
		if not core.snapshot().ready or not core.gates.simulation(): return false
		var route := plan(destination,0.18,0.2 if attempt == 0 else 0.1)
		if not route.is_empty() and await walk_path(route,0.06 if attempt == 0 else 0.035): return true
		# A fixed path can become occupied or round a finite stair corner poorly.
		# Replan from the actual capsule; never move a body or suppress a collider.
		await frames(2)
	return false

func prepare_crossing(course: RefCounted, sequence: int, threshold := 35) -> bool:
	for attempt in 2:
		if not core.snapshot().ready:
			course.check("living ordinary route before crossing",true,false)
			return false
		var pools: Dictionary = core.actors.vital_projection(core.snapshot().session,core.player_actor).current
		if pools.health >= threshold or pools.magicka < 5: break
		if not await physical_course.cast(course,"starter-lesser-healing",sequence+attempt): return false
	return true

func wait_for_attack(label: String) -> bool:
	# This population can have a live wind-up at a save point. Do not
	# request capture until the attack owner reaches a supported boundary.
	for tick in 181:
		if not core.snapshot().ready: break
		if core.combat.native_capture().ok:
			observations[label+"_settle_frames"] = tick
			return true
		if tick < 180: await frames(1)
	check("supported combat boundary before "+label,true,false)
	return false

func retain_save(identity: Dictionary, label: String) -> void:
	if identity.is_empty(): return
	var actor: Dictionary = core.actors.projection(core.snapshot().session,"player").record
	var move: Dictionary = shell.placement.persistence.capture_records(core.provider,core.snapshot().session)
	check("saved physical payload available "+label,true,move.ok)
	saves.append({"label":label,"identity":identity,"loc":shell.dungeon_assembly.mechanism_owner().snapshot(),"movement":move.get("payload",{}),"current":core.actors.vital_projection(core.snapshot().session,"player").current,"practice":actor.progression.practice})
	if is_instance_valid(test_obstruction): saves[-1]["obstruction"] = preload("res://scripts/save/native_context.gd").vector(test_obstruction.global_position)
	write(sandbox.path_join("lift-native-expected.json"),JSON.stringify(preload("res://scripts/save/bounded_json.gd").normalize(saves.duplicate(true)),"",true,true))

func ceiling_at(point: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new(); body.name = "LiftControlledCeiling"; body.collision_layer = 1; body.collision_mask = 1
	var collision := CollisionShape3D.new(); var box := BoxShape3D.new(); box.size = Vector3(1.1,0.2,0.8); collision.shape = box; body.add_child(collision)
	var visual := MeshInstance3D.new(); var mesh := BoxMesh.new(); mesh.size = box.size; visual.mesh = mesh
	var material := StandardMaterial3D.new(); material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; material.albedo_color = Color(0.6,0.15,0.1); visual.material_override = material; body.add_child(visual)
	shell.dungeon_assembly._live.add_child(body); body.global_position = point
	return body

func resume_play() -> void:
	if shell.save_picker != null and shell.save_picker.active(): shell.save_picker.back()
	shell.render(); select_control("Resume"); await frames(2)

func blocked_rider() -> void:
	var loc: Node = shell.dungeon_assembly.mechanism_owner()
	var transitions := []
	var on_status := func(key: String,message: String): transitions.append([key,message])
	loc.status.connect(on_status)
	var position: Vector3 = shell.placement.snapshot().position
	test_obstruction = ceiling_at(position+Vector3.UP*(shell.placement.snapshot().shape.height*0.5+0.3))
	await resume_play()
	await frames(40)
	var source: Dictionary = loc._states["placement-00001/record-00304"]
	check("full capsule ceiling compression safely blocks ordinary lift",true,source.blocked and not source.motion.is_empty() and not source.open)
	var elapsed: float = source.motion.get("elapsed",-1.0)
	var pools: Dictionary = core.actors.vital_projection(core.snapshot().session,"player").current
	begin_cost_sample()
	await frames(20)
	finish_cost_sample("wait_source_cost")
	check("blocked lever reports the actual stop","Lift lever — blocked; waiting for clearance.",loc.inspect(loc._states["placement-00001/record-00301"]).reason)
	check("blocked source retains last valid progress without catch-up",elapsed,source.motion.get("elapsed",-2.0))
	check("ordinary source compression is nonlethal",pools.health,core.actors.vital_projection(core.snapshot().session,"player").current.health)
	var throne: Dictionary = loc._states["placement-00001/record-00303"]
	aim_at(throne.node.global_transform*throne.centre)
	await labelled_capture("lift-blocked","Actual lift waits beneath a controlled solid ceiling")
	if lift_stage == "writer" and not await wait_for_attack("blocked"): return
	shell.pause(); await frames(2)
	var identity := await save_named("Lift blocked rider")
	retain_save(identity,"blocked")
	check("stock blocked-rider save commits",true,not identity.is_empty())
	test_obstruction.queue_free(); await frames(2); test_obstruction = null
	begin_cost_sample()
	await resume_play(); await frames(4)
	finish_cost_sample("release_source_cost")
	loc.status.disconnect(on_status)
	check("one actual lift notice on stop and resume",[
		["placement-00001/record-00304","Throne lift is blocked; waiting for clearance."],
		["placement-00001/record-00304","Throne lift resumes moving."]],transitions)
	check("clearance removal resumes current motion without catch-up",true,not source.blocked and source.motion.elapsed > elapsed and source.motion.elapsed-elapsed < 0.2)

func lost_acknowledgement() -> void:
	await resume_play()
	var loc: Node = shell.dungeon_assembly.mechanism_owner()
	loc.motion_provider.faults.lost_ack_once = true
	await frames(2)
	check("committed source with lost acknowledgement retains one pending packet",true,not shell.ground.mechanisms.pending_commit.is_empty())
	check("uncertain source acknowledgement gates native capture",false,loc.save_status().ok)
	var position: Vector3 = shell.placement.snapshot().position
	var source: Dictionary = loc.snapshot()
	shell.pause(); shell.focus_changed(false)
	check("performed activity settles before source acknowledgement",true,shell.ground.retry_activity().ok)
	check("lost acknowledgement retries delivery",true,shell.ground.retry_mechanism().ok)
	check("acknowledgement retry never travels twice",true,position == shell.placement.snapshot().position and preload("res://scripts/data/actor_input_formats.gd").equal_input(source,loc.snapshot()))
	check("fulfilled source packet is released",true,shell.ground.mechanisms.pending_commit.is_empty())
	check("technical recovery preserves independent pause and focus",false,core.gates.simulation())
	shell.focus_changed(true); await frames(2)
	check("focus recovery still preserves independent pause",false,core.gates.simulation())

func wait_for_return(loc: Node, cycle: int) -> bool:
	# Stock travel takes 312 ticks. A real flying actor may need additional
	# time to clear the swept slab. Walk to the side of the hall if needed.
	await frames(320)
	for attempt in 4:
		if not core.snapshot().ready or not is_instance_valid(loc):
			observations.return_interrupted = {"cycle":cycle,"state":core.snapshot(),"message":shell.message}
			check("repeated source course retains a living ordinary session",true,false)
			return false
		if loc.chains.is_empty(): break
		observations["return_wait_%d_%d" % [cycle,attempt]] = {"obstruction":loc.motion_provider.obstruction.duplicate(true),"position":shell.placement.snapshot().position,"chain":loc.chains.duplicate(true),"reason":shell.ground.reason}
		if attempt == 3: break
		if attempt == 0:
			await walk_path([Vector3(41.6,26.52,-29),Vector3(40.2,26.52,-29)],0.08)
		await frames(180)
	var settled: bool = loc.chains.is_empty() and loc._states.values().all(func(s: Dictionary): return s.motion.is_empty()) and shell.ground.mechanisms.pending_commit.is_empty()
	check("completed repeated chain has no retained processing history "+str(cycle),true,settled)
	return settled

func off_platform_and_return(identity: Dictionary) -> bool:
	await resume_play()
	var loc: Node = shell.dungeon_assembly.mechanism_owner()
	var before: float = loc._states["placement-00001/record-00304"].motion.elapsed
	var origin: Vector3 = shell.placement.snapshot().position
	aim_at(origin+Vector3(-4,0.64,0)); await frames(1); key(KEY_W,true)
	for tick in 60:
		await host.get_tree().physics_frame
		if shell.placement.air.airborne: break
	key(KEY_W,false)
	check("ordinary walk-off detaches actual source support",true,shell.placement.air.airborne and shell.ground.mechanisms.attachment.is_empty())
	check("walk-off preserves once-only inherited velocity",true,shell.placement.air.takeoff.has("inherited"))
	await frames(55)
	check("lift continues while player is physically elsewhere",true,loc._states["placement-00001/record-00304"].open or loc._states["placement-00001/record-00304"].motion.elapsed > before+0.5)
	check("departing rider lands on the original lower hall",true,not shell.placement.air.airborne and shell.placement.snapshot().position.y < 28.0)
	var path := plan(Vector3(43.0,26.52,-27.9),0.3,0.2)
	var accessible := not path.is_empty() and await walk_path(path)
	check("lower control remains accessible after walk-off",true,accessible)
	if not accessible: return false
	if core.actors.vital_projection(core.snapshot().session,core.player_actor).current.health < 35: await physical_course.cast(self,"starter-lesser-healing",110)
	if not await wait_for_return(loc,-1): return false
	var lever: Dictionary = loc._states["placement-00001/record-00301"]
	for cycle in 3:
		if core.actors.vital_projection(core.snapshot().session,core.player_actor).current.health < 35: await physical_course.cast(self,"starter-lesser-healing",111+cycle)
		if shell.placement.snapshot().position.x < 42.0:
			await walk_path([Vector3(41.6,26.52,-29),Vector3(43,26.52,-29)],0.08)
		await walk_path([Vector3(43,26.52,-27.9)],0.08)
		aim_at(lever.node.global_transform*lever.centre); await frames(2); await activate_door()
		var started: bool = not loc._states["placement-00001/record-00304"].motion.is_empty()
		check("later genuine activation reverses settled source "+str(cycle),true,started)
		if not started: return false
		# Ordinary retreat keeps the attracted bats outside the descending plate.
		# Solid NPC occupancy still blocks the lift; no body is relocated by tests.
		await walk_path([Vector3(43,26.52,-29.0)],0.08)
		if not await wait_for_return(loc,cycle): return false
	check("source returns to authored lower endpoint",false,loc._states["placement-00001/record-00304"].open)
	if loc._states["placement-00001/record-00304"].open: return false
	if shell.placement.snapshot().position.x < 42.0:
		await walk_path([Vector3(41.6,26.52,-29)],0.08)
	await walk_path([Vector3(42.2,26.52,-27.6)],0.07)
	aim_at(shell.placement.snapshot().position+Vector3(0,0.64,4)); await frames(1); key(KEY_W,true)
	for tick in 210:
		await host.get_tree().physics_frame
		if shell.placement.snapshot().position.y > 27.3 and not shell.placement.air.airborne: break
	key(KEY_W,false); await frames(4)
	var boarded: bool = shell.placement.snapshot().position.y > 27.3 and not shell.placement.air.airborne
	check("actual returned source can be reboarded",true,boarded)
	if not boarded: return false
	# Ordinary enemy wind-up is intentionally outside native capture. Let its
	# owner finish on eligible frames; never cancel or alter it for this save.
	if not await wait_for_attack("lower_save"): return false
	check("lower endpoint waits for supported enemy capture boundary",true,core.combat.native_capture().ok)
	var lower := await save_named("Lift returned lower rider")
	retain_save(lower,"lower-endpoint")
	check("stock returned endpoint rider save",true,not lower.is_empty())
	await load_slot(identity)
	check("stock load resumes the earlier in-flight rider course",true,core.snapshot().ready)
	if not core.snapshot().ready: return false
	if shell.windows.top().get("window") != "pause": shell.pause()
	return true

func detached_rider() -> void:
	var before: Vector3 = shell.placement.snapshot().position
	var support_velocity: Vector3 = shell.ground.mechanisms.attachment.get("velocity",Vector3.ZERO)
	key(KEY_SPACE,true); await frames(1); key(KEY_SPACE,false); await frames(1)
	check("stock jump detaches from the moving source",true,shell.placement.air.airborne and shell.ground.mechanisms.attachment.is_empty())
	check("jump inherits current support velocity once",true,absf(shell.placement.air.velocity.y-(shell.placement.air.takeoff.get("impulse",0.0)+support_velocity.y-shell.ground.air_policy.gravity*2.0/60.0)) < 0.02)
	observations.lift_jump = {"before":before,"position":shell.placement.snapshot().position,"inherited":support_velocity,"air":shell.placement.air.snapshot()}
	shell.pause(); await frames(2)
	var identity := await save_named("Lift detached jump")
	retain_save(identity,"detached")
	check("stock detached physical save commits",true,not identity.is_empty())
	await resume_play(); await frames(70)
	check("actual flight lands and reattaches to source",true,not shell.placement.air.airborne and not shell.ground.mechanisms.attachment.is_empty())

func cold_reader() -> void:
	var decoded := preload("res://scripts/save/bounded_json.gd").new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("lift-native-expected.json")))
	check("cold expected facts use the native precise decoder",true,decoded.ok)
	if not decoded.ok: observations.expected_decode = decoded; return
	var expected: Array = decoded.value
	check("independent reader has committed lift generation",true,not expected.is_empty())
	if expected.is_empty(): return
	for saved: Dictionary in expected: await cold_saved(saved)

func cold_saved(expected: Dictionary) -> void:
	var hold := [0]
	var fence := func(_old: Dictionary, state: Dictionary, _reason: String):
		if state.ready and hold[0] == 0: hold[0] = core.gates.acquire("lift-native-observe",state.session,["simulation","input"])
	core.state_changed.connect(fence)
	await load_slot(expected.identity)
	core.state_changed.disconnect(fence)
	check("cold source lift restores through stock load",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.failed_load = core._receipts.get(core.last_intent.id,{}); return
	var owner: Node = shell.dungeon_assembly.mechanism_owner()
	if retired_motion_provider != null:
		var held: Vector3 = shell.placement.snapshot().position
		check("late retired source callback rejects in replacement session",false,retired_motion_provider.mechanism_commit(retired_packet))
		check("old callback cannot move or ungate replacement rider",true,held == shell.placement.snapshot().position and not core.gates.simulation())
	check("cold current graph/motion state exact "+expected.label,true,preload("res://scripts/data/actor_input_formats.gd").equal_input(expected.loc,owner.snapshot()))
	var actual: Dictionary = shell.placement.persistence.capture_records(core.provider,core.snapshot().session)
	observations.cold_capture = {"ok":actual.ok,"reason":actual.get("reason","")}
	check("cold support payload captures",true,actual.ok)
	if actual.ok:
		check("cold rider relative attachment exact",true,preload("res://scripts/data/actor_input_formats.gd").equal_input(expected.movement.ground.source_mechanism,actual.payload.ground.source_mechanism))
		check("cold player position exact",true,preload("res://scripts/save/native_context.gd").unpack(expected.movement.player.position).distance_to(shell.placement.snapshot().position) < 0.0001)
		check("cold air physical history exact",true,preload("res://scripts/data/actor_input_formats.gd").equal_input(expected.movement.player.air,actual.payload.player.air))
		check("cold performed activity clock exact",true,preload("res://scripts/data/actor_input_formats.gd").equal_input(expected.movement.ground.clock,actual.payload.ground.clock))
		check("cold all actual NPC bodies retained",expected.movement.npcs.keys().size(),actual.payload.npcs.size())
		for id: String in expected.movement.npcs:
			var p: Dictionary = expected.movement.npcs[id]; var q: Dictionary = actual.payload.npcs.get(id,{})
			check("cold current NPC pose/cursor "+id,true,not q.is_empty() and Frame.vector(p.position).distance_to(Frame.vector(q.position)) < 0.0001 and Frame.vector(p.forward).distance_to(Frame.vector(q.forward)) < 0.000001 and p.get("motion",{}) == q.get("motion",{}))
	var actor: Dictionary = core.actors.projection(core.snapshot().session,"player").record
	check("cold current pools unchanged",true,preload("res://scripts/data/actor_input_formats.gd").equal_input(expected.current,core.actors.vital_projection(core.snapshot().session,"player").current))
	check("cold practice unchanged",true,preload("res://scripts/data/actor_input_formats.gd").equal_input(expected.practice,actor.progression.practice))
	check("cold no mechanism sound replay",false,shell.local_audio.voices.keys().any(func(key: String): return key.begins_with("mechanism-")))
	await labelled_capture("lift-cold-"+expected.label,"Cold native lift — "+expected.label+", no replay")
	if expected.has("obstruction"):
		test_obstruction = ceiling_at(preload("res://scripts/save/native_context.gd").unpack(expected.obstruction))
		# The controlled solid is external to SAVE. Keep simulation fenced
		# until the native query space has registered its authored transform.
		await frames(2)
		var probe := PhysicsPointQueryParameters3D.new()
		probe.position = test_obstruction.global_position
		var hits := test_obstruction.get_world_3d().direct_space_state.intersect_point(probe)
		var present := hits.any(func(hit: Dictionary): return hit.collider == test_obstruction)
		check("cold ceiling registered before rider release",true,present)
		if not present:
			core.gates.release(hold[0],"lift-native-observe")
			await return_title()
			return
	core.gates.release(hold[0],"lift-native-observe")
	if shell.windows.top().get("window") != "pause": shell.pause()
	shell.render(); select_control("Resume")
	if is_instance_valid(test_obstruction):
		await frames(10)
		check("cold recreated solid preserves blocked current motion",true,preload("res://scripts/data/actor_input_formats.gd").equal_input(expected.loc.records["placement-00001/record-00304"],owner.snapshot().records["placement-00001/record-00304"]))
		test_obstruction.queue_free(); await frames(2); test_obstruction = null
	var longest := 0.0
	for state: Dictionary in owner._states.values(): longest = maxf(longest,state.motion_definition.get("duration",0.0))
	var moving: bool = owner._states.values().any(func(state: Dictionary): return not state.motion.is_empty())
	await frames(maxi(300,ceili(longest*60.0)+120) if moving else 1)
	if not core.snapshot().ready or not is_instance_valid(owner):
		check("cold remaining-travel observation retains its ordinary session",true,false); return
	var destination: bool = expected.loc.records["placement-00001/record-00304"].open if expected.loc.records["placement-00001/record-00304"].motion.is_empty() else expected.loc.records["placement-00001/record-00304"].motion.to == 1.0
	for chain: Dictionary in expected.loc.motion.chains.values():
		if "placement-00001/record-00304" in chain.members:
			for key: String in chain.members:
				if not expected.loc.records[key].get("motion",{}).is_empty(): destination = expected.loc.records[key].motion.to == 1.0; break
	check("cold remaining travel reaches authored endpoint",destination,owner._states["placement-00001/record-00304"].open)
	check("cold rider reaches saved destination level",true,shell.placement.snapshot().position.y > 32.5 if destination else shell.placement.snapshot().position.y < 28.0)
	await labelled_capture("lift-cold-upper","Cold restored lift reaches upper level")
	retired_motion_provider = owner.motion_provider; retired_packet = shell.ground.mechanisms.previous.duplicate(true)
	await return_title()

func mechanism_probe() -> void:
	if lift_stage == "incompatible":
		await incompatible_native()
		return
	var survey := lift_stage in ["source","mod-review","mod-speed","interaction"]
	start_scenario("survey-1" if survey else ""); await wait_entry()
	if lift_stage in ["source","writer"] and core.snapshot().ready:
		# wait_entry returns on a render frame. A slow first frame can have
		# already delivered several physics intervals to the live actors.
		observations.entry_intervals = shell.ground._sequence
		begin_cost_sample()
		for tick in 24:
			await frames(1)
			if shell.ground._sequence >= 12: break
		finish_cost_sample("remote_source_cost")
		check("first approach input at fixed MOVE interval",12,shell.ground._sequence)
		if shell.ground._sequence != 12: return
	else: await frames(12)
	check("source inspection ordinary entry",true,core.snapshot().ready)
	if not core.snapshot().ready: return
	var a: Node = shell.dungeon_assembly
	observations.lift_source = []
	for record in ["record-00301","record-00304","record-00303"]:
		var b: Dictionary = a._committed.bindings["placement-00001/"+record]
		var shape: CollisionShape3D
		for candidate: CollisionShape3D in a._live.find_children("*","CollisionShape3D",true,false):
			if candidate.get_meta("scoped_record","") == "placement-00001/"+record: shape = candidate; break
		var points: PackedVector3Array = shape.shape.get_faces() if shape.shape is ConcavePolygonShape3D else shape.shape.points
		check("physical source "+record,true,not points.is_empty())
		observations.lift_source.append({"record":b.record,"identity":b.identity,"link":b.get("action_target",""),"bounds":b.bounds,"node":shape.get_parent().get_parent().global_transform,"collision":shape.global_transform,"shape":shape.shape.get_class(),"triangles":points.size()/3,"provenance":b.geometry_provenance,"record_sha256":preload("res://scripts/data/variant_resolution.gd").digest(b.record)})
	if not survey:
		var leg := 0
		observations.route_pools = []
		for waypoint: Vector3 in [Vector3(23.4,0.92,-19.2),Vector3(18.5,7.32,-16),Vector3(3.2,13.72,-11.7),Vector3(25,13.72,-25.6),Vector3(38.8,26.52,-25.6)]:
			var reached := await ordinary_approach(waypoint)
			check("fixture cave approach "+str(waypoint),true,reached)
			if not reached: await return_title(); return
			observations.route_pools.append(core.actors.vital_projection(core.snapshot().session,core.player_actor).current.duplicate())
			# The extended approach and obstruction probes both expose
			# the rider to attacks. Heal before each exposed stair leg.
			if not await prepare_crossing(self,100+2*leg,40): return
			leg += 1
		if not core.snapshot().ready:
			check("living ordinary hall approach",true,false)
			return
	var path := plan(Vector3(43.0,26.52,-27.9),0.3,0.2)
	check("ordinary source control has a walkable approach",true,not path.is_empty())
	observations.lift_approach = path
	if not path.is_empty():
		check("ordinary source control approached through player input",true,await walk_path(path))
		var mechanism: Node = a.mechanism_owner()
		var lever: Dictionary = mechanism._states["placement-00001/record-00301"]
		# Stock Forward climbs the source's raised 0.9 m deck lip. The subsequent
		# 5.6 m lift and upper landing are traversed without climbing or levitation.
		await walk_path([Vector3(42.2,26.52,-27.6)],0.07)
		var board_start: Vector3 = shell.placement.snapshot().position
		aim_at(board_start+Vector3(0,0.64,4)); await frames(2)
		key(KEY_W,true)
		observations.board_modes = []
		observations.board_trace = []
		for tick in 210:
			await host.get_tree().physics_frame
			if not core.snapshot().ready: break
			var mode: String = shell.placement.snapshot().physical.mode
			if mode not in observations.board_modes: observations.board_modes.append(mode)
			if tick % 30 == 0: observations.board_trace.append({"position":shell.placement.snapshot().position,"air":shell.placement.air.airborne,"mode":mode,"support":shell.ground.last.get("mechanism_supported",false)})
			if shell.placement.snapshot().position.y > 27.3 and not shell.placement.air.airborne: break
		key(KEY_W,false); await frames(4)
		await labelled_capture("lift-boarding","Ordinary source platform boarding approach")
		aim_at(lever.node.global_transform*lever.centre); await frames(2)
		await labelled_capture("lift-source","Original source control beside the throne platform")
		check("actual raised source platform boarding through stock input",true,shell.placement.snapshot().position.y > 27.2 and not shell.placement.air.airborne)
		check("bound source preserves actual climbing mode during boarding",true,"climbing" in observations.board_modes or "rappel" in observations.board_modes)
		observations.board_position = shell.placement.snapshot().position
		if not core.snapshot().ready: return
		if lift_stage in ["mod-review","mod-speed"]:
			await mod_course.exercise(self)
			await return_title()
			return
		begin_cost_sample(); await frames(20); finish_cost_sample("idle_source_cost")
		aim_at(lever.node.global_transform*lever.centre); await frames(2)
		observations.lift_target = core.interactions.target()
		var stale: Dictionary = core.interactions.target().get("target",{}).duplicate(true)
		check("control dispatch has no door powers",["mechanism",["inspect","activate"]],[stale.get("category"),stale.get("capabilities")])
		var forged := stale.duplicate(true)
		forged.capabilities.append("open")
		check("forged capability rejected",false,mechanism.target_current(forged))
		var slab: Dictionary = mechanism.target_binding(core.interactions,"placement-00001/record-00304")
		check("linked-only slab can be inspected",["inspect"],slab.get("capabilities"))
		check("linked-only slab cannot receive Info directly",false,mechanism.info_operates("placement-00001/record-00304"))
		await activate_door(KEY_3)
		check("stock Info starts the source lift",["mechanism.moving",1],[core.interactions.last_result.get("notice_key"),mechanism.chains.size()])
		var info_hold: int = core.gates.acquire("lift-info-busy",core.snapshot().session,["simulation"])
		var draws: int = core.randomness.snapshot().sources.combat.logical_count
		var timestamp: int = core.calendar.query().timestamp
		var query_started := Time.get_ticks_usec()
		for index in 1000: mechanism.projection(lever.key)
		observations.full_composition_queries = {"count":1000,"elapsed_usec":Time.get_ticks_usec()-query_started,"placements":a._committed.occurrences.size(),"bindings":a._committed.bindings.size(),"mechanisms":mechanism._states.size(),"npcs":core.enemies.placement._bodies.size(),"prepare_usec":observations.prepare_usec}
		check("second Info on moving lever is busy","mechanism.busy",core.interactions.activate().get("notice_key"))
		check("Info consumes no gameplay roll independently of NPC time",draws,core.randomness.snapshot().sources.combat.logical_count)
		check("Info advances no calendar time",timestamp,core.calendar.query().timestamp)
		core.gates.release(info_hold,"lift-info-busy")
		var started: bool = ["record-00301","record-00304","record-00303"].all(func(id: String): return not mechanism._states["placement-00001/"+id].motion.is_empty())
		check("all required source nodes start at activation",true,started)
		if not started:
			observations.activation_failure = {"result":core.interactions.last_result.duplicate(true),"target":core.interactions.target(),"paths":mechanism.paths.duplicate(true),"links":mechanism._states.keys().filter(func(k: String): return not mechanism._states[k].motion_definition.is_empty()).map(func(k: String): return {"key":k,"link":mechanism._states[k].link}),"ground":shell.ground.reason,"climb":shell.ground.climbing.state.duplicate(true),"gates":core.gates._holds.duplicate(true)}
			await return_title(); return
		check("new moving source invalidates stationary climb support immediately",false,a.climb_surface(a._committed.ticket,{"collider":mechanism._states["placement-00001/record-00304"].body,"shape":0}).ok)
		check("stale direct delivery rejects",false,mechanism.activate(core.interactions,stale,"grab").ok)
		var relative: Vector3 = shell.ground.mechanisms.attachment.get("local_point",Vector3.ZERO)
		key(KEY_S,true); await frames(4); key(KEY_S,false); await frames(4)
		check("actual voluntary walk remains relative to rising source",true,shell.ground.mechanisms.attachment.get("local_point",Vector3.ZERO).distance_to(relative) > 0.03)
		await frames(65)
		check("short control completes while translations remain busy",true,lever.motion.is_empty() and not mechanism._states["placement-00001/record-00304"].motion.is_empty())
		aim_at(lever.node.global_transform*lever.centre); await frames(2)
		await activate_door(KEY_1)
		check("Steal also reaches the busy chain","mechanism.busy",core.interactions.last_result.get("notice_key"))
		await activate_door()
		observations.busy_activation = {"result":core.interactions.last_result.duplicate(true),"target":core.interactions.target()}
		check("actual stock input reports chain-wide busy after control endpoint","mechanism.busy",core.interactions.last_result.get("notice_key"))
		check("chain-wide busy input does not reverse or queue",1.0,mechanism._states["placement-00001/record-00304"].motion.to)
		if lift_stage == "interaction":
			await return_title()
			return
		riding_probe = true; shell.ground.committed.connect(observe_lift)
		begin_cost_sample()
		var running: int = core.actors.projection(core.snapshot().session,"player").record.progression.practice.running
		key(KEY_SHIFT,true); await frames(35); key(KEY_SHIFT,false)
		riding_probe = false; shell.ground.committed.disconnect(observe_lift)
		finish_cost_sample("active_source_cost")
		if not active_physics_usec.is_empty():
			active_physics_usec.sort(); observations.active_physics_usec = {"count":active_physics_usec.size(),"median":active_physics_usec[active_physics_usec.size()/2],"maximum":active_physics_usec[-1],"scope":"complete PH physics including current source population and independent fixture observers; no acceptance budget"}
		check("passive real lift carriage occurred",true,passive_frames > 0)
		check("held Run during passive carriage supplies no Running practice",running,core.actors.projection(core.snapshot().session,"player").record.progression.practice.running)
		if lift_stage == "writer":
			var plate: Dictionary = mechanism._states["placement-00001/record-00304"]
			if plate.blocked:
				# Draw an approaching flyer away from the west lip via the
				# same clear strip the player uses to reach the upper exit.
				observations.ordinary_wait = mechanism.motion_provider.obstruction.duplicate(true)
				await walk_path([Vector3(43.2,29,-26.7),Vector3(44,29,-26.7)],0.08)
				for tick in 90:
					if not plate.blocked: break
					await frames(1)
			if not await wait_for_attack("mid"): return
			var ready: bool = not plate.blocked and not plate.motion.is_empty()
			check("rate probe starts during clear moving travel",true,ready)
			if not ready: await return_title(); return
		shell.pause(); await frames(2)
		observations.mid_rider = {"player":shell.placement.snapshot(),"attachment":shell.ground.mechanisms.attachment.duplicate(true),"mechanisms":mechanism.snapshot(),"validation":a.mechanism_native_owner().save_validate(mechanism.snapshot())}
		if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
		var identity := await save_named("Lift mid-travel")
		retain_save(identity,"mid-travel")
		observations.mid_save = identity
		check("ordinary stock mid-travel rider save",true,not identity.is_empty())
		var frozen: Dictionary = mechanism.snapshot()
		var held_position: Vector3 = shell.placement.snapshot().position
		shell.focus_changed(false); await frames(8); shell.focus_changed(true); await frames(2)
		check("pause/focus freeze all source progress",true,preload("res://scripts/data/actor_input_formats.gd").equal_input(frozen,mechanism.snapshot()))
		check("focus return preserves independent pause",true,not core.gates.simulation() and shell.placement.snapshot().position == held_position)
		check("moving source blocks actual rest admission","blocked",core.rest.query("timed").get("kind"))
		await preflight_rejections()
		await physical_course.source_guards(self)
		if lift_stage == "source":
			if not await off_platform_and_return(identity): return
			mechanism = a.mechanism_owner(); lever = mechanism._states["placement-00001/record-00301"]
		await physical_course.query_boundaries(self)
		await physical_course.eligible_rate(self)
		await lost_acknowledgement()
		await physical_course.occupancy(self)
		await blocked_rider()
		await detached_rider()
		shell.pause(); await frames(2)
		if shell.save_picker != null and shell.save_picker.active(): shell.save_picker.back()
		shell.render(); select_control("Resume"); await frames(300)
		check("source platform reaches physical upper endpoint",true,mechanism._states["placement-00001/record-00304"].open)
		check("actual player carried to upper landing height",true,shell.placement.snapshot().position.y > 32.5)
		check("settled source exposes its new current stationary climb identity",true,a.climb_surface(a._committed.ticket,{"collider":mechanism._states["placement-00001/record-00304"].body,"shape":0}).ok)
		observations.lift_motion = {"lever":lever.motion.duplicate(true),"platform":mechanism._states["placement-00001/record-00304"].motion.duplicate(true),"reason":shell.ground.reason,"provider":mechanism.motion_provider.obstruction.duplicate(true)}
		await labelled_capture("lift-activated","Source lift after stock Activate")
		await landing_geometry()
		aim_at(Vector3(46,33.4,-25.6)); await frames(2)
		await labelled_capture("lift-upper-east","Raised throne and actual upper exit")
		# The point-ray grid cannot cross the 12.5 cm deck-to-landing gap.
		# Actual capsule movement can bridge it; approach beside the throne.
		var exit := [Vector3(42.2,33.01,-26.7),Vector3(43.2,33.01,-26.7),Vector3(44.1,33.01,-26.7),Vector3(45.0,32.92,-26.7),Vector3(46.0,32.92,-26.7)]
		check("actual upper landing exit route",true,await walk_path(exit,0.08))
		check("upper landing exit requires no climbing/levitation",true,not shell.ground.climbing.active() and not shell.placement.air.airborne)
		check("completed source chain work is released",true,mechanism.chains.is_empty() and shell.ground.mechanisms.pending_commit.is_empty())
		if lift_stage == "writer" and not await wait_for_attack("upper"): return
		var endpoint_identity := await save_named("Lift upper landing")
		retain_save(endpoint_identity,"upper-endpoint")
		check("stock endpoint save commits with idle source provider",true,not endpoint_identity.is_empty())
		if lift_stage == "source": await physical_course.modes(self,identity)
	await return_title()

func landing_geometry() -> void:
	var a: Node = shell.dungeon_assembly
	var region := AABB(Vector3(40,31,-30),Vector3(10,6,12))
	observations.landing_surfaces = []
	for collision: CollisionShape3D in a._live.find_children("*","CollisionShape3D",true,false):
		var key: String = collision.get_meta("scoped_record","")
		if not a._committed.bindings.has(key) or not a._committed.bindings[key].get("bounds",AABB()).intersects(region) or not collision.shape is ConcavePolygonShape3D: continue
		var faces: PackedVector3Array = collision.shape.get_faces()
		for index in range(0,faces.size(),3):
			var p: Vector3 = collision.global_transform*faces[index]; var q: Vector3 = collision.global_transform*faces[index+1]; var r: Vector3 = collision.global_transform*faces[index+2]
			if (r-p).cross(q-p).normalized().y < 0.7: continue
			var bounds := AABB(p,Vector3.ZERO).expand(q).expand(r)
			if not bounds.grow(0.001).intersects(region): continue
			observations.landing_surfaces.append({"key":key,"a":[p.x,p.y,p.z],"b":[q.x,q.y,q.z],"c":[r.x,r.y,r.z]})

func preflight_rejections() -> void:
	var owner: Node = shell.dungeon_assembly.mechanism_owner()
	var native: RefCounted = shell.dungeon_assembly.mechanism_native_owner()
	var original: Dictionary = owner.snapshot()
	var before: Vector3 = shell.placement.snapshot().position
	for fault in ["missing","progress","clock","definition","completed-prefix","direction"]:
		var bad: Dictionary = original.duplicate(true)
		var key := "placement-00001/record-00304"
		match fault:
			"missing": bad.records.erase(key)
			"progress": bad.records[key].motion.elapsed = 1000.0
			"clock": bad.records[key].motion.elapsed += 0.25
			"definition": bad.records[key].definition = "changed"
			"completed-prefix": bad.records["placement-00001/record-00301"].open = false
			"direction":
				bad.records["placement-00001/record-00303"].open = true
				bad.records["placement-00001/record-00303"].motion.from = 1.0; bad.records["placement-00001/record-00303"].motion.to = 0.0
		check("native rejects incompatible "+fault,false,native.save_validate(bad).ok)
	check("valid current source preflight",true,native.save_validate(original).ok)
	var projection: Dictionary = native.source_geometry(original)
	var duration: float = projection.geometry["placement-00001/record-00304"].motion.duration
	projection.geometry["placement-00001/record-00304"].motion.duration += 1.0
	check("native geometry projection cannot mutate LOC's validated cache",duration,native.source_geometry(original).geometry["placement-00001/record-00304"].motion.duration)
	var current: Dictionary = shell.placement.persistence.capture_records(core.provider,core.snapshot().session)
	check("current movement is available for native support joins",true,current.ok)
	if current.ok:
		for fault in ["support","missing-attachment","relative","sequence","policy","velocity","direction"]:
			var changed: Dictionary = current.payload.duplicate(true)
			match fault:
				"support": changed.ground.source_mechanism.attachment.key = "absent/source"
				"missing-attachment": changed.ground.source_mechanism.attachment.clear()
				"relative": changed.ground.source_mechanism.attachment.local_point[0] += 1.0
				"sequence": changed.ground.source_mechanism.sequence += 1
				"policy": changed.ground.source_mechanism.policy.compression_metres = 0.005
				"velocity": changed.ground.source_mechanism.attachment.velocity = [1.0,0.0,0.0]
				"direction": changed.ground.source_mechanism.attachment.velocity = [0.0,-1.0,0.0]; changed.ground.source_mechanism.attachment.linear = [0.0,-1.0,0.0]
			check("native rejects corrupt source join "+fault,false,preload("res://scripts/move/source_support_native.gd").validate_links(shell.placement,{"base/movement":changed,"base/mechanisms":original}).ok)
	var provider: RefCounted = owner.motion_provider
	var source: Dictionary = owner._states["placement-00001/record-00304"]
	var admitted: Shape3D = source.collision.shape
	var checkpoint: Dictionary = provider.mechanism_checkpoint()
	source.collision.shape = admitted.duplicate(true)
	check("replaced mesh invalidates cached source query attestation",false,provider.mechanism_checkpoint_current(checkpoint))
	check("unattested collision replacement gates native capture",false,preload("res://scripts/move/source_support_native.gd").capture(shell.placement,shell.ground).ok)
	source.collision.shape = admitted
	check("restoring exact admitted mesh recovers the current checkpoint",true,provider.mechanism_checkpoint_current(checkpoint))
	for fault in ["local-transform","solid-layer"]:
		var old_transform: Transform3D = source.collision.transform; var old_layer: int = source.body.collision_layer
		if fault == "local-transform": source.collision.position.x += 0.05
		else: source.body.collision_layer = 2
		check("changed collision binding rejects "+fault,false,provider.mechanism_checkpoint_current(checkpoint))
		source.collision.transform = old_transform; source.body.collision_layer = old_layer
	check("exact collision binding recovery retains the original checkpoint",true,provider.mechanism_checkpoint_current(checkpoint))
	check("rejected preflights preserve outgoing lift and rider",true,before == shell.placement.snapshot().position and preload("res://scripts/data/actor_input_formats.gd").equal_input(original,owner.snapshot()))
