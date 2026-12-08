extends "res://tests/npc_native_placement_cases.gd"
## Controlled admission, actual placement geometry and staged capsule registry.
func run() -> void:
	var scene := Node3D.new(); root.add_child(scene)
	box(scene,Vector3(3,3,0),Vector3(0.02,5,5))
	var geometry := Geometry.new(); geometry.space = scene.get_world_3d().direct_space_state; scene.add_child(geometry)
	var owner := Placement.new(); owner.assembly = geometry; scene.add_child(owner)
	var request := {"session":"course","actor":"restore","layout_ticket":{"id":1}}
	var flying := {"radius":0.4,"height":1.6,"locomotion":"flying","water":"dry"}
	var ground := flying.duplicate(true); ground.locomotion = "ground"
	await physics_frame; await physics_frame
	check("air placement needs clear full-body space without floor",true,owner.validate(request,flying,Vector3(0,2,0)).ok)
	check("same unsupported pose remains invalid for ground", "unsupported_support",owner.validate(request,ground,Vector3(0,2,0)).get("kind"))
	check("full air capsule rejects a thin wall","blocked",owner.validate(request,flying,Vector3(2.8,2,0)).get("kind"))
	check("full air capsule rejects loaded bounds","outside_declared_environment",owner.validate(request,flying,Vector3(0,5.8,0)).get("kind"))
	var body := CharacterBody3D.new(); var collider := CollisionShape3D.new(); var shape := CapsuleShape3D.new()
	shape.radius = 0.4; shape.height = 1.6; collider.shape = shape; body.add_child(collider); scene.add_child(body)
	body.position = Vector3(10,2.81,0)
	var motor := preload("res://scripts/move/actor_motor.gd").new(); motor.configure(body,collider,geometry,{"id":1})
	owner._bodies.peer = {"node":body,"motor":motor,"position":body.position,"body":flying,"session":"course","layout_ticket":{"id":1}}
	await physics_frame; await physics_frame
	body.position = Vector3(0.5,2.81,0); owner._bodies.peer.position = body.position
	check("air placement checks same-packet staged occupants","occupied",owner.validate(request,flying,Vector3(0,2,0)).get("kind"))
	owner._native_permit = {"request":request,"margin":0.0,"surface":JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/movement.json")).entries[0].value.surface}
	check("native air continuation checks staged occupants too","occupied",owner.validate(request,flying,Vector3(0,2,0)).get("kind"))
	body.collision_layer = 0
	check("retired death capsule cannot block clear native flight",true,owner.validate(request,flying,Vector3(0,2,0)).ok)
	owner._bodies.clear(); motor.free(); scene.free()
	print(JSON.stringify({"suite":"npc-flight-placement","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
