extends "res://tests/m2_custody_cases.gd"
## P5 real ordinary composition; controlled ongoing/obstruction/failure inputs
## are explicitly labelled and never stand in for room/door gameplay providers.
var _delivered := []
var _cue_observer := Callable()
func result() -> Dictionary:
	if core != null and _cue_observer.is_valid() and core.physical.component_settled.is_connected(_cue_observer): core.physical.component_settled.disconnect(_cue_observer)
	_cue_observer = Callable()
	return super.result()
func configure_content() -> void:
	var package: Dictionary = manifest("p5.audio")
	package.capabilities = ["data.media-v1","data.local-audio-v1"]
	package.content = ["exports.json","routing.json"]
	var root: String = host.controller.mods.root.path_join("Mods/P5Audio")
	write(root.path_join("mod.json"),JSON.stringify(package))
	write(root.path_join("exports.json"),JSON.stringify({"domain":"media.assets","path":"exports","operation":"add","entries":[{"id":"shared","value":{"schema":"media-declarations-v1","kind":"export","type":"audio","profile":"pcm-wav-v1","file":"shared.wav.bytes"}}]}))
	var file := FileAccess.open(root.path_join("shared.wav.bytes"),FileAccess.WRITE)
	file.store_buffer(FileAccess.get_file_as_bytes("res://content/media/native/clicks.wav.bytes")); file.close()
	var tone := PackedByteArray(); tone.resize(44+96000*2)
	for entry in [[0,"RIFF"],[8,"WAVEfmt "],[36,"data"]]:
		for index in entry[1].length(): tone[entry[0]+index] = entry[1].unicode_at(index)
	tone.encode_u32(4,tone.size()-8); tone.encode_u32(16,16); tone.encode_u16(20,1); tone.encode_u16(22,1)
	tone.encode_u32(24,48000); tone.encode_u32(28,96000); tone.encode_u16(32,2); tone.encode_u16(34,16); tone.encode_u32(40,tone.size()-44)
	for index in 96000: tone.encode_s16(44+index*2,int(6000*(sin(TAU*500*index/48000.0)+sin(TAU*8000*index/48000.0))))
	file = FileAccess.open(root.path_join("filter-tone.wav.bytes"),FileAccess.WRITE); file.store_buffer(tone); file.close()
	var exports: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("exports.json")))
	exports.entries.append({"id":"filter-tone","value":{"schema":"media-declarations-v1","kind":"export","type":"audio","profile":"pcm-wav-v1","file":"filter-tone.wav.bytes"}})
	write(root.path_join("exports.json"),JSON.stringify(exports))
	write(root.path_join("routing.json"),JSON.stringify({"domain":"av.local-audio","path":"profiles","operation":"patch","entries":[{"id":"world-impact","value":{"far_metres":30.0}},{"id":"player-swing","value":{"routing":"world"}}]}))
	write(host.controller.mods.root.path_join("Overrides/p5-routing.json"),JSON.stringify({"domain":"av.local-audio","path":"profiles","operation":"patch","entries":[{"id":"world-impact","value":{"far_metres":32.0}}]}))
	host.controller.mods.rescan()
	if "p5.audio" not in host.controller.mods.selected: host.controller.mods.edit("p5.audio","toggle")

