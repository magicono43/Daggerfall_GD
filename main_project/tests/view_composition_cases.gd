extends "res://tests/world_presentation_cases.gd"
const ViewGeometry = preload("res://scripts/av/view_geometry.gd")
const ViewData = preload("res://scripts/data/view_profiles.gd")
var _review_root: Node3D

func setup_view_inputs(controller: RefCounted) -> void:
	var entries: Array = []
	var stock: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/av/view.json"))
	for pair in [["retro-320","mod-resolution"],["classic-frame","mod-framing"],["review-colors","mod-palette"],["depth-of-field","mod-depth"],["bloom","mod-bloom"],["stock","mod-preset"]]:
		for entry in stock.entries:
			if entry.id != pair[0]: continue
			var value: Dictionary = entry.value.duplicate(true)
			value.label = "Mod "+value.label; value.provenance = {"source":"Controlled loose view contribution"}
			if pair[1] == "mod-resolution": value.width = 400; value.height = 240
			if pair[1] == "mod-framing": value.aspect = 2.0
			if pair[1] == "mod-palette": value.colors = [[0.1,0.2,0.3],[0.8,0.6,0.2],[0.9,0.85,0.8],[0.05,0.05,0.05]]
			if pair[1] == "mod-bloom": value.requires = ["mod-depth"]
			if pair[1] == "mod-preset": value.effects[0] = "mod-depth"; value.effects[2] = "mod-bloom"; value.focus_metres = 5
			entries.append({"id":pair[1],"value":value})
	write(controller.mods.root.path_join("Overrides/view-extra.json"),JSON.stringify({"domain":ViewData.DOMAIN,"path":"catalog","operation":"add","entries":entries}))
	write(controller.mods.root.path_join("Overrides/view-tie.json"),JSON.stringify({"domain":ViewData.DOMAIN,"path":"catalog","operation":"add","entries":[{"id":"tie-palette","value":{"schema":ViewData.VERSION,"kind":"palette","label":"Deterministic tie fixture","colors":[[0,0,0],[34.0/255,0,0]],"metric":"srgb-squared","tie":"first","provenance":{"source":"Project-authored exact RGB8 lattice midpoint"}}}]}))
	var vitals: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/actors/vitals.json"))
	vitals.operation = "patch"
	vitals.entries[0].value.targets.health.label = "Health · a deliberately long localized vital status label"
	write(controller.mods.root.path_join("Overrides/view-vitals.json"),JSON.stringify(vitals))
	var alpha_image := Image.create(8,8,false,Image.FORMAT_RGBA8); alpha_image.fill(Color(0.9,0.1,0.2,0.5))
	bytes(controller.mods.root.path_join("Overrides/media/view-alpha.png"),alpha_image.save_png_to_buffer())
	write(controller.mods.root.path_join("Overrides/view-alpha-media.json"),envelope([{"id":"view-alpha","value":{"schema":"media-declarations-v1","kind":"export","type":"image","file":"media/view-alpha.png","profile":"png-v1"}}],"media.assets","exports"))
	var alpha_profile := profile(); alpha_profile.frames = [{"kind":"media","provider":"@loose","key":"view-alpha"}]; alpha_profile.durations = [1.0]; alpha_profile.static_frame = 0; alpha_profile.alpha = "blend"; alpha_profile.size = [0.6,0.6]
	write(controller.mods.root.path_join("Overrides/view-alpha-world.json"),envelope([{"id":"view-alpha","value":alpha_profile}]))

func result(fixture: Dictionary) -> Dictionary:
	return super.result(fixture).merged({"fixture":"view-composition-v1"},true)

