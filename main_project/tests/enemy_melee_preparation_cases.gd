extends SceneTree
## Two controlled residents, real stock read paths. No geometry authorizes a
## new contact here. The delivery probe begins after numeric work has settled.
const Facts = preload("res://scripts/session/m2_encounter_facts.gd")
const Registry = preload("res://scripts/data/definition_registry.gd")
const SCOPE := "course"
var failures := []
var checks := 0

class Layouts extends RefCounted:
	var classic := preload("res://scripts/data/classic_access.gd").new()
class Shell extends RefCounted:
	var dungeon_assembly := preload("res://scripts/loc/dungeon_assembly.gd").new()
class CustomFacts extends Facts:
	var queries := []
	func physical_restrictions(r: Dictionary) -> Dictionary:
		queries.append(r.actor)
		return super.physical_restrictions(r)
class CustomRegistry extends Registry:
	var reads := 0
	func query(domain: String, path: String, id: String) -> Dictionary:
		reads += 1
		return super.query(domain,path,id)
class Release extends RefCounted:
	var requests := []
	func release_physical_phase(r: Dictionary) -> Dictionary:
		requests.append(r)
		return {"ok":requests.size() > 1}

var shell := Shell.new()
var dungeon_assembly := shell.dungeon_assembly
var core := SessionLifecycle.new()
var facts := Facts.new(core,shell)
var other := CustomFacts.new(core,shell)
var ticket := {"request":{"content_ticket":1,"core_ticket":{}}}
var source := {"kind":"natural","actor":"a","equipment_revision":0}

func _init() -> void: call_deferred("run")
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})

func setup() -> void:
	core._state.merge({"session":SCOPE,"status":"alive","ready":true},true)
	core._snapshot_view = {}
	core.gates.session = SCOPE
	core.gates.ready = true
	core.player_actor = "player"
	core.actors.definitions = Registry.new()
	core.actors.definitions._active = {"ticket":1}
	dungeon_assembly.registry = core.actors.definitions
	dungeon_assembly.core = core
	dungeon_assembly.layouts = Layouts.new()
	dungeon_assembly.layouts.classic._active = {"fixture":true}
	dungeon_assembly._committed = {"ticket":ticket,"activation_session":SCOPE,"geometry_version":"fixture","layout":{},"layout_version":"fixture"}
	core.placement = preload("res://scripts/move/placement_authority.gd").new()
	core.enemies.placement = preload("res://scripts/move/actor_placement.gd").new()
	core.placement.assembly = dungeon_assembly
	core.enemies.placement.assembly = dungeon_assembly
	core.world._scope = SCOPE
	core.world._ticket = ticket
	core.world._state = {"scenario":{"capability":"dungeon-doors-native-v1"},"claims":{},"ownership":{"claims":{}},"access":{"barriers":[],"permitted":true,"revision":1},"visit":{"id":1},"layout":"fixture","location":"local"}
	core.items._scope = SCOPE
	core.enemies.persistence._published = {"scope":SCOPE}
	facts._scope = SCOPE
	other._scope = SCOPE
	for owner: RefCounted in [core.combat,core.physical,core.sensing]:
		owner._scope = SCOPE
		owner._provider = weakref(facts)
	core.combat._real_settlement = true
	core.combat._content = 1
	core.combat._profiles.stock = {"opportunity_ns":7000000}
	core.physical._policy = {"ranks":{"base":0}}
	core.physical._definitions.beast = {"value":{"kind":"model","natural_rank":0,"minimum_rank":0}}
	for actor: String in ["player","a","b"]:
		var record := {"session":SCOPE,"content":1,"revision":1,"current":{"health":25,"fatigue":20},"required_sources":[],"identity":{"reflexes":"quick"},"progression":{"actual_level":3}}
		core.actors._actors[actor] = {"record":record,"derived":{"attributes":{"speed":{"live":50,"permanent":50}},"limits":{},"units":{}}}
		if actor == "player": continue
		var r := {"session":SCOPE,"operation":actor,"layout_ticket":ticket,"context":"local","slot":actor}
		core.enemies._actors[actor] = actor
		core.enemies._residents[actor] = {"actor":actor,"request":r,"owner":weakref(self),"content":1,"phase":"committed","activated":true,"available":true,"body":{"height":1.0,"radius":0.2},"assignment":{"level":1},"archetype":{"team":"rats","reaction":"hostile","physical":"beast"}}
		core.combat._states[actor] = {"remaining_ns":0,"phase_ns":1000000,"progressed":-1,"packet":-1,"attack":{},"draws":{}}

