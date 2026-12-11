extends SceneTree
## Focused AV render-pass regression: compare exact held pixels with the
## pre-optimization shader/pass, retaining the real composition/capture path.
const Composition = preload("res://scripts/av/view_composition.gd")
const Reference = preload("res://tests/fixtures/view_color_before_sky_gating.gdshader")
var checks := 0
var failures := []
var observations := {}
var captures := {}
var folder := "res://tests/.runs/view-sky-gating-"+str(Time.get_ticks_usec())
class Definitions extends RefCounted:
	var records := {}
	func _init() -> void:
		for entry in JSON.parse_string(FileAccess.get_file_as_string("res://content/av/view.json")).entries: records[entry.id] = entry.value
	func content_ticket() -> int: return 1
	func query(_domain: String, _path: String, id: String) -> Dictionary:
		return {"ok":true,"record":{"value":records[id].duplicate(true),"winner":{"source":"stock-view-fixture"}}} if records.has(id) else {"ok":false,"kind":"missing"}
func _init() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--evidence-root="): folder = argument.trim_prefix("--evidence-root=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	call_deferred("run")
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func settle() -> void:
	for index in 5: await process_frame
	await RenderingServer.frame_post_draw
func overlap_capture(view: Node, slot: int) -> void:
	captures[slot] = await view.capture_world({"content":1,"identity":{"fixture":"overlap","slot":slot}},func(): return true)
