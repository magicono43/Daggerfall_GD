extends Node3D
## Decorative-only elapsed clock. Placement owners supply stable IDs/anchors.
const Data = preload("res://scripts/data/world_presentation.gd")
const Cutout = preload("res://scripts/av/billboard_cutout.gd")
const BATCH := """
uniform sampler2DArray frames : source_color, %s, repeat_disable;
varying flat float frame;
void vertex() {
	frame = INSTANCE_CUSTOM.x;
}
void fragment() {
	vec4 pixel = texture(frames, vec3(UV, frame));
	%s
	ALBEDO = pixel.rgb;
}"""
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
var _submitted_view := [] # Last local up/origin, released with bindings.
var _fixed: Array[Dictionary] = []
var _full: Array[Dictionary] = []
var _sprites: Array[Dictionary] = []
var _loops: Array[Dictionary] = []
var _visibility_dirty := {} # Current visibility and batched transform changes, consumed by render.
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
	_fixed.clear(); _full.clear(); _sprites.clear(); _loops.clear()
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
func prepare(placements: Array, expected: Dictionary, nature := {}) -> Dictionary:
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
			var profile: Dictionary = nature[placement.profile] if nature.has(placement.profile) else resources.definition(placement.profile,"billboard")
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
			profiles[placement.profile].lit = nature.has(placement.profile) and not profile.value.get("nature_unlit",false)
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
	_profiles = _prepared.profiles
	_publish(candidate,is_same(_instances,_prepared.instances))
	_prepared.clear(); _generation += 1; _last_preset = resources.selected
	resources.track_billboards(self)
	return {"ok":true}
func preview_preset(preset: Dictionary) -> Dictionary:
	return build(_instances,_profiles,false,preset)
func publish_preset(candidate: Dictionary, id: String) -> void:
	_last_preset = id; _generation += 1
	_publish(candidate,true)

func _publish(candidate: Dictionary, replacing_view: bool) -> void:
	# Preserve current placement and visibility across view replacement.
	if replacing_view:
		for id in candidate.instances:
			candidate.instances[id].visible = _instances[id].visible
			candidate.instances[id].anchor = _instances[id].anchor
	var old := _root
	_root = candidate.root; _instances = candidate.instances; _batches = candidate.batches
	_submitted_view = []; _visibility_dirty.clear()
	_index_bindings()
	render(_camera,_camera_basis)
	_root.visible = true
	if is_instance_valid(old): old.free()

# Main-thread batches share only immutable shader code. Filter/shadow/lighting
# combinations do not depend on a profile, preset ID, content epoch or texture.
# Materials own the shader lifetime, including across a staged replacement.
static var _batch_shaders := {}

static func _batch_shader(nearest: bool, shadows: bool, lit := false) -> Shader:
	var variant := int(nearest) + 2 * int(shadows) + 4 * int(lit)
	if _batch_shaders.has(variant):
		var existing: Shader = _batch_shaders[variant].get_ref()
		if existing != null: return existing
	var filtering := "filter_nearest" if nearest else "filter_linear_mipmap_anisotropic"
	var source: String
	if shadows:
		# Keep the opaque cutout path for profiles that cast silhouette shadows.
		source = "shader_type spatial; render_mode unshaded, cull_disabled;" + BATCH % [filtering,"if (pixel.a < 0.5) { discard; }"]
	else:
		source = Cutout.DOUBLE_SIDED + BATCH % [filtering,Cutout.COVERAGE]
	var shader := Shader.new()
	shader.code = Cutout.lit(source) if lit else source
	_batch_shaders[variant] = weakref(shader)
	return shader

static func _batch_material(texture: Texture2DArray, nearest: bool, shadows: bool, lit := false) -> ShaderMaterial:
	var shader := _batch_shader(nearest,shadows,lit)
	var material := ShaderMaterial.new() if shadows else Cutout.material(shader)
	if shadows: material.shader = shader
	material.set_shader_parameter("frames",texture)
	return material

