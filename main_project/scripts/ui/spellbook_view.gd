extends Control
## UI stores only the current highlight, sort and exact pending forget prompt.
const TARGETS := ["list","details","name","icon","target","element","notice","forget","up","sort","down","ready","exit"]
const Data = preload("res://scripts/magic/definitions.gd")
var shell: RefCounted
var layer := ""
var scope := ""
var model := {}
var profile := {}
var buttons := {}
var selected := ""
var _cost_stamp := ""
var intent := {}
var sort_mode := "manual"
var _sort_cursor := 0
var notice := ""
var _canvas: Control
var _list: ItemList
var _details: ScrollContainer
var _notice: Label
var _name: Label
var _icons := {}
var _rows: Array = []
var _row_indexes := {}
var _down := {}
var _generation := 0
var _navigation := false
var _confirm := {}
var _popup: PanelContainer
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
	var p: RefCounted = shell.host.controller.providers.presentation
	var read: Dictionary = preload("res://scripts/data/text_catalog.gd").lookup(shell.core.magic.definitions,"spellbook",group+"."+key,p.locale)
	if not read.ok or (read.get("resolved_locale") == "en" and str(read.get("winner",{}).get("provider","")).begins_with("@shipped/")): return fallback
	return preload("res://scripts/save/presentation.gd").literal(read.tokens,{})
func open() -> Dictionary:
	if not layer.is_empty() or shell.core.busy() or not shell.core.snapshot().ready: return {"ok":false,"kind":"busy"}
	var top: Dictionary = shell.windows.top()
	if not top.is_empty() and top.get("window") != "character-sheet": return {"ok":false,"kind":"busy"}
	var read: Dictionary = shell.core.magic.browse(shell.core.snapshot().session,shell.core.player_actor)
	if not read.ok: return read
	var p: Dictionary = shell.core.magic.definitions.query("ui.spellbook","profiles","default")
	if not p.ok: return p
	var opened: Dictionary = shell.windows.open("spellbook",read.session,{"hide_hud":true})
	if opened.kind != "applied": return {"ok":false,"kind":opened.kind}
	layer = opened.id; scope = read.session; model = read; profile = p.record.value
	selected = ""; intent.clear(); notice = ""; sort_mode = "manual"; _navigation = false; _down.clear()
	for physical: Dictionary in shell.action_input.physical_down(): _down["%s:%d" % [physical.kind,physical.code]] = true
	_sort_cursor = profile.sorts.find("manual")
	show(); rebuild(); shell.host.controller.providers.spellbook_art.play(shell.host,"open")
	return {"ok":true}
func clear() -> void:
	_generation += 1; layer = ""; scope = ""; model.clear(); profile.clear(); selected = ""; intent.clear(); _confirm.clear(); _rows.clear(); buttons.clear(); _icons.clear(); _down.clear(); hide()
	notice = ""; sort_mode = "manual"
	_row_indexes.clear()
	if is_instance_valid(_canvas): _canvas.hide(); _canvas.queue_free()
	_canvas = null; _list = null; _details = null; _popup = null
func close() -> void:
	if not active(): return
	shell.host.controller.providers.spellbook_art.play(shell.host,"close")
	shell.windows.close(layer,true); clear(); shell.action_input.native_handoff(); shell.schedule_render()
func retire(session: String) -> void:
	if scope == session: clear()
