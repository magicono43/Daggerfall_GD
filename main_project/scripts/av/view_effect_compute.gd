extends CompositorEffect
## Per-camera trusted post-transparent passes. No gameplay or main-thread nodes.
## RD buffers are used only inside the render callback. Configuration crosses a mutex.
const CODE := """
#version 450
layout(local_size_x=8,local_size_y=8,local_size_z=1) in;
layout(rgba16f,set=0,binding=0) uniform readonly image2D source_image;
layout(rgba16f,set=0,binding=1) uniform writeonly image2D destination;
layout(set=0,binding=2) uniform sampler2D depth_image;
layout(set=0,binding=3) uniform sampler2D velocity_image;
layout(push_constant,std430) uniform Parameters { vec4 size_stage; vec4 effect; mat4 inverse_projection; } p;
vec4 pixel(ivec2 q) { return imageLoad(source_image,clamp(q,ivec2(0),ivec2(p.size_stage.xy)-1)); }
void main() {
 ivec2 q=ivec2(gl_GlobalInvocationID.xy); ivec2 size=ivec2(p.size_stage.xy);
 if(any(greaterThanEqual(q,size))) return;
 vec2 uv=(vec2(q)+0.5)/vec2(size);
 vec4 color=pixel(q); int stage=int(p.size_stage.z);
 float depth=texelFetch(depth_image,q,0).r;
 if(stage==0 && depth>0.000001) {
  vec4 point=p.inverse_projection*vec4(uv*2.0-1.0,depth,1.0);
  int radius=int(round(p.effect.z*clamp(abs(abs(point.z/point.w)-p.effect.x)/p.effect.y,0.0,1.0)));
  color=(color*4.0+pixel(q+ivec2(radius,0))+pixel(q-ivec2(radius,0))+pixel(q+ivec2(0,radius))+pixel(q-ivec2(0,radius)))/8.0;
 } else if(stage==1 && p.size_stage.w>0.5 && depth>0.000001) {
  vec2 velocity=clamp(texelFetch(velocity_image,q,0).xy*p.effect.x,vec2(-0.05),vec2(0.05))*vec2(size);
  color=(color+pixel(q+ivec2(round(velocity*0.25)))+pixel(q+ivec2(round(velocity*0.5)))+pixel(q+ivec2(round(velocity*0.75))))/4.0;
 } else if(stage==2) {
  vec3 glow=vec3(0.0);
  for(int y=-1;y<=1;y++) for(int x=-1;x<=1;x++) { vec4 light=pixel(q+ivec2(x,y)*2); glow+=max(light.rgb-vec3(p.effect.y),vec3(0.0))*light.a; }
  glow*=p.effect.x/9.0; color.rgb+=glow;
  color.a=max(color.a,clamp(max(glow.r,max(glow.g,glow.b)),0.0,1.0));
 }
 imageStore(destination,q,color);
}
"""
var _mutex := Mutex.new()
var _configuration := {}
var _epoch := 0
var _seen_epoch := -1
var _rd: RenderingDevice
var _shader := RID()
var _pipeline := RID()
var _sampler := RID()
var _scratch := RID()
var _size := Vector2i.ZERO
var _status := {"ok":true,"frames":0,"kind":"inactive"}

func _init() -> void:
	effect_callback_type = EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	access_resolved_color = true; access_resolved_depth = true
	needs_motion_vectors = true

func configure(configuration: Dictionary) -> void:
	needs_motion_vectors = 1 in configuration.get("stages",[])
	_mutex.lock(); _configuration = configuration.duplicate(true); _epoch += 1; _mutex.unlock()

func reset() -> void:
	_mutex.lock(); _epoch += 1; _mutex.unlock()

func status() -> Dictionary:
	_mutex.lock(); var result := _status.duplicate(true); _mutex.unlock(); return result

func _report(ok: bool, kind: String, bypassed: Array = []) -> void:
	_mutex.lock(); _status = {"ok":ok,"kind":kind,"frames":int(_status.frames)+1,"bypassed":bypassed.duplicate()}; _mutex.unlock()

func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE or _rd == null: return
	for rid in [_shader,_sampler,_scratch]:
		if rid.is_valid(): _rd.free_rid(rid)

func _prepare(size: Vector2i) -> bool:
	if _rd == null: _rd = RenderingServer.get_rendering_device()
	if _rd == null: return false
	if not _shader.is_valid():
		var source := RDShaderSource.new(); source.source_compute = CODE
		var spirv := _rd.shader_compile_spirv_from_source(source)
		if not spirv.compile_error_compute.is_empty(): _report(false,spirv.compile_error_compute); return false
		_shader = _rd.shader_create_from_spirv(spirv)
		if not _shader.is_valid(): return false
		_pipeline = _rd.compute_pipeline_create(_shader)
		_sampler = _rd.sampler_create(RDSamplerState.new())
	if size == _size and _scratch.is_valid(): return true
	var format := RDTextureFormat.new()
	format.width = size.x; format.height = size.y
	format.format = RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT
	format.usage_bits = RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT | RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT
	var candidate := _rd.texture_create(format,RDTextureView.new())
	if not candidate.is_valid():
		if candidate.is_valid(): _rd.free_rid(candidate)
		return false
	for old in [_scratch]:
		if old.is_valid(): _rd.free_rid(old)
	_scratch = candidate; _size = size
	_seen_epoch = -1
	return true

