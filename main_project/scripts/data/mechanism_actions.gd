extends RefCounted
## Qualified source motion declarations. Raw records remain immutable; overrides
## change resolved motion only after the exact source/resource guards match.
const E = preload("res://scripts/data/enemy_archetypes.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const Frame = preload("res://scripts/data/layout_geometry_frame.gd")
# DFU RDBLayout translation in world axes, reflected across Godot Z.
const ROTATION := [[1,0,0],[-1,0,0],[0,1,0],[0,-1,0],[0,0,-1],[0,0,1]]
const DISPLACEMENT := [[1,0,0],[-1,0,0],[0,-1,0],[0,1,0],[0,0,-1],[0,0,1]]

# The directional variants encode distance in the raw byte normally
# used for an axis. Their action code supplies the signed direction.
static func translation_axis(action: Dictionary) -> int:
	if action.get("kind") == 1 and E.N.integer(action.get("axis"),1,6): return int(action.axis)
	if E.N.integer(action.get("kind"),2,7) and E.N.integer(action.get("axis"),1,255):
		return [2,1,4,3,6,5][int(action.kind)-2]
	return 0

## Only the resolved motion can change. Keep the exceptional source,
## metadata and identity intact for diagnostics and reconstruction.
static func resolved_motion(record: Dictionary, override_axis: Dictionary) -> Dictionary:
	var raw: Dictionary = record.get("action",{})
	if not record.has("action_axis_metadata"): return raw if override_axis.is_empty() else {}
	# The importer snapshots the byte fields before layout_inputs resolves
	# target and link metadata. Compare the original target address here.
	# Binding separately checks the digest of the complete resolved record.
	var source: Dictionary = record.action_axis_metadata.raw
	if not E.keys(source,["axis","duration","magnitude","target_address","kind"]): return {}
	for field: String in source:
		if raw.get(field) != source[field]: return {}
	if not override_axis.is_empty():
		if override_axis.get("raw") != raw.axis or not E.N.integer(override_axis.get("use"),1,6): return {}
		return raw.merged({"axis":int(override_axis.use)},true)
	if raw.kind == 8 and raw.axis == 13 and record.model.description == "TRP":
		return raw.merged({"axis":1,"magnitude":400},true)
	return {}

static func reason(value: Variant) -> String:
	if not value is Dictionary or not E.keys(value,["family","axis","amount","duration","link_timing","repeat","policy","label","sound","record_sha256","resource_sha256"]): return "Complete source motion declaration required."
	if value.family not in ["translation","rotation"] or not value.axis is Array or value.axis.size() != 3 or not value.axis.all(func(n): return E.number(n,-1,1)): return "Qualified motion family and finite unit axis required."
	var axis := Frame.vector(value.axis)
	if not is_equal_approx(axis.length(),1.0) or (value.family == "translation" and not DISPLACEMENT.any(func(v: Array): return Frame.vector(v) == axis)): return "Source motion requires a cardinal translation or local-axis rotation."
	if not E.number(value.amount,-100,100) or absf(float(value.amount)) < 0.0001 or (value.family == "rotation" and absf(float(value.amount)) > TAU) or not E.number(value.duration,0.05,120): return "Finite bounded motion amount/duration required."
	if absf(float(value.amount))/float(value.duration) > (2.0 if value.family == "translation" else PI): return "Source motion exceeds the qualified speed envelope."
	if value.link_timing not in ["activation","completion"] or value.repeat != "toggle" or not E.IDs.valid_id(value.policy) or not value.label is String or value.label.is_empty() or value.label.length() > 256 or not preload("res://scripts/av/audio_clip.gd").valid_reference(value.sound): return "Explicit supported link, repeat, motion policy and presentation required."
	for field in ["record_sha256","resource_sha256"]:
		if not value[field] is String or value[field].length() != 64 or not value[field].is_valid_hex_number(false): return "Exact source and collision resource guards required."
	return ""

static func binding_reason(spec: Dictionary, binding: Dictionary) -> String:
	var m: Dictionary = spec.motion
	if Hash.digest(binding.record) != m.record_sha256 or binding.get("geometry_provenance",{}).get("sha256") != m.resource_sha256: return "Required motion source/resource guard changed."
	var a := resolved_motion(binding.record,spec.get("motion_axis",{}))
	if a.is_empty(): return "Required motion interpretation missing."
	if binding.record.has("action_axis_metadata"):
		var vectors: Array = ROTATION if a.kind == 8 else DISPLACEMENT
		var amount := float(a.magnitude)*(TAU/2048.0 if a.kind == 8 else Frame.CLASSIC_METRES)
		if m.axis != vectors[a.axis-1] or not is_equal_approx(m.amount,amount): return "Exceptional-axis motion changed."
	# Authored JSON numbers arrive as floats. Accept the same validated integral
	# axes as classic integer records, while still rejecting fractions/range errors.
	if (m.family == "translation" and (translation_axis(a) == 0 or Frame.vector(m.axis) != Frame.vector(DISPLACEMENT[translation_axis(a)-1]))) or (m.family == "rotation" and (a.get("kind") != 8 or not E.N.integer(a.get("axis"),1,6))): return "Unsupported source action/axis mapping."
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

## Only a full rectangular surface can use a single exact sweep primitive.
static func rectangular(points: PackedVector3Array, centre: Vector3, size: Vector3) -> bool:
	var vertices := {}
	for p: Vector3 in points: vertices[p] = true
	var box_mesh := vertices.size() == 8 and points.size() == 36
	for p: Vector3 in vertices:
		var offset: Vector3 = (p-centre).abs()-size*0.5
		if offset.abs().length() > 0.00001: box_mesh = false
	if box_mesh:
		var faces := {}
		for at in range(0,points.size(),3):
			var normal := (points[at+1]-points[at]).cross(points[at+2]-points[at]).normalized()
			var axis := normal.abs().max_axis_index()
			if absf(normal[axis]) < 0.99999: box_mesh = false; break
			var face := str(axis)+"/"+str(points[at][axis])
			if not faces.has(face): faces[face] = []
			faces[face].append([points[at],points[at+1],points[at+2]])
		if faces.size() != 6: box_mesh = false
		for triangles: Array in faces.values():
			if triangles.size() != 2: box_mesh = false; break
			var shared := []; var corners := {}
			for p: Vector3 in triangles[0]: corners[p] = true; if p in triangles[1]: shared.append(p)
			for p: Vector3 in triangles[1]: corners[p] = true
			if corners.size() != 4 or shared.size() != 2: box_mesh = false; break
			var diagonal: Vector3 = (shared[0]-shared[1]).abs()
			if [diagonal.x,diagonal.y,diagonal.z].filter(func(n: float): return n > 0.00001).size() != 2: box_mesh = false; break
	return box_mesh
