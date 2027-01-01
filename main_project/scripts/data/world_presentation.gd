extends RefCounted
## Declarative AV policy. No gameplay identities or executable material sources.
const DOMAIN := "av.world-presentation"
const VERSION := "world-presentation-v1"
const E = preload("res://scripts/data/enemy_archetypes.gd")
var _ticket := -1
var _presets: Array = []
var _scenery := {}
const Art = preload("res://scripts/data/exterior_art.gd")
var _art := Art.new()
var _custom := {}
func begin_candidate(_mods: RefCounted, ticket: int, _registry: RefCounted) -> void:
	_ticket = ticket; _presets.clear(); _scenery.clear(); _custom.clear()
func finish_candidate(resources: Dictionary, valid: bool) -> void:
	_presets.clear()
	if not valid: return
	_art = Art.new()
	_art.compile(resources[DOMAIN+":catalog"].records,resources)
	for id in resources.get(DOMAIN+":catalog",{}).get("records",{}):
		var record: Dictionary = resources[DOMAIN+":catalog"].records[id]
		if record.value.kind == "preset": _presets.append({"id":id,"label":record.value.label})
		if record.value.kind == "scenery":
			var key := "%d/%d" % [record.value.archive,record.value.record]
			_scenery[key] = record.value.profile
			var profile: Dictionary = resources[DOMAIN+":catalog"].records[record.value.profile]
			_custom[key] = not str(record.winner.provider).begins_with("@shipped/") or not str(profile.winner.provider).begins_with("@shipped/")
	_presets.sort_custom(func(a: Dictionary,b: Dictionary): return a.id < b.id)
func read_only_index(ticket: int) -> Dictionary:
	return {"ok":true,"presets":_presets.duplicate(true)} if ticket == _ticket else {"ok":false,"kind":"stale_presentation"}
func point_query(ticket: int, context: Dictionary) -> Dictionary:
	if ticket != _ticket: return {"ok":false,"kind":"stale_presentation"}
	if context.get("op") == "exterior": return _art.resolve(context)
	if context.get("op") == "nature":
		if not E.keys(context,["op","archive","record","original"]) or not E.N.integer(context.archive,0,999) or not E.N.integer(context.original,0,999) or not E.N.integer(context.record,0,4095):
			return {"ok":false,"kind":"invalid_scenery_selector"}
		var key := "%d/%d"%[context.archive,context.record]
		var original := "%d/%d"%[context.original,context.record]
		if not _scenery.has(key) and _custom.get(original,false): key = original
		return {"ok":true,"profile":_scenery.get(key,"")}
	if not E.keys(context,["archive","record"]) or not E.N.integer(context.archive,0,999) or not E.N.integer(context.record,0,4095): return {"ok":false,"kind":"invalid_scenery_selector"}
	return {"ok":true,"profile":_scenery.get("%d/%d" % [context.archive,context.record],"")}
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"reference_domains":[DOMAIN,"media.assets",Art.Geo.DOMAIN],"reference_projection":{Art.Geo.DOMAIN:"selected_values"},"operations":["add","replace","patch"],"required_resources":["catalog"],"capabilities":["data."+VERSION]}
func reference_targets(_domain: String, resources: Dictionary) -> Array:
	var targets := {}
	for row: Dictionary in resources.get(DOMAIN+":catalog",{}).get("records",{}).values():
		if row.value.kind != "exterior": continue
		for field in Art.REFERENCES:
			if row.value.has(field): targets[row.value[field]] = true
	return targets.keys()
func validate_resource_path(path: String) -> String: return "" if path == "catalog" else "World presentation uses catalog."
func bundled_contributions() -> Array:
	var result := []
	for file in ["world.json","classic_scenery.json","ph_geometry_scenery.json","woodland_scenery.json","dropped_loot.json","exterior.json"]:
		result.append({"root":"res://content/av","file":file,"version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/av/"+file)})
	return result
