extends RefCounted
## Exact current source-mesh queries with bounded prospective transforms. Envelope
## bounds only reject disjoint pairs. Ordinary blocked motion
## waits; this family deliberately exposes no lethal policy.
const Source = preload("res://scripts/move/source_mechanisms.gd")
const Motion = preload("res://scripts/move/mechanism_motion.gd")

static func shape_query(body: Node3D, center: Vector3, height: float, radius: float, margin: float) -> PhysicsShapeQueryParameters3D:
	var shape := CapsuleShape3D.new(); shape.radius = radius; shape.height = height
	var q := PhysicsShapeQueryParameters3D.new(); q.shape = shape
	q.transform.origin = center; q.margin = margin; q.collision_mask = 0xffffffff
	q.exclude = [body._actor.get_rid()]
	return q

enum Contact { CLEAR, TOUCHING, UNKNOWN }

static func member_overlap(body: Node3D, m: Dictionary, center: Vector3, height: float, radius: float, margin: float, at: float = 1.0, stats: Variant = null, query: PhysicsShapeQueryParameters3D = null) -> Contact:
	var q := query if query != null else shape_query(body,center,height,radius,margin)
	var pose: Transform3D = m.from.interpolate_with(m.to,at)
	q.transform = m.from*pose.affine_inverse()*Transform3D(Basis.IDENTITY,center)
	var space: PhysicsDirectSpaceState3D = body._actor.get_world_3d().direct_space_state
	for page in 3:
		var started := Time.get_ticks_usec() if stats != null else 0
		var hits := space.intersect_shape(q,128)
		if stats != null:
			stats.player_queries = stats.get("player_queries",0)+1
			stats.player_query_usec = stats.get("player_query_usec",0)+Time.get_ticks_usec()-started
			if page: stats.query_retries = stats.get("query_retries",0)+1
		for hit: Dictionary in hits:
			if hit.collider == m.body: return Contact.TOUCHING
		if hits.size() < 128: return Contact.CLEAR
		# Only this member matters. Exclude complete unrelated bodies, never
		# individual triangles or a guessed prefix of the next result set.
		if q == query: q = shape_query(body,center,height,radius,margin); q.transform = query.transform
		var excluded: Array[RID] = q.exclude
		for hit: Dictionary in hits:
			if hit.rid not in excluded: excluded.append(hit.rid)
		q.exclude = excluded
	return Contact.UNKNOWN

static func overlap(body: Node3D, members: Array, center: Vector3, height: float, radius: float, margin: float, stats: Variant = null, query: PhysicsShapeQueryParameters3D = null) -> Dictionary:
	for m: Dictionary in members:
		if query == null and m.has("dimensions"):
			var extent := Vector3(radius,height*0.5,radius)
			if not Source.swept_bounds(m).intersects(AABB(center-extent,extent*2).grow(margin)): continue
		match member_overlap(body,m,center,height,radius,margin,1.0,stats,query):
			Contact.TOUCHING: return m
			Contact.UNKNOWN: return {"uncertain":true,"group":m.group}
	return {}

static func route(body: Node3D, members: Array, start: Vector3, target: Vector3, height: float, radius: float, margin: float) -> bool:
	var q := shape_query(body,start,height,radius,margin)
	var excluded: Array[RID] = q.exclude
	for m: Dictionary in members: excluded.append(m.body.get_rid())
	q.exclude = excluded
	if body.has_method("rider_clearance") and not body.rider_clearance(q,target): return false
	var space: PhysicsDirectSpaceState3D = body._actor.get_world_3d().direct_space_state
	if not space.intersect_shape(q,1).is_empty(): return false
	q.motion = target-start
	var cast := space.cast_motion(q)
	if cast.size() != 2 or cast[0] < 1.0: return false
	q.transform.origin = target; q.motion = Vector3.ZERO
	return space.intersect_shape(q,1).is_empty()

static func prepare(body: Node3D, packet: Dictionary, desired: String, tuning: Dictionary) -> Dictionary:
	var provider: RefCounted = body._ground_owner.get_ref().mechanisms.provider.get_ref()
	var stats: Variant = provider.costs if provider != null and provider.get("measure_motion") == true else null
	var started := Time.get_ticks_usec() if stats != null else 0
	var result := _plan(body,packet,desired,tuning,stats)
	if stats != null:
		stats.rider_calls = stats.get("rider_calls",0)+1
		stats.rider_usec = stats.get("rider_usec",0)+Time.get_ticks_usec()-started
	return result

