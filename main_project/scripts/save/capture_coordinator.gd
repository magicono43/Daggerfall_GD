extends RefCounted
## Production coordinator. Entry providers declare supported owner participants;
## the stock shell cannot supply absent native owners and explicitly rejects.
signal progress(value: Dictionary)
signal terminal(value: Dictionary)
signal cleanup_changed(value: Dictionary) # Housekeeping only; never a save outcome.
const Bundle = preload("res://scripts/save/generation_bundle.gd")
const Plain = preload("res://scripts/save/bounded_json.gd")
var _core: WeakRef
var storage: RefCounted
var _busy := false
var preview_view: WeakRef
var _held_capture := {} # Only the current detached capture and its own CORE token.
var _fence := {}
var _publication := {}
var _publication_target := {}
var _worker: Thread
var _notifying := false
var definitions: RefCounted
var _policy := preload("res://scripts/data/save_policy.gd").defaults()
var _policy_scope := ""
var _input_serial := 0
var restore: RefCounted

func activate_policy(scope: String) -> Dictionary:
	if not scope.is_empty() and _policy_scope == scope: return {"ok":true,"unchanged":true}
	var value := preload("res://scripts/data/save_policy.gd").defaults()
	if definitions != null:
		var resolved: Dictionary = definitions.query("save.policy","policies","native")
		if not resolved.ok: return resolved
		value = resolved.record.value
	var reason := preload("res://scripts/data/save_policy.gd").reason(value)
	if not reason.is_empty(): return fail("invalid_policy",reason)
	_policy = value.duplicate(true)
	_policy_scope = scope
	return {"ok":true}

func policy(scope: String) -> Dictionary:
	return _policy.duplicate(true) if scope == _policy_scope else preload("res://scripts/data/save_policy.gd").defaults()

func new_target(label: String, overwrite: Dictionary = {}) -> Dictionary:
	if pending() or _notifying: return fail("busy","A save operation is active.")
	var core: RefCounted = _core.get_ref()
	var catalog := publication_catalog()
	if core == null or catalog == null: return fail("storage_unavailable","No leased save catalog.")
	if not core.provider.has_method("save_target_context"): return fail("missing_required_owner","Native character capture is unavailable.")
	var context: Variant = core.provider.save_target_context()
	if not context is Dictionary or not context.get("identity") is Dictionary: return fail("missing_required_owner","A stable current character is required.")
	return catalog.allocate(str(context.identity.get("character","")),label,overwrite)

func save_request(target: Dictionary, mode := "manual") -> Dictionary:
	var core: RefCounted = _core.get_ref()
	_input_serial += 1
	return {"session":core.snapshot().session,"operation":"save-input-"+str(_input_serial),"mode":mode,"target":target.duplicate(true)}

func current_character() -> String:
	var core: RefCounted = _core.get_ref()
	if core == null or not core.provider.has_method("save_target_context"): return ""
	var context: Variant = core.provider.save_target_context()
	return str(context.get("identity",{}).get("character","")) if context is Dictionary else ""

func load_selection(identity: Dictionary, revision: String, origin := "manual") -> Dictionary:
	if origin not in ["manual","quick"] or pending() or _notifying: return fail("busy","A save operation is active or the load origin is invalid.")
	var catalog := publication_catalog()
	if catalog == null: return fail("storage_unavailable","No leased save catalog.")
	var selected: Dictionary = catalog.selected(identity,revision)
	if not selected.ok: return selected
	var selection := {"schema":"native-load-selection-v1","root":selected.root,"revision":selected.revision,"reference":selected.reference,"origin":origin}
	var checked := validate_load(selection)
	return {"ok":true,"selection":selection} if checked.ok else checked

func validate_load(selection: Dictionary, probe := true) -> Dictionary:
	var catalog := publication_catalog()
	if selection.size() != 5 or selection.get("schema") != "native-load-selection-v1" or selection.get("origin") not in ["manual","quick"] or not selection.get("reference") is Dictionary or not selection.get("revision") is String or catalog == null or storage.adapter.root != selection.get("root") or storage.context.get("root") != selection.root: return fail("stale_target","The exact native selection/root is unavailable. Select again.")
	var reference: Dictionary = selection.reference
	if not catalog.authority_current(): return fail("stale_target","Catalog authority changed or became inaccessible. Refresh and select again.")
	if not catalog.valid_reference(reference): return fail("invalid_target","A complete committed native reference is required.")
	if selection.origin == "quick":
		var core: RefCounted = _core.get_ref()
		if core == null or core.snapshot().status != "alive" or core.snapshot().session.is_empty(): return fail("missing_quicksave","Quickload requires the current living character.")
		var designated: Dictionary = catalog.designated(current_character())
		if not designated.ok or designated.reference.identity != reference.identity: return fail("stale_target","Quickload must capture the current character's designated generation.")
	var selected: Dictionary = catalog.selected(reference.identity,selection.revision)
	if not selected.ok or selected.reference != reference: return fail("stale_target","The committed selection changed. Refresh and select again.")
	var path: String = catalog.root.path_join(reference.file)
	var info: Dictionary = catalog.inspect(path)
	if not info.ok or info.detail != "file": return fail("unavailable_slot","The committed generation is missing or inaccessible.")
	if not probe: return {"ok":true} # Authority only; restore owns and validates its one bounded read.
	var inspected: Dictionary = preload("res://scripts/save/bundle_probe.gd").inspect_file(path,reference)
	return {"ok":true} if inspected.available else fail("unavailable_slot",inspected.reason)

