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
	# A tie preserves every prior spell, condition, soul and intrinsic item
	# dispatch first. A separate occurrence avoids rescanning all possessions
	# for intrinsic expiry once per outdoor pile at the same endpoint.
	var outdoor: RefCounted = a._core.get_ref().items.outdoor
	var drop: int = outdoor.next_due()
	var career: RefCounted = a.career
	var quests: RefCounted = a._core.get_ref().quests
	var book: RefCounted = quests.book
	if not quests._probe.is_empty(): quests.count("lookups")
	# Preserve the existing tie order. FACT follows QUEST at the same instant.
	var fact: RefCounted = a._core.get_ref().factions
	var first := mini(career.next_ms,mini(due,drop))
	# Never skip a quest-only
	# instant on the ordinary direct-commit path.
	if mini(book.earliest,book.next_repeat)<=packet.endpoint:
		var planned: Dictionary = book.plan(packet)
		if planned.kind=="due" and planned.timestamp<first and planned.timestamp<=fact.next_ms: return planned
	var head: int = fact.next_ms
	if head<first and head<=packet.endpoint: return fact.plan(head)
	if career.next_ms < mini(due,drop) and career.next_ms <= packet.endpoint:
		return {"kind":"due","timestamp":career.next_ms,"occurrence":"career-"+str(career.next_ms)+"-"+str(career.revision),"revision":career.revision}
	if drop < due and drop <= packet.endpoint:
		return {"kind":"due","timestamp":drop,"occurrence":"outdoor-"+str(drop)+"-"+str(outdoor.revision),"revision":outdoor.revision}
	if due > int(packet.endpoint) or due == Calendar.MAX: return {"kind":"none"}
	var kind := "timed" if timed <= condition and timed <= objects else "condition" if condition <= objects else "object"
	var revision: int = a._revision if kind == "timed" else conditions()._revision if kind == "condition" else _object_revision()
	return {"kind":"due","timestamp":due,"occurrence":kind+"-"+str(due)+"-"+str(revision),"revision":revision}
func _kind(packet: Dictionary) -> String:
	if str(packet.get("occurrence","")).begins_with("fact-"): return "fact"
	if str(packet.get("occurrence","")).begins_with("quest-"): return "quest"
	if str(packet.get("occurrence","")).begins_with("career-"): return "career"
	if str(packet.get("occurrence","")).begins_with("outdoor-"): return "outdoor"
	return "object" if str(packet.get("occurrence","")).begins_with("object-") else "condition" if str(packet.get("occurrence","")).begins_with("condition-") else "timed"
func due_current(packet: Dictionary) -> Dictionary:
	if _kind(packet)=="fact":
		return {"kind":"current","revision":packet.revision} if _owner.get_ref()._core.get_ref().factions.matches(packet) else {"kind":"stale"}
	if _kind(packet)=="quest":
		return {"kind":"current","revision":packet.revision} if _owner.get_ref()._core.get_ref().quests.book.matches(packet) else {"kind":"stale"}
	if _kind(packet) == "career":
		var career: RefCounted = _owner.get_ref().career
		return {"kind":"current","revision":career.revision} if packet.revision == career.revision and packet.timestamp == career.next_ms else {"kind":"stale"}
	if _kind(packet) == "outdoor":
		var outdoor: RefCounted = _owner.get_ref()._core.get_ref().items.outdoor
		return {"kind":"current","revision":outdoor.revision} if packet.revision == outdoor.revision and packet.timestamp == outdoor.next_due() else {"kind":"stale"}
	var revision: int = _object_revision() if _kind(packet) == "object" else conditions()._revision if _kind(packet) == "condition" else _owner.get_ref()._revision
	return {"kind":"current","revision":revision} if packet.revision == revision else {"kind":"stale"}
func apply_due(packet: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	if not a._due_authorized(packet,false) or not a.ready() or packet.session != a._scope: return a.fail("Exact current TIME source dispatch required.")
	if _route.is_empty(): _route = {"packet":packet.duplicate(true),"kind":_kind(packet)}
	elif _route.packet != packet: return a.fail("Finish the assigned source dispatch first.")
	if _route.kind in ["quest","fact"]:
		if not _route.has("outcome"):
			if _route.get("applying",false): return a.fail("Unresolved calendar occurrence.")
			_route.applying = true
			var c: RefCounted = a._core.get_ref()
			var applied: bool = c.factions.apply_due(packet) if _route.kind=="fact" else c.quests.book.apply(packet)
			if not applied:
				_route.applying = false
				return a.fail("Stale calendar occurrence.")
			_route.outcome = packet.merged({"kind":"completed"},true)
		return _route.outcome.duplicate(true)
	if _route.kind == "career": return a.career.apply_due(packet,_route)
	if _route.kind == "outdoor": return _apply_outdoor(packet)
	if _route.kind == "object": return _apply_objects(packet)
	return conditions().apply_due(a,packet) if _route.kind == "condition" else a._calendar_apply_timed(packet)

func outdoor_current(packet: Dictionary) -> bool:
	return _route.get("kind") == "outdoor" and _route.get("packet") == packet and _owner.get_ref()._due_authorized(packet,false)

func _apply_outdoor(packet: Dictionary) -> Dictionary:
	if not _route.has("outcome"):
		var result: Dictionary = _owner.get_ref()._core.get_ref().items.outdoor.expire(packet)
		if not result.ok: return result
		_route.outcome = packet.merged({"kind":"completed"},true)
	return _route.outcome.duplicate(true)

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
	if _route.kind in ["quest","fact"]:
		if _route.has("outcome"): return _route.outcome.duplicate(true)
		if _route.applying: return a.fail("Unresolved calendar occurrence.")
		return packet.merged({"kind":"not-applied","retry_authorized":true},true)
	if _route.kind == "career": return a.career.apply_due(packet,_route)
	if _route.kind == "outdoor": return _apply_outdoor(packet)
	if _route.kind == "object": return _apply_objects(packet)
	return conditions().due_outcome(packet) if _route.kind == "condition" else a._calendar_timed_outcome(packet)
func release_due(packet: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	if not a._due_authorized(packet,true): return a.fail("Fulfilled exact source dispatch required.")
	# TIME still owns the exact release after a lost success reply.
	if _route.is_empty() and _kind(packet)=="fact": return {"ok":true,"yield_tail":true}
	if _route.get("packet") != packet: return a.fail("Different source dispatch.")
	if _route.kind in ["quest","fact"]:
		if not _route.has("outcome"): return a.fail("Unsettled calendar occurrence.")
		_route.clear()
		return {"ok":true,"yield_tail":packet.occurrence.begins_with("fact-power-") or packet.occurrence.begins_with("fact-diplomacy-")}
	if _route.kind == "career":
		if not _route.has("outcome"): return a.fail("Career pulse is unfinished.")
		if a._core.get_ref().snapshot().status == "dead": a.career.next_ms = Calendar.MAX
		else: a.career.schedule_after(packet.timestamp)
		_route.clear()
		return {"ok":true}
	if _route.kind == "outdoor":
		if not _route.has("outcome"): return a.fail("Outdoor expiry is unfinished.")
		_route.clear()
		return {"ok":true}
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
