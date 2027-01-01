extends RefCounted
## One visible sky per view. Index bytes and palette stay separate to avoid
## expanding half a million channels in GDScript every time the clock changes.
const BASE := {"Mountain":0,"Desert":8,"Desert2":8,"MountainWoods":16,"Woodlands":16,"HauntedWoodlands":16}
const SEASON := {"fall":0,"spring":1,"summer":2,"winter":3}
const SHADER := """
shader_type sky;
render_mode disable_fog;
uniform sampler2D indices : filter_nearest, repeat_disable;
uniform sampler2D palette : source_color, filter_nearest, repeat_disable;
uniform sampler2D old_indices : filter_nearest, repeat_disable;
uniform sampler2D old_palette : source_color, filter_nearest, repeat_disable;
uniform sampler2D prior_indices : filter_nearest, repeat_disable;
uniform sampler2D prior_palette : source_color, filter_nearest, repeat_disable;
uniform vec3 layout_prior;
uniform float prior_amount = 1.0;
uniform vec3 layout_now;
uniform vec3 layout_old;
uniform float amount = 1.0;
vec3 sample_sky(sampler2D pixels, sampler2D colors, vec2 uv, vec3 settings) {
	if (settings.y < -0.5) { return texture(colors,vec2(fract(uv.x*0.5),uv.y)).rgb; }
	float half_index = mod(floor(uv.x) + settings.x, 2.0);
	vec2 point = vec2(fract(uv.x), (uv.y + half_index * settings.y) / (1.0 + settings.y));
	float value = floor(texture(pixels,point).r * 255.0 + 0.5);
	if (settings.z > 0.5 && value > 16.0 && value < 32.0) {
		vec2 grid = floor(point * vec2(512.0,219.0));
		float chance = fract(52.982 * fract(dot(grid,vec2(0.06711056,0.00583715))));
		if (chance < 0.004) { value = chance < 0.002 ? 74.0 : 112.0; }
	}
	return texture(colors,vec2((value+0.5)/256.0,0.5)).rgb;
}
void sky() {
	// North is the seam. Increasing yaw puts the west record to its right.
	vec2 uv = vec2(atan(EYEDIR.x,-EYEDIR.z)/PI+2.0,clamp(1.0-asin(clamp(EYEDIR.y,0.0,1.0))*0.75,0.0,0.9999));
	vec3 incoming = sample_sky(indices,palette,uv,layout_now);
	if (amount < 1.0) {
		vec3 prior = sample_sky(old_indices,old_palette,uv,layout_old);
		if (prior_amount < 1.0) {
			prior = mix(sample_sky(prior_indices,prior_palette,uv,layout_prior),prior,prior_amount);
		}
		incoming = mix(prior,incoming,amount);
	}
	COLOR = incoming;
}
"""
# Optional leaded light. Quantize in pane coordinates so the border
# stays put when the camera turns. Only the sky uses the world ray.
const PANE_FINISH := """
	vec2 texel = floor(clamp(UV,vec2(0.0),vec2(0.99999))*vec2(48.0,28.0));
	vec2 rim = min(texel,vec2(47.0,27.0)-texel);
	float edge = min(rim.x,rim.y);
	bool bright = (rim.x==edge && texel.x<24.0) || (rim.y==edge && texel.y<14.0);
	if (edge<1.0) {
		incoming = vec3(0.009,0.005,0.002);
	} else if (edge<3.0) {
		incoming = bright == (edge<2.0) ? vec3(0.125,0.068,0.024) : vec3(0.040,0.020,0.007);
	} else if (edge<4.0 || rim.x==23.0 || rim.y==13.0) {
		incoming = vec3(0.014,0.012,0.010);
	} else if (rim.x==22.0 || rim.y==12.0) {
		incoming *= 0.72;
	}
	ALBEDO = incoming;
"""
var material := ShaderMaterial.new()
var source: RefCounted
var media: RefCounted
var previous_frame := {}
var current := {}
var uploads := 0
var failure := {}
var blend: Tween
var _snapshot: SubViewport
var _flatten_shader: Shader

