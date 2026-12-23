extends RefCounted
const Loc = preload("res://scripts/loc/location_assembly.gd")
const HOST := "packs/ph#exterior"
const CRYPT := "packs/classic#place-04131"
const NEAR := "packs/classic#place-04311"
const LARGE := "packs/classic#place-04467"
const ORSINIUM := "packs/classic#place-08437"

const Mods = preload("res://tests/ph_crossing_mods.gd")

static func install(h) -> bool:
	var mods: RefCounted = h.host.controller.mods
	var root: String = mods.root.path_join("Mods/Gates")
	var installed := {NEAR:{"profile":"classic-dungeon-1","outside_distance":1.8}}
	var loose := {NEAR:{"outside_distance":2.25 if h.stage == "rdb-changed" else 2.0}}
	if not Mods._put(root.path_join("rules.json"),_patch(installed)): return false
	if not Mods._put(root.path_join("mod.json"),{"manifest_version":1,"id":"gates","version":"1.0.0",
			"name":"Gates","capabilities":["data.dungeon-crossing-v1"],"content":["rules.json"]}): return false
	if not Mods._put(mods.root.path_join("Overrides/entrance.json"),_patch(loose)): return false
	return Mods._enable(mods,"gates")

static func _patch(sites: Dictionary) -> Dictionary:
	return Mods.envelope(Mods.DOMAIN,"packs/ph","patch",[{"id":"entrance","value":{"dungeon_rules":{"sites":sites}}}])

func inputs(h) -> void:
	var loc: Node = h.core.world._assembly()
	var registry: RefCounted = loc.registry
	h.observations.examples = {}
	for probe in [[CRYPT,5,1],[NEAR,8,2],[LARGE,14,1]]:
		var site: String = probe[0]
		var t := Time.get_ticks_usec()
		var doors: Dictionary = registry.point_query("world.arrivals",{"layout":site,"side":"dungeon"})
		h.observations.examples[site] = {"routes":doors,"gates_usec":Time.get_ticks_usec()-t}
		h.check("published gates "+site,probe[2],doors.get("routes",[]).size())
		if not h.result().ok: return
		var entrance: Dictionary = doors.routes[0].entrance
		var area: Dictionary = registry.point_query("world.arrivals",{"op":"area","host":HOST,"id":site+"/"+entrance.placement})
		h.check("paired exterior "+site,true,area.ok and area.dungeon.connected and area.portals.has(entrance))
		t = Time.get_ticks_usec()
		var input: Dictionary = loc.layouts.location_inputs(registry,site)
		var row: Dictionary = h.observations.examples[site]
		row.derive_usec = Time.get_ticks_usec()-t
		if not input.ok: row.issue = input
		h.check("generated "+site,true,input.ok and input.data.has("classic_dungeon"))
		if not h.result().ok: return
		if h.stage == "rdb-mod":
			h.check("installed encounter "+site,"classic-dungeon-1" if site == NEAR else "classic-dungeon-"+str(int(doors.type)),doors.rules.profile)
			h.check("loose offset "+site,2.0 if site == NEAR else 1.5,doors.routes[0].outside_distance)
			h.check("effective actor mappings "+site,true,input.data.population.sources.any(func(s: Dictionary):
				return s.selection.kind == "profile" and s.selection.id == doors.rules.profile))
		row.context = input.data.context
		row.placements = input.data.dungeon.placements
		row.selected = input.data.classic_dungeon.secrets.size()
		row.enemies = input.data.population.sources.size()
		row.treasure = input.data.treasure.size()
		h.check("signed RDB grid "+site,probe[1],row.placements.size())
		h.check("all returns "+site,probe[2],input.data.arrivals.routes.size())
		h.check("encounter binding "+site,true,row.enemies > 0)
		input.data.arrivals.clear()
		t = Time.get_ticks_usec()
		var again: Dictionary = loc.layouts.location_inputs(registry,site)
		row.again_usec = Time.get_ticks_usec()-t
		h.check("detached "+site,true,again.ok and not again.data.arrivals.is_empty())
	h.check("cemetery enemies",16,h.observations.examples[CRYPT].enemies)
	h.check("cemetery loot",1,h.observations.examples[CRYPT].treasure)
	h.check("forged gate",false,registry.point_query("world.arrivals",{"site":NEAR,"doorway":"rdb-wrong"}).ok)

