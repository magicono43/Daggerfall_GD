extends "res://tests/ph_rat_kiting_cases.gd"
## Natural engine physics/render scheduling. No per-tick state serialization or
## forced one-update-per-draw pacing in the measured interval.
var driver: Node
var tail: Node
var collecting := false
var frame_samples := []
var physics_samples := []
var last_draw := 0
var last_physics := 0
var physics_start := 0
var process_start := 0
var process_usec := 0
var last_player := Vector3.ZERO
var total_travel := 0.0
var viewports := []
var _frame_fixture := {}
var last_forward := {}
var observed_bodies := {}
func measured_seconds() -> float: return 12.0
func warm_seconds() -> float: return 3.0
func minimum_frames() -> int: return 100
func check_course_travel() -> void:
	check("natural course has actual running travel",true,total_travel > 20)
class Probe extends Node:
	var process_callback: Callable
	var physics_callback: Callable
	func _process(delta: float) -> void:
		if process_callback.is_valid(): process_callback.call(delta)
	func _physics_process(delta: float) -> void:
		if physics_callback.is_valid(): physics_callback.call(delta)

func before_population_prepare(fixture: Dictionary) -> bool:
	_frame_fixture = fixture
	return super.before_population_prepare(fixture)
func population_checks() -> void:
	var count := baseline_population_count()-(1 if stage == "frames-one" else 0)
	check("natural course retains other residents",count,core.enemies._actors.size())
	check("natural course retains actual bodies",count,core.enemies.placement._bodies.size())
	check("construction work released",{},core.enemies._operations)
