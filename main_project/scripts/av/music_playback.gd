extends Node
## Backend realization only. Requesters retain track choice and continuation.
signal boundary(result: Dictionary)
signal preparation_changed
const Native = preload("res://scripts/data/native_media.gd")
const Instances = preload("res://scripts/av/replacement_instances.gd")
const Hmi = preload("res://scripts/data/classic_hmi.gd")
const BUFFER_SECONDS := 0.75
var media: RefCounted
var core: RefCounted
var preferences: RefCounted
var _instances: Dictionary = {}
var _serial := 0
var _fade: Dictionary = {}
var _retired: Array = []
var _closing := false
var _music_gain := 1.0
var _preparation: Dictionary = {}
var _worker: Thread
var pump_sample: Callable # Opt-in fixture observer for steady MIDI feeds only.
var measurements := {"prepared":0,"retired":0,"peak_instances":0,"underruns":0,"peak_prepare_microseconds":0,
	"peak_worker_microseconds":0,"peak_request_microseconds":0,"discarded_preparations":0,
	"requested_buffer_seconds":BUFFER_SECONDS,"peak_buffer_frames":0,"peak_buffer_seconds":0.0}

func _ready() -> void:
	set_process(not _instances.is_empty() or not _retired.is_empty())

## One bounded background MIDI candidate. The requester takes the result only
## after its latest committed context and gates allow it.
func request_music(target: String, scope: Dictionary, loop_midi := false) -> Dictionary:
	if media == null: return Native.failure("invalid_request","Committed music target required.")
	var checked := _check_scope(scope)
	if not checked.ok: return checked
	var began := Time.get_ticks_usec()
	var resolved: Dictionary = media.resolve_music(target)
	if not resolved.ok: return resolved
	if resolved.type == "audio": return admit(resolved,"audio",scope)
	if preparing_music(): return Native.failure("busy","A music preparation is still outstanding.")
	var captured: Dictionary = preferences.capture(-1,false) if preferences != null else {"ok":true,"load_default":true}
	if not captured.ok: return captured
	_worker = Thread.new()
	var started := _worker.start(_prepare_midi.bind(resolved,captured,loop_midi))
	if started != OK:
		_worker = null
		return Native.failure("preparation_failed","Music preparation worker could not start.")
	_preparation = {"scope":scope.duplicate(true),"loop":loop_midi,"cancelled":false}
	measurements.peak_request_microseconds = maxi(measurements.peak_request_microseconds,Time.get_ticks_usec()-began)
	set_process(true)
	return {"ok":true,"pending":true}

func preparing_music() -> bool:
	return not _preparation.is_empty()

func finish_music(scope: Dictionary) -> Dictionary:
	if _preparation.get("scope") != scope or _preparation.cancelled: return Native.failure("stale","Music preparation no longer belongs to the requester.")
	if _worker != null: return {"ok":true,"pending":true}
	var job := _preparation
	_preparation = {}
	var checked := _check_scope(scope)
	if not checked.ok: return checked
	if not job.result.ok: return job.result
	return _start_midi(job.result,scope,job.loop,Time.get_ticks_usec())

func cancel_music(scope: Dictionary) -> void:
	if _preparation.get("scope") != scope or _preparation.cancelled: return
	measurements.discarded_preparations += 1
	_preparation.cancelled = true
	if _worker == null: _preparation.clear()

func _collect_preparation(wait := false) -> void:
	if _worker == null or (not wait and _worker.is_alive()): return
	var prepared: Dictionary = _worker.wait_to_finish()
	_worker = null
	measurements.peak_worker_microseconds = maxi(measurements.peak_worker_microseconds,prepared.get("worker_microseconds",0))
	if preferences != null and prepared.has("default_bank"): preferences.remember_default(prepared.default_bank)
	prepared.erase("default_bank")
	if _preparation.cancelled: _preparation.clear()
	else: _preparation.result = prepared
	preparation_changed.emit()

