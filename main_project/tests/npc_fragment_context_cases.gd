extends SceneTree
var checks := 0
var failures := []
class Gates extends RefCounted:
	func simulation() -> bool: return true
class Combat extends RefCounted:
	func available() -> bool: return false
class Spells extends RefCounted:
	func movement_permission(_actor: String) -> Dictionary: return {"mode":"free"}
class Geometry extends RefCounted:
	func actor_environment(_ticket: Dictionary) -> Dictionary: return {"ok":true,"bounds":AABB(Vector3(-10,-2,-10),Vector3(20,8,20))}
class Owners extends RefCounted:
	var scope := "course"
	var gates := Gates.new()
	var combat := Combat.new()
	var enemy_spells := Spells.new()
	var enemies := {"placement":{"assembly":Geometry.new()}}
	func snapshot() -> Dictionary: return {"session":scope,"ready":true}
	func busy() -> bool: return false
class Physical extends RefCounted:
	var assembly := Geometry.new()
	var commits := true
	func try_advance_actor(_owner: RefCounted, _request: Dictionary, _surface: Dictionary, _bounds: AABB) -> Dictionary:
		return {"ok":true,"available":true,"committed":commits,"checked":{"ok":commits},"result":{"ok":true}}
	func sensory_pose(_scope: String, _actor: String, _ticket: Dictionary) -> Dictionary: return {"ok":true}
	func probe_motion(_owner: RefCounted, _scope: String, _actor: String, _ticket: Dictionary, _motion: Vector3, _surface: Dictionary, _mode: String, _height: float) -> Dictionary: return {"ok":true,"deflected":true}
class Legacy extends RefCounted:
	var calls := 0
	var paralyzed := false
	func movement_context(_r: Dictionary) -> Dictionary:
		calls += 1
		return {"ok":true,"paralyzed":paralyzed,"knockback":false,"mode":"ground","attack_movement":"free","attack_multiplier":1.0,"observed":{},"provenance":"controlled owner facts"}
