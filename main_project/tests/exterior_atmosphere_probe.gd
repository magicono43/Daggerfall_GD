extends RefCounted
## Weather package and day change, or isolated AV comparisons after load.
## The latter leave TIME and player pose intact and release the test view.
const Foliage = preload("res://scripts/av/terrain_foliage.gd")
const Mods = preload("res://tests/ph_crossing_mods.gd")
const Travel = preload("res://tests/fast_travel_cases.gd")

static func install(mods: RefCounted) -> bool:
	var root: String = mods.root.path_join("Mods/Weather")
	var manifest := {"manifest_version":1,"id":"weather","version":"1.0.0","name":"Weather",
		"content":["mist.json","weather.json"],"capabilities":["data.dungeon-crossing-v1","data.world-presentation-v1"]}
	var daylight := Mods.envelope("av.world-presentation","catalog","patch",[{"id":"exterior-daylight","value":{"mist":0.002}}])
	var policy := {"profiles":{"Mist":"Cloudy"},"weather":{"Woodlands":{"winter":{"Mist":1}}},
		"atmosphere":{"Mist":{"fog":0.1,"stars":false},"Overcast":{"fog":0,"blend":0}}}
	if not Mods._put(root.path_join("mod.json"),manifest): return false
	if not Mods._put(root.path_join("mist.json"),daylight): return false
	if not Mods._put(root.path_join("weather.json"),Travel._policy(policy)): return false
	var bad := {"atmosphere":{"Sunny":{"image":{"provider":"weather","key":"missing"}}}}
	if not Mods._put(mods.root.path_join("Overrides/a-sky.json"),Travel._policy(bad)): return false
	var replacement := {"atmosphere":{"Mist":{"fog_range":[2,30],"fog_color":[0.1,0.65,0.15],
		"ambient_scale":0.25,"sun_scale":0.5,"blend":0.5}}}
	if not Mods._put(mods.root.path_join("Overrides/b-mist.json"),Travel._policy(replacement)): return false
	daylight.entries[0].value = {"sun_energy":1.0}
	if not Mods._put(mods.root.path_join("Overrides/c-sun.json"),daylight): return false
	return Mods._enable(mods,"weather")

static func weather(h, route: RefCounted) -> void:
	var registry: RefCounted = h.host.controller.providers.definitions
	var row: Dictionary = registry.query(Mods.DOMAIN,"packs/ph","entrance").record
	var light: Dictionary = registry.query("av.world-presentation","catalog","exterior-daylight").record
	var climate: RefCounted = h.core.climate
	var lighting: Node = h.core.provider._lighting
	var env: Environment = lighting._environment
	h.check("locked owners",true,registry.preparation_gate().kind=="locked" and row.fields["travel.atmosphere.Overcast"].provider=="weather" and row.fields["travel.atmosphere.Mist"].provider=="@loose")
	h.check("daylight leaves",["weather","@loose"],[light.fields.mist.provider,light.fields.sun_energy.provider])
	h.check("restored zero mist",true,not env.fog_enabled and env.fog_density==0)
	if h.rendered: await route._picture(h,"zero")
	var clear: Dictionary = climate.view.merged({"profile":"Sunny","atmosphere":{}},true)
	lighting.apply(clear,true)
	h.check("daylight mist preserved",true,is_equal_approx(env.fog_density,0.002))
	if h.rendered: await route._picture(h,"authored")
	lighting.apply(climate.view,true)
	if not route.timer._advance(h,129600000,"new-day"): return
	await h.frames(75)
	var view: Dictionary = climate.view
	h.observations.custom = [view,env.fog_density,env.fog_light_color,env.ambient_light_energy,lighting._sun.light_energy]
	h.check("new weather selected by TIME",true,view.weather=="Mist" and view.profile=="Cloudy" and view.daylight)
	h.check("whole weather key replaced",true,not view.atmosphere.has("stars") and not view.atmosphere.has("fog") and view.atmosphere.blend==0.5)
	h.check("loose green range",true,env.fog_mode==Environment.FOG_MODE_DEPTH and env.fog_enabled and env.fog_density==1 and env.fog_depth_begin==2 and env.fog_depth_end==30 and env.fog_light_color.is_equal_approx(Color(0.1,0.65,0.15)))
	h.check("light scales",true,env.ambient_light_energy>0.14 and env.ambient_light_energy<0.16 and lighting._sun.light_energy>0.39 and lighting._sun.light_energy<0.41)
	if h.rendered:
		await route._picture(h,"mist")
		var image: Image = h.shell.view_camera.get_viewport().get_texture().get_image()
		var far_wall := image.get_pixel(200,300)
		var middle := image.get_pixel(440,300)
		var sign := image.get_pixel(1030,300)
		h.observations.fog_pixels = [far_wall,middle,sign]
		var error := far_wall-env.fog_light_color
		h.check("green fog on distant wall",true,Vector3(error.r,error.g,error.b).length()<0.015)
		h.check("depth ramp from sign through tower",true,sign.g<middle.g and middle.g<far_wall.g and middle.g>middle.r*2)

