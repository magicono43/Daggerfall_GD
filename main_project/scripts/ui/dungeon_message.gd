extends "res://scripts/session/session_prompt.gd"
## RDB text and riddles share the session's required-choice and IME owner.
## The world stays visible. The sender alone resolves an accepted reply.
const Message = preload("res://scripts/ui/status_view.gd")
const Tavern = preload("res://scripts/ui/tavern_menu.gd")
var _tavern: TextureRect
var _shell: WeakRef
var _pressed := ""
var _guild_key := 0
var _scroll: ScrollContainer
var picker: Control
var _pages: Array[String] = []
var _page_index := 0
var _scroll_step := 16
var _delivery: RefCounted
var _plan := {}
var _selected := ""
var _armed := ""
var _armed_pad := -1
var _shown := false
var _ack_on_display := false
var _epoch := 0
var _frame: RefCounted

func _canvas(shell: RefCounted, ticket: Dictionary, callback: Callable) -> Control:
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
	return canvas

# Build the actual controls while CORE still owns the cover. Only the
# first visible draw can acknowledge a page or award a clue.
func stage_native(shell: RefCounted, ticket: Dictionary, callback: Callable, plan: Dictionary) -> bool:
	hide()
	_canvas(shell,ticket,callback)
	_delivery = callback.get_object()
	presentation = shell.host.controller.providers.presentation
	_page_index = layer.data.page
	if plan.locale!=presentation.locale or _page_index>=plan.pages.size(): return false
	plan.scroll = 0
	commit_locale(plan)
	return is_instance_valid(_scroll) and (_page_index+1<_pages.size() or answers.keys()==plan.labels.keys())

func reveal_native() -> void:
	presentation.bind_view(self)
	_process(0)
	show()
	_wait_for_draw()

func open(shell: RefCounted, ticket: Dictionary, callback: Callable) -> void:
	var canvas := _canvas(shell,ticket,callback)
	if layer.data.get("tavern",false):
		_frame = preload("res://scripts/ui/navigation_frame.gd").new()
		_frame.use_navigation(layer.data.resumed)
		shell.action_input.controller_changed.connect(_controller_changed)
		_tavern = Tavern.new()
		canvas.add_child(_tavern)
		presentation = shell.host.controller.providers.presentation
		presentation.bind_view(self)
		commit_locale(prepare_locale(presentation.locale))
		_process(0)
		return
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
		if layer.data.has("problem"):
			var description := Label.new()
			description.text = layer.data.problem
			description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			description.size = Vector2(310,32)
			description.position = Vector2(5,2)
			description.add_theme_font_size_override("font_size",8)
			canvas.add_child(description)
		_process(0)
		return
	if layer.data.has("refusal"):
		presentation = shell.host.controller.providers.presentation
		presentation.bind_view(self)
	if layer.data.get("authored",false):
		_delivery = resolve.get_object()
		presentation = shell.host.controller.providers.presentation
		_page_index = layer.data.page
		var plan := prepare_locale(presentation.locale)
		if not plan.ok:
			windows.retire_layer(layer.id,layer.scope)
			return
		presentation.bind_view(self)
		commit_locale(plan)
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

func prepare_locale(selected: String) -> Dictionary:
	if _tavern!=null:
		return {"ok":true,"window":layer.id,"context":bound_context,"scope":layer.scope,
			"labels":Tavern.captions(_shell.get_ref().host.controller.providers,selected)}
	if layer.data.has("refusal"):
		var output := preload("res://scripts/ui/talk_words.gd").display(_shell.get_ref(),layer.data.refusal,selected)
		return output.merged({"window":layer.id,"context":bound_context,"scope":layer.scope})
	if _delivery==null: return super(selected)
	if not _delivery.current(layer.id) or windows.context_generation!=bound_context: return {"ok":false}
	var plan: Dictionary = _delivery.project(layer.id,selected)
	if not plan.ok or _page_index>=plan.pages.size(): return {"ok":false}
	plan.epoch = _epoch
	plan.index = _page_index
	plan.window = layer.id
	plan.selection = _selected
	plan.scroll = _scroll.scroll_vertical if is_instance_valid(_scroll) else 0
	return plan

func locale_plan_current(plan: Dictionary) -> bool:
	if _delivery==null: return super(plan)
	return is_inside_tree() and visible and _delivery.current(plan.window) and windows.context_generation==bound_context and _epoch==plan.epoch and plan.index==_page_index and plan.selection==_selected

