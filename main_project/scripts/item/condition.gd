extends RefCounted
signal notice_ready(notice: Dictionary)
## Checked ITEM resources and recoverable break episodes. Authorizers are composed
## owners, never UI flags. All callbacks receive detached original-source facts.
const N = preload("res://scripts/data/actor_input_formats.gd")
const Paths = preload("res://scripts/mod/package_library.gd")
const ACTIONS := ["wear","repair","charge","maximum","profile"]
var _authority: WeakRef
var _receipts := {}
var _episodes := {} # original typed item -> last genuine positive-to-zero episode
var _pending := {} # actor -> operation; prevents repair/equip during recovery
var _profiles := {} # Retained selection index; actual per-unit record is authority.
var _retired := {} # historical identity attribution, never a possession
var _outcomes := {} # authorizer/source outcome cannot be spent under a new request
var _permit := {}
var _combat_requests := {} # Original translated requests; never recapture on retry.
var _combat_active := ""

func _init(authority: RefCounted) -> void:
	_authority = weakref(authority)
func retire() -> void:
	for records in [_receipts,_episodes,_pending,_profiles,_retired,_permit,_outcomes]: records.clear()
	_combat_requests.clear(); _combat_active = ""

## ITEM derives custody/layout/revisions; COMBAT can authorize only its retained
## per-item RULE wear outcome. Existing condition execution/cleanup applies it.
func combat_execute(owner: Object, intent: Dictionary) -> Dictionary:
	var a: RefCounted = _authority.get_ref()
	var core: RefCounted = a._core.get_ref()
	if owner not in [core.physical,a.enchantments] or not owner.wear_current(intent) or not _combat_active.is_empty(): return failure("unauthorized_combat_wear")
	var id: String = intent.operation
	if not _combat_requests.has(id):
		if _combat_requests.size() >= 65536: return failure("combat_wear_capacity")
		var state: Dictionary = a.equipment._actors.get(intent.actor,{})
		if state.is_empty(): return failure("combat_equipment_absent")
		var requester: Object
		var context := {}
		for binding: Dictionary in a._contexts.values():
			if binding.contexts.has(state.context) and binding.contexts[state.context].get("equipment",{}).get("actor") == intent.actor:
				requester = binding.owner.get_ref(); context = binding.contexts[state.context]
				break
		if requester == null: return failure("combat_custody_unavailable")
		var request := {"session":intent.session,"context":state.context,"request":id,"actor":intent.actor,"inventory":state.inventory.duplicate(true),"layout":state.layout,"action":"wear","id":intent.id.duplicate(true),"item_revision":intent.revision,"equipment_revision":state.revision,"provider":"combat.physical-v1","outcome":intent.outcome,"amount":intent.amount,"profile":""}
		if owner == a.enchantments: request.provider = "magic.item-power-v1"
		_combat_requests[id] = {"intent":intent.duplicate(true),"request":request,"requester":weakref(requester),"custody":context.custody}
	var retained: Dictionary = _combat_requests[id]
	if retained.intent != intent or not is_instance_valid(retained.requester.get_ref()): return failure("combat_wear_identity_conflict")
	_combat_active = id
	var result := execute(retained.requester.get_ref(),retained.request)
	_combat_active = ""
	return result
func combat_request_current(owner: Object, r: Dictionary) -> bool:
	var retained: Dictionary = _combat_requests.get(_combat_active,{})
	if retained.is_empty() or retained.requester.get_ref() != owner or r.get("action") not in ["wear","condition","break","retire-broken"]: return false
	return r.merged({"action":"wear"},true) == retained.request and _authorizer(owner,r).wear_current(retained.intent)
func _authorizer(requester: Object, r: Dictionary) -> Object:
	var a: RefCounted = _authority.get_ref()
	if _combat_active.is_empty() or r.get("request") != _combat_active: return requester
	return a.enchantments if r.get("provider") == "magic.item-power-v1" else a._core.get_ref().physical
func combat_admission_current(r: Dictionary) -> bool:
	var retained: Dictionary = _combat_requests.get(_combat_active,{})
	return not retained.is_empty() and r.get("session") == retained.intent.session and r.get("operation") == _combat_active and r.get("action") in ["condition","break","retire-broken"] and r.get("collection",{}).get("owner") == retained.custody
