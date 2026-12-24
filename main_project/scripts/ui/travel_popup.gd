extends Control
## The TIME quote belongs to the selected site and this opening. The view
## only holds its public projection. A warning always refers to one revision.
var dialog: Control
var view: Control
var place := ""
var modal := ""
var pane: Control
var focus := "exit"
var controls := {}
var labels := []
var details: Label
var scroll: ScrollContainer
var epoch: int

func setup(owner: Control, destination: String, background: Texture2D) -> void:
	dialog = owner
	view = dialog.view
	epoch = dialog.epoch
	size = dialog.size
	place = destination
	var art := TextureRect.new()
	art.texture = background
	art.show_behind_parent = true
	art.position = Vector2(49,28)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.size = Vector2(223,97)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(art)
	for p in [Vector2(148,97),Vector2(117,107),Vector2(129,117)]:
		labels.append(view.ink(self,"",Rect2(p,Vector2(70,10))))
	var card := Panel.new()
	card.position = Vector2(49,128)
	card.size = Vector2(223,43)
	card.add_theme_stylebox_override("panel",view.providers.creation_art.parchment_style())
	add_child(card)
	scroll = ScrollContainer.new()
	scroll.position = Vector2(8,5)
	scroll.size = Vector2(207,33)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.focus_mode = Control.FOCUS_ALL
	card.add_child(scroll)
	details = view.ink(scroll,"",Rect2(0,0,190,30))
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.clip_text = false
	details.custom_minimum_size.x = 190
	for name_: String in view.settings.trip:
		var r: Array = view.settings.trip[name_]
		var b: Button = view.button(self,"",Rect2(r[0],r[1],r[2],r[3]),true)
		b.pressed.connect(dialog._invoke.bind(_choose.bind(name_),epoch))
		b.gui_input.connect(_wheel.bind(name_))
		controls[name_] = b
	_quote()

func _draw() -> void:
	if not is_instance_valid(view) or view.settings.is_empty(): return
	for id in ["cautious" if view.trip_options.cautious else "reckless","inn" if view.trip_options.inn else "camp","foot"]:
		var rect: Array = view.settings.trip[id]
		var p := Vector2(rect[0]+2.25,rect[1]+(2.5 if rect[1]==83 else 2.0))
		draw_rect(Rect2(p,Vector2(4.75,4.75)),Color("299100"))
		draw_rect(Rect2(p,Vector2(4.3,4.1)),Color("44ff00"))
		draw_rect(Rect2(p+Vector2(2.75,0.5),Vector2(1,1)),Color("deffbf"))

func _reason(id: String) -> String:
	if id=="missing": return view.text.route_missing
	if id=="indoors": return view.text.travel_indoors
	return view.text.get(id,view.text.unavailable)

func _quote() -> void:
	var q: Dictionary = view.shell.core.travel.quote(view.destinations,view.trip_options)
	dialog.token = q
	var lines := PackedStringArray()
	var numbers := ["-","-","-"]
	if q.ok:
		numbers = [str(q.funds),str(q.gold),str((q.minutes+1439)/1440)]
		lines.append(view.text.trip_time.format({"place":place,"minutes":q.minutes}))
		lines.append(view.text.trip_inns.format(q) if view.trip_options.inn else view.text.trip_camp)
		lines.append(view.text.trip_funds.format(q))
		if q.wait>0: lines.append(view.text.trip_wait.format(q))
		if q.ill: lines.append(view.text.illness)
		if q.sun: lines.append(view.text.sun)
	else:
		lines.append(place)
		lines.append(_reason(q.reason))
	for i in labels.size(): labels[i].text = view.letters(labels[i],numbers[i])
	details.text = view.letters(details,"\n".join(lines))
	scroll.scroll_vertical = 0
	queue_redraw()
	_focus()

func _focus() -> void:
	dialog.entries = controls.values()
	dialog.entries.append(scroll)
	controls[focus].grab_focus()

