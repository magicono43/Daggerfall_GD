extends "res://tests/magic_health_cases.gd"
## Controlled owner-clock driver; real geometry, CHAR effects, AV and audio mixer.
const AV = preload("res://scripts/data/spell_presentation.gd")
const MediaFixture = preload("res://tests/replacement_fixture.gd")
var cues := [] # Fixture evidence only, never production/SAVE histories.
var _av_root := ""
var _av_profile := {}
func result() -> Dictionary:
	var r := super.result(); r.fixture = "spell-presentation-v1"; return r
func tick(ms: int) -> Dictionary:
	core.gates.release(hold,"casting-test"); hold = 0
	var settled: Dictionary = shell.ground.retry_activity()
	var clock: Dictionary = core.advance_calendar_frame(shell,float(ms)/1000.0) if settled.ok else settled
	var r: Dictionary = core.casting.advance(core._calendar_current.duplicate(true)) if clock.ok else clock
	if r.ok: shell.spell_presentation.advance(core._calendar_current)
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
	return r
func cue_observed(event: Dictionary) -> void:
	check("cue is an exact current owner notification",true,core.casting.cue_current(event))
	cues.append(event.duplicate(true))
	var pending: int = shell.spell_presentation.pending_audio.size()
	var impact_count: int = shell.spell_presentation.impacts.size()
	shell.spell_presentation.present(event.duplicate(true))
	check("same notification cannot queue twice",pending,shell.spell_presentation.pending_audio.size())
	check("same notification cannot create another impact",impact_count,shell.spell_presentation.impacts.size())
func install_av_mod() -> void:
	_av_root = host.controller.mods.root.path_join("Mods/SpellPresentation")
	var package := manifest("spell.review")
	package.content = ["exports.json","profile.json","mapping.json"]
	package.capabilities = ["data."+AV.VERSION,"data.media-v1"]
	write(_av_root.path_join("mod.json"),JSON.stringify(package))
	for i in 2:
		var image := Image.create(64,64,false,Image.FORMAT_RGBA8); image.fill(Color.TRANSPARENT)
		for y in 64:
			for x in 64:
				if Vector2(x-31.5,y-31.5).length() < 28: image.set_pixel(x,y,Color("30dd70") if i == 0 else Color("4080ff"))
		image.save_png(_av_root.path_join("frame"+str(i)+".png"))
	var samples := PackedByteArray(); samples.resize(22050*2)
	for i in 22050: samples.encode_s16(i*2,int(sin(TAU*500*i/22050.0)*12000))
	var wave := AudioStreamWAV.new(); wave.mix_rate = 22050; wave.format = AudioStreamWAV.FORMAT_16_BITS; wave.data = samples
	wave.save_to_wav(_av_root.path_join("tone.wav"))
	write(_av_root.path_join("exports.json"),JSON.stringify(MediaFixture.envelope("exports","add",[MediaFixture.export_entry("one","frame0.png"),MediaFixture.export_entry("two","frame1.png"),MediaFixture.export_entry("tone","tone.wav","pcm-wav-v1","audio")])))
	var baseline: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/presentation.json"))
	_av_profile = baseline.entries.filter(func(e: Dictionary): return e.id == "fire")[0].value
	for visual in [_av_profile.flight,_av_profile.impact]:
		visual.source = {"kind":"images","frames":[{"provider":"spell.review","key":"one"},{"provider":"spell.review","key":"two"}]}
		visual.blood = true
	_av_profile.flight.fps = 100; _av_profile.flight.height_metres = 0.35
	_av_profile.impact.fps = 10
	_av_profile.cast_audio.clip = {"provider":"spell.review","key":"tone"}; _av_profile.cast_audio.player = "world-impact"
	_av_profile.impact_audio.clip = {"provider":"spell.review","key":"tone"}
	write(_av_root.path_join("profile.json"),JSON.stringify({"domain":AV.DOMAIN,"path":"profiles","operation":"add","entries":[{"id":"review","value":_av_profile}]}))
	write(_av_root.path_join("mapping.json"),JSON.stringify({"domain":AV.DOMAIN,"path":"profiles","operation":"patch","entries":[{"id":"default","value":{"spells":{"starter-fire-dart":"review"},"budget":{"flights":1,"impacts":1,"audio":2}}}]}))
	host.controller.mods.rescan()
	if not host.controller.mods.pending().entries.any(func(e: Dictionary): return e.id == "spell.review" and e.enabled): host.controller.mods.edit("spell.review","toggle")
