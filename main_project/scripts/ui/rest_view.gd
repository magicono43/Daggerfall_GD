extends Control
const TARGETS := ["timed","healed","loiter","stop","back","duration","confirm","cancel","elapsed","counter","retry","dismiss"]
## Stock DFU composition in 320x200 pixels with 1.2 aspect correction.
## UI submits requests/Stop and reads TIME; it owns no recovery or game clock.
var shell: RefCounted
var layer := ""
var scope := ""
var mode := ""
var prompt := false
var feedback := ""
var buttons := {}
var _canvas: Control
var _counter: Label
var _elapsed: Label
var _edit: LineEdit
var _textures := {}
var _phase := ""
var _generation := 0
var _focus := "timed"
var _last_size := Vector2.ZERO
var _scale := -1.0
var _down := {}
var _eligibility := {}
var _poll := 0.0
var _label_override := false
var _reason_override := false
var _was_foreground := false
var _keyboard_navigation := false
var _popup: Control
var _dismiss_action := Callable()
var _admission_only := false
var _earned_at_open := -1
## Trusted replacement factories may opt into an exact elapsed readout.
var show_elapsed := false
func bind(game_shell: RefCounted) -> void: shell = game_shell
func capabilities() -> Dictionary:
	return {"contract":"rest-view-v1","targets":TARGETS}
func _ready() -> void:
	name = "RestWindow"; z_index = 18; mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	shell.core.rest.changed.connect(refresh)
	shell.core.retiring.connect(retire)
func active() -> bool: return not layer.is_empty() and shell.windows.top().get("id") == layer
func explicit_text(key: String) -> String:
	var presentation: RefCounted = shell.host.controller.providers.presentation
	var read: Dictionary = preload("res://scripts/data/text_catalog.gd").lookup(shell.core.actors.definitions,"rest",key,presentation.locale)
	# Shipped English is an authoring catalog; a policy's literal override still
	# wins over that fallback. Explicit locale/package text has normal precedence.
	if not read.ok or (read.get("resolved_locale") == "en" and str(read.get("winner",{}).get("provider","")).begins_with("@shipped/")): return ""
	return preload("res://scripts/save/presentation.gd").literal(read.tokens,{})
func localized(key: String, fallback: String) -> String:
	var translated := explicit_text(key)
	return fallback if translated.is_empty() else translated
func label(id: String) -> String: return localized("label."+id,shell.core.rest.policy.labels.get(id,id))
func open() -> Dictionary:
	if not layer.is_empty() or not shell.windows.top().is_empty(): return {"ok":false,"reason":"Close the current window before resting."}
	var owner: RefCounted = shell.core.rest
	var admitted: Dictionary = owner.open_menu()
	if not admitted.ok: return {"ok":false,"reason":"Rest is unavailable for this session."}
	if shell.ground != null:
		var prepared: Dictionary = shell.ground.prepare_save_capture(owner.scope)
		if not prepared.ok: owner.close_menu(); return prepared
	_poll_eligibility()
	_admission_only = not _eligibility.values().any(func(value): return value.get("ok",false) and value.get("kind") == "allowed")
	var denied := ""
	if _admission_only:
		var reasons: Array = []
		for value: Dictionary in _eligibility.values(): reasons.append(value.get("reason","unverified"))
		reasons.sort_custom(func(a,b): return owner.policy.reasons[a].priority > owner.policy.reasons[b].priority if owner.policy.reasons[a].priority != owner.policy.reasons[b].priority else a < b)
		denied = reasons[0]
		if denied == "threat": owner.denied_by_enemy()
	var art: RefCounted = shell.host.controller.providers.rest_art
	for key in ["selection","past","remaining"]:
		if _admission_only: break
		var read: Dictionary = art.resolve("rest."+key)
		if not read.ok: owner.close_menu(); return {"ok":false,"reason":"Required classic rest artwork is unavailable: "+key}
		_textures[key] = read.texture
	scope = owner.scope
	var definition: Dictionary = shell.core.actors.definitions.query("time.rest","policies","dungeon")
	_label_override = not str(definition.record.fields.labels.provider).begins_with("@shipped/")
	_reason_override = not str(definition.record.fields.reasons.provider).begins_with("@shipped/")
	var opened: Dictionary = shell.windows.open("rest-blocked" if _admission_only else "rest",scope,{"required_choice":true},false)
	if opened.kind != "applied": owner.close_menu(); return {"ok":false}
	var level: Dictionary = shell.core.actors.level_summary(scope,shell.core.player_actor)
	_earned_at_open = level.view.earned if level.ok else -1
	layer = opened.id; mode = ""; prompt = false; feedback = message(denied) if _admission_only else ""; _phase = ""; _focus = "dismiss" if _admission_only else "timed"
	_was_foreground = false; _keyboard_navigation = false
	visible = true; rebuild()
	return {"ok":true}
