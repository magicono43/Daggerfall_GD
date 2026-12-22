extends RefCounted
## WORLD, one mapped exterior assignment. Slots contain only provisional
## samples. The assignment owns fit, LOC registration and any CORE hold.
const Cell = preload("res://scripts/world/terrain_cell.gd")
const Routes = Cell.Inputs.Routes
const Calendar = preload("res://scripts/time/calendar.gd")
var _registry: RefCounted
var _clock: RefCounted
var _guard := Callable()
var _owner := {}
var _bounds := []
var policy := {}
var _anchor := Vector2i.ZERO
var _origin := Vector3.ZERO
var _frame := -1
var _center: Variant = null
var _claims := {}
var _required := {}
var required_status := {"ok":true,"pending":false}
var _slots := {} # signed pixel -> active or cached slot
var _inactive := {} # oldest departure first
var _free := []
var _queue := [] # pixels in priority order, no separate result queue
var _serial := 0
var _request := 0
var _season := ""
var _day := -1
var _season_users := 0
var metrics := {} # Empty unless a bounded DEV-014 observation is enabled.

func open(registry: RefCounted, clock: RefCounted, owner: Dictionary, guard: Callable) -> Dictionary:
	if not policy.is_empty() or registry.content_ticket() != owner.content or not guard.is_valid() or not guard.call():
		return Cell.fail("Current exterior assignment required.")
	var input: Dictionary = registry.point_query(Cell.Inputs.DOMAIN,{"op":"window"})
	if not input.ok: return input
	_registry = registry
	_clock = clock
	_owner = owner.duplicate(true)
	_guard = guard
	_bounds = input.bounds
	for name: String in input.policy: policy[name] = int(input.policy[name])
	policy.make_read_only()
	_free = range(policy.capacity)
	_free.reverse()
	return {"ok":true}

func publish() -> void:
	# All private requirements have completed. No operation receipt is
	# needed by future work on the now public host.
	_owner.erase("operation")

func invalidate_frame() -> void:
	_frame = -1

func _current() -> bool:
	return not _owner.is_empty() and _registry.content_ticket() == _owner.content and _guard.is_valid() and _guard.call()

func _count(key: String) -> void:
	if not metrics.is_empty(): metrics[key] = metrics.get(key,0)+1

func retire() -> void:
	if _clock != null and _clock.committed.is_connected(_calendar_committed):
		_clock.committed.disconnect(_calendar_committed)
	_owner = {}
	_guard = Callable()
	_registry = null
	_clock = null
	_season_users = 0
	_frame = -1
	_center = null
	_claims.clear()
	_required.clear()
	required_status = Cell.fail("Retired terrain assignment.")
	_queue.clear()
	_inactive.clear()
	_slots.clear()
	_free.clear()

func covered(pixel: Vector2i) -> bool:
	return Cell.Geo.contains(_bounds,pixel.x,pixel.y)

## A frame belongs to the whole active index. No cached slot or in-flight
## sampler retains a transform. Derive the current NW corner on demand.
func bind_frame(route: Dictionary, translation: Vector3, frame: int, center: Vector2i) -> bool:
	if not covered(center) or not _current(): return false
	_anchor = Vector2i(route.pixel[0],route.pixel[1])
	_origin = translation-Vector3(route.tile_origin[0]*Routes.TILE_METRES,0,(128-route.tile_origin[1])*Routes.TILE_METRES)
	_frame = frame
	if _center == center: return true
	_center = center
	return _select().ok

func handle(pixel: Vector2i) -> Dictionary:
	if _frame < 0 or not _current() or cell(pixel) == null: return {}
	var slot: Dictionary = _slots[pixel]
	var d := pixel-_anchor
	return {"session":_owner.session,"host":_owner.host,"layout":_owner.layout,"content":_owner.content,
		"frame":_frame,"assignment":slot.assignment,"slot":slot.slot,"pixel":pixel,"revision":slot.revision,
		"corner":_origin+Vector3(d.x*Routes.PIXEL_METRES,0,d.y*Routes.PIXEL_METRES)}

func inspect(token: Dictionary) -> Dictionary:
	if not token.get("pixel") is Vector2i or handle(token.pixel) != token: return Cell.fail("Obsolete terrain handle.")
	return cell(token.pixel).summary()

