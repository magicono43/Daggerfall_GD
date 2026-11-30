extends RefCounted
## Pure supported policies; caller retains draws and owns the source.
static func tested(raw: float) -> int:
	return mini(100,int(raw))
static func scaled(raw: float, level: int, category: String, mode: String) -> float:
	return raw*level if mode == "baseline-level" and category in ["C1","C2","P1","P2"] else raw
static func success(raw: float, draw: int) -> bool:
	return tested(raw) > 0 and draw < tested(raw)
