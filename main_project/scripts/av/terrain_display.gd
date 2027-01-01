extends RefCounted
## One exterior's AV resources. Vertex assignments use the same addresses
## as the collision lattice. Neither material names nor art imply traction.
const COLORS := {"green":Color.WHITE,"ocean":Color.WHITE,"sand":Color.WHITE,
	"stone":Color.WHITE,"winter":Color(0.82,0.95,1.32),"amber":Color(1.48,0.88,0.46)}
const BANK := {"open-water":1.0,"grass-bank":1.2,"rock-bank":1.8,"beach":1.35}
const TURN := [Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]
const GROUND := """shader_type spatial;
render_mode specular_disabled;
uniform sampler2D bed : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D shore : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D meadow : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D stone : source_color, filter_nearest_mipmap, repeat_enable;
uniform bool coastal_snow = false;
uniform sampler2D tile_map : filter_nearest, repeat_disable;
uniform sampler2D tileset : source_color, filter_nearest_mipmap, repeat_disable;
uniform bool has_transitions = false;
varying vec4 weights;
void vertex() {
	weights = CUSTOM0;
}
vec3 meadow_color(vec2 uv, vec2 dx, vec2 dy) {
	vec3 grass;
	if (coastal_snow) {
		// Shift the dark patch gradually so it doesn't line up in rows.
		// Both phase and detail repeat exactly across a 128-tile cell.
		vec2 phase = (uv * 3.0 + uv.yx * 7.0) * (TAU / 32.0);
		vec2 patch_uv = uv + 0.22 * sin(phase);
		vec3 patch_color = textureGrad(meadow, patch_uv, dx, dy).rgb;
		const mat2 detail = mat2(vec2(4.0, 1.5), vec2(-1.5, 4.0));
		vec3 grain = textureGrad(meadow, detail * uv, detail * dx, detail * dy).rgb;
		// Reserve the dark marks for the coarse layer. Use the tile's
		// own average under the fine snow instead of repeating tiny tufts.
		vec3 mean = textureLod(meadow, vec2(0.5), 6.0).rgb;
		const vec3 luma = vec3(0.2126, 0.7152, 0.0722);
		// At grazing angles the fine layer's tufts merge into dotted bands.
		// Fade that layer to its mean over footprints of 1 to 3 base texels.
		float footprint = max(dot(dx, dx), dot(dy, dy)) * (64.0 * 64.0);
		float fine = 1.0 - smoothstep(1.0, 9.0, footprint);
		grain = mix(mean, grain, fine * smoothstep(0.31, 0.50, dot(grain, luma)));
		grass = mix(patch_color, grain, 0.8);
		grass = mix(vec3(dot(grass, luma)), grass, 0.60) * 0.72;
	} else {
		grass = textureGrad(meadow, uv, dx, dy).rgb;
	}
	return grass;
}
void fragment() {
	vec4 w = max(weights, vec4(0.0));
	w /= max(dot(w, vec4(1.0)), 0.0001);
	vec2 axis = abs(UV2.x) >= abs(UV2.y) ? vec2(sign(UV2.x), 0.0) : vec2(0.0, sign(UV2.y));
	vec2 uv = vec2(dot(UV, axis), dot(UV, vec2(-axis.y, axis.x)));
	// Take derivatives before the discrete quarter turn. Scale the footprint
	// by 2^(-0.5) to match DFU's half-level bias on square ground records.
	vec2 dx = dFdx(UV) * 0.70710678;
	vec2 dy = dFdy(UV) * 0.70710678;
	// A byte packs the atlas column/row and two quarter-turn bits.
	// Keeping this path in floating point avoids varying integer division.
	float code = floor(textureLod(tile_map, UV / 128.0, 0.0).r * 255.0 + 0.5);
	float layer = mod(code, 16.0);
	vec2 origin = vec2(mod(layer, 4.0), floor(layer * 0.25));
	vec2 local = fract(UV);
	float turns = floor(code / 16.0);
	local = mix(local, vec2(1.0-local.y, local.x), mod(turns, 2.0));
	local = mix(local, 1.0-local, step(2.0, turns));
	// Clamp to one texel per slot before the atlas mips start to mix.
	float footprint = max(dot(dx,dx),dot(dy,dy))*4096.0;
	float lod = 0.5 * log2(clamp(footprint, 1.0, 4096.0));
	vec3 tile = textureLod(tileset, (origin+min(local,vec2(0.99999)))*0.25, lod).rgb;
	vec3 grass = meadow_color(uv, dx, dy);
	if (coastal_snow) {
		float light = dot(tile,vec3(0.2126,0.7152,0.0722));
		float snow = smoothstep(0.25,0.50,light) * step(7.0,layer);
		tile = mix(tile, mix(vec3(light),tile,0.60)*0.72, snow);
		tile = mix(tile, grass, 1.0-step(0.5,abs(layer-2.0)));
	}
	vec3 layers = textureGrad(bed, uv, dx, dy).rgb * w.x + textureGrad(shore, uv, dx, dy).rgb * w.y
		+ grass * w.z + textureGrad(stone, uv, dx, dy).rgb * w.w;
	vec3 base = mix(layers, tile, float(has_transitions)*(1.0-step(254.5,code)));
	ALBEDO = base * COLOR.rgb * 2.0;
	ROUGHNESS = 1.0;
}"""
# Decoded RGBA8, TEXTURE.403 record 2 with stock PAL.PAL. Preserve replacement art.
const COASTAL_SNOW := "4fe36dca936e65f878c2e3b209f586c149b3bd19f5273fc82c8b5f806d786204"
const TILESET := preload("res://scripts/world/terrain_tiles.gd").RECORDS
const NAMES := ["bed","shore","meadow","stone"]
var water := _water_material()
const Foliage = preload("res://scripts/av/terrain_foliage.gd")
var _foliage := Shader.new()
var _profile_cutouts := {}
var _distant := Shader.new()
var _shader: Shader
var _av: RefCounted
var _season := ""
var _palette := {}
var _options := {}
var _banks := {}
var _ground_images := {}
var _meshes := {}
var _pending := {}
var failure := ""
var _records := []
var _ticket := -1
var metrics := {}

