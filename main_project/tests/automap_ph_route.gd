extends RefCounted
## Ordinary exploration uses the real walk and door. The separate "room"
## image comparison uses a marker-only landing and normal closed discovery.
var h: RefCounted
var walking: RefCounted
func run(harness: RefCounted) -> void:
	h = harness
	var core: RefCounted = h.core; var shell: RefCounted = h.shell
	walking = preload("res://tests/ph_lift_cases.gd").new()
	walking.host = h.host; walking.shell = shell; walking.core = core; walking.sandbox = h.sandbox
	if h.stage == "room":
		await pillar_room()
		return
	var mechanisms: Node = shell.dungeon_assembly.mechanism_owner()
	if h.stage == "panel":
		var control: Dictionary = mechanisms._states["placement-00001/record-00231"]
		var panel: Dictionary = mechanisms._states["placement-00001/record-00230"]
		var target_point: Vector3 = control.node.global_transform*control.centre
		var approach: Array = walking.plan(Vector3(target_point.x,32.92,target_point.z))
		var reached_control: bool = not approach.is_empty() and await walking.walk_path(approach)
		h.check("survey reaches actual bookcase",true,reached_control)
		if not reached_control: return
		walking.aim_at(panel.node.global_transform*panel.centre)
		await h.frames(74)
		walking.aim_at(target_point)
		await h.frames(65)
		h.check("control selected",control.id,core.interactions.target().get("target",{}).get("id"))
		if not h.result().ok: return
		await show_map("panel-closed")
		await walking.activate_door()
		await h.frames(130)
		h.check("concealed panel opens",true,panel.open)
		await show_map("panel-open")
		return
	var required := ["placement-00001/record-00091"]
	if h.stage == "exploration":
		required.append_array(["placement-00001/record-00231","placement-00001/record-00230","placement-00001/record-00301","placement-00001/record-00304"])
	for key in required:
		h.check("route prerequisite actual source "+key,true,mechanisms._states.has(key))
		if not mechanisms._states.has(key): return
	var cave: Dictionary = mechanisms._states["placement-00001/record-00091"]
	h.check("ordinary cave starts with actual closed geometry",false,cave.open)
	var center: Vector3 = cave.node.global_transform*cave.centre
	var path: Array = walking.plan(Vector3(center.x,0.92,center.z))
	h.check("closed-map cave route fixture prepares",true,not path.is_empty())
	if path.is_empty(): return
	var before: int = core.automap.memory.current().discovery.size()
	var hidden := {"frames":0,"rendering":0}
	var observe := func():
		var view: Control = shell.automap_view
		hidden.frames += 1
		if is_instance_valid(view._viewport) or not view.model.is_empty() or not view._nodes.is_empty():
			hidden.rendering += 1
	if h.stage == "cave": h.host.get_tree().process_frame.connect(observe)
	if h.timing != null: h.host.physics_probe = h.timing
	var reached: bool = await walking.walk_path(path)
	if h.timing != null: h.host.physics_probe = null
	if h.stage == "cave":
		h.host.get_tree().process_frame.disconnect(observe)
		h.observations.closed_walk = hidden
		h.check("observed the closed walk",true,hidden.frames > 0)
		h.check("closed walk leaves rendering and geometry released",0,hidden.rendering)
	h.check("actual player walks toward closed source door",true,reached)
	if not reached: h.observations.route_failure = walking.observations; return
	walking.aim_at(center); await h.frames(65)
	var target: Dictionary = core.interactions.target()
	h.check("ordinary aim resolves the actual cave control",cave.id,target.get("target",{}).get("id"))
	if target.get("target",{}).get("id") != cave.id: return
	var closed_ray: Dictionary = shell.dungeon_assembly.automap_ray(core.automap._ticket,shell.view_camera.global_position,center+Vector3(2,0,0),core.placement.automap_context(core.snapshot().session,core.automap._ticket).excluded)
	h.observations.closed_door_ray = closed_ray.duplicate(true); h.observations.closed_door_ray.erase("ticket")
	var closed_count: int = core.automap.memory.current().discovery.size()
	await show_map("automap-closed-cave")
	await walking.activate_door()
	if h.stage == "live-door":
		shell.windows.no_ui_pause = true
		await h.press(KEY_V)
		var live: Control = shell.automap_view
		h.check("live viewing permits door movement",true,live.active() and core.gates.simulation())
		if live.active():
			var starting: Transform3D = cave.node.global_transform
			await h.frames(36)
			live.poll()
			var found := false
			for e: Dictionary in live.model.entries:
				if core.automap._index.segments[e.id].source != cave.key: continue
				found = e.transform.is_equal_approx(cave.node.global_transform) and live._nodes[live._entry_groups[e.id]].transform.is_equal_approx(e.transform)
				break
			h.check("an earned map door follows its actual moving node",true,found and not starting.is_equal_approx(cave.node.global_transform))
			live.close()
		shell.windows.no_ui_pause = false
		return
	await h.frames(100)
	h.check("actual ordinary control opens the source door",true,cave.open)
	if not cave.open: return
	await h.frames(70)
	await show_map("automap-open-cave")
	h.check("ordinary exploration earns additional geometry",true,core.automap.memory.current().discovery.size() > before)
	if h.stage == "cave" or h.through_cave:
		var opened_count: int = core.automap.memory.current().discovery.size()
		h.observations.cave_counts = [before,closed_count,opened_count]
		h.check("walking with map closed earns cave geometry",true,closed_count > before)
		h.check("exploration after opening the door earns more surfaces",true,opened_count > closed_count)
		h.check("closing releases the map viewport",true,shell.automap_view._viewport == null)
		return
	# Recover before a long stair leg. Waiting until the top can leave
	# too little health to survive the ordinary casting interval.
	var leg := 0
	h.observations.route_pools = []
	for waypoint: Vector3 in [Vector3(23.4,0.92,-19.2),Vector3(18.5,7.32,-16),Vector3(3.2,13.72,-11.7),Vector3(25,13.72,-25.6),Vector3(38.8,26.52,-25.6)]:
		h.write(h.sandbox.path_join("progress.json"),JSON.stringify({"phase":"ordinary stair approach","target":str(waypoint)}))
		var walked: bool = await walking.ordinary_approach(waypoint)
		h.check("ordinary mapped stair approach "+str(waypoint),true,walked)
		if not walked: h.observations.route_failure = walking.observations; return
		h.observations.route_pools.append(core.actors.vital_projection(core.snapshot().session,core.player_actor).current.duplicate())
		if not await walking.prepare_crossing(h,170+leg*2): return
		leg += 1
		await h.frames(20)
	await show_map("automap-stacked-central-hall")
	var approach: bool = await walking.ordinary_approach(Vector3(43.0,26.52,-27.9))
	h.check("real throne lever approached on foot",true,approach)
	if not approach: return
	await walking.walk_path([Vector3(42.2,26.52,-27.6)],0.07)
	var start: Vector3 = shell.placement.snapshot().position
	walking.aim_at(start+Vector3(0,0.64,4)); await h.frames(2); walking.key(KEY_W,true)
	for tick in 210:
		await h.host.get_tree().physics_frame
		if not core.snapshot().ready: break
		if shell.placement.snapshot().position.y > 27.3 and not shell.placement.air.airborne: break
	walking.key(KEY_W,false); await h.frames(4)
	var boarded: bool = core.snapshot().ready and shell.placement.snapshot().position.y > 27.3 and not shell.placement.air.airborne
	h.check("source platform boarded with ordinary movement",true,boarded)
	if not boarded:
		h.observations.board_failure = {"session":core.snapshot(),"position":shell.placement.snapshot().get("position"),"message":shell.message}
		return
	var lever: Dictionary = mechanisms._states["placement-00001/record-00301"]
	walking.aim_at(lever.node.global_transform*lever.centre); await h.frames(35)
	await walking.activate_door(); await h.frames(65)
	var plate: Dictionary = mechanisms._states["placement-00001/record-00304"]
	h.check("real source lift is currently carrying the player",true,not plate.motion.is_empty() and not shell.ground.mechanisms.attachment.is_empty())
	if plate.motion.is_empty(): return
	shell.windows.no_ui_pause = true
	await h.press(KEY_V)
	var map: Control = shell.automap_view
	h.check("live automap opens while actual lift carries",true,map.active() and core.gates.simulation())
	if not map.active(): shell.windows.no_ui_pause = false; return
	var original_y: float = shell.placement.snapshot().position.y
	await h.frames(35); map.poll()
	h.check("lift continues beneath live map input context",true,shell.placement.snapshot().position.y > original_y+0.1)
	h.check("map marker reads actual carried MOVE position",true,map.model.position.distance_to(shell.placement.snapshot().position) < 0.001)
	var matching = []
	for e: Dictionary in map.model.entries:
		if core.automap._index.segments[e.id].source == "placement-00001/record-00304": matching.append(e)
	h.check("occupied lift source has disclosed map geometry",true,not matching.is_empty())
	if not matching.is_empty(): h.check("disclosed map lift follows actual source transform",true,matching[0].transform.origin.distance_to(plate.node.global_transform.origin) < 0.001)
	if not matching.is_empty():
		var e: Dictionary = matching[0]; var anchor: Vector3 = (e.points[0]+e.points[1]+e.points[2])/3
		map.selected = {"segment":e.id,"compatibility":e.compatibility,"anchor":anchor,"position":e.transform*anchor}
		map.edit_selection(); map._editor.text = "The throne lift leads upward"; map.submit_note()
	if DisplayServer.get_name() != "headless": await h.capture(h.host,"automap-real-lift-live")
	map.close(); shell.windows.no_ui_pause = false
	var eligible: bool = await walking.wait_for_attack("moving_map")
	h.check("moving map save waits for supported combat boundary",true,eligible and not plate.motion.is_empty())
	if not eligible or plate.motion.is_empty(): return
	h.observations.map_save_settle_frames = walking.observations.moving_map_settle_frames
	shell.pause(); shell.render()
	var knowledge: Dictionary = core.automap.memory.state.duplicate(true)
	core.saves.terminal.connect(h._record_save_terminal)
	var identity: Dictionary = await h.save_named("Automap on the real source lift")
	core.saves.terminal.disconnect(h._record_save_terminal)
	h.check("ordinary moving-lift map knowledge saves through stock UI",true,not identity.is_empty())
	if identity.is_empty(): return
	h.write(h.sandbox.path_join("automap-native.json"),preload("res://scripts/save/generation_bundle.gd").json_bytes({"identity":identity,"state":knowledge}).get_string_from_utf8())
	h.write(h.sandbox.path_join("progress.json"),JSON.stringify({"phase":"moving lift native saved","identity":identity}))
	await h.resume(); await h.frames(320)
	h.check("ordinary source lift reaches its upper endpoint",true,plate.open and plate.motion.is_empty())
	if not plate.open: return
	# Reuse the delivered capsule bridge across the 12.5 cm deck gap. The
	# floor-point grid deliberately cannot plan that gap on its own.
	var exit = [Vector3(42.2,33.01,-26.7),Vector3(43.2,33.01,-26.7),Vector3(44.1,33.01,-26.7),Vector3(45.0,32.92,-26.7),Vector3(46.0,32.92,-26.7)]
	var exited: bool = await walking.walk_path(exit,0.08)
	h.check("ordinary capsule walks from lift onto upper landing",true,exited)
	if not exited: return
	# The bookcase stair is a separate route from the lower hall. Continue from
	# this course's actual saved journey, also independently selectable below.
	await h.load_slot(identity)
	if core.snapshot().ready: await bookshelf_from_save(h)
