extends "res://tests/ph_geometry_cases.gd"
## Checked scenario fixture, independent engine mixer output and native SAVE.
const Fixtures = preload("res://tests/ph_music_fixtures.gd")
const Music = preload("res://scripts/av/dungeon_music.gd")
const Policy = preload("res://scripts/data/dungeon_music_policy.gd")
const Media = preload("res://tests/replacement_fixture.gd")
const Bank = preload("res://scripts/av/media_preferences.gd")
const Mod := "test.dungeon-music"
const Site := "packs/classic#place-04310"
const OtherSite := "packs/classic#place-04311"
const DeferredSite := "packs/classic#place-04312"
const Wav := "song.dungeon"
const Ogg := "asset.test.dungeon-music.ogg"
const Midi := "asset.test.dungeon-music.midi"
var _music: Node
var _playback: Node
var _preferences: RefCounted

func result() -> Dictionary:
	var report := super.result()
	report.fixture = "ph-dungeon-music-v1"
	return report

func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage
	if stage == "buffer":
		preload("res://tests/ph_music_costs.gd").check_buffer(self)
		return result()
	if stage == "timeline":
		preload("res://tests/ph_music_timing.gd").new().timeline(self)
		return result()
	if stage in ["exterior","shared","exterior-write","exterior-read","mapping","stock-repeat"]:
		await load("res://tests/ph_exterior_music.gd").new().exercise(self,fixture)
		return result()
	if stage == "references":
		Fixtures.references(self,host.controller.mods)
		var empty := _measure(PackedVector2Array())
		check("empty capture cannot prove silence",false,_silent(empty))
		return result()
	if stage == "rapid": Fixtures.recordings(self,host.controller.mods)
	if stage == "voices": Fixtures.same_score(self,host.controller)
	if stage == "replacement": Fixtures.replacement(self,host.controller.mods)
	if stage in ["mod","fallback","invalid","timing"]: _install_mod()
	var setup_start := Time.get_ticks_usec()
	host.controller.select_folder(fixture.classic_source)
	var prepared: Dictionary = host.controller.prepared_content
	if stage == "invalid":
		check("invalid chosen replacement blocks configuration",false,prepared.ok)
		check("invalid media gets explicit contribution recovery",true,str(prepared).contains("broken.wav"))
		check("invalid content cannot select earlier stock target","before_readiness",host.controller.providers.media.resolve_music(Wav).kind)
		var c: RefCounted = host.controller
		var file := FileAccess.open(c.mods.root.path_join("Mods/DungeonMusic/broken.wav"),FileAccess.WRITE)
		file.store_buffer(FileAccess.get_file_as_bytes("res://content/media/native/clicks.wav.bytes"))
		file.close()
		c.mods.rescan()
		c.settings.apply({Bank.SETTING:JSON.stringify({"provider":Mod,"key":"recorded"})},func(_values): return true)
		c.check_content()
		check("present invalid bank requires explicit recovery",true,c.prepared_content.get("kind")=="wrong_type" and c.prepared_content.get("source")=="midi-bank" and not c.menu_entered)
		c.settings.apply({Bank.SETTING:JSON.stringify({"provider":"optional.absent","key":"bank"})},func(_values): return true)
		c.check_content()
		check("repaired recording and missing optional bank allow menu",true,c.prepared_content.ok and c.continue_to_menu("run").ok)
		var fallback: Dictionary = c.providers.media_preferences.capture()
		check("missing optional bank reports validated default",true,fallback.ok and fallback.get("identity",{}).get("sha256")==Bank.Native.BANK_HASH and not fallback.get("preference_issue","").is_empty())
		check("same target after repair",Mod,c.providers.media.resolve_music(Wav).get("provenance",{}).get("provider"))
		return result()
	check("full stock composition prepares with selected content",true,prepared.ok)
	if not prepared.ok:
		observations.preparation = prepared
		return result()
	host.controller.continue_to_menu("run"); host.render(); shell.synchronize_startup()
	_music = shell.dungeon_music
	_playback = shell.music_playback
	_preferences = host.controller.providers.media_preferences
	if stage=="clock":
		preload("res://tests/ph_music_timing.gd").stock_clock(self,_playback)
		return result()
	var timing: RefCounted
	if stage=="timing":
		timing = preload("res://tests/ph_music_timing.gd").new()
	if stage == "mod":
		var probe := RandomNumberGenerator.new()
		for seed_value in 20:
			probe.seed = seed_value
			if probe.randi_range(0,1) == 1:
				_music._random.seed = seed_value
				break
	await host.get_tree().process_frame
	check("title does no playback work",false,_playback.is_processing())
	if stage in ["entry","voices","replacement"]:
		observations.synchronous_setup_us = Time.get_ticks_usec()-setup_start
		if result().ok: await preload("res://tests/ph_music_costs.gd").new().run(self)
		return result()
	if stage == "stock":
		_source_checks()
		if not result().ok: return result()
	if stage in ["mod","fallback"]:
		# Models an accepted bank reference whose selected export is now the
		# wrong type. The normal bank control would refuse to create this value.
		host.controller.settings.apply({Bank.SETTING:JSON.stringify({"provider":Mod,"key":"recorded"})},func(_values): return true)
		check("configured MIDI bank actually fails", "wrong_type", _preferences.capture().get("kind"))
	if stage == "reader":
		var slot: Variant = JSON.parse_string(FileAccess.get_file_as_string(sandbox.path_join("music-slot.json")))
		check("writer supplied committed native slot",true,slot is Dictionary)
		if not slot is Dictionary: return result()
		await load_slot(slot)
	else:
		if not start_scenario(): return result()
		check("covered entry starts no track",{},_playback.projection())
		await wait_entry()
	if shell._focus_hold != 0: shell.focus_changed(true)
	check("ordinary PH gameplay commits",true,core.snapshot().ready)
	if not core.snapshot().ready: return result()
	if timing!=null: timing.begin(self)
	await _wait_for_track()
	var opening: Dictionary = _music.projection()
	observations.opening = opening
	check("requester reads the committed PH site",Site,opening.site)
	var has_track: bool = _playback.is_active(opening.id)
	check("ordinary PH admits a real playback instance",true,has_track)
	if not has_track:
		await return_title()
		return result()
	observations.backend = _playback.projection()[opening.id]
	match stage:
		"timing": await timing.measure(self,opening)
		"stock","writer","reader": await _stock(opening)
		"mod": await _mod(opening)
		"rapid": await _rapid(opening)
		"fallback": await _fallback(opening)
	if stage == "writer" and result().ok:
		core.saves.terminal.connect(_record_save_terminal)
		var identity := await save_named("PH dungeon music")
		if not identity.is_empty(): write(sandbox.path_join("music-slot.json"),JSON.stringify(identity))
		else: check("native music writer supplies a slot",true,false)
	await return_title()
	var settled: Dictionary = await _playback.settle()
	await host.get_tree().process_frame
	check("title releases old playback and mixer references",true,settled.ok and _playback.projection().is_empty())
	check("title retains no selection or processing",true,_music.projection().site.is_empty() and _music._waiting_track.is_empty() and not _playback.is_processing())
	if stage == "fallback" and result().ok:
		await _fresh_replacement(opening)
	observations.cost = _playback.measurements.duplicate(true)
	if stage in ["stock","mod","reader","writer"]:
		check("no generator skips during playback",0,_playback.measurements.underruns)
	return result()

