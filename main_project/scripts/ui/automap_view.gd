extends Control
## Runtime camera, selection, focus and draft only. LOC supplies disclosed meshes;
## the independent SubViewport has no collision, actors, actions or gameplay audio.
const TARGETS = preload("res://scripts/data/automap_profile.gd").CONTROLS
const MODES = ["cutout","wireframe","transparent"]
const CONTINUOUS = ["forward","backward","left","right","rotate_left","rotate_right","up","down"]
# Logical selector rectangles in AMAP00I0.IMG, not the selected control layout.
const FRAME_CONTROLS = {"grid":[78,171,27,19],"forward":[105,171,21,19],"backward":[126,171,21,19],"left":[149,171,21,19],"right":[170,171,21,19],"rotate_left":[193,171,21,19],"rotate_right":[214,171,21,19],"up":[237,171,21,19],"down":[258,171,21,19],"exit":[281,171,37,19]}
var shell: RefCounted
var layer = ""
var scope = ""
var profile = {}
var model = {}
var buttons = {}
var selected = {}
var pivot = Vector3.ZERO
var center = Vector3.ZERO
var distance = 28.0
var yaw = 0.0
var pitch = 55.0
var slice_y = 0.0
var top_view = false
var mode = 0
var camera: Camera3D
var _canvas: Control
var _viewport: SubViewport
var _map: TextureRect
var _overlay: Control
var _world: Node3D
var _status: Label
var _compass: Control
var _grid: TextureRect
var _entries = {}
var _nodes = {}
var _entry_groups = {}
var _group_members = {}
var _materials = {}
var _shaders = {} # Shared programs for this opening, never per segment.
var _held = {}
var _down = {}
var _drag = 0
var _poll = 0.0
var _child = ""
var _popup: Panel
var _editor: TextEdit
var _child_buttons: Array[Button] = []
var _return_focus: WeakRef
var _edit_hit = {}
var _edit_note = ""
var _epoch = 0
var _size = Vector2.ZERO
var _ui_scale = -1.0
func bind(value: RefCounted) -> void: shell = value
func capabilities() -> Dictionary: return {"contract":"automap-view-v1","targets":TARGETS}
func _ready() -> void:
	name = "DungeonAutomap"; z_index = 26; mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); hide(); shell.core.retiring.connect(retire)
func active() -> bool:
	return not layer.is_empty() and shell.windows.top().get("id") in [layer,_child]
func open() -> Dictionary:
	if not layer.is_empty() or shell.core.busy() or not shell.windows.top().is_empty(): return {"ok":false,"kind":"busy"}
	var ready: Dictionary = shell.core.automap.ensure()
	if not ready.ok: return ready
	var read: Dictionary = shell.core.automap.projection(shell.core.snapshot().session)
	if not read.ok: return read
	var art: RefCounted = shell.host.controller.providers.automap_art
	if art == null: return {"ok":false,"reason":"Required automap artwork provider is unavailable."}
	var frame: Dictionary = art.resolve(read.profile.art.frame); var grid: Dictionary = art.resolve(read.profile.art.grid)
	var compass: Dictionary = art.resolve(read.profile.art.compass); var strip: Dictionary = art.resolve(read.profile.art.compass_strip)
	if not frame.ok or not grid.ok or not compass.ok or not strip.ok: return {"ok":false,"reason":"Required automap artwork is unavailable. Repair the selected content."}
	var opened: Dictionary = shell.windows.open("automap",read.session,{"hide_hud":true})
	if opened.kind != "applied": return {"ok":false,"kind":opened.kind}
	layer = opened.id; scope = read.session; profile = read.profile; model = read
	selected.clear(); _held.clear(); _down.clear(); _drag = 0; _poll = 0
	for physical: Dictionary in shell.action_input.physical_down(): _down["%s:%d" % [physical.kind,physical.code]] = true
	build(frame.texture,grid.texture,compass.texture,strip.texture); recenter(); show(); refresh(); _map.grab_focus()
	return {"ok":true}
func retire(session: String) -> void:
	if scope == session: clear()
