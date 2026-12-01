extends RefCounted
## Transport conversion for owner-validated records. Only runtime envelope fields
## change; IDs, assigned outcomes and opaque foreign receipts remain untouched.
const SCOPE := "native-session"
const Plain = preload("res://scripts/save/bounded_json.gd")

static func strings(value: Variant) -> Variant:
	if value is Dictionary:
		var result := {}
		for key in value: result[str(key)] = strings(value[key])
		return result
	if value is Array:
		var result := []
		for entry in value: result.append(strings(entry))
		return result
	return str(value) if value is StringName else value

static func rebind(value: Variant, from_scope: String, to_scope: String, from_content: int, to_content: int) -> Variant:
	if value is Dictionary:
		var result := {}
		for raw_key in value:
			var key := str(raw_key)
			var child: Variant = value[raw_key]
			if key == "session" and child == from_scope: result[key] = to_scope
			elif key == "content" and typeof(child) == TYPE_INT and child == from_content: result[key] = to_content
			elif key in ["receipt","policy","provenance"]: result[key] = strings(child)
			else: result[key] = rebind(child,from_scope,to_scope,from_content,to_content)
		return result
	if value is Array:
		var result := []
		for entry in value: result.append(rebind(entry,from_scope,to_scope,from_content,to_content))
		return result
	return value

static func finite_vector(value: Variant, extent := 1000000.0) -> bool:
	return value is Array and value.size() == 3 and value.all(func(n): return typeof(n) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(n)) and absf(float(n)) <= extent)

static func vector(value: Vector3) -> Array:
	return [value.x,value.y,value.z]

static func unpack(value: Array) -> Vector3:
	return Vector3(float(value[0]),float(value[1]),float(value[2]))

## LOC request tickets are runtime capabilities. Only the stable layout crosses
## transport; the actual ready LOC owner must supply the new scoped ticket.
static func geometry_records(value: Variant, scope: String, content: int) -> Variant:
	return Plain.normalize(rebind(_geometry(value,{},true),scope,SCOPE,content,0))

static func bind_geometry(value: Variant, scope: String, content: int, layouts: Dictionary) -> Variant:
	return rebind(_geometry(value,layouts,false),SCOPE,scope,0,content)

static func _geometry(value: Variant, layouts: Dictionary, portable: bool) -> Variant:
	if value is Dictionary:
		var result := {}
		for key in value:
			var child: Variant = value[key]
			if key in ["receipt","policy","provenance"]: result[key] = strings(child)
			elif portable and key in ["layout_ticket","ticket"] and child is Dictionary and child.get("request",{}).has("layout"):
				result[key] = {"layout":child.request.layout}
			elif not portable and key in ["layout_ticket","ticket"] and child is Dictionary and child.size() == 1 and child.has("layout"):
				result[key] = layouts.get(child.layout,{}).duplicate(true)
			else: result[key] = _geometry(child,layouts,portable)
		return result
	if value is Array:
		var result := []
		for child in value: result.append(_geometry(child,layouts,portable))
		return result
	return value
