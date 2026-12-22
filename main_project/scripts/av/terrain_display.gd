extends RefCounted
## One exterior's AV resources. Vertex assignments use the same addresses
## as the collision lattice. Neither material names nor art imply traction.
const COLORS := {"green":Color.WHITE,"ocean":Color.WHITE,"sand":Color.WHITE,
	"stone":Color.WHITE,"winter":Color(0.82,0.95,1.32),"amber":Color(1.48,0.88,0.46)}
const BANK := {"open-water":1.0,"grass-bank":1.2,"rock-bank":1.8,"beach":1.35}
const TURN := [Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]
const FALLBACK := [Color("405e71"),Color("bfa676"),Color("69743c"),Color("766f68")]
const GROUND := """shader_type spatial;
render_mode specular_disabled;
uniform sampler2D bed : source_color, filter_nearest, repeat_enable;
uniform sampler2D shore : source_color, filter_nearest, repeat_enable;
uniform sampler2D meadow : source_color, filter_nearest, repeat_enable;
uniform sampler2D stone : source_color, filter_nearest, repeat_enable;
varying vec4 weights;
void vertex() {
	weights = CUSTOM0;
}
void fragment() {
	vec4 w = max(weights, vec4(0.0));
	w /= max(dot(w, vec4(1.0)), 0.0001);
	vec2 axis = abs(UV2.x) >= abs(UV2.y) ? vec2(sign(UV2.x), 0.0) : vec2(0.0, sign(UV2.y));
	vec2 uv = vec2(dot(UV, axis), dot(UV, vec2(-axis.y, axis.x)));
	vec3 base = texture(bed, uv).rgb * w.x + texture(shore, uv).rgb * w.y
		+ texture(meadow, uv).rgb * w.z + texture(stone, uv).rgb * w.w;
	ALBEDO = base * COLOR.rgb * 2.0;
	ROUGHNESS = 1.0;
}"""
var ground := ShaderMaterial.new()
var water := StandardMaterial3D.new()
var _profiles := []
var _pending := []
var _meshes := {}
var _av: RefCounted
var _season := ""
var _palette := {}

func configure(av: RefCounted, options: Dictionary, season: String) -> void:
	_av = av
	_season = season
	var shader := Shader.new()
	shader.code = GROUND
	ground.shader = shader
	var names := ["bed","shore","meadow","stone"]
	for i in 4:
		var source := {"kind":"classic","archive":options.get("ground_archive",0),"record":i,"frame":0}
		var result: Dictionary = av.image(source) if av != null else {}
		var pixels: Image = result.get("image")
		if pixels == null:
			pixels = Image.create(1,1,false,Image.FORMAT_RGBA8)
			pixels.fill(FALLBACK[i])
		ground.set_shader_parameter(names[i],ImageTexture.create_from_image(pixels))
	water.albedo_color = Color(0.18,0.37,0.48,0.82)
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.cull_mode = BaseMaterial3D.CULL_DISABLED
	water.roughness = 0.28
	if av == null: return
	# The authored border now supplies the tree palette beyond the clearing.
	for id in options.get("nature_border",[]):
		var pick: Dictionary = av.definitions.point_query("av.world-presentation",{"archive":options.nature_archive,"record":int(id)})
		if pick.ok and not pick.profile.is_empty():
			_profiles.append(pick.profile)
			if not _pending.has(pick.profile): _pending.append(pick.profile)

func palette(id: String, art: Dictionary) -> Dictionary:
	if _palette.has(id): return _palette[id]
	var slot := int(art.tile)
	var tint: Color = COLORS.get(art.material,Color.from_hsv(float(art.material.hash()%360)/360.0,0.38,1.0))
	if slot > 3: tint *= Color.from_hsv(float(slot%360)/360.0,0.35,1.0)
	var weights := Vector4.ZERO
	weights[slot%4] = BANK.get(art.transition,0.6+float(art.transition.hash()%180)/100.0)
	_palette[id] = {"color":Color(tint.r*0.5,tint.g*0.5,tint.b*0.5),"turn":TURN[int(art.turns)],"weights":weights}
	return _palette[id]

func season(value: String) -> void:
	if _season == value: return
	_season = value
	for mesh: QuadMesh in _meshes.values(): mesh.material.albedo_color = _foliage()

func _foliage() -> Color:
	match _season:
		"winter": return Color(0.85,0.91,1.0)
		"fall": return Color(1.0,0.77,0.48)
	return Color.WHITE

## At most one new bitmap per optional scheduler dispatch. Missing profiles
## have no geometry and are not retried every time a cell enters view.
func ready() -> bool:
	if _pending.is_empty(): return true
	_tree(_pending.pop_back())
	return false

func _tree(id: String) -> QuadMesh:
	var read: Dictionary = _av.definition(id,"billboard")
	if not read.ok: return null
	var v: Dictionary = read.value
	var result: Dictionary = _av.image(v.frames[maxi(0,int(v.static_frame))],0)
	if not result.ok: return null
	var mesh := QuadMesh.new()
	mesh.size = Vector2(v.size[0],v.size[1])
	mesh.center_offset = Vector3((0.5-v.pivot[0])*mesh.size.x,(v.pivot[1]-0.5)*mesh.size.y,0)
	var material := StandardMaterial3D.new()
	material.albedo_texture = ImageTexture.create_from_image(result.image)
	material.albedo_color = _foliage()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	material.billboard_keep_scale = true
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mesh.material = material
	_meshes[id] = mesh
	return mesh

## Static fixed-Y vegetation. A batch per selected profile, no tree nodes,
## gameplay registrations, per-frame CPU facing work or RNG stream reads.
func decorate(cell: RefCounted, corner: Vector3) -> Node3D:
	var root := Node3D.new()
	var groups := {}
	if _profiles.is_empty(): return root
	for placement: Dictionary in cell._nature.values():
		var id: String = _profiles[(int(placement.plant.hash())+int(placement.variant))%_profiles.size()]
		if not groups.has(id): groups[id] = []
		groups[id].append(placement)
	for id: String in groups:
		var mesh: QuadMesh = _meshes.get(id)
		if mesh == null: continue
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = mesh
		multi.instance_count = groups[id].size()
		for i in multi.instance_count:
			var item: Dictionary = groups[id][i]
			var point := corner+Vector3(item.offset_m[0],item.elevation_m,item.offset_m[1])
			var scale := 0.18 if item.plant == "packs/stock#scrub" or item.anchor != "terrain" else 1.0
			multi.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*scale),point))
		var trees := MultiMeshInstance3D.new()
		trees.multimesh = multi
		trees.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		trees.visibility_range_end = 520.0
		root.add_child(trees)
	return root
