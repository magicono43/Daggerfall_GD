extends RefCounted
const Interact = preload("res://tests/exterior_area_cases.gd")
const Gate = preload("res://tests/dungeon_action_cases.gd")
const Castle = preload("res://tests/classic_dungeon_cases.gd")
const Shop = preload("res://tests/settlement_cases.gd")

# Same clear patch of ground as the last staging position in run 46.
# Ask WORLD to prepare the destination directly, then use the actual door.
func near_gate(h) -> bool:
	return await stage_at(h,Vector3(3150,120.91,-40))

# Fixture supplies only a trip's placement request. WORLD streams and
# re-centres, MOVE must find a supported position in the correct pixel.
func stage_at(h, point: Vector3) -> bool:
	var c: RefCounted = h.core
	var w: RefCounted = c.world
	var travel: RefCounted = c.travel
	if travel.active() or not h.shell.ground.retry_activity().ok: return false
	var pixel: Dictionary = preload("res://scripts/world/arrival_routes.gd").exterior_point(w.spatial._route,point)
	var target := {"layout":w._state.layout,"position":[point.x,point.y,point.z],"marker":"","town":"",
		"travel_pixel":pixel.pixel,"facing":{"version":1,"yaw":0.0,"pitch":0.0}}
	var hold: int = c.gates.acquire("marker-start",w._scope,["simulation","input","save"])
	travel._busy = true
	travel._work = {"id":"marker-start","phase":"placement","session":w._scope,"content":c.actors.definitions.content_ticket(),
		"elapsed":0,"route":{"duration_ms":0},"plan":{"ok":true,"targets":[target],"site":""}}
	var result := {}
	for tick in 900:
		result = w.crossing.land_trip(travel,"marker-start")
		if result.get("kind") != "pending": break
		await h.frames(1)
	travel._work = {}
	travel._busy = false
	c.gates.release(hold,"marker-start")
	h.observations.gate_setup = result
	h.check("direct placement near the gate",true,result.ok and result.get("kind") != "pending")
	await h.frames(10)
	return h.result().ok

func reader(h) -> void:
	if h.stage == "rdb-markers-repair":
		await repair(h)
		return
	if h.stage == "town-notes-read":
		await shop(h,true)
		return
	var c: RefCounted = h.core
	h.doorway = c.world._state.traversal.doorway
	var m: Node = c.world._assembly().mechanism_owner()
	var op: Dictionary = m.program.get(Gate.GATE,{})
	h.check("published gate and occurrence",true,m.live() and op.get("kind")==14 and op.link=="placement-00003/record-00056")
	if not h.result().ok: return
	if h.stage == "rdb-markers":
		await Interact.new()._press(h,KEY_2)
		await Gate.new().exercise_gate(h,m,true)
		if not h.result().ok: return
		await h.frames(32)
	var owner: RefCounted = c.automap
	var memory: RefCounted = owner.memory
	h.observations.disclosed_on_landing = memory.routes(m.route_bindings).size()
	h.check("natural sight of both supports",1,h.observations.disclosed_on_landing)
	if not h.result().ok: return
	await Interact.new()._press(h,KEY_V)
	var v: Control = h.shell.automap_view
	h.check("stock V, eligible pair",true,v.active() and v.model.routes.size()==1)
	if not h.result().ok: return
	await portals(h,v)
	if h.stage == "rdb-markers-read" and h.result().ok: await overview(h,v)
	if h.stage == "rdb-markers-mod" and h.result().ok:
		h.check("mod hides only the raster",true,not v.profile.micromap.enabled and v._overlay.micromap==null and not v.model.entries.is_empty())
		h.check("trusted view, translated package and loose scan",true,h.map_factory.calls>=2 and v.profile.text.teleporter_in=="portail (entrée)" and v.profile.colors.connection=="33f1ac" and owner._policy.notes.max_chars==12 and owner._policy.scan.range_m==10 and owner._policy.retention.cap==1)
		var original: Dictionary = memory.current().notes.duplicate(true)
		await Maps.new().press(h,KEY_J)
		h.check("remapped archive retains long text",true,is_instance_valid(v._reader) and v._reader.text.contains("Upper landing"))
		if not h.result().ok: return
		await Maps.new().press(h,KEY_ESCAPE)
		var pin := Mouse.pixel(v,original.keys()[0])
		h.check("retained marker selectable",true,pin.is_finite())
		if not pin.is_finite(): return
		await point(h,v,pin,MOUSE_BUTTON_LEFT)
		if not is_instance_valid(v._editor): h.check("edit retained pin",true,false); return
		await Maps.new().press(h,KEY_ENTER)
		h.check("short limit rejects without truncation",true,v._editor.has_focus() and v._notice.text=="Note de 12 signes maximum." and memory.current().notes==original)
		await Maps.new().press(h,KEY_ESCAPE)
	if h.stage == "rdb-markers" and h.result().ok: await add_pin(h,v)
	if not h.result().ok: return
	await Interact.new()._press(h,KEY_ESCAPE)
	h.check("return to play",true,c.gates.simulation() and v._viewport == null and v._markers == null)
	if not h.result().ok: return
	if h.stage == "rdb-markers": await h._save("rdb-markers-read")
	else: await revisit(h,h.stage=="rdb-markers-mod")

