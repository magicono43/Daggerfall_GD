extends "res://tests/ph_geometry_cases.gd"
## Focused source-route investigation through ordinary production PH composition.
var route_nodes := {}
var route_parents := {}
var movement_focus := "all"
var border_play_seconds := 0
var replay_identity := {}
var side_ramp := false
var replay_axis := Vector3.BACK
var capsule_clear := true
var capsule_samples := 0
var _reported_capsules := false
var landings := []
func record_landing(value: Dictionary) -> void: landings.append(value.duplicate(true))
func run(h: Control, fixture: Dictionary) -> Dictionary:
	movement_focus = fixture.get("movement_focus","all")
	if movement_focus.begins_with("border-"):
		border_play_seconds = int(fixture.get("play_seconds",0))
		preload("res://tests/ph_border_slopes.gd").install(self,h.controller.mods)
	replay_identity = fixture.get("replay_identity",{})
	side_ramp = fixture.get("stage","") == "movement-contact-reader" or fixture.get("side_ramp",false)
	var axis: Array = fixture.get("replay_axis",[0,0,1])
	replay_axis = Vector3(axis[0],axis[1],axis[2])
	h.get_tree().physics_frame.connect(observe_capsule)
	var outcome := await super.run(h,fixture)
	h.get_tree().physics_frame.disconnect(observe_capsule)
	return outcome
func result() -> Dictionary:
	if not _reported_capsules:
		_reported_capsules = true
		check("independent committed capsule volumes remain clear",true,capsule_clear and capsule_samples > 0)
		observations.capsule_samples = capsule_samples
	var r := super.result(); r.fixture = "ph-movement-v1"; return r

func observe_capsule() -> void:
	if shell == null or core == null or not core.snapshot().ready or not is_instance_valid(shell.placement._actor): return
	var q := PhysicsShapeQueryParameters3D.new(); q.shape = shell.placement._shape.shape; q.transform.origin = shell.placement.snapshot().position; q.margin = 0.001; q.collision_mask = 1; q.exclude = [shell.placement._actor.get_rid()]
	capsule_samples += 1
	if not shell.placement._actor.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty():
		if capsule_clear: observations.first_overlap = shell.placement.snapshot()
		capsule_clear = false

func aim(point: Vector3) -> void:
	var d: Vector3 = (point-shell.view.combat_aim(core.snapshot().session).origin).normalized()
	shell.view.place_facing(core.snapshot().session,{"version":1,"yaw":rad_to_deg(atan2(d.x,-d.z)),"pitch":-rad_to_deg(asin(d.y))})

func key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new(); event.physical_keycode = code; event.keycode = code; event.pressed = pressed
	if code in [KEY_SHIFT,KEY_CTRL,KEY_ALT]: event.location = KEY_LOCATION_LEFT
	host.get_viewport().push_input(event)

func source_stairs() -> void:
	var rows := []
	var shapes := {}
	for collision: CollisionShape3D in shell.dungeon_assembly._live.find_children("*","CollisionShape3D",true,false):
		if collision.has_meta("scoped_record"): shapes[collision.get_meta("scoped_record")] = collision
	for key: String in shell.dungeon_assembly._committed.bindings:
		if key not in ["placement-00001/record-00057","placement-00001/record-00102","placement-00001/record-00335","placement-00001/record-00378"]: continue
		var b: Dictionary = shell.dungeon_assembly._committed.bindings[key]
		if b.record.type != "model": continue
		var levels := {}
		var treads := []
		var slope := []
		if not shapes.has(key): continue
		var shape: CollisionShape3D = shapes[key]
		var points: PackedVector3Array = shape.shape.get_faces()
		for index in range(0,points.size(),3):
			var a: Vector3 = shape.global_transform*points[index]; var c: Vector3 = shape.global_transform*points[index+1]; var d: Vector3 = shape.global_transform*points[index+2]
			var normal := (d-a).cross(c-a).normalized()
			if normal.y > 0.9999:
				levels[str(roundi(a.y*40))] = true
				if key in ["placement-00001/record-00102","placement-00001/record-00057"]: treads.append((a+c+d)/3.0)
			elif normal.y > 0.01: slope.append({"normal":normal,"centre":(a+c+d)/3.0})
		if levels.size() > 3 or not slope.is_empty() or key.ends_with("record-00102"): rows.append({"key":key,"model":b.record.model_id,"bounds":b.bounds,"pose":b.transform,"levels":levels.keys(),"treads":treads,"slopes":slope.slice(0,8),"faces":points.size()})
	observations.source_stairs = rows

