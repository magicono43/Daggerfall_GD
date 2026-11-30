extends RefCounted
## ITEM collaborator. Only prepared records and receipts live here; authoritative
## possessions/membership remain in the existing ITEM/collections stores.
const Data = preload("res://scripts/data/loot.gd")
const Rule = preload("res://scripts/rule/loot_formulas.gd")
const State = preload("res://scripts/data/item_collections.gd")
var _authority: WeakRef
var _states := {}
var _source_keys := {} # Durable custody/context/source/generation -> operation.
class RetainedDrawsOnly:
	extends RefCounted
	func bounded(_bound: int) -> Dictionary: return {"ok":false,"kind":"missing_retained_draw"}
func _init(authority: RefCounted) -> void: _authority = weakref(authority)
func retire() -> void:
	_states.clear()
	_source_keys.clear()
func rebuild_index() -> void:
	_source_keys.clear()
	for key in _states:
		_source_keys[_source_key(key,_states[key].input)] = key
func _source_key(key: String, request: Dictionary) -> String:
	return key.get_slice(":",0)+":"+key.get_slice(":",1)+":"+request.source+":"+request.generation
func claimed(key: String) -> bool: return _states.has(key)
func failure(kind: String, reason := "") -> Dictionary: return {"ok":false,"kind":kind,"reason":reason}
func definition(id: String, kind: String) -> Dictionary:
	var authority: RefCounted = _authority.get_ref()
	var read: Dictionary = authority.definitions.query(Data.DOMAIN,"catalog",id)
	if not read.ok or read.record.value.kind != kind: return failure("missing_loot_definition",id)
	return read
func binding_valid(owner: Object, profiles: Variant) -> bool:
	if not Data.ids(profiles) or not preload("res://scripts/item/accounting.gd").signature(owner,"loot_complete",1,TYPE_DICTIONARY): return false
	for id in profiles:
		if not definition(id,"profile").ok: return false
	return true
func required_templates(profile_id: String) -> Dictionary:
	var profile := definition(profile_id,"profile")
	if not profile.ok: return profile
	if not profile.record.value.gold.is_empty(): return failure("required_loot_money_source","NPC monetary source participant is not yet enabled.")
	var pools: Array = profile.record.value.pools.values()
	for stage in profile.record.value.stages: pools.append(stage.pool)
	var result: Array = []
	for id in pools:
		var pool := definition(id,"pool")
		if not pool.ok: return pool
		if pool.record.value.provider != "item.generated-v1": continue
		for candidate in pool.record.value.candidates:
			if candidate not in result: result.append(candidate)
	# Existing NPC custody requires an explicit nonempty construction pool. An
	# entirely empty policy can instead use a declared ordinary eligible template.
	if result.is_empty(): return failure("required_loot_construction_pool")
	return {"ok":true,"pool":result}
func projection(owner: Object, request: Dictionary) -> Dictionary:
	var a: RefCounted = _authority.get_ref()
	var auth: Dictionary = a.context(owner,request)
	if not auth.ok: return auth
	return {"ok":true,"assignment":_states.get(a.operation_key(owner,request),{}).duplicate(true)}
