extends RefCounted
## WORLD owns a single host's demand. LOC owns every attached representation.
## A prepared destination and the committed source never share a work table.
const Areas = preload("res://scripts/data/exterior_areas.gd")
const Occurrence = preload("res://scripts/loc/exterior_occurrence.gd")
const Routes = preload("res://scripts/world/arrival_routes.gd")
const Terrain = preload("res://scripts/world/terrain_cell.gd")
const Calendar = preload("res://scripts/time/calendar.gd")
var _terrain: RefCounted
var _fit := {}
const Frame = Routes.Frame
const LOOKAHEAD := 8.0
const IMMEDIATE := 3.0
const TIMEOUT_MS := 30000
var _world: WeakRef
var _ticket := {}
var _content := -1
var _grid := {}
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
	if not _ticket.is_empty() or not _loc().registered(ticket): return _error("Host collision unavailable.")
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
	_presence = coverage.presence
	_bounds = coverage.bounds
	if not _grid.is_empty():
		_first = _grid.keys()[0]
		_last = _first
		for cell: Vector2i in _grid:
			_first = _first.min(cell)
			_last = _last.max(cell)
	_exterior = true
	return {"ok":true}

## One candidate belongs to this same LOC assignment, outside the copied
## spatial view. The existing crossing lease guards the synchronous join.
func prepare_terrain(route: Dictionary, point: Dictionary, offset: Vector3) -> Dictionary:
	if not _exterior or _live or _terrain != null or not _valid() or not Routes.N.equal_input(point.pixel,route.pixel):
		return _error("Expected an uncommitted matching terrain assignment.")
	var loc := _loc()
	var doors := {}
	for r: Dictionary in Routes.new(loc.registry).for_layout(_host,"exterior"):
		var binding: Dictionary = loc.traversal_binding(_ticket,r.doorway)
		if not binding.ok or binding.route.version != r.version or r.site != route.site: return _error("Terrain entrance binding changed.")
		var entrance := Routes.geography(r,binding.position,"exterior",offset)
		if not entrance.ok: return entrance
		doors[r.doorway] = entrance
	if route.has("doorway") and not doors.has(route.doorway): return _error("Required terrain entrance unavailable.")
	var now: Dictionary = _core().calendar.query()
	if not now.ok or now.session != _scope: return _error("Missing exterior season.")
	var cell := Terrain.new()
	var built := cell.generate(loc.registry,point.pixel,now.calendar.season,_content)
	if not built.ok: return built
	var fit := cell.fit(_host,route.site,point,doors)
	if not fit.ok: return fit
	if not _valid(): return _error("Terrain assignment superseded.")
	_terrain = cell
	_fit = fit
	return {"ok":true}

## Narrow detached reads for the assigned cell. No installation or demand.
func terrain(scope: String, frame: int, sample: Variant = null) -> Dictionary:
	if _terrain == null or not _live or scope != _scope or frame != _frame or not _valid():
		return _error("No current terrain data.")
	if sample == null: return _terrain.summary().merged({"fit":_fit.duplicate(true)})
	if not sample is Vector2i: return _error("Expected an integer sample.")
	return _terrain.vertex(sample.x,sample.y)

func _calendar_committed(change: Dictionary) -> void:
	if change.session != _scope or change.old/Calendar.DAY == change.new/Calendar.DAY: return
	if _terrain == null or not _valid(): return
	var now: Dictionary = _core().calendar.query()
	if not now.ok or not _terrain.refresh_season(_loc().registry,_content,now.calendar.season):
		_recover("Terrain season unavailable.")

func publish(generation: int) -> void:
	_live = true
	if _terrain != null and _terrain._source.seasonal:
		_core().calendar.committed.connect(_calendar_committed)
	_operation = {}
	_frame = generation
	for j: Dictionary in _jobs.values():
		if j.phase == "ready": j.lease.operation = {}

func _valid() -> bool:
	if _ticket.is_empty() or _loc().registry.content_ticket() != _content: return false
	var w: RefCounted = _world.get_ref()
	if _live: return w.residency == self and w._scope == _scope and w._ticket == _ticket and w.spatial.generation() == _frame
	return _core().layout_request_current(_ticket.request.session,_operation) or _core().layout_activation_session(_operation) == _scope

func owns_area(host: Node, lease: Dictionary) -> bool:
	return host == _loc() and _jobs.get(lease.get("id"),{}).get("lease") == lease and lease.frame == _frame and _valid()

