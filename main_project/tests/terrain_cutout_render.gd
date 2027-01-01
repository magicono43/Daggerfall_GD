extends SceneTree
## Controlled pixels through the live atlas, sector and depth paths.
const Foliage = preload("res://scripts/av/terrain_foliage.gd")
var view: SubViewport
var failed := false

class Detail extends RefCounted:
	var count := 1
	var groups := [PackedVector4Array([Vector4.ZERO])]

class Cell extends RefCounted:
	var detail := Detail.new()

class Art extends RefCounted:
	var selected := "nearest"
	func definition(id: String, _kind: String) -> Dictionary:
		return {"ok":false} if id=="missing" else {"ok":true,"value":{"filter":id}}
	var pixels: Image
	var value := {"frames":[{}],"static_frame":0,"size":[4,4],"pivot":[0.5,0.5],
		"alpha":"cutout","facing":"fixed-y","shadows":false,"independent":false,
		"durations":[0.25],"phase":"synchronized"}
	func nature_profile(_archive, _record, _original) -> Dictionary:
		return {"ok":true,"value":value}
	func image(_frame, _key) -> Dictionary:
		return {"ok":true,"image":pixels}

func _initialize() -> void:
	run.call_deferred()

func _sample(label: String, left: Color, right: Color, y := 64, spread := 32) -> void:
	for i in 3: await RenderingServer.frame_post_draw
	var image := view.get_texture().get_image()
	var actual := [image.get_pixel(64-spread,y),image.get_pixel(64+spread,y)]
	print(label," ",actual)
	for i in 2:
		var goal: Color = [left,right][i]
		var value: Color = actual[i]
		if Vector3(value.r,value.g,value.b).distance_to(Vector3(goal.r,goal.g,goal.b))>0.05:
			failed = true
			push_error(label+" unexpected pixel "+str(i))

const Display = preload("res://scripts/av/terrain_display.gd")
const Boards = preload("res://scripts/av/world_billboards.gd")

func _borrow_shaders(av: RefCounted, refs: Array) -> bool:
	var requested := Display.prepare_restore(av)
	if requested.size()!=3: return false
	for resource in requested: refs.append(weakref(resource))
	var display := Display.new()
	display.configure(null,{},"winter")
	var nearest: bool = av.selected=="nearest"
	if requested[0]!=Boards._batch_shader(nearest,false,true) or requested[0]==Boards._batch_shader(nearest,false,false): return false
	if requested[1]!=display._shader or requested[2]==display.water: return false
	if requested[2].transparency!=display.water.transparency or requested[2].cull_mode!=display.water.cull_mode: return false
	requested.clear()
	return refs[1].get_ref()==display._shader

func _restore_shaders() -> bool:
	var av := Art.new()
	av.selected = "missing"
	if not Display.prepare_restore(av).is_empty(): return false
	for filtering in ["nearest","linear-mipmap"]:
		av.selected = filtering
		var refs := []
		if not _borrow_shaders(av,refs): return false
		if not refs.all(func(ref): return ref.get_ref()==null): return false
	print("restore shader reuse, isolation and release passed")
	return true