func combat_transition_current(t: Dictionary) -> bool:
	var retained: Dictionary = _combat_requests.get(_combat_active,{})
	return not retained.is_empty() and t.get("session") == retained.intent.session and t.get("actor") == retained.intent.actor and t.get("condition_operation") == _authority.get_ref().operation_key(retained.requester.get_ref(),retained.request) and t.get("action") == "break"
func failure(kind: String, reason := "") -> Dictionary:
	return {"ok":false,"kind":kind,"reason":reason}
func pending(actor: String) -> bool:
	return _pending.has(actor)
func mutation_status(r: Dictionary, record: Dictionary) -> Dictionary:
	# Semantic intake validates a provisional record before allocating identity.
	# It cannot refer to an incumbent lifecycle, and must not manufacture an ID.
	if not record.has("id"):
		return {"ok":true} if r.get("action") == "intake" else failure("invalid_condition_source")
	if _authority.get_ref().equipment.authorizes(r,record): return {"ok":true}
	var key: String = _authority.get_ref().collections._key(record.id)
	for operation in _pending.values():
		if _authority.get_ref().collections._key(_receipts[operation].input.id) == key: return failure("recovery_required")
	return {"ok":true}
func _outcome_key(r: Dictionary) -> String:
	return str(r.get("provider"))+":"+str(r.get("outcome"))+":"+_authority.get_ref().collections._key(r.id)
func request_claimed(key: String) -> bool:
	return _receipts.has(key)
func binding_valid(owner: Object, providers: Variant) -> bool:
	if not providers is Dictionary or providers.is_empty(): return false
	for action in providers:
		if action not in ACTIONS or not Paths.valid_id(providers[action]): return false
	for method in ["condition_prepare","condition_phase"]:
		if not owner.has_method(method): return false
		var valid := false
		for signature: Dictionary in owner.get_method_list():
			if signature.name == method: valid = signature.args.size() == 1 and signature.args[0].type == TYPE_DICTIONARY and signature["return"].type == TYPE_DICTIONARY and signature.default_args.is_empty() and (int(signature.flags)&METHOD_FLAG_VARARG) == 0
		if not valid: return false
	return true
func profile(r: Dictionary, record: Dictionary) -> Dictionary:
	var a: RefCounted = _authority.get_ref()
	var mapping: Dictionary = a.equipment._mapping(r,record)
	if not mapping.ok and record.state.enchanted and not record.state.equipped and record.kind in ["accessory","religious","goods"] and a.enchantments.validate(record):
		# Carried powers, including the Rose, can pay without an equip slot.
		mapping = {"ok":true,"value":{"durability":"durable","hand_role":"none","condition":"enchanted-condition"}}
	if not mapping.ok: return mapping
	# This explicit ITEM-owned provenance selection travels with existing exact
	# per-unit state splits/compatibility. A side table alone loses it on new IDs.
	var id: String = record.state.provenance.get("condition-profile",mapping.value.get("condition",""))
	var read: Dictionary = a.equipment.definition(id)
	if not read.ok or read.value.kind != "condition": return failure("required_condition_profile")
	if read.value.durability != mapping.value.durability: return failure("required_condition_migration")
	return {"ok":true,"id":id,"value":read.value,"mapping":mapping.value}
func usable(scope: String, id: Dictionary) -> Dictionary:
	var a: RefCounted = _authority.get_ref()
	if scope != a._scope or scope.is_empty(): return failure("stale_session")
	var key: String = a.collections._key(id)
	if _retired.has(key): return failure("retired_item")
	if _episodes.has(key) and not _episodes[key].complete: return failure("recovery_required")
	for operation in _pending.values():
		if a.collections._key(_receipts[operation].input.id) == key: return failure("recovery_required")
	var read: Dictionary = a.inspect(scope,id)
	if not read.ok: return read
	if a.utility.expired(read.record): return failure("expired")
	for binding: Dictionary in a._contexts.values():
		for context: Dictionary in binding.contexts.values():
			if context.custody != read.record.custody.owner or context.id != read.record.custody.context or not context.has("equipment"): continue
			var p := profile({"layout":context.equipment.layout},read.record)
			if not p.ok: return p
			return failure("broken") if p.value.durability == "durable" and (read.record.maximum_condition <= 0 or read.record.condition == 0) else {"ok":true}
	return failure("required_condition_context")

