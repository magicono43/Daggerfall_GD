extends SceneTree
## Compare production AV binding/advance with unconditional scheduler evaluation.
const Schedule = preload("res://scripts/av/enemy_audio_schedule.gd")
class Providers extends RefCounted:
	var combat: RefCounted
	var sensing: RefCounted
	var calls := []
	var calendar: RefCounted
	var gates: RefCounted
	var paused := false
	var invalidate: Callable
	func ordinary_interval_settled(_packet: Dictionary) -> bool: return true
	func calendar_interval_current(_packet: Dictionary) -> bool: return not paused
	func simulation() -> bool: return not paused
	func snapshot() -> Dictionary: return {"ready":true}
	func presentation(_scope: String, _actor: String) -> Dictionary:
		calls.append("attack")
		if invalidate.is_valid(): invalidate.call()
		return {"active":true,"id":"bound"}
	func presentation_target(_scope: String, _actor: String) -> String:
		calls.append("target")
		return "player"
class View extends "res://scripts/av/enemy_visuals.gd":
	func synchronize(_packet: Dictionary = {}) -> void: pass
	func _poses() -> Dictionary: return {"enemy":{"ok":true,"position":Vector3.ZERO,"shape":{"height":1}}}
class Output extends Node:
	var camera := Camera3D.new()
	var reads := 0
	var listener: Camera3D:
		get:
			reads += 1
			return camera
	var cues := []
	var stops := 0
	func stop_source(_source: String) -> void: stops += 1
	func play_enemy(_scope: String, source: String, _clip: Variant, _profile: String, _point: Vector3) -> void:
		cues.append(source.get_slice(":",2))
class Preferences extends RefCounted:
	const VOICES := "voices"
	var enabled := true
	func value(_key: String) -> bool: return enabled
var count := 0
var failures := []
func check(label: String, actual: Variant, expected: Variant) -> void:
	count += 1
	if actual != expected: failures.append([label,actual,expected])
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var view := View.new()
	var output := Output.new(); root.add_child(output); output.add_child(output.camera)
	var prefs := Preferences.new()
	var core := Providers.new(); var hooks := Providers.new()
	core.calendar = hooks; core.gates = hooks
	core.combat = preload("res://scripts/combat/enemy_attacks.gd").new(core)
	core.sensing = hooks
	core.combat._scope = "local"
	view.core = core; view.playback = output; view.preferences = prefs; view._scope = "local"
	var policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/enemy_audio.json")).entries[0].value.audio
	var animation := {"directions":[{"images":[1]}],"fps":1}
	var instance := {"profile":{"value":{"audio":policy,"states":{"idle":animation,"move":animation}}},"last_sole":Vector3.ZERO,"cue":"","state":"idle","phase":0.0}
	view.instances.enemy = instance
	var rng := RandomNumberGenerator.new(); rng.seed = 135
	view._audio_rng.seed = rng.seed
	var attack := {"id":"bound","cancelled":false,"phase":"windup"}
	core.combat._states.enemy = {"attack":attack}
	view._bind_audio("enemy",instance)
	var reference := Schedule.initial(policy,rng,"","bound")
	var packet := {"interval":1,"elapsed_ns":1}
	core.paused = true; view.advance(packet); core.paused = false
	check("paused",instance.audio.remaining_ns,reference.remaining_ns)
	view.advance(packet); view.advance(packet)
	Schedule.advance(policy,reference,1,false,false,"","bound",rng)
	check("repeat ignored",instance.audio.remaining_ns,reference.remaining_ns)
	check("not due skips listener",output.reads,0)
	check("silent hydration",output.cues,[])
	for index in 32:
		var near := index%4 != 0
		var ns := 10000000000 if not near else 1000000
		var id := str(index>>1)
		attack.id = id
		prefs.enabled = index%5 != 0
		output.camera.global_position = Vector3.ZERO if near else Vector3.RIGHT*float(policy.attract.radius_metres)
		output.cues.clear()
		var expected := Schedule.advance(policy,reference,ns,near,false,"",id,rng)
		view._advance_audio("enemy",instance,{"position":Vector3.ZERO},false,ns)
		var actual: Dictionary = instance.audio.duplicate(); actual.erase("needs")
		check("cue/state/RNG "+str(index),[output.cues,actual,view._audio_rng.state],[expected if prefs.enabled else [],reference,rng.state])
	check("only due listener checks",output.reads,32)
	check("no target for attract",hooks.calls,[])
	check("off stops all three sources",output.stops,21)
	prefs.enabled = true
	output.camera.global_position = Vector3.RIGHT*100.0
	output.cues.clear()
	for ns: int in [10000000000,1]:
		Schedule.advance(policy,reference,ns,false,false,"",attack.id,rng)
		view._advance_audio("enemy",instance,{"position":Vector3.ZERO},false,ns)
		check("expired distant, same attack "+str(ns),[instance.audio.remaining_ns,output.cues,view._audio_rng.state],[0,[],rng.state])
	attack.cancelled = true
	var entering := Schedule.advance(policy,reference,1,true,false,"","",rng)
	view._advance_audio("enemy",instance,{"position":output.camera.global_position},false,1)
	check("enter with cancelled attack",[instance.audio.attack,output.cues,view._audio_rng.state],["",entering,rng.state])
	check("stale scope has no attack",core.combat.presentation_attack_id("old","enemy"),"")
	policy.attack_chance.numerator = 0
	core.combat._states.enemy.attack = {"unreadable":true}
	view._bind_audio("enemy",instance)
	view._advance_audio("enemy",instance,{},false,1)
	check("zero chance skips COMBAT",instance.audio.attack,"")
	policy.erase("attract"); policy.bark = -1; policy.attack = -1
	core.combat = hooks
	view._bind_audio("enemy",instance)
	view._advance_audio("enemy",instance,{},false,1)
	check("custom order despite silent edges",hooks.calls,["attack","target","target","attack"])
	policy.bark = 11; policy.attack = 12; policy.erase("attack_chance")
	output.cues.clear()
	view._bind_audio("enemy",instance)
	view._advance_audio("enemy",instance,{},false,1)
	check("legacy replacement seeds both cursors",output.cues,[])
	instance.audio.remaining_ns = 0
	instance.audio.target = ""; instance.audio.attack = ""
	view._advance_audio("enemy",instance,{"position":Vector3.ZERO},true,1)
	check("legacy order and omitted chance default",output.cues,["bark","move","attack"])
	output.cues.clear()
	hooks.invalidate = func(): view._silence_defeated({"session":"local","actor":"enemy"})
	view._advance_audio("enemy",instance,{},true,10000000000)
	check("defeat during read cancels dispatch",[instance.has("audio"),output.cues],[false,[]])
	view._bind_audio("enemy",instance)
	check("defeat during binding",instance.has("audio"),false)
	view.instances.clear(); view.free(); output.free()
	print(JSON.stringify({"checks":count,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
