class_name SessionWindowStack
extends RefCounted
## UI owns navigation/focus; CORE owns the resulting gates. No command queue:
## callers receive immediate applied/busy/stale outcomes; refresh cannot evict work.
signal changed
const PRIORITY = ["options", "character", "inventory", "travel", "rest", "transport", "journal", "notebook", "spellbook", "magic_item", "status", "vitals", "automap", "quicksave", "quickload"]
var core: SessionLifecycle
var _layers: Array[Dictionary] = []
var _serial := 0
var _handoff := false
var context_generation := 0
var no_ui_pause := false
var _held: Dictionary = {}
var _edges: Array[String] = []
var last_feedback := ""
var _pending_response: Dictionary = {}
var _opening: Dictionary = {} # Only during a synchronous presented child's open().

func _init(lifecycle: SessionLifecycle) -> void:
	core = lifecycle
	core.retiring.connect(retire)

## An unanswered prompt may be replaced only between response and
## presentation transactions. A visible layer alone is not sufficient.
func settled_prompt(id: String) -> bool:
	return not _handoff and _pending_response.is_empty() and _opening.is_empty() and not _layers.is_empty() and _layers.back().window=="prompt" and _layers.back().id==id

func top() -> Dictionary:
	return {} if _layers.is_empty() else _layers.back().duplicate(true)

func layers() -> Array[Dictionary]:
	return _layers.duplicate(true)

## A replacement still calls ordinary open(). Reserve just its requested child
## until the view is ready. Other windows retain their own navigation lifetime.
func present_child(window_id: String, scope: String, prepare: Callable, validate: Callable) -> Dictionary:
	if not _opening.is_empty(): return {"ok":false,"kind":"busy"}
	var generation := context_generation
	_opening = {"window":window_id,"scope":scope,"generation":generation,"validate":validate,"id":""}
	var prepared: Variant = prepare.call()
	var result: Dictionary = prepared if prepared is Dictionary and prepared.get("ok") is bool else {"ok":false,"kind":"invalid_view"}
	var id: String = _opening.id
	var interrupted := context_generation != generation or _opening.has("refusal")
	if not interrupted and result.get("ok",false):
		if id.is_empty() or top().get("id") != id:
			result = {"ok":false,"kind":"missing_child"}
		else:
			_boundary()
			interrupted = context_generation != generation+1 or top().get("id") != id
	if interrupted:
		result = _opening.get("refusal",{"ok":false,"kind":"stale_ui"})
	else:
		var checked: Dictionary = validate.call()
		if not checked.ok: result = checked
	if not result.ok and not id.is_empty():
		if context_generation == generation and top().get("id") == id:
			# Preparation failed before publication. Withdraw this provisional
			# child without broadcasting a navigation that never succeeded.
			var layer: Dictionary = _layers.pop_back()
			core.gates.release(layer.token,id)
		else:
			retire_layer(id,scope)
	_opening = {}
	return result

func open(window_id: String, scope: String, data: Dictionary = {}, pause := true) -> Dictionary:
	if _handoff:
		return {"kind": "busy"}
	var reserved: bool = _opening.get("window") == window_id
	if reserved and (_opening.scope != scope or _opening.generation != context_generation or not _opening.id.is_empty()):
		return {"kind":"busy"}
	if not scope.is_empty() and scope != core.snapshot().session:
		return {"kind": "stale"}
	_serial += 1
	var owner := "window-%d" % _serial
	if reserved: _opening.id = owner
	var channels: Array = []
	if window_id in ["pause","settings","inventory","inventory-quantity"] or data.get("hide_hud",false): channels.append("hud")
	var token: int
	if pause and not no_ui_pause:
		token = core.gates.acquire_menu_pause(owner,scope,channels)
	else:
		token = core.gates.acquire(owner,scope,["input"] + channels)
	var layer := {"id": owner, "window": window_id, "scope": scope, "data": data.duplicate(true), "focus": "", "token": token}
	if reserved:
		# Gate observers can synchronously close the origin or retire its session.
		var checked: Dictionary = _opening.validate.call() if _opening.generation == context_generation else {"ok":false,"kind":"stale_ui"}
		if not checked.ok:
			_opening.refusal = checked
			core.gates.release(layer.token,owner)
			return checked
	_layers.append(layer)
	if not reserved: _boundary()
	return {"kind": "applied", "id": owner}

func close(id: String, force := false) -> Dictionary:
	if _handoff or core.actors.rewards.owns(id):
		return {"kind": "busy"}
	if _layers.is_empty() or _layers.back().id != id:
		return {"kind": "stale"}
	if not _pending_response.is_empty() and _pending_response.id == id:
		if not force:
			return {"kind": "busy"}
		_pending_response.clear()
	if not force and _layers.back().data.get("required_choice", false):
		return {"kind": "blocked", "reason": "An explicit owner response is required."}
	var layer: Dictionary = _layers.pop_back()
	core.gates.release(layer.token, layer.id)
	_boundary()
	return {"kind": "applied"}

