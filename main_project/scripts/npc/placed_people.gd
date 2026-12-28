extends RefCounted
## NPC-004. A room drafts identities against this branch's current counter.
## Only a committed crossing publishes new facts. Retiring LOC releases the
## physical incarnation, not the person, their name, or a current obligation.
const Policy = preload("res://scripts/data/placed_policy.gd")
const Buildings = preload("res://scripts/world/building_routes.gd")
const Access = preload("res://scripts/econ/provider_access.gd")
var _core: WeakRef
var shell: WeakRef
var persistence: RefCounted
var serial := 0
var revision := 0
var people := {}
var generated := {}
var origins := {}
var changes := {}
var restrictions := {}
var _scoped := {}
var _planned := {}
var _replacements := {}
var reservations := {}
var live: RefCounted
var _ticket := {}
var _incarnation := ""
var _scope := ""
var _consumer: WeakRef
var _choice := {}
var guild := preload("res://scripts/npc/guild_visit.gd").new(self)
var _sequence := 0
var _dispatching := false
var _time_dirty := false
var _by_actor := {}
var _factions := {}

func _init(core: RefCounted) -> void:
	_core = weakref(core)
	persistence = preload("res://scripts/npc/placed_native.gd").new(self)

func retire(_session: String) -> void:
	_clear()
	serial = 0
	revision = 0
	people = {}
	generated = {}
	origins = {}
	changes = {}
	restrictions = {}
	_scoped.clear()
	_planned = {}
	_replacements.clear()
	reservations = {}
	_factions = {}
	_consumer = null
	_scope = ""
	persistence.retire()

func _clear() -> void:
	guild.close()
	live = null
	_ticket = {}
	_choice = {}
	_by_actor = {}
	_time_dirty = false

static func origin(room: Array, key: String, role: String) -> String:
	return (key if key.begins_with("packs/") else Policy.address(room)+"|"+key)+"|"+role

func _assign(room: RefCounted, row: Dictionary, role: String, look: Dictionary, faction: Dictionary) -> Dictionary:
	var key := origin(room.room,row.key,role)
	var id: String = origins.get(key,"")
	var known: Dictionary = people.get(id,{})
	var assigned: String = look.get("name","")
	var bank: String = look.get("bank",room.profile.bank)
	var seed: int = row.seed
	if assigned.is_empty() and faction.get("type")==4: assigned = faction.name
	if not known.is_empty():
		if known.host!=room.host or known.record!=row.record or known.source!=row.source or known.role!=role:
			return room.failure(row.key,"actor source changed")
		assigned = known.name
		bank = known.bank
		seed = known.seed
	elif assigned.is_empty():
		if seed<0 or bank.is_empty(): return room.failure(row.key,"authored name or explicit generation inputs required")
		var parts: Variant = room.profile.banks.get(bank)
		if bank in Policy.Civil.PEOPLE:
			var defs: RefCounted = _core.get_ref().actors.definitions
			if not room.stock_parts.has(bank):
				var source: Dictionary = defs.point_query("char.biography",{"op":"banks","ids":[bank]})
				if not source.ok: return room.failure(row.key,"name bank unavailable "+bank)
				room.stock_parts.merge(source.banks)
			parts = room.stock_parts.get(bank)
		assigned = Policy.generate(bank,parts,seed,row.gender)
	else: bank = ""
	if assigned.strip_edges().is_empty() or assigned.length()>256: return room.failure(row.key,"invalid assigned name")
	if id.is_empty():
		room.next_serial += 1
		id = "placed-"+str(room.next_serial)
	var binding := {}
	if role=="original" and not row.service.is_empty():
		binding = {"id":row.service.id,"capability":row.service.capability,"owner":id if row.service.owner=="actor" else room.establishment,
			"provider":"original" in row.service.providers}
	if not known.is_empty() and known.service!=binding: return room.failure(row.key,"service binding changed")
	var fact := {"offset":known.get("offset",[]),"service":binding,"host":room.host,"room":room.room,"record":row.record,"key":row.key,"role":role,
		"source":row.source,"name":assigned,"bank":bank,"seed":seed,"gender":row.gender,"version":Policy.VERSION}
	return {"ok":true,"actor":id,"fact":fact}

