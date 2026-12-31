extends RefCounted
## One mailbox per LOC host. Only the main thread assigns handles and
## consumes deliveries. No scene, owner, file handle or callback in a job.
const Layouts = preload("res://scripts/data/layout_inputs.gd")
const Doors = preload("res://scripts/data/classic_buildings.gd")
const Model = preload("res://scripts/data/classic_model.gd")
const Geometry = preload("res://scripts/loc/dungeon_geometry.gd")
const Frame = Geometry.Frame
const LIMIT := 3 # two live, plus a cancelled computation winding down
const SOURCE_LIMIT := 1152 * 1024
const VERTEX_LIMIT := 65536
var _thread: Thread
var _lock := Mutex.new()
var _wake := Semaphore.new()
var _slots := {}
var _serial := 0
var _stop := false
var _running := 0
var _signalled := false

func start() -> bool:
	if _thread != null: return true
	if _stop: return false
	_thread = Thread.new()
	if _thread.start(_run,Thread.PRIORITY_LOW) == OK: return true
	_thread = null
	_stop = true
	return false

func submit(input: Dictionary, required: bool) -> int:
	if _thread == null or input.bytes > SOURCE_LIMIT: return 0
	_lock.lock()
	if _slots.size() >= LIMIT:
		_lock.unlock()
		return 0
	_serial += 1
	_slots[_serial] = {"input":input,"required":required,"queued":Time.get_ticks_usec(),"cancel":Semaphore.new()}
	if not _signalled:
		_signalled = true
		_wake.post()
	_lock.unlock()
	return _serial

func priority(handle: int, required: bool) -> void:
	_lock.lock()
	if _slots.has(handle): _slots[handle].required = required
	_lock.unlock()

func cancel(handle: int) -> void:
	_lock.lock()
	var slot: Dictionary = _slots.get(handle,{})
	if handle != 0 and _running == handle:
		slot.cancel.post()
		slot.cancelled = true
	else:
		_slots.erase(handle)
	_lock.unlock()

func take(handle: int) -> Dictionary:
	_lock.lock()
	var result: Dictionary = _slots.get(handle,{}).get("result",{})
	if not result.is_empty(): _slots.erase(handle)
	_lock.unlock()
	return result

func count() -> int:
	_lock.lock()
	var n := _slots.size()
	_lock.unlock()
	return n

func shutdown() -> void:
	if _thread == null: return
	_lock.lock()
	_stop = true
	if _running != 0: _slots[_running].cancel.post()
	_lock.unlock()
	_wake.post()
	_thread.wait_to_finish()
	_thread = null
	_slots.clear()

func _compute(input: Dictionary, interrupt: Semaphore) -> Dictionary:
	return prepare(input,interrupt)

func _run() -> void:
	while true:
		_wake.wait()
		_lock.lock()
		_signalled = false
		while not _stop:
			var next := 0
			for id: int in _slots:
				if not _slots[id].has("input"): continue
				if next == 0: next = id
				if _slots[id].required:
					next = id
					break
			if next == 0: break
			_running = next
			var slot: Dictionary = _slots[next]
			var input: Dictionary = slot.input
			var interrupt: Semaphore = slot.cancel
			var queued: int = slot.queued
			slot.erase("input")
			_lock.unlock()
			var began := Time.get_ticks_usec()
			var result := _compute(input,interrupt)
			var bytes: int = input.bytes
			input = {}
			result.worker = [began-queued,Time.get_ticks_usec()-began,OS.get_thread_caller_id(),bytes]
			_lock.lock()
			_running = 0
			if slot.has("cancelled"): _slots.erase(next)
			else: slot.result = result
			_lock.unlock()
			# Drop cancelled results outside the lock, including large trees.
			slot = {}
			result = {}
			_lock.lock()
		var done := _stop
		_lock.unlock()
		if done: return

