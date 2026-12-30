extends RefCounted
## One opening's frame, active hotkeys and hover state. The parent owns camera
## commands and releases all input holds on child entry, suspension or close.
const Profile = preload("res://scripts/data/automap_profile.gd")
const Binding = preload("res://scripts/input/binding_configuration.gd")
const CONTINUOUS = [
	"forward","backward","left","right","rotate_left","rotate_right","up","down",
	"slice_up","slice_down","tilt_up","tilt_down","zoom_in","zoom_out","fov_up","fov_down",
]
const SECONDARY = {
	"pivot_forward":"forward", "pivot_backward":"backward", "pivot_left":"left",
	"pivot_right":"right", "turn_left":"rotate_left", "turn_right":"rotate_right",
	"pivot_reset":"grid",
}
# AMAP00I0 selectors remain fixed when a mod moves the effective hit regions.
# The Exit artwork extends eleven columns farther than the DFU click target.
const STOCK = {
	"grid":Rect2(78,171,27,19), "forward":Rect2(105,171,21,19),
	"backward":Rect2(126,171,21,19), "left":Rect2(149,171,21,19),
	"right":Rect2(170,171,21,19), "rotate_left":Rect2(193,171,21,19),
	"rotate_right":Rect2(214,171,21,19), "up":Rect2(237,171,21,19),
	"down":Rect2(258,171,21,19), "exit":Rect2(281,171,28,19),
}
const EXIT_ART = Rect2(281,171,39,19)
const DIRECTIONS = {
	JOY_BUTTON_DPAD_UP:"forward", JOY_BUTTON_DPAD_DOWN:"backward",
	JOY_BUTTON_DPAD_LEFT:"left", JOY_BUTTON_DPAD_RIGHT:"right",
}

var _view: Control
var _shortcuts := {}
var _names := {}
var _pad := {} # Actual physical identity -> default gesture for this opening.
var _extra_help := ""
var _grid_flat: Texture2D
var _grid_3d: Texture2D
var _switched := false
var _hover := ""
var _elapsed := 0.0
var _tip: ColorRect

func build(view: Control, frame: Texture2D, grid: Texture2D, compass: Texture2D, strip: Texture2D) -> void:
	_view = view
	_bind_keys()
	# Erase moved stock controls before drawing any of their replacements.
	for id: String in STOCK:
		if _rect(id) == STOCK[id]: continue
		var old: Rect2 = EXIT_ART if id == "exit" else STOCK[id]
		var stone := Rect2(old.position.x,192,old.size.x,8)
		_picture(_region(frame,stone),old)
	for id: String in STOCK:
		if id == "grid" or _rect(id) == STOCK[id]: continue
		_picture(_region(frame,EXIT_ART if id == "exit" else STOCK[id]),_rect(id))
	# DFU Setup leaves the square AMAP00 grid visible on fresh 3D entry.
	# ActionChangeAutomapGridMode selects AMAP01 only on a return from top.
	_grid_flat = _region(frame,STOCK.grid)
	_grid_3d = grid
	_switched = view._visit_camera.get("switched",false)
	view._grid = _picture(_grid_flat,_rect("grid"))
	var box := preload("res://scripts/ui/automap_compass.gd").new()
	var area := _rect("compass")
	box.frame = compass
	box.strip = strip
	box.position = area.position
	box.size = area.size
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view._compass = box
	view._canvas.add_child(box)
	if view.profile.labels.exit != "Exit":
		_exit_caption(EXIT_ART if _rect("exit") == STOCK.exit else _rect("exit"))
	var extras: Array = view.profile.get("optional_controls",Profile.OPTIONAL_CONTROLS)
	for id: String in Profile.CONTROLS:
		if id not in Profile.OPTIONAL_CONTROLS or id in extras:
			_button(id)
	refresh()

func clear() -> void:
	_view = null
	_grid_flat = null
	_grid_3d = null
	_tip = null
	_shortcuts.clear()
	_names.clear()
	_pad.clear()
	_extra_help = ""

func _rect(id: String) -> Rect2:
	var r: Array = _view.profile.controls[id]
	return Rect2(r[0],r[1],r[2],r[3])

func _region(frame: Texture2D, logical: Rect2) -> AtlasTexture:
	var ratio := frame.get_size()/Vector2(320,200)
	var atlas := AtlasTexture.new()
	atlas.atlas = frame
	atlas.region = Rect2(logical.position*ratio,logical.size*ratio)
	return atlas

func _picture(texture: Texture2D, area: Rect2) -> TextureRect:
	var node := TextureRect.new()
	node.texture = texture
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.position = area.position
	node.size = area.size
	_view._canvas.add_child(node)
	return node

