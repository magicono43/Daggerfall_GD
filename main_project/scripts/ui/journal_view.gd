extends "res://scripts/ui/reading_view.gd"
## One projection per browsing lifetime. Only search visits all categories.
## Navigation retains stable keys. A modal never borrows the parent's input.
const SEARCH_SOURCES := ["active","history","notebook"]
const HOT := Data.JOURNAL_KEYS
var journal: RefCounted
var sheet_layer := ""
var character := ""
var ticket := -1
var tab := "active"
var query := ""
var results := false
var keys := []
var selected := 0
var offset := 0
var lines := []
var visible_text := ""
var _record := {}
var _labels := {}
var _profile := {}
var _stamp := []
var _visit := -1
var _focus := "body"
var _frames := preload("res://scripts/ui/navigation_frame.gd").new()
var _advances := PackedFloat32Array()
var _search := false
var _moving := {}
var _note_heading: Button
var _field: LineEdit
var _dialog: Control
var _error: Label
var _ok: Button
var _cancel: Button
var _edit := {}
var _abandon := {}
var _epoch := 0
var _pressed := []
var _exit_key := ""
var _more := false
var _composed := -10
var _composing := false
var layouts := 0
var _clock_second := -1
var _map_notice: Label

func _text(id: String) -> String:
	if id=="body": return _text(tab)
	if id=="shortcut": return _text(_profile.shortcut)
	if not _labels.has(id): _labels[id] = journal.caption(id)
	return _labels[id]

func valid_parent() -> bool:
	if shell==null or journal.view!=self or not journal.current(scope,character,ticket) or shell.core.world.spatial._transition!=_visit: return false
	var layers: Array = shell.windows.layers()
	var i := int(sheet_layer!="")
	return layers.size()>i and layers[i].id==layer and (i==0 or layers[0].id==sheet_layer)

func current() -> bool:
	return active() and _allowed() and valid_parent()

func _allowed() -> bool:
	return shell!=null and not shell.core.busy() and shell.quit_phase=="" and not shell.core._save_capture and not shell.core.world.crossing.busy() and shell.core.snapshot().status=="alive"

