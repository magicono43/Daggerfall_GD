extends SceneTree
var checks := 0
var failures := []
class Actors extends RefCounted:
	func enemy_generation_context(_scope: String, _actor: String) -> Dictionary: return {"ok":true,"level":3}
class Combat extends RefCounted:
	var hold := false
	func available() -> bool: return true
	func movement_permission(_actor: String) -> Dictionary: return {"mode":"hold" if hold else "free","multiplier":1.0}
class Spells extends RefCounted:
	var mode := "free"
	func movement_permission(_actor: String) -> Dictionary: return {"mode":mode,"multiplier":0.25}
class Owners extends RefCounted:
	var enemy_spells := Spells.new()
	var actors := Actors.new()
	var combat := Combat.new()
	var sensing := {"_elapsed":100000000}
class Movement extends "res://scripts/npc/movement.gd":
	var preparation_ns := 62500000
	func _profile(_actor: String, _supplied_actor: Dictionary = {}) -> Dictionary: return {"ok":true,"value":{"preparation_ns":preparation_ns}}
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func facts(sample: int, facing: bool, paralyzed := false) -> Dictionary:
	return {"ok":true,"paralyzed":paralyzed,"knockback":false,"mode":"ground","attack_movement":"free","attack_multiplier":1.0,"observed":{"sample_ns":sample,"level":3,"paralyzed":false,"facing_away":facing,"bow":false,"weapon_sheathed":false},"provenance":"controlled current constraints and observed target"}
func _init() -> void: call_deferred("run")
func run() -> void:
	var core := Owners.new(); var movement := Movement.new(core)
	movement._scope = "course"; movement._states.enemy = {}; movement._timed_preparation = true; movement._elapsed = 100000000
	var intent := {"target":"player","track":{"observation":{"sense":"sight","simulation_ns":100000000}}}
	check("first decision requests observed preparation",true,movement._decision_request("enemy",intent).prepare_observed)
	var first: Dictionary = movement._decision_context(facts(100000000,false),"enemy",intent)
	check("first observed preparation accepted",true,first.ok)
	movement._elapsed += 16666667; core.sensing._elapsed = movement._elapsed; intent.track.observation.simulation_ns = movement._elapsed
	check("next frame skips observed preparation",false,movement._decision_request("enemy",intent).prepare_observed)
	var now := facts(movement._elapsed,true,true); now.observed = {}
	core.combat.hold = true
	var held: Dictionary = movement._decision_context(now,"enemy",intent)
	check("target decision fact held between preparation ticks",false,held.observed.facing_away)
	check("paralysis remains continuous",true,held.paralyzed)
	check("combat movement permission remains continuous","hold",held.attack_movement)
	check("held fact retains honest original sample time",100000000,held.observed.sample_ns)
	core.enemy_spells.mode = "reduced"
	var casting: Dictionary = movement._decision_context(facts(movement._elapsed,true),"enemy",intent)
	check("current spell permission overrides combat during retained sight",["reduced",0.25,false],[casting.attack_movement,casting.attack_multiplier,casting.observed.facing_away])
	core.enemy_spells.mode = "free"
	movement._elapsed = 170000000; core.sensing._elapsed = movement._elapsed; intent.track.observation.simulation_ns = movement._elapsed
	check("elapsed preparation clock requests fresh facts",true,movement._decision_request("enemy",intent).prepare_observed)
	check("new tick refreshes decision fact",true,movement._decision_context(facts(movement._elapsed,true),"enemy",intent).observed.facing_away)
	intent.track.observation.sense = "hearing"; now.observed = {}
	movement._decision_context(now,"enemy",intent)
	check("sight loss releases target preparation",false,movement._states.enemy.has("preparation"))
	movement.preparation_ns = 125000000; movement._elapsed = 200000000; core.sensing._elapsed = movement._elapsed
	intent.track.observation = {"sense":"sight","simulation_ns":movement._elapsed}
	movement._decision_context(facts(movement._elapsed,false),"enemy",intent)
	check("published preparation interval controls the owner deadline",325000000,movement._states.enemy.preparation.next_ns)
	var data := preload("res://scripts/data/npc_movement.gd").new()
	var stock: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/movement.json")).entries[0].value
	stock.preparation_ns = 125000000; stock.route_ns = 1000000000
	check("modded decision clocks validate","",data.validate_record("test",stock))
	stock.route_ns = -1
	check("invalid route clock rejects",true,not data.validate_record("test",stock).is_empty())
	stock.erase("route_ns"); stock.ground_motor = "certified"
	check("obsolete motor implementation selector rejects",true,not data.validate_record("test",stock).is_empty())
	print(JSON.stringify({"suite":"npc-decision-timing","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
