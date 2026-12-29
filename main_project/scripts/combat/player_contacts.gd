extends RefCounted
## Effect-free COMBAT selection over explicit MOVE/NPC/LOC projections.
## Provider objects/physics handles never escape into retained attack receipts.
const E = preload("res://scripts/data/enemy_archetypes.gd")
const Profiles = preload("res://scripts/data/player_contact_profile.gd")
const EPS := 0.000001 # Conservative exclusion strip, metres; never added to reach.
const MAX_ROSTER := 65536 # Technical failure boundary, never a gameplay target cap.
const MAX_RAY_HITS := 65536
var world: RefCounted
var scope := ""
var _calling := false
# One local-space template for the most recent round shape. No actor,
# transform, sample direction, obstruction or contact survives a query.
var _radius := -1.0
var _axis := -1.0
var _surface := PackedVector3Array()

func failure(kind: String) -> Dictionary: return {"ok":false,"kind":kind}
func bind(session: String, provider: RefCounted) -> Dictionary:
	for method in ["contact_capture","contact_context","contact_roster","contact_actor","contact_classify"]:
		if provider == null or not provider.has_method(method): return failure("missing_contact_world_method")
	scope = session; world = provider
	return {"ok":true}
func retire() -> void:
	scope = ""; world = null
	_surface.clear(); _radius = -1.0; _axis = -1.0
func _call(method: String, r: Dictionary) -> Dictionary:
	if world == null or scope.is_empty() or _calling: return failure("contact_world_unavailable")
	_calling = true
	var monitor := preload("res://scripts/rule/formula_error_monitor.gd").new()
	OS.add_logger(monitor)
	var value: Variant = world.call(method,r.duplicate(true))
	OS.remove_logger(monitor)
	_calling = false
	if not monitor.errors.is_empty() or not value is Dictionary or value.get("ok") != true: return failure("contact_observation_unavailable")
	return value
func capture(actor: String, profile: Dictionary) -> Dictionary:
	var value := _call("contact_capture",{"session":scope,"actor":actor,"aim":profile.aim})
	if not value.ok: return value
	for key in ["position","origin","forward"]:
		if not value.get(key) is Vector3 or not value[key].is_finite(): return failure("invalid_contact_aim")
	if absf(value.forward.length()-1.0) > 0.000001 or value.get("session") != scope or not value.get("context") is Dictionary or value.context.is_empty(): return failure("invalid_contact_aim")
	return {"ok":true,"session":scope,"position":value.position,"origin":value.origin,"forward":value.forward,"context":value.context.duplicate(true),"aim":profile.aim}
func _context(aim: Dictionary) -> Dictionary:
	var value := _call("contact_context",{"session":scope,"context":aim.context})
	if not value.ok: return value
	if value.get("context") != aim.context: return failure("contact_context_changed")
	if not value.get("space") is PhysicsDirectSpaceState3D or not value.get("exclude") is Array or value.get("synchronized") != true: return failure("contact_physics_unavailable")
	for rid in value.exclude:
		if not rid is RID: return failure("invalid_contact_exclusion")
	return value
static func _right(forward: Vector3) -> Vector3:
	var right := forward.cross(Vector3.UP).normalized()
	return Vector3.RIGHT if right.is_zero_approx() else right

static func direction(aim: Dictionary, sample: Dictionary) -> Vector3:
	var right := _right(aim.forward)
	return (Basis(right,deg_to_rad(float(sample.pitch)))*Basis(Vector3.UP,deg_to_rad(float(sample.yaw)))*aim.forward).normalized()

# Scale the axes once per sample. Projecting a witness onto them gives
# coordinates in a unit disc perpendicular to that sample's direction.
static func _section(forward: Vector3, p: Dictionary) -> Basis:
	if p.has("radius"): return Basis(Vector3.ZERO,Vector3.ZERO,forward)
	var right := _right(forward)
	var up := right.cross(forward)
	return Basis(right/(float(p.horizontal_radius)-EPS),up/(float(p.vertical_radius)-EPS),forward)

