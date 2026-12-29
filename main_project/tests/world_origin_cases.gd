extends RefCounted
## Short production-entry / exterior checks. No test-only movement or origin control.
const Mods = preload("res://tests/ph_crossing_mods.gd")
const Visit = preload("res://tests/ph_visit_checks.gd")
const Policy = preload("res://scripts/data/origin_policy.gd")
const Routes = preload("res://scripts/world/arrival_routes.gd")
const Spatial = preload("res://scripts/world/spatial_frame.gd")
const Context = preload("res://scripts/save/native_context.gd")
var _host: WeakRef
var events := []
var shifts := 0
var samples := {}
var coverage_samples := {}
var group := ""
var prior := 0

static func _policy(values: Dictionary) -> Dictionary:
	return Mods.envelope(Policy.DOMAIN,"policy","patch",[{"id":"active","value":values}])

func install(h) -> bool:
	var mods: RefCounted = h.host.controller.mods
	if h.stage in ["reader","outside","origin-stock","origin-physical","origin-edge","origin-failure"]: return true
	for package: String in ["origin.first","origin.second"]:
		var root: String = mods.root.path_join("Mods/"+package)
		var files := ["policy.json"]
		var values := {"horizontal_m":3.0,"vertical_m":0.75}
		if package == "origin.first":
			files.append("route.json")
			var tile := 74 if h.stage == "origin-changed" else 73
			if not Mods._put(root.path_join("route.json"),Mods.envelope(Mods.DOMAIN,"packs/ph","patch",[{"id":"entrance","value":{"tile_origin":[tile,55]}}])): return false
			if h.stage == "origin-review":
				files.append("unsafe.json")
				if not Mods._put(root.path_join("unsafe.json"),_policy({"vertical_m":257})): return false
		else: values = {"horizontal_m":2.0}
		var manifest := {"manifest_version":1,"id":package,"name":package,"version":"1.0.0",
			"capabilities":["data.world-origin-v1","data.dungeon-crossing-v1"],"content":files}
		if not Mods._put(root.path_join("mod.json"),manifest) or not Mods._put(root.path_join("policy.json"),_policy(values)) or not Mods._enable(mods,package): return false
	if h.stage != "origin-installed":
		if not Mods._put(mods.root.path_join("Overrides/origin.json"),_policy({"horizontal_m":1.25})): return false
		mods.rescan()
	h.check("ordered installed packages",["origin.first","origin.second"],mods.rows().filter(func(row): return row.enabled).map(func(row): return row.id))
	return true

func recover(h) -> bool:
	var controller: RefCounted = h.host.controller
	var registry: RefCounted = controller.providers.definitions
	var failed: Dictionary = controller.prepared_content
	h.observations.rejected = failed.get("issues",[])
	h.check("invalid candidate unpublished",true,not failed.ok and registry.content_ticket() < 0 and not registry.check_commit(failed.ticket,controller.mods).ok)
	if h.observations.rejected.is_empty(): return false
	var issue: Dictionary = h.observations.rejected[0]
	h.check("attributed unsafe distance",true,issue.omittable and issue.provider.provider == "origin.first" and issue.provider.file == "unsafe.json" and issue.reason.contains("vertical_m"))
	if not h.result().ok: return false
	h.check("omit faulty file",true,registry.omit(issue.token,failed.ticket,controller.mods).ok)
	controller.check_content()
	h.check("spent ticket",false,registry.omit(issue.token,failed.ticket,controller.mods).ok)
	return h.result().ok

func observe_session(h) -> void:
	_host = weakref(h)
	h.core.world.origin_shifted.connect(_shift)
	h.core.world.pixel_changed.connect(_changed.bind("pixel"))
	h.core.world.region_changed.connect(_changed.bind("region"))

func _context(h) -> Dictionary:
	return h.core.world.geography(h.core.gates.session)

func _record(kind: String, payload: Dictionary) -> void:
	var h = _host.get_ref()
	var frame := _context(h)
	var pose: Vector3 = h.shell.placement.snapshot().position
	if events.size() < 32:
		events.append({"kind":kind,"value":payload,"frame":frame,"pose":pose,"tick":Engine.get_physics_frames()})
	h.check("callback sees coherent "+kind,true,frame.ok and h.core.world.spatial.current(h.shell.placement) and frame.generation == payload.get("current",frame.generation) and frame.get(kind) == payload.get("to"))

func _shift(change: Dictionary) -> void:
	shifts += 1
	_record("shift",change)

func _changed(before, after, kind: String) -> void:
	_record(kind,{"from":before,"to":after})

func observe(start: int, _shell: RefCounted) -> void:
	var elapsed := Time.get_ticks_usec()-start
	if group.is_empty(): return
	var label := group+("-shift" if shifts != prior else "")
	prior = shifts
	if not samples.has(label): samples[label] = []
	if samples[label].size() < 90:
		if not coverage_samples.has(label): coverage_samples[label] = []
		samples[label].append(elapsed)
		coverage_samples[label].append(_host.get_ref().host.coverage_probe_usec)

func finish(h) -> void:
	h.host.physics_probe = null
	h.host.coverage_probe_usec = -1
	h.observations.spatial_events = events
	h.observations.physics_usec = samples
	h.observations.coverage_usec = coverage_samples
	h.core.world.origin_shifted.disconnect(_shift)
	h.core.world.pixel_changed.disconnect(_changed.bind("pixel"))
	h.core.world.region_changed.disconnect(_changed.bind("region"))