func _error(reason: String) -> Dictionary: return {"ok":false,"reason":reason}

func _read(id: String) -> Dictionary:
	return _loc().registry.point_query(Routes.DOMAIN,{"host":_host,"op":"area","id":id})

func site(id: String) -> Dictionary:
	if not _valid(): return _error("No current exterior.")
	return _loc().registry.point_query(Routes.DOMAIN,{"host":_host,"op":"area","site":id})

func _collect(p: Vector3, reach: float, ahead: float, demand: Dictionary) -> void:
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

func _start(id: String) -> void:
	var j: Dictionary = _jobs[id]
	_serial += 1
	var lease := {"id":id,"session":_scope,"assignment":_serial,"host":_host,"layout":_ticket.serial,
		"operation":_operation,"content":_content,"version":j.area.version,"frame":_frame}
	j.lease = lease
	j.phase = "requested"
	j.started = Time.get_ticks_msec()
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
	if available: result = await j.unit.build(self,_loc(),lease,j.area)
	if not owns_area(_loc(),lease) or j.phase != "building": return
	j.phase = "prepared" if result.get("ok",false) else "failed"
	if j.phase == "failed": j.reason = result.get("reason","Exterior construction failed.")

func _drop(id: String) -> void:
	var j: Dictionary = _jobs[id]
	if j.phase == "ready": revision += 1
	_jobs.erase(id)
	if j.has("unit"): j.unit.close()

func _apply(demand: Dictionary, prune: bool) -> Dictionary:
	if not _valid(): return _error("Stale exterior assignment.")
	if prune:
		for id: String in _jobs.keys():
			if not demand.has(id): _drop(id)
	var waiting := false
	# Admit one full LOC build per advance. Simple static boxes have
	# no assets to decode and can share a bounded batch.
	var budget := 1
	var boxes := 8
	for required in [true,false]:
		for id: String in demand:
			if demand[id] != required: continue
			if not _jobs.has(id):
				if budget == 0:
					if required: waiting = true
					continue
				var definition := _read(id)
				if not definition.ok: return _error("Missing area "+id)
				_jobs[id] = {"area":definition.area,"phase":"idle"}
			var job: Dictionary = _jobs[id]
			if job.phase == "idle" and budget > 0:
				if job.area.kind == "feature" and boxes > 1:
					boxes -= 1
				else:
					budget -= 1
				_start(id)
				if not _valid() or not _jobs.has(id): return _error("Assignment changed during construction.")
			if job.phase == "prepared":
				if not owns_area(_loc(),job.lease) or not job.unit.activate(_loc().area_root(_ticket)):
					job.phase = "failed"
					job.reason = "Unregistered live geometry."
				else:
					job.phase = "ready"
					revision += 1
					job.erase("started")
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
	_operation = {}
	for id: String in _jobs.keys():
		var j: Dictionary = _jobs[id]
		if j.get("lease",{}).get("operation") != ticket: continue
		if committed and j.phase == "ready": j.lease.operation = {}
		else: _drop(id)

func destination(p: Vector3, radius := IMMEDIATE, ticket := {}, dependencies := []) -> Dictionary:
	if _live and ticket.is_empty(): return _error("Live arrival requires an exclusive ticket.")
	if not ticket.is_empty():
		if not _live or not _core().crossing_current(ticket) or (not _operation.is_empty() and _operation != ticket): return _error("Arrival scope changed.")
		_operation = ticket
	if not _valid() or not _loc().registered(_ticket): return _error("Invalid destination collision.")
	if _grid.is_empty(): return {"ok":true,"pending":false}
	var demand := {}
	_collect(p,radius,0,demand)
	for sweep: Dictionary in dependencies: _collect(sweep.position,sweep.radius,0,demand)
	return _apply(demand,false)

func ready(p: Vector3, radius := IMMEDIATE) -> bool:
	if not _valid(): return false
	if _grid.is_empty(): return true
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
	if _grid.is_empty(): return "ready"
	var demand := {}
	_collect(p,0.0,0.0,demand)
	var unloaded := false
	for id: String in demand:
		if not _jobs.has(id): unloaded = true
		elif not _usable(id): return "unavailable"
	return "unloaded" if unloaded else "ready"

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
	return {"record":record,"exterior_area":token,"entrance":entry}