func quick_target() -> Dictionary:
	if pending() or _notifying: return fail("busy","A save operation is active.")
	var catalog := publication_catalog()
	var character := current_character()
	if catalog == null or not Bundle.IDs.valid(character): return fail("missing_quicksave","There is no designated quicksave for the current character.")
	return catalog.designated(character)

func quicksave() -> Dictionary:
	if pending() or _notifying: return fail("busy","A save operation is active.")
	var core: RefCounted = _core.get_ref()
	var catalog := publication_catalog()
	if core == null or catalog == null or core.busy(): return fail("busy","A session/save operation is active.")
	var character := current_character()
	if not Bundle.IDs.valid(character): return fail("missing_required_owner","Native character capture is unavailable.")
	var q: Dictionary = catalog.quick_record(character)
	if q.is_empty(): return fail("recovery_required","Resolve save authority before quicksave.")
	var append: bool = policy(core.snapshot().session).quicksave == "append"
	var number: String = Bundle.IDs.successor(q.number) if append else q.number
	if number.is_empty(): return fail("sequence_exhausted","Quicksave numbering is exhausted.")
	var overwrite := {}
	var label := "Quicksave "+number if append else "Quicksave"
	if not append and q.slot != "0":
		var designated: Dictionary = catalog.designated(character)
		if not designated.ok: return designated
		overwrite = designated.reference.identity
		var previous_label: Variant = designated.reference.metadata.get("slot_name")
		label = str(previous_label) if catalog.label_valid(previous_label) else "Quicksave"
	var allocated: Dictionary = catalog.allocate(character,label,overwrite)
	if not allocated.ok: return allocated
	return await publish(save_request(allocated.target,"quick"),{"expected":q,"slot":allocated.target.identity.slot,"number":number})

func manage(identity: Dictionary, expected_revision: String, action: String, label := "") -> Dictionary:
	if pending() or _notifying: return fail("busy","A save operation is active.")
	var core: RefCounted = _core.get_ref()
	var catalog := publication_catalog()
	if core == null or core.busy() or catalog == null: return fail("busy","A session/save operation is active.")
	if action not in ["rename","delete"]: return fail("invalid_request","Choose rename or permanent delete.")
	var selected: Dictionary = catalog.selected(identity,expected_revision)
	if not selected.ok: return selected
	if not storage.adapter.begin_save_work(self): return fail("busy","Storage mutation is already active.")
	_input_serial += 1
	var request := {"session":core.snapshot().session,"operation":"manage-"+str(_input_serial),"mode":action,"target":{"identity":identity.duplicate(true)}}
	_publication = {"request":request,"root":storage.adapter.root,"catalog":catalog,"storage":storage,"adapter":storage.adapter,"management":true,"before":expected_revision,"label":label}
	_notify("committing")
	if storage != _publication.storage or storage.adapter.root != _publication.root or storage.context.get("root") != _publication.root or core.snapshot().session != request.session:
		return _finish_publication(fail("stale_context","The originating session or leased root changed before management."))
	var result: Dictionary = catalog.manage(identity,expected_revision,action,label)
	if not catalog.ready:
		_publication["awaiting_recovery"] = true
		result["pending"] = true
		result.erase("committed")
		_notify("recovery_required")
		return result
	return _finish_publication(result)

func dispose() -> bool:
	# CORE's graceful shutdown waits for pending work. Never release a live or
	# uncertain publication merely to tear down subscriptions.
	if pending() or _notifying or _busy or restore.busy(): return false
	restore.dispose()
	for event: Signal in [progress,terminal,cleanup_changed]:
		for connection: Dictionary in event.get_connections(): event.disconnect(connection.callable)
	_held_capture.clear()
	_publication_target.clear()
	storage = null
	definitions = null
	return true

func pending() -> bool:
	return not _publication.is_empty()

func publishing_quicksave() -> bool:
	return pending() and _publication.request.mode == "quick"

func publication_state() -> Dictionary:
	if not pending(): return {"pending":false}
	return {"pending":true,"session":_publication.request.session,"operation":_publication.request.operation,"phase":_publication.get("phase","capturing"),"recovery_required":_publication.get("awaiting_recovery",false)}

func target_context(provider: RefCounted) -> Variant:
	if not _publication_target.is_empty(): return _publication_target.duplicate(true)
	return provider.save_target_context()

func publication_catalog() -> RefCounted:
	return storage.publication if storage != null else null

