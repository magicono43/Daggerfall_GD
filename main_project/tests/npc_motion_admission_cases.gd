extends "res://tests/npc_direct_motion_cases.gd"
## One validated synchronous operation; external handoffs still require freshness.
class Counted extends Placement:
	var admissions := 0
	var authorized := true
	func _motion_context(owner: RefCounted, scope: String, actor: String, ticket: Dictionary) -> Dictionary:
		admissions += 1
		return super._motion_context(owner,scope,actor,ticket) if authorized else {"ok":false}
class PureGeometry extends Geometry:
	func actor_environment_facts(ticket: Dictionary) -> Dictionary: return {"ok":ticket == {"id":1},"bounds":bounds}
class LegacyGeometry extends Geometry:
	var callback: Callable
	func actor_environment(ticket: Dictionary) -> Dictionary:
		if callback.is_valid(): callback.call()
		return super.actor_environment(ticket)
func run() -> void:
	var scene := Node3D.new(); root.add_child(scene); box(scene,Vector3(0,-0.5,0),Vector3(40,1,40))
	var body := CharacterBody3D.new(); var collider := CollisionShape3D.new(); var shape := CapsuleShape3D.new(); shape.radius = 0.3; shape.height = 0.85
	collider.shape = shape; body.add_child(collider); scene.add_child(body)
	var geometry := PureGeometry.new(); scene.add_child(geometry)
	var core := Owners.new(); var owner := Counted.new(); scene.add_child(owner); owner.bind(core,geometry)
	var motor := preload("res://scripts/move/actor_motor.gd").new(); motor.configure(body,collider,geometry,{"id":1})
	var state := {"node":body,"motor":motor,"body":{"radius":0.3,"height":0.85},"session":"course","layout_ticket":{"id":1},"position":Vector3.ZERO,"sequence":0,"last":{}}
	owner._bodies.enemy = state; reset(state)
	var tuning: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/movement.json")).entries[0].value.surface
	var request := {"session":"course","actor":"enemy","layout_ticket":{"id":1},"sequence":1,"from":body.position,"motion":Vector3.RIGHT*0.1,"forward":Vector3.RIGHT,"mode":"ground"}
	await physics_frame; await physics_frame
	var result: Dictionary = owner.try_advance_actor(core,request,tuning,geometry.bounds)
	check("atomic dry move commits",true,result.ok and result.committed)
	check("atomic dry move validates once",1,owner.admissions)
	check("atomic dry move probes actual geometry once",1,owner.probes)
	var before := owner.probes
	check("exact repeat returns performed result",result.result,owner.try_advance_actor(core,request,tuning,geometry.bounds).result)
	check("repeat rechecks admission",2,owner.admissions)
	check("repeat never probes or moves again",before,owner.probes)
	owner.authorized = false
	check("retired operation rejects repeat","stale",owner.try_advance_actor(core,request,tuning,geometry.bounds).kind)
	owner.authorized = true; reset(state); owner.admissions = 0
	check("ordinary checked move commits",true,owner.advance_actor(core,request,tuning).ok)
	check("ordinary checked move validates once",1,owner.admissions)
	var legacy := LegacyGeometry.new(); scene.add_child(legacy); owner.assembly = legacy; reset(state)
	legacy.callback = func(): owner.authorized = false
	before = owner.probes
	check("legacy callback retirement rejects before probing","stale",owner.try_advance_actor(core,request,tuning,legacy.bounds).kind)
	check("legacy callback never reaches geometry kernel",before,owner.probes)
	check("legacy callback leaves sequence untouched",0,state.sequence)
	owner.authorized = true
	legacy.callback = Callable()
	check("fresh public probe still validates",true,owner.probe_motion(core,"course","enemy",{"id":1},Vector3.ZERO,tuning,"ground").ok)
	check("foreign public probe rejects","stale",owner.probe_motion(core,"other","enemy",{"id":1},Vector3.ZERO,tuning,"ground").kind)
	var movement = preload("res://scripts/npc/movement.gd")
	for height in [0.6,0.85,1.8,2.4]:
		shape.height = height
		check("native standing height needs no restoration "+str(height),true,movement.native_height_matches(shape.height,height))
	shape.height = 0.85
	check("physically identical authored precision matches",true,movement.native_height_matches(shape.height,0.85000001))
	check("genuine representable height change still restores",false,movement.native_height_matches(shape.height,0.8500001))
	check("shortened capsule still restores",false,movement.native_height_matches(0.6,0.85))
	scene.free()
	print(JSON.stringify({"suite":"npc-motion-admission","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
