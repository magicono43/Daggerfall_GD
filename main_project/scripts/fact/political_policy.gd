extends RefCounted
## Final-winner projection. Numeric aliases are used only to resolve DFU roles.
const N = preload("res://scripts/data/actor_input_formats.gd")
const Borders = preload("res://scripts/world/province_borders.gd")
const Digest = preload("res://scripts/data/variant_resolution.gd")
const EXCLUDED := [17,514,844,845,846,847,848,240,810,813,811,852,350]
const BANKS := ["Nord","Khajiit","Redguard","Breton","Imperial","WoodElf","HighElf","DarkElf"]
const STOCK := {
	"after":["standing","power","diplomacy"],"week":7,"period":38,
	"power_divisor":10,"power_step":1,"replacement":30,"bonus_divisor":3,
	"bonus_low":20,"bonus_high":70,"common":3,"alliance":0,"rivalry":30,
	"declare":100,"battle":95,"ally_divisor":5,"loss_divisor":10,"margin":2,
	"peace":"native","minutes":43140
}

static func check(policy: Variant) -> String:
	if not policy is Dictionary: return "Expected simulation_v1 settings."
	for field in policy:
		var v: Variant = policy[field]
		match field:
			"after":
				if v!=STOCK.after: return "Require standing then power then diplomacy exactly once."
			"week","period","minutes":
				if not N.integer(v,1,1000000): return "Invalid positive political interval."
			"power_divisor","bonus_divisor","ally_divisor","loss_divisor","margin","power_step":
				if not N.integer(v,1,100): return "Invalid political coefficient."
			"bonus_low","bonus_high":
				if not N.integer(v,20,70): return "Ruler bonus outside 20..70."
			"replacement","common","alliance","rivalry","declare","battle":
				if not N.integer(v,0,100): return "Expected unsigned political percentage or weight."
			"peace":
				if v not in ["native","dfu"]: return "Unsupported peace rule."
			_: return "Unknown simulation_v1 field "+field
	if policy.get("bonus_low",20)>policy.get("bonus_high",70): return "Unordered ruler bonus range."
	return ""

static func participant(p: Variant) -> String:
	if not p is Dictionary or not p.get("active") is bool: return "Explicit political participation required."
	if not p.active and p.size()!=1: return "Inactive participation accepts only active=false."
	for field in p:
		var v: Variant = p[field]
		match field:
			"active","immune","news":
				if not v is bool: return "Expected political switch."
			"order":
				if not N.integer(v,-2147483648,2147483647): return "Expected signed political order."
			"bonus":
				if not N.integer(v,20,70): return "Invalid initial ruler bonus."
			"bank":
				if v not in BANKS: return "Unsupported shared ruler bank."
			"individual":
				if not v is String: return "Expected initial ruler key or empty."
			_: return "Unknown participant parameter."
	return ""

static func build(catalog, records: Dictionary, stock: bool) -> Array:
	var issues := []
	var excluded := {}
	for alias in EXCLUDED:
		if catalog.aliases.has(str(alias)): excluded[catalog.aliases[str(alias)]] = true
		elif stock: issues.append({"source":"packs/dfu","target":"faction:"+str(alias),"reason":"Missing excluded political identity."})
	var record: Dictionary = records.get(Borders.KEY,{}).get("value",{})
	var policy := STOCK.merged(record.get("simulation_v1",{}),true)
	for k in policy:
		if STOCK[k] is int: policy[k] = int(policy[k])
	var actors := {}
	var passive := {}
	var banks := {}
	var graph: Dictionary = catalog.politics.graph
	for id in graph:
		var v: Dictionary = records[id].value
		var m: Dictionary = v.data.metadata
		var p: Dictionary = v.get("politics_v1",{}).get("participant",{})
		var node: Dictionary = catalog.nodes[id]
		var active: bool = p.get("active",v.has("input") and node.type in [2,3,7] and not excluded.has(id))
		var power := int(m.get("power",1))
		if not active:
			if m.has("power"): passive[id] = clampi(power,0,100)
			continue
		var race := int(m.get("race",-1))
		var title := int(m.get("ruler",0))
		var flags := int(m.get("flags",0))
		if power<1 or power>100 or flags<0 or title<0 or title>12 or (race not in [-1,11,17,18,19] and (race<0 or race>=BANKS.size())):
			issues.append(catalog.issue(records,id,"data",id,"Invalid power, flags, race or ruler title."))
			continue
		if (node.type==7 or p.get("news",false)) and node.region=="":
			issues.append(catalog.issue(records,id,"fact_v1" if v.get("fact_v1",{}).has("region") else "data",id,"Participating province or public subject requires a region."))
		var children: Array = graph[id].children
		var individual: String = p.get("individual",children[0] if not children.is_empty() and catalog.nodes[children[0]].type==4 else "")
		if individual!="" and (not catalog.nodes.has(individual) or catalog.nodes[individual].type!=4 or not children.has(individual)):
			issues.append(catalog.issue(records,id,"politics_v1",individual,"Ruler must be an individual child."))
			continue
		for label in [id,individual]:
			if label=="": continue
			var text: String = catalog.nodes[label].name
			if text.strip_edges()=="" or text.length()>1024 or text.contains("\n") or text.contains("\r"):
				issues.append(catalog.issue(records,label,"data",id,"Expected single-line political name."))
		var bank: String = p.get("bank",BANKS[race] if race>=0 and race<8 else "Breton")
		banks[bank] = true
		var root: String = id
		while graph[root].parent!="": root = graph[root].parent
		actors[id] = {"power":power,"immune":p.get("immune",(flags&16)!=0),"flagged":(flags&1)!=0,
			"region":node.region if p.get("news",node.type==7) else "","individual":individual,
			"fixed":catalog.nodes[individual].name if individual!="" else "","name":node.name,
			"bank":bank,"title":title,"race":race,"bonus":int(p.get("bonus",0)),
			"order":int(p.get("order",0)),"root":root}
	var ids := actors.keys()
	ids.sort_custom(func(a,b): return actors[a].order<actors[b].order if actors[a].order!=actors[b].order else a<b)
	var identity := {}
	for id in ids:
		var row: Dictionary = actors[id].duplicate()
		row.erase("name")
		row.erase("fixed")
		identity[id] = [row,graph[id].parent,graph[id].province]
	catalog.politics.simulation = {"policy":policy,"actors":actors,"ids":ids,"passive":passive,"banks":banks.keys(),
		"signature":Digest.digest_plain([policy,identity,passive,catalog.borders.neighbors])}
	if issues.is_empty():
		var sim: Dictionary = catalog.politics.simulation
		issues.append_array(preload("res://scripts/fact/regional_policy.gd").build(catalog,records,sim,stock))
		sim.signature = Digest.digest_plain([sim.signature,sim.regional])
	return issues
