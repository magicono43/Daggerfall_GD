extends RefCounted
## Invoke only in the ordinary controls fixture with a freshly opened map.
## Every gesture goes through the displayed viewport and real modal routing.
var _h: RefCounted
var _map: Control
var _viewport: Viewport
const Pointer = preload("res://tests/pointer_focus_cases.gd")

func run(h: RefCounted) -> void:
	_h = h
	_map = h.shell.automap_view
	_viewport = _map.get_viewport()
	var ready: bool = _map.active() and _map.buttons.has_all(["grid","compass","up","forward","exit"])
	h.check("open map has its frame controls",true,ready)
	if not ready: return
	var art: RefCounted = h.host.controller.providers.creation_art
	var clicks: int = art.click_submissions
	await _pointer_art()
	await _targets()
	await _tooltip()
	h.check("only Help's Back button submitted a cue",clicks+1,art.click_submissions)
	clicks = art.click_submissions
	await h.press(KEY_F2)
	h.check("F2 selects Cutout",0,_map.mode)
	await h.press(KEY_F3)
	h.check("F3 selects Wireframe",1,_map.mode)
	await h.press(KEY_F4)
	h.check("F4 selects Transparent",2,_map.mode)
	await h.press(KEY_ENTER)
	h.check("Return cycles from Transparent to Cutout",0,_map.mode)
	await h.press(KEY_F7)
	h.check("F7 applies published alternative background",true,_map._background.visible and _map._background.color == Color(_map.profile.colors.purple))
	await h.press(KEY_F5)
	h.check("F5 returns to the published background",_map.profile.background == "solid",_map._background.visible)
	var start: Vector3 = _map.center
	await h.map_chord(KEY_RIGHT | KEY_MASK_CTRL,3)
	h.check("Ctrl-Right moves only the rotation axis",true,_map.pivot.x > _map.model.position.x and _map.center.is_equal_approx(start))
	# Release a modifier first. The old Ctrl chord must stop immediately,
	# without starting a plain pan for the key still held down.
	var chord := InputEventKey.new()
	chord.physical_keycode = KEY_RIGHT
	chord.ctrl_pressed = true
	chord.pressed = true
	_viewport.push_input(chord)
	await _h.present_frames(2)
	_h.key(KEY_CTRL,false)
	var stop: Vector3 = _map.pivot
	await _h.present_frames(3)
	_h.check("Ctrl release ends the pivot hold",true,stop == _map.pivot and _map._held.is_empty())
	_h.key(KEY_RIGHT,false)
	var pivot: Vector3 = _map.pivot
	await h.press(KEY_TAB)
	if not _map.model.entrance.is_empty():
		h.check("Tab focuses the disclosed entrance",true,_map.center.is_equal_approx(_map.model.entrance.position))
		await h.press(KEY_TAB)
	h.check("focus reaches the shifted pivot",true,_map.center.is_equal_approx(pivot))
	h.check("direct shortcuts submit no frame clicks",clicks,art.click_submissions)
	await h.map_mouse_button(_map.buttons.compass,MOUSE_BUTTON_LEFT,1)
	h.check("left compass click returns focus to player",true,_map.center.is_equal_approx(_map.model.position))
	await h.map_mouse_button(_map.buttons.grid,MOUSE_BUTTON_RIGHT,1)
	h.check("right grid resets only the rotation axis",true,_map.pivot.is_equal_approx(_map.model.position) and not _map.top_view)
	await h.map_mouse_button(_map.buttons.up,MOUSE_BUTTON_RIGHT,5)
	h.check("holding the secondary stair control raises the slice",true,_map.slice_y > _map.model.eye.y+_map.profile.camera.slice_bias_m)
	await h.map_mouse_button(_map.buttons.compass,MOUSE_BUTTON_RIGHT,1)
	h.check("right compass resets the active camera and slice",true,_map.center.is_equal_approx(start) and is_equal_approx(_map.slice_y,_map.model.eye.y+_map.profile.camera.slice_bias_m))
	h.check("one sound per compass/grid click and held button",clicks+4,art.click_submissions)
	var fov: float = _map.camera.fov
	var angle: float = _map.pitch
	await h.map_mouse_button(_map.buttons.grid,MOUSE_BUTTON_WHEEL_UP,1)
	h.check("grid wheel changes field of view, preserving pitch",true,_map.camera.fov > fov and _map.pitch == angle)
	fov = _map.camera.fov
	await h.press(KEY_SPACE)
	h.check("Space activates a separate top camera",true,_map.top_view and is_equal_approx(_map.camera.fov,_map.profile.navigation.top_fov))
	await h.map_mouse_button(_map.buttons.grid,MOUSE_BUTTON_WHEEL_UP,1)
	h.check("wheel over grid leaves top perspective unchanged",true,is_equal_approx(_map.camera.fov,_map.profile.navigation.top_fov))
	h.check("grid wheel and hotkey are silent",clicks+4,art.click_submissions)
	await h.map_mouse_button(_map.buttons.grid,MOUSE_BUTTON_LEFT,2)
	h.check("grid returns to the previous 3D camera and active 3D sprite",true,not _map.top_view and is_equal_approx(_map.camera.fov,fov) and _map._grid.texture == _map._controls._grid_3d)
	h.check("grid click submits only once",clicks+5,art.click_submissions)
	await _focus()
	for i in _map.buttons.size()+1:
		if _map.buttons.rotate_left.has_focus(): break
		await h.map_chord(KEY_TAB | KEY_MASK_SHIFT,1)
	h.check("keyboard focus reaches only a visible control",true,_map.buttons.rotate_left.has_focus())
	var yaw: float = _map.yaw
	await h.press(KEY_KP_ENTER)
	h.check("keypad Enter operates a focused arrow",true,_map.yaw != yaw and _map._held.is_empty())
	h.check("scroll advances with camera bearing",floori(fposmod(-rad_to_deg(_map.yaw),360)*258.0/360.0),_map._compass.scroll)
	_map.recenter()
	_map._map.grab_focus()
	await _gestures()
	_map.recenter()
	_map._map.grab_focus()

