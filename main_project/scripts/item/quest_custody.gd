extends RefCounted
## ITEM keeps live links until actual disposition and results only until
## QUEST consumes the outstanding suffix. Scene objects never own a unit.
var _owner: WeakRef
var rewards: RefCounted
var links := {}
var pending := {}
var _permitted := {}

func _init(owner: RefCounted) -> void:
	_owner = weakref(owner)
	rewards = preload("res://scripts/item/quest_rewards.gd").new(owner)

func native_work() -> Dictionary:
	var escrow := {}
	for key in rewards.held:
		var slot: Dictionary = rewards.held[key]
		escrow[key] = {"record":slot.record,"input":slot.input}
	return {"links":links,"handins":pending,"escrow":escrow,"answers":rewards.deliveries}

func retire() -> void:
	rewards.reset()
	links.clear()
	pending.clear()
	_permitted.clear()

func inventory() -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var c: RefCounted = a._core.get_ref()
	var access: Dictionary = c.interactions.player_inventory_context(a._scope,c.player_actor)
	if not access.ok: return {}
	var player: Object = access.requester.get_ref()
	var target: Dictionary = a.collections._container(player,access.context,access.context.inventory)
	if not target.ok: return {}
	return {"player":player,"context":access.context,"container":target.record}

func current(record: Dictionary) -> bool:
	var a: RefCounted = _owner.get_ref()
	var key: String = a._id_key(record.id)
	var link: Dictionary = links.get(key,{})
	if link.is_empty() or not record.state.quest or record!=a._possessions.get(key): return false
	return link.profile==record.profile and valid_protected_book(record)

func valid_protected_book(record: Dictionary) -> bool:
	var a: RefCounted = _owner.get_ref()
	if record.quantity!=1 or record.kind!="book" or not record.state.quest: return false
	var ordinary := record.duplicate(true)
	ordinary.state.quest = false
	return a.special_record(ordinary)

## Only a fresh WORLD placement or exact return to the player's inventory
## may use the transfer route. No ordinary split, deposit, sale or use.
func permits(record: Dictionary, action: String, request: Dictionary) -> bool:
	var a: RefCounted = _owner.get_ref()
	var c: RefCounted = a._core.get_ref()
	if not current(record): return false
	if action=="quest": return _permitted.has(a._id_key(record.id))
	if action!="transfer" or request.get("id")!=record.id or request.get("quantity")!=1: return false
	var piles: RefCounted = c.world.piles
	if piles.requires_guard(request):
		return request==piles._work.request and movable(record,false)
	return request.get("destination")==c.interactions._context.get("inventory") and movable(record,true)

func movable(record: Dictionary, remote: bool) -> bool:
	if not current(record): return false
	var a: RefCounted = _owner.get_ref()
	var c: RefCounted = a._core.get_ref()
	var link: Dictionary = links[a._id_key(record.id)]
	if remote:
		if c.corpses.read_context(a._scope,record.custody.owner):
			var actor: String = c.corpses._contexts[record.custody.owner]
			var body: Dictionary = c.corpses.access(a._scope,actor)
			return body.ok and body.corpse==record.custody.owner and body.container==record.custody.get("container") and c.interactions._lease.get("remote",{}).get("inventory")==body.container and can_report(record,"@quest:recovered")
		var pile: Dictionary = c.world.piles.records.get(record.custody.owner,{})
		return pile.has("dropped_at_ms") and pile.container==record.custody.get("container") and can_report(record,"@quest:recovered")
	return link.drop=="outdoor" and c.world.outdoors() and c.world.spatial.active() and record.custody.context==c.player_actor and record.custody.get("container")==c.interactions._context.get("inventory") and can_report(record,"@quest:dropped")

func can_report(record: Dictionary, action: String) -> bool:
	return _event(record,action,false)

func report(record: Dictionary, action: String) -> bool:
	return _event(record,action,true)

