extends RefCounted
## Created player, ordinary arch activation and input. Only stage the short approaches.
const Terrain = preload("res://tests/terrain_play_cases.gd")
const Areas = preload("res://tests/exterior_area_cases.gd")
const Geo = preload("res://scripts/data/geography_inputs.gd")
const PH := "packs/classic#place-04310"
const Fixtures = preload("res://tests/ph_music_fixtures.gd")
var t: RefCounted
var doors: RefCounted
var core: RefCounted
var music: Node
var playback: Node
var terrain := Terrain.new()
var probes := false
var changes := 0
var prior := 0
var phase := "admission"
var windows := {}
var feeds := {}

func _feed(usec: int, frames: int) -> void:
	var row: Array = feeds.get(phase,[0,0,0,0])
	row[0] += 1
	row[1] += usec
	row[2] = maxi(row[2],usec)
	row[3] += frames
	feeds[phase] = row

func _tick() -> void:
	var now := Time.get_ticks_usec()
	if prior:
		var row: Array = windows.get(phase,[0,0,0])
		row[0] += 1
		row[1] = maxi(row[1],now-prior)
		row[2] = playback.measurements.underruns
		windows[phase] = row
	prior = now

func exercise(suite, fixture: Dictionary) -> void:
	t = suite
	core = t.core
	probes = fixture.get("capture_performance",false)
	doors = load("res://tests/ph_crossing_cases.gd").new()
	doors.host = t.host
	doors.shell = t.shell
	doors.core = core
	doors.sandbox = t.sandbox
	doors.stage = t.stage
	doors.checks = t.checks
	doors.observations = t.observations
	if t.stage in ["shared","mapping"]:
		doors.stage = "origin-stock"
		doors.case_mode = "origin-areas-presence"
		t.check("installed Twin Falls",true,Areas.new().install(doors))
		var mods: RefCounted = t.host.controller.mods
		var patch := [{"id":"east","value":{"footprint":{"priority":2,"bounds":[63,-95,96,-45],"hidden":false}}}]
		t.write(mods.root.path_join("Overrides/overlap.json"),JSON.stringify(doors.Mods.envelope("world.arrivals",Areas.BASE,"patch",patch)))
		mods.rescan()
		if t.stage=="mapping": Fixtures.entrance(t,mods)
		doors.stage = t.stage
		if not t.result().ok: return
	var c: RefCounted = t.host.controller
	var start := Time.get_ticks_usec()
	c.select_folder(fixture.classic_source)
	if t.stage=="mapping":
		Fixtures.repair_entrance(t,c)
		if not t.result().ok: return
	t.check("published inputs ready",true,c.prepared_content.ok)
	if not c.prepared_content.ok:
		t.observations.failed = c.prepared_content.get("issues",[])
		return
	c.continue_to_menu("run")
	t.host.render()
	t.shell.synchronize_startup()
	t.observations.setup_us = Time.get_ticks_usec()-start
	if t.stage=="mapping":
		var defs: RefCounted = c.providers.definitions
		t.check("locked publication",true,c.mods.locked and defs.preparation_gate().kind=="locked")
		var selected: Dictionary = c.providers.media.resolve_music(Fixtures.GATE)
		t.check("loose selection and qualified export",true,selected.ok and selected.target_record.fields.asset.provider=="@loose" and selected.target_record.value.asset.key=="clicks" and selected.provenance.provider==Fixtures.A)
		if not t.result().ok: return
	music = t.shell.dungeon_music
	playback = t.shell.music_playback
	t._music = music
	t._playback = playback
	t.observations.placements = []
	core.world.crossing.finished.connect(_arrival)
	core.world.music_area_changed.connect(_changed)
	if probes:
		t.host.get_tree().process_frame.connect(_tick)
		playback.pump_sample = _feed
		t.observations.feeds = feeds
		t.observations.windows = windows
	await t.frames(2)
	var slot: String = t.sandbox.path_join("entrance-slot.json")
	if t.stage=="exterior-read":
		var entries := []
		core.world.discovery_entry.connect(func(offer): entries.append(offer),CONNECT_ONE_SHOT)
		await t.load_slot(JSON.parse_string(FileAccess.get_file_as_string(slot)))
		t.check("restored exterior",true,core.snapshot().ready and core.world.outdoors())
		if core.snapshot().ready:
			if t.shell._focus_hold != 0: t.shell.focus_changed(true)
			await _sample("restored")
			t.check("cold exterior rebuild, no entry replay",true,doors.outcomes.is_empty() and changes==0 and entries.is_empty() and music.projection().attempt==1 and t.observations.restored.source.get("classic_id")=="21.HMI" and t.observations.restored.context.site==PH)
	elif await load("res://tests/ph_potion_cases.gd").created_player(t):
		if t.shell._focus_hold != 0: t.shell.focus_changed(true)
		await _route()
		if t.stage=="exterior-write" and t.result().ok:
			core.saves.terminal.connect(t._record_save_terminal)
			var identity: Dictionary = await t.save_named("Entrance")
			t.check("real exterior slot",true,not identity.is_empty())
			t.write(slot,JSON.stringify(identity))
	core.world.crossing.finished.disconnect(_arrival)
	core.world.music_area_changed.disconnect(_changed)
	if probes:
		t.host.get_tree().process_frame.disconnect(_tick)
		playback.pump_sample = Callable()
	if core.snapshot().ready: await t.return_title()
	var settled: Dictionary = await playback.settle()
	t.check("scope and voices released",true,settled.ok and playback.projection().is_empty() and music.projection().site=="")
	t.observations.cost = playback.measurements.duplicate(true)
	t.check("retired spatial cache",true,core.world.spatial.music.candidates.is_empty())
	t.check("voice limit",true,playback.measurements.peak_instances<=3)

