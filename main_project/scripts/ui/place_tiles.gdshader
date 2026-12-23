shader_type canvas_item;
render_mode unshaded;
uniform sampler2D palette : source_color, filter_nearest, repeat_disable;

void fragment() {
	// R8 data is an index, independent of the viewport's colour space.
	float index = round(texture(TEXTURE, UV).r * 255.0);
	COLOR = texture(palette, vec2((index + 0.5) / 256.0, 0.5));
}