func _event(record: Dictionary, action: String, commit: bool) -> bool:
	var a: RefCounted = _owner.get_ref()
	var c: RefCounted = a._core.get_ref()
	var link: Dictionary = links.get(a._id_key(record.id),{})
	if link.is_empty() or not current(record) or not c.quests.current(): return false
	var q: RefCounted = c.quests._instances.get(link.instance)
	if q==null or q.state.objects.get(link.role)!=record.id or not q.state.closing.is_empty(): return false
	var source := {"role":link.role,"action":action}
	var tasks: Array = q.definition.model.tasks
	var ready := []
	for i in tasks.size():
		if tasks[i].get("item_event")!=source: continue
		var task: Dictionary = q.state.tasks[tasks[i].id]
		if task.dropped: continue
		if not task.claim.is_empty() or not q.state.fault.is_empty(): return false
		ready.append(i)
	if ready.is_empty(): return action!="@quest:used" or link.use!="intercept"
	if commit:
		var position: Vector3 = c.world.spatial._local_pose
		var location := [position.x,position.y,position.z]
		if action=="@quest:dropped": location = c.world.piles.records[record.custody.owner].placement.duplicate()
		for i in ready:
			q.claim(i,{"source":source,"id":record.id,"layout":c.world._state.layout,"location":location})
		c.quests._wake(link.instance)
	return true

func can_read(record: Dictionary) -> bool:
	var a: RefCounted = _owner.get_ref()
	return current(record) and links[a._id_key(record.id)].use=="read"

func letter(record: Dictionary, locale: String, body := false) -> Dictionary:
	if not can_read(record): return {}
	var a: RefCounted = _owner.get_ref()
	var r: RefCounted = a._core.get_ref().quests
	var link: Dictionary = links[a._id_key(record.id)]
	var q: RefCounted = r._instances.get(link.instance)
	if q==null or q.state.objects.get(link.role)!=record.id: return {}
	var msg: String = q.definition.model.get("letters",{}).get(link.role,"")
	if msg=="": return {}
	var title := preload("res://scripts/save/presentation.gd").text(a.definitions,locale,"letter","Letter",{},"quest-items")
	var edition := {"title":title,"author":"","letter":msg,"sections":[]}
	if not body: return edition
	var words = preload("res://scripts/quest/message_text.gd")
	var message := words.prepare(r,q,msg,"letter/"+link.role)
	var rendered := words.render(r,message,locale)
	if not rendered.ok: return {"error":true}
	for page in words.pages(rendered.tokens):
		var lines := PackedStringArray()
		var centers := []
		for line in page:
			if line[1]: centers.append(lines.size())
			lines.append(line[0])
		edition.sections.append({"anchor":msg,"lines":lines,"centers":centers})
	return edition

func _matches(record: Dictionary, id: int, role: String) -> bool:
	if record.is_empty() or not current(record): return false
	var a: RefCounted = _owner.get_ref()
	var link: Dictionary = links[a._id_key(record.id)]
	return link.instance==id and link.role==role

## Detached marker and ground custody remain retrievable. A missing
## record or an unrecognized destination requires recovery, never loss.
func message_name(instance: int, role: String, id: Dictionary) -> String:
	if id.is_empty() or not known(instance,role,id): return ""
	var a: RefCounted = _owner.get_ref()
	var record: Dictionary = a._possessions[a._id_key(id)]
	var template: String = record.get("definition",{}).get("record",record.profile)
	var read: Dictionary = a.definitions.query("item-spell.inputs","catalog",template)
	return read.record.value.data.name if read.ok else ""

func known(instance: int, role: String, id: Dictionary) -> bool:
	var a: RefCounted = _owner.get_ref()
	var key: String = a._id_key(id)
	var record: Dictionary = a._possessions.get(key,{})
	var link: Dictionary = links.get(key,{})
	if record.is_empty() or not record.state.quest or record.id!=id or link.get("instance")!=instance or link.role!=role: return false
	var custody: Dictionary = record.custody
	if custody.owner=="quest": return custody.context=="marker"
	var c: RefCounted = a._core.get_ref()
	var container: Dictionary = custody.get("container",{})
	if container.is_empty() or not a.collections._members.get(a._id_key(container),{}).has(key): return false
	if custody.context==c.player_actor: return container==c.interactions._context.get("inventory")
	if link.has("actor"):
		var s: Dictionary = c.corpses.association(link.actor)
		if not s.is_empty() and custody.owner==s.corpse and custody.context==s.corpse: return container==s.container
	return a.outdoor.has_clock(custody.owner) and c.world.piles.records.get(custody.owner,{}).get("container")==container

