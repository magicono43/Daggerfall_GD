extends RefCounted
## Shared COMBAT-001 lifecycle primitive. This starts no bow, projectile or ammo
## operation. IMP-041 supplies real start/draw/release; tests use controlled starts.
const N = preload("res://scripts/data/actor_input_formats.gd")
var _state := {}
func capture(session: String, attack: String, duration_ns: Variant) -> Dictionary:
	if session.is_empty() or attack.is_empty() or not N.integer(duration_ns,1,1000000000000000): return {"ok":false,"kind":"invalid_bow_capture"}
	var proposed := {"session":session,"attack":attack,"captured_ns":duration_ns,"remaining_ns":duration_ns,"recovering":false,"last_interval":-1}
	if not _state.is_empty(): return {"ok":_state.session == session and _state.attack == attack and _state.captured_ns == duration_ns,"kind":"already_captured"}
	_state = proposed
	return {"ok":true}
func finish_or_cancel(session: String, attack: String) -> Dictionary:
	if _state.get("session") != session or _state.get("attack") != attack: return {"ok":false,"kind":"obsolete_bow"}
	_state.recovering = true # Repeated cancel/load never resets remaining.
	return {"ok":true}
func advance(session: String, interval: int, eligible_ns: Variant) -> Dictionary:
	if _state.get("session") != session or not N.integer(eligible_ns,0,1000000000) or interval < 0: return {"ok":false,"kind":"invalid_bow_interval"}
	if interval < int(_state.last_interval): return {"ok":false,"kind":"stale_bow_interval"}
	if interval == int(_state.last_interval): return {"ok":true,"kind":"retained"}
	_state.last_interval = interval
	if _state.recovering: _state.remaining_ns = maxi(0,int(_state.remaining_ns)-int(eligible_ns))
	return {"ok":true}
func projection() -> Dictionary: return _state.duplicate(true)
func restore(snapshot: Dictionary) -> Dictionary:
	if not preload("res://scripts/data/enemy_archetypes.gd").keys(snapshot,["session","attack","captured_ns","remaining_ns","recovering","last_interval"]) or not snapshot.session is String or snapshot.session.is_empty() or not snapshot.attack is String or snapshot.attack.is_empty() or not N.integer(snapshot.captured_ns,1,1000000000000000) or not N.integer(snapshot.remaining_ns,0,snapshot.captured_ns) or typeof(snapshot.recovering) != TYPE_BOOL or not N.integer(snapshot.last_interval,-1,9007199254740991): return {"ok":false,"kind":"invalid_bow_restore"}
	_state = snapshot.duplicate(true); _state.recovering = true; _state.last_interval = -1
	return {"ok":true,"native_save":false}
