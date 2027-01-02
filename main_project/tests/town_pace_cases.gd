extends "res://tests/town_night_cases.gd"
## DEV-014. Separate native departure, paced, visual and observer-free courses.
const Travel = preload("res://tests/fast_travel_cases.gd")
const SITE_ID := "packs/classic#place-04469"
const PIXEL := Vector2i(117,165)
var travel := Travel.new()

# Simulate an unavailable thread without adding a production setting.
class NoThread extends RefCounted:
	func start() -> bool: return false
	func shutdown() -> void: pass

func writer(h) -> void:
	if not await terrain._settle(h): return
	var c: RefCounted = h.core
	var w: RefCounted = c.world
	var frame: Dictionary = w.spatial.context(w._scope)
	var origin := {"id":frame.layout,"pixel":Vector2i(frame.pixel[0],frame.pixel[1])}
	var route := Travel.Route.calculate(origin,{"id":SITE_ID,"pixel":PIXEL},Travel.WALK,c.climate.policy,c.travel._sample,c.actors.definitions.content_ticket())
	h.observations.plan = [frame,w.discovery.site(w._scope,SITE_ID),route,Travel.funds(c)]
	h.check("remote known destination",true,w.discovery.exact(w._scope,SITE_ID) and not w.residency._window._slots.has(PIXEL) and route.ok)
	if not h.result().ok: return
	var elapsed := posmod(1066000-c.calendar.query().timestamp-route.duration_ms,86400000)
	if not Placed.new()._advance(h,elapsed,"departure"): return
	await h.frames(8)
	var slot: Dictionary = await h.save_named("Arkhope departure")
	h.check("native departure",true,not slot.is_empty())
	if h.result().ok: h.write(h.sandbox.path_join("crossing.json"),JSON.stringify({"mode":h.stage,"slot":slot}))

func _find(h) -> bool:
	var w: RefCounted = h.core.world
	var map: RefCounted = travel.map
	if not await map._open(h,KEY_M,"world"): return false
	var v: Control = h.shell.place_map
	if mode!="plain": h.check("controlled deficits",true,h.shell.ground.retry_activity().ok and travel._drain(h.core,"health") and travel._drain(h.core,"magicka"))
	if not h.result().ok: return false
	await map.press(h,KEY_F)
	h.check("Find",true,v.dialog.editor!=null and v.dialog.editor.has_focus())
	if not h.result().ok: return false
	logbook.find_native_focus = v.get_window().has_focus()
	v.dialog.editor.text = "Arkhope"
	await map.press(h,KEY_ENTER)
	if v.dialog.kind=="choices":
		var index: int = v.dialog.rows.map(func(row):return row.id).find(SITE_ID)
		h.check("exact search row",true,index>=0 and index<v.dialog.entries.size())
		if not h.result().ok: return false
		v.dialog.entries[index].grab_focus()
		await map.press(h,KEY_ENTER)
	if not await map.accept_target(h): return false
	var plan: Dictionary = w.crossing.travel_plan(SITE_ID,[PIXEL.x,PIXEL.y])
	var q: Dictionary = v.dialog.token
	h.observations.selection = [v.dialog.kind,q,plan,w.discovery.site(w._scope,SITE_ID),h.core.calendar.query()]
	h.check("checked paid cautious quote",true,v.dialog.kind=="preview" and q.get("ok",false) and q.site==SITE_ID and v.trip_options==Travel.WALK and q.gold>0 and q.funds>=q.gold and plan.ok)
	return h.result().ok

func run(h, identity: Dictionary) -> void:
	mode = variant(h)
	if mode=="restore":
		await _restore(h)
		return
	if mode=="plain":
		h.core.world.crossing.observer = Callable()
		h.host.get_tree().process_frame.disconnect(h._sample_frame)
	await _visit(h,identity)
	if mode=="plain": h.host.get_tree().process_frame.connect(h._sample_frame)

