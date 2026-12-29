extends SceneTree
## Physical intake owns performed MOVE settlement; empty AI opportunities do not.
const Physical = preload("res://scripts/combat/physical_settlement.gd")
const Attacks = preload("res://scripts/combat/enemy_attacks.gd")
var checks := 0
var failures := []
class Boundary extends RefCounted:
	var allowed := false
	var reads := []
	var callback: Callable
	func prepared_physical_actor_boundaries() -> bool: return true
	func physical_actor_boundary(request: Dictionary) -> Dictionary:
		reads.append(request.duplicate())
		if callback.is_valid(): callback.call()
		return {"ok":allowed,"kind":"controlled-performed-activity"}
class OldProvider extends RefCounted: pass
class Ground extends RefCounted:
	var allowed := true
	func retry_activity() -> Dictionary: return {"ok":allowed,"private_pose":Vector3.ONE}
class Shell extends RefCounted:
	var ground := Ground.new()
	var core: RefCounted
class Schedule extends RefCounted:
	func scheduled(_scope: String, _packet: Dictionary) -> Array: return ["rat"]
class BodyRegistry extends Node3D:
	var assembly: Node
class Classic extends RefCounted:
	func ready() -> bool: return true
class LocationInputs extends RefCounted:
	var classic := Classic.new()
	var reads := 0
	var ticket := 1
	func content_ticket() -> int: return ticket
	func layout_request_current(scope: String, _request: Dictionary) -> bool:
		reads += 1
		return scope == "course"
class CustomLocation extends "res://scripts/loc/location_assembly.gd":
	func activation_current(_ticket: Dictionary) -> bool: return true
	func readiness(_ticket: Dictionary) -> Dictionary: return {"ok":true,"collision_ready":false}
class Core extends RefCounted:
	var enemies := {}
	var provider: RefCounted = Boundary.new()
	var player_actor := "player"
	var physical: RefCounted
	var sensing := {"relevance":Schedule.new()}
	var validator := preload("res://scripts/session/session_lifecycle.gd").new()
	func snapshot() -> Dictionary: return {"session":"course","ready":true}
	func _plain_data(value: Variant) -> bool: return validator._plain_data(value)
class Intake extends Physical:
	var settles := 0
	func current(_terminal := false) -> bool: return true
	func owns_actor_boundaries() -> bool: return true # Explicit controlled opt-in.
	func model(_actor: String) -> Dictionary: return {"ok":true,"value":{"model":"beast"}}
	func _settle(_state: Dictionary) -> Dictionary: settles += 1; return {"ok":true}
	func _recovery(_state: Dictionary, result: Dictionary) -> Dictionary: return result
class DerivedPhysical extends Physical: pass
class DerivedAttacks extends Attacks: pass
class DerivedFacts extends "res://scripts/session/m2_encounter_facts.gd": pass
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func request(id: String, actor := "rat", target := "player") -> Dictionary:
	return {"session":"course","operation":id,"actor":actor,"target":target}
func check_geometry(core: Core, stock: Physical) -> void:
	var registry := BodyRegistry.new()
	core.enemies = {"placement":registry}
	var ticket := {"request":{"content_ticket":1,"core_ticket":{}}}
	for script in [preload("res://scripts/loc/dungeon_assembly.gd"),preload("res://scripts/loc/location_assembly.gd")]:
		var inputs := LocationInputs.new()
		var loc: Node = script.new()
		loc.core = inputs
		loc.registry = inputs
		loc.layouts = inputs
		loc._committed = {"ticket":ticket,"activation_session":"course","layout":{},"layout_version":"1","geometry_version":"1"}
		registry.assembly = loc
		check("current activated geometry",true,stock._geometry(ticket).get("eligible",false))
		check("one live view per positive validation",1,inputs.reads)
		inputs.ticket += 1
		check("changed publication invalidates the next check",false,stock._geometry(ticket).ok)
		loc.free()
	registry.assembly = CustomLocation.new()
	check("derived location can refuse collision despite activation",false,stock._geometry(ticket).ok)
	registry.assembly.free()
	registry.free()
	core.enemies.clear()

