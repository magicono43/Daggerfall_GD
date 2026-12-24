extends RefCounted
## LOC owns assignment. WORLD carries this keyed collection in the existing
## character knowledge payload, including when its last mark was withdrawn.
const Policy = preload("res://scripts/data/classic_building_policy.gd")
const VERSION := "placed-name-v1"

static func literal(text: String) -> Dictionary:
	return {"pattern":"authored","name":text}

static func record(binding: Dictionary, key: Array, value: Dictionary) -> Dictionary:
	return {"schema":VERSION,"key":key.duplicate(),"host":binding.host,"identity":binding.identity,
		"layout":binding.layout,"value":value}

static func assign(registry: RefCounted, facts: Dictionary, binding: Dictionary, key: Array) -> Dictionary:
	var id := JSON.stringify(key)
	if facts.assignments.has(id): return {"ok":true}
	var p: Dictionary = binding.policy
	var value := {}
	if p.get("derive",false) or p.name is Dictionary:
		value = registry.point_query("world.arrivals",{"op":"building-name","host":binding.host,"site":key[0],"access":p.access})
		if not value.ok: return value
		value.erase("ok")
	else: value = literal(p.name)
	facts.assignments[id] = record(binding,key,value)
	return {"ok":true}

static func valid(row: Variant, binding: Dictionary) -> bool:
	if not Policy.Streets.exact(row,["schema","key","host","identity","layout","value"]) or row.schema != VERSION: return false
	if not binding.is_empty() and (row.identity != binding.identity or row.layout != binding.layout or row.host != binding.host): return false
	var v: Variant = row.value
	if not v is Dictionary or not v.get("name") is String or v.name.length() > 256: return false
	if v.get("pattern") == "authored": return v == literal(v.name)
	if not Policy.Streets.exact(v,["pattern","region","culture","ruler","proprietor","prefix","suffix","city","draws","generator","seed","type","faction","name"]): return false
	if v.generator != Policy.RNG.VERSION or v.pattern not in ["unnamed","sale","shop","tavern","bank","guild","temple","palace","literal"] or not preload("res://scripts/data/geography_inputs.gd").valid_ref(v.region): return false
	if not binding.is_empty() and v.region != binding.region: return false
	for field in ["prefix","suffix","city","ruler","proprietor"]:
		if not v[field] is String or v[field].length() > 256: return false
	if not Policy.N.integer(v.seed,0,4294967295) or not Policy.N.integer(v.type,0,255) or not Policy.N.integer(v.faction,0,65535) or not Policy.N.integer(v.draws,0,8): return false
	if not binding.is_empty():
		var access: Dictionary = binding.policy.get("access",{})
		if v.type != access.get("type") or v.faction != access.get("faction") or v.seed != access.get("name_seed"): return false
	if v.culture not in ["","Breton","Redguard"] or v.prefix.contains("%ef") == v.proprietor.is_empty() or v.prefix.contains("%rt") == v.ruler.is_empty(): return false
	if v.pattern in ["unnamed","sale"]: return v.name.is_empty() and v.prefix.is_empty() and v.suffix.is_empty() and v.draws==0
	if v.prefix.is_empty() or v.name != Policy.render(v,{}): return false
	if v.pattern in ["shop","tavern"]:
		if v.suffix.is_empty(): return false
		if v.proprietor.is_empty(): return v.draws==2
		return (v.culture=="Breton" and v.draws==5) or (v.culture=="Redguard" and v.draws in [7,8])
	return v.draws==0 and (v.pattern=="bank") != v.suffix.is_empty()
