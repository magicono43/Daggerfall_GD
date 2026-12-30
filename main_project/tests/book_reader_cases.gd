extends "res://tests/reading_inventory_cases.gd"
## Short inventory Use route. Only the source pile and approach are staged.
var _ids := {}

func books(h: RefCounted) -> bool:
	_host = weakref(h)
	if h.expected.has("marks"):
		h.check("fresh Load leaves reader closed",true,not is_instance_valid(h.core.world.readables._view))
		h.check("native passages",h.expected.marks,h.core.world._state.knowledge.get("bookmarks",{}))
		if not h.result().ok: return false
	await _press(KEY_B)
	if not _inv.active() or await _hit("filter-misc") < 0 or await _hit("mode-use") < 0: return false
	for row: Dictionary in h.core.items.collections._records(_inv.context.inventory):
		if row.kind == "book": _ids[row.profile] = _key(row)
	h.observations.profiles = _ids.keys()
	if h.stage == "book-reader-cost":
		for id in ["book-61","book-0"]:
			if not await _measure(id): return false
	elif h.stage=="book-reader-stock":
		for id in ["book-61","book-42"]:
			if not await _classic(id): return false
		if not await _stale(): return false
	elif h.stage in ["book-reader-installed","book-reader-loose","book-reader-switch"]:
		if not await _illustrated(): return false
	elif h.stage=="book-reader-load":
		for id in ["book-61","book-42"]:
			var view := await _open(id,{})
			if view==null: return false
			h.check("same passage after fresh Load "+id,[240,1],[view.scroll_offset,view._audio])
			await _press(KEY_UP)
			h.check("restored boundary reverses audibly",[216,2],[view.scroll_offset,view._audio])
			await _press(KEY_ESCAPE)
	await _press(KEY_ESCAPE)
	if h.stage=="book-reader-loose": return await _save()
	if h.stage=="book-reader-stock":
		var carried: Dictionary = h.core.items.collections._records(h.core.interactions._context.inventory).filter(func(row):return row.profile=="book-61").front()
		h.check("remote second copy",true,await _other_copy(h,carried))
		if not h.result().ok: return false
		return await _save()
	return true

func _save() -> bool:
	var slot: Dictionary = await _h.save_named("Reading")
	if slot.is_empty(): return false
	_h.write(_h.sandbox.path_join("crossing.json"),JSON.stringify({"slot":slot,"marks":_h.core.world._state.knowledge.bookmarks}))
	return true

func _open(id: String, sample: Dictionary) -> Control:
	if not _ids.has(id): return null
	var key: String = _ids[id]
	_inv.buttons[key].grab_focus()
	await _frames()
	sample.begin = _inv._scrollers.carried.scroll_vertical
	sample.open_us = await _hit(key)
	var view: Control = _h.core.world.readables._view
	_h.check(id+" actual carried Use",true,is_instance_valid(view) and view.current())
	if not is_instance_valid(view) or not view.current(): return null
	sample.viewport = str(_h.host.get_viewport_rect().size)
	sample.textures = view._textures.size()
	sample.blocks = view.pages.size()
	return view

func _arrow(view: Control, name: String) -> int:
	return await _point(view.buttons[name].get_global_rect().get_center())

func _shot(name: String) -> void:
	if _h.rendered: await _h.capture(_h.host,name)

