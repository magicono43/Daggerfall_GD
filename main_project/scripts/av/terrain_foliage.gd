extends RefCounted
## Fixed-Y terrain cutouts share a climate sheet. Store record indices,
## not UV rectangles, on the instances so seasons can swap in place.
const SOURCE := """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_always;
uniform sampler2D sheet : source_color, filter_nearest, repeat_disable;
uniform vec4 regions[32];
uniform vec4 sizes[32];
uniform vec3 tint : source_color;
void vertex() {
	int slot = clamp(int(INSTANCE_CUSTOM.x + 0.5),0,30);
	vec4 rect = regions[slot];
	vec4 bounds = sizes[slot];
	vec3 right = normalize(vec3(INV_VIEW_MATRIX[0].x,0.0,INV_VIEW_MATRIX[0].z));
	vec3 delta = MODEL_MATRIX[3].xyz - CAMERA_POSITION_WORLD;
	vec2 offset = VERTEX.xy * bounds.xy + bounds.zw;
	float depth = dot(delta, cross(vec3(0.0,1.0,0.0),right));
	// Keep the vertex used by the renderer and the projected billboard
	// identical. As in the far pass, collapse rejected quads at their anchor.
	if (depth>=max(0.35,0.12*bounds.x) && dot(delta,delta)<=40000.0) {
		VERTEX = right*offset.x + vec3(0.0,offset.y,0.0);
	} else {
		VERTEX = vec3(0.0);
	}
	UV = rect.xy + UV * rect.zw;
}
void fragment() {
	// Avoid the discard/scissor depth pass implicated in Intel D3D12
	// hangs. In reverse Z, an uncovered texel at depth zero cannot
	// replace nearer depth. Zero alpha also preserves the clear sky.
	vec4 pixel = textureLod(sheet, UV, 0.0);
	float covered = step(0.5, pixel.a);
	ALBEDO = pixel.rgb * tint;
	ALPHA = covered;
	DEPTH = FRAGCOORD.z * covered;
}"""

# One incompatible record can put every site in the bank into profile
# batches. Use the same reverse-Z coverage there, without the atlas split
# or its distance tests. Keep the quad's pivot and per-instance scrub scale.
const PROFILE := """shader_type spatial;
render_mode unshaded, depth_draw_always;
uniform sampler2D plant : source_color, filter_nearest, repeat_disable;
uniform vec3 tint : source_color;
uniform bool fixed_y;
void vertex() {
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	if (fixed_y) {
		up = vec3(0.0, 1.0, 0.0);
		vec3 horizontal = cross(up, INV_VIEW_MATRIX[2].xyz);
		if (dot(horizontal, horizontal) > 0.000001) {
			right = normalize(horizontal);
		}
	}
	vec2 scale = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	vec2 offset = VERTEX.xy * scale;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right, 0.0), vec4(up, 0.0),
		vec4(cross(right, up), 0.0), MODEL_MATRIX[3]);
	VERTEX.xy = offset;
}
void fragment() {
	vec4 pixel = textureLod(plant, UV, 0.0);
	float covered = step(0.5, pixel.a);
	ALBEDO = pixel.rgb * tint;
	ALPHA = covered;
	DEPTH = FRAGCOORD.z * covered;
}"""

# Distant cutouts share the sector's existing transforms and atlas. Keep
# their soft fade separate from the binary depth-writing pass.
const DISTANCE_M := 819.2
const DISTANT := """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D sheet : source_color, filter_nearest, repeat_disable;
uniform vec4 regions[32];
uniform vec4 sizes[32];
uniform vec3 tint : source_color;
uniform float range_m;
varying float coverage;
void vertex() {
	int slot = clamp(int(INSTANCE_CUSTOM.x + 0.5),0,30);
	vec4 bounds = sizes[slot];
	vec4 rect = regions[slot];
	vec3 delta = MODEL_MATRIX[3].xyz - CAMERA_POSITION_WORLD;
	float metres = length(delta);
	// A two-metre bush fades just past the near range. A ten-metre
	// tree remains visible up to the edge of the resident ring.
	float reach = min(range_m, max(200.0,100.0*bounds.y));
	float fade = min(80.0,(reach-200.0)*0.5);
	if (metres>200.0 && metres<reach) {
		vec3 right = normalize(vec3(INV_VIEW_MATRIX[0].x,0.0,INV_VIEW_MATRIX[0].z));
		vec2 offset = VERTEX.xy * bounds.xy + bounds.zw;
		VERTEX = right*offset.x + vec3(0.0,offset.y,0.0);
		coverage = smoothstep(0.0,fade,reach-metres);
	} else {
		VERTEX = vec3(0.0);
		coverage = 0.0;
	}
	UV = rect.xy + UV * rect.zw;
}
void fragment() {
	vec4 pixel = texture(sheet,UV);
	ALBEDO = pixel.rgb*tint;
	ALPHA = pixel.a*coverage;
}"""