func _visit(h, identity: Dictionary) -> void:
	var loaded := Time.get_ticks_usec()
	await h.load_slot(identity)
	logbook.load_us = Time.get_ticks_usec()-loaded
	h.player = h.core.saves.current_character()
	h.check("exterior source",true,h.core.snapshot().ready and h.player==identity.character and h.core.world.outdoors())
	if not h.result().ok: return
	if h.shell.windows.top().get("window")=="pause": await h.resume_play()
	if h.rendered and h.shell._focus_hold!=0: h.shell.focus_changed(true)
	if not await terrain._settle(h): return
	h.check("destination outside initial window",false,h.core.world.residency._window._slots.has(PIXEL))
	if not h.result().ok: return
	if mode in ["day","installed","loose","invalid"]:
		if not Placed.new()._advance(h,55800000,"daylight"): return
		await h.frames(8)
	if mode in ["fallback","street-fallback"]: h.shell.dungeon_assembly.street_thread = NoThread.new()
	if await _find(h):
		await _arrive(h)
	if h.shell.place_map.active(): h.shell.place_map.close()
	if not h.result().ok: return
	var r: RefCounted = h.core.world.residency
	if mode=="retry":
		var slot: Dictionary = await h.save_named("Settled Arkhope")
		h.check("settled slot",true,not slot.is_empty())
		if h.result().ok:
			h.write(h.sandbox.path_join("settled.json"),JSON.stringify({"slot":slot,"funds":Travel.funds(h.core),"point":_position(h),"time":h.core.calendar.query().timestamp}))
	var root_ids := []
	for job: Dictionary in r._jobs.values(): root_ids.append(job.unit.root.get_instance_id())
	await h.return_title()
	await h.frames(4)
	h.check("retired loose and stock presentation",true,r._jobs.is_empty() and r._shared.is_empty() and root_ids.all(func(id):return not is_instance_id_valid(id)) and _lamps(h)==[0,0] and not h.core.travel.active() and h.core.climate.view.is_empty())
	if mode=="warm" and h.result().ok:
		h.observations.first_visit = logbook
		await get_script().new()._repeat(h,identity)

func _restore(h) -> void:
	var expected: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(h.sandbox.path_join("settled.json")))
	await h.load_slot(expected.slot)
	var w: RefCounted = h.core.world
	h.check("rebuilt exterior before play",true,w.outdoors() and w.playable(w._scope) and w.residency.ready(_position(h)) and not h.core.travel.active())
	if not h.result().ok: return
	h.check("no paid trip replay",true,Travel.funds(h.core)==expected.funds and abs(h.core.calendar.query().timestamp-expected.time)<60000 and str(_position(h))==expected.point)
	if h.shell.windows.top().get("window")=="pause": await h.resume_play()
	if not await _stable(h,"restored"): return
	h.check("restored registered inn",true,w.residency._jobs.size()==9 and _lamps(h)==[37,37] and w.residency._jobs[SITE_ID+"/placement-00005"].unit.doors.has("rmb-00005-0001-record-00104-11"))
	await h.return_title()

func _repeat(h, identity: Dictionary) -> void:
	mode = "revisit"
	await _visit(h,identity)

const Pace = preload("res://tests/town_pace_probe.gd")
var logbook := {}
var departures := []
var arrivals := []
var paid_time := 0

func _commit(change: Dictionary) -> void:
	if change.reason=="travel": paid_time += change.new-change.old

func _depart(event: Dictionary) -> void:
	if probe!=null: probe.stamp("departed")
	departures.append(event)

func _finish(event: Dictionary,h) -> void:
	if probe!=null: probe.stamp("finished")
	arrivals.append([event,h.core.calendar.committed_ms(h.core.gates.session),_position(h),h.core.gates.gameplay_input()])

func _land(event: Dictionary,h) -> void:
	if not event.ok:
		logbook.refusal = event
		return
	if probe!=null: probe.stamp("landed")
	logbook.landed = [event,_position(h),h.core.world.residency._jobs.keys()]