func request(target: String, type: String, scope: Dictionary, loop := false) -> Dictionary:
	if media == null or type not in ["audio","midi"]: return Native.failure("invalid_request","Explicit committed audio/MIDI target required.")
	var resolved: Dictionary = media.resolve(target,type)
	if not resolved.ok: return resolved
	return admit(resolved,type,scope,loop)

func admit(resolved: Dictionary, type: String, scope: Dictionary, loop := false) -> Dictionary:
	var checked := _check_scope(scope)
	if not checked.ok: return checked
	if not resolved.get("ok",false): return Native.failure("invalid_request","Checked music media required.")
	var began := Time.get_ticks_usec()
	if type == "audio":
		var audio := Instances.audio(resolved,loop)
		if not audio.ok: return audio
		var prepared := {"source":resolved.get("provenance",{})}
		return _start_player(audio.player,"audio",prepared,scope,loop,began)
	if type != "midi": return Native.failure("wrong_type","Audio/MIDI playback type required.")
	var captured: Dictionary = preferences.capture() if preferences != null else Native.default_bank()
	var prepared := _prepare_midi(resolved,captured,loop)
	return _start_midi(prepared,scope,loop,began) if prepared.ok else prepared

func _check_scope(scope: Dictionary) -> Dictionary:
	if _closing: return Native.failure("closing","Music playback is shutting down.")
	if scope.get("attempt","").is_empty() or scope.get("operation","").is_empty() or not scope.get("session",null) is String: return Native.failure("invalid_request","Playback requires original attempt/session/operation identity.")
	if not scope.session.is_empty() and (core==null or core.snapshot().session!=scope.session): return Native.failure("stale","Original music session has retired.")
	return {"ok":true}

## No active scene or settings owner access on the worker. Checked input bytes
## and the isolated native instance cross back after the worker is joined.
static func _prepare_midi(resolved: Dictionary, captured: Dictionary, loop: bool) -> Dictionary:
	var began := Time.get_ticks_usec()
	var result := _decode_midi(resolved,captured,loop)
	result.worker_microseconds = Time.get_ticks_usec()-began
	return result

static func _decode_midi(resolved: Dictionary, captured: Dictionary, loop: bool) -> Dictionary:
	if not captured.ok: return captured
	var resource: Dictionary = resolved.get("resource",{})
	var source: Dictionary = resolved.get("provenance",{})
	if resource.is_empty():
		var classic: Dictionary
		if resolved.has("classic_sequence"):
			classic = Hmi.new().playback_input(resolved.classic_sequence)
			if not classic.ok: return classic
		else:
			var value: Variant = resolved.get("value")
			if not value is RefCounted: return Native.failure("wrong_type","Classic MIDI sequence required.")
			classic = value.projection()
			if classic.get("domain") != "sequence": return Native.failure("wrong_type","Classic MIDI sequence required.")
		resource = Native.midi(classic.smf)
		if not resource.ok: return resource
		source = classic.provenance
	if loop and int(resource.get("sample_frames",0)) <= 0:
		return Native.failure("unsupported","Looping requires a positive whole-score sample duration.")
	var default_bank := {}
	var bank := captured
	if captured.get("load_default",false):
		default_bank = Native.default_bank()
		if not default_bank.ok: return default_bank
		bank = default_bank
	var presets := str(bank.get("presets","")).split(",",false)
	for required: String in resource.get("required_presets",[]):
		if not presets.has(required):
			return Native.failure("unsupported_bank","Captured bank lacks requested GS preset "+required+"; no implicit instrument substitution.")
	var native := Native.adapter()
	if native == null: return Native.failure("backend_unavailable","MIDI extension unavailable.")
	var prepared: Dictionary = native.invoke("midi",resource.bytes,bank.bytes,1 if loop else 0)
	if not prepared.ok: return prepared
	return {"ok":true,"native":native,"source":source,"bank":bank.identity,"default_bank":default_bank,
		"sample_frames":resource.get("sample_frames",0),"preference_issue":captured.get("preference_issue","")}

