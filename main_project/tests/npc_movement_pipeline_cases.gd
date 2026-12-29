extends "res://tests/npc_direct_motion_cases.gd"
## Real selected-actor movement, M2 owners, LOC view and MOVE capsule kernel.
## Count the LOC view's classic accesses separately from the single
## implementation check. No production timing instrumentation required.
const Core = preload("res://scripts/session/session_lifecycle.gd")
const Encounter = preload("res://scripts/session/m2_encounter_facts.gd")
class Locations extends RefCounted:
	var dungeon_assembly: Node
class Layouts extends RefCounted:
	var reads := 0
	var classic: RefCounted = preload("res://scripts/data/classic_access.gd").new():
		get:
			reads += 1
			return classic
class Extension extends Encounter:
	var calls := 0
	var contacts := 0
	var mode := ""
	var invalidate: Callable
	func movement_plan_context(r: Dictionary) -> Dictionary:
		calls += 1
		var plan := super.movement_plan_context(r)
		r.layout_ticket.clear()
		r.interval.clear()
		if mode == "bad": plan.context.paralyzed = 1
		if mode == "change": invalidate.call()
		if mode == "hazard": plan.media.hazards = ["fire"]
		return plan
	func movement_media(r: Dictionary) -> Dictionary:
		var m := super.movement_media(r)
		if mode == "hazard": m.hazards = ["fire"]
		return m
	func movement_contact(_request: Dictionary) -> Dictionary:
		contacts += 1
		return {"ok":contacts > 1}

var c := Core.new()
var scene := Node3D.new()
var shell := Locations.new()
var source := Layouts.new()
var requester := RefCounted.new()
var ticket := {"request":{"content_ticket":1,"core_ticket":{}}}
var facts := Encounter.new(c,shell)
var extension := Extension.new(c,shell)
var m: RefCounted = c.movement
var physical := preload("res://scripts/move/actor_placement.gd").new()
var step_id := 0
var completed := false

func resident(id: String, x: float) -> void:
	var request := {"session":"course","context":"dungeon","slot":id,"actor":id,"content":1,"operation":id,"layout_ticket":ticket}
	var dimensions := {"height":0.85,"radius":0.3,"locomotion":"ground"}
	c.enemies._actors[id] = id
	c.enemies._residents[id] = {"actor":id,"available":true,"activated":true,"phase":"committed","owner":weakref(requester),"content":1,"request":request,"archetype":{"team":"enemy","reaction":"hostile","sensing":"stock","movement":"stock"},"body":dimensions,"assignment":{"level":3}}
	var body := CharacterBody3D.new()
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = dimensions.radius; capsule.height = dimensions.height
	collider.shape = capsule; body.add_child(collider); physical.add_child(body)
	# Only the current MOVE registry sees the other NPC on this layer.
	body.collision_layer = 2; body.collision_mask = 1
	body.position = Vector3(x,0.44,0)
	var motor := preload("res://scripts/move/actor_motor.gd").new()
	physical.add_child(motor); motor.configure(body,collider,physical.assembly,ticket)
	physical._bodies[id] = {"node":body,"motor":motor,"request":request,"body":dimensions,"session":"course","layout_ticket":ticket,"position":body.position,"sequence":0,"last":{}}
	physical._index_body(id)

func pursue(id: String, x: float) -> void:
	c.sensing._targets[id] = "goal"
	c.sensing._tracks[id] = {"goal":{"remaining":1000000000,"destination":{"position":Vector3(x,0.44,0)}}}

func packet(ns := 16666667) -> void:
	step_id += 1
	m._packet = {"interval":step_id,"elapsed_ns":ns}
	m._elapsed += ns
	source.reads = 0

