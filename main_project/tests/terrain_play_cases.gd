extends "res://tests/world_origin_cases.gd"
## DEV-014. Real arch and short overlapping walks, using the ordinary
## coordinate arrival for setup only. Movement never writes the body.
const Terrain = preload("res://tests/terrain_cases.gd")
const HOME := Vector2i(109,158)
const EAST := 358.4
const SOUTH := 352.0

func install(h) -> bool:
	if h.stage.begins_with("origin-slopes-"):
		h.check("ground policy fixture installed",true,load("res://tests/terrain_slope_cases.gd").install(h))
		return h.result().ok
	if h.stage.begins_with("area-water-") and not load("res://tests/outdoor_water_cases.gd").overrides(h): return false
	if h.stage in ["area-ground-mod","area-water-lake","area-water-loose","area-water-repair","area-water-contact","area-water-seam"] or h.expected.get("lake",false):
		var stone := Terrain.STOCK+"#stone"
		var grass := Terrain.STOCK+"#grass"
		var pool := {"reference":"lake","level_m":313,"mode":"surface-only"}
		var deep := {"reference":"spring","level_m":313,"mode":"depth-enabled"}
		var edits := [
			Terrain.edit("grass",[109,158],[586,320,621,410],{"height_m":316,"surface":grass}),
			Terrain.edit("rock",[109,158],[586,410,621,495],{"height_m":316,"surface":stone}),
			Terrain.edit("lake",[109,158],[621,320,735,410],{"height_m":310,"water":pool}),
			Terrain.edit("spring",[109,158],[621,410,735,495],{"height_m":310,"water":deep})]
		# Split a second shore over x=819.2. Water, its dry neighbors
		# and the blend on either side must be generated in both orders.
		for dx in 2:
			var p := [109+dx,158]
			var x0 := 725 if dx == 0 else 0
			var x1 := 819.2 if dx == 0 else 95.0
			var bank := {"height_m":343,"surface":grass if dx == 0 else stone}
			var inlet := {"reference":"crossing","level_m":340,"mode":"surface-only"}
			edits.append(Terrain.edit("rim"+str(dx),p,[x0,520,x1,574],bank))
			edits.append(Terrain.edit("pool"+str(dx),p,[x0,574,x1,685],{"height_m":337,"water":inlet}))
		return Terrain.package(h.host.controller.mods,"lake",{"inlet.json":Mods.envelope("world.terrain","packs/lake","add",edits)})
	if h.stage == "area-ground-invalid":
		var edit := Terrain.edit("change",[110,158],[0,310,75,520],{"height_m":375})
		return Mods._put(h.host.controller.mods.root.path_join("Overrides/terrain.json"),Mods.envelope("world.terrain","packs/loose","add",[edit]))
	return true

func _settle(h) -> bool:
	var w: RefCounted = h.core.world.residency._window
	for i in 320:
		if not w.pending(): break
		await h.frames(1)
		if not h.core.snapshot().ready: break
	h.check("settled nine live cells",true,h.core.snapshot().ready and not w.pending() and w.coverage != null and w.coverage.active.size() == 9)
	if not h.result().ok: h.observations.conflict = w.conflict
	return h.result().ok

func _place(h, x: float, z: float, yaw: float, height := 0.935, swimming := false) -> bool:
	var w: RefCounted = h.core.world
	var location := Vector3(x,0,z)
	var point: Dictionary = w.residency._window.coverage.at(location+w.spatial.translation)
	h.check("setup sampled installed ground "+str(location),true,point.available)
	if not point.available: return false
	location.y = point.local_y-w.spatial.translation.y+height
	var request := {"session":w._scope,"layout":w._state.layout,"generation":w.spatial.generation(),
		"intent":"coordinate","point":{"position":Context.vector(location),"yaw":yaw}}
	var result: Dictionary = w.crossing.teleport(h.core.provider,request,func(_ticket,_site,_marker): return true)
	if result.get("kind") == "pending":
		for tick in 180:
			if not w.crossing.busy(): break
			await h.frames(1)
		if not h.outcomes.is_empty() and h.outcomes.back().ticket == result.ticket: result = h.outcomes.back()
	h.observations.placements.append({"at":location,"result":result,"terrain":point})
	h.check("actual MOVE placement "+str(location),true,result.ok and result.get("kind") != "pending")
	if not h.result().ok: return false
	await h.frames(7)
	h.check("stable setup "+str(location),true,h.core.gates.simulation() and h.shell.placement.air.airborne == swimming and h.shell.ground.reason.is_empty())
	return h.result().ok

