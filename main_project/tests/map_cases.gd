extends RefCounted
## DEV-014. Only the approach and setup use the crossing fixture.
const SITE := "packs/classic#place-04328"
const BURG := "packs/classic#place-04329"
const CITY := "packs/classic#place-05362"
const KEY := [SITE,SITE,"placement-00003","building-0014"]
const NAME := "First Class Supply Store"
const NOTE := "My supplies [1]"
var move := preload("res://tests/exterior_area_cases.gd").new()

class SheetCounter extends RefCounted:
	var source: RefCounted
	var reads := 0
	func sheet(id: String) -> Dictionary:
		reads += 1
		return source.sheet(id)

func _travel_edge(h, tag: String) -> Dictionary:
	var v: Control = h.shell.place_map
	var gates: RefCounted = h.core.gates
	var count := SheetCounter.new()
	count.source = v.providers.automap_art
	v.providers.automap_art = count
	var token: int = gates._next
	var generation: int = h.shell.windows.context_generation
	var start := Time.get_ticks_usec()
	h.key(KEY_M,true)
	h.shell.deliver_input()
	var elapsed := Time.get_ticks_usec()-start
	v.providers.automap_art = count.source
	var sample := {"us":elapsed,"sheets":count.reads,"canvas":is_instance_valid(v.canvas),
		"planes":not v.planes.is_empty(),"holds":gates._next-token,"stack_changes":h.shell.windows.context_generation-generation,
		"layers":h.shell.windows.layers().size(),"area":h.core.world.maps.context(gates.session).area}
	h.observations[tag] = sample
	return sample

const INDOORS := "You cannot travel while indoors."

func _preferences(v: Control) -> Array:
	return [v.preferences_scope,v.filters.duplicate(),v.trip_options.duplicate(),v.detail,v.local,v.locale]

func admission(h, wording := INDOORS) -> bool:
	var v: Control = h.shell.place_map
	var hud: Control = h.shell.gameplay_hud
	var travel: RefCounted = h.core.travel
	var art: RefCounted = v.providers.creation_art
	var notices: RefCounted = hud.notices
	var before := _preferences(v)
	var prior: String = h.shell.message
	var clicks: int = art.click_submissions
	var submitted: int = hud.submitted
	var serial: int = travel._serial
	var focus: Control = v.get_viewport().gui_get_focus_owner()
	var mouse := Input.mouse_mode
	var subscriptions: int = h.core.world.discovery.changed.get_connections().size()
	h.check("idle before indoor request",true,not v.is_processing() and h.core.gates.simulation())
	for i in 2:
		var state := _effects(h)
		var sample := _travel_edge(h,"indoor_"+str(i))
		h.check("no indoor art, view, layers or holds "+str(i),true,sample.area in ["building","dungeon"] and sample.sheets==0 and not sample.planes and not sample.canvas and sample.holds==0 and sample.layers==0 and sample.stack_changes==0)
		h.check("no owner, quote, preference or input changes "+str(i),true,state==_effects(h) and serial==travel._serial and travel._draft.is_empty() and not travel.active() and before==_preferences(v) and not v.is_processing() and v.destinations==null and v.get_viewport().gui_get_focus_owner()==focus and mouse==Input.mouse_mode)
		if not h.result().ok: return false
		h.key(KEY_M,true)
		h.shell.deliver_input()
		await h.frames(2)
		h.key(KEY_M,false)
		await h.frames(2)
		h.check("one submission per fresh press "+str(i),submitted+i+1,hud.submitted)
		if i==0: await capture(h,"indoor-"+sample.area)
	var rows: Array = [notices.current]+notices.queued
	var matches := rows.filter(func(n):return n.get("key")=="travel.indoors")
	h.observations.indoor_rows = rows.duplicate(true)
	h.check("localized, merged and silent",true,hud.visible and matches.size()==1 and matches[0].text==wording and matches[0].count==2 and matches[0].channel=="routine" and art.click_submissions==clicks and h.shell.message==prior)
	h.check("no lingering work",true,h.core.gates.gameplay_input() and not v.is_processing() and subscriptions==h.core.world.discovery.changed.get_connections().size())
	return h.result().ok

