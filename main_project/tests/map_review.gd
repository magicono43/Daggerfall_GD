extends "res://tests/map_cases.gd"
const Pointer = preload("res://tests/pointer_focus_cases.gd")
## Short created-character course at the Gothway shop. Measurements exclude captures.
func run(h) -> bool:
	var v: Control = h.shell.place_map
	if h.map_review in ["tiles","tile-cost"]: return await _tiles(h,v)
	if h.map_review=="play": return await play(h,v)
	if h.map_review!="cost": return await h.map_factory.review(h,self)
	for cycle in 2:
		var stats := {"draws":0,"overlays":0}
		h.observations["cost"+str(cycle)] = stats
		var start := Time.get_ticks_usec()
		stats.open = _travel_edge(h,"opening"+str(cycle))
		h.check("first input",true,v.active() and not h.core.gates.simulation())
		if not h.result().ok: return false
		stats.viewport = v.get_viewport_rect().size
		stats.scale = v.canvas.scale
		v.surface.draw.connect(func(): stats.draws+=1)
		v.surface.overlay.draw.connect(func(): stats.overlays+=1)
		await h.host.get_tree().process_frame
		stats.first_frame = Time.get_ticks_usec()-start
		h.key(KEY_M,false)
		await h.frames(3)
		if v.sheet==-1:
			start = Time.get_ticks_usec()
			h.key(KEY_ENTER,true)
			stats.region = Time.get_ticks_usec()-start
			await h.host.get_tree().process_frame
			stats.region_frame = Time.get_ticks_usec()-start
			h.key(KEY_ENTER,false)
			await h.frames(3)
		h.check("Daggerfall",true,v.sheet==17 and v.pins.size()>500)
		if not h.result().ok: return false
		stats.dots = v.surface.dots.size()
		stats.pins = v.pins.size()
		var last := Time.get_ticks_usec()
		var lit: bool = v.surface.visible_flash
		stats.edges = []
		for phase in ["flash","pointer","idle"]:
			var gaps := []
			var motion_us := 0
			var draws := [stats.draws,stats.overlays]
			for i in (270 if phase=="flash" else 48):
				if phase=="pointer":
					var event := InputEventMouseMotion.new()
					event.position = v.surface.get_global_transform_with_canvas()*Vector2(105+i,65)
					event.global_position = event.position
					event.relative = Vector2.RIGHT
					var now := Time.get_ticks_usec()
					h.host.get_viewport().push_input(event,true)
					motion_us = maxi(motion_us,Time.get_ticks_usec()-now)
				await h.host.get_tree().process_frame
				var stamp := Time.get_ticks_usec()
				gaps.append(stamp-last)
				last = stamp
				if v.surface.visible_flash!=lit:
					stats.edges.append(stamp-start)
					lit = not lit
			gaps.sort()
			stats[phase] = [gaps[gaps.size()/2],gaps.back(),stats.draws-draws[0],stats.overlays-draws[1],motion_us]
		if cycle==0: await capture(h,"dense")
		if v.sheet!=-1: await press(h,KEY_ESCAPE)
		if not await _close(h,KEY_M): return false
		stats.retained = [v.get_child_count(),v.art.size(),v.planes.size(),v.pins.size(),Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)]
	return true

func _tap(h, code: Key) -> void:
	h.key(code,true)
	h.key(code,false)

func _phase(h, tag: String, keys: Array, frames: int) -> void:
	var stats := {"dispatch":0,"peak":0}
	var tree: SceneTree = h.host.get_tree()
	await tree.process_frame
	var stamp := Time.get_ticks_usec()
	if h.rendered:
		RenderingServer.frame_post_draw.connect(func(): stats.draw = Time.get_ticks_usec()-stamp,CONNECT_ONE_SHOT)
	for i in frames:
		if i<keys.size():
			_tap(h,keys[i])
			if keys[i]==KEY_V: h.shell.deliver_input()
			stats.dispatch = maxi(stats.dispatch,Time.get_ticks_usec()-stamp)
		await tree.process_frame
		var now := Time.get_ticks_usec()
		if i==0:
			stats.first = now-stamp
			if h.rendered: h.check(tag+" first draw",true,stats.has("draw"))
		stats.peak = maxi(stats.peak,now-stamp)
		stamp = now
	h.observations[tag] = stats

