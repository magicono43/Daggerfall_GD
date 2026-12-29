extends "res://scripts/move/placement_authority.gd"
## MOVE's NPC kinematic motor. Pure plans use native capsule motion tests;
## commitment applies those native results without repeating the same solver.
## No query observation, engine floor flag or velocity survives a movement call.
var measured_sweeps := -1 # Opt-in per-body diagnostic. No retained query results.
var sweep_sample: Variant = null # Disposable observer clears this after each physics step.
var _motion_parameters: PhysicsTestMotionParameters3D
var _motion_result: PhysicsTestMotionResult3D
var _separating: Array[RID] = [] # Scratch for the current plan only.
func configure(body: CharacterBody3D, collider: CollisionShape3D, locations: Node, ticket: Dictionary) -> void:
	_actor = body; _shape = collider; assembly = locations; _state = {"ticket":ticket.duplicate(true)}

## Concave triangle contacts can report a few micrometres of penetration at a
## native safe endpoint. Keep the engine's bounded contact precision, not an
## unbounded overlap escape. Unknown or saturated contact sets fail closed.
static func tiny_contacts(space: PhysicsDirectSpaceState3D, query: PhysicsShapeQueryParameters3D, tolerance: float) -> bool:
	var points := space.collide_shape(query,32)
	if points.is_empty() or points.size() >= 64 or points.size()%2 != 0: return false
	for index in range(0,points.size(),2):
		if points[index].distance_to(points[index+1]) > tolerance: return false
	return true

## Only an existing volume intersection is eligible. Retest the entire
## capsule after removing those exact members so walls and other occupants
## still veto the pose. Used for continuation, never fresh placement.
static func separating_members(loc: Node, ticket: Dictionary, space: PhysicsDirectSpaceState3D, query: PhysicsShapeQueryParameters3D) -> Array[RID]:
	var result: Array[RID] = []
	if not is_instance_valid(loc) or not loc.has_method("mechanism_owner"): return result
	var owner: Node = loc.mechanism_owner(ticket)
	if owner == null or owner.ticket != ticket or not owner.live() or loc.placement_space(ticket) != space: return result
	var hits := space.intersect_shape(query,64)
	if hits.size() == 64: return result
	for hit: Dictionary in hits:
		if owner.permits_enemy_overlap(ticket,hit.collider) and hit.rid not in result: result.append(hit.rid)
	return result

func _query(shape: Shape3D, position: Vector3, margin: float) -> PhysicsShapeQueryParameters3D:
	var query := super._query(shape,position,margin)
	if not _separating.is_empty(): query.exclude = query.exclude + _separating
	return query

func start_clear(space: PhysicsDirectSpaceState3D, start: Vector3, tuning: Dictionary) -> bool:
	_separating.clear()
	var q := _query(_shape.shape,start,0.0)
	if space.intersect_shape(q,1).is_empty(): return true
	var tolerance := minf(0.001,float(tuning.motion_margin))
	if tiny_contacts(space,q,tolerance): return true
	if start != _actor.global_position: return false
	_separating = separating_members(assembly,_state.ticket,space,q)
	if _separating.is_empty(): return false
	if contact_volume_clear(space,_shape.shape,start,tuning): return true
	finish_probe()
	return false

func finish_probe() -> void:
	if not _separating.is_empty(): _separating.clear()

func contact_volume_clear(space: PhysicsDirectSpaceState3D, shape: Shape3D, position: Vector3, tuning: Dictionary) -> bool:
	var query := _query(shape,position,0.0)
	return space.intersect_shape(query,1).is_empty() or tiny_contacts(space,query,minf(0.001,float(tuning.motion_margin)))