func browse(game: RefCounted, source: RefCounted, start: String, sheet: Control, builtin := false) -> Dictionary:
	name = "Journal"
	shell = game
	journal = source
	tab = start
	if sheet!=null: sheet_layer = sheet.layer
	var c: RefCounted = game.core
	scope = c.gates.session
	character = c.saves.current_character()
	ticket = c.actors.definitions.content_ticket()
	_visit = c.world.spatial._transition
	var providers: RefCounted = game.host.controller.providers
	_locale = providers.presentation.locale
	_fonts(providers.creation_art,true)
	# Classic ASCII advances are independent of the note and language.
	_advances.resize(127)
	for code in range(32,127): _advances[code] = _font.get_char_size(code,_size(_font)).x
	var config: Dictionary = c.items.definitions.point_query(Data.DOMAIN,{"op":"journal"})
	if not builtin: _profile = config.get("profile",{})
	if _profile.has("body"): _body = _rect(_profile.body)
	for key in ["ink","paper","shadow","highlight"]:
		if _profile.has(key): _colors[key] = Color(_profile[key])
	if not _colors.has("highlight") and _colors.get("paper") == Color.WHITE:
		_colors.highlight = _colors.get("ink",INK)
	if not builtin and _profile.get("view")!="paper":
		var frame: Dictionary = providers.inventory_art.resolve("reading.notebook")
		if not frame.ok or frame.texture.get_width()*5!=frame.texture.get_height()*8:
			var provider := str(frame.get("provenance",{}).get("provider",config.get("provider","reading.notebook")))
			return {"ok":false,"kind":"layout","provider":provider}
		_art = frame.texture
	var prepare := func() -> Dictionary:
		var opened: Dictionary = game.windows.open("journal",scope,{"hide_hud":true})
		if opened.kind!="applied": return {"ok":false}
		layer = opened.id
		return {"ok":true}
	var check := func() -> Dictionary:
		return {"ok":_allowed() and journal.current(scope,character,ticket) and c.world.spatial._transition==_visit}
	var result: Dictionary = game.windows.present_child("journal",scope,prepare,check)
	if not result.ok or not current():
		if layer!="": game.windows.retire_layer(layer,scope)
		return {"ok":false}
	var dim := ColorRect.new()
	dim.color = Color(0,0,0,0.65)
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(dim)
	_canvas = Control.new()
	_canvas.size = Vector2(320,200)
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canvas.draw.connect(_paint)
	add_child(_canvas)
	_button("category",Rect2(32,187,68,10),_category)
	_button("previous",Rect2(181,188,13,7),move_page.bind(-1))
	_button("next",Rect2(209,188,13,7),move_page.bind(1))
	_button("exit",Rect2(278,187,30,9),close.bind(true))
	_search = Data.search_enabled(_profile)
	if _search:
		_button("search",Rect2(103,187,44,10),_begin.bind("search"))
		_button("clear",Rect2(148,187,31,10),_clear)
		_button("open",Rect2(73,176,150,10),_navigate)
	if _profile.get("add_button",false): _button("add",Rect2(225,187,51,10),_begin.bind("add"))
	_button("edit",Rect2(68,176,80,10),_begin.bind("edit"))
	_button("delete",Rect2(150,176,85,10),_begin.bind("delete"))
	_button("map",Rect2(73,176,150,10),_map)
	_button("recover",Rect2(73,176,150,10),_recover)
	if _profile.has("shortcut"):
		_button("shortcut",Rect2(108,4,104,12),buttons[_profile.shortcut].pressed.emit)
	_note_heading = Button.new()
	_note_heading.flat = true
	_note_heading.position = Vector2(30,22)
	_note_heading.size = Vector2(238,16)
	_note_heading.focus_mode = FOCUS_NONE
	for state in ["normal","hover","pressed","focus"]: _note_heading.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	_note_heading.pressed.connect(_heading_add)
	_canvas.add_child(_note_heading)
	_button("body",_body,func(): pass)
	buttons.body.gui_input.connect(_point)
	buttons.body.tooltip_text = ""
	buttons.body.get_theme_stylebox("focus").set_border_width_all(0)
	for id in buttons:
		_frames.styled(buttons[id])
		buttons[id].focus_entered.connect(_remember.bind(id))
		buttons[id].mouse_entered.connect(_canvas.queue_redraw)
		buttons[id].mouse_exited.connect(_canvas.queue_redraw)
	for v in shell.action_input.physical_down(): _down["%s:%d"%[v.kind,v.code]] = true
	_fit()
	_refresh()
	show()
	buttons.body.grab_focus()
	_sound("open")
	return result

func _remember(id: String) -> void:
	if active():
		_focus = id
		_canvas.queue_redraw()

func _version() -> Array:
	var c: RefCounted = shell.core
	return [journal.revision,c.quests.book.revision,c.notebook.revision,c.world.discovery.revision,shell.gameplay_hud.notices.sequence if tab=="messages" and not results else 0,shell.host.controller.providers.presentation.locale]

func _refresh(anchor := [], first := -1) -> void:
	_stamp = _version()
	_moving = {}
	if not _search:
		results = false
		query = ""
	buttons.body.set_meta("accessible_label",_text(tab))
	if _locale!=_stamp.back():
		_locale = _stamp.back()
		_labels.clear()
		for id in buttons:
			buttons[id].set_meta("accessible_label",_text(id))
			if id!="body": buttons[id].tooltip_text = _text(id)
	keys = []
	if results:
		var words := {}
		for source in SEARCH_SOURCES:
			for key in journal.keys(source):
				if journal.record(key,words,true).search.findn(query)>=0: keys.append(key)
	else: keys = journal.keys(tab)
	selected = maxi(0,keys.find(anchor))
	offset = 0
	_layout_page(first)

func anchor() -> Array:
	return keys[selected] if not keys.is_empty() else []

