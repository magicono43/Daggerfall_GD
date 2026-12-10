extends Node3D
## Derived shafts/fletching only. No physics, input, RNG or gameplay callbacks.
var core: RefCounted
var flights := {}
func bind(owner: RefCounted) -> void:
	core = owner; core.retiring.connect(retire)
func retire(_scope: String) -> void:
	for node: Node3D in flights.values(): node.free()
	flights.clear()
func build(v: Dictionary) -> Node3D:
	var root := Node3D.new()
	var material := StandardMaterial3D.new(); material.albedo_color = Color.html(v.color); material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var shaft := MeshInstance3D.new(); var box := BoxMesh.new()
	box.size = Vector3(float(v.width),float(v.width),float(v.length)); shaft.mesh = box; shaft.material_override = material; shaft.layers = 1 << 19; root.add_child(shaft)
	for angle in [0.0,PI/2]:
		var feather := MeshInstance3D.new(); var fin := BoxMesh.new()
		fin.size = Vector3(float(v.width)*5,float(v.width)*0.25,float(v.length)*0.18)
		feather.mesh = fin; feather.material_override = material; feather.layers = 1 << 19; feather.rotation.z = angle; feather.position.z = float(v.length)*0.36; root.add_child(feather)
	add_child(root)
	return root
func _process(_seconds: float) -> void:
	if core == null: return
	var current: Dictionary = core.archery.visible_flights()
	for id: String in flights.keys():
		if not current.has(id): flights[id].free(); flights.erase(id)
	for id: String in current:
		var f: Dictionary = current[id]
		if not flights.has(id): flights[id] = build(f.visual)
		var node: Node3D = flights[id]
		node.global_position = Vector3(f.position[0],f.position[1],f.position[2])
		var direction := Vector3(f.direction[0],f.direction[1],f.direction[2])
		node.look_at(node.global_position+direction,Vector3.RIGHT if absf(direction.dot(Vector3.UP)) > 0.999 else Vector3.UP)