func population_gameplay() -> void:
	if stage == "kiting-crowd":
		await super.population_gameplay(); return
	var scope: String = core.snapshot().session
	if _frame_fixture.get("production_frame_pacing",false): check("natural course retains the stock uncapped engine setting",0,Engine.max_fps)
	for record: String in tracked_records():
		var source: Dictionary = core.world.population.state.sources.values().filter(func(s: Dictionary): return s.identity.placement == "placement-00001" and s.identity.record == record)[0]
		if source.status == "assigned": rats.append(source.actor)
	for actor: String in rats: observed_bodies[actor] = core.enemies.placement._bodies[actor].node
	circle_centre = Vector3(34.3,0,-7.0)
	key(KEY_CTRL,true); await tick(1,1.0/60.0); key(KEY_CTRL,false); await tick(2,1.0/60.0)
	check("counter can be enabled through application setting",true,host.apply_fps_setting(true).ok)
	shell.enemy_visuals.measure_process = true
	core.movement.measure_updates = _frame_fixture.get("ai_details",false); core.enemy_spells.measure_updates = _frame_fixture.get("ai_details",false)
	shell.enemy_visuals.enabled = not _frame_fixture.get("hide_enemy_sprites",false)
	var composition: Node = host.controller.providers.view_composition
	if _frame_fixture.get("skip_world_draw",false):
		composition.world.disable_3d = true; composition.sky.disable_3d = true
	viewports = [host.get_viewport(),composition.world,composition.sky,composition.world_only,composition.processed]
	for view: Viewport in viewports:
		if view != null: RenderingServer.viewport_set_measure_render_time(view.get_viewport_rid(),true)
	driver = Probe.new(); tail = Probe.new()
	driver.process_priority = -10000; driver.process_physics_priority = -10000
	tail.process_priority = 10000; tail.process_physics_priority = 10000
	driver.process_callback = drive; driver.physics_callback = begin_physics
	tail.process_callback = end_process; tail.physics_callback = end_physics
	host.add_child(driver); host.add_child(tail)
	RenderingServer.frame_post_draw.connect(observe_draw)
	last_player = shell.placement.snapshot().position
	var activity_observer := func(event: Dictionary):
		if collecting and event.actor == core.player_actor: activity_commits += 1
	core.actors.activity_committed.connect(activity_observer)
	key(KEY_SHIFT,true)
	host.set_physics_process(true)
	# Warm the normal engine scheduler/render pipelines, without traces.
	await host.get_tree().create_timer(warm_seconds()).timeout
	collecting = true; last_draw = 0; last_physics = Engine.get_physics_frames()
	last_player = shell.placement.snapshot().position
	if profile_functions:
		EngineDebugger.send_message("rat-profile:begin",[])
		# Keep the full script inventory. Native child signatures can overflow
		# the debugger queue; each script method still measures its native work.
		EngineDebugger.profiler_enable("servers",true,[2048,false])
	await host.get_tree().create_timer(measured_seconds()).timeout
	collecting = false; host.set_physics_process(false)
	core.actors.activity_committed.disconnect(activity_observer)
	core.movement.measure_updates = false; core.enemy_spells.measure_updates = false
	observations.natural_state = {"message":shell.message,"simulation":core.gates.simulation(),"player_recovery":Vectors.encode(shell._player_recovery_packet),"attack_recovery":Vectors.encode(shell._attack_recovery_packet)}
	if is_instance_valid(shell.placement._actor):
		var body: CharacterBody3D = shell.placement._actor
		observations.natural_state.player_position = str(body.global_position)
		var query := PhysicsShapeQueryParameters3D.new(); query.shape = shell.placement._shape.shape; query.transform = body.global_transform; query.exclude = [body.get_rid()]; query.margin = 0
		var space := body.get_world_3d().direct_space_state
		observations.natural_state.contacts = str(space.collide_shape(query,16))
		observations.natural_state.overlaps = []
		for hit: Dictionary in space.intersect_shape(query,16): observations.natural_state.overlaps.append({"record":shell.dungeon_assembly._hit_record(hit.collider,hit.shape),"type":hit.collider.get_class()})
		var margin: float = shell.ground.profile.surface.motion_margin
		observations.natural_state.margin = margin
		observations.natural_state.current_occupancy_clear = shell.placement._current_actor_volume(query.shape,body.position,margin)
		observations.natural_state.static_volume_clear = shell.placement._volume(space,query.shape,body.position,{"margin":margin})
		query.margin = margin
		observations.natural_state.margin_contacts = str(space.collide_shape(query,16))
		observations.natural_state.margin_overlaps = []
		for hit: Dictionary in space.intersect_shape(query,16): observations.natural_state.margin_overlaps.append({"record":shell.dungeon_assembly._hit_record(hit.collider,hit.shape),"type":hit.collider.get_class()})
	observations.world_render = preload("res://tests/world_render_probe.gd").snapshot(host,viewports)
	write(sandbox.path_join("world-render.json"),JSON.stringify(observations.world_render,"\t"))
	if _frame_fixture.get("compare_world_rendering",false):
		observations.world_equivalence = await preload("res://tests/world_render_probe.gd").compare(host,host.controller.providers.view_composition,driver,shell.enemy_visuals,sandbox)
		check("held real world matches the former atlas shaders",true,observations.world_equivalence.ok)
	if profile_functions:
		EngineDebugger.profiler_enable("servers",false)
		EngineDebugger.send_message("rat-profile:end",[])
	RenderingServer.frame_post_draw.disconnect(observe_draw)
	driver.free(); tail.free()
	for code: Key in [KEY_SHIFT,KEY_D,KEY_W,KEY_S]: key(code,false)
	for view: Viewport in viewports:
		if view != null: RenderingServer.viewport_set_measure_render_time(view.get_viewport_rid(),false)
	viewports.clear()
	shell.enemy_visuals.measure_process = false
	observations.natural_frames = {"frames":frame_samples,"physics":physics_samples,"travel":total_travel,"rats":rats,"physics_hz":Engine.physics_ticks_per_second,"max_fps":Engine.max_fps,"vsync":DisplayServer.window_get_vsync_mode(),"profile":profile_functions,"hidden":not shell.enemy_visuals.enabled}
	observations.natural_frames.skip_world_draw = _frame_fixture.get("skip_world_draw",false)
	observations.natural_frames.activity_commits = activity_commits
	write(sandbox.path_join("natural-frames.json"),JSON.stringify(observations.natural_frames))
	var bodies_current: bool = is_instance_valid(shell.placement._actor) and rats.all(func(actor: String): return is_instance_valid(observed_bodies[actor]) and core.enemies.placement._bodies.get(actor,{}).get("node") == observed_bodies[actor])
	check("timing observers retain the same actual MOVE bodies",true,bodies_current)
	if not bodies_current: return
	check("lightweight pursuit observations agree with owner projection",true,rats.all(func(actor: String):
		var projection: Dictionary = core.sensing.projection(scope,actor)
		return projection.ok and raw_pursuit(actor) == not projection.destination.is_empty()))
	check("natural course samples rendered frames",true,frame_samples.size() > minimum_frames())
	check("natural course samples physics updates",true,physics_samples.size() > 300)
	check_course_travel()
	check("natural course has both actual pursuers",true,rats.all(func(actor: String): return physics_samples.filter(func(s: Dictionary): return s.pursuing.has(actor)).size() > 300))
	check("natural course leaves no recovery hold",true,core.gates.simulation() and shell._attack_recovery_packet.is_empty() and shell._player_recovery_packet.is_empty())
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		host.get_viewport().get_texture().get_image().save_png(sandbox.path_join("natural-rat-room.png"))
func drive(_delta: float) -> void:
	process_start = Time.get_ticks_usec()
	if shell._focus_hold != 0: shell.focus_changed(true)
	if not core.snapshot().ready or not core.gates.simulation(): return
	var delta: Vector3 = circle_centre-shell.placement._actor.global_position; delta.y = 0
	var yaw := rad_to_deg(atan2(delta.x,-delta.z))
	var look := InputEventMouseMotion.new(); look.position = host.get_viewport_rect().get_center()
	look.relative = Vector2(wrapf(yaw-shell.view.facing.x,-180,180)/float(shell.view._response.mouse_x),0)
	host.get_viewport().push_input(look)
	key(KEY_D,true); key(KEY_W,delta.length() > 4.2); key(KEY_S,delta.length() < 3.8)
