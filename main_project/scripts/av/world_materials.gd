extends RefCounted
## AV-owned live bindings. Candidates are built completely before assignment.
const Data = preload("res://scripts/data/world_presentation.gd")
const AV = preload("res://scripts/av/replacement_instances.gd")
const SETTING := "graphics/material_preset"
var definitions: RefCounted
var media: RefCounted
var classic: RefCounted
var settings: RefCounted
var selected := "classic"
var notices: Array[String] = []
var _bindings := {} # Mesh instance ID -> binding. The node reference stays weak.
var _revision := 0
var _definitions := {}
var _images := {}
var _content := -1
var _atlas_shaders := {}
var _diffuse_shaders := {}
var _regular_shaders := {}
var _fixed_only := false
var _clock_scope := ""
var _clock_frame := -1
var _elapsed := 0.0
var _billboards: Array = []
var _prune_queued := false
var _applying := false
func dispose() -> void:
	_bindings.clear(); _billboards.clear(); _images.clear(); _definitions.clear(); _atlas_shaders.clear()
	_diffuse_shaders.clear(); _regular_shaders.clear(); _fixed_only = false

# The fixed pool emits no specular light. Preserve the same uniforms, shadows,
# cutouts, maps and sampling in both variants. Cache per shader, never per node.
func _diffuse_shader(regular: Shader) -> Shader:
	if _diffuse_shaders[regular] == null:
		var shader := Shader.new()
		shader.code = regular.code.replace("shader_type spatial;","shader_type spatial; render_mode specular_disabled;")
		_diffuse_shaders[regular] = shader
		_regular_shaders[shader] = regular
	return _diffuse_shaders[regular]

func set_fixed_lights_only(enabled: bool) -> void:
	if _fixed_only == enabled: return
	_fixed_only = enabled
	# Entry and first/last spell light only. Live preset/context changes go
	# through prepare() below and inherit the current lighting immediately.
	for binding: Dictionary in _bindings.values():
		var node: MeshInstance3D = binding.node.get_ref()
		if not is_instance_valid(node) or not node.has_meta("world_palette"): continue
		var material := node.get_surface_override_material(0) as ShaderMaterial
		if material == null: continue
		if enabled and _diffuse_shaders.has(material.shader):
			material.shader = _diffuse_shader(material.shader)
		elif not enabled and _regular_shaders.has(material.shader):
			material.shader = _regular_shaders[material.shader]

func resource_counts() -> Dictionary: return {"bindings":_bindings.size(),"images":_images.size()}
func _queue_prune() -> void:
	# A whole root may exit or reparent synchronously. One detached cleanup
	# covers all its bindings, retaining any nodes that have re-entered.
	if _prune_queued: return
	_prune_queued = true
	_prune_bindings.call_deferred()
func _prune_bindings() -> void:
	_prune_queued = false
	# A reparent can exit/re-enter the tree. Wait until that synchronous operation
	# ends; only dead weak references retire their independent source materials.
	var retained := {}
	for id: int in _bindings:
		var binding: Dictionary = _bindings[id]
		if is_instance_valid(binding.node.get_ref()): retained[id] = binding
	if retained.size() != _bindings.size(): _images.clear()
	_bindings = retained
	_billboards = _billboards.filter(func(reference: WeakRef): return is_instance_valid(reference.get_ref()))
func track_billboards(view: Node) -> void:
	for reference in _billboards:
		if reference.get_ref() == view: return
	_billboards.append(weakref(view))
	if not view.tree_exited.is_connected(_queue_prune): view.tree_exited.connect(_queue_prune)
func presentation_time(seconds: float, gates: RefCounted) -> float:
	if gates == null: return _elapsed
	if gates.session != _clock_scope:
		_clock_scope = gates.session; _elapsed = 0.0; _clock_frame = -1
		_images.clear()
	var frame := Engine.get_process_frames()
	if frame != _clock_frame:
		_clock_frame = frame
		if gates.simulation() and gates.presentation() and is_finite(seconds) and seconds >= 0: _elapsed += seconds
	return _elapsed
func declare_settings(owner: RefCounted) -> void:
	settings = owner
	owner.declare(SETTING,"classic",TYPE_STRING,"live",func(v: String): return Data.E.IDs.valid_id(v))
