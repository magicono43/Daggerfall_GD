extends SceneTree
## Actual CORE/CHAR/NPC reads, with controlled pure MOVE/LOC query providers.
var checks := 0
var contact_checked := false
var failures := []
class Geometry extends Node:
	var clear := true
	var on_context: Callable
	func geometry_context(_ticket: Dictionary) -> Dictionary:
		if on_context.is_valid():
			var callback := on_context
			on_context = Callable()
			callback.call()
		return {"collision_ready":true,"geometry_version":1,"context_version":1}
	func sensory_path(_ticket: Dictionary, _from: Vector3, _to: Vector3, _skip: Array[RID], _acoustic: bool, opportunity := true) -> Dictionary:
		return {"ok":true,"clear":clear and opportunity}
class Shell extends RefCounted:
	var ground := {"last":{}}
class Inherited extends "res://scripts/session/m2_encounter_facts.gd":
	var calls := 0
	var malformed := false
	func perception_pairs(request: Dictionary) -> Dictionary:
		calls += 1
		var result := super.perception_pairs(request)
		if malformed: result.pairs.erase("npc-b")
		return result
class Poses extends Node3D:
	var assembly: Node
	var batches := 0
	var points := 0
	var pure := true
	func prepared_contact_queries() -> bool: return pure # Explicit pure test provider.
	func sensory_pose(_scope: String, _actor: String, _ticket: Dictionary) -> Dictionary:
		points += 1; return pose()
	func sensory_poses(_scope: String, requested: Dictionary) -> Dictionary:
		batches += 1; var result := {}
		for actor: String in requested: result[actor] = pose()
		return result
	func pose() -> Dictionary:
		return {"ok":true,"position":Vector3.ZERO,"eye":Vector3.UP,"shape":{"height":2.0,"radius":0.4},"forward":Vector3.RIGHT,"rid":RID()}
class Player extends Node3D:
	var reads := 0
	var assembly: Node
	var point := Vector3(5,0,0)
	func sensory_pose(_scope: String, _ticket: Dictionary) -> Dictionary:
		reads += 1
		return {"ok":true,"position":point,"eye":point+Vector3.UP,"forward":Vector3.LEFT,"rid":RID()}