func run() -> void:
	root.size = Vector2i(640,400)
	var host := Control.new(); root.add_child(host)
	var scene := Node3D.new(); host.add_child(scene)
	var environment := WorldEnvironment.new(); environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR; environment.environment.background_color = Color(0.23,0.43,0.63); scene.add_child(environment)
	for index in 2:
		var mesh := MeshInstance3D.new(); mesh.mesh = BoxMesh.new(); mesh.position = Vector3(-0.45+index*0.9,0,-2-index*0.5)
		var material := StandardMaterial3D.new(); material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = Color(0.95,0.75,0.39,1.0 if index == 0 else 0.4)
		if index == 1: material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mesh.material_override = material; scene.add_child(mesh)
	var camera := Camera3D.new(); host.add_child(camera); camera.current = true
	var weapon := ColorRect.new(); weapon.color = Color.MAGENTA; weapon.position = Vector2(30,30); weapon.size = Vector2(40,40); host.add_child(weapon)
	var hud := ColorRect.new(); hud.color = Color.GREEN; hud.position = Vector2(100,30); hud.size = Vector2(40,40); host.add_child(hud)
	var view := Composition.new(); host.add_child(view); view.definitions = Definitions.new(); view.bind(host,camera,weapon); view.set_process(false)
	var configuration := Composition.DEFAULTS.duplicate(true); configuration.palette = "review-colors"
	var cases := [
		{"id":"off","color":"off","sky":true},
		{"id":"off-exclude","color":"off","sky":false},
		{"id":"poster-sky","color":"posterization","sky":true},
		{"id":"poster-exclude","color":"posterization","sky":false},
		{"id":"dither-exclude","color":"off","sky":false,"dithering":true},
		{"id":"palette-exclude","color":"palette","sky":false},
		{"id":"vignette","color":"off","sky":false,"vignette":true}]
	for entry in cases:
		var candidate := configuration.duplicate(true)
		for key in entry:
			if key != "id": candidate[key] = entry[key]
		check(entry.id+" commits",true,view.apply_configuration(candidate).ok)
		var needed: bool = not candidate.sky and (candidate.color != "off" or candidate.dithering)
		check(entry.id+" pass matches effective need",SubViewport.UPDATE_ALWAYS if needed else SubViewport.UPDATE_DISABLED,view.sky.render_target_update_mode)
		check(entry.id+" idle preview pass stays disabled",SubViewport.UPDATE_DISABLED,view.world_only.render_target_update_mode)
		if DisplayServer.get_name() == "headless": continue
		await settle()
		var actual: Image = view.processed.get_texture().get_image()
		var direct: Material = view.world_copy.material
		var shader: Shader = view.color_material.shader
		view.color_material.shader = Reference
		view.world_copy.material = view.color_material
		view.sky.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		view._align_sky(); view.color_material.set_shader_parameter("sky_color",view.sky.get_texture())
		await settle()
		var reference: Image = view.processed.get_texture().get_image()
		check(entry.id+" exact reference pixels",true,actual.get_data() == reference.get_data())
		# Recreate the original full two-pass display path with the same shader.
		# Compare held pixels before restoring the production fused display.
		view.world_copy.material = null; view.world_copy.texture = view.world_only.get_texture()
		view.world_only.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		await settle()
		var two_pass: Image = view.processed.get_texture().get_image()
		check(entry.id+" fused colour/overlay pixels equal original two passes",true,reference.get_data() == two_pass.get_data())
		view.world_copy.material = direct; view.world_copy.texture = view.world.get_texture()
		view.world_only.render_target_update_mode = SubViewport.UPDATE_DISABLED
		observations[entry.id] = {"pixels":actual.get_width()*actual.get_height(),"identical":actual.get_data() == reference.get_data()}
		actual.save_png(folder.path_join(entry.id+".png"))
		view.color_material.shader = shader
		view.apply_configuration(candidate)
	# Re-enabling after camera movement must align in the same commit.
	camera.position = Vector3(0.1,0.05,0); camera.fov = 82
	configuration.color = "posterization"; configuration.sky = false
	check("reactivation commits",true,view.apply_configuration(configuration).ok)
	check("reactivation immediately aligns pose",camera.global_transform,view.sky_camera.global_transform)
	check("reactivation immediately aligns projection",camera.fov,view.sky_camera.fov)
	view.faults.quantization = true
	check("optional effect bypass commits",true,view.apply_configuration(configuration).ok)
	check("requested preference survives bypass","posterization",view.configuration.color)
	check("bypassed shader disables reference pass",SubViewport.UPDATE_DISABLED,view.sky.render_target_update_mode)
	view.faults.clear(); view.apply_configuration(configuration)
	var target: SubViewport = view.world; view.faults.allocation = true
	check("allocation failure rejects",false,view.apply_configuration(configuration).ok)
	check("rejection preserves target",target,view.world)
	check("rejection preserves active pass",SubViewport.UPDATE_ALWAYS,view.sky.render_target_update_mode)
	view.faults.clear(); configuration.color = "off"; configuration.sky = true; configuration.resolution = "retro-320"
	check("raster replacement commits",true,view.apply_configuration(configuration).ok)
	check("replacement unused sky stays disabled",SubViewport.UPDATE_DISABLED,view.sky.render_target_update_mode)
	check("raster resolution retained",Vector2i(320,200),view.world.size)
	if DisplayServer.get_name() != "headless":
		await settle()
		var current: Image = view.processed.get_texture().get_image()
		check("first-person remains in composed output",Color.MAGENTA,current.get_pixel(40,40))
		check("HUD excluded from processed target",true,current.get_pixel(110,40) != Color.GREEN)
		var preview: Dictionary = await view.capture_world({"content":1,"identity":{"fixture":"sky-gating"}},func(): return true)
		check("real preview capture succeeds",true,preview.ok)
		var only: Image = view.world_only.get_texture().get_image()
		check("world-only target excludes first-person",true,only.get_pixel(40,40) != Color.MAGENTA)
		check("successful capture releases preview rendering",SubViewport.UPDATE_DISABLED,view.world_only.render_target_update_mode)
		if preview.ok:
			var image := Image.new(); image.load_png_from_buffer(preview.payload.png)
			var expected := only.duplicate(); expected.convert(Image.FORMAT_RGB8)
			check("preview equals processed world without overlays",true,expected.get_data() == image.get_data())
			image.save_png(folder.path_join("world-preview.png"))
		var stale: Dictionary = await view.capture_world({"content":1,"identity":{}},func(): return false)
		check("stale preview remains placeholder",false,stale.ok)
		check("stale capture releases preview rendering",SubViewport.UPDATE_DISABLED,view.world_only.render_target_update_mode)
		var mask: int = camera.cull_mask
		overlap_capture.call_deferred(view,0); overlap_capture.call_deferred(view,1)
		for i in 30:
			if captures.size() == 2: break
			await process_frame
		check("both overlapping captures terminate",2,captures.size())
		check("superseded capture rejects",false,captures.get(0,{"ok":true}).ok)
		check("newer current capture succeeds",true,captures.get(1,{"ok":false}).ok)
		check("overlap restores the original camera mask",mask,camera.cull_mask)
		check("latest capture releases the preview pass",SubViewport.UPDATE_DISABLED,view.world_only.render_target_update_mode)
	view.dispose(); await process_frame; host.free()
	var result := {"suite":"view-sky-gating","ok":failures.is_empty(),"checks":checks,"failures":failures,"images":observations,"root":folder}
	FileAccess.open(folder.path_join("sky-"+DisplayServer.get_name()+"-result.json"),FileAccess.WRITE).store_string(JSON.stringify(result,"\t"))
	print(JSON.stringify(result)); quit(0 if failures.is_empty() else 1)
