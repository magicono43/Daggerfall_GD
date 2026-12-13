extends "res://tests/ph_geometry_cases.gd"
## Real Explore PH activation, classic fixtures, view, gates and local mixer.
const AudioPolicy = preload("res://scripts/data/local_audio_policy.gd")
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
		if stage == "mod":
			await _mod_checks(voice)
		elif stage == "stock":
			await _stock_checks(voice)
		elif stage == "costs":
			if result().ok: Costs.measure(self,ticket)
		elif stage == "writer":
			core.saves.terminal.connect(_record_save_terminal)
			var identity := await save_named("PH fire audio opening")
			if not identity.is_empty(): write(sandbox.path_join("scenery-slot.json"),JSON.stringify(identity))
		else:
			check("cold native activation recreates the opening audibility",true,core.last_intent.mode == "load" and voice.effective_gain > 0)
	await return_title()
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
	if not await _cancel_return(voice): return
	if DisplayServer.get_name() != "headless":
		await _rendered_mix(voice)
	var before: Vector3 = _audio.listener.global_position
	key(KEY_W,true); await frames(15); key(KEY_W,false); await _wait_audio()
	check("ordinary MOVE changes listener position",true,before.distance_to(_audio.listener.global_position) > 0.05)
	check("opening loop survives ordinary movement",true,_audio.voices.has(OpeningFire) and _audio.voices[OpeningFire].serial == voice.serial)
	shell.pause(); shell.render(); await frames(2)
	check("stock Pause pauses the existing loop",true,voice.node.stream_paused)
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
	check("pause alone holds existing loop",true,voice.node.stream_paused and shell.ground.reason.is_empty())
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

func _budget() -> void:
	var scope: String = core.snapshot().session
	var foreground: Array[String] = []
	for i in _audio.MAX_VOICES:
		var id := "fixture-budget-"+str(i)
		var played: Dictionary = _audio.play(scope,id,420,"player-step",Vector3.ZERO,Callable(),true,0.0)
		if played.ok: foreground.append(id)
	check("foreground wins even at the same priority",_audio.MAX_VOICES,foreground.size())
	check("foreground steals the background loop",false,_audio.voices.has(OpeningFire))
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
	package.content = ["exports.json","scenery.json"]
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
	var unavailable := Vector3(21.075,8.275,-31.375)
	_scenery._sample(unavailable)
	check("unavailable optional classic clip is classified",true,_scenery.diagnostics.values().any(func(d: Dictionary): return d.kind == "record_not_found" and d.selector == "flat-210-17"))
	check("missing media does not fail layout or gameplay",true,core.snapshot().ready and core.gates.simulation())
	var omissions: int = _audio.omissions
	_scenery._sample(unavailable)
	check("missing immutable media is not decoded every sample",omissions,_audio.omissions)