func compare_reads() -> void:
	var a: RefCounted = core.combat
	var p: RefCounted = core.physical
	a._packet = {"session":SCOPE,"interval":1,"elapsed_ns":16000000}
	core.sensing._last_packet = a._packet
	a._prepare_step_read()
	var port: RefCounted = a._waiting_read
	check("actual step prepares the stock context",true,port != null)
	if port == null: return
	check("current restrictions equal monitored provider",facts.attack_restrictions({"session":SCOPE,"actor":"a"}),a._step_restrictions("a"))
	core.movement._impulses.a = {"strength":1}
	check("knockback blocks a start","waiting",a._advance_actor("a").kind)
	check("authored 7 ms period retains both chronological offsets",[6000000,13000000],a._states.a.eligible_offsets)
	a._prepare_step_read()
	check("one context for adjacent pure reads",true,is_same(port,a._waiting_read))
	core.actors._actors.b.record.current.fatigue = 0
	check("same packet sees disabled second actor","waiting",a._advance_actor("b").kind)
	check("second clock frozen",1000000,a._states.b.phase_ns)
	core.actors._actors.b.record.current.fatigue = 20
	var request := {"actor":"a","target":"b","source":source,"layout":ticket}
	var state := {"request":request,"id":"test"}
	check("stock pair is eligible",true,facts.physical_melee_eligible(core,SCOPE,"a","b"))
	var pair: Dictionary = p._valid(state)
	request.origin = "player"
	check("player practice requires fresh validation",pair,p._valid(state,false,true))
	request.origin = "enemy"
	check("pure enemy pair covers local work",true,p._valid(state,false,true).get("adjacent",false))
	p._provider = weakref(other)
	check("custom pair does not qualify",false,other.physical_melee_eligible(core,SCOPE,"a","b"))
	check("custom pair always revalidates",pair,p._valid(state,false,true))
	check("custom restrictions delivered in order",["a","b"],other.queries)
	p._provider = weakref(facts)
	core.actors._actors.b.record.current.health = 0
	check("later phase sees death","actor-dead",p._valid(state).reason)
	core.actors._actors.b.record.current.health = 25
	core.items.equipment._pending.a = {}
	check("source recovery still rejects","equipment_recovery_required",p._valid(state).kind)
	core.items.equipment._pending.clear()
	var captured: Dictionary = p.capture_source(SCOPE,"a",source)
	check("natural selection",source,captured.source)
	captured.source.actor = "changed"
	var public_model: Dictionary = p.model("a")
	public_model.value.natural_rank = 5
	check("detached model and source",source,p.capture_source(SCOPE,"a",source).source)
	p._policy.ranks.base = 1
	check("selection still validates current rank","selected_physical_rank_unavailable",p.capture_source(SCOPE,"a",source).kind)
	p._policy.ranks.base = 0
	core.enemies._residents.a.available = false
	check("retirement invalidates resident setup",false,p.capture_source(SCOPE,"a",source).ok)
	core.enemies._residents.a.available = true
	core.movement._impulses.clear()

