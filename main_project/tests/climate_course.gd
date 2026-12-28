extends RefCounted
## Installed through normal discovery. One new weather ID, dependent ZIP
## and a loose winner. Retain the powers override in all three processes.
const Fast = preload("res://tests/fast_travel_cases.gd")
const Music = preload("res://scripts/data/dungeon_music_policy.gd")
const Doors = preload("res://tests/ph_crossing_mods.gd")
const GROUP := "Coast"
const SKY := "Squall"
const MARKET := "rmb-00000-0010-record-00498-16"

static func install(a,c) -> bool:
	var root: String = c.mods.root
	var base: Dictionary = a.manifest("coast")
	base.content = ["coast.json"]
	base.capabilities = ["data.dungeon-crossing-v1"]
	var rows := {}
	for season in ["summer","winter","fall","spring"]: rows[season] = {SKY:1}
	var policy := {"groups":{"Woodlands":GROUP},"profiles":{SKY:"Thunder"},"weather":{GROUP:rows},
		"intervals":{GROUP:{SKY:[0.05025,0.05025]}},"schedules":{"default":[6,18,16,8]}}
	a.write(root.path_join("Mods/Coast/mod.json"),JSON.stringify(base))
	a.write(root.path_join("Mods/Coast/coast.json"),JSON.stringify(Fast._policy(policy)))
	var zip: Dictionary = a.manifest("harbor")
	zip.content = ["roof.json","music.json"]
	zip.capabilities = ["data.dungeon-crossing-v1","data."+Music.VERSION]
	zip.dependencies = [{"id":"coast"}]
	var frames := range(64)
	frames.fill(21)
	var style := {"atmosphere":{SKY:{"archive":20,"fog":0.014,"blend":0,"stars":false,
		"frames":frames,"ambient_scale":0.9,"sun_scale":0.75,"fog_color":[0.22,0.26,0.32]}},
		"windows":{MARKET:{"offset":[0,0.66,0.035],"size":[0.5,0.28],"framed":true}},
		"layers":{"roof":{"weather":SKY,"area":"building","loop":true,"sounds":[389],"gain":0.18},
			"far":{"area":"building","condition":"storm","sounds":[350],"flash":true,"delay":0.2}}}
	var music := Doors.envelope(Music.DOMAIN,Music.ENVIRONMENTS,"patch",[{"id":"rain","value":{"tracks":["song.raining"]}}])
	a.archive(root.path_join("Mods/Harbor.zip"),{"mod.json":JSON.stringify(zip),
		"roof.json":JSON.stringify(Fast._policy(style)),"music.json":JSON.stringify(music)})
	a.write(root.path_join("Overrides/climate.json"),JSON.stringify(Fast._policy({"schedules":{"default":[6,18,15,8]}})))
	c.mods.rescan()
	return c.mods.edit("coast","toggle").ok and c.mods.edit("harbor","toggle").ok and c.mods.save_profile().ok

static func publication(a,c) -> void:
	var row: Dictionary = c.providers.definitions.query(Doors.DOMAIN,"packs/ph","entrance").record
	for pair in [["profiles.Squall","coast"],["layers.roof","harbor"],["schedules.default","@loose"]]:
		a.check("winner "+pair[0],pair[1],row.fields.get("travel."+pair[0],{}).get("provider"))
	a.check("climate content locked",true,c.mods.locked and c.providers.definitions.preparation_gate().kind=="locked")