func _source_checks() -> void:
	var providers: RefCounted = host.controller.providers
	var rule: Dictionary = providers.definitions.point_query(Policy.DOMAIN,{"site":Site})
	var source: Dictionary = providers.layouts.dungeon_music_seed(Site)
	check("pinned PH field and region are decoded", [30,17,69,10621,4382],
		[source.get("field"),source.get("region"),source.get("record"),source.get("address"),source.get("seed")])
	check("independent DFU seed vectors", [0,8,0,13],
		[Music.classic_index(0,15),Music.classic_index(1,15),Music.classic_index(4382,15),Music.classic_index(65535,15)])
	check("stock ordered playlist matches independent DFU fixture",
		["song.dungeon","song.dungeon5","song.dungeon6","song.dungeon7","song.dungeon8","song.dungeon9","song.gdngn10","song.gdngn11","song.gdungn4","song.gdungn9","song.04","song.05","song.07","song.15","song.28"],
		rule.get("profile",{}).get("tracks"))
	for track: String in rule.get("profile",{}).get("tracks",[]):
		var resolved: Dictionary = providers.media.resolve_music(track)
		check("classic HMI resolves "+track,true,resolved.ok)
		if resolved.ok:
			var converter := preload("res://scripts/data/classic_hmi.gd").new()
			var decoded: Dictionary = converter.decode(resolved.classic_sequence)
			var input := converter.playback_input(resolved.classic_sequence)
			check("converted MIDI is accepted "+track,true,decoded.ok and input.ok and preload("res://scripts/data/native_media.gd").midi(input.smf).ok)
			if not decoded.ok or not input.ok: return
			var full: Dictionary = decoded.value.projection()
			check("same SMF and provenance "+track,true,full.smf == input.smf and full.provenance == input.provenance)