func run() -> void:
	root.add_child(scene)
	box(scene,Vector3(0,-0.5,0),Vector3(40,1,40))
	for side in [-1,1]: box(scene,Vector3(1.35,1.1,-11.0+side*2.025),Vector3(0.15,2.2,3.0))
	box(scene,Vector3(1.4,1,-6),Vector3(0.2,2,4))
	box(scene,Vector3(1.6,0.12,6),Vector3(2,0.24,4))
	# Low tabletop spans more than one detour. The clear end is three
	# metres to either side. No door hint or authored route.
	box(scene,Vector3(2,0.78,13),Vector3(1.275,0.125,6))
	c._state.session = "course"; c._state.ready = true; c._state.status = "alive"; c._snapshot_view = {}
	c.gates.session = "course"; c.gates.ready = true
	var definitions := preload("res://scripts/data/definition_registry.gd").new()
	definitions._active = {"ticket":1}; c.actors.definitions = definitions
	var loc := preload("res://scripts/loc/dungeon_assembly.gd").new()
	loc.core = c; loc.registry = definitions; loc.layouts = source; source.classic._active = {"course":true}
	loc._committed = {"activation_session":"course","ticket":ticket,"geometry_version":"flat","actor_environment":{"water":"dry","bounds":{"minimum":[-20,-2,-20],"maximum":[20,6,20]}}}
	scene.add_child(loc); shell.dungeon_assembly = loc
	c.placement = preload("res://scripts/move/placement_authority.gd").new()
	scene.add_child(c.placement); c.placement.assembly = loc
	scene.add_child(physical); physical.bind(c,loc); c.enemies.placement = physical
	c.world._scope = "course"; c.world._ticket = ticket
	c.world._state = {"scenario":{"capability":"m2-melee-native-v1"},"claims":{},"ownership":{"claims":{}},"access":{"barriers":{},"permitted":true,"revision":1},"layout":"flat","location":"room","visit":{"id":"one"}}
	c.items._scope = "course"; facts._scope = "course"; extension._scope = "course"
	c.sensing._scope = "course"; c.sensing._provider = weakref(facts); c.sensing.enhanced = false
	m._provider = weakref(facts); m._scope = "course"; m._content = 1; m._timed_preparation = true
	m._profiles.stock = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/movement.json")).entries[0].value
	for id in ["one","two","goal"]:
		c.actors._actors[id] = {"record":{"session":"course","content":1,"revision":1,"required_sources":{},"obligations":[],"current":{"health":10,"fatigue":10},"progression":{"actual_level":4}},"derived":{"attributes":{"speed":{"live":50,"permanent":50}},"limits":{},"units":{},"skills":{"stealth":{"live":20}}}}
	resident("one",0); resident("two",0.78)
	var grant: Dictionary = c._bind_enemy_requesters([{"owner":"NPC","lifetime":"session","ready":true,"provider":requester,"enemy_contexts":{"dungeon":["one","two"]}}])
	await physics_frame; await physics_frame
	check("qualified stock actor course",true,grant.ok and m.current() and facts.prepared_movement_queries(c) and c.sensing.runtime_movement_read("course","one").intent.ok)
	if failures.is_empty(): exercise()
	if failures.is_empty(): check("reached final route checks",true,completed)
	scene.free(); c.dispose()
	print(JSON.stringify({"suite":"npc-movement-pipeline","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)

func exercise() -> void:
	packet()
	var one: Dictionary = physical._bodies.one
	one.node.basis = Basis.looking_at(Vector3.RIGHT,Vector3.UP)
	check("stopped still validates body and WORLD",["pursuit_stopped",2],[m._advance_actor("one").get("kind"),source.reads-1])
	if not failures.is_empty(): return
	check("initial heading from body",Vector3.RIGHT,m._states.one.forward)
	packet(); c.sensing._targets.one = "goal"
	check("target without destination still stops",["pursuit_stopped","goal"],[m._advance_actor("one").kind,m._states.one.target])
	packet(); c.actors._actors.goal.record.obligations = ["unsupported"]
	check("stopped actor still qualifies target","provider_failure",m._advance_actor("one").kind)
	c.actors._actors.goal.record.obligations.clear()
	packet(); c.world._state.access.permitted = false
	check("idle owner failure keeps ordinary classification","provider_failure",m._advance_actor("one").kind)
	c.world._state.access.permitted = true
	packet(); c.actors._actors.one.record.current.fatigue = 0
	check("idle restrictions remain live","forced_state",m._advance_actor("one").kind)
	c.actors._actors.one.record.current.fatigue = 10
	packet(); one.layout_ticket = {}
	check("idle stale ticket rejects","stale",m._advance_actor("one").kind)
	one.layout_ticket = ticket
	packet(30000000); pursue("one",9); pursue("two",-9)
	# Compare the exact same physical start, clock, intent and committed
	# result with an inherited provider using the original monitored path.
	var start: Transform3D = one.node.global_transform
	var prior: Dictionary = m._states.one.duplicate(true)
	m._provider = weakref(extension)
	var ordinary: Dictionary = m._advance_actor("one")
	check("derived direct motion has six LOC views",["moved",6,1],[ordinary.get("kind"),source.reads,extension.calls])
	if not failures.is_empty(): return
	one.node.global_transform = start; one.node.force_update_transform()
	one.position = start.origin; one.sequence = 0; physical._index_body("one")
	m._states.one = prior; m._provider = weakref(facts); source.reads = 0
	var moved: Dictionary = m._advance_actor("one")
	check("direct motion has one pose/media, WORLD, and actual admission",["moved",3,1,true],[moved.get("kind"),source.reads-1,one.sequence,one.last.is_empty()])
	check("direct result equals monitored path",ordinary,moved)
	if not failures.is_empty(): return
	var before: Vector3 = one.node.position
	check("exact retry preserves result",moved,m._advance_actor("one"))
	check("exact retry preserves pose and cursor",[before,1],[one.node.position,one.sequence])
	var other: Dictionary = m._advance_actor("two")
	check("next actor cannot enter newly occupied space",true,other.ok and physical._bodies.two.node.position.distance_to(before) >= 0.6 and (other.kind == "blocked_wait" or other.get("tactic") == "detour"))
	pursue("one",-9)
	packet(110000000)
	var multiple: Dictionary = m._advance_actor("one")
	check("three fragments refresh after each commitment",["moved",4,true],[multiple.get("kind"),one.sequence,one.last.is_empty()])
	check("later fragments retain full independent admission",true,source.reads > 3*3)
	if not failures.is_empty(): return
	packet(); var s: Dictionary = m._states.one
	s.retry = m._elapsed+16666667
	check("pending retry skips plan",["wait",2,4],[m._advance_actor("one").kind,source.reads-1,one.sequence])
	packet()
	check("first due packet resumes",["moved",3,5],[m._advance_actor("one").kind,source.reads-1,one.sequence])
	packet(); c.combat._provider = weakref(facts)
	c.combat._states.one = {"attack":{"phase":"active","profile":{"movement":"hold","movement_multiplier":0.0}}}
	check("current melee hold",["attack_hold",5],[m._advance_actor("one").kind,one.sequence])
	c.combat._states.clear(); packet()
	m._impulses.one = {"strength":1.0,"interval":step_id,"ticket":ticket,"direction":Vector3.LEFT,"policy":m._profiles.stock.knockback}
	check("late impulse precedes voluntary travel",["new-impulse",5],[m._advance_actor("one").kind,one.sequence])
	m._impulses.clear()
	packet(); c.world._state.access.permitted = false
	check("WORLD access failure remains technical",false,m._advance_actor("one").ok)
	c.world._state.access.permitted = true
	m._provider = weakref(extension); extension.mode = "bad"
	check("derived malformed context rejects","invalid_forced_state",m._advance_actor("one").kind)
	check("provider receives detached request",[2,step_id,1],[extension.calls,m._packet.interval,ticket.request.content_ticket])
	extension.mode = "change"; extension.invalidate = func(): one.layout_ticket = {}
	check("provider invalidation forces fresh body read",["stale",5],[m._advance_actor("one").kind,one.sequence])
	one.layout_ticket = ticket; extension.invalidate = Callable()
	extension.mode = "hazard"
	var failed: Dictionary = m._advance_actor("one")
	check("contact failure retains only the unsettled delivery",[false,1,6,true,false,true],[failed.ok,extension.contacts,one.sequence,s.pending_media.is_empty(),s.pending.is_empty(),one.last.is_empty()])
	before = one.node.position
	check("retry delivers without second travel",true,m._advance_actor("one").ok and s.pending.is_empty() and one.node.position == before and one.sequence == 6 and extension.contacts == 2)
	check("completed retry never redelivers",true,m._advance_actor("one").ok and extension.contacts == 2)
	packet(); m._provider = weakref(facts); s.retry = m._elapsed+100000000
	c.sensing.enhanced = true
	check("changed settings release a wait",true,m._advance_actor("one").ok and s.retry == 0 and one.sequence == 7)
	packet(); s.retry = m._elapsed+100000000; s.mode = "air"
	check("mode change releases a wait",true,m._advance_actor("one").ok and s.mode == "ground" and s.retry == 0 and one.sequence == 8)
	packet(); s.retry = m._elapsed+100000000; s.target = "former"
	check("target change releases a wait immediately",true,m._advance_actor("one").ok and s.target == "goal" and s.retry == 0 and one.sequence == 9)
	if failures.is_empty(): exercise_search()

class Routed extends Extension:
	var routes := 0
	var points: Variant = null
	func movement_route(request: Dictionary) -> Dictionary:
		routes += 1
		request.layout_ticket.clear()
		request.destination.clear()
		if invalidate.is_valid(): invalidate.call()
		if points != null: return {"ok":true,"points":points}
		return {"ok":true,"points":[request.from+Vector3.BACK*2]}

func arrange_search(x: float) -> void:
	m._states.clear()
	c.sensing.enhanced = false
	for id in ["one","two"]:
		var state: Dictionary = physical._bodies[id]
		reset(state)
		state.node.position.x = x if id == "two" else 0.0
		state.node.basis = Basis.looking_at(Vector3.LEFT if id == "two" else Vector3.RIGHT,Vector3.UP)
		state.node.force_update_transform()
		state.position = state.node.position
		physical._index_body(id)
	pursue("one",9); pursue("two",-9)
	physical.measure_motion = true; physical.motion_costs.clear()
	packet()

func exercise_search() -> void:
	var one: Dictionary = physical._bodies.one
	var two: Dictionary = physical._bodies.two
	var p: Dictionary = m._profiles.stock
	arrange_search(0.68)
	var clear: Dictionary = m._advance_actor("one")
	check("unobstructed approach",["moved","approach",1],[clear.get("kind"),clear.get("tactic"),one.sequence])
	if not failures.is_empty(): return
	check("one atomic step without a search",[1,0],[physical.motion_costs.one.segments,physical.motion_costs.one.searches])
	check("clear travel",true,is_equal_approx(clear.travel.x,4.0/60))
	arrange_search(0.68)
	var first: Dictionary = m._advance_actor("two")
	check("earlier mover closes the direct lane",true,first.get("kind") == "moved" and two.position.x < 0.62)
	if not failures.is_empty(): return
	source.reads = 0
	var moved: Dictionary = m._advance_actor("one")
	check("same-packet obstruction selects a detour",["moved","detour"],[moved.get("kind"),moved.get("tactic")])
	if not failures.is_empty(): return
	var counts: Dictionary = physical.motion_costs.one
	var state: Dictionary = m._states.one
	check("six rejected options, seventh clear, one actual step",[1,7,9,7,7],[counts.searches,counts.candidates,counts.segments,counts.long_calls,counts.results.get("occupied")])
	check("pose, WORLD, direct, one search admission and short commit",5,source.reads-1)
	check("ordered +90 degree route, original facing and short travel",true,state.has_route and is_equal_approx(state.route.z,-2.0) and is_equal_approx(moved.travel.z,-4.0/60) and state.forward.is_equal_approx(Vector3.RIGHT) and (-one.node.basis.z).is_equal_approx(state.forward))
	check("one delivered cursor, no live sweep",[1,1,{},null,null],[one.sequence,state.sequence,one.last,one.motor._motion_parameters,one.motor._motion_result])
	check("exact retry keeps the same step",moved,m._advance_actor("one"))
	check("retry does not touch collision or pose",[9,1,moved.position],[counts.segments,one.sequence,one.node.position])
	packet(); physical.motion_costs.clear()
	var followed: Dictionary = m._advance_actor("one")
	check("following probes the short step only",["detour",1,0,2],[followed.get("tactic"),physical.motion_costs.one.segments,physical.motion_costs.one.searches,one.sequence])
	check("continuing travel",true,followed.get("travel",Vector3.ZERO).z < -0.066)
	if not failures.is_empty(): return

	# A shorter resolved search budget has no viable candidate in this lane.
	arrange_search(0.62); p.detour_probes = 6
	var before: Transform3D = one.node.global_transform
	var blocked: Dictionary = m._advance_actor("one")
	check("exhaustion retains direct rejection",["blocked_wait","occupied"],[blocked.get("kind"),blocked.get("reason")])
	if not failures.is_empty(): return
	state = m._states.one
	check("no speculative travel, yaw, route or cursor",[before,false,0,0,{},7],[one.node.global_transform,state.has_route,state.sequence,one.sequence,one.last,physical.motion_costs.one.segments])
	check("deadline uses resolved retry",m._elapsed+int(p.retry_ns),state.retry)
	packet(int(p.retry_ns)-16666667); physical.motion_costs.clear()
	check("one tick early skips collision",["wait",{}],[m._advance_actor("one").kind,physical.motion_costs])
	p.detour_probes = 8
	packet()
	var due: Dictionary = m._advance_actor("one")
	check("first due packet retries once",["detour",1,9],[due.get("tactic"),one.sequence,physical.motion_costs.one.segments])
	if not failures.is_empty(): return

	# A door-capable actor must consult the actual door provider first.
	# With no mechanism here its ordered fallback must agree with the
	# individual probes, including the failed search and the retry timer.
	p.open_doors = true
	for budget in [6,8]:
		p.detour_probes = budget
		var reference := Extension.new(c,shell)
		reference._scope = "course"
		m._provider = weakref(reference)
		arrange_search(0.62)
		var ordinary: Dictionary = m._advance_actor("one")
		var expected: Dictionary = m._states.one
		var deadline: int = expected.get("route_until",expected.retry)-m._elapsed
		check("custom door fallback retains individual probes "+str(budget),true,ordinary.ok and physical.motion_costs.one.searches == 0 and reference.calls > 0)
		if not failures.is_empty(): return
		m._provider = weakref(facts)
		arrange_search(0.62)
		var chosen: Dictionary = m._advance_actor("one")
		state = m._states.one
		check("door fallback result "+str(budget),ordinary,chosen)
		check("door fallback destination and clock "+str(budget),[expected.route,expected.has_route,deadline],[state.route,state.has_route,state.get("route_until",state.retry)-m._elapsed])
		check("one fresh door fallback search "+str(budget),[1,mini(budget,7)],[physical.motion_costs.one.searches,physical.motion_costs.one.candidates])
		if not failures.is_empty(): return
	p.open_doors = false

	var custom := Routed.new(c,shell); custom._scope = "course"; m._provider = weakref(custom)
	arrange_search(0.62)
	var routed: Dictionary = m._advance_actor("one")
	check("extension controls the route and keeps rechecks",true,routed.get("tactic") == "detour" and routed.travel.z > 0.066 and physical.motion_costs.one.searches == 0 and physical.motion_costs.one.segments == 4 and custom.routes == 1)
	if not failures.is_empty(): return
	arrange_search(0.62); custom.invalidate = func(): one.layout_ticket = {}
	var stale: Dictionary = m._advance_actor("one")
	check("route callback invalidates all borrowed facts",["stale",2,1,0,before,0],[stale.get("kind"),custom.routes,physical.motion_costs.one.segments,physical.motion_costs.one.searches,one.node.global_transform,one.sequence])
	check("route request was detached",[1,Vector3(9,0.44,0)],[ticket.request.content_ticket,c.sensing._tracks.one.goal.destination.position])
	one.layout_ticket = ticket; m._provider = weakref(facts)
	for points in [[Vector3.BACK,Vector3.INF],[Vector3.RIGHT*9]]:
		arrange_search(0.62)
		custom.invalidate = Callable(); custom.points = points
		m._provider = weakref(custom)
		check("invalid extension rejects before travel","invalid_route_extension",m._advance_actor("one").get("kind"))
		check("invalid extension leaves no cursor",0,one.sequence)
	for points in [[],[Vector3.RIGHT*2]]:
		arrange_search(0.62)
		custom.points = points
		check("absent or occupied extension falls back","detour",m._advance_actor("one").get("tactic"))
	m._provider = weakref(facts)
	if failures.is_empty(): exercise_table()
	if failures.is_empty(): exercise_opening()
	if failures.is_empty(): exercise_lost_sight()
	if failures.is_empty(): exercise_ground_proposals()
	physical.measure_motion = false; physical.motion_costs.clear()

func table_start(enhanced: bool) -> void:
	arrange_search(10.0)
	c.sensing.enhanced = enhanced
	var one: Dictionary = physical._bodies.one
	one.node.position.z = 13
	one.position = one.node.position
	one.node.force_update_transform()
	physical._index_body("one")
	c.sensing._tracks.one.goal.destination.position = Vector3(5,0.44,13)

func exercise_table() -> void:
	var one: Dictionary = physical._bodies.one
	var p: Dictionary = m._profiles.stock
	for enhanced in [false,true]:
		arrange_search(10.0)
		c.sensing.enhanced = enhanced
		var clear: Dictionary = m._advance_actor("one")
		check("ordinary clear approach "+str(enhanced),["approach",0],[clear.get("tactic"),physical.motion_costs.one.searches])
		table_start(enhanced)
		# Reverse the approach to exercise the other end of this edge.
		if enhanced:
			one.node.position.x = 4
			one.position = one.node.position
			one.node.force_update_transform()
			physical._index_body("one")
			c.sensing._tracks.one.goal.destination.position.x = -1
		var outside := false
		var passed := false
		for i in 160:
			packet()
			var result: Dictionary = m._advance_actor("one")
			if not result.ok:
				check("table travel",true,result)
				return
			if (one.position.z-13)*(1 if enhanced else -1) > 3.25: outside = true
			passed = one.position.x < 1.05 if enhanced else one.position.x > 2.95
			if passed: break
		print(["low obstacle",enhanced,one.position,physical.motion_costs.one.searches])
		check("round low edge before returning to clue "+str(enhanced),true,outside and passed)
		check("bounded local searches",true,physical.motion_costs.one.searches <= 6)
	for floor_delta in [-6.0,6.0]:
		table_start(false)
		for i in 70:
			packet()
			m._advance_actor("one")
			if m._states.one.has_route and one.position.distance_to(m._states.one.route) < 0.3: break
		check("reached live waypoint",true,m._states.one.has_route and one.position.distance_to(m._states.one.route) < 0.3)
		c.sensing._tracks.one.goal.destination.position.y += floor_delta
		packet()
		physical.motion_costs.clear()
		var resumed: Dictionary = m._advance_actor("one")
		check("different floor keeps ordinary approach "+str(floor_delta),["approach",0],[resumed.get("tactic"),physical.motion_costs.one.searches])
	table_start(false)
	p.detour_probes = 0
	for i in 30:
		packet()
		m._advance_actor("one")
	check("zero budget cannot skirt the edge",true,one.position.x < 1.2 and physical.motion_costs.one.searches == 0)
	p.detour_probes = 8
	table_start(false)
	p.route_ns = 25000000
	for i in 30:
		packet()
		m._advance_actor("one")
		if m._states.one.has_route: break
	check("authored expiry",m._elapsed+25000000,m._states.one.get("route_until"))
	# Clear the approach without changing targets. The old waypoint
	# remains valid until expiry, then cannot choose another leg.
	c.sensing._tracks.one.goal.destination.position = Vector3(-5,0.44,13)
	packet()
	check("current waypoint", "detour",m._advance_actor("one").get("tactic"))
	packet()
	check("expired waypoint",["approach",false],[m._advance_actor("one").get("tactic"),m._states.one.has_route])
	p.erase("route_ns")
	table_start(false)
	for i in 30:
		packet()
		m._advance_actor("one")
		if m._states.one.has_route: break
	check("active waypoint",true,m._states.one.has_route)
	var saved: Vector3 = one.position
	packet()
	c.sensing._tracks.one.goal.remaining = 0
	check("lost pursuit cancels before travel",["pursuit_stopped",false,saved],[m._advance_actor("one").kind,m._states.one.has_route,one.position])
	table_start(false)
	for i in 30:
		packet()
		m._advance_actor("one")
		if m._states.one.has_route: break
	packet()
	c.actors._actors.one.record.current.fatigue = 0
	check("interruption drops waypoint",["forced_state",false],[m._advance_actor("one").kind,m._states.one.has_route])
	c.actors._actors.one.record.current.fatigue = 10
	packet()
	check("fresh search on recovery",true,m._advance_actor("one").ok and m._states.one.has_route)

func exercise_opening() -> void:
	var loc: Node = shell.dungeon_assembly
	var layout := Node3D.new()
	loc.add_child(layout); loc._live = layout
	var owner := preload("res://scripts/loc/mechanisms.gd").new()
	owner.name = "Mechanisms"; layout.add_child(owner)
	owner.assembly = loc; owner.ticket = ticket
	owner.profile = {"collision":{"target_moving":false,"target_open":true}}
	var body := StaticBody3D.new(); layout.add_child(body)
	var area := Area3D.new(); layout.add_child(area)
	var box_shape := BoxShape3D.new(); box_shape.size = Vector3(1.2,2.2,0.15)
	var frame := Transform3D(Basis(Vector3.UP,PI/2),Vector3(0.45,1.1,0.65))
	var door := {"key":"test","ordinary":true,"body":body,"area":area,"box":box_shape,"frame":frame,
		"lock":0,"open":false,"pending":false,"motion":{}}
	owner._states.test = door
	var start := Vector3(0,0.44,0)
	check("closed leaf offers no steering",{},facts.movement_opening("course",ticket,start))
	door.motion = {"to":1.0}; body.collision_layer = 0; owner._target_layer(door)
	var opening: Dictionary = facts.movement_opening("course",ticket,start)
	check("opening offers original aperture",{"frame":frame,"size":box_shape.size},opening)
	if not failures.is_empty(): return
	check("stale layout has no steering",{},facts.movement_opening("course",{},start))
	check("stale scope has no steering",{},facts.movement_opening("other",ticket,start))
	check("distant doors stay out of the lookup",{},facts.movement_opening("course",ticket,Vector3.RIGHT*10))
	var p: Dictionary = m._profiles.stock
	var budget: int = p.detour_probes
	arrange_search(10.0)
	var step: Dictionary = m._advance_actor("one")
	check("rotate toward the opening",true,step.ok and step.travel.z > 0.06)
	check("retain the horizontal speed",snappedf(4.0/60,0.00001),snappedf(Vector2(step.travel.x,step.travel.z).length(),0.00001))
	check("one checked step without a retained route",[1,0,false],[physical.motion_costs.one.segments,physical.motion_costs.one.searches,m._states.one.has_route])
	# Move a second live capsule into the corrected step, before physics
	# publishes the new transform. The opening cannot authorize overlap.
	arrange_search(0.0)
	var two: Dictionary = physical._bodies.two
	two.node.position = start+Vector3.BACK*0.63
	two.position = two.node.position
	physical._index_body("two")
	var blocked: Dictionary = m._advance_actor("one")
	check("occupied alignment goes through normal fallback",true,blocked.ok and blocked.get("tactic") == "detour" and physical.motion_costs.one.results.get("occupied",0) > 0)
	check("live occupant stays clear",true,physical._bodies.one.node.global_position.distance_to(two.node.global_position) >= 0.6)
	arrange_search(10.0); p.detour_probes = 0
	check("zero detour policy keeps direct movement",true,is_equal_approx(m._advance_actor("one").travel.x,4.0/60))
	p.detour_probes = budget
	var custom := Extension.new(c,shell); custom._scope = "course"
	arrange_search(10.0); m._provider = weakref(custom)
	check("custom provider keeps control of movement",true,is_equal_approx(m._advance_actor("one").travel.x,4.0/60))
	m._provider = weakref(facts)
	door.motion = {}; door.open = true; owner._target_layer(door)
	check("settled open frame remains available",opening,facts.movement_opening("course",ticket,start))
	door.lock = 2
	check("locked frame offers no steering",{},facts.movement_opening("course",ticket,start))
	door.lock = 0
	var other := door.duplicate()
	other.key = "second"; other.frame = Transform3D(Basis.IDENTITY,Vector3(-0.5,1.1,-0.65))
	owner._states.second = other; owner._target_layer(other)
	check("ambiguous junction keeps ordinary steering",{},facts.movement_opening("course",ticket,start))
	other.open = false; owner._target_layer(other)
	check("closing one neighbour keeps the other",opening,facts.movement_opening("course",ticket,start))
	body.collision_layer = 1
	check("solid body vetoes the hint",{},facts.movement_opening("course",ticket,start))
	body.collision_layer = 0; door.motion = {"to":0.0}; owner._target_layer(door)
	check("closing removes all lookup entries",{},owner._openings)
	door.motion = {}; door.open = false; door.pending = true; owner._target_layer(door)
	check("pending closure offers no steering",{},facts.movement_opening("course",ticket,start))
	box_shape.size.x = 1.05
	door.pending = false; door.open = true; door.frame.origin = Vector3(1.35,1.1,-11)
	owner._target_layer(door)
	exercise_pursuers()
	loc._live = null; layout.free()
	exercise_frame_angles(p)

## A separate 1.05 m gap, clear of the old native actor poses. MOVE's
## live registry must keep bodies apart even within one physics frame.
func arrange_pair(formation: String) -> void:
	arrange_search(0.0)
	pursue("two",9)
	for id in ["one","two"]:
		var body: Dictionary = physical._bodies[id]
		c.sensing._tracks[id].goal.destination.position.z = -11.0
		body.node.position.z = -11.0
		if formation == "held":
			body.node.position.x = 1.35 if id == "one" else 0.74
		elif formation == "line":
			if id == "one": body.node.position.x = 0.61
		else:
			body.node.position.z += -0.305 if id == "one" else 0.305
			if formation == "jamb": body.node.position.x = 0.975
		body.position = body.node.position
		body.node.force_update_transform()
		physical._index_body(id)

func exercise_pursuers() -> void:
	var ground: Dictionary = m._profiles.stock
	var entries: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/movement.json")).entries
	var flying: Dictionary = entries.filter(func(e): return e.id == "flying-melee")[0].value
	# Keep the ordinary flight fallback available if steering regresses.
	var fields := {}
	for key in ["flight","detour_probes","detour_metres","retry_ns"]:
		fields[key] = {"provider":"@shipped/"+preload("res://scripts/data/npc_movement.gd").VERSION}
	c.actors.definitions._active.resources = {"npc.movement:profiles":{"records":{"stock":{"fields":fields}}}}
	check("air pair profile","air",flying.mode)
	for reverse: bool in [false,true]:
		for formation: String in ["abreast","line","jamb","air"]:
			m._profiles.stock = flying if formation == "air" else ground
			for id in ["one","two"]: physical._bodies[id].body.locomotion = "flying" if formation == "air" else "ground"
			arrange_pair(formation)
			var order := ["two","one"] if reverse else ["one","two"]
			var crossed := {}
			var closest := INF
			var searches := 0
			for tick in 90:
				packet()
				for id in order:
					var advance: Dictionary = m._advance_actor(id)
					if not advance.ok:
						check("pair step "+id,true,advance)
						return
					closest = minf(closest,physical._bodies.one.position.distance_to(physical._bodies.two.position))
					if physical._bodies[id].position.x > 1.78 and not crossed.has(id): crossed[id] = tick+1
				if crossed.size() == 2: break
			for costs: Dictionary in physical.motion_costs.values(): searches += costs.searches
			var label := "%s reverse=%s" % [formation,reverse]
			print([label,crossed,closest,searches])
			check("clear as a pair "+label,2,crossed.size())
			check("stable right of way "+label,"one",crossed.keys().front() if not crossed.is_empty() else "")
			check("separate capsules "+label,true,closest >= 0.60)
			check("no lateral searches "+label,0,searches)
	m._profiles.stock = ground
	c.actors.definitions._active.erase("resources")
	for id in ["one","two"]: physical._bodies[id].body.locomotion = "ground"
	arrange_pair("line")
	check("allow a leader's first turn","doorway_yield",m._advance_actor("two").kind)
	var before: int = physical.motion_costs.two.segments
	check("same packet keeps the yield","doorway_yield",m._advance_actor("two").kind)
	check("retry cannot repeat the probe",before,physical.motion_costs.two.segments)
	packet()
	check("unscheduled body cannot keep priority","detour",m._advance_actor("two").get("tactic"))
	arrange_pair("line")
	c.actors._actors.one.record.current.fatigue = 0
	check("incapacitated leader stays put","forced_state",m._advance_actor("one").kind)
	check("stationary occupant keeps ordinary avoidance","detour",m._advance_actor("two").get("tactic"))
	c.actors._actors.one.record.current.fatigue = 10
	for hold: String in ["attack_hold","forced_state"]: exercise_held_blocker(hold)
	arrange_search(10.0)

## Control just the current restrictions read by the stock encounter.
## A retry, a long wait or a new decision can never grant clearance.
func exercise_held_blocker(hold: String) -> void:
	arrange_pair("held")
	var previous: Variant = c.combat._provider
	if hold == "attack_hold":
		c.combat._provider = weakref(facts)
		c.combat._states.one = {"attack":{"phase":"active","profile":{"movement":"hold","movement_multiplier":0.0}}}
	else:
		c.timed_effects._live.one = {"status":{"paralyzed":true,"silenced":false,"free_action":false}}
	var blocker: Vector3 = physical._bodies.one.position
	var separate := true
	var held := true
	var retries := 0
	for tick in 180:
		packet()
		var front: Dictionary = m._advance_actor("one")
		var back: Dictionary = m._advance_actor("two")
		held = held and front.get("kind") == hold and physical._bodies.one.position == blocker
		var pos: Vector3 = physical._bodies.two.position
		separate = separate and back.ok and pos.x < blocker.x and pos.distance_to(blocker) >= 0.60
		if back.get("kind") == "blocked_wait": retries += 1
	check("held at the threshold "+hold,true,held)
	check("solid through repeated retries "+hold,true,separate and retries > 1)
	c.combat._states.erase("one"); c.combat._provider = previous
	c.timed_effects._live.erase("one")
	for tick in 60:
		packet()
		for id in ["one","two"]:
			var result: Dictionary = m._advance_actor(id)
			separate = separate and result.ok and physical._bodies.one.position.distance_to(physical._bodies.two.position) >= 0.60
		if physical._bodies.two.position.x > 1.78: break
	check("release restores a clear route "+hold,true,separate and physical._bodies.two.position.x > 1.78)

func exercise_frame_angles(p: Dictionary) -> void:
	var rule := preload("res://scripts/rule/npc_doorway.gd")
	var opening := {"frame":Transform3D.IDENTITY,"size":Vector3(1.2,2.2,0.15)}
	var body := {"height":1.6,"radius":0.4}
	for side: float in [1.0,-1.0]:
		var straight := Vector3.FORWARD*side*0.1
		var target := straight*40.0
		var start := Vector3(0,0,side)
		check("clear crossing stays direct",straight,rule.step(opening,start,target,straight,body,p,"ground"))
		start.x = 0.8
		var toward := (target-start).normalized()*0.1
		var air: Vector3 = rule.step(opening,start,target,toward,body,p,"air")
		check("flyer aligns with either side",true,air.x < toward.x and is_equal_approx(air.length(),toward.length()))
		check("above the lintel keeps flight alignment",toward,rule.step(opening,start+Vector3.UP*0.5,target,toward,body,p,"air"))
		check("same side never attracts",toward,rule.step(opening,start,-target,toward,body,p,"ground"))
		check("other floor never attracts",toward,rule.step(opening,start+Vector3.DOWN*3,target,toward,body,p,"ground"))
		check("no fit never attracts",toward,rule.step(opening,start,target,toward,{"radius":0.61},p,"ground"))
		var near := Vector3(0.21,0,0.47*side)
		var fast: Vector3 = rule.step(opening,near,target,straight*4,body,p,"ground")
		check("fast correction ends at the centre",true,(near+fast).is_equal_approx(Vector3(0,0,near.z)))

func exercise_lost_sight() -> void:
	arrange_search(10.0)
	var one: Dictionary = physical._bodies.one
	var track: Dictionary = c.sensing._tracks.one.goal
	one.node.position.z = -6.0; one.node.force_update_transform(); physical._index_body("one")
	var clue := {"sense":"sight","precision":"exact","position":Vector3(1.5,0.44,-6),"simulation_ns":1}
	track.observation = clue
	track.destination = clue
	c.sensing._elapsed = 2
	var advance: Dictionary = m._advance_actor("one")
	check("wall inside melee spacing keeps pursuit of the old sighting",true,advance.get("tactic") == "approach" and advance.travel.x > 0.066)
	check("movement cannot refresh the clue",1,track.observation.simulation_ns)
	if not failures.is_empty(): return
	packet()
	track.destination = {"sense":"hearing","precision":"area","centre":clue.position,"radius":3.0}
	track.observation = track.destination
	check("hearing inside its search area still stops","search_area",m._advance_actor("one").kind)
	packet()
	track.destination = clue; track.observation = clue
	track.remaining = 0
	check("expired contact stops before planning","pursuit_stopped",m._advance_actor("one").kind)
	check("no extra movement on area arrival or expiry",1,one.sequence)
	check("no probe on area arrival or expiry",1,physical.motion_costs.one.get("route_rays"))
	arrange_search(10.0)
	var search_start: Vector3 = one.node.global_position
	track = c.sensing._tracks.one.goal
	track.destination = {"sense":"hearing","precision":"area","centre":search_start+Vector3.LEFT,"radius":3.0}
	track.observation = track.destination
	packet(62500000)
	check("nearby sound behind the observer still stops travel","search_area",m._advance_actor("one").kind)
	var turned: Vector3 = -one.node.basis.z
	check("one eligible idle turn",true,is_equal_approx(turned.angle_to(Vector3.RIGHT),deg_to_rad(20.0)))
	check("same interval cannot turn twice",["search_area",1,turned],[m._advance_actor("one").kind,one.sequence,-one.node.basis.z])
	for tick in 10:
		packet(62500000)
		m._advance_actor("one")
	check("faces approximate clue without leaving the spot",true,one.node.global_position == search_start and (-one.node.basis.z).dot(Vector3.LEFT) > 0.92)
	check("turning in place requires no route or body probes",{},physical.motion_costs)
	check("aligned and released",true,one.last.is_empty() and one.sequence == 8)
	arrange_search(0.78)
	for id in ["one","two"]:
		var body: CharacterBody3D = physical._bodies[id].node
		body.position.z = -6.0; body.force_update_transform(); physical._index_body(id)
	var start: Vector3 = one.node.global_position
	check("intervening actor takes precedence over the wall",false,physical.static_route_blocker(m,"course","one",ticket,start,clue.position).get("blocked"))
	check("stale route origin rejects","stale",physical.static_route_blocker(m,"course","one",ticket,start+Vector3.RIGHT,clue.position).get("kind"))
	check("stale layout rejects","stale",physical.static_route_blocker(m,"course","one",{},start,clue.position).get("kind"))
	check("rejections do not touch physics",1,physical.motion_costs.one.get("route_rays"))
	arrange_search(10.0)
	clue.position.z = 0
	track = c.sensing._tracks.one.goal
	track.destination = clue; track.observation = clue
	check("clear old point respects classic spacing","face",m._advance_actor("one").get("tactic"))

func exercise_melee_start() -> void:
	# The same live pair, two metres apart. A failed proof must return to
	# ordinary source, targeting and geometry checks, never grant a start.
	var attacks: RefCounted = c.combat
	for owner: RefCounted in [attacks,c.physical]:
		owner._scope = "course"; owner._provider = weakref(facts)
	attacks._real_settlement = true
	c.enemies._forget_runtime_actor("one")
	c.enemies._residents.one.archetype.physical = "beast"
	c.physical._policy = {"ranks":{"base":0}}
	c.physical._definitions.beast = {"value":{"kind":"model","natural_rank":0,"minimum_rank":0}}
	var p := {"reach":0.75,"metres_per_reference":2.0,"prediction_metres":0.0}
	attacks._prepare_step_read()
	check("distant player permits a pure miss",true,attacks._outside_start_reach("one",p))
	check("distance check borrows a frozen ticket",true,m.player_melee_ticket("course","one",facts).is_read_only())
	var track: Dictionary = c.sensing._tracks.one.goal
	var destination: Dictionary = track.destination
	track.destination = {}
	check("no destination must keep no-intent handling",false,attacks._outside_start_reach("one",p))
	track.destination = destination
	p.prediction_metres = 0.2
	check("tangent to predicted capsule needs full contact",false,attacks._outside_start_reach("one",p))
	p.prediction_metres = 0.0
	m._bash_intents.one = {"door":"nearby"}
	check("bash target may be closer",false,attacks._outside_start_reach("one",p))
	m._bash_intents.clear()
	c.items.equipment._pending.one = {}
	check("equipment recovery cannot be hidden by distance",false,attacks._outside_start_reach("one",p))
	c.items.equipment._pending.clear()
	c.placement._state.ticket = {}
	check("stale placement cannot prove a miss",false,attacks._outside_start_reach("one",p))
	c.placement._state.ticket = ticket
	c.sensing._peace.one = {"goal":true}
	check("protected remains distinct from miss",false,attacks._outside_start_reach("one",p))
	c.sensing._peace.clear()
	m._provider = weakref(extension)
	check("replacement source selection still runs",false,attacks._outside_start_reach("one",p))
	m._provider = weakref(facts)
	attacks._waiting_read = null

func exercise_ground_proposals() -> void:
	arrange_search(10.0)
	var one: Dictionary = physical._bodies.one
	var tuning: Dictionary = m._profiles.stock.surface
	var bounds := AABB(Vector3(-20,-2,-20),Vector3(40,8,40))
	one.node.position.z = -6.0; one.node.force_update_transform(); physical._index_body("one")
	var start: Vector3 = one.node.global_position
	var options: Array[Vector3] = [Vector3(2,0,0.5),Vector3.BACK*2]
	var slide: Dictionary = physical.probe_motion(m,"course","one",ticket,options[0],tuning,"ground")
	check("performed motion may slide at the wall",true,slide.ok and slide.deflected)
	if not failures.is_empty(): return
	var route: Dictionary = physical.first_ground_route(m,"course","one",ticket,start,options,tuning,bounds)
	check("clear proposals reject that slide and try the next direction",true,route.has("route") and is_equal_approx(route.route.z,-4.0) and physical.motion_costs.one.results.get("route_deflected") == 1)
	var narrow := AABB(Vector3(-4,-2,-8),Vector3(8,6,4.1))
	check("whole capsule fits inside media bounds or route rejects",false,physical.first_ground_route(m,"course","one",ticket,start,options,tuning,narrow).has("route"))
	# The player is absent from the NPC registry. A live player crossing
	# the second option changes the result, without waiting for a frame.
	var player := CharacterBody3D.new(); var shape := CollisionShape3D.new()
	player.collision_layer = 0; shape.shape = one.motor._shape.shape.duplicate()
	player.add_child(shape); scene.add_child(player)
	c.player_actor = "goal"; c.placement._actor_scope = "course"; c.placement._state = {"ticket":ticket}
	c.placement._actor = player; c.placement._shape = shape
	player.position = start+Vector3.BACK
	check("player blocks candidate midway",false,physical.first_ground_route(m,"course","one",ticket,start,options,tuning,bounds).has("route"))
	player.position.x = -3
	check("next search observes vacated player space",route,physical.first_ground_route(m,"course","one",ticket,start,options,tuning,bounds))
	var behind_wall := start+Vector3.RIGHT*2
	player.position = start+Vector3.RIGHT*0.8
	check("live player precedes static obstruction",false,physical.static_route_blocker(m,"course","one",ticket,start,behind_wall).get("blocked"))
	player.position = behind_wall
	check("player beyond the wall cannot mask it",true,physical.static_route_blocker(m,"course","one",ticket,start,behind_wall).get("blocked"))
	exercise_melee_start()
	c.player_actor = ""; c.placement._actor = null; c.placement._shape = null; player.free()
	check("proposals leave physical state untouched",[start,0,{}],[one.node.global_position,one.sequence,one.last])
	one.node.position.z = 6.0; one.node.force_update_transform(); physical._index_body("one")
	start = one.node.global_position
	options = [Vector3.RIGHT*1.3]
	var step: Dictionary = physical.probe_motion(m,"course","one",ticket,options[0],tuning,"ground")
	check("native obstacle permits a real step",true,step.ok and step.position.y > start.y+0.2 and not step.get("deflected",false))
	if not failures.is_empty(): return
	route = physical.first_ground_route(m,"course","one",ticket,start,options,tuning,bounds)
	check("step opportunity precedes deflection rejection",step.position,route.get("route"))
	check("stale start rejects","pose_changed",physical.first_ground_route(m,"course","one",ticket,start+Vector3.RIGHT,options,tuning,bounds).get("kind"))
	check("stale ticket rejects","stale",physical.first_ground_route(m,"course","one",{},start,options,tuning,bounds).get("kind"))
	exercise_air_proposals()
	exercise_flight_retry()
	completed = true

func exercise_flight_retry() -> void:
	var entries: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/movement.json")).entries
	var profile: Dictionary = entries.filter(func(e): return e.id == "flying-melee")[0].value
	var policy := preload("res://scripts/data/npc_movement.gd")
	var source := {"provider":"@shipped/"+policy.VERSION}
	var definitions := preload("res://scripts/data/definition_registry.gd").new()
	definitions._active = {"resources":{"npc.movement:profiles":{"records":{"flyer":{"fields":{"retry_ns":source}}}}}}
	check("stock exhausted air search waits half a second",500000000,policy.blocked_flight_interval(profile,definitions,"flyer"))
	var fields: Dictionary = definitions._active.resources["npc.movement:profiles"].records.flyer.fields
	for key: String in ["flight","detour_probes","detour_metres"]: fields[key] = source.duplicate()
	check("shipped flight has local search",true,policy.local_flight_search(profile,definitions,"flyer"))
	for key: String in ["flight","detour_probes","detour_metres"]:
		fields[key].provider = "@loose"
		check("explicit search field preserves authored grid "+key,false,policy.local_flight_search(profile,definitions,"flyer"))
		fields[key].provider = source.provider
	var options: Array[Vector3] = m._flight_directions(Vector3.RIGHT,Vector3.RIGHT*2.0,1.0,2.0)
	check("tilt pair, stair diagonal and four forward or side options",7,options.size())
	check("blocked approaches do not loop through reverse waypoints",true,options.all(func(v: Vector3): return v.x >= -0.000001))
	check("first two options test both pitches",true,options[0].y > 0 and options[1].y < 0)
	check("full-height stair approach",Vector3(2,2,0),options[2])
	check("first lateral option is 45 degrees",true,is_equal_approx(options[3].angle_to(Vector3.RIGHT),PI/4.0))
	check("vertical pursuit checks different headings",options,m._flight_directions(Vector3.UP,Vector3.RIGHT*2.0,1.0,2.0))
	var route := {}
	m._flight_waypoint(route,profile,4.0,Vector3.UP,4.0)
	check("successful one-second route keeps its original grace",1250000000,route.route_until-m._elapsed)
	source.provider = "@loose"
	check("explicit quarter-second override survives",250000000,policy.blocked_flight_interval(profile,definitions,"flyer"))
	profile.retry_ns = 320000000
	check("custom retry remains exact",320000000,policy.blocked_flight_interval(profile,definitions,"flyer"))

func exercise_air_proposals() -> void:
	arrange_search(10.0)
	var one: Dictionary = physical._bodies.one
	one.body.locomotion = "flying"
	one.node.position = Vector3(0,1,-6); one.node.force_update_transform(); physical._index_body("one")
	var start: Vector3 = one.node.global_position
	var tuning: Dictionary = m._profiles.stock.surface
	var bounds := AABB(Vector3(-20,-2,-20),Vector3(40,8,40))
	var offsets: Array[Vector3] = [Vector3.DOWN*0.8,Vector3.UP*0.5]
	var angles: Array[float] = [0.0]
	var across := Vector3.RIGHT*2
	var route: Dictionary = physical.first_air_route(m,"course","one",ticket,start,across,offsets,angles,tuning,bounds)
	check("floor and wall block both square and diagonal flight",true,route.get("available",false) and not route.has("route"))
	var alternatives: Array[Vector3] = [across,Vector3.BACK*2,Vector3.LEFT*2]
	physical.motion_costs.clear()
	route = physical.first_air_route(m,"course","one",ticket,start,across,[],[],tuning,bounds,[],alternatives)
	check("stop at first clear flight direction",[start+alternatives[1],2],[route.get("route"),physical.motion_costs.one.segments])
	alternatives[2] = Vector3.UP*9
	check("overlong proposals reject before selection","invalid_air_route",physical.first_air_route(m,"course","one",ticket,start,across,[],[],tuning,bounds,[],alternatives).get("kind"))
	var level: Array[Vector3] = [across,Vector3.BACK*2]
	route = physical.first_air_route(m,"course","one",ticket,start,across,offsets,angles,tuning,bounds,level)
	check("ordered level fallback after height checks",true,route.get("level",false) and route.route == start+level[1])
	angles.append(PI/2)
	route = physical.first_air_route(m,"course","one",ticket,start,across,offsets,angles,tuning,bounds)
	check("ordered lateral after blocked forward flight",true,route.get("route") == start+offsets[1] and route.get("end") == start+offsets[1]+across.rotated(Vector3.UP,PI/2))
	if not failures.is_empty(): return
	check("ordinary flight probe agrees",true,physical.probe_air_route(m,"course","one",ticket,[route.route,route.end],tuning).ok)
	var narrow := AABB(Vector3(-4,0,-7),Vector3(8,6,4))
	check("capsule exits dry bounds",false,physical.first_air_route(m,"course","one",ticket,start,across,offsets,angles,tuning,narrow).has("route"))
	check("flight refuses stale ticket","stale",physical.first_air_route(m,"course","one",{},start,across,offsets,angles,tuning,bounds).get("kind"))
	# Block the vertical lift with a live body. The diagonal away from it
	# remains clear, then the next search must see the vacated lift.
	var other: Dictionary = physical._bodies.two
	other.node.position = start+Vector3.UP*1.2; other.node.force_update_transform(); physical._index_body("two")
	var diagonal: Dictionary = physical.first_air_route(m,"course","one",ticket,start,across,offsets,angles,tuning,bounds)
	check("clear diagonal when lift occupied",true,diagonal.get("route") == route.end and not diagonal.has("end"))
	other.node.position.x = 10; other.node.force_update_transform(); physical._index_body("two")
	check("fresh vertical search",route,physical.first_air_route(m,"course","one",ticket,start,across,offsets,angles,tuning,bounds))
	# All 16 vertical legs fit, while this narrow fan has no horizontal
	# exit. Exhaust every admitted slot without reducing the search budget.
	var heights: Array[Vector3] = []
	var fan: Array[float] = []
	var exits: Array[Vector3] = []
	for i in 8:
		heights.append(Vector3.UP*float(i+1)*0.05)
		heights.append(-heights.back())
	for i in range(-8,9):
		fan.append(i*0.02)
		if i != 0: exits.append(across.rotated(Vector3.UP,fan.back()))
	physical.motion_costs.clear()
	var blocked: Dictionary = physical.first_air_route(m,"course","one",ticket,start,across,heights,fan,tuning,bounds,exits)
	check("full blocked flight budget preserves every option",true,blocked.get("available",false) and not blocked.has("route") and physical.motion_costs.one.segments == 576)
	# Exercise the regular motor as an independent reference at the wall,
	# floor and joint, including blocked-to-clear transitions on one query.
	var space: PhysicsDirectSpaceState3D = one.node.get_world_3d().direct_space_state
	var sweep := preload("res://scripts/move/npc_kinematic_motor.gd").AirSweep.new(one.motor,space,tuning)
	for from: Vector3 in [start,start+Vector3.UP*0.3,start]:
		for motion: Vector3 in [across,Vector3.DOWN,Vector3(2,-1.15,0),Vector3.BACK*2,Vector3.UP*0.3]:
			var ordinary: Dictionary = one.motor.segment(from,motion,tuning,false)
			check("prepared flight matches full motor "+str(from)+" "+str(motion),ordinary,sweep.probe(from,motion))
	check("air route leaves motion untouched",[start,0,{}],[one.node.global_position,one.sequence,one.last])
