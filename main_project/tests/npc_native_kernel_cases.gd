extends SceneTree
## Independent comparison against Godot's actual movement call, rather than
## comparing a planned position with our own atomic application of that plan.
var checks := 0
var failures := []
func _init() -> void: call_deferred("run")
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func box(scene: Node3D, point: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new(); var collider := CollisionShape3D.new(); var shape := BoxShape3D.new()
	shape.size = size; collider.shape = shape; body.add_child(collider); scene.add_child(body); body.position = point
func run() -> void:
	var scene := Node3D.new(); root.add_child(scene)
	box(scene,Vector3(0,-0.5,0),Vector3(20,1,20))
	box(scene,Vector3(3,1,-2),Vector3(0.1,2,3))
	box(scene,Vector3(1.5,0.125,3),Vector3(0.8,0.25,2))
	var body := CharacterBody3D.new(); var collider := CollisionShape3D.new(); var shape := CapsuleShape3D.new()
	shape.radius = 0.3; shape.height = 0.85; collider.shape = shape; body.add_child(collider); scene.add_child(body)
	var motor := preload("res://scripts/move/npc_kinematic_motor.gd").new(); motor.configure(body,collider,null,{})
	var tuning: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/movement.json")).entries[0].value.surface
	await physics_frame; await physics_frame
	var cases := [
		["flat",Vector3(0,0.435,0),Vector3(0.1,0,0)],
		["floor contact",Vector3(0,0.435,0),Vector3(0,-0.52,0)],
		["wall contact",Vector3(2.4,0.435,-2),Vector3(0.5,0,0.1)],
		["rounded tread recovery",Vector3(0.85,0.65,3),Vector3(0.06,0.01,0)],
		["deep overlap recovery",Vector3(1.12,0.6,3),Vector3(0.06,0,0)]]
	for sample: Array in cases:
		body.position = sample[1]
		var expected: Dictionary = motor._sweep(scene.get_world_3d().direct_space_state,body.global_position,sample[2],tuning)
		check(sample[0]+" planning leaves the body unchanged",sample[1],body.position)
		var collision := body.move_and_collide(sample[2],false,float(tuning.motion_margin)*2,false,4)
		check(sample[0]+" collision agrees with native commitment",expected.blocked,collision != null)
		check(sample[0]+" travel agrees with native commitment",true,(body.position-Vector3(sample[1])).distance_to(expected.travel) < 0.00001)
	motor.free(); scene.free()
	print(JSON.stringify({"suite":"npc-native-kernel","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
