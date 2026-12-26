extends Control
## One native 320x200 canvas per open conversation. Text and scrolling
## live here. Nothing drawn or focused issues a gameplay request.
const Words = preload("res://scripts/ui/talk_words.gd")
const GOLD = Color8(243,239,44)
const BLUE = Color8(178,207,255)
const TONES = ["polite","normal","blunt"]
var shell: RefCounted
var npc: RefCounted
var layer := ""
var font: Font
var art := {}
var art_us := 0
var portrait: Texture2D
var category := "place"
var tone := "normal"
var selected := ""
var offset := 0
var horizontal := 0
var scroll := 0
var labels := {}
var ids := []
var lines := []
var transcript := []
var locale := ""
var _exit_key := false
var _preview := []
var _last_size := Vector2.ZERO
var _answer_start := 0
var _width := 0
var _presentation: RefCounted
var _pending_display := {}
var _question := {}
var _preview_scroll := 0

func open(owner: RefCounted, id: String) -> void:
	shell = owner
	npc = shell.core.conversation
	layer = id
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	size = Vector2(320,200)
	var p: RefCounted = shell.host.controller.providers
	var started := Time.get_ticks_usec()
	font = p.creation_art.popup_font(ThemeDB.fallback_font)
	for key in ["window","categories","options","up","down"]:
		var image: Dictionary = p.creation_art.resolve("talk."+key)
		if image.ok: art[key] = image.texture
	var face: Dictionary = p.classic.talk_portrait(npc.speaker.portrait,npc.speaker.special)
	if face.ok: portrait = ImageTexture.create_from_image(face.image)
	art_us = Time.get_ticks_usec()-started
	if category not in npc.policy.categories: category = npc.policy.categories.front()
	_presentation = p.presentation
	_presentation.bind_view(self)
	refresh()
	_process(0)
	if npc.greeting.has("outcome") and not lines.is_empty():
		if DisplayServer.get_name()=="headless": call_deferred("_greeted")
		else: draw.connect(_greeted,CONNECT_ONE_SHOT|CONNECT_DEFERRED)

func _greeted() -> void:
	if is_visible_in_tree() and shell.windows.top().get("id")==layer:
		shell.core.quests.social.delivered(npc,layer)

func _exit_tree() -> void:
	if _presentation!=null: _presentation.unbind_view(self)

func _process(_delta: float) -> void:
	if not is_instance_valid(shell.host) or layer!=npc.window: return
	if not npc.valid():
		npc.close(false,true)
		return
	var area := get_viewport_rect().size
	if area!=_last_size:
		_last_size = area
		var scale_preference: float = shell.host.controller.providers.view_composition.effective_ui_scale()
		var factor := minf(area.x/320.0,area.y/240.0)*minf(1.0,scale_preference)
		scale = Vector2(factor,factor*1.2)
		position = (area-Vector2(320,240)*factor)*0.5

# FONT0003 covers printable ASCII only. Use the published locale face
# for a whole line when the bitmap cannot shape its name or translation.
func _face(text: String, lang := "") -> Font:
	for i in text.length():
		if text.unicode_at(i)>126: return shell.host.controller.providers.presentation.font("small-ui",lang)
	return font

func _measure(text: String, lang := "") -> int:
	return ceili(_face(text,lang).get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,7).x)

func _wrap(text: String, width: int, lang := "") -> Array:
	var result := []
	for paragraph in text.split("\n"):
		var current := ""
		for word in paragraph.split(" "):
			var part := word if current=="" else " "+word
			if _measure(current+part,lang)>width and current!="":
				result.append(current)
				current = ""
				part = word
			if _measure(part,lang)<=width: current += part
			else:
				for ch in part:
					if _measure(current+ch,lang)>width:
						result.append(current)
						current = ""
					current += ch
		result.append(current)
	return result

func refresh() -> void:
	var plan := prepare_locale(_presentation.locale)
	if plan.ok and locale_plan_current(plan): commit_locale(plan)

