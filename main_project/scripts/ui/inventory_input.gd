extends Node
## Screen-local focus modality. Does not change InputMap or gameplay ownership.
var _view: WeakRef
func bind(view: RefCounted) -> void:
	_view = weakref(view)
func _input(event: InputEvent) -> void:
	var view: RefCounted = _view.get_ref() if _view != null else null
	if view == null or view.shell == null or view.context.is_empty(): return
	if is_instance_valid(view.shell.lantern_picker) and view.shell.lantern_picker.active(): return
	if view.shell.windows.top().get("window") not in ["inventory","inventory-quantity"]: return
	if view.trading and view.active() and not view.trade_panel.is_empty():
		if event is InputEventKey and event.pressed and event.keycode in [KEY_PAGEUP,KEY_PAGEDOWN]:
			var scroll: ScrollContainer = view._pane_nodes.get("review-scroll")
			if is_instance_valid(scroll): scroll.scroll_vertical += (1 if event.keycode==KEY_PAGEDOWN else -1)*100
			get_viewport().set_input_as_handled()
		return
	if view.trading and view.active() and view.feedback.is_empty() and event is InputEventKey and event.keycode in [KEY_B,KEY_L]:
		var key: int = KEY_B if view.shell.core.world.trade.direction()=="buy" else KEY_L
		if event.keycode==key and not event.echo:
			if event.pressed:
				view.trade_key = key
				view.click()
			elif view.trade_key==key:
				view.trade_key = 0
				view.trade_review()
		get_viewport().set_input_as_handled()
		return
	if view.trading and view.active() and view.feedback.is_empty() and event is InputEventKey and event.pressed and not event.echo:
		var key: String = {KEY_S:"mode-select",KEY_I:"mode-info",KEY_C:"clear",KEY_X:"exit"}.get(event.keycode,"")
		if key!="" and view.buttons.has(key):
			view.buttons[key].pressed.emit()
			get_viewport().set_input_as_handled()
			return
	if event is InputEventMouseButton and event.pressed and not view.feedback.is_empty():
		var dismiss: Button = view.buttons.get("notice/dismiss")
		if is_instance_valid(dismiss) and Time.get_ticks_usec() < dismiss.get_meta("accept_pointer_after",0):
			get_viewport().set_input_as_handled()
			return
	if not view.feedback.is_empty() and view.active():
		var scroll: ScrollContainer = view._pane_nodes.get("notice-scroll")
		if is_instance_valid(scroll) and _scroll_notice(view,scroll,event):
			get_viewport().set_input_as_handled()
			return
	# LineEdit consumes ui_cancel before the shell's unhandled recovery route.
	# Give the active quantity modal its Back action before GUI text handling.
	if view.shell.windows.top().get("window") == "inventory-quantity" and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		view.cancel_quantity(); get_viewport().set_input_as_handled(); return
	# Stock classic quantity stays reachable without adding non-classic buttons.
	# Explicit configured Confirm/Back bindings take precedence over spare X.
	var quantity_key: bool = event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_MENU or (event.keycode == KEY_F10 and event.shift_pressed))
	var quantity_pad: bool = event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_X and view.shell.host.controller.controls.resolve_ui("button",event.button_index).is_empty()
	if view._classic and view.active() and view.feedback.is_empty() and (quantity_key or quantity_pad):
		view.set_navigation(true); view.click(); view.open_quantity(view.selection)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed: view.set_navigation(false)
	elif event is InputEventMouseMotion and event.relative.length_squared() > 0: view.set_navigation(false)
	# Editing/confirming a mouse-opened amount is still mouse modality. Tab is
	# an explicit navigation change; prompts opened by keyboard/pad retain theirs.
	elif event is InputEventKey and event.pressed and event.keycode in [KEY_TAB,KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_HOME,KEY_END,KEY_PAGEUP,KEY_PAGEDOWN,KEY_ENTER,KEY_SPACE] and (view.shell.windows.top().get("window") != "inventory-quantity" or event.keycode == KEY_TAB): view.set_navigation(true)

# Leave clicks to the dismiss button and native thumb. Keep navigation
# inside the notice even at the ends of its range or when all text fits.
func _scroll_notice(view: RefCounted, scroll: ScrollContainer, event: InputEvent) -> bool:
	var page := maxi(1,int(scroll.size.y))
	var step := maxi(1,page/4)
	var delta := 0
	if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		if event.pressed: delta = step if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -step
	elif event is InputEventKey:
		match event.keycode:
			KEY_UP: delta = -step
			KEY_DOWN: delta = step
			KEY_PAGEUP: delta = -page
			KEY_PAGEDOWN: delta = page
			KEY_HOME: delta = -scroll.scroll_vertical
			KEY_END: delta = int(scroll.get_v_scroll_bar().max_value)
			KEY_TAB,KEY_LEFT,KEY_RIGHT: delta = 0
			_: return false
		if not event.pressed: return true
		view.set_navigation(true)
	elif event is InputEventJoypadButton and event.button_index in [JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN]:
		if not view.shell.host.controller.controls.resolve_ui("button",event.button_index).is_empty(): return false
		if view.shell.action_input.physical_binding(event).is_empty(): return true
		if not event.pressed: return true
		delta = step if event.button_index == JOY_BUTTON_DPAD_DOWN else -step
		view.set_navigation(true)
	else: return false
	scroll.scroll_vertical += delta
	return true
