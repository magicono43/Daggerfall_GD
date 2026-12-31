extends RefCounted
## WORLD owns a single host's demand. LOC owns every attached representation.
## A prepared destination and the committed source never share a work table.
const Areas = preload("res://scripts/data/exterior_areas.gd")
const Occurrence = preload("res://scripts/loc/exterior_occurrence.gd")
const Routes = preload("res://scripts/world/arrival_routes.gd")
const TerrainWindow = preload("res://scripts/world/terrain_window.gd")
var _window: RefCounted
var _anchor := {}
var _home := Vector2i.ZERO
var _arrival := {}
var _motion := {}
var _paths := []
var _opened := false
var _last_position := Vector3.INF
var _last_reach := -1.0
var _terrain: RefCounted:
	get: return _window.cell(_home) if _window != null else null
var _fit := {}
const Frame = Routes.Frame
const LOOKAHEAD := 8.0
const IMMEDIATE := 3.0
const TIMEOUT_MS := 30000
var _world: WeakRef
var _ticket := {}
var _content := -1
var _grid := {}
var _streets := false
var _shared := {}
var _street_attachment_frame := -1
var _slice_frame := -1
var street_probe := Callable()
var _bed_revision := -1
var _street_point := Vector3.INF
var _street_reach := -1.0
var _stationary := {}
var _patch_scenery := {}
const SIGHT := 128.0
var _presence := {}
var revision := 0 # Live activation membership, invalidates passive observations.
var _bounds := {}
var _first := Vector2i.ZERO
var _last := Vector2i.ZERO
var _host := ""
var _exterior := false
var _jobs := {}
var _serial := 0
var _operation := {}
var _frame := 0
var _hold := 0
var _scope := ""
var _deadline := 0
var _live := false
var _observer := Callable()
var loading := ""
var failed := false

func _init(world: RefCounted) -> void:
	_world = weakref(world)

func _loc() -> Node: return _world.get_ref()._assembly()
func _core() -> RefCounted: return _world.get_ref()._core.get_ref()

func configure(ticket: Dictionary, generation: int) -> Dictionary:
	if not _ticket.is_empty(): return _error("Host collision unavailable.")
	if not _loc().registered(ticket): return _error(_loc().registration_failure(ticket))
	var request: Dictionary = ticket.request
	_host = request.layout
	_scope = _world.get_ref()._scope
	if _scope.is_empty(): return _error("Missing WORLD session.")
	_observer = _world.get_ref().area_scheduler
	_ticket = ticket
	_frame = generation
	_content = request.content_ticket
	_operation = request.core_ticket
	if request.get("area",{}).get("kind") != "exterior": return {"ok":true}
	var coverage: Dictionary = _loc().registry.point_query(Routes.DOMAIN,{"op":"coverage","host":_host})
	if not coverage.ok: return coverage
	_grid = coverage.grid
	_streets = coverage.get("streets",false)
	_presence = coverage.presence
	_bounds = coverage.bounds
	if not _grid.is_empty():
		_first = _grid.keys()[0]
		_last = _first
		for cell: Vector2i in _grid:
			_first = _first.min(cell)
			_last = _last.max(cell)
	_exterior = true
	var anchors := Routes.new(_loc().registry).anchors(_host,"exterior")
	if not anchors.is_empty():
		_anchor = anchors[0]
		_home = Vector2i(_anchor.pixel[0],_anchor.pixel[1])
		_window = TerrainWindow.new()
		_window.travel_covered = _trip_advancing
		var owner := {"session":_scope,"host":_host,"layout":ticket.serial,"operation":_operation,"content":_content}
		var opened: Dictionary = _window.open(_loc().registry,_core().calendar,owner,_valid)
		if not opened.ok: return opened
		return _window.claim("host",{_home:true})
	return {"ok":true}

func _trip_advancing() -> bool:
	return _live and _core().travel.phase()=="advance"

## Fit the original host even on a remote load. Use the marker for an
## ordinary arrival and the original doorway for an off-floor continuation.
func prepare_terrain(route: Dictionary, point: Dictionary, offset: Vector3) -> Dictionary:
	if _window == null or _live or not _valid() or not Routes.N.equal_input(route.pixel,_anchor.pixel) or not Routes.N.equal_input(route.tile_origin,_anchor.tile_origin) or route.site != _anchor.site:
		return _error("Expected an uncommitted matching terrain assignment.")
	if not _fit.is_empty():
		if _window.coverage != null and not _window.coverage.point(point).available: return _error("Missing installed landing.")
		if _terrain != null and point.pixel == _anchor.pixel and _inside_floor(point):
			_fit.landing = _terrain._point(point.offset)
		return {"ok":true}
	var loc := _loc()
	var doors := {}
	for r: Dictionary in Routes.new(loc.registry).for_layout(_host,"exterior"):
		var binding: Dictionary = loc.traversal_binding(_ticket,r.doorway)
		if not binding.ok or binding.route.version != r.version or r.site != route.site: return _error("Terrain entrance binding changed.")
		if offset != loc.layout_offset(_ticket): return _error("Terrain origin changed.")
		var entrance := Routes.geography(r,binding.layout_position,"exterior")
		if not entrance.ok: return entrance
		doors[r.doorway] = entrance
	if route.has("doorway") and not doors.has(route.doorway): return _error("Required terrain entrance unavailable.")
	if _terrain == null: _window.advance(true)
	var built: Dictionary = _window.status({_home:true})
	if not built.ok: return built
	if built.pending or not _valid(): return _error("Required terrain unavailable at placement.")
	var landing := point
	if not _inside_floor(point):
		if doors.is_empty(): return _error("Missing bounded landing.")
		landing = doors.values()[0]
	var fit: Dictionary = _terrain.fit(_host,route.site,landing,doors,loc.registry)
	if not fit.ok: return fit
	if not _valid(): return _error("Terrain assignment superseded.")
	_fit = fit
	if route.has("doorway"):
		var options: Dictionary = loc.terrain_options(_ticket)
		if options.is_empty(): return _error("Unqualified exterior floor perimeter.")
		if not _window.mount(loc.area_root(_ticket),route,fit,loc.presentation,options): return _error("Landscape setup failed.")
	return {"ok":true}