func _stock(opening: Dictionary) -> void:
	check("PH stock selects Dungeon General MIDI",Wav,opening.track)
	var instance: Dictionary = _playback._instances[opening.id]
	check("stock uses classic source and real MIDI synth",true,instance.source.classic_id == "DUNGEON.HMI" and instance.type == "midi" and instance.submitted > 0)
	if stage == "reader":
		check("fresh native reader reconstructs playback from the restored site",true,core.last_intent.mode == "load" and opening.attempt == 1)
		check("cold reader reloads application music mix",[35.0,false],[_preferences.music_percent(),_preferences.music_muted()])
		return
	if stage == "stock":
		var player: AudioStreamPlayer = instance.player
		# Isolate the actual music voice for mixer capture, with world audio intact.
		if DisplayServer.get_name() != "headless": await _capture_music(player)
		shell.pause(); shell.render()
		var submitted: int = instance.submitted
		await host.get_tree().create_timer(0.35).timeout
		check("Escape keeps one continuous score",true,not core.gates.simulation() and not player.stream_paused and instance.submitted > submitted and _music.projection().id == opening.id)
		select_control("Resume"); await frames(5)
		check("stock resume retains the voice",true,not player.stream_paused and _music.projection().id == opening.id)
		var before: Vector3 = shell.placement.snapshot().position
		key(KEY_W,true); await frames(12); key(KEY_W,false)
		check("ordinary movement continues current music",true,shell.placement.snapshot().position.distance_to(before) > 0.05 and _music.projection().id == opening.id)
		shell.pause(); shell.render(); select_control("Return to Title")
		await wait_entry()
		check("return stays cancellable under the music pause",true,core.snapshot().phase == "confirmation" and player.stream_paused)
		shell.render(); select_control("Keep Playing")
		await wait_entry(); await frames(3)
		shell.render()
		if shell.windows.top().get("window") == "pause": select_control("Resume")
		await host.get_tree().create_timer(0.50).timeout
		observations.cancel_resume = {"paused":player.stream_paused,"id":_music.projection().id,"phase":core.snapshot().phase,
			"simulation":core.gates.simulation(),"window":shell.windows.top().get("window"),"holds":core.gates._holds.duplicate(true)}
		check("cancelled return keeps the same score",true,_music.projection().id == opening.id and not player.stream_paused)
	if stage == "writer":
		await host.get_tree().create_timer(0.75).timeout
		_adjust_music_settings(instance.player)

func _adjust_music_settings(player: AudioStreamPlayer) -> void:
	shell.pause(); shell.render(); select_control("Settings"); shell.render()
	var slider := host.panel.find_child("MusicVolume",true,false) as HSlider
	var mute := host.panel.find_child("MusicMute",true,false) as CheckButton
	check("stock music controls available",true,slider != null and mute != null)
	if slider == null or mute == null: return
	var settings: RefCounted = host.controller.settings
	settings.adapter.faults.settings_stage = true
	slider.value = 35
	check("real stock slider applies despite failed save",[35.0,70.0],[settings.effective[Bank.MUSIC_VOLUME],settings.value(settings.persisted,Bank.MUSIC_VOLUME)])
	check("accepted slider updates the same engine voice gain",true,is_equal_approx(player.volume_linear,0.35))
	var result: Dictionary = _preferences.select_music_mix(Bank.MUSIC_VOLUME,-1.0)
	check("invalid music mix keeps accepted value",[false,35.0],[result.ok,_preferences.music_percent()])
	mute.button_pressed = true
	check("stock mute brings the same engine voice to zero",[true,0.0],[_preferences.music_muted(),player.volume_linear])
	mute.button_pressed = false
	settings.adapter.faults.erase("settings_stage")
	select_control("Retry Save")
	check("stock Retry Save persists mixer values",[35.0,false],[settings.value(settings.persisted,Bank.MUSIC_VOLUME),settings.value(settings.persisted,Bank.MUSIC_MUTE)])
	shell.render(); select_control("Cancel / Back"); shell.render(); select_control("Resume")

