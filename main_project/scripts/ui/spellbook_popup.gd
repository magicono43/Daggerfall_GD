extends RefCounted
## Native-pixel parchment using the existing replaceable dialog resources.
static func build(view: Control, text: String, options: Array) -> Panel:
	var ink: Dictionary = view.display(text)
	var font: Font = ink.font
	var natural: Vector2 = font.get_multiline_string_size(ink.text,HORIZONTAL_ALIGNMENT_CENTER,-1,7)
	var width := clampf(ceilf((natural.x+20)/22)*22,132,308)
	var paragraph := TextParagraph.new(); paragraph.add_string(ink.text,font,7); paragraph.width = width-20
	var text_height := maxf(font.get_height(7)*paragraph.get_line_count(),paragraph.get_size().y)
	var height := clampf(ceilf((text_height+20+(24 if not options.is_empty() else 0))/22)*22,44,176)
	var root := Panel.new(); root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.position = Vector2(floorf((259-width)/2),floorf((164-height)/2)); root.size = Vector2(width,height)
	var style: StyleBox = view.shell.host.controller.providers.creation_art.parchment_style()
	if style == null:
		var plain := StyleBoxFlat.new(); plain.bg_color = Color("957044"); style = plain
	root.add_theme_stylebox_override("panel",style); view._canvas.add_child(root)
	var scroll := ScrollContainer.new(); scroll.position = Vector2(10,10)
	scroll.size = Vector2(width-20,height-20-(24 if not options.is_empty() else 0))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; scroll.mouse_filter = Control.MOUSE_FILTER_PASS; root.add_child(scroll)
	var label: Label = view.ink(scroll,text,Rect2(Vector2.ZERO,scroll.size),true)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL; label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_shadow_color",Color("5d4d0c"))
	label.clip_text = false; label.add_theme_constant_override("line_spacing",0)
	root.set_meta("text",text); root.set_meta("scroll",scroll)
	for index in options.size():
		var option: Dictionary = options[index]
		var button := Button.new(); button.name = option.id
		button.set_meta("accessible_label",option.label); button.add_theme_font_size_override("font_size",7)
		button.position = Vector2(floorf(width/2)-48+index*64,height-32); root.add_child(button)
		var sprite: Dictionary = view.shell.host.controller.providers.creation_art.resolve("creation.dialog."+option.id)
		if sprite.ok and option.label.to_lower() == option.id:
			for state in ["normal","hover","pressed","disabled"]:
				var stone := StyleBoxTexture.new(); stone.texture = sprite.texture; button.add_theme_stylebox_override(state,stone)
		else:
			button.add_theme_font_override("font",view.font_for(option.label)); button.text = view.display(option.label).text
			button.add_theme_color_override("font_color",Color("f3ef2c"))
		var focus := StyleBoxFlat.new(); focus.bg_color = Color.TRANSPARENT; focus.border_color = Color("f3ef2c"); focus.set_border_width_all(1 if view._navigation else 0)
		button.add_theme_stylebox_override("focus",focus); button.size = Vector2(32,16)
		button.pressed.connect(option.action)
	return root