func _inside_floor(point: Dictionary) -> bool:
	if not Routes.N.equal_input(point.pixel,_anchor.pixel): return false
	var rect: Array = _terrain._hosts[_host].rect_m
	return point.offset[0] >= rect[0] and point.offset[0] <= rect[2] and point.offset[1] >= rect[1] and point.offset[1] <= rect[3]

## Narrow detached reads for the actual pixel. The original fit is
## separate and cannot supply classification for a departed cell.
func terrain(scope: String, frame: int, sample: Variant = null) -> Dictionary:
	if not _live or scope != _scope or frame != _frame or not _valid() or _window == null or _window._frame != frame or _fit.is_empty() or _window.coverage == null:
		return _error("No current terrain data.")
	var pixel: Vector2i = _window._center
	var data: RefCounted = _window.coverage.installed(pixel)
	if data == null: return _error("Terrain unavailable.")
	if sample == null: return data.summary().merged({"fit":_fit.duplicate(true),"installed":true},true)
	if not sample is Vector2i: return _error("Expected an integer sample.")
	return data.vertex(sample.x,sample.y)

func classification(point: Dictionary) -> Dictionary:
	if _window == null or _window.coverage == null or not _valid(): return {"available":false}
	return _window.coverage.point(point)

func recheck_space() -> bool:
	return _window == null or _window.coverage == null or _window.coverage.recheck()

func publish(generation: int) -> void:
	_live = true
	_operation = {}
	_frame = generation
	if _window != null:
		_window.publish()
		# Retain restoration dependencies through link and first simulation.
		_motion = _arrival
		_window.claim("motion",_motion)
		_window.claim("arrival",{})
		_arrival = {}
	for j: Dictionary in _jobs.values():
		if j.phase == "ready": j.lease.operation = {}

## Called with the newly committed point before spatial listeners can read
## it. During _shift the old public view cannot supply the new conversion.
func commit_frame(route: Dictionary, view: Dictionary) -> bool:
	if _window == null: return true
	if not _live or view.generation != _frame or view.session != _scope: return false
	_last_position = Vector3.INF
	return _window.bind_frame(route,view.origin,_frame,Vector2i(view.pixel[0],view.pixel[1]))

func _valid() -> bool:
	if _ticket.is_empty() or _loc().registry.content_ticket() != _content: return false
	var w: RefCounted = _world.get_ref()
	if _live: return w.residency == self and w._scope == _scope and w._source.get("layout",w._ticket) == _ticket and w.spatial.generation() == _frame and (_operation.is_empty() or _core().crossing_current(_operation))
	return _core().layout_request_current(_ticket.request.session,_operation) or _core().layout_activation_session(_operation) == _scope

func owns_area(host: Node, lease: Dictionary) -> bool:
	if _ticket.is_empty() or host != _loc() or not _valid(): return false
	var job: Dictionary = _jobs.get(lease.get("id"),{})
	if job.get("phase")=="failed" or job.get("lease")!=lease: return false
	if lease.frame!=_frame or lease.content!=_content or lease.session!=_scope: return false
	if lease.host!=_host or lease.layout!=_ticket.serial or lease.operation!=_operation: return false
	if not job.has("bed"): return true
	return is_instance_valid(job.bed) and job.bed == street_floor(job.area) and job.area.version == lease.version and job.season == _window._season

func _error(reason: String) -> Dictionary: return {"ok":false,"reason":reason}

func _read(id: String) -> Dictionary:
	return _loc().registry.point_query(Routes.DOMAIN,{"host":_host,"op":"area","id":id})

func site(id: String) -> Dictionary:
	if not _valid(): return _error("No current exterior.")
	return _loc().registry.point_query(Routes.DOMAIN,{"host":_host,"op":"area","site":id})

## General approach heights are relative to the installed triangular bed.
## The caller still needs the current operation, exact marker and MOVE fit.
func approach_height(p: Vector3, ticket: Dictionary) -> Dictionary:
	if _operation != ticket or not _live or _window == null or _window.coverage == null or not ready(p,4.0): return _error("Approach has no current terrain.")
	var ground: Dictionary = _window.coverage.point(Routes.exterior_point(_anchor,p))
	if not ground.get("available",false) or ground.authored or not ground.water.is_empty(): return _error("No dry settlement approach.")
	return {"ok":true,"height":ground.height_m-_fit.floor_m}

func street_floor(area: Dictionary) -> MeshInstance3D:
	if _window == null or _window.coverage == null: return null
	var surface: RefCounted = _window.coverage.active.get(Vector2i(area.pixel[0],area.pixel[1]))
	return surface.street_floors.get(area.id) if surface != null else null

func shared_street(area: Dictionary) -> Dictionary:
	if not _shared.has(area.version): _shared[area.version] = {}
	return _shared[area.version]

func _districts(pixel: Vector2i) -> Array:
	var surface: RefCounted = _window.coverage.active.get(pixel)
	if surface == null or surface.street_floors.is_empty(): return []
	if surface.districts.is_empty():
		var read: Dictionary = _loc().registry.point_query(Routes.DOMAIN,{"op":"district","host":_host,"pixel":pixel})
		if read.ok: surface.districts = read.sites
	return surface.districts

