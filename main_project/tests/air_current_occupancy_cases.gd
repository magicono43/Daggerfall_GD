extends "res://tests/npc_direct_motion_cases.gd"
## A controlled absent native NPC shape isolates a deferred physics snapshot.
## The current MOVE registry still owns the actual blocking capsule.
func run() -> void:
	var scene := Node3D.new(); root.add_child(scene)
	var directory := Directory.new(); var core := SessionLifecycle.new(); core.enemies = directory
	var residents := preload("res://scripts/move/actor_placement.gd").new(); scene.add_child(residents); directory.placement = residents
	var enemy := CharacterBody3D.new(); var enemy_collider := CollisionShape3D.new(); var enemy_shape := CapsuleShape3D.new()
	enemy_shape.radius = 0.3; enemy_shape.height = 0.85; enemy_collider.shape = enemy_shape; enemy_collider.disabled = true; enemy.add_child(enemy_collider); scene.add_child(enemy); enemy.position = Vector3(0,0.435,0)
	var motor := preload("res://scripts/move/actor_motor.gd").new(); motor.configure(enemy,enemy_collider,null,{})
	residents._bodies.enemy = {"node":enemy,"motor":motor,"body":{"radius":0.3,"height":0.85},"session":"course","layout_ticket":{"id":1}}
	residents._index_body("enemy")
	var player := CharacterBody3D.new(); var collider := CollisionShape3D.new(); var shape := CapsuleShape3D.new(); shape.radius = 0.35; shape.height = 1.8; collider.shape = shape; player.add_child(collider); scene.add_child(player)
	var placement := preload("res://scripts/move/placement_authority.gd").new(); scene.add_child(placement); placement.core = core; placement._actor = player; placement._shape = collider; placement._actor_scope = "course"; placement._state = {"ticket":{"id":1}}
	var start := Vector3(-2,1.5,0); var displacement := Vector3(4,-1,0); player.position = start
	await physics_frame; await physics_frame
	var query := PhysicsShapeQueryParameters3D.new(); query.shape = shape; query.transform.origin = start; query.motion = displacement; query.exclude = [player.get_rid()]; query.margin = 0.001
	check("controlled native snapshot alone misses current NPC",PackedFloat32Array([1,1]),scene.get_world_3d().direct_space_state.cast_motion(query))
	var contact: Dictionary = residents.current_route_contact("course",{"id":1},start,start+displacement,shape.height,shape.radius,0.001)
	check("current registry finds a descending airborne collision",true,contact.blocked and not contact.recovery and contact.fraction > 0 and contact.fraction < 1)
	check("contact normal opposes incoming displacement",true,contact.normal.dot(displacement) < 0)
	check("walk-off prefix also rejects the stale-snapshot occupied corridor",false,placement._current_actor_route(shape,start,start+displacement,0.001))
	var outcome: Dictionary = placement._air_sweep(displacement,{"margin":0.001})
	check("real air sweep reports contact despite stale native snapshot",true,outcome.hit and not outcome.get("recovery",false))
	check("performed air prefix remains clear of the current NPC",true,residents.ground_route_clear("course",{"id":1},start,player.position,shape.height,shape.radius,0.001))
	check("air sweep stops before passing through current NPC",true,player.position.x < 0 and player.position != start)
	player.position = start
	outcome = placement._air_sweep(Vector3(-1,0,0),{"margin":0.001})
	check("moving away remains unblocked",false,outcome.hit)
	check("unblocked air travel remains exact",start+Vector3(-1,0,0),player.position)
	enemy.position.x = 5; residents._index_body("enemy"); player.position = start
	outcome = placement._air_sweep(displacement,{"margin":0.001})
	check("same-packet NPC relocation immediately vacates old corridor",false,outcome.hit)
	check("vacated corridor permits full original flight",start+displacement,player.position)
	check("walk-off prefix immediately accepts a vacated corridor",true,placement._current_actor_route(shape,start,start+displacement,0.001))
	enemy.position.x = 0; enemy.collision_layer = 0; residents._index_body("enemy")
	check("retired blocking capsule cannot leave an air obstacle",false,residents.current_route_contact("course",{"id":1},start,start+displacement,shape.height,shape.radius,0.001).blocked)
	enemy.collision_layer = 1; residents._index_body("enemy"); shape.height = 0.9
	start = Vector3(-2,1,0); displacement = Vector3(4,-0.5,0); player.position = start
	outcome = placement._air_sweep(displacement,{"margin":0.001})
	check("short crouched capsule also detects a descending NPC contact",true,outcome.hit and not outcome.get("recovery",false))
	check("crouched flight retains a clear current capsule prefix",true,residents.ground_route_clear("course",{"id":1},start,player.position,shape.height,shape.radius,0.001))
	check("crouched capsule cannot pass through the NPC",true,player.position.x < 0 and player.position != start)
	residents._bodies.clear(); motor.free(); scene.free(); core.dispose(); core.enemies = null
	print(JSON.stringify({"suite":"air-current-occupancy","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