func invalid_av() -> void:
	var cases := []
	var bad := _av_profile.duplicate(true); bad.flight.fps = 0; cases.append(bad)
	bad = _av_profile.duplicate(true); bad.flight.source.frames[0].key = "missing"; cases.append(bad)
	bad = _av_profile.duplicate(true); bad.impact_audio.profile = "missing"; cases.append(bad)
	for i in cases.size():
		write(_av_root.path_join("profile.json"),JSON.stringify({"domain":AV.DOMAIN,"path":"profiles","operation":"add","entries":[{"id":"review","value":cases[i]}]}))
		host.controller.mods.rescan(); host.controller.check_content()
		check("invalid AV candidate rejects atomically "+str(i),false,host.controller.prepared_content.ok)
		check("invalid AV cannot publish MAGIC "+str(i),true,host.controller.providers.magic_data._index.is_empty())
	write(_av_root.path_join("profile.json"),JSON.stringify({"domain":AV.DOMAIN,"path":"profiles","operation":"add","entries":[{"id":"review","value":_av_profile}]}))
	host.controller.mods.rescan(); host.controller.check_content(); check("repaired AV candidate validates",true,host.controller.prepared_content.ok)
func render_frames(count := 3) -> void:
	for i in count: await host.get_tree().process_frame
func show_frames(count := 3) -> void:
	# Disable only the automatic physics driver. AV/audio still process/mix;
	# owner intervals are advanced explicitly by tick(), not by awaited wall time.
	var clock: Dictionary = facts(); var rng: Dictionary = core.randomness.snapshot()
	core.gates.release(hold,"casting-test"); hold = 0
	await render_frames(count)
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
	check("render/audio frames advance no owner facts",clock,facts())
	check("render/audio frames draw no gameplay RNG",rng,core.randomness.snapshot())

