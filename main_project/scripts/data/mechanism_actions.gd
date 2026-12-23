extends RefCounted
## Qualified source motion declarations. Raw records remain immutable; overrides
## change resolved motion only after the exact source/resource guards match.
const E = preload("res://scripts/data/enemy_archetypes.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const Frame = preload("res://scripts/data/layout_geometry_frame.gd")
static func reason(value: Variant) -> String:
	if not value is Dictionary or not E.keys(value,["family","axis","amount","duration","link_timing","repeat","policy","label","sound","record_sha256","resource_sha256"]): return "Complete source motion declaration required."
	if value.family not in ["translation","rotation"] or not value.axis is Array or value.axis.size() != 3 or not value.axis.all(func(n): return E.number(n,-1,1)): return "Qualified motion family and finite unit axis required."
	var axis := Frame.vector(value.axis)
	if not is_equal_approx(axis.length(),1.0) or (value.family == "translation" and axis != Vector3.UP): return "Source mesh carriage currently qualifies vertical translation and local-axis controls."
	if not E.number(value.amount,-100,100) or absf(float(value.amount)) < 0.0001 or (value.family == "rotation" and absf(float(value.amount)) > TAU) or not E.number(value.duration,0.05,120): return "Finite bounded motion amount/duration required."
	if absf(float(value.amount))/float(value.duration) > (2.0 if value.family == "translation" else PI): return "Source motion exceeds the qualified speed envelope."
	if value.link_timing not in ["activation","completion"] or value.repeat != "toggle" or not E.IDs.valid_id(value.policy) or not value.label is String or value.label.is_empty() or value.label.length() > 256 or not preload("res://scripts/av/audio_clip.gd").valid_reference(value.sound): return "Explicit supported link, repeat, motion policy and presentation required."
	for field in ["record_sha256","resource_sha256"]:
		if not value[field] is String or value[field].length() != 64 or not value[field].is_valid_hex_number(false): return "Exact source and collision resource guards required."
	return ""

static func binding_reason(spec: Dictionary, binding: Dictionary) -> String:
	var m: Dictionary = spec.motion
	if Hash.digest(binding.record) != m.record_sha256 or binding.get("geometry_provenance",{}).get("sha256") != m.resource_sha256: return "Required motion source/resource guard changed."
	var a: Dictionary = binding.record.get("action",{})
	# Authored JSON numbers arrive as floats. Accept the same validated integral
	# axes as classic integer records, while still rejecting fractions/range errors.
	if (m.family == "translation" and (a.get("kind") != 1 or a.get("axis") != 4)) or (m.family == "rotation" and (a.get("kind") != 8 or not E.N.integer(a.get("axis"),1,6))): return "Unsupported source action/axis mapping."
	return ""

static func pose(base: Transform3D, motion: Dictionary, progress: float) -> Transform3D:
	var result := base
	if motion.family == "rotation": result = base*Transform3D(Basis(Frame.vector(motion.axis),float(motion.amount)*progress),Vector3.ZERO)
	else: result.origin += Frame.vector(motion.axis)*float(motion.amount)*progress
	return result

static func compatibility(registry: RefCounted, motion: Dictionary, initial: Transform3D) -> Dictionary:
	if motion.is_empty(): return {}
	var read: Dictionary = registry.query("move.mechanism","policy",motion.policy)
	var pose := []
	for vector_: Vector3 in [initial.basis.x,initial.basis.y,initial.basis.z,initial.origin]: pose.append([vector_.x,vector_.y,vector_.z])
	return {"policy":preload("res://scripts/data/mechanism_policy.gd").compatibility(read.get("record",{}).get("value",{})),"identity":read.get("record",{}).get("identity",{}),"initial":pose}