func audio_checks() -> void:
	var audio: Node3D = shell.local_audio
	var scope: String = core.snapshot().session
	if shell._focus_hold != 0: shell.focus_changed(true)
	var prefs: RefCounted = host.controller.providers.local_audio_preferences
	check("P5 muffling defaults Off",false,prefs.value("audio/world_muffling"))
	check("P5 active listener is actual view",true,audio.listener == shell.view.camera and host.controller.providers.view_composition.world.audio_listener_enable_3d and not host.get_viewport().audio_listener_enable_3d)
	var p: Dictionary = host.controller.providers.definitions.query("av.local-audio","profiles","world-impact").record
	check("P5 shipped MOD loose precedence",true,p.value.far_metres == 32.0 and p.fields.far_metres.provider == "@loose")
	var invalid: Dictionary = p.value.duplicate(true); invalid.far_metres = invalid.near_metres
	check("P5 invalid distance curve rejected",true,not preload("res://scripts/data/local_audio_policy.gd").new().validate_record("world-impact",invalid).is_empty())
	shell.combat_feedback.ensure_scope(scope)
	shell.combat_feedback._sound("controlled-mod-swing",106,0)
	var mod_voice: Dictionary = audio.voices.get("controlled-mod-swing",{})
	check("P5 valid mod world routing reaches player swing anchor",true,not mod_voice.is_empty() and mod_voice.node is AudioStreamPlayer3D and mod_voice.point == audio.listener.global_position)
	audio.stop_source("controlled-mod-swing")
	var rng: Dictionary = core.randomness.snapshot()
	var before := custody_snapshot()
	var point: Vector3 = audio.listener.global_position+Vector3(1,0,-2)
	var resource := {"provider":"p5.audio","key":"shared"}
	check("P5 controlled first ongoing source",true,audio.play(scope,"controlled-a",resource,"world-impact",point,Callable(),true).ok)
	check("P5 controlled second shared clip source",true,audio.play(scope,"controlled-b",resource,"world-impact",point+Vector3(7,0,0),Callable(),true,0.4).ok)
	if not audio.voices.has("controlled-a") or not audio.voices.has("controlled-b"): return
	var a: AudioStreamPlayer3D = audio.voices["controlled-a"].node
	var b: AudioStreamPlayer3D = audio.voices["controlled-b"].node
	check("P5 independent playback streams and nodes",true,a != b and a.stream != b.stream)
	check("P5 source gain/distance independent",true,a.volume_linear > b.volume_linear)
	var mix_a: AudioStreamPlayback = a.stream.instantiate_playback(); var mix_b: AudioStreamPlayback = b.stream.instantiate_playback()
	mix_a.start(1.0); mix_b.start(0.25)
	mix_a.mix_audio(1.0,256); mix_b.mix_audio(1.0,256)
	check("P5 independent controlled mixer cursors",true,absf(mix_a.get_playback_position()-mix_b.get_playback_position()) > 0.4)
	mix_a.stop(); mix_b.stop()
	if DisplayServer.get_name() != "headless":
		await frames(3) # 3D players admit queued starts on the first physics boundary.
		a.seek(1.0); b.seek(0.25); await frames(4)
		observations.driver_cursors = [a.get_playback_position(),b.get_playback_position(),a.stream_paused,b.stream_paused,AudioServer.get_driver_name()]
		check("P5 independent audio-driver cursors",true,absf(a.get_playback_position()-b.get_playback_position()) > 0.4)
	var b_position := b.global_position
	a.global_position += Vector3(4,0,0)
	check("P5 moving one engine instance leaves another",b_position,b.global_position)
	audio.set_gain("controlled-a",0.2)
	check("P5 gain changes leave other gain",0.4,audio.voices["controlled-b"].gain)
	audio.stop_source("controlled-a")
	check("P5 stop leaves other playback",true,b.playing and audio.voices.has("controlled-b"))
	var real_obstruction: Callable = audio.obstruction
	audio.obstruction = func(_s: String,_a: Vector3,_b: Vector3): return {"supported":true,"blocked":true,"provider":"controlled-wall-or-closed-door"}
	prefs.select("audio/world_muffling",true); audio.voices["controlled-b"].sample_at = 0
	audio.advance(0.075)
	var obstruction: float = audio.voices["controlled-b"].obstruction
	check("P5 opt-in smoothing has intermediate response",true,obstruction > 0 and obstruction < 1)
	check("P5 opt-in filter applied",true,audio.voices["controlled-b"].filter.cutoff_hz < 20500 and audio.voices["controlled-b"].filter_enabled)
	prefs.select("audio/world_muffling",false); audio.advance(0)
	check("P5 Off restores distance only",true,audio.voices["controlled-b"].obstruction == 0 and not audio.voices["controlled-b"].filter_enabled)
	prefs.select("audio/world_muffling",true); audio.obstruction = Callable(); audio.voices["controlled-b"].sample_at = 0; audio.advance(0.2)
	check("P5 unsupported optional obstruction diagnosed",true,audio.diagnostics.has("controlled-b") and audio.voices["controlled-b"].obstruction == 0)
	audio.obstruction = real_obstruction; prefs.select("audio/world_muffling",false)
	var anchor := [point]
	check("P5 controlled owner-follow source admitted",true,audio.play(scope,"controlled-anchor",resource,"world-impact",point,func(): return {"session":scope,"source":"controlled-anchor","position":anchor[0]},true).ok)
	anchor[0] += Vector3(2,0,0); audio.advance(0)
	check("P5 ongoing source follows current owner projection",anchor[0],audio.voices["controlled-anchor"].node.global_position)
	var hold: int = core.gates.acquire("p5-controlled-pause",scope,["simulation","input"])
	audio.advance(0)
	var stream_playback := b.get_stream_playback()
	await host.get_tree().create_timer(0.1).timeout # Wait for the audio-thread pause acknowledgement.
	var cursor := stream_playback.get_playback_position(); await host.get_tree().create_timer(0.08).timeout
	observations.paused_cursor = [cursor,stream_playback.get_playback_position(),b.stream_paused]
	check("P5 pause freezes eligible audio cursor",true,b.stream_paused and absf(cursor-stream_playback.get_playback_position()) < 0.06)
	check("P5 paused one-shot delivery is omitted",false,audio.play(scope,"paused-one-shot",resource,"world-impact",point).ok)
	check("P5 paused ongoing can be admitted",true,audio.play(scope,"paused-ongoing",resource,"world-impact",point,Callable(),true).ok)
	check("P5 paused ongoing owns no running cursor",false,audio.voices["paused-ongoing"].started)
	core.gates.release(hold,"p5-controlled-pause"); audio.advance(0)
	check("P5 eligible owner resumes ongoing once",true,audio.voices["paused-ongoing"].started)
	check("P5 resume cannot catch up omitted one-shot",false,audio.voices.has("paused-one-shot"))
	audio.stop_source("paused-ongoing")
	check("P5 ongoing resumes without new admission",false,b.stream_paused)
	prefs.select("audio/mute",true); audio.advance(0)
	check("P5 mute applies live",0.0,b.volume_linear)
	prefs.select("audio/mute",false)
	check("P5 invalid resource explicitly omitted",false,audio.play(scope,"controlled-invalid",{"provider":"missing","key":"missing"},"world-impact",point).ok)
	check("P5 audio does not consume gameplay RNG",rng,core.randomness.snapshot())
	check("P5 controlled audio does not mutate owner state",true,Equal.equal_input(before,custody_snapshot()))
	for id: String in audio.voices.keys(): audio.stop_source(id)
	check("P5 source retirement clears diagnostics",true,audio.voices.is_empty() and audio.diagnostics.is_empty())
	check("P5 controlled natural one-shot admitted",true,audio.play(scope,"natural-finish",106,"player-step",point).ok)
	var duration: float = audio.voices["natural-finish"].node.stream.get_length()
	await host.get_tree().create_timer(duration+0.2).timeout
	check("P5 natural completion releases source without another cue",false,audio.voices.has("natural-finish"))
	var curve: Dictionary = p.value
	check("P5 near/far falloff endpoints",true,audio.falloff(0,curve) == 1.0 and audio.falloff(curve.far_metres,curve) == 0.0)
	for iteration in 40:
		check("P5 controlled one-shot lifecycle "+str(iteration),true,audio.play(scope,"completed-source",resource,"world-impact",point).ok)
		audio.advance(121)
		check("P5 completed source/index released "+str(iteration),true,audio.voices.is_empty() and audio.diagnostics.is_empty())
	check("P5 retired anchor cannot leave a playback",false,audio.play(scope,"expired-anchor",resource,"world-impact",point,func(): return {},true).ok)
	check("P5 invalid anchor releases its source",true,audio.voices.is_empty())
	var position_before: Transform3D = audio.listener.global_transform
	audio.play(scope,"listener-motion",resource,"world-impact",point,Callable(),true)
	var original_gain: float = audio.voices["listener-motion"].distance_gain
	audio.listener.global_position += Vector3(6,0,0); audio.advance(0)
	check("P5 actual listener motion changes distance gain",true,audio.voices["listener-motion"].distance_gain != original_gain)
	audio.listener.global_transform = position_before
	var submissions: int = audio.submissions
	audio.play(scope,"listener-motion",resource,"world-impact",point,Callable(),true)
	check("P5 duplicate active source does not replay",submissions,audio.submissions)
	audio.stop_source("listener-motion")
	for index in audio.MAX_VOICES: audio.play(scope,"budget-"+str(index),resource,"player-step",point,Callable(),true)
	check("P5 stable equal-priority budget omission",false,audio.play(scope,"budget-extra",resource,"player-step",point,Callable(),true).ok)
	check("P5 higher-priority impact admitted",true,audio.play(scope,"budget-impact",resource,"world-impact",point,Callable(),true).ok)
	check("P5 deterministic oldest lower-priority eviction",false,audio.voices.has("budget-0"))
	for id: String in audio.voices.keys(): audio.stop_source(id)
	var body: Dictionary = shell.placement.snapshot()
	var excluded: Array[RID] = [shell.placement._actor.get_rid()]
	for entry: Dictionary in core.enemies.placement._bodies.values(): excluded.append(entry.node.get_rid())
	var static_path: Dictionary = shell.dungeon_assembly.audio_path(body.ticket,point,point+Vector3.DOWN*10,excluded)
	observations.real_loc_obstruction = static_path
	check("P5 real LOC static obstruction projection available",true,static_path.get("supported",false) and static_path.get("blocked",false))
	check("P5 auxiliary filter buses retired",1,AudioServer.bus_count)
	if DisplayServer.get_name() != "headless": await filter_output()

