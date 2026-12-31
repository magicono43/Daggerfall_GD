extends RefCounted
## Read-only prototypes plus independent placed nodes/materials/shape owners.
const Frame = preload("res://scripts/data/layout_geometry_frame.gd")

static func fail(reason: String) -> Dictionary:
	return {"ok":false,"kind":"unsupported_geometry","reason":reason}

static func release(node: Node) -> void:
	# Godot's dummy renderer cannot inspect a released surface override's shader
	# parameters during MeshInstance3D destruction. Detach meshes while the owned
	# material resources are still alive, then destroy the occurrence/world.
	if node is MeshInstance3D: node.mesh = null
	for visual: MeshInstance3D in node.find_children("*","MeshInstance3D",true,false): visual.mesh = null
	node.free()

## Only packed, model-local inputs can outlive an incarnation. No engine
## resources, transforms, material selections or collision owners are shared.
static func compile_classic(value: RefCounted) -> Dictionary:
	return compile_projection(value.projection())

static func compile_projection(data: Dictionary) -> Dictionary:
	if data.get("domain") != "model": return fail("Required decoded model missing.")
	var triangles := PackedVector3Array()
	var surface_keys: Array[String] = []
	var triangle_planes := PackedInt32Array()
	var all_normals := PackedVector3Array()
	var all_uv := PackedVector2Array()
	var binding_indices := PackedVector2Array()
	for plane: Dictionary in data.planes:
		var surface_key := "%d/%d" % [plane.texture_archive,plane.texture_record]
		var surface_index := surface_keys.find(surface_key)
		if surface_index < 0:
			surface_index = surface_keys.size()
			surface_keys.append(surface_key)
		var normal := Frame.normal(plane.normal_source)
		if normal.length_squared() < 0.9: return fail("Required model plane has no usable normal.")
		var binding := Vector2(surface_index,0)
		# Frame has positive determinant. Source CCW becomes Godot clockwise.
		for at in range(0,plane.triangles.size(),3):
			triangle_planes.append(int(plane.source_plane))
			for offset in [0,2,1]:
				var index: int = plane.triangles[at+offset]
				triangles.append(Frame.model_point(data.points_source[plane.point_indices[index]]))
				all_normals.append(normal)
				all_uv.append(plane.uv_sixteenths[index] / 16.0)
				binding_indices.append(binding)
	# One immutable surface, with an exact per-triangle source binding index.
	# UV tuples and collision order are unchanged; AV supplies the atlas mapping.
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = triangles
	arrays[Mesh.ARRAY_NORMAL] = all_normals
	arrays[Mesh.ARRAY_TEX_UV] = all_uv
	arrays[Mesh.ARRAY_TEX_UV2] = binding_indices
	return {"ok":true,"arrays":arrays,"surface_keys":surface_keys,"triangle_planes":triangle_planes,"provenance":data.provenance}