static func inspect(h, route: RefCounted) -> void:
	var c: RefCounted = h.core
	var lighting: Node = c.provider._lighting
	var state: Dictionary = c.climate.view.duplicate(true)
	var hold: int = c.gates.acquire("inspect-climate",c.world._scope,["simulation","input"])
	var player: Camera3D = h.shell.view_camera
	var camera := Camera3D.new()
	camera.fov = player.fov
	camera.far = player.far
	camera.near = player.near
	player.get_parent().add_child(camera)
	camera.global_transform = player.global_transform
	camera.make_current()
	var env: Environment = lighting._environment
	var window: RefCounted = c.world.residency._window
	var bank: Dictionary = window.coverage.active[window._center].art
	var atlas: Material = bank.combined.material
	var sky: RefCounted = lighting.classic_sky
	h.observations.atmosphere = {}
	var logbook: Dictionary = h.observations.atmosphere
	logbook.pose = [camera.global_transform,camera.fov,camera.far,env.tonemap_exposure]
	if not state.daylight:
		await _lamp(h,route,camera)
		camera.global_transform = player.global_transform
		await _split(h,route,camera,bank)
		camera.global_transform = player.global_transform
		for season in ["summer","winter"]:
			window.refresh_season(season)
			lighting.apply(state.merged({"season":season},true),true)
			await h.frames(4)
			logbook[season] = bank.selection
			await route._picture(h,season)
		h.check("season returns to snowy trees",true,logbook.summer.nature!=bank.selection.nature and bank.selection.nature==505)
	else:
		for effect in ["Sunny","Overcast","Fog","Sunny"]:
			var name: String = "dusk" if logbook.has("Fog") else effect
			var minute := 1050 if name=="dusk" else 720
			var next := state.merged({"profile":effect,"weather":effect,"minute":minute},true)
			lighting.apply(next,true)
			logbook[name] = [env.fog_density,env.fog_light_color,sky.current.horizon,sky.current.key,env.fog_sky_affect,lighting._sun.rotation_degrees]
			h.check(name+" horizon",true,env.fog_light_color.is_equal_approx(Color(0.5,0.5,0.5) if effect=="Fog" else sky.current.horizon))
			h.check(name+" sky",float(effect=="Fog"),env.fog_sky_affect)
			camera.global_transform = player.global_transform
			await route._picture(h,name)
			camera.global_position += Vector3.UP*30
			var sun: Vector3 = lighting._sun.global_basis.z
			camera.look_at(camera.global_position+Vector3(sun.x,-0.09,sun.z))
			await route._picture(h,name+"-sun")
			camera.rotate_y(PI)
			await route._picture(h,name+"-opposite")
		h.check("clock and weather reuse atlas",true,bank.combined.material==atlas)
	lighting.apply(state,true)
	player.make_current()
	camera.free()
	c.gates.release(hold,"inspect-climate")
	h.check("presentation only",state,c.climate.view)

# Put a copy of an actual tall stock placement in clear air. The same sector
# buffer and materials render on both sides of the distance split.
class Sample extends RefCounted:
	var groups := []
	var count := 1

static func _split(h, route: RefCounted, camera: Camera3D, bank: Dictionary) -> void:
	var detail := Sample.new()
	var tallest := 1
	for record in range(1,32):
		if bank.trees[record].size.y>bank.trees[tallest].size.y: tallest = record
		detail.groups.append(PackedVector4Array())
	detail.groups[tallest-1] = PackedVector4Array([Vector4.ZERO])
	var patch := Node3D.new()
	camera.get_parent().add_child(patch)
	Foliage.populate(patch,detail,Vector3.ZERO,bank.combined,bank.distant)
	camera.global_position += Vector3.UP*120
	camera.fov = 12
	camera.global_basis = Basis.IDENTITY
	var height: float = bank.trees[tallest].size.y
	h.observations.atmosphere.split = [tallest,height]
	for distance in [199,201]:
		var name := "split"+str(distance)
		patch.global_position = camera.global_position+Vector3(0,-height*0.5,-distance)
		await route._picture(h,name)
		patch.hide()
		await route._picture(h,name+"-hidden")
		patch.show()
	patch.free()
	camera.fov = h.shell.view_camera.fov

static func _lamp(h, route: RefCounted, camera: Camera3D) -> void:
	var r: RefCounted = h.core.world.residency
	var nearest := INF
	var plant := Vector3.ZERO
	var board: Node3D
	var lamp: OmniLight3D
	var target := Vector3.ZERO
	var lamps := []
	for job: Dictionary in r._jobs.values():
		for light: OmniLight3D in job.unit.root.find_children("*","OmniLight3D",true,false):
			if light.is_visible_in_tree(): lamps.append(light)
	for job: Dictionary in r._jobs.values():
		for group in job.unit.root.get_meta("exterior_art").scenery:
			for item in group.items:
				var p: Vector3 = group.view.to_global(item.anchor)
				if absf(p.x-camera.global_position.x-15.1)<0.01 and absf(p.z-camera.global_position.z-7.375)<0.01: target = p
				for light: OmniLight3D in lamps:
					var distance := p.distance_to(light.global_position)
					if distance<nearest:
						nearest = distance
						plant = p
						board = group.view
						lamp = light
	var reach := INF
	for light: OmniLight3D in lamps: reach = minf(reach,target.distance_to(light.global_position))
	h.check("canopy and lamp control",true,not target.is_zero_approx() and reach>7 and nearest<7)
	if lamp==null: return
	h.observations.atmosphere.lamp = [reach,nearest,plant,lamp.global_position,lamp.omni_range,lamp.light_energy]
	var direction := (camera.global_position-plant).slide(Vector3.UP).normalized()
	camera.global_position = plant+direction*5.0+Vector3.UP*1.5
	camera.look_at(plant+Vector3.UP*1.5)
	await route._picture(h,"lamp")
	var energy := lamp.light_energy
	lamp.light_energy = 0
	await route._picture(h,"lamp-off")
	board.hide()
	await route._picture(h,"lamp-off-hidden")
	lamp.light_energy = energy
	await route._picture(h,"lamp-hidden")
	board.show()
	await route._picture(h,"lamp-restored")
