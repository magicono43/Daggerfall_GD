extends "res://tests/ph_population_flight_cases.gd"
## The stock fixed orc plus two historical border approaches. The DFU
## level-one pool no longer rolls orcs. Bind just the needed marker flags
## in this disposable profile. Leave all geometry, locks and AI untouched.
func before_population_prepare(_fixture: Dictionary) -> bool:
	var stock: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/caster_population.json"))
	var profile: Dictionary = stock.entries.filter(func(e: Dictionary): return e.id == "ground-melee-baseline")[0].value
	var slots: Array = profile.classic_candidates
	for slot: Dictionary in slots:
		if int(slot.flag) in [4,6]: slot.archetype = "dungeon-orc"
	var patch := {"candidates":slots,"correlation":"classic-flags","provenance":{"source":"Door fixture with orcs at flags 4 and 6"}}
	write(host.controller.mods.root.path_join("Overrides/orc-doors.json"),JSON.stringify({
		"domain":"npc.archetypes","path":"catalog","operation":"patch",
		"entries":[{"id":"ground-melee-baseline","value":patch}]}))
	return true

## A single historical clue per pair isolates opening from detection.
func population_gameplay() -> void:
	play_doors = shell.dungeon_assembly.mechanism_owner(); play_doors.set_physics_process(false)
	if stage == "door-crowd":
		await exercise_crowd()
		return
	var scope: String = core.snapshot().session
	var pairs := []
	for source: Dictionary in core.world.population.state.sources.values():
		if source.get("archetype") != "dungeon-orc" or source.status != "assigned": continue
		var pose: Dictionary = core.enemies.placement.sensory_pose(scope,source.actor,core.world._ticket)
		for door: Dictionary in play_doors._states.values():
			if not door.ordinary or door.open or door.lock != 0: continue
			var centre: Vector3 = door.node.global_transform*door.centre
			var distance: float = centre.distance_to(pose.position)
			if absf(centre.y-pose.position.y) > 1 or distance < 2.2 or distance > 8: continue
			var toward: Vector3 = centre-pose.position; toward.y = 0
			var target := centre+toward.normalized()*3; target.y = pose.position.y
			var query := {"session":scope,"actor":source.actor,"layout_ticket":core.world._ticket,"position":pose.position,"destination":target}
			var hit: Dictionary = play_doors.npc_route_door(query)
			if hit.ok and hit.get("found",false) and hit.id == door.id and core.sensing.presentation_target(scope,source.actor).is_empty(): pairs.append({"actor":source.actor,"source":source.identity,"key":door.key,"distance":distance,"target":target,"centre":centre,"start":pose.position})
	pairs.sort_custom(func(a: Dictionary,b: Dictionary): return a.distance > b.distance)
	observations.orc_door_candidates = FlightVectors.encode(pairs)
	check("original far orc has a closed useful door beyond opening reach",true,not pairs.is_empty())
	if pairs.is_empty(): return
	observations.orc_door_results = []
	for approach: Array in [["00005","00056","00063"],["00002","00027","00032"],["00001","00004","00199"]]:
		var block := "placement-"+str(approach[0])
		var door_key := block+"/record-"+str(approach[2])
		var matches := pairs.filter(func(p: Dictionary): return p.source.placement == block and p.source.record == "record-"+approach[1] and p.key == door_key)
		check("original approach available at "+door_key,1,matches.size())
		if matches.size() == 1: await exercise_pair(matches[0])
	write(sandbox.path_join("orc-door-diagnosis.json"),JSON.stringify(FlightVectors.encode(observations.orc_door_results),"  "))