# Compare earned subdivisions by placed model. The fixture can inspect the
# actual assembly. No hidden record or bounds enter the player projection.
static func model_coverage(harness: RefCounted) -> Array:
	var owner: RefCounted = harness.core.automap
	var known: Dictionary = owner.memory.current().discovery
	var bindings: Dictionary = harness.shell.dungeon_assembly._view(owner._ticket).bindings
	var rows := []
	for key: String in owner._index.source_segments:
		var record: Dictionary = bindings[key]
		var leaves: Array = owner._index.source_segments[key]
		var earned := 0
		for id: String in leaves:
			if known.has(id): earned += 1
		if earned == 0 and not record.bounds.intersects(AABB(Vector3(5,12,-40),Vector3(22,13,25))): continue
		rows.append([key,record.record.get("model_id",-1),record.bounds.get_center(),record.bounds.size,earned,leaves.size(),owner._index.sources[key].unit])
	return rows

func check_hall_discovery(map: Control) -> void:
	var owner: RefCounted = h.core.automap
	var known: Dictionary = owner.memory.current().discovery
	h.check("hall picking matches earned surfaces",true,map._entries.size() == known.size() and map._entries.has_all(known.keys()))
	for number in [43,244,44,245]:
		var key := "placement-00001/record-%05d" % number
		h.check("entire distinct column or plinth "+key,true,known.has_all(owner._index.source_segments[key]))
	# ARCH3D 59007 has 32 risers and 31 treads. The upper passage and
	# alcove in the adjacent 58050 wing share a record with a visible floor.
	for sample: Array in [[378,"stairs",true],[335,"floor",true],[335,"passages",false]]:
		var number: int = sample[0]
		var key := "placement-00001/record-%05d" % number
		var planes: PackedInt32Array = h.shell.dungeon_assembly._map_runtime.sources[key].prototype.triangle_planes
		var inspected := 0
		var visible := 0
		for i in planes.size():
			match sample[1]:
				"stairs":
					if planes[i] >= 63: continue
				"floor":
					if planes[i] != 50: continue
				"passages":
					if planes[i] not in [41,67]: continue
			for id: String in owner._index.faces[key][i]:
				inspected += 1
				if known.has(id): visible += 1
		h.observations.room[sample[1]] = [visible,inspected]
		h.check("hall discovery of "+sample[1],true,inspected > 0 and visible == (inspected if sample[2] else 0))

