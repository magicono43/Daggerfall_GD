extends Control
## One stack child, including the Find -> results -> preview path. A
## dismissed page cannot submit a delayed click into a subsequent page.
var view: Control
var panel: Panel
var trip: Control
var layer := ""
var kind := ""
var epoch := 0
var entries := []
var rows: Array
var source := ""
var page := 0
var capped := false
var editor: LineEdit
var picker: Control
var notice: Label
var token := {}
var focus_before: WeakRef
var _submit: Callable
const PER_PAGE := 7

func open(id: String, title: String, height := 154) -> bool:
	if not view.active(): return false
	if layer.is_empty():
		var opened: Dictionary = view.shell.windows.open("place-map-child",view.scope,{"hide_hud":true})
		if opened.kind!="applied": return false
		layer = opened.id
		var focused := get_viewport().gui_get_focus_owner()
		focus_before = weakref(focused) if focused!=null else null
		view.release_input()
	clear_page()
	kind = id
	show()
	panel = Panel.new()
	panel.size = Vector2(312,height)
	panel.position = ((size-panel.size)*0.5).floor()
	var skin: StyleBox = view.providers.creation_art.parchment_style()
	if skin!=null: panel.add_theme_stylebox_override("panel",skin)
	add_child(panel)
	view.ink(panel,title,Rect2(12,9,288,11))
	notice = view.ink(panel,"",Rect2(12,height-39,288,15))
	return true

func clear_page() -> void:
	if is_instance_valid(trip): trip.invalidate()
	epoch += 1
	if is_instance_valid(panel):
		panel.hide()
		panel.queue_free()
	panel = null
	trip = null
	entries.clear()
	rows = []
	editor = null
	picker = null
	token = {}
	kind = ""
	source = ""
	_submit = Callable()

func dismiss(validate := true) -> void:
	if layer.is_empty() or view.shell.windows.top().get("id")!=layer: return
	view.shell.windows.close(layer,true)
	if kind in ["preview","confirm"]: view.cancel_target()
	layer = ""
	clear_page()
	hide()
	var focused: Control = focus_before.get_ref() if focus_before!=null else null
	if is_instance_valid(focused) and focused.is_visible_in_tree(): focused.grab_focus()
	else: view.surface.grab_focus()
	view.shell.action_input.native_handoff()
	view.shell.schedule_render()
	if validate: view.refresh()

func _invoke(action: Callable, generation: int) -> void:
	if epoch!=generation or layer.is_empty() or not view.active() or view.shell.windows.top().get("id")!=layer: return
	if not view.refresh() or epoch!=generation: return
	view.click()
	action.call()

func _button(value: String, action: Callable, x: int, y: int, width: int) -> Button:
	var control: Button = view.button(panel,value,Rect2(x,y,width,13),false)
	control.pressed.connect(_invoke.bind(action,epoch))
	entries.append(control)
	return control

func _footer(id: String, action: Callable, slot: int) -> Button:
	return _button(view.text[id],action,12+slot*97,int(panel.size.y)-23,94)

func message(value: String, fatal := false) -> void:
	if not open("missing","",90): return
	paragraph(value,12,44)
	_footer("back",view.close if fatal else dismiss,1).grab_focus()

func repair() -> void:
	if not open("repair","",94): return
	paragraph(view.text.repair,14,43)
	_footer("builtin",view.use_stock,0).grab_focus()
	_footer("cancel",view.close,2)

func paragraph(value: String, y: int, height: int) -> void:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.position = Vector2(12,y)
	scroll.size = Vector2(288,height)
	panel.add_child(scroll)
	var label: Label = view.ink(scroll,value,Rect2(0,0,269,height))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.clip_text = false
	label.custom_minimum_size.x = 269
	if value.length()>155:
		scroll.focus_mode = Control.FOCUS_ALL
		entries.append(scroll)

func _input_line(value: String, limit: int, action: Callable) -> void:
	editor = LineEdit.new()
	editor.position = Vector2(12,28)
	editor.text = value
	editor.placeholder_text = ""
	editor.max_length = limit
	editor.keep_editing_on_text_submit = true
	editor.context_menu_enabled = false
	editor.text_changed.connect(func(current):
		if is_instance_valid(editor): view.letters(editor,current))
	view.letters(editor,value)
	editor.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	editor.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	editor.add_theme_color_override("caret_color",Color(view.settings.colors.ink))
	editor.size = Vector2(288,13)
	panel.add_child(editor)
	entries.append(editor)
	editor.grab_focus()
	editor.select_all()
	_submit = action
	var generation := epoch
	editor.text_submitted.connect(func(_value): _invoke(action,generation))

func submit() -> void:
	if _submit.is_valid(): _invoke(_submit,epoch)

