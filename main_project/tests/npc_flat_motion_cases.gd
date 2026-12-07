extends SceneTree
## Real Jolt geometry: the lean path must keep full sweeps, current support,
## detailed recovery and the certified opt-out. No stored floor observations.
var checks := 0
var failures := []
class Motor extends "res://scripts/move/actor_motor.gd":
	var detailed := 0
	var flat := 0
	func _ground_support(space: PhysicsDirectSpaceState3D, position: Vector3, p: Dictionary, tuning: Dictionary, depth: float, support_hint_ny := 1.0, capsule: CapsuleShape3D = null, ticket: Dictionary = {}, excluded: Array[RID] = []) -> Dictionary:
		detailed += 1
		return super._ground_support(space,position,p,tuning,depth,support_hint_ny,capsule,ticket,excluded)
	func _flat_segment(space: PhysicsDirectSpaceState3D, start: Vector3, motion: Vector3, p: Dictionary, tuning: Dictionary) -> Dictionary:
		var result := super._flat_segment(space,start,motion,p,tuning)
		flat += int(not result.is_empty())
		return result
func _init() -> void: call_deferred("run")
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func box(scene: Node3D, position: Vector3, size: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new(); var c := CollisionShape3D.new(); var s := BoxShape3D.new()
	s.size = size; c.shape = s; b.add_child(c); scene.add_child(b); b.position = position
	return b
func sample(motor: Motor, start: Vector3, motion: Vector3, tuning: Dictionary, label: String) -> Dictionary:
	motor.begin_query_scope(tuning,"certified")
	var before := motor.segment(start,motion,tuning,true)
	motor.end_query_scope()
	motor.detailed = 0; motor.flat = 0
	motor.begin_query_scope(tuning,"flat-sweep")
	var after := motor.segment(start,motion,tuning,true)
	motor.end_query_scope()
	check(label+" traversability matches",before.ok,after.ok)
	if before.ok and after.ok: check(label+" performed pose matches",true,before.position.distance_to(after.position) < 0.00001)
	check(label+" releases observations",[false,{}, {},"certified"],[motor._query_scope,motor._supports,motor._volumes,motor._ground_motor])
	return after
func run() -> void:
	var scene := Node3D.new(); root.add_child(scene)
	var floor := box(scene,Vector3(0,-0.5,0),Vector3(20,1,20))
	box(scene,Vector3(4,1,0),Vector3(0.1,2,3))
	box(scene,Vector3(2,0.125,0),Vector3(1,0.25,3))
	box(scene,Vector3(0,0.95,4),Vector3(2,0.1,2))
	var ramp := box(scene,Vector3(-4,0.0,0),Vector3(3,0.2,3)); ramp.rotation.z = deg_to_rad(15)
	var body := CharacterBody3D.new(); var c := CollisionShape3D.new(); var s := CapsuleShape3D.new()
	s.radius = 0.3; s.height = 0.85; c.shape = s; body.add_child(c); scene.add_child(body); body.position = Vector3(0,0.44,0)
	var motor := Motor.new(); scene.add_child(motor); motor.configure(body,c,null,{})
	var tuning: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/movement.json")).entries[0].value.surface
	await physics_frame; await physics_frame
	sample(motor,body.position,Vector3(0.04,0,0),tuning,"ordinary flat step")
	check("flat step avoids detailed support",0,motor.detailed)
	check("flat path actually selected",1,motor.flat)
	sample(motor,body.position,Vector3(0.02,0,-0.02),tuning,"diagonal flat step")
	sample(motor,body.position,Vector3.ZERO,tuning,"stationary facing")
	sample(motor,Vector3(1.1,0.44,0),Vector3(0.5,0,0),tuning,"stair riser")
	check("stair recovery uses detailed motor",true,motor.detailed > 0)
	var blocked := sample(motor,Vector3(3.4,0.44,0),Vector3(1,0,0),tuning,"thin wall")
	check("full capsule sweep blocks thin wall",false,blocked.ok)
	blocked = sample(motor,Vector3(9.8,0.44,0),Vector3(0.4,0,0),tuning,"unsupported edge")
	check("edge cannot acquire distant ground",false,blocked.ok)
	blocked = sample(motor,Vector3(0,0.9,4),Vector3(0.03,0,0),tuning,"ceiling overlap")
	check("ceiling prevents movement",false,blocked.ok)
	sample(motor,Vector3(-4,0.7,0),Vector3(0.03,0,0),tuning,"inclined support")
	check("incline uses detailed motor",true,motor.detailed > 0)
	floor.position.y -= 3
	await physics_frame; await physics_frame
	blocked = sample(motor,body.position,Vector3(0.03,0,0),tuning,"removed floor")
	check("new probe observes removed floor",false,blocked.ok)
	var data := preload("res://scripts/data/npc_movement.gd").new()
	var profile: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/movement.json")).entries[0].value
	check("legacy raw definition remains valid","",data.validate_record("stock",profile))
	check("legacy effective policy is lean","flat-sweep",data.ground_motor_policy(profile))
	profile.ground_motor = "certified"
	check("explicit certified opt-out validates","",data.validate_record("stock",profile))
	check("explicit certified policy consumed","certified",data.ground_motor_policy(profile))
	profile.ground_motor = "skip-collision"
	check("unknown motor rejects",true,not data.validate_record("stock",profile).is_empty())
	profile.ground_motor = {"mode":"flat-sweep"}
	check("malformed motor rejects",true,not data.validate_record("stock",profile).is_empty())
	scene.free()
	print(JSON.stringify({"suite":"npc-flat-motion","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
