extends "res://tests/ph_first_aggro.gd"
## Reproduce the reported round trip with stock assignments. Same outward
## input and hold as first-aggro. Only the player receives directions.
const RETURN := [Vector2(47.8,-16),Vector2(47.8,-11.9),Vector2(39.5,-10.9),
	Vector2(17.1,-10.9),Vector2(17.1,-16),Vector2(26.6,-16)]
var back := -1
var rat := ""

func return_leg() -> void:
	back += 1
	leg_start = ticks.size()
	if back == RETURN.size():
		key(KEY_W,false)
		key(KEY_SHIFT,false)
		action = "watch"
		shell.view.place_facing(scope,{"version":1,"yaw":115.0,"pitch":12.0})
		return
	var pos: Vector3 = shell.placement._actor.global_position
	var v: Vector2 = RETURN[back]-Vector2(pos.x,pos.z)
	var yaw := rad_to_deg(atan2(v.x,-v.y))
	shell.view.place_facing(scope,{"version":1,"yaw":yaw,"pitch":0.0})
	key(KEY_W,true)
	key(KEY_SHIFT,true)
	action = "return "+str(back)

func next_leg() -> bool:
	if back < 0 and super.next_leg(): return true
	if not core.gates.simulation() or leg < PATH.size(): return false
	if back < 0:
		return_leg()
		return true
	if back == RETURN.size(): return ticks.size()-leg_start < 90
	var pos: Vector3 = shell.placement._actor.global_position
	if Vector2(pos.x,pos.z).distance_to(RETURN[back]) < 0.15 or (back in [2,3,5] and absf(pos.x-RETURN[back].x) < 0.1):
		return_leg()
	return ticks.size()-leg_start < 310 and ticks.size() < 2330

func record_step(elapsed: int) -> void:
	super.record_step(elapsed)
	var b: Dictionary = core.enemies.placement._bodies[rat]
	var t: Dictionary = ticks.back()
	t.rat = {"position":b.node.global_position,"destination":core.sensing.movement_intent(scope,rat).get("destination",{}),
		"leg":back,"tactic":core.movement._result.actors.get(rat,{}).get("tactic","")}
	if details:
		t.rat.swept = b.motor.sweep_sample
		b.motor.sweep_sample = []

func encounter() -> void:
	rat = group[117]
	observations.loot = {}
	for r: Dictionary in core.world.treasure.records.values():
		if r.status != "absent": observations.loot[r.identity.record] = r.placement
	var b: Dictionary = core.enemies.placement._bodies[rat]
	if details: b.motor.sweep_sample = []
	await course()
	b.motor.sweep_sample = null
	key(KEY_W,false)
	key(KEY_SHIFT,false)
	write(sandbox.path_join("return.json"),JSON.stringify(ticks))
	if DisplayServer.get_name() != "headless": await capture(host,"return")
	check("imp door before return",PATH.size(),leg)
	check("back down ramp",RETURN.size(),back)
	if ticks.size() < 1805: return
	var pile: Array = observations.loot.get("record-00119",[])
	check("loot on right pedestal",true,pile.size()==3 and Vector3(pile[0],pile[1],pile[2]).distance_to(Vector3(32.125,1.06646,-13.2)) < 0.001)
	var corner := Vector3(32.54,0.435,-12.289)
	var waiting := true
	for i in range(701,1541):
		var t: Dictionary = ticks[i]
		var due := (i-701)%15 == 0
		waiting = waiting and rat in t.active and t.rat.position.distance_to(corner) < 0.001 and t.actors[rat][4] == ("blocked_wait" if due else "wait")
		if details:
			waiting = waiting and (t.motion[rat].candidates == 8 if due else not t.motion.has(rat))
	check("live pursuit at floor level through 56 retries",true,waiting)
	if details:
		for record in ["00100","00121"]:
			check("corner contact "+record,true,ticks[701].rat.swept.any(func(v): return v[3] == "placement-00001/record-"+record))
	check("first due slide then fresh retry",["moved","blocked_wait","moved"],[ticks[1541].actors[rat][4],ticks[1547].actors[rat][4],ticks[1562].actors[rat][4]])
	check("clears pedestal and follows on return",true,ticks[1579].rat.position.x < 31.4 and ticks[1681].rat.position.x < 24 and ticks.back().rat.position.x > 25)