func plan(room: RefCounted, key: String, spec: Dictionary, record: Dictionary) -> Dictionary:
	var registry: RefCounted = _core.get_ref().actors.definitions
	var faction_id := int(spec.get("faction",record.faction_id))
	var faction := Policy.Rules._faction(registry,faction_id) if faction_id>0 else {}
	if faction.is_empty() and faction_id>0: return room.failure(key,"missing faction "+str(faction_id))
	var affiliation := Policy.Rules.affiliation(registry,room,spec,faction_id)
	if not affiliation.ok: return room.failure(key,"missing affiliation")
	var seed := -1
	if record.has("address") and room.location_index>=0:
		seed = (int(record.address) ^ (room.building_key+room.location_index)) & 0xffffffff
	var source_art: Variant = record.resource if record.has("resource") else [record.texture.archive,record.texture.record]
	var row := {"key":key,"record":record.id,"slot":Policy.address(room.room)+"|"+key,
		"spec":spec,"source":room.source+record.id,"gender":1 if int(record.flags)&32 else 0,
		"seed":seed,"required":spec.get("required",true),"source_art":source_art,"art":spec.get("art",source_art),
		"faction":faction_id,"dialogue":spec.get("dialogue",true),"revision":0}
	var service := Policy.service(room.profile,room.rule,faction,faction_id,spec,registry)
	row.service = service
	row.affiliation = affiliation
	var principal := _assign(room,row,"original",spec,faction)
	if not principal.ok: return principal
	row.original = principal.actor
	row.actor = principal.actor
	row.provider = "original" in service.get("providers",[])
	row.baseline = {"actor":row.original,"art":row.art,"faction":row.faction,"dialogue":row.dialogue,"affiliation":affiliation}
	room.allocated[row.actor] = principal.fact
	if changes.has(row.actor):
		var change: Dictionary = changes[row.actor]
		if not spec.get("successors",{}).has(change.role) or (change.provider and change.role not in service.get("providers",[])):
			return room.failure(key,"successor authorization changed")
		var next := _successor(room,row,change.role)
		if not next.ok or next.actor!=change.actor: return room.failure(key,"replacement changed")
		row.merge(next.update,true)
		row.provider = change.provider
		room.allocated[row.actor] = next.fact
	row.flags = _flags(row.actor)
	row.offset = room.allocated[row.actor].offset
	return {"ok":true,"row":row}

func _successor(room: RefCounted, row: Dictionary, role: String) -> Dictionary:
	var spec: Dictionary = row.spec.successors[role]
	var id := int(spec.get("faction",0))
	var faction := Policy.Rules._faction(_core.get_ref().actors.definitions,id) if id>0 else {}
	if id>0 and faction.is_empty(): return room.failure(row.key,"successor faction unavailable")
	var affiliation := Policy.Rules.affiliation(_core.get_ref().actors.definitions,room,spec,id)
	if not affiliation.ok: return room.failure(row.key,"successor affiliation unavailable")
	var next := _assign(room,row,role,spec,faction)
	room.stock_parts = {}
	if not next.ok: return next
	next.update = {"actor":next.actor,"art":spec.get("art",row.source_art),"dialogue":spec.get("dialogue",true),
		"faction":id,"affiliation":affiliation,"flags":_flags(next.actor)}
	return next