func _focus() -> void:
	var grid: Button = _map.buttons.grid
	var arrow: Button = _map.buttons.forward
	var point := grid.get_global_rect().get_center()
	var ink := Color(_map.profile.colors.ink)
	var art: RefCounted = _h.host.controller.providers.creation_art
	var clicks: int = art.click_submissions
	var changes := [0]
	var changed := func(): changes[0] += 1
	for b: Button in _map.buttons.values(): b.theme_changed.connect(changed)
	Pointer.move(_h,point)
	await Pointer.inspect(_h,grid,"grid-hover",false,ink)
	var cost := {"hover":changes[0]}
	changes[0] = 0
	await _h.present_frames(6)
	cost.idle = changes[0]
	var styles := grid.get_theme_stylebox("focus")
	var resources := Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)
	var start := Time.get_ticks_usec()
	for i in 32:
		Pointer.move(_h,point+Vector2.RIGHT*(i%2),Vector2.RIGHT if i%2 else Vector2.LEFT)
	cost.motion_us = Time.get_ticks_usec()-start
	cost.motion_resources = Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)-resources
	cost.motion = changes[0]-cost.idle
	_h.check("idle and steady motion reuse styles",true,changes[0]==0 and grid.get_theme_stylebox("focus")==styles)
	await _h.map_chord(KEY_TAB | KEY_MASK_SHIFT,1)
	cost.navigation = changes[0]
	await _h.map_chord(KEY_TAB | KEY_MASK_SHIFT,1)
	_h.check("traversal returns to map",true,_map._map.has_focus())
	# Navigate back to the grid with the pointer still parked there.
	for i in _map.buttons.size()+1:
		if grid.has_focus(): break
		await _h.map_chord(KEY_TAB | KEY_MASK_SHIFT,1)
	Pointer.move(_h,point,Vector2.ZERO)
	await Pointer.inspect(_h,grid,"grid-keyboard",true,ink)
	_h.check("traversal never clicks",clicks,art.click_submissions)
	changes[0] = 0
	Pointer.edge(_h,point,true)
	cost.press = changes[0]
	_h.check("only old and new focus need style updates",true,cost.press==1 and cost.navigation in [1,2])
	await Pointer.inspect(_h,grid,"grid-held",false,ink)
	_h.check("grid switches and cues on down",true,_map.top_view and art.click_submissions==clicks+1)
	Pointer.edge(_h,point,false)
	await Pointer.inspect(_h,grid,"grid-release",false,ink)
	_h.check("release leaves the top view",true,_map.top_view and art.click_submissions==clicks+1)
	_h.observations.focus_cost = cost
	for b: Button in _map.buttons.values(): b.theme_changed.disconnect(changed)
	await _h.press(KEY_SPACE)
	var input: RefCounted = _h.shell.action_input
	var old: int = input.selected_controller
	input.connection_changed(88,true)
	input.select_controller(88)
	await _h.map_joy(JOY_BUTTON_DPAD_RIGHT)
	await Pointer.inspect(_h,arrow,"arrow-pad",true,ink)
	_h.check("pad navigation is silent",clicks+1,art.click_submissions)
	var at := arrow.get_global_rect().get_center()
	Pointer.move(_h,at)
	await Pointer.inspect(_h,arrow,"arrow-hover",false,ink)
	var noise := InputEventJoypadMotion.new()
	noise.device = 88
	noise.axis = JOY_AXIS_LEFT_X
	noise.axis_value = 0.1
	_viewport.push_input(noise)
	var other := InputEventJoypadButton.new()
	other.device = 87
	other.button_index = JOY_BUTTON_DPAD_RIGHT
	other.pressed = true
	_viewport.push_input(other)
	other.pressed = false
	_viewport.push_input(other)
	_h.key(KEY_TAB,false)
	_h.check("drift, foreign pad and stale up leave mouse style",true,arrow.has_focus() and arrow.get_theme_stylebox("focus") is StyleBoxEmpty)
	var initial: Vector3 = _map.center
	Pointer.edge(_h,at,true)
	await _h.present_frames(3)
	await Pointer.inspect(_h,arrow,"arrow-held",false,ink)
	Pointer.edge(_h,point,false)
	var stop: Vector3 = _map.center
	await _h.present_frames(3)
	_h.check("outside release stops one primary hold",true,stop!=initial and stop==_map.center and _map._held.is_empty() and art.click_submissions==clicks+2)
	input.connection_changed(88,false)
	input.select_controller(old)
	_pointer(at,MOUSE_BUTTON_RIGHT,true)
	await _h.present_frames(2)
	_h.check("secondary hold active",true,_map._held.has("mouse:2"))
	_h.shell.focus_changed(false)
	await _h.present_frames(2)
	var pivot: Vector3 = _map.pivot
	_h.shell.focus_changed(true)
	await _h.present_frames(2)
	_pointer(at,MOUSE_BUTTON_RIGHT,false)
	_h.check("focus loss clears hold before late release",true,_map._held.is_empty() and pivot==_map.pivot and art.click_submissions==clicks+3)