func commit_locale(plan: Dictionary) -> void:
	if _tavern!=null:
		_tavern.display(self,_shell.get_ref().host.controller.providers,plan.labels)
		return
	if layer.data.has("refusal"):
		var canvas := _scroll.get_parent().get_parent()
		_scroll.get_parent().hide()
		_scroll.get_parent().queue_free()
		_scroll = Message.parchment(canvas,_shell.get_ref().host.controller.providers,plan.text,"DungeonText").scroll
		return
	if _delivery==null:
		super(plan)
		return
	_plan = plan
	_pages.clear()
	for page in plan.pages:
		_pages.append("\n".join(page.map(func(line):return line[0])))
	_rebuild(plan.scroll)

func _rebuild(anchor: int) -> void:
	_epoch += 1
	_disarm()
	_shown = false
	answers.clear()
	if is_instance_valid(_scroll):
		var panel := _scroll.get_parent()
		panel.hide()
		panel.queue_free()
	_page(get_child(0))
	_scroll.set_deferred("scroll_vertical",anchor)
	if _page_index+1==_pages.size() and not _plan.labels.is_empty(): _buttons()
	if visible: _wait_for_draw()

func _wait_for_draw() -> void:
	if DisplayServer.get_name()=="headless":
		call_deferred("_settled",_epoch)
	else:
		# A queued or withdrawn page has not proved presentation.
		draw.connect(_settled.bind(_epoch),CONNECT_ONE_SHOT|CONNECT_DEFERRED)
		queue_redraw()

func _settled(epoch: int) -> void:
	if not is_inside_tree() or epoch!=_epoch or not visible or not _delivery.current(layer.id): return
	if answers.has(_selected): focus_current(answers[_selected])
	_shown = _delivery.shown(layer.id,_page_index,self)
	if not _shown and windows.top().get("id")==layer.id: windows.retire_layer(layer.id,layer.scope)
	elif _shown and _ack_on_display:
		_ack_on_display = false
		submit("ok")

func _buttons() -> void:
	if _frame==null:
		_frame = preload("res://scripts/ui/navigation_frame.gd").new()
		_shell.get_ref().action_input.controller_changed.connect(_controller_changed)
	var panel: Panel = _scroll.get_parent()
	var providers: RefCounted = _shell.get_ref().host.controller.providers
	var count: int = _plan.labels.size()
	var spacing := 32-(count-2)*4
	var max_width := (288-spacing*(count-1))/count
	var total := -spacing
	var height := 16
	for id: String in _plan.labels:
		var button := Button.new()
		panel.add_child(button)
		button.text = _plan.labels[id]
		var sprite: String = {"3":"yes","4":"no"}.get(id,id)
		if sprite in ["yes","no"] and button.text==sprite.capitalize():
			preload("res://scripts/ui/creation_popup.gd").style_choice(button,providers.creation_art,sprite,ThemeDB.fallback_font)
		else:
			var face: Font = providers.creation_art.popup_font(ThemeDB.fallback_font)
			for ch in button.text:
				if not face.has_char(ch.unicode_at(0)): face = presentation.font("small-ui",_plan.locale)
			button.add_theme_font_override("font",face)
			button.add_theme_font_size_override("font_size",7)
			for state in ["normal","hover","pressed","focus"]:
				var style := StyleBoxFlat.new()
				style.bg_color = Color.TRANSPARENT if state=="focus" else Color("353339") if state=="pressed" else Color("4d4a50")
				style.border_color = Color("f3ef2c") if state=="focus" else Color("928e8c")
				style.set_border_width_all(1)
				style.set_content_margin_all(3)
				button.add_theme_stylebox_override(state,style)
			for state in ["font_color","font_focus_color","font_hover_color","font_pressed_color"]:
				button.add_theme_color_override(state,Color("f3ef2c"))
			button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			button.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
			button.size = Vector2(clampi(ceili(face.get_string_size(button.text,HORIZONTAL_ALIGNMENT_LEFT,-1,7).x)+16,32,max_width),16)
			var ink := face.get_multiline_string_size(button.text,HORIZONTAL_ALIGNMENT_CENTER,button.size.x-6,7,-1,TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE)
			button.size.y = maxf(16,ceilf(ink.y)+6)
		height = maxi(height,ceili(button.size.y))
		total += ceili(button.size.x)+spacing
		answers[id] = button
		_frame.styled(button)
		button.focus_entered.connect(_highlight.bind(id))
	var width := maxf(panel.size.x,ceilf((total+20.0)/22.0)*22.0)
	panel.size = Vector2(width,minf(176,panel.size.y+height+4))
	panel.position = (Vector2(320,200)-panel.size)/2
	_scroll.size.y = minf(_scroll.size.y,panel.size.y-height-24)
	_scroll.position = Vector2((width-_scroll.size.x)/2,(panel.size.y-height-4-_scroll.size.y)/2)
	var x := (width-total)/2
	for button: Button in answers.values():
		button.position = Vector2(x,_scroll.position.y+_scroll.size.y+4+(height-button.size.y)/2)
		x += button.size.x+spacing

