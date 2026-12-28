extends RefCounted
## NPC dynamic construction grant shared with the visit's ambient provider.
## Only private, checked, full-body candidates can enter the ITEM callback.
const SLOTS := ["summon-rose","summon-skull"]
const RADIUS := 12.0
const PLACEMENT := {"min_metres":1.5,"max_metres":5.0,"attempts":24}
var _ambient: WeakRef
var _work := {}
var living := {} # Derived current membership only, rebuilt from resident slots.

func _init(ambient: RefCounted) -> void: _ambient = weakref(ambient)
func core() -> RefCounted: return _ambient.get_ref()._core.get_ref()
func retire() -> void:
	_finish()
	living.clear()

func pending() -> bool: return _work.has("hold")

func _retain() -> void:
	if pending(): return
	_work.hold = core().gates.acquire("summon-recovery",_work.request.session,["simulation","input","save","admission"])

func _finish() -> void:
	var old := _work
	_work = {}
	if old.has("hold") and old.request.session==core().gates.session: core().gates.release(old.hold,"summon-recovery")

func recover() -> Dictionary:
	if not pending() or _work.get("busy",false): return {"ok":false}
	if _work.get("cancel",false): return _cancel()
	return resume()
func permitted(request: Dictionary) -> bool:
	return _work.get("request")==request and request.layout_ticket==core().world._ticket and request.session==core().gates.session
func nearest(radius := RADIUS) -> Dictionary:
	var c := core()
	var scope: String = c.gates.session
	var ticket: Dictionary = c.world._ticket
	if ticket.is_empty() or c.world.population.state.is_empty(): return {}
	var player: Dictionary = c.placement.sensory_pose(scope,ticket)
	if not player.ok: return {}
	var best := {}
	var limit: float = radius*radius
	for id: String in c.enemies.sensory_roster(scope):
		if living.has(id): continue
		var pose: Dictionary = c.enemies.placement.sensory_pose(scope,id,ticket)
		if not pose.ok: continue
		var squared: float = pose.position.distance_squared_to(player.position)
		if squared>limit or (squared==limit and (best.is_empty() or id>=best.actor)): continue
		var state: Dictionary = c.enemies._residents.get(c.enemies._actors.get(id,""),{})
		if state.is_empty() or state.archetype.policy not in ["monster","class","watch"]: continue
		best = {"actor":id,"type":state.get("form",{}).get("id",state.request.archetype)}
		limit = squared
	return best

func use(owner: RefCounted, actor: String, item: Dictionary, power: Dictionary) -> Dictionary:
	var c := core()
	var npc: RefCounted = c.enemies
	var ambient: RefCounted = _ambient.get_ref()
	if owner!=c.items.enchantments or actor!=c.player_actor or not _work.is_empty() or npc._busy or ambient._dispatching or not ambient._pending.is_empty(): return owner.fail()
	if item.condition<power.cost: return {"ok":false,"kind":"insufficient_condition","reason":"The item is too worn to use."}
	var radius := float(power.get("range",RADIUS))
	var chosen := nearest(radius)
	if chosen.is_empty(): return {"ok":true,"kind":"summon-empty"}
	var operation: String = power.trigger+"-enemy-"+str(npc._serial+1)
	var request := {"session":c.gates.session,"operation":operation,"context":ambient.CONTEXT,"slot":"summon-"+power.trigger,"archetype":"dungeon-daedroth" if power.trigger=="rose" else chosen.type,"layout_ticket":c.world._ticket.duplicate(true)}
	var intent := {"session":request.session,"actor":actor,"id":item.id,"power":item.state.provenance.power,"operation":operation,"outcome":operation,"amount":power.cost,"revision":item.revision}
	_work = {"request":request,"intent":intent}
	var prepared: Dictionary = npc.request(ambient,request)
	if not prepared.get("prepared_summon",false):
		_cancel()
		return {"ok":true,"kind":"summon-blocked","reason":prepared.get("reason",""),"checks":prepared.get("attempts",[]).map(func(row): return row.kind)} if prepared.get("kind")=="exhausted" else prepared
	_work.actor = prepared.actor
	var key: String = c.items._id_key(item.id)
	if not permitted(request) or c.items._possessions.get(key)!=item or nearest(radius)!=chosen:
		_cancel()
		return owner.fail()
	return resume()

func _cancel() -> Dictionary:
	var c := core()
	var npc: RefCounted = c.enemies
	var r: Dictionary = _work.request
	_work.cancel = true
	if npc._operations.has(r.operation):
		var s: Dictionary = npc._operations[r.operation]
		npc.cancel(_ambient.get_ref(),r.session,r.operation)
		if not npc._terminal(s) or not c.items.utility.discard_candidate(npc,s).ok or not npc.release_construction(_ambient.get_ref(),r.session,r.operation).ok:
			_retain()
			return {"ok":false}
	_finish()
	return {"ok":true}

func resume() -> Dictionary:
	var c := core()
	var owner: RefCounted = c.items.enchantments
	if _work.is_empty() or _work.get("busy",false) or not permitted(_work.request) or not _work.has("actor"): return owner.fail()
	_work.busy = true
	var current := _work
	var paid: Dictionary = owner._pay(current.intent,_publish)
	if not is_same(current,_work): return owner.fail()
	_work.busy = false
	if not paid.ok:
		if not paid.get("committed",false) and not _work.get("registered",false) and not pending(): _cancel()
		else: _retain()
		return paid
	var result := {"ok":true,"kind":"summoned","actor":_work.actor,"cost":paid.applied}
	_finish()
	return result

func _publish() -> Dictionary:
	var c := core()
	var npc: RefCounted = c.enemies
	if _work.is_empty() or not permitted(_work.request) or not c.items.enchantments.wear_current(_work.intent): return {"ok":false}
	if not _work.get("registered",false):
		var candidate: Dictionary = npc._operations.get(_work.request.operation,{})
		if candidate.get("phase")!="prepared-summon": return {"ok":false}
		npc._busy = true
		var current := _work
		var result: Dictionary = npc._publish(candidate) if candidate.registered else npc._register(candidate,candidate.physical_request)
		npc._busy = false
		if not is_same(current,_work): return {"ok":false}
		if not result.get("activated",false): return result
		_work.registered = true
	var prepared: Dictionary = c.sensing.relevance.prepare(npc.sensory_roster(_work.request.session))
	if not prepared.ok: return prepared
	return c.enemy_spells._prepare_grant(_work.actor)
