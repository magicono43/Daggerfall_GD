extends RefCounted
## Replaceable access and naming inputs for generated buildings. Seeded text
## expansion does not consume a gameplay RNG draw or a session identifier.
const Streets = preload("res://scripts/data/settlement_inputs.gd")
const Geo = Streets.Geo
const N = Streets.N
var rules: Dictionary
const RNG = preload("res://scripts/rule/classic_random.gd")
const Factions = preload("res://scripts/data/faction_quest_inputs.gd")
# Explicit DFU faction mappings. The province's region field is one-based.
const TEMPLES := {"21":82,"22":84,"24":88,"25":90,"26":92,"27":94,"29":98,"33":106,"35":36}
const PROVINCES := {0:508,1:505,5:200,9:199,11:591,16:502,17:201,18:202,19:203,20:204,21:205,22:206,23:207,26:358,59:196,60:235,61:236}
const TITLES := ["Lord","King","Queen","Duke","Duchess","Marquis","Marquise","Count","Countess","Baron","Baroness","Lord","Lady"]
const CASTLES := {"packs/classic#place-05362":"Castle Daggerfall","packs/classic#place-05938":"Castle Sentinel","packs/classic#place-08169":"Castle Wayrest"}
const FIXED := {1:"sale",3:"bank",4:"unnamed",11:"guild",14:"temple",15:"tavern",16:"palace",17:"unnamed",18:"unnamed",19:"unnamed",20:"unnamed",21:"unnamed",22:"unnamed",23:"unnamed",24:"unnamed",116:"unnamed",223:"unnamed",249:"unnamed",250:"unnamed"}
const SHOPS := [0,2,5,6,7,8,9,10,12,13]

func _init(value: Dictionary) -> void:
	rules = value

static func _words(v: Variant) -> bool:
	return v is Array and v.size() <= 256 and v.all(func(x: Variant): return x is String and not x.strip_edges().is_empty() and x.length() <= 80)

static func validate(v: Variant) -> String:
	if not v is Dictionary: return "Building rules required."
	if not Streets.exact(v,["types","provenance","prefix","tavern","bank","title","residence","redguard_regions","overrides"]+(["recipes"] if v.has("recipes") else [])):
		return "Complete classic building rules required."
	if not _words([v.bank,v.title,v.residence]) or not v.provenance is String or v.provenance.is_empty() or not _words(v.prefix) or v.prefix.is_empty() or not _words(v.tavern) or v.tavern.is_empty(): return "Expected classic building name lists."
	if not v.redguard_regions is Array or not v.redguard_regions.all(func(i): return N.integer(i,0,255)): return "Invalid regional name bank selection."
	if not v.types is Dictionary or not v.overrides is Dictionary: return "Expected building types and scoped changes."
	var recipes: Variant = v.get("recipes",{})
	if not recipes is Dictionary: return "Expected a building recipe dictionary."
	for field in recipes:
		if field not in ["temples","palaces","rulers","cultures","patterns"] or not recipes[field] is Dictionary:
			return "Unknown naming recipe group "+str(field)
		for key: String in recipes[field]:
			var value: Variant = recipes[field][key]
			match field:
				"temples":
					if not key.is_valid_int() or str(int(key)) != key or not N.integer(int(key),0,65535) or not N.integer(value,0,65535): return "Invalid temple faction mapping "+key
				"palaces","rulers":
					if not Geo.valid_ref(key) or not _words([value]) or value.contains("%"): return "Invalid fixed building name "+key
				"cultures":
					if not Geo.valid_ref(key) or value not in ["Breton","Redguard"]: return "Unknown name bank for "+key
				"patterns":
					if not v.types.has(key) or value not in ["shop","tavern","bank","temple","guild","palace","sale","unnamed","literal"]: return "Invalid building pattern "+key
	for word: String in v.tavern+v.prefix:
		if word.replace("%ef","").replace("%rt","").replace("%cn","").contains("%"): return "Unsupported building macro "+word
	for key: Variant in v.types:
		var row: Variant = v.types[key]
		if not key is String or not key.is_valid_int() or str(int(key)) != key or not N.integer(int(key),0,255) or not Streets.exact(row,["name","open","close","shop","permission","locked","suffix"]): return "Complete source building type required."
		if not _words([row.name]) or not _words(row.suffix) or not row.shop is bool or not row.permission is bool or not row.locked is bool or not N.integer(row.open,0,23) or not N.integer(row.close,int(row.open)+1,24): return "Invalid building hours, name or access."
		var pattern := pattern_for(v,int(key))
		if pattern.is_empty() or (pattern in ["shop","tavern"] and row.suffix.is_empty()) or row.suffix.any(func(x: String): return x.contains("%")): return "Invalid pattern or suffix bank for building type "+key
	for key: Variant in v.overrides:
		var fields: Variant = v.overrides[key]
		if not key is String or key.get_slice_count("/") != 3 or not Array(key.split("/")).all(Streets.D.stable_id) or not fields is Dictionary or fields.is_empty(): return "Use a scoped classic site, placement and building."
		for field: String in fields:
			if field == "name" and (fields.name == "" or _words([fields.name])): continue
			if field == "disclosures" and Geo.valid_disclosures(fields[field]): continue
			if field in ["locked","permission","enter","inspect"] and fields[field] is bool: continue
			if field in ["open","close"] and fields.has_all(["open","close"]) and N.integer(fields.open,0,23) and N.integer(fields.close,int(fields.open)+1,24): continue
			return "Invalid classic building override "+key+"/"+field
	return ""

