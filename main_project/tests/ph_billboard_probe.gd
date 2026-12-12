extends RefCounted
## Held PH scenery against the pre-optimization CPU material. Use with the
## rendered crowd setup only, outside the natural timing course.
const Reference = preload("res://tests/scenery_cpu_reference.gd")
const Camera = preload("res://scripts/av/view_camera.gd")
const Boards = preload("res://scripts/av/world_billboards.gd")

static func capture(target: SubViewport) -> Image:
	for step in 4: await target.get_tree().process_frame
	await RenderingServer.frame_post_draw
	return target.get_texture().get_image()

static func differences(first: Image, second: Image) -> int:
	if first == null or second == null or first.is_empty() or first.get_size() != second.get_size(): return -1
	if first.get_data() == second.get_data(): return 0
	var count := 0
	for y in first.get_height():
		for x in first.get_width():
			if first.get_pixel(x,y) != second.get_pixel(x,y): count += 1
	return count

static func compare(host: Node, shell: RefCounted, folder: String) -> Dictionary:
	var views := []
	var target: SubViewport = host.controller.providers.view_composition.world_only
	var viewport := host.get_viewport()
	var previous: Dictionary = viewport.get_meta(Camera.KEY,{}).duplicate()
	var saved_camera: Camera3D = shell.view.camera
	var center := Vector3.ZERO
	var distance := INF
	var profile := ""
	var actors: Node = shell.enemy_visuals
	for node in host.find_children("*","Node3D",true,false):
		if node.get_script() != Boards or node._batches.is_empty(): continue
		views.append(node)
		for instance in node._instances.values():
			if instance.path != "batch": continue
			var anchor: Vector3 = node.to_global(instance.anchor-node._origin)
			var d := anchor.distance_to(saved_camera.global_position)
			if d < distance:
				distance = d; center = anchor; profile = instance.profile
	if views.is_empty() or target == null: return {"ok":false,"reason":"Missing PH view"}
	var mode := target.render_target_update_mode
	target.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	# As in the population inspections, only the camera moves. No MOVE or
	# gameplay placement writes. Freeze animation during readback.
	var camera := Camera3D.new()
	saved_camera.get_parent().add_child(camera)
	camera.make_current()
	Camera.bind(viewport,camera,camera)
	var frozen := {}
	for node in views+[actors]:
		frozen[node] = node.is_processing()
		node.set_process(false)
	var result := {"ok":true,"profile":profile,"center":str(center),"views":views.size(),"samples":[]}
	for angle in [0.0,0.71,1.47]:
		camera.global_position = center+Vector3(1.45,0.18,1.3).rotated(Vector3.UP,angle)
		camera.look_at(center)
		actors.render()
		for node in views:
			node.elapsed = 0.375
			node.render(node.to_local(camera.global_position),node.global_basis.inverse()*camera.global_basis)
		var actual: Image = await capture(target)
		var controls := {}
		for node in views:
			controls[node] = Reference.install(node,node.to_local(camera.global_position),node.global_basis.inverse()*camera.global_basis)
		var control: Image = await capture(target)
		for node in views:
			Reference.restore(controls[node])
			node._root.hide()
		var hidden: Image = await capture(target)
		for node in views: node._root.show()
		var restored: Image = await capture(target)
		var diff := differences(actual,control)
		var covered := differences(actual,hidden)
		var repeat := differences(actual,restored)
		var sample := {"angle":angle,"different":diff,"covered":covered,"repeat":repeat}
		result.samples.append(sample)
		if diff != 0 or covered <= 256 or repeat != 0: result.ok = false
		if diff < 0 or covered < 0 or repeat < 0: break
		var name := "billboard-"+str(angle)
		if actual.save_png(folder.path_join(name+".png")) != OK or control.save_png(folder.path_join(name+"-cpu.png")) != OK: result.ok = false
	for node in frozen: node.set_process(frozen[node])
	saved_camera.make_current()
	camera.free()
	if previous.is_empty(): viewport.remove_meta(Camera.KEY)
	else: viewport.set_meta(Camera.KEY,previous)
	target.render_target_update_mode = mode
	return result