static func band_amplitude(samples: PackedVector2Array, hz: float) -> float:
	var real := 0.0; var imaginary := 0.0
	for index in samples.size():
		var mono := (samples[index].x+samples[index].y)*0.5
		real += mono*cos(TAU*hz*index/AudioServer.get_mix_rate()); imaginary += mono*sin(TAU*hz*index/AudioServer.get_mix_rate())
	return sqrt(real*real+imaginary*imaginary)/maxi(1,samples.size())

func filter_output() -> void:
	var audio: Node3D = shell.local_audio
	var prefs: RefCounted = host.controller.providers.local_audio_preferences
	var scope: String = core.snapshot().session
	var real_obstruction: Callable = audio.obstruction
	audio.obstruction = func(_s: String,_a: Vector3,_b: Vector3): return {"supported":true,"blocked":true,"provider":"controlled-filter-course"}
	check("P5 controlled dual-band source admitted through DATA export",true,audio.play(scope,"filter-output",{"provider":"p5.audio","key":"filter-tone"},"world-impact",audio.listener.global_position+audio.listener.global_basis.x*2,Callable(),true).ok)
	var v: Dictionary = audio.voices["filter-output"]
	var capture := AudioEffectCapture.new(); capture.buffer_length = 0.5
	AudioServer.add_bus_effect(AudioServer.get_bus_index(v.filter_bus),capture)
	await host.get_tree().create_timer(0.15).timeout
	capture.clear_buffer(); await host.get_tree().create_timer(0.12).timeout
	var plain := capture.get_buffer(capture.get_frames_available())
	var plain_ratio := band_amplitude(plain,8000)/maxf(0.000001,band_amplitude(plain,500))
	var original_facing: Vector2 = shell.view.facing
	var right_energy := Vector2.ZERO
	for sample: Vector2 in plain: right_energy += sample*sample
	shell.view.place_facing(scope,{"version":1,"yaw":wrapf(original_facing.x+180.0,-180.0,180.0),"pitch":original_facing.y})
	await host.get_tree().create_timer(0.15).timeout
	capture.clear_buffer(); await host.get_tree().create_timer(0.12).timeout
	var opposite := capture.get_buffer(capture.get_frames_available())
	var left_energy := Vector2.ZERO
	for sample: Vector2 in opposite: left_energy += sample*sample
	observations.actual_listener_pan = {"initial_energy":[right_energy.x,right_energy.y],"turned_energy":[left_energy.x,left_energy.y]}
	check("P5 actual listener turn changes mixed stereo localization",true,right_energy.y > right_energy.x*2 and left_energy.x > left_energy.y*2)
	shell.view.place_facing(scope,{"version":1,"yaw":original_facing.x,"pitch":original_facing.y})
	prefs.select("audio/world_muffling",true); v.sample_at = 0; audio.advance(1.0)
	await host.get_tree().create_timer(0.15).timeout
	capture.clear_buffer(); await host.get_tree().create_timer(0.12).timeout
	var filtered := capture.get_buffer(capture.get_frames_available())
	var filtered_ratio := band_amplitude(filtered,8000)/maxf(0.000001,band_amplitude(filtered,500))
	observations.actual_filter_output = {"plain_frames":plain.size(),"filtered_frames":filtered.size(),"plain_ratio":plain_ratio,"filtered_ratio":filtered_ratio,"mix_rate":AudioServer.get_mix_rate(),"input":"controlled 500/8000 Hz WAV through DATA; per-source 24 dB low-pass and AudioEffectCapture"}
	check("P5 rendered bus carries real mixed samples",true,plain.size() >= 1024 and filtered.size() >= 1024 and plain_ratio > 0.5)
	check("P5 actual muffling filters high-frequency output",true,filtered_ratio < plain_ratio*0.3)
	prefs.select("audio/world_muffling",false); audio.advance(0)
	check("P5 Off bypasses actual source bus filter",false,AudioServer.is_bus_effect_enabled(AudioServer.get_bus_index(v.filter_bus),0))
	audio.stop_source("filter-output"); audio.obstruction = real_obstruction
	check("P5 filter capture/bus retire with source",1,AudioServer.bus_count)


