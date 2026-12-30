extends RefCounted
## Short special-loot visit stage, after carried copies are settled. Exercise
## the stock handlers and keep only the exact settled facts for the cold reader.
const Plain = preload("res://scripts/save/bounded_json.gd")
const Data = preload("res://scripts/data/readables.gd")
var _host: WeakRef
var _h: RefCounted:
	get: return _host.get_ref()
var _inv: RefCounted:
	get: return _h.shell.inventory_view
const Mods = preload("res://tests/ph_crossing_mods.gd")
const Media = preload("res://tests/replacement_fixture.gd")
const PACKAGE := "reading.review"
const SITE := "packs/reading.review#harbor"

static func install(mods: RefCounted, mode := "") -> bool:
	var root: String = mods.root.path_join("Mods/Reading")
	var manifest := {"manifest_version":1,"id":PACKAGE,"name":"Reader review","version":"1.0.0",
		"capabilities":["data.readable-v1","data.geography-inputs-v1","data.media-v1"],
		"content":["sites.json","exports.json","reader.json"]}
	if not Mods._put(root.path_join("mod.json"),manifest): return false
	# A new authorized same-pixel site. A pixel-keyed implementation would
	# either reveal Privateer's Hold or reject this as already discovered.
	var site := {"schema":"geography-inputs-v1","kind":"location","mappings":[],"data":{
		"name":"Lantern Harbor","region":"packs/classic#region-17","position":[109,158],"type":0,"dungeon":2,
		"initial_discovery":{"value":false,"policy":"authored-v1","classic_behavior_verified":false},"map_reveal":true}}
	if not Mods._put(root.path_join("sites.json"),Mods.envelope("geography.inputs","packs/"+PACKAGE,"add",[{"id":"harbor","value":site}])): return false
	var image := Image.create(120,60,false,Image.FORMAT_RGBA8)
	image.fill(Color("b98f57"))
	for i in 120:
		var hill := roundi(8.0*sin(i/10.0))
		for j in range(20+hill,60): image.set_pixel(i,j,Color("485262") if j > 41 else Color("454236"))
	image.fill_rect(Rect2i(53,14,9,29),Color("d9c697"))
	image.fill_rect(Rect2i(52,9,11,6),Color("ffdf9a"))
	image.fill_rect(Rect2i(50,7,15,2),Color("703f25"))
	if image.save_png(root.path_join("harbor.png")) != OK: return false
	if not Mods._put(root.path_join("exports.json"),Media.envelope("exports","add",[Media.export_entry("harbor","harbor.png")])): return false
	var edition := {"title":"The Lighthouse","author":"Mira","sections":[
		{"anchor":"lantern","text":"The last light on the coast.","image":{"provider":PACKAGE,"key":"harbor","required":true,"standalone":false,"alt":"Lighthouse","caption":"The lantern at dusk"}},
		{"anchor":"harbor","text":"The tide has turned."}]}
	edition.sections[0].text = "The last light on the coast.\n".repeat(17)
	var plate: Dictionary = edition.sections[0].image.duplicate()
	plate.standalone = true
	plate.caption = "The watch begins"
	edition.sections[1].image = plate
	edition.sections[1].text = "The tide has turned.\n".repeat(80)
	edition.sections.push_front({"anchor":"overture","text":"Across the water\n".repeat(19)})
	var rows := [{"id":"book-0","value":{"editions":{"en":edition}}},{"id":"map-stock","value":{"include":[SITE]}}]
	var controls := {"previous":[10,176,58,16],"next":[96,176,58,16],"exit":[250,176,58,16]}
	var layout := {"controls":controls,"fields":{"title":[12,8,296,10],"body":[38,23,244,144],"page":[166,180,76,10]},
		"ink":"ffe59d","shadow":"372416","paper":"462d14"}
	var review := mode in ["book-reader-installed","book-reader-loose","book-reader-switch"]
	if review:
		rows.append({"id":"reader","value":{"mode":"scroll","scroll_step":12,"layout":layout,"journal":{"view":"paper"}}})
		var short := {"title":"Signal","author":"Mira","sections":[{"anchor":"start","text":"Keep watch."}]}
		rows.append({"id":"book-8","value":{"editions":{"en":short}}})
	if not Mods._put(root.path_join("reader.json"),Mods.envelope(Data.DOMAIN,"catalog","patch",rows)): return false
	if mode=="book-reader-installed": return Mods._enable(mods,PACKAGE)
	edition.title = "The Harbor Light"
	var loose := [{"id":"book-0","value":{"editions":{"en":edition}}},{"id":"map-stock","value":{"fixed":SITE}}]
	if review:
		loose.append({"id":"reader","value":{"mode":"paged" if mode=="book-reader-loose" else "scroll","scroll_step":16}})
	if mode=="book-reader-switch":
		var changed := {"title":"A voyage across the bay ".repeat(6),"author":"A watcher of the sea ".repeat(6),
			"sections":[{"anchor":"harbor","text":"A new first paragraph.\n".repeat(60)}]}
		loose.append({"id":"book-61","value":{"editions":{"en":changed}}})
	if not Mods._put(mods.root.path_join("Overrides/reading.json"),Mods.envelope(Data.DOMAIN,"catalog","patch",loose)): return false
	return Mods._enable(mods,PACKAGE)

