extends Control
## One transform for the raster, disclosed marks and all pointer hits.
const Tiles = preload("res://scripts/ui/place_tiles.gd")
const Sheets = preload("res://scripts/data/map_sheets.gd")
var view: Control
var camera: Node2D
var overlay: Control
var hits := []
var dots := {}
var center := Vector2.ZERO
var angle := 0.0
var zoom := 1.0
var matrix := Transform2D.IDENTITY
var drag := 0
var start: Vector2
var moved := false
var identify := Vector2.INF
var visible_flash := false
var region_mask: Texture2D
var _mask_sheet := -1
var _pin_texture: Texture2D
var _offset := Vector2.ONE

func fit_edges(scale_factor: Vector2) -> void:
	var offset := Vector2.ONE/scale_factor
	if offset==_offset: return
	_offset = offset
	if not dots.is_empty(): queue_redraw()

func player_mask(sheet: int) -> bool:
	if sheet==_mask_sheet: return region_mask!=null
	_mask_sheet = sheet
	region_mask = null
	if sheet<0 or not view.by_sheet.has(sheet): return false
	var picker: PackedByteArray = view.planes.picker
	var first := 12*320
	var end := first+320*160
	var index := picker.find(128+sheet,first)
	if index<0 or index>=end: return false
	var image := Image.create(320,160,false,Image.FORMAT_RGBA8)
	while index>=0 and index<end:
		image.set_pixel(index%320,(index-first)/320,Color.WHITE)
		index = picker.find(128+sheet,index+1)
	region_mask = ImageTexture.create_from_image(image)
	return true

func setup(owner_view: Control) -> void:
	view = owner_view
	position = Vector2(1,1) if view.local else Vector2(0,12)
	size = Vector2(318,169) if view.local else Sheets.SIZE
	clip_contents = true
	focus_mode = Control.FOCUS_ALL
	overlay = Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.size = size
	add_child(overlay)
	overlay.draw.connect(paint)
	gui_input.connect(pointer)
	mouse_exited.connect(func(): view.hover(""))

func reset_tiles(build: bool) -> void:
	if is_instance_valid(camera):
		camera.hide()
		camera.queue_free()
	camera = null
	if not build: return
	camera = Node2D.new()
	add_child(camera)
	move_child(camera,0)
	for ground in [true,false]:
		if ground and not view.settings.layers.roads: continue
		var tiles := Tiles.new()
		tiles.build(view.model,ground,view.settings.colors,view.detail and view.settings.layers.landmarks)
		camera.add_child(tiles)

func update_transform() -> void:
	if view.local and not view.model.is_empty():
		var bounds: Rect2 = view.model.bounds
		center = center.clamp(bounds.position,bounds.end)
	elif not view.local:
		var half := size/(2.0*zoom)
		center = center.clamp(half,size-half)
	matrix = Transform2D(angle,Vector2.ONE*zoom,0.0,Vector2.ZERO)
	matrix.origin = size*0.5-matrix.basis_xform(center)
	if is_instance_valid(camera):
		camera.position = matrix.origin
		camera.scale = Vector2.ONE*zoom
		camera.rotation = angle
	hits.clear()
	queue_redraw()
	overlay.queue_redraw()
	view.represent()

func recenter() -> void:
	angle = 0.0
	center = size*0.5
	zoom = 1.0
	if view.local and not view.model.is_empty():
		var bounds: Rect2 = view.model.bounds
		center = view.marker.get("point",bounds.get_center())
		zoom = 0.84 if view.marker.has("point") else clampf(minf(size.x/bounds.size.x,size.y/bounds.size.y)*0.93,0.10,1.2)
	update_transform()

func pan(distance: Vector2) -> void:
	center += distance.rotated(-angle)/zoom
	update_transform()

func magnify(factor: float, at := Vector2.INF) -> void:
	if not view.local and view.destinations.region.is_empty(): return
	if not at.is_finite(): at = size*0.5
	var anchor := matrix.affine_inverse()*at
	zoom = clampf(zoom*factor,0.10,3.38) if view.local else clampf(zoom*factor,1.0,2.0)
	center = anchor-((at-size*0.5)/zoom).rotated(-angle)
	update_transform()

