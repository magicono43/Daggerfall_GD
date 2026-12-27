extends RefCounted
## One interrupted command per task pass. The only independent lifetime
## after closing is an explicitly deferred, already constructed unit.
const Payable = preload("res://scripts/quest/guild_payable.gd")
const Ports = preload("res://scripts/quest/execution_ports.gd")
const Words = preload("res://scripts/quest/reward_text.gd")
var _runtime: WeakRef
var economy: RefCounted
var active := {}
var post := {}
var faults := {}
var public_lines := {}
var _pricing := {}
var _dispatch := {}
var _reply := {}
var _generation := 0
var _serial := 0
var probe := {}

func _init(runtime) -> void:
	_runtime = weakref(runtime)
	economy = preload("res://scripts/econ/quest_settlement.gd").new(runtime)

func consuming(op: Dictionary) -> bool:
	var r = _runtime.get_ref()
	return r!=null and r._busy and r.current() and r==r.core().quests and self==r.rewards and not _dispatch.is_empty() and _dispatch==op and op.session==r.scope and op.ticket==r._ticket and op.character==r.core().saves.current_character()

func authorized(op: Dictionary) -> bool:
	var r = _runtime.get_ref()
	return consuming(op) and r._operation==op and r._eligible()

# Verify even non-committing replies against the scoped owner call.
func attest(op: Dictionary, reply: Dictionary) -> void:
	if consuming(op) and _reply.is_empty(): _reply = reply.duplicate(true)

func guild_reward_current(intent: Dictionary) -> bool:
	return _pricing==intent and not intent.is_empty() and _runtime.get_ref().current()

func _draw(low: int, high: int) -> int:
	if low==high: return low
	var r = _runtime.get_ref()
	var lease: Dictionary = r.core().randomness.source(r.scope,r,"quest")
	if not lease.ok: return -1
	var draw: Dictionary = lease.source.bounded(high-low+1)
	return low+draw.value if draw.ok else -1

func _price(op: Dictionary) -> bool:
	var r = _runtime.get_ref()
	var c = r.core()
	var e: Dictionary = op.entry
	if not op.has("base"):
		var amount: int = e.base
		if e.mode=="ranged": amount = _draw(e.base,e.high)
		elif amount<0:
			var level: Dictionary = c.actors.level_summary(r.scope,c.player_actor)
			var region: Dictionary = c.world.regional(r.scope)
			if region.get("kind")=="unassigned" and op.region!="":
				region = c.factions.regional(r.scope,op.region)
			var m = c.factions.membership
			var context: Dictionary = m.context()
			if not level.ok or context.is_empty() or not region.get("market",{}).get("ready",false): return false
			var player := clampi(int(level.view.actual)/2+1,1,10)
			var power := 50
			var member: Dictionary = m.members.get(context.set+"/"+op.guild,{})
			if not member.is_empty():
				player = clampi(member.rank+1,1,10)
				power = c.factions.politics.power.get(op.guild,50)
			var market: int = region.market.value
			if market<0 or market>2147483647 or power<0 or power>100: return false
			var roll := _draw(150*player,200*player)
			if roll<0: return false
			amount = roll*(market/2+500)/1000*(power+50)/100
		if amount<0 or amount>2147483647: return false
		op.base = amount
	if op.guild=="":
		op.amount = maxi(1,op.base)
	else:
		_pricing = {"issuer":op.guild,"amount":op.base,"mode":e.mode,"operation":op.id}
		var payable := Payable.new(self,_pricing)
		var result := payable.settle(self,c.factions.membership.benefits)
		_pricing = {}
		if not result.ok: return false
		op.pricing = payable.pending(self)
		op.amount = result.price
	return true

func _release_price(op: Dictionary) -> bool:
	if not op.has("pricing"): return true
	_pricing = op.pricing.intent
	var payable := Payable.new(self,_pricing)
	var ok := payable.restore(self,op.pricing) and payable.acknowledge(self,op.pricing.payable)
	_pricing = {}
	return ok

func _prepare(row: Dictionary) -> bool:
	var r = _runtime.get_ref()
	var op: Dictionary = row.op
	var e: Dictionary = op.entry
	if e.verb in ["gold","pay"] and not op.has("sequence"):
		op.sequence = economy.allocate()
	match e.verb:
		"item":
			if not op.has("material"):
				var n := _draw(0,e.materials.size()-1)
				if n<0: return false
				op.material = e.materials[n]
			if not row.has("unit"):
				_dispatch = op
				r._operation = op
				var unit: Dictionary = r.core().items.quest.rewards.reserve(r,op)
				r._operation = {}
				_dispatch = {}
				if unit.is_empty(): return false
				row.unit = unit.id
				row.name = r.core().items._profile(e.profile).base.name
		"gold":
			if not op.has("amount") and not _price(op): return false
		"standing":
			if not op.has("packet"):
				var f = r.core().factions
				op.packet = {"session":r.scope,"mode":"delta","sequence":f._serial+1,"target":op.target,
					"amount":e.delta,"revision":f.revision,"policy":e.policy,"graph_revision":f._links.revision}
	return true