func prepare_locale(lang: String) -> Dictionary:
	if not npc.valid() or layer!=npc.window or shell.windows.top().get("id")!=layer: return {"ok":false}
	var counts := {}
	var ranks := {}
	var names := {}
	for id in npc.topics:
		var label := Words.label(shell,npc.topics[id],lang)
		var group: String = npc.topics[id].category+"/"+label
		counts[group] = counts.get(group,0)+1
		names[id] = label
	var sorted := names.keys()
	sorted.sort()
	for id in sorted:
		var label: String = names[id]
		var group: String = npc.topics[id].category+"/"+label
		if counts[group]<2: continue
		ranks[group] = ranks.get(group,0)+1
		var detail: String = npc.topics[id].get("context","")
		names[id] = label+" ("+(detail+" " if detail!="" else "")+str(ranks[group])+")"
	var greeting := Words.display(shell,npc.greeting.message,lang)
	if not greeting.ok: return {"ok":false}
	var staged := []
	for phrase in _wrap(greeting.text,112,lang): staged.append([phrase,GOLD,false])
	var start := staged.size()
	var anchor := 0
	var starts := []
	for i in transcript.size():
		starts.append(staged.size())
		var pair: Dictionary = transcript[i]
		var rendered := _format(pair,names,lang,i==transcript.size()-1)
		if not rendered.ok: return {"ok":false}
		if pair.start<=scroll: anchor = staged.size()-pair.start
		start = staged.size()+rendered.answer_start
		staged.append_array(rendered.rows)
	var preview := []
	if selected!="":
		var read := Words.display(shell,_question,lang,names[selected])
		if not read.ok: return {"ok":false}
		preview = _wrap(read.text,123,lang)
	return {"ok":true,"locale":lang,"names":names,"rows":staged,"start":start,"starts":starts,"anchor":anchor,
		"preview":preview,"scope":npc.context(selected,tone,npc.count),"context":shell.windows.context_generation,"category":category,"size":transcript.size()}

func locale_plan_current(plan: Dictionary) -> bool:
	return is_inside_tree() and visible and shell.windows.context_generation==plan.context and layer==npc.window and npc.valid() and plan.scope==npc.context(selected,tone,npc.count) and category==plan.category and plan.size==transcript.size()

func commit_locale(plan: Dictionary) -> void:
	locale = plan.locale
	labels = plan.names
	lines = plan.rows
	_answer_start = plan.start
	for i in transcript.size(): transcript[i].start = plan.starts[i]
	scroll = clampi(scroll+plan.anchor,0,maxi(0,lines.size()-15))
	_list(false)
	_preview = plan.preview
	_preview_scroll = mini(_preview_scroll,maxi(0,_preview.size()-4))
	queue_redraw()

func _list(update := true) -> void:
	ids = []
	_width = 0
	for id in npc.topics:
		if npc.topics[id].category==category:
			ids.append(id)
			_width = maxi(_width,_measure(labels[id]))
	if category=="work" and ids.has("work"):
		selected = "work"
		shell.windows.remember_focus(layer,selected)
	elif selected not in ids:
		selected = ""
		shell.windows.remember_focus(layer,"")
	offset = clampi(offset,0,maxi(0,ids.size()-13))
	horizontal = clampi(horizontal,0,maxi(0,_width-93))
	if update: _preview_text()

func _preview_text() -> void:
	_preview = []
	_preview_scroll = 0
	if selected!="":
		_question = Words.question(npc,npc.topics[selected],tone,npc.count+1)
		var output := Words.display(shell,_question,locale,labels[selected])
		if output.ok: _preview = _wrap(output.text,123)
	queue_redraw()

