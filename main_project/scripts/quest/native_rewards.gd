extends RefCounted
## Check authored reward order, exact outstanding operations, owner results
## and earned meaning. Neither current wealth nor translated text is a receipt.
const IDs = preload("res://scripts/item/identity_allocator.gd")

static func fail(reason: String) -> Dictionary:
	return {"ok":false,"kind":"invalid_quest","reason":reason.left(1024)}

static func _target(v: Dictionary,e: Dictionary) -> String:
	if e.target=="player": return "player"
	if e.target=="issuer": return str(v.faction)
	return v.get("reward_targets",{}).get(e.target,e.target)

static func _earned(a: Dictionary,v: Dictionary,model: Dictionary) -> bool:
	var e: Dictionary = model.get("rewards",{}).get(a.get("branch"),{}).get(a.get("entry"),{})
	if e.is_empty() or e.verb!=a.get("verb") or not a.get("target") is String: return false
	if not e.target.begins_with("person:") and a.target!=_target(v,e): return false
	if e.verb=="pay": return a.get("result") in ["paid","unpaid","refused"] and a.get("amount")==(e.price+e.fees if a.result=="paid" else 0)
	if a.get("result")!="delivered": return false
	match e.verb:
		"standing": return a.get("delta") is int and a.delta>=mini(0,e.delta) and a.delta<=maxi(0,e.delta)
		"item": return a.get("profile")==e.profile and a.get("quantity")==e.quantity and a.get("material") in e.materials
		"gold": return a.get("amount") is int and a.amount>0 and a.amount<=2147483647 and (e.mode!="fixed" or a.amount==e.base)
	return false

static func _site(model: Dictionary,branch: String) -> Dictionary:
	for t in model.tasks:
		for n in t.commands.size():
			var call: Dictionary = t.commands[n]
			if call.id=="@quest:reward" and call.args[0].value==branch: return {"task":t.id,"ordinal":n,"closing":t.mode=="closing"}
	return {}

static func _key(v: Dictionary,model: Dictionary,op: Dictionary,site: Dictionary,character: String) -> String:
	if not op.get("id") is String or op.get("instance")!=v.instance or op.get("definition")!=v.definition or op.get("character")!=character or op.get("command")!="@quest:reward" or op.has("session") or op.has("ticket"): return ""
	if op.get("guild")!=v.get("guild",{}).get("guild","") or op.get("target")!=_target(v,op.entry): return ""
	var status: String = v.get("status",v.get("closing",{}).get("status","milestone")) if site.closing else "milestone"
	if site.closing and model.get("endings",{}).get(status,{}).get("task")!=site.task: return ""
	var run: int = 1 if v.has("status") else v.tasks[site.task].run
	var key := "quest-%d/%s/%d/%d"%[v.instance,site.task,run,site.ordinal]
	if run<1 or op.id!=JSON.stringify([character,v.definition,key,status,op.branch,op.entry.id]): return ""
	return key

static func _price(op: Dictionary) -> bool:
	var e: Dictionary = op.entry
	if not op.get("base") is int or op.base<0 or op.base>2147483647 or not op.get("amount") is int or op.amount<1 or op.amount>2147483647: return false
	if e.mode=="fixed" and op.base!=e.base: return false
	if e.mode=="ranged" and (op.base<e.base or op.base>e.high): return false
	if op.guild=="": return op.amount==maxi(op.base,1) and not op.has("pricing")
	var intent := {"issuer":op.guild,"amount":op.base,"mode":e.mode,"operation":op.id}
	if not op.get("pricing") is Dictionary or op.pricing.get("intent")!=intent or not op.pricing.get("payable") is Dictionary: return false
	var p: Dictionary = op.pricing.payable
	return p.get("issuer")==op.guild and p.get("base")==op.base and p.get("operation")==op.id and p.get("adjustment")==op.amount-op.base and p.get("price")==op.amount