func indoor(h) -> bool:
	var view := _context(h)
	h.observations.opening = view
	h.check("pre-exit site, no return door",true,view.ok and view.area == "dungeon" and view.pixel == [109,158] and view.doorway.is_empty() and not view.terrain.available and view.site_region == view.region)
	if not h.result().ok: return false
	var stock: bool = h.stage.begins_with("origin-slopes-") or h.stage in ["origin-stock","origin-physical","origin-edge","origin-failure","origin-ground"]
	var registry: RefCounted = h.host.controller.providers.definitions
	var policy: Dictionary = registry.query(Policy.DOMAIN,"policy","active").record
	h.observations.policy = policy
	h.check("effective trigger",256.0 if stock else (2.0 if h.stage == "origin-installed" else 1.25),policy.value.horizontal_m)
	h.check("definitions locked","locked",registry.preparation_gate().get("kind"))
	if not stock:
		h.check("field provenance",["origin.second" if h.stage == "origin-installed" else "@loose","origin.first"],[policy.fields.horizontal_m.provider,policy.fields.vertical_m.provider])
		h.check("shipped identity retained","@shipped/world-origin-v1",policy.identity.package)
	h.check("installed anchor",true,absf(view.offset[0]-6.4*(72 if stock else 73)) < 0.0001)
	h.check("automatic opening shift",0 if stock else 1,shifts)
	if h.stage == "origin-stock":
		h.observations.steps_m = {}
		for distance: int in [64,128,256,512,8192]:
			var bytes := PackedByteArray()
			bytes.resize(4)
			bytes.encode_float(0,float(distance))
			bytes.encode_u32(0,bytes.decode_u32(0)+1)
			h.observations.steps_m[str(distance)] = bytes.decode_float(0)-distance
		h.check("bounded precision below collision margin",true,h.observations.steps_m["512"] < h.shell.ground.profile.surface.motion_margin)
	if h.stage == "origin-review": return false
	prior = shifts
	h.host.coverage_probe_usec = 0
	h.host.physics_probe = self
	group = "indoor"
	await h.frames(20)
	if h.stage == "origin-failure":
		await _failure(h)
		return false
	if h.stage == "origin-physical":
		await _physical(h)
		return false
	return h.result().ok

func _aim(h, target: Area3D) -> bool:
	h.aim(target.global_position)
	await h.frames(2)
	var t: Dictionary = h.core.interactions.target()
	h.observations.last_target = {"result":t,"pile":target.global_position,"player":h.shell.placement.snapshot().position}
	return t.ok and t.target.id == h.expected.pile.id

func _position(h) -> Vector3:
	return h.shell.placement.snapshot().position-h.core.world.spatial.translation

func _legacy(h, area: String) -> void:
	var c: RefCounted = h.core
	var scope: String = c.gates.session
	var token: int = c.gates.acquire("legacy-capture",scope,["simulation","input"])
	var record: Dictionary = c.world.capture_records(c.provider,scope)
	c.gates.release(token,"legacy-capture")
	h.check("settled unshifted "+area,true,record.ok and _context(h).origin == Vector3.ZERO)
	if not record.ok: return
	var world: Dictionary = record.payload
	world.erase("spatial")
	if area == "dungeon": world.erase("geography")
	h.check("legacy WORLD validation "+area,true,c.world.save_validate(world).ok)

