extends Node3D
## Decorative-only elapsed clock. Placement owners supply stable IDs/anchors.
const Data = preload("res://scripts/data/world_presentation.gd")
var resources: RefCounted
var gates: RefCounted
var scope := ""
var elapsed := 0.0
var _generation := 0
var _instances := {}
var _root: Node3D
var _prepared := {}
var _profiles := {}
var _origin := Vector3.ZERO
var _batches := {}
var _last_preset := ""
var _camera := Vector3(0,0,1)
var _camera_basis := Basis.IDENTITY
var measure_submissions := false # Focused diagnostics; latest draw only, no SAVE.
var submission_counts := {}
var _submitted_view := [] # Last camera/up/origin inputs, released with bindings.
var _visibility_dirty := {} # Pending current visibility only; consumed by render.
func begin(session: String) -> void:
	retire_scope(scope)
	scope = session; elapsed = 0.0; _generation += 1
func retire_scope(session: String) -> void:
	if session != scope: return
	_generation += 1; _instances.clear(); _prepared.clear(); _profiles.clear(); _batches.clear()
	if is_instance_valid(_root): _root.free()
	_root = null; scope = ""; elapsed = 0.0
	submission_counts.clear()
	_submitted_view.clear()
	_visibility_dirty.clear()
func token() -> Dictionary: return {"instance":get_instance_id(),"session":scope,"generation":_generation,"settings":resources.token()}
static func offset(id: String, profile: String, count: int) -> int:
	# Stable SHA-256 prefix, independent of engine hash versions and gameplay RNG.
	return int((id+"\n"+profile).sha256_text().substr(0,7).hex_to_int()) % count
static func frame(value: Dictionary, seconds: float, id: String, profile: String) -> int:
	if value.static_frame >= 0: return int(value.static_frame)
	var total := 0.0
	for duration in value.durations: total += float(duration)
	var phase := 0.0
	if value.phase == "independent":
		for index in offset(id,profile,value.frames.size()): phase += float(value.durations[index])
	var at := fposmod(seconds+phase,total)
	var end := 0.0
	for index in value.durations.size():
		end += float(value.durations[index])
		if at < end: return index
	return 0

## Immutable DATA timing and stable phase need preparation only once per binding.
static func frame_clock(value: Dictionary, id: String, profile: String) -> Dictionary:
	var ends := PackedFloat64Array(); var total := 0.0; var phase := 0.0
	for duration in value.durations: total += float(duration); ends.append(total)
	if value.phase == "independent":
		for index in offset(id,profile,value.frames.size()): phase += float(value.durations[index])
	return {"ends":ends,"total":total,"phase":phase,"static":int(value.static_frame)}
static func clock_frame(clock: Dictionary, seconds: float) -> int:
	if clock.static >= 0: return clock.static
	var at := fposmod(seconds+float(clock.phase),float(clock.total))
	for index in clock.ends.size():
		if at < clock.ends[index]: return index
	return 0
func prepare(placements: Array, expected: Dictionary) -> Dictionary:
	if expected != token() or scope.is_empty(): return {"ok":false,"kind":"stale_presentation"}
	_generation += 1
	_prepared.clear()
	expected = token()
	if placements.size() > 4096: return {"ok":false,"kind":"billboard_capacity"}
	var instances := {}
	var profiles := {}
	for placement in placements:
		if not Data.E.keys(placement,["id","profile","anchor"]) or not Data.E.IDs.valid_id(placement.id) or instances.has(placement.id) or not placement.anchor is Vector3 or not placement.anchor.is_finite(): return {"ok":false,"kind":"invalid_billboard_placement"}
		if not profiles.has(placement.profile):
			var profile: Dictionary = resources.definition(placement.profile,"billboard")
			if not profile.ok: return profile
			var images: Array = []
			var receipts: Array = []
			var extent := Vector2i.ONE
			for source in profile.value.frames:
				var decoded: Dictionary = resources.image(source,0)
				if not decoded.ok: return decoded.merged({"placement":placement.id,"profile":placement.profile})
				images.append(decoded.image); receipts.append(decoded.provenance)
				extent = extent.max(decoded.image.get_size())
			if extent.x*extent.y*images.size()*4 > 64*1024*1024: return {"ok":false,"kind":"billboard_texture_capacity"}
			profiles[placement.profile] = {"value":profile.value,"images":images,"extent":extent,"provenance":receipts}
		instances[placement.id] = {"profile":placement.profile,"anchor":placement.anchor,"frame":0,"visible":true}
	if expected != token(): return {"ok":false,"kind":"stale_presentation"}
	_prepared = {"token":expected.duplicate(true),"instances":instances,"profiles":profiles}
	return {"ok":true,"token":expected.duplicate(true),"count":instances.size()}