func reserve(identity: Dictionary, revision: String, previous: String, label: String) -> Dictionary:
	if pending() or _notifying: return fail("busy","Another save publication/notification is active.")
	var core: RefCounted = _core.get_ref()
	if core == null: return fail("stale_session","The originating CORE lifetime has ended.")
	if storage == null or storage.publication == null or not core.provider.has_method("save_target_context"): return fail("missing_required_owner","A leased catalog and CHAR target identity are required.")
	var original_storage: RefCounted = storage
	var original_provider: RefCounted = core.provider
	var scope: String = core.snapshot().session
	var catalog: RefCounted = original_storage.publication
	var source: Variant = original_provider.save_target_context()
	if pending(): return fail("busy","Publication began during target projection.")
	if storage != original_storage or storage.publication!=catalog or core.provider != original_provider or core.snapshot().session!=scope: return fail("stale_context","Storage/character provider changed during target projection.")
	if not source is Dictionary or not source.get("identity") is Dictionary or source.identity.get("character") != identity.get("character"): return fail("character_mismatch","CHAR's current stable character must identify the save target.")
	return storage.publication.target(identity,revision,previous,label)

func _notify(phase: String) -> void:
	_publication["phase"] = phase
	var value := {"session":_publication.request.session,"operation":_publication.request.operation,"kind":phase,"committed":false}
	if _publication.has("metadata"): value["metadata"] = _publication.metadata.duplicate(true)
	_notifying = true
	progress.emit(value)
	_notifying = false

func _origin_current() -> bool:
	var core: RefCounted = _core.get_ref()
	if core == null or core.provider != _publication.provider or storage!=_publication.storage or storage.adapter!=_publication.adapter or not storage.adapter.owns_save_work(self): return false
	var character: Variant = core.provider.save_target_context()
	if core.provider!=_publication.provider or storage!=_publication.storage or storage.adapter!=_publication.adapter or not _publication.adapter.owns_save_work(self): return false
	return character is Dictionary and character.get("identity") is Dictionary and character.identity.get("character") == _publication.request.target.identity.character and core.snapshot().session == _publication.request.session and core.snapshot().ready and core.snapshot().status == "alive" and core.gates.safe and not core.busy() and storage == _publication.storage and storage.adapter.root == _publication.root and storage.context.get("root") == _publication.root and storage.publication == _publication.catalog and core.items.definitions.content_ticket() == _publication.content_ticket

func _finish_publication(result: Dictionary) -> Dictionary:
	_publication["finishing"] = true
	var catalog: RefCounted = _publication.catalog
	var cleanup: Dictionary = catalog.settle() if catalog.ready else {"ok":false,"reason":"Recovery remains required."}
	result["warnings"] = [] if cleanup.ok else [cleanup.reason]
	result["session"] = _publication.request.session
	result["operation"] = _publication.request.operation
	result["identity"] = _publication.request.target.identity.duplicate(true)
	result["committed"] = result.get("committed",false)
	result["preview_evidence"] = _publication.get("preview_evidence",{}).duplicate(true)
	terminal.emit(result.duplicate(true))
	_publication.adapter.end_save_work(self)
	_publication.clear()
	_publication_target.clear()
	return result

func _run_worker(job: RefCounted, method: String) -> Dictionary:
	_worker = Thread.new()
	var started := _worker.start(Callable(job,method))
	if started != OK: _worker = null; return fail("worker_failed","Isolated save worker could not start.")
	while _worker.is_alive(): await Engine.get_main_loop().process_frame
	var result: Variant = _worker.wait_to_finish()
	_worker = null
	if not result is Dictionary or typeof(result.get("ok")) != TYPE_BOOL: return fail("worker_failed","Isolated save work did not return a complete result; the previous catalog remains selected.")
	return result

