extends RefCounted
## One immutable geometry receipt for drawing and display-to-camera input.
## Coordinates are viewport canvas pixels; source coordinates are target pixels.
static func prepare(display: Rect2, source: Vector2i, aspect: float, integer: bool, dock: float) -> Dictionary:
	if not display.has_area() or source.x < 1 or source.y < 1 or not is_finite(aspect) or aspect <= 0 or not is_finite(dock) or dock < 0 or dock >= display.size.y:
		return {"ok":false,"kind":"invalid_view_geometry"}
	var available := Rect2(display.position,display.size-Vector2(0,dock))
	# Preserve source width, round the aspect-corrected height to the nearest
	# physical pixel. Fit uses this same corrected raster, avoiding crop/drift.
	var corrected := Vector2(source.x,maxi(1,roundi(source.x/aspect)))
	var factor := minf(available.size.x/corrected.x,available.size.y/corrected.y)
	var effective := "fit"
	if integer and factor >= 1:
		factor = floorf(factor)
		effective = "integer"
	elif integer: effective = "fit (integer target does not fit)"
	var extent := Vector2(maxi(1,floori(corrected.x*factor)),maxi(1,floori(corrected.y*factor)))
	var frame := Rect2(available.position+((available.size-extent)*0.5).floor(),extent)
	return {"ok":true,"display":display,"available":available,"frame":frame,"source":source,"corrected":Vector2i(corrected),"hud":Rect2(Vector2(display.position.x,available.end.y),Vector2(display.size.x,dock)),"effective_scaling":effective}

static func world_point(geometry: Dictionary, display_point: Vector2) -> Dictionary:
	if not geometry.get("ok",false) or not geometry.frame.has_point(display_point): return {"ok":false,"kind":"outside_world"}
	return {"ok":true,"point":(display_point-geometry.frame.position)/geometry.frame.size*Vector2(geometry.source)}

static func display_point(geometry: Dictionary, world: Vector2) -> Vector2:
	return geometry.frame.position+world/Vector2(geometry.source)*geometry.frame.size