func preview_bytes(identity: Dictionary) -> PackedByteArray:
	var catalog: RefCounted = core.saves.publication_catalog()
	var selected: Dictionary = catalog.selected(identity,catalog.catalog.revision)
	if not selected.ok: return PackedByteArray()
	var job := preload("res://scripts/save/preview_job.gd").new()
	job.path = catalog.root.path_join(selected.reference.file); job.reference = selected.reference
	return job.read().get("png",PackedByteArray())

func save_view(label: String, expected_preview := true) -> Dictionary:
	if shell.windows.top().get("window") != "pause": shell.pause()
	shell.render(); await frames(2)
	core.provider.save_prepare_capture({"session":core.snapshot().session})
	var state := custody_snapshot()
	var rng: Dictionary = core.randomness.snapshot()
	var overlay: ColorRect
	var composition: Node = host.controller.providers.view_composition
	if DisplayServer.get_name() != "headless":
		overlay = ColorRect.new(); overlay.color = Color.MAGENTA; overlay.size = Vector2(composition.processed.size)
		composition.processed.add_child(overlay) # Controlled first-person/transient-pass sentinel.
	var identity := await save_named(label)
	var after := custody_snapshot()
	check("P5 capture advances no owners "+label,true,Equal.equal_input(state,after))
	for owner in state:
		if not Equal.equal_input(state[owner],after[owner]): observations[label+"-owner-"+owner] = {"before":state[owner],"after":after[owner]}
	check("P5 capture advances no gameplay RNG "+label,rng,core.randomness.snapshot())
	var bytes := preview_bytes(identity) if not identity.is_empty() else PackedByteArray()
	check("P5 preview presence agrees with renderer "+label,DisplayServer.get_name() != "headless" and expected_preview and host.controller.providers.view_composition.preview_fault.is_empty(),not bytes.is_empty())
	if not bytes.is_empty():
		var path := sandbox.path_join(label.validate_filename()+".png")
		var file := FileAccess.open(path,FileAccess.WRITE); file.store_buffer(bytes); file.close()
		observations[label+"-capture"] = terminals[-1].get("preview_evidence",{})
		var e: Dictionary = terminals[-1].preview_evidence
		check("P5 exact generation bound to rendered view "+label,identity,e.identity)
		var player: Dictionary = state.movement.payload.player
		check("P5 camera agrees with settled MOVE horizontal pose "+label,true,absf(e.camera_origin[0]-player.position[0]) < 0.001 and absf(e.camera_origin[2]-player.position[2]) < 0.001)
		var image := Image.new(); image.load_png_from_buffer(bytes)
		var magenta := false
		for y in image.get_height():
			for x in image.get_width():
				if image.get_pixel(x,y).is_equal_approx(Color.MAGENTA): magenta = true
		check("P5 preview excludes controlled transient-pass sentinel "+label,false,magenta)
		var processed: Image = composition.processed.get_texture().get_image()
		check("P5 sentinel actually present in overlay-inclusive target "+label,true,processed.get_pixel(0,0).is_equal_approx(Color.MAGENTA))
	if is_instance_valid(overlay): overlay.free()
	return {"identity":identity,"state":state,"png_sha256":Bundle.digest(bytes),"has_preview":not bytes.is_empty()}

