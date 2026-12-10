extends Panel
## Only one bounded page is realized. Stable IDs, never row/page ordinals, commit.
const Icons = preload("res://scripts/data/spell_icons.gd")
const COLUMNS := 13
const PAGE_SIZE := COLUMNS*6
var pack_selector: OptionButton
var choice_buttons: Array[Button] = []
var pack := "classic"
var page := 0
var _count := 0
var _epoch := 0
var _view: WeakRef
var _apply: Callable
var _cancel: Callable
var _page_label: Label
var _previous: Button
var _next: Button
var _default: Button
static func build(view: Control, apply: Callable, cancel: Callable) -> Panel:
	var root: Panel = load("res://scripts/ui/spellbook_icon_picker.gd").new()
	root.setup(view,apply,cancel)
	return root
func setup(view: Control, apply: Callable, cancel: Callable) -> void:
	_view = weakref(view); _apply = apply; _cancel = cancel
	name = "SpellIconPicker"; position = Vector2(-8,-8); size = Vector2(274,180); texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var panel := StyleBoxFlat.new(); panel.bg_color = Color("161616"); panel.border_color = Color("8c8c8c"); panel.set_border_width_all(1)
	add_theme_stylebox_override("panel",panel); view._canvas.add_child(self)
	view.ink(self,view.copy("labels.choose_icon","Choose spell icon"),Rect2(8,5,258,11))
	pack_selector = OptionButton.new(); pack_selector.name = "packs"; pack_selector.position = Vector2(8,18); add_child(pack_selector); pack_selector.size = Vector2(258,15)
	pack_selector.fit_to_longest_item = false; pack_selector.clip_contents = true; pack_selector.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	pack_selector.add_theme_font_override("font",view.font_for("")); pack_selector.add_theme_font_size_override("font_size",7)
	pack_selector.get_popup().add_theme_font_override("font",view.font_for("")); pack_selector.get_popup().add_theme_font_size_override("font_size",7)
	style_focus(pack_selector)
	for state in ["normal","hover","pressed","disabled"]:
		var style := StyleBoxFlat.new(); style.bg_color = Color("272727"); style.border_color = Color("8c8c8c"); style.set_border_width_all(1); pack_selector.add_theme_stylebox_override(state,style)
	pack_selector.add_theme_color_override("font_color",Color("f3ef2c")); pack_selector.add_theme_color_override("font_hover_color",Color("ff8228"))
	pack_selector.add_item(view.copy("labels.classic_icons","Classic icons")); pack_selector.set_item_metadata(0,"classic")
	var read: Dictionary = view.shell.core.magic.definitions.point_query(Icons.DOMAIN,{"op":"packs"})
	if read.ok:
		for entry: Dictionary in read.packs:
			pack_selector.add_item(entry.label); pack_selector.set_item_metadata(pack_selector.item_count-1,entry.id)
	var labels := ""
	for index in pack_selector.item_count: labels += pack_selector.get_item_text(index)
	pack_selector.add_theme_font_override("font",view.font_for(labels)); pack_selector.get_popup().add_theme_font_override("font",view.font_for(labels))
	var selected: Variant = view._icon_edit.expected
	if selected is Dictionary:
		for index in pack_selector.item_count:
			if pack_selector.get_item_metadata(index) == selected.pack: pack_selector.select(index); pack = selected.pack
	pack_selector.item_selected.connect(view.icon_pack_action(self))
	_default = footer("default",view.copy("labels.default_icon","Default icon"),Rect2(8,158,68,16),_apply.bind(null))
	_previous = footer("previous",view.copy("labels.previous_icons","<"),Rect2(80,158,30,16),change_page.bind(-1))
	_page_label = view.ink(self,"",Rect2(112,158,48,16)); _page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _page_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_next = footer("next",view.copy("labels.next_icons",">"),Rect2(164,158,30,16),change_page.bind(1))
	footer("cancel",view.copy("labels.cancel","Cancel"),Rect2(200,158,66,16),_cancel)
	rebuild_page()
	# Find a custom selection by stable ID without copying its entire pack.
	if selected is Dictionary and selected.pack == pack:
		var found: Dictionary = view.shell.core.magic.definitions.point_query(Icons.DOMAIN,{"op":"icon","pack":selected.pack,"icon":selected.icon})
		if found.ok: page = int(found.value.ordinal)/PAGE_SIZE; rebuild_page()
func current() -> bool:
	var view: Control = _view.get_ref()
	return is_instance_valid(view) and view.active() and view._popup == self and not is_queued_for_deletion()
func select_pack(index: int) -> void:
	if not current() or index < 0 or index >= pack_selector.item_count: return
	pack = pack_selector.get_item_metadata(index); page = 0; rebuild_page(); focus_choice()
