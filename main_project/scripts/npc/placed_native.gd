extends RefCounted
## Facts are available for geometry during the early phase. NPC registrations
## follow in hydrate. A room must resolve the exact saved people before reveal.
const Talk = preload("res://scripts/npc/talk_native.gd")
const RECORD := "base/placed"
const VERSION := "placed-people-v3"
const Policy = preload("res://scripts/data/placed_policy.gd")
const Plain = preload("res://scripts/save/bounded_json.gd")
const Buildings = preload("res://scripts/world/building_routes.gd")
const Exact = Policy.Streets
var _owner: WeakRef
var _pending := {}

func _init(owner: RefCounted) -> void: _owner = weakref(owner)
func retire() -> void: _pending = {}
func failure(reason: String) -> Dictionary: return {"ok":false,"kind":"invalid_placed","reason":reason}

func save_revision(_scope: String) -> String:
	return str(_owner.get_ref().revision)+"/"+str(_owner.get_ref()._core.get_ref().conversation.revision)+"/"+str(_owner.get_ref()._core.get_ref().conversation.press.revision)

func quest_work() -> Dictionary:
	var npc: RefCounted = _owner.get_ref()
	var scoped := []
	for actor in npc._scoped:
		for key in npc._scoped[actor]:
			scoped.append({"actor":actor,"instance":key[0],"role":key[1],"flags":npc._scoped[actor][key]})
	var generated := {}
	for actor in npc.generated:
		var routes := {}
		for action in ["talk","grab"]:
			var key: String = actor+"/"+action
			if npc.reservations.has(key): routes[key] = npc.reservations[key]
		generated[actor] = {"instance":npc.generated[actor],"person":npc.people[actor],"routes":routes}
	return {"generated":generated,"restrictions":scoped,"replacements":npc._replacements}

func save_capture(request: Dictionary) -> Dictionary:
	var npc: RefCounted = _owner.get_ref()
	var c: RefCounted = npc._core.get_ref()
	if not c._save_capture or c.gates.simulation() or request.get("session")!=c.gates.session or not _pending.is_empty() or c.world.crossing.busy() or c.travel.active() or c.conversation.busy() or npc.guild.opened() or npc._dispatching or not npc._choice.is_empty():
		return failure("Finish the interaction before saving.")
	var p := {"schema":VERSION,"news":c.conversation.press.entries,"serial":npc.serial,"people":npc.people,"changes":npc.changes,"restrictions":npc.restrictions,"reservations":npc.reservations,"room":[],"slots":{}}
	if not npc.generated.is_empty():
		p.people = p.people.duplicate()
		p.reservations = p.reservations.duplicate()
		for actor in npc.generated:
			p.people.erase(actor)
			for action in ["talk","grab"]: p.reservations.erase(actor+"/"+action)
	if not c.conversation.work.visit.is_empty(): p["work"] = c.conversation.work.visit
	if not c.conversation.memory.is_empty(): p["conversation"] = c.conversation.memory
	if npc.live!=null:
		p.room = npc.live.room
		for row: Dictionary in npc.live.rows.values():
			if not npc.bound(row): return failure("Stale room binding.")
			p.slots[row.key] = row.actor
	var result := save_validate(p)
	return {"ok":true,"payload":p.duplicate(true)} if result.ok else result

