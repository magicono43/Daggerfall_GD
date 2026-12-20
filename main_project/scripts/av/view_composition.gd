extends Node
## AV per-view targets; geometry receipt is also the INPUT camera handoff.
const Geometry = preload("res://scripts/av/view_geometry.gd")
const Data = preload("res://scripts/data/view_profiles.gd")
const Compute = preload("res://scripts/av/view_effect_compute.gd")
const CameraProjection = preload("res://scripts/av/view_camera.gd")
const PREFIX := "view/"
const DEFAULTS := {"resolution":"off","framing":"classic-frame","integer":false,"hud_pixelated":false,"hud_layout":"overlay","hud_style":"minimal","crosshair":true,"compass":true,"color":"off","palette":"classic-art","preset":"stock","sky":true,"dithering":false,"bloom":false,"vignette":false,"depth_of_field":false,"motion_blur":false,"ui_scale":1.0,"parameters":{}}
var definitions: RefCounted
var classic: RefCounted
var settings: RefCounted
var host: Control
var audio: Node3D
var camera: Camera3D
var geometry := {}
var configuration := DEFAULTS.duplicate(true)
var diagnostics: Array = []
var faults := {}
var world: SubViewport
var sky: SubViewport
var sky_camera: Camera3D # Aligned sky-only presentation; never an aim source.
var world_only: SubViewport # Processed world before first-person/HUD/menu overlays.
var processed: SubViewport
var output: TextureRect
var color_stage: TextureRect
var world_copy: TextureRect # Normal display consumes the colour shader directly.
var compute: Compute
var color_material: ShaderMaterial
var _passthrough_material: ShaderMaterial
var bars: ColorRect
var _content := -1
var _generation := 0
var _palette_cache := {}
var _display := Rect2()
var _surface := {}
var _first_person: Control
var hud: Control
var _placeholder: ImageTexture
var _sky_reference := false # Only geometry-only colour reduction needs this pass.
var _procedural_sky := false
var effective_effects := {}
var _failed_start := {}
signal changed
var _preview_serial := 0
var _preview_mask := -1 # Original mask for the current overlapping capture group.
var preview_fault := "" # Controlled optional failure only; never grants capture eligibility.

func capture_world(context: Dictionary, owner_current: Callable) -> Dictionary:
	if DisplayServer.get_name() == "headless" or not is_instance_valid(world_only) or not is_instance_valid(camera): return {"ok":false,"kind":"placeholder-unavailable"}
	_preview_serial += 1
	var serial := _preview_serial
	var generation := _generation
	var target := world_only
	var source := world
	target.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var pose := camera.global_transform
	var projection := [camera.fov,camera.near,camera.far,camera.projection,camera.size,camera.keep_aspect,camera.h_offset,camera.v_offset,camera.frustum_offset]
	var raster := target.size
	if _preview_mask < 0: _preview_mask = camera.cull_mask
	var mask := _preview_mask
	# World-space transient blood is an overlay too. No gameplay geometry changes.
	camera.cull_mask = mask & ~(1 << 19)
	var current := func():
		return serial == _preview_serial and generation == _generation and is_instance_valid(target) and target == world_only and source == world and target.size == raster and is_instance_valid(camera) and camera.cull_mask == (mask & ~(1 << 19)) and camera.global_transform == pose and [camera.fov,camera.near,camera.far,camera.projection,camera.size,camera.keep_aspect,camera.h_offset,camera.v_offset,camera.frustum_offset] == projection and definitions.content_ticket() == context.content and owner_current.call()
	var stamp := {"draw":-1,"ready":false,"valid":true}
	var before := func():
		stamp.valid = current.call()
		stamp.draw = Engine.get_frames_drawn()
	var after := func():
		if stamp.draw >= 0 and stamp.valid and current.call() and preview_fault != "timeout": stamp.ready = true
	RenderingServer.frame_pre_draw.connect(before)
	RenderingServer.frame_post_draw.connect(after)
	var start := Time.get_ticks_msec()
	for attempt in 16:
		await get_tree().process_frame
		if stamp.ready or not current.call() or Time.get_ticks_msec()-start > 1500: break
	RenderingServer.frame_pre_draw.disconnect(before)
	RenderingServer.frame_post_draw.disconnect(after)
	var result := {"ok":false,"kind":"placeholder-stale-or-timeout"}
	if stamp.ready and current.call() and preview_fault.is_empty():
		var image := target.get_texture().get_image()
		if image != null and not image.is_empty() and image.get_size() == raster:
			var scale := minf(320.0/raster.x,200.0/raster.y)
			image.resize(maxi(1,floori(raster.x*scale)),maxi(1,floori(raster.y*scale)),Image.INTERPOLATE_NEAREST)
			image.convert(Image.FORMAT_RGB8)
			var png := image.save_png_to_buffer()
			if current.call() and preload("res://scripts/save/generation_bundle.gd").preview_valid(png):
				var evidence := context.duplicate(true)
				evidence.merge({"view_revision":generation,"rendered_frame":stamp.draw,"stage":"world-color-before-first-person","raster":[raster.x,raster.y],"preview_size":[image.get_width(),image.get_height()],"camera_origin":[pose.origin.x,pose.origin.y,pose.origin.z],"camera_basis":[pose.basis.x.x,pose.basis.x.y,pose.basis.x.z,pose.basis.y.x,pose.basis.y.y,pose.basis.y.z,pose.basis.z.x,pose.basis.z.y,pose.basis.z.z],"png_sha256":preload("res://scripts/save/generation_bundle.gd").digest(png),"wait_ms":Time.get_ticks_msec()-start})
				result = {"ok":true,"kind":"matching-world-preview","payload":{"identity":context.identity.duplicate(true),"world_only":true,"png":png},"evidence":evidence}
	# Never restore a retired camera or overwrite a replacement capture's mask.
	if serial == _preview_serial:
		if is_instance_valid(camera) and camera.cull_mask == (mask & ~(1 << 19)): camera.cull_mask = mask
		_preview_mask = -1
		if is_instance_valid(target) and target == world_only: target.render_target_update_mode = SubViewport.UPDATE_DISABLED
	return result

