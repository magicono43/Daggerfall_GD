extends RefCounted
## Published policy and presentation. Geometry subdivision is versioned separately.
const DOMAIN = "loc.automap"
const VERSION = "automap-profile-v1"
const CONTROLS = ["compass","grid","forward","backward","left","right","rotate_left","rotate_right","up","down","exit","mode","note","inspect","help"]
const COMMANDS = ["forward","backward","left","right","rotate_left","rotate_right","up","down","slice_up","slice_down","zoom_in","zoom_out","grid","recenter","mode","note","inspect","help"]
const D = preload("res://scripts/magic/definitions.gd")
var views: RefCounted
var media: RefCounted
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"operations":["add","replace","patch"],"reference_domains":[DOMAIN],"required_resources":["profiles"],"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path == "profiles" else "Automap profiles required."
func bundled_contributions() -> Array:
	return [{"root":"res://content/ui","file":"automap.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/ui/automap.json")}]
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary: return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}
func validate_record(id: String, v: Dictionary) -> String:
	if id != "default" or not D.keys(v,["schema","view","scan","retention","notes","camera","controls","labels","help","keys","colors","art","background","mode_labels"]) or v.schema != VERSION or not D.IDs.valid_id(v.view) or v.background not in ["stone","solid"]: return "Complete automap profile required."
	if not D.keys(v.mode_labels,["cutout","wireframe","transparent"]): return "Complete automap mode captions required."
	for label in v.mode_labels.values():
		if not label is String or label.is_empty() or label.length() > 80: return "Bounded automap mode caption required."
	var sections = {"scan":{"range_m":[2,40],"down_m":[1,12],"interval_s":[0.1,2],"protection_m":[0.01,0.15]},"camera":{"distance_m":[3,150],"minimum_m":[1,10],"maximum_m":[20,300],"pitch_deg":[15,85],"pan_mps":[1,60],"rotate_dps":[5,180],"height_mps":[0.5,30],"slice_bias_m":[0.1,12]},"notes":{"max_chars":[1,2000]}}
	for section: String in sections:
		if not D.keys(v[section],sections[section].keys()): return "Complete automap section required: "+section
		for key: String in sections[section]:
			var limits: Array = sections[section][key]
			if not preload("res://scripts/data/casting_rules.gd").number(v[section][key],limits[0],limits[1]): return "Invalid automap number: "+key
	if not D.N.integer(v.notes.max_chars,1,2000) or v.camera.minimum_m >= v.camera.maximum_m or v.camera.distance_m < v.camera.minimum_m or v.camera.distance_m > v.camera.maximum_m: return "Invalid automap note/camera limits."
	if not D.keys(v.retention,["cap","unlimited","discovery_carryover","highlight_carryover"]) or not D.N.integer(v.retention.cap,1,10000): return "Validated positive map cap required."
	for key in ["unlimited","discovery_carryover","highlight_carryover"]:
		if typeof(v.retention[key]) != TYPE_BOOL: return "Explicit map carryover/retention flags required."
	for section in ["controls","labels","help"]:
		if not D.keys(v[section],CONTROLS): return "Complete automap controls/labels/help required."
		for value in v[section].values():
			if section == "controls":
				if not value is Array or value.size() != 4: return "Map control rectangle required."
				for n in value:
					if not preload("res://scripts/data/casting_rules.gd").number(n,0,320): return "Finite map rectangle required."
				if value[2] < 5 or value[3] < 8 or value[0]+value[2] > 320 or value[1]+value[3] > 200: return "Map controls must remain reachable."
			elif not value is String or value.is_empty() or value.length() > 4000: return "Bounded automap label/help required."
	if not D.keys(v.keys,COMMANDS): return "Complete automap key bindings required."
	var rectangles = []
	for value: Array in v.controls.values():
		var rect = Rect2(value[0],value[1],value[2],value[3])
		if rectangles.any(func(previous: Rect2): return previous.intersects(rect)): return "Automap controls cannot overlap each other."
		rectangles.append(rect)
	var used = {}
	for key in v.keys.values():
		if not D.N.integer(key,32,4194400) or key in [KEY_ESCAPE,KEY_TAB,KEY_SPACE,KEY_ENTER,KEY_KP_ENTER,KEY_SHIFT,KEY_CTRL,KEY_ALT,KEY_META,KEY_CAPSLOCK,KEY_NUMLOCK,KEY_SCROLLLOCK] or used.has(int(key)): return "Unique safe map keys required; Back, focus, activation and modifier keys are reserved."
		if not preload("res://scripts/input/binding_configuration.gd").input_error({"kind":"key","code":int(key)},"keyboard").is_empty(): return "Unsupported automap physical key."
		used[int(key)] = true
	if not D.keys(v.colors,["background","current","prior","player","pivot","note","ink"]): return "Complete automap palette required."
	for value in v.colors.values():
		if not value is String or value.length() != 6: return "Six-digit automap RGB colors required."
		for digit in value.to_lower():
			if digit not in "0123456789abcdef": return "Six-digit automap RGB colors required."
	if not D.keys(v.art,["frame","grid","compass","compass_strip"]): return "Required automap art targets missing."
	for value in v.art.values():
		if not value is String or not D.IDs.valid_id(value): return "Stable automap image targets required."
	return ""
func validate_references(resources: Dictionary) -> Array:
	var r: Dictionary = resources.get(DOMAIN+":profiles",{}).get("records",{}).get("default",{})
	if r.is_empty() or views == null or not views.available(r.value.view): return [{"source":DOMAIN,"reason":"Required automap view unavailable."}]
	if media == null: return [] # Legacy headless compositions have no media consumer.
	for target: String in r.value.art.values():
		var declared: Dictionary = media.target_declaration(target)
		var override: Dictionary = resources.get("media.assets:targets",{}).get("records",{}).get(target,{})
		if (not override.is_empty() and override.get("value",{}).get("type") != "image") or (override.is_empty() and declared.get("type") != "image"): return [{"source":DOMAIN,"reason":"Required automap image target unavailable: "+target}]
		var required: Dictionary = media.candidate_required_image_extent(resources,target)
		if not required.ok: return [{"source":DOMAIN,"reason":"Required automap image unavailable: "+target}]
	return []