func close() -> void:
	if not active(): return
	if shell.core.rest.active(): shell.core.rest.stop(shell.core.rest.projection().activity); return
	shell.core.rest.close_menu(_dismiss)

func _dismiss() -> void:
	var outcome: Dictionary = shell.core.rest.projection()
	if shell.windows.close(layer,true).kind != "applied": return
	var previous := _earned_at_open
	_earned_at_open = -1
	layer = ""; scope = ""; visible = false
	_textures.clear(); buttons.clear(); _eligibility.clear(); _down.clear()
	if is_instance_valid(_canvas): _canvas.queue_free()
	_canvas = null; _edit = null; _dismiss_action = Callable()
	# Every held attack/movement control must return to neutral after rest.
	shell.action_input.native_handoff(); shell.schedule_render()
	# Both holds are gone. Only CHAR can recognize the just-completed skill
	# checkpoint. Live gains still need new eligibility and the usual safety.
	if previous < 0 or not outcome.get("settled",false) or outcome.mode == "loiter" or outcome.elapsed_ms <= 0 or outcome.reason == "dead": return
	if not shell.quit_phase.is_empty() or not shell.windows.top().is_empty(): return
	var level: Dictionary = shell.core.actors.level_summary(outcome.session,outcome.actor)
	if not level.ok or not level.view.automatic or level.view.pending <= 0: return
	if level.view.earned <= previous and not shell.core.actors.rewards.rest_claim_due(outcome.session): return
	if shell.ground != null: shell.ground.retry_activity()
	if shell.core.actors.rewards.safety(outcome.session).ok: shell.open_character()
func back() -> void:
	if _admission_only: close()
	elif prompt: prompt = false; feedback = ""; _focus = mode; rebuild()
	elif not feedback.is_empty() and not shell.core.rest.active(): feedback = ""; _focus = mode; rebuild()
	else: close()
func retire(session: String) -> void:
	if session != scope: return
	_earned_at_open = -1
	layer = ""; scope = ""; visible = false; buttons.clear(); _textures.clear(); _eligibility.clear(); _down.clear()
	if is_instance_valid(_canvas): _canvas.queue_free()
	_canvas = null; _edit = null; _dismiss_action = Callable()
func click() -> void:
	var art: RefCounted = shell.host.controller.providers.creation_art
	if art != null: art.play_dialog_click(shell.host)
func _poll_eligibility() -> void:
	_eligibility.clear()
	for choice in ["timed","healed","loiter"]: _eligibility[choice] = shell.core.rest.query(choice)
func choice_hint(control: Button, eligibility: Dictionary) -> void:
	var hint: String = control.get_meta("caption_hint","")
	if eligibility.get("kind") != "allowed":
		hint = control.get_meta("accessible_label")+" - "+message(eligibility.get("reason","unverified"))
	if control.tooltip_text != hint: control.tooltip_text = hint
func choose(choice: String) -> void:
	if not active() or shell.core.rest.active(): return
	mode = choice; feedback = ""
	var allowed: Dictionary = shell.core.rest.query(choice)
	if not allowed.ok or allowed.kind != "allowed":
		feedback = message(allowed.get("reason","unverified")); rebuild(); return
	if choice == "healed": submit()
	else: prompt = true; _focus = "duration"; rebuild()
func submit() -> void:
	if not active(): return
	var value: String = _edit.text if is_instance_valid(_edit) else ""
	var result: Dictionary = shell.core.rest.start(mode,value)
	if result.get("kind") == "cancelled": prompt = false; feedback = ""; rebuild(); return
	if not result.ok or result.get("kind") == "blocked":
		feedback = message(result.get("reason","unverified")); rebuild(value); return
	prompt = false; feedback = ""; _focus = "stop"; refresh(); rebuild()
func message(reason: String) -> String:
	return localized("reason."+reason,shell.core.rest.policy.reasons.get(reason,{"message":reason}).message)
