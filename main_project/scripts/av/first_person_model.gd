extends SubViewport
## Independent transparent view world: it contains only validated view meshes,
## never world objects. Fixed profile FOV/near plane prevents wall disappearance
## without rendering world geometry through walls. No physics or input.
var visual_root: Node3D
var nodes := {}
var resource := {}
var camera: Camera3D
func _init() -> void:
	transparent_bg = true; own_world_3d = true
	handle_input_locally = false; physics_object_picking = false
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	camera = Camera3D.new(); camera.near = 0.01; camera.far = 10; add_child(camera); camera.current = true
func build(value: Dictionary, fov: float) -> void:
	if is_instance_valid(visual_root): visual_root.free()
	nodes.clear(); resource = value; camera.fov = fov
	visual_root = Node3D.new(); add_child(visual_root)
	for index in resource.included:
		var node := Node3D.new(); node.transform = resource.transforms[index]; nodes[index] = node
		var source: Dictionary = resource.nodes[index]
		if source.has("mesh"):
			var mesh := MeshInstance3D.new(); mesh.mesh = resource.meshes[int(source.mesh)]; node.add_child(mesh)
	for index in nodes:
		var parent: Node3D = nodes.get(resource.parents.get(index,-1),visual_root)
		parent.add_child(nodes[index])
	var light := DirectionalLight3D.new(); light.rotation_degrees = Vector3(-30,-30,0); visual_root.add_child(light)
func sample(clip_name: String, progress: float, placement: Dictionary, sway: Vector2) -> bool:
	if not resource.get("animations",{}).has(clip_name): return false
	var clip: Dictionary = resource.animations[clip_name]
	var time := clampf(progress,0,1)*float(clip.duration)
	for index in nodes: nodes[index].transform = resource.transforms[index]
	for track in clip.tracks:
		var times: Array = track.times
		var low := 0
		var high := times.size()-1
		while low < high:
			var mid := int((low+high+1)/2)
			if float(times[mid][0]) <= time: low = mid
			else: high = mid-1
		var next := mini(low+1,times.size()-1)
		var factor := 0.0 if next == low or track.interpolation == "STEP" else clampf((time-float(times[low][0]))/(float(times[next][0])-float(times[low][0])),0,1)
		var a: Array = track.values[low]; var b: Array = track.values[next]
		var node: Node3D = nodes[track.node]
		if track.path == "rotation": node.quaternion = Quaternion(a[0],a[1],a[2],a[3]).slerp(Quaternion(b[0],b[1],b[2],b[3]),factor)
		else:
			var value := Vector3(a[0],a[1],a[2]).lerp(Vector3(b[0],b[1],b[2]),factor)
			if track.path == "translation": node.position = value
			else: node.scale = value
	visual_root.position = Vector3(placement.position[0]+sway.x,placement.position[1]+sway.y,placement.position[2])
	visual_root.rotation = Vector3(placement.rotation[0],placement.rotation[1],placement.rotation[2])
	visual_root.scale = Vector3(placement.scale[0],placement.scale[1],placement.scale[2])
	return true