func clear() -> void:
	_epoch += 1; hide(); layer = ""; scope = ""; _child = ""; selected.clear(); model.clear(); profile.clear(); _held.clear(); _down.clear(); _entries.clear(); _nodes.clear(); _materials.clear(); _shaders.clear(); _child_buttons.clear(); _edit_hit.clear(); _edit_note = ""; _drag = 0
	if is_instance_valid(_canvas):
		# Detach owned meshes before dummy-renderer material release.
		for node: Node in _canvas.find_children("*","MeshInstance3D",true,false): node.mesh = null
		_canvas.hide(); _canvas.queue_free()
	_canvas = null; _viewport = null; camera = null; _popup = null; _editor = null; _return_focus = null; buttons.clear()
	_size = Vector2.ZERO; _ui_scale = -1.0
	_entry_groups.clear(); _group_members.clear()
func close() -> void:
	if not active(): return
	if not _child.is_empty(): dismiss()
	shell.windows.close(layer,true); clear(); shell.action_input.native_handoff(); shell.schedule_render()
func back() -> void:
	if not _child.is_empty(): dismiss()
	else: close()
func ink(parent: Control, value: String, rect: Rect2, wrap = false) -> Label:
	var label = Label.new(); label.text = value; label.position = rect.position; label.size = rect.size
	label.add_theme_font_size_override("font_size",7); label.add_theme_color_override("font_color",Color(profile.colors.ink)); label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF; label.clip_text = true; parent.add_child(label); return label
func style(button: Button, transparent = false) -> void:
	button.add_theme_font_size_override("font_size",7); button.add_theme_color_override("font_color",Color(profile.colors.ink))
	for state in ["normal","hover","pressed","focus"]:
		var box = StyleBoxFlat.new(); box.bg_color = Color(0.08,0.09,0.1,0 if transparent and state == "normal" else 0.93); box.border_color = Color("b5a571")
		box.set_border_width_all(1 if state == "focus" else 0); box.content_margin_left = 1; box.content_margin_right = 1; box.content_margin_top = 0; box.content_margin_bottom = 0
		button.add_theme_stylebox_override(state,box)
