extends RefCounted
const DEFAULTS := {"audio/effects_percent":100.0,"audio/mute":false,"audio/world_muffling":false}
var settings: RefCounted
func declare_settings(owner: RefCounted) -> void:
	settings = owner
	for key in DEFAULTS: owner.declare(key,DEFAULTS[key],typeof(DEFAULTS[key]),"live",func(v: Variant): return valid(key,v))
static func valid(key: String, v: Variant) -> bool:
	if not DEFAULTS.has(key) or typeof(v) != typeof(DEFAULTS[key]): return false
	return is_finite(v) and v >= 0 and v <= 100 if key == "audio/effects_percent" else true
func value(key: String) -> Variant:
	return settings.effective.get(key,DEFAULTS[key]) if settings != null else DEFAULTS[key]
func select(key: String, v: Variant) -> Dictionary:
	if settings == null or not valid(key,v): return {"ok":false,"application":"rejected"}
	return settings.apply({key:v},func(values: Dictionary): return values.size() == 1 and valid(key,values[key]))
func message(r: Dictionary) -> String:
	return "Sound preference rejected." if r.get("application") != "accepted" else "Sound preference saved." if r.ok else "Sound preference applied, not saved. Retry Save."

func dispose() -> void:
	settings = null
