extends RefCounted
## Reusable native-pixel parchment text entry. Callers own parsing and commitment.
static func create(art: RefCounted, parent: Control, caption: String, initial: String) -> Dictionary:
	var panel := Panel.new()
	panel.position = Vector2(12,78); panel.size = Vector2(296,44)
	panel.add_theme_stylebox_override("panel",art.parchment_style())
	parent.add_child(panel)
	var font: Font = art.popup_font(ThemeDB.fallback_font)
	var label := Label.new(); label.position = Vector2(10,8); label.text = caption
	label.add_theme_font_override("font",font); label.add_theme_font_size_override("font_size",7)
	label.add_theme_color_override("font_color",Color("f3ef2c"))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(label)
	var width: float = font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,7).x
	var editor := preload("res://scripts/ui/quantity_entry.gd").new(); editor.position = Vector2(14+width,6)
	editor.custom_minimum_size = Vector2.ZERO; editor.size = Vector2(maxf(26,272-width),12)
	editor.add_theme_font_override("font",font); editor.add_theme_font_size_override("font_size",7)
	for state in ["normal","focus","read_only"]: editor.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	for color in ["font_color","caret_color","font_selected_color"]: editor.add_theme_color_override(color,Color("f3ef2c"))
	editor.add_theme_color_override("selection_color",Color("715329"))
	editor.text = initial; editor.placeholder_text = "1"; editor.set_meta("accessible_label",caption)
	panel.add_child(editor)
	# Native minimums were evaluated before the bitmap font/empty styles bound.
	# Reapply geometry so the input baseline stays beside the prompt, not below it.
	editor.size = Vector2(maxf(26,272-width),12)
	var error := Label.new(); error.position = Vector2(10,37); error.size = Vector2(276,19)
	error.add_theme_font_override("font",font); error.add_theme_font_size_override("font_size",7)
	error.add_theme_color_override("font_color",Color("f3ef2c")); error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	error.mouse_filter = Control.MOUSE_FILTER_IGNORE; panel.add_child(error)
	return {"panel":panel,"editor":editor,"error":error}
static func error(surface: Dictionary, message: String) -> void:
	if not is_instance_valid(surface.get("panel")): return
	surface.error.text = message
	surface.panel.size.y = 66 if not message.is_empty() else 44
	surface.panel.position.y = (200-surface.panel.size.y)/2
static func whole_number(raw: String, maximum: int) -> Dictionary:
	return preload("res://scripts/ui/quantity_entry.gd").parse(raw,maximum)