func geometry(h) -> void:
	var loc: Node = h.core.world._assembly()
	var before: Dictionary = h.core.world.presence(h.core.gates.session)
	h.observations.scenes = {}
	for site in [CRYPT,NEAR,LARGE,ORSINIUM]:
		var routes: Dictionary = loc.registry.point_query("world.arrivals",{"layout":site,"side":"dungeon"})
		h.check("published "+site,true,routes.ok and not routes.routes.is_empty())
		if not h.result().ok: return
		if site == ORSINIUM:
			var corrected: Dictionary = loc.layouts.location_inputs(loc.registry,site)
			if not corrected.ok: h.observations.orsinium = corrected
			h.check("Orsinium grid prepared",true,corrected.ok)
			if not corrected.ok: return
			var cap: Dictionary = corrected.data.dungeon.placements[13]
			h.check("original Orsinium border",[-1,-1],cap.get("source_grid"))
			h.check("corrected Orsinium border",[-1,-2],cap.grid)
		var route: Dictionary = routes.routes.back()
		var viewport := SubViewport.new()
		viewport.own_world_3d = true
		viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		loc.add_child(viewport)
		var worker := Loc.new()
		worker.core = h.core
		worker.layouts = loc.layouts
		worker.registry = loc.registry
		worker.geography = loc.geography
		worker.variants = loc.variants
		worker.presentation = loc.presentation
		viewport.add_child(worker)
		var request := {"id":"remote-dungeon","requester":"world-area","session":h.core.gates.session,
			"core_ticket":{},"content_ticket":loc.registry.content_ticket(),"preparation":"world-arrival-v1",
			"layout":site,"arrival":{"kind":"doorway","route":route.arrival,"doorway":route.doorway}}
		var read: Dictionary = worker.begin(request)
		var ticket: Dictionary = read.get("ticket",{})
		while read.get("kind") == "staging": read = worker.step(ticket)
		if read.get("kind") == "staged": read = await worker.finish(ticket)
		var live: bool = read.ok and worker.registered(ticket)
		var row := {"status":read.get("kind"),"reason":read.get("reason"),"cost":worker.measurements.duplicate(true)}
		h.observations.scenes[site] = row
		h.check("registered dungeon "+site,true,live and worker.traversal_binding(ticket,route.doorway).ok and worker.marker_candidate(ticket,route.arrival).get("binding_ready",false))
		if live:
			row.doors = read.operating_door_bindings.size()
			row.suppressed = read.suppressed
			h.check("all retained doors operate "+site,[],read.pending_door_bindings)
			row.actions = read.pending_action_bindings.size()
			row.sealed = read.sealed_borders
			row.exits = read.traversal.doors.size()
			row.omitted = read.bindings.values().filter(func(b: Dictionary): return b.get("omitted") == "non-start-exit").size()
			if site == NEAR:
				h.check("no second 70300 exit in adjoining block",1,row.exits)
				h.check("omitted exit retained as source only",1,row.omitted)
				var key := "placement-00001/record-00001"
				var point := Vector3(-35.2,33.125,-1.525)
				var hit: Dictionary = worker.placement_space(ticket).intersect_ray(PhysicsRayQueryParameters3D.create(point,point+Vector3.BACK*2,1))
				h.check("unused border stays solid",true,row.sealed.has(key) and not hit.is_empty() and worker._hit_record(hit.collider,hit.shape) == key)
				h.check("usable internal door retained",true,read.operating_door_bindings.has("placement-00003/record-00019"))
			var index := preload("res://scripts/loc/automap_index.gd").new()
			row.map = index.prepare(worker.automap_sources(ticket))
			row.segments = index.segments.size()
			row.paths = worker.mechanism_owner(ticket).paths.duplicate(true)
			if site == LARGE:
				h.check("direct linked door",["placement-00007/record-00170","placement-00007/record-00189"],row.paths.get("placement-00007/record-00170",[]))
				h.check("lever, trapdoor and linked lift",4,row.paths.get("placement-00008/record-00058",[]).size())
				h.check("exceptional axis stays metadata",false,row.paths.has("placement-00009/record-00317"))
			h.check("prepared map "+site,true,row.map.ok)
			row.enemies = read.population.size()
			row.treasure = read.treasure.size()
			h.check("bound generated exit "+site,true,read.traversal.doors.has(route.doorway))
			h.check("population markers "+site,true,row.enemies > 0)
		else: row.issue = read
		worker.dispose()
		viewport.free()
		if not h.result().ok: return
	h.check("no live visit mutation",before,h.core.world.presence(h.core.gates.session))

