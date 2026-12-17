extends SceneTree
## Native two-storey collision, through the actual LOC/sensing query methods.
var checks := 0
var failures := []
class Geometry extends "res://scripts/loc/dungeon_assembly.gd":
	var valid := true
	var combined := false
	func prepared_actor_queries() -> bool: return combined
	func placement_space(ticket: Dictionary) -> PhysicsDirectSpaceState3D:
		return get_viewport().find_world_3d().direct_space_state if valid and ticket == {"id":1} else null
class Core extends RefCounted:
	var enemies := {"placement":{"assembly":null}}
	var player_actor := "player"
class Sense extends "res://scripts/npc/sensing.gd":
	var bodies := {}
	var noise := false
	var hidden := false
	var counter := false
	func _actor(actor_id: String) -> Dictionary: return {"ok":true,"player":actor_id == "player","layout_ticket":{"id":1}}
	func formula_operation_current(_op: Dictionary) -> bool: return true
	func _call(method: String, _request: Dictionary) -> Dictionary:
		if method != "perception_pair": return {"ok":false}
		var relation := {"ok":true,"allowed":true,"hostile":true,"ally":false,"suppressed_observer":false,"suppressed_target":false,"protection":false,"quest_allowed":true,"provenance":"controlled"}
		var context := {"ok":true,"active":true,"speed_fraction":1.0,"invisibility":hidden,"chameleon":false,"shadow":false,"counter":counter,"alternate":"none","noise":noise,"dungeon":"","provenance":"controlled"}
		return {"ok":true,"relation":relation,"context":context}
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
		geometry.combined = true
		check(direction+" combined matches point dispatch",observation,sensing._geometry(first,second,true))
		geometry.combined = false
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
	geometry.combined = true
	check("open combined matches point dispatch",open,sensing._geometry("observer","player",true))
	# At the strict cone edge the clear vertical ray can still supply Stealth.
	sensing._tracks.clear()
	sensing._paired_perception = true
	sensing._bounded_candidates = true
	sensing._candidate_targets = ["player"]
	sensing._policy = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/sensing.json")).entries[0].value
	sensing._profiles.observer = sensing._policy
	sensing._policy.stealth_range = 2.9
	sensing.noise = true
	check("no prior contact outside Stealth range",true,sensing._observe_pair("observer",1,false).ok)
	var track: Dictionary = sensing._tracks.observer.player
	check("stock noise cannot acquire",false,track.prior)
	sensing._policy.noise_acquisition = true
	sensing.noise = false
	check("quiet mod target remains unknown",true,sensing._observe_pair("observer",1,false).ok and not track.prior)
	sensing.noise = true
	sensing.hidden = true
	check("invisibility still gates mod hearing",true,sensing._observe_pair("observer",1,false).ok and not track.prior)
	sensing.counter = true
	check("counter permits noise acquisition",true,sensing._observe_pair("observer",1,false).ok and track.prior)
	check("hearing reveals area only",["hearing","area",false,{}],[track.observation.sense,track.observation.precision,track.observation.has("position"),track.visual])
	sensing.noise = false
	sensing.hidden = false
	sensing.counter = false
	sensing._policy.noise_acquisition = false
	sensing._elapsed += 1
	check("prior contact hears quiet target again",true,sensing._observe_pair("observer",1,false).ok and track.observation.simulation_ns == sensing._elapsed)
	sensing._policy.hearing_range = 3.0
	sensing._policy.stealth_range = 4.0
	var clue := sensing._geometry("observer","player",true)
	check("strict hearing and cone edges leave only Stealth",[false,false,true],[clue.visible,clue.acoustic,clue.clue_clear])
	var heard: Dictionary = track.observation.duplicate(true)
	check("prior fast fallback preserves recent sound",true,sensing._observe_pair("observer",1,false).ok and track.observation == heard)
	# This direct pair fixture advances its observation budget explicitly.
	sensing._elapsed += track.remaining
	track.remaining = 0; track.destination = {}
	check("prior fast target uses outside-cone clue",true,sensing._observe_pair("observer",1,false).ok and track.observation.sense == "stealth-clue")
	geometry.free()
	print(JSON.stringify({"suite":"npc-vertical-occlusion","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
