extends RefCounted
## Viewport coordinates. In particular, don't synthesize motion between edges.
static func move(h, point: Vector2, delta := Vector2.RIGHT) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	event.global_position = point
	event.relative = delta
	h.host.get_viewport().push_input(event,true)

static func edge(h, point: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = point
	event.global_position = point
	event.pressed = down
	h.host.get_viewport().push_input(event,true)

static func frame(h, label: String) -> Image:
	if DisplayServer.get_name()=="headless":
		await h.host.get_tree().process_frame
		return null
	await RenderingServer.frame_post_draw
	var image: Image = h.host.get_viewport().get_texture().get_image()
	h.check(label+" captured",OK,image.save_png(h.sandbox.path_join(label+".png")))
	return image

# Sample the middle of the one-logical-pixel top stroke. A translucent
# hover edge over textured stone must not count as solid navigation ink.
static func inspect(h, control: Control, label: String, navigation: bool, ink: Color, focused := true) -> void:
	var bounds := control.get_global_rect()
	var image := await frame(h,label)
	var style := control.get_theme_stylebox("focus")
	h.check(label+" focus owner",focused,control.has_focus())
	h.check(label+" effective frame",navigation,focused and style is StyleBoxFlat and style.border_color==ink)
	h.check(label+" stable bounds",bounds,control.get_global_rect())
	if image==null: return
	var y := floori(bounds.position.y+0.5*control.get_global_transform_with_canvas().get_scale().y)
	var pixels := 0
	var hits := 0
	for x in range(ceili(bounds.position.x)+3,floori(bounds.end.x)-3):
		var color := image.get_pixel(x,y)
		if absf(color.r-ink.r)+absf(color.g-ink.g)+absf(color.b-ink.b)<0.035: hits += 1
		pixels += 1
	h.observations[label] = [bounds,ink.to_html(),hits,pixels]
	h.check(label+" drawn edge",true,pixels>0 and (hits>pixels*0.85 if navigation else hits<pixels*0.15))