static func _plan(body: Node3D, packet: Dictionary, desired: String, tuning: Dictionary, stats: Variant) -> Dictionary:
	var sample: Dictionary = packet.sample
	var members: Array = sample.members
	var state: Dictionary = body.snapshot()
	var standing: Dictionary = body._receipts[state.handoff_id].policy
	var height: float = state.shape.height; var radius: float = state.shape.radius
	var margin: float = maxf(tuning.motion_margin,packet.policy.compression_metres)
	var center: Vector3 = state.position; var base := center-Vector3.UP*height*0.5
	var support: Dictionary = body._ground_support(body._actor.get_world_3d().direct_space_state,center,{"radius":radius,"height":height,"margin":margin},tuning,tuning.contact_gap*3)
	var carrier := Motion.member_for_collider(sample,int(support.get("collider",0))) if not body.air.airborne else {}
	# Local-axis levers remain controls, never tilted player parents/support motors.
	if not carrier.is_empty() and carrier.from.basis != carrier.to.basis: carrier = {}
	var attached: bool = not carrier.is_empty() and packet.policy.carry
	var target_height: float = tuning.crouch_height if desired == "crouched" else standing.height
	var swimming: bool = state.physical.mode == "swimming"
	if swimming: target_height = height
	var target_base: Vector3 = carrier.to*(carrier.from.affine_inverse()*base) if attached else base
	var target := target_base+Vector3.UP*target_height*0.5
	var active: bool = members.any(func(m: Dictionary): return m.from != m.to)
	var plan := {"packet":packet,"attached":attached,"support":carrier.get("support",""),"local_point":carrier.from.affine_inverse()*base if attached else Vector3.ZERO,"point_velocity":((carrier.to.origin-carrier.from.origin)/sample.delta).limit_length(2.0) if attached else Vector3.ZERO,"yaw":0.0,"passive":Vector3.ZERO,"forced":false,"lethal":false,"opposing":{}}
	if not active:
		var ordinary: Dictionary = body.prepare_swim_posture(body._ground_owner.get_ref(),state.session,desired,tuning) if swimming else body.prepare_ground_posture(body._ground_owner.get_ref(),state.session,desired,tuning)
		if ordinary.ok: ordinary.mechanism = plan
		return ordinary
	# Cover both postures, the full carried path and any qualified push
	# (6.4 m/s corner speed plus capsule radius about a rotating pivot).
	var extent := Vector3(radius,target_height*0.5,radius)
	var start := base+Vector3.UP*target_height*0.5
	var path := AABB(start-extent,extent*2).merge(AABB(target-extent,extent*2))
	path = path.expand(base+Vector3.UP*height)
	path = path.grow((6.4+PI*(radius+target_height))*sample.delta+margin*8.0+0.002)
	var candidates := []
	for m: Dictionary in members:
		if Source.swept_bounds(m).intersects(path): candidates.append(m)
	if stats != null:
		stats.capsule_pairs = stats.get("capsule_pairs",0)+members.size()
		stats.capsule_skips = stats.get("capsule_skips",0)+members.size()-candidates.size()
	members = candidates
	var query := shape_query(body,start,target_height,radius,margin)
	var pushing := overlap(body,members,target,target_height,radius,margin,stats,query)
	var group: String = carrier.get("group","") if attached else pushing.get("group","")
	if pushing.has("uncertain"): return _wait(body,packet,desired,tuning,group,stats)
	if not pushing.is_empty():
		if stats != null: stats.pushes = stats.get("pushes",0)+1
		var displacement: Vector3 = pushing.to*(pushing.from.affine_inverse()*target)-target
		var direction := displacement.normalized()
		if direction.is_zero_approx(): return _wait(body,packet,desired,tuning,group,stats)
		# Search only the distance this surface could actually have displaced
		# the capsule. A distant clear point may be behind a second surface.
		var lo := 0.0
		var hi: float = displacement.length()+margin*4.0
		if not overlap(body,members,target+direction*hi,target_height,radius,margin,stats,query).is_empty(): return _wait(body,packet,desired,tuning,group,stats)
		for index in 22:
			var mid := (lo+hi)*0.5
			var contact := overlap(body,members,target+direction*mid,target_height,radius,margin,stats,query)
			if contact.has("uncertain"): return _wait(body,packet,desired,tuning,group,stats)
			if contact.is_empty(): hi = mid
			else: lo = mid
		target += direction*(hi+margin*2.0)
		if not overlap(body,members,target,target_height,radius,margin,stats,query).is_empty(): return _wait(body,packet,desired,tuning,group,stats)
	if not route(body,members,base+Vector3.UP*target_height*0.5,target,target_height,radius,margin):
		if desired == "standing" and state.physical.posture == "crouched":
			return _plan(body,packet,"crouched",tuning,stats)
		return _wait(body,packet,desired,tuning,group,stats)
	# Probe the full capsule against each moving source surface along the carried
	# path. <=1 cm / <=1 degree, bounded by the declared speed/interval envelopes.
	for m: Dictionary in members:
		var angle: float = m.from.basis.get_rotation_quaternion().angle_to(m.to.basis.get_rotation_quaternion())
		var corner: float = m.dimensions.length()*0.5+m.centre.length()
		var slices := maxi(1,maxi(ceili((m.from.origin.distance_to(m.to.origin)+corner*angle+target.distance_to(base+Vector3.UP*target_height*0.5))/0.01),ceili(angle/deg_to_rad(1.0))))
		if slices > 128: return {"ok":false,"reason":"Source capsule sweep exceeds the qualified slice envelope."}
		for index in range(1,slices):
			var at := float(index)/slices
			if member_overlap(body,m,(base+Vector3.UP*target_height*0.5).lerp(target,at),target_height,radius,margin,at,stats,query) != Contact.CLEAR: return _wait(body,packet,desired,tuning,m.group,stats)
	plan.passive = target-Vector3.UP*target_height*0.5-base
	return {"ok":true,"session":state.session,"serial":state.serial,"from":center,"from_height":height,"position":target,"height":target_height,"actual":"swimming" if swimming else "crouched" if target_height < standing.height else "standing","desired":desired,"pending_stand":not swimming and desired == "standing" and target_height < standing.height,"tuning":tuning.duplicate(true),"mechanism":plan}

static func _wait(body: Node3D, packet: Dictionary, desired: String, tuning: Dictionary, group: String, stats: Variant) -> Dictionary:
	if stats != null: stats.player_retries = stats.get("player_retries",0)+1
	# A stationary peer can obstruct a carried rider. Hold the actual
	# moving group, always removing at least one proposal per retry.
	var moving: Array = packet.sample.members.filter(func(m): return m.from != m.to)
	if not moving.is_empty() and not moving.any(func(m): return m.group == group): group = moving[0].group
	if not body._ground_owner.get_ref().mechanisms.wait_for_player(packet,group): return {"ok":false,"reason":"Current source obstruction acknowledgement unavailable."}
	return _plan(body,packet,desired,tuning,stats)
