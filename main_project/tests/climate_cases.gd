extends RefCounted
const Climate = preload("res://scripts/time/exterior_climate.gd")
const Policy = preload("res://scripts/data/travel_policy.gd")
const Calendar = Climate.Calendar
const Crossings = preload("res://scripts/time/calendar_crossings.gd")
const SkyFrames = preload("res://scripts/av/classic_sky.gd")
const Music = preload("res://scripts/data/dungeon_music_policy.gd")
const Selector = preload("res://scripts/av/dungeon_music.gd")
const World = preload("res://scripts/world/local_session.gd")
const Career = preload("res://scripts/magic/career_passives.gd")
const Layers = preload("res://scripts/data/environment_layers.gd")

class Draw:
	extends RefCounted
	var index := 0
	var draws := 0
	func bounded(limit: int) -> Dictionary:
		draws += 1
		return {"ok":true,"value":index%limit}

class TestClock:
	extends RefCounted
	signal settled(outcome: Dictionary)
	var now: int
	func query() -> Dictionary:
		return {"calendar":Calendar.context(now,{"weekday":{"rule":"monthly"},"seasons":{"winter":2,"spring":92,"summer":182,"fall":272}})}

class Timeline:
	extends RefCounted
	var calendar := TestClock.new()
	var stream := Draw.new()
	var randomness: RefCounted:
		get: return self
	func source(_session, _owner, _purpose) -> Dictionary:
		return {"ok":true,"source":stream}

static func _advance_weather(step: int, stop: int) -> Dictionary:
	var c := Timeline.new()
	var climate := Climate.new(c)
	var rows := {"fall":{"Drizzle":1},"winter":{"Snow":1},"summer":{"Sunny":1},"spring":{"Rain":1}}
	climate.policy = Policy.merge(Policy.STOCK,{"weather":{"Away":rows,"Home":rows},"profiles":{"Drizzle":"Rain"},
		"intervals":{"Away":{"Drizzle":[9,9],"Snow":[10,10],"Rain":[1,1],"Sunny":[2,2]},"Home":{"Drizzle":[6,6],"Snow":[8,8],"Rain":[1,1],"Sunny":[2,2]}}})
	var now := Calendar.DAY-3600000
	c.calendar.now = now
	var state := Climate.initial(now)
	if not climate.start_intervals(state,now,c.calendar.query().calendar.season,c.stream): return {}
	state.groups.Desert = "Sunny"
	var checkpoints := []
	var runs := 0
	while now<stop:
		var end := mini(stop,mini(now+step,climate.next_change(now)))
		var due := end==climate.deadline
		c.calendar.now = end
		var event := {"session":"elapsed","old":now,"new":end}
		if not climate._advance(event,state): return {}
		if due:
			checkpoints.append([end,state.groups.duplicate()])
			if not climate._advance(event,state): return {}
		now = end
		runs += 1
	return {"weather":state,"draws":c.stream.draws,"checkpoints":checkpoints,"steps":runs}

static func _timing(h) -> void:
	var end := Calendar.DAY*3+1800000
	var small := _advance_weather(60000,end)
	var jump := _advance_weather(Calendar.DAY*7,end)
	h.check("multi-day seasonal steps",true,not small.is_empty() and small.weather==jump.weather and small.checkpoints==jump.checkpoints)
	h.check("two initial, six home, five away, no duplicates",13,jump.draws)
	h.check("expired daily, offscreen retained",{"Away":"Snow","Home":"Snow"},jump.weather.groups)
	h.check("first span crosses midnight",Calendar.DAY+5*3600000,jump.checkpoints.front()[0])
	var interrupted := _advance_weather(Calendar.DAY*7,Calendar.DAY+5*3600000-1)
	h.check("interruption never consumes future draw",2,interrupted.draws)
	h.check("next millisecond renews only home",{"Away":"Drizzle","Home":"Snow"},jump.checkpoints.front()[1])
	h.observations.elapsed_weather = [small.steps,jump.steps,jump.draws]
	h.observations.selection_cost = []
	for count in [0,64]:
		var row := {"Sunny":1}
		for i in count: row["Weather"+str(i)] = 1
		var source := Draw.new()
		var clock := Timeline.new()
		var climate := Climate.new(clock)
		var start := Time.get_ticks_usec()
		for i in 1000: Climate.select(row,source)
		var elapsed := Time.get_ticks_usec()-start
		start = Time.get_ticks_usec()
		for i in 10000: climate.next_change(i)
		h.observations.selection_cost.append([count+1,elapsed,Time.get_ticks_usec()-start,source.draws])