func _format(pair: Dictionary, names: Dictionary, lang: String, latest: bool) -> Dictionary:
	var question := Words.display(shell,pair.question,lang,names[pair.id])
	var answer := Words.display(shell,pair.answer,lang,names[pair.id])
	if not question.ok or not answer.ok: return {"ok":false}
	var rows := [[]]
	for phrase in _wrap(question.text,112,lang): rows.append([phrase,BLUE,true])
	rows.append([])
	var start := rows.size()
	for phrase in _wrap(answer.text,112,lang): rows.append([phrase,Color.WHITE if latest else GOLD,false])
	return {"ok":true,"rows":rows,"answer_start":start}

func _text(text: String, at: Vector2, color: Color, width: int) -> void:
	var face := _face(text)
	if face!=font: text = shell.host.controller.providers.presentation.literal(text,"small-ui").text
	draw_string(face,at+Vector2(1,8),text,HORIZONTAL_ALIGNMENT_LEFT,width,7,Color.BLACK)
	draw_string(face,at+Vector2(0,7),text,HORIZONTAL_ALIGNMENT_LEFT,width,7,color)

func _arrow(key: String, point: Vector2, down: bool) -> void:
	if not art.has(key): return
	var bitmap: Vector2 = art[key].get_size()
	var height := bitmap.y*16.0/152.0
	draw_texture_rect_region(art[key],Rect2(point,Vector2(9,16)),Rect2(0,bitmap.y-height if down else 0,bitmap.x,height))

func _draw() -> void:
	if layer!=npc.window: return
	draw_rect(Rect2(0,0,320,200),Color("292329"))
	if art.has("window"): draw_texture_rect(art.window,Rect2(0,0,320,200),false)
	else:
		for item in [["Tell me about",4],["Where is",14],["Location",26],["Person",36],["Work",56],["Okay",186]]:
			_text(Words.line(shell,"control."+str(item[1]),item[0]),Vector2(5,item[1]),GOLD,104)
		_text(Words.line(shell,"goodbye","Goodbye"),Vector2(120,183),GOLD,65)
		for i in 3: _text(Words.line(shell,TONES[i],TONES[i].capitalize()),Vector2(267,18+10*i),GOLD,50)
	if portrait!=null: draw_texture(portrait,Vector2(119,65))
	var name_text: String = npc.speaker.name
	_text(name_text,Vector2(117+maxi(0,(197-_measure(name_text))/2),53),GOLD,196)
	if art.has("options"):
		var y := 4 if category=="general" else 14
		draw_texture_rect_region(art.options,Rect2(4,y,107,10),Rect2(0,0 if y==4 else art.options.get_height()/2.0,art.options.get_width(),art.options.get_height()/2.0))
	if art.has("categories"):
		for i in 4:
			if (i==0 and category=="place") or (i==1 and category=="person") or (i==3 and category=="work"): continue
			draw_texture_rect_region(art.categories,Rect2(4,26+10*i,107,10),Rect2(0,art.categories.get_height()*i/4.0,art.categories.get_width(),art.categories.get_height()/4.0))
	draw_rect(Rect2(258,18+10*TONES.find(tone),6,6),Color8(162,36,12))
	for i in mini(4,_preview.size()-_preview_scroll): _text(_preview[i+_preview_scroll],Vector2(123,8+i*9),BLUE,123)
	for i in (0 if category=="work" else mini(13,ids.size()-offset)):
		var id: String = ids[i+offset]
		var label: String = labels[id]
		var x := horizontal
		while x>0 and label!="":
			x -= _measure(label[0])
			label = label.substr(1)
		_text(label,Vector2(6,71+i*8),Color.WHITE if id==selected else GOLD,94)
	for i in mini(15,lines.size()-scroll):
		var row: Array = lines[scroll+i]
		if row.is_empty(): continue
		_text(row[0],Vector2(189+(112-_measure(row[0]) if row[2] else 0),65+i*8),row[1],113)
	_arrow("up" if offset>0 else "down",Vector2(102,69),false)
	_arrow("up" if offset+13<ids.size() else "down",Vector2(102,161),true)
	_arrow("up" if scroll>0 else "down",Vector2(303,64),false)
	_arrow("up" if scroll+15<lines.size() else "down",Vector2(303,176),true)
	for bar in [[104,87,73,offset,ids.size()-13],[305,81,94,scroll,lines.size()-15],[22,178,62,horizontal,_width-93]]:
		var travel := int(bar[2])-5
		var p := roundi(travel*float(bar[3])/maxi(1,bar[4]))
		draw_rect(Rect2(bar[0]+(p if bar[1]==178 else 0),bar[1]+(p if bar[1]!=178 else 0),5,5),Color("ac9054"))

