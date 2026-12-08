extends "res://tests/ph_population_flight_cases.gd"
## Source-geometry diagnosis. No actor is relocated, defeated or made optional.
class CorpseAuthority extends RefCounted:
	var scope := ""
	func current(session: String, _actor: String) -> bool: return session == scope
class GeometryAdmission extends RefCounted:
	var corpses: RefCounted

func population_gameplay() -> void:
	await preload("res://tests/enemy_slice_feedback_cases.gd").new().run(self)
	var scope: String = core.snapshot().session
	var inspector := preload("res://tests/ph_movement_cases.gd").new()
	inspector.shell = shell; inspector.core = core
	inspector.source_stairs()
	observations.source_stairs = FlightVectors.encode(inspector.observations.source_stairs)
	var authority := GeometryAdmission.new(); authority.corpses = CorpseAuthority.new(); authority.corpses.scope = scope
	var geometry := preload("res://scripts/move/actor_placement.gd").new()
	shell.dungeon_assembly._live.add_child(geometry)
	geometry.assembly = shell.dungeon_assembly; geometry._core = weakref(authority)
	var rows := []
	var positions := {}
	for source: Dictionary in core.world.population.state.sources.values():
		if source.status != "assigned": continue
		var b: Dictionary = core.enemies.placement._bodies[source.actor]
		positions[source.identity.record] = {"actor":source.actor,"type":source.archetype,"position":b.node.position}
		if source.archetype != "dungeon-skeleton": continue
		var policy: Dictionary = core.items.definitions.query("combat.corpses","profiles","dungeon-skeleton").record.value
		var pose := {"ok":true,"sole":[b.node.position.x,b.node.position.y-float(b.body.height)*0.5-0.01,b.node.position.z],"shape":{"height":float(b.motor._shape.shape.height),"radius":float(b.motor._shape.shape.radius)}}
		var state := {"session":scope,"actor":source.actor,"policy":policy,"source":{"layout_ticket":core.world._ticket,"content":core.items.definitions.content_ticket(),"body":b.body,"pose":pose}}
		# Match confirmed death's retired own collider without touching the actor.
		geometry._bodies[source.actor] = {"node":b.node}
		var result: Dictionary = geometry.place_corpse(authority.corpses,state)
		geometry._bodies.clear()
		var box := BoxShape3D.new(); box.size = Vector3(policy.radius*2,policy.height,policy.radius*2)
		var query := PhysicsShapeQueryParameters3D.new(); query.shape = box; query.transform.origin = b.node.position; query.exclude = [b.node.get_rid()]; query.motion = Vector3.DOWN*16
		var space: PhysicsDirectSpaceState3D = shell.dungeon_assembly.placement_space(core.world._ticket)
		var cast := space.cast_motion(query)
		query.transform.origin += query.motion*cast[1]; query.motion = Vector3.ZERO
		var contact: Dictionary = space.get_rest_info(query)
		var alternate := {"cast":cast,"normal":contact.get("normal"),"point":contact.get("point"),"record":shell.dungeon_assembly._hit_record(instance_from_id(contact.collider_id),int(contact.get("shape",0))) if not contact.is_empty() else ""}
		rows.append({"record":source.identity.record,"actor":source.actor,"body_position":b.node.position,"policy":policy,"result":result,"centre_sweep":alternate})
		check("actual source skeleton pose has supported remains "+source.identity.record,true,result.ok)
	observations.corpse_source_probes = FlightVectors.encode(rows)
	observations.source_positions = FlightVectors.encode(positions)
	write(sandbox.path_join("stair-source-diagnosis.json"),JSON.stringify({"stairs":observations.source_stairs,"poses":observations.source_positions,"corpses":observations.corpse_source_probes},"  "))
	geometry.free()
	await stair_motion()

func stair_motion() -> void:
	var scope: String = core.snapshot().session
	var sources: Array = core.world.population.state.sources.values()
	flight_actor = sources.filter(func(s: Dictionary): return s.identity.record == "record-00006")[0].actor
	var start: Vector3 = core.enemies.placement.projection(scope,flight_actor).position
	remember(flight_actor,Vector3(3.2,13.72,-10))
	await tick(260)
	var end: Vector3 = core.enemies.placement.projection(scope,flight_actor).position
	observations.corridor_bat = {"start":start,"end":end,"samples":flight_samples.duplicate(true),"state":core.movement._states.get(flight_actor,{}).duplicate(true)}
	check("original corridor bat ascends original stair 57",true,end.z > -12.5 and end.y > 13)
	check("corridor bat keeps its full valid capsule",true,flight_valid)
	flight_actor = ""
	var actor: String = sources.filter(func(s: Dictionary): return s.identity.record == "record-00112")[0].actor
	var authority := GeometryAdmission.new(); authority.corpses = CorpseAuthority.new(); authority.corpses.scope = scope
	var geometry := preload("res://scripts/move/actor_placement.gd").new()
	shell.dungeon_assembly._live.add_child(geometry); geometry.assembly = shell.dungeon_assembly; geometry._core = weakref(authority)
	var probes := []
	var legacy_failures := 0
	for target: Vector3 in [Vector3(36.5,26.56,-25.5),Vector3(28,13.72,-28),Vector3(38,26.56,-27.7)]:
		remember(actor,target)
		for step in 200:
			await tick()
			var b: Dictionary = core.enemies.placement._bodies[actor]
			var policy: Dictionary = core.items.definitions.query("combat.corpses","profiles","dungeon-skeleton").record.value
			var pose := {"ok":true,"sole":[b.node.position.x,b.node.position.y-float(b.motor._shape.shape.height)*0.5-0.01,b.node.position.z],"shape":{"height":float(b.motor._shape.shape.height),"radius":float(b.motor._shape.shape.radius)}}
			var state := {"session":scope,"actor":actor,"policy":policy,"source":{"layout_ticket":core.world._ticket,"content":core.items.definitions.content_ticket(),"body":b.body,"pose":pose}}
			geometry._bodies[actor] = {"node":b.node}
			var result: Dictionary = geometry.place_corpse(authority.corpses,state)
			var alternate := state.duplicate(true); alternate.policy.origin = "sole"; alternate.policy.drop = 0.5
			var legacy: Dictionary = geometry.place_corpse(authority.corpses,alternate)
			geometry._bodies.clear()
			if not legacy.ok: legacy_failures += 1
			check("captured legal stair pose admits full remains "+str(probes.size())+":"+str(step),true,result.ok)
			if step%10 == 0 or not result.ok or (not legacy.ok and legacy_failures == 1): probes.append({"position":b.node.position,"result":result,"legacy":legacy})
			if b.node.position.distance_to(target) < 1.8: break
	geometry.free()
	check("source giant stair route exposes legacy sole-origin failure",true,legacy_failures > 0)
	observations.moving_skeleton = probes
	write(sandbox.path_join("stair-motion-diagnosis.json"),JSON.stringify(FlightVectors.encode({"bat":observations.corridor_bat,"skeleton":probes}),"  "))