func delivery() -> void:
	var p: RefCounted = core.physical
	var a: RefCounted = core.combat
	var id := "enemy-melee-1"
	var release := Release.new()
	p._effects.fixture = weakref(release)
	var intent := {"actor":"a","target":"player","purpose":"actor-melee","source":source}
	var pending := {"session":SCOPE,"operation":id,"intent":intent,"contact":{},"layout_ticket":ticket,"elapsed_ms":1}
	var swing := {"id":id,"intent":intent,"windup_ns":1,"recovery_ns":50000000,"elapsed_ns":1,"pending":pending,"marker":true,"phase":"settling","draws":{"interval":4},"cancelled":false,"outcome":{}}
	a._states.a.attack = swing
	var request := {"session":SCOPE,"operation":id,"attack":id,"actor":"a","target":"player","source":source,"direction":"","elapsed_ms":1,"layout":ticket,"origin":"enemy","contact":{},"aim":{}}
	p._targets[id] = {"request":request,"complete":true,"components":[],"receipt":{"schema":p.CONTRACT,"kind":"hit","operation":id,"stop_attack":false},"effect_requests":[{"provider":"fixture","request":{"id":id}}]}
	var released := []
	p.operation_released.connect(func(operation: String):
		released.append(operation)
		core.world._state.access.permitted = false)
	a._packet = {"session":SCOPE,"interval":2,"elapsed_ns":16000000}
	core.sensing._last_packet = a._packet
	a._prepare_step_read()
	check("interrupted release","physical_phase_release_pending",a._advance_actor("a").kind)
	check("failed delivery drops context and rejects capture",[null,false],[a._waiting_read,p.native_capture().ok])
	check("retry retained exact assignment",[16000001,4,id],[swing.elapsed_ns,swing.draws.interval,swing.pending.operation])
	a._prepare_step_read()
	check("exact retry completes","recovery",a._advance_actor("a").kind)
	check("release retries only the original request",[{"id":id},{"id":id}],release.requests)
	check("one release without more elapsed time",[[id],16000001,"hit",{},{}],[released,swing.elapsed_ns,swing.outcome.kind,swing.pending,p._targets])
	a._prepare_step_read()
	check("release invalidated the proof before actor b",null,a._waiting_read)
	check("changed WORLD context stops next actor",false,a._advance_actor("b").ok)
	check("no second actor advance",1,a._states.b.progressed)
	core.world._state.access.permitted = true
	a._prepare_step_read()
	check("restored context checked again",true,a._waiting_read != null)
	a.retire_scope(SCOPE)
	check("retirement releases all step reads",[null,{},{}],[a._waiting_read,a._character_reads,a._states])

func reflexes() -> void:
	var actors: RefCounted = core.actors
	var table := {"quick":{"timer_adjustment":123,"component_percent":17},"slow":{"timer_adjustment":456,"component_percent":98}}
	actors.definitions._active.resources = {"char.identity:policy":{"records":{"stock":{"value":{"reflexes":table}}}}}
	check("published adjustment",123,actors.enemy_cadence_context(SCOPE).adjustment)
	var prepared: Dictionary = actors._combat_reflexes
	check("published gate",17,actors.combat_reflex(SCOPE).chance)
	check("no second policy copy",true,is_same(prepared,actors._combat_reflexes))
	actors._actors.player.record.identity.reflexes = "slow"
	actors._actors.player.record.progression.actual_level = 12
	check("player choice and level stay live",[98,12],[actors.combat_reflex(SCOPE).chance,actors.enemy_cadence_context(SCOPE).level])
	table.slow.component_percent = 101
	actors.definitions._active.ticket = 2
	check("invalid replacement cannot use old gate",false,actors.combat_reflex(SCOPE).ok)
	var replacement := Registry.new()
	replacement._active = actors.definitions._active.duplicate(true)
	replacement._active.resources["char.identity:policy"].records.stock.value.reflexes.slow.component_percent = 42
	actors.definitions = replacement
	check("equal ticket on another registry",42,actors.combat_reflex(SCOPE).chance)
	var custom := CustomRegistry.new()
	custom._active = replacement._active
	actors.definitions = custom
	actors.combat_reflex(SCOPE)
	actors.enemy_cadence_context(SCOPE)
	check("custom registry dispatch retained",2,custom.reads)
	actors.definitions = replacement
	check("rebinding restores stock gate",42,actors.combat_reflex(SCOPE).chance)
	actors.retire_scope(SCOPE)
	check("no reflex preparation retained after retirement",[null,{}],[actors._reflex_registry,actors._combat_reflexes])

func run() -> void:
	setup()
	compare_reads()
	if failures.is_empty(): delivery()
	reflexes()
	core.placement.free()
	core.enemies.placement.free()
	dungeon_assembly.free()
	core.dispose()
	print(JSON.stringify({"suite":"enemy-melee-preparation","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