static func validate(s: Dictionary,instances: Dictionary,defs: Dictionary,character: String,now: int) -> Dictionary:
	var w: Dictionary = s.rewards
	if w.size()!=4 or not w.get("serial") is int or w.serial<0 or not w.get("lines") is Dictionary or not w.get("work") is Array: return fail("Missing reward state.")
	for field in ["links","escrow","handins","answers"]:
		if not s.items.get(field) is Dictionary: return fail("Missing ITEM "+field)
	if not s.standing.get("pending") is Dictionary: return fail("Missing FACT answers.")
	var awards := {}
	for id in w.lines:
		var v: Dictionary = instances.get(int(id),{})
		if v.is_empty() or str(v.instance)!=id or not w.lines[id] is Array: return fail("Orphan reward history.")
		var at: int = v.activated
		for line in w.lines[id]:
			if not line is Dictionary or not line.get("timestamp") is int or line.timestamp<at or line.timestamp>now or not line.get("text") is String or not line.get("award") is Dictionary: return fail("Invalid award #"+id)
			if not _earned(line.award,v,defs[v.definition].model): return fail("Changed award "+v.definition)
			at = line.timestamp
			awards[[v.instance,line.award.branch,line.award.entry]] = line.award.result
	var held := {}
	var posted := {}
	var standing := {}
	var seen := {}
	var outstanding := {}
	var money := {}
	var serials := {}
	for work in w.work:
		if not work is Dictionary or not work.get("post") is bool or not work.get("rows") is Array or work.rows.is_empty() or not instances.has(work.get("instance")): return fail("Orphan reward bundle.")
		var v: Dictionary = instances[work.instance]
		var model: Dictionary = defs[v.definition].model
		var label: String = v.definition+" #"+str(v.instance)
		var group := [v.instance,work.post]
		if seen.has(group): return fail("Duplicate reward bundle "+label)
		seen[group] = true
		var keys := []
		if not work.post:
			if v.has("status") or v.resume<0 or not work.get("sleep") is bool: return fail("Missing closing cursor "+label)
			var t: Dictionary = model.tasks[v.resume]
			var cur: Dictionary = v.tasks[t.id]
			if cur.next>=t.commands.size() or t.commands[cur.next].id!="@quest:reward" or t.commands[cur.next].args[0].value!=work.get("branch"): return fail("Wrong reward branch "+label)
			if work.get("key")!="quest-%d/%s/%d/%d"%[v.instance,t.id,cur.run,cur.next]: return fail("Wrong reward run "+label)
			keys = model.rewards[work.branch].keys()
			if work.rows.size()>keys.size() or (work.sleep and work.rows.size()!=keys.size()): return fail("Missing reward entry "+label)
		var done := {}
		for n in work.rows.size():
			var row: Variant = work.rows[n]
			if not row is Dictionary or row.get("state") not in ["new","done","skipped","requested","waiting","uncertain","rejected","refused"]: return fail("Unknown reward phase "+label)
			if row.state=="done":
				if work.post or row.get("entry")!=keys[n] or not row.has("result") or awards.get([v.instance,work.branch,row.entry])!=row.result: return fail("Broken settled dependency "+label)
				done[row.entry] = row.result
				continue
			if not row.get("op") is Dictionary or not row.op.get("entry") is Dictionary or not row.op.get("branch") is String: return fail("Missing entitlement "+label)
			var op: Dictionary = row.op
			var e: Dictionary = op.entry
			var plan: Dictionary = model.get("rewards",{}).get(op.branch,{})
			if plan.get(e.get("id"))!=e or (not work.post and (work.branch!=op.branch or keys[n]!=e.id)) or (work.post and not e.post): return fail("Unrecognized reward "+label)
			var site := _site(model,op.branch)
			if site.is_empty() or _key(v,model,op,site,character)=="": return fail("Wrong reward identity "+label)
			if not work.post and row.state not in ["new","skipped"] and not done.has_all(e.after): return fail("Unsettled dependency "+label)
			if row.state=="waiting":
				if not row.get("serial") is int or row.serial<1 or row.serial>w.serial or serials.has(row.serial) or not row.get("reason") is String: return fail("Invalid waiting unit "+label)
				serials[row.serial] = true
			if work.post and not e.after.all(func(dep):return awards.has([v.instance,op.branch,dep])): return fail("Missing earned prerequisite "+label)
			var key := [v.instance,op.branch,e.id]
			if outstanding.has(key) or (site.closing and awards.has(key)): return fail("Duplicate entitlement "+label)
			outstanding[key] = true
			if work.post and row.state not in ["waiting","uncertain","rejected"]: return fail("Invalid independent claim "+label)
			if row.state in ["uncertain","rejected"]:
				var fault: Dictionary = w.faults.get(str(v.instance),{}) if work.post else v.fault
				if fault.get("operation")!=(op.id if work.post else work.key) or fault.get("kind")!=row.state: return fail("Missing recovery "+label)
			if e.verb in ["pay","gold"] and row.state not in ["new","skipped"]:
				if not op.get("sequence") is int or op.sequence<1 or op.sequence>s.economy or money.has(op.sequence): return fail("Invalid settlement cursor "+label)
				money[op.sequence] = true
				if e.verb=="gold" and row.state!="rejected" and not _price(op): return fail("Invalid assigned pay "+label)
				if e.verb=="pay" and row.get("reason")=="confirm" and not row.get("quote") is Dictionary: return fail("Missing price decision "+label)
			elif op.has("sequence"): return fail("Unexpected settlement cursor "+label)
			if s.items.answers.has(op.id):
				var reply: Variant = s.items.answers[op.id]
				if e.verb not in ["gold","pay","item"] or row.state!="uncertain" or not reply is Dictionary or reply.get("input")!=op or not reply.get("result") is Dictionary or reply.result.get("committed")!=true or reply.result!=row.get("receipt",reply.result): return fail("Unmatched ITEM answer "+label)
				if e.verb=="item" and (not reply.result.get("terms") is Dictionary or reply.result.terms.get("source")!=row.get("unit") or (op.get("material")!="-" and reply.result.terms.get("material")!=op.get("material"))): return fail("Mismatched item delivery "+label)
				posted[op.id] = true
			elif e.verb=="item" and row.state not in ["new","skipped"] and (row.state!="rejected" or row.has("unit")):
				var slot: Variant = s.items.escrow.get(op.id)
				if held.has(op.id) or not slot is Dictionary or slot.get("input")!=op or not slot.get("record") is Dictionary: return fail("Missing ITEM escrow "+label)
				var unit: Dictionary = slot.record
				if unit.get("id")!=row.get("unit") or unit.get("quantity")!=e.quantity or unit.get("profile")!=e.profile or op.get("material") not in e.materials or (op.material!="-" and unit.get("material")!=op.material): return fail("Wrong reward unit "+label)
				held[op.id] = true
			if e.verb=="standing" and op.has("packet"):
				if not op.packet is Dictionary or op.packet.size()!=7 or op.packet.get("mode")!="delta" or not op.packet.get("sequence") is int or op.packet.get("target")!=op.target or op.packet.get("amount")!=e.delta or op.packet.get("policy")!=e.policy: return fail("Invalid standing packet.")
				if not op.packet.get("revision") is int or not op.packet.get("graph_revision") is int or op.packet.revision<0 or op.packet.graph_revision<0 or op.packet.sequence<1: return fail("Invalid standing cursor.")
				var seq := str(op.packet.sequence)
				if s.standing.pending.has(seq):
					if not s.standing.pending[seq] is Dictionary or s.standing.pending[seq].get("request")!=op.packet or row.state!="uncertain" or standing.has(seq): return fail("Standing acknowledgement "+label)
					standing[seq] = true
	if held.size()!=s.items.escrow.size() or posted.size()!=s.items.answers.size() or standing.size()!=s.standing.pending.size(): return fail("Unclaimed ITEM or FACT result.")
	for v in s.active:
		if v.resume<0: continue
		var t: Dictionary = defs[v.definition].model.tasks[v.resume]
		var n: int = v.tasks[t.id].next
		if n<t.commands.size() and t.commands[n].id=="@quest:reward" and v.tasks[t.id].run>0 and not seen.has([v.instance,false]): return fail("Missing reward work "+v.definition)
	# A terminal post row remains owed until its earned unit line exists.
	for v in s.outcomes:
		var model: Dictionary = defs[v.definition].model
		var end: String = model.get("endings",{}).get(v.status,{}).get("task","")
		for branch in model.get("rewards",{}):
			if _site(model,branch).get("task")!=end: continue
			for e in model.rewards[branch].values():
				if e.when!="" and awards.get([v.instance,branch,e.when.get_slice(":",0)])!=e.when.get_slice(":",1): continue
				if awards.has([v.instance,branch,e.id]): continue
				if not e.post or not outstanding.has([v.instance,branch,e.id]):
					return fail("Missing award or claim "+v.definition+" / "+e.id)
	return {"ok":true}
