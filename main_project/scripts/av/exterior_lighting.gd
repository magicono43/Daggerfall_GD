extends Node3D
## TIME supplies a committed outdoor target. No RNG, saved nodes or gameplay
## exposure in the renderer. A covered landing always snaps to its target.
var _profile: Dictionary
var _sun: DirectionalLight3D
var _sky: ProceduralSkyMaterial
var _environment: Environment
var _blend: Tween
var _precipitation: GPUParticles3D
var _fall := ""
var camera: Camera3D
const Data = preload("res://scripts/data/world_presentation.gd")

static func _rgb(value: Array) -> Color:
	return Color(value[0],value[1],value[2])

func prepare(registry: RefCounted, landscape := false) -> Dictionary:
	var selected: Dictionary = registry.query(Data.DOMAIN,"catalog","exterior-daylight")
	if not selected.ok: return {"ok":false,"reason":"Missing exterior daylight presentation."}
	var profile: Dictionary = selected.record.value
	var material := ProceduralSkyMaterial.new()
	material.sky_top_color = _rgb(profile.sky)
	material.sky_horizon_color = _rgb(profile.horizon)
	material.ground_horizon_color = _rgb(profile.ground)
	material.ground_bottom_color = material.ground_horizon_color
	if landscape and profile.mist > 0:
		# A hillside can reveal the lower sky beyond the visible mist.
		# Blend from the same horizon to the configured ground at nadir.
		material.ground_horizon_color = material.sky_horizon_color
		material.ground_curve = 0.08
	material.sky_curve = 0.29
	var sky := Sky.new()
	sky.sky_material = material
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = _rgb(profile.ambient)
	environment.ambient_light_energy = profile.ambient_energy
	environment.fog_enabled = profile.mist > 0
	environment.fog_density = profile.mist
	environment.fog_light_color = _rgb(profile.horizon)
	environment.fog_sky_affect = 0
	var atmosphere := WorldEnvironment.new()
	atmosphere.environment = environment
	add_child(atmosphere)
	var sun := DirectionalLight3D.new()
	sun.light_color = _rgb(profile.sun)
	sun.light_energy = profile.sun_energy
	sun.light_specular = 0.0
	sun.shadow_enabled = false
	sun.rotation_degrees = Vector3(profile.sun_degrees[0],profile.sun_degrees[1],0)
	add_child(sun)
	_profile = profile
	_sun = sun
	_sky = material
	_environment = environment
	return {"ok":true}

const WEATHER := {"Sunny":[1.0,1.0],"Cloudy":[0.81,1.15],"Overcast":[0.61,1.5],
	"Fog":[0.63,3.6],"Rain":[0.55,1.9],"Snow":[0.79,2.1],"Thunder":[0.39,2.2]}

func apply(state: Dictionary, covered: bool) -> void:
	_weather(state.weather,covered)
	var hour := float(state.minute)/60.0
	var dawn := float(state.hours[0])
	var dusk := float(state.hours[1])
	var arc := clampf((hour-dawn)/(dusk-dawn),0,1)
	var day := sin(PI*arc)
	var clouds: Array = WEATHER[state.weather]
	var brightness: float = (0.17+0.83*sqrt(day))*clouds[0]
	var sky := _rgb(_profile.sky).lerp(Color("697487"),1.0-float(clouds[0]))
	var horizon := _rgb(_profile.horizon).lerp(Color("ee9974"),(1.0-day)*0.6)
	var values := [[_sky,"sky_top_color",sky*brightness],[_sky,"sky_horizon_color",horizon*brightness],
		[_sky,"ground_horizon_color",horizon*brightness],[_sky,"ground_bottom_color",_rgb(_profile.ground)*brightness],
		[_environment,"ambient_light_energy",_profile.ambient_energy*brightness],
		[_environment,"fog_light_color",horizon*brightness],[_environment,"fog_density",_profile.mist*clouds[1]],
		[_sun,"light_energy",_profile.sun_energy*day*clouds[0]],
		[_sun,"rotation_degrees",Vector3(_profile.sun_degrees[0]*day,_profile.sun_degrees[1]+(arc-0.5)*160.0,0)]]
	if _blend!=null: _blend.kill()
	if not covered: _blend = create_tween().set_parallel()
	for row in values:
		if covered: row[0].set(row[1],row[2])
		else: _blend.tween_property(row[0],row[1],row[2],0.5)

## One visual-only, bounded shower. It belongs to this exterior, never
## follows the camera indoors and has no bearing on MAGIC exposure.
func _weather(sky: String, covered: bool) -> void:
	if DisplayServer.get_name()=="headless" or not is_instance_valid(camera):
		set_process(false)
		return
	var next := "snow" if sky=="Snow" else ("rain" if sky in ["Rain","Thunder"] else "")
	if next==_fall and not covered: return
	if is_instance_valid(_precipitation):
		_precipitation.free()
		_precipitation = null
	_fall = next
	set_process(not next.is_empty())
	if next.is_empty(): return
	var flakes := next=="snow"
	var particles := GPUParticles3D.new()
	particles.amount = 768 if flakes else 1152
	particles.lifetime = 4.0 if flakes else 0.85
	particles.preprocess = particles.lifetime if covered else 0.0
	particles.visibility_aabb = AABB(Vector3(-13,-10,-13),Vector3(26,20,26))
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cloud := ParticleProcessMaterial.new()
	cloud.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	cloud.emission_box_extents = Vector3(9,0.25,9)
	cloud.direction = Vector3(0.08,-1.0,0.04)
	cloud.spread = 16 if flakes else 2
	cloud.gravity = Vector3(0,-0.16 if flakes else -2.4,0)
	cloud.initial_velocity_min = 1.6 if flakes else 9.5
	cloud.initial_velocity_max = 2.1 if flakes else 10.5
	particles.process_material = cloud
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED if flakes else BaseMaterial3D.BILLBOARD_FIXED_Y
	material.albedo_color = Color(0.88,0.9,0.97,0.68 if flakes else 0.34)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.024,0.024) if flakes else Vector2(0.007,0.18)
	quad.material = material
	particles.draw_pass_1 = quad
	particles.position = camera.global_position+Vector3.UP*4.0
	_precipitation = particles
	add_child(particles)

func _process(_delta: float) -> void:
	if is_instance_valid(_precipitation) and is_instance_valid(camera):
		_precipitation.position = camera.global_position+Vector3.UP*4.0
	else: set_process(false)