func _compatible(slot: Dictionary) -> bool:
	if slot.phase != "ready": return false
	var c: RefCounted = slot.cell
	return c._revision == slot.revision and c._pixel == slot.pixel and c._source.version == Cell.VERSION and (not c._source.seasonal or (c._season == _season and _day == _clock.committed_ms(_owner.session)/Calendar.DAY))

func cell(pixel: Vector2i) -> RefCounted:
	if _inactive.has(pixel) or not _slots.has(pixel): return null
	var slot: Dictionary = _slots[pixel]
	return slot.cell if _compatible(slot) else null

## Replace exactly one consumer's swept set. Rejection leaves the previous
## required set in control. A shared cell keeps its original build.
func claim(consumer: String, pixels: Dictionary) -> Dictionary:
	if not _current(): return Cell.fail("Terrain assignment changed.")
	if _claims.get(consumer,{}) == pixels: return {"ok":true}
	var union := pixels.duplicate()
	for name: String in _claims:
		if name != consumer: union.merge(_claims[name])
	if union.size() > policy.capacity: return Cell.fail("Required terrain exceeds capacity.")
	for p: Vector2i in pixels:
		if not covered(p): return Cell.fail("Required terrain outside geographic coverage.")
	if pixels.is_empty(): _claims.erase(consumer)
	else: _claims[consumer] = pixels.duplicate()
	if union == _required: return {"ok":true}
	for p: Vector2i in union:
		if not _required.has(p) and _slots.get(p,{}).get("phase") == "failed":
			# One fresh request when a failed speculation becomes necessary.
			_drop(p)
	_required = union
	return _select()

func _drop(p: Vector2i) -> void:
	var slot: Dictionary = _slots[p]
	_slots.erase(p)
	_inactive.erase(p)
	_release_cell(slot)
	if slot.phase not in ["ready","failed"]: _count("cancelled")
	_free.append(slot.slot)

func _release_cell(slot: Dictionary) -> void:
	if not slot.has("cell"): return
	if slot.cell._source.seasonal:
		_season_users -= 1
		if _season_users == 0 and _clock.committed.is_connected(_calendar_committed):
			_clock.committed.disconnect(_calendar_committed)
	slot.erase("cell")

func _nearer(a: Vector2i, b: Vector2i) -> bool:
	var distance := a.distance_squared_to(_center)-b.distance_squared_to(_center)
	if distance != 0: return distance < 0
	return a.y < b.y or (a.y == b.y and a.x < b.x)

func _select() -> Dictionary:
	_count("selections")
	var wanted: Dictionary = _claims.get("host",{}).duplicate()
	wanted.merge(_required)
	if _center != null:
		var neighbors := []
		var r: int = policy.radius
		for z in range(_center.y-r,_center.y+r+1):
			for x in range(_center.x-r,_center.x+r+1):
				var p := Vector2i(x,z)
				if not wanted.has(p) and covered(p): neighbors.append(p)
		neighbors.sort_custom(_nearer)
		for p: Vector2i in neighbors:
			if wanted.size() >= policy.capacity: break
			wanted[p] = true
		if not metrics.is_empty(): metrics.shed = _required.size()+neighbors.size()-wanted.size()
	_queue.clear()
	for p: Vector2i in _slots.keys():
		if wanted.has(p):
			if _inactive.erase(p):
				if _compatible(_slots[p]):
					_serial += 1
					_slots[p].assignment = _serial
					_count("hits")
				else: _drop(p)
		elif _slots[p].phase == "ready": _inactive[p] = true
		else: _drop(p)
	# Reclaim oldest unused buffers before reducing the active set. No
	# eviction/re-admission loop for distant pixels while demand is stable.
	var keep := mini(policy.inactive,policy.capacity-wanted.size())
	for p: Vector2i in _inactive.keys():
		if _inactive.size() <= keep: break
		_drop(p)
		_count("evictions")
	for p: Vector2i in wanted:
		if not _slots.has(p):
			_serial += 1
			_slots[p] = {"pixel":p,"assignment":_serial,"slot":_free.pop_back(),"phase":"queued"}
		if _slots[p].phase not in ["ready","failed"]: _queue.append(p)
	if not metrics.is_empty():
		metrics.peak_slots = maxi(metrics.get("peak_slots",0),_slots.size())
		metrics.peak_jobs = maxi(metrics.get("peak_jobs",0),_queue.size())
	required_status = status(_required)
	return {"ok":true}

