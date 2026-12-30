extends Control
## Runtime camera, selection, focus and draft only. LOC supplies disclosed meshes;
## the independent SubViewport has no collision, actors, actions or gameplay audio.
const TARGETS = preload("res://scripts/data/automap_profile.gd").CONTROLS
const MODES = ["cutout","wireframe","transparent"]
const MaterialAdapter = preload("res://scripts/ui/automap_material.gd")
const Profile = preload("res://scripts/data/automap_profile.gd")
var _controls: RefCounted
var _beacons: Node3D
var _markers: Node3D
var _hover_point := Vector2.INF
var _background: ColorRect
var _saved_camera := {}
var _visit_camera := {}
var _remember := false
var _focus_beacon := 0
var _portal_pan := {}
var _fov := 45.0
var _closing := ""
var _reader: TextEdit
var _notice: Label
var _rejected_text := ""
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
var _motion := Vector2.ZERO
var _poll = 0.0
var _child = ""
var _popup: Panel
var _shield: Control
var _editor: TextEdit
var _child_buttons: Array[Button] = []
var _return_focus: WeakRef
var _edit_hit = {}
var _edit_note = ""
var _epoch = 0
var _size = Vector2.ZERO
var _ui_scale = -1.0
var _frame: RefCounted
func bind(value: RefCounted) -> void: shell = value
func capabilities() -> Dictionary: return {"contract":"automap-view-v1","targets":TARGETS}
func _ready() -> void:
	name = "DungeonAutomap"; z_index = 26; mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); hide(); shell.core.retiring.connect(retire)
	shell.action_input.controller_changed.connect(_release_controller)
	shell.core.automap.view_invalidated.connect(_forget_visit)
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
	layer = opened.id; scope = read.session; profile = Profile.resolved(read.profile); model = read
	selected.clear(); _held.clear(); _down.clear(); _drag = 0; _poll = 0
	for physical: Dictionary in shell.action_input.physical_down(): _down["%s:%d" % [physical.kind,physical.code]] = true
	mode = MODES.find(profile.navigation.mode)
	top_view = false
	_motion = Vector2.ZERO
	_fov = profile.navigation.fov
	_saved_camera.clear()
	_focus_beacon = 0
	_reset_camera()
	_remember = read.dungeon and profile.dungeon_reopen == "refocus"
	if _remember and not _visit_camera.is_empty():
		_refocus()
	_frame = preload("res://scripts/ui/navigation_frame.gd").new()
	build(frame.texture,grid.texture,compass.texture,strip.texture)
	show()
	refresh()
	_map.grab_focus()
	return {"ok":true}
func retire(session: String) -> void:
	if _visit_camera.get("session") == session: _forget_visit()
	if scope == session: clear()
func _forget_visit() -> void:
	_visit_camera.clear()
	_remember = false

func clear() -> void:
	_portal_pan.clear()
	_epoch += 1; hide(); layer = ""; scope = ""; _child = ""; selected.clear(); model.clear(); profile.clear(); _held.clear(); _down.clear(); _entries.clear(); _nodes.clear(); _materials.clear(); _shaders.clear(); _child_buttons.clear(); _edit_hit.clear(); _edit_note = ""; _drag = 0
	if is_instance_valid(_canvas):
		_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		# Detach owned meshes before dummy-renderer material release.
		for node: Node in _canvas.find_children("*","MeshInstance3D",true,false): node.mesh = null
		_canvas.hide(); _canvas.queue_free()
	_canvas = null; _viewport = null; camera = null; _popup = null; _editor = null; _return_focus = null; buttons.clear()
	_size = Vector2.ZERO; _ui_scale = -1.0
	_saved_camera.clear()
	_motion = Vector2.ZERO
	_remember = false
	_closing = ""
	if _controls != null: _controls.clear()
	_controls = null
	_frame = null
	_beacons = null
	_markers = null
	_hover_point = Vector2.INF
	_reader = null
	_rejected_text = ""
	_notice = null
	_shield = null
	_background = null
	_map = null
	_overlay = null
	_status = null
	_world = null
	_grid = null
	_compass = null
	_entry_groups.clear(); _group_members.clear()
func close() -> void:
	_close(true)

func _close(remember: bool) -> void:
	if not active(): return
	if not _child.is_empty(): dismiss(false)
	if remember and _remember and shell.core.automap.current(scope):
		_store_view()
	shell.windows.close(layer,true); clear(); shell.action_input.native_handoff(); shell.schedule_render()
func back() -> void:
	if not _child.is_empty(): dismiss()
	else: close()
func _display(text: String) -> Dictionary:
	var providers: RefCounted = shell.host.controller.providers
	var font: Font = providers.creation_art.popup_font(ThemeDB.fallback_font)
	for i in text.length():
		var code := text.unicode_at(i)
		if code > 32 and not font.has_char(code):
			return providers.presentation.literal(text,"small-ui")
	return {"font":font,"text":text}

func _lettering(control: Control, text: String) -> String:
	var rendered := _display(text)
	control.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	control.add_theme_font_override("font",rendered.font)
	control.add_theme_font_size_override("font_size",7)
	control.add_theme_color_override("font_color",Color(profile.colors.ink))
	control.add_theme_color_override("font_shadow_color",Color("5d4d0c"))
	control.add_theme_constant_override("shadow_offset_x",1)
	control.add_theme_constant_override("shadow_offset_y",1)
	control.add_theme_constant_override("line_spacing",0)
	return rendered.text

func ink(parent: Control, value: String, rect: Rect2, wrap = false) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	label.clip_text = true
	label.position = rect.position
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = _lettering(label,value)
	parent.add_child(label)
	label.size = rect.size
	return label

