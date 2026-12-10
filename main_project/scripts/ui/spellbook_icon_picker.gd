extends RefCounted
const COLUMNS := 13
## Bounded stock icon atlas; all textures use the published spellbook media target.
static func build(view: Control, apply: Callable, cancel: Callable) -> Panel:
	var root := Panel.new(); root.name = "SpellIconPicker"; root.position = Vector2(-8,-8); root.size = Vector2(274,180)
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var panel := StyleBoxFlat.new(); panel.bg_color = Color("161616"); panel.border_color = Color("8c8c8c"); panel.set_border_width_all(1)
	root.add_theme_stylebox_override("panel",panel); view._canvas.add_child(root)
	view.ink(root,view.copy("labels.choose_icon","Choose spell icon"),Rect2(8,7,258,12))
	var art: RefCounted = view.shell.host.controller.providers.spellbook_art
	for index in preload("res://scripts/magic/definitions.gd").SPELL_ICON_COUNT:
		var button := Button.new(); button.name = "icon-"+str(index)
		button.position = Vector2(8+(index%COLUMNS)*20,24+(index/COLUMNS)*21); root.add_child(button); button.size = Vector2(16,16)
		button.tooltip_text = preload("res://scripts/ui/spellbook_text.gd").text(view.shell.core.magic.definitions,view.shell.host.controller.providers.presentation.locale,"labels.icon_number","Spell icon {index}",{"index":str(index+1)})
		button.set_meta("accessible_label",button.tooltip_text)
		for state in ["normal","hover","pressed","disabled","focus"]:
			var style := StyleBoxFlat.new(); style.bg_color = Color.TRANSPARENT; style.border_color = Color("f3ef2c"); style.set_border_width_all(1 if state == "hover" else 0); button.add_theme_stylebox_override(state,style)
		var image := TextureRect.new(); image.mouse_filter = Control.MOUSE_FILTER_IGNORE; image.texture = art.icon("icon",index)
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; image.size = button.size; button.add_child(image)
		if image.texture == null: button.text = str(index+1); button.add_theme_font_size_override("font_size",7)
		button.pressed.connect(apply.bind(index))
	for id: String in ["default","cancel"]:
		var button := Button.new(); button.name = id
		button.text = view.copy("labels.default_icon","Default icon") if id == "default" else view.copy("labels.cancel","Cancel")
		button.add_theme_font_override("font",view.font_for(button.text)); button.add_theme_font_size_override("font_size",7)
		button.tooltip_text = button.text; button.set_meta("accessible_label",button.text)
		button.position = Vector2(8 if id == "default" else 148,158); root.add_child(button); button.size = Vector2(118,16)
		var focus := StyleBoxFlat.new(); focus.bg_color = Color.TRANSPARENT; focus.border_color = Color("f3ef2c"); focus.set_border_width_all(0); button.add_theme_stylebox_override("focus",focus)
		if id == "default": button.pressed.connect(apply.bind(null))
		else: button.pressed.connect(cancel)
	return root