func _exit_caption(area: Rect2) -> void:
	var cover := ColorRect.new()
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.color = Color(_view.profile.colors.background)
	var inset := Vector2(3,3)*area.size/EXIT_ART.size
	cover.position = area.position+inset
	cover.size = area.size-inset*2
	cover.clip_contents = true
	_view._canvas.add_child(cover)
	var caption: Label = _view.ink(cover,_view.profile.labels.exit,Rect2(Vector2.ZERO,cover.size))
	caption.name = "MapExitCaption"
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS

func _button(id: String) -> void:
	var area := _rect(id)
	var button := Button.new()
	button.name = "Map_"+id
	button.clip_text = true
	button.clip_contents = true
	button.button_mask = 0 # Handle down, up, right button and wheel together.
	button.set_meta("accessible_label",_view.profile.labels[id])
	if id in Profile.OPTIONAL_CONTROLS:
		button.text = _view.profile.labels[id]
	_view.style(button,id not in Profile.OPTIONAL_CONTROLS)
	button.position = area.position
	button.gui_input.connect(_input.bind(id))
	button.mouse_entered.connect(_set_hover.bind(id))
	button.mouse_exited.connect(_set_hover.bind(""))
	button.pressed.connect(_activate.bind(id))
	_view._canvas.add_child(button)
	# Inherited theme metrics are resolved when the control enters the tree.
	button.size = area.size
	_view.buttons[id] = button

func refresh() -> void:
	if _view.top_view: _switched = true
	var icon := _grid_flat if _view.top_view or not _switched else _grid_3d
	if _view._grid.texture != icon: _view._grid.texture = icon
	_view._compass.set_camera_yaw(_view.yaw)
	if _view.buttons.has("mode"):
		var caption: String = _view.profile.mode_labels[_view.MODES[_view.mode]]
		var button: Button = _view.buttons.mode
		if caption != button.get_meta("mode_label",""):
			button.set_meta("mode_label",caption)
			button.text = caption
			_view.style(button)
			button.size = _rect("mode").size
			button.set_meta("accessible_label",caption)

func _current() -> bool:
	return is_instance_valid(_view) and _view._controls == self and _view.active() and _view._child.is_empty() and _view.visible

func _click() -> void:
	var art: RefCounted = _view.shell.host.controller.providers.creation_art
	if art != null: art.play_dialog_click(_view.shell.host)

func _activate(id: String) -> void:
	if not _current(): return
	_click()
	_view.command(id,false,minf(_view.get_process_delta_time(),0.05))

func _dispatch(id: String, alternate: bool, identity: String) -> void:
	if id in CONTINUOUS:
		_view._held[identity] = {"id":id,"alternate":alternate}
	else:
		_view.command(id,alternate)

func _input(event: InputEvent, id: String) -> void:
	if not _current(): return
	if event is InputEventMouseMotion:
		_set_hover(id)
		return
	if not event is InputEventMouseButton: return
	_view.buttons[id].accept_event()
	_set_hover(id)
	if not event.pressed or _view._drag != 0: return
	var key: int = event.button_index
	if key in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		if id == "grid" and not _view.top_view:
			_view.command("fov_up" if key == MOUSE_BUTTON_WHEEL_UP else "fov_down",false,minf(_view.get_process_delta_time(),0.05))
		return
	if key == MOUSE_BUTTON_MIDDLE:
		# Keep mouse-only access to extras off the stock frame.
		match id:
			"grid": _view.command("mode")
			"compass": _view.help_popup()
			"exit": _view.archive()
		return
	if key not in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]: return
	if key == MOUSE_BUTTON_RIGHT and id not in CONTINUOUS and id not in ["grid","compass"]: return
	var identity := "mouse:"+str(key)
	if _view._held.has(identity): return
	_view.buttons[id].grab_focus()
	_click()
	_dispatch(id,key == MOUSE_BUTTON_RIGHT,identity)

func cancel_hover() -> void:
	_set_hover("")

func _set_hover(id: String) -> void:
	_hover = id
	_elapsed = 0.0
	if is_instance_valid(_tip):
		_tip.queue_free()
		_tip = null

func tick(delta: float) -> void:
	if _hover.is_empty(): return
	if not _view._child.is_empty() or _view._drag != 0:
		_set_hover("")
		return
	if is_instance_valid(_tip): return
	if _hover == "exit" and _view.profile.labels.exit == "Exit": return
	if _view._held.has("mouse:1") or _view._held.has("mouse:2"): return
	_elapsed += delta
	if _elapsed < _view.profile.tooltip.delay_s: return
	_show_tip(_hover)

