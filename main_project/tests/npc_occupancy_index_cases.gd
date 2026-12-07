extends "res://tests/npc_direct_motion_cases.gd"
func run() -> void:
	var scene := Node3D.new(); root.add_child(scene)
	box(scene,Vector3(0,-0.5,0),Vector3(40,1,40))
	var geometry := Geometry.new(); scene.add_child(geometry)
	var core := Owners.new(); var owner := Placement.new(); scene.add_child(owner); owner._core = weakref(core); owner.assembly = geometry
	for index in 35:
		var id: String = "enemy" if index == 0 else "far-"+str(index)
		var body := CharacterBody3D.new(); var collider := CollisionShape3D.new(); var shape := CapsuleShape3D.new()
		shape.radius = 0.3; shape.height = 2.4 if index == 0 else 0.85
		collider.shape = shape; body.add_child(collider); scene.add_child(body)
		body.position = Vector3(0,1.21,0) if index == 0 else Vector3(40+index*3,0.44,0)
		var motor := preload("res://scripts/move/actor_motor.gd").new(); motor.configure(body,collider,null,{})
		owner._bodies[id] = {"node":body,"motor":motor,"body":{"radius":0.3,"height":shape.height},"session":"course","layout_ticket":{"id":1},"position":body.position,"sequence":0,"last":{}}
		owner._index_body(id)
	check("all current capsules have one spatial membership",35,owner._body_cells.size())
	check("a local query excludes distant residents",["enemy"],owner._nearby_bodies(AABB(Vector3(-0.5,0,-0.5),Vector3.ONE)))
	for from: Vector3 in [Vector3(-2,0.44,0),Vector3(-0.7,0.44,0),Vector3(-2,0.44,-2),Vector3(1.9,0.44,0),Vector3(-0.6,2.5,0)]:
		var to := from+Vector3.RIGHT*0.7
		var indexed := owner.ground_route_clear("course",{"id":1},from,to,0.85,0.3,0.002)
		var current: Dictionary = owner._body_cells; owner._body_cells = {}
		var complete := owner.ground_route_clear("course",{"id":1},from,to,0.85,0.3,0.002)
		owner._body_cells = current
		check("broad phase agrees with complete exact capsule test "+str(from),complete,indexed)
	var tuning: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/movement.json")).entries[0].value.surface
	await physics_frame; await physics_frame
	var state: Dictionary = owner._bodies.enemy
	var request := {"session":"course","actor":"enemy","layout_ticket":{"id":1},"sequence":1,"from":state.node.position,"motion":Vector3.RIGHT*4,"forward":Vector3.RIGHT,"mode":"ground"}
	check("ordinary MOVE commits across spatial cells",true,owner.advance_actor(core,request,tuning).ok)
	check("vacated cells clear in the same packet",true,owner.ground_route_clear("course",{"id":1},Vector3.ZERO,Vector3.RIGHT*0.1,0.85,0.3,0.002))
	check("new cells block in the same packet",false,owner.ground_route_clear("course",{"id":1},Vector3(4,0.44,0),Vector3(4.1,0.44,0),0.85,0.3,0.002))
	check("shortening uses the real MOVE clearance boundary",true,owner.clearance(core,"course","enemy",{"id":1},0.6,tuning).ok)
	check("upper cells clear immediately after shortening",true,owner.ground_route_clear("course",{"id":1},Vector3(4,2,0),Vector3(4.1,2,0),0.85,0.3,0.002))
	check("restoring full height succeeds",true,owner.clearance(core,"course","enemy",{"id":1},2.4,tuning).ok)
	check("restored upper cells block immediately",false,owner.ground_route_clear("course",{"id":1},Vector3(4,2,0),Vector3(4.1,2,0),0.85,0.3,0.002))
	state.node.collision_layer = 0
	owner._index_body("enemy")
	check("nonblocking retirement releases spatial bucket entries",[],owner._body_cells.enemy)
	check("retired blocking never leaves an invisible obstacle",true,owner.ground_route_clear("course",{"id":1},Vector3(4,0.44,0),Vector3(4.1,0.44,0),0.85,0.3,0.002))
	for id: String in owner._bodies.keys(): owner.remove("course",id)
	check("retirement releases both spatial directories",[{},{}],[owner._body_cells,owner._cell_bodies])
	scene.free()
	print(JSON.stringify({"suite":"npc-occupancy-index","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
