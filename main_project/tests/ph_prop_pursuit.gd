extends "res://tests/ph_enemy_course.gd"
## Report 18. Stock entry except the checked landing and the explicitly
## positioned rat. The U tables and the archer are at their source positions.
const PREFIX := "placement-00001/record-"
const TABLE_START := Vector3(16.8,12.8,-5.675)
const PLINTH_START := Vector3(31.825,0,-14.35)
var rat := ""
var archer := ""
var subjects := []
var surfaces := {}
var previous := {}
var view_only := false

func tables() -> bool: return stage == "prop-tables"
func gap() -> bool: return stage in ["prop-gap","prop-mod","prop-reader"]

func plinth_start() -> Vector3:
	return Vector3(32.125,0,-12.15) if stage == "prop-center" else PLINTH_START

func arrival_marker() -> Array:
	if stage == "prop-center": return [Vector3(29.5,0,-15.7),Vector3.FORWARD]
	if gap(): return [Vector3(21.075,0,-19.2),Vector3.RIGHT]
	return [Vector3(19.225,12.8,-10.75),Vector3.BACK] if tables() else [Vector3(PLINTH_START.x,0,-11.925),Vector3.FORWARD]

func ready_pair() -> bool:
	if not super.ready_pair(): return false
	rat = observations.markers.get(PREFIX+"00117","")
	archer = observations.markers.get(PREFIX+"00005","")
	subjects = [rat,archer] if tables() else [rat]
	for id: String in [rat,archer]:
		var origin := Vector3(26,0.431143,-12.775) if id == rat else Vector3(19.225,13.70594,-5.675)
		var b: Dictionary = core.enemies.placement._bodies.get(id,{})
		var valid: bool = not b.is_empty() and origin.distance_to(b.node.global_position) < 0.001 and core.actors.vital_projection(scope,id).current.health > 0
		check("live source "+id,true,valid)
		if not valid: return false
		check("assigned archetype and body "+id,["dungeon-rat",0.85,0.3] if id == rat else ["dungeon-archer",1.8,0.32],
			[observations.residents[id][0],b.body.height,b.body.radius])
		surfaces[id] = core.movement.profile(id).value.surface
	check("content locked","locked",core.actors.definitions.preparation_gate().get("kind"))
	return true

func place(actor: String, sole: Vector3) -> void:
	var owner: Node = core.enemies.placement
	var b: Dictionary = owner._bodies[actor]
	var center := sole+Vector3.UP*(float(b.body.height)*0.5+0.01)
	b.node.global_position = center
	b.position = center
	var player: Vector3 = shell.placement._actor.global_position
	b.node.look_at(Vector3(player.x,center.y,player.z))
	b.node.force_update_transform()
	owner._index_body(actor)
	owner._invalidate_pose(actor)
	core.sensing.relevance.wake(actor)

## Independent witnesses. Neither a waypoint nor a pose is given to NPC.
## Follow full capsule segments with the same support and occupancy tests.
func witness(id: String, sole: Vector3, points: Array) -> Dictionary:
	var owner: Node = core.enemies.placement
	var b: Dictionary = owner._bodies[id]
	var surface: Dictionary = surfaces[id]
	var player: Dictionary = shell.placement.sensory_pose(scope,core.world._ticket)
	var pos := sole+Vector3.UP*(float(b.body.height)*0.5+0.01)
	var path := [pos]
	for point: Vector2 in points:
		var v := Vector3(point.x-pos.x,0,point.y-pos.z)
		var step: Dictionary = b.motor.segment(pos,v,surface,true)
		if step.ok: step = owner._check_occupancy(scope,id,step,b.motor._shape.shape,player,surface)
		if not step.ok or step.get("deflected",false):
			return {"clear":false,"reason":step.get("kind","slide"),"path":path}
		pos = step.position
		path.append(pos)
	return {"clear":true,"path":path}

func confirm_solids() -> bool:
	var space: PhysicsDirectSpaceState3D = shell.dungeon_assembly.placement_space(core.world._ticket)
	var points := {"00046":Vector3(20,14.5,-8),"00047":Vector3(17,14.5,-8),"00065":Vector3(20,14.5,-10)} if tables() else {
		"00120":Vector3(32.2,2,-18.7),"00121":Vector3(32.2,2,-13.2),"00100":Vector3(30,2,-13)}
	observations.solids = {}
	for record: String in points:
		var start: Vector3 = points[record]
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(start,start+Vector3.DOWN*2.5))
		var match_id: bool = not hit.is_empty() and shell.dungeon_assembly._hit_record(hit.collider,hit.shape) == PREFIX+record
		check("LOC collision "+record,true,match_id)
		if not match_id: return false
		observations.solids[record] = [hit.position,hit.normal,hit.shape]
	return true