func _pointer(pixel: Vector2, button: MouseButton, down: bool, twice := false, ctrl := false) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.position = pixel
	event.global_position = pixel
	event.pressed = down
	event.double_click = down and twice
	event.ctrl_pressed = ctrl
	_viewport.push_input(event,true)

func _gesture(pixel: Vector2, button: MouseButton, motion := Vector2.ZERO, twice := false, ctrl := false) -> void:
	_pointer(pixel,button,true,twice,ctrl)
	if motion != Vector2.ZERO:
		var drag := InputEventMouseMotion.new()
		drag.position = pixel+motion
		drag.global_position = drag.position
		drag.relative = motion
		drag.button_mask = 1 << (button-1)
		_viewport.push_input(drag,true)
		await _h.present_frames(2)
	_pointer(pixel+motion,button,false)
	await _h.present_frames(2)

func _pick_pixel() -> Dictionary:
	# Send an integer screen pixel. Compare input against the nearest pick
	# for that same pixel, even if a different earned leaf occludes the seed.
	var transform: Transform2D = _map._map.get_global_transform_with_canvas()
	for entry: Dictionary in _map.model.entries:
		var points: PackedVector3Array = entry.points
		var at: Vector3 = entry.transform*((points[0]+points[1]+points[2])/3)
		if at.y > _map.slice_y or _map.camera.is_position_behind(at): continue
		var pixel: Vector2 = (transform*_map.screen_point(at)).round()
		var hit: Dictionary = _map.pick(transform.affine_inverse()*pixel)
		if not hit.is_empty(): return {"hit":hit,"pixel":pixel}
	return {}

