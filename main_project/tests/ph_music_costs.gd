extends RefCounted
## Rendered only. Each sample window has a fixed draw or call limit.
const Bank = preload("res://scripts/av/media_preferences.gd")
const Native = preload("res://scripts/data/native_media.gd")
const BUS := "PH music measurements"
var t: RefCounted
var playback: Node
var tree: SceneTree
var capture: AudioEffectCapture
var ready_us := 0
var calls := 0
var submitted := 0
var pump_us := 0
var worst_pump_us := 0
var memory := {}

static func check_buffer(suite: RefCounted) -> void:
	var bank := Native.default_bank()
	var score := Native.midi(FileAccess.get_file_as_bytes("res://content/media/native/sequence.mid.bytes"))
	suite.check("known MIDI and bank",true,bank.ok and score.ok)
	if not suite.result().ok: return
	var raw := Native.adapter()
	var stereo := Native.adapter()
	suite.check("independent matching synths",true,raw.invoke("midi",score.bytes,bank.bytes,1).ok and stereo.invoke("midi",score.bytes,bank.bytes,1).ok)
	if not suite.result().ok: return
	suite.check("empty render rejected",false,stereo.invoke("render_frames",0).ok)
	var nonzero := false
	for count in [1,513,1024,48000]:
		var original: Dictionary = raw.invoke("render",count)
		var mixed: Dictionary = stereo.invoke("render_frames",count)
		suite.check("stereo render "+str(count),true,original.ok and mixed.ok)
		if not suite.result().ok:
			suite.observations.failure = mixed.get("reason")
			return
		var frames: PackedVector2Array = mixed.frames
		suite.check("exact PCM, timeline and events "+str(count),true,frames.size() == count and frames.to_byte_array() == original.pcm and mixed.sample_cursor == original.sample_cursor and mixed.note_events == original.note_events and mixed.ended == original.ended)
		for frame: Vector2 in frames:
			if frame.length_squared() > 0:
				nonzero = true
				break
	suite.check("nonzero PCM witness",true,nonzero)
	# Interleave the former conversion and the mixer path on identical synths.
	# Keep the comparison outside gameplay, where a different draw can change
	# both the number and size of audio blocks.
	var old_us := 0
	var new_us := 0
	var equal := true
	for i in 240:
		var start := Time.get_ticks_usec()
		var original: Dictionary = raw.invoke("render",800)
		var samples: PackedFloat32Array = original.pcm.to_float32_array()
		var frames := PackedVector2Array()
		frames.resize(800)
		for index in 800: frames[index] = Vector2(samples[index*2],samples[index*2+1])
		var converted := Time.get_ticks_usec()
		var mixed: Dictionary = stereo.invoke("render_frames",800)
		var direct: PackedVector2Array = mixed.frames
		var finish := Time.get_ticks_usec()
		old_us += converted-start
		new_us += finish-converted
		equal = equal and direct == frames
	suite.check("interleaved feeds match",true,equal)
	suite.observations.transfer = {"calls_each":240,"frames_each":192000,"old_us":old_us,"direct_us":new_us}
	raw.invoke("close")
	stereo.invoke("close")
	suite.check("closed synth rejects feed",false,stereo.invoke("render_frames",1).ok)

func run(suite: RefCounted) -> void:
	t = suite
	playback = t._playback
	tree = t.host.get_tree()
	var bus := AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(bus,BUS)
	capture = AudioEffectCapture.new()
	capture.buffer_length = 1.0
	AudioServer.add_bus_effect(bus,capture)
	playback.child_entered_tree.connect(_route)
	t.core.state_changed.connect(_ready_stamp)
	t.observations.mix_rate = AudioServer.get_mix_rate()
	t.check("48 kHz mixer",48000,int(AudioServer.get_mix_rate()))
	if t.result().ok:
		match t.stage:
			"entry": await _entries()
			"voices": await _voices()
			"replacement": await _replacement()
	t.observations.backend_cost = playback.measurements.duplicate(true)
	playback.pump_sample = Callable()
	t.core.state_changed.disconnect(_ready_stamp)
	playback.child_entered_tree.disconnect(_route)
	AudioServer.remove_bus(bus)
	t = null

