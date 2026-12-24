extends RefCounted
## DEV-014. Only the approach and setup use the crossing fixture.
const SITE := "packs/classic#place-04328"
const BURG := "packs/classic#place-04329"
const CITY := "packs/classic#place-05362"
const KEY := [SITE,SITE,"placement-00003","building-0014"]
const NAME := "First Class Supply Store"
const NOTE := "My supplies [1]"
var move := preload("res://tests/exterior_area_cases.gd").new()

func capture(h, tag: String) -> void:
	await h.frames(2)
	if h.rendered: await h.capture(h.host,tag)

func press(h, code: Key) -> void:
	await move._press(h,code)

func click(h, control: Control, point := Vector2.INF, index := MOUSE_BUTTON_LEFT) -> void:
	var at := control.get_global_transform_with_canvas()*(control.size*0.5 if not point.is_finite() else point)
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	h.host.get_viewport().push_input(motion,true)
	await h.frames(2)
	var hovered: Control = h.host.get_viewport().gui_get_hovered_control()
	h.observations.pointer = [at,control.get_global_rect(),str(hovered),str(control),h.host.get_viewport().get_visible_rect()]
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = index
		event.position = at
		event.pressed = down
		event.global_position = at
		h.host.get_viewport().push_input(event,true)
		await h.frames(2)

func _open(h, code: Key, tag: String) -> bool:
	var at := Time.get_ticks_usec()
	h.key(code,true)
	h.shell.deliver_input()
	h.observations[tag+"_us"] = Time.get_ticks_usec()-at
	await h.frames(2)
	h.key(code,false)
	await h.frames(2)
	var v: Control = h.shell.place_map
	h.observations[tag+"_map"] = [h.shell.windows.top().get("window"),v.frame,v.model.get("name"),v.marker,v.regions.size(),v.sheet,v.pins.size()]
	h.check(tag+" normal input, stock pause",true,v.active() and v.local==(code==KEY_V) and not h.core.gates.simulation())
	return h.result().ok

func _close(h, code: Key) -> bool:
	var v: Control = h.shell.place_map
	var owner: WeakRef = weakref(v.canvas)
	var old: RefCounted = v.destinations
	await press(h,code)
	h.check("release map and all transient resources",true,not v.active() and v.art.is_empty() and v.model.is_empty() and v.pins.is_empty() and not v.is_processing() and owner.get_ref()==null and not old.current() and h.core.gates.simulation())
	return h.result().ok

func before_info(h) -> bool:
	var w: RefCounted = h.core.world
	var v: Control = h.shell.place_map
	if not await move._status(h,"Gothway Garden","street-status"): return false
	var old: Dictionary = w._state.knowledge.duplicate(true)
	h.check("no preassigned shop",false,old.discovery.assignments.has(JSON.stringify(KEY)))
	if not await _open(h,KEY_V,"fresh"): return false
	var m: Dictionary = v.marker
	h.check("before Info no name or grant",true,v.model.get("site")==SITE and v.model.get("marks",[]).is_empty() and old==w._state.knowledge)
	h.check("west-facing beside shop",true,m.get("kind")=="player" and m.point.distance_to(Vector2(318.6,-58.575))<0.08 and m.direction.dot(Vector2.LEFT)>0.99)
	if not h.result().ok: return false
	await capture(h,"before-info")
	if not await controls(h,v): return false
	var p: Vector2 = v.surface.center
	await press(h,KEY_LEFT)
	h.check("keyboard pan",true,v.surface.center.x<p.x)
	await press(h,KEY_HOME)
	h.check("fresh recenter",p,v.surface.center)
	if not h.result().ok: return false
	if not await _close(h,KEY_V): return false
	h.check("no discovery through map",true,old==w._state.knowledge)
	return h.result().ok