func _layout_page(first := -1) -> void:
	layouts += 1
	_pressed = []
	_clock_second = -1
	lines = []
	_record = {}
	_more = false
	visible_text = ""
	var small := tab in ["notebook","messages"] and not results
	var y := 5 if small and tab=="messages" else 0
	var words := {}
	var at := first if first>=0 else selected
	var end_page := false
	while at<keys.size() and not end_page and y<_body.size.y:
		var row: Dictionary = journal.record(keys[at],words,results)
		if row.has("timed"): _clock_second = shell.core.quests.now()/1000
		if at==selected: _record = row
		var header: String = row.get("header","")
		var value: String = row.text
		if results: value = _text(row.key[0])+"   "+value
		var count := 0
		var paragraphs := value.split("\n")
		var headers := 0
		if header!="":
			var parts := header.split("\n")
			headers = parts.size()
			paragraphs = parts+paragraphs
		for i in paragraphs.size():
			var paragraph: String = paragraphs[i]
			var font := _font_for(paragraph,_font)
			var size_ := _size(font)
			var scale_ := 0.8 if small and font==_font else 1.0
			var height := (5 if small else 7) if font==_font else maxi(7,ceili(font.get_height(size_)))
			var indent := 4 if headers>0 and i>=headers else 0
			var start := 0
			while true:
				# Last baseline can use the two pixels of line spacing below the text.
				if y+height>_body.size.y+(2 if font==_font else 0):
					_more = at==selected
					end_page = true
					break
				var end := start
				var space := start
				var width := 0.0
				while end<paragraph.length():
					var code := paragraph.unicode_at(end)
					var advance := (_advances[code] if font==_font and code<127 else font.get_char_size(code,size_).x)*scale_
					if width+advance>_body.size.x-2-indent and end>start: break
					if paragraph[end]==" ": space = end
					width += advance
					end += 1
				if end<paragraph.length() and space>start: end = space+1
				if count>=offset or at!=selected:
					var part := paragraph.substr(start,end-start)
					lines.append({"y":y,"height":height,"font":font,"text":part,"index":at,
						"header":i<headers,"indent":indent,"scale":scale_})
					visible_text += part+"\n"
					y += height
				count += 1
				if end==paragraph.length(): break
				start = end
			if end_page: break
		at += 1
		y += 5 if small else 2
	if first>=0 and (_record.is_empty() or _more):
		_layout_page()
		return
	_update_actions()

func _can_add() -> bool:
	return tab=="notebook" and not results and _moving.is_empty()

func _update_actions() -> void:
	if is_instance_valid(_map_notice): _map_notice.free()
	var note: bool = _moving.is_empty() and not keys.is_empty() and anchor()[2]=="note" and not results
	buttons.edit.visible = note
	buttons.delete.visible = note
	_note_heading.visible = _can_add()
	if buttons.has("add"): buttons.add.visible = _can_add()
	if buttons.has("shortcut"): buttons.shortcut.visible = _profile.shortcut!="add" or _can_add()
	if _search:
		buttons.clear.visible = query!=""
		buttons.open.visible = results and not keys.is_empty()
		buttons.search.visible = _moving.is_empty()
	buttons.recover.visible = not results and not _record.get("actions",{}).is_empty()
	buttons.map.visible = not results and _record.get("linked",false)
	_notice = ""
	if buttons.map.visible:
		var link: Dictionary = journal.map_request(anchor())
		if not link.has("site"): _notice = _text(link.get("reason","unavailable"))
	if not buttons[_focus].visible:
		_focus = "body"
		if visible and active(): buttons.body.grab_focus()
	_canvas.queue_redraw()

func _caption(value: String, rect: Rect2, font: Font, shadow := SHADOW) -> void:
	font = _font_for(value,font)
	var bounds := font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,_size(font))
	var ratio := minf(1.0,(rect.size.x-1)/maxf(1,bounds.x))
	_canvas.draw_set_transform(rect.position,0,Vector2(ratio,1))
	_ink(value,font,Rect2(0,maxf(0,floorf((rect.size.y-bounds.y)/2)),rect.size.x/ratio,rect.size.y),true,shadow)
	_canvas.draw_set_transform(Vector2.ZERO)

