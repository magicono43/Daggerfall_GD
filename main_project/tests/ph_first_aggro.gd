extends "res://tests/ph_enemy_course.gd"
## Run from the cave, open its door, round the rat and ascend the west ramp.
const CAVE := Vector3(12.8,0,-38)
const PATH := [Vector2(12.8,-19.2),Vector2(21.1,-19.2),Vector2(26.6,-19.2),
	Vector2(26.6,-16),Vector2(17.1,-16),Vector2(17.1,-10.5),Vector2(39.5,-11.9),Vector2(47.8,-11.9),Vector2(47.8,-16),Vector2(46.1,-16)]
const EXPECT := {117:"dungeon-rat",116:"dungeon-bat",115:"dungeon-imp"}
var group := {}
var door_tick := -1
var leg_start := 0

func arrival_marker() -> Array: return [CAVE,Vector3.BACK]

func ready_pair() -> bool:
	if not super.ready_pair(): return false
	for id: int in EXPECT:
		var actor: String = observations.markers.get("placement-00001/record-%05d"%id,"")
		var matches: bool = not actor.is_empty() and observations.residents[actor][0] == EXPECT[id]
		check("living source "+str(id),true,matches)
		if not matches: return false
		group[id] = actor
	observations.group = group
	return true

func turn(next: int) -> void:
	leg = next
	leg_start = ticks.size()
	if leg == PATH.size():
		key(KEY_W,false)
		key(KEY_SHIFT,false)
		action = "wait"
		return
	var pos: Vector3 = shell.placement._actor.global_position
	var v: Vector2 = PATH[leg]-Vector2(pos.x,pos.z)
	var yaw := rad_to_deg(atan2(v.x,-v.y))
	shell.view.place_facing(scope,{"version":1,"yaw":yaw,"pitch":0.0})
	if leg == 2 and door_tick < 0:
		key(KEY_W,false)
		key(KEY_2,true)
		action = "grab"
		door_tick = ticks.size()
		return
	key(KEY_SHIFT,true)
	key(KEY_W,true)
	action = "run "+str(yaw)

func next_leg() -> bool:
	if ticks.size() >= 1400 or not core.gates.simulation(): return false
	if leg == PATH.size(): return ticks.size()-leg_start < 380
	if leg == 2 and ticks.size()-door_tick <= 75:
		match ticks.size()-door_tick:
			1: key(KEY_2,false)
			2: grab_edge(true); action = "click"
			3: grab_edge(false); action = "opening"
			75: turn(2)
		return true
	var pos: Vector3 = shell.placement._actor.global_position
	var here := Vector2(pos.x,pos.z)
	if here.distance_to(PATH[leg]) < 0.14 or (leg >= 6 and absf(here.x-PATH[leg].x) < 0.1 and leg != 8): turn(leg+1)
	return ticks.size()-leg_start < 300

func encounter() -> void:
	await course()
	key(KEY_W,false)
	key(KEY_SHIFT,false)
	write(sandbox.path_join("aggro.json"),JSON.stringify(ticks))

	check("reached the upper passage",PATH.size(),leg)
	for actor: String in group.values():
		check("pursues "+actor,true,ticks.any(func(t): return actor in t.active))
	if leg != PATH.size(): return
	var joins := {}
	for i in ticks.size():
		for actor: String in ticks[i].active:
			if not joins.has(actor): joins[actor] = [i,ticks[i].actors[actor][1]]
	var other: String = observations.markers["placement-00001/record-00006"]
	check("quiet, single, then four distinct clue acquisitions",{
		group[117]:[211,"stealth-clue"],other:[445,"stealth-clue"],
		group[116]:[635,"stealth-clue"],group[115]:[1199,"stealth-clue"]},joins)
	check("Imp was scheduled before detection",true,ticks[914].actors.has(group[115]) and group[115] not in ticks[914].active)
	check("bat reaches settlement",true,events.any(func(e): return e[1] == "settled" and e[2].actor == group[116]))
	check("Imp releases its spell",true,events.any(func(e): return e[1] == "release" and e[2] == group[115]))
	if details:
		var retries := ticks.filter(func(t): return t.motion.get(group[117],{}).get("candidates",0) == 8)
		check("rat retries full fan without repeating the lift",true,retries.size() > 1 and retries.all(func(t): return t.sweeps[group[117]] < 31))