static func run(h) -> void:
	_timing(h)
	var source := Draw.new()
	var row: Dictionary = Policy.ROWS.Desert.summer
	for n in [0,84,85,99]:
		source.index = n
		h.check("desert summer "+str(n),"Sunny" if n<85 else "Cloudy",Climate.select(row,source))
	h.check("single draw per selection",4,source.draws)
	var patch := {"profiles":{"Drizzle":"Rain"},"weather":{"Coast":{}},"groups":{"Woodlands":"Coast"},
		"intervals":{"Coast":{"Drizzle":[0.00125,0.00125],"Snow":[1,2]}}}
	for season in Policy.ROWS.Desert:
		patch.weather.Coast[season] = {"Drizzle":1,"Sunny":0} if season!="winter" else {"Snow":1}
	h.check("new type, group and ranges","",Policy.validate(patch))
	var policy := Policy.merge(Policy.STOCK,patch)
	var daily := Climate.initial(0)
	var timeline := Timeline.new()
	var climate := Climate.new(timeline)
	var settings := Policy.merge(Policy.STOCK,{"profiles":{"Drizzle":"Rain"}})
	Climate.retain_daily(daily,"Desert","Drizzle","Rain")
	Climate.retain_daily(daily,"Mountains","Snow","Snow")
	h.check("offscreen daily binding",true,Climate.valid(daily,"building") and Climate.compatible(daily,settings,0))
	h.check("native daily field names",true,preload("res://scripts/save/bounded_json.gd").plain(daily))
	settings.profiles.Drizzle = "Thunder"
	h.check("changed daily binding",false,Climate.compatible(daily,settings,0))
	daily.daily_profiles.Away = "Rain"
	h.check("orphan daily binding",false,Climate.valid(daily,"building"))
	daily.daily_profiles.erase("Away")
	h.check("daily aliases expire with daily draw",true,climate._advance({"new":Calendar.DAY},daily) and not daily.has("daily_profiles") and daily.groups.is_empty())
	h.check("stock binding cannot silently change",false,Climate.compatible(Climate.initial(0).merged({"groups":{"Desert":"Rain"}},true),Policy.merge(Policy.STOCK,{"profiles":{"Rain":"Snow"}}),0))
	for fault in [{"profiles":{"Wind":"bogus"}},{"weather":{"Desert":{"winter":{"Rain":-1}}}},
			{"weather":{"Desert":{"winter":{"Rain":0}}}},{"intervals":{"Coast":{"Drizzle":[0,1]}}},
			{"intervals":{"Coast":{"Drizzle":[1,0.5]}}},{"intervals":{"Coast":{"Drizzle":[0.0000001,1]}}},
			{"schedules":{"default":[15,8,17,8]}},{"atmosphere":{"Rain":{"curve":0}}},
			{"atmosphere":{"Rain":{"frames":[0,1]}}},{"atmosphere":{"Rain":{"fog_range":[50,10]}}},
			{"atmosphere":{"Rain":{"fog":1.1}}},{"atmosphere":{"Rain":{"ambient_scale":-1}}},
			{"atmosphere":{"Rain":{"sun_scale":-1}}},{"atmosphere":{"Rain":{"fog_color":[0,2,0]}}},
			{"layers":{"bad":{"weather":"Missing","sounds":[1]}}},{"layers":{"bad":{"sounds":[389],"wait":[0,4]}}}]:
		h.check("reject "+str(fault),false,Policy.validate(Policy.merge(patch,fault)).is_empty())
	var saved := Climate.initial(Calendar.DAY-1)
	var before: int = source.draws
	h.check("fixed duration",true,Climate.renew(saved,policy,"Coast",Calendar.DAY-1,"fall",source))
	h.check("fixed one draw",1,source.draws-before)
	h.check("exclusive millisecond end",Calendar.DAY+4499,saved.intervals.Coast[1])
	saved.day = 1
	h.check("prior season remains valid",true,Climate.compatible(saved,policy,Calendar.DAY+4498))
	h.check("expired cannot restore",false,Climate.compatible(saved,policy,Calendar.DAY+4499))
	h.check("incoming season",true,Climate.renew(saved,policy,"Coast",Calendar.DAY+4499,"winter",source) and saved.groups.Coast=="Snow")
	h.check("uniform extra draw",3,source.draws-before)
	var changed := policy.duplicate(true)
	changed.intervals.Coast.Snow = [3,6]
	changed.weather.Coast.winter = {"Drizzle":1}
	h.check("future weights and duration preserve live interval",true,Climate.compatible(saved,changed,Calendar.DAY+4500))
	changed.profiles.erase("Snow")
	h.check("required ID missing",false,Climate.compatible(saved,changed,Calendar.DAY+4500))
	h.check("checks draw nothing",3,source.draws-before)
	var schedules := {"schedules":{"default":[5,21,17,8],"default@winter":[7,17,16,8],"r":[6,19,17,9],"r@winter":[8,15,15,7]}}
	for pair in [["r","winter",8],["r","summer",6],["s","winter",7],["s","summer",5]]:
		h.check("schedule "+str(pair),pair[2],Policy.hours(schedules,pair[0],pair[1])[0])
	for pair in [[6,"dawn"],[8,"city_lights_off"],[12,"midday"],[17,"city_lights_on"],[18,"dusk"],[24,"midnight"]]:
		var at: int = pair[0]*3600000
		h.check("exclusive start "+pair[1],[],Crossings.daylight(at,at+1,[6,18,17,8]))
		h.check("inclusive end "+pair[1],[{"timestamp":at,"marker":pair[1]}],Crossings.daylight(at-1,at,[6,18,17,8]))
	var zones := [{"min":[0,0,0],"max":[1,2,3],"exposed":false}]
	var layout := "packs/ph#privateers-hold"
	var patch_zone := {"zones":{layout:zones}}
	zones[0].precipitation = true
	h.check("shelter rejects precipitation",false,Policy.validate(patch_zone).is_empty())
	zones[0].exposed = true
	h.check("daily weather required for authored opening",true,Policy.validate(patch_zone).is_empty() and Policy.needs_weather(Policy.merge(Policy.STOCK,patch_zone),layout))
	zones[0].erase("precipitation")
	zones[0].exposed = false
	h.check("stock indoor opening stays lazy",false,Policy.needs_weather(Policy.STOCK,layout))
	for pos in [Vector3.ZERO,Vector3(1,0,0)]:
		h.check("actor shelter "+str(pos),pos.x==1,World.exposed_at(true,pos,zones))
	var prison := {"outside":false,"dungeon":false,"prison":true,"holy":false}
	var hours := {"dawn_hour":6,"dusk_hour":18}
	h.check("unknown custody fails",false,Career.exposure(43200000,prison,hours).ok)
	prison.exposed = true
	h.check("exposed custody",true,Career.exposure(43200000,prison,hours).sun)
	prison.exposed = false
	h.check("sheltered custody",false,Career.exposure(43200000,prison,hours).sun)
	var view := {"minute":360,"daylight":true,"profile":"Sunny","season":"winter","day":1,"category":"Woodlands","hours":[6,18,17,8]}
	for minute in [360,720,1079,1080]:
		view.minute = minute
		view.daylight = minute<1080
		var sky := SkyFrames.target(view,{})
		h.check("classic sky "+str(minute),true,sky.archive==19 and sky.frame>=0 and sky.frame<=31 and sky.night==(minute==1080) and sky.stars==sky.night)
	view.profile = "Thunder"
	var night := SkyFrames.target(view,{})
	h.check("inclement night",true,not night.night and not night.stars and night.frame==0 and night.archive==21)
	var image := {"provider":"storm","key":"night"}
	h.check("dedicated storm night",{"image":image},SkyFrames.target(view,{"night_image":image}))
	var mapping := range(64)
	mapping[0] = 35
	h.check("storm night keeps zero",night,SkyFrames.target(view,{"frames":mapping}))
	view.minute = 360
	view.daylight = true
	var mapped := SkyFrames.target(view,{"frames":mapping})
	h.check("mapped slot and orientation",true,mapped.frame==28 and not mapped.flip)
	mapping[63] = 64
	h.check("invalid frame",false,Policy.validate({"atmosphere":{"Rain":{"frames":mapping}}}).is_empty())
	h.check("classic epoch opening",363,Calendar.to_classic(Calendar.CLASSIC_EPOCH+523530*60000).minute/1440)
	h.check("PH seed",0,Selector.classic_index(4382,15))
	h.check("court overrides tavern","court",Music.setting({"court":true,"kind":"building","type":15,"faction":0}))
	for pair in [["Fog","overcast"],["Thunder","rain"],["Sunny","sunny"]]:
		h.check("outdoor pool "+pair[0],pair[1],Music.setting({"kind":"exterior","daylight":true,"type":1,"weather":pair[0]}))
		h.check("night pool "+pair[0],"night",Music.setting({"kind":"exterior","daylight":false,"type":1,"weather":pair[0]}))
	h.check("stock layers","",Layers.validate(Layers.STOCK,Policy.PROFILES))

