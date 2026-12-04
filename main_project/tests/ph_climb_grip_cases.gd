extends "res://tests/ph_climb_polish_cases.gd"
## Repeated stock-input grips at the right throne wall and offset collar starts.
func movement_review() -> void:
	select_control("Explore Privateer's Hold"); await wait_entry(); await frames(6)
	check("ordinary repeated-grip entry",true,core.snapshot().ready)
	if not core.snapshot().ready: return
	await source_collar_witness()
	var ramp_samples := []
	for x: float in [35.0,36.0,37.0,38.0]:
		for z: float in [-37.1,-38.6]:
			var q := PhysicsRayQueryParameters3D.create(Vector3(x,34,z),Vector3(x,12,z),1,[shell.placement._actor.get_rid()])
			var hit: Dictionary = shell.dungeon_assembly.placement_space(shell.dungeon_assembly._committed.ticket).intersect_ray(q)
			ramp_samples.append({"x":x,"z":z,"point":hit.get("position"),"normal":hit.get("normal")})
	observations.ramp_samples = ramp_samples
	print("BOOKCASE SIDE FLOORS ",ramp_samples)
	if movement_focus == "ramp-probe":
		await return_title()
		return
	for waypoint: Vector3 in [Vector3(23.4,0.92,-19.2),Vector3(18.5,7.32,-16),Vector3(3.2,13.72,-11.7),Vector3(25,13.72,-25.6)]:
		if not await approach(waypoint): return
	var bounds: AABB = shell.dungeon_assembly._committed.bindings["placement-00001/record-00043"].bounds
	for offset: float in [-0.35,0.0,0.35]:
		var centre := bounds.get_center()
		if not await approach(Vector3(centre.x+offset,13.72,bounds.end.z+1.2)): return
		aim(shell.placement.snapshot().position+Vector3.FORWARD*10+Vector3.UP*0.65); await frames(2)
		await climb_start("offset collar "+str(offset),16.4)
		await back_off(14.0)
	for offset: float in [-0.25,0.25]:
		var centre := bounds.get_center()
		if not await approach(Vector3(centre.x+offset,13.72,bounds.end.z+0.7)): return
		aim(shell.placement.snapshot().position+Vector3.FORWARD*10+Vector3.UP*0.65); await frames(2)
		await climb_start("airborne collar "+str(offset),16.4,true)
		await back_off(14.0)
	for waypoint: Vector3 in [Vector3(25,13.72,-25.6),Vector3(38.8,26.52,-25.6)]:
		if not await approach(waypoint): return
	for z: float in [-27.7,-29.9]:
		for trial in 3:
			if not await approach(Vector3(43.45+trial*0.05,26.52,z)): return
			aim(shell.placement.snapshot().position+Vector3.RIGHT*10+Vector3.UP*0.65); await frames(2)
			await climb_start("right throne wall "+str(z)+" trial "+str(trial),shell.placement.snapshot().position.y+1.1)
			await back_off(26.6)
	if await approach(Vector3(43.45,26.52,-29.9)):
		await near_wall_grab()
	await return_title()

func source_collar_witness() -> void:
	# Detached read-only proposals against the complete real PH composition;
	# the player is neither relocated nor driven by a second motor here.
	var surface: RefCounted = shell.ground.climbing.solver(shell.ground.last.posture)
	var pose := Vector3(23.675,15.05,-16.37)
	var initial := pose
	var contact: Dictionary = surface.probe(pose,Vector3.FORWARD)
	var held := contact.duplicate(true)
	var clear_route: bool = surface.clear(pose) and not contact.is_empty()
	check("real PH collar witness starts with clear capsule",true,clear_route)
	if not clear_route: return
	var offsets := {}; var times := []
	for frame in 100:
		if contact.is_empty(): clear_route = false; break
		offsets[str(contact.offset)] = true
		var began := Time.get_ticks_usec()
		var part: Dictionary = surface.follow(pose,contact,Vector2(0,-1),0.016)
		times.append(Time.get_ticks_usec()-began)
		clear_route = clear_route and surface.clear(part.position) and part.distance <= 0.016001
		pose = part.position; contact = part.contact
	times.sort()
	observations.source_collar_witness = {"from":initial,"to":pose,"offsets":offsets.keys(),"contact":contact,"queries":times.size(),"median_usec":times[times.size()/2],"p95_usec":times[ceili(times.size()*0.95)-1],"max_usec":times[-1]}
	var handoffs := []
	for query in 40:
		var began := Time.get_ticks_usec()
		surface.follow(initial,held,Vector2(0,-1),0.016)
		handoffs.append(Time.get_ticks_usec()-began)
	handoffs.sort()
	observations.source_collar_handoff_cost = {"queries":40,"median_usec":handoffs[20],"p95_usec":handoffs[38],"max_usec":handoffs[-1]}
	check("real PH collar sample handoff clears full capsule",true,clear_route and pose.y > initial.y+1.3 and offsets.size() > 1 and contact.record.record == "record-00043")

