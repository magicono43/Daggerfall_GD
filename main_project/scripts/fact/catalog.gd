extends RefCounted
## Derived once per DATA candidate. No player state or authority is cached here.
const DOMAIN := "faction-quest.inputs"
const Numbers = preload("res://scripts/data/actor_input_formats.gd")
const Skills = preload("res://scripts/data/actor_baseline.gd")
const Guild := {"group":"fighters","variant":"fighters","skills":["archery","axe","blunt-weapon","giantish","long-blade","orcish","short-blade"],
	"rows":[[0,22,4],[10,23,5],[20,31,9],[30,39,13],[40,47,17],[50,55,21],[60,63,25],[70,71,29],[80,79,33],[90,87,37]]}
var borders := preload("res://scripts/world/province_borders.gd").new()
var border_source := {}
var politics := {}
var nodes := {}
var roles := {}
var aliases := {}
var defaults := {}
var exempt := {}
const Rules = preload("res://scripts/fact/guild_rules.gd")
var deeds := {}
var recovery := {}
var dependents := {}
var initialize := {}
var benefits := {}
var guilds := {}
var providers := {}
var region_sources := {}
var regional_source := {}

static func read(defs: RefCounted, ticket: int, kind: String, key: Variant = "") -> Dictionary:
	return defs.point_query(DOMAIN,{"ticket":ticket,"fact":kind,"key":key})

static func invalid() -> Dictionary: return {"ok":false,"kind":"unavailable"}

static func policy_error(p: Variant) -> String:
	if not p is Dictionary: return "Expected fact_v1 policy."
	for k in p:
		match k:
			"initialize":
				if p[k]!="standing-default-v1": return "Explicit new standing policy required."
			"optional_v1":
				var rule: Variant = p[k]
				if not rule is Dictionary or rule.size()!=5 or rule.get("mode") not in ["active","inactive","reactivate"] or not rule.get("ranks") is Array or rule.ranks.is_empty(): return "Invalid optional membership policy."
				var seen := {}
				for token in rule.ranks:
					if not Rules.ID.valid_id(token) or seen.has(token): return "Invalid recovery ranks."
					seen[token] = true
				for name in ["origin","group","variant"]:
					if not Rules.ID.valid_id(rule.get(name)): return "Stable optional identity required."
				var guild: Dictionary = p.guild if p.get("guild") is Dictionary else {}
				if rule.mode=="inactive":
					if not guild.is_empty() or p.get("provider","")!="": return "Inactive guild cannot supply services."
				elif guild.get("variant")!=rule.variant or guild.get("group")!=rule.group: return "Incompatible recovery target."
			"normalize":
				if not p[k] is bool: return "Boolean normalization policy required."
			"region","provider":
				if not p[k] is String or (not p[k].is_empty() and not preload("res://scripts/data/geography_inputs.gd").valid_ref(p[k])): return "Expected stable "+k
			"guild":
				var g: Variant = p.guild
				if not g is Dictionary: return "Expected guild policy."
				if g.is_empty(): continue
				if g.has("offers"):
					if not g.offers is Dictionary: return "Expected guild offer policy."
					for field in g.offers:
						match field:
							"level","variant_level":
								if not g.offers[field] is bool: return "Expected boolean rank substitution."
							"standing","target":
								if not g.offers[field] is String or g.offers[field]=="": return "Expected guild offer faction."
							_: return "Unknown guild offer policy "+field
				if g.size()!=4+int(g.has("rules"))+int(g.has("offers")) or not g.get("skills") is Array or not g.get("rows") is Array or g.skills.size()<2 or g.rows.is_empty(): return "Incomplete guild inputs."
				for id in [g.get("group"),g.get("variant")]:
					if not preload("res://scripts/mod/package_library.gd").valid_id(id): return "Stable guild group and variant required."
				var seen := {}
				for skill in g.skills:
					if skill not in Skills.SKILLS or seen.has(skill): return "Invalid or repeated guild skill."
					seen[skill] = true
				var prior := [-100,0,0]
				for row in g.rows:
					if not row is Array or row.size()!=3: return "Expected standing, high and second skill."
					for i in 3:
						if not Numbers.integer(row[i],int(prior[i]),100): return "Invalid or unordered guild threshold."
					if row[1]<row[2]: return "Second skill exceeds high."
					prior = row
				if g.has("rules"):
					var problem := Rules.check(g,g.rules)
					if problem!="": return problem
			_: return "Unknown fact_v1 field "+k
	return ""

static func region(raw: int) -> String:
	# Values 63..71 identify vampire territories, outside MAPS geography.
	return "packs/classic#region-%02d"%(raw-1) if raw>0 and raw<=62 else ""

static func role(m: Dictionary) -> String:
	match [int(m.type),int(m.get("sgroup",-1)),int(m.get("ggroup",-1))]:
		[15,0,4]: return "people"
		[14,3,15]: return "court"
	return ""

static func issue(records: Dictionary, id: String, field: String, target: String, why: String) -> Dictionary:
	var row: Dictionary = records[id]
	return {"source":id,"referring":id,"field":field,"provider":row.fields.get(field,row.winner),"target":target,"reason":why}

