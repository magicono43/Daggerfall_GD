extends SceneTree
## Counterfactual fixture must keep real forced work and leave residency intact.
var checks := 0
var failures := []
class Required extends RefCounted:
	var actors := []
	func required_updates() -> Array: return actors.duplicate()
class Core extends RefCounted:
	var movement := Required.new()
	var combat := Required.new()
	var enemy_spells := Required.new()
class Sense extends RefCounted:
	var _last_packet := {"interval":1}
	var _tracks := {}
func _init() -> void: call_deferred("run")
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func run() -> void:
	var course := preload("res://tests/ph_pursuit_crowd_cases.gd")
	check("default rate preserves production",60,course.diagnostic_physics_rate({},60))
	check("default does not force a different authored rate",90,course.diagnostic_physics_rate({},90))
	check("explicit normal comparison retains sixty",60,course.diagnostic_physics_rate({"diagnostic_physics_hz":60},60))
	check("DFU-rate diagnostic accepts JSON numeric input",50,course.diagnostic_physics_rate({"diagnostic_physics_hz":50.0},60))
	for invalid: Variant in ["50",50.5,47,true]:
		check("unsupported rate rejects "+str(invalid),-1,course.diagnostic_physics_rate({"diagnostic_physics_hz":invalid},60))
	var core := Core.new(); var sense := Sense.new()
	var control = preload("res://tests/ph_pursuit_crowd_cases.gd").PursuerControl.new(core,sense)
	control._scope = "scope"; control._enabled = true; control._packet = sense._last_packet.duplicate()
	control._residents = ["focus","near","wake","pursuit","motion","melee","tactics"]
	control._scheduled = ["focus","near"]
	var residents: Array = control._residents.duplicate()
	check("default empty focus keeps the ordinary schedule",["focus","near"],control.scheduled("scope",sense._last_packet))
	control.focus = {"focus":true}
	check("control filters only nonfocused idle work",["focus"],control.scheduled("scope",sense._last_packet))
	check("control never removes resident identities",residents,control._residents)
	control.wake("wake")
	check("pending sensory wake survives the filter",["focus","wake"],control.scheduled("scope",sense._last_packet))
	control.observed(["wake"])
	sense._tracks.pursuit = {"player":{"remaining":1,"destination":{"position":Vector3.ZERO}}}
	check("current nonfocused pursuit is forced",["focus","pursuit"],control.scheduled("scope",sense._last_packet))
	sense._tracks.clear(); core.movement.actors = ["motion"]
	check("unfinished physical work is forced",["focus","motion"],control.scheduled("scope",sense._last_packet))
	core.movement.actors.clear(); core.combat.actors = ["melee"]
	check("unfinished combat work is forced",["focus","melee"],control.scheduled("scope",sense._last_packet))
	core.combat.actors.clear(); core.enemy_spells.actors = ["tactics"]
	check("unfinished tactical work is forced",["focus","tactics"],control.scheduled("scope",sense._last_packet))
	core.enemy_spells.actors.clear()
	check("fulfilled obligations stop forcing updates",["focus"],control.scheduled("scope",sense._last_packet))
	check("ordinary prepared schedule is not mutated",["focus","near"],control._scheduled)
	control.retire()
	check("fixture scope retirement releases focused identities",{},control.focus)
	check("base scope retirement remains intact",["",[]],[control._scope,control._residents])
	print(JSON.stringify({"suite":"ph-ai-cost-control","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
