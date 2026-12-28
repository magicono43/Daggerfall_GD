extends RefCounted
## Validated fields of the exterior host. Geography, timing and weather have
## separate identities. A timing change cannot change the weather group.
const N = preload("res://scripts/data/actor_input_formats.gd")
const Geo = preload("res://scripts/data/geography_inputs.gd")
const Presentation = preload("res://scripts/data/world_presentation.gd")
const ATMOSPHERE := ["curve","blend","archive","clear_night","stars","image","night_image","frames",
	"fog","fog_range","fog_color","sun_scale","ambient_scale"]
const COST := {"Desert":240,"Desert2":240,"Mountain":220,"Rainforest":200,"Swamp":200,
	"Subtropical":230,"MountainWoods":250,"Woodlands":250,"HauntedWoodlands":250}
const GROUPS := {"Ocean":"Desert","Desert":"Desert","Desert2":"Desert","Mountain":"Mountains",
	"Rainforest":"Jungle","Swamp":"Swamp","Subtropical":"Subtropical","MountainWoods":"Woodlands",
	"Woodlands":"Woodlands","HauntedWoodlands":"Woodlands"}
## DFU 1.1.1 Resources/WeatherTable.json (MIT). Absent outcomes have zero weight.
const ROWS := {
	"Desert":{
		"winter":{"Sunny":75,"Cloudy":15,"Fog":3,"Rain":5,"Thunder":2},
		"spring":{"Sunny":75,"Cloudy":15,"Rain":5,"Thunder":5},
		"summer":{"Sunny":85,"Cloudy":15},
		"fall":{"Sunny":80,"Cloudy":15,"Rain":3,"Thunder":2}},
	"Mountains":{
		"winter":{"Sunny":18,"Cloudy":20,"Overcast":25,"Fog":2,"Snow":35},
		"spring":{"Sunny":30,"Cloudy":23,"Overcast":15,"Fog":2,"Rain":20,"Thunder":10},
		"summer":{"Sunny":45,"Cloudy":25,"Overcast":15,"Rain":10,"Thunder":5},
		"fall":{"Sunny":30,"Cloudy":18,"Overcast":20,"Fog":2,"Rain":20,"Thunder":10}},
	"Jungle":{
		"winter":{"Sunny":15,"Cloudy":20,"Overcast":25,"Fog":3,"Rain":25,"Thunder":12},
		"spring":{"Sunny":20,"Cloudy":15,"Overcast":10,"Fog":3,"Rain":37,"Thunder":15},
		"summer":{"Sunny":35,"Cloudy":20,"Overcast":10,"Rain":25,"Thunder":10},
		"fall":{"Sunny":20,"Cloudy":20,"Overcast":20,"Rain":25,"Thunder":15}},
	"Swamp":{
		"winter":{"Sunny":15,"Cloudy":20,"Overcast":25,"Fog":25,"Snow":15},
		"spring":{"Sunny":10,"Cloudy":10,"Overcast":20,"Fog":20,"Rain":25,"Thunder":15},
		"summer":{"Sunny":25,"Cloudy":15,"Overcast":15,"Fog":15,"Rain":20,"Thunder":10},
		"fall":{"Sunny":15,"Cloudy":15,"Overcast":15,"Fog":20,"Rain":20,"Thunder":15}},
	"Subtropical":{
		"winter":{"Sunny":20,"Cloudy":20,"Overcast":20,"Fog":5,"Rain":25,"Thunder":10},
		"spring":{"Sunny":30,"Cloudy":15,"Overcast":10,"Fog":3,"Rain":27,"Thunder":15},
		"summer":{"Sunny":40,"Cloudy":15,"Overcast":10,"Rain":20,"Thunder":15},
		"fall":{"Sunny":25,"Cloudy":20,"Overcast":15,"Rain":25,"Thunder":15}},
	"Woodlands":{
		"winter":{"Sunny":25,"Cloudy":15,"Overcast":20,"Fog":5,"Snow":25},
		"spring":{"Sunny":35,"Cloudy":15,"Overcast":10,"Fog":5,"Rain":25,"Thunder":10},
		"summer":{"Sunny":60,"Cloudy":20,"Overcast":5,"Rain":10,"Thunder":5},
		"fall":{"Sunny":25,"Cloudy":15,"Overcast":20,"Fog":10,"Rain":20,"Thunder":10}}
}
const SKIES := ["Sunny","Cloudy","Overcast","Fog","Rain","Snow","Thunder"]
const PROFILES := {"Sunny":"Sunny","Cloudy":"Cloudy","Overcast":"Overcast","Fog":"Fog",
	"Rain":"Rain","Snow":"Snow","Thunder":"Thunder"}