func _start_midi(prepared: Dictionary, scope: Dictionary, loop: bool, began: int) -> Dictionary:
	var player := AudioStreamPlayer.new()
	var generator := AudioStreamGenerator.new()
	generator.mix_rate = 48000
	# The previous 16,383-frame capacity ran dry during exterior streaming.
	generator.buffer_length = BUFFER_SECONDS
	player.stream = generator
	return _start_player(player,"midi",prepared,scope,loop,began)

func _start_player(player: AudioStreamPlayer, type: String, prepared: Dictionary, scope: Dictionary, loop: bool, began: int) -> Dictionary:
	_serial += 1
	var id := "music-%d" % _serial
	var instance := {"id":id,"scope":scope.duplicate(true),"player":player,"native":prepared.get("native"),"type":type,
		"bank":prepared.get("bank",{}).duplicate(true),"source":prepared.source.duplicate(true),"gain":0.0,"paused":false,
		"ended":false,"submitted":0,"loop":loop,"duration_frames":prepared.get("sample_frames",0),"boundaries":0}
	_instances[id] = instance
	add_child(player)
	player.volume_linear = 0.0
	player.finished.connect(func(): _natural_end(id))
	player.play()
	if type == "midi": player.stream_paused = true
	var engine_playback := player.get_stream_playback()
	instance.playback = weakref(engine_playback) if engine_playback != null else null
	if engine_playback == null:
		retire(id,"Failed","Engine did not create an audio playback instance.")
		return Native.failure("playback_failed","Engine did not create an audio playback instance.")
	if type == "midi":
		instance.wraps = []
		instance.tracking = false
		instance.capacity = engine_playback.get_frames_available()
		measurements.peak_buffer_frames = maxi(measurements.peak_buffer_frames,instance.capacity)
		measurements.peak_buffer_seconds = maxf(measurements.peak_buffer_seconds,float(instance.capacity)/48000)
		_pump(instance)
		if not _instances.has(id):
			return Native.failure("playback_failed",instance.get("failure","MIDI ended during preparation."))
		player.stream_paused = false
	set_process(true)
	measurements.prepared += 1
	measurements.peak_prepare_microseconds = maxi(measurements.peak_prepare_microseconds,Time.get_ticks_usec()-began)
	measurements.peak_instances = maxi(measurements.peak_instances,_instances.size())
	return {"ok":true,"id":id,"scope":scope.duplicate(true),"bank":instance.bank.duplicate(true),
		"prepare_microseconds":Time.get_ticks_usec()-began,"preference_issue":prepared.get("preference_issue","")}

func handoff(incoming: String, seconds: float) -> Dictionary:
	if not _instances.has(incoming) or not is_finite(seconds) or seconds<0: return Native.failure("invalid_request","Prepared incoming playback and finite nonnegative fade required.")
	var scope: Dictionary = _instances[incoming].scope
	var channel: String = scope.get("channel","")
	var gains := {}
	for id: String in _instances:
		var other: Dictionary = _instances[id].scope
		if other.get("channel","") == channel and other.session == scope.session:
			gains[id] = _instances[id].gain
	_fade = {"incoming":incoming,"seconds":seconds,"elapsed":0.0,"from":gains}
	if seconds == 0: _advance_fade(0)
	return {"ok":true}

func gain(id: String, value: float) -> bool:
	if not _instances.has(id) or not is_finite(value) or value<0 or value>1: return false
	_instances[id].gain = value
	_apply_volume(_instances[id])
	return true

func _apply_volume(instance: Dictionary) -> void:
	instance.player.volume_linear = instance.gain*_music_gain

func set_music_gain(value: float) -> bool:
	if not is_finite(value) or value<0 or value>1: return false
	_music_gain = value
	for instance: Dictionary in _instances.values(): _apply_volume(instance)
	return true

