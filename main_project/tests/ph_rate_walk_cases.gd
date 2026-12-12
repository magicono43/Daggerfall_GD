extends RefCounted
## Ordinary PH entrance. The first four seconds use matched simulation timestamps.
## Only the rendered follow-up injects keys after draws, to include scheduler wait.
# The stock north-facing entrance looks into a close wall. Back into the cave.
const INPUTS := [[207,KEY_S,true],[713,0,true],[1089,KEY_S,false],
	[1731,KEY_SPACE,true],[1816,KEY_SPACE,false],[2967,KEY_W,true],[3695,KEY_W,false]]
const DRAW_EDGES_MS := [105,248,437,608,803,991,1209,1377]
var course: RefCounted
var shell: RefCounted
var hz := 0
var step_ns := 0
var report := {}
var origin_us := 0
var elapsed_ns := 0
var limit := 0
var stopped := false
var failed := false
var events: Array = []
var commits: Array = []
var draws: Array = []

func run(test: RefCounted) -> bool:
	course = test
	shell = course.shell
	var original := Engine.physics_ticks_per_second
	var validator = load("res://tests/ph_pursuit_crowd_cases.gd")
	hz = validator.diagnostic_physics_rate({"diagnostic_physics_hz":int(course.stage.get_slice("-",2))},original)
	var rendered := DisplayServer.get_name() != "headless"
	course.check("production clock before walk",60,original)
	if hz <= 0 or original != 60: return false
	step_ns = roundi(1e9/hz)
	# Let the initial landing settle before the walk. No gameplay step is
	# taken while the engine changes rates and settles its scheduler.
	await course.tick(12,0.05)
	if shell.windows.top().get("window") == "pause": course.select_control("Resume")
	Engine.physics_ticks_per_second = hz
	await course.host.get_tree().create_timer(0.5).timeout
	report = {"hz":Engine.physics_ticks_per_second,"step_ns":step_ns,
		"interpolation":course.host.get_tree().physics_interpolation,"cap":Engine.max_fps}
	if rendered: report.vsync = DisplayServer.window_get_vsync_mode()
	course.observations.walk = report
	var ready: bool = course.core.gates.simulation() and not shell.placement.air.airborne and is_instance_valid(shell.view.camera) and not shell.view.cursor_mode and shell.ground.prepare_save_capture(course.core.snapshot().session).ok
	course.check("grounded with eligible simulation and camera",true,ready)
	if ready:
		report.before = state()
		await sample(4,rendered,false)
		if not failed:
			report.after = state()
			course.check("one ordinary jump landing",["jump"],report.walk.landings)
			course.check("walk moves and returns to rest",true,report.walk.distance > 1 and not shell.placement.air.airborne and shell.ground.last.performed_velocity.is_zero_approx())
			course.check("time accounted at the selected step",4*hz*step_ns,report.after.elapsed-report.before.elapsed)
			course.check("turn reaches actual gameplay camera",true,absf(wrapf(-rad_to_deg(shell.view.camera.global_rotation.y)-report.before.yaw-10,-180,180)) < 0.1)
			if rendered and course.result().ok: await sample(2,true,true)
	Engine.physics_ticks_per_second = original
	course.check("walk restores original rate",original,Engine.physics_ticks_per_second)
	course = null
	shell = null
	return ready and not failed

func state() -> Dictionary:
	var core: RefCounted = course.core
	var scope: String = core.snapshot().session
	course.check("performed work settles",true,shell.ground.prepare_save_capture(scope).ok)
	var activity: Dictionary = core.actors.activity_projection(scope,core.player_actor)
	var clock: Dictionary = core.calendar.query()
	return {"pools":activity.current,"sim_us":activity.simulation,"game_us":activity.game,
		"fatigue_remainder":activity.fatigue_remainder,"elapsed":core.sensing._elapsed,
		"timestamp":clock.timestamp,"fraction":clock.fraction,"scale":clock.fraction_scale,
		"body":xyz(shell.placement._actor.global_position),"yaw":shell.view.facing.x}