func notice(record: Dictionary) -> void:
	var value := record.duplicate(true); value.erase("frames")
	if diagnostics.is_empty() or diagnostics[-1] != value: diagnostics.append(value)
	while diagnostics.size() > 32: diagnostics.pop_front()

func effective_ui_scale() -> float:
	var requested: float = configuration.ui_scale
	if world == null and settings != null: requested = settings.effective.get(PREFIX+"ui_scale",requested)
	if host == null: return requested
	var scale_y: float = host.get_viewport().get_stretch_transform().get_scale().y
	return maxf(requested,minf(2.0,12.0/(18.0*scale_y))) if scale_y > 0 else requested

func declare_settings(owner: RefCounted) -> void:
	settings = owner
	for key: String in DEFAULTS:
		owner.declare(PREFIX+key,DEFAULTS[key],typeof(DEFAULTS[key]),"live",func(v: Variant): return valid_setting(key,v))

static func valid_setting(key: String, value: Variant) -> bool:
	if not DEFAULTS.has(key) or typeof(value) != typeof(DEFAULTS[key]): return false
	match key:
		"resolution","framing","palette","preset": return Data.E.IDs.valid_id(value)
		"color": return value in ["off","posterization","palette"]
		"hud_layout": return value in ["overlay","docked"]
		"hud_style": return value in ["minimal","labeled"]
		"ui_scale": return is_finite(value) and value >= 0.75 and value <= 2.0
		"parameters":
			if value.size() > Data.PARAMETERS.size(): return false
			for parameter in value:
				if not parameter is String or not Data.parameter_valid(parameter,value[parameter]): return false
	return true

func definition(id: String, kind: String) -> Dictionary:
	if definitions == null: return {"ok":false,"kind":"unpublished_view"}
	var read: Dictionary = definitions.query(Data.DOMAIN,"catalog",id)
	if not read.ok: return read
	if read.record.value.kind != kind: return {"ok":false,"kind":"wrong_view_definition"}
	return {"ok":true,"value":read.record.value,"provenance":read.record.winner}

func bind(shell: Control, actual_camera: Camera3D, weapon: Control, local_audio: Node3D = null) -> void:
	host = shell; camera = actual_camera; _first_person = weapon; audio = local_audio
	CameraProjection.bind(host.get_viewport(),self,camera)
	process_priority = 100 # Copy the resolved camera after ordinary view input.
	bars = ColorRect.new(); bars.name = "ViewFrame"; bars.color = Color.BLACK; bars.mouse_filter = Control.MOUSE_FILTER_IGNORE; bars.z_index = -10
	bars.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); host.add_child(bars)
	bars.hide() # Direct native Off remains usable until a prepared target commits.
	output = TextureRect.new(); output.mouse_filter = Control.MOUSE_FILTER_IGNORE; output.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bars.add_child(output)
	set_process(true)

