extends SceneTree
## Held images/native values compare with the former unconditional submission.
const Billboards = preload("res://scripts/av/world_billboards.gd")
const Reference = preload("res://tests/scenery_cpu_reference.gd")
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
	var originals := Reference.install(node,camera.position,camera.basis)
	for id: String in node._instances:
		var instance: Dictionary = node._instances[id]
		var after: Array = [instance.sprite.position,instance.sprite.visible,instance.sprite.texture,instance.sprite.pixel_size,instance.sprite.scale,instance.sprite.offset] if instance.path == "independent" else [instance.batch.multimesh.get_instance_transform(instance.index),instance.batch.multimesh.get_instance_custom_data(instance.index)]
		check(label+" native values "+id,before[id],after)
	if DisplayServer.get_name() != "headless":
		await settle()
		var control := viewport.get_texture().get_image()
		check(label+" nonempty readbacks",true,image != null and control != null and not image.is_empty() and not control.is_empty())
		if image != null and control != null and not image.is_empty() and not control.is_empty():
			var painted := 0; var edge := 0; var differences := 0
			for y in image.get_height():
				for x in image.get_width():
					var color := image.get_pixel(x,y)
					if color.r > 0.7 or color.b > 0.7:
						painted += 1
						if x < 16: edge += 1
					if color != control.get_pixel(x,y): differences += 1
			check(label+" visible imagery",true,painted > 50)
			if label.begins_with("edge"): check(label+" left edge visible",true,edge > 10)
			check(label+" differing pixels",0,differences)
			check(label+" exact held pixels",true,image.get_data() == control.get_data())
			if differences: control.save_png(folder.path_join("control-"+label+".png"))
			check(label+" capture",OK,image.save_png(folder.path_join("scenery-"+label+".png")))
	Reference.restore(originals)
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
	if not prepared.ok: viewport.free(); quit(1); return
	var committed: Dictionary = node.commit(prepared.token)
	check("real billboard commit succeeds",true,committed.ok)
	if not committed.ok: viewport.free(); quit(1); return
	node.render(camera.position,camera.basis); node.render(camera.position,camera.basis)
	check("unchanged draw submits no native values",{"positions":0,"visibility":0,"transforms":0,"frames":0},node.submission_counts)
	await compare(node,viewport,camera,"initial")
	camera.position = Vector3(0.4,0.1,0); camera.rotation = Vector3(0.1,0.08,0)
	node.render(camera.position,camera.basis)
	check("live camera motion refreshes all three batch transforms",3,node.submission_counts.transforms)
	check("camera motion does not resubmit independent anchors",0,node.submission_counts.positions)
	await compare(node,viewport,camera,"camera")
	camera.rotation.y += 0.2
	node.render(camera.position,camera.basis)
	check("yaw only changes full-facing batch",1,node.submission_counts.transforms)
	camera.rotation.x -= 0.22
	node.render(camera.position,camera.basis)
	check("pitch only changes full-facing batch",1,node.submission_counts.transforms)
	await compare(node,viewport,camera,"camera-basis")
	scene.rotation.z = 0.1
	node.render(camera.position,camera.basis)
	check("changed world-up refreshes fixed transforms",2,node.submission_counts.transforms)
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
	scene.transform = Transform3D.IDENTITY; camera.transform = Transform3D.IDENTITY
	node.shift_origin(Vector3.ZERO)
	var edge_profile := profile(false,"fixed-y")
	edge_profile.size = [1.6,1.8]; edge_profile.pivot = [0.08,0.75]
	edge_profile.static_frame = 1
	resources.profiles.edge = edge_profile
	var sync := profile(false,"fixed-y"); sync.phase = "synchronized"; sync.group = "shared"
	resources.profiles.sync = sync
	var fresh := [{"id":"edge","profile":"edge","anchor":Vector3(-3.9,0,-3)},{"id":"sync","profile":"sync","anchor":Vector3(0,0,-3)},placements[2]]
	for preset in ["classic","smooth"]:
		resources.selected = preset
		prepared = node.prepare(fresh,node.token())
		check("replacement ready "+preset,true,prepared.ok)
		if not prepared.ok: viewport.free(); quit(1); return
		committed = node.commit(prepared.token)
		check("replacement installed "+preset,true,committed.ok)
		if not committed.ok: viewport.free(); quit(1); return
		node.elapsed = 0.099999
		await compare(node,viewport,camera,"edge-"+preset)
		check("static selected "+preset,1,node.projection("edge").frame)
		check("before half-open boundary "+preset,0,node.projection("sync").frame)
		node.set_culled("sync",true)
		node.elapsed = 0.1
		await compare(node,viewport,camera,"hidden-"+preset)
		check("at half-open boundary "+preset,1,node.projection("sync").frame)
		node.set_culled("sync",false)
		await compare(node,viewport,camera,"boundary-"+preset)
		node.render(Vector3(0,1,-3),Basis.IDENTITY)
		check("vertical fallback "+preset,Basis.IDENTITY,node._instances.sync.batch.multimesh.get_instance_transform(0).basis)
	node.child_entered_tree.connect(func(_node: Node): node.set_culled("sync",true),CONNECT_ONE_SHOT)
	check("replacement with attachment callback commits",true,node.rebatch(false).ok)
	check("culling during attachment reaches replacement",false,node._instances.sync.visible)
	node.set_culled("sync",false)
	node.render(camera.position,camera.basis)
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
	# Rotated block at PH distances with an offset pivot. Distinct texels
	# expose a change of sampling at oblique angles, even inside the cutout.
	var detail := Image.create(64,64,false,Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			detail.set_pixel(x,y,Color.RED if (x+3*y)%5 < 2 else Color.BLUE)
	resources.images.detail = detail
	var high := profile(false,"fixed-y")
	high.frames = [{"kind":"media","provider":"@loose","key":"detail"}]
	high.static_frame = 0; high.durations = [0.25]
	high.size = [2.3,1.8]; high.pivot = [0.28,0.84]
	resources.profiles.detail = high
	scene.position = Vector3(38.3,13.475,-7)
	scene.rotation = Vector3(0.02,1.02,-0.08)
	var detail_anchor := Vector3(-0.65,-0.33,-2.7)
	for preset in ["classic","smooth"]:
		resources.selected = preset
		prepared = node.prepare([{"id":"poster","profile":"detail","anchor":detail_anchor}],node.token())
		check("detail ready "+preset,true,prepared.ok)
		if not prepared.ok: viewport.free(); quit(1); return
		committed = node.commit(prepared.token)
		check("detail installed "+preset,true,committed.ok)
		if not committed.ok: viewport.free(); quit(1); return
		for index in 4:
			camera.position = Vector3(-0.15+0.127*index,0.24,-0.7+0.019*index)
			camera.look_at(scene.to_global(detail_anchor+Vector3(0.35,0.61,0)))
			await compare(node,viewport,camera,"detail-"+preset+str(index))
	node.set_culled("poster",true)
	node.retire_scope("scenery-course"); check("retirement releases submission diagnostics",{},node.submission_counts)
	check("retirement releases unfinished visibility work",{},node._visibility_dirty)
	viewport.free()
	var result := {"suite":"scenery-submissions","ok":failures.is_empty(),"checks":checks,"failures":failures}
	print(JSON.stringify(result)); quit(0 if failures.is_empty() else 1)