func begin_physics(_delta: float) -> void: physics_start = Time.get_ticks_usec()
func end_process(_delta: float) -> void: process_usec = Time.get_ticks_usec()-process_start
func end_physics(_delta: float) -> void:
	if not collecting: return
	if not is_instance_valid(shell.placement._actor) or not rats.all(func(actor: String): return is_instance_valid(observed_bodies[actor])): return
	var observer_start := Time.get_ticks_usec()
	var elapsed := Time.get_ticks_usec()-physics_start
	var player: Vector3 = shell.placement._actor.global_position
	total_travel += player.distance_to(last_player); last_player = player
	var pursuing := []; var positions := []; var tactics := {}
	var heading_steps := {}
	for actor: String in rats:
		var body: CharacterBody3D = observed_bodies[actor]
		var forward: Vector3 = -body.global_basis.z
		positions.append(body.global_position)
		heading_steps[actor] = rad_to_deg(Vector3(last_forward.get(actor,forward)).angle_to(forward))
		last_forward[actor] = forward
		if raw_pursuit(actor): pursuing.append(actor)
		tactics[actor] = core.movement._result.get("actors",{}).get(actor,{}).get("tactic","")
	var scheduled: Array = core.sensing.relevance.scheduled(core.snapshot().session,core._calendar_current)
	var sample := {"usec":elapsed,"phases":shell.update_costs.duplicate(),"pursuing":pursuing,"heading_steps":heading_steps,"separation":positions[0].distance_to(positions[1]) if positions.size() == 2 else -1,"tactics":tactics,"scheduled":scheduled.size(),"observer_usec":Time.get_ticks_usec()-observer_start}
	if _frame_fixture.get("ai_details",false):
		sample.ai = {"scheduled":scheduled,"relevance":core.sensing.relevance.diagnostics.duplicate(),"movement":core.movement.update_measurements.duplicate(true),"spellcasting":core.enemy_spells.update_measurements.duplicate(true),"pursuing":[]}
		for actor: String in scheduled:
			if raw_pursuit(actor): sample.ai.pursuing.append(actor)
	physics_samples.append(sample)
func raw_pursuit(actor: String) -> bool:
	var target: String = core.sensing._targets.get(actor,"")
	var track: Dictionary = core.sensing._tracks.get(actor,{}).get(target,{})
	return int(track.get("remaining",0)) > 0 and not track.get("destination",{}).is_empty()
func observe_draw() -> void:
	if not collecting: return
	var now := Time.get_ticks_usec(); var physics := Engine.get_physics_frames()
	var gpu := {}; var cpu := {}
	var directions := {}
	for actor: String in rats: directions[actor] = shell.enemy_visuals.instances.get(actor,{}).get("direction",-1)
	for view: Viewport in viewports:
		if view == null: continue
		var active: bool = not view is SubViewport or view.render_target_update_mode != SubViewport.UPDATE_DISABLED
		gpu[str(view.name)] = RenderingServer.viewport_get_measured_render_time_gpu(view.get_viewport_rid()) if active else 0.0
		cpu[str(view.name)] = RenderingServer.viewport_get_measured_render_time_cpu(view.get_viewport_rid()) if active else 0.0
	if last_draw > 0: frame_samples.append({"usec":now-last_draw,"physics_steps":physics-last_physics,"directions":directions,"script_process_usec":process_usec,"process_monitor":Performance.get_monitor(Performance.TIME_PROCESS),"physics_monitor":Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS),"fps":Engine.get_frames_per_second(),"visuals":shell.enemy_visuals.process_costs.duplicate(),"viewport_gpu":gpu,"viewport_cpu":cpu})
	last_draw = now; last_physics = physics