func movement_review() -> void:
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	if stage == "movement-contact-reader":
		var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(sandbox.path_join("contact-native.json")))
		replay_identity = saved.identity
		await replay_contact()
		return
	if movement_focus == "replay":
		await replay_contact()
		return
	if movement_focus.begins_with("border-"):
		await preload("res://tests/ph_border_slopes.gd").new().run(self)
		return
	select_control("Explore Privateer's Hold"); await wait_entry(); await frames(6)
	check("ordinary PH movement discovery entry",true,core.snapshot().ready)
	if not core.snapshot().ready: return
	source_stairs()
	observations.opening = shell.placement.snapshot()
	if movement_focus in ["all","kernel"]: await shared_kernel_checks()
	if movement_focus == "kernel":
		await return_title()
		return
	for waypoint: Vector3 in ([Vector3(23.4,0.92,-19.2)] if movement_focus == "walls" else ([Vector3(23.4,0.92,-19.2),Vector3(18.5,7.32,-16.0),Vector3(3.2,13.72,-3.2)] if movement_focus in ["all","cave"] else [])):
		var path := plan(waypoint,0.4,0.2)
		observations["plan_"+str(waypoint)] = observations.route_plan.duplicate(true)
		check("source route planned "+str(waypoint),true,not path.is_empty())
		if path.is_empty(): continue
		var walked := await walk_path(path,0.08)
		observations["walk_"+str(waypoint)] = {"reached":walked,"pose":shell.placement.snapshot(),"stopped":observations.get("route_stopped",{}),"step":shell.placement._ground_last.get("result",{})}
		check("actual source walk "+str(waypoint),true,walked)
		print("PH WALK ",waypoint," reached ",walked," actual ",shell.placement.snapshot().position)
		await labelled_capture("movement-"+str(waypoint.x),"Source staircase capsule route")
		if not walked: break
		if waypoint.y < 2 and movement_focus in ["all","walls"]: await wall_checks()
		if waypoint.y > 2:
			var reverse := path.duplicate(); reverse.reverse()
			var descended := await walk_path(reverse,0.08)
			check("actual descending source walk "+str(waypoint),true,descended)
			observations["descend_"+str(waypoint)] = {"pose":shell.placement.snapshot(),"stopped":observations.get("route_stopped",{}),"last":shell.ground.last,"support":support_observation()}
			if not descended: break
			check("actual repeated ascending source walk "+str(waypoint),true,await walk_path(path,0.08))
			observations["reascend_"+str(waypoint)] = {"pose":shell.placement.snapshot(),"last":shell.ground.last,"support":support_observation()}
	await return_title()

	if movement_focus in ["cave","walls"]: return
	select_control("Survey: Upper central hall"); await wait_entry(); await frames(6)
	check("bookcase room discovery entry",true,core.snapshot().ready)
	observations.hall = shell.placement.snapshot()
	await labelled_capture("movement-hall","Bookcase-room source stair investigation")
	var hall_path := plan(Vector3(39,26.52,-40),0.4,0.2)
	observations.bookcase_stair_plan = observations.route_plan.duplicate(true)
	check("bookcase staircase source route planned",true,not hall_path.is_empty())
	if movement_focus == "contact":
		check("source contact approach walks bookcase stairs",true,not hall_path.is_empty() and await walk_path(hall_path,0.08))
		await capture_contact_input()
		await return_title()
		return
	if movement_focus == "falls":
		check("fall course walks down bookcase stairs",true,not hall_path.is_empty() and await walk_path(hall_path,0.08))
		var lower_path := plan(Vector3(26.2,14.5,-25.6),0.4,0.2)
		observations.lower_stair_plan = observations.route_plan.duplicate(true)
		print("PH LOWER PLAN ",observations.lower_stair_plan)
		check("lower main staircase source route planned",true,not lower_path.is_empty())
		await fall_checks()
		await return_title()
		return
	if not hall_path.is_empty():
		check("bookcase staircase actual descent",true,await walk_path(hall_path,0.08))
		observations.bookcase_descent = {"pose":shell.placement.snapshot(),"stopped":observations.get("route_stopped",{}),"last":shell.ground.last}
		print("PH BOOKCASE DOWN ",shell.placement.snapshot().position)
		var reverse := hall_path.duplicate(); reverse.reverse()
		check("bookcase staircase actual ascent",true,await walk_path(reverse,0.08))
		print("PH BOOKCASE UP ",shell.placement.snapshot().position)
		await jump_edges()
	await return_title()
	if movement_focus == "all":
		select_control("Survey: Upper central hall"); await wait_entry(); await frames(6)
		var approach := plan(Vector3(39,26.52,-40),0.4,0.2)
		check("cold contact writer walks source approach",true,not approach.is_empty() and await walk_path(approach,0.08))
		await capture_contact_input()
		await return_title()

