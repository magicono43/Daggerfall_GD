extends SceneTree
## Current CORE/NPC owner reads over a realistic resident count; this controlled
## binding fixture establishes no content publication or ordinary-entry claim.
const Core = preload("res://scripts/session/session_lifecycle.gd")
var checks := 0
var failures := []
class CustomCore extends Core:
	var point_calls := 0
	func enemy_requester_current(_owner: Object, _scope: String, _context: String, _slot: String) -> bool:
		point_calls += 1
		return false
class CustomDefinitions extends RefCounted:
	func content_ticket() -> int: return 1
class CustomNPC extends "res://scripts/npc/enemy_construction.gd":
	var queries := 0
	func sensory_actor(_scope: String, _actor: String, _readonly_ticket := false) -> Dictionary:
		queries += 1; return {"ok":false,"kind":"custom-view"}
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func reference(npc: RefCounted) -> Array:
	var result := []
	for actor: String in npc._actors:
		if npc._sensory_current("course",actor): result.append(actor)
	result.sort(); return result
func reference_views(npc: RefCounted, requested: Array) -> Dictionary:
	var result := {}
	for actor: String in requested: result[actor] = npc.sensory_actor("course",actor,true)
	return result
func compare(label: String, npc: RefCounted) -> void:
	check(label,reference(npc),npc.sensory_roster("course"))
	var requested := ["npc-0","npc-1","npc-2","npc-3","absent","npc-3"]
	var views := {}
	for actor: String in requested: views[actor] = npc.sensory_actor("course",actor,true)
	check(label+" detached actor batch",views,npc.sensory_actors("course",requested,true))