func build(instances: Dictionary, profiles: Dictionary, force_independent: bool, selected_preset: Dictionary = {}) -> Dictionary:
	var root := Node3D.new()
	var result := {}
	var batches := {}
	var counts := {}
	for instance in instances.values(): counts[instance.profile] = int(counts.get(instance.profile,0))+1
	var preset: Dictionary = {"ok":true,"value":selected_preset} if not selected_preset.is_empty() else resources.definition(resources.selected,"preset")
	if not preset.ok: root.free(); return preset
	for id in instances:
		# Rebuild from the logical placement alone, never old GPU/node handles.
		var placement: Dictionary = instances[id]
		var instance := {"profile":placement.profile,"anchor":placement.anchor,"visible":placement.visible,"frame":0}
		result[id] = instance
		var profile: Dictionary = profiles[instance.profile]
		var value: Dictionary = profile.value
		instance.frame_clock = frame_clock(value,id,instance.profile)
		var independent: bool = force_independent or value.independent or value.alpha == "blend"
		if independent:
			var sprite := Sprite3D.new()
			sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y if value.facing == "fixed-y" else BaseMaterial3D.BILLBOARD_ENABLED
			sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD if value.alpha == "cutout" else SpriteBase3D.ALPHA_CUT_DISABLED
			sprite.alpha_scissor_threshold = 0.5; sprite.shaded = profile.get("lit",false); sprite.double_sided = true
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
				var material := _batch_material(texture,preset.value.filter=="nearest",value.shadows,profile.get("lit",false))
				var mesh := QuadMesh.new(); mesh.size = Vector2(value.size[0],value.size[1]); mesh.center_offset = Vector3((0.5-value.pivot[0])*value.size[0],(value.pivot[1]-0.5)*value.size[1],0)
				mesh.material = material
				var multi := MultiMesh.new(); multi.transform_format = MultiMesh.TRANSFORM_3D; multi.use_custom_data = true; multi.mesh = mesh
				multi.instance_count = counts[instance.profile]
				var node := MultiMeshInstance3D.new(); node.multimesh = multi; root.add_child(node)
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if value.shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				batches[instance.profile] = {"node":node,"next":0}
			instance.batch = batches[instance.profile].node; instance.index = batches[instance.profile].next; instance.path = "batch"
			instance.multi = instance.batch.multimesh
			batches[instance.profile].next += 1
	return {"ok":true,"root":root,"instances":result,"batches":batches}
func rebatch(independent: bool) -> Dictionary:
	_prepared = {"token":token(),"instances":_instances,"profiles":_profiles}
	return commit(token(),independent)
func shift_origin(origin: Vector3) -> bool:
	if not origin.is_finite(): return false
	_origin = origin
	return true
## LOC remains authoritative for moving objects. Keep the logical anchor
## through preset changes, without invalidating unrelated batch members.
func move_anchor(id: String, anchor: Vector3) -> bool:
	if not anchor.is_finite() or not _instances.has(id): return false
	var instance: Dictionary = _instances[id]
	if instance.anchor == anchor: return true
	instance.anchor = anchor
	if instance.path == "independent":
		instance.sprite.position = anchor-_origin
	else:
		_visibility_dirty[id] = true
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
# Only the current binding owns these lists. Group equal clocks by profile and
# exact phase so independent placement offsets still use the original timeline.
func _index_bindings() -> void:
	_fixed.clear(); _full.clear(); _sprites.clear(); _loops.clear()
	var groups := {}
	for instance: Dictionary in _instances.values():
		if instance.path == "independent": _sprites.append(instance)
		elif _profiles[instance.profile].value.facing == "fixed-y": _fixed.append(instance)
		else: _full.append(instance)
		var clock: Dictionary = instance.frame_clock
		if clock.static >= 0: continue
		var key := [instance.profile,clock.phase]
		if not groups.has(key):
			var group := {"clock":clock,"frame":-1,"members":[]}
			groups[key] = group
			_loops.append(group)
		groups[key].members.append(instance)

