extends "res://scripts/session/session_prompt.gd"
## RDB text and riddles share the session's required-choice and IME owner.
## The world stays visible. The sender alone resolves an accepted reply.
const Message = preload("res://scripts/ui/status_view.gd")
var _shell: WeakRef
var _pressed := ""
var _scroll: ScrollContainer

func open(shell: RefCounted, ticket: Dictionary, callback: Callable) -> void:
	_shell = weakref(shell)
	windows = shell.windows
	bound_context = windows.context_generation
	layer = ticket.duplicate(true)
	resolve = callback
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	size = Vector2(320,200)
	var canvas := Control.new()
	canvas.custom_minimum_size = size
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(canvas)
	var parts := Message.parchment(canvas,shell.host.controller.providers,layer.data.text,"DungeonText")
	_scroll = parts.scroll
	if layer.data.kind == "text": _question(parts.panel)
	_process(0)

func _question(panel: Panel) -> void:
	panel.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	var width := clampf(ceilf(maxf(panel.size.x,152)/22)*22,44,308)
	var height := ceilf((panel.size.y+12)/22)*22
	panel.size = Vector2(width,height)
	panel.position = Vector2((320-width)*0.5,0)
	_scroll.position = Vector2(0,2)
	_scroll.size.x = width
	heading = _scroll.get_child(0)
	var mark := Label.new()
	mark.text = " > "
	mark.position = Vector2(0,_scroll.position.y+_scroll.size.y+12)
	panel.add_child(mark)
	field = LineEdit.new()
	for control: Control in [mark,field]:
		control.add_theme_font_override("font",heading.get_theme_font("font"))
		control.add_theme_font_size_override("font_size",7)
		control.add_theme_color_override("font_color",heading.get_theme_color("font_color"))
		control.add_theme_color_override("font_shadow_color",heading.get_theme_color("font_shadow_color"))
		control.add_theme_constant_override("shadow_offset_x",1)
		control.add_theme_constant_override("shadow_offset_y",1)
	for style: String in ["normal","focus","read_only"]: field.add_theme_stylebox_override(style,StyleBoxEmpty.new())
	field.max_length = 20
	field.caret_blink = true
	field.text = layer.data.get("draft","")
	field.position = mark.position+Vector2(mark.get_combined_minimum_size().x,0)
	field.size = Vector2(width-field.position.x,8)
	panel.add_child(field)
	field.text_changed.connect(func(value: String): windows.update_data(layer.id,{"draft":value}))
	field.focus_entered.connect(func(): windows.remember_focus(layer.id,"input"))
	field.text_submitted.connect(func(_value: String): submit("submit"))
	call_deferred("focus_current",field)

func _process(delta: float) -> void:
	super(delta)
	var area := get_viewport_rect().size
	var preference: float = _shell.get_ref().host.controller.providers.view_composition.effective_ui_scale()
	var factor := minf(minf(area.x/320,area.y/240)*preference,minf(area.x/308,area.y/176))
	scale = Vector2(factor,1.2*factor)
	position = (area-Vector2(320,240)*factor)*0.5

func route(event: InputEvent) -> bool:
	var shell: RefCounted = _shell.get_ref()
	if not visible or not shell.quit_phase.is_empty() or windows.top().get("id") != layer.id: return false
	var value: Dictionary = shell.action_input.physical_binding(event)
	if value.is_empty(): return false
	if value.kind == "mouse" and value.code in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		if value.pressed: _scroll.scroll_vertical += -16 if value.code == MOUSE_BUTTON_WHEEL_UP else 16
		return true
	if field != null: return false
	var mouse: bool = value.kind == "mouse" and value.code in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_MIDDLE]
	var confirm: bool = value.kind == "key" and value.code in [KEY_ENTER,KEY_KP_ENTER]
	if value.kind in ["button","trigger"]: confirm = shell.host.controller.controls.resolve_ui(value.kind,value.code) == "ui_confirm"
	if not mouse and not confirm: return false
	var code := "%s/%s"%[value.kind,value.code]
	if value.pressed: _pressed = code
	elif _pressed == code:
		_pressed = ""
		submit("ok")
	return true
