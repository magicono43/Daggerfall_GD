extends RefCounted
const Legacy = preload("res://tests/fixtures/world_atlas_before_specialization.gd")
static var _shaders := {}
const PARAMETERS := ["albedo_texture","albedo_layers","regions","source_sizes","alpha_modes","surface_emission","normal_layers"]
static func shader(palette: Dictionary, preset: Dictionary, normals: bool) -> Shader:
	var key := str(preset.filter)+str(palette.blended)+str(normals)
	if _shaders.has(key): return _shaders[key]
	var built := Legacy.dungeon_material(palette,preset)
	var result: Shader = built.material.shader.duplicate()
	result.code = result.code.replace("varying flat int binding_index;","uniform vec3 surface_emission[128]; varying flat int binding_index;").replace("ROUGHNESS = 1.0;","ROUGHNESS = 1.0; EMISSION = surface_emission[binding_index];")
	if normals:
		result.code = result.code.replace("void fragment()", "uniform sampler2DArray normal_layers : filter_linear_mipmap_anisotropic, repeat_enable; void fragment()")
		result.code = result.code.replace("ROUGHNESS = 1.0;", "vec2 map_uv = UV/source_sizes[binding_index]; vec3 dp1 = dFdx(VERTEX); vec3 dp2 = dFdy(VERTEX); vec2 duv1 = dFdx(map_uv); vec2 duv2 = dFdy(map_uv); vec3 p2 = cross(dp2,NORMAL); vec3 p1 = cross(NORMAL,dp1); vec3 t = p2*duv1.x+p1*duv2.x; vec3 b = p2*duv1.y+p1*duv2.y; float inv = inversesqrt(max(max(dot(t,t),dot(b,b)),0.0000001)); vec3 mapped = texture(normal_layers,vec3(map_uv,float(binding_index))).rgb*2.0-1.0; NORMAL = normalize(mat3(t*inv,b*inv,NORMAL)*mapped); ROUGHNESS = 1.0;")
	_shaders[key] = result
	return result
static func parameters(material: ShaderMaterial) -> Dictionary:
	var result := {}
	for name in PARAMETERS:
		var value: Variant = material.get_shader_parameter(name)
		if value != null: result[name] = value
	return result
static func apply(material: ShaderMaterial, next: Shader, values: Dictionary) -> void:
	material.shader = next
	for name in values: material.set_shader_parameter(name,values[name])
