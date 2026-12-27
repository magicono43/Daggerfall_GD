extends RefCounted
## Stable QUEST member -> NPC actor. A layout exit parks current CHAR and ITEM
## facts. Only the world body and target bindings are created on re-entry.
var _npc: WeakRef
var constructing := {}
var members := {}
var actors := {}
var parked := {}
# Only while NPC still holds unfinished construction. Keep its exact
# authorized placement so a fallback cannot inherit the original work.
var unfinished := {}
var suppressed := {}
var released_bodies := {} # Detached after quest cleanup, until next ordinary visit.

func _init(owner: RefCounted) -> void:
	_npc = weakref(owner)

func native_bindings() -> Array:
	var rows := []
	for key in members:
		rows.append({"instance":key[0],"place":key[1],"member":key[2],"actor":members[key].actor,"source":members[key].get("source","")})
	return rows

func restore_members(saved: Array) -> bool:
	var npc: RefCounted = _npc.get_ref()
	var c: RefCounted = npc._core.get_ref()
	if not members.is_empty() or not suppressed.is_empty(): return false
	for row in saved:
		var key := [row.instance,row.place,row.member]
		var operation := "quest-"+JSON.stringify(key).sha256_text()
		var s: Dictionary = npc._residents.get(operation,{})
		if npc._actors.get(row.actor)!=operation or s.get("actor")!=row.actor or s.owner.get_ref()!=c.quests: return false
		var member := {"actor":row.actor}
		if row.source!="":
			var fact: Dictionary = c.world.population.state.sources.get(row.source,{})
			if fact.get("reason")!="quest-replacement" or suppressed.has(row.source): return false
			suppressed[row.source] = fact
			member.source = row.source
		members[key] = member
		actors[row.actor] = key
	return true

func retire() -> void:
	constructing.clear()
	members.clear()
	actors.clear()
	parked.clear()
	unfinished.clear()
	suppressed.clear()
	released_bodies.clear()

func bound(actor: String) -> bool:
	return actors.has(actor)

func inspect_slot(loc: RefCounted, request: Dictionary, report: Dictionary) -> Dictionary:
	var npc: RefCounted = _npc.get_ref()
	var c: RefCounted = npc._core.get_ref()
	if loc!=c.quest_members or npc._busy: return {}
	var slot: Dictionary = request.slot
	var key := [request.instance,request.place,request.member]
	if unfinished.has(key) and unfinished[key].slot!=slot: return {}
	var prior: Dictionary = members.get(key,{})
	if prior.has("actor") and c.corpses.parked.has(prior.actor):
		var active: Dictionary = c.quests._instances[request.instance].state.sites[request.place].links
		if active.get(request.member)!=slot or not _restore_body(c,prior.actor): return {}
	if prior.has("actor") and npc._defeated.has(prior.actor): return {"request":request,"bound":true}
	if slot.mode=="replace":
		if prior.has("source"):
			if not suppressed.has(prior.source): return {}
			report.merge({"owner":"NPC","occupant":prior.actor,"defeated":false,"reserved":false,"looted":false})
			return report
		for source: Dictionary in c.world.population.state.sources.values():
			if source.identity.placement!=slot.placement or source.identity.record!=slot.record: continue
			var actor: String = source.actor
			var original: Dictionary = npc._residents.get(npc._actors.get(actor,""),{})
			if source.status!="assigned" or actor.is_empty() or original.is_empty() or original.request.slot!=source.id: return {}
			if unfinished.has(key) and unfinished[key].occupant!=actor: return {}
			if original.request.layout_ticket!=c.world._ticket or not original.available or not npc.placement._bodies.has(actor): return {}
			report.merge({"owner":"NPC","occupant":actor,"source":source.id,"operation":original.request.operation,
				"defeated":npc._defeated.has(actor),"looted":c.corpses._deaths.has(actor),
				"reserved":bound(actor) or suppressed.has(source.id) or npc._banished.has(actor),
				"custody":_inventory_revision(c,original),"pose":npc.placement._pose_versions.get(actor,0),"body":npc.placement._bodies[actor].node.get_instance_id()})
			return report
		return {}
	# Never advance generation while a known attached body occupies the marker.
	for row: Dictionary in loc.rows.values():
		if row.has("body") and row.request.slot.position==slot.position and loc.live(row) and row.body.collision_layer!=0:
			report.free = false
	return report

func _inventory_revision(c: RefCounted, resident: Dictionary) -> int:
	if not resident.has("inventory"): return 0
	var key: String = c.items._id_key(resident.inventory)
	return c.items.collections._containers.get(key,{}).get("revision",-1)

