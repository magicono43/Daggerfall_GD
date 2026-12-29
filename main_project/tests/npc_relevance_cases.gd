extends SceneTree
## Focused scheduling contract with controlled geometry/owner notifications.
## Production classifiers, DATA validator and native state are real.
const Relevance = preload("res://scripts/npc/relevance.gd")
const Policy = preload("res://scripts/data/npc_relevance.gd")
var checks := 0
var failures := []
var core: RefCounted
var sense: RefCounted
var owner: RefCounted
var elapsed := 0
var interval := 0

# Exercise the same classifier at the old absolute boundaries as a control.
class Aligned extends "res://scripts/npc/relevance.gd":
	func _phase_key(_actor_id: String) -> int: return 0

class Definitions extends RefCounted:
	var ticket := 1
	var reads := 0
	var policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/relevance.json")).entries[0].value
	var bound := true
	var identity := {"domain":"npc.relevance","package":"@course","local":"profiles#dungeon-ground","record":"dungeon-ground"}
	func content_ticket() -> int: return ticket
	func point_query(_domain: String, _context: Dictionary) -> Dictionary:
		reads += 1
		if _context.archetype == "slow":
			return {"ok":true,"bound":true,"profile":"slow","value":policy.merged({"band_ns":90000000,"probe_ns":130000000},true),"identity":identity.merged({"record":"slow"},true)}
		return {"ok":true,"bound":true,"profile":"dungeon-ground","value":policy.duplicate(true),"identity":identity.duplicate(true)} if bound else {"ok":true,"bound":false}
	func query(_domain: String, _path: String, id: String) -> Dictionary:
		if _domain == "magic.health" and id == "peace":
			return {"ok":true,"record":{"value":{"value":{"action":"pacify","social":"controlled"}}}}
		return {"ok":true,"record":{"value":policy.duplicate(true),"identity":identity.duplicate(true)}} if id == "dungeon-ground" else {"ok":false}
class Actors extends RefCounted:
	var definitions := Definitions.new()
	var voluntary := true
	func encounter_capabilities(_scope: String, _actor: String) -> Dictionary: return {"ok":true,"living":true,"voluntary":voluntary}
class Required extends RefCounted:
	var actors := []
	var _states := {}
	func required_updates() -> Array: return actors.duplicate()
class Space extends Node:
	var visual := false
	var hearing := false
	var rays := 0
	var index := 1
	func enemy_distance_index(_ticket: Dictionary, _id: String) -> Dictionary: return {"ok":true,"index":index}
	func sensory_path(_ticket: Dictionary, _a: Vector3, _b: Vector3, _skip: Array[RID], acoustic: bool, opportunity := true) -> Dictionary:
		rays += 1
		return {"ok":true,"clear":opportunity and (hearing if acoustic else visual)}
class Poses extends Node:
	var assembly: Node
	var position := Vector3(60,0,0)
	var forward := Vector3.RIGHT
	var reads := []
	var reject := false
	func sensory_pose(_scope: String, _actor: String, _ticket: Dictionary) -> Dictionary:
		reads.append(_actor)
		if reject: return {"ok":false,"kind":"missing_pose"}
		return {"ok":true,"position":position,"eye":position+Vector3.UP,"forward":forward,"rid":RID()}
class BatchPoses extends Poses:
	func sensory_poses(scope: String, requested: Dictionary) -> Dictionary:
		var poses := {}
		for actor: String in requested: poses[actor] = sensory_pose(scope,actor,requested[actor])
		return poses
class Player extends Node:
	var position := Vector3.ZERO
	var forward := Vector3.FORWARD
	func sensory_pose(_scope: String, _ticket: Dictionary) -> Dictionary:
		return {"ok":true,"position":position,"eye":position+Vector3.UP,"forward":forward,"rid":RID()}
class Enemies extends RefCounted:
	var ambient := {"summons":{"living":{}}}
	var placement: Node
	func encounter_language(_scope: String, _actor: String) -> Dictionary:
		return {"ok":true,"eligible":false,"skill":"none"} # The controlled rat has no language.
	func scheduling_actor(_scope: String, _actor: String) -> Dictionary:
		return {"ok":true,"archetype":"slow" if _actor == "slow" else "dungeon-rat","context":"dungeon-population","slot":"source","layout_ticket":{"id":"course"},"attack":"stock"}
	func sensory_roster(_scope: String) -> Array: return ["enemy"]
class Core extends RefCounted:
	var world := {"spatial":{"translation":Vector3.ZERO}}
	var rest := {"policy":{}}
	var gates: RefCounted
	var calendar: RefCounted
	var running := true
	var packet := {}
	func simulation() -> bool: return running
	func ordinary_interval_settled(p: Dictionary) -> bool: return p == packet
	func calendar_interval_current(p: Dictionary) -> bool: return p == packet
	func query() -> Dictionary: return {"ok":true,"timestamp":60000}
	var actors := Actors.new()
	var enemies := Enemies.new()
	var placement: Node
	var player_actor := "player"
	var movement: RefCounted = Required.new()
	var combat: RefCounted = Required.new()
	var enemy_spells: RefCounted = Required.new()
	var sensing: RefCounted
