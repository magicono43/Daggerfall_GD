extends "res://tests/ph_geometry_cases.gd"
## Real Explore PH activation, classic fixtures, view, gates and local mixer.
const AudioPolicy = preload("res://scripts/data/local_audio_policy.gd")
const Ambience = preload("res://tests/dungeon_ambience_cases.gd")
const Costs = preload("res://tests/scenery_cost_cases.gd")
const OpeningFire := "dungeon-scenery:placement-00001/record-00282"
const OpeningPoint := Vector3(16.15,0.675,-42.15)
const StockCounts := {0:3,1:3,6:13,16:3,17:10,18:10,19:6,20:5}
var _audio: Node3D
var _scenery: Node

func result() -> Dictionary:
	var report := super.result()
	report.fixture = "ph-scenery-audio-v1"
	return report

func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage
	if stage == "references":
		preload("res://tests/scenery_reference_cases.gd").run(self,host.controller.mods)
		return result()
	if stage == "ambience-mod": Ambience.install(self,host.controller.mods)
	if stage == "mod": _install_mod()
	if stage == "costs": Costs.install_range(self,host.controller.mods)
	if stage in ["media-small","media-large"]:
		Costs.publication(self,fixture.classic_source,stage == "media-large")
		return result()
	host.controller.select_folder(fixture.classic_source)
	check("current startup composition prepares",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok:
		observations.preparation = host.controller.prepared_content
		return result()
	host.controller.continue_to_menu("run"); host.render(); shell.synchronize_startup()
	_audio = shell.local_audio
	_scenery = _audio.get_node("DungeonSceneryAudio")
	var spots: Node = _audio.get_node("DungeonAmbience")
	check("title has no ambient schedule",false,spots.is_processing())
	var baseline_buses := AudioServer.bus_count
	check("title runs no fixture scheduler",false,_scenery.is_processing())
	if stage == "reader":
		var identity: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(sandbox.path_join("scenery-slot.json")))
		await load_slot(identity)
	else:
		select_control("Start M2 Encounter")
		check("no emitter during covered entry preparation",true,_audio.voices.is_empty())
		await wait_entry()
	if shell._focus_hold != 0: shell.focus_changed(true)
	check("ordinary Explore PH commits",true,core.snapshot().ready)
	if not core.snapshot().ready:
		observations.entry = core.snapshot()
		return result()
	await _wait_audio()
	var ticket: Dictionary = shell.dungeon_assembly._committed.ticket
	var placements: Dictionary = shell.dungeon_assembly.dungeon_scenery_sources(ticket)
	check("real LOC emits flat projections only",186,placements.sources.size())
	var counts := {}
	for bucket: Array in _scenery._cells.values():
		for source: Dictionary in bucket:
			var record := int(source.selector.get_slice("-",2))
			counts[record] = counts.get(record,0)+1
	var expected := StockCounts.duplicate()
	if stage == "mod": expected.erase(0)
	var ordered := {}
	for record: int in expected:
		ordered[record] = counts.get(record,0)
	check("DFU selector counts over five pinned occurrences",expected,ordered)
	check("no extra flat or light emitters",expected.size(),counts.size())
	observations.indexed = 53 if stage != "mod" else 50
	check("actual world camera is the listener",true,_audio.listener == shell.view.camera and host.controller.providers.view_composition.world.audio_listener_enable_3d)
	check("opening uses exactly one real fixture voice",[OpeningFire],_scenery._playing.keys())
	var voice: Dictionary = _audio.voices.get(OpeningFire,{})
	if not voice.is_empty():
		check("source-derived fixed anchor",true,voice.node.global_position.distance_to(OpeningPoint) < 0.001)
		check("world looping voice",true,voice.started and voice.node is AudioStreamPlayer3D and voice.node.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD)
		if stage in ["ambience","ambience-mod","writer","reader"]:
			check("bounded ambient work attached to current PH activation",true,spots.is_processing() and spots._scope == core.snapshot().session and spots._ticket == ticket)
			if not result().ok: return result()
		if stage == "ambience":
			await Ambience.stock(self,spots,ticket)
		elif stage == "ambience-mod":
			Ambience.mod_checks(self,spots)
		elif stage == "mod":
			check("disabled ambient program schedules no work",true,not spots.is_processing() and spots._pool.is_empty())
			await _mod_checks(voice)
		elif stage == "stock":
			# Keep the dedicated fire and enemy bus measurements independent
			# of the randomized layer. The ambience course exercises both.
			var quiet: int = shell.ambience_requests.acquire("scenery-check",core.snapshot().session,0.0)
			await _stock_checks(voice)
			shell.ambience_requests.release(quiet,"scenery-check")
		elif stage == "costs":
			if result().ok: Costs.measure(self,ticket)
		elif stage == "writer":
			spots._process(30.0)
			check("save during actual ambient cue",true,_audio.voices.has(Ambience.Source))
			core.saves.terminal.connect(_record_save_terminal)
			var identity := await save_named("PH fire audio opening")
			if not identity.is_empty(): write(sandbox.path_join("scenery-slot.json"),JSON.stringify(identity))
		else:
			check("cold load schedules afresh without replay",true,spots._remaining > 0 and not _audio.voices.has(Ambience.Source))
			check("cold native activation recreates the opening audibility",true,core.last_intent.mode == "load" and voice.effective_gain > 0)
	await return_title()
	check("ambient state retired",true,not spots.is_processing() and spots._scope.is_empty() and spots._pool.is_empty() and spots.diagnostics.is_empty())
	spots.activate(ticket)
	check("late ticket cannot restart ambience",false,spots.is_processing())
	check("CORE retirement removes scheduler work and diagnostics",true,_scenery._cells.is_empty() and _scenery.diagnostics.is_empty() and not _scenery.is_processing())
	check("title releases all voice nodes and buses",true,_audio.voices.is_empty() and AudioServer.bus_count == baseline_buses)
	check("retired placement cannot bind new voices",false,shell.dungeon_assembly.dungeon_scenery_sources(ticket).ok)
	_scenery.activate(ticket)
	check("late activation cannot revive retired playback",true,_audio.voices.is_empty() and _scenery._ticket.is_empty() and not _scenery.is_processing())
	return result()