func result_text(p: Dictionary) -> String:
	if p.reason not in ["complete","stopped"]: return message(p.reason)
	var result_key: String = "timed" if p.mode == "healed" and p.reason == "stopped" else p.mode
	var translated := explicit_text("result."+result_key)
	if not translated.is_empty(): return translated
	if _reason_override or not explicit_text("reason."+p.reason).is_empty(): return message(p.reason)
	var fallback: String = {"timed":"You wake up.","loiter":"You have finished loitering.","healed":"You are healed."}[p.mode]
	# A stopped heal-until request must not claim that a deficit was healed.
	if p.mode == "healed" and p.reason == "stopped": fallback = "You wake up."
	return fallback
func navigation(enabled: bool) -> void:
	_keyboard_navigation = enabled
	for control: Button in buttons.values():
		var style := control.get_theme_stylebox("focus") as StyleBoxFlat
		if style != null: style.set_border_width_all(1 if enabled else 0)
static func elapsed_text(ms: int) -> String:
	return "%dh %02dm %02d.%03ds" % [ms/3600000,(ms/60000)%60,(ms/1000)%60,ms%1000]
static func counter_text(p: Dictionary) -> String:
	# Count completed game hours, never ceil a partial hour or use wall time.
	var elapsed: int = maxi(0,int(p.get("elapsed_ms",0)))
	return str(elapsed/3600000) if p.get("mode") == "healed" else str(p.get("remaining_hours",0))
func refresh() -> void:
	if layer.is_empty(): return
	var p: Dictionary = shell.core.rest.projection()
	var phase: String = p.get("phase","")
	if p.get("settled",false) and p.get("reason") == "dead": close(); return
	if phase != _phase:
		_phase = phase
		if phase in ["settled","failed"]: prompt = false; feedback = ""
		# Advancing/segment/hour are one counter view; don't destroy focused Stop.
		if phase in ["settled","failed"] or buttons.has("timed"): rebuild()
	if is_instance_valid(_counter): _counter.text = counter_text(p)
	# Exact owner elapsed remains available to accessibility, tooltips and mod
	# views without adding a second status panel to the stock DFU composition.
	if buttons.has("stop"): buttons.stop.tooltip_text = label("stop")+" — "+label("elapsed")+": "+elapsed_text(p.get("elapsed_ms",0))
	if is_instance_valid(_elapsed): _elapsed.text = label("elapsed")+": "+elapsed_text(p.get("elapsed_ms",0))
func _process(delta: float) -> void:
	if layer.is_empty(): return
	visible = active() and shell.quit_phase.is_empty()
	if visible and not _was_foreground:
		if prompt and is_instance_valid(_edit): _edit.grab_focus()
		elif buttons.has(_focus): buttons[_focus].grab_focus()
	_was_foreground = visible
	if not visible: return
	var view_scale: float = shell.host.controller.providers.view_composition.effective_ui_scale()
	if get_viewport_rect().size != _last_size or view_scale != _scale: geometry(view_scale)
	_poll += delta
	if _poll > 0.25 and not shell.core.rest.active() and shell.core.rest.projection().is_empty():
		_poll = 0; _poll_eligibility()
		for key in _eligibility:
			if buttons.has(key): choice_hint(buttons[key],_eligibility[key])
	refresh()
func geometry(view_scale: float) -> void:
	_last_size = get_viewport_rect().size; _scale = view_scale
	if not is_instance_valid(_canvas): return
	var fit := minf(_last_size.x/320.0,_last_size.y/240.0)
	# Enlarge the compact controls independently, bounded by their actual content.
	var factor := minf(fit*view_scale,minf(_last_size.x/284.0,_last_size.y/190.0))
	_canvas.scale = Vector2(factor,factor*1.2)
	_canvas.position = (_last_size-Vector2(320,240)*factor)/2