func run() -> void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	if RenderingServer.get_current_rendering_driver_name()=="d3d12" and not _restore_shaders():
		push_error("Restore shader identity or lifetime changed.")
		quit(1)
		return
	view = SubViewport.new()
	view.size = Vector2i(128,128)
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var camera := Camera3D.new()
	camera.set_orthogonal(4.0,0.05,500.0)
	camera.environment = Environment.new()
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.background_color = Color.RED
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color.WHITE
	camera.environment.ambient_light_sky_contribution = 0
	camera.environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	view.add_child(camera)
	var trees := {}
	for record in range(1,32):
		var quad := QuadMesh.new()
		quad.size = Vector2.ZERO
		trees[record] = quad
	var pixels := Image.create_empty(2,1,false,Image.FORMAT_RGBA8)
	pixels.set_pixel(0,0,Color(0,1,0,127.0/255))
	pixels.set_pixel(1,0,Color(0,1,0,128.0/255))
	trees[1].size = Vector2(4,4)
	trees[1].material = StandardMaterial3D.new()
	trees[1].material.set_meta("cutout",pixels)
	var near := Shader.new()
	var far := Shader.new()
	near.code = Foliage.Cutout.lit(Foliage.SOURCE)
	far.code = Foliage.Cutout.lit(Foliage.DISTANT)
	var bank := {"combined":QuadMesh.new(),"distant":ShaderMaterial.new()}
	Foliage.publish(bank,Foliage.prepare(near,trees,[1,1,1]),far)
	var grove := Node3D.new()
	view.add_child(grove)
	Foliage.populate(grove,Detail.new(),Vector3.ZERO,bank.combined,bank.distant)
	grove.position.z = -4
	await _sample("binary threshold against sky",Color.RED,Color.GREEN)
	var plane := MeshInstance3D.new()
	plane.mesh = QuadMesh.new()
	plane.mesh.size = Vector2(4,4)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color.BLUE
	plane.material_override = mat
	plane.position.z = -6
	view.add_child(plane)
	await _sample("opaque ground behind",Color.BLUE,Color.GREEN)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	await _sample("later transparent draw behind",Color.BLUE,Color.GREEN)
	plane.position.z = -2
	await _sample("later transparent draw in front",Color.BLUE,Color.BLUE)
	# Use the live translucent water material under neutral diffuse light.
	var terrain := preload("res://scripts/av/terrain_display.gd").new()
	terrain.configure(null,{},"winter")
	plane.material_override = terrain.water
	plane.position.z = -6
	var water := Color(0.18,0.37,0.48).srgb_to_linear()
	await _sample("water behind holes",Color.RED.lerp(water,0.82).linear_to_srgb(),Color.GREEN)
	plane.position.z = -2
	await _sample("water before tree",Color.RED.lerp(water,0.82).linear_to_srgb(),Color.GREEN.lerp(water,0.82).linear_to_srgb())
	plane.material_override = mat
	plane.hide()
	grove.position.z = -0.4
	await _sample("near rejection",Color.RED,Color.RED)
	grove.position.z = -200
	await _sample("near range inclusive",Color.RED,Color.GREEN)
	camera.environment.ambient_light_energy = 0
	await _sample("dark near",Color.RED,Color.BLACK)
	camera.environment.ambient_light_energy = 1
	grove.position.z = -201
	# Forward+ blends linear light before the viewport's sRGB encoding.
	var blend := Color(0.5,0.5,0).linear_to_srgb()
	await _sample("far coverage",blend,blend)
	camera.environment.ambient_light_energy = 0
	var dark := Color(0.5,0,0).linear_to_srgb()
	await _sample("dark far",dark,dark)
	grove.position.z = -4
	await _compare(grove,bank.combined.material)
	# A later, overlapping sector sees the depth only on the solid half.
	var second := {"combined":QuadMesh.new(),"distant":ShaderMaterial.new()}
	pixels.fill(Color.BLUE)
	Foliage.publish(second,Foliage.prepare(near,trees,[1,1,1]),far)
	var other := Node3D.new()
	view.add_child(other)
	Foliage.populate(other,Detail.new(),Vector3.ZERO,second.combined,second.distant)
	other.position.z = -5
	await _sample("overlapping cutouts",Color.BLUE,Color.GREEN)
	other.position.z = -3
	await _sample("reversed overlap",Color.BLUE,Color.BLUE)
	other.free()
	grove.free()
	plane.position.z = -6
	plane.show()
	if not await _separate(plane): failed = true
	view.free()
	quit(1 if failed else 0)

# A uniform environmental gain can follow a blend but cannot respond to a
# point light within a single crown. Compare with identical texture and depth.
func _compare(grove: Node3D, lit: ShaderMaterial) -> void:
	var camera := view.get_camera_3d()
	var env: Environment = camera.environment
	var sampler = preload("res://tests/held_view_sampler.gd")
	var shader := Shader.new()
	shader.code = Foliage.SOURCE.replace("void fragment()", "uniform float gain; void fragment()").replace("pixel.rgb * tint","pixel.rgb * tint * gain")
	var shared := Foliage.Cutout.material(shader)
	for key in ["sheet","sizes","regions","tint"]: shared.set_shader_parameter(key,lit.get_shader_parameter(key))
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(1,0,-3)
	lamp.omni_range = 3
	lamp.light_energy = 8
	view.add_child(lamp)
	var mesh: QuadMesh = grove.get_child(0).multimesh.mesh
	for test in [shared,lit]:
		mesh.material = test
		var label := "shared" if test==shared else "scene"
		lamp.visible = false
		for gain in [1.0,0.25,0.0]:
			env.ambient_light_energy = gain
			shared.set_shader_parameter("gain",gain)
			await _sample(label+" gain "+str(gain),Color.RED,Color(0,gain,0).linear_to_srgb())
		lamp.visible = true
		await _sample(label+" lamp",Color.RED,Color.BLACK if test==shared else Color.GREEN)
		var timing: Dictionary = await sampler.measure(view)
		print(label," valid ",timing.ok," gpu ",timing.get("gpu")," cpu ",timing.get("cpu")," calls ",timing.get("visible_calls"))
	lamp.free()
	env.ambient_light_energy = 1