func play(h) -> void:
	var w: RefCounted = h.core.world
	h.check("Recall preserves site anchor",true,h.observations.opening.offset == _context(h).offset and w.spatial.current(h.shell.placement))
	if not h.result().ok: return
	group = ""
	if h.stage == "origin-edge":
		await _edge(h)
		return
	var count := events.size()
	var source := _context(h)
	if h.stage == "origin-stock":
		_legacy(h,"dungeon")
		if not h.result().ok: return
	if h.stage == "origin-installed":
		h.expected.indoor_origin = Context.vector(source.origin)
		if not await h._save("reader"): return
	if h.stage in ["origin","origin-areas-terrain"]:
		w.visit.faults.exit = true
		if not await h._cross("exit",false): return
		w.visit.faults.clear()
		h.check("refused exit kept committed frame",true,source == _context(h) and count == events.size())
		if h.stage == "origin-areas-terrain":
			h.check("refusal discarded destination terrain",true,h.terrain_candidate != null and h.terrain_candidate.get_ref() == null and h.terrain_window.get_ref() == null and not w.residency.terrain(source.session,source.generation).ok)
			if not h.result().ok: return
	if not await h._cross("exit"): return
	await h.frames(5)
	var start := _context(h)
	h.observations.landing = start
	if h.stage == "origin-stock": _legacy(h,"exterior")
	h.check("actual outdoor landing",true,start.area == "exterior" and start.pixel == source.pixel and start.region == source.region and start.doorway == h.doorway and w.spatial.current(h.shell.placement))
	var provisional: Dictionary = w.residency.terrain(start.session,start.generation)
	h.observations.terrain = provisional
	h.check("installed data at actual landing",true,provisional.ok and provisional.pixel == [109,158] and provisional.installed and start.terrain.available and start.terrain.authored and provisional.fit.stencil > 0 and provisional.fit.landing.offset_m == start.offset and provisional.fit.entrances.has(h.doorway))
	if not h.result().ok: return
	var cell: WeakRef = weakref(w.residency._terrain)
	h.check("dry and clear entrance",true,provisional.fit.landing.water.is_empty() and provisional.fit.landing.excluded and provisional.fit.entrances[h.doorway].excluded and provisional.fit.landing.height_m == provisional.fit.floor_m)
	if h.stage == "origin-stock":
		h.check("stock approach datum independent of capsule",true,provisional.fit.floor_m == 312 and start.height < 1.0 and provisional.placements > 0)
		var live: RefCounted = w.residency._window
		h.observations.window_start = _window_state(live)
		h.check("empty LOC grid still schedules stock square",true,w.residency._grid.is_empty() and live._slots.size() == 9 and live.pending() and live._request > 1 and not w.residency.waiting())
		h.observations.unedited_m = w.residency.terrain(start.session,start.generation,Vector2i(10,12)).height_m
	var home := Vector2i(109,158)
	var token: Dictionary = w.residency._window.handle(home)
	h.check("fitted slot bound at first play",true,token.get("frame") == start.generation and token.get("revision") == provisional.revision)
	if not h.result().ok: return
	prior = shifts
	group = "idle"
	await h.frames(32)
	h.check("stable at rest",prior,shifts)
	var drop := Visit.new()
	drop.inventory = h.core.interactions._context.inventory
	drop.actor = h.core.player_actor
	h.expected.pile = drop._drop(h,"exterior")
	if h.expected.pile.is_empty(): return
	h.shell.interaction_targets.synchronize()
	var target: Area3D = h.shell.interaction_targets.instances.get(h.expected.pile.id)
	h.check("real dropped target",true,is_instance_valid(target))
	if not is_instance_valid(target): return
	var offset: Vector3 = target.global_position-start.origin
	var base := _position(h)
	var before := shifts
	group = "walking"
	h.key(KEY_W,true)
	await h.frames(9)
	h.key(KEY_W,false)
	await h.frames(2)
	h.check("aim before walking shift",true,await _aim(h,target))
	h.check("no premature shift",before,shifts)
	if not h.result().ok: return
	h.key(KEY_S,true)
	await h.frames(14)
	h.key(KEY_S,false)
	await h.frames(2)
	group = ""
	var end := _context(h)
	var travel := _position(h)-base
	h.observations.walk = {"from":start,"to":end,"motion":travel}
	h.check("real movement updates subpixel",true,travel.length() > 0.6 and absf(end.offset[0]-start.offset[0]-travel.x) < 0.001 and absf(end.offset[1]-start.offset[1]-travel.z) < 0.001 and h.shell.ground.reason.is_empty())
	h.check("trigger count for identical input",0 if h.stage in ["origin-stock","origin-installed"] else 1,shifts-before)
	h.check("same translated Area3D",true,target == h.shell.interaction_targets.instances.get(h.expected.pile.id) and (target.global_position-end.origin).distance_to(offset) < 0.001)
	h.check("same live item target after walk",true,await _aim(h,target))
	h.check("no spurious pixel or region event",shifts,events.size())
	var retained: Dictionary = w.residency.terrain(end.session,end.generation)
	var window: RefCounted = w.residency._window
	var rebound: Dictionary = window.handle(home)
	h.observations.window_walk = _window_state(window)
	h.check("current NW corner follows the actual shift",true,rebound.frame == end.generation and rebound.assignment == token.assignment and rebound.corner.distance_to(token.corner+end.origin-start.origin) < 0.001 and window.inspect(token).ok == (start.generation == end.generation))
	h.check("same assignment through idle, ordinary walks and shifts",true,cell.get_ref() != null and cell.get_ref() == w.residency._terrain and retained == provisional)
	h.check("stale frame cannot observe terrain",false,w.residency.terrain(end.session,end.generation-1).ok)
	if not h.result().ok: return
	var states: Dictionary = h.core.randomness.snapshot()
	var sample: Dictionary = w.residency.terrain(end.session,end.generation,Vector2i(0,0))
	sample.surface = "mutated"
	var again: Dictionary = w.residency.terrain(end.session,end.generation,Vector2i(0,0))
	h.check("detached vertex and no gameplay draw",true,again.ok and again.surface != "mutated" and states == h.core.randomness.snapshot())
	if h.stage == "origin-stock" and h.result().ok:
		group = "remaining"
		for i in 240:
			if not window.pending(): break
			await h.frames(1)
		group = "settled"
		var last: int = window._request
		await h.frames(16)
		group = ""
		h.observations.window_end = _window_state(window)
		h.check("eight neighbors complete, idle after settling",true,last == 9 and last == window._request and not window.pending() and window._slots.values().all(func(slot): return slot.phase == "ready" and not slot.cell.summary().installed and window.coverage.usable(slot.pixel)) and w.residency._terrain == cell.get_ref())
	if not h.result().ok or h.stage != "origin": return
	h.expected.origin = Context.vector(end.origin)
	if not await h._save("outside"): return
	h.check("actual exterior writer",true,h.expected.has("outside"))

static func _window_state(w: RefCounted) -> Dictionary:
	return {"policy":w.policy.duplicate(),"slots":w._slots.size(),"jobs":w._queue.size(),
		"requests":w._request,"cache":w._inactive.size(),"ready":w._slots.values().filter(func(s): return s.phase == "ready").size()}

func reader(h) -> bool:
	var view := _context(h)
	h.check("restored origin without publication",true,events.is_empty() and view.origin == Context.unpack(h.expected.origin) and view.site_region == view.region)
	var target: Area3D = h.shell.interaction_targets.instances.get(h.expected.pile.id)
	h.check("restored target",true,is_instance_valid(target))
	if not h.result().ok: return false
	if h.stage == "origin-view":
		await review_outdoors(h)
		return false
	h.check("live pile at saved position",true,await _aim(h,target))
	var base := _position(h)
	h.key(KEY_W,true)
	await h.frames(12)
	h.key(KEY_W,false)
	await h.frames(3)
	h.check("loaded session accepts motion",true,base.distance_to(_position(h)) > 0.35)
	h.check("interaction after restore and movement",true,await _aim(h,target))
	if h.stage == "origin-reload":
		if h.result().ok: await _reload(h)
		return false
	if h.rendered and h.result().ok: await _review(h)
	return h.result().ok