func _pixels() -> int:
	return events.filter(func(e): return e.kind == "pixel").size()

func _walk(h, name: String, direction: Vector3, length: float, key: Key, crossings: int) -> bool:
	var before := _position(h)
	var count := _pixels()
	var supported := true
	var step := 0.0
	var last := before
	var frames := 0
	h.key(key,true)
	for i in 130:
		await h.frames(1)
		frames += 1
		if not h.core.snapshot().ready: supported = false; break
		var here := _position(h)
		step = maxf(step,absf(here.y-last.y))
		last = here
		var terrain: Dictionary = _context(h).terrain
		if not terrain.available or h.shell.placement.air.airborne or not h.shell.ground.reason.is_empty() or h.core.world.residency.waiting():
			supported = false
			break
		if direction.dot(here-before) >= length: break
	h.key(key,false)
	await h.frames(2)
	var delta := last-before
	h.observations[name] = {"from":before,"to":last,"step":step,"frames":frames,"motion":delta,"reason":h.shell.ground.reason,"supported":supported,"pixels":_pixels()-count}
	h.check(name,true,supported and step < 0.12 and direction.dot(delta) >= length and _pixels()-count == crossings)
	return h.result().ok

func _contact(h, name: String) -> bool:
	var w: RefCounted = h.core.world
	var assembly: Node = w._assembly()
	var p: Vector3 = h.shell.placement.frame_position()
	var excluded: Array[RID] = [h.shell.placement._actor.get_rid()]
	var ground: Dictionary = assembly.geometry_ray(w._ticket,p,p+Vector3.DOWN*3,excluded)
	var sample: Dictionary = _context(h).terrain
	var attack := {}
	var space: PhysicsDirectSpaceState3D = assembly.placement_space(w._ticket)
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p,p+Vector3.DOWN*3,0xffffffff,excluded))
	if not hit.is_empty(): attack = assembly.attack_surface(w._ticket,hit)
	h.observations[name] = {"physical":hit.get("position"),"world":sample,"solid":attack.get("id")}
	h.check(name,true,ground.get("found",false) and ground.has("terrain") and not ground.has("record") and sample.available and not sample.authored and absf(ground.position.y-sample.local_y) <= 0.002 and ground.normal.dot(sample.normal) > 0.9999 and attack.get("handling") == "static-impact" and attack.terrain.surface == sample.surface)
	return h.result().ok

func _flight(h) -> bool:
	var ctx: Dictionary = h.core.casting.world.context()
	h.check("live arrow and spell context",true,ctx.ok)
	if not ctx.ok: return false
	var origin: Vector3 = h.core.world.spatial.translation
	var start := Vector3(99.4,1.4,-42)+origin
	var end := Vector3(105.4,-0.6,-42)+origin
	var policy: Dictionary = h.core.archery.policy()
	var result: Dictionary = h.core.casting.world.sweep(ctx,h.core.player_actor,start,end,policy.value.radius)
	h.observations.flight = result
	h.check("fast arrow across RMB lands on generated side",true,result.hit and result.actor.is_empty() and result.point.x-origin.x > 102.4 and result.point.x-origin.x < 104.5)
	return h.result().ok

