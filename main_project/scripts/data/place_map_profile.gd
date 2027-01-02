extends RefCounted
## Optional groups on loc.automap:profiles#default. All controls use the
## same 320x200 coordinates for rendering, pointer hits and focus.
const Paths = preload("res://scripts/mod/package_library.gd")
const Numbers = preload("res://scripts/data/actor_input_formats.gd")
const GROUPS := ["dungeons","temples","homes","towns"]
const FILTERS := ["towns","towns","towns","homes","dungeons","temples","towns","dungeons","homes","temples","dungeons","homes","dungeons","dungeons"]
const TYPES := ["City","Hamlet","Village","Farm","Labyrinth","Temple","Tavern","Keep","Estate","Cult","Ruin","House","Graveyard","Coven"]
const COLORS := {"ground":"534a3c","road":"776950","common":"453c28","shop":"be5518","temple":"457dc3","tavern":"557530","landmark":"889475","player":"ff2525","entrance":"41f69c","selected":"ffde63","quest":"82dcff","ink":"f4d873","pin":"e3b490","identify":"a3270f"}
const KEYS := {"left":KEY_LEFT,"right":KEY_RIGHT,"forward":KEY_UP,"backward":KEY_DOWN,"zoom_in":KEY_EQUAL,"zoom_out":KEY_MINUS,"recenter":KEY_HOME,"inspect":KEY_I,"find":KEY_F,"list":KEY_L,"world":KEY_W,"detail":KEY_D,"rotate_left":KEY_Q,"rotate_right":KEY_E,"label":KEY_N,"town":KEY_T,"at":KEY_A}
const LAYERS := {"roads":false,"landmarks":true,"labels":true,"details":false}
const SYMBOLS := {"pin":"square","entrance":"diamond","selected":"ring","quest":"diamond"}
const TOWN := {"recenter":[3,171,74,19],"detail":[78,171,27,19],"forward":[105,171,21,19],"backward":[126,171,21,19],"left":[149,171,21,19],"right":[170,171,21,19],"rotate_left":[193,171,21,19],"rotate_right":[214,171,21,19],"zoom_in":[237,171,21,19],"zoom_out":[258,171,21,19],"exit":[281,171,28,19],"town":[2,2,41,11],"inspect":[45,2,44,11],"label":[91,2,40,11]}
const REGION := {"find":[3,175,45,11],"at":[3,186,45,11],"dungeons":[50,175,99,11],"temples":[50,186,99,11],"homes":[149,175,80,11],"towns":[149,186,80,11],"horizontal":[231,176,22,20],"vertical":[254,176,22,20],"exit":[278,175,39,22],"world":[1,1,39,10],"list":[42,1,29,10],"zoom_out":[279,1,11,10],"zoom_in":[292,1,11,10],"recenter":[305,1,13,10]}
const TRIP_KEYS := {"begin":KEY_B,"exit":KEY_E,"speed":KEY_S,"transport":KEY_T,"lodging":KEY_N}
const TRIP := {"begin":[222,98,48,10],"exit":[222,112,48,10],"cautious":[50,51,108,9],"reckless":[50,61,108,9],"foot":[163,51,108,9],"ship":[163,61,108,9],"inn":[50,83,108,9],"camp":[163,83,108,9]}
const DEFAULTS := {"region_first":false,"extra_controls":false,"pointer_borders":false,"outlines":true,"identify_ms":500,
	"trip_details":false,"trip_sun_warning":false,"trip_progress":false,"trip_tick_ms":50,
	"road_records":[46,47,55],
	"view":"stock.place-maps","allow_indoor_browsing":false,"scope":"region","matching":"near","ranking":"prefix","limit":64,"filters":{},"translations":{},"components":{},"colors":COLORS,"symbols":SYMBOLS,"trip_keys":TRIP_KEYS,"trip":TRIP,"keys":KEYS,"layers":LAYERS,"town":TOWN,"region":REGION}