func ink(parent: Control, text: String, rect: Rect2, wrapped := false) -> Label:
	var node := Label.new()
	# Set wrapping before text/size: an unwrapped minimum would permanently
	# enlarge the detached label before the next layout notification.
	if wrapped: node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.text = text; node.position = rect.position; node.size = rect.size
	node.add_theme_font_override("font",shell.host.controller.providers.creation_art.popup_font(ThemeDB.fallback_font))
	node.add_theme_font_size_override("font_size",7)
	node.add_theme_color_override("font_color",Color("f3ef2c"))
	node.add_theme_color_override("font_shadow_color",Color("5d4d0c"))
	node.add_theme_constant_override("shadow_offset_x",1); node.add_theme_constant_override("shadow_offset_y",1)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE; node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Whole-label fallback uses the existing language presentation owner.
	var font: Font = node.get_theme_font("font")
	for index in text.length():
		if text.unicode_at(index) not in [10,13,32] and not font.has_char(text.unicode_at(index)):
			var localized: Dictionary = shell.host.controller.providers.presentation.literal(text,"small-ui")
			node.text = localized.text; node.add_theme_font_override("font",localized.font); break
	parent.add_child(node); return node
func button(parent: Control, id: String, text: String, rect: Rect2, callback: Callable, sprite := false) -> Button:
	var node := Button.new(); node.position = rect.position; node.size = rect.size
	node.set_meta("accessible_label",text)
	node.add_theme_font_size_override("font_size",7)
	for state in ["normal","hover","pressed","disabled","focus"]:
		var style := StyleBoxFlat.new(); style.bg_color = Color.TRANSPARENT
		if state == "focus": style.border_color = Color("c4b751"); style.set_border_width_all(1 if _keyboard_navigation else 0)
		node.add_theme_stylebox_override(state,style)
	parent.add_child(node); buttons[id] = node
	if not sprite: ink(node,text,Rect2(Vector2.ZERO,rect.size))
	elif _label_override or (id in ["timed","healed","loiter","stop"] and text != shell.core.rest.policy.labels[id]):
		var atlas := AtlasTexture.new(); atlas.atlas = _textures.selection
		var raster_scale: Vector2 = _textures.selection.get_size()/Vector2(154,41)
		atlas.region = Rect2(Vector2(5,2)*raster_scale,Vector2(40,8)*raster_scale)
		var stone := TextureRect.new(); stone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		stone.texture = atlas; stone.position = Vector2.ONE; stone.size = rect.size-Vector2(2,2); stone.mouse_filter = Control.MOUSE_FILTER_IGNORE; node.add_child(stone)
		var caption := ink(node,text,Rect2(2,1,rect.size.x-4,rect.size.y-2),true); caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		caption.size = rect.size-Vector2(4,2); caption.clip_text = true
		# Classic bitmap fonts have fixed glyph metrics. Fit a wrapped caption's
		# height explicitly; font_size alone cannot shrink those native glyphs.
		var lines := caption.get_line_count()
		var text_height := float(lines*caption.get_line_height()+maxi(0,lines-1)*caption.get_theme_constant("line_spacing"))
		caption.scale.y = minf(1.0,(rect.size.y-2)/maxf(1.0,text_height))
		caption.size.y = (rect.size.y-2)/caption.scale.y
		if caption.scale.y < 1.0: node.set_meta("caption_hint",text)
	var generation := _generation
	node.pressed.connect(func():
		if active() and generation == _generation: click(); callback.call())
	node.focus_entered.connect(func(): _focus = id)
	node.size = rect.size
	return node