func recover_saved() -> Dictionary:
	var candidate := DEFAULTS.duplicate(true)
	if settings != null:
		for key in candidate: candidate[key] = settings.effective.get(PREFIX+key,candidate[key])
	for key in ["resolution","framing","palette","preset"]:
		if key == "resolution" and candidate[key] == "off": continue
		var read := definition(candidate[key],key if key != "resolution" else "resolution")
		if not read.ok:
			if read.get("kind") != "missing": return read
			notice({"setting":key,"requested":candidate[key],"kind":"saved_definition_unavailable"})
			candidate[key] = DEFAULTS[key]
			if key == "palette": candidate.color = "off"
	return apply_configuration(candidate)

func select(key: String, value: Variant) -> Dictionary:
	if not valid_setting(key,value): return {"ok":false,"application":"rejected","kind":"invalid_view_setting"}
	if key in ["resolution","framing","palette","preset"] and not (key == "resolution" and value == "off"):
		var selected := definition(value,key)
		if not selected.ok: return selected.merged({"application":"rejected"})
	var candidate := configuration.duplicate(true); candidate[key] = value
	if key == "preset": candidate.parameters = {}
	var applied := apply_configuration(candidate)
	if not applied.ok: return applied.merged({"application":"rejected"})
	if settings == null: return {"ok":true,"application":"accepted"}
	var values := {PREFIX+key:value}
	if key == "preset": values[PREFIX+"parameters"] = {}
	return settings.apply(values,func(_values: Dictionary): return true)

func select_parameter(key: String, value: float) -> Dictionary:
	var parameters: Dictionary = configuration.parameters.duplicate(true)
	parameters[key] = int(value) if key == "levels" else value
	return select("parameters",parameters)

func palette_texture(id: String) -> Dictionary:
	if faults.get("palette_allocation",false): return {"ok":false,"kind":"palette_allocation_failed","palette":id}
	var ticket: int = definitions.content_ticket()
	if ticket != _content: _content = ticket; _palette_cache.clear()
	if _palette_cache.has(id): return _palette_cache[id]
	var selected := definition(id,"palette")
	if not selected.ok: return selected
	var colors: Array = selected.value.get("colors",[]).duplicate(true)
	var palette_source := {}
	if selected.value.get("source") == "classic-art":
		var source: Dictionary = classic.presentation_palette()
		if not source.ok: return source
		palette_source = source.provenance.duplicate(true)
		for index in 256: colors.append([source.rgb[index*3]/255.0,source.rgb[index*3+1]/255.0,source.rgb[index*3+2]/255.0])
	var image := Image.create(256,16,false,Image.FORMAT_RGBA8)
	var entries: Array[Vector3] = []
	var canonical: Array = []
	var sample_pixel := Image.create(1,1,false,Image.FORMAT_RGBA8)
	for rgb in colors:
		sample_pixel.set_pixel(0,0,Color(rgb[0],rgb[1],rgb[2],1))
		var realized := sample_pixel.get_pixel(0,0)
		entries.append(Vector3(realized.r,realized.g,realized.b)); canonical.append([realized.r,realized.g,realized.b])
	for b in 16:
		for g in 16:
			for r in 16:
				var sample := Vector3(r/15.0,g/15.0,b/15.0)
				var best := INF; var winner := entries[0]
				for entry in entries:
					var distance := sample.distance_squared_to(entry)
					if distance < best: best = distance; winner = entry
				image.set_pixel(r+16*b,g,Color(winner.x,winner.y,winner.z,1))
	var result := {"ok":true,"texture":ImageTexture.create_from_image(image),"image":image,"colors":canonical,"provenance":{"definition":selected.provenance,"source":palette_source}}
	if _palette_cache.size() >= 8: _palette_cache.erase(_palette_cache.keys()[0])
	_palette_cache[id] = result
	return result

