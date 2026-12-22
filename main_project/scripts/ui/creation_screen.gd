extends ColorRect
## DFU's centered ScaleToFit panel. Keep the existing 2x design space for
## the artwork and all hit targets. Canvas stretch handles the final display.
const PAGE := Vector2(640,400)
const Native = preload("res://scripts/ui/creation_native_controls.gd")
const Ink = preload("res://scripts/ui/creation_custom_sheet.gd")
const ClassicPopup = preload("res://scripts/ui/creation_popup.gd")
var page := Control.new()
var menu_button := Button.new()
var menu := ColorRect.new()
var scroll := ScrollContainer.new()
var _paper := Panel.new()
var _rows := VBoxContainer.new()
var _close := Button.new()
var _styles := {}
var _before_menu: Control
var _view: WeakRef
var _empty_focus := StyleBoxEmpty.new()

# Preserve logical focus for Enter, Tab and controller navigation. Only the
# currently focused button can draw its focus style, even on a long list.
func _input(event: InputEvent) -> void:
	var navigation: bool
	if event is InputEventMouseButton and event.pressed or event is InputEventMouseMotion and event.relative != Vector2.ZERO:
		navigation = false
	elif event is InputEventKey and event.pressed and event.keycode in [KEY_TAB,KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_PAGEUP,KEY_PAGEDOWN,KEY_HOME,KEY_END,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_F1]:
		navigation = true
	elif event is InputEventJoypadButton and event.pressed or event is InputEventJoypadMotion and absf(event.axis_value) > 0.5:
		navigation = true
	else: return
	var view: RefCounted = _view.get_ref()
	if view == null or view.navigation_focus == navigation or view._page_frame != self: return
	view.navigation_focus = navigation
	_focus_changed(get_viewport().gui_get_focus_owner())
	menu_button.queue_redraw()

func _focus_changed(control: Control) -> void:
	if not control is Button or not is_ancestor_of(control): return
	var view: RefCounted = _view.get_ref()
	if view == null: return
	if not control.has_meta("creation_focus"):
		control.set_meta("creation_focus",control.get_theme_stylebox("focus"))
	var style: StyleBox = control.get_meta("creation_focus") if view.navigation_focus else _empty_focus
	if control.get_theme_stylebox("focus") != style: control.add_theme_stylebox_override("focus",style)

