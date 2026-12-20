extends "res://tests/ph_back_room_cases.gd"
## Direct marker at the border slope. All enemies, geometry and doors stay stock.
const FOOT := Vector3(32.6,12.8,3.2)
const ROUTE := [Vector2(22.4,3.2),Vector2(22.4,16),Vector2(16,16),Vector2(16,3.2),Vector2(9.6,3.2)]
const YAW := [-90.0,180.0,-90.0,0.0,-90.0,180.0]
var bear := ""
var details := false
var leg := -1
var ticks := []
var trace := []
var peak := 0

func arrival_marker() -> Array: return [FOOT,Vector3.LEFT]

func ready_pair() -> bool:
	var receipt: Dictionary = shell.placement._receipts[shell.placement._state.handoff_id]
	var exact: bool = receipt.kind == "exact" and receipt.anchor.distance_to(FOOT) < 0.001 and Engine.physics_ticks_per_second == 60
	check("60 Hz at the foot of the west slope",true,exact)
	var bodies: Dictionary = core.enemies.placement._bodies
	var expected := enabled_population_count()
	check("complete stock population",expected,bodies.size())
	if not exact or expected != bodies.size(): return false
	observations.residents = {}
	for s: Dictionary in core.world.population.state.sources.values():
		if s.status != "assigned": continue
		observations.residents[s.actor] = [s.archetype,str(bodies[s.actor].node.global_position)]
		if s.identity.placement == "placement-00003" and s.identity.record == "record-00025" and s.archetype == "dungeon-grizzly-bear":
			bear = s.actor
	var door: Dictionary = play_doors._states.get("placement-00003/record-00051",{})
	check("stock grizzly and closed closet",true,not bear.is_empty() and not door.is_empty() and not door.open)
	observations.bear = bear
	return exact and not bear.is_empty() and not door.is_empty() and not door.open

func turn(next: int) -> void:
	if leg >= 0: key(KEY_W,false)
	leg = next
	shell.view.place_facing(scope,{"version":1,"yaw":YAW[leg],"pitch":0.0})
	if leg < ROUTE.size(): key(KEY_W,true)

func record_step(elapsed: int) -> void:
	var pos: Vector3 = shell.placement._actor.global_position
	var pursuit := []
	var actor_results: Dictionary = core.movement._result.get("actors",{})
	var state := []
	for actor: String in actor_results:
		var target: String = core.sensing._targets.get(actor,"")
		var track: Dictionary = core.sensing._tracks.get(actor,{}).get(target,{})
		if int(track.get("remaining",0)) > 0 and not track.get("destination",{}).is_empty(): pursuit.append(actor)
		state.append([actor,target,actor_results[actor].get("kind",""),core.enemies.placement._bodies[actor].node.global_position])
	peak = maxi(peak,pursuit.size())
	var tick_sample := {"leg":leg,"player":pos,"usec":elapsed,"phases":shell.update_costs.duplicate(),"active":pursuit,"scheduled":actor_results.size()}
	if details:
		tick_sample.movement = core.movement.update_measurements.duplicate(true)
		tick_sample.motion = core.enemies.placement.motion_costs.duplicate(true)
		tick_sample.spells = core.enemy_spells.update_measurements.duplicate(true)
		tick_sample.relevance = core.sensing.relevance.diagnostics.duplicate()
	ticks.append(tick_sample)
	trace.append(JSON.stringify([leg,pos,pursuit,state]).sha256_text())

const Timing = preload("res://tests/ph_concealment_performance.gd")
var timing: RefCounted
var dwell := 0

func next_leg() -> bool:
	var point: Vector3 = shell.placement._actor.global_position
	if leg == ROUTE.size():
		dwell += 1
		if dwell == 90: return false
	elif Vector2(point.x,point.z).distance_to(ROUTE[leg]) < 0.16: turn(leg+1)
	if ticks.size() > 50 and leg < ROUTE.size() and point.distance_to(ticks[-51].player) < 0.03: return false
	return ticks.size() < 1020 and core.snapshot().status != "dead" and core.gates.simulation()

