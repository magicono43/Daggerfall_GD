extends RefCounted
## Classic native-pixel message surface; real Buttons retain stock dispatch/focus.
const TEXT_COLOR = Color8(243,239,44)
const SHADOW_COLOR = Color8(93,77,12)

static func confirm(view: RefCounted, text: String, yes: Callable, no: Callable, valid: bool) -> void:
	choices(view,text,[["confirm/yes","Yes",yes,"yes",not valid],["confirm/no","No",no,"no",false]],"race-confirmation")

static func choices(view: RefCounted, text: String, options: Array, field: String, title := "") -> Panel:
	var art: RefCounted = view.shell.host.controller.providers.creation_art
	var fallback: Font = view._presentation.font() if view._presentation != null else ThemeDB.fallback_font
	var font: Font = art.popup_font(fallback) if art != null else fallback
	if view._presentation != null: font = view._presentation.creation_popup_font(font)
	var label := Label.new()
	label.text = view.display_text(text,field)
	var header_text: String = view.display_text(title,field+".title") if not title.is_empty() else ""
	# Classic ASCII metrics stay seven pixels high. A whole-prompt locale-font
	# recovery avoids enlarging every ASCII row merely by attaching a taller font.
	var glyph_text := label.text+header_text
	for index in glyph_text.length():
		if glyph_text.unicode_at(index) not in [9,10,13,32] and not font.has_char(glyph_text.unicode_at(index)):
			font = fallback
			break
	label.add_theme_font_override("font",font)
	label.add_theme_font_size_override("font_size",7)
	label.add_theme_constant_override("line_spacing",0)
	label.add_theme_color_override("font_color",TEXT_COLOR)
	label.add_theme_color_override("font_shadow_color",SHADOW_COLOR)
	label.add_theme_constant_override("shadow_offset_x",1)
	label.add_theme_constant_override("shadow_offset_y",1)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if not header_text.is_empty() else HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	label.set_meta("creation_popup_text",true)
	var width := 308.0
	if header_text.is_empty():
		var natural := font.get_multiline_string_size(label.text,HORIZONTAL_ALIGNMENT_CENTER,-1,7)
		width = clampf(ceilf((natural.x+20)/22)*22,132,308)
	var root := Panel.new()
	root.set_meta("creation_popup",true)
	root.scale = Vector2(2,2)
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var parchment: StyleBox = art.parchment_style() if art != null else null
	if parchment == null:
		var plain := StyleBoxFlat.new(); plain.bg_color = Color("957044"); parchment = plain
	root.add_theme_stylebox_override("panel",parchment)
	view._page.add_child(root)
	# Measure the actual themed Label before the first container sort. Starting
	# at zero width can make AUTO add a bar that then sustains its own wrap.
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	var header_height := 0.0
	if not header_text.is_empty():
		var header := label.duplicate() as Label
		header.text = header_text; header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		header.autowrap_mode = TextServer.AUTOWRAP_OFF
		header.position = Vector2(10,10)
		header.set_meta("creation_popup_text",false)
		header.set_meta("creation_popup_title",true)
		root.add_child(header)
		header.size = Vector2(width-20,header.get_line_height())
		header_height = maxf(10,header.size.y+2)
	root.add_child(scroll)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(label)
	var interior := width-20
	var reserved := header_height+20+(0 if options.is_empty() else 20)
	var text_height := _wrapped_height(label,interior)
	var height := clampf(ceilf((text_height+reserved)/22)*22,44,176)
	# A titled trade review resizes this same scroll after construction.
	if text_height > height-reserved:
		var bar_width := scroll.get_v_scroll_bar().get_combined_minimum_size().x
		text_height = _wrapped_height(label,interior-bar_width)
		scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	elif header_text.is_empty():
		scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.position = ((Vector2(640,400)-Vector2(width,height)*2)/2).floor()
	root.size = Vector2(width,height)
	scroll.position = Vector2(10,10+header_height)
	scroll.size = Vector2(interior,height-reserved)
	if field == "gender-confirmation":
		# Center the short prompt/button group, as in the classic gender popup.
		scroll.size.y = minf(scroll.size.y,text_height+2)
		scroll.position.y = ceilf((height-scroll.size.y-20)/2)
	if options.is_empty():
		label.vertical_alignment = VERTICAL_ALIGNMENT_TOP if header_height > 0 else VERTICAL_ALIGNMENT_CENTER
		label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for index in options.size():
		var item: Array = options[index]
		var button := Button.new()
		button.text = item[1]
		button.position = Vector2(floorf(width/2)-48+index*64,height-32)
		if field == "gender-confirmation": button.position.y = scroll.position.y+scroll.size.y+4
		button.size = Vector2(32,16)
		root.add_child(button)
		var expected: Dictionary = view.navigation.context()
		var callback: Callable = item[2]
		view._bind_button(button,item[0],func():
			if button.disabled or view.shell.core.busy() or not view.active() or not preload("res://scripts/char/creation_draft.gd").same_value(expected,view.navigation.context()): return
			if art != null: art.play_dialog_click(view.shell.host)
			# A transient choice must not become the next dialog’s default.
			view._focus = ""
			callback.call())
		button.disabled = view.navigation.summary_locked() or item[4]
		button.set_meta("accessible_label",item[1])
		style_choice(button,art,item[3],fallback)
	return root

static func _wrapped_height(label: Label, width: float) -> float:
	label.size.x = width
	# Leave room for the shadow below the last baseline, including fallbacks.
	label.custom_minimum_size.y = label.get_minimum_size().y+1
	return label.custom_minimum_size.y

static func notice(view: RefCounted, text: String, dismiss: Callable, field := "message", title := "") -> ScrollContainer:
	var catch_click := Button.new()
	view._page.add_child(catch_click)
	view._bind_button(catch_click,"notice/dismiss",dismiss)
	catch_click.set_meta("accessible_label","Dismiss message")
	for state in ["normal","hover","pressed","disabled","focus"]: catch_click.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	catch_click.size = Vector2(640,400)
	var root := choices(view,text,[],field,title)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child: Control in root.find_children("*","Control",true,false): child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view._focus = "notice/dismiss"
	var scroll: ScrollContainer = root.get_child(0 if title.is_empty() else 1)
	scroll.get_v_scroll_bar().mouse_filter = Control.MOUSE_FILTER_STOP
	return scroll

static func style_choice(button: Button, art: RefCounted, key: String, fallback: Font) -> void:
	var sprite: Dictionary = art.resolve("creation.dialog."+key) if art != null else {"ok":false}
	if sprite.ok:
		# Keep the semantic Button label for accessibility; pixels carry the ink.
		button.add_theme_font_size_override("font_size",7)
		for color in ["font_color","font_hover_color","font_pressed_color","font_disabled_color","font_focus_color"]: button.add_theme_color_override(color,Color.TRANSPARENT)
		for state in ["normal","hover","pressed","disabled"]:
			var style := StyleBoxTexture.new()
			style.texture = sprite.texture
			button.add_theme_stylebox_override(state,style)
		var focus := StyleBoxFlat.new()
		focus.bg_color = Color.TRANSPARENT
		focus.border_color = TEXT_COLOR
		focus.set_border_width_all(1)
		button.add_theme_stylebox_override("focus",focus)
		button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	else:
		button.add_theme_font_override("font",fallback)
		button.add_theme_font_size_override("font_size",7)
		button.add_theme_color_override("font_color",TEXT_COLOR)
	# Initial stock styles can enlarge a Control before our sprite style binds.
	button.size = Vector2(32,16)