## When a delivery response was lost, the exact pre-transfer ID is still
## attached to the task until its committed ITEM result is reconciled.
func consistent(state: Dictionary, role: String, b: Dictionary) -> bool:
	var a: RefCounted = _owner.get_ref()
	if state.delivered.has(role) or state.dispositions.has(role): return not state.objects.has(role)
	if not state.objects.has(role):
		if b.source=="corpse":
			var s: Dictionary = a._core.get_ref().corpses.association(state.foes.get(b.foe,""))
			return s.is_empty() or (not s.ready and not s.work.has("original-items"))
		return b.source=="grant"
	var id: Dictionary = state.objects[role]
	var key: String = a._id_key(id)
	var record: Dictionary = a._possessions.get(key,{})
	if not record.is_empty():
		if not known(state.instance,role,id) or not _matches(record,state.instance,role): return false
		var link: Dictionary = links[key]
		return link.profile==b.profile and link.use==b.use and link.ending==b.ending and link.drop==b.get("drop","")
	var work: Dictionary = pending.get(state.fault.get("operation",""),{})
	if work.is_empty() or state.fault.get("kind")!="uncertain" or work.op.command!="@quest:deliver": return false
	var value: Dictionary = work.result.receipt
	return value.instance==state.instance and value.role==role and value.units==[{"id":id,"quantity":1}]

func compatible_quests(instances: Dictionary, cleanup_work: Dictionary) -> bool:
	var a: RefCounted = _owner.get_ref()
	for key: String in links:
		var link: Dictionary = links[key]
		var item: Dictionary = a._possessions.get(key,{})
		if not _matches(item,link.instance,link.role): return false
		if cleanup_work.has(link.instance): continue
		var q: RefCounted = instances.get(link.instance)
		if q==null or q.state.objects.get(link.role)!=item.id: return false
	for id: String in pending:
		var op: Dictionary = pending[id].op
		var q: RefCounted = instances.get(op.instance)
		if q==null or op.session!=a._scope or q.state.resume<0: return false
		var task: Dictionary = q.definition.model.tasks[q.state.resume]
		var s: Dictionary = q.state.tasks[task.id]
		if q.state.fault.get("operation")==id:
			if s.get("retry")!="uncertain" or task.commands[s.next].args!=op.args: return false
			if op.command=="@quest:deliver" and (s.claim.get("actor")!=op.actor or s.claim.get("selection")!=op.selection): return false
		elif not s.receipts.any(func(row):return row.id==id and compatible(row)): return false
	return true

func _proposal(q: RefCounted, role: String, access: Dictionary) -> Array:
	var a: RefCounted = _owner.get_ref()
	var b: Dictionary = q.definition.model.resources[role].bound
	var required: int = b.quantity-q.state.delivered.get(role,0)
	if required<=0 or access.is_empty(): return []
	var units := []
	var total := 0
	var now: int = a._core.get_ref().calendar.query().timestamp
	var keys: Variant = a.collections._members[a._id_key(access.container.id)]
	if b.has("profile"):
		if not q.state.objects.has(role): return []
		keys = [a._id_key(q.state.objects[role])]
	for key: String in keys:
		var record: Dictionary = a._possessions.get(key,{})
		if record.is_empty() or record.custody.get("container")!=access.container.id: continue
		var count := 0
		if b.has("profile"):
			if _matches(record,q.state.instance,role): count = record.quantity
		else:
			count = a.objective_units(record,b.match,b.key,now)
		if count<=0 or record.state.equipped or record.has("money") or not a.collections.access(access.player,access.context,record).ok: continue
		total += count
		units.append({"id":record.id.duplicate(),"revision":record.revision,"quantity":count})
	if total<required and not b.get("partial",false): return []
	return units

func carrying(q: RefCounted, role: String) -> bool:
	var b: Dictionary = q.definition.model.resources[role].bound
	if b.has("profile"): return not choices(q,role).is_empty()
	var a: RefCounted = _owner.get_ref()
	var left: int = b.quantity-q.state.delivered.get(role,0)
	if left<=0: return false
	return a.quest_units(a._scope,b.match,b.key,1 if b.partial else left).get("value",false)

