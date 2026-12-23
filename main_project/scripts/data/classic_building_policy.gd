extends RefCounted
## Replaceable access and naming inputs for generated buildings. Seeded text
## expansion does not consume a gameplay RNG draw or a session identifier.
const Streets = preload("res://scripts/data/settlement_inputs.gd")
const Geo = Streets.Geo
const N = Streets.N
var rules: Dictionary
var _names := {}
var _regions := {}

func _init(value: Dictionary) -> void:
	rules = value

static func _words(v: Variant) -> bool:
	return v is Array and v.size() <= 256 and v.all(func(x: Variant): return x is String and not x.strip_edges().is_empty() and x.length() <= 80)

static func validate(v: Variant) -> String:
	if not Streets.exact(v,["types","provenance","prefix","tavern","bank","title","residence","redguard_regions","overrides"]):
		return "Complete classic building rules required."
	if not _words([v.bank,v.title,v.residence]) or not v.provenance is String or v.provenance.is_empty() or not _words(v.prefix) or v.prefix.is_empty() or not _words(v.tavern) or v.tavern.is_empty(): return "Expected classic building name lists."
	if not v.redguard_regions is Array or not v.redguard_regions.all(func(i): return N.integer(i,0,255)): return "Invalid regional name bank selection."
	if not v.types is Dictionary or not v.overrides is Dictionary: return "Expected building types and scoped changes."
	for key: Variant in v.types:
		var row: Variant = v.types[key]
		if not key is String or not key.is_valid_int() or str(int(key)) != key or not N.integer(int(key),0,255) or not Streets.exact(row,["name","open","close","shop","permission","locked","suffix"]): return "Complete source building type required."
		if not _words([row.name]) or not _words(row.suffix) or not row.shop is bool or not row.permission is bool or not row.locked is bool or not N.integer(row.open,0,23) or not N.integer(row.close,int(row.open)+1,24): return "Invalid building hours, name or access."
	for key: Variant in v.overrides:
		var fields: Variant = v.overrides[key]
		if not key is String or key.get_slice_count("/") != 3 or not Array(key.split("/")).all(Streets.D.stable_id) or not fields is Dictionary or fields.is_empty(): return "Use a scoped classic site, placement and building."
		for field: String in fields:
			if field == "name" and _words([fields.name]): continue
			if field in ["locked","permission","enter","inspect"] and fields[field] is bool: continue
			if field in ["open","close"] and fields.has_all(["open","close"]) and N.integer(fields.open,0,23) and N.integer(fields.close,int(fields.open)+1,24): continue
			return "Invalid classic building override "+key+"/"+field
	return ""

static func _next(seed: int) -> int:
	return (1103515245*seed+12345)&0xffffffff

static func _pick(seed: int, words: Array) -> String:
	return words[((seed>>16)&32767)%words.size()]

func _label(registry: RefCounted, area: Dictionary, kind: int, row: Dictionary, seed: int) -> String:
	if kind == 3:
		if not _regions.has(area.region):
			var region: Dictionary = registry.query(Geo.DOMAIN,area.region.get_slice("#",0),area.region.get_slice("#",1))
			if not region.ok: return row.name
			_regions[area.region] = region.record.value.data.name
		return rules.bank+" "+_regions[area.region]
	if row.suffix.is_empty(): return row.name
	seed = _next(seed)
	var suffix := _pick(seed,row.suffix)
	seed = _next(seed)
	var prefix := _pick(seed,rules.tavern if kind == 15 else rules.prefix)
	if prefix.contains("%cn"):
		var site: Dictionary = registry.query(Geo.DOMAIN,area.site.get_slice("#",0),area.site.get_slice("#",1))
		if not site.ok: return row.name
		prefix = prefix.replace("%cn",site.record.value.data.name)
	if prefix.contains("%ef"):
		if _names.is_empty():
			var read: Dictionary = registry.query("char.biography","policy","stock")
			if not read.ok: return row.name
			_names = read.record.value.name_banks
		var region_id := int(area.region.get_slice("#",1).trim_prefix("region-"))
		var redguard: bool = rules.redguard_regions.any(func(region): return int(region) == region_id)
		var bank: Array = _names.get("Redguard" if redguard else "Breton",[])
		if bank.is_empty(): return row.name
		seed = _next(seed) # Classic macro expansion consumes one draw.
		var first := ""
		for part in (3 if redguard else 2):
			seed = _next(seed)
			first += _pick(seed,bank[part])
		if redguard:
			seed = _next(seed)
			if ((seed>>16)&32767)%100 < 75: first += _pick(_next(seed),bank[3])
		prefix = prefix.replace("%ef",first)
	return prefix.replace("%rt",rules.title)+" "+suffix

func resolve(registry: RefCounted, area: Dictionary, placement: String, id: String, m: Dictionary) -> Dictionary:
	var kind := int(m.building_type)
	var quality := int(m.quality)
	var row: Dictionary = rules.types.get(str(kind),{"name":rules.residence,"shop":false,"permission":false,"locked":false,"open":0,"close":24,"suffix":[]})
	var key: String = area.site.get_slice("#",1)+"/"+placement+"/"+id
	var override: Dictionary = rules.overrides.get(key,{})
	var label := _label(registry,area,kind,row,int(m.name_seed))
	var text := 270 if quality <= 3 else (269 if quality <= 7 else (268 if quality <= 13 else (267 if quality <= 17 else 266)))
	return {"placement":placement,"building":id,"inspect":override.get("inspect",true),"enter":override.get("enter",true),
		"name":override.get("name",label),"access":{"type":kind,"name_seed":int(m.name_seed),"quality":quality,"faction":int(m.faction_id),
		"open":override.get("open",row.open),"close":override.get("close",row.close),"permission":override.get("permission",row.permission and (kind != 18 or m.faction_id == 0)),
		"locked":override.get("locked",row.locked),"closures":["suns-rest"] if row.shop else [],"quality_text":text if row.shop else 0}}