func build(frame: Texture2D, grid: Texture2D, compass: Texture2D, strip: Texture2D) -> void:
	_canvas = Control.new(); _canvas.size = Vector2(320,200); _canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; add_child(_canvas)
	var shade = ColorRect.new(); shade.color = Color.BLACK; shade.position = Vector2(-10000,-10000); shade.size = Vector2(20000,20000); _canvas.add_child(shade)
	var image = TextureRect.new(); image.texture = frame; image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; image.size = Vector2(320,200); image.mouse_filter = Control.MOUSE_FILTER_IGNORE; _canvas.add_child(image)
	# Move actual control artwork with edited hit regions. Restore the stone
	# behind relocated originals before drawing selected sprite rectangles.
	for id: String in FRAME_CONTROLS:
		var stock: Array = FRAME_CONTROLS[id]; var selected_rect: Array = profile.controls[id]
		if selected_rect == stock: continue
		var cover = ColorRect.new(); cover.color = Color("626260"); cover.position = Vector2(stock[0],stock[1]); cover.size = Vector2(stock[2],stock[3]); cover.mouse_filter = Control.MOUSE_FILTER_IGNORE; _canvas.add_child(cover)
	_viewport = SubViewport.new(); _viewport.own_world_3d = true; _viewport.size = Vector2i(954,507); _viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS; _canvas.add_child(_viewport)
	_viewport.transparent_bg = profile.background == "stone"
	_world = Node3D.new(); _viewport.add_child(_world)
	var environment = WorldEnvironment.new(); var settings = Environment.new(); settings.background_mode = Environment.BG_COLOR; settings.background_color = Color(profile.colors.background); settings.tonemap_mode = Environment.TONE_MAPPER_LINEAR; environment.environment = settings; _world.add_child(environment)
	camera = Camera3D.new(); camera.near = 0.02; camera.far = 1200; _world.add_child(camera); camera.current = true
	_map = TextureRect.new(); _map.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _map.texture = _viewport.get_texture(); _map.position = Vector2(1,1); _map.size = Vector2(318,169); _map.stretch_mode = TextureRect.STRETCH_SCALE; _map.focus_mode = Control.FOCUS_ALL; _map.clip_contents = true; _canvas.add_child(_map)
	_map.gui_input.connect(map_input)
	_overlay = preload("res://scripts/ui/automap_overlay.gd").new(); _overlay.view = self; _overlay.size = _map.size; _overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE; _map.add_child(_overlay)
	_grid = TextureRect.new(); _grid.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _grid.texture = grid
	var grid_rect: Array = profile.controls.grid; _grid.position = Vector2(grid_rect[0],grid_rect[1]); _grid.size = Vector2(grid_rect[2],grid_rect[3]); _grid.mouse_filter = Control.MOUSE_FILTER_IGNORE; _canvas.add_child(_grid)
	_compass = preload("res://scripts/ui/automap_compass.gd").new(); _compass.view = self; _compass.frame = compass; _compass.strip = strip
	var compass_rect: Array = profile.controls.compass; _compass.position = Vector2(compass_rect[0],compass_rect[1]); _compass.size = Vector2(compass_rect[2],compass_rect[3]); _compass.mouse_filter = Control.MOUSE_FILTER_IGNORE; _canvas.add_child(_compass)
	for id: String in TARGETS:
		var r: Array = profile.controls[id]; var button = Button.new(); button.position = Vector2(r[0],r[1]); button.size = Vector2(r[2],r[3]); button.clip_contents = true
		style(button,id not in ["mode","note","inspect","help"]); button.tooltip_text = profile.labels[id]+"\n"+profile.help[id]; button.set_meta("accessible_label",profile.labels[id]); _canvas.add_child(button); buttons[id] = button
		if FRAME_CONTROLS.has(id):
			var stock: Array = FRAME_CONTROLS[id]; var ratio = frame.get_size()/Vector2(320,200)
			var atlas = AtlasTexture.new(); atlas.atlas = frame; atlas.region = Rect2(Vector2(stock[0],stock[1])*ratio,Vector2(stock[2],stock[3])*ratio)
			var sprite = TextureRect.new(); sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; sprite.texture = atlas; sprite.size = button.size; sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE; button.add_child(sprite)
			if id == "grid": sprite.visible = false # The dynamic 3D icon is drawn below.
			if id == "exit" and profile.labels.exit.to_lower() != "exit":
				var cover = ColorRect.new(); cover.color = Color(profile.colors.background); cover.position = Vector2(3,3); cover.size = button.size-Vector2(6,6); cover.mouse_filter = Control.MOUSE_FILTER_IGNORE; button.add_child(cover)
				var caption = ink(button,profile.labels.exit,Rect2(Vector2(3,2),button.size-Vector2(6,4)))
				caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); caption.offset_left = 3; caption.offset_right = -3; caption.offset_top = 2; caption.offset_bottom = -2
				caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if id in ["mode","note","inspect","help"]: button.text = profile.labels[id]
		button.pressed.connect(func():
			if active() and _child.is_empty() and id in ["compass","grid","exit","mode","note","inspect","help"]: command(id))
		button.gui_input.connect(func(event: InputEvent): control_input(id,event))
	_status = ink(_canvas,"",Rect2(2,191,316,9)); _status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rebuild_geometry()
func rebuild_geometry() -> void:
	var groups = {}; var retained_materials = {}; _entries.clear(); _entry_groups.clear()
	for e: Dictionary in model.entries:
		_entries[e.id] = e
		var group: String = e.part+":"+str(e.current)
		_entry_groups[e.id] = group
		if not groups.has(group): groups[group] = []
		groups[group].append(e.id)
	for group: String in groups:
		var ids: Array = groups[group]; var e: Dictionary = _entries[ids[0]]
		var material_key = str(e.material.get_instance_id() if e.material != null else 0)+":"+str(e.current)
		retained_materials[material_key] = true
		if not _materials.has(material_key): _materials[material_key] = preload("res://scripts/ui/automap_material.gd").create(e.material,not e.current,profile.colors,_shaders)
		var node: MeshInstance3D = _nodes.get(group)
		if node == null:
			node = MeshInstance3D.new(); _world.add_child(node); _nodes[group] = node
		if _group_members.get(group,[]) != ids:
			# Only authorized leaves enter the batch. A coarse source mesh is
			# never submitted with shader-side visibility flags for hidden parts.
			node.mesh = batch_mesh(ids); _group_members[group] = ids.duplicate()
		node.transform = e.transform; node.material_override = _materials[material_key]
	for group: String in _nodes.keys():
		if groups.has(group): continue
		_nodes[group].mesh = null; _nodes[group].queue_free(); _nodes.erase(group); _group_members.erase(group)
	for key: String in _materials.keys():
		if not retained_materials.has(key): _materials.erase(key)
	update_materials()