func _tiles(h, v: Control) -> bool:
	var climate: RefCounted = h.core.climate
	var world: RefCounted = h.core.world
	var prior: Dictionary = world._state.knowledge.duplicate(true)
	var timed: bool = h.map_review=="tile-cost"
	for sky in ["Sunny","Rain"]:
		# Arrange the daily choice only. TIME establishes the current environment.
		climate.retain_daily(world._state.weather,climate.view.group,sky,sky)
		if not climate.establish(world._scope): return false
		climate._present(h.core)
		await h.frames(8)
		h.check("committed "+sky,{"ok":true,"sky":sky},climate.outdoor_sky(world._scope,SITE))
		if timed: await _phase(h,sky+"-open",[KEY_V],5)
		elif not await _open(h,KEY_V,sky): return false
		h.check("fresh map "+sky,true,v.active() and v.surface.has_focus() and not h.core.gates.simulation() and v.model.get("site")==SITE and v.marker.get("kind")=="player" and v.marker.direction.dot(Vector2.LEFT)>0.99 and v.surface.center.distance_to(Vector2(318.6,-58.575))<0.08 and not v.detail)
		if not h.result().ok: return false
		if h.rendered:
			await Pointer.frame(h,sky+"-shop")
			verify_street(h,v,{"point":Vector2(313.6,-60.8)})
		if not await pond(h,v,sky,timed): return false
		var old: WeakRef = weakref(v.surface.camera)
		if timed:
			await _phase(h,sky+"-detail",[KEY_D],5)
		else:
			var before: Transform2D = v.surface.matrix
			if not await focus(h,v,sky): return false
			h.check("child return "+sky,before,v.surface.matrix)
		h.check("detail replaced tiles",true,v.detail and old.get_ref()==null)
		if not await samples(h,v,sky+"-detail"): return false
		await press(h,KEY_D)
		old = weakref(v.surface.camera)
		if timed: await _phase(h,sky+"-close",[KEY_V],5)
		elif not await _close(h,KEY_V): return false
		h.check("released "+sky,true,old.get_ref()==null and not v.active() and v.get_child_count()==0 and v.model.is_empty() and v.surface==null and h.core.gates.simulation() and world._state.knowledge==prior)
		if not h.result().ok: return false
	return true

func pond(h, v: Control, tag: String, timed := false) -> bool:
	var loc: Node = h.core.world._assembly()
	var grid: Dictionary = loc.registry.point_query("layout.inputs",{"op":"classic-grid","site":SITE})
	h.check("committed pond",true,grid.ok and grid.pixel==[109,159] and grid.blocks[9].id=="placement-00009" and grid.blocks[9].block=="packs/classic#block-0825" and grid.blocks[9].payload=="ed20123066be2bacfd882d56ab3a516f0fc916346b61a34000cbc085a82bb0ee" and v.model.placements[9].transform.origin.distance_to(Vector2(102.4,-307.2))<0.01)
	if not h.result().ok: return false
	var camera: Node2D = v.surface.camera
	var stats := {"draws":0,"textures":0,"layers":camera.get_child_count()}
	for layer in camera.get_children():
		stats.textures += layer.tiles.size()-layer.tiles.count(null)+1 # Includes palette.
		if timed: layer.draw.connect(func(): stats.draws+=1)
	h.observations[tag+"-layers"] = stats
	if timed: await _phase(h,tag+"-idle",[],48)
	var keys := []
	keys.resize(16)
	keys.fill(KEY_LEFT)
	for i in 25: keys.append(KEY_UP)
	if timed: await _phase(h,tag+"-pan",keys,43)
	else:
		for code in keys: _tap(h,code)
		await h.frames(3)
	h.check("pan to pond",true,v.surface.center.distance_to(Vector2(190.6,-258.575))<0.1)
	if not await samples(h,v,tag+"-basic"): return false
	if timed: await _phase(h,tag+"-zoom",[KEY_EQUAL],5)
	else:
		_tap(h,KEY_EQUAL)
		await h.frames(3)
	h.check("second scale",true,is_equal_approx(v.surface.zoom,1.05))
	if not await samples(h,v,tag+"-zoom"): return false
	_tap(h,KEY_E)
	await h.frames(3)
	h.check("transform only",true,camera==v.surface.camera and is_equal_approx(v.surface.angle,deg_to_rad(12)) and stats.draws==0)
	return await samples(h,v,tag+"-turn")

