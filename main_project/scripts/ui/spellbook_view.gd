extends Control
## UI stores only the current highlight, sort and exact pending forget prompt.
const TARGETS := ["list","details","name","icon","target","element","notice","forget","up","sort","down","ready","exit"]
const Data = preload("res://scripts/magic/definitions.gd")
const Copy = preload("res://scripts/ui/spellbook_text.gd")
var shell: RefCounted
var layer := ""
var scope := ""
var _inventory_origin := ""
var built_in := false # Set by the shell for this explicit recovery opening only.
var model := {}
var profile := {}
var buttons := {}
var selected := ""
var _filtered_entry := ""
var _cost_stamp := ""
var intent := {}
var sort_mode := "manual"
var _sort_cursor := 0
var notice := ""
var _canvas: Control
var _list: ItemList
var _scroller: VScrollBar
var _list_arrows: Array[Button] = []
var _details: ScrollContainer
var _notice: Label
var _name: Label
var _magicka: Label
var _effect_buttons: Array[Button] = []
var _quotes := {}
var _icons := {}
var _rows: Array = []
var _row_indexes := {}
var _unaffordable := {}
var _palette := {}
var _hovered := -1
var _icon_button: Button
var _icon_edit := {} # Exact current entry/appearance, only while its picker is open.
var _down := {}
var _generation := 0
var _navigation := false
var _dismiss_after := 0
var _confirm := {}
var _popup: Panel
var _popup_blocker: Button
var _return_focus: WeakRef
var _popup_buttons := {}
var _popup_epoch := 0
var _poll := 0.0
var _size := Vector2.ZERO
var _scale := -1.0
func bind(game_shell: RefCounted) -> void: shell = game_shell
func capabilities() -> Dictionary: return {"contract":"spellbook-view-v2","targets":TARGETS}
func _ready() -> void:
	name = "Spellbook"; z_index = 25; mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); hide(); shell.core.retiring.connect(retire)
func active() -> bool: return not layer.is_empty() and shell.windows.top().get("id") == layer
func phrase(group: String, key: String) -> String:
	var fallback: String = profile[group][key]
	if built_in: return fallback
	var p: RefCounted = shell.host.controller.providers.presentation
	var read: Dictionary = preload("res://scripts/data/text_catalog.gd").lookup(shell.core.magic.definitions,"spellbook",group+"."+key,p.locale)
	if not read.ok or (read.get("resolved_locale") == "en" and str(read.get("winner",{}).get("provider","")).begins_with("@shipped/")): return fallback
	return preload("res://scripts/save/presentation.gd").literal(read.tokens,{})
func open() -> Dictionary:
	if not layer.is_empty() or shell.core.busy() or not shell.core.snapshot().ready: return {"ok":false,"kind":"busy"}
	var top: Dictionary = shell.windows.top()
	if not top.is_empty() and top.get("window") not in ["character-sheet","inventory"]: return {"ok":false,"kind":"busy"}
	var read: Dictionary = shell.core.magic.browse(shell.core.snapshot().session,shell.core.player_actor)
	if not read.ok: return read
	var p: Dictionary = preload("res://scripts/data/spellbook_profile.gd").new().built_in() if built_in else shell.core.magic.definitions.query("ui.spellbook","profiles","default")
	if not p.ok: return p
	var opened: Dictionary = shell.windows.open("spellbook",read.session,{"hide_hud":true})
	if opened.kind != "applied": return {"ok":false,"kind":opened.kind}
	layer = opened.id; scope = read.session; model = read; profile = p.record.value
	_inventory_origin = top.id if top.get("window") == "inventory" else ""
	_filtered_entry = ""; selected = ""; intent.clear(); notice = ""; sort_mode = "manual"; _navigation = false; _down.clear()
	for physical: Dictionary in shell.action_input.physical_down(): _down["%s:%d" % [physical.kind,physical.code]] = true
	_sort_cursor = profile.sorts.find("manual")
	show(); rebuild()
	if not _rows.is_empty(): highlight(_rows[0].id)
	return {"ok":true}
func presented() -> void:
	shell.host.controller.providers.spellbook_art.play(shell.host,"open")
func clear() -> void:
	_filtered_entry = ""; _generation += 1; layer = ""; scope = ""; model.clear(); profile.clear(); selected = ""; intent.clear(); _confirm.clear(); _rows.clear(); buttons.clear(); _icons.clear(); _down.clear(); hide()
	_inventory_origin = ""
	built_in = false
	notice = ""; sort_mode = "manual"
	_row_indexes.clear(); _unaffordable.clear(); _palette.clear(); _hovered = -1; _icon_edit.clear(); _icon_button = null; _cost_stamp = ""
	if is_instance_valid(_canvas): _canvas.hide(); _canvas.queue_free()
	_canvas = null; _list = null; _details = null; _popup = null; _popup_blocker = null; _return_focus = null; _popup_buttons.clear(); _effect_buttons.clear(); _quotes.clear(); _list_arrows.clear(); _scroller = null
func close() -> void:
	if not active(): return
	shell.host.controller.providers.spellbook_art.play(shell.host,"close")
	shell.windows.close(layer,true); clear(); shell.action_input.native_handoff(); shell.schedule_render()
func retire(session: String) -> void:
	if scope == session: clear()
func back() -> void:
	if is_instance_valid(_popup): dismiss()
	else: close()
func modal() -> bool: return is_instance_valid(_popup)
func copy(key: String, fallback: String) -> String:
	return Copy.text(shell.core.magic.definitions,shell.host.controller.providers.presentation.locale,key,fallback)