static func pattern_for(v: Dictionary, kind: int) -> String:
	return v.get("recipes",{}).get("patterns",{}).get(str(kind),FIXED.get(kind,"shop" if kind in SHOPS else ""))

static func _unavailable(reason: String) -> Dictionary:
	return {"ok":false,"kind":"unavailable_name","reason":reason}

static func affiliation(registry: RefCounted, room: Variant, spec: Dictionary, raw: int) -> Dictionary:
	var context: Dictionary = spec.get("affiliation",{}).merged({"raw":raw,"region":room.region,"type":room.rule.type,"building":int(room.rule.faction)})
	return preload("res://scripts/fact/catalog.gd").read(registry,registry.content_ticket(),"affiliation",context)

static func _faction(registry: RefCounted, id: int) -> Dictionary:
	var target: Dictionary = registry.point_query(Factions.DOMAIN,{"mapping":"faction:"+str(id)})
	if not target.ok: return {}
	var read: Dictionary = registry.query(Factions.DOMAIN,target.reference.path,target.reference.id)
	if not read.ok or read.record.value.kind != "faction": return {}
	return read.record.value.data.metadata

static func _pick(rng: RefCounted, bank: Array) -> String:
	return bank[rng.raw().value % bank.size()]

## Only LOC assignment (or an isolated fixture preview) requests expansion.
## Neither streaming nor validating a saved building evaluates a name.
func candidate(registry: RefCounted, site: String, access: Dictionary) -> Dictionary:
	var kind := int(access.type)
	var pattern := pattern_for(rules,kind)
	var row: Dictionary = rules.types.get(str(kind),{})
	if pattern.is_empty() or (row.is_empty() and pattern != "unnamed"): return _unavailable("Unknown building pattern "+str(kind))
	var read: Dictionary = registry.query(Geo.DOMAIN,site.get_slice("#",0),site.get_slice("#",1))
	if not read.ok or read.record.value.kind != "location": return _unavailable("Missing building site "+site)
	var data: Dictionary = read.record.value.data
	var region: String = data.region
	var region_read: Dictionary = registry.query(Geo.DOMAIN,region.get_slice("#",0),region.get_slice("#",1))
	if not region_read.ok or region_read.record.value.kind != "region": return _unavailable("Missing region "+region)
	var region_id := int(region_read.record.value.get("input",{}).get("region",-1))
	var recipes: Dictionary = rules.get("recipes",{})
	var culture: String = recipes.get("cultures",{}).get(region,"")
	if culture.is_empty() and region_id >= 0:
		culture = "Redguard" if rules.redguard_regions.any(func(i): return int(i)==region_id) else "Breton"
	var seed := int(access.name_seed)
	var rng := RNG.from_signed(seed) if seed < 0 else RNG.create(seed)
	if rng == null: return _unavailable("Invalid building seed")
	var result := {"ok":true,"pattern":pattern,"region":region,"culture":culture,"ruler":"","proprietor":"",
		"prefix":"","suffix":"","city":data.name,"draws":0,"generator":RNG.VERSION,"seed":seed & 0xffffffff,
		"type":kind,"faction":int(access.faction),"name":""}
	match pattern:
		"shop","tavern":
			result.suffix = _pick(rng,row.suffix)
			result.prefix = _pick(rng,rules.tavern if pattern == "tavern" else rules.prefix)
		"bank":
			result.prefix = rules.bank
			result.suffix = region_read.record.value.data.name
		"literal": result.prefix = row.name
		"palace": result.prefix = recipes.get("palaces",{}).get(site,CASTLES.get(site,row.name))
		"guild","temple":
			var id := int(access.faction)
			if pattern == "temple":
				var key := str(id)
				id = int(recipes.get("temples",{}).get(key,TEMPLES.get(key,-1)))
			var faction := _faction(registry,id)
			if faction.is_empty(): return _unavailable("Missing display faction %d for %s" % [id,site])
			result.prefix = faction.name
	if result.prefix.contains("%ef"):
		var banks: Dictionary = registry.point_query("char.biography",{"op":"banks","ids":[culture]})
		if not banks.ok or culture.is_empty(): return _unavailable("Missing proprietor culture for "+region)
		rng.raw()
		result.proprietor = preload("res://scripts/data/name_banks.gd").compose(rng,culture,banks.banks[culture],0,"proprietor")
	if result.prefix.contains("%rt"):
		result.ruler = recipes.get("rulers",{}).get(region,"")
		if result.ruler.is_empty():
			var province := _faction(registry,region_id+176 if region_id in range(32,59) else PROVINCES.get(region_id,-1))
			var title := int(province.get("ruler",0))
			if int(province.get("region",-1)) != region_id+1 or title < 0 or title >= TITLES.size(): return _unavailable("Missing province for "+region)
			result.ruler = TITLES[title]
	result.draws = rng.raw_count
	result.name = render(result,{})
	if result.name.length() > 256: return _unavailable("Expanded building name exceeds the native limit.")
	return result