const Mouse = preload("res://tests/automap_marker_input.gd")
const Maps = preload("res://tests/map_cases.gd")

func arch(h) -> void:
	var maps := Maps.new()
	await h.frames(75)
	await maps.press(h,KEY_V)
	var v: Control = h.shell.automap_view
	h.check("actual exit opens dungeon map",true,v.active())
	if not v.active(): return
	Mouse.surface(h,v,"00172","arch")
	await maps.capture(h,"arch")
	v.command("rotate_right",false,135.0/v.profile.camera.rotate_dps)
	Mouse.surface(h,v,"00172","arch-facing")
	await maps.capture(h,"arch-facing")
	v.command("right",false,0.12)
	await maps.press(h,KEY_ESCAPE)
	var saved: Dictionary = v._visit_camera.duplicate()
	h.core.world.visit.faults.exit = true
	var refused: bool = await h._cross("exit",false)
	h.core.world.visit.faults.clear()
	h.check("rejected departure retains closed camera",true,refused and not saved.is_empty() and v._visit_camera==saved)
	if not h.result().ok or not await h._cross("exit"): return
	h.check("committed departure releases closed camera",true,v._visit_camera.is_empty())
	if not await h._walk_outside() or not await h._cross("enter"): return
	await h.frames(42)
	await maps.press(h,KEY_V)
	h.check("ordinary return opens fresh perspective",true,v.active() and v.center==v.model.eye and is_zero_approx(v.yaw) and not v.top_view)
	if not v.active(): return
	var micro: Dictionary = v.model.micromap
	h.check("PH ordinary return shares the lower right start",true,micro.player==Vector2i(1,0) and micro.get("entrance")==Vector2i(1,0))
	var image := preload("res://scripts/ui/automap_overlay.gd").micro_image(micro,v.profile.micromap)
	h.check("red covers green at correct arch texel","ff0000ff",image.get_pixel(5,9).to_html())
	await maps.capture(h,"return-overlap")
	await maps.press(h,KEY_ESCAPE)

func point(h, v: Control, p: Vector2, button := 0) -> void:
	var at: Vector2 = (v._map.get_global_transform_with_canvas()*p).round()
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	h.host.get_viewport().push_input(motion,true)
	await h.frames(2)
	if not button: return
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = at
		event.global_position = at
		event.button_index = button
		event.pressed = down
		event.double_click = down
		h.host.get_viewport().push_input(event,true)
		await h.frames(2)