func exercise_pair(pair: Dictionary) -> void:
	var scope: String = core.snapshot().session
	var door: Dictionary = play_doors._states[pair.key]
	observations.blocked_door = {}
	var revision: int = door.revision
	await tick(30)
	check("unaware original orc does not open arbitrary door",revision,door.revision)
	remember(pair.actor,pair.target)
	var sample: int = core.sensing._tracks[pair.actor][core.player_actor].observation.simulation_ns
	for step in 225:
		await tick()
		var movement: Dictionary = core.movement._states.get(pair.actor,{})
		if movement.get("result",{}).get("kind") == "blocked_wait" and observations.get("blocked_door",{}).is_empty(): observations.blocked_door = movement.result.duplicate(true)
		if door.open or not door.motion.is_empty(): break
	check("aware far orc autonomously opens original unlocked door",true,door.revision > revision and (door.open or not door.motion.is_empty()))
	check("opening cannot refresh historical awareness",sample,core.sensing._tracks[pair.actor][core.player_actor].observation.simulation_ns)
	var pose: Dictionary = core.enemies.placement.sensory_pose(scope,pair.actor,core.world._ticket)
	var query := {"session":scope,"actor":pair.actor,"layout_ticket":core.world._ticket,"position":pose.position,"destination":pair.target}
	var ray := PhysicsRayQueryParameters3D.create(pose.position,pair.target); ray.exclude = [pose.rid]; ray.hit_from_inside = true
	var hit: Dictionary = shell.dungeon_assembly.placement_space(core.world._ticket).intersect_ray(ray)
	var contact := {"point":hit.get("position"),"collider":str(hit.get("collider")),"door_key":play_doors.key_for(hit.get("collider")),"record":shell.dungeon_assembly._hit_record(hit.get("collider"),int(hit.get("shape",0))) if not hit.is_empty() else ""}
	observations.orc_door_result = FlightVectors.encode({"pair":pair,"pose":core.enemies.placement.projection(scope,pair.actor),"door":play_doors.projection(pair.key),"movement":core.movement._states.get(pair.actor,{}),"sensing":core.sensing.movement_intent(scope,pair.actor),"route_query":play_doors.npc_route_door(query),"contact":contact,"first_blocked":observations.get("blocked_door",{})})
	await tick(30)
	check("orc-opened source door completes motion",true,door.open and door.motion.is_empty())
	var crossed := false
	var valid := true
	var direction: Vector3 = (pair.target-pair.centre).normalized()
	for step in 140:
		await tick()
		var body: Dictionary = core.enemies.placement._bodies[pair.actor]
		valid = valid and body.motor.contact_volume_clear(body.node.get_world_3d().direct_space_state,body.motor._shape.shape,body.node.global_position,core.movement.profile(pair.actor).value.surface)
		if (body.node.position-pair.centre).dot(direction) > 0.45: crossed = true; break
	check("original orc physically crosses its opened doorway",true,crossed)
	check("orc doorway traversal preserves its actual capsule",true,valid)
	observations.orc_door_result.crossed = crossed
	observations.orc_door_result.final_pose = FlightVectors.encode(core.enemies.placement.projection(scope,pair.actor))
	observations.orc_door_results.append(observations.orc_door_result.duplicate(true))
	if DisplayServer.get_name() != "headless": await capture_pair(pair)
func capture_pair(pair: Dictionary) -> void:
	var viewport: Viewport = host.get_viewport()
	var binding = preload("res://scripts/av/view_camera.gd")
	var previous: Dictionary = viewport.get_meta(binding.KEY,{})
	var camera := Camera3D.new(); shell.view.camera.get_parent().add_child(camera)
	camera.global_position = pair.start+Vector3.UP*0.6; camera.look_at(pair.centre+Vector3.UP*0.4); camera.make_current()
	binding.bind(viewport,camera,camera)
	await frames(3); await RenderingServer.frame_post_draw
	viewport.get_texture().get_image().save_png(sandbox.path_join("orc-open-door-"+pair.source.placement+".png"))
	if previous.is_empty(): viewport.remove_meta(binding.KEY)
	else: viewport.set_meta(binding.KEY,previous)
	shell.view.camera.make_current(); camera.free()