func _arrival(event: Dictionary) -> void:
	doors.outcomes.append(event)

func _changed() -> void:
	changes += 1

func _route() -> void:
	await _sample("inside")
	t.check("PH interior",["song.dungeon",4382],[music.projection().track,music.projection().seed.get("seed")])
	if not t.result().ok: return
	t.check("staged at exit",true,await doors._approach())
	if not t.result().ok: return
	t.check("target actual door",true,await doors._aim_door())
	if not t.result().ok: return
	# One fixed daily weather fact before the normal exterior establishment.
	core.climate.retain_daily(core.world._state.weather,"Woodlands","Sunny","Sunny")
	var start := Time.get_ticks_usec()
	await doors.activate_door()
	for tick in 1200:
		if not doors.outcomes.is_empty() or (tick>15 and not core.world.crossing.busy()): break
		await t.host.get_tree().process_frame
	t.observations.exit_us = Time.get_ticks_usec()-start
	t.check("one real exit",true,doors.outcomes.size()==1 and doors.outcomes[0].ok and core.world.outdoors())
	if not t.result().ok: return
	await _sample("arch")
	phase = "residency"
	var w: RefCounted = core.world
	var registry: RefCounted = t.host.controller.providers.definitions
	var here: Dictionary = w.geography(core.gates.session)
	var route: Dictionary = w.spatial._route
	var grid: Dictionary = registry.point_query("layout.inputs",{"op":"classic-grid","site":PH})
	t.observations.host = {"sites":registry.point_query(Geo.DOMAIN,{"op":"sites","pixel":here.pixel}),
		"pixel":route.pixel,"matches":route.pixel==here.pixel,"tile":route.tile_origin,"grid":[grid.get("width"),grid.get("height"),grid.get("kind")],
		"type":registry.query(Geo.DOMAIN,"packs/classic","place-04310").record.value.data.type}
	if t.stage not in ["shared","mapping"]:
		t.check("actual arch on day 363",[PH,4,true,"Sunny","night","song.21","21.HMI"],
			[music._context.site,music._context.type,music._context.daylight,music._context.weather,music.projection().playlist,music.projection().track,t.observations.arch.source.get("classic_id")])
		if not t.result().ok: return
	if not await terrain._settle(doors): return
	phase = "walking"
	if t.stage=="stock-repeat":
		await preload("res://tests/ph_music_timing.gd").new().stock(t)
		if t.result().ok:
			var voice: Dictionary = playback._instances[music.projection().id]
			t._preferences = t.host.controller.providers.media_preferences
			await t._capture_music(voice.player)
			var hold: int = core.gates.acquire("music-suspension",core.gates.session,["music"])
			var frozen: int = voice.submitted
			await t.frames(8)
			t.check("music hold freezes feed",true,voice.paused and voice.submitted==frozen)
			core.gates.release(hold,"music-suspension")
			await t.frames(8)
			t.check("release resumes same feed",true,not voice.paused and voice.submitted>frozen)
		return
	if t.stage in ["shared","mapping"]:
		if not await terrain._place(doors,62.4,-56,90): return
		await _sample("west")
		await _window("eastward",KEY_W)
		await _sample("east")
		await _window("westward",KEY_S)
		await _sample("west_again")
		t.check("walk east and back through priority overlap",[Areas.WEST,Areas.EAST,Areas.WEST],
			[t.observations.west.context.site,t.observations.east.context.site,t.observations.west_again.context.site])
		t.check("higher priority at shared point",true,t.observations.east.overlap or t.observations.eastward_overlap)
		if t.stage=="mapping":
			t.check("only west has package MIDI",["pulse.mid","22.HMI","pulse.mid"],
				[t.observations.west.source.get("file"),t.observations.east.source.get("classic_id"),t.observations.west_again.source.get("file")])
		else:
			t.check("ordinary same pool continues",true,t.observations.west.id==t.observations.east.id and t.observations.east.id==t.observations.west_again.id)
	# The installed approach ends a tile before the classic edge.
	var edge := 198.4 if t.stage=="mapping" else 204.8
	if not await terrain._place(doors,edge-0.55,-43,90): return
	await _sample("near")
	var candidates: Array = w.spatial.music.candidates
	var before := changes
	if t.stage=="mapping":
		t.check("published site and padding",true,music._policy.binding.get("seed")==301 and w.spatial.music.candidates.size()==1 and w.spatial.music.candidates[0].priority==2)
	await _window("idle",KEY_NONE)
	await _window("out",KEY_W)
	await _sample("far")
	await _window("back",KEY_S)
	await _sample("return")
	t.check("same cached pixel, one change each direction",true,is_same(candidates,w.spatial.music.candidates) and changes==before+2 and t.observations.far.pixel==[109,158] and t.observations["return"].pixel==[109,158])
	if t.stage=="mapping":
		var far_x: float = t.observations.far.offset[0]-460.8
		t.check("uncovered within original pad",true,far_x>edge and far_x<204.8)
	for label in ["near","return"]:
		if t.stage=="mapping":
			var sample: Dictionary = t.observations[label]
			t.check(label+" PH recording only",true,sample.context.site==PH and sample.audible=="gate" and sample.track==Fixtures.GATE and sample.source.get("provider")==Fixtures.A and sample.source.get("file")=="clicks.wav" and sample.blend==0.25)
			continue
		t.check(label+" daily entrance",[PH,4,"night","21.HMI"],[t.observations[label].context.site,t.observations[label].context.type,t.observations[label].audible,t.observations[label].source.get("classic_id")])
	t.check("sunny beyond edge",["sunny","22.HMI"],[t.observations.far.audible,t.observations.far.source.get("classic_id")])
	if t.stage=="exterior":
		_edges(w,registry,route)
		if not probes and t.result().ok: await _turn_back(w)