## Request fixes original source, custody container and revisions. Authorized
## outcome (including phase and amount) must be independently confirmed by owner.
func execute(owner: Object, r: Dictionary) -> Dictionary:
	var a: RefCounted = _authority.get_ref()
	var auth: Dictionary = a.equipment._context(owner,r)
	if not auth.ok: return auth
	r = r.duplicate(true)
	if r.size() != 14 or not Paths.valid_id(r.get("request","")) or r.get("action") not in ACTIONS or not Paths.valid_id(r.get("provider","")) or not Paths.valid_id(r.get("outcome","")) or not a.collections._valid_id(r.get("id")) or not N.integer(r.get("item_revision"),1,9007199254740991) or not N.integer(r.get("equipment_revision"),0,9007199254740991) or not N.integer(r.get("amount"),0,2147483647) or not r.get("profile") is String or (not r.profile.is_empty() and not Paths.valid_id(r.profile)): return failure("invalid_request")
	if auth.value.equipment.get("condition_providers",{}).get(r.action) != r.provider and not combat_request_current(owner,r): return failure("required_condition_provider")
	var key: String = a.operation_key(owner,r)
	if _receipts.has(key):
		if _receipts[key].input != r: return failure("request_conflict")
		if not a._begin(r): return failure("busy")
		return a._end(_deliver(owner,key))
	if a._receipts.has(key) or a._generation.has(key) or a.collections.request_claimed(key) or a.money.request_claimed(key) or a.equipment.request_claimed(key): return failure("request_conflict")
	if pending(r.actor) or a.equipment._pending.has(r.actor): return failure("recovery_required")
	if _outcomes.has(_outcome_key(r)): return failure("outcome_conflict")
	if not a._begin(r): return failure("busy")
	var result := _execute(owner,r,auth.value,key)
	a.equipment._permit.clear()
	_permit.clear()
	var qualified := false
	if result.ok and _combat_active == r.request and r.action == "wear" and not result.new_break:
		var live: Dictionary = a._possessions.get(a._id_key(r.id),{})
		qualified = not live.is_empty() and (a.ordinary_encounter_record(live) or a.utility.qualified_record(live))
	return a._end(result,qualified)

