extends SceneTree
## Query reuse must preserve the real capsule/support kernel and end at the
## synchronous probe boundary, including rejected probes and changed geometry.
const Motor = preload("res://scripts/move/actor_motor.gd")
var checks := 0
var failures := []
class CountingMotor extends "res://scripts/move/actor_motor.gd":
	var queries := 0
	func _query(shape: Shape3D, position: Vector3, margin: float) -> PhysicsShapeQueryParameters3D:
		queries += 1
		return super._query(shape,position,margin)
class Owners extends RefCounted:
	var placement: Node3D
	var player_actor := ""
func _init() -> void: call_deferred("run")
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func box(scene: Node3D, position: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new(); var collider := CollisionShape3D.new(); var shape := BoxShape3D.new()
	shape.size = size; collider.shape = shape; body.add_child(collider); scene.add_child(body); body.position = position
	return body
func compare(motor: Node3D, start: Vector3, displacement: Vector3, tuning: Dictionary, label: String) -> Dictionary:
	var before: Dictionary = motor.segment(start,displacement,tuning,true)
	motor.begin_query_scope(tuning)
	var after: Dictionary = motor.segment(start,displacement,tuning,true)
	check(label+" matches uncached kernel",before,after)
	motor.end_query_scope()
	check(label+" releases all observations",[{},{}],[motor._volumes,motor._supports])
	return after
func run() -> void:
	var scene := Node3D.new(); root.add_child(scene)
	var floor := box(scene,Vector3(0,-0.5,0),Vector3(40,1,40))
	var wall := box(scene,Vector3(4,1,0),Vector3(0.2,2,3))
	var step := box(scene,Vector3(2,0.125,0),Vector3(1,0.25,3))
	var body := CharacterBody3D.new(); var collider := CollisionShape3D.new(); var shape := CapsuleShape3D.new()
	shape.height = 0.85; shape.radius = 0.3; collider.shape = shape; body.add_child(collider); scene.add_child(body)
	body.position = Vector3(0,0.44,0)
	var motor := CountingMotor.new(); scene.add_child(motor); motor.configure(body,collider,null,{})
	var tuning: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/movement.json")).entries[0].value.surface
	await physics_frame; await physics_frame
	var reference: Dictionary = motor.segment(body.position,Vector3(0.066,0,0),tuning,true)
	var uncached_queries: int = motor.queries
	motor.queries = 0; motor.begin_query_scope(tuning)
	var first: Dictionary = motor.segment(body.position,Vector3(0.066,0,0),tuning,true)
	var first_queries: int = motor.queries
	var second: Dictionary = motor.segment(body.position,Vector3(0.066,0,0),tuning,true)
	check("flat movement succeeds through actual kernel",true,reference.ok)
	check("query reuse preserves exact flat result",reference,first)
	check("same scope repeat preserves exact result",reference,second)
	check("initial scoped segment removes redundant native queries",true,first_queries < uncached_queries)
	check("repeated segment removes more redundant native queries",true,motor.queries-first_queries < first_queries)
	var space: PhysicsDirectSpaceState3D = scene.get_world_3d().direct_space_state
	var p := {"radius":shape.radius,"height":shape.height,"margin":tuning.motion_margin}
	var support: Dictionary = motor._ground_support(space,body.position,p,tuning,0.52)
	support.normal = Vector3.ZERO
	check("returned support is detached from reused observation",true,motor._ground_support(space,body.position,p,tuning,0.52).normal != Vector3.ZERO)
	check("clearance initially observes clear space",true,motor._volume(space,shape,Vector3(0,0.44,4),p))
	motor.end_query_scope()
	check("scope end releases all observations",[{},{}],[motor._volumes,motor._supports])
	compare(motor,Vector3(1.1,0.44,0),Vector3(0.5,0,0),tuning,"step/tread")
	var blocked := compare(motor,Vector3(3.4,0.44,0),Vector3(1,0,0),tuning,"wall")
	check("solid wall stays blocked",false,blocked.ok)
	var edge := compare(motor,Vector3(19,0.44,0),Vector3(2,0,0),tuning,"unsupported edge")
	check("unsupported edge stays blocked",false,edge.ok)
	wall.position = Vector3(0,1,4)
	await physics_frame; await physics_frame
	motor.begin_query_scope(tuning)
	check("new scope observes moved collider",false,motor._volume(space,shape,Vector3(0,0.44,4),p))
	motor.end_query_scope()
	var owner := preload("res://scripts/move/actor_placement.gd").new(); scene.add_child(owner)
	var core := Owners.new(); owner._core = weakref(core)
	owner._bodies.enemy = {"motor":motor,"node":body,"session":"course","layout_ticket":{},"body":{"radius":0.3}}
	var result: Dictionary = owner._probe_body_motion("course","enemy",Vector3(0.1,0,0),tuning,"ground",Vector3(0,0.44,4))
	check("actual owner rejects overlapping route",false,result.ok)
	check("rejected owner route releases observations",[false,{},{}],[motor._query_scope,motor._volumes,motor._supports])
	var other := CharacterBody3D.new(); var other_collider := CollisionShape3D.new(); other_collider.shape = shape.duplicate()
	other.add_child(other_collider); scene.add_child(other); other.position = Vector3(12,0.44,0)
	var other_motor := Motor.new(); scene.add_child(other_motor); other_motor.configure(other,other_collider,null,{})
	owner._bodies.other = {"motor":other_motor,"node":other,"session":"course","layout_ticket":{},"body":{"radius":0.3}}
	await physics_frame; await physics_frame
	other.position = Vector3(1,0.44,0) # Current registry advances ahead of physics.
	result = owner._probe_body_motion("course","enemy",Vector3(0.5,0,0),tuning,"ground",body.position)
	check("candidate bounds preserve same-frame actor obstruction",false,result.ok)
	check("same-frame registry classifies occupancy", "occupied",result.get("kind"))
	other.position = Vector3(12,0.44,0)
	result = owner._probe_body_motion("course","enemy",Vector3(0.5,0,0),tuning,"ground",body.position)
	check("next probe observes actor departure without a frame cache",true,result.ok)
	check("candidate pruning does not remove current resident body",true,owner._bodies.has("other"))
	check("all probe observations release after occupancy/retry",[false,{},{}],[motor._query_scope,motor._volumes,motor._supports])
	owner._bodies.clear(); scene.free()
	print(JSON.stringify({"suite":"npc-motion-query-scope","ok":failures.is_empty(),"checks":checks,"failures":failures,"queries":{"uncached":uncached_queries,"scoped_first":first_queries}}))
	quit(0 if failures.is_empty() else 1)