static func render(assignment: Dictionary, words: Dictionary) -> String:
	if assignment.pattern in ["authored","unnamed","sale"]: return assignment.name
	var prefix: String = words.get(assignment.prefix,assignment.prefix)
	var suffix: String = words.get(assignment.suffix,assignment.suffix)
	# Translations address retained strings, never positions in today's banks.
	for macro in ["%ef","%cn","%rt"]:
		if prefix.count(macro) != assignment.prefix.count(macro): prefix = assignment.prefix
	prefix = prefix.replace("%rt",words.get(assignment.ruler,assignment.ruler)).replace("%ef",assignment.proprietor).replace("%cn",words.get(assignment.city,assignment.city))
	return prefix if suffix.is_empty() else prefix+" "+suffix

func resolve(_registry: RefCounted, area: Dictionary, placement: String, id: String, m: Dictionary) -> Dictionary:
	var kind := int(m.building_type)
	var quality := int(m.quality)
	var row: Dictionary = rules.types.get(str(kind),{"name":rules.residence,"shop":false,"permission":false,"locked":false,"open":0,"close":24,"suffix":[]})
	var key: String = area.site.get_slice("#",1)+"/"+placement+"/"+id
	var override: Dictionary = rules.overrides.get(key,{})

	var text := 270 if quality <= 3 else (269 if quality <= 7 else (268 if quality <= 13 else (267 if quality <= 17 else 266)))
	var policy := {"placement":placement,"building":id,"inspect":override.get("inspect",true),"enter":override.get("enter",true),
		"name":override.get("name",""),"derive":not override.has("name"),"access":{"type":kind,"name_seed":int(m.name_seed),"quality":quality,"faction":int(m.faction_id),
		"open":override.get("open",row.open),"close":override.get("close",row.close),"permission":override.get("permission",row.permission and (kind != 18 or m.faction_id == 0)),
		"locked":override.get("locked",row.locked),"closures":["suns-rest"] if row.shop else [],"quality_text":text if row.shop else 0}}
	if override.has("disclosures"): policy.disclosures = override.disclosures
	return policy