## MOVE excludes only the compared body, only during this construction.
## The original stays registered and fully collidable for every other read.
func exclude(r: Dictionary) -> Array[RID]:
	var excluded: Array[RID] = []
	if constructing.is_empty() or r.get("operation")!=constructing.request.operation: return excluded
	var report: Dictionary = constructing.report
	if report.has("source") and matches(constructing.request):
		var npc: RefCounted = _npc.get_ref()
		excluded.append(npc.placement._bodies[report.occupant].node.get_rid())
	return excluded

func matches(request: Dictionary) -> bool:
	if constructing.get("request")!=request: return false
	var npc: RefCounted = _npc.get_ref()
	var c: RefCounted = npc._core.get_ref()
	var req: Dictionary = constructing.member
	if not c.quest_members._current(req) or request.layout_ticket!=c.world._ticket or constructing.report.revision!=c.quest_members._revision: return false
	if req.slot.mode!="point" and not c.quests.sites._valid_marker(req.slot): return false
	var report: Dictionary = constructing.report
	if not report.has("source"): return true
	var actor: String = report.occupant
	var resident: Dictionary = npc._residents.get(report.operation,{})
	var body: Dictionary = npc.placement._bodies.get(actor,{})
	var source: Dictionary = c.world.population.state.sources.get(report.source,{})
	if source.get("actor")!=actor or source.get("status")!="assigned" or npc._actors.get(actor)!=report.operation or not resident.get("available",false): return false
	if bound(actor) or suppressed.has(report.source) or npc._banished.has(actor) or npc._defeated.has(actor) or c.corpses._deaths.has(actor): return false
	return _inventory_revision(c,resident)==report.custody and npc.placement._pose_versions.get(actor,0)==report.pose and is_instance_valid(body.get("node")) and body.node.get_instance_id()==report.body

static func slot_source(layout: String,slot: Dictionary,archetype: String) -> Dictionary:
	return {"layout":layout,"placement":slot.get("placement",""),"record":slot.get("record",""),
		"archetypes":[archetype],"required":true,"support":{"lift":0.35,"depth":2.85},
		"poses":[{"sole":slot.position,"forward":[0,0,-1]}]}

func place(loc: RefCounted, request: Dictionary, report: Dictionary, spec: Dictionary, actor: String) -> Dictionary:
	var npc: RefCounted = _npc.get_ref()
	var c: RefCounted = npc._core.get_ref()
	var key := [request.instance,request.place,request.member]
	if loc!=c.quest_members or not constructing.is_empty() or not c.quests._busy or report!=loc.inspect_slot(request): return {"ok":false}
	if c.quests.sites.status(request.slot,report)!="free": return {"ok":false}
	if not actor.is_empty():
		if members.get(key,{}).get("actor")!=actor: return {"ok":false}
		return _resume(c,npc,actor,request)
	var slot: Dictionary = request.slot
	var id := "quest-"+JSON.stringify(key).sha256_text()
	if not c.quest_enemy_slot(npc,id,true): return {"ok":false}
	var req := {"session":request.session,"operation":id,"context":"quest-member","slot":id,"archetype":spec.archetype,"layout_ticket":c.world._ticket.duplicate(true)}
	var source := slot_source(request.layout,slot,spec.archetype)
	constructing = {"member":request,"request":req,"source":{"ok":true,"record":{"value":source}},"key":key,"report":report}
	var result: Dictionary = npc.request(c.quests,req)
	constructing = {}
	if not result.ok:
		if not npc.release_construction(c.quests,request.session,id).ok:
			unfinished[key] = {"slot":slot.duplicate(true),"occupant":report.get("occupant","")}
			return {"ok":false,"kind":"unfinished"}
		unfinished.erase(key)
		c.quest_enemy_slot(npc,id,false)
		return result
	return {"ok":true,"actor":result.actor}

## Synchronous publication before availability callbacks. Retired originals
## remain in visit custody until the ordinary visit disposition.
func published(s: Dictionary) -> void:
	var npc: RefCounted = _npc.get_ref()
	var c: RefCounted = npc._core.get_ref()
	var report: Dictionary = constructing.report
	var member := {"actor":s.actor}
	if report.has("source"):
		var original: Dictionary = npc._residents[report.operation]
		npc._close(original,"quest-dormant","replaced")
		member.source = report.source
		var record: Dictionary = c.world.population.state.sources[report.source].duplicate(true)
		record.actor = ""
		record.status = "absent"
		record.reason = "quest-replacement"
		suppressed[report.source] = record
		c.world.population.state.sources[report.source] = record
	unfinished.erase(constructing.key)
	members[constructing.key] = member
	actors[s.actor] = constructing.key
	# QUEST must see its new actor before any availability observer can act.
	c.quests.deaths.bound(self,constructing.key,s.actor)