func _classic(id: String) -> bool:
	var h := _h
	var sample := {}
	h.observations[id] = sample
	var view := await _open(id,sample)
	if view==null: return false
	var before: int = h.core.calendar.query().timestamp
	var knowledge: Dictionary = h.core.world._state.knowledge
	var reader: RefCounted = h.core.world.readables
	var layer: String = view.layer
	var window: Window = h.host.get_window()
	var old_size := window.size
	if h.rendered:
		window.size = Vector2i(1280,800)
		await h.frames(8)
	sample.transform = str(view._canvas.get_screen_transform())
	sample.limit = view.limit
	h.check("continuous paused open",[true,0,24,1,false,false],[view.scrolling,view.scroll_offset,view.step,view._audio,h.core.gates.simulation(),h.core.gates.gameplay_input()])
	h.check("open voice",true,_voice(layer,1))
	h.check("no jump or unsolicited write",true,not reader.remember(view,1,48) and not reader.remember(view,1,24))
	await _shot(id+"-start")
	await _arrow(view,"previous")
	h.check("top unchanged",true,view.scroll_offset==0 and view._audio==1 and not knowledge.get("bookmarks",{}).has(id))
	var next: Button = view.buttons.next
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.position = next.get_global_rect().get_center()
	press.pressed = true
	h.host.get_viewport().push_input(press,true)
	h.check("move on mouse down",24,view.scroll_offset)
	await _frames()
	h.host.get_viewport().push_input(press,true)
	press.pressed = false
	h.host.get_viewport().push_input(press,true)
	await _frames()
	h.check("one click without pointer frame",true,next.has_focus() and next.get_theme_stylebox("focus") is StyleBoxEmpty and view.scroll_offset==24)
	if not knowledge.get("bookmarks",{}).has(id): return false
	await _shot(id+"-one")
	h.check("fixed arrow hit area",Rect2(181,188,14,8),view.buttons.previous.get_rect())
	var first: Dictionary = knowledge.bookmarks[id].duplicate(true)
	await _arrow(view,"next")
	h.check("second press",48,view.scroll_offset)
	h.check("same section progress",true,first.anchor==knowledge.bookmarks[id].anchor and first.line!=knowledge.bookmarks[id].line)
	await _shot(id+"-two")
	await _press(KEY_PAGEUP)
	h.check("keyboard focus visible",true,view.buttons.previous.has_focus() and view.buttons.previous.get_theme_stylebox("focus") is StyleBoxFlat and view.scroll_offset==24)
	await _press(KEY_ENTER)
	h.check("focused Confirm once",0,view.scroll_offset)
	h.key(KEY_PAGEDOWN,true)
	h.key(KEY_PAGEDOWN,true)
	h.key(KEY_PAGEDOWN,false)
	h.check("held key suppressed",24,view.scroll_offset)
	for i in 8: _wheel(MOUSE_BUTTON_WHEEL_DOWN)
	h.check("near boundary, pointer frame gone",true,view.scroll_offset==216 and view._audio==1 and next.get_theme_stylebox("focus") is StyleBoxEmpty)
	_wheel(MOUSE_BUTTON_WHEEL_DOWN)
	h.check("turn at 240",true,view.scroll_offset==240 and view._audio==2 and _voice(layer,2))
	_wheel(MOUSE_BUTTON_WHEEL_UP)
	h.check("reverse at 216",[216,3],[view.scroll_offset,view._audio])
	_wheel(MOUSE_BUTTON_WHEEL_DOWN)
	_wheel(MOUSE_BUTTON_WHEEL_DOWN)
	h.check("only one turn across two steps",[264,4],[view.scroll_offset,view._audio])
	_wheel(MOUSE_BUTTON_WHEEL_UP)
	await _shot(id+"-crossing")
	var mark: Dictionary = knowledge.bookmarks[id].duplicate(true)
	if h.rendered:
		window.size = old_size
		await h.frames(8)
		await _shot(id+"-resized")
	h.check("resize silent",true,view._audio==4 and knowledge.bookmarks[id]==mark and view.scroll_offset==240)
	await _press(KEY_ESCAPE)
	h.check("return to same pane",true,_inv.active() and _inv.mode=="use" and _inv.category=="misc" and _inv.buttons[_ids[id]].has_focus() and sample.begin==_inv._scrollers.carried.scroll_vertical)
	h.check("reading charges no time",before,h.core.calendar.query().timestamp)
	view = await _open(id,{})
	if view==null: return false
	h.check("reopen silently",[240,1],[view.scroll_offset,view._audio])
	await _shot(id+"-reopen")
	for i in ceili(view.limit/24.0): _wheel(MOUSE_BUTTON_WHEEL_DOWN)
	var final_mark: Dictionary = knowledge.bookmarks[id].duplicate(true)
	var audio: int = view._audio
	await _arrow(view,"next")
	h.check("bounded final stop",true,view.limit==view.scroll_offset and view.limit%24!=0 and audio==view._audio and final_mark==knowledge.bookmarks[id])
	await _shot(id+"-end")
	await _arrow(view,"previous")
	h.check("reverse from end",view.limit-24,view.scroll_offset)
	await _shot(id+"-reverse")
	for i in ceili(view.limit/24.0): _wheel(MOUSE_BUTTON_WHEEL_UP)
	h.check("return exactly to start",0,view.scroll_offset)
	for i in 10: _wheel(MOUSE_BUTTON_WHEEL_DOWN)
	h.check("plain mark after return",true,mark==knowledge.bookmarks[id] and Plain.plain(knowledge.bookmarks))
	var last: int = view._audio+1
	var second: String = view.layer
	await _arrow(view,"exit")
	h.check("explicit Exit and release",true,_voice(second,last) and _inv.active() and not is_instance_valid(view))
	return h.result().ok

