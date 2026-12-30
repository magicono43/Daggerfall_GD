extends RefCounted
## Controlled QUEST projection only. No registration in the native save bundle.
## Restore into a clean owner, or reconstruct an unchanged current projection.
const Pass = preload("res://scripts/quest/task_pass.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const VERSION := "quest-execution-9"

static func fingerprint(source: Dictionary) -> String:
	return Hash.digest({"definition":source.id,"model":source.model,"metadata":source.metadata,"provider":source.source.provider,"identity":source.source.identity})

static func capture(r: RefCounted) -> Dictionary:
	if r.casts.receiving or not r._operation.is_empty() or r.core().casting==null or not r.core().casting._work.is_empty(): return {}
	if not r.social.decision.is_empty() or not r.social.picker.is_empty(): return {}
	if not r.episodes.attempts.is_empty() or not r.journal.pending.is_empty() or r.core().calendar.committing() or r.core().world.crossing.busy() or r.core()._save_capture: return {}
	if r.core().calendar.pending() or r.core().rest.active() or r.core().travel.active() or not r.current() or r._busy or not r._choice.is_empty() or not r._confirm.is_empty(): return {}
	if r.messages.active==0 and r.ports.shell!=null and not r.ports.shell.get_ref().windows.top().is_empty(): return {}
	var presentations: Dictionary = r.messages.checkpoint()
	if presentations.is_empty() or r.social.feedback!="": return {}
	for delivery: Dictionary in r._deliveries.values():
		if not r._pending.has(delivery.result.order): return {}
	var data := {"timestamp":r.now(),"flags":r._flags.duplicate(),"outcomes":_pack(r._outcomes),"cleanup":_pack(r._cleanup),
		"schema":VERSION,"presentations":presentations.rows,"episode":r.episodes.serial,"notices":r.episodes.notices.duplicate(),"character":r._character,"sequence":r._sequence,"order":r._order,
		"serial":r._serial,"elapsed":r._elapsed,"history":r._history.duplicate(),"pending":[],"active":[]}
	for order: int in r._pending:
		var p: Dictionary = r._pending[order]
		var input: Dictionary = p.input.duplicate(true)
		# Preserve the caller's exact legacy request for an outstanding delivery.
		if r._deliveries.has(input.sequence): input.faction = r._deliveries[input.sequence].input.faction
		input.erase("session")
		data.pending.append({"order":order,"input":input,"origin":p.origin.duplicate(true),"depends":p.depends,"status":p.result.kind,"signature":fingerprint(p.source)})
	for q: RefCounted in r._instances.values():
		if q.state.terminal: return {}
		if not q.state.get("transfer",{}).is_empty() and not r.transport.compatible(q.state): return {}
		# A requested retry must first run its outstanding reconciliation.
		if q.state.fault.is_empty() and q.state.resume>=0:
			var name: String = q.definition.model.tasks[q.state.resume].id
			if q.state.tasks[name].has("retry"): return {}
		var state: Dictionary = q.state.duplicate(true)
		# Keep the outstanding interaction identity, never a transferable
		# authority to use an old room, incarnation or raycast.
		for task in q.definition.model.tasks:
			if not task.has("interaction"): continue
			var claim: Dictionary = state.tasks[task.id].claim
			for key in ["incarnation","revision","activation","access"]: claim.erase(key)
		data.active.append({"state":state,"signature":fingerprint(q.definition)})
	# A controlled reconstruction may resume only the live FACT binding.
	# Neither a standalone runtime nor a fresh branch can supply a substitute.
	if r==r.core().quests:
		var binding: Dictionary = r.core().factions.membership.recruitment.unfinished()
		if not binding.is_empty(): data["invitations"] = binding
	if not r._talk.is_empty(): data["talk"] = r._talk.duplicate(true)
	if r.social.blocked() or not r.social.policies.is_empty() or not r.social.retained.is_empty() or not r.social.rumors.is_empty():
		data.social = {"serial":r.social.serial,"offers":_offers(r.social.offers),"follow":_pack(r.social.follow),
			"rumors":_pack(r.social.rumors),"policies":_pack(r.social.policies),"retained":r.social.retained.duplicate(true)}
	var rewards: Dictionary = r.rewards.checkpoint()
	if rewards.is_empty(): return {}
	if not rewards.lines.is_empty() or not rewards.records.is_empty(): data.rewards = rewards
	data.coherence = Hash.digest(data)
	return data

# Do not serialize an approach claim (including live interaction handles).
# Recontact always needs a fresh claim under the unchanged live owner.
static func _offers(offers: Dictionary) -> Dictionary:
	var result := {}
	for owner in offers:
		var o: Dictionary = offers[owner].duplicate(true)
		o.erase("claim")
		o.erase("row")
		result[owner] = o
	return result

static func _pack(index: Dictionary) -> Dictionary:
	var packed := {}
	for id in index: packed[str(id)] = index[id].duplicate(true)
	return packed

static func _keys(value: Variant, expected: Dictionary) -> bool:
	if not value is Dictionary or value.size()!=expected.size(): return false
	for key: String in expected:
		if typeof(value.get(key))!=typeof(expected[key]): return false
	return true

static func _valid(r: RefCounted, q: RefCounted, value: Dictionary, claims: Dictionary) -> bool:
	if not _keys(value,q.state) or not _keys(value.locals,q.state.locals) or not _keys(value.tasks,q.state.tasks): return false
	# A recorded political fact can be rebound only to its live subscriber.
	if value.has("reward_targets") and (not r._instances.has(value.instance) or r._instances[value.instance].state.reward_targets!=value.reward_targets): return false
	if value.has("transfer") and (not r._instances.has(value.instance) or not r.transport.compatible(value)): return false
	if value.political!=r._instances.get(value.instance,q).state.political: return false
	var count := 0
	for name: String in q.definition.model.resources:
		var person: Dictionary = q.definition.model.resources[name]
		if person.kind!="person": continue
		count += 1
		var actor: Variant = value.actors.get(name)
		if not actor is String or actor.is_empty(): return false
		if not person.has("bound"):
			if actor!=value.giver: return false
		else:
			var npc: RefCounted = r.core().placed_people
			if person.bound.has("name") and (actor!=npc.generated_id(value.instance,name) or npc.generated.get(actor)!=value.instance): return false
			if person.bound.has("successor"):
				var pair: Dictionary = npc._replacements.get(value.instance,{})
				if pair.get("actor")!=actor or pair.get("role")!=name or npc.changes.get(pair.original,{}).get("actor")!=actor: return false
			elif person.bound.has("slot") and actor not in npc.quest_people(person.bound): return false
			if person.bound.has("faction") and not r.ports.authorized(npc.quest_person(actor),person.bound.faction): return false
	if count!=value.actors.size(): return false
	if not _resources(r,q.definition.model,value): return false
	var tasks: Array = q.definition.model.tasks
	if value.activated<0 or value.activated>r.core().calendar.query().timestamp or value.resume< -1 or value.resume>=tasks.size(): return false
	if value.terminal or not _timing(r,q,value): return false
	if not value.fault.is_empty() and value.fault.get("kind") not in ["rejected","uncertain","resource_unavailable","global_unavailable","inventory_unavailable","climate_unavailable","faction_unavailable","activation_failed","cancel_refused"]: return false
	if value.fault.get("kind") in ["rejected","uncertain"] and not value.fault.has("operation"): return false
	if value.fault.get("kind") in ["activation_failed","cancel_refused"] and not value.links.has(value.fault.get("operation")): return false
	if value.fault.get("kind") in ["uncertain","rejected"] and (value.resume<0 or not value.tasks[tasks[value.resume].id].has("retry")): return false
	for i in tasks.size():
		var task: Dictionary = tasks[i]
		var s: Dictionary = value.tasks[task.id]
		var template: Dictionary = q.state.tasks[task.id]
		if s.has("retry"):
			template.retry = ""
			if not s.get("done") is Array: return false
			if not s.get("next") is int or s.next<0 or s.next>=task.commands.size() or not s.get("run") is int or s.run<1: return false
			if task.commands[s.next].role!="operation": return false
			if value.fault.get("ordinal")!=s.next or value.fault.get("command")!=task.commands[s.next].id or s.next in s.get("done",[]): return false
			if i!=value.resume or s.retry not in ["uncertain","rejected"] or value.fault.get("kind")!=s.retry or value.fault.get("operation")!=q.operation_id(task.id,s.run,s.next): return false
		if not _keys(s,template) or s.run<0 or s.next<0 or s.next>task.commands.size() or (s.next>0 and value.resume!=i and (task.mode!="deadline" or not s.on)): return false
		if s.dropped and (s.on or not s.claim.is_empty() or s.next!=0): return false
		if s.next>0 and task.mode=="event" and s.claim.is_empty(): return false
		if s.next==0 and not s.receipts.is_empty(): return false
		if s.next>0 and s.run==0 and value.fault.is_empty(): return false
		if s.dropped and i==value.resume: return false
		var last := -1
		for n: Variant in s.done:
			if not n is int or n<=last or n>=task.commands.size() or task.commands[n].role!="operation" or s.run==0: return false
			last = n
		var owed := {}
		for receipt: Variant in s.receipts:
			if not receipt is Dictionary or not receipt.get("ordinal") is int or receipt.ordinal not in s.done or not receipt.has("value"): return false
			if receipt.ordinal>=s.next or owed.has(receipt.ordinal) or receipt.get("id")!=q.operation_id(task.id,s.run,receipt.ordinal): return false
			if task.commands[receipt.ordinal].id not in ["@quest:give","@quest:deliver"] or not r.ports.compatible(receipt): return false
			owed[receipt.ordinal] = true
		for n: int in s.done:
			if n<s.next and task.commands[n].id in ["@quest:give","@quest:deliver"] and not owed.has(n): return false
		if task.mode=="closing":
			for n in s.next:
				if task.commands[n].id in ["@quest:give","@quest:deliver"] and not owed.has(n): return false
		if not s.claim.is_empty():
			var event: Dictionary = s.claim
			if task.has("cast_event"):
				if not r._instances.has(value.instance) or event!=r._instances[value.instance].state.tasks[task.id].claim: return false
				continue
			if task.has("item_event"):
				if event.size()!=4 or event.get("source")!=task.item_event or event.get("id")!=value.objects.get(task.item_event.role) or not event.get("layout") is String or not event.get("location") is Array or event.location.size()!=3: return false
				continue
			if task.has("crossing"):
				if event.size()!=2 or event.get("crossing")!=task.crossing or not event.get("remaining") is int or event.remaining<1: return false
				continue
			if not task.has("interaction") or event.get("person")!=task.interaction.person or event.get("actor")!=value.actors[task.interaction.person] or event.get("action")!=task.interaction.action or not event.get("sequence") is int or event.sequence<=0 or not event.get("incarnation") is String: return false
			if task.interaction.role=="consume":
				var key := Hash.digest([event.incarnation,event.sequence])
				if claims.has(key): return false
				claims[key] = true
	return true

static func _resources(r: RefCounted, model: Dictionary, v: Dictionary) -> bool:
	var c: RefCounted = r.core()
	var roles: Dictionary = model.resources
	if not r.deaths.compatible(v): return false
	for role in v.restrictions:
		if not v.actors.has(role) or not v.restrictions[role] is Dictionary or v.restrictions[role].is_empty(): return false
	for role in v.actors:
		if c.placed_people._scoped.get(v.actors[role],{}).get([v.instance,role],{})!=v.restrictions.get(role,{}): return false
	for role in v.foes:
		if roles.get(role,{}).get("kind")!="foe" or not roles[role].has("bound"): return false
		var b: Dictionary = roles[role].bound
		var key := [v.instance,b.place,b.member]
		if c.enemies.quest.members.get(key,{}).get("actor")!=v.foes[role] or c.enemies.quest.actors.get(v.foes[role])!=key: return false
		if not c.actors.enemy_construction_present(r.scope,v.foes[role]) and not c.enemies._defeated.has(v.foes[role]): return false
	for role in v.dispositions:
		var rule: Dictionary = roles.get(role,{}).get("bound",{})
		if not rule.has("profile") or v.delivered.has(role) or v.objects.has(role) or v.dispositions[role] not in ["permanent","fail","redirect"]: return false
		if v.dispositions[role]!="permanent" and rule.get("loss")!=v.dispositions[role]: return false
	for role in v.delivered:
		if roles.get(role,{}).get("kind")!="item" or not v.delivered[role] is int or v.delivered[role]<=0 or v.delivered[role]>roles[role].get("bound",{}).get("quantity",0): return false
	for role in v.objects:
		if not roles.get(role,{}).get("bound",{}).has("profile") or not v.objects[role] is Dictionary or v.delivered.has(role): return false
	for role in roles:
		var b: Dictionary = roles[role].get("bound",{})
		if b.is_empty(): continue
		if b.has("place") and c.quest_members.roles.get([v.instance,b.place,b.member])!=role: return false
		if b.has("profile") and not c.items.quest.consistent(v,role,b): return false
	return true

static func _boundary(r: RefCounted) -> bool:
	if r.messages.active==0: return r._eligible()
	var c: RefCounted = r.core()
	return r.current() and not c.busy() and not c._save_capture and not c.world.crossing.busy() and not c.calendar.pending() and not c.calendar.committing() and not c.travel.active() and not c.rest.active() and c.snapshot().status=="alive" and r.messages.current(r.messages.pending[r.messages.active].prompt)

static func restore(r: RefCounted, owner: Object, session: String, data: Dictionary) -> bool:
	if not r._bind(owner,session) or not _boundary(r) or r._busy or not r.core()._plain_data(data,true): return false
	var existing := capture(r)
	if existing.is_empty() or not _keys(data,existing) or data.schema!=VERSION or data.character!=r._character: return false
	var plain := data.duplicate(true)
	plain.erase("coherence")
	if data.timestamp!=r.now() or data.coherence!=Hash.digest(plain): return false
	var live: bool = r._serial!=0 or r._order!=0
	if (live or data.has("rewards") or existing.has("rewards") or existing.has("social") or data.has("social")) and data!=existing: return false
	if live and data.outcomes.keys()!=existing.outcomes.keys(): return false
	if not live and (data.has("invitations") or not data.presentations.is_empty()): return false
	if data.serial<0 or data.sequence<0 or data.order<data.serial or data.order<data.sequence or data.elapsed<0 or data.elapsed>=r.PERIOD_NS: return false
	data = data.duplicate(true)
	for field in ["outcomes","cleanup"]:
		var unpacked := {}
		for key in data[field]:
			if not key is String or str(int(key))!=key: return false
			unpacked[int(key)] = data[field][key]
		data[field] = unpacked
	var queue := {}
	var deliveries := {}
	var instances := {}
	var claims := {}
	var once := {}
	var last := 0
	for id: Variant in data.history:
		if not id is String: return false
		var read: Dictionary = r._resolve(id)
		if data.history[id]!=true or not read.ok or not read.value.model.policy.once: return false
	for row: Variant in data.pending:
		if not row is Dictionary or not row.get("input") is Dictionary or not row.get("order") is int: return false
		if row.order<=last or row.order>data.order or row.get("status") not in ["queued","waiting"]: return false
		var input: Dictionary = row.input.duplicate(true)
		input.session = session
		if input.get("offer") is Dictionary and input.offer.has("invitation") and not data.has("invitations"): return false
		if not r._shape(input) or input.sequence>data.sequence or not row.get("depends") is int or row.depends< -1: return false
		var delivered := input.duplicate(true)
		if input.giver!="":
			var issuer: Dictionary = r.ports.issuer(input.giver)
			if not r.ports.authorized(issuer,input.faction): return false
			if input.faction is int and input.faction>0 and issuer.has("affiliation"): input.faction = issuer.affiliation.id
		var source: Dictionary = r._resolve(input.definition)
		if not source.ok or fingerprint(source.value)!=row.get("signature"): return false
		if input.mode not in source.value.model.starts or (input.wait and source.value.model.policy.attachment!="wait"): return false
		if input.sequence==0 and (input.mode!="scheduled" or input.after!=0 or input.wait): return false
		if row.depends<0 and (input.after==0 or queue.has(input.after)): return false
		if input.after>=row.order or (row.depends==0 and queue.has(input.after)): return false
		if row.depends>0 and (not queue.has(row.depends) or row.depends!=input.after): return false
		if row.depends>0: queue[row.depends].children.append(row.order)
		if row.status=="waiting" and (not input.wait or source.value.model.policy.attachment!="wait"): return false
		var result := {"ok":true,"kind":row.status,"order":row.order}
		if not row.get("origin") is Dictionary or row.origin.has("error") or row.origin!=r.sites.origin(input,source.value.model): return false
		queue[row.order] = {"input":input,"origin":row.origin,"source":source.value,"result":result,"depends":row.depends,"children":[]}
		if input.sequence>0:
			if deliveries.has(input.sequence): return false
			deliveries[input.sequence] = {"input":delivered,"result":result}
		last = row.order
	last = 0
	var occupied := []
	var opening_origins := {}
	for row: Variant in data.active:
		if not row is Dictionary or not row.get("state") is Dictionary: return false
		var v: Dictionary = row.state
		if not v.get("instance") is int or v.instance<=last or v.instance>data.serial: return false
		if not v.get("definition") is String or not v.get("activated") is int: return false
		if not v.get("giver") is String or not r.valid_faction(v.get("faction")): return false
		var source: Dictionary = r._resolve(v.definition)
		if not source.ok or fingerprint(source.value)!=row.get("signature"): return false
		if source.value.model.has("actions") and not live: return false
		var policy: Dictionary = source.value.model.policy
		if v.giver.is_empty() and source.value.model.resources.values().any(func(resource): return resource.get("selector")=="giver"): return false
		if policy.once:
			if once.has(v.definition) or not data.history.has(v.definition): return false
			once[v.definition] = true
		var check := {"giver":v.giver,"faction":v.faction,"offer":{},"prerequisites":[],"wait":false}
		if v.has("guild"):
			if not live or not r.guild.compatible(v): return false
			check.guild = v.guild
		elif live and r.rewards.asleep(v.instance) and r.ports.issuer(v.giver).is_empty():
			# Exact live comparison above already attests this admitted
			# obligation. A missing speaker cannot revoke an earned claim.
			if v.reward_targets!=r._instances[v.instance].state.reward_targets: return false
		elif r.ports.context(check,policy.merged({"attachment":"deferred"},true),v.activated)!="ready": return false
		var q := Pass.new(source.value,v,v.instance,v.activated)
		# Only the unchanged same-session provider can supply the live
		# binding. Never rebuild MOVE permissions from projection bytes.
		if not v.get("tasks") is Dictionary: return false
		for task in q.definition.model.tasks:
			if not task.has("interaction"): continue
			var cursor: Variant = v.tasks.get(task.id)
			if not cursor is Dictionary or not cursor.get("claim") is Dictionary: return false
			if cursor.claim.is_empty(): continue
			if not live: return false
			cursor.claim = r._instances[v.instance].state.tasks[task.id].claim.duplicate(true)
		if not _valid(r,q,v,claims): return false
		q.state = v.duplicate(true)
		q.index_roles()
		if v.giver.is_empty() and not v.origin.is_empty():
			check.settlement = v.origin.get("id","")
			# Only the exact live projection above can attest an opening at
			# the Hold. Recover its origin for site validation from the locked
			# plan, never from caller-supplied startup credentials.
			if live and check.settlement==preload("res://scripts/quest/startup_plan.gd").HOLD:
				if opening_origins.is_empty():
					var plan: Dictionary = r.Catalog.read(r._registry,r._ticket,"startup","")
					if not plan.ok: return false
					for entry in plan.value: opening_origins[entry.definition] = "startup/"+entry.id
				if not opening_origins.has(v.definition): return false
				check.origin = opening_origins[v.definition]
				check.sequence = 0
		if v.origin.has("error") or v.origin!=r.sites.origin(check,source.value.model) or not r.sites.validate(q,occupied) or not r.sites.compatible(q): return false
		q.rebuild()
		instances[v.instance] = q
		last = v.instance
	var parents := {}
	var links := {}
	var latest := {}
	if not _facts(r,data,instances,queue,once,parents,links,latest): return false
	var recovery := {}
	for id in instances:
		var q: RefCounted = instances[id]
		if not q.state.fault.is_empty():
			if not _fault(r,q): return false
			recovery[id] = q.state.fault
	recovery.merge(data.cleanup)
	if data.episode<0: return false
	var seen := {}
	var notices := []
	for id in recovery:
		var f: Dictionary = recovery[id]
		if not f.get("episode") is int or f.episode<1 or f.episode>data.episode or seen.has(f.episode): return false
		if not f.get("revision") is int or f.revision<1 or not f.get("delivered") is bool: return false
		seen[f.episode] = id
		if not f.delivered: notices.append(id)
	notices.sort_custom(func(a,b): return recovery[a].episode<recovery[b].episode)
	if r==r.core().quests and not r.core().world.discovery.compatible_quests(instances,data.cleanup): return false
	if r==r.core().quests and not r.core().items.quest.compatible_quests(instances,data.cleanup): return false
	for actor in data.get("talk",{}):
		var binding: Dictionary = data.talk[actor]
		var source: RefCounted = instances.get(binding.instance)
		if source==null or actor not in source.state.actors.values() or r.core().placed_people.quest_person(actor).is_empty(): return false
	var plan: Dictionary = r.messages.rebuild(data.presentations,instances)
	if plan.is_empty() or not r.social.compatible(data.get("social",{}),instances,data.outcomes): return false
	if notices!=data.notices or not _boundary(r) or not r.rebind(instances,live): return false
	if not r.messages.stage(plan): return false
	r.rewards._generation += 1
	r.episodes.reset()
	r.journal.reset()
	r.episodes.serial = data.episode
	r.episodes.notices.assign(notices)
	for id in recovery: r.episodes.providers[id] = r.ports
	r._parents = parents
	r._links = links
	r._latest = latest
	r._outcomes = data.outcomes.duplicate(true)
	r._cleanup = data.cleanup.duplicate(true)
	r._flags = data.flags.duplicate()
	r.book.reset(session)
	r._instances = instances
	r._givers.clear()
	r._political.clear()
	r.casts.waiting.clear()
	for id in instances:
		r.index_giver(instances[id],true)
		r.index_politics(instances[id],true)
		r.casts.register(instances[id],true)
		r.sites.remove(id)
		r.sites.register(instances[id])
		if r.sites.participant()!=null and r.sites.participant()==r.core().quest_members: r.core().quest_members.register(instances[id])
	r._pending = queue
	r._deliveries = deliveries
	r._serial = data.serial
	r._order = data.order
	r._sequence = data.sequence
	r._history = data.history.duplicate()
	r._elapsed = data.elapsed
	r._awake.clear()
	for q: RefCounted in instances.values():
		r.book.index_instance(q,true)
		var waiting: bool = q.state.links.values().any(func(link): return not link.result.is_empty())
		if r.rewards.asleep(q.state.instance): continue
		if plan.pending.get(q.state.instance,{}).get("status")=="deferred": continue
		if (waiting or not q.wake.is_empty() or not q.state.closing.is_empty()) and q.state.fault.is_empty(): r._awake.append(q.state.instance)
	r._talk = data.get("talk",{})
	r.social.restore_terms(data.get("social",{}))
	r.messages.publish(plan)
	return true

static func _fault(r: RefCounted,q: RefCounted) -> bool:
	var s: Dictionary = q.state
	var f: Dictionary = s.fault
	var phase := "execution" if s.closing.is_empty() else "finalization"
	if f.kind=="activation_failed": phase = "activation"
	if f.get("phase")!=phase or not f.get("operation") is String: return false
	if f.has("blocked") and f.blocked not in ["resource_unavailable","inventory_unavailable","global_unavailable","climate_unavailable","faction_unavailable"]: return false
	for key in f:
		if key not in ["phase","operation","episode","revision","delivered","kind","command","span","ordinal","reason","blocked"]: return false
	match f.kind:
		"resource_unavailable":
			return f.operation=="resources-"+str(s.instance) and not f.has("ordinal")
		"cancel_refused","activation_failed":
			var link: Dictionary = s.links[f.operation]
			var ordinal: int = f.operation.get_slice("/",3).to_int()
			var slot := "command:%s:%d"%[f.operation.get_slice("/",1),ordinal]
			if f.get("command")!=link.mode or f.get("ordinal")!=ordinal or f.get("span")!=q.definition.spans.get(slot): return false
			if f.kind=="activation_failed": return s.closing.is_empty() and link.get("result")=="activation_failed"
			return not s.closing.is_empty() and link.mode=="@quest:link" and link.args[1].value=="cancel" and link.child>0
	if s.resume<0 or not f.get("ordinal") is int: return false
	var t: Dictionary = q.definition.model.tasks[s.resume]
	var cursor: Dictionary = s.tasks[t.id]
	if not q.allowed(t) or f.ordinal<0 or f.ordinal>t.commands.size() or s.resume not in q.wake: return false
	if f.ordinal<t.commands.size():
		if f.get("command")!=t.commands[f.ordinal].id or f.get("span")!=q.definition.spans["command:%s:%d"%[t.id,f.ordinal]]: return false
	if f.kind in ["inventory_unavailable","global_unavailable","climate_unavailable","faction_unavailable"]:
		if f.operation!=q.operation_id(t.id,cursor.run,cursor.next)+"/read" or cursor.has("retry"): return false
		if f.ordinal==t.commands.size(): return t.mode=="monitor" and cursor.next==f.ordinal and f.kind=="global_unavailable"
		if cursor.next!=f.ordinal and not (cursor.next==0 and t.mode in ["rising","continuous","event"]): return false
		if f.kind=="climate_unavailable": return f.command=="@quest:weather"
		if f.kind=="faction_unavailable": return f.command in ["@quest:standing","@quest:reaction","@quest:power","@quest:political","@quest:regional","@quest:transition"]
		return f.command in ["@quest:has-item","@quest:has-category"] if f.kind=="inventory_unavailable" else f.command=="@quest:when"
	if f.get("reason") not in ["rejected","uncertain","invalid_clock_start","ending_conflict","circular_wait","consumed","unavailable_child","unavailable_handler","invalid_policy","unavailable_cleanup","unavailable_resource","unavailable_event","unavailable_faction","missing","unavailable"]: return false
	if not cursor.on or f.kind=="uncertain" and f.command not in ["@quest:transport","@quest:give","@quest:deliver","@quest:say","@quest:reveal"]: return false
	if f.command in ["@quest:give","@quest:deliver","@quest:say","@quest:reveal"] and f.reason!=f.kind: return false
	return r.ports.compatible_work(f.duplicate(true))

static func _timing(r: RefCounted,q: RefCounted,v: Dictionary,historical_text := false) -> bool:
	var model: Dictionary = q.definition.model
	if not valid_clocks(model,v.clocks,v.activated,r.now()): return false
	return _periods(r,q,v,model,historical_text)

static func valid_clocks(model: Dictionary,clocks: Dictionary,activated: int,at: int) -> bool:
	for id in clocks:
		var spec: Dictionary = model.resources.get(id,{})
		var c: Variant = clocks[id]
		if spec.get("kind")!="clock" or not _keys(c,{"status":"","duration":0,"run":0,"due":0,"remaining":0}): return false
		if c.run<1 or c.duration<1 or c.duration%60000!=0 or c.duration!=spec.get("duration_ms",c.duration): return false
		if spec.has("low") and (c.duration<spec.low*60000 or c.duration>spec.high*60000): return false
		if (spec.has("route") or spec.has("destination")) and (c.duration<spec.minimum or (c.duration!=spec.minimum and c.duration%(60000*spec.multiplier)!=0)): return false
		match c.status:
			"running":
				if c.due<=at or c.due-at>c.duration or c.remaining!=0: return false
			"stopped":
				if c.due!=0 or c.remaining<=0 or c.remaining>c.duration: return false
			"expired":
				if c.due<=activated or c.due>at or c.remaining!=0: return false
			_: return false
	for id in model.resources:
		if model.resources[id].get("activation",false) and not clocks.has(id): return false
	return true

static func _periods(r: RefCounted,q: RefCounted,v: Dictionary,model: Dictionary,historical_text: bool) -> bool:
	var count := 0
	for id in model.resources:
		var spec: Dictionary = model.resources[id]
		if spec.kind=="every":
			count += 1
			var n: Variant = v.periods.get(id)
			if not n is int: return false
			if n==0:
				if r.now()<=9223372036854775807-spec.period: return false
			elif n<=r.now() or n-r.now()>spec.period or (n-v.activated)%spec.period!=0: return false
	if v.periods.size()!=count: return false
	for key in v.deferred:
		var pending: Variant = v.deferred[key]
		if not _keys(pending,{"task":"","at":0,"count":0}) or not v.periods.has(pending.task): return false
		var period: int = model.resources[pending.task].period
		if pending.at<=v.activated or pending.at>r.now() or (pending.at-v.activated)%period!=0: return false
		var boundary := 0
		for clock in v.clocks:
			var c: Dictionary = v.clocks[clock]
			if c.status=="expired" and c.due<=pending.at and v.tasks[clock].get("on")==true:
				boundary = maxi(boundary,c.due)
		if key!=str(boundary)+"/"+pending.task or pending.count<1: return false
		if pending.count>1+(pending.at-maxi(boundary,v.activated+period))/period: return false
	if not _earned(r,q.definition,v,r.now(),historical_text): return false
	var slots := {}
	for msg in v.journal:
		r.Words.objective(model,slots,msg)
		var spec: Dictionary = model.get("map_links",{}).get(msg,{})
		if not spec.is_empty() and (not v.sites.has(spec.role) or v.earned[msg].link!=r.Words.place_link(spec,v.sites[spec.role])): return false
	if slots!=v.objectives: return false
	for msg in v.shown:
		if msg not in model.get("once",[]) or v.shown[msg]!=true: return false
	for role in v.clues:
		var clue: Variant = v.clues[role]
		if not clue is Dictionary or not clue.get("entry") is Dictionary: return false
		var msg: Variant = clue.entry.get("message")
		if model.get("clues",{}).get(msg,{}).get("role")!=role: return false
		if clue.entry.has("link") or not r.Words.valid_entry(r,q.definition,clue.entry,msg,v.activated,r.now(),historical_text) or clue.get("entity")!=clue.entry.entities.get(role): return false
	var end: Dictionary = v.closing
	if end.is_empty(): return true
	if not _keys(end,{"operation":"","status":"","source":"","steps":[],"delay":0}) or end.operation.is_empty() or end.status not in ["success","failure","abandoned"]: return false
	if end.delay<0 or end.delay>2 or (q.definition.metadata.format!="dfu" and end.delay!=0): return false
	if end.status=="abandoned" and not model.get("endings",{}).has("abandoned"): return false
	if end.status!="abandoned":
		var origin := false
		for t: Dictionary in model.tasks:
			for n in t.commands.size():
				if t.commands[n].id!=("@quest:end" if end.status=="success" else "@quest:fail"): continue
				if n in v.tasks[t.id].get("done",[]) and end.operation==q.operation_id(t.id,v.tasks[t.id].get("run",0),n): origin = true
		if not origin: return false
	if end.source!="" and (v.resume<0 or model.tasks[v.resume].id!=end.source): return false
	for step in end.steps:
		if not v.tasks.has(step) or v.tasks[step].get("on")!=true: return false
		if q.definition.metadata.format!="dfu" and step!=model.get("endings",{}).get(end.status,{}).get("task"): return false
	return true

static func _earned(r: RefCounted, source: Dictionary, v: Dictionary, stop: int,historical_text := false) -> bool:
	if v.earned.size()!=v.journal.size(): return false
	var previous: int = v.activated
	var seen := {}
	for msg in v.journal:
		if not msg is String or seen.has(msg) or not r.Words.valid_entry(r,source,v.earned.get(msg),msg,previous,stop,historical_text): return false
		var link: Variant = v.earned[msg].get("link")
		var spec: Dictionary = source.model.get("map_links",{}).get(msg,{})
		if spec.is_empty():
			if v.earned[msg].has("link"): return false
		elif not link is Dictionary or not link.has_all(["site","layout","pixel","region","building"]) or link.size()!=7 or link.get("role")!=spec.role or link.get("precision")!=spec.precision or not link.site is String or not link.layout is String or not link.building is Array or not link.pixel is Array or link.pixel.size()!=2 or not link.region is String: return false
		# A terminal result no longer owns a live site binding. Require
		# the original same-session link instead of trusting new bytes.
		if link!=null and v.has("status") and r._outcomes.get(v.instance,{}).get("earned",{}).get(msg)!=v.earned[msg]: return false
		seen[msg] = true
		previous = v.earned[msg].timestamp
	return true

static func _facts(r: RefCounted,data: Dictionary,instances: Dictionary,queue: Dictionary,once: Dictionary,parents: Dictionary,links: Dictionary,latest: Dictionary) -> bool:
	for key in data.flags:
		if not key is String or not data.flags[key] is bool or not r.Catalog.read(r._registry,r._ticket,"story",key).ok: return false
	var last := -1
	for id in data.outcomes:
		var o: Variant = data.outcomes[id]
		if not id is int or id<1 or id>data.serial or instances.has(id): return false
		if not o is Dictionary or not r.valid_faction(o.get("faction")): return false
		if o.has("guild") and (not r._outcomes.has(id) or not r.guild.compatible(o)): return false
		if not _keys(o,{"instance":0,"definition":"","status":"","timestamp":0,"message":"","title":"","entries":[],"earned":{},"final_entry":{},"summary":"","journal":[],"giver":"","faction":o.faction,"activated":0,"signature":""}.merged({"deadlines":{}} if o.has("deadlines") else {}).merged({"guild":{}} if o.has("guild") else {})): return false
		if o.instance!=id or o.status not in ["success","failure","abandoned"] or o.activated<0 or o.timestamp<o.activated or o.timestamp>data.timestamp or o.timestamp<last: return false
		var read: Dictionary = r._resolve(o.definition)
		if not read.ok or fingerprint(read.value)!=o.signature or not valid_clocks(read.value.model,o.get("deadlines",{}),o.activated,o.timestamp): return false
		var model: Dictionary = read.value.model
		if model.policy.once:
			if once.has(o.definition) or not data.history.has(o.definition): return false
			once[o.definition] = true
		if o.status=="abandoned" and not model.get("endings",{}).has(o.status): return false
		if o.message!=model.get("endings",{}).get(o.status,{}).get("message",""): return false
		var title: String = read.value.metadata.title
		if title.is_empty(): title = read.value.metadata.name
		if o.title!=title or not _earned(r,read.value,o,o.timestamp): return false
		if o.message.is_empty():
			if o.summary!=title or not o.final_entry.is_empty(): return false
		elif o.final_entry.has("link") or not r.Words.valid_entry(r,read.value,o.final_entry,o.message,o.timestamp,o.timestamp) or o.summary!=o.final_entry.fallback: return false
		if o.entries.size()!=o.journal.size(): return false
		for n in o.journal.size():
			var msg: Variant = o.journal[n]
			if not model.messages.has(msg) or o.entries[n]!=o.earned[msg].fallback: return false
		if data.cleanup.has(id):
			var work: Variant = data.cleanup[id]
			if not _keys(work,{"operation":"","step":0,"kind":"","phase":"","owner":"","span":{},"episode":0,"revision":0,"delivered":false}): return false
			if work.phase!="cleanup" or work.kind not in ["uncertain","rejected"] or work.step<0 or work.step>=model.get("cleanup",[]).size(): return false
			if work.operation!="cleanup-%d/%d"%[id,work.step] or work.owner!=model.cleanup[work.step] or work.span!=read.value.spans["cleanup:"+work.owner]: return false
			if not r.ports.compatible_cleanup(work.duplicate(true)): return false
		latest[o.definition] = id
		last = o.timestamp
	for id in data.cleanup:
		if not data.outcomes.has(id): return false
	for id in instances:
		var q: RefCounted = instances[id]
		for op in q.state.links:
			var link: Variant = q.state.links[op]
			if not _keys(link,{"order":0,"child":0,"target":"","mode":"","result":"","args":[]}): return false
			if link.order<1 or link.order>data.order or link.mode not in ["@quest:follow","@quest:link"]: return false
			var found := false
			for t: Dictionary in q.definition.model.tasks:
				for n in t.commands.size():
					var cmd: Dictionary = t.commands[n]
					if cmd.id!=link.mode or cmd.args!=link.args or cmd.args[0].value!=link.target: continue
					var run: int = str(op).get_slice("/",2).to_int()
					if run>0 and run<=q.state.tasks[t.id].run and op==q.operation_id(t.id,run,n): found = true
			if not found: return false
			var ref := {"parent":id,"operation":op}
			if link.child==0:
				if link.result in ["activation_failed","unavailable"] and not queue.has(link.order): continue
				if not link.result.is_empty() or not queue.has(link.order) or links.has(link.order) or queue[link.order].input.origin!=op or queue[link.order].input.definition!=link.target: return false
				links[link.order] = ref
			else:
				if link.child<=id or parents.has(link.child) or link.mode!="@quest:link" or queue.has(link.order): return false
				if link.result.is_empty():
					if not instances.has(link.child) or instances[link.child].state.definition!=link.target: return false
				elif data.outcomes.get(link.child,{}).get("status")!=link.result or data.outcomes[link.child].definition!=link.target: return false
				parents[link.child] = ref
	return true
