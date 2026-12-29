class_name SessionGates
extends RefCounted
## CORE-owned requester tokens. Empty scope is application lifetime.
signal changed
var _holds: Dictionary = {}
var _next := 0
var session := ""
var ready := false
var safe := true
var intended_rate := 1.0
var hud_preference := true
var hud_bound := false

## Synchronous physics commit only. Keep the exact requester token private
## to this call stack. No changed notification can interrupt held input,
## advance a calendar boundary or expose an intermediate frame.
func begin_origin(scope: String) -> int:
	if scope != session or not simulation(): return 0
	_next += 1
	_holds[_next] = {"owner":"world-origin","scope":scope,"channels":["simulation","save","input"]}
	return _next

func end_origin(token: int) -> void:
	if _holds.get(token,{}).get("owner") == "world-origin": _holds.erase(token)

func acquire(owner: String, scope: String, channels: Array) -> int:
	return _acquire({"owner": owner, "scope": scope, "channels": channels.duplicate()})

## Preserve the existing input epoch only while CHAR resolves a player
## melee victim synchronously. The three actual gates stay closed throughout.
func acquire_melee_prevention(actor: String, scope: String) -> int:
	return _acquire({"owner":"CHAR:vitals:"+actor,"scope":scope,
		"channels":["simulation","input","save"],"melee_prevention":true})

func finish_melee_prevention(token: int) -> void:
	# A retained hold (e.g. prevention failed) becomes a real interruption
	# before returning to the caller, without releasing its safety gates.
	if _holds.has(token) and _holds[token].erase("melee_prevention"):
		changed.emit()

func melee_prevention_only() -> bool:
	var found := false
	for token: int in _holds:
		var hold: Dictionary = _holds[token]
		if not hold.scope.is_empty() and hold.scope != session: continue
		if "input" not in hold.channels: continue
		if hold.scope != session or not hold.get("melee_prevention",false): return false
		found = true
	return found

func _acquire(hold: Dictionary) -> int:
	_next += 1
	# Observers may synchronously acquire another hold or retire this scope.
	var token := _next
	_holds[token] = hold
	changed.emit()
	return token

## Both the window and any owner waiting for the player's response must
## identify a menu pause. An independent technical hold still wins.
func acquire_menu_pause(owner: String, scope: String, extra_channels: Array = []) -> int:
	return acquire(owner,scope,["simulation","input","menu_pause"] + extra_channels)

func release(token: int, owner: String) -> bool:
	if not _holds.has(token) or _holds[token].owner != owner:
		return false
	_holds.erase(token)
	changed.emit()
	return true

func retire(scope: String) -> void:
	for token in _holds.keys():
		if _holds[token].scope == scope:
			_holds.erase(token)
	changed.emit()

func blocked(channel: String) -> bool:
	for hold: Dictionary in _holds.values():
		if (hold.scope.is_empty() or hold.scope == session) and hold.channels.has(channel):
			return true
	return false

func simulation() -> bool:
	return ready and safe and not session.is_empty() and not blocked("simulation")

func blocked_except(channel: String, owner: String, owner_scope: Variant = null) -> bool:
	# TIME supplies an exact current session; legacy two-argument consumers keep
	# their existing requester contract. An application hold is not that session.
	for hold: Dictionary in _holds.values():
		if (hold.scope.is_empty() or hold.scope == session) and channel in hold.channels:
			if hold.owner != owner or (owner_scope != null and hold.scope != owner_scope): return true
	return false

## Only an ordinary menu pause may let existing world sounds play out.
## A concurrent focus, transition or recovery hold still takes precedence.
func menu_pause_only() -> bool:
	if not ready or not safe or session.is_empty() or intended_rate <= 0: return false
	var found := false
	for hold: Dictionary in _holds.values():
		if not hold.scope.is_empty() and hold.scope != session: continue
		# An activity can keep its menu open while it advances the calendar.
		if "suspend_menu_audio" in hold.channels: return false
		if "simulation" not in hold.channels: continue
		if "menu_pause" not in hold.channels: return false
		found = true
	return found

func gameplay_input() -> bool:
	return ready and safe and not session.is_empty() and not blocked("input")

func blocked_except_scoped(channel: String, owners: Array, scope: String, exact_tokens: Dictionary = {}) -> bool:
	# Multiple exact-session exclusions are needed for TIME settlement under an
	# activity's own hold. The legacy two-argument method remains unchanged.
	for token: int in _holds:
		var hold: Dictionary = _holds[token]
		if (hold.scope.is_empty() or hold.scope == session) and channel in hold.channels:
			if hold.scope != scope or hold.owner not in owners: return true
			if exact_tokens.has(hold.owner) and token != exact_tokens[hold.owner]: return true
	return false

func presentation() -> bool:
	return not blocked("presentation")

func hud_visible() -> bool:
	return hud_preference and hud_bound and not session.is_empty() and not blocked("hud")

func effective_rate() -> float:
	return intended_rate if simulation() else 0.0
