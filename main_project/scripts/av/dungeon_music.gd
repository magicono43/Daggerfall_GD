extends Node
## AV-011 requester for committed music settings. No gameplay or SAVE state.
const Policy = preload("res://scripts/data/dungeon_music_policy.gd")
const CHANNEL := "dungeon-music"
const MAX_VOICES := 3
var _core: RefCounted
var _layouts: RefCounted
var _registry: RefCounted
var _preferences: RefCounted
var _playback: Node
var _session := ""
var _site := ""
var _context := {}
const Calendar = preload("res://scripts/time/calendar.gd")
var _policy := {}
var _seed := {}
var _needs_context := false
var _needs_track := false
var _refresh_queued := false
var _paused := false
var _live := {} # Only owned playback IDs still delivering or fading.
var _active := ""
var _pending := {}
var _waiting_track := "" # Selected once, waiting for a slot or an obsolete worker.
var _issue := {} # Current context's one recovery outcome, released with it.
var _pending_failure := {}
var _recovery_target := ""
var _attempt := 0
var _shuffle := []
var _shuffle_playlist := ""
var _random := RandomNumberGenerator.new()

func bind(core: RefCounted, assembly: Node, layouts: RefCounted, registry: RefCounted, preferences: RefCounted, playback: Node) -> void:
	_core = core
	_layouts = layouts
	_registry = registry
	_preferences = preferences
	_playback = playback
	_random.randomize()
	core.state_changed.connect(_state_changed)
	core.gates.changed.connect(_update_pause)
	core.retiring.connect(retire)
	assembly.geometry_committed.connect(_geometry_changed)
	core.world.context_changed.connect(_geometry_changed)
	core.world.music_area_changed.connect(_geometry_changed.bind({}))
	core.world.boundary_changed.connect(func(_old, _new): _geometry_changed({}))
	core.climate.environment_changed.connect(_geometry_changed.bind({}))
	preferences.music_mix_changed.connect(_update_mix)
	playback.boundary.connect(_boundary)
	playback.preparation_changed.connect(_queue_refresh)
	_update_mix()
	_geometry_changed({})

func _state_changed(previous: Dictionary, current: Dictionary, _reason: String) -> void:
	if previous.session != current.session or previous.ready != current.ready:
		_needs_context = true
	if not current.ready and not _session.is_empty() and current.status == "dead":
		retire(_session)
	if _needs_context or _needs_track: _queue_refresh()

func _geometry_changed(_ticket: Dictionary) -> void:
	_needs_context = true
	_queue_refresh()

func _update_pause() -> void:
	if _session.is_empty(): return
	_apply_pause()
	if not _paused and (_needs_track or _needs_context or not _pending.is_empty() or not _pending_failure.is_empty()): _queue_refresh()

func _apply_pause() -> void:
	var paused: bool = (_core.busy() or not _core.gates.ready or not _core.gates.safe
		or _core.gates.intended_rate <= 0 or _core.gates.blocked("music"))
	if _paused != paused:
		_paused = paused
		for id: String in _live: _playback.pause(id,paused)

func _update_mix() -> void:
	_playback.set_music_gain(_preferences.music_gain())

func _queue_refresh() -> void:
	if _refresh_queued: return
	_refresh_queued = true
	_refresh.call_deferred()

func _refresh() -> void:
	_refresh_queued = false
	var state: Dictionary = _core.snapshot()
	if _core.busy() or not state.ready: return
	if _needs_context:
		_needs_context = false
		var context: Dictionary = _core.world.music_context(state.session)
		if context.is_empty():
			if not _core.world._source.is_empty():
				_needs_context = true
				return
			retire(_session)
			return
		if state.session != _session or context != _context:
			_bind_context(state.session,context.site,context)
	_apply_pause()
	if _paused: return
	if not _pending.is_empty():
		_complete_preparation()
		return
	if not _waiting_track.is_empty():
		if _live.size() >= MAX_VOICES or _playback.preparing_music(): return
		var selected := _waiting_track
		_waiting_track = ""
		_needs_track = false
		var checked := _play(selected)
		if not checked.ok: _recover(checked,selected)
		return
	if not _pending_failure.is_empty():
		var failure := _pending_failure
		_pending_failure = {}
		_needs_track = false
		_recover(failure,failure.track)
		return
	if not _needs_track: return
	_needs_track = false
	_select()

static func _outdoor(context: Dictionary) -> String:
	if context.get("kind")!="exterior" or context.get("court",false) or context.get("castle",false): return ""
	return Policy.outdoor_setting(context.type)