const Terrain = preload("res://tests/terrain_play_cases.gd")
const Interact = preload("res://tests/exterior_area_cases.gd")
const UNIT := NEAR+"/placement-00000"

func outside(h) -> void:
	var w: RefCounted = h.core.world
	var terrain := Terrain.new()
	h.observations.placements = []
	h.check("distant gate not resident",false,w.residency._jobs.has(UNIT))
	# Coordinate setup uses the production arrival, collision, rebase and
	# residency owners. Door interactions below use real input.
	for x in [450,850,1250,1650,2050,2450,2850,3150]:
		if not await terrain._settle(h): return
		if not await terrain._place(h,x,-40,0): return
	if not await terrain._settle(h): return
	var routes: Dictionary = w._assembly().registry.point_query("world.arrivals",{"layout":NEAR,"side":"dungeon"})
	if not routes.ok: h.check("gate lookup",true,routes.ok); return
	var gate: Dictionary = routes.routes.back().entrance
	for tick in 300:
		if w.residency.handle(UNIT).ok: break
		await h.frames(1)
	h.observations.residency = w.residency.handle(UNIT)
	h.check("generated gate loaded",true,w.residency.handle(UNIT).ok)
	if not h.result().ok: return
	var unit: RefCounted = w.residency._jobs[UNIT].unit
	var plane: Dictionary = unit.unavailable[gate.id]
	var box := AABB(plane.triangles[0],Vector3.ZERO)
	for p: Vector3 in plane.triangles: box = box.expand(p)
	var center: Vector3 = box.get_center()+unit.root.global_position-w.spatial.translation
	var approach: Vector3 = center+plane.normal*1.6
	h.observations.gate = {"box":str(box),"normal":plane.normal,"center":center,"approach":approach,"origin":w.spatial.translation}
	if not await terrain._place(h,approach.x,approach.z,0): return
	await Interact.new()._press(h,KEY_2)
	if not await _aim(h,center+w.spatial.translation,gate.doorway): return
	if h.rendered: await h.capture(h.host,"gate")
	if not await _trip(h,"dungeon"): return
	h.check("actual dungeon",NEAR,w._state.location)
	h.check("chosen gate",gate.doorway,w._state.traversal.doorway)
	h.check("actual enemy markers",68,w.population.state.sources.size())
	h.check("actual treasure markers",19,w.treasure.records.size())
	h.check("resident enemies",true,h.core.enemies._residents.size() > 0)
	h.observations.piles = w.treasure.records.values().filter(func(s: Dictionary): return s.status == "assigned").size()
	h.check("placed treasure",true,h.observations.piles > 0)
	h.observations.example = w.population.state.sources.values()[0]
	if h.case_mode == "rdb-mod-play":
		h.check("installed encounter active",true,w.population.state.sources.values().any(func(s: Dictionary):
			return s.get("profile") == "classic-dungeon-1" and not s.actor.is_empty()))
	h.observations.inside = h._facts()
	h.observations.map_ready = h.core.automap.ensure()
	h.check("usable map",true,h.observations.map_ready.ok)
	if not h.result().ok: return
	if h.rendered: await h.capture(h.host,"start")
	if not await h._save("rdb-read"):
		h.observations.failure_diagnostics = h.core.world.capture_records(h.core.provider,w._scope).get("reason","")
		return
	if not await _leave(h): return
	if not await terrain._settle(h): return
	h.check("returned at selected gate",true,terrain._position(h).distance_to(approach) < 2.0)
	if h.case_mode == "rdb-mod-play":
		var distance: float = (terrain._position(h)-center).dot(plane.normal)
		h.observations.return_distance = distance
		h.check("loose landing in play",true,absf(distance-2.0) < 0.01)
	if h.rendered: await h.capture(h.host,"returned")
	if h.result().ok: await h._save("rdb-outside")