static func _contains(delta: Vector3, section: Basis, reach: float, radius: float) -> bool:
	var along := delta.dot(section.z)
	if along <= EPS or delta.length() > reach-EPS: return false
	if radius > 0.0:
		# Retain the original v1 calculation, including its boundary rounding.
		return (delta-section.z*along).length() <= radius-EPS
	var x := delta.dot(section.x)
	var y := delta.dot(section.y)
	return x*x+y*y <= 1.0

static func inside(point: Vector3, origin: Vector3, forward: Vector3, p: Dictionary) -> bool:
	return _contains(point-origin,_section(forward,p),p.reach,p.get("radius",0.0))

func _round_surface(radius: float, axis: float) -> PackedVector3Array:
	if radius == _radius and axis == _axis: return _surface
	var points := PackedVector3Array()
	# Stable latitude/azimuth support inventory, including both cap poles.
	for band in 9:
		var latitude := -PI*0.5+PI*float(band)/8.0
		var y: float = sin(latitude)*radius+(axis if latitude >= 0 else -axis)
		for azimuth in 32:
			var angle := TAU*float(azimuth)/32.0
			points.append(Vector3(cos(angle)*cos(latitude)*radius,y,sin(angle)*cos(latitude)*radius))
	if axis > 0:
		# The cylinder has its own rings. Hemisphere rings alone leave the
		# entire waist unsampled and cannot qualify ordinary gaps at eye level.
		for band in 9:
			var y := lerpf(-axis,axis,float(band)/8.0)
			for azimuth in 32:
				var angle := TAU*float(azimuth)/32.0
				points.append(Vector3(cos(angle)*radius,y,sin(angle)*radius))
	_radius = radius; _axis = axis; _surface = points
	return points

func witnesses(component: Dictionary, origin: Vector3, forward: Vector3, reach: float) -> PackedVector3Array:
	var points := PackedVector3Array()
	var t: Transform3D = component.transform
	var local: Vector3 = t.affine_inverse()*origin
	var shape: Shape3D = component.shape
	if shape is CapsuleShape3D or shape is SphereShape3D:
		var radius: float = shape.radius
		var axis: float = maxf(0,shape.height*0.5-radius) if shape is CapsuleShape3D else 0.0
		var nearest := Vector3(0,clampf(local.y,-axis,axis),0)
		var delta := local-nearest
		if delta.length() <= radius and (t.origin-origin).dot(forward) >= 0:
			points.append(origin+forward*EPS*2) # Genuine forward overlap witness.
		if delta.length() > 0: points.append(t*(nearest+delta.normalized()*radius))
		var pair := Geometry3D.get_closest_points_between_segments(local,t.affine_inverse()*(origin+forward*reach),Vector3.DOWN*axis,Vector3.UP*axis)
		var toward: Vector3 = pair[0]-pair[1]
		if toward.length() > 0: points.append(t*(pair[1]+toward.normalized()*radius))
		points.append_array(t*_round_surface(radius,axis))
	elif shape is BoxShape3D:
		var half: Vector3 = shape.size*0.5
		var nearest := local.clamp(-half,half)
		if nearest == local and (t.origin-origin).dot(forward) >= 0: points.append(origin+forward*EPS*2)
		else: points.append(t*nearest)
		# 5x5 lattice on each actual face; no sprite/centre proxy.
		for axis in 3:
			for sign_value in [-1.0,1.0]:
				for a in 5:
					for b in 5:
						var point := Vector3.ZERO
						point[axis] = half[axis]*sign_value
						point[(axis+1)%3] = half[(axis+1)%3]*(float(a)/2.0-1.0)
						point[(axis+2)%3] = half[(axis+2)%3]*(float(b)/2.0-1.0)
						points.append(t*point)
	return points
