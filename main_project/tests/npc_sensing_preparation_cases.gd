extends SceneTree
## Actual CORE/CHAR/NPC reads, with controlled pure MOVE/LOC query providers.
var checks := 0
var failures := []
class Geometry extends Node:
	func sensory_path(_ticket: Dictionary, _from: Vector3, _to: Vector3, _skip: Array[RID], _acoustic: bool, opportunity := true) -> Dictionary:
		return {"ok":true,"clear":opportunity}
class Poses extends Node3D:
	var assembly: Node
	var batches := 0
	var points := 0
	var pure := true
	func prepared_contact_queries() -> bool: return pure # Explicit pure test provider.
	func sensory_pose(_scope: String, _actor: String, _ticket: Dictionary) -> Dictionary:
		points += 1; return pose()
	func sensory_poses(_scope: String, requested: Dictionary) -> Dictionary:
		batches += 1; var result := {}
		for actor: String in requested: result[actor] = pose()
		return result
	func pose() -> Dictionary:
		return {"ok":true,"position":Vector3.ZERO,"eye":Vector3.UP,"shape":{"height":2.0,"radius":0.4},"forward":Vector3.RIGHT,"rid":RID()}
class Player extends Node3D:
	var reads := 0
	func sensory_pose(_scope: String, _ticket: Dictionary) -> Dictionary:
		reads += 1
		return {"ok":true,"position":Vector3(5,0,0),"eye":Vector3(5,1,0),"forward":Vector3.LEFT,"rid":RID()}
func _init() -> void: call_deferred("run")
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func run() -> void:
	var core := preload("res://scripts/session/session_lifecycle.gd").new()
	core._state.session = "course"; core._state.ready = true; core._snapshot_view = {}; core.player_actor = "player"
	var definitions := preload("res://scripts/data/definition_registry.gd").new(); definitions._active = {"ticket":1}; core.actors.definitions = definitions
	var npc: RefCounted = core.enemies; var requester := RefCounted.new(); var ticket := {"request":{"content_ticket":1}}; var slots := {}
	for actor: String in ["npc-a","npc-b","player"]:
		core.actors._actors[actor] = {"record":{"session":"course","content":1,"revision":1,"current":{"health":10}},"derived":{"skills":{"stealth":{"live":20}}}}
		if actor == "player": continue
		slots[actor] = true; npc._actors[actor] = actor
		npc._residents[actor] = {"actor":actor,"available":true,"activated":true,"phase":"committed","owner":weakref(requester),"content":1,"archetype":{"team":"enemy","reaction":"hostile","sensing":"stock"},"request":{"session":"course","context":"dungeon","slot":actor,"operation":actor,"layout_ticket":ticket}}
	core._enemy_requesters[requester.get_instance_id()] = {"owner":weakref(requester),"contexts":{"dungeon":slots}}
	var geometry := Geometry.new(); root.add_child(geometry)
	var poses := Poses.new(); root.add_child(poses); poses.assembly = geometry; npc.placement = poses
	var player := Player.new(); root.add_child(player); core.placement = player
	var sense: RefCounted = core.sensing; sense._scope = "course"
	var shell := RefCounted.new(); var facts := preload("res://scripts/session/m2_encounter_facts.gd").new(core,shell)
	check("stock ordinary perception can share current owner preparation",true,facts._prepared_perception_queries({}))
	check("stock concealment counter is a qualified pure read",true,facts._prepared_perception_queries({"invisibility":true}))
	var stock_utility: RefCounted = core.timed_effects.utility; core.timed_effects.utility = RefCounted.new()
	check("an active custom counter retains original point dispatch",false,facts._prepared_perception_queries({"invisibility":true}))
	check("an unused counter cannot alter the ordinary query order",true,facts._prepared_perception_queries({}))
	core.timed_effects.utility = stock_utility
	var policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/sensing.json")).entries[0].value
	for actor: String in ["npc-a","npc-b"]: sense._profiles[actor] = policy
	var read: Dictionary = sense._prepare_pair_reads(["npc-a","npc-b"])
	check("stock composition prepares both admitted actors",["npc-a","npc-b"],read.actors.keys())
	check("actor views agree with independent owner reads",[sense._actor("npc-a"),sense._actor("npc-b")],[read.actors["npc-a"],read.actors["npc-b"]])
	check("geometry preparation remains lazy",0,poses.batches)
	read.observer = read.actors["npc-a"]
	var first: Dictionary = sense._geometry("npc-a","player",true,read)
	read.observer = read.actors["npc-b"]
	var second: Dictionary = sense._geometry("npc-b","player",true,read)
	check("one batch serves both actual observation queries",[1,0,1],[poses.batches,poses.points,player.reads])
	check("first geometry remains exactly equal",sense._geometry("npc-a","player",true),first)
	check("second geometry remains exactly equal",sense._geometry("npc-b","player",true),second)
	poses.pure = false
	var ordinary_read: Dictionary = sense._prepare_pair_reads(["npc-a","npc-b"])
	check("custom pose query opt-out keeps point dispatch",false,ordinary_read.has("pose_requests"))
	ordinary_read.observer = ordinary_read.actors["npc-a"]
	var previous_points: int = poses.points
	sense._geometry("npc-a","player",true,ordinary_read)
	check("custom point provider is actually called",[previous_points+1,1],[poses.points,poses.batches])
	poses.pure = true
	core.actors._actors["npc-b"].record.current.health = 0
	var fresh: Dictionary = sense._prepare_pair_reads(["npc-a","npc-b"])
	check("next operation sees current CHAR death",false,fresh.actors["npc-b"].ok)
	check("unavailable actor has no prepared pose request",["npc-a"],fresh.pose_requests.keys())
	core.actors._actors["npc-b"].record.current.health = 10; slots.erase("npc-a")
	fresh = sense._prepare_pair_reads(["npc-a","npc-b"])
	check("next operation sees revoked NPC admission",false,fresh.actors["npc-a"].ok)
	slots["npc-a"] = true; definitions._active.ticket = 2
	fresh = sense._prepare_pair_reads(["npc-a","npc-b"])
	check("changed publication invalidates all prepared bindings",[false,false],[fresh.actors["npc-a"].ok,fresh.actors["npc-b"].ok])
	definitions._active.ticket = 1; core._state.session = "other"; core._snapshot_view = {}
	fresh = sense._prepare_pair_reads(["npc-a","npc-b"])
	check("scope replacement never reuses prior actor views",[false,false],[fresh.actors["npc-a"].ok,fresh.actors["npc-b"].ok])
	npc.placement = null; core.placement = null; poses.free(); player.free(); geometry.free(); core.dispose()
	print(JSON.stringify({"suite":"npc-sensing-preparation","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
