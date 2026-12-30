extends Control
## One short-lived, source-checked child for each reading session. The canvas
## is in 320 x 200 source pixels. Text rendering alone never moves a bookmark.
const Data = preload("res://scripts/data/readables.gd")
const INK := Color("f3ef2c")
const SHADOW := Color("5d4d0c")
const WIDTH := 300
const HEIGHT := 159
const SIZE := 7
const PAGE := Rect2(10,21,WIDTH,HEIGHT)
const NOTES := Rect2(30,38,238,138)
# Resolved LGBK00I0.IMG and ART_PAL.COL with DFU's transparent index 0.
const STOCK_NOTEBOOK := "ed7dd30a74aaac8c1690d3292f9e0ddc1a1e2e98d4844360cd7adcf1f60e4c23"
var shell: RefCounted
var layer := ""
var scope := ""
var edition := {}
var pages := []
var page := 0
var scrolling := false
var scroll_offset := 0 # Positive distance from the top, in logical pixels.
var limit := 0
var step := 24
var visible_count := 0
var _paper: Control
var _frame := preload("res://scripts/ui/navigation_frame.gd").new()
var _ticket := -1
var _digest := ""
var _anchor := ""
var _pending_distance := -1
var buttons := {}
var _owner: WeakRef
var _target := {}
var _canvas: Control
var _font: Font
var _small: Font
var _title_font: Font
var _body := PAGE
var _heading := Rect2(10,6,WIDTH,9)
var _counter := Rect2(106,188,70,9)
var _controls := {}
var _colors := {}
var _art: Texture2D
var _stock_journal := false
var _history := false
var _history_exit := ""
var _header := ""
var _notice := ""
var _down := {}
var _audio := 0
var _poll := 0.0
var _locale := ""
var _textures := {}

func _ready() -> void:
	name = "Reading"
	z_index = 25
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	hide()

func _text(key: String) -> String:
	return Data.message(shell.core.items.definitions,_locale,key)

func _check() -> Dictionary:
	if shell == null or shell.core.busy() or shell.core.snapshot().session != scope or not shell.core.snapshot().ready:
		return {"ok":false,"kind":"stale_session"}
	if _history and (_owner.get_ref() == null or not shell.windows.layers().any(func(w: Dictionary): return w.id == edition.sheet_layer and w.scope == scope)):
		return {"ok":false,"kind":"stale_ui"}
	if not _target.is_empty() and (_ticket != shell.core.items.definitions.content_ticket() or _locale != shell.host.controller.providers.presentation.locale or edition.get("edition","") != _digest):
		return {"ok":false,"kind":"stale_content"}
	if _target.has("fixture"):
		var valid: bool = _owner.get_ref()==shell.core.world.readables and _target.facts.work==edition.work.record and _target.edition==edition.edition and _target.ticket==shell.core.items.definitions.content_ticket() and _target.locale==shell.host.controller.providers.presentation.locale and shell.core.world.fixtures.current(_target.fixture,_target.facts)
		return {"ok":valid,"kind":"fixture" if valid else "stale_fixture"}
	if _target.is_empty(): return {"ok":true}
	if _owner.get_ref() == null or not shell.windows.layers().any(func(entry: Dictionary): return entry.id == _target.layer and entry.scope == scope):
		return {"ok":false,"kind":"stale_ui"}
	var result: Dictionary = shell.core.items.resolve_use(_owner.get_ref(),_target)
	if edition.has("letter"):
		return {"ok":result.ok and result.window=="reader" and shell.core.items.quest.letter(result.record,_locale).get("letter")==edition.letter}
	return {"ok":true} if result.ok and result.window == "reader" and result.payload.work == edition.work.record else {"ok":false,"kind":"stale_item"}

func active() -> bool:
	return shell != null and not layer.is_empty() and shell.windows.top().get("id") == layer

func current() -> bool:
	return active() and _check().ok