func run(shell: Control, fixture: Dictionary) -> Dictionary:
	host = shell; sandbox = fixture.sandbox
	var controller: RefCounted = shell.controller
	if fixture.get("relaunch",false):
		check("fresh process enters menu",true,controller.menu_entered)
		var recovered: Node = controller.providers.view_composition
		check("fresh process rebuilds view",true,recovered.recover_saved().ok)
		check("fresh process retains world preference","retro-640",recovered.configuration.resolution)
		check("fresh process applies target",Vector2i(640,400),recovered.world.size)
		check("fresh process retains HUD preference",true,recovered.configuration.hud_pixelated)
		check("fresh process retains color choice","posterization",recovered.configuration.color)
		check("fresh process retains explicit graphics parameters",6,int(recovered.configuration.parameters.get("levels",0)))
		return result(fixture)
	setup_inputs(controller)
	setup_view_inputs(controller)
	DirAccess.remove_absolute(controller.mods.root.path_join("Overrides/invalid-selected.json"))
	var started := Time.get_ticks_usec()
	controller.select_folder(fixture.classic_source)
	observations.publication = controller.continue_to_menu("run")
	observations.definitions = controller.providers.definitions.projection() if not controller.menu_entered else {}
	observations.full_composition_preparation_usec = Time.get_ticks_usec()-started
	observations.full_composition_registry_timings = controller.providers.definitions.timings.duplicate(true)
	observations.published_records = 0
	for resource in controller.providers.definitions._active.get("resources",{}).values(): observations.published_records += resource.records.size()
	check("complete current adapter composition publishes",true,controller.menu_entered)
	if not controller.menu_entered: return result(fixture)
	var view: Node = controller.providers.view_composition
	check("fresh world defaults Off","off",view.configuration.resolution)
	check("fresh color defaults Off","off",view.configuration.color)
	check("fresh optional effects Off",false,view.configuration.bloom or view.configuration.motion_blur or view.configuration.depth_of_field or view.configuration.dithering or view.configuration.vignette)
	check("saved view rebuild succeeds",true,view.recover_saved().ok)
	check("world target exists",true,view.world != null)
	for pair in [["resolution","mod-resolution"],["framing","mod-framing"],["palette","mod-palette"],["preset","mod-preset"]]:
		check("mod choice applies "+pair[0],true,view.select(pair[0],pair[1]).ok)
	check("mod raster reaches actual target",Vector2i(400,240),view.world.size)
	check("mod framing reaches actual geometry",Vector2i(400,200),view.geometry.corrected)
	view.select("color","palette")
	check("mod palette reaches actual color consumer",true,view.color_material.get_shader_parameter("palette_lut") == view.palette_texture("mod-palette").texture)
	view.select("color","off")
	view.select("bloom",true)
	check("missing required effect output bypasses dependent",false,view.effective_effects.has("bloom"))
	view.select("depth_of_field",true)
	check("enabled required output admits dependent",true,view.effective_effects.has("bloom"))
	view.select("bloom",false); view.select("depth_of_field",false)
	view.select("preset","stock"); view.select("framing","classic-frame")
	for resolution in ["retro-320","retro-640"]:
		check(resolution+" applies",true,view.select("resolution",resolution).ok)
		check(resolution+" actual target",Vector2i(320,200) if resolution == "retro-320" else Vector2i(640,400),view.world.size)
		check(resolution+" actual camera owns target",true,shell.session_shell.view_camera.get_viewport() == view.world)
		check(resolution+" root visual consumers resolve actual camera",true,preload("res://scripts/av/view_camera.gd").resolve(shell.get_viewport()) == shell.session_shell.view_camera)
		check(resolution+" first-person layer follows composed world",true,shell.session_shell.first_person_visuals.get_viewport() == view.processed)
		check(resolution+" center maps to actual source",Vector2(view.world.size)*0.5,view.world_point(view.world_center()).point)
		check(resolution+" actual resolved camera center",true,view.camera.project_ray_normal(view.world_point(view.world_center()).point).is_equal_approx(-view.camera.global_basis.z))
		check(resolution+" unused space rejected",false,view.world_point(view.geometry.frame.position-Vector2.ONE).ok)
	check("integer mode applies",true,view.select("integer",true).ok)
	var tiny := ViewGeometry.prepare(Rect2(0,0,100,80),Vector2i(320,200),4.0/3.0,true,0)
	check("undersized uses diagnosed fit",true,tiny.effective_scaling.begins_with("fit ("))
	check("corrected stock raster",Vector2i(320,240),tiny.corrected)
	var prior: Dictionary = view.configuration.duplicate(true)
	view.faults.allocation = true
	check("allocation failure rejects",false,view.select("resolution","retro-320").ok)
	check("allocation failure retains committed view",prior,view.configuration)
	view.faults.clear()
	var old: Dictionary = view.prepare(view.configuration,view.geometry.display)
	var next: Dictionary = view.prepare(view.configuration,view.geometry.display)
	check("superseded candidate rejected",false,view.commit(old).ok)
	check("latest candidate publishes",true,view.commit(next).ok)
	controller.storage.adapter.faults.settings_publish = true
	var unsaved: Dictionary = view.select("framing","square-frame")
	check("failed persistence retains application","accepted",unsaved.application)
	check("failed persistence reported",false,unsaved.ok)
	check("accepted framing independently applied","square-frame",view.configuration.framing)
	controller.storage.adapter.faults.clear()
	check("settings retry saves",true,controller.settings.save_accepted().ok)
	var saved_effective: Dictionary = controller.settings.effective.duplicate(true)
	controller.settings.effective["view/palette"] = "removed-mod-palette"; controller.settings.effective["view/color"] = "palette"
	check("removed saved palette recovers",true,view.recover_saved().ok)
	check("removed palette turns color Off","off",view.configuration.color)
	controller.settings.effective = saved_effective
	view.recover_saved()
	view.faults.bloom = true
	view.select("bloom",true)
	check("failed optional effect has effective bypass",false,view.effective_effects.has("bloom"))
	check("failed optional effect preserves requested preference",true,view.configuration.bloom)
	view.faults.clear(); view.select("bloom",false)
	var palette: Dictionary = view.palette_texture("review-colors")
	check("validated palette builds",true,palette.ok)
	if palette.ok:
		var member := true
		for y in 16:
			for x in 256:
				var color: Color = palette.image.get_pixel(x,y)
				member = member and [color.r,color.g,color.b] in palette.colors
		check("every palette LUT output is an entry",true,member)
	check("stock art palette independent capability",true,controller.providers.classic.presentation_palette().ok)
	var tie: Dictionary = view.palette_texture("tie-palette")
	check("palette metric midpoint uses first-entry tie",Color.BLACK,tie.image.get_pixel(1,0))
	check("palette nearest metric chooses closer entry",tie.colors[1][0],tie.image.get_pixel(3,0).r)
	started = Time.get_ticks_usec()
	check("stock art LUT prepares independently",true,view.palette_texture("classic-art").ok)
	observations.stock_art_lut_prepare_usec = Time.get_ticks_usec()-started
	view.faults.palette_allocation = true
	check("optional palette failure retains usable configuration",true,view.select("color","palette").ok)
	check("failed palette has effective color Off",false,view.effective_effects.has("quantization"))
	view.faults.clear(); view.select("color","off")
	var data := ViewData.new()
	var declaration: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/av/view.json"))
	for entry in declaration.entries: check("stock view definition validates "+entry.id,"",data.validate_record(entry.id,entry.value))
	var bad: Dictionary = declaration.entries[0].value.duplicate(true); bad.width = 0
	check("invalid dimensions rejected",false,data.validate_record("bad",bad).is_empty())
	for entry in declaration.entries:
		if entry.value.kind == "palette" and entry.value.has("colors"):
			bad = entry.value.duplicate(true); bad.colors = []
			check("empty mod palette rejected",false,data.validate_record("bad",bad).is_empty()); break
	for entry in declaration.entries:
		if entry.value.kind == "effect":
			bad = entry.value.duplicate(true); bad.inputs.append("unsupported-input")
			check("unsupported required render input rejected",false,data.validate_record("bad",bad).is_empty()); break
	var records := {}
	for entry in declaration.entries: records[entry.id] = {"value":entry.value,"identity":{},"winner":{"provider":"fixture","token":"fixture"}}
	records["depth-of-field"].value.after = ["quantization"]
	check("cyclic or backward effect ordering rejected",false,data.validate_references({ViewData.DOMAIN+":catalog":{"records":records}}).is_empty())
	var control: RefCounted = shell.session_shell
	control.render_settings({"data":{}})
	var selector: OptionButton = shell.panel.find_child("ViewColor",true,false)
	check("actual stock color control exists",true,selector != null)
	if selector != null:
		selector.item_selected.emit(1)
		check("stock control reaches live owner","posterization",view.configuration.color)
	var parameter_panel := VBoxContainer.new(); shell.add_child(parameter_panel)
	view.render_settings(parameter_panel,func(_text: String): pass)
	var levels: SpinBox = parameter_panel.find_child("ViewParameterLevels",true,false)
	check("actual stock parameter handler exists",true,levels != null)
	if levels != null:
		levels.value_changed.emit(6)
		check("stock parameter reaches color consumer",6.0,float(view.color_material.get_shader_parameter("levels")))
		check("stock parameter reaches preference owner",6,int(controller.settings.effective["view/parameters"].levels))
	check("invalid parameter rejected",false,view.select("parameters",{"levels":1}).ok)
	view.select("parameters",{})
	parameter_panel.queue_free()
	var prior_color: String = view.configuration.color
	var covered: Dictionary = control.windows.open("prompt","",{})
	if selector != null: selector.item_selected.emit(2)
	check("covered stock control callback cannot apply",prior_color,view.configuration.color)
	control.windows.close(covered.id)
	var resolution_selector: OptionButton = shell.panel.find_child("ViewResolution",true,false)
	check("stock controls enumerate mod resolution",true,resolution_selector != null and resolution_selector.item_count == 4)
	check("HUD pixelation applies",true,view.select("hud_pixelated",true).ok)
	check("HUD actual sampled viewport exists",true,control.vitals_view._hud_viewport != null)
	check("details retain display viewport",true,control.vitals_view._details_scroll.get_viewport() == shell.get_viewport())
	check("dock applies",true,view.select("hud_layout","docked").ok)
	check("dock reserves world space",true,view.geometry.available.size.y < view.geometry.display.size.y)
	check("dock region rejects world action",false,view.world_point(view.geometry.hud.get_center()).ok)
	if DisplayServer.get_name() != "headless": await rendered_view(shell,fixture,view)
	await hud_checks(shell,fixture,view)
	view.select_parameter("levels",6)
	if is_instance_valid(_review_root): _review_root.queue_free()
	return result(fixture)

