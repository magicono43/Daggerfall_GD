extends RefCounted
## Pure encounter restriction read for a callback-free run of waiting actors.
## COMBAT drops this port before ordinary provider/commit work or on return.
const CharacterRead = preload("res://scripts/char/runtime_actor_read.gd")
var _core: WeakRef
var _scope: String
# Only the fully qualified stock step supplies this live read. A waiting-only
# provider cannot authorize ordinary restrictions.
var restrictions: Callable
func _init(core: RefCounted, scope: String) -> void:
	_core = weakref(core); _scope = scope
## -1 requires the ordinary checked path; 0 advances clocks; 1 freezes them.
func frozen(actor: String, character: RefCounted) -> int:
	var c: RefCounted = _core.get_ref()
	if c == null or not c.session_matches(_scope) or character.actor != actor: return -1
	var flags: int = character.waiting_status()
	if flags < 0: return -1
	return 1 if (flags&CharacterRead.VOLUNTARY) == 0 or c.timed_effects.statuses(actor).paralyzed else 0
