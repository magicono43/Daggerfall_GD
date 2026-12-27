extends RefCounted
## Require both sides of outstanding deliveries. No lookups against live
## session bindings and no authority granted by validating a candidate.
static func fail(reason: String) -> Dictionary:
	return {"ok":false,"kind":"invalid_owner_links","reason":reason.left(1024)}

static func validate(c: RefCounted,p: Dictionary,s: Dictionary) -> Dictionary:
	var item: Dictionary = p["base/item"]
	var placed: Dictionary = p.get("base/placed",{})
	var world: Dictionary = p["base/world"]
	var f: Dictionary = p.get("base/standing",{})
	var contacts: Dictionary = f.get("membership",{}).get("contacts",{})
	var assigned := {}
	for key in contacts:
		if contacts[key].status in ["active","queued","settled"]: assigned[key] = contacts[key]
	var temporary := {}
	var sites: Dictionary = world.get("knowledge",{}).get("discovery",{}).get("sites",{})
	for place in sites:
		for key in sites[place].grants:
			if key.begins_with("quest/") and key!="quest/earned":
				if temporary.has(key): return fail("Duplicate discovery "+key)
				temporary[key] = place
	if s.is_empty():
		if not assigned.is_empty() or not temporary.is_empty(): return fail("Missing required quest state.")
		for r in item.possessions:
			if r.state.quest or r.custody.owner=="quest": return fail("Missing protected item owner.")
		for row in placed.get("reservations",{}).values():
			if row.quest=="quest-runtime": return fail("Missing quest reservation.")
		return {"ok":true}
	if placed.is_empty() or f.is_empty() or not p.has(c.economy.RECORD): return fail("Missing placed, standing or accounts participant.")
	if s.standing.size()!=6 or s.people.size()!=3 or s.items.size()!=4: return fail("Unknown owner work.")
	for key in ["serial","revision","graph"]:
		if not s.standing.get(key) is int or s.standing[key]<0: return fail("FACT "+key)
	if s.standing.graph!=f.get("politics",{}).get("revision") or s.standing.revision<1: return fail("FACT revision differs.")
	for seq in s.standing.pending:
		if not _consequence(s.standing,seq,f["values"]): return fail("Invalid FACT consequence "+seq)
	var active := {}
	var children := {}
	var pending_by_order := {}
	var child_orders := {}
	var parents := {}
	for child in s.active+s.outcomes: children[child.instance] = child
	for start in s.pending:
		pending_by_order[start.order] = start.input
		var person: Dictionary = placed.people.get(start.input.giver,{})
		if start.input.giver!="" and not start.origin.is_empty() and (person.get("room")!=start.origin.room or person.get("host")!=start.origin.host): return fail("Pending origin "+start.input.definition)
	for row in s.active+pending_by_order.values():
		var guild: Dictionary = row.get("guild",{})
		if guild.is_empty(): continue
		if not guild.get("set") is String or not guild.get("guild") is String or not guild.get("member") is int: return fail("Invalid membership "+row.definition)
		var membership: Dictionary = f.get("membership",{})
		var key: String = guild.set+"/"+guild.guild
		for field in ["members","inactive"]:
			var member: Dictionary = membership.get(field,{}).get(key,{})
			if member.get("instance")==guild.member and preload("res://scripts/fact/membership_native.gd").dormant(c.actors.definitions,field,member): return fail("Inactive required guild "+key)
	var claims := {}
	var routes := {}
	var restrictions := {}
	var answers := {}
	var handins := {}
	var roles := {}
	var bindings := {}
	var reserved: Dictionary = placed.reservations.duplicate()
	if not s.people.get("generated") is Dictionary or not s.people.get("restrictions") is Array or not s.people.get("replacements") is Dictionary: return fail("Missing NPC work.")
	for row in s.people.restrictions:
		if not row is Dictionary or not row.has_all(["instance","role","actor","flags"]): return fail("NPC restriction.")
		var key := [row.instance,row.role,row.actor]
		if restrictions.has(key): return fail("Duplicate NPC restriction.")
		restrictions[key] = row.flags
	for v in s.active:
		active[v.instance] = v
		if v.giver!="" and not placed.people.has(v.giver): return fail("Missing issuer "+v.giver)
		if v.giver!="" and not v.origin.is_empty() and (placed.people[v.giver].room!=v.origin.room or placed.people[v.giver].host!=v.origin.host or v.origin.room[0]!=v.origin.id): return fail("Changed establishment "+v.giver)
		var source := preload("res://scripts/quest/definition_catalog.gd").read(c.actors.definitions,c.actors.definitions.content_ticket(),"definition",v.definition)
		if not source.ok: return fail("Unavailable "+v.definition)
		var model: Dictionary = source.value.model
		for role in v.actors:
			if not model.resources.has(role) or not v.actors[role] is String: return fail("Unknown person "+role)
			var actor: String = v.actors[role]
			var spec: Dictionary = model.resources[role].get("bound",{})
			if spec.has("name"):
				var g: Variant = s.people.generated.get(actor)
				var place: Dictionary = v.sites.get(spec.place,{})
				if not g is Dictionary or g.get("instance")!=v.instance or actor!=c.placed_people.generated_id(v.instance,role) or not g.get("routes") is Dictionary: return fail("Missing generated actor "+actor)
				if g.get("person")!={"role":"generated","name":spec.name,"room":[place.get("site")],"host":""}: return fail("Changed role "+actor)
				for route in g.routes:
					var claim: Variant = g.routes[route]
					if not claim is Dictionary or claim.get("actor")!=actor or claim.get("action") not in ["talk","grab"] or route!=actor+"/"+claim.action or claim.get("quest")!="quest-runtime" or claim.get("mode") not in ["observe","replace"]: return fail("Generated reservation "+actor)
					reserved[route] = claim
				bindings[actor] = true
			elif not placed.people.has(actor): return fail("Missing actor "+actor)
			if spec.has("successor") and not s.people.replacements.has(str(v.instance)): return fail("Missing successor "+actor)
			var key := [v.instance,role,actor]
			if restrictions.get(key,{})!=v.restrictions.get(role,{}): return fail("Restriction "+actor)
			restrictions.erase(key)
		for role in v.injuries:
			if not v.foes.has(role) or not v.injuries[role] is int or v.injuries[role]<1: return fail("Invalid injury "+role)
		for role in v.defeats:
			if not v.foes.has(role) or not v.defeats[role] is Dictionary: return fail("Orphan death "+role)
		for role in v.foes:
			var b: Dictionary = model.resources.get(role,{}).get("bound",{})
			if not b.has_all(["place","member","archetype"]) or not v.sites.get(b.place,{}).get("links",{}).has(b.member): return fail("Missing foe binding "+role)
			var member := [v.instance,b.place,b.member]
			var site: Dictionary = v.sites[b.place]
			var marker: Dictionary = site.links[b.member]
			var op := "quest-"+JSON.stringify(member).sha256_text()
			var npc: Dictionary = p.get("base/npc",{})
			var record: Dictionary = npc.get("records",{}).get(op,{})
			if record.is_empty() or record.actor!=v.foes[role] or record.request.context!="quest-member" or record.request.archetype!=b.archetype: return fail("Foe source "+role)
			var expected := preload("res://scripts/npc/quest_foes.gd").slot_source(site.layout,marker,b.archetype)
			if not preload("res://scripts/data/actor_input_formats.gd").equal_input(record.slot,expected): return fail("Foe placement "+role)
			roles[member] = {"actor":v.foes[role],"slot":marker}
			var actor: Variant = v.foes[role]
			if not actor is String or not p.get("base/npc",{}).get("actors",{}).has(actor): return fail("Missing foe "+role)
			var corpse: Dictionary = p.get("base/corpse",{}).get("deaths",{}).get(actor,{})
			if v.defeats.has(role)==corpse.is_empty(): return fail("Missing death association "+role)
			if v.defeats.has(role):
				var d: Dictionary = v.defeats[role]
				if d.get("actor")!=v.foes[role] or not d.has_all(["event","corpse","source","eligible","committed"]): return fail("Missing defeat "+role)
				if d.event!=corpse.event or d.corpse!=corpse.corpse or not d.eligible is bool or d.committed!=true: return fail("Corpse identity differs "+role)
				var fact: Dictionary = p["base/character"].records.get(actor,{}).get("record",{}).get("lethal",{}).get("fact",{})
				if fact.is_empty() or d.source!={"attribution":fact.attribution,"revision":fact.revision}: return fail("Death source differs "+role)
		for role in v.dispositions:
			var b: Dictionary = model.resources.get(role,{}).get("bound",{})
			if not b.has("profile") or v.objects.has(role) or v.delivered.has(role) or v.dispositions[role] not in ["permanent",b.get("loss","")]: return fail("Disposition "+role)
		for role in v.delivered:
			if not v.delivered[role] is int or v.delivered[role]<1 or v.delivered[role]>model.resources.get(role,{}).get("bound",{}).get("quantity",0): return fail("Invalid hand-in "+role)
		for role in v.objects:
			var id: Variant = v.objects[role]
			if not id is Dictionary or not c.items.persistence._id(id,"",item.counters): return fail("Missing item "+role)
			var key: String = c.items._id_key(id)
			if claims.has(key) or v.delivered.has(role): return fail("Duplicate quest item "+key)
			var rule: Dictionary = model.resources.get(role,{}).get("bound",{})
			if not rule.has("profile"): return fail("Missing item definition "+role)
			if not s.items.links.has(key):
				var pending: Variant = s.items.handins.get(v.fault.get("operation"))
				if v.fault.get("kind")!="uncertain" or not pending is Dictionary or not pending.get("result") is Dictionary or not pending.result.get("receipt") is Dictionary or pending.result.receipt.get("units")!=[{"id":id,"quantity":1}] or pending.result.receipt.get("role")!=role: return fail("Missing protected item "+key)
				continue
			var link: Variant = s.items.links[key]
			if not link is Dictionary or link.get("profile")!=rule.profile or link.get("use")!=rule.use or link.get("ending")!=rule.ending or link.get("drop")!=rule.get("drop",""): return fail("ITEM terms "+key)
			claims[key] = [v.instance,role]
		for t in model.tasks:
			var cursor: Dictionary = v.tasks[t.id]
			if cursor.claim.has("cast"):
				var cast: int = int(cursor.claim.cast.trim_prefix("cast-"))
				if cast<1 or cast>p.get("base/magic",{}).get("casting",{}).get("serial",0): return fail("Missing MAGIC release "+cursor.claim.cast)
			if t.has("interaction") and not cursor.dropped: routes[v.actors[t.interaction.person]+"/"+t.interaction.action] = true
			for receipt in cursor.receipts:
				if not _handin(c.items.persistence,item.counters,model,s.items,receipt.id,v,t,receipt.ordinal,receipt.value): return fail("Missing ITEM receipt "+receipt.id)
				handins[receipt.id] = true
			if cursor.get("retry")=="uncertain" and t.commands[cursor.next].id in ["@quest:give","@quest:deliver"]:
				var id: String = v.fault.operation
				if s.items.handins.has(id):
					if not _handin(c.items.persistence,item.counters,model,s.items,id,v,t,cursor.next,null): return fail("ITEM result "+id)
					handins[id] = true
		if not v.get("transfer",{}).is_empty():
			if not _answer(s,v,model,p["base/quest"].identity.character,world): return fail("WORLD transport "+v.definition)
			answers[v.transfer.request.id] = true
		for key in v.links:
			var link: Variant = v.links[key]
			if not link is Dictionary or link.size()!=6 or not link.has_all(["order","target","child","result","mode","args"]) or not link.child is int or not link.order is int or link.order<1 or link.order>s.order: return fail("Invalid child link.")
			if child_orders.has(link.order) or (link.child!=0 and (parents.has(link.child) or pending_by_order.has(link.order))): return fail("Duplicate child "+key)
			child_orders[link.order] = true
			if link.child!=0: parents[link.child] = true
			if not _child_call(v,model,key,link): return fail("Child command "+key)
			if link.child==0:
				if link.result not in ["","unavailable","activation_failed"]: return fail("Invalid child result.")
				var start: Dictionary = pending_by_order.get(link.order,{})
				if link.result!="" and not start.is_empty(): return fail("Completed child still queued "+key)
				if link.result=="" and (start.get("definition")!=link.target or start.get("origin")!=key or start.get("sequence")!=0 or start.get("giver")!=v.giver or start.get("faction")!=v.faction): return fail("Missing child start "+key)
			else:
				var child: Dictionary = children.get(link.child,{})
				if link.mode!="@quest:link" or link.child<=v.instance or child.get("definition")!=link.target or child.get("status","")!=link.result: return fail("Missing child outcome.")
	if not restrictions.is_empty() or answers.size()!=s.answers.size() or handins.size()!=s.items.handins.size(): return fail("Orphan NPC, WORLD or ITEM work.")
	for row in s.foes:
		if not row is Dictionary or not row.has_all(["instance","place","member","actor"]): return fail("NPC foe identity.")
		var key := [row.instance,row.place,row.member]
		if not roles.has(key) or roles[key].actor!=row.actor or not row.get("source") is String: return fail("Unbound foe.")
		var slot: Dictionary = roles[key].slot
		if slot.mode=="replace":
			var original: Dictionary = world.get("population",{}).get("sources",{}).get(row.source,{})
			if original.get("reason")!="quest-replacement" or original.identity.placement!=slot.placement or original.identity.record!=slot.record: return fail("Foe replacement "+row.actor)
		elif row.source!="": return fail("Unexpected replaced source.")
		roles.erase(key)
	if not roles.is_empty(): return fail("Missing NPC foe.")
	for id in s.people.replacements:
		var row: Variant = s.people.replacements[id]
		if not row is Dictionary or not row.has_all(["original","actor","role"]): return fail("Malformed successor.")
		if placed.changes.get(row.original,{}).get("actor")!=row.actor or (not s.cleanup.has(id) and active.get(int(id),{}).get("actors",{}).get(row.role)!=row.actor): return fail("Broken replacement.")
	if bindings.size()!=s.people.generated.size(): return fail("Orphan generated actor.")
	for key in reserved:
		if reserved[key].quest=="quest-runtime" and not routes.erase(key): return fail("Orphan actor reservation.")
	if not routes.is_empty(): return fail("Missing actor reservation.")
	for key in temporary:
		var id: String = key.get_slice("/",1)
		if str(int(id))!=id: return fail("Noncanonical discovery "+key)
		if s.cleanup.get(id,{}).get("owner")=="site": continue
		var place: String = key.get_slice("/",2)
		var v: Dictionary = active.get(int(id),{})
		if v.get("sites",{}).get(place,{}).get("site")!=temporary[key]: return fail("Missing dependency "+key)
		var source := preload("res://scripts/quest/definition_catalog.gd").read(c.actors.definitions,c.actors.definitions.content_ticket(),"definition",v.definition)
		var policy: Dictionary = source.value.model.resources[place].site
		if not policy.get("temporary",false) or sites[temporary[key]].grants[key].precision!=policy.reveal: return fail("Changed temporary discovery "+key)
	for group in ["active","queued"]:
		if not s.standing.get(group) is Dictionary: return fail("FACT "+group)
		for id in s.standing[group]:
			if not s.standing[group][id] is String or str(int(id))!=id or int(id)<1: return fail("Malformed recruitment.")
			var key: String = s.standing[group][id]
			if not assigned.has(key): return fail("Missing recruitment "+key)
			var quest: String = assigned[key].quest
			if group=="active" and active.get(int(id),{}).get("definition")!=quest: return fail("Initiation "+quest)
			if group=="queued" and pending_by_order.get(int(id),{}).get("definition")!=quest: return fail("Invitation "+quest)
			assigned.erase(key)
	if not assigned.is_empty(): return fail("Missing FACT claim.")
	return c.items.persistence.validate_quest_work(s.items,item,claims,s.cleanup)