func r(field: String) -> Rect2:
	var v: Array = profile.fields[field]; return Rect2(v[0],v[1],v[2],v[3])
func display(value: String) -> Dictionary:
	var font: Font = shell.host.controller.providers.creation_art.popup_font(ThemeDB.fallback_font)
	for i in value.length():
		if value.unicode_at(i) not in [10,13,32] and not font.has_char(value.unicode_at(i)): return shell.host.controller.providers.presentation.literal(value,"small-ui")
	return {"text":value,"font":font}
func font_for(value: String) -> Font: return display(value).font
func set_ink(label: Label, value: String) -> void:
	var resolved := display(value); label.text = resolved.text; label.add_theme_font_override("font",resolved.font); label.tooltip_text = value
func ink(parent: Control, value: String, rect: Rect2, wrapped := false) -> Label:
	var label := Label.new(); label.add_theme_font_override("font",font_for(value)); label.add_theme_font_size_override("font_size",7)
	label.add_theme_color_override("font_color",Color("f3ef2c")); label.add_theme_color_override("font_shadow_color",Color("5d4d0c")); label.add_theme_constant_override("shadow_offset_x",1); label.add_theme_constant_override("shadow_offset_y",1)
	set_ink(label,value); label.position = rect.position; label.clip_text = true; label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrapped: label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label); label.size = rect.size; label.tooltip_text = value; return label
func rebuild() -> void:
	_generation += 1; buttons.clear(); _icons.clear(); _size = Vector2.ZERO; _scale = -1.0
	if is_instance_valid(_canvas): _canvas.hide(); _canvas.queue_free()
	_canvas = Control.new(); _canvas.size = Vector2(259,164)
	for field: Array in profile.fields.values(): _canvas.size.y = maxf(_canvas.size.y,field[1]+field[3])
	for control: Array in profile.controls.values(): _canvas.size.y = maxf(_canvas.size.y,control[1]+control[3])
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; add_child(_canvas)
	var shade := ColorRect.new(); shade.color = Color(0,0,0,0.5); shade.position = Vector2(-5000,-5000); shade.size = Vector2(10000,10000); _canvas.add_child(shade)
	var art: Dictionary = shell.host.controller.providers.spellbook_art.resolve("spellbook.frame")
	if art.ok:
		var frame := TextureRect.new(); frame.texture = art.texture; frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; frame.size = Vector2(259,164); frame.mouse_filter = Control.MOUSE_FILTER_IGNORE; _canvas.add_child(frame)
	else:
		var panel := ColorRect.new(); panel.color = Color("453c31"); panel.size = Vector2(259,164); _canvas.add_child(panel)
	_list = ItemList.new(); _list.position = r("list").position; _list.size = r("list").size; _list.fixed_column_width = int(_list.size.x)-15; _list.allow_reselect = true
	# Keep the native track and arrows, clipping the partial seventeenth row.
	if _list.size.y == 130: _list.size.y = 128
	_list.add_theme_font_size_override("font_size",7); _list.add_theme_font_override("font",font_for(str(model.entries)))
	_list.add_theme_color_override("guide_color",Color.TRANSPARENT)
	_palette = preload("res://scripts/data/spellbook_profile.gd").row_colors(profile)
	for pair in [["font_color","normal"],["font_selected_color","selected"],["font_hovered_color","hover"],["font_hovered_selected_color","selected_hover"]]: _list.add_theme_color_override(pair[0],Color(_palette[pair[1]]))
	_list.add_theme_constant_override("v_separation",1)
	var list_style := StyleBoxEmpty.new(); list_style.set_content_margin(SIDE_BOTTOM,0 if _list.size.y == 128 else 2); _list.add_theme_stylebox_override("panel",list_style)
	for state in ["selected","selected_focus","hovered","hovered_selected","hovered_selected_focus","cursor","cursor_unfocused"]: _list.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	var focus_style := StyleBoxFlat.new(); focus_style.bg_color = Color.TRANSPARENT; focus_style.border_color = Color("c4b751"); _list.add_theme_stylebox_override("focus",focus_style)
	_canvas.add_child(_list)
	var generation := _generation
	_list.gui_input.connect(func(event: InputEvent):
		if active() and generation == _generation and not modal() and event is InputEventMouseMotion: hover_row(_list.get_item_at_position(event.position,true)))
	_list.mouse_exited.connect(func():
		if generation == _generation: hover_row(-1))
	_list.item_selected.connect(func(index: int):
		if active() and generation == _generation and not modal() and index>=0 and index<_rows.size(): highlight(_rows[index].id))
	# Native item activation is a deliberate use; selection alone remains inspection.
	_list.item_activated.connect(func(index: int):
		if active() and generation == _generation and not modal():
			# Activation can close/free this GUI during the mouse-down event.
			# Claim that event before returning to the gameplay input context.
			_list.accept_event()
			if index>=0 and index<_rows.size() and _rows[index].id==selected: activate("ready"))
	build_list_scroll(generation)
	_name = ink(_canvas,"",r("name"))
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_name.mouse_filter = Control.MOUSE_FILTER_STOP
	_name.add_theme_color_override("font_shadow_color",Color("2c3c3c"))
	var mana_rect := r("magicka") if profile.fields.has("magicka") else Rect2(214,2,42,10)
	_magicka = ink(_canvas,"",mana_rect); _magicka.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_magicka.add_theme_color_override("font_shadow_color",Color("2c3c3c"))
	for kind in ["icon","target","element"]:
		var image := TextureRect.new(); image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; image.position = r(kind).position; image.size = r(kind).size
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE if kind == "icon" else Control.MOUSE_FILTER_STOP
		_canvas.add_child(image); _icons[kind] = image
		if kind != "icon":
			image.focus_entered.connect(show_hint.bind(image))
			image.focus_exited.connect(show_hint.bind(null))
	_icon_button = Button.new(); _icon_button.position = r("icon").position; _icon_button.size = r("icon").size
	for state in ["normal","hover","pressed","disabled","focus"]:
		var style := StyleBoxFlat.new(); style.bg_color = Color.TRANSPARENT; style.border_color = Color("c4b751"); style.set_border_width_all(0); _icon_button.add_theme_stylebox_override(state,style)
	_canvas.add_child(_icon_button)
	_icon_button.pressed.connect(func():
		if active() and generation == _generation and not modal(): choose_icon())
	_details = ScrollContainer.new(); _details.position = r("details").position; _details.size = r("details").size; _details.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; _canvas.add_child(_details)
	_notice = ink(_canvas,"",r("notice"),true)
	for id: String in profile.controls:
		if id == "ready": continue # Legacy v1 rectangle; activation is double-click / Enter / controller Confirm.
		var v: Array = profile.controls[id]; var button := Button.new(); button.position = Vector2(v[0],v[1]); button.clip_contents = true
		var title := phrase("labels",id)
		button.add_theme_font_size_override("font_size",7); button.add_theme_font_override("font",font_for(title))
		for state in ["normal","hover","pressed","disabled","focus"]:
			var style := StyleBoxFlat.new(); style.bg_color = Color("57534b") if id == "ready" else Color.TRANSPARENT; style.border_color = Color("c4b751"); style.set_border_width_all(0); button.add_theme_stylebox_override(state,style)
		_canvas.add_child(button); button.size = Vector2(v[2],v[3]); button.set_meta("accessible_label",title)
		# Preserve original stone/button pixels for the stock English captions.
		# Replaced/localized labels cover only the caption, never the frame border.
		if not shell.host.controller.providers.spellbook_art.caption_in_frame(art,id,v,title):
			var cover := TextureRect.new(); cover.position = Vector2(1,1); cover.size = button.size-Vector2(2,2); cover.mouse_filter = Control.MOUSE_FILTER_IGNORE; cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			if art.ok:
				var stone := AtlasTexture.new(); stone.atlas = art.texture
				var ratio: Vector2 = art.texture.get_size()/Vector2(259,164); stone.region = Rect2(Vector2(3,2)*ratio,Vector2(18,8)*ratio); cover.texture = stone
			button.add_child(cover)
			var caption := ink(button,title,Rect2(Vector2.ZERO,button.size)); caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			caption.tooltip_text = ""
			if caption.get_theme_font("font").get_string_size(caption.text,HORIZONTAL_ALIGNMENT_LEFT,-1,7).x > button.size.x or caption.get_line_count()*caption.get_line_height() > button.size.y:
				button.tooltip_text = title
		buttons[id] = button
		button.pressed.connect(func():
			if active() and generation == _generation and not modal(): activate(id))
	rebuild_rows(); refresh(); call_deferred("focus_list",_generation)
