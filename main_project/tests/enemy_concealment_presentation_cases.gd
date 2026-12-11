extends SceneTree
## Actual render loop/native sprites. Controlled current concealment and poses.
var checks := 0
var failures := []
class Utility extends RefCounted:
	var invisible := false
	var chameleon := false
	var reads := 0
	func concealment(_actor: String) -> Dictionary:
		reads += 1
		return {"invisibility":invisible,"chameleon":chameleon}
class Combat extends RefCounted:
	func presentation(_scope: String, _actor: String) -> Dictionary: return {"active":false}
class Casting extends RefCounted:
	func presentation(_actor: String) -> Dictionary: return {"visible":false}
class Tactics extends RefCounted:
	func bow_presentation(_scope: String, _actor: String) -> Dictionary: return {"active":false}
class Core extends RefCounted:
	var timed_effects := {"utility":Utility.new()}
	var combat := Combat.new()
	var casting := Casting.new()
	var enemy_spells := Tactics.new()
class Visuals extends "res://scripts/av/enemy_visuals.gd":
	var poses := {}
	func _poses() -> Dictionary: return poses
func _init() -> void: call_deferred("run")
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func run() -> void:
	var world := Node3D.new(); root.add_child(world)
	var camera := Camera3D.new(); world.add_child(camera); camera.position = Vector3(0,2,5); camera.current = true
	var visuals := Visuals.new(); world.add_child(visuals); visuals.set_process(false)
	var core := Core.new(); visuals.core = core; visuals._scope = "course"; visuals.measure_process = true
	var actor := Node3D.new(); visuals.add_child(actor)
	var sprite := Sprite3D.new(); actor.add_child(sprite); sprite.modulate = Color(0.2,0.4,0.6,1)
	var overlay := MeshInstance3D.new(); actor.add_child(overlay)
	var directions := []
	for index in 8: directions.append({"images":["image"],"mirror":false})
	var texture := GradientTexture2D.new(); texture.width = 8; texture.height = 8
	visuals.instances.enemy = {"root":actor,"sprite":sprite,"overlay":overlay,"state":"idle","phase":0.0,"cue":"","cue_ns":0,"image":"","direction":-1,"profile":{"value":{"scale":1.0,"death":"omit","states":{"idle":{"fps":1,"directions":directions}}},"images":{"image":{"texture":texture,"size":Vector2(1,2),"pivot":Vector2(0.5,0.5)}}}}
	visuals.poses.enemy = {"ok":true,"position":Vector3(0,1,0),"forward":Vector3.FORWARD,"shape":{"height":2.0,"radius":0.4}}
	await process_frame
	check("actual display camera is current",camera,preload("res://scripts/av/view_camera.gd").resolve(root))
	visuals.render()
	check("ordinary actor is shown with unchanged color",[true,Color(0.2,0.4,0.6,1)],[actor.visible,sprite.modulate])
	check("unchanged alpha submits no native color write",0,visuals.modulation_updates)
	var reads: int = core.timed_effects.utility.reads
	visuals.render(); visuals.render()
	check("each unchanged draw still reads current concealment",2,core.timed_effects.utility.reads-reads)
	check("repeated ordinary draw submits no color update",0,visuals.modulation_updates)
	core.timed_effects.utility.chameleon = true; visuals.render()
	check("new Chameleon updates actual native alpha and preserves RGB",Color(0.2,0.4,0.6,0.3),sprite.modulate)
	check("new alpha is submitted once",1,visuals.modulation_updates)
	visuals.render()
	check("float32 native 0.3 does not cause repeat writes",0,visuals.modulation_updates)
	core.timed_effects.utility.invisible = true; visuals.render()
	check("Invisibility hides the actual node",false,actor.visible)
	check("coexisting Chameleon remains on the hidden sprite",Color(0.2,0.4,0.6,0.3),sprite.modulate)
	core.timed_effects.utility.invisible = false; visuals.render()
	check("removal reveals current Chameleon immediately",[true,Color(0.2,0.4,0.6,0.3)],[actor.visible,sprite.modulate])
	core.timed_effects.utility.chameleon = false; visuals.render()
	check("Chameleon removal restores actual opacity once",[Color(0.2,0.4,0.6,1),1],[sprite.modulate,visuals.modulation_updates])
	sprite.modulate = Color(0.7,0.3,0.9,0.5); visuals.render()
	check("current external RGB is preserved while owned alpha is restored",Color(0.7,0.3,0.9,1),sprite.modulate)
	visuals.poses.enemy.ok = false; visuals.render()
	check("unavailable pose hides native node",false,actor.visible)
	core.timed_effects.utility.chameleon = true; visuals.render()
	check("concealment still updates while pose is unavailable",Color(0.7,0.3,0.9,0.3),sprite.modulate)
	visuals.poses.enemy.ok = true; visuals.enabled = false; visuals.render()
	check("presentation disable remains authoritative",false,actor.visible)
	visuals.enabled = true; visuals.render()
	check("presentation re-enable uses current source immediately",[true,Color(0.7,0.3,0.9,0.3)],[actor.visible,sprite.modulate])
	world.free()
	print(JSON.stringify({"suite":"enemy-concealment-presentation","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