func samples(h, v: Control, tag: String) -> bool:
	var image: Image = await Pointer.frame(h,tag)
	var legacy: bool = h.map_review=="legacy"
	var enabled: bool = legacy or h.map_review=="installed"
	var ground := "26344a" if h.map_review in ["installed","disabled","legacy"] else "534a3c"
	var road_color := "776950" if legacy else "19cdd2"
	h.check(tag+" layers",2 if enabled else 1,v.surface.camera.get_child_count())
	var probes := {}
	h.observations[tag+"-samples"] = [v.canvas.scale,v.surface.matrix,probes]
	# Independent expected raw bytes and RGB. Ground slots cover 4x4 map pixels.
	for pair in [[30,4],[94,20],[95,149],[104,111],[105,238],[106,183],[108,21],[109,64],[110,64],[124,86],[155,147]]:
		var slot: int = pair[0]
		var placement: Dictionary = v.model.placements[10 if slot==155 else 9]
		var data: Dictionary = v.model.tiles[placement.tile]
		var top := Vector2i(slot%16,slot/16)*4
		var index := top.y*64+top.x
		# The adjacent block's record 19 has a partially covered edge.
		var center := Vector2(2.5,2.5) if slot==155 else Vector2(2,2)
		var clear := true
		var samples_per_axis := [2] if slot==155 else range(4)
		for y in samples_per_axis:
			for x in samples_per_axis:
				if data.pixels[index+y*64+x]!=0: clear = false
		h.check(tag+" clear "+str(slot),[pair[1],true],[data.ground[slot],clear])
		var road: bool = (pair[1]&63) in ([4,19,20,21,22] if legacy else [46,47,55])
		_pixel(h,v,image,probes,placement,Vector2(top)+center,str(slot),road_color if enabled and road else ground)
	var block: Dictionary = v.model.placements[9]
	var below := road_color if enabled and not legacy else ground
	for point in [[53,20,12,"457dc3"],[9,47,16,"557530"],[22,60,19,"453c28"],[46,22,250,"889475" if v.detail else below]]:
		h.check(tag+" structure code",point[2],v.model.tiles[block.tile].pixels[point[1]*64+point[0]])
		_pixel(h,v,image,probes,block,Vector2(point[0]+0.5,point[1]+0.5),"structure"+str(point[2]),point[3])
	return h.result().ok

func _pixel(h, v: Control, image: Image, probes: Dictionary, placement: Dictionary, pixel: Vector2, id: String, expected: String) -> void:
	var local: Vector2 = v.surface.matrix*(placement.transform*(pixel*1.6))
	var at := Vector2i(v.surface.get_global_transform_with_canvas()*local)
	h.check("unobscured "+id,true,Rect2(1,15,316,153).has_point(local) and v.surface.hit(local).is_empty() and local.distance_to(v.surface.matrix*v.marker.point)>7)
	if image==null: return
	if not Rect2i(Vector2i.ZERO,image.get_size()).has_point(at):
		h.check("on screen "+id,true,false)
		return
	var actual := image.get_pixelv(at).to_html(false)
	probes[id] = [at,actual]
	h.check("pixel "+id,expected,actual)

