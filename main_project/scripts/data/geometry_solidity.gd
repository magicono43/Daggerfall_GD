extends RefCounted
## DATA-qualified decoration exceptions. LOC applies them once at construction.
const DOMAIN := "loc.solidity"
const VERSION := "geometry-solidity-v1"
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"reference_domains":[DOMAIN],"operations":["add","replace","patch"],"required_resources":["policy"],"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path == "policy" else "Only geometry solidity policy is supported."
func bundled_contributions() -> Array:
	return [{"root":"res://content/loc","file":"solidity.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/loc/solidity.json")}]
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary:
	var result := previous.duplicate(true)
	for field in fields: result[field] = fields[field]
	return {"ok":true,"value":result}
static func reason(p: Variant) -> String:
	if not p is Dictionary or p.size() != 4 or p.get("schema") != VERSION or not p.get("models") is Dictionary or p.models.size() > 4096 or not p.get("provenance") is Dictionary or p.provenance.is_empty(): return "Complete bounded geometry solidity policy required."
	var thickness: Variant = p.get("maximum_thickness")
	if not (thickness is int or thickness is float) or not is_finite(float(thickness)) or thickness < 0 or thickness > 0.1: return "Decoration thickness must be within 0..0.1 metres."
	for id: Variant in p.models:
		if not id is String or not id.is_valid_int() or str(int(id)) != id or int(id) < 0 or int(id) > 4294967295: return "Canonical classic model identity required."
		var hash_: Variant = p.models[id]
		if not hash_ is String or hash_.length() != 64 or not hash_.is_valid_hex_number(false): return "Exact original model SHA256 required."
	return ""
func validate_record(id: String, value: Dictionary) -> String: return reason(value) if id == "decorations" else "Only decorations policy is supported."
func validate_references(resources: Dictionary) -> Array:
	return [] if resources.get(DOMAIN+":policy",{}).get("records",{}).has("decorations") else [{"source":DOMAIN,"reason":"Required geometry solidity policy missing."}]
static func decoration(p: Dictionary, record: Dictionary, prototype: Dictionary, targeted := false) -> bool:
	if targeted or record.has("resource") or record.has("action") or record.has("unused_action") or record.get("door_metadata",{}).get("candidate",false) or prototype.get("kind") != "classic": return false
	var expected: String = p.models.get(str(record.get("model_id",-1)),"")
	if expected.is_empty() or prototype.get("provenance",{}).get("sha256","").to_lower() != expected.to_lower(): return false
	var size: Vector3 = prototype.bounds.size
	return minf(size.x,size.z) <= p.maximum_thickness and size.y > p.maximum_thickness and maxf(size.x,size.z) > p.maximum_thickness