func _highlight(id: String) -> void:
	if not answers.has(id) or not _delivery.current(layer.id): return
	if _selected!=id: _disarm()
	_selected = id
	windows.remember_focus(layer.id,id)

func _disarm() -> void:
	_pressed = ""
	_armed = ""
	_armed_pad = -1

func _controller_changed() -> void:
	if _armed_pad<0: return
	var input: RefCounted = _shell.get_ref().action_input
	if input.selected_controller!=_armed_pad or _armed_pad not in input.controllers():
		_disarm()

func back() -> void:
	if _delivery==null: return
	if layer.data.policy!="locked": submit(layer.data.policy)
	elif _plan.labels.is_empty():
		if _shown: submit("ok")
		else: _ack_on_display = true

func _authored_input(event: InputEvent, value: Dictionary) -> bool:
	var code: int = value.code
	var shell: RefCounted = _shell.get_ref()
	var action: String = shell.host.controller.controls.resolve_ui(value.kind,code) if value.kind in ["button","trigger"] else ""
	var key := code if value.kind=="key" else 0
	var pad := code if value.kind=="button" else -1
	var edge := "%s/%s"%[value.kind,code]
	if value.get("echo",false): return true
	if key==KEY_ESCAPE or action=="ui_back":
		if value.pressed: back()
		return true
	if key in [KEY_PAGEUP,KEY_PAGEDOWN] or (value.kind=="mouse" and code in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]):
		if value.pressed: _scroll.scroll_vertical += -_scroll_step if key==KEY_PAGEUP or code==MOUSE_BUTTON_WHEEL_UP else _scroll_step
		return true
	if not answers.is_empty() and (key in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_TAB] or pad in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN]):
		if value.pressed:
			_frame.use_navigation(true)
			var ids := answers.keys()
			var backwards := key in [KEY_LEFT,KEY_UP] or pad in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_UP]
			var index := ids.find(_selected)
			var next := posmod(index+(-1 if backwards else 1),ids.size()) if index>=0 else (ids.size()-1 if backwards else 0)
			focus_current(answers[ids[next]])
		return true
	var response := ""
	if value.kind=="mouse" and code in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_MIDDLE]:
		if answers.is_empty(): response = "ok"
		elif code==MOUSE_BUTTON_LEFT:
			for id in answers:
				if answers[id].get_global_rect().has_point(event.position): response = id
	elif key in [KEY_Y,KEY_N] and not answers.is_empty():
		response = "yes" if key==KEY_Y else "no"
		if not answers.has(response): response = "3" if key==KEY_Y else "4"
		if not answers.has(response): return true
	elif key in [KEY_ENTER,KEY_KP_ENTER] or action=="ui_confirm":
		response = "ok" if answers.is_empty() else _selected
	else: return true
	if value.pressed:
		if value.kind=="trigger" and _pressed==edge: return true
		_disarm()
		if response=="" or not _shown: return true
		if answers.has(response):
			if value.kind!="mouse": _frame.use_navigation(true)
			focus_current(answers[response])
			_cue()
		_pressed = edge
		_armed = response
		_armed_pad = value.device
	elif _pressed==edge and value.device==_armed_pad:
		var armed := _armed
		_disarm()
		if response!="" and response==armed and _shown: submit(response)
	return true

func _page(canvas: Control) -> void:
	var parts := Message.parchment(canvas,_shell.get_ref().host.controller.providers,_pages[_page_index],"QuestText")
	var panel: Panel = parts.panel
	_scroll = parts.scroll
	var label: Label = _scroll.get_child(0)
	if _delivery!=null:
		label.autowrap_trim_flags = 0
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if _plan.pages[_page_index].all(func(line):return line[1]) else HORIZONTAL_ALIGNMENT_LEFT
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
	if _delivery!=null and label.horizontal_alignment==HORIZONTAL_ALIGNMENT_LEFT and _plan.pages[_page_index].any(func(line):return line[1]):
		# Each source row keeps its own justification when wrapping.
		var rows := VBoxContainer.new()
		rows.add_theme_constant_override("separation",0)
		rows.size_flags_horizontal = SIZE_EXPAND_FILL
		_scroll.add_child(rows)
		for entry in _plan.pages[_page_index]:
			var part: Label = label.duplicate()
			part.text = entry[0]
			part.custom_minimum_size.y = row
			part.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if entry[1] else HORIZONTAL_ALIGNMENT_LEFT
			rows.add_child(part)
		label.hide()
		label.queue_free()