func play(h, v: Control) -> bool:
	if not await travel(h): return false
	h.key(KEY_M,true)
	h.shell.deliver_input()
	h.check("first paint overview",true,v.active() and v.sheet==-1 and v.surface.has_focus() and v.surface.visible_flash and v.surface.region_mask!=null and not v.buttons.has("world") and not v.buttons.find.visible)
	if not h.result().ok: return false
	var stamp := Time.get_ticks_msec()
	var edges := []
	var lit := true
	await Pointer.frame(h,"overview-first")
	h.key(KEY_M,false)
	var mask: Image = v.surface.region_mask.get_image()
	var correct := true
	var count := 0
	for y in 160:
		for x in 320:
			var expected: bool = v.planes.picker[320*(y+12)+x]==145
			if expected: count+=1
			if expected!=(mask.get_pixel(x,y).a>0.5): correct = false
	h.check("exact current region only",true,correct and count>0 and v.surface.hit(Vector2(54,56))==[v.frame.region])
	while v._ticks>0 and Time.get_ticks_msec()-stamp<5500:
		await h.host.get_tree().process_frame
		if lit!=v.surface.visible_flash:
			lit = not lit
			edges.append(Time.get_ticks_msec()-stamp)
			if edges.size()==1: await capture(h,"overview-off")
	h.observations.edges = edges
	h.check("real time identification",true,edges.size()==7 and not lit and v._ticks==0 and edges[0]>=400 and edges[-1]>=3300)
	if not h.result().ok: return false
	await press(h,KEY_ENTER)
	h.check("settled Enter opens regions",true,v.dialog.source=="regions")
	var cues: int = v.providers.creation_art.click_submissions
	await press(h,KEY_ENTER)
	h.check("region list one click",true,v.sheet>=0 and v.providers.creation_art.click_submissions==cues+1)
	if not h.result().ok: return false
	await press(h,KEY_ESCAPE)
	if not await pages(h,v): return false
	cues = v.providers.creation_art.click_submissions
	await click(h,v.buttons.at)
	h.check("silent At",cues,v.providers.creation_art.click_submissions)
	if not await current_region(h): return false
	h.check("region one click",cues+1,v.providers.creation_art.click_submissions)
	await capture(h,"bars")
	if not await edge_projection(h,v): return false
	var found: Array = v.pins.filter(func(row):return row.id==SITE)
	if found.is_empty(): return false
	var at := Vector2(70.5,53.5)
	await click(h,v.surface,at)
	if v.dialog.kind!="confirm": return false
	var late: Callable = v.dialog.entries[0].pressed.get_connections()[0].callable
	await click(h,v.dialog.entries[1])
	if late.is_valid(): late.call()
	h.check("No and late Yes leave no draft",true,v.dialog.layer.is_empty() and not v.destinations.preview().ok and h.core.travel._draft.is_empty())
	var clicks: int = v.providers.creation_art.click_submissions
	for group in ["dungeons","homes","temples","towns"]:
		await click(h,v.buttons[group])
		await capture(h,"filter-"+group)
	h.check("all four off, silent",true,v.surface.dots.is_empty() and v.pins.is_empty() and clicks==v.providers.creation_art.click_submissions)
	for group in ["dungeons","homes","temples","towns"]: await click(h,v.buttons[group])
	cues = v.providers.creation_art.click_submissions
	await press(h,KEY_F)
	h.check("Find one click",cues+1,v.providers.creation_art.click_submissions)
	if not h.result().ok or not is_instance_valid(v.dialog.editor): return false
	for down in [true,false]:
		var key := InputEventKey.new()
		key.keycode = KEY_M
		key.physical_keycode = KEY_M
		key.unicode = 109
		key.pressed = down
		h.host.get_viewport().push_input(key)
	await h.frames(2)
	h.check("Travel types in Find",true,v.dialog.editor.text=="m" and v.dialog.editor.caret_column==1)
	await press(h,KEY_BACKSPACE)
	h.check("edit normally","",v.dialog.editor.text)
	v.dialog.editor.text = "Burgley"
	await press(h,KEY_ENTER)
	if v.dialog.kind=="choices":
		await capture(h,"results")
		if v.dialog.picker!=null:
			await press(h,KEY_END)
			h.check("last result visible",true,v.dialog.entries.back().has_focus() and v.dialog.picker.scroll_index==maxi(0,v.dialog.rows.size()-9))
			await press(h,KEY_HOME)
			h.check("first result visible",true,v.dialog.entries[0].has_focus() and v.dialog.picker.scroll_index==0)
		await click(h,v.dialog.entries.front())
	h.check("pending Burgley",BURG,v._pending_site)
	await press(h,KEY_ESCAPE)
	await h.host.get_tree().create_timer(2.1,true,false,true).timeout
	h.check("no late preview",true,v.dialog.layer.is_empty() and not v.destinations.preview().ok and v._ticks==0 and h.core.travel._draft.is_empty())
	if not h.result().ok: return false
	await click(h,v.surface,Vector2(149,66),MOUSE_BUTTON_RIGHT)
	var motion := InputEventMouseMotion.new()
	motion.position = v.surface.get_global_transform_with_canvas()*Vector2(140,74)
	motion.relative = Vector2.ONE
	motion.global_position = motion.position
	motion.shift_pressed = true
	h.host.get_viewport().push_input(motion,true)
	await h.frames(2)
	h.check("Shift tracks pointer",true,v.surface.zoom==2 and v.surface.center.distance_to(Vector2(140,74))<1)
	var under: Array = v.surface.hit(Vector2(140,74))
	if not under.is_empty(): h.check("tracking updates title",v.region_name()+" : "+under[0].name,v.heading.text)
	await capture(h,"zoom")
	var zoom_center: Vector2 = v.surface.center
	await press(h,KEY_RIGHT)
	h.check("pan",true,v.surface.center.x>zoom_center.x)
	await press(h,KEY_HOME)
	h.check("recenter without top strip",true,v.surface.center==Vector2(160,80) and v.surface.zoom==1)
	await press(h,KEY_I)
	h.check("inspect without top strip",true,v.dialog.source=="picker")
	await press(h,KEY_ESCAPE)
	if not h.result().ok: return false
	cues = v.providers.creation_art.click_submissions
	await click(h,v.buttons.exit)
	h.check("Exit one click",cues+1,v.providers.creation_art.click_submissions)
	h.check("Exit restarts overview",true,v.sheet==-1 and v.surface.visible_flash)
	await click(h,v.surface,Vector2(54,56))
	if not await current_region(h): return false
	if not await focus(h,v,"world"): return false
	await press(h,KEY_ESCAPE)
	h.check("Back returns to overview",true,v.sheet==-1 and v.active())
	if not await _close(h,KEY_M) or not await _open(h,KEY_V,"town"): return false
	if not await focus(h,v,"town"): return false
	if not await _close(h,KEY_V): return false
	if not await travel_binding(h,v): return false
	if not await links(h,v): return false
	var town := preload("res://tests/settlement_cases.gd").new()
	await press(h,KEY_2)
	if not await town._trip(h,move,"building"): return false
	await h.frames(8)
	if not await admission(h): return false
	await press(h,KEY_V)
	var room: Control = h.shell.automap_view
	h.check("building map",true,room.active())
	if not h.result().ok: return false
	var center: Vector3 = room.center
	await press(h,KEY_T)
	h.check("entrance",true,v.active() and v.marker.get("kind")=="entrance" and v.model.site==SITE)
	await press(h,KEY_ESCAPE)
	h.check("return to building",true,room.active() and center==room.center)
	await press(h,KEY_V)
	return h.result().ok

