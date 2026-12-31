extends RefCounted
## One disposable LOC representation. Isolate collision until WORLD admits
## the exact assignment. The live root then follows the host frame directly.
const Frame = preload("res://scripts/data/layout_geometry_frame.gd")
const Geometry = preload("res://scripts/loc/dungeon_geometry.gd")
const Areas = preload("res://scripts/data/exterior_areas.gd")
var definition: Dictionary
var street_tiles := PackedByteArray()
var root: Node3D
var bodies := []
var _shapes: Array[CollisionShape3D] = []
var doors := {}
var dungeon_portals := {}
var _viewport: SubViewport
var _offset := Vector3.ZERO
var _base := Vector3.ZERO
var _anchor: Node3D
var _closed := false
var _presentation: RefCounted
var _block: MeshInstance3D
var _patch: MeshInstance3D
var _support: WeakRef
var unavailable := {}
var measured := {}
var prepared := {}

func _trace(owner: RefCounted, lease: Dictionary, stage: String, start: int) -> void:
	if owner.street_probe.is_valid(): owner.street_probe.call(lease.assignment,stage,start,Time.get_ticks_usec(),[])

func _failed(reason: String) -> Dictionary:
	return {"ok":false,"reason":reason}

func build(owner: RefCounted, host: Node, lease: Dictionary, area: Dictionary) -> Dictionary:
	definition = area
	_base = Frame.horizontal_base(area.center[0],area.center[2])
	_offset = Vector3(area.center[0]-_base.x,area.center[1],area.center[2]-_base.z)
	if area.kind == "feature":
		root = Node3D.new()
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Frame.vector(area.size)
		shape.shape = box
		var visual := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = box.size
		visual.mesh = mesh
		root.add_child(body)
		body.add_child(shape)
		root.add_child(visual)
		_presentation = host.presentation
		_block = visual
		bodies.append(body)
		_shapes.append(shape)
		return {"ok":true}
	var street: bool = area.kind == "settlement"
	if street:
		_patch = owner.street_floor(area)
		if _patch == null: return _failed("Missing current terrain patch.")
	else:
		_offset.y = 0
	var scheduled: bool = street and owner._jobs[lease.id].has("bed")
	var start := Time.get_ticks_usec()
	var worker: Node = host.prepare_occurrence(owner,lease)
	if worker == null: return _failed("Unowned exterior assignment.")
	if street:
		worker.street = area
		worker.shared_street = owner.shared_street(area)
		_support = weakref(owner)
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_viewport.size = Vector2i(16,16)
	host.add_child(_viewport)
	_viewport.add_child(worker)
	var request := {"id":"area-"+str(lease.assignment),"requester":"world-area","session":lease.session,
		"core_ticket":lease.operation,"content_ticket":lease.content,"preparation":area.version,
		"layout":area.layout,"area":{"kind":"exterior"}}
	var result: Dictionary = worker.begin(request)
	var layout: Dictionary = result.get("ticket",{})
	if not prepared.is_empty() and result.get("kind")=="staging":
		if not worker.install_prepared_street(prepared): return _failed("Changed prepared street.")
		prepared = {}
	_trace(owner,lease,"begin",start)
	# WORLD already resolved a whole street unit this tick. Do not stack
	# the LOC source decode or door pass on another expensive phase.
	if not scheduled and street and area.get("automatic",false) and result.get("kind")=="staging":
		# Starts in physics. The first process signal can still be in this
		# same frame, even after several catch-up ticks.
		for frame in 2:
			await host.get_tree().process_frame
			if _closed or not owner.owns_area(host,lease): return _failed("Retired area.")
	var steps := 0
	while result.get("kind") == "staging":
		while scheduled and not owner.street_slice(lease):
			await host.get_tree().process_frame
			if _closed or not owner.owns_area(host,lease): return _failed("Retired area.")
		var stage := "records"
		if scheduled:
			if worker._stage.has("street_nature"): stage = "nature"
			elif worker._stage.has("street_flats"): stage = "ground"
			elif worker._stage.has("street_scenery"): stage = "flats"
			elif worker._stage.has("finishing_block"): stage = "scenery"
			elif steps==0: stage = "block"
		steps += 1
		start = Time.get_ticks_usec()
		# Required contact already holds play. Fill more of its frame without
		# merging two installers or changing the optional motion budget.
		if scheduled and worker._stage.has("street_models"):
			if owner.street_required(lease): worker._stage.street_deadline = start+10500
			else: worker._stage.erase("street_deadline")
		result = worker.step(layout)
		_trace(owner,lease,stage,start)
		if result.get("kind") == "staging":
			await host.get_tree().process_frame
			if _closed or not owner.owns_area(host,lease): return _failed("Retired area.")
	if result.get("kind") == "staged":
		if street and area.get("automatic",false):
			await host.get_tree().process_frame
			if _closed or not owner.owns_area(host,lease): return _failed("Retired area.")
		while scheduled and not owner.street_slice(lease):
			await host.get_tree().process_frame
			if _closed or not owner.owns_area(host,lease): return _failed("Retired area.")
		start = Time.get_ticks_usec()
		result = worker._prepare_registration(layout)
		_trace(owner,lease,"doors",start)
		if result.kind == "registering":
			# close() can free the worker at either tick. Waiting on its
			# coroutine would strand both build() and WORLD's admit().
			var tree := host.get_tree()
			for tick in 2:
				await tree.physics_frame
				if _closed or not owner.owns_area(host,lease): return _failed("Retired area.")
			while scheduled and not owner.street_slice(lease):
				await tree.process_frame
				if _closed or not owner.owns_area(host,lease): return _failed("Retired area.")
			start = Time.get_ticks_usec()
			result = worker._finish_registration(layout)
			_trace(owner,lease,"register",start)
			start = Time.get_ticks_usec()
	if _closed or not owner.owns_area(host,lease) or not result.get("ok",false): return result
	measured = worker.measurements.duplicate()
	if street: measured.street_steps = steps
	if not result.get("binding_ready",false) or not result.pending_action_bindings.is_empty() or result.pending_door_bindings != result.get("unavailable_doors",[]) or not result.population.is_empty() or not result.treasure.is_empty():
		return _failed("Required door, actor, trigger or item owner unavailable.")
	root = worker.area_root(layout)
	if not worker.registered(layout): return _failed("Unregistered RMB occurrence.")
	var bounds := Areas.box(area).grow(0.001)
	bounds.position -= _base
	if street:
		street_tiles = worker.street_tiles
		if street_tiles.size()!=256: return _failed("Street tile projection unavailable.")
		bounds.position.y += _offset.y
		bounds = bounds.grow(Areas.Streets.TILE)
		for id: String in result.unavailable_doors: unavailable[id] = result.doors[id]
		for portal: Dictionary in result.dungeon_portals:
			var face: Dictionary = unavailable.get(portal.id,{})
			if face.get("provenance",{}).get("model",{}).get("sha256") != portal.guard.model_sha256:
				return _failed("Dungeon portal source changed: "+portal.id)
			dungeon_portals[portal.id] = portal
	var extents := {}
	for node: CollisionShape3D in root.find_children("*","CollisionShape3D",true,false):
		if node.disabled: continue
		_shapes.append(node)
		var local: Transform3D = root.global_transform.affine_inverse()*node.global_transform
		# Validate the actual registered faces. Rendering a wireframe for
		# each model just to recover its local extent is unnecessary.
		if not extents.has(node.shape):
			if node.shape is ConcavePolygonShape3D:
				var vertices: PackedVector3Array = node.shape.get_faces()
				if vertices.is_empty(): return _failed("Empty exterior collision.")
				var box := AABB(vertices[0],Vector3.ZERO)
				for vertex in vertices: box = box.expand(vertex)
				extents[node.shape] = box
			else:
				extents[node.shape] = node.shape.get_debug_mesh().get_aabb()
		var extent: AABB = local*extents[node.shape]
		extent.position += _offset
		if not bounds.encloses(extent): return _failed("Town collision exceeds its declared footprint: "+str(extent))
	for body: StaticBody3D in root.find_children("*","StaticBody3D",true,false): bodies.append(body)
	for id: String in result.doorway_links:
		var link: Dictionary = result.doorway_links[id]
		var door: Dictionary = result.doors.get(link.exterior.id,{})
		if not door.get("binding_ready",false) or link.exterior.location != area.site: return _failed("Unbound live entrance.")
		doors[id] = {"link":link,"surface":door,"entrance":link.exterior,"interior":link.interior,"return_id":link.get("entry_alias_of",id)}
	_trace(owner,lease,"collision",start)
	return {"ok":not bodies.is_empty() and (street or not doors.is_empty())}

