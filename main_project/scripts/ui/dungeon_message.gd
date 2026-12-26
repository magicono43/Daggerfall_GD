extends "res://scripts/session/session_prompt.gd"
## RDB text and riddles share the session's required-choice and IME owner.
## The world stays visible. The sender alone resolves an accepted reply.
const Message = preload("res://scripts/ui/status_view.gd")
var _shell: WeakRef
var _pressed := ""
var _guild_key := 0
var _scroll: ScrollContainer
var picker: Control
var _pages: Array[String] = []
var _page_index := 0
var _scroll_step := 16

func open(shell: RefCounted, ticket: Dictionary, callback: Callable) -> void:
	_shell = weakref(shell)
	windows = shell.windows
	bound_context = windows.context_generation
	layer = ticket.duplicate(true)
	resolve = callback
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	size = Vector2(320,200)
	var canvas := Control.new()
	canvas.custom_minimum_size = size
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(canvas)
	if layer.data.get("merchant",false) or (layer.data.kind=="guild" and layer.data.stage=="menu"):
		_service_menu(canvas,shell.host.controller.providers)
		_process(0)
		return
	if layer.data.kind=="guild" and layer.data.stage=="picker":
		var armor := preload("res://scripts/ui/order_picker.gd").new()
		canvas.add_child(armor)
		if armor.display(shell,layer.data):
			picker = armor
			armor.chosen.connect(submit)
			call_deferred("focus_current",armor.buttons[0])
		else:
			armor.queue_free()
			_choices(canvas,shell.host.controller.providers)
		_process(0)
		return
	if layer.data.kind=="quest-choice":
		_choices(canvas,shell.host.controller.providers)
		_process(0)
		return
	if layer.data.has("quest"):
		var lines: PackedStringArray = layer.data.text.split("\n")
		for i in range(0,lines.size(),23): _pages.append("\n".join(lines.slice(i,i+23)))
		_page(canvas)
		_process(0)
		return
	var parts := Message.parchment(canvas,shell.host.controller.providers,layer.data.text,"DungeonText")
	_scroll = parts.scroll
	if layer.data.kind=="private" or layer.data.get("stage") in ["confirm","service-confirm"]: _private(parts.panel)
	if layer.data.kind == "text": _question(parts.panel)
	_process(0)

func _page(canvas: Control) -> void:
	var parts := Message.parchment(canvas,_shell.get_ref().host.controller.providers,_pages[_page_index],"QuestText")
	var panel: Panel = parts.panel
	_scroll = parts.scroll
	var label: Label = _scroll.get_child(0)
	var font := label.get_theme_font("font")
	var width := font.get_multiline_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,7).x+20
	panel.size.x = clampf(ceilf(width/22)*22,132,308)
	_scroll.size.x = panel.size.x-20
	label.size.x = _scroll.size.x
	var row := maxi(1,ceili(font.get_height(7)))
	_scroll_step = 2*row
	var height := float(label.get_line_count()*row)
	panel.size.y = clampf(ceilf((height+20)/22)*22,44,176)
	panel.position = (Vector2(320,200)-panel.size)/2
	var viewport_height := floorf((panel.size.y-20)/row)*row
	_scroll.size.y = minf(viewport_height,maxf(9,height+1))
	var bar := _scroll.get_v_scroll_bar()
	var thumb: Dictionary = _shell.get_ref().host.controller.providers.creation_art.resolve("creation.scrollbar-thumb")
	if thumb.ok:
		bar.custom_minimum_size.x = 8
		var style := StyleBoxTexture.new()
		style.texture = thumb.texture
		style.texture_margin_top = 1
		style.texture_margin_bottom = 1
		for key in ["grabber","grabber_highlight","grabber_pressed"]: bar.add_theme_stylebox_override(key,style)
		bar.add_theme_stylebox_override("scroll",StyleBoxEmpty.new())
	_scroll.position = (panel.size-_scroll.size)/2

