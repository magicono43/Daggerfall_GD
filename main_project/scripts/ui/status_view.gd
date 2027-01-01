extends Control
## Two read-only message surfaces. The first stays behind the health message.
const TARGETS := ["summary","conditions","proceed","dismiss"]
var shell: RefCounted
var layer := ""
var scope := ""
var stage := 0
var model := {}
var _canvas: Control
var _scroll: ScrollContainer
var _panels: Array[Control] = []
var _down := {}
var _size := Vector2.ZERO
var _scale := -1.0
func bind(game_shell: RefCounted) -> void: shell = game_shell
func capabilities() -> Dictionary: return {"contract":"status-view-v1","targets":TARGETS}
func _ready() -> void:
	name = "StatusInfo"; z_index = 21; mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); hide()
	shell.core.retiring.connect(retire)
func active() -> bool: return not layer.is_empty() and shell.windows.top().get("id") == layer

func _window_changed() -> void:
	# Replacement can reuse our token. Covering the layer keeps the snapshot.
	for current: Dictionary in shell.windows.layers():
		if current.id == layer and current.window == "status-info": return
	_clear()

func _resume_input() -> void:
	_down.clear()
	# A trigger held across opening can report more motion without a new press.
	for held: Dictionary in shell.action_input.physical_down():
		_down["%s:%d" % [held.kind,held.code]] = true

func open() -> Dictionary:
	if not layer.is_empty() or not shell.windows.top().is_empty(): return {"ok":false,"kind":"busy"}
	var state: Dictionary = shell.core.snapshot()
	if not state.ready or shell.core.busy() or not shell.core.gates.gameplay_input() or shell.host.controller.providers.creation_art == null: return {"ok":false,"kind":"unavailable"}
	# Suspend before reading so a default paused chain has one coherent snapshot.
	var opened: Dictionary = shell.windows.open("status-info",state.session,{"required_choice":true},true)
	if opened.kind != "applied": return {"ok":false,"kind":opened.kind}
	var read: Dictionary = shell.core.status_info.query(shell.host.controller.providers.presentation.locale)
	if not read.ok: shell.windows.close(opened.id,true); return read
	layer = opened.id; scope = state.session; model = read; stage = 1; _size = Vector2.ZERO; _scale = -1.0
	shell.windows.changed.connect(_window_changed)
	_resume_input()
	_canvas = Control.new(); _canvas.size = Vector2(320,200); _canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; add_child(_canvas)
	var capture := ColorRect.new(); capture.color = Color.TRANSPARENT; capture.position = Vector2(-5000,-5000); capture.size = Vector2(10000,10000); _canvas.add_child(capture)
	show(); message(model.summary,"summary"); refresh()
	return {"ok":true}
func close() -> void:
	if layer.is_empty(): return
	if shell.windows.top().get("id") != layer: return
	if shell.windows.close(layer,true).kind == "applied":
		shell.action_input.native_handoff()
		shell.schedule_render()
func back() -> void: proceed()
func proceed() -> void:
	if not active() or shell.core.busy(): return
	if stage == 1:
		stage = 2; message(model.health,"conditions")
	else: close()
func _clear() -> void:
	if shell.windows.changed.is_connected(_window_changed): shell.windows.changed.disconnect(_window_changed)
	layer = ""; scope = ""; stage = 0; model.clear(); _down.clear(); _panels.clear(); hide()
	if is_instance_valid(_canvas): _canvas.hide(); _canvas.queue_free()
	_canvas = null; _scroll = null
func retire(session: String) -> void:
	if session == scope: _clear()
func refresh() -> void:
	if layer.is_empty(): return
	var area := get_viewport_rect().size
	var scale_: float = shell.host.controller.providers.view_composition.effective_ui_scale()
	if area == _size and scale_ == _scale: return
	_size = area; _scale = scale_
	var fit := minf(area.x/320.0,area.y/240.0)
	var factor := minf(fit*scale_,minf(area.x/284.0,area.y/144.0))
	_canvas.scale = Vector2(factor,factor*1.2); _canvas.position = (area-Vector2(320,240)*factor)/2