# Invalidate only the detached grant. Neither an old callback nor a
# stale revision, layer, session or publication may write or navigate.
func _stale() -> bool:
	var h := _h
	var marks: Dictionary = h.core.world._state.knowledge.bookmarks.duplicate(true)
	for field in ["item_revision","layer","session","ticket"]:
		var view := await _open("book-61",{})
		if view==null: return false
		var late: Callable = view.buttons.next.pressed.get_connections()[0].callable
		if field=="ticket": view._ticket -= 1
		elif field=="item_revision": view._target.item_revision += 1
		else: view._target[field] = "expired"
		view.move_page(1)
		late.call()
		h.check("rejected "+field,true,not view.active() and view.scroll_offset==240 and view._audio==1 and marks==h.core.world._state.knowledge.bookmarks)
		await _frames()
		if not h.result().ok: return false
	return true

func _pad(view: Control) -> void:
	var input: RefCounted = _h.shell.action_input
	var old: int = input.selected_controller
	input._connected[77] = true
	input.selected_controller = 77
	var start: int = view.scroll_offset
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_DPAD_DOWN
	for device in [78,77]:
		pad.device = device
		for down in [true,true,false]:
			pad.pressed = down
			_h.host.get_viewport().push_input(pad,true)
		_h.check("selected pad one step "+str(device),start+(view.step if device==77 else 0),view.scroll_offset)
	var controls: RefCounted = _h.host.controller.controls
	controls.begin()
	var bound: bool = controls.propose("ui_confirm","controller",0,{"kind":"button","code":JOY_BUTTON_X}).ok and controls.propose("ui_back","controller",0,{"kind":"button","code":JOY_BUTTON_Y}).ok
	_h.check("apply disposable reader controls",true,bound and controls.apply().get("applied",false))
	for code in [JOY_BUTTON_A,JOY_BUTTON_X,JOY_BUTTON_Y]:
		pad.button_index = code
		for down in [true,false]:
			pad.pressed = down
			_h.host.get_viewport().push_input(pad,true)
		if code==JOY_BUTTON_A: _h.check("unbound pad cannot fall through",start+view.step,view.scroll_offset)
		if code==JOY_BUTTON_X: _h.check("remapped focused Confirm",start+2*view.step,view.scroll_offset)
		await _frames()
	input._connected.erase(77)
	input.selected_controller = old
	_h.check("remapped Back",true,_inv.active())