func begin_step(delta: float) -> void:
	if not timing.collecting: return
	core.enemies.placement.motion_costs.clear()
	timing.begin_physics(delta)

func end_step(_delta: float) -> void:
	if not timing.collecting: return
	record_step(Time.get_ticks_usec()-timing.physics_start)
	if not next_leg():
		timing.collecting = false
		host.set_physics_process(false)
		play_doors.set_physics_process(false)

func drawn() -> void:
	if not timing.collecting: return
	timing.draw()
	if not timing.frames.is_empty(): timing.frames.back().tick = ticks.size()

func natural_frames() -> void:
	timing = Timing.new()
	timing.h = self
	var world: Viewport = host.controller.providers.view_composition.world
	timing.viewports = [host.get_viewport(),world]
	for viewport: Viewport in timing.viewports:
		RenderingServer.viewport_set_measure_render_time(viewport.get_viewport_rid(),true)
	var first := Timing.Probe.new()
	var last := Timing.Probe.new()
	first.process_priority = -10000; first.process_physics_priority = -10000
	last.process_priority = 10000; last.process_physics_priority = 10000
	first.physics_callback = begin_step; last.physics_callback = end_step
	first.process_callback = timing.begin_process; last.process_callback = timing.end_process
	host.add_child(first); host.add_child(last)
	RenderingServer.frame_post_draw.connect(drawn)
	await frames(10)
	turn(0)
	timing.collecting = true
	play_doors.set_physics_process(true)
	host.set_physics_process(true)
	var until := Time.get_ticks_msec()+45000
	while timing.collecting and Time.get_ticks_msec() < until: await host.get_tree().process_frame
	timing.collecting = false
	host.set_physics_process(false)
	play_doors.set_physics_process(false)
	RenderingServer.frame_post_draw.disconnect(drawn)
	first.free(); last.free()
	for viewport: Viewport in timing.viewports:
		RenderingServer.viewport_set_measure_render_time(viewport.get_viewport_rid(),false)
	write(sandbox.path_join("draws.json"),JSON.stringify(timing.frames))
	observations.display = [RenderingServer.get_video_adapter_name(),str(host.get_window().size),Engine.max_fps,DisplayServer.window_get_vsync_mode()]
	timing.h = null
	timing = null

func controlled_steps() -> void:
	var previous := 0
	turn(0)
	while core.gates.simulation() and core.snapshot().status != "dead":
		core.enemies.placement.motion_costs.clear()
		await tick(1,STEP)
		var total: int = observations.update_compute.total_usec
		record_step(total-previous)
		previous = total
		if not next_leg(): break

func encounter() -> void:
	details = host.fixture.ai_details
	core.movement.measure_updates = details
	core.enemy_spells.measure_updates = details
	core.enemies.placement.measure_motion = details
	if shell._focus_hold != 0: shell.focus_changed(true)
	if host.fixture.get("profile_functions",false):
		check("function profiler has active debugger",true,EngineDebugger.is_active())
		EngineDebugger.send_message("rat-profile:begin",[])
		EngineDebugger.profiler_enable("servers",true,[512,true])
	if DisplayServer.get_name() == "headless": await controlled_steps()
	else: await natural_frames()
	if host.fixture.get("profile_functions",false):
		EngineDebugger.profiler_enable("servers",false)
		EngineDebugger.send_message("rat-profile:end",[])
	if leg < ROUTE.size(): key(KEY_W,false)
	core.movement.measure_updates = false
	core.enemy_spells.measure_updates = false
	core.enemies.placement.measure_motion = false
	observations.approach = {"leg":leg,"steps":ticks.size(),"peak":peak,"end":str(shell.placement._actor.global_position),"rng":core.randomness.snapshot().sources}
	write(sandbox.path_join("stairs.json"),JSON.stringify(ticks))
	write(sandbox.path_join("stairs-trace.json"),JSON.stringify(trace))
	check("climbed to the closet landing",true,leg == ROUTE.size() and dwell == 90 and shell.placement._actor.global_position.y > 32.5)
	check("grizzly joins several pursuers",true,peak >= 5 and ticks.any(func(tick_sample: Dictionary): return bear in tick_sample.active))
	if details:
		var searches := []
		for tick_sample: Dictionary in ticks:
			for actor: String in tick_sample.motion:
				var measured: Dictionary = tick_sample.motion[actor]
				if observations.residents[actor][0] == "dungeon-bat" and measured.searches > 0:
					searches.append(measured.candidates)
		observations.flight_candidates = searches
		check("includes repeated blocked bat searches",true,searches.size() > 1)
		check("stock flight avoids the height by yaw grid",true,searches.all(func(count: int): return count > 0 and count <= 19))
	if DisplayServer.get_name() != "headless": await capture(host,"closet")
	if leg == ROUTE.size() and dwell == 90: await open_closet()

