extends RefCounted
## NPC-013 local steering in the original door frame. X spans the
## opening, Z crosses it. This suggests a step, never a clearance proof.
static func step(opening: Dictionary, start: Vector3, goal: Vector3, motion: Vector3, body: Dictionary, policy: Dictionary, mode: String) -> Vector3:
	var frame: Transform3D = opening.frame
	var half: Vector3 = opening.size*0.5
	if not frame.basis.y.is_equal_approx(Vector3.UP) or not frame.basis.is_equal_approx(frame.basis.orthonormalized()): return motion
	var origin := frame.inverse()*start
	if origin.length_squared() > float(policy.detour_metres)*float(policy.detour_metres) or absf(origin.y) >= half.y: return motion
	var pad := float(body.radius)+2.0*float(policy.surface.motion_margin)
	var clearance := half.x-pad
	var depth := half.z+pad
	if clearance <= 0.0 or half.z >= half.x: return motion
	var target := frame.inverse()*goal
	var side := signf(target.z)
	var distance := -origin.z*side
	# The destination must lead through this frame. Do not pull a
	# passer-by along the wall, or turn back once clear of the far jamb.
	if absf(target.z) <= depth or distance <= -depth or (distance < 0.0 and absf(origin.x) > half.x): return motion
	var span := absf(target.z)+distance
	var entry := maxf(0.0,distance-depth)/span
	var exit := (distance+depth)/span
	var first := lerpf(origin.x,target.x,entry)
	var last := lerpf(origin.x,target.x,exit)
	if maxf(absf(first),absf(last)) <= clearance: return motion
	if absf(first) > half.x+2.0*pad or absf(last) > half.x+2.0*pad: return motion
	if mode == "air":
		# Preserve the flight motor's vertical alignment under a header.
		var vertical := half.y-float(body.height)*0.5
		if absf(origin.y) > vertical or absf(lerpf(origin.y,target.y,exit)) > vertical: return motion
	# Reach the centre on the near side before turning through. Clamp
	# to the lateral distance left, even when a fast step could pass it.
	var advance := maxf(0.0,distance-depth) if absf(origin.x) > clearance else distance+depth
	var horizontal := frame.basis*Vector3(-origin.x,0,advance*side)
	var budget := Vector2(motion.x,motion.z).length()
	if horizontal.is_zero_approx() or budget < 0.000001: return motion
	return horizontal.limit_length(budget)+Vector3.UP*motion.y