func remote(h: RefCounted, id: String, row: Dictionary, saved := false) -> bool:
	_host = weakref(h)
	var target: Area3D = h.shell.interaction_targets.instances.get(id)
	if not is_instance_valid(target): return false
	var c: RefCounted = h.core
	var v: RefCounted = h.shell.view
	var scope: String = c.snapshot().session
	var eye: Vector3 = v.committed_eye
	var facing: Dictionary = v.capture_facing(scope)
	c.interactions.select_mode("grab")
	var success := false
	for j in 8:
		var arm := Vector3(0,0.52,0.84).rotated(Vector3.UP,j*TAU/8)
		var d := -arm.normalized()
		var point := target.global_position+arm
		v.place_origin(point)
		v.place_facing(scope,{"version":1,"yaw":rad_to_deg(atan2(d.x,-d.z)),"pitch":-rad_to_deg(asin(d.y))})
		var t: Dictionary = c.interactions.target().get("target",{})
		if t.get("id") != id or not c.interactions._current(t): continue
		var result: Dictionary = c.interactions.activate()
		if not result.get("ok",false) or not _inv.active(): break
		_inv.set_mode("use")
		h.shell.render()
		v.place_origin(point)
		var original: Dictionary = _inv._capture(row,_inv.context.remote)
		var started := Time.get_ticks_usec()
		var read: Dictionary = _inv.activate(original)
		h.observations["other_copy_usec" if saved else "remote_read_usec"] = Time.get_ticks_usec()-started
		var view: Control = c.world.readables._view
		success = read.ok and is_instance_valid(view) and view.current()
		h.check("actual remote Read before Grab transfer",true,success)
		if success:
			h.check("no pickup on remote read",row,c.items.inspect(scope,row.id).get("record",{}))
			var mark: Dictionary = c.world._state.knowledge.get("bookmarks",{}).get(row.profile,{})
			h.check("passage follows work across copies" if saved else "new work at beginning",true,view.scrolling and view.limit>0 and (view.scroll_offset==view.restored_offset(mark) and view.scroll_offset>0 if saved else view.scroll_offset==0))
			if h.stage=="book-reader-stock":
				h.check("other copy at same step",240,view.scroll_offset)
				view.move_page(-1)
				h.check("remote movement",216,view.scroll_offset)
				view.move_page(1)
				h.check("remote movement returned",mark,c.world._state.knowledge.bookmarks[row.profile])
			await _press(KEY_ESCAPE)
			h.check("remote Back keeps originating lease and mode",true,_inv.active() and _inv.mode == "use")
			if h.stage=="book-reader-stock" and _inv.active():
				v.place_origin(point)
				var again: Dictionary = _inv.activate(_inv._capture(row,_inv.context.remote))
				view = c.world.readables._view
				if not again.ok or not is_instance_valid(view): return false
				v.place_origin(point+Vector3.UP*20)
				view.move_page(1)
				h.check("lost reach blocks movement and mark",true,not view.active() and view.scroll_offset==240 and mark==c.world._state.knowledge.bookmarks[row.profile])
				v.place_origin(point)
		else: h.observations.remote_read_failure = read
		if _inv.active():
			if not _inv.feedback.is_empty(): _inv.dismiss_feedback()
			_inv.close()
			h.check("retired reading lease",false,c.items.resolve_use(_inv.requester.get_ref(),original).ok)
		break
	v.place_origin(eye)
	v.place_facing(scope,facing)
	h.shell.render()
	await _frames()
	return success

func _other_copy(h: RefCounted, carried: Dictionary) -> bool:
	for pile: Dictionary in h.core.world.treasure.records.values():
		for row: Dictionary in h.core.items.collections._records(pile.container):
			if row.profile == carried.profile and row.id != carried.id:
				if await remote(h,pile.id,row,true): return true
	return false

func _frames() -> void:
	for index in 3: await _h.host.get_tree().process_frame

func _press(code: Key) -> void:
	_h.key(code,true)
	await _frames()
	_h.key(code,false)
	await _frames()

func _click(id: String) -> bool:
	var button: Button = _inv.buttons.get(id)
	var active: bool = is_instance_valid(button) and not button.disabled
	_h.check("reading control "+id,true,active)
	if not active: return false
	button.grab_focus()
	button.pressed.emit()
	await _frames()
	return true

func _key(r: Dictionary) -> String:
	return "item-carried-"+r.id.category+"-"+r.id.number