func open(game: RefCounted, owner: Object, target: Dictionary, data: Dictionary, position_mark: Dictionary) -> Dictionary:
	shell = game
	_target = target.duplicate(true)
	if owner != null: _owner = weakref(owner)
	scope = shell.core.snapshot().session
	edition = data
	_history = owner != null and owner == shell.character_view and _target.is_empty()
	var providers: RefCounted = shell.host.controller.providers
	_locale = providers.presentation.locale
	_fonts(providers.creation_art,_target.is_empty())
	if _history:
		# DaggerfallPlayerHistoryWindow uses FONT0003, 21 rows, no heading.
		_body = Rect2(20,25,280,mini(157,21*_size(_font)))
	elif not _target.is_empty():
		_ticket = shell.core.items.definitions.content_ticket()
		_digest = edition.get("edition","")
		var layout: Dictionary = shell.core.items.definitions.point_query(Data.DOMAIN,{"op":"layout"})
		if not layout.ok: return {"ok":false,"kind":"unavailable","reason":_text("unavailable")}
		scrolling = not edition.has("letter") and layout.mode == "scroll"
		step = layout.scroll_step
		if not layout.layout.is_empty(): _apply_layout(layout.layout)
	var frame: Dictionary = providers.inventory_art.resolve("reading.notebook" if _target.is_empty() else "reading.book")
	if frame.ok and (_controls.is_empty() or frame.resolution != "baseline"): _art = frame.texture
	_stock_journal = not _history and _target.is_empty() and frame.get("resolution") == "baseline" and frame.get("pixel_hash") == STOCK_NOTEBOOK
	_header = edition.title if edition.author.is_empty() else edition.title+"  -  "+edition.author
	if not position_mark.is_empty() and resume(edition.sections,position_mark,edition) < 0:
		_notice = _text("restart")
	if not _paginate(): return {"ok":false,"kind":"unavailable","reason":_text("unavailable")}
	if not position_mark.is_empty() and _notice.is_empty():
		if scrolling: scroll_offset = restored_offset(position_mark)
		else: page = maxi(0,resume(pages,position_mark,edition))
	var prepare := func() -> Dictionary:
		var result: Dictionary = shell.windows.open("reading",scope,{"hide_hud":true})
		if result.kind != "applied": return {"ok":false,"kind":result.kind}
		layer = result.id
		return {"ok":true,"kind":"reading","inventory":"yield"}
	var opened: Dictionary = shell.windows.present_child("reading",scope,prepare,_check)
	if not opened.ok or not current(): return {"ok":false,"kind":"stale_item"}
	if scrolling:
		var surround := ColorRect.new()
		surround.color = Color.BLACK
		surround.mouse_filter = MOUSE_FILTER_IGNORE
		surround.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(surround)
	_canvas = Control.new()
	_canvas.size = Vector2(320,200)
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canvas.draw.connect(_paint)
	add_child(_canvas)
	if scrolling:
		var clip := Control.new()
		clip.position = _body.position
		clip.size = _body.size
		clip.clip_contents = true
		clip.mouse_filter = MOUSE_FILTER_IGNORE
		_canvas.add_child(clip)
		_paper = Control.new()
		_paper.mouse_filter = MOUSE_FILTER_IGNORE
		_paper.size = clip.size
		_paper.draw.connect(_paint_passage)
		clip.add_child(_paper)
	# BookReaderWindow uses a 48px previous hot spot partly below the
	# screen. Restrict the target to the visible source button.
	var journal := not _history and _target.is_empty()
	_button("previous",_controls.get("previous",Rect2(181,188,13,7) if journal else Rect2(181,188,14,8)),move_page.bind(-1))
	_button("next",_controls.get("next",Rect2(209,188,13,7) if journal else Rect2(208,188,14,8)),move_page.bind(1))
	_button("exit",_controls.get("exit",Rect2(278,187,30,9) if journal else Rect2(277,187,32,10)),close.bind(true))
	if not _target.is_empty():
		_frame.use_navigation(false)
		for button: Button in buttons.values():
			_frame.styled(button)
			button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	for v: Dictionary in shell.action_input.physical_down(): _down["%s:%d" % [v.kind,v.code]] = true
	_fit()
	show()
	_sound("open")
	return opened