func _reveal(h) -> void:
	if logbook.has("reveal") or h.core.travel.phase()!="fade" or h.shell._arrival_cover.color.a>=1.0: return
	var c: RefCounted = h.core
	var w: RefCounted = c.world
	logbook.reveal = {"clock":c.calendar.committed_ms(w._scope),"pose":_position(h),"sky":c.climate.view.duplicate(true),
		"controlled":c.gates.gameplay_input(),"playable":w.playable(w._scope),"people":c.civilians.actors.size(),
		"lights":_lamps(h),"pixel":w.spatial.point().pixel,"facing":h.shell.view.facing}
	if mode=="visual": h._read_frame("first-exposed")

func _lamps(h) -> Array:
	var count := 0
	var lit := 0
	for link in h.core.climate.lamps_changed.get_connections():
		var node: Object = link.callable.get_object()
		if node is OmniLight3D and node.is_inside_tree():
			count += 1
			if node.is_visible_in_tree(): lit += 1
	return [count,lit]

func _open_window(h,label: String) -> void:
	if mode in ["plain","visual"]: return
	probe = Pace.new()
	probe.begin(h,label)

func _close_window(h,label: String) -> void:
	if probe!=null:
		logbook[label] = probe.finish(h)
		probe = null

func _check_stages(h, report: Dictionary, count: int) -> void:
	var fallback := mode in ["fallback","street-fallback"]
	var workers := []
	var activated := []
	var slices := {}
	var bounded := true
	for row in report.stages:
		if row[1]=="activate": activated.append(row[0])
		if row[1] in ["rmb","models"]:
			workers.append(row[0])
			bounded = bounded and row[6][2]!=report.main and row[6][3]<=1152*1024
		if row[1] in ["records","block","flats","scenery","ground","nature","doors","register","activate"]:
			if slices.has(row[4]): bounded = false
			slices[row[4]] = row[1]
	var ordered := activated.duplicate()
	ordered.sort()
	h.check("ordered street installation",true,activated==ordered and activated.size()==count and bounded)
	h.check("real worker or forced fallback",true,workers.size()==(0 if fallback else count*2) and report.stages.filter(func(row):return row[1]=="fallback").size()==(count if fallback else 0))
	if not fallback:
		h.check("mailbox drained",0,h.shell.dungeon_assembly.street_thread.count())
		h.check("only exterior records and door geometry delivered",count,report.compact_streets)

# Outside the timing windows only. Verify complete triangle order, including
# terrain cutouts and the separate, replaceable street patches.
func _terrain_faces(surface: RefCounted) -> bool:
	var expected := PackedVector3Array()
	if surface.mesh.get_surface_count(): expected = surface.mesh.get_faces()
	for patch: MeshInstance3D in surface.street_floors.values():
		# Street patches have always appended the unsnapped source vertices.
		var arrays := patch.mesh.surface_get_arrays(0)
		for index: int in arrays[Mesh.ARRAY_INDEX]: expected.append(arrays[Mesh.ARRAY_VERTEX][index])
	return expected == surface.bed.get_faces()

func _compare_streets(h,label: String) -> void:
	if mode=="plain": return
	var rows := []
	for job: Dictionary in h.core.world.residency._jobs.values():
		var faces := PackedByteArray()
		for body: StaticBody3D in job.unit.bodies:
			for shape in body.get_children():
				if shape is CollisionShape3D and not shape.disabled and shape.shape is ConcavePolygonShape3D:
					faces.append_array(shape.shape.get_faces().to_byte_array())
		rows.append([job.area.id,job.unit.measured.triangles,job.unit.measured.geometry_instances,job.unit.doors.keys(),job.unit.street_tiles.hex_encode(),preload("res://scripts/data/actor_input_formats.gd").sha256(faces)])
		if mode.begins_with("street"):
			var art: RefCounted = job.unit.root.get_meta("exterior_art")
			var border := 0
			for batch in art.scenery:
				for item in batch.items:
					if item.id.begins_with("border-") and item.record==3 and batch.view.is_inside_tree(): border += 1
			h.check("winning border on "+job.area.id,96,border)
	logbook[label] = rows

