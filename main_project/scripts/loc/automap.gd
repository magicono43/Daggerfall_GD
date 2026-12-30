extends RefCounted
## LOC is the only disclosure/annotation authority. Scan results are committed
## synchronously behind current scope, visit and geometry fences, then released.
signal view_invalidated

const Memory = preload("res://scripts/loc/automap_memory.gd")
const Index = preload("res://scripts/loc/automap_index.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const C = preload("res://scripts/save/native_context.gd")
const FAN_YAWS := [0.0,-20.0,20.0,-40.0,40.0]
var memory = Memory.new()
var _core: WeakRef
var _view: WeakRef
var _scope = ""
var _ticket = {}
var _index: RefCounted
var _fresh := {} # One private candidate until first use or destination retirement.
var _content = -1
var _policy = {}
var _elapsed = 0.0
var _fan := {} # Pending bearings and source keys for survey selection only. Never retain ray results.
var _survey = {} # One unfinished bounded visible-surface sweep; never SAVE.
var _index_failure = {} # Same-incarnation failure, until inputs change or retire.
var _failed_ticket = {}
var revision = 0
var _annotations := 0 # Live edit cursor. Never persisted or used to grant discovery.
var measurements = {}
func _init(core: RefCounted) -> void: _core = weakref(core)
func bind_view(view: RefCounted) -> void: _view = weakref(view)
func fail(reason: String) -> Dictionary: return Memory.fail(reason)
func _assembly() -> Node: return _core.get_ref().placement.assembly
func profile() -> Dictionary:
	var definitions: RefCounted = _core.get_ref().actors.definitions
	if definitions == null: return fail("Automap definitions are unavailable.")
	var read: Dictionary = definitions.query("loc.automap","profiles","default")
	return {"ok":true,"value":read.record.value,"content":definitions.content_ticket()} if read.ok else read
func ensure() -> Dictionary:
	var c: RefCounted = _core.get_ref(); var session: String = c.snapshot().session
	if session.is_empty() or not c.snapshot().ready or c.busy(): return fail("Ready dungeon context required.")
	var context: Dictionary = c.world.automap_context(session)
	if not context.ok: return context
	if _scope != session:
		if not _scope.is_empty(): return fail("Previous automap scope was not retired.")
		var p = profile()
		if not p.ok: return p
		_scope = session; _policy = p.value; _content = int(p.content)
	var new_visit: bool = memory.state.active != context.context
	if new_visit:
		_cancel_scan()
		var visited = memory.visit(c.player_actor,context.context,_policy.retention)
		if not visited.ok: return visited
		view_invalidated.emit()
		revision += 1
	if _index == null or not c.world.layout_ticket_matches(context.context.layout,_ticket):
		var ticket: Dictionary = c.world.native_layout_ticket(context.context.layout)
		if ticket == _failed_ticket: return _index_failure.duplicate(true)
		var prepared = prepare_index(ticket)
		if not prepared.ok: return prepared
	if new_visit:
		var pose: Dictionary = c.placement.automap_context(_scope,_ticket)
		if pose.ok:
			var entry: Dictionary = _assembly().automap_ray(_ticket,pose.position,pose.position+Vector3.DOWN*4.0,pose.excluded)
			var id: String = _index.hit_segment(entry)
			if not id.is_empty(): memory.current().entrance = {"segment":id,"compatibility":_index.segments[id].compatibility,"anchor":C.vector(entry.local_position)}
	return {"ok":true}

# A new session and a same-session return have separate authorities. Building
# grants no knowledge. Only ensure() can commit for the current live visit.
func _index_request_current(owner: Object, operation: Dictionary, ticket: Dictionary) -> bool:
	var c: RefCounted = _core.get_ref()
	if c.fresh_entry_current(owner,operation): return true
	return owner == c.world.visit and c.crossing_current(operation) and c.world.visit.preparing_return(operation,ticket)

func begin_fresh_index(owner: Object, operation: Dictionary, ticket: Dictionary) -> void:
	if OS.get_processor_count() < 4 or not _fresh.is_empty() or not _index_request_current(owner,operation,ticket): return
	var assembly := _assembly()
	var script: Script = assembly.get_script()
	if script == null or script.resource_path != "res://scripts/loc/location_assembly.gd": return
	var source: Dictionary = assembly.automap_sources(ticket)
	if not source.ok: return
	var candidate := Index.new()
	var thread := Thread.new()
	var interrupt := Semaphore.new()
	if thread.start(candidate.build.bind(Index.capture(source),interrupt)) != OK: return
	_fresh = {"ticket":ticket.duplicate(true),"operation":operation.duplicate(true),"scope":operation.scope,
		"version":source.version,"candidate":candidate,"thread":thread,"interrupt":interrupt}

func _discard_fresh_index() -> void:
	if _fresh.has("thread"):
		_fresh.interrupt.post()
		_fresh.thread.wait_to_finish()
	_fresh.clear()

func finish_fresh_index(owner: Object, operation: Dictionary, keep: bool) -> void:
	if _fresh.get("operation") != operation or not _fresh.has("thread"): return
	if not keep: return _discard_fresh_index()
	var started := Time.get_ticks_usec()
	var result: Variant = _fresh.thread.wait_to_finish()
	_fresh.erase("thread")
	_fresh.erase("interrupt")
	if not result is Dictionary or not result.has("ok") or not _index_request_current(owner,operation,_fresh.ticket):
		_fresh.clear()
		return
	result["join_usec"] = Time.get_ticks_usec()-started
	_fresh.erase("operation")
	_fresh.result = result

func prepare_index(ticket: Dictionary) -> Dictionary:
	var source: Dictionary = _assembly().automap_sources(ticket)
	var candidate: RefCounted
	var result := {}
	if _fresh.has("result"):
		if source.ok and _fresh.ticket == ticket and _fresh.scope == _scope and _fresh.version == source.get("version"):
			if not _fresh.result.ok or _fresh.candidate.attach_sources(source):
				candidate = _fresh.candidate
				result = _fresh.result
		_fresh.clear()
	if candidate == null:
		candidate = Index.new()
		result = candidate.prepare(source)
	if not result.ok:
		_failed_ticket = ticket.duplicate(true); _index_failure = result.duplicate(true); return result
	_failed_ticket.clear(); _index_failure.clear()
	if _index != null: view_invalidated.emit()
	_ticket = ticket.duplicate(true); _index = candidate
	_cancel_scan()
	memory.reconcile(_index); revision += 1
	measurements = result.duplicate(true)
	return {"ok":true}
func current(scope: String) -> bool:
	var c: RefCounted = _core.get_ref()
	if scope != _scope or scope != c.snapshot().session or _index == null or not c.world.layout_ticket_matches(memory.state.active.get("layout",""),_ticket) or c.actors.definitions.content_ticket() != _content: return false
	var committed: Dictionary = c.world.automap_context(scope)
	return committed.get("ok",false) and committed.context == memory.state.active and _assembly().geometry_context(_ticket).get("ok",false)
func translate_frame(delta: Vector3) -> void:
	if _ticket.is_empty(): return
	# The pending bearing/survey owns only an eye and stable candidates.
	# Rebuild any detached geometry projection on its next reader request.
	if not _fan.is_empty(): _fan.eye += delta
	if not _survey.is_empty(): _survey.eye += delta
	revision += 1

func _cancel_scan() -> void:
	_elapsed = 0.0
	_fan.clear()
	_survey.clear()

## Only a committed departure releases this visit. Character knowledge survives
## outside without a live LOC index, fan, view, disclosure or arrival marker.
func depart(owner: RefCounted, scope: String) -> void:
	var c: RefCounted = _core.get_ref()
	if scope != _scope or owner not in [c.world.visit,c.world.crossing] or c.world._state.area.kind != "exterior": return
	_cancel_scan()
	memory.depart(_policy.retention)
	view_invalidated.emit()
	_index = null
	_ticket.clear()
	_failed_ticket.clear()
	_index_failure.clear()
	_discard_fresh_index()
	measurements.clear()
	revision += 1

func _dormant(scope: String) -> bool:
	var c: RefCounted = _core.get_ref()
	return scope == _scope and scope == c.snapshot().session and memory.state.active.is_empty() and c.world._state.get("area",{}).get("kind") == "exterior" and c.world._state.has("traversal")

func advance(delta: float) -> void:
	var c: RefCounted = _core.get_ref()
	if memory.state.active.is_empty() and (_dormant(_scope) or c.world.outdoors()): return
	if not c.snapshot().ready or c.busy() or c._save_capture:
		_cancel_scan()
		return
	var ready = ensure()
	if not ready.ok or not c.gates.simulation() or _view == null or _view.get_ref() == null:
		_cancel_scan()
		return
	var view: Dictionary = _view.get_ref().automap_context(_scope)
	var body: Dictionary = c.placement.automap_context(_scope,_ticket)
	if not view.ok or not body.ok:
		_cancel_scan()
		return
	if not _survey.is_empty():
		advance_survey(view,body.excluded)
		if not _survey.is_empty(): return
	_elapsed += delta
	if not _fan.is_empty():
		_advance_fan(view,body.excluded)
		return
	if _elapsed < float(_policy.scan.interval_s): return
	_elapsed = 0
	var assembly := _assembly()
	if assembly.has_method("prepared_automap_queries") and assembly.prepared_automap_queries() == true:
		_fan = {"next":0,"sources":{},"eye":view.eye,"forward":view.forward,"mechanisms":assembly.automap_revision(_ticket)}
		_advance_fan(view,body.excluded)
	else:
		scan(view,body.excluded)

## Each bearing earns its own hits immediately from the current eye. Survey
## selection gets a separate update. Its hints never authorize a disclosure.
func _advance_fan(view: Dictionary, excluded: Array[RID]) -> void:
	var assembly := _assembly()
	if not eligible_context(view,excluded) or not assembly.has_method("prepared_automap_queries") or assembly.prepared_automap_queries() != true:
		_cancel_scan()
		return
	var mechanisms: int = assembly.automap_revision(_ticket)
	if mechanisms != _fan.mechanisms or view.eye.distance_to(_fan.eye) > 0.5 or view.forward.dot(_fan.forward) < 0.99:
		_fan.sources.clear()
		_fan.eye = view.eye
		_fan.forward = view.forward
		_fan.mechanisms = mechanisms
	var next: int = _fan.next
	if next == FAN_YAWS.size():
		_prepare_survey(_fan.sources,view.eye,view.forward)
		_fan.clear()
		return
	var result := _scan_prepared(view,excluded,next)
	if not result.ok:
		_cancel_scan()
		return
	_fan.next = next+1

func scan(view: Dictionary, excluded: Array[RID]) -> Dictionary:
	if not eligible_context(view,excluded): return fail("Actual eligible MOVE exploration context required.")
	var assembly: Node = _assembly()
	return _scan_prepared(view,excluded) if assembly.has_method("prepared_automap_queries") and assembly.prepared_automap_queries() == true else _scan_ordinary(view,excluded)
func _scan_ordinary(view: Dictionary, excluded: Array[RID]) -> Dictionary:
	var started = Time.get_ticks_usec(); var hits = {}; var rays = 0; var hit_sources = {}
	var eye: Vector3 = view.eye; var forward: Vector3 = view.forward; var right: Vector3 = view.right
	var fence: Dictionary = _core.get_ref().world.geometry(_scope)
	var selected = []
	selected.append([eye,Vector3.DOWN,float(_policy.scan.down_m)])
	# A bounded view fan, plus visible receiving floors along five sight lines.
	for yaw: float in [-40.0,-20.0,0.0,20.0,40.0]:
		var direction = forward.rotated(Vector3.UP,deg_to_rad(yaw))
		for pitch: float in [-25.0,0.0,25.0]: selected.append([eye,direction.rotated(right,deg_to_rad(pitch)),float(_policy.scan.range_m)])
		var wall: Dictionary = _assembly().geometry_ray(_ticket,eye,eye+direction*float(_policy.scan.range_m),excluded)
		var distance: float = eye.distance_to(wall.position) if wall.get("found",false) else float(_policy.scan.range_m)
		for fraction: float in [0.25,0.5,0.75]:
			var origin = eye+direction*distance*fraction
			var floor_hit: Dictionary = _assembly().geometry_ray(_ticket,origin,origin+Vector3.DOWN*float(_policy.scan.down_m),excluded)
			if floor_hit.get("found",false): selected.append([eye,(floor_hit.position-eye).normalized(),eye.distance_to(floor_hit.position)+0.015])
	for ray: Array in selected:
		var direction: Vector3 = ray[1]; var length_: float = ray[2]
		var hit: Dictionary = _assembly().automap_ray(_ticket,ray[0],ray[0]+direction*length_,excluded); rays += 1
		if rays == 1: measurements.last_down = hit.duplicate(true); measurements.last_down.erase("ticket"); measurements.eye = eye
		var id: String = _index.hit_segment(hit)
		if id.is_empty(): continue
		# Protection witnesses use the true moving collision, never map collision.
		var side = direction.cross(Vector3.UP).normalized()
		if side.length_squared() < 0.5: side = Vector3.RIGHT
		var valid = true
		for offset: Vector3 in [side*float(_policy.scan.protection_m),direction.cross(side).normalized()*float(_policy.scan.protection_m)]:
			var witness: Dictionary = _assembly().geometry_ray(_ticket,eye+offset,eye+offset+direction*length_,excluded); rays += 1
			if not _same_scan_surface(witness,hit): valid = false; break
		if valid: hits[id] = true; hit_sources[_index.segments[id].source] = true
	return _finish_scan(started,hits,hit_sources,rays,eye,forward,fence)
func _finish_scan(started: int, hits: Dictionary, hit_sources: Dictionary, rays: int, eye: Vector3, forward: Vector3, fence: Dictionary, prepared := false, partial := false) -> Dictionary:
	if not current(_scope) or fence != _core.get_ref().world.geometry(_scope): return fail("Exploration context changed before disclosure.")
	var changed = false
	for id: String in hits: changed = _discover(id,eye) or changed
	if changed: revision += 1
	if partial: _fan.sources.merge(hit_sources)
	else: _prepare_survey(hit_sources,eye,forward)
	measurements.scan_usec = Time.get_ticks_usec()-started; measurements.scan_rays = rays; measurements.disclosed = memory.current().discovery.size()
	measurements.scan_physics_frame = Engine.get_physics_frames(); measurements.prepared_queries = prepared
	return {"ok":true,"changed":changed,"count":hits.size()}

# Only protected hits reach this point. The unit of discovery can be larger
# than the saved triangle, but never crosses a placement or the sight limit.
# A restored partial surface stays partial until exploration earns new hits.
func _discover(id: String, eye: Vector3) -> bool:
	var segment: Dictionary = _index.segments[id]
	var changed := memory.discover(id,segment.compatibility)
	if _policy.get("discovery","triangles") != "classic-pieces" or segment.piece == null: return changed
	var piece: Dictionary = segment.piece
	if piece.members.size() < 2: return changed
	var box: AABB = piece.bounds
	var authored_eye: Vector3 = eye-_core.get_ref().world.spatial.translation
	var farthest := (box.get_center()-authored_eye).abs()+box.size*0.5
	var limit := float(_policy.scan.range_m)
	if farthest.length_squared() > limit*limit: return changed
	# A familiar hit may belong to a partially explored save, or a piece
	# that was previously too distant to discover in full.
	if not changed and memory.current().highlights.has_all(piece.members): return false
	for member: String in piece.members:
		memory.discover(member,_index.segments[member].compatibility)
	return true

func _prepare_survey(hit_sources: Dictionary, eye: Vector3, forward: Vector3) -> void:
	var poses = {}
	for key: String in hit_sources: poses[key] = _assembly().automap_transform(_ticket,key)
	var candidates: Array = _index.survey_candidates(hit_sources,poses,eye,forward,float(_policy.scan.range_m),memory.current().highlights)
	if not candidates.is_empty(): _survey = {"eye":eye,"forward":forward,"visit":memory.state.active.visit,"mechanisms":_assembly().automap_revision(_ticket),"candidates":candidates,"cursor":0}

func _scan_prepared(view: Dictionary, excluded: Array[RID], bearing := -1) -> Dictionary:
	var started := Time.get_ticks_usec()
	var partial := bearing >= 0
	var down := bearing <= 0
	var yaws := [FAN_YAWS[bearing]] if partial else [-40.0,-20.0,0.0,20.0,40.0]
	var fence: Dictionary = _core.get_ref().world.geometry(_scope)
	var assembly: Node = _assembly()
	var eye: Vector3 = view.eye; var forward: Vector3 = view.forward; var right: Vector3 = view.right
	var directions := []; var requests := []
	for yaw: float in yaws:
		var direction: Vector3 = forward.rotated(Vector3.UP,deg_to_rad(yaw)); directions.append(direction)
		requests.append({"from":eye,"to":eye+direction*float(_policy.scan.range_m),"map":false})
	var walls: Dictionary = assembly.automap_query_batch(_ticket,requests,excluded)
	if not walls.ok: return walls
	requests.clear()
	for index in directions.size():
		var wall: Dictionary = walls.hits[index]
		var distance_: float = eye.distance_to(wall.position) if wall.get("found",false) else float(_policy.scan.range_m)
		for fraction: float in [0.25,0.5,0.75]:
			var origin: Vector3 = eye+directions[index]*distance_*fraction
			requests.append({"from":origin,"to":origin+Vector3.DOWN*float(_policy.scan.down_m),"map":false})
	var floors: Dictionary = assembly.automap_query_batch(_ticket,requests,excluded)
	if not floors.ok: return floors
	var selected: Array = []
	if down: selected.append([eye,Vector3.DOWN,float(_policy.scan.down_m)])
	for index in directions.size():
		var direction: Vector3 = directions[index]
		for pitch: float in [-25.0,0.0,25.0]: selected.append([eye,direction.rotated(right,deg_to_rad(pitch)),float(_policy.scan.range_m)])
		for fraction in 3:
			var floor_hit: Dictionary = floors.hits[index*3+fraction]
			if floor_hit.get("found",false): selected.append([eye,(floor_hit.position-eye).normalized(),eye.distance_to(floor_hit.position)+0.015])
	requests.clear()
	for ray: Array in selected: requests.append({"from":ray[0],"to":ray[0]+ray[1]*ray[2],"map":true})
	var mapped: Dictionary = assembly.automap_query_batch(_ticket,requests,excluded)
	if not mapped.ok: return mapped
	if down:
		measurements.last_down = mapped.hits[0].duplicate(true); measurements.eye = eye
	var rays: int = selected.size()
	var highlights: Dictionary = memory.current().highlights
	var candidates := []; requests.clear()
	for index in selected.size():
		var hit: Dictionary = mapped.hits[index]; var id: String = _index.hit_segment(hit)
		if id.is_empty(): continue
		# No knowledge to grant and this source is already a survey hint.
		# First sightings, including remembered but unlit surfaces, always
		# require both independent witnesses before anything can be learned.
		if partial and highlights.has(id) and _fan.get("sources",{}).has(_index.segments[id].source): continue
		var direction: Vector3 = selected[index][1]; var length_: float = selected[index][2]
		var side: Vector3 = direction.cross(Vector3.UP).normalized()
		if side.length_squared() < 0.5: side = Vector3.RIGHT
		var offset: Vector3 = side*float(_policy.scan.protection_m)
		candidates.append({"id":id,"hit":hit,"direction":direction,"length":length_,"second":direction.cross(side).normalized()*float(_policy.scan.protection_m)})
		requests.append({"from":eye+offset,"to":eye+offset+direction*length_,"map":false})
	var first: Dictionary = assembly.automap_query_batch(_ticket,requests,excluded)
	if not first.ok: return first
	rays += requests.size(); requests.clear()
	var protected := []
	for index in candidates.size():
		var candidate: Dictionary = candidates[index]; var witness: Dictionary = first.hits[index]
		if not _same_scan_surface(witness,candidate.hit): continue
		protected.append(candidate)
		requests.append({"from":eye+candidate.second,"to":eye+candidate.second+candidate.direction*candidate.length,"map":false})
	var second: Dictionary = assembly.automap_query_batch(_ticket,requests,excluded)
	if not second.ok: return second
	rays += requests.size()
	var hits := {}; var hit_sources := {}
	for index in protected.size():
		var candidate: Dictionary = protected[index]
		if _same_scan_surface(second.hits[index],candidate.hit):
			hits[candidate.id] = true; hit_sources[_index.segments[candidate.id].source] = true
	if partial and (not eligible_context(view,excluded) or _fan.is_empty() or assembly.automap_revision(_ticket) != _fan.mechanisms):
		return fail("Exploration context changed during map scan.")
	return _finish_scan(started,hits,hit_sources,rays,eye,forward,fence,true,partial)
func _same_scan_surface(witness: Dictionary, hit: Dictionary) -> bool:
	if not witness.get("found",false) or witness.get("record") != hit.record: return false
	var separation: Vector3 = witness.position-hit.position
	if separation.length() <= float(_policy.scan.protection_m)*6.0: return true
	# DFU compares paired map and world hits along each ray, not parallel
	# rays against one another. Our rays already use the true collision.
	# At grazing angles require the same oriented plane for farther hits.
	if _policy.get("discovery","triangles") != "classic-pieces": return false
	var normal: Vector3 = hit.get("normal",Vector3.ZERO)
	return normal.dot(witness.get("normal",Vector3.ZERO)) > 0.9999 and absf(normal.dot(separation)) < 0.01

func advance_survey(view: Dictionary, excluded: Array[RID]) -> void:
	if not eligible_context(view,excluded) or _survey.get("visit") != memory.state.active.get("visit") or view.eye.distance_to(_survey.eye) > 0.5 or view.forward.dot(_survey.forward) < 0.99 or _assembly().automap_revision(_ticket) != _survey.mechanisms: _survey.clear(); return
	if _assembly().has_method("prepared_automap_queries") and _assembly().prepared_automap_queries() == true:
		_advance_survey_prepared(view,excluded); return
	var started = Time.get_ticks_usec(); var changed = false
	for step in 8:
		if _survey.cursor >= _survey.candidates.size(): _survey.clear(); break
		var id: String = _survey.candidates[_survey.cursor]; _survey.cursor += 1
		# An earlier hit in this survey may have earned the entire piece.
		if memory.current().highlights.has(id): continue
		var s: Dictionary = _index.segments[id]; var pose: Dictionary = _assembly().automap_transform(_ticket,s.source)
		if not pose.ok: _survey.clear(); break
		var target: Vector3 = pose.transform*s.center
		var eye: Vector3 = view.eye; var direction: Vector3 = (target-eye).normalized(); var distance_: float = eye.distance_to(target)
		var hit: Dictionary = _assembly().automap_ray(_ticket,eye,target+direction*0.01,excluded)
		if _index.hit_segment(hit) != id: continue
		var side = direction.cross(Vector3.UP).normalized()
		if side.length_squared() < 0.5: side = Vector3.RIGHT
		var valid = true
		for offset: Vector3 in [side*float(_policy.scan.protection_m),direction.cross(side).normalized()*float(_policy.scan.protection_m)]:
			var witness: Dictionary = _assembly().geometry_ray(_ticket,eye+offset,target+offset+direction*0.01,excluded)
			if not _same_scan_surface(witness,hit): valid = false; break
		if valid and distance_ <= float(_policy.scan.range_m): changed = _discover(id,eye) or changed
	if changed: revision += 1
	measurements.survey_batch_usec = Time.get_ticks_usec()-started; measurements.disclosed = memory.current().discovery.size()
func _advance_survey_prepared(view: Dictionary, excluded: Array[RID]) -> void:
	var started := Time.get_ticks_usec(); var assembly: Node = _assembly()
	var candidates := []; var requests := []; var finished := false
	var poses := {} # Same pure eight-candidate operation; never a cross-tick pose.
	for step in 8:
		if _survey.cursor >= _survey.candidates.size(): finished = true; break
		var id: String = _survey.candidates[_survey.cursor]; _survey.cursor += 1
		if memory.current().highlights.has(id): continue
		var s: Dictionary = _index.segments[id]
		if not poses.has(s.source): poses[s.source] = assembly.automap_transform(_ticket,s.source)
		var pose: Dictionary = poses[s.source]
		if not pose.ok: finished = true; break
		var target: Vector3 = pose.transform*s.center
		var eye: Vector3 = view.eye; var direction: Vector3 = (target-eye).normalized()
		var side := direction.cross(Vector3.UP).normalized()
		if side.length_squared() < 0.5: side = Vector3.RIGHT
		candidates.append({"id":id,"segment":s,"eye":eye,"target":target,"direction":direction,"side":side,"distance":eye.distance_to(target)})
		requests.append({"from":eye,"to":target+direction*0.01,"map":true})
	var mapped: Dictionary = assembly.automap_query_batch(_ticket,requests,excluded)
	if not mapped.ok: _survey.clear(); return
	var first_candidates := []; requests.clear()
	for index in candidates.size():
		var candidate: Dictionary = candidates[index]; var hit: Dictionary = mapped.hits[index]
		# An obstruction can't win the requested segment. Avoid a full tree
		# traversal for obvious misses, then apply the exact seam rule.
		if not hit.get("found",false) or not hit.get("ok",false): continue
		if hit.record.placement+"/"+hit.record.record != candidate.segment.source: continue
		if not candidate.segment.hit_bounds.has_point(hit.local_position): continue
		if _index.hit_segment(hit) != candidate.id: continue
		candidate.hit = hit; first_candidates.append(candidate)
		var offset: Vector3 = candidate.side*float(_policy.scan.protection_m)
		requests.append({"from":candidate.eye+offset,"to":candidate.target+offset+candidate.direction*0.01,"map":false})
	var first: Dictionary = assembly.automap_query_batch(_ticket,requests,excluded)
	if not first.ok: _survey.clear(); return
	var second_candidates := []; requests.clear()
	for index in first_candidates.size():
		var candidate: Dictionary = first_candidates[index]
		if not _same_scan_surface(first.hits[index],candidate.hit): continue
		second_candidates.append(candidate)
		var offset: Vector3 = candidate.direction.cross(candidate.side).normalized()*float(_policy.scan.protection_m)
		requests.append({"from":candidate.eye+offset,"to":candidate.target+offset+candidate.direction*0.01,"map":false})
	var second: Dictionary = assembly.automap_query_batch(_ticket,requests,excluded)
	# A pure batch cannot dispatch owner callbacks; still fence publication against
	# scope/view/visit and moving-source replacement before granting knowledge.
	if not second.ok or not eligible_context(view,excluded) or _survey.get("visit") != memory.state.active.get("visit") or assembly.automap_revision(_ticket) != _survey.mechanisms: _survey.clear(); return
	var changed := false
	for index in second_candidates.size():
		var candidate: Dictionary = second_candidates[index]
		if _same_scan_surface(second.hits[index],candidate.hit) and candidate.distance <= float(_policy.scan.range_m): changed = _discover(candidate.id,candidate.eye) or changed
	if changed: revision += 1
	if finished: _survey.clear()
	measurements.survey_batch_usec = Time.get_ticks_usec()-started; measurements.disclosed = memory.current().discovery.size()
func eligible_context(view: Dictionary, excluded: Array[RID]) -> bool:
	var c: RefCounted = _core.get_ref()
	if not current(_scope) or not c.snapshot().ready or c.busy() or not c.gates.simulation() or c._save_capture or _view == null or _view.get_ref() == null: return false
	var actual_view: Dictionary = _view.get_ref().automap_context(_scope)
	var actual_body: Dictionary = c.placement.automap_context(_scope,_ticket)
	return actual_view.get("ok",false) and actual_body.get("ok",false) and view == actual_view and excluded == actual_body.excluded
func editable(scope: String) -> bool:
	var c: RefCounted = _core.get_ref()
	return current(scope) and c.snapshot().ready and not c.busy() and not c._save_capture

# Supplying the previous opening makes this a live poll. A revision change
# returns full geometry once, without first generating a throwaway projection.
# No input from a view can add a source or authorize disclosure.
func projection(scope: String, geometry = true, previous: Dictionary = {}, incremental := false) -> Dictionary:
	if not current(scope): return fail("Current automap scope/layout required.")
	var c: RefCounted = _core.get_ref(); var pose: Dictionary = c.placement.automap_context(scope,_ticket)
	var view: Dictionary = _view.get_ref().automap_context(scope) if _view != null and _view.get_ref() != null else {"ok":false}
	if not pose.ok or not view.ok: return fail("Current player pose/view unavailable.")
	var assembly := _assembly()
	var mechanisms: int = assembly.automap_pose_revision(_ticket) if assembly.has_method("automap_pose_revision") else -1
	var read := {"ok":true,"session":scope,"visit":memory.state.active.visit,"layout":memory.state.active.layout,
		"origin":c.world.spatial.translation,"dungeon":not memory.state.active.has("interior"),
		"revision":revision,"mechanisms":mechanisms,"selection":selection_context(),
		"position":pose.position,"forward":view.forward,"eye":view.get("eye",pose.position)}
	if not geometry and not previous.is_empty():
		if previous.get("session") != scope or previous.get("visit") != read.visit or previous.get("layout") != read.layout or previous.get("selection",read.selection).get("address") != read.selection.address:
			return fail("The dungeon map context changed.")
		var edited: bool = previous.get("selection",{}).get("annotations") != _annotations
		geometry = previous.get("revision") != revision or (edited and not incremental)
		# Only the stock provider fences every moving door/panel/lift pose.
		# Custom providers keep their point reads on every requested update.
		if not geometry and mechanisms >= 0 and previous.get("mechanisms") == mechanisms:
			if edited:
				read.annotations_only = true
				read.notes = _pins({})
			elif previous.get("position") == read.position and previous.get("forward") == read.forward and previous.get("eye") == read.eye:
				read.unchanged = true
			else:
				read.pose_only = true
			if edited or read.get("pose_only",false):
				read.micromap = {"player":Index.half_block(pose.position-c.world.spatial.translation)}
			return read
	var m: Dictionary = memory.current(); var entries = []; var transforms = {}
	for id: String in m.discovery:
		if not _index.segments.has(id): continue
		var s: Dictionary = _index.segments[id]
		if m.discovery[id] != s.compatibility: continue
		var source: Dictionary = _index.sources[s.source]
		if not transforms.has(s.source):
			transforms[s.source] = assembly.automap_transform(_ticket,s.source)
		if not transforms[s.source].ok: continue
		var transform: Transform3D = transforms[s.source].transform
		var entry = {"id":id,"compatibility":s.compatibility,"part":source.part,"transform":transform,"current":m.highlights.has(id)}
		if geometry:
			entry.points = s.points.duplicate(); entry.uv = s.uv.duplicate(); entry.uv2 = s.uv2.duplicate(); entry.material = source.material
			entry.edges = s.edges
		entries.append(entry)
	var entrance := {}
	# The full coarse footprint is independent of the earned 3D entries above.
	var micro := {"cells":_index.cells.duplicate(),"player":Index.half_block(pose.position-c.world.spatial.translation)}
	var e: Dictionary = m.entrance
	if not e.is_empty() and _index.segments.has(e.segment) and memory.disclosed(e.segment,e.compatibility):
		var source: String = _index.segments[e.segment].source
		if _index.segments[e.segment].compatibility == e.compatibility and transforms.get(source,{}).get("ok",false):
			entrance = {"position":transforms[source].transform*C.unpack(e.anchor)}
			# Keep the physical arrival's disclosure gate and beacon. The
			# validated start already uses layout coordinates, before rebasing.
			if read.dungeon and _policy.get("entrance_source","start") == "start" and _index.start_cell != null:
				micro.entrance = _index.start_cell
			else:
				micro.entrance = Index.half_block(entrance.position-read.origin)
	read.entries = entries
	read.notes = _pins(transforms)
	read.entrance = entrance
	read.micromap = micro
	read.routes = _routes(transforms)
	if geometry or previous.is_empty(): read.profile = _policy.duplicate(true)
	if mechanisms < 0 and (read.revision != revision or not current(scope)): return fail("The dungeon map context changed.")
	return read
func _on_surface(segment: Dictionary, point: Vector3) -> bool:
	if not point.is_finite() or not Index.Frame.bounded(point): return false
	var p: PackedVector3Array = segment.points
	return preload("res://scripts/loc/climb_mesh.gd").closest(point,p[0],p[1],p[2]).distance_to(point) <= 0.002

func _pins(transforms: Dictionary) -> Array:
	var notes := []
	for n: Dictionary in memory.current().notes.values():
		if not memory.disclosed(n.segment,n.compatibility): continue
		var s: Dictionary = _index.segments.get(n.segment,{})
		if s.get("compatibility") != n.compatibility or not _on_surface(s,C.unpack(n.anchor)): continue
		if not transforms.has(s.source): transforms[s.source] = _assembly().automap_transform(_ticket,s.source)
		if transforms[s.source].ok:
			notes.append(n.merged({"position":transforms[s.source].transform*C.unpack(n.anchor)}).duplicate(true))
	return notes

## Called only after MOVE has committed the directed, same-visit displacement.
## Learning a connection grants no surface disclosure at either end.
func dungeon_route(owner: Node, op: Dictionary, arrival: Dictionary) -> Dictionary:
	var unavailable := fail("Committed portal has no current compatible map binding.")
	if not arrival.get("ok",false) or arrival.get("kind") != "teleported" or owner != _assembly().mechanism_owner() or not owner.script_current(op) or op.kind != 14: return unavailable
	if not ensure().ok or owner.ticket != _ticket: return unavailable
	var pose: Dictionary = _core.get_ref().placement.automap_context(_scope,_ticket)
	if not pose.ok or pose.position.distance_to(C.unpack(arrival.position)) > 0.001: return unavailable
	var source := _endpoint(op.origin,pose.excluded)
	var destination := _endpoint(op.destination.origin,pose.excluded)
	if source.is_empty() or destination.is_empty(): return unavailable
	var learned: Dictionary = memory.learned_route({"status":"committed","visit":memory.state.active.visit,
		"authored_route":owner._targets[op.key].id,"route_compatibility":Hash.digest(op),
		"source":source,"destination":destination})
	if learned.ok: revision += 1
	return learned

func _endpoint(point: Vector3, excluded: Array[RID]) -> Dictionary:
	var local: Vector3 = point+_core.get_ref().world.spatial.translation
	for offset: Vector3 in PROBES:
		var hit: Dictionary = _assembly().automap_ray(_ticket,local+Vector3.UP*0.15,local+offset,excluded)
		var id: String = _index.hit_segment(hit)
		if id.is_empty(): continue
		var segment: Dictionary = _index.segments[id]
		var frame: Dictionary = _assembly().automap_transform(_ticket,segment.source)
		if frame.ok:
			return {"segment":id,"compatibility":segment.compatibility,"anchor":C.vector(point)}
	return {}

const PROBES = [Vector3.DOWN*6,Vector3.FORWARD*2,Vector3.BACK*2,Vector3.LEFT*2,Vector3.RIGHT*2]

# A changed/moved support must still meet the same layout-space probe.
# Test only the earned triangle. Never survey another surface from a view.
func _supports(point: Vector3, segment: Dictionary, pose: Transform3D) -> bool:
	var p: PackedVector3Array = segment.points
	var inverse := pose.affine_inverse()
	var start := inverse*(point+Vector3.UP*0.15)
	for offset: Vector3 in PROBES:
		var end := inverse*(point+offset)
		# Tolerate the same 2 mm seam as the collision index.
		var hit: Variant = Plane(p[0],p[1],p[2]).intersects_segment(start,end)
		if hit != null and _on_surface(segment,hit): return true
	return false

func _routes(transforms: Dictionary) -> Array:
	if memory.current().routes.is_empty(): return []
	var owner: Node = _assembly().mechanism_owner()
	if owner == null or not owner.live(): return []
	var shown := []
	for route: Dictionary in memory.routes(owner.route_bindings):
		var points := []
		for endpoint: Dictionary in [route.source,route.destination]:
			var s: Dictionary = _index.segments.get(endpoint.segment,{})
			if s.get("compatibility") != endpoint.compatibility or not transforms.get(s.source,{}).get("ok",false): break
			var point: Vector3 = C.unpack(endpoint.anchor)+_core.get_ref().world.spatial.translation
			if not _supports(point,s,transforms[s.source].transform): break
			points.append(point)
		if points.size() == 2: shown.append(route.merged({"points":points,"basis":owner.route_frames[route.authored_route]}))
	return shown

func selection_context() -> Dictionary:
	return {"address":memory._active_key,"character":memory.state.character,"visit":memory.state.active.get("visit",""),
		"layout":memory.state.active.get("layout",""),"annotations":_annotations}

func _valid_target(scope: String, hit: Dictionary, id: String) -> bool:
	if not editable(scope) or not hit.has_all(["segment","compatibility","anchor"]) or not hit.segment is String or not hit.anchor is Vector3: return false
	var expected := selection_context()
	for field in expected:
		if hit.get(field) != expected[field]: return false
	var s: Dictionary = _index.segments.get(hit.segment,{})
	if s.is_empty() or hit.compatibility != s.compatibility or not memory.disclosed(hit.segment,s.compatibility): return false
	if not _on_surface(s,hit.anchor) or not _assembly().automap_transform(_ticket,s.source).ok: return false
	if id.is_empty(): return not hit.has("note")
	var saved: Dictionary = memory.current().notes.get(id,{})
	return not saved.is_empty() and hit.get("note") == id and saved.segment == hit.segment and saved.compatibility == hit.compatibility and C.unpack(saved.anchor) == hit.anchor and hit.get("text") == saved.text

func edit_note(scope: String, hit: Dictionary, text: String, id := "") -> Dictionary:
	if not _valid_target(scope,hit,id): return fail("Current compatible disclosed selection required.")
	var result = memory.note(hit.segment,hit.compatibility,hit.anchor,text,int(_policy.notes.max_chars),id)
	if result.ok: _annotations += 1
	return result

func remove_note(scope: String, id: String, visit: String, hit := {}) -> Dictionary:
	if visit != hit.get("visit") or id.is_empty() or not _valid_target(scope,hit,id): return fail("Current compatible note required.")
	var result = memory.remove(id)
	if result.ok: _annotations += 1
	return result

func notes_archive(scope: String, visit: String) -> Dictionary:
	if not current(scope) or visit != memory.state.active.visit: return fail("Current map visit required.")
	var notes = []; var ids: Array = memory.current().notes.keys(); ids.sort()
	for id: String in ids: notes.append(memory.current().notes[id].text)
	return {"ok":true,"notes":notes}
func retire(scope: String) -> void:
	if _fresh.get("scope") == scope: _discard_fresh_index()
	if scope != _scope: return
	_cancel_scan()
	view_invalidated.emit()
	_scope = ""; _ticket.clear(); _index = null; _policy.clear(); _content = -1; revision = 0; _annotations = 0; measurements.clear(); memory = Memory.new()
	_failed_ticket.clear(); _index_failure.clear()
func save_revision(_scope_: String) -> String: return Hash.digest(memory.state)
func save_capture(request: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if not c._save_capture or request.get("session") != c.snapshot().session: return fail("Actual native capture fence required.")
	if memory.state.character.is_empty():
		if c.world.automap_context(request.session).ok: return fail("Dungeon map visit/index is not ready.")
		return {"ok":true,"payload":{"schema":Memory.VERSION,"disabled":true}}
	if not current(request.session) and not _dormant(request.session): return fail("Required map layout unavailable.")
	var payload: Dictionary = memory.state.duplicate(true)
	if c.world._state.knowledge.has("discovery"): payload["owner"] = c.world._state.knowledge.discovery.character
	return {"ok":true,"payload":preload("res://scripts/save/bounded_json.gd").normalize(payload)}
func save_validate(p: Dictionary) -> Dictionary:
	if p == {"schema":Memory.VERSION,"disabled":true}: return {"ok":true}
	if p.has("owner"):
		if not preload("res://scripts/item/identity_allocator.gd").valid(p.owner): return fail("Invalid automap character.")
		p = p.duplicate()
		p.erase("owner")
	var checked: Dictionary = memory.validate(p)
	if not checked.ok: return checked
	for m: Dictionary in Memory.scoped(p).maps.values():
		if m.routes.is_empty(): continue
		var a := _assembly()
		if a == null or not m.interior.is_empty() or m.layout != m.site or not m.layout.begins_with("packs/classic#place-"):
			return fail("Dungeon route knowledge needs its original layout.")
		var input: Dictionary = a.layouts.location_inputs(a.registry,m.layout)
		if not input.ok: return fail("Route source layout unavailable.")
		var authored := {}
		for op: Dictionary in input.data.get("classic_dungeon",{}).get("program",{}).values():
			if op.kind == 14: authored["mechanism-"+Hash.digest([m.layout,op.key])] = op
		for route: Dictionary in m.routes.values():
			var op: Dictionary = authored.get(route.authored_route,{})
			if op.is_empty() or Hash.digest(op) != route.route_compatibility or C.unpack(route.source.anchor) != op.origin or C.unpack(route.destination.anchor) != op.destination.origin:
				return fail("Directed teleport endpoints or source changed.")
			for end: Dictionary in [route.source,route.destination]:
				if not end.segment.begins_with("segment-") or end.segment.length() != 72: return fail("Invalid endpoint disclosure binding.")
			authored.erase(route.authored_route)
	return checked
func save_validate_links(payloads: Dictionary) -> Dictionary:
	var p: Dictionary = payloads.get("base/automap",{}); var w: Dictionary = payloads.get("base/world",{})
	var first := preload("res://scripts/world/dungeon_visit.gd").unvisited(w)
	if p.get("disabled",false):
		if first: return {"ok":w.area.kind == "exterior"}
		return {"ok":w.get("area",{}).get("kind") != "dungeon" and not w.has("traversal")}
	if p.get("owner") != w.get("knowledge",{}).get("discovery",{}).get("character"): return fail("WORLD and LOC require the same save character.")
	p = Memory.scoped(p)
	if w.get("area",{}).get("kind") in ["exterior","building"] and w.has("traversal"):
		var active := {}
		if w.area.kind == "building":
			active = {"site":w.location,"layout":w.layout,"visit":w.area.visit,"interior":w.area.instance}
			if p.maps.get(Memory.address(active),{}).get("visit") != w.area.visit: return fail("Missing current placed interior map.")
		if first:
			if p.character != payloads.get("base/character",{}).get("player") or p.active != active or not p.recency.is_empty(): return fail("Invalid exterior map identity.")
			for known: Dictionary in p.maps.values():
				if known.interior.is_empty(): return fail("Unvisited dungeon cannot have map memory.")
			return {"ok":true}
		var site := Memory.address({"site":w.traversal.get("site",w.area.get("parent_site",w.location)),"layout":w.traversal.dungeon})
		var m: Dictionary = p.get("maps",{}).get(site,{})
		var resolved := profile()
		if not resolved.ok or p.get("character") != payloads.get("base/character",{}).get("player") or p.get("active") != active or p.recency.is_empty() or p.recency.back() != site or m.get("layout") != w.traversal.dungeon or m.get("visit") != w.visit.id or m.get("entrance") != {} or (not resolved.value.retention.highlight_carryover and not m.highlights.is_empty()): return fail("Dormant map must match the departed visit.")
		return {"ok":true}
	if p.get("character") != payloads.get("base/character",{}).get("player") or p.get("active") != {"site":w.get("location"),"layout":w.get("layout"),"visit":w.get("visit",{}).get("id")}: return fail("Required automap character/layout/visit join changed.")
	return {"ok":true}
func save_restore_dependencies(p: Dictionary) -> Dictionary:
	return {"ok":true,"identities":[],"references":[] if p.get("disabled",false) else [{"participant":"base/character","scope":"character","kind":"actor","id":p.character}],"later":[]}
func save_reconstruction_validate(packet: Dictionary) -> Dictionary:
	var checked = save_validate(packet.payload)
	return {"ok":true,"request":packet,"phases":["hydrate","link"]} if checked.ok else checked
func save_reconstruct(packet: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if not c.reconstruction.participant_current(self,packet): return fail("Exact automap reconstruction packet required.")
	if packet.phase == "hydrate":
		if not _scope.is_empty(): return fail("Clean map owner required.")
		var p = profile()
		if not p.ok: return p
		_scope = packet.ticket.scope; _policy = p.value; _content = int(p.content)
		if not packet.payload.get("disabled",false):
			var saved: Dictionary = packet.payload.duplicate(true)
			saved.erase("owner")
			memory.state = Memory.scoped(saved)
			if not memory.state.active.is_empty():
				var indexed = prepare_index(c.world.native_layout_ticket(memory.state.active.layout))
				if not indexed.ok: return indexed
			memory.trim(_policy.retention) # Current cap, saved order; no new visit.
		return {"ok":true,"request":packet,"identities":[]}
	if packet.phase == "link": return {"ok":true,"request":packet,"linked":packet.payload.get("disabled",false) or current(_scope) or _dormant(_scope)}
	return fail("Unsupported automap phase.")