func membership(p: Vector3, offset: Vector3, point: Dictionary) -> Dictionary:
	var sites := []
	if _streets and _window.coverage != null: sites = _districts(Vector2i(point.pixel[0],point.pixel[1]))
	return preload("res://scripts/world/location_context.gd").at(_presence,p,offset,sites)

func _streets_at(p: Vector3, reach: float, ahead: float, demand: Dictionary) -> void:
	if _window.coverage == null: return
	var distance := reach+(SIGHT if ahead > 0 else 0.0)
	for pixel: Vector2i in _window.coverage.active:
		var surface: RefCounted = _window.coverage.active[pixel]
		if surface.street_floors.is_empty(): continue
		if p.x+distance < surface.corner.x or p.z+distance < surface.corner.z or p.x-distance > surface.corner.x+Routes.PIXEL_METRES or p.z-distance > surface.corner.z+Routes.PIXEL_METRES: continue
		for district: Dictionary in _districts(pixel):
			for block: Dictionary in district.blocks:
				var box: AABB = block.box
				var gap := maxf(absf(p.x-box.get_center().x)-box.size.x*0.5,absf(p.z-box.get_center().z)-box.size.z*0.5)
				if gap > distance+Areas.Streets.TILE: continue
				demand[block.id] = demand.get(block.id,false) or gap <= reach+Areas.Streets.TILE

func _collect(p: Vector3, reach: float, ahead: float, demand: Dictionary) -> void:
	if _streets and _window != null and _window.coverage != null:
		# Cache only one lookahead envelope, never the status of a job or
		# collision object. Point probes and sweeps still join the union.
		if ahead > 0:
			if p != _street_point or reach != _street_reach or _window.coverage.revision != _bed_revision:
				_stationary = {}
				_streets_at(p,reach,ahead,_stationary)
				_street_point = p
				_street_reach = reach
			for id: String in _stationary: demand[id] = demand.get(id,false) or _stationary[id]
		else: _streets_at(p,reach,ahead,demand)
	if _grid.is_empty(): return
	var radius := reach+ahead
	# A long projectile sweep can leave the host. Visit only indexed cells.
	var first := Areas.cell(p-Vector3.ONE*radius).max(_first)
	var last := Areas.cell(p+Vector3.ONE*radius).min(_last)
	for x in range(first.x,last.x+1):
		for z in range(first.y,last.y+1):
			for id: String in _grid.get(Vector2i(x,z),[]):
				if demand.get(id,false): continue
				var box: AABB = _bounds[id]
				var distance := maxf(absf(p.x-box.get_center().x)-box.size.x/2.0,absf(p.z-box.get_center().z)-box.size.z/2.0)
				if distance > radius: continue
				demand[id] = distance <= reach

## Main-thread street work shares one budget across process callbacks
## and catch-up physics ticks. Queue priority can change without a restart.
func _street_front(job: Dictionary, capture := false) -> bool:
	for other: Dictionary in _jobs.values():
		if other.area.kind!="settlement" or other.phase in ["ready","failed"]: continue
		if capture and other.get("installing",false) and (job.required or not other.required): continue
		# Yield one slice to the next model capture so its CPU work can
		# overlap installation. Never let optional work delay contact.
		if not capture and other.get("capturing",false) and (other.required or not job.required):
			# Promotion may have put another pending capture ahead of it.
			# Only yield to a capture that can actually use this slice.
			if _street_front(other,true): return false
		if other.required!=job.required:
			if other.required: return false
		elif other.lease.assignment<job.lease.assignment: return false
	return true

func street_required(lease: Dictionary) -> bool:
	return _jobs[lease.id].required

func street_slice(lease: Dictionary, capture := false) -> bool:
	var frame := Engine.get_process_frames()
	if frame == _slice_frame or not _street_front(_jobs[lease.id],capture): return false
	_slice_frame = frame
	return true

func _trace(j: Dictionary, stage: String, start: int, detail := []) -> void:
	if street_probe.is_valid(): street_probe.call(j.lease.assignment,stage,start,Time.get_ticks_usec(),detail)

func _prepare_street(j: Dictionary, lease: Dictionary) -> Dictionary:
	var host := _loc()
	var tree := host.get_tree()
	var pool: RefCounted = host.street_preparation() if host.has_method("street_preparation") else null
	var start := Time.get_ticks_usec()
	var result := {"ok":true,"cooperative":true}
	if pool != null:
		var input: Dictionary = host.layouts.street_source(host.registry,j.area,j.block,j.grid_version)
		_trace(j,"source",start,[input.get("bytes",0)])
		if not input.ok: return input
		if not input.has("cooperative"):
			var dungeon: int = input.dungeon
			for stage in ["rmb","models"]:
				j.pool = pool
				j.handle = pool.submit(input,j.required)
				if j.handle == 0:
					result = {"ok":true,"cooperative":true}
					break
				input = {}
				result = {}
				while result.is_empty():
					await tree.process_frame
					if not owns_area(host,lease): return _error("Retired street.")
					if not _street_front(j,stage=="rmb"): continue
					result = pool.take(j.handle)
				j.handle = 0
				_trace(j,stage,Time.get_ticks_usec(),result.get("worker",[]))
				result.erase("worker")
				if not result.ok or result.has("cooperative"): break
				j.capturing = stage=="rmb"
				while not street_slice(lease,j.capturing):
					await tree.process_frame
					if not owns_area(host,lease): return _error("Retired street.")
				j.erase("capturing")
				start = Time.get_ticks_usec()
				if stage=="rmb":
					input = host.layouts.street_models(result)
					_trace(j,"copy",start,[input.get("bytes",0),input.get("models",{}).size()])
					if not input.ok: return input
					if input.has("cooperative"):
						result = input
						break
					input.merge({"block":result,"placement":j.block.duplicate(true),"version":j.grid_version,"dungeon":dungeon})
				else:
					var accepted: Dictionary = host.layouts.accept_street(host.registry,j.area,result)
					_trace(j,"metadata",start,[result.vertices])
					if not accepted.ok: return accepted
					j.unit.prepared = result
					j.installing = true
			j.erase("pool")
			j.erase("handle")
	if not result.ok: return result
	if result.has("cooperative"):
		_trace(j,"fallback",Time.get_ticks_usec())
		await tree.process_frame
		if not owns_area(host,lease): return _error("Retired street.")
		while not street_slice(lease):
			await tree.process_frame
			if not owns_area(host,lease): return _error("Retired street.")
	start = Time.get_ticks_usec()
	var read := _read(lease.id)
	_trace(j,"area",start)
	if not read.ok: return read
	var a: Dictionary = read.area
	for key in ["id","kind","host","layout","version","placement","site","pixel","tile_origin","settlement","bounds"]:
		if a.get(key)!=j.area.get(key): return _error("Changed street "+lease.id)
	a.center[1] = j.area.center[1]
	j.area = a
	return {"ok":true}

