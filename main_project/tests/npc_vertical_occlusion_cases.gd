extends SceneTree
## Native two-storey collision, through the actual LOC/sensing query methods.
var checks := 0
var failures := []
class Geometry extends "res://scripts/loc/dungeon_assembly.gd":
	var valid := true
	func placement_space(ticket: Dictionary) -> PhysicsDirectSpaceState3D:
		return get_viewport().find_world_3d().direct_space_state if valid and ticket == {"id":1} else null
class Core extends RefCounted:
	var enemies := {"placement":{"assembly":null}}
	var player_actor := "player"
class Sense extends "res://scripts/npc/sensing.gd":
	var bodies := {}
	func _actor(_actor_id: String) -> Dictionary: return {"ok":true,"layout_ticket":{"id":1}}
	func _pose(actor: String, _ticket: Dictionary) -> Dictionary:
		var body: CharacterBody3D = bodies[actor]
		return {"ok":true,"position":body.position,"eye":body.position+Vector3.UP*0.5,"forward":Vector3.FORWARD,"rid":body.get_rid()}
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func _init() -> void: call_deferred("run")
func settle() -> void:
	await physics_frame
	await physics_frame
func run() -> void:
	var geometry := Geometry.new(); root.add_child(geometry)
	var floor_body := StaticBody3D.new(); geometry.add_child(floor_body)
	var floor_shape := CollisionShape3D.new(); floor_body.add_child(floor_shape)
	var triangles := ConcavePolygonShape3D.new(); triangles.backface_collision = true
	triangles.set_faces(PackedVector3Array([Vector3(-3,2,-3),Vector3(3,2,3),Vector3(3,2,-3),Vector3(-3,2,-3),Vector3(-3,2,3),Vector3(3,2,3)]))
	floor_shape.shape = triangles
	var core := Core.new(); core.enemies.placement.assembly = geometry
	var sensing := Sense.new(core)
	for actor: String in ["observer","player"]:
		var body := CharacterBody3D.new(); geometry.add_child(body); sensing.bodies[actor] = body
		sensing._profiles[actor] = {"sight_range":20.0,"full_cone_degrees":360.0,"stealth_range":20.0,"hearing_range":20.0}
	sensing.bodies.observer.position = Vector3(0,0.5,0); sensing.bodies.player.position = Vector3(0,3.5,0)
	await settle()
	var excluded: Array[RID] = [sensing.bodies.observer.get_rid(),sensing.bodies.player.get_rid()]
	for direction: String in ["up","down"]:
		var first := "observer" if direction == "up" else "player"
		var second := "player" if direction == "up" else "observer"
		var from: Vector3 = sensing._pose(first,{}).eye; var to: Vector3 = sensing._pose(second,{}).eye
		for acoustic: bool in [false,true]:
			var channel := geometry.sensory_path({"id":1},from,to,excluded,acoustic)
			check(direction+" solid triangle blocks "+("hearing" if acoustic else "sight"),[true,false],[channel.ok,channel.clear])
		var observation := sensing._geometry(first,second,true)
		check(direction+" actual sensing has no visual/acoustic clue",[true,false,false,false],[observation.ok,observation.visible,observation.acoustic,observation.clue_clear])
	var sensory: Dictionary = sensing._profiles.observer
	var observer: Dictionary = sensing._pose("observer",{}); var player: Dictionary = sensing._pose("player",{})
	check("solid storey cannot wake a sleeper",false,sensing.relevance._probe("observer",sensory,{"id":1},observer,player).opportunity)
	sensing._tracks = {"observer":{"player":{"prior":true}}}
	check("prior hearing still cannot cross a solid storey",false,sensing.relevance._probe("observer",sensory,{"id":1},observer,player).opportunity)
	geometry.valid = false
	check("stale geometry supplies no clue",false,geometry.sensory_path({"id":1},observer.eye,player.eye,excluded,false).ok)
	geometry.valid = true
	floor_shape.disabled = true; await settle()
	for acoustic: bool in [false,true]:
		check("removed storey opens current channel "+str(acoustic),true,geometry.sensory_path({"id":1},observer.eye,player.eye,excluded,acoustic).clear)
	var open := sensing._geometry("observer","player",true)
	check("current open storey permits actual sight",true,open.ok and open.visible)
	check("open sight creates an opportunity",true,sensing.relevance._probe("observer",sensory,{"id":1},observer,player).opportunity)
	geometry.free()
	print(JSON.stringify({"suite":"npc-vertical-occlusion","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