func _process(_delta: float) -> void:
	if layer.is_empty(): return
	var state: Dictionary = shell.core.snapshot()
	if scope != state.session or not state.ready or model.get("content") != shell.core.actors.definitions.content_ticket():
		if active(): close()
		else: retire(scope)
		return
	var reveal: bool = active() and shell.quit_phase.is_empty() and not shell.core.busy()
	if reveal and not visible:
		_resume_input()
		show()
		_scroll.grab_focus()
	elif not reveal: hide()
	if visible: refresh()
func message(text: String, id: String) -> void:
	var parts := parchment(_canvas,shell.host.controller.providers,text,id)
	_panels.append(parts.panel)
	_scroll = parts.scroll

static func parchment(canvas: Control, providers: RefCounted, text: String, id: String) -> Dictionary:
	var art: RefCounted = providers.creation_art
	var label := Label.new()
	# Wrapping must precede text: an unwrapped cached minimum can force a long
	# condition into one clipped line instead of the bounded scrolling surface.
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text = text; label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var font: Font = art.popup_font(ThemeDB.fallback_font)
	for i in text.length():
		if text.unicode_at(i) not in [10,13,32] and not font.has_char(text.unicode_at(i)):
			var localized: Dictionary = providers.presentation.literal(text,"small-ui")
			label.text = localized.text; font = localized.font; break
	label.add_theme_font_override("font",font); label.add_theme_font_size_override("font_size",7)
	label.add_theme_color_override("font_color",Color("f3ef2c")); label.add_theme_color_override("font_shadow_color",Color("5d4d0c"))
	label.add_theme_constant_override("shadow_offset_x",1); label.add_theme_constant_override("shadow_offset_y",1); label.add_theme_constant_override("line_spacing",0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var width := clampf(font.get_multiline_string_size(label.text,HORIZONTAL_ALIGNMENT_CENTER,-1,7).x+28,132,284)
	var panel := Panel.new(); panel.name = id; panel.size = Vector2(width,36)
	var parchment: StyleBox = art.parchment_style()
	if parchment != null: panel.add_theme_stylebox_override("panel",parchment)
	canvas.add_child(panel)
	var scroll := ScrollContainer.new(); scroll.position = Vector2(14,14); scroll.size = Vector2(width-28,8)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; scroll.follow_focus = true; scroll.focus_mode = Control.FOCUS_ALL
	scroll.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	panel.add_child(scroll); scroll.add_child(label); label.size_flags_horizontal = Control.SIZE_EXPAND_FILL; label.size = Vector2(width-28,8)
	var height := float(label.get_line_count())*font.get_height(7)
	panel.size.y = clampf(height+28,36,120); panel.position = (Vector2(320,200)-panel.size)/2
	scroll.size.y = panel.size.y-28
	scroll.call_deferred("grab_focus")
	return {"panel":panel,"scroll":scroll}
func route(event: InputEvent) -> bool:
	if not active() or not shell.quit_phase.is_empty() or shell.core.busy(): return false
	var value: Dictionary = shell.action_input.physical_binding(event)
	if value.is_empty(): return false
	var identity := "%s:%d" % [value.kind,value.code]
	if not value.pressed: _down.erase(identity); return false
	if value.echo or _down.has(identity): return true
	# Wheel/keyboard navigation can read long localized text without advancing.
	var wheel: bool = value.kind == "mouse" and value.code in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_LEFT,MOUSE_BUTTON_WHEEL_RIGHT]
	if wheel and value.action != "status" and value.code in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and is_instance_valid(_scroll) and _scroll.get_global_rect().has_point(event.position):
		# This modal owns its wheel input, independent of the gameplay cursor's
		# hover/focus routing. Scroll in local UI units, never advance the chain.
		var step := maxi(1,roundi(_scroll.get_v_scroll_bar().page/4.0))
		_scroll.scroll_vertical += step if value.code == MOUSE_BUTTON_WHEEL_DOWN else -step
		return true
	if value.kind == "mouse" and value.code not in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_MIDDLE] and value.action != "status": return false
	if value.action != "status" and value.kind == "key" and value.code in [KEY_SHIFT,KEY_CTRL,KEY_ALT,KEY_META,KEY_CAPSLOCK,KEY_TAB,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_PAGEUP,KEY_PAGEDOWN,KEY_HOME,KEY_END]: return false
	if value.kind in ["button","trigger"] and value.action != "status" and shell.host.controller.controls.resolve_ui(value.kind,value.code) not in ["ui_confirm","ui_back"]: return false
	if not wheel: _down[identity] = true
	proceed(); return true
