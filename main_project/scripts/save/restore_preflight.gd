extends RefCounted
## SAVE's private, request-scoped prepared input. No hydration or entry authority.
const Bundle = preload("res://scripts/save/generation_bundle.gd")
const Plain = preload("res://scripts/save/bounded_json.gd")
const Interfaces = preload("res://scripts/item/accounting.gd")
var _core: WeakRef
var _saves: WeakRef
var _candidate := {}
var _attempt := {}
var _lease := {}
var _serial := 0
var _busy := false
var _transfer := {} # Original receipt remains private after the checked scope transfer.

func reconstruction_input(owner: Object, ticket: Dictionary) -> Dictionary:
	var checked := attest_reconstruction(owner,ticket)
	if not checked.ok: return checked
	return {"ok":true,"selection":_candidate.selection.duplicate(true),"profile":_candidate.profile.duplicate(true),"payloads":_candidate.payloads.duplicate(true),"item_candidate":_candidate.item_candidate,"content":_candidate.content,"original":_transfer.original.duplicate(true),"declarations":_candidate.declarations.duplicate(true)}

func item_services(owner: Object,ticket: Dictionary) -> Dictionary:
	if not attest_reconstruction(owner,ticket).ok: return {}
	var p: Dictionary = _candidate.payloads["base/item"]
	return {"contexts":p.contexts.duplicate(true),"native":{"requesters":p.native.requesters.duplicate()}}