func prepare(candidate: Dictionary, display: Rect2, canvas_to_pixels := Transform2D.IDENTITY) -> Dictionary:
	_generation += 1
	if candidate.size() != DEFAULTS.size(): return {"ok":false,"kind":"invalid_view_setting"}
	for key in DEFAULTS:
		if not candidate.has(key) or not valid_setting(key,candidate[key]): return {"ok":false,"kind":"invalid_view_setting"}
	var source := Vector2i(display.size)
	var aspect := display.size.x/maxf(1,display.size.y)
	var pixel_scale: float = canvas_to_pixels.get_scale().y
	var ui_scale: float = maxf(candidate.ui_scale,minf(2.0,12.0/(18.0*pixel_scale))) if pixel_scale > 0 else candidate.ui_scale
	var dock := minf(maxf(1,display.size.y-64),roundf(240*ui_scale*pixel_scale)) if candidate.hud_layout == "docked" else 0.0
	if candidate.resolution != "off":
		var resolution := definition(candidate.resolution,"resolution")
		var framing := definition(candidate.framing,"framing")
		if not resolution.ok: return resolution
		if not framing.ok: return framing
		if candidate.integer and (not resolution.value.integer or not framing.value.integer): return {"ok":false,"kind":"integer_mode_unsupported"}
		source = Vector2i(resolution.value.width,resolution.value.height); aspect = framing.value.aspect
	else:
		source.y = maxi(1,int(display.size.y-dock)); aspect = source.x/float(source.y)
	if source.x > 3840 or source.y > 2160 or source.x*source.y > 8294400: return {"ok":false,"kind":"view_capacity"}
	var layout := Geometry.prepare(display,source,aspect,candidate.integer and candidate.resolution != "off",dock)
	if not layout.ok: return layout
	layout = canvas_geometry(layout,canvas_to_pixels)
	layout.ui_scale_effective = ui_scale
	var preset := definition(candidate.preset,"preset")
	if not preset.ok: return preset
	preset.value = preset.value.merged(candidate.parameters,true)
	var palette := {}
	var optional_failures: Array = []
	if candidate.color == "palette":
		palette = palette_texture(candidate.palette)
		if not palette.ok:
			if palette.get("kind") in ["missing","wrong_view_definition","unpublished_view"]: return palette
			optional_failures.append({"effect":"quantization","palette":candidate.palette,"kind":"optional_palette_bypassed","cause":palette.get("kind","palette_resource_failed")})
			palette = {}
	if faults.get("allocation",false): return {"ok":false,"kind":"view_allocation_failed"}
	return {"ok":true,"owner":get_instance_id(),"generation":_generation,"content":definitions.content_ticket(),"configuration":candidate.duplicate(true),"geometry":layout,"preset":preset.value,"palette":palette,"optional_failures":optional_failures}

func apply_configuration(candidate: Dictionary) -> Dictionary:
	if not is_instance_valid(host): configuration = candidate.duplicate(true); return {"ok":true}
	var surface := display_surface()
	var receipt := prepare(candidate,surface.pixels,surface.canvas_to_pixels)
	return commit(receipt) if receipt.ok else receipt

func display_surface() -> Dictionary:
	var viewport := host.get_viewport()
	# Window/SubViewport size is the physical render destination. A stretched
	# ViewportTexture's reported size is not the application canvas or window size.
	var pixels := Rect2(Vector2.ZERO,Vector2(viewport.get("size")))
	return {"pixels":pixels,"canvas_to_pixels":viewport.get_stretch_transform()}

static func canvas_geometry(layout: Dictionary, canvas_to_pixels: Transform2D) -> Dictionary:
	var result := layout.duplicate(true)
	result.physical_display = layout.display; result.physical_frame = layout.frame
	result.canvas_to_pixels = canvas_to_pixels
	var inverse := canvas_to_pixels.affine_inverse()
	for region in ["display","available","frame","hud"]: result[region] = inverse*layout[region]
	return result