func geometry() -> bool:
	if not confirm_solids(): return false
	observations.paths = {}
	for id: String in [rat,archer]:
		var b: Dictionary = core.enemies.placement._bodies[id]
		previous[id] = b.node.global_position
		var supported: bool = b.motor.segment(previous[id],Vector3.ZERO,surfaces[id],true).ok
		check("full initial support "+id,true,supported)
		if not supported: return false
		if gap(): continue
		var start := TABLE_START if tables() else plinth_start()
		var straight := [Vector2(start.x,-9.7 if tables() else -12.75)]
		var open := [Vector2(16.8,-6.7),Vector2(22.9,-6.7),Vector2(22.9,-9.75),Vector2(20.25,-9.75)] if tables() else [Vector2(31,-14.35),Vector2(31,-12.25)]
		var closed := [Vector2(13.6,-6.7),Vector2(11,-6.7)] if tables() else [Vector2(32.85,-14.35),Vector2(32.85,-12.25)]
		if stage == "prop-center":
			straight = [Vector2(start.x,-13.5)]
			open = [Vector2(31,-12.15),Vector2(31,-14.25)]
			closed = [Vector2(32.85,-12.15),Vector2(32.85,-14.25)]
		var paths := {"direct":witness(id,start,straight),"open":witness(id,start,open),"closed":witness(id,start,closed)}
		observations.paths[id] = paths
		var fits: bool = not paths.direct.clear and paths.open.clear and not paths.closed.clear
		check("cross, open side, closed side "+id,true,fits)
		if not fits: return false
	return true

func turn(next: int) -> void:
	leg = next
	action = "hold"
	if gap():
		key(KEY_2,true)
		action = "grab"

func next_leg() -> bool:
	var n := ticks.size()
	if view_only: return n < 142 and core.gates.simulation()
	if gap():
		match n:
			1: key(KEY_2,false)
			2: grab_edge(true)
			3: grab_edge(false); action = "hold"
			190: key(KEY_W,true); action = "walk"
			265: key(KEY_W,false); action = "hold"
	else:
		if n == 190:
			key(KEY_A,true)
			action = "step clear"
		if n == 250:
			key(KEY_A,false)
			action = "hold"
	return n < 360 and core.gates.simulation()

func record_step(elapsed: int) -> void:
	super.record_step(elapsed)
	var tick_sample: Dictionary = ticks.back()
	tick_sample.pursuit = {}
	for id: String in subjects:
		var b: Dictionary = core.enemies.placement._bodies[id]
		var m: Dictionary = core.movement._result.actors.get(id,{})
		var intent: Dictionary = core.sensing.movement_intent(scope,id)
		var s: Dictionary = core.movement._states.get(id,{})
		var row := {"from":previous[id],"travel":b.node.global_position-previous[id],"tactic":m.get("tactic",""),
			"permission":core.combat.movement_permission(id),"route_until":s.get("route_until",0),
			"destination":intent.get("destination",{}),"sequence":b.sequence,"blocked":m.get("reason","")}
		if details:
			row.swept = b.motor.sweep_sample
			b.motor.sweep_sample = []
		tick_sample.pursuit[id] = row
		previous[id] = b.node.global_position

func arrow(e: Dictionary) -> void:
	events.append([ticks.size(),e.actor,e.kind,e.target,e.point])

