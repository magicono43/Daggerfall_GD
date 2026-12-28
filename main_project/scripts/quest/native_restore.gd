extends RefCounted
## Rebuild only inert state. The ordinary runtime guard stays closed throughout.
const Pass = preload("res://scripts/quest/task_pass.gd")
const Catalog = preload("res://scripts/quest/definition_catalog.gd")
const Commands = preload("res://scripts/quest/command_registry.gd")

static func fail(reason: String) -> Dictionary:
	return {"ok":false,"kind":"required_link_failed","reason":("base/quest "+reason).left(1024)}

static func _ids(character: String, v: Dictionary, ids: Array) -> void:
	ids.append({"scope":character,"kind":"quest","id":str(v.instance)})
	for place in v.get("sites",{}):
		var b: Dictionary = v.sites[place]
		ids.append({"scope":character,"kind":"site","id":JSON.stringify([v.instance,place,b.site,b.layout,b.room])})

static func dependencies(p: Dictionary) -> Dictionary:
	var ids := []
	var refs := []
	var result := {"ok":true,"identities":ids,"references":refs,"later":[]}
	var s: Dictionary = p.state
	if s.is_empty(): return result
	var character: String = p.identity.character
	for v in s.active+s.outcomes: _ids(character,v,ids)
	var speakers := {}
	for row in s.pending:
		ids.append({"scope":character,"kind":"start","id":str(row.order)})
		speakers[row.input.giver] = true
	for row in s.social.offers.values(): speakers[row.input.giver] = true
	for row in s.social.follow.values(): speakers[row.actor] = true
	for v in s.active:
		speakers[v.giver] = true
		for actor in v.actors.values(): speakers[actor] = true
		for actor in v.foes.values(): refs.append({"participant":"base/npc","scope":"npc","kind":"actor","id":actor})
		for d in v.defeats.values(): refs.append({"participant":"base/corpse","scope":"corpse","kind":"remains","id":d.corpse})
		for edge in v.links.values():
			if edge.child: refs.append({"participant":"base/quest","scope":character,"kind":"quest","id":str(edge.child)})
			elif edge.result=="": refs.append({"participant":"base/quest","scope":character,"kind":"start","id":str(edge.order)})
	for actor in speakers:
		if actor!="": refs.append({"participant":"base/placed","scope":"npc","kind":"generated" if s.people.generated.has(actor) else "actor","id":actor})
	for key in s.items.links:
		refs.append({"participant":"base/item","scope":"item","kind":key.get_slice(":",0),"id":key.get_slice(":",1)})
	for slot in s.items.escrow.values():
		var id: Dictionary = slot.record.id
		refs.append({"participant":"base/item","scope":"item","kind":id.category,"id":id.number})
	for work in s.rewards.work:
		refs.append({"participant":"base/quest","scope":character,"kind":"quest","id":str(work.instance)})
	return result

# Validate the installed interpreter and actual services without asking
# whether the outgoing session happens to have registered these abilities.
static func capabilities(r: RefCounted,s: Dictionary) -> Dictionary:
	var c: RefCounted = r.core()
	if c.quest_members==null or c.placed_people==null or c.items.quest==null or c.factions==null or c.corpses==null or c.world.discovery==null: return fail("missing required placement, custody or standing provider")
	for id in s.definitions:
		var read := Catalog.read(c.actors.definitions,c.actors.definitions.content_ticket(),"definition",id)
		if not read.ok: return fail("definition "+id)
		var model: Dictionary = read.value.model
		for step in model.get("cleanup",[]):
			if step not in ["site","item","members"]: return fail(id+" cleanup "+step)
		for task in model.tasks:
			if task.mode=="event" and not Commands.event_source(task): return fail(id+" event "+task.id)
			for cmd in task.commands:
				if cmd.id in ["@quest:standing","@quest:reaction","@quest:power","@quest:political","@quest:regional","@quest:transition","@quest:reward"]: continue
				if not r.ports.handler(cmd.id): return fail(id+" provider "+cmd.id)
		for resource in model.resources.values():
			if resource.kind!="foe" or not resource.has("bound"): continue
			var enemy: Dictionary = c.actors.definitions.query("npc.archetypes","catalog",resource.bound.archetype)
			if not enemy.ok: return fail(id+" enemy "+resource.bound.archetype)
			var policy: Dictionary = c.actors.definitions.query("combat.corpses","profiles",enemy.record.value.get("corpse",""))
			if not policy.ok or not c.corpses.supports_quest_work(policy.record.value.work): return fail(id+" corpse provider "+resource.bound.archetype)
	return {"ok":true}