func _stock_checks(voice: Dictionary) -> void:
	var classic: Dictionary = host.controller.providers.classic.decode_sound({"ordinal":420})
	check("pinned Burning ordinal decodes",true,classic.ok)
	if classic.ok:
		var clip: Dictionary = classic.value.projection()
		check("Burning numeric ID, sample count and rate",[242,27476,11025],[clip.provenance.classic_id,clip.frame_count,clip.sample_rate_hz])
	check("linear opening falloff and cue gain",true,is_equal_approx(voice.effective_gain,0.7*(5.0-_audio.listener.global_position.distance_to(OpeningPoint))/4.0))
	check("stock loop makes no obstruction queries",0,voice.sample_at)
	await _fire_boundary(voice)
	await _menu_playback(voice)
	if not result().ok or not await _cancel_return(voice): return
	if DisplayServer.get_name() != "headless":
		await _distance_playback()
		await _rendered_mix(voice)
	var before: Vector3 = _audio.listener.global_position
	key(KEY_W,true); await frames(15); key(KEY_W,false); await _wait_audio()
	check("ordinary MOVE changes listener position",true,before.distance_to(_audio.listener.global_position) > 0.05)
	check("opening loop survives ordinary movement",true,_audio.voices.has(OpeningFire) and _audio.voices[OpeningFire].serial == voice.serial)
	shell.pause(); shell.render(); await frames(2)
	check("stock Pause keeps the existing loop audible",true,not voice.node.stream_paused and not core.gates.simulation())
	select_control("Resume"); await frames(2)
	check("stock Resume retains the same loop",true,not voice.node.stream_paused and _audio.voices[OpeningFire].serial == voice.serial)
	var active_point: Vector3 = _audio.listener.global_position
	var active: int = _scenery._sample(active_point,true)
	var distant: int = _scenery._sample(Vector3(500,500,500),true)
	observations.sample_work = {"near":active,"distant":distant,"unit":"candidate emitters visited per 100 ms sample"}
	check("localized index tests fewer candidates than the layout",true,active > 0 and active < observations.indexed)
	check("far sample touches zero emitters and releases the voice",true,distant == 0 and not _audio.voices.has(OpeningFire))
	_scenery._sample(active_point)
	check("returning into hearing range starts a fresh loop",true,_audio.voices.has(OpeningFire) and _audio.voices[OpeningFire].serial != voice.serial)
	_budget()

