## HISTORICAL DEFAULT COURSE / reusable setup: old history/schema assertions here
## are not current acceptance gates. Do not recreate receipts, air.outcomes,
## activity_count or old native formats to make them pass. Current lifetime
## courses: ordinary_activity_cases, combat_transient_cases, impact_transient_cases
## and m2_consequence_cases. Rebuild old course assertions only when assigned.

extends "res://tests/actor_state_cases.gd"
const Supplier = preload("res://tests/controlled_ground_provider.gd")
var shell_ref: Control
var motor: RefCounted
var clock_provider := Supplier.new("controlled-ground-time","TIME",["interval","time"])
var trait_provider := Supplier.new("controlled-ground-traits","CHAR",["traits"])
var restriction_provider := Supplier.new("controlled-ground-restrictions","CHAR",[])
var course: Node3D
var measurements: Array = []
var performance: Dictionary = {}
var committed_capsules_clear := true
var source_calls := 0
var extra_services: Array = []
var fatigue_source := preload("res://tests/controlled_vital_consumer.gd").new()
class MissingTraitIdentity extends RefCounted:
	func ground_traits(_context: Dictionary) -> Dictionary:
		return {"ok":true,"revision":1,"athleticism":false,"improved_athleticism":false,"argonian":false}
	func activity_current(_request: Dictionary) -> bool: return true

func key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	if code in [KEY_SHIFT,KEY_ALT,KEY_CTRL]: event.location = KEY_LOCATION_LEFT
	event.pressed = down
	shell_ref.session_shell.action_input.observe(event)
	shell_ref.session_shell.action_input.accept(event)
	shell_ref.session_shell.deliver_input()
func step(delta: float, count := 1) -> Dictionary:
	var result := {}
	for index in count:
		result = motor.physics_step(delta)
		if result.get("ok",false) and result.has("gait"):
			var body: Node3D = shell_ref.session_shell.placement
			var query := PhysicsShapeQueryParameters3D.new()
			query.shape = body._shape.shape
			query.transform.origin = body.snapshot().position
			query.margin = motor.profile.surface.motion_margin
			query.exclude = [body._actor.get_rid()]
			committed_capsules_clear = committed_capsules_clear and body._actor.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()
		if not result.has("gait"):
			print("GROUND STEP WITHOUT GAIT ",result,"; focus hold ",shell_ref.session_shell._focus_hold,"; reason ",motor.reason)
		if not result.get("ok",false) or result.get("suspended",false): break
	return result
func middle() -> void:
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_MIDDLE
		event.pressed = down
		shell_ref.session_shell.action_input.observe(event)
		shell_ref.session_shell.action_input.accept(event)
		shell_ref.session_shell.deliver_input()