func pages(h, v: Control) -> bool:
	var mask: Texture2D = v.surface.region_mask
	var pixel: int = v.planes.picker.find(129,12*320)
	h.check("four-page region available",true,pixel>=0 and pixel<172*320)
	if not h.result().ok: return false
	await click(h,v.surface,Vector2(pixel%320+0.5,pixel/320-12+0.5))
	h.check("page controls",true,v.sheet==1 and v.buttons.horizontal.visible and v.buttons.vertical.visible)
	if not h.result().ok: return false
	await click(h,v.surface,Vector2(120,62),MOUSE_BUTTON_RIGHT)
	var deadline: int = v._next_flash
	await click(h,v.buttons.horizontal)
	await click(h,v.buttons.vertical)
	h.check("southeast page",3,v.page)
	h.check("page keeps camera and cadence",true,v.surface.zoom==2 and v.surface.center.distance_to(Vector2(120,62))<2 and (v._next_flash==deadline or v._ticks<8))
	await press(h,KEY_W)
	h.check("overview reuse",true,mask==v.surface.region_mask and not v.buttons.horizontal.visible and not v.buttons.vertical.visible)
	h.check("unmapped mask leaves hits",true,not v.surface.player_mask(-1) and v.surface.region_mask==null and v.surface.hit(Vector2(54,56))==[v.frame.region])
	for sheet in [19,61]:
		var projected: Vector2 = v.Sheets.project(sheet,0,Vector2(105,187))
		h.check("special sheet round trip "+str(sheet),Vector2i(105,187),v.Sheets.inverse(sheet,0,projected))
	return h.result().ok

