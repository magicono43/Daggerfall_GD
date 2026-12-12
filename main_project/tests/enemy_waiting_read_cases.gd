extends SceneTree
## Compare the production waiting path against ordinary production restriction
## dispatch. Controlled providers declare the pure read contract explicitly.
const Attacks = preload("res://scripts/combat/enemy_attacks.gd")
const Waiting = preload("res://scripts/session/enemy_waiting_read.gd")
var checks := 0
var failures := []
class Gates extends RefCounted:
	func simulation() -> bool: return true
class Definitions extends RefCounted:
	func content_ticket() -> int: return 1
class Character extends RefCounted:
	var actor := "enemy"
	var flags := 3
	var bad_speed := false
	func waiting_status() -> int: return -2 if bad_speed else flags
	func attack_capabilities() -> Dictionary:
		return {"ok":false,"kind":"invalid_speed"} if bad_speed else {"ok":true,"living":(flags&1) != 0,"speed":50,"permanent_speed":50,"revision":1}
class Actors extends RefCounted:
	var definitions := Definitions.new()
	var character := Character.new()
	func runtime_read(_scope: String, _actor: String) -> RefCounted: return character
	func attack_capabilities(_scope: String, _actor: String) -> Dictionary: return character.attack_capabilities()
class Binding extends RefCounted:
	var valid := true
	var content := 1
	var movement := {"ok":true,"attack":"stock"}
	func current() -> bool: return valid
class Enemies extends RefCounted:
	var binding := Binding.new()
	func runtime_actor(_scope: String, _actor: String) -> RefCounted: return binding if binding.valid else null
	func movement_actor(_scope: String, _actor: String, _dimensions := true) -> Dictionary: return binding.movement if binding.valid else {"ok":false,"kind":"stale"}
class Effects extends RefCounted:
	var paralyzed := false
	func statuses(_actor: String) -> Dictionary: return {"paralyzed":paralyzed}
class Movement extends RefCounted:
	func knocked_back(_actor: String) -> bool: return false
	func attack_intent(_actor: String) -> Dictionary: return {"ok":true,"available":false}
class Casting extends RefCounted:
	func casting(_actor: String) -> bool: return false
class Spells extends RefCounted:
	func blocks_melee(_actor: String, _packet: Dictionary) -> bool: return false
class Core extends RefCounted:
	var scope := "course"
	var actors := Actors.new()
	var enemies := Enemies.new()
	var timed_effects := Effects.new()
	var movement := Movement.new()
	var casting := Casting.new()
	var enemy_spells := Spells.new()
	var gates := Gates.new()
	var sensing := {"_last_packet":{}}
	func snapshot() -> Dictionary: return {"session":scope,"ready":true}
	func session_matches(id: String) -> bool: return id == scope
	func busy() -> bool: return false
class Provider extends RefCounted:
	var core: WeakRef
	var optimized := true
	var restrictions := 0
	var factories := 0
	var retire_during_factory := false
	func attack_waiting_read(scope: String) -> RefCounted:
		factories += 1
		if not optimized: return null
		if retire_during_factory: core.get_ref().scope = "retired"
		return Waiting.new(core.get_ref(),scope)
	func attack_restrictions(_r: Dictionary) -> Dictionary:
		restrictions += 1
		var c: RefCounted = core.get_ref()
		return {"ok":true,"paralyzed":c.timed_effects.paralyzed,"disabled":(c.actors.character.flags&2) == 0,"knockback":false,"block_start":false,"interrupt":false,"provenance":"controlled current owner restrictions"}
class PurePlacement extends Node3D:
	func prepared_player_queries() -> bool: return true
	func prepared_contact_queries() -> bool: return true
class CustomFacts extends "res://scripts/session/m2_encounter_facts.gd":
	pass
func _init() -> void: call_deferred("run")
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func setup(optimized: bool, remaining: int, phase: int) -> Dictionary:
	var c := Core.new(); var p := Provider.new(); p.core = weakref(c); p.optimized = optimized
	var a := Attacks.new(c); a._scope = "course"; a._provider = weakref(p); a._content = 1
	a._profiles.stock = {"opportunity_ns":62500000}
	a._states.enemy = {"remaining_ns":remaining,"phase_ns":phase,"attack":{},"draws":{},"packet":-1,"progressed":-1}
	return {"core":c,"provider":p,"attacks":a}
