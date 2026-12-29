extends "res://tests/ph_prop_pursuit.gd"
## Diagnostic only. Replay the two measured tick-22 endpoints under the
## same live controls. Never admit the old overlap as a playable spawn.
func tables() -> bool: return true

func arrival_marker() -> Array: return [Vector3(16.55,12.8,-6.8),Vector3.RIGHT]

func start_scenario(route := "", _outfit := "", advancement := "") -> bool:
	return super.start_scenario(route,"ph-armor-daedric",advancement)

func install_overrides(mods: RefCounted) -> void:
	super.install_overrides(mods)
	# Same weapon control as rear-hit. Reduce the roll to keep the rat alive.
	var p: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/physical.json")).entries.filter(func(e): return e.id == "dfu-item-122")[0].value
	p.material_accuracy.steel = 200
	write(mods.root.path_join("Overrides/strike.json"),JSON.stringify({"domain":"combat.physical","path":"profiles","operation":"patch",
		"entries":[{"id":"dfu-item-122","value":{"range":[1,1],"material_accuracy":p.material_accuracy}}]}))

func encounter() -> void:
	if not confirm_solids(): return
	# Keep the weapon lane clear. The stock archer otherwise walks
	# between the player and the rat during weapon preparation.
	var parked: Dictionary = core.enemies.placement._bodies[archer]
	place(archer,Vector3(27.5,0,-12.775))
	var safe: bool = parked.motor.segment(parked.node.global_position,Vector3.ZERO,surfaces[archer],true).ok
	check("supported archer away from hit control",true,safe)
	if not safe: return
	await equip_population_weapon("dfu-item-122")
	check("weapon ready",true,core.player_combat._drawn)
	if not core.player_combat._drawn: return
	var old := stage == "prop-impact"
	var point := Vector3(17.58824,13.235,-7.300971) if old else Vector3(17.60570,13.235,-7.297575)
	var b: Dictionary = core.enemies.placement._bodies[rat]
	place(rat,point-Vector3.UP*0.435)
	var start: Dictionary = b.motor.segment(b.node.global_position,Vector3.ZERO,surfaces[rat],true)
	check("observed start clearance","initial_overlap" if old else "clear","clear" if start.ok else start.kind)
	face_enemy(rat)
	var initial: int = core.actors.vital_projection(scope,rat).current.health
	observations.health = initial
	observations.samples = []
	observations.impact = {}
	contact_observer = func(e: Dictionary):
		if e.target == rat and e.actor == core.player_actor:
			observations.impact = {"at":observations.samples.size(),"damage":e.component.actual_loss,"death":e.component.death,
				"force":e.component.knockback,"kind":e.component.kind,"point":e.point}
	core.physical.component_settled.connect(contact_observer)
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_RIGHT
	mouse.pressed = true
	for i in 170:
		match i:
			0: host.get_viewport().push_input(mouse)
			3:
				var gesture := InputEventMouseMotion.new()
				gesture.relative = Vector2(0,160)
				host.get_viewport().push_input(gesture)
			6:
				mouse = mouse.duplicate()
				mouse.pressed = false
				host.get_viewport().push_input(mouse)
			55:
				shell.view.place_facing(scope,{"version":1,"yaw":90.0,"pitch":15.0})
				key(KEY_S,true)
			92: key(KEY_S,false)
		await tick(1,STEP)
		if core.enemies._defeated.has(rat) or not core.gates.simulation(): break
		var m: Dictionary = core.movement._result.actors.get(rat,{})
		var tr: Dictionary = core.sensing.history(scope,rat,core.player_actor).get("track",{})
		observations.samples.append([i,b.node.global_position,-b.node.global_basis.z,core.actors.vital_projection(scope,rat).current.health,
			tr.get("reason",""),m.get("kind",""),m.get("reason",""),core.combat._result.actors.get(rat,{}).get("kind",""),
			core.movement.knocked_back(rat),shell.placement._actor.global_position])
	key(KEY_S,false)
	core.physical.component_settled.disconnect(contact_observer)
	var hit: Dictionary = observations.impact
	check("confirmed nonlethal player hit",true,hit.get("damage",0)>0 and not hit.get("death",true))
	check("observation remains live",170,observations.samples.size())
	if observations.samples.size() != 170: return
	check("damage applied",initial-int(hit.get("damage",0)),observations.samples.back()[3])
	check("withdrawal",true,observations.samples.back()[9].x < 15)
	if hit.is_empty(): return
	var frames_after: Array = observations.samples.slice(hit.at)
	check("accepted force",true,hit.force.kind == "replaced" and frames_after[0][8])
	if not old:
		check("force moves clear body",true,frames_after.any(func(s): return s[8] and s[1].distance_to(point) > 0.05))
		check("clear rat turns and follows",true,frames_after.back()[2].distance_to(frames_after[0][2]) > 0.1 and frames_after.back()[1].x < point.x-0.5)