func image_at(id: String, rect: Rect2) -> void:
	var node := TextureRect.new(); node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.texture = _textures[id]; node.position = rect.position; node.size = rect.size
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(node)
func popup(text: String, numeric: bool, value: String, dismiss := Callable()) -> void:
	var font: Font = shell.host.controller.providers.creation_art.popup_font(ThemeDB.fallback_font)
	var width := 284.0 if numeric else clampf(font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,7).x+28,132,284)
	var panel := Panel.new(); panel.position = Vector2((320-width)/2,82); panel.size = Vector2(width,36)
	_popup = panel
	var parchment: StyleBox = shell.host.controller.providers.creation_art.parchment_style()
	if parchment != null: panel.add_theme_stylebox_override("panel",parchment)
	_canvas.add_child(panel)
	if numeric:
		var words := ink(panel,text,Rect2(14,14,width-28,8),true); words.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var advance := words.get_theme_font("font").get_string_size(text+" ",HORIZONTAL_ALIGNMENT_LEFT,-1,7).x
		var row_y := 11.0
		if advance > width-68 or text.contains("\n"):
			var needed := float(words.get_line_count()*words.get_line_height()+maxi(0,words.get_line_count()-1)*words.get_theme_constant("line_spacing"))
			var height := minf(44,needed)
			var scroll := ScrollContainer.new(); scroll.position = Vector2(14,14); scroll.size = Vector2(width-28,height)
			scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; scroll.follow_focus = true
			panel.add_child(scroll); panel.remove_child(words); scroll.add_child(words)
			words.position = Vector2.ZERO; words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			advance = 0; row_y = 14+height+3
		panel.size.y = row_y+25
		_edit = LineEdit.new(); _edit.name = "RestHours"; _edit.text = "0" if value.is_empty() else value
		_edit.position = Vector2(14+advance,row_y); _edit.size = Vector2(40,14)
		_edit.add_theme_font_override("font",font); _edit.add_theme_font_size_override("font_size",7)
		# LineEdit retains native editing/IME/focus/submission. Render its value
		# through the same bitmap Label path as the prompt: LineEdit's glyph
		# clipping otherwise cuts this external fixed-atlas font's digits.
		for color in ["font_color","font_selected_color","caret_color","selection_color"]: _edit.add_theme_color_override(color,Color.TRANSPARENT)
		_edit.add_theme_stylebox_override("normal",StyleBoxEmpty.new()); _edit.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
		_edit.max_length = 8; _edit.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_edit.tooltip_text = label("hours")+" 0-"+str(int(shell.core.rest.policy.modes[mode].limit))+"; "+label("confirm")+": Enter; "+label("cancel")+": Esc"
		panel.add_child(_edit); _edit.size = Vector2(40,14); _edit.text_submitted.connect(func(_text): submit())
		var readout := ink(panel,_edit.text,Rect2(14+advance,row_y+3,40,8)); readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; readout.clip_text = true
		readout.name = "RestHourReadout"
		_edit.text_changed.connect(func(contents): readout.text = contents)
		if not feedback.is_empty():
			panel.size.y += 20
			ink(panel,feedback,Rect2(14,row_y+19,width-28,20),true)
		_edit.call_deferred("grab_focus")
		_edit.call_deferred("select_all")
	else:
		_dismiss_action = dismiss if dismiss.is_valid() else close
		var words := ink(panel,text,Rect2(12,14,width-24,8),true)
		var needed := float(words.get_line_count()*words.get_line_height()+maxi(0,words.get_line_count()-1)*words.get_theme_constant("line_spacing"))
		panel.size.y = clampf(needed+28,36,90)
		var scroll := ScrollContainer.new(); scroll.position = Vector2(12,14); scroll.size = Vector2(width-24,panel.size.y-28)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; scroll.follow_focus = true
		panel.add_child(scroll); panel.remove_child(words); scroll.add_child(words)
		words.position = Vector2.ZERO; words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var control := button(panel,"dismiss","",Rect2(Vector2.ZERO,panel.size),dismiss if dismiss.is_valid() else close)
		control.set_meta("accessible_label",text+" — "+label("confirm")); control.tooltip_text = label("confirm")
		# Keep the scroll surface above the click target so wheel/drag scrolling
		# still works for long localized text. A plain click uses the same dismiss.
		panel.move_child(control,0)
		scroll.gui_input.connect(func(event):
			if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed: control.pressed.emit())