func _hold_entrance(h) -> bool:
	var x: RefCounted = h.core.world.crossing
	var ready: bool = x.bind(h.shell,h._held) and await h._aim_door()
	h.check("entry in reach before delayed callback",true,ready)
	if not ready: return false
	await h.activate_door()
	await h.frames(8)
	h.check("real pending entry",true,x.phase() == "preparing" and h.delayed != null and x.current(h.delayed.lease.ticket))
	return h.result().ok

func _reload(h) -> void:
	var x: RefCounted = h.core.world.crossing
	var previous: RefCounted = h.core.world.residency._window
	var prior_cell: WeakRef = weakref(h.core.world.residency._terrain)
	var handle: Dictionary = previous.handle(Vector2i(109,158))
	if not await _hold_entrance(h): return
	var retired: RefCounted = h.delayed
	var scope: String = h.core.gates.session
	h.check("release before replacement",true,x.cancel(retired.lease.ticket) and retired.releases == 1)
	if not h.result().ok: return
	await h.frames(5)
	var count := events.size()
	await h.load_slot(h.expected.outside.identity)
	h.check("fresh exterior without replay",true,h.core.snapshot().ready and h.core.world.outdoors() and scope != h.core.gates.session and not h.core.world.geography(scope).ok and _context(h).origin == Context.unpack(h.expected.origin) and events.size() == count)
	h.check("replacement retires every prior slot and fit",true,previous._slots.is_empty() and not previous.pending() and prior_cell.get_ref() == null and not previous.inspect(handle).ok and h.core.world.residency._window != previous and h.core.world.residency.terrain(_context(h).session,_context(h).generation).ok)
	if not h.result().ok: return
	if h.shell.windows.top().get("window") == "pause": await h.resume_play()
	await h.frames(5)
	var area: Area3D = h.shell.interaction_targets.instances.get(h.expected.pile.id)
	h.check("new target after replacement",true,is_instance_valid(area) and await _aim(h,area))
	if not h.result().ok: return
	h.key(KEY_W,true)
	await h.frames(12)
	h.key(KEY_W,false)
	await h.frames(3)
	if not await _hold_entrance(h): return
	var current: RefCounted = h.delayed
	var before := _context(h)
	count = events.size()
	retired.callback.call(retired.lease,{"ok":false})
	h.check("old callback cannot terminate new entry",true,current != retired and retired.releases == 1 and current.releases == 0 and x.current(current.lease.ticket) and x.phase() == "preparing" and not h.core.gates.simulation())
	h.check("no false geography, membership or completion",true,before == _context(h) and events.size() == count and h.boundaries.is_empty() and h.outcomes.size() == 1)
	h.check("current caller retains cancellation",true,x.cancel(current.lease.ticket) and current.releases == 1 and x.bind(h.shell))
	if not h.result().ok: return
	await h.frames(5)
	var source: RefCounted = h.core.world.residency._window
	before = _context(h)
	var observer: Callable = x.observer
	x.observer = _checking_timeout.bind(current.lease)
	var refused: bool = await h._cross("enter",false)
	x.observer = observer
	if not refused: return
	h.check("deadline after collision returns to fitted source",true,h.outcomes.back().reason.contains("timed out") and before == _context(h) and events.size() == count and h.core.world.residency._window == source and h.core.world.residency.terrain(before.session,before.generation).ok)

func _checking_timeout(name: String, time: int, old: Dictionary) -> void:
	var h = _host.get_ref()
	h._mark(name,time)
	if name != "placement": return
	var x: RefCounted = h.core.world.crossing
	x._timeout(old)
	var timer: Timer = x._work.get("deadline")
	h.check("only current deadline survives into checking",true,x.phase() == "checking" and timer != null and not timer.is_stopped())
	# Expire the actual timer across the deferred owner check without a
	# 30-second wall wait. The suspended continuation must become stale.
	if timer != null: timer.emit_signal.call_deferred("timeout")

