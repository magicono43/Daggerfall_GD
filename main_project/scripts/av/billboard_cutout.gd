extends RefCounted
## Unshadowed cutouts resolve before distant vegetation, water and effects.
## Each caller supplies its own facing, sampling and ALBEDO from vec4 pixel.
const DOUBLE_SIDED := """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_always;
"""
const SINGLE_SIDED := """shader_type spatial;
render_mode unshaded, depth_draw_always;
"""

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