func uniform(binding: int, type: int, ids: Array) -> RDUniform:
	var result := RDUniform.new(); result.binding = binding; result.uniform_type = type
	for id in ids: result.add_id(id)
	return result

func _render_callback(callback: int, data: RenderData) -> void:
	if callback != EFFECT_CALLBACK_TYPE_POST_TRANSPARENT: return
	_mutex.lock(); var config := _configuration.duplicate(true); var epoch := _epoch; _mutex.unlock()
	if config.is_empty(): return
	var buffers: RenderSceneBuffersRD = data.get_render_scene_buffers()
	if buffers == null or buffers.get_view_count() != 1: _report(false,"unsupported_render_buffers"); return
	var size := buffers.get_internal_size()
	if size.x < 1 or size.y < 1 or not _prepare(size): _report(false,"effect_allocation_failed"); return
	var color := buffers.get_color_layer(0)
	var depth := buffers.get_depth_layer(0)
	var velocity := buffers.get_velocity_layer(0) if buffers.has_texture("render_buffers","velocity") else RID()
	var projection: Projection = data.get_render_scene_data().get_cam_projection().inverse()
	var stages: Array = config.get("stages",[]).duplicate()
	var bypassed: Array = []
	if not depth.is_valid():
		for pair in [[0,"depth-of-field"],[1,"motion-blur"]]:
			if pair[0] in stages: stages.erase(pair[0]); bypassed.append(pair[1])
		depth = color # Unused compatible sampler for the remaining color-only pass.
	if not velocity.is_valid():
		if 1 in stages: stages.erase(1); bypassed.append("motion-blur")
		velocity = depth
	for stage in stages.duplicate():
		if stage in config.get("fail_stages",[]) or config.get("dependencies",{}).get(stage,[]).any(func(required: int): return required not in stages):
			stages.erase(stage); bypassed.append(["depth-of-field","motion-blur","bloom"][stage])
	# No old color frame is sampled, including after a camera cut.
	if stages.is_empty(): stages.append(-1)
	for stage: int in stages:
		var parameters := PackedFloat32Array([size.x,size.y,stage,1.0 if epoch == _seen_epoch else 0.0])
		parameters.append_array(config.get("dof",[4.0,3.0,3.0,0.0]) if stage == 0 else config.get("motion",[0.6,0.0,0.0,0.0]) if stage == 1 else config.get("bloom",[0.2,0.7,0.0,0.0]))
		for column in 4:
			for row in 4: parameters.append(projection[column][row])
		# Engine color buffers are storage images, without copy-from usage.
		# A separate compute copy avoids read/write races during neighborhood passes.
		var copy_set := UniformSetCacheRD.get_cache(_shader,0,[uniform(0,RenderingDevice.UNIFORM_TYPE_IMAGE,[color]),uniform(1,RenderingDevice.UNIFORM_TYPE_IMAGE,[_scratch]),uniform(2,RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE,[_sampler,depth]),uniform(3,RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE,[_sampler,velocity])])
		parameters[2] = -1
		var copy_list := _rd.compute_list_begin()
		_rd.compute_list_bind_compute_pipeline(copy_list,_pipeline)
		_rd.compute_list_bind_uniform_set(copy_list,copy_set,0)
		_rd.compute_list_set_push_constant(copy_list,parameters.to_byte_array(),parameters.size()*4)
		_rd.compute_list_dispatch(copy_list,ceili(size.x/8.0),ceili(size.y/8.0),1)
		_rd.compute_list_end()
		parameters[2] = stage
		var set := UniformSetCacheRD.get_cache(_shader,0,[uniform(0,RenderingDevice.UNIFORM_TYPE_IMAGE,[_scratch]),uniform(1,RenderingDevice.UNIFORM_TYPE_IMAGE,[color]),uniform(2,RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE,[_sampler,depth]),uniform(3,RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE,[_sampler,velocity])])
		var list := _rd.compute_list_begin()
		_rd.compute_list_bind_compute_pipeline(list,_pipeline)
		_rd.compute_list_bind_uniform_set(list,set,0)
		_rd.compute_list_set_push_constant(list,parameters.to_byte_array(),parameters.size()*4)
		_rd.compute_list_dispatch(list,ceili(size.x/8.0),ceili(size.y/8.0),1)
		_rd.compute_list_end()
	_seen_epoch = epoch
	_report(bypassed.is_empty(),"applied" if bypassed.is_empty() else "required_effect_input_unavailable",bypassed)
