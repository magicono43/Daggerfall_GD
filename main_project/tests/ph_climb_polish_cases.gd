extends "res://tests/ph_climbing_cases.gd"
## Focused source witnesses and player regressions for the December 4 feedback.
func run(h: Control, fixture: Dictionary) -> Dictionary:
	observations.chance_control = "Unmodified shipped vertical-slice probabilities; all real checks/RNG/practice remain active."
	return await super.run(h,fixture)
func movement_review() -> void:
	select_control("Explore Privateer's Hold"); await wait_entry(); await frames(6)
	check("ordinary polish entry",true,core.snapshot().ready)
	if not core.snapshot().ready: return
	for field: String in ["start_chance","continue_chance","grab_chance","recovery_chance"]:
		var published: Dictionary = core.actors.definitions.query("move.climb","policy","player").record
		check("shipping guaranteed "+field,true,published.value[field] == 100 and published.fields[field].provider.begins_with("@shipped"))
	if movement_focus == "footings":
		await footing_course()
		await return_title()
		return
	if movement_focus == "transitions":
		await transition_course()
		await return_title()
		return
	if movement_focus == "polish":
		await player_course()
		await return_title()
		return
	if movement_focus == "throne-lip":
		await throne_lip_course()
		await return_title()
		return
	var assembly: Node = shell.dungeon_assembly
	var thin := []; var bases := []
	for id: String in assembly._committed.bindings:
		var b: Dictionary = assembly._committed.bindings[id]
		if b.record.type != "model": continue
		var size: Vector3 = b.bounds.size
		if minf(size.x,size.z) < 0.16 and size.y > 1.0:
			thin.append({"key":id,"model":b.record.model_id,"bounds":b.bounds,"provenance":b.geometry_provenance,"record":b.record})
		if id in ["placement-00001/record-00043","placement-00001/record-00044","placement-00001/record-00244"]:
			var faces := []
			for collision: Node in assembly._live.find_children("*","CollisionShape3D",true,false):
				if not collision is CollisionShape3D or collision.get_meta("scoped_record","") != id: continue
				var index: RefCounted = collision.get_meta("climb_mesh")
				for at in range(0,index.points.size(),3):
					var a: Vector3 = collision.global_transform*index.points[at]
					var c: Vector3 = collision.global_transform*index.points[at+1]
					var d: Vector3 = collision.global_transform*index.points[at+2]
					if minf(a.y,minf(c.y,d.y)) < 16.0:
						faces.append({"a":a,"b":c,"c":d,"normal":(d-a).cross(c-a).normalized()})
			bases.append({"key":id,"model":b.record.model_id,"bounds":b.bounds,"faces":faces})
	observations.thin_models = thin; observations.pillar_bases = bases
	var banner_sources := {}
	# Exact active content context from the same resource owner; no source writes.
	for id in range(42500,42572):
		var resource: Dictionary = assembly.layouts.classic.decode_model(id)
		if not resource.ok: check("banner family source "+str(id),true,false); continue
		var geometry: Dictionary = preload("res://scripts/loc/dungeon_geometry.gd").prepare(resource)
		banner_sources[str(id)] = {"sha256":geometry.provenance.sha256,"bounds":geometry.bounds}
	observations.banner_sources = banner_sources
	check("source thin-model inventory retained",true,not thin.is_empty())
	check("source plinth and shaft triangles retained",3,bases.size())
	await return_title()