func capture_contact_input() -> void:
	var route := plan(Vector3(38.1,26.77749,-38.88265),0.08,0.2)
	check("previously failing source side-ramp approached on foot",true,not route.is_empty() and await walk_path(route,0.06))
	var identity := await save_named("Movement side-ramp contact")
	check("source contact native input published",true,not identity.is_empty())
	write(sandbox.path_join("contact-native.json"),JSON.stringify({"identity":identity,"source":"placement-00001/record-00335","axis":[0,0,1]}))

func replay_contact() -> void:
	await load_slot(replay_identity); await frames(6)
	check("independent cold contact input loaded",true,core.snapshot().ready)
	if not core.snapshot().ready: return
	check("cold physical prevention bound",true,not core.prevention_provider(core.snapshot().session).is_empty())
	observations.loaded_vitals = core.actors.vital_projection(core.snapshot().session,core.player_actor)
	var origin: Vector3 = shell.placement.snapshot().position
	if side_ramp:
		# The populated stair approach can leave less health than the 40 HP
		# landing costs. Use the explorer's real spell while still on the lip.
		var magic := preload("res://tests/ph_lift_physics_cases.gd").new()
		var vitals: Dictionary = observations.loaded_vitals
		for attempt in 2:
			if vitals.current.health > 40: break
			if not await magic.cast(self,"starter-lesser-healing",401+attempt): return
			vitals = core.actors.vital_projection(core.snapshot().session,core.player_actor)
		observations.departure_vitals = vitals
		var prepared: bool = vitals.current.health > 40 and shell.placement.snapshot().position == origin
		check("living contact setup preserves the saved lip and can survive the drop",true,prepared)
		if not prepared: return
	shell.ground.landed.connect(record_landing)
	aim(origin+replay_axis*10+Vector3.UP*0.63); await frames(1); key(KEY_W,true)
	var airborne := false
	for tick in 300:
		await host.get_tree().physics_frame
		airborne = airborne or shell.placement.air.airborne
		if airborne: key(KEY_W,false)
		if not landings.is_empty() or not shell.ground.reason.is_empty(): break
	key(KEY_W,false); await frames(1)
	observations.replay = {"origin":origin,"pose":shell.placement.snapshot(),"last":shell.ground.last,"landings":landings,"reason":shell.ground.reason,"core":core.snapshot()}
	check("cold source side ramp actual departure",true,airborne)
	check("cold source side ramp continues",true,shell.ground.reason.is_empty())
	check("cold source side ramp settles landing",true,not landings.is_empty())
	await labelled_capture("movement-contact-replay","Previously failing source stair-side contact after independent cold load")
	if shell.ground.reason.is_empty() and not landings.is_empty():
		var vitals: Dictionary = core.actors.vital_projection(core.snapshot().session,core.player_actor)
		check("cold contact leaves a living player for the walk check",true,vitals.get("current",{}).get("health",0) > 0)
		if vitals.get("current",{}).get("health",0) <= 0: return
		var settled: Vector3 = shell.placement.snapshot().position
		key(KEY_W,true); await frames(20); key(KEY_W,false); await frames(2)
		observations.walk_away = {"from":settled,"to":shell.placement.snapshot().position,"distance":shell.placement.snapshot().position.distance_to(settled),"reason":shell.ground.reason}
		check("cold side contact can walk away",true,shell.placement.snapshot().position.distance_to(settled) > 0.25 and shell.ground.reason.is_empty())