func style(button: Button, transparent = false) -> void:
	button.text = _lettering(button,button.text)
	button.clip_text = true
	for state in ["normal","hover","pressed","focus","disabled","hover_pressed"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0,0,0,0) if transparent or state == "focus" else Color("372918" if state == "normal" else "533719")
		box.border_color = Color(profile.colors.ink)
		var outline: bool = transparent and state == "hover" and profile.hover_outline
		if outline: box.border_color.a = 0.4
		box.set_border_width_all(1 if state == "focus" or outline else 0)
		box.set_content_margin_all(0)
		button.add_theme_stylebox_override(state,box)
	_frame.styled(button)

func build(frame: Texture2D, grid: Texture2D, compass: Texture2D, strip: Texture2D) -> void:
	_canvas = Control.new(); _canvas.size = Vector2(320,200); _canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; add_child(_canvas)
	var shade = ColorRect.new(); shade.color = Color.BLACK; shade.position = Vector2(-10000,-10000); shade.size = Vector2(20000,20000); _canvas.add_child(shade)
	var image = TextureRect.new(); image.texture = frame; image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; image.size = Vector2(320,200); image.mouse_filter = Control.MOUSE_FILTER_IGNORE; _canvas.add_child(image)
	_background = ColorRect.new()
	_background.position = Vector2(1,1)
	_background.size = Vector2(318,169)
	_background.color = Color(profile.colors.background)
	_background.visible = profile.background == "solid"
	_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_background)
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	_viewport.transparent_bg = true
	_canvas.add_child(_viewport)
	_world = Node3D.new(); _viewport.add_child(_world)
	var environment = WorldEnvironment.new(); var settings = Environment.new(); settings.background_mode = Environment.BG_COLOR; settings.background_color = Color.BLACK; settings.tonemap_mode = Environment.TONE_MAPPER_LINEAR; environment.environment = settings; _world.add_child(environment)
	camera = Camera3D.new(); camera.near = 0.3; camera.far = 5000; _world.add_child(camera); camera.current = true
	_map = TextureRect.new(); _map.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _map.texture = _viewport.get_texture(); _map.position = Vector2(1,1); _map.size = Vector2(318,169); _map.stretch_mode = TextureRect.STRETCH_SCALE; _map.focus_mode = Control.FOCUS_ALL; _map.clip_contents = true; _canvas.add_child(_map)
	_map.gui_input.connect(map_input.bind(_map))
	_map.mouse_exited.connect(func():
		if is_instance_valid(_status) and not profile.is_empty(): _clear_hover())
	_overlay = preload("res://scripts/ui/automap_overlay.gd").new(); _overlay.view = self; _overlay.size = _map.size; _overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE; _map.add_child(_overlay)
	_overlay.setup()
	_beacons = preload("res://scripts/ui/automap_beacons.gd").new()
	_world.add_child(_beacons)
	_markers = preload("res://scripts/ui/automap_markers.gd").new()
	_world.add_child(_markers)
	_status = ink(_canvas,"",Rect2(0,192,320,8))
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_controls = preload("res://scripts/ui/automap_controls.gd").new()
	_controls.build(self,frame,grid,compass,strip)
	if shell.core.world.maps.context(scope).get("area")=="building":
		var town := Button.new()
		town.text = shell.place_map.parent_title()
		style(town)
		town.position = Vector2(244,3)
		town.size = Vector2(70,12)
		_canvas.add_child(town)
		buttons.town = town
		var guard: String = layer
		town.pressed.connect(func():
			if active() and layer==guard: command("town"))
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
		if not _materials.has(material_key): _materials[material_key] = MaterialAdapter.create(e.material,not e.current,profile.colors,_shaders)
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
	_markers.sync(model,_entries,profile.colors,slice_y)
	update_materials()
func batch_mesh(ids: Array) -> ArrayMesh:
	# Unlit passes only consume position, texture bindings and edge data.
	var points := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var bary := PackedColorArray()
	for id: String in ids:
		var e: Dictionary = _entries[id]; var p: PackedVector3Array = e.points
		points.append_array(p); uv.append_array(e.uv); uv2.append_array(e.uv2)
		# Preserve only original triangle edges across LOC's smaller disclosure leaves.
		var mask := float(e.get("edges",7))/7.0
		bary.append(Color(1,0,0,mask))
		bary.append(Color(0,1,0,mask))
		bary.append(Color(0,0,1,mask))
	var arrays = []; arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_COLOR] = bary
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
	_visit_camera.clear()
	_saved_camera.clear()
	_focus_beacon = 0
	top_view = false
	mode = MODES.find(profile.navigation.mode)
	_fov = profile.navigation.fov
	selected.clear()
	_reset_camera()
	update_camera()
	update_materials()

func _reset_camera() -> void:
	center = model.eye
	pivot = model.position
	distance = float(profile.navigation.top_m if top_view else profile.camera.distance_m)
	yaw = 0.0
	pitch = 90.0 if top_view else float(profile.camera.pitch_deg)
	slice_y = model.eye.y+float(profile.camera.slice_bias_m)

func _camera_state() -> Dictionary:
	return {"center":center,"pivot":pivot,"distance":distance,"yaw":yaw,"pitch":pitch}

func _apply_camera(state: Dictionary) -> void:
	center = state.center
	pivot = state.pivot
	distance = state.distance
	yaw = state.yaw
	pitch = state.pitch

# Only an ordinary close writes this snapshot. Keep positions in the layout
# frame so a floating-origin shift while closed cannot look like player travel.
func _store_view() -> void:
	var active_camera := _camera_state()
	var other: Dictionary = _saved_camera.get(not top_view,{})
	var overhead := active_camera if top_view else other
	var perspective := other if top_view else active_camera
	var eye: Vector3 = model.eye-model.origin
	var height: float = profile.navigation.top_m
	var top_yaw := 0.0
	if not overhead.is_empty():
		height = overhead.center.y-model.origin.y+overhead.distance
		top_yaw = overhead.yaw
	else:
		height += eye.y
	var angle: float = perspective.get("pitch",profile.camera.pitch_deg)
	var bearing: float = perspective.get("yaw",0.0)
	var back := Basis.from_euler(Vector3(-deg_to_rad(angle),bearing,0)).z
	var point: Vector3 = perspective.get("center",model.eye)-model.origin
	point += back*float(perspective.get("distance",profile.camera.distance_m))
	_visit_camera = {"session":scope,"visit":model.visit,"layout":model.layout,"address":model.selection.address,
		"top":top_view,"mode":mode,"fov":_fov,"switched":_controls._switched,
		"height":height,"top_yaw":top_yaw,"point":point,"yaw":bearing,"pitch":angle}