func _pick(index: int) -> void:
	if index<0 or index>=ids.size(): return
	selected = ids[index]
	offset = clampi(offset,maxi(0,index-12),index)
	shell.windows.remember_focus(layer,selected)
	_preview_text()

func _cue() -> void: shell.host.controller.providers.creation_art.play_dialog_click(shell.host)

func ask() -> void:
	if selected=="" or layer!=npc.window or not _pending_display.is_empty(): return
	var packet: Dictionary = npc.request(selected,tone)
	if packet.is_empty(): return
	var result: Dictionary = npc.submit(packet)
	if layer!=npc.window: return
	var pair: Dictionary
	if result.ok:
		pair = npc.delivery(packet)
		if pair.is_empty(): return
	else:
		result = {"answer":{"kind":"stale"}}
		pair = {"question":_question,"answer":Words.answer(npc,npc.topics[selected],result,_question.scope)}
	pair.merge({"id":selected,"tone":tone,"result":result,"start":lines.size()})
	var rendered := _format(pair,labels,locale,true)
	if not rendered.ok: return
	for i in range(_answer_start,lines.size()):
		if not lines[i].is_empty(): lines[i][1] = GOLD
	_answer_start = lines.size()+rendered.answer_start
	transcript.append(pair)
	lines.append_array(rendered.rows)
	scroll = maxi(0,lines.size()-15)
	_cue()
	_preview_text()
	if result.get("ok",false):
		_pending_display = packet
		if DisplayServer.get_name()=="headless": call_deferred("_displayed")
		else: draw.connect(_displayed,CONNECT_ONE_SHOT|CONNECT_DEFERRED)

func _displayed() -> void:
	if not is_inside_tree() or layer!=npc.window: return
	if not is_visible_in_tree() or shell.windows.top().get("id")!=layer:
		if not draw.is_connected(_displayed): draw.connect(_displayed,CONNECT_ONE_SHOT|CONNECT_DEFERRED)
		return
	if npc.acknowledge(_pending_display): _pending_display = {}

func _action(code: int) -> void:
	var next: String = {KEY_A:"general",KEY_W:"place",KEY_L:"place",KEY_P:"person",KEY_J:"work"}.get(code,"")
	if next!="":
		if next in npc.policy.categories:
			category = next
			offset = 0
			horizontal = 0
			_list()
			_cue()
		return
	match code:
		KEY_F1,KEY_F2,KEY_F3:
			tone = TONES[code-KEY_F1]
			_cue()
			_preview_text()
		KEY_ENTER,KEY_KP_ENTER,KEY_O: ask()
		KEY_G: npc.close()
		KEY_ESCAPE: npc.close(true)
		KEY_UP,KEY_DOWN: _pick(clampi(ids.find(selected)+(-1 if code==KEY_UP else 1),0,ids.size()-1))
		KEY_LEFT,KEY_RIGHT: horizontal = clampi(horizontal+(-12 if code==KEY_LEFT else 12),0,maxi(0,_width-93))
		KEY_PAGEUP,KEY_PAGEDOWN: scroll = clampi(scroll+(-10 if code==KEY_PAGEUP else 10),0,maxi(0,lines.size()-15))
	queue_redraw()