static func sources() -> Array:
	var result := [{"file":"PAL.PAL","format":"classic-palette-v1"}]
	for archive in [201,203,206,210,213,216]: result.append({"file":"TEXTURE.%03d" % archive,"format":"classic-texture-v1"})
	return result
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary: return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}
func validate_record(_id: String, v: Dictionary) -> String:
	if v.get("schema") != VERSION or not v.get("provenance") is Dictionary or v.provenance.is_empty(): return "Versioned presentation and provenance required."
	match v.get("kind"):
		"exterior","exterior-models": return Art.validate(_id,v)
		"daylight":
			if not E.keys(v,["schema","kind","sky","horizon","ground","ambient","ambient_energy","sun","sun_energy","sun_degrees","mist","provenance"]): return "Complete bounded daylight presentation required."
			for field: String in ["sky","horizon","ground","ambient","sun"]:
				if not color(v[field]): return "Expected RGB components in 0..1."
			if not E.number(v.ambient_energy,0,16) or not E.number(v.sun_energy,0,16) or not pair(v.sun_degrees,-360,360) or not E.number(v.mist,0,1): return "Invalid daylight energy, sun rotation or mist density."
		"dropped-loot":
			if not E.keys(v,["schema","kind","variants","provenance"]) or not v.variants is Array or v.variants.is_empty() or v.variants.size() > 64: return "Bounded dropped-loot billboard variants required."
			var seen := {}
			for variant: Variant in v.variants:
				if not E.IDs.valid_id(variant) or seen.has(variant): return "Distinct stable dropped-loot billboard identities required."
				seen[variant] = true
		"scenery":
			if not E.keys(v,["schema","kind","archive","record","profile","provenance"]) or not E.N.integer(v.archive,0,999) or not E.N.integer(v.record,0,4095) or not E.IDs.valid_id(v.profile): return "Explicit scenery source selector/profile required."
		"preset":
			if not E.keys(v,["schema","kind","label","filter","normal_maps","provenance"]) or not v.label is String or v.label.is_empty() or v.label.length() > 80 or v.filter not in ["nearest","linear-mipmap"] or typeof(v.normal_maps) != TYPE_BOOL: return "Bounded preset/filter/optional normal policy required."
		"surface":
			if not E.keys(v,["schema","kind","normal","emission","energy","variants","provenance"]) or not asset(v.normal,true) or not color(v.emission) or not E.number(v.energy,0,16) or not v.variants is Array or v.variants.size() > 64: return "Explicit surface maps, emission and bounded variants required."
			var priorities := {}
			for rule in v.variants:
				if not E.keys(rule,["priority","when","normal","emission","energy"]) or not E.N.integer(rule.priority,0,65535) or priorities.has(rule.priority) or not rule.when is Dictionary or rule.when.is_empty() or not asset(rule.normal,true) or not color(rule.emission) or not E.number(rule.energy,0,16): return "Distinct priority and complete compatible variant required."
				priorities[rule.priority] = true
				for key in rule.when:
					if key not in ["climate","season","daylight","fog","space"] or not rule.when[key] is String or rule.when[key].is_empty() or rule.when[key].length() > 80: return "Only committed named context selectors supported."
		"billboard":
			var fields := ["schema","kind","frames","durations","static_frame","phase","group","size","pivot","alpha","facing","independent","shadows","provenance"]
			if v.has("nature_unlit"):
				if not v.nature_unlit is bool: return "Expected a boolean nature_unlit switch."
				fields.append("nature_unlit")
			if not E.keys(v,fields) or not v.frames is Array or v.frames.is_empty() or v.frames.size() > 256 or not v.durations is Array or v.durations.size() != v.frames.size(): return "Complete bounded frame sequence and durations required."
			for frame in v.frames:
				if not asset(frame,false): return "Exact image export or explicit classic frame required."
			for duration in v.durations:
				if not E.number(duration,0.001,3600): return "Positive finite seconds required."
			if not E.N.integer(v.static_frame,-1,v.frames.size()-1) or v.phase not in ["independent","synchronized"] or not v.group is String or (v.phase == "synchronized" and not E.IDs.valid_id(v.group)) or (v.phase == "independent" and not v.group.is_empty()): return "Explicit static/phase/group policy required."
			if not pair(v.size,0.001,64) or not pair(v.pivot,0,1) or v.alpha not in ["cutout","blend"] or v.facing not in ["fixed-y","camera"] or typeof(v.independent) != TYPE_BOOL or typeof(v.shadows) != TYPE_BOOL: return "Bounded dimensions, pivot and render policy required."
		_: return "Unsupported presentation definition."
	return ""