# The same owner resolves the declared Gothway store before generating
# other buildings. A changed detached guard must never reach the worker.
func _check_declared(h) -> void:
	var host: Node = h.shell.dungeon_assembly
	var registry: RefCounted = host.registry
	var area := {"site":"packs/classic#place-04328","placement":"placement-00003"}
	var grid: Dictionary = registry.point_query("layout.inputs",{"op":"classic-grid","site":area.site})
	h.check("declared site",true,grid.ok)
	if not grid.ok: return
	var placement: Dictionary = grid.blocks.filter(func(b): return b.id==area.placement)[0]
	var dispatch: Dictionary = host.layouts.street_source(registry,area,placement,grid.version)
	var unit: Dictionary = registry.point_query("layout.inputs",area.merged({"op":"classic-unit"}))
	h.check("cooperative declared winner",true,dispatch.ok and dispatch.get("cooperative",false) and unit.ok)
	if not h.result().ok: return
	var selected: Array = unit.doorways.interiors.filter(func(room): return room.building=="building-0014")
	h.check("one guarded store",true,selected.size()==1 and selected[0].id=="general-store" and unit.doorways.links.any(func(link): return link.id=="shop-east" and link.interior=="general-store"))
	var job: Dictionary = h.core.world.residency._jobs.values().front()
	var changed: Dictionary = job.block.merged({"payload":"incorrect"},true)
	var refused: Dictionary = host.layouts.street_source(registry,job.area,changed,job.grid_version)
	logbook.guard_refusal = refused
	h.check("changed input refused with source",true,not refused.ok and refused.source==job.area.site and refused.record==job.area.placement and refused.provider=="classic" and registry.content_ticket()==job.lease.content)