static func resume(layout: Array, mark: Dictionary, data: Dictionary) -> int:
	if mark.work != data.work: return -1
	var same: bool = mark.edition == data.edition
	# Explicit section names establish passage correspondence between custom
	# editions. Synthetic classic offsets apply only to matching source bytes.
	if not same and (mark.anchor.begins_with("classic-") or data.locale == "@source"): return -1
	var result := -1
	var closest := -1
	for i in layout.size():
		var entry: Dictionary = layout[i]
		if entry.anchor != mark.anchor: continue
		if not same or mark.line == 0: return i
		var offset: int = entry.get("line",0)
		if offset <= mark.line and offset >= closest:
			closest = offset
			result = i
		# A paged plate may contain the requested caption even when
		# later prose pages have smaller offsets than that caption.
		if entry.has("elements"):
			for row: Dictionary in entry.elements:
				if row.line <= mark.line and row.line > closest:
					closest = row.line
					result = i
	return result

static func _rect(values: Array) -> Rect2:
	return Rect2(values[0],values[1],values[2],values[3])

func _apply_layout(layout: Dictionary) -> void:
	# DATA guarantees every action is reachable and the fields do not
	# overlap. Only geometry and colors vary. The owner keeps the callbacks.
	for key: String in layout.controls: _controls[key] = _rect(layout.controls[key])
	_body = _rect(layout.fields.body)
	_heading = _rect(layout.fields.title)
	_counter = _rect(layout.fields.page)
	for key: String in ["ink","paper","shadow"]: _colors[key] = Color(layout[key])

func _button(id: String, rect: Rect2, callback: Callable) -> void:
	var button := Button.new()
	button.name = id
	button.position = rect.position
	button.add_theme_font_size_override("font_size",SIZE)
	button.add_theme_font_override("font",_font)
	for state in ["normal","pressed","hover","disabled","hover_pressed"]: button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	var focus := StyleBoxFlat.new()
	focus.bg_color = Color.TRANSPARENT
	focus.set_border_width_all(1)
	focus.border_color = _colors.get("ink",INK)
	button.add_theme_stylebox_override("focus",focus)
	button.size = rect.size
	button.tooltip_text = _text(id)
	button.set_meta("accessible_label",button.tooltip_text)
	button.pressed.connect(callback)
	_canvas.add_child(button)
	buttons[id] = button

func _fit() -> void:
	var area := get_viewport_rect().size
	var factor := minf(area.x/320.0,area.y/240.0) * minf(1.0,shell.host.controller.providers.view_composition.effective_ui_scale())
	_canvas.scale = Vector2(factor,factor*1.2)
	_canvas.position = ((area-Vector2(320,240)*factor)/2).floor()

func _process(delta: float) -> void:
	if layer.is_empty() or shell == null: return
	if not active():
		hide()
		if not shell.windows.layers().any(func(w: Dictionary): return w.id == layer): retire()
		return
	visible = shell.quit_phase.is_empty() and not shell.core.busy()
	if not visible: return
	_poll += delta
	# Keep live UI permission checks responsive. Paused reading rechecks on
	# owner actions and periodically for external retirement or custody loss.
	if shell.windows.no_ui_pause or _poll >= 0.2:
		_poll = 0.0
		if not current(): close(); return
	_fit()

func _sound(id: String) -> void:
	if not is_instance_valid(shell.local_audio): return
	_audio += 1
	var at: Vector3 = shell.local_audio.listener.global_position if is_instance_valid(shell.local_audio.listener) else Vector3.ZERO
	shell.local_audio.play(scope,"reading-"+layer+"-"+str(_audio),{"target":"reading."+id},"interface",at,Callable(),false,1.0,true)