func batch_mesh(ids: Array) -> ArrayMesh:
	var points = PackedVector3Array(); var normals = PackedVector3Array(); var uv = PackedVector2Array(); var uv2 = PackedVector2Array(); var bary = PackedColorArray()
	for id: String in ids:
		var e: Dictionary = _entries[id]; var p: PackedVector3Array = e.points
		points.append_array(p); uv.append_array(e.uv); uv2.append_array(e.uv2)
		var normal: Vector3 = (p[2]-p[0]).cross(p[1]-p[0]).normalized()
		for i in 3: normals.append(normal)
		bary.append_array(PackedColorArray([Color(1,0,0),Color(0,1,0),Color(0,0,1)]))
	var arrays = []; arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points; arrays[Mesh.ARRAY_NORMAL] = normals; arrays[Mesh.ARRAY_TEX_UV] = uv; arrays[Mesh.ARRAY_TEX_UV2] = uv2; arrays[Mesh.ARRAY_COLOR] = bary
	var mesh = ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays); return mesh
func refresh() -> void:
	if not is_instance_valid(_canvas): return
	var area = get_viewport_rect().size; var ui_scale: float = shell.host.controller.providers.view_composition.effective_ui_scale()
	if area != _size or ui_scale != _ui_scale:
		_size = area; _ui_scale = ui_scale
		var fit = minf(area.x/320.0,area.y/240.0); var factor = minf(fit*ui_scale,fit)
		_canvas.scale = Vector2(factor,factor*1.2); _canvas.position = ((area-Vector2(320,200)*_canvas.scale)/2).floor()
		_viewport.size = Vector2i(maxi(318,int(318*factor)),maxi(169,int(169*factor*1.2)))
		update_camera()
func recenter() -> void:
	center = model.position; pivot = center; distance = float(profile.camera.distance_m); yaw = 0; pitch = float(profile.camera.pitch_deg); slice_y = center.y+float(profile.camera.slice_bias_m); top_view = false; mode = 0; selected.clear(); update_camera(); update_materials()
func update_camera() -> void:
	if not is_instance_valid(camera): return
	var angle = deg_to_rad(89.9 if top_view else pitch)
	var offset = Vector3(sin(yaw)*cos(angle),sin(angle),cos(yaw)*cos(angle))*distance
	camera.position = center+offset; camera.look_at(center,Vector3.UP)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL if top_view else Camera3D.PROJECTION_PERSPECTIVE; camera.size = distance; camera.fov = 55
	if is_instance_valid(_grid):
		_grid.visible = not top_view
		if buttons.has("grid") and buttons.grid.get_child_count() > 0: buttons.grid.get_child(0).visible = top_view
	if is_instance_valid(_compass): _compass.queue_redraw()
	if is_instance_valid(_overlay): _overlay.queue_redraw()
func update_materials() -> void:
	for material: ShaderMaterial in _materials.values():
		material.shader = material.get_meta("automap_transparent" if mode == 2 else "automap_opaque")
		material.set_shader_parameter("map_slice",slice_y); material.set_shader_parameter("map_mode",mode)
	if buttons.has("mode"): buttons.mode.text = profile.mode_labels[MODES[mode]]
	if is_instance_valid(_status): _status.text = "%s · slice %.1f m · current: solid / prior: hatched" % ["Top" if top_view else "3D",slice_y]
	if is_instance_valid(_overlay): _overlay.queue_redraw()
func command(id: String, alternate = false, amount = 1.0) -> void:
	if not active() or not _child.is_empty(): return
	var forward = Vector3(-sin(yaw),0,-cos(yaw)); var right = Vector3(cos(yaw),0,-sin(yaw))
	var change = Vector3.ZERO
	match id:
		"forward": change = forward*float(profile.camera.pan_mps)*amount
		"backward": change = -forward*float(profile.camera.pan_mps)*amount
		"left": change = -right*float(profile.camera.pan_mps)*amount
		"right": change = right*float(profile.camera.pan_mps)*amount
		"rotate_left","rotate_right":
			var angle = deg_to_rad(float(profile.camera.rotate_dps))*amount*(-1 if id == "rotate_left" else 1)
			if alternate:
				var location = camera.position; yaw += angle
				var height = deg_to_rad(89.9 if top_view else pitch)
				center = location-Vector3(sin(yaw)*cos(height),sin(height),cos(yaw)*cos(height))*distance
			else: center = pivot+(center-pivot).rotated(Vector3.UP,angle); yaw += angle
		"up","down","slice_up","slice_down":
			var delta: float = float(profile.camera.height_mps)*amount*(-1 if id in ["down","slice_down"] else 1)
			if alternate or id.begins_with("slice_"): slice_y = clampf(slice_y+delta,-8192,8192)
			else: center.y = clampf(center.y+delta,-8192,8192)
		"zoom_in","zoom_out": distance = clampf(distance*exp(amount*(-1 if id == "zoom_in" else 1)),float(profile.camera.minimum_m),float(profile.camera.maximum_m))
		"grid":
			if alternate: pivot = model.position
			else: top_view = not top_view
		"compass","recenter": recenter(); return
		"mode": mode = (mode+1)%MODES.size()
		"exit": close(); return
		"note": edit_selection(); return
		"inspect": inspect(); return
		"help": help_popup(); return
	if alternate: pivot += change
	else: center += change; pivot += change
	center = center.clamp(Vector3.ONE*-8192,Vector3.ONE*8192); pivot = pivot.clamp(Vector3.ONE*-8192,Vector3.ONE*8192)
	update_camera(); update_materials()