func activate(parent: Node3D) -> bool:
	if _closed or not is_instance_valid(root) or not is_instance_valid(parent) or not parent.is_inside_tree(): return false
	if root.get_parent() != null: root.get_parent().remove_child(root)
	root.position = _offset
	for body: StaticBody3D in bodies: body.set_meta("exterior_area",definition.id)
	if _base == Vector3.ZERO:
		parent.add_child(root)
	else:
		# Apply the exact high part first, as for the terrain below this street.
		_anchor = Node3D.new()
		_anchor.position = _base
		parent.add_child(_anchor)
		_anchor.add_child(root)
	if root.has_meta("exterior_art") and parent.has_meta("terrain_owner"):
		var coverage: RefCounted = parent.get_meta("terrain_owner").get_ref()
		if coverage == null or not coverage.register_view(root): return false
	if definition.kind == "settlement":
		if not is_instance_valid(_patch) or _support.get_ref().street_floor(definition) != _patch: return false
		_patch.visible = false
	root.force_update_transform()
	if _block != null and _presentation != null:
		_presentation.bind_exterior_block(_block,definition.get("tint",[0.63,0.55,0.45]))
		_presentation = null
	for body: StaticBody3D in bodies: body.force_update_transform()
	if is_instance_valid(_viewport):
		Geometry.release(_viewport)
		_viewport = null
	return registered(parent)

