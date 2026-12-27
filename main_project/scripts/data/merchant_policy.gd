extends RefCounted
## Published with item.loot. Building keys select profiles independently
## of the groups a shop accepts. Repetition in a household row is weight.
const N = preload("res://scripts/data/actor_input_formats.gd")
const Paths = preload("res://scripts/mod/package_library.gd")
const SOURCE := "stock-sources"

static func groups(a: Variant, unique := true) -> bool:
	if not a is Array: return false
	var seen := {}
	for group in a:
		if not N.integer(group,0,255) or (unique and seen.has(int(group))): return false
		seen[int(group)] = true
	return true

static func ids(a: Variant) -> bool:
	return a is Array and a.all(func(id): return Paths.valid_id(id)) and a.size()<=1024

# A wagon choice names an existing provider context. It grants no access.
const EXCHANGE := {"forms":["coin","letter"],"funding":"carried","delivery":"carried",
	"sale_source":"carried","payout":"auto","proceeds":"carried","split":0,"practice_divisor":0}

static func exchange(v: Variant) -> Dictionary:
	if not v is Dictionary: return {}
	var p := EXCHANGE.merged(v,true)
	if p.size()!=EXCHANGE.size() or not p.forms is Array or p.forms not in [["coin"],["letter"],["coin","letter"]]: return {}
	for name in ["funding","delivery","sale_source","proceeds"]:
		if p[name]!="carried" and (not p[name] is String or not p[name].begins_with("wagon-") or not Paths.valid_id(p[name])): return {}
	if p.payout not in ["auto","coin","letter","manual","split"] or not N.integer(p.split,0,99) or (p.payout=="split")!=(p.split>0): return {}
	if not N.integer(p.practice_divisor,0,1000000000): return {}
	p.split = int(p.split)
	p.practice_divisor = int(p.practice_divisor)
	return p

static func reason(id: String, v: Dictionary) -> String:
	if id!=SOURCE:
		if exchange(v.get("exchange",{})).is_empty(): return "Invalid exchange choices "+id
		if v.size()!=11+int(v.has("exchange")) or not groups(v.get("accept")) or not ids(v.get("guaranteed")) or not v.get("pairs") is Array or not N.integer(v.get("recipe"),0,100) or not N.integer(v.get("days"),1,36500) or not v.get("require_staff") is bool or not v.get("combined") is bool: return "Invalid merchant profile "+id
		for pair in v.pairs:
			if not pair is Array or pair.size()!=2 or not N.integer(pair[0],0,255) or not N.integer(pair[1],0,100): return "Expected group and chance modifier in "+id
		var sold: Variant = v.get("sold")
		if sold=={"mode":"retire"}: return ""
		if not sold is Dictionary or (not v.accept.is_empty() and not sold.has("fixture")) or sold.size()!=7+int(sold.has("fixture")) or (sold.has("fixture") and not Paths.valid_id(sold.fixture)) or sold.get("mode")!="buyback" or sold.get("owner")!="establishment" or sold.get("buyer")!="seller" or not ids(sold.get("goods")) or sold.goods.is_empty() or not N.integer(sold.get("days"),1,36500) or sold.get("expiry")!="retire" or sold.get("terms")!="rule-021": return "Incomplete merchant disposition "+id
		return ""
	if preload("res://scripts/rule/trade_price.gd").resolve(v.get("pricing",{})).is_empty(): return "Invalid price stages."
	if v.size()!=17+int(v.has("pricing")) or not ids(v.get("unstocked_transport")) or not v.get("types") is Dictionary or not v.get("groups") is Dictionary or not v.get("bands") is Array or v.bands.size()!=5: return "Expected shop bindings, groups and five furniture bands."
	if not v.types.has_all(["0","2","5","6","7","8","9","12","13"]): return "Missing shop binding."
	for field in ["types","groups","souls"]:
		if not v.get(field) is Dictionary or v[field].is_empty(): return "Missing stock inputs "+field
		for key: String in v[field]:
			if not key.is_valid_int() or str(int(key))!=key or not N.integer(int(key),0,255): return "Ambiguous stock key "+key
			var entry: Variant = v[field][key]
			if field=="groups" and not ids(entry): return "Invalid construction group "+key
			if field=="types" and (not Paths.valid_id(entry) or entry==SOURCE): return "Invalid merchant binding."
			if field=="souls" and not N.integer(entry,0,1000000): return "Invalid soul points."
	for band in v.bands:
		if not band is Array or band.size()!=21: return "Expected 21 household rows."
		for row in band:
			if not groups(row,false) or row.is_empty(): return "Missing weighted household choices."
	for field in ["magic","recipes","spellbook","trap"]:
		if not Paths.valid_id(v.get(field)): return "Missing "+field
	if not N.integer(v.get("guild_days"),1,36500) or not N.integer(v.get("house_days"),1,36500) or not N.integer(v.get("filled"),0,100) or not N.integer(v.get("trap_value"),0,1000000000): return "Invalid stock interval or trap distribution."
	if not v.get("oil") is Array or v.oil.size()!=2 or not N.integer(v.oil[0],1,2147483647) or not N.integer(v.oil[1],v.oil[0],2147483647): return "Invalid oil distribution."
	return ""