class Sense extends RefCounted:
	var relevance: RefCounted
	var _elapsed := 0
	var _profiles := {}
	var _tracks := {}
	var _last_packet := {}
	var _bounded_candidates := true
	var _candidate_targets := ["player"]
	var infighting := false
	var always := []
	var reject := false
	var remove_on_call := ""
	var policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/sensing.json")).entries[0].value
	func _prepare(actor: String) -> Dictionary:
		_profiles[actor] = policy.duplicate(true)
		return {"ok":true}
	func _call(_method: String, _packet: Dictionary) -> Dictionary:
		if not remove_on_call.is_empty(): relevance.remove(remove_on_call)
		return {"ok":false,"kind":"provider_unavailable"} if reject else {"ok":true,"always":always.duplicate(),"provenance":"controlled current owner wake requests"}
class IdleCombat extends "res://scripts/combat/enemy_attacks.gd":
	var restricted := false
	var reject := false
	func _restrictions(_actor: String) -> Dictionary:
		return {"ok":false,"kind":"provider_failure"} if reject else {"ok":true,"paralyzed":restricted,"disabled":false}

func _init() -> void: call_deferred("run")
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func reset(aligned := true, batch := false) -> void:
	if core != null:
		core.enemies.placement.assembly.free(); core.enemies.placement.free(); core.placement.free()
	core = Core.new(); sense = Sense.new()
	core.actors.definitions.policy.band_ns = 0 # Existing classifier checks use the explicit every-interval policy.
	core.enemies.placement = BatchPoses.new() if batch else Poses.new()
	core.enemies.placement.assembly = Space.new(); core.placement = Player.new()
	owner = Aligned.new(core,sense) if aligned else Relevance.new(core,sense)
	owner.bind("course",true)
	core.sensing = sense; sense.relevance = owner
	elapsed = 0; interval = 0
func tick(ns := 16666667, roster := ["enemy"]) -> Dictionary:
	interval += 1
	sense._elapsed = elapsed
	elapsed += ns
	sense._last_packet = {"session":"course","interval":interval,"elapsed_ns":ns}
	var prepared: Dictionary = owner.prepare(roster)
	sense._elapsed = elapsed
	return owner.advance(sense._last_packet,roster,elapsed) if prepared.ok else prepared
func active() -> bool: return "enemy" in owner.scheduled("course",sense._last_packet)
func rebuild() -> void: owner.geometry_changed()