func _gestures() -> void:
	var middle: Vector2 = _map._map.get_global_rect().get_center()
	var start: Vector3 = _map.center
	var axis: Vector3 = _map.pivot
	var distance: float = _map.distance
	await _gesture(middle,MOUSE_BUTTON_WHEEL_UP)
	_h.check("wheel over geometry zooms along the camera",true,_map.distance < distance)
	await _gesture(middle,MOUSE_BUTTON_LEFT,Vector2(8,4))
	_h.check("left drag pans without moving the axis",true,_map.center != start and _map.pivot == axis)
	var pitch: float = _map.pitch
	await _gesture(middle,MOUSE_BUTTON_RIGHT,Vector2(-8,4))
	_h.check("right drag orbits and tilts",true,_map.yaw != 0 and _map.pitch != pitch)
	var slice: float = _map.slice_y
	await _gesture(middle,MOUSE_BUTTON_MIDDLE,Vector2(0,-8))
	_h.check("middle drag changes the slice and ends on release",true,_map.slice_y > slice and _map._drag == 0)
	_map.recenter()
	var picked := _pick_pixel()
	_h.check("earned faces include a selectable screen pixel",true,not picked.is_empty())
	if picked.is_empty(): return
	await _gesture(picked.pixel,MOUSE_BUTTON_RIGHT,Vector2.ZERO,true)
	_h.check("double right positions pivot over the picked leaf",true,_map.pivot.distance_to(picked.hit.position+Vector3.UP) < 0.001)
	# The blue column now covers this pixel. Verify occlusion before resetting it.
	var local: Vector2 = _map._map.get_global_transform_with_canvas().affine_inverse()*picked.pixel
	_h.check("positioned pivot blocks click-through", "pivot_beacon",_map._target(local).get("role",""))
	_map.command("grid",true)
	await _gesture(picked.pixel,MOUSE_BUTTON_LEFT,Vector2.ZERO,false,true)
	_h.check("Ctrl-click inspects the same earned leaf",true,is_instance_valid(_map._reader) and _map.selected.get("segment") == picked.hit.segment)
	if not _map._child.is_empty():
		await Pointer.inspect(_h,_map._child_buttons.back(),"child-inspect",false,Color(_map.profile.colors.ink))
		await _h.press(KEY_ESCAPE)
	await _gesture(picked.pixel,MOUSE_BUTTON_LEFT,Vector2.ZERO,true)
	var editor: bool = is_instance_valid(_map._editor)
	_h.check("double left opens a draft on the same leaf",true,editor and _map._edit_hit.get("segment") == picked.hit.segment)
	if editor:
		var ink := Color(_map.profile.colors.ink)
		_h.check("inline draft opens without an action row",true,_map._child_buttons.is_empty() and _map._popup.get_global_rect().size.is_equal_approx(Vector2(308,44)*_map._canvas.scale.x))
		await Pointer.inspect(_h,_map._editor,"child-editor",false,ink)
		if DisplayServer.get_name()!="headless":
			var window: Window = _h.host.get_window()
			var original := window.size
			window.size = Vector2i(1262,800)
			await _h.present_frames(4)
			await Pointer.frame(_h,"note-reference")
			window.size = original
			await _h.present_frames(4)
		_map._editor.text = "Cancel this draft"
		_map._editor.set_caret_column(4)
		await _h.press(KEY_RIGHT)
		_h.observations.short_editor = [_map._popup.get_rect(),_map._editor.get_rect(),_map._editor.get_caret_draw_pos()]
		_h.check("centered inline 308 by 44 SPOP and blinking caret",true,_map._popup.size==Vector2(308,44) and _map._popup.get_global_rect().get_center().is_equal_approx(_map._canvas.get_global_rect().get_center()) and _map._editor.caret_blink and _map._editor.get_caret_draw_pos().x > 0)
		if DisplayServer.get_name() != "headless": await _h.capture(_h.host,"automap-short-note")
		await _gesture(_map._editor.get_global_rect().end-Vector2(8,8),MOUSE_BUTTON_LEFT)
		_h.check("inline click puts caret at end",_map._editor.text.length(),_map._editor.get_caret_column())
		_map._editor.set_caret_column(5)
		_h.check("editing preserves the pointer style and caret",true,_map._editor.get_caret_column()==5 and _map._editor.get_theme_stylebox("focus") is StyleBoxEmpty)
		await _h.map_chord(KEY_TAB | KEY_MASK_SHIFT,1)
		var cancel: Button = _map._child_buttons[1]
		await Pointer.inspect(_h,cancel,"child-keyboard",true,ink)
		var at := cancel.get_global_rect().get_center()
		var clicks: int = _h.host.controller.providers.creation_art.click_submissions
		Pointer.edge(_h,at,true)
		await Pointer.inspect(_h,cancel,"child-down",false,ink)
		_h.check("child press waits for release",true,cancel.button_pressed and clicks==_h.host.controller.providers.creation_art.click_submissions)
		Pointer.edge(_h,at,false)
		await Pointer.frame(_h,"child-return")
		_h.check("child restores map focus and cues once",true,_map._map.has_focus() and clicks+1==_h.host.controller.providers.creation_art.click_submissions)
		_h.check("clicking Cancel returns without creating a note",true,_map._child.is_empty() and _h.core.automap.memory.current().notes.is_empty())
	if not _map._child.is_empty(): _map.back()
	await _gesture(picked.pixel,MOUSE_BUTTON_MIDDLE,Vector2.ZERO,true)
	_h.check("double middle centers the picked leaf",true,_map.center.distance_to(picked.hit.position) < 0.001)