func focus_list(generation: int) -> void:
	if active() and generation == _generation and not modal() and is_instance_valid(_list): _list.grab_focus()
func build_list_scroll(generation: int) -> void:
	_list_arrows.clear()
	var native: VScrollBar = _list.get_v_scroll_bar()
	# ItemList retains scrolling/selection; its themed bar yields to the classic
	# narrow track and arrows at the edge of the authored list rectangle.
	native.modulate.a = 0; native.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var empty := ImageTexture.create_from_image(Image.create(1,1,false,Image.FORMAT_RGBA8))
	native.add_theme_stylebox_override("scroll",StyleBoxEmpty.new())
	for key in ["increment","decrement","increment_highlight","decrement_highlight"]: native.add_theme_icon_override(key,empty)
	_scroller = VScrollBar.new(); _scroller.position = r("list").position+Vector2(r("list").size.x-8,15); _scroller.size = Vector2(7,r("list").size.y-27)
	_scroller.add_theme_stylebox_override("scroll",StyleBoxEmpty.new())
	for key in ["increment","decrement","increment_highlight","decrement_highlight"]: _scroller.add_theme_icon_override(key,empty)
	for state in ["grabber","grabber_highlight","grabber_pressed"]:
		var thumb := StyleBoxFlat.new(); thumb.bg_color = Color("e6e6e6"); thumb.set_border_width_all(0); _scroller.add_theme_stylebox_override(state,thumb)
	_canvas.add_child(_scroller); _scroller.size.x = 7
	_scroller.hide()
	_scroller.value_changed.connect(func(value: float):
		if active() and generation == _generation and not modal(): native.value = value)
	native.changed.connect(sync_list_scroll.bind(generation)); native.value_changed.connect(func(_value: float): sync_list_scroll(generation))
	for direction: int in [-1,1]:
		var arrow := Button.new(); arrow.position = r("list").position+Vector2(r("list").size.x-9,-2 if direction == -1 else r("list").size.y-11); arrow.size = Vector2(9,16)
		for state in ["normal","hover","pressed","disabled","focus"]:
			var flat := StyleBoxFlat.new(); flat.bg_color = Color.TRANSPARENT; flat.border_color = Color("c4b751"); flat.set_border_width_all(0); arrow.add_theme_stylebox_override(state,flat)
		_canvas.add_child(arrow); _list_arrows.append(arrow)
		arrow.tooltip_text = copy("labels.previous_spell","Previous spell") if direction == -1 else copy("labels.next_spell","Next spell")
		arrow.pressed.connect(func():
			if not active() or generation != _generation or modal() or _rows.is_empty(): return
			var index: int = _row_indexes.get(selected,-1); index = clampi(index+direction,0,_rows.size()-1)
			highlight(_rows[index].id))
	sync_list_scroll.call_deferred(generation)