## Scratch belongs to one qualified, synchronous dry flight search. The
## body and its basis cannot change until the caller returns to NPC. Only
## the first contact matters here. No blocked travel is used for sliding.
class AirSweep:
	const BLOCKED := {"ok":false,"kind":"blocked"}
	var motor: Node
	var space: PhysicsDirectSpaceState3D
	var tuning: Dictionary
	var body: RID
	var pose: Transform3D
	var parameters := PhysicsTestMotionParameters3D.new()
	var hit := PhysicsTestMotionResult3D.new()

	func _init(owner: Node, current_space: PhysicsDirectSpaceState3D, surface: Dictionary) -> void:
		motor = owner
		space = current_space
		tuning = surface
		var actor: CharacterBody3D = motor._actor
		body = actor.get_rid()
		pose = actor.global_transform
		parameters.from = pose
		parameters.margin = float(tuning.motion_margin)*2
		parameters.max_collisions = 1
		parameters.exclude_bodies = motor._separating

	func probe(start: Vector3, motion: Vector3) -> Dictionary:
		if start != pose.origin:
			pose.origin = start
			parameters.from = pose
		parameters.motion = motion
		if motor.measured_sweeps >= 0: motor.measured_sweeps += 1
		if PhysicsServer3D.body_test_motion(body,parameters,hit): return BLOCKED
		var result: Dictionary = motor._sweep_result(space,start,motion,tuning,parameters,hit,false)
		return motor._air_endpoint(space,start,result.travel,tuning)

func _sweep(space: PhysicsDirectSpaceState3D, from: Vector3, motion: Vector3, tuning: Dictionary) -> Dictionary:
	if measured_sweeps >= 0: measured_sweeps += 1
	if _actor.is_inside_tree() and _shape.get_parent() == _actor:
		var parameters: PhysicsTestMotionParameters3D = _motion_parameters
		if parameters == null: parameters = PhysicsTestMotionParameters3D.new()
		parameters.from = Transform3D(_actor.global_basis,from); parameters.motion = motion
		parameters.margin = float(tuning.motion_margin)*2; parameters.max_collisions = 4
		parameters.exclude_bodies = _separating
		var hit: PhysicsTestMotionResult3D = _motion_result
		if hit == null: hit = PhysicsTestMotionResult3D.new()
		var blocked := PhysicsServer3D.body_test_motion(_actor.get_rid(),parameters,hit)
		if sweep_sample != null and sweep_sample.size() < 64 and motion.y == 0:
			var record := ""
			if blocked and hit.get_collision_count() and hit.get_collider() is StaticBody3D:
				record = assembly._hit_record(hit.get_collider(),hit.get_collider_shape())
			sweep_sample.append([from,motion,hit.get_travel(),record,hit.get_collision_normal() if blocked else Vector3.ZERO])
		return _sweep_result(space,from,motion,tuning,parameters,hit,blocked)
	# Detached shortened/native-restore shapes never alter the live body to query.
	var q := _query(_shape.shape,from,float(tuning.motion_margin)*2.0)
	q.motion = motion
	var fractions := space.cast_motion(q)
	if fractions.size() != 2: return {"blocked":true,"travel":Vector3.ZERO,"normal":Vector3.ZERO,"point":Vector3.ZERO,"collider":null}
	if fractions[0] >= 1.0: return {"blocked":false,"travel":motion,"normal":Vector3.ZERO,"point":Vector3.ZERO,"collider":null}
	q.transform.origin += motion*fractions[1]; q.motion = Vector3.ZERO
	var contact := space.get_rest_info(q)
	return {"blocked":true,"travel":motion*fractions[0],"normal":contact.get("normal",Vector3.ZERO),"point":contact.get("point",Vector3.ZERO),"collider":instance_from_id(contact.get("collider_id",0)) if contact.get("collider_id",0) else null}

