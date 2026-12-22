extends Node3D
## Current playback only. Producers own delivery cursors; no audio outcome history.
const Clip = preload("res://scripts/av/audio_clip.gd")
const Data = preload("res://scripts/data/local_audio_policy.gd")
const MAX_VOICES := 16
var core: RefCounted
var providers: RefCounted
var listener: Camera3D
var scope := ""
var voices := {}
var diagnostics := {} # Active source failures only; removed with that source/scope.
var _profiles := {}
var _clips := {}
var _loops := {} # Only resolved pairs in the current locked content session.
var _serial := 0
var obstruction := Callable() # Optional read-only approved wall/door projection.
var submissions := 0
var omissions := 0
func bind(owner: RefCounted, source: RefCounted, camera: Camera3D) -> void:
	core = owner; providers = source; listener = camera
	core.retiring.connect(retire)
	core.gates.changed.connect(func(): advance(0))
func ensure_scope(session: String) -> bool:
	if session.is_empty(): return false
	if scope == session: return true
	retire(scope); scope = session
	return true
func profile(id: String) -> Dictionary:
	if not _profiles.has(id):
		var read: Dictionary = providers.definitions.query(Data.DOMAIN,"profiles",id)
		if not read.ok: return {}
		_profiles[id] = read.record.value
	return _profiles[id]
## Best effort only. One bounded set of successful decodes shares the
## ordinary session cache. No voice, diagnostics, priority or cue choice.
const MAX_PREPARED_CLIPS := 64
const MAX_PREPARED_SECONDS := 48.0
var _prepared_count := 0
var _prepared_seconds := 0.0
func prepare_combat_sounds(session: String, clips: Array) -> void:
	if session.is_empty() or session != core.snapshot().session or not ensure_scope(session): return
	var seen := {}
	for sound in clips:
		if _prepared_count >= MAX_PREPARED_CLIPS or seen.size() >= MAX_PREPARED_CLIPS: break
		if sound == null or (sound is int or sound is float) and sound < 0: continue
		var key := JSON.stringify(sound)
		if _clips.has(key) or seen.has(key): continue
		seen[key] = true
		var result := prepare_sound(sound)
		if not result.ok: continue
		var duration: float = result.stream.get_length()
		if duration <= 0 or _prepared_seconds+duration > MAX_PREPARED_SECONDS:
			_clips.erase(key)
			continue
		_prepared_seconds += duration
		_prepared_count += 1

func prepare_sound(sound: Variant) -> Dictionary:
	var key := JSON.stringify(sound)
	if _clips.has(key): return {"ok":true}
	var loaded := Clip.resolve(sound,providers.classic,providers.media)
	if loaded.ok: _clips[key] = loaded.stream
	return loaded
func play_background_loop(session: String, source: String, sound: Variant, profile_id: String, point: Vector3) -> Dictionary:
	return play(session,source,sound,profile_id,point,Callable(),true,1.0,false,-1,true)

func play_ambient(session: String, source: String, sound: Variant, profile_id: String, point: Vector3, gain: float) -> Dictionary:
	# Spare voice only. Once started a one-shot may finish in a menu.
	return play(session,source,sound,profile_id,point,Callable(),false,gain,false,-1,true,true)

func play_enemy(session: String, source: String, sound: Variant, profile_id: String, point: Vector3, priority := -1) -> Dictionary:
	return play(session,source,sound,profile_id,point,Callable(),false,1.0,false,priority,false,true,true)