## Additional visual witness for the supplied DFU pictures. Approach the
## lower pillar room on foot and turn the gameplay camera while the map is
## closed. No direct mutation of discovery, player pose or map projection.
func pillar_room() -> void:
	var shell: RefCounted = h.shell
	var core: RefCounted = h.core
	var position: Vector3 = shell.placement.snapshot().position
	var arrived := position.distance_to(Vector3(13.8,13.72,-28.8)) < 0.05
	h.check("player physically supported at the lower hall landing",true,arrived)
	h.observations.landing = position
	if not arrived: return
	var before: int = core.automap.memory.current().discovery.size()
	# Look along both lines of columns from the central aisle, then back
	# across the north wall. Each view must earn its own triangle witnesses.
	for stop: Vector3 in [Vector3(20.0,13.71,-28.8),Vector3(20.0,13.71,-22.4),position]:
		var reached: bool = await walking.ordinary_approach(stop)
		h.check("walk across the pillar hall "+str(stop),true,reached)
		if not reached:
			h.observations.room_failure = walking.observations
			return
		for target: Vector3 in [Vector3(24.28,14.3,-33.6),Vector3(23.68,14.3,-17.57),Vector3(20,14.3,-38.4),Vector3(7,14,-38.4)]:
			walking.aim_at(target)
			await h.frames(80)
			if not core.snapshot().ready:
				h.check("player survives closed-map survey",true,false)
				return
		if not await walking.prepare_crossing(h,700+roundi(stop.z)): return
	position = shell.placement.snapshot().position
	for bearing in [180,135,90,45,0,-45,-90,-135,0]:
		var forward := Vector3.FORWARD.rotated(Vector3.UP,deg_to_rad(bearing))
		walking.aim_at(position+forward*10+Vector3.UP*0.7)
		await h.frames(66)
		if not core.snapshot().ready:
			h.check("player survives closed-map turn",true,false)
			return
		if not await walking.prepare_crossing(h,500+bearing): return
	var facts: Dictionary = core.automap.memory.state.duplicate(true)
	var count: int = core.automap.memory.current().discovery.size()
	h.check("turning while closed earns additional surfaces",true,count>before)
	await h.press(KEY_V)
	var map: Control = shell.automap_view
	h.check("map opens in the pillar room",true,map.active())
	if not map.active(): return
	h.observations.room = {"position":map.model.position,"forward":map.model.forward,"eye":map.model.eye,"segments":[before,count],"slice":map.slice_y}
	h.observations.room.models = model_coverage(h)
	check_hall_discovery(map)
	if DisplayServer.get_name() != "headless":
		h.host.get_window().size = Vector2i(1276,800)
		await h.present_frames(6)
		await h.capture(h.host,"automap-pillar-north")
		for mode in ["cutout","wireframe","transparent"]:
			map.command(mode)
			await h.present_frames()
			await h.capture(h.host,"automap-pillar-"+mode)
		map.command("slice_up",false,0.24)
		await h.capture(h.host,"automap-pillar-raised")
		map.recenter()
		map.command("rotate_right",false,76.0/map.profile.camera.rotate_dps)
		map.command("tilt_down",false,0.36)
		for i in 30:
			map._zoom(map.profile.navigation.wheel_step)
			map.update_camera()
		h.observations.room.overview = [map.camera.position,map.pitch,map.distance,map.yaw]
		await h.present_frames()
		await h.capture(h.host,"automap-pillar-overview")
		map.command("grid")
		await h.capture(h.host,"automap-pillar-top")
		map.recenter()
		await h.prior_style_preview()
	h.check("pillar room views never change knowledge",true,facts == core.automap.memory.state)
	map.close()

