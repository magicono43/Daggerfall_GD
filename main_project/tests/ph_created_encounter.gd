extends "res://tests/created_entry_cases.gd"
## A copied created-character slot. No scenario entry, synthetic clock, trace
## hashing or detailed course observer. Local bear and table starts move
## only the player. Residents keep their actual saved poses.
class InputDriver extends Node:
	var route: RefCounted
	var done := false
	func _physics_process(_delta: float) -> void:
		if done: return
		route.ticks.append({"player":route.shell.placement._actor.global_position})
		done = not route.next_leg()

func exercise(audit: RefCounted) -> void:
	if not await prepare_title(audit): return
	var saved: Dictionary = Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("created-save.json"))).value
	var hold: int = core.gates.acquire("created-observe","",["simulation","input"])
	await load_slot(saved.identity)
	check("loaded created character",true,core.snapshot().ready and saved.identity.character == core.saves.current_character())
	if not core.snapshot().ready: return
	OpeningCases.loaded(self,saved)
	var bear: bool = audit.fixture.enemy_course == "bear-stairs"
	var tables: bool = audit.fixture.enemy_course == "prop-tables"
	var mark: bool = audit.fixture.mark_hitch
	var route: RefCounted = load("res://tests/ph_bear_stairs.gd" if bear else "res://tests/ph_first_aggro.gd").new()
	if tables:
		route = load("res://tests/ph_prop_pursuit.gd").new()
		route.stage = "prop-tables"
	route.host = host
	route.shell = shell
	route.core = core
	route.scope = core.snapshot().session
	var m: Node = shell.placement
	if bear or tables:
		var sole: Vector3 = route.arrival_marker()[0]
		var start: Vector3 = sole+Vector3.UP*(m._shape.shape.height*0.5+0.01)
		var space: PhysicsDirectSpaceState3D = m._actor.get_world_3d().direct_space_state
		var surface: Dictionary = shell.ground.profile.surface
		var policy := {"margin":surface.motion_margin}
		var safe: bool = m._volume(space,m._shape.shape,start,policy) and m._ground_support(space,start,policy,surface,0.08).ok
		check("clear supported local start",true,safe)
		if not safe: return
		m._actor.global_position = start
		m._state.position = m._actor.position
		shell.view.place_origin(sole+Vector3.UP*1.55)
		if tables: shell.view.place_facing(route.scope,{"version":1,"yaw":180.0,"pitch":0.0})
	if shell._focus_hold != 0: shell.focus_changed(true)
	check("ordinary session and expected capture",true,core.quests._serial > 0 and (host.play_capture != null) == mark)
	observations.entry = [str(m._actor.global_position),core.quests._serial,core.enemies.placement._bodies.size(),core.sensing._elapsed]
	for i in 8: await RenderingServer.frame_post_draw
	var driver := InputDriver.new()
	driver.route = route
	driver.process_physics_priority = 10000
	host.add_child(driver)
	core.gates.release(hold,"created-observe")
	route.turn(0)
	var start_us := Time.get_ticks_usec()
	var last := start_us
	var draws := 0
	var marked := {}
	while not driver.done and last-start_us < 45000000:
		await RenderingServer.frame_post_draw
		draws += 1
		var now := Time.get_ticks_usec()
		if mark and route.leg >= (3 if bear else 1) and now-last >= 25000 and draws-int(marked.get("last",-20)) > 12 and marked.size() < 5:
			audit.profile_key(KEY_F6)
			marked[str(draws)] = [route.ticks.size(),route.leg,now-last]
			marked.last = draws
		last = now
	driver.free()
	route.key(KEY_W,false)
	route.key(KEY_SHIFT,false)
	if tables: route.key(KEY_A,false)
	observations.play = {"us":last-start_us,"draws":draws,"ticks":route.ticks.size(),"leg":route.leg,
		"end":str(m._actor.global_position),"markers":marked,"targets":core.sensing._targets.duplicate()}
	if tables:
		var source: Dictionary = core.world.population.state.sources.values().filter(func(s): return s.identity.placement == "placement-00001" and s.identity.record == "record-00005").front()
		var end: Vector3 = core.enemies.placement._bodies[source.actor].node.global_position
		observations.archer = [source.actor,end,core.sensing._targets.get(source.actor)]
		check("loaded archer has rounded the table",true,route.ticks.size() >= 360 and source.archetype == "dungeon-archer" and core.sensing._targets.get(source.actor) == core.player_actor and (end.x > 22.42 or end.z < -9.14))
		await capture(host,"loaded-table")
	else:
		check("ordinary approach completed",true,route.leg == (5 if bear else 10) and not core.sensing._targets.is_empty())
	if mark:
		if marked.is_empty():
			audit.profile_key(KEY_F6)
			observations.no_slow_draw = true
		for i in 6: await RenderingServer.frame_post_draw
		check("gameplay took marker",true,host.play_capture.window.marker_count > 0)
		audit.profile_key(KEY_F5)
		await RenderingServer.frame_post_draw
		check("capture detached",true,host.play_capture == null)
	observations.created_complete = true