func _sweep_result(space: PhysicsDirectSpaceState3D, from: Vector3, motion: Vector3, tuning: Dictionary, parameters: PhysicsTestMotionParameters3D, hit: PhysicsTestMotionResult3D, blocked: bool) -> Dictionary:
	var travel := hit.get_travel()
	# Match PhysicsBody3D::move_and_collide's small-recovery slide cancellation.
	# test_move alone exposes raw server travel, while commitment cancels it.
	# Godot MIT, scene/3d/physics/physics_body_3d.cpp (no terrain solver copied).
	var length := motion.length(); var precision := 0.001
	var cancel := true
	if blocked:
		precision += length*(hit.get_collision_unsafe_fraction()-hit.get_collision_safe_fraction())
		cancel = hit.get_collision_depth() <= parameters.margin+precision
	if cancel:
		var normal := motion/length if length > 0.00001 else Vector3.ZERO
		var projected := normal*travel.dot(normal)
		if (travel-projected).length() < parameters.margin+precision:
			# A downward tread contact can need a tiny sideways recovery. The
			# generic slide cancellation can remove it and leave an endpoint
			# that fails our unchanged full-volume admission on the next tick.
			# Keep native recovery only when cancellation would do that; never
			# increase contact tolerance or move an already embedded capsule.
			var settling := motion.y < 0 and Vector2(motion.x,motion.z).length_squared() < 1e-12
			if not settling or travel == projected or contact_volume_clear(space,_shape.shape,from+projected,tuning): travel = projected
	return {"blocked":blocked,"travel":travel,"normal":hit.get_collision_normal() if blocked and hit.get_collision_count() > 0 else Vector3.ZERO,"point":hit.get_collision_point() if blocked and hit.get_collision_count() > 0 else Vector3.ZERO,"collider":hit.get_collider() if blocked and hit.get_collision_count() > 0 else null}

func _footing(space: PhysicsDirectSpaceState3D, position: Vector3, tuning: Dictionary, depth: float, report_connector := true, incumbent := RID()) -> Dictionary:
	var hit: Dictionary
	if _actor.is_inside_tree():
		hit = _sweep(space,position,Vector3.DOWN*depth,tuning)
	else:
		# cast_motion ignores a collider already touching the query, including a
		# single concave mesh containing both a riser and its supporting floor.
		# Inset only this detached support witness by the bounded native precision;
		# validate() has separately checked the complete saved capsule volume.
		var precision := minf(0.001,float(tuning.motion_margin))
		var witness := CapsuleShape3D.new()
		witness.radius = _shape.shape.radius-precision
		witness.height = _shape.shape.height-precision*2
		var query := _query(witness,position,0.0); query.motion = Vector3.DOWN*depth
		if incumbent.is_valid(): query.exclude = [incumbent] + _separating
		var fractions := space.cast_motion(query)
		hit = {"blocked":false,"travel":Vector3.ZERO,"normal":Vector3.ZERO,"point":Vector3.ZERO,"collider":null}
		if fractions.size() == 2 and fractions[0] < 1.0:
			query.transform.origin += query.motion*fractions[1]; query.motion = Vector3.ZERO
			var contact := space.get_rest_info(query)
			hit = {"blocked":true,"travel":Vector3.DOWN*depth*fractions[0],"normal":contact.get("normal",Vector3.ZERO),"point":contact.get("point",Vector3.ZERO),"collider":instance_from_id(contact.get("collider_id",0)) if contact.get("collider_id",0) else null}
	if not hit.blocked or not hit.collider is StaticBody3D or hit.normal.y <= 0.001: return {"ok":false,"reason":"missing_static_support"}
	var wall: bool = hit.normal.y < cos(deg_to_rad(float(tuning.walk_degrees))) and hit.point.y > position.y-_shape.shape.height*0.5+_shape.shape.radius
	var floor := _floor(space,position,tuning,depth,report_connector or wall,incumbent)
	if not floor.ok: return floor
	# A rounded lower cap can rest at a finite tread edge; a cylinder-side wall
	# contact cannot supply ground support. The centre must still have a floor.
	if wall and not floor.connector: return {"ok":false,"reason":"wall_support"}
	return {"ok":true,"normal":floor.normal,"contact_normal":hit.normal,"travel":hit.travel,"ground_y":floor.ground_y,"connector":floor.connector}