func rebuild(value := "") -> void:
	if layer.is_empty(): return
	if is_instance_valid(_edit) and value.is_empty(): value = _edit.text
	_generation += 1; buttons.clear(); _edit = null; _counter = null; _elapsed = null; _popup = null; _dismiss_action = Callable()
	if is_instance_valid(_canvas): _canvas.hide(); _canvas.queue_free()
	_canvas = Control.new(); _canvas.size = Vector2(320,200); _canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_canvas)
	var shade := ColorRect.new(); shade.color = Color.TRANSPARENT if _admission_only else Color.BLACK; shade.size = Vector2(10000,10000); shade.position = Vector2(-5000,-5000)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP; _canvas.add_child(shade)
	var p: Dictionary = shell.core.rest.projection()
	if _admission_only:
		popup(feedback,false,""); _focus = "dismiss"
	elif shell.core.rest.active() or p.get("settled",false):
		image_at("past" if p.mode == "healed" else "remaining",Rect2(107.5,50,105,41))
		_counter = ink(_canvas,"",Rect2(111.5,62,16,8))
		button(_canvas,"stop",label("stop"),Rect2(140.5,76,40,10),func(): shell.core.rest.stop(p.activity),true)
		if show_elapsed and not p.get("settled",false): _elapsed = ink(_canvas,"",Rect2(10,94,300,10))
		if p.get("phase") == "failed":
			popup(message("unverified"),false,"")
			buttons.dismiss.free(); buttons.erase("dismiss")
			_dismiss_action = Callable() # Required settlement cannot be dismissed.
			button(_canvas,"retry",label("retry"),Rect2(90,153,140,14),func(): shell.core.rest.retry(); refresh())
			_focus = "retry"
		elif p.get("settled",false):
			popup(result_text(p),false,"")
			buttons.dismiss.tooltip_text = label("elapsed")+": "+elapsed_text(p.elapsed_ms)
			buttons.stop.disabled = true; _focus = "dismiss"
	else:
		# Media raster resolution does not redefine the view's logical geometry.
		var x := 83.0
		image_at("selection",Rect2(x,50,154,41))
		for spec in [["timed",4],["healed",53],["loiter",102]]:
			var choice: String = spec[0]
			var control := button(_canvas,choice,label(choice),Rect2(x+spec[1],63,48,24),choose.bind(choice),true)
			choice_hint(control,_eligibility.get(choice,{}))
		if prompt: popup(localized("prompt."+mode,("Loiter " if mode == "loiter" else "Rest ")+label("hours")),true,value)
		elif not feedback.is_empty():
			popup(feedback,false,"",func(): feedback = ""; _focus = mode; rebuild())
			_focus = "dismiss"
		if prompt or not feedback.is_empty():
			for key in ["timed","healed","loiter"]: buttons[key].disabled = true
	geometry(shell.host.controller.providers.view_composition.effective_ui_scale())
	if buttons.has(_focus): buttons[_focus].call_deferred("grab_focus")
	refresh()
func route(event: InputEvent) -> bool:
	if not active() or not shell.quit_phase.is_empty(): return false
	if event is InputEventMouseMotion or event is InputEventMouseButton: navigation(false)
	elif event is InputEventKey and event.pressed and event.physical_keycode in [KEY_TAB,KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]: navigation(true)
	elif event is InputEventJoypadButton and event.pressed: navigation(true)
	var binding: Dictionary = shell.action_input.physical_binding(event)
	if binding.is_empty(): return false
	var code: int = binding.code
	var family: String = binding.kind
	var pressed: bool = binding.pressed
	var echo: bool = binding.echo
	var action: String = binding.action
	if family in ["button","trigger"]:
		var ui_action: String = shell.host.controller.controls.resolve_ui(family,code)
		if not ui_action.is_empty(): action = ui_action
	if family == "mouse" and code not in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_MIDDLE] and action != "rest": return false
	var identity := family+str(code)
	if not pressed: _down.erase(identity); return false
	if echo or _down.has(identity): return true
	_down[identity] = true
	if _dismiss_action.is_valid():
		var mouse_click: bool = family == "mouse" and code in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_MIDDLE]
		var typing_key: bool = family == "key" and code not in [KEY_SHIFT,KEY_CTRL,KEY_ALT,KEY_META,KEY_CAPSLOCK,KEY_TAB,KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_PAGEUP,KEY_PAGEDOWN,KEY_HOME,KEY_END]
		if mouse_click or typing_key or action in ["ui_confirm","ui_back","rest"]:
			click(); _dismiss_action.call(); return true
	if family in ["mouse","trigger"] and action not in ["rest","ui_confirm","ui_back"]: return false
	if code == KEY_ESCAPE or action in ["rest","ui_back"]: back(); return true
	if prompt:
		if action == "ui_confirm": submit(); return true
		return false # LineEdit/GUI owns numeric input, Tab and Enter.
	var p: Dictionary = shell.core.rest.projection()
	if p.get("phase") == "failed": return false
	if p.get("settled",false):
		if code in [KEY_ENTER,KEY_SPACE] or action == "ui_confirm": click(); close(); return true
		return false
	if not feedback.is_empty():
		if code in [KEY_ENTER,KEY_SPACE]: feedback = ""; rebuild(); return true
		return false
	var shortcuts: Dictionary = shell.core.rest.policy.shortcuts
	if shell.core.rest.active():
		if code == OS.find_keycode_from_string(shortcuts.stop): click(); shell.core.rest.stop(p.activity); return true
	else:
		for choice in ["timed","healed","loiter"]:
			if code == OS.find_keycode_from_string(shortcuts[choice]): click(); choose(choice); return true
	return false