func _aim(h, point: Vector3, id: String) -> bool:
	h.aim(point)
	await h.frames(3)
	var t: Dictionary = h.core.interactions.target()
	h.observations["aim_"+h.core.world._state.area.kind] = {"point":point,"target":t,"player":h.shell.placement.snapshot().position}
	h.check("actual passage "+id,true,t.ok and t.target.category == "passage" and t.target.id == id and h.core.interactions.passage_current(t.target))
	if not h.result().ok: return false
	var forged: Dictionary = t.target.duplicate(true)
	forged.version = "different"
	h.check("stale assignment",false,h.core.interactions.passage_current(forged))
	return h.result().ok

func _trip(h, kind: String) -> bool:
	var w: RefCounted = h.core.world
	var before: int = h.outcomes.size()
	var clicked: Dictionary = await Interact.new()._click_entrance(h)
	for tick in 1600:
		if not w.crossing.busy() or w.crossing.phase() == "recovery": break
		await h.frames(1)
	h.observations[kind] = {"click":clicked,"phase":w.crossing.phase(),"outcome":h.outcomes.back()}
	h.check("one "+kind+" arrival",before+1,h.outcomes.size())
	if kind == "refused":
		h.check("late rejection returns control outside",true,not h.outcomes.back().ok and w.outdoors() and h.core.gates.simulation() and not w.crossing.busy())
	else:
		h.check("committed "+kind,true,h.outcomes.back().ok and w._state.area.kind == kind and h.core.gates.simulation())
	if h.result().ok: await h.frames(6)
	return h.result().ok

func _leave(h) -> bool:
	var w: RefCounted = h.core.world
	var id: String = w._state.traversal.doorway
	var exit: Dictionary = w._assembly().traversal_binding(w._ticket,id)
	h.check("live door back",true,exit.ok)
	if not exit.ok: return false
	h.aim(exit.position)
	await Interact.new()._press(h,KEY_2)
	h.key(KEY_W,true)
	for tick in 60:
		await h.frames(1)
		if not h.core.snapshot().ready or h.shell.placement.snapshot().position.distance_to(exit.position) < 1.5: break
	h.key(KEY_W,false)
	await h.frames(5)
	if not await _aim(h,exit.position,id): return false
	return await _trip(h,"exterior")

func restored(h) -> void:
	var w: RefCounted = h.core.world
	h.check("original generated site",NEAR,w._state.traversal.site)
	if h.stage == "rdb-read": await _leave(h)
	else:
		h.check("restored exterior gate",true,w.outdoors() and w.residency.handle(UNIT).ok)
		if not h.result().ok: return
		var visit: String = w._state.visit.id
		var route: Dictionary = w.routes().saved(w._state).route
		var unit: RefCounted = w.residency._jobs[UNIT].unit
		var t: PackedVector3Array = unit.unavailable[route.entrance.id].triangles
		var box := AABB(t[0],Vector3.ZERO)
		for p: Vector3 in t: box = box.expand(p)
		await Interact.new()._press(h,KEY_2)
		var point: Vector3 = box.get_center()+unit.root.global_position
		if not await _aim(h,point,route.doorway): return
		if not h.rendered:
			var before: Dictionary = w.visit.dormant.duplicate(true)
			w.visit.faults.after_assignment = true
			var restored_gate := await _trip(h,"refused")
			w.visit.faults.clear()
			if not restored_gate: return
			h.check("same dormant visit after rollback",true,w.visit.dormant == before and w._state.visit.id == visit)
			h.check("no half-published enemies",true,h.core.enemies._residents.is_empty())
			h.check("scoped assignment for exact retry",NEAR,w.visit._reserved.get("layout"))
			if not h.result().ok or not await _aim(h,point,route.doorway): return
		if not await _trip(h,"dungeon"): return
		h.check("retry choices released after entry",true,w.visit._reserved.is_empty())
		h.check("fresh visit after exterior load",true,w._state.visit.id != visit and w.visit.dormant.is_empty())
		h.check("restored site remains current",NEAR,w._state.location)
		if h.rendered:
			var eye: Vector3 = h.shell.placement.snapshot().position+Vector3.UP*0.65
			for side: Vector3 in [Vector3.LEFT,Vector3.RIGHT]:
				h.aim(eye+side*5.0)
				await h.frames(3)
				await h.capture(h.host,"west" if side.x < 0 else "east")
		await _controls(h)