func show_map(capture_name: String) -> void:
	var facts: Dictionary = h.core.automap.memory.state.duplicate(true)
	if h.timing != null: await h.timing.open(h,capture_name)
	else: await h.press(KEY_V)
	var map: Control = h.shell.automap_view
	h.check("real mapped route opens "+capture_name,true,map.active())
	if not map.active(): return
	h.check("opening never grants route knowledge "+capture_name,true,preload("res://scripts/data/actor_input_formats.gd").equal_input(facts,h.core.automap.memory.state))
	if h.stage == "cave":
		if capture_name == "automap-closed-cave":
			preload("res://tests/automap_micro_cases.gd").cave(h)
			var prior: Vector3 = map._visit_camera.point+map.model.origin
			h.check("closed walk refocuses from the previous camera position",true,map.center==map.model.position and map.pivot==map.center and is_equal_approx(map.distance,prior.distance_to(map.center)) and not is_equal_approx(map.distance,map.profile.camera.distance_m))
		var known: Dictionary = h.core.automap.memory.current().discovery
		var shown := {}
		for entry: Dictionary in map.model.entries: shown[entry.id] = true
		h.check("reopening presents the currently discovered segments "+capture_name,true,not known.is_empty() and shown.size() == known.size() and shown.has_all(known.keys()))
	if map.top_view: map.command("grid")
	if h.timing != null and capture_name == "automap-open-cave": await h.timing.sample(h,"explored")
	if h.stage in ["cave","live-door","panel"]:
		for suffix: String in (["00230","00231"] if h.stage=="panel" else ["00091"]):
			preload("res://tests/automap_marker_input.gd").surface(h,map,suffix,capture_name)
	if DisplayServer.get_name() != "headless": await h.capture(h.host,capture_name+"-3d")
	map.command("grid")
	if DisplayServer.get_name() != "headless": await h.capture(h.host,capture_name)
	map.close(); await h.frames(2)

