extends SceneTree
## Force cancellation inside real LOC physics registration. Only the block
## inputs and current-assignment authority are controlled here.
const Residency = preload("res://scripts/world/exterior_residency.gd")

class Floor extends RefCounted:
	var street_floors := {}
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

	func content_ticket() -> int: return 1

	func prepare_occurrence(_owner: RefCounted, _lease: Dictionary) -> Node:
		worker = Worker.new()
		return worker

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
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
