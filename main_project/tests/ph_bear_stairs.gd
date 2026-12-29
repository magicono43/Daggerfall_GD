extends "res://tests/ph_enemy_course.gd"
## Direct marker at the border slope. All enemies, geometry and doors stay stock.
const FOOT := Vector3(32.6,12.8,3.2)
const ROUTE := [Vector2(22.4,3.2),Vector2(22.4,16),Vector2(16,16),Vector2(16,3.2),Vector2(9.6,3.2)]
const YAW := [-90.0,180.0,-90.0,0.0,-90.0,180.0]
var bear := ""
const CLOSET := "placement-00003/record-00051"
var activation := false
var frame_centre: Vector3
var initial_side: float
var clearance := 0
var overshoot := 0.0
var valid_capsule := true
var surface: Dictionary

func arrival_marker() -> Array: return [FOOT,Vector3.LEFT]

func ready_pair() -> bool:
	if not super.ready_pair(): return false
	bear = observations.markers.get("placement-00003/record-00025","")
	if observations.residents.get(bear,[""])[0] != "dungeon-grizzly-bear": bear = ""
	var door: Dictionary = play_doors._states.get("placement-00003/record-00051",{})
	check("stock grizzly and closed closet",true,not bear.is_empty() and not door.is_empty() and not door.open)
	observations.bear = bear
	return not bear.is_empty() and not door.is_empty() and not door.open

func turn(next: int) -> void:
	if activation:
		leg = 6
		action = "approach"
		key(KEY_W,true)
		return
	if leg >= 0: key(KEY_W,false)
	leg = next
	action = "walk" if leg < ROUTE.size() else "wait"
	shell.view.place_facing(scope,{"version":1,"yaw":YAW[leg],"pitch":0.0})
	if leg < ROUTE.size(): key(KEY_W,true)


func next_leg() -> bool:
	if activation: return continue_door()
	var point: Vector3 = shell.placement._actor.global_position
	if leg == ROUTE.size():
		dwell += 1
		if dwell == 90: return false
	elif Vector2(point.x,point.z).distance_to(ROUTE[leg]) < 0.16: turn(leg+1)
	if ticks.size() > 50 and leg < ROUTE.size() and point.distance_to(ticks[-51].player) < 0.03: return false
	return ticks.size() < 1020 and core.snapshot().status != "dead" and core.gates.simulation()


func encounter() -> void:
	await course()
	if leg < ROUTE.size(): key(KEY_W,false)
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
	if leg == ROUTE.size() and dwell == 90:
		if host.fixture.get("player_door",false): await player_door()
		else: await open_closet()


## Separate natural window, with a real Grab press and release. Keep the
## controlled LOC comparison available independently at the original pose.
func player_door() -> void:
	var door: Dictionary = play_doors._states[CLOSET]
	var body: Dictionary = core.enemies.placement._bodies[bear]
	frame_centre = door.node.global_transform*door.centre
	initial_side = signf(body.node.global_position.x-frame_centre.x)
	surface = core.movement.profile(bear).value.surface
	activation = true
	window = "door-"
	ticks = []
	trace = []
	complete_trace = []
	events = []
	peak = 0
	await course()
	write(sandbox.path_join("door.json"),JSON.stringify(ticks))
	var slack: float = door.box.size.x*0.5-body.motor._shape.shape.radius
	observations.crossing = {"clear":clearance,"overshoot":overshoot,"slack":slack,"centre":frame_centre}
	check("player opened closet and motion settled",true,door.open and door.motion.is_empty())
	check("bear cleared jamb and recovered",true,clearance > 0 and ticks.size() >= clearance+60 and overshoot <= slack)
	check("valid capsule throughout crossing",true,valid_capsule)
	await capture(host,"closet-open")

func continue_door() -> bool:
	var door: Dictionary = play_doors._states[CLOSET]
	var body: Dictionary = core.enemies.placement._bodies[bear]
	var pos: Vector3 = body.node.global_position
	valid_capsule = valid_capsule and body.motor.contact_volume_clear(body.node.get_world_3d().direct_space_state,body.motor._shape.shape,pos,surface)
	if clearance == 0:
		overshoot = maxf(overshoot,(frame_centre.x-pos.x)*initial_side)
		if pos.z < frame_centre.z-0.45: clearance = ticks.size()
	var state := [door.open,not door.motion.is_empty(),pos,clearance]
	ticks.back().door = state
	complete_trace.append(JSON.stringify(state))
	match ticks.size():
		19:
			key(KEY_W,false)
			var delta: Vector3 = frame_centre-shell.view.combat_aim(scope).origin
			look(rad_to_deg(atan2(delta.x,-delta.z)),-rad_to_deg(asin(delta.normalized().y)))
			key(KEY_2,true)
			action = "grab"
		20: key(KEY_2,false)
		21: grab_edge(true); action = "click"
		22: grab_edge(false); key(KEY_S,true); action = "retreat"
		48: key(KEY_S,false); action = "wait"
	if not door.motion.is_empty(): leg = 7
	elif door.open: leg = 8 if clearance == 0 else 9
	return ticks.size() < 180 and core.gates.simulation() and (clearance == 0 or ticks.size() < clearance+60 or leg != 9)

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