func dungeon(h) -> bool:
	if not await admission(h): return false
	var input: RefCounted = h.shell.action_input
	var controls: RefCounted = h.host.controller.controls
	var hud: Control = h.shell.gameplay_hud
	var prior: int = input.selected_controller
	input.connection_changed(88,true)
	input.select_controller(88)
	controls.begin()
	h.check("apply remapped Travel",true,controls.propose("travel","controller",0,{"kind":"button","code":JOY_BUTTON_RIGHT_SHOULDER}).ok and controls.apply().applied)
	if not h.result().ok: return false
	var count: int = hud.submitted
	await _pad(h,JOY_BUTTON_RIGHT_SHOULDER)
	h.check("controller Travel denied once",true,hud.submitted==count+1 and h.shell.windows.top().is_empty())
	controls.begin()
	h.check("return stock Travel",true,controls.reset_action("travel").ok and controls.apply().applied)
	input.select_controller(prior)
	input.connection_changed(88,false)
	await h.host.get_tree().create_timer(1.1,true,false,true).timeout
	h.check("real time scroll",true,hud.notices.scroll_fraction()>0 and hud.notices.scroll_fraction()<1)
	await h.host.get_tree().create_timer(1.0,true,false,true).timeout
	h.check("gameplay line expires",true,hud.notices.current.is_empty() and hud.notices.queued.is_empty())
	await press(h,KEY_V)
	h.check("local dungeon map unaffected",true,h.shell.automap_view.active())
	if not h.result().ok: return false
	await press(h,KEY_M)
	h.check("covered Travel unavailable",true,h.shell.automap_view.active() and h.shell.place_map.open(false).get("kind")=="unavailable" and hud.submitted==count+1)
	await press(h,KEY_V)
	return h.result().ok

func capture(h, tag: String) -> void:
	await h.frames(2)
	if h.rendered: await h.capture(h.host,tag)

func replace_session(h, identity: Dictionary) -> void:
	var previous: String = h.core.gates.session
	var hud: Control = h.shell.gameplay_hud
	var sent: int = hud.submitted
	await press(h,KEY_M)
	h.check("notice before replacement",sent+1,hud.submitted)
	if not h.result().ok: return
	await h.load_slot(identity)
	await h.frames(8)
	var rows: Array = [hud.notices.current]+hud.notices.queued
	h.check("retired notice and late delivery discarded",true,h.core.snapshot().ready and hud.scope!=previous and hud.scope==h.core.gates.session and not rows.any(func(n):return n.get("key")=="travel.indoors") and hud.notify(previous,{"key":"travel.indoors","context":"world-map","text":INDOORS})=="stale")
	if h.result().ok: await admission(h)

func denied_link(h, reader: Control, tag: String, wording := INDOORS, pointer := false) -> bool:
	var v: Control = h.shell.place_map
	var hud: Control = h.shell.gameplay_hud
	var state := _effects(h)
	var preferences := _preferences(v)
	var marker := [reader.tab,reader.anchor(),reader.query,reader.results,reader.offset,reader.layouts,reader._notice]
	var focus: Control = reader.buttons.map if pointer else reader.get_viewport().gui_get_focus_owner()
	var guard := [hud.submitted,h.core.gates._next,h.shell.windows.context_generation,h.core.travel._serial]
	var clicks: int = v.providers.creation_art.click_submissions
	if pointer:
		await click(h,reader.buttons.map)
	else:
		h.key(KEY_M,true)
		var first: Label = reader._map_notice
		h.key(KEY_M,true)
		h.check("held link retains a single line "+tag,true,is_instance_valid(first) and first==reader._map_notice)
		h.key(KEY_M,false)
	await capture(h,tag)
	var label: Label = reader._map_notice
	h.check("visible localized denial "+tag,true,reader.current() and is_instance_valid(label) and label.is_visible_in_tree() and label.text==wording and label.get_line_count()>=1 and label.size.y>=label.get_line_height()*label.get_line_count() and not hud.visible)
	h.check("same record and focus "+tag,true,marker==[reader.tab,reader.anchor(),reader.query,reader.results,reader.offset,reader.layouts,reader._notice] and focus.has_focus())
	h.check("silent and no hidden copy or map "+tag,true,clicks==v.providers.creation_art.click_submissions and guard==[hud.submitted,h.core.gates._next,h.shell.windows.context_generation,h.core.travel._serial] and not v.active() and v.destinations==null and h.core.travel._draft.is_empty() and preferences==_preferences(v) and state==_effects(h))
	return h.result().ok

## Begin may still be counting on the map. A closed map, refusal or
## exhausted bound without an observed handoff is a failure, not arrival.
func await_departure(h) -> bool:
	var v: Control = h.shell.place_map
	for i in 600:
		if h.core.travel.active() or not v.active() or not is_instance_valid(v.dialog.trip) or not v.dialog.trip.counting(): break
		await h.frames(1)
	h.check("observed handoff to TIME",true,h.core.travel.active())
	return h.core.travel.active()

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

