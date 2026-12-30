extends RefCounted
## Published policy and presentation. Geometry subdivision is versioned separately.
const DOMAIN = "loc.automap"
const VERSION = "automap-profile-v1"
const CONTROLS = ["compass","grid","forward","backward","left","right","rotate_left","rotate_right","up","down","exit","mode","note","inspect","help"]
const COMMANDS = ["forward","backward","left","right","rotate_left","rotate_right","up","down","slice_up","slice_down","zoom_in","zoom_out","grid","recenter","mode","note","inspect","help"]
const OPTIONAL_CONTROLS = ["mode","note","inspect","help"]
const SHORTCUTS = ["pivot_reset","focus","cutout","wireframe","transparent","background_original","background_black","background_purple","background_red","pivot_left","pivot_right","pivot_forward","pivot_backward","turn_left","turn_right","tilt_up","tilt_down","fov_up","fov_down"]
const MODIFIERS = KEY_MASK_SHIFT | KEY_MASK_CTRL | KEY_MASK_ALT
const D = preload("res://scripts/magic/definitions.gd")
# Compatibility only. Full v1 replacements can predate these optional groups.
const NOTE_STYLE = {"input":"e3df00","caret":"9a8600c8"}
const TOOLTIP = {"delay_s":1,"background":"404040d2","ink":"e6e6c8"}
const SHORTCUT_LABELS = {"slice_up":"Raise slice","slice_down":"Lower slice","zoom_in":"Zoom in","zoom_out":"Zoom out","recenter":"Reset view","pivot_reset":"Reset axis","focus":"Toggle focus","cutout":"Cutout","wireframe":"Wireframe","transparent":"Transparent","background_original":"Original background","background_black":"Black background","background_red":"Red background","background_purple":"Purple background","pivot_left":"Axis left","pivot_right":"Axis right","pivot_forward":"Axis forward","pivot_backward":"Axis back","turn_left":"Turn left","turn_right":"Turn right","tilt_up":"Tilt up","tilt_down":"Tilt down","fov_up":"Increase perspective","fov_down":"Decrease perspective"}
const MICROMAP = {"enabled":true,"qol":true,"rect":[32,60,28,28],"border":"fab403ff","inner":"d487d0ff","yellow":"ffeb04ff","entrance":"00ff00ff","player":"ff0000ff"}
const NAVIGATION = {"mode":"transparent","fov":45,"top_fov":15,"top_m":150,"turn_dps":50,"pivot_mps":10,"fov_dps":50,"zoom_speed":3,"wheel_step":0.06}
const TEXT = {"you_note":"You note:","save":"Save","cancel":"Cancel","remove":"Delete","back":"Back","surface":"Discovered surface","height":"Height","empty":"Explore to reveal map surfaces.","archive":"Your notes","no_notes":"No notes yet. Double-click a discovered surface to add a note.","bindings":"Keyboard shortcuts","rejected":"Your note could not be saved.","player_beacon":"player position beacon","pivot_beacon":"rotation pivot axis","entrance_beacon":"entrance/exit position beacon","entrance_marker":"entrance/exit","player_marker":"player marker","context_changed":"The dungeon map changed. Open the current map again."}
const PORTAL_TEXT = {"teleporter_in":"teleporter (entrance)","teleporter_out":"teleporter (exit)"}
const PORTAL_COLORS = {"connection":"6e57d9","teleporter_in":"8366ff","teleporter_out":"5b47b3"}
const EXTRA_COLORS = {"entrance":"00ff00","black":"000000","purple":"331a4d","red":"4d1a33"}
var views: RefCounted
var media: RefCounted
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"operations":["add","replace","patch"],"reference_domains":[DOMAIN,"media.assets"],
		"reference_projection":{"media.assets":"selected_values"},"required_resources":["profiles"],"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path == "profiles" else "Automap profiles required."
func bundled_contributions() -> Array:
	return [{"root":"res://content/ui","file":"automap.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/ui/automap.json")}]
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary: return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}
static func resolved(value: Dictionary) -> Dictionary:
	var result := value.duplicate()
	result.colors = EXTRA_COLORS.merged(PORTAL_COLORS).merged(value.colors,true)
	result.colors.camera_clear = value.colors.get("camera_clear","314d79")
	result.note_style = value.get("note_style",NOTE_STYLE)
	result.note_editor = value.get("note_editor","inline")
	result.hover_outline = value.get("hover_outline",false)
	result.dungeon_reopen = value.get("dungeon_reopen","refocus")
	result.entrance_source = value.get("entrance_source","start")
	result.tooltip = value.get("tooltip",TOOLTIP)
	result.shortcut_labels = value.get("shortcut_labels",SHORTCUT_LABELS)
	result.navigation = value.get("navigation",NAVIGATION)
	result.micromap = value.get("micromap",MICROMAP)
	result.text = PORTAL_TEXT.merged(value.get("text",TEXT),true)
	return result