## Two abreast, one behind. Same live capsules, corridor and movement
## scheduler as normal play. Start the leaf via LOC and set the initial
## positions and clue once. Ordinary autonomous opening is tested above.
func exercise_crowd() -> void:
	var placement: Node = core.enemies.placement
	var actors := []
	for source: Dictionary in core.world.population.state.sources.values():
		if source.get("archetype") != "dungeon-orc" or source.status != "assigned": continue
		var key: String = source.identity.placement+"/"+source.identity.record
		if key in ["placement-00001/record-00004","placement-00002/record-00027","placement-00005/record-00056"]:
			actors.append(source.actor)
	actors.sort()
	check("three resident orcs",3,actors.size())
	if actors.size() != 3: return
	var door: Dictionary = play_doors._states["placement-00001/record-00199"]
	var centre: Vector3 = door.frame.origin
	var opened: bool = door.lock == 0 and not door.open and play_doors._begin(door).ok
	check("unlocked source door begins opening",true,opened)
	if not opened: return
	var space: PhysicsDirectSpaceState3D = shell.dungeon_assembly.placement_space(core.world._ticket)
	var starts := [Vector2(22,-3.65),Vector2(22,-2.75),Vector2(21.15,-3.2)]
	var goal := Vector3(32,26.535,-3.2)
	var surfaces := []
	for i in actors.size():
		var actor: String = actors[i]
		var body: Dictionary = placement._bodies[actor]
		var point := Vector3(starts[i].x,goal.y,starts[i].y)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(point,point-Vector3.UP*1.2,1))
		var floor_ok: bool = not hit.is_empty() and hit.normal.y > 0.99 and absf(hit.position.y-25.6) < 0.01
		check("level floor at start "+str(i),true,floor_ok)
		if not floor_ok: return
		point.y = hit.position.y+body.body.height*0.5+0.01
		body.node.global_position = point; body.position = point
		body.node.look_at(goal); body.node.force_update_transform()
		placement._index_body(actor); placement._invalidate_pose(actor)
		core.sensing.relevance.wake(actor)
		surfaces.append(core.movement.profile(actor).value.surface)
	await host.get_tree().physics_frame
	for i in actors.size():
		var body: Dictionary = placement._bodies[actors[i]]
		var ready: bool = body.motor.contact_volume_clear(space,body.motor._shape.shape,body.position,surfaces[i])
		check("clear start "+str(i),true,ready)
		if not ready: return
		remember(actors[i],goal)
	var crossed := [0,0,0]
	var path := []
	var valid := true
	var gap := INF
	var searches := 0
	var yielded := 0
	core.movement.measure_updates = true
	placement.measure_motion = true
	for step in 180:
		placement.motion_costs.clear()
		await tick(1,1.0/60.0)
		var row := []
		for i in actors.size():
			var actor: String = actors[i]
			var body: Dictionary = placement._bodies[actor]
			var p: Vector3 = body.node.global_position
			var shape: CapsuleShape3D = body.motor._shape.shape
			valid = valid and body.motor.contact_volume_clear(space,shape,p,surfaces[i])
			for j in i:
				var other: Dictionary = placement._bodies[actors[j]]
				gap = minf(gap,Vector2(p.x-other.position.x,p.z-other.position.z).length()-shape.radius-other.motor._shape.shape.radius)
			var cost: Dictionary = placement.motion_costs.get(actor,{})
			var result: Dictionary = core.movement._states.get(actor,{}).get("result",{})
			if crossed[i] == 0:
				searches += cost.get("searches",0)
				if result.get("kind") == "doorway_yield": yielded += 1
			row.append([p.x,p.z,result.get("tactic",result.get("kind","")),cost.get("segments",0),cost.get("searches",0),core.movement.update_measurements.get(actor,{}).get("usec",0)])
			# The narrow walls extend to X=27.2 beyond the leaf.
			if crossed[i] == 0 and p.x-shape.radius > 27.2: crossed[i] = step+1
		path.append(row)
		if not crossed.has(0): break
	core.movement.measure_updates = false
	placement.measure_motion = false
	observations.crowd = {"centre":str(centre),"actors":actors,"crossed":crossed,"gap":gap,"path":path,"searches":searches,"yields":yielded}
	# A fast group can clear the entire passage before the leaf settles.
	for i in 90:
		if door.open and door.motion.is_empty(): break
		await tick(1,1.0/60.0)
	check("door finished opening",true,door.open and door.motion.is_empty())
	check("full bodies stay clear",true,valid and gap >= -0.00001)
	check("all three leave the narrow passage",false,crossed.has(0))
	check("the group gives way without long detours",true,yielded > 0 and searches == 0)