func _voice(layer: String, ordinal: int) -> bool:
	var source := "reading-"+layer+"-"+str(ordinal)
	var voice: Dictionary = _h.shell.local_audio.voices.get(source,{})
	return voice.get("started",false) and voice.presentation_clock and voice.profile.routing == "interface"

func _wheel(button: MouseButton) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.position = _h.host.get_viewport_rect().size/2.0
	event.pressed = true
	_h.host.get_viewport().push_input(event)
	event = event.duplicate()
	event.pressed = false
	_h.host.get_viewport().push_input(event)

const INFO_BOOKS := ["book-84","book-65","book-85","book-108"]

static func _credits(id: String, title: String, author: String) -> Dictionary:
	var edition := {"title":title,"author":author,"sections":[{"anchor":"start","text":"Texte."}]}
	return {"id":id,"value":{"editions":{"fr":edition}}}

static func _binding(root: String, record: int) -> bool:
	var records: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/items/inventory_info.json")).entries[0].value.records
	records.book = record
	return Mods._put(root.path_join("Mods/Reading/info.json"),Mods.envelope("item.equipment","profiles","patch",[
		{"id":"item-info","value":{"records":records}},{"id":"stock-view","value":{"accent":"99bbcc"}}]))

static func install_info(mods: RefCounted) -> bool:
	var root: String = mods.root.path_join("Mods/Reading")
	var manifest := {"manifest_version":1,"id":PACKAGE,"name":"Info review","version":"1.0.0",
		"capabilities":["data.readable-v1","data.item-equipment-v1","data.media-v1","locale-fonts-v1","text-catalog-v1"],
		"content":["credits.json","info.json","media.json","font.json","text.csv"]}
	if not Mods._put(root.path_join("mod.json"),manifest): return false
	var installed := [_credits("book-84","Les îles %ba {nom}\nSeconde partie","Mira"),
		_credits("book-65","Le livre sans auteur",""),_credits("book-85","Le phare","Mira"),
		_credits("book-108","Premier tome","Mira")]
	if not Mods._put(root.path_join("credits.json"),Mods.envelope(Data.DOMAIN,"catalog","patch",installed)): return false
	var loose := [_credits("book-85","Les chroniques du port ".repeat(6),"Élodie"),
		_credits("book-108","Début\n"+"W".repeat(850),"Les navigateurs de la côte ".repeat(22)+"Fin")]
	if not Mods._put(mods.root.path_join("Overrides/credits.json"),Mods.envelope(Data.DOMAIN,"catalog","patch",loose)): return false
	var paper := Image.create(66,66,false,Image.FORMAT_RGBA8)
	paper.fill(Color("483e50"))
	paper.fill_rect(Rect2i(3,3,60,60),Color("6b5060"))
	if paper.save_png(root.path_join("ink.png")) != OK: return false
	if not Mods._put(root.path_join("media.json"),Media.envelope("exports","add",[Media.export_entry("ink","ink.png")])): return false
	if not Mods._put(mods.root.path_join("Overrides/paper.json"),Media.envelope("targets","replace",[Media.target("creation.parchment",PACKAGE,"ink")])): return false
	var font := {"schema":"locale-fonts-v1","kind":"font","bundled":"sample-mono","license":"SIL OFL 1.1","version":"3.000",
		"sha256":preload("res://scripts/data/locale_fonts.gd").HASHES["sample-mono"],"fallbacks":["recovery-sans"]}
	var french := {"schema":"locale-fonts-v1","kind":"locale","locale":"fr","roles":{"body":"recovery-sans","title":"recovery-sans","small-ui":"recovery-sans"},"coverage":"Info fixture","offer":false}
	if not Mods._put(root.path_join("font.json"),Mods.envelope("text.fonts","installed","add",[{"id":"creation-popup","value":font},{"id":"info-fr","value":french}])): return false
	var texts := preload("res://tests/text_cases.gd").new()
	var file := FileAccess.open(root.path_join("text.csv"),FileAccess.WRITE)
	if file == null: return false
	file.store_string(texts.csv([texts.row("label.gold","fr","Or","add","en","",false,false,false,"character")]))
	file.close()
	return _binding(mods.root,65535) and Mods._enable(mods,PACKAGE)

static func repair_info(h: RefCounted) -> bool:
	var app: RefCounted = h.host.controller
	h.check("bad book binding rejects atomically",true,not app.prepared_content.ok and app.providers.definitions.content_ticket() < 0)
	h.observations.rejected = str(app.prepared_content.get("issues",[])).left(600)
	h.check("rejection identifies broken package binding",true,h.observations.rejected.contains(PACKAGE) and h.observations.rejected.contains("item-info"))
	if not _binding(app.mods.root,1009): return false
	app.mods.rescan()
	app.check_content()
	h.check("correct binding republishes",true,app.prepared_content.ok)
	if not app.prepared_content.ok: h.observations.failure = app.prepared_content
	return app.prepared_content.ok

