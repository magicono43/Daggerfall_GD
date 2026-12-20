extends Control
## Pixel hit testing uses the same native coordinate surface as the visible art.
signal item_activated(index: int)
signal item_right_clicked(index: int)
signal item_hovered(index: int)
var pose := {}
func configure(value: Dictionary) -> void:
	pose = value
	size = value.texture.get_size()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()
func hit(point: Vector2) -> int:
	var x := floori(point.x); var y := floori(point.y)
	if x < 0 or y < 0 or x >= int(size.x) or y >= int(size.y): return -1
	return pose.hits[y*int(size.x)+x]
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT] and event.pressed:
		var index := hit(event.position)
		if index >= 0:
			if event.button_index == MOUSE_BUTTON_RIGHT: item_right_clicked.emit(index)
			else: item_activated.emit(index)
		accept_event()
	elif event is InputEventMouseMotion: item_hovered.emit(hit(event.position))
func _draw() -> void:
	if not pose.is_empty(): draw_texture(pose.texture,Vector2.ZERO)