func _fonts(art: RefCounted, journal: bool) -> void:
	_body = NOTES if journal else PAGE
	_font = art.popup_font(ThemeDB.fallback_font)
	_small = art.small_font(_font)
	_title_font = art.interface_font(0 if journal else 1,_font)

static func _size(font: Font) -> int:
	return font.fixed_size if font is FontFile and font.fixed_size > 0 else SIZE

func _font_for(value: String, font: Font) -> Font:
	for index in value.length():
		if value.unicode_at(index) > 126:
			var literal: Dictionary = shell.host.controller.providers.presentation.literal(value,"small-ui")
			return literal.get("font",ThemeDB.fallback_font)
	return font

func _texture(image: Dictionary) -> Texture2D:
	var key: String = image.provider+"#"+image.key
	if _textures.has(key): return _textures[key]
	var read: Dictionary = shell.host.controller.providers.media.export_resource(image.provider,image.key,"image")
	if not read.ok: return null
	var pixels: Dictionary = read.resource
	var texture := ImageTexture.create_from_image(Image.create_from_data(pixels.width,pixels.height,false,Image.FORMAT_RGBA8,pixels.rgba))
	_textures[key] = texture
	return texture

func _blank(anchor: String, line: int) -> Dictionary:
	var result := {"anchor":anchor,"line":line,"elements":[],"height":0}
	pages.append(result)
	return result

func _paginate() -> bool:
	var journal := _body == NOTES and _controls.is_empty() and _target.is_empty()
	var previous := {}
	for section: Dictionary in edition.sections:
		var block: Dictionary
		_anchor = section.anchor
		if scrolling and not previous.is_empty():
			block = previous
			if not section.has("lines"): block.height += _size(_font)
		elif journal and not previous.is_empty() and previous.height + 18 <= _body.size.y:
			block = previous
			block.height += 6
		else: block = _blank(section.anchor,0)
		var at := 0
		var lines: PackedStringArray = section.lines if section.has("lines") else section.text.split("\n")
		# Historical offsets count an empty source line as two units.
		# Reserve zero for the plate, with captions following the body
		# in source coordinates regardless of where they are displayed.
		var extra := lines.count("") if not section.has("lines") else 0
		var caption_size: int = section.image.caption.length() if section.has("image") else 0
		var literal: bool = not section.has("lines") and section.text.length()+extra+caption_size > 262144
		var caption_start: int = section.text.length()+1+(0 if literal else extra) if section.has("image") else 0
		if previous.is_empty() and not journal and not _header.is_empty():
			if not _notice.is_empty():
				block = _paragraph(block,_notice,0,true)
			var heading := _font_for(_header,_small)
			if _header.contains("\n") or heading.get_string_size(_header,HORIZONTAL_ALIGNMENT_LEFT,-1,_size(heading)).x > _heading.size.x:
				# A long title/author belongs in the body, never clipped
				# or silently replaced with an unrelated short title.
				block = _paragraph(block,_header,at,true)
				_header = ""
		if section.has("image"):
			var texture := _texture(section.image)
			if texture == null: return false
			var bounds: Vector2 = texture.get_size()
			bounds.y /= 1.2 # compensate for the classic canvas pixel aspect
			var available := _body.size.y-24 if section.image.standalone else minf(76,_body.size.y/2.0)
			bounds *= minf(_body.size.x/bounds.x,available/bounds.y)
			if not scrolling and block.height + ceili(bounds.y)+2 > _body.size.y: block = _blank(section.anchor,at)
			block.elements.append({"anchor":_anchor,"line":at,"y":block.height,"image":texture,"rect":Rect2(Vector2((_body.size.x-bounds.x)/2,block.height),bounds)})
			block.height += ceili(bounds.y)+2
			if not section.image.caption.is_empty():
				block = _paragraph(block,section.image.caption,caption_start)
			at += 1
			if section.image.standalone and not section.text.is_empty():
				if scrolling: block.height += _size(_font)
				else: block = _blank(section.anchor,at)
		var last := lines.size()
		var gaps: Dictionary = section.get("gaps",{})
		while last > 0 and lines[last-1].strip_edges().is_empty(): last -= 1
		for i in last:
			var line: String = lines[i]
			var center: bool = i in section.get("centers",[])
			var title: bool = i in section.get("fonts",[])
			if not scrolling or not section.has("lines") or not line.is_empty():
				if scrolling: block.height += gaps.get(i,0)*_size(_font)
				block = _append_text(block,line,center,title,at)
			at += (line.length() if literal else maxi(1,line.length()))+1
		previous = block
	if scrolling:
		if previous.is_empty() or previous.elements.is_empty(): return false
		limit = maxi(0,previous.height-int(_body.size.y))
	return not pages.is_empty()