func _execute(owner: Object, r: Dictionary, auth: Dictionary, key: String) -> Dictionary:
	var a: RefCounted = _authority.get_ref()
	var e: RefCounted = a.equipment
	var c: RefCounted = a.collections
	var item_key: String = c._key(r.id)
	if _retired.has(item_key): return failure("retired_item")
	var read: Dictionary = a.inspect(r.session,r.id)
	if not read.ok: return read
	var old: Dictionary = read.record
	if old.revision != r.item_revision or old.custody.get("container") != r.inventory: return failure("stale_item")
	var access: Dictionary = c.access(owner,r,old)
	if not access.ok: return access
	var before: Dictionary = e._actors.get(r.actor,{"revision":0,"items":{},"inventory":r.inventory,"context":r.context,"layout":r.layout}).duplicate(true)
	if before.revision != r.equipment_revision: return failure("stale_equipment")
	var p := profile(r,old)
	if not p.ok: return p
	if old.state.enchanted and p.value.classification == "physical": return failure("required_enchanted_condition_profile")
	if old.quantity != 1 and (p.value.representation != "homogeneous-per-unit-v1" or old.state.representation != "homogeneous-per-unit-v1"): return failure("unsupported_condition_stack")
	var next: Dictionary = old.duplicate(true)
	var target_profile: String = p.id
	var phase := "physical-wear"
	match r.action:
		"wear":
			if p.value.durability == "non-durable": return failure("non_durable")
			next.condition = old.condition-mini(old.condition,r.amount)
			if r.provider=="magic.item-power-v1" and combat_request_current(owner,r):
				var intent: Dictionary = _combat_requests[_combat_active].intent
				if intent.has("member"):
					var model: Dictionary = a.enchantments.profile(old.state.provenance.enchantment)
					if not model.ok or model.signature!=intent.power or intent.member<0 or intent.member>=model.powers.size(): return failure("stale_item")
					var power: Dictionary = model.powers[int(intent.member)]
					if power.cost!=r.amount or not preload("res://scripts/item/power_resources.gd").debit(next,power,int(intent.member),a._core.get_ref().calendar.query().timestamp):
						return failure("insufficient_resource")
		"repair":
			if not p.value.repairable or p.value.durability != "durable": return failure("not_repairable")
			next.condition = old.condition+mini(old.maximum_condition-old.condition,r.amount)
		"charge":
			if p.value.charge.is_empty() or not old.state.resources.has(p.value.charge): return failure("required_charge_resource")
			if old.state.resources[p.value.charge] < r.amount: return failure("insufficient_resource")
			next.state.resources[p.value.charge] -= r.amount
		"maximum":
			if p.value.durability != "durable" or r.amount == 0: return failure("required_condition_migration")
			next.maximum_condition = r.amount
			next.condition = mini(old.condition,r.amount)
		"profile":
			var replacement: Dictionary = e.definition(r.profile)
			if not replacement.ok or replacement.value.kind != "condition": return failure("required_condition_profile")
			if not replacement.value.charge.is_empty() and old.state.resources.get(replacement.value.charge,0) > replacement.value.charge_maximum: return failure("required_condition_migration")
			# Removing durability/resource models is an explicit future migration.
			if replacement.value.durability != p.value.durability or replacement.value.representation != p.value.representation: return failure("required_condition_migration")
			if replacement.value.charge != p.value.charge:
				if not p.value.charge.is_empty() or replacement.value.charge.is_empty() or old.state.resources.has(replacement.value.charge) or r.amount > replacement.value.charge_maximum: return failure("required_condition_migration")
				# Explicit authorized first resource-model migration, never a refill.
				next.state.resources[replacement.value.charge] = r.amount
			elif r.amount != 0: return failure("invalid_request")
			target_profile = r.profile
			next.state.provenance["condition-profile"] = target_profile
	if r.action != "profile" and not r.profile.is_empty(): return failure("invalid_request")
	var breaks: bool = old.condition > 0 and next.condition == 0
	var exhausted: bool = r.action == "charge" and r.amount > 0 and old.state.resources[p.value.charge] > 0 and next.state.resources[p.value.charge] == 0 and p.value.charge_fate == "destroy"
	var lifecycle: bool = breaks or exhausted
	if lifecycle and old.quantity != 1: return failure("unsupported_condition_stack","Break/exhaustion requires one original source; no implicit splitting or resource loss.")
	if lifecycle and (old.state.quest or p.mapping.has("removal")):
		if p.value.protected != "participant" or (p.mapping.has("removal") and p.mapping.removal.forced != "compatible-break"): return failure("incompatible_break_protection")
	var requirements: Array = []
	if lifecycle and (old.state.quest or p.mapping.has("removal")):
		if p.value.protection_provider not in auth.equipment.get("condition_participants",[]): return failure("required_protection_participant")
		if p.mapping.has("removal") and p.mapping.removal.provider not in auth.equipment.get("removal_providers",[]): return failure("required_removal_provider")
		requirements.append(p.value.protection_provider)
	if breaks and not p.value.breaks.is_empty():
		if p.value.breaks not in auth.equipment.get("condition_participants",[]): return failure("required_breaks_participant")
		requirements.append(p.value.breaks)
	var event := {"contract":"item-condition-v1","session":r.session,"operation":key,"outcome":r.outcome,"provider":r.provider,"actor":r.actor,"action":r.action,"request":r.duplicate(true),"requirements":requirements,"before":old.duplicate(true),"after":next.duplicate(true),"profile":p.value.duplicate(true),"profile_id":p.id,"target_profile":target_profile,"break":breaks,"exhausted":exhausted,"episode":key if lifecycle else "","phase":phase}
	var revision: Variant = owner.collection_revision()
	var traits: Dictionary = e._traits(r)
	if not traits.ok: return traits
	var authorizer: Object = _authorizer(owner,r) if combat_request_current(owner,r) else owner
	var admitted: Dictionary = c._provider_result(authorizer.condition_prepare(event.duplicate(true)))
	if not admitted.ok: return admitted
	if admitted.size() != 4 or admitted.get("participants") != requirements or admitted.get("contract") != "item-condition-v1" or admitted.get("phase") not in ["physical-wear","committed-power","committed-charge","repair","charge","maximum","profile"]: return failure("invalid_condition_authorization")
	phase = admitted.phase
	if (r.action == "wear" and phase not in ["physical-wear","committed-power"]) or (r.action == "charge" and phase not in ["charge","committed-charge"]) or (r.action not in ["wear","charge"] and phase != r.action): return failure("invalid_condition_authorization")
	if phase == "committed-power" and old.condition < r.amount: return failure("insufficient_resource")
	event.phase = phase
	if not a.context(owner,r).ok: return failure("stale_session")
	var transition := {}
	var held := {}
	var after := before.duplicate(true)
	if lifecycle:
		var departed: Dictionary = next.duplicate(true)
		departed.state.equipped = false
		after.items.erase(item_key)
		after.revision += 1
		var plan := {item_key:departed}
		if old.state.enchanted:
			held = a.enchantments.held.prepare(r.actor,{},plan)
			if not held.ok: return held
		var protection: Dictionary = e._protection_plan(r,before,plan,{})
		if not protection.ok: return protection
		var powers: Dictionary = e._power_plan(r,before,plan,{},auth)
		if not powers.ok: return powers
		# Public operation keys have three colon-free ID components. A fourth
		# component reserves a disjoint namespace without claiming caller IDs.
		transition = {"contract":e.TRANSITION,"provider":auth.equipment.provider,"session":r.session,"operation":"condition-cleanup:"+key,"condition_operation":key,"actor":r.actor,"inventory":r.inventory.duplicate(true),"layout":r.layout,"action":"break","before":before.items.duplicate(true),"after":after.items.duplicate(true),"outgoing":[before.items[item_key].duplicate(true)] if before.items.has(item_key) else [],"incoming":{},"hand_role":p.mapping.hand_role,"protection":protection,"powers":powers.sources,"removal":[],"phase":"complete"}
		if not powers.sources.is_empty() or e._has_powers(r,before):
			if not owner.has_method("equipment_powers_prepare"): return failure("required_participant")
			var prepared: Dictionary = c._provider_result(owner.equipment_powers_prepare(transition.duplicate(true)))
			if not prepared.ok: return prepared
	var changed: bool = next != old or target_profile != p.id
	if changed: next.revision += 1
	event.after = next.duplicate(true)
	var guard := func() -> Dictionary:
		if owner.collection_revision() != revision or e._traits(r) != traits or e._actors.get(r.actor,{"revision":0,"items":{}}).get("revision") != before.revision: return failure("stale_admission")
		return {"ok":true}
	e._permit = {"session":r.session,"request":r.request,"context":r.context,"items":[item_key]}
	if not lifecycle and r.action == "wear" and combat_request_current(owner,r):
		a.prepare_encounter_wear(next)
	var committed: Dictionary = c._commit(owner,r.merged({"action":"condition"},true),{item_key:next},[],"condition",Callable(),guard) if changed or lifecycle else {"ok":true,"committed":true,"changes":[]}
	e._permit.clear()
	if not committed.ok: return committed
	_profiles[item_key] = target_profile
	var outcome := {"ok":true,"committed":true,"kind":"condition","condition":next.condition,"maximum_condition":next.maximum_condition,"applied":absi(next.condition-old.condition),"item_revision":next.revision,"episode":event.episode,"new_break":breaks,"retired":false,"equipment_revision":after.revision,"changes":committed.changes}
	if not lifecycle and next.condition == 0: outcome.episode = _episodes.get(item_key,{}).get("operation","")
	if r.action == "charge":
		outcome.applied = r.amount
		outcome["resource"] = p.value.charge
		outcome["remaining"] = next.state.resources[p.value.charge]
	_outcomes[_outcome_key(r)] = key
	_receipts[key] = {"input":r.duplicate(true),"event":event,"outcome":outcome,"cleanup":transition,"payload_done":phase not in ["committed-power","committed-charge"],"protected_done":requirements.is_empty(),"bindings_done":not lifecycle,"cleanup_done":not lifecycle,"breaks_done":not breaks or p.value.breaks.is_empty(),"feedback_done":not breaks,"retirement_done":not lifecycle or (not exhausted and p.value.fate != "destroy"),"complete":false}
	if lifecycle or phase in ["committed-power","committed-charge"]:
		_pending[r.actor] = key
		var gate_owner: String = "condition-recovery-"+r.actor
		_receipts[key]["gate_owner"] = gate_owner
		var gate: int = a._core.get_ref().gates.acquire(gate_owner,r.session,["simulation","input"])
		if not a.context(owner,r).ok: return failure("stale_session")
		_receipts[key]["gate"] = gate
	if lifecycle:
		_episodes[item_key] = {"operation":key,"complete":false,"number":int(_episodes.get(item_key,{}).get("number",0))+1,"physical":breaks}
		var gate_owner: String = _receipts[key].gate_owner
		if not a.context(owner,r).ok: return failure("stale_session")
		# Zero condition is already unusable and gated. Last-condition powers
		# finish against retained source bindings before actual cleanup publication.
		var cleanup_key: String = transition.operation
		e._receipts[cleanup_key] = {"input":r.duplicate(true),"outcome":{"ok":true,"committed":true,"equipment_revision":after.revision},"transition":transition,"delivered":false,"powers_delivered":transition.powers.is_empty() and not e._has_powers(r,before),"protection_delivered":false,"gate_owner":gate_owner+"-cleanup","gate":0}
		if held.has("state"):
			held.state.break_key = item_key
			e._receipts[cleanup_key]["held"] = held.state
		e._pending[r.actor] = cleanup_key
		var cleanup_gate: int = a._core.get_ref().gates.acquire(gate_owner+"-cleanup",r.session,["simulation","input"])
		if not a.context(owner,r).ok: return failure("stale_session")
		e._receipts[cleanup_key].gate = cleanup_gate
	return _deliver(owner,key)