func build(records: Dictionary, graph: Dictionary, required: Dictionary) -> Array:
	var issues := []
	var bindings := {}
	var keys: Array = graph.children.keys()
	keys.sort()
	for id: String in keys:
		var v: Dictionary = records[id].value
		var d: Dictionary = v.data
		var m: Dictionary = d.metadata
		var p: Dictionary = v.get("fact_v1",{})
		if p.has("optional_v1"): recovery[id] = p.optional_v1
		if p.has("initialize"): initialize[id] = true
		var raw := int(m.get("region",-1))
		var area: String = p.get("region",region(raw))
		if area!="": region_sources[id] = records[id].fields.get("fact_v1" if p.has("region") else "data",records[id].winner)
		var initial := int(d.defaults.get("rep",0))
		if initial < -100 or initial > 100 or not Numbers.integer(m.type,-1,15) or not Numbers.integer(m.get("sgroup",-1),-1,10) or (not p.has("region") and (raw < -1 or raw==0 or (raw>62 and (m.type!=6 or raw>71)))):
			issues.append(issue(records,id,"data",id,"Invalid faction classification, region or starting standing."))
		for mapping: String in v.mappings:
			var n := mapping.trim_prefix("faction:")
			if not n.is_valid_int() or int(n)<=0 or str(int(n))!=n:
				issues.append(issue(records,id,"mappings",mapping,"Positive canonical numeric alias required."))
			aliases[n] = id
		var parent := "" if d.parent.is_empty() else str(d.parent.path)+"#"+str(d.parent.id)
		nodes[id] = {"id":id,"parent":parent,"children":graph.children[id],"type":int(m.type),"region":area,
			"social":int(m.get("sgroup",-1)),"group":int(m.get("ggroup",-1)),"name":m.name,"allies":d.allies,"enemies":d.enemies}
		defaults[id] = initial
		if not p.get("normalize",true): exempt[id] = true
		var tag := role(m)
		if not tag.is_empty() and area!="":
			var key := tag+"/"+area
			if not bindings.has(key): bindings[key] = []
			bindings[key].append(id)
		var guild: Dictionary = p.get("guild",{})
		if not guild.is_empty():
			guilds[id] = guild.duplicate(true)
			benefits[id] = Rules.Benefits.prepare(guild.get("rules",{}).get("benefits",{}),area)
			Rules.prepare(guilds[id])
			for row in guilds[id].rows:
				for i in 3: row[i] = int(row[i])
		var provider: String = p.get("provider",id if not guild.is_empty() else "")
		if provider!="": providers[id] = provider
	for id in guilds:
		var offers: Dictionary = guilds[id].get("offers",{})
		for field in ["standing","target"]:
			if offers.has(field) and not nodes.has(offers[field]):
				issues.append(issue(records,id,"fact_v1",offers[field],"Unresolved guild "+field))
	for id in providers:
		if not guilds.has(providers[id]) or (guilds.has(id) and providers[id]!=id):
			issues.append(issue(records,id,"fact_v1",providers[id],"Missing or conflicting exact guild policy."))
	for key in required.merged(bindings):
		var matches: Array = bindings.get(key,[])
		if matches.size()==1:
			roles[key] = matches[0]
			continue
		for id in matches if not matches.is_empty() else [required[key]]:
			if not records.has(id):
				issues.append({"source":id,"target":key,"reason":"Required regional role removed."})
				continue
			var problem := issue(records,id,"fact_v1" if records[id].value.get("fact_v1",{}).has("region") else "data",key,"Exactly one regional role required.")
			problem.candidates = matches
			issues.append(problem)
	if records.has(borders.KEY) and records[borders.KEY].value.kind=="borders":
		var record: Dictionary = records[borders.KEY]
		regional_source = record.fields.get("regional_v1",record.winner)
		border_source = record.fields.get("data",record.winner)
		var why := borders.build(record.value.data)
		if why!="": issues.append(issue(records,borders.KEY,"data","",why))
	if issues.is_empty():
		issues.append_array(preload("res://scripts/fact/propagation.gd").build(self,records,not required.is_empty()))
	return issues

func affiliation(spec: Dictionary) -> Dictionary:
	if not spec.get("mode","classic") is String or not spec.get("region","") is String or not spec.get("id","") is String: return invalid()
	for field in ["type","raw","building"]:
		if not Numbers.integer(spec.get(field,0),0,65535): return invalid()
	if not Numbers.integer(spec.get("social",-1),-1,10): return invalid()
	var mode: String = spec.get("mode","classic")
	var raw := int(spec.get("raw",0))
	if mode=="none": return {"ok":true,"kind":"unaffiliated","id":"","social":int(spec.get("social",-1))}
	if mode=="classic":
		if raw in [242,852,853] or (raw==0 and spec.get("type")==16): mode = "court"
		elif raw==0: mode = "people"
	var id := ""
	match mode:
		"people","court": id = roles.get(mode+"/"+spec.get("region",""),"")
		"building": id = aliases.get(str(spec.get("building",0)),"")
		"exact": id = spec.get("id","")
		"classic": id = aliases.get(str(raw),"")
	if not nodes.has(id): return invalid()
	return {"ok":true,"kind":"affiliated","id":id,"social":nodes[id].social,"classic_unset":raw==0 and spec.get("mode","classic")=="classic"}