static func pair(v: Variant, low: float, high: float) -> bool:
	return v is Array and v.size() == 2 and E.number(v[0],low,high) and E.number(v[1],low,high)
static func color(v: Variant) -> bool:
	return v is Array and v.size() == 3 and E.number(v[0],0,1) and E.number(v[1],0,1) and E.number(v[2],0,1)
static func asset(v: Variant, optional: bool) -> bool:
	if not v is Dictionary: return false
	if optional and v.is_empty(): return true
	if v.get("kind") == "media": return E.keys(v,["kind","provider","key"]) and v.provider is String and not v.provider.is_empty() and E.IDs.valid_id(v.key)
	return E.keys(v,["kind","archive","record","frame"]) and v.kind == "classic" and E.N.integer(v.archive,0,999) and E.N.integer(v.record,0,4095) and E.N.integer(v.frame,0,255)
func validate_references(resources: Dictionary) -> Array:
	var records: Dictionary = resources.get(DOMAIN+":catalog",{}).get("records",{})
	if records.get("exterior-daylight",{}).get("value",{}).get("kind") != "daylight": return [{"source":"exterior-daylight","reason":"Required daylight profile missing or wrong kind."}]
	if records.get("dropped-loot",{}).get("value",{}).get("kind") != "dropped-loot": return [{"source":"dropped-loot","reason":"Required dropped-loot variants missing or wrong kind."}]
	var issues: Array = Art.new().compile(records,resources)
	var groups := {}
	var selectors := {}
	if records.get("classic",{}).get("value",{}).get("kind") != "preset":
		var winner: Dictionary = resources.get(DOMAIN+":catalog",{}).get("winner",{})
		issues.append({"source":DOMAIN+":catalog","target":"classic","reason":"Validated Classic default/recovery preset is required.","provider":winner.duplicate(true),"token":winner.get("token",""),"omittable":not str(winner.get("provider","")).begins_with("@shipped/")})
	for id in records:
		var v: Dictionary = records[id].value
		var assets: Array = []
		if v.kind == "dropped-loot":
			for variant: String in v.variants:
				if records.get(variant,{}).get("value",{}).get("kind") != "billboard": issues.append({"source":id,"target":variant,"reason":"Required dropped-loot billboard absent or wrong kind."})
		if v.kind == "scenery":
			var key := "%d/%d" % [v.archive,v.record]
			if selectors.has(key): issues.append({"source":id,"target":key,"reason":"Ambiguous scenery selector."})
			selectors[key] = true
			if records.get(v.profile,{}).get("value",{}).get("kind") != "billboard": issues.append({"source":id,"target":v.profile,"reason":"Required billboard profile absent."})
		elif v.kind == "surface":
			assets.append(v.normal)
			for rule in v.variants: assets.append(rule.normal)
		elif v.kind == "billboard":
			assets = v.frames
			if v.phase == "synchronized":
				var timeline := [v.durations,v.static_frame]
				if groups.has(v.group) and groups[v.group] != timeline: issues.append({"source":id,"target":v.group,"reason":"Synchronized group timelines must match."})
				groups[v.group] = timeline
		for source in assets:
			if source.get("kind") == "media" and resources.get("media.assets:exports/"+source.provider,{}).get("records",{}).get(source.key,{}).get("value",{}).get("type") != "image": issues.append({"source":id,"target":source.provider+"/"+source.key,"reason":"Required selected map/frame export absent or wrong type."})
	for issue in issues:
		if not records.has(issue.source) or issue.has("provider"): continue
		var row: Dictionary = records[issue.source]
		var field := "profile" if row.value.kind=="scenery" else ("frames" if row.value.kind=="billboard" else "variants")
		if row.value.kind=="surface" and row.value.normal.get("kind")=="media" and issue.get("target")==row.value.normal.provider+"/"+row.value.normal.key: field="normal"
		if row.value.kind=="exterior": field = issue.get("record","category")
		var source: Dictionary = row.fields.get(field,row.winner)
		issue.referring = records[issue.source].identity.duplicate(true)
		issue.provider = source.duplicate(true)
		issue.token = source.get("token","")
		issue.omittable = not str(source.provider).begins_with("@shipped/")
	return issues