func preview_failures(branch: Dictionary) -> void:
	var catalog: RefCounted = core.saves.publication_catalog()
	var selected: Dictionary = catalog.selected(branch.identity,catalog.catalog.revision)
	var original: PackedByteArray = FileAccess.get_file_as_bytes(catalog.root.path_join(selected.reference.file))
	var archive := Bundle.Zip.decode(original)
	var before := custody_snapshot()
	for fault in ["missing","mismatched","corrupt"]:
		var entries: Dictionary = archive.entries.duplicate(true)
		var m: Dictionary = Plain.new().decode(entries["manifest.json"]).value
		if fault == "missing": entries.erase("preview.png")
		elif fault == "mismatched" and m.preview.state == "present": m.preview.identity.generation = "999999"
		elif fault == "corrupt" and entries.has("preview.png"): entries["preview.png"] = PackedByteArray([0,1,2])
		entries["manifest.json"] = Bundle.json_bytes(m)
		var bytes: PackedByteArray = Bundle.Zip.encode(entries).bytes
		var path := sandbox.path_join("controlled-preview-"+fault+".zip")
		var file := FileAccess.open(path,FileAccess.WRITE); file.store_buffer(bytes); file.close()
		var job := preload("res://scripts/save/preview_job.gd").new()
		job.path = path; job.reference = selected.reference.duplicate(true)
		job.reference.bytes = str(bytes.size()); job.reference.sha256 = Bundle.digest(bytes)
		check("P5 controlled "+fault+" preview is placeholder",true,job.read().is_empty())
	check("P5 preview browsing never reconstructs owners",true,Equal.equal_input(before,custody_snapshot()))
	var committed: Dictionary = catalog.catalog
	host.controller.storage.adapter.faults["save_candidate"] = "write"
	shell.save_picker.begin("overwrite"); shell.render(); select_control("Confirm")
	for attempt in 600:
		await host.get_tree().process_frame
		if not shell.save_picker.pending: break
	host.controller.storage.adapter.faults.clear()
	check("P5 required write failure remains failure",true,not terminals[-1].ok and not terminals[-1].committed)
	check("P5 required failure preserves committed slot and preview",committed,catalog.catalog)

