extends RefCounted
## WORLD-012/013. No scene state, activation or discovery grants. Town
## identity is the geographic key. An empty town is a valid answer.
const Areas = preload("res://scripts/data/exterior_areas.gd")
const FIELDS := ["layout","site","site_region","area","visit","doorway","pixel","region",
	"towns","town","town_region","hidden","overlap","interior","building","law","ambience","discovery","eligible"]
const SCOPES := ["towns","building","interior","law","ambience","discovery"]

static func empty() -> Dictionary:
	return {"ok":true,"towns":[],"town":"","town_region":"","hidden":false,"overlap":false,
		"building":[],"interior":[],"law":[],"ambience":[],"discovery":[],"eligible":[]}

## As in arrival_routes._axis, translated and directly rounded float32
## edges are both on the positive side. Never pad a footprint by a margin.
static func _after(value: float, edge: float, offset: float) -> bool:
	return value >= minf(Vector2(edge+offset,0).x,Vector2(Vector2(edge,0).x+offset,0).x)

static func at(grid: Dictionary, p: Vector3, origin: Vector3, sites := []) -> Dictionary:
	if not p.is_finite() or not origin.is_finite(): return {"ok":false,"kind":"unavailable"}
	var result := empty()
	if grid.is_empty() and sites.is_empty(): return result
	var candidates: Array = grid.get(Areas.cell(p-origin),[])
	if not sites.is_empty(): candidates = candidates+sites
	if candidates.is_empty(): return result
	var priority := -32769
	var winners := 0
	var ordinary := []
	var custom := []
	for area: Dictionary in candidates:
		var b: Array = area.bounds
		if not _after(p.x,b[0],origin.x) or _after(p.x,b[2],origin.x) or not _after(p.z,b[1],origin.z) or _after(p.z,b[3],origin.z): continue
		if area.policy != "town":
			result[area.policy].append(area.site)
			continue
		result.towns.append(area.site)
		if not area.hidden:
			if area.separate_discovery: custom.append(area.site)
			else: ordinary.append(area.site)
		if area.priority < priority: continue
		winners = winners+1 if area.priority == priority else 1
		priority = area.priority
		result.town = area.site
		result.town_region = area.region
		result.hidden = area.hidden
	if winners > 1: return {"ok":false,"kind":"ambiguous"}
	for id: String in custom:
		if id in result.discovery: ordinary.append(id)
	result.eligible = ordinary
	result.overlap = result.towns.size() > 1
	for field: String in ["towns","law","ambience","discovery","eligible"]:
		result[field].sort()
	return result

## LOC supplies the verified, placement-specific containment. Do not test
## the interior's local coordinates against outdoor bounds.
static func contained(parent: Dictionary, door: Dictionary) -> Dictionary:
	if not parent.get("ok",false) or not door.get("ok",false) or door.get("site") not in parent.towns or not door.has_all(["placement","building","interior","entrance","layout"]):
		return {"ok":false,"kind":"unavailable"}
	var child := parent.duplicate(true)
	child.area = "building"
	child.layout = door.layout
	child.building = [door.site,door.layout,door.placement,door.building]
	child.interior = child.building+[door.interior]
	child.doorway = door.entrance
	return child

static func change(previous: Dictionary, current: Dictionary, cause: String, serial: int, entrance := "") -> Dictionary:
	var fields := []
	for key: String in FIELDS:
		if previous[key] != current[key]: fields.append(key)
	if fields.is_empty(): return {}
	var reactions := []
	for phase: String in ["exit","entry"]:
		var source := previous if phase == "exit" else current
		var target := current if phase == "exit" else previous
		for key: String in SCOPES:
			if key not in fields: continue
			if key in ["building","interior"]:
				if not source[key].is_empty(): reactions.append({"phase":phase,"scope":key,"id":source[key]})
			else:
				for site: String in source[key]:
					if site not in target[key]: reactions.append({"phase":phase,"scope":key,"id":site})
	var offers := []
	for site: String in current.eligible:
		if site not in previous.eligible: offers.append(site)
	return {"session":current.session,"transition":serial,"cause":cause,"entrance":entrance,
		"previous":previous,"current":current,"fields":fields,"reactions":reactions,"offers":offers}

## Check the saved MOVE position against the same resolved street membership
## before accepting an exterior visit. The live fit is checked again at reveal.
static func saved_street(registry: RefCounted, host: String, pixel: Array, pose: Vector3, origin: Vector3, batch := {}) -> Dictionary:
	# Borrow only for the duration of one locked validation pass.
	if not batch.has(host):
		batch[host] = {"coverage":registry.point_query("world.arrivals",{"op":"coverage","host":host}),"districts":{}}
	var coverage: Dictionary = batch[host].coverage
	if not coverage.ok: return coverage
	var sites := []
	if coverage.get("streets",false):
		var cell := Vector2i(int(pixel[0]),int(pixel[1]))
		var districts: Dictionary = batch[host].districts
		if not districts.has(cell):
			districts[cell] = registry.point_query("world.arrivals",{"op":"district","host":host,"pixel":cell})
		var read: Dictionary = districts[cell]
		if not read.ok: return read
		sites = read.sites
	return at(coverage.presence,pose,origin,sites)