func edge_projection(h, v: Control) -> bool:
	# Controlled rendering only. No synthetic destination reaches WORLD or TIME.
	var saved: Array = v.pins
	var surface: Control = v.surface
	v.pins = [{"pixel":Vector2i(39,106),"type":0},{"pixel":Vector2i(39,106),"type":1},{"pixel":Vector2i(40,106),"type":2}]
	surface.project_pins()
	h.check("shared picker at edge",2,surface.hit(Vector2(0.5,0.5)).size())
	surface.magnify(2.0,Vector2.ZERO)
	h.check("adjacent at 2x",[v.pins[2]],surface.hit(Vector2(3,1)))
	h.check("outside sheet",[],surface.hit(Vector2(-0.1,1)))
	var image := await Pointer.frame(h,"edge")
	if image!=null:
		for x in 2:
			var point := Vector2i(surface.get_global_transform_with_canvas()*Vector2(x*2+1,1))
			var ink: Color = v.planes.colors[x*2]
			var sample := image.get_pixelv(point)
			h.check("edge center "+str(x),true,absf(sample.r-ink.r)+absf(sample.g-ink.g)+absf(sample.b-ink.b)<0.035)
	v.pins = saved
	surface.project_pins()
	surface.recenter()
	return h.result().ok

func travel_binding(h, v: Control) -> bool:
	var input: RefCounted = h.shell.action_input
	var controls: RefCounted = h.host.controller.controls
	var old: int = input.selected_controller
	input.connection_changed(88,true)
	input.select_controller(88)
	controls.begin()
	h.check("controller remap",true,controls.propose("travel","controller",0,{"kind":"button","code":JOY_BUTTON_RIGHT_SHOULDER}).ok and controls.apply().applied)
	await _pad(h,JOY_BUTTON_RIGHT_SHOULDER)
	h.check("opening release protected",true,v.active() and v.sheet==-1)
	if not h.result().ok: return false
	await _pad(h,JOY_BUTTON_A)
	h.check("confirm player region",17,v.sheet)
	await _pad(h,JOY_BUTTON_Y)
	h.check("controller List",true,v.dialog.source=="picker")
	await _pad(h,JOY_BUTTON_B)
	await _pad(h,JOY_BUTTON_RIGHT_SHOULDER)
	h.check("controller one level",true,v.active() and v.sheet==-1)
	await _pad(h,JOY_BUTTON_RIGHT_SHOULDER)
	h.check("controller close",false,v.active())
	controls.begin()
	h.check("restore binding",true,controls.reset_action("travel").ok and controls.apply().applied)
	input.select_controller(old)
	input.connection_changed(88,false)
	return h.result().ok

