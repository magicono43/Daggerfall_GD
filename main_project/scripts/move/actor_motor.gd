extends "res://scripts/move/placement_authority.gd"
## MOVE-only adapter over the existing capsule geometry kernel. No player input,
## gait, stamina, camera, air history or player placement receipts are involved.
## Constructed per actor by actor_placement, never exposed as a second authority.
var _query_scope := false
var _volumes := {}
var _supports := {}
var _query_tuning := {}

## A single synchronous pure route probe. No owner/provider handoff, body commit
## or physics-frame boundary may share these observations with a later probe.
func begin_query_scope(tuning: Dictionary = {}) -> void:
	_volumes.clear(); _supports.clear(); _query_tuning = tuning; _query_scope = true
func end_query_scope() -> void:
	_query_scope = false; _volumes.clear(); _supports.clear(); _query_tuning = {}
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
	if not _supports.has(key): _supports[key] = super._ground_support(space,position,p,tuning,depth,support_hint_ny).duplicate(true)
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

func resize(height: float, position: Vector3, tuning: Dictionary) -> bool:
	var space := _actor.get_world_3d().direct_space_state
	if not _volume(space,_shape.shape,_actor.global_position,{"margin":tuning.motion_margin}): return false
	var shape := CapsuleShape3D.new()
	shape.radius = _shape.shape.radius
	shape.height = height
	return _volume(space,shape,position,{"margin":tuning.motion_margin})
