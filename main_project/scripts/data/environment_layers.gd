extends RefCounted
## AV-010. Names replace individual stock layers. Layout anchors use
## local metres. Listener beds never acquire a world obstruction ray.
const N = preload("res://scripts/data/actor_input_formats.gd")
const Geo = preload("res://scripts/data/geography_inputs.gd")
const STOCK := {
	"rain":{"sounds":[389],"loop":true,"condition":"rain"},
	"night":{"sounds":[6],"loop":true,"condition":"night","gain":0.45},
	"birds":{"sounds":[437,438],"condition":"day"},
	"coast":{"sounds":[439],"loop":true,"condition":"water","gain":0.5},
	"bubbles":{"sounds":[114],"loop":true,"condition":"immersed","area":"any","gain":0.4},
	"cemetery":{"sounds":[113,14,14],"condition":"graveyard","wait":[1,79]},
	"thunder":{"sounds":[348,349,350],"condition":"storm","flash":true}
}
const KEYS := ["sounds","loop","condition","weather","gain","priority","exclusive","layout","area",
	"wait","delay","flash","anchor","enabled","blend","building","flash_delay"]

static func number(n: Variant, maximum: float) -> bool:
	return (n is float or n is int) and is_finite(n) and n>=0 and n<=maximum

static func validate(layers: Variant, profiles: Dictionary) -> String:
	if not layers is Dictionary: return "Expected ambient layers."
	for id: String in layers:
		var d: Variant = layers[id]
		if not id.is_valid_ascii_identifier() or not d is Dictionary: return "Invalid layer "+id
		for field: String in d:
			if field not in KEYS: return "Unknown ambient property "+field
		if not d.get("sounds") is Array or d.sounds.is_empty(): return "Missing ambient sound "+id
		for sound in d.sounds:
			if not preload("res://scripts/av/audio_clip.gd").valid_reference(sound) or sound is Dictionary: return "Invalid sound "+id
		for key in ["loop","flash","enabled"]:
			if not d.get(key,false) is bool: return "Expected ambient switch "+id
		if d.get("loop",false) and (d.sounds.size()!=1 or d.get("flash",false)): return "Ambiguous loop "+id
		if d.get("condition","always") not in ["always","rain","day","night","storm","water","immersed","graveyard"]: return "Unknown ambient condition "+id
		if d.has("weather") and not profiles.has(d.weather): return "Unknown weather for layer "+id
		if d.get("area","exterior") not in ["exterior","building","dungeon","any"]: return "Unknown ambient area "+id
		if d.has("layout") and (not d.layout is String or not Geo.valid_ref(d.layout)): return "Invalid layout "+id
		if not d.get("exclusive","") is String or not N.integer(d.get("priority",0),0,8) or not N.integer(d.get("building",0),0,255): return "Invalid layer priority or building "+id
		var wait: Variant = d.get("wait",[4,34])
		if not wait is Array or wait.size()!=2 or not number(wait[0],86400) or not number(wait[1],86400) or wait[0]<=0 or wait[0]>wait[1]: return "Invalid spot interval "+id
		if not number(d.get("gain",1),2): return "Invalid layer gain "+id
		for key in ["blend","delay","flash_delay"]:
			if not number(d.get(key,0),60): return "Invalid layer timing "+id
		if d.has("anchor"):
			if not d.anchor is Array or d.anchor.size()!=3: return "Invalid anchor "+id
			for value in d.anchor:
				if not (value is int or value is float) or not is_finite(value): return "Invalid anchor coordinate "+id
	return ""

static func eligible(d: Dictionary, view: Dictionary, place: Dictionary, immersed: bool) -> bool:
	if not d.get("enabled",true) or d.get("area","exterior") not in ["any",place.kind]: return false
	if d.has("weather") and view.get("weather")!=d.weather: return false
	if d.has("layout") and d.layout!=place.layout: return false
	if d.has("building") and (place.kind!="building" or d.building!=place.type): return false
	match d.get("condition","always"):
		"day": return view.get("daylight",false) and view.get("profile") in ["Sunny","Cloudy"]
		"night": return not view.get("daylight",true) and view.get("profile") in ["Sunny","Cloudy"]
		"rain": return view.get("profile") in ["Rain","Thunder"]
		"storm": return view.get("profile")=="Thunder"
		"water": return view.get("category")=="Ocean"
		"immersed": return immersed
		"graveyard": return place.type==12
	return true