func _turn_back(w) -> void:
	# MOVE rebases on the first eligible tick. Revisit the same edge in
	# the new frame and reverse during the incoming blend.
	if not await terrain._place(doors,270,-43,90): return
	if not await terrain._place(doors,204.25,-43,90): return
	await _sample("shifted")
	t.check("new origin, same entrance",true,w.spatial.translation!=Vector3.ZERO and music.projection().site==PH)
	var old: String = music.projection().id
	t.key(KEY_W,true)
	for tick in 40:
		await t.frames(1)
		if w.spatial.music.winner=="": break
	t.key(KEY_W,false)
	for tick in 90:
		await t.frames(1)
		if playback._fade.get("incoming","")!="" and music.projection().id!=old: break
	t.check("outgoing still audible",true,playback.is_active(old) and music.projection().id!=old and not playback._fade.is_empty())
	t.key(KEY_S,true)
	for tick in 24:
		await t.frames(1)
		if w.spatial.music.winner==PH: break
	t.key(KEY_S,false)
	await _sample("reversed")
	t.check("reused original voice",old,music.projection().id)
	# Controlled night presentation input. Keep day, position and eligibility real.
	var saved: Dictionary = core.climate.policy.schedules
	core.climate.policy.schedules = {"default":[5,12,17,8]}
	core.climate.establish(core.gates.session,false)
	await _window("night_out",KEY_W)
	await _sample("night_far")
	await _window("night_in",KEY_S)
	await _sample("night_near")
	t.check("night ordinary and approach share voice",true,not core.climate.view.daylight and t.observations.night_far.context.type==-1 and t.observations.night_near.context.site==PH and music.projection().id==old and t.observations.night_far.id==old)
	core.climate.policy.schedules = saved
	core.climate.establish(core.gates.session,false)