func still(h) -> Array:
	var c: RefCounted = h.core
	return [c.placement.frame_position(),c.calendar.query().timestamp,c.randomness.snapshot().sources.duplicate(true),
		c.automap.memory.state.duplicate(true),h.shell.view.facing]

func portals(h, v: Control) -> void:
	var before := still(h)
	var route: Dictionary = v.model.routes[0]
	var id: String = route.authored_route
	var start: Vector3 = v.center
	var pivot: Vector3 = v.pivot
	h.observations.route = route
	await Maps.new().capture(h,"pair")
	for i in [1,0]:
		var key := id+":"+str(i)
		var p := Mouse.pixel(v,key)
		h.observations[key] = [p,v.screen_point(route.points[i]),v.center,v.slice_y]
		h.check("exposed purple endpoint "+str(i),true,p.is_finite())
		if not p.is_finite(): return
		await point(h,v,p)
		var label: String = v.profile.text.teleporter_in if i==0 else v.profile.text.teleporter_out
		h.observations["hover"+str(i)] = [v._status.text,v._hover_point,v._markers._pair,str(h.host.get_viewport().gui_get_hovered_control()),v._map.get_global_rect()]
		h.check("hover "+str(i),true,v._status.text==label and v._markers._pair==id)
		await Maps.new().capture(h,"hover-"+str(i))
		await point(h,v,Vector2(40,20))
		h.check("clear connector",true,v._markers._line==null and v._status.text.is_empty())
		if not h.result().ok: return
		if i==1: await Maps.new().capture(h,"cleared")
		await point(h,v,p,MOUSE_BUTTON_LEFT)
		h.check("portal takes priority",true,v._child.is_empty() and not v._portal_pan.is_empty() and not h.core.gates.simulation())
		if not h.result().ok: return
		for tick in 200:
			if v._portal_pan.is_empty(): break
			await h.frames(1)
		var offset: Vector3 = route.points[0]-route.points[1] if i==1 else Vector3.ZERO
		h.check("one second camera and pivot "+str(i),true,v._portal_pan.is_empty() and v.center.distance_to(start+offset)<0.002 and v.pivot.distance_to(pivot+offset)<0.002)
		h.check("no travel, reverse knowledge, time, random draws or sight",true,before==still(h))
		if not h.result().ok: return

	# Interrupt a follow by lowering the slice past the upper support.
	await point(h,v,Mouse.pixel(v,id+":1"),MOUSE_BUTTON_LEFT)
	var chord := int(v.profile.keys.slice_down)
	for down in [true,false]:
		var event := InputEventKey.new()
		event.physical_keycode = chord & KEY_CODE_MASK
		event.keycode = event.physical_keycode
		event.alt_pressed = (chord & KEY_MASK_ALT) != 0
		event.ctrl_pressed = (chord & KEY_MASK_CTRL) != 0
		event.shift_pressed = (chord & KEY_MASK_SHIFT) != 0
		event.pressed = down
		h.host.get_viewport().push_input(event)
		if down:
			for tick in 60:
				if v.slice_y < route.points[1].y: break
				await h.frames(1)
	await h.frames(2)
	h.check("slice hides pair and interrupts follow",true,v.slice_y < route.points[1].y and v._portal_pan.is_empty() and v._markers._line==null and not v._markers._instances[id+":0"].node.visible and not v._markers._instances[id+":1"].node.visible)
	await Maps.new().capture(h,"hidden")
	var maps := Maps.new()
	await maps.press(h,int(v.profile.keys.recenter))
	for i in 3+v.model.notes.size():
		await maps.press(h,int(v.profile.keys.focus))
		if v.selected.has("portal"): break
	h.check("focus reaches a labeled connection",true,v.selected.get("portal")==id and v._markers._pair==id and not v._status.text.is_empty())
	if not h.result().ok: return
	await maps.press(h,int(v.profile.keys.note))
	h.check("keyboard follows without editing",true,not v._portal_pan.is_empty() and v._child.is_empty())
	await maps.press(h,int(v.profile.keys.recenter))
	var input: RefCounted = h.shell.action_input
	var old: int = input.selected_controller
	input.connection_changed(88,true)
	input.select_controller(88)
	for i in 1+v.model.notes.size():
		await maps._pad(h,JOY_BUTTON_LEFT_SHOULDER)
		if v.selected.has("portal"): break
	await maps._pad(h,JOY_BUTTON_Y)
	h.check("controller inspects the focused pair",true,v.selected.get("portal")==id and v._markers._pair==id and v._child.is_empty())
	if h.result().ok:
		await maps._pad(h,JOY_BUTTON_A)
		h.check("controller starts camera follow",true,not v._portal_pan.is_empty() and v._child.is_empty())
	input.select_controller(old)
	input.connection_changed(88,false)
	await maps.press(h,int(v.profile.keys.recenter))
	h.check("reset interrupts without gameplay changes",true,v._portal_pan.is_empty() and v.selected.is_empty() and before==still(h))