static func apply(r: RefCounted,packet: Dictionary,s: Dictionary) -> Dictionary:
	var c: RefCounted = r.core()
	var scope: String = packet.ticket.scope
	if c.gates.ready or c.gates.session!=scope or c.calendar.query().get("timestamp")!=int(packet.payload.clock.timestamp): return fail("TIME or scope changed")
	if packet.phase=="early":
		if r.scope!="" or not r.sites.restore_placement(r.persistence,packet): return fail("placement scope")
		r.scope = scope
		r._registry = c.actors.definitions
		r._ticket = packet.content
		r._character = packet.payload.identity.character
		r.episodes.begin_scope()
		r._serial = s.serial
		r._sequence = s.sequence
		r._order = s.order
		r._flags = s.flags
		r._history = s.history
		for o in s.outcomes:
			r._outcomes[o.instance] = o
			r._latest[o.definition] = o.instance
		var sources := {}
		for row in s.active+s.pending.map(func(entry):return entry.input):
			if sources.has(row.definition): continue
			var source := Catalog.read(r._registry,r._ticket,"definition",row.definition)
			if not source.ok: return fail(row.definition)
			sources[row.definition] = source.value
		for v in s.active:
			var q := Pass.new(sources[v.definition],v,v.instance,v.activated)
			q.state = v
			if not _site_types(r,q): return fail(v.definition+" retained site")
			q.index_roles()
			q.rebuild()
			r._instances[v.instance] = q
			r.index_giver(q,true)
		for row in s.pending:
			row.input.session = scope
			r._pending[row.order] = {"input":row.input,"source":sources[row.input.definition],"origin":row.origin,"depends":row.depends,"result":row.result,"children":[]}
			if row.depends>0: r._pending[row.depends].children.append(row.order)
		if not c.factions.restore_quest_work(r.persistence,packet,s.standing): return fail("FACT claims")
		return {"ok":true,"request":packet}
	if r.scope!=scope or r._ticket!=packet.content or r._character!=packet.payload.identity.character: return fail("retired character")
	if packet.phase=="hydrate":
		if not c.randomness.stage_quest(r.persistence,packet,s.rng): return fail("RULE stream")
		if not r.rewards.restore_work(r.persistence,packet,s.rewards,s.economy): return fail("reward or ECON sequence")
		r._elapsed = s.elapsed_ns
		r._talk = s.talk
		r.episodes.serial = s.episode
		r.episodes.notices.assign(s.notices)
		for key in s.cleanup: r._cleanup[int(key)] = s.cleanup[key]
		for key in s.starts:
			var row: Dictionary = s.starts[key]
			row.input.session = scope
			if row.result.kind in ["queued","waiting"]: row.result = r._pending[row.result.order].result
			r._deliveries[int(key)] = row
		for row in s.presentations: r.messages.restored[row.instance] = row
		if not _social(r,s.social): return fail("incompatible retained dialogue")
		r.social.restore_terms(s.social)
		var ids := []
		r.book.reset(scope)
		for q in r._instances.values():
			_ids(r._character,q.state,ids)
			r.book.index_instance(q,true)
			if not q.state.fault.is_empty(): r.episodes.providers[q.state.instance] = r.ports
		for o in r._outcomes.values(): _ids(r._character,o,ids)
		for order in r._pending: ids.append({"scope":r._character,"kind":"start","id":str(order)})
		for id in r._cleanup.keys()+r.rewards.faults.keys(): r.episodes.providers[id] = r.ports
		return {"ok":true,"request":packet,"identities":ids}
	if packet.phase=="link": return _link(r,packet,s)
	if packet.phase=="verify": return _verify(r,packet)
	return fail("unsupported phase")