func _open(h, code: Key, tag: String, enter_current := true) -> bool:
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
	if h.result().ok and code==KEY_M and enter_current: return await current_region(h)
	return h.result().ok

func current_region(h) -> bool:
	var v: Control = h.shell.place_map
	if v.destinations.region=="":
		if not v._ticks or not v.surface.has_focus(): await press(h,KEY_A)
		await press(h,KEY_ENTER)
	h.check("entered player region",true,v.sheet>=0 and v.destinations.region==v.frame.region)
	return h.result().ok

func accept_target(h, wait_for_flash := false) -> bool:
	var v: Control = h.shell.place_map
	if not v._pending_site.is_empty():
		h.check("target before child",true,v.surface.visible_flash and v.dialog.layer.is_empty() and h.core.travel._draft.is_empty())
		if wait_for_flash:
			await capture(h,"find-flash")
			var start := Time.get_ticks_msec()
			var phases := [true]
			while v.active() and not v._pending_site.is_empty() and Time.get_ticks_msec()-start<3500:
				await h.host.get_tree().process_frame
				if phases.back()!=v.surface.visible_flash: phases.append(v.surface.visible_flash)
			h.observations.find_ms = Time.get_ticks_msec()-start
			h.check("two lit phases",phases,[true,false,true,false])
		else: await press(h,KEY_ENTER)
	h.check("unquoted confirmation",true,v.dialog.kind=="confirm" and h.core.travel._draft.is_empty())
	if not h.result().ok: return false
	if wait_for_flash: await capture(h,"confirm")
	var start := Time.get_ticks_usec()
	h.key(KEY_Y,true)
	h.observations.first_quote_us = Time.get_ticks_usec()-start
	await h.frames(2)
	h.key(KEY_Y,false)
	await h.frames(2)
	h.check("one preview",true,v.dialog.kind=="preview" and v._pending_site.is_empty())
	return h.result().ok

func _close(h, code: Key) -> bool:
	var v: Control = h.shell.place_map
	var owner: WeakRef = weakref(v.canvas)
	var old: RefCounted = v.destinations
	if code==KEY_M and v.destinations.region!="" and v._origin_link.is_empty():
		await press(h,code)
		h.check("Travel returns one level",true,v.active() and v.sheet==-1 and v.surface.visible_flash)
		if not h.result().ok: return false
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
	if restored and not await journal_window(h): return false
	return await travel(h)

# Positive precision cases run from the installed Lantern quest and WORLD
# annotation courses. Ordinary map knowledge alone cannot attest a record.
func journal_window(h) -> bool:
	var c: RefCounted = h.core
	await press(h,KEY_K)
	var forged := {"session":c.gates.session,"character":c.saves.current_character(),"site":SITE,"precision":"exact"}
	h.check("no synthetic Journal provider",true,h.shell.windows.top().get("window")=="journal" and not c.provider.authorizes_map_link(forged) and not h.shell.open_map_link(c.provider,forged).ok)
	await press(h,KEY_ESCAPE)
	return h.result().ok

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
	if h.stage=="town-map":
		var visuals: RefCounted = h.core.civilians.visuals
		h.check("shop entry retires street visuals and targets",true,visuals.live.is_empty() and visuals._bindings.is_empty() and visuals._spare.is_empty())
	if not await admission(h): return false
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
	var sample := _travel_edge(h,"outdoor")
	h.observations.region_us = sample.us
	await h.frames(2)
	h.key(KEY_M,false)
	await h.frames(2)
	h.observations.region_map = [h.shell.windows.top().get("window"),v.frame,v.model.get("name"),v.marker,v.regions.size(),v.sheet,v.pins.size()]
	h.check("region normal input, stock pause",true,v.active() and not v.local and not h.core.gates.simulation())
	h.check("one admitted view reads world art",true,sample.area=="exterior" and sample.sheets>0 and sample.planes and sample.canvas and sample.holds==1 and sample.layers==1 and sample.stack_changes==1)
	if not h.result().ok: return false
	h.check("overview before region",true,v.sheet==-1 and v.pins.is_empty() and v.sheet_image==null and v.surface.visible_flash and sample.sheets==v.Sheets.ART.size()-1)
	if not h.result().ok or not await current_region(h): return false
	h.check("current region and known pin",true,v.sheet==17 and v.sheet_image!=null and v.pins.any(func(row):return row.id==SITE))
	if not h.result().ok: return false
	await capture(h,"regional")
	if h.stage in ["town-map","town-map-read"] and not await load("res://tests/fast_travel_cases.gd").new().quote_and_cancel(h): return false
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
	if not await accept_target(h): return false
	var result: Dictionary = v.destinations.preview()
	h.check("known destination only "+id,true,result.ok and result.site==id and result.origin==v.frame and not result.travel_ready and not h.core.travel.active() and v.dialog.kind=="preview")
	if not h.result().ok: return false
	await capture(h,"preview-"+id.get_slice("#",1))
	var at: Vector2 = v.surface.center
	if not v.dialog.token.ok:
		h.check("visible restriction",v.dialog.token.reason,v.dialog.trip.modal)
		await press(h,KEY_ESCAPE)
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
	await capture(h,"direct-confirm")
	if not await _preview(h,v,SITE): return false
	await click(h,v.buttons.towns)
	h.check("filter covers pins, picker and search",true,not v.destinations.search("Gothway Garden").rows.any(func(r):return r.id==SITE) and not v.pins.any(func(r):return r.id==SITE) and not v.destinations.choose(SITE,"pin").ok)
	if not h.result().ok: return false
	await press(h,KEY_L)
	h.check("manual picker obeys filter",true,v.dialog.kind=="choices" and not v.dialog.rows.any(func(row):return row.id==SITE))
	await press(h,KEY_ESCAPE)
	await press(h,KEY_F)
	v.dialog.editor.text = "Gothway Garden"
	await press(h,KEY_ENTER)
	h.check("filtered Find",true,not v.dialog.rows.any(func(row):return row.id==SITE) and not v.destinations.preview().ok)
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
	h.check("I'm At keeps selected region",20,v.sheet)
	await press(h,KEY_W)
	if not await current_region(h): return false
	h.check("regional return",17,v.sheet)
	h.check("no simulation, travel charge, RNG, lock or knowledge effects",true,state==_effects(h))
	return h.result().ok