func _point(point: Vector2, button := MOUSE_BUTTON_LEFT) -> int:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.position = point
	var elapsed := 0
	for down in [true,false]:
		event.pressed = down
		var start := Time.get_ticks_usec()
		_h.host.get_viewport().push_input(event,true)
		elapsed += Time.get_ticks_usec()-start
		await _h.host.get_tree().process_frame
	await _frames()
	return elapsed

func _hit(id: String) -> int:
	var button: Button = _inv.buttons.get(id)
	if not is_instance_valid(button) or button.disabled:
		_h.check("available "+id,true,false)
		return -1
	return await _point(button.get_global_rect().get_center())

func _drag(bar: VScrollBar) -> void:
	var rect := bar.get_global_rect()
	var start := Vector2(rect.get_center().x,rect.position.y+rect.size.y*0.22)
	var finish := Vector2(start.x,rect.end.y-3)
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = start
	event.pressed = true
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	_h.host.get_viewport().push_input(event,true)
	await _frames()
	var motion := InputEventMouseMotion.new()
	motion.position = finish
	motion.relative = finish-start
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	_h.host.get_viewport().push_input(motion,true)
	await _frames()
	event.position = finish
	event.pressed = false
	event.button_mask = 0
	_h.host.get_viewport().push_input(event,true)
	await _frames()

func _overflow(scroll: ScrollContainer) -> void:
	var bar := scroll.get_v_scroll_bar()
	var pane: ScrollContainer = _inv._scrollers.carried
	var origin := pane.scroll_vertical
	_h.check("overflow starts on first line",0,scroll.scroll_vertical)
	await _point(scroll.get_global_rect().get_center(),MOUSE_BUTTON_WHEEL_DOWN)
	_h.check("wheel scrolls only popup",true,scroll.scroll_vertical > 0 and pane.scroll_vertical == origin)
	await _press(KEY_HOME)
	await _drag(bar)
	_h.check("drag scrolls only popup",true,scroll.scroll_vertical > 0 and pane.scroll_vertical == origin)
	await _press(KEY_HOME)
	var input: RefCounted = _h.shell.action_input
	var previous: int = input.selected_controller
	input._connected[77] = true
	input._connected[78] = true
	input.selected_controller = 77
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_DPAD_DOWN
	for device in [78,77]:
		pad.device = device
		for down in [true,false]:
			pad.pressed = down
			_h.host.get_viewport().push_input(pad,true)
			await _frames()
		if device == 78: _h.check("other pad cannot scroll",0,scroll.scroll_vertical)
	input._connected.erase(77)
	input._connected.erase(78)
	input.selected_controller = previous
	_h.check("selected pad scrolls",true,scroll.scroll_vertical > 0)
	await _press(KEY_HOME)
	await _press(KEY_PAGEDOWN)
	_h.check("page scrolls",true,scroll.scroll_vertical > 0)
	await _press(KEY_END)
	_h.check("last line reachable",bar.max_value,bar.page+bar.value)
	_h.check("dismiss retains focus",true,_inv.buttons["notice/dismiss"].has_focus())
	if _h.rendered: await _h.capture(_h.host,"info-last")
	await _press(KEY_HOME)
	_h.check("returns to first line",0,scroll.scroll_vertical)
	await _press(KEY_END)

# Same focused actions on a created Mage and a stock Load of that character.
func entry(h: RefCounted, book: Dictionary) -> bool:
	_host = weakref(h)
	var original := {}
	for phase in ["new","load"]:
		if phase == "load":
			var previous: String = h.core.snapshot().session
			var slot: Dictionary = await h.save_named("Parchment")
			if slot.is_empty(): return false
			await h.load_slot(slot)
			await _frames()
			h.check("new session after Load",true,h.core.snapshot().ready and h.core.snapshot().session != previous)
		await _press(KEY_B)
		if not _inv.active() or await _hit("filter-misc") < 0 or await _hit("mode-info") < 0: return false
		var key := _key(book)
		if not _inv.buttons.has(key): return false
		_inv.buttons[key].grab_focus()
		await _frames()
		if await _hit(key)<0 or _inv.feedback.is_empty(): return false
		var scroll: ScrollContainer = _inv._pane_nodes["notice-scroll"]
		h.check(phase+" carried book",true,_inv.feedback.contains("Vulper Newgate") and not scroll.get_v_scroll_bar().visible)
		if h.rendered: await h.capture(h.host,phase+"-betony")
		await _press(KEY_ESCAPE)
		await _press(KEY_ESCAPE)
		await _press(KEY_N)
		var sheet: Control = h.shell.character_view
		if not sheet.active(): return false
		for group in ["primary","miscellaneous"]:
			await _point(sheet.buttons[group].get_global_rect().get_center())
			if sheet._popup_kind != "skills": return false
			var rows: Array = sheet._popup_buttons.map(func(b): return b.get_meta("accessible_label"))
			if phase == "new": original[group] = rows
			else: h.check("same skill order and values after Load "+group,original[group],rows)
			if group == "miscellaneous":
				h.check("DFU first and final Mage rows",true,rows.front().begins_with("Etiquette ") and rows.back().begins_with("Critical Strike "))
			h.check(phase+" Mage "+group,[44.0 if group=="primary" else 132.0,false],[sheet._popup.size.y,sheet._scroll.get_v_scroll_bar().visible])
			if h.rendered: await h.capture(h.host,phase+"-"+group)
			await _press(KEY_ESCAPE)
		await _press(KEY_ESCAPE)
	return true

