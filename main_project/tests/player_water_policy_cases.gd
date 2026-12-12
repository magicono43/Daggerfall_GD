extends SceneTree
## Real DATA point-query owner; controlled current LOC water columns. This does
## not certify publication, authored pools or swimming collision by itself.
const Placement = preload("res://scripts/move/placement_authority.gd")
var checks := 0
var failures := []
class LegacyPlacement extends Placement:
	func prepared_player_queries() -> bool: return false
class Core extends RefCounted:
	var actors := {"definitions":null}
	var timed_effects := Timed.new()
class Timed extends RefCounted:
	var _states := {}
class Ground extends RefCounted:
	var core: RefCounted
	var placement: Node
	var actor := "player"
class Layouts extends RefCounted:
	var reads := 0
	var classic: RefCounted = preload("res://scripts/data/classic_access.gd").new():
		get:
			reads += 1
			return classic
class Geometry extends Node3D:
	var wet := false
	var surface := 1.2
	var reads := 0
	func prepared_actor_queries() -> bool: return true
	func spatial_context(_ticket: Dictionary, _frame: String, position: Vector3, _excluded: Array[RID]) -> Dictionary:
		reads += 1
		return {"ok":true,"water":{"id":"column","pool":"pool","surface":surface} if wet and position.y < surface else {}}
	func geometry_ray(_ticket: Dictionary, _from: Vector3, _to: Vector3, _excluded: Array[RID]) -> Dictionary: return {"ok":true,"found":false}
class DynamicDefinitions extends RefCounted:
	var records := {}
	var reject := false
	var reads := 0
	func content_ticket() -> int: return 2
	func query(domain: String, _path: String, _id: String) -> Dictionary:
		reads += 1
		return {"ok":false,"kind":"controlled-rejection"} if reject else {"ok":true,"record":{"value":records[domain].duplicate(true)}}
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func definitions() -> RefCounted:
	var registry := preload("res://scripts/data/definition_registry.gd").new()
	var resources := {}
	for name: String in ["ground","traversal"]:
		var value: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/move/"+name+".json")).entries[0].value
		resources["move."+name+":policy"] = {"records":{"player":{"value":value}}}
	registry._active = {"ticket":1,"resources":resources}
	return registry
func _init() -> void: call_deferred("run")

func water_points(body: Node3D, legacy: Node3D) -> void:
	# Actual LOC, MOVE and environment, with controlled activation and volumes.
	var original: Node = body.assembly
	var ticket: Dictionary = body._state.ticket
	var loc := preload("res://scripts/loc/dungeon_assembly.gd").new()
	var session := preload("res://scripts/session/session_lifecycle.gd").new()
	session._state.session = "course"; session._state.status = "alive"
	var layouts := Layouts.new(); layouts.classic._active = {"course":true}
	loc.registry = body.core.actors.definitions; loc.core = session; loc.layouts = layouts
	var active := {"request":{"content_ticket":1,"core_ticket":{}}}
	loc._committed = {"activation_session":"course","ticket":active,"geometry_version":"test","context_version":"test"}
	var environment := preload("res://scripts/loc/dungeon_environment.gd").new()
	loc._environment = environment
	root.add_child(loc)
	body.assembly = loc; legacy.assembly = loc; body._state.ticket = active
	var clear := func(_a: Vector3,_b: Vector3): return {"ok":true,"found":false}
	var ready: bool = environment.prepare({"water":[],"areas":[]}).ok and environment.qualify(clear).ok
	check("empty water set qualified",true,ready)
	if ready:
		layouts.reads = 0
		var full: Dictionary = legacy.traversal_water_context()
		check("full dry feet and eye fence before and after",4,layouts.reads)
		layouts.reads = 0
		var narrow: Dictionary = body.traversal_water_context()
		check("one live fence per dry point",2,layouts.reads)
		check("dry projections match",full,narrow)
		check("dry projection ready",true,narrow.ok)
		var wet := {"id":"volume","pool":"pool","bounds":[[-1,-4,-1],[1,3,1]],"surface":2.5,"priority":1,"source":{}}
		ready = environment.prepare({"water":[wet],"areas":[]}).ok
		check("changed unqualified volumes reject",false,body.traversal_water_context().ok)
		ready = ready and environment.qualify(clear).ok
		check("replacement wet volume qualified",true,ready)
		if ready:
			var changed: Dictionary = body.traversal_water_context()
			check("same-ticket water is live",true,changed.get("submerged",false))
			check("wet geometry uses full column checks",legacy.traversal_water_context(),changed)
		body._state.ticket = {}
		check("retired ticket rejects",false,body.traversal_water_context().ok)
	body._state.ticket = ticket; body.assembly = original; legacy.assembly = original
	loc.free(); session.dispose()