func hud_checks(shell: Control, fixture: Dictionary, view: Node) -> void:
	var control: RefCounted = shell.session_shell
	control.synchronize_startup()
	var core: RefCounted = control.core
	var provider := preload("res://tests/controlled_actor_entry.gd").new()
	core.provider = provider
	check("controlled HUD entry admits real CHAR baseline","pending",core.request({"id":"view-hud","mode":"new","origin":"","selection":{}}).kind)
	var actor: Dictionary = preload("res://tests/actor_state_cases.gd").new().captured("view-player")
	actor.skills.erase("added-skill")
	var clock := {"provider":"controlled-clock-v1","unit":"game-millisecond","instant":0}
	var scope: String = core.snapshot().session
	check("HUD actor constructs through real owner",true,core.actors.fresh(scope,core.ticket(),actor,clock,[]).ok)
	var effects := preload("res://tests/controlled_disclosed_effects.gd").new()
	for index in 12:
		effects.groups.append({"id":"view-effect-"+str(index),"label":"A deliberately long localized effect group "+str(index),"icon":"","compact":true,"components":[{"id":"component","label":"A deliberately long accessible component description","lifetime":"Controlled duration; no MAGIC execution claimed","effective":true,"suppressed":false,"warning":index == 0}]})
	var services: Array = [core.actors.service_binding(scope),effects.binding()]
	core.complete_baseline(core.ticket(),{"ok":true,"services":services})
	core.complete_readiness(core.ticket(),{"ok":true,"services":services})
	check("controlled HUD context ready",true,core.snapshot().ready)
	var hold: int = core.gates.acquire("view-hud-fixture",scope,["simulation"])
	check("actual HUD binds real actor projection",true,control.vitals_view.bind(scope,"view-player"))
	var hud: Control = control.vitals_view
	var guard: Callable = control.action_input.pointer_guard
	var temporary := preload("res://scripts/input/view_cursor.gd").new(control.action_input,shell.get_viewport(),control.view_camera)
	temporary.dispose()
	check("temporary view cannot retire active pointer guard",guard,control.action_input.pointer_guard)
	var original_actor: Dictionary = core.actors.projection(scope,"view-player")
	for index in 3: await shell.get_tree().process_frame
	check("long HUD label remains available",true,hud._labels.health.tooltip_text.contains("deliberately long"))
	check("effect labels disclose through actual HUD projection",12,hud.projection().order.size())
	hud._status.grab_focus()
	view.select("hud_pixelated",false)
	check("focus survives unsampling",true,hud._status.has_focus())
	view.select("hud_pixelated",true)
	check("focus survives sampling",true,hud._status.has_focus())
	check("display changes do not activate details",true,hud._details_window.is_empty())
	hud._status.pressed.emit()
	check("real details control opens display layer",true,not hud._details_window.is_empty() and hud._details_scroll.get_viewport() == shell.get_viewport())
	var details: String = hud._details_window
	view.select("ui_scale",1.25)
	view.select("framing","classic-frame")
	check("display changes retain active details window",details,hud._details_window)
	hud.close_details()
	check("covered HUD cannot activate",true,control.windows.open("settings",scope,{}).kind == "applied")
	hud.refresh()
	check("covered sampled HUD disables control",true,hud._status.disabled)
	control.windows.close(control.windows.top().id)
	hud.refresh()
	view.select("ui_scale",1.0)
	view.select("hud_layout","overlay")
	for index in 3: await shell.get_tree().process_frame
	var activations := [0]
	hud._status.pressed.connect(func(): activations[0] += 1)
	control.focus_changed(false)
	check("focus loss gates world input",false,core.gates.gameplay_input())
	control.focus_changed(true)
	check("controlled focus return restores world input",true,core.gates.gameplay_input())
	check("intentional gameplay cursor enables HUD pointing",true,control.view.toggle())
	for index in 2: await shell.get_tree().process_frame
	# Controlled entry has no native reveal authority. Hide its fixture-only
	# placeholder shell while exercising the actual gameplay HUD surface.
	shell.panel.get_parent().get_parent().hide()
	var logical: Vector2 = hud._status.get_global_rect().get_center()
	var display: Rect2 = hud._hud_container.get_global_rect()
	var point: Vector2 = display.position+logical/Vector2(hud._hud_viewport.size_2d_override)*display.size
	var motion := InputEventMouseMotion.new(); motion.position = point; motion.global_position = point
	shell.get_viewport().push_input(motion,true)
	observations.hud_point = {"display_point":point,"logical_point":logical,"display_rect":display,"logical_size":hud._hud_viewport.size_2d_override,"sampled_size":hud._hud_viewport.size,"status_rect":hud._status.get_global_rect(),"status_disabled":hud._status.disabled,"mouse_mode":Input.mouse_mode}
	for down in [true,false]:
		var mouse := InputEventMouseButton.new(); mouse.button_index = MOUSE_BUTTON_LEFT; mouse.pressed = down; mouse.position = point; mouse.global_position = point
		shell.get_viewport().push_input(mouse,true)
	await shell.get_tree().process_frame
	check("display pointer reaches sampled HUD control once",1,activations[0])
	check("sampled pointer opens real details",true,not hud._details_window.is_empty())
	if DisplayServer.get_name() != "headless":
		for index in 2: await shell.get_tree().process_frame
		await RenderingServer.frame_post_draw
		shell.get_viewport().get_texture().get_image().save_png(str(fixture.sandbox).path_join("view-hud-details.png"))
	hud.close_details()
	for index in 2: await shell.get_tree().process_frame
	hud._status.grab_focus()
	for down in [true,false]:
		var key := InputEventKey.new(); key.keycode = KEY_ENTER; key.physical_keycode = KEY_ENTER; key.pressed = down
		shell.get_viewport().push_input(key,true)
	await shell.get_tree().process_frame
	check("keyboard reaches sampled HUD control once",2,activations[0])
	check("sampled keyboard opens actual details",true,not hud._details_window.is_empty())
	hud.close_details()
	for index in 2: await shell.get_tree().process_frame
	var edges: Array = []
	var outside: Vector2 = view.geometry.frame.position-Vector2.ONE
	var mouse_down := InputEventMouseButton.new(); mouse_down.button_index = MOUSE_BUTTON_RIGHT; mouse_down.pressed = true; mouse_down.position = outside
	control.action_input.observe(mouse_down); control.action_input.accept(mouse_down)
	view.select("framing","square-frame")
	mouse_down.position = view.world_center()
	control.action_input.observe(mouse_down); control.action_input.accept(mouse_down)
	control.action_input.deliver(func(edge: Dictionary): edges.append(edge); return true)
	check("bar press and display changes admit no world action",0,edges.size())
	var mouse_up := mouse_down.duplicate(); mouse_up.pressed = false
	control.action_input.observe(mouse_up); control.action_input.accept(mouse_up)
	control.action_input.observe(mouse_down); control.action_input.accept(mouse_down)
	control.action_input.observe(mouse_up); control.action_input.accept(mouse_up)
	control.action_input.deliver(func(edge: Dictionary): edges.append(edge); return true)
	check("fresh valid world press retains started and released edges",2,edges.size())
	var original_size: Vector2i = shell.get_window().size
	view.select("resolution","off")
	shell.get_window().size = Vector2i(800,600)
	for index in 2: await shell.get_tree().process_frame
	check("resize publishes same geometry to pointer",Vector2(view.world.size)*0.5,view.world_point(view.world_center()).point)
	check("Off uses physical display pixels",shell.get_window().size,view.world.size)
	var retained: SubViewport = view.world
	view.faults.allocation = true
	shell.get_window().size = Vector2i(640,480)
	for index in 2: await shell.get_tree().process_frame
	view.world_center()
	observations.resize = {"window":shell.get_window().size,"viewport":shell.get_viewport().get_visible_rect(),"effective":view.geometry.effective_scaling}
	check("failed resize retains usable target",true,view.world == retained)
	check("failed resize still fits and updates input",true,view.geometry.display.encloses(view.geometry.frame))
	check("failed resize diagnosed",true,view.geometry.effective_scaling.begins_with("retained target"))
	check("small-window text keeps minimum physical size",true,shell.theme.default_font_size*shell.get_viewport().get_stretch_transform().get_scale().y >= 12.0)
	view.faults.clear()
	shell.get_window().size = original_size
	for index in 2: await shell.get_tree().process_frame
	view.select("resolution","retro-640")
	if DisplayServer.get_name() != "headless":
		shell.panel.get_parent().get_parent().hide()
		await RenderingServer.frame_post_draw
		shell.get_viewport().get_texture().get_image().save_png(str(fixture.sandbox).path_join("view-hud.png"))
	check("stale native presentation packet rejected",false,control.prepare_native_presentation(self,{}).ok)
	check("graphics changes preserve authoritative actor",original_actor,core.actors.projection(scope,"view-player"))
	core.gates.release(hold,"view-hud-fixture")

