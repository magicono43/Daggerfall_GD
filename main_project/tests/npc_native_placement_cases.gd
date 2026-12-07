extends SceneTree
var checks := 0
var failures := []
class Geometry extends Node:
	var space: PhysicsDirectSpaceState3D
	func actor_environment(_ticket: Dictionary) -> Dictionary: return {"ok":true,"water":"dry","bounds":AABB(Vector3(-20,-2,-20),Vector3(40,8,40))}
	func placement_space(_ticket: Dictionary) -> PhysicsDirectSpaceState3D: return space
	func _hit_record(_node: Object, _shape: int) -> String: return "controlled-solid"
class Placement extends "res://scripts/move/actor_placement.gd":
	func _current(r: Dictionary) -> bool: return r.session == "course" and r.actor == "restore"
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func box(scene: Node3D, point: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new(); var collider := CollisionShape3D.new(); var shape := BoxShape3D.new()
	shape.size = size; collider.shape = shape; body.add_child(collider); scene.add_child(body); body.position = point
func _init() -> void: call_deferred("run")
func run() -> void:
	var scene := Node3D.new(); root.add_child(scene)
	box(scene,Vector3(0,-0.5,0),Vector3(40,1,40))
	box(scene,Vector3(0.9,0.4,0),Vector3(1,0.8,1))
	var body := CharacterBody3D.new(); var collider := CollisionShape3D.new(); var shape := CapsuleShape3D.new()
	shape.radius = 0.3; shape.height = 0.85; collider.shape = shape; body.add_child(collider); scene.add_child(body); body.position = Vector3(0.5,1.235,0)
	var motor := preload("res://scripts/move/actor_motor.gd").new(); motor.configure(body,collider,null,{})
	var geometry := Geometry.new(); geometry.space = scene.get_world_3d().direct_space_state; scene.add_child(geometry)
	var owner := Placement.new(); owner.assembly = geometry; scene.add_child(owner)
	owner._bodies.neighbor = {"node":body,"motor":motor,"position":body.position,"body":{"radius":0.3,"height":0.85}}
	var request := {"session":"course","actor":"restore","layout_ticket":{"id":1}}
	var definition := {"radius":0.3,"height":0.85,"locomotion":"ground","water":"dry"}
	var tuning: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/movement.json")).entries[0].value.surface
	await physics_frame; await physics_frame
	owner._native_permit = {"request":request,"margin":0.0,"surface":tuning}
	check("continued native pose permits genuinely separated rounded caps",true,owner.validate(request,definition,Vector3.ZERO).ok)
	body.position = Vector3(0.5,0.435,0)
	check("continued native pose rejects current capsule overlap","occupied",owner.validate(request,definition,Vector3.ZERO).get("kind"))
	check("continued native pose still rejects static embedding","blocked",owner.validate(request,definition,Vector3(0.6,0,0)).get("kind"))
	body.position = Vector3(0.6015,0.435,2); owner._bodies.neighbor.position = body.position
	await physics_frame; await physics_frame
	check("continued native pose preserves a close legal neighboring capsule",true,owner.validate(request,definition,Vector3(0,0,2)).ok)
	owner._bodies.clear(); motor.free(); scene.free()
	print(JSON.stringify({"suite":"npc-native-placement","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