func _separate(plane: MeshInstance3D) -> bool:
	var art := Art.new()
	art.pixels = Image.create_empty(2,1,false,Image.FORMAT_RGBA8)
	art.pixels.set_pixel(0,0,Color(0,1,0,127.0/255))
	art.pixels.set_pixel(1,0,Color(0,1,0,128.0/255))
	var display := preload("res://scripts/av/terrain_display.gd").new()
	display._av = art
	display._options = {"nature_archive":504}
	display._records = [12]
	var camera := view.get_camera_3d()
	for facing in ["fixed-y","camera"]:
		art.value.facing = facing
		var built := display._tree({"nature":505,"tint":[1,1,1]},12)
		var bank := {"combined":QuadMesh.new(),"trees":{12:built.mesh}}
		var plants := display.decorate(Cell.new(),Vector3(0,0,-4),bank)
		view.add_child(plants)
		await _sample("fallback "+facing,Color.BLUE,Color.GREEN)
		camera.environment.ambient_light_energy = 0
		await _sample("dark fallback "+facing,Color.BLUE,Color.BLACK)
		camera.environment.ambient_light_energy = 1
		plane.hide()
		camera.rotation.x = -PI/3
		camera.position = Vector3(0,0,-4)+camera.basis.z*4
		await _sample("pitched "+facing,Color.RED,Color.GREEN if facing=="camera" else Color.RED,16)
		camera.transform = Transform3D.IDENTITY
		plane.show()
		var multi: MultiMesh = plants.get_child(0).multimesh
		multi.set_instance_transform(0,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*0.18),Vector3(0,0,-4)))
		await _sample("scrub scale "+facing,Color.BLUE,Color.BLUE)
		await _sample("scrub center "+facing,Color.BLUE,Color.GREEN,64,6)
		plants.free()
		display._meshes.clear()
	var tinted := display._tree({"nature":505,"tint":[1,0.5,1]},12)
	var patch := display.decorate(Cell.new(),Vector3(0,0,-4),{"combined":QuadMesh.new(),"trees":{12:tinted.mesh}})
	view.add_child(patch)
	await _sample("fallback tint",Color.BLUE,Color(0,0.5,0))
	patch.free()
	art.value.alpha = "blend"
	var blended := display._tree({"nature":505,"tint":[1,1,1]},12)
	patch = display.decorate(Cell.new(),Vector3(0,0,-4),{"combined":QuadMesh.new(),"trees":{12:blended.mesh}})
	view.add_child(patch)
	var cyan := Color(0,0.5,0.5).linear_to_srgb()
	await _sample("blended profile",cyan,cyan)
	camera.environment.ambient_light_energy = 0
	var dim := Color(0,0,0.5).linear_to_srgb()
	await _sample("dark blended profile",dim,dim)
	camera.environment.ambient_light_energy = 1
	patch.free()
	art.value.alpha = "cutout"
	var boards := preload("res://scripts/av/world_billboards.gd").new()
	view.add_child(boards)
	var next := art.pixels.duplicate()
	next.fill(Color.YELLOW)
	art.value.static_frame = -1
	art.value.durations = [0.25,0.25]
	art.value.frames = [{},{}]
	boards._profiles = {"tree":{"value":art.value,"images":[art.pixels,next],"extent":Vector2i(2,1)}}
	# Share only code, even across separate builds of the same profile.
	var variants := []
	for shadow in [false,true]:
		art.value.shadows = shadow
		for filter in ["nearest","linear-mipmap"]:
			var pair := []
			for copy in 2:
				var batch := boards.build({"plant":{"profile":"tree","anchor":Vector3.ZERO,"visible":true}},boards._profiles,false,{"filter":filter})
				if not batch.ok: return false
				pair.append(batch.batches.tree.node.multimesh.mesh.material)
				batch.root.free()
			if pair[0]==pair[1] or pair[0].shader!=pair[1].shader or variants.has(pair[0].shader): return false
			if pair[0].get_shader_parameter("frames")==pair[1].get_shader_parameter("frames"): return false
			variants.append(pair[0].shader)
	art.value.shadows = false
	boards._profiles.tree.lit = true
	var instances := {"plant":{"profile":"tree","anchor":Vector3(0,0,-4),"visible":true}}
	var overlap := display.decorate(Cell.new(),Vector3(0,0,-3),{"combined":QuadMesh.new(),"trees":{12:tinted.mesh}})
	view.add_child(overlap)
	overlap.hide()
	for filter in ["nearest","linear-mipmap"]:
		var built := boards.build(instances,boards._profiles,false,{"filter":filter})
		if not built.ok or not built.batches.has("tree"): return false
		var material: ShaderMaterial = built.batches.tree.node.multimesh.mesh.material
		if variants.has(material.shader): return false
		if material.render_priority!=Material.RENDER_PRIORITY_MIN or material.shader.code.contains("discard"): return false
		boards.add_child(built.root)
		boards.elapsed = 0.0
		boards._publish(built,false)
		await _sample("batch "+filter,Color.BLUE,Color.GREEN)
		camera.environment.ambient_light_energy = 0
		await _sample("dark batch "+filter,Color.BLUE,Color.BLACK)
		camera.environment.ambient_light_energy = 1
		plane.position.z = -2
		await _sample("transparent foreground "+filter,Color.BLUE,Color.BLUE)
		plane.position.z = -6
		boards.elapsed = 0.25
		boards.render(Vector3.ZERO,Basis.IDENTITY)
		await _sample("frame change "+filter,Color.YELLOW,Color.YELLOW)
		overlap.show()
		await _sample("plant before batch "+filter,Color.YELLOW,Color(0,0.5,0))
		overlap.position.z = -2
		await _sample("plant behind batch "+filter,Color.YELLOW,Color.YELLOW)
		overlap.position.z = 0
		overlap.hide()
		boards.set_culled("plant",true)
		boards.render(Vector3.ZERO,Basis.IDENTITY)
		await _sample("culled "+filter,Color.BLUE,Color.BLUE)
	overlap.free()
	# A shadow request needs the opaque material. Independent cutouts and
	# sorted blends must stay on Sprite3D even after prior batched draws.
	for mode in ["shadow","independent","blend"]:
		art.value.shadows = mode=="shadow"
		art.value.independent = mode=="independent"
		art.value.alpha = "blend" if mode=="blend" else "cutout"
		var built := boards.build(instances,boards._profiles,false,{"filter":"nearest"})
		if not built.ok: return false
		boards.add_child(built.root)
		boards.elapsed = 0.0
		boards._publish(built,false)
		var instance: Dictionary = built.instances.plant
		if mode=="shadow":
			if instance.path!="batch" or instance.batch.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_ON: return false
			var material: ShaderMaterial = instance.multi.mesh.material
			if material.render_priority!=0 or not material.shader.code.contains("discard"): return false
		else:
			if instance.path!="independent": return false
			var cut := SpriteBase3D.ALPHA_CUT_DISABLED if mode=="blend" else SpriteBase3D.ALPHA_CUT_DISCARD
			if instance.sprite.alpha_cut!=cut: return false
		if mode=="blend": await _sample("independent blend",cyan,cyan)
		else: await _sample(mode+" cutout",Color.BLUE,Color.GREEN)
		camera.environment.ambient_light_energy = 0
		if mode=="blend": await _sample("dark independent blend",dim,dim)
		else: await _sample("dark "+mode,Color.BLUE,Color.BLACK)
		camera.environment.ambient_light_energy = 1
	# Same art outside the exterior nature binding stays unlit.
	camera.environment.ambient_light_energy = 0
	boards._profiles.tree.erase("lit")
	art.value.alpha = "cutout"
	var decoration := boards.build(instances,boards._profiles,false,{"filter":"nearest"})
	if not decoration.ok: return false
	boards.add_child(decoration.root)
	boards._publish(decoration,false)
	await _sample("unrelated decoration",Color.BLUE,Color.GREEN)
	boards.free()
	return true