static func prepare(result: Dictionary, compiled: Dictionary = {}, street := false) -> Dictionary:
	if compiled.is_empty() and not result.get("ok",false): return result
	var triangles := PackedVector3Array()
	var mesh: ArrayMesh
	var provenance := {}
	var kind := "classic"
	var surface_keys: Array[String] = []
	var triangle_planes := PackedInt32Array()
	if not compiled.is_empty() or result.has("value"):
		if compiled.is_empty(): compiled = compile_classic(result.value)
		if not compiled.ok: return compiled
		# Placed collision and climb consumers can see their own copies.
		triangles = compiled.arrays[Mesh.ARRAY_VERTEX].duplicate()
		triangle_planes = compiled.triangle_planes.duplicate()
		surface_keys = compiled.surface_keys.duplicate()
		provenance = compiled.provenance.duplicate(true)
		mesh = ArrayMesh.new()
		var prototype_material := StandardMaterial3D.new()
		prototype_material.albedo_color = Color(0.64,0.68,0.72)
		prototype_material.roughness = 1.0
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,compiled.arrays)
		mesh.surface_set_material(0,prototype_material)
	elif result.get("resource",{}).has("meshes"):
		kind = "replacement"
		provenance = result.provenance.duplicate(true)
		# static-glb-v1 exports already use Godot metres. Apply declared node chain.
		var data: Dictionary = result.resource
		for index: int in data.included:
			if not data.nodes[index].has("mesh"): continue
			var transform: Transform3D = data.transforms[index]
			var parent: int = data.parents.get(index,-1)
			while parent >= 0:
				transform = data.transforms[parent] * transform
				parent = data.parents.get(parent,-1)
			var source: ArrayMesh = data.meshes[int(data.nodes[index].mesh)]
			var faces := source.get_faces()
			for vertex: Vector3 in faces: triangles.append(transform * vertex)
	else: return fail("Unsupported model resource profile; no empty geometry fallback.")
	if triangles.is_empty(): return fail("Required model has no triangles.")
	for point: Vector3 in triangles:
		if not point.is_finite(): return fail("Required model contains nonfinite geometry.")
	var usable := false
	for at in range(0,triangles.size(),3):
		usable = usable or (triangles[at+1]-triangles[at]).cross(triangles[at+2]-triangles[at]).length_squared() > 0
	if not usable: return fail("Required model contains no nondegenerate geometry.")
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(triangles)
	var bounds := AABB(triangles[0],Vector3.ZERO)
	for vertex: Vector3 in triangles: bounds = bounds.expand(vertex)
	# The CPU already owns the exact normal submitted for this triangle.
	# Asking RenderingServer for the uploaded arrays synchronizes the GPU.
	var normal_probe: Vector3
	if kind == "classic":
		var arrays: Array = compiled.arrays if street else mesh.surface_get_arrays(0)
		normal_probe = arrays[Mesh.ARRAY_NORMAL][0]
	else:
		normal_probe = (triangles[2]-triangles[0]).cross(triangles[1]-triangles[0]).normalized()
	return {"ok":true,"kind":kind,"mesh":mesh,"shape":shape,"bounds":bounds,"points":triangles,"climb_mesh":compiled.climb if compiled.has("climb") else preload("res://scripts/loc/climb_mesh.gd").new(triangles),"triangle_planes":triangle_planes,"normal_probe":normal_probe,"provenance":provenance,"surface_keys":surface_keys}

static func model(result: Dictionary, prototype: Dictionary = {}, textures: Dictionary = {}, presentation: RefCounted = null, context: Dictionary = {}) -> Dictionary:
	var reusable := prototype if not prototype.is_empty() else prepare(result)
	if not reusable.ok: return reusable
	var root := Node3D.new()
	if reusable.kind == "replacement":
		var instance := preload("res://scripts/av/replacement_instances.gd").model(result)
		if not instance.ok:
			root.free()
			return instance
		root.add_child(instance.node)
	else:
		var visual := MeshInstance3D.new()
		visual.mesh = reusable.mesh
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.64,0.68,0.72)
		material.roughness = 1.0
		if textures.is_empty():
			visual.material_override = material
		else:
			if textures.get("keys",[]) != reusable.surface_keys:
				root.free()
				release(visual)
				return fail("Required atlas/source binding order differs.")
			if presentation == null:
				var instance := preload("res://scripts/av/replacement_instances.gd").dungeon_material(textures)
				if not instance.ok:
					root.free()
					release(visual)
					return instance
				visual.set_surface_override_material(0,instance.material)
			visual.set_meta("world_palette",textures)
		root.add_child(visual)
	if presentation != null:
		var applied: Dictionary = presentation.bind_root(root,context)
		if not applied.ok:
			release(root)
			return applied.merged({"reason":"Required world material preparation failed."})
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	collision.shape = reusable.shape
	body.add_child(collision)
	root.add_child(body)
	var material_instances: Array = []
	for visual: MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
		if visual.material_override != null: material_instances.append(visual.material_override.get_instance_id())
		for surface in visual.mesh.get_surface_count():
			var material: Material = visual.get_surface_override_material(surface)
			if material != null: material_instances.append(material.get_instance_id())
	return {"ok":true,"node":root,"body":body,"collision":collision,"triangles":reusable.points.size()/3,"bounds":reusable.bounds,"points":reusable.points,"normal_probe":reusable.normal_probe,"material_instances":material_instances,"provenance":reusable.provenance.duplicate(true),"prototype":reusable}