func _paragraph(block: Dictionary, text: String, at: int, front_matter := false) -> Dictionary:
	for line in text.split("\n"):
		block = _append_text(block,line,true,false,at,front_matter)
		if not front_matter: at += line.length()+1
	return block

func _append_text(block: Dictionary, line: String, center: bool, title: bool, start: int, front_matter := false) -> Dictionary:
	var font := _font_for(line,_title_font if title else (_small if _body == NOTES and _controls.is_empty() else _font))
	var size := _size(font)
	var height := maxi(6,ceili(font.get_height(size))+1)
	if (_history and font == _font) or (scrolling and (font == _font or font == _title_font)):
		height = size
	# The stock font is fixed size. Wrap long imported lines by glyph advances
	# without measuring progressively longer strings on each character.
	var from := 0
	while true:
		var end := from
		var split := from
		var width := 0.0
		while end < line.length():
			var advance := font.get_char_size(line.unicode_at(end),size).x
			if width + advance > _body.size.x - 1 and end > from: break
			if line[end] == " ": split = end
			width += advance
			end += 1
		if end < line.length() and split > from: end = split + 1
		var source := 0 if front_matter else start+from
		if not scrolling and block.height + height > _body.size.y: block = _blank(block.anchor,source)
		var value := line.substr(from,end-from)
		if not value.is_empty():
			block.elements.append({"anchor":_anchor,"line":source,"text":value,"center":center,"font":font,"y":block.height})
		block.height += height
		if end == line.length(): return block
		from = end
	return block

func _ink(text: String, font: Font, rect: Rect2, center := false, shadow := SHADOW, surface: Control = _canvas) -> void:
	var size := _size(font)
	var baseline := Vector2(rect.position.x,rect.position.y+font.get_ascent(size))
	var alignment := HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	surface.draw_string(font,baseline+Vector2.ONE,text,alignment,rect.size.x,size,_colors.get("shadow",shadow))
	surface.draw_string(font,baseline,text,alignment,rect.size.x,size,_colors.get("ink",INK))

