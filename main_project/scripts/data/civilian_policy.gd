extends RefCounted
## Outdoor people only. DATA supplies a detached, validated policy per host,
## joined once to the resolved town. No calendar or generation decisions here.
const Geo = preload("res://scripts/data/geography_inputs.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
const Streets = preload("res://scripts/data/settlement_inputs.gd")
const DEFAULTS := {
	"day":true,"night":false,"density":24,"cap":96,"visibility":120,"distance":150,
	"building_return":true,"town_return":true,"pace":1.3,"approach":2.5,"threat":18,
	"street":80,"forward":90,"turn":2.5,"retry":0.5,"failures":5,
	"roles":[31,1],"ordinary":[1,1],"watch":[1,0],"outfits":[1,1,1,1],
	"faces":[1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1],
	"ancestry":{},"regions":{},"banks":{},"looks":{},"places":{}
}
const LIMITS := {"density":[0,256],"cap":[0,256],"visibility":[0,512],"distance":[4,512],
	"pace":[0.1,5],"approach":[0,12],"threat":[0,120],"street":[0,100],"forward":[0,100],
	"turn":[0,100],"retry":[0.1,30],"failures":[1,100]}
const TABLES := ["regions","banks","looks","places"]
const PEOPLE := ["Breton","Redguard","Nord"]
const SEX := ["male","female"]
# DFU MobilePersonBillboard, MobilePersonNPC. [TEXTURE archive, TFAC00I0 base].
const ART := {
	"Breton":[[[385,192],[386,216],[391,288],[394,240]],[[453,72],[454,72],[455,24],[456,72]]],
	"Redguard":[[[381,336],[382,312],[383,336],[384,312]],[[395,144],[396,144],[397,120],[398,96]]],
	"Nord":[[[387,240],[388,264],[389,168],[390,192]],[[392,72],[393,0],[451,48],[452,0]]]
}
# MapsFile.RegionRaces. The naming culture and climate appearance are independent.
const REDGUARD := [0,1,7,8,10,11,14,20,22,25,28,29,43,44,45,46,47,48,49,50,51,52,53,54,55,56,61]
const PREFIX := "packs/classic#region-"

static func capacity(blocks: int, policy: Dictionary) -> int:
	return mini(int(policy.cap),int(policy.density)*clampi(blocks/16,1,4))

static func merge(base: Dictionary, patch: Dictionary) -> Dictionary:
	var out := base.merged(patch,true)
	for key: String in TABLES:
		if not patch.get(key) is Dictionary: continue
		var previous: Dictionary = base.get(key,{})
		out[key] = previous.merged(patch[key],true)
		if key == "places":
			for place: String in patch.places:
				if previous.has(place) and patch.places[place] is Dictionary:
					out.places[place] = previous[place].merged(patch.places[place],true)
	return out

static func fields(delta: Dictionary) -> Array:
	var out := []
	for key: String in delta:
		var field := "civilians."+key
		if key not in TABLES or not delta[key] is Dictionary:
			out.append(field)
			continue
		for id: String in delta[key]:
			if key == "places" and delta[key][id] is Dictionary:
				for part: String in delta[key][id]: out.append(field+"."+id+"."+part)
			else: out.append(field+"."+id)
	return out

static func weights(v: Variant, count: int) -> bool:
	if not v is Array or v.size()!=count: return false
	var sum := 0
	for weight: Variant in v:
		if not N.integer(weight,0,1000000): return false
		sum += int(weight)
	return sum>0

static func _parts(parts: Variant, optional := false) -> bool:
	if not parts is Array or parts.size()>8 or (not optional and parts.is_empty()): return false
	for bank: Variant in parts:
		if not bank is Array or bank.is_empty(): return false
		for word: Variant in bank:
			if not word is String or word.strip_edges().is_empty() or word.length()>64 or word.contains("\n") or word.contains("\r"): return false
	return true

static func bank_id(id: String) -> bool:
	var path := id.get_slice("#",0)
	return Geo.valid_ref(id) and path.begins_with("packs/") and path.get_slice_count("/")==2 and Geo.Paths.valid_id(path.get_slice("/",1))

static func valid_bank(v: Variant) -> bool:
	return Streets.exact(v,["male","female","surname","join"]) and _parts(v.male) and _parts(v.female) and _parts(v.surname,true) and v.join is String and v.join.length()<=8 and not v.join.contains("\n") and not v.join.contains("\r")

static func _look_key(race: String, gender: int, outfit: int) -> String:
	return race+"-"+SEX[gender]+"-"+str(outfit)

static func _valid_look(key: String, v: Variant) -> bool:
	if not Streets.exact(v,["archive","portrait"]) or not N.integer(v.archive,0,999) or not N.integer(v.portrait,0,336): return false
	for race: String in PEOPLE:
		for gender in 2:
			var variants: Array = ART[race][gender]
			for outfit in 4:
				if key == _look_key(race,gender,outfit):
					return variants.any(func(pair): return pair[0]==v.archive) and variants.any(func(pair): return pair[1]==v.portrait)
	return false

static func validate(delta: Variant, place := false) -> String:
	if not delta is Dictionary: return "Expected outdoor civilian profile."
	for key: String in delta:
		var v: Variant = delta[key]
		var reason := "Invalid civilian "+key
		if key not in DEFAULTS or (place and key in TABLES): return reason
		if key in TABLES:
			if not v is Dictionary: return reason
			for id: String in v:
				var row: Variant = v[id]
				match key:
					"looks":
						if not _valid_look(id,row): return reason+"."+id
					"regions":
						if not Geo.valid_ref(id) or not row is String or not (row in PEOPLE or Geo.valid_ref(row)): return reason+"."+id
					"places":
						if not Geo.valid_ref(id): return reason+"."+id
						var error := validate(row,true)
						if not error.is_empty(): return id+" "+error
					"banks":
						if not bank_id(id) or not valid_bank(row): return reason+"."+id
		elif key == "ancestry":
			if not v is Dictionary or not v.keys().all(func(id): return id in PEOPLE) or not weights(v.values(),v.size()): return reason
		elif key in LIMITS:
			var limits: Array = LIMITS[key]
			if not (v is float or v is int) or not is_finite(float(v)) or v<limits[0] or v>limits[1]: return reason
			if key in ["density","cap","failures"] and not N.integer(v,limits[0],limits[1]): return reason
		elif DEFAULTS[key] is Array:
			if not weights(v,DEFAULTS[key].size()): return reason+" weights"
		elif not v is bool: return reason
	return ""

static func references(delta: Dictionary) -> Dictionary:
	var refs := {}
	for region: String in delta.get("regions",{}): refs[region] = "region"
	for site: String in delta.get("places",{}): refs[site] = "location"
	return refs

static func profile(raw: Dictionary, site: Dictionary, climate: String, source: Dictionary) -> Dictionary:
	var policy := merge(DEFAULTS,raw).duplicate(true)
	policy.merge(policy.places.get(site.site,{}),true)
	policy.erase("places")
	var region: String = site.region
	var bank: String = policy.regions.get(region,"")
	if bank.is_empty() and region.begins_with(PREFIX):
		var index := region.trim_prefix(PREFIX)
		if index.is_valid_int() and int(index)>=0 and int(index)<62:
			bank = "Redguard" if int(index) in REDGUARD else "Breton"
	# Explicit ancestry fallback for expanded regions. No implicit regional retry.
	if policy.ancestry.is_empty():
		var local := "Breton"
		if climate in ["Desert","Desert2","Rainforest"]: local = "Redguard"
		elif climate == "Mountain": local = "Nord"
		policy.ancestry = {local:1}
	policy.bank = bank
	var required: Array = policy.ancestry.keys() if bank.is_empty() else [bank]
	for id: String in required:
		if id in PEOPLE:
			var sets: Array = source.get(id,[])
			if sets.size()!={"Breton":6,"Redguard":5,"Nord":4}[id] or not _parts(sets): return {}
			policy.banks[id] = sets
		elif not policy.banks.has(id): return {}
	policy.limit = capacity(roundi(site.size[0]/Streets.SIDE)*roundi(site.size[2]/Streets.SIDE),policy)
	return policy

static func _roll(rng: RefCounted, bound: int) -> int:
	var read: Dictionary = rng.bounded(bound)
	return int(read.value) if read.ok else -1

static func pick(rng: RefCounted, values: Array) -> int:
	var sum := 0
	for w: Variant in values: sum += int(w)
	var index := _roll(rng,sum)
	if index<0: return -1
	for i in values.size():
		index -= int(values[i])
		if index<0: return i
	return -1

static func name_for(rng: RefCounted, id: String, bank: Variant, gender: int) -> String:
	var parts := []
	var last := []
	var join := " "
	var suffix := ""
	match id:
		"Redguard":
			parts = bank.slice(0,3)
			var roll := 0 if gender==1 else _roll(rng,100)
			if roll<0: return ""
			if roll<75: parts.append(bank[3+gender])
		"Breton","Nord":
			parts = [bank[gender*2],bank[gender*2+1]]
			last = bank.slice(4,6) if id=="Breton" else bank.slice(0,2)
			if id=="Nord": suffix = "sen"
		_:
			parts = bank[SEX[gender]]
			last = bank.surname
			join = bank.join
	var name := ""
	for i in parts.size()+last.size():
		if i==parts.size(): name += join
		var words: Array = parts[i] if i<parts.size() else last[i-parts.size()]
		var index := _roll(rng,words.size())
		if index<0: return ""
		name += words[index]
	return name+suffix

static func generate(p: Dictionary, rng: RefCounted) -> Dictionary:
	var role := pick(rng,p.roles)
	if role<0: return {}
	var gender := pick(rng,p.watch if role==1 else p.ordinary)
	var races: Array = p.ancestry.keys()
	races.sort()
	var ancestry := pick(rng,races.map(func(id): return p.ancestry[id]))
	var outfit := 0 if role==1 else pick(rng,p.outfits)
	var face := pick(rng,p.faces)
	if gender<0 or ancestry<0 or outfit<0 or face<0: return {}
	var race: String = races[ancestry]
	var bank: String = p.bank if not p.bank.is_empty() else race
	var name := name_for(rng,bank,p.banks[bank],gender)
	if name.strip_edges().is_empty(): return {}
	var base: Array = ART[race][gender][outfit]
	var look: Dictionary = p.looks.get(_look_key(race,gender,outfit),{"archive":base[0],"portrait":base[1]})
	return {"role":"watch" if role==1 else "ordinary","ancestry":race,"gender":SEX[gender],"outfit":outfit,
		"archive":399 if role==1 else int(look.archive),"portrait":int(look.portrait)+face,
		"bank":bank,"name":name,"attempted":false}

static func compatible(v: Variant) -> bool:
	if not Streets.exact(v,["role","ancestry","gender","outfit","archive","portrait","bank","name","attempted"]): return false
	if v.role not in ["ordinary","watch"] or v.ancestry not in PEOPLE or v.gender not in SEX or not N.integer(v.outfit,0,3) or not N.integer(v.archive,381,456) or not N.integer(v.portrait,0,359): return false
	if not v.attempted is bool or not v.name is String or v.name.strip_edges().is_empty() or v.name.length()>1032 or v.name.contains("\n") or v.name.contains("\r") or not v.bank is String or not (v.bank in PEOPLE or bank_id(v.bank)): return false
	var variants: Array = ART[v.ancestry][SEX.find(v.gender)]
	if not variants.any(func(pair): return v.portrait>=pair[1] and v.portrait<pair[1]+24): return false
	if v.role=="watch": return v.archive==399 and v.outfit==0
	return variants.any(func(pair): return v.archive==pair[0])