const STOCK := {"foot":256,"horse":128,"cart":192,"camp":300,"ocean":51,"inn":5,"wait":0,
	"rounding":"floor","recovery":["health","fatigue","magicka"],"terrain":COST,"weather":ROWS,"groups":GROUPS,
	"schedules":{},"profiles":PROFILES,"intervals":{},"atmosphere":{},"windows":{},"layers":{},"zones":{},"water":{},"closed":[],"camp_allowed":true,"inn_allowed":true}
const BOUNDS := {"foot":[8,4096],"horse":[8,4096],"cart":[8,4096],"camp":[256,4096],
	"ocean":[2,65535],"inn":[0,1000000],"wait":[0,525600]}

static func merge(base: Dictionary, patch: Dictionary) -> Dictionary:
	var result := base.merged(patch,true)
	for key in ["terrain","groups","schedules","weather","profiles","intervals","atmosphere","zones","layers","windows"]:
		if patch.get(key) is Dictionary and base.get(key) is Dictionary:
			result[key] = base[key].merged(patch[key],true)
			if key == "weather":
				for group: String in patch[key]:
					if base[key].has(group) and patch[key][group] is Dictionary:
						result[key][group] = base[key][group].merged(patch[key][group],true)
	return result

static func validate(delta: Variant) -> String:
	if not delta is Dictionary or not STOCK.has_all(delta.keys()): return "Unknown travel policy field."
	var policy := merge(STOCK,delta)
	for key: String in BOUNDS:
		if not N.integer(policy[key],BOUNDS[key][0],BOUNDS[key][1]): return "Invalid travel rate "+key
	if policy.rounding not in ["floor","ceil"]: return "Invalid travel rounding"
	for key in ["camp_allowed","inn_allowed"]:
		if not policy[key] is bool: return "Expected travel switch "+key
	for key in ["recovery","closed"]:
		if not policy[key] is Array: return "Expected travel list "+key
		var seen := {}
		for value in policy[key]:
			if not value is String or seen.has(value): return "Duplicate or invalid travel entry in "+key
			seen[value] = true
			if key=="recovery" and value not in STOCK.recovery: return "Unsupported travel recovery pool "+value
			if key=="closed" and not Geo.valid_ref(value): return "Invalid closed travel site "+value
	for key in ["terrain","groups","schedules","weather","profiles","intervals","atmosphere","zones","layers","windows"]:
		if not policy[key] is Dictionary: return "Expected travel mapping "+key
	for id: String in policy.terrain:
		if id.is_empty() or id=="Ocean" or not N.integer(policy.terrain[id],0,256): return "Invalid travel terrain "+id
	for id: String in policy.groups:
		if id!="Ocean" and not policy.terrain.has(id): return "No travel terrain for "+id
		if not policy.groups[id] is String or not policy.weather.has(policy.groups[id]): return "Unknown weather group for "+id
	for id: String in policy.profiles:
		if not identifier(id) or policy.profiles[id] not in SKIES: return "Invalid weather profile "+id
	var reason := preload("res://scripts/data/environment_layers.gd").validate(policy.layers,policy.profiles)
	if not reason.is_empty(): return reason
	var water: Variant = policy.water
	if not water is Dictionary or not water.keys().all(func(key): return key in ["blend","color","attenuation","fog"]): return "Invalid water presentation."
	if not Presentation.color(water.get("color",[0,0,0])): return "Invalid water tint."
	for field in ["blend","attenuation","fog"]:
		var number: Variant = water.get(field,0)
		if not (number is float or number is int) or not is_finite(number) or number<0 or number>(60 if field=="blend" else 1): return "Invalid water "+field
	for layout: String in policy.zones:
		if not Geo.valid_ref(layout) or not policy.zones[layout] is Array: return "Expected layout exposure zones."
		var openings := 0
		for zone in policy.zones[layout]:
			if not zone is Dictionary or zone.size()!=3+int(zone.has("precipitation")) or not zone.get("exposed") is bool: return "Explicit exposure required."
			if not zone.get("precipitation",false) is bool: return "Expected precipitation switch."
			for end in ["min","max"]:
				if not zone.get(end) is Array or zone[end].size()!=3: return "Expected three zone coordinates."
				for n in zone[end]:
					if not (n is float or n is int) or not is_finite(n) or absf(n)>16777216: return "Invalid zone coordinate."
			for axis in 3:
				if zone.min[axis]>=zone.max[axis]: return "Empty exposure zone."
			if zone.get("precipitation",false):
				openings += 1
				if openings>8 or not zone.exposed: return "Use at most eight exposed precipitation zones per layout."
				for axis in 3:
					var extent := float(zone.max[axis])-float(zone.min[axis])
					if extent<0.5 or extent>(10 if axis==1 else 18): return "Invalid local precipitation extent."
	for id: String in policy.windows:
		var pane: Variant = policy.windows[id]
		if id.is_empty() or not pane is Dictionary or not pane.keys().all(func(k): return k in ["offset","size","optional_image","framed"]): return "Invalid window "+id
		if not pane.get("framed",false) is bool: return "Invalid window frame switch."
		if not pane.get("offset") is Array or pane.offset.size()!=3 or not pane.get("size") is Array or pane.size.size()!=2: return "Window needs a door offset and size."
		for n in pane.offset+pane.size:
			if not (n is int or n is float) or not is_finite(n) or absf(n)>1000: return "Invalid window dimensions."
		if pane.size.min()<=0 or (pane.has("optional_image") and not image_ref(pane.optional_image)): return "Invalid window input."
	for id: String in policy.atmosphere:
		var profile: Variant = policy.atmosphere[id]
		if not policy.profiles.has(id) or not profile is Dictionary or not profile.keys().all(func(key): return key in ATMOSPHERE): return "Invalid atmosphere "+id
		if profile.has("frames"):
			var frames: Variant = profile.frames
			if not frames is Array or frames.size()!=64 or not frames.all(func(n): return N.integer(n,0,63)): return "Invalid sky frame mapping "+id
		if profile.has("fog_color") and not Presentation.color(profile.fog_color): return "Invalid fog color "+id
		if profile.has("fog_range"):
			var distances: Variant = profile.fog_range
			if not Presentation.pair(distances,0,100000) or distances[0]>=distances[1]: return "Invalid fog range "+id
		for key in ["image","night_image"]:
			if profile.has(key) and not image_ref(profile[key]): return "Invalid sky image reference "+id
		if not N.integer(profile.get("archive",0),0,31): return "Invalid sky archive "+id
		for option in ["stars","clear_night"]:
			if not profile.get(option,true) is bool: return "Invalid sky switch "+id
		for option in ["blend","curve","fog","ambient_scale","sun_scale"]:
			if not profile.has(option): continue
			var value: Variant = profile[option]
			var limit := 60 if option in ["blend","curve"] else (1 if option=="fog" else 16)
			if not (value is int or value is float) or not is_finite(value) or value<0 or value>limit or (option=="curve" and value==0): return "Invalid atmosphere "+option
	for group: String in policy.intervals:
		var durations: Variant = policy.intervals[group]
		if not policy.weather.has(group) or not durations is Dictionary or durations.is_empty(): return "Unknown or empty weather schedule "+group
		for id: String in durations:
			var span: Variant = durations[id]
			if not policy.profiles.has(id) or not span is Array or span.size()!=2: return "Invalid duration for "+id
			var first := milliseconds(span[0])
			var last := milliseconds(span[1])
			if first<=0 or last<first or last-first>=0xffffffff: return "Invalid game-hour range for "+id
	for group: String in policy.weather:
		var rows: Variant = policy.weather[group]
		if not identifier(group) or not rows is Dictionary or rows.size()!=4 or not rows.has_all(ROWS.Desert.keys()): return "Missing weather season for "+group
		for season: String in rows:
			var row: Variant = rows[season]
			if not row is Dictionary: return "Invalid weather row "+group
			var total := 0
			for sky: String in row:
				if not policy.profiles.has(sky) or not N.integer(row[sky],0,1000000): return "Invalid weather weight "+sky
				if row[sky]>0 and policy.intervals.has(group) and not policy.intervals[group].has(sky): return "Missing duration for "+group+"/"+sky
				total += int(row[sky])
				if total>0xffffffff: return "Weather row exceeds random range "+group
			if total==0: return "Empty weather row "+group+"/"+season
	for key: String in policy.schedules:
		var hours: Variant = policy.schedules[key]
		var region := key.get_slice("@",0)
		if key.get_slice_count("@")>2 or (key.contains("@") and not ROWS.Desert.has(key.get_slice("@",1))) or (region!="default" and not Geo.valid_ref(region)): return "Invalid daylight region or season "+key
		if not hours is Array or hours.size()!=4 or not hours.all(func(v): return N.integer(v,0,23)) or hours[0]>=hours[1] or hours[2]==hours[3]: return "Invalid dawn, dusk or city lights "+key
	return ""

