extends SceneTree
## Controlled pixels through the live atlas, sector and depth paths.
const Foliage = preload("res://scripts/av/terrain_foliage.gd")
var view: SubViewport
var failed := false

class Detail extends RefCounted:
	var count := 1
	var groups := [PackedVector4Array([Vector4.ZERO])]

func _initialize() -> void:
	run.call_deferred()

func _sample(label: String, left: Color, right: Color) -> void:
	for i in 3: await RenderingServer.frame_post_draw
	var image := view.get_texture().get_image()
	var actual := [image.get_pixel(32,64),image.get_pixel(96,64)]
	print(label," ",actual)
	for i in 2:
		var goal: Color = [left,right][i]
		var value: Color = actual[i]
		if Vector3(value.r,value.g,value.b).distance_to(Vector3(goal.r,goal.g,goal.b))>0.05:
			failed = true
			push_error(label+" unexpected pixel "+str(i))

func run() -> void:
	if DisplayServer.get_name()=="headless":
		quit(2)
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
	near.code = Foliage.SOURCE
	far.code = Foliage.DISTANT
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
	plane.hide()
	grove.position.z = -0.4
	await _sample("near rejection",Color.RED,Color.RED)
	grove.position.z = -200
	await _sample("near range inclusive",Color.RED,Color.GREEN)
	grove.position.z = -201
	# Forward+ blends linear light before the viewport's sRGB encoding.
	var blend := Color(0.5,0.5,0).linear_to_srgb()
	await _sample("far coverage",blend,blend)
	grove.position.z = -4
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
	view.free()
	quit(1 if failed else 0)