func play(h) -> void:
	group = ""
	if not await h._cross("exit"): return
	h.observations.placements = []
	if not await _settle(h): return
	if h.stage.begins_with("origin-slopes-"):
		await load("res://tests/terrain_slope_cases.gd").new().run(h,self)
		return
	var start := _position(h)
	h.expected.arch = Context.vector(start)
	if h.rendered: await h.capture(h.host,"settled-arch")
	if not await _place(h,101,-42,90): return
	if h.rendered: await h.capture(h.host,"clearing")
	if not await _walk(h,"walk off clearing",Vector3.RIGHT,3.0,KEY_W,0): return
	if not _contact(h,"clearing contact") or not _flight(h): return
	if not await _walk(h,"back onto clearing",Vector3.LEFT,3.0,KEY_S,0): return
	var window: RefCounted = h.core.world.residency._window
	var token: Dictionary = window.handle(HOME)
	if not await _place(h,EAST-2.0,-43,90): return
	h.check("shifted ready ground and retired frame",true,shifts > 0 and not window.inspect(token).ok and window.handle(HOME).revision == token.revision)
	# A compatible refresh must keep the old bank until both the actor
	# and a fast flight can see the new one at a physics boundary.
	var old: WeakRef = weakref(window.coverage.active[HOME].body)
	h.check("refresh under motion",true,window.replace([HOME]))
	if h.rendered: await h.capture(h.host,"edge")
	if not await _walk(h,"east across pixel",Vector3.RIGHT,4.0,KEY_W,1): return
	var c: RefCounted = h.core
	var from: Vector3 = h.shell.placement.frame_position()
	var flight: Dictionary = c.casting.world.sweep(c.casting.world.context(),c.player_actor,from+Vector3(-5,0.6,0),from+Vector3(2,-1.6,0),c.archery.policy().value.radius)
	h.observations.edge_flight = flight
	h.check("replaced edge stops a fast shot on the far side",true,old.get_ref() == null and flight.hit and flight.actor.is_empty() and flight.point.x-c.world.spatial.translation.x > EAST)
	if not _contact(h,"east contact"): return
	if not await _walk(h,"west across pixel",Vector3.LEFT,4.0,KEY_S,1): return
	if not await _settle(h): return
	if not await _place(h,EAST-1.5,SOUTH-1.5,135): return
	if h.rendered: await h.capture(h.host,"corner")
	if not await _walk(h,"four-way",Vector3(1,0,1).normalized(),4.0,KEY_W,1): return
	if not _contact(h,"corner contact"): return
	if not await _walk(h,"four-way reverse",Vector3(-1,0,-1).normalized(),4.0,KEY_S,1): return
	if not await _settle(h): return
	if not await _place(h,EAST-4.0,-43,90): return
	if not await _delayed(h,false): return
	if not _contact(h,"saved contact"): return
	var drop := Visit.new()
	drop.inventory = h.core.interactions._context.inventory
	drop.actor = h.core.player_actor
	h.expected.pile = drop._drop(h,"exterior")
	if h.expected.pile.is_empty(): return
	h.shell.interaction_targets.synchronize()
	h.check("generated pile uses WORLD terrain", "terrain-static-v1",h.core.world.piles.records[h.expected.pile.id].support.policy)
	h.expected.origin = Context.vector(h.core.world.spatial.translation)
	if h.result().ok: await h._save("outside")