func _paint() -> void:
	if shell == null or pages.is_empty(): return
	if _art != null:
		_canvas.draw_texture_rect(_art,Rect2(0,0,320,200),false)
		if _stock_journal:
			# This view has no quest/dialog tabs. Continue the adjacent
			# border over the stock lettering. Preserve all replacement art.
			_canvas.draw_texture_rect_region(_art,Rect2(31,187,69,11),Rect2(104,187,69,11))
	else:
		_canvas.draw_rect(Rect2(0,0,320,200),_colors.get("paper",Color("443834")))
	if not _controls.is_empty():
		for key: String in _controls:
			var bounds: Rect2 = _controls[key]
			_canvas.draw_rect(bounds,_colors.shadow,false,1)
			var label := _text(key)
			var font := _font_for(label,_font)
			bounds.position.y += floorf((bounds.size.y-font.get_height(_size(font)))/2)
			_ink(label,font,bounds,true)
	elif _art == null:
		for pair in [["<",181],[">",208],[_text("exit"),277]]:
			_ink(pair[0],_font,Rect2(pair[1],188,30,9))
	var title := _header
	if _body == NOTES and _controls.is_empty():
		_ink(title,_font_for(title,_title_font),Rect2(30,22,238,16),true,Color("003380"))
	else: _ink(title,_font_for(title,_small),_heading,true)
	if scrolling: return
	if not _history: _ink("%d / %d" % [page+1,pages.size()],_font,_counter,true)
	for entry: Dictionary in pages[page].elements:
		if entry.has("image"):
			var rect: Rect2 = entry.rect
			rect.position += _body.position
			_canvas.draw_texture_rect(entry.image,rect,false)
		else:
			_ink(entry.text,entry.font,Rect2(_body.position.x,_body.position.y+entry.y,_body.size.x,9),entry.center)

# Rows are sorted once at layout. Start with the row at or just before
# the clip edge, including any overhanging shadow. Gaps cost no draw calls.
func _row_at(distance: int) -> int:
	var rows: Array = pages[0].elements
	var low := 0
	var high := rows.size()
	while low < high:
		var mid := (low+high) >> 1
		if rows[mid].y <= distance: low = mid+1
		else: high = mid
	return maxi(0,low-1)

func _paint_passage() -> void:
	if shell == null: return
	var rows: Array = pages[0].elements
	visible_count = 0
	for i in range(_row_at(scroll_offset-1),rows.size()):
		var entry: Dictionary = rows[i]
		var y: int = entry.y-scroll_offset
		if y >= _body.size.y: break
		if entry.has("image"):
			var rect: Rect2 = entry.rect
			rect.position.y = y
			if rect.end.y <= 0: continue
			_paper.draw_texture_rect(entry.image,rect,false)
		else:
			if y + entry.font.get_height(_size(entry.font))+1 <= 0: continue
			_ink(entry.text,entry.font,Rect2(0,y,_body.size.x,9),entry.center,SHADOW,_paper)
		visible_count += 1

func restored_offset(mark: Dictionary) -> int:
	var rows: Array = pages[0].elements
	var index := resume(rows,mark,edition)
	if index < 0:
		# Section-head bookmarks predate the first printable classic row.
		index = rows.find_custom(func(entry): return entry.anchor == mark.anchor)
	if index < 0: return 0
	var row: Dictionary = rows[index]
	if mark.edition != edition.edition or mark.line == 0:
		return 0 if index == 0 else mini(row.y,limit)
	# Recover a regular step intersecting the same row if possible. Long
	# images resume at their start. No pixel positions enter native state.
	var aligned := ceili(float(row.y)/step)*step
	if not row.has("image") and aligned < row.y+_size(row.font): return mini(aligned,limit)
	return mini(row.y,limit)

func passage(distance: int) -> Dictionary:
	if not scrolling: return pages[distance]
	var rows: Array = pages[0].elements
	if distance == 0: return {"anchor":rows[0].anchor,"line":0}
	var index := _row_at(distance)
	var row: Dictionary = rows[index]
	var bottom: float = row.rect.end.y if row.has("image") else row.y+row.font.get_height(_size(row.font))
	if bottom <= distance and index+1 < rows.size(): row = rows[index+1]
	return {"anchor":row.anchor,"line":row.line}

func destination(delta: int) -> int:
	if delta != 1 and delta != -1: return -1
	if scrolling: return clampi(scroll_offset+delta*step,0,limit)
	return clampi(page+delta,0,pages.size()-1)

func _cue(distance: int) -> int:
	# DFU stores a negative translation and truncates toward zero.
	return int(0.5-float(distance)/_body.size.y)