# Pull back through the normal controls to frame both elevations together.
func overview(h, v: Control) -> void:
	var route: Dictionary = v.model.routes[0]
	var middle: Vector3 = (route.points[0]+route.points[1])*0.5
	var before := still(h)
	var maps := Maps.new()
	var at: Vector2 = v._map.get_global_rect().get_center()
	for i in 20:
		var wheel := InputEventMouseButton.new()
		wheel.position = at
		wheel.global_position = at
		wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
		wheel.pressed = true
		h.host.get_viewport().push_input(wheel,true)
	h.key(int(v.profile.keys.down),true)
	for i in 120:
		await h.frames(1)
		if v.center.y <= middle.y: break
	h.key(int(v.profile.keys.down),false)
	await h.frames(3)
	var rect := Rect2(Vector2.ZERO,v._map.size)
	h.check("both elevations fit the map",true,rect.has_point(v.screen_point(route.points[0])) and rect.has_point(v.screen_point(route.points[1])))
	if not h.result().ok: return
	await maps.capture(h,"stacked")
	# Face the gate obliquely so the thin cylinder has a wider silhouette.
	await maps.click(h,v.buttons.rotate_left)
	var p := Mouse.pixel(v,route.authored_route+":0")
	h.check("entrance remains selectable at distance",true,p.is_finite())
	if not h.result().ok: return
	await point(h,v,p)
	h.check("wide hover remains camera-only",true,v._markers._pair==route.authored_route and still(h)==before)
	await maps.capture(h,"connection")
	await maps.press(h,int(v.profile.keys.recenter))

const TEXT := "By the shop door"
const EDIT := "By the shop door\nÉpée • 東"

func add_pin(h,v: Control) -> void:
	var target := Vector2.INF
	for y in range(95,154,4):
		for x in [139,184,112,210,150,170]:
			var p := Vector2(x,y)
			var hit: Dictionary = v.pick(p)
			if not hit.has("segment") or hit.has("note"): continue
			var e: Dictionary = v._entries[hit.segment]
			if (e.transform.basis*((e.points[2]-e.points[0]).cross(e.points[1]-e.points[0]))).normalized().y < 0.9: continue
			target = p
			break
		if target.is_finite(): break
	h.check("earned floor near door",true,target.is_finite())
	if not target.is_finite(): return
	await point(h,v,target,MOUSE_BUTTON_LEFT)
	h.check("editor focus",true,is_instance_valid(v._editor) and v._editor.has_focus())
	if not h.result().ok: return
	h.check("shared compact editor",true,v._popup.size==Vector2(308,44) and v._child_buttons.is_empty())
	v._editor.insert_text_at_caret(TEXT if v.buttons.has("town") else "Castle gate • 北\nUpper landing")
	await Maps.new().capture(h,"editor")
	var entries: Array = v.model.entries
	await Maps.new().press(h,KEY_ENTER)
	h.check("Save updates one pin without geometry refresh",true,v._child.is_empty() and v.model.notes.size()==1 and is_same(entries,v.model.entries))
	if not h.result().ok: return
	await Maps.new().capture(h,"pin")
	var p := Mouse.pixel(v,v.model.notes[0].id)
	h.check("diamond pick",true,p.is_finite())
	if not p.is_finite(): return
	await point(h,v,p)
	var line: String = v.model.notes[0].text.get_slice("\n",0)
	h.check("hover uses published glyph fallback",v._display(line).text,v._status.text)
	if not v.buttons.has("town"):
		h.check("Unicode retained despite missing glyph",true,line.ends_with("北") and not v._display(line).get("diagnostics",[]).is_empty())
	await Maps.new().capture(h,"note-hover")