func _delayed(h, loss: bool) -> bool:
	var c: RefCounted = h.core
	var r: RefCounted = c.world.residency
	var w: RefCounted = r._window
	var bank := HOME+Vector2i.RIGHT
	var latest := {"paused":true}
	w._admission = func(lease: Dictionary): return not latest.paused or lease.pixel != bank
	h.check("retire incompatible bank only",true,w.replace([bank],true) and w.coverage.usable(HOME) and not w.coverage.usable(bank))
	if not h.result().ok: return false
	var start := _position(h)
	h.key(KEY_W,true)
	for tick in 80:
		if r.waiting(): break
		await h.frames(1)
	var safe := _position(h)
	var before: Dictionary = c.calendar.query()
	var velocity: Vector3 = h.shell.placement.air.velocity
	var peak: float = h.shell.placement.air.peak
	var count := _pixels()
	var held := Engine.get_physics_frames()
	await h.frames(24)
	h.observations.hold = {"start":start,"end":safe,"label":r.loading,"ticks":Engine.get_physics_frames()-held}
	h.check("supported interior then held before tangent",true,safe.x > start.x and safe.x < EAST and r.waiting() and not r.loading.is_empty() and not c.gates.simulation() and not c.gates.gameplay_input() and c.gates.blocked("save") and _position(h) == safe and before.timestamp == c.calendar.query().timestamp and velocity == h.shell.placement.air.velocity and peak == h.shell.placement.air.peak and count == _pixels())
	var guard: int = c.gates.acquire("independent",c.gates.session,["save"])
	if h.rendered: await h.capture(h.host,"held")
	latest.paused = false
	if loss:
		w._admission = func(lease: Dictionary):
			if lease.pixel == bank: w._slots[bank].cell._heights[Terrain.Cell.index(0,12)] += 1.0
			return true
	for tick in 150:
		await h.frames(1)
		if not r.waiting(): break
	h.key(KEY_W,false)
	w._admission = Callable()
	if loss:
		h.observations.recovery = c.snapshot()
		h.observations.fault = w.conflict
		h.check("persistent required conflict escalated",true,r.failed and not c.gates.simulation() and c.snapshot().application == "recovery" and not r.waiting())
		if h.rendered:
			await h.frames(4)
			await h.capture(h.host,"recovery")
		return h.result().ok
	h.check("release only stream gate",true,c.gates.simulation() and c.gates.gameplay_input() and c.gates.blocked("save") and not r.waiting())
	c.gates.release(guard,"independent")
	if not h.result().ok: return false
	return await _walk(h,"resumed through delayed edge",Vector3.RIGHT,5.0,KEY_W,1)

func reader(h) -> bool:
	h.observations.placements = []
	if not _contact(h,"restored support"): return false
	if h.stage.begins_with("area-ground-slopes"):
		if await _settle(h): await load("res://tests/terrain_slope_cases.gd").new().run(h,self)
		return false
	if h.stage == "area-ground-mod":
		if await _settle(h): await _shore(h)
		return false
	if h.stage == "area-ground-loss":
		if await _settle(h) and await _place(h,EAST-4.0,-43,90): await _delayed(h,true)
		return false
	var target: Area3D = h.shell.interaction_targets.instances.get(h.expected.pile.id)
	h.check("fresh terrain pile and origin",true,is_instance_valid(target) and events.is_empty() and _context(h).origin == Context.unpack(h.expected.origin))
	if not h.result().ok: return false
	# The pile is directly under the capsule. Aim inside its near rim,
	# within the stock pitch stop, then verify a second aim after walking.
	h.aim(target.global_position+Vector3.RIGHT*0.18)
	await h.frames(2)
	var first: Dictionary = h.core.interactions.target()
	h.observations.first_target = first
	h.check("restored pile target",true,first.ok and first.target.id == h.expected.pile.id)
	var before := _position(h)
	h.key(KEY_S,true)
	await h.frames(12)
	h.key(KEY_S,false)
	await h.frames(2)
	h.check("restored MOVE and interaction",true,_position(h).distance_to(before) > 0.35 and not h.shell.placement.air.airborne and await _aim(h,target))
	if not h.result().ok: return false
	if not await _settle(h): return false
	var arch := Context.unpack(h.expected.arch)
	if not await _place(h,arch.x,arch.z,0): return false
	var window: RefCounted = h.core.world.residency._window
	var id: String = h.expected.pile.id
	var existing: Dictionary = h.core.world.piles.records[id].duplicate(true)
	var detached: WeakRef = weakref(target)
	h.check("retire optional pile bank",true,window.replace([HOME+Vector2i.RIGHT],true))
	h.shell.interaction_targets.synchronize()
	h.check("off-window target withdrawn, custody preserved",true,not h.shell.interaction_targets.instances.has(id) and h.core.world.piles.records[id] == existing and not h.core.world.residency.waiting())
	if not h.result().ok or not await _settle(h): return false
	h.shell.interaction_targets.synchronize()
	h.check("return support without minting contents",true,detached.get_ref() == null and h.shell.interaction_targets.instances.has(id) and h.core.world.piles.records[id] == existing)
	var old: WeakRef = weakref(window.coverage.active[HOME].body)
	if not await h._cross("enter"): return false
	h.check("stock return retired real terrain",true,old.get_ref() == null and not _context(h).terrain.available and h.core.world.residency._window == null)
	return false