func links(h, v: Control) -> bool:
	# Attach a disposable earned entry to the created character's running
	# campaign. The real journal, provider and WORLD still attest every key.
	var runtime: RefCounted = h.core.quests
	var state := {}
	for instance in runtime._instances.values():
		if not instance.state.earned.is_empty():
			state = instance.state
			break
	h.check("campaign record",true,not state.is_empty() and not state.earned.has("9876"))
	if not h.result().ok: return false
	var site: Dictionary = h.core.world.discovery.site(runtime.scope,BURG)
	var message: Dictionary = state.earned.values()[0].duplicate(true)
	state.earned["9876"] = message
	state.journal.append("9876")
	for precision in ["exact","partial"]:
		message.link = {"site":BURG,"precision":precision,"pixel":site.pixel,"region":site.region,"building":[]}
		await press(h,KEY_K)
		var journal: Control = runtime.journal.view
		var key := ["active",state.instance,"9876"]
		for i in journal.keys.size():
			if journal.anchor()==key: break
			await press(h,KEY_DOWN)
		h.check("attested "+precision,true,journal.anchor()==key and h.core.provider.authorizes_map_link(runtime.journal.map_request(key)))
		if not h.result().ok: return false
		await press(h,KEY_M)
		h.check("focused link "+precision,true,v.active() and v.sheet==17)
		if not h.result().ok: return false
		if precision=="exact": h.check("direct preview",BURG,v.dialog.token.get("site"))
		else: h.check("clue only",true,v.dialog.kind=="missing" and not v.surface.visible_flash and not v.destinations.preview().ok)
		await press(h,KEY_ESCAPE)
		await press(h,KEY_M)
		h.check("return to same journal",true,journal.current() and journal.anchor()==key)
		await press(h,KEY_ESCAPE)
		if not h.result().ok: return false
	state.journal.erase("9876")
	state.earned.erase("9876")
	return h.result().ok

func focus(h, v: Control, tag: String) -> bool:
	var b: Button = v.buttons.detail if v.local else v.buttons.towns
	var at := b.get_global_rect().get_center()
	var ink := Color(v.settings.colors.ink)
	Pointer.move(h,at)
	await Pointer.inspect(h,b,tag+"-hover",false,ink,false)
	Pointer.edge(h,at,true)
	await Pointer.inspect(h,b,tag+"-down",false,ink)
	Pointer.edge(h,at,false)
	await Pointer.inspect(h,b,tag+"-click",false,ink)
	Pointer.move(h,Vector2(1,1))
	await Pointer.inspect(h,b,tag+"-out",false,ink)
	await press(h,KEY_TAB)
	var next: Control = v.get_viewport().gui_get_focus_owner()
	await Pointer.inspect(h,next,tag+"-keyboard",true,ink)
	Pointer.move(h,at,Vector2.ZERO)
	Pointer.edge(h,at,false)
	await Pointer.inspect(h,next,tag+"-synthetic",true,ink)
	Pointer.move(h,at)
	var input: RefCounted = h.shell.action_input
	var prior: int = input.selected_controller
	input.connection_changed(88,true)
	input.select_controller(88)
	var drift := InputEventJoypadMotion.new()
	drift.device = 88
	drift.axis_value = 0.02
	h.host.get_viewport().push_input(drift)
	await Pointer.inspect(h,next,tag+"-drift",false,ink)
	await _pad(h,JOY_BUTTON_X)
	var pad: Control = v.get_viewport().gui_get_focus_owner()
	if pad==v.surface:
		await _pad(h,JOY_BUTTON_X)
		pad = v.get_viewport().gui_get_focus_owner()
	await Pointer.inspect(h,pad,tag+"-pad",true,ink)
	input.select_controller(prior)
	input.connection_changed(88,false)
	var opener: Button = v.buttons.town if v.local else v.buttons.find
	await click(h,opener)
	h.check("child from "+tag,true,not v.dialog.layer.is_empty())
	await press(h,KEY_ESCAPE)
	await Pointer.inspect(h,opener,tag+"-return",true,ink)
	var list: Button = v.buttons.town if v.local else v.buttons.towns
	if not v.local:
		await click(h,list)
		await press(h,KEY_L)
	else: await click(h,list)
	await click(h,v.dialog.entries.back())
	await Pointer.inspect(h,list,tag+"-pointer-return",false,ink)
	return h.result().ok