class Facts extends Legacy:
	var mode := "dry"
	var plans := 0
	var core: RefCounted
	var idle_queries := false
	func prepared_idle_movement_queries() -> bool: return idle_queries
	func movement_plan_context(r: Dictionary) -> Dictionary:
		plans += 1
		if mode == "opt-out": return {"ok":true,"available":false}
		if mode == "bad-opt-out": return {"ok":true,"available":0}
		var context := movement_context(r)
		var bounds := AABB(Vector3(-10,-2,-10),Vector3(20,8,20))
		var media := {"ok":true,"revision":1,"bounds":bounds,"water":[],"hazards":[],"provenance":"controlled dry bounds"}
		if mode == "wet": media.water = [bounds]
		if mode == "hazard": media.hazards = ["fire"]
		if mode == "aquatic": context.mode = "aquatic"
		if mode == "bad-media": media.revision = 0
		if mode == "bad-context": context.paralyzed = "bad"
		if mode == "empty-context": context = {}
		if mode == "empty-media": media = {}
		if mode == "bad-context-ok": context.ok = "true"
		if mode == "bad-media-ok": media.ok = 1
		if mode == "retire": core.scope = "retired"
		r.observation.changed = true # Only the detached request, never owner facts.
		return {"ok":true,"context":context,"media":media}
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func _init() -> void: call_deferred("run")
func run() -> void:
	var core := Owners.new(); var movement := preload("res://scripts/npc/movement.gd").new(core)
	movement._scope = "course"; movement._packet = {"interval":1,"elapsed_ns":16666667}
	var actor := {"layout_ticket":{"id":1},"body":{"radius":0.3,"height":0.85}}
	var intent := {"target":"player","destination":{"position":Vector3.ZERO},"track":{"observation":{},"remaining":1000000000}}
	var policy := {"mode":"ground","hazard_policy":"contact"}
	var legacy := Legacy.new(); movement._provider = weakref(legacy)
	var read: Dictionary = movement._fragment_context("enemy",actor,intent,policy)
	check("legacy provider uses ordinary current restrictions",true,read.ok and not read.context.paralyzed)
	check("legacy provider grants no atomic media scope",{},read.media)
	check("legacy provider is called once",1,legacy.calls)
	var facts := Facts.new(); facts.core = core; movement._provider = weakref(facts)
	read = movement._fragment_context("enemy",actor,intent,policy)
	check("pure dry facts admit current bounded scope",true,read.ok and not read.media.is_empty())
	check("combined read asks restrictions once",1,facts.calls)
	check("provider receives detached observation",{},intent.track.observation)
	movement._fragment_context("enemy",actor,intent,policy)
	check("next fragment rereads facts instead of caching authorization",2,facts.plans)
	var idle := {"target":"","destination":{},"track":{"observation":{},"remaining":0}}
	var plans: int = facts.plans
	read = movement._fragment_context("enemy",actor,idle,policy,true)
	check("unqualified idle provider retains its plan dispatch",plans+1,facts.plans)
	facts.idle_queries = true; plans = facts.plans
	read = movement._fragment_context("enemy",actor,idle,policy,true)
	check("qualified idle query keeps current restrictions",true,read.ok and not read.context.paralyzed)
	check("idle query creates no unused route/media proof",true,read.media.is_empty() and facts.plans == plans)
	facts.paralyzed = true
	check("next idle query observes changed restrictions",true,movement._fragment_context("enemy",actor,idle,policy,true).context.paralyzed)
	facts.paralyzed = false
	read = movement._fragment_context("enemy",actor,intent,policy,true)
	check("active pursuit cannot consume an idle hint",true,not read.media.is_empty() and facts.plans == plans+1)
	plans = facts.plans
	movement._states.enemy = {"retry":movement._elapsed+100}
	read = movement._fragment_context("enemy",actor,intent,policy,true)
	check("pending retry waits without unused route/media preparation",true,read.ok and read.media.is_empty() and facts.plans == plans)
	facts.paralyzed = true
	check("waiting still observes current paralysis",true,movement._fragment_context("enemy",actor,intent,policy,true).context.paralyzed)
	facts.paralyzed = false; movement._states.enemy.retry = movement._elapsed
	read = movement._fragment_context("enemy",actor,intent,policy,true)
	check("due retry immediately restores route/media preparation",true,read.ok and not read.media.is_empty() and facts.plans == plans+1)
	movement._states.clear()
	movement._impulses.enemy = {"strength":1.0}; plans = facts.plans
	read = movement._fragment_context("enemy",actor,idle,policy,true)
	check("forced motion still reads actual route/media facts",true,not read.media.is_empty() and facts.plans == plans+1)
	movement._impulses.clear(); facts.idle_queries = false
	facts.mode = "opt-out"; var before: int = facts.calls
	read = movement._fragment_context("enemy",actor,intent,policy)
	check("explicit opt-out retains legacy path",true,read.ok and read.media.is_empty() and facts.calls == before+1)
	for mode: String in ["wet","hazard"]:
		facts.mode = mode; read = movement._fragment_context("enemy",actor,intent,policy)
		check(mode+" retains ordinary media path",true,read.ok and read.media.is_empty())
	facts.mode = "hazard"; var avoid: Dictionary = policy.duplicate(true); avoid.hazard_policy = "avoid"
	read = movement._fragment_context("enemy",actor,intent,avoid)
	check("avoid policy defers hazard selection to the actual route",true,read.ok and read.media.is_empty())
	facts.mode = "aquatic"; read = movement._fragment_context("enemy",actor,intent,policy)
	check("aquatic policy defers containment to the actual route",true,read.ok and read.media.is_empty())
	facts.mode = "bad-media"
	check("invalid media cannot authorize movement","invalid_medium",movement._fragment_context("enemy",actor,intent,policy).kind)
	facts.mode = "bad-context"
	check("invalid restrictions cannot authorize movement","invalid_forced_state",movement._fragment_context("enemy",actor,intent,policy).kind)
	for mode: String in ["bad-opt-out","empty-context","empty-media","bad-context-ok","bad-media-ok"]:
		facts.mode = mode
		check(mode+" rejects without a script error","invalid_movement_plan_context",movement._fragment_context("enemy",actor,intent,policy).kind)
	var physical := Physical.new(); core.enemies.placement = physical
	movement._elapsed = 100000000
	var motion_state := {"sequence":0,"done":0}
	var actual := {"position":Vector3.ZERO,"forward":Vector3.FORWARD}
	var dry := {"bounds":AABB(Vector3(-10,-2,-10),Vector3(20,8,20))}
	var atomic: Dictionary = movement._try_direct("enemy",actor,motion_state,intent,dry,{"surface":{}},"ground",Vector3.RIGHT*0.1,16666667,Vector3.FORWARD,actual,true)
	check("atomic dry commit finishes its empty media obligation",true,atomic.ok and atomic.media_settled)
	physical.commits = false
	atomic = movement._try_direct("enemy",actor,motion_state,intent,dry,{"surface":{}},"ground",Vector3.RIGHT*0.1,16666667,Vector3.FORWARD,actual,true)
	check("rejected atomic attempt grants no settled media proof",false,atomic.media_settled)
	atomic = movement._try_direct("enemy",actor,motion_state,intent,{},policy,"ground",Vector3.RIGHT*0.1,16666667,Vector3.FORWARD,actual,true)
	check("ordinary media path cannot use the dry shortcut",false,atomic.available)
	check("a partially blocked path cannot become a complete detour","route_deflected",movement._probe("enemy",actor.layout_ticket,Vector3.RIGHT,{"surface":{}},"ground",0.0,true).kind)
	facts.mode = "retire"
	check("scope retirement during provider read rejects its result","provider_failure",movement._fragment_context("enemy",actor,intent,policy).kind)
	print(JSON.stringify({"suite":"npc-fragment-context","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
