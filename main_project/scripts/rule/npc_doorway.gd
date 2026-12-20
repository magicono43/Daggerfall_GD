extends RefCounted
## NPC-013 local steering in the original door frame. X spans the
## opening, Z crosses it. This suggests a step, never a clearance proof.
static func step(opening: Dictionary, start: Vector3, goal: Vector3, motion: Vector3, body: Dictionary, policy: Dictionary, mode: String) -> Vector3:
	var passage := crossing(opening,start,goal,body,policy,mode)
	if passage.is_empty() or not passage.align: return motion
	var frame: Transform3D = opening.frame
	var origin: Vector3 = passage.origin
	var distance: float = passage.distance
	var depth: float = passage.depth
	var clearance: float = passage.clearance
	var side: float = passage.side
	# Reach the centre on the near side before turning through. Clamp
	# to the lateral distance left, even when a fast step could pass it.
	var advance := maxf(0.0,distance-depth) if absf(origin.x) > clearance else distance+depth
	var horizontal := frame.basis*Vector3(-origin.x,0,advance*side)
	var budget := Vector2(motion.x,motion.z).length()
	if horizontal.is_zero_approx() or budget < 0.000001: return motion
	return horizontal.limit_length(budget)+Vector3.UP*motion.y

## An already centred approach can still meet another body. Apply the
## same eligibility to that case as to a line that needs alignment.
static func crossing(opening: Dictionary, start: Vector3, goal: Vector3, body: Dictionary, policy: Dictionary, mode: String, exiting := false) -> Dictionary:
	var frame: Transform3D = opening.frame
	var half: Vector3 = opening.size*0.5
	if not frame.basis.y.is_equal_approx(Vector3.UP) or not frame.basis.is_equal_approx(frame.basis.orthonormalized()): return {}
	var origin := frame.inverse()*start
	if origin.length_squared() > float(policy.detour_metres)*float(policy.detour_metres) or absf(origin.y) >= half.y: return {}
	var pad := float(body.radius)+2.0*float(policy.surface.motion_margin)
	var clearance := half.x-pad
	var depth := half.z+pad
	if clearance <= 0.0 or half.z >= half.x: return {}
	var target := frame.inverse()*goal
	var side := signf(target.z)
	var distance := -origin.z*side
	# The destination must lead through this frame. Do not pull a
	# passer-by along the wall, or turn back once clear of the far jamb.
	if absf(target.z) <= depth or (distance < 0.0 and absf(origin.x) > half.x): return {}
	# A leader can already be beyond the far jamb while its trailing
	# neighbour still has to clear it. Never steer that leader back.
	if distance <= -depth and not exiting: return {}
	var span := absf(target.z)+distance
	if span <= 0.0: return {}
	var entry := maxf(0.0,distance-depth)/span
	var exit := maxf(0.0,distance+depth)/span
	var first := lerpf(origin.x,target.x,entry)
	var last := lerpf(origin.x,target.x,exit)
	if absf(first) > half.x+2.0*pad or absf(last) > half.x+2.0*pad: return {}
	if mode == "air":
		# Preserve the flight motor's vertical alignment under a header.
		var vertical := half.y-float(body.height)*0.5
		if absf(origin.y) > vertical or absf(lerpf(origin.y,target.y,exit)) > vertical: return {}
	var at_jamb := distance > 0 and distance <= depth+float(policy.surface.motion_margin) and absf(origin.x) > clearance
	return {"origin":origin,"distance":distance,"depth":depth,"clearance":clearance,
		"side":side,"align":maxf(absf(first),absf(last)) > clearance,"at_jamb":at_jamb}

## Order independently of MOVE's spatial cell iteration. Compare distances
## to a tenth of a millimetre so a rotated frame preserves symmetric ties.
static func precedes(a: Dictionary, actor: String, b: Dictionary, other: String) -> bool:
	var front := snappedf(a.distance,0.0001)-snappedf(b.distance,0.0001)
	if front != 0: return front < 0
	var lateral := snappedf(absf(a.origin.x),0.0001)-snappedf(absf(b.origin.x),0.0001)
	if lateral != 0: return lateral < 0
	return actor < other

## If converging shoulders would collide, the leader can advance parallel
## to the other body before turning toward the gap. At the near face the
## leader has no forward room. The follower backs away to let it centre.
static func merge_step(frame: Transform3D, passage: Dictionary, peer: Dictionary, first: bool, motion: Vector3) -> Vector3:
	var budget := Vector2(motion.x,motion.z).length()
	var forward: Vector3 = frame.basis.z*passage.side
	if not first:
		if peer.at_jamb: return -forward*budget+Vector3.UP*motion.y
		return Vector3.ZERO
	if passage.at_jamb: return Vector3.ZERO
	var advance := minf(budget,passage.distance-passage.depth)
	if advance <= 0.0: return motion
	return forward*advance+Vector3.UP*motion.y
