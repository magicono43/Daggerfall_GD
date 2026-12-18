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
	if DisplayServer.get_name() != "headless" and is_inside_tree():
		_warm_surface()

## One private draw at view setup. Use the flight material override and
## transient layer, with no gameplay flight, shared world or visible output.
func _warm_surface() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(32,32)
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(view)
	var camera := Camera3D.new()
	camera.cull_mask = 1 << 19
	view.add_child(camera)
	var shape := MeshInstance3D.new()
	shape.mesh = _box
	shape.material_override = _box.material.duplicate()
	shape.layers = 1 << 19
	shape.position = Vector3(0,0,-2)
	view.add_child(shape)
	preload("res://scripts/av/spell_presentation.gd").prepare_surface(view)
	RenderingServer.frame_post_draw.connect(view.queue_free,CONNECT_ONE_SHOT)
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