func _actor(id: String) -> Dictionary:
	var v := _call("contact_actor",{"session":scope,"actor":id})
	if not v.ok: return v
	if v.get("actor") != id or typeof(v.get("exists")) != TYPE_BOOL: return failure("invalid_contact_actor")
	if not v.exists: return v
	if typeof(v.get("living")) != TYPE_BOOL or typeof(v.get("eligible")) != TYPE_BOOL or v.get("category") not in ["enemy","civilian"]: return failure("invalid_contact_actor")
	# Death/eligibility can retire physical bindings in the same owner phase.
	# Those targets skip without demanding a collider that is no longer required.
	if not v.living or not v.eligible: return v
	if not v.get("components") is Array or v.components.is_empty() or v.components.size() > 256: return failure("invalid_contact_actor")
	var ids := {}
	for c in v.components:
		if not c is Dictionary or not E.IDs.valid_id(c.get("id")) or ids.has(c.id) or not c.get("transform") is Transform3D or not c.transform.is_finite() or not c.transform.basis.is_equal_approx(c.transform.basis.orthonormalized()) or not c.get("rid") is RID or not (c.get("shape") is CapsuleShape3D or c.get("shape") is SphereShape3D or c.get("shape") is BoxShape3D): return failure("unsupported_combat_collider")
		ids[c.id] = true
	return v
func _ray(aim: Dictionary, p: Dictionary, to: Vector3, central := false) -> Dictionary:
	var context := _context(aim)
	if not context.ok: return context
	var excluded: Array[RID] = []
	for rid: RID in context.exclude: excluded.append(rid)
	for index in MAX_RAY_HITS:
		var q := PhysicsRayQueryParameters3D.create(aim.origin,to,0xffffffff,excluded)
		q.hit_from_inside = true; q.collide_with_areas = true
		var hit: Dictionary = context.space.intersect_ray(q)
		if hit.is_empty(): return {"ok":true,"blocked":false,"found":false}
		var c := _call("contact_classify",{"session":scope,"context":aim.context,"hit":hit})
		if not c.ok: return c
		var current_context := _context(aim)
		if not current_context.ok: return current_context
		if not E.IDs.valid_id(c.get("id")) or c.get("kind") not in ["solid","door","decorative","trigger","actor"] or typeof(c.get("targetable")) != TYPE_BOOL: return failure("invalid_contact_classification")
		var blocks: bool = c.kind == "solid"
		if c.kind == "door":
			if c.get("state") not in ["closed","open","moving"]: return failure("invalid_contact_door")
			blocks = p.blocking[c.state]
		if central and (blocks or c.targetable):
			if c.kind == "actor":
				var actor := _actor(c.id)
				if not actor.ok: return actor
				if not actor.exists or not actor.living or not actor.eligible: excluded.append(hit.rid); continue
			var distance: float = aim.origin.distance_to(hit.position)
			if distance <= EPS or distance > float(p.reach)-EPS:
				# A central origin inside a solid cannot tunnel through it or
				# authorize a behind-origin environmental handoff.
				return {"ok":true,"found":false,"blocked":blocks}
			return {"ok":true,"found":true,"blocked":blocks,"target":c.id,"kind":c.kind,"point":hit.position,"distance":distance,"handling":c.get("handling","owner-required"),"binding":c.get("record",{}).duplicate(true)}
		if blocks: return {"ok":true,"found":true,"blocked":true,"target":c.id,"kind":c.kind,"point":hit.position}
		if hit.rid in excluded: return failure("contact_ray_no_progress")
		excluded.append(hit.rid)
	return failure("contact_ray_overflow")
func wall_stop(aim: Dictionary, p: Dictionary, sample: Dictionary) -> Dictionary:
	if not p.wall_stop: return {"ok":true,"stopped":false}
	var value := _ray(aim,p,aim.origin+direction(aim,sample)*float(p.reach))
	if not value.ok: return value
	return {"ok":true,"stopped":value.blocked,"evidence":value}
static func _before(a: Dictionary, b: Dictionary) -> bool:
	if a.distance != b.distance: return a.distance < b.distance
	if a.component != b.component: return a.component < b.component
	if a.sample != b.sample: return a.sample < b.sample
	if a.point.x != b.point.x: return a.point.x < b.point.x
	if a.point.y != b.point.y: return a.point.y < b.point.y
	return a.point.z < b.point.z

