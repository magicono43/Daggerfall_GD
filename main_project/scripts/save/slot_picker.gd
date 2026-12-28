extends RefCounted
## UI selection is scoped value data. SAVE owns targets, allocation and authority;
## CORE owns preflight, confirmation, replacement and its sole terminal outcome.
const Catalog = preload("res://scripts/save/publication_catalog.gd")
var _shell: WeakRef
var window_id := ""
var session := ""
var root := ""
var mode := "load"
var group := ""
var listing := {}
var selection := {}
var prompt := {}
var draft := ""
var feedback := ""
var feedback_diagnostic := ""
var focus_id := ""
var preview_texture: ImageTexture
var preview_identity := {}
var _preview_loading := false
var _preview_worker: Thread
var _disposed := false
var _preview_serial := 0
var pending := false
var _native_load_ticket := {}
var _native_load_selection := {}
var _native_load_layer := {}

func _init(shell: RefCounted) -> void:
	_shell = weakref(shell)

func set_feedback(result: Dictionary, action := "") -> void:
	var shell: RefCounted = _shell.get_ref()
	feedback = preload("res://scripts/save/presentation.gd").outcome(result,shell.host.controller.providers.definitions,shell.host.controller.providers.presentation.locale,action)
	feedback_diagnostic = str(result.get("reason",""))
	if not result.get("warnings",[]).is_empty():
		feedback += " "+preload("res://scripts/save/presentation.gd").text(shell.host.controller.providers.definitions,shell.host.controller.providers.presentation.locale,"result.cleanup_pending","File cleanup is pending. Retry file cleanup.")
		feedback_diagnostic += " "+str(result.warnings[0])

func active() -> bool:
	var shell: RefCounted = _shell.get_ref()
	return not _disposed and shell != null and shell.windows.top().get("id") == window_id and shell.core.snapshot().session == session and shell.core.saves.storage.adapter.root == root

func open(requested_mode: String) -> Dictionary:
	var shell: RefCounted = _shell.get_ref()
	if not shell.quit_phase.is_empty(): return {"ok":false,"reason":"Shutdown is pending."}
	if active(): return {"ok":false,"reason":"The save picker is already open."}
	if requested_mode not in ["save","load"] or shell.core.busy() or shell.core.saves.pending(): return {"ok":false,"reason":"A session/save operation is active."}
	mode = requested_mode
	session = shell.core.snapshot().session
	if mode == "save" and (session.is_empty() or shell.core.snapshot().status != "alive"): return {"ok":false,"reason":"A living current character is required to save."}
	root = shell.core.saves.storage.adapter.root
	selection.clear()
	preview_texture = null; preview_identity.clear(); _preview_serial += 1
	prompt.clear()
	group = ""
	feedback = ""
	focus_id = ""
	pending = false
	var opened: Dictionary = shell.windows.open("save-picker",session)
	if opened.kind != "applied": return {"ok":false,"reason":"The picker could not acquire its input context."}
	window_id = opened.id
	refresh()
	return {"ok":true}

func refresh() -> void:
	if not active() or pending: return
	var shell: RefCounted = _shell.get_ref()
	var catalog: RefCounted = shell.core.saves.publication_catalog()
	listing = catalog.discover(window_id) if catalog != null else {"ok":false,"reason":"Save storage is unavailable. Retry or go back."}
	if not listing.ok:
		selection.clear()
		prompt.clear()
		shell.schedule_render()
		return
	var current: String = shell.core.saves.current_character()
	if mode == "save": listing.groups = listing.groups.filter(func(row: Dictionary): return row.character == current)
	if not session.is_empty() and not current.is_empty() and not listing.groups.any(func(row: Dictionary): return row.character == current):
		listing.groups.push_front({"character":current,"label":"Current character","slots":[],"current_empty":true})
	if group.is_empty():
		group = current if not session.is_empty() else ""
		if group.is_empty() and not listing.groups.is_empty(): group = listing.groups[0].character
	if not selection.is_empty():
		var found := row(selection.get("identity",{}))
		# Any intervening revision invalidates an outstanding confirmation. A plain
		# selected row may survive rename while keeping its exact generation.
		if found.is_empty():
			selection.clear()
			prompt.clear()
			set_feedback({"kind":"stale_selection"})
		else:
			if not prompt.is_empty() and found.revision != selection.revision:
				selection.clear()
				prompt.clear()
				set_feedback({"kind":"stale_confirmation"})
			else: selection = found.duplicate(true)
	preview_texture = null; preview_identity.clear(); _preview_serial += 1
	if not selection.is_empty(): _request_preview.call_deferred()
	shell.schedule_render()