static func inspect_view(a, indoor: bool, label: String) -> void:
	var c: RefCounted = a.core
	var s: RefCounted = a.shell
	var state: Dictionary = c.climate.view
	var saved: Dictionary = c.world._state.weather
	var span: Array = saved.intervals.get(GROUP,[])
	var now: int = c.calendar.query().timestamp
	var layers: Node = s.environment_audio
	a.observations[label] = {"view":state,"weather":saved.duplicate(true),"layers":layers.live.keys(),
		"failures":layers.failures.duplicate(),"voices":s.local_audio.voices.keys(),"music":s.dungeon_music._policy.get("playlist",""),
		"memory":OS.get_static_memory_usage()}
	a.check(label+" current interval",true,state.weather==SKY and state.profile=="Thunder" and span.size()==3 and span[2]==state.profile and span[0]<=now and now<span[1])
	a.check(label+" exposure",not indoor,c.timed_effects.career._environment(now).sun)
	a.check(label+" appropriate rain",true,s.local_audio.voices.has("environment:roof" if indoor else "environment:rain")
		and not s.local_audio.voices.has("environment:rain" if indoor else "environment:roof"))
	if not indoor:
		var sky: RefCounted = c.provider._lighting.classic_sky
		var count: int = sky.uploads
		c.provider._lighting.apply(state,false)
		a.check(label+" current view reused",true,count>0 and sky.uploads==count and sky.current.key.archive==20)
		a.check(label+" custom fog",true,is_equal_approx(c.provider._lighting._environment.fog_density,0.014))
		var lighting: Node = c.provider._lighting
		var hour := float(state.minute)/60.0
		var day := sin(PI*clampf((hour-state.hours[0])/(state.hours[1]-state.hours[0]),0,1))
		a.check(label+" custom daylight frame and color",true,sky.current.key.frame==21 and lighting._environment.fog_light_color.is_equal_approx(Color(0.22,0.26,0.32)))
		a.check(label+" weather light scales",true,is_equal_approx(lighting._sun.light_energy,lighting._profile.sun_energy*day*0.39*0.75) and is_equal_approx(lighting._environment.ambient_light_energy,lighting._profile.ambient_energy*(0.17+0.83*sqrt(day))*0.39*0.9))
		if DisplayServer.get_name()!="headless":
			var drops: CPUParticles3D = lighting._precipitation
			a.check(label+" covered rain initialized",true,drops.local_coords and drops.amount==1152 and drops.preprocess==drops.lifetime and drops.mesh.material.albedo_color.a>0.3)
		a.check(label+" rain selection","rain",s.dungeon_music._policy.get("playlist"))
		a.check(label+" authored music",["song.raining"],s.dungeon_music._policy.get("profile",{}).get("tracks"))
	else:
		a.check(label+" shop music","shop",s.dungeon_music._policy.get("playlist"))
		var window: Node = c.provider._lighting.get_node_or_null("ExteriorWindow")
		if label=="cold_market":
			a.check("missing optional window art stays local",true,is_instance_valid(window) and window.diagnostic.get("kind")=="missing_panorama" and not window._pane.visible)
		else:
			a.check(label+" authored sky pane",true,is_instance_valid(window) and window.diagnostic.is_empty() and window.frames.current.key.archive==20)
		a.check(label+" exact market",MARKET,c.world._state.area.get("entrance"))
		a.check(label+" roof gain",true,is_equal_approx(layers.live.get("roof",{}).get("gain",-1),0.18))

static func wait_inside(a) -> bool:
	inspect_view(a,true,"before_wait")
	if DisplayServer.get_name()!="headless": await a.capture(a.host,"storm-market")
	var c: RefCounted = a.core
	var mixer: Node = a.shell.environment_audio
	var prefs: RefCounted = mixer.audio.providers.combat_preferences
	var original: String = prefs.value("combat/flashing")
	for mode in ["off","normal","reduced"]:
		a.check("flash preference "+mode,true,prefs.select("combat/flashing",mode).ok)
		var layer: Dictionary = mixer.live.far
		layer.remaining = 0
		mixer._spot("far",layer,0)
		a.check("storm flash "+mode,mode!="off",is_instance_valid(mixer.flash))
		if mode=="reduced": a.check("flash attenuation",true,mixer.flash.light_energy<=0.25)
		a.check("authored thunder delay "+mode,true,layer.pending.has("delay") and layer.pending.delay>0)
		mixer._cancel_spots()
		a.check("no paused backlog "+mode,{},layer.pending)
	prefs.select("combat/flashing",original)
	var audio: Node = a.shell.local_audio
	var id := "environment:roof"
	var serial: int = audio.voices.get(id,{}).get("serial",-1)
	var cue: Dictionary = mixer.live.far
	cue.remaining = 0
	mixer._spot("far",cue,0)
	mixer._spot("far",cue,0.25)
	a.check("thunder admitted",true,audio.voices.has("environment:far"))
	var silence: int = mixer.requests.acquire("storm-video",mixer.scope,0)
	a.check("suppression retires thunder only",true,not audio.voices.has("environment:far") and not is_instance_valid(mixer.flash) and audio.voices[id].serial==serial)
	mixer.requests.release(silence,"storm-video")
	a.check("no stale thunder on release",true,not audio.voices.has("environment:far") and cue.pending.is_empty() and cue.remaining>0)
	var end: int = c.climate.deadline
	var view: Control = a.shell.rest_view
	if not view.open().ok: return false
	var rest: RefCounted = c.rest
	if not rest.start("loiter","1").ok: return false
	for i in 1200:
		if not rest.active(): break
		rest.advance(0.05,true)
		if i%24==0: await a.frames(1)
	view.close()
	await a.frames(4)
	a.check("wait crossed weather with same voice",true,not rest.active() and c.climate.deadline>end and serial>=0 and audio.voices.get(id,{}).get("serial")==serial)
	inspect_view(a,true,"after_wait")
	return not rest.active()