func throne_lip_course() -> void:
	for waypoint: Vector3 in [Vector3(23.4,0.92,-19.2),Vector3(18.5,7.32,-16),Vector3(3.2,13.72,-11.7),Vector3(25,13.72,-25.6),Vector3(38.8,26.52,-25.6),Vector3(43.6,26.52,-20)]:
		var path := plan(waypoint,0.16,0.2)
		var reached: bool = not path.is_empty() and await walk_path(path,0.07)
		check("ordinary throne-lip approach "+str(waypoint),true,reached)
		if not reached: return
	var from: Vector3 = shell.placement.snapshot().position
	aim(from+Vector3.RIGHT*10+Vector3.UP*0.65); await frames(2)
	var rows := []; var still := 0; var previous := from
	key(KEY_W,true)
	for tick in 900:
		await host.get_tree().physics_frame
		var position: Vector3 = shell.placement.snapshot().position
		still = still+1 if shell.ground.climbing.active() and position.distance_to(previous) < 0.00001 else 0
		previous = position
		if tick%5 == 0: rows.append({"tick":tick,"position":position,"state":shell.ground.climbing.state.duplicate(true),"last":shell.ground.last.duplicate(true)})
		if (position.x > 44.8 and position.y > 32.8 and not shell.ground.climbing.active() and not shell.placement.air.airborne) or still > 45 or not shell.ground.reason.is_empty(): break
	key(KEY_W,false); await frames(2)
	var floors := []; var surface: RefCounted = shell.ground.climbing.solver(shell.ground.last.posture)
	for x: float in [44.5,44.7,45.0,45.3]:
		var hit: Dictionary = surface.ray(Vector3(x,34.8,from.z),Vector3(x,25,from.z))
		floors.append({"x":x,"point":hit.get("position"),"normal":hit.get("normal"),"identity":shell.dungeon_assembly.climb_surface(shell.placement._state.ticket,hit) if not hit.is_empty() else {}})
	observations.throne_lip = {"from":from,"to":shell.placement.snapshot().position,"trace":rows,"floors":floors,"last":shell.ground.last.duplicate(true)}
	check("straight climb clears actual throne ledge and returns to support",true,shell.placement.snapshot().position.x > 44.8 and shell.placement.snapshot().position.y > 32.8 and not shell.ground.climbing.active() and not shell.placement.air.airborne and shell.ground.reason.is_empty())
	await labelled_capture("climb-throne-lip","Straight-up climb over the ledge above the throne banners")

func transition_course() -> void:
	for waypoint: Vector3 in [Vector3(23.4,0.92,-19.2),Vector3(18.5,7.32,-16),Vector3(3.2,13.72,-11.7),Vector3(25,13.72,-25.6),Vector3(30,13.72,-33.2)]:
		var path := plan(waypoint,0.18,0.2)
		var reached: bool = not path.is_empty() and await walk_path(path,0.07)
		check("ordinary transition approach "+str(waypoint),true,reached)
		if not reached: return
	await slope_case("giant-stair",Vector3.BACK,-31.4)
	if shell.ground.climbing.active(): return
	# The outside of this smaller staircase overlooks the lower room,13m down.
	# Approach its side rail from the actual treads rather than an imaginary
	# upper floor in that void. Stop on the ramp before its outer departure.
	for waypoint: Vector3 in [Vector3(38.8,26.52,-25.6),Vector3(39,26.52,-40),Vector3(35,29.7,-40)]:
		var path := plan(waypoint,0.18,0.2)
		var reached: bool = not path.is_empty() and await walk_path(path,0.07)
		check("ordinary second slope approach "+str(waypoint),true,reached)
		if not reached: return
	await slope_case("bookcase-stair",Vector3.BACK,-38.6)

func slope_case(label: String, heading: Vector3, edge_z: float) -> void:
	aim(shell.placement.snapshot().position+heading*10+Vector3.UP*0.65); await frames(2)
	var from: Vector3 = shell.placement.snapshot().position
	var rows := []; var still := 0; var previous := from
	key(KEY_W,true)
	for tick in 900:
		await host.get_tree().physics_frame
		var position: Vector3 = shell.placement.snapshot().position
		still = still+1 if shell.ground.climbing.active() and position.distance_to(previous) < 0.00001 else 0
		previous = position
		if tick%15 == 0: rows.append({"tick":tick,"position":position,"state":shell.ground.climbing.state.duplicate(true),"last":shell.ground.last.duplicate(true)})
		if ((position.z-edge_z)*heading.z > 0 and not shell.ground.climbing.active() and not shell.placement.air.airborne) or still > 45 or not shell.ground.reason.is_empty(): break
	key(KEY_W,false); await frames(2)
	observations[label+"_side"] = {"from":from,"to":shell.placement.snapshot().position,"trace":rows}
	check("crosses actual "+label+" side slope",true,(shell.placement.snapshot().position.z-edge_z)*heading.z > 0 and not shell.ground.climbing.active() and not shell.placement.air.airborne and shell.ground.reason.is_empty())
	await labelled_capture("climb-"+label+"-side","Climbing across the "+label+" side slope")