static func _hex(value: Variant, digits: int) -> bool:
	if not value is String or value.length() != digits: return false
	for digit in value.to_lower():
		if digit not in "0123456789abcdef": return false
	return true

func validate_record(id: String, v: Dictionary) -> String:
	var fields = ["schema","view","scan","retention","notes","camera","controls","labels","help","keys","colors","art","background","mode_labels"]
	if v.has("places"):
		var problem := preload("res://scripts/data/place_map_profile.gd").validate(v.places)
		if not problem.is_empty(): return problem
		fields.append("places")
	for field in ["optional_controls","navigation","micromap","text","tooltip","shortcut_labels","discovery","entrance_source","dungeon_reopen","note_style","note_editor","hover_outline"]:
		if v.has(field): fields.append(field)
	if v.get("discovery","triangles") not in ["classic-pieces","triangles"]: return "Unknown dungeon discovery granularity."
	if id != "default" or not D.keys(v,fields) or v.schema != VERSION or not D.IDs.valid_id(v.view) or v.background not in ["stone","solid"]: return "Complete automap profile required."
	if v.get("entrance_source","start") not in ["start","arrival"]: return "Invalid micromap entrance source."
	if v.get("dungeon_reopen","refocus") not in ["refocus","reset"]: return "Invalid dungeon reopen policy."
	if v.get("note_editor","inline") not in ["inline","buttons"]: return "Invalid note editor."
	if not v.get("hover_outline",false) is bool: return "Boolean hover outline required."
	var note: Variant = v.get("note_style",NOTE_STYLE)
	if not D.keys(note,NOTE_STYLE.keys()) or not _hex(note.input,6) or not _hex(note.caret,8): return "Invalid note input RGB or caret RGBA."
	var tip: Variant = v.get("tooltip",TOOLTIP)
	if not D.keys(tip,TOOLTIP.keys()) or not _hex(tip.background,8) or not _hex(tip.ink,6) or not preload("res://scripts/data/casting_rules.gd").number(tip.delay_s,0,10):
		return "Invalid automap tooltip style or delay."
	var captions: Variant = v.get("shortcut_labels",SHORTCUT_LABELS)
	if not D.keys(captions,SHORTCUT_LABELS.keys()): return "Complete automap shortcut captions required."
	for caption in captions.values():
		if not caption is String or caption.strip_edges().is_empty() or caption.length() > 400: return "Invalid automap shortcut caption."
	var nav: Variant = v.get("navigation",NAVIGATION)
	if not D.keys(nav,NAVIGATION.keys()) or nav.mode not in ["cutout","wireframe","transparent"]: return "Invalid automap navigation."
	var speeds := {"fov":[15,65],"top_fov":[5,65],"top_m":[105,300],"turn_dps":[1,180],"pivot_mps":[1,60],"fov_dps":[1,180],"zoom_speed":[0.1,10],"wheel_step":[0.01,0.5]}
	for key in speeds:
		if not preload("res://scripts/data/casting_rules.gd").number(nav[key],speeds[key][0],speeds[key][1]): return "Invalid automap navigation value "+key
	var micro: Variant = v.get("micromap",MICROMAP)
	if not D.keys(micro,MICROMAP.keys()) or not micro.enabled is bool or not micro.qol is bool: return "Invalid micromap settings."
	if not micro.rect is Array or micro.rect.size() != 4: return "Micromap rectangle required."
	for n in micro.rect:
		if not D.N.integer(n,0,320): return "Whole micromap coordinates required."
	if micro.rect[2] < 7 or micro.rect[3] < 7 or micro.rect[0]+micro.rect[2] > 320 or micro.rect[1]+micro.rect[3] > 170: return "Micromap must fit the map panel."
	for color in ["border","inner","yellow","player","entrance"]:
		if not _hex(micro[color],8): return "Eight-digit micromap RGBA required."
	var words: Variant = v.get("text",TEXT)
	if not D.keys(words,TEXT.keys()) and not D.keys(words,TEXT.keys()+PORTAL_TEXT.keys()): return "Complete automap text required."
	for phrase in words.values():
		if not phrase is String or phrase.strip_edges().is_empty() or phrase.length() > 400: return "Invalid automap text."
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
	var optional: Variant = v.get("optional_controls",OPTIONAL_CONTROLS)
	if not optional is Array: return "Automap optional controls must be an array."
	for control in optional:
		if control not in OPTIONAL_CONTROLS or optional.count(control) != 1: return "Unique optional automap controls required."
	var rectangles = {}
	for target: String in CONTROLS:
		if target in OPTIONAL_CONTROLS and target not in optional: continue
		var value: Array = v.controls[target]
		var rect = Rect2(value[0],value[1],value[2],value[3])
		for prior: String in rectangles:
			if not rectangles[prior].intersects(rect): continue
			# DFU's dummy compass panel ends one column inside the grid.
			# Grid is last in the hit order, so x=78 has one recipient.
			if prior == "compass" and target == "grid" and rectangles[prior] == Rect2(3,172,76,17) and rect == Rect2(78,171,27,19): continue
			return "Automap controls cannot overlap each other."
		rectangles[target] = rect
	# Earlier v1 profiles use unmodified keys and Shift for secondary actions.
	var legacy := D.keys(v.keys,COMMANDS)
	if not legacy and not D.keys(v.keys,COMMANDS+SHORTCUTS): return "Complete automap key bindings required."
	var used = {}
	for raw in v.keys.values():
		if not D.N.integer(raw,32,KEY_CODE_MASK | MODIFIERS): return "Invalid automap key."
		var key := int(raw)
		var code := key & KEY_CODE_MASK
		if (key & ~(KEY_CODE_MASK | MODIFIERS)) != 0 or code < 32 or code > KEY_KP_9: return "Invalid automap shortcut."
		if legacy and (key != code or key in [KEY_TAB,KEY_SPACE,KEY_ENTER]): return "Legacy map bindings require plain keys and reserve focus and activation."
		if code in [KEY_ESCAPE,KEY_KP_ENTER,KEY_SHIFT,KEY_CTRL,KEY_ALT,KEY_META,KEY_CAPSLOCK,KEY_NUMLOCK,KEY_SCROLLLOCK] or key == (KEY_MASK_SHIFT | KEY_TAB) or used.has(key): return "Unique map keys required. Escape, Shift-Tab and keypad Enter are reserved."
		if not preload("res://scripts/input/binding_configuration.gd").input_error({"kind":"key","code":code},"keyboard").is_empty(): return "Unsupported automap physical key."
		used[key] = true
	var palette = ["background","current","prior","player","pivot","note","ink"]
	if v.colors is Dictionary and v.colors.has("camera_clear"): palette.append("camera_clear")
	for key: String in PORTAL_COLORS:
		if v.colors is Dictionary and v.colors.has(key): palette.append(key)
	if not D.keys(v.colors,palette) and not D.keys(v.colors,palette+EXTRA_COLORS.keys()): return "Complete automap palette required."
	for value in v.colors.values():
		if not _hex(value,6): return "Six-digit automap RGB colors required."
	if not D.keys(v.art,["frame","grid","compass","compass_strip"]): return "Required automap art targets missing."
	for value in v.art.values():
		if not value is String or not D.IDs.valid_id(value): return "Stable automap image targets required."
	return ""
