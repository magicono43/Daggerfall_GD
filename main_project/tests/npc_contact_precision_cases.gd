extends "res://tests/npc_native_placement_cases.gd"
## Real concave triangles: native safe travel can end tens of micrometres into
## a riser. Deep embedding remains invalid; continued support stays read-only.
func run() -> void:
	var scene := Node3D.new(); root.add_child(scene)
	var mesh := StaticBody3D.new(); var collision := CollisionShape3D.new(); var surface := ConcavePolygonShape3D.new()
	surface.backface_collision = true
	surface.set_faces(PackedVector3Array([
		Vector3(-4,0,-4),Vector3(4,0,-4),Vector3(4,0,4),Vector3(-4,0,-4),Vector3(4,0,4),Vector3(-4,0,4),
		Vector3(3,0,-2),Vector3(3,2,-2),Vector3(3,2,2),Vector3(3,0,-2),Vector3(3,2,2),Vector3(3,0,2)]))
	collision.shape = surface; mesh.add_child(collision); scene.add_child(mesh)
	var body := CharacterBody3D.new(); var collider := CollisionShape3D.new(); var shape := CapsuleShape3D.new()
	shape.radius = 0.3; shape.height = 0.85; collider.shape = shape; body.add_child(collider); scene.add_child(body)
	var point := Vector3(2.700035,0.435,0); body.position = point
	var motor := preload("res://scripts/move/actor_motor.gd").new(); motor.configure(body,collider,null,{})
	var tuning: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/movement.json")).entries[0].value.surface
	await physics_frame; await physics_frame
	var space := scene.get_world_3d().direct_space_state
	check("raw concave volume reproduces a tiny native contact",false,motor._volume(space,shape,point,{"margin":0.0}))
	check("bounded native contact precision accepts the shallow contact",true,motor.contact_volume_clear(space,shape,point,tuning))
	check("deep concave embedding still rejects",false,motor.contact_volume_clear(space,shape,Vector3(2.72,0.435,0),tuning))
	var moved: Dictionary = motor.ground_route(point,Vector3.LEFT*0.1,tuning)
	check("a touching capsule can move safely away",true,moved.ok and moved.position.x < point.x)
	check("precision query cannot change live pose",point,body.position)
	body.position = Vector3(-3,0.435,-3)
	await physics_frame; await physics_frame
	var geometry := Geometry.new(); geometry.space = space; scene.add_child(geometry)
	var owner := Placement.new(); owner.assembly = geometry; scene.add_child(owner)
	var request := {"session":"course","actor":"restore","layout_ticket":{"id":1}}
	owner._native_permit = {"request":request,"margin":0.0,"surface":tuning}
	var restored: Dictionary = owner.validate(request,{"radius":0.3,"height":0.85,"locomotion":"ground","water":"dry"},Vector3(point.x,0,0))
	if not restored.ok: print({"native_contact_failure":restored})
	check("native restore preserves the same legal concave contact",true,restored.ok)
	check("native support still rejects an airborne pose","unsupported_support",owner.validate(request,{"radius":0.3,"height":0.85,"locomotion":"ground","water":"dry"},Vector3(2.7,0.2,0)).get("kind"))
	check("native restore still rejects deep concave embedding","blocked",owner.validate(request,{"radius":0.3,"height":0.85,"locomotion":"ground","water":"dry"},Vector3(2.72,0,0)).get("kind"))
	check("native validation cannot move an existing body",Vector3(-3,0.435,-3),body.position)
	motor.free(); scene.free()
	print(JSON.stringify({"suite":"npc-contact-precision","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
