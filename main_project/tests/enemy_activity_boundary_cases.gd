extends SceneTree
## Attack boundaries settle actual potential CHAR writes, not sleeping residents
## or post-marker recovery whose physical result was already delivered.
var checks := 0
var failures := []
class Definitions extends RefCounted:
	func content_ticket() -> int: return 1
class Schedule extends RefCounted:
	var awake := []
	var living := ["sleeping","enemy"]
	func residents(_scope: String, _packet: Dictionary) -> Array: return living.duplicate()
	func scheduled(_scope: String, _packet: Dictionary) -> Array: return awake.duplicate()
	func attack_profile(_actor: String) -> String: return "test"
class Sense extends RefCounted:
	var relevance := Schedule.new()
class Owners extends RefCounted:
	var sensing := Sense.new()
	var actors := {"definitions":Definitions.new()}
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func _init() -> void: call_deferred("run")
func run() -> void:
	var core := Owners.new()
	var attacks := preload("res://scripts/combat/enemy_attacks.gd").new(core)
	attacks._scope = "course"; attacks._real_settlement = true; attacks._content = 1
	attacks._profiles.test = {"opportunity_ns":1000}
	var packet := {"session":"course","elapsed_ns":100}
	check("sleeping residents without attack records need no boundary",false,attacks.requires_actor_boundary(packet))
	attacks._states.sleeping = {"attack":{},"remaining_ns":0,"phase_ns":0}
	check("sleeping expired cooldown cannot request player settlement",false,attacks.requires_actor_boundary(packet))
	core.sensing.relevance.living = ["enemy"]
	core.sensing.relevance.awake = ["enemy"]
	check("first scheduled actor stays conservative",true,attacks.requires_actor_boundary(packet))
	attacks._states.enemy = {"attack":{},"remaining_ns":0,"phase_ns":0}
	check("no crossed opportunity needs no settlement",false,attacks.requires_actor_boundary(packet))
	attacks._states.enemy.phase_ns = 950
	check("crossed admission opportunity requires settlement",true,attacks.requires_actor_boundary(packet))
	attacks._states.enemy.remaining_ns = 200
	check("cooldown beyond packet cannot admit",false,attacks.requires_actor_boundary(packet))
	attacks._states.enemy.attack = {"phase":"windup","marker":false,"cancelled":false,"pending":{},"elapsed_ns":0,"windup_ns":1000}
	check("windup before marker needs no settlement",false,attacks.requires_actor_boundary(packet))
	attacks._states.enemy.attack.elapsed_ns = 950
	check("crossed commitment marker requires settlement",true,attacks.requires_actor_boundary(packet))
	attacks._states.enemy.attack = {"phase":"recovery","marker":true,"cancelled":false,"pending":{},"elapsed_ns":1500,"windup_ns":1000}
	check("settled recovery cannot request repeated player settlement",false,attacks.requires_actor_boundary(packet))
	attacks._states.enemy.attack.pending = {"delivery":"unfinished"}
	check("unfinished physical delivery still requires settlement",true,attacks.requires_actor_boundary(packet))
	attacks._states.enemy.attack.phase = "cancelled"
	attacks._states.enemy.attack.cancelled = true
	check("cancelled attack preserves unfinished delivery boundary",true,attacks.requires_actor_boundary(packet))
	attacks._states.enemy.attack = {}; attacks._states.enemy.phase_ns = 0
	attacks._states.enemy.admission = {"intent":"retained"}
	check("retained admission keeps conservative boundary",true,attacks.requires_actor_boundary(packet))
	attacks._states.enemy.erase("admission"); attacks._states.enemy.draws = {"gate":0}
	check("assigned partial admission draws keep boundary",true,attacks.requires_actor_boundary(packet))
	attacks._states.enemy.draws.clear(); attacks._states.enemy.remaining_ns = 50
	check("cooldown expiry between opportunities does not admit",false,attacks.requires_actor_boundary(packet))
	check("another session cannot request settlement",false,attacks.requires_actor_boundary(packet.merged({"session":"other"},true)))
	attacks._real_settlement = false
	check("controlled nonphysical combat needs no CHAR boundary",false,attacks.requires_actor_boundary(packet))
	print(JSON.stringify({"suite":"enemy-activity-boundaries","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