static func reader(a,saved: Dictionary) -> void:
	var c: RefCounted = a.core
	var w: RefCounted = c.world
	var hold: int = c.gates.acquire("created-observe","",["simulation","input"])
	a.observations.preflight = w.save_validate(saved.state.world.payload)
	await a.load_slot(saved.identity)
	a.check("cold market ready",true,c.snapshot().ready and w._state.area.kind=="building")
	if not c.snapshot().ready: return
	var clock: Dictionary = c.calendar.query()
	a.check("retained storm and timestamp",true,a.Equal.equal_input(saved.state.world.payload.weather,w._state.weather) and clock.timestamp==int(saved.state.time.payload.timestamp) and clock.fraction==int(saved.state.time.payload.fraction))
	var outgoing: Dictionary = a.snapshot()
	var prior: String = w._scope
	var bad: Dictionary = a.variant_slot(saved.identity,"weather")
	if bad.is_empty(): return
	await a.load_slot(bad)
	a.check("missing current weather rejects before retirement",true,a.outcomes.back().kind=="Failed" and c.snapshot().ready and w._scope==prior)
	if a.shell.save_picker.active(): a.shell.save_picker.back()
	a.check("failed preflight preserves outgoing state",true,a.Equal.equal_input(outgoing,a.snapshot()))
	await a.load_slot(saved.identity)
	a.check("same generation still usable",true,c.snapshot().ready and a.Equal.equal_input(saved.state.world.payload.weather,w._state.weather))
	c.gates.release(hold,"created-observe")
	a.shell.render()
	if a.shell.windows.top().get("window")=="pause": a.select_control("Resume")
	await a.settle()
	inspect_view(a,true,"cold_market")
	if DisplayServer.get_name()!="headless": await a.capture(a.host,"cold-market")
	var doors := preload("res://tests/ph_crossing_cases.gd").new()
	doors.host = a.host
	doors.shell = a.shell
	doors.core = c
	doors.sandbox = a.sandbox
	doors.stage = a.stage
	doors.observations = a.observations
	doors.doorway = w._state.traversal.doorway
	w.crossing.finished.connect(doors._finished)
	w.crossing.observer = doors._mark
	var link: Dictionary = w._assembly().building_link(w._ticket,MARKET)
	if link.is_empty(): return
	doors.aim(link.exit.position)
	await a.frames(6)
	var travel := Fast.new()
	a.host.get_tree().process_frame.connect(doors._sample_frame)
	var exited: bool = await travel.towns._trip(doors,travel.map.move,"exterior")
	a.host.get_tree().process_frame.disconnect(doors._sample_frame)
	a.checks.append_array(doors.checks)
	w.crossing.observer = Callable()
	w.crossing.finished.disconnect(doors._finished)
	if not exited: return
	await a.frames(8)
	inspect_view(a,false,"street_return")
	if DisplayServer.get_name()!="headless": await a.capture(a.host,"street-return")
	a.check("same market street",travel.AWAY,w.presence(w._scope).town)
	a.observations.created_complete = true
