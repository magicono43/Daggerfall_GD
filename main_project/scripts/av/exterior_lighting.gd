extends Node3D
## Fixed outdoor daylight for the bounded provider. No simulation clock,
## weather state, per-frame light updates or saved render resources.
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
	return {"ok":true}