func fixture_box(root: Node3D, dimensions: Vector3, point: Vector3) -> CollisionShape3D:
	var body := StaticBody3D.new(); var shape := CollisionShape3D.new(); var box := BoxShape3D.new()
	box.size = dimensions; shape.shape = box; body.add_child(shape); root.add_child(body); body.position = point
	return shape

func shared_kernel_checks() -> void:
	# Controlled NPC geometry-kernel witness, not a populated NPC or a player
	# relocation. Only this fixture commits the detached body's proposals.
	var root := Node3D.new(); host.add_child(root)
	var body := CharacterBody3D.new(); body.collision_layer = 0; body.collision_mask = 1
	var shape := CollisionShape3D.new(); var capsule := CapsuleShape3D.new(); capsule.height = 1.8; capsule.radius = 0.3
	shape.shape = capsule; body.add_child(shape); root.add_child(body)
	var motor := preload("res://scripts/move/actor_motor.gd").new()
	root.add_child(motor)
	motor.configure(body,shape,shell.dungeon_assembly,shell.dungeon_assembly._committed.ticket)
	var tuning: Dictionary = shell.ground.profile.surface
	var source := Vector3(24.17922,2.149989,-16.2)
	body.global_position = source; await frames(2)
	var source_step: Dictionary = motor.segment(source,Vector3.LEFT*0.05,tuning,true)
	check("shared NPC kernel climbs actual sloped PH tread",true,source_step.ok and source_step.position.x < source.x-0.01)
	fixture_box(root,Vector3(6,0.2,3),Vector3(200,-0.1,200))
	var obstacle := fixture_box(root,Vector3(2,0.4,3),Vector3(201,0.2,200))
	var ceiling := fixture_box(root,Vector3(4,0.2,3),Vector3(200,4,200))
	for variant: String in ["legal-step","too-tall","low-ceiling"]:
		var height := 0.6 if variant == "too-tall" else 0.4
		obstacle.shape.size.y = height; obstacle.get_parent().position.y = height*0.5
		ceiling.get_parent().position.y = 2.15 if variant == "low-ceiling" else 4.0
		body.global_position = Vector3(199.69,0.91,200); await frames(2)
		var reached := false; var clear := true
		var last_proposal := {}
		for step in 40:
			var moved: Dictionary = motor.segment(body.global_position,Vector3.RIGHT*0.05,tuning,true)
			last_proposal = moved
			if not moved.ok: break
			body.global_position = moved.position
			clear = clear and motor._volume(body.get_world_3d().direct_space_state,capsule,body.global_position,{"margin":0.001})
			if body.global_position.x > 200.6: reached = true; break
		check("shared NPC kernel "+variant,variant == "legal-step",reached)
		observations["kernel_"+variant] = {"position":body.global_position,"last":last_proposal}
		check("shared NPC kernel full volume "+variant,true,clear)
	root.free(); await frames(2)