func stock_settings() -> void:
	if shell.windows.top().get("window") != "pause": shell.pause()
	shell.render(); select_control("Settings"); shell.render(); await frames(2)
	var settings: RefCounted = host.controller.settings
	var toggle := host.panel.find_child("WorldSoundMuffling",true,false) as CheckButton
	check("P5 actual stock muffling handler exists",true,is_instance_valid(toggle))
	if is_instance_valid(toggle):
		settings.adapter.faults.settings_stage = true
		toggle.toggled.emit(true); await frames(2)
		check("P5 stock apply succeeds separately from save failure",true,settings.effective["audio/world_muffling"] and shell.message.contains("not saved"))
		settings.adapter.faults.clear()
		var prefs: RefCounted = host.controller.providers.local_audio_preferences
		check("P5 invalid preference rejected atomically",false,prefs.select("audio/effects_percent",101.0).ok)
		check("P5 failed save leaves live accepted choice",true,prefs.value("audio/world_muffling"))
		check("P5 preference retry saves",true,settings.save_accepted().ok)
	var prefs: RefCounted = host.controller.providers.local_audio_preferences
	var gain := host.panel.find_child("SoundEffectsVolume",true,false) as HSlider
	check("P5 actual stock sound volume handler exists",true,is_instance_valid(gain))
	if is_instance_valid(gain):
		gain.grab_focus(); gain.value_changed.emit(37.0); await frames(2)
		gain = host.panel.find_child("SoundEffectsVolume",true,false) as HSlider
		if DisplayServer.get_name() != "headless": check("P5 stock sound slider keeps focus after live apply",true,gain.has_focus())
		check("P5 stock gain handler applies independently",37.0,prefs.value("audio/effects_percent"))
		gain = host.panel.find_child("SoundEffectsVolume",true,false) as HSlider
		gain.value_changed.emit(101.0); await frames(2)
		check("P5 stock invalid gain rejected atomically",37.0,prefs.value("audio/effects_percent"))
	var mute := host.panel.find_child("SoundMute",true,false) as CheckButton
	check("P5 actual stock mute handler exists",true,is_instance_valid(mute))
	if is_instance_valid(mute):
		mute.toggled.emit(true); await frames(2)
		check("P5 stock mute applies",true,prefs.value("audio/mute"))
		mute = host.panel.find_child("SoundMute",true,false) as CheckButton
		mute.toggled.emit(false); await frames(2)
		check("P5 stock unmute applies",false,prefs.value("audio/mute"))
	if DisplayServer.get_name() != "headless": await capture(host,"p5-stock-sound-settings")
	# Existing settings Back, then ordinary pause Resume remain reachable.
	var back := button("Cancel / Back")
	if DisplayServer.get_name() != "headless" and is_instance_valid(back):
		back.grab_focus(); await frames(3)
		check("P5 settings Back scrolls into reachable display",true,host.get_viewport_rect().encloses(back.get_global_rect()))
	select_control("Cancel / Back"); shell.render()
	if shell.windows.top().get("window") == "pause": select_control("Resume")
	await tick(2)