func publish(request: Dictionary, quick: Dictionary = {}) -> Dictionary:
	if not Thread.is_main_thread(): return fail("wrong_thread","SAVE publication admission requires the owning thread.")
	if pending() or _notifying: return fail("busy","Another save publication/recovery/notification is active.")
	if not Plain.plain(request) or request.size() != 4 or not request.get("target") is Dictionary or not request.get("session") is String or not request.get("operation") is String or request.operation.is_empty() or request.operation.length()>128 or request.get("mode") not in ["manual","quick"] or not Plain.plain(quick): return fail("invalid_request","Exact scoped capture/publication request required.")
	request = request.duplicate(true)
	quick = quick.duplicate(true)
	if request.mode == "manual" and not quick.is_empty(): return fail("invalid_request","Manual publication cannot change quicksave designation.")
	var t: Dictionary = request.target
	if t.size() != 5 or not Bundle.identity(t.get("identity")) or not t.get("catalog_revision") is String or not t.get("expected_generation") is String or not t.get("slot_name") is String: return fail("invalid_target","Exact SAVE target required.")
	var catalog := publication_catalog()
	if catalog == null: return fail("storage_unavailable","No active leased save catalog.")
	if not catalog.ready:
		var recovered: Dictionary = catalog.recover()
		if not recovered.ok: return recovered
	var reservation := reserve(t.identity,t.catalog_revision,t.expected_generation,t.slot_name)
	if not reservation.ok: return reservation
	if reservation.target != t: return fail("stale_target","The reserved root/target changed.")
	var core: RefCounted = _core.get_ref()
	if core == null: return fail("stale_session","The originating CORE lifetime has ended.")
	if not storage.adapter.begin_save_work(self): return fail("busy","Storage lease is held by another publication.")
	_publication = {"request":request.duplicate(true),"root":storage.adapter.root,"catalog":catalog,"storage":storage,"adapter":storage.adapter,"provider":core.provider,"content_ticket":core.items.definitions.content_ticket()}
	_publication_target = t.duplicate(true)
	_notify("capturing")
	if not _origin_current(): return _finish_publication(fail("stale_session","The ready originating session/root changed before capture."))
	var eligibility := _admission(core,request.session)
	if eligibility.get("defer",false):
		var original_policy := policy(request.session)
		_notify("quest_deferred")
		# Leave the current owner stack before taking a fence. One continuation,
		# no simulation hold, no retry loop and no new slot allocation.
		await Engine.get_main_loop().process_frame
		if _publication.get("cancelled",false):
			return _finish_publication(fail("cancelled_save","Save cancelled."))
		if not _origin_current() or original_policy!=policy(request.session):
			return _finish_publication(fail("stale_session","The deferred save origin or policy changed."))
		var valid: Dictionary = catalog.target(t.identity,t.catalog_revision,t.expected_generation,t.slot_name)
		if valid.get("target")!=t or (request.mode=="quick" and catalog.quick_record(t.identity.character)!=quick.get("expected")):
			return _finish_publication(fail("stale_target","The deferred target changed."))
		_notify("capturing")
		if not _origin_current(): return _finish_publication(fail("stale_session","Deferred save scope retired."))
	elif not eligibility.ok: return _finish_publication(eligibility)
	var captured := await capture_with_preview(request)
	if not captured.ok: return _finish_publication(captured)
	_publication["metadata"] = captured.snapshot.metadata.duplicate(true)
	_notify("encoding")
	var job := preload("res://scripts/save/publication_job.gd").new()
	job.snapshot = captured.snapshot.duplicate(true)
	job.preview = captured.preview.duplicate(true) if captured.preview is Dictionary else {}
	_publication["preview_evidence"] = captured.get("preview_evidence",{}).duplicate(true)
	var encoded: Dictionary = await _run_worker(job,"encode")
	if not encoded.ok: return _finish_publication(encoded)
	if not _origin_current(): return _finish_publication(fail("stale_session","Originating session/root retired before staging."))
	var prepared: Dictionary = catalog.prepare(t,encoded,quick.duplicate(true))
	if not prepared.ok:
		if not catalog.ready:
			_publication["awaiting_recovery"] = true
			prepared["pending"] = true
			prepared.erase("committed")
			_notify("recovery_required")
			return prepared
		return _finish_publication(prepared)
	_notify("staging")
	if not _origin_current(): return _finish_publication(fail("stale_session","Originating session/root retired before candidate staging."))
	job.bytes = encoded.bytes
	job.path = prepared.path
	job.fault = str(_publication.storage.adapter.faults.get("save_candidate",""))
	var staged: Dictionary = await _run_worker(job,"stage")
	if not staged.ok: return _finish_publication(staged)
	catalog.point("candidate_validated")
	if not _origin_current(): return _finish_publication(fail("stale_session","Originating session/root retired before commitment."))
	_notify("committing")
	# Observer callbacks may retire a scope; check after the progress boundary too.
	if not _origin_current(): return _finish_publication(fail("stale_session","Originating scope changed before commitment."))
	var result: Dictionary = catalog.commit(t)
	if not catalog.ready:
		_publication["awaiting_recovery"] = true
		result["pending"] = true
		result.erase("committed")
		_notify("recovery_required")
		return result
	return _finish_publication(result)

func retry_recovery() -> Dictionary:
	if not pending(): return fail("no_pending_publication","No uncertain publication is pending.")
	if _notifying or not _publication.get("awaiting_recovery",false) or _publication.get("finishing",false) or _worker != null: return fail("busy","Publication work and notification must settle before uncertain commitment recovery may run.")
	var catalog: RefCounted = _publication.catalog
	var result: Dictionary = catalog.recover(true)
	if not result.ok: return result
	var witness: Dictionary = catalog.witness
	var matches_operation: bool = witness.get("candidate",{}).get("identity",{}) == _publication.request.target.identity
	if _publication.get("management",false):
		var identity: Dictionary = _publication.request.target.identity
		var key: String = catalog.key(identity)
		var old_reference: Dictionary = witness.get("old",{}).get("slots",{}).get(key,{})
		matches_operation = witness.get("old",{}).get("revision") == _publication.before and witness.get("candidate") == {} and old_reference.get("identity") == identity
		if _publication.request.mode == "delete": matches_operation = matches_operation and not witness.get("next",{}).get("slots",{}).has(key)
		else:
			var next_reference: Dictionary = witness.get("next",{}).get("slots",{}).get(key,{})
			matches_operation = matches_operation and next_reference.get("identity") == identity and next_reference.get("metadata",{}).get("slot_name") is String and next_reference.metadata.slot_name == _publication.label
	var committed: bool = not witness.is_empty() and catalog.catalog == witness.next and matches_operation
	return _finish_publication({"ok":committed,"kind":"committed" if committed else "publication_failed","committed":committed,"reason":"Save commitment recovered." if committed else "The requested change was not committed. Refresh and use fresh input."})