func move_page(delta: int, wheel := false) -> void:
	if not active() or shell.core.busy() or not shell.quit_phase.is_empty(): return
	if _pending_distance != -1: return
	var next := destination(delta)
	var old := scroll_offset if scrolling else page
	if next < 0 or next == old:
		if not current(): close()
		return
	if not _target.is_empty() and not edition.has("letter"):
		# WORLD verifies the exact synchronous request and current access
		# once. No input, pixel or row identifier survives this call.
		_pending_distance = next
		var accepted: bool = shell.core.world.readables.remember(self,delta,next)
		_pending_distance = -1
		if not accepted: close(); return
	elif not current(): close(); return
	_notice = ""
	if scrolling:
		scroll_offset = next
		if _cue(old) != _cue(next): _sound("turn")
		_paper.queue_redraw()
	else:
		page = next
		if not (_history and wheel): _sound("open" if _history else "turn")
		_canvas.queue_redraw()

func close(click := false) -> void:
	if not active(): return
	if click: _sound("exit")
	var game := shell
	game.windows.close(layer,true)
	retire()
	game.action_input.native_handoff()
	game.schedule_render()

func retire() -> void:
	if is_queued_for_deletion(): return
	layer = ""
	shell = null
	hide()
	queue_free()

func route(event: InputEvent) -> bool:
	if not active() or shell.core.busy() or not shell.quit_phase.is_empty(): return false
	_frame.pointer(event)
	var binding: Dictionary = shell.action_input.physical_binding(event)
	if binding.is_empty(): return event is InputEventJoypadButton
	var id := "%s:%d" % [binding.kind,binding.code]
	if not binding.pressed:
		var exit_history := _history_exit == id
		_down.erase(id)
		if exit_history: close()
		return exit_history
	if binding.echo or _down.has(id): return true
	if binding.kind != "mouse": _down[id] = true
	var action: String = binding.action
	if not _target.is_empty():
		if binding.kind == "mouse" and binding.code == MOUSE_BUTTON_LEFT:
			_down[id] = true
			return false # GUI button acts on this press, never again on release.
		if binding.kind == "key" and binding.code == KEY_TAB: _frame.use_navigation(true)
	if binding.kind in ["button","trigger"]:
		var ui: String = shell.host.controller.controls.resolve_ui(binding.kind,binding.code)
		if not ui.is_empty(): action = ui
	if _history and binding.kind == "key" and binding.code == KEY_E:
		_sound("exit")
		_history_exit = id # Only a fresh E press may close this layer on release.
		return true
	if action == "ui_back" or (action == "notebook" and _target.is_empty() and not _history) or (binding.kind == "key" and binding.code == KEY_ESCAPE):
		close()
		return true
	if action == "ui_confirm" or (not _target.is_empty() and binding.kind == "key" and binding.code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]):
		_frame.use_navigation(binding.kind != "mouse")
		var focused := get_viewport().gui_get_focus_owner()
		if is_instance_valid(focused) and focused in buttons.values(): focused.pressed.emit()
		else: move_page(1)
		return true
	var dir := 0
	match binding.kind:
		"key":
			if binding.code in [KEY_PAGEUP,KEY_UP,KEY_LEFT]: dir = -1
			if binding.code in [KEY_PAGEDOWN,KEY_DOWN,KEY_RIGHT]: dir = 1
		"button":
			if binding.code in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_UP]: dir = -1
			if binding.code in [JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_DOWN]: dir = 1
		"mouse":
			if binding.code == MOUSE_BUTTON_WHEEL_UP: dir = -1
			if binding.code == MOUSE_BUTTON_WHEEL_DOWN: dir = 1
	if dir != 0:
		if binding.kind != "mouse" and not _target.is_empty():
			_frame.use_navigation(true)
			buttons["next" if dir > 0 else "previous"].grab_focus()
		move_page(dir,binding.kind == "mouse")
		return true
	return not _target.is_empty() and binding.kind in ["button","trigger"]