func _show_tip(id: String) -> void:
	# The DFU window overrides the general tooltip delay. Use its default
	# FONT0003, unshadowed text colors and two-pixel margins at canvas scale.
	var tip := ColorRect.new()
	tip.name = "MapTooltip"
	tip.color = Color(_view.profile.tooltip.background)
	tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip.clip_contents = true
	_view._canvas.add_child(tip)
	var text := help_text(id)
	if id in Profile.OPTIONAL_CONTROLS or id == "exit":
		text = str(_view.buttons[id].get_meta("accessible_label"))+"\n"+text
	var label: Label = _view.ink(tip,text,Rect2(2,2,316,196),true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.add_theme_color_override("font_color",Color(_view.profile.tooltip.ink))
	label.add_theme_color_override("font_shadow_color",Color.TRANSPARENT)
	label.add_theme_constant_override("line_spacing",0)
	var font := label.get_theme_font("font")
	var pixels := label.get_theme_font_size("font_size")
	var width := ceilf(font.get_multiline_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x)
	label.size.x = clampf(width,1,316)
	var height := label.get_line_height()
	label.max_lines_visible = maxi(1,floori(196.0/height))
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tip.size = Vector2(label.size.x+4,mini(label.max_lines_visible,label.get_line_count())*height+3)
	var mouse: Vector2 = _view._canvas.get_local_mouse_position()
	tip.position = (mouse+Vector2(0,4)).floor().clamp(Vector2.ZERO,Vector2(320,200)-tip.size)
	_tip = tip

# Keep all physical-key interpretation per opening. Rebinding Automap can
# consume a whole family of chords, so move those shortcuts together.
func _bind_keys() -> void:
	var blocked := {}
	var close_keys := PackedStringArray()
	var actions: Dictionary = _view.shell.host.controller.controls.effective().actions
	_bind_controller(actions)
	for slot: Dictionary in actions.automap.keyboard:
		if slot.is_empty(): continue
		close_keys.append(Binding.label(slot))
		if slot.kind == "key": blocked[slot.code] = true
	_names.automap = "Escape" if close_keys.is_empty() else " / ".join(close_keys)
	var pending: Array[String] = []
	for id: String in _view.profile.keys:
		var key := int(_view.profile.keys[id])
		if blocked.has(key & KEY_CODE_MASK): pending.append(id)
		else: _shortcuts[key] = id
	for id: String in pending:
		# DFU uses Home. Keep remapped Home or a second conflict reachable.
		var mods := int(_view.profile.keys[id]) & Profile.MODIFIERS
		for code: int in [KEY_HOME,KEY_END,KEY_INSERT,KEY_DELETE]+range(KEY_F1,KEY_F12+1)+range(KEY_A,KEY_Z+1):
			if blocked.has(code) or _shortcuts.has(mods | code): continue
			_shortcuts[mods | code] = id
			break
	# When the close action takes a navigation key, retain both focus
	# traversal and activation through free keys listed in Help.
	for code: int in [KEY_TAB,KEY_KP_ENTER]:
		if not blocked.has(code): continue
		for free: int in [KEY_HOME,KEY_END,KEY_INSERT,KEY_DELETE]+range(KEY_F1,KEY_F12+1)+range(KEY_A,KEY_Z+1):
			if blocked.has(free) or _shortcuts.has(free) or _shortcuts.has(free | KEY_MASK_SHIFT): continue
			_shortcuts[free] = "_step" if code == KEY_TAB else "_activate"
			if code == KEY_KP_ENTER: _shortcuts[free | KEY_MASK_SHIFT] = "_secondary"
			_extra_help += _key_name(code)+" -> "+_key_name(free)+"\n"
			break
	for key: int in _shortcuts: _names[_shortcuts[key]] = _key_name(key)
	for id: String in Profile.SHORTCUTS:
		if not _names.has(id):
			_names[id] = "Shift-"+_names[SECONDARY[id]] if SECONDARY.has(id) else "-"
	for id: String in _view.profile.mode_labels:
		_names["mode_"+id] = _view.profile.mode_labels[id]

func _key_name(key: int) -> String:
	const NAMES = {
		KEY_LEFT:"LeftArrow",KEY_RIGHT:"RightArrow",KEY_UP:"UpArrow",KEY_DOWN:"DownArrow",
		KEY_PAGEUP:"PageUp",KEY_PAGEDOWN:"PageDown",KEY_ENTER:"Return",
		KEY_KP_ADD:"KeypadPlus",KEY_KP_SUBTRACT:"KeypadMinus",
		KEY_KP_MULTIPLY:"KeypadMultiply",KEY_KP_DIVIDE:"KeypadDivide",
	}
	var code := key & KEY_CODE_MASK
	var name := ""
	if key & KEY_MASK_CTRL: name += "Ctrl-"
	if key & KEY_MASK_ALT: name += "Alt-"
	if key & KEY_MASK_SHIFT: name += "Shift-"
	if NAMES.has(code): return name+NAMES[code]
	return name+Binding.label({"kind":"key","code":code})

func binding_text(id: String) -> String:
	return _names.get(id,"")

func help_text(id: String) -> String:
	return _view.profile.help[id].format(_names).replace("\r","\n")

func key_input(event: InputEventKey, identity: String) -> bool:
	var code := event.physical_keycode
	var key := code | (event.get_modifiers_mask() & Profile.MODIFIERS)
	var legacy: bool = not _view.profile.keys.has("focus")
	var fallback: String = _shortcuts.get(key,"")
	if key == (KEY_TAB | KEY_MASK_SHIFT) or (legacy and key == KEY_TAB) or fallback == "_step":
		_view._frame.use_navigation(true)
		_step_focus(-1 if event.shift_pressed else 1)
		return true
	if code == KEY_KP_ENTER or (legacy and code in [KEY_ENTER,KEY_SPACE]) or fallback in ["_activate","_secondary"]:
		_view._frame.use_navigation(true)
		var focused: Control = _view.get_viewport().gui_get_focus_owner()
		if focused in _view.buttons.values():
			_click()
			_dispatch(_view.buttons.find_key(focused),event.shift_pressed,identity)
		else:
			_view.inspect()
		return true
	if event.meta_pressed: return false
	var id: String = _shortcuts.get(code if legacy else key,"")
	if id.is_empty(): return false
	_view._frame.use_navigation(true)
	var alternate: bool = SECONDARY.has(id) or (legacy and event.shift_pressed)
	_dispatch(SECONDARY.get(id,"compass" if id == "focus" else id),alternate,identity)
	return true

func _step_focus(step: int) -> void:
	var ordered: Array = [_view._map]+_view.buttons.values()
	var index := ordered.find(_view.get_viewport().gui_get_focus_owner())
	ordered[posmod(index+step,ordered.size())].grab_focus()

func additional_help() -> String:
	return _extra_help

func _bind_controller(actions: Dictionary) -> void:
	# UI Confirm, Back and the remapped map action have first refusal.
	# Prefer the button they vacated for a displaced map gesture.
	var reserved := {}
	for action in ["ui_confirm","ui_back","automap"]:
		for slot: Dictionary in actions[action].controller:
			if not slot.is_empty(): reserved["%s:%d" % [slot.kind,slot.code]] = true
	var gestures := {}
	for button: int in DIRECTIONS.keys()+[JOY_BUTTON_X,JOY_BUTTON_Y,JOY_BUTTON_LEFT_STICK,JOY_BUTTON_RIGHT_STICK,JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
		gestures["button:"+str(button)] = button
	gestures["trigger:"+str(JOY_AXIS_TRIGGER_LEFT)] = "zoom_out"
	gestures["trigger:"+str(JOY_AXIS_TRIGGER_RIGHT)] = "zoom_in"
	for source: String in gestures:
		if not reserved.has(source):
			_pad[source] = gestures[source]
			continue
		for free in [JOY_BUTTON_A,JOY_BUTTON_B,JOY_BUTTON_BACK,JOY_BUTTON_MISC1,JOY_BUTTON_PADDLE1,JOY_BUTTON_PADDLE2]:
			var key := "button:"+str(free)
			if reserved.has(key) or _pad.has(key): continue
			_pad[key] = gestures[source]
			_extra_help += source+" -> "+key+"\n"
			break

func controller_input(_event: InputEvent, identity: String, focused: Control, action: String) -> bool:
	if action == "ui_confirm" or _pad.has(identity): _view._frame.use_navigation(true)
	var at_button: bool = focused != null and focused in _view.buttons.values()
	if action == "ui_confirm":
		if at_button:
			_click()
			_dispatch(_view.buttons.find_key(focused),false,identity)
		else: _view.edit_selection()
		return true
	if not _pad.has(identity): return true
	var gesture: Variant = _pad[identity]
	if gesture is String:
		_dispatch(gesture,false,identity)
		return true
	var code: int = gesture
	match code:
		JOY_BUTTON_X:
			if at_button: _view._map.grab_focus()
			else: _view.buttons.grid.grab_focus()
		JOY_BUTTON_Y: _view.inspect()
		JOY_BUTTON_LEFT_STICK: _view.help_popup()
		JOY_BUTTON_RIGHT_STICK: _view.command("mode")
		JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER:
			if at_button:
				_click()
				_dispatch(_view.buttons.find_key(focused),true,identity)
			else:
				_view.cycle_selection(-1 if code == JOY_BUTTON_LEFT_SHOULDER else 1)
		_:
			if not DIRECTIONS.has(code): return false
			if at_button: _step_focus(-1 if code in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_UP] else 1)
			else: _dispatch(DIRECTIONS[code],false,identity)
	return true