func check_menu_audio(id: String, window: String, choice := "") -> void:
	var audio: Node3D = shell.local_audio
	var av: Node3D = shell.spell_presentation
	check("active spell sound before "+window,true,audio.voices.has(id))
	if not audio.voices.has(id): return
	var voice: Dictionary = audio.voices[id]
	var duration: float = voice.node.stream.get_length()
	var counts: Dictionary = av.submissions.duplicate()
	var before := facts()
	var rng: Dictionary = core.randomness.snapshot()
	var flights: Dictionary = core.casting.visible_flights()
	var impact_age: int = av.impacts.get(id,{}).get("age_ns",-1)
	# Open a real window mid-clip, then overlap it with a stricter hold.
	core.gates.release(hold,"casting-test"); hold = 0
	var cursor: float = voice.node.get_playback_position()
	match window:
		"pause": shell.pause()
		"mod_preferences","translation_authoring":
			shell.pause()
			if window == "mod_preferences": host.open_preferences()
			else: host.open_authoring()
		"magic-choice":
			shell.sync_magic_choices()
			check("paid picker "+choice,choice,shell.windows.top().get("data",{}).get("kind"))
			check("picker still blocks saving "+choice,true,core.gates.blocked("save"))
		"inventory": shell.open_inventory()
		"character-sheet": shell.open_character()
		"message": shell.windows.open("message",core.snapshot().session,{"text":"Audio pause check"})
		"rest","rest-blocked":
			# The fixture drives physics explicitly. Deliver the normal R shortcut.
			await press(KEY_R)
			shell.deliver_input()
	shell.render()
	var actual: String = shell.windows.top().get("window","")
	check("ordinary window opened "+window,window,actual)
	var opened := actual == window
	if opened: check("menu suspension only "+window,true,core.gates.menu_pause_only())
	var continues: bool = opened and voice.node.playing and not voice.node.stream_paused
	check("active spell sound continues through "+window,true,continues)
	if continues:
		var technical: int = core.gates.acquire("technical-test",core.snapshot().session,["simulation"])
		check("independent hold still pauses sound under "+window,true,voice.node.stream_paused)
		core.gates.release(technical,"technical-test")
		if av.impacts.has(id) and DisplayServer.get_name() != "headless": await capture_impact(id,true)
		# Local audio can observe playing=false before the finished signal.
		# Measure the actual stream cursor and both owners' retirement instead.
		var last := cursor
		var deadline := Time.get_ticks_msec()+ceili(duration*1000)+500
		while audio.voices.has(id) and Time.get_ticks_msec() < deadline:
			last = maxf(last,voice.node.get_playback_position())
			await render_frames(1)
		await render_frames(2)
		var label := choice if not choice.is_empty() else window
		observations[label+"-"+id if stage == "rest" else label] = {"duration":duration,"opened":cursor,"last":last,"finished_signal":voice.finished}
		check("clip plays through "+window,true,last > cursor and last >= duration-0.15)
		check("natural finish under "+window,true,not audio.voices.has(id) and not av.voices.has(id))
		check("gameplay frozen under "+window,[false,before,flights,impact_age],[core.gates.simulation(),facts(),core.casting.visible_flights(),av.impacts.get(id,{}).get("age_ns",-1)])
		check("no gameplay draws under "+window,rng,core.randomness.snapshot())
		check("no new spell sound while paused "+label,counts,av.submissions)
	if window in ["mod_preferences","translation_authoring"]:
		check("editor closes over Pause",true,host.close_editor() and shell.windows.top().get("window") == "pause")
	if not actual.is_empty(): shell.options()
	await render_frames(3)
	# A paid picker has one genuinely unpresented cast of its own. Only
	# that new cue can start on dismissal, never the clip that just ended.
	if not choice.is_empty(): counts.release += 1
	if continues: check("closed "+window+" without replay",true,core.gates.simulation() and counts == av.submissions and not audio.voices.has(id))
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])

func paid_menu_sounds() -> void:
	# Begin with the healing sound. Each new spell opens a mandatory
	# choice while the previous release is still audible.
	for kind: String in ["recall","dispel","identify","create-item"]:
		var previous: String = "spell:"+cues.back().cast+":release"
		refill()
		var spell := "starter-dispel-magic" if kind == "dispel" else "starter-"+kind
		var start := begin_spell(spell)
		check("start "+kind,true,start.ok)
		if not start.ok: observations[spell] = start; return
		var release := tick(200)
		check("release "+kind,true,release.ok)
		if not release.ok: observations[spell] = release; return
		await check_menu_audio(previous,"magic-choice",kind)
		var recovery := tick(100)
		check("recover "+kind,true,recovery.ok)
		if not recovery.ok: return

func ordinary_menu_routes() -> void:
	# Check the actual gates synchronously at entry, including nested windows.
	# check_menu_audio separately measures the mixer through natural finish.
	core.gates.release(hold,"casting-test"); hold = 0
	for window: String in ["status-info","spellbook","automap","automap-child","pause","settings","controls","save-picker"]:
		match window:
			"status-info": shell.open_status()
			"spellbook": shell.open_spellbook()
			"automap": shell.open_automap()
			"automap-child": shell.automap_view.help_popup()
			"pause": shell.pause()
			"settings": shell.windows.open("settings",core.snapshot().session)
			"controls": shell.open_controls()
			"save-picker": shell.open_save_picker("load")
		var actual: String = shell.windows.top().get("window","")
		check("window route "+window,window,actual)
		if actual != window: break
		check("menu playback permitted "+window,[true,false,false],[core.gates.menu_pause_only(),core.gates.simulation(),core.gates.gameplay_input()])
		if window in ["automap","pause","settings"]: continue
		shell.options()
		if window in ["status-info","automap-child","controls","save-picker"]: shell.options()
	check("all menu holds released",true,shell.windows.top().is_empty() and core.gates.gameplay_input() and core.gates.simulation())
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])

