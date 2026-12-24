extends Node3D
## Map-world markers only. One unlit, vertex-shaded mesh per independently
## moving cue, no lights, collision, ticking, or links to gameplay objects.
## Dimensions follow DFU Automap.SetupBeacons (metres). The faceted pointer
## and arcs are procedural approximations of its arrow model and prefab.
const SIDES := 16
const COLUMN_VERTICES := SIDES * 12 # One side quad and two cap triangles per side.
var _player: MeshInstance3D
var _axis: MeshInstance3D
var _arrival: MeshInstance3D
var _material: StandardMaterial3D
var _faces := {} # Bounded marker vertices for hover, released with this opening.

func sync(model: Dictionary, pivot: Vector3, colors: Dictionary, yaw: float = 0.0) -> bool:
	var changed := _player == null
	if changed:
		_material = StandardMaterial3D.new()
		_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_material.vertex_color_use_as_albedo = true
		_material.vertex_color_is_srgb = true
		_player = _marker("Player", Color(colors.player))
		_axis = _marker("Pivot", Color(colors.pivot))
	var forward: Vector3 = model.forward
	var pose := Transform3D(Basis(Vector3.UP, atan2(-forward.x, -forward.z)), model.position)
	if _player.transform != pose:
		_player.transform = pose
		changed = true
	var axis := Transform3D(Basis(Vector3.UP, yaw), pivot)
	if _axis.transform != axis:
		_axis.transform = axis
		changed = true
	# LOC's disclosed physical arrival can coincide with the player. Give the
	# player's column priority until the two would be visually separate.
	var arrival: Dictionary = model.entrance
	var show_arrival := false
	if not arrival.is_empty():
		var delta: Vector3 = arrival.position - pose.origin
		show_arrival = Vector2(delta.x, delta.z).length_squared() > 0.09
	if show_arrival:
		if _arrival == null:
			_arrival = _marker("Arrival", Color(colors.get("entrance", "00ff00")))
			changed = true
		if _arrival.position != arrival.position:
			_arrival.position = arrival.position
			changed = true
	if _arrival != null and _arrival.visible != show_arrival:
		_arrival.visible = show_arrival
		changed = true
	return changed

func hover(camera: Camera3D, pixel: Vector2) -> String:
	return hit_test(camera,pixel).label

func hit_test(camera: Camera3D, pixel: Vector2) -> Dictionary:
	# Only pointer motion over the map reaches here. Test at most three local
	# bounds and the matching marker faces. No mesh readback or physics world.
	var origin := camera.project_ray_origin(pixel)
	var ray := camera.project_ray_normal(pixel)
	var z := -ray.dot(camera.basis.z)
	var closest := camera.far / z
	var label := ""
	for marker: MeshInstance3D in _faces:
		if not marker.visible: continue
		var inverse := marker.transform.inverse()
		var start := inverse * origin
		var direction := inverse.basis * ray
		if marker.get_aabb().intersects_ray(start, direction) == null: continue
		var points: PackedVector3Array = _faces[marker]
		for i in range(0, points.size(), 3):
			var hit: Variant = Geometry3D.ray_intersects_triangle(start, direction, points[i], points[i+1], points[i+2])
			if hit == null: continue
			var distance := direction.dot(hit - start)
			if distance >= closest or distance * z < camera.near: continue
			closest = distance
			if marker == _axis: label = "pivot_beacon"
			elif marker == _player: label = "player_beacon" if i < COLUMN_VERTICES else "player_marker"
			else: label = "entrance_beacon" if i < COLUMN_VERTICES else "entrance_marker"
	return {"label":label,"distance":closest}