func choices(q: RefCounted, role: String) -> Array:
	return _proposal(q,role,inventory())

func _create(b: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var profile: Dictionary = a._profile(b.profile)
	if not profile.ok: return {}
	var result: Dictionary = a._calculate({"profile":b.profile,"quantity":1,"body":profile.profile.bodies[0],"category":"neutral"},{"pool":[b.profile],"worn":false})
	if not result.ok: return {}
	result.record.state.quest = true
	result.record.revision = 1
	return result.record

func _link(q: RefCounted, role: String, record: Dictionary) -> void:
	var a: RefCounted = _owner.get_ref()
	var b: Dictionary = q.definition.model.resources[role].bound
	links[a._id_key(record.id)] = {"instance":q.state.instance,"role":role,"profile":b.profile,"use":b.use,"ending":b.ending,"drop":b.get("drop","")}
	q.state.objects[role] = record.id.duplicate()

## Last admission step. Validate all existing identities and constructors
## before allocating any marker item or changing any possession.
func bind_items(r: RefCounted, q: RefCounted) -> bool:
	var a: RefCounted = _owner.get_ref()
	var roles := []
	for role: String in q.definition.model.resources:
		var v: Dictionary = q.definition.model.resources[role]
		if v.kind=="item" and v.get("bound",{}).get("source") in ["marker","existing"]: roles.append(role)
	if roles.is_empty(): return true
	if r!=a._core.get_ref().quests or not r._busy or q.state.instance!=r._serial+1 or not a._begin({}): return false
	var staged := {}
	var used := {}
	var categories := []
	for role: String in roles:
		var b: Dictionary = q.definition.model.resources[role].bound
		if b.source=="existing":
			var access := inventory()
			if access.is_empty(): break
			for key: String in a.collections._members[a._id_key(access.container.id)]:
				var record: Dictionary = a._possessions[key]
				if used.has(key) or record.profile!=b.profile or record.quantity!=1 or not a.special_record(record): continue
				if not a.collections.access(access.player,access.context,record).ok: continue
				if staged.has(role):
					a._end({})
					return false
				used[key] = true
				staged[role] = record
		else:
			var record := _create(b)
			if record.is_empty(): break
			record.custody = {"owner":"quest","context":"marker"}
			categories.append(record.identity_category)
			staged[role] = record
	if staged.size()!=roles.size() or not r.current():
		a._end({})
		return false
	var allocated: Dictionary = a._allocator.allocate_many(categories)
	if not allocated.ok:
		a._end({})
		return false
	for role: String in roles:
		var record: Dictionary = staged[role]
		if record.has("id"):
			record.revision += 1
			record.state.quest = true
			a.collections._containers[a._id_key(record.custody.container)].revision += 1
		else:
			record.id = allocated.ids.pop_front()
			a._possessions[a._id_key(record.id)] = record
		_link(q,role,record)
	a._end({})
	return true

func _commit(access: Dictionary, plan: Dictionary, categories: Array, operation: String, guard := Callable()) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var request: Dictionary = access.context.merged({"action":"quest","request":operation},true)
	_permitted = plan
	var result: Dictionary = a.collections._commit(access.player,request,plan,categories,"quest",Callable(),guard)
	_permitted = {}
	return result

func _carry(access: Dictionary, record: Dictionary) -> void:
	record.custody = {"owner":access.container.owner,"context":access.container.context,"container":access.container.id.duplicate()}

func marker(q: RefCounted, role: String) -> bool:
	var a: RefCounted = _owner.get_ref()
	var record: Dictionary = a._possessions.get(a._id_key(q.state.objects.get(role,{})),{})
	return _matches(record,q.state.instance,role) and record.custody.owner=="quest"

func pickup(owner: RefCounted, q: RefCounted, role: String, guard: Callable) -> bool:
	var a: RefCounted = _owner.get_ref()
	var c: RefCounted = a._core.get_ref()
	if owner!=c.interactions or c.quests._instances.get(q.state.instance)!=q or not marker(q,role) or not guard.is_valid(): return false
	if not can_report(a._possessions[a._id_key(q.state.objects[role])],"@quest:recovered"): return false
	var access := inventory()
	if access.is_empty() or not a._begin({}): return false
	var key: String = a._id_key(q.state.objects[role])
	var record: Dictionary = a._possessions[key].duplicate(true)
	_carry(access,record)
	record.revision += 1
	var result := _commit(access,{key:record},[],"quest-pickup",guard)
	if result.ok: report(a._possessions[key],"@quest:recovered")
	a._end(result)
	return result.ok

func on_body(q: RefCounted, role: String, actor: String) -> bool:
	var a: RefCounted = _owner.get_ref()
	var s: Dictionary = a._core.get_ref().corpses.association(actor)
	var id: Dictionary = q.state.objects.get(role,{})
	if id.is_empty() or s.is_empty() or not known(q.state.instance,role,id): return false
	var key: String = a._id_key(id)
	return links[key].get("actor")==actor and a._possessions[key].custody.owner==s.corpse

func original(provider: RefCounted, q: RefCounted, role: String, packet: Dictionary) -> bool:
	var a: RefCounted = _owner.get_ref()
	var c: RefCounted = a._core.get_ref()
	if provider!=c.quests.deaths or packet.phase!="original-items" or provider._resolve(c.corpses,packet)!=q or role not in q.drops.get(packet.role,[]): return false
	if q.state.objects.has(role): return on_body(q,role,packet.actor)
	if not a._begin({}): return false
	var receipt := _place_evidence(q,role,false)
	a._end({})
	return not receipt.is_empty()

## Only validated single, neutral, linked books. No provider callbacks between
## allocation and publishing the ITEM membership, ordering, link and revision.
func _place_evidence(q: RefCounted, role: String, late: bool) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var c: RefCounted = a._core.get_ref()
	var b: Dictionary = q.definition.model.resources[role].bound
	var d: Dictionary = q.state.defeats.get(b.foe,{})
	if not d.get("committed",false) or q.state.objects.has(role) or q.state.delivered.has(role) or q.state.dispositions.has(role): return {}
	var s: Dictionary = c.corpses.association(d.actor)
	if s.get("corpse")!=d.corpse or s.event!=d.event or s.ready!=late or s.session!=a._scope or s.container.is_empty(): return {}
	var target: String = a._id_key(s.container)
	var dest: Dictionary = a.collections._containers.get(target,{})
	if dest.get("owner")!=s.corpse or dest.context!=s.corpse or dest.id!=s.container or not c.quests.current(): return {}
	var record := _create(b)
	if record.is_empty(): return {}
	var allocated: Dictionary = a._allocator.allocate_many([record.identity_category])
	if not allocated.ok: return {}
	record.id = allocated.ids[0]
	_carry({"container":dest},record)
	var key: String = a._id_key(record.id)
	a._possessions[key] = record
	a.collections._members[target][key] = true
	a.collections._update_order(target,[{"id":record.id}])
	dest.revision += 1
	a.collections._serial += 1
	_link(q,role,record)
	links[key].actor = d.actor
	if late: c.corpses.contents_changed(self,d.actor)
	return {"instance":q.state.instance,"role":role,"item":record.id.duplicate(),"quantity":1,"destination":d.corpse}

func effect(r: RefCounted, op: Dictionary, reconcile: bool) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var refusal := {"kind":"rejected","id":op.id,"session":op.session}
	if r!=a._core.get_ref().quests or not r.current() or not r._busy or r._operation!=op or op.session!=a._scope: return {}
	if pending.has(op.id):
		return pending[op.id].result.duplicate(true) if pending[op.id].op==op else {}
	if reconcile: return {}
	var q: RefCounted = r._instances.get(op.instance)
	if q==null or q.state.resume<0: return refusal
	var t: Dictionary = q.definition.model.tasks[q.state.resume]
	var s: Dictionary = q.state.tasks[t.id]
	var role: String = op.args[0].value
	if op.resource!=q.definition.model.resources[role]: return refusal
	if q.operation_id(t.id,s.run,s.next)!=op.id or t.commands[s.next].args!=op.args or t.commands[s.next].id!=op.command: return refusal
	var access := inventory()
	if access.is_empty() or not a._begin({}): return refusal
	var receipt := _apply(r,q,t,s,role,op,access)
	a._end({})
	if receipt.is_empty(): return refusal
	var result := {"kind":"committed","id":op.id,"session":op.session,"receipt":receipt}
	pending[op.id] = {"op":op.duplicate(true),"result":result.duplicate(true)}
	return result

func _apply(r: RefCounted, q: RefCounted, t: Dictionary, s: Dictionary, role: String, op: Dictionary, access: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var b: Dictionary = q.definition.model.resources[role].bound
	if op.command=="@quest:give":
		if q.state.objects.has(role) or q.state.delivered.has(role) or q.state.dispositions.has(role) or b.source!="grant": return {}
		if b.has("foe"): return _place_evidence(q,role,true)
		var record := _create(b)
		if record.is_empty() or not r.current(): return {}
		record.id = {"category":record.identity_category,"number":"pending-0"}
		_carry(access,record)
		var grant := _commit(access,{a._id_key(record.id):record},[record.identity_category],op.id)
		if not grant.ok: return {}
		_link(q,role,record)
		return {"instance":op.instance,"role":role,"item":record.id.duplicate(),"quantity":1,"destination":"player"}
	var choice: Dictionary = s.claim.get("selection",{})
	if choice.is_empty() or choice!=op.selection or t.delivery!=role or op.actor!=q.state.actors[t.interaction.person]: return {}
	var units := _proposal(q,role,access)
	if units.is_empty() or units!=choice.units: return {}
	var remaining: int = b.quantity-q.state.delivered.get(role,0)
	var plan := {}
	var taken := []
	var count := 0
	for pick: Dictionary in choice.picks:
		if not pick.get("index") is int or pick.index<0 or pick.index>=units.size(): return {}
		var unit: Dictionary = units[pick.index]
		var key: String = a._id_key(unit.id)
		var record: Dictionary = a._possessions[key].duplicate(true)
		var maximum := mini(remaining-count,unit.quantity)
		if not pick.get("quantity") is int or maximum<=0 or plan.has(key): return {}
		var used: int = pick.quantity
		if used!=maximum and not (b.get("partial",false) and used==1): return {}
		if used<record.quantity:
			var policy: Dictionary = a.collections._policy(record)
			if not policy.ok or not policy.eligible: return {}
			record.quantity -= used
			record.revision += 1
			plan[key] = record
		else: plan[key] = {}
		taken.append({"id":unit.id,"quantity":used})
		count += used
	if count==0 or (count!=remaining and not b.get("partial",false)): return {}
	var guard := func(): return {"ok":r.current() and a._core.get_ref().placed_people.delivery_current(r,s.claim)}
	if not guard.call().ok or not _commit(access,plan,[],op.id,guard).ok: return {}
	for key: String in plan: links.erase(key)
	return {"instance":op.instance,"role":role,"destination":op.actor,"quantity":count,"units":taken}

## Only an explicit scripted surrender of the checked carried object can
## establish loss here. Missing representations, expiry and failed reads
## never enter this path. Replacement is one atomic exchange.
func disposition(r: RefCounted, q: RefCounted, call: Dictionary, operation: String) -> bool:
	var a: RefCounted = _owner.get_ref()
	var state: Dictionary = q.state
	if r!=a._core.get_ref().quests or not r.current() or not r._busy or r._instances.get(state.instance)!=q or state.resume<0: return false
	var t: Dictionary = q.definition.model.tasks[state.resume]
	var cursor: Dictionary = state.tasks[t.id]
	if t.commands[cursor.next]!=call or operation!=q.operation_id(t.id,cursor.run,cursor.next): return false
	var role: String = call.args[0].value
	var b: Dictionary = q.definition.model.resources[role].bound
	var mode: String = "permanent" if call.id=="@quest:permanent" else b.get("loss","")
	if mode not in ["permanent","replace","redirect","fail"] or (mode=="fail" and not state.closing.is_empty()): return false
	var key: String = a._id_key(state.objects.get(role,{}))
	var old: Dictionary = a._possessions.get(key,{})
	var access := inventory()
	if access.is_empty() or not _matches(old,state.instance,role) or old.custody.get("container")!=access.container.id or not a._begin({}): return false
	var plan := {key:{}}
	var fresh := {}
	var categories := []
	if mode=="permanent":
		var retained := old.duplicate(true)
		retained.state.quest = false
		retained.revision += 1
		plan[key] = retained
	elif mode=="replace":
		fresh = _create(b)
		if fresh.is_empty():
			a._end({})
			return false
		fresh.id = {"category":fresh.identity_category,"number":"pending-0"}
		categories.append(fresh.identity_category)
		_carry(access,fresh)
		plan[a._id_key(fresh.id)] = fresh
	var result := _commit(access,plan,categories,operation)
	if result.ok:
		links.erase(key)
		state.objects.erase(role)
		if mode=="replace": _link(q,role,fresh)
		else: state.dispositions[role] = mode
	a._end(result)
	return result.ok

func compatible(receipt: Dictionary) -> bool:
	return pending.has(receipt.id) and pending[receipt.id].result.receipt==receipt.value

func release(receipt: Dictionary) -> void:
	if compatible(receipt): pending.erase(receipt.id)

func cleanup(r: RefCounted, op: Dictionary) -> bool:
	var a: RefCounted = _owner.get_ref()
	if r!=a._core.get_ref().quests or not r.current() or not r._busy or r._operation!=op or not r._cleanup.has(op.instance): return false
	var plan := {}
	var remote := []
	var piles := {}
	var bodies := {}
	var c: RefCounted = a._core.get_ref()
	for key: String in links:
		var link: Dictionary = links[key]
		if link.instance!=op.instance: continue
		var record: Dictionary = a._possessions.get(key,{})
		if not _matches(record,op.instance,link.role) or not known(op.instance,link.role,record.id): return false
		if a.outdoor.has_clock(record.custody.owner):
			var id: String = record.custody.owner
			if not a.outdoor.check_binding(id).ok or a.outdoor.held(key) or a._core.get_ref().interactions.pile_pending(id): return false
			if not piles.has(id): piles[id] = []
			piles[id].append(key)
		elif link.has("actor") and record.custody.owner!=c.player_actor and record.custody.context!=c.player_actor:
			var body: Dictionary = c.corpses.association(link.actor)
			if not body.get("ready",false) or body.corpse!=record.custody.owner or c.interactions._lease.get("remote",{}).get("inventory")==body.container or c.interactions.pile_pending(body.corpse): return false
			bodies[key] = link.actor
		elif record.custody.owner=="quest":
			if link.ending!="reclaim": return false
			remote.append(key)
		elif link.ending=="permanent":
			var copy := record.duplicate(true)
			copy.state.quest = false
			copy.revision += 1
			plan[key] = copy
		else: plan[key] = {}
	if plan.is_empty() and remote.is_empty() and piles.is_empty() and bodies.is_empty(): return true
	var access := inventory()
	if access.is_empty() or not a._begin({}): return false
	var ok: bool = plan.is_empty() or _commit(access,plan,[],op.id).ok
	if ok:
		for key: String in bodies:
			var record: Dictionary = a._possessions[key]
			if links[key].ending=="reclaim":
				a.retire_used_unit(key)
			else:
				record.state.quest = false
				record.revision += 1
				a.collections._containers[a._id_key(record.custody.container)].revision += 1
			links.erase(key)
		for key: String in plan: links.erase(key)
		for key: String in remote:
			a._possessions.erase(key)
			links.erase(key)
		for id: String in piles:
			for key: String in piles[id]:
				var record: Dictionary = a._possessions[key]
				if links[key].ending=="reclaim":
					a.retire_used_unit(key)
				else:
					record.state.quest = false
					record.revision += 1
					a.collections._containers[a._id_key(record.custody.container)].revision += 1
				links.erase(key)
	a._end({})
	if ok:
		for actor: String in bodies.values(): c.corpses.contents_changed(self,actor)
		for id: String in piles:
			# Preserve the original deadline even when protection was the
			# last reason for the overdue pile to remain.
			a.outdoor.protection_released(id)
	return ok