func save_validate(p: Dictionary) -> Dictionary:
	if not Plain.plain(p): return failure("Invalid placed data types.")
	if not Talk.valid(p.get("conversation",{})): return failure("Invalid conversation memory.")
	if not p.get("news") is Array or not Exact.exact(p,["schema","news","serial","people","changes","restrictions","reservations","room","slots"]+(["conversation"] if p.has("conversation") else [])+(["work"] if p.has("work") else [])) or p.schema!=VERSION or not Policy.N.integer(p.serial,0,9007199254740991): return failure("Invalid placed identity allocator.")
	for k in ["people","changes","restrictions","reservations","slots"]:
		if not p[k] is Dictionary: return failure("Invalid placed "+k)
	if p.room!=[] and not Policy.room_key(p.room): return failure("Invalid room identity.")
	var npc: RefCounted = _owner.get_ref()
	var seen := {}
	for id: String in p.people:
		var v: Variant = p.people[id]
		var n := id.trim_prefix("placed-").to_int()
		if id!="placed-"+str(n) or n<1 or n>p.serial or not Exact.exact(v,["offset","host","room","record","key","role","source","name","bank","seed","gender","version","service"]): return failure("Invalid placed actor "+id)
		if not Policy.room_key(v.room) or not Policy.Geo.valid_ref(v.host) or not Policy.ID.stable_id(v.record) or not Policy.ID.stable_id(v.role) or not v.key is String or (v.key!=v.record and not Policy.Civil.bank_id(v.key)): return failure("Invalid placed address "+id)
		if not v.source is String or v.source.is_empty() or not v.name is String or v.name.strip_edges().is_empty() or v.name.length()>256 or v.name.contains("\n") or v.name.contains("\r") or v.version!=Policy.VERSION or not Policy.N.integer(v.seed,-1,4294967295) or not Policy.N.integer(v.gender,0,1) or not v.bank is String or (v.bank!="" and v.bank not in Policy.Civil.PEOPLE and not Policy.Civil.bank_id(v.bank)): return failure("Invalid placed name "+id)
		if not v.offset is Array or (not v.offset.is_empty() and (v.offset.size()!=3 or not v.offset.all(func(n):return Exact.Numbers.number(n,-128,128)))): return failure("Invalid placed offset.")
		var key: String = npc.origin(v.room,v.key,v.role)
		if seen.has(key): return failure("Duplicate placed actor "+id)
		seen[key] = id
		if not v.service is Dictionary: return failure("Invalid service claim.")
		if not v.service.is_empty():
			if v.role!="original" or not Exact.exact(v.service,["id","capability","owner","provider"]) or not Policy.ID.stable_id(v.service.id) or not v.service.capability in Policy.CAPABILITIES or v.service.owner not in [id,Policy.address(v.room.slice(0,4))] or not v.service.provider is bool: return failure("Invalid service owner "+id)
	for id: String in p.changes:
		var change: Variant = p.changes[id]
		if not p.people.has(id) or p.people[id].role!="original" or not Exact.exact(change,["actor","role","disposition","provider"]) or change.disposition not in ["hidden","away"] or not change.provider is bool or not Policy.ID.stable_id(change.role) or change.role=="original" or not p.people.has(change.actor): return failure("Invalid replacement.")
		if seen.get(npc.origin(p.people[id].room,p.people[id].key,change.role))!=change.actor: return failure("Invalid successor.")
	for id: String in p.restrictions:
		var flags: Variant = p.restrictions[id]
		if not p.people.has(id) or not flags is Dictionary or flags.is_empty(): return failure("Unresolved placed condition.")
		for key: String in flags:
			if flags[key]!=true or key not in Policy.FLAGS+["hidden","muted","member","qualified","after-hours"]: return failure("Unknown placed condition.")
	for key: String in p.reservations:
		var claim: Variant = p.reservations[key]
		if not Exact.exact(claim,["actor","action","mode","quest"]) or not p.people.has(claim.actor) or claim.action not in ["talk","grab"] or key!=claim.actor+"/"+claim.action or not Policy.ID.stable_id(claim.quest) or claim.mode not in ["observe","replace"]: return failure("Unresolved actor reservation.")
	if not preload("res://scripts/npc/work_visit.gd").valid(p.get("work",{}),p.people): return failure("Invalid work visit.")
	var current := {}
	for id: String in p.people:
		var v: Dictionary = p.people[id]
		if v.role!="original" and not seen.has(npc.origin(v.room,v.key,"original")): return failure("Missing original actor.")
		if v.room==p.room and v.role=="original":
			current[v.key] = p.changes.get(id,{}).get("actor",id)
	if current!=p.slots: return failure("Missing or conflicting current placement.")
	return {"ok":true}

func save_validate_links(payloads: Dictionary) -> Dictionary:
	var p: Dictionary = payloads.get(RECORD,{})
	var checked := save_validate(p)
	if not checked.ok: return checked
	if p.has("work") and p.work.town!=payloads.get("base/civilians",{}).get("town"): return failure("Wrong work settlement.")
	var w: Dictionary = payloads.get("base/world",{})
	var area: Dictionary = w.get("area",{})
	if area.get("kind")=="building":
		if not area.has_all(["placement","building","instance","host"]) or p.room!=[w.get("location"),w.get("layout"),area.placement,area.building,area.instance]: return failure("Room differs from WORLD.")
	elif not p.room.is_empty(): return failure("Unloaded room cannot have active slots.")
	var registry: RefCounted = _owner.get_ref()._core.get_ref().actors.definitions
	var standing: Dictionary = payloads.get("base/standing",{})
	var now := int(payloads.get("base/time",{}).get("timestamp","-1"))
	if not p.news.is_empty():
		var context := preload("res://scripts/fact/catalog.gd").read(registry,registry.content_ticket(),"simulation")
		if not context.ok or not standing.has("government") or not preload("res://scripts/npc/regional_news.gd").valid(p.news,context.rules,standing,now): return failure("Invalid political news.")
	if not Talk.links(registry,payloads,p.get("conversation",{})): return failure("Invalid conversation actor, topic or refusal.")
	var issuers := {}
	var state: Dictionary = payloads.get("base/quest",{}).get("state",{})
	if not state.is_empty():
		for row in state.active+state.pending.map(func(entry):return entry.input)+state.social.offers.values().map(func(entry):return entry.input):
			if row.get("giver","")=="": continue
			if not p.people.has(row.giver) or p.changes.has(row.giver) or not row.has("faction"): return failure("Missing issuer "+str(row.giver))
			if not issuers.has(row.giver): issuers[row.giver] = []
			issuers[row.giver].append(row)
	for id: String in p.people:
		if payloads.get("base/character",{}).get("records",{}).has(id) or payloads.get("base/npc",{}).get("actors",{}).has(id) or payloads.get("base/civilians",{}).get("people",{}).has(id): return failure("Conflicting actor "+id)
	return _resolve(registry,p,issuers,{},standing.get("social",{}))

