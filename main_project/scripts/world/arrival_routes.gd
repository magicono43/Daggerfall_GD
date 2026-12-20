extends RefCounted
## WORLD resolves named two-way routes from the locked DATA index. Neither
## map pixel nor a resident object is a route key. No request/visit state here.
const DOMAIN := "world.arrivals"
const Frame = preload("res://scripts/data/layout_geometry_frame.gd")
const FRAME := "world-rmb-pixel-metres-v1"
const TILE_METRES := 256.0 * Frame.CLASSIC_METRES
const PIXEL_METRES := 128.0 * TILE_METRES

var _registry: RefCounted

func _init(registry: RefCounted) -> void:
	_registry = registry

func resolve(site: String, doorway: String, intent: String) -> Dictionary:
	if intent not in ["exit","enter"]: return {"ok":false,"reason":"Explicit traversal direction required."}
	var result: Dictionary = _registry.point_query(DOMAIN,{"site":site,"doorway":doorway})
	if not result.ok: return result
	var route: Dictionary = result.route
	result.source = route.dungeon if intent == "exit" else route.exterior
	result.destination = route.exterior if intent == "exit" else route.dungeon
	result.intent = intent
	return result

## Only for assembly/preflight. Gameplay targets use resolve after a guarded hit.
func for_layout(layout: String, side: String) -> Array:
	var result: Dictionary = _registry.point_query(DOMAIN,{"layout":layout,"side":side})
	return result.routes if result.ok else []

## Offsets are east/south metres from the northwest corner of the pixel.
## The authored tile origin is measured from the southwest corner, as in DFU.
## Use scalar doubles so converting a far-away pixel cannot swallow small steps.
## origin_shift is the local position of the original layout origin after a rebase.
static func geography(route: Dictionary, local: Vector3, side := "exterior", origin_shift := Vector3.ZERO) -> Dictionary:
	if side not in ["exterior","dungeon"] or not local.is_finite() or not origin_shift.is_finite() or not route.has_all(["pixel","extent","tile_origin"]):
		return {"ok":false,"reason":"Coherent WORLD route, pose and origin required."}
	var point := local - origin_shift if side == "exterior" else Vector3.ZERO
	if side == "exterior":
		for axis in 3:
			if point[axis] < float(route.extent.minimum[axis]) or point[axis] > float(route.extent.maximum[axis]):
				return {"ok":false,"reason":"Pose outside prepared exterior extent."}
	var east := float(route.tile_origin[0]) * TILE_METRES + point.x
	var south := PIXEL_METRES - float(route.tile_origin[1]) * TILE_METRES + point.z
	var dx := floori(east / PIXEL_METRES)
	var dy := floori(south / PIXEL_METRES)
	return {"ok":true,"frame":FRAME,"pixel":[int(route.pixel[0])+dx,int(route.pixel[1])+dy],
		"offset":[east-dx*PIXEL_METRES,south-dy*PIXEL_METRES],"height":point.y}

## Inverse for settled exterior poses only. An indoor anchor never supplies MOVE's pose.
static func local_position(route: Dictionary, position: Dictionary, origin_shift := Vector3.ZERO) -> Dictionary:
	if position.get("frame") != FRAME or not position.get("pixel") is Array or position.pixel.size() != 2 or not position.get("offset") is Array or position.offset.size() != 2 or not position.has("height") or not route.has_all(["pixel","tile_origin","extent"]):
		return {"ok":false,"reason":"Matching exterior conversion required."}
	for value: Variant in position.pixel+position.offset+[position.height]:
		if (not value is float and not value is int) or not is_finite(float(value)): return {"ok":false,"reason":"Non-numeric world component."}
	for axis in 2:
		if position.offset[axis] < 0 or position.offset[axis] >= PIXEL_METRES or position.pixel[axis] != roundf(position.pixel[axis]):
			return {"ok":false,"reason":"Noncanonical world position."}
	var point := Vector3(
		(float(position.pixel[0])-route.pixel[0])*PIXEL_METRES+position.offset[0]-route.tile_origin[0]*TILE_METRES,
		position.height,
		(float(position.pixel[1])-route.pixel[1])*PIXEL_METRES+position.offset[1]-PIXEL_METRES+route.tile_origin[1]*TILE_METRES)
	var local := point+origin_shift
	var check := geography(route,local,"exterior",origin_shift)
	if not check.ok: return check
	for axis in 2:
		if check.pixel[axis] != position.pixel[axis] or absf(check.offset[axis]-position.offset[axis]) > Frame.POSITION_TOLERANCE: return {"ok":false,"reason":"Inexact world conversion."}
	if absf(check.height-position.height) > Frame.POSITION_TOLERANCE: return {"ok":false,"reason":"Inexact world height."}
	return {"ok":true,"position":local}
