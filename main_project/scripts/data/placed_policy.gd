extends RefCounted
## Resolved against one exterior publication. Only explicit overrides are indexed.
## A room address never includes the entrance, parent dungeon or visit counter.
const Names = preload("res://scripts/data/name_banks.gd")
const Civil = preload("res://scripts/data/civilian_policy.gd")
const Streets = Civil.Streets
const N = Civil.N
const Geo = Civil.Geo
const ID = Streets.D
const Rules = preload("res://scripts/data/classic_building_policy.gd")
const Random = preload("res://scripts/rule/classic_random.gd")
const VERSION := "rmb-person-v1"
const CAPABILITIES := ["sell","sell-repair","bank","inn","guild","train","dialogue"]
const FLAGS := ["ownership","faction","quest","permission"]
const PARTS := ["slots","regions","banks","merchants","fixtures","furniture"]
const LOOK := ["name","bank","art","dialogue","faction","affiliation","castle","child"]
var furniture := {}
var rooms := {}
var settings: Dictionary

func _init(policy: Dictionary) -> void:
	settings = policy.duplicate()
	# JSON numbers are floats. Array membership requires the same Variant
	# type as the integral faction IDs decoded from RMB records.
	settings.guilds = policy.get("guilds",[]).map(func(id):return int(id))
	settings.furniture = preload("res://scripts/char/creation_values.gd").exact_numbers(policy.get("furniture",{}))
	for id: String in policy.get("fixtures",{}):
		var f: Dictionary = policy.fixtures[id]
		var key := address(f.room)
		if not furniture.has(key): furniture[key] = {}
		furniture[key][f.record] = f.merged({"id":id})
	for id: String in policy.get("slots",{}):
		var slot: Dictionary = policy.slots[id]
		var key := address(slot.room)
		if not rooms.has(key): rooms[key] = {}
		rooms[key][slot.record if not slot.get("extra",false) else id] = slot.merged({"id":id})

# Keep the occurrence key stable. A different block or pinned payload at
# that address must pass an explicit compatibility decision before restore.
static func source(block: Dictionary) -> String:
	return block.block+"|"+block.payload+"|"

static func address(room: Array) -> String:
	return "|".join(room)

## Include the instance even when two interiors use one block payload.
## Entrances, actor slots, art, poses and visits never enter the key.
static func fixture_id(room: Array, local: String) -> String:
	return address(room)+"|"+local

static func room_key(v: Variant) -> bool:
	return v is Array and v.size()==5 and Geo.valid_ref(v[0]) and Geo.valid_ref(v[1]) and ID.stable_id(v[2]) and ID.stable_id(v[3]) and ID.stable_id(v[4])

static func patch(base: Dictionary, delta: Dictionary, paths: Array) -> Dictionary:
	var result := base.merged(delta,true)
	for group: String in delta:
		if group not in PARTS or not delta[group] is Dictionary:
			paths.append("placed."+group)
			continue
		var previous: Dictionary = base.get(group,{})
		result[group] = previous.merged(delta[group],true)
		for key: String in delta[group]:
			var path := "placed."+group+"."+key
			var value: Variant = delta[group][key]
			if group not in ["slots","fixtures"] or not value is Dictionary:
				paths.append(path)
				continue
			var prior: Dictionary = previous.get(key,{})
			if group=="fixtures" and value.has("role") and value.role!=prior.get("role"):
				prior = prior.duplicate()
				for field in ["stock","members","work","container"]:
					if prior.erase(field): paths.append(path+"."+field)
			result[group][key] = prior.merged(value,true)
			for field: String in value: paths.append(path+"."+field)
	return result

static func art(v: Variant) -> bool:
	if v is Array: return v.size()==2 and N.integer(v[0],0,511) and N.integer(v[1],0,127) and int(v[0])!=199
	return Streets.exact(v,["provider","key","type"]) and v.type=="image" and ID.stable_id(v.provider) and ID.stable_id(v.key)