func commit(receipt: Dictionary) -> Dictionary:
	if not receipt.get("ok",false) or receipt.get("owner") != get_instance_id() or receipt.generation != _generation or receipt.content != definitions.content_ticket(): return {"ok":false,"kind":"stale_view_candidate"}
	var replacement: bool = world == null or world.size != receipt.geometry.source
	if replacement:
		var next_world := SubViewport.new(); next_world.name = "WorldTarget"; next_world.size = receipt.geometry.source
		next_world.transparent_bg = true
		next_world.world_3d = host.get_viewport().find_world_3d(); next_world.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		var next_sky := SubViewport.new(); next_sky.name = "SkyTarget"; next_sky.size = receipt.geometry.source; next_sky.world_3d = next_world.world_3d; next_sky.render_target_update_mode = SubViewport.UPDATE_DISABLED
		var next_processed := SubViewport.new(); next_processed.name = "WorldColorTarget"; next_processed.size = receipt.geometry.source; next_processed.disable_3d = true; next_processed.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		next_processed.use_hdr_2d = false # Encoded sRGB quantization and exact RGB8 palette output.
		var next_world_only := SubViewport.new(); next_world_only.name = "WorldOnlyColorTarget"; next_world_only.size = receipt.geometry.source; next_world_only.disable_3d = true; next_world_only.use_hdr_2d = false; next_world_only.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(next_world); add_child(next_sky); add_child(next_world_only); add_child(next_processed)
		var previous_world := world; var previous_processed := processed; var previous_sky := sky; var previous_world_only := world_only
		world = next_world; processed = next_processed; sky = next_sky; world_only = next_world_only
		host.get_viewport().audio_listener_enable_3d = false
		world.audio_listener_enable_3d = true
		sky.audio_listener_enable_3d = false
		camera.reparent(world,true); camera.current = true
		if is_instance_valid(audio): audio.reparent(world,true)
		sky_camera = Camera3D.new(); sky_camera.name = "AlignedSkyCamera"; sky_camera.cull_mask = 0; sky.add_child(sky_camera); sky_camera.current = true
		if is_instance_valid(_first_person): _first_person.reparent(processed,false)
		compute = Compute.new(); var compositor := Compositor.new(); compositor.compositor_effects = [compute]; camera.compositor = compositor
		color_stage = TextureRect.new(); color_stage.size = Vector2(world.size); color_stage.texture = world.get_texture(); color_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
		color_material = ShaderMaterial.new(); color_material.shader = preload("res://scripts/av/view_color.gdshader"); color_stage.material = color_material
		_passthrough_material = ShaderMaterial.new(); _passthrough_material.shader = preload("res://scripts/av/view_color_passthrough.gdshader")
		var placeholder := Image.create(1,1,false,Image.FORMAT_RGBA8); placeholder.fill(Color.WHITE); _placeholder = ImageTexture.create_from_image(placeholder)
		color_material.set_shader_parameter("palette_lut",_placeholder)
		color_material.set_shader_parameter("sky_color",_placeholder)
		world_only.add_child(color_stage)
		# Apply the same colour shader before first-person overlays in one pass.
		# The independent world-only target renders only for a scoped SAVE capture.
		world_copy = TextureRect.new(); world_copy.texture = world.get_texture(); world_copy.material = color_material; world_copy.size = Vector2(world.size); world_copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
		processed.add_child(world_copy); processed.move_child(world_copy,0)
		output.texture = processed.get_texture()
		for previous in [previous_world,previous_processed,previous_sky,previous_world_only]:
			if previous != null: previous.audio_listener_enable_3d = false; previous.render_target_update_mode = SubViewport.UPDATE_DISABLED; previous.queue_free()
	configuration = receipt.configuration.duplicate(true); geometry = receipt.geometry.duplicate(true); _display = geometry.display
	_surface = {"pixels":geometry.physical_display,"canvas_to_pixels":geometry.canvas_to_pixels}
	output.position = geometry.frame.position; output.size = geometry.frame.size
	bars.show()
	var p: Dictionary = receipt.preset
	var stages: Array = []
	var effective := {}
	var failed: Array = []
	for failure in receipt.optional_failures: notice(failure)
	var effect_list: Array = []
	for id in p.effects:
		var effect := definition(id,"effect")
		if not effect.ok: return effect # Locked DATA validates references before this point.
		effect_list.append({"id":id,"value":effect.value,"provenance":effect.provenance})
	effect_list.sort_custom(func(a: Dictionary,b: Dictionary): return a.value.stage < b.value.stage)
	var active_ids: Array = []
	for entry in effect_list:
		var id: String = entry.id
		var effect: Dictionary = entry
		var v: Dictionary = effect.value
		var enabled: bool = configuration.depth_of_field if v.implementation == "depth-of-field" else configuration.motion_blur if v.implementation == "motion-blur" else configuration.bloom if v.implementation == "bloom" else configuration.vignette if v.implementation == "vignette" else configuration.color != "off" or configuration.dithering
		if not enabled: continue
		if faults.get(id,false) or (v.implementation == "quantization" and not receipt.optional_failures.is_empty()) or v.requires.any(func(dependency: String): return dependency not in active_ids):
			failed.append(id); notice({"effect":id,"provider":entry.provenance,"kind":"optional_effect_bypassed"}); continue
		effective[v.implementation] = {"id":id,"provenance":entry.provenance.duplicate(true)}
		active_ids.append(id)
	if DisplayServer.get_name() != "headless" and RenderingServer.get_rendering_device() == null:
		for implementation in ["depth-of-field","motion-blur","bloom"]:
			if effective.has(implementation):
				notice(effective[implementation].merged({"kind":"render_device_unavailable"})); failed.append(effective[implementation].id); effective.erase(implementation)
	effective_effects = effective.duplicate()
	for pair in [["depth_of_field","depth-of-field",0],["motion_blur","motion-blur",1],["bloom","bloom",2]]:
		if configuration[pair[0]] and effective.has(pair[1]): stages.append(pair[2])
	stages.sort()
	var dependencies := {}
	var runtime_failures: Array = []
	for entry in effect_list:
		var stage: int = int(entry.value.stage)/10
		if stage not in stages: continue
		dependencies[stage] = []
		for dependency in entry.value.requires:
			for provider in effect_list:
				if provider.id == dependency: dependencies[stage].append(int(provider.value.stage)/10)
		if faults.get("runtime-"+entry.id,false): runtime_failures.append(stage)
	compute.configure({"stages":stages,"dependencies":dependencies,"fail_stages":runtime_failures,"dof":[p.focus_metres,p.focus_range,p.blur_pixels,0.0],"motion":[p.motion_strength,0.0,0.0,0.0],"bloom":[p.bloom_strength,p.bloom_threshold,0.0,0.0]})
	compute.enabled = not stages.is_empty()
	color_material.set_shader_parameter("color_mode",["off","posterization","palette"].find(configuration.color) if effective.has("quantization") else 0)
	color_material.set_shader_parameter("include_sky",configuration.sky)
	color_material.set_shader_parameter("vignette_enabled",configuration.vignette and effective.has("vignette"))
	color_material.set_shader_parameter("dither_enabled",configuration.dithering and effective.has("quantization"))
	var color_active: bool = int(color_material.get_shader_parameter("color_mode")) != 0 or bool(color_material.get_shader_parameter("vignette_enabled")) or bool(color_material.get_shader_parameter("dither_enabled"))
	world_copy.material = color_material if color_active else _passthrough_material
	# Optional bypasses can leave requested colour preferences enabled without
	# a committed shader that needs a separate sky reference.
	_sky_reference = not configuration.sky and (int(color_material.get_shader_parameter("color_mode")) != 0 or bool(color_material.get_shader_parameter("dither_enabled")))
	set_procedural_sky(_procedural_sky)
	sky.render_target_update_mode = SubViewport.UPDATE_ALWAYS if _sky_reference else SubViewport.UPDATE_DISABLED
	color_material.set_shader_parameter("sky_color",sky.get_texture() if _sky_reference else _placeholder)
	if _sky_reference: _align_sky()
	for key in ["levels","vignette_strength","dither_strength"]: color_material.set_shader_parameter(key,p[key])
	if not receipt.palette.is_empty(): color_material.set_shader_parameter("palette_lut",receipt.palette.texture)
	if is_instance_valid(hud): hud.configure_composition(configuration.hud_pixelated,geometry.source,geometry.ui_scale_effective,geometry.hud)
	if host.theme != null: host.theme.default_font_size = ceili(18*geometry.ui_scale_effective)
	_generation += 1 # Committed preparations cannot be replayed or cross a retirement.
	changed.emit()
	return {"ok":true,"geometry":geometry.duplicate(true),"bypassed":failed}