func _deliver(owner: Object, key: String) -> Dictionary:
	var receipt: Dictionary = _receipts[key]
	if receipt.complete: return receipt.outcome.duplicate(true)
	var a: RefCounted = _authority.get_ref()
	var r: Dictionary = receipt.input
	var item_key: String = a.collections._key(r.id)
	for phase in ["payload","protected","cleanup","breaks","feedback","retirement"]:
		var field: String = phase+"_done"
		if receipt[field]: continue
		var result := {}
		if phase == "cleanup":
			if not receipt.bindings_done:
				var removed := _remove_bindings(owner,receipt)
				if not a.context(owner,r).ok: return failure("stale_session")
				if not removed.ok: return {"ok":false,"kind":"recovery_required","committed":true,"obligations":["bindings"],"outcome":receipt.outcome.duplicate(true)}
			# Equipment delivery has its own per-owner receipts and freshness fences.
			result = a.equipment._deliver(owner,receipt.cleanup.operation)
		elif phase == "retirement":
			var read: Dictionary = a.inspect(r.session,r.id)
			if not read.ok: return failure("required_retirement_recovery")
			a.equipment._permit = {"session":r.session,"request":r.request,"context":r.context,"items":[item_key]}
			result = a.collections._commit(owner,r.merged({"action":"retire-broken"},true),{item_key:{}},[],"retire-broken")
			a.equipment._permit.clear()
			if result.ok:
				_retired[item_key] = {"id":r.id.duplicate(true),"episode":key,"source":receipt.event.before.duplicate(true)}
				receipt.outcome.retired = true
		else:
			var event: Dictionary = receipt.event.duplicate(true)
			event["delivery"] = phase
			# One declared Breaks invocation. Reentrant requests encounter ITEM's
			# operation lock, so a payload cannot recursively spend/break this source.
			var authorizer: Object = _authorizer(owner,r) if combat_request_current(owner,r) else owner
			result = a.collections._provider_result(authorizer.condition_phase(event))
		if not a.context(owner,r).ok: return failure("stale_session")
		if not result.ok: return {"ok":false,"kind":"recovery_required","committed":true,"obligations":[phase],"outcome":receipt.outcome.duplicate(true)}
		receipt[field] = true
	receipt.complete = true
	if _pending.get(r.actor) == key:
		if _episodes.get(item_key,{}).get("operation") == key: _episodes[item_key].complete = true
		_pending.erase(r.actor)
		a._core.get_ref().gates.release(receipt.gate,receipt.gate_owner)
	if not a.context(owner,r).ok: return failure("stale_session")
	# Publish only committed disclosed facts. Cold reconstruction never emits.
	var event: Dictionary = receipt.event
	var warning: int = event.profile.warning_percent
	var warned: bool = r.action == "wear" and warning > 0 and event.after.condition > 0 and event.before.condition*100 > event.before.maximum_condition*warning and event.after.condition*100 <= event.after.maximum_condition*warning
	if receipt.outcome.new_break or warned:
		notice_ready.emit({"session":r.session,"actor":r.actor,"operation":key,"id":r.id.duplicate(true),"kind":"break" if receipt.outcome.new_break else "low-condition","text":"An item has broken." if receipt.outcome.new_break else "An item is in poor condition."})
	if not a.context(owner,r).ok: return failure("stale_session")
	return receipt.outcome.duplicate(true)

