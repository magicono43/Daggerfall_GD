extends SceneTree
## Real CORE/CHAR/NPC admission and live reads; controlled current resident data.
const Core = preload("res://scripts/session/session_lifecycle.gd")
const CharacterRead = preload("res://scripts/char/runtime_actor_read.gd")
var checks := 0
var failures := []
class CustomActors extends "res://scripts/char/actor_state.gd":
	var calls := 0
	func encounter_capabilities(_scope: String, _actor: String) -> Dictionary:
		calls += 1; return {"ok":true,"living":true,"voluntary":false}
class CustomNPC extends "res://scripts/npc/enemy_construction.gd":
	var calls := 0
	func sensory_actor(_scope: String, actor: String, _readonly_ticket := false) -> Dictionary:
		calls += 1; return {"ok":true,"actor":actor,"activated":true,"team":"custom","layout_ticket":{}}
class CustomSensing extends "res://scripts/npc/sensing.gd":
	var calls := 0
	func movement_read(_scope: String, _actor: String) -> Dictionary:
		calls += 1; return {"custom":true}
func _init() -> void: call_deferred("run")
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func grant(c: RefCounted, requester: RefCounted, slots: Array) -> void:
	check("requester binding publishes",true,c._bind_enemy_requesters([{"owner":"NPC","lifetime":"session","ready":true,"provider":requester,"enemy_contexts":{"dungeon":slots}}]).ok)
