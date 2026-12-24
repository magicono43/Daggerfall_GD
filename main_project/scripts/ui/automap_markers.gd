extends Node3D
## Transient geometry for one automap opening. Rendering and picking use
## the same faces and transforms. No physics bodies or gameplay input here.
var _meshes := {}
var _instances := {}
var _line: MeshInstance3D
var _pair := ""

func _shape(role: String, ink: Color) -> Dictionary:
	if _meshes.has(role): return _meshes[role]
	var mesh: Mesh
	if role == "note":
		var shape := SurfaceTool.new()
		shape.begin(Mesh.PRIMITIVE_TRIANGLES)
		var corners := [Vector3(-0.3,0,-0.3),Vector3(-0.3,0,0.3),Vector3(0.3,0,0.3),Vector3(0.3,0,-0.3)]
		for i in 4:
			for tip: float in [-0.6,0.6]:
				shape.add_vertex(corners[i])
				shape.add_vertex(corners[(i+1)%4])
				shape.add_vertex(Vector3.UP*tip)
		mesh = shape.commit()
	else:
		var cylinder := CylinderMesh.new()
		cylinder.radial_segments = 20
		cylinder.rings = 0
		cylinder.top_radius = 0.5
		cylinder.bottom_radius = 0.5
		mesh = cylinder
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = ink
	_meshes[role] = {"mesh":mesh,"material":material,"faces":mesh.get_faces()}
	return _meshes[role]

func _instance(role: String, palette: Dictionary) -> MeshInstance3D:
	var shape := _shape(role,Color(palette[role]))
	var node := MeshInstance3D.new()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.mesh = shape.mesh
	node.material_override = shape.material
	add_child(node)
	return node

func _put(key: String, role: String, pose: Transform3D, anchor: Vector3, hit: Dictionary, colors: Dictionary) -> void:
	if not _instances.has(key): _instances[key] = {"node":_instance(role,colors)}
	var row: Dictionary = _instances[key]
	row.node.transform = pose
	row.inverse = pose.affine_inverse()
	row.role = role
	row.anchor = anchor
	row.hit = hit

func sync(model: Dictionary, entries: Dictionary, colors: Dictionary, ceiling: float) -> void:
	var retired := _instances.duplicate()
	for n: Dictionary in model.notes:
		var e: Dictionary = entries[n.segment]
		var p: PackedVector3Array = e.points
		var normal: Vector3 = e.transform.basis.inverse().transposed()*((p[2]-p[0]).cross(p[1]-p[0]))
		var pose := Transform3D(Basis.IDENTITY,n.position+normal.normalized()*0.7)
		_put(n.id,"note",pose,n.position,{"note":n.id,"segment":n.segment,"compatibility":n.compatibility,
			"anchor":preload("res://scripts/save/native_context.gd").unpack(n.anchor),"position":n.position,"text":n.text},colors)
		retired.erase(n.id)
	for route: Dictionary in model.routes:
		# DFU uses the entrance rotation for both upright, flattened cylinders.
		var axes := Basis(Vector3.BACK,PI/2).scaled_local(Vector3(2,0.1,1))
		for i in 2:
			var key: String = route.authored_route+":"+str(i)
			var pose := Transform3D(route.basis*axes,route.points[i]+Vector3.UP*(1.0 if i==0 else 0.2))
			_put(key,"teleporter_in" if i==0 else "teleporter_out",pose,route.points[i],
				{"portal":route.authored_route,"end":i,"position":route.points[i]},colors)
			retired.erase(key)
	for key: String in retired:
		retired[key].node.free()
		_instances.erase(key)
	clip(ceiling)

func clip(ceiling: float) -> void:
	for row: Dictionary in _instances.values():
		row.node.visible = row.anchor.y <= ceiling
		if row.hit.has("portal"):
			row.node.visible = row.node.visible and _instances[row.hit.portal+":"+str(1-row.hit.end)].anchor.y <= ceiling

func shown(key: String) -> bool:
	return _instances.has(key) and _instances[key].node.visible

func visible_keys() -> Array:
	var keys := _instances.keys()
	keys.sort()
	return keys.filter(func(key): return _instances[key].node.visible)

func selection(key: String) -> Dictionary:
	var row: Dictionary = _instances[key]
	return row.hit.merged({"role":row.role,"focus_point":row.node.position})

func connection(id: String, colors: Dictionary) -> bool:
	if id == _pair: return false
	_pair = id
	if id.is_empty():
		_line.free()
		_line = null
		return true
	if _line == null: _line = _instance("connection",colors)
	var start: Vector3 = _instances[id+":0"].node.position
	var end: Vector3 = _instances[id+":1"].node.position
	var delta := end-start
	_line.visible = not delta.is_zero_approx()
	if _line.visible:
		var axes := Basis(Quaternion(Vector3.UP,delta.normalized()))
		_line.transform = Transform3D(axes.scaled_local(Vector3(0.2,delta.length()*0.5,0.2)),(start+end)*0.5)
	return true

func hit_test(camera: Camera3D, pixel: Vector2) -> Dictionary:
	var ray := camera.project_ray_normal(pixel)
	var start := camera.project_ray_origin(pixel)
	var z := -ray.dot(camera.basis.z)
	var nearest := camera.far/z
	var best := ""
	for key: String in _instances:
		var row: Dictionary = _instances[key]
		if not row.node.visible: continue
		var origin: Vector3 = row.inverse*start
		var direction: Vector3 = row.inverse.basis*ray
		var shape: Dictionary = _meshes[row.role]
		if shape.mesh.get_aabb().intersects_ray(origin,direction) == null: continue
		var p: PackedVector3Array = shape.faces
		for i in range(0,p.size(),3):
			var at: Variant = Geometry3D.ray_intersects_triangle(origin,direction,p[i],p[i+1],p[i+2])
			if at == null: continue
			var length_: float = ray.dot(row.node.transform*at-start)
			if length_*z < camera.near or length_ > nearest or (length_ == nearest and key >= best): continue
			nearest = length_
			best = key
	if best.is_empty(): return {}
	return _instances[best].hit.merged({"distance":nearest,"role":_instances[best].role})
