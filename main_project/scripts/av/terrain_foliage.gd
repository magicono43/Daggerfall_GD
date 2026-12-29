extends RefCounted
## Fixed-Y terrain cutouts share a climate sheet. Store record indices,
## not UV rectangles, on the instances so seasons can swap in place.
const SOURCE := """shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D sheet : source_color, filter_nearest, repeat_disable;
uniform vec4 regions[32];
uniform vec4 sizes[32];
uniform vec3 tint : source_color;
void vertex() {
	int slot = int(INSTANCE_CUSTOM.x + 0.5);
	vec4 rect = regions[slot];
	vec4 bounds = sizes[slot];
	vec3 right = normalize(vec3(INV_VIEW_MATRIX[0].x,0.0,INV_VIEW_MATRIX[0].z));
	vec3 delta = MODEL_MATRIX[3].xyz - CAMERA_POSITION_WORLD;
	vec2 offset = VERTEX.xy * bounds.xy + bounds.zw;
	float depth = dot(delta, cross(vec3(0.0,1.0,0.0),right));
	// Discard whole quads before projection, including the near plane
	// when walking through a billboard. Keep the horizon free of shimmer.
	if (depth<max(0.35,0.12*bounds.x) || dot(delta,delta)>40000.0) {
		POSITION = vec4(0.0,0.0,2.0,1.0);
	} else {
		vec3 point = right*offset.x + vec3(0.0,offset.y,0.0);
		POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(point,1.0);
	}
	UV = rect.xy + UV * rect.zw;
}
void fragment() {
	vec4 pixel = texture(sheet, UV);
	if (pixel.a < 0.5) { discard; }
	ALBEDO = pixel.rgb * tint;
}"""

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
	material.set_shader_parameter("sheet",ImageTexture.create_from_image(sheet))
	material.set_shader_parameter("regions",regions)
	material.set_shader_parameter("sizes",sizes)
	material.set_shader_parameter("tint",Color(tint[0],tint[1],tint[2]))
	return material

static func populate(root: Node3D, detail: RefCounted, corner: Vector3, quad: QuadMesh) -> void:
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
