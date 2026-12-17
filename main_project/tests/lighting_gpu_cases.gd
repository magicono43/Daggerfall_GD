extends RefCounted
## Compare the optional 24-light cap, all eligible lights, fitted depth
## culling alone and the installed shader in one frozen, real WorldTarget.
const Held = preload("res://tests/lighting_view_cases.gd")
const Gallery = preload("res://tests/lighting_range_cases.gd")
const Sampler = preload("res://tests/held_view_sampler.gd")
const Rig = preload("res://scripts/av/dungeon_lighting.gd")

static func _sample(t: RefCounted, label: String, rig: Rig, capped: Rig) -> void:
	var composition: Node = t.host.controller.providers.view_composition
	var world: SubViewport = composition.world
	var camera: Camera3D = composition.camera
	var materials: RefCounted = t.shell.dungeon_assembly.presentation
	var settings := Held._settings(composition)
	var report := {"settings":settings,"selected":rig._active.keys(),"capped":capped._active.keys(),
		"eligible":t.References.expected_ids(rig,t.shell.view.committed_eye,0).size(),"blocks":[]}
	t.observations[label] = report
	t.check(label+" held full pool",true,not rig.is_processing() and rig._active.size() == report.eligible and report.eligible > 24 and capped._active.size() == 24 and rig._active.has_all(capped._active.keys()) and materials._fixed_only and world.get_camera_3d() == camera)
	if not t.result().ok: return
	var images := {}
	var sequence := ["capped","full","depth","stock","stock","depth","full","capped"]
	sequence.append_array(["depth","stock","capped","full","full","capped","stock","depth"])
	for mode: String in sequence:
		camera.far = rig._original_far if mode == "full" else settings.far
		rig.visible = mode != "capped"
		capped.visible = not rig.visible
		var start := Time.get_ticks_usec()
		materials.set_fixed_lights_only(mode in ["stock","capped"])
		var switch_us := Time.get_ticks_usec()-start
		await RenderingServer.frame_post_draw
		var first_us := Time.get_ticks_usec()-start
		await t.frames(5)
		var active := Held._visible(t,rig if rig.visible else capped)
		var count: int = report.eligible if rig.visible else 24
		t.check(label+" held selection "+mode,true,active.active.size() == count and active.shadows.is_empty() and active.other.is_empty())
		if not t.result().ok: break
		var block := await Sampler.measure(world)
		block.mode = mode
		block.count = count
		block.switch_us = switch_us
		block.first_draw_us = first_us
		report.blocks.append(block)
		var expected := settings.merged({"far":camera.far},true)
		t.check(label+" matched work "+mode,true,block.ok and block.shadow_calls.total == 0 and block.warmup_shadow_calls.max() == 0 and expected == Held._settings(composition) and block.visible_calls.median == report.blocks.front().visible_calls.median)
		if not t.result().ok: break
		var current := world.get_texture().get_image()
		if not images.has(mode):
			images[mode] = current
			current.save_png(t.sandbox.path_join(label+"-"+mode+".png"))
		block.identical = images["depth" if mode == "stock" else mode].get_data() == current.get_data()
		t.check(label+" stable pixels and exact shader match "+mode,true,block.identical)
		if not t.result().ok: break
	if t.result().ok:
		report.lift = Gallery._difference(images.capped,images.stock)
		report.depth_change = Gallery._difference(images.full,images.stock)
		t.check(label+" no lost lighting from depth culling",true,report.depth_change.brighter == 0 and report.depth_change.darker == 0)
	camera.far = settings.far
	capped.hide()
	rig.show()
	materials.set_fixed_lights_only(true)

static func run(t: RefCounted, rig: Rig, ticket: Dictionary) -> void:
	var view: RefCounted = t.shell.view
	var eye: Vector3 = view.committed_eye
	var hold: int = t.core.gates.acquire(Gallery.OWNER,rig.scope,["simulation","input","save"])
	var profile: Dictionary = t.host.controller.providers.definitions.query(t.LightingData.DOMAIN,t.LightingData.PATH,t.LightingData.STOCK).record.value
	var capped := Rig.new()
	capped.prepare(profile.merged({"light_limit":24,"cluster_depth_metres":0},true),t.shell.dungeon_assembly.dungeon_light_sources(ticket))
	capped.get_child(0).free()
	capped.hide()
	rig.get_parent().add_child(capped)
	capped.bind_view(view)
	var previous_cap := Engine.max_fps
	var previous_vsync := DisplayServer.window_get_vsync_mode()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	for sample: Array in [["gallery",Gallery.GALLERY,Gallery.TORCH],["stairs",Vector3(39,27.20334,-25.6),Vector3(24,20,-25.6)],["fire",Vector3(12.75,1.603,-41.8),t.OpeningFire]]:
		Gallery._aim(t,rig,sample[1],sample[2])
		await t.frames(18)
		await _sample(t,sample[0],rig,capped)
		if not t.result().ok: break
	Engine.max_fps = previous_cap
	DisplayServer.window_set_vsync_mode(previous_vsync)
	capped.free()
	view.place_origin(eye)
	t.check("release GPU hold",true,t.core.gates.release(hold,Gallery.OWNER))
