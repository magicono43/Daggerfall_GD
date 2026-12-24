extends RefCounted
## TIME-013. Per-estimate scratch only. No scene, actor, disclosure, or RNG
## reads. Authored estimates may supply capabilities unavailable to the player.
const Calendar = preload("res://scripts/time/calendar.gd")
const Policy = preload("res://scripts/data/travel_policy.gd")
const NEIGHBORS := [Vector2i.UP,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.DOWN,
	Vector2i(-1,-1),Vector2i(1,-1),Vector2i(-1,1),Vector2i(1,1)]
const LIMIT := 8192
var _cells := {}
var _read: Callable
var _policy: Dictionary
var _options: Dictionary
var _error := ""
var _factor := 256
var _minimum := 0

static func calculate(origin: Dictionary, destination: Dictionary, options: Dictionary,
		policy: Dictionary, read: Callable, revision: int) -> Dictionary:
	for end in [origin,destination]:
		if not end.get("id") is String or end.id.is_empty() or not end.get("pixel") is Vector2i or maxi(absi(end.pixel.x),absi(end.pixel.y))>1000000: return {"ok":false,"reason":"endpoint"}
	if not read.is_valid() or not options.has_all(["cautious","inn"]) or options.size()>5: return {"ok":false,"reason":"options"}
	for key: String in options:
		if key not in ["inn","cautious","horse","cart","ship"] or not options[key] is bool: return {"ok":false,"reason":"options"}
	var planner := new()
	planner._read = read
	planner._policy = policy
	planner._options = options
	planner._factor = int(policy.horse if options.get("horse",false) else policy.cart if options.get("cart",false) else policy.foot)
	return planner._estimate(origin,destination,revision)

## All validated factors are nonnegative. Even at the search limit the
## largest possible numerator is well within signed 64-bit arithmetic.
func _divide(value: int, unit: int) -> int:
	return (value+unit-1)/unit if _policy.rounding=="ceil" else value/unit

func _sample(p: Vector2i) -> Dictionary:
	if _cells.has(p): return _cells[p]
	if _cells.size()>=LIMIT:
		_error = "incomplete"
		return {}
	var row: Dictionary = _read.call(p)
	var result := {}
	if not row.get("ok",false):
		if row.get("kind")!="out_of_bounds": _error = "missing"
	elif not row.get("region") is String or not _policy.groups.has(row.get("category")):
		_error = "missing"
	else:
		var ocean: bool = row.category=="Ocean"
		if not ocean or _options.get("ship",false):
			var step := int(_policy.ocean)
			if not ocean: step = _divide(_divide(102*_factor,256)*(512-int(_policy.terrain[row.category])),256)
			if not _options.inn: step = _divide(int(_policy.camp)*step,256)
			result = {"pixel":p,"terrain":row.category,"region":row.region,"mode":"sea" if ocean else "land",
				"exposed":true,"minutes":step}
	_cells[p] = result
	return result

func _cross(a: Vector2i, b: Vector2i) -> bool:
	if _sample(b).is_empty(): return false
	# No cutting diagonally across blocked coastlines.
	return a.x==b.x or a.y==b.y or (not _sample(Vector2i(a.x,b.y)).is_empty() and not _sample(Vector2i(b.x,a.y)).is_empty())

func _direct(start: Vector2i, goal: Vector2i) -> Array:
	var d := goal-start
	var n := maxi(absi(d.x),absi(d.y))
	var prev := start
	var path := []
	for i in range(1,n+1):
		var p := start+Vector2i((absi(d.x)*i+n/2)/n*signi(d.x),(absi(d.y)*i+n/2)/n*signi(d.y))
		if not _cross(prev,p): return []
		path.append(p)
		prev = p
	return path

## A* with an admissible Chebyshev lower bound. The raw sum is monotone
## under final reckless halving. Strict improvement and row/column order
## break ties deterministically. Missing inputs never certify disconnection.
static func _less(a: Array, b: Array) -> bool:
	if a[0]!=b[0]: return a[0]<b[0]
	if a[1]!=b[1]: return a[1]<b[1]
	return a[2]<b[2]

func _detour(start: Vector2i, goal: Vector2i) -> Array:
	# Tighten the lower bound only if the direct walk failed.
	var land_min: int = (102*_factor/256)*(512-int(_policy.terrain.values().max()))/256
	_minimum = mini(int(_policy.ocean),land_min) if _options.get("ship",false) else land_min
	if not _options.inn: _minimum = _minimum*int(_policy.camp)/256
	var parent := {}
	var best := {start:0}
	var frontier := [[0,0,start]]
	while not frontier.is_empty() and _error.is_empty():
		var top: Array = frontier.pop_back()
		var p: Vector2i = top[2]
		if -top[1]!=best[p]: continue
		if p==goal:
			var path := []
			while p!=start:
				path.append(p)
				p = parent[p]
			path.reverse()
			return path
		for offset: Vector2i in NEIGHBORS:
			var q := p+offset
			if not _cross(p,q): continue
			var cost: int = best[p]+_cells[q].minutes
			if cost>=best.get(q,Calendar.MAX): continue
			best[q] = cost
			parent[q] = p
			var h := maxi(absi(goal.x-q.x),absi(goal.y-q.y))*_minimum
			var item := [-(cost+h),-cost,q]
			frontier.insert(frontier.bsearch_custom(item,_less),item)
	return []

func _estimate(origin: Dictionary, destination: Dictionary, revision: int) -> Dictionary:
	var start: Vector2i = origin.pixel
	var goal: Vector2i = destination.pixel
	var path := []
	var detour := false
	if start!=goal:
		if not _sample(goal).is_empty():
			path = _direct(start,goal)
			if path.is_empty() and _error.is_empty():
				detour = true
				path = _detour(start,goal)
		if path.is_empty() or not _error.is_empty():
			return {"ok":false,"reason":"no_path" if _error.is_empty() else _error,"visited":_cells.size()}
	var result := {"ok":true,"origin":origin,"destination":destination,"revision":revision,
		"options":_options,"visited":_cells.size(),"detour":detour,"segments":[],
		"land":0,"sea":0,"ocean_samples":0,"wait":0,"minutes":0,"duration_ms":0}
	var raw := 0
	for p: Vector2i in path:
		var leg: Dictionary = _cells[p].duplicate()
		raw += leg.minutes
		var total := raw if _options.cautious else _divide(raw,2)
		leg.minutes = total-result.minutes
		leg.offset_ms = result.duration_ms
		result[leg.mode] += leg.minutes
		if leg.mode=="sea": result.ocean_samples += 1
		result.minutes = total
		if total>Calendar.MAX/60000: return {"ok":false,"reason":"overflow"}
		result.duration_ms = total*60000
		result.segments.append(leg)
	if not path.is_empty() and _policy.wait>0:
		result.wait = int(_policy.wait)
		var wait: Dictionary = result.segments.back().duplicate()
		wait.merge({"minutes":result.wait,"mode":"wait","offset_ms":result.duration_ms},true)
		result.segments.append(wait)
		result.minutes += result.wait
		if result.minutes>Calendar.MAX/60000: return {"ok":false,"reason":"overflow"}
		result.duration_ms = result.minutes*60000
	return result
