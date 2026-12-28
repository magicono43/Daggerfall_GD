extends RefCounted
## Immutable, ticket-local projection of the resolved world presentation catalog.
const Geo = preload("res://scripts/data/geography_inputs.gd")
const N = Geo.Common
const CATEGORIES := ["Ocean","Desert","Desert2","Mountain","Rainforest","Swamp","Subtropical","MountainWoods","Woodlands","HauntedWoodlands"]
const SEASONS := ["winter","spring","summer","fall"]
const FIELDS := ["ground","nature","base","snow","tint","models"]
const SELECTORS := ["category","climate","region","site"]
const REFERENCES := {"climate":"climate","region":"region","site":"location"}
var _index := {}
var _models := {}

static func validate(id: String, v: Dictionary) -> String:
	if v.kind == "exterior-models":
		if id != "exterior-models" or v.size() != 6: return "Expected the single exterior model policy."
		var eligible := {}
		for key in ["families","fixed","dry"]:
			if not v.get(key) is Array: return "Expected model archive groups."
			var seen := {}
			for group in v[key]:
				if not N.integer(group,0,99): return "Invalid exterior family."
				if key == "dry" and not eligible.has(int(group)): return "Unknown dry family."
				if seen.has(int(group)): return "Duplicate exterior model family."
				eligible[int(group)] = true
				seen[int(group)] = true
		return ""
	var count := 0
	for key in v:
		if key in ["kind","schema","provenance"]: continue
		if key in SELECTORS:
			count += 1
			if key == "category":
				if v[key] not in CATEGORIES: return "Unknown exterior category."
			elif not Geo.valid_ref(v[key]): return "Expected a stable geography selector."
			continue
		if key not in FIELDS or not v[key] is Dictionary or v[key].is_empty(): return "Expected seasonal exterior selections."
		for season in v[key]:
			if season != "all" and season not in SEASONS: return "Unknown art season."
			var choice: Variant = v[key][season]
			match key:
				"ground":
					if not N.integer(choice,0,499): return "Invalid ground archive."
				"nature":
					if not N.integer(choice,500,511): return "Invalid nature archive."
				"base":
					if not N.integer(choice,0,400) or int(choice)%100 != 0: return "Invalid model base."
				"snow":
					if not choice is bool: return "Expected model winter eligibility."
				"tint":
					if not choice is Array or choice.size()!=3: return "Expected RGB foliage tint."
					for n in choice:
						if not (n is int or n is float) or not is_finite(n) or n < 0 or n > 2: return "Invalid foliage multiplier."
				"models":
					if not choice is Dictionary or choice.size()>256: return "Bounded source model map required."
					for src: String in choice:
						var a := src.get_slice("/",0).to_int()
						var r := src.get_slice("/",1).to_int()
						if src != "%d/%d"%[a,r] or a<0 or a>511 or r<0 or r>127 or not N.integer(choice[src],0,511): return "Exact original archive/record and destination archive required."
	if count != 1 or v.size()<5: return "Select one category, climate, region or site and at least one field."
	return ""

func compile(records: Dictionary, resources: Dictionary) -> Array:
	_index.clear()
	_models = records.get("exterior-models",{}).get("value",{}).duplicate(true)
	# JSON numbers are floats. Array membership compares Variant types.
	for field in ["families","fixed","dry"]:
		if _models.has(field): _models[field] = PackedInt32Array(_models[field])
	var issues := []
	var categories := {}
	for id in records:
		var row: Dictionary = records[id]
		var v: Dictionary = row.value
		if v.kind != "exterior": continue
		for field in SELECTORS:
			if not v.has(field): continue
			var ref_: String = v[field]
			var key: String = field+":"+ref_
			if field=="category": categories[ref_] = id
			var problem := ""
			if _index.has(key): problem = "Ambiguous exterior selector."
			if field != "category":
				var target: Dictionary = resources.get(Geo.DOMAIN+":"+ref_.get_slice("#",0),{}).get("records",{}).get(ref_.get_slice("#",1),{})
				if target.get("value",{}).get("kind") != REFERENCES[field]: problem = "Unknown exterior geography reference."
			if not problem.is_empty():
				var source: Dictionary = row.fields[field]
				issues.append({"source":row.identity.local,"referring":row.identity,"record":field,"target":ref_,"reason":problem,
					"provider":source,"token":source.get("token",""),"omittable":not str(source.provider).begins_with("@shipped/")})
			_index[key] = v
	if _models.get("kind") != "exterior-models": issues.append({"source":"exterior-models","reason":"Missing model policy."})
	for category in CATEGORIES:
		var v: Dictionary = _index.get("category:"+category,{})
		for field in ["ground","nature","base","snow"]:
			if not v.get(field,{}).has("all"):
				issues.append({"source":categories.get(category,"exterior-"+category.to_lower()),
					"record":"category" if v.is_empty() else field,"reason":"Missing all-season "+field+" for "+category})
	return issues

func resolve(context: Dictionary) -> Dictionary:
	if context.get("season") not in SEASONS or context.get("category") not in CATEGORIES or not Geo.valid_ref(context.get("climate")):
		return {"ok":false,"reason":"Required resolved exterior climate and season missing."}
	var result := {"ok":true,"tint":[1,1,1],"models":{},"policy":_models}
	for field in SELECTORS:
		var ref_: Variant = context.get(field,"")
		if ref_ == "": continue
		if field != "category" and not Geo.valid_ref(ref_): return {"ok":false,"reason":"Broken exterior reference."}
		var v: Dictionary = _index.get(field+":"+ref_,{})
		for key in FIELDS:
			if not v.has(key): continue
			for season in ["all",context.season]:
				if not v[key].has(season): continue
				if key == "models": result.models.merge(v.models[season],true)
				else: result[key] = v[key][season]
	if not result.has_all(["ground","nature","base","snow"]): return {"ok":false,"reason":"Incomplete exterior art."}
	return result.duplicate(true)

## Match original keys, never the last winter archive. No rain increment.
static func model(art: Dictionary, archive: int, record: int) -> int:
	var key := "%d/%d"%[archive,record]
	if art.models.has(key): return int(art.models[key])
	var group := archive%100
	if archive >= 500 or (group == 74 and record == 3) or (group == 41 and art.base == 400): return archive
	var fixed: bool = archive in art.policy.fixed
	if not fixed and group not in art.policy.families: return archive
	var winter: bool = art.snow and group not in art.policy.dry
	if (art.base == 400 and group == 35) or (group == 9 and record > 3) or archive == 77 or (archive == 82 and record > 1): winter = false
	return (archive if fixed else int(art.base)+group)+int(winter)