func stock_resources() -> void:
	var av: Node3D = shell.spell_presentation
	var started := Time.get_ticks_usec()
	check("current cue policy is available",true,av.ensure_scope(core.snapshot().session))
	var rows := {}
	for element in Magic.ELEMENTS:
		var selected: Dictionary = av.profile("",element)
		var flight: Dictionary = av.sequence(selected.value.flight)
		var impact: Dictionary = av.sequence(selected.value.impact)
		check("complete classic flight sequence "+element,true,flight.ok and not flight.textures.is_empty())
		check("complete classic impact sequence "+element,true,impact.ok and not impact.textures.is_empty())
		check("actual cast clip decodes "+element,true,shell.local_audio.prepare_sound(selected.value.cast_audio.clip).ok)
		check("actual impact clip decodes "+element,true,shell.local_audio.prepare_sound(selected.value.impact_audio.clip).ok)
		rows[element] = {"flight_frames":flight.textures.size(),"impact_frames":impact.textures.size(),"cast_ordinal":selected.value.cast_audio.clip,"impact_ordinal":selected.value.impact_audio.clip}
	observations.stock_resources = rows
	observations.resource_prepare_usec = Time.get_ticks_usec()-started
func stock_shot() -> void:
	var av: Node3D = shell.spell_presentation; var actor: String = core.player_actor
	refill(); check("shot starts through actual casting",true,begin_spell("starter-fire-dart").ok)
	var before: int = mana()
	check("actual release succeeds",true,tick(200).ok)
	check("release pays exactly once",before-5,mana())
	check("owner has one actual flight",1,core.casting._flights.size())
	if core.casting._flights.is_empty(): return
	var id: String = core.casting._flights.keys()[0]
	var original: Dictionary = core.casting._flights[id].duplicate(true)
	var predicted: Dictionary = core.casting.world.flight(actor,original.flight,1.0)
	check("ordinary PH shot meets real blocking geometry",true,predicted.ok and predicted.impact)
	await show_frames()
	check("real flight has a presentation",true,av.flights.has(id))
	if not av.flights.has(id):
		observations.missing_flight = {"scope":av._scope,"processing":av.is_processing(),"owner":core.casting.visible_flights(),"diagnostics":av.diagnostics.duplicate(true),"policy":av._policy.duplicate(true),"core":core.snapshot()}
		return
	var started := Time.get_ticks_usec()
	for i in 1000:
		av.profile("starter-fire-dart","fire")
		var projection: Dictionary = core.casting.visible_flights()
		projection[id].position[0] = 999
	observations.warm_projection = {"queries":1000,"flights":core.casting._flights.size(),"elapsed_usec":Time.get_ticks_usec()-started,"composition":"complete current adapters / ordinary PH"}
	check("detached visible flight cannot edit authority",original.flight.position,core.casting._flights[id].flight.position)
	check("flight origin matches authority",true,av.flights[id].node.global_position.distance_to(Vector3(original.flight.position[0],original.flight.position[1],original.flight.position[2])) < 0.00001)
	check("cast audio is presented once",1,av.submissions.release)
	var audio_id := "spell:"+id+":release"
	check("cast uses selected player routing",true,shell.local_audio.voices.has(audio_id) and shell.local_audio.voices[audio_id].node is AudioStreamPlayer3D if stage == "mod" else shell.local_audio.voices.has(audio_id) and shell.local_audio.voices[audio_id].node is AudioStreamPlayer)
	if stage in ["basic","mod"]: await check_menu_audio(audio_id,"pause")
	elif stage == "menus": await check_menu_audio(audio_id,"mod_preferences")
	elif stage == "rest": await check_menu_audio(audio_id,"rest-blocked")
	check("flight advances along owner trajectory",true,tick(10).ok)
	await show_frames()
	if stage == "mod" and av.flights.has(id):
		var v: Dictionary = av.flights[id]
		check("mod animation reaches real sprite",v.frames.textures[1],v.node.texture)
		var prefs: RefCounted = host.controller.providers.combat_preferences
		prefs.select(prefs.FLASH,"off"); await show_frames()
		check("Flashing Off retains steady projectile",v.frames.textures[int(v.profile.steady_frame)],v.node.texture)
		prefs.select(prefs.FLASH,"reduced"); await show_frames()
		check("Reduced retains the declared steady frame",v.frames.textures[int(v.profile.steady_frame)],v.node.texture)
		prefs.select(prefs.BLOOD,false); await show_frames(); check("Blood Off suppresses a mod-tagged sprite",false,v.node.visible)
		prefs.select(prefs.BLOOD,true); prefs.select(prefs.FLASH,"normal"); await show_frames()
	check("visible flight still uses actual radius",0.45,core.casting._flights[id].flight.radius)
	check("flight continues beyond near camera",true,tick(90).ok); await show_frames()
	await shot("spell-flight")
	var moved: Dictionary = core.casting._flights[id].flight
	check("sprite follows current committed position",true,av.flights[id].node.global_position.distance_to(Vector3(moved.position[0],moved.position[1],moved.position[2])) < 0.00001)
	check("real contact settles",true,tick(1000).ok)
	await show_frames()
	check("contact removes authoritative flight",{},core.casting._flights)
	check("contact removes derived flight",{},av.flights)
	check("one impact audio at actual contact",1,av.submissions.impact)
	check("one active impact billboard",1,av.impacts.size())
	var impact_id := "spell:"+id+":impact"
	if av.impacts.has(impact_id):
		var point: Array = predicted.delivery.origin
		check("impact stays at resolved contact",true,av.impacts[impact_id].node.global_position.distance_to(Vector3(point[0],point[1],point[2])) < 0.001)
		var paused_age: int = av.impacts[impact_id].age_ns
		await render_frames(5)
		check("simulation hold freezes impact age",paused_age,av.impacts[impact_id].age_ns)
		check("simulation hold pauses spell audio",true,shell.local_audio.voices[impact_id].node.stream_paused)
	await shot("spell-impact")
	if stage in ["basic","mod"]: await check_menu_audio(impact_id,"inventory")
	elif stage == "menus": await check_menu_audio(impact_id,"translation_authoring")
	elif stage == "rest": await check_menu_audio(impact_id,"rest")
	elif DisplayServer.get_name() != "headless": await capture_impact(impact_id)
	var old: Dictionary = cues.back().duplicate(true); var counts: Dictionary = av.submissions.duplicate(true)
	av.present(old); await show_frames(); check("obsolete callback replays no audio",counts,av.submissions)
	check("impact lifetime advances from owner clock",true,tick(2500).ok); await show_frames()
	check("finished impact nodes released",{},av.impacts)
	var expiry := 0.0
	for voice: Dictionary in shell.local_audio.voices.values(): expiry = maxf(expiry,float(voice.profile.max_seconds)+1.0)
	core.gates.release(hold,"casting-test"); shell.local_audio.advance(expiry)
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
	await render_frames(2)
	check("completed audio IDs are released",[],av.voices)
