extends RefCounted
## Terrain v1 has no executable hooks. Heights and local rectangles are metres.
const Geo = preload("res://scripts/data/geography_inputs.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
const IDs = preload("res://scripts/mod/package_library.gd")
const Routes = preload("res://scripts/world/arrival_routes.gd")
const VERSION := "terrain-v1"
const SIDE := 32
const STEP := Routes.PIXEL_METRES / SIDE
const SEASONS := ["winter","spring","summer","fall"]
const SURFACES := ["water","land","rock","beach"]

static func number(n: Variant, minimum: float, maximum: float) -> bool:
	return (n is float or n is int) and is_finite(float(n)) and n >= minimum and n <= maximum

static func _exact(v: Dictionary, fields: Array) -> bool:
	return v.size() == fields.size()+3 and v.has_all(fields)

static func window_error(w: Variant) -> String:
	if not w is Dictionary or w.size() != 4 or not w.has_all(["radius","capacity","inactive","rows_per_tick"]):
		return "Expected radius, capacity, inactive and rows_per_tick in window."
	if not N.integer(w.radius,0,8) or not N.integer(w.capacity,1,128) or not N.integer(w.inactive,0,127) or not N.integer(w.rows_per_tick,1,SIDE):
		return "Expected integral window radius 0–8, capacity 1–128, inactive 0–127 and rows_per_tick 1–32."
	if w.inactive >= w.capacity: return "Window inactive limit must leave room for the host."
	return ""

static func _list(values: Variant, choices := []) -> bool:
	if not values is Array: return false
	var seen := {}
	for entry: Variant in values:
		if not entry is String or seen.has(entry): return false
		if choices.is_empty():
			if not Geo.valid_ref(entry): return false
		elif entry not in choices: return false
		seen[entry] = true
	return true

## Only reviewed classic water inputs. Empty lists explicitly disable a class.
## A half-tile bank must remain walkable even at a diagonal corner.
static func street_water_error(value: Variant) -> String:
	if not value is Dictionary or value.size()!=5 or value.get("mode")!="surface-only" or not number(value.get("full_m"),0.05,1.6) or not number(value.get("shallow_m"),0.05,value.full_m):
		return "Expected surface-only street water and ordered bank depths 0.05–1.6 m."
	var seen := {}
	for key: String in ["full","shallow"]:
		if not value.get(key) is Array: return "Expected full and shallow street water record lists."
		for record in value[key]:
			if not N.integer(record,0,55) or int(record) not in [0,5,6,8,20,21,23,30,31,33,34,35,36,49] or seen.has(int(record)):
				return "Use a verified classic street water record once across both lists."
			seen[int(record)] = true
	return ""

static func validate(v: Dictionary) -> String:
	if v.get("schema") != VERSION or not v.get("kind") is String or not v.get("provenance") is String or v.provenance.strip_edges().is_empty():
		return "Versioned terrain record and provenance required."
	match v.kind:
		"profile":
			var fields := SURFACES+["seed","coarse_m","local_m","detail_m","sea_m","beach_m","rock_m","blend_m","clearance_m"]
			if v.has("street_water"):
				fields.append("street_water")
				var issue := street_water_error(v.street_water)
				if not issue.is_empty(): return issue
			if v.has("window"):
				fields.append("window")
				var error := window_error(v.window)
				if not error.is_empty(): return error
			if not _exact(v,fields): return "Complete terrain profile required."
			if not N.integer(v.seed,0,2147483647) or not number(v.coarse_m,0.01,64) or not number(v.local_m,0,64) or not number(v.detail_m,0,128): return "Expected integral seed, positive coarse scale and finite local/detail scales."
			if not number(v.sea_m,-4096,32768) or not number(v.beach_m,0,4096) or not number(v.rock_m,v.sea_m+v.beach_m,65536): return "Invalid sea datum, beach band or rock elevation."
			if not number(v.blend_m,0,512) or not number(v.clearance_m,0,512): return "Blend and clearance must be 0 to 512 metres."
			for key: String in SURFACES:
				if not Geo.valid_ref(v[key]): return "Expected stable surface reference."
		"surface":
			if not _exact(v,["appearance"]) or not Geo.valid_ref(v.appearance): return "Surface requires an appearance reference."
		"appearance":
			if not _exact(v,["tile","turns","material","transition"]) or not N.integer(v.tile,0,65535) or not N.integer(v.turns,0,3) or not IDs.valid_id(v.material) or not IDs.valid_id(v.transition): return "Expected tile, quarter turns and named material/transition."
		"plant":
			if not _exact(v,["behavior","habitat","climates","surfaces","height_m","max_slope_deg","density","weight","variants","seasons"]) or v.behavior != "decorative":
				return "Only decorative plants are supported. Required collision, harvesting and other gameplay dependencies are unavailable."
			if v.habitat not in ["land","shore","aquatic"] or not _list(v.climates) or not _list(v.surfaces) or not _list(v.seasons,SEASONS): return "Invalid habitat, eligibility or season."
			if not v.height_m is Array or v.height_m.size() != 2 or not number(v.height_m[0],-4096,65536) or not number(v.height_m[1],v.height_m[0],65536) or not number(v.max_slope_deg,0,90): return "Invalid elevation band or slope in degrees."
			if not number(v.density,0,1) or not N.integer(v.weight,1,1000000) or not N.integer(v.variants,1,65535): return "Expected probability, positive weight and visual variant count."
		"edit":
			return _edit(v)
		_: return "Unknown terrain record type."
	return ""

static func _edit(v: Dictionary) -> String:
	if not _exact(v,["pixel","rect_m","site","priority","blend_m","channels"]) or not v.pixel is Array or v.pixel.size() != 2 or not v.rect_m is Array or v.rect_m.size() != 4: return "Expected pixel and east/south rectangle in metres."
	if v.site != "" and not Geo.valid_ref(v.site): return "Supply a site reference or an empty string for an independent feature."
	for i in 2:
		if not N.integer(v.pixel[i],-1000000,999999) or not number(v.rect_m[i],0,Routes.PIXEL_METRES) or not number(v.rect_m[i+2],0,Routes.PIXEL_METRES) or v.rect_m[i] >= v.rect_m[i+2]: return "Invalid pixel or half-open rectangle."
	if not N.integer(v.priority,-32768,32767) or not number(v.blend_m,0,512) or not v.channels is Dictionary or v.channels.is_empty(): return "Expected priority, margin and explicit channels."
	if v.blend_m > 0 and not v.channels.has("height_m"): return "Only height edits have blend margins."
	for key: String in v.channels:
		var effect: Variant = v.channels[key]
		match key:
			"height_m":
				if not number(effect,-4096,65536): return "Invalid target height."
			"surface","appearance":
				if not Geo.valid_ref(effect): return "Expected typed assignment."
			"exclude":
				if effect != true: return "Exclusions compose by union."
			"water":
				if not effect is Dictionary or effect.size() != 3 or not IDs.valid_id(effect.get("reference")) or not number(effect.get("level_m"),-4096,65536) or effect.get("mode") not in ["depth-enabled","surface-only"]: return "Explicit water reference, level and semantics required."
			_: return "Unsupported terrain edit channel."
	return ""