func _shore(h) -> void:
	var w: RefCounted = h.core.world
	var coverage: RefCounted = w.residency._window.coverage
	var b: RefCounted = coverage.active[HOME]
	var move: Node = h.shell.placement
	var grass: Dictionary = b.cell.vertex(24,15)
	var rock: Dictionary = b.cell.vertex(24,17)
	h.check("two shore transitions, one physical plane",true,b.body.get_child_count() >= 4 and grass.transitions[1].shore and grass.transitions[1].rule == "grass-bank" and rock.transitions[1].shore and rock.transitions[1].rule == "rock-bank")
	if not h.result().ok: return
	var opposite: RefCounted = coverage.active[HOME+Vector2i.RIGHT]
	h.check("water and direct shore edges match exactly",true,Terrain._edge(b.cell,opposite.cell,true) and b.cell.vertex(32,23).water.get("reference") == "crossing" and b.cell.vertex(32,22).transitions[2].get("rule") == "rock-bank" and b.cell.vertex(31,22).transitions[2].get("rule") == "grass-bank")
	if not h.result().ok or not await _place(h,EAST-2,104,90): return
	if not await _walk(h,"along joined shore",Vector3.RIGHT,4.0,KEY_W,1): return
	if not _contact(h,"edited shore edge"): return
	if h.rendered:
		h.aim(w.spatial.translation+Vector3(EAST-14,28,114))
		await h.frames(4)
		await h.capture(h.host,"joined-shore")
	if not await _place(h,157,-32,90): return
	if not _contact(h,"stone shore"): return
	h.check("dry stone beside lake",true,_context(h).terrain.surface == Terrain.STOCK+"#stone" and move.traversal_water_context().water.is_empty())
	if h.rendered:
		h.aim(w.spatial.translation+Vector3(178,1,-51))
		await h.frames(3)
		await h.capture(h.host,"shore")
	if not h.result().ok: return
	# Query the column on and above a supported crossing over the pool.
	# A dry actor can be over a water tile without touching its surface.
	var bridge := StaticBody3D.new()
	var deck := CollisionShape3D.new()
	deck.shape = BoxShape3D.new()
	deck.shape.size = Vector3(6,0.2,4)
	bridge.add_child(deck)
	bridge.position = Vector3(190,1.975,-80)
	coverage.root.add_child(bridge)
	bridge.force_update_transform()
	var on_bridge := await _place(h,190,-80,90,5.035)
	if on_bridge:
		var dry: Dictionary = move.traversal_water_context()
		h.check("bridge has water below but dry feet and breath",true,not _context(h).terrain.water.is_empty() and dry.ok and dry.water.is_empty() and not dry.swimming and not dry.submerged and not dry.safe_landing)
	bridge.free()
	if not h.result().ok: return
	if not await _place(h,201,-80,90,2.70,true): return
	var shallow: Dictionary = move.traversal_water_context()
	h.observations.lake = shallow
	h.check("surface-only swimmer on actual water",true,shallow.ok and shallow.swimming and shallow.water.mode == "surface-only" and not shallow.submerged and shallow.safe_landing)
	if not h.result().ok: return
	h.aim(move.frame_position()+Vector3(1,-20,0))
	h.key(KEY_W,true)
	await h.frames(15)
	h.key(KEY_W,false)
	var now: Dictionary = move.traversal_water_context()
	h.check("downward input cannot dive in surface-only water",true,now.swimming and not now.submerged and absf(now.depth-shallow.depth) < 0.01)
	if not h.result().ok: return
	if not await _place(h,201,-32,90,1.35,true): return
	var deep: Dictionary = move.traversal_water_context()
	h.observations.spring = deep
	h.check("depth override permits actual submerged contact",true,deep.swimming and deep.submerged and deep.water.mode == "depth-enabled" and move.traversal_water_context(true).submerged)
	if h.rendered: await h.capture(h.host,"depth")
