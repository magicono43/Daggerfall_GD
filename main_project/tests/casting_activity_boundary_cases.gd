extends SceneTree
## Stock MAGIC owns caster/recipient write barriers. Idle cast phases must not
## flush unrelated performed MOVE each tick; unqualified providers stay guarded.
const Casting = preload("res://scripts/magic/casting.gd")
const Health = preload("res://scripts/magic/health_effects.gd")
var checks := 0
var failures := []
class Boundary extends RefCounted:
	var actors := []
	func magic_actor_boundary(request: Dictionary) -> Dictionary:
		actors.append(request.actor)
		return {"ok":false,"reason":"Actual performed activity remains unfinished."}
class Definitions extends RefCounted:
	func content_ticket() -> int: return 1
class Core extends RefCounted:
	signal state_changed(previous: Dictionary, current: Dictionary, reason: String)
	var player_actor := "player"
	var provider := Boundary.new()
	var health_effects: RefCounted
	var magic := {"definitions":Definitions.new()}
	func snapshot() -> Dictionary: return {"session":"course","status":"alive"}
class CustomHealth extends Health:
	pass
class CustomCasting extends Casting:
	pass
class RecordingReceiver extends RefCounted:
	pass
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func _init() -> void: call_deferred("run")
func run() -> void:
	var core := Core.new(); var casting := Casting.new(core); var health := Health.new(core)
	core.health_effects = health; casting.bind_health_receiver(health); casting._scope = "course"
	check("no cast needs no player flush",false,casting.requires_actor_boundary())
	casting._casts = {"npc":{"phase":"windup"}}
	check("stock wind-up keeps unrelated MOVE batching",false,casting.requires_actor_boundary())
	casting._casts.npc.phase = "recovery"
	check("stock recovery keeps unrelated MOVE batching",false,casting.requires_actor_boundary())
	casting._casts.clear(); casting._flights = {"flight":{}}
	check("stock flight keeps unrelated MOVE batching",false,casting.requires_actor_boundary())
	casting._controlled = true
	check("controlled receiver retains conservative flush",true,casting.requires_actor_boundary())
	casting._controlled = false
	var custom := CustomHealth.new(core); casting._receiver = weakref(custom)
	check("derived receiver does not inherit boundary opt-in",false,custom.owns_actor_boundaries())
	check("derived receiver retains its legacy barrier",true,casting.requires_actor_boundary())
	var recording := RecordingReceiver.new(); casting._receiver = weakref(recording)
	check("older receiver without capability retains barrier",true,casting.requires_actor_boundary())
	casting._receiver = null
	check("unavailable receiver cannot skip the barrier",true,casting.requires_actor_boundary())
	var custom_casting := CustomCasting.new(core); custom_casting._flights = {"flight":{}}; custom_casting._receiver = weakref(health)
	check("derived casting owner retains conservative dispatch",true,custom_casting.requires_actor_boundary())
	casting._receiver = weakref(health); casting._flights.clear()
	for actor: String in ["player","npc"]:
		var cast := {"id":"cast-"+actor,"actor":actor,"selection":{"session":"course"}}
		casting._casts = {actor:cast}
		check("actual caster write requires successful boundary "+actor,false,casting._release(cast).ok)
		check("caster rejection keeps payment unstarted "+actor,{},casting._work)
		check("caster boundary addresses the actual caster "+actor,actor,core.provider.actors.back())
	health._content = 1; health._models = {"damage":{"action":"damage"}}
	var state := {"current":{"phase":"intake","target":"player"}}
	var payload := {"session":"course","selection":{"settings":{}}}
	for i in 2:
		check("recipient intake/retry requires fresh activity boundary "+str(i),false,health._entry(state,payload,{"effect":"damage"}).ok)
		check("recipient boundary addresses the real target "+str(i),"player",core.provider.actors.back())
		check("failed recipient boundary commits no request "+str(i),false,state.current.has("request"))
	core.health_effects = null
	print(JSON.stringify({"suite":"casting-activity-boundary","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