func _arrive(h) -> void:
	var c: RefCounted = h.core
	var w: RefCounted = c.world
	var t: RefCounted = c.travel
	var v: Control = h.shell.place_map
	var q: Dictionary = v.dialog.token
	var selection: RefCounted = v.destinations
	var balance := Travel.funds(c)
	var started: int = c.calendar.committed_ms(w._scope)
	var target_time: int = started+q.minutes*60000
	h.observations.course = logbook
	h.observations.placements = []
	logbook.environment = [RenderingServer.get_video_adapter_name(),RenderingServer.get_current_rendering_driver_name(),
		RenderingServer.get_current_rendering_method(),h.host.get_window().size,h.shell.view_camera.get_viewport().size,
		Engine.max_fps,DisplayServer.window_get_vsync_mode(),Engine.physics_ticks_per_second,mode]
	if mode=="visual": await h.capture(h.host,"quote")
	# The generic crossing observer writes a progress marker on completion.
	w.crossing.finished.disconnect(h._finished)
	w.crossing.finished.connect(_land.bind(h))
	t.departed.connect(_depart)
	t.finished.connect(_finish.bind(h))
	c.calendar.committed.connect(_commit)
	_open_window(h,"trip")
	if h.rendered: RenderingServer.frame_post_draw.connect(_reveal.bind(h))
	var serial: int = c.placement.placement_serial()
	if mode=="retry":
		fault = "registration"
		w.residency._observer = _admit
	if probe!=null: probe.stamp("begin")
	h.key(KEY_B,true)
	h.shell.deliver_input()
	h.key(KEY_B,false)
	await travel.map.await_departure(h)
	h.check("exclusive single payment",true,t.active() and not c.gates.gameplay_input() and c.gates.blocked("save") and not t.begin(selection,q.revision,true).ok)
	if mode=="retry":
		for tick_index in 360:
			if t.failed() or not t.active(): break
			await h.frames(1)
		w.residency._observer = Callable()
		await h.frames(2)
		var top: Dictionary = h.shell.windows.top()
		logbook.recovery = [top,t.projection(),w.residency._jobs.keys(),_lamps(h)]
		h.check("covered registration refusal",true,t.failed() and top.get("data",{}).get("reason")=="travel" and c.gates.blocked("save") and not c.gates.simulation() and logbook.get("refusal",{}).get("reason","").contains("Unregistered live geometry"))
		h.check("paid once, no premature placement or lights",true,Travel.funds(c)==balance-q.gold and paid_time==q.minutes*60000 and c.placement.placement_serial()==serial and _lamps(h)==[0,0] and w.residency._jobs.is_empty() and w.residency._shared.is_empty())
		if h.result().ok:
			h.shell.recovery._retry(top,false)
			h.shell.recovery._retry(top,false)
	var phases := {}
	for i in 720:
		if not t.active() or t.failed(): break
		phases[t.phase()] = phases.get(t.phase(),0)+1
		await h.frames(1)
	logbook.end = [t.projection(),w.crossing.phase(),phases,departures,arrivals,paid_time,c.gates._holds.duplicate(true)]
	if h.rendered: RenderingServer.frame_post_draw.disconnect(_reveal.bind(h))
	w.crossing.finished.disconnect(_land.bind(h))
	w.crossing.finished.connect(h._finished)
	t.departed.disconnect(_depart)
	t.finished.disconnect(_finish.bind(h))
	c.calendar.committed.disconnect(_commit)
	h.check("completed under gate",true,not t.active() and departures.size()==1 and arrivals.size()==1 and not arrivals[0][3] and arrivals[0][0].kind=="arrived" and c.gates.gameplay_input())
	if not h.result().ok:
		_close_window(h,"arrival")
		return
	var start := _position(h)
	var face: Vector2 = h.shell.view.facing
	var walk: bool = mode!="still"
	if probe!=null:
		probe.name = "prompt" if walk else "still"
		if walk:
			probe.start_pose = start
			probe.stamp("W")
	if walk and mode!="visual": h.key(KEY_W,true)
	var pools: Dictionary = c.actors.vital_projection(w._scope,c.player_actor)
	h.check("fare and elapsed once",true,Travel.funds(c)==balance-q.gold and paid_time==q.minutes*60000 and arrivals[0][1]==target_time and t.fare._pending.is_empty() and c.items.money._receipts.is_empty())
	h.check("one refill and checkpoint",true,phases.get("refill")==1 and phases.get("checkpoint")==1 and ["health","fatigue","magicka"].all(func(pool):return pools.current[pool]==pools.maximum[pool]))
	h.check("stale controls",true,not t.retry(h.shell.recovery,departures[0].id) and not t.begin(selection,q.revision,true).ok)
	h.check("Arkhope landing",true,w.presence(w._scope).town==SITE_ID and arrivals[0][0].site==SITE_ID and w.playable(w._scope))
	var day := mode in ["day","installed","loose","invalid"]
	var expected_hour: int = {"installed":16,"loose":15,"invalid":16}.get(mode,17)
	var lit := not day or mode=="loose"
	var sky: Dictionary = c.climate.view
	h.check("winning climate and schedule",true,sky.daylight==day and sky.city_lights==lit and sky.hours[2]==expected_hour and sky.region=="packs/classic#region-17" and sky.season=="winter")
	h.check("south approach",true,arrivals[0][0].placement.marker=="south-approach" and start.distance_to(Vector3(6502.4,156.91,5828.9))<0.03 and absf(face.x)<0.01)
	h.check("two required blocks at release",true,w.residency._jobs.size()==2 and _lamps(h)==[8,8 if lit else 0])
	logbook.start = [start,face,c.calendar.query(),c.climate.view.duplicate(true),_lamps(h),pools]
	if h.rendered:
		var first: Dictionary = logbook.get("reveal",{})
		h.check("lighting ready at reveal",true,first.get("lights")==[8,8 if lit else 0] and first.sky.weather==sky.weather and first.sky.daylight==day)
		h.check("exposed at endpoint",true,not first.is_empty() and first.playable and not first.controlled and first.clock==target_time and first.pixel==[117,165] and first.pose==start)
	if mode=="visual":
		if h.rendered: await h.capture(h.host,"arrival")
		h.key(KEY_W,true)
	await h.frames(90)
	if walk: h.key(KEY_W,false)
	await h.frames(330)
	logbook.after = [_position(h),_lamps(h),c.civilians.actors.size(),w.residency._stationary,w.residency._window.pending()]
	_close_window(h,"arrival")
	if walk: h.check("input moved player",true,start.distance_to(_position(h))>0.1)
	if not h.result().ok: return
	if not await terrain._settle(h) or not await _settle_streets(h,"settled"): return
	h.check("no missing optional work",true,w.residency._jobs.size()==8 and _lamps(h)==[36,36 if lit else 0] and not w.residency._window.pending())
	var triangles := 0
	var instances := 0
	for job: Dictionary in w.residency._jobs.values():
		var work: Dictionary = job.unit.measured
		triangles += work.triangles
		instances += work.geometry_instances
		h.check("one sliced block "+job.area.id,true,work.unique_block_decodes==1 and work.blocks==1 and work.street_steps>=3 and job.unit._viewport==null)
	h.check("full collision and visuals",[20145,184],[triangles,instances])
	if logbook.has("arrival"):
		var ticks: Array = logbook.arrival.ticks
		h.check("no streaming hold in street lookahead",false,ticks.any(func(row):return row[0]!="trip" and row[11]))
		var marks: Dictionary = logbook.arrival.marks
		h.check("registered before pose and release",true,marks.travel_collision[3]==2 and marks.travel_collision[0]<=marks.travel_pose[0] and marks.travel_pose[0]<=marks.landed[0] and marks.landed[0]<=marks.finished[0] and marks.finished[0]<=marks.release[0])
		if mode!="retry":
			var work: Dictionary = logbook.arrival.terrain
			h.check("one terrain window",true,work.builds==9 and work.installed==9 and work.decorated==9 and work.shed==0)
		if walk: h.check("accepted W and moved",true,logbook.arrival.marks.has("accepted") and logbook.arrival.marks.has("movement"))
	if mode=="visual" or not h.rendered:
		for surface: RefCounted in w.residency._window.coverage.active.values():
			h.check("terrain matches rendered faces "+str(surface.pixel),true,_terrain_faces(surface))
	if not day: h.check("night population",0,c.civilians.actors.size())
	if mode=="day":
		if h.rendered: h.check("both landing civilians ready at reveal",2,logbook.reveal.people)
		h.check("daylight population fills during prompt",24,logbook.after[2])
		h.check("population finished preparing",false,c.civilians.visuals.preparing())
	if logbook.has("arrival") and mode!="retry": _check_stages(h,logbook.arrival,8)
	_compare_streets(h,"street_output")
	logbook.blocks = w.residency._districts(PIXEL)[0].blocks
	logbook.landscape = _landscape(h)

	await _hold(h,"arrival_hold")
	if h.result().ok: await _walk_lane(h)