func _choices(canvas: Control, providers: RefCounted) -> void:
	var art: RefCounted = providers.creation_art
	var image: Dictionary = art.resolve("creation.list-picker")
	var thumb: Dictionary = art.resolve("creation.scrollbar-thumb")
	var font: Font = art.popup_font(ThemeDB.fallback_font)
	var labels: Array = layer.data.labels
	var size := 7
	# Keep the stock list bounds. Long inventory labels use the same small
	# classic face as the item details, including the quantity and index.
	if layer.data.get("hand_in",false) and labels.any(func(line): return font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,7).x>137):
		font = art.small_font(font)
		size = 4
	for title: String in labels:
		for i in title.length():
			if not font.has_char(title.unicode_at(i)):
				font = providers.presentation.literal(title,"small-ui").font
				size = 7
				break
	picker = preload("res://scripts/ui/classic_list_picker.gd").new()
	canvas.add_child(picker)
	picker.position = Vector2(60,36)
	var arrows := {}
	for key: String in ["previous","next"]:
		arrows[key] = preload("res://scripts/save/presentation.gd").text(providers.definitions,providers.presentation.locale,key,key.capitalize(),{},"quick-use")
	picker.configure(labels,font,image.get("texture"),false,0,0,thumb.get("texture"),9,size,arrows)
	picker.item_activated.connect(func(index: int): submit(layer.data.responses[index]))
	call_deferred("focus_current",picker.buttons[0])

func submit(response: String) -> Dictionary:
	if response=="ok" and _page_index+1<_pages.size() and windows.top().get("id")==layer.id:
		_page_index += 1
		var canvas := _scroll.get_parent().get_parent()
		_scroll.get_parent().hide()
		_scroll.get_parent().queue_free()
		_page(canvas)
		return {"ok":true}
	if response=="ok" and layer.data.get("quest")=="recovery" and windows.top().get("id")==layer.id:
		if picker==null:
			var canvas := _scroll.get_parent().get_parent()
			_scroll.get_parent().hide()
			_choices(canvas,_shell.get_ref().host.controller.providers)
		return {"ok":true}
	return super(response)

func _question(panel: Panel) -> void:
	panel.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	var width := clampf(ceilf(maxf(panel.size.x,152)/22)*22,44,308)
	var height := ceilf((panel.size.y+12)/22)*22
	panel.size = Vector2(width,height)
	panel.position = Vector2((320-width)*0.5,0)
	_scroll.position = Vector2(0,2)
	_scroll.size.x = width
	heading = _scroll.get_child(0)
	var mark := Label.new()
	mark.text = " > "
	mark.position = Vector2(0,_scroll.position.y+_scroll.size.y+12)
	panel.add_child(mark)
	field = LineEdit.new()
	for control: Control in [mark,field]:
		control.add_theme_font_override("font",heading.get_theme_font("font"))
		control.add_theme_font_size_override("font_size",7)
		control.add_theme_color_override("font_color",heading.get_theme_color("font_color"))
		control.add_theme_color_override("font_shadow_color",heading.get_theme_color("font_shadow_color"))
		control.add_theme_constant_override("shadow_offset_x",1)
		control.add_theme_constant_override("shadow_offset_y",1)
	for style: String in ["normal","focus","read_only"]: field.add_theme_stylebox_override(style,StyleBoxEmpty.new())
	field.max_length = 20
	field.caret_blink = true
	field.text = layer.data.get("draft","")
	field.position = mark.position+Vector2(mark.get_combined_minimum_size().x,0)
	field.size = Vector2(width-field.position.x,8)
	panel.add_child(field)
	field.text_changed.connect(func(value: String): windows.update_data(layer.id,{"draft":value}))
	field.focus_entered.connect(func(): windows.remember_focus(layer.id,"input"))
	field.text_submitted.connect(func(_value: String): submit("submit"))
	call_deferred("focus_current",field)

func _process(delta: float) -> void:
	super(delta)
	var area := get_viewport_rect().size
	var preference: float = _shell.get_ref().host.controller.providers.view_composition.effective_ui_scale()
	var factor := minf(minf(area.x/320,area.y/240)*preference,minf(area.x/308,area.y/176))
	scale = Vector2(factor,1.2*factor)
	position = (area-Vector2(320,240)*factor)*0.5