func retry_cleanup() -> Dictionary:
	if pending() or _notifying: return fail("busy","Resolve active publication/notification first.")
	var catalog := publication_catalog()
	if catalog == null: return fail("storage_unavailable","No leased save catalog.")
	var original_storage: RefCounted = storage
	var root: String = original_storage.adapter.root
	if not original_storage.adapter.begin_save_work(self): return fail("busy","Storage mutation is already active.")
	_notifying = true
	var result: Dictionary = catalog.cleanup()
	result["root"] = root
	result["kind"] = "cleanup_complete" if result.ok else result.get("kind","cleanup_pending")
	result["reason"] = "Save file cleanup complete." if result.ok else result.reason
	cleanup_changed.emit(result.duplicate(true))
	_notifying = false
	original_storage.adapter.end_save_work(self)
	return result

func _init(core: RefCounted) -> void:
	_core = weakref(core)
	restore = preload("res://scripts/save/restore_preflight.gd").new(core,self)


func fail(kind: String, reason: String) -> Dictionary:
	return {"ok":false,"kind":kind,"reason":reason,"committed":false}

func current(core: RefCounted, origin: Dictionary, target: Dictionary, provider: RefCounted, root: String, ticket: int) -> bool:
	# Invoke the entry's read-only target projection before checking CORE/DATA,
	# so even an ill-behaved callback cannot hide context retirement.
	var projected: Variant = target_context(provider)
	if _fence.is_empty() or storage!=_fence.storage or storage.adapter!=_fence.adapter or core.items.definitions!=_fence.definitions: return false
	if _fence.catalog!=null:
		if storage.publication!=_fence.catalog or not storage.adapter.owns_save_work(self): return false
		var source: Variant = provider.save_target_context()
		if storage!=_fence.storage or storage.adapter!=_fence.adapter or storage.publication!=_fence.catalog or core.items.definitions!=_fence.definitions or not storage.adapter.owns_save_work(self): return false
		if not source is Dictionary or not source.get("identity") is Dictionary or source.identity.get("character")!=target.identity.character: return false
		if _fence.catalog.target(target.identity,target.catalog_revision,target.expected_generation,target.slot_name).get("target")!=target: return false
	return projected == target and core.provider == provider and core.snapshot() == origin and core.gates.safe and not core.gates.blocked("save") and storage != null and storage.context.get("root") == root and storage.adapter.root == root and core.items.definitions.content_ticket() == ticket

func contracts(profile: Dictionary, core: RefCounted, clock: Dictionary) -> Dictionary:
	var compatible: String = clock.get("compatibility","")
	var result := {"base/item":{"schema":"item-state-v2","required":true,"validate":core.items.persistence.validate_payload},"base/time":{"schema":"calendar-clock-json-v1","required":true,"validate":func(payload: Dictionary): return core.calendar.validate_payload(payload,compatible)}}
	for id in profile:
		var declaration: Dictionary = profile[id]
		result[id] = {"schema":declaration.schema,"required":declaration.required,"recovery":declaration.recovery,"validate":Callable(declaration.owner,"save_validate")}
	return result

func cancel_deferred(session: String, operation: String) -> bool:
	if _publication.get("phase")!="quest_deferred" or _publication.get("cancelled",false): return false
	if session!=_publication.request.session or operation!=_publication.request.operation: return false
	_publication.cancelled = true
	return true

func _admission(core: RefCounted, session: String) -> Dictionary:
	if core.busy() or core._save_capture or core.gates.blocked("save") or core.gates.session!=session or not core.gates.ready or not core.gates.safe or core.snapshot().status!="alive":
		return fail("unsettled","A ready living settled session is required for capture.")
	if core.conversation.busy() or core.placed_people.guild.opened() or not core.placed_people._choice.is_empty():
		return fail("unsettled","Finish speaking before saving.").merged({"blocker":"conversation"})
	if core.factions.native_busy():
		return fail("unsettled","Standing requires settled delivery and supported reaction sources.").merged({"blocker":"standing"})
	if core.quests.has_native_state():
		if core.provider.get_script()==null or core.provider.get_script().resource_path!="res://scripts/session/m2_entry_provider.gd":
			return fail("unsupported_reconstruction","This provider cannot restore quest work.")
		return core.quests.persistence.collection_boundary(session)
	return {"ok":true}

func _begin_capture(request: Dictionary) -> Dictionary:
	if not Thread.is_main_thread(): return fail("wrong_thread","Capture requires the owning main thread.")
	if _notifying: return fail("busy","Publication notification cannot admit another capture.")
	if pending() and request != _publication.request: return fail("busy","A publication already owns capture/staging.")
	if _busy: return fail("busy","Another capture is active.")
	if not Plain.plain(request) or request.size() != 4 or request.get("mode") not in ["manual","quick"] or not request.get("session") is String or not request.get("operation") is String or request.operation.is_empty() or request.operation.length() > 128 or not request.get("target") is Dictionary: return fail("invalid_request","Scoped operation and exact target context required.")
	request = request.duplicate(true)
	var core: RefCounted = _core.get_ref()
	if core == null: return fail("stale_session","The originating CORE lifetime has ended.")
	var origin: Dictionary = core.snapshot()
	if request.session != origin.session: return fail("stale_session","The originating session retired.")
	if storage == null or storage.context.is_empty() or storage.adapter.root != storage.context.get("root"): return fail("storage_unavailable","Active leased storage required.")
	var provider: RefCounted = core.provider
	if not provider.has_method("save_target_context") or not provider.has_method("save_capture_profile") or not provider.has_method("save_capture_boundary"): return fail("missing_required_owner","Native owner capture participants are unavailable in this entry mode.")
	return _prepare_collection(core,origin,provider,request)