func player_course() -> void:
	var decorative := 0
	for identity: String in shell.dungeon_assembly._committed.bindings:
		var b: Dictionary = shell.dungeon_assembly._committed.bindings[identity]
		if b.record.type == "model" and int(b.record.model_id) >= 42500 and int(b.record.model_id) < 42572:
			check("actual banner classification "+identity,true,b.get("solidity") == "decoration")
			decorative += 1
	check("banner exceptions cover multiple actual model IDs",true,decorative > 2)
	for waypoint: Vector3 in [Vector3(23.4,0.92,-19.2),Vector3(18.5,7.32,-16),Vector3(3.2,13.72,-11.7),Vector3(25,13.72,-25.6),Vector3(38.8,26.52,-25.6)]:
		var path := plan(waypoint,0.18,0.2)
		var reached: bool = not path.is_empty() and await walk_path(path,0.07)
		check("ordinary feedback route "+str(waypoint),true,reached)
		if not reached: return
	await banner_case(-20.0)
	await banner_case(-24.4,true)

func banner_case(z: float, continued := false) -> void:
	if continued:
		key(KEY_A,true)
		for tick in 360:
			await host.get_tree().physics_frame
			if shell.placement.snapshot().position.z <= z+0.06 or shell.ground.climbing.state.mode != "secure": break
		key(KEY_A,false)
		check("ordinary wall traversal reaches second banner",true,absf(shell.placement.snapshot().position.z-z) < 0.08 and shell.ground.climbing.state.mode == "secure")
		key(KEY_S,true)
		for tick in 240:
			await host.get_tree().physics_frame
			if shell.placement.snapshot().position.y < 29.0 or shell.ground.climbing.state.mode != "secure": break
		key(KEY_S,false); await frames(2)
		check("second banner starts below its upper edge",true,shell.placement.snapshot().position.y < 29.0 and shell.ground.climbing.state.mode == "secure")
	else:
		var path := plan(Vector3(43.6,26.52,z),0.14,0.2)
		var reached: bool = not path.is_empty() and await walk_path(path,0.07)
		check("walk to throne-side banner",true,reached)
		if not reached: return
	var from: Vector3 = shell.placement.snapshot().position
	aim(from+Vector3.RIGHT*10+Vector3.UP*0.65); await frames(2)
	key(KEY_W,true)
	var stalled := 0; var trace := []; var previous: Vector3 = from
	for tick in 720:
		await host.get_tree().physics_frame
		var position: Vector3 = shell.placement.snapshot().position
		if shell.ground.climbing.state.mode == "secure" and position.y > from.y+0.1:
			stalled = stalled+1 if position.distance_to(previous) < 0.00001 else 0
		if tick%15 == 0: trace.append({"tick":tick,"pose":position,"mode":shell.ground.climbing.state.mode,"motion":shell.ground.last.duplicate(true)})
		previous = position
		if position.y > 31.7 or stalled > 45 or not shell.ground.reason.is_empty(): break
	key(KEY_W,false); await frames(2)
	var observed := {"from":from,"to":shell.placement.snapshot().position,"trace":trace,"state":shell.ground.climbing.state.duplicate(true),"reason":shell.ground.reason}
	observations["banner_player_"+str(z)] = observed
	if z == -20.0: observations.banner_player = observed
	var s: RefCounted = shell.ground.climbing.solver(shell.ground.last.posture)
	var costs := []
	if not shell.ground.climbing.state.contact.is_empty():
		for i in 40:
			var started := Time.get_ticks_usec()
			s.follow(shell.placement.snapshot().position,shell.ground.climbing.state.contact,Vector2(0,-1),0.02)
			costs.append(Time.get_ticks_usec()-started)
		costs.sort()
		var measured := {"queries":40,"median_usec":costs[20],"p95_usec":costs[38],"maximum_usec":costs[-1]}
		observations["banner_cost_"+str(z)] = measured
		if z == -20.0: observations.banner_query_cost = measured
	check("source banner does not trap climb below its upper edge",true,shell.placement.snapshot().position.y > 31.7 and shell.placement.snapshot().position.y > from.y+(2.5 if continued else 4.5) and shell.ground.climbing.state.mode == "secure" and shell.ground.reason.is_empty())
	await labelled_capture("climb-banner-feedback-"+str(z),"Wall climb through thin throne-banner decoration")
	if not continued: return
	key(KEY_S,true)
	for tick in 1600:
		await host.get_tree().physics_frame
		if not shell.ground.climbing.active(): break
	key(KEY_S,false); await frames(3)
	observations.banner_exit = {"pose":shell.placement.snapshot(),"climb":shell.ground.climbing.state.duplicate(true),"air":shell.placement.air.snapshot(),"last":shell.ground.last.duplicate(true),"core":core.snapshot()}
	if shell.ground.climbing.active():
		# If solid furniture obstructs descent, the normal wall exit supplies an
		# outward impulse; ordinary unenhanced flight has no free air steering.
		key(KEY_SPACE,true); await frames(1); key(KEY_SPACE,false)
		key(KEY_S,true)
		for tick in 120:
			await host.get_tree().physics_frame
			if not shell.placement.air.airborne and shell.placement.snapshot().position.x < 42.8: break
		key(KEY_S,false); await frames(3)
	check("banner exit respects solid throne and returns to support",true,not shell.ground.climbing.active() and not shell.placement.air.airborne and shell.ground.reason.is_empty())