func _stable(h,tag: String) -> bool:
	var r: RefCounted = h.core.world.residency
	for i in 450:
		if not r._window.pending() and r._stationary.size()==r._jobs.size() and r._jobs.values().all(func(j):return j.phase=="ready"): break
		await h.frames(1)
	var serial: int = r.revision
	await h.frames(12)
	h.check(tag+" stable",true,not r.waiting() and not r._window.pending() and r._window.coverage.display._pending.is_empty() and r.revision==serial and r._stationary.size()==r._jobs.size() and r._stationary.keys().all(func(id):return r._usable(id)))
	return h.result().ok

func _hold(h,label: String) -> void:
	if not h.rendered: return
	if mode=="visual":
		await h.capture(h.host,label)
	elif mode!="plain":
		var sample: Dictionary = await Sampler.measure(h.shell.view_camera.get_viewport())
		logbook[label] = sample
		h.check(label+" fresh complete hold",true,sample.ok)

func _stride(h,label: String,yaw: float,z: float) -> void:
	if probe!=null: probe.name = label
	await Turn.new()._turn(h,yaw,0)
	var start := _position(h)
	h.key(KEY_W,true)
	for i in 200:
		await h.frames(1)
		if (z-start.z)*(_position(h).z-z)>=0: break
	h.key(KEY_W,false)
	await h.frames(8)
	var end := _position(h)
	logbook[label] = [start,end,h.shell.view.facing,h.core.world.residency._jobs.keys()]
	h.check(label+" held W",true,absf(end.z-z)<0.2 and absf(end.x-start.x)<0.1 and not h.core.world.residency.waiting())

