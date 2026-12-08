extends "res://tests/ph_population_flight_cases.gd"
## Original lower source actors, one exact historical clue per approach.
func population_gameplay() -> void:
	await super.population_gameplay()
	play_doors = shell.dungeon_assembly.mechanism_owner(); play_doors.set_physics_process(false)
	var scope: String = core.snapshot().session
	var sources: Array = core.world.population.state.sources.values()
	var actors := []
	for record: String in ["record-00111","record-00116","record-00114"]:
		actors.append(sources.filter(func(s: Dictionary): return s.identity.placement == "placement-00001" and s.identity.record == record)[0].actor)
	var door: Dictionary = play_doors._states["placement-00001/record-00205"]
	var centre: Vector3 = door.node.global_transform*door.centre
	var normal: Vector3 = door.node.global_basis.z
	check("lower actual source door opens through LOC",true,play_doors._begin(door).ok)
	await tick(30)
	var starts := {}; var samples := {}; var crossed := {}; var valid := true
	for actor: String in actors:
		starts[actor] = core.enemies.placement.projection(scope,actor).position
		samples[actor] = []; crossed[actor] = false
		var side := -1.0 if (starts[actor]-centre).dot(normal) > 0 else 1.0
		remember(actor,centre+normal*side*3.6)
	var upper: String = actors[0]
	remember(upper,starts[upper]+Vector3.LEFT*7)
	remember(actors[2],starts[upper]+Vector3(0,0,7))
	# Lower source approaches a higher clue beyond the actual aperture. The
	# full body must descend/alignment-probe beneath its header before crossing.
	var low_goal := centre+normal*3.6; low_goal.y = starts[actors[1]].y+0.8
	remember(actors[1],low_goal)
	var before: Dictionary = observations.update_phase_totals.duplicate(true)
	for step in 360:
		await tick()
		for actor: String in actors:
			var b: Dictionary = core.enemies.placement._bodies[actor]
			var p: Dictionary = core.movement.profile(actor)
			valid = valid and b.motor.contact_volume_clear(b.node.get_world_3d().direct_space_state,b.motor._shape.shape,b.node.position,p.value.surface)
			samples[actor].append([b.node.position.x,b.node.position.y,b.node.position.z])
			if (b.node.position-centre).dot(normal)*(starts[actor]-centre).dot(normal) < -0.5: crossed[actor] = true
	check("lower original flyer crosses its actual source doorway",true,crossed[actors[1]])
	check("nearby upper flyer advances through mixed ground traffic",true,samples[upper].any(func(v: Array): return Vector3(v[0],v[1],v[2]).distance_to(starts[upper]) > 1.0))
	check("higher-clue approach aligns the full body below the source lintel",true,samples[actors[1]].any(func(v: Array): return v[1] < starts[actors[1]].y-0.05 and v[1]+0.8 < centre.y+door.box.size.y*0.5))
	var ground: String = actors[2]
	check("actual nearby ground traffic advances",true,samples[ground].any(func(v: Array): return Vector3(v[0],v[1],v[2]).distance_to(starts[ground]) > 1.0))
	check("mixed current full capsules stay valid",true,valid)
	var phases := {}
	for key: String in before: phases[key] = observations.update_phase_totals[key]-before[key]
	observations.flight_mixed = {"door":door.key,"actors":actors,"starts":str(starts),"samples":samples,"crossed":crossed,"phases":phases,"ticks":360,"motion":str(core.movement._states.get(upper,{}))}

