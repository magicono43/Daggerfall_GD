extends RefCounted
## Equipped references share ITEM possession/custody and collection commitment.
## The only callback after binding publication is retained participant delivery.
const Data = preload("res://scripts/data/item_equipment.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
const TRANSITION := "equipment-transition-v1"
var _authority: WeakRef
var _actors := {} # actor -> committed reference arrangement and revision
var _receipts := {}
var _profiles := {} # Locked per-key DATA cache, never a whole catalog projection.
var _permit := {}
var _pending := {} # actor -> retained receipt key requiring participant recovery

func _init(authority: RefCounted) -> void:
	_authority = weakref(authority)
func retire() -> void:
	_actors.clear()
	_receipts.clear()
	_profiles.clear()
	_permit.clear()
	_pending.clear()
func failure(kind: String, reason := "") -> Dictionary:
	return {"ok":false,"kind":kind,"reason":reason}
func request_claimed(key: String) -> bool:
	return _receipts.has(key)
func binding_valid(owner: Object, v: Variant) -> bool:
	if not v is Dictionary or v.size() != (5 if v.has("removal_providers") else 4) or v.get("contract") != TRANSITION: return false
	if v.has("removal_providers") and not Data.keys(v.removal_providers,true): return false
	for field in ["actor","layout","provider"]:
		if not Data.Paths.valid_id(v.get(field,"")): return false
	for method in ["equipment_prepare","equipment_complete"]:
		if not owner.has_method(method): return false
		var valid := false
		for signature: Dictionary in owner.get_method_list():
			if signature.name == method: valid = signature.args.size() == 1 and signature.args[0].type == TYPE_DICTIONARY and signature["return"].type == TYPE_DICTIONARY and signature.default_args.is_empty() and (int(signature.flags)&METHOD_FLAG_VARARG) == 0
		if not valid: return false
	var layout := definition(v.layout)
	return layout.ok and layout.value.kind == "layout"
func definition(key: String) -> Dictionary:
	if not _profiles.has(key):
		var read: Dictionary = _authority.get_ref().definitions.query(Data.DOMAIN,"profiles",key)
		if not read.ok: return failure("missing_equipment_definition")
		_profiles[key] = read.record.value
	return {"ok":true,"value":_profiles[key].duplicate(true)}
func _context(owner: Object, r: Dictionary) -> Dictionary:
	var a: RefCounted = _authority.get_ref()
	var auth: Dictionary = a.context(owner,r)
	if not auth.ok: return auth
	if not auth.value.has("equipment") or auth.value.equipment.actor != r.get("actor") or auth.value.equipment.layout != r.get("layout"): return failure("unauthorized","Actual actor, inventory context and layout required.")
	var c: Dictionary = a.collections._container(owner,r,r.get("inventory"))
	if not c.ok: return c
	if c.record.context != r.context or c.record.owner != auth.value.custody: return failure("unauthorized")
	var arrangement: Dictionary = _actors.get(r.actor,{})
	if not arrangement.is_empty() and (arrangement.inventory != r.inventory or arrangement.context != r.context or arrangement.layout != r.layout): return failure("layout_recovery_required")
	return auth
func projection(owner: Object, r: Dictionary) -> Dictionary:
	var auth := _context(owner,r)
	if not auth.ok: return auth
	var layout := definition(r.layout)
	if not layout.ok: return layout
	var committed: Dictionary = _actors.get(r.actor,{"revision":0,"items":{}})
	return {"ok":true,"actor":r.actor,"layout":r.layout,"revision":committed.revision,"items":committed.items.duplicate(true),"slots":layout.value.slots,"pending":_pending.has(r.actor)}
## Internal capability is confined to the current locked equipment plan. Public
## collection requests cannot supply it or use a generic bypass flag.
func authorizes(r: Dictionary, record: Dictionary) -> bool:
	return not _permit.is_empty() and r.get("session") == _permit.session and r.get("request") == _permit.request and r.get("context") == _permit.context and r.get("action") in ["equip","unequip"] and _authority.get_ref().collections._key(record.id) in _permit.items
func _traits(r: Dictionary) -> Dictionary:
	return _authority.get_ref()._core.get_ref().actors.equipment_projection(r.session,r.actor)
func _mapping(r: Dictionary, item: Dictionary) -> Dictionary:
	var mapped := definition(r.layout+"-"+item.profile)
	if not mapped.ok: return mapped
	var v: Dictionary = mapped.value
	var material: String = item.material if not item.material.is_empty() else "none"
	if v.kind != "item" or not v.categories.has(item.category) or not v.materials.has(material): return failure("unsupported_equipment_mapping")
	return mapped
func _admission(r: Dictionary, record: Dictionary, mapping: Dictionary, traits: Dictionary) -> Dictionary:
	if mapping.durability == "durable" and (record.maximum_condition <= 0 or record.condition <= 0): return failure("broken","This item cannot be equipped in its current condition.")
	var material: String = record.material if not record.material.is_empty() else "none"
	for restriction in mapping.restrictions+mapping.categories[record.category]+mapping.materials[material]:
		if restriction in traits.restrictions: return failure("career_restriction","Your career does not permit this equipment.")
	return {"ok":true}
func execute(owner: Object, r: Dictionary) -> Dictionary:
	var a: RefCounted = _authority.get_ref()
	var auth := _context(owner,r)
	if not auth.ok: return auth
	for field in r:
		if field not in ["session","context","request","action","actor","inventory","layout","id","item_revision","equipment_revision","slot","displace","source"]: return failure("invalid_request")
	if r.has("source") and (r.get("action") != "equip" or not r.source is Dictionary or r.source.size() != 2 or not r.source.get("context") is String or not a.collections._valid_id(r.source.get("inventory"),"container") or r.source.inventory == r.inventory): return failure("invalid_request")
	if not Data.Paths.valid_id(r.get("request","")) or r.get("action") not in ["equip","unequip"] or not a.collections._valid_id(r.get("id")) or not N.integer(r.get("item_revision"),1,9007199254740991) or not N.integer(r.get("equipment_revision"),0,9007199254740991) or typeof(r.get("displace")) != TYPE_BOOL or not r.get("slot") is String: return failure("invalid_request")
	var key: String = a.operation_key(owner,r)
	if a._receipts.has(key) or a._generation.has(key) or a.collections._receipts.has(key) or a.money.request_claimed(key): return failure("request_conflict")
	if _receipts.has(key):
		if _receipts[key].input != r: return failure("request_conflict")
		if not a._begin(r): return failure("busy")
		return a._end(_deliver(owner,key))
	if _pending.has(r.actor): return failure("recovery_required","The previous equipment transition needs its participant acknowledgment.")
	if not a._begin(r): return failure("busy")
	var result := _execute(owner,r,auth.value,key)
	_permit.clear()
	return a._end(result)
func _execute(owner: Object, r: Dictionary, auth: Dictionary, key: String) -> Dictionary:
	var a: RefCounted = _authority.get_ref()
	var c: RefCounted = a.collections
	var found: Dictionary = a.inspect(r.session,r.id)
	if not found.ok: return found
	var item: Dictionary = found.record
	var source: Dictionary = r.get("source",{"context":r.context,"inventory":r.inventory})
	var source_request: Dictionary = r.merged({"context":source.context},true)
	var source_collection: Dictionary = c._container(owner,source_request,source.inventory)
	if not source_collection.ok: return source_collection
	if source_collection.record.context != source.context: return failure("unauthorized")
	var access: Dictionary = c.access(owner,source_request,item)
	if not access.ok: return access
	if item.custody.get("container") != source.inventory or item.revision != r.item_revision: return failure("stale_item")
	if r.has("source") and item.state.equipped: return failure("required_equipment_transition")
	var before: Dictionary = _actors.get(r.actor,{"revision":0,"items":{},"inventory":r.inventory,"context":r.context,"layout":r.layout}).duplicate(true)
	if before.revision != r.equipment_revision: return failure("stale_equipment")
	var id_key: String = c._key(item.id)
	var mapping := _mapping(r,item)
	if not mapping.ok: return mapping
	var layout := definition(r.layout)
	if not layout.ok: return layout
	var traits := _traits(r)
	if not traits.ok: return traits
	var after: Dictionary = before.duplicate(true)
	var placement := {}
	if r.action == "equip":
		var admitted := _admission(r,item,mapping.value,traits)
		if not admitted.ok: return admitted
		# A valid automatic request for the current item is a no-op; it must
		# not move a second paired-slot occupant to the first opening.
		if before.items.has(id_key) and (r.slot.is_empty() or before.items[id_key].slot == r.slot):
			_permit = {"session":r.session,"request":r.request,"context":r.context,"items":[id_key]}
			var unchanged_state: Dictionary = c._state_check(owner,r,item,"equip")
			if not unchanged_state.ok: return unchanged_state
			return _noop(key,r,before)
		var occupied := {}
		for entry: Dictionary in before.items.values():
			for slot in entry.reserves: occupied[slot] = true
		for option: Dictionary in mapping.value.placements:
			if not r.slot.is_empty():
				if option.slot == r.slot: placement = option; break
			else:
				var free := true
				for slot in option.reserves+option.conflicts:
					if occupied.has(slot): free = false
				if free: placement = option; break
		if placement.is_empty() and r.slot.is_empty(): placement = mapping.value.placements[0]
		if placement.is_empty(): return failure("incompatible_slot","The requested equipment target is incompatible.")
	else:
		if not before.items.has(id_key): return failure("not_equipped")
		if not r.slot.is_empty() and r.slot not in before.items[id_key].reserves: return failure("stale_slot")
	var outgoing: Array = []
	for occupant in before.items:
		var old: Dictionary = before.items[occupant]
		var conflicts: bool = occupant == id_key
		if r.action == "equip":
			for slot in old.reserves:
				if slot in placement.reserves+placement.conflicts: conflicts = true
			for slot in placement.reserves:
				if slot in old.conflicts: conflicts = true
		if not conflicts: continue
		if occupant != id_key and not r.displace: return failure("displacement_denied","Replacement permission is required for every conflicting item.")
		outgoing.append(old.duplicate(true))
		after.items.erase(occupant)
	var plan := {}
	var categories: Array = []
	var removal: Array = []
	var touched: Array = [id_key]
	for old: Dictionary in outgoing:
		var inspected: Dictionary = a.inspect(r.session,old.id)
		if not inspected.ok: return inspected
		var previous: Dictionary = inspected.record
		if previous.custody.get("container") != r.inventory or previous.custody.context != r.context or previous.custody.owner != auth.custody: return failure("invalid_equipment_custody")
		var old_mapping := _mapping(r,previous)
		if not old_mapping.ok: return old_mapping
		if old_mapping.value.has("removal"):
			var policy: Dictionary = old_mapping.value.removal
			if policy.provider not in auth.equipment.get("removal_providers",[]): return failure("required_removal_provider","A required removal participant is unavailable.")
			removal.append({"id":previous.id.duplicate(true),"policy":policy.duplicate(true)})
		previous.state.equipped = false
		previous.revision += 1
		plan[c._key(previous.id)] = previous
		touched.append(c._key(previous.id))
	_permit = {"session":r.session,"request":r.request,"context":r.context,"items":touched}
	for item_key in touched:
		var original: Dictionary = a._possessions[item_key]
		var checked: Dictionary = c._state_check(owner,r.merged({"context":original.custody.context},true),original,r.action)
		if not checked.ok: return checked
	var incoming := {}
	if r.action == "equip":
		incoming = item.duplicate(true)
		if item.quantity > 1:
			var policy: Dictionary = c._policy(item)
			if not policy.ok: return policy
			if not policy.eligible or policy.contract.representation != "homogeneous-per-unit-v1": return failure("unsupported_split")
			var remainder := item.duplicate(true)
			remainder.quantity -= 1
			remainder.revision += 1
			plan[id_key] = remainder
			incoming.id = {"category":item.id.category,"number":"pending-0"}
			incoming.revision = 0
			categories.append(item.id.category)
		incoming.quantity = 1
		incoming.custody = {"owner":auth.custody,"context":r.context,"container":r.inventory.duplicate(true)}
		incoming.revision += 1
		incoming.state.equipped = true
		plan[c._key(incoming.id)] = incoming
	var transition := {"contract":TRANSITION,"provider":auth.equipment.provider,"session":r.session,"operation":key,"actor":r.actor,"inventory":r.inventory.duplicate(true),"layout":r.layout,"action":r.action,"before":before.items.duplicate(true),"outgoing":outgoing,"incoming":incoming.duplicate(true),"placement":placement.duplicate(true),"hand_role":mapping.value.hand_role,"actor_revision":traits.revision,"phase":"prepare"}
	transition["removal"] = removal
	var initial_hand := "unchanged"
	if r.action == "equip" and mapping.value.hand_role == "shield": initial_hand = "right" if layout.value.slots[placement.slot].hand == "left" else "left"
	transition["initial_hand_selection"] = initial_hand
	var revision: Variant = owner.collection_revision()
	var prepared: Dictionary = c._provider_result(owner.equipment_prepare(transition.duplicate(true)))
	if not prepared.ok:
		# Participant feedback is deliberately knowledge-safe; arbitrary hidden
		# removal metadata and provider text never enter the stock view.
		var kind: String = prepared.kind if prepared.kind in ["provider_failure","stale_session","busy","required_participant","removal_resisted","admission_rejected","required_recovery"] else "provider_failure"
		return failure(kind,"This item resists removal." if kind == "removal_resisted" else "This equipment change is not currently permitted.")
	if prepared.get("contract") != TRANSITION or not prepared.get("timing") is Dictionary: return failure("provider_failure","Explicit versioned preparation timing required.")
	for hand in ["left","right"]:
		var timing: Variant = prepared.timing.get(hand)
		if not timing is Dictionary or timing.size() != 2 or not N.integer(timing.get("outgoing_ms"),0,9007199254740991) or not N.integer(timing.get("incoming_ms"),0,9007199254740991): return failure("provider_failure","Both hand timing contributions must be explicit.")
	transition["preparation"] = prepared.duplicate(true)
	var guard := func() -> Dictionary:
		if owner.collection_revision() != revision or _traits(r) != traits: return failure("stale_admission")
		var current_access: Dictionary = c.access(owner,source_request,item)
		if not current_access.ok: return current_access
		return {"ok":true}
	var committed: Dictionary = c._commit(owner,r,plan,categories,r.action,Callable(),guard)
	if not committed.ok: return committed
	if r.action == "equip":
		if not categories.is_empty():
			for change: Dictionary in committed.changes:
				if change.status == "new": incoming.id = change.id.duplicate(true)
		after.items[c._key(incoming.id)] = {"id":incoming.id.duplicate(true),"slot":placement.slot,"reserves":placement.reserves.duplicate(),"conflicts":placement.conflicts.duplicate(),"hand_role":mapping.value.hand_role}
	# Callback-free continuation of owned collection commitment. Observers cannot
	# see a staged equipped flag without its complete reference arrangement.
	after.revision += 1
	_actors[r.actor] = after
	transition.incoming = incoming.duplicate(true)
	transition["after"] = after.items.duplicate(true)
	transition.phase = "complete"
	committed["equipment_revision"] = after.revision
	committed["items"] = after.items.duplicate(true)
	_receipts[key] = {"input":r.duplicate(true),"outcome":committed.duplicate(true),"transition":transition.duplicate(true),"delivered":false}
	var gate_owner: String = "equipment-recovery-"+r.actor
	_receipts[key]["gate_owner"] = gate_owner
	_pending[r.actor] = key
	var gate: int = a._core.get_ref().gates.acquire(gate_owner,r.session,["simulation","input"])
	if not a.context(owner,r).ok: return failure("stale_session")
	_receipts[key]["gate"] = gate
	return _deliver(owner,key)
func _noop(key: String, r: Dictionary, state: Dictionary) -> Dictionary:
	var outcome := {"ok":true,"committed":true,"kind":"unchanged","items":state.items.duplicate(true),"equipment_revision":state.revision,"changes":[]}
	_receipts[key] = {"input":r.duplicate(true),"outcome":outcome.duplicate(true),"delivered":true}
	return outcome
func _deliver(owner: Object, key: String) -> Dictionary:
	var receipt: Dictionary = _receipts[key]
	if receipt.delivered: return receipt.outcome.duplicate(true)
	var a: RefCounted = _authority.get_ref()
	var result: Dictionary = a.collections._provider_result(owner.equipment_complete(receipt.transition.duplicate(true)))
	if not a.context(owner,receipt.input).ok: return failure("stale_session")
	if not result.ok: return {"ok":false,"committed":true,"kind":"recovery_required","outcome":receipt.outcome.duplicate(true),"obligations":["equipment-participant-acknowledgment"]}
	receipt.delivered = true
	a._core.get_ref().gates.release(receipt.gate,receipt.gate_owner)
	_pending.erase(receipt.input.actor)
	if not a.context(owner,receipt.input).ok: return failure("stale_session")
	return receipt.outcome.duplicate(true)

## No forced cleanup owner is delivered in Increment 1. Mods explicitly declare
## recovery compatibility; this query cannot become an unrestricted veto bypass.
func forced_removal_status(owner: Object, r: Dictionary, id: Dictionary, cause: String) -> Dictionary:
	var auth := _context(owner,r)
	if not auth.ok: return auth
	if cause not in ["break","expiry","form-change","source-loss"]: return failure("unsupported_lifecycle")
	var found: Dictionary = _authority.get_ref().inspect(r.session,id)
	if not found.ok: return found
	if not _authority.get_ref().collections.access(owner,r,found.record).ok: return failure("unauthorized")
	return failure("required_equipment_recovery","Forced removal requires its compatible lifecycle owner; no override is applied.")