func _wheel(event: InputEvent, id: String) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index in [4,5]:
		var group := ""
		if id in ["cautious","reckless"]: group = "speed"
		elif id in ["inn","camp"]: group = "lodging"
		elif id in ["foot","ship"]: group = "transport"
		if not group.is_empty():
			accept_event()
			dialog._invoke(_choose.bind(group),epoch)

func shortcut(key: int) -> String:
	if not modal.is_empty():
		if key==KEY_N or key==KEY_Y:
			dialog._invoke(_answer.bind(key==KEY_Y,pane),epoch)
			return "answer"
		return ""
	for id: String in view.settings.trip_keys:
		if key==int(view.settings.trip_keys[id]):
			if id!="exit": dialog._invoke(_choose.bind(id),epoch)
			return id
	return ""

func _choose(id: String) -> void:
	if not modal.is_empty(): return
	match id:
		"exit": dialog.dismiss(); return
		"begin":
			focus = "begin"
			if not dialog.token.ok: _message(dialog.token.reason); return
			if dialog.token.warning: _message("warning"); return
			_begin(false)
			return
		"transport","ship","foot":
			if id!="foot": _message("ship")
			return
		"speed": id = "reckless" if view.trip_options.cautious else "cautious"
		"lodging": id = "camp" if view.trip_options.inn else "inn"
	focus = id
	if id in ["cautious","reckless"]: view.trip_options.cautious = id=="cautious"
	else: view.trip_options.inn = id=="inn"
	_quote()

func _begin(consent: bool) -> void:
	var result: Dictionary = view.shell.core.travel.begin(view.destinations,dialog.token.revision,consent)
	if not result.ok and is_instance_valid(view.dialog) and view.dialog.trip==self:
		_quote()
		_message(result.reason)

func _message(id: String) -> void:
	modal = id
	pane = Control.new()
	add_child(pane)
	pane.size = size
	pane.gui_input.connect(_dismiss_notice)
	var box := Panel.new()
	box.add_theme_stylebox_override("panel",view.providers.creation_art.parchment_style())
	box.position = Vector2(32,52)
	box.size = Vector2(256,96)
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	pane.add_child(box)
	var value := _reason(id)
	if id=="warning" and not dialog.token.ill: value = view.text.sun+" "+view.text.trip_sun
	var area := ScrollContainer.new()
	area.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	area.position = Vector2(12,11)
	area.size = Vector2(232,56)
	box.add_child(area)
	var label: Label = view.ink(area,value,Rect2(0,0,214,54))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.clip_text = false
	label.custom_minimum_size.x = 214
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if id!="warning":
		area.gui_input.connect(_dismiss_notice)
		if value.length()<65:
			box.position.y = 74
			box.size.y = 52
			area.position.y = 7
			area.size.y = 20
			label.size.y = 18
	dialog.entries = []
	for answer in (["no","yes"] if id=="warning" else ["ok"]):
		var x := 91 if answer=="ok" else (40 if answer=="yes" else 143)
		var b: Button = view.button(box,view.text[answer],Rect2(x,box.size.y-24,73,13),false)
		b.pressed.connect(dialog._invoke.bind(_answer.bind(answer=="yes",pane),epoch))
		dialog.entries.append(b)
	dialog.entries[0].grab_focus()
	area.focus_mode = Control.FOCUS_ALL
	dialog.entries.append(area)

func _dismiss_notice(event: InputEvent) -> void:
	if modal!="warning" and event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		accept_event()
		dialog._invoke(_answer.bind(false,pane),epoch)

func _answer(yes: bool, owner: Control) -> void:
	if owner!=pane or modal.is_empty(): return
	var accepted := yes and modal=="warning"
	pane.hide()
	pane.queue_free()
	pane = null
	modal = ""
	_focus()
	if accepted: _begin(true)

func back() -> void:
	if not modal.is_empty(): _answer(false,pane)
	else: dialog.dismiss()