func _prepare_collection(core: RefCounted, origin: Dictionary, provider: RefCounted, request: Dictionary) -> Dictionary:
	if _busy or not _held_capture.is_empty(): return fail("busy","Another capture owns the hold.")
	if core!=_core.get_ref() or core.provider!=provider or request.session!=origin.session or core.snapshot()!=origin:
		return fail("stale_context","Capture origin has retired.")
	var eligible := _admission(core,request.session)
	if not eligible.ok: return eligible
	_busy = true
	# A real entry may deliver already-performed owner work before capture's
	# settled fence. It cannot admit new simulation or release another hold.
	if provider.has_method("save_prepare_capture"):
		if not preload("res://scripts/item/accounting.gd").signature(provider,"save_prepare_capture",1,TYPE_DICTIONARY):
			_busy = false
			return fail("invalid_participant","Typed owner capture preparation required.")
		var prepared: Variant = provider.save_prepare_capture({"session":request.session})
		if not prepared is Dictionary or prepared.get("ok") != true or core.provider != provider or core.snapshot() != origin or storage==null or storage.adapter.root != storage.context.get("root"):
			_busy = false
			return fail("unsettled",("Required performed owner work could not settle before capture: "+str(prepared.get("reason","context retired") if prepared is Dictionary else "invalid provider result")).left(2048))
	var boundary := _admission(core,request.session)
	if not boundary.ok:
		_busy = false
		return boundary
	return _collect(core,origin,provider,request)

# Collection has no publication authority. DEV-014 can inspect a privately
# reserved candidate under this same lease and hold, without entering publish.
func _collect(core: RefCounted, origin: Dictionary, provider: RefCounted, request: Dictionary) -> Dictionary:
	if core!=_core.get_ref() or core.provider!=provider or request.session!=origin.session or core.snapshot()!=origin:
		_busy = false
		return fail("stale_context","Capture origin has retired.")
	var hold: Dictionary = core.begin_save_capture(self,request.session)
	if not hold.ok: _busy = false; return hold
	_fence = {"storage":storage,"adapter":storage.adapter,"definitions":core.items.definitions,
		"catalog":storage.publication if not _publication_target.is_empty() else null}
	var result := _capture(core,origin,provider,request)
	result["context"] = request.duplicate(true)
	result["committed"] = false
	_held_capture = {"core":core,"origin":origin,"provider":provider,"request":request,"token":hold.token,"coherence":result.get("_coherence",{})}
	result.erase("_coherence")
	return result

func _finish_capture(result: Dictionary) -> Dictionary:
	var held := _held_capture
	_held_capture = {}
	_fence = {}
	if not held.is_empty(): held.core.end_save_capture(self,held.token)
	_busy = false
	if result.has("context"):
		progress.emit({"operation":result.context.operation,"session":result.context.session,"kind":result.get("kind","rejected"),"reason":result.get("reason","Snapshot captured; not yet committed."),"committed":false})
	return result

func capture(request: Dictionary) -> Dictionary:
	if _busy: return fail("busy","Another capture owns the hold.")
	var result := _begin_capture(request)
	return _finish_capture(result) if not _held_capture.is_empty() else result

func capture_with_preview(request: Dictionary) -> Dictionary:
	if _busy: return fail("busy","Another capture owns the hold.")
	var result := _begin_capture(request)
	if _held_capture.is_empty(): return result
	if result.ok and preview_view != null and is_instance_valid(preview_view.get_ref()):
		var held := _held_capture
		var digest := Bundle.digest(Bundle.json_bytes(result.snapshot))
		var guard := func():
			if _held_capture != held: return false
			var c: Dictionary = held.coherence
			if not current(held.core,held.origin,c.target,held.provider,c.root,c.ticket) or held.core.calendar.capture_payload() != c.clock or held.core.items.persistence.capture_revision() != c.item_revision: return false
			for id in c.profile:
				if c.profile[id].owner.save_revision(held.request.session) != c.revisions[id]: return false
			return true
		var preview: Dictionary = await preview_view.get_ref().capture_world({"identity":result.snapshot.identity,"session":request.session,"snapshot_sha256":digest,"content":held.core.items.definitions.content_ticket()},guard)
		result["preview_state"] = preview.get("kind","placeholder")
		result["preview_evidence"] = preview.get("evidence",{})
		if preview.get("ok",false): result.preview = preview.payload
		# Optional image failure is recoverable. Required owner/context failure is not.
		if not guard.call(): result = fail("stale_context","Owner capture changed during render/readback.").merged({"context":request})
	return _finish_capture(result)

