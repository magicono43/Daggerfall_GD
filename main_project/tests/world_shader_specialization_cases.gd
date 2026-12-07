extends SceneTree
const AV = preload("res://scripts/av/replacement_instances.gd")
const Reference = preload("res://tests/world_atlas_reference.gd")
var checks := 0
var failures := []
var folder := "res://tests/.runs/world-shader-specialization-"+str(Time.get_ticks_usec())
class Materials extends "res://scripts/av/world_materials.gd":
	var emitting := false
	var mapped := false
	func definition(_id: String, _kind: String) -> Dictionary: return {"ok":true} if emitting or mapped else {"ok":false,"kind":"missing"}
	func configure(material: StandardMaterial3D, _preset: Dictionary, _context: Dictionary) -> Dictionary:
		if emitting: material.emission_enabled = true; material.emission = Color(0.1,0.25,0.05)
		if mapped:
			var image := Image.create(8,8,false,Image.FORMAT_RGBA8); image.fill(Color(0.8,0.5,0.9))
			material.normal_enabled = true; material.normal_texture = ImageTexture.create_from_image(image)
		return {"ok":true}
func _init() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--evidence-root="): folder = argument.trim_prefix("--evidence-root=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder)); call_deferred("run")
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func settle() -> void:
	for index in 5: await process_frame
	await RenderingServer.frame_post_draw
func run() -> void:
	var viewport := SubViewport.new(); viewport.size = Vector2i(320,200); viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(viewport)
	var scene := Node3D.new(); viewport.add_child(scene)
	var camera := Camera3D.new(); scene.add_child(camera); camera.current = true
	var environment := WorldEnvironment.new(); environment.environment = Environment.new(); environment.environment.background_mode = Environment.BG_COLOR; environment.environment.background_color = Color(0.23,0.43,0.63)
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; environment.environment.ambient_light_color = Color.WHITE; environment.environment.ambient_light_energy = 0.4; scene.add_child(environment)
	var light := OmniLight3D.new(); light.position = Vector3(1,1,0); scene.add_child(light)
	var owner := Materials.new()
	var quad := QuadMesh.new(); quad.size = Vector2(2,2)
	var arrays := quad.surface_get_arrays(0)
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	for i in uv.size(): uv[i] = uv[i]*24-Vector2(0.0000001,0)
	arrays[Mesh.ARRAY_TEX_UV] = uv
	# Two independently bound triangles exercise flat vertex-stage reads of
	# different atlas regions/source dimensions, including wrap boundaries.
	var expanded := []; expanded.resize(Mesh.ARRAY_MAX)
	var vertices := PackedVector3Array(); var normals := PackedVector3Array(); var coordinates := PackedVector2Array(); var bindings := PackedVector2Array()
	for index in arrays[Mesh.ARRAY_INDEX].size():
		var source: int = arrays[Mesh.ARRAY_INDEX][index]
		vertices.append(arrays[Mesh.ARRAY_VERTEX][source]); normals.append(arrays[Mesh.ARRAY_NORMAL][source]); coordinates.append(uv[source]); bindings.append(Vector2(0 if index < 3 else 1,0))
	expanded[Mesh.ARRAY_VERTEX] = vertices; expanded[Mesh.ARRAY_NORMAL] = normals; expanded[Mesh.ARRAY_TEX_UV] = coordinates; expanded[Mesh.ARRAY_TEX_UV2] = bindings; arrays = expanded
	var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var node := MeshInstance3D.new(); node.mesh = mesh; node.position.z = -3; scene.add_child(node)
	var cases := []
	for filter in ["nearest","linear-mipmap"]:
		for alpha in [Image.ALPHA_NONE,Image.ALPHA_BIT,Image.ALPHA_BLEND]: cases.append({"id":filter+"-"+str(alpha),"filter":filter,"alpha":alpha,"emission":false,"normal":false})
	cases.append({"id":"emission","filter":"nearest","alpha":Image.ALPHA_NONE,"emission":true,"normal":false})
	cases.append({"id":"normal-emission","filter":"linear-mipmap","alpha":Image.ALPHA_NONE,"emission":true,"normal":true})
	for entry: Dictionary in cases:
		var image := Image.create(8,8,false,Image.FORMAT_RGBA8)
		for y in 8:
			for x in 8: image.set_pixel(x,y,Color(0.8 if x < 4 else 0.2,0.4,0.25,0.0 if entry.alpha == Image.ALPHA_BIT and x < 3 else 0.4 if entry.alpha == Image.ALPHA_BLEND else 1.0))
		var other: Image = image.duplicate(); other.flip_x()
		var palette := AV.dungeon_palette({"1/0":{"image":image,"source_size":Vector2i(8,8),"alpha":entry.alpha},"2/0":{"image":other,"source_size":Vector2i(16,8),"alpha":entry.alpha}})
		node.set_meta("world_palette",palette); owner.emitting = entry.emission; owner.mapped = entry.normal
		var built: Dictionary = owner.prepare(node,[],{}, {"filter":entry.filter,"normal_maps":entry.normal})
		check(entry.id+" prepares",true,built.ok)
		var material: ShaderMaterial = built.materials[0]; node.material_override = material
		check(entry.id+" cutout only when required",entry.alpha == Image.ALPHA_BIT,material.shader.code.contains("discard;"))
		check(entry.id+" blend path retained",entry.alpha == Image.ALPHA_BLEND,material.shader.code.contains("ALPHA ="))
		check(entry.id+" emission follows resolved data",entry.emission,material.shader.code.contains("EMISSION ="))
		check(entry.id+" normal map follows resolved data",entry.normal,material.shader.code.contains("normal_layers"))
		if DisplayServer.get_name() == "headless": continue
		await settle()
		var actual: Image = viewport.get_texture().get_image()
		var original := material.shader; var parameters := Reference.parameters(material)
		Reference.apply(material,Reference.shader(palette,{"filter":entry.filter},entry.normal),parameters)
		await settle()
		var old: Image = viewport.get_texture().get_image()
		check(entry.id+" exact reference pixels",true,actual.get_data() == old.get_data())
		actual.save_png(folder.path_join("shader-"+entry.id+".png"))
		Reference.apply(material,original,parameters)
	node.mesh = null; node.material_override = null; viewport.free()
	print(JSON.stringify({"suite":"world-shader-specialization","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
