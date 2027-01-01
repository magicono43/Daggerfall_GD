extends RefCounted
## Unshadowed cutouts resolve before distant vegetation, water and effects.
## Each caller supplies its own facing, sampling and ALBEDO from vec4 pixel.
const DOUBLE_SIDED := """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_always;
"""
const SINGLE_SIDED := """shader_type spatial;
render_mode unshaded, depth_draw_always;
"""

# Treat foliage as a crown, not a rotating sheet of paper. Sample sunlight
# on a horizontal surface and let local lights reach both sides of leaves.
# Godot supplies ambient, attenuation, fog and the current view's light list.
const NATURE_LIGHT := """
void light() {
	float incidence = LIGHT_IS_DIRECTIONAL ? max(dot(VIEW_MATRIX[1].xyz, LIGHT), 0.0) : 1.0;
	DIFFUSE_LIGHT += LIGHT_COLOR * (ATTENUATION * incidence / PI);
}
"""

static func lit(source: String) -> String:
	return source.replace("unshaded", "specular_disabled") + NATURE_LIGHT

# Avoid the discard/scissor depth path implicated in Intel D3D12 hangs.
# Holes preserve the background with zero alpha and reverse-Z far depth.
const COVERAGE := """
	float covered = step(0.5, pixel.a);
	ALPHA = covered;
	DEPTH = FRAGCOORD.z * covered;
"""

static func material(shader: Shader) -> ShaderMaterial:
	var result := ShaderMaterial.new()
	result.shader = shader
	result.render_priority = Material.RENDER_PRIORITY_MIN
	return result