# Only immutable code is shared. Tile bindings, textures and the water
# material remain private to each view. No cached reference keeps it alive.
static var _shared_ground: WeakRef

static func _ground_shader() -> Shader:
	var shader: Shader = _shared_ground.get_ref() if _shared_ground != null else null
	if shader == null:
		shader = Shader.new()
		shader.code = GROUND
		_shared_ground = weakref(shader)
	return shader

static func _water_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.18,0.37,0.48,0.82)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = 0.28
	return material

# On a cold D3D12 restore, request these variants before layout assembly
# so the renderer can compile while the CPU builds the destination. Godot
# shares the StandardMaterial3D shader for matching feature flags.
static func prepare_restore(av: RefCounted) -> Array:
	if av == null or DisplayServer.get_name()=="headless" or RenderingServer.get_current_rendering_driver_name()!="d3d12": return []
	var preset: Dictionary = av.definition(av.selected,"preset")
	if not preset.ok: return []
	var boards := preload("res://scripts/av/world_billboards.gd")
	var placed := boards._batch_shader(preset.value.filter=="nearest",false,true)
	var ground := _ground_shader()
	var surface := _water_material()
	placed.get_rid()
	ground.get_rid()
	surface.get_rid()
	return [placed,ground,surface]

func configure(av: RefCounted, options: Dictionary, season: String) -> void:
	_av = av
	_options = options
	_season = season
	_shader = _ground_shader()
	_foliage.code = Foliage.Cutout.lit(Foliage.SOURCE)
	_distant.code = Foliage.Cutout.lit(Foliage.DISTANT)
	if av == null: return
	_ticket = av.definitions.content_ticket()
	_records = options.get("nature_border",[])
	# PH's stock perimeter list belongs to the bounded host. The wilderness
	# draws from the climate's entire archive. Honor custom border lists.
	if options.get("seasonal",false) and (_records.is_empty() or (_options.get("nature_archive",0)==504 and PackedInt32Array(_records)==PackedInt32Array([12,17,11,18,15,25,16,17,15,12,11,25,18]))):
		_records = range(1,32)

## Each visible cell has an immutable R8 tile map. Its material borrows
## the bank's textures. Staging and cancellation never write into live maps.
func bind_tiles(bank: Dictionary, detail: RefCounted) -> ShaderMaterial:
	if _av==null or detail==null or not detail.classic_ground: return null
	var map := Image.create_from_data(128,128,false,Image.FORMAT_R8,detail.tiles)
	var material := ShaderMaterial.new()
	material.shader = _shader
	material.set_shader_parameter("tile_map",ImageTexture.create_from_image(map))
	_ground_params(material,_ground_images[bank.selection.ground],true)
	bank.mapped[material] = true
	return material

func _ground_params(material: ShaderMaterial, images: Dictionary, mapped: bool) -> void:
	for i in 4: material.set_shader_parameter(NAMES[i],images.textures[i])
	material.set_shader_parameter("coastal_snow",images.coastal_snow)
	if mapped:
		material.set_shader_parameter("tileset",images.tileset)
		material.set_shader_parameter("has_transitions",images.tileset!=null)