# Bind faction references at activation while the actual person is known.
func bind(q) -> bool:
	var r = _runtime.get_ref()
	var s: Dictionary = q.state
	for branch in q.definition.model.get("rewards",{}).values():
		for e in branch.values():
			if e.target=="player" or s.reward_targets.has(e.target): continue
			var id: Variant = e.target
			if id=="issuer": id = s.faction
			elif id.begins_with("person:"):
				var actor: String = s.actors.get(e.target.substr(7),"")
				var who: Dictionary = r.ports.issuer(actor)
				id = who.get("affiliation",{}).get("id","")
			if not id is String or id=="" or not r.valid_faction(id): return false
			s.reward_targets[e.target] = id
	return true

func _entry(q, key: String, branch: String, e: Dictionary) -> Dictionary:
	var r = _runtime.get_ref()
	var s: Dictionary = q.state
	var id := JSON.stringify([r._character,s.definition,key,s.closing.get("status","milestone"),branch,e.id])
	return {"state":"new","op":{"id":id,"session":r.scope,"ticket":r._ticket,"character":r._character,
		"command":"@quest:reward","branch":branch,"instance":s.instance,"definition":s.definition,"entry":e,
		"target":s.reward_targets.get(e.target,"player"),"guild":s.get("guild",{}).get("guild",""),
		"region":s.origin.get("region","")}}

func _wait(row: Dictionary, why: String) -> void:
	var r = _runtime.get_ref()
	_serial += 1
	row.serial = _serial
	row.reason = why
	row.state = "waiting"
	r.journal.revision += 1
	if why!="post" and row.get("announced")!=why:
		row.announced = why
		r.messages.reward(row.op.id,Words.waiting(r,why))

func published(id: int) -> void:
	if post.has(id):
		var r = _runtime.get_ref()
		r.messages.reward(post[id].keys()[0],Words.waiting(r,"post"))

func _earn(row: Dictionary, result: String) -> void:
	var r = _runtime.get_ref()
	var id: int = row.op.instance
	var text := Words.result(r,row,result)
	if not public_lines.has(id): public_lines[id] = []
	# Keep the meaning of the earned Journal line independently of locale
	# and later spending. Drop the transaction, request and owner receipt.
	var e: Dictionary = row.op.entry
	var award := {"branch":row.op.branch,"entry":e.id,"verb":e.verb,"target":row.op.target,"result":result}
	match e.verb:
		"gold": award.amount = row.receipt.terms.amount
		"item": award.merge({"profile":e.profile,"quantity":e.quantity,"material":row.op.material})
		"standing": award.delta = row.receipt.actual
		"pay": award.amount = e.price+e.fees if result=="paid" else 0
	public_lines[id].append({"text":text,"timestamp":r.now(),"award":award})
	r.journal.revision += 1
	r.messages.reward(row.op.id,text)
	# The interrupted branch needs only the entry and its decision.
	var entry: String = row.op.entry.id
	row.clear()
	row.merge({"state":"done","entry":entry,"result":result})

func _step(row: Dictionary) -> String:
	var r = _runtime.get_ref()
	var op: Dictionary = row.op
	if row.state=="refused":
		_earn(row,"refused")
		return "done"
	var reconcile: bool = row.state=="uncertain"
	if not reconcile and not _prepare(row): return "rejected"
	if op.entry.post and row.state=="new":
		_wait(row,"post")
		return "waiting"
	_dispatch = op
	var began := Time.get_ticks_usec() if not probe.is_empty() else 0
	var outcome: Dictionary = r.deliver(op,reconcile)
	_dispatch = {}
	var attested := _reply==outcome
	_reply = {}
	if not attested: return "uncertain"
	if began: probe.calls.append(Time.get_ticks_usec()-began)
	if not r.current(): return "uncertain"
	var kind := Ports.decision(op,outcome)
	match kind:
		"committed":
			if not outcome.receipt is Dictionary or not r.ports.reward_matches(op,outcome.receipt): return "uncertain"
			row.receipt = outcome.receipt.duplicate(true)
			_dispatch = op
			var released: bool = _release_price(op) and (r.ports.release_reward(op,row.receipt) or (r.current() and not r.ports.reward_matches(op,row.receipt)))
			_dispatch = {}
			if not released: return "uncertain"
			_earn(row,"paid" if op.entry.verb=="pay" else "delivered")
			return "done"
		"unpaid":
			_earn(row,"unpaid")
			return "done"
		"waiting","confirm":
			if kind=="confirm": row.quote = outcome.quote.duplicate(true)
			_wait(row,outcome.get("reason","confirm"))
			return "waiting"
		"rejected":
			if op.entry.verb=="standing": op.erase("packet")
			return "rejected"
	return "uncertain"

