extends SceneTree
const Geometry = preload("res://scripts/av/view_geometry.gd")
const Profiles = preload("res://scripts/data/view_profiles.gd")
const Compute = preload("res://scripts/av/view_effect_compute.gd")
const Composition = preload("res://scripts/av/view_composition.gd")
const Provider = preload("res://scripts/startup/provider_boundary.gd")
const Shell = preload("res://scripts/session/session_shell.gd")
func _initialize() -> void:
	var geometry := Geometry.prepare(Rect2(0,0,1280,720),Vector2i(320,200),4.0/3.0,true,0)
	assert(geometry.ok and geometry.frame == Rect2(160,0,960,720))
	assert(Geometry.world_point(geometry,geometry.frame.get_center()).point == Vector2(160,100))
	print("view composition geometry probe passed")
	if DisplayServer.get_name() == "headless": hud_probe.call_deferred()
	else: render_probe.call_deferred()

func render_probe() -> void:
	var viewport := SubViewport.new(); viewport.size = Vector2i(64,64); viewport.transparent_bg = true; viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var environment := WorldEnvironment.new(); environment.environment = Environment.new(); environment.environment.background_mode = Environment.BG_COLOR; environment.environment.background_color = Color(0.25,0.5,0.75); viewport.add_child(environment)
	var camera := Camera3D.new(); viewport.add_child(camera); camera.current = true
	for index in 4: await process_frame
	await RenderingServer.frame_post_draw
	print("TRANSPARENT_WORLD_SKY ",viewport.get_texture().get_image().get_pixel(0,0))
	await hud_probe()

func hud_probe() -> void:
	var container := SubViewportContainer.new(); container.position = Vector2(20,200); container.size = Vector2(280,200); container.stretch = true; container.stretch_shrink = 2; root.add_child(container)
	var hud := SubViewport.new(); hud.disable_3d = true; hud.transparent_bg = true; container.add_child(hud); hud.size_2d_override = Vector2i(280,200); hud.size_2d_override_stretch = true
	var button := Button.new(); button.position = Vector2(10,10); button.size = Vector2(100,40); button.text = "HUD"; hud.add_child(button)
	var pressed := [0]; button.pressed.connect(func(): pressed[0] += 1)
	for index in 3: await process_frame
	var point := Vector2(80,230)
	var motion := InputEventMouseMotion.new(); motion.position = point; motion.global_position = point; root.push_input(motion,true)
	for down in [true,false]:
		var mouse := InputEventMouseButton.new(); mouse.position = point; mouse.global_position = point; mouse.button_index = 1; mouse.pressed = down; root.push_input(mouse,true)
	await process_frame
	print("HUD_INPUT ",pressed," override ",hud.size_2d_override," size ",hud.size," transform ",hud.get_canvas_transform()," button ",button.get_global_rect()," container ",container.get_global_rect())
	root.size = Vector2i(800,600)
	for index in 2: await process_frame
	print("PHYSICAL_SURFACE window ",root.size," texture ",root.get_texture().get_size()," canvas ",root.get_visible_rect()," stretch ",root.get_stretch_transform())
	quit()
