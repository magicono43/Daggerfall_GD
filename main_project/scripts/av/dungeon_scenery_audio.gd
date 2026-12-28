extends Node
## AV presentation for fixed LOC scenery. Only nearby emitters use local voices.
const Data = preload("res://scripts/data/local_audio_policy.gd")
const SAMPLE_SECONDS := 0.1
const MAX_LOOPS := 4

var playback: Node3D
var assembly: Node
var _scope := ""
var _ticket := {}
var _cells := {}
var _cell_metres := 0.0
var _playing := {}
var _until_sample := 0.0
var diagnostics := {} # Unavailable clips in the current immutable activation.

var _mix: RefCounted

func _apply_mix() -> void:
	if _mix!=null:
		for id: String in _playing: playback.set_gain(id,_mix.effective(_scope))

func bind(audio: Node3D, loc: Node, mix: RefCounted = null) -> void:
	_mix = mix
	if _mix!=null: _mix.changed.connect(_apply_mix)
	playback = audio
	assembly = loc
	assembly.geometry_committed.connect(activate)
	playback.core.retiring.connect(retire)
	set_process(false)

func activate(ticket: Dictionary) -> void:
	if ticket.request.has("area"):
		retire(_scope)
		return
	var scenery: Dictionary = assembly.dungeon_scenery_sources(ticket)
	if not scenery.ok or ticket == _ticket: return
	retire(_scope)
	var definitions: RefCounted = playback.providers.definitions
	var bindings := {}
	var profiles := {}
	var emitters: Array[Dictionary] = []
	for source: Dictionary in scenery.sources:
		var selector := Data.scenery_id(source.archive,source.record)
		if not bindings.has(selector):
			var read: Dictionary = definitions.query(Data.DOMAIN,Data.SCENERY,selector)
			bindings[selector] = read.record.value if read.ok else {}
		var binding: Dictionary = bindings[selector]
		if binding.get("sound") == null: continue
		if not profiles.has(binding.profile):
			var read: Dictionary = definitions.query(Data.DOMAIN,"profiles",binding.profile)
			profiles[binding.profile] = read.record.value if read.ok else {}
		var profile: Dictionary = profiles[binding.profile]
		if profile.is_empty() or profile.gain == 0: continue
		var far: float = profile.far_metres
		_cell_metres = maxf(_cell_metres,far)
		emitters.append({"id":"dungeon-scenery:"+source.id,"selector":selector,"position":source.position,
			"sound":binding.sound,"clip_key":JSON.stringify(binding.sound),"profile_id":binding.profile,
			"profile":profile,"range_squared":far*far})
	if emitters.is_empty(): return
	_scope = scenery.session
	_ticket = ticket.duplicate(true)
	for source: Dictionary in emitters:
		var cell := _cell_at(source.position)
		if not _cells.has(cell): _cells[cell] = []
		_cells[cell].append(source)
	set_process(true)

func _cell_at(position: Vector3) -> Vector3i:
	return Vector3i((position/_cell_metres).floor())

func _process(delta: float) -> void:
	_until_sample -= delta
	if _until_sample > 0: return
	_until_sample = SAMPLE_SECONDS
	# CORE temporarily denies LOC reads during preflight. The retiring and
	# geometry_committed signals still release replaced activations while held.
	if not playback.core.gates.simulation() or playback.core.gates.intended_rate <= 0 or playback.core.busy(): return
	if assembly.activation_scope(_ticket) != _scope or not is_instance_valid(playback.listener):
		retire(_scope)
		return
	_sample(playback.listener.global_position-assembly.layout_offset(_ticket))

func _sample(position: Vector3, measure_work := false, observation: Variant = null) -> int:
	var started := Time.get_ticks_usec() if observation != null else 0
	var candidates: Array[Dictionary] = []
	var centre := _cell_at(position)
	var visited := 0
	for x in range(-1,2):
		for y in range(-1,2):
			for z in range(-1,2):
				var bucket: Variant = _cells.get(centre+Vector3i(x,y,z))
				if bucket == null: continue
				if measure_work: visited += bucket.size()
				for source: Dictionary in bucket:
					if diagnostics.has(source.clip_key): continue
					var distance := position.distance_squared_to(source.position)
					if distance >= source.range_squared: continue
					var score: float = source.profile.gain * playback.falloff(sqrt(distance),source.profile)
					candidates.append({"source":source,"score":score})
	candidates.sort_custom(func(a: Dictionary,b: Dictionary):
		var left: Dictionary = a.source
		var right: Dictionary = b.source
		if left.profile.priority != right.profile.priority: return left.profile.priority > right.profile.priority
		if a.score != b.score: return a.score > b.score
		return left.id < right.id)
	var spare: int = playback.MAX_VOICES-playback.voices.size()
	for id: String in _playing:
		if playback.voices.has(id): spare += 1
	var desired := {}
	for index in mini(candidates.size(),mini(spare,MAX_LOOPS)):
		var source: Dictionary = candidates[index].source
		desired[source.id] = source
	if observation != null:
		observation.selection_us = Time.get_ticks_usec()-started
		observation.eligible = candidates.size()
		observation.selected = desired.keys()
	for id: String in _playing:
		if not desired.has(id): playback.stop_source(id)
	_playing.clear()
	for id: String in desired:
		if playback.voices.has(id):
			_playing[id] = true
			continue
		var source: Dictionary = desired[id]
		if diagnostics.has(source.clip_key): continue
		var result: Dictionary = playback.play_background_loop(_scope,id,source.sound,source.profile_id,source.position+assembly.layout_offset(_ticket))
		if result.ok:
			_playing[id] = true
			if _mix!=null: playback.set_gain(id,_mix.effective(_scope))
		elif result.kind not in ["audio-budget-omitted","retired-source","stale-source"]:
			diagnostics[source.clip_key] = {"kind":result.kind,"selector":source.selector,"source":id}
	return visited

func retire(scope: String) -> void:
	if scope != _scope: return
	for id: String in _playing: playback.stop_source(id)
	_playing.clear()
	diagnostics.clear()
	_cells.clear()
	_cell_metres = 0.0
	_until_sample = 0.0
	_ticket.clear()
	_scope = ""
	set_process(false)