func screen_point(position_: Vector3) -> Vector2: return camera.unproject_position(position_)*_map.size/Vector2(_viewport.size)
func pick(point: Vector2) -> Dictionary:
	if not Rect2(Vector2.ZERO,_map.size).has_point(point): return {}
	var pixel = point*Vector2(_viewport.size)/_map.size
	var origin = camera.project_ray_origin(pixel); var direction = camera.project_ray_normal(pixel)
	var nearest = INF; var found = {}
	for id: String in _entries:
		var entry: Dictionary = _entries[id]; var points: PackedVector3Array = entry.points; var transform: Transform3D = entry.transform
		var at: Variant = Geometry3D.ray_intersects_triangle(origin,direction,transform*points[0],transform*points[1],transform*points[2])
		if at == null or at.y > slice_y: continue
		var length_: float = origin.distance_squared_to(at)
		if length_ < nearest:
			nearest = length_; found = {"segment":id,"compatibility":entry.compatibility,"anchor":transform.affine_inverse()*at,"position":at}
	for note: Dictionary in model.notes:
		if note.position.y > slice_y or camera.is_position_behind(note.position): continue
		if screen_point(note.position).distance_to(point) < 4:
			# Pin picking uses the same disclosed projection, including compatibility.
			return {"segment":note.segment,"compatibility":note.compatibility,"anchor":preload("res://scripts/save/native_context.gd").unpack(note.anchor),"position":note.position,"note":note.id,"text":note.text}
	return found
func map_input(event: InputEvent) -> void:
	if not active() or not _child.is_empty(): return
	if event is InputEventMouseButton:
		_map.accept_event()
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and event.pressed: command("zoom_in" if event.button_index == MOUSE_BUTTON_WHEEL_UP else "zoom_out",false,0.12); return
		if event.pressed:
			_map.grab_focus(); selected = pick(event.position)
			if event.double_click:
				if event.button_index == MOUSE_BUTTON_LEFT and not selected.is_empty(): edit_selection()
				elif event.button_index == MOUSE_BUTTON_RIGHT and not selected.is_empty():
					if selected.has("note"): delete_selection()
					else: pivot = selected.position
				elif event.button_index == MOUSE_BUTTON_MIDDLE and not selected.is_empty(): center = selected.position; update_camera()
				_drag = 0
			else: _drag = event.button_index
		else: _drag = 0
		_overlay.queue_redraw()
	elif event is InputEventMouseMotion:
		if _drag == MOUSE_BUTTON_LEFT:
			var ratio = distance/169.0; var right = Vector3(cos(yaw),0,-sin(yaw)); var forward = Vector3(-sin(yaw),0,-cos(yaw))
			var change = (-right*event.relative.x+forward*event.relative.y)*ratio; center += change; pivot += change; update_camera()
		elif _drag == MOUSE_BUTTON_RIGHT: yaw -= event.relative.x*0.012; pitch = clampf(pitch+event.relative.y*0.3,15,85); update_camera()
		elif _drag == MOUSE_BUTTON_MIDDLE: slice_y = clampf(slice_y-event.relative.y*0.08,-8192,8192); update_materials()
		else:
			var hovered = pick(event.position); _map.tooltip_text = hovered.get("text","")