## The bank owns both materials. Copy only shader bindings at publication,
## never pixel or instance buffers. Seasonal swaps keep the far material.
static func publish(bank: Dictionary, cutouts: ShaderMaterial, distant: Shader) -> void:
	bank.combined.material = cutouts
	var far_art: ShaderMaterial = bank.distant
	if cutouts==null:
		far_art.shader = null
		far_art.set_shader_parameter("sheet",null)
		return
	far_art.shader = distant
	for key in ["regions","sizes","tint","sheet"]:
		far_art.set_shader_parameter(key,cutouts.get_shader_parameter(key))
	far_art.set_shader_parameter("range_m",DISTANCE_M)

static func prepare(shader: Shader, trees: Dictionary, tint: Array) -> ShaderMaterial:
	if trees.size()!=31: return null
	var sizes := PackedVector4Array()
	var regions := PackedVector4Array()
	var boxes := PackedVector2Array()
	sizes.resize(32)
	regions.resize(32)
	for index in 31:
		var tree: QuadMesh = trees.get(index+1)
		if tree==null: return null
		if tree.size==Vector2.ZERO:
			boxes.append(Vector2.ONE)
			continue
		if tree.material==null or not tree.material.has_meta("cutout"): return null
		var source: Image = tree.material.get_meta("cutout")
		if source.get_width()>512 or source.get_height()>512: return null
		boxes.append(Vector2(source.get_size())+Vector2(2,2))
		sizes[index] = Vector4(tree.size.x,tree.size.y,tree.center_offset.x,tree.center_offset.y)
	var packed := Geometry2D.make_atlas(boxes)
	var size := Vector2i(packed.size)
	var sheet := Image.create_empty(size.x,size.y,false,Image.FORMAT_RGBA8)
	for index in 31:
		if trees[index+1].size==Vector2.ZERO: continue
		var pixels: Image = trees[index+1].material.get_meta("cutout")
		var at := Vector2i(packed.points[index])+Vector2i.ONE
		sheet.blit_rect(pixels,Rect2i(Vector2i.ZERO,pixels.get_size()),at)
		var uv := Vector2(at)/Vector2(size)
		var extent := Vector2(pixels.get_size())/Vector2(size)
		regions[index] = Vector4(uv.x,uv.y,extent.x,extent.y)
	var material := ShaderMaterial.new()
	material.shader = shader
	# Resolve solid foliage before distant vegetation, water and effects.
	material.render_priority = Material.RENDER_PRIORITY_MIN
	material.set_shader_parameter("sheet",ImageTexture.create_from_image(sheet))
	material.set_shader_parameter("regions",regions)
	material.set_shader_parameter("sizes",sizes)
	material.set_shader_parameter("tint",Color(tint[0],tint[1],tint[2]))
	return material

static func populate(root: Node3D, detail: RefCounted, corner: Vector3, quad: QuadMesh, distant: ShaderMaterial) -> void:
	root.set_meta("combined",true)
	if detail.count==0: return
	# Small static sectors let Godot discard whole groups off screen.
	# Keep every placement in its own cell with a translation-only basis.
	var sectors := {}
	for index in detail.groups.size():
		for p: Vector4 in detail.groups[index]:
			var key := Vector2i(int(p.x/102.4),int((p.z-3.2)/102.4))
			if not sectors.has(key): sectors[key] = PackedVector4Array()
			sectors[key].append(Vector4(p.x,p.y-p.w,p.z,index))
	for points: PackedVector4Array in sectors.values():
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.use_custom_data = true
		multi.mesh = quad
		multi.instance_count = points.size()
		for cursor in points.size():
			var p := points[cursor]
			var position := corner+Vector3(p.x,p.y,p.z)
			multi.set_instance_transform(cursor,Transform3D(Basis.IDENTITY,position))
			multi.set_instance_custom_data(cursor,Color(p.w,0,0,0))
		var trees := MultiMeshInstance3D.new()
		trees.multimesh = multi
		trees.extra_cull_margin = 24.0
		trees.visibility_range_end = 320.0
		trees.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(trees)
		var far_trees := MultiMeshInstance3D.new()
		far_trees.multimesh = multi
		far_trees.material_override = distant
		far_trees.extra_cull_margin = trees.extra_cull_margin
		far_trees.visibility_range_end = DISTANCE_M+120.0
		far_trees.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		trees.add_child(far_trees)
