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

static func contacts(origin: Vector3, pose: Dictionary) -> Array:
	var points: Array = []
	var radius: float = pose.shape.radius
	var half_axis: float = maxf(0,float(pose.shape.height)*0.5-radius)
	var axis_point: Vector3 = pose.position+Vector3.UP*clampf(origin.y-pose.position.y,-half_axis,half_axis)
	var nearest: Vector3 = origin-axis_point
	if nearest.length() <= radius:
		points.append(origin) # Genuine overlap; obstruction still checked below.
	else: points.append(axis_point+nearest.normalized()*radius)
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

static func query(core: RefCounted, scope: String, actor: String, target: String, ticket: Dictionary, profile: Dictionary, start: bool) -> Dictionary:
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
	var eligible_points: Array = []
	for point: Vector3 in contacts(source.position,intended):
		var delta: Vector3 = point-source.position
		if delta.length_squared() <= reach*reach and within_cone(source.forward,delta,angle): eligible_points.append(point)
	if eligible_points.is_empty(): return {"ok":true,"kind":"miss"}
	var blockers: Array = []
	var roster: Array = core.enemies.sensory_roster(scope)
	if core.enemies.placement.has_method("contact_candidates"):
		var bounded: Dictionary = core.enemies.placement.contact_candidates(scope,ticket,roster,source.position,reach)
		if not bounded.ok: return bounded
		roster = bounded.actors
	for other in roster+[core.player_actor]:
		if other in [actor,target]: continue
		var pose: Dictionary = core.placement.sensory_pose(scope,ticket) if other == core.player_actor else core.enemies.placement.sensory_pose(scope,other,ticket)
		if pose.ok: blockers.append(pose)
	for point: Vector3 in eligible_points:
		var delta: Vector3 = point-source.position
		var blocked := false
		# Registry closes same-frame physics broad-phase lag for moving actors.
		for pose: Dictionary in blockers:
			if capsule_blocks(source.position,point,pose): blocked = true; break
		if blocked: continue
		var ray := PhysicsRayQueryParameters3D.create(source.position,point if delta.length_squared() > 1e-16 else point+source.forward*0.000001)
		ray.exclude = [source.rid,intended.rid]
		ray.hit_from_inside = true
		if not space.intersect_ray(ray).is_empty(): continue
		return {"ok":true,"kind":"contact","point":point,"origin":source.position,"distance":delta.length()}
	return {"ok":true,"kind":"blocked"}