func _init() -> void: call_deferred("run")
func run() -> void:
	var core := Core.new(); var npc: RefCounted = core.enemies
	var definitions := preload("res://scripts/data/definition_registry.gd").new(); definitions._active = {"ticket":1}
	core.actors.definitions = definitions; core._state.session = "course"; core._state.ready = true; core._snapshot_view = {}
	var requester := RefCounted.new(); var slots := {}; var requested := []
	for i in 42:
		var actor := "npc-"+str(i); var operation := "spawn-"+str(i)
		slots[actor] = true; requested.append(actor); npc._actors[actor] = operation
		npc._residents[operation] = {"actor":actor,"available":true,"activated":true,"archetype":{"team":"enemy","reaction":"hostile","sensing":"stock"},"phase":"committed","owner":weakref(requester),"content":1,"request":{"session":"course","context":"dungeon","slot":actor,"operation":operation,"layout_ticket":{"request":{"content_ticket":1}}}}
	core._enemy_requesters[requester.get_instance_id()] = {"owner":weakref(requester),"contexts":{"dungeon":slots}}
	check("real stock composition opts into pure residency reads",true,npc._prepared_residency_queries(core))
	var batch := core.enemy_requester_context_slots(requester,"course","dungeon")
	check("current context contains its actual bound slots",42,batch.size())
	check("unbound slot is rejected",false,batch.has("absent"))
	check("bound slots remain current",true,requested.all(func(actor): return batch.has(actor)))
	check("context projection is explicitly read-only",true,batch.is_read_only())
	var detached := batch.duplicate(); detached["npc-0"] = false
	check("detached query cannot revoke owned authorization",true,core.enemy_requester_current(requester,"course","dungeon","npc-0"))
	compare("fresh full roster remains exact",npc)
	var selected := ["npc-3","absent","npc-0","npc-3"]
	check("point membership retains order and duplicate semantics",["npc-3","npc-0","npc-3"],npc.sensory_members("course",selected))
	var views: Dictionary = npc.sensory_actors("course",selected)
	views["npc-0"].reaction = "changed"; views["npc-0"].layout_ticket.request.content_ticket = 2
	check("detached actor views cannot mutate residency",["hostile",1],[npc.sensory_actor("course","npc-0").reaction,npc.sensory_actor("course","npc-0").layout_ticket.request.content_ticket])
	npc._residents["spawn-0"].available = false; compare("unavailable resident is removed",npc)
	npc._residents["spawn-0"].available = true; npc._defeated["npc-1"] = {}; npc._banished["npc-2"] = {}
	compare("current defeat/banishment gates remain exact",npc)
	npc._defeated.clear(); npc._banished.clear()
	npc._operations["spawn-0"] = npc._residents["spawn-0"].duplicate(true); npc._operations["spawn-0"].phase = "retired"
	compare("unavailable operation takes precedence over resident",npc); npc._operations.clear()
	slots.erase("npc-0"); compare("revoked requester slot is visible on next read",npc)
	slots["npc-0"] = true; core.gates.safe = false
	compare("fresh unsafe CORE scope remains rejected",npc)
	check("fresh unsafe CORE roster is empty",[],npc.sensory_roster("course"))
	core.gates.safe = true; core._operation = {"id":"replacement"}
	compare("busy CORE cannot reuse fresh requester authorization",npc)
	check("busy fresh CORE roster is empty",[],npc.sensory_roster("course"))
	core._operation = {}; definitions._active.ticket = 2
	compare("changed content invalidates all bindings",npc)
	check("stale content produces no roster",[],npc.sensory_roster("course"))
	definitions._active.ticket = 1; core._state.session = "replacement"; core._snapshot_view = {}
	compare("replaced session cannot reuse an earlier read",npc)
	core._state.session = "course"; core._snapshot_view = {}; core._enemy_requesters.clear(); npc.persistence._published = {"scope":"course"}
	compare("native-published roster remains exact without fresh requester",npc)
	check("native owner admits each actual current resident",42,npc.sensory_roster("course").size())
	var native_microseconds := {"point":0,"batch":0}
	for path: String in ["point","batch","batch","point"]:
		var started := Time.get_ticks_usec()
		for i in 100:
			if path == "point": reference(npc)
			else: npc.sensory_roster("course")
		native_microseconds[path] += Time.get_ticks_usec()-started
	core.gates.safe = false; compare("native availability retains its original paused/covered semantics",npc)
	core.gates.safe = true; npc._actors["npc-0"] = "spawn-1"; compare("changed native operation association fails closed",npc)
	npc._actors["npc-0"] = "spawn-0"; npc.persistence._published.clear()
	check("retired native publication cannot reuse membership",[],npc.sensory_roster("course"))
	core._enemy_requesters[requester.get_instance_id()] = {"owner":weakref(requester),"contexts":{"dungeon":slots}}
	core.actors.definitions = CustomDefinitions.new()
	check("custom DATA provider retains point-query fallback",false,npc._prepared_residency_queries(core))
	compare("custom DATA fallback preserves results",npc)
	core.actors.definitions = definitions
	var microseconds := {"point":0,"batch":0}
	for path: String in ["point","batch","batch","point"]:
		var started := Time.get_ticks_usec()
		for i in 100:
			if path == "point": reference(npc)
			else: npc.sensory_roster("course")
		microseconds[path] += Time.get_ticks_usec()-started
	var custom := CustomCore.new(); custom._state.session = "course"; custom._state.ready = true
	check("derived CORE does not inherit pure-query opt-in",false,custom.prepared_enemy_requester_queries())
	check("derived CORE context query does not implicitly grant",{},custom.enemy_requester_context_slots(requester,"course","dungeon"))
	custom.actors.definitions = definitions; custom._snapshot_view = {}
	custom.enemies._actors = npc._actors.duplicate(); custom.enemies._residents = npc._residents.duplicate(true)
	check("derived CORE fallback preserves its individual denials",[],custom.enemies.sensory_roster("course"))
	check("derived authorization override is actually called",42,custom.point_calls)
	var custom_npc := CustomNPC.new(core)
	check("derived NPC keeps custom view results",{"one":{"ok":false,"kind":"custom-view"},"two":{"ok":false,"kind":"custom-view"}},custom_npc.sensory_actors("course",["one","two","one"],true))
	check("derived NPC keeps every individual callback",3,custom_npc.queries)
	var view_microseconds := {}
	for size_ in [4,7]:
		var subset: Array = requested.slice(0,size_); var times := {"point":0,"batch":0}
		check("small actor batch remains exactly equal "+str(size_),reference_views(npc,subset),npc.sensory_actors("course",subset,true))
		for path: String in ["point","batch","batch","point"]:
			var started := Time.get_ticks_usec()
			for i in 200:
				if path == "point": reference_views(npc,subset)
				else: npc.sensory_actors("course",subset,true)
			times[path] += Time.get_ticks_usec()-started
		view_microseconds[str(size_)] = times
	custom.dispose(); core.dispose()
	print(JSON.stringify({"suite":"npc-roster-batch","ok":failures.is_empty(),"checks":checks,"failures":failures,"resident_count":42,"reads_per_path":200,"microseconds":microseconds,"native_microseconds":native_microseconds,"actor_view_microseconds":view_microseconds,"actor_view_reads_per_path":400}))
	quit(0 if failures.is_empty() else 1)