# Same-session only. Compare against current live progress and detached
# ITEM records, including quantity, state and typed IDs. Arrays preserve order.
func restore_work(owner: Object,packet: Dictionary,w: Dictionary,sequence: int) -> bool:
	if not economy.restore_sequence(owner,packet,sequence): return false
	_serial = w.serial
	for key in w.lines: public_lines[int(key)] = w.lines[key]
	for key in w.faults: faults[int(key)] = w.faults[key]
	for work in w.work:
		var rows := {}
		for row in work.rows:
			if row.has("op"):
				row.op.session = packet.ticket.scope
				row.op.ticket = packet.content
				if row.op.has("packet"): row.op.packet.session = packet.ticket.scope
			var key: String = row.entry if row.state=="done" else (row.op.id if work.post else row.op.entry.id)
			if rows.has(key): return false
			rows[key] = row
		if work.post: post[work.instance] = rows
		else: active[work.instance] = {"key":work.key,"branch":work.branch,"sleep":work.sleep,"rows":rows}
	return true

func checkpoint() -> Dictionary:
	var r = _runtime.get_ref()
	if not _dispatch.is_empty() or not faults.is_empty(): return {}
	var records := []
	var held := {}
	for group in [active,post]:
		for id in group:
			var terminal := is_same(group,post)
			var work: Dictionary = group[id]
			if terminal and not r._outcomes.has(id) and not r._instances.has(id): return {}
			if not terminal:
				if not r._instances.has(id) or not work.sleep: return {}
				var q = r._instances[id]
				if q.state.resume<0: return {}
				var t: Dictionary = q.definition.model.tasks[q.state.resume]
				var s: Dictionary = q.state.tasks[t.id]
				if work.key!=q.operation_id(t.id,s.run,s.next) or t.commands[s.next].args[0].value!=work.branch: return {}
				if work.rows.keys()!=q.definition.model.rewards[work.branch].keys(): return {}
			var rows: Dictionary = work if terminal else work.rows
			var units := []
			for slot in rows:
				var row: Dictionary = rows[slot]
				if row.state=="done":
					if terminal or row.entry!=slot: return {}
					continue
				var op: Dictionary = row.op
				if op.instance!=id or op.session!=r.scope or op.ticket!=r._ticket or op.character!=r._character: return {}
				if row.state not in ["new","waiting","skipped","done"]: return {}
				if row.state!="waiting" or op.entry.verb!="item": continue
				var guard: Dictionary = r.core().items.quest.rewards.held.get(op.id,{})
				if guard.get("input")!=op or guard.record.id!=row.unit or guard.record.quantity!=op.entry.quantity or guard.record.profile!=op.entry.profile: return {}
				var key: String = r.core().items._id_key(row.unit)
				if held.has(key) or r.core().items._possessions.has(key): return {}
				held[key] = true
				units.append(guard.record.duplicate(true))
			records.append({"instance":id,"post":terminal,"key":"" if terminal else work.key,"rows":rows.values().duplicate(true),"units":units})
	if r.core().quests==r and held.size()!=r.core().items.quest.rewards.held.size(): return {}
	var lines := {}
	for id in public_lines: lines[str(id)] = public_lines[id].duplicate(true)
	return {"records":records,"lines":lines}

func asleep(id: int) -> bool:
	return active.has(id) and active[id].sleep