static func _look(v: Dictionary) -> bool:
	if v.has("name") and (not v.name is String or v.name.strip_edges().is_empty() or v.name.length()>256 or v.name.contains("\n") or v.name.contains("\r")): return false
	if v.has("bank") and (not v.bank is String or (not v.bank in Civil.PEOPLE and not Civil.bank_id(v.bank))): return false
	if v.has("faction") and not N.integer(v.faction,0,65535): return false
	if v.has("affiliation"):
		var a: Variant = v.affiliation
		if not a is Dictionary: return false
		match a.get("mode"):
			"exact":
				if a.size()!=2 or not Geo.valid_ref(a.get("id")): return false
			"none":
				if a.size()!=1+int(a.has("social")) or not N.integer(a.get("social",-1),-1,10): return false
			"people","court","building","classic":
				if a.size()!=1: return false
			_: return false
	return v.get("child",false) is bool and v.get("castle",false) is bool and v.get("dialogue",true) is bool and (not v.has("art") or art(v.art))

static func _hours(v: Variant) -> bool:
	return v is Array and v.size()==2 and N.integer(v[0],0,23) and N.integer(v[1],int(v[0])+1,24)

static func _service(v: Variant) -> bool:
	if not Streets.exact(v,["id","owner","capability","hours","contexts","providers"]): return false
	if not ID.stable_id(v.id) or v.owner not in ["actor","establishment"] or v.capability not in CAPABILITIES or (v.hours not in ["building","guild","always"] and not _hours(v.hours)): return false
	if not v.contexts is Array or v.contexts.is_empty() or not v.contexts.all(room_key): return false
	if not v.providers is Array or not v.providers.all(ID.stable_id): return false
	return v.owner!="actor" or v.providers==["original"]

static func model_guard(value: Variant) -> bool:
	return N.integer(value,0,4294967295) or (Streets.exact(value,["provider","key","type"]) and value.type=="model" and ID.stable_id(value.key) and ID.stable_id(value.provider))

static func validate(v: Variant) -> String:
	if not Streets.exact(v,PARTS+["guilds","provenance"]) or not v.provenance is String or v.provenance.is_empty(): return "Expected a complete placed people policy."
	for key: String in PARTS:
		if not v[key] is Dictionary: return "Expected placed "+key
	var rules: Dictionary = v.furniture
	if not Streets.exact(rules,["shelves","household","groups","shops","reading","members","work"]) or not ID.stable_id(rules.work): return "Missing furniture rules or reading work."
	for field: String in rules:
		if field=="work": continue
		if not rules[field] is Array or not rules[field].all(func(n):return N.integer(n,0,99999)): return "Invalid furniture."+field
	for id: String in v.fixtures:
		var f: Variant = v.fixtures[id]
		if not Civil.bank_id(id) or not f is Dictionary or not room_key(f.get("room")) or not ID.stable_id(f.get("record")) or not model_guard(f.get("model")): return "Invalid furniture address "+id
		var fields := ["room","record","model","role"]
		if f.has("tint"):
			fields.append("tint")
			if not f.tint is String or f.tint.length()!=6 or not f.tint.is_valid_hex_number(false): return "Expected RGB tint "+id
		match f.get("role"):
			"reading":
				fields.append_array(["work","members"])
				if not ID.stable_id(f.get("work")) or not f.get("members") is bool: return "Invalid reading reference "+id
			"shop":
				fields.append("stock")
				if not ID.stable_id(f.get("stock")): return "Invalid stock source "+id
			"private","storage":
				fields.append("container")
				if not ID.stable_id(f.get("container")): return "Invalid container "+id
			"decoration": pass
			_: return "Unknown fixture role "+id
		if not Streets.exact(f,fields): return "Unexpected fixture fields "+id
	for id: String in v.banks:
		if not Civil.bank_id(id): return "Invalid placed name bank ID "+id
		var problem := Names.custom_error(v.banks[id],256)
		if not problem.is_empty(): return "Invalid placed name bank "+id+" "+problem
	for region: String in v.regions:
		if not Geo.valid_ref(region) or not v.regions[region] is String: return "Invalid placed region "+region
	for kind: String in v.merchants:
		if not kind.is_valid_int() or str(int(kind))!=kind or not N.integer(int(kind),0,255) or v.merchants[kind] not in CAPABILITIES: return "Invalid merchant capability "+kind
	if not v.guilds is Array or not v.guilds.all(func(id): return N.integer(id,1,65535)): return "Invalid guild service roles."
	for id: String in v.slots:
		var s: Variant = v.slots[id]
		if not Civil.bank_id(id) or not s is Dictionary or not room_key(s.get("room")) or not ID.stable_id(s.get("record")) or not _look(s): return "Invalid placed slot "+id
		for field: String in s:
			if field not in LOOK+["record","room","extra","required","poses","presence","conditions","successors","service"]: return "Unknown placement field "+field
		if not s.get("required",true) is bool or not s.get("extra",false) is bool or (s.get("extra",false) and not s.has("poses")): return "Explicit placement required for "+id
		if s.has("poses"):
			if not s.poses is Array or s.poses.is_empty() or s.poses.size()>16: return "Bounded ordered poses required for "+id
			for offset: Variant in s.poses:
				if not offset is Array or offset.size()!=3 or not offset.all(func(n):return Streets.Numbers.number(n,-128,128)): return "Invalid metre offset "+id
		if s.has("presence") and not _hours(s.presence): return "Invalid presence hours "+id
		if not s.get("conditions",[]) is Array or not s.get("conditions",[]).all(func(f):return f in FLAGS): return "Unknown presence condition "+id
		if not s.get("successors",{}) is Dictionary: return "Expected named successors "+id
		for key: String in s.get("successors",{}):
			var person: Variant = s.successors[key]
			if key=="original" or not ID.stable_id(key) or not person is Dictionary or not person.keys().all(func(k):return k in LOOK) or not _look(person): return "Invalid successor "+key
		if s.has("service") and not _service(s.service): return "Invalid provider assignment "+id
	return ""