func control_input(id: String, event: InputEvent) -> void:
	if not active() or not _child.is_empty() or not event is InputEventMouseButton: return
	var continuous: bool = id in CONTINUOUS
	if event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
		if continuous:
			buttons[id].accept_event()
			if event.pressed: _held["mouse"] = {"id":id,"alternate":event.button_index == MOUSE_BUTTON_RIGHT}
			else: _held.erase("mouse")
		elif event.pressed and event.button_index == MOUSE_BUTTON_RIGHT: buttons[id].accept_event(); command(id,true)
	elif id == "grid" and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		buttons[id].accept_event(); pitch = clampf(pitch+(3 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -3),15,85); update_camera()
func poll() -> void:
	var read: Dictionary = shell.core.automap.projection(scope,false)
	if not read.ok: close(); return
	if read.visit != model.visit or read.layout != model.layout:
		close(); shell.message = "The dungeon map context changed. Open the current map again."; shell.schedule_render(); return
	if read.revision != model.revision:
		read = shell.core.automap.projection(scope)
		if not read.ok: close(); return
		model = read; rebuild_geometry()
	else:
		model.position = read.position; model.forward = read.forward; model.notes = read.notes; model.entrance = read.entrance
		var updated = {}
		for e: Dictionary in read.entries:
			if _entries.has(e.id):
				_entries[e.id].transform = e.transform
				var group: String = _entry_groups[e.id]
				if not updated.has(group): _nodes[group].transform = e.transform; updated[group] = true
	if not selected.is_empty():
		if not _entries.has(selected.segment): selected.clear()
		else:
			selected.position = _entries[selected.segment].transform*selected.anchor
			if selected.has("note"):
				var notes: Array = model.notes.filter(func(n): return n.id == selected.note)
				if notes.is_empty(): selected.clear()
				else: selected.text = notes[0].text
	_overlay.queue_redraw()
func _process(delta: float) -> void:
	if layer.is_empty(): return
	if shell.core.snapshot().session != scope or not shell.windows.layers().any(func(l): return l.id == layer): clear(); return
	visible = active() and shell.quit_phase.is_empty() and not shell.core.busy()
	if not visible: _held.clear(); _drag = 0; return
	refresh(); _poll += delta
	if _poll >= 0.15: _poll = 0; poll()
	if _child.is_empty():
		for hold: Dictionary in _held.values(): command(hold.id,hold.alternate,minf(delta,0.05))
func child(title: String) -> void:
	_held.clear(); _drag = 0; _epoch += 1
	var focused = get_viewport().gui_get_focus_owner(); _return_focus = weakref(focused) if focused != null else null
	var opened: Dictionary = shell.windows.open("automap-child",scope,{"hide_hud":true})
	if opened.kind != "applied": return
	_child = opened.id; _popup = Panel.new(); _popup.position = Vector2(24,24); _popup.size = Vector2(272,142)
	var box = StyleBoxFlat.new(); box.bg_color = Color("272a2d"); box.border_color = Color("b5a571"); box.set_border_width_all(1); _popup.add_theme_stylebox_override("panel",box)
	_canvas.add_child(_popup); ink(_popup,title,Rect2(8,5,256,12))
func child_button(caption: String, x: float, action: Callable) -> Button:
	var button = Button.new(); button.text = caption; button.position = Vector2(x,123); button.size = Vector2(65,13); style(button); _popup.add_child(button); _child_buttons.append(button)
	var epoch = _epoch
	button.pressed.connect(func():
		if active() and not _child.is_empty() and epoch == _epoch and shell.windows.top().get("id") == _child: action.call())
	return button
func dismiss() -> void:
	if _child.is_empty(): return
	if shell.windows.top().get("id") != _child: return
	shell.windows.close(_child,true); _child = ""; _epoch += 1
	if is_instance_valid(_popup): _popup.hide(); _popup.queue_free()
	_popup = null; _editor = null; _child_buttons.clear(); _edit_hit.clear(); _edit_note = ""
	var focused: Control = _return_focus.get_ref() if _return_focus != null else null
	if is_instance_valid(focused): focused.grab_focus()
	else: _map.grab_focus()
	_return_focus = null; shell.action_input.native_handoff(); shell.schedule_render()
func help_popup() -> void:
	child("Dungeon automap · controls")
	var text = ""
	for id: String in TARGETS: text += profile.labels[id]+": "+profile.help[id]+"\n\n"
	text += "Effective keyboard bindings:\n"
	for id: String in profile.keys: text += id.replace("_"," ")+": "+OS.get_keycode_string(int(profile.keys[id]))+"\n"
	reader(text); child_button("Back",199,dismiss)
