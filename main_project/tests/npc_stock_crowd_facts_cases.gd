extends SceneTree
var checks := 0
var failures := []
class Actors extends RefCounted:
	var reads := {}
	var unsupported := ""
	func encounter_capabilities(_scope: String, actor: String) -> Dictionary:
		reads[actor] = int(reads.get(actor,0))+1
		return {"ok":actor != unsupported,"living":true,"voluntary":true}
class Items extends RefCounted:
	var allowed := true
	var reads := 0
	func ordinary_encounter_state(_scope: String) -> Dictionary: reads += 1; return {"ok":allowed}
class World extends RefCounted:
	var reads := 0
	var allowed := true
	func encounter_context(_scope: String) -> Dictionary:
		reads += 1
		return {"ok":allowed,"visit":"visit","layout":"room","revision":1}
	func layout_ticket_matches(layout: String, ticket: Dictionary) -> bool: return layout == "room" and ticket == {"id":1}
class NPCs extends RefCounted:
	func sensory_actor(_scope: String, _actor: String, _readonly := false) -> Dictionary: return {"ok":true,"reaction":"hostile"}
class Peace extends RefCounted:
	func protects(_observer: String, _target: String) -> bool: return false
class Utility extends RefCounted:
	var shadow := false
	func concealment(_actor: String) -> Dictionary: return {"invisibility":false,"chameleon":false,"shadow":shadow}
	func counter(actor: String, family: String) -> bool: return actor=="enemy-b" and family=="shadow"
class Core extends RefCounted:
	var sensing := Peace.new()
	var timed_effects := {"utility":Utility.new()}
	var actors := Actors.new()
	var items := Items.new()
	var world := World.new()
	var enemies := NPCs.new()
	var player_actor := "player"
	func snapshot() -> Dictionary: return {"session":"course"}
class Geometry extends Node:
	var reads := 0
	func actor_environment_facts(_ticket: Dictionary) -> Dictionary:
		reads += 1; return {"ok":true,"water":"dry","bounds":AABB(Vector3(-10,-2,-10),Vector3(20,8,20))}
class Shell extends RefCounted:
	var dungeon_assembly: Node
	var ground := {"last":{"session":"course","performed_velocity":Vector3(2,0,0),"gait":{"reference_metres_per_second":4.0}}}
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func _init() -> void: call_deferred("run")
func run() -> void:
	var core := Core.new(); var shell := Shell.new(); var geometry := Geometry.new(); shell.dungeon_assembly = geometry
	var facts := preload("res://scripts/session/m2_encounter_facts.gd").new(core,shell); facts._scope = "course"
	var actors := ["enemy-a","enemy-b","enemy-c"]
	var expected := {}
	for actor: String in actors: expected[actor] = facts.perception_pair({"session":"course","observer":actor,"target":"player"})
	core.actors.reads.clear(); core.items.reads = 0; core.world.reads = 0
	var batch := facts.perception_pairs({"session":"course","observers":actors})
	check("actual stock batch matches ordinary pair facts",expected,batch.pairs)
	check("one stock WORLD proof for the crowd",1,core.world.reads)
	check("one stock ITEM proof for the crowd",1,core.items.reads)
	check("one stock CHAR target read for the crowd",1,core.actors.reads.player)
	check("each stock observer remains independently checked",[1,1,1],[core.actors.reads[actors[0]],core.actors.reads[actors[1]],core.actors.reads[actors[2]]])
	core.timed_effects.utility.shadow = true
	batch = facts.perception_pairs({"session":"course","observers":actors})
	check("Shadow reaches unprotected observers",true,batch.pairs["enemy-a"].context.shadow and batch.pairs["enemy-c"].context.shadow)
	check("one observer counters only its copy",true,batch.pairs["enemy-b"].context.counter and not batch.pairs["enemy-b"].context.shadow)
	core.timed_effects.utility.shadow = false
	core.actors.unsupported = "enemy-b"
	batch = facts.perception_pairs({"session":"course","observers":actors})
	check("unsupported observer fails its own relation",false,batch.pairs["enemy-b"].relation.ok)
	check("unsupported observer fails its own context",false,batch.pairs["enemy-b"].context.ok)
	check("another observer remains usable",true,batch.pairs["enemy-a"].relation.ok)
	check("repeated IDs reject",false,facts.perception_pairs({"session":"course","observers":["enemy-a","enemy-a"]}).ok)
	check("non-string IDs reject without an engine error",false,facts.perception_pairs({"session":"course","observers":[1]}).ok)
	var larger := []
	for index in 65: larger.append("enemy-"+str(index))
	check("batch adds no new 64-enemy gameplay cap",true,facts.perception_pairs({"session":"course","observers":larger}).ok)
	core.world.allowed = false
	check("next invocation checks fresh WORLD authority",false,facts.perception_pairs({"session":"course","observers":actors}).ok)
	core.world.allowed = true; core.items.allowed = false
	check("next invocation checks fresh ITEM authority",false,facts.perception_pairs({"session":"course","observers":actors}).ok)
	core.items.allowed = true
	var media := facts.movement_media({"session":"course","layout_ticket":{"id":1}})
	check("actual stock media handler consumes compact LOC facts",true,media.ok and media.water.is_empty() and geometry.reads == 1)
	check("wrong current layout binding rejects",false,facts.movement_media({"session":"course","layout_ticket":{"id":2}}).ok)
	check("rejected binding cannot reach LOC",1,geometry.reads)
	geometry.free()
	print(JSON.stringify({"suite":"npc-stock-crowd-facts","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