func style_focus(button: Button) -> void:
	var style := StyleBoxFlat.new(); style.bg_color = Color.TRANSPARENT; style.border_color = Color("f3ef2c"); style.set_border_width_all(0); button.add_theme_stylebox_override("focus",style)
func footer(id: String, label: String, geometry: Rect2, callback: Callable) -> Button:
	var view: Control = _view.get_ref(); var button := Button.new(); button.name = id
	button.text = label; button.tooltip_text = label; button.set_meta("accessible_label",label)
	button.add_theme_font_override("font",view.font_for(label)); button.add_theme_font_size_override("font_size",7)
	button.position = geometry.position; add_child(button); button.size = geometry.size; style_focus(button)
	button.pressed.connect(view.icon_picker_action(self,-1,callback))
	return button
func change_page(direction: int) -> void:
	if not current(): return
	page = clampi(page+direction,0,maxi(0,(_count-1)/PAGE_SIZE)); rebuild_page(); focus_choice()
func rebuild_page() -> void:
	_epoch += 1
	for button: Button in choice_buttons: remove_child(button); button.queue_free()
	choice_buttons.clear()
	var view: Control = _view.get_ref(); var entries := []
	if pack == "classic":
		_count = preload("res://scripts/magic/definitions.gd").SPELL_ICON_COUNT
		for index in range(page*PAGE_SIZE,mini(_count,(page+1)*PAGE_SIZE)):
			var label: String = preload("res://scripts/ui/spellbook_text.gd").text(view.shell.core.magic.definitions,view.shell.host.controller.providers.presentation.locale,"labels.icon_number","Spell icon {index}",{"index":str(index+1)})
			entries.append({"choice":index,"label":label,"name":"icon-"+str(index)})
	else:
		var read: Dictionary = view.shell.core.magic.definitions.point_query(Icons.DOMAIN,{"op":"page","pack":pack,"offset":page*PAGE_SIZE,"limit":PAGE_SIZE})
		_count = read.get("count",0)
		for icon: Dictionary in read.get("icons",[]): entries.append({"choice":{"pack":pack,"icon":icon.icon},"label":icon.label,"name":"custom-"+icon.icon})
	for index in entries.size():
		var entry: Dictionary = entries[index]; var button := Button.new(); button.name = entry.name
		button.position = Vector2(8+(index%COLUMNS)*20,38+(index/COLUMNS)*19); add_child(button); button.size = Vector2(16,16)
		button.tooltip_text = entry.label; button.set_meta("accessible_label",entry.label); button.set_meta("choice",entry.choice)
		for state in ["normal","hover","pressed","disabled","focus"]:
			var style := StyleBoxFlat.new(); style.bg_color = Color.TRANSPARENT; style.border_color = Color("f3ef2c"); style.set_border_width_all(1 if state == "hover" else 0); button.add_theme_stylebox_override(state,style)
		var art: Dictionary = view.shell.host.controller.providers.spellbook_art.spell_icon(entry.choice)
		var image := TextureRect.new(); image.mouse_filter = Control.MOUSE_FILTER_IGNORE; image.texture = art.get("texture")
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; image.size = button.size; button.add_child(image)
		if not art.ok: button.text = "?"; button.add_theme_font_size_override("font_size",7)
		var choice: Variant = Icons.canonical(entry.choice)
		button.pressed.connect(view.icon_picker_action(self,_epoch,_apply.bind(choice)))
		choice_buttons.append(button)
	_previous.disabled = page == 0; _next.disabled = (page+1)*PAGE_SIZE >= _count
	_page_label.text = "%d/%d" % [page+1,maxi(1,(_count+PAGE_SIZE-1)/PAGE_SIZE)]
	if current(): view.index_icon_picker()
func focus_choice() -> void:
	var view: Control = _view.get_ref()
	for button: Button in choice_buttons:
		if Icons.same(button.get_meta("choice"),view._icon_edit.expected): button.grab_focus(); return
	if not choice_buttons.is_empty(): choice_buttons[0].grab_focus()
	else: _default.grab_focus()
func navigate(side: int, focused: Control) -> void:
	var index := choice_buttons.find(focused)
	if index >= 0:
		var next: int = index+{SIDE_LEFT:-1,SIDE_RIGHT:1,SIDE_TOP:-COLUMNS,SIDE_BOTTOM:COLUMNS}[side]
		if next < 0 and side == SIDE_TOP: pack_selector.grab_focus()
		elif next >= choice_buttons.size() and side == SIDE_BOTTOM: _default.grab_focus()
		else: choice_buttons[clampi(next,0,choice_buttons.size()-1)].grab_focus()
		return
	var next: Control = focused.find_valid_focus_neighbor(side)
	if next != null and is_ancestor_of(next): next.grab_focus()