func capture_impact(id: String, in_menu := false) -> void:
	var audio: Node3D = shell.local_audio
	check("actual impact has a spatial source",true,audio.voices.has(id) and audio.voices[id].node is AudioStreamPlayer3D)
	if not audio.voices.has(id): return
	var voice: Dictionary = audio.voices[id]
	var capture := AudioEffectCapture.new(); capture.buffer_length = 0.5
	AudioServer.add_bus_effect(AudioServer.get_bus_index(voice.filter_bus),capture)
	if in_menu: await render_frames(10)
	else: await show_frames(10)
	var mixed := capture.get_buffer(capture.get_frames_available()); var peak := 0.0
	var bytes := PackedByteArray(); bytes.resize(mixed.size()*4)
	for i in mixed.size():
		peak = maxf(peak,maxf(absf(mixed[i].x),absf(mixed[i].y)))
		bytes.encode_s16(i*4,int(clampf(mixed[i].x,-1,1)*32767)); bytes.encode_s16(i*4+2,int(clampf(mixed[i].y,-1,1)*32767))
	observations.audio_mix = {"frames":mixed.size(),"peak":peak,"rate":AudioServer.get_mix_rate(),"source":id,"route":voice.profile.routing,"window":shell.windows.top().get("window","")}
	check("real spell cue reaches audio mixer",true,mixed.size() > 0 and peak > 0.00001)
	var wave := AudioStreamWAV.new(); wave.mix_rate = int(AudioServer.get_mix_rate()); wave.stereo = true; wave.format = AudioStreamWAV.FORMAT_16_BITS; wave.data = bytes
	wave.save_to_wav(sandbox.path_join("spell-impact-mixed.wav"))
	var prefs: RefCounted = host.controller.providers.local_audio_preferences
	prefs.select("audio/mute",true); audio.advance(0); check("live mute affects actual spell source",0.0,voice.effective_gain)
	prefs.select("audio/mute",false); audio.advance(0); check("unmute restores actual spell source",true,voice.effective_gain > 0)
