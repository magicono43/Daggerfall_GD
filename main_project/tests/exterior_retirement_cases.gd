extends SceneTree
## Force cancellation inside real LOC physics registration. Only the block
## inputs and current-assignment authority are controlled here.
const Residency = preload("res://scripts/world/exterior_residency.gd")

class Floor extends RefCounted:
	var street_floors := {}
	var _season := "winter"
	var coverage := {}
	func retire() -> void: coverage.clear()
	func invalidate_frame() -> void: pass

class Worker extends "res://scripts/loc/dungeon_assembly.gd":
	var street := {}
	var shared_street := {}
	var steps := 0

	func begin(request: Dictionary) -> Dictionary:
		var ticket := {"request":request}
		_stage = {"ticket":ticket,"next":0,"placements":[],"finishing":false,
			"assembly":{"door_relationships":[]},"doors":{},"map_runtime":{}}
		return {"kind":"staging","ticket":ticket}

	func step(ticket: Dictionary) -> Dictionary:
		steps += 1
		return {"kind":"staging" if steps == 1 else "staged","ticket":ticket}

	func _current(_request: Dictionary) -> bool:
		return true

class World extends RefCounted:
	var _core: WeakRef
	var host: Node
	func _assembly() -> Node: return host
	func layout_request_current(_session: String, _operation: Dictionary) -> bool: return true

class Host extends Node:
	var presentation: RefCounted
	var registry: Node:
		get: return self
	var worker: Worker
	var generation := 1
	var pool: RefCounted
	var source := {}
	var layouts: Node:
		get: return self
	func street_preparation() -> RefCounted: return pool
	func street_source(_registry: Node, _area: Dictionary, _block: Dictionary, _version: String) -> Dictionary: return source.duplicate(true)

	func content_ticket() -> int: return generation

	func prepare_occurrence(_owner: RefCounted, _lease: Dictionary) -> Node:
		worker = Worker.new()
		return worker

const Prep = preload("res://scripts/loc/street_preparation.gd")

class Delayed extends Prep:
	var entered := Semaphore.new()
	var resume := Semaphore.new()
	var shutdown_in_flight := false
	func _compute(input: Dictionary, interrupt: Semaphore) -> Dictionary:
		entered.post()
		if shutdown_in_flight: interrupt.wait()
		else: resume.wait()
		return prepare(input,interrupt)

func _rmb(valid: bool) -> Dictionary:
	var raw := PackedByteArray()
	raw.resize(Prep.Layouts.F.RMB_HEADER if valid else 1)
	return {"ok":true,"dungeon":255,"stage":"rmb","bytes":raw.size(),"read":{"record":{"value":{"data":{"mode":"classic-source"},"input":{}},
		"winner":{},"identity":{},"contributors":[]}},"mapping":{"name":"TEST.RMB","records":{},"buildings":{}},
		"raw":{"bytes":raw},"ticket":1,"placement":{"block":"test"}}

func _entered(w: Delayed) -> bool:
	for tick in 120:
		if w.entered.try_wait(): return true
		await process_frame
	return false

func _mailbox() -> bool:
	var w := Delayed.new()
	if not w.start(): return false
	var ok := true
	for valid in [false,true]:
		var old := w.submit(_rmb(valid),false)
		ok = ok and await _entered(w)
		var other := w.submit(_rmb(false),false)
		var current := w.submit(_rmb(valid),false)
		w.priority(current,true)
		ok = ok and w.count()==3 and w.submit(_rmb(true),true)==0
		w.cancel(old)
		w.resume.post()
		ok = ok and await _entered(w)
		w.resume.post()
		ok = ok and await _entered(w)
		var delivery := w.take(current)
		var expected := Prep.prepare(_rmb(valid),Semaphore.new())
		ok = ok and not delivery.is_empty() and delivery.worker[2]!=OS.get_main_thread_id()
		delivery.erase("worker")
		ok = ok and delivery==expected and delivery.ok==valid and w.take(old).is_empty() and w.take(current).is_empty()
		w.cancel(other)
		w.resume.post()
		for tick in 120:
			if w.count()==0: break
			await process_frame
		ok = ok and w.count()==0
		if not ok: break
	w.shutdown_in_flight = true
	w.submit(_rmb(true),true)
	var running := await _entered(w)
	w.shutdown()
	return ok and running and w.count()==0 and w._thread==null

func _promotion_order(area: RefCounted) -> bool:
	var earlier := {"area":{"kind":"settlement"},"phase":"building","lease":{"assignment":1},"required":false}
	var later := {"area":{"kind":"settlement"},"phase":"building","lease":{"assignment":2},"required":true,"capturing":true}
	area._jobs = {"first":earlier,"second":later}
	var ok: bool = area._street_front(later,true) and not area._street_front(earlier)
	earlier.required = true
	ok = ok and not area._street_front(later,true) and area._street_front(earlier)
	earlier.installing = true
	ok = ok and area._street_front(later,true) and not area._street_front(earlier)
	later.required = false
	ok = ok and not area._street_front(later,true) and area._street_front(earlier)
	area._jobs.clear()
	return ok