func _process(_seconds: float) -> void:
	if host == null: return
	if host.theme != null: host.theme.default_font_size = ceili(18*effective_ui_scale())
	if definitions == null or definitions.content_ticket() < 0: return
	if world == null:
		var attempt := {"surface":display_surface(),"content":definitions.content_ticket()}
		if attempt != _failed_start:
			var result := recover_saved()
			_failed_start = {} if result.ok else attempt
			if not result.ok: notice(result)
	else: _ensure_geometry()
	if _sky_reference: _align_sky()
	if compute != null and color_material != null and compute.enabled:
		var status := compute.status()
		for bypassed in status.get("bypassed",[]):
			if effective_effects.has(bypassed):
				notice(effective_effects[bypassed].merged({"kind":status.kind}))
				effective_effects.erase(bypassed)
		if not status.ok: notice(status)

## Forward+ skips a procedural sky on transparent targets. Keep the normal
## single pass opaque outdoors. Only a geometry-only filter needs the
## transparent foreground and the aligned, unfiltered sky separately.
func set_procedural_sky(enabled: bool) -> void:
	_procedural_sky = enabled
	if not is_instance_valid(world): return
	world.transparent_bg = not enabled or _sky_reference
	color_material.set_shader_parameter("transparent_sky",enabled and _sky_reference)