func reopen(h: RefCounted, map: Control) -> void:
	map.command("tilt_down",false,0.2)
	map.command("zoom_out",false,0.1)
	map.command("left",false,0.1)
	map.command("fov_up",false,0.1)
	map.command("wireframe")
	var previous: Transform3D = map.camera.transform
	var fov: float = map.camera.fov
	map.command("grid")
	map.command("zoom_in",false,0.04)
	map.command("rotate_right",false,0.15)
	map.command("up",false,0.1)
	map.command("right",false,0.3)
	map.command("left",true,0.3)
	map.command("slice_up",false,0.1)
	var overhead: Transform3D = map.camera.transform
	var viewport: WeakRef = weakref(map._viewport)
	map.close()
	await h.present_frames(3)
	h.check("closed releases render resources",true,viewport.get_ref()==null and map._nodes.is_empty() and map._frame==null and map._portal_pan.is_empty())
	h.key(KEY_V,true)
	for i in 12:
		if DisplayServer.get_name()=="headless": await h.frames(1)
		else: await RenderingServer.frame_post_draw
		if map.active(): break
	h.key(KEY_V,false)
	if not map.active(): h.check("reopened top mode",true,false); return
	var player: Vector3 = map.model.position
	var bearing := floori(fposmod(-rad_to_deg(map.yaw),360.0)*258.0/360.0)
	overhead.origin.x = player.x
	overhead.origin.z = player.z
	for phase in ["first","settled"]:
		h.check(phase+" bearing and overhead picking ray",true,map._compass.scroll==bearing and map.screen_point(player).distance_to(map._map.size/2)<0.01)
		h.check(phase+" top refocus and correct grid, pivot, mode and slice",true,map.top_view and map.mode==1 and map._grid.texture==map._controls._grid_flat and map.pivot==player and map.camera.transform.is_equal_approx(overhead) and is_equal_approx(map.slice_y,map.model.eye.y+0.2))
		await h.present_frames(3)
	map.command("recenter")
	h.check("active top reset",true,map.top_view and is_zero_approx(map.yaw) and map.distance==map.profile.navigation.top_m)
	map.command("grid")
	h.check("3D pitch yaw range and FOV survive independent reset",true,map.camera.basis.is_equal_approx(previous.basis) and is_equal_approx(map.distance,previous.origin.distance_to(player)) and map.camera.fov==fov and map.center==player and map.pivot==player and map._grid.texture==map._controls._grid_3d)
	map.command("compass",true)
	h.check("active reset keeps render mode and FOV",true,map.mode==1 and map.camera.fov==fov and map.center==map.model.eye and is_zero_approx(map.yaw))
	var snapshot: Dictionary = map._visit_camera.duplicate()
	var shifted := preload("res://scripts/ui/automap_view.gd").new()
	var offset := Vector3(-512,64,256)
	shifted.scope = map.scope
	shifted.model = map.model.duplicate()
	shifted.model.origin += offset
	shifted.model.position += offset
	shifted.profile = map.profile
	shifted._visit_camera = snapshot.duplicate()
	shifted._refocus()
	h.check("layout-relative cameras survive origin shift",true,shifted.pivot==player+offset and is_equal_approx(shifted.center.y+shifted.distance,overhead.origin.y+offset.y) and is_equal_approx(shifted._saved_camera[false].distance,previous.origin.distance_to(player)))
	shifted.model.layout = "replaced"
	shifted._refocus()
	h.check("incompatible layout discards camera",true,shifted._visit_camera.is_empty())
	shifted.free()
	h.check("refused duplicate open preserves last close",true,not h.shell.open_automap().ok and snapshot==map._visit_camera)
	map.model.visit = "obsolete"
	map.poll()
	h.check("stale projection cannot replace the good camera",true,not map.active() and snapshot==map._visit_camera)
	await h.press(KEY_V)
	h.check("same valid view retries",true,map.active() and map.top_view and map.camera.transform.is_equal_approx(overhead))