func _refocus() -> void:
	var saved := _visit_camera
	if saved.session != scope or saved.visit != model.visit or saved.layout != model.layout or saved.address != model.selection.address:
		_visit_camera.clear()
		return
	top_view = saved.top
	mode = saved.mode
	_fov = saved.fov
	var player: Vector3 = model.position
	var above: float = saved.height+model.origin.y-player.y
	var top_distance := clampf(above,100.5,maxf(profile.navigation.top_m,profile.camera.maximum_m))
	var overhead := {"center":player+Vector3.UP*(above-top_distance),"pivot":player,
		"distance":top_distance,"yaw":saved.top_yaw,"pitch":90.0}
	var range_m: float = saved.point.distance_to(player-model.origin)
	var perspective := {"center":player,"pivot":player,"distance":range_m,"yaw":saved.yaw,"pitch":saved.pitch}
	_apply_camera(overhead if top_view else perspective)
	_saved_camera[not top_view] = perspective if top_view else overhead

func _switch_grid() -> void:
	# DFU keeps two independent cameras and rotation axes, but one slice.
	var previous := _camera_state()
	top_view = not top_view
	if _saved_camera.has(top_view):
		_apply_camera(_saved_camera[top_view])
	else:
		var ceiling: float = slice_y
		_reset_camera()
		slice_y = ceiling
	_saved_camera.clear()
	_saved_camera[not top_view] = previous

func _draw_world() -> void:
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

func update_camera(panning := false) -> void:
	if not is_instance_valid(camera): return
	_clear_hover()
	if not panning: _portal_pan.clear()
	# A 15 degree perspective with a long near plane gives DFU's top view.
	# Construct the basis directly so looking straight down preserves yaw.
	camera.rotation = Vector3(-deg_to_rad(pitch),yaw,0)
	camera.position = center+camera.basis.z*distance
	camera.near = 100.0 if top_view else 0.3
	camera.fov = profile.navigation.top_fov if top_view else _fov
	_beacons.sync(model,pivot,profile.colors,yaw)
	_controls.refresh()
	_overlay.queue_redraw()
	_draw_world()

func update_materials() -> void:
	_clear_hover()
	_portal_pan.clear()
	_markers.clip(slice_y)
	if selected.has("portal") and not _markers.shown(selected.portal+":"+str(selected.end)): selected.clear()
	if selected.has("note") and selected.position.y > slice_y: selected.clear()
	for material: ShaderMaterial in _materials.values():
		MaterialAdapter.configure(material,mode,slice_y)
	_controls.refresh()
	_overlay.queue_redraw()
	_draw_world()

func _focus_next() -> void:
	var markers: Array = _markers.visible_keys()
	_focus_beacon = (_focus_beacon+1)%(3+markers.size())
	if _focus_beacon == 1 and model.entrance.is_empty(): _focus_beacon = 2
	var target: Vector3 = model.position
	if _focus_beacon >= 3:
		selected = _markers.selection(markers[_focus_beacon-3])
		target = selected.focus_point
	elif selected.has("portal") or selected.has("note"):
		selected.clear()
	if _focus_beacon == 1: target = model.entrance.position
	elif _focus_beacon == 2: target = pivot
	if top_view:
		center.x = target.x
		center.z = target.z
	else:
		distance = clampf(camera.position.distance_to(target),profile.camera.minimum_m,profile.camera.maximum_m)
		center = target

func _rotate(angle: float, turn: bool) -> void:
	var origin: Vector3 = camera.position if turn else pivot
	center = origin+(center-origin).rotated(Vector3.UP,angle)
	yaw = wrapf(yaw+angle,-PI,PI)

func _tilt(degrees: float) -> void:
	if top_view: return
	var next := clampf(pitch+degrees,-90,90)
	var axis := Vector3(cos(yaw),0,-sin(yaw))
	center = pivot+(center-pivot).rotated(axis,deg_to_rad(pitch-next))
	pitch = next

func _zoom(fraction: float) -> void:
	var delta := camera.position.distance_to(model.eye)*fraction
	var minimum := 100.5 if top_view else float(profile.camera.minimum_m)
	var maximum := maxf(profile.navigation.top_m,profile.camera.maximum_m) if top_view else float(profile.camera.maximum_m)
	distance = clampf(distance+delta,minimum,maximum)