func assign(owner: Object, request: Dictionary) -> Dictionary:
	var a: RefCounted = _authority.get_ref()
	var auth: Dictionary = a.context(owner,request)
	if not auth.ok: return auth
	if not Data.fields(request,["session","context","request","source","generation","profile","level_mode","level","body","destination"]) or not Data.Paths.valid_id(request.request) or not Data.Paths.valid_id(request.source) or not Data.Paths.valid_id(request.generation) or not Data.N.integer(request.level,1,1000) or not request.body is String: return failure("invalid_loot_request")
	if request.profile not in auth.value.get("loot",[]) or auth.value.has("capacity"): return failure("unauthorized_loot_source")
	var key: String = a.operation_key(owner,request)
	if _states.has(key) and _states[key].input != request: return failure("request_conflict")
	# Source/generation identity is unique within the durable requester claim.
	var source_key := _source_key(key,request)
	if _source_keys.has(source_key) and _source_keys[source_key] != key: return failure("request_conflict")
	if a._receipts.has(key) or a._generation.has(key) or a.collections._receipts.has(key) or a.money.request_claimed(key) or a.equipment.request_claimed(key) or a.condition.request_claimed(key): return failure("request_conflict")
	if not a._begin(request): return failure("busy")
	if not _states.has(key):
		if _states.size() >= 4096: return a._end(failure("loot_retention_capacity"))
		var appearance: Dictionary = a.definition("policy")
		if not appearance.ok or request.body not in appearance.record.value.bodies: return a._end(failure("invalid_loot_appearance"))
		var profile := definition(request.profile,"profile")
		if not profile.ok: return a._end(profile)
		if profile.record.value.level_mode != request.level_mode: return a._end(failure("invalid_level_context"))
		var table := definition(profile.record.value.table,"table")
		if not table.ok: return a._end(table)
		var destination: Dictionary = a.collections._container(owner,request,request.destination)
		if not destination.ok or destination.record.context != request.context: return a._end(failure("invalid_loot_destination"))
		_states[key] = {"input":request.duplicate(true),"profile":profile.record.duplicate(true),"table":table.record.duplicate(true),"draws":{},"selected":[],"items":[],"resolved":false,"publication":{},"acknowledged":false,"status":"pending","failure":{}}
		_source_keys[source_key] = key
	var s: Dictionary = _states[key]
	var result := _advance(owner,request,auth.value,s)
	if not result.ok:
		s.status = "pending"
		s.failure = result.duplicate(true)
		result = result.merged({"recovery":"retained-loot-v1","published":not s.publication.is_empty()},true)
	return a._end(result)

func _draw(s: Dictionary, id: String, bound: int, source: RefCounted) -> Dictionary:
	var a: RefCounted = _authority.get_ref()
	return a._draw(s,id,bound,source)
func _resolve(s: Dictionary, request: Dictionary, source: RefCounted) -> Dictionary:
	var p: Dictionary = s.profile.value
	var table: Dictionary = s.table.value
	# Replay the decision traversal using retained raw draws, never fresh draws.
	# Resolve every selection before invoking any constructor/provider.
	var selected: Array = []
	var gold := _draw(s,"gold",int(table.gold[1])-int(table.gold[0])+1,source)
	if not gold.ok: return gold
	var quantity: int = (int(table.gold[0])+int(gold.value))*(int(request.level) if p.scaling == "baseline-level" else 1)
	if quantity > 2147483647: return failure("loot_overflow")
	if quantity > 0: selected.append({"stage":"gold","provider":"item.coin-v1","profile":p.gold,"quantity":quantity})
	for category in Data.ORDER:
		var raw: float = Rule.scaled(float(table.chances[category]),int(request.level),category,p.scaling)
		var iteration := 0
		while Rule.tested(raw) > 0:
			if p.probability == "count-v1":
				if raw != floor(raw) or raw > p.limit: return failure("loot_work_bound","Count policy needs bounded whole counts.")
				if iteration >= int(raw): break
			else:
				var roll := _draw(s,"roll-"+category+"-"+str(iteration),100,source)
				if not roll.ok: return roll
				if not Rule.success(raw,int(roll.value)): break
			if selected.size() >= p.limit: return failure("loot_work_bound","Complete reward exceeds declared bound; no truncation.")
			var picked := _pick(s,category+"-"+str(iteration),p.pools[category],source)
			if not picked.ok: return picked
			selected.append(picked.value.merged({"stage":category}))
			iteration += 1
			if p.probability == "repeat-truncate-v1": raw *= 0.5
	for stage in p.stages:
		if stage.mode == "chance":
			if stage.chance == 0: continue
			var roll := _draw(s,"stage-roll-"+stage.id,100,source)
			if not roll.ok: return roll
			if not Rule.success(stage.chance,int(roll.value)): continue
		for index in int(stage.count):
			if selected.size() >= p.limit: return failure("loot_work_bound","Authored addition retained; publication blocked.")
			var picked := _pick(s,"stage-"+stage.id+"-"+str(index),stage.pool,source)
			if not picked.ok: return picked
			selected.append(picked.value.merged({"stage":stage.id,"provenance":stage.provenance.duplicate(true)}))
	if selected.size() > p.limit: return failure("loot_work_bound")
	s.selected = selected
	s.resolved = true
	return {"ok":true}
