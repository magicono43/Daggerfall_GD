extends RefCounted
## One mapped exterior assignment. The scheduler may run independently.
## Physical coverage is opt-in only after WORLD qualifies the host fit.
const Cell = preload("res://scripts/world/terrain_cell.gd")
const Coverage = preload("res://scripts/world/terrain_coverage.gd")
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
var travel_covered: Callable
var _deferred_day := false
var _season_users := 0
var metrics := {} # Empty unless a bounded DEV-014 observation is enabled.
var coverage: RefCounted
var _batch := {} # One synchronous exchange of up to two rebuilt banks.
var _temporary := {} # Only work created exclusively by a local arrival.
var _retry := false
var conflict := {} # Only an unresolved, current binding conflict.
var _admission := Callable() # DEV-014 may delay preparation, never grant it.

func mount(root: Node3D, route: Dictionary, fit: Dictionary, av: RefCounted, options: Dictionary) -> bool:
	if coverage != null or not _current() or not root.is_inside_tree(): return false
	coverage = Coverage.new(self,root,route,fit,av,options)
	if not coverage.art_error.is_empty(): return false
	_season = coverage.display._season
	_day = _clock.committed_ms(_owner.session)/Calendar.DAY
	if _clock.has_signal("settled"): _clock.settled.connect(_calendar_committed)
	if not _clock.committed.is_connected(_calendar_committed): _clock.committed.connect(_calendar_committed)
	_select()
	return true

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
	if coverage != null:
		for b: RefCounted in coverage.active.values(): b.lease.erase("operation")

func arrival(cells: Dictionary, operation: Dictionary) -> Dictionary:
	# Travel can advance many separately settled legs behind one cover.
	# Resolve only on actual arrival (including a living interruption).
	if _deferred_day:
		var now: Dictionary = _clock.query()
		if not now.ok or now.session != _owner.session: return Cell.fail("Destination time unavailable.")
		_day = now.timestamp/Calendar.DAY
		refresh_season(now.calendar.season)
		if coverage != null and not coverage.art_error.is_empty(): return Cell.fail(coverage.art_error)
		_deferred_day = false
	if operation.is_empty(): return claim("arrival",cells)
	if _claims.get("arrival",{}) == cells: return {"ok":true}
	var new_work := []
	for p: Vector2i in cells:
		if not _slots.has(p) or _inactive.has(p) or _slots[p].phase == "failed": new_work.append(p)
	var result := claim("arrival",cells)
	if result.ok:
		for p: Vector2i in new_work: _temporary[p] = operation
	return result

func finish_arrival(operation: Dictionary, committed: bool) -> void:
	for p: Vector2i in _temporary.keys():
		if _temporary[p] != operation: continue
		_temporary.erase(p)
		if not _slots.has(p): continue
		if committed and _claims.get("motion",{}).has(p):
			if coverage != null and coverage.usable(p): coverage.active[p].lease.erase("operation")
		else:
			if _batch.has(p): _cancel_batch()
			_drop(p)
	claim("arrival",{})

func _lease(p: Vector2i, fields: Dictionary) -> Dictionary:
	var result := _owner.merged(fields)
	if _temporary.has(p): result.operation = _temporary[p]
	return result

func invalidate_frame() -> void:
	_frame = -1

func _current() -> bool:
	return not _owner.is_empty() and _registry.content_ticket() == _owner.content and _guard.is_valid() and _guard.call()

func _count(key: String) -> void:
	if not metrics.is_empty(): metrics[key] = metrics.get(key,0)+1

func retire() -> void:
	_cancel_batch()
	for slot: Dictionary in _slots.values(): _unstage(slot)
	if coverage != null: coverage.close()
	coverage = null
	_admission = Callable()
	travel_covered = Callable()
	_deferred_day = false
	conflict = {}
	if _clock != null and _clock.has_signal("settled") and _clock.settled.is_connected(_calendar_committed): _clock.settled.disconnect(_calendar_committed)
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
	_temporary.clear()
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
	if _frame < 0 or not _current(): return {}
	var slot: Dictionary
	if coverage != null:
		if not coverage.usable(pixel): return {}
		slot = coverage.active[pixel].lease
	else:
		if cell(pixel) == null: return {}
		slot = _slots[pixel]
	var d := pixel-_anchor
	return {"session":_owner.session,"host":_owner.host,"layout":_owner.layout,"content":_owner.content,
		"frame":_frame,"assignment":slot.assignment,"slot":slot.slot,"pixel":pixel,"revision":slot.revision,
		"corner":_origin+Vector3(d.x*Routes.PIXEL_METRES,0,d.y*Routes.PIXEL_METRES)}

