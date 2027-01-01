extends "res://scripts/av/precipitation.gd"
## TIME supplies a committed outdoor target. No RNG, saved nodes or gameplay
## exposure in the renderer. A covered landing always snaps to its target.
var _profile: Dictionary
var _stock_mist := false
var _sun: DirectionalLight3D
var _sky: ProceduralSkyMaterial
var classic_sky: RefCounted
var _target := []
var _environment: Environment
var _channels := {}
var _fog_target := []
var _fog_blend: Tween
const Data = preload("res://scripts/data/world_presentation.gd")

static func _rgb(value: Array) -> Color:
	return Color(value[0],value[1],value[2])

func prepare(registry: RefCounted, landscape := false) -> Dictionary:
	var selected: Dictionary = registry.query(Data.DOMAIN,"catalog","exterior-daylight")
	if not selected.ok: return {"ok":false,"reason":"Missing exterior daylight presentation."}
	var profile: Dictionary = selected.record.value
	# Match the shipped input only. A mod patch to a different daylight
	# property must neither undo calibration nor replace an authored mist.
	var mist_source: Dictionary = selected.record.fields.mist
	_stock_mist = str(mist_source.provider).begins_with("@shipped/") and profile.mist==0.006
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
	# Only the reflection probe uses this filtered cubemap. The visible
	# panorama samples the original indices and ambient uses its own color.
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	sky.sky_material = material
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = _rgb(profile.ambient)
	environment.ambient_light_energy = profile.ambient_energy
	environment.fog_enabled = profile.mist > 0
	environment.fog_density = DENSITY.Sunny if _stock_mist else profile.mist
	environment.fog_light_color = _rgb(profile.horizon)
	environment.fog_sky_affect = 0
	environment.fog_sun_scatter = 0
	environment.fog_aerial_perspective = 0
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
	prepare_precipitation()
	return {"ok":true}

# DFU 1.1.1 DaggerfallUnityGame.unity, WeatherManager. Inverse metres.
const DENSITY := {"Sunny":0.0005,"Cloudy":0.0005,"Overcast":0.0008,
	"Fog":0.05,"Rain":0.003,"Snow":0.003,"Thunder":0.003}
# Brightness and the original weather multipliers for authored daylight mist.
const WEATHER := {"Sunny":[1.0,1.0],"Cloudy":[0.81,1.15],"Overcast":[0.61,1.5],
	"Fog":[0.63,3.6],"Rain":[0.55,1.9],"Snow":[0.79,2.1],"Thunder":[0.39,2.2]}

func apply(state: Dictionary, covered: bool) -> void:
	var effect: String = state.get("profile",state.weather)
	var settings: Dictionary = state.get("atmosphere",{})
	var seconds := 0.0 if covered else float(settings.get("blend",0.5))
	var target := [state.minute,state.hours,state.get("category"),state.get("season"),effect,settings,state.get("day")]
	if not covered and _target==target: return
	_target = target
	_weather(effect,seconds)
	var hour := float(state.minute)/60.0
	var dawn := float(state.hours[0])
	var dusk := float(state.hours[1])
	var arc := clampf((hour-dawn)/(dusk-dawn),0,1)
	var day := sin(PI*arc)
	var clouds: Array = WEATHER[effect]
	var brightness: float = (0.17+0.83*sqrt(day))*clouds[0]
	var sky := _rgb(_profile.sky).lerp(Color("697487"),1.0-float(clouds[0]))
	var horizon := _rgb(_profile.horizon).lerp(Color("ee9974"),(1.0-day)*0.6)
	var fog_color := horizon*brightness
	if classic_sky!=null:
		if classic_sky.update(self,state,settings,seconds):
			if _environment.sky.sky_material!=classic_sky.material: _environment.sky.sky_material = classic_sky.material
			fog_color = classic_sky.current.horizon
		else:
			_environment.sky.sky_material = _sky
			push_warning("Classic sky unavailable. Using the exterior palette.")
	if _environment.sky.sky_material==_sky:
		_channel(_sky,"sky_top_color",sky*brightness,seconds)
		_channel(_sky,"sky_horizon_color",horizon*brightness,seconds)
		_channel(_sky,"ground_horizon_color",horizon*brightness,seconds)
		_channel(_sky,"ground_bottom_color",_rgb(_profile.ground)*brightness,seconds)
	_channel(_environment,"ambient_light_energy",_profile.ambient_energy*brightness*settings.get("ambient_scale",1.0),seconds)
	var density: float = DENSITY[effect] if _stock_mist else _profile.mist*clouds[1]
	var heavy: bool = effect=="Fog" and not settings.has("fog_range") and settings.get("fog",density)>0
	if heavy: fog_color = Color(0.5,0.5,0.5)
	_channel(_environment,"fog_light_color",_rgb(settings.fog_color) if settings.has("fog_color") else fog_color,seconds)
	_channel(_environment,"fog_sky_affect",float(heavy),seconds)
	_fog(settings,density,seconds)
	_channel(_sun,"light_energy",_profile.sun_energy*day*clouds[0]*settings.get("sun_scale",1.0),seconds)
	_channel(_sun,"rotation_degrees",Vector3(_profile.sun_degrees[0]*day,_profile.sun_degrees[1]+(arc-0.5)*160.0,0),seconds)