func sync_list_scroll(generation: int) -> void:
	if generation != _generation or not is_instance_valid(_list) or not is_instance_valid(_scroller): return
	var native: VScrollBar = _list.get_v_scroll_bar()
	_scroller.set_block_signals(true); _scroller.max_value = native.max_value; _scroller.page = native.page; _scroller.value = native.value; _scroller.set_block_signals(false)
	_scroller.visible = not _rows.is_empty() and native.max_value-native.min_value > native.page
	if not modal(): hover_row(_list.get_item_at_position(_list.get_local_mouse_position(),true) if _list.get_rect().has_point(_list.get_parent().get_local_mouse_position()) else -1)
func hover_row(index: int) -> void:
	if _hovered == index: return
	_hovered = index; refresh_row_colors()
func row_color(index: int) -> Color:
	var picked: bool = index >= 0 and index < _rows.size() and _rows[index].id == selected
	var key := "selected_hover" if picked and index == _hovered else "selected" if picked else "hover" if index == _hovered else "normal"
	var color := Color(_palette[key])
	if index >= 0 and index < _rows.size() and _unaffordable.get(_rows[index].id,false): color = color.lerp(Color(_palette.unaffordable),float(_palette.unaffordable_mix))
	return color
func refresh_row_colors() -> void:
	if not is_instance_valid(_list): return
	for index in mini(_rows.size(),_list.item_count): _list.set_item_custom_fg_color(index,row_color(index))
func rebuild_rows() -> void:
	var option: Dictionary = profile.get("views",{}).get(sort_mode,{})
	var order: String = option.get("sort",sort_mode)
	var column: String = option.get("display","normal")
	_rows = model.entries.duplicate()
	for field: String in option.get("filter",{}):
		_rows = _rows.filter(func(row: Dictionary): return row[field] in option.filter[field])
	_quotes.clear()
	for row: Dictionary in _rows:
		var captured: Dictionary = shell.core.magic.capture(scope,model.actor,row.id)
		_quotes[row.id] = shell.core.magic.current_quote(captured.intent) if captured.ok else captured
	if order == "cost":
		var priced := {}
		for row: Dictionary in _rows:
			var q: Dictionary = _quotes[row.id]
			if not q.ok: order = "manual"; notice = phrase("messages","cost_sort"); break
			priced[row.id] = int(q.get("release_cost",q.cost))
		if order == "cost": _rows.sort_custom(func(a: Dictionary,b: Dictionary): return priced[a.id] < priced[b.id] if priced[a.id] != priced[b.id] else a.id < b.id)
	if order in ["target","element"]:
		_rows.sort_custom(func(a: Dictionary,b: Dictionary): return a[order]<b[order] if a[order]!=b[order] else a.id<b.id)
	if order == "name": _rows.sort_custom(func(a: Dictionary,b: Dictionary):
		var comparison: int = a.name.naturalnocasecmp_to(b.name)
		return comparison < 0 if comparison != 0 else a.id < b.id)
	_list.clear()
	_row_indexes.clear(); _unaffordable.clear(); _hovered = -1
	var vital: Dictionary = shell.core.actors.vital_projection(scope,model.actor)
	for row: Dictionary in _rows:
		var quote: Dictionary = _quotes[row.id]
		var price := str(quote.cost) if quote.ok else "?"
		if quote.has("deferred_cost"):
			price = Copy.text(shell.core.magic.definitions,shell.host.controller.providers.presentation.locale,"identify.quote","{now:string:plain} now / {batch:string:plain} per batch",{"now":str(quote.release_cost),"batch":str(quote.deferred_cost)})
		var listed := str(quote.release_cost) if quote.has("deferred_cost") else price
		var line := listed+" - "+str(row.name)
		var tooltip := str(row.name)+" - "+price if quote.has("deferred_cost") else str(row.name)
		if column!="normal":
			var full := copy(column+"s."+row[column],str(row[column]).capitalize())
			var tag := copy("views."+sort_mode+"."+row[column],full)
			line = listed+" - ["+tag+"] "+str(row.name)
			tooltip += "\n"+full
		_list.add_item(display(line).text)
		_list.set_item_tooltip(_list.item_count-1,tooltip)
		_unaffordable[row.id] = not quote.ok or (vital.ok and int(quote.get("release_cost",quote.cost)) > int(vital.current.magicka))
		_row_indexes[row.id] = _list.item_count-1
	var found := -1
	for i in _rows.size():
		if _rows[i].id == selected: found = i
	if found < 0:
		if not selected.is_empty(): _filtered_entry = selected
		if not _filtered_entry.is_empty() and not model.entries.any(func(row): return row.id == _filtered_entry): _filtered_entry = ""
	if found<0 and _row_indexes.has(_filtered_entry): found = _row_indexes[_filtered_entry]
	var capture: Dictionary = shell.core.magic.capture(scope,model.actor,_rows[found].id) if found>=0 else {}
	if capture.get("ok",false) and (intent.is_empty() or capture.intent==intent):
		selected = capture.intent.entry
		intent = capture.intent
		_filtered_entry = ""
		_list.select(found)
		_list.ensure_current_is_visible()
	else:
		selected = ""
		intent.clear()
		_list.deselect_all()
	refresh_row_colors(); details()
	_cost_stamp = cost_stamp()
	sync_list_scroll.call_deferred(_generation)