func scheduling_changes() -> void:
	reset()
	var repeated := ["enemy","other"]
	owner.prepare(repeated)
	check("custom provider still sees both rat bindings",2,core.actors.definitions.reads)
	owner.prepare(repeated)
	check("same prepared order reuses bindings",2,core.actors.definitions.reads)
	core.actors.definitions.ticket += 1
	owner.prepare(repeated)
	check("new ticket replaces both bindings",4,core.actors.definitions.reads)
	rebuild()
	owner.prepare(repeated)
	check("geometry invalidates both bindings",6,core.actors.definitions.reads)
	owner.retire()
	check("no bindings survive retirement",{},owner._bindings)
	reset()
	core.actors.definitions.policy.band_ns = 50000000
	var mixed := ["slow","enemy"]
	tick(1,mixed)
	check("both periods first check",[2,2],[owner.diagnostics.band_checks,owner.diagnostics.probes])
	tick(50000000-elapsed,mixed)
	check("only short band due",[1,0],[owner.diagnostics.band_checks,owner.diagnostics.probes])
	sense.always = mixed
	tick(62500000-elapsed,mixed)
	check("custom unsorted base returns ordered selection",["enemy","slow"],owner.scheduled("course",sense._last_packet))
	check("forced probe remains unpaid",62500000,owner._probes.enemy)
	sense.always = []
	tick(1,mixed)
	check("release promptly checks overdue probe",[0,1,125000000],[owner.diagnostics.band_checks,owner.diagnostics.probes,owner._probes.enemy])
	tick(90000000-elapsed,mixed)
	check("only longer band due",[1,0],[owner.diagnostics.band_checks,owner.diagnostics.probes])
	tick(130000000-elapsed,mixed)
	check("independent deadlines survive same packet",[1,2,260000000],[owner.diagnostics.band_checks,owner.diagnostics.probes,owner._probes.slow])
	reset()
	var policy: Dictionary = core.actors.definitions.policy
	policy.band_ns = 100000000
	policy.probe_ns = 37000000
	tick(1)
	check("first band and probe",[1,1],[owner.diagnostics.band_checks,owner.diagnostics.probes])
	for i in 8:
		tick(1000000)
		check("quiet packet skips preparation, due traversal and sort",[1,0,0],[owner.preparation_passes,owner.diagnostics.due_scans,owner.diagnostics.selection_sorts])
	core.actors.voluntary = false
	tick(1)
	check("quiet restriction goes through tactical owner",true,active())
	core.actors.voluntary = true
	tick(37000000-elapsed)
	check("independent probe boundary",[0,1,74000000],[owner.diagnostics.band_checks,owner.diagnostics.probes,owner._probes.enemy])
	tick(63000000)
	check("crossing both deadlines",[1,1],[owner.diagnostics.band_checks,owner.diagnostics.probes])
	tick(700000000)
	check("long packet has no catch-up",[1,1],[owner.diagnostics.band_checks,owner.diagnostics.probes])
	tick(1,["a","enemy","z"])
	check("only added actors get first checks",[2,2,800000000],[owner.diagnostics.band_checks,owner.diagnostics.probes,owner._phase_origins.a])
	var packet: Dictionary = sense._last_packet
	owner.wake("enemy")
	core.combat.actors = ["z","a","enemy","foreign"]
	core.movement.actors = ["enemy"]
	check("late work is ordered and unique",["a","enemy","z"],owner.scheduled("course",packet))
	owner.observed(["enemy"]); core.combat.actors.clear()
	check("remaining reason survives settlement",["enemy"],owner.scheduled("course",packet))
	core.movement.actors.clear()
	check("released late work leaves no sticky addition",[],owner.scheduled("course",packet))
	sense.always = ["enemy"]
	tick(1,["a","enemy","z"])
	sense.always.clear()
	var detached: Array = owner.scheduled("course",sense._last_packet)
	detached.clear()
	check("base survives until next packet",["enemy"],owner.scheduled("course",sense._last_packet))
	check("obsolete packet uses ordinary roster",["enemy"],owner.residents("course",packet))
	sense.remove_on_call = "enemy"
	check("removal during provider callback rejects",false,tick().ok)
	check("removed callback binding released",false,owner._bindings.has("enemy"))
	sense.remove_on_call = ""
	tick()
	policy.mode = "always"; core.actors.definitions.ticket += 1
	tick()
	check("publication replaces prepared policy",true,active())
	core.actors = Actors.new()
	core.actors.definitions.ticket = 2
	tick()
	check("replacement with same ticket refreshes binding",false,active())
	owner.bind("course",false)
	check("undeclared provider uses full roster",["enemy"],owner.scheduled("course",sense._last_packet))

func live_obligations() -> void:
	reset()
	var c := preload("res://scripts/session/session_lifecycle.gd").new()
	core.movement = c.movement; core.combat = c.combat; core.enemy_spells = c.enemy_spells
	sense.always = ["z"]
	tick(1,["enemy","z"])
	var packet: Dictionary = sense._last_packet
	var motion := {"complete":true,"pending":{},"pending_media":{},"choice":{},"has_route":false}
	c.movement._states.z = motion
	c.combat._states.z = {"attack":{},"draws":{}}
	c.enemy_spells._states.z = {"intent":{}}
	for source in [c.movement,c.combat,c.enemy_spells]:
		check("base covers current owner state",true,source.updates_covered_by(owner._base))
	c.movement._states.enemy = motion.duplicate(true)
	for field in ["pending","pending_media","choice","has_route","complete"]:
		c.movement._states.enemy[field] = {"delivery":1} if motion[field] is Dictionary else not motion[field]
		check("live movement "+field,["enemy","z"],owner.scheduled("course",packet))
		c.movement._states.enemy[field] = motion[field]
	c.movement._impulses.enemy = {}
	check("late impulse",true,active())
	c.movement._impulses.clear()
	c.combat._states.enemy = {"attack":{},"draws":{}}
	for field in ["attack","admission","draws"]:
		c.combat._states.enemy[field] = {"pending":{"delivery":1}}
		check("live combat "+field,true,active())
		c.combat._states.enemy[field].clear()
	c.enemy_spells._decision = {"actor":"enemy"}
	check("late spell choice",true,active())
	c.enemy_spells._decision.clear()
	c.enemy_spells._states.enemy = {"intent":{"kind":"bow"}}
	check("late bow",true,active())
	c.casting._casts.enemy = {}
	c.enemy_spells._states.enemy.intent.clear()
	check("live casting remains",true,active())
	c.casting._casts.clear()
	check("no completed work retained",false,active())
	c.dispose()

# SHA-256 first 60 bits interpreted as a positive integer, then reduced per
# period. This reference uses quotient crossings, independent of cached dates.
func reference(actor: String, period: int, before: int, after: int) -> Array:
	if period == 0: return [true,0]
	var key := actor.sha256_buffer()
	var offset := 0
	for i in 8: offset = (offset*256+key[i]) % (period*16)
	offset >>= 4
	@warning_ignore("integer_division")
	var window := (after+offset)/period
	@warning_ignore("integer_division")
	return [window != (before+offset)/period,(window+1)*period-offset]