func _fire_boundary(voice: Dictionary) -> void:
	var stream: AudioStreamWAV = voice.node.stream
	var bytes := stream.data
	var end := stream.loop_end
	var start := stream.loop_begin
	check("inclusive loop endpoint within PCM",bytes.size()/2-1,end)
	if end != bytes.size()/2-1: return
	var seam := absi(bytes.decode_s16(start*2)-bytes.decode_s16(end*2))
	observations.loop_pcm = {"start":start,"end":end,"seam":seam,"rate":stream.mix_rate}
	var original: AudioStreamWAV = preload("res://scripts/av/audio_clip.gd").resolve(420,host.controller.providers.classic).stream
	check("cached raw clip unchanged",true,_audio._clips.values().any(func(clip): return clip is AudioStreamWAV and clip.data == original.data))
	check("continuous fire loop join",0,seam)
	check("original is untouched",1280,absi(original.data.decode_s16(0)-original.data.decode_s16(end*2)))
	check("short impulse reduced",true,absi(bytes.decode_s16(8020*2)-bytes.decode_s16(8021*2)) < 4*256)
	var repair: Dictionary = voice.profile.loop_repair
	var replacement := original.duplicate() as AudioStreamWAV
	var source := replacement.data
	source[0] = 1
	replacement.data = source
	check("changed PCM bypasses stock correction",true,is_same(replacement,preload("res://scripts/av/audio_clip.gd").repaired_loop(replacement,repair)))
	var profile: Dictionary = voice.profile.duplicate(true)
	profile.loop_repair.spans = [[10,14],[11,13]]
	check("reject overlapping corrections",false,AudioPolicy.new().validate_record("bad",profile).is_empty())
	var calls: Dictionary = _audio.profile("creature-voice")
	check("DFU enemy near, midpoint, fade, obstruction",[1.0,0.5,0.0,0.25],[_audio.falloff(1,calls),_audio.falloff(8.5,calls),_audio.falloff(16,calls),calls.obstructed_gain])
	if DisplayServer.get_name() == "headless": return
	var bus := AudioServer.get_bus_index(voice.filter_bus)
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 7.0
	AudioServer.add_bus_effect(bus,capture)
	await host.get_tree().create_timer(5.3).timeout
	AudioServer.remove_bus_effect(bus,AudioServer.get_bus_effect_count(bus)-1)
	var mixed := capture.get_buffer(capture.get_frames_available())
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = int(AudioServer.get_mix_rate())
	var pcm := PackedByteArray()
	pcm.resize(mixed.size()*2)
	var peak_step := 0
	var previous := 0
	for i in mixed.size():
		var sample := int(clampf(mixed[i].y,-1,1)*32767)
		if i > 0: peak_step = maxi(peak_step,absi(sample-previous))
		previous = sample
		pcm.encode_s16(i*2,sample)
	observations.loop_pcm["mixer_peak_step"] = peak_step
	# Independent of capture phase. The broken endpoint can spike above
	# 2,000 even when the first and last stored samples are both zero.
	if wave.mix_rate == 48000:
		check("no mixer impulse in two full 48 kHz loops",true,peak_step > 0 and peak_step < 512)
	wave.data = pcm
	check("two complete audible fire periods",true,mixed.size() > 2*stream.get_length()*wave.mix_rate and capture.get_discarded_frames() == 0)
	check("isolated fire mixer capture",OK,wave.save_to_wav(sandbox.path_join("fire-loop.wav")))