func cost_stamp() -> String:
	var live: Dictionary = shell.core.actors.magic_context(scope,model.actor,preload("res://scripts/data/casting_rules.gd").SCHOOLS)
	var vital: Dictionary = shell.core.actors.vital_projection(scope,model.actor)
	return JSON.stringify([live.get("skills",{}),live.get("level",0),live.get("magicka",0),vital.get("maximum",{})])
func highlight(id: String) -> void:
	if modal() or not _row_indexes.has(id): return
	_filtered_entry = ""
	var captured: Dictionary = shell.core.magic.capture(scope,model.actor,id)
	if not captured.ok: notice = captured.get("reason",captured.kind); return
	selected = id; intent = captured.intent; notice = ""; details()
	if _row_indexes.has(id): _list.select(_row_indexes[id]); _list.ensure_current_is_visible()
	refresh_row_colors()
func detail_label(parent: Control, value: String, minimum_height: float) -> Label:
	var label := ink(parent,value,Rect2(0,0,r("details").size.x,minimum_height),true)
	label.custom_minimum_size = Vector2(0,minimum_height)
	# Scrollbar appearance can reduce the container's actual content width.
	# Refit on its resolved size so every wrapped line belongs to the scroll area.
	label.resized.connect(fit_detail_label.bind(label,minimum_height))
	fit_detail_label(label,minimum_height)
	return label
func fit_detail_label(label: Label, minimum_height: float) -> void:
	var count := maxi(1,label.get_line_count())
	var needed: float = count*label.get_line_height()+maxi(0,count-1)*label.get_theme_constant("line_spacing")
	var height := maxf(minimum_height,needed)
	if not is_equal_approx(label.custom_minimum_size.y,height): label.custom_minimum_size.y = height
func show_hint(image: Control) -> void:
	if not active() or not is_instance_valid(_notice): return
	var hint := image.tooltip_text if is_instance_valid(image) else ""
	set_ink(_notice,hint if not hint.is_empty() else notice_text())
	_notice.visible = not hint.is_empty() or not notice.is_empty() or not model.access.get("allowed",false) or model.entries.any(func(e: Dictionary): return e.controlled)

func details() -> void:
	for child in _details.get_children(): _details.remove_child(child); child.queue_free()
	_name.text = ""; _name.tooltip_text = ""; _effect_buttons.clear()
	var vital: Dictionary = shell.core.actors.vital_projection(scope,model.actor)
	set_ink(_magicka,"%d/%d" % [vital.current.magicka,vital.maximum.magicka] if vital.ok else "")
	_magicka.visible = profile.fields.has("magicka") # Legacy layouts retain their original full-width name field.
	for image in _icons.values():
		image.texture = null; image.tooltip_text = ""
		image.focus_mode = Control.FOCUS_NONE if intent.is_empty() or image == _icons.icon else Control.FOCUS_ALL
	_icon_button.text = ""
	_icon_button.tooltip_text = ""; _icon_button.set_meta("accessible_label","")
	# Keep the list as the safe focus anchor after forgetting or filtering.
	for button: Button in [buttons.forget,buttons.up,buttons.down,_icon_button]+_list_arrows:
		button.disabled = _rows.is_empty() if button in _list_arrows else intent.is_empty()
		if button.disabled and button.has_focus(): _list.grab_focus()
		button.focus_mode = Control.FOCUS_NONE if button.disabled else Control.FOCUS_ALL
	for arrow: Button in _list_arrows:
		arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE if arrow.disabled else Control.MOUSE_FILTER_STOP
	var lines := VBoxContainer.new(); lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL; lines.add_theme_constant_override("separation",10); _details.add_child(lines)
	if intent.is_empty():
		var message := phrase("messages","empty") if _rows.is_empty() else ""
		if not message.is_empty(): detail_label(lines,message,60)
	else:
		var spell: Dictionary = intent.settings
		set_ink(_name,spell.name)
		var art: RefCounted = shell.host.controller.providers.spellbook_art
		var chosen: Variant = _rows[_row_indexes[selected]].icon
		var icon_art: Dictionary = art.spell_icon(chosen)
		_icons.icon.texture = icon_art.get("texture")
		_icon_button.text = "" if icon_art.ok else "?"
		_icon_button.add_theme_font_override("font",font_for("?")); _icon_button.add_theme_font_size_override("font_size",7)
		_icon_button.tooltip_text = copy("labels.choose_icon","Select icon") if icon_art.ok else copy("labels.missing_icon","Spell icon unavailable; choose another icon.")
		_icon_button.set_meta("accessible_label",_icon_button.tooltip_text)
		_icons.target.texture = art.icon("target",Data.TARGETS.find(spell.target)); _icons.element.texture = art.icon("element",Data.ELEMENTS.find(spell.element))
		_icons.target.tooltip_text = copy("targets."+spell.target,spell.target.capitalize())
		_icons.element.tooltip_text = copy("elements."+spell.element,spell.element.capitalize())
		for e: Dictionary in spell.effects:
			var disclosed := Copy.heading(shell.core.magic.definitions,shell.host.controller.providers.presentation.locale,e)
			var button := Button.new(); button.custom_minimum_size = Vector2(0,28); button.clip_contents = true; button.tooltip_text = disclosed.label
			for state in ["normal","hover","pressed","disabled"]: button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
			var focus := StyleBoxFlat.new(); focus.bg_color = Color.TRANSPARENT; focus.border_color = Color("c4b751"); focus.set_border_width_all(0); button.add_theme_stylebox_override("focus",focus)
			lines.add_child(button)
			var caption: String = disclosed.caption
			var quote: Dictionary = _quotes[selected]
			if quote.get("delayed",{}).get(_effect_buttons.size()) == "identify":
				var price := Copy.text(shell.core.magic.definitions,shell.host.controller.providers.presentation.locale,"identify.quote","{now:string:plain} now / {batch:string:plain} per batch",{"now":str(quote.release_cost),"batch":str(quote.deferred_cost)})
				caption += "\n"+price
				button.tooltip_text += " - "+price
			var label := ink(button,caption,Rect2(0,0,r("details").size.x,28),true)
			label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); label.offset_top = 5
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
			label.add_theme_color_override("font_shadow_color",Color("2c3c3c"))
			label.max_lines_visible = 2; label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; label.add_theme_constant_override("line_spacing",5)
			button.set_meta("accessible_label",button.tooltip_text); _effect_buttons.append(button)
			var generation := _generation; var exact := intent.duplicate(true); var index: int = _effect_buttons.size()-1
			button.pressed.connect(func():
				if active() and generation == _generation and intent == exact and not modal(): inspect_effect(index))
	show_hint(null)