func command(id: String, alternate = false, amount = 1.0) -> void:
	if not active() or not _child.is_empty(): return
	if id=="town" and buttons.has("town"):
		_cancel_input()
		shell.place_map.open(true)
		return
	var nav: Dictionary = profile.navigation
	match id:
		"forward","backward","left","right":
			var change := camera.basis.x if id in ["left","right"] else (camera.basis.y if top_view else -camera.basis.z)
			change.y = 0.0
			change *= float(nav.pivot_mps if alternate else profile.camera.pan_mps)*amount
			if id in ["left","backward"]: change = -change
			if alternate: pivot += change
			else: center += change
		"rotate_left","rotate_right":
			var speed := -float(nav.turn_dps) if alternate else float(profile.camera.rotate_dps)
			_rotate(deg_to_rad(speed)*amount*(-1 if id == "rotate_left" else 1),alternate)
		"tilt_up","tilt_down":
			_tilt(nav.turn_dps*amount*(-1 if id == "tilt_up" else 1))
		"up","down","slice_up","slice_down":
			var delta: float = profile.camera.height_mps*amount*(-1 if id in ["down","slice_down"] else 1)
			if alternate or id.begins_with("slice_"):
				slice_y = clampf(slice_y+delta,-8192,8192)
				update_materials()
				return
			center.y += delta
		"zoom_in","zoom_out": _zoom(nav.zoom_speed*amount*(-1 if id == "zoom_in" else 1))
		"fov_up","fov_down":
			if top_view: return
			_fov = clampf(_fov+nav.fov_dps*amount*(1 if id == "fov_up" else -1),15,65)
		"grid":
			if alternate: pivot = model.position
			else: _switch_grid()
		"compass","focus","recenter":
			if id != "recenter" and not alternate:
				_focus_next()
				update_camera()
				if _focus_beacon >= 3: _show_hit(selected)
				return
			else:
				_focus_beacon = 0
				selected.clear()
				_reset_camera()
				update_materials()
		"mode","cutout","wireframe","transparent":
			mode = (mode+1)%MODES.size() if id == "mode" else MODES.find(id)
			update_materials()
			return
		"background_black","background_red","background_purple","background_original":
			var color := id.trim_prefix("background_")
			_background.visible = color != "original" or profile.background == "solid"
			_background.color = Color(profile.colors.background if color == "original" else profile.colors[color])
			return
		"exit": close(); return
		"note": edit_selection(); return
		"inspect": inspect(); return
		"help": help_popup(); return
		_: return
	center = center.clamp(Vector3.ONE*-8192,Vector3.ONE*8192)
	pivot = pivot.clamp(Vector3.ONE*-8192,Vector3.ONE*8192)
	update_camera()

func screen_point(position_: Vector3) -> Vector2: return camera.unproject_position(position_)*_map.size/Vector2(_viewport.size)
func _surface(point: Vector2) -> Dictionary:
	if not Rect2(Vector2.ZERO,_map.size).has_point(point): return {}
	var pixel = point*Vector2(_viewport.size)/_map.size
	var origin = camera.project_ray_origin(pixel); var direction = camera.project_ray_normal(pixel)
	var nearest = INF; var found = {}
	for id: String in _entries:
		var entry: Dictionary = _entries[id]; var points: PackedVector3Array = entry.points; var transform: Transform3D = entry.transform
		var a: Vector3 = transform*points[0]
		var b: Vector3 = transform*points[1]
		var c: Vector3 = transform*points[2]
		if (c-a).cross(b-a).dot(direction) >= 0.0: continue
		var at: Variant = Geometry3D.ray_intersects_triangle(origin,direction,a,b,c)
		if at == null or at.y > slice_y: continue
		var depth: float = (origin-at).dot(camera.basis.z)
		if depth < camera.near or depth > camera.far: continue
		var length_: float = origin.distance_squared_to(at)
		if length_ < nearest or (length_ == nearest and id < found.segment):
			nearest = length_; found = {"segment":id,"compatibility":entry.compatibility,"anchor":transform.affine_inverse()*at,"position":at}
	return found

# Hover misses never scan the disclosed mesh. A possible marker hit
# competes with the nearest visible surface using the same camera ray.
func _target(point: Vector2, hover := false) -> Dictionary:
	if not Rect2(Vector2.ZERO,_map.size).has_point(point): return {}
	var pixel := point*Vector2(_viewport.size)/_map.size
	var marker: Dictionary = _markers.hit_test(camera,pixel)
	var beacon: Dictionary = _beacons.hit_test(camera,pixel)
	if not beacon.label.is_empty() and beacon.distance < marker.get("distance",INF):
		marker = {"role":beacon.label,"distance":beacon.distance}
	if hover and marker.is_empty(): return {}
	var face := _surface(point)
	if not face.is_empty() and camera.project_ray_origin(pixel).distance_to(face.position) < marker.get("distance",INF):
		return {} if hover else face
	return marker

func pick(point: Vector2) -> Dictionary:
	var hit := _target(point)
	return hit if hit.has("segment") or hit.has("portal") else {}

func _clear_hover() -> void:
	_hover_point = Vector2.INF
	if _status != null: _status.text = ""
	if _markers != null and _markers.connection("",profile.colors): _draw_world()

func _show_hit(hit: Dictionary) -> void:
	if _markers.connection(hit.get("portal",""),profile.colors): _draw_world()
	_hover(hit.get("text",profile.text.get(hit.get("role",""),"")))

func _follow(hit: Dictionary) -> void:
	for route: Dictionary in model.routes:
		if route.authored_route != hit.portal: continue
		if maxf(route.points[0].y,route.points[1].y) > slice_y: return
		_portal_pan = {"elapsed":0.0,"from":center,"pivot":pivot,"offset":route.points[1-hit.end]-route.points[hit.end]}
		selected = {}
		_clear_hover()
		return

func _hover(text: String) -> void:
	var line := text.get_slice("\n",0).left(64)
	if _status.text == line: return
	_status.text = _lettering(_status,line)

func map_input(event: InputEvent, source: Control) -> void:
	if source != _map or not active() or not _child.is_empty(): return
	if event is InputEventMouseButton:
		_map.accept_event()
		if not event.pressed: return
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			_zoom(profile.navigation.wheel_step*(-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1))
			update_camera()
			return
		_map.grab_focus()
		_portal_pan.clear()
		poll()
		if not active(): return
		selected = pick(event.position)
		_drag = 0
		if selected.has("portal") and event.double_click and event.button_index == MOUSE_BUTTON_LEFT:
			_follow(selected)
			return
		if event.ctrl_pressed and event.button_index == MOUSE_BUTTON_LEFT:
			if not selected.is_empty(): inspect()
		elif event.double_click and not selected.is_empty():
			match event.button_index:
				MOUSE_BUTTON_LEFT: edit_selection()
				MOUSE_BUTTON_RIGHT:
					if selected.has("note"): delete_selection()
					else:
						pivot = selected.position+Vector3.UP
						update_camera()
				MOUSE_BUTTON_MIDDLE:
					distance = camera.position.distance_to(model.position)
					center = selected.position
					update_camera()
		else: _drag = event.button_index
		_overlay.queue_redraw()
	elif event is InputEventMouseMotion:
		if not _drag:
			if _hover_point != event.position:
				_hover_point = event.position
				_show_hit(_target(event.position,true))
			return
		# DFU uses physical pixel displacement and unscaled time. Coalesce
		# motion before applying its per-frame drag rates.
		_motion += event.relative*_canvas.scale