func park(s: Dictionary) -> void:
	var npc: RefCounted = _npc.get_ref()
	npc._close(s,"quest-dormant","unloaded")
	parked[s.actor] = s

func _resume(c: RefCounted, npc: RefCounted, actor: String, request: Dictionary) -> Dictionary:
	var s: Dictionary = parked.get(actor,{})
	if s.is_empty() or s.request.session!=request.session or s.content!=c.actors.definitions.content_ticket() or not c.actors.enemy_construction_present(request.session,actor): return {"ok":false}
	var r: Dictionary = s.request
	r.layout_ticket = c.world._ticket.duplicate(true)
	var movement: Dictionary = c.actors.definitions.query("npc.movement","profiles",s.archetype.get("movement","stock"))
	if not movement.ok: return {"ok":false}
	var physical := {"actor":actor,"session":r.session,"operation":r.operation,"content":s.content,"layout_ticket":r.layout_ticket,"surface":movement.record.value.surface}
	var pos: Array = request.slot.position
	var point := Vector3(pos[0],pos[1],pos[2])
	npc._residents[r.operation] = s
	npc._instances[actor] = r.operation
	var ready: Dictionary = npc.placement.ground_source(physical,s.body,point,s.slot.support)
	if ready.ok:
		ready = npc.placement.commit(physical,s.body,ready.sole,Vector3.FORWARD,func(_r): return {"ok":parked.has(actor) and c.quests.current()})
	if ready.ok: ready = npc.placement.recheck(physical)
	npc.placement.release_construction(r)
	if not ready.ok:
		npc.placement.remove(r.session,actor)
		npc._residents.erase(r.operation)
		npc._instances.erase(actor)
		return ready
	parked.erase(actor)
	s.available = true
	s.activated = true
	npc._actors[actor] = r.operation
	npc._ordered_actors.clear()
	npc._visual_revision += 1
	npc.actor_available.emit(npc._availability(s,"restoration"))
	return {"ok":true,"actor":actor}

func _restore_body(c: RefCounted, actor: String) -> bool:
	var npc: RefCounted = _npc.get_ref()
	if not parked.has(actor) or not c.corpses.reattach(self,actor,c.world._ticket): return false
	var s: Dictionary = parked[actor]
	var d: Dictionary = c.corpses._deaths[actor]
	s.request.layout_ticket = c.world._ticket.duplicate(true)
	npc._residents[s.request.operation] = s
	npc._instances[actor] = s.request.operation
	npc._actors[actor] = s.request.operation
	npc._defeated[actor] = {"session":d.session,"actor":actor,"event":d.event.duplicate()}
	s.available = true
	parked.erase(actor)
	npc._ordered_actors.clear()
	npc._visual_revision += 1
	c.corpses.changed.emit(c.corpses.projection(d.session,actor))
	return true

func restore_released(loc: RefCounted) -> void:
	var c: RefCounted = _npc.get_ref()._core.get_ref()
	if loc!=c.quest_members: return
	for actor: String in released_bodies.keys():
		if released_bodies[actor]==c.world._ticket.request.layout and _restore_body(c,actor):
			released_bodies.erase(actor)

func release(loc: RefCounted, key: Array) -> bool:
	var npc: RefCounted = _npc.get_ref()
	var c: RefCounted = npc._core.get_ref()
	if loc!=c.quest_members or not c.quests._busy: return false
	if unfinished.has(key): return false
	if not members.has(key): return true
	var member: Dictionary = members[key]
	if npc._busy or actors.get(member.actor)!=key: return false
	# Living residents and corpses stay with the visit. Neither grants credit.
	if c.corpses.parked.has(member.actor):
		if not parked.has(member.actor): return false
		released_bodies[member.actor] = parked[member.actor].request.layout_ticket.request.layout
	elif parked.has(member.actor):
		var s: Dictionary = parked[member.actor]
		if not c.items.visit_custody.release_parked(self,s.actor): return false
		npc._close(s,"retired","released while away")
		parked.erase(s.actor)
	elif not npc._instances.has(member.actor): return false
	if member.has("source"): suppressed.erase(member.source)
	actors.erase(member.actor)
	members.erase(key)
	return true