func _resolve(registry: RefCounted,p: Dictionary,issuers: Dictionary,affiliations: Dictionary,social: Variant) -> Dictionary:
	var rooms := {}
	for id: String in p.people:
		var fact: Dictionary = p.people[id]
		var room: Array = fact.room
		var key := Policy.address(room)
		if not rooms.has(key):
			var town := Buildings.site(registry,fact.host,room[0],room[2])
			if town.get("layout")!=room[1]: return failure("Missing settlement "+key)
			var read: Dictionary = registry.point_query("layout.inputs",{"op":"street-input","site":room[1],"placement":room[2]})
			if read.get("kind")=="not_classic":
				var layout: Dictionary = registry.query("layout.inputs",room[1].get_slice("#",0),room[1].get_slice("#",1))
				if layout.ok: read = {"ok":true,"data":layout.record.value.data}
			if not read.ok: return failure("Missing layout "+key)
			var plan: Dictionary = read.data.location_assembly
			if not plan.doorways.interiors.any(func(i):return i.id==room[4] and i.placement==room[2] and i.building==room[3]): return failure("Missing interior "+key)
			var profile: Dictionary = registry.point_query("world.arrivals",{"op":"placed","host":fact.host,"room":room,"region":town.region})
			if not profile.ok: return failure("Missing room policy.")
			var blocks: Array = plan.streets.blocks.filter(func(b):return b.id==room[2])
			if blocks.size()!=1: return failure("Missing block occurrence "+key)
			var records := {}
			for guard: Dictionary in plan.streets.people:
				if guard.interior==room[4]: records[guard.record] = guard
			rooms[key] = {"region":town.region,"source":Policy.source(blocks[0]),"records":records,"profile":profile,"host":fact.host,"rule":Buildings.Areas.building_policy(town,room[2],room[3]).get("access",{})}
		var context: Dictionary = rooms[key]
		var spec: Dictionary = context.profile.slots.get(fact.key,{})
		if fact.source!=context.source+fact.record or context.host!=fact.host or context.rule.is_empty() or not context.records.has(fact.record) or fact.record!=spec.get("record",fact.key) or (fact.role!="original" and not spec.get("successors",{}).has(fact.role)):
			return failure("Missing actor definition "+id)
		if not fact.offset.is_empty() and not spec.get("poses",[]).any(func(point):return Policy.N.equal_input(point,fact.offset)): return failure("Assigned pose unavailable "+id)
		var look: Dictionary = spec if fact.role=="original" else spec.successors[fact.role]
		var faction := int(look.get("faction",context.records[fact.record].faction if fact.role=="original" else 0))
		var affiliation := Policy.Rules.affiliation(registry,context,look,faction)
		if not affiliation.ok: return failure("Missing affiliation "+id)
		affiliations[id] = {"faction":faction,"affiliation":affiliation}
		for issuer in issuers.get(id,[]):
			if issuer.get("guild") is Dictionary and issuer.guild.get("establishment")!=Policy.address(room.slice(0,4)): return failure("Changed establishment "+id)
			if not issuer.get("guild",{}) is Dictionary or not _owner.get_ref()._core.get_ref().quests.ports.issuer_matches(issuer,affiliations[id]):
				return failure("Changed issuer "+id+" for "+str(issuer.definition))
		var refusal: Dictionary = p.get("conversation",{}).get(id,{}).get("refusal",{})
		if social!=null and not refusal.is_empty():
			var reaction := Talk.Catalog.read(registry,registry.content_ticket(),"reaction",affiliation.id)
			if not reaction.ok or reaction.opening!=refusal.target or reaction.organization!=refusal.context.organization: return failure("Changed refusal affiliation "+id)
			if social.get(str(reaction.opening_social),0)!=refusal.context.social: return failure("Inconsistent social reaction "+id)
		if fact.role!="original": continue
		var meta := Policy.Rules._faction(registry,faction) if faction>0 else {}
		var service := Policy.service(context.profile,context.rule,meta,faction,spec,registry)
		var assignment := {}
		if not service.is_empty():
			assignment = {"id":service.id,"capability":service.capability,"owner":id if service.owner=="actor" else Policy.address(room.slice(0,4)),"provider":"original" in service.providers}
		if assignment!=fact.service or (p.changes.get(id,{}).get("provider",false) and p.changes[id].role not in service.get("providers",[])): return failure("Changed authorization "+id)
	return {"ok":true}