func _paint() -> void:
	if shell==null: return
	if _art!=null: _canvas.draw_texture_rect(_art,Rect2(0,0,320,200),false)
	else: _canvas.draw_rect(Rect2(0,0,320,200),_colors.get("paper",Color("443834")))
	var title := _text("results" if results else tab)
	if query!="": title += "   "+(query.left(30)+"..." if query.length()>33 else query)
	_caption(title,Rect2(30,20,238,16),_title_font,Color("003380"))
	if results and keys.is_empty(): _caption(_text("no_match"),_body,_font)
	var ink: Color = _colors.get("ink",INK)
	for line in lines:
		var pos := _body.position+Vector2(line.indent,line.y)
		var box := Rect2(0,0,(_body.size.x-line.indent)/line.scale,line.height)
		_canvas.draw_set_transform(pos,0,Vector2.ONE*line.scale)
		_colors.ink = _colors.get("highlight",Color.WHITE) if line.header else ink
		_ink(line.text,line.font,box)
		_canvas.draw_set_transform(Vector2.ZERO)
		_colors.ink = ink
		if line.index==selected and ((selected>0 and _frames._navigation) or not _moving.is_empty()):
			_canvas.draw_rect(Rect2(_body.position.x-3,pos.y,1,line.height),ink)
	for id in buttons:
		var b: Button = buttons[id]
		if not b.visible or id=="body": continue
		if id in ["edit","delete"] and not b.has_focus() and not b.is_hovered(): continue
		var box := b.get_rect()
		if _art!=null and id in ["category","previous","next","exit"] and _profile.is_empty(): continue
		var caption := _text(id)
		if id=="previous": caption = "<"
		if id=="next": caption = ">"
		if id=="map" and _notice!="": caption = _notice
		_canvas.draw_rect(box,Color("635447") if b.is_hovered() else _colors.get("paper",Color("443834")))
		_caption(caption,box,_font)

func _point(event: InputEvent) -> void:
	if not current() or not event is InputEventMouseButton or event.button_index not in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]: return
	if not Rect2(Vector2.ZERO,_body.size).has_point(event.position) or _stamp!=_version():
		_pressed = []
		return
	var hit := []
	var before := 0
	for line in lines:
		if event.position.y<line.y:
			var next: Array = keys[line.index]
			if next[2]=="note": before = next[1]
			break
		if event.position.y<line.y+line.height:
			hit = keys[line.index]
			break
	var target := [event.button_index,hit,before]
	if event.pressed:
		_pressed = target
		return
	var matches := _pressed==target
	_pressed = []
	if not matches: return
	if not _moving.is_empty():
		if event.button_index==MOUSE_BUTTON_LEFT and (hit.is_empty() or hit[2]=="note"):
			_place_move(before if hit.is_empty() else hit[1])
		return
	if hit.is_empty():
		if _can_add() and event.button_index==MOUSE_BUTTON_LEFT: _begin("add",before)
		return
	selected = keys.find(hit)
	offset = 0
	if hit[2]=="note" and not results:
		_record = journal.record(hit,{})
		_update_actions()
		_begin("delete" if event.button_index==MOUSE_BUTTON_RIGHT else "move")
		return
	_layout_page()
	if results: _navigate()
	elif buttons.recover.visible: _recover()

func _place_move(before: int) -> void:
	if not current() or _moving.is_empty(): return
	var source: int = _moving.id
	if before!=source and _stamp==_version():
		_moving.before = before
		var result: Dictionary = shell.core.notebook.change(self,_moving,"")
		if result.ok: _sound("turn")
	_moving = {}
	_refresh(["notebook",source,"note"],0)
	buttons.body.grab_focus()

func _heading_add() -> void:
	if not _can_add() or _stamp!=_version(): return
	var first: Array = keys[lines.front().index] if not lines.is_empty() else []
	_begin("add",first[1] if not first.is_empty() and first[2]=="note" else 0)

func _category() -> void:
	if not current(): return
	var categories: Array = _profile.get("categories",Data.JOURNAL_TABS)
	tab = categories[(categories.find(tab)+1)%categories.size()]
	_moving = {}
	results = false
	query = ""
	_refresh()
	_sound("open")

func _clear() -> void:
	if not _search or not current(): return
	var target := anchor()
	query = ""
	results = false
	_refresh(target)
	buttons.body.grab_focus()