func definition(id: String, kind: String) -> Dictionary:
	var ticket: int = definitions.content_ticket()
	if ticket < 0: return {"ok":false,"kind":"unpublished_presentation"}
	if ticket != _content: _definitions.clear(); _images.clear(); _content = ticket
	var key := kind+":"+id
	if _definitions.has(key): return _definitions[key].duplicate(true)
	var read: Dictionary = definitions.query(Data.DOMAIN,"catalog",id)
	if not read.ok:
		if read.get("kind") == "missing": _definitions[key] = read
		return read
	if read.record.value.kind != kind: return {"ok":false,"kind":"wrong_presentation_kind"}
	var result := {"ok":true,"value":read.record.value,"provenance":read.record.winner,"content":ticket}
	_definitions[key] = result
	return result.duplicate(true)
func recover_saved() -> Dictionary:
	var id := str(settings.effective.get(SETTING,"classic")) if settings != null else "classic"
	var preset := definition(id,"preset")
	if not preset.ok:
		# Only an absent saved preset recovers. Invalid selected content fails DATA.
		if preset.get("kind") != "missing": return preset
		notices.append("Saved material preset unavailable: "+id+". Using Classic.")
		id = "classic"
	return apply_preset(id)
func token() -> Dictionary: return {"owner":get_instance_id(),"content":definitions.content_ticket(),"revision":_revision,"preset":selected}
func context_update(root: Node, context: Dictionary, expected: Dictionary) -> Dictionary:
	if _applying: return {"ok":false,"kind":"presentation_busy"}
	if not is_instance_valid(root) or not valid_context(context): return {"ok":false,"kind":"invalid_presentation_context"}
	if expected != token(): return {"ok":false,"kind":"stale_presentation"}
	var preset := definition(selected,"preset")
	if not preset.ok: return preset
	var updates: Array = []
	for binding: Dictionary in _bindings.values():
		var node: MeshInstance3D = binding.node.get_ref()
		if not is_instance_valid(node) or (node != root and not root.is_ancestor_of(node)): continue
		var built := prepare(node,binding.originals,context,preset.value)
		if not built.ok: return built
		updates.append({"binding":binding,"node":node,"materials":built.materials})
	if expected != token(): return {"ok":false,"kind":"stale_presentation"}
	for update in updates:
		for index in update.materials.size(): update.node.set_surface_override_material(index,update.materials[index])
		update.binding.context = context.duplicate(true)
	_revision += 1
	return {"ok":true}
func select(id: String) -> Dictionary:
	var applied := apply_preset(id)
	if not applied.ok: return applied.merged({"application":"rejected"})
	if settings == null: return {"ok":true,"application":"accepted"}
	return settings.apply({SETTING:id},func(_values: Dictionary): return true)
func apply_preset(id: String) -> Dictionary:
	if _applying: return {"ok":false,"kind":"presentation_busy"}
	var preset := definition(id,"preset")
	if not preset.ok: return preset
	var before := token()
	var updates: Array = []
	var retained := {}
	var views: Array = []
	var retained_views: Array = []
	for reference in _billboards:
		var view: Node = reference.get_ref()
		if not is_instance_valid(view) or view.scope.is_empty(): continue
		var built: Dictionary = view.preview_preset(preset.value)
		if not built.ok:
			for update in views: update.candidate.root.free()
			return built
		views.append({"view":view,"candidate":built,"token":view.token()})
		retained_views.append(reference)
	for binding: Dictionary in _bindings.values():
		var node: MeshInstance3D = binding.node.get_ref()
		if not is_instance_valid(node): continue
		var built := prepare(node,binding.originals,binding.context,preset.value)
		if not built.ok:
			for update in views: update.candidate.root.free()
			return built
		retained[node.get_instance_id()] = binding
		updates.append({"node":node,"mesh":node.mesh,"materials":built.materials})
	if before != token():
		for update in views: update.candidate.root.free()
		return {"ok":false,"kind":"stale_presentation"}
	_applying = true
	for update in views:
		update.candidate.root.visible = false
		update.view.add_child(update.candidate.root)
	var current := before == token()
	for update in views: current = current and is_instance_valid(update.view) and update.token == update.view.token()
	for update in updates: current = current and is_instance_valid(update.node) and update.node.mesh == update.mesh
	if not current:
		for update in views:
			if is_instance_valid(update.candidate.root): update.candidate.root.free()
		_applying = false
		return {"ok":false,"kind":"stale_presentation"}
	for update in updates:
		for index in update.materials.size(): update.node.set_surface_override_material(index,update.materials[index])
	_bindings = retained
	selected = id; _revision += 1
	for update in views: update.view.publish_preset(update.candidate,id)
	_billboards = retained_views; _applying = false
	return {"ok":true,"preset":id,"bindings":updates.size()}