static func _pipelines() -> Dictionary:
	var counts := {}
	for name: String in ClassDB.class_get_integer_constant_list("Performance"):
		if name.begins_with("PIPELINE_COMPILATIONS_"):
			counts[name.trim_prefix("PIPELINE_COMPILATIONS_")] = Performance.get_monitor(ClassDB.class_get_integer_constant("Performance",name))
	return counts

static func _draws(count: int) -> Array:
	var rows := []
	var last := Time.get_ticks_usec()
	var tick := Engine.get_physics_frames()
	for i in count:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		rows.append([now-last,Engine.get_physics_frames()-tick])
		last = now
		tick = Engine.get_physics_frames()
	return rows

## Controlled presentation inputs after the real writer. TIME and its
## saved generation stay untouched throughout the retarget measurement.
static func retarget(h) -> void:
	var c: RefCounted = h.core
	var lighting: Node = c.provider._lighting
	var sky: RefCounted = lighting.classic_sky
	var original: Dictionary = c.climate.view.duplicate(true)
	var hold: int = c.gates.acquire("weather-observe",c.world._scope,["simulation","input"])
	# Exclude synchronous screenshot encoding and the next catch-up frame.
	await _draws(4)
	var costs := {"dry":await _draws(12)}
	h.observations.rain = costs
	costs.pipelines = [_pipelines()]
	h.check("dry before first rain",true,lighting._showers.is_empty() and not lighting.is_processing())
	var before := Time.get_ticks_usec()
	var uploads: int = sky.uploads
	var rain := original.merged({"profile":"Thunder","atmosphere":{"blend":1.0}},true)
	# Same first step as apply(). The second call must reuse this target.
	lighting._weather("Thunder",1.0)
	costs.rain_us = Time.get_ticks_usec()-before
	var first: Object = lighting._precipitation
	lighting.apply(rain,false)
	var prepare := Time.get_ticks_usec()-before
	# Multiple physics ticks can precede a single draw during first use.
	await RenderingServer.frame_post_draw
	var first_frame := Time.get_ticks_usec()-before
	costs.rain_frames = await _draws(6)
	costs.pipelines.append(_pipelines())
	h.check("no on-draw pipeline compilation",costs.pipelines[0].DRAW,costs.pipelines[1].DRAW)
	h.check("bounded rain uses prepared draw",true,first is CPUParticles3D and first.local_coords and first.mesh==lighting._quads.rain and first.amount==1152 and first.fixed_fps==30)
	h.check("first rain persists",true,first==lighting._precipitation and lighting._showers.size()==1)
	var amount: float = sky.material.get_shader_parameter("amount")
	var energy: float = lighting._sun.light_energy
	var source: Object = lighting._precipitation
	before = Time.get_ticks_usec()
	var snow := rain.merged({"profile":"Snow"},true)
	lighting._weather("Snow",1.0)
	costs.snow_us = Time.get_ticks_usec()-before
	lighting.apply(snow,false)
	var change := Time.get_ticks_usec()-before
	h.check("retarget from actual blend",true,amount>0 and amount<1 and is_equal_approx(amount,sky.material.get_shader_parameter("prior_amount")) and lighting._sun.light_energy==energy and lighting._showers.size()==2)
	await RenderingServer.frame_post_draw
	var snow_frame := Time.get_ticks_usec()-before
	costs.pipelines.append(_pipelines())
	await RenderingServer.frame_post_draw
	var live: float = sky.material.get_shader_parameter("amount")
	h.check("snow started visibly",true,live>0 and live<1.0)
	before = Time.get_ticks_usec()
	lighting.apply(rain,false)
	var fold := Time.get_ticks_usec()-before
	h.check("return reuses emitter",true,lighting._precipitation==source and lighting._showers.size()==2)
	h.check("three live frames folded into the next fade",true,is_instance_valid(sky._snapshot) and sky.previous_frame.layout.y==-1)
	await RenderingServer.frame_post_draw
	var fold_frame := Time.get_ticks_usec()-before
	await RenderingServer.frame_post_draw
	h.observations.weather_draw_us = [first_frame,snow_frame,fold,fold_frame,live]
	h.check("snapshot draw released",true,is_instance_valid(sky._snapshot) and sky._snapshot.get_child_count()==0)
	var end := rain.merged({"daylight":false,"minute":1140,"atmosphere":{"blend":0}},true)
	lighting.apply(end,false)
	h.check("immediate storm night",true,sky.blend==null and sky.current.key.frame==0 and not sky.current.key.night and not sky.current.key.stars and lighting._showers.size()==1)
	await h.frames(3)
	await h.capture(h.host,"storm-night")
	lighting.apply(original,true)
	h.check("retired storm",true,lighting._showers.is_empty() and sky.previous_frame.is_empty() and sky._snapshot==null and c.climate.view==original)
	h.observations.retarget = [prepare,change,amount,sky.uploads-uploads,OS.get_static_memory_usage()]
	await _draws(5)
	before = Time.get_ticks_usec()
	lighting.apply(rain,false)
	costs.repeat_us = Time.get_ticks_usec()-before
	costs.repeat_frames = await _draws(8)
	var ranged := rain.merged({"atmosphere":{"fog_range":[2,35],"blend":0,"ambient_scale":0.0,"sun_scale":0.0}},true)
	lighting.apply(ranged,false)
	var env: Environment = lighting._environment
	h.check("immediate depth mode",true,env.fog_mode==Environment.FOG_MODE_DEPTH and env.fog_depth_begin==2 and env.fog_depth_end==35 and env.fog_density==1 and lighting._sun.light_energy==0 and env.ambient_light_energy==0)
	lighting.apply(rain,false)
	var fade: Tween = lighting._fog_blend
	lighting.apply(rain.merged({"minute":rain.minute+1},true),false)
	h.check("unchanged fog keeps fade",true,is_instance_valid(fade) and lighting._fog_blend==fade)
	fade.custom_step(0.6)
	h.check("fog switched at zero",true,env.fog_mode==Environment.FOG_MODE_EXPONENTIAL and env.fog_density<1)
	lighting.apply(original,true)
	h.check("covered snaps all channels",true,lighting._fog_blend==null and lighting._channels.is_empty() and env.fog_mode==Environment.FOG_MODE_EXPONENTIAL)
	h.check("no dry emitter processing",true,lighting._showers.is_empty() and not lighting.is_processing())
	c.gates.release(hold,"weather-observe")
