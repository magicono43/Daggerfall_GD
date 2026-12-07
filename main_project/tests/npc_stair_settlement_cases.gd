extends "res://tests/npc_native_placement_cases.gd"
## A native downward sweep may need millimetres of lateral tread recovery.
## Removing that vector must not manufacture a pose rejected next update.
class Connectors extends "res://scripts/loc/dungeon_assembly.gd":
	var reads := 0
	func _view(ticket: Dictionary) -> Dictionary:
		reads += 1
		return {"bindings":{"floor":{}}} if ticket == {"id":1} else {}
func run() -> void:
	var scene := Node3D.new(); root.add_child(scene)
	var solid := StaticBody3D.new(); var collision := CollisionShape3D.new(); var triangles := ConcavePolygonShape3D.new()
	triangles.backface_collision = true
	triangles.set_faces(PackedVector3Array([
		Vector3(-4,0,-4),Vector3(4,0,-4),Vector3(4,0,4),Vector3(-4,0,-4),Vector3(4,0,4),Vector3(-4,0,4),
		Vector3(0,0,-4),Vector3(0,0.4,-4),Vector3(0,0.4,4),Vector3(0,0,-4),Vector3(0,0.4,4),Vector3(0,0,4),
		Vector3(0,0.4,-4),Vector3(4,0.4,-4),Vector3(4,0.4,4),Vector3(0,0.4,-4),Vector3(4,0.4,4),Vector3(0,0.4,4)]))
	collision.shape = triangles; solid.add_child(collision); scene.add_child(solid)
	var body := CharacterBody3D.new(); var collider := CollisionShape3D.new(); var shape := CapsuleShape3D.new()
	shape.radius = 0.3; shape.height = 0.85; collider.shape = shape; body.add_child(collider); scene.add_child(body)
	var motor := preload("res://scripts/move/npc_kinematic_motor.gd").new(); motor.configure(body,collider,null,{})
	var tuning: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/movement.json")).entries[0].value.surface
	body.position = Vector3(3,0.835,3)
	await physics_frame; await physics_frame
	var space := scene.get_world_3d().direct_space_state
	for from: Vector3 in [Vector3(-0.291,0.6,0),Vector3(-0.294,0.58,0),Vector3(-0.298,0.55,0)]:
		check("regression starts with a legal full capsule",true,motor.contact_volume_clear(space,shape,from,tuning))
		var hit: Dictionary = motor._sweep(space,from,Vector3.DOWN*0.52,tuning)
		var formerly_cancelled := Vector3(0,hit.travel.y,0)
		check("cancelled recovery reproduces rejected tread endpoint",false,motor.contact_volume_clear(space,shape,from+formerly_cancelled,tuning))
		check("retained native recovery leaves a legal full capsule",true,motor.contact_volume_clear(space,shape,from+Vector3(hit.travel),tuning))
		check("retained correction stays within native margin and precision",true,Vector2(hit.travel.x,hit.travel.z).length() < float(tuning.motion_margin)*2+0.001)
		check("planning cannot move the actual body",Vector3(3,0.835,3),body.position)
	check("deep static embedding remains rejected",false,motor.contact_volume_clear(space,shape,Vector3(0.1,0.6,0),tuning))
	for sample: Array in [[Vector3(-2,0.435,0),Vector3(0.1,0,0)],[Vector3(-0.4,0.435,0),Vector3(0.3,0,0)],[Vector3(0.1,0.6,0),Vector3(0.1,0,0)],[Vector3(2,0.835,0),Vector3.ZERO]]:
		var unpooled: Dictionary = motor.ground_route(sample[0],sample[1],tuning)
		check("request-local scratch preserves full route or rejection",unpooled,motor.segment(sample[0],sample[1],tuning,true))
		check("plan releases native request and collision result",true,motor._motion_parameters == null and motor._motion_result == null)
	var owner := Connectors.new(); scene.add_child(owner); owner._live = scene
	collision.set_meta("scoped_record","floor")
	var hit := {"collider":solid,"rid":solid.get_rid(),"shape":0,"face_index":-1,"position":Vector3(-2,0,0),"normal":Vector3.UP}
	check("ordinary floor cannot grant a connector",false,owner.ground_surface({"id":1},hit))
	check("unmarked floor skips expensive layout read",0,owner.reads)
	collision.set_meta("ground_connector",{"shape":triangles,"pose":collision.global_transform,"planes":PackedInt32Array([0,0]),"floor":0,"points":PackedVector3Array([Vector3(-4,0,-4),Vector3(4,0,4),Vector3(-4,0,4)])})
	check("marked physical floor retains qualified grant",true,owner.ground_surface({"id":1},hit))
	check("positive connector validates layout",1,owner.reads)
	check("stale connector layout still rejects",false,owner.ground_surface({},hit))
	collision.position.x = 0.1
	check("moved connector shape still rejects",false,owner.ground_surface({"id":1},hit))
	check("invalid physical shape index still rejects",false,owner.ground_surface({"id":1},hit.merged({"shape":99},true)))
	motor.free(); scene.free()
	print(JSON.stringify({"suite":"npc-stair-settlement","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