func project_pins() -> void:
	dots.clear()
	_pin_texture = null
	for row: Dictionary in view.pins:
		var point := Sheets.project(view.sheet,view.page,Vector2(row.pixel))
		if not Rect2(Vector2.ZERO,size).has_point(point): continue
		if not dots.has(point): dots[point] = []
		dots[point].append(row)
	# A single palette raster serves all five passes at any zoom. Rebuild only
	# for a changed sheet or disclosure, never during pan or identification.
	if view.settings.symbols.pin=="square" and not dots.is_empty() and not is_instance_valid(view.custom):
		var image := Image.create(320,160,false,Image.FORMAT_RGBA8)
		for point: Vector2 in dots:
			image.set_pixel(int(point.x),int(point.y),_pin_color(point))
		_pin_texture = ImageTexture.create_from_image(image)
	queue_redraw()
	overlay.queue_redraw()

func _pin_color(point: Vector2) -> Color:
	var type: int = dots[point][0].type
	if view.pin_override or type<0 or type>=Sheets.PIN_COLORS or type==13: return Color(view.settings.colors.pin)
	return view.planes.colors[type]

func _pins(offset: Vector2, edge: bool) -> void:
	var tint := Color8(0,0,0,128) if edge else Color.WHITE
	if _pin_texture!=null:
		draw_texture(_pin_texture,offset,tint)
	else:
		for point: Vector2 in dots:
			_symbol(self,point+Vector2(0.5,0.5)+offset,view.settings.symbols.pin,tint if edge else _pin_color(point),1.5)

func _draw() -> void:
	if not is_instance_valid(view) or view.layer.is_empty() or is_instance_valid(view.custom): return
	if view.local:
		draw_rect(Rect2(Vector2.ZERO,size),Color(view.settings.colors.ground))
	elif view.sheet_image!=null:
		draw_set_transform_matrix(matrix)
		draw_texture_rect(view.sheet_image,Rect2(Vector2.ZERO,size),false)
		if view.settings.outlines:
			for direction: Vector2 in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
				_pins(direction*_offset/zoom,true)
		_pins(Vector2.ZERO,false)
		draw_set_transform_matrix(Transform2D.IDENTITY)

func _symbol(canvas: Control, p: Vector2, shape: String, color: Color, radius: float) -> void:
	match shape:
		"square": canvas.draw_rect(Rect2(p-Vector2.ONE*radius,Vector2.ONE*2.0*radius),color)
		"diamond": canvas.draw_colored_polygon(PackedVector2Array([p+Vector2.UP*radius,p+Vector2.RIGHT*radius,p+Vector2.DOWN*radius,p+Vector2.LEFT*radius]),color)
		"ring": canvas.draw_arc(p,radius,0,TAU,14,color,1.0)
		"cross":
			canvas.draw_line(p-Vector2.RIGHT*radius,p+Vector2.RIGHT*radius,color,1.0)
			canvas.draw_line(p-Vector2.UP*radius,p+Vector2.UP*radius,color,1.0)

func _labels() -> void:
	hits.clear()
	var occupied := [Rect2(0,0,318,15)]
	var colors: Dictionary = view.settings.colors
	var sorted: Array = view.model.marks.duplicate()
	sorted.sort_custom(func(a,b): return _priority(a)>_priority(b))
	for mark: Dictionary in sorted:
		var point: Vector2 = matrix*Vector2(mark.point)
		if not Rect2(Vector2.ZERO,size).has_point(point): continue
		var priority := _priority(mark)
		var color := Color(colors.selected if priority==2 else (colors.quest if priority==1 else colors.ink))
		hits.append({"box":Rect2(point-Vector2(5,5),Vector2(10,10)),"key":mark.building})
		if priority>0: _symbol(overlay,point,view.settings.symbols.selected if priority==2 else view.settings.symbols.quest,color,5)
		else: overlay.draw_circle(point,1.4,color)
		if mark.label.is_empty() or (priority==0 and (not view.settings.layers.labels or zoom<0.4)): continue
		var display: Dictionary = view.display(mark.label)
		var font: Font = display.font
		var width := minf(205,ceilf(font.get_string_size(display.text,HORIZONTAL_ALIGNMENT_LEFT,-1,7).x)+3)
		for offset in [-15,6,-26,17]:
			var box := Rect2(clampf(point.x-width*0.5,1,size.x-width-1),point.y+offset,width,10)
			if box.end.y>size.y or occupied.any(func(other): return other.intersects(box)): continue
			occupied.append(box)
			hits.append({"box":box,"key":mark.building})
			overlay.draw_rect(box,Color(0.05,0.04,0.02,0.74))
			overlay.draw_string(font,box.position+Vector2(2,8),display.text,HORIZONTAL_ALIGNMENT_LEFT,width-2,7,color)
			break