func shop(h, loaded: bool) -> void:
	var maps := Maps.new()
	var owner: RefCounted = h.core.automap
	var room := Shop.new()
	await maps.press(h,KEY_V)
	var v: Control = h.shell.automap_view
	h.check("occupied room, real disclosed map",true,v.active() and v.buttons.has("town") and not v.model.entries.is_empty())
	if not h.result().ok: return
	if not loaded:
		await add_pin(h,v)
		if not h.result().ok: return
		var center: Vector3 = v.center
		var viewport: SubViewport = v._viewport
		await maps.press(h,KEY_T)
		var town: Control = h.shell.place_map
		h.check("shop name is separate",true,town.active() and town.model.marks.any(func(mark): return mark.name=="First Class Supply Store" and mark.get("label","")!=TEXT))
		await maps.capture(h,"town")
		await maps.press(h,KEY_ESCAPE)
		h.check("same camera and map on return",true,v.active() and v._viewport==viewport and v.center==center)
	h.check("single visible pin",true,v.model.notes.size()==1)
	if not h.result().ok: return
	var n: Dictionary = v.model.notes[0]
	var p := Mouse.pixel(v,n.id)
	h.check("same note selectable",true,p.is_finite() and n.text==(EDIT if loaded else TEXT))
	if not h.result().ok: return
	await point(h,v,p,MOUSE_BUTTON_LEFT)
	h.check("edit exact text",true,is_instance_valid(v._editor) and v._editor.text==n.text)
	if not h.result().ok: return
	var old_hit: Dictionary = v._edit_hit.duplicate(true)
	if loaded:
		await maps.press(h,KEY_TAB)
		await maps.click(h,v._child_buttons[2])
		h.check("Delete releases visible and archived text",true,v.model.notes.is_empty() and owner.memory.current().notes.is_empty())
		if not h.result().ok: return
		await add_pin(h,v)
		if not h.result().ok: return
		var first: String = v.model.notes[0].id
		h.check("deleted identity never reused",true,n.id!=first)
		await maps.press(h,KEY_ESCAPE)
		await room._leave(h)
		if h.result().ok: await burgley(h,first)
		return
	v._editor.text = "discard"
	await maps.press(h,KEY_ESCAPE)
	h.check("Cancel discards",true,v.model.notes[0].text==TEXT)
	await point(h,v,p,MOUSE_BUTTON_LEFT)
	if not is_instance_valid(v._editor): h.check("reopen editor",true,false); return
	v._editor.text = EDIT
	await maps.press(h,KEY_KP_ENTER)
	h.check("edit retains identity and anchor",true,v.model.notes[0].id==n.id and v.model.notes[0].anchor==n.anchor and v.model.notes[0].text==EDIT)
	h.check("stale delete refused",false,owner.remove_note(v.scope,n.id,v.model.visit,old_hit).ok)
	await maps.click(h,v.buttons.exit,Vector2.INF,MOUSE_BUTTON_MIDDLE)
	h.check("archive includes full Unicode entry",true,is_instance_valid(v._reader) and v._reader.text==v._display(EDIT).text and owner.notes_archive(v.scope,v.model.visit).notes==[EDIT])
	if not h.result().ok: return
	await maps.press(h,KEY_ESCAPE)
	await maps.press(h,KEY_ESCAPE)
	var saved: Dictionary = owner.memory.current().notes.duplicate(true)
	await room._leave(h)
	if not h.result().ok: return
	h.aim(h.shell.view_camera.global_position+Vector3.LEFT)
	await h.frames(5)
	await maps.press(h,KEY_2)
	if not await room._trip(h,Interact.new(),"building"): return
	await h.frames(12)
	h.check("same shop later visit",true,owner.memory.current().notes==saved and owner.memory.state.active.visit!=old_hit.visit)
	if not h.result().ok or not await h._save("occupied"): return
	await maps.press(h,KEY_V)
	v = h.shell.automap_view
	p = Mouse.pixel(v,n.id)
	h.check("reentry pin",true,p.is_finite())
	if not p.is_finite(): return
	await point(h,v,p,MOUSE_BUTTON_RIGHT)
	h.check("right-double deletes",true,owner.memory.current().notes.is_empty())
	await maps.press(h,KEY_ESCAPE)