func _remove_bindings(owner: Object, receipt: Dictionary) -> Dictionary:
	var a: RefCounted = _authority.get_ref()
	var r: Dictionary = receipt.input
	var found: Dictionary = a.inspect(r.session,r.id)
	if not found.ok: return found
	var record: Dictionary = found.record
	if record != receipt.event.after: return failure("stale_cleanup_source")
	if record.state.equipped:
		record.state.equipped = false
		record.revision += 1
		a.equipment._permit = {"session":r.session,"request":r.request,"context":r.context,"items":[a.collections._key(r.id)]}
		var committed: Dictionary = a.collections._commit(owner,r.merged({"action":"break"},true),{a.collections._key(r.id):record},[],"break")
		a.equipment._permit.clear()
		if not committed.ok: return committed
	var arrangement: Dictionary = a.equipment._actors.get(r.actor,{"inventory":r.inventory,"context":r.context,"layout":r.layout}).duplicate(true)
	arrangement.items = receipt.cleanup.after.duplicate(true)
	arrangement.revision = receipt.outcome.equipment_revision
	a.equipment._actors[r.actor] = arrangement
	receipt.outcome.item_revision = record.revision
	receipt.bindings_done = true
	return {"ok":true}

## Owner retention, not native SAVE. Loading zero never synthesizes an episode.
func retention(owner: Object, r: Dictionary) -> Dictionary:
	var a: RefCounted = _authority.get_ref()
	var auth: Dictionary = a.equipment._context(owner,r)
	if not auth.ok: return auth
	if not a._operation.is_empty(): return failure("busy")
	var receipts := {}
	var episodes := {}
	var profiles := {}
	var retired := {}
	var records := {}
	var outcomes := {}
	for key in _receipts:
		if _receipts[key].input.actor != r.actor: continue
		receipts[key] = _receipts[key].duplicate(true)
		outcomes[_outcome_key(_receipts[key].input)] = key
		var item_key: String = a.collections._key(_receipts[key].input.id)
		if a._possessions.has(item_key): records[item_key] = a._possessions[item_key].duplicate(true)
		if _episodes.has(item_key): episodes[item_key] = _episodes[item_key].duplicate(true)
		if _profiles.has(item_key): profiles[item_key] = _profiles[item_key]
		if _retired.has(item_key): retired[item_key] = _retired[item_key].duplicate(true)
	return {"ok":true,"snapshot":{"schema":"item-condition-v1","actor":r.actor,"content":a.definitions.content_ticket(),"receipts":receipts,"episodes":episodes,"profiles":profiles,"retired":retired,"records":records,"outcomes":outcomes,"counters":a.counters(),"pending":_pending.get(r.actor,"")}}