func _navigate() -> void:
	if not _search or not current() or not results or keys.is_empty(): return
	var target := anchor()
	tab = target[0]
	results = false
	_refresh(target)
	buttons.body.grab_focus()

func move_page(delta: int, wheel := false) -> void:
	if not current(): return
	if not wheel: _sound("turn")
	if keys.is_empty(): return
	if delta>0 and _more: offset += lines.size()
	elif delta<0 and offset>0: offset = maxi(0,offset-maxi(1,int(_body.size.y/7)))
	else:
		selected = clampi(selected+delta,0,keys.size()-1)
		offset = 0
	_layout_page()

func _map() -> void:
	if not current() or not buttons.map.visible: return
	var target: Dictionary = journal.map_request(anchor())
	var result: Dictionary = shell.open_map_link(shell.core.provider,target) if target.has("site") else {"ok":false}
	if result.get("kind")=="travel_indoors":
		_show_map_notice(result.text)
	elif not result.ok:
		_notice = _text(target.get("reason","unavailable"))
		_canvas.queue_redraw()

# The journal masks the HUD. Scroll a single passive line on this canvas
# instead of queuing a hidden copy that would appear on return to play.
func _show_map_notice(value: String) -> void:
	if is_instance_valid(_map_notice): _map_notice.free()
	var label := Label.new()
	_map_notice = label
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.position = Vector2(15,4)
	label.size.x = 290
	var font := _font_for(value,_font)
	label.add_theme_font_override("font",font)
	label.add_theme_font_size_override("font_size",_size(font))
	label.add_theme_color_override("font_color",_colors.get("ink",INK))
	label.add_theme_color_override("font_shadow_color",_colors.get("shadow",SHADOW))
	label.add_theme_constant_override("shadow_offset_x",1)
	label.add_theme_constant_override("shadow_offset_y",1)
	label.text = value
	_canvas.add_child(label)
	var policy: Dictionary = shell.gameplay_hud.profile.notices
	var scroll := label.create_tween().set_ignore_time_scale(true)
	scroll.tween_interval(policy.duration)
	scroll.tween_property(label,"position:y",-label.get_minimum_size().y-1.0,policy.scroll_seconds)
	scroll.tween_callback(label.queue_free)

func _recover() -> void:
	if not current() or not buttons.recover.visible: return
	# Never substitute a different action for a stale payment or claim.
	if _stamp!=_version() and _record.actions.values().any(func(o):return o.action in ["claim","pay","refuse"]):
		_refresh(anchor())
		return
	journal.choose(self,_record.actions)

func confirm_abandon(choice: Dictionary) -> void:
	_abandon = choice
	_begin("abandon")

func locale() -> String:
	return _locale

func editing(token: Dictionary) -> bool:
	if not _moving.is_empty() and token==_moving: return current() and token.layer==layer and token.has("before")
	return not _edit.is_empty() and token==_edit and _allowed() and valid_parent() and shell.windows.top().get("id")==token.layer

