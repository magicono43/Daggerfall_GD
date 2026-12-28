extends RefCounted
## One exterior's AV resources. Vertex assignments use the same addresses
## as the collision lattice. Neither material names nor art imply traction.
const COLORS := {"green":Color.WHITE,"ocean":Color.WHITE,"sand":Color.WHITE,
	"stone":Color.WHITE,"winter":Color(0.82,0.95,1.32),"amber":Color(1.48,0.88,0.46)}
const BANK := {"open-water":1.0,"grass-bank":1.2,"rock-bank":1.8,"beach":1.35}
const TURN := [Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]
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
const NAMES := ["bed","shore","meadow","stone"]
var water := StandardMaterial3D.new()
var _shader := Shader.new()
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

func configure(av: RefCounted, options: Dictionary, season: String) -> void:
	_av = av
	_options = options
	_season = season
	_shader.code = GROUND
	water.albedo_color = Color(0.18,0.37,0.48,0.82)
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.cull_mode = BaseMaterial3D.CULL_DISABLED
	water.roughness = 0.28
	if av == null: return
	_ticket = av.definitions.content_ticket()
	_records = options.get("nature_border",[])
	if options.get("seasonal",false) and _records.is_empty(): _records = range(1,32)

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
		var bank := {"key":key,"context":context,"material":material,"users":0,"trees":{},"omissions":{},"selection":{}}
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
			for i in 4:
				var source := {"kind":"classic","archive":selected.ground,"record":i,"frame":0}
				var decoded: Dictionary = _av.image(source)
				if not decoded.ok: return decoded.merged({"reason":"Missing landscape "+str(source)},true)
				var texture := ImageTexture.create_from_image(decoded.image)
				if texture == null: return {"ok":false,"reason":"Landscape upload failed."}
				textures.append(texture)
			_ground_images[selected.ground] = textures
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
	return {"ok":true,"bank":bank,"selection":selected,"changes":changes,"omissions":omissions}

func _apply(change: Dictionary) -> void:
	var bank: Dictionary = change.bank
	if _av != null and bank.selection.get("ground") != change.selection.ground:
		for i in 4: bank.material.set_shader_parameter(NAMES[i],_ground_images[change.selection.ground][i])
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
	if not change.changes.is_empty(): bank.omissions = change.omissions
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
	return false

static func _notice(selected: Dictionary, record: int, result: Dictionary) -> String:
	return "Landscape nature %d/%d unavailable: %s"%[selected.nature,record,result.get("reason",result.get("kind","missing"))]

func _tree(selected: Dictionary, record: int) -> Dictionary:
	var id := str([selected.nature,record,selected.tint])
	if _meshes.has(id):
		var cached: StandardMaterial3D = _meshes[id].material.get_ref()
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
	var material := StandardMaterial3D.new()
	material.albedo_texture = ImageTexture.create_from_image(result.image)
	material.albedo_color = Color(selected.tint[0],selected.tint[1],selected.tint[2])
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR if v.alpha=="cutout" else BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y if v.facing=="fixed-y" else BaseMaterial3D.BILLBOARD_ENABLED
	material.billboard_keep_scale = true
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mesh.material = material
	_meshes[id] = {"size":mesh.size,"offset":mesh.center_offset,"material":weakref(material)}
	_count("tree_uploads")
	return {"ok":true,"mesh":mesh}

## Static fixed-Y vegetation. A batch per selected profile, no tree nodes,
## gameplay registrations, per-frame CPU facing work or RNG stream reads.
func decorate(cell: RefCounted, corner: Vector3, bank: Dictionary) -> Node3D:
	var root := Node3D.new()
	var groups := {}
	if _records.is_empty(): return root
	for placement: Dictionary in cell._nature.values():
		var id: int = _records[(int(placement.plant.hash())+int(placement.variant))%_records.size()]
		if not groups.has(id): groups[id] = []
		groups[id].append(placement)
	for id: int in groups:
		var mesh: QuadMesh = bank.trees.get(id)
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
