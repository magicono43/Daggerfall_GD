extends RefCounted
## Pure planning. Relationship reads are synchronous against one live revision.
const Numbers = preload("res://scripts/data/actor_input_formats.gd")
const Names = preload("res://scripts/mod/package_library.gd")
const MAXIMUM := 9223372036854775807
const QUESTORS := [63,851,804,807,240,846]
const SIDES := ["allies","enemies"]
const DIRECT := "direct"
const LEGACY := "dfu"

static func validate(p: Variant) -> String:
	if not p is Dictionary: return "Expected politics_v1 object."
	for key in p:
		match key:
			"participant":
				var problem := preload("res://scripts/fact/political_policy.gd").participant(p.participant)
				if problem!="": return problem
			"capacity":
				if not Numbers.integer(p.capacity,0,2147483647): return "Invalid relationship capacity."
			"legacy":
				if not p.legacy is bool: return "Boolean compatibility flag required."
			"policies":
				if not p.policies is Dictionary: return "Expected named propagation policies."
				for name in p.policies:
					var routes: Variant = p.policies[name]
					if not Names.valid_id(name) or name in [DIRECT,LEGACY] or not routes is Array or routes.is_empty(): return "Invalid propagation policy."
					for route in routes:
						if not route is Dictionary or route.size()!=5 or not route.get("path") is Array or not route.get("repeat") is bool: return "Expected finite path and repeat flag."
						for step in route.path:
							if step not in ["children","parent","allies","enemies"]: return "Invalid propagation step."
						if not Numbers.integer(route.get("weight"),-2147483648,2147483647) or not Numbers.integer(route.get("divisor"),1,2147483647) or route.get("round") not in ["zero","floor","nearest"]: return "Invalid signed ratio or rounding."
			_: return "Unknown politics_v1 field."
	return ""

static func build(catalog, records: Dictionary, stock: bool) -> Array:
	var issues := []
	var graph := {}
	var defaults := {}
	var order := {}
	var roles := {}
	var questors := {}
	for n in [844,450,108]+QUESTORS:
		var key: String = catalog.aliases.get(str(n),"")
		if key=="" and stock:
			issues.append({"source":"packs/dfu","target":"faction:"+str(n),"reason":"Required compatibility role missing."})
		roles[str(n)] = key
		if n in QUESTORS and key!="": questors[key] = true
	for id in catalog.nodes:
		var node: Dictionary = catalog.nodes[id]
		var v: Dictionary = records[id].value
		var p: Dictionary = v.get("politics_v1",{})
		var legacy: bool = p.get("legacy",v.has("input"))
		var capacity := int(p.get("capacity",3))
		order[id] = int(v.get("input",{}).get("original",{}).get("line",2147483647))
		var row := {"parent":node.parent,"children":node.children.duplicate(),"knight":node.group==9,
			"deity":node.type==1,"province":node.region if node.type==7 else "",
			"capacity":capacity,"policies":p.get("policies",{}),"slots":{}}
		var seen := {}
		for side in SIDES:
			var slots := []
			var conflict := false
			for link: Dictionary in node[side]:
				if link.is_empty():
					slots.append([])
					continue
				var target := str(link.path)+"#"+str(link.id)
				if target==id or (not legacy and seen.has(target)): conflict = true
				seen[target] = true
				slots.append([target,1])
			if conflict: issues.append(catalog.issue(records,id,"data",side,"Self, duplicate or contradictory relationship."))
			if slots.size()>capacity or (legacy and capacity!=3):
				var field := "politics_v1" if p.has("capacity") else "data"
				issues.append(catalog.issue(records,id,field,side,"Ordered slots exceed policy or legacy capacity differs from three."))
			while slots.size()<3: slots.append([])
			row.slots[side] = slots
		graph[id] = row
		if not v.data.allies.is_empty() or not v.data.enemies.is_empty() or capacity!=3:
			defaults[id] = [capacity,row.slots]
	for id in graph:
		var row: Dictionary = graph[id]
		# Never mutate the ordinary key-sorted projection.
		row.children.sort_custom(func(a,b): return order[a]<order[b] if order[a]!=order[b] else a<b)
	# Only generic calls recurse. Validate even if no effect currently uses them.
	for start in [roles["844"],roles["450"]]:
		var seen := {}
		var id: String = start
		while id!="":
			if seen.has(id):
				issues.append(catalog.issue(records,id,"data",id,"Nonterminating generic propagation."))
				break
			seen[id] = true
			var root := ascend(graph,id,roles["108"])
			id = roles["844"] if graph[id].knight else (roles["450"] if graph[root].deity else "")
	catalog.politics = {"graph":graph,"roles":roles,"questors":questors,
		"baseline":preload("res://scripts/data/variant_resolution.gd").digest_plain(defaults)}
	if issues.is_empty(): issues.append_array(preload("res://scripts/fact/political_policy.gd").build(catalog,records,stock))
	return issues