# Rebuild text from the locked template and the saved facts. Offers have
# no live visit, interaction row or decision capability until a fresh visit.
static func _social(r: RefCounted,social: Dictionary) -> bool:
	const Words = preload("res://scripts/quest/message_text.gd")
	for row in social.follow.values()+social.rumors.values()+social.retained.values()+social.offers.values():
		var offer: bool = row.has("input")
		if offer:
			row.input.session = r.scope
			row.session = r.scope
			row.ticket = r._ticket
		for field in ["message","refusal","retained"]:
			if not row.has(field): continue
			var m: Dictionary = row[field]
			var read := Catalog.read(r._registry,r._ticket,"definition",m.quest)
			if not read.ok: return false
			var d: Dictionary = read.value
			var msg: String = m.message
			if not d.model.templates.has(msg):
				for key in d.model.templates:
					if Words.Templates.key(m.quest,key)==msg:
						msg = key
						break
			if not d.model.templates.has(msg): return false
			if offer:
				var scope := {"session":r.scope,"character":r._character,"quest":m.quest,"instance":row.id,"actor":row.input.giver,"operation":row.operation+("/no" if field=="refusal" else ""),"message":msg,"variant":m.variant}
				row[field] = Words.Text.prepare(r._registry,scope,Words.COLLECTION,Words.Templates.key(m.quest,msg),m.variant,d.model.templates[msg][str(m.variant)],m.values,d.source)
				row[field].entities = m.entities
			else:
				row[field] = Words.retain(r,d,{"message":msg,"timestamp":m.earned,"variant":m.variant,"values":m.values})
			if row[field].is_empty(): return false
	return true

# JSON integral metres become ints. Runtime marker options can contain
# floats, and typed collection equality is used again on first supply.
# Restore only the exact locked representation of the validated assignment.
static func _site_types(r: RefCounted,q: RefCounted) -> bool:
	var inputs: RefCounted
	for role in q.state.sites:
		var binding: Dictionary = q.state.sites[role]
		if binding.links.is_empty() and not binding.has("bounds"): continue
		if inputs==null: inputs = r.sites._inputs()
		var spec: Dictionary = q.definition.model.resources[role].site
		var matched := false
		for row in inputs.expand(inputs.geography(binding.site),spec,spec.tiers[binding.tier],q.state.origin):
			if row.room!=binding.room: continue
			if binding.has("bounds") and not preload("res://scripts/data/actor_input_formats.gd").equal_input(row.get("bounds"),binding.bounds): continue
			var links := {}
			for key in binding.links:
				for option in row.options.get(key,[]):
					if preload("res://scripts/data/actor_input_formats.gd").equal_input(option,binding.links[key]):
						links[key] = option.duplicate(true)
						break
			if links.size()!=binding.links.size(): continue
			binding.links = links
			if binding.has("bounds"): binding.bounds = row.bounds.duplicate(true)
			matched = true
			break
		if not matched: return false
	return true

# Only the replacement's runtime step may arm the indexes. Readiness and
# the prompt hold still prevent dispatch while the other steps run.
static func resume_runtime(r: RefCounted, owner: Object, packet: Dictionary) -> bool:
	var c: RefCounted = r.core()
	if r!=c.quests or not c.completion.participant_current(owner,packet,"runtime"): return false
	if r.scope.is_empty(): return true
	if r.scope!=packet.ticket.scope or r.book.session!=r.scope or r._character!=packet.selection.reference.identity.character or r._ticket!=packet.content: return false
	for q: RefCounted in r._instances.values():
		r.index_politics(q,true)
		r.casts.register(q,true)
		var s: Dictionary = q.state
		if r.messages.restored.has(s.instance): continue
		if not q.wake.is_empty() or not s.closing.is_empty() or s.links.values().any(func(link): return link.result!=""):
			r._wake(s.instance)
	return true

