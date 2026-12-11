shader_type canvas_item;
render_mode unshaded;
void fragment() {
	// Preserve sky RGB at alpha zero and the full stage's opaque, bounded output.
	COLOR = vec4(clamp(texture(TEXTURE,UV).rgb,vec3(0.0),vec3(1.0)),1.0);
}