func street(h, restored: bool) -> bool:
	var w: RefCounted = h.core.world
	var v: Control = h.shell.place_map
	if not await _open(h,KEY_V,"reopen"): return false
	var marks: Array = v.model.get("marks",[])
	h.observations.street_marks = marks
	h.check("Info, map and saved underlying assignment agree",true,marks.size()==1 and marks[0].name==NAME and marks[0].building==KEY and marks[0].label==(NOTE if restored else NAME) and marks[0].point.distance_to(Vector2(313.6,-60.8))<0.1)
	if not h.result().ok: return false
	await capture(h,"shop")
	if h.rendered: verify_street(h,v,marks[0])
	if not await label(h,marks[0],restored): return false
	h.check("current label",NOTE if not restored else NAME,v.model.marks[0].label)
	if not h.result().ok: return false
	await capture(h,"cleared" if restored else "personal")
	if not restored and not await _places(h,v): return false
	if not await _close(h,KEY_V): return false
	if restored: return await journal_window(h)
	return await travel(h)

class Journal extends RefCounted:
	func authorizes_map_link(_request: Dictionary) -> bool: return true

func journal_window(h) -> bool:
	# Attest only the synchronous link. No substitute provider runs a frame.
	var v: Control = h.shell.place_map
	var c: RefCounted = h.core
	var original: RefCounted = c.provider
	var owner := Journal.new()
	var request := {"session":c.gates.session,"character":c.saves.current_character(),"site":SITE,"precision":"exact"}
	var other := request.duplicate()
	other.character = "other-character"
	c.provider = owner
	var refused: Dictionary = h.shell.open_map_link(owner,other)
	var opened: Dictionary = h.shell.open_map_link(owner,request)
	var result: Dictionary = v.destinations.preview() if opened.ok else {}
	c.provider = original
	h.check("journal refuses foreign character and opens current ID",true,not refused.ok and opened.ok and v.dialog.kind=="preview" and result.get("site")==SITE and v.sheet==17)
	if not h.result().ok: return false
	await press(h,KEY_ESCAPE)
	if not await _close(h,KEY_M): return false
	request.precision = "partial"
	c.provider = owner
	opened = h.shell.open_map_link(owner,request)
	c.provider = original
	h.check("partial link opens region without target",true,opened.ok and v.sheet==17 and not v.surface.identify.is_finite() and v.dialog.kind=="missing" and not v.destinations.preview().ok)
	if not h.result().ok: return false
	await press(h,KEY_ESCAPE)
	return await _close(h,KEY_M)

func label(h, mark: Dictionary, erase: bool) -> bool:
	var v: Control = h.shell.place_map
	var d: RefCounted = h.core.world.discovery
	var token: Dictionary = d.edit_token(v.scope,mark.building)
	var bad := token.duplicate(true)
	bad.key[1] = "packs/invalid#layout"
	h.check("reject stale layout, blank, long and control",true,not d.edit(bad,"set",NOTE).ok and not d.edit(token,"set"," ").ok and not d.edit(token,"set","x".repeat(81)).ok and not d.edit(token,"set","a\nb").ok)
	await click(h,v.surface,v.surface.matrix*Vector2(mark.point))
	h.observations.local_hit = [v.surface.hits,v.surface.hit(v.surface.matrix*Vector2(mark.point)),v.surface.drag,v.frame]
	h.check("map hit opens full authorized label","inspect",v.dialog.kind)
	if not h.result().ok: return false
	await capture(h,"selected")
	await press(h,KEY_ENTER)
	h.check("editor opened","edit",v.dialog.kind)
	if not h.result().ok: return false
	v.dialog.editor.text = "Cancel this"
	await press(h,KEY_ESCAPE)
	h.check("cancel retains existing personal label",true,v.dialog.layer.is_empty() and d.building(v.scope,mark.building).personal==mark.personal)
	if not h.result().ok: return false
	await press(h,KEY_N)
	if erase:
		await click(h,v.dialog.entries[2])
	else:
		v.dialog.editor.text = NOTE
		await press(h,KEY_ENTER)
	h.check("late edit refused",true,not d.edit(token,"set","stale").ok and v.dialog.layer.is_empty())
	return h.result().ok

