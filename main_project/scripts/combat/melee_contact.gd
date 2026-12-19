extends RefCounted
## Deterministic contacts on MOVE's current capsule, in the ready LOC space.
## Origin is actor capsule centre. Cones use each contact's horizontal direction.
## No acquisition thickness or positive reach epsilon is used.
static func within_cone(forward: Vector3, delta: Vector3, degrees: float) -> bool:
	if degrees == 180.0: return true # Explicit authored omnidirectional extension.
	var horizontal := Vector3(delta.x,0,delta.z)
	if horizontal.length_squared() < 1e-16: return forward.dot(delta) >= 0
	# Float32 Vector3 boundaries receive a conservative 0.00001-degree exclusion
	# strip. This never admits a point beyond an authored strict cone.
	var dot: float = float(forward.x)*float(horizontal.x)+float(forward.z)*float(horizontal.z)
	var cross: float = absf(float(forward.x)*float(horizontal.z)-float(forward.z)*float(horizontal.x))
	return rad_to_deg(atan2(cross,dot)) < degrees-0.00001

static func nearest_contact(origin: Vector3, pose: Dictionary) -> Vector3:
	var radius: float = pose.shape.radius
	var half_axis: float = maxf(0,float(pose.shape.height)*0.5-radius)
	var axis_point: Vector3 = pose.position+Vector3.UP*clampf(origin.y-pose.position.y,-half_axis,half_axis)
	var nearest: Vector3 = origin-axis_point
	if nearest.length() <= radius: return origin # Genuine overlap still requires obstruction checks.
	return axis_point+nearest.normalized()*radius

static func contacts(origin: Vector3, pose: Dictionary) -> Array:
	return surface_samples(pose,[nearest_contact(origin,pose)])

static func surface_samples(pose: Dictionary, points: Array = []) -> Array:
	var radius: float = pose.shape.radius
	var half_axis: float = maxf(0,float(pose.shape.height)*0.5-radius)
	# Fixed support surface inventory, including hemispherical caps. No RNG.
	for band in 7:
		var latitude := -PI*0.5+PI*float(band)/6.0
		var y: float = sin(latitude)*radius+(half_axis if latitude >= 0 else -half_axis)
		for azimuth in 16:
			var angle := TAU*float(azimuth)/16.0
			points.append(pose.position+Vector3(cos(angle)*cos(latitude)*radius,y,sin(angle)*cos(latitude)*radius))
	return points

static func capsule_blocks(from: Vector3, to: Vector3, pose: Dictionary) -> bool:
	var axis: float = maxf(0,float(pose.shape.height)*0.5-float(pose.shape.radius))
	var pair := Geometry3D.get_closest_points_between_segments(from,to,pose.position-Vector3.UP*axis,pose.position+Vector3.UP*axis)
	return pair[0].distance_squared_to(pair[1]) < pow(float(pose.shape.radius),2)

## Conservative rejection only. The existing sampled surface/cone/occlusion
## tests still decide admission. Outward float padding cannot extend reach.
static func beyond_reach(origin: Vector3, pose: Dictionary, reach: float) -> bool:
	var axis: float = maxf(0,float(pose.shape.height)*0.5-float(pose.shape.radius))
	var point: Vector3 = pose.position+Vector3.UP*clampf(origin.y-pose.position.y,-axis,axis)
	var padding: float = (1.0+origin.length()+pose.position.length()+reach)*0.000001
	return origin.distance_squared_to(point) > pow(reach+float(pose.shape.radius)+padding,2)

static func contact_reach(profile: Dictionary, start: bool) -> float:
	return float(profile.reach)*float(profile.metres_per_reference)+(float(profile.prediction_metres) if start else 0.0)

## A current stock step can disprove an actor start with one live LOC read.
## No pose is retained. Unavailable geometry and borderline contacts fall
## through to the ordinary validation, cone, blockers and solid rays.
static func outside_player_reach(core: RefCounted, scope: String, actor: String, ticket: Dictionary, profile: Dictionary) -> bool:
	var placement: Node = core.enemies.placement
	var space: PhysicsDirectSpaceState3D = placement.assembly.placement_space(ticket)
	if space == null: return false
	var source: Dictionary = placement._sensory_pose(scope,actor,ticket,space)
	var target: Dictionary = core.placement._sensory_pose(scope,ticket,space)
	return source.ok and target.ok and beyond_reach(source.position,target,contact_reach(profile,true))