## Controlled owner reconstruction after possessions/counters were hydrated by
## their owners. It cannot create items, retire IDs, pay costs or invoke phases.
## Native SAVE still rejects equipment/condition contexts and pending payloads.
func reconstruct(owner: Object, r: Dictionary, snapshot: Dictionary) -> Dictionary:
	var a: RefCounted = _authority.get_ref()
	var auth: Dictionary = a.equipment._context(owner,r)
	if not auth.ok: return auth
	if not auth.value.equipment.has("condition_providers") or not owner.has_method("condition_reconstruct_prepare"): return failure("required_condition_participant")
	if not a._core.get_ref()._plain_data(snapshot,true) or snapshot.size() != 11 or snapshot.get("schema") != "item-condition-v1" or snapshot.get("actor") != r.actor or snapshot.get("content") != a.definitions.content_ticket() or snapshot.get("counters") != a.counters(): return failure("incompatible_condition_retention")
	snapshot = snapshot.duplicate(true)
	for field in ["receipts","episodes","profiles","retired","records","outcomes"]:
		if not snapshot.get(field) is Dictionary: return failure("incompatible_condition_retention")
	if snapshot.get("pending") != "": return failure("unsupported_pending_condition_restore","Required pending phase participants must reconstruct before play; save temporarily blocked.")
	if not _receipts.is_empty() or not _pending.is_empty(): return failure("condition_already_reconstructed")
	for key in snapshot.records:
		if snapshot.records[key] != a._possessions.get(key): return failure("incompatible_condition_records")
	for key in snapshot.retired:
		if a._possessions.has(key) or snapshot.retired[key].get("id") == null or a.collections._key(snapshot.retired[key].id) != key: return failure("incompatible_condition_retirement")
	for key in snapshot.profiles:
		var p: Dictionary = a.equipment.definition(snapshot.profiles[key])
		if not p.ok or p.value.kind != "condition" or (not snapshot.records.has(key) and not snapshot.retired.has(key)): return failure("incompatible_condition_profile")
	for key in snapshot.receipts:
		var receipt: Variant = snapshot.receipts[key]
		if not receipt is Dictionary or receipt.get("complete") != true or not receipt.get("input") is Dictionary or not receipt.get("event") is Dictionary or not receipt.get("outcome") is Dictionary: return failure("incompatible_condition_receipt")
		for phase in ["payload","protected","bindings","cleanup","breaks","feedback","retirement"]:
			if receipt.get(phase+"_done") != true: return failure("unsupported_pending_condition_restore")
		var input: Dictionary = receipt.input
		if input.get("actor") != r.actor or snapshot.outcomes.get(_outcome_key(input)) != key or a.operation_key(owner,input) != key: return failure("incompatible_condition_receipt")
		var item_key: String = a.collections._key(input.id)
		if not snapshot.records.has(item_key) and not snapshot.retired.has(item_key): return failure("incompatible_condition_records")
	for key in snapshot.episodes:
		var episode: Variant = snapshot.episodes[key]
		if not episode is Dictionary or episode.get("complete") != true or not snapshot.receipts.has(episode.get("operation")) or not N.integer(episode.get("number"),1,2147483647): return failure("incompatible_condition_episode")
	if not a._begin(r): return failure("busy")
	var checked: Dictionary = a.collections._provider_result(owner.condition_reconstruct_prepare(snapshot.duplicate(true)))
	if not a.context(owner,r).ok: return a._end(failure("stale_session"))
	if not checked.ok: return a._end(checked)
	# Recheck actual current facts after the pure participant callback.
	for key in snapshot.records:
		if a._possessions.get(key) != snapshot.records[key]: return a._end(failure("stale_admission"))
	_receipts = snapshot.receipts.duplicate(true)
	_episodes = snapshot.episodes.duplicate(true)
	_profiles = snapshot.profiles.duplicate(true)
	_retired = snapshot.retired.duplicate(true)
	_outcomes = snapshot.outcomes.duplicate(true)
	return a._end({"ok":true,"kind":"condition_reconstructed"})