func _init() -> void: call_deferred("run")
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func run() -> void:
	var core := preload("res://scripts/session/session_lifecycle.gd").new()
	core._state.session = "course"; core._state.ready = true; core._snapshot_view = {}; core.player_actor = "player"
	var definitions := preload("res://scripts/data/definition_registry.gd").new(); definitions._active = {"ticket":1}; core.actors.definitions = definitions
	var npc: RefCounted = core.enemies; var requester := RefCounted.new(); var ticket := {"request":{"content_ticket":1}}; var slots := {}
	for actor: String in ["npc-a","npc-b","player"]:
		core.actors._actors[actor] = {"record":{"session":"course","content":1,"revision":1,"current":{"health":10,"fatigue":10},"required_sources":{}},"derived":{"skills":{"stealth":{"live":20}}}}
		if actor == "player": continue
		slots[actor] = true; npc._actors[actor] = actor
		npc._residents[actor] = {"actor":actor,"available":true,"activated":true,"phase":"committed","owner":weakref(requester),"content":1,"archetype":{"team":"enemy","reaction":"hostile","sensing":"stock"},"request":{"session":"course","context":"dungeon","slot":actor,"operation":actor,"layout_ticket":ticket}}
		npc._residents[actor].archetype.merge({"policy":"monster","body":"controlled"})
		npc._residents[actor].body = {"height":2.0,"radius":0.4,"group":"none","language":"none","illusion_counters":["invisibility"] if actor == "npc-a" else []}
		npc._residents[actor].assignment = {"level":1}
	core._enemy_requesters[requester.get_instance_id()] = {"owner":weakref(requester),"contexts":{"dungeon":slots}}
	var geometry := Geometry.new(); root.add_child(geometry)
	var poses := Poses.new(); root.add_child(poses); poses.assembly = geometry; npc.placement = poses
	var player := Player.new(); root.add_child(player); core.placement = player
	var sense: RefCounted = core.sensing; sense._scope = "course"
	var shell := Shell.new(); var facts := preload("res://scripts/session/m2_encounter_facts.gd").new(core,shell)
	check("stock ordinary perception can share current owner preparation",true,facts._prepared_perception_queries({}))
	check("stock concealment counter is a qualified pure read",true,facts._prepared_perception_queries({"invisibility":true}))
	var stock_utility: RefCounted = core.timed_effects.utility; core.timed_effects.utility = RefCounted.new()
	check("an active custom counter retains original point dispatch",false,facts._prepared_perception_queries({"invisibility":true}))
	check("an unused counter cannot alter the ordinary query order",true,facts._prepared_perception_queries({}))
	core.timed_effects.utility = stock_utility
	var policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/sensing.json")).entries[0].value
	for actor: String in ["npc-a","npc-b"]: sense._profiles[actor] = policy
	var read: Dictionary = sense._prepare_pair_reads(["npc-a","npc-b"])
	check("stock composition prepares both admitted actors",["npc-a","npc-b"],read.actors.keys())
	check("actor views agree with independent owner reads",[sense._actor("npc-a"),sense._actor("npc-b")],[read.actors["npc-a"],read.actors["npc-b"]])
	check("geometry preparation remains lazy",0,poses.batches)
	read.observer = read.actors["npc-a"]
	var first: Dictionary = sense._geometry("npc-a","player",true,read)
	read.observer = read.actors["npc-b"]
	var second: Dictionary = sense._geometry("npc-b","player",true,read)
	check("one batch serves both actual observation queries",[1,0,1],[poses.batches,poses.points,player.reads])
	check("first geometry remains exactly equal",sense._geometry("npc-a","player",true),first)
	check("second geometry remains exactly equal",sense._geometry("npc-b","player",true),second)
	poses.pure = false
	var ordinary_read: Dictionary = sense._prepare_pair_reads(["npc-a","npc-b"])
	check("custom pose query opt-out keeps point dispatch",false,ordinary_read.has("pose_requests"))
	ordinary_read.observer = ordinary_read.actors["npc-a"]
	var previous_points: int = poses.points
	sense._geometry("npc-a","player",true,ordinary_read)
	check("custom point provider is actually called",[previous_points+1,1],[poses.points,poses.batches])
	poses.pure = true
	stock_batch(core,shell,facts,geometry,player,policy,slots)
	check("completed contact checks",true,contact_checked)
	core.actors._actors["npc-b"].record.current.health = 0
	var fresh: Dictionary = sense._prepare_pair_reads(["npc-a","npc-b"])
	check("next operation sees current CHAR death",false,fresh.actors["npc-b"].ok)
	check("unavailable actor has no prepared pose request",["npc-a"],fresh.pose_requests.keys())
	core.actors._actors["npc-b"].record.current.health = 10; slots.erase("npc-a")
	fresh = sense._prepare_pair_reads(["npc-a","npc-b"])
	check("next operation sees revoked NPC admission",false,fresh.actors["npc-a"].ok)
	slots["npc-a"] = true; definitions._active.ticket = 2
	fresh = sense._prepare_pair_reads(["npc-a","npc-b"])
	check("changed publication invalidates all prepared bindings",[false,false],[fresh.actors["npc-a"].ok,fresh.actors["npc-b"].ok])
	definitions._active.ticket = 1; core._state.session = "other"; core._snapshot_view = {}
	fresh = sense._prepare_pair_reads(["npc-a","npc-b"])
	check("scope replacement never reuses prior actor views",[false,false],[fresh.actors["npc-a"].ok,fresh.actors["npc-b"].ok])
	npc.placement = null; core.placement = null; poses.free(); player.free(); geometry.free(); core.dispose()
	print(JSON.stringify({"suite":"npc-sensing-preparation","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)

func stock_batch(core: SessionLifecycle, shell: Shell, facts: RefCounted, geometry: Geometry, player: Player, policy: Dictionary, slots: Dictionary) -> void:
	# Use the real sensing, M2, NPC, CHAR and TIME reads with controlled
	# readiness, settled interval receipts and current physical observations.
	var sense: RefCounted = core.sensing
	var ordinary := preload("res://scripts/npc/sensing.gd").new(core)
	var inherited := Inherited.new(core,shell)
	core.gates.ready = true; core.gates.session = "course"
	core.items._scope = "course"; core.world._scope = "course"
	core.world._ticket = {"id":1}; player.assembly = geometry
	core.world._state = {"scenario":{"capability":"dungeon-doors-native-v1"},"claims":[],"ownership":{"claims":[]},"access":{"barriers":[],"permitted":true,"revision":1},"layout":"room","visit":{"id":"visit"},"location":"ph"}
	core.calendar._scope = "course"
	core.calendar._policy = {"rate_units":1,"weekday":{"rule":"monthly"},"seasons":{"spring":0}}
	for owner: RefCounted in [sense,ordinary]:
		var provider: RefCounted = facts if owner == sense else inherited
		provider._scope = "course"
		var binding: Dictionary = owner.bind("course",[{"npc_perception":true,"npc_perception_pair":true,"npc_perception_batch":true,"npc_perception_targets":["player"],"owner":"NPC","lifetime":"session","ready":true,"provider":provider}])
		check("perception binding",true,binding.ok)
		if not binding.ok: return
		owner._content = 1; owner._policies.stock = policy
	var actors := ["npc-a","npc-b"]
	var batch: Dictionary = sense._pair_samples(actors)
	check("real stock batch available",true,batch.ok)
	if not batch.ok: return
	var public: Dictionary = facts.perception_pairs({"session":"course","observers":actors})
	check("public batch shape unchanged",["ok","pairs"],public.keys())
	check("stock results match ordinary provider",public.pairs,batch.pairs)
	check("one internal unconcealed context",true,is_same(batch.pairs["npc-a"].context,batch.pairs["npc-b"].context))
	check("public contexts remain independent",false,is_same(public.pairs["npc-a"].context,public.pairs["npc-b"].context))
	var port: RefCounted = core.enemies.runtime_actor("course","npc-a")
	check("consumed detached M2 header instead of reacquiring runtime view",false,is_same(batch.read.actors["npc-a"],port.sensory))
	check("unchanged actor facts",port.sensory,batch.read.actors["npc-a"])
	core.timed_effects._states.player = {"veil":{"order":1,"model":{"action":"invisibility","stacking":"extend"}}}
	core.timed_effects._refresh_live("player")
	batch = sense._pair_samples(actors)
	check("active concealment keeps distinct counters",true,batch.ok)
	if not batch.ok: return
	var first: Dictionary = batch.pairs["npc-a"].context
	var second: Dictionary = batch.pairs["npc-b"].context
	check("one counter cannot reveal the player to both actors",[true,false,false,true],[first.counter,first.invisibility,second.counter,second.invisibility])
	check("countered batch matches public facts",facts.perception_pairs({"session":"course","observers":actors}).pairs,batch.pairs)
	core.timed_effects._states.erase("player")
	core.timed_effects._refresh_live("player")
	# This course controls clear/blocked geometry without a Stealth formula
	# provider. Isolate loss and expiry from the independent fallback roll.
	policy.stealth_requires_clear_path = true
	for step in 4:
		geometry.clear = step == 0 or step == 3
		var ns := int(policy.pursuit_ns) if step == 2 else 16666667
		core._calendar_current = {"session":"course","interval":step+1,"elapsed_ns":ns,"eligibility":core._calendar_eligibility,"provider":0}
		core.calendar._ordinary_receipts = {step+1:PackedInt64Array([ns,core._calendar_eligibility,0])}
		for owner: RefCounted in [sense,ordinary]:
			var result: Dictionary = owner.advance(core._calendar_current)
			check("settled packet "+str(step),true,result.ok)
			if not result.ok: return
		check("identical tracks, intent, alerts and deadlines "+str(step),[ordinary._tracks,ordinary._targets,ordinary._alerts,ordinary._next_reassessment],[sense._tracks,sense._targets,sense._alerts,sense._next_reassessment])
		var track: Dictionary = sense._tracks["npc-a"].player
		if step == 0:
			check("one accepted sample serves sight and pursuit",true,is_same(track.observation,track.destination) and is_same(track.visual,track.observation))
			var history: Dictionary = sense.history("course","npc-a","player").track
			history.observation.layout_ticket.request.content_ticket = 99
			check("public sample detached from siblings and live memory",[1,1],[history.visual.layout_ticket.request.content_ticket,track.observation.layout_ticket.request.content_ticket])
		if step == 1: check("loss retains the last destination",true,not track.visual_sequence and track.remaining > 0)
		if step == 2: check("expiry clears destination but preserves prior contact",[{},0,true],[track.destination,track.remaining,track.prior])
		if step == 3: check("fresh sight restores pursuit",true,track.visual_sequence and track.remaining == int(policy.pursuit_ns))
		var reads := player.reads
		check("exact retry succeeds",true,sense.advance(core._calendar_current).ok)
		check("no repeated pose on retry",reads,player.reads)
	check("inherited batch override always dispatched",4,inherited.calls)
	sense._provider = weakref(inherited)
	inherited.malformed = true
	check("malformed inherited result rejected","invalid_perception_batch",sense._pair_samples(actors).get("kind"))
	check("stock owner calls inherited override",5,inherited.calls)
	sense._provider = weakref(facts)
	# A monitored handoff changes the current target pose between observers.
	sense._operation = {"geometry":sense._geometry_generation}
	batch = sense._pair_samples(actors)
	check("first observer reads current pose",true,sense._observe_pair("npc-a",0,false,batch).ok)
	geometry.on_context = func(): player.point.x = 7
	check("intervening provider runs",true,sense._call("perception_relevance",{"session":"course"}).ok)
	check("second observer reacquires after handoff",true,sense._observe_pair("npc-b",0,false,batch).ok)
	check("old batch released and new pose consumed",[{},5.0,7.0],[batch,sense._tracks["npc-a"].player.observation.position.x,sense._tracks["npc-b"].player.observation.position.x])
	sense._operation.clear()
	slots.erase("npc-b")
	batch = sense._pair_samples(actors)
	check("next stock batch rejects missing grant",false,batch.read.actors["npc-b"].ok)
	slots["npc-b"] = true
	core.actors._actors["npc-b"].derived.skills.erase("stealth")
	batch = sense._pair_samples(actors)
	check("encounter does not certify perception",[true,false],[batch.pairs["npc-b"].relation.ok,batch.read.actors["npc-b"].ok])
	core.actors._actors["npc-b"].derived.skills.stealth = {"live":20}
	policy.stealth_requires_clear_path = false
	contact_clues(core,facts,player,policy)

func contact_clues(core: SessionLifecycle, facts: RefCounted, player: Player, policy: Dictionary) -> void:
	var sense: RefCounted = core.sensing
	var other: Dictionary = sense._tracks["npc-b"].duplicate(true)
	var reads := player.reads
	core.physical._scope = "course"
	var request := {"actor":"player","target":"npc-a","layout":sense._actor("npc-a").layout_ticket,"aim":{"position":Vector3(-1.5,0,0)}}
	var state := {"request":request,"components":[{"kind":"positive"}]}
	core.physical._targets["hit-one"] = state
	var seen: Dictionary = sense._tracks["npc-a"].player.duplicate(true)
	check("impact preserves fresh sight",true,sense.hostile_outcome(facts,"hit-one").ok and sense._tracks["npc-a"].player == seen)
	sense._tracks.erase("npc-a"); sense._targets.erase("npc-a")
	core.physical._targets["hit-two"] = state
	# Two components under a single target operation. Deliver both through
	# the same bound M2 listener as the live physical settlement.
	core.physical._provider = weakref(facts)
	state.components[0] = {"kind":"miss","D0":0}
	var event := {"session":"course","operation":"hit-two","actor":"player","target":"npc-a","component":state.components[0]}
	core.physical._settled_event = event
	facts._settled(event)
	check("a missed first component consumes no reaction",false,sense._outcomes.has("hit-two"))
	state.components.append({"kind":"zero","D0":0})
	event.component = state.components[1]
	facts._settled(event)
	core.physical._settled_event = {}
	check("a later landed component grants a clue",true,sense._outcomes.has("hit-two"))
	var result: Dictionary = sense.hostile_outcome(facts,"hit-two")
	check("landed weapon creates local contact",true,result.ok and not result.clue.is_empty())
	if not result.ok or result.clue.is_empty(): return
	var track: Dictionary = sense._tracks["npc-a"].player
	check("historical origin only, no detection or live sight",["settled-impact","area",Vector3(-2,0,0),policy.hearing_radius,false,false,false,true,int(policy.pursuit_ns)],[track.destination.sense,track.destination.precision,track.destination.centre,track.destination.radius,track.destination.has("position"),track.get("detected",false),track.visual_sequence,track.prior,track.remaining])
	check("victim only and no live player pose",[other,reads],[sense._tracks["npc-b"],player.reads])
	sense._elapsed += 1
	check("duplicate does not re-date contact",result,sense.hostile_outcome(facts,"hit-two"))
	check("detached delivery",false,is_same(result.clue,track.destination))
	request.aim = {"origin":Vector3(0,0,-3.6)}
	check("zero damage arrow uses incoming segment",Vector3(0,0,-4),core.physical.perception_outcome("course","hit-two").clue.get("centre"))
	state.components.pop_back()
	for kind in ["miss","ineffective"]:
		state.components[0].kind = kind
		check("no positional clue for "+kind,{},core.physical.perception_outcome("course","hit-two").clue)
	state.components[0].kind = "positive"
	request.layout = {}
	check("stale layout cannot leak position",{},core.physical.perception_outcome("course","hit-two").clue)
	request.target = "player"
	check("no NPC observation on player",{},core.physical.perception_outcome("course","hit-two").clue)
	request.target = "npc-a"; request.layout = sense._actor("npc-a").layout_ticket
	var active := {"other":true}
	sense._policy = active
	var projected: Dictionary = core.physical.perception_outcome("course","hit-two").clue
	check("independent read preserves active policy",true,is_same(active,sense._policy) and projected.radius == policy.hearing_radius)
	sense._policy = policy
	policy.retaliation = "disabled"
	core.physical._targets["hit-off"] = state
	check("mod can disable", "retaliation_disabled",sense.hostile_outcome(facts,"hit-off").kind)
	policy.retaliation = "local-clue"
	var effects: RefCounted = core.health_effects
	var effect := {"operation":"spell-hit","session":"course","caster":"player","target":"npc-a","action":"damage","actual":2,"modified":2,"accepted":true}
	effects._active = "cast-hit"
	effects._pending["cast-hit"] = {"outcome":effect,"delivery":{"origin":[4,0,0.4],"targets":["npc-a"]}}
	var reacted: Dictionary = sense.hostile_outcome(facts,"spell-hit")
	check("hostile spell uses frozen impact, not caster",true,reacted.ok and reacted.clue.get("centre") == Vector3(4,0,0) and not reacted.clue.has("position") and player.reads == reads)
	effect.return_count = 1
	check("no original impact for a return",{},effects.perception_outcome("course","spell-hit").clue)
	effect.return_count = 0; effect.periodic = true
	check("pulse gives no fresh contact",{},effects.perception_outcome("course","spell-hit").clue)
	effects._pending.clear(); effects._active = ""
	core.physical._targets.clear()
	for positions in [[Vector3.ZERO,Vector3(0.8,0,0)],[Vector3(0.1,0,0),Vector3(0.95,0,0)],[Vector3(0.8,0,0.1),Vector3(0.8,0,0.95)]]:
		var origin: Vector3 = positions[0]; var sound: Vector3 = positions[1]
		var area: Dictionary = sense._observation("hearing","area",sound,1,origin)
		check("close sound still gives a useful approximate bearing",true,(area.centre-origin).dot(sound-origin) > 0 and area.centre.distance_to(sound) <= area.radius and area.centre.distance_to(origin) <= area.radius and area.centre == area.centre.snapped(Vector3.ONE*2.0) and not area.has("position"))
	contact_checked = true