func play(session: String, source: String, sound: Variant, profile_id: String, point := Vector3.ZERO, anchor := Callable(), ongoing := false, gain := 1.0, presentation_clock := false, priority_override := -1, background := false, finish_in_menu := false, enemy := false) -> Dictionary:
	if core == null or session != core.snapshot().session or not ensure_scope(session) or source.is_empty() or not point.is_finite() or not is_finite(gain) or gain < 0 or gain > 2: return {"ok":false,"kind":"stale-source"}
	if not Clip.valid_reference(sound) or priority_override < -1 or priority_override > 8: return {"ok":false,"kind":"invalid-audio-request"}
	if not ongoing and not presentation_clock and (not core.gates.simulation() or core.gates.intended_rate <= 0):
		omissions += 1; return {"ok":false,"kind":"paused-one-shot-omitted"}
	var p := profile(profile_id).duplicate(true)
	if p.is_empty(): return {"ok":false,"kind":"missing-audio-profile"}
	# Only the detached enemy voice changes. Player, ambience and NPC sensing
	# retain their own distance rules and the published profile stays intact.
	if enemy: p.far_metres *= core.timed_effects.career.hearing
	if priority_override >= 0: p.priority = priority_override
	if voices.has(source): return {"ok":true,"kind":"active-source","source":source}
	# Skip unavailable background slots before any first-use decode.
	if background and voices.size() >= MAX_VOICES:
		omissions += 1
		return {"ok":false,"kind":"audio-budget-omitted"}
	var key := JSON.stringify(sound)
	if not _clips.has(key):
		var loaded := prepare_sound(sound)
		if not loaded.ok: omissions += 1; return loaded
	if voices.size() >= MAX_VOICES:
		var victim := ""
		# Gameplay always wins. Reclaim the lowest priority background
		# first, then the oldest within that priority.
		for id: String in voices:
			var current: Dictionary = voices[id]
			if not current.background: continue
			if victim.is_empty() or current.profile.priority < voices[victim].profile.priority or (
					current.profile.priority == voices[victim].profile.priority and current.serial < voices[victim].serial):
				victim = id
		if victim.is_empty():
			for id: String in voices:
				if voices[id].profile.priority < p.priority and (victim.is_empty() or voices[id].serial < voices[victim].serial): victim = id
		if victim.is_empty(): omissions += 1; return {"ok":false,"kind":"audio-budget-omitted"}
		stop_source(victim)
	var node: Node = AudioStreamPlayer3D.new() if p.routing == "world" else AudioStreamPlayer.new()
	# Loop flags belong to this instance, never the shared decoded stream.
	var stream: AudioStream = _clips[key]
	if background and ongoing and p.has("loop_repair"):
		var pair := JSON.stringify([profile_id,key])
		if not _loops.has(pair): _loops[pair] = Clip.repaired_loop(stream,p.loop_repair)
		stream = _loops[pair]
	node.stream = stream.duplicate(true)
	if ongoing:
		if node.stream is AudioStreamWAV:
			# Godot 4.7.2 can decode the endpoint itself before wrapping.
			# A frame count points past PCM and produces a periodic click.
			var last := roundi(node.stream.get_length()*node.stream.mix_rate)-1
			if last <= node.stream.loop_begin:
				node.free()
				return {"ok":false,"kind":"invalid-loop-range"}
			node.stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			node.stream.loop_end = last
		elif node.stream is AudioStreamOggVorbis: node.stream.loop = true
		else: node.free(); return {"ok":false,"kind":"unsupported-loop"}
	add_child(node)
	if node is AudioStreamPlayer3D:
		node.global_position = point; node.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
		node.max_db = linear_to_db(4.0) # Full validated cue/source gain range, without the engine default clamp.
		node.max_distance = 0; node.area_mask = 0; node.attenuation_filter_cutoff_hz = 20500; node.attenuation_filter_db = 0
	_serial += 1
	var filter: AudioEffectLowPassFilter
	var filter_bus := ""
	if node is AudioStreamPlayer3D:
		filter_bus = "LocalAV"+str(get_instance_id())+"_"+str(_serial)
		AudioServer.add_bus()
		var index := AudioServer.bus_count-1
		AudioServer.set_bus_name(index,filter_bus); AudioServer.set_bus_send(index,"Master")
		filter = AudioEffectLowPassFilter.new(); filter.cutoff_hz = 20500; filter.resonance = 0.5; filter.db = AudioEffectFilter.FILTER_24DB
		AudioServer.add_bus_effect(index,filter); AudioServer.set_bus_effect_enabled(index,0,false)
		node.bus = filter_bus
	voices[source] = {"node":node,"started":false,"finished":false,"profile":p,"filter":filter,"filter_bus":filter_bus,"filter_enabled":false,"anchor":anchor,"ongoing":ongoing,"background":background,"menu_playback":background or finish_in_menu,"elapsed":0.0,"gain":gain,"obstruction":0.0,"point":point,"serial":_serial,"presentation_clock":presentation_clock,"sample_at":0,"obstruction_target":0.0,"distance_gain":1.0,"effective_gain":0.0}
	node.finished.connect(func():
		if voices.has(source) and voices[source].node == node: voices[source].finished = true)
	_update(source,0.0)
	if not voices.has(source): return {"ok":false,"kind":"retired-source"}
	submissions += 1
	return {"ok":true,"kind":"submitted" if voices[source].started else "admitted-paused","source":source}
static func falloff(distance: float, p: Dictionary) -> float:
	if p.get("rolloff") == "inverse":
		return pow(float(p.near_metres)/clampf(distance,p.near_metres,p.far_metres),float(p.exponent))
	return pow(clampf(1.0-(distance-float(p.near_metres))/(float(p.far_metres)-float(p.near_metres)),0,1),float(p.exponent))
