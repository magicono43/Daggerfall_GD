extends RefCounted
## Called on the normal PH opening by the selectable modes stage.

static func mode(h: RefCounted, index: int) -> void:
	var map: Control = h.shell.automap_view
	var passes_ok: bool = not map._materials.is_empty()
	for material: ShaderMaterial in map._materials.values():
		var upper := material.next_pass as ShaderMaterial
		if (upper != null) != (index == 2): passes_ok = false
		if material.get_shader_parameter("wire") != (index == 1): passes_ok = false
		for layer: ShaderMaterial in [material, upper]:
			if layer == null: continue
			if not is_equal_approx(layer.get_shader_parameter("map_slice"), map.slice_y): passes_ok = false
			if layer.get_shader_parameter("map_color") != Color(map.profile.colors.current): passes_ok = false
			if layer.get_shader_parameter("map_prior") != false: passes_ok = false
	h.check("mode %d applies the fresh visit palette and slice on the intended passes" % index, true, passes_ok)
	var marks: Node3D = map._beacons
	var valid := is_instance_valid(marks) and is_instance_valid(marks._player) and is_instance_valid(marks._axis)
	h.check("mode %d has independent player and pivot meshes" % index, true, valid)
	if not valid: return
	h.check("mode %d keeps player and pivot at their respective poses" % index, true,
		marks.get_parent() == map._world and marks._player.position == map.model.position
		and marks._axis.position == map.pivot and marks._player.mesh != marks._axis.mesh)
	if index == 0:
		h.check("batches borrow the resolved atlas and preserve each earned leaf's edge mask", true, _batches(map))
		_detached_pose(h, map, marks)

static func _batches(map: Control) -> bool:
	var count := 0
	for group: String in map._group_members:
		var node: MeshInstance3D = map._nodes[group]
		var ids: Array = map._group_members[group]
		if ids.is_empty() or not is_instance_valid(node.mesh): return false
		var source := map._entries[ids[0]].material as ShaderMaterial
		var mapped := node.material_override as ShaderMaterial
		if source == null or mapped == null or mapped == source: return false
		var atlas: Texture2D = source.get_shader_parameter("albedo_texture")
		if atlas == null or mapped.get_shader_parameter("albedo_texture") != atlas: return false
		var colors: PackedColorArray = node.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		if colors.size() != ids.size() * 3: return false
		for i in ids.size():
			for vertex in 3:
				if roundi(colors[3*i + vertex].a * 7.0) != map._entries[ids[i]].edges: return false
		count += ids.size()
	return count > 0 and count == map.model.entries.size()

static func _detached_pose(h: RefCounted, map: Control, marks: Node3D) -> void:
	# Exercise just the presentation switch and restore the actual projection
	# before any render. No movement, collision or discovery request is made.
	var pose: Dictionary = map.model.duplicate()
	var colors: Dictionary = map.profile.colors
	var player_mesh: Mesh = marks._player.mesh
	var camera: Camera3D = map.camera
	h.check("overlapping columns pick the outer player beacon", "player_beacon",
		marks.hover(camera, camera.unproject_position(pose.position + Vector3.UP * 3)))
	h.check("player marker is distinct from the column", "player_marker",
		marks.hover(camera, camera.unproject_position(pose.position + Vector3.RIGHT * 0.5)))
	pose.position += Vector3.RIGHT * 2.0
	pose.forward = Vector3.RIGHT
	var pivot: Vector3 = map.pivot + Vector3.LEFT * 2.0
	var moved: bool = marks.sync(pose, pivot, colors, 0.5)
	h.check("pose refresh moves and turns existing markers and separates the disclosed arrival", true,
		moved and marks._player.mesh == player_mesh and marks._player.position == pose.position
		and (-marks._player.basis.z).is_equal_approx(pose.forward) and marks._axis.position == pivot
		and marks._axis.basis.is_equal_approx(Basis(Vector3.UP, 0.5))
		and is_instance_valid(marks._arrival) and marks._arrival.visible and marks._arrival.position == pose.entrance.position)
	h.check("unchanged beacon sync does not request a redraw", false, marks.sync(pose, pivot, colors, 0.5))
	h.check("shifted rotation axis hover", "pivot_beacon",
		marks.hover(camera, camera.unproject_position(pivot + Vector3.UP * 3)))
	h.check("disclosed arrival column hover", "entrance_beacon",
		marks.hover(camera, camera.unproject_position(pose.entrance.position + Vector3.UP * 3)))
	h.check("disclosed arrival cube hover", "entrance_marker",
		marks.hover(camera, camera.unproject_position(pose.entrance.position + Vector3.UP * 0.4)))
	marks.sync(map.model, map.pivot, colors, map.yaw)
	h.check("opening overlap restores player priority", true, marks._player.position == map.model.position
		and is_instance_valid(marks._arrival) and not marks._arrival.visible)