# The standing may change again before acknowledgement. Only compare the
# current value when the saved revision still denotes this one posting.
static func _consequence(state: Dictionary,key: String,values: Dictionary) -> bool:
	var row: Dictionary = state.pending[key]
	var request: Dictionary = row.request
	if request.sequence>state.serial or request.revision>state.revision or request.graph_revision>state.graph: return false
	var result: Variant = row.get("result")
	if not result is Dictionary or not result.get("results") is Dictionary or result.get("target")!=request.target: return false
	var changed := false
	for delta in result.results.values()+[result]:
		if not delta is Dictionary or not values.has(delta.get("target")) or delta.get("ok")!=true: return false
		if not delta.get("previous") is int or not delta.get("new") is int or delta.previous< -100 or delta.previous>100 or delta.new< -100 or delta.new>100: return false
		if delta.get("actual")!=delta.new-delta.previous: return false
		if delta.actual!=0: changed = true
	var revision: int = request.revision+int(changed)
	if revision>state.revision: return false
	for id in result.results:
		var delta: Dictionary = result.results[id]
		if id!=delta.target or (revision==state.revision and values[id]!=delta.new): return false
		if id==request.target and (result.previous!=delta.previous or result.new!=delta.new): return false
	if request.policy=="direct":
		return result.results.size()==1 and result.results.has(request.target) and result.new==clampi(result.previous+clampi(request.amount,-200,200),-100,100)
	return true