func row(identity: Dictionary) -> Dictionary:
	if not listing.get("ok",false): return {}
	for character: Dictionary in listing.groups:
		for value: Dictionary in character.slots:
			if value.identity == identity: return value
	return {}

func choose(identity: Dictionary) -> void:
	if not active() or pending or not prompt.is_empty(): return
	selection = row(identity).duplicate(true)
	focus_id = "slot-"+Catalog.key(identity) if not selection.is_empty() else ""
	preview_texture = null; preview_identity.clear(); _preview_serial += 1
	_request_preview.call_deferred()
	_shell.get_ref().schedule_render()

func choose_group(character: String) -> void:
	if not active() or pending or not prompt.is_empty(): return
	group = character
	preview_texture = null; preview_identity.clear(); _preview_serial += 1
	selection.clear()
	_shell.get_ref().schedule_render()

func begin(action: String) -> void:
	if not active() or pending or not prompt.is_empty(): return
	feedback = ""
	if action == "new" and mode == "save":
		prompt = {"action":action,"identity":{},"revision":listing.get("revision","")}
		draft = ""
	elif action in ["overwrite","rename","delete"] and not selection.is_empty():
		prompt = {"action":action,"identity":selection.identity.duplicate(true),"revision":selection.revision,"metadata":selection.metadata.duplicate(true),"unknown_fields":selection.get("unknown_fields",[]).duplicate()}
		draft = str(selection.metadata.slot_name)
	else: return
	focus_id = "name" if action in ["new","rename"] else "cancel"
	_shell.get_ref().schedule_render()

func cancel_prompt() -> void:
	if not active() or pending: return
	prompt.clear()
	focus_id = "slot-"+Catalog.key(selection.identity) if not selection.is_empty() else "back"
	refresh()

func submit() -> void:
	if not active() or pending or prompt.is_empty(): return
	var shell: RefCounted = _shell.get_ref()
	var captured := prompt.duplicate(true)
	var label := draft
	var catalog: RefCounted = shell.core.saves.publication_catalog()
	# Refresh disk authority before acting, without retargeting captured input.
	var recovered: Dictionary = catalog.recover()
	if not recovered.ok: set_feedback(recovered); prompt.clear(); refresh(); return
	if catalog.revision() != captured.revision:
		selection.clear(); prompt.clear(); set_feedback({"kind":"stale_confirmation"}); refresh(); return
	pending = true
	shell.schedule_render()
	var result: Dictionary
	if captured.action in ["rename","delete"]:
		result = shell.core.saves.manage(captured.identity,captured.revision,captured.action,label)
	else:
		var allocated: Dictionary = shell.core.saves.new_target(label,captured.identity)
		result = await shell.core.saves.publish(shell.core.saves.save_request(allocated.target)) if allocated.ok else allocated
	if not active(): return
	pending = result.get("pending",false)
	set_feedback(result,captured.action)
	if pending: shell.schedule_render(); return
	if result.get("kind") == "invalid_label" or result.get("kind") == "invalid_target": shell.schedule_render(); return
	prompt.clear()
	if result.get("committed",false) and captured.action in ["new","overwrite"]:
		selection = {"identity":result.identity.duplicate(true)}
	if captured.action == "delete" and result.get("committed",false): selection.clear()
	focus_id = "slot-"+Catalog.key(selection.identity) if not selection.is_empty() else "back"
	refresh()

func load_selected(origin := "manual") -> Dictionary:
	if not active() or pending or not prompt.is_empty() or selection.is_empty(): return {"ok":false,"reason":"Select an available save first."}
	var shell: RefCounted = _shell.get_ref()
	var catalog: RefCounted = shell.core.saves.publication_catalog()
	var recovered: Dictionary = catalog.recover()
	if not recovered.ok: set_feedback(recovered); refresh(); return recovered
	var prepared: Dictionary = shell.core.saves.load_selection(selection.identity,selection.revision,origin)
	if not prepared.ok:
		set_feedback(prepared)
		if prepared.kind == "stale_target": selection.clear()
		refresh()
		return prepared
	var result: Dictionary = shell.request("load",prepared.selection)
	if result.get("kind") == "pending" and shell.core.busy() and shell.core.last_intent.get("selection") == prepared.selection:
		_native_load_ticket = shell.core.ticket().duplicate(true)
		_native_load_selection = prepared.selection.duplicate(true)
		_native_load_layer = {"id":window_id,"session":session}
	set_feedback(result)
	shell.schedule_render()
	return result