func footing_course() -> void:
	for waypoint: Vector3 in [Vector3(23.4,0.92,-19.2),Vector3(18.5,7.32,-16),Vector3(3.2,13.72,-11.7),Vector3(25,13.72,-25.6)]:
		var path := plan(waypoint,0.18,0.2)
		check("walk to footing room "+str(waypoint),true,not path.is_empty() and await walk_path(path,0.07))
	var stages := []
	for identity: String in ["placement-00001/record-00043","placement-00001/record-00244"]:
		var bounds: AABB = shell.dungeon_assembly._committed.bindings[identity].bounds
		var centre := bounds.get_center()
		for side: String in ["front","side"]:
			var point := Vector3(centre.x,13.72,bounds.end.z+1.2) if side == "front" else Vector3(bounds.position.x-1.2,13.72,centre.z)
			var path := plan(point,0.16,0.2)
			check("walk to actual plinth "+identity+side,true,not path.is_empty() and await walk_path(path,0.07))
			aim(Vector3(centre.x,20,centre.z)); await frames(2)
			var began := -1; var ended := -1; var route := {}; var old_mode := ""
			var stopped := 0; var last_position: Vector3 = shell.placement.snapshot().position
			key(KEY_W,true)
			for tick in 600:
				await host.get_tree().physics_frame
				var mode: String = shell.ground.climbing.state.mode
				var position: Vector3 = shell.placement.snapshot().position
				if mode == "top-out" and old_mode != mode:
					began = tick; route = shell.ground.climbing.rappel.duplicate(true)
				if began >= 0 and mode != "top-out" and old_mode == "top-out": ended = tick
				old_mode = mode
				stopped = stopped+1 if mode == "secure" and position.distance_to(last_position) < 0.00001 else 0
				last_position = position
				if position.y > 16.4 or stopped > 60 or not shell.ground.reason.is_empty(): break
			key(KEY_W,false); await frames(2)
			stages.append({"source":identity,"side":side,"began":began,"ended":ended,"route":route,"pose":shell.placement.snapshot().position,"state":shell.ground.climbing.state.duplicate(true),"last":shell.ground.last.duplicate(true),"reason":shell.ground.reason})
			check("plinth and angled collar cleared "+identity+side,true,shell.placement.snapshot().position.y > 16.4 and shell.ground.climbing.state.mode == "secure" and shell.ground.reason.is_empty())
			check("lip uses faster published positioning "+identity+side,true,not route.is_empty() and route.speed == shell.ground.climbing.policy.top_out_speed and ended > began and ended-began <= ceili(route.duration*60)+2)
			await labelled_capture("climb-footing-"+identity.get_file()+"-"+side,"Actual square plinth and angled pillar collar — "+side)
			key(KEY_S,true)
			for tick in 500:
				await host.get_tree().physics_frame
				if not shell.ground.climbing.active(): break
			key(KEY_S,false)
			if shell.ground.climbing.active(): key(KEY_CTRL,true); await frames(1); key(KEY_CTRL,false); await frames(100)
			key(KEY_S,true)
			for tick in 180:
				await host.get_tree().physics_frame
				if shell.placement.snapshot().position.y < 14.0 and not shell.placement.air.airborne: break
			key(KEY_S,false); await frames(3)
			check("footing returns to ordinary ground "+identity+side,true,not shell.ground.climbing.active() and not shell.placement.air.airborne and shell.placement.snapshot().position.y < 14.0)
	observations.footing_stages = stages