func _mouse(p: Vector2, button: int, twice: bool) -> void:
	var amount := -1 if button==MOUSE_BUTTON_WHEEL_UP else (1 if button==MOUSE_BUTTON_WHEEL_DOWN else 0)
	if amount:
		if p.y<50 and p.x>=115: _preview_scroll = clampi(_preview_scroll+amount,0,maxi(0,_preview.size()-4))
		elif p.x<115: offset = clampi(offset+amount,0,maxi(0,ids.size()-13))
		else: scroll = clampi(scroll+amount*3,0,maxi(0,lines.size()-15))
	elif button==MOUSE_BUTTON_LEFT:
		if Rect2(118,183,67,10).has_point(p):
			_cue()
			_action(KEY_G)
		elif Rect2(258,18,55,30).has_point(p): _action(KEY_F1+int((p.y-18)/10))
		elif Rect2(4,4,107,20).has_point(p): _action(KEY_A if p.y<14 else KEY_W)
		elif Rect2(4,56,107,10).has_point(p): _action(KEY_J)
		elif Rect2(4,26,107,20).has_point(p): _action(KEY_L if p.y<36 else KEY_P)
		elif Rect2(4,186,107,10).has_point(p): ask()
		elif Rect2(5,71,96,104).has_point(p):
			var i := offset+int((p.y-71)/8)
			if i<ids.size():
				if twice and ids[i]==selected: ask()
				else: _pick(i)
		elif Rect2(102,69,9,108).has_point(p):
			var last := maxi(0,ids.size()-13)
			offset = clampi(offset-1 if p.y<86 else (offset+1 if p.y>=161 else roundi(last*(p.y-87)/73)),0,last)
			_cue()
		elif Rect2(4,177,98,9).has_point(p):
			var last := maxi(0,_width-93)
			horizontal = clampi(horizontal-12 if p.x<21 else (horizontal+12 if p.x>85 else roundi(last*(p.x-22)/62)),0,last)
			_cue()
		elif Rect2(303,64,9,128).has_point(p):
			var last := maxi(0,lines.size()-15)
			scroll = clampi(scroll-1 if p.y<81 else (scroll+1 if p.y>=176 else roundi(last*(p.y-81)/94)),0,last)
			_cue()
	queue_redraw()

func route(event: InputEvent) -> bool:
	if not visible or layer!=npc.window or not shell.quit_phase.is_empty() or shell.windows.top().get("id")!=layer: return false
	if event is InputEventMouseButton:
		if event.pressed: _mouse((event.position-position)/scale,event.button_index,event.double_click)
		return true
	var value: Dictionary = shell.action_input.physical_binding(event)
	if value.is_empty(): return false
	if value.kind=="key":
		if value.code==KEY_G:
			if value.pressed and not value.echo:
				_exit_key = true
				_cue()
			elif not value.pressed and _exit_key: _action(KEY_G)
		elif value.pressed and not value.echo: _action(value.code)
		return true
	if value.kind=="button":
		if not value.pressed: return true
		var action: String = shell.host.controller.controls.resolve_ui(value.kind,value.code)
		if action=="ui_confirm": _action(KEY_ENTER)
		elif action=="ui_back": _action(KEY_ESCAPE)
		elif value.code==JOY_BUTTON_X: _action(KEY_F1+(TONES.find(tone)+1)%3)
		elif value.code==JOY_BUTTON_Y: _action(KEY_G)
		elif value.code in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
			var tabs: Array = npc.policy.categories
			var id: String = tabs[posmod(tabs.find(category)+(1 if value.code==JOY_BUTTON_RIGHT_SHOULDER else -1),tabs.size())]
			_action({"general":KEY_A,"place":KEY_L,"person":KEY_P,"work":KEY_J}[id])
		else: _action({JOY_BUTTON_DPAD_UP:KEY_UP,JOY_BUTTON_DPAD_DOWN:KEY_DOWN,JOY_BUTTON_DPAD_LEFT:KEY_LEFT,JOY_BUTTON_DPAD_RIGHT:KEY_RIGHT}.get(value.code,0))
		return true
	return false
