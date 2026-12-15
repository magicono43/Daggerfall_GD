extends Node3D
## Derived shafts/fletching only. No physics, input, RNG or gameplay callbacks.
var core: RefCounted
var flights := {}
# All profiles use the same unshaded unit box. Supply its material before
# instantiation so the renderer can prepare the surface while binding the view.
# Only dimensions and tint depend on the current published flight.
var _box: BoxMesh
func bind(owner: RefCounted) -> void:
	core = owner; core.retiring.connect(retire)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_box = BoxMesh.new()
	_box.material = material
	_box.get_rid()
func retire(_scope: String) -> void:
	for node: Node3D in flights.values(): node.free()
	flights.clear()

func build(v: Dictionary) -> Node3D:
	var root := Node3D.new()
	var material := _box.material.duplicate() as StandardMaterial3D
	material.albedo_color = Color.html(v.color)
	var width := float(v.width)
	var length := float(v.length)
	for i in 3:
		var part := MeshInstance3D.new()
		part.mesh = _box
		part.material_override = material
		part.layers = 1 << 19
		if i == 0:
			part.scale = Vector3(width,width,length)
		else:
			part.scale = Vector3(width*5,width*0.25,length*0.18)
			part.rotation.z = 0.0 if i == 1 else PI/2
			part.position.z = length*0.36
		root.add_child(part)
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