func sample(seconds: int, rendered: bool, after_draw: bool) -> void:
	events = []
	commits = []
	draws = []
	var trace := {"events":events,"commits":commits,"draws":draws,"landings":[],"distance":0.0}
	report["response" if after_draw else "walk"] = trace
	var last_position: Vector3 = shell.placement._actor.global_position
	var landing := func(value: Dictionary): trace.landings.append(value.takeoff.kind)
	var distance := func(value: Dictionary): trace.distance += value.get("voluntary_displacement",Vector3.ZERO).length()
	limit = seconds*hz
	elapsed_ns = 0
	stopped = false
	var tree: SceneTree = course.host.get_tree()
	await tree.process_frame
	var before := before_step.bind(after_draw)
	var draw := observe_draw.bind(after_draw)
	tree.physics_frame.connect(before)
	shell.ground.committed.connect(committed)
	shell.ground.committed.connect(distance)
	shell.ground.landed.connect(landing)
	if rendered: RenderingServer.frame_post_draw.connect(draw)
	origin_us = Time.get_ticks_usec()
	course.host.set_physics_process(true)
	while not stopped and Time.get_ticks_usec()-origin_us < (seconds+3)*1000000:
		await tree.process_frame
	course.host.set_physics_process(false)
	if rendered:
		await RenderingServer.frame_post_draw
		RenderingServer.frame_post_draw.disconnect(draw)
	tree.physics_frame.disconnect(before)
	shell.ground.committed.disconnect(committed)
	shell.ground.committed.disconnect(distance)
	shell.ground.landed.disconnect(landing)
	for code: Key in [KEY_W,KEY_S,KEY_SPACE]: course.key(code,false)
	course.check("every eligible step committed",limit,commits.size())
	course.check("events all delivered",DRAW_EDGES_MS.size() if after_draw else INPUTS.size(),events.size())
	course.check("ordinary simulation at selected rate",true,not failed and course.core.gates.simulation() and elapsed_ns == step_ns*limit)
	if rendered: course.check("observed actual post-draw camera",true,draws.size() > seconds*10)
	failed = failed or commits.size() != limit
	trace.displacement = xyz(shell.placement._actor.global_position-last_position)
	if failed: return
	for event: Dictionary in events:
		if event.key not in [KEY_W,KEY_S]: continue
		var velocity: Array = commits[event.before].velocity
		var moving := Vector2(velocity[0],velocity[2]).length() > 0.01
		course.check("first eligible MOVE response at "+str(event.at_ms),event.pressed,moving)

func before_step(after_draw: bool) -> void:
	if stopped: return
	if not course.core.gates.simulation() or not course.core.snapshot().ready:
		failed = true
		stopped = true
		course.host.set_physics_process(false)
		return
	if after_draw or events.size() == INPUTS.size(): return
	var edge: Array = INPUTS[events.size()]
	if edge[0]*1000000 > elapsed_ns+step_ns: return
	inject(edge[0],edge[1],edge[2])

func inject(at_ms: int, code: int, down: bool) -> void:
	events.append({"at_ms":at_ms,"pressed":down,"key":code,"before":commits.size(),"us":Time.get_ticks_usec()-origin_us})
	if code != 0:
		course.key(code,down)
	else:
		var look := InputEventMouseMotion.new()
		look.position = course.host.get_viewport_rect().get_center()
		look.relative = Vector2(10.0/shell.view._response.mouse_x,0)
		# The response is in viewport units. Avoid applying the window stretch twice.
		course.host.get_viewport().push_input(look,true)

func committed(motion: Dictionary) -> void:
	var us := Time.get_ticks_usec()-origin_us
	var packet_ns: int = course.core._calendar_current.elapsed_ns
	elapsed_ns += packet_ns
	commits.append({"us":us,"body":xyz(shell.placement._actor.global_position),
		"velocity":xyz(motion.performed_velocity),"air":shell.placement.air.airborne,
		"contact":motion.get("contact_reason",""),"yaw":shell.view.facing.x})
	if packet_ns != step_ns or not motion.ok: failed = true
	if commits.size() >= limit or failed:
		course.host.set_physics_process(false)
		stopped = true

func observe_draw(after_draw: bool) -> void:
	var us := Time.get_ticks_usec()-origin_us
	var camera: Camera3D = shell.view.camera
	draws.append({"us":us,"tick":commits.size(),"body":xyz(shell.placement._actor.global_position),
		"camera":xyz(camera.global_position),"yaw":-rad_to_deg(camera.global_rotation.y)})
	if after_draw and not stopped and events.size() < DRAW_EDGES_MS.size() and us >= DRAW_EDGES_MS[events.size()]*1000:
		inject(DRAW_EDGES_MS[events.size()],KEY_S,events.size()%2 == 0)

func xyz(v: Vector3) -> Array: return [v.x,v.y,v.z]
