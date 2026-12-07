extends SceneTree
## Current CORE views, immutable decorative timing, and fresh target activation.
const Core = preload("res://scripts/session/session_lifecycle.gd")
const Billboards = preload("res://scripts/av/world_billboards.gd")
var checks := 0
var failures := []
class Activation extends Node:
	var active := true
	func activation_current(_ticket: Dictionary) -> bool: return active
	func readiness(_ticket: Dictionary) -> Dictionary: return {"ok":true,"activated":active}
class LegacyActivation extends Node:
	var active := true
	func readiness(_ticket: Dictionary) -> Dictionary: return {"ok":true,"activated":active}
func _init() -> void: call_deferred("run")
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func run() -> void:
	var core := Core.new()
	var first: Dictionary = core.snapshot()
	check("CORE projection is immutable",true,first.is_read_only())
	check("unchanged snapshot agrees with owner",core._state,core.snapshot())
	core._commit({"session":"current","ready":true,"status":"alive"},"test publication")
	var live: Dictionary = core.snapshot()
	check("old view remains detached after publication","",first.session)
	check("new view matches actual current identity",true,core.session_matches(live.session))
	check("foreign identity is rejected",false,core.session_matches("foreign"))
	var observed := []
	var observe := func(previous: Dictionary, current: Dictionary, _reason: String):
		observed.append(previous.ready and not current.ready and not core.snapshot().ready)
	core.state_changed.connect(observe)
	core._commit({"ready":false},"test covered transition")
	check("callback sees newly published state",[true],observed)
	core.state_changed.disconnect(observe)
	check("prior consumer retains prior readiness",true,live.ready)
	var held: Dictionary = core.snapshot()
	core._commit({},"no change")
	check("no-op commit preserves value and version",held,core.snapshot())
	core._commit({"session":"","status":"absent"},"test retirement")
	check("retired identity is rejected immediately",false,core.session_matches("current"))
	check("retirement releases current cached identity","",core.snapshot().session)
	core._commit({"session":"grant-course","ready":true},"grant fixture")
	var requester := RefCounted.new()
	var service := {"provider":requester,"owner":"NPC","lifetime":"session","ready":true,"enemy_contexts":{"dungeon":["alpha","zeta"]}}
	check("current slot grants bind",true,core._bind_enemy_requesters([service]).ok)
	check("indexed grant admits last declared slot",true,core.enemy_requester_current(requester,"grant-course","dungeon","zeta"))
	check("indexed grant rejects undeclared slot",false,core.enemy_requester_current(requester,"grant-course","dungeon","other"))
	service.enemy_contexts.dungeon.append("later")
	check("source declaration cannot mutate bound grants",false,core.enemy_requester_current(requester,"grant-course","dungeon","later"))
	var bad := service.duplicate(true); bad.enemy_contexts.dungeon = ["alpha","alpha"]
	check("duplicate grant rejects publication",false,core._bind_enemy_requesters([bad]).ok)
	check("failed publication retains current grants",true,core.enemy_requester_current(requester,"grant-course","dungeon","zeta"))
	check("foreign grant scope rejects",false,core.enemy_requester_current(requester,"foreign","dungeon","zeta"))
	core._bind_enemy_requesters([])
	check("retirement releases grants",false,core.enemy_requester_current(requester,"grant-course","dungeon","zeta"))
	core.dispose(); observe = Callable(); core = null
	var cases := 0; var equal := true
	for durations: Array in [[0.1,0.2,0.3],[1.0/12.0,1.0/12.0,1.0/12.0],[0.001,10.0,0.05]]:
		for phase: String in ["independent","synchronized"]:
			for id: String in ["flat-a","flat-b","placement-00005/record-00114"]:
				for static_frame: int in [-1,0,2]:
					var value := {"durations":durations,"frames":[{}, {}, {}],"phase":phase,"static_frame":static_frame}
					var clock := Billboards.frame_clock(value,id,"profile")
					for seconds: float in [-100.0,-0.1,0.0,0.001,0.05,0.1,0.3,0.599999999999,0.6,100.0,100000.0]:
						cases += 1
						if Billboards.clock_frame(clock,seconds) != Billboards.frame(value,seconds,id,"profile"): equal = false
	check("prepared timing matches original static/loop/phase/boundaries",true,equal)
	check("timing comparison covers every selected combination",594,cases)
	var targets := preload("res://scripts/move/interaction_targets.gd").new()
	var activation := Activation.new(); var legacy := LegacyActivation.new()
	check("narrow target activation uses current owner",true,targets._activated(activation,{}))
	activation.active = false
	check("activation changes observed without frame cache",false,targets._activated(activation,{}))
	check("legacy activation provider remains supported",true,targets._activated(legacy,{}))
	legacy.active = false
	check("legacy changes observed without frame cache",false,targets._activated(legacy,{}))
	activation.free(); legacy.free(); targets.free()
	print(JSON.stringify({"suite":"frame-pipeline","ok":failures.is_empty(),"checks":checks,"failures":failures,"timing_comparisons":cases}))
	quit(0 if failures.is_empty() else 1)