func near_wall_grab() -> void:
	aim(shell.placement.snapshot().position+Vector3.RIGHT*10+Vector3.UP*0.65); await frames(2)
	shell.ground.input.connection_changed(71,true)
	check("near-wall approach selects normal input controller",true,shell.ground.input.select_controller(71))
	# Slow stock analog approach stays below climb intent. Then jump at rest;
	# ordinary flight retains zero horizontal launch speed, even with Forward.
	axis(JOY_AXIS_LEFT_Y,-0.24)
	for tick in 240:
		await host.get_tree().physics_frame
		if shell.placement.snapshot().position.x >= 44.30: break
	axis(JOY_AXIS_LEFT_Y,0); await frames(3)
	var from: Vector3 = shell.placement.snapshot().position
	check("reachable wall gap exceeds one fragment",true,44.65-from.x > 0.33 and 44.65-from.x < 0.36 and not shell.ground.climbing.active())
	key(KEY_SPACE,true); await frames(1); key(KEY_SPACE,false); await frames(1)
	await climb_start("right-wall stationary airborne grab",from.y+2.0)
	await back_off(26.6)

func approach(point: Vector3) -> bool:
	var path := plan(point,0.14,0.2)
	var reached: bool = not path.is_empty() and await walk_path(path,0.07)
	check("walk to grip "+str(point),true,reached)
	return reached

func climb_start(label: String, target_y: float, jumping := false) -> void:
	var from: Vector3 = shell.placement.snapshot().position
	var trace := []; var still := 0; var previous := from
	key(KEY_W,true)
	if jumping:
		key(KEY_SPACE,true); await frames(1); key(KEY_SPACE,false)
	for tick in 600:
		await host.get_tree().physics_frame
		var position: Vector3 = shell.placement.snapshot().position
		still = still+1 if shell.ground.climbing.state.mode == "secure" and position.distance_to(previous) < 0.00001 else 0
		previous = position
		if tick%15 == 0: trace.append({"tick":tick,"pose":position,"state":shell.ground.climbing.state.duplicate(true),"last":shell.ground.last.duplicate(true)})
		if position.y > target_y or still > 45 or not shell.ground.reason.is_empty(): break
	key(KEY_W,false); await frames(2)
	observations[label] = {"from":from,"to":shell.placement.snapshot().position,"trace":trace}
	if label == "right-wall stationary airborne grab" and not shell.ground.climbing.state.contact.is_empty():
		var s: RefCounted = shell.ground.climbing.solver(shell.ground.last.posture)
		var times := []
		for i in 40:
			var began := Time.get_ticks_usec()
			s.follow(shell.placement.snapshot().position,shell.ground.climbing.state.contact,Vector2(0,-1),0.02)
			times.append(Time.get_ticks_usec()-began)
		times.sort()
		observations.wall_query_cost = {"queries":40,"median_usec":times[20],"p95_usec":times[38],"max_usec":times[-1]}
	check(label+" gains height without trapped grip",true,shell.placement.snapshot().position.y > target_y and shell.ground.climbing.state.mode == "secure" and shell.ground.reason.is_empty())
	await labelled_capture(label.replace(" ","-"),label)

func back_off(floor_y: float) -> void:
	# Normal descent first; release and back away if the physical collar/ledge
	# supplies support before the selected wall contact reaches floor level.
	key(KEY_S,true)
	for tick in 300:
		await host.get_tree().physics_frame
		if not shell.ground.climbing.active(): break
	key(KEY_S,false)
	if shell.ground.climbing.active():
		key(KEY_CTRL,true); await frames(1); key(KEY_CTRL,false)
	key(KEY_S,true)
	for tick in 180:
		await host.get_tree().physics_frame
		if not shell.placement.air.airborne and shell.placement.snapshot().position.y < floor_y and tick > 20: break
	key(KEY_S,false); await frames(3)
	check("ordinary grip backoff returns to floor",true,not shell.ground.climbing.active() and not shell.placement.air.airborne and shell.placement.snapshot().position.y < floor_y)