func bookshelf_from_save(harness: RefCounted) -> void:
	h = harness
	var core: RefCounted = h.core; var shell: RefCounted = h.shell
	walking = preload("res://tests/ph_lift_cases.gd").new(); walking.host = h.host; walking.shell = shell; walking.core = core; walking.sandbox = h.sandbox
	await h.resume(); await h.frames(2)
	var mechanisms: Node = shell.dungeon_assembly.mechanism_owner()
	var plate: Dictionary = mechanisms._states["placement-00001/record-00304"]
	h.check("bookshelf continuation resumes the actual travelling lift",true,not plate.motion.is_empty())
	if plate.motion.is_empty(): return
	if not await walking.prepare_crossing(h,201): return
	# Leave near the saved lower height. The upper lift ledge and bookcase stair
	# are different routes; jumping from the endpoint can kill this real actor.
	# No pools, source or collision state is directly assigned by this fixture.
	var origin: Vector3 = shell.placement.snapshot().position
	h.observations.before_walkoff = {"position":origin,"health":core.actors.vital_projection(core.snapshot().session,core.player_actor)}
	walking.aim_at(origin+Vector3(-4,0.64,0)); await h.frames(1); walking.key(KEY_W,true)
	for tick in 60:
		await h.host.get_tree().physics_frame
		if shell.placement.air.airborne: break
	walking.key(KEY_W,false); await h.frames(75)
	h.check("ordinary continuation remains alive after lower walk-off",true,core.snapshot().ready)
	h.check("ordinary western walk-off reaches the original lower hall",true,not shell.placement.air.airborne and shell.placement.snapshot().position.y < 28)
	if not core.snapshot().ready or shell.placement.snapshot().position.y >= 28: return
	var approach: bool = await walking.ordinary_approach(Vector3(39,26.52,-40))
	h.check("actual player reaches the bookcase staircase base",true,approach)
	if not approach: h.observations.route_failure = walking.observations; return
	var control: Dictionary = mechanisms._states["placement-00001/record-00231"]
	var center: Vector3 = control.node.global_transform*control.centre
	var path: Array = walking.plan(Vector3(center.x,32.92,center.z),1.6,0.2)
	h.observations.bookcase_plan = walking.observations.route_plan.duplicate(true)
	h.observations.bookcase_target = {"center":center,"player":shell.placement.snapshot().position}
	if path.is_empty():
		var nearest: Array = walking.route_nodes.values(); nearest.sort_custom(func(a: Vector3,b: Vector3): return a.distance_squared_to(Vector3(center.x,32.92,center.z)) < b.distance_squared_to(Vector3(center.x,32.92,center.z)))
		h.observations.nearest_bookcase = nearest.slice(0,8)
	h.check("known bookcase staircase has a real capsule route",true,not path.is_empty())
	if path.is_empty(): return
	var walked: bool = await walking.walk_path(path,0.08)
	if not walked and core.snapshot().ready:
		var eligible: bool = await walking.wait_for_attack("bookcase")
		h.check("bookcase checkpoint waits for supported combat boundary",true,eligible)
		if not eligible: return
		core.saves.terminal.connect(h._record_save_terminal)
		var checkpoint: Dictionary = await h.save_named("Automap ordinary bookshelf approach")
		core.saves.terminal.disconnect(h._record_save_terminal)
		if not checkpoint.is_empty(): h.write(h.sandbox.path_join("automap-bookshelf-checkpoint.json"),JSON.stringify(checkpoint))
		await h.resume()
	await finish_bookcase(control,walked)
