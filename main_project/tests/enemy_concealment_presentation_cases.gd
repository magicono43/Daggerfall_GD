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
	var timing := {"active":false}
	func presentation(_scope: String, _actor: String) -> Dictionary: return timing
class Casting extends RefCounted:
	var timing := {"visible":false}
	var callback: Callable
	func presentation(_actor: String) -> Dictionary:
		if callback.is_valid(): callback.call()
		return timing
class Tactics extends RefCounted:
	var timing := {"active":false}
	func bow_presentation(_scope: String, _actor: String) -> Dictionary: return timing
class Preferences extends RefCounted:
	const BLOOD = "blood"
	var blood := true
	func value(_setting: String) -> bool: return blood
class Core extends RefCounted:
	signal state_changed(previous: Dictionary, current: Dictionary, reason: String)
	var timed_effects := {"utility":Utility.new()}
	var combat := Combat.new()
	var casting: RefCounted = Casting.new()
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
	var overlay := MeshInstance3D.new(); overlay.mesh = CapsuleMesh.new(); actor.add_child(overlay)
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
	var instance: Dictionary = visuals.instances.enemy
	var profile: Dictionary = instance.profile
	var states: Dictionary = profile.value.states
	profile.images.other = {"texture":texture,"pivot":Vector2(0.25,0.75),"size":Vector2(3,1)}
	profile.value.scale = 1.5
	states.move = states.idle.duplicate(true)
	for sequence in states.move.directions:
		sequence.images = ["other"]
		sequence.mirror = true
	instance.state = "move"; visuals.render()
	check("shared texture, new dimensions, scaled mirrored pivot",[texture,true,0.1875,Vector3(3,1,1),Vector2(-2,2)],[sprite.texture,sprite.flip_h,sprite.pixel_size,sprite.scale,sprite.offset])
	states.hurt = states.move.duplicate(true)
	for sequence in states.hurt.directions: sequence.mirror = false
	instance.cue = "hurt"; visuals.render()
	check("same image and sector but hurt reverses mirror and pivot",[false,Vector2(2,2)],[sprite.flip_h,sprite.offset])
	var prefs := Preferences.new(); visuals.preferences = prefs; prefs.blood = false
	visuals.render()
	check("Blood Off uses the moving mirror immediately",[true,Vector2(-2,2)],[sprite.flip_h,sprite.offset])
	instance.cue = ""
	var pose: Dictionary = visuals.poses.enemy
	for sector in 8:
		for side in [-1,0,1]:
			camera.position = pose.position+Vector3.FORWARD.rotated(Vector3.UP,(sector+0.5+side*0.0001)*PI/4)*5
			visuals.render()
			check("positive half-sector tie %s/%s"%[sector,side],(sector+int(side >= 0))%8,instance.direction)
	camera.position = pose.position+Vector3.LEFT*5
	states.move.directions[2].images = ["other","image","image"]
	instance.phase = 0.5; visuals.render()
	check("stationary unequal left sequence",[2,"image"],[instance.direction,instance.image])
	pose.forward = Vector3.LEFT; visuals.render()
	check("stationary turn selects shorter front sequence",[0,"other"],[instance.direction,instance.image])
	visuals.collision_overlay = true; pose.shape = {"height":1.5,"radius":0.25}; visuals.render()
	check("new sole and overlay at rest",[Vector3(0,0.25,0),true,0.25,1.5,0.75],[actor.global_position,overlay.visible,overlay.mesh.radius,overlay.mesh.height,overlay.position.y])
	visuals.position.y = 1; visuals.collision_overlay = false; visuals.render()
	check("parent shift preserves global sole and hides capsule",[Vector3(0,0.25,0),false],[actor.global_position,overlay.visible])
	for state in ["attack","cast","bow"]:
		states[state] = states.move.duplicate(true)
		states[state].directions[0] = {"images":["image","other","image"],"strike":1,"mirror":state == "cast"}
	var timing := {"active":true,"elapsed_ns":99,"windup_ns":100,"recovery_ns":80}
	core.combat.timing = timing; visuals.render()
	check("last ns of attack windup","image",instance.image)
	timing.elapsed_ns = 100; visuals.render()
	check("attack at strike","other",instance.image)
	core.casting.timing = {"visible":true,"cast":timing.duplicate()}; visuals.render()
	check("custom cast supersedes melee",["other",true],[instance.image,sprite.flip_h])
	core.enemy_spells.timing = timing.duplicate(); core.enemy_spells.timing.elapsed_ns = 140
	instance.cue = "hurt"; visuals.render()
	check("Blood Off retains bow recovery over cast",["image",false],[instance.image,sprite.flip_h])
	prefs.blood = true; visuals.render()
	check("hurt supersedes bow",["other",false],[instance.image,sprite.flip_h])
	instance.cue = "death"; visuals.render()
	check("omitted death hides art",false,actor.visible)
	instance.cue = ""; visuals.render()
	check("current living frame on reveal",[true,"image"],[actor.visible,instance.image])
	var owner := preload("res://scripts/magic/casting.gd").new(core)
	owner._scope = "course"
	check("inactive cast has no sprite timeline",{},owner.sprite_timing("course","enemy"))
	owner._casts.enemy = timing.merged({"id":"held","phase":"windup","selection":{"settings":{"element":"fire"}}})
	owner._policy.hands = {"fire":{"sequence":["hand"]}}
	var projected := owner.sprite_timing("course","enemy")
	check("stock sprite and hands agree on timing",owner.presentation("enemy").cast,projected)
	check("first-person policy still available",{"sequence":["hand"]},owner.presentation("enemy").policy)
	projected.elapsed_ns = 0
	check("sprite timing is detached",100,owner.sprite_timing("course","enemy").elapsed_ns)
	check("foreign cast scope rejected",{},owner.sprite_timing("another","enemy"))
	core.enemy_spells.timing = {"active":false}
	var custom := core.casting
	core.casting = owner
	visuals.render()
	check("stock cast uses the marker frame and its own mirror",["other",true],[instance.image,sprite.flip_h])
	core.casting = custom
	core.casting.timing = {"visible":false}
	core.casting.callback = visuals.retry
	visuals.render()
	check("retry from custom projection invalidates this draw",true,sprite.flip_h)
	core.casting.callback = Callable()
	visuals.render()
	check("next valid draw uses current melee",false,sprite.flip_h)
	var timed := preload("res://scripts/magic/timed_effects.gd").new(core)
	core.timed_effects.utility = timed.utility
	timed._states.enemy = {}
	visuals.render()
	check("empty stock utility restores opacity",[true,1.0],[actor.visible,sprite.modulate.a])
	timed._states.enemy["hide"] = {"order":1,"model":{"action":"invisibility","stacking":"independent"}}
	timed._states.enemy["fade"] = {"order":2,"model":{"action":"chameleon","stacking":"independent"}}
	visuals.render()
	check("loaded stock utility reads current effects",[false,Color(0.7,0.3,0.9,0.3)],[actor.visible,sprite.modulate])
	timed._states.enemy.erase("hide")
	visuals.render()
	check("live stock utility reveals remaining Chameleon",[true,Color(0.7,0.3,0.9,0.3)],[actor.visible,sprite.modulate])
	timed._states.erase("enemy")
	visuals.render()
	check("missing stock effect entry clears Chameleon",[true,1.0],[actor.visible,sprite.modulate.a])
	world.free()
	print(JSON.stringify({"suite":"enemy-concealment-presentation","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
