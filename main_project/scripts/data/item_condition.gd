extends RefCounted
## Explicit resource semantics; neither art nor an arbitrary power establishes fate.
const N = preload("res://scripts/data/actor_input_formats.gd")
const Paths = preload("res://scripts/mod/package_library.gd")
static func validate(v: Dictionary) -> String:
	if v.size() != 15 or v.get("durability") not in ["durable","non-durable"] or typeof(v.get("repairable")) != TYPE_BOOL or v.get("fate") not in ["retain","destroy"] or v.get("representation") not in ["single-unit-v1","homogeneous-per-unit-v1"]: return "Explicit supported durability, repairability, representation and break fate required."
	if v.get("classification") not in ["physical","enchanted","artifact"] or v.get("charge_fate") not in ["retain","destroy"] or not v.get("charge") is String or (not v.charge.is_empty() and not Paths.valid_id(v.charge)): return "Explicit classification and separate charge semantics required."
	if not v.get("breaks") is String or (not v.breaks.is_empty() and not Paths.valid_id(v.breaks)) or not N.integer(v.get("warning_percent"),0,100) or v.get("protected") not in ["reject","participant"]: return "Explicit bounded warning and protected-item lifecycle required."
	if not v.get("protection_provider") is String or (v.protected == "participant" and not Paths.valid_id(v.protection_provider)) or (v.protected == "reject" and not v.protection_provider.is_empty()): return "Explicit protection participant required."
	if not N.integer(v.get("charge_maximum"),0,2147483647) or v.charge.is_empty() != (v.charge_maximum == 0): return "Explicit separate finite charge maximum required."
	if v.durability == "non-durable" and (v.repairable or v.fate != "retain" or not v.breaks.is_empty()): return "Non-durable profiles cannot manufacture physical breakage."
	return ""