func _route(child: Node) -> void:
	if child is AudioStreamPlayer: child.bus = BUS

func _ready_stamp(previous: Dictionary, current: Dictionary, _reason: String) -> void:
	if not previous.ready and current.ready and ready_us == 0:
		ready_us = Time.get_ticks_usec()
		capture.clear_buffer()

func _enter() -> bool:
	ready_us = 0
	for field in ["peak_worker_microseconds","peak_prepare_microseconds","peak_request_microseconds"]:
		playback.measurements[field] = 0
	capture.clear_buffer()
	if not t.select_control("Start M2 Encounter"): return false
	await t.wait_entry()
	if t.shell._focus_hold != 0: t.shell.focus_changed(true)
	t.check("Explore publishes ready PH",true,ready_us > 0 and t.core.snapshot().ready)
	if not t.result().ok: return false
	for frame in 60:
		if playback.preparing_music(): break
		await tree.process_frame
	t.check("MIDI in flight before admission",true,playback.preparing_music() and playback.projection().is_empty())
	return t.result().ok

func _drain() -> PackedVector2Array:
	var n := capture.get_frames_available()
	return capture.get_buffer(n) if n > 0 else PackedVector2Array()

func _intervals(samples: Array) -> Dictionary:
	samples.sort()
	return {"draws":samples.size(),"median_us":samples[samples.size()/2],"max_us":samples.back(),
		"over_33ms":samples.filter(func(us): return us > 33000).size()}

func _entries() -> void:
	for label in ["first","repeat","cancel"]:
		var row := {"bank_cached":not t._preferences._default.is_empty()}
		t.observations[label] = row
		t.check(label+" bank state",label != "first",row.bank_cached)
		if not t.result().ok or not await _enter(): return
		if label == "cancel":
			var start := Time.get_ticks_usec()
			t._music.retire(t.core.snapshot().session)
			row.cancel_us = Time.get_ticks_usec()-start
			var released: Dictionary = await playback.settle()
			row.cancel_to_release_us = Time.get_ticks_usec()-start
			t.check("obsolete worker never admitted",true,released.ok and playback.measurements.discarded_preparations == 1 and playback.measurements.prepared == 2 and not playback.preparing_music())
		else:
			await _entry_window(row)
		var leaving := Time.get_ticks_usec()
		await t.return_title()
		var settled: Dictionary = await playback.settle()
		row.title_release_us = Time.get_ticks_usec()-leaving
		await tree.process_frame
		t.check(label+" settled title",true,settled.ok and playback.projection().is_empty() and not playback.is_processing())
		if not t.result().ok: return

	# After the cold/repeat course, isolate conversion and detached metadata
	# for the actual selected input. Never include this in entry latency.
	var source: Dictionary = playback.media.resolve_music("song.dungeon")
	var converter := preload("res://scripts/data/classic_hmi.gd").new()
	var timings := []
	for i in 3:
		var start := Time.get_ticks_usec()
		var decoded: Dictionary = converter.decode(source.classic_sequence)
		var converted := Time.get_ticks_usec()
		var value: Dictionary = decoded.value.projection()
		var copied := Time.get_ticks_usec()
		var checked := Native.midi(value.smf)
		var validated := Time.get_ticks_usec()
		var narrow := converter.playback_input(source.classic_sequence)
		var selected := Time.get_ticks_usec()
		timings.append({"convert_us":converted-start,"copy_us":copied-converted,"midi_us":validated-copied,
			"playback_us":selected-validated,"events":value.events.size(),"bytes":value.smf.size(),"sha256":Native.digest(value.smf)})
		t.check("checked entry score",true,checked.ok and narrow.ok and narrow.smf == value.smf)
	t.observations.conversion = timings