func _pick(s: Dictionary, key: String, pool_id: String, source: RefCounted) -> Dictionary:
	var pool := definition(pool_id,"pool")
	if not pool.ok: return pool
	var p: Dictionary = pool.record.value
	var draw := _draw(s,"pool-"+key,p.candidates.size(),source)
	if not draw.ok: return draw
	return {"ok":true,"value":{"provider":p.provider,"profile":p.candidates[int(draw.value)],"pool":pool_id,"pool_identity":pool.record.identity.duplicate(true)}}

func _advance(owner: Object, request: Dictionary, auth: Dictionary, s: Dictionary) -> Dictionary:
	var a: RefCounted = _authority.get_ref()
	if not s.publication.is_empty(): return _acknowledge(owner,request,s)
	var lease: Dictionary = a._core.get_ref().randomness.source(request.session,a,"loot")
	if not lease.ok: return lease
	if not s.resolved:
		var resolved := _resolve(s,request,lease.source)
		if not resolved.ok: return resolved
	while s.items.size() < s.selected.size(): s.items.append({"decisions":{},"draws":{},"record":{}})
	var plan := {}
	var categories: Array = []
	for index in s.selected.size():
		var selected: Dictionary = s.selected[index]
		var item: Dictionary = s.items[index]
		if item.record.is_empty():
			var prepared: Dictionary
			if selected.provider == "item.generated-v1":
				if selected.profile not in auth.pool: return failure("unauthorized_loot_pool")
				var subset := auth.duplicate(true)
				subset.pool = [selected.profile]
				prepared = a.prepare_generated({"session":request.session,"context":request.context,"request":request.request,"level":request.level,"body":request.body},subset,item)
			elif selected.provider == "item.coin-v1":
				prepared = a.money.prepare_loot_coin(owner,{"session":request.session,"context":request.context,"request":request.request,"profile":selected.profile,"quantity":selected.quantity},auth)
			else: return failure("required_loot_provider",selected.provider+"; resolved selection retained, including authored additions.")
			if not prepared.ok: return prepared
			item.record = prepared.record.duplicate(true)
			if not item.record.has("state"):
				item.record.state = State.ordinary_state()
				item.record.stack_type = "arrow" if item.record.kind == "ammo" else item.record.kind
			item.record.revision = 1
			item.record.custody = {"owner":auth.custody,"context":request.context,"container":request.destination.duplicate(true)}
		var record: Dictionary = item.record.duplicate(true)
		record.id = {"category":record.identity_category,"number":"pending-"+str(index)}
		plan[a._id_key(record.id)] = record
		categories.append(record.identity_category)
	var destination: Dictionary = a.collections._container(owner,request,request.destination)
	if not destination.ok: return destination
	if a.collections._members[a._id_key(request.destination)].size()+plan.size() > a.collections.MAX_PLAN_ENTRIES: return failure("loot_destination_overflow")
	var result: Dictionary
	if plan.is_empty():
		# Empty still validates actual destination and source freshness.
		var revision: int = owner.collection_revision()
		var contents: Array = a.collections._records(request.destination)
		var admitted: Dictionary = a.collections._provider_result(owner.collection_admit({"session":request.session,"operation":request.request,"action":"loot-assignment","collection":destination.record.duplicate(true),"before":contents.duplicate(true),"after":contents.duplicate(true)}))
		if not admitted.ok: return admitted
		if not a.context(owner,request).ok: return failure("stale_session")
		if owner.collection_revision() != revision: return failure("stale_admission")
		result = {"ok":true,"committed":true,"kind":"loot_empty","changes":[]}
	else:
		result = a.collections._commit(owner,request.merged({"action":"loot-assignment"}),plan,categories,"loot_assignment")
	if not result.ok: return result
	# No callback between owned publication and receipt retention.
	s.publication = result.duplicate(true)
	s.status = "published-pending-acknowledgment"
	return _acknowledge(owner,request,s)