## Four originals, three transition families and their saddles. Power-of-two
## slots keep every level up to 1x1 independent with nearest sampling.
func _tileset(archive: int) -> ImageTexture:
	if archive not in [2,102,103,302,303,402,403]: return null
	var atlas := Image.create_empty(256,256,false,Image.FORMAT_RGBA8)
	for i in TILESET.size():
		var decoded: Dictionary = _av.image({"kind":"classic","archive":archive,"record":TILESET[i],"frame":0})
		if not decoded.ok or decoded.image.get_size()!=Vector2i(64,64): return null
		atlas.blit_rect(decoded.image,Rect2i(0,0,64,64),Vector2i(i%4,i>>2)*64)
	if atlas.generate_mipmaps()!=OK: return null
	_count("transition_uploads")
	return ImageTexture.create_from_image(atlas)

func _count(key: String, n := 1) -> void:
	if not metrics.is_empty(): metrics[key] = metrics.get(key,0)+n

func acquire(climate: String, region: String) -> Dictionary:
	var key := climate+"|"+region
	if not _banks.has(key):
		var context := {"op":"exterior","climate":climate,"region":region}
		if _av != null and _options.get("seasonal",false):
			var read: Dictionary = _av.definitions.query("geography.inputs",climate.get_slice("#",0),climate.get_slice("#",1))
			if not read.ok: return read
			context.category = read.record.value.data.category
		var material := ShaderMaterial.new()
		material.shader = _shader
		var bank := {"key":key,"context":context,"material":material,"users":0,"mapped":{},"trees":{},"combined":QuadMesh.new(),"distant":ShaderMaterial.new(),"omissions":{},"selection":{}}
		var prepared := _prepare(bank,_season)
		if not prepared.ok:
			_prune()
			return prepared
		_banks[key] = bank
		_apply(prepared)
	var current: Dictionary = _banks[key]
	current.users += 1
	return {"ok":true,"bank":current}

func release(bank: Dictionary) -> void:
	if bank.is_empty(): return
	bank.users -= 1
	if bank.users > 0: return
	_banks.erase(bank.key)
	_pending.erase(bank.key)
	_prune()

func _prune() -> void:
	if _banks.is_empty(): _meshes.clear()
	var needed := {}
	for bank: Dictionary in _banks.values(): needed[bank.selection.ground] = true
	for archive in _ground_images.keys():
		if not needed.has(archive): _ground_images.erase(archive)
	for key in _meshes.keys():
		if _meshes[key].material.get_ref() == null: _meshes.erase(key)

func _prepare(bank: Dictionary, season: String) -> Dictionary:
	var selected := {"ground":_options.get("ground_archive",0),"nature":_options.get("nature_archive",0),"tint":[1,1,1]}
	if _av != null:
		if _ticket != _av.definitions.content_ticket(): return {"ok":false,"reason":"Stale landscape."}
		if bank.context.has("category"):
			var result: Dictionary = _av.definitions.point_query("av.world-presentation",bank.context.merged({"season":season}))
			if not result.ok: return result
			selected = {"ground":int(result.ground),"nature":int(result.nature),"tint":result.tint}
		if not _ground_images.has(selected.ground):
			var textures := []
			var coastal_snow := false
			for i in 4:
				var source := {"kind":"classic","archive":selected.ground,"record":i,"frame":0}
				var decoded: Dictionary = _av.image(source)
				if not decoded.ok: return decoded.merged({"reason":"Missing landscape "+str(source)},true)
				# The AV cache also supplies unmipped art to other consumers.
				var pixels: Image = decoded.image.duplicate()
				if selected.ground == 403 and i == 2:
					coastal_snow = _stock_snow(pixels)
				if pixels.generate_mipmaps() != OK:
					return {"ok":false,"reason":"Landscape mipmap generation failed."}
				var texture := ImageTexture.create_from_image(pixels)
				if texture == null: return {"ok":false,"reason":"Landscape upload failed."}
				textures.append(texture)
			_ground_images[selected.ground] = {"textures":textures,"coastal_snow":coastal_snow,
				"tileset":_tileset(selected.ground)}
			_count("ground_uploads",4)
	var changes := {}
	var omissions := {}
	if bank.selection.get("nature") != selected.nature or bank.selection.get("tint") != selected.tint:
		for record: int in bank.trees:
			var built := _tree(selected,record)
			if not built.ok:
				if not built.get("optional",false): return built
				# A missing stock decoration must not display the previous season.
				# Collapse only the display quad while preserving placement anchors.
				omissions[record] = _notice(selected,record,built)
				var empty := QuadMesh.new()
				empty.size = Vector2.ZERO
				changes[record] = empty
			else: changes[record] = built.mesh
	var combined := Foliage.prepare(_foliage,changes,selected.tint) if _records==range(1,32) else null
	return {"ok":true,"bank":bank,"selection":selected,"changes":changes,"omissions":omissions,"combined":combined}