## Separate controlled continuation. Open through LOC after the measured climb,
## leaving the grizzly, its acquired target and the player in place.
func open_closet() -> void:
	var door: Dictionary = play_doors._states["placement-00003/record-00051"]
	var centre: Vector3 = door.node.global_transform*door.centre
	var body: Dictionary = core.enemies.placement._bodies[bear]
	var surface: Dictionary = core.movement.profile(bear).value.surface
	var opened: bool = not door.open and play_doors._begin(door).ok
	check("closet begins opening",true,opened)
	if not opened: return
	var path := []
	var valid := true
	var first_clear := 0
	var start: Vector3 = body.node.global_position
	var side := signf(start.x-centre.x)
	var worst_overshoot := 0.0
	var previous := start
	var travelled := 0.0
	var costs := []
	core.movement.measure_updates = details
	core.enemies.placement.measure_motion = details
	for i in 180:
		if details: core.enemies.placement.motion_costs.clear()
		await tick(1,STEP)
		var position: Vector3 = body.node.global_position
		valid = valid and body.motor.contact_volume_clear(body.node.get_world_3d().direct_space_state,body.motor._shape.shape,position,surface)
		var movement: Dictionary = core.movement._states.get(bear,{})
		if first_clear == 0:
			worst_overshoot = maxf(worst_overshoot,(centre.x-position.x)*side)
			travelled += previous.distance_to(position)
			previous = position
			path.append([position,movement.get("result",{}).get("kind",""),movement.get("route") if movement.get("has_route",false) else null])
			if details:
				var expense: Dictionary = core.enemies.placement.motion_costs.get(bear,{})
				costs.append([core.movement.update_measurements.get(bear,{}).get("usec",0),expense.get("segments",0),expense.get("searches",0)])
			if position.z < centre.z-0.45: first_clear = i+1
		if first_clear > 0 and door.open and door.motion.is_empty(): break
	core.movement.measure_updates = false
	core.enemies.placement.measure_motion = false
	observations.closet = {"centre":centre,"start":start,"path":path,"end":body.node.global_position,"crossed":first_clear > 0,
		"steps":first_clear,"overshoot":worst_overshoot,"metres":travelled,"usec_segments_searches":costs}
	check("closet settles open",true,door.open and door.motion.is_empty())
	check("grizzly clears the open frame at the landing",true,first_clear > 0)
	var slack: float = door.box.size.x*0.5-body.motor._shape.shape.radius
	check("grizzly never passes the opposite jamb before clearing the door",true,worst_overshoot <= slack)
	if details:
		check("alignment needs only the committed step",true,not costs.is_empty() and costs.all(func(row: Array): return row[1] == 1 and row[2] == 0))
	check("grizzly keeps a valid capsule",true,valid)
	if first_clear > 0 and DisplayServer.get_name() != "headless": await capture(host,"closet-open")
