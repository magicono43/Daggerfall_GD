extends RefCounted
## Private transport for the three generated shipped "add" envelopes only.
## No package/loose-file deserializer constructs this object. Keep the encoder's
## exact original bytes for the contribution token and byte-only callers.
var domain: String
var path: String
var profile := {} # Borrowed layout mapping metadata until cache encoding.
var original_digest := ""
var bytes: PackedByteArray
var _body: Dictionary

func _init(owner: String, logical_path: String, entries: Array, from_cache := "") -> void:
	domain = owner
	path = logical_path
	original_digest = from_cache
	_body = {"domain":domain,"path":path,"operation":"add","entries":entries}
	if original_digest.is_empty(): bytes = JSON.stringify(_body).to_utf8_buffer()

func consume() -> Dictionary:
	var body := _body
	_body = {}
	if not original_digest.is_empty(): return body
	# Build independent plain JSON values. The adapters also retain checked
	# source facts, so never sort or convert their dictionaries in place.
	for entry: Dictionary in body.entries:
		entry.value = _value(entry.value)
	return body

static func _value(raw: Variant) -> Variant:
	match typeof(raw):
		TYPE_DICTIONARY:
			var result := {}
			# Dot assignments can introduce StringName keys. JSON sorts their
			# string spelling together with literal keys, not by Variant type.
			for key in raw: result[str(key)] = _value(raw[key])
			result.sort()
			return result
		TYPE_ARRAY:
			var items: Array = []
			for item in raw: items.append(_value(item))
			return items
		TYPE_INT: return float(raw)
		TYPE_FLOAT:
			# Keep the canonical encoder's decimal precision for fractions.
			return raw if raw != 0.0 and raw == floor(raw) else JSON.parse_string(JSON.stringify(raw))
		TYPE_STRING, TYPE_NIL, TYPE_BOOL: return raw
	return JSON.parse_string(JSON.stringify(raw))
