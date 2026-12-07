extends SceneTree
## Held images/native values compare with the former unconditional submission.
const Billboards = preload("res://scripts/av/world_billboards.gd")
var checks := 0
var failures := []
var folder := "res://tests/.runs/scenery-submissions-"+str(Time.get_ticks_usec())
class Resources extends RefCounted:
	var selected := "classic"
	var profiles := {}
	var images := {}
	func token() -> Dictionary: return {"content":1,"preset":selected}
	func definition(id: String, kind: String) -> Dictionary:
		return {"ok":true,"value":{"filter":"nearest" if selected == "classic" else "linear-mipmap"}} if kind == "preset" else {"ok":true,"value":profiles[id].duplicate(true)}
	func image(source: Dictionary, _index: int) -> Dictionary: return {"ok":true,"image":images[source.key],"provenance":{"fixture":source.key}}
	func track_billboards(_node: Node) -> void: pass
func _init() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--evidence-root="): folder = argument.trim_prefix("--evidence-root=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder)); call_deferred("run")
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func profile(independent: bool, facing: String) -> Dictionary:
	return {"schema":"world-presentation-v1","kind":"billboard","frames":[{"kind":"media","provider":"@loose","key":"red"},{"kind":"media","provider":"@loose","key":"blue"}],"durations":[0.1,0.3],"static_frame":-1,"phase":"independent","group":"","size":[0.8,0.8],"pivot":[0.4,0.6],"alpha":"blend" if independent else "cutout","facing":facing,"independent":independent,"shadows":false,"provenance":{"source":"Project-authored submission fixture"}}
func reference_render(node: Node3D, camera: Vector3, camera_basis: Basis) -> void:
	var camera_facing := camera_basis.orthonormalized()
	var up: Vector3 = (node.global_basis.inverse()*Vector3.UP).normalized()
	for id: String in node._instances:
		var instance: Dictionary = node._instances[id]
		var value: Dictionary = node._profiles[instance.profile].value
		var frame: int = Billboards.frame(value,node.elapsed,id,instance.profile)
		var position: Vector3 = instance.anchor-node._origin
		if instance.path == "independent":
			var sprite: Sprite3D = instance.sprite
			sprite.position = position; sprite.visible = instance.visible
			sprite.texture = instance.textures[frame]
			var pixels := sprite.texture.get_size()
			sprite.pixel_size = value.size[1]/pixels.y
			sprite.scale = Vector3(value.size[0]/pixels.x/sprite.pixel_size,1,1)
			sprite.offset = Vector2((0.5-value.pivot[0])*pixels.x,(value.pivot[1]-0.5)*pixels.y)
		else:
			var basis := camera_facing
			if value.facing == "fixed-y":
				var toward: Vector3 = camera-position; toward -= up*toward.dot(up)
				basis = Basis.looking_at(-toward.normalized(),up) if toward.length_squared() > 0.000001 else Basis.IDENTITY
			if not instance.visible: basis = basis.scaled(Vector3.ZERO)
			instance.batch.multimesh.set_instance_transform(instance.index,Transform3D(basis,position))
			instance.batch.multimesh.set_instance_custom_data(instance.index,Color(frame,0,0,1))
func settle() -> void:
	for index in 3: await process_frame
	await RenderingServer.frame_post_draw
func compare(node: Node3D, viewport: SubViewport, camera: Camera3D, label: String) -> void:
	node.render(camera.position,camera.basis)
	var before := {}
	for id: String in node._instances:
		var instance: Dictionary = node._instances[id]
		before[id] = [instance.sprite.position,instance.sprite.visible,instance.sprite.texture,instance.sprite.pixel_size,instance.sprite.scale,instance.sprite.offset] if instance.path == "independent" else [instance.batch.multimesh.get_instance_transform(instance.index),instance.batch.multimesh.get_instance_custom_data(instance.index)]
	var image: Image
	if DisplayServer.get_name() != "headless": await settle(); image = viewport.get_texture().get_image()
	reference_render(node,camera.position,camera.basis)
	for id: String in node._instances:
		var instance: Dictionary = node._instances[id]
		var after: Array = [instance.sprite.position,instance.sprite.visible,instance.sprite.texture,instance.sprite.pixel_size,instance.sprite.scale,instance.sprite.offset] if instance.path == "independent" else [instance.batch.multimesh.get_instance_transform(instance.index),instance.batch.multimesh.get_instance_custom_data(instance.index)]
		check(label+" native values "+id,before[id],after)
	if DisplayServer.get_name() != "headless":
		await settle()
		check(label+" exact held pixels",true,image.get_data() == viewport.get_texture().get_image().get_data())
		image.save_png(folder.path_join("scenery-"+label+".png"))
