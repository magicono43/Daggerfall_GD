extends SceneTree
## One complete collision route, current bounds/occupancy and exactly-once commit.
var checks := 0
var failures := []
class Owners extends RefCounted:
	var placement: Node3D
	var player_actor := ""
class Geometry extends Node:
	var bounds := AABB(Vector3(-20,-2,-20),Vector3(40,8,40))
	func actor_environment(ticket: Dictionary) -> Dictionary: return {"ok":ticket == {"id":1},"bounds":bounds}
class Placement extends "res://scripts/move/actor_placement.gd":
	var probes := 0
	func _motion_current(owner: RefCounted, scope: String, actor: String, ticket: Dictionary) -> bool:
		return owner == _core.get_ref() and scope == "course" and actor == "enemy" and ticket == {"id":1}
	func _probe_motion(owner: RefCounted, scope: String, actor: String, ticket: Dictionary, displacement: Vector3, tuning: Dictionary, mode: String, clearance_height := 0.0, ground_motor := "certified") -> Dictionary:
		probes += 1
		return super._probe_motion(owner,scope,actor,ticket,displacement,tuning,mode,clearance_height,ground_motor)
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func box(scene: Node3D, position: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new(); var collider := CollisionShape3D.new(); var shape := BoxShape3D.new()
	shape.size = size; collider.shape = shape; body.add_child(collider); scene.add_child(body); body.position = position
	return body
func reset(state: Dictionary) -> void:
	state.node.position = Vector3(0,0.44,0); state.node.basis = Basis.IDENTITY
	state.position = state.node.position; state.sequence = 0; state.last = {}
func _init() -> void: call_deferred("run")
func run() -> void:
	var scene := Node3D.new(); root.add_child(scene)
	box(scene,Vector3(0,-0.5,0),Vector3(40,1,40))
	box(scene,Vector3(3,1,0),Vector3(0.2,2,3))
	var body := CharacterBody3D.new(); var collider := CollisionShape3D.new(); var shape := CapsuleShape3D.new()
	shape.radius = 0.3; shape.height = 0.85; collider.shape = shape; body.add_child(collider); scene.add_child(body)
	var motor := preload("res://scripts/move/actor_motor.gd").new(); scene.add_child(motor); motor.configure(body,collider,null,{})
	var geometry := Geometry.new(); scene.add_child(geometry)
	var core := Owners.new(); var owner := Placement.new(); scene.add_child(owner); owner._core = weakref(core); owner.assembly = geometry
	var state := {"node":body,"motor":motor,"body":{"radius":0.3,"height":0.85},"session":"course","layout_ticket":{"id":1}}
	owner._bodies.enemy = state; reset(state)
	var tuning: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/movement.json")).entries[0].value.surface
	var request := {"session":"course","actor":"enemy","layout_ticket":{"id":1},"sequence":1,"from":body.position,"motion":Vector3(0.1,0,0),"forward":Vector3.RIGHT,"mode":"ground"}
	await physics_frame; await physics_frame
	var direct: Dictionary = owner.try_advance_actor(core,request,tuning,geometry.bounds)
	check("direct route commits",true,direct.ok and direct.committed)
	check("direct route requires one complete physical probe",1,owner.probes)
	check("performed route releases query observations",[false,{},{}],[motor._query_scope,motor._volumes,motor._supports])
	var actual: Dictionary = direct.result.duplicate(true); reset(state)
	var legacy: Dictionary = owner.advance_actor(core,request,tuning)
	check("direct result exactly matches ordinary checked commitment",legacy,actual)
	check("direct heading exactly matches ordinary heading",Vector3.RIGHT,-body.basis.z)
	var before: int = owner.probes
	direct = owner.try_advance_actor(core,request,tuning,geometry.bounds)
	check("exact retry returns performed result",legacy,direct.result)
	check("exact retry performs no physical probe",before,owner.probes)
	var changed := request.duplicate(true); changed.motion.x = 0.2
	check("changed retry rejects", "identity_conflict",owner.try_advance_actor(core,changed,tuning,geometry.bounds).kind)
	reset(state); request.motion = Vector3(5,0,0)
	direct = owner.try_advance_actor(core,request,tuning,geometry.bounds)
	check("wall rejects speculative direct attempt",true,direct.ok and not direct.committed and not direct.checked.ok)
	check("rejection preserves pose sequence and heading",[Vector3(0,0.44,0),0,Basis.IDENTITY],[body.position,state.sequence,body.basis])
	request.motion = Vector3(2,0,0)
	direct = owner.try_advance_actor(core,request,tuning,AABB(Vector3(-1,-1,-1),Vector3(2,4,2)))
	check("entire path obeys media bounds", "outside_media_scope",direct.checked.kind)
	check("bounds rejection performs no commitment",0,state.sequence)
	geometry.bounds = AABB(Vector3(-1,-1,-1),Vector3(2,4,2))
	direct = owner.try_advance_actor(core,request,tuning,AABB(Vector3(-20,-2,-20),Vector3(40,8,40)))
	check("current loaded geometry bounds remain authoritative","outside_loaded_geometry",direct.checked.kind)
	check("stale scope fails before geometry","stale",owner.try_advance_actor(null,request,tuning,geometry.bounds).kind)
	var bad := request.duplicate(true); bad.forward = Vector3.ZERO
	check("invalid heading rejects","invalid_motion",owner.try_advance_actor(core,bad,tuning,geometry.bounds).kind)
	check("every rejection releases query observations",[false,{},{}],[motor._query_scope,motor._volumes,motor._supports])
	geometry.bounds = AABB(Vector3(-20,-2,-20),Vector3(40,8,40))
	reset(state); request.motion = Vector3(0.1,0,0)
	direct = owner.try_advance_actor(core,request,tuning,geometry.bounds,"flat-sweep")
	check("lean route commits through the actual owner",true,direct.ok and direct.committed)
	check("lean owner preserves performed flat pose",true,direct.result.position.distance_to(actual.position) < 0.00001)
	check("lean route retains full across/down path",3,direct.result.path.size())
	check("lean query policy released after commitment","certified",motor._ground_motor)
	reset(state); request.motion = Vector3(5,0,0)
	direct = owner.try_advance_actor(core,request,tuning,geometry.bounds,"flat-sweep")
	check("lean native sweep cannot cross a thin wall",true,direct.ok and not direct.committed)
	var other := CharacterBody3D.new(); var other_collider := CollisionShape3D.new(); other_collider.shape = shape.duplicate()
	other.add_child(other_collider); scene.add_child(other); other.position = Vector3(10,0.44,0)
	var other_motor := preload("res://scripts/move/actor_motor.gd").new(); scene.add_child(other_motor); other_motor.configure(other,other_collider,null,{})
	owner._bodies.other = {"node":other,"motor":other_motor,"body":{"radius":0.3,"height":0.85},"session":"course","layout_ticket":{"id":1}}
	await physics_frame; await physics_frame
	other.position = Vector3(0.7,0.44,0) # Same-frame movement ahead of server registration.
	request.motion = Vector3(0.3,0,0)
	direct = owner.try_advance_actor(core,request,tuning,geometry.bounds,"flat-sweep")
	check("lean route respects current neighboring capsules","occupied",direct.checked.kind)
	check("actor obstruction is not a climbable step",0,state.sequence)
	check("blocked lean route releases query state",[false,"certified"],[motor._query_scope,motor._ground_motor])
	owner._bodies.clear(); scene.free()
	print(JSON.stringify({"suite":"npc-direct-motion","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
