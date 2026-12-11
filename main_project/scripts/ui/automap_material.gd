extends RefCounted
## Map-only material instances borrow immutable gameplay textures. No gameplay
## material/shader is edited, and this renderer never owns disclosure.
static func create(source: Material, prior: bool, palette: Dictionary, shaders: Dictionary) -> ShaderMaterial:
	var material: ShaderMaterial
	var code = ""
	if source is ShaderMaterial:
		material = source.duplicate(); code = source.shader.code
	else:
		material = ShaderMaterial.new()
		code = "shader_type spatial; render_mode unshaded, cull_disabled; uniform sampler2D source_texture : source_color, filter_nearest; uniform bool textured = false; void vertex() { } void fragment() { ALBEDO = textured ? texture(source_texture,UV).rgb : vec3(0.7,0.63,0.49); }"
		if source is StandardMaterial3D and source.albedo_texture != null: material.set_shader_parameter("source_texture",source.albedo_texture); material.set_shader_parameter("textured",true)
	# Cutout/wireframe must actually use the opaque pipeline. A uniform ALPHA=1
	# still selects Godot's transparent pipeline; combining that with fine edge
	# discard caused device removal on this Intel/D3D12 composition.
	var render_modes = RegEx.new(); render_modes.compile("render_mode\\s+[^;]+;")
	code = render_modes.sub(code,"",true)
	var alpha = RegEx.new(); alpha.compile("ALPHA\\s*=\\s*[^;]+;")
	code = alpha.sub(code,"",true)
	code = code.replace("void vertex() {","uniform float map_slice = 10000.0; uniform int map_mode = 0; uniform bool map_prior = false; uniform vec3 map_tint : source_color; varying vec3 map_world; varying vec3 map_bary; void vertex() { map_world = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; map_bary = COLOR.rgb;")
	code = code.replace("void fragment() {","void fragment() { if (map_world.y > map_slice) { discard; }")
	var last = code.rfind("}")
	code = code.left(last)+" float edge = min(map_bary.x,min(map_bary.y,map_bary.z)); float line = 1.0-smoothstep(0.0,0.022,edge); if (map_prior) { float gray = dot(ALBEDO,vec3(0.3,0.59,0.11)); ALBEDO = vec3(gray)*0.85; if (mod(floor((FRAGCOORD.x+FRAGCOORD.y)/3.0),4.0)<1.0) { ALBEDO *= 0.45; } } ALBEDO = mix(ALBEDO,map_tint,0.14+line*0.22); if (map_mode == 1 && edge > 0.025) { discard; } }"
	for transparent: bool in [false,true]:
		var variant: String = code.replace("shader_type spatial;","shader_type spatial; render_mode unshaded, cull_disabled"+(",depth_draw_never,blend_mix" if transparent else "")+";")
		if transparent: variant = variant.left(variant.rfind("}"))+" ALPHA = 0.38+line*0.3; }"
		var key = variant.sha256_text()
		if not shaders.has(key):
			var shader = Shader.new(); shader.code = variant; shaders[key] = shader
		material.set_meta("automap_transparent" if transparent else "automap_opaque",shaders[key])
	material.shader = material.get_meta("automap_opaque")
	material.set_shader_parameter("map_prior",prior); material.set_shader_parameter("map_tint",Color(palette.prior if prior else palette.current))
	return material