func commit(expected: Dictionary, independent := false) -> Dictionary:
	if expected != token() or _prepared.get("token") != expected: return {"ok":false,"kind":"stale_presentation"}
	var candidate := build(_prepared.instances,_prepared.profiles,independent)
	if not candidate.ok: return candidate
	if expected != token(): candidate.root.free(); return {"ok":false,"kind":"stale_presentation"}
	candidate.root.visible = false
	add_child(candidate.root)
	if expected != token() or not is_instance_valid(candidate.root):
		if is_instance_valid(candidate.root): candidate.root.free()
		return {"ok":false,"kind":"stale_presentation"}
	var old := _root
	_root = candidate.root; _instances = candidate.instances; _profiles = _prepared.profiles; _batches = candidate.batches
	_submitted_view = []; _visibility_dirty.clear()
	render(_camera,_camera_basis)
	_root.visible = true
	if is_instance_valid(old): old.free()
	_prepared.clear(); _generation += 1; _last_preset = resources.selected
	resources.track_billboards(self)
	return {"ok":true}
func preview_preset(preset: Dictionary) -> Dictionary:
	return build(_instances,_profiles,false,preset)
func publish_preset(candidate: Dictionary, id: String) -> void:
	var old := _root
	_root = candidate.root; _instances = candidate.instances; _batches = candidate.batches
	_submitted_view = []; _visibility_dirty.clear()
	_last_preset = id; _generation += 1
	render(_camera,_camera_basis)
	_root.visible = true
	if is_instance_valid(old): old.free()
func build(instances: Dictionary, profiles: Dictionary, force_independent: bool, selected_preset: Dictionary = {}) -> Dictionary:
	var root := Node3D.new()
	var result := instances.duplicate(true)
	var batches := {}
	var counts := {}
	for instance in instances.values(): counts[instance.profile] = int(counts.get(instance.profile,0))+1
	var preset: Dictionary = {"ok":true,"value":selected_preset} if not selected_preset.is_empty() else resources.definition(resources.selected,"preset")
	if not preset.ok: root.free(); return preset
	for id in result:
		var instance: Dictionary = result[id]
		var profile: Dictionary = profiles[instance.profile]
		var value: Dictionary = profile.value
		instance.frame_clock = frame_clock(value,id,instance.profile)
		instance.drawn_frame = -1
		var independent: bool = force_independent or value.independent or value.alpha == "blend"
		if independent:
			var sprite := Sprite3D.new()
			sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y if value.facing == "fixed-y" else BaseMaterial3D.BILLBOARD_ENABLED
			sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD if value.alpha == "cutout" else SpriteBase3D.ALPHA_CUT_DISABLED
			sprite.alpha_scissor_threshold = 0.5; sprite.shaded = false; sprite.double_sided = true
			sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if value.shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST if preset.value.filter == "nearest" else BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			var textures: Array = []
			for image: Image in profile.images:
				var pixels: Image = image.duplicate()
				if preset.value.filter != "nearest": pixels.fix_alpha_edges(); pixels.generate_mipmaps()
				textures.append(ImageTexture.create_from_image(pixels))
			instance.sprite = sprite; instance.textures = textures; instance.path = "independent"
			root.add_child(sprite)
		else:
			if not batches.has(instance.profile):
				var images: Array[Image] = []
				for image: Image in profile.images:
					var pixels: Image = image.duplicate()
					pixels.resize(profile.extent.x,profile.extent.y,Image.INTERPOLATE_NEAREST)
					if preset.value.filter != "nearest": pixels.fix_alpha_edges(); pixels.generate_mipmaps()
					images.append(pixels)
				var texture := Texture2DArray.new()
				if texture.create_from_images(images) != OK: root.free(); return {"ok":false,"kind":"billboard_texture_unavailable"}
				var shader := Shader.new()
				var filtering := "filter_nearest" if preset.value.filter == "nearest" else "filter_linear_mipmap_anisotropic"
				shader.code = "shader_type spatial; render_mode unshaded, cull_disabled; uniform sampler2DArray frames : source_color, "+filtering+", repeat_disable; varying flat float frame; void vertex() { frame = INSTANCE_CUSTOM.x; } void fragment() { vec4 pixel = texture(frames,vec3(UV,frame)); if (pixel.a < 0.5) { discard; } ALBEDO = pixel.rgb; }"
				var material := ShaderMaterial.new(); material.shader = shader; material.set_shader_parameter("frames",texture)
				var mesh := QuadMesh.new(); mesh.size = Vector2(value.size[0],value.size[1]); mesh.center_offset = Vector3((0.5-value.pivot[0])*value.size[0],(value.pivot[1]-0.5)*value.size[1],0)
				mesh.material = material
				var multi := MultiMesh.new(); multi.transform_format = MultiMesh.TRANSFORM_3D; multi.use_custom_data = true; multi.mesh = mesh
				multi.instance_count = counts[instance.profile]
				var node := MultiMeshInstance3D.new(); node.multimesh = multi; root.add_child(node)
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if value.shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				batches[instance.profile] = {"node":node,"next":0}
			instance.batch = batches[instance.profile].node; instance.index = batches[instance.profile].next; instance.path = "batch"
			batches[instance.profile].next += 1
	return {"ok":true,"root":root,"instances":result,"batches":batches}