func _floor(space: PhysicsDirectSpaceState3D, position: Vector3, tuning: Dictionary, depth: float, report_connector := true, incumbent := RID()) -> Dictionary:
	# The capsule can rest on the next tread before its centre crosses the riser.
	# Short restore casts still require real capsule contact, while this floor ray
	# may reach the preceding tread within the declared step height.
	var ray := PhysicsRayQueryParameters3D.create(position,position+Vector3.DOWN*(_shape.shape.height*0.5+depth+float(tuning.step_up)))
	ray.exclude = [incumbent if incumbent.is_valid() else _actor.get_rid()] + _separating
	var floor := space.intersect_ray(ray)
	if floor.is_empty(): return {"ok":false,"reason":"centre_support_missing"}
	# A walkable centre ray already qualifies for travel. Only steep floors,
	# possible wall support and explicit support reports need the LOC grant.
	var walkable := _walkable(floor.normal,tuning)
	# Custom LOC owners retain their original dispatch even on level floors.
	var connector: bool = (report_connector or not walkable or not _stock_floor_queries()) and _connector(floor)
	if not walkable and not connector: return {"ok":false,"reason":"slope"}
	return {"ok":true,"normal":floor.normal,"ground_y":floor.position.y,"connector":connector}

func _stock_floor_queries() -> bool:
	if assembly == null: return false
	var script: Script = assembly.get_script()
	return script != null and script.resource_path in ["res://scripts/loc/dungeon_assembly.gd","res://scripts/loc/location_assembly.gd"]

func certify_ground_support(space: PhysicsDirectSpaceState3D, position: Vector3, tuning: Dictionary, depth: float, incumbent := RID()) -> Dictionary:
	return _footing(space,position,tuning,depth,true,incumbent)

func _supported_path(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, tuning: Dictionary, lift := 0.0) -> bool:
	# Long route proposals get bounded centre-floor samples, rather than a full
	# support/step solver every 5 cm. Native sweeps still cover the whole capsule.
	var pieces := maxi(1,ceili(from.distance_to(to)/maxf(0.025,minf(_shape.shape.radius*0.5,0.25))))
	if pieces == 1: return true # No intermediate samples. _follow still proves the endpoint.
	var ray := PhysicsRayQueryParameters3D.new(); ray.exclude = [_actor.get_rid()] + _separating
	# Endpoint support is certified by _follow; only intermediate points remain.
	for index in range(1,pieces):
		var point := from.lerp(to,float(index)/float(pieces))
		ray.from = point; ray.to = point+Vector3.DOWN*(_shape.shape.height*0.5+lift+float(tuning.step_down)+float(tuning.contact_gap)*2)
		var floor := space.intersect_ray(ray)
		if floor.is_empty() or (not _walkable(floor.normal,tuning) and not _connector(floor)): return false
	return true

func _follow(space: PhysicsDirectSpaceState3D, point: Vector3, tuning: Dictionary, depth: float) -> Dictionary:
	var followed := _follow_once(space,point,tuning,depth)
	if not followed.ok: return followed
	# Separating from an almost vertical rounded-cap contact can put the centre
	# outside that tread's edge. Settle once onto the preceding floor rather than
	# retaining a hovering pose that a short native restore cast cannot support.
	if followed.support.contact_normal.y < 0.5 and not _footing(space,followed.position,tuning,0.08).ok:
		var settled := _follow_once(space,followed.position,tuning,depth)
		if not settled.ok: return settled
		followed.path.append_array(settled.path.slice(1))
		followed.position = settled.position
	return followed

func _follow_once(space: PhysicsDirectSpaceState3D, point: Vector3, tuning: Dictionary, depth: float) -> Dictionary:
	var support := _footing(space,point,tuning,depth,false)
	if not support.ok: return {"ok":false,"kind":"unsafe_drop"}
	# Native recovery may include an upward/sideways component at a tread edge.
	# Keep that vector instead of turning its length into downward displacement.
	var touch: Vector3 = point+Vector3(support.travel)
	if support.contact_normal.y > 0.999999 and Vector2(support.travel.x,support.travel.z).length_squared() < 1e-12 and touch.y <= point.y:
		# This separation reverses only a prefix of the already swept vertical
		# corridor. It cannot introduce a new ceiling/side contact or overlap.
		var position := Vector3(point.x,minf(point.y,touch.y+float(tuning.contact_gap)),point.z)
		return {"ok":true,"position":position,"support":support,"path":[point,touch,position]}
	var gap_motion: Vector3 = Vector3(support.contact_normal)*float(tuning.contact_gap)*float(support.contact_normal.y)
	var gap := _sweep(space,touch,gap_motion,tuning)
	if gap.blocked: return {"ok":false,"kind":"support_clearance"}
	var correction: Vector3 = support.travel+Vector3(gap.travel)
	if -correction.y > depth: return {"ok":false,"kind":"unsafe_drop"}
	return {"ok":true,"position":point+correction,"support":support,"path":[point,touch,point+correction]}