func bookshelf_at_door(harness: RefCounted) -> void:
	h = harness
	walking = preload("res://tests/ph_lift_cases.gd").new(); walking.host = h.host; walking.shell = h.shell; walking.core = h.core; walking.sandbox = h.sandbox
	await h.resume()
	var healing = preload("res://tests/ph_lift_physics_cases.gd").new()
	for i in 3:
		var vital: Dictionary = h.core.actors.vital_projection(h.core.snapshot().session,h.core.player_actor)
		if vital.current.health >= 40 or vital.current.magicka < 5: break
		if not await healing.cast(h,"starter-lesser-healing",301+i): return
	await finish_bookcase(h.shell.dungeon_assembly.mechanism_owner()._states["placement-00001/record-00231"],false)
func finish_bookcase(control: Dictionary, walked: bool) -> void:
	var core: RefCounted = h.core; var shell: RefCounted = h.shell
	var mechanisms: Node = shell.dungeon_assembly.mechanism_owner()
	var center: Vector3 = control.node.global_transform*control.centre
	var magic = preload("res://tests/ph_lift_physics_cases.gd").new()
	if not walked and core.snapshot().ready:
		# The path planner admits ordinary doors so it can reach them. Its walking
		# helper stops at locks; resolve that genuine obstacle with the player's
		# learned Open spell and ordinary interaction, then plan the remaining leg.
		var nearby: Array = mechanisms._states.values().filter(func(s): return s.ordinary and not s.open and (s.node.global_transform*s.centre).distance_to(shell.placement.snapshot().position) < 4.0)
		nearby.sort_custom(func(a,b): return (a.node.global_transform*a.centre).distance_squared_to(shell.placement.snapshot().position) < (b.node.global_transform*b.centre).distance_squared_to(shell.placement.snapshot().position))
		h.observations.blocking_doors = nearby.map(func(s): return {"key":s.key,"lock":s.lock,"position":s.node.global_transform*s.centre})
		if not nearby.is_empty():
			var door: Dictionary = nearby[0]
			var door_center: Vector3 = door.node.global_transform*door.centre
			var normal: Vector3 = door.node.global_basis.z; normal.y = 0; normal = normal.normalized()
			if normal.dot(shell.placement.snapshot().position-door_center) < 0: normal = -normal
			var vantage: Vector3 = door_center+normal*1.4; vantage.y = shell.placement.snapshot().position.y
			h.check("ordinary capsule reaches clear door-facing approach",true,await walk_focused(vantage))
			walking.aim_at(door.node.global_transform*door.centre); await h.frames(4)
			var accessible = false
			for offset: Vector3 in [Vector3.ZERO,Vector3(0,0.3,0),Vector3(0,-0.3,0),Vector3(0,0,0.3),Vector3(0,0,-0.3)]:
				walking.aim_at(door_center+offset); await h.frames(1)
				var found: Dictionary = core.interactions.target()
				if found.get("target",{}).get("id") == door.id and core.interactions._current(found.target): accessible = true; break
			h.observations.blocker_accessible = accessible
			if not accessible:
				var t: Dictionary = core.interactions.target().get("target",{})
				var physics: Dictionary = core.interactions._physics()
				var binding: Dictionary = core.interactions._bindings.get(door.id,{})
				var aim: Dictionary = shell.view.combat_aim(core.snapshot().session)
				var point = Vector3(t.get("hit",[0,0,0])[0],t.get("hit",[0,0,0])[1],t.get("hit",[0,0,0])[2])
				var ray = PhysicsRayQueryParameters3D.create(aim.origin,point,0xFFFFFFFF & ~core.interactions.TARGET_LAYER,physics.exclude)
				var obstruction: Dictionary = physics.space.intersect_ray(ray)
				h.observations.blocker_diagnostics = {"target":t,"geometry_serial":physics.serial,"scope":core.interactions._scope,"binding_incarnation":binding.get("incarnation"),"owner_current":mechanisms.target_current(t),"owns_collider":mechanisms.owns_target(door.key,binding.collider.get_ref()),"aim":aim.origin,"point":point,"obstruction":str(obstruction)}
			h.check("ordinary route can aim its blocking door",door.id,core.interactions.target().get("target",{}).get("id"))
			if core.interactions.target().get("target",{}).get("id") == door.id:
				if door.lock > 0:
					if not await magic.cast(h,"starter-open",203): return
				else: h.observations.blocker_activation = core.interactions.activate()
				await h.frames(110)
				h.observations.blocker_after = mechanisms.projection(door.key)
				h.check("ordinary activation admits the blocking door",true,door.open and door.lock == 0)
				if door.open:
					var crossing = []
					for offset: float in [0.6,0.0,-0.6,-1.4]:
						var point: Vector3 = door_center+normal*offset; point.y = shell.placement.snapshot().position.y; crossing.append(point)
					var crossed: bool = await walking.walk_path(crossing,0.08)
					h.check("actual capsule crosses the opened upper door",true,crossed)
					if crossed:
						walked = await walk_focused(Vector3(19.9,32.92,-46.625))
	h.observations.bookcase_walk = {"position":shell.placement.snapshot().position,"state":core.snapshot(),"health":core.actors.vital_projection(core.snapshot().session,core.player_actor),"stopped":walking.observations.get("route_stopped",{})}
	h.check("actual player climbs the source bookcase stair",true,walked)
	if not walked: h.observations.route_failure = walking.observations; return
	walking.aim_at(center); await h.frames(4)
	h.check("actual aim selects the original bookcase control",control.id,core.interactions.target().get("target",{}).get("id"))
	if core.interactions.target().get("target",{}).get("id") != control.id: return
	await show_map("automap-bookshelf-closed")
	await walking.activate_door()
	var panel: Dictionary = mechanisms._states["placement-00001/record-00230"]
	for tick in 125:
		await h.host.get_tree().physics_frame
		if panel.open and panel.motion.is_empty(): break
	h.check("original source control opens the actual bookshelf",true,panel.open)
	if not panel.open: return
	var passage: Array = focused_path(Vector3(7.95,32.92,-49.125))
	h.check("opened shelf exposes actual capsule passage",true,not passage.is_empty())
	if passage.is_empty(): return
	var crossed: bool = await walk_focused(Vector3(7.95,32.92,-49.125))
	h.check("ordinary capsule walks the original bookshelf passage",true,crossed)
	if not crossed: h.observations.passage_failure = {"state":core.snapshot(),"position":shell.placement.snapshot().position,"navigation":walking.observations}; return
	await h.frames(20); await show_map("automap-bookshelf-explored")
	h.observations.completed_bookcase = {"position":shell.placement.snapshot().position,"measurements":core.automap.measurements.duplicate(true)}