func wall_checks() -> void:
	for running: bool in [false,true]:
		for angle: float in [0.0,3.0,45.0]:
			var route := plan(Vector3(24.95,0.92,-20.0),0.12,0.2)
			check("wall approach planned",true,not route.is_empty())
			if route.is_empty() or not await walk_path(route,0.08): return
			var origin: Vector3 = shell.placement.snapshot().position
			aim(origin+Vector3.FORWARD*10+Vector3.UP*0.63); await frames(1)
			key(KEY_W,true); await frames(20); key(KEY_W,false); await frames(1)
			origin = shell.placement.snapshot().position
			var heading := Vector3(sin(deg_to_rad(angle)),0,-cos(deg_to_rad(angle)))
			aim(origin+heading*10+Vector3.UP*0.63); await frames(1)
			if running: key(KEY_SHIFT,true)
			key(KEY_W,true)
			var expected := 0.0
			for tick in 20:
				await host.get_tree().physics_frame
				var request: Dictionary = shell.placement._ground_last.get("request",{})
				if request.has("velocity"): expected += absf(request.velocity.x)*request.delta
			var resolved_gait: String = shell.ground.last.gait.gait
			key(KEY_W,false); key(KEY_SHIFT,false); await frames(1)
			var actual: float = shell.placement.snapshot().position.x-origin.x
			var label := ("run" if running else "walk")+" wall "+str(angle)
			observations[label] = {"actual_tangent":actual,"expected_tangent":expected,"from":origin,"to":shell.placement.snapshot().position}
			check(label+" keeps projected speed",true,absf(actual-expected) < 0.09)
			check(label+" wall stays blocked",true,absf(shell.placement.snapshot().position.z-origin.z) < 0.003)
			check(label+" resolved gait","run" if running else "walk",resolved_gait)
			print("PH WALL ",label," ",observations[label])

func ledge(min_drop: float, max_drop: float) -> Dictionary:
	var space: PhysicsDirectSpaceState3D = shell.placement._actor.get_world_3d().direct_space_state
	var p := {"margin":0.001}
	var origin: Vector3 = shell.placement.snapshot().position
	var found := {}; var best := INF
	var inventory := {}
	for point: Vector3 in route_nodes.values():
		if point.y < 20: continue
		for axis: Vector3 in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
			var endpoint := point+axis*1.2
			var ray := PhysicsRayQueryParameters3D.create(endpoint+Vector3.DOWN*0.87,endpoint+Vector3.DOWN*30,1,[shell.placement._actor.get_rid()])
			var hit := space.intersect_ray(ray)
			if hit.is_empty() or hit.normal.y < 0.999: continue
			var drop: float = point.y-0.92-hit.position.y
			if drop > 3:
				var category := str(snappedf(drop,0.4))
				inventory[category] = inventory.get(category,0)+1
			if drop < min_drop or drop > max_drop or point.distance_squared_to(origin) >= best: continue
			if not shell.placement._clear_route(space,point,endpoint,p): continue
			var support: Dictionary = shell.placement._ground_support(space,point,p,shell.ground.profile.surface,0.03)
			if not support.ok or support.normal.y < 0.7071067: continue
			found = {"point":point,"axis":axis,"floor":hit.position,"drop":drop}
			best = point.distance_squared_to(origin)
	observations["ledge_inventory_"+str(min_drop)] = inventory
	return found

