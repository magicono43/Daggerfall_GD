extends RefCounted
## Owned collaborator; possessions live only in construction_owner._possessions.
## Plans contain detached touched records; no callbacks during owned commitment.
const Policy = preload("res://scripts/data/item_collections.gd")
const IDs = preload("res://scripts/item/identity_allocator.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
const LIMIT := 2147483647
const MAX_PLAN_ENTRIES := 65536 # Technical staging bound, not a gameplay stack cap.
var _authority: WeakRef
var _containers := {}
var _members := {} # container key -> identity-key set; no second possession store.
var _ordered := {} # Owner-maintained stable order for retrieval; UI cannot reorder.
var _policies := {} # Run-locked DATA lookups, scoped to this session publication.
var _receipts := {}
var _delivery_owners := {} # Only until the actual requester accepts committed delivery.
var _busy := false
var _serial := 0

func _init(authority: RefCounted) -> void:
	_authority = weakref(authority)
func retire() -> void:
	_containers.clear()
	_members.clear()
	_ordered.clear()
	_policies.clear()
	_receipts.clear()
	_delivery_owners.clear()

func release_delivery(owner: Object, request: Dictionary) -> Dictionary:
	# Closing an access lease cannot strand already committed delivery. The exact
	# weak requester and input authorize release, never another inventory mutation.
	for key in _delivery_owners:
		if _delivery_owners[key].get_ref() == owner and _receipts[key].input == request:
			_receipts.erase(key)
			_delivery_owners.erase(key)
			return {"ok":true}
	return {"ok":true}

## Paired construction/insertion acceptance still has the live context.
## Release only the exact successful insert, never a reference-only result.
func _accept_insert(owner: Object, request: Dictionary) -> bool:
	var key: String = _authority.get_ref().operation_key(owner,request)
	if not _delivery_owners.has(key) or _delivery_owners[key].get_ref() != owner: return false
	if _receipts[key].input != request or _receipts[key].outcome.kind != "insert": return false
	_receipts.erase(key)
	_delivery_owners.erase(key)
	return true

func request_claimed(key: String) -> bool:
	return _authority.get_ref().loot.claimed(key) or _receipts.has(key) or _authority.get_ref().money.request_claimed(key) or _authority.get_ref().equipment.request_claimed(key) or _authority.get_ref().condition.request_claimed(key)
func failure(kind: String, reason := "") -> Dictionary:
	return {"ok":false,"kind":kind,"reason":reason}
func _provider_result(value: Variant) -> Dictionary:
	var authority: RefCounted = _authority.get_ref()
	if not value is Dictionary or not authority._core.get_ref()._plain_data(value,true) or typeof(value.get("ok")) != TYPE_BOOL: return failure("provider_failure","Malformed provider response.")
	if not value.ok and (not value.get("kind") is String or not Policy.Paths.valid_id(value.kind)): return failure("provider_failure","Failed provider response requires a stable kind.")
	if value.has("reason") and not value.reason is String: return failure("provider_failure","Provider reason must be text.")
	return value.duplicate(true)
func binding_valid(owner: Object, value: Variant) -> bool:
	if not value is Dictionary or value.size() != 2 or not Policy.Paths.valid_id(value.get("provider","")) or not value.get("types") is Array: return false
	var declarations: Array[Dictionary] = _authority.get_ref().visit_custody._binding_methods(owner)
	if owner.has_method("collection_admission_context_only") and not preload("res://scripts/item/accounting.gd").signature_in(declarations,"collection_admission_context_only",1,TYPE_BOOL): return false
	for method in ["collection_admit","collection_state","collection_intake","collection_now","collection_revision"]:
		if not owner.has_method(method): return false
		var signature_ok := false
		for declaration: Dictionary in declarations:
			if declaration.name != method: continue
			var query: bool = method in ["collection_now","collection_revision"]
			signature_ok = declaration.args.size() == (0 if query else 1) and declaration["return"].type == (TYPE_INT if query else TYPE_DICTIONARY) and declaration.default_args.is_empty() and (int(declaration.flags) & METHOD_FLAG_VARARG) == 0
			if not query and signature_ok: signature_ok = declaration.args[0].type == TYPE_DICTIONARY
		if not signature_ok: return false
	var seen := {}
	for type in value.types:
		if not type is String or seen.has(type): return false
		seen[type] = true
		var read: Dictionary = _authority.get_ref().definitions.query(Policy.DOMAIN,"policies",type)
		if not read.ok or read.record.value.kind != "type" or read.record.value.provider != value.provider or read.record.value.provider.begins_with("pending."): return false
	return true
func _key(id: Dictionary) -> String:
	return str(id.get("category",""))+":"+str(id.get("number",""))
func _valid_id(id: Variant, category := "") -> bool:
	return id is Dictionary and id.size() == 2 and id.get("category") in (["item","stack"] if category.is_empty() else [category]) and IDs.valid(id.get("number"))
func _container(owner: Object, request: Dictionary, id: Variant) -> Dictionary:
	if not _valid_id(id,"container") or not _containers.has(_key(id)): return failure("missing_collection")
	var c: Dictionary = _containers[_key(id)]
	var auth: Dictionary = _authority.get_ref().context(owner,request.merged({"context":c.context},true))
	if not auth.ok: return auth
	if not auth.value.has("collections") or auth.value.custody != c.owner: return failure("unauthorized")
	if auth.value.has("capacity") and auth.value.capacity.kind == "wagon":
		var capacity: RefCounted = _authority.get_ref().capacity
		var spatial: Dictionary = capacity._context(owner,request.merged({"context":c.context},true),auth.value.capacity)
		if not spatial.ok: return spatial
		if not _authority.get_ref().context(owner,request.merged({"context":c.context},true)).ok: return failure("stale_session")
		var accessed: Dictionary = capacity.access(auth.value.capacity,spatial)
		if not accessed.ok: return accessed
	return {"ok":true,"record":c.duplicate(true),"authorization":auth.value}
func access(owner: Object, request: Dictionary, record: Dictionary) -> Dictionary:
	var a: Dictionary = _authority.get_ref().context(owner,request)
	if not a.ok: return a
	if record.custody.owner != a.value.custody or record.custody.context != request.context: return failure("unauthorized")
	if record.state.summoned and _authority.get_ref().utility.expired(record): return failure("expired")
	if record.custody.has("container"):
		var c := _container(owner,request,record.custody.container)
		if not c.ok: return c
		if not _members[_key(record.custody.container)].has(_key(record.id)): return failure("invalid_membership")
	return {"ok":true}
func _policy(record: Dictionary, offer_only := false) -> Dictionary:
	var owner: RefCounted = _authority.get_ref()
	if record.has("money"): return owner.money.policy(record)
	var cache_key: String = str(record.get("stack_type",""))+":"+str(record.get("profile",""))
	if not _policies.has(cache_key):
		var loaded: Dictionary = owner.definitions.query(Policy.DOMAIN,"policies",record.get("stack_type",""))
		if not loaded.ok or loaded.record.value.kind != "type": return failure("missing_definition")
		var type_value: Dictionary = loaded.record.value
		var template_value: Variant = null
		var cap_value: int = int(type_value.cap)
		var provenance: Dictionary = type_value.provenance
		var specific: Dictionary = owner.definitions.query(Policy.DOMAIN,"policies","template-"+record.profile)
		if specific.ok:
			if specific.record.value.kind != "template" or specific.record.value.type != record.stack_type: return failure("invalid_definition")
			template_value = specific.record.value.eligible
			cap_value = int(specific.record.value.cap)
			# The type source remains available in contract.provenance.
			provenance = specific.record.value.provenance
		_policies[cache_key] = {"contract":type_value.duplicate(true),"override":template_value,"cap":cap_value,"provenance":provenance.duplicate(true)}
	var resolved: Dictionary = _policies[cache_key]
	var type: Dictionary = resolved.contract
	var reason := Policy.state_reason(record.get("state"),type,record)
	if not reason.is_empty(): return failure("unsupported_state",reason)
	# A merchant offer moves nothing. It needs the transfer guards but
	# cannot invoke stacking formulas outside an ITEM operation.
	if offer_only:
		if type.provider!="builtin.ordinary-v1": return failure("required_provider")
		return {"ok":true,"contract":type.duplicate(true)}
	var s: Dictionary = record.state
	if record.kind == "light" and (record.identity_category != "stack" or s.resources.get("lit",0) == 1):
		return {"ok":true,"eligible":false,"reason":"individual-light","cap":1,"contract":type.duplicate(true),"provenance":resolved.provenance.duplicate(true),"provider":type.provider}
	if s.has("coating"):
		return {"ok":true,"eligible":false,"reason":"individual-weapon","cap":1,"contract":type.duplicate(true),"provenance":resolved.provenance.duplicate(true),"provider":"builtin.ordinary-v1"}
	var result: Dictionary = owner._formula("item.eligible",{"default":type.eligible,"template":resolved.override,"restrictions":type.restrictions,"state":{"equipped":s.equipped,"quest":s.quest,"enchanted":s.enchanted,"summoned_nonarrow":s.summoned and record.stack_type != "arrow"}})
	if not result.ok: return result
	return {"ok":true,"eligible":result.value == 1,"reason":"eligible" if result.value == 1 else "policy_or_instance_denied","layers":{"default":type.eligible,"template":resolved.override,"instance":result.value,"restriction_overrides":type.restrictions.duplicate()},"cap":resolved.cap,"contract":type.duplicate(true),"provenance":resolved.provenance.duplicate(true),"provider":result.provider}
func _compatible(a: Dictionary, b: Dictionary) -> Dictionary:
	if a.state.quest or b.state.quest: return {"ok":true,"compatible":false}
	var ap := _policy(a)
	if not ap.ok: return ap
	var bp := _policy(b)
	if not bp.ok: return bp
	return {"ok":true,"compatible":ap.eligible and bp.eligible and compatibility_key(a,ap.contract) == compatibility_key(b,bp.contract)}
func compatibility_key(record: Dictionary, contract: Dictionary = {}) -> Dictionary:
	# Explicit state key: excludes IDs, revisions, custody and wearer presentation.
	var result := {}
	for field in ["definition","profile","stack_type","kind","category","material","style","dye","condition","maximum_condition","value","weight_kg","weight_nanokg","state"]:
		result[field] = record.get(field)
	result = result.duplicate(true)
	if record.has("money"): result.money = record.money.duplicate(true)
	if record.has("money"): result.origin = record.get("origin",{}).duplicate(true)
	if contract.get("state_rule") == "set-content-v1":
		for field in contract.contents:
			if contract.contents[field] == "key-set": result.state.contents[field].sort()
	return result
func _now(owner: Object) -> Dictionary:
	var value: Variant = owner.collection_now()
	if not (value is int and value >= 0) and not N.integer(value,0,9007199254740991): return failure("provider_failure","Native game milliseconds required.")
	return {"ok":true,"value":int(value)}
func _state_check(owner: Object, request: Dictionary, record: Dictionary, action: String) -> Dictionary:
	if record.has("id") and _authority.get_ref().outdoor.held(_key(record.id)): return failure("required_provider")
	if record.has("money"): return _authority.get_ref().money.state_check(owner,request,record,action)
	var p := _policy(record,action=="merchant-offer")
	if not p.ok: return p
	var clock := _now(owner)
	if not clock.ok: return clock
	if record.state.expiry != 0 and record.state.expiry <= clock.value: return failure("expired")
	if action == "reference": return p
	# Semantic intake checks a provisional record before allocating an ID.
	# Only existing identities can have pending coating or Identify work.
	if record.has("id") and _authority.get_ref().coatings.locked(record.id): return failure("required_followup_pending")
	var condition_status: Dictionary = _authority.get_ref().condition.mutation_status(request,record)
	if not condition_status.ok: return condition_status
	if record.state.equipped and not _authority.get_ref().equipment.authorizes(request,record): return failure("required_equipment_transition","Remove equipment through its owner before transferring it.")
	if record.state.quest:
		if _authority.get_ref().quest.permits(record,action,request): return p
		return failure("quest_restricted","You cannot remove this item.")
	if p.contract.provider == "builtin.ordinary-v1":
		var a: RefCounted = _authority.get_ref()
		if not record.state.bindings.is_empty(): return failure("required_provider")
		if (record.state.enchanted or record.kind in a.Data.SPECIAL_TYPES) and not a.special_record(record): return failure("required_provider")
		if record.has("id") and a.utility.identification_pending(record.id): return failure("required_followup_pending")
		if record.kind in ["drug","potion","map"]:
			if not a._using.is_empty() or action == "consume": return failure("required_item_action")
			if record.kind in ["potion","drug"] and not a._core.get_ref().health_effects.potions.capture_ready(): return failure("required_followup_pending")
	if p.contract.provider != "builtin.ordinary-v1":
		var auth: Dictionary = _authority.get_ref().context(owner,request)
		if not auth.ok: return auth
		if record.stack_type not in auth.value.collections.types or p.contract.provider != auth.value.collections.provider: return failure("required_provider")
		var result := _provider_result(owner.collection_state({"session":request.session,"operation":request.request,"action":action,"type":record.stack_type,"contract":p.contract.duplicate(true),"record":record.duplicate(true)}))
		if not result.ok: return result.duplicate(true)
	return p
func _records(container: Dictionary, plan: Dictionary = {}, accessible_only := false) -> Array:
	var owner: RefCounted = _authority.get_ref()
	var result: Array = []
	# Membership is already indexed in stable ID order. Replacement and
	# removal keep that order. Only incoming entries may require a new sort.
	var id := _key(container)
	var members: Dictionary = _members.get(id,{})
	for key: String in _ordered.get(id,[]):
		var r: Dictionary = plan[key] if plan.has(key) else owner._possessions.get(key,{})
		if accessible_only and not r.is_empty() and r.state.summoned and owner.utility.expired(r): continue
		if not r.is_empty() and r.custody.get("container") == container: result.append(r.duplicate(true))
	var retained := result.size()
	for key in plan:
		if members.has(key): continue
		var r: Dictionary = plan[key]
		if not r.is_empty() and r.custody.get("container") == container: result.append(r.duplicate(true))
	if result.size() == retained: return result
	result.sort_custom(func(a: Dictionary,b: Dictionary):
		if a.id.category != b.id.category: return a.id.category < b.id.category
		var ap: bool = str(a.id.number).begins_with("pending-")
		var bp: bool = str(b.id.number).begins_with("pending-")
		if ap != bp: return not ap
		if ap: return int(str(a.id.number).trim_prefix("pending-")) < int(str(b.id.number).trim_prefix("pending-"))
		return IDs.less(a.id,b.id))
	return result
func entry_count(owner: Object, request: Dictionary, container: Dictionary) -> Dictionary:
	var admitted := _container(owner,request,container)
	if not admitted.ok: return admitted
	return {"ok":true,"count":_ordered[_key(container)].size(),"revision":admitted.record.revision}
## Detached current membership metadata for WORLD/AV. This read grants no
## access lease, transfer or assignment authority and copies no item records.
func contents_summary(scope: String, container: Dictionary) -> Dictionary:
	if scope.is_empty() or scope != _authority.get_ref()._scope or not _valid_id(container,"container"): return failure("stale_session")
	var key := _key(container)
	if not _containers.has(key): return failure("missing_collection")
	var record: Dictionary = _containers[key]
	return {"ok":true,"owner":record.owner,"context":record.context,"count":_ordered[key].size(),"revision":record.revision}
func projection(owner: Object, request: Dictionary, container: Dictionary) -> Dictionary:
	var auth: Dictionary = _authority.get_ref().context(owner,request)
	if not auth.ok: return auth
	var c := _container(owner,request,container)
	if not c.ok: return c
	return {"ok":true,"collection":c.record,"entries":_records(container,{},true)}
func query(owner: Object, request: Dictionary, container: Dictionary, filters: Dictionary) -> Dictionary:
	var authority: RefCounted = _authority.get_ref()
	var auth: Dictionary = authority.context(owner,request)
	if not auth.ok: return auth
	if not authority._core.get_ref()._plain_data(filters,true): return failure("invalid_filter")
	for field in filters:
		if field not in ["profile","type","quest","enchanted","summoned_first"]: return failure("invalid_filter")
		if field in ["profile","type"]:
			if not filters[field] is String or not Policy.Paths.valid_id(filters[field]): return failure("invalid_filter")
		elif typeof(filters[field]) != TYPE_BOOL: return failure("invalid_filter")
	if filters.has("profile"):
		var profile: Dictionary = authority.definition(filters.profile)
		if not profile.ok or profile.record.value.kind != "template": return failure("missing_definition")
	if filters.has("type"):
		var type: Dictionary = authority.definitions.query(Policy.DOMAIN,"policies",filters.type)
		if not type.ok or type.record.value.kind != "type": return failure("missing_definition")
	var view := _container(owner,request,container)
	if not view.ok: return view
	if not authority._begin(request): return failure("busy")
	var clock := _now(owner)
	if not clock.ok: return authority._end(clock)
	var candidates: Array = []
	for key: String in _ordered[_key(container)]:
		var r: Dictionary = authority._possessions[key]
		if r.state.expiry != 0 and r.state.expiry <= clock.value: continue
		if filters.has("profile") and filters.profile != r.profile: continue
		if filters.has("type") and filters.type != r.stack_type: continue
		if not filters.get("quest",false) and r.state.quest: continue
		if not filters.get("enchanted",false) and r.state.enchanted: continue
		var valid := _policy(r)
		if not valid.ok: return authority._end(valid)
		candidates.append(r.duplicate(true))
		if not filters.get("summoned_first",false): break
	if filters.get("summoned_first",false):
		candidates.sort_custom(func(a: Dictionary,b: Dictionary):
			if a.state.summoned != b.state.summoned: return a.state.summoned
			if a.state.summoned and a.state.expiry != b.state.expiry: return a.state.expiry < b.state.expiry
			return IDs.less(a.id,b.id))
	if not authority.context_current(owner,request): return authority._end(failure("stale_session"))
	return authority._end({"ok":true,"kind":"match" if not candidates.is_empty() else "no_match","record":{} if candidates.is_empty() else candidates[0].duplicate(true)})
func eligibility(owner: Object, request: Dictionary, id: Dictionary) -> Dictionary:
	var authority: RefCounted = _authority.get_ref()
	var auth: Dictionary = authority.context(owner,request)
	if not auth.ok: return auth
	var found: Dictionary = authority.inspect(request.session,id)
	if not found.ok: return found
	if not authority._begin(request): return failure("busy")
	return authority._end(_policy(found.record))

## Single mutation entry, request-scoped retained outcomes. No import/clear route.
func execute(owner: Object, request: Dictionary) -> Dictionary:
	var authority: RefCounted = _authority.get_ref()
	var auth: Dictionary = authority.context(owner,request)
	if not auth.ok: return auth
	if not auth.value.has("collections"): return failure("unauthorized")
	if not Policy.Paths.valid_id(request.get("request","")): return failure("invalid_request")
	var key: String = authority.operation_key(owner,request)
	if authority.loot.claimed(key) or authority._receipts.has(key) or authority._generation.has(key) or authority.money.request_claimed(key) or authority.equipment.request_claimed(key) or authority.condition.request_claimed(key): return failure("request_conflict")
	if _receipts.has(key):
		return _receipts[key].outcome.duplicate(true) if _receipts[key].input == request else failure("request_conflict")
	if _busy or not authority._begin(request): return failure("busy")
	_busy = true
	var result := _execute(owner,request,auth.value)
	# Terminal successful/partial results are retained before caller/observer reentry.
	if result.get("committed",false) and authority.context_current(owner,request):
		_receipts[key] = {"input":request.duplicate(true),"outcome":result.duplicate(true)}
		_delivery_owners[key] = weakref(owner)
	_busy = false
	return authority._end(result)
func _execute(owner: Object, request: Dictionary, auth: Dictionary) -> Dictionary:
	var authority: RefCounted = _authority.get_ref()
	var action: Variant = request.get("action")
	var allowed := ["session","context","request","action"]
	match action:
		"create": allowed += ["name"]
		"insert","transfer","transfer_fitting": allowed += ["id","quantity","destination","mode","target"]
		"transfer_coins": allowed += ["id","quantity","destination","mode","profile","selection"]
		"split","consume": allowed += ["id","quantity"]
		"batch": allowed += ["source","destination","batch_mode","mode"]
		"intake": allowed += ["type","profile","state","quantity"]
		_: return failure("unsupported")
	for field in request:
		if field not in allowed: return failure("invalid_request","Unknown field: "+field)
	if action == "create":
		if not Policy.Paths.valid_id(request.get("name","")): return failure("invalid_request")
		for c: Dictionary in _containers.values():
			if auth.has("capacity") and c.context == request.context and c.owner == auth.custody: return failure("duplicate_capacity_storage")
			if c.context == request.context and c.owner == auth.custody and c.name == request.name: return failure("duplicate_collection")
		var allocation: Dictionary = authority._allocator.allocate("container")
		if not allocation.ok: return allocation
		var c := {"id":allocation.id,"owner":auth.custody,"context":request.context,"name":request.name,"revision":1}
		_containers[_key(c.id)] = c
		_members[_key(c.id)] = {}
		_ordered[_key(c.id)] = []
		return {"ok":true,"committed":true,"kind":"created","collection":c.duplicate(true)}
	if action == "intake": return _intake(owner,request,auth)
	if action == "batch": return _batch(owner,request)
	if action == "transfer_coins": return _transfer_coins(owner,request)
	if action == "transfer_fitting":
		var fitted := _maximum_fitting(owner,request)
		if not fitted.ok: return fitted
		if fitted.quantity == 0: return failure("admission_rejected")
		var result := _execute(owner,request.merged({"action":"transfer","quantity":fitted.quantity},true),auth)
		if result.get("committed",false):
			result.fitting = {"profile":"bounded_maximum_whole_v1","quantity":fitted.quantity,"requested":request.quantity}
		return result
	if not _valid_id(request.get("id")) or not N.integer(request.get("quantity"),1,LIMIT): return failure("invalid_quantity_or_identity")
	var found: Dictionary = authority.inspect(request.session,request.id)
	if not found.ok: return found
	var record: Dictionary = found.record
	var access_result := access(owner,request,record)
	if not access_result.ok: return access_result
	if request.quantity > record.quantity: return failure("unavailable_quantity")
	if action in ["split","consume"] and not record.custody.has("container"): return failure("missing_membership")
	var reference_only: bool = (action == "split" and request.quantity == record.quantity) or (action in ["insert","transfer"] and record.custody.get("container") == request.get("destination"))
	var checked := _state_check(owner,request,record,"reference" if reference_only else action)
	if not checked.ok: return checked
	if not authority.context_current(owner,request): return failure("stale_session")
	if action == "split" and request.quantity == record.quantity: return {"ok":true,"committed":true,"kind":"unchanged","record":record.duplicate(true),"changes":[]}
	var plan := {}
	var categories: Array = []
	if action == "split":
		if not checked.eligible: return failure("unsupported_split")
		if checked.cap != 0 and record.quantity > checked.cap: return failure("requires_migration")
		var separated := record.duplicate(true)
		separated.id = {"category":record.id.category,"number":"pending-0"}
		separated.quantity = int(request.quantity)
		separated.revision = 1
		record.quantity -= int(request.quantity)
		record.revision += 1
		plan[_key(record.id)] = record
		plan[_key(separated.id)] = separated
		categories.append(record.id.category)
	elif action == "consume":
		if request.quantity != 1: return failure("invalid_quantity","One-unit quantity-only consumption.")
		record.quantity -= 1
		record.revision += 1
		plan[_key(record.id)] = record if record.quantity > 0 else {}
	else:
		if request.get("mode") not in ["automatic","target","no_stack"] or (request.mode == "target" and not _valid_id(request.get("target"))): return failure("invalid_mode")
		var destination := _container(owner,request,request.get("destination"))
		if not destination.ok: return destination
		if record.custody.get("container") == request.destination: return {"ok":true,"committed":true,"kind":"same_collection","changes":[]}
		if action == "insert" and record.custody.has("container"): return failure("already_admitted")
		if action == "transfer" and not record.custody.has("container"): return failure("missing_membership")
		var prepared := _move_plan(owner,request,record,destination.record,plan,categories)
		if not prepared.ok: return prepared
	return _commit(owner,request,plan,categories,action)

## One exact denomination transfer across actual source stacks. No numeric wallet
## is debited and no replacement coins are issued. Retains the normal atomic plan.
func coin_selection(container: Dictionary, profile: String) -> Array:
	var selected := []
	for record: Dictionary in _records(container):
		if record.get("money",{}).get("form") == "coin" and record.profile == profile:
			selected.append({"id":record.id.duplicate(true),"revision":record.revision,"quantity":record.quantity})
	return selected
func _transfer_coins(owner: Object, request: Dictionary) -> Dictionary:
	if not N.integer(request.get("quantity"),1,LIMIT) or request.get("mode") != "automatic" or not Policy.Paths.valid_id(request.get("profile","")) or not request.get("selection") is Array or request.selection.is_empty(): return failure("invalid_coin_transfer")
	var authority: RefCounted = _authority.get_ref()
	var read: Dictionary = authority.inspect(request.session,request.get("id",{}))
	if not read.ok or not read.record.custody.has("container"): return failure("stale_item")
	var source: Dictionary = read.record.custody.container
	if coin_selection(source,request.profile) != request.selection or request.selection[0].id != request.id: return failure("stale_coin_selection")
	var destination := _container(owner,request,request.get("destination"))
	if not destination.ok: return destination
	if source == request.destination: return failure("same_collection")
	var plan := {}; var categories: Array = []; var remaining: int = request.quantity
	for selected: Dictionary in request.selection:
		var current: Dictionary = authority.inspect(request.session,selected.id)
		if not current.ok: return current
		var checked := _state_check(owner,request,current.record,"transfer")
		if not checked.ok: return checked
		var authorized := access(owner,request,current.record)
		if not authorized.ok: return authorized
		var count: int = mini(remaining,current.record.quantity)
		if count > 0:
			var moved := _move_plan(owner,request,current.record,destination.record,plan,categories,count)
			if not moved.ok: return moved
			remaining -= count
	if remaining != 0: return failure("unavailable_quantity")
	return _commit(owner,request,plan,categories,"transfer_coins",Callable(),_coin_selection_current.bind(source,request.profile,request.selection))
func _coin_selection_current(container: Dictionary, profile: String, expected: Array) -> Dictionary:
	return {"ok":true} if coin_selection(container,profile) == expected else failure("stale_coin_selection")

## Pure fitting query uses the exact same plan/admission interfaces. A bounded
## descending search supports arbitrary declared admission predicates without
## pretending they are monotonic. Exhaustion is explicit, never a false maximum.
func maximum_fitting(owner: Object, request: Dictionary) -> Dictionary:
	var authority: RefCounted = _authority.get_ref()
	var auth: Dictionary = authority.context(owner,request)
	if not auth.ok: return auth
	if not auth.value.has("collections"): return failure("unauthorized")
	if not authority._begin(request): return failure("busy")
	return authority._end(_maximum_fitting(owner,request))
func _maximum_fitting(owner: Object, request: Dictionary) -> Dictionary:
	var authority: RefCounted = _authority.get_ref()
	if not _valid_id(request.get("id")) or not N.integer(request.get("quantity"),1,LIMIT): return failure("invalid_quantity_or_identity")
	var found: Dictionary = authority.inspect(request.session,request.id)
	if not found.ok: return found
	var record: Dictionary = found.record
	var reference_only: bool = record.custody.get("container") == request.get("destination")
	var access_result := access(owner,request,record)
	if not access_result.ok: return access_result
	if not record.custody.has("container"): return failure("missing_membership")
	var checked := _state_check(owner,request,record,"reference" if reference_only else "transfer")
	if not checked.ok: return checked
	var destination := _container(owner,request,request.get("destination"))
	if not destination.ok: return destination
	var quantity: int = mini(request.quantity,record.quantity)
	if request.get("mode") not in ["automatic","target","no_stack"] or (request.mode == "target" and not _valid_id(request.get("target"))): return failure("invalid_mode")
	if reference_only:
		if not authority.context_current(owner,request): return failure("stale_session")
		return {"ok":true,"quantity":quantity,"profile":"bounded_maximum_whole_v1"}
	var revision: Variant = owner.collection_revision()
	if not N.integer(revision,0,9007199254740991): return failure("provider_failure")
	var capacity_bound := {}
	if destination.authorization.has("capacity"):
		var capacity: Dictionary = authority.capacity.projection(owner,request,request.destination)
		if not capacity.ok: return capacity
		capacity_bound = capacity
		var weight: Dictionary = authority.capacity.unit_weight(record,capacity.accounting)
		if not weight.ok: return weight
		if weight.value > 0: quantity = mini(quantity,maxi(0,capacity.capacity-capacity.load)/int(weight.value))
	var attempts := 0
	while quantity > 0:
		attempts += 1
		if attempts > MAX_PLAN_ENTRIES: return failure("fitting_search_limit")
		var plan := {}
		var categories: Array = []
		var trial: Dictionary = request.merged({"action":"transfer","quantity":quantity},true)
		var prepared := _move_plan(owner,trial,record,destination.record,plan,categories)
		if prepared.ok: prepared = _admit(owner,trial,plan)
		if prepared.ok: prepared = authority.capacity.validate(owner,trial,plan)
		if not authority.context_current(owner,request): return failure("stale_session")
		if prepared.ok:
			var current_access := access(owner,request,record)
			if not current_access.ok: return current_access
			var current_state := _state_check(owner,request,record,"transfer")
			if not current_state.ok: return current_state
			if not authority.context_current(owner,request): return failure("stale_session")
			if owner.collection_revision() != revision: return failure("stale_admission")
			if not capacity_bound.is_empty():
				var current: Dictionary = authority.capacity.projection(owner,request,request.destination)
				if current != capacity_bound: return failure("stale_capacity")
			return {"ok":true,"quantity":quantity,"profile":"bounded_maximum_whole_v1"}
		if prepared.get("kind") not in ["admission_rejected","cap_exceeded","unsupported_split","incompatible"]: return prepared
		quantity -= 1
	return {"ok":true,"quantity":0,"profile":"bounded_maximum_whole_v1"}

func _intake(owner: Object, request: Dictionary, auth: Dictionary) -> Dictionary:
	var authority: RefCounted = _authority.get_ref()
	var revision: Variant = owner.collection_revision()
	if not N.integer(revision,0,9007199254740991): return failure("provider_failure")
	if request.get("type") not in auth.collections.types or request.get("profile") not in auth.pool or not N.integer(request.get("quantity"),1,LIMIT): return failure("unauthorized_intake")
	var definition: Dictionary = authority._profile(request.profile)
	if not definition.ok: return definition
	var type: Dictionary = authority.definitions.query(Policy.DOMAIN,"policies",request.type)
	if not type.ok or type.record.value.provider != auth.collections.provider: return failure("required_provider")
	var reason := Policy.state_reason(request.get("state"),type.record.value)
	if not reason.is_empty(): return failure("unsupported_state",reason)
	var supplied := _provider_result(owner.collection_intake(request.duplicate(true)))
	if not supplied.ok: return supplied.duplicate(true)
	var properties: Variant = supplied.get("properties")
	reason = Policy.semantic_properties_reason(properties)
	if not reason.is_empty(): return failure("unsupported_properties",reason)
	# Intake is a declared semantic provider grant, never inference from structural
	# potion/book/gold records. No visuals/currency/effects are fabricated here.
	var record := {"definition":definition.key,"profile":request.profile,"stack_type":request.type,"kind":request.type,"category":"semantic","material":properties.material,"style":properties.style,"dye":properties.dye,"condition":int(properties.condition),"maximum_condition":int(properties.maximum_condition),"value":int(properties.value),"weight_nanokg":int(properties.weight_microkg)*1000,"weight_kg":float(properties.weight_microkg)/1000000.0,"state":request.state.duplicate(true),"quantity":int(request.quantity),"identity_category":"stack","custody":{"owner":auth.custody,"context":request.context},"revision":1,"pending_consumers":["contents-runtime","capacity","tender","save"]}
	var checked := _state_check(owner,request,record,"intake")
	if not checked.ok: return checked
	if request.quantity > 1 and not checked.eligible: return failure("ineligible_quantity")
	if not authority.context_current(owner,request): return failure("stale_session")
	if owner.collection_revision() != revision: return failure("stale_admission")
	var allocated: Dictionary = authority._allocator.allocate("stack")
	if not allocated.ok: return allocated
	record.id = allocated.id
	authority._possessions[_key(record.id)] = record.duplicate(true)
	return {"ok":true,"committed":true,"kind":"intake","record":record.duplicate(true)}

func _move_plan(owner: Object, request: Dictionary, record: Dictionary, destination: Dictionary, plan: Dictionary, categories: Array, selected_quantity := -1) -> Dictionary:
	if record.state.summoned and not _authority.get_ref().utility.allows_move(record,destination):
		return failure("summoned_restricted")
	var p := _policy(record)
	if not p.ok: return p
	var mode: Variant = request.get("mode")
	if mode not in ["automatic","target","no_stack"] or (mode == "target" and not _valid_id(request.get("target"))): return failure("invalid_mode")
	# Aggregate coin planning uses a per-record quantity without rewriting the
	# original authorized request observed by destination/access callbacks.
	var quantity: int = int(request.quantity) if selected_quantity < 0 else selected_quantity
	if quantity < record.quantity and not p.eligible: return failure("unsupported_split")
	if p.cap != 0 and record.custody.has("container") and record.quantity > p.cap: return failure("requires_migration")
	var remaining := quantity
	# Both records must be eligible. Respect the resolved source rule (including
	# mod overrides) before searching, but always validate an explicit target.
	if mode == "target" or (mode == "automatic" and p.eligible):
		var candidates := _records(destination.id,plan)
		if mode == "target":
			candidates = candidates.filter(func(r: Dictionary): return r.id == request.target)
			if candidates.is_empty(): return failure("missing_target")
		for candidate: Dictionary in candidates:
			var match_result := _compatible(record,candidate)
			if not match_result.ok: return match_result
			if not match_result.compatible:
				if mode == "target": return failure("incompatible")
				continue
			var state_result := _state_check(owner,request.merged({"context":destination.context},true),candidate,"merge")
			if not state_result.ok: return state_result
			var available: int = (LIMIT if p.cap == 0 else p.cap)-int(candidate.quantity)
			if p.cap == 0 and remaining > available: return failure("quantity_overflow")
			if mode == "target" and remaining > available: return failure("cap_exceeded")
			var fill := mini(remaining,maxi(0,available))
			if fill == 0: continue
			candidate.quantity += fill
			candidate.revision += 1
			plan[_key(candidate.id)] = candidate
			remaining -= fill
			if remaining == 0: break
	if mode == "target" and remaining > 0: return failure("incompatible")
	var full_move: bool = quantity == record.quantity
	if not full_move:
		var original: Dictionary = record.duplicate(true)
		original.quantity -= quantity
		original.revision += 1
		plan[_key(original.id)] = original
	else: plan[_key(record.id)] = {}
	var first := true
	if p.cap > 0 and (remaining+int(p.cap)-1)/int(p.cap) > MAX_PLAN_ENTRIES: return failure("plan_too_large")
	while remaining > 0:
		var entry := record.duplicate(true)
		entry.quantity = mini(remaining,LIMIT if p.cap == 0 else p.cap)
		if entry.quantity <= 0: return failure("invalid_cap")
		if not full_move or not first:
			entry.id = {"category":record.id.category,"number":"pending-"+str(categories.size())}
			categories.append(record.id.category)
			entry.revision = 1
		else: entry.revision += 1
		if entry.kind in ["religious","light"] and entry.state.resources.get("lit",0) == 1:
			entry.state.resources.lit = 0
		# A legitimately withdrawn household unit has left its generation.
		# Its split remainder stays assigned. A later deposit (even back
		# into this exact drawer) must survive a household refresh.
		if entry.custody.context!=destination.context and entry.state.provenance.get("household")==entry.custody.context:
			entry.state.provenance.erase("household")
			entry.state.provenance.erase("stock-day")
		entry.custody = {"owner":destination.owner,"context":destination.context,"container":destination.id.duplicate(true)}
		plan[_key(entry.id)] = entry
		remaining -= entry.quantity
		first = false
	return {"ok":true}

func _admit(owner: Object, request: Dictionary, plan: Dictionary) -> Dictionary:
	var authority: RefCounted = _authority.get_ref()
	var affected := {}
	for key in plan:
		var old: Dictionary = authority._possessions.get(key,{})
		for r: Dictionary in [old,plan[key]]:
			if not r.is_empty() and r.custody.has("container"): affected[_key(r.custody.container)] = r.custody.container
	for id: Dictionary in affected.values():
		var c := _container(owner,request,id)
		if not c.ok: return c
		var admission := {"session":request.session,"operation":request.request,"action":request.action,"collection":c.record.duplicate(true)}
		# Full detached contents remain the default. Only the provider can
		# declare that its decision for this collection needs no item rows.
		var context_only := false
		if owner.has_method("collection_admission_context_only"):
			context_only = owner.collection_admission_context_only(admission.duplicate(true))
			if not authority.context_current(owner,request): return failure("stale_session")
		if not context_only:
			admission.before = _records(id)
			admission.after = _records(id,plan)
		var provider: Object = owner
		if request.action=="merchant" and authority.stock.authorized(owner,request.merged({"context":c.record.context},true)):
			provider = authority._core.get_ref().world
		var result := _provider_result(provider.collection_admit(admission))
		if not result.ok: return result.duplicate(true)
		if not authority.context_current(owner,request): return failure("stale_session")
	return {"ok":true}
func _commit(owner: Object, request: Dictionary, plan: Dictionary, categories: Array, kind: String, guard := Callable(), final_guard := Callable(), accepted_capacity := {}) -> Dictionary:
	var authority: RefCounted = _authority.get_ref()
	var capacity_before: Dictionary = authority.capacity.validate(owner,request,plan,true)
	if not capacity_before.ok: return capacity_before
	if not accepted_capacity.is_empty() and capacity_before!=accepted_capacity: return failure("stale_capacity")
	var revision: Variant = owner.collection_revision()
	if not N.integer(revision,0,9007199254740991): return failure("provider_failure")
	var admitted := _admit(owner,request,plan)
	if not admitted.ok: return admitted
	# Callback reentry is locked. Session, current state/expiry and each touched
	# collection are checked again after all staged provider work, before IDs burn.
	if not authority.context_current(owner,request): return failure("stale_session")
	for key in plan:
		var r: Dictionary = authority._possessions.get(key,{})
		if not r.is_empty():
			var checked := _state_check(owner,request.merged({"context":r.custody.context},true),r,kind)
			if not checked.ok: return checked
	if not authority.context_current(owner,request): return failure("stale_session")
	if owner.collection_revision() != revision: return failure("stale_admission")
	if guard.is_valid():
		var guarded := _provider_result(guard.call())
		if not guarded.ok: return guarded
		if not authority.context_current(owner,request): return failure("stale_session")
	var capacity_after: Dictionary = authority.capacity.validate(owner,request,plan,true)
	if not capacity_after.ok: return capacity_after
	if capacity_after != capacity_before: return failure("stale_capacity")
	# Equipment's final pure freshness fence follows every capacity callback;
	# existing tender guards retain their original before-capacity ordering.
	if kind=="merchant" and owner.collection_revision()!=revision: return failure("stale_admission")
	if final_guard.is_valid():
		var guarded := _provider_result(final_guard.call())
		if not guarded.ok: return guarded
		if not authority.context_current(owner,request): return failure("stale_session")
	if not authority._core.get_ref().interactions.final_guard(owner,request): return failure("stale_world_access")
	var outdoor: Dictionary = authority.outdoor.prepare(request)
	if not outdoor.ok: return outdoor
	var allocated: Dictionary = authority._allocator.allocate_many(categories)
	if not allocated.ok: return allocated
	var finalized := {}
	for key in plan:
		var r: Dictionary = plan[key]
		if not r.is_empty() and str(r.id.number).begins_with("pending-"):
			r.id = allocated.ids[int(str(r.id.number).trim_prefix("pending-"))]
			finalized[_key(r.id)] = r
		else: finalized[key] = r
	var changes: Array = []
	var affected := {}
	for key in finalized:
		var old: Dictionary = authority._possessions.get(key,{})
		var next: Dictionary = finalized[key]
		if key == authority.light.active and next.get("state",{}).get("resources",{}).get("lit",0) == 0: authority.light.retire()
		if not old.is_empty() and old.custody.has("container"):
			_members[_key(old.custody.container)].erase(key)
			affected[_key(old.custody.container)] = true
		if next.is_empty():
			authority._possessions.erase(key)
			authority.utility.retire_identity(key)
		else:
			authority._possessions[key] = next.duplicate(true)
			if next.custody.has("container"):
				_members[_key(next.custody.container)][key] = true
				affected[_key(next.custody.container)] = true
		changes.append({"id":old.id if next.is_empty() else next.id,"before":old.get("quantity",0),"after":next.get("quantity",0),"status":"retired" if next.is_empty() else ("new" if old.is_empty() else "surviving"),"custody":next.get("custody",old.get("custody",{})).duplicate(true)})
	for collection_key in affected:
		_containers[collection_key].revision += 1
		_update_order(collection_key,changes)
		authority.capacity._publish_load(collection_key,_containers[collection_key].revision,capacity_after.facts)
	authority.outdoor.publish(outdoor)
	var piles: RefCounted = authority._core.get_ref().world.piles
	if piles.requires_guard(request): piles.publish_drop(outdoor)
	if kind=="transfer" and not authority.quest.links.is_empty():
		for key in finalized:
			if authority.quest.links.has(key) and not finalized[key].is_empty():
				authority.quest.report(finalized[key],"@quest:dropped" if piles.requires_guard(request) else "@quest:recovered")
	_serial += 1
	return {"ok":true,"committed":true,"kind":kind,"serial":_serial,"changes":changes}

func _update_order(collection_key: String, changes: Array) -> void:
	var authority: RefCounted = _authority.get_ref()
	var less := func(left: String,right: String): return IDs.less(authority._possessions[left].id,authority._possessions[right].id)
	if changes.size() != 1:
		# Splits and merges can retire multiple IDs and introduce new ones.
		var members: Array = _members[collection_key].keys()
		members.sort_custom(less)
		_ordered[collection_key] = members
		return
	var keys: Array = _ordered[collection_key]
	var id: Dictionary = changes[0].id
	var key := _key(id)
	if not _members[collection_key].has(key):
		keys.erase(key)
	elif keys.is_empty() or IDs.less(authority._possessions[keys.back()].id,id):
		keys.append(key)
	else:
		# Older transfers and interleaved categories need the numeric ID
		# order. An update within the same collection already has its slot.
		var at := keys.bsearch_custom(key,less)
		if at == keys.size() or keys[at] != key: keys.insert(at,key)

func _batch(owner: Object, request: Dictionary) -> Dictionary:
	var authority: RefCounted = _authority.get_ref()
	var source := _container(owner,request,request.get("source"))
	if not source.ok: return source
	var destination := _container(owner,request,request.get("destination"))
	if not destination.ok: return destination
	if request.get("batch_mode") not in ["atomic","stable_whole_entries_v1"] or request.get("mode") not in ["automatic","no_stack"]: return failure("invalid_batch_mode")
	if request.source == request.destination: return {"ok":true,"committed":true,"kind":"same_collection","changes":[]}
	var plan := {}
	var categories: Array = []
	var moved: Array = []
	var remaining: Array = []
	# Explicit take-what-fits profile: stable typed identity, whole entries only,
	# skip ordinary rejections, stop on technical failure. No partial final item.
	for record: Dictionary in _records(request.source):
		var local_request := request.merged({"context":source.record.context,"id":record.id,"quantity":record.quantity},true)
		var checked := _state_check(owner,local_request,record,"transfer")
		var trial := plan.duplicate(true)
		var trial_categories := categories.duplicate()
		var prepared: Dictionary = checked
		if checked.ok: prepared = _move_plan(owner,local_request,record,destination.record,trial,trial_categories)
		if prepared.ok and trial_categories.size() > MAX_PLAN_ENTRIES: prepared = failure("plan_too_large")
		if prepared.ok and request.batch_mode != "atomic": prepared = _commit(owner,local_request,trial,trial_categories,"transfer")
		if not prepared.ok:
			if request.batch_mode == "atomic": return prepared
			remaining.append({"id":record.id,"quantity":record.quantity,"reason":prepared.get("kind","provider_failure")})
			if prepared.get("kind") not in ["admission_rejected","unsupported_binding","expired","unsupported_split","incompatible","missing_target","cap_exceeded","quantity_overflow","requires_migration","plan_too_large","required_equipment_transition"]:
				# Remaining current source is authoritative; completed moves persist.
				var pending: Array = []
				for entry: Dictionary in _records(request.source):
					pending.append({"id":entry.id,"quantity":entry.quantity,"reason":prepared.kind if entry.id == record.id else "not_attempted"})
				return {"ok":false,"committed":true,"kind":"recovery_required","moved":moved,"remaining":pending,"failure":prepared}
			continue
		moved.append({"id":record.id,"quantity":record.quantity,"changes":prepared.get("changes",[])})
		if request.batch_mode == "atomic":
			plan = trial
			categories = trial_categories
	if request.batch_mode == "atomic":
		var result := _commit(owner,request,plan,categories,"atomic_batch")
		if result.ok: result.moved = moved
		return result
	return {"ok":true,"committed":true,"kind":"partial_batch" if not remaining.is_empty() else "batch_complete","moved":moved,"remaining":remaining}