func _coordinates(h) -> void:
	var policy := Policy.new()
	for invalid: Variant in [-1,0.499,257,INF,NAN,"2",null]:
		var bad: Dictionary = h.observations.policy.value.duplicate(true)
		bad.horizontal_m = invalid
		h.check("unsafe trigger "+str(invalid),true,not policy.validate_record("active",bad).is_empty())
	var a := {"pixel":[100,158],"tile_origin":[127,1]}
	for shift: Vector3 in [Vector3.ZERO,Vector3(-7,-1,3),Vector3(1,4,-2.25)]:
		var seam := Vector3(6.4+shift.x,shift.y+1.125,6.4+shift.z)
		for distance: float in [-1638.4,-0.0001,0.0,0.0001,819.2]:
			var local := seam+Vector3(distance,0,distance)
			var point := Routes.project(a,local,shift)
			var inverse := Routes.unproject(a,point,shift)
			var step := floori(distance/819.2)
			h.check("half-open edge "+str([shift,distance]),true,point.ok and point.pixel == [101+step,159+step] and inverse.ok and inverse.position.distance_to(local) < 0.001)
	# On float32, shifting a 44.8 m edge by -44.75 m leaves a value
	# slightly west of a directly constructed 0.05 m local edge.
	var other := {"pixel":[100,158],"tile_origin":[121,7]}
	var delta := Vector3(-44.75,0,-44.75)
	for d: float in [-0.0001,0.0,0.0001]:
		var authored := Vector3(44.8+d,0,44.8+d)
		var before := Routes.project(other,authored)
		var after := Routes.project(other,authored+delta,delta)
		h.check("translated fractional edge "+str(d),true,before.ok and after.ok and before.pixel == ([100,158] if d < 0 else [101,159]) and after.pixel == before.pixel and after.offset == before.offset and Routes.unproject(other,after,delta).ok)
	# Isolate the conversion at fractional slow and fast step lengths.
	# Use the accepted local sample and the matching frame on every step.
	for stride: float in [0.03125,1.9375]:
		var offset := Vector3.ZERO
		var position := Vector3(6.25,0,6.25)
		var coherent := true
		var corrections := 0
		for tick in 80:
			position.x += stride if tick < 40 else -stride
			var x := 6.25+stride*mini(tick+1,79-tick)
			var recenter := Spatial.delta_for(position,{"horizontal_m":0.5,"vertical_m":1.0})
			if recenter != Vector3.ZERO: corrections += 1
			offset += recenter
			position += recenter
			var sample := Routes.project(a,position,offset)
			if not sample.ok or sample.pixel != [100+int(x >= 6.4),158] or absf(sample.offset[0]+(sample.pixel[0]-100)*819.2-(127*6.4+x)) > 0.00001:
				coherent = false
				break
		h.check("fractional movement across repeated shifts "+str(stride),true,coherent and corrections > 2 and position-offset == Vector3(6.25,0,6.25))
	h.check("invalid version, bounds, number and offset",true,not Routes.project(a.merged({"frame":"unknown"}),Vector3.ZERO).ok and not Routes.project(a,Vector3(8193,0,0)).ok and not Routes.project(a,Vector3(NAN,0,0)).ok and not Routes.unproject(a,{"pixel":[100,158],"frame":Routes.FRAME,"offset":[819.2,0],"height":0}).ok)
	var registry: RefCounted = h.host.controller.providers.definitions
	for pixel: Variant in [null,[-1,0],[1.5,1],[109,10000]]:
		h.check("reject invalid required pixel "+str(pixel),false,registry.point_query("geography.inputs",{"op":"political","pixel":pixel}).ok)
	h.check("verified safe envelope",true,Spatial.safe(Vector3(512,256,0)) and not Spatial.safe(Vector3(512,0,1)) and not Spatial.safe(Vector3(0,256.01,0)))
	var input := Vector3(256.2,-128.25,1.2)
	var correction := Spatial.delta_for(input,h.observations.policy.value)
	h.check("both independent thresholds, no oscillation",true,correction.x != 0 and correction.y != 0 and Spatial.delta_for(input+correction,h.observations.policy.value) == Vector3.ZERO)

func _seam_setup(name: String, time: int) -> void:
	var h = _host.get_ref()
	h._mark(name,time)
	if name in ["placement","reset","release"]:
		h.check("no premature landing "+name,true,_context(h).area == "dungeon" and events.is_empty())

func _before_reverse(_h) -> void:
	pass