func run() -> void:
	var viewport := SubViewport.new(); viewport.size = Vector2i(320,200); viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(viewport)
	var scene := Node3D.new(); viewport.add_child(scene)
	var environment := WorldEnvironment.new(); environment.environment = Environment.new(); environment.environment.background_mode = Environment.BG_COLOR; environment.environment.background_color = Color(0.15,0.2,0.25); scene.add_child(environment)
	var camera := Camera3D.new(); scene.add_child(camera); camera.current = true
	var resources := Resources.new()
	resources.profiles = {"batch":profile(false,"fixed-y"),"sprite":profile(true,"fixed-y"),"camera":profile(false,"camera")}
	for key in ["red","blue"]:
		var image := Image.create(8,8,false,Image.FORMAT_RGBA8); image.fill(Color.RED if key == "red" else Color.BLUE)
		for y in 3:
			for x in 3: image.set_pixel(x,y,Color.TRANSPARENT)
		resources.images[key] = image
	var node := Billboards.new(); node.resources = resources; scene.add_child(node); node.set_process(false); node.begin("scenery-course"); node.measure_submissions = true
	var placements := [{"id":"batch-a","profile":"batch","anchor":Vector3(-1,0,-3)},{"id":"batch-b","profile":"batch","anchor":Vector3(0,0,-4)},{"id":"sprite","profile":"sprite","anchor":Vector3(1,0,-3)},{"id":"camera","profile":"camera","anchor":Vector3(0,1,-3)}]
	var prepared: Dictionary = node.prepare(placements,node.token()); check("real billboard preparation succeeds",true,prepared.ok)
	check("real billboard commit succeeds",true,node.commit(prepared.token).ok)
	node.render(camera.position,camera.basis); node.render(camera.position,camera.basis)
	check("unchanged draw submits no native values",{"positions":0,"visibility":0,"transforms":0,"frames":0},node.submission_counts)
	await compare(node,viewport,camera,"initial")
	camera.position = Vector3(0.4,0.1,0); camera.rotation = Vector3(0.1,0.08,0)
	node.render(camera.position,camera.basis)
	check("live camera motion refreshes all three batch transforms",3,node.submission_counts.transforms)
	check("camera motion does not resubmit independent anchors",0,node.submission_counts.positions)
	await compare(node,viewport,camera,"camera")
	camera.rotation.y += 0.2
	await compare(node,viewport,camera,"camera-basis")
	scene.rotation.z = 0.1
	node.render(camera.position,camera.basis)
	check("changed world-up refreshes batch transforms",3,node.submission_counts.transforms)
	await compare(node,viewport,camera,"up")
	node.set_culled("batch-a",true); node.set_culled("sprite",true); node.render(camera.position,camera.basis)
	check("culling submits current visibility",1,node.submission_counts.visibility)
	check("culling submits one batch transform",1,node.submission_counts.transforms)
	await compare(node,viewport,camera,"culled")
	node.shift_origin(Vector3(0.2,0,0)); node.render(camera.position,camera.basis)
	check("origin shift refreshes all batch transforms",3,node.submission_counts.transforms)
	check("origin shift refreshes independent position",1,node.submission_counts.positions)
	await compare(node,viewport,camera,"origin")
	node.elapsed = 0.15; node.render(camera.position,camera.basis)
	check("frame clock changes submit actual frame data",true,node.submission_counts.frames > 0)
	await compare(node,viewport,camera,"animation")
	node.set_culled("batch-a",false); node.set_culled("sprite",false)
	await compare(node,viewport,camera,"revealed")
	check("batch replacement succeeds",true,node.rebatch(false).ok)
	check("new batches receive all first transforms",3,node.submission_counts.transforms)
	await compare(node,viewport,camera,"rebatch")
	resources.selected = "smooth"; check("preset replacement succeeds",true,node.rebatch(false).ok)
	await compare(node,viewport,camera,"preset")
	check("independent replacement succeeds",true,node.rebatch(true).ok)
	check("all rebuilt independent anchors submitted",4,node.submission_counts.positions)
	await compare(node,viewport,camera,"independent")
	var restored := [false]
	var sprite: Sprite3D = node._instances.sprite.sprite
	sprite.visibility_changed.connect(func():
		if not sprite.visible and not restored[0]:
			restored[0] = true; node.set_culled("sprite",false))
	node.set_culled("sprite",true); node.render(camera.position,camera.basis)
	check("visibility callback retains its new current work",true,node._visibility_dirty.has("sprite"))
	node.render(camera.position,camera.basis)
	check("next draw applies callback visibility",true,sprite.visible)
	check("completed visibility work releases pending IDs",{},node._visibility_dirty)
	node.set_culled("sprite",true)
	node.retire_scope("scenery-course"); check("retirement releases submission diagnostics",{},node.submission_counts)
	check("retirement releases unfinished visibility work",{},node._visibility_dirty)
	viewport.free()
	var result := {"suite":"scenery-submissions","ok":failures.is_empty(),"checks":checks,"failures":failures}
	print(JSON.stringify(result)); quit(0 if failures.is_empty() else 1)