func phase_windows() -> void:
	reset(false,true)
	core.actors.definitions.policy.band_ns = 62500000
	var roster := ["enemy","a","slow","b"]
	var previous := {}
	var last_band := {}
	var last_probe := {}
	for step in 180:
		var ns := 16666667
		match step:
			1: ns = 28051894-elapsed-1
			2: ns = 1
			3: ns = 1
			12: roster.reverse()
			20: roster.append("new")
			28:
				owner.remove("b"); roster.erase("b"); previous.erase("b")
				check("removed binding gone",false,owner._bindings.has("b"))
			32: roster.append("b")
			40:
				var saved: Dictionary = owner.native_capture()
				owner.hydrate("course",saved); owner.bind("course",true)
				check("hydration retains current facts without bindings",[saved,{}],[owner.native_capture(),owner._bindings])
			55: rebuild()
			67: ns = 59000000001
			72: ns = 35123456
		var requests := []
		var bands := 0
		var probes := 0
		for actor: String in roster:
			var band_ns := 90000000 if actor == "slow" else 62500000
			var probe_ns := 130000000 if actor == "slow" else 62500000
			var band := reference(actor,band_ns,elapsed,elapsed+ns)
			var probe := reference(actor,probe_ns,elapsed,elapsed+ns)
			var fresh := not previous.has(actor)
			if fresh or band[0] or probe[0]: requests.append(actor)
			if fresh or band[0]:
				bands += 1; last_band[actor] = elapsed+ns
			if fresh or probe[0]:
				probes += 1; last_probe[actor] = elapsed+ns
			previous[actor] = probe[1]
			check("no overdue window "+actor,true,elapsed+ns-last_band[actor] < band_ns and elapsed+ns-last_probe[actor] < probe_ns)
		core.enemies.placement.reads.clear()
		check("phase packet succeeds",true,tick(ns,roster).ok)
		check("one shared request per due actor "+str(step),requests,core.enemies.placement.reads)
		check("independent due counts and deadlines "+str(step),[bands,probes,previous],[owner.diagnostics.band_checks,owner.diagnostics.probes,owner._probes])
		if not failures.is_empty(): return
	reset(false)
	core.actors.definitions.policy.band_ns = 62500000
	tick(1)
	sense.always = ["enemy"]
	tick(28051894-elapsed)
	check("suppressed offset probe remains due",[1,0,28051894],[owner.diagnostics.band_checks,owner.diagnostics.probes,owner._probes.enemy])
	sense.always.clear()
	tick(1)
	check("release pays only overdue probe",[0,1,90551894],[owner.diagnostics.band_checks,owner.diagnostics.probes,owner._probes.enemy])
	core.enemies.placement.reject = true
	check("failed due pose rejects",false,tick(90551894-elapsed).ok)
	check("failure cannot certify quiet time",[0,90551894],[owner._next_check,owner._probes.enemy])
	core.enemies.placement.reject = false
	tick(1)
	check("next current pose recovers probe",[1,153051894],[owner.diagnostics.probes,owner._probes.enemy])
	var older: Dictionary = owner.native_capture()
	older.probes.enemy = 125000000
	owner.hydrate("course",older); owner.bind("course",true)
	tick(125000000-elapsed-1)
	check("old due time respected",125000000,owner._probes.enemy)
	tick(1)
	check("next window after old deadline",[1,153051894],[owner.diagnostics.probes,owner._probes.enemy])
	reset(false)
	tick(1); tick(1)
	check("zero band keeps independent probe",[1,0,28051894],[owner.diagnostics.band_checks,owner.diagnostics.probes,owner._probes.enemy])
	reset(false)
	core.actors.definitions.policy.band_ns = 62500000
	core.enemies.placement.position.x = 9
	tick(1)
	check("fresh near needs no probe",[true,{}],[active(),owner._probes])
	core.enemies.placement.position.x = 60
	tick(28051894-elapsed)
	check("exit has immediate far probe",[false,1],[active(),owner.diagnostics.probes])
	core.enemies.placement.position.x = 9
	tick(62500000)
	check("reentry defers unpaid probe",[true,90551894],[active(),owner._probes.enemy])
	core.enemies.placement.position.x = 60
	tick(62500000)
	check("second exit pays overdue probe once",[false,1,215551894],[active(),owner.diagnostics.probes,owner._probes.enemy])

# Real sensing advance, eligibility, geometry, observation and pursuit. Only
# the clock, poses, door channels and provider facts are controlled.
class CrossingSense extends "res://scripts/npc/sensing.gd":
	var chameleon := false
	var rolls := 0
	func _roll(chance: int) -> Dictionary:
		rolls += 1
		return {"ok":true,"success":chance >= 1,"roll":1}
	func _current() -> bool: return true
	func _actor(actor: String) -> Dictionary:
		return {"ok":true,"player":actor == "player","layout_ticket":{"id":"course"}}
	func _prepare(observer: String, _preparation: Variant = null) -> Dictionary:
		_profiles[observer] = _policy
		return {"ok":true}
	func _call(method: String, _request: Dictionary) -> Dictionary:
		if method == "perception_relevance": return {"ok":true,"always":[],"provenance":"controlled"}
		if method == "perception_relation":
			return {"ok":true,"allowed":true,"hostile":true,"ally":false,"suppressed_observer":false,"suppressed_target":false,"protection":false,"quest_allowed":true,"provenance":"controlled"}
		return {"ok":true,"active":true,"speed_fraction":1.0,"invisibility":false,"chameleon":chameleon,"shadow":false,"counter":false,"alternate":"none","noise":false,"dungeon":"room","provenance":"controlled"}