func info(h: RefCounted) -> bool:
	_host = weakref(h)
	var mod: bool = h.stage == "book-info-mod"
	var app: RefCounted = h.host.controller
	if mod:
		h.check("switch to installed locale",true,app.providers.presentation.switch_locale("fr"))
		var defs: RefCounted = h.core.items.definitions
		h.check("installed and loose edition provenance",[PACKAGE,"@loose"],[
			defs.query(Data.DOMAIN,"catalog","book-84").record.fields["editions.fr"].provider,
			defs.query(Data.DOMAIN,"catalog","book-108").record.fields["editions.fr"].provider])
		h.check("book binding published",1009,int(defs.query("item.equipment","profiles","item-info").record.value.records.book))
	if not h.shell.open_inventory().ok: return false
	await _frames()
	var items := {}
	for row: Dictionary in h.core.items.collections._records(_inv.context.inventory):
		items[row.profile] = row
	if await _hit("filter-misc") < 0 or await _hit("mode-info") < 0: return false
	h.check("real misc Info mode",["misc","info"],[_inv.category,_inv.mode])
	h.check("expected Inventory frame",not mod,_inv._classic)
	var knowledge: Dictionary = h.core.world._state.knowledge.duplicate(true)
	var before: Array = h.core.items.collections._records(_inv.context.inventory).duplicate(true)
	var old_press := Callable()
	for profile in INFO_BOOKS+["book-84"]:
		if not items.has(profile): return false
		var id := _key(items[profile])
		var tag: String = profile if not h.observations.has(profile) else "reopen"
		if mod:
			_inv.buttons[id].grab_focus()
			await _frames()
		var top: int = _inv._scrollers.carried.scroll_vertical
		var clicks: int = app.providers.creation_art.click_submissions
		var elapsed := await _hit(id)
		h.check("one Info cue "+tag,clicks+1,app.providers.creation_art.click_submissions)
		if elapsed < 0 or _inv.feedback.is_empty(): return false
		var dismiss: Button = _inv.buttons["notice/dismiss"]
		var panel: Panel = dismiss.get_parent().get_child(1)
		var scroll: ScrollContainer = panel.get_child(0)
		var label: Label = scroll.get_child(0)
		var font := label.get_theme_font("font")
		var paragraph := TextParagraph.new()
		paragraph.add_string(label.text,font,7)
		paragraph.width = scroll.size.x
		var bar := scroll.get_v_scroll_bar()
		h.observations[tag] = {"dispatch_us":elapsed,"locale":h.host.controller.providers.presentation.locale,
			"viewport":str(h.host.get_window().size),"transform":str(panel.get_screen_transform()),
			"bounds":str(panel.get_screen_transform()*Rect2(Vector2.ZERO,panel.size)),
			"text":label.text,"font":font.get_font_name(),"natural":str(font.get_multiline_string_size(label.text,HORIZONTAL_ALIGNMENT_CENTER,-1,7)),
			"paragraph":[paragraph.get_line_count(),paragraph.get_size().y],"panel":str(panel.size),"inner":str(scroll.size),
			"label":str(label.size),"minimum":str(label.get_combined_minimum_size()),"lines":label.get_line_count(),
			"bar":[bar.visible,bar.size.x,bar.max_value,bar.page]}
		h.check("full disclosed text "+tag,true,_inv.feedback == label.text)
		var overflow: bool = mod and profile == "book-108"
		h.check("bar only for overflow "+tag,[overflow,scroll.size.x-(bar.size.x if overflow else 0)],[bar.visible,label.size.x])
		h.check("actual lines fit content "+tag,true,label.get_minimum_size().y <= label.size.y)
		h.check("bounded parchment "+tag,true,h.host.get_viewport_rect().encloses(panel.get_global_rect()) and panel.size.x<=308 and panel.size.y<=176)
		if mod:
			var paper: StyleBoxTexture = panel.get_theme_stylebox("panel")
			h.check("selected replacement "+tag,true,paper.texture.get_image().get_pixel(32,32).is_equal_approx(Color("6b5060")))
			h.check("installed popup font "+tag,true,font == app.providers.presentation.creation_popup_font(null))
			match profile:
				"book-84": h.check("literal edition credits",true,label.text.begins_with("Les îles %ba {nom}\nSeconde partie by Mira"))
				"book-65": h.check("uncredited edition retains summary",true,label.text.begins_with("Le livre sans auteur\n") and not label.text.contains(" by "))
				"book-85": h.check("loose wrapping credits",true,label.text.contains("Élodie") and label.get_line_count()>3 and panel.size.y>44)
				"book-108": h.check("long word and author preserved",true,label.text.contains("W".repeat(850)) and label.text.contains("Fin") and label.text.ends_with("2 kilograms"))
		else:
			h.check("three fitting lines "+tag,3,label.get_line_count())
			if tag == "book-84": h.check("selected edition credits, worth and mass","The War of Betony by Vulper Newgate\nWorth: 580 gold\nWeight: 2 kilograms",label.text)
		if tag == "book-84": old_press = dismiss.pressed.get_connections()[0].callable
		if tag == "reopen":
			if old_press.is_valid(): old_press.call()
			h.check("retired dismissal ignored",true,not _inv.feedback.is_empty())
		var generation: int = _inv._generation
		await _frames()
		h.check("idle stable "+tag,generation,_inv._generation)
		if h.rendered: await h.capture(h.host,"info-"+tag)
		if overflow and bar.visible: await _overflow(scroll)
		if tag == "book-65": await _press(KEY_ENTER)
		elif tag == "book-85": await _press(KEY_ESCAPE)
		elif tag == "book-108": await _point(dismiss.get_global_rect().position+Vector2(8,8))
		else: await _point(panel.get_global_rect().get_center())
		h.check("dismiss "+tag,"",_inv.feedback)
		h.check("focus "+tag,true,_inv.buttons[id].has_focus())
		h.check("mode and pane preserved "+tag,["info","misc",top],[_inv.mode,_inv.category,_inv._scrollers.carried.scroll_vertical])
		if not _inv.feedback.is_empty(): return false
		if overflow:
			if await _hit(id)<0 or _inv.feedback.is_empty(): return false
			var reopened: ScrollContainer = _inv._pane_nodes["notice-scroll"]
			h.check("long notice reopens at first line",true,reopened.scroll_vertical==0 and reopened.get_v_scroll_bar().visible)
			await _press(KEY_ESCAPE)
			h.check("Back from overflow restores book",true,_inv.feedback.is_empty() and _inv.buttons[id].has_focus())
	h.check("inspection preserves item copies",true,before == h.core.items.collections._records(_inv.context.inventory))
	h.check("inspection preserves knowledge",true,knowledge == h.core.world._state.knowledge)
	if mod:
		_inv.close()
		await _frames()
		return true
	# Exact maximum of whole FONT0003 rows, followed by one extra row.
	for lines in [22,23]:
		_inv.feedback_message("First\n"+"Middle\n".repeat(lines-2)+"Last")
		await _frames()
		var area: ScrollContainer = _inv._pane_nodes["notice-scroll"]
		h.check("maximum whole rows "+str(lines),[176.0,lines>22],[area.get_parent().size.y,area.get_v_scroll_bar().visible])
		await _press(KEY_ENTER)
	# Trade resizes the titled helper directly after construction.
	var adapter := preload("res://scripts/ui/inventory_feedback.gd").new(_inv,h.host)
	var titled := preload("res://scripts/ui/creation_popup.gd").choices(adapter,"Summary",[],"trade","Review")
	var review: ScrollContainer = titled.get_child(1)
	titled.size = Vector2(308,110)
	review.size = Vector2(288,50)
	await _frames()
	h.check("trade-shaped resize keeps title and second child",true,titled.get_child(0).get_meta("creation_popup_title",false) and not review.get_v_scroll_bar().visible)
	adapter._page.queue_free()
	await _frames()
	var recipe: Dictionary = items["recipe-221871"]
	var detail := preload("res://scripts/data/alchemy.gd").recipe_text(recipe.state.contents,h.core.items.definitions)
	if await _hit(_key(recipe)) < 0 or _inv.feedback.is_empty(): return false
	h.check("recipe summary first",false,_inv.feedback.contains(detail))
	await _press(KEY_ENTER)
	h.check("recipe second page",true,not detail.is_empty() and _inv.feedback.contains(detail))
	await _press(KEY_ESCAPE)
	if await _hit(_key(items["dfu-item-269"])) < 0 or _inv.feedback.is_empty(): return false
	var button: Button = _inv.buttons["notice/dismiss"]
	h.check("portable retains pointer gate",true,button.has_meta("accept_pointer_after"))
	# Hold the timing gate across a simulated early click even on slow hosts.
	button.set_meta("accept_pointer_after",Time.get_ticks_usec()+1000000)
	await _point(button.get_global_rect().get_center())
	h.check("early press ignored",false,_inv.feedback.is_empty())
	if _inv.feedback.is_empty(): return false
	button.set_meta("accept_pointer_after",0)
	await _point(button.get_global_rect().get_center(),MOUSE_BUTTON_RIGHT)
	h.check("ordinary item dismissed","",_inv.feedback)
	h.check("recipe and light preserve copies",true,before == h.core.items.collections._records(_inv.context.inventory))
	h.check("recipe and light preserve knowledge",true,knowledge == h.core.world._state.knowledge)
	_inv.close()
	await _frames()
	return true