func _advance_fade(delta: float) -> void:
	if _fade.is_empty(): return
	if _instances.has(_fade.incoming) and _instances[_fade.incoming].paused: return
	_fade.elapsed += delta
	var fraction := minf(1.0,_fade.elapsed/_fade.seconds) if _fade.seconds>0 else 1.0
	for id: String in _fade.from:
		if _instances.has(id): gain(id,lerpf(_fade.from[id],1.0 if id==_fade.incoming else 0.0,fraction))
	if fraction == 1:
		var keep: String = _fade.incoming
		var fading: Array = _fade.from.keys()
		_fade.clear()
		for id: String in fading:
			if id != keep: retire(id,"Replaced")

func _pump(instance: Dictionary) -> void:
	var playback: AudioStreamGeneratorPlayback = instance.player.get_stream_playback()
	if playback == null: return
	measurements.underruns = maxi(measurements.underruns,playback.get_skips())
	var available := playback.get_frames_available()
	# Cover the first terrain upload (over 400 ms on the stock exit).
	# Fill the rest over subsequent pumps to bound admission cost.
	if instance.submitted<instance.capacity:
		available = mini(available,32768 if instance.submitted==0 else 16384)
	while available>0 and not instance.ended:
		var count := mini(available,1024)
		var decoded: Dictionary = instance.native.invoke("render_frames",count)
		if not decoded.ok:
			instance.failure = decoded.reason
			retire(instance.id,"Failed",decoded.reason)
			return
		var frames: PackedVector2Array = decoded.frames
		if frames.size() != count or not playback.push_buffer(frames):
			instance.failure = "Audio generator rejected prepared frames."
			retire(instance.id,"Failed","Audio generator rejected prepared frames.")
			return
		instance.submitted += count
		# Queue only resets still ahead of the listener. Very short scores
		# can wrap several times per render and use the rational fallback.
		if instance.loop and instance.duration_frames>1024 and decoded.has("wrap"):
			instance.wraps.append(decoded.wrap)
			instance.tracking = true
		if not instance.loop: _finite_end(instance,decoded,count)
		available -= count
	if instance.ended: _drain_midi(instance,playback)
	if instance.loop and instance.duration_frames>0:
		var presented: int = maxi(0,instance.submitted-instance.capacity+playback.get_frames_available())
		while _instances.has(instance.id):
			var sample: int = (instance.boundaries+1)*instance.duration_frames
			if instance.tracking:
				if instance.wraps.is_empty(): break
				sample = instance.wraps.front()
			if presented<sample: break
			if instance.tracking: instance.wraps.pop_front()
			instance.boundaries += 1
			boundary.emit({"id":instance.id,"scope":instance.scope.duplicate(true),"kind":"LoopBoundary","sequence":instance.boundaries,"sample":sample})

## Use the existing generator lookahead, not one quiet block between FX
## reflections. Never advance past a scheduled rest or a releasing voice.
## The silence is already buffered, so drain to its start, not its end.
static func _finite_end(instance: Dictionary, decoded: Dictionary, count: int) -> void:
	if instance.submitted-count>=instance.duration_frames and decoded.get("released",false):
		instance.quiet = instance.get("quiet",0)+count
	else:
		instance.quiet = 0
	instance.ended = decoded.ended or instance.quiet>=instance.capacity
	if instance.ended: instance.source_end = instance.submitted-instance.quiet

func _drain_midi(instance: Dictionary, playback: AudioStreamGeneratorPlayback) -> void:
	var consumed: int = instance.submitted-instance.capacity+playback.get_frames_available()
	var presented := float(consumed)+(AudioServer.get_time_since_last_mix()-AudioServer.get_output_latency())*48000
	if presented>=instance.source_end:
		_natural_end(instance.id)
		return
	# Silence keeps the device clock moving after the final synthesized frame.
	# Stop at its presentation boundary rather than waiting for an empty mixer.
	var tail_end: int = instance.source_end+ceili(AudioServer.get_output_latency()*48000)+instance.capacity
	var count := mini(playback.get_frames_available(),tail_end-instance.submitted)
	if count>0:
		var silence := PackedVector2Array()
		silence.resize(count)
		if playback.push_buffer(silence): instance.submitted+=count