func revisit(h, evict: bool) -> void:
	var w: RefCounted = h.core.world
	var memory: RefCounted = h.core.automap.memory
	var before: Dictionary = memory.current().duplicate(true)
	var course := Castle.new()
	var terrain := preload("res://tests/terrain_play_cases.gd").new()
	var entry := preload("res://scripts/save/native_context.gd").unpack(h.expected["rdb-read"].state.point)
	h.check("exit approach",true,await h._approach(false,entry))
	if not h.result().ok or not await course._leave(h): return
	h.check("Castle departure clears closed view",true,h.shell.automap_view._visit_camera.is_empty())
	if not await terrain._settle(h): return
	if evict:
		# Force one more genuine dungeon visit under the published cap of one.
		h.doorway = "main-entrance"
		if not await stage_at(h,Vector3(65.004,0.91,-70.36)): return
		if not await terrain._settle(h): return
		if not await h._cross("enter"): return
		var forgotten: Dictionary = memory.dungeon(Castle.NEAR,Castle.NEAR)
		h.check("evicted Castle retains only notes",true,forgotten.notes==before.notes and forgotten.discovery.is_empty() and forgotten.routes.is_empty() and forgotten.highlights.is_empty())
		if not h.result().ok: return
		h.check("return approach",true,await h._approach())
		if not h.result().ok or not await h._cross("exit"): return
		if not await terrain._settle(h): return
		await course.outside(h)
	else:
		var route: Dictionary = w.routes().saved(w._state).route
		var unit: RefCounted = w.residency._jobs[Castle.UNIT].unit
		var t: PackedVector3Array = unit.unavailable[route.entrance.id].triangles
		var box := AABB(t[0],Vector3.ZERO)
		for p: Vector3 in t: box = box.expand(p)
		if not await course._aim(h,box.get_center()+unit.root.global_position,route.doorway): return
		if not await course._trip(h,"dungeon"): return
	if not h.result().ok: return
	var owner: RefCounted = h.core.automap
	var read: Dictionary = owner.projection(w._scope)
	h.check("new visit retains text",true,read.ok and read.visit!=before.visit and memory.current().notes==before.notes)
	if not h.result().ok: return
	if not evict:
		h.check("remembered pair and note",true,read.routes.size()==1 and read.notes.size()==1 and memory.current().routes==before.routes and not memory.current().highlights.has(read.notes[0].segment))
		await h.frames(40)
		await Maps.new().press(h,KEY_V)
		var v: Control = h.shell.automap_view
		h.check("Castle return resets view",true,v.active() and v.center==v.model.eye and not v.top_view and v.mode==2)
		if not v.active(): return
		var point: Vector3 = h.shell.placement.snapshot().position-w.spatial.translation
		var expected := Vector2i(floori(point.x/25.6),floori(-point.z/25.6))
		h.observations.castle_start = [point,expected,v.model.micromap.get("entrance"),owner._index.start_cell]
		h.check("generated layout start and ordinary return agree",true,v.model.micromap.get("entrance")==expected and owner._index.start_cell==expected)
		await Maps.new().press(h,KEY_ESCAPE)
		return
	h.check("archive without coordinates or pins",true,read.routes.is_empty() and read.notes.is_empty() and owner.notes_archive(w._scope,read.visit).notes==[before.notes.values()[0].text])
	h.doorway = w._state.traversal.doorway
	var landing := preload("res://scripts/save/native_context.gd").unpack(h.expected["rdb-markers-read"].state.point)
	h.check("controlled return near landing",true,await h._approach(false,landing))
	if not h.result().ok: return
	h.aim(landing+Vector3(2,-1,0))
	await h.frames(50)
	read = owner.projection(w._scope)
	h.check("rediscovery alone restores the pin",true,read.notes.size()==1 and read.routes.is_empty() and memory.current().routes.is_empty())
	if not h.result().ok: return
	var m: Node = w._assembly().mechanism_owner()
	await Gate.new().exercise_gate(h,m,true)
	await h.frames(35)
	h.check("successful reuse relearns pair",true,owner.projection(w._scope).routes.size()==1)