func door(token: Dictionary, entrance: String) -> Dictionary:
	if not token.get("ok",false) or token != handle(token.get("id","")): return _error("Stale area.")
	var unit: RefCounted = _jobs[token.id].unit
	var link: Dictionary = unit.doors.get(entrance,{})
	if link.is_empty(): return _error("No live entrance.")
	var e: Dictionary = link.entrance
	return {"ok":true,"area":token.duplicate(),"site":e.location,"layout":unit.definition.layout,
		"placement":e.placement,"building":e.building,"entrance":entrance,"surface":e.id,
		"return_id":link.return_id,"interior":link.interior.id,"position":unit.root.global_position+e.position,"normal":e.normal}

## The interaction ray may reach beyond the immediate movement envelope.
## Never expose a distant target through a still missing foreground body.
func sight_ready(ticket: Dictionary, start: Vector3, end: Vector3) -> bool:
	if _grid.is_empty() or not _live: return true
	if ticket != _ticket or not _valid(): return false
	var origin: Vector3 = _world.get_ref().spatial.translation
	var demand := {}
	_collect((start+end)*0.5-origin,start.distance_to(end)*0.5,0,demand)
	for id: String in demand:
		var bounds: AABB = _bounds[id]
		if bounds.intersects_segment(start-origin,end-origin) != null and not _usable(id): return false
	return true

func path_ready(token: Dictionary, start: Vector3, end: Vector3, radius: float) -> bool:
	if not token.get("ok",false) or token != handle(token.get("id","")) or not Frame.bounded(start) or not Frame.bounded(end) or not is_finite(radius) or radius <= 0 or radius > 1.0: return false
	var origin: Vector3 = _world.get_ref().spatial.translation
	var r: Dictionary = _world.get_ref().spatial._route
	if not Routes.geography(r,start,"exterior",origin).ok or not Routes.geography(r,end,"exterior",origin).ok: return false
	return ready((start+end)*0.5-origin,start.distance_to(end)*0.5+radius)

func rebase(frame: int) -> void:
	_frame = frame
	for id: String in _jobs.keys():
		if _jobs[id].phase != "ready": _drop(id)

func waiting() -> bool: return _hold != 0

func _release() -> void:
	var held := _hold
	_hold = 0
	loading = ""
	if held != 0: _core().gates.release(held,"world-stream")

func retire() -> void:
	if _terrain != null and _core().calendar.committed.is_connected(_calendar_committed):
		_core().calendar.committed.disconnect(_calendar_committed)
	_terrain = null
	_fit = {}
	revision += 1
	_presence = {}
	_ticket = {}
	_live = false
	for id: String in _jobs.keys(): _drop(id)
	_grid = {}
	_bounds = {}
	_release()

func _recover(reason: String) -> bool:
	failed = true
	_core().required_service_lost(_scope,"WORLD: "+reason)
	_release()
	return false

## Called before dispatch, TIME, enemy motion, flight sweeps and player MOVE.
func before_step(delta: float) -> bool:
	if not _live or not _exterior: return true
	var c := _core()
	var w: RefCounted = _world.get_ref()
	if w.crossing.busy() or c.busy() or not c.gates.safe or not c.gates.ready: return true
	if not waiting() and not c.gates.simulation(): return true
	if not _valid() or not w.spatial.current(c.placement) or not _loc().registered(_ticket): return _recover("Lost exterior assignment.")
	if _grid.is_empty(): return true
	var origin: Vector3 = w.spatial.translation
	var p: Vector3 = c.placement.frame_position()-origin
	var interval: float = delta*c.gates.intended_rate
	var demand := {}
	var ground: RefCounted = w.crossing.shell().ground
	_collect(p,ground.exterior_reach(interval),LOOKAHEAD,demand)
	for sweep: Dictionary in c.archery.exterior_sweeps(interval)+c.casting.exterior_sweeps(interval)+c.enemies.placement.exterior_sweeps(interval):
		_collect(sweep.position-origin,sweep.radius,LOOKAHEAD,demand)
	var result := _apply(demand,true)
	if not result.ok: return _recover(result.reason)
	if not result.pending:
		if waiting(): _release()
		return true
	if not waiting():
		_deadline = Time.get_ticks_msec()+TIMEOUT_MS
		loading = w.crossing.shell().recovery.label("streaming","Please wait...")
		_hold = c.gates.acquire("world-stream",_scope,["simulation","input","save"])
	elif Time.get_ticks_msec() >= _deadline: return _recover("Area preparation timed out.")
	return false