func query(q: Dictionary) -> Dictionary:
	var key: Variant = q.get("key")
	match q.fact:
		"border": return borders.query(key)
		"subject":
			if politics.simulation.actors.has(key):
				var subject: Dictionary = politics.simulation.actors[key]
				return {"ok":true,"name":subject.name,"title":subject.title}
		"political-policy": return {"ok":true,"policy":politics.simulation.policy}
		"simulation": return {"ok":true,"rules":politics.simulation}
		"participant": return {"ok":key is String and politics.simulation.actors.has(key)}
		"politics": return {"ok":true,"rules":politics}
		"relationship-defaults":
			if not key is Array: return invalid()
			var endpoints := {}
			for id in key:
				if not politics.graph.has(id): return invalid()
				var node: Dictionary = politics.graph[id]
				endpoints[id] = {"province":node.province,"capacity":node.capacity,"slots":node.slots}
			return {"ok":true,"rules":{"graph":endpoints,"baseline":politics.baseline}}
		"initial": return {"ok":true,"values":defaults,"exempt":exempt,"aliases":aliases,"initialize":initialize}
		"recovery": return {"ok":true,"rule":recovery.get(key,{}),"dependent":dependents.has(key)}
		"affiliation":
			if key is Dictionary: return affiliation(key)
		"alias":
			if key is int and aliases.has(str(key)): return {"ok":true,"id":aliases[str(key)]}
		"filter":
			if not key is Dictionary: return invalid()
			for k in key:
				if k not in ["region","type","social","group"]: return invalid()
			var ids := []
			for id in nodes:
				if key.keys().all(func(k): return nodes[id][k]==key[k]): ids.append(id)
			return {"ok":true,"ids":ids}
		"deed": return {"ok":true,"ids":deeds.get(key,[])}
		"recruit":
			var g: Dictionary = guilds.get(key,{})
			if not g.is_empty() and not g.rules.recruit.is_empty():
				return {"ok":true,"variant":g.variant,"group":g.group,"rule":g.rules.recruit,"capacity":g.rules.capacity,"rank_id":g.rules.ranks[0][0]}
		"order-claim":
			if key is Array and key.size()==2 and guilds.has(key[0]):
				var b: Dictionary = benefits[key[0]]
				if b.base!="order": return invalid()
				var g: Dictionary = guilds[key[0]]
				var rank: int = g.rank_ids.get(key[1],-1)
				return {"ok":true,"variant":g.variant,"rank":rank,"material":b.materials[rank] if rank>=0 else "","pieces":b.pieces}
		"lodging":
			if benefits.has(key) and benefits[key].base=="order":
				var p: Dictionary = benefits[key]
				return {"ok":true,"region":p.region,"rooms":p.rooms,"ship":p.ship}
		"benefits":
			if benefits.has(key):
				# The registry detaches this answer. No issuer, trainer or
				# claim needs to copy the guild's role registrations.
				var p: Dictionary = benefits[key].duplicate()
				p.erase("routes")
				p.erase("gates")
				return {"ok":true,"policy":p}
		"hall":
			var target: String = providers.get(aliases.get(str(key),""),"")
			if target!="": return {"ok":true,"guild":target,"entry":benefits[target].entry,"rest":benefits[target].rest}
		"route":
			if key is Array and key.size()==2 and benefits.has(key[0]):
				var b: Dictionary = benefits[key[0]]
				return {"ok":true,"route":b.routes.get(key[1],[]),"gates":b.gates,"refill":b.refill}
		"organization":
			if guilds.has(key): return {"ok":true,"policy":guilds[key],"name":nodes[key].name}
		"guild":
			if not nodes.has(key): return invalid()
			if not providers.has(key): return {"ok":true,"kind":"no_provider"}
			var target: String = providers[key]
			return {"ok":true,"kind":"nonmember","provider":key,"name":nodes[target].name,"guild":target,"target":target,"policy":guilds[target]}
		"exists": return {"ok":key is String and nodes.has(key)}
		"identity","reaction":
			if not nodes.has(key): return invalid()
			var detail: bool = q.fact=="identity"
			var ancestry := []
			var greeting := ""
			var opening := ""
			var cursor: String = key
			while cursor!="":
				var row: Dictionary = nodes[cursor]
				if detail and cursor!=key: ancestry.append(cursor)
				if greeting=="" and (row.type in [2,7,9] or row.parent==""): greeting = cursor
				if opening=="" and (row.type in [2,4,7,9,14,15] or row.parent==""): opening = cursor
				if not detail and greeting!="" and opening!="":
					return {"ok":true,"organization":greeting,"opening":opening,"opening_social":nodes[opening].social}
				cursor = row.parent
			return nodes[key].merged({"ok":true,"organization":greeting,"opening":opening,"opening_social":nodes[opening].social,"ancestry":ancestry})
	return invalid()
