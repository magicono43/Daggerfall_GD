extends RefCounted
## ITEM-018. The unit owns fuel and sub-interval progress. The active key and
## policy are only a session-local index into that unit, rebuilt on hydration.
const N = preload("res://scripts/data/actor_input_formats.gd")
var _owner: WeakRef
var active := ""
var _policy := {}
var _last_interval := -1
## Subtract only continuous progress from ITEM's presentation revision.
## Start, douse and exhaustion still invalidate the complete projection.
var progress_steps := 0

func _init(owner: RefCounted) -> void:
	_owner = weakref(owner)

static func reason(v: Dictionary) -> String:
	if not v.has("special"): return ""
	var s: Variant = v.special
	if not s is Dictionary or s.size() != 8 or not N.integer(s.get("fuel"),1,1000000) or not N.integer(s.get("interval_ms"),1,3600000) or not N.integer(s.get("warning"),0,s.fuel):
		return "Portable light needs bounded fuel, interval and warning."
	if not s.get("waterproof") is bool or not s.get("color") is String or not s.color.is_valid_html_color() or not s.get("depleted") is String or s.depleted.is_empty() or s.depleted.length() > 256:
		return "Invalid light policy or depletion message."
	for k in ["range","energy"]:
		if not (s.get(k) is int or s.get(k) is float) or not is_finite(s[k]) or s[k] <= 0 or s[k] > 100: return "Invalid light range or energy."
	return ""

static func initial(policy: Dictionary) -> Dictionary:
	return {"fuel":int(policy.fuel),"progress_ms":0,"progress_ns":0,"lit":0}

static func valid(r: Dictionary, policy: Dictionary) -> bool:
	var s: Dictionary = r.state.resources
	return r.quantity == 1 and N.integer(s.get("fuel"),1,policy.fuel) and N.integer(s.get("lit"),0,1) and N.integer(s.get("progress_ms"),0,int(policy.interval_ms)-1) and N.integer(s.get("progress_ns"),0,999999)

func retire() -> void:
	progress_steps = 0
	active = ""
	_policy = {}
	_last_interval = -1

func restore(possessions: Dictionary) -> void:
	retire()
	for key: String in possessions:
		var r: Dictionary = possessions[key]
		if r.kind == "religious" and r.state.resources.get("lit",0) == 1:
			active = key
			_policy = _owner.get_ref().definition(r.profile).record.value.special
			break

func _douse() -> void:
	var a: RefCounted = _owner.get_ref()
	if a._possessions.has(active):
		var r: Dictionary = a._possessions[active]
		r.state.resources.lit = 0
		r.revision += 1
		a._serial += 1
	retire()

func _water(policy: Dictionary) -> Dictionary:
	# Stock logical source is carried at the player's physical breathing point.
	if policy.waterproof: return {"ok":true,"submerged":false}
	var c: RefCounted = _owner.get_ref()._core.get_ref()
	if not is_instance_valid(c.placement): return {"ok":false}
	return c.placement.traversal_water_context(true)

func toggle(record: Dictionary, policy: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var key: String = a._id_key(record.id)
	if active == key:
		_douse()
		return {"ok":true,"kind":"doused"}
	var water := _water(policy)
	if not water.ok or water.submerged: return a.fail("You cannot light that here.","submerged")
	if not valid(record,policy) or a._possessions.get(key,{}) != record: return a.fail("Select a current light.","stale_item")
	if not active.is_empty(): _douse()
	active = key
	_policy = policy.duplicate()
	a._possessions[key].state.resources.lit = 1
	a._possessions[key].revision += 1
	a._serial += 1
	return {"ok":true,"kind":"lit"}

## Exact elapsed nanoseconds from the eligible ordinary interval only. Neither
## wait/travel nor an interrupted downstream consumer advances this twice.
func advance(packet: Dictionary) -> String:
	if active.is_empty(): return ""
	var a: RefCounted = _owner.get_ref()
	var core: RefCounted = a._core.get_ref()
	if not core.calendar_interval_current(packet) or int(packet.interval) <= _last_interval: return ""
	_last_interval = int(packet.interval)
	var water := _water(_policy)
	if not water.ok or water.submerged:
		_douse()
		return ""
	var r: Dictionary = a._possessions[active]
	var s: Dictionary = r.state.resources
	var period := int(_policy.interval_ms)*1000000
	var elapsed := int(s.progress_ms)*1000000 + int(s.progress_ns) + mini(int(packet.elapsed_ns),period*int(s.fuel))
	var spent := int(elapsed/period)
	if spent >= int(s.fuel):
		var name: String = a._profile(r.profile).base.name
		var text: String = _policy.depleted.replace("%it",name)
		a.retire_used_unit(active)
		retire()
		if r.state.enchanted: core.casting.light_burned(self,r,true)
		return text
	s.fuel -= spent
	s.progress_ms = int((elapsed%period)/1000000)
	s.progress_ns = elapsed%1000000
	r.revision += 1
	# Advancing a valid burning interval cannot change encounter eligibility.
	# Carry forward a current proof only, avoiding a full inventory scan.
	if a._ordinary_proof.get("revision") == a._serial: a._ordinary_proof.revision += 1
	a._serial += 1
	progress_steps += 1
	if r.state.enchanted: core.casting.light_burned(self,r,false)
	return ""

func presentation() -> Dictionary:
	if active.is_empty(): return {}
	var r: Dictionary = _owner.get_ref()._possessions[active]
	return {"color":_policy.color,"range":_policy.range,"energy":_policy.energy,"low":r.state.resources.fuel < _policy.warning}