func fall_checks() -> void:
	if not shell.ground.landed.is_connected(record_landing): shell.ground.landed.connect(record_landing)
	for fatal: bool in [false,true]:
		var edge := ledge(11.5 if fatal else 5.5,20.0 if fatal else 11.0)
		observations["ledge_"+str(fatal)] = edge
		check("source ledge discovered "+str(fatal),true,not edge.is_empty())
		if edge.is_empty(): continue
		var route := plan(edge.point,0.08,0.2)
		var reached := not route.is_empty() and await walk_path(route,0.06)
		check("source ledge reached "+str(fatal),true,reached)
		if not reached: return
		if fatal:
			var identity := await save_named("Movement fatal ledge")
			check("fatal ledge saved",true,not identity.is_empty())
			if identity.is_empty(): return
			await return_title(); await load_slot(identity); await frames(6)
			check("native physical prevention bound",true,not core.prevention_provider(core.snapshot().session).is_empty())
		var before: Dictionary = core.actors.vital_projection(core.snapshot().session,"player")
		var origin: Vector3 = shell.placement.snapshot().position
		var count := landings.size()
		aim(origin+edge.axis*10+Vector3.UP*0.63); await frames(1); key(KEY_W,true)
		var saw_air := false
		for tick in 240:
			await host.get_tree().physics_frame
			saw_air = saw_air or shell.placement.air.airborne
			if saw_air: key(KEY_W,false)
			if landings.size() > count or not shell.ground.reason.is_empty(): break
		key(KEY_W,false); await frames(3)
		var after: Dictionary = core.actors.vital_projection(core.snapshot().session,"player")
		observations["fall_"+str(fatal)] = {"before":before,"after":after,"pose":shell.placement.snapshot(),"landings":landings.slice(count),"reason":shell.ground.reason,"core":core.snapshot(),"last":shell.ground.last}
		check("real swept fall "+str(fatal),true,saw_air)
		check("landing settles "+str(fatal),true,landings.size() > count and shell.ground.reason.is_empty())
		if landings.size() == count: return
		check("actual damaging distance "+str(fatal),true,landings[-1].damage > 0)
		check("actual death matches drop "+str(fatal),fatal,after.get("zero_health",false))
		check("landing request released "+str(fatal),true,shell.ground._landing_request.is_empty() and shell.placement.air.pending.is_empty())
		await labelled_capture("movement-fall-"+str(fatal),"Actual damaging fall — native load before fatal drop" if fatal else "Actual survivable damaging fall")
		print("PH FALL ",fatal," damage ",landings[-1].damage," distance ",landings[-1].distance," health ",after.get("current",{})," pending ",shell.placement.air.pending.size())
		if not fatal:
			# Rebuild the bounded source navigation projection at this new level.
			plan(Vector3(39,26.52,-40),0.4,0.2)

func jump_edges() -> void:
	for edge_z: float in [-38.65,-41.35]:
		var route := plan(Vector3(38.8,26.52,edge_z),0.18,0.2)
		check("stair side approach planned "+str(edge_z),true,not route.is_empty())
		if route.is_empty() or not await walk_path(route,0.08): return
		var origin: Vector3 = shell.placement.snapshot().position
		aim(origin+Vector3.LEFT*10+Vector3.UP*0.63); await frames(1)
		key(KEY_W,true); key(KEY_SPACE,true); await frames(2); key(KEY_SPACE,false)
		var saw_air := false; var safe := true
		for tick in 140:
			await host.get_tree().physics_frame
			saw_air = saw_air or shell.placement.air.airborne
			safe = safe and core.gates.safe and shell.ground.reason.is_empty()
			if not safe: break
		key(KEY_W,false); await frames(30)
		check("stair side real jump "+str(edge_z),true,saw_air)
		check("stair side contact continues "+str(edge_z),true,safe)
		observations["edge_"+str(edge_z)] = {"from":origin,"pose":shell.placement.snapshot(),"last":shell.ground.last,"safe":safe,"reason":shell.ground.reason}
		await labelled_capture("movement-side-"+str(edge_z),"Bookcase stair side ramp — real jump/contact")
		print("PH EDGE ",edge_z," ",shell.placement.snapshot().position," ",shell.ground.reason)
		if not safe: return