func back() -> void:
	if not _confirm.is_empty(): dismiss()
	else: close()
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
	_canvas = Control.new(); _canvas.size = Vector2(259,200); _canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; add_child(_canvas)
	var shade := ColorRect.new(); shade.color = Color(0,0,0,0.75); shade.position = Vector2(-5000,-5000); shade.size = Vector2(10000,10000); _canvas.add_child(shade)
	var art: Dictionary = shell.host.controller.providers.spellbook_art.resolve("spellbook.frame")
	if art.ok:
		var frame := TextureRect.new(); frame.texture = art.texture; frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; frame.size = Vector2(259,164); frame.mouse_filter = Control.MOUSE_FILTER_IGNORE; _canvas.add_child(frame)
	else:
		var panel := ColorRect.new(); panel.color = Color("453c31"); panel.size = Vector2(259,164); _canvas.add_child(panel)
	_list = ItemList.new(); _list.position = r("list").position; _list.size = r("list").size; _list.fixed_column_width = int(_list.size.x)-15; _list.allow_reselect = true
	_list.add_theme_font_size_override("font_size",7); _list.add_theme_font_override("font",font_for(str(model.entries)))
	_list.add_theme_color_override("font_color",Color("f3ef2c")); _list.add_theme_color_override("font_selected_color",Color.WHITE)
	_list.add_theme_constant_override("v_separation",0)
	var list_style := StyleBoxFlat.new(); list_style.bg_color = Color("211d16"); _list.add_theme_stylebox_override("panel",list_style)
	var focus_style := StyleBoxFlat.new(); focus_style.bg_color = Color.TRANSPARENT; focus_style.border_color = Color("c4b751"); _list.add_theme_stylebox_override("focus",focus_style)
	_canvas.add_child(_list)
	var generation := _generation
	_list.item_selected.connect(func(index: int):
		if active() and generation == _generation and _confirm.is_empty(): highlight(_rows[index].id))
	# Native item activation is a deliberate use; selection alone remains inspection.
	_list.item_activated.connect(func(_index: int):
		if active() and generation == _generation and _confirm.is_empty(): activate("ready"))
	_name = ink(_canvas,"",r("name"))
	for kind in ["icon","target","element"]:
		var image := TextureRect.new(); image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; image.position = r(kind).position; image.size = r(kind).size; image.mouse_filter = Control.MOUSE_FILTER_IGNORE; _canvas.add_child(image); _icons[kind] = image
	_details = ScrollContainer.new(); _details.position = r("details").position; _details.size = r("details").size; _details.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; _canvas.add_child(_details)
	_notice = ink(_canvas,"",r("notice"),true)
	for id: String in profile.controls:
		var v: Array = profile.controls[id]; var button := Button.new(); button.position = Vector2(v[0],v[1]); button.clip_contents = true
		button.add_theme_font_size_override("font_size",7); button.add_theme_font_override("font",font_for(phrase("labels",id)))
		for state in ["normal","hover","pressed","disabled","focus"]:
			var style := StyleBoxFlat.new(); style.bg_color = Color("57534b") if id == "ready" else Color.TRANSPARENT; style.border_color = Color("c4b751"); style.set_border_width_all(0); button.add_theme_stylebox_override(state,style)
		_canvas.add_child(button); button.size = Vector2(v[2],v[3]); button.tooltip_text = phrase("labels",id); button.set_meta("accessible_label",button.tooltip_text)
		# Cover baked captions so localization and targeted labels always win.
		var cover := ColorRect.new(); cover.color = Color("57534b"); cover.size = button.size; cover.mouse_filter = Control.MOUSE_FILTER_IGNORE; button.add_child(cover)
		var caption := ink(button,phrase("labels",id),Rect2(Vector2.ZERO,button.size)); caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		buttons[id] = button
		button.pressed.connect(func():
			if active() and generation == _generation and _confirm.is_empty(): activate(id))
	rebuild_rows(); refresh(); call_deferred("focus_list",_generation)
func focus_list(generation: int) -> void:
	if active() and generation == _generation and _confirm.is_empty() and is_instance_valid(_list): _list.grab_focus()
func rebuild_rows() -> void:
	_rows = model.entries.duplicate(true)
	if sort_mode == "cost":
		var priced := {}
		for row: Dictionary in _rows:
			var captured: Dictionary = shell.core.magic.capture(scope,model.actor,row.id)
			var q: Dictionary = shell.core.magic.current_quote(captured.intent) if captured.ok else captured
			if not q.ok: sort_mode = "manual"; notice = phrase("messages","cost_sort"); break
			priced[row.id] = int(q.cost)
		if sort_mode == "cost": _rows.sort_custom(func(a: Dictionary,b: Dictionary): return priced[a.id] < priced[b.id] if priced[a.id] != priced[b.id] else a.id < b.id)
	if sort_mode == "name": _rows.sort_custom(func(a: Dictionary,b: Dictionary):
		var comparison: int = a.name.naturalnocasecmp_to(b.name)
		return comparison < 0 if comparison != 0 else a.id < b.id)
	_list.clear()
	_row_indexes.clear()
	for row: Dictionary in _rows:
		_list.add_item(display(row.name).text); _list.set_item_tooltip(_list.item_count-1,row.name)
		_row_indexes[row.id] = _list.item_count-1
	var found := -1
	for i in _rows.size():
		if _rows[i].id == selected: found = i
	if found >= 0: _list.select(found); _list.ensure_current_is_visible()
	else: selected = ""; intent.clear()
	details()