func _submit_frame(instance: Dictionary, index: int) -> void:
	instance.frame = index
	if instance.path == "independent":
		var value: Dictionary = _profiles[instance.profile].value
		var sprite: Sprite3D = instance.sprite
		sprite.texture = instance.textures[index]
		var pixels := sprite.texture.get_size()
		sprite.pixel_size = value.size[1]/pixels.y
		sprite.scale = Vector3(value.size[0]/pixels.x/sprite.pixel_size,1,1)
		sprite.offset = Vector2((0.5-value.pivot[0])*pixels.x,(value.pivot[1]-0.5)*pixels.y)
	else:
		instance.multi.set_instance_custom_data(instance.index,Color(index,0,0,1))
	if measure_submissions: submission_counts.frames += 1

func _face_fixed(instance: Dictionary, camera: Vector3, up: Vector3) -> void:
	var position: Vector3 = instance.anchor-_origin
	var toward := camera-position
	toward -= up*toward.dot(up)
	var basis := Basis.looking_at(-toward.normalized(),up) if toward.length_squared() > 0.000001 else Basis.IDENTITY
	if not instance.visible: basis = basis.scaled(Vector3.ZERO)
	var multi: MultiMesh = instance.multi
	multi.set_instance_transform(instance.index,Transform3D(basis,position))
	if measure_submissions: submission_counts.transforms += 1

func _face_camera(instance: Dictionary, facing: Basis) -> void:
	if not instance.visible: facing = facing.scaled(Vector3.ZERO)
	instance.multi.set_instance_transform(instance.index,Transform3D(facing,instance.anchor-_origin))
	if measure_submissions: submission_counts.transforms += 1

func render(camera: Vector3, camera_basis: Basis) -> void:
	if measure_submissions: submission_counts = {"positions":0,"visibility":0,"transforms":0,"frames":0}
	var first := _submitted_view.is_empty()
	var up := (global_basis.inverse()*Vector3.UP).normalized() if not _fixed.is_empty() and is_inside_tree() else Vector3.UP
	var moved: bool = first or _submitted_view[1] != _origin
	var fixed_changed: bool = moved or _camera != camera or _submitted_view[0] != up
	var full_changed := moved or _camera_basis != camera_basis
	_camera = camera; _camera_basis = camera_basis
	_submitted_view = [up,_origin]
	# Detach before native writes. A visibility callback may enqueue new work.
	var dirty := _visibility_dirty
	_visibility_dirty = {}
	if first:
		for instance: Dictionary in _instances.values():
			if instance.frame_clock.static >= 0: _submit_frame(instance,instance.frame_clock.static)
	for group in _loops:
		var index := clock_frame(group.clock,elapsed)
		if group.frame == index: continue
		group.frame = index
		for instance: Dictionary in group.members: _submit_frame(instance,index)
	if moved:
		for instance in _sprites:
			instance.sprite.position = instance.anchor-_origin
			if measure_submissions: submission_counts.positions += 1
	if fixed_changed:
		for instance in _fixed: _face_fixed(instance,camera,up)
	var facing := camera_basis.orthonormalized() if not _full.is_empty() else Basis.IDENTITY
	if full_changed:
		for instance in _full: _face_camera(instance,facing)
	if first:
		for instance in _sprites:
			instance.sprite.visible = instance.visible
			if measure_submissions: submission_counts.visibility += 1
	for id in dirty:
		var instance: Dictionary = _instances[id]
		if instance.path == "independent":
			instance.sprite.visible = instance.visible
			if measure_submissions: submission_counts.visibility += 1
		elif _profiles[instance.profile].value.facing == "fixed-y":
			if not fixed_changed: _face_fixed(instance,camera,up)
		elif not full_changed: _face_camera(instance,facing)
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