func support_observation() -> Dictionary:
	var p: Dictionary = shell.placement._receipts[shell.placement._state.handoff_id].policy.duplicate()
	var tuning: Dictionary = shell.ground.profile.surface
	p.margin = tuning.motion_margin
	var space: PhysicsDirectSpaceState3D = shell.placement._actor.get_world_3d().direct_space_state
	var support: Dictionary = shell.placement._ground_support(space,shell.placement.snapshot().position,p,tuning,tuning.contact_gap*3)
	var q: PhysicsShapeQueryParameters3D = shell.placement._query(shell.placement._shape.shape,shell.placement.snapshot().position,p.margin)
	q.motion = Vector3.DOWN*0.03
	var fractions := space.cast_motion(q)
	if fractions.size() == 2:
		q.transform.origin += q.motion*fractions[1]; q.motion = Vector3.ZERO
		support.raw_contact = space.get_rest_info(q)
		q.transform.origin += Vector3.DOWN*p.margin*2.0
		support.raw_deeper = space.get_rest_info(q)
	return support
func activate_door(mode_key: Key = KEY_2) -> void:
	key(mode_key,true); await frames(1); key(mode_key,false); await frames(1)
	for pressed in [true,false]:
		var event := InputEventMouseButton.new(); event.button_index = MOUSE_BUTTON_LEFT; event.pressed = pressed; event.position = host.get_viewport().get_visible_rect().get_center()
		host.get_viewport().push_input(event); await frames(1)
func sample(point: Vector3, excluded: Array[RID]) -> Vector3:
	var space: PhysicsDirectSpaceState3D = shell.dungeon_assembly.placement_space(shell.dungeon_assembly._committed.ticket)
	var ray := PhysicsRayQueryParameters3D.create(point+Vector3.UP*0.9,point-Vector3.UP*0.9,1,excluded)
	var floor_hit := space.intersect_ray(ray)
	if floor_hit.is_empty() or floor_hit.normal.y < 0.707: return Vector3.INF
	var centre: Vector3 = floor_hit.position+Vector3.UP*0.92
	var q := PhysicsShapeQueryParameters3D.new(); q.shape = shell.placement._shape.shape; q.transform.origin = centre; q.collision_mask = 1; q.exclude = excluded
	if not space.intersect_shape(q,1).is_empty():
		q.transform.origin += Vector3.UP*0.5
		if not space.intersect_shape(q,1).is_empty(): return Vector3.INF
		q.motion = Vector3.DOWN*0.5
		var fractions := space.cast_motion(q)
		if fractions.size() != 2: return Vector3.INF
		centre = q.transform.origin+q.motion*fractions[0]+Vector3.UP*0.003
		q.motion = Vector3.ZERO; q.transform.origin = centre
	if not space.intersect_shape(q,1).is_empty(): return Vector3.INF
	# A clear capsule over a thin ramp lip is not necessarily grounded. Planning
	# must retain the production footprint, rather than walking through air to
	# another individually clear sample on the other side of a staircase.
	var support: Dictionary = shell.placement._ground_support(space,centre,{"margin":0.001},shell.ground.profile.surface,0.52,1.0,null,{},excluded)
	return centre if support.ok and (support.normal.y >= 0.7071067 or support.get("connector",false)) else Vector3.INF
func plan(destination: Vector3, tolerance := 1.6, step_size := 0.4) -> Array:
	var origin: Vector3 = shell.placement.snapshot().position
	var owner: Node = shell.dungeon_assembly.mechanism_owner()
	var excluded: Array[RID] = [shell.placement._actor.get_rid()]
	for s: Dictionary in owner._states.values():
		if s.ordinary: excluded.append(s.body.get_rid())
	var first := Vector3i(0,0,roundi(origin.y/0.4)); var queue := [first]; var cursor := 0
	route_nodes = {first:origin}; route_parents = {}
	var found := Vector3i(99999,99999,99999)
	while cursor < queue.size() and queue.size() < 32000:
		var at: Vector3i = queue[cursor]; cursor += 1
		var current: Vector3 = route_nodes[at]
		if Vector2(current.x-destination.x,current.z-destination.z).length() < tolerance and absf(current.y-destination.y) < 1.0: found = at; break
		for step: Vector3i in [Vector3i(1,0,0),Vector3i(-1,0,0),Vector3i(0,1,0),Vector3i(0,-1,0)]:
			var next := at+step
			if absi(next.x) > 150 or absi(next.y) > 150: continue
			if route_nodes.has(next): continue
			var point := Vector3(origin.x+next.x*step_size,current.y-0.92,origin.z+next.y*step_size)
			var centre := sample(point,excluded)
			if not centre.is_finite() or absf(centre.y-current.y) > 0.5: continue
			next.z = roundi(centre.y/0.4)
			if route_nodes.has(next): continue
			route_nodes[next] = centre; route_parents[next] = at; queue.append(next)
	var path := []
	if found.x != 99999:
		while found != first: path.push_front(route_nodes[found]); found = route_parents[found]
		if path.is_empty(): path.append(origin)
	observations.route_plan = {"samples":queue.size(),"expanded":cursor,"points":path.size(),"from":origin,"destination":destination}
	var high := origin
	for point: Vector3 in route_nodes.values():
		if point.y > high.y: high = point
	observations.route_plan.high = high
	return path