func step(sample: Dictionary, interval: int, elapsed: int, flags: int, paralyzed: bool) -> Dictionary:
	sample.core.actors.character.flags = flags; sample.core.timed_effects.paralyzed = paralyzed
	sample.attacks._packet = {"session":"course","interval":interval,"elapsed_ns":elapsed}
	sample.core.sensing._last_packet = sample.attacks._packet.duplicate()
	return sample.attacks._advance_actor("enemy")
func run() -> void:
	var ordinary_calls := 0; var optimized_calls := 0
	for remaining: int in [0,1,16666667,250000000]:
		for phase: int in [0,31250000,62499999]:
			var fast := setup(true,remaining,phase); var ordinary := setup(false,remaining,phase)
			for tick in 24:
				var flags: int = [3,3,1,0,3,3][tick%6]
				var frozen: bool = tick%7 == 3
				var elapsed: int = [16666667,62500000,1000000][tick%3]
				var expected := step(ordinary,tick+1,elapsed,flags,frozen)
				var actual := step(fast,tick+1,elapsed,flags,frozen)
				check("waiting/due result "+str([remaining,phase,tick]),expected,actual)
				check("exact cadence and current state "+str([remaining,phase,tick]),ordinary.attacks._states,fast.attacks._states)
			ordinary_calls += ordinary.provider.restrictions; optimized_calls += fast.provider.restrictions
	check("ordinary path exercises every restriction dispatch",288,ordinary_calls)
	check("pure waiting path reduces dispatch without altering clocks",true,optimized_calls < ordinary_calls)
	var sample := setup(true,250000000,0)
	var state: Dictionary = sample.attacks._states.enemy
	sample.attacks._packet = {"session":"course","interval":1,"elapsed_ns":16666667}
	sample.core.sensing._last_packet = sample.attacks._packet.duplicate()
	for field: String in ["attack","admission","draws"]:
		state[field] = {"unfinished":true}
		check("unfinished "+field+" keeps full processing",{},sample.attacks._advance_waiting("enemy",state))
		state.erase(field)
		if field != "admission": state[field] = {}
	sample.core.actors.character.bad_speed = true
	check("invalid pacing retains the ordinary failure","invalid_speed",sample.attacks._advance_actor("enemy").kind)
	check("invalid pacing never advances the clock",-1,state.progressed)
	var retired := setup(true,250000000,0); retired.provider.retire_during_factory = true
	check("factory retirement cannot admit a waiting update",false,step(retired,1,16666667,3,false).ok)
	check("retirement leaves the cadence untouched",-1,retired.attacks._states.enemy.progressed)
	var c := preload("res://scripts/session/session_lifecycle.gd").new(); c._state.ready = true; c._state.session = "course"; c._snapshot_view = {}
	var defs := preload("res://scripts/data/definition_registry.gd").new(); defs._active = {"ticket":1}; c.actors.definitions = defs
	var shell := RefCounted.new(); var facts := preload("res://scripts/session/m2_encounter_facts.gd").new(c,shell)
	check("unqualified placement keeps ordinary restrictions",false,facts._prepared_attack_waiting_queries())
	var pose := PurePlacement.new(); root.add_child(pose); c.placement = pose; c.enemies.placement = pose
	check("stock owners and explicit pure placement qualify",true,facts._prepared_attack_waiting_queries())
	check("missing actual encounter proof cannot create a port",null,facts.attack_waiting_read("course"))
	var custom := CustomFacts.new(c,shell)
	check("derived facts retain their ordinary callback path",false,custom._prepared_attack_waiting_queries())
	var timed: RefCounted = c.timed_effects; c.timed_effects = RefCounted.new()
	check("custom effect owner does not lose dispatch",false,facts._prepared_attack_waiting_queries())
	c.timed_effects = timed
	var consequences: RefCounted = c.resource_consequences; c.resource_consequences = RefCounted.new()
	check("custom between-actor consequence callbacks keep ordinary dispatch",false,facts._prepared_attack_waiting_queries())
	c.resource_consequences = consequences; c.placement = null; c.enemies.placement = null; pose.free(); c.dispose()
	print(JSON.stringify({"suite":"enemy-waiting-read","ok":failures.is_empty(),"checks":checks,"failures":failures,"ordinary_restrictions":ordinary_calls,"optimized_restrictions":optimized_calls}))
	quit(0 if failures.is_empty() else 1)