func _init() -> void: call_deferred("run")
func run() -> void:
	var core := Core.new(); var boundary: Boundary = core.provider
	var stock := Physical.new(core); stock._provider = weakref(boundary); stock._scope = "course"; core.physical = stock
	check_geometry(core,stock)
	check("stock physical owner explicitly qualifies intake boundaries",true,stock.owns_actor_boundaries())
	var attacks := Attacks.new(core); attacks._scope = "course"; attacks._real_settlement = true
	check("stock possible melee opportunity needs no blanket flush",false,attacks.requires_actor_boundary({"session":"course","elapsed_ns":16666667}))
	var derived := DerivedPhysical.new(core); derived._provider = weakref(boundary)
	check("derived physical owner keeps conservative behavior",false,derived.owns_actor_boundaries())
	core.physical = derived
	check("unqualified physical owner retains pre-step flush",true,attacks.requires_actor_boundary({"session":"course","elapsed_ns":16666667}))
	core.physical = stock
	var custom := DerivedAttacks.new(core); custom._scope = "course"; custom._real_settlement = true
	check("derived attack coordinator retains pre-step flush",true,custom.requires_actor_boundary({"session":"course","elapsed_ns":16666667}))
	var old := OldProvider.new(); stock._provider = weakref(old)
	check("older physical provider retains conservative behavior",false,stock.owns_actor_boundaries())
	stock._provider = weakref(boundary)
	var shell := Shell.new(); shell.core = core
	var facts := preload("res://scripts/session/m2_encounter_facts.gd").new(core,shell)
	facts._scope = "course"
	var custom_facts := DerivedFacts.new(core,shell)
	check("stock encounter provider opts in",true,facts.prepared_physical_actor_boundaries())
	check("derived encounter provider does not inherit opt-in",false,custom_facts.prepared_physical_actor_boundaries())
	check("stock provider publishes only boundary success",{"ok":true},facts.physical_actor_boundary({"session":"course","actor":"player"}))
	shell.ground.allowed = false
	check("stock provider rejects unfinished MOVE",false,facts.physical_actor_boundary({"session":"course","actor":"player"}).ok)
	shell.ground.allowed = true
	var native := preload("res://scripts/session/native_local_provider.gd").new(shell)
	check("native provider publishes only boundary success",{"ok":true},native.physical_actor_boundary({"session":"course","actor":"player"}))
	var physical := Intake.new(core); physical._provider = weakref(boundary); physical._scope = "course"
	var hit := request("hit-one")
	hit.attack = "attack-one"
	hit.source = {"kind":"natural"}
	for retry in 2:
		check("actual resolve waits for performed movement "+str(retry),false,physical.resolve(hit).ok)
		check("rejected intake performs no numeric settlement "+str(retry),0,physical.settles)
		check("rejected intake retains only unstarted exact target "+str(retry),0,physical._targets[hit.operation].next)
	check("each retry checks the actual player",["player","player"],boundary.reads.map(func(r): return r.actor))
	boundary.allowed = true
	check("same exact intake can proceed after settlement",true,physical.resolve(hit).ok)
	check("one admitted intake settles once",1,physical.settles)
	var pending: Dictionary = physical._targets[hit.operation]
	for model in [pending.attacker,pending.defender]:
		model.identity = {}
		model.winner = {}
	pending.components.append({"id":"first","D0":3,"actual_loss":2,"kind":"positive","numeric":{"damage":3}})
	var delivery := physical._complete(pending)
	check("one private component set until release",true,is_same(pending.components,pending.receipt.components))
	delivery.receipt.components[0].numeric.damage = 99
	var retry_delivery := physical.resolve(hit)
	check("consumer edits cannot change retry",3,retry_delivery.receipt.components[0].numeric.damage)
	retry_delivery.receipt.components.clear()
	check("retry edits cannot change release inputs",1,pending.components.size())
	var previous := boundary.reads.size()
	check("completed delivery returns its unfinished-consumer result",true,physical.resolve(hit).ok)
	check("completed delivery does not settle movement again",previous,boundary.reads.size())
	check("completed delivery does not settle numeric work again",1,physical.settles)
	check("unrelated NPC contact need not settle the player",true,physical.resolve(request("npc-contact","rat","bat")).ok)
	check("unrelated contact requested no player boundary",previous,boundary.reads.size())
	var arrow := request("captured-arrow","retired-caster","rat"); arrow.captured = {"model":{"ok":true}}
	check("captured projectile does not reacquire its caster",true,physical.resolve(arrow).ok)
	check("captured projectile with NPC target requested no player boundary",previous,boundary.reads.size())
	var recursive := {}
	boundary.callback = func(): recursive.merge(physical.resolve(request("recursive-hit")),true)
	check("outer intake survives a rejected recursive callback",true,physical.resolve(request("outer-hit")).ok)
	check("boundary callback cannot reenter physical settlement",false,recursive.ok)
	check("recursive callback creates no target operation",false,physical._targets.has("recursive-hit"))
	boundary.callback = func(): physical._targets.clear()
	previous = physical.settles
	check("callback retirement cannot publish stale intake",false,physical.resolve(request("retired-intake")).ok)
	check("retired intake cannot reach numeric settlement",previous,physical.settles)
	boundary.callback = Callable()
	core.validator.dispose()
	print(JSON.stringify({"suite":"enemy-activity-boundary","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