func burgley(h, first: String) -> void:
	var terrain := preload("res://tests/terrain_play_cases.gd").new()
	var w: RefCounted = h.core.world
	h.observations.placements = []
	if not await terrain._settle(h): return
	# As in Settlement._auto_street, sample current ground for the short
	# Burgley setup. A fixed Y here can miss the streamed terrain.
	for marker in [Vector2(270,405),Vector2(686,544),Vector2(1070,744),Vector2(1490,810)]:
		if not await terrain._place(h,marker.x,marker.y,90): return
		if not await terrain._settle(h): return
	var room := Shop.new()
	room.site = Shop.AUTO
	if not await room._settle_streets(h,"generated"): return
	var unit: RefCounted = w.residency._jobs[Shop.AUTO+"/placement-00000"].unit
	var door: Dictionary = unit.doors[Shop.SHOP].link.exterior
	var target: Vector3 = unit.root.global_position+door.position
	var p: Vector3 = target+door.normal*1.7-w.spatial.translation
	if not await terrain._place(h,p.x,p.z,0): return
	h.aim(target)
	await h.frames(6)
	var use := Interact.new()
	await use._press(h,KEY_2)
	h.check("Burgley general store",Shop.SHOP,h.core.interactions.target().get("target",{}).get("id",""))
	if not h.result().ok or not await room._trip(h,use,"building"): return
	h.key(KEY_W,true)
	await h.frames(16)
	h.key(KEY_W,false)
	await h.frames(20)
	await use._press(h,KEY_V)
	var v: Control = h.shell.automap_view
	var memory: RefCounted = h.core.automap.memory
	h.check("second room has no first-room pins or archive",true,v.active() and w._state.area.building=="building-0010" and v.model.notes.is_empty() and memory.current().notes.is_empty())
	if not h.result().ok: return
	# Select a genuinely earned leaf through the controller and N.
	h.check("Burgley exploration",true,not v.model.entries.is_empty())
	if not h.result().ok: return
	var input: RefCounted = h.shell.action_input
	var old: int = input.selected_controller
	input.connection_changed(88,true)
	input.select_controller(88)
	await Maps.new()._pad(h,JOY_BUTTON_RIGHT_SHOULDER)
	input.connection_changed(88,false)
	if old>=0: input.select_controller(old)
	h.check("Burgley selection",true,v.selected.has("segment"))
	if not h.result().ok: return
	await use._press(h,KEY_N)
	h.check("remappable note editor",true,is_instance_valid(v._editor))
	if not h.result().ok: return
	v._editor.insert_text_at_caret("Burgley")
	await Maps.new().press(h,KEY_ENTER)
	h.check("Burgley has its own note",true,v.model.notes.size()==1 and v.model.notes[0].text=="Burgley")
	var original: Dictionary = memory.state.maps[JSON.stringify([Shop.SITE,Shop.SITE,"general-store"])]
	h.check("independent shop identities",true,original.notes.has(first) and not memory.current().notes.has(first) and memory.state.recency.size()==1)
	await use._press(h,KEY_ESCAPE)