# Mod cases only. Keep instance IDs across retirement, never the resources.
func _floor_textures(h, job: Dictionary) -> Array:
	var art: RefCounted = job.unit.root.get_meta("exterior_art")
	var textures := []
	var valid: bool = art._content==job.lease.content and art._season==h.core.climate.view.season and art.selection==art._select(art._season)
	for floor_: Dictionary in art.floors:
		var node: MeshInstance3D = floor_.node
		var binding: Dictionary = art._av._bindings[node.get_instance_id()]
		for i in floor_.records.size():
			var material: StandardMaterial3D = node.get_surface_override_material(i)
			var texture := material.albedo_texture
			valid = valid and material!=binding.originals[i] and texture==binding.originals[i].albedo_texture
			textures.append(texture.get_instance_id())
	logbook.get_or_add("uploads",[]).append([job.lease.assignment,art._content,art._season,art.selection.ground,textures.size()])
	h.check("assignment uses current ground once",true,valid and not textures.is_empty())
	return textures

func _walk_lane(h) -> void:
	var w: RefCounted = h.core.world
	var r: RefCounted = w.residency
	var reach: float = h.shell.ground.exterior_reach(h.core.gates.intended_rate/float(Engine.physics_ticks_per_second))
	var edge: float = 5625.6+r.SIGHT+Loc.Streets.TILE+reach
	var south := edge+3.0
	var north := edge-3.0
	logbook.edge = [edge,reach]
	if not await terrain._place(h,6502.4,south,0) or not await _stable(h,"lane"): return
	var count: int = r._jobs.size()
	var revision: int = r.revision
	var serial: int = r._window._serial
	h.check("eight blocks before sight edge",8,count)
	if not h.result().ok: return
	await _hold(h,"lane_south")
	_open_window(h,"control")
	await h.frames(72)
	await _stride(h,"north",0,north)
	if h.result().ok and await _stable(h,"first"):
		h.check("four new registered blocks",12,r._jobs.size())
		var lease: Dictionary = r._jobs[SITE_ID+"/placement-00009"].lease.duplicate(true)
		var old: int = r._jobs[lease.id].unit.root.get_instance_id()
		var uploads := _floor_textures(h,r._jobs[lease.id]) if mode in ["installed","loose","invalid"] else []
		if probe!=null: probe.name = "turn"
		for yaw in [-90,0,90,0]:
			await Turn.new()._turn(h,yaw,4)
			await h.frames(22)
		await _stride(h,"south",180,south)
		if not uploads.is_empty(): h.check("retired floor uploads",false,uploads.any(func(id):return is_instance_id_valid(id)))
		h.check("retired northern row",true,r._jobs.size()==count and not r._jobs.has(lease.id) and not is_instance_id_valid(old))
		if h.result().ok:
			await _stride(h,"repeat",0,north)
			if h.result().ok and await _stable(h,"second"):
				r.admit(lease,false)
				if not uploads.is_empty(): _floor_textures(h,r._jobs[lease.id])
				h.check("fresh active lease ignores late refusal",true,r._jobs.size()==12 and r._usable(lease.id) and r._jobs[lease.id].lease!=lease)
	h.check("no terrain turnover",true,r._window._serial==serial and r._window._center==PIXEL and w.spatial.point().pixel==[117,165])
	_close_window(h,"lane_trace")
	h.check("only four admit, drop and return",revision+12,r.revision)
	if logbook.has("lane_trace"):
		_check_stages(h,logbook.lane_trace,8)
		_compare_streets(h,"lane_output")
		h.check("street work alone",true,logbook.lane_trace.terrain.get("builds",0)==0 and not logbook.lane_trace.ticks.any(func(row):return row[11] or row[14]>0 or row[16]>0 or row[17]>0))
	if not h.result().ok: return
	await _hold(h,"lane_north")
	if not await terrain._place(h,6427.24,5683.85,-148.3) or not await _stable(h,"inn"): return
	var nearest := INF
	var door := {}
	for job: Dictionary in r._jobs.values():
		for id: String in job.unit.doors:
			var link: Dictionary = job.unit.doors[id].link.exterior
			var target: Vector3 = job.unit.root.global_position+link.position-w.spatial.translation
			var dist := target.distance_to(_position(h))
			if dist<nearest:
				nearest = dist
				door = {"id":id,"target":target,"normal":link.normal,"job":job.area.id}
	logbook.inn = [door,_position(h),h.shell.view.facing,_lamps(h)]
	h.check("The Devil's Barbarian and nine streets",true,r._jobs.size()==9 and door.get("id")=="rmb-00005-0001-record-00104-11" and _lamps(h)[0]==37)
	if door.is_empty():
		h.check("inn approach",true,false)
		return
	if h.rendered and mode not in ["plain","visual"]:
		var boards := 0
		var lamps_in_view := 0
		for job: Dictionary in r._jobs.values():
			for node: Node3D in job.unit.root.find_children("*","Node3D",true,false):
				if node is Boards:
					board_ids.append(node.get_instance_id())
					boards += node._instances.size()
				if node is OmniLight3D and node.is_visible_in_tree() and h.shell.view_camera.is_position_in_frustum(node.global_position):
					lamps_in_view += 1
		logbook.inn_resident = [boards,board_ids.size(),lamps_in_view,r._jobs.keys()]
	_open_window(h,"inn")
	if probe!=null: probe.watch_boards(board_ids)
	await h.frames(60)
	var initial := _position(h)
	h.key(KEY_W,true)
	await h.frames(60)
	h.key(KEY_W,false)
	await h.frames(8)
	h.check("same-pixel inn walk",true,_position(h).distance_to(initial)>3.0 and r._window._serial==serial)
	for yaw in [30,-148.3,30,-148.3]:
		await Turn.new()._turn(h,yaw,1.2)
		await h.frames(24)
	_close_window(h,"inn_trace")
	logbook.inn_clock = h.core.calendar.query().calendar
	logbook.inn_view = [_position(h),_landscape(h),_lamps(h)]
	await _hold(h,"trees")
	if not h.result().ok: return
	var point: Vector3 = door.target+door.normal*1.7
	if not await terrain._place(h,point.x,point.z,0): return
	h.aim(door.target+w.spatial.translation)
	await h.frames(6)
	var controls := preload("res://tests/exterior_area_cases.gd").new()
	await controls._press(h,KEY_3)
	await h.frames(65)
	h.check("door surface",door.id,h.core.interactions.target().get("target",{}).get("id",""))
	if not h.result().ok: return
	var info := await controls._click_entrance(h)
	logbook.info = [info,_position(h),h.shell.view.facing]
	h.check("Info hit",true,info.kind=="handled" and not info.get("reason","").is_empty() and w.outdoors() and not w.crossing.busy())
	if mode=="visual" and h.rendered: await h.capture(h.host,"info")
	if mode.begins_with("street"): _check_declared(h)
	if mode in ["installed","loose","invalid"]:
		var elapsed: int = 960*60000-h.core.calendar.query().timestamp%86400000
		if not timer._advance(h,elapsed,"16h"): return
		await h.frames(10)
		logbook.later = [h.core.climate.view.duplicate(true),_lamps(h)]
		h.check("live lights after 16h",true,h.core.climate.view.city_lights and _lamps(h)[0]>0 and _lamps(h)[0]==_lamps(h)[1])
