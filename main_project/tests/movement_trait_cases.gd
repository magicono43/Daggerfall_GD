extends SceneTree
## Real CHAR, registry lookup and motion bridge, controlled published entries.
const Registry = preload("res://scripts/data/definition_registry.gd")
class CustomRegistry extends Registry:
	var calls := 0
	func query(domain: String, path: String, id: String) -> Dictionary:
		calls += 1
		return super.query(domain,path,id)
class DryPlacement extends Node3D:
	var assembly: Node
	func snapshot() -> Dictionary: return {"ticket":1}
	func actor_environment(_ticket: int) -> Dictionary: return {"ok":true,"water":"dry"}
var failures := []
var count := 0
func check(label: String, actual: Variant, expected: Variant) -> void:
	count += 1
	if actual != expected: failures.append([label,actual,expected])
func _initialize() -> void:
	var core := preload("res://scripts/session/session_lifecycle.gd").new()
	core._state.session = "local"; core._snapshot_view = {}
	var placement := DryPlacement.new(); placement.assembly = placement; core.placement = placement
	var a: RefCounted = core.actors
	var data := Registry.new()
	var flags := {"ability_spell_points":2}
	var career := {"value":{"kind":"class","data":{"flags":flags,"hit_points_per_level":8,"skills":{"primary":[0],"major":[1],"minor":[2]}}}}
	data._active = {"ticket":1,"resources":{"actor.inputs:catalog":{"records":{"class-00":career}}}}
	a.definitions = data
	a._policy = {"value":{"multipliers":{"0":{"numerator":1,"denominator":1}}}}
	var record := {"session":"local","actor":"hero","revision":1,"content":1,"career":"class-00","required_sources":{},"choices":{"custom_career":{}},"identity":{"race":"argonian"},"current":{"fatigue":80}}
	a._actors.hero = {"record":record}
	var context := {"session":"local","actor":"hero"}
	var motion := preload("res://scripts/session/native_local_motion.gd").new(core,a)
	motion.scope = "local"; motion.actor = "hero"
	var first := motion.ground_traits(context)
	check("resolved stock",first,{"ok":true,"revision":1,"athleticism":true,"improved_athleticism":false,"argonian":true})
	if first.ok:
		var read: RefCounted = a.runtime_read("local","hero")
		var prepared: Dictionary = read._movement_traits
		check("prepared immutable",prepared.is_read_only(),true)
		first.athleticism = false
		record.revision += 1; record.current.fatigue -= 1
		check("detached live revision",a.native_ground_traits("local","hero").revision,2)
		check("athleticism unchanged",motion.ground_traits(context).athleticism,true)
		check("air narrow revision",motion.air_traits(context).revision,1)
		check("dry climbing",motion.climbing_traits(context).khajiit,false)
		check("same preparation",is_same(prepared,read._movement_traits),true)
		core.timed_effects._states.hero = {"fall":{"order":1,"model":{"action":"slow-fall","stacking":"all","traversal":{"speed":4.0}}}}
		var air := motion.air_traits(context)
		check("live traversal",[air.revision,air.slow_fall,air.slow_fall_speed],[2,true,4.0])
		core.timed_effects._states.clear()
		record.required_sources = {"unsupported":{}}
		check("unsupported even warm",motion.ground_traits(context).ok,false)
		record.required_sources.clear()
		data._active.ticket = 2
		check("obsolete definitions",motion.air_traits(context).ok,false)
		var other := Registry.new(); other._active = data._active.duplicate(true); other._active.ticket = 1
		other._active.resources["actor.inputs:catalog"].records["class-00"].value.data.flags.ability_spell_points = 0
		a.definitions = other
		check("different publication same ticket",motion.ground_traits(context).athleticism,false)
		var custom := CustomRegistry.new(); custom._active = data._active; custom._active.ticket = 1
		a.definitions = custom
		motion.ground_traits(context); motion.air_traits(context)
		check("custom dispatch",custom.calls,2)
		a.definitions = other
		record = record.duplicate(true); record.identity.race = "khajiit"
		record.choices.custom_career = {"traits":["athleticism"]}
		a._actors.hero = {"record":record}
		check("custom career",motion.ground_traits(context).athleticism,true)
		check("replacement race",motion.climbing_traits(context).khajiit,true)
		check("old preparation retired",read._movement_traits,{})
		record = record.duplicate(true); record.choices.custom_career = {"traits":[]}
		a._actors.hero = {"record":record}
		check("removed custom trait",motion.ground_traits(context).athleticism,false)
		record = record.duplicate(true); record.choices.custom_career = {}; record.career = "missing"
		a._actors.hero = {"record":record}
		check("unknown class rejected",motion.ground_traits(context).ok,false)
		check("rejection not prepared",a.runtime_read("local","hero")._movement_traits,{})
		a.retire_scope("local")
		check("retired",motion.ground_traits(context).ok,false)
		check("released",a._runtime_reads,{})
	core.placement = null; placement.free(); core.dispose()
	print(JSON.stringify({"checks":count,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