## At the second interruption, three different images can still contribute.
## Fold their visible mix into a transient panorama before rebinding samplers.
## UPDATE_ONCE avoids running another view during steady play. At most the
## input and output panoramas coexist, without a synchronous GPU readback.
func _flatten(owner: Node) -> Dictionary:
	if _flatten_shader==null:
		_flatten_shader = Shader.new()
		var code := SHADER.replace("shader_type sky;","shader_type canvas_item;")
		code = code.replace("render_mode disable_fog;","render_mode unshaded, blend_disabled;")
		code = code.left(code.find("void sky()"))+"void fragment() { vec2 uv = UV * vec2(2.0,1.0);"+code.substr(code.find("vec3 incoming ="))
		_flatten_shader.code = code.replace("COLOR = incoming;","COLOR = vec4(incoming,1.0);")
	var draw := ShaderMaterial.new()
	draw.shader = _flatten_shader
	for uniform in ["indices","palette","old_indices","old_palette","prior_indices","prior_palette",
			"layout_old","layout_now","layout_prior","amount","prior_amount"]:
		draw.set_shader_parameter(uniform,material.get_shader_parameter(uniform))
	var previous := _snapshot
	_snapshot = SubViewport.new()
	_snapshot.size = Vector2i(1024,220)
	_snapshot.disable_3d = true
	_snapshot.use_hdr_2d = true
	_snapshot.render_target_update_mode = SubViewport.UPDATE_ONCE
	var quad := ColorRect.new()
	quad.size = Vector2(_snapshot.size)
	quad.material = draw
	_snapshot.add_child(quad)
	owner.add_child(_snapshot)
	RenderingServer.frame_post_draw.connect(func():
		if is_instance_valid(quad): quad.queue_free()
		if is_instance_valid(previous): previous.queue_free(),CONNECT_ONE_SHOT)
	var image := _snapshot.get_texture()
	return {"indices":image,"palette":image,"layout":Vector3(0,-1,0)}


static func target(state: Dictionary, profile: Dictionary) -> Dictionary:
	var hour := float(state.minute)/60.0
	var progress := clampf((hour-state.hours[0])/float(state.hours[1]-state.hours[0]),0,1)
	var signed_time := progress*2.0-1.0
	var curved := 0.5+0.5*signf(signed_time)*pow(absf(signed_time),float(profile.get("curve",2.0)))
	var frame := clampi(int(curved*64.0),0,63) if state.daylight else 0
	if state.daylight and profile.has("frames"): frame = int(profile.frames[frame])
	var offset: int = SEASON[state.season]
	var rain: bool = state.profile in ["Rain","Thunder"]
	var snow: bool = state.profile=="Snow"
	if rain or snow: offset = (4 if rain else 6)+posmod(int(state.day),2)
	var archive := int(profile.get("archive",int(BASE.get(state.category,24))+offset))
	var clear: bool = not state.daylight and profile.get("clear_night",not rain and not snow)
	if not state.daylight and profile.has("night_image"): return {"image":profile.night_image}
	if not clear and profile.has("image"): return {"image":profile.image}
	return {"archive":archive,"frame":63-frame if frame>=32 else frame,"night":clear,
		"flip":frame<32,"stars":clear and profile.get("stars",true)}

func _init(classic: RefCounted, exports: RefCounted = null, window := false, framed := false) -> void:
	source = classic
	media = exports
	var shader := Shader.new()
	if window:
		var pane := SHADER.replace("shader_type sky;","shader_type spatial;")
		pane = pane.replace("render_mode disable_fog;","render_mode unshaded, fog_disabled, cull_disabled;")
		pane = pane.replace("void sky() {","void fragment() { vec3 ray = -(mat3(INV_VIEW_MATRIX)*VIEW);")
		shader.code = pane.replace("EYEDIR","ray").replace("COLOR = incoming;",PANE_FINISH if framed else "ALBEDO = incoming;")
	# Outdoor sky participation is controlled by Environment.fog_sky_affect.
	# Window and intermediate blend shaders still bypass outdoor fog.
	else: shader.code = SHADER.replace("render_mode disable_fog;","")
	material.shader = shader

