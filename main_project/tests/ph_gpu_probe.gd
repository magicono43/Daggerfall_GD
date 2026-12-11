extends RefCounted
## DEV-only held rendering diagnosis. The hold isolates GPU work; these frames
## are never reported as ordinary gameplay FPS. No geometry/settings are changed.
var _serial := 0
var _received := {}
var _processed: Viewport
func _fragment_binding_shader(material: ShaderMaterial) -> Shader:
	# Diagnostic comparator: restore precisely the former fragment metadata reads.
	# Current color/lighting/emission/normal code and all parameters remain shared.
	var code: String = material.shader.code
	for text: String in ["varying flat vec2 binding_source_size; ","varying flat int binding_alpha_mode; ","varying flat vec4 binding_region; ","binding_source_size = source_sizes[binding_index]; ","binding_alpha_mode = alpha_modes[binding_index]; ","binding_region = regions[binding_index]; "]:
		code = code.replace(text,"")
	code = code.replace("binding_source_size","source_sizes[binding_index]").replace("binding_alpha_mode","alpha_modes[binding_index]").replace("binding_region","regions[binding_index]")
	code = code.replace("uniform vec2 atlas_size; ","").replace("pixel / atlas_size","pixel / vec2(textureSize(albedo_texture, 0))")
	var shader := Shader.new(); shader.code = code
	return shader
func _control_shader(material: ShaderMaterial, kind: String) -> Shader:
	var code: String = material.shader.code
	if kind in ["solid-lit","minimal"]: code = code.replace("ALBEDO = sampled.rgb;","ALBEDO = vec3(0.5);")
	if kind in ["textured-unlit","minimal"]: code = code.replace("shader_type spatial;","shader_type spatial; render_mode unshaded;")
	var shader := Shader.new(); shader.code = code
	return shader
func _frames(host: Node, count: int) -> Array:
	var captured := []; var seen := {}
	for index in count:
		var frame := await _frame(host)
		if frame.frame >= 0 and not seen.has(frame.frame):
			seen[frame.frame] = true; captured.append(frame)
	return captured
func _accept(value: Dictionary) -> void: _received = value
func _read_render_thread(serial: int) -> void:
	var device := RenderingServer.get_rendering_device()
	var values := []
	var frame := -1
	if device != null:
		frame = device.get_captured_timestamps_frame()
		for index in device.get_captured_timestamps_count():
			values.append({"name":device.get_captured_timestamp_name(index),"gpu_ns":device.get_captured_timestamp_gpu_time(index),"cpu_usec":device.get_captured_timestamp_cpu_time(index)})
	_accept.call_deferred({"serial":serial,"frame":frame,"values":values})
func _frame(host: Node) -> Dictionary:
	_serial += 1
	var serial := _serial
	RenderingServer.call_on_render_thread(_read_render_thread.bind(serial))
	for attempt in 60:
		await host.get_tree().process_frame
		if _received.get("serial") == serial:
			var frame: Dictionary = _received.duplicate(true)
			frame.processed_gpu_ms = RenderingServer.viewport_get_measured_render_time_gpu(_processed.get_viewport_rid())
			return frame
	return {"serial":serial,"frame":-1,"values":[],"timeout":true}