func rebatch(independent: bool) -> Dictionary:
	_prepared = {"token":token(),"instances":_instances,"profiles":_profiles}
	return commit(token(),independent)
func shift_origin(origin: Vector3) -> bool:
	if not origin.is_finite(): return false
	_origin = origin
	return true
func set_culled(id: String, culled: bool) -> void:
	if not _instances.has(id): return
	var visible := not culled
	if _instances[id].visible == visible: return
	_instances[id].visible = visible
	_visibility_dirty[id] = true
func advance(seconds: float) -> bool:
	if not is_finite(seconds) or seconds < 0 or scope.is_empty(): return false
	# Decorative loops freeze under pause/suspension and presentation holds. They
	# never scale with accelerated gameplay time or receive COMBAT callbacks.
	if gates != null and (not gates.simulation() or not gates.presentation()): return false
	elapsed += seconds
	return true
func render(camera: Vector3, camera_basis: Basis) -> void:
	if measure_submissions: submission_counts = {"positions":0,"visibility":0,"transforms":0,"frames":0}
	_camera = camera; _camera_basis = camera_basis
	var camera_facing := camera_basis.orthonormalized()
	var up := (global_basis.inverse()*Vector3.UP).normalized() if is_inside_tree() else Vector3.UP
	var view := [camera,camera_basis,up,_origin]
	var first_draw := _submitted_view.is_empty()
	var origin_changed: bool = first_draw or _submitted_view[3] != _origin
	var view_changed := view != _submitted_view
	_submitted_view = view
	# A visibility callback can enqueue another current change during submission;
	# keep that new work for the next draw instead of clearing it at return.
	var visibility_dirty := _visibility_dirty; _visibility_dirty = {}
	for id in _instances:
		var instance: Dictionary = _instances[id]
		var value: Dictionary = _profiles[instance.profile].value
		instance.frame = clock_frame(instance.frame_clock,elapsed)
		var changed_frame: bool = instance.drawn_frame != instance.frame
		var position: Vector3 = instance.anchor-_origin
		if instance.path == "independent":
			var sprite: Sprite3D = instance.sprite
			if origin_changed:
				sprite.position = position
				if measure_submissions: submission_counts.positions += 1
			if first_draw or visibility_dirty.has(id):
				sprite.visible = instance.visible
				if measure_submissions: submission_counts.visibility += 1
			if changed_frame:
				if measure_submissions: submission_counts.frames += 1
				sprite.texture = instance.textures[instance.frame]
				var pixels := sprite.texture.get_size()
				sprite.pixel_size = value.size[1]/pixels.y
				sprite.scale = Vector3(value.size[0]/pixels.x/sprite.pixel_size,1,1)
				sprite.offset = Vector2((0.5-value.pivot[0])*pixels.x,(value.pivot[1]-0.5)*pixels.y)
		else:
			if view_changed or visibility_dirty.has(id):
				var basis := camera_facing
				if value.facing == "fixed-y":
					var toward := camera-position
					toward -= up*toward.dot(up)
					basis = Basis.looking_at(-toward.normalized(),up) if toward.length_squared() > 0.000001 else Basis.IDENTITY
				if not instance.visible: basis = basis.scaled(Vector3.ZERO)
				var transform := Transform3D(basis,position)
				instance.batch.multimesh.set_instance_transform(instance.index,transform)
				if measure_submissions: submission_counts.transforms += 1
			if changed_frame:
				instance.batch.multimesh.set_instance_custom_data(instance.index,Color(instance.frame,0,0,1))
				if measure_submissions: submission_counts.frames += 1
		instance.drawn_frame = instance.frame
func _process(delta: float) -> void:
	if scope.is_empty(): return
	# One service clock per CORE session, shared even by blocks loaded later.
	elapsed = resources.presentation_time(delta,gates)
	if resources.selected != _last_preset: rebatch(false)
	var camera := preload("res://scripts/av/view_camera.gd").resolve(get_viewport())
	if camera != null: render(to_local(camera.global_position),global_basis.inverse()*camera.global_basis)
func projection(id: String) -> Dictionary:
	if not _instances.has(id): return {"ok":false,"kind":"missing_billboard"}
	var instance: Dictionary = _instances[id]
	return {"ok":true,"id":id,"profile":instance.profile,"anchor":instance.anchor,"frame":instance.frame,"path":instance.path,"provenance":_profiles[instance.profile].provenance.duplicate(true)}