func crossing(aligned: bool, scenario: String, start: int, expected: int, hz := 0, window_ms := Vector2i.ZERO) -> void:
	reset(aligned)
	core.actors.definitions.policy.band_ns = 62500000
	core.calendar = core; core.gates = core
	var s := CrossingSense.new(core)
	s.chameleon = scenario == "glimpse"
	s._policy = sense.policy; s._scope = "course"; s._bounded_candidates = true; s._candidate_targets = ["player"]
	if aligned: s.relevance = Aligned.new(core,s)
	s.relevance.bind("course",true)
	core.sensing = s
	var actor: Node = core.enemies.placement
	actor.forward = Vector3.LEFT
	var door: Node = actor.assembly
	door.hearing = true
	if scenario == "hearing": s._track("enemy","player").prior = true
	var first_sample := 0
	var first_seen := 0
	# Existing cases use their original nine packets. Rate comparisons sample
	# the same half-open exposure window at packet endpoints over 200 ms.
	var ns := 16666667 if hz == 0 else roundi(1e9/hz)
	var packets := 9 if hz == 0 else roundi(0.2*hz)
	for n in range(1,packets+1):
		var exposed := n >= start and (scenario != "glimpse" or n == start)
		if hz > 0: exposed = n*ns >= window_ms.x*1000000 and n*ns < window_ms.y*1000000
		door.visual = exposed and scenario not in ["door","hearing"]
		actor.position.x = 60
		if scenario in ["door","hearing"] and exposed: actor.position.x = 20
		if scenario == "approach" and exposed: actor.position.x = 9.6
		if scenario == "wake" and n == start: s.relevance.wake("enemy")
		core.packet = {"session":"course","interval":n,"elapsed_ns":ns}
		if n == 2:
			core.running = false
			check("paused observation rejected",false,s.advance(core.packet).ok)
			check("paused clock",ns,s._elapsed)
			core.running = true
		var result := s.advance(core.packet)
		check("ordinary observation settles",true,result.ok)
		if not result.ok: break
		var reads: int = actor.reads.size()
		check("same-packet result and no resample",[result,reads],[s.advance(core.packet),actor.reads.size()])
		if n >= start and first_sample == 0 and s.relevance.diagnostics.band_checks > 0: first_sample = n
		var track: Dictionary = s._tracks.get("enemy",{}).get("player",{})
		if not track.get("observation",{}).is_empty() and first_seen == 0:
			first_seen = n
			check("actual observation channel","hearing" if scenario == "hearing" else "sight",track.observation.sense)
			check("ordinary pursuit and target",["player",12500000000,{}],[s._targets.enemy,track.remaining,s.relevance._wake])
		if first_seen > 0: check("active pursuit stays scheduled",["enemy"],s.relevance.scheduled("course",core.packet))
	var routine := 4 if aligned else (2 if start == 2 else 6)
	if hz > 0:
		routine = start
		while routine <= packets and not reference("enemy",62500000,(routine-1)*ns,routine*ns)[0]:
			routine += 1
		check("matched observation time",ns*packets,s._elapsed)
		print(JSON.stringify({"hz":hz,"scenario":scenario,"window_ms":[window_ms.x,window_ms.y],"sample_ns":first_sample*ns,"seen_ns":first_seen*ns,"rolls":s.rolls}))
	check("first routine sample "+scenario,routine,first_sample)
	check("first observation "+scenario,expected,first_seen)
	check("only an observed glimpse requests its controlled illusion roll",int(s.chameleon and expected > 0),s.rolls)
	if expected == 0: check("no false opportunity",{},s._targets)
	core.gates = null; core.calendar = null