func native_checks() -> void:
	refill(); check("native shot starts",true,begin_spell("starter-fire-dart").ok)
	check("native flight releases",true,tick(200).ok); await show_frames()
	var magic: RefCounted = core.casting; var id: String = magic._flights.keys()[0]
	var expected := {"flight":magic._flights[id].duplicate(true),"cast":magic._casts[core.player_actor].duplicate(true),"facts":facts()}
	expected["magic"] = {"schema":"magic-knowledge-native-v3","serial":core.magic._serial,"actors":core.magic._actors.duplicate(true),"casting":magic.native_state()}
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	host.set_physics_process(true)
	var slot := await save_named("Spell projectile AV")
	check("native flight snapshot commits",true,not slot.is_empty())
	if slot.is_empty(): return
	if shell.save_picker.active(): shell.save_picker.back()
	if shell.windows.top().get("window") == "pause": shell.windows.close(shell.windows.top().id)
	_native_origin = core.snapshot().session; _pause_native = true
	var count: int = cues.size()
	await load_slot(slot); host.set_physics_process(false); await render_frames(3)
	check("same-process restore is ready",true,core.snapshot().ready)
	check("restore replays no presentation events",count,cues.size())
	check("restore replays no release sound",0,shell.spell_presentation.submissions.release)
	check("restore replays no impact sound",0,shell.spell_presentation.submissions.impact)
	check("ongoing flight reconstructs silently",true,shell.spell_presentation.flights.has(id))
	check("remaining owner flight lifetime is exact",expected.flight.remaining_ns,magic._flights[id].remaining_ns)
	expected["identity"] = slot
	write(sandbox.path_join("spell-native-expected.json"),JSON.stringify(preload("res://scripts/save/bounded_json.gd").normalize(expected),"",true,true))
	check("restored contact resumes through actual owners",true,tick(8000).ok); await show_frames()
	check("restored impact is a new real contact",1,shell.spell_presentation.submissions.impact)
func cold_reader() -> void:
	var decoded: Dictionary = preload("res://scripts/save/bounded_json.gd").new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("spell-native-expected.json")))
	check("cold flight input decodes",true,decoded.ok)
	if not decoded.ok: return
	var expected: Dictionary = decoded.value
	_native_origin = core.snapshot().session; _pause_native = true
	await load_slot(expected.identity); host.set_physics_process(false); await render_frames(3)
	check("cold restore ready",true,core.snapshot().ready)
	if not core.snapshot().ready: return
	var id: String = expected.cast.id
	check("cold current pools exact",expected.facts.vitals,core.actors.vital_projection(core.snapshot().session,core.player_actor).current)
	check("cold flight remaining time exact",expected.flight.remaining_ns,core.casting._flights[id].remaining_ns)
	check("cold flight visual reconstructs",true,shell.spell_presentation.flights.has(id))
	check("cold load emits no release or impact",[],cues)
	check("cold load has no audio queue",[],shell.spell_presentation.pending_audio)
	check("cold load has no admission draws",0,core.randomness.snapshot().sources.magic.logical_count)
	await shot("spell-cold-flight")
	check("cold flight resumes actual contact",true,tick(8000).ok); await show_frames()
	check("cold resumed impact presents once",1,shell.spell_presentation.submissions.impact)