func _menu_playback(fire: Dictionary) -> void:
	var scope: String = core.snapshot().session
	var point: Vector3 = _audio.listener.global_position-_audio.listener.global_basis.z
	var source := "test-mid-call"
	var music: Node = shell.dungeon_music
	for i in 360:
		if shell.music_playback.is_active(music.projection().id): break
		await host.get_tree().process_frame
	check("score ready before playback comparisons",true,shell.music_playback.is_active(music.projection().id))
	if not result().ok: return
	for window: String in ["inventory","character-sheet","message","pause"]:
		var capture: AudioEffectCapture
		if window == "pause" and DisplayServer.get_name() != "headless":
			# Only this game's mixer, starting just before the call.
			capture = AudioEffectCapture.new()
			capture.buffer_length = 5.0
			AudioServer.add_bus_effect(0,capture)
			await frames(3)
		var call: Dictionary = _audio.play_enemy(scope,source,161,"creature-voice",point)
		check("start clip before "+window,true,call.ok)
		if not call.ok: return
		var active: Dictionary = _audio.voices[source]
		var seconds: float = active.node.stream.get_length()
		await host.get_tree().create_timer(minf(0.09,seconds*0.2)).timeout
		check("pause is mid-clip "+window,true,_audio.voices.has(source) and active.node.playing)
		if not _audio.voices.has(source): return
		match window:
			"inventory": shell.open_inventory()
			"character-sheet": shell.open_character()
			"message": shell.windows.open("message",scope,{"text":"Audio pause check"})
			"pause": shell.pause()
		shell.render()
		var song: String = music.projection().id
		var time: int = core.calendar.query().timestamp
		var submitted: int = _audio.submissions
		var cursors := {}
		for id: String in shell.enemy_visuals.instances:
			var state: Dictionary = shell.enemy_visuals.instances[id].get("audio",{})
			if not state.is_empty(): cursors[id] = state.remaining_ns
		check("active clip continues "+window,true,not active.node.stream_paused and shell.windows.top().get("window") == window)
		check("no new clip "+window,"paused-one-shot-omitted",_audio.play_enemy(scope,"late",161,"creature-voice",point).kind)
		var pause_cursor := capture.get_frames_available() if capture != null else 0
		var started: float = fire.elapsed
		await host.get_tree().create_timer(seconds+0.25).timeout
		check("actual clip ends without another submission "+window,true,not _audio.voices.has(source) and submitted == _audio.submissions)
		check("same fixture remains active "+window,true,fire.elapsed > started and fire.node.playing and not fire.node.stream_paused and fire.serial == _audio.voices[OpeningFire].serial)
		check("same song and frozen play "+window,[song,false,false,time],[music.projection().id,music._paused,core.gates.simulation(),core.calendar.query().timestamp])
		check("no overdue creature timers "+window,true,not cursors.is_empty() and cursors.keys().all(func(id: String): return cursors[id] == shell.enemy_visuals.instances[id].audio.remaining_ns))
		var resume_cursor := capture.get_frames_available() if capture != null else 0
		shell.options(); await frames(3)
		if capture != null:
			await host.get_tree().create_timer(0.35).timeout
			AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
			var mixed := capture.get_buffer(capture.get_frames_available())
			var wave := AudioStreamWAV.new()
			wave.mix_rate = int(AudioServer.get_mix_rate())
			wave.format = AudioStreamWAV.FORMAT_16_BITS
			var bytes := PackedByteArray()
			bytes.resize(mixed.size()*2)
			var energy := 0.0
			for i in mixed.size():
				var mono: float = (mixed[i].x+mixed[i].y)*0.5
				bytes.encode_s16(i*2,int(clampf(mono,-1,1)*32767))
				if i > pause_cursor and i < resume_cursor: energy += mono*mono
			observations.pause_mix = {"pause":pause_cursor,"resume":resume_cursor,"frames":mixed.size(),"rate":wave.mix_rate,"energy":energy}
			check("pause mix spans call and resume",true,energy > 0.00001 and mixed.size() > resume_cursor and capture.get_discarded_frames() == 0)
			wave.data = bytes
			check("isolated mix for listening",OK,wave.save_to_wav(sandbox.path_join("menu-mix.wav")))
		if window == "inventory":
			shell.pause()
			var hold: int = core.gates.acquire("test-technical",scope,["simulation"])
			check("concurrent hold supersedes menu",true,fire.node.stream_paused)
			core.gates.release(hold,"test-technical")
			check("only menu remains",true,not fire.node.stream_paused and not core.gates.simulation())
			shell.options(); await frames(3)
		check("resume without replay "+window,true,core.gates.simulation() and not _audio.voices.has(source) and not _audio.voices.has("late"))
		if not result().ok: return

