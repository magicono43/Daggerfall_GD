extends RefCounted
## MOVE's full-volume checks for an attached, nonblocking marker.
## All stored coordinates are layout metres, except the member-local point.
const C = preload("res://scripts/save/native_context.gd")
const Policy = preload("res://scripts/data/corpses.gd")
const GAP := 0.01
const TYPE := "source-lift-v1"

static func attached(placement: Dictionary) -> bool:
	return placement.get("support",{}).get("policy") == TYPE

static func frame(assembly: Node, ticket: Dictionary, support: Dictionary) -> Dictionary:
	var loc: Node = assembly.mechanism_owner(ticket)
	return loc.corpse_frame(ticket,support) if is_instance_valid(loc) else {}

static func position(placement: Dictionary, pose: Transform3D) -> Vector3:
	return pose*C.unpack(placement.support.local_point)

static func project(placement: Dictionary, pose: Transform3D) -> void:
	var point := position(placement,pose)
	placement.position = C.vector(point)
	placement.sole = C.vector(point-Vector3.UP*float(placement.shape.height)*0.5)

## Capture before deferred corpse work. The ray selects the first actual
## surface intersecting or below the living capsule. It never certifies
## clearance. Keep the same candidate on failure and retry its full sweep.
static func capture(move: Node, s: Dictionary) -> Dictionary:
	var ticket: Dictionary = s.source.layout_ticket
	var a: Node = move.assembly
	if not is_instance_valid(a) or not a.has_method("mechanism_owner") or not s.source.pose.get("ok",false): return {}
	var loc: Node = a.mechanism_owner(ticket)
	if loc == null or loc.motion_provider == null or loc.ticket != ticket: return {}
	var space: PhysicsDirectSpaceState3D = a.placement_space(ticket)
	if space == null: return {}
	var pose: Dictionary = s.source.pose
	var p: Dictionary = s.policy
	var sole: Vector3 = C.unpack(pose.sole)+a.layout_offset(ticket)
	var origin := sole+Vector3.UP*Policy.origin_height(p,s.source.body,pose)
	var top := sole+Vector3.UP*float(pose.shape.height)
	var ray := PhysicsRayQueryParameters3D.create(top,origin-Vector3.UP*(float(p.drop)+float(p.height)*0.5+GAP))
	var excluded: Array[RID] = []
	move.exclude_enemies(s.session,ticket,excluded)
	if move._bodies.has(s.actor): excluded.append(move._bodies[s.actor].node.get_rid())
	ray.exclude = excluded
	var hit := space.intersect_ray(ray)
	if hit.is_empty() or loc.key_for(hit.collider).is_empty(): return {}
	var support: Dictionary = a.corpse_support(ticket,hit)
	if support.get("policy") != TYPE: return {}
	var live := frame(a,ticket,support)
	if live.is_empty(): return {}
	var target: Vector3 = hit.position+Vector3.UP*(float(p.height)*0.5+GAP)
	support.local_point = C.vector(live.pose.affine_inverse()*(target-a.layout_offset(ticket)))
	return {"support":support,"correction_metres":origin.y-target.y,"shape":{"radius":p.radius,"height":p.height}}

