extends RefCounted
## Validated fields of the exterior host. Geography, timing and weather have
## separate identities. A timing change cannot change the weather group.
const N = preload("res://scripts/data/actor_input_formats.gd")
const Geo = preload("res://scripts/data/geography_inputs.gd")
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
const STOCK := {"foot":256,"horse":128,"cart":192,"camp":300,"ocean":51,"inn":5,"wait":0,
	"rounding":"floor","recovery":["health","fatigue","magicka"],"terrain":COST,"weather":ROWS,"groups":GROUPS,
	"schedules":{},"closed":[],"camp_allowed":true,"inn_allowed":true}
const BOUNDS := {"foot":[8,4096],"horse":[8,4096],"cart":[8,4096],"camp":[256,4096],
	"ocean":[2,65535],"inn":[0,1000000],"wait":[0,525600]}

static func merge(base: Dictionary, patch: Dictionary) -> Dictionary:
	var result := base.merged(patch,true)
	for key in ["terrain","groups","schedules","weather"]:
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
	for key in ["terrain","groups","schedules","weather"]:
		if not policy[key] is Dictionary: return "Expected travel mapping "+key
	for id: String in policy.terrain:
		if id.is_empty() or id=="Ocean" or not N.integer(policy.terrain[id],0,256): return "Invalid travel terrain "+id
	for id: String in policy.groups:
		if id!="Ocean" and not policy.terrain.has(id): return "No travel terrain for "+id
		if not policy.groups[id] is String or not policy.weather.has(policy.groups[id]): return "Unknown weather group for "+id
	for group: String in policy.weather:
		var rows: Variant = policy.weather[group]
		if group.is_empty() or not rows is Dictionary or rows.size()!=4 or not rows.has_all(ROWS.Desert.keys()): return "Missing weather season for "+group
		for season: String in rows:
			var row: Variant = rows[season]
			if not row is Dictionary: return "Invalid weather row "+group
			var total := 0
			for sky: String in row:
				if sky not in SKIES or not N.integer(row[sky],0,1000000): return "Invalid weather weight "+sky
				total += int(row[sky])
			if total==0: return "Empty weather row "+group+"/"+season
	for key: String in policy.schedules:
		var hours: Variant = policy.schedules[key]
		var region := key.get_slice("@",0)
		if key.get_slice_count("@")>2 or (key.contains("@") and not ROWS.Desert.has(key.get_slice("@",1))) or (region!="default" and not Geo.valid_ref(region)): return "Invalid daylight region or season "+key
		if not hours is Array or hours.size()!=4 or not hours.all(func(v): return N.integer(v,0,23)) or hours[0]>=hours[1] or hours[2]==hours[3]: return "Invalid dawn, dusk or city lights "+key
	return ""

static func references(delta: Dictionary) -> Dictionary:
	var result := {}
	for site: String in delta.get("closed",[]): result[site] = "location"
	for key: String in delta.get("schedules",{}):
		var region := key.get_slice("@",0)
		if region!="default": result[region] = "region"
	return result

static func hours(policy: Dictionary, region: String, season: String) -> Array:
	for key in [region+"@"+season,region,"default@"+season,"default"]:
		if policy.schedules.has(key): return policy.schedules[key]
	return [6,18,17,8]