func _acknowledge(owner: Object, request: Dictionary, s: Dictionary) -> Dictionary:
	var a: RefCounted = _authority.get_ref()
	if not s.acknowledged:
		var result: Dictionary = a.collections._provider_result(owner.loot_complete({"session":request.session,"context":request.context,"request":request.request,"source":request.source,"generation":request.generation,"publication":s.publication.duplicate(true)}))
		if not result.ok: return result
		if not a.context(owner,request).ok: return failure("stale_session")
		s.acknowledged = true
	s.status = "empty" if s.selected.is_empty() else "ready"
	s.failure = {}
	return {"ok":true,"kind":s.status,"publication":s.publication.duplicate(true),"source":request.source,"generation":request.generation}

## Explicit isolated diagnostic traversal: no ITEM operation, constructors,
## callbacks, live source, identity allocation or custody mutation.
func diagnose(owner: Object, request: Dictionary, seed: int) -> Dictionary:
	var a: RefCounted = _authority.get_ref()
	var auth: Dictionary = a.context(owner,request)
	if not auth.ok: return auth
	if request.get("profile") not in auth.value.get("loot",[]) or not Data.N.integer(request.get("level"),1,1000) or seed < 0 or seed > 2147483647: return failure("invalid_loot_diagnostic")
	var profile := definition(request.profile,"profile")
	if not profile.ok: return profile
	if request.get("level_mode") != profile.record.value.level_mode: return failure("invalid_level_context")
	var table := definition(profile.record.value.table,"table")
	if not table.ok: return table
	var u = preload("res://scripts/rule/unsigned64.gd")
	var source := preload("res://scripts/rule/pcg32.gd").create(u.from_int(seed),u.from_int(54))
	var state := {"profile":profile.record,"table":table.record,"draws":{},"selected":[],"resolved":false}
	var result := _resolve(state,request,source)
	return {"ok":result.ok,"result":result,"selected":state.selected,"draws":state.draws,"mode":"isolated-loot-diagnostic-v1"}