func notice_text() -> String:
	var reason: String = notice
	if reason.is_empty() and not model.access.get("allowed",false): reason = model.access.get("reason","")
	if reason.is_empty() and not intent.is_empty(): reason = phrase("messages","ready")
	if model.entries.any(func(e: Dictionary): return e.controlled): reason = phrase("messages","review")+"\n"+reason
	return reason
func activate(id: String) -> void:
	if not active() or modal(): return
	if id == "exit": close(); return
	if id == "sort":
		_sort_cursor = (_sort_cursor+1)%profile.sorts.size()
		var next: String = profile.sorts[_sort_cursor]
		sort_mode = next
		if profile.get("views",{}).has(next): notice = copy("views."+next,profile.views[next].caption)
		else: notice = "" if next=="cost" else phrase("messages",next)
		reload()
		shell.host.controller.providers.spellbook_art.play(shell.host,"edit")
		return
	if intent.is_empty(): return
	var result := {}
	match id:
		"ready": result = shell.core.magic.submit(intent.duplicate(true))
		"up","down": result = shell.core.magic.move(intent.duplicate(true),-1 if id == "up" else 1)
		"forget": confirm_forget(); return
	if result.is_empty(): return
	if id == "ready" and result.ok and result.get("kind") == "readied":
		var inventory_origin := _inventory_origin
		close()
		# Successful authoritative readiness returns through gameplay, including
		# an inventory opened from Character Sheet.
		if not inventory_origin.is_empty() and shell.windows.top().get("id") == inventory_origin:
			shell.inventory_view.close()
		if shell.character_view.active(): shell.character_view.close()
		shell.action_input.native_handoff()
		if not result.automatic: shell.core.casting.feedback(result.actor,result,result.handoff.session)
		else: shell.core.casting.automatic_handoff.call_deferred(result.handoff.duplicate(true))
		return
	notice = result.get("reason","")
	if id == "ready" and not result.ok:
		notice = Copy.casting_line(shell.core.magic.definitions,shell.host.controller.providers.presentation.locale,result.get("kind",""),notice)
	if result.ok and id in ["up","down"]: sort_mode = "manual"; _sort_cursor = profile.sorts.find("manual"); shell.host.controller.providers.spellbook_art.play(shell.host,"edit")
	reload()
func reload() -> void:
	var read: Dictionary = shell.core.magic.browse(scope,model.actor)
	if not read.ok: notice = read.get("reason","Required magic content unavailable."); set_ink(_notice,notice); return
	model = read; rebuild_rows()
func confirm_forget() -> void:
	if intent.source.protected: notice = phrase("messages","protected"); set_ink(_notice,notice_text()); return
	_confirm = intent.duplicate(true)
	prepare_popup()
	var generation := _generation; var exact := _confirm.duplicate(true); var epoch := _popup_epoch
	var options := []
	for id: String in ["yes","no"]:
		options.append({"id":id,"label":copy("labels."+id,id.capitalize()),"action":func():
			if not active() or generation != _generation or epoch != _popup_epoch or _confirm != exact or not modal(): return
			if id == "yes":
				var result: Dictionary = shell.core.magic.forget(exact,true); notice = result.get("reason","")
				if result.ok: shell.host.controller.providers.spellbook_art.play(shell.host,"edit")
			dismiss(); reload()})
	_popup = preload("res://scripts/ui/spellbook_popup.gd").build(self,phrase("messages","forget"),options)
	for button: Button in _popup.find_children("*","Button",false,false): _popup_buttons[str(button.name)] = button
	_popup_buttons.no.grab_focus()
func prepare_popup() -> void:
	_dismiss_after = 0
	_popup_epoch += 1
	var focused: Control = get_viewport().gui_get_focus_owner()
	_return_focus = weakref(focused) if focused != null else null
	for button: Button in buttons.values()+_effect_buttons+_list_arrows+[_icon_button]: button.disabled = true
	_list.focus_mode = Control.FOCUS_NONE
	_popup_blocker = Button.new(); _popup_blocker.position = Vector2(-1000,-1000); _popup_blocker.size = Vector2(2000,2000)
	for state in ["normal","hover","pressed","focus"]: _popup_blocker.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	_canvas.add_child(_popup_blocker)
	var generation := _generation; var epoch := _popup_epoch
	_popup_blocker.pressed.connect(func():
		if active() and generation == _generation and epoch == _popup_epoch and modal() and _confirm.is_empty() and Time.get_ticks_usec() >= _dismiss_after: dismiss())
