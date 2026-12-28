extends RefCounted
## WORLD resolves named two-way routes from the locked DATA index. Neither
## map pixel nor a resident object is a route key. No request/visit state here.
const DOMAIN := "world.arrivals"
const N = preload("res://scripts/data/actor_input_formats.gd")
const Frame = preload("res://scripts/data/layout_geometry_frame.gd")
const FRAME := "world-rmb-pixel-metres-v1"
const TILE_METRES := 256.0 * Frame.CLASSIC_METRES
const PIXEL_METRES := 128.0 * TILE_METRES

var _registry: RefCounted

func _init(registry: RefCounted) -> void:
	_registry = registry

## Stable publication address. Doorway and arrival names belong to the winner.
func opening(site: String, dungeon: String) -> Dictionary:
	var matches := []
	for route: Dictionary in for_layout(dungeon,"dungeon"):
		if route.id == "packs/ph#entrance" and route.site == site and route.dungeon == dungeon:
			matches.append(route)
	if matches.size() == 1:
		var found := resolve(site,matches.front().doorway,"exit")
		if found.ok and found.route == matches.front(): return found
	return {"ok":false,"reason":"Restore the paired Privateer's Hold entrance and return route."}

func resolve(site: String, doorway: String, intent: String) -> Dictionary:
	if intent not in ["exit","enter"]: return {"ok":false,"reason":"Explicit traversal direction required."}
	var result: Dictionary = _registry.point_query(DOMAIN,{"site":site,"doorway":doorway})
	if not result.ok: return result
	var route: Dictionary = result.route
	result.source = route.dungeon if intent == "exit" else route.exterior
	result.destination = route.exterior if intent == "exit" else route.dungeon
	result.intent = intent
	return result

## The exterior terrain has its own fixed frame. A remote visit may be
## dormant while the player is outdoors or inside a building on that frame.
func home(route: Dictionary) -> Dictionary:
	if not route.get("automatic_dungeon",false):
		return {"ok":true,"route":route,"destination":route.exterior}
	var host := resolve(route.home_site,route.home_doorway,"exit")
	if not host.ok or host.destination != route.exterior: return {"ok":false}
	return host

func saved(state: Dictionary) -> Dictionary:
	var t: Dictionary = state.traversal
	var site: Variant = t.get("site",state.area.get("parent_site",state.location))
	if not site is String: return {"ok":false}
	var found := resolve(site,t.doorway,"exit" if state.area.kind == "dungeon" else "enter")
	if not found.ok or found.route.get("automatic_dungeon",false) != t.has("site") or found.route.version != t.get("version"):
		return {"ok":false}
	return found

func saved_home(state: Dictionary) -> Dictionary:
	var found := saved(state)
	if not found.ok: return found
	return home(found.route)

func anchors(layout: String, side: String) -> Array:
	var routes := for_layout(layout,side)
	if side == "exterior" and routes.is_empty():
		var frame: Dictionary = _registry.point_query(DOMAIN,{"op":"frame","host":layout})
		if frame.ok and not frame.route.is_empty(): routes.append(frame.route)
	return routes

## Only for assembly/preflight. Gameplay targets use resolve after a guarded hit.
func for_layout(layout: String, side: String) -> Array:
	var result: Dictionary = _registry.point_query(DOMAIN,{"layout":layout,"side":side})
	return result.routes if result.ok else []

## Offsets are east/south metres from the northwest corner of the pixel.
## The authored tile origin is measured from the southwest corner, as in DFU.
## Use scalar doubles so converting a far-away pixel cannot swallow small steps.
## origin_shift is the local position of the original layout origin after a rebase.
## One axis, positive east or south. Rounding the authored seam and then
## translating can differ from rounding once in local space. Both represent
## the same half-open edge. Use their exact bounds, with no fixed epsilon.
static func _axis(local: float, translation: float, tiles: int) -> Array:
	var metres := (local-translation)+tiles*TILE_METRES
	var seam := roundi(metres/PIXEL_METRES)
	var edge := (seam*128-tiles)*TILE_METRES
	var direct := Vector2(edge+translation,0).x
	var shifted := Vector2(Vector2(edge,0).x+translation,0).x
	if local >= minf(direct,shifted) and local <= maxf(direct,shifted):
		return [seam,0.0]
	var cell := floori(metres/PIXEL_METRES)
	return [cell,metres-cell*PIXEL_METRES]

static func _valid_anchor(anchor: Dictionary) -> bool:
	if anchor.get("frame",FRAME) != FRAME: return false
	for field: String in ["pixel","tile_origin"]:
		var pair: Variant = anchor.get(field)
		if not pair is Array or pair.size() != 2: return false
		for n: Variant in pair:
			if not N.integer(n,0 if field == "tile_origin" else -1000000,127 if field == "tile_origin" else 999999): return false
	return true

## A layout-sized offset is always separate from the integer map pixel.
## DATA owns classic longitude, reversed latitude and their tile remainders.
static func project(anchor: Dictionary, local: Vector3, origin_shift := Vector3.ZERO) -> Dictionary:
	if not _valid_anchor(anchor) or not Frame.bounded(local) or not Frame.origin_bounded(origin_shift):
		return {"ok":false,"reason":"Invalid geographic conversion, anchor or local pose."}
	var x := _axis(local.x,origin_shift.x,int(anchor.tile_origin[0]))
	var y := _axis(local.z,origin_shift.z,128-int(anchor.tile_origin[1]))
	var pixel := [int(anchor.pixel[0])+x[0],int(anchor.pixel[1])+y[0]]
	for value: int in pixel:
		if value < -1000000 or value >= 1000000: return {"ok":false,"reason":"Unsupported geographic domain."}
	return {"ok":true,"frame":FRAME,"pixel":pixel,"offset":[x[1],y[1]],"height":local.y-origin_shift.y}