func capture(h: RefCounted, label: String) -> Dictionary:
	var scope: String = h.core.snapshot().session
	var hold: int = h.core.gates.acquire("DEV-held-GPU-probe",scope,["simulation","input","save"])
	var composition: Node = h.host.controller.providers.view_composition
	_processed = composition.processed
	var origin: Vector3 = h.shell.placement._actor.global_position
	var camera: Transform3D = composition.camera.global_transform
	for index in 12: await h.host.get_tree().process_frame
	var inventory: Dictionary = preload("res://tests/world_render_probe.gd").snapshot(h.host,h.timing.viewports)
	var captured := await _frames(h.host,32)
	var pixels: Image = composition.processed.get_texture().get_image()
	if pixels != null: pixels.save_png(h.sandbox.path_join(label+"-held.png"))
	var entries := []; var shaders := {}
	for node: MeshInstance3D in h.host.find_children("*","MeshInstance3D",true,false):
		if not node.has_meta("world_palette"): continue
		var material: ShaderMaterial = node.get_active_material(0)
		var id: int = material.shader.get_instance_id()
		if not shaders.has(id): shaders[id] = _fragment_binding_shader(material)
		entries.append({"material":material,"shader":material.shader,"values":preload("res://tests/world_atlas_reference.gd").parameters(material),"legacy":shaders[id]})
	for entry: Dictionary in entries: preload("res://tests/world_atlas_reference.gd").apply(entry.material,entry.legacy,entry.values)
	for index in 12: await h.host.get_tree().process_frame
	var legacy_frames := await _frames(h.host,32)
	var legacy_pixels: Image = composition.processed.get_texture().get_image()
	for entry: Dictionary in entries: preload("res://tests/world_atlas_reference.gd").apply(entry.material,entry.shader,entry.values)
	for index in 12: await h.host.get_tree().process_frame
	var restored_frames := await _frames(h.host,16)
	var restored_pixels: Image = composition.processed.get_texture().get_image()
	var identical: bool = pixels != null and legacy_pixels != null and restored_pixels != null and pixels.get_data() == legacy_pixels.get_data() and pixels.get_data() == restored_pixels.get_data()
	if legacy_pixels != null: legacy_pixels.save_png(h.sandbox.path_join(label+"-fragment-reference.png"))
	var controls := {}
	var display_blocks := []
	var query_benchmark := {}
	if label == "post-rat-cave":
		var direct: Material = composition.world_copy.material
		for path: String in ["passthrough","full","full","passthrough"]:
			composition.world_copy.material = direct if path == "passthrough" else composition.color_material
			for index in 6: await h.host.get_tree().process_frame
			display_blocks.append({"path":path,"frames":await _frames(h.host,24)})
			var current: Image = composition.processed.get_texture().get_image()
			identical = identical and current != null and pixels.get_data() == current.get_data()
		composition.world_copy.material = direct
		query_benchmark = _query_benchmark(h,origin,composition.camera.global_position,-composition.camera.global_basis.z)
		for kind: String in ["solid-lit","textured-unlit","minimal"]:
			var variants := {}
			for entry: Dictionary in entries:
				var id: int = entry.shader.get_instance_id()
				if not variants.has(id): variants[id] = _control_shader(entry.material,kind)
				preload("res://tests/world_atlas_reference.gd").apply(entry.material,variants[id],entry.values)
			for index in 12: await h.host.get_tree().process_frame
			controls[kind] = await _frames(h.host,16)
			for entry: Dictionary in entries: preload("res://tests/world_atlas_reference.gd").apply(entry.material,entry.shader,entry.values)
		for index in 12: await h.host.get_tree().process_frame
		var final_pixels: Image = composition.processed.get_texture().get_image()
		identical = identical and final_pixels != null and pixels.get_data() == final_pixels.get_data()
	var passes: bool = captured.size() >= 8 and captured.any(func(frame: Dictionary): return frame.values.any(func(value: Dictionary): return value.name.contains("Opaque")))
	var result := {"ok":passes and identical,"label":label,"held_diagnostic":true,"ordinary_fps_claim":false,"inventory":inventory,"frames":captured,"fragment_reference_frames":legacy_frames,"restored_frames":restored_frames,"controls":controls,"display_blocks":display_blocks,"query_benchmark":query_benchmark,"identical_pixels":identical,"materials":entries.size(),"player":str(origin),"camera":str(camera),"same_pose":h.shell.placement._actor.global_position == origin and composition.camera.global_transform == camera,"scope_current":h.core.snapshot().session == scope}
	result.ok = result.ok and result.same_pose and result.scope_current
	var released: bool = h.core.gates.release(hold,"DEV-held-GPU-probe")
	result.ok = result.ok and released
	h.write(h.sandbox.path_join(label+"-gpu.json"),JSON.stringify(result))
	h.check(label+" GPU probe holds the actual pose",true,result.same_pose and result.scope_current)
	h.check(label+" GPU probe receives pass timestamps",true,passes)
	h.check(label+" held optimized/reference/restored pixels match",true,identical)
	return result
func _query_benchmark(h: RefCounted, origin: Vector3, eye: Vector3, forward: Vector3) -> Dictionary:
	var requests := [{"from":origin,"to":origin+Vector3.DOWN*4,"map":true}]
	for yaw: float in [-40.0,-20.0,0.0,20.0,40.0]:
		var direction: Vector3 = forward.rotated(Vector3.UP,deg_to_rad(yaw))
		for pitch: float in [-25.0,0.0,25.0]:
			requests.append({"from":eye,"to":eye+direction.rotated(Vector3.RIGHT,deg_to_rad(pitch))*18.0,"map":true})
	var excluded: Array[RID] = [h.shell.placement._actor.get_rid()]
	var assembly: Node = h.shell.dungeon_assembly
	var ticket: Dictionary = h.core.automap._ticket
	var memory: Dictionary = h.core.automap.memory.state.duplicate(true)
	var ordinary := []
	for request: Dictionary in requests:
		var hit: Dictionary = assembly.automap_ray(ticket,request.from,request.to,excluded); hit.erase("ticket"); ordinary.append(hit)
	var batch: Dictionary = assembly.automap_query_batch(ticket,requests,excluded)
	var exact: bool = batch.ok and batch.hits == ordinary
	var micros := {"ordinary":0,"prepared":0}
	for path: String in ["ordinary","prepared","prepared","ordinary"]:
		var started := Time.get_ticks_usec()
		for index in 20:
			if path == "ordinary":
				for request: Dictionary in requests: assembly.automap_ray(ticket,request.from,request.to,excluded)
			else: assembly.automap_query_batch(ticket,requests,excluded)
		micros[path] += Time.get_ticks_usec()-started
	var unchanged: bool = memory == h.core.automap.memory.state
	h.check("held complete-PH point/batch map queries remain exact",true,exact)
	h.check("held diagnostic map queries earn no knowledge",true,unchanged)
	return {"microseconds":micros,"reads_per_path":40,"rays_per_read":requests.size(),"exact":exact,"knowledge_unchanged":unchanged}