## The title picker has application scope and therefore survives retirement of
## an empty outgoing session. Consume only the picker that issued this load.
func prepare_native(owner: Object, packet: Dictionary) -> Dictionary:
	var shell: RefCounted = _shell.get_ref()
	if not shell.core.completion.participant_current(owner,packet,"ui"): return {"ok":false}
	# active() intentionally requires the originating session and is false in
	# the replacement. Layer identity, rather than active(), owns retirement.
	if not shell.windows.layers().any(func(layer): return layer.id == window_id): return {"ok":true}
	if mode != "load" or _native_load_ticket != shell.core._operation.get("native_original") or _native_load_selection != packet.selection: return {"ok":false,"reason":"An unrelated picker still owns the interface."}
	var closed: Dictionary = shell.windows.retire_layer(window_id,session)
	if closed.kind != "applied": return {"ok":false,"reason":"The load-owned picker could not retire."}
	window_id = ""; pending = false; prompt.clear()
	preview_texture = null; preview_identity.clear(); _preview_serial += 1
	_native_load_ticket.clear(); _native_load_selection.clear()
	_native_load_layer.clear()
	return {"ok":true}

func operation_finished(result: Dictionary = {}) -> void:
	var shell: RefCounted = _shell.get_ref()
	# A title picker has application scope and can outlive failed replacement
	# before UI completion. Retire only the exact issuing load's layer so it
	# cannot cover independent recovery or consume the next recovery request.
	if not _native_load_ticket.is_empty() and result.get("id") == _native_load_ticket.id and result.get("kind") == "Failed" and shell.core.snapshot().application == "recovery" and shell.core.snapshot().session.is_empty():
		var issuing_id: String = _native_load_layer.get("id","")
		var issuing_scope: String = _native_load_layer.get("session","")
		if issuing_id.is_empty(): return
		if shell.windows.layers().any(func(layer): return layer.id == issuing_id):
			var closed: Dictionary = shell.windows.retire_layer(issuing_id,issuing_scope)
			if closed.kind != "applied": return
		if window_id == issuing_id:
			window_id = ""; pending = false; prompt.clear()
			preview_texture = null; preview_identity.clear(); _preview_serial += 1
		_native_load_ticket.clear(); _native_load_selection.clear()
		_native_load_layer.clear()
		return
	if not active(): return
	pending = false
	if not result.is_empty(): set_feedback(result,str(prompt.get("action","")))
	prompt.clear()
	refresh()

func back() -> void:
	if not active() or pending: return
	if not _shell.get_ref().quit_phase.is_empty(): return
	if not prompt.is_empty(): cancel_prompt(); return
	_shell.get_ref().windows.close(window_id)
	window_id = ""
	preview_texture = null; preview_identity.clear(); _preview_serial += 1

func _request_preview() -> void:
	if _preview_loading: return # Coalesce rapid choices; keep one bounded reader.
	_preview_loading = true
	while active() and not selection.is_empty():
		var serial := _preview_serial
		var identity: Dictionary = selection.identity.duplicate(true)
		var revision: String = selection.revision
		var layer := window_id
		var selected_root := root
		var shell: RefCounted = _shell.get_ref()
		var catalog: RefCounted = shell.core.saves.publication_catalog()
		var selected: Dictionary = catalog.selected(identity,revision)
		if not selected.ok: break
		var job := preload("res://scripts/save/preview_job.gd").new()
		job.path = catalog.root.path_join(selected.reference.file); job.reference = selected.reference.duplicate(true)
		var worker := Thread.new()
		if worker.start(job.read) != OK: break
		_preview_worker = worker
		while worker.is_alive(): await Engine.get_main_loop().process_frame
		var value: Variant = worker.wait_to_finish() if worker.is_started() else {}
		_preview_worker = null
		if not active(): break
		if window_id != layer or root != selected_root: continue
		if serial != _preview_serial: continue
		if selection.get("identity") == identity and selection.get("revision") == revision and catalog.selected(identity,revision).get("ok",false) and value is Dictionary and value.get("identity") == identity:
			var image := Image.new()
			if image.load_png_from_buffer(value.png) == OK:
				preview_texture = ImageTexture.create_from_image(image); preview_identity = identity
			shell.schedule_render()
		break
	_preview_loading = false

func dispose() -> void:
	_disposed = true; _preview_serial += 1
	preview_texture = null; preview_identity.clear()
	if _preview_worker != null and _preview_worker.is_started(): _preview_worker.wait_to_finish()
	_preview_worker = null