static func _stock_snow(pixels: Image) -> bool:
	if pixels.get_size() != Vector2i(64,64): return false
	return preload("res://scripts/data/native_media.gd").digest(pixels.get_data()) == COASTAL_SNOW

func _apply(change: Dictionary) -> void:
	var bank: Dictionary = change.bank
	if _av != null and bank.selection.get("ground") != change.selection.ground:
		var images: Dictionary = _ground_images[change.selection.ground]
		_ground_params(bank.material,images,false)
		for mapped: ShaderMaterial in bank.mapped: _ground_params(mapped,images,true)
		_count("ground_bindings",4)
	for record in change.changes:
		# Existing multimeshes borrow this quad. Keep all transforms and identities.
		var mesh: QuadMesh = bank.trees[record]
		var next: QuadMesh = change.changes[record]
		mesh.size = next.size
		mesh.center_offset = next.center_offset
		mesh.material = next.material
		_count("tree_bindings")
	if bank.selection.is_empty() and not _records.is_empty():
		var unique := {}
		for record in _records: unique[int(record)] = true
		_pending[bank.key] = unique.keys()
	if not change.changes.is_empty():
		bank.omissions = change.omissions
		Foliage.publish(bank,change.combined,_distant)
	bank.selection = change.selection

func palette(id: String, art: Dictionary) -> Dictionary:
	if _palette.has(id): return _palette[id]
	var slot := int(art.tile)
	var tint: Color = COLORS.get(art.material,Color.from_hsv(float(art.material.hash()%360)/360.0,0.38,1.0))
	if slot > 3: tint *= Color.from_hsv(float(slot%360)/360.0,0.35,1.0)
	var weights := Vector4.ZERO
	weights[slot%4] = BANK.get(art.transition,0.6+float(art.transition.hash()%180)/100.0)
	_palette[id] = {"color":Color(tint.r*0.5,tint.g*0.5,tint.b*0.5),"turn":TURN[int(art.turns)],"weights":weights}
	return _palette[id]

func season(value: String, groups: Array = []) -> Dictionary:
	if value == _season: return {"ok":true}
	var updates := []
	var expected: Dictionary = _av.token() if _av != null else {}
	for bank: Dictionary in _banks.values():
		var result := _prepare(bank,value)
		if not result.ok:
			_prune()
			return result
		updates.append(result)
	var staged := []
	var shared := {}
	for group: RefCounted in groups:
		var next: Dictionary = group.preview(value,shared)
		if not next.ok:
			for other in staged: other.cancel()
			_prune()
			return next
		staged.append(group)
	if _av != null and expected != _av.token():
		for group in staged: group.cancel()
		_prune()
		return {"ok":false,"reason":"Stale exterior presentation."}
	if not metrics.is_empty() and shared.has("templates"):
		_count("atlas_uploads",shared.templates.size())
		for textures: Dictionary in shared.floors.values(): _count("floor_uploads",textures.size())
		for group: RefCounted in staged:
			for update in group._pending.get("updates",[]): _count("surface_bindings",update.materials.size())
	for update: Dictionary in updates: _apply(update)
	for group in staged: group.publish()
	_season = value
	_prune()
	_count("changes")
	return {"ok":true}

## Optional generated scenery is admitted one distinct record per dispatch.
func ready() -> bool:
	if _pending.is_empty(): return true
	var key: String = _pending.keys()[0]
	var bank: Dictionary = _banks[key]
	var record: int = _pending[key].pop_back()
	if _pending[key].is_empty(): _pending.erase(key)
	var built := _tree(bank.selection,record)
	if built.ok:
		bank.trees[record] = built.mesh
	elif built.get("optional",false):
		bank.omissions[record] = _notice(bank.selection,record,built)
		var empty := QuadMesh.new()
		empty.size = Vector2.ZERO
		bank.trees[record] = empty
	else:
		failure = _notice(bank.selection,record,built)
	if not _pending.has(key) and _records==range(1,32):
		Foliage.publish(bank,Foliage.prepare(_foliage,bank.trees,bank.selection.tint),_distant)
	return false