func inspect(token: Dictionary) -> Dictionary:
	if not token.get("pixel") is Vector2i or handle(token.pixel) != token: return Cell.fail("Obsolete terrain handle.")
	if coverage != null: return coverage.active[token.pixel].cell.summary().merged({"installed":true},true)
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
	_temporary.erase(p)
	_unstage(slot)
	if coverage != null: coverage.remove(p)
	if p in conflict.get("pair",[]): conflict = {}
	_slots.erase(p)
	_inactive.erase(p)
	_release_cell(slot)
	if slot.phase not in ["ready","failed"]: _count("cancelled")
	_free.append(slot.slot)

func _release_cell(slot: Dictionary) -> void:
	if not slot.has("cell"): return
	if slot.cell._source.seasonal:
		_season_users -= 1
		if coverage == null and _season_users == 0 and _clock.committed.is_connected(_calendar_committed):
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
	for p: Vector2i in _batch:
		if not wanted.has(p):
			_cancel_batch()
			break
	for p: Vector2i in _slots.keys():
		if wanted.has(p):
			if _inactive.erase(p):
				if _compatible(_slots[p]):
					_serial += 1
					_slots[p].assignment = _serial
					_count("hits")
				else: _drop(p)
		elif _slots[p].phase == "ready":
			if not _inactive.has(p):
				_unstage(_slots[p])
				if coverage != null: coverage.remove(p)
				_inactive[p] = true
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
		var slot: Dictionary = _slots[p]
		var needs_install: bool = coverage != null and slot.phase == "ready" and not slot.get("staged",false) and (
			not coverage.active.has(p) or coverage.active[p].lease.assignment != slot.assignment)
		if slot.phase not in ["ready","failed"] or needs_install:
			_queue.append(p)
	if not metrics.is_empty():
		metrics.peak_slots = maxi(metrics.get("peak_slots",0),_slots.size())
		metrics.peak_jobs = maxi(metrics.get("peak_jobs",0),_queue.size())
	required_status = status(_required)
	return {"ok":true}

func pending() -> bool:
	return not _queue.is_empty() or (coverage != null and not coverage._decorations.is_empty())

func status(pixels: Dictionary) -> Dictionary:
	if coverage != null and not coverage.art_error.is_empty(): return Cell.fail(coverage.art_error)
	var waiting := false
	for p: Vector2i in pixels:
		if not _required.has(p): return Cell.fail("Required terrain claim lost.")
		var slot: Dictionary = _slots[p]
		if coverage != null and coverage.usable(p): continue
		if slot.phase == "failed": return Cell.fail(slot.reason)
		if coverage != null or cell(p) == null: waiting = true
	return {"ok":true,"pending":waiting}

func _start(slot: Dictionary) -> void:
	_request += 1
	var p: Vector2i = slot.pixel
	var c := Cell.new()
	var now: Dictionary = _clock.query()
	var result := Cell.fail("Missing exterior season.")
	if now.ok and now.session == _owner.session:
		result = c.begin_build(_registry,[p.x,p.y],now.calendar.season,_owner.content)
	slot.lease = _lease(p,{"pixel":p,"slot":slot.slot,"assignment":slot.assignment,
		"request":_request,"revision":result.get("revision","")})
	slot.phase = "building"
	if not result.ok:
		complete(slot.lease,result)
		return
	slot.cell = c
	if c._source.seasonal:
		_season_users += 1
		if _season_users == 1 and coverage == null:
			_day = now.timestamp/Calendar.DAY
			_season = now.calendar.season
			if not _clock.committed.is_connected(_calendar_committed): _clock.committed.connect(_calendar_committed)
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
		slot.request = lease.request
		_count("accepted")
	else:
		slot.phase = "failed"
		slot.reason = result.get("reason","Terrain build failed.")
		_release_cell(slot)
	slot.erase("lease")
	if slot.phase == "failed" or coverage == null: _queue.erase(p)
	if slot.phase == "failed" and _batch.has(p): _abort(slot.reason)
	if _required.has(p): required_status = status(_required)
	return true

## A private building return can overlap a few optional bitmap dispatches
## with a street wait. Keep the mesh submission on a separate frame.
func decorate_landing() -> void:
	if coverage==null or coverage._decorations.is_empty() or not _queue.is_empty() or not _current(): return
	if not coverage.art_error.is_empty() or not coverage.display.failure.is_empty(): return
	var deadline := Time.get_ticks_usec()+1500
	for i in 4:
		if coverage.display.ready():
			coverage.decorate()
			_count("decorated")
			return
		# A failed upload still belongs to the ordinary streaming error
		# path. It cannot change this operation's landing qualification.
		if not coverage.display.failure.is_empty() or coverage.display._pending.is_empty() or Time.get_ticks_usec()>=deadline: return