static func query(core: RefCounted, scope: String, actor: String, target: String, ticket: Dictionary, profile: Dictionary, start: bool, touch: Dictionary = {}) -> Dictionary:
	var source: Dictionary = core.enemies.placement.sensory_pose(scope,actor,ticket)
	var intended: Dictionary = core.placement.sensory_pose(scope,ticket) if target == core.player_actor else core.enemies.placement.sensory_pose(scope,target,ticket)
	# CHAR/COMBAT already classify an absent/dead captured actor as a miss.
	# A still-required MOVE/LOC pose failing here is technical unavailability.
	if not source.ok or not intended.ok: return {"ok":false,"kind":"contact_pose_unavailable"}
	var space: PhysicsDirectSpaceState3D = core.enemies.placement.assembly.placement_space(ticket)
	if space == null: return {"ok":false,"kind":"geometry_unavailable"}
	var reach := contact_reach(profile,start)
	if beyond_reach(source.position,intended,reach): return {"ok":true,"kind":"miss"}
	var angle: float = profile.start_degrees if start else profile.commit_degrees
	var relative: Vector3 = intended.position-source.position
	var half_axis: float = maxf(0,float(intended.shape.height)*0.5-float(intended.shape.radius))
	var near_axis: Vector3 = intended.position+Vector3.UP*clampf(source.position.y-intended.position.y,-half_axis,half_axis)
	# Disambiguate an origin inside an overlapping rear capsule. Otherwise its
	# zero-distance point would silently restore the prohibited rear bypass.
	if source.position.distance_to(near_axis) <= float(intended.shape.radius) and not within_cone(source.forward,relative,angle): return {"ok":true,"kind":"miss"}
	# Only the synchronous tactical caller supplies the full MOVE roster.
	# The two rays have different origins and collision rules. Recheck melee
	# independently, including fresh endpoints, eligibility and world space.
	var shared: bool = (start and touch.get("ok",false) and touch.scope == scope
		and touch.ticket == ticket and touch.space == space
		and touch.poses.get(actor) == source and touch.poses.get(target) == intended)
	var first := nearest_contact(source.position,intended)
	var first_delta: Vector3 = first-source.position
	var first_eligible := first_delta.length_squared() <= reach*reach and within_cone(source.forward,first_delta,angle)
	var samples := []
	if not first_eligible:
		samples = _eligible_samples(source,intended,reach,angle)
		if samples.is_empty(): return {"ok":true,"kind":"miss"}
	var blockers := []
	if shared:
		# Same enclosing sphere as MOVE.contact_candidates. The player is
		# included separately by the ordinary query, without that exclusion.
		for other: String in touch.poses:
			if other in [actor,target]: continue
			var pose: Dictionary = touch.poses[other]
			if other == core.player_actor or pose.position.distance_to(source.position)-float(pose.shape.height)*0.5 <= reach:
				blockers.append(pose)
	else:
		var read := _blockers(core,scope,actor,target,ticket,source.position,reach)
		if not read.ok: return read
		blockers = read.poses
	if first_eligible:
		if _clear(space,source,intended,first,blockers): return _hit(source.position,first)
		samples = _eligible_samples(source,intended,reach,angle)
	for point: Vector3 in samples:
		if _clear(space,source,intended,point,blockers): return _hit(source.position,point)
	return {"ok":true,"kind":"blocked"}

static func _eligible_samples(source: Dictionary, intended: Dictionary, reach: float, angle: float) -> Array:
	var eligible := []
	for point: Vector3 in surface_samples(intended):
		var delta: Vector3 = point-source.position
		if delta.length_squared() <= reach*reach and within_cone(source.forward,delta,angle): eligible.append(point)
	return eligible

static func _blockers(core: RefCounted, scope: String, actor: String, target: String, ticket: Dictionary, origin: Vector3, reach: float) -> Dictionary:
	var blockers := []
	var roster: Array = core.enemies.sensory_roster(scope)
	if core.enemies.placement.has_method("contact_candidates"):
		var bounded: Dictionary = core.enemies.placement.contact_candidates(scope,ticket,roster,origin,reach)
		if not bounded.ok: return bounded
		roster = bounded.actors
	for other in roster+[core.player_actor]:
		if other in [actor,target]: continue
		var pose: Dictionary = core.placement.sensory_pose(scope,ticket) if other == core.player_actor else core.enemies.placement.sensory_pose(scope,other,ticket)
		if pose.ok: blockers.append(pose)
	return {"ok":true,"poses":blockers}

static func _clear(space: PhysicsDirectSpaceState3D, source: Dictionary, intended: Dictionary, point: Vector3, blockers: Array) -> bool:
	# Registry closes same-frame physics broad-phase lag for moving actors.
	for pose: Dictionary in blockers:
		if capsule_blocks(source.position,point,pose): return false
	var end: Vector3 = point if source.position.distance_squared_to(point) > 1e-16 else point+source.forward*0.000001
	var ray := PhysicsRayQueryParameters3D.create(source.position,end)
	ray.exclude = [source.rid,intended.rid]
	ray.hit_from_inside = true
	return space.intersect_ray(ray).is_empty()

static func _hit(origin: Vector3, point: Vector3) -> Dictionary:
	return {"ok":true,"kind":"contact","point":point,"origin":origin,"distance":origin.distance_to(point)}