static func index_children(v: Dictionary,links: Dictionary,parents: Dictionary) -> void:
	for op in v.links:
		var edge: Dictionary = v.links[op]
		var ref := {"parent":v.instance,"operation":op}
		if edge.child: parents[edge.child] = ref
		elif edge.result=="": links[edge.order] = ref

static func _link(r: RefCounted,packet: Dictionary,s: Dictionary) -> Dictionary:
	var c: RefCounted = r.core()
	if not c.items.quest.compatible_quests(r._instances,r._cleanup): return fail("ITEM transfer or protected custody")
	if not c.world.discovery.compatible_quests(r._instances,r._cleanup): return fail("discovery assignment")
	if not c.world.crossing.restore_quest_answers(r.persistence,packet,s.answers): return fail("WORLD answer")
	if not c.economy.ready(r.scope,r._character): return fail("ECON beneficiary")
	for q in r._instances.values():
		var v: Dictionary = q.state
		if not r.deaths.compatible(v): return fail(v.definition+" defeat or attribution")
		for key in q.routes:
			if q.routes[key].all(func(i):return v.tasks[q.definition.model.tasks[i].id].dropped): continue
			if not c.placed_people.reservations.has(key): return fail(v.definition+" reservation "+key)
			if not r._routes.has(key): r._routes[key] = []
			r._routes[key].append(v.instance)
		index_children(v,r._links,r._parents)
		for task in v.tasks.values():
			if task.claim.has("cast") and not c.casting.cast_id(task.claim.cast,c.casting._serial): return fail(v.definition+" cast "+task.claim.cast)
	for group in [r.rewards.active,r.rewards.post]:
		for id in group:
			var rows: Dictionary = group[id] if is_same(group,r.rewards.post) else group[id].rows
			for row in rows.values():
				if not row.has("op"): continue
				var op: Dictionary = row.op
				if op.id in s.items.escrow:
					var held: Dictionary = c.items.quest.rewards.held.get(op.id,{})
					if held.get("input")!=op or held.record.id!=row.unit or c.items._possessions.has(c.items._id_key(row.unit)): return fail(op.definition+" escrow "+op.id)
				if op.id in s.items.answers and c.items.quest.rewards.deliveries.get(op.id,{}).get("input")!=op: return fail(op.definition+" posting "+op.id)
				if op.has("packet") and str(op.packet.sequence) in s.standing.pending and c.factions._pending.get(op.packet.sequence,{}).get("request")!=op.packet: return fail(op.definition+" standing "+op.id)
	return {"ok":true,"request":packet,"linked":true}

static func _verify(r: RefCounted,packet: Dictionary) -> Dictionary:
	var c: RefCounted = r.core()
	var w: RefCounted = c.world
	if not w.spatial.current(c.placement) or not w._assembly().registered(w._ticket): return fail("missing registered geometry")
	for q in r._instances.values():
		var v: Dictionary = q.state
		if v.giver!="":
			var person: Dictionary = r.ports.issuer(v.giver)
			if not r.ports.issuer_matches(v,person): return fail(v.definition+" issuer "+v.giver)
			if person.room==w.spatial._view.get("interior") and not person.loaded: return fail(v.definition+" occupied room "+v.giver)
		if not r.sites.compatible(q): return fail(v.definition+" incompatible marker")
		r.sites.register(q)
		var result: Dictionary = c.quest_members.restore_members(r.persistence,packet,q)
		if not result.ok: return fail(v.definition+" "+result.reason)
	return {"ok":true,"request":packet,"verified":true,"geometry":w.geometry(r.scope)}