func _distance_playback() -> void:
	# Measure the same entire classic call at fixed azimuth through the actual
	# spatial mixer. Keep the capture bus alive beyond natural voice retirement.
	var rows := []
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 4.0
	AudioServer.add_bus()
	var name := "DistanceProbe"
	AudioServer.set_bus_name(AudioServer.bus_count-1,name)
	AudioServer.add_bus_effect(AudioServer.get_bus_index(name),capture)
	for metres: float in [2.0,8.0,15.0]:
		var point: Vector3 = _audio.listener.global_position-_audio.listener.global_basis.z*metres
		var source := "matched-voice"
		capture.clear_buffer()
		var call: Dictionary = _audio.play_enemy(core.snapshot().session,source,116,"creature-voice",point)
		check("admit matched rat bark "+str(metres),true,call.ok)
		if not call.ok: break
		var v: Dictionary = _audio.voices[source]
		var seconds: float = v.node.stream.get_length()
		AudioServer.set_bus_send(AudioServer.get_bus_index(v.filter_bus),name)
		await host.get_tree().create_timer(seconds+0.25).timeout
		var samples := capture.get_buffer(capture.get_frames_available())
		var energy := 0.0
		for frame: Vector2 in samples: energy += frame.length_squared()
		rows.append({"metres":metres,"gain":v.effective_gain,"energy":energy,"frames":samples.size()})
		check("audible complete voice "+str(metres),true,energy > 0 and not _audio.voices.has(source))
	AudioServer.remove_bus(AudioServer.get_bus_index(name))
	observations.distance = rows
	check("measured near > middle > far",true,rows.size() == 3 and rows[0].energy > rows[1].energy and rows[1].energy > rows[2].energy)

func _cancel_return(voice: Dictionary) -> bool:
	var ticket: Dictionary = _scenery._ticket.duplicate(true)
	var scope: String = core.snapshot().session
	var cells: int = _scenery._cells.size()
	var buses := AudioServer.bus_count
	var bus := AudioServer.get_bus_index(voice.filter_bus)
	var capture := AudioEffectCapture.new()
	if DisplayServer.get_name() != "headless":
		AudioServer.add_bus_effect(bus,capture)
	shell.pause()
	shell.render()
	await host.get_tree().create_timer(0.32).timeout
	check("pause alone keeps existing loop",true,not voice.node.stream_paused and shell.ground.reason.is_empty())
	if not select_control("Return to Title"): return false
	await host.get_tree().create_timer(0.32).timeout
	check("confirmation remains pending across three samples","confirmation",core.snapshot().phase)
	if core.snapshot().phase != "confirmation": return false
	check("operation withholds LOC and simulation",true,not core.gates.simulation() and shell.dungeon_assembly.activation_scope(ticket).is_empty())
	check("held loop stays paused",true,is_instance_valid(voice.node) and voice.node.stream_paused)
	observations.cells = [cells,_scenery._cells.size()]
	shell.render()
	if not select_control("Keep Playing"): return false
	await frames(3)
	shell.render()
	if shell.windows.top().get("window") == "pause" and not select_control("Resume"): return false
	await host.get_tree().create_timer(0.50).timeout
	if not core.gates.simulation(): observations.ground = shell.ground.reason
	observations.resume = {"phase":core.snapshot().phase,"simulation":core.gates.simulation(),"scope":shell.dungeon_assembly.activation_scope(ticket),"session":core.snapshot().session}
	observations.cells.append(_scenery._cells.size())
	check("same session and activation resume",true,core.gates.simulation() and core.snapshot().session == scope and shell.dungeon_assembly.activation_scope(ticket) == scope)
	check("activation index survives confirmation and cancellation",[cells,cells,cells],observations.cells)
	var current: Dictionary = _audio.voices.get(OpeningFire,{})
	check("same loop resumes without restart",true,current.get("serial") == voice.serial and current.node == voice.node and current.node.playing and not current.node.stream_paused and current.effective_gain > 0)
	check("one original filter bus",true,AudioServer.bus_count == buses and AudioServer.get_bus_index(voice.filter_bus) == bus)
	if not result().ok: return false
	if DisplayServer.get_name() != "headless":
		var energy := await _energy(capture)
		observations.resumed_energy = str(energy)
		check("actual resumed bus has audio",true,energy.length() > 0.000001)
		AudioServer.remove_bus_effect(bus,AudioServer.get_bus_effect_count(bus)-1)
	return true