func run() -> void:
	var core := Core.new(); var registry := definitions(); core.actors.definitions = registry
	var geometry := Geometry.new(); root.add_child(geometry)
	var body := Placement.new(); root.add_child(body); body.core = core; body.assembly = geometry
	var actor := CharacterBody3D.new(); body.add_child(actor); actor.position.y = 0.91
	var collider := CollisionShape3D.new(); collider.shape = CapsuleShape3D.new(); collider.shape.radius = 0.3; collider.shape.height = 1.8; actor.add_child(collider)
	body._actor = actor; body._shape = collider; body._actor_scope = "course"
	body._state = {"session":"course","ticket":{},"physical":{"mode":"ground","posture":"standing"}}
	var ordinary := LegacyPlacement.new(); root.add_child(ordinary)
	ordinary.core = core; ordinary.assembly = geometry; ordinary._actor = actor; ordinary._shape = collider; ordinary._actor_scope = "course"; ordinary._state = body._state
	var prepared_ground := Ground.new(); prepared_ground.core = core; prepared_ground.placement = body
	var legacy_ground := Ground.new(); legacy_ground.core = core; legacy_ground.placement = ordinary
	var specialist := preload("res://scripts/move/traversal_motor.gd").new(prepared_ground)
	var legacy_specialist := preload("res://scripts/move/traversal_motor.gd").new(legacy_ground)
	for wet: bool in [false,true]:
		geometry.wet = wet
		for posture: String in ["standing","crouched"]:
			for mode: String in ["ground","swimming"]:
				body._state.physical = {"mode":mode,"posture":posture}
				check(str([wet,posture,mode])+" remains exact",ordinary.traversal_water_context(),body.traversal_water_context())
				check(str([wet,posture,mode])+" specialist policy/mode remains exact",legacy_specialist.inspect(),specialist.inspect())
	body._state.physical = {"mode":"ground","posture":"standing"}; geometry.wet = false
	water_points(body,ordinary)
	var read := body.traversal_water_context(); read.policy.entry_depth = 99
	check("returned policy cannot modify owned cached DATA",0.8,body.traversal_water_context().policy.entry_depth)
	var inspected := specialist.inspect(); inspected.policy.entry_depth = 99
	check("specialist output cannot change cached DATA",0.8,specialist.inspect().policy.entry_depth)
	var before: int = geometry.reads; body.traversal_water_context()
	check("each call still reads both actual physical water points",2,geometry.reads-before)
	geometry.wet = true; geometry.surface = 3.0
	check("changed current water geometry is observed",true,body.traversal_water_context().submerged)
	registry._active.ticket = 2; registry._active.resources["move.traversal:policy"].records.player.value.entry_depth = 4.0
	check("new content replaces the cached policy",false,body.traversal_water_context().swimming)
	check("specialist observes newly published traversal policy",4.0,specialist.inspect().policy.entry_depth)
	var replacement := definitions(); replacement._active.ticket = 2
	replacement._active.resources["move.traversal:policy"].records.player.value.entry_depth = 1.0; core.actors.definitions = replacement
	check("a new DATA owner at the same ticket replaces the cache",true,body.traversal_water_context().swimming)
	check("specialist observes replacement DATA owner",1.0,specialist.inspect().policy.entry_depth)
	var dynamic := DynamicDefinitions.new()
	for name: String in ["move.traversal","move.ground"]: dynamic.records[name] = replacement._active.resources[name+":policy"].records.player.value.duplicate(true)
	core.actors.definitions = dynamic
	check("custom DATA initially supplies its actual policy",true,body.traversal_water_context().swimming)
	dynamic.records["move.traversal"].entry_depth = 4.0; before = dynamic.reads
	check("custom DATA changes at the same ticket stay visible",false,body.traversal_water_context().swimming)
	check("custom DATA retains both individual queries",2,dynamic.reads-before)
	dynamic.records["move.traversal"].entry_depth = 3.0; before = dynamic.reads
	check("specialist retains same-ticket custom DATA changes",3.0,specialist.inspect().policy.entry_depth)
	check("specialist preserves custom point-query dispatch",3,dynamic.reads-before)
	dynamic.reject = true
	check("custom DATA rejection is not hidden by a previous value",false,body.traversal_water_context().ok)
	check("specialist also exposes current custom rejection",false,specialist.inspect().ok)
	core.actors.definitions = replacement; geometry.wet = false
	var microseconds := {"ordinary":0,"prepared":0}
	for path: String in ["ordinary","prepared","prepared","ordinary"]:
		var started := Time.get_ticks_usec()
		for index in 100:
			if path == "ordinary": ordinary.traversal_water_context()
			else: body.traversal_water_context()
		microseconds[path] += Time.get_ticks_usec()-started
	replacement._active.clear()
	check("unpublished DATA cannot reuse a prior definition",false,body.traversal_water_context().ok)
	core.actors.definitions = registry; body.traversal_water_context(); body.retire_scope("course")
	check("actor retirement releases its definition cache",{},body._water_policies)
	ordinary.free(); body.free(); geometry.free()
	print(JSON.stringify({"suite":"player-water-policy","ok":failures.is_empty(),"checks":checks,"failures":failures,"reads_per_path":200,"microseconds":microseconds}))
	quit(0 if failures.is_empty() else 1)