func _sample(label: String) -> void:
	var start := Time.get_ticks_usec()
	for frame in 240:
		await t.host.get_tree().process_frame
		if frame>2 and playback._fade.is_empty() and not playback.preparing_music() and music._waiting_track.is_empty(): break
	var p: Dictionary = music.projection()
	var w: RefCounted = core.world
	var view: Dictionary = w.geography(core.gates.session)
	var voice: Dictionary = playback._instances.get(p.id,{})
	t.observations[label] = {"context":music._context.duplicate(),"playlist":p.playlist,"id":p.id,
		"skips":voice.player.get_stream_playback().get_skips() if voice.get("type")=="midi" else 0,
		"track":p.track,"audible":music._live.get(p.id,{}).get("playlist"),"source":voice.get("source",{}),
		"gain":voice.get("gain"),"duration":voice.get("duration_frames"),"town":view.get("town"),"pixel":view.pixel,
		"overlap":view.get("overlap",false),"blend":music._policy.profile.blend_seconds,
		"offset":view.offset,"origin":str(w.spatial.translation),"signals":changes,"settle_us":Time.get_ticks_usec()-start}
	t.check(label+" settled voice",true,voice.get("gain")==1.0 and not voice.paused and playback._instances.size()==1)

func _window(label: String, key: Key) -> void:
	var durations := []
	var prior := Time.get_ticks_usec()
	if key!=KEY_NONE: t.key(key,true)
	if label=="eastward": t.observations.eastward_overlap = false
	for tick in 24:
		await t.host.get_tree().process_frame
		if label=="eastward" and core.world.spatial._view.overlap and core.world.spatial._view.town==Areas.EAST:
			t.observations.eastward_overlap = true
		if probes:
			var now := Time.get_ticks_usec()
			durations.append(now-prior)
			prior = now
	if key!=KEY_NONE: t.key(key,false)
	if probes:
		durations.sort()
		t.observations[label+"_us"] = [durations[12],durations.back(),playback.measurements.underruns]

func _edges(w, registry, route) -> void:
	# Independent PH limits from MAPS 17:179 and DFU's inclusive RMB pad.
	var model := preload("res://scripts/world/exterior_music.gd").new()
	model.candidates = w.spatial.music.candidates.duplicate(true)
	var valid := true
	for shift: Vector3 in [Vector3.ZERO,Vector3(-307.25,0,51.5)]:
		for axis in [0,2]:
			for sign_ in [-1,1]:
				var edge := Vector3(0,0,0)
				edge[axis] = (-102.4 if sign_<0 else 204.8) if axis==0 else (-204.8 if sign_<0 else 102.4)
				for step in [-1,0,1]:
					var p := edge+shift
					p[axis] += sign_*step*0.001
					model.select("",p,shift)
					valid = valid and model.winner==("" if step>0 else PH)
	t.check("four closed edges before and after rebase",true,valid)
	if model.candidates.is_empty(): return
	var second: Dictionary = model.candidates[0].duplicate(true)
	second.site = "packs/other#site"
	model.candidates.append(second)
	for order in 2:
		model.select("",Vector3(-50,0,0),Vector3.ZERO)
		t.check("tied padding falls back to ordinary",true,model.ambiguous and model.winner=="")
		model.candidates.reverse()
	second.priority += 1
	model.select("",Vector3(-50,0,0),Vector3.ZERO)
	t.check("override resolves tie",second.site,model.winner)
	model.select(Areas.WEST,Vector3.ZERO,Vector3.ZERO)
	t.check("authored town before margins",Areas.WEST,model.winner)
	var remote := "packs/classic#place-04311"
	var grid: Dictionary = registry.point_query("layout.inputs",{"op":"classic-grid","site":remote})
	t.check("second classic grid",true,grid.ok)
	if not grid.ok: return
	model.prepare(registry,route,grid.pixel)
	var area: Dictionary = registry.point_query("world.arrivals",{"op":"area","host":route.exterior,"site":remote})
	t.check("streamed dungeon in published district",true,area.ok and area.area.automatic)
	if not area.ok: return
	var b: Array = area.area.footprint.bounds
	var middle := Vector3(b[0]-10,0,(b[1]+b[3])/2)
	model.select("",Vector3.ZERO,-middle)
	var location: Dictionary = registry.query(Geo.DOMAIN,"packs/classic","place-04311").record.value.data
	t.observations.streamed = [grid.pixel,grid.tile_origin,location.type,model.winner]
	t.check("streamed dungeon approach from selected layout",true,model.winner==remote and int(location.type) in [4,7,10,11,13])
	model.prepare(registry,route,[109,158])
	t.check("old candidates released",true,model.candidates.size()==1 and model.candidates.front().site==PH)