func _entry_window(row: Dictionary) -> void:
	var before: Vector3 = t.shell.placement.snapshot().position
	var intervals := []
	var last := 0
	var samples := 0
	row.key_us = Time.get_ticks_usec()-ready_us
	t.key(KEY_W,true)
	for draw in 300:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		if last: intervals.append(now-last)
		else: row.first_draw_us = now-ready_us
		last = now
		if not row.has("movement_us") and t.shell.placement.snapshot().position.distance_to(before) > 0.001:
			row.movement_us = now-ready_us
			row.moved_during_worker = playback.preparing_music() and playback._worker != null and playback._worker.is_alive()
			t.key(KEY_W,false)
		if not row.has("admitted_us") and not playback._instances.is_empty():
			row.admitted_us = now-ready_us
		var frames := _drain()
		samples += frames.size()
		if not row.has("first_mix_us"):
			for frame: Vector2 in frames:
				if frame.length_squared() > 0:
					row.first_mix_us = now-ready_us
					break
		if row.has("first_mix_us") and now-ready_us > row.first_mix_us+250000: break
	if not row.has("movement_us"): t.key(KEY_W,false)
	row.mix_frames = samples
	row.intervals = _intervals(intervals)
	row.request_us = playback.measurements.peak_request_microseconds
	row.worker_us = playback.measurements.peak_worker_microseconds
	row.admission_us = playback.measurements.peak_prepare_microseconds
	t.check("movement handled while worker runs",true,row.get("moved_during_worker",false))
	t.check("isolated score reaches mixer",true,row.has("first_mix_us") and row.has("admitted_us") and t._music.projection().track == "song.dungeon" and samples > 0)
	t.check("stock entry feeds without skips",0,playback.measurements.underruns)

func _memory(label: String) -> void:
	var sample: Dictionary = Native.adapter().invoke("memory")
	memory[label] = sample.get("private_bytes",0)
	t.check(label+" process private bytes available",true,sample.ok and memory[label] > 0)

func _sample(elapsed_us: int, frames: int) -> void:
	calls += 1
	pump_us += elapsed_us
	worst_pump_us = maxi(worst_pump_us,elapsed_us)
	submitted += frames

func _window(label: String, voices: int, draws := 60) -> void:
	var at_admission: int = playback.measurements.underruns
	await t.frames(10)
	await RenderingServer.frame_post_draw
	var after_warmup: int = playback.measurements.underruns
	capture.clear_buffer()
	calls = 0
	submitted = 0
	pump_us = 0
	worst_pump_us = 0
	var intervals := []
	var last := Time.get_ticks_usec()
	var start := last
	var stable := true
	playback.pump_sample = _sample
	var energy := 0.0
	var frames := 0
	for draw in draws:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		intervals.append(now-last)
		last = now
		stable = stable and playback._instances.size() == voices
		for v: Dictionary in playback._instances.values():
			stable = stable and v.gain > 0 and v.bank.sha256 == Native.BANK_HASH and v.source.classic_id == "DUNGEON.HMI"
		var samples := _drain()
		frames += samples.size()
		for sample: Vector2 in samples: energy += sample.length_squared()
	playback.pump_sample = Callable()
	var active := voices > 0 and label != "paused"
	var row := {"calls":calls,"frames":submitted,"total_pump_us":pump_us,"max_pump_us":worst_pump_us,
		"elapsed_us":last-start,"output_frames":frames,"mean_square":energy/maxi(frames,1),
		"skips_at_start":at_admission,"skips_after_warmup":after_warmup,
		"skips":playback.measurements.underruns,"intervals":_intervals(intervals)}
	t.observations[label] = row
	t.check(label+" same audible score population",true,stable)
	t.check(label+" MIDI submissions",true,(calls > 0 and submitted > 0) if active else (calls == 0 and submitted == 0))
	t.check(label+" mixer window",true,frames > 0 and (energy > 0 if active and label != "mute" else energy == 0))
	t.check(label+" no skips",0,row.skips)