func walk_focused(destination: Vector3) -> bool:
	for attempt in 3:
		if not h.core.snapshot().ready: return false
		var path: Array = focused_path(destination)
		if path.is_empty(): return false
		if await walking.walk_path(path,0.08): return true
		# Living source actors can move into a prepared route. Replan from the
		# actual capsule; never disable an actor or its collision to pass the test.
		await h.frames(2)
	return false

func focused_path(destination: Vector3) -> Array:
	# Test navigation only. The broad BFS helper exhausts its sampling cap in
	# the upper hall before finding this doorway. Reuse its actual full-capsule
	# floor/support sample with a bounded goal-directed frontier, never teleport.
	var origin: Vector3 = h.shell.placement.snapshot().position
	var excluded: Array[RID] = [h.shell.placement._actor.get_rid()]
	for s: Dictionary in h.shell.dungeon_assembly.mechanism_owner()._states.values():
		if s.ordinary: excluded.append(s.body.get_rid())
	var first = Vector3i(0,0,roundi(origin.y/0.4)); var open = [first]; var nodes = {first:origin}; var costs = {first:0.0}; var parents = {}; var closed = {}; var found = first; var reached = false
	while not open.is_empty() and closed.size() < 32000:
		open.sort_custom(func(a,b): return costs[a]+nodes[a].distance_to(destination) < costs[b]+nodes[b].distance_to(destination))
		var at: Vector3i = open.pop_front()
		if closed.has(at): continue
		closed[at] = true
		var current: Vector3 = nodes[at]
		if Vector2(current.x-destination.x,current.z-destination.z).length() < 0.35 and absf(current.y-destination.y) < 0.6: found = at; reached = true; break
		for step: Vector3i in [Vector3i(1,0,0),Vector3i(-1,0,0),Vector3i(0,1,0),Vector3i(0,-1,0)]:
			var next: Vector3i = at+step
			if absi(next.x) > 150 or absi(next.y) > 150: continue
			var point: Vector3 = walking.sample(Vector3(origin.x+next.x*0.2,current.y-0.92,origin.z+next.y*0.2),excluded)
			if not point.is_finite() or absf(point.y-current.y) > 0.5: continue
			next.z = roundi(point.y/0.4)
			var cost: float = costs[at]+point.distance_to(current)
			if closed.has(next) or (costs.has(next) and costs[next] <= cost): continue
			nodes[next] = point; costs[next] = cost; parents[next] = at; open.append(next)
	var path = []
	if reached:
		while found != first: path.push_front(nodes[found]); found = parents[found]
	h.observations.focused_route = {"expanded":closed.size(),"samples":nodes.size(),"points":path.size(),"from":origin,"destination":destination}
	return path
