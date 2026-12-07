extends SceneTree
const V = preload("res://scripts/save/native_vectors.gd")
var checks := 0
var failures := []
class Definitions extends RefCounted:
	var policy := {}
	func query(_domain: String, _path: String, _id: String) -> Dictionary: return {"ok":true,"record":{"value":policy}}
class Owners extends RefCounted:
	var actors := {"definitions":Definitions.new()}
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func _init() -> void: call_deferred("run")
func run() -> void:
	var core := Owners.new(); var movement := preload("res://scripts/npc/movement.gd").new(core)
	var observed := {"sample_ns":100000000,"level":3,"paralyzed":false,"facing_away":true,"bow":false,"weapon_sheathed":false}
	var state := {"target":"player","ticket":{V.LAYOUT:"course"},"mode":"ground","enhanced":true,"choice":{},"draws":{},"until":0,"retry":0,"sequence":1,"interval":-1,"done":16666667,"forward":Vector3.FORWARD,"doors":{},"pending_media":{},"pending":{},"route":Vector3.ZERO,"has_route":true,"complete":true,"result":{"ok":true},"route_until":850000000,"preparation":{"next_ns":162500000,"observed":observed}}
	var motion := V.portable({"schema":"npc-motion-native-settled-v1","states":{"enemy":state},"bash":{},"impulses":{},"impulse_receipts":{},"profiles":{},"elapsed":100000000},"course",1)
	check("current route and decision preparation validate",true,movement.native_validate(motion).ok)
	var resumed := V.runtime(motion,"fresh-scope",2,{"course":{"fresh":true}})
	check("decision deadline survives codec without offline advance",162500000,resumed.states.enemy.preparation.next_ns)
	check("held observed fact retains its original time",100000000,resumed.states.enemy.preparation.observed.sample_ns)
	check("detour deadline survives codec",850000000,resumed.states.enemy.route_until)
	var bad := motion.duplicate(true); bad.states.enemy.preparation.observed.bow = 1
	check("forged observed boolean rejects",false,movement.native_validate(bad).ok)
	bad = motion.duplicate(true); bad.states.enemy.preparation.next_ns = 100000000000
	check("unbounded preparation deadline rejects",false,movement.native_validate(bad).ok)
	bad = motion.duplicate(true); bad.states.enemy.route_until = 100000000000
	check("unbounded detour deadline rejects",false,movement.native_validate(bad).ok)
	bad = motion.duplicate(true); bad.states.enemy.erase("preparation"); bad.states.enemy.erase("route_until")
	check("older current-state payload without additive facts validates",true,movement.native_validate(bad).ok)
	var policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/sensing.json")).entries[0].value
	core.actors.definitions.policy = policy
	var sight := {"sense":"sight","precision":"exact","session":"course","simulation_ns":100000000,"game_minute":0,"observer":"observer","target":"player","layout_ticket":{V.LAYOUT:"course"},"position":Vector3(1,0,0)}
	var track := {"prior":true,"observation":sight,"visual":sight,"previous_visual":sight.merged({"simulation_ns":50000000,"position":Vector3(0.9,0,0)},true),"visual_sequence":true,"destination":sight,"remaining":policy.pursuit_ns,"illusion":{},"stealth":{},"reason":"accepted-sight","prediction":{"sample_ns":100000000,"position":Vector3(1.1,0,0),"method":"intercept"}}
	var sense := V.portable({"schema":"sensing-native-live-v2","tracks":{"observer":{"player":track}},"targets":{"observer":"player"},"retaliation":{},"outcomes":{},"alerts":{},"reassessment":{},"policies":{"stock":policy},"profiles":{"observer":policy},"elapsed":100000000,"revision":0,"relationship_revision":0,"practice_cursor":0},"course",1)
	var validator := preload("res://scripts/npc/sensing_native.gd")
	check("held prediction validates",true,validator.validate(sense,core.actors.definitions).ok)
	resumed = V.runtime(sense,"fresh-scope",2,{"course":{"fresh":true}})
	check("prediction position survives codec",Vector3(1.1,0,0),resumed.tracks.observer.player.prediction.position)
	bad = sense.duplicate(true); bad.tracks.observer.player.prediction.sample_ns = 50000000
	check("prediction bound to another visual sample rejects",false,validator.validate(bad,core.actors.definitions).ok)
	bad = sense.duplicate(true); bad.tracks.observer.player.prediction.position = V.encode(Vector3(50,0,0))
	check("prediction beyond published distance rejects",false,validator.validate(bad,core.actors.definitions).ok)
	bad = sense.duplicate(true); bad.tracks.observer.player.erase("prediction")
	check("older current observation payload validates",true,validator.validate(bad,core.actors.definitions).ok)
	print(JSON.stringify({"suite":"npc-decision-native","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