func _capture_music(player: AudioStreamPlayer) -> void:
	var bus := AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(bus,"PH Music Test")
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 0.5
	AudioServer.add_bus_effect(bus,capture)
	player.bus = "PH Music Test"
	var audible := await _energy(capture)
	var id: String = _music.projection().id
	var before: int = _playback._instances[id].submitted
	_preferences.select_music_mix(Bank.MUSIC_MUTE,true)
	var muted := await _energy(capture)
	check("muted voice advances at zero volume",true,player.volume_linear == 0.0 and _music.projection().id == id and _playback._instances[id].submitted > before)
	_preferences.select_music_mix(Bank.MUSIC_MUTE,false)
	check("unmute restores live gain",true,_music.projection().id == id and is_equal_approx(player.volume_linear,_preferences.music_gain()*_playback._instances[id].gain))
	player.bus = "Master"
	AudioServer.remove_bus(bus)
	observations.music_mix = {"audible":audible,"muted":muted,"mix_rate":AudioServer.get_mix_rate()}
	check("real rendered MIDI reaches the mixer",true,audible.frames > 0 and audible.mean_square > 0.000001)
	check("real rendered mute silences the isolated music bus",true,_silent(muted))

func _energy(capture: AudioEffectCapture) -> Dictionary:
	await host.get_tree().create_timer(0.22).timeout
	capture.clear_buffer()
	await host.get_tree().create_timer(0.22).timeout
	var count := capture.get_frames_available()
	return _measure(capture.get_buffer(count) if count else PackedVector2Array())

func _silent(window: Dictionary) -> bool:
	return window.frames > 0 and window.mean_square < 0.000000001

func _measure(samples: PackedVector2Array) -> Dictionary:
	var energy := 0.0
	for sample: Vector2 in samples: energy += sample.length_squared()
	return {"frames":samples.size(),"mean_square":energy/samples.size() if not samples.is_empty() else null}

