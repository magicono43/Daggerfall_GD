extends SceneTree
## Real combat contact geometry with controlled current actor projections.
const Contact = preload("res://scripts/combat/melee_contact.gd")
var checks := 0
var failures := []
class Shell extends RefCounted:
	var core: RefCounted
class WorldProbe extends "res://scripts/combat/magic_contact_world.gd":
	var current := {}
	func context() -> Dictionary: return current
class Geometry extends Node:
	func placement_space(_ticket: Dictionary) -> PhysicsDirectSpaceState3D: return get_world().direct_space_state
	func get_world() -> World3D: return get_viewport().world_3d
class Poses extends RefCounted:
	var assembly: Node
	var positions := {}
	func sensory_pose(_scope: String, actor: String, _ticket: Dictionary) -> Dictionary: return positions[actor]
class Enemies extends RefCounted:
	var placement: RefCounted
	var reads := 0
	func sensory_roster(_scope: String) -> Array:
		reads += 1
		return ["bat"]
class Player extends RefCounted:
	var pose := {}
	func sensory_pose(_scope: String, _ticket: Dictionary) -> Dictionary: return pose
class Owners extends RefCounted:
	var enemies: RefCounted
	var placement: RefCounted
	var player_actor := "player"
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func _init() -> void: call_deferred("run")
func run() -> void:
	var geometry := Geometry.new(); root.add_child(geometry)
	var poses := Poses.new(); poses.assembly = geometry
	poses.positions.bat = {"ok":true,"position":Vector3(0,5,0),"forward":Vector3.RIGHT,"rid":RID(),"shape":{"height":1.6,"radius":0.4}}
	var enemies := Enemies.new(); enemies.placement = poses
	var player := Player.new(); player.pose = {"ok":true,"position":Vector3(1,0.9,0),"forward":Vector3.LEFT,"rid":RID(),"shape":{"height":1.8,"radius":0.3}}
	var core := Owners.new(); core.enemies = enemies; core.placement = player
	var profile: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/enemy_attacks.json")).entries[0].value
	await physics_frame; await physics_frame
	for start in [true,false]:
		check("horizontal proximity alone cannot authorize elevated bat contact "+str(start),"miss",Contact.query(core,"course","bat","player",{},profile,start).kind)
	poses.positions.bat.position.y = 2.0
	check("actual reachable 3D capsule surface permits melee","contact",Contact.query(core,"course","bat","player",{},profile,false).kind)
	var wall := StaticBody3D.new(); var collider := CollisionShape3D.new(); var shape := BoxShape3D.new()
	shape.size = Vector3(0.02,8,8); collider.shape = shape; wall.add_child(collider); root.add_child(wall); wall.position = Vector3(0.5,2,0)
	await physics_frame; await physics_frame
	check("thin real wall prevents a vertical contact path","blocked",Contact.query(core,"course","bat","player",{},profile,false).kind)
	# A narrow post blocks the first ray but exposes side witnesses. Test
	# both contact owners with real space queries and identical actor poses.
	poses.positions.bat.position.y = 0.9
	shape.size = Vector3(0.02,8,0.04)
	await physics_frame; await physics_frame
	var ctx := {"ok":true,"scope":"course","space":geometry.placement_space({}),"ticket":{},
		"poses":{"bat":poses.positions.bat,"player":player.pose},"exclude":[]}
	var ordinary := Contact.query(core,"course","bat","player",{},profile,true)
	var before: int = enemies.reads
	var shared := Contact.query(core,"course","bat","player",{},profile,true,ctx)
	check("same fallback point from prepared roster",ordinary,shared)
	check("valid context avoids a second roster",before,enemies.reads)
	check("blocked nearest point finds a side witness",true,shared.kind == "contact" and absf(shared.point.z) > 0.02)
	var origin: Vector3 = poses.positions.bat.position
	var shell := Shell.new()
	shell.core = core
	var world := WorldProbe.new(shell)
	world.current = ctx
	var end := origin+Vector3(1.4,0,0.25)
	check("nearest touch witness is blocked",false,world._touch_witness(ctx,"bat",player.pose,origin,end,Contact.nearest_contact(origin,player.pose)))
	check("touch accepts unobstructed fallback", "player",world.sweep(ctx,"bat",origin,end,0.02,true).actor)
	var prepared := {}
	var touch := world.tactical_touch("bat",{"target":"touch"},{"origin":origin,"direction":(end-origin).normalized()},
		{"touch_reach":origin.distance_to(end),"touch_radius":0.02},prepared)
	check("custom MOVE touch still reaches target",["player"],touch.get("targets",[]))
	check("custom MOVE cannot bypass blocker dispatch",true,prepared.is_empty())
	ctx.poses["blocking-actor"] = {"position":Vector3(0.5,0.9,0),"shape":{"height":1.8,"radius":0.49}}
	check("same-frame blocker remains authoritative","blocked",Contact.query(core,"course","bat","player",{},profile,true,ctx).kind)
	ctx.ticket = {"stale":true}
	check("stale contact context falls back",ordinary,Contact.query(core,"course","bat","player",{},profile,true,ctx))
	check("stale context re-reads the roster",before+1,enemies.reads)
	wall.free(); geometry.free()
	print(JSON.stringify({"suite":"npc-flight-contact","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
