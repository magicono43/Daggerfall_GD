extends RefCounted
## Suppress the opening edge and require a matching release for Back.
const HOLD := ["left","right","forward","backward","rotate_left","rotate_right","zoom_in","zoom_out"]
const PAD := {JOY_BUTTON_DPAD_LEFT:"left",JOY_BUTTON_DPAD_RIGHT:"right",JOY_BUTTON_DPAD_UP:"forward",JOY_BUTTON_DPAD_DOWN:"backward",JOY_BUTTON_LEFT_SHOULDER:"zoom_out",JOY_BUTTON_RIGHT_SHOULDER:"zoom_in",JOY_BUTTON_Y:"inspect"}
var view: Control
var down := {}
var held := {}
var closing := ""

func _init(value: Control) -> void:
	view = value

func arm() -> void:
	reset()
	for item: Dictionary in view.shell.action_input.physical_down(): down["%s:%d"%[item.kind,item.code]] = true

func reset() -> void:
	down.clear()
	held.clear()
	closing = ""

func advance(delta: float) -> void:
	for id: String in held.values(): view.command(id,delta)

func _step(focused: Control, direction: int) -> void:
	var order := []
	if not view.dialog.layer.is_empty(): order = view.dialog.entries
	else:
		order.append(view.surface)
		for button: Button in view.buttons.values():
			if button.visible and not button.disabled: order.append(button)
	if not order.is_empty(): order[posmod(order.find(focused)+direction,order.size())].grab_focus()

func route(event: InputEvent) -> bool:
	view.navigation.pointer(event)
	var pad := event is InputEventJoypadButton or event is InputEventJoypadMotion
	var phy: Dictionary = view.shell.action_input.physical_binding(event)
	if phy.is_empty(): return pad
	var identity := "%s:%d"%[phy.kind,phy.code]
	if not phy.pressed:
		down.erase(identity)
		held.erase(identity)
		if closing==identity:
			closing = ""
			if is_instance_valid(view.dialog.trip): view.click()
			view.back()
			return true
		return false
	var focused := view.get_viewport().gui_get_focus_owner()
	var child: bool = not view.dialog.layer.is_empty()
	var key: int = event.physical_keycode if event is InputEventKey else 0
	if child and focused!=null and focused==view.dialog.editor and event is InputEventKey:
		# GUI focus can outlive native focus. Windows needs a focused window
		# for the global query, but the LineEdit may still hold a preedit.
		if view.dialog.editor.has_ime_text(): return false
		if view.get_window().has_focus() and DisplayServer.has_feature(DisplayServer.FEATURE_IME) and not DisplayServer.ime_get_text().is_empty(): return false
		if key==KEY_ESCAPE:
			if not event.echo:
				view.navigation.use_navigation(true)
				view.back()
			return true
		if key in [KEY_ENTER,KEY_KP_ENTER] and not event.echo: view.navigation.use_navigation(true)
		if key!=KEY_TAB: return false
	if phy.echo or down.has(identity): return phy.kind!="mouse"
	if phy.kind!="mouse": down[identity] = true
	if child and key!=0 and is_instance_valid(view.dialog.trip):
		if not closing.is_empty(): return true
		var id: String = view.dialog.trip.shortcut(key)
		if id=="exit": closing = identity
		if not id.is_empty():
			if view.active(): view.navigation.use_navigation(true)
			return true
	var action: String = phy.action
	if pad:
		var ui: String = view.shell.host.controller.controls.resolve_ui(phy.kind,phy.code)
		if not ui.is_empty(): action = ui
	if action=="ui_back" or action==("automap" if view.local else "travel") or key==KEY_ESCAPE:
		if phy.kind!="mouse": view.navigation.use_navigation(true)
		if phy.kind=="mouse" and phy.code in [4,5,6,7]: view.back()
		else: closing = identity
		return true
	if phy.kind=="mouse": return false
	var code: int = event.button_index if event is InputEventJoypadButton else -1
	if child and view.dialog.kind=="confirm" and key in [KEY_Y,KEY_N]:
		view.navigation.use_navigation(true)
		view.dialog.entries[0 if key==KEY_Y else 1].pressed.emit()
		return true
	if child and view.dialog.picker!=null and key in [KEY_UP,KEY_DOWN,KEY_HOME,KEY_END,KEY_PAGEUP,KEY_PAGEDOWN]:
		view.navigation.use_navigation(true)
		return false
	if key==KEY_TAB or code==JOY_BUTTON_X or (code in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN] and (child or focused!=view.surface)):
		view.navigation.use_navigation(true)
		if focused is ScrollContainer and code in [JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN]:
			focused.scroll_vertical += -11 if code==JOY_BUTTON_DPAD_UP else 11
		else: _step(focused,-1 if (event is InputEventKey and event.shift_pressed) or code in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_UP] else 1)
		return true
	if key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] or action=="ui_confirm":
		view.navigation.use_navigation(true)
		if focused is Button and not focused.disabled: focused.pressed.emit()
		elif child: view.dialog.submit()
		elif not view.finish_find():
			if focused!=view.surface or key==KEY_SPACE or not view.enter_region(): view.command("inspect")
		return true
	if child:
		if focused is ScrollContainer and key in [KEY_UP,KEY_DOWN]: focused.scroll_vertical += -11 if key==KEY_UP else 11
		return true
	var id: String = PAD.get(code,"")
	if not view.local and code==JOY_BUTTON_RIGHT_STICK: id = "recenter"
	if key!=0:
		for name: String in view.settings.keys:
			if key==int(view.settings.keys[name]): id = name; break
	if not id.is_empty():
		if id=="find" and not view.local and not view.buttons.find.visible: return true
		view.navigation.use_navigation(true)
		if id in HOLD: held[identity] = id
		if id in ["world","find","list","town"]: view.click()
		view.command(id)
	return true