func verify_street(h, v: Control, mark: Dictionary, shop := "be5518") -> void:
	var image: Image = h.host.get_viewport().get_texture().get_image()
	var matrix: Transform2D = v.surface.get_global_transform_with_canvas()*v.surface.matrix
	var expected := Color(shop)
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

# The map holds simulation still while the render targets are replaced.
# Check every lease against the same binding used by world interaction.
func _street_visuals(h, tag: String) -> Dictionary:
	var crowd: RefCounted = h.core.civilians
	var visuals: RefCounted = crowd.visuals
	var camera: Camera3D = h.shell.view_camera
	var leases := {}
	for actor: String in visuals.live:
		var item: Dictionary = visuals.live[actor]
		if not is_instance_valid(item.area) or not is_instance_valid(item.sprite): continue
		var area: Area3D = item.area
		var sprite: Sprite3D = item.sprite
		if not area.is_inside_tree() or area.get_world_3d()!=camera.get_world_3d(): continue
		if PhysicsServer3D.area_get_space(area.get_rid())!=camera.get_world_3d().space: continue
		var token: Dictionary = visuals.binding(area)
		if area.collision_layer!=h.core.interactions.TARGET_LAYER or token.get("actor")!=actor or not crowd.current(token): continue
		if sprite.get_parent()!=area or not sprite.is_visible_in_tree() or sprite.texture==null: continue
		leases[actor] = [area.get_instance_id(),sprite.get_instance_id(),token,area.global_position]
	h.observations[tag] = [camera.get_viewport().get_instance_id(),crowd.actors.size(),leases.size(),visuals._spare.size()]
	h.check(tag+" live civilian bindings",true,not leases.is_empty() and leases.size()==crowd.actors.size() and leases.size()==visuals._bindings.size())
	return leases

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
	var before := _street_visuals(h,"street_before")
	if h.rendered:
		var window: Window = h.host.get_window()
		var original := window.size
		var first: int = h.shell.view_camera.get_viewport().get_instance_id()
		window.size = Vector2i(1100,650)
		await h.frames(12)
		var resized: int = h.shell.view_camera.get_viewport().get_instance_id()
		h.check("resized world retains exact civilian leases",true,first!=resized and _street_visuals(h,"street_resized")==before)
		var zoom: float = v.surface.zoom
		await click(h,v.buttons.zoom_in)
		h.check("resized pointer hits zoom",true,v.surface.zoom>zoom)
		await capture(h,"map-resized")
		window.size = original
		await h.frames(12)
		h.check("restored world replaces resized target",true,h.shell.view_camera.get_viewport().get_instance_id()!=resized)
		await press(h,KEY_HOME)
	h.check("paused town map retains exact civilian leases",true,_street_visuals(h,"street_after")==before)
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