func _voices() -> void:
	var bank: Dictionary = t._preferences.capture()
	t.check("warm default bank",true,bank.ok and bank.identity.sha256 == Native.BANK_HASH)
	if not bank.ok: return
	t.observations.private_bytes = memory
	_memory("title_before")
	# Hold only music to get a zero-voice control in the same ready room.
	var hold: int = t.core.gates.acquire("mix-probe","",["music"])
	if not t.select_control("Start M2 Encounter"): return
	await t.wait_entry()
	if t.shell._focus_hold != 0: t.shell.focus_changed(true)
	await t.frames(12)
	t.check("fixed PH before music",true,t.core.snapshot().ready and not playback.preparing_music() and playback.projection().is_empty())
	if not t.result().ok: return
	_memory("room_before")
	t.core.gates.release(hold,"mix-probe")
	for index in 3:
		var previous: String = t._music.projection().id
		if index: t._switch(index)
		await t._wait_for_track(previous)
		var label := "voices_"+str(index+1)
		var current: Dictionary = t._music.projection()
		t.check(label+" admitted distinct MIDI",true,current.track == "probe.score-"+str(index) and playback._instances.size() == index+1)
		if not t.result().ok: return
		if index == 0: playback._advance_fade(5.0)
		_memory(label)
		await _window(label,index+1)
		if not t.result().ok: return
	t._preferences.select_music_mix(Bank.MUSIC_MUTE,true)
	await _window("mute",3,24)
	t._preferences.select_music_mix(Bank.MUSIC_MUTE,false)
	t.shell.pause()
	await _window("paused",3,24)
	t.shell.render()
	if not t.select_control("Resume"): return
	var start := Time.get_ticks_usec()
	t._music.retire(t.core.snapshot().session)
	t.observations.retire_us = Time.get_ticks_usec()-start
	var settled: Dictionary = await playback.settle()
	t.observations.release_us = Time.get_ticks_usec()-start
	t.check("released three MIDI voices",true,settled.ok and playback.measurements.retired == 3 and playback._instances.is_empty())
	await t.frames(12)
	_memory("room_after")
	await t.return_title()
	_memory("title_after")
	await _window("title",0,24)
	t.check("settled title does no playback work",false,playback.is_processing())

func _replacement() -> void:
	var media: RefCounted = playback.media
	var target := "song.dungeon"
	var bank: Dictionary = t._preferences.capture()
	var full: Dictionary = media.resolve(target,"midi")
	t.check("published large MIDI replacement",true,bank.ok and full.ok and full.resource.events.size() == 16385 and full.resource.bytes.size() == 65562)
	if not t.result().ok: return
	t.observations.score = {"sha256":full.provenance.sha256,"events":full.resource.events.size(),"bytes":full.resource.bytes.size()}
	for path in ["full","music"]:
		var samples := []
		var resolved: Dictionary
		for i in 9:
			var start := Time.get_ticks_usec()
			resolved = media.resolve(target,"midi") if path == "full" else media.resolve_music(target)
			var read := Time.get_ticks_usec()-start
			var events: int = resolved.resource.get("events",[]).size()
			var release := Time.get_ticks_usec()
			resolved = {}
			samples.append([read,Time.get_ticks_usec()-release,events])
		t.observations[path] = samples
	var copy: Dictionary = media.resolve_music(target)
	t.check("playback omits event dictionaries",false,copy.resource.has("events"))
	copy.resource.required_presets.clear()
	copy.resource.bytes[0] = 0
	copy.provenance.provider = "mutated"
	var original: Dictionary = media.resolve_music(target)
	t.check("detached playback bytes",true,original.resource.bytes == full.resource.bytes and Native.digest(original.resource.bytes) == full.provenance.sha256)
	t.check("detached preset requirements",full.resource.required_presets,original.resource.required_presets)
	t.check("same duration and source",true,original.resource.sample_frames == full.resource.sample_frames and original.provenance == full.provenance and original.request_key == full.request_key)
	if not t.result().ok: return
	var scope := {"operation":"music-probe","attempt":"large","session":""}
	var start := Time.get_ticks_usec()
	var requested: Dictionary = playback.request_music(target,scope,true)
	t.observations.dispatch_us = Time.get_ticks_usec()-start
	t.check("large score dispatched",true,requested.ok and requested.get("pending",false))
	if not t.result().ok: return
	for i in 180:
		if playback._worker == null: break
		await tree.process_frame
	var voice: Dictionary = playback.finish_music(scope)
	t.check("same captured bank admitted",true,voice.ok and voice.get("bank",{}) == bank.identity)
	if not t.result().ok: return
	playback.handoff(voice.id,0)
	var mix: Dictionary = await t._energy(capture)
	t.observations.mix = mix
	t.check("large replacement renders",true,mix.frames > 0 and mix.mean_square > 0 and playback.measurements.underruns == 0)
	playback.retire(voice.id)
	var settled: Dictionary = await playback.settle()
	t.check("replacement released",true,settled.ok and playback.projection().is_empty())