func reader(text: String) -> void:
	var reading = TextEdit.new(); reading.position = Vector2(8,22); reading.size = Vector2(256,94); reading.editable = false; reading.text = text
	reading.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY; reading.add_theme_font_size_override("font_size",8); _popup.add_child(reading); reading.grab_focus()
func inspect() -> void:
	if selected.is_empty(): cycle_selection(1)
	if selected.is_empty(): _status.text = "Explore to earn map geometry."; return
	child("Inspect")
	ink(_popup,selected.get("text","Discovered surface")+"\nHeight: %.1f m" % selected.position.y,Rect2(8,23,256,82),true)
	child_button("Note",8,func(): dismiss(); edit_selection()); child_button("Back",199,dismiss).grab_focus()
func edit_selection() -> void:
	if selected.is_empty(): archive(); return
	child("Edit note" if selected.has("note") else "Add note")
	_edit_hit = selected.duplicate(true); _edit_note = selected.get("note","")
	_edit_hit.visit = model.visit; _edit_hit.layout = model.layout
	_editor = TextEdit.new(); _editor.position = Vector2(8,23); _editor.size = Vector2(256,86); _editor.text = selected.get("text",""); _editor.add_theme_font_size_override("font_size",8); _popup.add_child(_editor)
	child_button("Save",8,submit_note); child_button("Cancel",199,dismiss)
	if not _edit_note.is_empty(): child_button("Delete",103,delete_draft)
	_editor.grab_focus()
func submit_note() -> void:
	var result: Dictionary = shell.core.automap.edit_note(scope,_edit_hit,_editor.text,_edit_note)
	if not result.ok: _status.text = result.get("reason","Note was rejected."); return
	dismiss(); poll(); _status.text = "Note saved."
func delete_draft() -> void:
	var result: Dictionary = shell.core.automap.remove_note(scope,_edit_note,_edit_hit.visit)
	if result.ok: dismiss(); selected.clear(); poll(); _status.text = "Note removed."
	else: _status.text = result.get("reason","Note was rejected.")
func delete_selection() -> void:
	if not selected.has("note"): return
	var result: Dictionary = shell.core.automap.remove_note(scope,selected.note,model.visit)
	if result.ok: selected.clear(); poll(); _status.text = "Note removed."
func archive() -> void:
	var read: Dictionary = shell.core.automap.notes_archive(scope,model.visit)
	if not read.ok: return
	child("Your notes · text survives forgotten geometry")
	var text = "No notes yet. Select disclosed geometry, then choose Notes."
	if not read.notes.is_empty(): text = "\n\n".join(read.notes)
	reader(text); child_button("Back",199,dismiss)
func cycle_selection(direction: int) -> void:
	var ids: Array = _entries.keys(); ids.sort()
	ids = ids.filter(func(id):
		var e: Dictionary = _entries[id]; var points: PackedVector3Array = e.points
		return (e.transform*points[0]).y <= slice_y or (e.transform*points[1]).y <= slice_y or (e.transform*points[2]).y <= slice_y)
	if ids.is_empty(): selected.clear(); return
	var at = ids.find(selected.get("segment","")); var id: String = ids[posmod(at+direction,ids.size())]; var e: Dictionary = _entries[id]
	var anchor: Vector3 = (e.points[0]+e.points[1]+e.points[2])/3
	if (e.transform*anchor).y > slice_y:
		for p: Vector3 in e.points:
			if (e.transform*p).y <= slice_y: anchor = p; break
	selected = {"segment":id,"compatibility":e.compatibility,"anchor":anchor,"position":e.transform*anchor}
	center = selected.position; update_camera()