static func _notice(selected: Dictionary, record: int, result: Dictionary) -> String:
	return "Landscape nature %d/%d unavailable: %s"%[selected.nature,record,result.get("reason",result.get("kind","missing"))]

func _tree(selected: Dictionary, record: int) -> Dictionary:
	var id := str([selected.nature,record,selected.tint])
	if _meshes.has(id):
		var cached: Material = _meshes[id].material.get_ref()
		if cached != null:
			var copy := QuadMesh.new()
			copy.size = _meshes[id].size
			copy.center_offset = _meshes[id].offset
			copy.material = cached
			return {"ok":true,"mesh":copy}
	var read: Dictionary = _av.nature_profile(selected.nature,record,_options.nature_archive)
	if not read.ok: return read
	var v: Dictionary = read.value
	var result: Dictionary = _av.image(v.frames[maxi(0,int(v.static_frame))],0)
	if not result.ok: return result
	var mesh := QuadMesh.new()
	mesh.size = Vector2(v.size[0],v.size[1])
	mesh.center_offset = Vector3((0.5-v.pivot[0])*mesh.size.x,(v.pivot[1]-0.5)*mesh.size.y,0)
	var texture := ImageTexture.create_from_image(result.image)
	var tint := Color(selected.tint[0],selected.tint[1],selected.tint[2])
	var lit: bool = not v.get("nature_unlit",false)
	if v.alpha=="cutout":
		if not _profile_cutouts.has(lit):
			var shader := Shader.new()
			shader.code = Foliage.Cutout.lit(Foliage.PROFILE) if lit else Foliage.PROFILE
			_profile_cutouts[lit] = shader
		var material := Foliage.Cutout.material(_profile_cutouts[lit])
		material.set_shader_parameter("plant",texture)
		material.set_shader_parameter("tint",tint)
		material.set_shader_parameter("fixed_y",v.facing=="fixed-y")
		if lit and v.facing=="fixed-y": material.set_meta("cutout",result.image)
		mesh.material = material
	else:
		var material := StandardMaterial3D.new()
		material.albedo_texture = texture
		material.albedo_color = tint
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y if v.facing=="fixed-y" else BaseMaterial3D.BILLBOARD_ENABLED
		material.billboard_keep_scale = true
		if not lit: material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		mesh.material = material
	_meshes[id] = {"size":mesh.size,"offset":mesh.center_offset,"material":weakref(mesh.material)}
	_count("tree_uploads")
	return {"ok":true,"mesh":mesh}

## Static vegetation. Batch per sector or selected profile. No tree nodes,
## gameplay registrations, per-frame CPU facing work or RNG stream reads.
func decorate(cell: RefCounted, corner: Vector3, bank: Dictionary) -> Node3D:
	var root := Node3D.new()
	var groups := {}
	if _records.is_empty(): return root
	if cell.detail!=null and not cell.detail.groups.is_empty():
		if bank.combined.material!=null:
			Foliage.populate(root,cell.detail,corner,bank.combined,bank.distant)
			return root
		for record in cell.detail.groups.size():
			var points: PackedVector4Array = cell.detail.groups[record]
			if points.is_empty(): continue
			var id: int = _records[record%_records.size()]
			if not groups.has(id): groups[id] = PackedVector4Array()
			groups[id].append_array(points)
		for id: int in groups:
			var points: PackedVector4Array = groups[id]
			if not bank.trees.has(id): continue
			var multi := _batch(root,bank.trees[id],points.size())
			for i in points.size():
				var p := points[i]
				multi.set_instance_transform(i,Transform3D(Basis.IDENTITY,corner+Vector3(p.x,p.y-p.w,p.z)))
		return root
	for placement: Dictionary in cell._nature.values():
		var id: int = _records[(int(placement.plant.hash())+int(placement.variant))%_records.size()]
		if not groups.has(id): groups[id] = []
		groups[id].append(placement)
	for id: int in groups:
		var mesh: QuadMesh = bank.trees.get(id)
		if mesh == null: continue
		var multi := _batch(root,mesh,groups[id].size())
		for i in multi.instance_count:
			var item: Dictionary = groups[id][i]
			var point := corner+Vector3(item.offset_m[0],item.elevation_m,item.offset_m[1])
			var scale := 0.18 if item.plant == "packs/stock#scrub" or item.anchor != "terrain" else 1.0
			multi.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*scale),point))
	return root

static func _batch(root: Node3D, mesh: QuadMesh, size: int) -> MultiMesh:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = size
	var trees := MultiMeshInstance3D.new()
	trees.multimesh = multi
	trees.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trees.visibility_range_end = 520.0
	root.add_child(trees)
	return multi
