extends RefCounted
## Compiled once per candidate. No live instances or executable callbacks.
const Paths = preload("res://scripts/mod/package_library.gd")
const TUTORIAL := "packs/dfu#quest-022"
const STORY := "packs/dfu#quest-021"
const HOLD := "packs/classic#place-04310"
const HANDOFFS := {"dfu:await-quest-255":"packs/dfu#quest-255","dfu:await-quest-257":"packs/dfu#quest-257"}
const BUILTINS := [
	{"id":"tutorial","definition":TUTORIAL,"required":false,"after":[],"rank":-2},
	{"id":"brisienna","definition":STORY,"required":true,"after":[],"rank":-1}
]

static func earlier(a: Dictionary,b: Dictionary) -> bool:
	return a.id<b.id if a.rank==b.rank else a.rank<b.rank

static func order(rows: Array) -> Dictionary:
	var nodes := {}
	var targets := {}
	var ready := []
	var incoming := {}
	var children := {}
	for row in rows:
		if nodes.has(row.id) or targets.has(row.definition):
			return {"error":"Duplicate startup registration or definition","id":row.id}
		nodes[row.id] = row
		targets[row.definition] = true
		incoming[row.id] = row.after.size()
		children[row.id] = []
		if row.after.is_empty(): ready.append(row)
	for row in rows:
		var seen := {}
		for dep in row.after:
			if not dep is String or not nodes.has(dep) or seen.has(dep):
				return {"error":"Missing or duplicate prerequisite "+str(dep),"id":row.id}
			seen[dep] = true
			children[dep].append(row.id)
	ready.sort_custom(earlier)
	var result := []
	while not ready.is_empty():
		var row: Dictionary = ready.pop_front()
		result.append(row)
		incoming.erase(row.id)
		for id in children[row.id]:
			incoming[id] -= 1
			if incoming[id]==0: ready.insert(ready.bsearch_custom(nodes[id],earlier),nodes[id])
	if not incoming.is_empty(): return {"error":"Startup dependency cycle","id":incoming.keys()[0]}
	return {"rows":result}

static func problem(catalog, key: String, source: Dictionary, target: String, reason: String) -> Dictionary:
	return catalog.context(key,source,"startup_v1").merged({"code":"invalid","target":target,"expected":reason,"reason":reason+" · "+target,"line":1,"column":1})

static func build(catalog, records: Dictionary, issues: Array) -> Array:
	var rows := BUILTINS.duplicate(true)
	var winners := {}
	var ids := {}
	var targets_seen := {}
	for row in rows:
		ids[row.id] = true
		targets_seen[row.definition] = true
	for key: String in records:
		var record: Dictionary = records[key]
		if not record.value.has("startup_v1"): continue
		var source: Dictionary = record.fields.startup_v1
		for input in record.value.startup_v1:
			if not input is Dictionary or not Paths.valid_id(input.get("id")) or not input.get("definition") is String or not input.get("after",[]) is Array or not input.get("required",false) is bool or not input.keys().all(func(k):return k in ["id","definition","required","after"]):
				issues.append(problem(catalog,key,source,key,"Malformed registration"))
				continue
			var definition: String = input.definition
			if ids.has(input.id) or targets_seen.has(definition):
				var reason := "Duplicate registration" if ids.has(input.id) else "Duplicate definition"
				issues.append(problem(catalog,key,source,input.id,reason+" for "+definition))
				continue
			if not catalog._definitions.has(definition) or not catalog._dependency(source,definition):
				issues.append(problem(catalog,key,source,definition,"Missing executable startup target or package dependency"))
				continue
			var row := {"id":input.id,"definition":definition,"required":input.get("required",false),"after":input.get("after",[]),"rank":source.get("quest_order",2147483647)}
			ids[row.id] = true
			targets_seen[definition] = true
			winners[row.id] = [key,source]
			rows.append(row)
	var sorted := order(rows)
	if sorted.has("error"):
		var winner: Array = winners[sorted.id]
		issues.append(problem(catalog,winner[0],winner[1],sorted.id,sorted.error))
		return []
	for row in rows:
		if winners.has(row.id):
			var owner: Dictionary = winners[row.id][1]
			for dep in row.after:
				if not winners.has(dep) or owner.provider=="@loose": continue
				var provider: String = winners[dep][1].provider
				if provider!=owner.provider and provider not in owner.get("quest_dependencies",[]):
					issues.append(problem(catalog,winners[row.id][0],owner,row.id,"Undeclared prerequisite "+dep+" from "+provider))
		var d: Dictionary = catalog._definitions.get(row.definition,{})
		if d.is_empty(): continue # A missing built-in is an entry failure.
		if d.model.policy.giver!="giverless" or not d.model.tasks.any(func(t):return t.mode=="entry" and not t.commands.is_empty()):
			catalog._issue(issues,d,d.spans.header,row.id,"Startup requires a giverless entry program")
		if (d.id==STORY and not d.model.policy.once) or (d.id==TUTORIAL and d.model.policy.once):
			catalog._issue(issues,d,d.spans.get("policy",d.spans.header),row.id,"Conflicting opening one-time policy")
		var targets := {}
		for i in d.model.tasks.size(): targets[d.model.tasks[i].id] = i
		var immediate := {}
		for task in d.model.tasks:
			var now: bool = task.mode=="entry" or immediate.has(task.id)
			for cmd in task.commands:
				if not catalog.Commands.executable(cmd):
					catalog._issue(issues,d,d.spans["task:"+task.id],row.id,"Unsupported startup program")
					continue
				if not now: continue
				# Only forward, activation-local continuations are eligible
				# before readiness. Deadlines and events run on ordinary ticks.
				var branches := []
				var supported: bool = cmd.id in ["@quest:journal","@quest:say","@quest:write","@quest:unset","@quest:set","@quest:clear","@quest:start-clock","@quest:hide","@quest:show","@quest:end","@quest:fail"]
				if cmd.id in ["@quest:prompt","@quest:promptmulti"]:
					supported = cmd.args[1].value.policy=="locked"
					for branch in cmd.args[1].value.branches.values(): branches.append(branch.task)
				if cmd.id=="@quest:set" and targets.has(cmd.args[0].value): branches.append(cmd.args[0].value)
				for branch in branches:
					if targets.get(branch,-1)<=targets[task.id] or d.model.tasks[targets[branch]].mode!="legacy":
						supported = false
					immediate[branch] = true
				if not supported:
					catalog._issue(issues,d,d.spans["task:"+task.id],row.id,"Unsupported startup command or answer policy")
	return sorted.rows