func _move(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = _map._canvas.get_global_transform_with_canvas()*point
	motion.global_position = motion.position
	_viewport.push_input(motion,true)
	await _h.present_frames(1)

func _pointer_art() -> void:
	# Compare the entire hit rectangle. The old 40% hover stroke passed
	# the solid navigation-ink probe even while visibly outlining Exit.
	await _move(Vector2(160,80))
	var resting := await Pointer.frame(_h,"frame-resting")
	for id: String in ["exit","compass","grid","forward"]:
		var button: Button = _map.buttons[id]
		var bounds := button.get_global_rect()
		Pointer.move(_h,bounds.get_center())
		await _h.present_frames(2)
		var hovered := await Pointer.frame(_h,"frame-hover-"+id)
		_h.check(id+" keeps its hover target",true,_viewport.gui_get_hovered_control()==button and _map._controls._hover==id)
		_h.check(id+" hover is borderless",0,button.get_theme_stylebox("hover").get_border_width(SIDE_TOP))
		if hovered==null: continue
		var rect := Rect2i(bounds.grow(-0.5))
		var changed := 0
		for y in range(rect.position.y,rect.end.y):
			for x in range(rect.position.x,rect.end.x):
				if resting.get_pixel(x,y)!=hovered.get_pixel(x,y): changed += 1
		_h.observations["hover_"+id] = changed
		_h.check(id+" hover preserves frame pixels",0,changed)

func _targets() -> void:
	_h.check("fresh 3D starts on the original square grid",true,_map._grid.texture == _map._controls._grid_flat)
	_h.check("classic strip, box and dummy target dimensions",true,
		_map._compass.strip.get_size() == Vector2(322,14) and _map._compass.frame.get_size() == Vector2(69,17)
		and _map.buttons.compass.get_rect() == Rect2(3,172,76,17))
	_h.check("Exit uses the DFU target inside its wider art",Rect2(281,171,28,19),_map.buttons.exit.get_rect())
	for target in [[77.5,"compass"],[78.5,"grid"],[104.5,"grid"],[105.5,"forward"],[126.5,"backward"],[308.5,"exit"]]:
		await _move(Vector2(target[0],180))
		_h.check("single pointer target at x="+str(target[0]),true,_viewport.gui_get_hovered_control() == _map.buttons[target[1]])
	await _move(Vector2(310,180))
	_h.check("right tail of Exit artwork does not close the map",true,_viewport.gui_get_hovered_control() != _map.buttons.exit)
	await _move(Vector2(284,7))
	_h.check("removed top row leaves no target or hover",true,_viewport.gui_get_hovered_control() == _map._map and _map._controls._hover.is_empty())

func _tooltip() -> void:
	await _move(Vector2(32,180))
	var controls: RefCounted = _map._controls
	_h.check("compass is hovered without taking map focus",true,controls._hover == "compass" and _viewport.gui_get_focus_owner() == _map._map)
	if controls._hover != "compass": return
	await _h.present_frames(5)
	_h.check("tooltip waits for stationary hover",true,controls._tip == null)
	for i in 120:
		if is_instance_valid(controls._tip): break
		await _h.present_frames(1)
	var present: bool = is_instance_valid(controls._tip)
	_h.check("tooltip appears after one second",true,present and controls._elapsed >= 1.0)
	if not present: return
	var label: Label = controls._tip.get_child(0)
	_h.check("compass tip uses classic glyphs and effective bindings",true,
		label.get_theme_font("font") == _h.host.controller.providers.creation_art.popup_font(ThemeDB.fallback_font)
		and label.text.contains("Tab") and label.text.contains("Backspace") and not label.text.contains("{"))
	_h.check("tooltip content fits the frame",true,Rect2(0,0,320,200).encloses(controls._tip.get_rect())
		and label.get_line_count() <= label.max_lines_visible)
	if DisplayServer.get_name() != "headless": await _h.capture(_h.host,"automap-compass-tooltip")
	await _move(Vector2(40,180))
	_h.check("motion within the same button clears tooltip",true,controls._tip == null)
	await _h.map_mouse_button(_map.buttons.compass,MOUSE_BUTTON_MIDDLE,1)
	_h.check("mouse can open control help without an extra button",true,not _map._child.is_empty() and is_instance_valid(_map._reader))
	if not _map._child.is_empty():
		await Pointer.inspect(_h,_map._reader,"child-reader",false,Color(_map.profile.colors.ink))
		await _h.press(KEY_TAB)
		await Pointer.inspect(_h,_map._child_buttons.back(),"child-help-back",true,Color(_map.profile.colors.ink))
		await _h.map_mouse_button(_map._child_buttons.back(),MOUSE_BUTTON_LEFT,1)
	await _move(Vector2(160,80))