func _update(id: String, delta: float) -> void:
	var v: Dictionary = voices[id]; var p: Dictionary = v.profile; var node: Node = v.node
	var eligible: bool = v.presentation_clock or (core.gates.simulation() and core.gates.intended_rate > 0)
	# No new admission or restart on paused frames. Producers still run on
	# simulation time. Admitted beds, enemy and ambient cues keep their cursor.
	if not eligible and v.started and v.menu_playback:
		eligible = core.gates.menu_pause_only() and not core.busy()
	if eligible: v.elapsed += delta
	if v.anchor.is_valid():
		var a: Variant = v.anchor.call()
		if not voices.has(id) or not is_instance_valid(node): return
		if not a is Dictionary or a.get("session") != scope or a.get("source") != id or not a.get("position") is Vector3 or not a.position.is_finite(): stop_source(id); return
		v.point = a.position
	if node is AudioStreamPlayer3D:
		node.global_position = v.point
		if not is_instance_valid(listener): stop_source(id); return
		v.distance_gain = falloff(listener.global_position.distance_to(v.point),p)
		var target := 0.0
		if providers.local_audio_preferences.value("audio/world_muffling") and p.muffling:
			if Time.get_ticks_msec() >= v.sample_at:
				v.sample_at = Time.get_ticks_msec()+100 # At most 10 optional queries/source/second.
				var observed: Variant = obstruction.call(scope,listener.global_position,v.point) if obstruction.is_valid() else {}
				if not voices.has(id) or not is_instance_valid(node): return
				if observed is Dictionary and observed.get("supported") == true and observed.get("blocked") is bool:
					v.obstruction_target = 1.0 if observed.blocked else 0.0; diagnostics.erase(id)
				else:
					v.obstruction_target = 0.0
					diagnostics[id] = {"kind":"obstruction-unsupported","cause":observed.get("kind","unavailable") if observed is Dictionary else "invalid-result","fallback":"distance-only","source":id}
			target = v.obstruction_target
		else: diagnostics.erase(id)
		# Off/unsupported restores distance-only immediately; supported transitions ease.
		if not providers.local_audio_preferences.value("audio/world_muffling") or diagnostics.has(id): v.obstruction = 0.0
		else: v.obstruction = lerpf(v.obstruction,target,1.0-exp(-delta/float(p.response_seconds)))
		v.filter.cutoff_hz = lerpf(20500,float(p.cutoff_hz),v.obstruction)
		var enabled: bool = v.obstruction > 0.0001
		if v.filter_enabled != enabled:
			AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index(v.filter_bus),0,enabled); v.filter_enabled = enabled
	var prefs: RefCounted = providers.local_audio_preferences
	v.effective_gain = float(p.gain)*v.gain*float(prefs.value("audio/effects_percent"))/100.0*v.distance_gain*lerpf(1.0,float(p.obstructed_gain),v.obstruction)
	if prefs.value("audio/mute"): v.effective_gain = 0.0
	node.volume_linear = v.effective_gain
	if eligible and not v.started:
		node.play(); v.started = true
	if v.started: node.stream_paused = not eligible
func advance(delta: float) -> void:
	if not is_finite(delta) or delta < 0: return
	for id: String in voices.keys():
		_update(id,delta)
		if not voices.has(id): continue
		var v: Dictionary = voices[id]
		if v.finished or (not v.ongoing and (v.elapsed >= float(v.profile.max_seconds) or (v.started and not v.node.playing and not v.node.stream_paused))): stop_source(id)
func _process(delta: float) -> void: advance(delta)
func set_gain(id: String, gain: float) -> bool:
	if not voices.has(id) or not is_finite(gain) or gain < 0 or gain > 2: return false
	voices[id].gain = gain; _update(id,0); return true
func stop_source(id: String) -> void:
	if voices.has(id):
		var v: Dictionary = voices[id]
		v.node.stop(); v.node.free()
		if not v.filter_bus.is_empty():
			var index := AudioServer.get_bus_index(v.filter_bus)
			if index > 0: AudioServer.remove_bus(index)
		voices.erase(id)
	diagnostics.erase(id)
func leave_geometry(session: String) -> void:
	if scope != session: return
	for id: String in voices.keys(): stop_source(id)

func retire(session: String) -> void:
	if scope != session: return
	for id: String in voices.keys(): stop_source(id)
	diagnostics.clear(); _clips.clear(); _loops.clear(); _profiles.clear(); scope = ""
	_prepared_count = 0; _prepared_seconds = 0.0
