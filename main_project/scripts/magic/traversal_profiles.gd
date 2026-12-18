extends RefCounted
## Validated DATA parameters; MAGIC authorizes, MOVE performs physical travel.
const ACTIONS := ["slow-fall","levitation","water-walking","water-breathing","climbing","jumping"]
const D = preload("res://scripts/magic/definitions.gd")
static func components(_action: String) -> Array: return ["duration"]
static func validate(p: Dictionary) -> String:
	var t: Variant = p.get("traversal")
	if p.action in ["slow-fall","levitation"]:
		if not D.keys(t,["speed"]) or not (t.speed is float or t.speed is int) or not is_finite(float(t.speed)) or t.speed <= 0.0 or t.speed > 100.0: return "Traversal requires a finite positive physical speed <=100 metres/second."
	elif p.action in ["climbing","jumping"]:
		if not D.keys(t,["mode"]) or t.mode != "enhanced": return "Expected the MOVE enhanced capability."
	elif p.action == "water-walking":
		if not D.keys(t,["mode"]) or t.mode != "swim-walk-speed": return "Qualified Water Walking replaces swim speed; solid surface profiles require another MOVE adapter."
	elif p.action == "water-breathing":
		if not D.keys(t,["reserve"]) or t.reserve not in ["full-on-last-end","preserve"]: return "Explicit supported breath transition policy required."
	else: return "Unknown traversal family."
	return ""