func route(event: InputEvent) -> bool:
	var shell: RefCounted = _shell.get_ref()
	if not visible or not shell.quit_phase.is_empty() or windows.top().get("id") != layer.id: return false
	var value: Dictionary = shell.action_input.physical_binding(event)
	if value.is_empty(): return false
	if layer.data.get("merchant",false):
		if value.kind!="key" or value.code not in [KEY_T,KEY_S,KEY_E,KEY_ESCAPE]: return false
		if value.pressed and not value.echo: _answer({KEY_T:"talk",KEY_S:"service"}.get(value.code,"cancel"))
		return true
	if layer.data.kind=="guild":
		if value.kind=="key" and value.code==KEY_ESCAPE:
			if value.pressed and not value.echo: submit("cancel")
			return true
		if layer.data.stage=="menu":
			var resign := KEY_S if layer.data.shortcut==KEY_R else KEY_R
			var keys := [resign if layer.data.member else KEY_J,KEY_T,layer.data.shortcut,KEY_E]
			if value.kind!="key" or value.code==0 or value.code not in keys: return false
			var action: String = "cancel" if value.code==KEY_E else layer.data.responses[keys.find(value.code)]
			if value.pressed and not value.echo:
				if action=="join": _answer(action)
				else:
					_guild_key = value.code
					_cue()
			elif not value.pressed and _guild_key==value.code:
				_guild_key = 0
				submit(action)
			return true
	if picker!=null:
		if picker.has_method("navigate") and value.kind=="key" and value.code in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
			if value.pressed: picker.navigate(value.code)
			return true
		if value.kind=="key" and value.code in [KEY_ENTER,KEY_KP_ENTER]:
			if value.pressed and not value.echo: submit("cancel" if picker.selected<0 else layer.data.responses[picker.selected])
			return true
		return false
	if layer.data.has("quest") and value.kind=="key" and value.code==KEY_ESCAPE:
		if value.pressed and not value.echo: submit("cancel" if layer.data.get("quest")=="recovery" else "ok")
		return true
	if value.kind == "mouse" and value.code in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		if value.pressed: _scroll.scroll_vertical += -_scroll_step if value.code == MOUSE_BUTTON_WHEEL_UP else _scroll_step
		return true
	if layer.data.kind=="private" or layer.data.get("stage") in ["confirm","service-confirm"]:
		if value.kind=="key" and value.code in [KEY_Y,KEY_N]:
			if value.pressed and not value.echo: _answer("yes" if value.code==KEY_Y else "no")
			return true
		return false
	if field != null: return false
	var mouse: bool = value.kind == "mouse" and value.code in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_MIDDLE]
	var confirm: bool = value.kind == "key" and value.code in [KEY_ENTER,KEY_KP_ENTER]
	if value.kind in ["button","trigger"]: confirm = shell.host.controller.controls.resolve_ui(value.kind,value.code) == "ui_confirm"
	if not mouse and not confirm: return false
	var code := "%s/%s"%[value.kind,value.code]
	if value.pressed: _pressed = code
	elif _pressed == code:
		_pressed = ""
		submit("ok")
	return true

