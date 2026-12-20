extends RefCounted
## MOVE consumes logical edges and owns transient recognition/look reservations.
const Configuration = preload("res://scripts/input/binding_configuration.gd")
var owner: RefCounted
var actions: RefCounted
var view: RefCounted
var _settings := {}
var _held := false
var _repeat := false
var _neutral := false
var _controller := false
var _mouse_token := {}
var _stick_token := {}
var _samples: Array = []
var _sample_head := 0
var _net := Vector2.ZERO
var _clock := 0.0
var _packet := -1
var _sequence := -1
var last_result := {}
signal routine_notice(session: String, descriptor: Dictionary)
func _init(combat: RefCounted, input: RefCounted, cursor: RefCounted) -> void:
	owner = combat; actions = input; view = cursor
	_settings = Configuration.response_defaults()
	actions.invalidated.connect(reset)
	actions.controller_changed.connect(reset)
	actions.mouse_motion.connect(mouse)
	owner.input_reset.connect(reset)
	owner.input_reset.connect(actions.discard_book_attack)
func dispose() -> void:
	reset()
	actions.invalidated.disconnect(reset); actions.controller_changed.disconnect(reset); actions.mouse_motion.disconnect(mouse); owner.input_reset.disconnect(reset)
	owner.input_reset.disconnect(actions.discard_book_attack)
func can_configure(candidate: Dictionary) -> bool:
	return Configuration.valid(candidate) and (candidate.response.left_hand_bows == _settings.left_hand_bows or actions.core.snapshot().session.is_empty())
func configure(candidate: Dictionary) -> bool:
	if not can_configure(candidate): return false
	var values: Dictionary = candidate.response
	for key in ["melee_mode","bow_mode","gesture_sensitivity","gesture_window_scale","left_hand_bows"]:
		if _settings.get(key) != values[key]: reset(); break
	_settings = values.duplicate(true)
	owner.left_hand_bows = _settings.left_hand_bows
	owner.configure_bow_mode(_settings.bow_mode)
	return true
func reset(_reason: String = "") -> void:
	if not _reason.is_empty() and _reason != "deliberate" and not actions.book_attack_suspended():
		owner.bow_context_lost(_reason)
	_held = false; _repeat = false; _neutral = false; _clear_samples(); _clock = 0.0
	if not _mouse_token.is_empty(): view.release_mouse(_mouse_token)
	if not _stick_token.is_empty(): view.release_stick(_stick_token)
	_mouse_token.clear(); _stick_token.clear()
func _clear_samples() -> void:
	_samples.clear(); _sample_head = 0; _net = Vector2.ZERO
func edge(e: Dictionary) -> bool:
	if e.action == "activate" and e.kind == "started" and actions.context_current(e) and owner.bow_activate():
		last_result = {"ok":true,"kind":"bow_cancelled"}; return true
	if e.action not in ["ready_weapon","switch_hand","attack"] or not owner.available(): return false
	if not actions.context_current(e): return true
	if int(e.sequence) <= _sequence: return true
	_sequence = e.sequence
	if e.action == "ready_weapon":
		if e.kind == "started":
			last_result = owner.request_ready()
			if last_result.ok: routine_notice.emit(e.session,{"key":"combat.ready","context":str(last_result.drawn),"text":"","drawn":last_result.drawn})
			else: routine_notice.emit(e.session,{"key":"combat.blocked","context":"ready","text":"You can't change your weapon right now."})
		return true
	if e.action == "switch_hand":
		if e.kind == "started":
			last_result = owner.request_hand()
			if last_result.ok: routine_notice.emit(e.session,{"key":"combat.hand","context":last_result.hand,"text":"","hand":last_result.hand})
			else: routine_notice.emit(e.session,{"key":"combat.blocked","context":"hand","text":"You can't switch hands right now."})
		return true
	if e.kind != "started":
		if e.kind == "released": owner.bow_input_release(); reset("deliberate")
		else: reset("input_cancelled")
		return true
	var ready: Dictionary = owner.readiness()
	if not ready.ok: last_result = ready; return true
	if ready.source.get("role","") == "bow":
		last_result = owner.admit() if ready.available else {"ok":false,"kind":"bow_unavailable"}
		if last_result.get("kind") == "no_ammunition": routine_notice.emit(e.session,{"key":"combat.ammunition","context":"empty","text":"No eligible arrows."})
		return true
	if not ready.available:
		last_result = ready
		# A fresh gesture hold owns its look source during a melee swing too.
		# Admission stays unavailable; mouse()/after_interval() discard motion
		# until recovery ends. Actual restrictions and bow input still refuse it.
		if _settings.melee_mode != "gesture" or not ready.visible or not ready.facts.voluntary_allowed or ready.source.get("role","") == "bow": return true
	_held = true; _controller = e.device >= 0
	if _settings.melee_mode == "gesture":
		if _controller: _stick_token = view.reserve_stick("player-combat",e.session,true)
		else: _mouse_token = view.reserve_mouse("player-combat",e.session,true)
		_neutral = false
	else:
		_repeat = _settings.melee_mode == "repeat"
		last_result = owner.admit()
		if not last_result.ok: reset()
	return true
