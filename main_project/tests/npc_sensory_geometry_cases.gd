extends SceneTree
var checks := 0
var failures := []
class Space extends Node:
	var visual := true
	var valid := true
	var calls := [0,0]
	func sensory_path(_ticket: Dictionary, _a: Vector3, _b: Vector3, _skip: Array[RID], acoustic: bool, opportunity := true) -> Dictionary:
		calls[int(acoustic)] += 1
		return {"ok":valid,"clear":opportunity and (acoustic or visual)}
class Core extends RefCounted:
	var enemies := {"placement":{"assembly":null}}
class Sense extends "res://scripts/npc/sensing.gd":
	func _actor(_actor_id: String) -> Dictionary: return {"ok":true,"layout_ticket":{"id":1}}
	func _pose(actor: String, _ticket: Dictionary) -> Dictionary:
		var point := Vector3.ZERO if actor == "observer" else Vector3(5,0,0)
		return {"ok":true,"position":point,"eye":point+Vector3.UP,"forward":Vector3.RIGHT,"rid":RID()}
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func _init() -> void:
	var core := Core.new(); var space := Space.new(); core.enemies.placement.assembly = space
	var s := Sense.new(core)
	s._profiles.observer = {"sight_range":10.0,"full_cone_degrees":180.0,"stealth_range":10.0,"hearing_range":10.0}
	var observed := s._geometry("observer","player",true)
	check("visible current target remains visible",true,observed.ok and observed.visible)
	check("unused hearing requires no second LOC read",[1,0],space.calls)
	space.visual = false; space.calls = [0,0]
	observed = s._geometry("observer","player",true)
	check("occluded target can still be heard",true,observed.ok and not observed.visible and observed.acoustic)
	check("hearing is checked continuously when sight fails",[1,1],space.calls)
	space.visual = true; space.calls = [0,0]
	observed = s._geometry("observer","player",false)
	check("raw geometry retains both actual channels",true,observed.visible and observed.acoustic)
	check("raw geometry samples both channels",[1,1],space.calls)
	space.valid = false
	check("missing geometry cannot supply a clue",false,s._geometry("observer","player",true).ok)
	space.free()
	print(JSON.stringify({"suite":"npc-sensory-geometry","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