func _natural_end(id: String) -> void:
	if not _instances.has(id): return
	var instance: Dictionary = _instances[id]
	if instance.loop: return
	retire(id,"Finished")

func retire(id: String, kind := "Cancelled", reason := "") -> bool:
	if not _instances.has(id): return false
	var instance: Dictionary = _instances[id]
	_instances.erase(id)
	if _fade.get("incoming") == id and kind != "Finished": _fade.clear()
	var released: WeakRef = instance.get("playback")
	instance.player.stop()
	instance.player.stream = null
	instance.player.queue_free()
	if instance.native != null: instance.native.invoke("close")
	measurements.retired += 1
	_retired.append({"playback":released,"result":{"id":id,"scope":instance.scope.duplicate(true),"kind":kind,"reason":reason}})
	set_process(true)
	return true

func _flush_retired() -> void:
	for index in range(_retired.size()-1,-1,-1):
		var retired: Dictionary = _retired[index]
		if retired.playback != null and retired.playback.get_ref()!=null: continue
		_retired.remove_at(index)
		boundary.emit(retired.result)

func pending_retirements() -> int:
	return _retired.size()

func is_active(id: String) -> bool:
	return _instances.has(id)

func settle() -> Dictionary:
	var deadline := Time.get_ticks_msec()+2000
	while (not _retired.is_empty() or _preparation.get("cancelled",false)) and Time.get_ticks_msec()<deadline:
		_collect_preparation()
		_flush_retired()
		if not _retired.is_empty() or _preparation.get("cancelled",false): await get_tree().process_frame
	if _preparation.get("cancelled",false): return Native.failure("cleanup_pending","Cancelled MIDI preparation has not released its worker.")
	return {"ok":_retired.is_empty(),"reason":"" if _retired.is_empty() else "The engine audio mixer has not released retired playback."}

func shutdown() -> Dictionary:
	_closing = true
	if preparing_music(): cancel_music(_preparation.scope)
	_collect_preparation(true)
	_fade.clear()
	for id: String in _instances.keys(): retire(id)
	return await settle()

func retire_scope(session: String) -> void:
	if _preparation.get("scope",{}).get("session") == session: cancel_music(_preparation.scope)
	for id: String in _instances.keys():
		if _instances[id].scope.session == session: retire(id)

func pause(id: String, value: bool) -> bool:
	if not _instances.has(id): return false
	_instances[id].paused = value
	_instances[id].player.stream_paused = value
	return true

func projection() -> Dictionary:
	var out := {}
	for id: String in _instances:
		var item: Dictionary = _instances[id]
		out[id] = {"scope":item.scope.duplicate(true),"bank":item.bank.duplicate(true),"source":item.source.duplicate(true),"gain":item.gain,"paused":item.paused,"submitted":item.submitted}
	return out

func _process(delta: float) -> void:
	_collect_preparation()
	_flush_retired()
	_advance_fade(delta)
	for id: String in _instances.keys():
		if not _instances.has(id): continue
		var instance: Dictionary = _instances[id]
		if instance.type != "midi" or instance.paused: continue
		if pump_sample.is_valid():
			var before: int = instance.submitted
			var started := Time.get_ticks_usec()
			_pump(instance)
			pump_sample.call(Time.get_ticks_usec()-started,instance.submitted-before)
		else:
			_pump(instance)
	if _instances.is_empty() and _retired.is_empty() and _worker == null: set_process(false)

func _exit_tree() -> void:
	_closing = true
	if preparing_music(): cancel_music(_preparation.scope)
	_collect_preparation(true)
	_fade.clear()
	for id: String in _instances.keys(): retire(id)
