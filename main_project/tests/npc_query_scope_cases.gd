extends SceneTree
## Pure hot-read scope checks, including actual native physics ray results.
var checks := 0
var failures := []
class Core extends RefCounted:
	var state := {"session":"course","ready":true,"phase":"idle"}
	var identity := {"scope":"course","id":1}
	var reads := 0
	var tickets := 0
	func snapshot() -> Dictionary: reads += 1; return state
	func ticket() -> Dictionary: tickets += 1; return identity.duplicate(true)
class NPC extends RefCounted:
	var _core: WeakRef
	var _residents := {"spawn":{"actor":"npc","request":{"session":"course"}}}
	var _actors := {"npc":"spawn"}
class RayAssembly extends "res://scripts/loc/dungeon_assembly.gd":
	var views := 0
	var broad_reads := 0
	var combined := true
	var reject := false
	var view := {"bindings":{"placed/record":{"identity":{"placement":"placed","record":"record"}}},"layout":{},"layout_version":"layout-v1","geometry_version":"geometry-v1","context_version":"context-v1","environment_version":"environment-v1"}
	func prepared_actor_queries() -> bool: return combined
	func _view(_ticket: Dictionary) -> Dictionary: views += 1; return view
	func readiness(ticket: Dictionary) -> Dictionary:
		broad_reads += 1
		return {"ok":false,"kind":"controlled-custom-rejection"} if reject else super.readiness(ticket)
class ScopedEnvironment extends RefCounted:
	var callback: Callable
	func query(position: Vector3, _ray: Callable) -> Dictionary:
		if callback.is_valid(): callback.call()
		return {"ok":true,"water":{},"position":position}
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func _init() -> void: call_deferred("run")
func run() -> void:
	var core := Core.new(); var npc := NPC.new(); npc._core = weakref(core)
	var native := preload("res://scripts/npc/native_persistence.gd").new(npc); native._published = core.identity.duplicate()
	check("ready current native resident is available",true,native.native_actor_current("course","spawn","npc"))
	check("ready native read borrows one CORE projection",1,core.reads)
	check("ready native read does not construct an entry ticket",0,core.tickets)
	for phase: String in ["idle","initializing","reconstruction"]:
		for ready: bool in [false,true]:
			for published_scope: String in ["course","other"]:
				core.state = {"session":"course","phase":phase,"ready":ready}; native._published = {"scope":published_scope,"id":1}
				var expected: bool = (native._published == core.identity and phase in ["initializing","reconstruction"]) or (ready and published_scope == "course")
				check("original admission semantics "+str([phase,ready,published_scope]),expected,native.native_actor_current("course","spawn","npc"))
				check("shared scope retains original admission semantics "+str([phase,ready,published_scope]),expected,native.native_scope_current("course"))
	core.state = {"session":"retired","phase":"idle","ready":true}
	check("later invocation cannot reuse an earlier session",false,native.native_actor_current("course","spawn","npc"))
	core.state.session = "course"; native._published = core.identity.duplicate()
	npc._actors.clear(); check("removed actor directory link rejects",false,native.native_actor_current("course","spawn","npc"))
	var assembly := RayAssembly.new(); root.add_child(assembly)
	assembly._live = Node3D.new(); assembly.add_child(assembly._live)
	var body := StaticBody3D.new(); assembly._live.add_child(body)
	var collision := CollisionShape3D.new(); var box := BoxShape3D.new(); box.size = Vector3(2,0.2,2); collision.shape = box
	collision.set_meta("scoped_record","placed/record"); body.add_child(collision)
	await physics_frame; await physics_frame
	var from := Vector3(0,1,0); var to := Vector3(0,-1,0)
	var narrow := assembly.geometry_ray({},from,to)
	check("current collision-only ray hits actual physics",true,narrow.get("found",false))
	check("stock pure ray skips a detached broad layout packet",0,assembly.broad_reads)
	assembly.combined = false
	var ordinary := assembly.geometry_ray({},from,to)
	check("custom individual readiness dispatch is preserved",1,assembly.broad_reads)
	check("physical hit identity/point/normal/ticket stay exact",ordinary,narrow)
	assembly.reject = true
	check("custom readiness rejection still blocks ray",false,assembly.geometry_ray({},from,to).ok)
	assembly.reject = false; assembly.combined = true; assembly.broad_reads = 0
	var environment := ScopedEnvironment.new(); assembly._environment = environment
	var frame: String = preload("res://scripts/data/layout_geometry_frame.gd").FRAME
	var context := assembly.spatial_context({},frame,Vector3.ZERO)
	check("stock spatial point uses a current narrow fence",true,context.ok)
	check("spatial point avoids detached layout/readiness packet",0,assembly.broad_reads)
	assembly.combined = false
	check("spatial point result and version metadata remain exact",context,assembly.spatial_context({},frame,Vector3.ZERO))
	check("custom spatial readiness remains dispatched",1,assembly.broad_reads)
	assembly.reject = true
	check("custom spatial readiness rejection remains authoritative",false,assembly.spatial_context({},frame,Vector3.ZERO).ok)
	assembly.reject = false; assembly.combined = true
	var mechanisms := preload("res://scripts/loc/mechanisms.gd").new(); mechanisms.assembly = assembly
	assembly.view.activation_session = "course"; assembly._committed.activation_session = "course"
	assembly.broad_reads = 0
	check("mechanism activation scope uses the current LOC view","course",mechanisms.scope())
	check("stock scope avoids a detached readiness packet",0,assembly.broad_reads)
	assembly.combined = false
	check("ordinary and prepared activation scope agree","course",mechanisms.scope())
	check("custom activation readiness stays dispatched",1,assembly.broad_reads)
	assembly.reject = true
	check("custom activation rejection cannot publish a scope","",mechanisms.scope())
	assembly.reject = false; assembly.combined = true
	assembly.view.erase("activation_session")
	check("prepared geometry has no live mechanism scope","",mechanisms.scope())
	assembly.view.activation_session = "replacement"
	check("next scope query observes a replacement activation","replacement",mechanisms.scope())
	environment.callback = func(): assembly.view.clear()
	check("query callback retiring geometry cannot publish stale context",false,assembly.spatial_context({},frame,Vector3.ZERO).ok)
	check("retired geometry cannot reuse a mechanism scope","",mechanisms.scope())
	environment.callback = Callable()
	mechanisms.free()
	assembly.combined = true; assembly.view.clear()
	check("retired geometry cannot reuse a prior point proof",false,assembly.geometry_ray({},from,to).ok)
	assembly.free()
	print(JSON.stringify({"suite":"npc-query-scope","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