func route(event: InputEvent) -> bool:
	if not active() or shell.core.busy(): return false
	if event is InputEventMouseButton and not event.pressed: _held.erase("mouse"); _drag = 0
	var physical: Dictionary = shell.action_input.physical_binding(event)
	if physical.is_empty(): return false
	var focused: Control = get_viewport().gui_get_focus_owner()
	if is_instance_valid(_editor) and focused == _editor and event is InputEventKey:
		if event.physical_keycode == KEY_ESCAPE and DisplayServer.ime_get_text().is_empty() and event.pressed and not event.echo: back(); return true
		return false # TextEdit owns repeat/text/IME; Enter never submits a draft.
	var identity = "%s:%d" % [physical.kind,physical.code]
	if not physical.pressed: _down.erase(identity); _held.erase(identity); return false
	if physical.echo or _down.has(identity): return physical.kind != "mouse"
	if physical.kind != "mouse": _down[identity] = true
	var action: String = physical.action
	if physical.kind in ["button","trigger"]:
		var ui: String = shell.host.controller.controls.resolve_ui(physical.kind,physical.code)
		if not ui.is_empty(): action = ui
	if action in ["automap","ui_back"] or (event is InputEventKey and event.physical_keycode == KEY_ESCAPE): back(); return true
	if not _child.is_empty():
		if action == "ui_confirm" and focused is Button and focused in _child_buttons: focused.pressed.emit(); return true
		if event is InputEventJoypadButton and event.button_index in [JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT]:
			if is_instance_valid(_editor) and focused == _editor:
				if event.button_index in [JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN] and not _child_buttons.is_empty(): _child_buttons[1 if _child_buttons.size() > 1 else 0].grab_focus(); return true
			elif focused is Button and focused in _child_buttons:
				if event.button_index == JOY_BUTTON_DPAD_UP and is_instance_valid(_editor): _editor.grab_focus()
				else:
					var ordered: Array[Button] = _child_buttons.duplicate(); ordered.sort_custom(func(a: Button,b: Button): return a.position.x < b.position.x)
					ordered[posmod(ordered.find(focused)+(-1 if event.button_index == JOY_BUTTON_DPAD_LEFT else 1),ordered.size())].grab_focus()
				return true
		return false
	if event is InputEventJoypadMotion and physical.kind == "trigger":
		_held[identity] = {"id":"zoom_out" if event.axis == JOY_AXIS_TRIGGER_LEFT else "zoom_in","alternate":false}; return true
	if event is InputEventJoypadButton:
		if event.button_index == JOY_BUTTON_X:
			if focused == _map: buttons.grid.grab_focus()
			else: _map.grab_focus()
			return true
		if focused is Button and focused in buttons.values() and event.button_index in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
			var control_id: String = buttons.find_key(focused)
			if control_id in CONTINUOUS: _held[identity] = {"id":control_id,"alternate":true}
			else: command(control_id,true)
			return true
		if focused == _map:
			var pans = {JOY_BUTTON_DPAD_UP:"forward",JOY_BUTTON_DPAD_DOWN:"backward",JOY_BUTTON_DPAD_LEFT:"left",JOY_BUTTON_DPAD_RIGHT:"right"}
			if pans.has(event.button_index): _held[identity] = {"id":pans[event.button_index],"alternate":false}; return true
			if event.button_index in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]: cycle_selection(-1 if event.button_index == JOY_BUTTON_LEFT_SHOULDER else 1); return true
			if event.button_index == JOY_BUTTON_Y: inspect(); return true
		if action == "ui_confirm":
			if focused is Button and focused in buttons.values():
				var control_id: String = buttons.find_key(focused)
				if control_id in CONTINUOUS: _held[identity] = {"id":control_id,"alternate":false}
				else: focused.pressed.emit()
			else: edit_selection()
			return true
		if event.button_index in [JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT] and focused != null:
			var side: Side = {JOY_BUTTON_DPAD_UP:SIDE_TOP,JOY_BUTTON_DPAD_DOWN:SIDE_BOTTOM,JOY_BUTTON_DPAD_LEFT:SIDE_LEFT,JOY_BUTTON_DPAD_RIGHT:SIDE_RIGHT}[event.button_index]
			var next = focused.find_valid_focus_neighbor(side)
			if next != null: next.grab_focus()
			return true
	if event is InputEventKey:
		if event.physical_keycode == KEY_TAB: return false
		if event.physical_keycode in [KEY_ENTER,KEY_SPACE,KEY_KP_ENTER]:
			if focused is Button:
				var control_id: String = buttons.find_key(focused) if focused in buttons.values() else ""
				if control_id in CONTINUOUS: _held[identity] = {"id":control_id,"alternate":event.shift_pressed}
				else: focused.pressed.emit()
			else: inspect()
			return true
		for id: String in profile.keys:
			if int(profile.keys[id]) != int(event.physical_keycode): continue
			if id in ["forward","backward","left","right","rotate_left","rotate_right","up","down","slice_up","slice_down","zoom_in","zoom_out"]: _held[identity] = {"id":id,"alternate":event.shift_pressed}
			else: command(id,event.shift_pressed)
			return true
	return false