func _choices(canvas: Control, providers: RefCounted) -> void:
	var art: RefCounted = providers.creation_art
	var image: Dictionary = art.resolve("creation.list-picker")
	var thumb: Dictionary = art.resolve("creation.scrollbar-thumb")
	var font: Font = art.popup_font(ThemeDB.fallback_font)
	var labels: Array = layer.data.labels
	var size := 7
	# Keep the stock list bounds. Long inventory labels use the same small
	# classic face as the item details, including the quantity and index.
	if (layer.data.get("hand_in",false) or layer.data.get("reward",false)) and labels.any(func(line): return font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,7).x>137):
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
	if layer.data.get("stage")=="jobs":
		for index in picker.buttons.size():
			picker.buttons[index].pressed.connect(func(): submit(layer.data.responses[index]))
	call_deferred("focus_current",picker.buttons[0])

func submit(response: String) -> Dictionary:
	if _delivery!=null:
		if not _delivery.current(layer.id): return {"ok":false}
		if layer.data.policy!="locked" and response==layer.data.policy: return super(response)
		if not _shown: return {"ok":false}
		if _page_index+1<_pages.size():
			if response!="ok": return {"ok":false}
			_page_index += 1
			windows.update_data(layer.id,{"page":_page_index})
			_rebuild(0)
			return {"ok":true}
		if not answers.is_empty() and not answers.has(response): return {"ok":false}
		return super(response)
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
	if _frame!=null: _frame.pointer(event)
	var value: Dictionary = shell.action_input.physical_binding(event)
	if value.is_empty():
		# Unselected pads and stick noise must not reach implicit GUI navigation.
		return _frame!=null and (event is InputEventJoypadButton or event is InputEventJoypadMotion)
	if _delivery!=null: return _authored_input(event,value)
	if _tavern!=null: return _tavern_input(value)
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
		if layer.data.get("stage")=="jobs" and value.kind=="key" and value.code==KEY_ESCAPE:
			if value.pressed and not value.echo: submit("cancel")
			return true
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

func _tavern_focus(id: String) -> void:
	if _selected!=id: _disarm()
	_selected = id
	windows.remember_focus(layer.id,id)

func _tavern_input(value: Dictionary) -> bool:
	if value.kind=="mouse":
		if value.pressed: _disarm()
		return false # Native buttons require a click inside the row.
	if value.echo: return true
	var key: int = value.code if value.kind=="key" else 0
	var pad: int = value.code if value.kind=="button" else -1
	var action: String = "" if key else _shell.get_ref().host.controller.controls.resolve_ui(value.kind,value.code)
	if key==KEY_ESCAPE or action=="ui_back":
		if value.pressed:
			_disarm()
			submit("cancel")
		return true
	var order: Array = layer.data.order
	if key in [KEY_UP,KEY_DOWN,KEY_TAB] or pad in [JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN]:
		if value.pressed:
			_disarm()
			_frame.use_navigation(true)
			var step := -1 if key==KEY_UP or pad==JOY_BUTTON_DPAD_UP else 1
			focus_current(answers[order[posmod(order.find(_selected)+step,order.size())]])
		return true
	var id := ""
	if action=="ui_confirm" or key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
		id = _selected
	elif key>=KEY_A and key<=KEY_Z:
		for candidate: String in order:
			if layer.data.shortcuts[candidate]==String.chr(key): id = candidate
	if id=="": return true
	var edge := "%s/%s"%[value.kind,value.code]
	if value.pressed:
		if _pressed!="": return true
		_frame.use_navigation(true)
		focus_current(answers[id])
		# Room uses DFU's normal simulated click. The three explicit
		# keyboard handlers cue now but dispatch on matching release.
		if key>=KEY_A and key<=KEY_Z and id=="room":
			_answer(id)
			return true
		_pressed = edge
		_armed = id
		_armed_pad = value.device
		_cue()
	elif _pressed==edge and _armed_pad==value.device and _armed==id:
		_disarm()
		submit(id)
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