func rendered_view(shell: Control, fixture: Dictionary, view: Node) -> void:
	var root := Node3D.new(); shell.add_child(root)
	_review_root = root
	var environment := WorldEnvironment.new(); environment.environment = Environment.new(); environment.environment.background_mode = Environment.BG_COLOR; environment.environment.background_color = Color(0.23,0.43,0.63); root.add_child(environment)
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; environment.environment.ambient_light_color = Color.WHITE; environment.environment.ambient_light_energy = 1
	var box := MeshInstance3D.new(); box.mesh = BoxMesh.new(); box.position = Vector3(0,0,-2)
	var material := StandardMaterial3D.new(); material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; material.albedo_color = Color(0.95,0.75,0.39)
	box.material_override = material; root.add_child(box)
	materials = shell.controller.providers.world_materials; materials.media = shell.controller.providers.media
	var decoded: Dictionary = shell.controller.providers.media.export_resource("@loose","model","model")
	var model: Dictionary = Geometry.model(decoded,{}, {},materials)
	check("accepted asymmetric model reaches view",true,model.ok)
	if model.ok: root.add_child(model.node); model.node.position = Vector3(-1.5,-0.6,-3)-model.bounds.get_center()
	var billboards := Billboards.new(); billboards.resources = materials; root.add_child(billboards); billboards.set_process(false); billboards.begin("view-raster")
	var prepared: Dictionary = billboards.prepare([{"id":"view-alpha","profile":"view-alpha","anchor":Vector3(1,0,-3)},{"id":"view-animation","profile":"animal","anchor":Vector3(-1,0.4,-3)}],billboards.token())
	check("validated transparent scenery prepares",true,prepared.ok)
	if prepared.ok: billboards.commit(prepared.token); billboards.advance(0); billboards.render(Vector3.ZERO,Basis.IDENTITY)
	view.camera.position = Vector3(0.2,0,0)
	billboards._process(0)
	check("placed decorative consumer follows actual display camera",true,billboards._camera.is_equal_approx(billboards.to_local(view.camera.global_position)))
	view.camera.position = Vector3.ZERO; view.camera.rotation = Vector3.ZERO
	view.select("color","off")
	var base: Image = await capture_view(shell,view)
	if model.ok:
		var points: PackedVector3Array = model.points
		var red := base.get_pixelv(Vector2i(view.camera.unproject_position(model.node.global_transform*(points[0]*0.5+points[1]*0.25+points[2]*0.25))))
		var blue := base.get_pixelv(Vector2i(view.camera.unproject_position(model.node.global_transform*(points[0]*0.1+points[1]*0.7+points[2]*0.2))))
		check("composed model preserves red UV corner",true,red.r > red.g+0.2 and red.r > red.b+0.2)
		check("composed model preserves blue UV corner",true,blue.b > blue.r+0.2 and blue.b > blue.g+0.2)
	base.save_png(str(fixture.sandbox).path_join("view-source.png"))
	view.select("resolution","mod-resolution"); view.select("framing","mod-framing"); view.select("palette","mod-palette"); view.select("preset","mod-preset")
	view.select("color","palette"); view.select("depth_of_field",true); view.select("bloom",true)
	var mod_capture: Image = await capture_view(shell,view)
	check("mod raster renders through real target",Vector2i(400,240),mod_capture.get_size())
	check("mod midtone palette membership at stage output",true,palette_members(mod_capture,view.palette_texture("mod-palette").colors))
	check("mod effect preset reaches compositor",true,view.compute.status().ok and view.compute.status().frames > 0)
	mod_capture.save_png(str(fixture.sandbox).path_join("mod-preset.png"))
	view.select("depth_of_field",false); view.select("bloom",false); view.select("color","off"); view.select("resolution","retro-640"); view.select("framing","square-frame"); view.select("preset","stock")
	for key in ["bloom","depth_of_field","vignette","dithering"]:
		check("enable "+key,true,view.select(key,true).ok)
		var capture: Image = await capture_view(shell,view)
		check(key+" visibly processes world",true,capture.get_data() != base.get_data())
		capture.save_png(str(fixture.sandbox).path_join(key+".png"))
		view.select(key,false)
	check("motion enabled",true,view.select("motion_blur",true).ok)
	await capture_view(shell,view)
	view.camera.position.x = 0.15
	await shell.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var motion: Image = view.processed.get_texture().get_image()
	check("motion callback processes native vectors",true,view.compute.status().ok and view.compute.status().frames > 0)
	motion.save_png(str(fixture.sandbox).path_join("motion.png"))
	view.select("motion_blur",false)
	var still: Image = await capture_view(shell,view)
	check("motion blur visibly uses native vectors",true,motion.get_data() != still.get_data())
	view.select("motion_blur",true)
	await capture_view(shell,view)
	view.camera.position.x = 1.5; view.reset_temporal()
	await shell.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var cut: Image = view.processed.get_texture().get_image()
	view.select("motion_blur",false)
	var stable_cut: Image = await capture_view(shell,view)
	check("camera cut has no old-frame ghost",true,cut.get_data() == stable_cut.get_data())
	view.camera.position.x = 0
	for resolution in ["off","retro-320","retro-640"]:
		check("color vector resolution "+resolution,true,view.select("resolution",resolution).ok)
		for mode in ["posterization","palette"]:
			view.select("palette","review-colors"); view.select("color",mode)
			var capture: Image = await capture_view(shell,view)
			check(resolution+" "+mode+" nonempty",false,capture.is_empty())
			if mode == "palette":
				var members := true
				for y in range(0,capture.get_height(),7):
					for x in range(0,capture.get_width(),7):
						var c := capture.get_pixel(x,y)
						members = members and [roundf(c.r),roundf(c.g),roundf(c.b)] in view.palette_texture("review-colors").colors and absf(c.r-roundf(c.r))+absf(c.g-roundf(c.g))+absf(c.b-roundf(c.b)) < 0.02
				check(resolution+" palette stage membership",true,members)
			capture.save_png(str(fixture.sandbox).path_join(resolution+"-"+mode+".png"))
	view.select("sky",false)
	var excluded: Image = await capture_view(shell,view)
	var background: Image = view.sky.get_texture().get_image()
	check("sky exclusion preserves background color",true,excluded.get_pixel(0,0).is_equal_approx(background.get_pixel(0,0)))
	check("sky and actual view share pose",true,view.sky_camera.global_transform.is_equal_approx(view.camera.global_transform))
	excluded.save_png(str(fixture.sandbox).path_join("sky-excluded.png"))
	view.select("sky",true)
	view.faults["runtime-bloom"] = true
	view.select("bloom",true)
	await capture_view(shell,view)
	check("runtime optional failure attributed",true,"bloom" in view.compute.status().get("bypassed",[]))
	check("runtime failure preserves composed view",true,view.output.texture == view.processed.get_texture())
	view.faults.clear(); view.select("bloom",false)
	observations.compositor = view.compute.status()
	await measure_view(shell,view)
	view.select("color","posterization")