## Participant validation does not draw or resolve a reward. Changed DATA requires
## migration at ITEM's existing compatibility fence, never generation on restore.
func validate_saved(states: Variant, payload: Dictionary) -> Dictionary:
	if not states is Dictionary or states.size() > 4096: return failure("invalid_loot_state")
	var a: RefCounted = _authority.get_ref()
	var claims := {}
	for key in states:
		var s: Variant = states[key]
		if not s is Dictionary or not Data.fields(s,["input","profile","table","draws","selected","items","resolved","publication","acknowledged","status","failure"]): return failure("invalid_loot_state")
		if not s.input is Dictionary or not Data.fields(s.input,["session","context","request","source","generation","profile","level_mode","level","body","destination"]): return failure("invalid_loot_state")
		var r: Dictionary = s.input
		var appearance: Dictionary = a.definition("policy")
		if not appearance.ok or r.get("body") not in appearance.record.value.bodies or not Data.Paths.valid_id(r.get("source","")) or not Data.Paths.valid_id(r.get("generation","")): return failure("invalid_loot_state")
		var claim: String = key.get_slice(":",0)+":"+key.get_slice(":",1)
		if not payload.contexts.has(claim) or key != claim+":"+str(r.request) or r.context != key.get_slice(":",1) or r.session != "" or r.profile not in payload.contexts[claim].get("loot",[]) or not Data.N.integer(r.level,1,1000): return failure("invalid_loot_state")
		var identity: String = claim+":"+str(r.source)+":"+str(r.generation)
		if claims.has(identity): return failure("invalid_loot_state")
		claims[identity] = true
		for field in ["construction","generation","collections","money"]:
			if payload[field].has(key): return failure("invalid_loot_state")
		var profile := definition(r.profile,"profile")
		if not profile.ok or not s.profile is Dictionary or s.profile.get("value") != profile.record.value: return failure("incompatible_loot_state")
		var table := definition(profile.record.value.table,"table")
		if not table.ok or not s.table is Dictionary or s.table.get("value") != table.record.value or r.level_mode != profile.record.value.level_mode: return failure("incompatible_loot_state")
		if not s.draws is Dictionary or s.draws.size() > 20000 or not s.selected is Array or s.selected.size() > profile.record.value.limit or not s.items is Array or s.items.size() > s.selected.size() or typeof(s.resolved) != TYPE_BOOL or typeof(s.acknowledged) != TYPE_BOOL or not s.publication is Dictionary or not s.failure is Dictionary or s.status not in ["pending","published-pending-acknowledgment","ready","empty"]: return failure("invalid_loot_state")
		for draw in s.draws.values():
			if not Data.N.integer(draw,0,1000000000): return failure("invalid_loot_state")
		for selection in s.selected:
			if not selection is Dictionary or not selection.get("stage") is String or not selection.get("provider") is String or not selection.get("profile") is String: return failure("invalid_loot_state")
			if selection.provider == "item.coin-v1":
				if selection.profile != profile.record.value.gold or not Data.N.integer(selection.get("quantity"),1,2147483647): return failure("invalid_loot_state")
			else:
				var pool := definition(selection.get("pool",""),"pool")
				if not pool.ok or selection.profile not in pool.record.value.candidates or selection.provider != pool.record.value.provider: return failure("invalid_loot_state")
		if s.resolved:
			var replay := {"profile":profile.record,"table":table.record,"draws":s.draws.duplicate(true),"selected":[],"resolved":false}
			var replayed := _resolve(replay,r,RetainedDrawsOnly.new())
			if not replayed.ok or not Data.N.equal_input(replay.selected,s.selected): return failure("invalid_loot_state","Selected contents disagree with retained draws.")
		for index in s.items.size():
			var item: Variant = s.items[index]
			if not item is Dictionary or not Data.fields(item,["decisions","draws","record"]) or not item.decisions is Dictionary or not item.draws is Dictionary or not item.record is Dictionary: return failure("invalid_loot_state")
			if not item.record.is_empty():
				if item.record.get("profile") != s.selected[index].profile or item.record.get("state") != State.ordinary_state(): return failure("invalid_loot_state")
				if s.selected[index].provider not in ["item.generated-v1","item.coin-v1"]: return failure("invalid_loot_state")
				if item.record.get("custody") != {"owner":payload.contexts[claim].custody,"context":r.context,"container":r.destination}: return failure("invalid_loot_state")
				var record: Dictionary = item.record.duplicate(true)
				record.id = {"category":record.get("identity_category",""),"number":"1"}
				var probe: Dictionary = payload.duplicate()
				probe.counters = payload.counters.duplicate()
				if probe.counters.get(record.id.category) == "0": probe.counters[record.id.category] = "1"
				var valid: Dictionary = a.persistence._record(record,probe)
				if not valid.ok: return valid
		if not s.publication.is_empty():
			if not s.resolved or s.items.size() != s.selected.size() or s.publication.get("committed") != true or not s.publication.get("changes") is Array or s.publication.changes.size() != s.selected.size(): return failure("invalid_loot_state")
			var committed_ids := {}
			for index in s.publication.changes.size():
				var change: Variant = s.publication.changes[index]
				if not change is Dictionary or not a.persistence._id(change.get("id"),"",payload.counters) or change.get("before") != 0 or change.get("after") != s.items[index].record.get("quantity") or change.get("status") != "new" or change.get("custody") != s.items[index].record.get("custody"): return failure("invalid_loot_state")
				var id: String = a._id_key(change.id)
				if committed_ids.has(id): return failure("invalid_loot_state")
				committed_ids[id] = true
		elif s.acknowledged or s.status in ["ready","empty"]: return failure("invalid_loot_state")
	return {"ok":true}