func find(towns: bool) -> void:
	var prompt_display: Dictionary = view.display(view.text.find_prompt)
	var width := ceilf(prompt_display.font.get_string_size(prompt_display.text,HORIZONTAL_ALIGNMENT_LEFT,-1,7).x)
	if not towns and width<=200:
		if not open("find","",37): return
		panel.position.x = 6
		panel.size.x = 308
		view.ink(panel,view.text.find_prompt,Rect2(10,12,200,9))
		_input_line("",32,_search.bind(false))
		editor.position = Vector2(width+10,8)
		editor.size = Vector2(299-editor.position.x,13)
		notice.position = Vector2(10,21)
		notice.size.y = 10
		return
	if not open("find",view.text.find_prompt,90): return
	_input_line("",32,_search.bind(towns))
	_footer("find",submit,0)
	_footer("cancel",dismiss,2)

func _search(towns: bool) -> void:
	var result: Dictionary = view.destinations.search(editor.text,towns)
	if result.rows.is_empty():
		notice.text = view.text.empty if result.empty else view.text.missing
		editor.grab_focus()
		return
	if result.rows.size()==1 and not result.capped:
		pick(result.rows[0],"town" if towns else "search")
	else: choices(result.rows,"town" if towns else "search",0,result.capped)

func _type(row: Dictionary) -> String:
	var types: Array = view.Profile.TYPES
	var type: String = types[row.type] if row.type>=0 and row.type<types.size() else "place"
	return view.text.get(type,type)

func description(row: Dictionary) -> String:
	return row.area+" / "+_type(row)+" / "+row.id

func choices(items: Array, from: String, start := 0, limited := false) -> void:
	# Keep the annotated, paged alternative for ambiguous names, truncation
	# and cross-region search. Only simple regional results fit PICK00I0.
	if from=="search" and view.settings.scope=="region" and not limited and not items.is_empty():
		var labels := []
		var font: Font = view.providers.creation_art.popup_font(ThemeDB.fallback_font)
		for row: Dictionary in items:
			if row.name.is_empty() or row.name in labels or view.display(row.name).font!=font or font.get_string_size(row.name,HORIZONTAL_ALIGNMENT_LEFT,-1,7).x>138: break
			labels.append(row.name)
		if labels.size()==items.size():
			_results(items,labels,font)
			return
	var towns := from=="town"
	var title: String = view.text.choose
	if from=="regions": title = view.text.region
	elif towns: title = view.text.town+"  /  "+view.region_name()
	elif from=="marks": title = view.model.name
	elif from=="search" and view.settings.scope=="world": title += "  /  "+view.text.all
	if not open("choices",title,184): return
	source = from
	rows = items
	page = start
	capped = limited
	for i in range(page,mini(page+PER_PAGE,rows.size())):
		var row: Dictionary = rows[i]
		var value: String = row.get("label",row.get("name",""))
		if value.is_empty(): value = view.text.unknown
		var y := 22+(i-page)*15
		if row.has("type"):
			var main: Button = _button(value,pick.bind(row,from),12,y,152)
			main.tooltip_text = value+"  /  "+description(row)
			var sub: Label = view.ink(panel,row.area+" / "+_type(row)+" / "+row.id.get_slice("#",1),Rect2(167,y+2,135,10))
			sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		else:
			_button(value,pick.bind(row,from),12,y,288)
	if page>0: _button(view.text.previous,turn.bind(-1),12,129,62)
	if page+PER_PAGE<rows.size(): _button(view.text.next,turn.bind(1),238,129,62)
	if not rows.is_empty():
		view.ink(panel,"%d - %d / %d"%[page+1,mini(page+PER_PAGE,rows.size()),rows.size()],Rect2(123,131,96,10))
	else: notice.text = view.text.missing
	if limited: notice.text = view.text.narrow.replace("{limit}",str(rows.size()))
	if towns:
		_footer("region",regions,0)
		_footer("find",find.bind(true),1)
	elif from in ["search","picker"]: _footer("find",find.bind(false),0)
	_footer("back",dismiss,2)
	entries[0].grab_focus()

func _results(items: Array, labels: Array, font: Font) -> void:
	if not open("choices","",128): return
	rows = items
	source = "search"
	panel.position = Vector2(60,36)
	panel.size.x = 200
	panel.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	var art: RefCounted = view.providers.creation_art
	picker = preload("res://scripts/ui/classic_list_picker.gd").new()
	panel.add_child(picker)
	picker.configure(labels,font,art.resolve("creation.list-picker").get("texture"),false,0,0,
		art.resolve("creation.scrollbar-thumb").get("texture"),9,7,view.text)
	for i in rows.size():
		var item: Button = picker.buttons[i]
		item.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		item.add_theme_color_override("font_color",Color(view.settings.colors.ink))
		item.add_theme_color_override("font_focus_color",Color(view.settings.colors.ink))
		item.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
		item.focus_entered.connect(picker.select_item.bind(i))
		item.pressed.connect(_invoke.bind(pick.bind(rows[i],source),epoch))
		entries.append(item)
	entries[0].grab_focus()

