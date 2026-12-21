extends RefCounted
## ITEM-018. Fuel and fractional time belong to the unit. The active index,
## cached locked policy and CORE packet cursor last only for this flame.
const N = preload("res://scripts/data/actor_input_formats.gd")
const IDs = preload("res://scripts/mod/package_library.gd")
const Actions = preload("res://scripts/item/light_actions.gd")
const NO_NOTICE := {}
var _owner: WeakRef
var active := ""
var _policy := {}
var _last_interval := -1
## Only uninterrupted burn may advance a captured inventory selection.
var progress_steps := 0

func _init(owner: RefCounted) -> void:
	_owner = weakref(owner)

static func reason(v: Dictionary) -> String:
	if v.type == "religious" and not v.has("special"): return ""
	var s: Variant = v.get("special")
	if not s is Dictionary: return "Portable light or oil profile required."
	if v.type == "oil":
		if not N.integer(s.get("volume"),1,1000000): return "Oil volume must be 1..1000000 fuel units."
		if s.size() != 3 or not IDs.valid_id(s.get("substance")) or s.get("empty") not in ["consume","retain"]:
			return "Oil needs a stable substance and consume or retain disposition."
		return ""
	if not N.integer(s.get("fuel"),1,1000000): return "Light capacity must be 1..1000000 fuel units."
	if not N.integer(s.get("interval_ms"),1,3600000): return "Light interval_ms must be 1..3600000 active milliseconds."
	if not N.integer(s.get("warning"),0,int(s.fuel)): return "Low-fuel threshold must be between zero and capacity."
	if not s.get("waterproof") is bool or not s.get("color") is String or not s.color.is_valid_html_color() or not s.get("depleted") is String or s.depleted.is_empty() or s.depleted.length() > 256:
		return "Invalid light water, color or depletion message."
	for k in ["range","energy"]:
		if not (s.get(k) is int or s.get(k) is float) or not is_finite(s[k]) or s[k] <= 0 or s[k] > 100: return "Invalid light range or energy."
	if v.type == "light":
		if s.get("exhaustion") not in ["consume","retain"] or (s.get("refuel") != "" and not IDs.valid_id(s.get("refuel"))):
			return "Light needs consume or retain disposition and an explicit oil reference or empty string."
		if not s.refuel.is_empty() and v.identity != "item": return "Refillable lights require individually selectable identities."
	if s.size() != (10 if v.type == "light" else 8):
		return "Unsupported light option. Only one carried, hand-free, active-time source is available."
	return ""

static func initial(policy: Dictionary) -> Dictionary:
	return {"fuel":int(policy.fuel),"progress_ms":0,"progress_ns":0,"lit":0}

static func valid(r: Dictionary, policy: Dictionary) -> bool:
	var s: Dictionary = r.state.resources
	if not N.integer(s.get("fuel"),0,int(policy.fuel)) or not N.integer(s.get("lit"),0,1): return false
	if not N.integer(s.get("progress_ms"),0,int(policy.interval_ms)-1) or not N.integer(s.get("progress_ns"),0,999999): return false
	if s.fuel == 0:
		return policy.get("exhaustion") == "retain" and s.lit == 0 and s.progress_ms == 0 and s.progress_ns == 0
	return s.lit == 0 or r.quantity == 1

func retire() -> void:
	progress_steps = 0
	active = ""
	_policy = {}
	_last_interval = -1

func _index(key: String, policy: Dictionary) -> void:
	active = key
	_policy = policy.duplicate()
	# An already-issued packet cannot be charged again after switching.
	_last_interval = _owner.get_ref()._core.get_ref()._calendar_interval
	progress_steps = 0

func restore(possessions: Dictionary) -> void:
	retire()
	for key: String in possessions:
		var r: Dictionary = possessions[key]
		if r.state.resources.get("lit",0) == 1:
			_index(key,_owner.get_ref().definition(r.profile).record.value.special)
			return

## Native derived phase, after MOVE has installed the restored physical pose.
func check_environment() -> Dictionary:
	if active.is_empty(): return {"ok":true}
	var water := _water(_policy)
	if not water.ok: return water
	if water.submerged: _douse()
	return {"ok":true}

func _douse() -> void:
	var a: RefCounted = _owner.get_ref()
	if a._possessions.has(active):
		var r: Dictionary = a._possessions[active]
		r.state.resources.lit = 0
		r.revision += 1
		a._serial += 1
	retire()

func _water(policy: Dictionary) -> Dictionary:
	if policy.waterproof: return {"ok":true,"submerged":false}
	var c: RefCounted = _owner.get_ref()._core.get_ref()
	if not is_instance_valid(c.placement): return {"ok":false,"kind":"unavailable"}
	return c.placement.traversal_water_context(true)

func use(owner: Object, target: Dictionary, record: Dictionary, shell: RefCounted) -> Dictionary:
	return Actions.perform(_owner.get_ref(),owner,target,record,shell)

## Only CORE's current ordinary interval is eligible. The largest product
## (10^6 units times 3,600,000 ms in ns) fits signed 64-bit, including carry.
func advance(packet: Dictionary) -> Dictionary:
	if active.is_empty() or packet.is_empty(): return NO_NOTICE
	var a: RefCounted = _owner.get_ref()
	var core: RefCounted = a._core.get_ref()
	if not core.calendar_interval_current(packet) or int(packet.interval) <= _last_interval: return NO_NOTICE
	_last_interval = int(packet.interval)
	var water := _water(_policy)
	if not water.ok or water.submerged:
		_douse()
		return NO_NOTICE
	var r: Dictionary = a._possessions[active]
	var s: Dictionary = r.state.resources
	var period := int(_policy.interval_ms)*1000000
	var elapsed := int(s.progress_ms)*1000000 + int(s.progress_ns) + mini(int(packet.elapsed_ns),period*int(s.fuel))
	var spent := int(elapsed/period)
	if spent >= int(s.fuel):
		var notice := {"name":a.utility.disclosure(r).name,"depleted":_policy.depleted}
		if _policy.get("exhaustion","consume") == "retain":
			s.fuel = 0
			s.progress_ms = 0
			s.progress_ns = 0
			_douse()
		else:
			a.retire_used_unit(active)
		if r.state.enchanted: core.casting.light_burned(self,r,true)
		return notice
	s.fuel -= spent
	s.progress_ms = int((elapsed%period)/1000000)
	s.progress_ns = elapsed%1000000
	r.revision += 1
	# A valid burn cannot change encounter eligibility or summoned expiry.
	if a._ordinary_proof.get("revision") == a._serial: a._ordinary_proof.revision += 1
	if a.utility._expiry_cache.get("serial") == a._serial: a.utility._expiry_cache.serial += 1
	a._serial += 1
	progress_steps += 1
	if r.state.enchanted: core.casting.light_burned(self,r,false)
	return NO_NOTICE

func remaining() -> int:
	if active.is_empty(): return 0
	return _owner.get_ref()._possessions[active].state.resources.fuel

func presentation() -> Dictionary:
	if active.is_empty(): return {}
	var r: Dictionary = _owner.get_ref()._possessions[active]
	return {"color":_policy.color,"range":_policy.range,"energy":_policy.energy,"low":r.state.resources.fuel < _policy.warning}
