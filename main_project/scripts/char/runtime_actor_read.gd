extends RefCounted
## Live CHAR read port, not a snapshot or mutation capability. Owned by the
## current CHAR directory; actor removal/reconstruction/retirement releases it.
const Activity = preload("res://scripts/char/activity_owner.gd")
const STALE := -1
const UNSUPPORTED := -2
const LIVING := 1
const VOLUNTARY := 2
var _owner: WeakRef
var _script: Script
var _entry: Dictionary
# Private CHAR preparation for this exact entry and published DATA owner.
var _movement_traits := {}
var _definitions_id := 0
var _scope: String
var _actor: String
var actor: String:
	get: return _actor
func _init(owner: RefCounted, scope: String, actor: String, entry: Dictionary) -> void:
	_owner = weakref(owner); _script = owner.get_script(); _scope = scope; _actor = actor; _entry = entry
func retire() -> void:
	_movement_traits = {}; _definitions_id = 0
	_entry = {}; _owner = null
func matches(scope: String, entry: Dictionary) -> bool:
	return _owner != null and scope == _scope and is_same(entry,_entry)
func _current_owner() -> RefCounted:
	if _owner == null: return null
	var a: RefCounted = _owner.get_ref()
	if a == null or a.get_script() != _script: return null
	# Stock CORE retires these ports before scope/CHAR replacement callbacks;
	# CHAR does the same before entry replacement/removal. Keep the live entry
	# and weak lifetime checks, without repeating the CORE admission graph.
	if a._core.get_ref() == null or not is_same(a._actors.get(_actor),_entry) or _entry.record.session != _scope: return null
	return a
func encounter_status() -> int:
	var a := _current_owner()
	if a == null: return STALE
	var r: Dictionary = _entry.record
	if not a.qualified_magic_sources(r) or (r.has("obligations") and not r.obligations.is_empty()): return UNSUPPORTED
	var living: bool = r.current.health != 0
	var voluntary: bool = living and r.current.fatigue != 0 and Activity.unresolved(r) == 0 and (not r.has("lethal") or not r.lethal.has("active") or r.lethal.active.is_empty())
	return (LIVING if living else 0)|(VOLUNTARY if voluntary else 0)
func attack_capabilities() -> Dictionary:
	var a := _current_owner()
	if a == null: return {"ok":false,"kind":"stale"}
	var speed: Dictionary = _entry.derived.attributes.speed
	if not a._number(speed.live,0,1000000) or not a._number(speed.permanent,1,1000000): return a.fail("Unsupported attack Speed.")
	return {"ok":true,"living":_entry.record.current.health != 0,"speed":int(speed.live),"permanent_speed":int(speed.permanent),"revision":_entry.record.revision}
## A waiting timeline still observes current eligibility and rejects invalid
## pacing, but needs no detached pools/limits/units or attack-fact dictionary.
func waiting_status() -> int:
	var a := _current_owner()
	if a == null: return STALE
	var speed: Dictionary = _entry.derived.attributes.speed
	if not a._number(speed.live,0,1000000) or not a._number(speed.permanent,1,1000000): return UNSUPPORTED
	# The current owner is already checked above; status reads remain live.
	var r: Dictionary = _entry.record
	if not a.qualified_magic_sources(r) or (r.has("obligations") and not r.obligations.is_empty()): return UNSUPPORTED
	var living: bool = r.current.health != 0
	var voluntary: bool = living and r.current.fatigue != 0 and Activity.unresolved(r) == 0 and (not r.has("lethal") or not r.lethal.has("active") or r.lethal.active.is_empty())
	return (LIVING if living else 0)|(VOLUNTARY if voluntary else 0)