func _start(id: String) -> void:
	var j: Dictionary = _jobs[id]
	_serial += 1
	var lease := {"id":id,"session":_scope,"assignment":_serial,"host":_host,"layout":_ticket.serial,
		"operation":_operation,"content":_content,"version":j.area.version,"frame":_frame}
	j.lease = lease
	j.phase = "requested"
	j.started = j.get("reserved",Time.get_ticks_msec())
	j.erase("reserved")
	j.unit = Occurrence.new()
	# A scheduler can delay or fail admission. It cannot certify collision.
	if _observer.is_valid(): _observer.call(lease.duplicate(true),admit)
	else: admit(lease,true)

func admit(lease: Dictionary, available: bool) -> void:
	if _ticket.is_empty() or not owns_area(_loc(),lease): return
	var j: Dictionary = _jobs[lease.id]
	if j.phase != "requested": return
	j.phase = "building"
	var result := _error("Required exterior provider refused.")
	if available:
		result = {"ok":true}
		if j.has("block"):
			result = await _prepare_street(j,lease)
			if _ticket.is_empty() or not owns_area(_loc(),lease): return
		if result.ok: result = await j.unit.build(self,_loc(),lease,j.area)
	# Retirement can release the world itself before the next frame.
	if _ticket.is_empty() or not owns_area(_loc(),lease) or j.phase != "building": return
	if result.get("ok",false): j.phase = "prepared"
	else: _reject(j,result.get("reason","Exterior construction failed."))

func _reject(job: Dictionary, reason: String) -> void:
	# Keep the refusal for required demand. An optional failure can stay
	# in range indefinitely, even after activation attached the root.
	job.phase = "failed"
	_clear_patch(job.area.id)
	job.reason = reason
	job.erase("started")
	_release_occurrence(job)

func _drop(id: String) -> void:
	var j: Dictionary = _jobs[id]
	if j.phase == "ready": revision += 1
	_jobs.erase(id)
	_release_occurrence(j)

func _release_occurrence(j: Dictionary) -> void:
	if j.get("handle",0)!=0: j.pool.cancel(j.handle)
	j.erase("pool")
	j.erase("handle")
	if j.has("unit"): j.unit.close()
	if j.area.kind == "settlement" and _shared.has(j.area.version):
		for other: Dictionary in _jobs.values():
			if other.phase != "failed" and other.area.version == j.area.version: return
		_shared.erase(j.area.version)

