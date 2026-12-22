extends "res://tests/ph_population_performance_cases.gd"
## Actual source enemies, ordinary running/turning/attacks, normal 60 Hz packets.
var measuring := false
var samples := []
var contacts := []
var fighting_trace := []
var rendered_intervals := []
var last_rendered_usec := 0
var paced_render := false
func result() -> Dictionary:
	var r := super.result()
	if r.ok and host.fixture.get("capture_performance",false) and observations.has("profile"):
		r.profile_draft = load("res://tests/performance_profiles.gd").combat(host.fixture,r)
	return r

func before_population_prepare(fixture: Dictionary) -> bool:
	paced_render = fixture.get("render_paced",false)
	shell.combat_feedback.measure_preparation = true
	return super.before_population_prepare(fixture)
func observe_rendered_frame() -> void:
	if not measuring: last_rendered_usec = 0; return
	var now := Time.get_ticks_usec()
	if last_rendered_usec > 0 and rendered_intervals.size() < 2048: rendered_intervals.append(now-last_rendered_usec)
	last_rendered_usec = now
func active_profile() -> bool: return true
func population_gameplay() -> void:
	await super.population_gameplay()
	var actor: String = observations.get("active_target","")
	if actor.is_empty(): return
	await equip_population_weapon("dfu-item-113")
	_gear.key(KEY_CTRL,true); await tick(1,1.0/60.0); _gear.key(KEY_CTRL,false); await tick(2,1.0/60.0)
	if not core.player_combat._drawn:
		_gear.key(KEY_X,true); await tick(1,1.0/60.0); _gear.key(KEY_X,false)
	for i in 90:
		if core.player_combat.readiness().get("available",false): break
		await tick(1,1.0/60.0)
	var contact := func(event: Dictionary):
		if measuring: contacts.append({"actor":event.actor,"target":event.target,"kind":event.component.kind})
	core.physical.component_settled.connect(contact)
	_gear.face_enemy(actor)
	shell.enemy_visuals.measure_process = true
	shell.enemy_visuals.enabled = stage != "performance-combat-hidden"
	if DisplayServer.get_name() != "headless": RenderingServer.frame_post_draw.connect(observe_rendered_frame)
	measuring = true
	if host.fixture.get("capture_performance",false):
		host.physics_probe = load("res://scripts/performance/physics_probe.gd").new()
		host.coverage_probe_usec = 0
		observations.reversals = []
	_gear.key(KEY_SHIFT,true)
	for i in 256:
		if not core.snapshot().ready or not core.gates.simulation() or core.snapshot().status == "dead": break
		if core.enemies._defeated.has(actor):
			var remaining: Array = core.enemies.sensory_roster(core.snapshot().session)
			if remaining.is_empty(): break
			var current: Vector3 = shell.placement.snapshot().position
			remaining.sort_custom(func(a: String,b: String): return current.distance_squared_to(core.enemies.placement.projection(core.snapshot().session,a).position) < current.distance_squared_to(core.enemies.placement.projection(core.snapshot().session,b).position))
			actor = remaining[0]
		var origin: Vector3 = shell.placement.snapshot().position
		var target: Vector3 = core.enemies.placement.projection(core.snapshot().session,actor).position
		# Real look input preserves held running/attack edges. The review helper's
		# place_facing deliberately invalidates input, so it cannot aim each tick.
		if i % 64 not in [0,1,2]:
			var delta: Vector3 = target-origin
			var desired := Vector2(rad_to_deg(atan2(delta.x,-delta.z)),rad_to_deg(atan2(shell.view.camera.global_position.y-target.y,Vector2(delta.x,delta.z).length())))
			var look := InputEventMouseMotion.new(); look.position = host.get_viewport_rect().get_center()
			look.relative = Vector2(wrapf(desired.x-shell.view.facing.x,-180,180)/float(shell.view._response.mouse_x),(desired.y-shell.view.facing.y)/float(shell.view._response.mouse_y))
			# Diagnose a first divergent strafe without changing the gameplay
			# trace or input. Eight records outside the measured host callback.
			var inspect: bool = host.physics_probe != null and i % 64 in [31,32]
			var sample := {}
			if inspect:
				sample = {"index":i,"process":Engine.get_process_frames(),"actor":actor,
					"before":shell.view.facing.x,"desired":desired.x,"fence":shell.view._fence,
					"eligible":core.gates.gameplay_input(),"gestures":shell.view._gestures.size()}
			host.get_viewport().push_input(look)
			if inspect: sample.received = shell.view._mouse_received
			shell.view.advance(1.0/60.0) # Consume this fixed look packet before MOVE.
			if inspect:
				sample.applied = shell.view.facing.x
				observations.reversals.append(sample)
		var distance := Vector2(origin.x-target.x,origin.z-target.z).length()
		_gear.key(KEY_W,distance > 1.25); _gear.key(KEY_S,distance < 0.85)
		_gear.key(KEY_A,distance >= 0.85 and distance <= 1.25 and i % 64 < 32)
		_gear.key(KEY_D,distance >= 0.85 and distance <= 1.25 and i % 64 >= 32)
		if i % 64 in [0,2]:
			var button := InputEventMouseButton.new(); button.button_index = MOUSE_BUTTON_RIGHT; button.pressed = i % 64 == 0
			button.position = host.get_viewport_rect().get_center()
			host.get_viewport().push_input(button)
		if i % 64 == 1:
			var gesture := InputEventMouseMotion.new(); gesture.relative = Vector2(0,-160)
			gesture.position = host.get_viewport_rect().get_center()
			host.get_viewport().push_input(gesture)
		await tick(1,1.0/60.0)
		if host.physics_probe != null: samples.back().coverage_usec = host.coverage_probe_usec
		# The release is queued by push_input. Only deliver_input inside the
		# host tick releases the gesture and sets the view fence. A draw may
		# already have consumed it, or catch-up may run the next tick first.
		if i % 64 == 2:
			shell.view.advance(1.0/60.0)
			check("post-release look is eligible before next packet",true,shell.view._gestures.is_empty() and not shell.view._fence)
		var scope: String = core.snapshot().session
		var poses := {}; var vitals := {core.player_actor:core.actors.vital_projection(scope,core.player_actor)}
		for id: String in core.enemies.sensory_roster(scope):
			var info: Dictionary = core.enemies.sensory_actor(scope,id)
			var pose: Dictionary = core.enemies.placement.sensory_pose(scope,id,info.layout_ticket); pose.erase("rid")
			poses[id] = pose; vitals[id] = core.actors.vital_projection(scope,id)
		fighting_trace.append(Vectors.portable({"tracks":core.sensing._tracks,"targets":core.sensing._targets,"motion":core.movement._states,"combat":core.combat._states,"random":core.randomness.snapshot(),"poses":poses,"vitals":vitals,"player":shell.placement.snapshot().position},scope,core.actors.definitions.content_ticket()))
		# One measured update per rendered frame prevents physics catch-up batching
		# from turning the sprite comparison into eight updates per draw. Trace
		# generation remains equal fixture overhead, outside the host wall timer.
		if paced_render: await RenderingServer.frame_post_draw
	measuring = false
	if host.physics_probe != null:
		observations.profile = host.physics_probe.samples.stop()
		host.physics_probe = null
		host.coverage_probe_usec = -1
	if RenderingServer.frame_post_draw.is_connected(observe_rendered_frame): RenderingServer.frame_post_draw.disconnect(observe_rendered_frame)
	core.physical.component_settled.disconnect(contact)
	for code: Key in [KEY_W,KEY_S,KEY_A,KEY_D,KEY_SHIFT]: _gear.key(code,false)
	check("combat profile completes normal ticks",256,samples.size())
	observations.effect_preparation = shell.combat_feedback.preparation_costs.duplicate()
	check("combat profile receives actual physical contacts",true,not contacts.is_empty())
	check("combat profile includes enemy attack resolution",true,contacts.any(func(e: Dictionary): return e.actor != core.player_actor))
	check("combat profile includes player attack resolution",true,contacts.any(func(e: Dictionary): return e.actor == core.player_actor))
	check("combat profile performs actual running travel",true,samples.any(func(s: Dictionary): return s.travel > 0.02 and s.gait == "run"))
	check("combat profile has multiple scheduled enemies",true,samples.any(func(s: Dictionary): return s.scheduled >= 2))
	observations.fighting = {"samples":samples,"contacts":contacts,"last_input":shell.player_combat_input.last_result,"readiness":core.player_combat.readiness(),"message":shell.message,"hidden":not shell.enemy_visuals.enabled,"render_paced":paced_render,"rendered_intervals_usec":rendered_intervals}
	write(sandbox.path_join("combat-behavior-trace.json"),Bundle.json_bytes(fighting_trace).get_string_from_utf8())
func tick(count := 1, delta := 0.05) -> void:
	for i in count:
		var previous: int = observations.get("update_compute",{}).get("total_usec",0)
		var start := Time.get_ticks_usec()
		var position: Vector3 = shell.placement.snapshot().get("position",Vector3.ZERO)
		await super.tick(1,delta)
		if not measuring: continue
		samples.append({"usec":observations.update_compute.total_usec-previous,"wall_usec":Time.get_ticks_usec()-start,"phases":shell.update_costs.duplicate(),"scheduled":core.sensing.relevance.diagnostics.get("scheduled",0),"travel":position.distance_to(shell.placement.snapshot().position),"gait":shell.ground.last.get("gait",{}).get("gait",""),"enemy_presentation":shell.enemy_visuals.process_costs.duplicate(),"process_seconds":Performance.get_monitor(Performance.TIME_PROCESS),"physics_seconds":Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)})