func mount(view: RefCounted, title: String) -> void:
	_view = weakref(view)
	for state in ["normal","hover","pressed","focus","disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color.TRANSPARENT if state == "focus" else Color("635330") if state == "hover" else Color("3d301c")
		box.border_color = ClassicPopup.TEXT_COLOR if state == "focus" else Color("937544")
		box.set_border_width_all(1)
		box.set_content_margin_all(2)
		_styles[state] = box
	color = Color.BLACK
	clip_contents = true
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	view.shell.host.panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	view.shell.host.panel.add_child(self)
	page.size = PAGE
	page.clip_contents = true
	page.texture_filter = TEXTURE_FILTER_NEAREST
	add_child(page)
	# The page and its focus tree survive size changes, including while
	# typing a name, scrolling a list or playing a questionnaire animation.
	resized.connect(_fit)
	get_viewport().gui_focus_changed.connect(_focus_changed)
	var caption: String = view.translated("action.menu","Menu")
	menu_button.tooltip_text = title+" · "+caption+" (F1)"
	menu_button.set_meta("accessible_label",menu_button.tooltip_text)
	menu_button.set_meta("creation_action","menu")
	menu_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	menu_button.pressed.connect(toggle_menu)
	add_child(menu_button)
	menu_button.draw.connect(_draw_tab)
	for state in ["normal","hover","pressed","focus"]:
		menu_button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	for changed in [menu_button.mouse_entered,menu_button.mouse_exited,menu_button.focus_entered,menu_button.focus_exited]:
		changed.connect(menu_button.queue_redraw)
	menu.hide()
	menu.color = Color(0,0,0,0.58)
	add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.gui_input.connect(_outside)
	menu.add_child(_paper)
	_paper.texture_filter = TEXTURE_FILTER_NEAREST
	var art: RefCounted = view.shell.host.controller.providers.creation_art
	var style: StyleBox = art.parchment_style() if art != null else null
	if style == null:
		style = StyleBoxFlat.new()
		style.bg_color = Color("785839")
	_paper.add_theme_stylebox_override("panel",style)
	_paper.size = Vector2(238,176)
	scroll.position = Vector2(10,24)
	scroll.size = Vector2(218,142)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	_paper.add_child(scroll)
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation",2)
	scroll.add_child(_rows)
	Native.text(view,_paper,title,Rect2(12,10,163,12),"menu.title",true)
	_close.text = view.translated("action.close","Close")
	_close.position = Vector2(176,7)
	_close.pressed.connect(toggle_menu)
	_paper.add_child(_close)
	_fit()

func _fit() -> void:
	if size.x <= 0 or size.y <= 0: return
	var factor := minf(size.x/PAGE.x,size.y/PAGE.y)
	page.scale = Vector2.ONE*factor
	page.position = (size-PAGE*factor)*0.5
	_paper.scale = Vector2.ONE*factor*2.0
	_paper.position = (size-_paper.size*_paper.scale)*0.5
	# Prefer the unused border. On exact-fit displays use the top-left
	# corner clear of the name fields and both sets of allocation spinners.
	menu_button.size = Vector2(14,12)
	menu_button.scale = _paper.scale*0.72
	var tab := menu_button.size*menu_button.scale
	menu_button.position = Vector2.ONE*2*factor
	if page.position.x >= tab.x:
		menu_button.position = Vector2((page.position.x-tab.x)/2,8*factor)
	elif page.position.y >= tab.y:
		menu_button.position = Vector2(8*factor,(page.position.y-tab.y)/2)
	else:
		# At exact fit the first caption can start at x=7 native pixels.
		menu_button.scale = _paper.scale*0.42
		menu_button.position = _paper.scale*0.5

func _draw_tab() -> void:
	var view: RefCounted = _view.get_ref()
	var highlight: bool = menu_button.is_hovered() or (menu_button.has_focus() and view != null and view.navigation_focus)
	menu_button.draw_rect(Rect2(0,0,14,12),Color("221908"))
	menu_button.draw_rect(Rect2(0,0,14,12),Color("baa270") if highlight else Color("716043"),false,1)
	for y in [3,6,9]:
		menu_button.draw_rect(Rect2(3,y,8,1),ClassicPopup.TEXT_COLOR if highlight else Color("cfb57f"))

## The shell and individual steps contribute extra actions, diagnostics
## and accessible alternatives. Keep their live controls and callbacks.
func finish(view: RefCounted, show_options: bool) -> void:
	var font := Native.font(view)
	var fallback: Font = view._presentation.font() if view._presentation != null else ThemeDB.fallback_font
	_style(_close,font,fallback)
	_close.size = Vector2(51,14)
	_rows.minimum_size_changed.connect(_fit_menu)
	for child: Control in view.shell.host.panel.get_children():
		if child == self: continue
		child.reparent(_rows,false)
		_style(child,font,fallback)
	if show_options: _set_open(true)

func _fit_menu() -> void:
	if not menu.visible: return
	scroll.size.y = clampf(_rows.get_combined_minimum_size().y,40,142)
	_paper.size.y = scroll.size.y+34
	_fit()

func _style(item: Control, font: Font, fallback: Font) -> void:
	if item is Container:
		item.add_theme_constant_override("separation",2)
		for child: Control in item.get_children(): _style(child,font,fallback)
		return
	if not (item is Label or item is Button): return
	var selected := font
	for index in item.text.length():
		var code: int = item.text.unicode_at(index)
		if code > 32 and not selected.has_char(code):
			selected = fallback
			break
	Ink.ink(item,selected)
	if item is Label:
		item.add_theme_constant_override("line_spacing",1)
		return
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	item.custom_minimum_size = Vector2(0,14)
	for state in _styles:
		var style: StyleBoxFlat = _styles[state]
		if item.get_meta("creation_action","") == "creation-videos":
			style = style.duplicate()
			style.content_margin_left = 17
		item.add_theme_stylebox_override(state,style)
	for state in ["font_hover_color","font_pressed_color","font_focus_color"]:
		item.add_theme_color_override(state,ClassicPopup.TEXT_COLOR)

# Same seven-pixel square as DFU's Checkbox. The button's actual owner
# result determines the mark after an applied, rejected or unsaved edit.
func draw_checkbox(item: Button) -> void:
	var start := Vector2(6,floorf((item.size.y-7)/2))
	item.draw_rect(Rect2(start,Vector2(7,7)),ClassicPopup.TEXT_COLOR,false,1)
	if item.button_pressed: item.draw_rect(Rect2(start+Vector2(2,2),Vector2(3,3)),ClassicPopup.TEXT_COLOR)

func _outside(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		menu.accept_event()
		toggle_menu()

func toggle_menu() -> void:
	var view: RefCounted = _view.get_ref()
	if not is_inside_tree() or view == null or not view.active() or view.shell.core.busy(): return
	if view._page_frame != self or view.shell.windows.top().get("window") != "creation": return
	_set_open(not menu.visible)
	Native.click(view)

func _set_open(opened: bool) -> void:
	if opened:
		_before_menu = get_viewport().gui_get_focus_owner()
		var view: RefCounted = _view.get_ref()
		if _before_menu == menu_button and view._editors.has(view._focus):
			_before_menu = view._editors[view._focus]
		if is_instance_valid(view.starting_view.repeat): view.starting_view.repeat.stop()
		if is_instance_valid(view.career_view.hp_repeat): view.career_view.hp_repeat.stop()
	page.process_mode = Node.PROCESS_MODE_DISABLED if opened else Node.PROCESS_MODE_INHERIT
	page.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED if opened else Control.FOCUS_BEHAVIOR_INHERITED
	menu_button.visible = not opened
	menu.visible = opened
	if opened:
		_fit_menu()
		scroll.scroll_vertical = 0
		_close.grab_focus()
	else:
		var view: RefCounted = _view.get_ref()
		if not view._submission_failed: view.notice = ""
		var previous := _before_menu if is_instance_valid(_before_menu) and _before_menu.is_visible_in_tree() else menu_button
		previous.grab_focus()
		_before_menu = null

## The stock wizard has no extra review tabs. Present the project's
## disclosures on the same parchment and in the same coordinates as the
## other native dialogs. The horizontal extent belongs to the window,
## only the long text scrolls. Preserve paragraphs in classic wrapped prose.
static func prose(text: String) -> String:
	var paragraphs := text.replace("\r","").split("\n\n")
	for index in paragraphs.size(): paragraphs[index] = paragraphs[index].replace("\n"," ")
	return "\n\n".join(paragraphs)

func review(title: String, text: String, body: Rect2) -> Panel:
	var view: RefCounted = _view.get_ref()
	var paper := Panel.new()
	paper.add_theme_stylebox_override("panel",_paper.get_theme_stylebox("panel"))
	paper.position = Vector2(16,10)
	paper.size = Vector2(304,190)
	paper.scale = Vector2(2,2)
	page.add_child(paper)
	var heading := Native.text(view,paper,title,Rect2(10,10,body.size.x,10),"review.title",true)
	heading.autowrap_mode = TextServer.AUTOWRAP_OFF
	heading.clip_text = true
	if heading.get_theme_font("font").get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,7).x > body.size.x:
		heading.tooltip_text = title
	var reader := ScrollContainer.new()
	reader.set_meta("creation_review",true)
	reader.position = body.position
	reader.size = body.size
	reader.focus_mode = Control.FOCUS_ALL
	reader.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	paper.add_child(reader)
	var label := Native.text(view,reader,text,Rect2(Vector2.ZERO,body.size),"review.text")
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_color_override("font_color",Color("24180c"))
	label.add_theme_color_override("font_shadow_color",Color.TRANSPARENT)
	label.add_theme_constant_override("line_spacing",2)
	return paper

func review_action(parent: Control, id: String, caption: String, rect: Rect2, callback: Callable) -> Button:
	var view: RefCounted = _view.get_ref()
	var item := Button.new()
	item.text = view.translated("action."+id,caption)
	# Apply the live theme before fixing geometry. The detached Button
	# otherwise keeps the default 30-pixel height across neighboring rows.
	parent.add_child(item)
	view._bind_button(item,id,callback)
	_style(item,Native.font(view),view._presentation.font() if view._presentation != null else ThemeDB.fallback_font)
	item.autowrap_mode = TextServer.AUTOWRAP_OFF
	item.clip_text = true
	if item.get_theme_font("font").get_string_size(item.text,HORIZONTAL_ALIGNMENT_LEFT,-1,7).x > rect.size.x-4:
		item.tooltip_text = item.text
	item.position = rect.position
	item.size = rect.size
	return item
