extends RefCounted
## One presentation, including its child dialogs. Only the focused control
## draws the frame. Focus changes inherit the mode and never select it.
var _navigation := true
var _current: Control

func styled(control: Control) -> void:
	# Capture the resolved style again when a mode caption is restyled.
	var frame := control.get_theme_stylebox("focus")
	var empty := StyleBoxEmpty.new()
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		empty.set_content_margin(side,frame.get_margin(side))
	control.set_meta("navigation_frame",frame)
	control.set_meta("pointer_frame",empty)
	var entered := _entered.bind(control)
	if not control.focus_entered.is_connected(entered):
		control.focus_entered.connect(entered)
	if control.has_focus(): _entered(control)
	else: _apply(control)

func _entered(control: Control) -> void:
	_current = control
	_apply(control)

func _apply(control: Control) -> void:
	var style: StyleBox = control.get_meta("navigation_frame" if _navigation else "pointer_frame")
	if control.get_theme_stylebox("focus") != style:
		control.add_theme_stylebox_override("focus",style)

func use_navigation(value: bool) -> void:
	if value == _navigation: return
	_navigation = value
	if is_instance_valid(_current) and _current.has_focus(): _apply(_current)

func pointer(event: InputEvent) -> void:
	if not _navigation: return
	if (event is InputEventMouseMotion and event.relative != Vector2.ZERO) or (event is InputEventMouseButton and event.pressed):
		use_navigation(false)
