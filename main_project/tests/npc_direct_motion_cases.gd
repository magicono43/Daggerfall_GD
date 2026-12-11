extends SceneTree
## One complete collision route, current bounds/occupancy and exactly-once commit.
var checks := 0
var failures := []
class Owners extends RefCounted:
	var placement: Node3D
	var player_actor := ""
	var enemies: RefCounted
	var movement: RefCounted
	var scope := "course"
	func snapshot() -> Dictionary: return {"session":scope}
class Directory extends RefCounted:
	var placement: Node3D
class Geometry extends Node:
	var bounds := AABB(Vector3(-20,-2,-20),Vector3(40,8,40))
	func actor_environment(ticket: Dictionary) -> Dictionary: return {"ok":ticket == {"id":1},"bounds":bounds}
class Placement extends "res://scripts/move/actor_placement.gd":
	var probes := 0
	func _motion_context(owner: RefCounted, scope: String, actor: String, ticket: Dictionary) -> Dictionary:
		return {"ok":owner == _core.get_ref() and scope == "course" and actor == "enemy" and ticket == {"id":1}}
	func _probe_current_motion(scope: String, actor: String, displacement: Vector3, tuning: Dictionary, mode: String, clearance_height := 0.0, prepared: Dictionary = {}) -> Dictionary:
		probes += 1
		return super._probe_current_motion(scope,actor,displacement,tuning,mode,clearance_height,prepared)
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
	core.movement = core
	check("foreign consumer cannot release current physical delivery",false,owner.release_motion(RefCounted.new(),"course","enemy",1))
	core.scope = "replacement"
	check("old scope cannot acknowledge replacement physical work",false,owner.release_motion(core,"course","enemy",1))
	core.scope = "course"
	check("outstanding delivery remains until its own acknowledgement",true,not state.last.is_empty())
	check("consuming cursor releases physical result",true,owner.release_motion(core,"course","enemy",1) and state.last.is_empty())
	var committed: Vector3 = body.position
	check("completed duplicate needs no receipt and cannot execute again","identity_conflict",owner.try_advance_actor(core,request,tuning,geometry.bounds).kind)
	check("completed duplicate changes neither probe count nor pose",true,before == owner.probes and committed == body.position)
	core.movement = null
	reset(state); request.motion = Vector3(5,0,0)
	direct = owner.try_advance_actor(core,request,tuning,geometry.bounds)
	check("wall permits only safe partial travel",true,direct.ok and direct.committed and body.position.x < 2.7)
	var repeated := request.duplicate(true); repeated.sequence = 2; repeated.from = body.position; repeated.motion = Vector3(0.1,0,0)
	var wall_again := owner.try_advance_actor(core,repeated,tuning,geometry.bounds)
	check("vertical floor settling cannot masquerade as forward door travel",true,wall_again.ok and not wall_again.committed)
	reset(state)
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
	geometry.bounds = AABB(Vector3(-20,-2,-20),Vector3(40,8,40))
	reset(state); request.motion = Vector3(0.1,0,0)
	direct = owner.try_advance_actor(core,request,tuning,geometry.bounds)
	check("lean route commits through the actual owner",true,direct.ok and direct.committed)
	check("lean owner preserves performed flat pose",true,direct.result.position.distance_to(actual.position) < 0.00001)
	check("native route retains across/contact/separation path",4,direct.result.path.size())
	reset(state); request.motion = Vector3(5,0,0)
	direct = owner.try_advance_actor(core,request,tuning,geometry.bounds)
	check("native sweep cannot cross a thin wall",true,direct.ok and direct.committed and body.position.x < 2.7)
	reset(state)
	var other := CharacterBody3D.new(); var other_collider := CollisionShape3D.new(); other_collider.shape = shape.duplicate()
	other.add_child(other_collider); scene.add_child(other); other.position = Vector3(10,0.44,0)
	var other_motor := preload("res://scripts/move/actor_motor.gd").new(); scene.add_child(other_motor); other_motor.configure(other,other_collider,null,{})
	owner._bodies.other = {"node":other,"motor":other_motor,"body":{"radius":0.3,"height":0.85},"session":"course","layout_ticket":{"id":1}}
	await physics_frame; await physics_frame
	other.position = Vector3(0.7,0.44,0) # Same-frame movement ahead of server registration.
	var narrow := AABB(Vector3(0.65,0,-0.1),Vector3(0.1,1,0.2))
	var occupants: Array = owner.source_occupants("course",{"id":1},narrow)
	check("source projection filters bounds and sees current same-frame capsule",true,occupants.size() == 1 and occupants[0].actor == "other" and occupants[0].position == other.position)
	check("source projection rejects a different layout ticket",[],owner.source_occupants("course",{"id":2},narrow))
	request.motion = Vector3(0.3,0,0)
	direct = owner.try_advance_actor(core,request,tuning,geometry.bounds)
	check("lean route respects current neighboring capsules","occupied",direct.checked.kind)
	check("actor obstruction is not a climbable step",0,state.sequence)
	other.position = Vector3(10,0.44,0)
	direct = owner.try_advance_actor(core,request,tuning,geometry.bounds)
	check("next route sees current neighboring actor departure",true,direct.ok and direct.committed)
	await physics_frame; await physics_frame # The deliberately stale neighbor has now departed in physics too.
	var old_position := body.position
	request.sequence = 2; request.from = body.position; request.motion = Vector3(1.5,0,0)
	direct = owner.try_advance_actor(core,request,tuning,geometry.bounds)
	check("publication course actually moves beyond old capsule",true,direct.ok and direct.committed and body.position.distance_to(old_position) > 1)
	var vacated := PhysicsShapeQueryParameters3D.new(); var sphere := SphereShape3D.new(); sphere.radius = 0.1
	vacated.shape = sphere; vacated.transform.origin = old_position; vacated.margin = 0
	var hits := scene.get_world_3d().direct_space_state.intersect_shape(vacated,1)
	check("a lagging query identifies the owned capsule",true,hits.is_empty() or hits[0].collider == body)
	var directory := Directory.new(); directory.placement = owner; core.enemies = directory
	owner._combat_bodies[body.get_instance_id()] = "enemy"; owner._combat_bodies[other.get_instance_id()] = "other"
	var player_motor := preload("res://scripts/move/placement_authority.gd").new()
	player_motor.core = core; player_motor._actor_scope = "course"; player_motor._state = {"ticket":{"id":1}}
	check("player volume accepts the current vacated NPC pose",true,player_motor._volume(scene.get_world_3d().direct_space_state,shape,old_position,{"margin":0.001}))
	check("player posture rejects the current NPC pose despite stale snapshot",false,player_motor._current_actor_volume(shape,body.position,0.001))
	check("current capsule filtering cannot ignore static walls",false,player_motor._volume(scene.get_world_3d().direct_space_state,shape,Vector3(3,0.44,0),{"margin":0.001}))
	player_motor.free(); core.enemies = null; directory.placement = null
	owner._bodies.clear(); scene.free()
	print(JSON.stringify({"suite":"npc-direct-motion","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