func retire_layer(id: String, scope: String) -> Dictionary:
	# An externally retired cinematic may be below a newer independent window.
	# Remove only its original layer/gate; never close the newer top context.
	if _handoff or core.actors.rewards.owns(id): return {"kind":"busy"}
	for index in _layers.size():
		var layer: Dictionary = _layers[index]
		if layer.id != id: continue
		if layer.scope != scope: return {"kind":"stale"}
		_layers.remove_at(index)
		if _pending_response.get("id")==id: _pending_response.clear()
		core.gates.release(layer.token,layer.id)
		_boundary()
		return {"kind":"applied"}
	return {"kind":"stale"}

func respond(id: String, response: String, owner: Callable) -> Dictionary:
	if _layers.is_empty() or _layers.back().id != id:
		return {"kind": "stale"}
	if _handoff or not _pending_response.is_empty():
		return {"kind": "busy"}
	var data: Dictionary = _layers.back().data
	if not data.get("responses", []).has(response):
		return {"kind": "invalid"}
	_handoff = true
	var checked: Dictionary = owner.call(response, data.duplicate(true))
	_handoff = false
	if top().get("id") != id:
		return {"kind": "stale"}
	if checked.get("pending", false):
		_pending_response = {"id": id, "generation": context_generation}
	elif checked.get("ok", false):
		close(id, true)
	return checked

func complete_response(id: String, generation: int, accepted: bool) -> Dictionary:
	if _pending_response != {"id": id, "generation": generation} or top().get("id") != id:
		return {"kind": "stale"}
	_pending_response.clear()
	return close(id, true) if accepted else {"kind": "rejected"}

func update_data(id: String, values: Dictionary) -> bool:
	if top().get("id") != id:
		return false
	_layers.back().data.merge(values.duplicate(true), true)
	return true

func return_to_game(scope: String) -> Dictionary:
	if _handoff or not _pending_response.is_empty() or core.actors.rewards.active():
		return {"kind": "busy"}
	if scope.is_empty() or scope != core.snapshot().session:
		return {"kind": "stale"}
	for layer: Dictionary in _layers:
		if layer.scope != scope or layer.data.get("required_choice", false):
			return {"kind": "blocked", "target": layer.id}
	var ending := _layers.duplicate()
	_layers.clear()
	for layer: Dictionary in ending:
		core.gates.release(layer.token, layer.id)
	_boundary()
	return {"kind": "applied"}

func replace(id: String, window_id: String, prepare: Callable) -> Dictionary:
	if core.actors.rewards.owns(id) or _handoff or not _pending_response.is_empty():
		return {"kind": "busy"}
	if top().get("id") != id:
		return {"kind": "stale"}
	_handoff = true
	var checked: Dictionary = prepare.call(top())
	_handoff = false
	if top().get("id") != id:
		return {"kind": "stale"}
	if not checked.get("ok", false):
		return checked # Keep old view, draft, focus and holds on preparation failure.
	# Same navigation lifetime and token; no intermediate resume or HUD flash.
	_layers.back().window = window_id
	_layers.back().data = checked.get("data", {}).duplicate(true)
	_boundary()
	return {"kind": "applied"}

func retire(scope: String) -> void:
	if not _pending_response.is_empty():
		for layer: Dictionary in _layers:
			if layer.scope == scope and layer.id == _pending_response.id:
				_pending_response.clear()
	_handoff = true
	for index in range(_layers.size() - 1, -1, -1):
		var layer: Dictionary = _layers[index]
		if layer.scope == scope:
			core.gates.release(layer.token, layer.id)
			_layers.remove_at(index)
	_handoff = false
	_boundary()

func remember_focus(id: String, target: String) -> void:
	for layer: Dictionary in _layers:
		if layer.id == id:
			layer.focus = target

func capture(action: String, pressed: bool, echo := false) -> void:
	if not pressed:
		_held.erase(action)
	elif not echo and not _held.has(action):
		_held[action] = true
		_edges.append(action)

func dispatch() -> Dictionary:
	var actions := _edges.duplicate()
	_edges.clear()
	return dispatch_actions(actions)

func dispatch_actions(actions: Array) -> Dictionary:
	# Already resolved, once-delivered gameplay presses from MOVE. Never retain
	# suppressed candidates as a second hidden shortcut queue.
	actions = actions.duplicate()
	last_feedback = ""
	if actions.has("quicksave") and actions.has("quickload"):
		actions.erase("quicksave")
		actions.erase("quickload")
		last_feedback = "Quicksave and quickload conflict; neither submitted."
	for action: String in PRIORITY:
		if actions.has(action):
			if action == "options":
				return {"kind": "dispatch", "action": action, "context": context_generation}
			if not _layers.is_empty() or not core.gates.gameplay_input():
				return {"kind": "blocked", "action": action}
			return {"kind": "dispatch", "action": action, "context": context_generation}
	return {"kind": "none"}

func _boundary() -> void:
	context_generation += 1
	_edges.clear() # Handoff input expires; held keys require release before a new edge.
	changed.emit()