func indoors(h, loaded: bool) -> bool:
	var v: Control = h.shell.place_map
	var room: Control = h.shell.automap_view
	h.check("no resumed window",true,h.shell.windows.top().is_empty() and v.layer.is_empty())
	await press(h,KEY_V)
	h.check("current interior map and parent control",true,room.active() and room.buttons.has("town"))
	if not h.result().ok: return false
	var center: Vector3 = room.center
	await capture(h,"interior")
	await press(h,KEY_T)
	h.observations.indoor = [v.frame,v.marker,v.model.get("marks",[])]
	h.check("occupied entrance not player",true,v.active() and v.marker.get("kind")=="entrance" and v.marker.point.distance_to(Vector2(316.8,-58.575))<0.01 and v.model.get("site")==SITE and v.model.marks.size()==1 and v.model.marks[0].label==NOTE and v.model.marks[0].name==NAME)
	if not h.result().ok: return false
	await capture(h,"indoor-town")
	if h.rendered: verify_street(h,v,v.model.marks[0])
	await press(h,KEY_ESCAPE)
	h.check("return to same interior viewport",true,room.active() and room.center==center)
	await press(h,KEY_V)
	h.check("dismiss interior after "+("load" if loaded else "entry"),true,h.core.gates.simulation())
	return h.result().ok

func travel(h) -> bool:
	var v: Control = h.shell.place_map
	if not await _open(h,KEY_M,"region"): return false
	h.check("current region and known pin",true,v.sheet==17 and v.sheet_image!=null and v.pins.any(func(row):return row.id==SITE))
	if not h.result().ok: return false
	await capture(h,"regional")
	if not await _regional(h,v): return false
	return await _close(h,KEY_M)

func _effects(h) -> Array:
	var c: RefCounted = h.core
	var w: RefCounted = c.world
	var context: Dictionary = c.interactions._context
	var wallet: Dictionary = c.items.money.wallet(c.provider,context,context.inventory)
	return [c.gates.session,c.calendar.query().timestamp,c.randomness.snapshot().sources.duplicate(true),
		w._state.knowledge.duplicate(true),w._state.access.duplicate(true),wallet.get("counts",{}).duplicate(true),
		c.placement.frame_position(),h.shell.view.facing,w._state.area.duplicate(true),w._ticket.duplicate(true)]

func _places(h, v: Control) -> bool:
	var w: RefCounted = h.core.world
	var state := _effects(h)
	var costs := {}
	for id: String in [BURG,CITY]:
		var start := Time.get_ticks_usec()
		var opened: bool = v.town(id)
		var elapsed := Time.get_ticks_usec()-start
		h.check("known remote "+id,true,opened and v.marker.get("kind")=="elsewhere" and v.model.placements.size()==(2 if id==BURG else 64))
		if not h.result().ok: return false
		var peak := 0
		for i in 16:
			start = Time.get_ticks_usec()
			v.surface.pan(Vector2(1,-1))
			peak = maxi(peak,Time.get_ticks_usec()-start)
		costs[id] = [elapsed,v.model.placements.size(),v.model.tiles.size(),peak]
		await capture(h,"remote-"+id.get_slice("#",1))
		h.check("no remote streaming, pose, RNG or grants",true,state==_effects(h))
	h.observations.remote_us_blocks_tiles_pan_peak = costs
	await press(h,KEY_T)
	h.check("ordinary town picker",true,v.dialog.kind=="choices" and v.dialog.source=="town")
	if not h.result().ok: return false
	await click(h,v.dialog.entries[-2])
	h.check("town Find","find",v.dialog.kind)
	if not h.result().ok: return false
	v.dialog.editor.text = "Burgley"
	await press(h,KEY_ENTER)
	if v.dialog.kind=="choices": await press(h,KEY_ENTER)
	h.check("exact remote town",true,v.model.site==BURG and v.dialog.layer.is_empty() and state==_effects(h))
	return h.result().ok

func _preview(h, v: Control, id: String) -> bool:
	var result: Dictionary = v.destinations.preview()
	h.check("known destination only "+id,true,result.ok and result.site==id and result.origin==v.frame and not result.travel_ready and not h.core.travel.active() and v.dialog.kind=="preview")
	if not h.result().ok: return false
	await capture(h,"preview-"+id.get_slice("#",1))
	var at: Vector2 = v.surface.center
	await press(h,KEY_ESCAPE)
	h.check("Back returns to viewport",true,v.active() and v.dialog.layer.is_empty() and v.surface.center==at and not v.destinations.preview().ok)
	return h.result().ok