static func prepare(input: Dictionary, interrupt: Semaphore) -> Dictionary:
	if input.stage == "rmb":
		return Layouts.decode_selected(input.read,input.placement.block,input.raw,input.mapping,{},input.ticket,true)
	var block: Dictionary = input.block
	var planes := {}
	var inspect := func(r: Dictionary,guard: Dictionary):
		if not planes.has(r.model_id):
			planes[r.model_id] = Doors.inspect_planes(input.models[r.model_id],r,guard,
				"%d/%d/%s" % [r.model_id,guard.get("ordinal",-1),guard.get("sha256","")])
		return planes[r.model_id]
	var unit := Doors.derive(block.definition,{"streets":{"models":[]}},input.placement,input.dungeon,inspect)
	if not unit.ok: return unit
	var needed := {}
	for link: Dictionary in unit.doorways.links:
		if link.has("exit"): needed[link.exit.record] = true
	var decoded := {}
	var vertices := 0
	for r: Dictionary in block.definition.records:
		if interrupt.try_wait(): return {"ok":false,"kind":"cancelled"}
		if r.type!="model" or (r.record_context!="exterior" and not needed.has(r.id)): continue
		var id: int = r.model_id
		if not decoded.has(id):
			var result := Model.new().decode_projection(input.models[id])
			if not result.ok: return result
			if id==162 and result.projection.provenance.sha256!=Doors.ambiguous_model(input.placement.id,r.id).sha256:
				return Layouts.F.fail("Guarded street model source changed.",Layouts.DOMAIN,r.id)
			decoded[id] = {"projection":result.projection}
		if r.record_context!="exterior" or decoded[id].has("compiled"): continue
		var compiled := Geometry.compile_projection(decoded[id].projection)
		if not compiled.ok: return compiled
		var points: PackedVector3Array = compiled.arrays[Mesh.ARRAY_VERTEX]
		vertices += points.size()
		if vertices>VERTEX_LIMIT: return {"ok":true,"cooperative":true}
		if not points.is_empty(): compiled.climb = preload("res://scripts/loc/climb_mesh.gd").new(points)
		decoded[id].compiled = compiled
	# A model can occur as both a room exit and an exterior. Finish all
	# compilation first, then release polygon/UV trees here on the worker.
	for item: Dictionary in decoded.values():
		var source: Dictionary = item.projection
		var doors: Array = source.planes.filter(is_door_plane)
		# Type-3 exit poses need the bottom of the entire model.
		item.resource = {"ok":true,"street_doors":{"plane_count":source.planes.size(),"planes":doors,"provenance":source.provenance,
			"points_source":source.points_source if not doors.is_empty() else []}}
		item.erase("projection")
	# Only generated exteriors reach this worker. Derivation above consumed
	# the complete validated room inventory (including staff). Keep every
	# matching row for exit guards so ambiguous IDs still fail on main.
	var exterior := block.duplicate()
	exterior.definition = block.definition.duplicate()
	# The source subrecord lists also reference the complete room trees.
	# layout_inputs has already resolved them into building_inputs and IDs.
	exterior.definition.erase("subrecords")
	exterior.definition.records = block.definition.records.filter(func(r: Dictionary):
		return r.record_context == "exterior" or needed.has(r.id))
	return {"ok":true,"unit":unit,"block":exterior,"models":decoded,"placement":input.placement,
		"version":input.version,"vertices":vertices,"ground":ground_arrays(block.definition.ground.tiles)}

static func is_door_plane(plane: Dictionary) -> bool:
	var archive := int(plane.texture_archive)
	var base := archive % 100 if archive > 100 and archive not in [331,156] else archive
	return base in [74,56,95] or (archive == 331 and plane.texture_record > 0)

static func ground_arrays(raw: PackedByteArray) -> Dictionary:
	var groups := {}
	var probes: Array = []
	var points := PackedVector3Array()
	for z in 16:
		for x in 16:
			var tile := int(raw[z*16+x])
			var record := tile&63
			if record >= 56: record = 2 # DFU editor-marker grass baseline.
			if not groups.has(record): groups[record] = {"vertices":PackedVector3Array(),"uv":PackedVector2Array()}
			var vertices := PackedVector3Array()
			var uv := PackedVector2Array()
			var corners := [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]
			for index in [0,2,1,0,3,2]:
				var corner: Vector2 = corners[index]
				vertices.append(Vector3((x+corner.x)*256.0*Frame.CLASSIC_METRES,-Frame.CLASSIC_METRES,-(15-z+corner.y)*256.0*Frame.CLASSIC_METRES))
				# DFU TextureReader: rotate 90 degrees, flipped is 180
				# degrees; combined variant rotates the flipped image.
				if tile&64: corner = Vector2(corner.y,1.0-corner.x)
				if tile&128: corner = Vector2.ONE-corner
				# DFU uploads bottom-up image rows. DATA/Godot images retain
				# top-left-first rows, so invert the final sampled V coordinate.
				corner.y = 1.0-corner.y
				uv.append(corner)
			points.append_array(vertices)
			groups[record].vertices.append_array(vertices)
			groups[record].uv.append_array(uv)
			probes.append({"slot":z*16+x,"record":record,"encoded":tile,"triangle":vertices.slice(0,3),"uv":uv.slice(0,3)})
	return {"points":points,"groups":groups,"probes":probes}