func _apply_drag(delta: float) -> void:
	if _motion == Vector2.ZERO: return
	var motion := _motion
	_motion = Vector2.ZERO
	match _drag:
		MOUSE_BUTTON_LEFT:
			var ratio := camera.position.distance_to(model.eye)*(0.0002 if top_view else 0.002)
			center += (-camera.basis.x*motion.x+camera.basis.y*motion.y)*ratio
		MOUSE_BUTTON_RIGHT:
			_rotate(deg_to_rad((5.0 if top_view else -4.5)*motion.x*delta),top_view)
			_tilt(motion.y*5.0*delta)
		MOUSE_BUTTON_MIDDLE:
			slice_y = clampf(slice_y-motion.y*delta,-8192,8192)
			update_materials()
			return
		_: return
	update_camera()

func poll() -> void:
	var read: Dictionary = shell.core.automap.projection(scope,false,model,true)
	if not read.ok or read.visit != model.visit or read.layout != model.layout:
		shell.message = profile.text.context_changed
		_close(false)
		return
	if read.get("unchanged",false): return
	_clear_hover()
	_portal_pan.clear()
	var shift: Vector3 = read.origin-model.origin
	if shift != Vector3.ZERO:
		center += shift
		pivot += shift
		for other: Dictionary in _saved_camera.values():
			other.center += shift
			other.pivot += shift
	var height_delta: float = read.eye.y-model.eye.y
	slice_y += height_delta
	if read.revision != model.revision:
		model = read
		rebuild_geometry()
	else:
		model.position = read.position
		model.forward = read.forward
		model.eye = read.eye
		model.selection = read.selection
		if read.get("pose_only",false) or read.get("annotations_only",false):
			if read.has("notes"): model.notes = read.notes
			model.micromap.player = read.micromap.player
		elif read.entries.size() != _entries.size() or read.entries.any(func(e): return not _entries.has(e.id)):
			# A provider can retire a transform without changing disclosure.
			var full: Dictionary = shell.core.automap.projection(scope)
			if not full.ok: _close(false); return
			model = full
			rebuild_geometry()
		else:
			model.routes = read.routes
			model.notes = read.notes
			model.entrance = read.entrance
			model.micromap = read.micromap
			model.mechanisms = read.mechanisms
			for e: Dictionary in read.entries:
				if _entries[e.id].transform == e.transform: continue
				_entries[e.id].transform = e.transform
				var group: String = _entry_groups[e.id]
				if _nodes[group].transform != e.transform:
					_nodes[group].transform = e.transform
					_draw_world()
		if not read.get("pose_only",false):
			_markers.sync(model,_entries,profile.colors,slice_y)
			_draw_world()
		if not is_zero_approx(height_delta): update_materials()
	if shift != Vector3.ZERO: update_camera()
	if _beacons.sync(model,pivot,profile.colors,yaw): _draw_world()
	_overlay.sync()
	if not selected.is_empty():
		if selected.has("portal") or not _entries.has(selected.segment) or _entries[selected.segment].compatibility != selected.compatibility:
			selected.clear()
		else:
			selected.position = _entries[selected.segment].transform*selected.anchor
			if selected.has("note"):
				var notes: Array = model.notes.filter(func(n): return n.id == selected.note)
				if notes.is_empty(): selected.clear()
				else: selected.text = notes[0].text
	_overlay.queue_redraw()

func _process(delta: float) -> void:
	if layer.is_empty(): return
	var top: Variant = shell.windows.top().get("id")
	if shell.core.snapshot().session != scope or (top not in [layer,_child] and not shell.windows.layers().any(func(l): return l.id == layer)):
		clear()
		return
	visible = top in [layer,_child] and shell.quit_phase.is_empty() and not shell.core.busy()
	if not visible or shell._focus_hold != 0:
		_cancel_input()
		if shell._focus_hold != 0: _down.clear()
		return
	refresh()
	_poll += delta
	if _poll >= 0.15:
		_poll = 0
		poll()
		if layer.is_empty(): return
	_controls.tick(delta)
	if _child.is_empty():
		if not _portal_pan.is_empty():
			_portal_pan.elapsed = minf(1.0,_portal_pan.elapsed+delta)
			var step: Vector3 = _portal_pan.offset*(0.5-0.5*cos(PI*_portal_pan.elapsed))
			center = _portal_pan.from+step
			pivot = _portal_pan.pivot+step
			update_camera(true)
			if _portal_pan.elapsed >= 1.0: _portal_pan.clear()
		if _drag: _apply_drag(minf(delta,0.05))
		for identity in _held:
			var hold: Dictionary = _held[identity]
			command(hold.id,hold.alternate,minf(delta,0.05))

func _release_controller() -> void:
	for identity: String in _down.keys():
		if identity.begins_with("button:") or identity.begins_with("trigger:"):
			_down.erase(identity)
			_held.erase(identity)
			if _closing == identity: _closing = ""

func _cancel_input() -> void:
	_clear_hover()
	_portal_pan.clear()
	if _controls != null: _controls.cancel_hover()
	_held.clear()
	_drag = 0
	_motion = Vector2.ZERO
	_closing = ""

