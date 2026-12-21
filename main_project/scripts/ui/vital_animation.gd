extends RefCounted
## UI-only current reserve comparison and unfinished gain/loss interpolation.
## DFU: 0.5s hold, 0.25s retrigger, 0.4s lerp. No CHAR or TIME mutation.
const POOLS := ["health","fatigue","magicka"]
var states := {}
var _layers := {}
var _dirty := false

func clear() -> void:
	states.clear()
	_layers = {}
	_dirty = false

func _reset(id: String, maximum: int, ratio: float) -> void:
	states[id] = {"maximum":maximum,"target":ratio,"fill":ratio,"loss":ratio,"gain":ratio,"active":false}
	_dirty = true

func observe(vitals: Dictionary, policy: Dictionary) -> void:
	for id: String in POOLS:
		var maximum: int = vitals.maximum[id]
		var amount: int = vitals.current[id]
		var ratio := clampf(float(amount)/maximum,0,1) if maximum > 0 else 0.0
		if not states.has(id) or states[id].maximum != maximum:
			_reset(id,maximum,ratio)
			continue
		var s: Dictionary = states[id]
		if not policy.enabled:
			if s.active or s.target != ratio: _reset(id,maximum,ratio)
			continue
		if is_equal_approx(s.target,ratio): continue
		_dirty = true
		var delta: float = ratio-s.target
		if delta < 0: s.fill = clampf(s.fill+delta,0,1)
		else: s.loss = clampf(s.loss+delta,0,1)
		s.gain = ratio
		s.from_fill = s.fill; s.from_loss = s.loss
		s.elapsed = -float(policy.retrigger if s.active else policy.hold)
		s.target = ratio; s.active = true

func advance(seconds: float, policy: Dictionary) -> void:
	for id: String in states:
		var s: Dictionary = states[id]
		if not s.active: continue
		s.elapsed += maxf(0,seconds)
		if s.elapsed <= 0: continue
		_dirty = true
		var weight := clampf(s.elapsed/float(policy.seconds),0,1)
		s.fill = lerpf(s.from_fill,s.target,weight); s.loss = lerpf(s.from_loss,s.target,weight)
		if weight >= 1:
			s.fill = s.target; s.loss = s.target; s.gain = s.target; s.active = false
			s.erase("from_fill"); s.erase("from_loss"); s.erase("elapsed")

## The canvas may retain the preceding packet. Replace the whole snapshot
## on change so comparisons can never see in-place edits to its layers.
func projection() -> Dictionary:
	if not _dirty: return _layers
	var result := {}
	for id: String in states:
		var s: Dictionary = states[id]
		result[id] = {"fill":s.fill,"loss":s.loss,"gain":s.gain}
		result[id].make_read_only()
	result.make_read_only()
	_layers = result
	_dirty = false
	return _layers