# Original dry masonry for authored box features. Share just the pixel
# source while it has a consumer. No file I/O, actor RNG or gameplay state.
var _masonry: WeakRef

func bind_exterior_block(node: MeshInstance3D, tint: Array) -> Dictionary:
	var texture: Texture2D = _masonry.get_ref() if _masonry != null else null
	if texture == null:
		var pixels := Image.create(64,64,false,Image.FORMAT_RGB8)
		for y in 64:
			var row := y / 8
			for x in 64:
				var u := (x+row*9)%64
				var stone := (row*7+u/16*11)%13
				var speckle := (x*41+y*89+x*y*13)%29
				var grey := 156+stone*4+speckle
				if y%8 == 7 or u%16 == 15: grey = 63+speckle
				elif y%8 == 0 or u%16 == 0: grey += 18
				elif y%8 == 6 or u%16 == 14: grey -= 26
				pixels.set_pixel(x,y,Color8(grey,grey,grey))
		texture = ImageTexture.create_from_image(pixels)
		_masonry = weakref(texture)
	var material := StandardMaterial3D.new()
	material.albedo_texture = texture
	material.albedo_color = Color(tint[0],tint[1],tint[2])
	material.uv1_scale = Vector3(3,2,1) # BoxMesh lays out its six faces in a 3x2 atlas.
	node.material_override = material
	return bind_root(node,{"space":"exterior"})

func bind_root(root: Node, context: Dictionary = {}, street_floor := false) -> Dictionary:
	if _applying: return {"ok":false,"kind":"presentation_busy"}
	if not is_instance_valid(root) or not valid_context(context): return {"ok":false,"kind":"invalid_presentation_context"}
	var preset := definition(selected,"preset")
	if not preset.ok: return preset
	var updates: Array = []
	var nodes: Array = root.find_children("*","MeshInstance3D",true,false)
	if root is MeshInstance3D: nodes.push_front(root)
	for node: MeshInstance3D in nodes:
		var existing: Dictionary = _bindings.get(node.get_instance_id(),{})
		if not existing.is_empty() and existing.node.get_ref() == node: return {"ok":false,"kind":"already_bound","reason":"Use the scoped context update for an existing material binding."}
		var originals: Array = []
		for surface in node.mesh.get_surface_count():
			var material: Material = node.get_surface_override_material(surface)
			if material == null: material = node.material_override
			if material == null: material = node.mesh.surface_get_material(surface)
			originals.append(material)
		var built := prepare(node,originals,context,preset.value,{},street_floor and node==root)
		if not built.ok: return built
		updates.append({"node":weakref(node),"originals":originals,"context":context.duplicate(true),"materials":built.materials})
	for update in updates:
		var node: MeshInstance3D = update.node.get_ref()
		# Surface overrides must not be hidden by a pre-existing global override.
		node.material_override = null
		for index in update.materials.size(): node.set_surface_override_material(index,update.materials[index])
		update.erase("materials")
		_bindings[node.get_instance_id()] = update
		if not node.tree_exited.is_connected(_queue_prune): node.tree_exited.connect(_queue_prune)
	return {"ok":true}