func _bind(frame: Dictionary, old: bool) -> void:
	material.set_shader_parameter("old_indices" if old else "indices",frame.indices)
	material.set_shader_parameter("old_palette" if old else "palette",frame.palette)
	material.set_shader_parameter("layout_old" if old else "layout_now",frame.layout)

func update(owner: Node, state: Dictionary, profile: Dictionary, seconds: float) -> bool:
	var key := target(state,profile)
	# Each family of eight SKY archives shares one clear night file.
	if key.get("night",false): key.archive = int(key.archive)/8*8
	if current.get("key")==key:
		if seconds==0 and blend!=null: _finish()
		failure = {}
		return true
	var previous := current
	if key.has("image"):
		var result: Dictionary = media.export_resource(key.image.provider,key.image.key,"image") if media!=null else {"ok":false}
		if not result.ok or result.resource.width!=1024 or result.resource.height!=220:
			failure = {"kind":"missing_panorama","image":key.image}
			return false
		var image := Image.create_from_data(1024,220,false,Image.FORMAT_RGBA8,result.resource.rgba)
		var texture := ImageTexture.create_from_image(image)
		current = {"key":key,"indices":texture,"palette":texture,"layout":Vector3(0,-1,0),"horizon":image.get_pixel(0,219)}
	else:
		var data: Dictionary = source.sky_frame(key.archive,key.frame,key.night)
		if not data.ok:
			failure = data
			return false
		var pixels := Image.create_from_data(512,data.height*(1 if key.night else 2),false,Image.FORMAT_R8,data.pixels)
		var colors := Image.create_from_data(256,1,false,Image.FORMAT_RGB8,data.palette)
		current = {"key":key,"indices":ImageTexture.create_from_image(pixels),"palette":ImageTexture.create_from_image(colors),
			"layout":Vector3(float(key.flip),float(not key.night),float(key.stars)),"horizon":data.horizon}
	failure = {}
	uploads += 1
	if previous.is_empty() or seconds==0:
		_bind(current,false)
		_finish()
	else:
		var reuse := false
		if blend!=null:
			blend.kill()
			var amount: float = material.get_shader_parameter("amount")
			if amount<=0:
				reuse = true # Multiple targets before a frame only replace the destination.
			elif material.get_shader_parameter("prior_amount")<1.0 and DisplayServer.get_name()!="headless":
				previous = _flatten(owner)
				material.set_shader_parameter("prior_amount",1.0)
				material.set_shader_parameter("prior_indices",current.indices)
				material.set_shader_parameter("prior_palette",current.palette)
			else:
				material.set_shader_parameter("prior_indices",previous_frame.indices)
				material.set_shader_parameter("prior_palette",previous_frame.palette)
				material.set_shader_parameter("layout_prior",previous_frame.layout)
				material.set_shader_parameter("prior_amount",amount)
		_bind(current,false)
		if not reuse:
			previous_frame = previous
			_bind(previous,true)
		material.set_shader_parameter("amount",0.0)
		blend = owner.create_tween()
		blend.tween_property(material,"shader_parameter/amount",1.0,seconds)
		blend.tween_callback(_finish)
	return true

func _finish() -> void:
	if is_instance_valid(_snapshot):
		_snapshot.queue_free()
		_snapshot = null
	if blend!=null:
		blend.kill()
		blend = null
	material.set_shader_parameter("amount",1.0)
	material.set_shader_parameter("prior_amount",1.0)
	material.set_shader_parameter("prior_indices",current.indices)
	material.set_shader_parameter("prior_palette",current.palette)
	previous_frame = {}
	_bind(current,true)