func _regional(h, v: Control) -> bool:
	var state := _effects(h)
	var known: Array = v.pins.filter(func(row):return row.id==SITE)
	if known.is_empty(): return false
	var at: Vector2 = v.Sheets.project(v.sheet,v.page,Vector2(known.front().pixel))+Vector2(0.5,0.5)
	h.observations.hit = [at,v.surface.hit(at),v.destinations.region]
	await click(h,v.surface,at,MOUSE_BUTTON_RIGHT)
	h.check("zoom and hit align",true,v.surface.zoom==2 and v.surface.hit(v.surface.matrix*at).any(func(row):return row.id==SITE))
	if not h.result().ok: return false
	await click(h,v.surface,v.surface.matrix*at)
	if not await _preview(h,v,SITE): return false
	await click(h,v.buttons.towns)
	h.check("filter covers pins, picker and search",true,not v.destinations.search("Gothway Garden").rows.any(func(r):return r.id==SITE) and not v.pins.any(func(r):return r.id==SITE) and not v.destinations.choose(SITE,"pin").ok)
	if not h.result().ok: return false
	await press(h,KEY_L)
	h.check("manual picker obeys filter",true,v.dialog.kind=="choices" and not v.dialog.rows.any(func(row):return row.id==SITE))
	await press(h,KEY_ESCAPE)
	await click(h,v.buttons.towns)
	await click(h,v.buttons.find)
	h.check("regional Find and active editor",true,v.dialog.kind=="find" and v.dialog.editor.has_focus())
	if not h.result().ok: return false
	await capture(h,"find")
	await press(h,KEY_ENTER)
	h.check("empty Find",v.text.empty,v.dialog.notice.text)
	v.dialog.editor.text = "qqqqqqqqq"
	await press(h,KEY_ENTER)
	h.check("no known match",v.text.missing,v.dialog.notice.text)
	if not h.result().ok: return false
	v.dialog.editor.text = "Gothway Garden"
	await press(h,KEY_ENTER)
	if v.dialog.kind=="choices":
		h.check("exact precedes partial",SITE,v.dialog.rows.front().id)
		await press(h,KEY_ENTER)
	if not await _preview(h,v,SITE): return false
	var peak := 0
	var count := 0
	for i in 8:
		var start := Time.get_ticks_usec()
		var result: Dictionary = v.destinations.search("Daggerfall")
		peak = maxi(peak,Time.get_ticks_usec()-start)
		count = result.examined
	h.observations.search_peak_us_rows = [peak,count,v.pins.size()]
	h.check("stock regional scope",true,v.settings.scope=="region" and count==v.pins.size() and v.destinations.search("Daggerfall").rows.all(func(row):return row.region==v.destinations.region))
	await press(h,KEY_L)
	if v.dialog.rows.is_empty(): h.check("picker entries",true,false); return false
	var first: String = v.dialog.rows.front().id
	await press(h,KEY_ENTER)
	if not await _preview(h,v,first): return false
	await press(h,KEY_W)
	await capture(h,"overview")
	h.check("world overview",true,v.destinations.region=="" and v.pins.is_empty() and v.surface.dots.is_empty())
	if not h.result().ok: return false
	var pixel: int = v.planes.picker.find(128+20,320*12)
	h.check("selectable second region",true,pixel>=0 and pixel<320*172)
	if not h.result().ok: return false
	await click(h,v.surface,Vector2(pixel%320+0.5,pixel/320-12+0.5))
	h.check("chosen region",20,v.sheet)
	await press(h,KEY_A)
	h.check("I'm At regional return",17,v.sheet)
	h.check("no simulation, travel charge, RNG, lock or knowledge effects",true,state==_effects(h))
	return h.result().ok

func verify_street(h, v: Control, mark: Dictionary) -> void:
	var image: Image = h.host.get_viewport().get_texture().get_image()
	var matrix: Transform2D = v.surface.get_global_transform_with_canvas()*v.surface.matrix
	var expected := Color(v.settings.colors.shop)
	var pixels := 0
	for dx in range(-10,11):
		for dz in range(-10,11):
			var p := Vector2i(matrix*(Vector2(mark.point)+Vector2(dx,dz)))
			var sample := image.get_pixelv(p)
			if absf(sample.r-expected.r)+absf(sample.g-expected.g)+absf(sample.b-expected.b)<0.08: pixels += 1
	h.observations.shop_raster = [pixels,v.model.bounds,v.model.placements.size(),v.model.tiles.size(),v.model.placements[3],v.surface.camera.global_transform]
	h.check("actual shop color at projected shop",true,pixels>0)