static func references(v: Dictionary) -> Dictionary:
	var refs := {}
	for region: String in v.regions: refs[region] = "region"
	for f: Dictionary in v.fixtures.values(): refs[f.room[0]] = "location"
	for slot: Dictionary in v.slots.values():
		refs[slot.room[0]] = "location"
		for context: Array in slot.get("service",{}).get("contexts",[]): refs[context[0]] = "location"
	return refs

## Return the exact winning field even when a later unrelated loose patch won.
static func _room_reference(lookup: Callable, room: Array, record := "") -> String:
	var raw: Dictionary = lookup.call("layout.inputs",room[1])
	var layout: Dictionary = raw.get("data",{})
	if layout.get("location")!=room[0]: return "Missing layout "+room[1]
	# Automatic RMB lists are derived only while streaming that block.
	# Keep the exact record and asset checks in LOC for both paths.
	var plan: Dictionary = layout.get("location_assembly",{})
	if not plan.has("streets"): return ""
	var interiors: Array = plan.get("doorways",{}).get("interiors",[])
	if not interiors.any(func(i):return i.id==room[4] and i.placement==room[2] and i.building==room[3]): return "Missing interior "+address(room)
	if not record.is_empty() and not plan.streets.people.any(func(p):return p.interior==room[4] and p.record==record): return "Missing person "+record
	return ""

static func links(v: Dictionary, resolve: Callable, lookup: Callable) -> Array:
	var errors := []
	var claimed := {}
	var works := {"furniture.work":v.furniture.work}
	for id: String in v.fixtures:
		var f: Dictionary = v.fixtures[id]
		var prefix := "fixtures."+id+"."
		var problem := _room_reference(lookup,f.room,"")
		if not problem.is_empty() or resolve.call(f.room[0])!="location": errors.append([prefix+"room",address(f.room)])
		var key := address(f.room)+"|"+str(f.record)
		if claimed.has(key): errors.append([prefix+"record","Conflicting fixture "+key])
		claimed[key] = true
		if f.role=="reading": works[prefix+"work"] = f.work
	for field: String in works:
		if lookup.call("readables.works","catalog#"+works[field]).get("kind")!="work": errors.append([field,works[field]])
	for region: String in v.regions:
		var bank: String = v.regions[region]
		if resolve.call(region)!="region": errors.append(["regions."+region,region])
		if bank not in Civil.PEOPLE and not v.banks.has(bank): errors.append(["regions."+region,bank])
	for id: String in v.slots:
		var s: Dictionary = v.slots[id]
		var field := "slots."+id+"."
		if resolve.call(s.room[0])!="location": errors.append([field+"room",s.room[0]])
		var problem := _room_reference(lookup,s.room,s.record)
		if not problem.is_empty(): errors.append([field+("record" if problem.begins_with("Missing person") else "room"),problem])
		var key: String = address(s.room)+"|"+s.record
		if not s.get("extra",false):
			if claimed.has(key): errors.append([field+"record","Ambiguous placement "+key])
			claimed[key] = true
		if s.has("service"):
			if not s.room in s.service.contexts: errors.append([field+"service","Outside service context "+id])
			for room: Array in s.service.contexts:
				if resolve.call(room[0])!="location": errors.append([field+"service",room[0]])
				if room!=s.room:
					var why := _room_reference(lookup,room)
					if not why.is_empty(): errors.append([field+"service",why])
			for provider: String in s.service.providers:
				if provider!="original" and not s.get("successors",{}).has(provider): errors.append([field+"service",provider])
		for look: Dictionary in [s]+s.get("successors",{}).values():
			if look.get("art") is Dictionary:
				var asset: String = "exports/"+look.art.provider+"#"+look.art.key
				var media: Dictionary = lookup.call("media.assets",asset)
				if media.get("kind")!="export" or media.get("type")!="image": errors.append([field+("art" if is_same(look,s) else "successors"),asset])
			if look.has("bank") and look.bank not in Civil.PEOPLE and not v.banks.has(look.bank): errors.append([field+("bank" if is_same(look,s) else "successors"),look.bank])
	return errors