# Only these required native owners can supply an intermediate record.
# Standalone checkpoints and replacement scripts retain their own checks.
# SAVE validates every assembled original and normalized record below.
const COLLECTORS := {
	"base/character":"res://scripts/char/native_persistence.gd",
	"base/item":"res://scripts/item/persistence.gd",
	"base/npc":"res://scripts/npc/native_persistence.gd",
	"base/world":"res://scripts/world/local_session.gd",
}

static func native_collector(id: String, owner: Object) -> bool:
	if not COLLECTORS.has(id): return false
	var script: Script = owner.get_script()
	if script == null or script.resource_path != COLLECTORS[id]: return false
	return id != "base/character" or owner.can_collect_for_save()

func _capture(core: RefCounted, origin: Dictionary, provider: RefCounted, request: Dictionary) -> Dictionary:
	if not core._save_capture or _fence.is_empty() or not _busy: return fail("unsettled","Missing capture fence.")
	var root: String = storage.context.root
	var ticket: int = core.items.definitions.content_ticket()
	var target: Variant = target_context(provider)
	if not target is Dictionary or not Plain.plain(target) or target.size() != 5 or not Bundle.identity(target.get("identity")) or not target.get("slot_name") is String or target.slot_name.length() > 256 or not target.get("catalog_revision") is String or not Bundle.IDs.valid(target.catalog_revision,true) or not target.get("expected_generation") is String or not Bundle.IDs.valid(target.expected_generation,true) or target.get("root") != root or target != request.target: return fail("stale_target","The stable target/storage context changed or is invalid.")
	target = target.duplicate(true)
	var boundary: Variant = provider.save_capture_boundary(request.session)
	if not boundary is Dictionary or boundary != {"ok":true,"phase":"settled-owner-boundary-v1"}:
		var reason := "Entry owner cannot attest a complete settled capture phase."
		if boundary is Dictionary and boundary.get("ok") == false and boundary.get("reason") is String and not boundary.reason.is_empty() and boundary.reason.length() <= 4096: reason += " "+boundary.reason
		return fail("unsettled",reason)
	if not current(core,origin,target,provider,root,ticket): return fail("stale_context","Capture context changed during admission.")
	var profile: Variant = provider.save_capture_profile(request.session)
	if not profile is Dictionary or profile.size() > 120: return fail("missing_required_owner","Explicit bounded owner capture profile required.")
	profile = profile.duplicate(true)
	if profile.has(core.notebook.RECORD) or core.quests.has_native_state():
		var quest: Variant = profile.get(Bundle.QUEST)
		if not quest is Dictionary or quest.get("required")!=true or quest.get("owner")!=core.quests.persistence:
			return fail("missing_required_owner","Required native QUEST participant unavailable.")
	for id in ["base/character","base/movement","base/world","base/rules"]:
		if not profile.has(id): return fail("missing_required_owner","Missing native participant: "+id)
	for id in profile:
		var d: Variant = profile[id]
		if not Bundle.record_id(id) or id in ["base/item","base/time"] or not d is Dictionary or d.size() != 5 or not d.get("schema") is String or d.schema.is_empty() or d.schema.length() > 128 or not d.get("required") is bool or not d.get("recovery") is String or d.recovery.length() > 128 or not d.get("owner") is Object or not is_instance_valid(d.owner) or not d.get("metadata") is bool: return fail("invalid_participant","Invalid scoped owner declaration.")
		for method in ["save_capture","save_validate","save_revision"]:
			if not d.owner.has_method(method): return fail("missing_required_owner","Participant interface unavailable: "+id)
		if id in Bundle.MANDATORY and not d.required: return fail("missing_required_owner","Base participant must be required: "+id)
	var revisions := {}
	for id in profile:
		revisions[id] = profile[id].owner.save_revision(request.session)
		if not revisions[id] is String: return fail("unsettled","A stable owner revision is required.")
	var clock: Dictionary = core.calendar.capture_payload()
	if not clock.ok: return fail("unsupported_time_capture",clock.get("reason","Clock is unsettled."))
	var items: RefCounted = core.items.persistence
	var native: bool = native_collector("base/item",items) and items.native.profile_current(profile)
	var collected := {}
	var item: Dictionary = items.collect_for_save(provider,request.session) if native else items.capture(provider,request.session,[],profile)
	if not item.ok: return item
	var records := {"base/item":{"schema":"item-state-v2","required":true,"recovery":"","payload":item.payload},"base/time":{"schema":"calendar-clock-json-v1","required":true,"recovery":"","payload":clock.payload}}
	var labels := {"slot_name":target.slot_name}
	var disclosures := []
	for id in profile:
		var d: Dictionary = profile[id]
		var captured: Variant
		if native and d.required and native_collector(id,d.owner):
			collected[id] = true
			captured = d.owner.collect_for_save(provider,request.session)
		else:
			captured = d.owner.save_capture({"session":request.session,"identity":target.identity.duplicate(true)})
		if not captured is Dictionary or typeof(captured.get("ok")) != TYPE_BOOL or not captured.ok or not captured.get("payload") is Dictionary or not Plain.plain(captured.payload):
			if d.required or d.recovery.is_empty(): return fail("required_capture_failed",("Participant capture rejected: "+id+". "+str(captured.get("reason","") if captured is Dictionary else "Invalid owner result.")).left(2048))
			records[id] = {"schema":d.schema,"required":false,"recovery":d.recovery,"payload":null}
			disclosures.append({"participant":id,"policy":d.recovery,"reason":"capture_unavailable"})
			continue
		records[id] = {"schema":d.schema,"required":d.required,"recovery":d.recovery,"payload":captured.payload.duplicate(true)}
		if d.metadata:
			if id not in ["base/character","base/world"] or not captured.get("labels") is Dictionary or not Plain.plain(captured.labels): return fail("invalid_metadata","Metadata must be supplied by its character/world owner.")
			for field in captured.labels:
				if (id == "base/character" and field != "character_name") or (id == "base/world" and field != "known_location"): return fail("invalid_metadata","Foreign metadata authority.")
			labels.merge(captured.labels,true)
	if not current(core,origin,target,provider,root,ticket) or core.calendar.capture_payload() != clock: return fail("stale_context","Capture context changed during owner callbacks.")
	for id in profile:
		if profile[id].owner.save_revision(request.session) != revisions[id]: return fail("unsettled","An owner changed during capture: "+id)
	if core.items.persistence.capture_revision() != item.revision: return fail("unsettled","ITEM changed during another owner's capture.")
	labels["utc_unix_ms"] = str(int(Time.get_unix_time_from_system()*1000.0))
	labels["game_clock"] = clock.payload.duplicate(true)
	var snapshot := {"identity":target.identity.duplicate(true),"metadata":labels,"compatibility":item.payload.compatibility.duplicate(true),"records":records}
	if not Bundle.metadata(labels): return fail("invalid_snapshot","Character/world labels or captured clock metadata are invalid.")
	if not Plain.plain(snapshot):
		var invalid := []
		for field in snapshot:
			if not Plain.plain(snapshot[field]): invalid.append(field)
		return fail("invalid_snapshot","Non-plain snapshot fields: "+str(invalid))
	# Validate on owner thread while still held. Encoding later uses only this
	# detached data; no worker or scene access is introduced by this increment.
	var validation := contracts(profile,core,clock.payload)
	for id in records:
		if records[id].payload == null: continue # Explicit optional omission above.
		var validate: Callable = validation[id].validate
		if collected.has(id) and id == "base/world" and profile[id].owner == core.world:
			validate = core.world.capture_validator()
		var checked: Variant = validate.call(records[id].payload.duplicate(true))
		if not checked is Dictionary or typeof(checked.get("ok")) != TYPE_BOOL or not checked.ok:
			# Preserve native checkpoint failure kinds at the original check.
			if checked is Dictionary and checked.get("ok") == false:
				if native and id == "base/item": return checked
				if collected.has(id): return fail("required_capture_failed",("Participant capture rejected: "+id+". "+str(checked.get("reason",""))).left(2048))
			return fail("invalid_payload",("Owner validation failed: "+id+" "+str(checked.get("reason","") if checked is Dictionary else "")).left(2048))
		# Validate the actual JSON numeric/type projection on the owner thread too.
		# Worker attestation proves byte equality, not that a float-only schema
		# accepts an integral JSON number normalized to an int by the reader.
		# Plain.decode applies this same projection. Keep JSON encoding/parsing
		# on the isolated worker rather than repeating it during the capture hold.
		var canonical: Variant = Plain.normalize(records[id].payload.duplicate(true))
		var transported: Variant = validate.call(canonical)
		if not transported is Dictionary or typeof(transported.get("ok")) != TYPE_BOOL or not transported.ok: return fail("invalid_payload",("Owner rejects its canonical JSON payload: "+id+" "+str(transported.get("reason","") if transported is Dictionary else "")).left(2048))
	var payloads := {}
	for id in records:
		if records[id].payload != null: payloads[id] = records[id].payload
	var links := Bundle.link_reader(payloads)
	for id in profile:
		if not payloads.has(id) or not profile[id].owner.has_method("save_validate_links"): continue
		if not preload("res://scripts/item/accounting.gd").signature(profile[id].owner,"save_validate_links",1,TYPE_DICTIONARY): return fail("invalid_participant","Invalid native cross-owner validator: "+id)
		var linked: Variant = profile[id].owner.save_validate_links(links.call(id,profile[id].owner))
		if not linked is Dictionary or linked.get("ok") != true: return fail("invalid_owner_links",("Native owner facts do not agree: "+id+" "+str(linked.get("reason","") if linked is Dictionary else "")).left(2048))
	if not current(core,origin,target,provider,root,ticket) or core.calendar.capture_payload() != clock: return fail("stale_context","Capture validation retired its context.")
	for id in profile:
		if profile[id].owner.save_revision(request.session) != revisions[id]: return fail("unsettled","An owner changed during validation: "+id)
	if core.items.persistence.capture_revision() != item.revision: return fail("unsettled","ITEM changed during another owner's validation.")
	return {"ok":true,"kind":"captured_candidate","committed":false,"snapshot":snapshot,"preview":PackedByteArray(),"preview_state":"placeholder","target":target.duplicate(true),"disclosures":disclosures,"_coherence":{"target":target,"root":root,"ticket":ticket,"clock":clock,"profile":profile,"revisions":revisions,"item_revision":item.revision}}