func _apply(demand: Dictionary, prune: bool) -> Dictionary:
	if not _valid(): return _error("Stale exterior assignment.")
	# Retire bindings to a replaced bed before any next MOVE or contact.
	# An unchanged seasonal decoration keeps the original physical surface.
	if _streets and _window != null and _window.coverage != null and _bed_revision != _window.coverage.revision:
		_bed_revision = _window.coverage.revision
		_street_point = Vector3.INF
		for id: String in _jobs.keys():
			var job: Dictionary = _jobs[id]
			if job.has("bed") and (not is_instance_valid(job.bed) or job.bed != street_floor(job.area)): _drop(id)
	if prune:
		if not _patch_scenery.is_empty():
			for id: String in _patch_scenery.keys():
				if not demand.has(id) or not is_instance_valid(_patch_scenery[id]): _clear_patch(id)
		for id: String in _jobs.keys():
			if not demand.has(id): _drop(id)
	if _streets:
		for id: String in _jobs.keys():
			var j: Dictionary = _jobs[id]
			if not j.has("bed") or j.phase in ["ready","failed"]: continue
			if j.lease.operation!=_operation or j.season!=_window._season:
				_drop(id)
				continue
			if Time.get_ticks_msec()-j.started>=TIMEOUT_MS:
				_reject(j,"Preparation timed out.")
				continue
			if j.required!=demand.get(id,false):
				j.required = demand.get(id,false)
				if j.get("handle",0)!=0: j.pool.priority(j.handle,j.required)
	var waiting := false
	# Admit one full LOC build per advance. Simple static boxes have
	# no assets to decode and can share a bounded batch.
	var budget := 1
	# Cooperative workers resume every rendered frame. Limit overlapping
	# decoders, reserving a second slot for a newly required contact.
	var running := 0
	var installing := 0
	# A registration can finish before this call. Don't also decode
	# an optional street on the same frame, even during catch-up.
	var attaching := _street_attachment_frame == Engine.get_process_frames()
	if _streets:
		for job: Dictionary in _jobs.values():
			if job.area.kind != "settlement": continue
			if job.phase in ["requested","building"]:
				running += 1
				if job.get("installing",false): installing += 1
			elif job.phase == "prepared": attaching = true
	var boxes := 8
	for required in [true,false]:
		for id: String in demand:
			if demand[id] != required: continue
			if not _jobs.has(id):
				# One installing occurrence can overlap one detached capture.
				# A new mandatory contact still owns a separate admission.
				var capacity := (2 if required else 1)+mini(1,installing)
				if budget==0 or (not _bounds.has(id) and (running>=capacity or (not required and attaching))):
					if required: waiting = true
					continue
				var reserved := Time.get_ticks_msec()
				var definition: Dictionary = _loc().registry.point_query(Routes.DOMAIN,{"host":_host,"op":"area","id":id,"reserve":true}) if _streets and not _bounds.has(id) else _read(id)
				if not definition.ok:
					var reason: String = "Missing area "+id+": "+definition.get("reason","")
					if required: return _error(reason)
					_jobs[id] = {"area":{"id":id,"kind":"missing","version":""},"phase":"failed","reason":reason,"lease":{"assignment":-1}}
					continue
				var a: Dictionary = definition.area
				if a.kind == "settlement":
					var pixel := Vector2i(a.pixel[0],a.pixel[1])
					var cell: RefCounted = _window.coverage.installed(pixel)
					if cell == null:
						if required: waiting = true
						continue
					var fit: Dictionary = cell.fit(a.settlement,a.site,{"pixel":a.pixel,"offset":[a.tile_origin[0]*6.4,(128-a.tile_origin[1])*6.4]}, {},_loc().registry)
					if not fit.ok:
						if required: return _error(a.site+"/"+id+": "+fit.reason)
						_jobs[id] = {"area":a,"phase":"failed","reason":fit.reason,"lease":{"assignment":-1}}
						continue
					a.center[1] = fit.floor_m-_fit.floor_m
					if not is_instance_valid(street_floor(a)):
						if required: return _error("Missing current terrain patch for "+id)
						continue
				_jobs[id] = {"area":a,"phase":"idle"}
				if a.kind == "settlement":
					_jobs[id].merge({"bed":street_floor(a),"season":_window._season,"required":required,"reserved":reserved})
					if definition.has("grid_version"):
						_jobs[id].merge({"block":definition.block,"grid_version":definition.grid_version})
			var job: Dictionary = _jobs[id]
			if job.phase == "idle" and budget > 0:
				if job.area.kind == "feature" and boxes > 1:
					boxes -= 1
				else:
					budget -= 1
				_start(id)
				if not _valid() or not _jobs.has(id): return _error("Assignment changed during construction.")
			if job.phase == "prepared":
				if job.has("bed") and not street_slice(job.lease):
					if required: waiting = true
					continue
				var activated := Time.get_ticks_usec()
				if not owns_area(_loc(),job.lease) or not job.unit.activate(_loc().area_root(_ticket)):
					_reject(job,"Unregistered live geometry.")
				else:
					if job.area.kind == "settlement": _street_attachment_frame = Engine.get_process_frames()
					_clear_patch(id)
					job.phase = "ready"
					revision += 1
					job.erase("started")
				_trace(job,"activate",activated)
			if job.phase == "ready":
				if required and not job.unit.registered(_loc().area_root(_ticket)): return _error("Lost area "+id)
				continue
			if not required: continue
			if job.phase == "failed": return _error(id+": "+job.reason)
			if job.has("started") and Time.get_ticks_msec()-job.started >= TIMEOUT_MS: return _error(id+": preparation timed out.")
			waiting = true
	return {"ok":true,"pending":waiting}

## Reference positions are in authored metres, independent of current origin.
func end_arrival(ticket: Dictionary, committed: bool) -> void:
	if not _live or _operation != ticket: return
	if _window != null:
		if committed:
			_last_position = Vector3.INF
			_motion = _arrival
			_window.claim("motion",_motion)
		_window.finish_arrival(ticket,committed)
		_arrival = {}
	_operation = {}
	for id: String in _jobs.keys():
		var j: Dictionary = _jobs[id]
		if j.get("lease",{}).get("operation") != ticket: continue
		if committed and j.phase == "ready": j.lease.operation = {}
		else: _drop(id)

func _sweep(p: Vector3, radius: float, cells: Dictionary, paths: Array) -> bool:
	var path := {}
	if not Routes.add_sweep(_anchor,p,radius,path,_window.policy.capacity): return false
	paths.append(path)
	cells.merge(path)
	return cells.size() <= _window.policy.capacity

func _clear_patch(id: String) -> void:
	if not _patch_scenery.has(id): return
	if is_instance_valid(_patch_scenery[id]): _patch_scenery[id].free()
	_patch_scenery.erase(id)

## Spend only existing covered waits on the installed landing. Never wait
## for art, touch the optional ring or put a patch in the live job table.
func decorate_return(street: Dictionary, point: Vector3, work: Dictionary) -> void:
	if _live or _window==null or not _jobs.has(street.id) or not _valid(): return
	var frame := Engine.get_process_frames()
	if work.get("frame")==frame: return
	work.frame = frame
	var job: Dictionary = _jobs[street.id]
	if job.phase not in ["requested","building","prepared"]: return
	var start := Time.get_ticks_usec()
	_window.decorate_landing()
	if not job.has("grid_version") or not _loc().has_method("patch_scenery"): return
	if not work.has("queue"):
		var demand := {}
		_streets_at(point,IMMEDIATE,LOOKAHEAD,demand)
		work.queue = []
		for id: String in demand:
			if not _jobs.has(id) and id.begins_with(job.area.site+"/"): work.queue.append(id)
	if not work.queue.is_empty() and Time.get_ticks_usec()-start<2000:
		var id: String = work.queue.pop_front()
		var surface: RefCounted = _window.coverage.active.get(Vector2i(job.area.pixel[0],job.area.pixel[1]))
		if surface==null: return
		var patch: Node3D = surface.street_floors.get(id)
		if not is_instance_valid(patch) or not patch.visible: return
		var view: Node3D = _loc().patch_scenery(job.area.site,id.get_file(),job.grid_version,_window._season)
		if view!=null:
			view.position += Frame.vector(job.area.center)-surface.body.position
			patch.add_child(view)
			if _window.coverage.register_view(view): _patch_scenery[id] = view
			else: view.free()
	_trace(job,"decoration",start,[_patch_scenery.size()])

