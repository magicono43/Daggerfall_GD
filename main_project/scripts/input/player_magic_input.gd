extends RefCounted
## One logical activation owns either a spell or ordinary interaction, never both.
var _shell: WeakRef
var shell: RefCounted:
	get: return _shell.get_ref()
var _sequence := -1
var _activation_hold := -1
var last_result := {}
func _init(owner: RefCounted) -> void:
	_shell = weakref(owner)
	shell.action_input.invalidated.connect(reset)
func dispose() -> void: shell.action_input.invalidated.disconnect(reset)
func reset(_reason := "") -> void: _activation_hold = -1
func edge(e: Dictionary) -> bool:
	if e.action not in ["activate","abort_spell","recast"]: return false
	if not shell.action_input.context_current(e) or int(e.sequence) <= _sequence: return true
	_sequence = int(e.sequence)
	var casting: RefCounted = shell.core.casting; var actor: String = shell.core.player_actor
	if e.action == "abort_spell":
		if e.kind == "started":
			if not casting.readied(actor) and not casting.casting(actor) and not shell.core.object_spells.prepared_projection().is_empty(): last_result = shell.core.object_spells.cancel_preparations(e.session)
			else: last_result = casting.cancel(e.session,actor,casting.ready_context(e.session,actor))
			casting.feedback(actor,last_result)
		return true
	if e.action == "recast":
		if e.kind == "started": last_result = casting.recast(); casting.feedback(actor,last_result)
		return true
	if e.kind == "released" and _activation_hold == e.hold: _activation_hold = -1; return true
	if e.kind != "started": return false
	if casting.casting(actor): _activation_hold = e.hold; return true
	if not casting.readied(actor): return false
	last_result = casting.attempt(shell.core.magic,{"session":e.session,"actor":actor,"ready":casting.ready_context(e.session,actor),"origin":"input","sequence":e.sequence})
	# Only an ordinary no-contact touch allows MOVE-018 environmental fallthrough.
	if last_result.get("kind") == "no_touch_target": return false
	casting.feedback(actor,last_result)
	_activation_hold = e.hold
	if not last_result.ok: shell.message = last_result.get("reason",""); shell.schedule_render()
	return true
