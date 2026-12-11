extends RefCounted
## Exact current source-mesh queries with bounded prospective transforms. Envelope
## boxes never certify clearance or player compression. Ordinary blocked motion
## waits; this family deliberately exposes no lethal policy.
const Motion = preload("res://scripts/move/mechanism_motion.gd")

static func shape_query(body: Node3D, center: Vector3, height: float, radius: float, margin: float) -> PhysicsShapeQueryParameters3D:
	var shape := CapsuleShape3D.new(); shape.radius = radius; shape.height = height
	var q := PhysicsShapeQueryParameters3D.new(); q.shape = shape
	q.transform.origin = center; q.margin = margin; q.collision_mask = 0xffffffff
	q.exclude = [body._actor.get_rid()]
	return q

static func member_overlap(body: Node3D, m: Dictionary, center: Vector3, height: float, radius: float, margin: float, at: float = 1.0) -> bool:
	var q := shape_query(body,center,height,radius,margin)
	var pose: Transform3D = m.from.interpolate_with(m.to,at)
	q.transform = m.from*pose.affine_inverse()*q.transform
	for hit: Dictionary in body._actor.get_world_3d().direct_space_state.intersect_shape(q,128):
		if hit.collider == m.body: return true
	return false

static func overlap(body: Node3D, members: Array, center: Vector3, height: float, radius: float, margin: float) -> Dictionary:
	for m: Dictionary in members:
		if member_overlap(body,m,center,height,radius,margin): return m
	return {}

static func route(body: Node3D, members: Array, start: Vector3, target: Vector3, height: float, radius: float, margin: float) -> bool:
	var q := shape_query(body,start,height,radius,margin)
	var excluded: Array[RID] = q.exclude
	for m: Dictionary in members: excluded.append(m.body.get_rid())
	q.exclude = excluded
	var space: PhysicsDirectSpaceState3D = body._actor.get_world_3d().direct_space_state
	if not space.intersect_shape(q,1).is_empty(): return false
	q.motion = target-start
	var cast := space.cast_motion(q)
	if cast.size() != 2 or cast[0] < 1.0: return false
	q.transform.origin = target; q.motion = Vector3.ZERO
	return space.intersect_shape(q,1).is_empty()

static func prepare(body: Node3D, packet: Dictionary, desired: String, tuning: Dictionary) -> Dictionary:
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
	var pushing := overlap(body,members,target,target_height,radius,margin)
	var group: String = carrier.get("group","") if attached else pushing.get("group","")
	if not pushing.is_empty():
		var displacement: Vector3 = pushing.to*(pushing.from.affine_inverse()*target)-target
		var direction := displacement.normalized()
		if direction.is_zero_approx(): return _wait(body,packet,desired,tuning,group)
		var lo := 0.0; var hi: float = target_height+radius*2.0+displacement.length()+margin*4.0
		if not overlap(body,members,target+direction*hi,target_height,radius,margin).is_empty(): return _wait(body,packet,desired,tuning,group)
		for index in 22:
			var mid := (lo+hi)*0.5
			if overlap(body,members,target+direction*mid,target_height,radius,margin).is_empty(): hi = mid
			else: lo = mid
		target += direction*(hi+margin*2.0)
	if not route(body,members,base+Vector3.UP*target_height*0.5,target,target_height,radius,margin):
		if desired == "standing" and state.physical.posture == "crouched":
			return prepare(body,packet,"crouched",tuning)
		return _wait(body,packet,desired,tuning,group)
	# Probe the full capsule against each moving source surface along the carried
	# path. <=1 cm / <=1 degree, bounded by the declared speed/interval envelopes.
	for m: Dictionary in members:
		var angle: float = m.from.basis.get_rotation_quaternion().angle_to(m.to.basis.get_rotation_quaternion())
		var corner: float = m.dimensions.length()*0.5+m.centre.length()
		var slices := maxi(1,maxi(ceili((m.from.origin.distance_to(m.to.origin)+corner*angle)/0.01),ceili(angle/deg_to_rad(1.0))))
		if slices > 64: return {"ok":false,"reason":"Source capsule sweep exceeds the qualified slice envelope."}
		for index in range(1,slices):
			var at := float(index)/slices
			if member_overlap(body,m,(base+Vector3.UP*target_height*0.5).lerp(target,at),target_height,radius,margin,at): return _wait(body,packet,desired,tuning,m.group)
	plan.passive = target-Vector3.UP*target_height*0.5-base
	return {"ok":true,"session":state.session,"serial":state.serial,"from":center,"from_height":height,"position":target,"height":target_height,"actual":"swimming" if swimming else "crouched" if target_height < standing.height else "standing","desired":desired,"pending_stand":not swimming and desired == "standing" and target_height < standing.height,"tuning":tuning.duplicate(true),"mechanism":plan}

static func _wait(body: Node3D, packet: Dictionary, desired: String, tuning: Dictionary, group: String) -> Dictionary:
	if not body._ground_owner.get_ref().mechanisms.wait_for_player(packet,group): return {"ok":false,"reason":"Current source obstruction acknowledgement unavailable."}
	return prepare(body,packet,desired,tuning)
