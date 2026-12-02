extends RefCounted
## DATA-owned declarative view presets. Only trusted implementation IDs execute.
const DOMAIN := "av.view"
const VERSION := "view-profiles-v1"
const E = preload("res://scripts/data/enemy_archetypes.gd")
const IMPLEMENTATIONS := ["depth-of-field","motion-blur","bloom","vignette","quantization"]
const INPUTS := ["color","depth","motion","sky"]
const PARAMETERS := {"levels":[2.0,32.0,1.0],"focus_metres":[0.01,1000.0,0.1],"focus_range":[0.01,1000.0,0.1],"blur_pixels":[0.0,8.0,0.25],"motion_strength":[0.0,1.0,0.01],"bloom_strength":[0.0,1.0,0.01],"bloom_threshold":[0.0,1.0,0.01],"vignette_strength":[0.0,1.0,0.01],"dither_strength":[0.0,1.0,0.01]}
static func parameter_valid(key: String, value: Variant) -> bool:
	if not PARAMETERS.has(key): return false
	return E.N.integer(value,2,32) if key == "levels" else E.number(value,PARAMETERS[key][0],PARAMETERS[key][1])
var _ticket := -1
var _index := {}
func begin_candidate(_mods: RefCounted, ticket: int, _registry: RefCounted) -> void:
	_ticket = ticket; _index.clear()
func finish_candidate(resources: Dictionary, valid: bool) -> void:
	_index = {"resolution":[],"framing":[],"palette":[],"preset":[]}
	if not valid: return
	for id in resources.get(DOMAIN+":catalog",{}).get("records",{}):
		var v: Dictionary = resources[DOMAIN+":catalog"].records[id].value
		if _index.has(v.kind): _index[v.kind].append({"id":id,"label":v.label})
	for list: Array in _index.values(): list.sort_custom(func(a: Dictionary,b: Dictionary): return a.id < b.id)
func read_only_index(ticket: int) -> Dictionary:
	return _index.duplicate(true).merged({"ok":true}) if ticket == _ticket else {"ok":false,"kind":"stale_view"}
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"reference_domains":[DOMAIN],"operations":["add","replace","patch"],"required_resources":["catalog"],"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path == "catalog" else "View definitions use catalog."
func bundled_contributions() -> Array:
	return [{"root":"res://content/av","file":"view.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/av/view.json")}]
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary: return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}
func validate_record(_id: String, v: Dictionary) -> String:
	if v.get("schema") != VERSION or not v.get("provenance") is Dictionary or v.provenance.is_empty(): return "Versioned view definition and provenance required."
	if not v.get("label") is String or v.label.is_empty() or v.label.length() > 80: return "Bounded display label required."
	match v.get("kind"):
		"resolution":
			if not E.keys(v,["schema","kind","label","width","height","integer","provenance"]) or not E.N.integer(v.width,64,1920) or not E.N.integer(v.height,64,1200) or typeof(v.integer) != TYPE_BOOL: return "Resolution requires 64..1920 by 64..1200 and integer compatibility."
		"framing":
			if not E.keys(v,["schema","kind","label","aspect","integer","provenance"]) or not E.number(v.aspect,0.5,4) or typeof(v.integer) != TYPE_BOOL: return "Finite aspect 0.5..4 and integer compatibility required."
		"palette":
			if E.keys(v,["schema","kind","label","source","metric","tie","provenance"]) and v.get("source") == "classic-art" and v.get("metric") == "srgb-squared" and v.get("tie") == "first": return ""
			if not E.keys(v,["schema","kind","label","colors","metric","tie","provenance"]) or v.metric != "srgb-squared" or v.tie != "first" or not v.colors is Array or v.colors.is_empty() or v.colors.size() > 256: return "Palette requires 1..256 RGB entries, srgb-squared metric and first-entry tie."
			for color in v.colors:
				if not preload("res://scripts/data/world_presentation.gd").color(color): return "Finite RGB entries required."
		"effect":
			if not E.keys(v,["schema","kind","label","implementation","inputs","after","requires","stage","scope","modes","provenance"]) or v.implementation not in IMPLEMENTATIONS or not v.inputs is Array or not v.after is Array or not v.requires is Array or not E.N.integer(v.stage,0,100) or v.scope != "world" or v.modes != ["display","retro"]: return "Trusted world effect with explicit stage, modes and dependencies required."
			for input in v.inputs:
				if input not in INPUTS: return "Unsupported required render input."
			if v.stage != IMPLEMENTATIONS.find(v.implementation)*10: return "Trusted implementation stage is fixed."
			var required: Array = ["color","depth"] if v.implementation == "depth-of-field" else ["color","depth","motion"] if v.implementation == "motion-blur" else ["color","sky"] if v.implementation == "quantization" else ["color"]
			if v.inputs != required: return "Trusted implementation requires its exact declared input contract."
			for id in v.after+v.requires:
				if not E.IDs.valid_id(id): return "Stable dependency IDs required."
		"preset":
			if not E.keys(v,["schema","kind","label","effects","levels","focus_metres","focus_range","blur_pixels","motion_strength","bloom_strength","bloom_threshold","vignette_strength","dither_strength","provenance"]) or not v.effects is Array or v.effects.size() > 16: return "Complete bounded effect preset required."
			for id in v.effects:
				if not E.IDs.valid_id(id): return "Stable effect IDs required."
			for key in PARAMETERS:
				if not parameter_valid(key,v.get(key)): return "Finite bounded preset parameter required: "+key
		_: return "Unsupported view definition."
	return ""
func validate_references(resources: Dictionary) -> Array:
	var records: Dictionary = resources.get(DOMAIN+":catalog",{}).get("records",{})
	var issues: Array = []
	var defaults := {"retro-320":"resolution","retro-640":"resolution","classic-frame":"framing","square-frame":"framing","classic-art":"palette","stock":"preset"}
	for default_id in defaults:
		if records.get(default_id,{}).get("value",{}).get("kind") != defaults[default_id]: issues.append({"source":DOMAIN+":catalog","target":default_id,"reason":"Typed stock default/recovery definition required."})
	for id in records:
		var v: Dictionary = records[id].value
		var reason := ""
		if v.kind == "effect":
			for dependency in v.after+v.requires:
				var other: Dictionary = records.get(dependency,{}).get("value",{})
				if other.get("kind") != "effect" or other.get("stage",101) >= v.stage: reason = "Missing, cyclic or non-preceding effect dependency."
		if v.kind == "preset":
			var stages := {}
			var implementations := {}
			for effect in v.effects:
				var entry: Dictionary = records.get(effect,{}).get("value",{})
				if entry.get("kind") != "effect": reason = "Preset effect absent."; continue
				if stages.has(entry.stage) or implementations.has(entry.implementation): reason = "Ambiguous effect stage or implementation."
				stages[entry.stage] = true; implementations[entry.implementation] = true
				for required in entry.requires:
					if required not in v.effects: reason = "Required effect output absent from preset."
		if not reason.is_empty(): issues.append({"source":id,"target":id,"reason":reason,"referring":records[id].identity.duplicate(true),"provider":records[id].winner.duplicate(true),"token":records[id].winner.get("token",""),"omittable":not str(records[id].winner.provider).begins_with("@shipped/")})
	return issues
