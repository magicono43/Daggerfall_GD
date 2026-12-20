extends RefCounted
## Independent map passes for disclosed triangles. Only the resolved albedo
## bindings cross over from AV. Never rewrite or run the gameplay shader here.
## Reference: DFU 1.1.1 DaggerfallAutomap.shader, Daggerfall Workshop (MIT).

# AV dungeon-atlas-pixel-uv-v1. Classic coordinates are in source texels.
# Preserve atlas isolation, replacement resolution, UV wrapping and cutouts.
const ATLAS := """
uniform sampler2D albedo_texture : source_color, filter_nearest, repeat_disable;
uniform vec4 regions[128];
uniform vec2 source_sizes[128];
uniform int alpha_modes[128];
vec4 read_surface(vec2 uv, int slot) {
	vec4 region = regions[slot];
	vec2 texel = floor(fract(uv / source_sizes[slot]) * region.zw);
	vec2 center = region.xy + clamp(texel, vec2(0.0), region.zw - 1.0) + 0.5;
	vec4 pixel = texture(albedo_texture, center / vec2(textureSize(albedo_texture, 0)));
	return vec4(pixel.rgb, alpha_modes[slot] == 1 ? pixel.a : 1.0);
}
"""

# The enhanced preset isolates each source binding in its own mip chain.
const LAYERS := """
uniform sampler2DArray albedo_layers : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 source_sizes[128];
uniform int alpha_modes[128];
vec4 read_surface(vec2 uv, int slot) {
	vec4 pixel = texture(albedo_layers, vec3(uv / source_sizes[slot], float(slot)));
	return vec4(pixel.rgb, alpha_modes[slot] == 1 ? pixel.a : 1.0);
}
"""

const STANDARD := """
uniform sampler2D albedo_texture : source_color, hint_default_white, filter_nearest, repeat_enable;
uniform vec4 albedo_color : source_color;
vec4 read_surface(vec2 uv, int slot) {
	return texture(albedo_texture, uv) * albedo_color;
}
"""

const SURFACE := """
uniform float map_slice;
uniform bool map_prior;
uniform vec4 map_color : source_color;
varying flat int texture_index;
varying float height_m;
void vertex() {
	height_m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	texture_index = int(UV2.x + 0.5);
}

vec3 visit_style(vec3 albedo, vec2 screen) {
	if (map_prior) {
		albedo = vec3(dot(albedo, vec3(0.3, 0.59, 0.11)));
		// Retain the non-color cue on remembered areas, including gray stone.
		if (mod(screen.x + screen.y, 12.0) < 3.0) { albedo *= 0.45; }
	}
	return albedo * map_color.rgb;
}
"""

# Wire above the plane stays on the opaque pipeline. DFU uses screen-space
# distances and exp2(-4*d*d) >= .1, corresponding to a width of .9113 px.
# COLOR.a flags original face edges. Subdivision must not add new lines.
const OPAQUE := """
uniform bool wire;
void fragment() {
	vec4 surface = read_surface(UV, texture_index);
	bool edge = false;
	if (wire) {
		vec3 dx = dFdx(COLOR.rgb);
		vec3 dy = dFdy(COLOR.rgb);
		vec3 radius = 0.9113 * sqrt(dx * dx + dy * dy);
		int mask = int(round(COLOR.a * 7.0));
		edge = ((mask & 1) != 0 && COLOR.r <= radius.r)
			|| ((mask & 2) != 0 && COLOR.g <= radius.g)
			|| ((mask & 4) != 0 && COLOR.b <= radius.b);
	}
	if (surface.a < 0.5) { discard; }
	if (height_m > map_slice) {
		if (!edge) { discard; }
		vec3 line = map_prior ? vec3(0.25) : vec3(0.9, 0.9, 0.7);
		surface.rgb = mix(surface.rgb, line, 0.6);
	} else {
		surface.rgb *= 1.0 - min(0.6, (map_slice - height_m) / 20.0);
	}
	ALBEDO = visit_style(surface.rgb, FRAGCOORD.xy);
}
"""

# Combining fine discard with ALPHA caused D3D12 device removal. This pass
# never discards and only blends above-slice surfaces against the depth-tested
# base. Zero coverage must not occlude a later transparent surface.
# DFU's .75 SrcAlpha blend also multiplies target alpha. Its ARGB32
# readback over the stone frame therefore has .75² coverage on clear
# pixels. Reconstruct that first blend against the linear camera clear
# color (Scenes/DaggerfallUnityGame.unity) before Godot composites the map.
const UPPER := """
uniform vec3 camera_clear : source_color;
void fragment() {
	vec4 surface = read_surface(UV, texture_index);
	const float opacity = 0.75;
	// The transparent viewport blends RGB on black before the final canvas
	// blend. Account for its alpha factor once, without altering opaque RGB.
	const float coverage = opacity * opacity;
	ALBEDO = mix(camera_clear, visit_style(surface.rgb, FRAGCOORD.xy), opacity) / coverage;
	ALPHA = (height_m > map_slice && surface.a >= 0.5) ? coverage : 0.0;
}
"""

static func _shader(sampling: String, upper: bool) -> Shader:
	var program := Shader.new()
	var mode := "unshaded, fog_disabled, cull_back"
	if upper: mode += ", blend_mix, depth_draw_never"
	program.code = "shader_type spatial; render_mode " + mode + ";\n" + sampling + SURFACE + (UPPER if upper else OPAQUE)
	return program

static func create(source: Material, prior: bool, palette: Dictionary, shaders: Dictionary) -> ShaderMaterial:
	var sampling := STANDARD
	var bindings := {"albedo_color": Color("a0a0a0")}
	if source is ShaderMaterial:
		var atlas: Texture2D = source.get_shader_parameter("albedo_texture")
		var layers: Texture2DArray = source.get_shader_parameter("albedo_layers")
		if atlas != null or layers != null:
			bindings = {
				"source_sizes": source.get_shader_parameter("source_sizes"),
				"alpha_modes": source.get_shader_parameter("alpha_modes")
			}
			if atlas != null:
				sampling = ATLAS
				bindings.albedo_texture = atlas
				bindings.regions = source.get_shader_parameter("regions")
			else:
				sampling = LAYERS
				bindings.albedo_layers = layers
	elif source is StandardMaterial3D:
		bindings.albedo_color = source.albedo_color
		bindings.albedo_texture = source.albedo_texture
	if not shaders.has(sampling):
		shaders[sampling] = [_shader(sampling, false), _shader(sampling, true)]
	var base := ShaderMaterial.new()
	var upper := ShaderMaterial.new()
	base.shader = shaders[sampling][0]
	upper.shader = shaders[sampling][1]
	for material: ShaderMaterial in [base, upper]:
		for key: String in bindings:
			material.set_shader_parameter(key, bindings[key])
		material.set_shader_parameter("map_prior", prior)
		material.set_shader_parameter("map_color", Color(palette.prior if prior else palette.current))
	upper.set_shader_parameter("camera_clear", Color(palette.get("camera_clear","314d79")))
	base.set_meta("automap_upper", upper)
	return base

static func configure(material: ShaderMaterial, mode: int, slice_y: float) -> void:
	var upper: ShaderMaterial = material.get_meta("automap_upper") if mode == 2 else null
	if material.next_pass != upper: material.next_pass = upper
	material.set_shader_parameter("wire", mode == 1)
	material.set_shader_parameter("map_slice", slice_y)
	if upper != null: upper.set_shader_parameter("map_slice", slice_y)