func _marker(role: String, ink: Color) -> MeshInstance3D:
	var shape := SurfaceTool.new()
	shape.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pivot := role == "Pivot"
	_column(shape, ink, 0.075 if pivot else 0.15, 50.2 if pivot else 50.0)
	match role:
		"Player": _pointer(shape, ink)
		"Pivot":
			_arc(shape, ink, 0.0)
			_arc(shape, ink, PI)
		"Arrival": _box(shape, ink, Vector3(0, 0.4, 0), Vector3.ONE * 0.4)
	var node := MeshInstance3D.new()
	node.name = role
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var arrays := shape.commit_to_arrays()
	_faces[node] = arrays[Mesh.ARRAY_VERTEX]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	node.mesh = mesh
	node.material_override = _material
	add_child(node)
	return node

static func _triangle(shape: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	shape.add_vertex(a)
	shape.add_vertex(b)
	shape.add_vertex(c)

static func _quad(shape: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_triangle(shape, a, b, c)
	_triangle(shape, a, c, d)

static func _radial(angle: float) -> Vector3:
	return Vector3(cos(angle), 0, sin(angle))

static func _column(shape: SurfaceTool, ink: Color, radius: float, half_height: float) -> void:
	var top := Vector3.UP * half_height
	for i in SIDES:
		var normal := _radial(i * TAU / SIDES)
		var a := normal * radius
		var b := _radial((i + 1) * TAU / SIDES) * radius
		shape.set_color(ink.darkened(0.60 - normal.x * 0.21))
		_quad(shape, a - top, a + top, b + top, b - top)
		_triangle(shape, top, a + top, b + top)
		_triangle(shape, -top, b - top, a - top)

static func _box(shape: SurfaceTool, ink: Color, center: Vector3, half_size: Vector3, roll: float = 0.0) -> void:
	var frame := Basis(Vector3.BACK, roll)
	for i in 3:
		var side := frame[i] * half_size[i]
		var u := frame[(i+1)%3] * half_size[(i+1)%3]
		var v := frame[(i+2)%3] * half_size[(i+2)%3]
		shape.set_color(ink.darkened([0.48, 0.24, 0.7][i]))
		for face: Vector3 in [center + side, center - side]:
			_quad(shape, face - u - v, face + u - v, face + u + v, face - u + v)

static func _pointer(shape: SurfaceTool, ink: Color) -> void:
	var tip := Vector3.FORWARD * 1.57
	var corners := [Vector3(-0.8, 0.8, 0), Vector3(0.8, 0.8, 0), Vector3(0.8, -0.8, 0), Vector3(-0.8, -0.8, 0)]
	for i in 4:
		shape.set_color(ink.darkened([0.19, 0.46, 0.75, 0.54][i]))
		_triangle(shape, tip, corners[i], corners[(i+1)%4])
	shape.set_color(ink.darkened(0.77))
	_quad(shape, corners[0], corners[1], corners[2], corners[3])
	_box(shape, ink, Vector3(0, 0, 0.44), Vector3(0.2, 0.2, 0.44), PI * 0.25)

static func _arc(shape: SurfaceTool, ink: Color, angle: float) -> void:
	var center := Vector3.DOWN * 0.79
	var side := Vector3.DOWN * 0.105
	for i in 10:
		var a := _radial(angle + i * 0.18)
		var b := _radial(angle + (i+1) * 0.18)
		var outer := center + a * 1.12
		var end := center + b * 1.12
		shape.set_color(ink.darkened(0.25))
		_quad(shape, center + a * 0.86, outer, end, center + b * 0.86)
		shape.set_color(ink.darkened(0.53))
		_quad(shape, outer, end, end + side, outer + side)
	var head := center + _radial(angle) * 0.96
	var wing := _radial(angle) * 0.29
	var tip := head - _radial(angle + PI * 0.5) * 0.55
	shape.set_color(ink.darkened(0.25))
	_triangle(shape, head - wing, head + wing, tip)
	shape.set_color(ink.darkened(0.53))
	_quad(shape, head - wing, tip, tip + side, head - wing + side)
	_quad(shape, head + wing, tip, tip + side, head + wing + side)