static func issues(records: Dictionary, construction: Dictionary, structural: Dictionary, issue: Callable, generation: Callable) -> Array:
	var root: Dictionary = records.get(SOURCE,{})
	if root.get("value",{}).get("kind")!="merchant": return [issue.call(root,"kind",SOURCE,"Missing merchant sources.")]
	var v: Dictionary = root.value
	var result := []
	var excluded := {}
	for id in v.unstocked_transport:
		var base: Dictionary = structural.get(id,{}).get("value",{})
		if excluded.has(id) or id in v.groups.get("23",[]) or base.get("kind")!="item" or not base.mappings.any(func(m):return m.begins_with("group:23:")):
			result.append(issue.call(root,"unstocked_transport",id,"Invalid excluded transport "+id))
		excluded[id] = true
	for id: String in v.types.values():
		if records.get(id,{}).get("value",{}).get("kind")!="merchant": result.append(issue.call(root,"types",id,"Missing merchant profile "+id))
	for field in ["magic","recipes"]:
		var pool: Dictionary = records.get(v[field],{}).get("value",{})
		if pool.get("provider")!=("item.magic-v1" if field=="magic" else "item.generated-v1"): result.append(issue.call(root,field,v[field],"Wrong merchandise pool "+field))
		elif field=="recipes":
			for id: String in pool.candidates:
				if construction.get(id,{}).get("value",{}).get("type")!="recipe": result.append(issue.call(records[v[field]],"candidates",id,"Recipe required."))
	for field in ["spellbook","trap"]:
		if construction.get(v[field],{}).get("value",{}).get("kind")!=("spellbook" if field=="spellbook" else "utility-supply"): result.append(issue.call(root,field,v[field],"Wrong supply "+field))
	for band in v.bands:
		for choices in band:
			for group in choices:
				if int(group)!=4 and (v.groups.get(str(int(group)),[]).is_empty() or (int(group) in [6,12] and (v.groups.get("6",[]).is_empty() or v.groups.get("12",[]).is_empty()))): result.append(issue.call(root,"bands",str(group),"Missing household group."))
	for group in v.groups:
		for id: String in v.groups[group]:
			var t: Dictionary = construction.get(id,{})
			if t.get("value",{}).get("kind")!="template":
				result.append(issue.call(root,"groups",id,"Missing merchandise template "+id))
			elif construction.has("policy"):
				var problem: Dictionary = generation.call(t,construction.policy)
				if not problem.is_empty(): result.append(problem)
	for id in records:
		var row: Dictionary = records[id]
		if id==SOURCE or row.value.kind!="merchant": continue
		for group in row.value.accept:
			if not v.groups.has(str(int(group))): result.append(issue.call(row,"accept",str(group),"Unresolved buyer group."))
		for pair in row.value.pairs:
			if not v.groups.has(str(int(pair[0]))) or (pair[0]==7 and v.groups["7"].is_empty()): result.append(issue.call(row,"pairs",str(pair[0]),"Unresolved shelf group."))
		for field in ["guaranteed","sold"]:
			for item in (row.value.guaranteed if field=="guaranteed" else row.value.sold.get("goods",[])):
				if construction.get(item,{}).get("value",{}).get("kind")!="template":
					result.append(issue.call(row,field,item,"Missing merchant goods "+item))
				elif field=="guaranteed" and construction.has("policy"):
					var problem: Dictionary = generation.call(construction[item],construction.policy)
					if not problem.is_empty(): result.append(problem)
	return result