func pending() -> bool: return not _queue.is_empty()

func status(pixels: Dictionary) -> Dictionary:
	var waiting := false
	for p: Vector2i in pixels:
		if not _required.has(p): return Cell.fail("Required terrain claim lost.")
		var slot: Dictionary = _slots[p]
		if slot.phase == "failed": return Cell.fail(slot.reason)
		if cell(p) == null: waiting = true
	return {"ok":true,"pending":waiting}

func _start(slot: Dictionary) -> void:
	_request += 1
	var p: Vector2i = slot.pixel
	var c := Cell.new()
	var now: Dictionary = _clock.query()
	var result := Cell.fail("Missing exterior season.")
	if now.ok and now.session == _owner.session:
		result = c.begin_build(_registry,[p.x,p.y],now.calendar.season,_owner.content)
	slot.lease = _owner.merged({"pixel":p,"slot":slot.slot,"assignment":slot.assignment,
		"request":_request,"revision":result.get("revision","")})
	slot.phase = "building"
	if not result.ok:
		complete(slot.lease,result)
		return
	slot.cell = c
	if c._source.seasonal:
		_season_users += 1
		if _season_users == 1:
			_day = now.timestamp/Calendar.DAY
			_season = now.calendar.season
			_clock.committed.connect(_calendar_committed)
	_count("builds")

## Only the private slot can supply the candidate. Even a matching lease
## cannot complete early, after reassignment or for another revision.
func complete(lease: Dictionary, result: Dictionary) -> bool:
	if not _current() or not lease.get("pixel") is Vector2i: return false
	var p: Vector2i = lease.pixel
	var slot: Dictionary = _slots.get(p,{})
	if slot.get("lease") != lease or p not in _queue: return false
	if slot.has("cell") and slot.cell._source.seasonal and (slot.cell._season != _season or _day != _clock.committed_ms(_owner.session)/Calendar.DAY):
		return false
	if result.get("ok",false):
		if slot.phase != "completed" or slot.cell._pixel != p or slot.cell._source.version != Cell.VERSION or slot.cell._revision != lease.revision: return false
		slot.phase = "ready"
		slot.revision = lease.revision
		_count("accepted")
	else:
		slot.phase = "failed"
		slot.reason = result.get("reason","Terrain build failed.")
		_release_cell(slot)
	slot.erase("lease")
	_queue.erase(p)
	if _required.has(p): required_status = status(_required)
	return true

## One scheduler dispatch. Only an explicitly required landing may consume
## every stage at once. A yielded completion spends the next dispatch.
func advance(immediate := false) -> void:
	if _queue.is_empty() or not _current(): return
	var p: Vector2i = _queue.front()
	var slot: Dictionary = _slots[p]
	var drain: bool = immediate and _claims.get("host",{}).has(p)
	if slot.phase == "queued":
		_start(slot)
		if not drain or slot.phase == "failed": return
	while slot.phase == "building":
		if slot.cell.advance(Cell.SIDE if drain else int(policy.rows_per_tick)): slot.phase = "completed"
		if not drain: return
	if slot.phase == "completed": complete(slot.lease,{"ok":true})

func _calendar_committed(change: Dictionary) -> void:
	if change.session != _owner.get("session") or change.old/Calendar.DAY == change.new/Calendar.DAY or not _current(): return
	var now: Dictionary = _clock.query()
	if not now.ok or now.session != _owner.session: return
	_day = now.timestamp/Calendar.DAY
	refresh_season(now.calendar.season)

func refresh_season(season: String) -> void:
	if season == _season: return
	_season = season
	for p: Vector2i in _slots.keys():
		var slot: Dictionary = _slots[p]
		if not slot.has("cell") or not slot.cell._source.seasonal: continue
		# Keep the fitted dry host available. All other obsolete decorations
		# are discarded. Active demand schedules replacements in priority order.
		if _claims.get("host",{}).has(p) and slot.phase == "ready":
			if slot.cell.refresh_season(_registry,_owner.content,season):
				slot.revision = slot.cell._revision
			else:
				slot.phase = "failed"
				slot.reason = "Terrain season unavailable."
				_release_cell(slot)
		else: _drop(p)
	_select()