func highlight(id: String) -> void:
	var captured: Dictionary = shell.core.magic.capture(scope,model.actor,id)
	if not captured.ok: notice = captured.get("reason",captured.kind); return
	selected = id; intent = captured.intent; notice = ""; details()
	if _row_indexes.has(id): _list.select(_row_indexes[id]); _list.ensure_current_is_visible()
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
func details() -> void:
	for child in _details.get_children(): _details.remove_child(child); child.queue_free()
	_name.text = ""
	for image in _icons.values(): image.texture = null
	var lines := VBoxContainer.new(); lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL; lines.add_theme_constant_override("separation",8); _details.add_child(lines)
	if intent.is_empty():
		detail_label(lines,phrase("messages","empty") if _rows.is_empty() else "Select a spell to inspect.",60)
	else:
		var spell: Dictionary = intent.settings
		set_ink(_name,spell.name)
		var art: RefCounted = shell.host.controller.providers.spellbook_art
		_icons.icon.texture = art.icon("icon",int(spell.icon)); _icons.target.texture = art.icon("target",Data.TARGETS.find(spell.target)); _icons.element.texture = art.icon("element",Data.ELEMENTS.find(spell.element))
		_icons.target.tooltip_text = spell.target; _icons.element.tooltip_text = spell.element
		var quote: Dictionary = shell.core.magic.current_quote(intent)
		detail_label(lines,str(quote.cost) if quote.ok else phrase("messages","cost"),20)
		for e: Dictionary in spell.effects:
			var read: Dictionary = shell.core.magic.definitions.point_query(Data.DOMAIN,{"op":"effect","id":e.effect})
			var value: String = read.record.value.label if read.ok else e.effect
			for component: String in e.settings:
				var s: Dictionary = e.settings[component]
				value += "\n"+component.capitalize()+": "+("%d–%d + %d–%d / %d" % [s.base_min,s.base_max,s.plus_min,s.plus_max,s.per_level] if component == "magnitude" else "%d + %d / %d" % [s.base,s.plus,s.per_level])
			detail_label(lines,value,45)
	set_ink(_notice,notice_text())
func notice_text() -> String:
	var reason: String = notice
	if reason.is_empty(): reason = model.access.get("reason","") if not model.access.get("allowed",false) else phrase("messages","ready")
	if model.entries.any(func(e: Dictionary): return e.controlled): reason = phrase("messages","review")+"\n"+reason
	return reason
func activate(id: String) -> void:
	if not active() or not _confirm.is_empty(): return
	if id == "exit": close(); return
	if id == "sort":
		_sort_cursor = (_sort_cursor+1)%profile.sorts.size()
		var next: String = profile.sorts[_sort_cursor]
		sort_mode = next; notice = "" if next == "cost" else phrase("messages",next); rebuild_rows(); shell.host.controller.providers.spellbook_art.play(shell.host,"edit"); return
	if intent.is_empty(): return
	var result := {}
	match id:
		"ready": result = shell.core.magic.submit(intent.duplicate(true))
		"up","down": result = shell.core.magic.move(intent.duplicate(true),-1 if id == "up" else 1)
		"forget": confirm_forget(); return
	if result.is_empty(): return
	if id == "ready" and result.ok and result.get("kind") == "readied":
		close()
		# Successful authoritative readiness returns through gameplay, including
		# Character Sheet origin; held menu activation is quarantined first.
		if shell.character_view.active(): shell.character_view.close()
		shell.action_input.native_handoff()
		shell.core.casting.automatic_handoff.call_deferred(result.handoff.duplicate(true))
		return
	notice = result.get("reason","")
	if result.ok and id in ["up","down"]: sort_mode = "manual"; _sort_cursor = profile.sorts.find("manual"); shell.host.controller.providers.spellbook_art.play(shell.host,"edit")
	reload()