func _begin(action: String, before := 0) -> void:
	if not current() or not _edit.is_empty() or not _moving.is_empty(): return
	if action=="search" and not _search: return
	if action=="add" and not _can_add(): return
	if action not in ["edit","delete","move","add","search","abandon"]: return
	if action in ["edit","delete","move"] and not buttons.edit.visible: return
	if action!="abandon" and _stamp!=_version():
		_refresh(anchor())
		return
	var id: int = anchor()[1] if action in ["edit","delete","move"] else 0
	var opened: Dictionary = shell.windows.open("journal-edit",scope,{"hide_hud":true})
	if opened.kind!="applied": return
	_pressed = []
	_epoch += 1
	_edit = {"layer":opened.id,"session":scope,"character":character,"id":id,"revision":_stamp[2],"action":action,"epoch":_epoch,"before":before}
	_dialog = Control.new()
	_dialog.size = Vector2(320,200)
	# DFU popup parchment uses square pixels over the aspect-corrected book.
	_dialog.pivot_offset = Vector2(160,100)
	_dialog.scale.y = 1.0/1.2
	_canvas.add_child(_dialog)
	var art: RefCounted = shell.host.controller.providers.creation_art
	var box := Panel.new()
	var parchment: StyleBox = art.parchment_style()
	if parchment==null:
		var plain := StyleBoxFlat.new()
		plain.bg_color = _colors.get("paper",Color("957044"))
		parchment = plain
	box.add_theme_stylebox_override("panel",parchment)
	_dialog.add_child(box)
	_cancel = null
	_ok = null
	for button in buttons.values(): button.focus_mode = FOCUS_NONE
	if action in ["move","delete","abandon"]:
		box.position = Vector2(17,45)
		box.size = Vector2(286,110)
		var key := "move" if action=="move" else "remove"
		if action=="abandon":
			_label(_text("confirm"),62)
			_label(_record.search,79)
		else:
			_label(_text(key+"_head"),66)
			_label(_text(key),79,false)
			_label(_record.get("header",_record.text),93,true,true)
			_label(_text(key+"_hint"),107,false)
		_error = _label("",133)
		_ok = _dialog_button("yes",112,true)
		_cancel = _dialog_button("no",176,false)
		_cancel.grab_focus()
	else:
		# WidthOverride 318 rounds up to fifteen 22-pixel parchment tiles.
		box.position = Vector2(-5,78)
		box.size = Vector2(330,44)
		var prompt := _text("search" if action=="search" else "enter")
		_label(prompt,96)
		_error = _label("",84)
		_field = LineEdit.new()
		_field.context_menu_enabled = false
		_field.set_meta("accessible_label",prompt)
		_field.text = query if action=="search" else (_record.text if id!=0 else "")
		_field.text_changed.connect(_draft_font)
		_draft_font(_field.text)
		for state in ["normal","focus","read_only"]: _field.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		for color in ["font_color","caret_color","font_selected_color"]: _field.add_theme_color_override(color,_colors.get("ink",INK))
		_field.add_theme_color_override("selection_color",Color("715329"))
		_dialog.add_child(_field)
		_field.position = Vector2(5,104)
		_field.size = Vector2(310,10)
		_field.caret_column = _field.text.length()
		_field.select_all()
		_field.grab_focus()

func _draft_font(value: String) -> void:
	var font := _font_for(value,_font)
	_field.add_theme_font_override("font",font)
	_field.add_theme_font_size_override("font_size",_size(font))

func _label(value: String, y: int, centered := true, highlight := false) -> Label:
	var label := Label.new()
	label.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	label.add_theme_color_override("font_color",_colors.get("highlight",Color.WHITE) if highlight else _colors.get("ink",INK))
	label.add_theme_color_override("font_shadow_color",_colors.get("shadow",SHADOW))
	label.add_theme_constant_override("shadow_offset_x",1)
	label.add_theme_constant_override("shadow_offset_y",1)
	_dialog.add_child(label)
	_set_label(label,value,y)
	return label

func _set_label(label: Label, value: String, y: int) -> void:
	var font := _font_for(value,_font)
	var size_ := _size(font)
	label.add_theme_font_override("font",font)
	label.add_theme_font_size_override("font_size",size_)
	label.text = value.replace("\n"," ")
	var width := maxf(266,font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,size_).x+1)
	label.size = Vector2(width,8)
	label.scale.x = 266.0/width
	label.position = Vector2(27,y)

func _dialog_button(id: String, x: int, submit: bool) -> Button:
	var b := Button.new()
	var art: Dictionary = shell.host.controller.providers.creation_art.resolve("creation.dialog."+id)
	var caption := _text(id)
	b.tooltip_text = caption
	b.set_meta("accessible_label",caption)
	if art.ok and caption==journal.CAPTIONS[id]:
		for state in ["normal","hover","pressed","hover_pressed"]:
			var style := StyleBoxTexture.new()
			style.texture = art.texture
			b.add_theme_stylebox_override(state,style)
	else:
		b.text = caption
		b.add_theme_font_override("font",_font_for(caption,_font))
		b.add_theme_font_size_override("font_size",7)
		b.clip_text = true
	var focus := StyleBoxFlat.new()
	focus.bg_color = Color.TRANSPARENT
	focus.border_color = _colors.get("ink",INK)
	focus.set_border_width_all(1)
	b.add_theme_stylebox_override("focus",focus)
	_frames.styled(b)
	b.pressed.connect(_finish.bind(submit,_edit))
	_dialog.add_child(b)
	b.position = Vector2(x,119)
	b.size = Vector2(32,16)
	return b