func destination(p: Vector3, radius := IMMEDIATE, ticket := {}, dependencies := []) -> Dictionary:
	if _live and ticket.is_empty(): return _error("Live arrival requires an exclusive ticket.")
	if not ticket.is_empty():
		if not _live or not _core().crossing_current(ticket) or (not _operation.is_empty() and _operation != ticket): return _error("Arrival scope changed.")
		_operation = ticket
	if not _valid() or not _loc().registered(_ticket): return _error("Invalid destination collision.")
	var terrain_status := {"ok":true,"pending":false}
	if _window != null:
		var point := Routes.exterior_point(_anchor,p)
		if not point.ok: return point
		var fitting := not _live and _fit.is_empty()
		if fitting:
			var prepared := prepare_terrain(_anchor,point,_loc().layout_offset(_ticket))
			if not prepared.ok: return prepared
		var cells := {}
		var paths := []
		if not _sweep(p,radius,cells,paths): return _error("Unserviceable landing envelope.")
		for sweep: Dictionary in dependencies:
			if not _sweep(sweep.position,sweep.radius,cells,paths): return _error("Unserviceable restoration envelope.")
		# Transfer the host claim without an eviction/restart at capacity one.
		# Fit survives independently of the original ground after departure.
		if not _live and _window.coverage != null and not cells.has(_home): _window.claim("host",{})
		var claimed: Dictionary = _window.arrival(cells,ticket)
		if not claimed.ok: return claimed
		if not _live and _window.coverage != null: _window.claim("host",{})
		_arrival = cells
		terrain_status = _window.status(cells)
		if terrain_status.ok and terrain_status.pending and not fitting:
			# Keep the required upload and space proof off the sampling
			# tick, but avoid a row of empty loading frames for this landing.
			_window.advance(not _live)
			terrain_status = _window.status(cells)
		if not terrain_status.ok: return terrain_status
		if _window.coverage != null and not terrain_status.pending:
			terrain_status = _window.paths(paths)
			if not terrain_status.ok or terrain_status.pending: return terrain_status
			if not _opened and cells.has(_home):
				if not _loc().open_perimeter(_ticket,_window.coverage,_home): return _error("Unqualified clearing join.")
				_opened = true
	if _grid.is_empty() and not _streets: return terrain_status
	var demand := {}
	_collect(p,radius,0,demand)
	for sweep: Dictionary in dependencies: _collect(sweep.position,sweep.radius,0,demand)
	var result := _apply(demand,false)
	if result.ok and terrain_status.pending: result.pending = true
	return result

func ready(p: Vector3, radius := IMMEDIATE) -> bool:
	if not _valid(): return false
	if _window != null:
		if _fit.is_empty(): return false
		var cells := {}
		if not Routes.add_sweep(_anchor,p,radius,cells,_window.policy.capacity): return false
		if _window.coverage != null:
			if not _window.coverage.path(cells): return false
		else:
			for pixel: Vector2i in cells:
				if _window.cell(pixel) == null: return false
	if _grid.is_empty() and not _streets: return true
	var demand := {}
	_collect(p,radius,0,demand)
	for id: String in demand:
		if not _usable(id): return false
	return true

func _usable(id: String) -> bool:
	return _jobs.get(id,{}).get("phase") == "ready" and _jobs[id].unit.registered(_loc().area_root(_ticket))

## Read-only, without demand. An absent optional occurrence is outside
## the loaded set. A requested or broken occurrence cannot certify it.
func subject_coverage(p: Vector3) -> String:
	if not _live or not _valid(): return "unavailable"
	if _window != null and _window.coverage != null:
		var pixels := {}
		if not Routes.add_sweep(_anchor,p,0.0,pixels,_window.policy.capacity) or not _window.coverage.path(pixels): return "unloaded"
	if _grid.is_empty() and not _streets: return "ready"
	var demand := {}
	_collect(p,0.0,0.0,demand)
	var unloaded := false
	for id: String in demand:
		if not _jobs.has(id): unloaded = true
		elif not _usable(id): return "unavailable"
	return "unloaded" if unloaded else "ready"

## Narrow, detached street projection. The caller rebuilds on membership,
## origin or revision change. Never cause demand for ambient navigation.
func civilian_blocks(town: String) -> Dictionary:
	var result := {}
	if not _live or not _valid(): return result
	var offset: Vector3 = _world.get_ref().spatial.translation
	for id: String in _jobs:
		var job: Dictionary = _jobs[id]
		if job.area.get("site")!=town or job.area.kind!="settlement" or not _usable(id): continue
		var unit: RefCounted = job.unit
		var a: Dictionary = job.area
		var low: Vector3 = a.bounds.position
		var doors := PackedVector3Array()
		for door: Dictionary in unit.doors.values():
			doors.append(door.entrance.position+unit.root.global_position-offset)
		for door: Dictionary in unit.unavailable.values():
			if door.get("position") is Vector3: doors.append(door.position+unit.root.global_position-offset)
		result[id] = {"box":Rect2(low.x,low.z,Areas.Streets.SIDE,Areas.Streets.SIDE),
			"tiles":unit.street_tiles,"height":a.center[1],"assignment":job.lease.assignment,"doors":doors}
	return result