func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage
	core.saves.terminal.connect(func(r: Dictionary): terminals.append(r.duplicate(true)))
	host.set_physics_process(false)
	configure_content()
	var start := Time.get_ticks_usec()
	host.controller.select_folder(fixture.classic_source)
	observations.complete_composition_prepare_usec = Time.get_ticks_usec()-start
	check("P5 complete real adapter composition publishes",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok: observations.publication = host.controller.prepared_content; return result()
	host.controller.continue_to_menu("run"); host.render(); shell.synchronize_startup()
	if stage == "presentation-reader":
		var read := Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("presentation-expected.json")))
		check("P5 cold expectations available",true,read.ok)
		if not read.ok: return result()
		check("P5 fresh-process saved muffling restored",true,host.controller.providers.local_audio_preferences.value("audio/world_muffling"))
		check("P5 fresh-process gain restored",37.0,host.controller.providers.local_audio_preferences.value("audio/effects_percent"))
		check("P5 fresh-process unmuted choice restored",false,host.controller.providers.local_audio_preferences.value("audio/mute"))
		select_control("Load Game"); shell.render()
		var picker: RefCounted = shell.save_picker
		for label in ["P5 view A","P5 view B","P5 view A"]:
			var branch: Dictionary = read.value.branches[label]
			picker.choose(branch.identity)
			for attempt in 240:
				await host.get_tree().process_frame
				if not picker._preview_loading and (picker.preview_identity == branch.identity or not branch.has_preview): break
			check("P5 cold browse reconstructs no session",true,core.snapshot().session.is_empty() and core.enemies._actors.is_empty())
			check("P5 cold selected preview identity",branch.identity if branch.has_preview else {},picker.preview_identity)
			if branch.has_preview: check("P5 cold pixels match exact generation",branch.png_sha256,Bundle.digest(preview_bytes(branch.identity)))
		# Rapid selection/retirement while read is outstanding cannot publish stale UI.
		picker.choose(read.value.branches["P5 view B"].identity); picker.back(); await frames(5)
		check("P5 retired picker cannot accept preview",false,picker.active())
		await load_slot(read.value.branches["P5 view B"].identity)
		check("P5 cold ordinary native ready",true,core.snapshot().ready)
		if core.snapshot().ready:
			shell.pause(); shell.render(); compare_branch(read.value.branches["P5 view B"].state,"P5 cold")
			check("P5 cold load replays no completed sounds",0,shell.local_audio.voices.size())
			close_picker(); await tick(2)
	else:
		select_control("Start M2 Encounter"); await wait_entry()
		check("P5 ordinary encounter ready",true,core.snapshot().ready)
		if not core.snapshot().ready: observations.entry = core._receipts; return result()
		await audio_checks()
		_cue_observer = func(event: Dictionary): _delivered.append(event.duplicate(true))
		core.physical.component_settled.connect(_cue_observer)
		var steps: int = shell.movement_audio.submitted
		key(KEY_W,true); await tick(50); key(KEY_W,false); await tick(2)
		key(KEY_S,true); await tick(40); key(KEY_S,false); await tick(2)
		observations.walk_audio = {"submitted":shell.movement_audio.submitted,"omitted":shell.movement_audio.omitted,"steps":shell.ground.feedback.steps,"policy":shell.movement_audio._policy.duplicate(true),"ground":shell.ground.reason,"diagnostics":shell.movement_audio.diagnostics.duplicate(),"scope":shell.movement_audio.scope,"local_scope":shell.local_audio.scope}
		check("P5 ordinary walking emits local cues",true,shell.movement_audio.submitted > steps)
		var branches := {"P5 view A":await save_view("P5 view A")}
		if branches["P5 view A"].identity.is_empty(): return result()
		close_picker(); shell.render()
		shell.view.place_facing(core.snapshot().session,{"version":1,"yaw":75.0,"pitch":10.0})
		await tick(2)
		branches["P5 view B"] = await save_view("P5 view B")
		if branches["P5 view B"].identity.is_empty(): return result()
		await preview_failures(branches["P5 view B"])
		if DisplayServer.get_name() != "headless":
			check("P5 distinct saved view has distinct pixels",true,branches["P5 view A"].png_sha256 != branches["P5 view B"].png_sha256)
			await capture(host,"p5-save-picker-overlay-exclusion")
			var composition: Node = host.controller.providers.view_composition
			close_picker(); shell.render()
			composition.preview_fault = "timeout"
			var fallback := await save_view("P5 optional preview timeout")
			check("P5 optional timeout still commits",true,not fallback.identity.is_empty())
			composition.preview_fault = ""
			check("P5 capture timeout releases own hold",false,core._save_capture)
			close_picker(); shell.render()
			var reset := func():
				if core._save_capture: composition.reset_temporal()
			RenderingServer.frame_pre_draw.connect(reset)
			var stale := await save_view("P5 retired view revision",false)
			if RenderingServer.frame_pre_draw.is_connected(reset): RenderingServer.frame_pre_draw.disconnect(reset)
			check("P5 retired view uses placeholder without failing save",true,not stale.identity.is_empty() and not stale.has_preview)
			check("P5 retired capture releases own hold",false,core._save_capture)

		close_picker(); shell.render()
		core.provider.save_prepare_capture({"session":core.snapshot().session})
		var released := []
		var observe := func(event: Dictionary):
			if event.kind == "encoding": released.append(not core._save_capture and core.gates.simulation())
		core.saves.progress.connect(observe)
		await shell.quicksave()
		core.saves.progress.disconnect(observe)
		check("P5 quicksave resumes after isolated capture",[true],released)
		check("P5 ordinary quicksave commits",true,terminals[-1].committed and core.saves.quick_target().ok)
		await stock_settings()
		write(sandbox.path_join("presentation-expected.json"),Bundle.json_bytes({"branches":branches}).get_string_from_utf8())
		# Real rat contact verifies settled source positions, then delivery release.
		var opponent: String = core.enemies.sensory_roster(core.snapshot().session)[0]
		for attempt in 100:
			face_enemy(opponent); key(KEY_W,true); await tick(2); key(KEY_W,false); await tick(); await punch(true)
			if not _delivered.is_empty(): break
		check("P5 actual rat combat delivers eligible cue",true,not _delivered.is_empty())
		if not _delivered.is_empty():
			var count: int = shell.local_audio.submissions
			shell.combat_feedback.present(_delivered[0]); shell.combat_feedback.present(_delivered[0])
			check("P5 stale settled combat cue cannot replay",count,shell.local_audio.submissions)
		check("P5 completed combat decisions release",true,shell.combat_feedback.decisions.is_empty() and shell.combat_feedback._operations.is_empty())
		await return_title()
		check("P5 title retirement clears sources",true,shell.local_audio.voices.is_empty() and shell.local_audio.diagnostics.is_empty())
	shell.request_quit(); shell.render()
	if is_instance_valid(button("Discard and Quit")): select_control("Discard and Quit")
	return result()
