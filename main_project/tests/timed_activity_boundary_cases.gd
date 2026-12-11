extends SceneTree
## Short TIME/MAGIC boundary reproducer. Real ordinary admission, deadline index
## and before_time; controlled collaborators expose settlement calls/rejection.
var checks := 0
var failures := []
class Gates extends RefCounted:
	var running := true
	func simulation() -> bool: return running
class Boundary extends RefCounted:
	var calls := 0
	var reject := false
	func magic_actor_boundary(_request: Dictionary) -> Dictionary:
		calls += 1
		return {"ok":not reject,"reason":"controlled outstanding MOVE"}
class Conditions extends RefCounted:
	var _states := {}
	var _revision := 1
	var due := 9007199254740991
	var reject := false
	var checks := 0
	var callback: Callable
	func before_time() -> Dictionary:
		checks += 1
		if callback.is_valid(): callback.call()
		return {"ok":not reject}
	func capture_ready() -> bool: return not reject
	func next_due(_packet: Dictionary) -> int: return due
class Objects extends RefCounted:
	func capture_ready() -> bool: return true
	func next_due() -> int: return 9007199254740991
class Core extends RefCounted:
	var player_actor := "player"
	var provider := Boundary.new()
	var conditions := Conditions.new()
	var gates := Gates.new()
	var items := {"utility":Objects.new()}
	var object_spells := {"souls":Objects.new()}
	var timed_effects: RefCounted
	var current_interval := true
	var current_provider := true
	var current_scope := true
	func snapshot() -> Dictionary: return {"session":"course","ready":true}
	func calendar_source_current(_id: int) -> bool: return current_provider
	func calendar_interval_current(_request: Dictionary) -> bool: return current_interval
class Clock extends "res://scripts/time/calendar_clock.gd":
	var commits := 0
	func _current() -> bool: return _core.get_ref().current_scope
	func _commit(_key: String, _request: Dictionary, _elapsed: int, _remainder: int, _reason: String) -> Dictionary:
		commits += 1
		return {"ok":true}
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func source(expires: int, mode := "advance") -> Dictionary:
	return {"expires_ms":expires,"expires_fraction":0,"model":{"timing_profile":{"simulated":mode}}}
func _init() -> void: call_deferred("run")
func run() -> void:
	var core := Core.new()
	var timed := preload("res://scripts/magic/timed_effects.gd").new(core)
	core.timed_effects = timed; timed.bind("course")
	timed._states = {"player":{"live":source(1000)}}; timed.rebuild_index()
	var clock := Clock.new(core)
	clock._scope = "course"; clock._ordinary = weakref(core.provider)
	clock._continuous_effects = true; clock._policy = {"rate_units":1000000}
	var request := {"session":"course","interval":1,"elapsed_ns":16666667,"eligibility":1,"provider":1}
	check("ordinary interval with surviving source advances",true,clock.ordinary(core.provider,request).ok)
	check("unchanged source does not flush MOVE every physics tick",0,core.provider.calls)
	check("ordinary no-due path commits normally",1,clock.commits)
	check("maintenance still runs before no-due commit",1,core.conditions.checks)
	for field: String in ["current_interval","current_provider","current_scope"]:
		core.conditions.callback = func(): core.set(field,false)
		check("cleanup callback invalidates "+field,false,clock.ordinary(core.provider,request).ok)
		check("retired callback result never commits "+field,1,clock.commits)
		core.set(field,true)
	core.conditions.callback = Callable()
	core.conditions.reject = true
	check("pending condition recovery rejects even without deadline",false,clock.ordinary(core.provider,request).ok)
	check("failed cleanup never commits",1,clock.commits)
	core.conditions.reject = false
	timed._change = {"unfinished":true}
	check("pending publication rejects even without deadline",false,clock.ordinary(core.provider,request).ok)
	timed._change.clear()
	core.gates.running = false
	check("pause cannot donate an interval",false,clock.ordinary(core.provider,request).ok)
	check("pause never reaches boundary",0,core.provider.calls)
	core.gates.running = true
	core.provider.reject = true
	request.elapsed_ns = 1000000000
	check("exact due endpoint requires successful MOVE settlement",false,clock.ordinary(core.provider,request).ok)
	check("due attempt invokes current provider",1,core.provider.calls)
	check("failed due boundary never commits",1,clock.commits)
	check("retry repeats outstanding boundary rather than reusing a grant",false,clock.ordinary(core.provider,request).ok)
	check("retry actually revalidates",2,core.provider.calls)
	core.provider.reject = false
	check("one millisecond before deadline keeps batching",true,timed.before_time(999).ok)
	check("predeadline read performs no settlement",2,core.provider.calls)
	check("exact deadline settles",true,timed.before_time(1000).ok)
	check("deadline invokes current provider",3,core.provider.calls)
	check("unspecified endpoint retains full barrier",true,timed.before_time().ok)
	check("legacy full barrier dispatches",4,core.provider.calls)
	# Removal and subsequent restoration use the actual owner index rebuild.
	var current := timed._states.duplicate(true)
	timed._states.clear(); timed.rebuild_index()
	check("removed source has no boundary",true,timed.before_time(1000).ok)
	check("removed source releases due requirement",4,core.provider.calls)
	timed._states = current; timed.rebuild_index()
	check("hydrated current-source index restores deadline",true,timed.before_time(1000).ok)
	check("rebuilt source cannot inherit absent-source result",5,core.provider.calls)
	timed._states.player.live = source(600,"freeze"); timed.rebuild_index()
	check("eligible time includes frozen simulated-time source",true,timed.before_time(600).ok)
	check("frozen source still gets due barrier",6,core.provider.calls)
	timed._states.player.live = source(2000); timed.rebuild_index()
	core.conditions._states = {"player":{"condition":true}}; core.conditions.due = 500
	check("earlier ordinary condition deadline settles",true,timed.before_time(500).ok)
	check("condition uses same current barrier",7,core.provider.calls)
	# Keep retirement within the real owner; no grant/profile record survives.
	core.conditions._states.clear(); core.conditions.due = 9007199254740991
	timed.utility.measure_reads = true; timed.utility.read_costs = {"calls":1,"usec":1}
	timed.retire("course")
	check("retirement releases active deadline index",{},timed._deadlines)
	check("retirement releases diagnostic totals",{},timed.utility.read_costs)
	check("retirement disables diagnostic sampling",false,timed.utility.measure_reads)
	core.timed_effects = null
	print(JSON.stringify({"suite":"timed-activity-boundary","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
