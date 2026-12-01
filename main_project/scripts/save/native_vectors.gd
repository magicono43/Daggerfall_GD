extends RefCounted
## Owner-record codec for retained geometric evidence, never runtime handles.
## Only Vector3 is admitted; Shape/RID/Object/callback values remain rejected by
## the bounded plain validator. LOC tickets carry stable layout identity only.
const Context = preload("res://scripts/save/native_context.gd")
const Plain = preload("res://scripts/save/bounded_json.gd")
const TAG := "$move.vector3"
const LAYOUT := "$loc.layout"

static func encode(value: Variant) -> Variant:
	if value is Vector3: return {TAG:Context.vector(value)}
	if value is Dictionary:
		if value.get("request") is Dictionary and value.request.has("layout") and value.request.has("content_ticket") and value.request.has("core_ticket"): return {LAYOUT:value.request.layout}
		var result := {}
		var provenance: bool = value.get("provider") is String and value.get("file") is String and value.get("version") is String
		for key in value:
			if provenance and str(key) in ["root","token"]: continue
			result[str(key)] = encode(value[key])
		return result
	if value is Array:
		var result := []
		for child in value: result.append(encode(child))
		return result
	return str(value) if value is StringName else value

static func valid(value: Variant) -> bool:
	if value is Dictionary:
		if value.has(TAG): return value.size() == 1 and Context.finite_vector(value[TAG],1000000000000.0)
		if value.has(LAYOUT): return value.size() == 1 and value[LAYOUT] is String and not value[LAYOUT].is_empty()
		for child in value.values():
			if not valid(child): return false
	elif value is Array:
		for child in value:
			if not valid(child): return false
	return true

static func decode(value: Variant, layouts: Dictionary) -> Variant:
	if value is Dictionary:
		if value.size() == 1 and value.has(TAG): return Context.unpack(value[TAG])
		if value.size() == 1 and value.has(LAYOUT): return layouts.get(value[LAYOUT],{}).duplicate(true)
		var result := {}
		for key in value: result[key] = decode(value[key],layouts)
		return result
	if value is Array:
		var result := []
		for child in value: result.append(decode(child,layouts))
		return result
	return value

static func portable(value: Dictionary, scope: String, content: int) -> Dictionary:
	var encoded: Dictionary = encode(value)
	# COMBAT owns its physical-settlement receipt envelope. Foreign opaque
	# receipts keep their provider-defined content and are never interpreted.
	_owned_receipts(encoded,scope,content)
	return Plain.normalize(Context.rebind(encoded,scope,Context.SCOPE,content,0))

static func _owned_receipts(value: Variant, scope: String, content: int) -> void:
	if value is Dictionary:
		if value.get("receipt") is Dictionary and value.receipt.get("schema") == "physical-settlement-v1": value.receipt = Context.rebind(value.receipt,scope,Context.SCOPE,content,0)
		for child in value.values(): _owned_receipts(child,scope,content)
	elif value is Array:
		for child in value: _owned_receipts(child,scope,content)

static func runtime(value: Dictionary, scope: String, content: int, layouts: Dictionary) -> Dictionary:
	var rebound: Dictionary = value.duplicate(true)
	_owned_receipts_runtime(rebound,scope,content)
	return decode(Context.rebind(rebound,Context.SCOPE,scope,0,content),layouts)

static func _owned_receipts_runtime(value: Variant, scope: String, content: int) -> void:
	if value is Dictionary:
		if value.get("receipt") is Dictionary and value.receipt.get("schema") == "physical-settlement-v1": value.receipt = Context.rebind(value.receipt,Context.SCOPE,scope,0,content)
		for child in value.values(): _owned_receipts_runtime(child,scope,content)
	elif value is Array:
		for child in value: _owned_receipts_runtime(child,scope,content)