func run() -> void:
	var c := Core.new(); c._state.session = "course"; c._state.ready = true; c._snapshot_view = {}; c.player_actor = "player"
	var definitions := preload("res://scripts/data/definition_registry.gd").new(); definitions._active = {"ticket":1}; c.actors.definitions = definitions
	var npc: RefCounted = c.enemies; var requester := RefCounted.new(); var actor := "npc-a"
	var request := {"session":"course","context":"dungeon","slot":actor,"operation":"spawn-a","layout_ticket":{"request":{"content_ticket":1}}}
	var resident := {"actor":actor,"available":true,"activated":true,"phase":"committed","owner":weakref(requester),"content":1,"request":request,"archetype":{"team":"enemy","reaction":"hostile","sensing":"stock","movement":"stock","attack":"stock"},"body":{"height":2.0,"radius":0.4},"assignment":{"level":3}}
	npc._actors[actor] = "spawn-a"; npc._residents["spawn-a"] = resident
	c.actors._actors[actor] = {"record":{"actor":actor,"session":"course","content":1,"revision":1,"required_sources":{},"obligations":[],"current":{"health":10,"fatigue":10,"magicka":0},"progression":{"actual_level":3}},"derived":{"skills":{"stealth":{"live":20}},"attributes":{"speed":{"live":50,"permanent":50}},"limits":{"health":10,"fatigue":10,"magicka":0},"units":{}}}
	grant(c,requester,[actor])
	var roster: Array = npc.sensory_roster("course")
	check("initial stable order",[actor],roster)
	roster.clear()
	check("stock roster detached",[actor],npc.sensory_roster("course"))
	check("unchanged roster sorts once",1,npc.roster_sorts)
	npc._operations["spawn-a"] = resident.duplicate(true)
	npc._operations["spawn-a"].phase = "cancelled"
	check("shadowing terminal operation is live",[],npc.sensory_roster("course"))
	npc._operations.clear()
	npc._banished[actor] = {}
	check("banished candidate is excluded",[],npc.sensory_roster("course"))
	npc._banished.clear()
	check("live checks do not rebuild order",1,npc.roster_sorts)
	var read: RefCounted = npc.runtime_actor("course",actor)
	check("qualified current NPC creates a runtime read",true,read != null)
	if read == null: c.dispose(); finish(); return
	check("repeated reads reuse the current setup object",true,is_same(read,npc.runtime_actor("course",actor)))
	var sensory: Dictionary = read.sensory.duplicate(); sensory.erase("player")
	check("sensory metadata matches the public current projection",npc.sensory_actor("course",actor,true),sensory)
	check("movement metadata matches the public current projection",npc.movement_actor("course",actor,true),read.movement)
	check("setup/body/ticket projections are read-only",[true,true,true,true],[read.sensory.is_read_only(),read.movement.is_read_only(),read.movement.body.is_read_only(),read.sensory.layout_ticket.request.is_read_only()])
	c.sensing._scope = "course"
	var public_motion: Dictionary = c.sensing.movement_read("course",actor)
	var borrowed_motion: Dictionary = c.sensing.runtime_movement_read("course",actor)
	check("existing movement bundle retains editable actor metadata",false,public_motion.actor.is_read_only())
	check("explicit runtime movement bundle borrows immutable metadata",true,borrowed_motion.actor.is_read_only())
	public_motion.actor.level = 90
	check("editing a public movement bundle cannot change bound setup",3,read.movement.level)
	check("borrowed movement preserves live vital and intent results",[public_motion.vital,public_motion.intent],[borrowed_motion.vital,borrowed_motion.intent])
	var custom_sense := CustomSensing.new(c)
	check("derived sensing keeps its original movement override",{"custom":true},custom_sense.runtime_movement_read("course",actor))
	check("derived movement read dispatch remains exact",1,custom_sense.calls)
	var character: RefCounted = c.actors.runtime_read("course",actor)
	check("CHAR port sees current voluntary/living state",CharacterRead.LIVING|CharacterRead.VOLUNTARY,character.encounter_status())
	check("narrow current attack facts equal public facts",c.actors.attack_capabilities("course",actor),character.attack_capabilities())
	var record: Dictionary = c.actors._actors[actor].record
	check("scheduler reads the current actor only",[true,false,false],[c.actors.scheduling_voluntary("course",actor),c.actors.scheduling_voluntary("stale",actor),c.actors.scheduling_voluntary("course","ghost")])
	record.current.fatigue = 0
	check("exhaustion forces scheduling",false,c.actors.scheduling_voluntary("course",actor))
	check("fatigue changes are visible without rebuilding the port",[CharacterRead.LIVING,CharacterRead.LIVING],[character.encounter_status(),character.waiting_status()])
	record.current.fatigue = 10; record.lethal = {"active":{"request":"unfinished"}}
	check("unfinished lethal work forces scheduling",false,c.actors.scheduling_voluntary("course",actor))
	check("unfinished lethal work prevents voluntary action",[CharacterRead.LIVING,CharacterRead.LIVING],[character.encounter_status(),character.waiting_status()])
	record.lethal.clear(); record.current.health = 0
	check("dead actor cannot pass the voluntary check",false,c.actors.scheduling_voluntary("course",actor))
	check("current death is visible immediately",[0,0],[character.encounter_status(),character.waiting_status()])
	record.current.health = 10; record.obligations.append({"owner":"unsupported"})
	check("unsupported obligation forces scheduling",false,c.actors.scheduling_voluntary("course",actor))
	check("unsupported source obligations cannot use a cached success",[CharacterRead.UNSUPPORTED,CharacterRead.UNSUPPORTED],[character.encounter_status(),character.waiting_status()])
	record.obligations.clear()
	record.vitals = {"pending_count":1}; record.activity = {"resolved_count":0}
	check("pending activity forces scheduling",false,c.actors.scheduling_voluntary("course",actor))
	check("unfinished depletion immediately freezes both reads",[CharacterRead.LIVING,CharacterRead.LIVING],[character.encounter_status(),character.waiting_status()])
	record.activity.resolved_count = 1
	check("recovery is immediately visible to scheduler",true,c.actors.scheduling_voluntary("course",actor))
	check("resolved depletion restores current eligibility",[3,3],[character.encounter_status(),character.waiting_status()])
	record.erase("vitals"); record.erase("activity")
	var speed: Dictionary = c.actors._actors[actor].derived.attributes.speed
	speed.live = 0
	check("current zero Speed remains valid",[c.actors.attack_capabilities("course",actor),3],[character.attack_capabilities(),character.waiting_status()])
	speed.permanent = 0
	check("invalid permanent Speed rejects waiting",CharacterRead.UNSUPPORTED,character.waiting_status())
	speed.live = 50; speed.permanent = 50
	resident.available = false
	check("current roster observes unavailable",[],npc.sensory_roster("course"))
	check("availability change invalidates held NPC port",false,read.current())
	check("unavailable actor cannot reacquire a port",null,npc.runtime_actor("course",actor))
	check("invalidated setup releases its retained metadata",{},read.sensory)
	resident.available = true; read = npc.runtime_actor("course",actor)
	resident.activated = false
	check("activation replacement invalidates the immutable view",false,read.current())
	check("next operation sees current activation",false,npc.runtime_actor("course",actor).sensory.activated)
	c.sensing._scope = "course"
	check("ordinary sensing still rejects unactivated setup",false,c.sensing._actor(actor).ok)
	resident.activated = true; read = npc.runtime_actor("course",actor)
	grant(c,requester,[])
	check("requester replacement retires existing setup immediately",[false,{}],[read.current(),read.movement])
	check("revoked requester cannot acquire setup",null,npc.runtime_actor("course",actor))
	grant(c,requester,[actor]); read = npc.runtime_actor("course",actor)
	c._enemy_requesters[requester.get_instance_id()].contexts.dungeon.clear()
	check("same directory roster observes slot revocation",[],npc.sensory_roster("course"))
	check("live slot revocation is visible even on the same directory",false,read.current())
	check("slot revocation also fails current point admission",false,npc.sensory_actor("course",actor).ok)
	grant(c,requester,[actor]); read = npc.runtime_actor("course",actor)
	c.gates.safe = false
	check("fresh unsafe authority cannot use a bound setup",false,read.current())
	c.gates.safe = true; c._operation = {"id":"replacement"}
	check("fresh busy authority cannot use a bound setup",false,read.current())
	c._operation.clear(); definitions._active.ticket = 2
	check("changed content invalidates immutable metadata",false,read.current())
	check("stale content does not mint another port",null,npc.runtime_actor("course",actor))
	definitions._active.ticket = 1
	check("native-only binding setup publishes",true,c._bind_enemy_requesters([]).ok)
	npc.persistence._published = {"scope":"course"}; read = npc.runtime_actor("course",actor)
	check("native admission after requester removal",[actor],npc.sensory_roster("course"))
	check("actual native scope admits without a requester",true,read != null and read.current())
	c.gates.safe = false
	check("native availability preserves its existing covered semantics",true,read.current())
	c.gates.safe = true; npc.persistence._published.clear()
	check("retired native roster",[],npc.sensory_roster("course"))
	check("native publication retirement is visible immediately",false,read.current())
	grant(c,requester,[actor]); read = npc.runtime_actor("course",actor)
	var replacement: Dictionary = resident.duplicate(true); replacement.archetype.attack = "mod-attack"; npc._residents["spawn-a"] = replacement
	check("owner record replacement invalidates held metadata",false,read.current())
	check("new resolved setup retains the authored profile", "mod-attack",npc.runtime_actor("course",actor).movement.attack)
	read = npc.runtime_actor("course",actor); npc._defeated[actor] = {}
	check("defeat retires roster membership",[],npc.sensory_roster("course"))
	check("defeat blocks a current handle immediately",false,read.current()); npc._defeated.clear()
	var observed := []
	var observe := func(_previous: Dictionary, _current: Dictionary, _reason: String):
		observed.append([read.current(),character.encounter_status()])
	c.state_changed.connect(observe)
	c._commit({"session":"other"},"runtime port retirement")
	check("session replacement invalidates NPC and CHAR ports",[false,CharacterRead.STALE],[read.current(),character.encounter_status()])
	check("scope observers see retired ports",[[false,CharacterRead.STALE]],observed)
	c.state_changed.disconnect(observe)
	c._commit({"session":"course"},"runtime port fixture")
	character = c.actors.runtime_read("course",actor)
	var old_char: RefCounted = c.actors; var custom_char := CustomActors.new(c); c.actors = custom_char
	check("derived CHAR retains ordinary dispatch",null,custom_char.runtime_read("course",actor))
	check("owner replacement invalidates existing CHAR read",CharacterRead.STALE,character.encounter_status())
	c.actors = old_char; custom_char.dispose()
	var custom_npc := CustomNPC.new(c); c.enemies = custom_npc
	check("derived NPC does not inherit runtime opt-in",null,custom_npc.runtime_actor("course",actor))
	c.sensing._scope = "course"
	check("ordinary sensing still invokes custom NPC query","custom",c.sensing._actor(actor).team)
	check("custom NPC callback count remains exact",1,custom_npc.calls)
	c.enemies = npc; c.dispose()
	check("CHAR disposal retires held ports",CharacterRead.STALE,character.encounter_status())
	check("CORE disposal releases current NPC ports",{},npc._runtime_reads)
	finish()
func finish() -> void:
	print(JSON.stringify({"suite":"npc-runtime-read","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