func child(title: String, editing := false) -> bool:
	if not active() or not _child.is_empty(): return false
	var opened: Dictionary = shell.windows.open("automap-child",scope,{"hide_hud":true})
	if opened.kind != "applied": return false
	_cancel_input()
	_epoch += 1
	var focused = get_viewport().gui_get_focus_owner()
	_return_focus = weakref(focused) if focused != null else null
	_child = opened.id
	_shield = Control.new()
	_shield.size = _canvas.size
	_canvas.add_child(_shield)
	_popup = Panel.new()
	_popup.position = Vector2(8,23)
	_popup.size = Vector2(304,154)
	var parchment: StyleBox = shell.host.controller.providers.creation_art.parchment_style()
	if parchment != null: _popup.add_theme_stylebox_override("panel",parchment)
	_shield.add_child(_popup)
	if editing:
		# The input box uses square pixels. Undo the map's 320x200 aspect
		# correction once on the full-screen shield, before centering it.
		_shield.size.y = 240
		_shield.scale.y = 200.0/240.0
		_notice = _draft_label("")
		return true
	ink(_popup,title,Rect2(15,12,274,10))
	_notice = ink(_popup,"",Rect2(15,109,274,18),true)
	return true

func child_button(caption: String, x: float, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.position = Vector2(x,128)
	style(button)
	_popup.add_child(button)
	button.size = Vector2(85,13)
	_child_buttons.append(button)
	var epoch = _epoch
	button.pressed.connect(func():
		if active() and not _child.is_empty() and epoch == _epoch and shell.windows.top().get("id") == _child:
			shell.host.controller.providers.creation_art.play_dialog_click(shell.host)
			action.call())
	return button

func dismiss(revalidate := true) -> void:
	if _child.is_empty() or shell.windows.top().get("id") != _child: return
	shell.windows.close(_child,true)
	_child = ""
	_epoch += 1
	_shield.hide()
	_shield.queue_free()
	_shield = null
	_popup = null
	_notice = null
	_rejected_text = ""
	_reader = null
	_editor = null
	_child_buttons.clear()
	_edit_hit.clear()
	_edit_note = ""
	var focused: Control = _return_focus.get_ref() if _return_focus != null else null
	if is_instance_valid(focused): focused.grab_focus()
	else: _map.grab_focus()
	_return_focus = null
	shell.action_input.native_handoff()
	shell.schedule_render()
	# Revalidate immediately on child return, even between live poll ticks.
	if revalidate: poll()

func help_popup() -> void:
	if not child(profile.labels.help): return
	var text := ""
	for id: String in TARGETS:
		text += profile.labels[id]+"\n"+_controls.help_text(id)+"\n\n"
	text += profile.text.bindings+"\n"
	for id: String in profile.keys:
		text += profile.labels.get(id,profile.shortcut_labels.get(id,""))+"  "+_controls.binding_text(id)+"\n"
	reader(text+_controls.additional_help())
	child_button(profile.text.back,204,dismiss)

func _text_area(value: String, editable: bool) -> TextEdit:
	var area := TextEdit.new()
	area.position = Vector2(15,24)
	area.size = Vector2(274,80 if editable else 98)
	area.editable = editable
	area.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	area.context_menu_enabled = false
	area.add_theme_constant_override("line_spacing",0 if editable else 2)
	area.add_theme_font_size_override("font_size",7)
	var display := _display(value)
	area.add_theme_font_override("font",display.font)
	area.add_theme_color_override("font_color",Color(profile.note_style.input if editable else profile.colors.ink))
	area.add_theme_color_override("font_readonly_color",Color(profile.colors.ink))
	area.add_theme_color_override("caret_color",Color(profile.note_style.caret if editable else profile.colors.ink))
	if editable:
		area.caret_blink = true
		area.caret_blink_interval = 0.3
		area.add_theme_color_override("selection_color",Color("715329"))
		area.add_theme_color_override("font_selected_color",Color(profile.note_style.input))
	for state in ["normal","read_only","focus"]:
		var style_box := StyleBoxFlat.new()
		style_box.bg_color = Color.TRANSPARENT if editable or state == "focus" else Color("251d12")
		style_box.border_color = Color(profile.colors.ink)
		style_box.set_border_width_all(1 if state == "focus" else 0)
		style_box.set_content_margin_all(1 if editable else 4)
		area.add_theme_stylebox_override(state,style_box)
	_frame.styled(area)
	area.text = value if editable else display.text
	_popup.add_child(area)
	return area

func reader(text: String) -> void:
	_reader = _text_area(text,false)
	_reader.grab_focus()

func inspect() -> void:
	if selected.is_empty(): cycle_selection(1)
	if selected.has("portal"): _show_hit(selected); return
	if not child(profile.labels.inspect): return
	if selected.is_empty(): reader(profile.text.empty)
	else:
		reader(selected.get("text",profile.text.surface)+"\n"+profile.text.height+"  %.1f m" % selected.position.y)
		child_button(profile.labels.note,15,func(): dismiss(); edit_selection())
	child_button(profile.text.back,204,dismiss).grab_focus()

func edit_selection() -> void:
	if selected.has("portal"): _follow(selected); return
	if selected.is_empty(): archive(); return
	if not child(profile.text.you_note,true): return
	_edit_hit = selected.duplicate(true)
	_edit_note = selected.get("note","")
	_edit_hit.merge(model.selection,true)
	_editor = _text_area(selected.get("text",""),true)
	_editor.set_meta("accessible_label",profile.text.you_note)
	_editor.set_caret_line(_editor.get_line_count()-1)
	_editor.set_caret_column(_editor.get_line(_editor.get_caret_line()).length())
	_editor.text_changed.connect(_draft_changed)
	_editor.text_set.connect(_draft_changed)
	if profile.note_editor == "buttons": _draft_actions()
	# SPOP has ten-pixel margins. The native prompt adds (5,8).
	# Give long translations their own row without narrowing the draft.
	var prompt := _draft_label(profile.text.you_note)
	var bounds := prompt.get_parent() as ScrollContainer
	var width := prompt.get_theme_font("font").get_string_size(prompt.text,HORIZONTAL_ALIGNMENT_LEFT,-1,7).x
	if width <= 120 and not prompt.text.contains("\n"):
		bounds.position.y = 18
		bounds.size = Vector2(ceilf(width)+1,10)
		_editor.position = Vector2(18+bounds.size.x,17)
	else:
		bounds.position.y = 8
		bounds.size.y = _label_height(prompt)
		_editor.position = Vector2(14,bounds.position.y+bounds.size.y+2)
	_editor.size.x = 294-_editor.position.x
	_layout_draft()
	_editor.grab_focus()

func _draft_actions() -> void:
	child_button(profile.text.save,15,submit_note)
	child_button(profile.text.cancel,208,dismiss)
	if not _edit_note.is_empty(): child_button(profile.text.remove,112,delete_draft)

func _draft_label(value: String) -> Label:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.position.x = 15
	scroll.size.x = 278
	_popup.add_child(scroll)
	var label := ink(scroll,value,Rect2(0,0,278,10),true)
	label.clip_text = false
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label

func _label_height(label: Label) -> float:
	var font := label.get_theme_font("font")
	var breaks := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	return clampf(ceilf(font.get_multiline_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,278,7,-1,breaks).y)+2,10,40)