func release_combat(owner: Object, intent: Dictionary) -> Dictionary:
	var a: RefCounted = _authority.get_ref()
	if owner not in [a._core.get_ref().physical,a.enchantments] or not owner.wear_current(intent) or not _combat_active.is_empty(): return failure("unauthorized_combat_release")
	var pending_request: Dictionary = _combat_requests.get(intent.operation,{})
	if pending_request.is_empty(): return {"ok":true}
	if pending_request.intent != intent: return failure("changed_combat_release")
	var requester: Object = pending_request.requester.get_ref()
	if requester == null: return failure("stale_combat_release")
	var key: String = a.operation_key(requester,pending_request.request)
	var receipt: Dictionary = _receipts.get(key,{})
	if not receipt.is_empty():
		if not receipt.complete: return failure("unfinished_combat_condition")
		var item_key: String = a.collections._key(receipt.input.id)
		_profiles.erase(item_key) # Current per-unit provenance/mapping owns selection.
		if _episodes.get(item_key,{}).get("operation") == key: _episodes.erase(item_key)
		if _retired.get(item_key,{}).get("episode") == key: _retired.erase(item_key)
		_outcomes.erase(_outcome_key(receipt.input))
		var cleanup: String = receipt.cleanup.get("operation","")
		if not cleanup.is_empty():
			a.equipment._receipts.erase(cleanup)
			a._core.get_ref().player_combat.release_condition_transition(self,cleanup)
		_receipts.erase(key)
	_combat_requests.erase(intent.operation)
	return {"ok":true}