func _ime() -> bool:
	return is_instance_valid(_field) and (_field.has_ime_text() or _composing or _composed>=Engine.get_process_frames()-1)

func _finish(submit: bool, token: Dictionary) -> void:
	if not editing(token) or _ime(): return
	var action: String = token.action
	var target := anchor()
	if submit:
		if action=="move":
			if token.revision!=shell.core.notebook.revision:
				_set_label(_error,_text("changed"),133)
				return
		elif action=="search":
			if not _search: return
			if _field.text!="" and not shell.core.notebook.valid(_field.text):
				_set_label(_error,_text("invalid"),84)
				_field.grab_focus()
				return
			query = _field.text
			results = query!=""
			target = []
		elif action!="abandon":
			var result: Dictionary = shell.core.notebook.change(self,token,_field.text if action!="delete" else "")
			if not result.ok:
				_set_label(_error,_text(result.kind),84 if is_instance_valid(_field) else 133)
				if is_instance_valid(_field): _field.grab_focus()
				return
			target = ["notebook",result.id,"note"]
			_sound("turn")
	if shell.windows.close(token.layer,true).kind!="applied": return
	_dialog.hide()
	_dialog.queue_free()
	_field = null
	_edit = {}
	_composing = false
	_composed = -10
	for button in buttons.values(): button.focus_mode = FOCUS_ALL
	if not current(): return
	if submit and action=="abandon":
		journal.commit(self,_abandon,weakref(shell.core.provider))
		return
	_abandon = {}
	if submit and action=="move":
		_moving = token.merged({"layer":layer},true)
		_moving.erase("before")
		_update_actions()
	elif submit:
		var first: int = lines.front().index if action in ["add","edit"] and not lines.is_empty() else -1
		_refresh(target,first)
	buttons.body.grab_focus()

func back() -> void:
	if not _edit.is_empty(): _finish(false,_edit)
	elif not _moving.is_empty():
		_moving = {}
		_update_actions()
	elif _search and query!="" and not results:
		results = true
		_refresh(anchor())
	else: close()

func close(click := false) -> void:
	if not active(): return
	if click: _sound("exit")
	var game := shell
	if game.windows.close(layer,true).kind!="applied": return
	retire()
	game.action_input.native_handoff()
	game.schedule_render()

func retire() -> void:
	if is_queued_for_deletion(): return
	if journal!=null and journal.view==self: journal.view = null
	if is_instance_valid(_field) and _field.has_ime_text(): _field.cancel_ime()
	_edit = {}
	_record = {}
	lines.clear()
	keys.clear()
	super()

func _process(delta: float) -> void:
	if shell==null or layer=="": return
	var top: String = shell.windows.top().get("id","")
	var front: bool = top==layer or top==_edit.get("layer","-")
	_poll += delta
	if _poll>=0.15 or not front or shell.windows.no_ui_pause:
		_poll = 0
		if not valid_parent() or shell.core.world.crossing.busy() or shell.core.snapshot().status!="alive":
			if not _edit.is_empty(): shell.windows.retire_layer(_edit.layer,scope)
			shell.windows.retire_layer(layer,scope)
			retire()
			return
	if not front or not _allowed():
		_pressed = []
		hide()
		return
	var returning := not visible
	if returning:
		# The picker consumed releases while covering us. Its result
		# can open a confirmation before this first uncovered frame.
		_down.clear()
		for v in shell.action_input.physical_down(): _down["%s:%d"%[v.kind,v.code]] = true
	show()
	_fit()
	if not _edit.is_empty():
		if is_instance_valid(_field):
			var ime := _field.has_ime_text() or (get_window().has_focus() and DisplayServer.has_feature(DisplayServer.FEATURE_IME) and not DisplayServer.ime_get_text().is_empty())
			if _composing and not ime: _composed = Engine.get_process_frames()
			_composing = ime
		return
	if _version()!=_stamp: _refresh(anchor())
	elif _clock_second>=0 and _clock_second!=shell.core.quests.now()/1000: _layout_page()
	elif returning: _update_actions()
	if returning: buttons[_focus].grab_focus()