func capture_view(shell: Control, view: Node) -> Image:
	for index in 4: await shell.get_tree().process_frame
	await RenderingServer.frame_post_draw
	return view.processed.get_texture().get_image()

func palette_members(pixels: Image, colors: Array) -> bool:
	for y in range(0,pixels.get_height(),7):
		for x in range(0,pixels.get_width(),7):
			var c := pixels.get_pixel(x,y)
			var found := false
			for rgb in colors:
				if absf(c.r-rgb[0])+absf(c.g-rgb[1])+absf(c.b-rgb[2]) < 0.00001: found = true; break
			if not found: return false
	return true

func measure_view(shell: Control, view: Node) -> void:
	var measurements: Array = []
	var original: Dictionary = view.configuration.duplicate(true)
	for mode in ["retro-320","retro-640","off"]:
		var candidate: Dictionary = original.duplicate(true); candidate.resolution = mode; candidate.color = "off"; candidate.hud_layout = "overlay"
		var started := Time.get_ticks_usec()
		var applied: Dictionary = view.apply_configuration(candidate)
		var allocation_cpu := Time.get_ticks_usec()-started
		check("measured target applies "+mode,true,applied.ok)
		for target: SubViewport in [view.world,view.sky,view.processed]: RenderingServer.viewport_set_measure_render_time(target.get_viewport_rid(),true)
		for index in 6: await shell.get_tree().process_frame
		var cpu := 0.0; var gpu := 0.0
		for index in 8:
			await shell.get_tree().process_frame
			for target: SubViewport in [view.world,view.sky,view.processed]:
				cpu += RenderingServer.viewport_get_measured_render_time_cpu(target.get_viewport_rid())
				gpu += RenderingServer.viewport_get_measured_render_time_gpu(target.get_viewport_rid())
		measurements.append({"mode":mode,"source":[view.world.size.x,view.world.size.y],"allocation_publish_cpu_usec":allocation_cpu,"three_pass_cpu_ms_mean":cpu/8,"three_pass_gpu_ms_mean":gpu/8,"gpu_available":gpu > 0})
		candidate.color = "palette"; candidate.palette = "mod-palette"
		for effect in ["depth_of_field","motion_blur","bloom","vignette","dithering"]: candidate[effect] = true
		check("complete opt-in stack applies "+mode,true,view.apply_configuration(candidate).ok)
		for target: SubViewport in [view.world,view.sky,view.processed]: RenderingServer.viewport_set_measure_render_time(target.get_viewport_rid(),true)
		for index in 6: await shell.get_tree().process_frame
		cpu = 0; gpu = 0
		for index in 8:
			await shell.get_tree().process_frame
			for target: SubViewport in [view.world,view.sky,view.processed]:
				cpu += RenderingServer.viewport_get_measured_render_time_cpu(target.get_viewport_rid())
				gpu += RenderingServer.viewport_get_measured_render_time_gpu(target.get_viewport_rid())
		var pixels: Image = await capture_view(shell,view)
		check("all effects preserve final palette stage "+mode,true,palette_members(pixels,view.palette_texture("mod-palette").colors))
		measurements[-1].all_effects_cpu_ms_mean = cpu/8; measurements[-1].all_effects_gpu_ms_mean = gpu/8
	observations.target_measurements = measurements
	var generation: int = view._generation
	var started := Time.get_ticks_usec()
	for index in 10000: view.world_point(view.world_center())
	observations.pointer_queries_10000_usec = Time.get_ticks_usec()-started
	check("point queries reuse prepared geometry",generation,view._generation)
	view.apply_configuration(original)