func registered(parent: Node3D) -> bool:
	if _base != Vector3.ZERO:
		if not is_instance_valid(_anchor) or _anchor.get_parent() != parent or _anchor.transform != Transform3D(Basis.IDENTITY,_base): return false
		parent = _anchor
	if not is_instance_valid(root) or root.get_parent() != parent or not root.is_inside_tree() or root.transform != Transform3D(Basis.IDENTITY,_offset): return false
	if definition.kind == "settlement" and (not is_instance_valid(_patch) or _patch.visible or _support.get_ref().street_floor(definition) != _patch): return false
	for shape in _shapes:
		if not is_instance_valid(shape) or shape.disabled or shape.shape == null or not shape.is_inside_tree(): return false
	var space := parent.get_world_3d().space
	for body: StaticBody3D in bodies:
		if not is_instance_valid(body) or body.collision_layer == 0 or PhysicsServer3D.body_get_space(body.get_rid()) != space or PhysicsServer3D.body_get_shape_count(body.get_rid()) == 0: return false
	return not bodies.is_empty()

## Validate the exact physics owner. A matching source record in a
## different occurrence (or the host) is never a hit on this one.
func contact(host: Node, hit: Dictionary) -> Dictionary:
	var body: StaticBody3D = hit.collider
	var index: int = hit.get("shape",-1)
	if body not in bodies or not root.is_ancestor_of(body) or index < 0 or index >= PhysicsServer3D.body_get_shape_count(body.get_rid()): return {}
	var shape: Object = body.shape_owner_get_owner(body.shape_find_owner(index))
	if not shape is CollisionShape3D or shape.disabled: return {}
	if definition.kind == "feature": return {"key":"box"}
	var key: String = shape.get_meta("scoped_record","")
	if key.is_empty(): return {}
	var surface := {"key":key}
	if not hit.has("position"): return surface
	var point: Vector3 = root.to_local(hit.position)
	var found: Array[String] = []
	for id: String in doors:
		if doors[id].link.get("return_only",false): continue
		var plane: Dictionary = doors[id].surface
		if host.record_key(plane.identity.placement,plane.identity.record) != key: continue
		var t: PackedVector3Array = plane.triangles
		for i in range(0,t.size(),3):
			if host._on_triangle(point,t[i],t[i+1],t[i+2]):
				found.append(id)
				break
	if found.size() == 1 and hit.get("normal",Vector3.ZERO).dot(doors[found[0]].entrance.normal) >= 0.999: surface.entrance = found[0]
	if found.is_empty():
		for plane: Dictionary in unavailable.values():
			if host.record_key(plane.identity.placement,plane.identity.record) != key: continue
			var t: PackedVector3Array = plane.triangles
			for i in range(0,t.size(),3):
				if host._on_triangle(point,t[i],t[i+1],t[i+2]):
					surface.unavailable = plane.id
					return surface
	return surface

func close() -> void:
	if _closed: return
	_closed = true
	prepared = {}
	if is_instance_valid(_patch): _patch.visible = true
	_patch = null
	unavailable.clear()
	doors.clear()
	dungeon_portals.clear()
	bodies.clear()
	_shapes.clear()
	if is_instance_valid(_viewport):
		Geometry.release(_viewport)
	if is_instance_valid(_anchor):
		Geometry.release(_anchor)
	elif is_instance_valid(root):
		Geometry.release(root)