func _reservation() -> bool:
	var host := Host.new()
	root.add_child(host)
	var world := World.new()
	world._core = weakref(world)
	world.host = host
	var area := Residency.new(world)
	area._ticket = {"serial":1,"request":{"session":"test"}}
	area._content = 1
	area._streets = true
	var bed := Floor.new()
	var patch := MeshInstance3D.new()
	bed.street_floors.block = patch
	host.add_child(patch)
	area._window = Floor.new()
	area._window.coverage = {"active":{Vector2i.ZERO:bed},"revision":1}
	var pool := Delayed.new()
	host.pool = pool
	var ok := pool.start()
	if not ok:
		host.free()
		return false
	ok = _promotion_order(area)
	var old := {}
	for step in 4:
		host.source = _rmb(step!=1)
		var job := {"area":{"id":"block","kind":"settlement","pixel":[0,0],"version":"v"},
			"block":{},"grid_version":"v","required":false,"season":"winter","bed":patch}
		area._jobs.block = job
		area._start("block")
		if not old.is_empty(): area.admit(old,false)
		var entered := await _entered(pool)
		var handle: int = job.handle
		var promoted := area._apply({"block":true},false)
		ok = ok and entered and promoted.pending and job.required and handle==job.handle and not area._usable("block") and patch.visible
		old = job.lease
		if step==2:
			job.started = Time.get_ticks_msec()-Residency.TIMEOUT_MS
			var refused := area._apply({"block":true},false)
			ok = ok and not refused.ok and job.phase=="failed" and not job.has("handle") and patch.visible
			area.rebase(step+1)
		elif step==3:
			host.generation += 1
			ok = ok and not area.owns_area(host,old) and not area._apply({"block":true},false).ok
			area.retire()
		else:
			area.rebase(step+1)
		ok = ok and area._jobs.is_empty() and not area.waiting()
		pool.resume.post()
	await process_frame
	await process_frame
	pool.shutdown()
	host.free()
	return ok and pool.count()==0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if not await _mailbox() or not await _reservation():
		push_error("Street mailbox mismatch")
		quit(1)
		return
	print("PASS: off-thread decode, fallback equivalence, cancellation, promotion ordering, deadline, saturation, stale ticket, rebase, readmission and shutdown")
	for phase in ["staging","first tick","second tick","missing floor","before decode","before doors"]:
		if not await _interrupt(phase):
			push_error("Failed exterior retirement during "+phase)
			quit(1)
			return
		print("PASS: ",phase)
	quit()

func _interrupt(phase: String) -> bool:
	var host := Host.new()
	root.add_child(host)
	var world := World.new()
	world._core = weakref(world)
	world.host = host
	var area := Residency.new(world)
	area._ticket = {"serial":1,"request":{"session":"test"}}
	area._content = host.content_ticket()
	var bed := Floor.new()
	if phase != "missing floor":
		bed.street_floors.block = MeshInstance3D.new()
		host.add_child(bed.street_floors.block)
	area._window = Floor.new()
	area._window.coverage = {"active":{Vector2i.ZERO:bed}}
	area._jobs["block"] = {"area":{"id":"block","pixel":[0,0],"center":[0,0,0],"kind":"settlement","layout":"test","version":"test"}}
	var automatic := phase in ["before decode","before doors"]
	area._jobs.block.area.automatic = automatic
	area._start("block")
	if phase == "missing floor":
		var refused: bool = area._jobs.block.phase == "failed" and not is_instance_valid(host.worker)
		area.retire()
		host.free()
		return refused
	# Automatic streets defer both the first decode and the door pass.
	# Stop after the first process signal or after both mock record steps.
	if phase == "before doors":
		for frame in 3: await process_frame
	elif phase != "staging":
		await process_frame
	if phase == "second tick": await physics_frame
	var expected_steps := {"staging":1,"before decode":0,"before doors":2}
	if not is_instance_valid(host.worker) or host.worker._stage.get("finishing") != (not expected_steps.has(phase)) or host.worker.steps != expected_steps.get(phase,2):
		push_error("Did not reach the requested wait.")
		area.retire()
		host.free()
		return false
	var unit: WeakRef = weakref(area._jobs.block.unit)
	var owner: WeakRef = weakref(area)
	var old_lease: Dictionary = area._jobs.block.lease
	var retry := phase == "second tick"
	if retry:
		# Invalidate the pending lease and immediately reuse the same ID.
		area.rebase(1)
		area._jobs.block = {"area":{"id":"block","kind":"feature","center":[0,0,0],"size":[1,1,1],"version":"retry"}}
		area._start("block")
		area.admit(old_lease,false)
	else:
		area.retire()
		area = null
		world = null
	var freed := not is_instance_valid(host.worker)
	await physics_frame
	await physics_frame
	await process_frame
	if retry:
		freed = freed and area._jobs.block.phase == "prepared" and area._jobs.block.lease.frame == 1
		area.retire()
		area = null
	host.free()
	return freed and unit.get_ref() == null and owner.get_ref() == null