func prepare(node: MeshInstance3D, originals: Array, context: Dictionary, preset: Dictionary, replacement := {}, street_floor := false) -> Dictionary:
	if node.has_meta("world_palette"):
		var palette: Dictionary = node.get_meta("world_palette") if replacement.is_empty() else replacement
		var built := AV.dungeon_material(palette,preset)
		if not built.ok: return built
		var emission := PackedVector3Array(); emission.resize(128)
		var extent := Vector2i.ONE
		for index in palette.keys.size(): extent = extent.max(Vector2i(int(palette.regions[index].z),int(palette.regions[index].w)))
		var normals: Array[Image] = []
		var use_normals := false
		for index in palette.keys.size():
			normals.append(null)
			var id: String = "surface-"+str(palette.keys[index]).replace("/","-")
			var surface := definition(id,"surface")
			if not surface.ok:
				if surface.get("kind") == "missing": continue
				return surface
			for variant in surface.value.variants:
				if variant.when.has("season"): palette.seasonal_variants = true
			var probe := StandardMaterial3D.new()
			var region: Vector4 = palette.regions[index]
			probe.albedo_texture = ImageTexture.create_from_image(palette.image.get_region(Rect2i(int(region.x),int(region.y),int(region.z),int(region.w))))
			var checked := configure(probe,preset,context.merged({"surface":id},true))
			if not checked.ok: return checked
			emission[index] = Vector3(probe.emission.r,probe.emission.g,probe.emission.b)*probe.emission_energy_multiplier
			if probe.normal_enabled:
				if extent.x*extent.y*palette.keys.size()*4 > 64*1024*1024: return {"ok":false,"kind":"surface_normal_capacity"}
				normals[index] = probe.normal_texture.get_image().duplicate()
				normals[index].resize(extent.x,extent.y,Image.INTERPOLATE_NEAREST)
				use_normals = true
		var use_emission := false
		for value: Vector3 in emission:
			if value != Vector3.ZERO: use_emission = true; break
		var key: String = built.material.shader.code.sha256_text()+str(use_normals)+str(use_emission)
		if not _atlas_shaders.has(key):
			var shader: Shader = built.material.shader.duplicate()
			if use_emission: shader.code = shader.code.replace("varying flat int binding_index;","uniform vec3 surface_emission[128]; varying flat int binding_index;").replace("ROUGHNESS = 1.0;","ROUGHNESS = 1.0; EMISSION = surface_emission[binding_index];")
			if use_normals:
				# Derivative cotangent frame supports original pixel UV geometry,
				# including surfaces without an imported tangent vertex attribute.
				shader.code = shader.code.replace("void fragment()", "uniform sampler2DArray normal_layers : filter_linear_mipmap_anisotropic, repeat_enable; void fragment()")
				shader.code = shader.code.replace("ROUGHNESS = 1.0;", "vec2 map_uv = UV/source_sizes[binding_index]; vec3 dp1 = dFdx(VERTEX); vec3 dp2 = dFdy(VERTEX); vec2 duv1 = dFdx(map_uv); vec2 duv2 = dFdy(map_uv); vec3 p2 = cross(dp2,NORMAL); vec3 p1 = cross(NORMAL,dp1); vec3 t = p2*duv1.x+p1*duv2.x; vec3 b = p2*duv1.y+p1*duv2.y; float inv = inversesqrt(max(max(dot(t,t),dot(b,b)),0.0000001)); vec3 mapped = texture(normal_layers,vec3(map_uv,float(binding_index))).rgb*2.0-1.0; NORMAL = normalize(mat3(t*inv,b*inv,NORMAL)*mapped); ROUGHNESS = 1.0;")
			_atlas_shaders[key] = shader
			# Only specialize our own atlas programs. A replaced surface may
			# still have world_palette metadata but use a third-party shader.
			_diffuse_shaders[shader] = null
		built.material.shader = _diffuse_shader(_atlas_shaders[key]) if _fixed_only else _atlas_shaders[key]
		if use_emission: built.material.set_shader_parameter("surface_emission",emission)
		if use_normals:
			if extent.x*extent.y*normals.size()*4 > 64*1024*1024: return {"ok":false,"kind":"surface_normal_capacity"}
			for index in normals.size():
				if normals[index] == null:
					normals[index] = Image.create(extent.x,extent.y,false,Image.FORMAT_RGBA8); normals[index].fill(Color(0.5,0.5,1,1))
				normals[index].generate_mipmaps()
			var texture := Texture2DArray.new()
			if texture.create_from_images(normals) != OK: return {"ok":false,"kind":"required_normal_unavailable"}
			built.material.set_shader_parameter("normal_layers",texture)
		return {"ok":true,"materials":[built.material]} if built.ok else built
	var materials: Array = []
	for original: Material in originals:
		if original == null: materials.append(null); continue
		# Initial street floors have one immutable albedo per surface.
		# Duplicate the material, leaving the original GPU upload in place.
		# Filtering still creates a private mip chain when selected.
		var material: Material = original.duplicate(not street_floor)
		if material is StandardMaterial3D:
			var result := configure(material,preset,context)
			if not result.ok: return result
		materials.append(material)
	return {"ok":true,"materials":materials}