## Point attestation never copies the complete inventory or payload catalog.
func attest_reconstruction(owner: Object, ticket: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if _transfer.is_empty() or core == null or core.provider != owner or _candidate.owner.get_ref() != owner or _transfer.replacement != ticket or core.ticket() != ticket or core.snapshot().phase not in ["baseline","initializing","reconstruction"] or not _lease_current(_transfer.original) or core.items.definitions == null or core.items.definitions.get_instance_id() != _candidate.definitions or core.items.definitions.content_ticket() != _candidate.content:
		return fail("stale_candidate","Transferred native input no longer belongs to this replacement.")
	return {"ok":true}

## Only CORE may move a sealed candidate from its original request into the clean
## replacement scope. Neither ticket is widened to mean every request generation.
func seal_reconstruction(owner: Object, original: Dictionary, token: int) -> Dictionary:
	var checked := attest(owner,original,token)
	if not checked.ok: return checked
	if not _transfer.is_empty(): return fail("repeated_transfer","Native input was already sealed.")
	_transfer = {"original":original.duplicate(true),"replacement":{}}
	return {"ok":true}

func transfer_reconstruction(owner: Object, original: Dictionary, replacement: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if core == null or _transfer.is_empty() or _transfer.original != original or not _transfer.replacement.is_empty() or _candidate.is_empty() or _candidate.ticket != original or _candidate.owner.get_ref() != owner or core.provider != owner or core.ticket() != replacement or core.snapshot().phase != "baseline" or original.id != replacement.id or original.generation != replacement.generation or replacement.scope.is_empty() or replacement.scope == original.scope or not _lease_current(original) or core.items.definitions == null or core.items.definitions.get_instance_id() != _candidate.definitions or core.items.definitions.content_ticket() != _candidate.content:
		return fail("stale_candidate","Exact sealed input and clean replacement ticket required.")
	var moved: Dictionary = core.items.persistence.transfer_preparation(self,owner,original,replacement,_candidate.item_candidate)
	if not moved.ok: return moved
	_transfer.replacement = replacement.duplicate(true)
	return {"ok":true,"sha256":_candidate.selection.reference.sha256,"selection":_candidate.selection.duplicate(true)}

func busy() -> bool:
	return _busy

func _init(core: RefCounted, saves: RefCounted) -> void:
	_core = weakref(core)
	_saves = weakref(saves)

func fail(kind: String, reason: String) -> Dictionary:
	return {"ok":false,"kind":kind,"reason":reason}

func _active(owner: Object, ticket: Dictionary) -> bool:
	var core: RefCounted = _core.get_ref()
	return core != null and is_instance_valid(owner) and owner == core.provider and core.ticket() == ticket and core.snapshot().phase == "preflight" and core.last_intent.get("mode") == "load"

func prepare(owner: Object, ticket: Dictionary, selection: Dictionary) -> Dictionary:
	if not Thread.is_main_thread(): return fail("wrong_thread","Native preflight requires the owner thread.")
	if _busy: return fail("busy","Native preflight is already validating a candidate.")
	if not _active(owner,ticket) or _core.get_ref().last_intent.get("selection") != selection: return fail("stale_context","Exact active CORE native load request required.")
	if _attempt == ticket: return fail("repeated_request","Preflight already ran for this CORE request. Retry with a new request.")
	var saves: RefCounted = _saves.get_ref()
	if not _lease.is_empty() or saves.storage == null or not saves.storage.adapter.begin_save_work(self): return fail("storage_unavailable","The original save lease is unavailable or already in use.")
	_lease = {"ticket":ticket.duplicate(true),"storage":saves.storage,"adapter":saves.storage.adapter}
	_attempt = ticket.duplicate(true)
	_busy = true
	var result := _prepare(owner,ticket.duplicate(true),selection.duplicate(true))
	_busy = false
	if not result.ok: retire(ticket)
	return result

func _prepare(owner: Object, ticket: Dictionary, selection: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	var saves: RefCounted = _saves.get_ref()
	var exact: Dictionary = saves.validate_load(selection,false)
	if not exact.ok: return exact
	if core.items.definitions == null: return fail("unavailable_content","Locked native content is unavailable.")
	var definitions: RefCounted = core.items.definitions
	var content: int = definitions.content_ticket()
	if not Interfaces.signature(owner,"save_restore_profile",1,TYPE_DICTIONARY): return fail("missing_required_owner","Native CHAR, MOVE, WORLD and rules restore validators are unavailable in this entry mode.")
	var profile: Variant = owner.save_restore_profile(ticket.duplicate(true))
	if not _active(owner,ticket): return fail("stale_context","Load request retired during provider declaration.")
	if not profile is Dictionary or profile.size() > 120: return fail("invalid_participant","A bounded native restore profile is required.")
	profile = profile.duplicate(true)
	for id in ["base/character","base/movement","base/world","base/rules"]:
		if not profile.has(id): return fail("missing_required_owner","Native restore validator unavailable: "+id)
	var checked_profile := _contracts(core,profile)
	if not checked_profile.ok: return checked_profile
	var reference: Dictionary = selection.reference
	var file := FileAccess.open(saves.publication_catalog().root.path_join(reference.file),FileAccess.READ)
	if file == null: return fail("read_failed","The exact committed generation could not be opened. Restore it or choose another save.")
	var length := file.get_length()
	if length > Bundle.Zip.MAX_ARCHIVE or str(length) != reference.bytes: return fail("generation_mismatch","The committed generation length changed. Select again.")
	var bytes := file.get_buffer(length)
	file.close()
	if bytes.size() != length: return fail("read_failed","The committed generation read was incomplete. Retry or choose another save.")
	if Bundle.digest(bytes) != reference.sha256: return fail("generation_mismatch","The committed generation digest changed. Restore the exact file or choose another save.")
	var reading := Time.get_ticks_usec() if core.reconstruction.measure else 0
	var decoded := _read_playable(bytes,reference.identity,profile,checked_profile,_active.bind(owner,ticket),owner,ticket,selection)
	if not decoded.ok: return decoded
	var consequences: Array = checked_profile.consequences
	var clock_compatibility: String = checked_profile.clock
	if profile.has("base/standing") and profile["base/standing"].owner==core.factions:
		consequences.append_array(core.factions.consequences(decoded.payloads["base/standing"],owner.guild_locale() if owner.has_method("guild_locale") else "en"))
	var declaring := Time.get_ticks_usec() if reading else 0
	var dependencies := _dependencies(profile,decoded.payloads)
	if reading: core.reconstruction.preflight_cost = {"read_and_validate":declaring-reading,"declarations":Time.get_ticks_usec()-declaring}
	if not dependencies.ok: return dependencies
	var clock: Dictionary = core.calendar.decode_payload(decoded.payloads["base/time"],clock_compatibility)
	if not clock.ok: return clock
	var checked: Dictionary = core.calendar.preflight("load",clock.state)
	if not checked.ok: return fail("invalid_time_payload",checked.get("reason","TIME rejected native preflight."))
	if not _active(owner,ticket) or not _lease_current(ticket) or core.items.definitions != definitions or definitions.content_ticket() != content: return fail("stale_context","Native owner validation retired the request, lease or locked content.")
	checked = saves.validate_load(selection,false)
	if not checked.ok: return checked
	# ITEM keeps its own candidate and accepts only the actual CORE entry provider.
	var item: Dictionary = core.items.persistence.prepare(owner,ticket,decoded.payloads["base/item"],profile)
	if not item.ok: return item
	if not _active(owner,ticket) or not _lease_current(ticket) or core.items.definitions != definitions or definitions.content_ticket() != content: return fail("stale_context","ITEM preparation retired the request, lease or locked content.")
	checked = saves.validate_load(selection,false)
	if not checked.ok: return checked
	for disclosure: Dictionary in decoded.disclosures:
		if profile.has(disclosure.participant): consequences.append({"owner":disclosure.participant,"policy":disclosure.policy,"text":profile[disclosure.participant].consequence})
	_serial += 1
	_candidate = {"token":_serial,"ticket":ticket,"owner":weakref(owner),"selection":selection,"content":content,"definitions":core.items.definitions.get_instance_id(),"profile":profile,"bytes":bytes,"payloads":decoded.payloads.duplicate(true),"calendar_state":clock.state.duplicate(true),"item_candidate":item.candidate,"later":dependencies.later,"declarations":dependencies.declarations,"disclosures":decoded.disclosures.duplicate(true),"consequences":consequences.duplicate(true)}
	return {"ok":true,"kind":"prepared_native_input","native_selection":selection.duplicate(true),"prepared_input":_serial,"entry_ready":false,"calendar_state":clock.state.duplicate(true),"recovery_consequences":consequences}


func _contracts(core: RefCounted, profile: Dictionary) -> Dictionary:
	var contracts := {}
	var consequences := []
	for id in profile:
		var d: Variant = profile[id]
		if not Bundle.record_id(id) or id in ["base/item","base/time"] or not d is Dictionary or d.size() != 5 or not d.get("schema") is String or d.schema.is_empty() or d.schema.length() > 128 or not d.get("required") is bool or not d.get("recovery") is String or d.recovery.length() > 128 or not d.get("consequence") is String or d.consequence.length() > 2048 or not d.get("owner") is Object or not is_instance_valid(d.owner): return fail("invalid_participant","Invalid native restore declaration: "+str(id))
		if id in Bundle.MANDATORY and not d.required: return fail("missing_required_owner","Mandatory native participant cannot be optional: "+id)
		if not d.recovery.is_empty() and d.consequence.strip_edges().is_empty(): return fail("invalid_participant","Optional recovery requires declared consequences: "+id)
		for method in ["save_validate","save_restore_dependencies"]:
			if not Interfaces.signature(d.owner,method,1,TYPE_DICTIONARY): return fail("missing_required_owner","Native restore interface unavailable: "+id)
		contracts[id] = {"schema":d.schema,"required":d.required,"recovery":d.recovery,"validate":Callable(d.owner,"save_validate")}
	# A required participant can attest a consequence *within* a valid
	# payload. Never turn rejection or absence into omission recovery.
	var world_owner: Object = profile["base/world"].owner
	var notice: String = profile["base/world"].consequence
	contracts["base/world"].validate = func(payload: Dictionary):
		var result: Variant = world_owner.save_validate(payload)
		if not result is Dictionary: return fail("invalid_participant","Invalid WORLD validation result.")
		if result.get("ok") == true and result.has("disclosure"):
			if notice.strip_edges().is_empty() or result.disclosure != "inactive-map-v1": return fail("invalid_participant","Unsupported WORLD disclosure.")
			consequences.append({"owner":"base/world","policy":result.disclosure,"text":notice})
		return result
	# TIME derives compatibility from current locked DATA, never saved display data.
	var resolved: Dictionary = core.calendar.definitions.query("time.calendar","policy","world") if core.calendar.definitions != null else {}
	if not resolved.get("ok",false): return fail("unavailable_content","Current TIME policy is unavailable.")
	var policy := preload("res://scripts/data/calendar_policy.gd")
	var error: String = policy.reason(resolved.record.value)
	if not error.is_empty(): return fail("unavailable_content",error)
	var clock_compatibility: String = core.calendar.compatibility(policy.normalized(resolved.record.value))
	contracts["base/time"] = {"schema":"calendar-clock-json-v1","required":true,"validate":func(p: Dictionary): return core.calendar.validate_payload(p,clock_compatibility)}
	contracts["base/item"] = {"schema":"item-state-v2","required":true,"validate":core.items.persistence.validate_payload}
	return {"ok":true,"contracts":contracts,"consequences":consequences,"clock":clock_compatibility}

# Read-only section and join checks. No candidate, tickets or reconstruction.
func _read_payloads(bytes: PackedByteArray, identity: Dictionary, profile: Dictionary, declared: Dictionary, current: Callable) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	var decoded := Bundle.new().decode(bytes,declared.contracts,core.items.persistence.compatibility_context(),identity)
	if not decoded.ok:
		if decoded.kind == "missing_required" and decoded.get("participant") == core.economy.RECORD:
			return fail("unsupported_participant_version","This profile requires regional accounts. Choose a save with regional-accounts-v1.")
		return decoded
	if not current.call(): return fail("stale_context","Native validation was cancelled or retired.")
	var links := Bundle.link_reader(decoded.payloads)
	for id in profile:
		if not decoded.payloads.has(id) or not profile[id].owner.has_method("save_validate_links"): continue
		if not Interfaces.signature(profile[id].owner,"save_validate_links",1,TYPE_DICTIONARY): return fail("invalid_participant","Invalid native cross-owner validation interface: "+id)
		var linked: Variant = profile[id].owner.save_validate_links(links.call(id,profile[id].owner))
		if not current.call(): return fail("stale_context","Native link validation retired its request.")
		if not linked is Dictionary or linked.get("ok") != true: return fail("invalid_owner_links",("Native owner facts do not agree: "+id+" "+str(linked.get("reason","") if linked is Dictionary else "")).left(2048))
	if profile.has(Bundle.QUEST) and not decoded.payloads.has(Bundle.QUEST):
		# A pre-QUEST generation may not carry protected units, jobs or
		# temporary discovery grants introduced with the new participant.
		var absent := preload("res://scripts/quest/native_links.gd").validate(core,decoded.payloads,{})
		if not absent.ok: return absent
	return decoded

func _read_playable(bytes: PackedByteArray, identity: Dictionary, profile: Dictionary, declared: Dictionary, current: Callable, owner: Object = null, ticket := {}, selection := {}) -> Dictionary:
	var decoded := _read_payloads(bytes,identity,profile,declared,current)
	if not decoded.ok: return decoded
	var state: Dictionary = decoded.payloads.get(Bundle.QUEST,{}).get("state",{})
	if state.is_empty(): return decoded
	var core: RefCounted = _core.get_ref()
	if owner==null or owner!=core.provider or owner.get_script()==null or owner.get_script().resource_path!="res://scripts/session/m2_entry_provider.gd" or not owner.has_method("quest_course") or not owner.quest_course(ticket) or profile[Bundle.QUEST].owner!=core.quests.persistence:
		return _refusal()
	var capable: Dictionary
	if owner.quest_review(ticket):
		capable = owner.validate_quest_review({"ticket":ticket,"selection":selection,"payloads":decoded.payloads})
	else:
		capable = core.quests.persistence.Restore.capabilities(core.quests,state)
	if not capable.ok: return capable
	return decoded

func _refusal() -> Dictionary:
	return fail("unsupported_reconstruction","This session cannot restore the required quest owners.")

func _dependencies(profile: Dictionary, payloads: Dictionary) -> Dictionary:
	var declarations := {}
	var identities := {}
	var references := []
	var later := []
	var count := 0
	var state: Dictionary = payloads.get(Bundle.QUEST,{}).get("state",{})
	var ids: Array = profile.keys()
	if not state.is_empty(): ids.append("base/item")
	ids.sort()
	for participant: String in ids:
		if not payloads.has(participant): continue # Only an owner-authorized omission.
		var result: Variant
		if participant=="base/item":
			result = _core.get_ref().items.persistence.quest_dependencies(payloads[participant],state.items)
		else:
			result = profile[participant].owner.save_restore_dependencies(payloads[participant].duplicate(true))
		if participant=="base/placed" and not state.is_empty() and result is Dictionary and result.get("ok")==true:
			for actor in state.people.generated: result.identities.append({"scope":"npc","kind":"generated","id":actor})
		if not result is Dictionary or typeof(result.get("ok")) != TYPE_BOOL or not result.ok or not Plain.plain(result) or result.size() != 4 or not result.get("identities") is Array or not result.get("references") is Array or not result.get("later") is Array: return fail("invalid_dependencies","Owner must declare checkable identities/references and later-phase obligations: "+participant)
		count += result.identities.size()+result.references.size()+result.later.size()
		declarations[participant] = result.duplicate(true)
		if count > 65536: return fail("dependency_limit","Native dependency declarations exceed their aggregate bound.")
		for identity: Variant in result.identities:
			if not _identity(identity): return fail("invalid_identity","Invalid scoped stable identity: "+participant)
			var key := _key(participant,identity)
			if identities.has(key): return fail("duplicate_identity","Duplicate scoped stable identity: "+participant)
			identities[key] = true
		for reference: Variant in result.references:
			if not reference is Dictionary or reference.size() != 4 or not Bundle.record_id(reference.get("participant")) or not _identity({"scope":reference.get("scope"),"kind":reference.get("kind"),"id":reference.get("id")}): return fail("invalid_reference","Invalid checkable required reference: "+participant)
			references.append(reference)
		for obligation: Variant in result.later:
			if not obligation is String or obligation.strip_edges().is_empty() or obligation.length() > 2048: return fail("invalid_dependencies","Explicit later-phase obligation required: "+participant)
			later.append({"owner":participant,"requirement":obligation})
	for reference: Dictionary in references:
		if not identities.has(_key(reference.participant,reference)): return fail("unresolved_reference",("Unresolved required link "+JSON.stringify(_key(reference.participant,reference))).left(1024))
	# These real readiness obligations are mandatory even for an empty fixture.
	for requirement in ["early-context","geometry-collision","owner-hydration-registration","required-runtime-links","contextual-placement","derived-state-ui-input-readiness"]:
		later.append({"owner":"SAVE/CORE","requirement":requirement})
	return {"ok":true,"later":later,"declarations":declarations}

func _identity(value: Variant) -> bool:
	if not value is Dictionary or value.size() != 3: return false
	for field in ["scope","kind","id"]:
		if not value.get(field) is String or value[field].is_empty() or value[field].length() > 1024: return false
	return true

func _key(participant: String, value: Dictionary) -> Array:
	return preload("res://scripts/save/reconstruction.gd")._identity(participant,value)

func prepared(owner: Object, ticket: Dictionary, token: int) -> Dictionary:
	var checked := attest(owner,ticket,token)
	if not checked.ok: return checked
	return {"ok":true,"selection":_candidate.selection.duplicate(true),"payloads":_candidate.payloads.duplicate(true),"calendar_state":_candidate.calendar_state.duplicate(true),"item_candidate":_candidate.item_candidate,"later":_candidate.later.duplicate(true),"declarations":_candidate.declarations.duplicate(true),"sha256":_candidate.selection.reference.sha256,"entry_ready":false}

func reconstruction_profile(owner: Object, ticket: Dictionary, token: int) -> Dictionary:
	if not _current(owner,ticket,token): return {}
	return _candidate.profile.duplicate(true)

## CORE checks a narrow receipt; it need not copy a full inventory to confirm it.
func attest(owner: Object, ticket: Dictionary, token: int) -> Dictionary:
	if not _current(owner,ticket,token): return fail("stale_candidate","Prepared native input no longer belongs to this request/provider/content.")
	if not _candidate.payloads.get(Bundle.QUEST,{}).get("state",{}).is_empty() and not owner.quest_course(ticket): return _refusal()
	var profile: Variant = owner.save_restore_profile(ticket.duplicate(true))
	if not _current(owner,ticket,token) or profile != _candidate.profile: return fail("stale_candidate","Native restore provider declarations changed. Retry with a fresh request.")
	if not _core.get_ref().items.persistence.prepared_current(owner,ticket,_candidate.item_candidate): return fail("stale_candidate","The original ITEM preparation was retired. Retry with a fresh request.")
	var checked: Dictionary = _saves.get_ref().validate_load(_candidate.selection,false)
	if not checked.ok: return checked
	return {"ok":true,"selection":_candidate.selection.duplicate(true),"entry_ready":false,"calendar_state":_candidate.calendar_state.duplicate(true),"recovery_consequences":_candidate.consequences.duplicate(true)}

func _current(owner: Object, ticket: Dictionary, token: int) -> bool:
	var core: RefCounted = _core.get_ref()
	return not _candidate.is_empty() and _candidate.token == token and core != null and core.provider == owner and _candidate.owner.get_ref() == owner and _candidate.ticket == ticket and core.ticket() == ticket and core.snapshot().phase in ["preflight","confirmation","disclosure"] and _lease_current(ticket) and core.items.definitions != null and core.items.definitions.get_instance_id() == _candidate.definitions and core.items.definitions.content_ticket() == _candidate.content

func _lease_current(ticket: Dictionary) -> bool:
	var saves: RefCounted = _saves.get_ref()
	return not _lease.is_empty() and _lease.ticket == ticket and saves != null and saves.storage == _lease.storage and saves.storage.adapter == _lease.adapter

func retire(ticket: Dictionary) -> void:
	if not _transfer.is_empty():
		# Once sealed, retirement belongs to the active phase only. An old request
		# cannot abandon a replacement's candidate or its original storage lease.
		var active: Dictionary = _transfer.original if _transfer.replacement.is_empty() else _transfer.replacement
		if ticket != active: return
		var original: Dictionary = _transfer.original
		_transfer.clear()
		var owner: RefCounted = _core.get_ref()
		if owner != null: owner.items.persistence.cancel_preparation(ticket)
		ticket = original
	if not _candidate.is_empty() and _candidate.ticket == ticket: _candidate.clear()
	var core: RefCounted = _core.get_ref()
	if core != null: core.items.persistence.cancel_preparation(ticket)
	if not _lease.is_empty() and _lease.ticket == ticket:
		_lease.adapter.end_save_work(self)
		_lease.clear()

func dispose() -> void:
	if not _transfer.is_empty(): retire(_transfer.original if _transfer.replacement.is_empty() else _transfer.replacement)
	elif not _candidate.is_empty(): retire(_candidate.ticket)
	if not _lease.is_empty(): retire(_lease.ticket)
	_attempt.clear()