func reload() -> void:
	var read: Dictionary = shell.core.magic.browse(scope,model.actor)
	if not read.ok: notice = read.get("reason","Required magic content unavailable."); set_ink(_notice,notice); return
	model = read; rebuild_rows()
func confirm_forget() -> void:
	if intent.source.protected: notice = phrase("messages","protected"); set_ink(_notice,notice_text()); return
	_confirm = intent.duplicate(true)
	_popup = PanelContainer.new(); _popup.position = Vector2(20,45); _popup.size = Vector2(219,90); _canvas.add_child(_popup)
	var box := VBoxContainer.new(); _popup.add_child(box)
	var label := ink(box,phrase("messages","forget")+"\n"+intent.settings.name,Rect2(0,0,210,35),true); label.custom_minimum_size = Vector2(210,35)
	var generation := _generation; var exact := _confirm.duplicate(true)
	for choice in [true,false]:
		var button := Button.new(); button.text = "Confirm" if choice else "Back"; button.add_theme_font_size_override("font_size",7); box.add_child(button)
		button.pressed.connect(func():
			if not active() or generation != _generation or _confirm != exact: return
			if choice:
				var result: Dictionary = shell.core.magic.forget(exact,true); notice = result.get("reason","")
				if result.ok: shell.host.controller.providers.spellbook_art.play(shell.host,"edit")
			dismiss(); reload())
	box.get_child(1).grab_focus()
func dismiss() -> void:
	_confirm.clear()
	if is_instance_valid(_popup): _popup.hide(); _popup.queue_free()
	_popup = null; _list.grab_focus()
func refresh() -> void:
	if not is_instance_valid(_canvas): return
	var area := get_viewport_rect().size; var scale_: float = shell.host.controller.providers.view_composition.effective_ui_scale()
	if area == _size and scale_ == _scale: return
	_size = area; _scale = scale_
	var fit := minf(area.x/320.0,area.y/240.0); var factor := minf(fit*scale_,fit)
	_canvas.scale = Vector2(factor,factor*1.2); _canvas.position = (area-Vector2(259,240)*factor)/2
func _process(delta: float) -> void:
	if layer.is_empty(): return
	if shell.core.snapshot().session != scope: retire(scope); return
	visible = active() and shell.quit_phase.is_empty() and not shell.core.busy()
	if not visible: return
	refresh(); _poll += delta
	if _poll >= 0.25 and _confirm.is_empty():
		_poll = 0; var read: Dictionary = shell.core.magic.revision(scope,model.actor)
		if read.ok:
			if read.revision != model.revision or read.access != model.access or read.content != model.content: reload()
			var live: Dictionary = shell.core.actors.magic_context(scope,model.actor,preload("res://scripts/data/casting_rules.gd").SCHOOLS)
			var stamp: String = JSON.stringify(live.get("skills",{}))
			if stamp != _cost_stamp:
				_cost_stamp = stamp
				if sort_mode == "cost": rebuild_rows()
				else: details()
		else: notice = read.get("reason","Required content unavailable."); set_ink(_notice,notice)
func route(event: InputEvent) -> bool:
	if not active() or shell.core.busy() or not shell.quit_phase.is_empty(): return false
	if event is InputEventMouseMotion or event is InputEventMouseButton: _navigation = false
	elif event is InputEventKey and event.pressed and event.physical_keycode in [KEY_TAB,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]: _navigation = true
	elif event is InputEventJoypadButton and event.pressed: _navigation = true
	for button: Button in buttons.values(): button.get_theme_stylebox("focus").set_border_width_all(1 if _navigation else 0)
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
	if action in ["ui_back","spellbook"] or (v.kind == "key" and v.code == KEY_ESCAPE): back(); return true
	var focused: Control = get_viewport().gui_get_focus_owner()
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
		if focused is Button and _canvas.is_ancestor_of(focused): focused.pressed.emit()
		elif _confirm.is_empty(): activate("ready")
		return true
	return false