func turn(direction: int) -> void:
	choices(rows,source,page+direction*PER_PAGE,capped)

func regions() -> void:
	var list := []
	for id: String in view.regions: list.append({"id":id,"name":view.regions[id].name})
	list.sort_custom(func(a,b): return a.name<b.name if a.name!=b.name else a.id<b.id)
	choices(list,"regions")

func pick(row: Dictionary, from: String) -> void:
	match from:
		"town":
			if view.town(row.id): dismiss()
			else: message(view.text.layout)
		"regions":
			if view.local:
				if view.destinations.change_region(row.id): choices(view.destinations.pins(true),"town")
			else:
				dismiss()
				view.change_region(row.id,false) # _invoke already submitted the click.
		"marks":
			dismiss()
			view.select_mark(row.building,true)
		_:
			view.select_place(row.id,from,true)

func confirm(result: Dictionary) -> void:
	if not open("confirm","",55):
		view.cancel_target()
		return
	var question: String = view.text.travel_question
	var target: String = view.text.travel_target.replace("{place}",result.destination.name)
	var width := 154.0
	for line: String in [question,target]:
		var font: Font = view.display(line).font
		width = maxf(width,ceilf(font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,7).x)+22)
	var height := 55 if width<=308 else 102
	panel.size = Vector2(minf(width,308),height)
	panel.position = ((size-panel.size)*0.5).floor()
	if height==55:
		for i in 2:
			var label: Label = view.ink(panel,[question,target][i],Rect2(6,13+6*i,panel.size.x-12,9))
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	else:
		paragraph(question+"\n"+target,10,60)
	for id: String in ["yes","no"]:
		var item := answer_button(panel,id,height-27)
		item.pressed.connect(_invoke.bind(_accept.bind(result.site) if id=="yes" else dismiss,epoch))
		entries.insert(0 if id=="yes" else 1,item)
	entries[0].grab_focus()

## Shared DFU Yes/No art and spacing for the destination and risk questions.
func answer_button(parent: Panel, id: String, y: float) -> Button:
	var image: Dictionary = view.providers.creation_art.resolve("creation.dialog."+id)
	var classic: bool = image.ok and view.text[id]==view.Profile.TEXT[id]
	var rect := Rect2(parent.size.x*0.5+(-48 if id=="yes" else 16),y,32,13)
	var item: Button = view.button(parent,"" if classic else view.text[id],rect,classic)
	item.set_meta("accessible_label",view.text[id])
	if not classic: item.tooltip_text = view.text[id]
	if classic:
		var face := TextureRect.new()
		face.texture = image.texture
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.size = rect.size
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(face)
		face.position = rect.position
		item.move_to_front()
	return item

func _accept(id: String) -> void:
	var current: Dictionary = view.destinations.preview()
	if current.get("site")==id: preview(current)
	else:
		view.cancel_target()
		message(view.text.lost)

func preview(result: Dictionary) -> void:
	if not result.ok: message(view.text.lost); return
	if not open("preview","",200): return
	var sheet: Dictionary = view.providers.automap_art.sheet("travel")
	if not sheet.ok:
		view.cancel_target()
		message(view.text.unavailable)
		return
	panel.position = Vector2.ZERO
	panel.size = size
	panel.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	trip = preload("res://scripts/ui/travel_popup.gd").new()
	panel.add_child(trip)
	trip.setup(self,result.destination.name,sheet.texture)

func inspect(mark: Dictionary) -> void:
	if not open("inspect",view.model.name,140): return
	var label: String = mark.label if not mark.label.is_empty() else view.text.unknown
	if not mark.name.is_empty() and mark.name!=label: label += "\n"+mark.name
	paragraph(label,26,80)
	_footer("label",edit.bind(mark),0).grab_focus()
	_footer("back",dismiss,2)

func edit(mark: Dictionary) -> void:
	if not open("edit",view.text.label,102): return
	token = view.shell.core.world.discovery.edit_token(view.scope,mark.building)
	if token.is_empty(): message(view.text.lost); return
	_input_line(mark.personal,80,_edit.bind(false))
	_footer("save",submit,0)
	if not mark.personal.is_empty(): _footer("clear",_edit.bind(true),1)
	_footer("cancel",dismiss,2)

func _edit(erase: bool) -> void:
	var result: Dictionary = view.shell.core.world.discovery.edit(token,"clear" if erase else "set","" if erase else editor.text)
	if result.ok: dismiss()
	else: notice.text = view.text.rejected