func _align_sky() -> void:
	if not is_instance_valid(sky_camera) or not is_instance_valid(camera): return
	sky_camera.global_transform = camera.global_transform
	for property in ["projection","fov","size","near","far","keep_aspect","frustum_offset","h_offset","v_offset","environment","attributes"]:
		sky_camera.set(property,camera.get(property))

func _ensure_geometry() -> void:
	if host == null or world == null: return
	var surface := display_surface()
	if surface == _surface: return
	var result := apply_configuration(configuration)
	if result.ok: return
	notice(result)
	# A failed resize keeps the live source target, but still fits its destination
	# coherently. Never retain a cropped/outdated pointer transform or retry each frame.
	var dock: float = geometry.hud.size.y*surface.canvas_to_pixels.get_scale().y
	var fallback := Geometry.prepare(surface.pixels,world.size,float(geometry.corrected.x)/geometry.corrected.y,false,minf(dock,surface.pixels.size.y-1))
	if fallback.ok:
		geometry = canvas_geometry(fallback,surface.canvas_to_pixels); _display = geometry.display; _surface = surface
		geometry.ui_scale_effective = effective_ui_scale()
		geometry.effective_scaling = "retained target · fit after allocation failure"
		output.position = geometry.frame.position; output.size = geometry.frame.size
		if is_instance_valid(hud): hud.configure_composition(configuration.hud_pixelated,world.size,geometry.ui_scale_effective,geometry.hud)
		changed.emit()

func world_point(point: Vector2) -> Dictionary:
	_ensure_geometry()
	if not host.get_viewport().get_visible_rect().has_point(point): return {"ok":false,"kind":"outside_display"}
	return Geometry.world_point(geometry,point)
func world_center() -> Vector2:
	_ensure_geometry()
	return geometry.frame.get_center() if geometry.get("ok",false) else host.get_viewport().get_visible_rect().get_center()
func reset_temporal(_scope := "") -> void:
	_generation += 1
	if compute != null: compute.reset()

func dispose() -> void:
	_preview_serial += 1
	if _preview_mask >= 0 and is_instance_valid(camera) and camera.cull_mask == (_preview_mask & ~(1 << 19)): camera.cull_mask = _preview_mask
	_preview_mask = -1
	if is_instance_valid(host): CameraProjection.unbind(host.get_viewport(),self)
	if is_instance_valid(camera) and is_instance_valid(host): camera.reparent(host,true); camera.compositor = null
	if is_instance_valid(_first_person) and is_instance_valid(host): _first_person.reparent(host,false)
	if is_instance_valid(bars): bars.free()
	queue_free()

func ui_current(generation: int, current: Callable) -> bool:
	return is_instance_valid(host) and generation == int(host.get("render_generation")) and (not current.is_valid() or current.call())

