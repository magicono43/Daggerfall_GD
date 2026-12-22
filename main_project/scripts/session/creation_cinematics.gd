extends RefCounted
## Creation-only preflight presentation; CORE retains admission and replacement.
## A continuation can resume preflight only after AV has relinquished its scope.
const TARGETS = ["creation.intro.0","creation.intro.1","creation.intro.2"]
var core: RefCounted
var playback: Control
var settings: RefCounted
var _ticket: Dictionary = {}
var _scope: Dictionary = {}
var _resume: Callable
var _index := 0
var _generation := 0
signal attempt_ended(target: String, kind: String)

func bind(lifecycle: RefCounted, video: Control, preferences: RefCounted) -> void:
	core = lifecycle
	playback = video
	settings = preferences
	playback.terminal.connect(_terminal)

func start(ticket: Dictionary, intent: Dictionary, resume := Callable()) -> Dictionary:
	if intent.get("mode") != "new" or intent.get("selection",{}).get("creation",{}).get("schema") != "creation-submission-v1": return unavailable()
	if not _ticket.is_empty(): return {"ok":false,"reason":"Creation presentation already owns an operation."}
	if not is_instance_valid(playback) or (settings != null and not settings.effective.get("media/creation_videos",true)):
		if not resume.is_valid(): return unavailable()
		resume.call(ticket)
		return {"pending":true}
	_resume = resume
	_ticket = ticket.duplicate(true)
	_index = 0
	_generation += 1
	call_deferred("_advance",_generation)
	return {"pending":true}

static func unavailable() -> Dictionary:
	return {"ok":false,"reason":"Character entry is unavailable in this build. Your creation choices are retained for review."}

func current(scope: Dictionary) -> bool:
	return not _scope.is_empty() and not _ticket.is_empty() and core.ticket() == _ticket and core.snapshot().phase == "preflight" and scope == _scope

func _advance(generation: int) -> void:
	if generation != _generation or _ticket.is_empty(): return
	if core.ticket() != _ticket or core.snapshot().phase != "preflight": cancel(_ticket); return
	if _index >= TARGETS.size():
		var ticket := _ticket.duplicate(true)
		_ticket.clear(); _scope.clear()
		var resume := _resume
		_resume = Callable()
		if resume.is_valid(): resume.call(ticket)
		else: core.complete_preflight(ticket,unavailable())
		return
	_scope = {"session":_ticket.scope,"operation":_ticket.id,"attempt":"creation-%d-%d" % [_generation,_index]}
	var requested := _scope.duplicate(true)
	var begun: Dictionary = playback.request(TARGETS[_index],_scope,current,"any")
	if _scope != requested or generation != _generation: return # Synchronous terminal already consumed.
	if not begun.ok:
		if playback.owns_scope(requested): return # Cleanup publishes its single terminal.
		# Admission can fail before owning a window, or settle asynchronously after
		# native preparation. Invalidate its scope before proceeding either way.
		_complete_clip("Failed")

func _terminal(result: Dictionary) -> void:
	if not current(result.get("scope",{})) or playback.owns_scope(_scope): return
	_complete_clip(result.kind)

func _complete_clip(kind: String) -> void:
	var target: String = TARGETS[_index]
	_index += 1
	_scope.clear()
	call_deferred("_advance",_generation)
	attempt_ended.emit(target,kind)

func cancel(ticket: Dictionary) -> void:
	if _ticket != ticket: return
	var scope := _scope.duplicate(true)
	_ticket.clear(); _scope.clear(); _generation += 1
	_resume = Callable()
	playback.cancel(scope)

func dispose() -> void:
	if not _ticket.is_empty(): cancel(_ticket.duplicate(true))
	if is_instance_valid(playback) and playback.terminal.is_connected(_terminal): playback.terminal.disconnect(_terminal)
	playback = null; core = null; settings = null
