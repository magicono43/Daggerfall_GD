extends RefCounted
## Validated DATA policy and MOVE's eligible clock/physical horizontal headings.
## No RNG, wall clock, saved history or missed-turn replay for sleeping actors.
static func step(current: Vector3, desired: Vector3, start_ns: int, end_ns: int, policy: Dictionary, idle: bool) -> Vector3:
	if policy.mode == "instant": return desired
	@warning_ignore("integer_division")
	var opportunities: int = end_ns/int(policy.interval_ns)-start_ns/int(policy.interval_ns)
	if opportunities <= 0: return current
	var angle := atan2(current.cross(desired).y,current.dot(desired))
	var tolerance := float(policy.idle_tolerance_degrees if idle else policy.moving_tolerance_degrees)
	if absf(angle) < deg_to_rad(tolerance) or absf(angle) < 1e-12: return current
	var amount := minf(absf(angle),deg_to_rad(float(policy.step_degrees))*float(opportunities))
	return current.rotated(Vector3.UP,signf(angle)*amount).normalized()