func _step(space: PhysicsDirectSpaceState3D, from: Vector3, motion: Vector3, tuning: Dictionary, search: Variant) -> Dictionary:
	var rise: float = tuning.step_up
	# Only clear-only candidates share this exact origin, space, exclusions
	# and tuning. The dry search cannot slide or move a body. Keep the
	# detached result locally, never the mutable engine hit buffer.
	var up: Dictionary
	if search != null and search.has("lift"):
		up = search.lift
	else:
		up = _sweep(space,from,Vector3.UP*rise,tuning)
		if search != null: search.lift = up
	if up.blocked: return {}
	var raised: Vector3 = from+up.travel
	var across := _sweep(space,raised,motion,tuning)
	if across.blocked: return {}
	var end: Vector3 = raised+across.travel
	if not _supported_path(space,raised,end,tuning,rise): return {}
	var followed := _follow(space,end,tuning,rise+float(tuning.step_down)+float(tuning.contact_gap)*2)
	if not followed.ok or followed.position.y-from.y > rise+float(tuning.contact_gap) or followed.position.y-from.y < -float(tuning.step_down): return {}
	if followed.position.y-from.y < float(tuning.motion_margin): return {}
	return {"ok":true,"position":followed.position,"path":[from,raised,end]+followed.path.slice(1)}

func ground_route(start: Vector3, displacement: Vector3, tuning: Dictionary) -> Dictionary:
	var result := _ground_plan(start,displacement,tuning)
	finish_probe()
	return result

func _ground_plan(start: Vector3, displacement: Vector3, tuning: Dictionary) -> Dictionary:
	var space := _actor.get_world_3d().direct_space_state
	var stationary := displacement.length_squared() < 1e-12
	var support := _ground_start(space,start,tuning,stationary)
	if not support.ok: return support
	if stationary: return {"ok":true,"position":start,"path":[start]}
	return _ground_travel(space,start,displacement,tuning,support.normal)

func _ground_start(space: PhysicsDirectSpaceState3D, start: Vector3, tuning: Dictionary, stationary: bool) -> Dictionary:
	if not start_clear(space,start,tuning): return {"ok":false,"kind":"initial_overlap"}
	# Observe the current floor for direction. Actual full-capsule support is
	# required after movement, so a second full start cast adds no route proof.
	var depth := float(tuning.step_down)+float(tuning.contact_gap)*2
	var support := _footing(space,start,tuning,depth,false) if stationary else _floor(space,start,tuning,depth,false)
	return support if support.ok else {"ok":false,"kind":"support_lost"}