func _reference_issue(record: Dictionary, field: String, target: String, reason: String) -> Array:
	var owner: Dictionary = record.get("fields",{}).get(field,{})
	var token: String = owner.get("token","")
	return [{"source":DOMAIN,"record":"default","referring":DOMAIN+":profiles#default",
		"target":target,"provider":owner,"reason":reason,"token":token,
		"omittable":not token.is_empty() and not str(owner.get("provider","")).begins_with("@shipped/")}]

# Select at most four target values. The media adapter validates each
# selected file and its exact export join before this candidate can publish.
func reference_targets(_domain: String, resources: Dictionary) -> Array:
	if media == null: return []
	var row: Dictionary = resources.get(DOMAIN+":profiles",{}).get("records",{}).get("default",{})
	var targets := {}
	for target: String in row.get("value",{}).get("art",{}).values():
		targets["targets#"+media.target_declaration(target).id] = true
	return targets.keys()

func validate_references(resources: Dictionary) -> Array:
	var r: Dictionary = resources.get(DOMAIN+":profiles",{}).get("records",{}).get("default",{})
	if r.is_empty() or views == null or not views.available(r.value.view): return _reference_issue(r,"view",r.get("value",{}).get("view",""),"Required automap view unavailable.")
	var place_provider: String = r.value.get("places",{}).get("view","stock.place-maps")
	if place_provider!="stock.place-maps" and not views.available_places(place_provider):
		return _reference_issue(r,"places",place_provider,"Required place map view unavailable.")
	if media == null: return [] # Legacy headless compositions have no media consumer.
	for target: String in r.value.art.values():
		var declared: Dictionary = media.target_declaration(target)
		var override: Dictionary = resources.get("media.assets:targets",{}).get("records",{}).get(declared.id,{})
		if override.get("value",{}).get("type",declared.type) != "image":
			return _reference_issue(r,"art",target,"Required automap image target unavailable: "+target)
		if not override.is_empty(): continue # No fallback decode for an authored winner.
		var required: Dictionary = media.candidate_required_image_extent(resources,target)
		if not required.ok: return _reference_issue(r,"art",target,"Required automap image unavailable: "+target)
	return []