static func qualify(move: Node, s: Dictionary, landing: Dictionary, initial: bool) -> Dictionary:
	var ticket: Dictionary = s.source.layout_ticket
	var a: Node = move.assembly
	var support: Dictionary = landing.support
	var live := frame(a,ticket,support)
	if live.is_empty(): return move.failure("corpse_support_changed")
	var p: Dictionary = s.policy
	var delta: float = landing.correction_metres
	var pose: Dictionary = s.source.pose
	var height := Policy.origin_height(p,s.source.body,pose)
	if delta > float(p.drop)+0.00001 or delta < height-float(pose.shape.height)-float(p.height)*0.5-GAP-0.00001: return move.failure("corpse_drop_out_of_bounds")
	var point := position(landing,live.pose)
	var expected := C.unpack(pose.sole)
	if Vector2(point.x,point.z).distance_to(Vector2(expected.x,expected.z)) > 0.0001: return move.failure("corpse_horizontal_mismatch")
	if landing.has("position") and point.distance_to(C.unpack(landing.position)) > 0.0001: return move.failure("corpse_support_pose_changed")
	var space: PhysicsDirectSpaceState3D = a.placement_space(ticket)
	if space == null or space != move.get_world_3d().direct_space_state: return move.failure("corpse_geometry_unavailable")
	var centre: Vector3 = point+a.layout_offset(ticket)
	var shape := BoxShape3D.new()
	shape.size = Vector3(p.radius*2,p.height,p.radius*2)
	var environment: Dictionary = a.actor_environment(ticket)
	var bounds := AABB(centre-shape.size*0.5,shape.size)
	if not environment.get("ok",false) or environment.water != "dry" or not environment.bounds.encloses(bounds): return move.failure("corpse_environment_unavailable")
	var excluded: Array[RID] = []
	move.exclude_enemies(s.session,ticket,excluded)
	if move._bodies.has(s.actor): excluded.append(move._bodies[s.actor].node.get_rid())
	# The already-placed, nonblocking marker can be under the restored
	# player's feet. MOVE separately validates the player's own clearance.
	# Never grant this exception to an initial drop or unfinished work.
	if not initial and s.ready:
		var player: Dictionary = a.core.placement.sensory_pose(s.session,ticket)
		if not player.ok: return move.failure("corpse_player_binding_unavailable")
		excluded.append(player.rid)
	var q: PhysicsShapeQueryParameters3D = move._query(shape,centre,excluded)
	q.margin = 0.001
	if not space.intersect_shape(q,1).is_empty(): return move.failure("corpse_obstructed")
	if initial:
		# A pending first sweep still starts at the death position. Moving
		# the whole check with the platform could skip a ledge on retry.
		var start: Vector3 = expected+a.layout_offset(ticket)+Vector3.UP*height
		var original := start-Vector3.UP*delta
		var moved := original.distance_to(centre) > 0.0001
		for endpoint: Vector3 in [start,original]:
			if not environment.bounds.encloses(AABB(endpoint-shape.size*0.5,shape.size)): return move.failure("corpse_environment_unavailable")
		# Only this exact member can already occupy the route. The current
		# endpoint and both support witnesses always include it.
		if delta < 0 or moved: q.exclude = excluded + [live.body.get_rid()]
		if not _sweep(space,q,start,original): return move.failure("corpse_route_obstructed")
		if moved and not _sweep(space,q,original,centre): return move.failure("corpse_travel_obstructed")
		q.transform.origin = centre
		q.exclude = excluded
	# An actual short downward contact, never a second drop to a lower floor.
	q.motion = Vector3.DOWN*0.035
	var cast := space.cast_motion(q)
	if cast.size() != 2 or cast[0] >= 1.0: return move.failure("corpse_unsupported")
	q.transform.origin += q.motion*cast[1]
	q.motion = Vector3.ZERO
	var contact := space.get_rest_info(q)
	if contact.is_empty() or contact.normal.y < cos(deg_to_rad(float(p.slope))): return move.failure("corpse_unsupported")
	var actual: Dictionary = a.corpse_support(ticket,contact)
	if not actual.ok or actual.get("member") != support.member or actual.record != support.record: return move.failure("corpse_support_changed")
	var middle := space.intersect_ray(PhysicsRayQueryParameters3D.create(centre,centre-Vector3.UP*(float(p.height)*0.5+0.035),0xffffffff,excluded))
	if middle.get("collider") != live.body or absf(centre.y-middle.position.y-float(p.height)*0.5-GAP) > 0.001: return move.failure("corpse_support_changed")
	var result := landing.duplicate(true)
	project(result,live.pose)
	return result.merged({"ok":true,"layout_ticket":ticket.duplicate(true),"content":s.source.content,"blocking":false,"targeting":"increment-3"})

static func _sweep(space: PhysicsDirectSpaceState3D, query: PhysicsShapeQueryParameters3D, start: Vector3, end: Vector3) -> bool:
	query.transform.origin = start
	query.motion = Vector3.ZERO
	if not space.intersect_shape(query,1).is_empty(): return false
	if start == end: return true
	query.motion = end-start
	var travel := space.cast_motion(query)
	return travel.size() == 2 and travel[0] == 1.0
