extends RefCounted
## Controlled QUEST projection only. No registration in the native save bundle.
## Restore into a clean owner, or reconstruct an unchanged current projection.
const Pass = preload("res://scripts/quest/task_pass.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const VERSION := "quest-execution-1"

static func fingerprint(source: Dictionary) -> String:
	return Hash.digest({"definition":source.id,"model":source.model,"format":source.metadata.format})

static func capture(r: RefCounted) -> Dictionary:
	if not r.current() or r._busy or not r._choice.is_empty() or not r._confirm.is_empty(): return {}
	if r.ports.shell!=null and not r.ports.shell.get_ref().windows.top().is_empty(): return {}
	for delivery: Dictionary in r._deliveries.values():
		if not r._pending.has(delivery.result.order): return {}
	var data := {"schema":VERSION,"character":r._character,"sequence":r._sequence,"order":r._order,
		"serial":r._serial,"elapsed":r._elapsed,"history":r._history.duplicate(),"pending":[],"active":[]}
	for order: int in r._pending:
		var p: Dictionary = r._pending[order]
		var input: Dictionary = p.input.duplicate(true)
		input.erase("session")
		data.pending.append({"order":order,"input":input,"depends":p.depends,"status":p.result.kind,"signature":fingerprint(p.source)})
	for q: RefCounted in r._instances.values():
		if q.state.terminal: return {}
		# A requested retry must first run its outstanding reconciliation.
		if q.state.fault.is_empty() and q.state.resume>=0:
			var name: String = q.definition.model.tasks[q.state.resume].id
			if q.state.tasks[name].has("retry"): return {}
		data.active.append({"state":q.state.duplicate(true),"signature":fingerprint(q.definition)})
	return data

static func _keys(value: Variant, expected: Dictionary) -> bool:
	if not value is Dictionary or value.size()!=expected.size(): return false
	for key: String in expected:
		if typeof(value.get(key))!=typeof(expected[key]): return false
	return true

static func _valid(r: RefCounted, q: RefCounted, value: Dictionary, claims: Dictionary) -> bool:
	if not _keys(value,q.state) or not _keys(value.locals,q.state.locals) or not _keys(value.tasks,q.state.tasks): return false
	var tasks: Array = q.definition.model.tasks
	if value.activated<0 or value.activated>r.core().calendar.query().timestamp or value.resume< -1 or value.resume>=tasks.size(): return false
	if value.terminal: return false
	if not value.fault.is_empty() and value.fault.get("kind") not in ["rejected","uncertain","resource_unavailable","global_unavailable","inventory_unavailable"]: return false
	if value.fault.get("kind") in ["rejected","uncertain"] and not value.fault.has("operation"): return false
	if value.fault.has("operation") and (value.resume<0 or not value.tasks[tasks[value.resume].id].has("retry")): return false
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
		if not _keys(s,template) or s.run<0 or s.next<0 or s.next>task.commands.size() or (s.next>0 and value.resume!=i): return false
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
			if not r.ports.compatible(receipt): return false
			owed[receipt.ordinal] = true
		for n: int in s.done:
			if n<s.next and task.commands[n].id=="@quest:give" and not owed.has(n): return false
		if not s.claim.is_empty():
			var event: Dictionary = s.claim
			if not task.has("interaction") or event.get("actor")!=value.giver or event.get("action")!=task.interaction.action or not event.get("sequence") is int or event.sequence<=0 or not event.get("incarnation") is String: return false
			if task.interaction.role=="consume":
				var key := Hash.digest([event.incarnation,event.sequence])
				if claims.has(key): return false
				claims[key] = true
	return true

static func restore(r: RefCounted, owner: Object, session: String, data: Dictionary) -> bool:
	if not r._bind(owner,session) or not r._eligible() or r._busy or not r.core()._plain_data(data,true): return false
	var existing := capture(r)
	if existing.is_empty() or not _keys(data,existing) or data.schema!=VERSION or data.character!=r._character: return false
	var live: bool = r._serial!=0 or r._order!=0
	if live and data!=existing: return false
	if data.serial<0 or data.sequence<0 or data.order<data.serial or data.order<data.sequence or data.elapsed<0 or data.elapsed>=r.PERIOD_NS: return false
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
		if not r._shape(input) or input.sequence>data.sequence or not row.get("depends") is int or row.depends< -1: return false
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
		queue[row.order] = {"input":input,"source":source.value,"result":result,"depends":row.depends,"children":[]}
		if input.sequence>0:
			if deliveries.has(input.sequence): return false
			deliveries[input.sequence] = {"input":input,"result":result}
		last = row.order
	last = 0
	for row: Variant in data.active:
		if not row is Dictionary or not row.get("state") is Dictionary: return false
		var v: Dictionary = row.state
		if not v.get("instance") is int or v.instance<=last or v.instance>data.serial: return false
		if not v.get("definition") is String or not v.get("activated") is int: return false
		if not v.get("giver") is String or not v.get("faction") is int or v.faction<0: return false
		var source: Dictionary = r._resolve(v.definition)
		if not source.ok or fingerprint(source.value)!=row.get("signature"): return false
		var policy: Dictionary = source.value.model.policy
		if v.giver.is_empty() and source.value.model.resources.values().any(func(resource): return resource.get("selector")=="giver"): return false
		if policy.once:
			if once.has(v.definition) or not data.history.has(v.definition): return false
			once[v.definition] = true
		var check := {"giver":v.giver,"faction":v.faction,"offer":{},"prerequisites":[],"wait":false}
		if r.ports.context(check,policy.merged({"attachment":"deferred"},true),v.activated)!="ready": return false
		var q := Pass.new(source.value,v,v.instance,v.activated)
		if not _valid(r,q,v,claims): return false
		q.state = v.duplicate(true)
		q.rebuild()
		instances[v.instance] = q
		last = v.instance
	if not r._eligible() or not r.rebind(instances,live): return false
	r._instances = instances
	r._pending = queue
	r._deliveries = deliveries
	r._serial = data.serial
	r._order = data.order
	r._sequence = data.sequence
	r._history = data.history.duplicate()
	r._elapsed = data.elapsed
	r._awake.clear()
	for q: RefCounted in instances.values():
		if not q.wake.is_empty() and q.state.fault.is_empty(): r._awake.append(q.state.instance)
	return true