func room(room_id: Array, region: String) -> Dictionary:
	var bank := Names.region_bank(region,settings.get("regions",{}))
	var slots: Dictionary = rooms.get(address(room_id),{})
	var banks := {}
	var used := [bank]
	for s: Dictionary in slots.values():
		for p: Dictionary in [s]+s.get("successors",{}).values():
			if p.has("bank"): used.append(p.bank)
	for id: String in used:
		if settings.get("banks",{}).has(id): banks[id] = settings.banks[id]
	return {"ok":true,"fixtures":furniture.get(address(room_id),{}),"furniture":settings.get("furniture",{}),"slots":slots,"bank":bank,"banks":banks,"merchants":settings.get("merchants",{}),"guilds":settings.get("guilds",[])}

static func service(profile: Dictionary, rule: Dictionary, faction: Dictionary, id: int, slot: Dictionary, registry: RefCounted = null) -> Dictionary:
	if slot.has("service"): return slot.service
	if slot.get("extra",false): return {}
	var role := ""
	if id in profile.guilds:
		# Do not expose the spymaster without a guild or offer temple services
		# based on a generic holy order faction in an unrelated house.
		var building := Rules._faction(registry,int(rule.faction)) if registry!=null and rule.faction>0 else {}
		if building.get("ggroup",-1)==-1:
			if id==806 and rule.faction==0: return {}
			if faction.get("ggroup")==17 and rule.faction not in [26,21,29,27,35,24,33,22]: return {}
		role = "guild"
	elif faction.get("sgroup")==1:
		role = profile.merchants.get(str(int(rule.type)),"")
	if role.is_empty(): return {}
	return {"id":"guild-"+str(id) if role=="guild" else role,"capability":role,"owner":"establishment","providers":["original"],"hours":"guild" if role=="guild" else "building"}

## DFU 1.1.1 StaticNPC.SetLayoutData + NameHelper.FullName. The source address
## contributes to a local name seed only. Never use the display name as an ID.
static func generate(bank: String, parts: Variant, seed: int, gender: int) -> String:
	return Names.preview(bank,parts,seed,gender).name

## DFU Interior.AddFurnitureAction, in branch order. Never infer a deed.
static func classify(rules: Dictionary, model: int, building: int) -> String:
	if model-41000 in rules.shelves:
		if building in rules.shops: return "shop"
		if building in rules.reading: return "reading"
	elif model/100 in rules.groups or model-41000 in rules.household:
		return "private"
	return "decoration"

## Only assigned guild representatives have this route. Explicit services
## can use the placed actor's stable affiliation, including alias-free mods.
static func guild_provider(registry: RefCounted, rule: Dictionary, row: Dictionary) -> Dictionary:
	if row.service.get("capability")!="guild" or not row.provider or not row.active: return {"ok":false}
	if row.spec.has("service") and row.spec.get("affiliation",{}).get("mode")=="exact":
		return row.affiliation
	if rule.type not in [11,14] or rule.faction in [0,510]: return {"ok":false}
	return preload("res://scripts/fact/catalog.gd").read(registry,registry.content_ticket(),"alias",int(rule.faction))