func repair(h) -> void:
	var catalog: RefCounted = h.core.saves.publication_catalog()
	var original: Dictionary = h.expected[h.stage].identity
	var selected: Dictionary = catalog.selected(original)
	h.check("exact writer available",true,selected.ok)
	if not selected.ok: return
	var zip = preload("res://scripts/save/stored_zip.gd")
	var bundle = preload("res://scripts/save/generation_bundle.gd")
	var entries: Dictionary = zip.decode(FileAccess.get_file_as_bytes(catalog.root.path_join(selected.reference.file))).entries
	var plain := preload("res://scripts/save/bounded_json.gd").new()
	var manifest: Dictionary = plain.decode(entries["manifest.json"]).value
	var record: Dictionary = manifest.records["base/automap"]
	var payload: Dictionary = plain.decode(entries[record.path]).value
	var row: Dictionary = payload.maps[payload.recency.back()]
	var route: Dictionary = row.routes.values()[0]
	var owner: RefCounted = h.core.automap
	h.check("unchanged native binding",true,owner.save_validate(payload).ok)
	var signature: String = route.route_compatibility
	route.route_compatibility = "0".repeat(64)
	h.check("changed portal under current ID",false,owner.save_validate(payload).ok)
	route.route_compatibility = signature
	route.destination.anchor[1] += 1.0
	h.check("forged exit before replacement",false,owner.save_validate(payload).ok)
	if not h.result().ok: return
	# Build a separate, internally consistent bundle in the disposable catalog.
	var label := "Wrong portal endpoint"
	var target: Dictionary = catalog.allocate(original.character,label).target
	manifest.identity = target.identity
	manifest.metadata.slot_name = label
	entries[record.path] = bundle.json_bytes(payload)
	record.bytes = str(entries[record.path].size())
	record.sha256 = bundle.digest(entries[record.path])
	entries["manifest.json"] = bundle.json_bytes(manifest)
	var bytes: PackedByteArray = zip.encode(entries).bytes
	var prepared: Dictionary = catalog.prepare(target,{"ok":true,"manifest":manifest,"bytes":bytes},{})
	h.check("isolated input prepared",true,prepared.ok)
	if not prepared.ok: return
	var file := FileAccess.open(prepared.path,FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()
	var committed: Dictionary = catalog.commit(target)
	catalog.settle()
	h.check("isolated damaged generation",true,committed.get("committed",false))
	if not h.result().ok: return
	var scope: String = h.core.gates.session
	var old: Dictionary = owner.selection_context()
	h.shell.pause()
	h.shell.render()
	var prior := still(h)
	await h.load_slot(target.identity)
	var refusal: Dictionary = h.core._receipts.get(h.core.last_intent.id,{}).get("result",{})
	h.observations.refusal = refusal
	h.check("explicit refusal preserves current session",true,refusal.get("kind")=="Failed" and h.core.gates.session==scope and still(h)==prior)
	if not h.result().ok: return
	await h.load_slot(original)
	h.check("exact repaired retry",true,h.core.snapshot().ready and h.core.gates.session!=scope and h.core.automap.memory.current().routes.size()==1 and h.outcomes.is_empty())
	h.check("outgoing selection expires",false,h.core.automap.edit_note(scope,old,"stale").ok)
