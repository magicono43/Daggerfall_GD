extends RefCounted
## Normalize only candidate definitions. Stable rank IDs survive title changes.
const N = preload("res://scripts/data/actor_input_formats.gd")
const ID = preload("res://scripts/mod/package_library.gd")
const Geo = preload("res://scripts/data/geography_inputs.gd")
const DEEDS := ["exterior-lock","pickpocket","theft","civilian-murder","watch-kill"]
const PINNED := {"packs/dfu#faction-42":"packs/dfu#quest-160","packs/dfu#faction-108":"packs/dfu#quest-109"}
const Benefits = preload("res://scripts/fact/benefit_policy.gd")
const BASE := "membership-v1"
const OPTIONS := ["base","ranks","admit","entry","review","retain","select","capacity","resign","cooldown","requires","recruit","benefits"]

static func pinned(id: String, quest: String, records: Dictionary) -> bool:
	if PINNED.get(id)!=quest or not records.has(quest): return false
	var v: Dictionary = records[quest].value
	return v.kind=="quest" and v.has("input") and N.sha256(v.data.text.to_utf8_buffer())==v.input.sha256

static func defaults(g: Dictionary) -> Dictionary:
	var ranks := []
	for i in g.rows.size(): ranks.append(["rank-"+str(i),str(i)])
	return {"base":BASE,"ranks":ranks,"admit":[0,22,4],"entry":0,"review":28,"retain":-1,"select":"contiguous",
		"capacity":1,"resign":true,"cooldown":0,"requires":{},"recruit":{}}

static func threshold(row: Variant) -> bool:
	return row is Array and row.size()==3 and N.integer(row[0],-100,100) and N.integer(row[1],0,100) and N.integer(row[2],0,int(row[1]))

static func check(g: Dictionary, rules: Variant) -> String:
	if not rules is Dictionary or rules.get("base")!=BASE or not rules.keys().all(func(k):return k in OPTIONS): return "Expected membership-v1 base and supported rules."
	var r := defaults(g).merged(rules,true)
	var last: int = g.rows.size()-1
	if not threshold(r.admit) or not N.integer(r.entry,0,last) or not N.integer(r.retain,-1,last) or not N.integer(r.review,1,2147483647) or not N.integer(r.cooldown,0,2147483647) or not N.integer(r.capacity,1,2147483647) or not r.resign is bool or r.select not in ["contiguous","highest"]: return "Invalid admission or advancement policy."
	if not r.ranks is Array or r.ranks.size()!=last+1 or not r.requires is Dictionary: return "One stable ID and title per rank required."
	var seen := {"admit":true}
	for row in r.ranks:
		if not row is Array or row.size()!=2 or not ID.valid_id(row[0]) or seen.has(row[0]) or not row[1] is String or row[1].strip_edges().is_empty(): return "Duplicate or invalid rank."
		seen[row[0]] = true
	for key in r.requires:
		var pair: Variant = r.requires[key]
		if not seen.has(key) or not pair is Array or pair.size()!=2 or not Geo.valid_ref(pair[0]) or not ID.valid_id(pair[1]): return "Expected guild and rank prerequisite."
	var error := Benefits.check(r.get("benefits",{}),last)
	if error!="": return error
	var p: Variant = r.recruit
	if not p is Dictionary: return "Invalid recruitment."
	if p.is_empty(): return ""
	if p.size()!=6 or not p.get("weights") is Dictionary or p.weights.is_empty() or not N.integer(p.get("threshold"),1,2147483647) or not N.integer(p.get("minutes"),1,2147483647) or not Geo.valid_ref(p.get("quest")) or not N.integer(p.get("retry"),-1,2147483647) or p.get("context") not in ["outside","town","anywhere"]: return "Invalid recruitment policy."
	for key in p.weights:
		if key not in DEEDS or not N.integer(p.weights[key],1,2147483647): return "Expected positive weight for a supported deed."
	return ""

static func prepare(g: Dictionary) -> void:
	var r := defaults(g).merged(g.get("rules",{}),true)
	for field in ["entry","review","retain","capacity","cooldown"]: r[field] = int(r[field])
	for i in 3: r.admit[i] = int(r.admit[i])
	if not r.recruit.is_empty():
		for field in ["threshold","minutes","retry"]: r.recruit[field] = int(r.recruit[field])
		for key in r.recruit.weights: r.recruit.weights[key] = int(r.recruit.weights[key])
	r.erase("benefits") # Indexed separately. Never clone a route table on qualification.
	g.rules = r
	g.rank_ids = {}
	for i in r.ranks.size(): g.rank_ids[r.ranks[i][0]] = i

static func links(catalog: RefCounted, records: Dictionary, quests: RefCounted) -> Array:
	var issues := []
	var limits := {}
	var dependencies := {}
	for id: String in catalog.guilds:
		var g: Dictionary = catalog.guilds[id]
		var r: Dictionary = g.rules
		var why := ""
		var target := id
		if catalog.recovery.has(id) and catalog.recovery[id].ranks!=r.ranks.map(func(row):return row[0]):
			why = "Optional membership rank IDs must match the full policy."
		dependencies[id] = []
		if limits.get(g.group,r.capacity)!=r.capacity: why = "Conflicting membership capacity for "+g.group
		limits[g.group] = r.capacity
		for partner in catalog.benefits[id].partners:
			if not catalog.guilds.has(partner):
				issues.append(catalog.issue(records,id,"fact_v1",partner,"Missing partner guild."))
			else: dependencies[id].append(partner)
		for pair: Array in r.requires.values():
			if not catalog.guilds.get(pair[0],{}).get("rank_ids",{}).has(pair[1]):
				why = "Missing required guild or rank."
				target = pair[0]
				break
			dependencies[id].append(pair[0])
		if not r.recruit.is_empty():
			var p: Dictionary = r.recruit
			var definition: Dictionary = quests._definitions.get(p.quest,{})
			# The two shipped scripts are inspection-only until their grammar
			# is supported. This exception follows the exact shipped binding.
			if definition.is_empty():
				if not pinned(id,p.quest,records):
					why = "Unavailable initiation."
					target = p.quest
			elif not quests.initiation_compatible(p.quest,p.retry>=0):
				why = "Incompatible initiation."
				target = p.quest
			for deed in p.weights:
				if not catalog.deeds.has(deed): catalog.deeds[deed] = []
				catalog.deeds[deed].append(id)
		if why!="": issues.append(catalog.issue(records,id,"fact_v1",target,why))
	# A dormant row cannot silently satisfy a required guild dependency,
	# including when the package returns without explicit reactivation.
	for list: Array in dependencies.values():
		for target in list: catalog.dependents[target] = true
	# Iterative traversal keeps author chain depth independent of script stack.
	var done := {}
	for root in dependencies:
		var path := {}
		var stack := [root]
		while not stack.is_empty():
			var id: String = stack.back()
			if done.has(id):
				stack.pop_back()
				continue
			path[id] = true
			if dependencies[id].is_empty():
				done[id] = true
				path.erase(id)
				stack.pop_back()
				continue
			var next: String = dependencies[id].pop_back()
			if path.has(next): issues.append(catalog.issue(records,id,"fact_v1",next,"Circular guild prerequisite."))
			else: stack.append(next)
	return issues
