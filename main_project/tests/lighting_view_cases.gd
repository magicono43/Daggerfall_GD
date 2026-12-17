extends RefCounted
## Ordinary PH entry. Suppress only fixed lights for ambient. For shadows
## use the IDs selected by a fresh AV rig with the requested validated limit.
const Sampler = preload("res://tests/held_view_sampler.gd")
const Inventory = preload("res://tests/world_render_probe.gd")
const Lighting = preload("res://scripts/data/dungeon_lighting.gd")
const Rig = preload("res://scripts/av/dungeon_lighting.gd")
const OWNER := "DEV-held-lighting"

static func _settings(composition: Node) -> Dictionary:
	var world: SubViewport = composition.world
	var camera: Camera3D = composition.camera
	return {"world":world.name,"pixels":[world.size.x,world.size.y],"scale":world.scaling_3d_scale,
		"msaa":world.msaa_3d,"atlas":world.positional_shadow_atlas_size,"method":RenderingServer.get_current_rendering_method(),
		"driver":RenderingServer.get_current_rendering_driver_name(),"device":RenderingServer.get_video_adapter_name(),
		"hz":Engine.physics_ticks_per_second,"cap":Engine.max_fps,"vsync":DisplayServer.window_get_vsync_mode(),
		"view":composition.configuration.duplicate(true),"camera":str(camera.global_transform),
		"fov":camera.fov,"near":camera.near,"far":camera.far,"mask":camera.cull_mask}

static func _visible(t: RefCounted, rig: Node3D) -> Dictionary:
	var active := []
	var shadows := []
	var other := []
	for light: Light3D in t.host.find_children("*","Light3D",true,false):
		if not light.is_visible_in_tree(): continue
		if light.get_parent() != rig:
			other.append(str(light.get_path()))
			continue
		active.append(light.get_meta("source"))
		if light.shadow_enabled: shadows.append(light.get_meta("source"))
	return {"active":active,"shadows":shadows,"other":other,"slots":rig._pool.size()}

static func run(t: RefCounted, rig: Node3D, ticket: Dictionary) -> void:
	var composition: Node = t.host.controller.providers.view_composition
	var world: SubViewport = composition.world
	var scope: String = rig.scope
	var view: RefCounted = t.shell.view
	# Let MOVE settle from the marker to the supporting floor before holding.
	await t.frames(12)
	t.check("settled opening eye",true,view.committed_eye.distance_to(Vector3(12.75,1.603,-41.8)) < 0.005)
	if not t.result().ok: return
	var saved: Vector2 = view.facing
	var hold: int = t.core.gates.acquire(OWNER,scope,["simulation","input","save"])
	t._face_fire()
	await t.frames(4)
	var original := _visible(t,rig)
	var installed: Array = rig._active.values()
	var pose: Transform3D = view.camera.global_transform
	var settings := _settings(composition)
	var data: RefCounted = t.host.controller.providers.definitions
	var profile: Dictionary = data.query(Lighting.DOMAIN,Lighting.PATH,Lighting.STOCK).record.value
	var sources: Dictionary = t.shell.dungeon_assembly.dungeon_light_sources(ticket)
	var result := {"settings":settings,"scene":Inventory.snapshot(t.host,[world]),"blocks":{}}
	t.observations.held = result
	t.check("ordinary camera, stock lights and held simulation",true,world.get_camera_3d() == view.camera and original.active.size() == installed.size() and original.shadows.is_empty() and original.other.is_empty() and not t.core.gates.simulation() and sources.ok)
	var images := {}
	if t.result().ok:
		for label: String in ["control","ambient","stock","one","two"]:
			var limit := 1 if label == "one" else 2 if label == "two" else 0
			var wanted := []
			if limit:
				var tuned := profile.merged({"shadow_limit":limit},true)
				t.check("supported "+label,"",Lighting.new().validate_record(Lighting.STOCK,tuned))
				if not t.result().ok: break
				var reference := Rig.new()
				reference.prepare(tuned,sources)
				reference.update_direction(-view.camera.global_basis.z)
				reference.update_anchor(view.committed_eye)
				for id: String in reference._active:
					if reference._active[id].shadow_enabled: wanted.append(id)
				reference.free()
			for light: OmniLight3D in installed:
				light.visible = label != "ambient"
				light.shadow_enabled = wanted.has(light.get_meta("source"))
			var visible := _visible(t,rig)
			t.check("active work "+label,true,visible.other == original.other and visible.shadows.size() == limit and visible.active == ([] if label == "ambient" else original.active))
			if not t.result().ok: break
			var sample := await Sampler.measure(world,label != "control")
			sample.lights = visible
			result.blocks[label] = sample
			if not is_instance_valid(world) or not is_instance_valid(rig): break
			t.check("stable view "+label,true,composition.world == world and view.camera.global_transform == pose and settings == _settings(composition) and visible == _visible(t,rig) and t.core.snapshot().session == scope)
			if not t.result().ok: break
			if label != "control": images[label] = await t._capture("held-"+label)
	for light: OmniLight3D in installed:
		if is_instance_valid(light):
			light.show()
			light.shadow_enabled = false
	t.check("held light settings restored",original,_visible(t,rig))
	var restored: bool = view.place_facing(scope,{"version":1,"yaw":saved.x,"pitch":saved.y})
	var released: bool = t.core.gates.release(hold,OWNER)
	t.check("restore held view and release requester",true,released and restored and view.facing.is_equal_approx(saved) and is_instance_valid(rig))
	if images.has("stock") and images.has("ambient"): t._check_contrast(images.stock,images.ambient)
	t.check("complete held blocks",5,result.blocks.size())
	for label: String in result.blocks:
		var sample: Dictionary = result.blocks[label]
		t.check("completed draws and timings "+label,true,sample.ok)
		if label == "control":
			t.check("disabled control has no viewport instrumentation",true,not sample.has("gpu") and not sample.has("completed_frames"))
		elif sample.has("visible_calls"):
			var baseline: Dictionary = result.blocks.ambient.get("visible_calls",{})
			t.check("same visible draw workload "+label,true,sample.visible_calls.maximum == baseline.get("median") and sample.visible_calls.mean == sample.visible_calls.maximum)
			if label in ["stock","ambient"]: t.check("no fixed shadows "+label,0,int(sample.shadow_calls.total)+int(sample.warmup_shadow_calls.max()))
		if label in ["one","two"]:
			t.check("shadow draws observed "+label,true,sample.get("shadow_calls",{}).get("maximum",0) > 0 or sample.get("warmup_shadow_calls",[]).any(func(n): return n > 0))
