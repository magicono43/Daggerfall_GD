extends "res://scripts/move/placement_authority.gd"
## MOVE-only adapter over the existing capsule geometry kernel. No player input,
## gait, stamina, camera, air history or player placement receipts are involved.
## Constructed per actor by actor_placement, never exposed as a second authority.
var _query_scope := false
var _volumes := {}
var _supports := {}
var _query_tuning := {}
var _ground_motor := "certified"

## A single synchronous pure route probe. No owner/provider handoff, body commit
## or physics-frame boundary may share these observations with a later probe.
func begin_query_scope(tuning: Dictionary = {}, ground_motor := "certified") -> void:
	_volumes.clear(); _supports.clear(); _query_tuning = tuning; _query_scope = true; _ground_motor = ground_motor
func end_query_scope() -> void:
	_query_scope = false; _volumes.clear(); _supports.clear(); _query_tuning = {}; _ground_motor = "certified"
func _volume(space: PhysicsDirectSpaceState3D, shape: Shape3D, position: Vector3, p: Dictionary) -> bool:
	if not _query_scope: return super._volume(space,shape,position,p)
	var key := [space,shape,position,p.margin]
	if not _volumes.has(key): _volumes[key] = super._volume(space,shape,position,p)
	return _volumes[key]
func _ground_support(space: PhysicsDirectSpaceState3D, position: Vector3, p: Dictionary, tuning: Dictionary, depth: float, support_hint_ny := 1.0, capsule: CapsuleShape3D = null, ticket: Dictionary = {}, excluded: Array[RID] = []) -> Dictionary:
	if not _query_scope or not is_same(tuning,_query_tuning) or capsule != null or not ticket.is_empty() or not excluded.is_empty(): return super._ground_support(space,position,p,tuning,depth,support_hint_ny,capsule,ticket,excluded)
	# Surface policy is the same borrowed immutable invocation argument. Do not
	# recursively hash that policy and the parameter dictionaries per query.
	var key := [space,position,p.radius,p.height,p.margin,depth,support_hint_ny]
	if not _supports.has(key): _supports[key] = super._ground_support(space,position,p,tuning,depth,support_hint_ny)
	return _supports[key].duplicate(true)

func configure(body: CharacterBody3D, collider: CollisionShape3D, locations: Node, ticket: Dictionary) -> void:
	_actor = body
	_shape = collider
	assembly = locations
	_state = {"ticket":ticket.duplicate(true)}

func certify_ground_support(space: PhysicsDirectSpaceState3D, position: Vector3, tuning: Dictionary, depth: float) -> Dictionary:
	# The same full-capsule/finite-edge/floor-witness kernel as live movement.
	# Query only: native restoration may certify a performed pose, never snap it.
	var p := {"radius":_shape.shape.radius,"height":_shape.shape.height,"margin":tuning.motion_margin}
	var support := _ground_support(space,position,p,tuning,depth)
	if support.get("ok",false) and not _walkable(support.normal,tuning) and not support.get("connector",false): return {"ok":false,"reason":"slope"}
	return support

func segment(start: Vector3, displacement: Vector3, tuning: Dictionary, grounded: bool) -> Dictionary:
	var space := _actor.get_world_3d().direct_space_state
	var p := {"radius":_shape.shape.radius,"height":_shape.shape.height,"margin":tuning.motion_margin}
	if grounded and _ground_motor == "flat-sweep":
		var flat := _flat_segment(space,start,displacement,p,tuning)
		if not flat.is_empty(): return flat
	if not _volume(space,_shape.shape,start,p): return {"ok":false,"kind":"initial_overlap"}
	var end := start+displacement
	if not grounded:
		return {"ok":true,"position":end} if _clear_route(space,start,end,p) else {"ok":false,"kind":"blocked"}
	# Construction permits a measured support gap up to 8 cm. First locomotion
	# settles that gap within the same validated step-down envelope; it must not
	# assume the player's already-settled three-gap contact tolerance.
	var support := _ground_support(space,start,p,tuning,tuning.step_down+tuning.contact_gap*2)
	if not support.ok: return {"ok":false,"kind":"support_lost","support":support}
	var tangent := _surface_tangent(displacement,support.normal)
	if tangent.length_squared() > 1e-12: tangent = tangent.normalized()*displacement.length()
	end = start+tangent
	if not _clear_route(space,start,end,p):
		var hit := KinematicCollision3D.new()
		_actor.test_move(Transform3D(_actor.global_basis,start),tangent,hit,tuning.motion_margin*2)
		var normal := hit.get_normal() if hit.get_collision_count() > 0 else Vector3.ZERO
		var step := _step_route(space,start,Vector3(displacement.x,0,displacement.z),p,tuning,normal)
		if not step.ok: return {"ok":false,"kind":"blocked","step":step}
		return {"ok":true,"position":step.position,"via":[step.raised,step.across]}
	var next := _ground_support(space,end,p,tuning,tuning.step_down+tuning.contact_gap*2)
	if not next.ok or support.ground_y-next.ground_y > tuning.step_down+0.00001: return {"ok":false,"kind":"unsafe_drop"}
	if not _walkable(next.normal,tuning) and not next.get("connector",false): return {"ok":false,"kind":"slope"}
	var followed := _follow_ground_route(space,end,p,tuning,next)
	if followed.ok: followed.via = [end]
	return followed