func walk_path(path: Array, tolerance := 0.14) -> bool:
	for index in path.size():
		if not core.snapshot().ready or not core.gates.simulation():
			key(KEY_W,false)
			observations.route_stopped = {"index":index,"reason":"Live navigation ended.","state":core.snapshot()}
			return false
		var destination: Vector3 = path[index]
		var origin: Vector3 = shell.placement.snapshot().position
		var direction := Vector3(destination.x-origin.x,0,destination.z-origin.z)
		if direction.length() < tolerance: continue
		var q := PhysicsShapeQueryParameters3D.new(); q.shape = shell.placement._shape.shape; q.transform.origin = destination; q.collision_mask = 1; q.exclude = [shell.placement._actor.get_rid()]
		var space: PhysicsDirectSpaceState3D = shell.dungeon_assembly.placement_space(shell.dungeon_assembly._committed.ticket)
		if space == null:
			observations.route_stopped = {"index":index,"reason":"Current geometry unavailable."}
			return false
		var owner: Node = shell.dungeon_assembly.mechanism_owner()
		for hit: Dictionary in space.intersect_shape(q,16):
			var door: String = owner.key_for(hit.collider)
			if door.is_empty(): continue
			var s: Dictionary = owner._states[door]
			if not s.ordinary or s.open: continue
			if s.lock > 0: return false
			aim(s.node.global_transform*s.centre); await frames(2)
			var target: Dictionary = core.interactions.target()
			if target.get("target",{}).get("id") != s.id: return false
			await activate_door(); await frames(110)
			if not s.open: return false
		aim(origin+direction*4+Vector3.UP*0.63)
		await frames(1); key(KEY_W,true)
		var reached := false
		for tick in 35:
			await host.get_tree().physics_frame
			var pose: Vector3 = shell.placement.snapshot().position
			if Vector2(pose.x-destination.x,pose.z-destination.z).length() < tolerance or (pose-origin).dot(direction) >= direction.length_squared(): reached = true; break
		if not reached:
			observations.stuck_step = shell.placement._ground_last.get("result",{}).duplicate(true)
			observations.stuck_coordinator = shell.ground.last.duplicate(true)
			var p: Dictionary = shell.placement._receipts[shell.placement._state.handoff_id].policy.duplicate()
			var tuning: Dictionary = shell.ground.profile.surface
			p.margin = tuning.motion_margin
			var sweep := KinematicCollision3D.new()
			shell.placement._actor.test_move(shell.placement._actor.global_transform,direction.normalized()*0.05,sweep,p.margin*2.0)
			observations.stuck_route = shell.placement._step_route(space,shell.placement.snapshot().position,direction.normalized()*0.05,p,tuning,sweep.get_normal() if sweep.get_collision_count() > 0 else Vector3.ZERO)
		key(KEY_W,false); await frames(1)
		if not reached:
			observations.route_stopped = {"index":index,"destination":destination,"position":shell.placement.snapshot().position,"reason":shell.ground.reason}
			return false
	return true