func _service_menu(canvas: Control, providers: RefCounted) -> void:
	var art: RefCounted = providers.creation_art
	var merchant: bool = layer.data.get("merchant",false)
	var member: bool = layer.data.get("member",false)
	var image: Dictionary = art.resolve("talk.merchant" if merchant else ("guild.member" if member else "guild.applicant"))
	var blank := 1 if merchant else 2
	var defaults := ["Talk","","Exit"] if merchant else ["Join Guild","Talk","","Exit"]
	var extent := Vector2(130,42 if merchant else 51)
	var panel := TextureRect.new()
	# DFU BaseScreenComponent applies Middle after Position (0,50).
	panel.position = (Vector2(320,200)-extent)/2
	panel.size = extent
	panel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	panel.texture = image.get("texture")
	canvas.add_child(panel)
	var rects := [Rect2(5,5,120,7),Rect2(5,14,120,7),Rect2(5,23,120,7),Rect2(44,33,43,15)]
	if merchant: rects = [Rect2(5,5,120,7),Rect2(5,14,120,7),Rect2(44,24,43,15)]
	for i in rects.size():
		if not merchant and i==2 and not layer.data.shortcut: continue
		var key: String = "cancel" if i==rects.size()-1 else layer.data.responses[i]
		var button := Button.new()
		button.name = key
		button.flat = true
		button.clip_text = true
		button.position = rects[i].position
		for state in ["normal","hover","pressed","disabled","focus"]: button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		button.add_theme_font_size_override("font_size",1)
		button.size = rects[i].size
		panel.add_child(button)
		var caption: String = layer.data.labels[i]
		if not image.ok or i==blank or (member and i==0) or caption!=defaults[i]:
			# Reuse the blank service strip from the selected skin so a
			# translated row never draws over baked-in lettering.
			if image.ok and i!=blank:
				var backing := TextureRect.new()
				var atlas := AtlasTexture.new()
				atlas.atlas = panel.texture
				var source := Vector2(atlas.atlas.get_size())/extent
				atlas.region = Rect2(rects[blank].position*source,rects[blank].size*source)
				backing.texture = atlas
				backing.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				backing.size = button.size
				backing.mouse_filter = MOUSE_FILTER_IGNORE
				button.add_child(backing)
			var label := Label.new()
			label.text = caption
			var font: Font = art.popup_font(ThemeDB.fallback_font)
			for n in caption.length():
				if not font.has_char(caption.unicode_at(n)):
					var localized: Dictionary = providers.presentation.literal(caption,"small-ui")
					font = localized.font
					label.text = localized.text
					break
			if font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,7).x>button.size.x:
				font = art.small_font(font)
				button.tooltip_text = caption
			label.add_theme_font_override("font",font)
			label.add_theme_font_size_override("font_size",7)
			label.add_theme_color_override("font_color",Color("f3ef2c"))
			label.add_theme_color_override("font_shadow_color",Color("322b18"))
			label.add_theme_constant_override("shadow_offset_x",1)
			label.add_theme_constant_override("shadow_offset_y",1)
			label.position.y = 1
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.clip_text = true
			label.size = button.size
			label.mouse_filter = MOUSE_FILTER_IGNORE
			button.add_child(label)
			# Size after theme propagation. A provisional fallback font can
			# otherwise leave a long service name wider than the 120px row.
			label.size = rects[i].size
			if i==blank:
				label.add_theme_constant_override("shadow_offset_x",0)
				label.add_theme_constant_override("shadow_offset_y",0)
		button.button_down.connect(_cue)
		button.pressed.connect(submit.bind(key))
		answers[key] = button
	call_deferred("focus_current",answers.cancel)

func _private(panel: Panel) -> void:
	var art: RefCounted = _shell.get_ref().host.controller.providers.creation_art
	var width := clampf(ceilf(panel.size.x/22)*22,132,308)
	var height := ceilf((panel.size.y+20)/22)*22
	panel.size = Vector2(width,height)
	panel.position = (Vector2(320,200)-panel.size)/2
	_scroll.position = Vector2(10,10)
	_scroll.size = Vector2(width-20,height-40)
	for key: String in ["yes","no"]:
		var button := Button.new()
		button.text = key.capitalize()
		button.position = Vector2(width/2+(-48 if key=="yes" else 16),height-28)
		panel.add_child(button)
		preload("res://scripts/ui/creation_popup.gd").style_choice(button,art,key,ThemeDB.fallback_font)
		button.pressed.connect(_answer.bind(key))
		answers[key] = button
	call_deferred("focus_current",answers.no)

func _cue() -> void:
	var shell: RefCounted = _shell.get_ref()
	shell.host.controller.providers.creation_art.play_dialog_click(shell.host)

func _answer(key: String) -> void:
	if windows.top().get("id")!=layer.id: return
	_cue()
	submit(key)