func civilian_occluder(hit: Dictionary) -> bool:
	if not hit.get("collider") is StaticBody3D: return false
	var id: String = hit.collider.get_meta("exterior_area","")
	if id.is_empty(): return civilian_support(hit)
	return handle(id).ok and hit.collider in _jobs[id].unit.bodies

func civilian_support(hit: Dictionary) -> bool:
	if _window==null or _window.coverage==null: return false
	var sample: Dictionary = _window.coverage.contact(hit)
	return not sample.is_empty() and sample.water.is_empty() and sample.normal.y>=0.9

func handle(id: String) -> Dictionary:
	if not _live or not _valid() or not _usable(id):
		return {"ok":false,"kind":_jobs.get(id,{}).get("phase","unloaded")}
	var lease: Dictionary = _jobs[id].lease
	return {"ok":true,"id":id,"session":_scope,"frame":_frame,"activation":lease.assignment,
		"version":lease.version,"host":_host,"layout":_ticket.serial,"content":_content}

func contact(ticket: Dictionary, hit: Dictionary) -> Dictionary:
	if ticket != _ticket or not is_instance_valid(hit.get("collider")) or not hit.collider is StaticBody3D: return {}
	var id: String = hit.collider.get_meta("exterior_area","")
	var token := handle(id)
	if not token.ok: return {}
	var contact_: Dictionary = _jobs[id].unit.contact(_loc(),hit)
	if contact_.is_empty(): return {}
	var record := {"area":id,"placement":id,"record":contact_.key,"version":token.version}
	var entry := door(token,contact_.entrance) if contact_.has("entrance") else {}
	var unavailable: String = contact_.get("unavailable","")
	if not unavailable.is_empty() and _jobs[id].unit.dungeon_portals.has(unavailable):
		var gate: Dictionary = _jobs[id].unit.dungeon_portals[unavailable]
		var face: Dictionary = _jobs[id].unit.unavailable[unavailable]
		if gate.has("start") and face.normal.dot(hit.get("normal",Vector3.ZERO)) >= 0.999:
			var found: Dictionary = _world.get_ref().routes().resolve(gate.site,gate.doorway,"enter")
			if found.ok and found.source == _host and found.route.entrance == gate:
				return {"record":record,"exterior_area":token,"portal":found.route}
		return {"record":record,"exterior_area":token,"entrance":{},"unavailable":unavailable,
			"dungeon_pending":_jobs[id].area.blocked}
	return {"record":record,"exterior_area":token,"entrance":entry,"unavailable":unavailable}

## Only the current destination can attest a street in its private space.
func return_link(owner: RefCounted, ticket: Dictionary, selected: Dictionary) -> Dictionary:
	if _live or owner != _world.get_ref().crossing or ticket != _ticket or not _valid() or not _usable(selected.id): return {}
	var unit: RefCounted = _jobs[selected.id].unit
	if unit.definition.version != selected.version: return {}
	if selected.has("portal"):
		var route: Dictionary = selected.portal
		var gate: Dictionary = route.entrance
		if unit.dungeon_portals.get(gate.id) != gate: return {}
		var face: Dictionary = unit.unavailable[gate.id]
		if absf(face.normal.y) > 0.00001: return {}
		var points: PackedVector3Array = face.triangles
		if points.size() < 3: return {}
		var box := AABB(points[0],Vector3.ZERO)
		for point: Vector3 in points: box = box.expand(point)
		# Return to the actual sill on this occurrence in the destination
		# physics space, including the private exterior's origin shift.
		var centre: Vector3 = box.get_center()+unit.root.global_position
		points = points.duplicate()
		for i in points.size(): points[i] += unit.root.global_position
		return {"id":gate.id,"route":route,"position":centre,"normal":face.normal,"points":points,"geometry_ready":true,
			"placement":gate.placement,"record":gate.record,"plane":gate.plane,"provenance":face.provenance}
	var link: Dictionary = unit.doors.get(selected.link.id,{}).get("link",{})
	if link.is_empty() or link != selected.link: return {}
	var bound := link.duplicate(true)
	var offset: Vector3 = unit.root.global_position
	bound.outside_position += offset
	bound.exterior.position += offset
	for i in bound.exterior.points.size(): bound.exterior.points[i] += offset
	return bound

func door(token: Dictionary, entrance: String) -> Dictionary:
	if not token.get("ok",false) or token != handle(token.get("id","")): return _error("Stale area.")
	var unit: RefCounted = _jobs[token.id].unit
	var link: Dictionary = unit.doors.get(entrance,{})
	if link.is_empty() or link.link.get("return_only",false): return _error("No live entrance.")
	var e: Dictionary = link.entrance
	return {"ok":true,"area":token.duplicate(),"site":e.location,"layout":unit.definition.layout,
		"placement":e.placement,"building":e.building,"entrance":entrance,"surface":e.id,
		"return_id":link.return_id,"interior":link.interior.id,"position":unit.root.global_position+e.position,"normal":e.normal}

## The interaction ray may reach beyond the immediate movement envelope.
## Never expose a distant target through a still missing foreground body.
func sight_ready(ticket: Dictionary, start: Vector3, end: Vector3) -> bool:
	if not _live or (_grid.is_empty() and _window == null): return true
	if ticket != _ticket or not _valid(): return false
	var origin: Vector3 = _world.get_ref().spatial.translation
	if _window != null and _window.coverage != null:
		var pixels := {}
		if not Routes.add_sweep(_anchor,(start+end)*0.5-origin,start.distance_to(end)*0.5,pixels,_window.policy.capacity) or not _window.coverage.path(pixels): return false
	if _grid.is_empty() and not _streets: return true
	var demand := {}
	_collect((start+end)*0.5-origin,start.distance_to(end)*0.5,0,demand)
	for id: String in demand:
		if not _bounds.has(id):
			if not _usable(id): return false
			continue
		var bounds: AABB = _bounds[id]
		if bounds.intersects_segment(start-origin,end-origin) != null and not _usable(id): return false
	return true

