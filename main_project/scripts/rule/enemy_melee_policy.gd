extends RefCounted
## Pure arithmetic on validated DATA/CHAR inputs; COMBAT retains assigned draws.
static func interval_ns(p: Dictionary, draw: int, level: int, adjustment: int) -> int:
	return int(round(float(maxi(0,draw-int(p.level_factor)*(level-int(p.level_anchor))+adjustment))/float(p.interval_divisor)*1e9))
static func opportunity_passes(p: Dictionary, speed: int, draw: int) -> bool:
	var s := maxi(int(p.speed_floor),speed)
	return draw >= s/int(p.gate_divisor)+int(p.gate_offset)
static func timing(p: Dictionary, permanent: int, live: int) -> Dictionary:
	var scale := clampf(float(permanent)/float(maxi(int(p.speed_floor),live)),float(p.timing_min),float(p.timing_max))
	return {"windup_ns":maxi(1,int(round(float(p.windup_ns)*scale))),"recovery_ns":maxi(1,int(round(float(p.recovery_ns)*scale)))}
