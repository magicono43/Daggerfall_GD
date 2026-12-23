extends RefCounted
## Build complete, guarded paths for the source-mesh motion provider. Never
## sever an outgoing action, reinterpret an unknown axis or follow a cycle.
const Frame = preload("res://scripts/data/layout_geometry_frame.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const Plan = preload("res://scripts/data/mechanism_plan.gd")
const Motion = preload("res://scripts/data/mechanism_actions.gd")
const DIRECT := [2,6,8,9]
var _geometry := {}
var _fixed_resources := {}

func declarations(owner: RefCounted, placed: Array, blocks: Dictionary, layout: String, overrides := {}, contacts := {}) -> Dictionary:
	var selected := {}
	for p: Dictionary in placed:
		var block: Dictionary = blocks[p.block].definition
		if block.get("mode","") == "authored": continue
		var candidates := {}
		for r: Dictionary in block.records:
			if r.type != "model" or not r.has("action") or r.has("action_axis_metadata") or r.has("resource"): continue
			if r.door_metadata.candidate:
				if r.action.kind not in [16,17,18,20]: continue
			elif (r.trigger_starting_lock not in DIRECT and r.trigger_starting_lock != 0) or r.action.kind not in [1,2,3,4,5,6,7,8,30]:
				continue
			var key: String = p.id+"/"+r.id
			var link: String = "" if r.action.target.is_empty() else p.id+"/"+r.action.target
			var spec := {"key":key,"model":r.model_id,"action":r.action.kind,"trigger":r.trigger_starting_lock,
				"link":link,"sweep_contacts":[]}
			if r.door_metadata.candidate:
				spec.door_action = true
			elif r.action.kind == 30:
				if link.is_empty() or r.trigger_starting_lock not in DIRECT: continue
			else:
				var motion := _motion(owner,r)
				if not motion.ok: return motion
				if not motion.has("value"): continue
				spec.motion = motion.value
			candidates[key] = spec
		for root: Dictionary in candidates.values():
			if root.has("door_action") or root.trigger not in DIRECT: continue
			var path := {}
			var at: String = root.key
			while not at.is_empty() and candidates.has(at) and not path.has(at) and path.size() < 64:
				path[at] = candidates[at]
				at = candidates[at].link
			if not at.is_empty(): continue
			# An activate control can operate an entire chain of ordinary
			# doors. Do not split a mixed motion, effect or dialogue path.
			var members := path.values()
			if members.any(func(s: Dictionary): return s.has("door_action")):
				if root.action != 30 or not members.slice(1).all(func(s: Dictionary): return s.has("door_action")): continue
			elif members.back().action == 30 or members.slice(1).any(func(s: Dictionary): return s.action == 30): continue
			if not Plan.build(members,layout).ok: continue
			selected.merge(path)
	var result := preload("res://scripts/data/dungeon_program.gd").compile_program(self,owner,placed,blocks,selected,overrides)
	if not result.ok or contacts.is_empty(): return result
	for p: Dictionary in placed:
		if not contacts.has(p.block) or blocks[p.block].definition.get("mode") == "authored": continue
		var records := {}
		for r: Dictionary in blocks[p.block].definition.records: records[r.id] = r
		for rule: Dictionary in contacts[p.block]:
			var key: String = p.id+"/"+rule.source.key
			var spec: Dictionary = selected.get(key,{})
			if spec.get("motion",{}).get("family") != "rotation": continue
			if spec.motion.record_sha256 != rule.source.record_sha256 or spec.motion.resource_sha256 != rule.source.resource_sha256: continue
			for guard: Dictionary in rule.peers:
				var fixed: Dictionary = records.get(guard.key,{})
				# Qualify only this exact static mesh. Replacements keep their
				# normal collision even when they reuse a numeric model ID.
				if fixed.get("type") != "model" or fixed.has("resource") or Hash.digest(fixed) != guard.record_sha256: continue
				if fixed.get("action",{}).get("kind",0) != 0 or fixed.has("unused_action") or fixed.door_metadata.candidate:
					return Plan.invalid(key,"Rotation contact must be fixed scenery.")
				if not _fixed_resources.has(fixed.model_id):
					var read: Dictionary = owner.classic.decode_model(int(fixed.model_id))
					if not read.ok: return read
					_fixed_resources[fixed.model_id] = read.value.projection().provenance.sha256
				if _fixed_resources[fixed.model_id] == guard.resource_sha256:
					spec.sweep_contacts.append(guard.merged({"key":p.id+"/"+guard.key},true))
	return result

func _motion(owner: RefCounted, r: Dictionary, override_axis := {}) -> Dictionary:
	var a := Motion.resolved_motion(r,override_axis)
	if a.is_empty(): return {"ok":true}
	var rotation: bool = a.kind == 8
	var axis: int = int(a.axis) if rotation else Motion.translation_axis(a)
	if axis < 1 or axis > 6: return {"ok":true}
	if not _geometry.has(r.model_id):
		var read: Dictionary = owner.classic.decode_model(int(r.model_id))
		if not read.ok: return read
		_geometry[r.model_id] = _limits(read.value.projection())
	var limits: Dictionary = _geometry[r.model_id]
	if limits.is_empty(): return {"ok":true}
	# Retain distance and travel direction. Slow a fast original action to
	# the qualified source-mesh speed instead of changing its end pose.
	var directional: bool = a.kind >= 2 and a.kind <= 7
	var amount := float(a.axis*8 if directional else a.magnitude)*(TAU/2048.0 if rotation else Frame.CLASSIC_METRES)
	# DFU RDBLayout treats the WHE and LID model tags as motion
	# instructions. Only apply to the reviewed classic input shapes.
	if rotation and override_axis.is_empty() and r.model.description == "WHE" and a.magnitude in [2048,4096]:
		axis = 3
		amount = TAU
	elif rotation and override_axis.is_empty() and r.model.description == "LID" and a.magnitude == 512:
		axis = 5
		amount = PI/2
	var speed := minf(PI,6.4/float(limits.radius)) if rotation else 2.0
	var duration := maxf(2.5 if directional else float(a.duration)/20.0,amount/speed+0.00001)
	var motion := {"family":"rotation" if rotation else "translation",
		"axis":(Motion.ROTATION if rotation else Motion.DISPLACEMENT)[axis-1],
		"amount":amount,
		"duration":duration,"link_timing":"activation","repeat":"toggle",
		"policy":"source-lift","label":"Mechanism","sound":{"classic_id":r.sound_index} if r.sound_index > 0 else 0,
		"record_sha256":Hash.digest(r),"resource_sha256":limits.sha}
	if not Motion.reason(motion).is_empty(): return {"ok":true}
	return {"ok":true,"value":motion}

static func _limits(model: Dictionary) -> Dictionary:
	var points := PackedVector3Array()
	for plane: Dictionary in model.planes:
		for i: int in plane.triangles:
			points.append(Frame.model_point(model.points_source[plane.point_indices[i]]))
		if points.size() > 768: return {}
	if points.is_empty(): return {}
	var bounds := AABB(points[0],Vector3.ZERO)
	for point: Vector3 in points: bounds = bounds.expand(point)
	var size := bounds.size.max(Vector3.ONE*0.02)
	if size.length() > 32.0: return {}
	return {"sha":model.provenance.sha256,
		"radius":bounds.get_center().length()+size.length()*0.5}