func _edge(h) -> void:
	_coordinates(h)
	if not h.result().ok: return
	var w: RefCounted = h.core.world
	var x: RefCounted = w.crossing
	var view := _context(h)
	h.check("hold destination",true,x.bind(h.shell,h._held))
	await h.activate_door()
	await h.frames(8)
	h.check("pending preparation",true,x.phase() == "preparing" and h.delayed != null)
	if not h.result().ok: return
	var pending: RefCounted = h.delayed
	var stale: Dictionary = pending.lease.duplicate(true)
	stale.spatial += 1
	pending.callback.call(stale,{"ok":false})
	h.check("stale spatial completion ignored",true,x.current(pending.lease.ticket) and not h.core.gates.simulation())
	h.check("cancelled exit",true,x.cancel(pending.lease.ticket))
	pending.callback.call(pending.lease,{"ok":false})
	h.check("late duplicate leaves source",true,pending.releases == 1 and not x.busy() and h.outcomes.size() == 1 and events.is_empty() and _context(h) == view)
	h.check("ordinary provider restored",true,x.bind(h.shell))
	if not h.result().ok: return
	x.observer = _seam_setup
	if not await h._cross("exit"): return
	# Complete the actual guarded assignment and release first. Feed a
	# synthetic projection to the movement fixture only. The fitted LOC
	# host and its collision never leave [109,158].
	var s: RefCounted = w.spatial
	var route: Dictionary = s._route.duplicate(true)
	h.check("real host fit before synthetic projection",true,s._view.pixel == [109,158] and w.residency.terrain(w._scope,s.generation()).ok)
	route.pixel = [65,158]
	route.tile_origin = [118,55]
	var point := Routes.geography(route,s._pose,"exterior",s.translation)
	var resolved := Spatial.resolve(w._assembly().registry,route,point)
	h.check("controlled political input",true,resolved.ok)
	if not h.result().ok: return
	# Coordinate-only provider. Do not translate a physical assignment
	# by 44 pixels or certify an imaginary PH seam. Keep the original
	# RMB collision, retire its landscape and use the standalone sampler
	# for this bounded political/settlement notification fixture.
	var r: RefCounted = w.residency
	var policy: Dictionary = r._window._owner.duplicate()
	r._window.retire()
	r._window = preload("res://scripts/world/terrain_window.gd").new()
	route.erase("doorway")
	r._anchor = route
	r._motion = {}
	h.check("controlled coordinate sampler",true,r._window.open(w._assembly().registry,h.core.calendar,policy,r._valid).ok)
	if not h.result().ok: return
	resolved.membership = Spatial.Location.at(w.residency._presence,s._pose,s.translation)
	s._route = route
	s._publish(resolved,true,{},"placement")
	var start := _context(h)
	h.observations.landing = start
	h.check("destination in a different political region",true,start.pixel == [66,158] and start.region == "packs/classic#region-58" and start.site_region == view.region and shifts == 0 and events.size() == 2 and events[0].kind == "pixel" and events[1].kind == "region")
	if not h.result().ok: return
	for tick in 5:
		if r.waiting(): break
		await h.frames(1)
	h.check("real required hold for synthetic sweep",true,r.waiting() and not h.core.gates.simulation() and not h.core.gates.gameplay_input() and h.core.gates.blocked("save"))
	if not h.result().ok: return
	var before := _position(h)
	var fall: Dictionary = h.shell.placement.air.snapshot()
	var time: int = h.core.calendar.query().timestamp
	var other: int = h.core.gates.acquire("parallel-fixture",w._scope,["input","save"])
	await h.frames(3)
	h.check("held motion and TIME survive",true,r.waiting() and before == _position(h) and fall == h.shell.placement.air.snapshot() and h.core.calendar.query().timestamp == time)
	for tick in 48:
		if not r.waiting(): break
		await h.frames(1)
	h.check("both banks built, other gate retained",true,not r.waiting() and h.core.gates.blocked("save") and r._motion.has_all([Vector2i(65,158),Vector2i(66,158)]) and r._window.status(r._motion).get("pending",true) == false)
	h.core.gates.release(other,"parallel-fixture")
	if not h.result().ok: return
	h.key(KEY_W,true)
	for tick in 38:
		await h.frames(1)
		if _position(h).x < 64.0: break
	h.key(KEY_W,false)
	var west := _context(h)
	h.check("walk over western edge without shift",true,west.pixel == [65,158] and west.region == "" and west.site_region == view.region and shifts == 0 and events.size() == 4)
	if not h.result().ok: return
	# Make both axes due on the reverse step in this synthetic assignment.
	s._policy = s._policy.merged({"horizontal_m":2.0,"vertical_m":0.5},true)
	_before_reverse(h)
	h.key(KEY_S,true)
	await h.frames(1)
	h.key(KEY_S,false)
	var east := _context(h)
	h.check("one combined correction alongside crossing",true,east.pixel == start.pixel and east.region == start.region and east.site_region == view.region and shifts == 1 and events.size() == 7 and events[4].value.delta.y != 0 and events[4].value.delta.x != 0 and events[4].tick == events[6].tick)
	await h.frames(5)
	h.check("no repeats or membership change",true,events.size() == 7 and h.boundaries.size() == 1)
	h.check("only actual transitions",["pixel","region","pixel","region","shift","pixel","region"],events.map(func(e): return e.kind))

func _stationary(h, label: String, threshold: Dictionary) -> void:
	var c: RefCounted = h.core
	var s: RefCounted = c.world.spatial
	var p: Node3D = h.shell.placement
	var previous := _context(h)
	var aerial: Dictionary = p.air.snapshot()
	var before := _position(h)
	var time: Dictionary = c.calendar.query()
	var rng: Dictionary = c.randomness.snapshot()
	var serial: int = p.placement_serial()
	var facing: Vector3 = p.snapshot().forward
	var count := shifts
	var delta := Spatial.delta_for(p.snapshot().position,threshold)
	var state: Dictionary = h.shell.ground.climbing.state.duplicate(true)
	var map: Dictionary = c.automap.projection(c.gates.session)
	var memory: Dictionary = c.automap.memory.current().duplicate(true)
	var policy: Dictionary = s._policy
	s._policy = threshold
	var start := Time.get_ticks_usec()
	s.synchronize(p,{"position":p.snapshot().position})
	h.observations[label+"_shift_usec"] = Time.get_ticks_usec()-start
	s.synchronize(p,{"position":p.snapshot().position})
	s._policy = policy
	var view := _context(h)
	h.check(label+" exactly once",true,shifts == count+1 and p.placement_serial() == serial+1 and view.origin == previous.origin+delta and view.generation == previous.generation+1)
	h.check(label+" invariant location",true,_position(h).distance_to(before) < 0.001 and previous.offset == view.offset and p.snapshot().forward == facing)
	var updated: Dictionary = c.automap.projection(c.gates.session,false,map)
	h.check(label+" map memory and cell",true,map.ok and updated.ok and updated.micromap.player == map.micromap.player and c.automap.memory.current() == memory and not updated.get("pose_only",false))
	h.check(label+" velocity and fall datum",true,aerial.airborne == p.air.airborne and aerial.velocity == p.air.velocity and aerial.peak == p.air.peak and aerial.origin_y-delta.y == p.air.origin_y)
	h.check(label+" no time or draw",true,c.calendar.query() == time and c.randomness.snapshot() == rng)
	if not state.contact.is_empty():
		state.contact.point += delta
		h.check(label+" retained grip",true,state == h.shell.ground.climbing.state)
	h.check(label+" no reusable authorization",false,s.authorizes({"generation":previous.generation,"placement_serial":serial,"delta":delta}))