func _layout_draft() -> void:
	# One inline row for a short note. TextEdit owns wrapping, scrolling,
	# native selection, IME and hit testing even when the draft is rejected.
	var rows := clampi(_editor.get_total_visible_line_count(),1,7)
	var old_height := _editor.size.y
	var bounds := _notice.get_parent() as ScrollContainer
	bounds.visible = not _notice.text.is_empty()
	if bounds.visible: bounds.size.y = _label_height(_notice)
	# Nine parchment tiles fit vertically. Reserve space for both translated
	# labels and the buttons even when a fallback glyph raises the line box.
	var notice_height := bounds.size.y+2 if bounds.visible else 0.0
	var available := 198-_editor.position.y-2-notice_height-15
	var line_height := maxi(1,_editor.get_line_height())
	rows = mini(rows,maxi(1,floori((available-3)/line_height)))
	_editor.size.y = clampf(line_height*rows+3,10,available)
	bounds.position.y = _editor.position.y+_editor.size.y+2
	var bottom := bounds.position.y+notice_height
	var height := maxf(44,ceilf((bottom+15)/22)*22)
	_popup.size = Vector2(308,height)
	_popup.position = (_shield.size-_popup.size)*0.5
	for button: Button in _child_buttons:
		button.position.y = height-16
		button.size.y = 12
	if old_height != _editor.size.y:
		_editor.scroll_vertical = 0
		_editor.adjust_viewport_to_caret()

func _draft_changed() -> void:
	if _editor == null: return
	var font: Font = _display(_editor.text).font
	if _editor.get_theme_font("font") != font: _editor.add_theme_font_override("font",font)
	# A queued change from the submitted paste may arrive after rejection.
	if not _notice.text.is_empty() and _editor.text != _rejected_text:
		_notice.text = ""
		_rejected_text = ""
	_layout_draft()

func _rejection(result: Dictionary) -> String:
	if result.has("reason"): shell.core.diagnostic.emit(result.reason)
	return profile.text.rejected.format({"limit":int(profile.notes.max_chars)})

func _rejected(result: Dictionary) -> void:
	_rejected_text = _editor.text
	_notice.text = _lettering(_notice,_rejection(result))
	_layout_draft()
	_editor.grab_focus()

func _composing() -> bool:
	# The editor retains its preedit across a window handoff. Windows cannot
	# query the global IME safely without a focused native window.
	return _editor.has_ime_text() or (get_window().has_focus() and DisplayServer.has_feature(DisplayServer.FEATURE_IME) and not DisplayServer.ime_get_text().is_empty())

func submit_note() -> void:
	if _editor == null or shell.windows.top().get("id") != _child or _composing(): return
	var result: Dictionary = shell.core.automap.edit_note(scope,_edit_hit,_editor.text,_edit_note)
	if not result.ok: _rejected(result); return
	dismiss()

func delete_draft() -> void:
	if _editor == null or shell.windows.top().get("id") != _child or _composing(): return
	var result: Dictionary = shell.core.automap.remove_note(scope,_edit_note,_edit_hit.visit,_edit_hit)
	if not result.ok: _rejected(result); return
	dismiss()
	selected.clear()

func delete_selection() -> void:
	if not selected.has("note"): return
	var result: Dictionary = shell.core.automap.remove_note(scope,selected.note,model.visit,selected.merged(model.selection))
	if result.ok:
		selected.clear()
		_hover("")
		poll()
	else: _hover(_rejection(result))

func archive() -> void:
	var read: Dictionary = shell.core.automap.notes_archive(scope,model.visit)
	if not read.ok or not child(profile.text.archive): return
	reader(profile.text.no_notes if read.notes.is_empty() else "\n\n".join(read.notes))
	child_button(profile.text.back,204,dismiss)

func cycle_selection(direction: int) -> void:
	var markers: Array = _markers.visible_keys()
	var ids: Array = _entries.keys(); ids.sort()
	ids = ids.filter(func(id):
		var e: Dictionary = _entries[id]; var points: PackedVector3Array = e.points
		return (e.transform*points[0]).y <= slice_y or (e.transform*points[1]).y <= slice_y or (e.transform*points[2]).y <= slice_y)
	if ids.is_empty() and markers.is_empty(): selected.clear(); return
	var at := ids.find(selected.get("segment",""))
	if selected.is_empty() and direction < 0: at = 0
	if selected.has("note") or selected.has("portal"):
		var key: String = selected.note if selected.has("note") else selected.portal+":"+str(selected.end)
		at = ids.size()+markers.find(key)
	var index := posmod(at+direction,ids.size()+markers.size())
	if index >= ids.size():
		selected = _markers.selection(markers[index-ids.size()])
		center = selected.focus_point
		update_camera()
		_show_hit(selected)
		return
	var id: String = ids[index]
	var e: Dictionary = _entries[id]
	var anchor: Vector3 = (e.points[0]+e.points[1]+e.points[2])/3
	if (e.transform*anchor).y > slice_y:
		for p: Vector3 in e.points:
			if (e.transform*p).y <= slice_y: anchor = p; break
	selected = {"segment":id,"compatibility":e.compatibility,"anchor":anchor,"position":e.transform*anchor}
	center = selected.position; update_camera()
