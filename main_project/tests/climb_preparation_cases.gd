extends "res://tests/npc_direct_motion_cases.gd"
## Real LOC binding/immutable mesh; no cached grip or skipped positive admission.
class Locations extends "res://scripts/loc/dungeon_assembly.gd":
	var optimized := true
	var valid := true
	var fingerprints := 0
	var bindings := {}
	func prepared_actor_queries() -> bool: return optimized
	func _view(ticket: Dictionary) -> Dictionary: return {"bindings":bindings} if valid and ticket == {"id":1} else {}
	func _climb_surface_identity(prepared: Dictionary) -> Dictionary:
		fingerprints += 1
		return super._climb_surface_identity(prepared)
class Legacy extends "res://scripts/loc/dungeon_assembly.gd":
	var reads := 0
	func climb_surface(_ticket: Dictionary, _hit: Dictionary) -> Dictionary: reads += 1; return {"ok":false}
class AlternateMesh extends RefCounted:
	var source: WeakRef
	var identity_prepared := false
	func nearest(center: Vector3, _radius: float, _pose: Transform3D, _wall_y: float) -> Dictionary:
		identity_prepared = source.get_ref().fingerprints == 1
		return {"point":center-Vector3.RIGHT*0.2,"normal":Vector3.RIGHT}
func run() -> void:
	var scene := Node3D.new(); root.add_child(scene)
	var loc := Locations.new(); scene.add_child(loc); loc._live = scene
	var wall := box(scene,Vector3(-0.05,1,0),Vector3(0.1,2,4))
	var collision: CollisionShape3D = wall.get_child(0)
	collision.set_meta("scoped_record","wall"); collision.shape.set_meta("climb_pristine",true)
	var points := PackedVector3Array([Vector3(0,0,-2),Vector3(0,2,-2),Vector3(0,2,2),Vector3(0,0,-2),Vector3(0,2,2),Vector3(0,0,2)])
	# Geometry lives in the collision's local frame, including its body offset.
	for i in points.size(): points[i] -= wall.position
	var mesh := preload("res://scripts/loc/climb_mesh.gd").new(points)
	collision.set_meta("climb_mesh",mesh)
	loc.bindings.wall = {"identity":{"id":"wall","layout":"controlled"},"geometry_probe":{"immutable_shape":collision.shape.get_instance_id()},"geometry_provenance":{"sha256":"a".repeat(64),"converter":"controlled","profile":"metres"}}
	var ticket := {"id":1}; var hit := {"collider":wall,"shape":0}
	await physics_frame; await physics_frame
	loc.optimized = false; loc.fingerprints = 0
	var ordinary := loc.climb_contact(ticket,hit,Vector3(2,1,0),0.3,0.05)
	check("ordinary negative contact prepares identity",[{},1],[ordinary,loc.fingerprints])
	loc.optimized = true; loc.fingerprints = 0
	check("no-contact geometry needs no fingerprint",[{},0],[loc.climb_contact(ticket,hit,Vector3(2,1,0),0.3,0.05),loc.fingerprints])
	loc.optimized = false; ordinary = loc.climb_contact(ticket,hit,Vector3(0.2,1,0),0.3,0.05)
	loc.optimized = true; loc.fingerprints = 0
	var prepared := loc.climb_contact(ticket,hit,Vector3(0.2,1,0),0.3,0.05)
	check("positive point/normal/record/fingerprint remains exact",ordinary,prepared)
	check("positive query actually qualifies a surface",true,not prepared.is_empty())
	check("positive query still builds its current fingerprint",1,loc.fingerprints)
	prepared.record.id = "changed"
	check("returned record is detached from LOC binding","wall",loc.bindings.wall.identity.id)
	var original := loc.climb_surface(ticket,hit)
	wall.position.y += 0.25
	var moved := loc.climb_surface(ticket,hit)
	check("transform change changes grip fingerprint",true,original.definition != moved.definition)
	loc.fingerprints = 0
	check("moved geometry gets the same newly current identity",moved.definition,loc.climb_contact(ticket,hit,Vector3(0.2,1,0),0.3,0.05).definition)
	wall.collision_layer = 0
	check("non-solid surface remains unavailable",{},loc.climb_contact(ticket,hit,Vector3(0.2,1,0),0.3,0.05))
	wall.collision_layer = 1; loc.valid = false
	check("next query rechecks retired layout",{},loc.climb_contact(ticket,hit,Vector3(0.2,1,0),0.3,0.05))
	loc.valid = true
	check("foreign ticket cannot grant contact",{},loc.climb_contact({"id":2},hit,Vector3(0.2,1,0),0.3,0.05))
	check("invalid shape index cannot grant contact",{},loc.climb_contact(ticket,{"collider":wall,"shape":99},Vector3(0.2,1,0),0.3,0.05))
	collision.shape.set_meta("climb_pristine",false)
	check("modified mesh remains unavailable",{},loc.climb_contact(ticket,hit,Vector3(0.2,1,0),0.3,0.05))
	collision.shape.set_meta("climb_pristine",true)
	var alternate := AlternateMesh.new(); alternate.source = weakref(loc); collision.set_meta("climb_mesh",alternate); loc.fingerprints = 0
	check("alternate mesh provider retains positive query",true,not loc.climb_contact(ticket,hit,Vector3(0.2,1,0),0.3,0.05).is_empty())
	check("alternate provider retains identity-before-query ordering",true,alternate.identity_prepared)
	collision.set_meta("climb_mesh",mesh)
	var legacy := Legacy.new()
	check("inherited LOC query is not silently opted in",false,legacy.prepared_actor_queries())
	check("custom public surface override retains dispatch",[{},1],[legacy.climb_contact(ticket,hit,Vector3(0.2,1,0),0.3,0.05),legacy.reads]); legacy.free()
	var equal := true
	for x in [-1.0,-0.3,-0.1,0.0,0.1,0.3,1.0]:
		for y in [-0.2,0.25,1.0,2.25,3.0]:
			var center := Vector3(x,y,0)
			loc.optimized = false; ordinary = loc.climb_contact(ticket,hit,center,0.365,0.05)
			loc.optimized = true; equal = equal and ordinary == loc.climb_contact(ticket,hit,center,0.365,0.05)
	check("all positive/negative mesh samples remain exact",true,equal)
	scene.free()
	print(JSON.stringify({"suite":"climb-preparation","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
