extends Control
## All points supplied here have already passed LOC disclosure. Screen/picking
## transforms share the same viewport/camera and logical map rectangle.
var view: Control
var micromap: TextureRect
var _last_micro := {}

func setup() -> void:
	var style: Dictionary = view.profile.micromap
	if not style.enabled: return
	# Native-panel coordinates are independent of the clipped 3D panel.
	micromap = TextureRect.new()
	micromap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	micromap.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	micromap.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	micromap.position = Vector2(style.rect[0],style.rect[1])
	micromap.size = Vector2(style.rect[2],style.rect[3])
	view._canvas.add_child(micromap)
	sync()

func sync() -> void:
	if micromap == null: return
	var micro: Dictionary = view.model.micromap
	if micro == _last_micro: return
	var image := micro_image(micro,view.profile.micromap)
	var texture := micromap.texture as ImageTexture
	if texture != null and Vector2i(texture.get_size()) == image.get_size():
		texture.update(image)
	else:
		micromap.texture = ImageTexture.create_from_image(image)
	# The LOC cell dictionary is replaced wholesale. Copy marker values so
	# pose-only polls can mutate the displayed model independently.
	_last_micro = micro.duplicate()

# DFU Automap.UpdateMicroMapTexture uses a lower-left origin, one block of
# padding before the minimum and a square at least seven blocks across.
# Cells cover the whole layout. Only the player and valid arrival are pinned.
static func micro_image(micro: Dictionary, style: Dictionary) -> Image:
	var low := Vector2i((Vector2(micro.player) * 0.5).floor())
	var high := low
	if micro.has("entrance"):
		var arrival := Vector2i((Vector2(micro.entrance) * 0.5).floor())
		low = low.min(arrival)
		high = high.max(arrival)
	for cell: Vector2i in micro.cells:
		low = low.min(cell)
		high = high.max(cell)
	var origin := (Vector2i.ONE - low) * 2
	var span := high - low
	var side := maxi(7,maxi(span.x,span.y)+2) * 2
	var image := Image.create(side,side,false,Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	var border := Color(style.border if style.qol else style.yellow)
	var inner := Color(style.inner if style.qol else style.yellow)
	for cell: Vector2i in micro.cells:
		image.fill_rect(Rect2i(origin + cell*2,Vector2i(2,2)),border if micro.cells[cell] else inner)
	if micro.has("entrance"):
		image.set_pixelv(origin + micro.entrance,Color(style.entrance))
	image.set_pixelv(origin + micro.player,Color(style.player))
	image.flip_y()
	return image

func _draw() -> void:
	if view == null or view.model.is_empty() or not is_instance_valid(view.camera): return
	var c: Camera3D = view.camera; var model: Dictionary = view.model
	for route: Dictionary in model.get("routes",[]):
		for i in 2:
			var at: Vector3 = route.points[i]
			if at.y > view.slice_y or c.is_position_behind(at): continue
			var ink := Color(view.profile.colors.get("teleporter_in" if i == 0 else "teleporter_out","8366ff" if i == 0 else "5b47b3"))
			draw_set_transform(view.screen_point(at),0,Vector2(1,2))
			draw_circle(Vector2.ZERO,2.0,ink)
			draw_set_transform(Vector2.ZERO)
	for n: Dictionary in model.notes:
		if n.position.y > view.slice_y or c.is_position_behind(n.position): continue
		var point = view.screen_point(n.position); var ink = Color(view.profile.colors.note)
		draw_polyline(PackedVector2Array([point+Vector2(0,-3),point+Vector2(3,0),point+Vector2(0,3),point+Vector2(-3,0),point+Vector2(0,-3)]),ink,1)
		if n.id == view.selected.get("note"): draw_circle(point,4,ink,false,1)
	if not view.selected.is_empty() and view.selected.has("position"):
		var point = view.screen_point(view.selected.position); draw_circle(point,2.2,Color.WHITE,false,0.7)