## DFU-inspired bounded native sweep for ordinary level ground. No observation
## survives this synchronous route. Slopes, risers, lips, moving supports and
## ambiguous contacts use the existing full motor, including its step recovery.
func _flat_segment(space: PhysicsDirectSpaceState3D, start: Vector3, displacement: Vector3, p: Dictionary, tuning: Dictionary) -> Dictionary:
	if absf(displacement.y) > 0.000001: return {}
	var end := start+displacement
	var depth: float = tuning.step_down+tuning.contact_gap*2
	var ray := PhysicsRayQueryParameters3D.create(start,start+Vector3.DOWN*(p.height*0.5+depth))
	ray.exclude = [_actor.get_rid()]
	var floor_start := space.intersect_ray(ray)
	if floor_start.is_empty() or floor_start.normal.y < 0.99999 or not floor_start.collider is StaticBody3D: return {}
	# Both ends and an opposing footprint pair must observe the same level floor.
	# A missing/raised edge is uncertainty, never permission to bridge a gap.
	var floor_y: float = floor_start.position.y
	# Use one of the certified motor's opposing cardinal pairs. A diagonal-only
	# footprint must not create a pose that full native restoration would reject.
	var side: Vector3 = (Vector3.RIGHT if absf(displacement.z) >= absf(displacement.x) else Vector3.FORWARD)*p.radius
	var pieces := maxi(1,ceili(displacement.length()/minf(float(tuning.probe_stride),float(p.radius)*0.25)))
	if pieces > 1024: return {}
	for index in pieces:
		var point := start+displacement*(float(index+1)/float(pieces))
		for offset: Vector3 in [Vector3.ZERO,side,-side]:
			ray.from = point+offset; ray.to = ray.from+Vector3.DOWN*(p.height*0.5+depth)
			var floor_end := space.intersect_ray(ray)
			if floor_end.is_empty() or floor_end.normal.y < 0.99999 or floor_end.collider != floor_start.collider or absf(floor_end.position.y-floor_y) > p.margin: return {}
	var plane_y: float = floor_y+p.height*0.5+p.margin
	var distance: float = start.y-plane_y
	if distance < -p.margin or distance > depth: return {}
	# The full shape must actually meet that floor; centre rays alone cannot
	# certify capsule support. A non-flat/early contact takes the detailed path.
	var query := _query(_shape.shape,end,p.margin)
	query.motion = Vector3.DOWN*depth
	var fractions := space.cast_motion(query)
	if fractions.size() != 2 or fractions[0] >= 1.0: return {}
	query.transform.origin += query.motion*fractions[1]; query.motion = Vector3.ZERO
	var contact := space.get_rest_info(query)
	if contact.is_empty() or contact.normal.y < 0.99999 or absf(contact.point.y-floor_y) > p.margin*3.0: return {}
	if not _clear_route(space,start,end,p): return {} # Existing step/door logic.
	var support := {"ok":true,"normal":Vector3.UP,"distance":maxf(0,minf(distance,depth*fractions[0])),"collider":floor_start.collider_id,"plane_y":plane_y,"ground_y":floor_y,"connector":false,"support_ny":1.0}
	var followed := _follow_ground_route(space,end,p,tuning,support)
	if followed.ok: followed.via = [end]
	return followed

## Full native capsule sweep with stride-bounded continuous floor samples. This
## avoids repeating capsule contact/clearance at every level-floor subdivision.
## Failure is only an unavailable fast path; the caller runs the detailed route.
func flat_route(start: Vector3, displacement: Vector3, tuning: Dictionary) -> Dictionary:
	if _ground_motor != "flat-sweep": return {}
	var p := {"radius":_shape.shape.radius,"height":_shape.shape.height,"margin":tuning.motion_margin}
	return _flat_segment(_actor.get_world_3d().direct_space_state,start,displacement,p,tuning)

func resize(height: float, position: Vector3, tuning: Dictionary) -> bool:
	var space := _actor.get_world_3d().direct_space_state
	if not _volume(space,_shape.shape,_actor.global_position,{"margin":tuning.motion_margin}): return false
	var shape := CapsuleShape3D.new()
	shape.radius = _shape.shape.radius
	shape.height = height
	return _volume(space,shape,position,{"margin":tuning.motion_margin})