func _illustrated() -> bool:
	var h := _h
	var installed: bool = h.stage=="book-reader-installed"
	var paged: bool = h.stage=="book-reader-loose"
	var registry: RefCounted = h.core.items.definitions
	var record: Dictionary = registry.query(Data.DOMAIN,"catalog","reader").record
	h.check("published mode and step origin",[PACKAGE if installed else "@loose",PACKAGE],[record.fields.mode.provider,record.fields.layout.provider])
	h.check("retained Journal edit","paper",registry.point_query(Data.DOMAIN,{"op":"journal"}).profile.view)
	var short := await _open("book-8",{})
	if short==null: return false
	await _arrow(short,"next")
	_wheel(MOUSE_BUTTON_WHEEL_UP)
	h.check("short no travel, cue or write",true,short.limit==0 and short._audio==1 and not h.core.world._state.knowledge.get("bookmarks",{}).has("book-8"))
	await _shot("short")
	await _press(KEY_ESCAPE)
	if not installed:
		var other := await _open("book-61",{})
		if other==null: return false
		if paged:
			await _arrow(other,"next")
			h.check("old classic bookmark",true,other.page==1 and h.core.world._state.knowledge.bookmarks["book-61"].anchor.begins_with("classic-"))
		else:
			var old: Dictionary = h.expected.marks["book-61"]
			h.check("unmatched anchor restart",true,other.scroll_offset==0 and not other._notice.is_empty() and other._header.is_empty())
			await _shot("restart")
			await _arrow(other,"previous")
			await _press(KEY_ESCAPE)
			h.check("no overwrite before movement",old,h.core.world._state.knowledge.bookmarks["book-61"])
			other = await _open("book-61",{})
			if other==null: return false
			await _arrow(other,"next")
			h.check("deliberate step accepts new edition",true,other.scroll_offset==16 and h.core.world._state.knowledge.bookmarks["book-61"].edition==other.edition.edition)
		await _press(KEY_ESCAPE)
	var view := await _open("book-0",{})
	if view==null: return false
	h.check("installed and loose controls",[not paged,12 if installed else 16,1,Rect2(96,176,58,16)],[view.scrolling,view.step,view._textures.size(),view.buttons.next.get_rect()])
	h.check("resolved edition","The Lighthouse" if installed else "The Harbor Light",view.edition.title)
	h.check("real package pixels",true,view._textures.values()[0].get_size()==Vector2(120,60))
	if paged:
		h.check("accurate count",true,view.pages.size()>5 and view.page==0 and view._audio==1)
		await _arrow(view,"next")
		h.check("paged Next and turn",true,view.page==1 and view._audio==2 and _voice(view.layer,2))
		await _shot("paged-next")
		_wheel(MOUSE_BUTTON_WHEEL_UP)
		h.check("paged Previous",true,view.page==0 and view._audio==3)
		var plate: int = view.pages.find_custom(func(p): return p.anchor=="harbor" and p.elements[0].has("image"))
		h.check("standalone page",true,plate>1 and view.pages[plate].elements.size()==2 and view.pages[plate+1].anchor=="harbor")
		if not h.result().ok: return false
		for i in plate: _wheel(MOUSE_BUTTON_WHEEL_DOWN)
		await _shot("paged-plate")
		h.check("plate subtitle",true,view.pages[plate].elements[1].text=="The watch begins")
		h.observations.pages = view.pages.size()
		await _press(KEY_ESCAPE)
		view = await _open("book-0",{})
		if view==null: return false
		h.check("paged reopen",[plate,1],[view.page,view._audio])
		await _press(KEY_ESCAPE)
		return h.result().ok
	var rows: Array = view.pages[0].elements
	var images := rows.filter(func(e): return e.has("image"))
	h.check("both placements share one texture",true,images.size()==2 and images[0].image==images[1].image and images[0].rect.size.y<images[1].rect.size.y)
	if not h.result().ok: return false
	if h.stage=="book-reader-switch":
		h.check("paged mark on scrolling plate",[images[1].y,1],[view.scroll_offset,view._audio])
		await _shot("switched")
		for i in ceili(view.limit/float(view.step)): _wheel(MOUSE_BUTTON_WHEEL_UP)
	h.check("inline crosses old page edge",true,images[0].rect.position.y<144 and images[0].rect.end.y>144)
	await _shot("inline-edge")
	for entry: Dictionary in images:
		var tag: String = entry.anchor
		var index := rows.find(entry)
		h.check("caption before prose "+tag,["The lantern at dusk" if index==rows.find(images[0]) else "The watch begins",false],[rows[index+1].text,rows[index+2].center])
		h.check("corrected proportions "+tag,true,is_equal_approx(entry.rect.size.x/(entry.rect.size.y*1.2),2.0))
		for i in ceili(float(entry.y-view.scroll_offset)/view.step):
			_wheel(MOUSE_BUTTON_WHEEL_DOWN)
		await _shot(tag)
		if h.rendered:
			var screen: Image = h.host.get_viewport().get_texture().get_image()
			var center: Vector2 = view._paper.get_screen_transform()*(entry.rect.position+entry.rect.size*Vector2(0.48,0.20)-Vector2(0,view.scroll_offset))
			var tint := screen.get_pixelv(Vector2i(center))
			h.observations[tag] = [str(center),tint.to_html(false)]
			h.check("actual light pixel "+tag,true,tint.is_equal_approx(Color("ffdf9a")))
		var start: int = view.scroll_offset
		await _arrow(view,"next")
		h.check("configured step "+tag,start+view.step,view.scroll_offset)
		await _arrow(view,"previous")
		h.check("return to image "+tag,start,view.scroll_offset)
		await _shot(tag+"-return")
	await _press(KEY_ESCAPE)
	view = await _open("book-0",{})
	if view==null: return false
	h.check("image mark reopens at plate",images[1].y,view.scroll_offset)
	await _pad(view)
	return h.result().ok

func _measure(id: String) -> bool:
	var sample := {"steps_us":[],"visible":[],"draws":0}
	_h.observations[id] = sample
	var view := await _open(id,sample)
	if view == null: return false
	var surface: Control = view._paper
	surface.draw.connect(func(): sample.draws += 1)
	if _h.rendered: await _h.capture(_h.host,id+"-first")
	await _h.frames(20)
	sample.idle_draws = sample.draws
	for i in 12:
		var before: int = view.scroll_offset
		sample.steps_us.append(await _arrow(view,"next" if i%2==0 else "previous"))
		var after: int = view.scroll_offset
		_h.check("one deliberate step",true,after!=before)
		sample.visible.append(view.visible_count)
	_h.check("idle cached",0,sample.idle_draws)
	if _h.rendered:
		_h.check("bounded visible draw",true,sample.draws==12 and sample.visible.min()>0 and sample.visible.max()<=24)
	_h.check("single document and reused image",true,view.pages.size()==1 and view._textures.size()==(1 if id=="book-0" else 0))
	await _press(KEY_ESCAPE)
	_h.check("release after close",false,is_instance_valid(view))
	sample.warm = {}
	view = await _open(id,sample.warm)
	if view == null: return false
	await _press(KEY_ESCAPE)
	_h.check("release after reopen",false,is_instance_valid(view))
	return true