func path_ready(token: Dictionary, start: Vector3, end: Vector3, radius: float) -> bool:
	if not token.get("ok",false) or token != handle(token.get("id","")) or not Frame.bounded(start) or not Frame.bounded(end) or not is_finite(radius) or radius <= 0 or radius > 1.0: return false
	var origin: Vector3 = _world.get_ref().spatial.translation
	var r: Dictionary = _world.get_ref().spatial._route
	if not Routes.travel(r,start,"exterior",origin).ok or not Routes.travel(r,end,"exterior",origin).ok: return false
	return ready((start+end)*0.5-origin,start.distance_to(end)*0.5+radius)

func rebase(frame: int) -> void:
	_frame = frame
	if _window != null: _window.invalidate_frame()
	for id: String in _jobs.keys():
		if _jobs[id].phase != "ready": _drop(id)

func waiting() -> bool: return _hold != 0

func _release() -> void:
	var held := _hold
	_hold = 0
	loading = ""
	if held != 0: _core().gates.release(held,"world-stream")

func retire() -> void:
	if _window != null: _window.retire()
	_patch_scenery.clear()
	_window = null
	_anchor = {}
	_motion = {}
	_paths = []
	_arrival = {}
	_operation = {}
	_fit = {}
	revision += 1
	_presence = {}
	_ticket = {}
	_live = false
	for id: String in _jobs.keys(): _drop(id)
	_grid = {}
	_streets = false
	_shared.clear()
	_bounds = {}
	_stationary = {}
	_street_point = Vector3.INF
	_bed_revision = -1
	_release()

func _recover(reason: String) -> bool:
	failed = true
	_core().required_service_lost(_scope,"WORLD: "+reason)
	_release()
	return false

func terrain_revision() -> int:
	return _window.coverage.revision if _window != null and _window.coverage != null else -1

## Called before dispatch, TIME, enemy motion, flight sweeps and player MOVE.
func before_step(delta: float) -> bool:
	if not _live or not _exterior: return true
	var c := _core()
	var w: RefCounted = _world.get_ref()
	if w.crossing.busy() or c.busy() or not c.gates.safe or not c.gates.ready: return true
	if not waiting() and not c.gates.simulation(): return true
	if not _valid() or not w.spatial.current(c.placement) or not _loc().registered(_ticket): return _recover("Lost exterior assignment.")
	if _grid.is_empty() and _window == null: return true
	if _window != null and _window.coverage != null and not _window.coverage.art_error.is_empty(): return _recover(_window.coverage.art_error)
	if not w.piles.can_retire(true): return _recover("Lost outdoor custody before streaming.")
	var origin: Vector3 = w.spatial.translation
	var p: Vector3 = c.placement.frame_position()-origin
	var interval: float = delta*c.gates.intended_rate
	var demand := {}
	var ground: RefCounted = w.crossing.shell().ground
	var margins: Dictionary = c.casting.anchor_bounds()
	var reach: float = ground.exterior_reach(interval)+float(margins.get(c.player_actor,0.0))
	var sweeps: Array = c.archery.exterior_sweeps(interval)+c.casting.exterior_sweeps(interval)+c.enemies.placement.exterior_sweeps(interval,margins)
	var result := {"ok":true,"pending":false}
	if _window != null:
		result = _step_terrain(p,reach,sweeps,origin)
		if not result.ok: return _recover(result.reason)
	if not _grid.is_empty() or _streets:
		_collect(p,reach,LOOKAHEAD,demand)
		for sweep: Dictionary in sweeps: _collect(sweep.position-origin,sweep.radius,LOOKAHEAD,demand)
		var areas := _apply(demand,true)
		if not areas.ok: return _recover(areas.reason)
		if areas.pending: result = areas
	if not result.pending:
		if waiting(): _release()
		return true
	if not waiting():
		_deadline = Time.get_ticks_msec()+TIMEOUT_MS
		loading = w.crossing.shell().recovery.label("streaming","Please wait...")
		_hold = c.gates.acquire("world-stream",_scope,["simulation","input","save"])
	elif Time.get_ticks_msec() >= _deadline: return _recover("Area preparation timed out.")
	return false

func _step_terrain(p: Vector3, reach: float, sweeps: Array, origin: Vector3) -> Dictionary:
	# A stationary actor with no moving dependencies needs no spatial scan.
	if not sweeps.is_empty() or p != _last_position or reach != _last_reach:
		var cells := {}
		_paths = []
		if not _sweep(p,reach,cells,_paths): return _error("Unserviceable movement envelope.")
		for sweep: Dictionary in sweeps:
			if not _sweep(sweep.position-origin,sweep.radius,cells,_paths): return _error("Unserviceable flight or actor envelope.")
		if cells != _motion:
			var claimed: Dictionary = _window.claim("motion",cells)
			if not claimed.ok: return claimed
			_motion = cells
		_last_position = p if sweeps.is_empty() else Vector3.INF
		_last_reach = reach
	if _window.pending(): _window.advance()
	if _window.coverage != null:
		var state: Dictionary = _window.paths(_paths)
		if state.ok and not state.pending and not _opened and _motion.has(_home):
			if not _loc().open_perimeter(_ticket,_window.coverage,_home): return _error("Clearing registration lost.")
			_opened = true
		return state
	return _window.required_status
