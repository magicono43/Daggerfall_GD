extends "res://tests/npc_direct_motion_cases.gd"
## Controlled owner admission; real full-capsule motor/geometry/current registry.
func run() -> void:
	var scene := Node3D.new(); root.add_child(scene)
	var geometry := Geometry.new(); scene.add_child(geometry)
	geometry.bounds = AABB(Vector3(-20,-10,-20),Vector3(40,30,40))
	var core := Owners.new(); var owner := Placement.new(); scene.add_child(owner); owner.bind(core,geometry)
	for id: String in ["enemy","peer"]:
		var body := CharacterBody3D.new(); var collider := CollisionShape3D.new(); var shape := CapsuleShape3D.new()
		shape.radius = 0.4; shape.height = 1.6; collider.shape = shape; body.add_child(collider); scene.add_child(body)
		body.position = Vector3(0,3,0) if id == "enemy" else Vector3(10,3,0)
		var motor := preload("res://scripts/move/actor_motor.gd").new(); motor.configure(body,collider,null,{})
		owner._bodies[id] = {"node":body,"motor":motor,"body":{"radius":0.4,"height":1.6,"locomotion":"flying"},"session":"course","layout_ticket":{"id":1},"position":body.position,"sequence":0,"last":{}}
		owner._index_body(id)
	var s: Dictionary = owner._bodies.enemy
	var body: CharacterBody3D = s.node
	var tuning: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/movement.json")).entries[0].value.surface
	await physics_frame; await physics_frame
	var request := {"session":"course","actor":"enemy","layout_ticket":{"id":1},"sequence":1,"from":body.position,"motion":Vector3(1,2,0),"forward":Vector3.RIGHT,"mode":"air"}
	var result: Dictionary = owner.try_advance_actor(core,request,tuning,geometry.bounds)
	check("innate flight crosses unsupported space and gains real altitude",true,result.ok and result.committed and body.position.distance_to(Vector3(1,5,0)) < 0.0001)
	check("vertical commit updates occupancy cells synchronously",false,owner.ground_route_clear("course",{"id":1},Vector3(1,5,0),Vector3(1.1,5,0),1.6,0.4,0.001))
	check("vacated altitude clears synchronously",true,owner.ground_route_clear("course",{"id":1},Vector3(0,2,0),Vector3(0.1,2,0),1.6,0.4,0.001))
	check("door closure sees the committed vertical capsule immediately",true,owner.current_box_occupied("course",{"id":1},Transform3D(Basis.IDENTITY,Vector3(1,5,0)),Vector3(1.2,2.2,0.15)))
	check("door closure sees the vacated altitude immediately",false,owner.current_box_occupied("course",{"id":1},Transform3D(Basis.IDENTITY,Vector3(0,2,0)),Vector3(1.2,2.2,0.15)))
	check("repeat retains one current physical result",result.result,owner.try_advance_actor(core,request,tuning,geometry.bounds).result)
	box(scene,Vector3(3,5,0),Vector3(0.02,8,8))
	box(scene,Vector3(0,8,0),Vector3(5,0.02,5))
	box(scene,Vector3(0,0,0),Vector3(5,0.02,5))
	await physics_frame; await physics_frame
	var before := body.position
	for delta: Vector3 in [Vector3(4,0,0),Vector3(0,4,0),Vector3(0,-6,0)]:
		request.sequence = 2; request.from = body.position; request.motion = delta
		result = owner.try_advance_actor(core,request,tuning,geometry.bounds)
		check("complete capsule sweep rejects wall ceiling or floor "+str(delta),true,result.ok and not result.committed)
		check("rejection preserves exact pose and sequence "+str(delta),[before,1],[body.position,s.sequence])
	var peer: Dictionary = owner._bodies.peer
	peer.node.position = Vector3(1,6.8,0); peer.position = peer.node.position; owner._index_body("peer")
	request.motion = Vector3.UP
	result = owner.try_advance_actor(core,request,tuning,geometry.bounds)
	check("same-packet vertical current occupancy blocks flight",true,result.ok and not result.committed)
	check("crowd rejection preserves pose",before,body.position)
	peer.node.position = Vector3(10,3,0); peer.position = peer.node.position; owner._index_body("peer")
	await physics_frame; await physics_frame
	request.motion = Vector3.UP*0.5
	result = owner.try_advance_actor(core,request,tuning,geometry.bounds)
	check("current departure permits vertical route",true,result.ok and result.committed)
	var header := box(scene,Vector3(-3,5.3,0),Vector3(0.2,3,5))
	# Current position stays outside the wall; prospective first leg descends,
	# second leg crosses beneath it. Neither endpoint-only proof nor ground snap.
	body.position = Vector3(-1,5,0); s.position = body.position; owner._index_body("enemy")
	await physics_frame; await physics_frame
	before = body.position
	var route: Dictionary = owner.probe_air_route(core,"course","enemy",{"id":1},[Vector3(-1,2.5,0),Vector3(-5,2.5,0)],tuning)
	check("full-height two-leg route aligns below a header over a gap",true,route.ok)
	check("planning cannot teleport the live capsule",before,body.position)
	check("horizontal route at high altitude remains blocked",false,owner.probe_air_route(core,"course","enemy",{"id":1},[Vector3(-5,5,0)],tuning).ok)
	check("bounded route rejects excessive search",false,owner.probe_air_route(core,"course","enemy",{"id":1},[Vector3(15,5,0)],tuning).ok)
	check("stale route authority rejects",false,owner.probe_air_route(null,"course","enemy",{"id":1},[Vector3(-1,2.5,0)],tuning).ok)
	header.free()
	for index in 5:
		box(scene,Vector3(-9.5+index*0.5,float(index+1)*0.125,10),Vector3(0.5,float(index+1)*0.25,2))
	body.position = Vector3(-11,1.5,10); s.position = body.position; owner._index_body("enemy")
	await physics_frame; await physics_frame
	request.sequence = s.sequence+1; request.from = body.position; request.motion = Vector3(4,1.5,0)
	result = owner.try_advance_actor(core,request,tuning,geometry.bounds)
	check("innate flight gains elevation over real stair geometry without floor snapping",true,result.ok and result.committed and body.position.distance_to(Vector3(-7,3,10)) < 0.0001)
	for id: String in owner._bodies.keys(): owner.remove("course",id)
	scene.free()
	print(JSON.stringify({"suite":"npc-flight","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
