extends SceneTree
## Tactical binding retention needs current membership, not every resident.
const NPC = preload("res://scripts/npc/enemy_construction.gd")
var checks := 0
var failures := []
class Definitions extends RefCounted:
	func content_ticket() -> int: return 1
class Core extends RefCounted:
	var actors := {"definitions":Definitions.new()}
	var state := {"session":"course","ready":true,"phase":"idle"}
	var requests := 0
	var current := true
	func snapshot() -> Dictionary: return state
	func enemy_requester_current(_owner: Object, scope: String, _context: String, _slot: String) -> bool:
		requests += 1
		return current and scope == state.session
	func ticket() -> Dictionary: return {"scope":state.session}
class CustomNPC extends NPC:
	var roster_reads := 0
	func sensory_roster(_scope: String) -> Array:
		roster_reads += 1
		return ["custom-actor"]
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func _init() -> void: call_deferred("run")
func run() -> void:
	var core := Core.new(); var npc := NPC.new(core); var requester := RefCounted.new()
	for i in 42:
		var actor := "npc-"+str(i); var operation := "spawn-"+str(i)
		npc._actors[actor] = operation
		npc._residents[operation] = {"actor":actor,"available":true,"phase":"committed","owner":weakref(requester),"content":1,"request":{"session":"course","context":"dungeon","slot":actor,"operation":operation}}
	var requested := ["npc-0","npc-1","absent"]
	var reference: Array = npc.sensory_roster("course")
	core.requests = 0
	check("current requested actors match complete roster",requested.filter(func(actor): return actor in reference),npc.sensory_members("course",requested))
	check("two requested residents need two current owner checks",2,core.requests)
	npc._defeated["npc-0"] = {}; npc._banished["npc-1"] = {}
	check("defeat and banishment retire membership immediately",[],npc.sensory_members("course",requested))
	npc._defeated.clear(); npc._banished.clear(); npc._residents["spawn-0"].available = false
	check("unavailable resident is absent",["npc-1"],npc.sensory_members("course",requested))
	npc._residents["spawn-0"].available = true
	core.current = false
	check("later call cannot reuse an expired requester grant",[],npc.sensory_members("course",requested))
	core.current = true; core.state.session = "replacement"
	check("replacement scope cannot reuse earlier bindings",[],npc.sensory_members("course",requested))
	core.state.session = "course"; npc._residents["spawn-1"].content = 2
	check("changed content rejects stale binding",["npc-0"],npc.sensory_members("course",requested))
	npc._residents["spawn-1"].content = 1; npc._residents["spawn-0"].phase = "retired"
	check("retired construction rejects",["npc-1"],npc.sensory_members("course",requested))
	var custom := CustomNPC.new(core)
	check("derived provider keeps its own roster membership",["custom-actor"],custom.sensory_members("course",["npc-0","custom-actor"]))
	check("derived roster override is dispatched",1,custom.roster_reads)
	print(JSON.stringify({"suite":"npc-tactical-directory","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