# Residency works in the original exterior's frame. Express the sample as
# a local zero with a translated origin so project still rejects remote
# scene poses and the conversion never expands a collision-space bound.
static func exterior_point(anchor: Dictionary, p: Vector3) -> Dictionary:
	if Frame.bounded(p) or not anchor.has("doorway"): return travel(anchor,p)
	return project(anchor,Vector3.ZERO,-p)

static func geography(route: Dictionary, local: Vector3, side := "exterior", origin_shift := Vector3.ZERO) -> Dictionary:
	if not Frame.bounded(local) or not Frame.origin_bounded(origin_shift): return {"ok":false,"reason":"Invalid pose or origin."}
	if side in ["dungeon","building"]: return project(route,Vector3.ZERO)
	var extent: Variant = route.get("extent")
	if side != "exterior" or not extent is Dictionary or not extent.get("minimum") is Array or not extent.get("maximum") is Array or extent.minimum.size() != 3 or extent.maximum.size() != 3:
		return {"ok":false,"reason":"Required exterior extent unavailable."}
	for axis in 3:
		var point: float = local[axis]-origin_shift[axis]
		var lo: Variant = extent.minimum[axis]
		var hi: Variant = extent.maximum[axis]
		if not _number(lo) or not _number(hi) or point < lo or point > hi: return {"ok":false,"reason":"Pose outside prepared exterior extent."}
	return project(route,local,origin_shift)

## Conservative closed motion/flight envelope in authored metres. Include
## both banks of an exact tangent and all four pixels at a corner. Only
## the optional window clips. Refuse a huge sweep before enumerating it.
static func add_sweep(anchor: Dictionary, p: Vector3, radius: float, demand: Dictionary, capacity: int) -> bool:
	if not Frame.origin_bounded(p) or not is_finite(radius) or radius < 0 or radius > capacity*PIXEL_METRES: return false
	var x := int(anchor.tile_origin[0])
	var z := 128-int(anchor.tile_origin[1])
	var u := _axis(p.x-radius,0.0,x)
	var v := _axis(p.z-radius,0.0,z)
	var west := int(u[0])-int(u[1] == 0)
	var north := int(v[0])-int(v[1] == 0)
	var east := int(_axis(p.x+radius,0.0,x)[0])
	var south := int(_axis(p.z+radius,0.0,z)[0])
	if (east-west+1)*(south-north+1) > capacity: return false
	for j in range(north,south+1):
		for i in range(west,east+1):
			demand[Vector2i(int(anchor.pixel[0])+i,int(anchor.pixel[1])+j)] = true
			if demand.size() > capacity: return false
	return true

static func _number(n: Variant) -> bool:
	return (n is float or n is int) and is_finite(float(n))

static func unproject(route: Dictionary, position: Dictionary, origin_shift := Vector3.ZERO) -> Dictionary:
	if not _valid_anchor(route) or not Frame.origin_bounded(origin_shift) or position.get("frame") != FRAME or not position.get("pixel") is Array or position.pixel.size() != 2 or not position.get("offset") is Array or position.offset.size() != 2 or not _number(position.get("height")):
		return {"ok":false,"reason":"Matching geographic conversion required."}
	for axis in 2:
		if not N.integer(position.pixel[axis],-1000000,999999) or not _number(position.offset[axis]) or position.offset[axis] < 0 or position.offset[axis] >= PIXEL_METRES:
			return {"ok":false,"reason":"Noncanonical world position."}
	var local := Vector3(
		(float(position.pixel[0])-route.pixel[0])*PIXEL_METRES+position.offset[0]-route.tile_origin[0]*TILE_METRES+origin_shift.x,
		position.height+origin_shift.y,
		(float(position.pixel[1])-route.pixel[1])*PIXEL_METRES+position.offset[1]-(128-route.tile_origin[1])*TILE_METRES+origin_shift.z)
	var check := project(route,local,origin_shift)
	if not check.ok: return check
	for axis in 2:
		if check.pixel[axis] != position.pixel[axis] or absf(check.offset[axis]-position.offset[axis]) > Frame.POSITION_TOLERANCE: return {"ok":false,"reason":"Inexact world conversion."}
	if absf(check.height-position.height) > Frame.POSITION_TOLERANCE: return {"ok":false,"reason":"Inexact world height."}
	return {"ok":true,"position":local}

static func local_position(route: Dictionary, position: Dictionary, origin_shift := Vector3.ZERO) -> Dictionary:
	var result := unproject(route,position,origin_shift)
	if not result.ok: return result
	var check := geography(route,result.position,"exterior",origin_shift)
	return result if check.ok else check

## Only paired exteriors can request wilderness coverage. Projection alone
## authorizes nothing. WORLD must also qualify the live assignment, politics
## and swept terrain. Named doors still use the bounded geography() check.
static func travel(route: Dictionary, local: Vector3, side := "exterior", origin := Vector3.ZERO) -> Dictionary:
	if side == "exterior" and route.has("doorway"): return project(route,local,origin)
	return geography(route,local,side,origin)

static func restore_position(route: Dictionary, position: Dictionary, origin := Vector3.ZERO) -> Dictionary:
	if route.has("doorway"): return unproject(route,position,origin)
	return local_position(route,position,origin)
