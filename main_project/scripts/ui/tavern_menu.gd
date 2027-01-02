extends TextureRect
## The classic panel has four baked captions and no blank strip. Keep its
## border but cover the entire interior for translated or reordered rows.
const Policy = preload("res://scripts/data/talk_policy.gd")
const Text = preload("res://scripts/save/presentation.gd")
const CAPTIONS := {"room":"Room","talk":"Talk","food":"Food & Drinks","goodbye":"Goodbye"}
var _art := {}
var _rows: Control

static func captions(providers: RefCounted, locale: String) -> Dictionary:
	var result := {}
	for id: String in CAPTIONS:
		var key := "talk.talk" if id=="talk" else "talk.tavern."+id
		var line := Text.text(providers.definitions,locale,key,CAPTIONS[id],{},"hud")
		result[id] = CAPTIONS[id] if line.strip_edges()=="" else line
	return result

func display(view: Control, providers: RefCounted, labels: Dictionary) -> void:
	var data: Dictionary = view.layer.data
	var order: Array = data.order
	var selected: String = view._selected if order.has(view._selected) else data.selection
	view._disarm()
	view.answers.clear()
	if is_instance_valid(_rows):
		_rows.hide()
		_rows.queue_free()
	if _art.is_empty(): _art = providers.creation_art.resolve("talk.tavern")
	expand_mode = EXPAND_IGNORE_SIZE
	texture = _art.get("texture")
	if texture!=null and (texture.get_width()<130 or texture.get_width()*44!=texture.get_height()*130):
		texture = null
	var baked := texture!=null and labels==CAPTIONS and order==Policy.TAVERN
	var parent: Control = self
	size = Vector2(130,44)
	if baked:
		_rows = Control.new()
		add_child(_rows)
		_rows.size = size
		parent = _rows
	else:
		_rows = ColorRect.new()
		_rows.color = Color("302e32")
		add_child(_rows)
		var scroll := ScrollContainer.new()
		scroll.follow_focus = true
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_rows.add_child(scroll)
		parent = VBoxContainer.new()
		parent.add_theme_constant_override("separation",1)
		parent.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(parent)
	for id: String in order:
		var button := Button.new()
		button.name = id
		button.accessibility_name = labels[id]
		button.focus_mode = Control.FOCUS_ALL
		parent.add_child(button)
		if baked:
			for state in ["normal","hover","pressed","disabled"]:
				button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
			button.add_theme_font_size_override("font_size",1)
			button.position = Vector2(5,5+9*order.find(id))
			button.size = Vector2(120,7)
		else:
			_caption(button,providers,labels[id],id=="goodbye")
		var frame := StyleBoxFlat.new()
		frame.draw_center = false
		frame.border_color = Color("fff484")
		frame.set_border_width_all(1)
		frame.set_content_margin_all(0)
		frame.set_expand_margin_all(1 if baked else 0)
		button.add_theme_stylebox_override("focus",frame)
		view._frame.styled(button)
		button.focus_entered.connect(view._tavern_focus.bind(id))
		button.pressed.connect(view._answer.bind(id))
		view.answers[id] = button
	if not baked:
		var height := 0.0
		for button: Button in view.answers.values():
			height += button.custom_minimum_size.y+1
		size = Vector2(264,minf(176,height+9))
		_rows.position = Vector2(4,4)
		_rows.size = size-Vector2(8,8)
		_rows.get_child(0).size = _rows.size
	position = (Vector2(320,200)-size)/2
	view.call_deferred("focus_current",view.answers[selected])

func _caption(button: Button, providers: RefCounted, line: String, goodbye: bool) -> void:
	var font: Font = providers.creation_art.popup_font(ThemeDB.fallback_font)
	for ch in line:
		if not font.has_char(ch.unicode_at(0)):
			var literal: Dictionary = providers.presentation.literal(line,"small-ui")
			line = literal.text
			font = literal.font
			break
	button.text = line
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	button.add_theme_font_override("font",font)
	button.add_theme_font_size_override("font_size",7)
	for state in ["normal","hover","pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("792407") if goodbye else Color("525156")
		if state=="hover": style.bg_color = style.bg_color.lightened(0.15)
		style.set_content_margin_all(2)
		button.add_theme_stylebox_override(state,style)
	for state in ["font_color","font_focus_color","font_hover_color","font_pressed_color"]:
		button.add_theme_color_override(state,Color("f3ef2c"))
	var ink := font.get_multiline_string_size(line,HORIZONTAL_ALIGNMENT_CENTER,230,7,-1,TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE)
	button.custom_minimum_size.y = ceilf(ink.y)+6
