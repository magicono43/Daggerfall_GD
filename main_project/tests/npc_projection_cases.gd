extends SceneTree
var checks := 0
var failures := []
class Sense extends "res://scripts/npc/sensing.gd":
	var position := Vector3.ZERO
	var pose_reads := 0
	func _actor(actor: String) -> Dictionary: return {"ok":actor == "observer"}
	func _pose(_actor_id: String, _ticket: Dictionary) -> Dictionary:
		pose_reads += 1
		return {"ok":true,"position":position}
class Enemies extends "res://scripts/npc/enemy_construction.gd":
	func _sensory_current(scope: String, actor: String) -> bool: return scope == "course" and actor == "observer"
class Definitions extends RefCounted:
	var ticket := 1
	var queries := 0
	var value := {"speed":4.0,"surface":{"probe_stride":0.075},"provenance":{"source":"test"}}
	func content_ticket() -> int: return ticket
	func query(_domain: String, _path: String, _id: String) -> Dictionary:
		queries += 1; return {"ok":true,"record":{"value":value.duplicate(true)}}
class Owners extends RefCounted:
	var actors := {"definitions":Definitions.new()}
	var enemies: RefCounted
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func _init() -> void: call_deferred("run")
func run() -> void:
	var core := Owners.new(); var provider := RefCounted.new()
	var sense := Sense.new(core); sense._scope = "course"; sense._provider = weakref(provider); sense.enhanced = true
	sense._elapsed = 100000000
	sense._profiles.observer = {"prediction_ns":1000000000,"prediction_speed":10.0,"prediction_pursuer_speed":4.0,"prediction_distance":4.0}
	sense._targets.observer = "target"
	var sight := {"sense":"sight","position":Vector3(4,0,0),"simulation_ns":90000000,"layout_ticket":{"id":1}}
	sense._tracks.observer = {"target":{"remaining":200000000,"observation":sight.duplicate(true),"destination":sight.duplicate(true),"visual":sight.duplicate(true),"previous_visual":sight.merged({"simulation_ns":50000000,"position":Vector3(3.9,0,0)},true),"stealth":{"roll":12},"reason":"current"}}
	for position in [Vector3.ZERO,Vector3(2,0,0)]:
		sense.position = position
		var full: Dictionary = sense.projection("course","observer")
		var narrow: Dictionary = sense.movement_intent("course","observer")
		check("narrow intent preserves current prediction",full.destination,narrow.destination)
		check("narrow intent preserves current observation",full.track.observation,narrow.track.observation)
		check("narrow intent preserves pursuit lifetime",full.track.remaining,narrow.track.remaining)
		check("narrow intent omits unrelated sensory memory",["remaining","observation"],narrow.track.keys())
		narrow.track.observation.layout_ticket.id = 2
		check("narrow observation remains detached",1,sense._tracks.observer.target.observation.layout_ticket.id)
	check("narrow intent keeps stale-scope rejection",false,sense.movement_intent("stale","observer").ok)
	check("narrow intent keeps actor validation",false,sense.movement_intent("course","retired").ok)
	sense._policy = sense._profiles.observer.merged({"pursuit_ns":1000000000},true)
	var track: Dictionary = sense._tracks.observer.target
	track.visual_sequence = true
	var accepted := sight.merged({"observer":"observer","precision":"exact","simulation_ns":160000000,"position":Vector3(4.1,0,0)},true)
	sense._elapsed = 160000000; sense._accept(track,accepted)
	var held: Dictionary = sense.movement_intent("course","observer").destination
	check("accepted sample prepares bounded prediction","prediction",held.sense)
	var reads: int = sense.pose_reads
	sense._elapsed += 16666667; accepted.simulation_ns = sense._elapsed; accepted.position.x += 0.05
	sense._accept(track,accepted)
	check("continuous sight updates between prediction ticks",accepted.simulation_ns,track.observation.simulation_ns)
	check("prediction position stays held between ticks",held.position,sense.movement_intent("course","observer").destination.position)
	check("consumer reads never query pose for prediction",reads,sense.pose_reads)
	sense._elapsed = 230000000; accepted.simulation_ns = sense._elapsed; accepted.position.x += 0.05
	sense._accept(track,accepted)
	check("prediction refreshes when sample interval elapses",230000000,track.prediction.sample_ns)
	track.visual_sequence = false
	check("lost sight can retain bounded prior prediction","prediction",sense.movement_intent("course","observer").destination.sense)
	sense._elapsed = 240000000; accepted.simulation_ns = sense._elapsed; accepted.position.x += 3
	sense._accept(track,accepted)
	check("reacquisition does not infer velocity across unseen gap",{},track.previous_visual)
	check("reacquisition starts from observed position",accepted.position,track.prediction.position)
	sense._policy.prediction_interval_ns = 125000000
	sense._elapsed = 310000000; accepted.simulation_ns = sense._elapsed; accepted.position.x += 0.05
	sense._accept(track,accepted)
	check("longer published sampling interval holds the prior prediction",240000000,track.prediction.sample_ns)
	sense._elapsed = 370000000; accepted.simulation_ns = sense._elapsed; accepted.position.x += 0.05
	sense._accept(track,accepted)
	check("published sampling interval refreshes when due",370000000,track.prediction.sample_ns)
	var policy := preload("res://scripts/data/sensing_policy.gd").new()
	var stock: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/sensing.json")).entries[0].value
	stock.prediction_interval_ns = 125000000
	check("modded prediction interval validates","",policy.validate_record("test",stock))
	stock.prediction_interval_ns = 0
	check("invalid prediction interval rejects",true,not policy.validate_record("test",stock).is_empty())
	var enemies := Enemies.new(core); core.enemies = enemies
	enemies._actors.observer = "entry"
	enemies._residents.entry = {"request":{"layout_ticket":{"id":1}},"archetype":{"team":"test","reaction":"hostile","movement":"custom"},"activated":true,"assignment":{"level":7},"body":{"height":2.3,"radius":0.47,"provenance":{"source":"modded"}}}
	var full: Dictionary = enemies.movement_actor("course","observer")
	var narrow: Dictionary = enemies.movement_actor("course","observer",true)
	check("dimensions preserve authored body height/radius",[full.body.height,full.body.radius],[narrow.body.height,narrow.body.radius])
	check("dimensions omit source annotations",["height","radius"],narrow.body.keys())
	narrow.body.height = 1.0
	check("dimensions do not alias authoritative body",2.3,enemies._residents.entry.body.height)
	check("full public body retains annotations",true,full.body.has("provenance"))
	check("narrow layout ticket is read only",true,narrow.layout_ticket.is_read_only())
	full.layout_ticket.id = 9
	check("full public layout ticket remains detached",1,enemies.movement_actor("course","observer").layout_ticket.id)
	enemies._residents.entry.request.layout_ticket = {"id":2,"nested":{"values":[1,2]}}
	var next: Dictionary = enemies.movement_actor("course","observer",true)
	check("new current ticket replaces borrowed projection",2,next.layout_ticket.id)
	check("prior ticket remains detached",1,narrow.layout_ticket.id)
	check("nested borrowed ticket values are immutable",true,next.layout_ticket.nested.is_read_only() and next.layout_ticket.nested.values.is_read_only())
	var movement := preload("res://scripts/npc/movement.gd").new(core); movement._scope = "course"
	var profile: Dictionary = movement.profile("observer"); profile.value.surface.probe_stride = 0.2
	check("public profile stays detached",0.075,movement.profile("observer").value.surface.probe_stride)
	check("same content reuses validated profile",1,core.actors.definitions.queries)
	core.actors.definitions.ticket = 2; core.actors.definitions.value.speed = 3.0
	check("new content refreshes profile",3.0,movement.profile("observer").value.speed)
	check("new content makes one new query",2,core.actors.definitions.queries)
	core.enemies = null
	print(JSON.stringify({"suite":"npc-narrow-projections","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