func render_settings(panel: VBoxContainer, feedback: Callable, current := Callable()) -> void:
	var generation: int = int(host.get("render_generation"))
	var title := Label.new(); title.text = "View and HUD"; panel.add_child(title)
	var index: Dictionary = definitions.domain_index(Data.DOMAIN)
	for key in ["resolution","framing","palette","preset"]:
		var choices: Array = index.get(key,[]).duplicate(true)
		if key == "resolution": choices.push_front({"id":"off","label":"Off · display resolution"})
		var selector := OptionButton.new(); selector.name = "View"+key.to_pascal_case()
		selector.fit_to_longest_item = false; selector.clip_text = true
		selector.tooltip_text = key.capitalize()+": "+str(configuration[key])
		selector.set_meta("focus_id",PREFIX+key)
		for choice in choices:
			selector.add_item(key.capitalize()+": "+choice.label)
			if choice.id == configuration[key]: selector.select(selector.item_count-1)
		panel.add_child(selector)
		selector.item_selected.connect(func(selected: int):
			if ui_current(generation,current): feedback.call(preference_message(select(key,choices[selected].id))))
	for key in ["color","hud_layout","hud_style"]:
		var choices: Array = {"color":["off","posterization","palette"],"hud_layout":["overlay","docked"],"hud_style":["minimal","labeled"]}[key]
		var selector := OptionButton.new(); selector.name = "View"+key.to_pascal_case()
		selector.fit_to_longest_item = false; selector.clip_text = true
		selector.set_meta("focus_id",PREFIX+key)
		for choice in choices:
			selector.add_item(key.capitalize()+": "+choice.capitalize())
			if choice == configuration[key]: selector.select(selector.item_count-1)
		panel.add_child(selector)
		selector.item_selected.connect(func(selected: int):
			if ui_current(generation,current): feedback.call(preference_message(select(key,choices[selected]))))
	for key in ["crosshair","compass","integer","hud_pixelated","sky","dithering","bloom","vignette","depth_of_field","motion_blur"]:
		var toggle := CheckButton.new(); toggle.name = "View"+key.to_pascal_case(); toggle.text = key.replace("_"," ").capitalize(); toggle.button_pressed = configuration[key]
		if key == "sky":
			toggle.text = "Include sky in color effects"
			toggle.tooltip_text = "Applies palette/posterization/dithering to sky pixels. Does not create a sky; indoor backgrounds may remain dark."
		toggle.set_meta("focus_id",PREFIX+key)
		panel.add_child(toggle)
		toggle.toggled.connect(func(enabled: bool):
			if ui_current(generation,current): feedback.call(preference_message(select(key,enabled))))
	var scale_control := OptionButton.new(); scale_control.name = "ViewUIScale"
	scale_control.set_meta("focus_id",PREFIX+"ui_scale")
	var scales := [0.75,1.0,1.25,1.5,2.0]
	for value in scales:
		scale_control.add_item("UI size: %d%%" % roundi(value*100))
		if is_equal_approx(value,configuration.ui_scale): scale_control.select(scale_control.item_count-1)
	panel.add_child(scale_control)
	scale_control.item_selected.connect(func(selected: int):
		if ui_current(generation,current): feedback.call(preference_message(select("ui_scale",scales[selected]))))
	var effective := Label.new(); effective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; effective.text = "Effective world: %d×%d · Scaling: %s" % [world.size.x if world != null else 0,world.size.y if world != null else 0,str(geometry.get("effective_scaling","display"))]; panel.add_child(effective)
	effective.text += " · Color: "+(configuration.color.capitalize() if effective_effects.has("quantization") else "Off")
	if is_instance_valid(hud) and configuration.hud_pixelated: effective.text += " · HUD sampling %d× (minimum 8-pixel glyph)" % hud.hud_effective_shrink
	if effective_ui_scale() > configuration.ui_scale+0.001: effective.text += " · Effective UI %d%% (minimum 12-pixel text)" % ceili(effective_ui_scale()*100)
	var preset := definition(configuration.preset,"preset")
	if preset.ok:
		var parameters: Dictionary = preset.value.merged(configuration.parameters,true)
		var parameter_status := Label.new(); parameter_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		for key in Data.PARAMETERS:
			var enabled: bool = configuration.color == "posterization" or configuration.dithering if key == "levels" else configuration.depth_of_field if key in ["focus_metres","focus_range","blur_pixels"] else configuration.motion_blur if key == "motion_strength" else configuration.bloom if key in ["bloom_strength","bloom_threshold"] else configuration.vignette if key == "vignette_strength" else configuration.dithering
			if not enabled: continue
			var row := HBoxContainer.new(); panel.add_child(row)
			var label := Label.new(); label.text = key.replace("_"," ").capitalize(); label.size_flags_horizontal = Control.SIZE_EXPAND_FILL; row.add_child(label)
			var number := SpinBox.new(); number.name = "ViewParameter"+key.to_pascal_case(); number.min_value = Data.PARAMETERS[key][0]; number.max_value = Data.PARAMETERS[key][1]; number.step = Data.PARAMETERS[key][2]; number.value = parameters[key]; row.add_child(number)
			number.get_line_edit().set_meta("focus_id",PREFIX+"parameter-"+key)
			number.value_changed.connect(func(value: float):
				if ui_current(generation,current): parameter_status.text = preference_message(select_parameter(key,value)))
		panel.add_child(parameter_status)
		var reset := Button.new(); reset.text = "Reset effect parameters to preset"; panel.add_child(reset)
		reset.pressed.connect(func():
			if ui_current(generation,current): feedback.call(preference_message(select("parameters",{}))))
	if not diagnostics.is_empty():
		var notice := Label.new(); notice.text = "View diagnostic: "+str(diagnostics[-1]); notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; panel.add_child(notice)

func preference_message(result: Dictionary) -> String:
	return "View preference rejected: "+str(result.get("kind","unavailable")) if result.get("application") != "accepted" else "View preference saved." if result.ok else "View preference applied, not saved. Retry Save."
