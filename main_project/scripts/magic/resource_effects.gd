extends RefCounted
## Explicit effect input units -> authoritative CHAR pool units. Conversion occurs
## after numeric admission scaling and once only, before typed intake/transfer.
const D = preload("res://scripts/magic/definitions.gd")
const Math = preload("res://scripts/rule/effect_health_math.gd")
const POOLS := ["health","fatigue","magicka"]
static func pool(profile: Dictionary) -> String: return profile.get("pool","health")
static func input_unit(profile: Dictionary) -> String: return profile.get("unit","points")
static func unit(profile: Dictionary) -> String: return "internal-64" if pool(profile) == "fatigue" else "points"
static func multiplier(profile: Dictionary) -> int: return 64 if pool(profile) == "fatigue" and input_unit(profile) == "display-points" else 1
static func reason(profile: Dictionary) -> String:
	if profile.has("pool") != profile.has("unit"): return "Resource pool and explicit input unit must be declared together."
	if pool(profile) not in POOLS: return "Supported current resource pool required."
	if input_unit(profile) not in (["display-points","internal-64"] if pool(profile) == "fatigue" else ["points"]): return "Resource input unit must match its pool."
	return ""
static func to_intake(amount: int, profile: Dictionary) -> Dictionary:
	var why := reason(profile)
	if not why.is_empty() or amount < 0 or amount > Math.LIMIT/multiplier(profile): return {"ok":false,"kind":"unsafe_resource_amount","reason":why if not why.is_empty() else "Converted resource magnitude exceeds CHAR's supported domain."}
	return {"ok":true,"amount":amount*multiplier(profile),"pool":pool(profile),"unit":unit(profile)}
static func magnitude_bound(entry: Dictionary, level: int, profile: Dictionary) -> bool:
	if not entry.settings.has("magnitude") or not Math.magnitude_bound(entry.settings.magnitude,level): return false
	var m: Dictionary = entry.settings.magnitude
	return to_intake(Math.magnitude(m,level,int(m.base_max),int(m.plus_max)),profile).ok