func _physical(h) -> void:
	var s: RefCounted = h.core.world.spatial
	var p: Node3D = h.shell.placement
	var g: RefCounted = h.shell.ground
	var low := {"horizontal_m":1.25,"vertical_m":0.5}
	# Enter beside the deck with the stock approach validator and providers.
	h.check("validated deck approach",true,await h._approach())
	if not h.result().ok: return
	h.aim(Vector3(42.18,_position(h).y+0.64,-26.5))
	await h.frames(2)
	h.key(KEY_W,true)
	var climbed := false
	for tick in 155:
		await h.frames(1)
		if not h.core.snapshot().ready: break
		if not climbed and p.snapshot().physical.mode == "climbing":
			climbed = true
			_stationary(h,"grip",low)
		if _position(h).y > 27.3 and not p.air.airborne and not g.climbing.active(): break
	h.key(KEY_W,false)
	await h.frames(4)
	h.observations.board = {"pose":_position(h),"state":g.climbing.state,"reason":g.reason}
	h.check("stock lip climb completes after translation",true,climbed and _position(h).y > 27.3 and not p.air.airborne)
	if not h.result().ok: return
	var loc: Node = h.shell.dungeon_assembly.mechanism_owner()
	var lever: Dictionary = loc._states["placement-00001/record-00301"]
	var deck: Dictionary = loc._states["placement-00001/record-00304"]
	h.aim(lever.node.global_transform*lever.centre)
	await h.frames(3)
	await h.activate_door()
	await h.frames(21)
	h.observations.lift = {"motion":deck.motion.duplicate(true),"support":g.mechanisms.attachment.duplicate(true),"reason":g.reason,"position":_position(h),"response":h.core.interactions.last_result}
	h.check("source drive running with rider",true,not deck.motion.is_empty() and not g.mechanisms.attachment.is_empty())
	if not h.result().ok: return
	var relative: Vector3 = deck.body.to_local(p.snapshot().position)
	var support: Dictionary = g.mechanisms.attachment.duplicate(true)
	var start := _position(h)
	_stationary(h,"lift",low)
	var current: Dictionary = g.mechanisms.attachment
	h.check("retained rider and support velocity",true,current.support == support.support and current.local_point == support.local_point and current.velocity == support.velocity and deck.body.to_local(p.snapshot().position).distance_to(relative) < 0.001)
	var before := shifts
	s._policy = s._policy.merged(low,true)
	group = "riding"
	await h.frames(60)
	var end := _position(h)
	h.observations.ride = {"begin":start,"end":end,"support":g.mechanisms.attachment,"reason":g.reason}
	h.check("automatic shifts during continued ascent",true,end.y > start.y+0.5 and shifts > before and not p.air.airborne and g.mechanisms.attachment.get("support") == support.support and deck.body.to_local(p.snapshot().position).distance_to(relative) < 0.01)
	if not h.result().ok: return
	s._policy = h.observations.policy.value
	h.key(KEY_SPACE,true)
	await h.frames(2)
	h.key(KEY_SPACE,false)
	for i in 40:
		await h.frames(1)
		if p.air.airborne and p.air.velocity.y < 0: break
	h.check("falling after real takeoff",true,p.air.airborne and p.air.velocity.y < 0)
	if not h.result().ok: return
	var peak: float = p.air.peak
	_stationary(h,"fall",low)
	for i in 60:
		await h.frames(1)
		if not p.air.airborne: break
	h.check("single supported landing",true,not p.air.airborne and p.air.pending.is_empty() and is_equal_approx(peak,p.air.peak) and g.mechanisms.attachment.get("support") == support.support)

	if not h.result().ok: return
	# Use the existing supported combat boundary before asking SAVE.
	group = ""
	for tick in 180:
		if h.core.combat.native_capture().ok: break
		await h.frames(1)
	h.check("settled combat on moving deck",true,h.core.combat.native_capture().ok and not deck.motion.is_empty() and g.mechanisms.attachment.get("support") == support.support)
	if not h.result().ok: return
	h.expected.indoor_origin = Context.vector(s.translation)
	h.expected.rider = {"support":support.support,"relative":Context.vector(deck.body.to_local(p.snapshot().position))}
	await h._save("reader")

func restore_rider(h) -> void:
	var deck: Dictionary = h.shell.dungeon_assembly.mechanism_owner()._states["placement-00001/record-00304"]
	var p: Node3D = h.shell.placement
	var g: RefCounted = h.shell.ground
	var at := _position(h)
	var attachment: Dictionary = g.mechanisms.attachment
	h.check("cold rider support and direction",true,attachment.get("support") == h.expected.rider.support and attachment.velocity.y > 0 and not deck.motion.is_empty())
	if not h.result().ok: return
	await h.frames(15)
	var relative: Vector3 = deck.body.to_local(p.snapshot().position)
	h.check("cold rider rises in same local contact",true,_position(h).y > at.y+0.1 and not p.air.airborne and relative.distance_to(Context.unpack(h.expected.rider.relative)) < 0.01 and g.mechanisms.attachment.get("support") == attachment.support)