func _ground_travel(space: PhysicsDirectSpaceState3D, start: Vector3, displacement: Vector3, tuning: Dictionary, normal: Vector3, search: Variant = null) -> Dictionary:
	var remaining := _surface_tangent(displacement,normal)
	if remaining.length_squared() > 1e-12: remaining = remaining.normalized()*displacement.length()
	var position := start; var path: Array = [start]; var deflected := false
	var under_lip := false
	# Bound wall/slope resolution. Each iteration uses the engine's full capsule
	# contact travel/normal; no independent per-stride terrain reconstruction.
	for index in 3:
		if remaining.length_squared() < 1e-12: break
		var hit := _sweep(space,position,remaining,tuning)
		if hit.blocked and hit.normal.y < cos(deg_to_rad(float(tuning.walk_degrees))):
			var step := _step(space,position,remaining,tuning,search)
			if not step.is_empty():
				path.append_array(step.path.slice(1))
				return {"ok":true,"position":step.position,"path":path,"deflected":deflected}
		# After the step opportunity this hit irrevocably marks a deflection.
		# Only a clear-only proposal may stop here. Performed steps still slide.
		if hit.blocked and search != null:
			if search.get("check_edge",false) and hit.collider is StaticBody3D and absf(hit.normal.y) < 0.9:
				# A ray above this contact distinguishes a low obstacle from
				# a wall. It only selects headings. Never grants clearance.
				var high: Vector3 = start+Vector3.UP*(_shape.shape.height*0.5+float(tuning.step_up))
				var point: Vector3 = hit.point
				point.y = high.y
				var ray := PhysicsRayQueryParameters3D.create(high,point+(point-high).normalized()*float(tuning.contact_gap),_actor.collision_mask,[_actor.get_rid()])
				ray.hit_from_inside = true
				search.low_edge = space.intersect_ray(ray).is_empty()
			return {"ok":false,"kind":"route_deflected"}
		var travel: Vector3 = hit.travel
		if travel.length_squared() > 1e-12:
			var next := position+travel
			if not _supported_path(space,position,next,tuning): return {"ok":false,"kind":"unsafe_drop"}
			position = next; path.append(position)
		if not hit.blocked: break
		deflected = true
		var rest: Vector3 = remaining-travel
		if hit.normal.length_squared() < 0.5: break
		remaining = rest.slide(hit.normal)
		if not _walkable(hit.normal,tuning):
			# Dropping the downward component of a slide under a lip
			# leaves motion into the lip. Slide along its horizontal edge.
			if hit.normal.y < 0.0:
				under_lip = true
				var wall := Vector3(hit.normal.x,0,hit.normal.z).normalized()
				if not wall.is_zero_approx(): remaining = rest.slide(wall)
			remaining.y = 0
		if remaining.dot(displacement) <= 0.00000001: break
	var followed := _follow(space,position,tuning,float(tuning.step_down)+float(tuning.contact_gap)*2)
	if not followed.ok: return followed
	path.append_array(followed.path.slice(1))
	var requested := Vector2(displacement.x,displacement.z)
	var progress := Vector2(followed.position.x-start.x,followed.position.z-start.z)
	# Floor settling/recovery is not forward progress through a blocking door.
	if requested.length_squared() > 1e-12 and progress.dot(requested.normalized()) < minf(float(tuning.motion_margin),requested.length()*0.1): return {"ok":false,"kind":"blocked"}
	# Settling back onto the floor can bring the upper cap back into
	# contact. Require the same full volume as the next ground start.
	if under_lip and not contact_volume_clear(space,_shape.shape,followed.position,tuning): return {"ok":false,"kind":"blocked_endpoint"}
	return {"ok":true,"position":followed.position,"path":path,"deflected":deflected}

## Private to MOVE's synchronous search. No search object is stored on the
## body. As in segment(), restore any outer scratch even on rejection.
func _ground_candidate(search: Dictionary, displacement: Vector3, tuning: Dictionary) -> Dictionary:
	var previous_parameters := _motion_parameters; var previous_result := _motion_result
	_motion_parameters = search.parameters; _motion_result = search.hit
	var result := _ground_travel(search.space,search.start,displacement,tuning,search.normal,search)
	_motion_parameters = previous_parameters; _motion_result = previous_result
	return result

func segment(start: Vector3, displacement: Vector3, tuning: Dictionary, grounded: bool) -> Dictionary:
	# Scratch allocations belong only to this synchronous plan. Each native call
	# overwrites its result; callers receive detached vectors/current collider IDs.
	# Restore the outer scratch for a reentrant controlled composition, then drop
	# this plan's objects. No physical observation is cached between operations.
	var previous_parameters := _motion_parameters; var previous_result := _motion_result
	_motion_parameters = PhysicsTestMotionParameters3D.new(); _motion_result = PhysicsTestMotionResult3D.new()
	var result := _segment(start,displacement,tuning,grounded)
	finish_probe()
	_motion_parameters = previous_parameters; _motion_result = previous_result
	return result

func _segment(start: Vector3, displacement: Vector3, tuning: Dictionary, grounded: bool) -> Dictionary:
	if grounded: return _ground_plan(start,displacement,tuning)
	var space := _actor.get_world_3d().direct_space_state
	if not start_clear(space,start,tuning): return {"ok":false,"kind":"initial_overlap"}
	var hit := _sweep(space,start,displacement,tuning)
	if hit.blocked: return {"ok":false,"kind":"blocked"}
	return _air_endpoint(space,start,hit.travel,tuning)