## Each property has a single owner. A new sun angle must not prolong
## an unchanged weather fade. Covered and instantaneous targets always snap.
func _channel(owner: Object, key: String, value: Variant, seconds: float) -> void:
	if _channels.has(key):
		if seconds>0 and _channels[key].value==value: return
		_channels[key].tween.kill()
		_channels.erase(key)
	if owner.get(key)==value: return
	if seconds==0:
		owner.set(key,value)
		return
	var tween := create_tween()
	_channels[key] = {"value":value,"tween":tween}
	tween.tween_property(owner,key,value,seconds)
	tween.tween_callback(func(): _channels.erase(key))

## Depth and exponential fog have different units. Fade the outgoing
## mode to zero before switching, then fade the new mode up from zero.
func _fog(settings: Dictionary, density: float, seconds: float) -> void:
	var distances: Array = settings.get("fog_range",[])
	var amount := float(settings.get("fog",density if distances.is_empty() else 1.0))
	var target := [amount,distances]
	if seconds>0 and target==_fog_target: return
	_fog_target = target
	if _fog_blend!=null:
		_fog_blend.kill()
		_fog_blend = null
	var mode := Environment.FOG_MODE_EXPONENTIAL if distances.is_empty() else Environment.FOG_MODE_DEPTH
	if seconds==0:
		_set_mode(distances)
		_environment.fog_enabled = amount>0
		_environment.fog_density = amount
		return
	_fog_blend = create_tween()
	if not _environment.fog_enabled: _environment.fog_density = 0
	_environment.fog_enabled = true
	if mode!=_environment.fog_mode:
		if _environment.fog_density>0:
			seconds *= 0.5
			_fog_blend.tween_property(_environment,"fog_density",0.0,seconds)
		_fog_blend.tween_callback(_set_mode.bind(distances))
	elif not distances.is_empty():
		_fog_blend.tween_property(_environment,"fog_depth_begin",float(distances[0]),seconds)
		_fog_blend.parallel().tween_property(_environment,"fog_depth_end",float(distances[1]),seconds)
		_fog_blend.parallel()
	_fog_blend.tween_property(_environment,"fog_density",amount,seconds)
	if amount==0: _fog_blend.tween_callback(_environment.set.bind("fog_enabled",false))
	_fog_blend.tween_callback(func(): _fog_blend = null)

func _set_mode(distances: Array) -> void:
	if distances.is_empty():
		_environment.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	else:
		_environment.fog_mode = Environment.FOG_MODE_DEPTH
		_environment.fog_depth_begin = distances[0]
		_environment.fog_depth_end = distances[1]
	# Godot resets density to 1 (depth) or 0.01 (exponential) on mode
	# changes. Start the incoming tween at zero. Snaps set their amount next.
	_environment.fog_density = 0