func _mod(opening: Dictionary) -> void:
	check("site uses loose shuffle override",["dungeon","shuffle"],[opening.playlist,_music._policy.profile.selection])
	var sid: String = core.snapshot().session
	var first: Dictionary = _playback._instances[opening.id]
	check("recorded target override is independent of the broken bank",true,first.type == "audio" and first.source.provider == Mod)
	_music._bind_context(sid,DeferredSite)
	_music._refresh()
	check("authored boundary switch preserves the currently audible instance",true,_music.projection().playlist == "deferred-theme" and _music.projection().id == opening.id and not _playback.preparing_music())
	_music._bind_context(sid,Site)
	_music._refresh()
	check("return before boundary drops the deferred theme",opening.attempt,_music.projection().attempt)
	var events := []
	var observe := func(event: Dictionary):
		if event.scope.session == sid and event.kind == "Finished": events.append(event)
	_playback.boundary.connect(observe)
	await _wait_for_track(opening.id)
	var next: Dictionary = _music.projection()
	check("natural recorded boundary consumes the next shuffle entry",true,events.size() == 1 and events[0].id == opening.id and next.id != opening.id and [Wav,Ogg].has(next.track) and next.track != opening.track)
	check("actual WAV and Ogg profiles both play",["pcm-wav-v1","vorbis-v1"] if opening.track == Wav else ["vorbis-v1","pcm-wav-v1"],
		[first.source.profile,_playback.projection().get(next.id,{}).get("source",{}).get("profile")])
	_playback.boundary.disconnect(observe)
	if next.id.is_empty(): return
	# A controlled committed-context input to the same requester. No second
	# playable dungeon/ordinary doorway is available in this increment.
	_preferences.select_bank("","")
	var prepared_count: int = _playback.measurements.prepared
	_music._bind_context(sid,OtherSite)
	_music._refresh()
	check("distinct setting prepares MIDI without replacing the audible recording",true,_playback.preparing_music() and _music.projection().id == next.id)
	_music._bind_context(sid,Site)
	_music._shuffle = [0] if next.track == Wav else [1]
	_music._refresh()
	for i in 180:
		if not _playback.preparing_music() and not _music._needs_track: break
		await host.get_tree().process_frame
	check("obsolete MIDI worker releases without starting playback",true,_playback.measurements.discarded_preparations == 1 and _playback.measurements.prepared == prepared_count and _music.projection().id == next.id)
	_music._bind_context(sid,OtherSite)
	_music._refresh()
	await _wait_for_track(next.id)
	var transition: Dictionary = _music.projection()
	check("site mapping starts a cross-backend fade",true,transition.track == Midi and _playback.is_active(next.id) and _playback._instances[transition.id].type == "midi")
	if transition.track != Midi: return
	await frames(2)
	var prior_gain: float = _playback.projection()[transition.id].gain
	check("both voices remain audible partway into the fade",true,prior_gain > 0.0 and prior_gain < 1.0 and _playback.is_active(next.id))
	_music._bind_context(sid,Site)
	_music._shuffle = [0] if next.track == Wav else [1]
	_music._refresh()
	check("rapid return reuses the already audible instance",next.id,_music.projection().id)
	check("retarget starts from current MIDI gain",prior_gain,_playback.projection()[transition.id].gain)
	_music._boundary({"scope":first.scope,"id":opening.id,"kind":"Finished"})
	check("duplicate old boundary leaves retarget unchanged",next.id,_music.projection().id)
	_music._bind_context(sid,OtherSite)
	_music._refresh()
	var loop_events := []
	var loop_listener := func(event: Dictionary):
		if event.id == transition.id and event.kind == "LoopBoundary": loop_events.append(event)
	shell.pause(); shell.render()
	var paused_time: int = core.calendar.query().timestamp
	_playback.boundary.connect(loop_listener)
	for i in 180:
		if not loop_events.is_empty(): break
		await host.get_tree().process_frame
	_playback.boundary.disconnect(loop_listener)
	await frames(2)
	check("real loop boundary keeps a fixed MIDI score playing",true,not loop_events.is_empty() and _music.projection().id == transition.id)
	check("real MIDI loop crosses while gameplay stays paused",true,not core.gates.simulation() and core.calendar.query().timestamp == paused_time and not _playback._instances[transition.id].paused)
	select_control("Resume"); await frames(2)
	check("resume retains the same looping instance",transition.id,_music.projection().id)
	if not loop_events.is_empty():
		_music._boundary(loop_events.back())
		check("duplicate loop boundary cannot schedule another draw",false,_music._needs_track)
	# Controlled site metadata, actual selected recordings and MIDI boundary.
	var street := {"kind":"exterior","type":1,"daylight":true,"weather":"Sunny"}
	_music._bind_context(sid,OtherSite,street)
	_music._bind_context(sid,OtherSite,street.merged({"weather":"Snow"},true))
	check("a pending outdoor change cannot keep indoor music",true,_music._needs_track)
	_music._bind_context(sid,OtherSite,street.merged({"weather":"Thunder"},true))
	_music._refresh()
	check("site rain mapping reuses audible MIDI",true,_music.projection().playlist=="site-theme" and _music.projection().id==transition.id)
	for weather in ["Snow","Cloudy"]:
		_music._bind_context(sid,OtherSite,street.merged({"weather":weather},true))
		_music._refresh()
		check("defer outdoor "+weather,true,_music.projection().id==transition.id and not _playback.preparing_music())
	await _wait_for_track(transition.id)
	check("latest outdoor choice at loop",true,_music.projection().playlist=="cloudy" and _music.projection().track==Wav and _music.projection().id!=transition.id)
	_music._bind_context(sid,OtherSite,street.merged({"court":true},true))
	check("court overrides outdoor deferral",true,_music._needs_track and _music._policy.playlist=="court")

func _switch(index: int) -> void:
	_music._bind_context(core.snapshot().session,Fixtures.SITES[index])
	_music._refresh()