func _bind_context(session: String, site: String, context := {"kind":"dungeon"}) -> void:
	if _session != session: retire(_session)
	var incoming: Dictionary = _registry.point_query(Policy.DOMAIN,{"site":site,"setting":Policy.setting(context)})
	var same: bool = incoming.ok and incoming.playlist==_policy.get("playlist")
	var at_boundary := _needs_track and _waiting_track.is_empty() and _pending.is_empty()
	# Only defer within the audible outdoor setting. A second front during
	# preparation must not strand a tavern or court track on the street.
	var destination := _outdoor(context)
	var audible: Dictionary = _live.get(_active,{})
	# Moving into or out of a mapped site can change the musical setting
	# even when both locations share the ordinary outdoor weather group.
	var distinct_site: bool = audible.get("site")!=site and (audible.get("mapped",false) or not incoming.get("binding",{}).is_empty())
	var outdoor: bool = destination!="" and audible.get("outdoor")==destination and not distinct_site
	_context = context
	if not same: _cancel_preparation()
	var audible_playlist: String = _live.get(_active,{}).get("playlist","")
	var profile: Dictionary = incoming.get("profile",{})
	var prompt: bool = (profile.get("weather_switch","boundary") if outdoor else profile.get("switch_at","prompt"))=="prompt"
	_session = session
	_site = site
	_policy = incoming
	if not _active.is_empty() and audible_playlist==incoming.get("playlist"): _describe(_active)
	if same and (not _pending.is_empty() or not _waiting_track.is_empty()): return
	_seed.clear()
	_issue.clear()
	_pending_failure.clear()
	_recovery_target = ""
	# Same-playlist location changes affect the next choice only.
	_needs_track = at_boundary or _active.is_empty() or (audible_playlist != incoming.get("playlist") and prompt)

static func classic_index(seed: int, count: int) -> int:
	return (((seed*1103515245+12345) >> 16) & 0x7fff) % count

func _select() -> void:
	if not _policy.ok:
		_recover(_policy,"")
		return
	if not _issue.is_empty():
		if not _recovery_target.is_empty():
			var retry := _play(_recovery_target)
			if not retry.ok:
				_diagnose(retry,_recovery_target,true)
				_recovery_target = ""
		return
	var profile: Dictionary = _policy.profile
	var index := 0
	match profile.selection:
		"daily","rotation":
			var classic := Calendar.to_classic(_core.calendar.committed_ms(_session))
			if not classic.ok:
				_recover(classic,"")
				return
			var days: int = classic.minute/1440
			index = days%profile.tracks.size() if profile.selection=="rotation" else classic_index(days,profile.tracks.size())
		"random":
			index = _random.randi_range(0,profile.tracks.size()-1)
		"classic-dungeon":
			if _seed.is_empty():
				var compatible: Variant = _policy.binding.get("seed")
				_seed = _layouts.dungeon_music_seed(_site) if compatible == null else {"ok":true,"seed":int(compatible)}
			if not _seed.ok:
				_recover(_seed,"")
				return
			index = classic_index(_seed.seed,profile.tracks.size())
		"shuffle":
			if _shuffle_playlist != _policy.playlist:
				_shuffle.clear()
				_shuffle_playlist = _policy.playlist
			if _shuffle.is_empty():
				for item in profile.tracks.size(): _shuffle.append(item)
			var slot := _random.randi_range(0,_shuffle.size()-1)
			index = _shuffle[slot]
			_shuffle.remove_at(slot)
	var track: String = profile.tracks[index]
	var checked := _play(track)
	if not checked.ok: _recover(checked,track)

func _play(track: String) -> Dictionary:
	for id: String in _live:
		if _live[id].track == track and _playback.is_active(id):
			if id != _active: _handoff(id)
			else:
				_describe(id)
			return {"ok":true}
	# Reusing an audible voice costs no slot. Only new admissions wait for
	# a retirement or preparation_changed to wake this request.
	if _live.size() >= MAX_VOICES or _playback.preparing_music():
		_waiting_track = track
		_needs_track = true
		return {"ok":true}
	_attempt += 1
	var scope := {"session":_session,"operation":CHANNEL,"attempt":"dungeon-score-%d" % _attempt,"channel":CHANNEL}
	var loop_midi: bool = _policy.profile.selection in ["classic-dungeon","fixed","daily","rotation"]
	var checked: Dictionary = _playback.request_music(track,scope,loop_midi)
	if checked.ok:
		if checked.get("pending",false): _pending = {"track":track,"scope":scope}
		else: _publish_track(checked,track,scope)
	return checked

