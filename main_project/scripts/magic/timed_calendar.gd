extends RefCounted
## One qualified TIME facade for timed spells and ordinary conditions.
## A same-instant timed expiry/pulse precedes condition progression. Each source
## retains only its assigned dispatch until TIME accepts and releases it.
const Calendar = preload("res://scripts/time/calendar.gd")
var _owner: WeakRef
var _route := {}
func _init(owner: RefCounted) -> void: _owner = weakref(owner)
func conditions() -> RefCounted: return _owner.get_ref()._core.get_ref().conditions
func capture_ready() -> bool: return _route.is_empty() and conditions().capture_ready() and _owner.get_ref()._core.get_ref().items.utility.capture_ready()
func _object_due() -> int:
	var c: RefCounted = _owner.get_ref()._core.get_ref()
	return mini(c.object_spells.souls.next_due(),c.items.utility.next_due())
func _object_revision() -> int:
	var c: RefCounted = _owner.get_ref()._core.get_ref()
	return int(c.object_spells.souls._revision)+int(c.items._serial)+1
func next_due(packet: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var timed: int = mini(a._next_advance,a._next_freeze) if packet.reason == "eligible-simulation" else a._next_advance
	var condition: int = conditions().next_due(packet)
	var objects: int = _object_due()
	var due: int = mini(mini(timed,condition),objects)
	if due > int(packet.endpoint) or due == Calendar.MAX: return {"kind":"none"}
	var kind := "timed" if timed <= condition and timed <= objects else "condition" if condition <= objects else "object"
	var revision: int = a._revision if kind == "timed" else conditions()._revision if kind == "condition" else _object_revision()
	return {"kind":"due","timestamp":due,"occurrence":kind+"-"+str(due)+"-"+str(revision),"revision":revision}
func _kind(packet: Dictionary) -> String:
	return "object" if str(packet.get("occurrence","")).begins_with("object-") else "condition" if str(packet.get("occurrence","")).begins_with("condition-") else "timed"
func due_current(packet: Dictionary) -> Dictionary:
	var revision: int = _object_revision() if _kind(packet) == "object" else conditions()._revision if _kind(packet) == "condition" else _owner.get_ref()._revision
	return {"kind":"current","revision":revision} if packet.revision == revision else {"kind":"stale"}
func apply_due(packet: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	if not a._due_authorized(packet,false) or not a.ready() or packet.session != a._scope: return a.fail("Exact current TIME source dispatch required.")
	if _route.is_empty(): _route = {"packet":packet.duplicate(true),"kind":_kind(packet)}
	elif _route.packet != packet: return a.fail("Finish the assigned source dispatch first.")
	if _route.kind == "object": return _apply_objects(packet)
	return conditions().apply_due(a,packet) if _route.kind == "condition" else a._calendar_apply_timed(packet)
func _apply_objects(packet: Dictionary) -> Dictionary:
	var c: RefCounted = _owner.get_ref()._core.get_ref()
	if _route.has("outcome"): return _route.outcome.duplicate(true)
	if not _route.get("souls_expired",false):
		c.object_spells.souls.expire(int(packet.timestamp)); _route.souls_expired = true
	var result: Dictionary = c.items.utility.expire(packet)
	if not result.ok: return result
	var outcome: Dictionary = packet.duplicate(true); outcome.kind = "completed"
	_route.outcome = outcome
	return outcome.duplicate(true)
func due_outcome(packet: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	if not a._due_authorized(packet,false): return a.fail("Exact uncertain TIME source dispatch required.")
	if _route.is_empty():
		var result: Dictionary = packet.duplicate(true); result.kind = "not-applied"; result["retry_authorized"] = true; return result
	if _route.packet != packet: return a.fail("The assigned source dispatch differs.")
	if _route.kind == "object": return _apply_objects(packet)
	return conditions().due_outcome(packet) if _route.kind == "condition" else a._calendar_timed_outcome(packet)
func release_due(packet: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	if not a._due_authorized(packet,true) or _route.get("packet") != packet: return a.fail("Fulfilled exact source dispatch required.")
	if _route.kind == "object":
		if not _route.has("outcome"): return a.fail("Object expiry is unfinished.")
		var expired: Dictionary = a._core.get_ref().items.utility.release_expiry(packet)
		if expired.ok: _route.clear()
		return expired
	var result: Dictionary = conditions().release_due(a,packet) if _route.kind == "condition" else a._calendar_release_timed(packet)
	if result.ok: _route.clear()
	return result
func condition_current(packet: Dictionary, releasing: bool) -> bool:
	var a: RefCounted = _owner.get_ref()
	return _route.get("kind") == "condition" and _route.get("packet") == packet and a._due_authorized(packet,releasing)
func object_current(packet: Dictionary, releasing: bool) -> bool:
	var a: RefCounted = _owner.get_ref()
	return _route.get("kind") == "object" and _route.get("packet") == packet and a._due_authorized(packet,releasing)
func retire() -> void: _route.clear()