func choose_icon() -> void:
	if not active() or modal() or intent.is_empty(): return
	_icon_edit = {"intent":intent.duplicate(true),"expected":preload("res://scripts/data/spell_icons.gd").canonical(_rows[_row_indexes[selected]].icon)}
	prepare_popup()
	var generation := _generation; var epoch := _popup_epoch; var exact := _icon_edit.duplicate(true)
	var apply := func(icon: Variant):
		if not active() or generation != _generation or epoch != _popup_epoch or _icon_edit != exact or not modal(): return
		var result: Dictionary = shell.core.magic.set_icon(exact.intent,exact.expected,icon)
		notice = result.get("reason","")
		if result.ok and result.changed: shell.host.controller.providers.spellbook_art.play(shell.host,"edit")
		dismiss(); reload()
	var cancel := func():
		if active() and generation == _generation and epoch == _popup_epoch and _icon_edit == exact and modal(): dismiss()
	_popup = preload("res://scripts/ui/spellbook_icon_picker.gd").build(self,apply,cancel)
	index_icon_picker()
	_popup.focus_choice()
func index_icon_picker() -> void:
	_popup_buttons.clear()
	if not is_instance_valid(_popup): return
	for button: Button in _popup.find_children("*","Button",true,false):
		if not button.is_queued_for_deletion(): _popup_buttons[str(button.name)] = button
## Callbacks live on this persistent view, with a weak picker and page scope.
## A delayed UI callback after popup destruction is a harmless rejection.
func icon_picker_action(picker: Control, epoch: int, callback: Callable) -> Callable:
	var weak: WeakRef = weakref(picker)
	return func():
		var window: Control = weak.get_ref()
		if not is_instance_valid(window) or not active() or _popup != window or window.is_queued_for_deletion() or (epoch >= 0 and window._epoch != epoch): return
		callback.call()
func icon_pack_action(picker: Control) -> Callable:
	var weak: WeakRef = weakref(picker)
	return func(index: int):
		var window: Control = weak.get_ref()
		if is_instance_valid(window) and active() and _popup == window and not window.is_queued_for_deletion(): window.select_pack(index)
func inspect_effect(index: int) -> void:
	if not active() or modal() or intent.is_empty() or index < 0 or index >= intent.settings.effects.size(): return
	var disclosed := Copy.describe(shell.core.magic.definitions,shell.host.controller.providers.presentation.locale,intent.settings.effects[index],intent.settings.target)
	prepare_popup()
	_popup = preload("res://scripts/ui/spellbook_popup.gd").build(self,disclosed.description,[])
	_dismiss_after = Time.get_ticks_usec()+83333
	var exact: Panel = _popup; var generation := _generation
	var close_on_click := func(event: InputEvent):
		if event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT and active() and generation == _generation and _popup == exact and Time.get_ticks_usec() >= _dismiss_after: dismiss()
	_popup.gui_input.connect(close_on_click)
	var scroll: ScrollContainer = _popup.get_meta("scroll")
	scroll.gui_input.connect(close_on_click)
	_popup_blocker.grab_focus()
func dismiss() -> void:
	_popup_epoch += 1
	_confirm.clear(); _icon_edit.clear()
	if is_instance_valid(_popup): _popup.hide(); _popup.queue_free()
	if is_instance_valid(_popup_blocker): _popup_blocker.hide(); _popup_blocker.queue_free()
	_popup = null; _popup_blocker = null; _popup_buttons.clear()
	for button: Button in buttons.values()+_effect_buttons+_list_arrows+[_icon_button]:
		if is_instance_valid(button): button.disabled = false
	_list.focus_mode = Control.FOCUS_ALL
	var focused: Control = _return_focus.get_ref() if _return_focus != null else null
	if is_instance_valid(focused) and focused.is_inside_tree(): focused.grab_focus()
	else: _list.grab_focus()
	_return_focus = null
func refresh() -> void:
	if not is_instance_valid(_canvas): return
	var area := get_viewport_rect().size; var scale_: float = shell.host.controller.providers.view_composition.effective_ui_scale()
	if area == _size and scale_ == _scale: return
	_size = area; _scale = scale_
	var fit := minf(area.x/320.0,area.y/240.0); var factor := minf(fit*scale_,fit)
	_canvas.scale = Vector2(factor,factor*1.2)
	var centered_height: float = 164 if _canvas.size.y <= 182 else _canvas.size.y
	_canvas.position = ((area-Vector2(259,centered_height)*_canvas.scale)/2).floor()
func _process(delta: float) -> void:
	if layer.is_empty(): return
	if shell.core.snapshot().session != scope: retire(scope); return
	visible = active() and shell.quit_phase.is_empty() and not shell.core.busy()
	if not visible: return
	refresh(); _poll += delta
	if _poll >= 0.25 and not modal():
		_poll = 0; var read: Dictionary = shell.core.magic.revision(scope,model.actor)
		if read.ok:
			if read.revision != model.revision or read.access != model.access or read.content != model.content: reload()
			var stamp: String = cost_stamp()
			if stamp != _cost_stamp:
				_cost_stamp = stamp
				rebuild_rows()
		else: notice = read.get("reason","Required content unavailable."); set_ink(_notice,notice)