func _budget(spots: Node = null, cue_seed := 0) -> void:
	var scope: String = core.snapshot().session
	var foreground: Array[String] = []
	for i in _audio.MAX_VOICES:
		var id := "fixture-budget-"+str(i)
		var played: Dictionary = _audio.play(scope,id,420,"player-step",Vector3.ZERO,Callable(),true,0.0)
		if played.ok: foreground.append(id)
		if spots != null and foreground.size() == _audio.MAX_VOICES-1:
			check("foreground first reclaims lower priority ambient cue",true,_audio.voices.has(OpeningFire) and not _audio.voices.has(Ambience.Source))
	check("foreground wins even at the same priority",_audio.MAX_VOICES,foreground.size())
	check("foreground steals the background loop",false,_audio.voices.has(OpeningFire))
	if spots != null:
		var omissions: int = _audio.omissions
		spots._random.seed = cue_seed
		spots._process(3.0)
		check("ambient skips saturated mixer without displacing gameplay",true,_audio.omissions == omissions+1 and not _audio.voices.has(Ambience.Source))
	_scenery._sample(_audio.listener.global_position)
	check("background cannot evict foreground voices",true,foreground.all(func(id: String): return _audio.voices.has(id)))
	for id in foreground: _audio.stop_source(id)
	_scenery._sample(_audio.listener.global_position)
	check("background returns when there is spare capacity",true,_audio.voices.has(OpeningFire))

func _rendered_mix(voice: Dictionary) -> void:
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 0.5
	AudioServer.add_bus_effect(AudioServer.get_bus_index(voice.filter_bus),capture)
	var opening := await _energy(capture)
	var facing: Vector2 = shell.view.facing
	var scope: String = core.snapshot().session
	shell.view.place_facing(scope,{"version":1,"yaw":wrapf(facing.x+180.0,-180.0,180.0),"pitch":facing.y})
	var turned := await _energy(capture)
	shell.view.place_facing(scope,{"version":1,"yaw":facing.x,"pitch":facing.y})
	var prefs: RefCounted = host.controller.providers.local_audio_preferences
	prefs.select("audio/effects_percent",40.0)
	_audio.advance(0)
	check("live effects gain applies to the same loop",true,is_equal_approx(voice.effective_gain,0.4*voice.distance_gain*0.7))
	prefs.select("audio/mute",true)
	var muted := await _energy(capture)
	prefs.select("audio/mute",false); prefs.select("audio/effects_percent",100.0)
	observations.rendered_mix = {"opening":str(opening),"turned":str(turned),"muted":str(muted),"unit":"mean square","mix_rate":AudioServer.get_mix_rate()}
	check("actual classic loop pans with the resolved listener",true,opening.y > 0.000001 and opening.y > 2*opening.x and turned.x > 0.000001 and turned.x > 2*turned.y)
	check("live mute silences the real bus without restarting the loop",true,muted.length() < 0.0000001 and _audio.voices[OpeningFire].serial == voice.serial)

