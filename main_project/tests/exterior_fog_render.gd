extends SceneTree
## Same two-tone landmark and exposure in every draw. Measure the difference
## in linear light so the additive fog color cancels out of the contrast.
const Lighting = preload("res://scripts/av/exterior_lighting.gd")
var failed := false
var view: SubViewport
var lighting: Node
var landmark: Node3D

class Registry extends RefCounted:
	var provider := "@shipped/av"
	func query(_domain, _path, _id) -> Dictionary:
		var document: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/av/woodland_scenery.json"))
		for row in document.entries:
			if row.id==_id: return {"ok":true,"record":{"value":row.value,"fields":{"mist":{"provider":provider}}}}
		return {"ok":false}

func _initialize() -> void:
	run.call_deferred()

func _read() -> Array:
	for i in 3: await RenderingServer.frame_post_draw
	var image := view.get_texture().get_image()
	var black := image.get_pixel(60,64).srgb_to_linear()
	var white := image.get_pixel(68,64).srgb_to_linear()
	return [white.r-black.r,black,image.get_pixel(64,8)]

func run() -> void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	view = SubViewport.new()
	view.own_world_3d = true
	view.size = Vector2i(128,128)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	lighting = Lighting.new()
	if not lighting.prepare(Registry.new(),true).ok:
		lighting.free()
		view.free()
		quit(1)
		return
	view.add_child(lighting)
	var camera := Camera3D.new()
	camera.set_perspective(60,0.05,820)
	view.add_child(camera)
	landmark = Node3D.new()
	view.add_child(landmark)
	for side in [-1,1]:
		var panel := MeshInstance3D.new()
		panel.mesh = QuadMesh.new()
		panel.mesh.size = Vector2(32,32)
		panel.position.x = side*16
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color.BLACK if side<0 else Color.WHITE
		panel.material_override = mat
		landmark.add_child(panel)
	var state := {"minute":720,"hours":[6,18],"weather":"Sunny"}
	var env: Environment = lighting._environment
	var densities := {"Sunny":0.0005,"Cloudy":0.0005,"Overcast":0.0008,"Rain":0.003,"Thunder":0.003,"Snow":0.003,"Fog":0.05}
	for sky in densities:
		state.weather = sky
		lighting.apply(state,true)
		var density: float = densities[sky]
		print(sky," ",env.fog_density," color ",env.fog_light_color," sky ",env.fog_sky_affect," scatter ",env.fog_sun_scatter," aerial ",env.fog_aerial_perspective)
		if not is_equal_approx(env.fog_density,density): _fail("density")
		for metres in [50,200,400]:
			landmark.position.z = -metres
			env.fog_enabled = false
			var clear := await _read()
			env.fog_enabled = true
			var actual := await _read()
			var contrast: float = actual[0]/clear[0]
			print(metres,"m ",contrast," expected ",exp(-metres*density)," black ",actual[1]," sky ",actual[2])
			if clear[0]<0.98 or absf(contrast-exp(-metres*density))>0.016: _fail("contrast")
			var expected := env.fog_light_color.srgb_to_linear()*(1.0-exp(-metres*density))
			var error: Color = actual[1]-expected
			if Vector3(error.r,error.g,error.b).length()>0.016: _fail("fog color")
			if sky=="Fog" and absf(actual[2].r-0.5)>0.02: _fail("heavy sky")
			if sky!="Fog" and actual[2]!=clear[2]: _fail("clear sky")
	_transitions(camera,env)
	view.free()
	_authored_mist()
	quit(1 if failed else 0)

func _authored_mist() -> void:
	# An explicit patch can equal the original shipped value. Only the
	# provider changes. It must retain the authored multipliers.
	var registry := Registry.new()
	registry.provider = "@loose"
	var authored := Lighting.new()
	if not authored.prepare(registry,true).ok:
		_fail("authored daylight")
	else:
		authored.apply({"minute":720,"hours":[6,18],"weather":"Overcast"},true)
		if not is_equal_approx(authored._environment.fog_density,0.009): _fail("authored 0.006 mist")
	authored.free()

func _transitions(camera: Camera3D, env: Environment) -> void:
	var state := {"minute":720,"hours":[6,18],"weather":"Sunny","atmosphere":{"blend":1.0}}
	lighting.apply(state,true)
	var fog := state.merged({"weather":"Fog"},true)
	lighting.apply(fog,false)
	lighting._fog_blend.custom_step(0.4)
	lighting._channels.fog_sky_affect.tween.custom_step(0.4)
	var density := env.fog_density
	var sky := env.fog_sky_affect
	lighting.apply(state,false)
	if not (density>0.001 and density<0.05 and sky>0 and sky<1 and env.fog_density==density and env.fog_sky_affect==sky): _fail("interrupt")
	var blend: Tween = lighting._fog_blend
	lighting.apply(state.merged({"minute":721},true),false)
	if lighting._fog_blend!=blend: _fail("same target")
	var depth := state.merged({"atmosphere":{"fog_range":[5,60],"blend":0}},true)
	lighting.apply(depth,false)
	if env.fog_mode!=Environment.FOG_MODE_DEPTH or env.fog_density!=1 or env.fog_sky_affect!=0: _fail("snap depth")
	lighting.apply(fog,false)
	lighting._fog_blend.custom_step(0.25)
	if env.fog_mode!=Environment.FOG_MODE_DEPTH or not is_equal_approx(env.fog_density,0.5): _fail("outgoing depth")
	lighting._fog_blend.custom_step(0.35)
	print("incoming ",env.fog_mode," ",env.fog_density," ",lighting._fog_blend.get_total_elapsed_time())
	if env.fog_mode!=Environment.FOG_MODE_EXPONENTIAL or not is_equal_approx(env.fog_density,0.01): _fail("incoming exponential")
	lighting.apply(fog,true)
	if lighting._fog_blend!=null or not lighting._channels.is_empty() or env.fog_sky_affect!=1: _fail("covered snap")
	lighting.apply(state.merged({"atmosphere":{"fog_range":[5,60],"blend":1}},true),false)
	lighting._fog_blend.custom_step(0.6)
	print("incoming depth ",env.fog_density)
	if env.fog_mode!=Environment.FOG_MODE_DEPTH or not is_equal_approx(env.fog_density,0.2): _fail("incoming depth")
	lighting.apply(fog,true)
	var water := preload("res://scripts/av/immersion.gd").new()
	water._camera = camera
	water._base = env
	water._blend = 0.5
	water._compose()
	if camera.environment.fog_sky_affect!=1: _fail("immersed")
	lighting.apply(depth,true)
	water._compose()
	if camera.environment.fog_sky_affect!=0.5: _fail("surfacing")
	water._process(1.0)
	if camera.environment!=null or env.fog_mode!=Environment.FOG_MODE_DEPTH: _fail("released")
	water.free()
	print("interrupted, covered, depth and surface checks complete, failure ",failed)

func _fail(label: String) -> void:
	failed = true
	push_error(label)
