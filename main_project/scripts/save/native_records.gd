extends RefCounted
## Shared bounded record checks. Domain owners declare fields and perform their
## own hydration; this utility has no object mutation or lifecycle authority.
const Plain = preload("res://scripts/save/bounded_json.gd")
const Vectors = preload("res://scripts/save/native_vectors.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")

static func shape(payload: Dictionary, schema: String, dictionaries: Array, integers: Array) -> bool:
	if not Plain.plain(payload) or not Vectors.valid(payload) or payload.get("schema") != schema or payload.size() != 1+dictionaries.size()+integers.size(): return false
	for field in dictionaries:
		if not payload.get(field) is Dictionary: return false
	for field in integers:
		if not N.integer(payload.get(field),0,9007199254740991): return false
	return true

static func definitions(registry: RefCounted, domain: String, path: String, selected: Dictionary) -> bool:
	for key in selected:
		var read: Dictionary = registry.query(domain,path,key)
		if not read.ok or not N.equal_input(selected[key],read.record.value): return false
	return true