func mouse(event: InputEventMouseMotion) -> void:
	if not _held or _controller or _settings.melee_mode != "gesture" or not actions.core.gates.gameplay_input(): return
	var ready: Dictionary = owner.readiness()
	if not ready.ok or not ready.available: _clear_samples(); return
	if not event.relative.is_finite() or absf(event.relative.x) > 1000000 or absf(event.relative.y) > 1000000:
		last_result = {"ok":false,"kind":"invalid_gesture_motion"}; reset(); return
	# Same-interval samples coalesce; bounded input rates cannot grow history.
	if not _samples.is_empty() and _samples.back().time == _clock: _samples.back().vector += event.relative
	else: _samples.append({"time":_clock,"vector":event.relative})
	_net += event.relative
	if _samples.size()-_sample_head > 65536 or not _net.is_finite():
		last_result = {"ok":false,"kind":"gesture_capacity"}; reset()
static func direction(vector: Vector2, profile: Dictionary) -> String:
	if not vector.is_finite() or vector.is_zero_approx(): return ""
	# Godot screen/stick +Y points down, DFU angular space +Y points up.
	var angle := fposmod(rad_to_deg(atan2(-vector.y,vector.x)),360.0)
	var units := angle/15.0
	# Vector2 uses float32. Snap the <=0.000015-degree conversion strip to
	# its authored boundary so exact fixtures don't depend on sin/cos rounding.
	if absf(units-round(units)) <= 0.000001: units = round(units)
	var section := int(ceil(units))
	return profile.sectors[(section+23)%24]
func after_interval(packet: Dictionary) -> void:
	if packet.get("interval",-1) == _packet: return
	_packet = packet.interval
	_clock += float(packet.elapsed_ns)/1000000000.0
	if not _held or not actions.held("attack"): reset(); return
	var ready: Dictionary = owner.readiness()
	if not ready.ok: reset(); return
	if not ready.available:
		_clear_samples(); _neutral = false
		# Only ordinary active/recovery is a repeat wait condition.
		if not ready.visible or not ready.facts.voluntary_allowed: reset()
		return
	if _repeat:
		last_result = owner.admit()
		if not last_result.ok: reset()
		return
	if _settings.melee_mode != "gesture": return
	var p: Dictionary = owner.recognition_profile()
	if not p.ok: last_result = p; reset(); return
	var vector := Vector2.ZERO
	if _controller:
		vector = actions.stick(true)
		if vector.length() <= float(p.value.neutral): _neutral = true; return
		if not _neutral or vector.length() < float(p.value.activation): return
		_neutral = false
	else:
		while _sample_head < _samples.size() and _clock-float(_samples[_sample_head].time) > float(p.value.window)*float(_settings.gesture_window_scale):
			_net -= _samples[_sample_head].vector; _sample_head += 1
		if _sample_head > 1024 and _sample_head*2 > _samples.size():
			_samples = _samples.slice(_sample_head); _sample_head = 0
		vector = _net
		if vector.length() < float(p.value.threshold)/float(_settings.gesture_sensitivity): return
		_clear_samples()
	var selected := direction(vector,p.value)
	if not selected.is_empty(): last_result = owner.admit(selected)
	# Unsupported mapping consumes that gesture/deflection, never falls back.