func encounter() -> void:
	view_only = host.fixture.get("prop_view",false)
	if not geometry(): return
	if not gap():
		place(rat,TABLE_START if tables() else plinth_start())
		await frames(3)
		var b: Dictionary = core.enemies.placement._bodies[rat]
		previous[rat] = b.node.global_position
		var safe: bool = b.motor.segment(previous[rat],Vector3.ZERO,surfaces[rat],true).ok
		check("supported controlled rat",true,safe)
		if not safe: return
	if DisplayServer.get_name() != "headless":
		if stage == "prop-center":
			shell.view.place_facing(scope,{"version":1,"yaw":135.0,"pitch":10.0})
			await frames(3)
		await capture(host,"room")
		if stage == "prop-center":
			shell.view.place_facing(scope,{"version":1,"yaw":0.0,"pitch":0.0})
			await frames(3)
	for id: String in subjects:
		if details: core.enemies.placement._bodies[id].motor.sweep_sample = []
	core.archery.presentation_cue.connect(arrow)
	await course()
	core.archery.presentation_cue.disconnect(arrow)
	for id: String in subjects: core.enemies.placement._bodies[id].motor.sweep_sample = null
	key(KEY_A,false)
	key(KEY_W,false)
	write(sandbox.path_join("props.json"),JSON.stringify(ticks))
	if view_only:
		# End this separate pass with simulation stopped. No capture or
		# camera changes inside the timed course.
		check("pursuit snapshot",142,ticks.size())
		check("view of open side",true,shell.view.place_facing(scope,{"version":1,"yaw":114.0 if tables() else -27.0,"pitch":13.0 if tables() else 23.0}))
		await frames(3)
		await capture(host,"pursuit")
		return
	if stage == "prop-center" and DisplayServer.get_name() != "headless":
		shell.view.place_facing(scope,{"version":1,"yaw":93.0,"pitch":19.0})
		await frames(3)
	if DisplayServer.get_name() != "headless": await capture(host,"end")
	check("complete live observation",360,ticks.size())
	for id: String in subjects:
		check("pursuing "+id,true,ticks.any(func(t): return id in t.active and t.actors[id][0] == core.player_actor))

	if ticks.size() != 360: return
	if gap():
		check_gap()
	elif tables():
		check_tables()
	else:
		var hits := events.filter(func(e): return e[1] == "settled" and e[2].actor == rat and e[2].target == core.player_actor)
		if stage == "prop-center" and details:
			check("rat slides against loot pedestal",true,ticks.slice(0,15).any(func(t):
				return t.pursuit[rat].swept.any(func(v): return v[3] == PREFIX+"00121")))
		check("strike from exposed side",true,not hits.is_empty() and hits[0][0] < 190 and hits[0][2].swing_origin.x < 31.71875)
		check("strafed past the open side",true,ticks[90].actors[rat][5].x < 31.4)
		check("follows moving target",true,ticks[250].actors[rat][5].x < 30 and ticks[250].player.x < 28)

func check_gap() -> void:
	var retries := []
	for i in ticks.size():
		if ticks[i].actors[rat][4] == "blocked_wait": retries.append(i)
	check("exhausted against room wall",true,retries.size() >= 4)
	if retries.is_empty(): return
	var start: int = retries.front()
	var due: int = retries.back()+15
	check("retry after stepping clear",true,due > 190 and due < ticks.size())
	if due >= ticks.size(): return
	var held := true
	var bounded := true
	for i in range(start,due):
		var t: Dictionary = ticks[i]
		var retry := (i-start)%15 == 0
		held = held and t.actors[rat][4] == ("blocked_wait" if retry else "wait") and t.pursuit[rat].travel == Vector3.ZERO and rat in t.active
		if not details: continue
		if retry:
			bounded = bounded and t.motion[rat].candidates == 8 and t.sweeps[rat] < 31 and t.pursuit[rat].swept[0][3] == PREFIX+"00100"
		else: bounded = bounded and not t.motion.has(rat)
	check("no false movement between retries",true,held)
	if details: check("bounded lifts only on due ticks",true,bounded)
	check("first due movement and sustained progress",true,ticks[due].pursuit[rat].travel.x > 0 and ticks.back().actors[rat][5].x > 26)
	check("no blind strikes",true,events.is_empty())

func check_tables() -> void:
	check("stock hostility after language check","failed",ticks[0].actors[archer][3])
	check("stationary then walking",true,ticks[189].player == ticks[0].player and ticks[249].player.x > 23)
	for id: String in subjects:
		var passed_end := false
		var cleared := false
		var searches := 0
		var bounded := true
		var hit_record := false
		for i in ticks.size():
			var t: Dictionary = ticks[i]
			var row: Dictionary = t.pursuit[id]
			var pos: Vector3 = t.actors[id][5]
			if i < 190:
				if pos.x > 22.42 and pos.z < -7.55: passed_end = true
				if passed_end and pos.z < -9.15: cleared = true
			if not details: continue
			var count: Dictionary = t.motion.get(id,{})
			searches += int(count.get("searches",0))
			if count.get("candidates",0) > 8 or row.blocked == "initial_overlap": bounded = false
			for hit: Array in row.swept:
				if hit[3] == PREFIX+("00047" if id == rat else "00046"): hit_record = true
		check("outside end and beyond long edge before player moves "+id,true,cleared)
		if details:
			check("real tabletop contact "+id,true,hit_record)
			check("bounded retries without embedded start "+id,true,bounded and searches > 0 and searches < 10)
		var hit := events.any(func(e): return e[1] == "settled" and e[2].actor == id and e[2].target == core.player_actor and e[2].swing_origin.z < -9.15)
		check("exposed melee marker "+id,true,hit)
