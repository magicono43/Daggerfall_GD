extends AudioStreamPlayer
## Committed movement delivery bridge. Local AV owns independent playback.
var scope := ""
var diagnostics: Array[String] = []
var submitted := 0
var omitted := 0
var gain := 1.0
var placement_serial := -1
var after_sequence := 0
var playback: Node3D
var _policy := {}
var _cooldown := 0.0
var _sources: Array[String] = []
func configure_response(response: Dictionary) -> void:
	gain = response.movement_audio_percent/100.0
	if is_instance_valid(playback):
		for id in _sources: playback.set_gain(id,gain)
func reset_delivery(session: String, serial := -1, sequence := 0) -> void:
	if session != scope: return
	placement_serial = serial; after_sequence = sequence; _cooldown = 0.0
	if is_instance_valid(playback):
		for id in _sources: playback.stop_source(id)
	_sources.clear()
func prepare(session: String, policy: Dictionary, _classic: RefCounted, serial := -1, sequence := 0) -> bool:
	retire(scope); scope = session; placement_serial = serial; after_sequence = sequence
	_policy = policy.duplicate(true)
	if is_instance_valid(playback) and playback.ensure_scope(session):
		var clips: Array = [policy.hard_clip,policy.damage_clip,policy.splash_clip]
		for values: Array in policy.surfaces.values(): clips.append_array(values)
		for sound in clips: playback.prepare_sound(sound)
	return preload("res://scripts/data/movement_feedback_policy.gd").reason(policy).is_empty()
func advance(delta: float, eligible: bool) -> void:
	if eligible and is_finite(delta) and delta > 0: _cooldown = maxf(0,_cooldown-delta)
	if is_instance_valid(playback): _sources = _sources.filter(func(id: String): return playback.voices.has(id))
func present(event: Dictionary) -> void:
	if scope.is_empty() or event.get("session") != scope or not event.get("id") is String or typeof(event.get("cue_sequence")) != TYPE_INT or event.cue_sequence <= after_sequence or typeof(event.get("placement_serial")) != TYPE_INT: return
	if placement_serial == -1: placement_serial = event.placement_serial
	if event.placement_serial != placement_serial: return
	after_sequence = event.cue_sequence
	if not is_instance_valid(playback) or (_cooldown > 0 and event.get("kind") == "step") or event.get("ordinal",-1) == -1: omitted += 1; return
	var id: String = "movement:"+str(event.cue_sequence)
	var point: Vector3 = playback.listener.global_position if is_instance_valid(playback.listener) else Vector3.ZERO
	var result: Dictionary = playback.play(scope,id,event.ordinal,_policy.get("audio",{}).get(event.kind,"player-step"),point,Callable(),false,gain)
	if result.ok: _sources.append(id); submitted += 1
	else:
		omitted += 1
		diagnostics.assign(["Optional movement audio: "+str(result.get("kind","unavailable"))])
	_cooldown = 0.1
func retire(session: String) -> void:
	if session != scope: return
	reset_delivery(session); diagnostics.clear(); _policy.clear(); scope = ""