## The stock dungeon needs no daily draw. A weather-sensitive local cue
## must have a committed selection even on a new indoor start.
static func needs_weather(settings: Dictionary, layout: String) -> bool:
	for zone: Dictionary in settings.zones.get(layout,[]):
		if zone.get("precipitation",false): return true
	for layer: Dictionary in settings.layers.values():
		if not layer.get("enabled",true) or layer.get("area","exterior") not in ["any","dungeon"]: continue
		if layer.get("layout",layout)!=layout or layer.has("building"): continue
		if layer.has("weather") or layer.get("condition") in ["rain","storm","day","night"]: return true
	return false

static func image_ref(ref: Variant) -> bool:
	const IDs = preload("res://scripts/mod/package_library.gd")
	return ref is Dictionary and ref.size()==2 and IDs.valid_id(ref.get("provider")) and IDs.valid_id(ref.get("key"))

static func images(travel: Dictionary) -> Dictionary:
	var result := {}
	for id: String in travel.get("atmosphere",{}):
		var profile: Dictionary = travel.atmosphere[id]
		for key in ["image","night_image"]:
			if profile.has(key): result["travel.atmosphere."+id+"."+key] = profile[key]
	return result

static func identifier(id: String) -> bool:
	return id.length()<=96 and id.replace("-","_").is_valid_ascii_identifier() and id!="m2-interior" and id!="pending"

static func milliseconds(hours_: Variant) -> int:
	if not (hours_ is float or hours_ is int): return -1
	var ms := float(hours_)*3600000.0
	if not is_finite(ms) or ms<0.99999999 or ms>9007199254740991.0 or absf(ms-roundf(ms))>0.000001: return -1
	return roundi(ms)

static func references(delta: Dictionary) -> Dictionary:
	var result := {}
	for site: String in delta.get("closed",[]): result[site] = "location"
	for key: String in delta.get("schedules",{}):
		var region := key.get_slice("@",0)
		if region!="default": result[region] = "region"
	return result

static func layout_references(delta: Dictionary) -> Dictionary:
	var paths := {}
	for layout: String in delta.get("zones",{}): paths["travel.zones."+layout] = layout
	for id: String in delta.get("layers",{}):
		var layer: Dictionary = delta.layers[id]
		if layer.has("layout"): paths["travel.layers."+id] = layer.layout
	return paths

static func hours(policy: Dictionary, region: String, season: String) -> Array:
	for key in [region+"@"+season,region,"default@"+season,"default"]:
		if policy.schedules.has(key): return policy.schedules[key]
	return [6,18,17,8]