# Short local recall setup only. The real ray, input and collision provider
# must qualify both the ordinary door and the lever controlling the slider.
func _controls(h) -> void:
	var w: RefCounted = h.core.world
	h.doorway = w._state.traversal.doorway
	var m: Node = w._assembly().mechanism_owner(w._ticket)
	var opened := false
	for key: String in m.ordinary_keys():
		if not key.begins_with("placement-00003/"): continue
		var door: Dictionary = m._states[key]
		if door.lock or not await _reach(h,door): continue
		var closed: Vector3 = door.node.global_transform*door.centre
		var direction: Vector3 = closed-h.shell.placement.snapshot().position
		direction.y = 0.0
		direction = direction.normalized()
		if h.rendered: await h.capture(h.host,"closed")
		var click := await Interact.new()._click_entrance(h)
		for tick in 240:
			if door.open: break
			await h.frames(1)
		h.observations.opened = {"door":key,"click":click,"physical":door.body.collision_layer,"motion":door.motion}
		if h.rendered: await h.capture(h.host,"opened")
		opened = door.open and door.body.collision_layer == 0
		if not opened: break
		h.key(KEY_W,true)
		var past := -1.0
		for tick in 120:
			await h.frames(1)
			past = direction.dot(h.shell.placement.snapshot().position-closed)
			if past > 0.6: break
		h.key(KEY_W,false)
		await h.frames(3)
		h.observations.opened.past = past
		h.check("walked through the original opening",true,past > 0.6)
		break
	h.check("player opened physical leaf",true,opened)
	if not h.result().ok: return
	var control: Dictionary = m._states["placement-00006/record-00242"]
	var slider: Dictionary = m._states[control.link]
	h.check("reachable generated control",true,await _reach(h,control))
	if not h.result().ok: return
	if h.rendered: await h.capture(h.host,"lever")
	var click := await Interact.new()._click_entrance(h)
	var before: Vector3 = slider.base.origin
	for tick in 360:
		if m.chains.is_empty(): break
		await h.frames(1)
	h.observations.device = {"click":click,"control":control.open,"slider":slider.open,
		"travel":slider.node.position-before,"slider_motion":slider.motion,"lever_motion":control.motion,"active":m.chains,"blocked":m.motion_provider.obstruction,
		"source":control.motion_definition,"actuator":slider.motion_definition}
	h.check("linked action completed",true,control.open and slider.open and m.chains.is_empty())
	h.check("slider travelled original distance",true,(slider.node.position-before).is_equal_approx(Vector3.FORWARD*3.2))

func _reach(h, s: Dictionary) -> bool:
	var target: Vector3 = s.node.global_transform*s.centre
	var space: PhysicsDirectSpaceState3D = s.node.get_world_3d().direct_space_state
	for d: Vector3 in [Vector3.FORWARD,Vector3.BACK,Vector3.LEFT,Vector3.RIGHT]:
		var p := target+d*1.45
		var ray := PhysicsRayQueryParameters3D.create(p+Vector3.UP*0.5,p+Vector3.DOWN*2.0,1)
		var ground := space.intersect_ray(ray)
		if ground.is_empty() or ground.normal.y < 0.9: continue
		var point: Vector3 = ground.position+Vector3.UP*0.92-h.core.world.spatial.translation
		if not await h._approach(false,point): continue
		h.aim(target)
		await h.frames(3)
		var t: Dictionary = h.core.interactions.target()
		h.observations.reach = {"key":s.key,"target":target,"point":point,"ray":t}
		if t.ok and t.target.get("id") == s.id: return true
	return false
