extends Control
## A replaceable presentation. The host wires the controls and supplies
## only one disclosed page. No item keys, selectors, owners or payloads.
const Profile = preload("res://scripts/data/quick_use_profile.gd")
const ROWS := 9
const CONTRACT := "quick-use-view-v1"
const TARGETS := ["frame","list","previous","next","track","thumb","detail","use","back"]
var buttons := {}
var rows: Array[Button] = []
var detail: Label
var thumb: NinePatchRect
var track: Control
var frame: TextureRect
var palette := {}
var explicit_actions := true
var _strip: ColorRect

func capabilities() -> Dictionary:
	return {"contract":CONTRACT,"targets":TARGETS}

func _place(control: Control, parent: Control, box: Rect2) -> void:
	parent.add_child(control)
	control.position = box.position
	control.size = box.size

func _button(parent: Control, box: Rect2, caption: bool) -> Button:
	var button := Button.new()
	button.clip_text = true
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_font_size_override("font_size",7)
	button.add_theme_constant_override("h_separation",0)
	for state in ["normal","hover","pressed","disabled","focus"]:
		button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	if caption:
		var outline := StyleBoxFlat.new()
		outline.bg_color = Color.TRANSPARENT
		outline.border_color = Color("f3ef2c")
		outline.set_border_width_all(1)
		button.add_theme_stylebox_override("focus",outline)
	button.clip_contents = true
	var ink := Label.new()
	ink.name = "Ink"
	ink.clip_text = true
	ink.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if caption else HORIZONTAL_ALIGNMENT_LEFT
	ink.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ink.mouse_filter = MOUSE_FILTER_IGNORE
	ink.add_theme_font_size_override("font_size",7)
	ink.add_theme_constant_override("shadow_offset_x",1)
	ink.add_theme_constant_override("shadow_offset_y",1)
	button.add_child(ink)
	ink.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	button.mouse_entered.connect(_color.bind(button,true))
	button.mouse_exited.connect(_color.bind(button,false))
	_place(button,parent,box)
	return button

func build(layout: Dictionary, art: Dictionary) -> bool:
	size = Vector2(200,128)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = MOUSE_FILTER_STOP
	for color: String in Profile.COLORS: palette[color] = Color(layout[color])
	if art.frame == null:
		var background := ColorRect.new()
		background.color = Color("776043")
		_place(background,self,Rect2(0,0,200,128))
	frame = TextureRect.new()
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.texture = art.frame
	frame.mouse_filter = MOUSE_FILTER_IGNORE
	_place(frame,self,Rect2(0,0,200,128))
	var list := Control.new()
	list.clip_contents = true
	_place(list,self,Profile.rect(layout.list))
	for i in ROWS:
		var height := list.size.y/ROWS
		var button := _button(list,Rect2(0,i*height,list.size.x,height),false)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		rows.append(button)
	for key in ["previous","next","use","back"]:
		buttons[key] = _button(self,Profile.rect(layout[key]),key in ["use","back"])
	track = Control.new()
	_place(track,self,Profile.rect(layout.track))
	thumb = NinePatchRect.new()
	thumb.patch_margin_top = 1
	thumb.patch_margin_bottom = 1
	thumb.mouse_filter = MOUSE_FILTER_IGNORE
	thumb.texture = art.thumb
	track.add_child(thumb)
	if art.thumb == null:
		var fill := ColorRect.new()
		fill.color = Color("dad5c2")
		fill.mouse_filter = MOUSE_FILTER_IGNORE
		thumb.add_child(fill)
		fill.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_strip = ColorRect.new()
	_strip.color = Color(0.04,0.025,0.012,0.82)
	var box := Profile.rect(layout.detail)
	_place(_strip,self,box)
	detail = Label.new()
	detail.clip_text = true
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	detail.add_theme_font_size_override("font_size",7)
	detail.add_theme_constant_override("line_spacing",0)
	detail.add_theme_color_override("font_color",palette.normal)
	detail.mouse_filter = MOUSE_FILTER_STOP
	_strip.clip_contents = true
	_place(detail,_strip,Rect2(Vector2(2,0),box.size-Vector2(4,0)))
	return true

func _ink(button: Button, label: Dictionary, selected := false) -> void:
	button.accessibility_name = label.text
	button.tooltip_text = label.text if explicit_actions else ""
	button.set_meta("selected",selected)
	var ink: Label = button.get_node("Ink")
	ink.text = label.text
	ink.add_theme_font_override("font",label.font)
	ink.add_theme_color_override("font_shadow_color",Color.TRANSPARENT if selected else Color8(93,77,12))
	_color(button,button.is_hovered())

func _color(button: Button, hovered: bool) -> void:
	var selected: bool = button.get_meta("selected",false)
	var key := "selected_hover" if selected and hovered else "selected" if selected else "hover" if hovered else "normal"
	var ink: Label = button.get_node("Ink")
	ink.add_theme_color_override("font_color",Color("aaa58d") if button.disabled else palette[key])

func present(page: Dictionary) -> bool:
	for i in ROWS:
		rows[i].visible = i < page.rows.size()
		if rows[i].visible: _ink(rows[i],page.rows[i],page.selected == i)
	for key in ["previous","next"]:
		var button: Button = buttons[key]
		button.accessibility_name = page[key].text
		button.tooltip_text = page[key].text if explicit_actions else ""
		button.disabled = page.count == 0
		button.focus_mode = FOCUS_NONE
	buttons.use.visible = explicit_actions
	buttons.back.visible = explicit_actions
	buttons.use.disabled = not page.enabled
	if explicit_actions:
		_ink(buttons.use,page.use)
		_ink(buttons.back,page.back)
	update_thumb(page.count,page.offset)
	detail.visible = explicit_actions or not page.detail.text.is_empty()
	if is_instance_valid(_strip): _strip.visible = detail.visible
	detail.text = page.detail.text
	detail.accessibility_name = detail.text
	detail.tooltip_text = detail.text if explicit_actions else ""
	if not detail.visible: return true
	detail.add_theme_font_override("font",page.detail.font)
	# A translated name or known effect can exceed two stock lines.
	# Reflow inside the strip while retaining the full accessible string.
	var box: Vector2 = detail.get_parent().size-Vector2(4,0)
	detail.scale = Vector2.ONE
	detail.size = box
	var lines := detail.get_line_count()
	if lines > 2:
		var factor := maxf(0.62,sqrt(1.8/lines))
		detail.scale = Vector2.ONE*factor
		detail.size = box/factor
	return true

func update_thumb(count: int, offset: int) -> void:
	thumb.visible = count > ROWS
	if not thumb.visible: return
	# DFU clamps in screen pixels. Keep the two end slices even at high DPI.
	var minimum := minf(10.0/scale.y,track.size.y-1.0)
	var height := maxf(minimum,track.size.y*ROWS/count)
	thumb.size = Vector2(track.size.x,maxf(2.0,height))
	thumb.scale.y = height/thumb.size.y
	thumb.position.y = offset*(track.size.y-height)/(count-ROWS)