func _rapid(opening: Dictionary) -> void:
	var player: AudioStreamPlayer = _playback._instances[opening.id].player
	# Advance the actual linear fade clock in exact increments. The mixer runs
	# independently, so measure real cursor progress on both sides of the turn.
	_playback._advance_fade(5.0)
	await frames(6)
	var start := player.get_playback_position()
	_switch(1)
	_playback._advance_fade(1.0)
	_switch(2)
	_playback._advance_fade(1.0)
	var mix: Dictionary = _playback.projection()
	check("three distinct recordings overlap",true,mix.size() == 3 and _music.projection().track == Fixtures.SONGS[2] and is_equal_approx(mix[opening.id].gain,0.64))
	if not result().ok: return
	_switch(0)
	check("saturated return targets original voice immediately",opening.id,_music.projection().id)
	check("whole mix continuous",mix,_playback.projection())
	_playback._advance_fade(5.0)
	await frames(6)
	var settled: Dictionary = await _playback.settle()
	check("original recording advances without restart",true,settled.ok and _playback.is_active(opening.id) and start > 0 and player.get_playback_position() > start)
	check("other voices retired with no new admission",[3,[opening.id]],[_playback.measurements.prepared,_playback.projection().keys()])

	if not result().ok: return
	# Saturate again with A/B/C, this time requesting a genuinely new song.
	_switch(1)
	_playback._advance_fade(1.0)
	_switch(2)
	_playback._advance_fade(1.0)
	_switch(3)
	var choice: String = _music._waiting_track
	var state: int = _music._random.state
	_music._refresh()
	_music._refresh()
	check("full mix defers one draw without reroll",true,choice in Fixtures.SONGS.slice(3) and choice == _music._waiting_track and state == _music._random.state and _playback.measurements.prepared == 5)
	_switch(0)
	check("audible choice supersedes waiting song",true,_music._waiting_track.is_empty() and _music.projection().id == opening.id)
	_switch(3)
	choice = _music._waiting_track
	_playback._advance_fade(5.0)
	await _wait_for_track(opening.id)
	check("slot release fulfills exactly one selection",true,not choice.is_empty() and _music.projection().track == choice and _music._waiting_track.is_empty() and _playback.measurements.prepared == 6 and _playback.measurements.peak_instances == 3)
	_switch(1)
	_switch(2) # Distinct from A, B and either shuffle result.
	check("retirement has a waiting song to release",false,_music._waiting_track.is_empty())

func _fallback(opening: Dictionary) -> void:
	check("actual unusable MIDI bank invokes declared recorded fallback",[Wav,"wrong_type",2],[opening.track,opening.issue.get("kind"),opening.attempt])
	await _wait_for_track(opening.id)
	var next: Dictionary = _music.projection()
	check("fallback boundary does not retry the failing MIDI",true,next.track == Wav and next.attempt == 3 and next.id != opening.id)
	check("optional playback failure leaves ordinary gameplay ready",true,core.gates.simulation())
	_music._bind_context(core.snapshot().session,OtherSite)
	_music._refresh()
	await frames(12)
	var silent: Dictionary = _music.projection()
	check("ineligible recording retires when no fallback is available",true,silent.id.is_empty() and silent.issue.get("kind") == "wrong_type" and _playback.projection().is_empty())
	await frames(8)
	check("diagnosed silence leaves gameplay ready without retries",[true,silent.attempt],[core.snapshot().ready,_music.projection().attempt])

func _fresh_replacement(previous: Dictionary) -> void:
	if not start_scenario(): return
	await wait_entry()
	await _wait_for_track()
	var current: Dictionary = _music.projection()
	check("new scenario owns a fresh scoped playback in the same process",true,
		current.track == Wav and current.session != previous.session and current.id != previous.id and _playback.is_active(current.id))
	await return_title()
	var settled: Dictionary = await _playback.settle()
	check("second scope cleanup releases all music",true,settled.ok and _playback.projection().is_empty())

func _wait_for_track(previous := "") -> void:
	for i in 360:
		var id: String = _music.projection().id
		if not id.is_empty() and id != previous and _playback.is_active(id): return
		await host.get_tree().process_frame