func run(h: RefCounted) -> bool:
	_host = weakref(h)
	var shell: RefCounted = h.shell
	var core: RefCounted = h.core
	var opened: Dictionary = shell.open_inventory()
	h.check("reading from settled Inventory",true,opened.ok)
	if not opened.ok: return false
	await _frames()
	var items := {}
	for r: Dictionary in core.items.collections._records(_inv.context.inventory):
		if r.kind == "book" and r.profile != "book-0": continue
		if r.kind in ["book","recipe","map"]: items[r.kind] = r.duplicate(true)
	h.check("carried reading inputs",true,items.has_all(["book","recipe","map"]))
	if not items.has_all(["book","recipe","map"]): return false
	if not await _click("filter-misc") or not await _click("mode-use"): return false
	var book_id := _key(items.book)
	var scope: String = _inv.context.session
	var button: Button = _inv.buttons.get(book_id)
	h.check("stock book grid row",true,is_instance_valid(button))
	if not is_instance_valid(button): return false
	button.grab_focus()
	var old: Dictionary = _inv.selection.duplicate(true)
	var layer: String = _inv.layer
	var original_time: int = core.calendar.query().timestamp
	var begin := Time.get_ticks_usec()
	button.pressed.emit()
	var open_us := Time.get_ticks_usec()-begin
	var opening: String = shell.windows.top().get("id","")
	h.check("OpenBook submitted under paused interface clock",true,_voice(opening,1))
	await _frames()
	var reading: RefCounted = core.world.readables
	var view: Control = reading._view
	var ready: bool = is_instance_valid(view) and view.current() and view.scrolling and view.limit >= 24
	h.check("reader resolves full edition",true,ready)
	if not ready:
		h.observations.reading_failure = _inv.feedback
		return false
	h.check("book opening and pause",[0,false,false],[view.scroll_offset,core.gates.simulation(),core.gates.gameplay_input()])
	h.check("stale action blocked while reading",false,_inv.activate(old).ok)
	h.check("actual book art",true,is_instance_valid(view._art))
	if h.stage == "special-mod":
		var source: Dictionary = core.items.definitions.query(Data.DOMAIN,"catalog","book-0")
		h.check("book shares the actual published media owner",true,core.items.definitions._adapters[Data.DOMAIN].adapter.media == h.host.controller.providers.media)
		h.check("selected complete illustrated locale",["en",[]],[view.edition.locale,view.edition.problems])
		h.check("loose edition and packaged illustration",["The Harbor Light","@loose",1],[view.edition.title,source.record.fields["editions.en"].provider,view._textures.size()])
		h.check("edition preserves price",580,items.book.value)
	if h.rendered: await h.capture(h.host,"readable-open")
	var count: int = view.limit
	view.buttons.previous.pressed.emit()
	h.check("start has no earlier step or cue",[0,1],[view.scroll_offset,view._audio])
	view.buttons.next.pressed.emit()
	h.check("small movement silent",false,_voice(opening,2))
	await _frames()
	h.check("next button and cue",[24,1],[view.scroll_offset,view._audio])
	await _press(KEY_PAGEUP)
	h.check("previous via keyboard",0,view.scroll_offset)
	await _press(KEY_PAGEDOWN)
	h.check("next via keyboard",24,view.scroll_offset)
	if h.rendered: await h.capture(h.host,"readable-next")
	await _press(KEY_ESCAPE)
	h.check("reader Back retains mode and owner",[layer,"use",original_time],[shell.windows.top().get("id"),_inv.mode,core.calendar.query().timestamp])
	if not _inv.active(): return false
	h.check("reader restores row focus",true,_inv.buttons.get(book_id) == h.host.get_viewport().gui_get_focus_owner())
	h.check("first action cannot be replayed","stale_ui",_inv.activate(old).get("kind"))
	h.check("book unchanged after reading",items.book,core.items.inspect(scope,items.book.id).get("record",{}))
	if not await _click(book_id): return false
	view = reading._view
	if not is_instance_valid(view): return false
	h.check("passage restored on reopen",24,view.scroll_offset)
	_wheel(MOUSE_BUTTON_WHEEL_UP)
	h.check("wheel up",0,view.scroll_offset)
	_wheel(MOUSE_BUTTON_WHEEL_DOWN)
	h.check("wheel down",24,view.scroll_offset)
	var second: String = view.layer
	view.buttons.exit.pressed.emit()
	h.check("ButtonClick submitted by explicit exit",true,_voice(second,2))
	await _frames()
	h.check("reader exit returns to Use",true,_inv.active() and _inv.mode == "use")
	if not await _click("mode-info") or not await _click(_key(items.recipe)): return false
	var instructions := preload("res://scripts/data/alchemy.gd").recipe_text(items.recipe.state.contents,core.items.definitions)
	var label: String = core.items.utility.disclosure(items.recipe).name
	h.check("recipe Info opens on title and weight",true,_inv.feedback.contains(label) and not _inv.feedback.contains(instructions))
	if not await _click("notice/dismiss"): return false
	h.check("recipe Info lists exact ingredients",true,not instructions.is_empty() and _inv.feedback.contains(instructions))
	if not await _click("notice/dismiss") or not await _click("mode-use"): return false
	if not await _click(_key(items.recipe)): return false
	h.check("recipe instructions on Read",label+"\n"+instructions,_inv.feedback)
	h.check("paper remains reusable",items.recipe,core.items.inspect(scope,items.recipe.id).get("record",{}))
	if h.rendered: await h.capture(h.host,"readable-recipe")
	if not await _click("notice/dismiss"): return false
	var knowledge: Dictionary = core.world._state.knowledge
	var prior: int = knowledge.map_records.size()
	var rolls: int = core.randomness.snapshot().sources["world-discovery"].logical_count
	if not await _click("mode-info") or not await _click(_key(items.map)): return false
	h.check("inspection cannot roll or reveal",[prior,rolls],[knowledge.map_records.size(),core.randomness.snapshot().sources["world-discovery"].logical_count])
	if not await _click("notice/dismiss") or not await _click("mode-use"): return false
	if not await _click(_key(items.map)): return false
	h.check("new exact discovery",prior+1,knowledge.map_records.size())
	if knowledge.map_records.size() != prior + 1:
		h.observations.reading_failure = _inv.feedback
		return false
	var mark: Dictionary = knowledge.map_records.back()
	if h.stage == "special-mod":
		h.check("same pixel, independent explicit target",SITE,mark.site.local)
		h.check("fixed target drew nothing",rolls,core.randomness.snapshot().sources["world-discovery"].logical_count)
	else:
		h.check("exactly one bounded choice",rolls+1,core.randomness.snapshot().sources["world-discovery"].logical_count)
	h.check("map shows the discovered name",true,_inv.feedback.contains(mark.name) and mark.note.contains(mark.name))
	h.check("committed map consumed once",false,core.items.inspect(scope,items.map.id).ok)
	h.check("map settled and available",true,not reading.busy() and mark.available and mark.precision == "exact")
	if h.rendered: await h.capture(h.host,"readable-map")
	if not await _click("notice/dismiss"): return false
	_inv.close()
	await _frames()
	var other := await _other_copy(h,items.book)
	h.check("another accessible copy of the same work",true,other)
	if not other: return false
	await _press(KEY_J)
	view = core.quests.journal.view
	var notebook: bool = is_instance_valid(view) and view.current()
	h.check("J revisits authored notes",true,notebook)
	if not notebook: return false
	h.check("exactly one earned entry",true,view.keys.size()==1 and view._record.text==mark.note and view.buttons.map.visible)
	if h.rendered: await h.capture(h.host,"readable-notebook")
	await _press(KEY_ESCAPE)
	h.check("notebook dismissed",true,shell.windows.top().is_empty())
	var facts := {"mark":mark,"bookmark":knowledge.bookmarks["book-0"],"consumed":items.map.id}
	h.check("discovery and bookmarks pass native WORLD plain check",true,Plain.plain(Plain.normalize(knowledge.duplicate(true))))
	var file := FileAccess.open(h.sandbox.path_join("reading.json"),FileAccess.WRITE)
	if file == null: return false
	file.store_string(JSON.stringify(Plain.normalize(facts.duplicate(true)),"",true,true))
	file.close()
	h.observations.reading = facts.merged({"carried_open_usec":open_us,"scroll_limit":count})
	return true

func verify_restored(h: RefCounted) -> bool:
	# This is a test observation, independent of the native save wire format.
	# Older observations used integral JSON floats for geographic pixels.
	var expected := read_observation(FileAccess.get_file_as_string(h.sandbox.path_join("reading.json")))
	h.check("saved reading inputs",true,not expected.is_empty())
	if expected.is_empty(): return false
	var knowledge: Dictionary = h.core.world._state.knowledge
	h.check("passage retained",expected.bookmark,knowledge.get("bookmarks",{}).get("book-0",{}))
	h.check("exact one retained note",1,knowledge.map_records.count(expected.mark))
	h.check("used map stays consumed",false,h.core.items.inspect(h.core.snapshot().session,expected.consumed).ok)
	h.check("reader stays closed",false,is_instance_valid(h.core.world.readables._view))
	return true

static func read_observation(text: String) -> Dictionary:
	var parser := JSON.new()
	if parser.parse(text) != OK or not Data.keys(parser.data,["bookmark","mark","consumed"]): return {}
	var facts: Dictionary = Plain.normalize(parser.data)
	if not Plain.plain(facts) or not facts.bookmark is Dictionary or not facts.consumed is Dictionary or not facts.mark is Dictionary: return {}
	return facts