func _failure(h) -> void:
	var c: RefCounted = h.core
	var s: RefCounted = c.world.spatial
	var p: Node3D = h.shell.placement
	var scope: String = c.gates.session
	var before := _context(h)
	var pose: Vector3 = p.snapshot().position
	var serial: int = p.placement_serial()
	var registry: RefCounted = h.host.controller.providers.definitions
	var body: Node3D = c.enemies.placement._bodies.values().front().node
	var old: Vector3 = body.global_position
	s._policy = s._policy.merged({"horizontal_m":1.0,"vertical_m":0.5},true)
	var d := Spatial.delta_for(pose,s._policy)
	var request := {"session":scope,"layout":before.layout,"generation":before.generation,"placement_serial":serial,"pose":pose,"delta":d}
	var block: int = c.gates.acquire("origin-pause",scope,["input","simulation","save"])
	h.check("unissued frame refused",false,h.shell.ground.origin_shift(s,request).ok)
	h.check("MOVE refuses unauthorized direct transform",false,p.rebase_air(h.shell.ground,scope,d).ok)
	s.synchronize(p,{"position":pose})
	c.gates.release(block,"origin-pause")
	h.check("pause retains frame",true,shifts == 0 and _context(h) == before)
	c.interactions._busy = true
	s.synchronize(p,{"position":pose})
	c.interactions._busy = false
	h.check("safe deferral keeps pose and generation",true,shifts == 0 and _context(h) == before and s.current(p))
	if not h.result().ok: return
	await h.frames(2)
	h.check("next safe physics boundary retries",true,shifts == 1 and p.placement_serial() == serial+1 and s.current(p))
	h.check("inactive stale session",false,c.world.geography(scope+"-old").ok)
	h.check("no second application",true,not s.authorizes(request) and not h.shell.ground.origin_shift(s,request).ok)
	h.check("actor and scene translate together",true,(body.global_position-old).distance_to(d) < 0.001 and h.shell.dungeon_assembly.layout_offset(c.world._ticket) == d)
	h.check("out-of-envelope destination refused",false,s.prepare(s._route,"dungeon",Vector3(512.01,0,0)).ok)
	h.check("no stale content dispatch",false,registry.point_query("geography.inputs",{"op":"political","pixel":[-1,0]}).ok)
	if not h.result().ok: return
	s._policy = h.observations.policy.value
	h.check("controlled second position",true,await h._approach())
	if not h.result().ok: return
	pose = p.snapshot().position
	before = _context(h)
	old = body.global_position
	s._policy = s._policy.merged({"horizontal_m":1.0,"vertical_m":0.5},true)
	var obstruction := StaticBody3D.new()
	var box := CollisionShape3D.new()
	box.shape = BoxShape3D.new()
	obstruction.add_child(box)
	obstruction.position = pose+Spatial.delta_for(pose,s._policy)
	h.host.add_child(obstruction)
	obstruction.force_update_transform()
	s.synchronize(p,{"position":pose})
	h.check("partial application reversed before recovery",true,shifts == 1 and _context(h) == before and p.snapshot().position == pose and h.shell.dungeon_assembly.layout_offset(c.world._ticket) == before.origin and body.global_position.distance_to(old) < 0.001)
	h.check("unavailable capsule enters CORE recovery",true,not c.gates.safe and not c.gates.simulation() and c.snapshot().application == "recovery" and not c.snapshot().ready)
	obstruction.free()

## Capture the previous, first translated and following drawn frame. Defer
## PNG compression until after movement. The observer never runs in play.
var pictures := []
var watch := -1
var last_draw := 0
var draw_samples := []

func _draw() -> void:
	if watch < 0 or pictures.size() >= 3: return
	var h = _host.get_ref()
	var now := Time.get_ticks_usec()
	var origin: Vector3 = h.core.world.spatial.translation
	var row := {"frame":Engine.get_frames_drawn(),"tick":Engine.get_physics_frames(),"usec":now-last_draw,"shifts":shifts,
		"camera":h.shell.view_camera.global_position-origin,"body":_position(h),"geography":_context(h)}
	last_draw = now
	if draw_samples.size() < 48: draw_samples.append(row)
	var panel: Image = h.host.get_viewport().get_texture().get_image()
	if shifts == watch: pictures = [panel]
	else: pictures.append(panel)

func _review(h) -> void:
	h.aim(h._door().position)
	await h.frames(4)
	watch = shifts
	last_draw = Time.get_ticks_usec()
	RenderingServer.frame_post_draw.connect(_draw)
	await h.frames(3)
	h.key(KEY_S,true)
	await h.frames(30)
	h.key(KEY_S,false)
	await h.frames(4)
	RenderingServer.frame_post_draw.disconnect(_draw)
	h.observations.draws = draw_samples
	h.check("rendered before, during and after automatic shift",true,pictures.size() == 3 and shifts == watch+1)
	var max_step := 0.0
	for i in range(1,draw_samples.size()):
		var step: int = maxi(1,draw_samples[i].tick-draw_samples[i-1].tick)
		max_step = maxf(max_step,draw_samples[i].camera.distance_to(draw_samples[i-1].camera)/step)
	h.observations.max_eye_step = max_step
	h.check("no camera discontinuity",true,max_step < 0.16)
	h.key(KEY_W,true)
	await h.frames(30)
	h.key(KEY_W,false)
	await h.frames(3)
	for i in pictures.size():
		h.check("frame "+str(i),OK,pictures[i].save_png(h.sandbox.path_join("origin-"+str(i)+".png")))
	pictures.clear()

func review_outdoors(h) -> void:
	# Optional hands-on window. Accessible only via a supplied test fixture.
	h.aim(h._door().position)
	await h.frames(2)
	h.observations.manual_trace = []
	var end := Time.get_ticks_msec()+20000
	while Time.get_ticks_msec() < end and h.core.snapshot().ready and h.core.world.outdoors():
		if h.observations.manual_trace.size() < 100:
			h.observations.manual_trace.append({"tick":Engine.get_physics_frames(),"pose":h.shell.placement.snapshot().position,"context":_context(h),"events":events.size()})
		await h.frames(12)

func returned(h) -> void:
	var view := _context(h)
	h.check("working return to same anchor",true,view.area == "dungeon" and view.doorway == h.doorway and absf(view.offset[0]-73*6.4) < 0.001 and not h.core.world._state.visit.reset_due_after_departure)