const TEXT := {"travel_question":"Do you wish to travel to","travel_target":"{place}?",
	"find_prompt":"Enter name of place : ","switch":"Switch To: {region} Region","empty":"Enter a name to search.","missing":"Place not found.","narrow":"First {limit} matches. Narrow your search.","known":"Known destination","unavailable":"Travel is unavailable.","lost":"This destination is no longer available.","layout":"No local map is available.","elsewhere":"You are elsewhere.","indoors":"You are indoors.","entrance":"Entrance","clue":"You have a clue in this region.","unknown":"No name recorded.","rejected":"Enter a label of 1 to 80 characters.","town":"Towns","parent":"Town Map","label":"Label","inspect":"Inspect","list":"List","world":"World","find":"Find","at":"At","region":"Region","save":"Save","clear":"Clear","cancel":"Cancel","back":"Back","ok":"OK","exit":"Exit","dungeons":"Dungeons","temples":"Temples","homes":"Homes","towns":"Towns","all":"All regions","place":"Place","basic":"Basic","detailed":"Detailed","detail":"Detail","recenter":"Recenter","forward":"Pan north","backward":"Pan south","left":"Pan left","right":"Pan right","zoom_in":"Zoom in","zoom_out":"Zoom out","rotate_left":"Rotate left","rotate_right":"Rotate right","horizontal":"East / West","vertical":"North / South","repair":"The selected map display is unavailable.","builtin":"Use built-in map","choose":"Choose a place","location":"Location","pan":"Pan","previous":"Previous","next":"Next","sale":"House for Sale",
	"travel_failed":"Travel could not be completed. Retry to continue.",
	"departing":"Setting out...",
	"travelling":"Travelling... {minutes} / {total} minutes",
	"preparing":"Preparing your arrival...",
	"interrupted":"Your journey was interrupted.",
	"same_cell":"You are already in this area.",
	"movement":"You cannot travel right now.",
	"options":"This method of travel is unavailable.",
	"threat":"You cannot travel with enemies nearby.",
	"approach":"No safe approach is known.",
	"route_missing":"This route is missing travel information.",
	"no_path":"There is no overland route.",
	"incomplete":"No route could be confirmed.",
	"overflow":"This trip exceeds the available time.",
	"tender":"Your carried gold cannot be used.",
	"changed":"Your travel arrangements have changed. Review them before setting out.",
	"funds":"You do not have enough gold.",
	"warning":"You are not well and may not survive an extended period of travel. Do you still wish to continue with the fast travel ?",
	"sunlight":"You cannot initiate fast travel during the day.",
	"sun":"You will be exposed to sunlight during this journey.",
	"illness":"Disease or poison may progress during travel.",
	"ship":"Travel by ship is unavailable.",
	"travel_indoors":"You cannot travel while indoors.",
	"yes":"Yes",
	"no":"No",
	"trip_time":"{place}   {minutes} minutes",
	"trip_inns":"Inns   {slots} x {rate} gold   ({waived} waived)",
	"trip_camp":"Camping   0 gold",
	"trip_funds":"Carried gold   {funds}     Due   {gold}",
	"trip_wait":"Includes {wait} minutes waiting outdoors.",
	"trip_sun":"Continue with this journey?"}

static func settings(value: Dictionary) -> Dictionary:
	var result := DEFAULTS.merged(value,true)
	for group in ["colors","symbols","keys","layers","town","region","trip_keys","trip"]:
		result[group] = DEFAULTS[group].merged(value.get(group,{}),true)
	return result

static func localized(values: Dictionary, locale: String) -> Dictionary:
	return values.get(locale,values.get(locale.replace("-","_").get_slice("_",0),values.get("default",{})))

static func text(settings_: Dictionary, locale: String) -> Dictionary:
	return TEXT.merged(localized(settings_.translations,locale),true)

static func group(settings_: Dictionary, type: int) -> String:
	return settings_.filters.get(str(type),FILTERS[type] if type>=0 and type<FILTERS.size() else "homes")