func _priority(mark: Dictionary) -> int:
	return 2 if mark.building==view.selected else (1 if mark.quest else 0)

func paint() -> void:
	if not is_instance_valid(view) or view.layer.is_empty() or is_instance_valid(view.custom): return
	var colors: Dictionary = view.settings.colors
	if not view.local:
		var color := Color(colors.identify)
		if view.destinations.region.is_empty():
			if visible_flash and region_mask!=null: overlay.draw_texture(region_mask,Vector2.ZERO,color)
			return
		if visible_flash and identify.is_finite():
			var p := matrix*identify
			overlay.draw_rect(Rect2(0,p.y,size.x,zoom),color)
			overlay.draw_rect(Rect2(p.x,0,zoom,size.y),color)
		if zoom==1 and view.sheet_image!=null:
			overlay.draw_texture_rect(view.art.border,Rect2(Vector2.ZERO,size),false)
		return
	if view.model.is_empty(): return
	_labels()
	if not view.marker.has("point"): return
	var p: Vector2 = matrix*Vector2(view.marker.point)
	if view.marker.kind=="player":
		var d: Vector2 = view.marker.direction.rotated(angle)
		var normal := d.orthogonal()
		overlay.draw_colored_polygon(PackedVector2Array([p+d*6,p-d*5+normal*4,p-d*2,p-d*5-normal*4]),Color(colors.player))
	elif view.marker.kind=="entrance": _symbol(overlay,p,view.settings.symbols.entrance,Color(colors.entrance),4.5)

func hit(p: Vector2) -> Array:
	if view.frame.get("revision")!=view.shell.core.world.discovery.revision: return []
	if not Rect2(Vector2.ZERO,size).has_point(p): return []
	if view.local:
		for item: Dictionary in hits:
			if item.box.has_point(p): return [item.key]
		for mark: Dictionary in view.model.get("marks",[]):
			if (matrix*Vector2(mark.point)).distance_to(p)<=5: return [mark.building]
		return []
	if view.destinations.region.is_empty():
		var code: int = view.planes.picker[(int(p.y)+12)*320+int(p.x)]-128
		if view.by_sheet.has(code): return [view.by_sheet[code]]
		return []
	var pixel := matrix.affine_inverse()*p
	var best := 3.5/zoom
	var result := []
	for at: Vector2 in dots:
		var distance := (at+Vector2(0.5,0.5)).distance_to(pixel)
		if distance>best: continue
		if distance<best: result = []
		best = distance
		result.append_array(dots[at])
	return result

func pointer(event: InputEvent) -> void:
	if not view.active() or not view.dialog.layer.is_empty(): return
	if event is InputEventMouseMotion:
		if drag!=0:
			moved = moved or start.distance_to(event.position)>1
			if moved:
				if drag==MOUSE_BUTTON_LEFT: pan(-event.relative)
				elif view.local:
					angle += event.relative.x*0.012
					update_transform()
		elif not view.local and event.shift_pressed and zoom>1:
			center = event.position
			update_transform()
			view.hover_point(event.position,hit(event.position))
		else: view.hover_point(event.position,hit(event.position))
	elif event is InputEventMouseButton:
		if event.pressed:
			grab_focus()
			if not view.local and event.button_index==MOUSE_BUTTON_MIDDLE:
				view.command("inspect" if event.shift_pressed else "recenter")
			elif event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
				magnify(1.25 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 0.8,event.position)
			elif event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
				drag = event.button_index
				start = event.position
				moved = false
		elif drag==event.button_index:
			drag = 0
			if moved or not view.refresh(): return
			if event.button_index==MOUSE_BUTTON_RIGHT:
				if view.local: view.command("recenter")
				elif not view.destinations.region.is_empty():
					if zoom>1: recenter()
					else:
						center = event.position.floor()
						zoom = 2.0
						update_transform()
					view.hover_point(event.position,hit(event.position))
			elif event.button_index==MOUSE_BUTTON_LEFT and view.finish_find(): return
			else: view.pick_point(event.position,hit(event.position))
