extends Node
## AV-010. One cosmetic schedule for the committed dungeon, independent of
## the calendar, NPC hearing, fixture loops and gameplay random streams.
const Policy = preload("res://scripts/data/local_audio_policy.gd")
const SOURCE := "dungeon-ambience:spot"

var _audio: Node3D
var _assembly: Node
var _requests: RefCounted
var _random := RandomNumberGenerator.new()
var _ticket := {}
var _scope := ""
var _program := {}
var _pool: Array[Dictionary] = []
var _total := 0
var _remaining := 0.0
var _mix := 1.0
var diagnostics := {} # At most one media failure per cue, retired with this activation.

func bind(audio: Node3D, assembly: Node, requests: RefCounted) -> void:
	_audio = audio
	_assembly = assembly
	_requests = requests
	_random.randomize()
	_assembly.geometry_committed.connect(activate)
	_audio.core.retiring.connect(retire)
	_requests.changed.connect(_apply_mix)
	set_process(false)

func activate(ticket: Dictionary) -> void:
	if ticket == _ticket: return
	var session: String = _assembly.activation_scope(ticket)
	if session.is_empty(): return
	retire(_scope)
	if ticket.request.has("area"): return # Indoor test rooms are not dungeon visits.
	var definitions: RefCounted = _audio.providers.definitions
	var schedule: Dictionary = definitions.query(Policy.DOMAIN,Policy.AMBIENCE,"dungeon")
	if not schedule.ok or not schedule.record.value.enabled: return
	_ticket = ticket.duplicate(true)
	_scope = session
	_program = schedule.record.value
	for id: String in _program.cues:
		var row: Dictionary = definitions.query(Policy.DOMAIN,Policy.AMBIENCE,id)
		if not row.ok:
			diagnostics[id] = "missing-cue"
			continue
		var cue: Dictionary = row.record.value
		if cue.weight == 0: continue
		_total += int(cue.weight)
		_pool.append({"id":id,"sound":cue.sound,"end":_total})
	if _total == 0: return
	_apply_mix()
	_wait()
	set_process(true)

func _apply_mix() -> void:
	if _scope.is_empty(): return
	_mix = _requests.effective(_scope)
	if _audio.voices.has(SOURCE): _audio.set_gain(SOURCE,_mix)

func _wait() -> void:
	var interval: Array = _program.interval_seconds
	_remaining = _random.randi_range(int(interval[0]),int(interval[1]))

func _choose() -> Dictionary:
	var roll := _random.randi_range(0,_total-1)
	for cue: Dictionary in _pool:
		if roll < cue.end: return cue
	return {}

func _position(origin: Vector3) -> Vector3:
	# DFU samples a direction on the unit sphere and a uniform squared
	# radius. Horizontal placement is also available for custom pools.
	var y := _random.randf_range(-1.0,1.0) if _program.placement == "sphere" else 0.0
	var angle := _random.randf_range(0.0,TAU)
	var horizontal := sqrt(maxf(0.0,1.0-y*y))
	var direction := Vector3(cos(angle)*horizontal,y,sin(angle)*horizontal)
	var band: Array = _program.distance_metres
	var radius := sqrt(_random.randf_range(float(band[0])*band[0],float(band[1])*band[1]))
	return origin+direction*radius

func _process(delta: float) -> void:
	if _scope.is_empty() or _total == 0 or _mix <= 0.0: return
	var core: RefCounted = _audio.core
	if not core.gates.simulation() or core.gates.intended_rate <= 0 or core.busy(): return
	_remaining -= delta
	if _remaining >= 0.0: return
	# Resolve context only when due. Never retain a skipped occurrence or
	# replay unobserved intervals after a pause, hitch, or busy audio channel.
	var state: Dictionary = core.snapshot()
	if state.session != _scope or not state.ready or state.status != "alive" or _assembly.activation_scope(_ticket) != _scope or core.world.music_site(_scope).is_empty():
		retire(_scope)
		return
	_wait()
	if _audio.voices.has(SOURCE) or not is_instance_valid(_audio.listener): return
	var prefs: RefCounted = _audio.providers.local_audio_preferences
	if prefs.value("audio/mute") or prefs.value("audio/effects_percent") == 0: return
	var cue := _choose()
	if diagnostics.has(cue.id): return
	var point := _position(_audio.listener.global_position)
	var result: Dictionary = _audio.play_ambient(_scope,SOURCE,cue.sound,_program.profile,point,_mix)
	if not result.ok and result.get("kind") not in ["audio-budget-omitted","paused-one-shot-omitted"]:
		diagnostics[cue.id] = result.get("kind","audio-unavailable")

func retire(session: String) -> void:
	if session != _scope: return
	set_process(false)
	if not _scope.is_empty(): _audio.stop_source(SOURCE)
	_scope = ""
	_ticket.clear()
	_program.clear()
	_pool.clear()
	_total = 0
	_remaining = 0.0
	diagnostics.clear()