func _pad(h, button: JoyButton) -> void:
	for down in [true,false]:
		var event := InputEventJoypadButton.new()
		event.device = 88
		event.button_index = button
		event.pressed = down
		h.host.get_viewport().push_input(event)
		await h.frames(2)

func controls(h, v: Control) -> bool:
	var input: RefCounted = h.shell.action_input
	var old: int = input.selected_controller
	input.connection_changed(88,true)
	input.select_controller(88)
	v.surface.grab_focus()
	await _pad(h,JOY_BUTTON_X)
	h.check("controller focuses map controls",true,v.buttons.recenter.has_focus())
	await _pad(h,JOY_BUTTON_DPAD_RIGHT)
	await _pad(h,JOY_BUTTON_A)
	h.check("controller activates Detail",true,v.detail and v.buttons.detail.has_focus())
	input.select_controller(old)
	input.connection_changed(88,false)
	if not h.result().ok: return false
	await press(h,KEY_D)
	await click(h,v.buttons.rotate_right)
	h.check("pointer rotation",true,not is_zero_approx(v.surface.angle))
	await press(h,KEY_HOME)
	if h.rendered:
		var window: Window = h.host.get_window()
		var original := window.size
		window.size = Vector2i(1100,650)
		await h.frames(12)
		var zoom: float = v.surface.zoom
		await click(h,v.buttons.zoom_in)
		h.check("resized pointer hits zoom",true,v.surface.zoom>zoom)
		await capture(h,"map-resized")
		window.size = original
		await h.frames(12)
		await press(h,KEY_HOME)
	return h.result().ok

func interrupted_exit(h) -> bool:
	var w: RefCounted = h.core.world
	var crossing: RefCounted = w.crossing
	var prior: Callable = crossing.observer
	var before: Dictionary = w._state.knowledge.duplicate(true)
	var boundary: int = h.boundaries.size()
	var cancelled := []
	crossing.observer = func(stage: String, micros: int):
		prior.call(stage,micros)
		if stage=="placement" and cancelled.is_empty():
			cancelled.append(w.maps.context(w._scope).is_empty() and crossing.invalidate(crossing._work.lease.duplicate(true),true))
	await move._click_entrance(h)
	for i in 500:
		if not crossing.busy() or crossing.phase()=="recovery": break
		await h.frames(1)
	crossing.observer = prior
	await h.frames(4)
	h.check("interrupted return preserves room and name",true,cancelled==[true] and not crossing.busy() and before==w._state.knowledge and h.boundaries.size()==boundary and w.maps.context(w._scope).get("area")=="building" and w.playable(w._scope))
	return h.result().ok

static func preflight(h, payload: Dictionary) -> void:
	var facts: Dictionary = payload.knowledge.discovery
	h.check("settled name and label only",true,facts.assignments.size()==facts.labels.size() and not facts.labels.is_empty() and not facts.has("selection"))
	if not h.result().ok: return
	var key: String = facts.labels.keys().front()
	var corruptions := ["layout","identity","label","assignment","orphan"]
	if facts.assignments[key].value.has("region"): corruptions.append("region")
	for change in corruptions:
		var bad := payload.duplicate(true)
		var d: Dictionary = bad.knowledge.discovery
		match change:
			"layout": d.assignments[key].layout.package = "changed"
			"region": d.assignments[key].value.region = "packs/classic#region-20"
			"identity": d.assignments[key].identity.package = "changed"
			"label": d.labels[key] = "bad\nlabel"
			"assignment": d.assignments.erase(key)
			"orphan": d.labels["orphan"] = "New label"
		h.check("native preflight refuses "+change,false,h.core.world.save_validate(bad).ok)
	h.check("unchanged payload still valid",true,h.core.world.save_validate(payload).ok)