func _complete_preparation() -> void:
	var checked: Dictionary = _playback.finish_music(_pending.scope)
	if checked.get("pending",false): return
	var request := _pending
	_pending = {}
	_needs_track = false
	if checked.ok: _publish_track(checked,request.track,request.scope)
	else: _recover(checked,request.track)

func _publish_track(checked: Dictionary, track: String, scope: Dictionary) -> void:
	_live[checked.id] = {"track":track,"attempt":scope.attempt,"boundary":0}
	_handoff(checked.id)
	var preference_issue: String = checked.get("preference_issue","")
	if not preference_issue.is_empty(): _core.diagnostic.emit(preference_issue)

func _cancel_preparation() -> void:
	_waiting_track = ""
	if _pending.is_empty(): return
	_playback.cancel_music(_pending.scope)
	_pending.clear()

func _describe(id: String) -> void:
	_live[id].playlist = _policy.playlist
	_live[id].outdoor = _outdoor(_context)
	_live[id].site = _site
	_live[id].mapped = not _policy.get("binding",{}).is_empty()

func _handoff(id: String) -> void:
	_active = id
	_describe(id)
	_playback.handoff(id,float(_policy.profile.blend_seconds))

func _recover(failure: Dictionary, track: String) -> void:
	if not _issue.is_empty():
		_diagnose(failure,track,true)
		_recovery_target = ""
		_stop_tracks()
		return
	_diagnose(failure,track)
	var profile: Dictionary = _policy.get("profile",{})
	var fallback: Variant = profile.get("fallback")
	var candidates := _live.keys()
	if candidates.has(_active):
		candidates.erase(_active)
		candidates.push_front(_active)
	for id: String in candidates:
		var candidate: String = _live[id].track
		if _playback.is_active(id) and (candidate in profile.get("tracks",[]) or candidate == fallback):
			_recovery_target = candidate
			_handoff(id)
			return
	if fallback != null and fallback != track:
		var checked := _play(fallback)
		if checked.ok:
			_recovery_target = fallback
			return
		_diagnose(checked,fallback,true)
	_stop_tracks()

func _stop_tracks() -> void:
	_active = ""
	for id: String in _live: _playback.retire(id)

func _diagnose(failure: Dictionary, track: String, recovery := false) -> void:
	var issue := {"track":track,"kind":failure.get("kind","playback_failed"),"reason":failure.get("reason","Music playback failed.")}
	if recovery: _issue.recovery = issue
	else: _issue = issue
	_core.diagnostic.emit("Optional music at %s (%s, %s): %s" % [_site,track,issue.kind,issue.reason])

func _boundary(result: Dictionary) -> void:
	if result.scope.session != _session or result.scope.get("channel") != CHANNEL or not _live.has(result.id): return
	var request: Dictionary = _live[result.id]
	if result.scope.attempt != request.attempt: return
	if result.kind == "LoopBoundary":
		var sequence: int = result.get("sequence",0)
		if sequence <= request.boundary: return
		request.boundary = sequence
		if result.id == _active and _pending.is_empty():
			_needs_track = true
			_queue_refresh()
		return
	_live.erase(result.id)
	if result.id == _active:
		_active = ""
		match result.kind:
			"Finished": _needs_track = true
			"Failed":
				# Process recovery at the same deferred boundary as a regular
				# choice so a coincident context replacement wins first.
				if request.playlist == _policy.get("playlist"):
					_pending_failure = {"kind":"playback_failed","reason":result.reason,"track":request.track}
				else:
					_needs_track = true
	if _needs_track or not _pending_failure.is_empty(): _queue_refresh()

func projection() -> Dictionary:
	return {"session":_session,"site":_site,"playlist":_policy.get("playlist",""),"id":_active,
		"track":_live.get(_active,{}).get("track",""),"seed":_seed.duplicate(true),
		"issue":_issue.duplicate(true),"attempt":_attempt}

func retire(session: String) -> void:
	if session != _session: return
	_cancel_preparation()
	_session = ""
	_site = ""
	_context = {}
	_active = ""
	_policy.clear()
	_seed.clear()
	_issue.clear()
	_pending_failure.clear()
	_recovery_target = ""
	_needs_context = false
	_needs_track = false
	_paused = false
	_shuffle.clear()
	_shuffle_playlist = ""
	for id: String in _live: _playback.retire(id)
	_live.clear()
