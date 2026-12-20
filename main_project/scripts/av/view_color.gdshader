shader_type canvas_item;
render_mode unshaded;
uniform sampler2D palette_lut : filter_nearest, repeat_disable;
uniform sampler2D sky_color : filter_nearest, repeat_disable;
uniform int color_mode = 0;
uniform bool include_sky = true;
uniform bool transparent_sky = false;
uniform bool vignette_enabled = false;
uniform bool dither_enabled = false;
uniform float levels = 8.0;
uniform float vignette_strength = 0.25;
uniform float dither_strength = 0.5;
vec3 linear_rgb(vec3 c) { return mix(c/12.92,pow((c+0.055)/1.055,vec3(2.4)),step(vec3(0.04045),c)); }
vec3 encoded_rgb(vec3 c) { return mix(c*12.92,1.055*pow(max(c,vec3(0.0)),vec3(1.0/2.4))-0.055,step(vec3(0.0031308),c)); }
void fragment() {
	vec4 c = texture(TEXTURE,UV);
	// A transparent procedural-sky pass has no background contribution.
	// Flat clear colours already contribute RGB to the blended foreground.
	bool separate = !include_sky && (color_mode != 0 || dither_enabled);
	vec3 sky = vec3(0.0);
	if (separate) sky = texture(sky_color,UV).rgb;
	if (separate && c.a > 0.00001) {
		vec3 background = transparent_sky ? vec3(0.0) : linear_rgb(sky);
		c.rgb = encoded_rgb(max((linear_rgb(c.rgb)-background*(1.0-c.a))/c.a,vec3(0.0)));
	}
	if (transparent_sky && c.a <= 0.00001) c.rgb = sky;
	float vignette = vignette_enabled ? 1.0-vignette_strength*smoothstep(0.2,0.75,length(UV-vec2(0.5))) : 1.0;
	c.rgb *= vignette;
	c.rgb = clamp(c.rgb,vec3(0.0),vec3(1.0));
	if ((!separate || c.a > 0.00001) && (color_mode != 0 || dither_enabled)) {
		if (dither_enabled) {
			ivec2 pixel = ivec2(UV/TEXTURE_PIXEL_SIZE) % 4;
			int bayer[16] = int[16](0,8,2,10,12,4,14,6,3,11,1,9,15,7,13,5);
			c.rgb = clamp(c.rgb+((float(bayer[pixel.y*4+pixel.x])+0.5)/16.0-0.5)*dither_strength/(levels-1.0),vec3(0.0),vec3(1.0));
		}
		if (color_mode == 2) {
			vec3 cell = floor(c.rgb*15.0+0.5);
			c.rgb = texture(palette_lut,vec2((cell.r+16.0*cell.b+0.5)/256.0,(cell.g+0.5)/16.0)).rgb;
		} else c.rgb = floor(c.rgb*(levels-1.0)+0.5)/(levels-1.0);
	}
	if (separate && c.a > 0.00001) c.rgb = encoded_rgb(linear_rgb(c.rgb)*c.a+linear_rgb(sky*vignette)*(1.0-c.a));
	c.a = 1.0;
	COLOR = c;
}