static func ascend(graph: Dictionary, id: String, stop: String) -> String:
	while id!=stop and graph[id].parent!="": id = graph[id].parent
	return id

static func reject() -> Dictionary:
	return {"ok":false,"reason":"Invalid propagation route or arithmetic overflow."}

static func legacy_writes(live, id: String, amount: int) -> Array:
	var writes := []
	var graph: Dictionary = live.graph
	var roles: Dictionary = live.rules.roles
	var visited := {}
	while graph.has(id) and not visited.has(id):
		visited[id] = true
		var slots: Dictionary = live.slots(id)
		for i in 3:
			if not slots.allies[i].is_empty(): writes.append([slots.allies[i][0],amount/2])
			if not slots.enemies[i].is_empty(): writes.append([slots.enemies[i][0],-(amount/2)])
		if graph[id].knight:
			writes.append([id,amount])
			id = roles["844"]
			continue
		var root := ascend(graph,id,roles["108"])
		if graph[root].children.is_empty():
			writes.append([id,amount])
		else:
			var stack := [root]
			while not stack.is_empty():
				var target: String = stack.pop_back()
				var node: Dictionary = graph[target]
				var full: bool = target==id or node.parent=="" or live.rules.questors.has(target)
				writes.append([target,amount if full else amount/2])
				for j in range(node.children.size()-1,-1,-1): stack.append(node.children[j])
		if not graph[root].deity: return writes
		id = roles["450"]
	return []

static func weighted(amount: int, route: Dictionary) -> Variant:
	var weight := int(route.weight)
	var divisor := int(route.divisor)
	if weight==0: return 0
	if amount < -(MAXIMUM/absi(weight)) or amount>MAXIMUM/absi(weight): return null
	var product := amount*weight
	var remainder := product%divisor
	var result := product/divisor
	if route.round=="floor" and remainder<0: result -= 1
	if route.round=="nearest" and absi(remainder)*2>=divisor: result += signi(product)
	return result

static func native(live, start: String, amount: int, routes: Array) -> Dictionary:
	var totals := {}
	var magnitudes := {}
	for route: Dictionary in routes:
		var part: Variant = weighted(amount,route)
		if part==null: return reject()
		# Merge equal frontiers at each depth. Finite cycles cost edges per
		# step, even when the number of separate walks grows exponentially.
		var frontier := {start:1}
		for step in route.path:
			var following := {}
			for id in frontier:
				var node: Dictionary = live.graph[id]
				var targets: Array
				match step:
					"parent": targets = [] if node.parent=="" else [node.parent]
					"children": targets = node.children
					_: targets = live.targets(id,step)
				for target in targets:
					if not live.graph.has(target): return reject()
					var prior: int = following.get(target,0)
					if route.repeat and prior>MAXIMUM-frontier[id]: return reject()
					following[target] = prior+frontier[id] if route.repeat else 1
			frontier = following
		for id in frontier:
			# An absolute budget makes overflow rejection independent of order.
			var left: int = MAXIMUM-magnitudes.get(id,0)
			if absi(part)>left/int(frontier[id]): return reject()
			var delta: int = part*frontier[id]
			magnitudes[id] = MAXIMUM-left+absi(delta)
			totals[id] = totals.get(id,0)+delta
	var keys := totals.keys()
	keys.sort()
	var writes := []
	for id in keys: writes.append([id,totals[id]])
	return {"ok":true,"writes":writes}

static func plan(live, values: Dictionary, id: String, amount: int, policy: String, absolute := false) -> Dictionary:
	if not values.has(id) or (absolute and policy!=DIRECT): return reject()
	var writes := []
	match policy:
		DIRECT: writes.append([id,amount])
		LEGACY:
			writes = legacy_writes(live,id,amount)
			if writes.is_empty(): return reject()
		_:
			var routes: Array = live.graph[id].policies.get(policy,[])
			if routes.is_empty(): return reject()
			var result := native(live,id,amount,routes)
			if not result.ok: return result
			writes = result.writes
	var results := {}
	for pair in writes:
		var target: String = pair[0]
		if not values.has(target): return reject()
		var old: int = values[target]
		var current: int = results[target].new if results.has(target) else old
		var value := clampi(amount if absolute else current+clampi(pair[1],-200,200),-100,100)
		results[target] = {"ok":true,"target":target,"previous":old,"new":value,"actual":value-old}
	return {"ok":true,"results":results}