func _air_endpoint(space: PhysicsDirectSpaceState3D, start: Vector3, travel: Vector3, tuning: Dictionary) -> Dictionary:
	var endpoint := start+travel
	# A native free-motion flag can still leave a rounded concave contact beyond
	# the admitted precision after slide cancellation. Certify the same complete
	# endpoint volume required on the next tick and by native reconstruction.
	if not contact_volume_clear(space,_shape.shape,endpoint,tuning): return {"ok":false,"kind":"blocked_endpoint"}
	return {"ok":true,"position":endpoint,"path":[start,endpoint]}

## Forced travel keeps ordinary steps and slides. Only an unsupported route
## may depart, and the entire horizontal path must still sweep clear. A lifted
## step plan or an upward surface tangent can never become a launch.
func forced_segment(start: Vector3, motion: Vector3, tuning: Dictionary, airborne: bool, drop: float) -> Dictionary:
	if not airborne:
		var ground := segment(start,motion,tuning,true)
		if ground.ok or ground.get("kind") != "unsafe_drop": return ground
		var departure := segment(start,motion,tuning,false)
		if departure.ok: departure.airborne = true
		return departure
	var result := _forced_air(start,motion,tuning,drop)
	finish_probe()
	return result

func _forced_air(start: Vector3, motion: Vector3, tuning: Dictionary, drop: float) -> Dictionary:
	var space := _actor.get_world_3d().direct_space_state
	if not start_clear(space,start,tuning): return {"ok":false,"kind":"initial_overlap"}
	var path := [start]
	var point := start
	if not motion.is_zero_approx():
		var across := _sweep(space,point,motion,tuning)
		var next: Vector3 = point+across.travel
		if next.y <= point.y and contact_volume_clear(space,_shape.shape,next,tuning):
			point = next; path.append(point)
	# Resolve gravity independently of a horizontal block. A rounded cap can
	# glance off a rim without finding walkable support beneath its centre.
	var remaining := Vector3.DOWN*drop
	var landed := false
	for iteration in 3:
		if remaining.length_squared() < 1e-14: break
		var hit := _sweep(space,point,remaining,tuning)
		var next: Vector3 = point+hit.travel
		if not contact_volume_clear(space,_shape.shape,next,tuning): break
		point = next; path.append(point)
		if not hit.blocked or not hit.collider is StaticBody3D: break
		if hit.normal.y > 0.001 and _floor(space,point,tuning,float(tuning.contact_gap)*2,false).ok:
			var support := _follow(space,point,tuning,float(tuning.contact_gap)*2)
			if support.ok and contact_volume_clear(space,_shape.shape,support.position,tuning):
				path.append_array(support.path.slice(1))
				point = support.position; landed = true; break
		if hit.normal.length_squared() < 0.5: break
		remaining = (remaining-Vector3(hit.travel)).slide(hit.normal)
		if remaining.y >= 0: break
	return {"ok":true,"position":point,"path":path,"airborne":not landed}

func perform(plan: Dictionary, _tuning: Dictionary) -> Dictionary:
	var actual: Array = [_actor.global_position]
	# MOVE validates current scope/from/sequence, media bounds and current actor
	# occupancy before entering here. No provider handoff or yield can intervene.
	# The native body-motion result already includes safe travel and recovery;
	# solving those identical requests again would duplicate collision work.
	for index in range(1,plan.path.size()):
		_actor.global_position = plan.path[index]
		actual.append(_actor.global_position)
	# Publish the final kinematic transform; direct-space snapshots can still lag,
	# so MOVE uses its current registry for same-packet actor occupancy.
	_actor.force_update_transform()
	_separating.clear()
	return {"position":_actor.global_position,"path":actual,"blocked":false}

func resize(height: float, position: Vector3, tuning: Dictionary) -> bool:
	if not start_clear(_actor.get_world_3d().direct_space_state,_actor.global_position,tuning): return false
	var shape := CapsuleShape3D.new(); shape.radius = _shape.shape.radius; shape.height = height
	var clear := _volume(_actor.get_world_3d().direct_space_state,shape,position,{"margin":tuning.motion_margin})
	finish_probe()
	return clear