func route(event: InputEvent) -> bool:
	if not active() or shell.core.busy() or not shell.quit_phase.is_empty(): return false
	if event is InputEventMouseMotion or event is InputEventMouseButton: _navigation = false
	elif event is InputEventKey and event.pressed and event.physical_keycode in [KEY_TAB,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]: _navigation = true
	elif event is InputEventJoypadButton and event.pressed: _navigation = true
	for button: Button in buttons.values()+_effect_buttons+_list_arrows+[_icon_button]+_popup_buttons.values(): button.get_theme_stylebox("focus").set_border_width_all(1 if _navigation else 0)
	_list.get_theme_stylebox("focus").set_border_width_all(1 if _navigation else 0)
	var v: Dictionary = shell.action_input.physical_binding(event)
	if v.is_empty(): return false
	var identity := "%s:%d" % [v.kind,v.code]
	if not v.pressed: _down.erase(identity); return false
	if v.echo or _down.has(identity): return true
	if v.kind != "mouse" or v.code not in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]: _down[identity] = true
	var action: String = v.action
	if v.kind in ["button","trigger"]:
		var ui: String = shell.host.controller.controls.resolve_ui(v.kind,v.code)
		if not ui.is_empty(): action = ui
	if modal() and not _icon_edit.is_empty() and _popup.pack_selector.get_popup().visible: return false
	if action in ["ui_back","spellbook"] or (v.kind == "key" and v.code == KEY_ESCAPE): back(); return true
	var focused: Control = get_viewport().gui_get_focus_owner()
	if modal():
		if not _icon_edit.is_empty(): return route_icon_picker(event,v,action,focused)
		if (v.kind == "key" and v.code in [KEY_PAGEUP,KEY_PAGEDOWN,KEY_UP,KEY_DOWN]) or (v.kind == "button" and v.code in [JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN]):
			var scroll: ScrollContainer = _popup.get_meta("scroll")
			var step := maxi(7,int(scroll.size.y)-7) if v.code in [KEY_PAGEUP,KEY_PAGEDOWN] else 14
			scroll.scroll_vertical += -step if v.code in [KEY_PAGEUP,KEY_UP,JOY_BUTTON_DPAD_UP] else step
			return true
		if action == "ui_confirm" or (v.kind == "key" and v.code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]):
			if _confirm.is_empty(): dismiss()
			elif focused is Button and focused in _popup_buttons.values(): focused.pressed.emit()
			return true
		if (v.kind == "key" and v.code in [KEY_TAB,KEY_LEFT,KEY_RIGHT]) or (v.kind == "button" and v.code in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT]):
			if not _popup_buttons.is_empty():
				var next: Button = _popup_buttons.no if focused == _popup_buttons.yes else _popup_buttons.yes
				next.grab_focus()
			return true
		return v.kind != "mouse"
	if v.kind == "button" and v.code in [JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT]:
		if focused == _list and v.code in [JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN] and _confirm.is_empty() and not _rows.is_empty():
			var current := _list.get_selected_items(); var index: int = current[0] if not current.is_empty() else -1
			index = clampi(index+(-1 if v.code == JOY_BUTTON_DPAD_UP else 1),0,_rows.size()-1)
			_list.select(index); _list.ensure_current_is_visible(); highlight(_rows[index].id)
		elif focused != null:
			var side: Side = {JOY_BUTTON_DPAD_UP:SIDE_TOP,JOY_BUTTON_DPAD_DOWN:SIDE_BOTTOM,JOY_BUTTON_DPAD_LEFT:SIDE_LEFT,JOY_BUTTON_DPAD_RIGHT:SIDE_RIGHT}[v.code]
			var next: Control = focused.find_valid_focus_neighbor(side)
			if next != null and _canvas.is_ancestor_of(next): next.grab_focus()
		return true
	if action == "ui_confirm" or (v.kind == "key" and v.code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]):
		if focused in _icons.values(): return true
		if focused is Button and _canvas.is_ancestor_of(focused): focused.pressed.emit()
		elif _confirm.is_empty(): activate("ready")
		return true
	return false
func route_icon_picker(event: InputEvent, physical: Dictionary, action: String, focused: Control) -> bool:
	if _popup.pack_selector.get_popup().visible: return false
	if action == "ui_confirm" or (physical.kind == "key" and physical.code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]):
		if focused is Button and focused in _popup_buttons.values(): focused.pressed.emit()
		return true
	var side: int = -1
	if physical.kind == "key": side = {KEY_UP:SIDE_TOP,KEY_DOWN:SIDE_BOTTOM,KEY_LEFT:SIDE_LEFT,KEY_RIGHT:SIDE_RIGHT}.get(physical.code,-1)
	elif physical.kind == "button": side = {JOY_BUTTON_DPAD_UP:SIDE_TOP,JOY_BUTTON_DPAD_DOWN:SIDE_BOTTOM,JOY_BUTTON_DPAD_LEFT:SIDE_LEFT,JOY_BUTTON_DPAD_RIGHT:SIDE_RIGHT}.get(physical.code,-1)
	if side >= 0 and focused != null:
		_popup.navigate(side,focused)
		return true
	if physical.kind == "key" and physical.code == KEY_TAB:
		var choices: Array = _popup_buttons.values().filter(func(button: Button): return not button.disabled and button.focus_mode != Control.FOCUS_NONE); var index: int = choices.find(focused)
		choices[posmod(index+(-1 if event.shift_pressed else 1),choices.size())].grab_focus()
		return true
	return physical.kind != "mouse"