func run(h: Control, input: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = input.sandbox; stage = input.stage
	if stage in ["native","native-reader","mod","invalid"]:
		var saved_stage := stage; stage = "native"; install_cases(); stage = saved_stage
	if stage in ["mod","invalid"]: install_av_mod()
	host.controller.select_folder(input.classic_source)
	check("complete AV/owner composition validates",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok: observations.failure = host.controller.prepared_content; return result()
	if stage == "invalid": invalid_av(); return result()
	host.controller.continue_to_menu("save" if stage in ["native","native-reader"] else "run"); host.render(); shell.synchronize_startup()
	core.provider = HealthEntry.new(shell); core.provider.laboratory = lab; lab.core = weakref(core)
	core.health_effects.applied.connect(observe); core.casting.presentation_cue.connect(cue_observed); core.state_changed.connect(hold_native)
	if stage == "native-reader":
		await cold_reader()
	else:
		select_control("Explore Privateer's Hold"); await wait_entry(); await frames(5)
		check("ordinary PH is ready",true,core.snapshot().ready)
		if not core.snapshot().ready: return result()
		host.set_physics_process(false)
		if stage == "swing":
			await preload("res://tests/swing_casting_cases.gd").run(self)
			host.set_physics_process(true)
			await return_title()
			return result()
		hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
		stock_resources()
		await stock_shot()
		refill(); check("real healing setup",true,set_pool(core.player_actor,"health",20).ok)
		check("real self healing starts",true,begin_spell("starter-lesser-healing").ok)
		check("real self healing releases",true,tick(200).ok); await show_frames()
		check("self healing still changes CHAR",true,health() > 20)
		check("self uses cast sound and avoids a false ranged explosion",true,shell.spell_presentation.impacts.is_empty())
		if stage == "basic": await check_menu_audio("spell:"+cues.back().cast+":release","character-sheet")
		check("healing recovery",true,tick(80).ok)
		if stage == "menus":
			await paid_menu_sounds()
			if result().ok: ordinary_menu_routes()
		if stage == "rest": await check_menu_audio("spell:"+cues.back().cast+":release","rest")
		if stage in ["native","mod"]:
			var clinical_stage := stage; stage = "native"; npc_real_checks(); stage = clinical_stage; await show_frames()
			check("recovered real NPC contact emits one impact",1,cues.filter(func(e: Dictionary): return e.spell == "health-test-bolt" and e.kind == "impact").size())
			if stage == "native":
				var event: Dictionary = cues.filter(func(e: Dictionary): return e.spell == "health-test-area" and e.kind == "release").back()
				var audio_id: String = "spell:"+event.cast+":release"
				check("real NPC cast uses spatial audio",true,shell.local_audio.voices.has(audio_id) and shell.local_audio.voices[audio_id].node is AudioStreamPlayer3D)
			check("cosmetic budget does not retain effect work",{},core.health_effects._pending)
			check("impact budget is presentation only",true,shell.spell_presentation.impacts.size() <= int(shell.spell_presentation._policy.budget.impacts))
		if stage == "native": await native_checks()
	observations.cues = cues.duplicate(true); observations.effects = outcomes.duplicate(true)
	host.set_physics_process(true); core.gates.release(hold,"casting-test"); await return_title()
	check("scope retires all flight visuals",{},shell.spell_presentation.flights)
	check("scope retires all impact visuals",{},shell.spell_presentation.impacts)
	check("scope releases pending audio",[],shell.spell_presentation.pending_audio)
	if input.get("interactive",false):
		select_control("Explore Privateer's Hold"); await wait_entry(); await frames(3); await press(KEY_F)
		while is_instance_valid(host): await host.get_tree().process_frame
	return result()