func elapsed_comparison() -> void:
	for hz: int in [60,50]:
		var ns := roundi(1e9/hz)
		reset(false,true)
		core.actors.definitions.policy.band_ns = 62500000
		var samples := []
		for i in hz:
			var window := reference("enemy",62500000,elapsed,elapsed+ns)
			var due: bool = i == 0 or window[0]
			core.enemies.placement.reads.clear()
			var result := tick(ns)
			check("eligible rate packet settles",true,result.ok)
			if not result.ok: return
			check("band, probe, pose and next deadline at "+str(elapsed),
				[int(due),int(due),["enemy"] if due else [],window[1]],
				[owner.diagnostics.band_checks,owner.diagnostics.probes,core.enemies.placement.reads,owner._probes.get("enemy")])
			if owner.diagnostics.probes > 0: samples.append(elapsed)
		check("immediate classification and sixteen absolute deadlines",17,samples.size())
		print(JSON.stringify({"hz":hz,"probe_ns":samples}))
		# Tick numbers below are independent expected contacts for actor
		# 'enemy' (first absolute boundaries 28.051894 and 90.551894 ms).
		for case_ in [["approach",30,201,2,2],["approach",45,201,6,5],
				["glimpse",30,38,2,0],["glimpse",36,46,0,2],
				["door",30,201,0,0],["hearing",30,201,2,2],["wake",65,201,4,4]]:
			var start := ceili(float(case_[1])*1000000/ns)
			crossing(false,case_[0],start,case_[3 if hz == 60 else 4],hz,Vector2i(case_[1],case_[2]))

func native_wrappers() -> void:
	reset(false)
	tick(1)
	var s := CrossingSense.new(core)
	s._scope = "course"
	var legacy: Dictionary = s.native_capture().payload
	check("legacy idle v2",["sensing-native-idle-v2",true],[legacy.schema,s.native_validate(legacy).ok])
	s._elapsed = elapsed; s.relevance = owner
	var current: Dictionary = s.native_capture().payload
	check("idle v3 with original relevance shape",["sensing-native-idle-v3","npc-relevance-state-v1"],[current.schema,current.relevance.schema])
	for payload: Dictionary in [legacy,current]:
		payload.previous_schema = payload.schema; payload.schema = "sensing-native-peace-v1"
		payload.peace = {"enemy":{"player":{"effect":"peace","policy":"controlled"}}}
		check("wrapped native accepts",true,s.native_validate(payload).ok)
		payload.peace.enemy.player.policy = "changed"
		check("wrapped peace policy mismatch rejects",false,s.native_validate(payload).ok)

func staggered_changes() -> void:
	phase_windows()
	for aligned in [false,true]:
		crossing(aligned,"approach",2,4 if aligned else 2)
		crossing(aligned,"approach",3,4 if aligned else 6)
		crossing(aligned,"glimpse",2,0 if aligned else 2)
		crossing(aligned,"glimpse",4,4 if aligned else 0)
		crossing(aligned,"door",2,0)
		crossing(aligned,"hearing",2,4 if aligned else 2)
		crossing(aligned,"wake",3,3)
	native_wrappers()

