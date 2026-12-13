extends RefCounted
## Shared creation schema facts. No session, view or draft lifetime dependency.
const SECTIONS = ["race","gender","class_method","questionnaire","class","custom","biography_method","biography","name","face","attributes","skills","reflexes"]

static func plain(value: Variant, depth := 0) -> bool:
	if depth > 24: return false
	match typeof(value):
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_STRING: return true
		TYPE_ARRAY:
			if value.size() > 4096: return false
			for child in value:
				if not plain(child,depth+1): return false
			return true
		TYPE_DICTIONARY:
			if value.size() > 4096: return false
			for key in value:
				if typeof(key) not in [TYPE_STRING,TYPE_STRING_NAME] or not plain(value[key],depth+1): return false
			return true
	return false # Fractions, floats, objects, recursive/opaque values are not draft facts.

static func exact_numbers(value: Variant) -> Variant:
	# DATA schema validates integral JSON values before this narrow conversion.
	if value is float: return int(value) if is_finite(value) and value == floor(value) else value
	if value is Dictionary:
		var result := {}
		for key in value: result[key] = exact_numbers(value[key])
		return result
	if value is Array:
		var result: Array = []
		for child in value: result.append(exact_numbers(child))
		return result
	return value
