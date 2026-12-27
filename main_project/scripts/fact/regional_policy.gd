extends RefCounted
## Final-winner joins, independent of faction iteration and press visibility.
const Market = preload("res://scripts/econ/market.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
const Borders = preload("res://scripts/world/province_borders.gd")
const KEY = Borders.KEY
const KINDS := ["famine","plague","persecution","crime","burnings"]
const LONG := ["beginning","ongoing","ending"]
const ORIGIN := "packs/classic#region-"
# Geography keys (already zero based), province, temple, selected coven.
const STOCK := [
	[0,508,106,0],[1,505,82,421],[5,200,98,0],[9,199,92,0],[11,591,106,430],
	[16,502,36,424],[17,201,36,423],[18,202,84,419],[19,203,88,0],[20,204,82,0],
	[21,205,88,0],[22,206,98,0],[23,207,92,0],[26,358,82,0],[32,208,88,429],
	[33,209,94,422],[34,210,36,432],[35,211,94,0],[36,212,106,0],[37,213,84,0],
	[38,214,106,0],[39,215,106,0],[40,216,88,425],[41,217,98,0],[42,218,82,0],
	[43,219,98,0],[44,220,84,0],[45,221,94,0],[46,222,36,0],[47,223,88,0],
	[48,224,94,426],[49,225,36,0],[50,226,98,0],[51,227,84,431],[52,228,106,0],
	[53,229,88,0],[54,230,106,0],[55,231,88,420],[56,232,92,0],[57,233,84,0],
	[58,234,98,0],[59,196,88,0],[60,235,82,0],[61,236,94,0]]
const EXCLUDED := [2,3,4,6,7,8,10,12,13,14,15,24,25,27,28,29,30,31]
const ROLES := {"merchant":510,"thieves":42,"brotherhood":108}
const FEEDBACK := {"threshold":3,"high":1,"low":-1,"famine":-1,"war":1,"thieves":1,"brotherhood":1}
const BASE := {"enabled":true,"public":true,"audience":[],"phases":false,"variant":0}
const PARAMS := {
	"famine":{"start":2,"guard":true,"recovery":-1},
	"plague":{"start":2,"guard":true,"recovery":-1,"province":-1,"temple":-1},
	"persecution":{"chance":-1,"limit":2,"temple":-1},
	"crime":{"chance":-1,"province":-1},
	"burnings":{"chance":-1,"coven":-1}}
const ORDER := ["diplomacy","conditions","market"]

static func phases(kind: String) -> Array:
	return LONG if kind in ["famine","plague"] else ["active"]

static func subject(row: Dictionary, kind: String) -> String:
	return row.temple if kind=="persecution" else row.coven if kind=="burnings" else ""

static func eligible(row: Dictionary, kind: String) -> bool:
	return kind in KINDS and row.rules[kind].enabled and (kind!="burnings" or row.coven!="")

static func valid_filter(areas: Dictionary, area: String, kind: String, phase: String, target: String) -> bool:
	if not areas.has(area) or not eligible(areas[area],kind): return false
	return (phase=="inactive" or phase in phases(kind)) and target==subject(areas[area],kind)

static func invalid(spec: Variant) -> String:
	if not spec is Dictionary: return "Expected regional_v1 object."
	for k in spec:
		match k:
			"prices":
				if Market.resolve(spec[k]).is_empty(): return "Invalid regional price parameters."
			"after":
				if spec[k]!=ORDER: return "Require diplomacy, conditions, market in order."
			"feedback","roles","areas":
				if not spec[k] is Dictionary: return "Invalid regional "+k
			"closures","price_news":
				if not spec[k] is Array: return "Expected regional list for "+k
			_: return "Unknown regional parameter "+k
	for k in spec.get("roles",{}):
		if not ROLES.has(k) or not spec.roles[k] is String: return "Invalid role "+k
	for k in spec.get("feedback",{}):
		if not FEEDBACK.has(k) or not N.integer(spec.feedback[k],1 if k=="threshold" else -100,1000000 if k=="threshold" else 100): return "Invalid feedback "+k
	for area in spec.get("areas",{}):
		var row: Variant = spec.areas[area]
		if not Borders.Geo.valid_ref(area) or not row is Dictionary: return "Invalid regional mapping "+area
		for k in row:
			if k in ["province","temple","coven"]:
				if not row[k] is String: return "Expected faction key for "+k
				continue
			if k not in KINDS or not row[k] is Dictionary: return "Invalid condition "+k
			for field in row[k]:
				var v: Variant = row[k][field]
				if not BASE.has(field) and not PARAMS[k].has(field): return "Unknown "+k+" parameter "+field
				match field:
					"audience":
						if not v is Array: return "Expected audience list."
					"enabled","public","phases","guard":
						if not v is bool: return "Expected switch "+field
					_:
						var lo := 0 if field in ["start","variant","limit"] else -1 if field in ["chance","recovery"] else -100
						if not N.integer(v,lo,255 if field=="variant" else 100): return "Invalid "+k+" "+field
	return ""

static func issue(c, records: Dictionary, target: String, why: String) -> Dictionary:
	return c.issue(records,KEY,"regional_v1",target,why)

static func build(c, records: Dictionary, sim: Dictionary, stock: bool) -> Array:
	var result := {"areas":{},"ids":[],"passive":[],"roles":{},"excluded":{},"geography":{},"feedback":FEEDBACK.duplicate(),"closures":{}}
	sim.regional = result
	if not stock or not records.has(KEY): return []
	var spec: Dictionary = records[KEY].value.get("regional_v1",{})
	sim.price_source = records[KEY].fields.get("regional_v1",{}).get("provider","@builtin") if spec.has("prices") else "@builtin"
	result.prices = Market.resolve(spec.get("prices",{}))
	if result.prices.is_empty(): return [issue(c,records,KEY,"Invalid pricing policy.")]
	for i in EXCLUDED: result.excluded[ORIGIN+"%02d"%i] = true
	for k in spec.get("feedback",{}): result.feedback[k] = int(spec.feedback[k])
	for k in ROLES:
		var id: String = spec.get("roles",{}).get(k,c.aliases.get(str(ROLES[k]),""))
		if not sim.actors.has(id) or result.roles.values().has(id): return [issue(c,records,id,"Missing or duplicate regional role "+k)]
		result.roles[k] = id
	for entry in STOCK:
		var row := {}
		for i in 3:
			var n: int = entry[i+1]
			row[["province","temple","coven"][i]] = c.aliases.get(str(n),"missing:"+str(n)) if n else ""
		result.areas[ORIGIN+"%02d"%entry[0]] = row
	for area in spec.get("areas",{}):
		var patch: Dictionary = spec.areas[area]
		if not result.areas.has(area) and not patch.has_all(["province","temple","coven"]):
			return [issue(c,records,area,"Explicit regional power and subjects required.")]
		result.areas[area] = result.areas.get(area,{}).merged(patch,true)
		result.excluded.erase(area)
	result.ids = result.areas.keys()
	result.ids.sort()
	for area in result.ids:
		var row: Dictionary = result.areas[area]
		for k in ["province","temple","coven"]:
			var id: String = row[k]
			if k=="coven" and id=="": continue
			var node: Dictionary = c.nodes.get(id,{})
			var valid: bool = node.get("type")=={"province":7,"temple":9,"coven":8}[k]
			# Mara is a group (type 2) in the pinned faction file.
			if k=="temple" and id==c.aliases.get("88") and node.get("type")==2: valid = true
			valid = valid and (k=="temple" or node.region==area)
			valid = valid and (sim.actors.has(id) if k=="province" else sim.passive.get(id,0)>0 or sim.actors.has(id))
			if not valid:
				if not spec.get("areas",{}).get(area,{}).has(k) and not node.is_empty():
					var field := "fact_v1" if records[id].value.get("fact_v1",{}).has("region") and node.region!=area else "politics_v1" if k=="province" and not sim.actors.has(id) else "data"
					return [c.issue(records,id,field,area,"Incompatible regional "+k)]
				return [issue(c,records,id,"Unresolved "+area+" "+k)]
			if sim.passive.has(id) and not result.passive.has(id): result.passive.append(id)
		row.rules = {}
		for kind in KINDS:
			var rule := BASE.merged(PARAMS[kind]).merged(row.get(kind,{}),true)
			row.erase(kind)
			for key in rule:
				if rule[key] is float: rule[key] = int(rule[key])
			var seen := {}
			for target in rule.audience:
				if not target is String or not result.areas.has(target) or seen.has(target): return [issue(c,records,str(target),"Invalid or duplicate audience for "+area)]
				seen[target] = true
			row.rules[kind] = rule
	for id in sim.ids:
		var node: Dictionary = c.nodes[id]
		if node.type!=7: continue
		if not result.areas.has(node.region): return [issue(c,records,node.region,"Missing mapping for "+id)]
		result.geography[id] = node.region
	if spec.has("price_news"):
		result.price_news = {}
		for area in spec.price_news:
			if not area is String or not result.areas.has(area) or result.price_news.has(area):
				return [issue(c,records,str(area),"Invalid or duplicate price news region.")]
			result.price_news[area] = true
	for gate in spec.get("closures",[]):
		if not gate is Dictionary or gate.size()!=4 or not gate.has_all(["region","service","kind","phase"]): return [issue(c,records,str(gate),"Expected scoped service closure.")]
		var row: Dictionary = result.areas.get(gate.region,{})
		if row.is_empty() or gate.service not in ["train","inn","bank","sell","sell-repair"] or not gate.kind is String or not eligible(row,gate.kind) or gate.phase not in phases(gate.kind):
			return [issue(c,records,str(gate),"Invalid closure reference or phase.")]
		if not result.closures.has(gate.region): result.closures[gate.region] = {}
		var by_service: Dictionary = result.closures[gate.region]
		if not by_service.has(gate.service): by_service[gate.service] = []
		if by_service[gate.service].has(gate): return [issue(c,records,str(gate),"Duplicate closure.")]
		by_service[gate.service].append(gate)
	return []