## One scheduler dispatch. Only an explicitly required landing may consume
## every stage at once. A yielded completion spends the next dispatch.
func advance(immediate := false) -> void:
	if not _current(): return
	if coverage != null and not coverage._decorations.is_empty() and (_queue.is_empty() or not _required.has(_queue.front())):
		if not coverage.display.failure.is_empty() or not coverage.display.ready():
			if not coverage.display.failure.is_empty(): coverage.art_error = coverage.display.failure
			return
		coverage.decorate()
		_count("decorated")
		return
	if _queue.is_empty(): return
	var p: Vector2i = _queue.front()
	var slot: Dictionary = _slots[p]
	var drain: bool = immediate and (_claims.get("host",{}).has(p) or (
		slot.phase == "ready" and _owner.has("operation") and _claims.get("arrival",{}).has(p)))
	if slot.phase == "ready" and coverage != null:
		_install(slot,drain)
		return
	if slot.phase == "queued":
		_start(slot)
		if not drain or slot.phase == "failed": return
	while slot.phase == "building":
		if slot.cell.advance(Cell.SIDE if drain else int(policy.rows_per_tick)): slot.phase = "completed"
		if not drain: return
	if slot.phase == "completed": complete(slot.lease,{"ok":true})

func _calendar_committed(change: Dictionary) -> void:
	if coverage != null and not change.get("settled",true) and _clock.has_signal("settled"): return
	if change.old/Calendar.DAY == change.new/Calendar.DAY or change.session != _owner.get("session") or not _current(): return
	if travel_covered.is_valid() and travel_covered.call():
		_deferred_day = true
		return
	var now: Dictionary = _clock.query()
	if not now.ok or now.session != _owner.session: return
	_day = now.timestamp/Calendar.DAY
	refresh_season(now.calendar.season)

func refresh_season(season: String) -> void:
	if season == _season: return
	if coverage != null:
		coverage.season(season)
		if not coverage.art_error.is_empty():
			required_status = Cell.fail(coverage.art_error)
			return
	_season = season
	if not _batch.is_empty():
		var retry := _batch.keys()
		_cancel_batch()
		for p: Vector2i in retry:
			if not coverage.usable(p): _drop(p)
	for p: Vector2i in _slots.keys():
		var slot: Dictionary = _slots[p]
		if not slot.has("cell") or not slot.cell._source.seasonal: continue
		# Keep the fitted dry host available. All other obsolete decorations
		# are discarded. Active demand schedules replacements in priority order.
		if coverage != null and coverage.active.has(p):
			# Support and its links remain valid. Only the placements and
			# their revision depend on season. Refresh on the scheduler.
			_refresh(p)
			_slots[p].season_only = true
		elif _claims.get("host",{}).has(p) and slot.phase == "ready":
			if slot.cell.refresh_season(_registry,_owner.content,season):
				slot.revision = slot.cell._revision
			else:
				slot.phase = "failed"
				slot.reason = "Terrain season unavailable."
				_release_cell(slot)
		else: _drop(p)
	_select()

func _unstage(slot: Dictionary) -> void:
	if slot.has("candidate"): slot.candidate.close()
	slot.erase("candidate")
	slot.erase("staged")
	slot.erase("built")

func _refresh(p: Vector2i) -> void:
	var slot: Dictionary = _slots[p]
	_unstage(slot)
	_release_cell(slot)
	_serial += 1
	_slots[p] = {"pixel":p,"assignment":_serial,"slot":slot.slot,"phase":"queued"}
	_queue.erase(p)
	_queue.append(p)

func _restore(p: Vector2i) -> void:
	var slot: Dictionary = _slots[p]
	_unstage(slot)
	_release_cell(slot)
	_queue.erase(p)
	if coverage.usable(p):
		var previous: RefCounted = coverage.active[p]
		_slots[p] = previous.lease.merged({"phase":"ready","cell":previous.cell})
		if previous.cell._source.seasonal: _season_users += 1
	else:
		coverage.remove(p)
		slot.erase("lease")
		slot.phase = "failed"
		slot.reason = conflict.get("reason","Terrain replacement cancelled.")

func _cancel_batch() -> void:
	for p: Vector2i in _batch: _restore(p)
	_batch = {}
	_retry = false

func _abort(reason: String) -> void:
	conflict = {"reason":reason,"pair":_batch.keys()}
	_cancel_batch()
	required_status = status(_required)