static func _child_call(v: Dictionary,model: Dictionary,key: String,link: Dictionary) -> bool:
	var parts := key.split("/")
	if parts.size()!=4 or link.mode not in ["@quest:link","@quest:follow"]: return false
	var run := int(parts[2])
	var ordinal := int(parts[3])
	if key!="quest-%d/%s/%d/%d"%[v.instance,parts[1],run,ordinal] or run<1 or ordinal<0: return false
	for task in model.tasks:
		if task.id!=parts[1]: continue
		if ordinal>=task.commands.size() or run>v.tasks[task.id].run: return false
		var call: Dictionary = task.commands[ordinal]
		return call.id==link.mode and call.args==link.args and call.args[0].value==link.target
	return false

static func _handin(owner: RefCounted,counters: Dictionary,model: Dictionary,items: Dictionary,id: String,v: Dictionary,t: Dictionary,n: int,value: Variant) -> bool:
	var row: Variant = items.handins.get(id)
	if not row is Dictionary or not row.get("result") is Dictionary or not row.get("op") is Dictionary: return false
	var op: Dictionary = row.op
	var call: Dictionary = t.commands[n]
	if call.id not in ["@quest:give","@quest:deliver"] or op.get("id")!=id or op.get("instance")!=v.instance or op.get("args")!=call.args or op.get("command")!=call.id: return false
	var receipt: Variant = row.result.get("receipt")
	if not receipt is Dictionary or row.result.get("id")!=id or row.result.get("kind")!="committed" or receipt.get("role")!=call.args[0].value or receipt.get("instance")!=v.instance: return false
	if value!=null and value!=receipt: return false
	var role: String = receipt.role
	if op.has("session") or op.has("ticket") or row.result.size()!=3 or row.result.has("session") or op.get("resource")!=model.resources[role]: return false
	var b: Dictionary = model.resources[role].bound
	if call.id=="@quest:give":
		var destination: String = "player"
		if b.has("foe"):
			if not v.defeats.has(b.foe): return false
			destination = v.defeats[b.foe].corpse
		return receipt.get("quantity")==1 and receipt.get("destination")==destination and owner._id(receipt.get("item"),"",counters) and receipt.item==v.objects.get(role)
	if not t.has("interaction") or not op.get("selection") is Dictionary or op.get("actor")!=v.actors.get(t.interaction.person) or receipt.get("destination")!=op.actor: return false
	var selection: Dictionary = op.selection
	if selection!=v.tasks[t.id].claim.get("selection") or not selection.get("units") is Array or not selection.get("picks") is Array: return false
	# A lost reply precedes QUEST's count increment. An acknowledged suffix
	# already includes this delivery, even if a later command is suspended.
	var count: Variant = receipt.get("quantity")
	if not count is int or count<1 or count>b.quantity: return false
	var before: int = v.delivered.get(role,0)-(0 if value==null else count)
	if before<0 or before>b.quantity-count or (not b.get("partial",false) and before+count!=b.quantity): return false
	var seen := {}
	var taken := []
	var left: int = b.quantity-before
	for pick in selection.picks:
		if not pick is Dictionary or not pick.get("index") is int or pick.index<0 or pick.index>=selection.units.size(): return false
		var unit: Variant = selection.units[pick.index]
		if not unit is Dictionary or not owner._id(unit.get("id"),"",counters) or seen.has(unit.id) or not unit.get("quantity") is int or unit.quantity<1 or left<=0: return false
		if not pick.get("quantity") is int or (pick.quantity!=mini(left,unit.quantity) and not (b.get("partial",false) and pick.quantity==1)): return false
		seen[unit.id] = true
		left -= pick.quantity
		taken.append({"id":unit.id,"quantity":pick.quantity})
	return left==b.quantity-before-count and receipt.get("units")==taken