func axis(value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = 71
	event.axis = JOY_AXIS_LEFT_Y
	event.axis_value = value
	shell_ref.session_shell.action_input.observe(event)
	shell_ref.session_shell.action_input.accept(event)
func joy_button(code: JoyButton, down: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.device = 71
	event.button_index = code
	event.pressed = down
	shell_ref.session_shell.action_input.observe(event)
	shell_ref.session_shell.action_input.accept(event)
	shell_ref.session_shell.deliver_input()
func contribution(provider: RefCounted, id: String, revision: int, factors: Dictionary) -> Dictionary:
	var previous: Dictionary = provider.source_request.duplicate(true)
	provider.source_request = {"session":scope,"source":id,"revision":revision,"lifetime":"session","factors":factors}
	var result: Dictionary = motor.gait.source(provider,provider.source_request)
	if not result.ok: provider.source_request = previous
	return result
func press_control(text: String) -> void:
	for button in shell_ref.find_children("*","Button",true,false):
		if button.text == text:
			button.pressed.emit()
			return
	push_error("Ground stock handler missing: "+text)

func requests_and_sources() -> void:
	var first := Supplier.new("controlled-speed-a","CHAR",[])
	var second := Supplier.new("controlled-speed-b","CHAR",[])
	key(KEY_ALT,true)
	var result := step(0.02)
	near("ground Hold Sneak metres per second",86.5/39.5,result.gait.target_metres_per_second)
	key(KEY_SHIFT,true)
	result = step(0.02)
	check("ground Run wins simultaneous Hold","run",result.gait.gait)
	key(KEY_SHIFT,false)
	check("ground Hold Sneak resumes","sneak",step(0.02).gait.gait)
	key(KEY_ALT,false)
	check("ground source Walk add",true,contribution(first,"speed-a",1,{"walk":2.0}).ok)
	near("ground Walk factor applied once",350.0/39.5,step(0.02).gait.target_metres_per_second)
	key(KEY_ALT,true)
	near("ground Sneak excludes Walk factors",86.5/39.5,step(0.02).gait.target_metres_per_second)
	check("ground independent Sneak factor",true,contribution(second,"speed-b",1,{"sneak":0.5}).ok)
	near("ground Sneak own factor once",43.25/39.5,step(0.02).gait.target_metres_per_second)
	key(KEY_ALT,false)
	check("ground source removal only own source",true,contribution(first,"speed-a",2,{}).ok)
	near("ground Walk source removed",175.0/39.5,step(0.02).gait.target_metres_per_second)
	check("ground source stale revision rejects",false,contribution(first,"speed-a",1,{"walk":2.0}).ok)
	check("ground source changed same revision rejects",false,contribution(second,"speed-b",1,{"sneak":0.75}).ok)
	for bad in [0.0,-1.0,INF,NAN,true]:
		check("ground malformed factor "+str(bad),false,contribution(first,"speed-a",3,{"walk":bad}).ok)
	check("ground bounded large source",true,contribution(first,"speed-a",3,{"walk":1000000.0}).ok)
	near("ground resolved speed cap metres per second",100.0,step(0.02).gait.target_metres_per_second)
	var capped_start: Vector3 = shell_ref.session_shell.placement.snapshot().position
	key(KEY_D,true)
	step(0.02)
	key(KEY_D,false)
	near("ground physical capped speed metres",2.0,shell_ref.session_shell.placement.snapshot().position.distance_to(capped_start))
	key(KEY_A,true)
	step(0.02)
	key(KEY_A,false)
	check("ground clear bounded source",true,contribution(first,"speed-a",4,{}).ok)
	check("ground clear Sneak source",true,contribution(second,"speed-b",2,{}).ok)
	# Retained source tombstones remain associated with their real provider Objects.
	# These fixture providers must live until the contributions are explicitly removed.

func input_handoffs() -> void:
	var stock: RefCounted = shell_ref.session_shell
	var controls: RefCounted = shell_ref.controller.controls
	controls.begin()
	controls.set_response({"run_mode":"hold","sneak_mode":"toggle"})
	controls.apply()
	key(KEY_ALT,true)
	key(KEY_ALT,false)
	check("ground Hold Run Toggle Sneak",["hold","toggle","sneak"],[motor.gait.run_mode,motor.gait.sneak_mode,step(0.02).gait.gait])
	key(KEY_SHIFT,true)
	check("ground mixed Hold Run priority","run",step(0.02).gait.gait)
	key(KEY_SHIFT,false)
	controls.begin()
	controls.set_response({"run_mode":"toggle","sneak_mode":"hold"})
	controls.apply()
	if motor.gait.run_selected:
		key(KEY_SHIFT,true)
		key(KEY_SHIFT,false)
	key(KEY_ALT,true)
	check("ground Toggle Run Hold Sneak","sneak",step(0.02).gait.gait)
	key(KEY_SHIFT,true)
	key(KEY_SHIFT,false)
	check("ground mixed Toggle Run priority","run",step(0.02).gait.gait)
	key(KEY_SHIFT,true)
	key(KEY_SHIFT,false)
	check("ground mixed held Sneak resumes after Toggle Run","sneak",step(0.02).gait.gait)
	key(KEY_ALT,false)
	controls.begin()
	controls.set_response({"run_mode":"toggle","sneak_mode":"toggle"})
	controls.apply()
	var preferences: Dictionary = controls.effective()
	key(KEY_ALT,true)
	key(KEY_ALT,false)
	if not motor.gait.run_selected:
		key(KEY_SHIFT,true)
		key(KEY_SHIFT,false)
	key(KEY_S,true)
	for rate: float in [0.5,2.0]:
		actor_core.gates.intended_rate = rate
		var before_rate: Vector3 = stock.placement.snapshot().position
		step(0.02)
		near("ground CORE intended rate "+str(rate),(200.0/39.5)*1.4*.02*rate,stock.placement.snapshot().position.distance_to(before_rate))
	actor_core.gates.intended_rate = 1.0
	key(KEY_S,false)
	step(0.02)
	check("ground Run clears toggled Sneak",false,motor.gait.sneak_selected)
	# Run was already selected; two rapid toggles end selected without catch-up replay.
	key(KEY_SHIFT,true)
	key(KEY_SHIFT,false)
	key(KEY_SHIFT,true)
	key(KEY_SHIFT,false)
	var selected: bool = motor.gait.run_selected
	step(0.02,3)
	check("ground rapid toggles once across catch-up",selected,motor.gait.run_selected)
	middle()
	check("ground Autorun activated",true,motor.gait.autorun)
	key(KEY_S,true)
	step(0.02)
	check("ground backward cancels Autorun",false,motor.gait.autorun)
	key(KEY_S,false)
	middle()
	stock.pause()
	check("ground menu cancels Autorun",false,motor.gait.autorun)
	check("ground menu preserves toggle selection",selected,motor.gait.run_selected)
	stock.options()
	check("ground menu does not reactivate Autorun",false,motor.gait.autorun)
	check("ground Autorun leaves preferences unchanged",preferences,controls.effective())
	# Injected controller tests qualify the software path, not a physical device.
	stock.action_input.connection_changed(71,true)
	stock.action_input.select_controller(71)
	controls.begin()
	controls.propose("run","controller",0,{"kind":"button","code":JOY_BUTTON_B})
	controls.apply()
	if motor.gait.run_selected:
		key(KEY_SHIFT,true)
		key(KEY_SHIFT,false)
	key(KEY_SHIFT,true)
	joy_button(JOY_BUTTON_B,true)
	check("ground injected mixed device Run toggles once",true,motor.gait.run_selected)
	key(KEY_SHIFT,false)
	check("ground injected other contributor holds Run",true,stock.action_input.held("run"))
	joy_button(JOY_BUTTON_B,false)
	check("ground injected mixed contributors release once",true,not stock.action_input.held("run") and motor.gait.run_selected)
	controls.begin()
	controls.propose("run","controller",0,{})
	controls.apply()
	if not motor.gait.run_selected:
		key(KEY_SHIFT,true)
		key(KEY_SHIFT,false)
	for magnitude in [0.0001,0.5,1.0]:
		axis(-(.15+.85*magnitude))
		var before: Vector3 = stock.placement.snapshot().position
		var result := step(0.02)
		near("ground injected analog Run magnitude "+str(magnitude),(200.0/39.5)*1.4*magnitude*.02,stock.placement.snapshot().position.distance_to(before),0.00001)
		check("ground injected analog gait "+str(magnitude),"run",result.gait.gait)
	key(KEY_S,true)
	check("ground keyboard precedence over injected forward stick",Vector2(0,1),step(0.02).gait.direction)
	key(KEY_S,false)
	axis(0.0)
	middle()
	stock.action_input.last_device = "controller"
	stock.action_input.connection_changed(71,false)
	check("ground disconnect cancels Autorun",false,motor.gait.autorun)
	check("ground disconnect retains simulation hold",false,actor_core.gates.simulation())
	stock.action_input.continue_keyboard()
	check("ground deliberate keyboard recovery",true,actor_core.gates.simulation())
	# Return to the original requested Run selection for the later wall vectors.
	if not motor.gait.run_selected:
		key(KEY_SHIFT,true)
		key(KEY_SHIFT,false)
func near(label: String, expected: float, actual: float, tolerance := 0.0001) -> void:
	measurements.append({"case":label,"expected":expected,"actual":actual,"tolerance":tolerance,"unit":"metre or metre/second as case names specify"})
	check(label,true,absf(expected-actual) <= tolerance)

func capture_course(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		shell_ref.session_shell.focus_changed(true)
		return
	var panel: Control = shell_ref.panel.get_parent().get_parent()
	var was_visible := panel.visible
	panel.visible = false # Review capture only; stock menus/handlers are unchanged.
	await RenderingServer.frame_post_draw
	shell_ref.get_viewport().get_texture().get_image().save_png(sandbox.path_join(label+".png"))
	panel.visible = was_visible
	# Only the automated fixture controls focus between synchronous input vectors.
	# A hidden rendered child can receive host focus-out while yielding for capture.
	# Release only the stock focus owner's hold; retain all unrelated CORE holds.
	# Human ground-review never calls this capture helper.
	shell_ref.session_shell.focus_changed(true)

func bootstrap(shell: Control, fixture: Dictionary) -> bool:
	shell_ref = shell
	sandbox = fixture.sandbox
	shell.set_physics_process(false) # Deterministic controlled scheduling of the stock handler.
	var controller: RefCounted = shell.controller
	var package := manifest("ground.tuning")
	package.content = ["ground-policy.json","connector-layout.json"]
	package.capabilities = ["data.ground-motor-v1","data.layout-inputs-v1"]
	write(controller.mods.root.path_join("Mods/Ground/mod.json"),JSON.stringify(package))
	write(controller.mods.root.path_join("Mods/Ground/ground-policy.json"),JSON.stringify({"domain":"move.ground","path":"policy","operation":"patch","entries":[{"id":"player","value":{"maximum":90.0,"connectors":[]}}]}))
	preload("res://tests/connector_placement_cases.gd").publish(self,controller)
	controller.mods.rescan()
	if not fixture.get("reuse_ground_content",false): controller.mods.edit("ground.tuning","toggle")
	var bundled: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/move/ground.json"))
	write(controller.mods.root.path_join("Overrides/ground-policy.json"),JSON.stringify({"domain":"move.ground","path":"policy","operation":"patch","entries":[{"id":"player","value":{"maximum":100.0,"connectors":bundled.entries[0].value.connectors}}]}))
	if fixture.get("inputs",{}).get("input_sequence") == "air-cap-2":
		write(controller.mods.root.path_join("Overrides/air-policy.json"),JSON.stringify({"domain":"move.air","path":"policy","operation":"patch","entries":[{"id":"player","value":{"maximum_downward_speed":2.0}}]}))
	if fixture.get("inputs",{}).get("input_sequence") == "calendar-rate-3":
		write(controller.mods.root.path_join("Overrides/calendar-policy.json"),JSON.stringify({"domain":"time.calendar","path":"policy","operation":"patch","entries":[{"id":"world","value":{"rate":3.0}}]}))
	controller.select_folder(fixture.classic_source)
	var publication: Dictionary = controller.continue_to_menu("run")
	check("ground published composition",true,publication.ok)
	if not publication.ok:
		print("GROUND PUBLICATION FAILED ",publication)
		return false
	var published: Dictionary = controller.providers.definitions.query("move.ground","policy","player").record
	check("ground checked loose overrides MOD",["@loose",100.0],[published.winner.provider,float(published.value.maximum)])
	check("ground shipped and MOD provenance retained",true,published.contributors.any(func(source): return source.provider == "ground.tuning") and published.contributors.any(func(source): return source.provider == "@shipped/ground-motor-v1"))
	var malformed: Dictionary = published.value.duplicate(true)
	malformed.divisor = true
	check("ground raw profile rejects boolean divisor",false,preload("res://scripts/data/ground_policy.gd").reason(malformed).is_empty())
	shell.render()
	actor_core = shell.session_shell.core
	actors = actor_core.actors
	motor = shell.session_shell.ground
	actor_core.provider = ActorEntry.new()
	var entry_id := "connector-entry-%d" % int(fixture.connector_model) if fixture.has("connector_model") else "ground-entry"
	if fixture.get("connector_full_block",false): entry_id += "-source-"+str(fixture.get("connector_source_placement","")).replace("/","-")
	if fixture.has("ground_entry_id"): entry_id = str(fixture.ground_entry_id)
	check("ground controlled entry","pending",actor_core.request({"id":entry_id,"mode":"new","origin":""}).kind)
	scope = actor_core.snapshot().session
	original = actor_core.ticket()
	var capture := captured("ground-player")
	capture.skills.erase("added-skill")
	source_a.callback = func(): source_calls += 1
	var constructed: Dictionary = actors.fresh(scope,original,capture,{"provider":"controlled-ground-time","unit":"game-millisecond","instant":0},[{"id":"controlled-ground-stats","provider":source_a}])
	check("ground real CHAR constructed",true,constructed.ok)
	if not constructed.ok: print("GROUND CONSTRUCTION ",constructed)
	clock_provider.gates = actor_core.gates
	check("ground suppliers explicitly bound",true,motor.bind(scope,"ground-player",clock_provider,trait_provider,restriction_provider).ok)
	var services := [actors.service_binding(scope),motor.service_binding(scope),clock_provider.binding(),trait_provider.binding(),fatigue_source.binding("ground-test-fatigue","CHAR")]
	services.append_array(extra_services)
	if fixture.get("air_player",false): services[0].player_actor = "ground-player"
	actor_core.complete_baseline(original,{"ok":true,"services":services})
	if fixture.has("connector_model"):
		course = preload("res://tests/connector_course.gd").new()
		course.full_block = fixture.get("connector_full_block",false)
		if not course.prepare(controller.providers.layouts,controller.providers.definitions,int(fixture.connector_model),published.value.connectors,str(fixture.get("connector_source_placement",""))): return false
	else:
		course = preload("res://tests/ground_course.gd").new()
	shell.add_child(course)
	course.build()
	if fixture.get("mechanism_course",false):
		var platform: StaticBody3D = course.box(Vector3(0,0.25,0),Vector3(8,0.5,8),Color.CORNFLOWER_BLUE)
		platform.name = "ControlledMechanism"
	# Review geometry participates in the same gated physics preparation and
	# placement validation, never a post-readiness batch of unsynchronised solids.
	if fixture.get("mode") == "ground-review" and not fixture.has("connector_model") and not fixture.get("review_platforms",false): course.build_surfaces()
	var body: Node3D = shell.session_shell.placement
	body.assembly = course
	var door := {"position":Vector3(0,0,1),"normal":Vector3.FORWARD,"points":[Vector3(-2,0,1),Vector3(2,3,1)]}
	course.candidate = {"route_intent_bound":true,"ticket":{"request":{"core_ticket":original.duplicate(true)}},"route":"ground-course","handoff_id":"ground-course-entry","activation_session":scope,"frame":"dungeon-geometry-metres-v1","position":Vector3.ZERO,"forward":Vector3.FORWARD,"pose_kind":"ground-course-sole","desired_context":{"doorway_side":"interior","space":"ground-course"},"entrance":door,"exit":door,"return":{},"marker":{},"placement_policy":body.baseline_policy()}
	if fixture.has("connector_model"): course.candidate.position = course.spawn_sole
	if fixture.get("mechanism_course",false): course.candidate.position = Vector3(1,0.5,0)
	await shell.get_tree().physics_frame
	await shell.get_tree().physics_frame
	if fixture.get("connector_full_block",false):
		# A neighbouring source landing need not share the ramp's lower height.
		# Observe its actual floor before requesting the normal placement owner.
		var anchor: Vector3 = course.candidate.position
		var spawn_floor: Dictionary = course.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(anchor+Vector3.UP,anchor+Vector3.DOWN*2))
		if spawn_floor.is_empty() or spawn_floor.normal.y < cos(deg_to_rad(course.candidate.placement_policy.max_slope_degrees)):
			print("GROUND SOURCE REVIEW SPAWN has no ordinary supporting floor: ",spawn_floor)
			return false
		course.candidate.position.y = spawn_floor.position.y
	var candidate: Dictionary = course.candidate
	var physical := preload("res://tests/placement_cases.gd").new().physical()
	var validated: Dictionary = body.validate(candidate,physical)
	if validated.kind != "exact": print("GROUND PLACEMENT ",validated)
	check("ground course placement validated","exact",validated.kind)
	var placed: Dictionary = body.commit(candidate,validated,func(value: Dictionary): return {"ok":true,"handoff_id":value.handoff_id})
	check("ground existing body placed",true,placed.get("placement_committed",false))
	actor_core.complete_readiness(actor_core.ticket(),{"ok":true,"services":services})
	check("ground real CORE ready",true,actor_core.snapshot().ready)
	return actor_core.snapshot().ready

func run(shell: Control, fixture: Dictionary) -> Dictionary:
	if fixture.get("air_contact_only",false): return await load("res://tests/air_contact_cases.gd").new().run(shell,fixture)
	if fixture.get("air_only",false):
		var focused: Dictionary = await load("res://tests/air_cases.gd").new().run(shell,fixture)
		var exhaustion: Dictionary = await load("res://tests/air_exhaustion_cases.gd").new().run(shell,fixture)
		focused.checks.append_array(exhaustion.checks)
		focused.count = focused.checks.size()
		focused.ok = focused.ok and exhaustion.ok
		var retirement: Dictionary = await load("res://tests/air_retirement_cases.gd").new().run(shell,fixture)
		focused.checks.append_array(retirement.checks)
		focused.count = focused.checks.size()
		focused.ok = focused.ok and retirement.ok
		return focused
	var review_script: GDScript = load("res://tests/ground_review.gd")
	check("ground human review entry compiles",true,review_script != null and review_script.can_instantiate())
	if await bootstrap(shell,fixture):
		preload("res://tests/movement_feedback_cases.gd").new().run(self)
		var body: Node3D = shell.session_shell.placement
		check("ground missing supplier identity rejects at binding",false,motor.bind(scope,"ground-player",clock_provider,MissingTraitIdentity.new(),restriction_provider).ok)
		check("ground provider binding rejection is atomic",true,motor.traits_owner == trait_provider and actor_core.gates.simulation())
		var coherent: Array = [true]
		var char_observer := func(_outcome: Dictionary): coherent[0] = coherent[0] and motor.last.get("position") == body.snapshot().position and motor.last.has("gait") and motor.last.has("activity")
		actors.activity_committed.connect(char_observer)
		await preload("res://tests/ground_posture_cases.gd").new().run(self)
		await preload("res://tests/ground_surface_cases.gd").new().run(self)
		await preload("res://tests/connector_placement_cases.gd").new().run(self)
		var starting: Vector3 = body.snapshot().position
		shell.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		check("ground host focus loss suspends automation",true,step(0.02).get("suspended",false))
		check("ground host focus loss preserves pose",starting,body.snapshot().position)
		await capture_course("ground-start")
		check("ground capture restores controlled focus",true,actor_core.gates.simulation())
		var feedback_nested: Array = [{}]
		var feedback_observer := func(_event): feedback_nested[0] = motor.physics_step(0.02)
		motor.feedback.cue.connect(feedback_observer)
		var calendar_before: int = actor_core.calendar.query().timestamp
		key(KEY_W,true)
		var result := step(0.02,50)
		check("ground collision path success",true,result.get("ok",false))
		var walking: Vector3 = body.snapshot().position-starting
		near("ground one second Walk metres",175.0/39.5,walking.length())
		var calendar_rate := 3 if fixture.get("inputs",{}).get("input_sequence") == "calendar-rate-3" else 12
		check("calendar movement rate independently published",calendar_rate*1000000,actor_core.calendar.query().rate_units)
		check("calendar MOVE proof does not double account",calendar_before,actor_core.calendar.query().timestamp)
		var calendar_pose: Vector3 = body.snapshot().position
		check("calendar CORE one second result",calendar_rate*1000,actor_core.advance_calendar_frame(shell.session_shell,1.0).actual_ms)
		check("calendar advance preserves physical pose",calendar_pose,body.snapshot().position)
		var walked_pose: Vector3 = body.snapshot().position
		motor.feedback.cue.disconnect(feedback_observer)
		check("feedback consumer cannot reenter physical motion",true,feedback_nested[0].get("ok") == false and "reentrant" in feedback_nested[0].get("reason",""))
		var actual_view: RefCounted = shell.session_shell.view
		check("feedback default gait modest",50.0,actual_view._response.gait_bob_percent)
		check("feedback default landing Off",0.0,actual_view._response.landing_camera_percent)
		check("feedback actual camera positional motion",true,actual_view.cosmetic_offset.length() > 0.00001 and shell.session_shell.view_camera.position != motor.last.view_position)
		var actual_ray: Dictionary = actual_view.ray_context(scope)
		check("feedback actual projected displayed origin",shell.session_shell.view_camera.project_ray_origin(shell.get_viewport().get_visible_rect().get_center()),actual_ray.get("displayed_origin"))
		near("feedback cosmetic preserves target origin",0,actual_ray.origin.distance_to(motor.last.view_position),0.000001)
		check("feedback cosmetic preserves actual facing",Vector3(deg_to_rad(-actual_view.facing.y),deg_to_rad(-actual_view.facing.x),0),shell.session_shell.view_camera.rotation)
		var mounted_pose: Vector3 = body.snapshot().position
		var mounted_offset: Vector3 = actual_view.movement_offset(scope,0.1,0.125,true,true,motor.feedback.policy)
		check("feedback controlled mounted default modest",50.0,actual_view._response.mounted_bob_percent)
		check("feedback controlled mounted offset full geometry route",true,body.ground_view_route(motor,motor.last.view_position,motor.last.view_position+mounted_offset,motor.profile.surface.camera_radius))
		actual_view.place_origin(motor.last.view_position,mounted_offset)
		check("feedback controlled mounted reaches actual camera",true,mounted_offset.length() > 0.00001 and shell.session_shell.view_camera.position == motor.last.view_position+mounted_offset and body.snapshot().position == mounted_pose)
		actual_view.reset_feedback()
		actual_view.place_origin(motor.last.view_position)
		measurements.append({"case":"ground measured world pose","unit":"metre","frame":"dungeon-geometry-metres-v1","profile":"ground-motor-v1","steps":50,"step_simulated_seconds":0.02,"expected_xyz":[starting.x,starting.y,starting.z-175.0/39.5],"actual_xyz":[walked_pose.x,walked_pose.y,walked_pose.z],"tolerance_metres":0.0001})
		await capture_course("ground-walk")
		key(KEY_W,false)
		key(KEY_S,true)
		step(0.02,50)
		key(KEY_S,false)
		near("ground backward returns metres",0,body.snapshot().position.distance_to(starting))
		key(KEY_A,true)
		step(0.02,50)
		key(KEY_A,false)
		near("ground sideways crosses visual marks metres",175.0/39.5,absf(body.snapshot().position.x-starting.x))
		key(KEY_D,true)
		step(0.02,50)
		key(KEY_D,false)
		requests_and_sources()
		key(KEY_W,true)
		key(KEY_D,true)
		step(0.01,100)
		near("ground diagonal capped metres",175.0/39.5,body.snapshot().position.distance_to(starting))
		key(KEY_W,false)
		key(KEY_D,false)
		# Live input uses stock bindings; settings apply through the real owner.
		var controls: RefCounted = shell.controller.controls
		shell.session_shell.open_controls()
		shell.render()
		var mounted_off: SpinBox = shell.find_child("mounted_bob_percent",true,false)
		mounted_off.value = 0.0
		press_control("Apply Controls")
		check("feedback stock mounted Off actual application",0.0,actual_view._response.mounted_bob_percent)
		press_control("Cancel / Close Controls")
		var off_offset: Vector3 = actual_view.movement_offset(scope,0.1,0.125,true,true,motor.feedback.policy)
		check("feedback mounted Off actual view owner",Vector3.ZERO,off_offset)
		shell.session_shell.open_controls()
		shell.render()
		var run_choice: OptionButton = shell.find_child("run_mode",true,false)
		var sneak_choice: OptionButton = shell.find_child("sneak_mode",true,false)
		run_choice.select(1)
		run_choice.item_selected.emit(1)
		sneak_choice.select(1)
		sneak_choice.item_selected.emit(1)
		check("ground stock toggle edit",true,controls.draft().response.run_mode == "toggle" and controls.draft().response.sneak_mode == "toggle")
		var crouch_choice: OptionButton = shell.find_child("crouch_mode",true,false)
		crouch_choice.select(0)
		crouch_choice.item_selected.emit(0)
		for field in ["gait_bob_percent","mounted_bob_percent","landing_camera_percent","movement_audio_percent"]:
			var slider: SpinBox = shell.find_child(field,true,false)
			slider.value = {"gait_bob_percent":0.0,"mounted_bob_percent":25.0,"landing_camera_percent":75.0,"movement_audio_percent":0.0}[field]
		var persisted := FileAccess.get_file_as_string(shell.controller.settings.path)
		shell.controller.settings.adapter.faults.settings_stage = true
		press_control("Apply Controls")
		check("ground stock toggle applies despite failed save",true,controls.effective() == controls.draft() and "UNSAVED" in controls.status)
		check("ground applied gait independent of persistence",["toggle","toggle"],[motor.gait.run_mode,motor.gait.sneak_mode])
		check("feedback stock controls apply actual camera",[0.0,25.0,75.0],[actual_view._response.gait_bob_percent,actual_view._response.mounted_bob_percent,actual_view._response.landing_camera_percent])
		check("feedback mute applies actual player",0.0,shell.session_shell.movement_audio.volume_linear)
		check("feedback malformed strength rejects",false,controls.set_response({"gait_bob_percent":-1.0}).ok)
		check("ground failed save preserves disk",persisted,FileAccess.get_file_as_string(shell.controller.settings.path))
		shell.controller.settings.adapter.faults.clear()
		press_control("Retry Save Controls")
		check("ground stock toggle retry saves",true,shell.controller.settings.value(shell.controller.settings.persisted,preload("res://scripts/input/binding_configuration.gd").SETTING) == controls.effective())
		check("ground malformed gait preference rejects",false,controls.set_response({"run_mode":"invalid"}).ok)
		press_control("Cancel / Close Controls")
		FileAccess.open(sandbox.path_join("expected-ground-settings.bin"),FileAccess.WRITE).store_var({"path":shell.controller.settings.path,"configuration":controls.effective()},false)
		key(KEY_SHIFT,true)
		key(KEY_SHIFT,false)
		check("ground Run toggled once",true,motor.gait.run_selected)
		var before: Vector3 = body.snapshot().position
		key(KEY_W,true)
		result = step(0.025,40)
		near("ground one second Run metres",(200.0/39.5)*1.4,body.snapshot().position.distance_to(before))
		key(KEY_W,false)
		var activity: Dictionary = actors.activity_projection(scope,"ground-player")
		check("ground real CHAR Running practice",4,activity.practice.running)
		check("feedback Off leaves actual gait camera neutral",Vector3.ZERO,actual_view.cosmetic_offset)
		check("feedback muted travel retains step projection",true,motor.feedback.steps > 0)
		input_handoffs()
		var preparation: int = actors.definitions.timings.prepare_serial
		var saved: Vector3 = body.snapshot().position
		var independent := actor_core.gates.acquire("ground-independent",scope,["simulation"])
		check("ground pause freezes",true,step(0.1,5).get("suspended",false))
		check("ground pause preserves pose",saved,body.snapshot().position)
		actor_core.gates.release(independent,"ground-independent")
		key(KEY_W,true)
		result = step(0.02,250)
		check("ground wall sweep success",true,result.get("ok",false))
		var wall_position: Vector3 = body.snapshot().position
		check("ground real wall blocks capsule",true,wall_position.z >= -19.601 and wall_position.z < -19.59)
		var practice_before: int = actors.activity_projection(scope,"ground-player").practice.running
		var wall_steps: int = motor.feedback.steps
		var wall_phase: float = motor.feedback.phase
		step(0.02,50)
		check("ground blocked Run no practice",practice_before,actors.activity_projection(scope,"ground-player").practice.running)
		check("feedback blocked wall cannot create steps",true,motor.feedback.steps == wall_steps and motor.feedback.phase == wall_phase)
		check("ground point updates skip DATA preparation",preparation,actors.definitions.timings.prepare_serial)
		restriction_provider.run_policy = "walk"
		restriction_provider.revision += 1
		var fallback_result := step(0.02)
		check("ground explicit mod Run fallback","walk",fallback_result.gait.gait)
		near("ground mod fallback uses Walk baseline",175.0/39.5,fallback_result.gait.target_metres_per_second)
		restriction_provider.run_policy = "allow"
		restriction_provider.revision += 1
		# A failed real CHAR delivery preserves physical progress under an owned hold.
		key(KEY_W,false)
		key(KEY_S,true)
		trait_provider.reject_activity = true
		result = step(0.02)
		check("ground performed debt retained",true,not motor._pending.is_empty())
		var performed: Vector3 = body.snapshot().position
		check("ground debt gates simulation",false,actor_core.gates.simulation())
		var debt_cap: Dictionary = actors.ground_capabilities(scope,"ground-player")
		check("ground performed debt protects original actor revision","busy",actors.reconcile(scope,{},"ground-player",debt_cap.revision,debt_cap.content).get("kind"))
		step(0.02)
		check("ground debt cannot replay travel",performed,body.snapshot().position)
		trait_provider.reject_activity = false
		var later_hold := actor_core.gates.acquire("ground-later-menu",scope,["simulation"])
		check("ground eligible debt settles under later hold",true,motor.retry_activity().ok)
		check("ground retry never moves",performed,body.snapshot().position)
		check("ground continuation keeps independent hold",false,actor_core.gates.simulation())
		actor_core.gates.release(later_hold,"ground-later-menu")
		key(KEY_S,false)
		var cap: Dictionary = actors.ground_capabilities(scope,"ground-player")
		motor.retry_activity()
		cap = actors.ground_capabilities(scope,"ground-player")
		source_a.revision += 1
		source_a.contributions = [{"id":"live-speed","kind":"attribute","target":"speed","value":10},{"id":"live-running","kind":"skill","target":"running","value":20}]
		check("ground live CHAR reconciliation",true,actors.reconcile(scope,{},"ground-player",cap.revision,cap.content).ok)
		near("ground next eligible step uses live stats",(210.0/39.5)*1.5,step(0.02).gait.target_metres_per_second)
		key(KEY_CTRL,true)
		near("ground live CHAR crouched Run baseline",165.0/39.5,step(0.02).gait.target_metres_per_second)
		key(KEY_CTRL,false)
		step(0.02)
		var calls_before := source_calls
		motor.retry_activity()
		var retained_before: int = actors.ground_capabilities(scope,"ground-player").activity_count
		var started := Time.get_ticks_usec()
		var sustained := step(1.0/60.0,5000)
		performance.physics_5000_usec = Time.get_ticks_usec()-started
		check("ground sustained beyond former receipt limit",true,sustained.get("ok",false) and not sustained.get("suspended",false))
		motor.retry_activity()
		check("ground elapsed segmentation independent of physics count",84,actors.ground_capabilities(scope,"ground-player").activity_count-retained_before)
		started = Time.get_ticks_usec()
		for index in 1000: actors.ground_capabilities(scope,"ground-player")
		performance.capabilities_1000_usec = Time.get_ticks_usec()-started
		performance.retained_intervals = actors.ground_capabilities(scope,"ground-player").activity_count
		check("ground repeated steps skip actor source preparation",calls_before,source_calls)
		check("ground repeated steps skip catalog preparation",preparation,actors.definitions.timings.prepare_serial)
		# Required optional source removal never changes another owner.
		restriction_provider.voluntary = false
		restriction_provider.revision += 1
		key(KEY_S,true)
		var restricted: Vector3 = body.snapshot().position
		check("ground restriction is checked",true,step(0.02).ok)
		check("ground voluntary restriction stops voluntary travel",restricted,body.snapshot().position)
		restriction_provider.voluntary = true
		restriction_provider.revision += 1
		key(KEY_S,false)
		var duplicate: Dictionary = body._ground_last.request.duplicate(true)
		var pose_before: Vector3 = body.snapshot().position
		check("ground physical operation exact duplicate",body._ground_last.result,body.advance_ground(motor,duplicate))
		check("ground physical duplicate no travel",pose_before,body.snapshot().position)
		duplicate.velocity = Vector3.ONE
		check("ground physical changed intent rejects",false,body.advance_ground(motor,duplicate).ok)
		var recursive: Array = []
		var observer := func(_result: Dictionary): recursive.append(motor.physics_step(0.02))
		motor.committed.connect(observer)
		step(0.02)
		motor.committed.disconnect(observer)
		check("ground scoped observer reentry rejects",false,recursive[0].ok)
		var receipt: Dictionary = motor._proof.duplicate(true)
		var owners := {"motion":motor,"interval":clock_provider,"traits":trait_provider}
		var before_retry: Dictionary = actors.ground_capabilities(scope,"ground-player")
		motor.retry_activity()
		receipt = motor._proof.duplicate(true)
		before_retry = actors.ground_capabilities(scope,"ground-player")
		check("ground real CHAR exact interval retry",true,actors.activity_intake(owners,receipt).ok)
		check("ground interval retry preserves actor revision",before_retry,actors.ground_capabilities(scope,"ground-player"))
		receipt.context.motion.passive_motion = true
		check("ground changed interval intent rejects",false,actors.activity_intake(owners,receipt).ok)
		var malformed_clock: Dictionary = motor._proof.duplicate(true)
		malformed_clock.clock.simulation_unit = &"simulated-microsecond"
		check("ground shared schema rejects interned clock units",false,actors.activity_request_valid(malformed_clock))
		malformed_clock = motor._proof.duplicate(true)
		malformed_clock.clock.end_game = NAN
		check("ground shared schema rejects nonfinite clock",false,actors.activity_request_valid(malformed_clock))
		malformed_clock = motor._proof.duplicate(true)
		malformed_clock.clock.numerator = true
		check("ground shared schema rejects boolean clock ratio",false,actors.activity_request_valid(malformed_clock))
		# Actual view facing, with no new camera authority or movement map.
		shell.session_shell.view.place_facing(scope,{"version":1,"yaw":90.0,"pitch":0.0})
		var facing_start: Vector3 = body.snapshot().position
		key(KEY_W,true)
		step(0.02)
		key(KEY_W,false)
		near("ground actual facing moves east metres",(210.0/39.5)*1.5*.02,body.snapshot().position.x-facing_start.x)
		near("ground actual facing has no north travel",0.0,body.snapshot().position.z-facing_start.z)
		check("ground camera follows committed body",motor.last.view_position+motor.last.get("cosmetic_offset",Vector3.ZERO),shell.session_shell.view_camera.position)
		# A wall slide can reach a different endpoint than its first sweep. Genuine
		# support loss now enters the air owner rather than an unimplemented hold.
		motor.retry_activity()
		var edge_source := Supplier.new("controlled-edge-speed","CHAR",[])
		contribution(edge_source,"edge-speed",1,{"run":1000000.0})
		shell.session_shell.view.place_facing(scope,{"version":1,"yaw":0.0,"pitch":0.0})
		key(KEY_W,true)
		key(KEY_D,true)
		var corner := {}
		for index in 12:
			corner = step(0.1)
			if corner.get("handoff_pending",false) or not corner.get("ok",false): break
		key(KEY_W,false)
		key(KEY_D,false)
		var guarded: Vector3 = body.snapshot().position
		measurements.append({"case":"ground wall-slide support boundary","unit":"metre","actual_xyz":[guarded.x,guarded.y,guarded.z],"maximum_supported_x":39.7,"expected_height":0.91,"requested_speed_metres_per_second":100.0,"step_simulated_seconds":0.1})
		check("ground sliding exit enters air",true,corner.get("handoff_pending",false) and body.air.airborne)
		check("ground slide departure witnesses real edge",true,guarded.x >= 39.65 and guarded.x <= 39.752 and absf(guarded.y-0.91) < 0.0001)
		contribution(edge_source,"edge-speed",2,{})
		check("ground sliding performed debt settles",true,motor.retry_activity().ok)
		check("ground sliding settlement never replays travel",guarded,body.snapshot().position)
		shell.session_shell.view.place_facing(scope,{"version":1,"yaw":-90.0,"pitch":0.0})
		motor.retry_activity()
		var vital: Dictionary = actors.vital_projection(scope,"ground-player")
		var drain := {"schema":"vital-intake-v1","session":scope,"actor":"ground-player","caller":"ground-test-fatigue","operation":"ground-predepletion-setup","content":vital.content,"revision":vital.revision,"action":"drain","pool":"fatigue","unit":"internal-64","amount":vital.current.fatigue-1,"attribution":{"source":"controlled-fatigue-setup","cause":"ground-exhaustion-boundary","component":"setup"}}
		fatigue_source.active = drain.duplicate(true)
		check("ground controlled fatigue setup through CHAR",true,actors.vital_intake(fatigue_source,drain).ok)
		key(KEY_W,true)
		for index in 6:
			if actors.vital_projection(scope,"ground-player").zero_fatigue: break
			step(0.1)
		key(KEY_W,false)
		check("ground real movement depletes real fatigue",true,actors.vital_projection(scope,"ground-player").zero_fatigue)
		check("ground exhaustion owns simulation gate",false,actor_core.gates.simulation())
		var exhausted: Vector3 = body.snapshot().position
		step(0.02)
		check("ground exhaustion cannot replay movement",exhausted,body.snapshot().position)
		check("ground CHAR observers see coherent physical gait activity",true,coherent[0])
		actors.activity_committed.disconnect(char_observer)
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			shell.get_viewport().get_texture().get_image().save_png(sandbox.path_join("ground-course.png"))
			check("ground rendered frame observed",true,not shell.get_viewport().get_texture().get_image().is_empty())
		check("ground all committed motion capsules clear",true,committed_capsules_clear)
		actor_core.request({"id":"ground-return","mode":"return","origin":scope})
		if actor_core.snapshot().phase == "confirmation": actor_core.confirm(actor_core.ticket(),true)
		source_a.callback = Callable()
		course.queue_free()
	var air_case: RefCounted = load("res://tests/air_cases.gd").new()
	var air_fixture := fixture.duplicate(true)
	air_fixture.reuse_ground_content = true
	var air_result: Dictionary = await air_case.run(shell,air_fixture)
	checks.append_array(air_result.checks)
	measurements.append_array(air_result.get("measurements",[]))
	var air_exhaustion: RefCounted = load("res://tests/air_exhaustion_cases.gd").new()
	var exhaustion_result: Dictionary = await air_exhaustion.run(shell,fixture)
	checks.append_array(exhaustion_result.checks)
	var air_retirement: RefCounted = load("res://tests/air_retirement_cases.gd").new()
	var retirement_result: Dictionary = await air_retirement.run(shell,fixture)
	checks.append_array(retirement_result.checks)
	var air_contact_result: Dictionary = await load("res://tests/air_contact_cases.gd").new().run(shell,air_fixture)
	checks.append_array(air_contact_result.checks)
	for model in [61030,67027,67029]:
		var connector_case: RefCounted = load("res://tests/connector_cases.gd").new()
		var connector_fixture := fixture.duplicate(true)
		connector_fixture.connector_model = model
		connector_fixture.reuse_ground_content = true
		var connector_result: Dictionary = await connector_case.run(shell,connector_fixture)
		checks.append_array(connector_result.checks)
		measurements.append_array(connector_result.get("measurements",[]))
	var stair_case: RefCounted = load("res://tests/source_stair_cases.gd").new()
	var stair_fixture := fixture.duplicate(true)
	stair_fixture.connector_model = 67027
	stair_fixture.connector_source_placement = "block-0917/record-00028"
	stair_fixture.connector_full_block = true
	stair_fixture.reuse_ground_content = true
	var stair_result: Dictionary = await stair_case.run(shell,stair_fixture)
	checks.append_array(stair_result.checks)
	measurements.append_array(stair_result.get("measurements",[]))
	var contact_case: RefCounted = load("res://tests/source_stair_cases.gd").new()
	var contact_fixture := stair_fixture.duplicate(true)
	contact_fixture.ground_entry_id = "source-stair-contacts-entry"
	contact_fixture.stair_contacts = true
	var contact_result: Dictionary = await contact_case.run(shell,contact_fixture)
	checks.append_array(contact_result.checks)
	measurements.append_array(contact_result.get("measurements",[]))
	var platform_case: RefCounted = load("res://tests/platform_cases.gd").new()
	var platform_fixture := fixture.duplicate(true)
	platform_fixture.reuse_ground_content = true
	var platform_result: Dictionary = await platform_case.run(shell,platform_fixture)
	checks.append_array(platform_result.checks)
	measurements.append_array(platform_result.get("measurements",[]))
	var compression_case: RefCounted = load("res://tests/compression_cases.gd").new()
	var compression_fixture := fixture.duplicate(true)
	compression_fixture.reuse_ground_content = true
	var compression_result: Dictionary = await compression_case.run(shell,compression_fixture)
	checks.append_array(compression_result.checks)
	measurements.append_array(compression_result.get("measurements",[]))
	var descending_case: RefCounted = load("res://tests/compression_cases.gd").new()
	var descending_fixture := compression_fixture.duplicate(true)
	descending_fixture.compression_kind = "descending"
	var descending_result: Dictionary = await descending_case.run(shell,descending_fixture)
	checks.append_array(descending_result.checks)
	measurements.append_array(descending_result.get("measurements",[]))
	var prevention_case: RefCounted = load("res://tests/compression_cases.gd").new()
	var prevention_fixture := compression_fixture.duplicate(true)
	prevention_fixture.prevent_crush = true
	var prevention_result: Dictionary = await prevention_case.run(shell,prevention_fixture)
	checks.append_array(prevention_result.checks)
	measurements.append_array(prevention_result.get("measurements",[]))
	var retirement_crush_fixture := compression_fixture.duplicate(true)
	retirement_crush_fixture.retire_crush = true
	var retirement_crush: Dictionary = await load("res://tests/compression_cases.gd").new().run(shell,retirement_crush_fixture)
	checks.append_array(retirement_crush.checks)
	var pushing_case: RefCounted = load("res://tests/pushing_cases.gd").new()
	var pushing_fixture := compression_fixture.duplicate(true)
	var pushing_result: Dictionary = await pushing_case.run(shell,pushing_fixture)
	checks.append_array(pushing_result.checks)
	measurements.append_array(pushing_result.get("measurements",[]))
	var ok := true
	for item in checks: ok = ok and item.expected == item.actual
	return {"ok":ok,"checks":checks,"count":checks.size(),"fixture":"IMP-012-ground-v1","engine":Engine.get_version_info(),"display":DisplayServer.get_name(),"measurements":measurements,"performance":performance,"source":"Real SessionShell input/view/body/CHAR/DATA/CORE; controlled flat course LOC readiness, entry, TIME, traits, restrictions","inputs":fixture.get("inputs",{})}
