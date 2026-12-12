extends SceneTree
var checks := 0
var failures := []
class Gates extends RefCounted:
	var safe := true
	func simulation() -> bool: return true
class Definitions extends RefCounted:
	func content_ticket() -> int: return 1
	func query(_domain: String, _path: String, _id: String) -> Dictionary:
		return {"ok":true,"record":{"value":JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/sensing.json")).entries[0].value}}
class Core extends RefCounted:
	var player_actor := "player"
	var scope := "course"
	var gates := Gates.new()
	var enemies := {"placement":{"assembly":null}}
	var actors := {"definitions":Definitions.new()}
	func snapshot() -> Dictionary: return {"session":scope,"ready":true}
	func busy() -> bool: return false
class Space extends Node:
	var visible := true
	var calls := 0
	func sensory_path(_ticket: Dictionary, _from: Vector3, _to: Vector3, _skip: Array[RID], acoustic: bool, opportunity := true) -> Dictionary:
		calls += 1
		return {"ok":true,"clear":opportunity and (visible or acoustic)}
class Provider extends RefCounted:
	var core: WeakRef
	var allowed := true
	var pair_calls := 0
	var batch_calls := 0
	var malformed := false
	var retire := false
	func sample() -> Dictionary:
		return {"ok":true,"relation":{"ok":true,"allowed":allowed,"hostile":true,"ally":false,"suppressed_observer":false,"suppressed_target":false,"protection":false,"quest_allowed":true,"provenance":"controlled owner facts"},"context":{"ok":true,"active":true,"speed_fraction":1.0,"invisibility":false,"chameleon":false,"shadow":false,"counter":false,"alternate":"none","noise":true,"dungeon":"","provenance":"controlled owner facts"}}
	func perception_pair(_r: Dictionary) -> Dictionary: pair_calls += 1; return sample()
	func perception_pairs(r: Dictionary) -> Dictionary:
		batch_calls += 1
		var pairs := {}
		for actor: String in r.observers: pairs[actor] = sample()
		if malformed: pairs.erase(r.observers[0])
		if retire: core.get_ref().scope = "retired"
		return {"ok":true,"pairs":pairs}
	func handoff(_r: Dictionary) -> Dictionary: return {"ok":true}
class Sense extends "res://scripts/npc/sensing.gd":
	var actor_reads := {}
	var pose_reads := {}
	var player_position := Vector3(4,0,0)
	var target_living := true
	var handoff_after_first := false
	func formula_operation_current(_operation: Dictionary) -> bool: return true
	func _actor(actor: String) -> Dictionary:
		actor_reads[actor] = int(actor_reads.get(actor,0))+1
		return {"ok":target_living or actor != "player","player":actor == "player","layout_ticket":{"id":1},"team":"enemy","sensing":"stock"}
	func _pose(actor: String, _ticket: Dictionary) -> Dictionary:
		pose_reads[actor] = int(pose_reads.get(actor,0))+1
		var point: Vector3 = player_position if actor == "player" else Vector3.ZERO
		return {"ok":true,"position":point,"eye":point+Vector3.UP,"forward":Vector3.RIGHT,"rid":RID()}
	func _observe(observer: String, target: String, geometry: Dictionary, minute: int, supplied_context: Dictionary = {}) -> Dictionary:
		var result := super._observe(observer,target,geometry,minute,supplied_context)
		if handoff_after_first and observer == "enemy-a":
			# Simulate a real external handoff between observers, through _call's
			# production fence. Later pairs must reread both facts and physical pose.
			_call("handoff",{}); player_position = Vector3(6,0,0)
		return result
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func make_sense(core: Core, provider: Provider) -> Sense:
	var sense := Sense.new(core)
	sense._scope = "course"; sense._provider = weakref(provider)
	sense._paired_perception = true; sense._batch_perception = true
	sense._bounded_candidates = true; sense._candidate_targets = ["player"]
	sense._policy = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/sensing.json")).entries[0].value
	for actor: String in ["enemy-a","enemy-b","enemy-c"]: sense._profiles[actor] = sense._policy
	return sense
func _init() -> void: call_deferred("run")
func run() -> void:
	var core := Core.new(); var geometry := Space.new(); core.enemies.placement.assembly = geometry
	var provider := Provider.new(); provider.core = weakref(core)
	var legacy_provider := Provider.new(); legacy_provider.core = weakref(core)
	var sense := make_sense(core,provider); var legacy := make_sense(core,legacy_provider)
	var actors := ["enemy-a","enemy-b","enemy-c"]
	for step in 6:
		geometry.visible = step != 2
		provider.allowed = step != 4; legacy_provider.allowed = provider.allowed
		for s: Sense in [sense,legacy]: s._elapsed += 16666667; s.player_position.x += 0.01
		var batch := sense._pair_samples(actors)
		check("one complete pure batch "+str(step),true,batch.ok)
		for actor: String in actors:
			check("shared preparation succeeds "+str(step)+actor,true,sense._prepare(actor,batch.read).ok)
			check("ordinary preparation succeeds "+str(step)+actor,true,legacy._prepare(actor).ok)
			check("batched observation succeeds "+str(step)+actor,true,sense._observe_pair(actor,1,true,batch).ok)
			check("ordinary pair succeeds "+str(step)+actor,true,legacy._observe_pair(actor,1,true).ok)
		check("full sensory state stays exact "+str(step),legacy._tracks,sense._tracks)
		check("targets and reassessment stay exact "+str(step),[legacy._targets,legacy._next_reassessment],[sense._targets,sense._next_reassessment])
	check("shared target validation once per batch",6,sense.actor_reads.player)
	check("ordinary target validation once per observer",18,legacy.actor_reads.player)
	check("observer binding/CHAR validation shared with preparation",[6,6,6],[sense.actor_reads[actors[0]],sense.actor_reads[actors[1]],sense.actor_reads[actors[2]]])
	check("ordinary preparation retains independent observer validation",[12,12,12],[legacy.actor_reads[actors[0]],legacy.actor_reads[actors[1]],legacy.actor_reads[actors[2]]])
	check("shared target pose once per visible/hidden batch",5,sense.pose_reads.player)
	check("ordinary target pose once per eligible observer",15,legacy.pose_reads.player)
	check("six batches replace eighteen provider calls",[6,0,18],[provider.batch_calls,provider.pair_calls,legacy_provider.pair_calls])
	sense.handoff_after_first = true; sense._elapsed += 16666667
	var batch := sense._pair_samples(actors)
	# The stock preparation path may now include detached observer poses too.
	# They share the same callback fence as the original actor/target facts.
	batch.read.poses = {}
	for actor: String in actors: batch.read.poses[actor] = sense._pose(actor,{"id":1})
	var previous_b_reads: int = sense.pose_reads["enemy-b"]
	sense._observe_pair("enemy-a",1,false,batch)
	sense._observe_pair("enemy-b",1,false,batch)
	check("a handoff also discards prepared observer poses",previous_b_reads+1,sense.pose_reads["enemy-b"])
	check("a handoff invalidates the remaining prepared pair",1,provider.pair_calls)
	check("invalidated shared facts release immediately",{},batch)
	check("after a handoff the new physical target pose is observed",Vector3(6,0,0),sense._tracks["enemy-b"].player.observation.position)
	sense.handoff_after_first = false
	batch = sense._pair_samples(actors); sense._retaliation["enemy-a"] = {"other":{}}
	check("batch cannot conceal a changed relationship domain","perception_pair_changed",sense._observe_pair("enemy-a",1,false,batch).kind)
	sense._retaliation.clear(); provider.malformed = true
	check("incomplete batch rejects","invalid_perception_batch",sense._pair_samples(actors).kind)
	provider.malformed = false; provider.retire = true
	check("scope retirement inside batch rejects","provider_unavailable",sense._pair_samples(actors).kind)
	geometry.free()
	print(JSON.stringify({"suite":"npc-crowd-reads","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