func contact(id: String, aim: Dictionary, p: Dictionary, sample_limit := 2147483647) -> Dictionary:
	var actor := _actor(id)
	if not actor.ok: return actor
	if not actor.exists or not actor.living or not actor.eligible or actor.category not in p.eligibility: return {"ok":true,"found":false,"reason":"ineligible"}
	# One ray per exact endpoint for this actor and this observation only.
	# Coincident components and repeated samples use the same obstruction
	# path. Preserve the winning component and its earliest sample.
	var candidates := {}
	var nearest := {}
	var reach: float = p.reach
	var radius: float = p.get("radius",0.0)
	for c: Dictionary in actor.components:
		# Narrow broad phase against native primitive bounds, no query result buffer.
		var extent: float = c.shape.size.length()*0.5 if c.shape is BoxShape3D else (c.shape.height*0.5 if c.shape is CapsuleShape3D else c.shape.radius)
		if c.transform.origin.distance_to(aim.origin)-extent > float(p.reach): continue
		for sample_index in p.samples.size():
			var sample: Dictionary = p.samples[sample_index]
			if sample.frame < 0 or sample.frame > sample_limit: continue
			var forward := direction(aim,sample)
			var section := _section(forward,p)
			for point in witnesses(c,aim.origin,forward,reach):
				if not _contains(point-aim.origin,section,reach,radius): continue
				if candidates.has(point) and candidates[point].component <= c.id: continue
				var candidate := {"actor":id,"category":actor.category,"component":c.id,"point":point,"distance":aim.origin.distance_to(point),"sample":sample_index,"frame":sample.frame}
				candidates[point] = candidate
				if nearest.is_empty() or _before(candidate,nearest): nearest = candidate
	# Most contacts need one ray. Only sort the remaining witnesses when
	# the first is blocked, without repeating its classification callback.
	if candidates.is_empty(): return {"ok":true,"found":false,"reason":"blocked-or-out-of-volume"}
	var first := _ray(aim,p,nearest.point)
	if not first.ok: return first
	if not first.blocked: return {"ok":true,"found":true,"contact":nearest}
	var ordered := candidates.values()
	ordered.sort_custom(_before)
	for index in range(1,ordered.size()):
		var c: Dictionary = ordered[index]
		var ray := _ray(aim,p,c.point)
		if not ray.ok: return ray
		if not ray.blocked: return {"ok":true,"found":true,"contact":c}
	return {"ok":true,"found":false,"reason":"blocked-or-out-of-volume"}
func acquire(aim: Dictionary, p: Dictionary) -> Dictionary:
	var context := _context(aim)
	if not context.ok: return context
	var roster := _call("contact_candidates",{"session":scope,"context":aim.context,"origin":aim.origin,"reach":p.reach}) if world.has_method("contact_candidates") else _call("contact_roster",{"session":scope,"context":aim.context})
	if not roster.ok: return roster
	if not roster.get("actors") is Array: return failure("invalid_contact_roster")
	if roster.actors.size() > MAX_ROSTER: return failure("contact_roster_overflow")
	var seen := {}; var contacts: Array = []
	for id in roster.actors:
		if not E.IDs.valid_id(id): return failure("invalid_contact_identity")
		if seen.has(id): continue
		seen[id] = true
		var value := contact(id,aim,p)
		if not value.ok: return value
		if value.found: contacts.append(value.contact)
	contacts.sort_custom(func(a: Dictionary,b: Dictionary): return a.distance < b.distance if a.distance != b.distance else a.actor < b.actor)
	var purpose := "enemy" if not contacts.is_empty() else "central"
	if int(p.cap) > 0: contacts = contacts.slice(0,int(p.cap))
	var central := {}
	if purpose == "central":
		central = _ray(aim,p,aim.origin+aim.forward*float(p.reach),true)
		if not central.ok: return central
	return {"ok":true,"purpose":purpose,"initial":contacts,"central":central,"completed":[],"next":0,"sample_next":0}
func central_current(aim: Dictionary, p: Dictionary, initial: Dictionary) -> Dictionary:
	var value := _ray(aim,p,aim.origin+aim.forward*float(p.reach),true)
	if not value.ok: return value
	return {"ok":true,"found":value.found and value.get("target") == initial.get("target") and value.get("kind") == initial.get("kind"),"contact":value}