## Re-resolve both banks from DATA, including influences reaching in from
## adjacent cells. Compatible old bindings remain authoritative throughout.
func replace(pixels: Array, incompatible := false) -> bool:
	if coverage == null or not _current() or not _batch.is_empty() or pixels.is_empty() or pixels.size() > 2: return false
	for p: Vector2i in pixels:
		if not _slots.has(p) or _inactive.has(p): return false
	for p: Vector2i in pixels:
		_batch[p] = true
		if incompatible or not coverage.usable(p): coverage.remove(p)
		_refresh(p)
	_queue = _batch.keys()+_queue.filter(func(p): return not _batch.has(p))
	required_status = status(_required)
	return true

func _fault(p: Vector2i, failure: Dictionary) -> void:
	var pair: Array = failure.get("pair",[p])
	conflict = {"pair":pair,"reason":failure.reason}
	_count("conflicts")
	if _retry:
		_abort(failure.reason)
		return
	if not _batch.is_empty(): _cancel_batch()
	if replace(pair):
		_retry = true
		_count("rebuilds")
	else:
		_restore(p)

func _install(slot: Dictionary, immediate: bool) -> void:
	var p: Vector2i = slot.pixel
	if not _compatible(slot): return
	if not slot.has("candidate"):
		var region: Dictionary = _registry.point_query(Cell.Geo.DOMAIN,{"op":"political","pixel":[p.x,p.y]})
		if not region.ok:
			slot.phase = "failed"
			slot.reason = "Political coverage unavailable at "+str(p)
			_release_cell(slot)
			_queue.erase(p)
			if _batch.has(p): _abort(slot.reason)
			elif _required.has(p): required_status = status(_required)
			return
		var lease := _lease(p,{"pixel":p,"assignment":slot.assignment,"slot":slot.slot,
			"request":slot.request,"revision":slot.revision})
		# terrain-v1 permits seasonal eligibility only for decoration. The
		# immutable support inputs must still match before reusing a body.
		if slot.get("season_only",false) and coverage.usable(p) and coverage.active[p].cell._source == slot.cell._source:
			var old: RefCounted = coverage.active[p]
			slot.assignment = old.lease.assignment
			lease.assignment = slot.assignment
			old.cell = slot.cell
			old.lease = lease
			slot.erase("season_only")
			_queue.erase(p)
			coverage._decorations[p] = true
			_count("season_changes")
			return
		slot.candidate = coverage.stage(slot,lease,region.region)
		if not slot.candidate.art_error.is_empty():
			slot.reason = slot.candidate.art_error
			slot.phase = "failed"
			_unstage(slot)
			_release_cell(slot)
			_queue.erase(p)
			if _batch.has(p): _abort(slot.reason)
			elif _required.has(p): required_status = status(_required)
			return
		_count("staged")
	var binding: RefCounted = slot.candidate
	if not slot.get("built",false):
		if not binding.rows(Cell.SIDE+1 if immediate else 8): return
		if not binding.build(): return _fault(p,Cell.fail("Terrain mesh unavailable at "+str(p)))
		slot.built = true
		if not immediate: return
	if _admission.is_valid() and not _admission.call(binding.lease.duplicate(true)): return
	if not _current() or not is_same(slot,_slots.get(p)) or slot.get("candidate") != binding: return
	slot.staged = true
	_queue.erase(p)
	var group := {}
	var members: Array = _batch.keys() if _batch.has(p) else [p]
	for pixel: Vector2i in members:
		var s: Dictionary = _slots[pixel]
		if not s.get("staged",false): return
		var lease: Dictionary = s.candidate.lease
		if not _compatible(s) or lease.pixel != pixel or lease.slot != s.slot or lease.assignment != s.assignment or lease.request != s.request or lease.revision != s.revision or lease.get("operation") != _temporary.get(pixel,_owner.get("operation")):
			return _abort("Obsolete terrain binding.")
		group[pixel] = s.candidate
	var exchanged: Dictionary = coverage.exchange(group)
	if not exchanged.ok: return _fault(p,exchanged)
	for pixel: Vector2i in group:
		_slots[pixel].erase("candidate")
		_unstage(_slots[pixel])
		_count("installed")
	if _batch.has(p):
		_batch = {}
		_retry = false
		conflict = {}
	required_status = status(_required)

## Recheck just the consumers' swept footprints. No window scan while idle.
func paths(groups: Array) -> Dictionary:
	if coverage == null or not _current(): return Cell.fail("No current physical assignment.")
	for pixels: Dictionary in groups:
		if coverage.path(pixels): continue
		for p: Vector2i in pixels:
			var s: Dictionary = _slots.get(p,{})
			if s.is_empty(): return Cell.fail("Terrain demand lost.")
			if coverage.usable(p): continue
			if s.phase == "failed": return Cell.fail(s.reason)
			if coverage.active.has(p) and _batch.is_empty(): replace([p],true)
			return {"ok":true,"pending":true}
		return Cell.fail(conflict.get("reason","Incompatible terrain seam."))
	return {"ok":true,"pending":false}