func configure(material: StandardMaterial3D, preset: Dictionary, context: Dictionary) -> Dictionary:
	material.normal_enabled = preset.normal_maps and material.normal_texture != null
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST if preset.filter == "nearest" else BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if material.albedo_texture != null and preset.filter != "nearest":
		var pixels := material.albedo_texture.get_image()
		if pixels == null: return {"ok":false,"kind":"required_color_unavailable"}
		pixels = pixels.duplicate(); pixels.fix_alpha_edges(); pixels.generate_mipmaps()
		material.albedo_texture = ImageTexture.create_from_image(pixels)
	if context.has("surface"):
		var surface := definition(context.surface,"surface")
		if not surface.ok: return surface
		var effective: Dictionary = surface.value
		var priority := -1
		for rule in surface.value.variants:
			var matches := true
			for key in rule.when: matches = matches and context.get(key) == rule.when[key]
			if matches and rule.priority > priority: effective = rule; priority = rule.priority
		material.emission_enabled = float(effective.energy) > 0
		material.emission = Color(effective.emission[0],effective.emission[1],effective.emission[2])
		material.emission_energy_multiplier = effective.energy
		# Supplied incompatible maps fail even in Classic; absence is optional.
		if not effective.normal.is_empty():
			var image := image(effective.normal)
			if not image.ok: return image
			if material.albedo_texture == null or image.image.get_size() != Vector2i(material.albedo_texture.get_size()): return {"ok":false,"kind":"incompatible_normal_map"}
			if preset.normal_maps:
				var pixels: Image = image.image.duplicate(); pixels.generate_mipmaps()
				material.normal_texture = ImageTexture.create_from_image(pixels); material.normal_enabled = true
	return {"ok":true}
func image(source: Dictionary, alpha_index := -1) -> Dictionary:
	if definitions.content_ticket() < 0: return {"ok":false,"kind":"unpublished_presentation"}
	if not Data.asset(source,false): return {"ok":false,"kind":"invalid_presentation_source"}
	var key := JSON.stringify([definitions.content_ticket(),source,alpha_index],"",true)
	if _images.has(key): return _images[key].duplicate(true)
	var result: Dictionary
	if source.kind == "media":
		if media == null: return {"ok":false,"kind":"media_unavailable"}
		result = media.export_resource(source.provider,source.key,"image",definitions.content_ticket())
	else:
		if classic == null: return {"ok":false,"kind":"classic_unavailable"}
		var decoded: Dictionary
		if source.frame == 0 and source.archive <= 511 and source.record <= 127 and classic.has_method("location_texture"):
			decoded = classic.location_texture(int(source.archive),int(source.record))
		else:
			decoded = classic.read_record("TEXTURE.%03d" % source.archive,{"record":int(source.record),"frame":int(source.frame)})
		if not decoded.ok: return decoded
		var palette: Dictionary = classic.read_record("PAL.PAL",{"record":0,"frame":0})
		if not palette.ok: return palette
		result = preload("res://scripts/av/classic_media_inspector.gd").new().image_pixels(decoded.value,palette.value,alpha_index)
	if not result.ok: return result
	var pixels: Image = result.get("image",result.get("resource",{}).get("image"))
	if pixels == null or pixels.is_empty() or pixels.get_width() > 8192 or pixels.get_height() > 8192: return {"ok":false,"kind":"required_image_unavailable"}
	_images[key] = {"ok":true,"image":pixels,"scale":result.get("scale",Vector2.ZERO),"provenance":result.provenance.duplicate(true)}
	return _images[key].duplicate(true)
static func valid_context(context: Dictionary) -> bool:
	for key in context:
		if key not in ["surface","climate","season","daylight","fog","space"] or not context[key] is String or context[key].is_empty() or context[key].length() > 128: return false
	return true

## Selected exact profiles outrank an author's original-family replacement.
## Otherwise derive the classic static flat from the selected record itself.
func nature_profile(archive: int, record: int, original: int) -> Dictionary:
	var selection: Dictionary = definitions.point_query(Data.DOMAIN,{"op":"nature","archive":archive,"record":record,"original":original})
	if not selection.ok: return selection
	if selection.profile != "":
		var read := definition(selection.profile,"billboard")
		if not read.ok: return read
		return {"ok":true,"id":selection.profile,"value":read.value}
	var source := {"kind":"classic","archive":archive,"record":record,"frame":0}
	var decoded := image(source,0)
	if not decoded.ok: return decoded.merged({"optional":true})
	var size: Vector2 = Vector2(decoded.image.get_size())*(Vector2.ONE+decoded.scale/256.0)*0.025
	if not size.is_finite() or size.x <= 0 or size.y <= 0 or size.x > 64 or size.y > 64:
		return {"ok":false,"reason":"Invalid classic nature size."}
	return {"ok":true,"id":"nature-%d-%d"%[archive,record],"value":{"frames":[source],"durations":[0.2],
		"static_frame":0,"phase":"independent","group":"","size":[size.x,size.y],"pivot":[0.5,1.0],
		"alpha":"cutout","facing":"fixed-y","independent":false,"shadows":false}}