func route(event: InputEvent) -> bool:
	if not _allowed() or not visible: return false
	if not active() and (_edit.is_empty() or not editing(_edit)): return false
	_frames.pointer(event)
	var v: Dictionary = shell.action_input.physical_binding(event)
	if v.is_empty(): return false
	var key := "%s:%d"%[v.kind,v.code]
	if not v.pressed:
		_down.erase(key)
		if _exit_key==key and active():
			close()
			return true
		return false
	var code: int = v.code if v.kind=="key" else 0
	var pad: int = v.code if v.kind=="button" else -1
	var action: String = v.action
	if v.kind in ["button","trigger"]:
		var ui: String = shell.host.controller.controls.resolve_ui(v.kind,v.code)
		if ui!="": action = ui
	var confirm: bool = v.kind!="mouse" and (action=="ui_confirm" or code in [KEY_ENTER,KEY_KP_ENTER])
	var cancel := action=="ui_back" or code==KEY_ESCAPE
	if confirm or code in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_TAB,KEY_DELETE] or pad>=0: _frames.use_navigation(true)
	if not _edit.is_empty():
		if _ime(): return false
		if v.kind=="key" and is_instance_valid(_field) and _field.has_focus():
			if code not in [KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER]: return false
		if is_instance_valid(_cancel):
			if code==KEY_LEFT or pad==JOY_BUTTON_DPAD_LEFT:
				_ok.grab_focus()
				return true
			if code==KEY_RIGHT or pad==JOY_BUTTON_DPAD_RIGHT:
				_cancel.grab_focus()
				return true
		if not cancel and not confirm: return false
		if not v.echo and not _down.has(key):
			_down[key] = true
			_finish(not cancel and (not is_instance_valid(_cancel) or _ok.has_focus()),_edit)
		return true
	if v.echo or _down.has(key): return true
	if v.kind=="mouse":
		if v.code not in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]: return false
		move_page(-1 if v.code==MOUSE_BUTTON_WHEEL_UP else 1,true)
		return true
	_down[key] = true
	if cancel: back()
	elif action in ["journal","notebook"]: close()
	elif pad==JOY_BUTTON_Y and _can_add(): _begin("add")
	elif code==String(_profile.get("add",HOT.add)).unicode_at(0) and _can_add(): _begin("add")
	elif code in [KEY_UP,KEY_PAGEUP] or pad==JOY_BUTTON_DPAD_UP: move_page(-1)
	elif code in [KEY_DOWN,KEY_PAGEDOWN] or pad==JOY_BUTTON_DPAD_DOWN: move_page(1)
	elif code in [KEY_LEFT,KEY_RIGHT] or pad in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT]:
		var available := buttons.keys().filter(func(id):return buttons[id].visible)
		var shift := -1 if code==KEY_LEFT or pad==JOY_BUTTON_DPAD_LEFT else 1
		buttons[available[posmod(available.find(_focus)+shift,available.size())]].grab_focus()
	elif confirm:
		if _focus!="body" and buttons[_focus].visible: buttons[_focus].pressed.emit()
		elif results: _navigate()
		elif buttons.recover.visible: _recover()
		elif not _moving.is_empty() and anchor()[2]=="note": _place_move(anchor()[1])
		elif buttons.edit.visible: _begin("edit")
		elif _can_add() and keys.is_empty(): _begin("add")
		elif buttons.map.visible: _map()
		else: move_page(1)
	elif code==KEY_DELETE and buttons.delete.visible: _begin("delete")
	elif code==KEY_SLASH and _search: _begin("search")
	else:
		for id in HOT:
			if not buttons.has(id) or code!=String(_profile.get(id,HOT[id])).unicode_at(0) or not buttons[id].visible: continue
			if id=="exit":
				_exit_key = key
				_sound("exit")
			else: buttons[id].pressed.emit()
			return true
		return false
	return true