func perform(q, task: Dictionary, cursor: Dictionary, ordinal: int, branch: String) -> Dictionary:
	var r = _runtime.get_ref()
	var id: int = q.state.instance
	if not _dispatch.is_empty() or not r._busy or not is_same(r._instances.get(id),q) or q.state.resume<0 or not is_same(q.definition.model.tasks[q.state.resume],task): return {"kind":"rejected"}
	if not is_same(q.state.tasks[task.id],cursor) or cursor.next!=ordinal or task.commands[ordinal].args[0].value!=branch: return {"kind":"rejected"}
	var key: String = q.operation_id(task.id,cursor.run,ordinal)
	var plan: Dictionary = q.definition.model.rewards[branch]
	if not active.has(id):
		active[id] = {"key":key,"branch":branch,"rows":{},"sleep":false}
	var work: Dictionary = active[id]
	if work.key!=key or work.branch!=branch: return {"kind":"rejected"}
	var rows: Dictionary = work.rows
	var waiting := false
	for e in plan.values():
		if not rows.has(e.id): rows[e.id] = _entry(q,key,branch,e)
		var row: Dictionary = rows[e.id]
		if row.state in ["done","skipped"]: continue
		if row.state=="waiting":
			if not e.post: waiting = true
			continue
		if e.when!="":
			var payment: Dictionary = rows[e.when.get_slice(":",0)]
			if payment.state!="done": continue
			if payment.result!=e.when.get_slice(":",1):
				row.state = "skipped"
				continue
		if e.after.any(func(dep):return rows[dep].state!="done"): continue
		var result := _step(row)
		if result in ["uncertain","rejected"]:
			row.state = result
			return {"kind":result}
		if result=="waiting" and not e.post: waiting = true
	if waiting:
		work.sleep = true
		r._awake.erase(id)
		return {"kind":"waiting"}
	for row in rows.values():
		if row.state!="waiting": continue
		if not post.has(id): post[id] = {}
		post[id][row.op.id] = row
	active.erase(id)
	return {"kind":"committed"}

func _token(row: Dictionary) -> Dictionary:
	var op: Dictionary = row.op
	return {"session":op.session,"ticket":op.ticket,"character":op.character,"id":op.id,"instance":op.instance,
		"serial":row.serial,"generation":_generation,"unit":row.get("unit",{}).duplicate()}

func present(id: int, lines: Array, controls: Dictionary) -> void:
	if not public_lines.has(id) and not active.has(id) and not post.has(id): return
	var r = _runtime.get_ref()
	for earned in public_lines.get(id,[]): lines.append(earned.text)
	var rows: Dictionary = active.get(id,{}).get("rows",{}) if r._instances.has(id) else post.get(id,{})
	var multiple := rows.size()>1 and rows.values().filter(func(other):return other.state=="waiting").size()>1
	for row in rows.values():
		if not row.has("reason") or row.state=="done": continue
		if row.op.entry.post and r._instances.has(id): continue
		var prefix: String = "#%d "%row.serial if multiple else ""
		lines.append(prefix+Words.owed(r,row))
		if row.state!="waiting" or not r.episodes.fault(id).is_empty(): continue
		var actions := ["pay","refuse"] if row.reason=="confirm" else ["claim"]
		for action in actions:
			controls[action+str(row.serial)] = {"action":action,"token":_token(row),"label":prefix+Words.button(r,row,action)}

func retry_claim(id: int, key: String) -> bool:
	var r = _runtime.get_ref()
	var row: Dictionary = post.get(id,{}).get(key,{})
	if row.is_empty() or row.state not in ["rejected","uncertain"] or r._busy or not r._eligible(): return false
	r._busy = true
	var result := _step(row)
	if result in ["rejected","uncertain"]:
		row.state = result
		r.episodes.reward_fault(id,row)
	else:
		faults.erase(id)
		r.episodes.resolve(id)
		if result=="done":
			post[id].erase(key)
			if post[id].is_empty(): post.erase(id)
	r._busy = false
	return true

func submit(owner: Object, token: Dictionary, action: String) -> bool:
	var r = _runtime.get_ref()
	if owner!=r.core().provider or r._busy or not r._eligible() or not token.get("instance") is int: return false
	var id: int = token.instance
	if not r.episodes.fault(id).is_empty() or (active.has(id) and not asleep(id)): return false
	var terminal: bool = r._outcomes.has(id)
	var rows: Dictionary = post.get(id,{}) if terminal else active.get(id,{}).get("rows",{})
	for row in rows.values():
		if row.state!="waiting" or token!=_token(row) or (row.op.entry.post!=terminal): continue
		if row.reason=="confirm":
			if action not in ["pay","refuse"]: return false
			if action=="pay": row.op.accepted = row.quote
		elif action!="claim": return false
		row.state = "refused" if action=="refuse" else "requested"
		if not terminal:
			active[id].sleep = false
			r._wake(id)
			return true
		r._busy = true
		var result := _step(row)
		if result=="done":
			rows.erase(token.id)
			if rows.is_empty(): post.erase(id)
		elif result in ["uncertain","rejected"]:
			row.state = result
			r.episodes.reward_fault(id,row)
		r._busy = false
		return true
	return false