static func validate(v: Variant) -> String:
	if not v is Dictionary: return "Expected place map settings."
	for key: String in v:
		if not DEFAULTS.has(key) or (DEFAULTS[key] is Dictionary and not v[key] is Dictionary): return "Invalid place map field "+key
		if key in ["colors","symbols","keys","layers","town","region","trip_keys","trip"]:
			for id: String in v[key]:
				if not DEFAULTS[key].has(id): return "Unknown map control or symbol "+id
	var s := settings(v)
	for flag in ["trip_details","trip_sun_warning","trip_progress","allow_indoor_browsing","region_first","extra_controls","pointer_borders","outlines"]:
		if not s[flag] is bool: return "Expected boolean "+flag+"."
	if not Numbers.integer(s.trip_tick_ms,0,5000): return "Invalid map trip_tick_ms."
	if not Numbers.integer(s.identify_ms,100,5000): return "Invalid map identify_ms."
	if not Paths.valid_id(s.view) or s.scope not in ["region","world"] or s.matching not in ["near","prefix","exact"] or s.ranking not in ["prefix","similarity"] or not Numbers.integer(s.limit,1,256): return "Invalid map provider, search scope, ranking or limit."
	for key: String in s.filters:
		if not key.is_valid_int() or str(int(key))!=key or not Numbers.integer(int(key),0,31) or s.filters[key] not in GROUPS: return "Invalid map filter "+key
	for key: String in s.colors:
		var color: Variant = s.colors[key]
		if not color is String or color.length()!=6 or not ("0x"+color).is_valid_hex_number(true): return "Expected six-digit map color "+key
	for shape in s.symbols.values():
		if shape not in ["square","diamond","ring","cross"]: return "Unknown place symbol."
	for enabled in s.layers.values():
		if not enabled is bool: return "Expected enabled map layers."
	if not s.road_records is Array or s.road_records.is_empty() or s.road_records.size()>64:
		return "Expected 1 to 64 map road_records."
	var records := {}
	for value in s.road_records:
		if not Numbers.integer(value,0,63) or records.has(int(value)):
			return "Expected unique map road_records from 0 to 63."
		records[int(value)] = true
	for shortcuts in [s.keys,s.trip_keys]:
		var seen := {}
		for code in shortcuts.values():
			if not Numbers.integer(code,32,KEY_KP_9) or int(code) in [KEY_ESCAPE,KEY_TAB,KEY_ENTER,KEY_KP_ENTER] or seen.has(int(code)) or OS.get_keycode_string(int(code)).is_empty(): return "Invalid or conflicting place shortcut."
			seen[int(code)] = true
	for field in ["translations","components"]:
		for locale: String in s[field]:
			var table: Variant = s[field][locale]
			if not table is Dictionary or locale.strip_edges().is_empty(): return "Expected map localization table."
			for key: String in table:
				if field=="translations" and not TEXT.has(key) and key not in TYPES: return "Unknown map text "+key
				if key.is_empty() or not table[key] is String or table[key].strip_edges().is_empty() or table[key].length()>256 or table[key].contains("\n"): return "Invalid map text "+key
				for marker in (["%ef","%cn","%rt"] if field=="components" else ["{region}","{limit}","{minutes}","{total}","{place}","{rate}","{slots}","{waived}","{wait}","{gold}","{funds}"]):
					if table[key].count(marker)!=(key if field=="components" else TEXT.get(key,"")).count(marker): return "Incompatible map marker "+marker
	for group_id in ["town","region","trip"]:
		var rects := []
		for id: String in s[group_id]:
			var box: Variant = s[group_id][id]
			if not box is Array or box.size()!=4 or not box.all(func(x): return Numbers.integer(x,0,320)): return "Invalid map rectangle "+id
			var rect := Rect2(box[0],box[1],box[2],box[3])
			if not rect.has_area() or not Rect2(0,0,320,200).encloses(rect): return "Map control outside frame "+id
			if group_id=="trip" and s.trip_details and rect.intersects(Rect2(49,128,223,43)): return "Map control overlaps trip details "+id
			for other: Rect2 in rects:
				if rect.intersects(other): return "Overlapping map control "+id
			rects.append(rect)
	return ""