func recheck(ticket: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	var loc: Node = c.world._assembly()
	var room: RefCounted = loc._map_runtime.get("people")
	if room==null or room.revision!=revision or loc._committed.get("ticket")!=ticket or room.room[0]!=c.world._state.location or room.version!=c.world._state.area.version:
		return {"ok":false,"reason":"Room assignment changed before activation."}
	var now := Buildings.hours(c,c.gates.session,room.region,room.rule)
	if now!=room.clock: return room.failure("clock","conditions changed")
	var player: Dictionary = c.placement.sensory_pose(c.gates.session,ticket)
	if not player.ok: return room.failure("landing","player pose unavailable")
	for row: Dictionary in room.rows.values():
		if not _binding(loc,ticket,row): return room.failure(row.key,"inactive layout binding")
		if row.active:
			var clear: Dictionary = room.pose(row,[row.point],player)
			if not clear.ok: return clear
	return {"ok":true}

func _binding(loc: Node, ticket: Dictionary, row: Dictionary) -> bool:
	var read: Dictionary = loc.binding(ticket,row.identity.placement,row.record)
	return read.ok and read.binding.identity==row.identity and read.activation==_core.get_ref().gates.session and read.activation_version==loc._committed.activation_version and read.layout_version==loc._committed.layout_version and read.content_ticket==loc.registry.content_ticket()

func bound(row: Dictionary) -> bool:
	var w: RefCounted = _core.get_ref().world
	if generated.has(row.actor): return is_same(_by_actor.get(row.actor),row) and _core.get_ref().quest_members.live(row)
	return live!=null and w._ticket==_ticket and _scope==w._scope and is_same(live.rows.get(row.key),row) and _binding(w._assembly(),_ticket,row)

func _publish(id: String, fact: Dictionary) -> void:
	people[id] = fact
	origins[origin(fact.room,fact.key,fact.role)] = id

func arrive(ticket: Dictionary, kind: String, restored := false) -> Dictionary:
	_clear()
	_scope = _core.get_ref().gates.session
	_incarnation = "%s/%s/%s" % [OS.get_process_id(),Time.get_ticks_usec(),revision]
	if kind!="building": return {"ok":true}
	var checked := recheck(ticket)
	if not checked.ok: return checked
	var loc: Node = _core.get_ref().world._assembly()
	var room: RefCounted = loc._map_runtime.people
	if restored and not persistence.matches(room): return room.failure("restore","missing or changed occupied actors")
	live = room
	_ticket = ticket.duplicate(true)
	for id: String in room.allocated: _publish(id,room.allocated[id])
	serial = room.next_serial
	room.allocated = {}
	for row: Dictionary in room.rows.values():
		_by_actor[row.actor] = row
		_factions[row.actor] = {"faction":row.faction,"affiliation":row.affiliation}
	revision += 1
	return {"ok":true}

func changed(row: Dictionary) -> void:
	revision += 1
	row.revision += 1
	if not generated.has(row.actor): live.project(_core.get_ref().world._assembly()._committed)

func time_changed(event: Dictionary) -> void:
	if live==null or event.session!=_scope or int(event.new)/3600000==int(event.old)/3600000: return
	_time_dirty = true
	_refresh()

func time_settled(event: Dictionary) -> void:
	if _time_dirty and event.get("session")==_scope: _refresh()

func _refresh() -> void:
	if live==null: return
	var now := Buildings.hours(_core.get_ref(),_scope,live.region,live.rule)
	if not now.ok: return
	live.clock = now
	_time_dirty = false
	for row: Dictionary in live.rows.values():
		live.reconcile(row)
		if not row.service.is_empty() or row.spec.has("presence"): row.revision += 1

func pending() -> bool:
	return live!=null and not live._pending.is_empty()

func step(dt: float) -> void:
	var c: RefCounted = _core.get_ref()
	if c.gates.simulation() and not c.world.crossing.busy() and _scope==c.gates.session:
		live.step(self,dt,shell.get_ref().view_camera)

func target(ticket: Dictionary, body: Object) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if not generated.is_empty() and ticket==c.world._ticket:
		var actor: String = c.quest_members.actor_at(body)
		if _by_actor.has(actor) and bound(_by_actor[actor]):
			var found: Dictionary = _by_actor[actor]
			return {"actor":actor,"slot":found.slot,"revision":found.revision,"incarnation":_incarnation,"activation":c.world._assembly()._committed.activation_version}
	if live==null or ticket!=_ticket or not live.bodies.has(body.get_instance_id()): return {}
	var row: Dictionary = live.rows[live.bodies[body.get_instance_id()]]
	if not live.probe.is_empty(): live.probe.lookups += 1
	if not row.active or row.body!=body or not bound(row): return {}
	return {"actor":row.actor,"slot":row.slot,"revision":row.revision,"incarnation":_incarnation,"activation":_core.get_ref().world._assembly()._committed.activation_version}

func current(t: Dictionary) -> bool:
	var row: Dictionary = _by_actor.get(t.get("actor"),{})
	return not row.is_empty() and t.get("session")==_scope and t.get("collider")==row.body.get_instance_id() and t.get("placed")==target(t.get("ticket",{}),row.body)

func spell_bodies(ctx: Dictionary) -> bool:
	for actor: String in _by_actor:
		var row: Dictionary = _by_actor[actor]
		if not row.active: continue
		if ctx.scope!=_scope or ctx.poses.has(actor) or not is_instance_valid(row.body): return false
		var token := target(ctx.ticket,row.body)
		if token.get("actor")!=actor or row.body.position!=row.point or row.body.get_child_count()!=1 or row.body.collision_layer==0: return false
		var collider := row.body.get_child(0) as CollisionShape3D
		if collider==null or collider.disabled or not collider.shape is CapsuleShape3D: return false
		var shape := collider.shape as CapsuleShape3D
		ctx.poses[actor] = {"person":token,"position":collider.global_position,"shape":{"height":shape.height,"radius":shape.radius},"rid":row.body.get_rid()}
		ctx.exclude.append(row.body.get_rid())
	return true

func bind_participant(owner: Object, scope: String, consumer: RefCounted) -> bool:
	var c: RefCounted = _core.get_ref()
	if owner==null or owner!=c.provider or scope.is_empty() or scope!=c.gates.session or _consumer!=null or consumer==null: return false
	for method in ["placed_request","placed_confirm","placed_observe"]:
		if not consumer.has_method(method): return false
	_consumer = weakref(consumer)
	return true

func _authorized(owner: Object) -> bool:
	var c: RefCounted = _core.get_ref()
	return _consumer!=null and owner!=null and _consumer.get_ref()==owner and _scope==c.gates.session and not c.world.crossing.busy() and not c._save_capture and not _dispatching

func quest_offer(owner: Object, offer: Dictionary) -> bool:
	return _authorized(owner) and not _choice.is_empty() and _choice==offer

func dispatching(owner: Object) -> bool:
	return _dispatching and _consumer!=null and _consumer.get_ref()==owner

## Staging predicts exactly one identity. No assignment, RNG, art change
## or service move until the existing atomic substitution has succeeded.
func plan_successor(owner: RefCounted, q: RefCounted, role: String, original: String) -> String:
	if owner!=_core.get_ref().quests or not owner._busy or not _planned.is_empty() or live==null: return ""
	var row: Dictionary = _by_actor.get(original,{})
	if row.is_empty() or not row.active or not bound(row) or row.original!=original or held(original) or changes.has(original): return ""
	for action in ["talk","grab"]:
		if reservations.has(original+"/"+action): return ""
	var b: Dictionary = q.definition.model.resources[role].bound
	var actor: String = origins.get(origin(b.room,b.key,b.successor),"placed-"+str(live.next_serial+1))
	if _by_actor.has(actor): return ""
	_planned = {"instance":q.state.instance,"actor":actor,"original":original,"role":role,"serial":live.next_serial,"ticket":_ticket.duplicate(true),"revision":row.revision}
	return actor

func _occupant(row: Dictionary) -> Dictionary:
	return {"session":_scope,"actor":row.actor,"collider":row.body.get_instance_id(),"placed":target(_ticket,row.body),"ticket":_ticket}

func commit_successor(owner: RefCounted, q: RefCounted) -> bool:
	if _planned.is_empty(): return true
	if owner!=_core.get_ref().quests or not owner._busy or q.state.instance!=_planned.instance or _ticket!=_planned.ticket or live==null or live.next_serial!=_planned.serial: return false
	var b: Dictionary = q.definition.model.resources[_planned.role].bound
	var row: Dictionary = _by_actor.get(_planned.original,{})
	if row.get("revision")!=_planned.revision or held(_planned.original): return false
	if not _substitute(_occupant(row),b.successor,b.original,b.service): return false
	_replacements[q.state.instance] = {"original":_planned.original,"actor":row.actor,"role":_planned.role}
	_planned = {}
	return true

func restore_original(owner: RefCounted, id: int) -> bool:
	var c: RefCounted = _core.get_ref()
	if owner!=c.quest_members or not c.quests._busy or not c.quests._cleanup.has(id): return false
	if not _replacements.has(id): return true
	var pair: Dictionary = _replacements[id]
	if changes.get(pair.original,{}).get("actor")!=pair.actor or held(pair.actor): return false
	var row: Dictionary = _by_actor.get(pair.actor,{})
	if row.is_empty():
		if live!=null and live.room==people[pair.actor].room: return false
		changes.erase(pair.original)
		revision += 1
	elif not _substitute(_occupant(row),"original","away","original" in row.service.get("providers",[])):
		return false
	_replacements.erase(id)
	return true

func generated_id(instance: int, role: String) -> String:
	return "quest-person-%d-%s"%[instance,role]

func stage_generated(owner: RefCounted, q: RefCounted) -> bool:
	for role: String in q.state.actors:
		var b: Dictionary = q.definition.model.resources[role].get("bound",{})
		if not b.has("name"): continue
		var id: String = q.state.actors[role]
		if owner!=_core.get_ref().quests or not owner._busy or id!=generated_id(q.state.instance,role) or people.has(id): return false
		generated[id] = q.state.instance
		people[id] = {"role":"generated","name":b.name,"room":[q.state.sites[b.place].site],"host":""}
	return true

func release_generated(q: RefCounted) -> void:
	if _planned.get("instance")==q.state.instance: _planned = {}
	for role: String in q.state.restrictions.keys():
		for flag: String in q.state.restrictions[role].keys():
			_contribute(q,role,flag,false)
	for id: String in q.state.actors.values():
		if generated.get(id)!=q.state.instance: continue
		_core.get_ref().conversation.forget(id)
		generated.erase(id)
		people.erase(id)
		_by_actor.erase(id)

func attach_generated(owner: RefCounted, row: Dictionary) -> bool:
	if owner!=_core.get_ref().quest_members or not generated.has(row.actor): return false
	_by_actor[row.actor] = row
	row.flags = _flags(row.actor)
	return true

func quest_people(selector: Dictionary) -> Array:
	var result := []
	if selector.has("slot"):
		var id: String = origins.get(origin(selector.room,selector.key,"original"),"")
		if not quest_person(id).is_empty(): result.append(id)
	elif selector.has("faction") and live!=null:
		for row: Dictionary in live.rows.values():
			var matches: bool = row.affiliation.id==selector.faction if selector.faction is String else row.faction==selector.faction
			if matches and row.active and bound(row): result.append(row.actor)
		result.sort()
	return result

func quest_name(scope: String, actor: String) -> String:
	if scope==_scope and generated.has(actor): return people[actor].name
	if scope!=_scope or quest_person(actor).is_empty(): return ""
	return people[actor].name

func quest_person(actor: String) -> Dictionary:
	if not people.has(actor) or not _factions.has(actor) or changes.has(actor): return {}
	var row: Dictionary = _by_actor.get(actor,{})
	var fact: Dictionary = people[actor]
	return _factions[actor].duplicate(true).merged({"room":fact.room.duplicate(),"host":fact.host,"loaded":not row.is_empty() and row.active and bound(row)})

## Stage the whole reservation set before binding. Competing task identities
## remain with QUEST. NPC owns one reservation per actual actor and action.
func quest_reserve(owner: RefCounted, actor: String, plan: Dictionary) -> bool:
	var c: RefCounted = _core.get_ref()
	if owner!=c.quests or _scope!=c.gates.session or (not people.has(actor) and _planned.get("actor")!=actor) or _dispatching or c._save_capture or c.world.crossing.busy(): return false
	for action: String in plan:
		if action not in ["talk","grab"] or plan[action] not in ["observe","replace"] or reservations.has(actor+"/"+action): return false
	if _consumer==null and not bind_participant(c.provider,_scope,owner): return false
	if not _authorized(owner): return false
	for action: String in plan:
		if not reserve(owner,actor,action,"quest-runtime",plan[action]): return false
	return true

func release_quest(owner: RefCounted, actor: String, action: String) -> void:
	if owner!=_core.get_ref().quests or not reserve(owner,actor,action,"quest-runtime","release"): return
	if _choice.get("actor")==actor and _choice.get("action")==action: _choice = {}
	if reservations.is_empty() and _choice.is_empty(): _consumer = null

func held(actor: String) -> bool:
	return _choice.get("actor")==actor

func cancel(owner: Object, offer: Dictionary) -> bool:
	if not _authorized(owner) or _choice.is_empty() or offer!=_choice: return false
	_choice = {}
	return true

func restrict_actor(owner: Object, actor: String, flag: String, on: bool) -> bool:
	if not _authorized(owner) or not people.has(actor) or flag not in Policy.FLAGS+["hidden","muted","member","after-hours","qualified"]: return false
	var flags: Dictionary = restrictions.get(actor,{})
	if on: flags[flag] = true
	else: flags.erase(flag)
	if flags.is_empty(): restrictions.erase(actor)
	else: restrictions[actor] = flags
	_refresh_flags(actor)
	return true

func _flags(actor: String) -> Dictionary:
	var flags: Dictionary = restrictions.get(actor,{}).duplicate()
	for scope: Dictionary in _scoped.get(actor,{}).values(): flags.merge(scope)
	return flags

func quest_restrict(owner: RefCounted, q: RefCounted, role: String, flag: String, on: bool) -> bool:
	var c: RefCounted = _core.get_ref()
	if owner!=c.quests or not owner._busy or owner._instances.get(q.state.instance)!=q or not people.has(q.state.actors.get(role)) or flag not in ["hidden","muted"]: return false
	_contribute(q,role,flag,on)
	return true

func _contribute(q: RefCounted, role: String, flag: String, on: bool) -> void:
	var actor: String = q.state.actors[role]
	var key := [q.state.instance,role]
	var claims: Dictionary = _scoped.get(actor,{})
	var flags: Dictionary = claims.get(key,{})
	if on==flags.has(flag): return
	if on: flags[flag] = true
	else: flags.erase(flag)
	if flags.is_empty():
		claims.erase(key)
		q.state.restrictions.erase(role)
	else:
		claims[key] = flags
		q.state.restrictions[role] = flags.duplicate()
	if claims.is_empty(): _scoped.erase(actor)
	else: _scoped[actor] = claims
	_refresh_flags(actor)

func _refresh_flags(actor: String) -> void:
	if not _by_actor.has(actor):
		revision += 1
		return
	var row: Dictionary = _by_actor[actor]
	row.flags = _flags(actor)
	if generated.has(actor):
		if not bound(row): return
		row.active = not row.flags.has("hidden")
		row.body.collision_layer = 1 if row.active else 0
		row.sprite.visible = row.active
	else: live.reconcile(row)
	changed(row)

func reserve(owner: Object, actor: String, action: String, quest: String, mode: String) -> bool:
	if not _authorized(owner) or (not people.has(actor) and _planned.get("actor")!=actor) or action not in ["grab","talk"] or not Policy.ID.stable_id(quest) or mode not in ["observe","replace","release"]: return false
	var key := actor+"/"+action
	if mode=="release":
		if reservations.get(key,{}).get("quest")!=quest: return false
		reservations.erase(key)
	else:
		if reservations.has(key): return false
		reservations[key] = {"actor":actor,"action":action,"quest":quest,"mode":mode}
	if _by_actor.has(actor): changed(_by_actor[actor])
	else: revision += 1
	return true

func relocate(owner: Object, t: Dictionary, index: int) -> bool:
	if not _authorized(owner) or not current(t): return false
	var row: Dictionary = _by_actor[t.actor]
	if index<0 or index>=row.poses.size() or not live.pose(row,[row.poses[index]]).ok: return false
	if held(row.actor): _choice = {}
	row.offset = row.spec.poses[index].duplicate() if index>0 else []
	people[row.actor].offset = row.offset
	live.apply(row,true,row.poses[index])
	changed(row)
	return true

func substitute(owner: Object, target_ref: Dictionary, next: String, disposition: String, provide: bool) -> bool:
	if not _authorized(owner) or not current(target_ref): return false
	if _replacements.values().any(func(pair):return pair.actor==target_ref.actor): return false
	return _substitute(target_ref,next,disposition,provide)

func _substitute(target_ref: Dictionary, next: String, disposition: String, provide: bool) -> bool:
	if not current(target_ref) or disposition not in ["away","hidden"]: return false
	var row: Dictionary = _by_actor[target_ref.actor]
	var original: String = row.original
	var returning := next=="original"
	if returning== (row.actor==original) or (not returning and not row.spec.get("successors",{}).has(next)): return false
	if provide and next not in row.service.get("providers",[]): return false
	if returning and provide!=("original" in row.service.get("providers",[])): return false
	var candidate: Dictionary
	var cursor: int = live.next_serial
	if returning:
		candidate = {"ok":true,"actor":original,"fact":people[original],"update":row.baseline.merged({"flags":_flags(original)},true)}
	else: candidate = _successor(live,row,next)
	if not candidate.ok or _by_actor.has(candidate.actor):
		live.next_serial = cursor
		return false
	var proposed: Dictionary = row.merged(candidate.update,true)
	var pixels: Dictionary = live.image(proposed.art)
	proposed.offset = candidate.fact.offset
	var placement: Dictionary = live.pose(proposed,live.allowed(proposed))
	if not pixels.ok or not placement.ok or not live.permitted(proposed) or not current(target_ref):
		live.next_serial = cursor
		return false
	var texture := ImageTexture.create_from_image(pixels.image)
	if texture==null:
		live.next_serial = cursor
		return false
	if held(row.actor): _choice = {}
	if returning: changes.erase(original)
	else: changes[original] = {"actor":candidate.actor,"role":next,"disposition":disposition,"provider":provide}
	_by_actor.erase(row.actor)
	_factions.erase(row.actor)
	row.merge(candidate.update,true)
	row.provider = provide
	row.offset = proposed.offset
	_by_actor[row.actor] = row
	_factions[row.actor] = {"faction":row.faction,"affiliation":row.affiliation}
	row.sprite.texture = texture
	live.apply(row,true,placement.point)
	serial = live.next_serial
	_publish(row.actor,candidate.fact)
	_core.get_ref().conversation.work.prepared = false
	changed(row)
	return true

func _offer(row: Dictionary, action: String, mapping: String) -> Dictionary:
	var w: RefCounted = _core.get_ref().world
	var service := {} if generated.has(row.actor) else Access.resolve(live,row)
	Access.regional(_core.get_ref(),_scope,live,service)
	var claim: Dictionary = reservations.get(row.actor+"/"+action,{})
	var dialogue: bool = row.dialogue and not row.flags.get("muted",false) and not row.flags.get("hidden",false)
	var route := "service" if not service.is_empty() and mapping!="dialogue" else "dialogue"
	var candidates := {}
	if action=="talk" and row.flags.has("muted"): claim = {}
	if claim.get("quest")=="quest-runtime" and _consumer!=null and _consumer.get_ref()==_core.get_ref().quests:
		candidates = _core.get_ref().quests.candidates(row.actor,action)
		if candidates.is_empty(): claim = {}
		else:
			var consuming := candidates.values().any(func(v): return v.consumer>=0)
			claim = claim.merged({"mode":"replace" if consuming else "observe"},true)
	if claim.get("mode")=="replace": route = "quest"
	var offer := {"session":_scope,"actor":row.actor,"slot":row.slot,"room":people[row.actor].room.duplicate(),
		"establishment":"" if generated.has(row.actor) else live.establishment,"faction":row.faction,"action":action,"mapping":mapping,
		"route":route,"service":service,"dialogue":dialogue,"reservation":claim.duplicate(),
		"incarnation":_incarnation,"revision":row.revision,"access":w.interaction_revision(),"activation":w._assembly()._committed.activation_version,
		"sequence":_sequence}
	if row.has("affiliation"): offer.affiliation = row.affiliation.duplicate()
	if not candidates.is_empty(): offer.candidates = candidates
	return offer

func _line(key: String, values := {}) -> String:
	if shell==null or shell.get_ref()==null or _scope.is_empty(): return ""
	var locale: String = shell.get_ref().host.controller.providers.presentation.locale
	var found := preload("res://scripts/data/text_catalog.gd").lookup(_core.get_ref().actors.definitions,"hud","placed."+key,locale)
	if not found.ok: return "This service is suspended by quarantine." if key=="quarantine" else ""
	return preload("res://scripts/save/presentation.gd").literal(found.tokens,values)

func _refusal(reason: String, offer := {}) -> Dictionary:
	var move: RefCounted = _core.get_ref().interactions
	var line := _line(reason)
	if line.is_empty() and not _scope.is_empty():
		var policy: Dictionary = move.policy("npc-visible")
		if policy.ok: line = policy.record.value.feedback.unavailable
	return move.result("blocked",line,"mode_unavailable").merged({"denial":reason,"interaction":offer})

func request(move: RefCounted, t: Dictionary, action: String, mapping: String) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if move!=c.interactions or not current(t) or not c.gates.gameplay_input() or c.world.crossing.busy() or _dispatching: return _refusal("stale")
	var row: Dictionary = _by_actor[t.actor]
	if action=="info": return move.result("handled",_line("info",{"name":row.spec.get("successors",{}).get(people[row.actor].role,row.spec).get("name",people[row.actor].name)}),"person")
	if action not in ["talk","grab"] or mapping=="unavailable": return _refusal("unavailable")
	if not _choice.is_empty() or guild.opened() or c.conversation.busy(): return _refusal("busy")
	_sequence += 1
	var offer := _offer(row,action,mapping)
	if row.flags.get("hidden",false): return _refusal("unstaffed",offer)
	var denied: String = offer.service.get("reason","") if offer.route=="service" else ""
	var consumer: Object = _consumer.get_ref() if _consumer!=null else null
	if offer.route=="dialogue" and not offer.dialogue: return _refusal("muted",offer)
	# QUEST retains first refusal and its sole participant binding. Observation
	# may accompany the hall menu even when the underlying service is locked.
	var hall: bool = offer.route=="service" and offer.service.get("capability")=="guild" and (consumer==null or consumer==c.quests)
	if hall and (consumer==null or not offer.has("candidates")):
		return _visit(row,offer)
	if consumer==null or (consumer==c.quests and not offer.has("candidates")):
		if not offer.reservation.is_empty(): return _refusal("reserved",offer)
		return _ordinary(row,offer)
	_dispatching = true
	if offer.reservation.get("mode")=="observe":
		var result: Variant = consumer.placed_observe(offer.duplicate(true))
		if result!={"effect_free":true}:
			_dispatching = false
			return _refusal("unavailable",offer)
	var response: Variant = consumer.placed_request(offer.duplicate(true))
	_dispatching = false
	if not current(t) or not move._current(t) or offer!=_offer(row,action,mapping): return _refusal("stale")
	if consumer!=c.quests and not hall and not denied.is_empty() and (not offer.dialogue or response!="dialogue"): return _refusal(denied,offer)
	if response!=offer.route and (response!="dialogue" or not offer.dialogue or offer.route=="quest"): return _refusal("unavailable",offer)
	_choice = offer.merged({"selected":response})
	if consumer==c.quests:
		if not consumer.present(_choice.duplicate(true)):
			_choice = {}
			return _refusal("stale")
		# Observation leaves the ordinary dialogue/service result intact.
		if offer.route!="quest":
			if not _choice.is_empty() or not _speaker_current(offer): return _refusal("stale")
			var fresh := _offer(row,action,mapping)
			if fresh.route!=offer.route or fresh.service!=offer.service or fresh.dialogue!=offer.dialogue: return _refusal("stale")
			return _visit(row,fresh) if hall else _ordinary(row,fresh)
		return move.result("handled").merged({"interaction":offer})
	return move.result("handled",_line(denied) if not denied.is_empty() else "","mode_unavailable").merged({"interaction":_choice.duplicate(true)})

func _ordinary(row: Dictionary, claim: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if not claim.dialogue: return _refusal(claim.service.get("reason","") if claim.service.get("reason","")!="" else "unavailable",claim)
	if claim.route=="service" and claim.service.provider!=row.actor: return _refusal("unstaffed",claim)
	if not c.conversation.placed(self,claim): return _refusal("unavailable",claim)
	return c.interactions.result("handled").merged({"interaction":claim})

func speaking(claim: Dictionary, admission := false) -> bool:
	var row: Dictionary = _by_actor.get(claim.actor,{})
	if live==null or claim.session!=_scope or claim.incarnation!=_incarnation or row.is_empty() or not row.active: return false
	if not row.dialogue or row.flags.has("hidden") or row.flags.has("muted") or row.slot!=claim.slot or row.affiliation!=claim.affiliation: return false
	if not is_instance_valid(row.body) or _ticket!=_core.get_ref().world._ticket: return false
	if not admission: return true
	if not _speaker_current(claim): return false
	var fresh := _offer(row,claim.action,claim.mapping)
	return fresh.route==claim.route and fresh.service==claim.service and fresh.get("candidates",{})==claim.get("candidates",{})

# Native claims preserve the original actor and action, never access.
# Mint local contact facts only after a fresh target, reach and access check.
func renew_delivery(owner: RefCounted, claim: Dictionary) -> bool:
	var c: RefCounted = _core.get_ref()
	if owner!=c.quests or not owner.current() or claim.has("incarnation"): return false
	var row: Dictionary = _by_actor.get(claim.actor,{})
	if row.is_empty(): return false
	var fresh := {"incarnation":_incarnation,"revision":row.revision,"access":c.world.interaction_revision(),"activation":c.world._assembly()._committed.activation_version}
	if not delivery_current(owner,claim.merged(fresh)): return false
	claim.merge(fresh)
	return true

func delivery_current(owner: RefCounted, claim: Dictionary) -> bool:
	var c: RefCounted = _core.get_ref()
	return owner==c.quests and _speaker_current(claim)

func _speaker_current(claim: Dictionary) -> bool:
	var c: RefCounted = _core.get_ref()
	if claim.incarnation!=_incarnation or claim.action!=c.interactions.mode: return false
	var row: Dictionary = _by_actor.get(claim.actor,{})
	if row.is_empty() or not row.active or row.revision!=claim.revision or not bound(row): return false
	if claim.access!=c.world.interaction_revision() or claim.activation!=c.world._assembly()._committed.activation_version: return false
	var move: RefCounted = c.interactions
	var contact: Dictionary = c.world.trade.contact(claim)
	if not contact.is_empty(): return current(contact) and move.merchant_current(contact)
	var t: Dictionary = move.target().get("target",{})
	return t.get("actor")==claim.actor and current(t) and t.distance<=move.policy("npc-visible").record.value.placed.reach and move._access(t,true).ok

func confirm(owner: Object, offer: Dictionary) -> Dictionary:
	if not _authorized(owner) or _choice.is_empty() or offer!=_choice: return _refusal("stale")
	_choice = {}
	var move: RefCounted = _core.get_ref().interactions
	var t: Dictionary = move.target().get("target",{})
	if t.get("actor")!=offer.actor or not current(t) or not move._access(t,true).ok: return _refusal("stale")
	var row: Dictionary = _by_actor[offer.actor]
	var policy: Dictionary = move.policy("npc-visible").record.value.placed
	if t.distance>policy.reach: return _refusal("stale")
	var fresh := _offer(row,offer.action,policy[offer.action])
	if offer.selected=="service" and fresh.service.get("reason")=="quarantine": return _refusal("quarantine")
	if offer!=fresh.merged({"selected":offer.selected}): return _refusal("stale")
	var observing_hall: bool = owner==_core.get_ref().quests and offer.reservation.get("mode")=="observe"
	if offer.selected=="service" and not offer.service.reason.is_empty() and not observing_hall: return _refusal(offer.service.reason)
	# Consume before calling the sole effect owner. Neither reopening nor
	# repeated confirmation can replay this handoff.
	_dispatching = true
	var accepted: Variant = owner.placed_confirm(offer.duplicate(true))
	_dispatching = false
	return move.result("handled") if accepted==true else _refusal("unavailable")

func _visit(row: Dictionary, offer: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	var access := Access.guild_staff(live,row,c)
	if access.get("reason","unstaffed")!="": return _refusal(access.get("reason","unstaffed"),offer)
	var mapping := Policy.guild_provider(c.actors.definitions,live.rule,row)
	if not mapping.ok or not guild.begin(offer.merged({"organization":mapping.id})): return _refusal("unavailable")
	return c.interactions.result("handled").merged({"interaction":offer})

func guild_current(owner: RefCounted, claim: Dictionary) -> bool:
	var c: RefCounted = _core.get_ref()
	if owner!=c.factions.membership or guild.claim.is_empty() or guild.claim!=claim or claim.session!=_scope or live==null: return false
	if not _speaker_current(claim): return false
	var row: Dictionary = _by_actor[claim.actor]
	var policy: Dictionary = c.interactions.policy("npc-visible").record.value.placed
	if Access.guild_staff(live,row,c).get("reason","unstaffed")!="": return false
	var mapping := Policy.guild_provider(c.actors.definitions,live.rule,row)
	return mapping.ok and claim==_offer(row,claim.action,policy[claim.action]).merged({"organization":mapping.id})
