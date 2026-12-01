extends RefCounted
## Production coordinator. Entry providers declare supported owner participants;
## the stock shell cannot supply absent native owners and explicitly rejects.
signal progress(value: Dictionary)
const Bundle = preload("res://scripts/save/generation_bundle.gd")
const Plain = preload("res://scripts/save/bounded_json.gd")
var _core: WeakRef
var storage: RefCounted
var _busy := false
var _used := {}

func _init(core: RefCounted) -> void:
	_core = weakref(core)
	core.retiring.connect(func(_scope: String): _used.clear())

func fail(kind: String, reason: String) -> Dictionary:
	return {"ok":false,"kind":kind,"reason":reason,"committed":false}

func current(core: RefCounted, origin: Dictionary, target: Dictionary, provider: RefCounted, root: String, ticket: int) -> bool:
	# Invoke the entry's read-only target projection before checking CORE/DATA,
	# so even an ill-behaved callback cannot hide context retirement.
	var projected: Variant = provider.save_target_context()
	return projected == target and core.provider == provider and core.snapshot() == origin and core.gates.safe and not core.gates.blocked("save") and storage != null and storage.context.get("root") == root and storage.adapter.root == root and core.items.definitions.content_ticket() == ticket

func contracts(profile: Dictionary, core: RefCounted, clock: Dictionary) -> Dictionary:
	var compatible: String = clock.get("compatibility","")
	var result := {"base/item":{"schema":"item-state-v1","required":true,"validate":core.items.persistence.validate_payload},"base/time":{"schema":"calendar-clock-json-v1","required":true,"validate":func(payload: Dictionary): return core.calendar.validate_payload(payload,compatible)}}
	for id in profile:
		var declaration: Dictionary = profile[id]
		result[id] = {"schema":declaration.schema,"required":declaration.required,"recovery":declaration.recovery,"validate":Callable(declaration.owner,"save_validate")}
	return result

func capture(request: Dictionary) -> Dictionary:
	if not Thread.is_main_thread(): return fail("wrong_thread","Capture requires the owning main thread.")
	if _busy: return fail("busy","Another capture is active.")
	if not Plain.plain(request) or request.size() != 4 or request.get("mode") not in ["manual","quick"] or not request.get("session") is String or not request.get("operation") is String or request.operation.is_empty() or request.operation.length() > 128 or not request.get("target") is Dictionary: return fail("invalid_request","Scoped operation and exact target context required.")
	request = request.duplicate(true)
	var core: RefCounted = _core.get_ref()
	var origin: Dictionary = core.snapshot()
	if request.session != origin.session: return fail("stale_session","The originating session retired.")
	if storage == null or storage.context.is_empty() or storage.adapter.root != storage.context.get("root"): return fail("storage_unavailable","Active leased storage required.")
	var provider: RefCounted = core.provider
	if not provider.has_method("save_target_context") or not provider.has_method("save_capture_profile") or not provider.has_method("save_capture_boundary"): return fail("missing_required_owner","Native owner capture participants are unavailable in this entry mode.")
	var key: String = request.session+":"+request.operation
	if _used.has(key): return fail("repeated_request","Use a fresh input/operation for another capture.")
	if _used.size() >= 65536: return fail("operation_limit","Capture request retention is full for this session.")
	_busy = true
	_used[key] = true
	var hold: Dictionary = core.begin_save_capture(self,request.session)
	if not hold.ok: _busy = false; return hold
	var result := _capture(core,origin,provider,request)
	result["context"] = request.duplicate(true)
	result["committed"] = false
	# Isolated handoff is complete before any release callback can run.
	core.end_save_capture(self,hold.token)
	_busy = false
	progress.emit({"operation":request.operation,"session":request.session,"kind":result.get("kind","rejected"),"reason":result.get("reason","Snapshot captured; not yet committed."),"committed":false})
	return result

func _capture(core: RefCounted, origin: Dictionary, provider: RefCounted, request: Dictionary) -> Dictionary:
	var root: String = storage.context.root
	var ticket: int = core.items.definitions.content_ticket()
	var target: Variant = provider.save_target_context()
	if not target is Dictionary or not Plain.plain(target) or target.size() != 5 or not Bundle.identity(target.get("identity")) or not target.get("slot_name") is String or target.slot_name.length() > 256 or not target.get("catalog_revision") is String or not Bundle.IDs.valid(target.catalog_revision,true) or not target.get("expected_generation") is String or not Bundle.IDs.valid(target.expected_generation,true) or target.get("root") != root or target != request.target: return fail("stale_target","The stable target/storage context changed or is invalid.")
	target = target.duplicate(true)
	var boundary: Variant = provider.save_capture_boundary(request.session)
	if not boundary is Dictionary or boundary != {"ok":true,"phase":"settled-owner-boundary-v1"}: return fail("unsettled","Entry owner cannot attest a complete settled capture phase.")
	if not current(core,origin,target,provider,root,ticket): return fail("stale_context","Capture context changed during admission.")
	var profile: Variant = provider.save_capture_profile(request.session)
	if not profile is Dictionary or profile.size() > 120: return fail("missing_required_owner","Explicit bounded owner capture profile required.")
	profile = profile.duplicate(true)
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
	var item: Dictionary = core.items.persistence.capture(provider,request.session)
	if not item.ok: return item
	var records := {"base/item":{"schema":"item-state-v1","required":true,"recovery":"","payload":item.payload},"base/time":{"schema":"calendar-clock-json-v1","required":true,"recovery":"","payload":clock.payload}}
	var labels := {"slot_name":target.slot_name}
	var disclosures := []
	for id in profile:
		var d: Dictionary = profile[id]
		var captured: Variant = d.owner.save_capture({"session":request.session,"identity":target.identity.duplicate(true)})
		if not captured is Dictionary or typeof(captured.get("ok")) != TYPE_BOOL or not captured.ok or not captured.get("payload") is Dictionary or not Plain.plain(captured.payload):
			if d.required or d.recovery.is_empty(): return fail("required_capture_failed","Participant capture rejected: "+id)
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
		var checked: Variant = validation[id].validate.call(records[id].payload.duplicate(true))
		if not checked is Dictionary or typeof(checked.get("ok")) != TYPE_BOOL or not checked.ok: return fail("invalid_payload","Owner validation failed: "+id)
	if not current(core,origin,target,provider,root,ticket) or core.calendar.capture_payload() != clock: return fail("stale_context","Capture validation retired its context.")
	for id in profile:
		if profile[id].owner.save_revision(request.session) != revisions[id]: return fail("unsettled","An owner changed during validation: "+id)
	if core.items.persistence.capture_revision() != item.revision: return fail("unsettled","ITEM changed during another owner's validation.")
	return {"ok":true,"kind":"captured_candidate","committed":false,"snapshot":snapshot,"preview":PackedByteArray(),"preview_state":"placeholder","target":target.duplicate(true),"disclosures":disclosures}