func _child_route(event: InputEvent, action: String, focused: Control) -> bool:
	if _editor != null and focused == _editor and profile.note_editor == "inline":
		if action == "ui_confirm" and (event is InputEventJoypadButton or event is InputEventJoypadMotion):
			submit_note()
			return true
		# Keep explicit actions accessible without adding a permanent row.
		var navigate: bool = (event is InputEventKey and event.physical_keycode == KEY_TAB) or (
			event is InputEventJoypadButton and event.button_index in [JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN])
		if navigate and _child_buttons.is_empty():
			_draft_actions()
			_layout_draft()
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and action=="ui_confirm") or (event is InputEventKey and event.physical_keycode in [
		KEY_TAB,KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_PAGEUP,KEY_PAGEDOWN,KEY_HOME,KEY_END]):
		_frame.use_navigation(true)
	if action == "ui_confirm" and focused in _child_buttons:
		focused.pressed.emit()
		return true
	if event is InputEventKey and event.physical_keycode == KEY_TAB:
		var order: Array = [_editor if _editor != null else _reader]+_child_buttons
		order[posmod(order.find(focused)+(-1 if event.shift_pressed else 1),order.size())].grab_focus()
		return true
	if event is InputEventJoypadButton:
		match event.button_index:
			JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT:
				if focused == _editor or focused == _reader:
					if event.button_index in [JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN]:
						_child_buttons[1 if _child_buttons.size() > 1 else 0].grab_focus()
						return true
				elif focused in _child_buttons:
					if event.button_index == JOY_BUTTON_DPAD_UP:
						(_editor if _editor != null else _reader).grab_focus()
					else:
						var ordered: Array[Button] = _child_buttons.duplicate()
						ordered.sort_custom(func(a: Button,b: Button): return a.position.x < b.position.x)
						ordered[posmod(ordered.find(focused)+(-1 if event.button_index == JOY_BUTTON_DPAD_LEFT else 1),ordered.size())].grab_focus()
					return true
	return false

func route(event: InputEvent) -> bool:
	if not active() or shell.core.busy(): return false
	_frame.pointer(event)
	if event is InputEventMouseButton and not event.pressed:
		_held.erase("mouse:"+str(event.button_index))
		if _drag == event.button_index:
			_apply_drag(minf(get_process_delta_time(),0.05))
			_drag = 0
	var physical: Dictionary = shell.action_input.physical_binding(event)
	if physical.is_empty():
		# Unselected devices must not fall through to focused Godot buttons.
		return event is InputEventJoypadButton or event is InputEventJoypadMotion
	if event is InputEventKey and event.physical_keycode in [KEY_CTRL,KEY_SHIFT,KEY_ALT,KEY_META] and not event.echo:
		# A held chord no longer matches after the modifier changes.
		for source: String in _held.keys():
			if source.begins_with("key:"): _held.erase(source)
	var identity = "%s:%d" % [physical.kind,physical.code]
	if not physical.pressed:
		_down.erase(identity)
		_held.erase(identity)
		if identity == _closing:
			_closing = ""
			back()
			return true
		return false
	# An unhandled Escape reaches the shell's recovery binding. During an
	# active IME preedit keep it local, even if a button just took focus.
	if is_instance_valid(_editor) and event is InputEventKey and event.physical_keycode == KEY_ESCAPE and _composing():
		if _editor.has_ime_text(): _editor.cancel_ime()
		return true
	var focused: Control = get_viewport().gui_get_focus_owner()
	if is_instance_valid(_editor) and focused == _editor and event is InputEventKey:
		# Keep Return local even though the parent uses it to change modes.
		if event.physical_keycode in [KEY_ENTER,KEY_KP_ENTER] and profile.note_editor == "inline":
			if event.echo or _down.has(identity): return true
			_down[identity] = true
			if _composing(): return true
			if event.shift_pressed: _editor.insert_text_at_caret("\n")
			else: submit_note()
			return true
		if event.physical_keycode == KEY_ESCAPE:
			if not event.echo:
				_frame.use_navigation(true)
				back()
			return true
		if event.physical_keycode == KEY_TAB: return _child_route(event,"",focused)
		return false
	if physical.echo or _down.has(identity): return physical.kind != "mouse"
	if physical.kind != "mouse": _down[identity] = true
	var action: String = physical.action
	if physical.kind in ["button","trigger"]:
		var ui: String = shell.host.controller.controls.resolve_ui(physical.kind,physical.code)
		if not ui.is_empty(): action = ui
	if action in ["automap","ui_back"] or (event is InputEventKey and event.physical_keycode == KEY_ESCAPE):
		if physical.kind!="mouse": _frame.use_navigation(true)
		if physical.kind == "mouse" and physical.code in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_LEFT,MOUSE_BUTTON_WHEEL_RIGHT]:
			back() # Wheel inputs have no platform release.
		else: _closing = identity
		return true
	if not _child.is_empty(): return _child_route(event,action,focused)
	if event is InputEventJoypadMotion or event is InputEventJoypadButton:
		return _controls.controller_input(event,identity,focused,action)
	if event is InputEventKey:
		if buttons.has("town") and event.physical_keycode==int(profile.get("places",{}).get("keys",{}).get("town",KEY_T)) and event.get_modifiers_mask()==0 and not event.physical_keycode in profile.keys.values():
			_frame.use_navigation(true)
			command("town")
			return true
		_controls.key_input(event,identity)
		return true # Block implicit Godot focus and button actions on unassigned keys.
	return false