func save_restore_dependencies(p: Dictionary) -> Dictionary:
	var ids := []
	for id: String in p.people: ids.append({"scope":"npc","kind":"actor","id":id})
	return {"ok":true,"identities":ids,"references":[],"later":[]}

func save_reconstruction_validate(packet: Dictionary) -> Dictionary:
	var result := save_validate(packet.payload)
	if not result.ok: return result
	return {"ok":true,"request":packet,"phases":["early","hydrate","link","verify"]}

func save_reconstruct(packet: Dictionary) -> Dictionary:
	var npc: RefCounted = _owner.get_ref()
	if not npc._core.get_ref().reconstruction.participant_current(self,packet): return failure("Stale placed reconstruction.")
	var p: Dictionary = packet.payload
	if packet.phase=="early" and _pending.is_empty() and npc.people.is_empty():
		_pending = p.duplicate(true)
		npc._core.get_ref().conversation.press.publish(p.news.duplicate(true))
		npc._core.get_ref().conversation.restore(p.get("conversation",{}))
		npc._core.get_ref().conversation.work.visit = p.get("work",{}).duplicate(true)
		npc.serial = int(p.serial)
		npc.restrictions = p.restrictions.duplicate(true)
		npc.reservations = p.reservations.duplicate(true)
		npc.changes = p.changes.duplicate(true)
		for id: String in p.people: npc._publish(id,p.people[id].duplicate(true))
		var work: Variant = npc._core.get_ref().reconstruction.quest_section(self,packet,"people")
		if work!=null:
			var resolved := _resolve(npc._core.get_ref().actors.definitions,p,{},npc._factions,null)
			if not resolved.ok: return resolved
			for actor in work.generated:
				var g: Dictionary = work.generated[actor]
				npc.generated[actor] = g.instance
				npc.people[actor] = g.person
				npc.reservations.merge(g.routes)
			for row in work.restrictions:
				if not npc._scoped.has(row.actor): npc._scoped[row.actor] = {}
				npc._scoped[row.actor][[row.instance,row.role]] = row.flags
			for key in work.replacements: npc._replacements[int(key)] = work.replacements[key]
		return {"ok":true,"request":packet}
	if packet.phase=="verify":
		var c: RefCounted = npc._core.get_ref()
		var world: RefCounted = c.world
		var ticket: Dictionary = world.native_layout_ticket(packet.geometry.layout)
		if not c.placement.persistence.placement_ready(ticket,packet.ticket.scope): return failure("MOVE placement retired.")
		var spatial: Dictionary = world.spatial.initialize(packet.ticket.scope)
		if not spatial.ok: return spatial
		var people: Dictionary = npc.arrive(ticket,world._state.area.kind,true)
		if not people.ok: return people
		if not _pending.is_empty(): return failure("Occupied room was not matched.")
		if npc.reservations.values().any(func(row):return row.quest=="quest-runtime") and not npc.bind_participant(c.provider,packet.ticket.scope,c.quests): return failure("Cannot bind QUEST reservations.")
		return {"ok":true,"request":packet,"verified":true,"geometry":world.geometry(packet.ticket.scope)}
	if p!=_pending: return failure("Changed reconstruction.")
	if packet.phase=="hydrate":
		var ids := []
		for actor in npc.people: ids.append({"scope":"npc","kind":"generated" if npc.generated.has(actor) else "actor","id":actor})
		return {"ok":true,"request":packet,"identities":ids}
	if packet.phase=="link":
		if p.room.is_empty(): retire()
		return {"ok":true,"request":packet,"linked":true}
	return failure("Unexpected reconstruction phase.")

func matches(room: RefCounted) -> bool:
	if _pending.is_empty() or room.room!=_pending.room or room.rows.size()!=_pending.slots.size(): return false
	for key: String in room.rows:
		if _pending.slots.get(key)!=room.rows[key].actor: return false
	retire()
	return true