func _energy(capture: AudioEffectCapture) -> Vector2:
	await _wait_audio()
	capture.clear_buffer()
	await host.get_tree().create_timer(0.18).timeout
	var samples := capture.get_buffer(capture.get_frames_available())
	var energy := Vector2.ZERO
	for sample: Vector2 in samples: energy += sample*sample
	return energy/maxi(1,samples.size())

func _wait_audio() -> void:
	await host.get_tree().create_timer(0.2).timeout

func _install_mod() -> void:
	var root: String = host.controller.mods.root.path_join("Mods/SceneryAudio")
	var package := manifest("test.scenery-audio")
	package.capabilities = ["data.media-v1","data.local-audio-v1"]
	package.content = ["exports.json","scenery.json","ambience.json"]
	write(root.path_join("ambience.json"),Ambience._patch([{"id":"dungeon","value":{"enabled":false}}]))
	write(root.path_join("mod.json"),JSON.stringify(package))
	var media = preload("res://tests/replacement_fixture.gd")
	write(root.path_join("exports.json"),JSON.stringify(media.envelope("exports","add",[media.export_entry("fire-test","fire.wav.bytes","pcm-wav-v1","audio")])))
	var wav := FileAccess.open(root.path_join("fire.wav.bytes"),FileAccess.WRITE)
	wav.store_buffer(FileAccess.get_file_as_bytes("res://content/media/native/clicks.wav.bytes")); wav.close()
	write(root.path_join("scenery.json"),JSON.stringify({"domain":AudioPolicy.DOMAIN,"path":AudioPolicy.SCENERY,"operation":"patch","entries":[
		{"id":"flat-210-1","value":{"sound":{"provider":"test.scenery-audio","key":"fire-test"}}},
		{"id":"flat-210-17","value":{"sound":{"classic_id":4294967295}}}]}))
	var overrides: String = host.controller.mods.root.path_join("Overrides")
	write(overrides.path_join("mute-fixture.json"),JSON.stringify({"domain":AudioPolicy.DOMAIN,"path":AudioPolicy.SCENERY,"operation":"patch","entries":[{"id":"flat-210-0","value":{"sound":null}}]}))
	write(overrides.path_join("tune-fixture.json"),JSON.stringify({"domain":AudioPolicy.DOMAIN,"path":"profiles","operation":"patch","entries":[{"id":"dungeon-fire","value":{"gain":0.4,"far_metres":4.0}}]}))
	host.controller.mods.rescan()
	if "test.scenery-audio" not in host.controller.mods.selected: host.controller.mods.edit("test.scenery-audio","toggle")

func _mod_checks(voice: Dictionary) -> void:
	check("mod exact media export is the opening loop",true,_audio._clips.has(JSON.stringify({"provider":"test.scenery-audio","key":"fire-test"})))
	check("loose tuning applies to the actual voice",true,voice.profile.gain == 0.4 and voice.profile.far_metres == 4.0)
	var replacement: AudioStreamWAV = _audio._clips[JSON.stringify({"provider":"test.scenery-audio","key":"fire-test"})]
	check("fire replacement PCM preserved",true,voice.node.stream.data == replacement.data)
	check("replacement wraps within the clip",roundi(replacement.get_length()*replacement.mix_rate)-1,voice.node.stream.loop_end)
	var unavailable := Vector3(21.075,8.275,-31.375)
	_scenery._sample(unavailable)
	check("unavailable optional classic clip is classified",true,_scenery.diagnostics.values().any(func(d: Dictionary): return d.kind == "record_not_found" and d.selector == "flat-210-17"))
	check("missing media does not fail layout or gameplay",true,core.snapshot().ready and core.gates.simulation())
	var omissions: int = _audio.omissions
	_scenery._sample(unavailable)
	check("missing immutable media is not decoded every sample",omissions,_audio.omissions)
