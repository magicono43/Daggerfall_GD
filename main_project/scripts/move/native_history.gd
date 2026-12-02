extends RefCounted
## Retained takeoff gait directions and inherited velocities are owner vectors,
## never engine handles. Keep both through the plain native movement record.
const TAG := "$move.direction2"
const VELOCITY := "$move.velocity3"
static func encode(value: Variant) -> Variant:
	if value is Vector2: return {TAG:[value.x,value.y]}
	if value is Vector3: return {VELOCITY:[value.x,value.y,value.z]}
	if value is Dictionary:
		var result := {}
		for key in value: result[str(key)] = encode(value[key])
		return result
	if value is Array:
		var result := []
		for child in value: result.append(encode(child))
		return result
	return value
static func valid(value: Variant) -> bool:
	if value is Dictionary:
		if value.has(TAG):
			return value.size() == 1 and value[TAG] is Array and value[TAG].size() == 2 and value[TAG].all(func(n): return typeof(n) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(n)) and absf(float(n)) <= 1.0)
		if value.has(VELOCITY):
			var components: Variant = value[VELOCITY]
			if value.size() != 1 or not components is Array or components.size() != 3 or not components.all(func(n): return typeof(n) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(n)) and absf(float(n)) <= 1000.0): return false
			# Matches MOVE's inherited support-velocity envelope, in metres/second.
			return Vector3(float(components[0]),float(components[1]),float(components[2])).length() <= 1000.0
		for child in value.values():
			if not valid(child): return false
	elif value is Array:
		for child in value:
			if not valid(child): return false
	return true
static func decode(value: Variant) -> Variant:
	if value is Dictionary:
		if value.has(TAG): return Vector2(float(value[TAG][0]),float(value[TAG][1]))
		if value.has(VELOCITY): return Vector3(float(value[VELOCITY][0]),float(value[VELOCITY][1]),float(value[VELOCITY][2]))
		var result := {}
		for key in value: result[key] = decode(value[key])
		return result
	if value is Array:
		var result := []
		for child in value: result.append(decode(child))
		return result
	return value