func _install_mod() -> void:
	var root: String = host.controller.mods.root.path_join("Mods/DungeonMusic")
	var package := manifest(Mod)
	package.capabilities = ["data.media-v1","data."+Policy.VERSION]
	package.content = ["exports.json","targets.json","playlists.json","sites.json"]
	write(root.path_join("mod.json"),JSON.stringify(package))
	var file := "broken.wav" if stage == "invalid" else "recorded.wav"
	for row in [[file,"res://content/media/native/clicks.wav.bytes"],["theme.ogg","res://content/media/verification/tone.ogg.bytes"],["score.mid","res://content/media/native/sequence.mid.bytes"]]:
		var bytes := FileAccess.get_file_as_bytes(row[1]) if row[0] != "broken.wav" else "invalid wave".to_ascii_buffer()
		if row[0] == "recorded.wav":
			# Same 48 kHz mono PCM fixture, trimmed to two seconds so a real
			# natural boundary is short while the crossfade has time to overlap.
			bytes.resize(44 + 2*48000*2)
			bytes.encode_u32(4,bytes.size()-8)
			bytes.encode_u32(40,bytes.size()-44)
		var output := FileAccess.open(root.path_join(row[0]),FileAccess.WRITE)
		output.store_buffer(bytes); output.close()
	write(root.path_join("exports.json"),JSON.stringify(Media.envelope("exports","add",[
		Media.export_entry("recorded",file,"pcm-wav-v1","audio"),
		Media.export_entry("ogg","theme.ogg","vorbis-v1","audio"),
		Media.export_entry("midi","score.mid","midi-v1","midi")])))
	write(root.path_join("targets.json"),JSON.stringify(Media.envelope("targets","add",[
		Media.target(Wav,Mod,"recorded","audio"),Media.target(Ogg,Mod,"ogg","audio"),Media.target(Midi,Mod,"midi","midi")])))
	write(root.path_join("playlists.json"),JSON.stringify({"domain":Policy.DOMAIN,"path":Policy.PLAYLISTS,"operation":"add","entries":[
		{"id":"site-theme","value":{"schema":Policy.VERSION,"kind":"playlist","tracks":[Midi],"selection":"fixed","switch_at":"prompt","blend_seconds":0.32,"fallback":null,"provenance":{"source":"fixture"}}},
		{"id":"deferred-theme","value":{"schema":Policy.VERSION,"kind":"playlist","tracks":[Midi],"selection":"fixed","switch_at":"boundary","blend_seconds":0.12,"fallback":null,"provenance":{"source":"fixture"}}}]}))
	write(root.path_join("sites.json"),JSON.stringify({"domain":Policy.DOMAIN,"path":Policy.SITES,"operation":"add","entries":[
		{"id":"rain-site","value":{"schema":Policy.VERSION,"kind":"site","location":OtherSite,"setting":"rain","playlist":"site-theme","seed":null,"provenance":{"source":"fixture"}}},
		{"id":"theme-site","value":{"schema":Policy.VERSION,"kind":"site","location":OtherSite,"playlist":"site-theme","seed":null,"provenance":{"source":"fixture"}}},
		{"id":"deferred-site","value":{"schema":Policy.VERSION,"kind":"site","location":DeferredSite,"playlist":"deferred-theme","seed":null,"provenance":{"source":"fixture"}}}]}))
	var patch := {"tracks":[Midi] if stage == "fallback" else [Wav,Ogg],"selection":"fixed" if stage == "fallback" else "shuffle",
		"blend_seconds":0.12,"fallback":Wav if stage == "fallback" else null}
	if stage=="timing":
		patch.tracks = [Midi]
		patch.selection = "random"
		patch.blend_seconds = 0.0
	if stage in ["mod","timing"]:
		write(host.controller.mods.root.path_join("Overrides/cloudy.json"),JSON.stringify(
			{"domain":Policy.DOMAIN,"path":Policy.ENVIRONMENTS,"operation":"patch","entries":[{"id":"cloudy","value":{"tracks":[Wav],"selection":"fixed"}}]}))
	write(host.controller.mods.root.path_join("Overrides/music.json"),JSON.stringify(
		{"domain":Policy.DOMAIN,"path":Policy.PLAYLISTS,"operation":"patch","entries":[{"id":"dungeon","value":patch}]}))
	host.controller.mods.rescan()
	host.controller.mods.edit(Mod,"toggle")