func run() -> void:
	staggered_changes()
	elapsed_comparison()
	scheduling_changes()
	live_obligations()
	reset()
	check("legacy effective activation cadence is DFU-inspired",62500000,Policy.band_interval({}))
	core.actors.definitions.policy.band_ns = 62500000
	tick(); core.enemies.placement.position.x = 9
	tick(); check("entry waits only until next activation-band tick",false,active())
	tick(62500000); check("due activation band admits current nearby actor",true,active())
	check("due interval actually checks the band",1,owner.diagnostics.band_checks)
	tick(1); check("active near actor remains continuous between band ticks",true,active())
	check("intervening update does not resample activation band",0,owner.diagnostics.band_checks)
	core.enemies.placement.position.x = 60
	sense._tracks.enemy = {"player":{"remaining":1000000000,"destination":{"position":Vector3.ZERO},"prior":true}}
	tick(62500000); tick(1)
	check("pursuit remains continuous outside the timed band",true,active())
	var cadence_saved: Dictionary = owner.native_capture(); owner.hydrate("course",cadence_saved); owner.bind("course",true)
	tick(1); check("native continuation keeps pending band phase without new state",0,owner.diagnostics.band_checks)
	check("negative band interval rejects",true,not Policy.new().validate_record("test",core.actors.definitions.policy.merged({"band_ns":-1},true)).is_empty())
	reset()
	check("stock DATA profile validates","",Policy.new().validate_record("dungeon-ground",core.actors.definitions.policy))
	check("far update settles",true,tick().ok)
	check("far unengaged actor sleeps",false,active())
	check("sleep retains resident identity",["enemy"],owner.residents("course",sense._last_packet))
	core.enemies.placement.position = Vector3(9,0,0)
	check("enter interval settles",true,tick().ok); check("inside enter radius wakes",true,active())
	core.enemies.placement.position.x = 15
	tick(); check("retention extends past entry radius",true,active())
	var saved: Dictionary = owner.native_capture()
	check("current hysteresis is native state",true,saved.near.has("enemy"))
	check("native state validates",true,Relevance.validate(saved,core.actors.definitions,elapsed).ok)
	owner.hydrate("course",saved)
	check("hydrated facts remain visible before runtime binding",saved,owner.native_capture())
	owner.bind("course",true)
	check("runtime binding preserves hydrated facts",saved,owner.native_capture())
	tick()
	check("restored hysteresis still retains at 15m",true,active())
	owner.retire(); owner.bind("course",true); tick()
	check("fresh 15m entry remains outside 9.6m band",false,active())
	core.enemies.placement.position.x = 9; tick()
	core.enemies.placement.position = Vector3(9,8,0); tick()
	check("vertical hysteresis retains",true,active())
	check("retained member allows Stealth",true,owner.stealth_active("enemy"))
	core.enemies.placement.position.y = 10; tick()
	check("vertical exit releases membership",false,active())
	check("released near flag is absent",false,owner.native_capture().near.has("enemy"))
	core.enemies.placement.position = Vector3(26,0,0); tick()
	check("retention horizontal exit sleeps",false,active())
	var band: Dictionary = core.actors.definitions.policy.bands[1]
	check("strict outer cap excludes equality",false,Relevance.within_band(Vector3(27.35,0,0),band,true,27.35))
	check("entry radius includes equality",true,Relevance.within_band(Vector3(9.6,0,0),band,false,27.35))
	check("entry vertical includes equality",true,Relevance.within_band(Vector3(0,3.2,0),band,false,27.35))
	reset(); core.enemies.placement.forward = Vector3.LEFT; core.enemies.placement.assembly.visual = true
	tick(); check("far visible actor wakes",true,active())
	check("far sight does not fabricate contact",{},sense._tracks)
	check("far sight wake cannot grant a Stealth check",false,owner.stealth_active("enemy"))
	core.placement.forward = Vector3.RIGHT
	tick(62500000); check("player camera facing does not suppress enemy",true,active())
	var rays: int = core.enemies.placement.assembly.rays
	tick(1); check("no repeated probe before eligible deadline",rays,core.enemies.placement.assembly.rays)
	check("native deadline retained",true,owner.native_capture().probes.enemy > elapsed)
	core.enemies.placement.assembly.visual = false; tick(62500000)
	check("blocked far actor sleeps",false,active())
	reset(); core.enemies.placement.position = Vector3(20,0,0)
	sense._tracks.enemy = {"player":{"remaining":0,"destination":{},"prior":true}}
	core.enemies.placement.assembly.hearing = true
	tick(); check("established contact can wake through hearing",true,active())
	reset(); core.enemies.placement.position = Vector3(20,0,0); core.enemies.placement.assembly.visual = true
	tick(); check("eligible Stealth geometry can wake outside sight cone",true,active())
	reset(); sense._tracks.enemy = {"player":{"remaining":12500000000,"destination":{"position":Vector3.ZERO},"prior":true}}
	tick(); check("useful pursuit overrides distance",true,active())
	sense._tracks.enemy.player.remaining = 0; sense._tracks.enemy.player.destination = {}; tick()
	check("expired pursuit permits sleep",false,active())
	core.combat.actors = ["enemy"]; tick(); check("committed attack remains scheduled",true,active())
	core.combat.actors.clear(); core.enemy_spells.actors = ["enemy"]; tick(); check("committed spell remains scheduled",true,active())
	core.enemy_spells.actors.clear(); core.movement.actors = ["enemy"]; tick(); check("impulse/contact remains scheduled",true,active())
	core.movement.actors.clear(); owner.wake("enemy"); tick(); check("fresh retaliation wakes",true,active())
	check("pending wake is saved",true,owner.native_capture().wake.has("enemy"))
	owner.observed(["enemy"]); tick(); check("settled wake request releases",false,active())
	sense.always = ["enemy"]; tick(); check("explicit provider obligation wakes",true,active())
	sense.always = ["foreign"]; check("foreign wake actor rejects",false,tick().ok)
	sense.always.clear(); sense.reject = true; check("unavailable provider rejects",false,tick().ok)
	reset(); core.actors.definitions.bound = false; tick(); check("unbound actor conservatively runs",true,active())
	reset(); core.actors.definitions.policy.mode = "always"; tick(); check("published always mode runs",true,active())
	reset(); sense.policy.alternate = "presence"; tick(); check("alternate sensor stays scheduled",true,active())
	reset(); sense.policy.noise_acquisition = true; tick(); check("mod noise acquisition stays scheduled",true,active())
	reset(); sense.infighting = true; tick(); check("broader infighting stays scheduled",true,active())
	reset(); core.actors.voluntary = false; tick(); check("restricted CHAR state remains scheduled before first tactical state",true,active())
	reset(); sense._candidate_targets.append("ally"); tick(); check("broader declared target domain stays scheduled",true,active())
	reset(); sense.policy.sight_range = 200; core.enemies.placement.position.x = 120; core.enemies.placement.forward = Vector3.LEFT; core.enemies.placement.assembly.visual = true
	tick(); check("effective modded sight range governs far wake",true,active())
	reset(); core.enemies.placement.position.x = 20; core.enemies.placement.assembly.index = 255
	tick(); check("unknown retained source index uses explicit fallback band",true,active())
	var data := Policy.new(); var original: Dictionary = core.actors.definitions.policy.duplicate(true)
	for change: Dictionary in [{"probe_ns":0},{"fallback_band":256},{"distance_limit":INF},{"mode":"camera"}]:
		check("invalid policy rejects "+str(change.keys()[0]),true,not data.validate_record("test",original.merged(change,true)).is_empty())
	var bad: Dictionary = original.duplicate(true); bad.bands[1].retain_radius = 1
	check("inverted hysteresis rejects",true,not data.validate_record("test",bad).is_empty())
	var refs := {"npc.archetypes:catalog":{"records":{"dungeon-rat":{"value":{"kind":"archetype"}}}},"npc.relevance:profiles":{"records":{"a":{"value":original.duplicate(true)},"b":{"value":original.duplicate(true)}}}}
	refs["npc.relevance:profiles"].records.a.value.archetypes = ["dungeon-rat"]; refs["npc.relevance:profiles"].records.b.value.archetypes = ["dungeon-rat"]
	check("ambiguous archetype binding rejects",true,not data.validate_references(refs).is_empty())
	refs["npc.relevance:profiles"].records = {"bad":{"value":original.merged({"archetypes":["missing"]},true)}}
	check("missing archetype reference rejects",true,not data.validate_references(refs).is_empty())
	saved = owner.native_capture(); bad = saved.duplicate(true); bad.near.foreign = true
	check("orphan native membership rejects",false,Relevance.validate(bad,core.actors.definitions,elapsed).ok)
	bad = saved.duplicate(true); bad.probes.enemy = elapsed+10000000000
	check("invented probe deadline rejects",false,Relevance.validate(bad,core.actors.definitions,elapsed).ok)
	bad = saved.duplicate(true); bad.near.enemy = 1
	check("nonboolean native membership rejects",false,Relevance.validate(bad,core.actors.definitions,elapsed).ok)
	bad = saved.duplicate(true); bad.origins["dungeon-ground"].package = "other-origin"
	check("same values from another native origin reject",false,Relevance.validate(bad,core.actors.definitions,elapsed).ok)
	check("unassigned phase reference is saved",true,saved.phase_origins.has("enemy"))
	check("first phase preserves eligible idle time",maxi(0,elapsed-16666667-int(saved.phase_origins.enemy)) % 62500000,owner.initial_phase("enemy",62500000,16666667))
	owner.phase_assigned("enemy")
	check("actual COMBAT phase releases initial reference",false,owner.native_capture().phase_origins.has("enemy"))
	reset(); elapsed = 10000000000; tick()
	check("later actor begins at its own cadence origin",0,owner.initial_phase("enemy",62500000,16666667))
	tick(100000000)
	check("later sleeping actor advances from its own origin",16666667 % 62500000,owner.initial_phase("enemy",62500000,100000000))
	saved = owner.native_capture()
	bad = saved.duplicate(true); bad.phase_origins.enemy = elapsed+1
	check("future native phase origin rejects",false,Relevance.validate(bad,core.actors.definitions,elapsed).ok)
	var combat := IdleCombat.new(core)
	combat._profiles.stock = {"opportunity_ns":62500000}
	combat._states.enemy = {"remaining_ns":1000000000,"phase_ns":50000000,"attack":{},"draws":{},"progressed":0,"packet":0}
	var clock := {"interval":1,"elapsed_ns":25000000}
	check("sleeping cooldown advances through COMBAT",true,combat._advance_idle("enemy",clock).ok)
	check("sleeping cooldown consumes eligible time",975000000,combat._states.enemy.remaining_ns)
	check("sleeping opportunity phase stays current",12500000,combat._states.enemy.phase_ns)
	combat._advance_idle("enemy",clock)
	check("exact idle clock retry does not advance twice",975000000,combat._states.enemy.remaining_ns)
	combat.restricted = true; clock.interval = 2; combat._advance_idle("enemy",clock)
	check("paralysis still freezes sleeping cooldown",975000000,combat._states.enemy.remaining_ns)
	combat.reject = true; clock.interval = 3
	check("failed clock owner is not silently ignored",false,combat._advance_idle("enemy",clock).ok)
	check("failed clock delivery preserves remaining time",975000000,combat._states.enemy.remaining_ns)
	combat.reject = false; combat.restricted = false
	check("failed clock retries once",true,combat._advance_idle("enemy",clock).ok)
	combat._advance_idle("enemy",clock)
	check("clock retry consumes only one duration",950000000,combat._states.enemy.remaining_ns)
	clock.interval += 1
	combat._states.enemy.attack = {"pending":true}
	check("unfinished attack cannot take idle path",false,combat._advance_idle("enemy",clock).ok)
	combat = null
	owner.remove("enemy"); check("actor retirement releases scheduling state",{},owner.native_capture())
	owner.retire(); check("session retirement releases bindings",{},owner._bindings)
	core.enemies.placement.assembly.free(); core.enemies.placement.free(); core.placement.free()
	core.sensing = null; sense.relevance = null
	owner = null; sense = null; core = null
	print(JSON.stringify({"suite":"npc-relevance","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