static func _answer(s: Dictionary,v: Dictionary,model: Dictionary,character: String,world: Dictionary) -> bool:
	if v.resume<0 or not v.transfer.get("request") is Dictionary or v.transfer.size()!=1: return false
	var op: Dictionary = v.transfer.request
	var t: Dictionary = model.tasks[v.resume]
	var cursor: Dictionary = v.tasks[t.id]
	if not t.has("transport") or cursor.next!=0 or op.get("id")!="quest-%d/%s/%d/0"%[v.instance,t.id,cursor.run]: return false
	var call: Dictionary = t.commands[0]
	var site: Dictionary = v.sites[call.args[0].value]
	var answer: Variant = s.answers.get(op.id)
	if not answer is Dictionary or answer.get("request")!=op or answer.get("result") not in ["committed","refused","rejected"]: return false
	if answer.result=="committed" and world.get("geography",{}).get("pixel")!=site.pixel: return false
	return op=={"id":op.id,"character":character,"instance":v.instance,"definition":v.definition,"signature":s.definitions[v.definition].fingerprint,
		"command":call.id,"provider":call.provider,"version":call.version,"layout":v.origin.host,"origin":v.origin.id,
		"site":site.site,"pixel":site.pixel,"markers":call.args[2].value,"exception":call.args[3].value}
