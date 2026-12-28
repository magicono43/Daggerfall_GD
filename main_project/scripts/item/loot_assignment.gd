extends RefCounted
## ITEM collaborator. Only prepared records and receipts live here; authoritative
## possessions/membership remain in the existing ITEM/collections stores.
const Data = preload("res://scripts/data/loot.gd")
const Rule = preload("res://scripts/rule/loot_formulas.gd")
const State = preload("res://scripts/data/item_collections.gd")
var _authority: WeakRef
var _states := {}
# Finite construction grants vary only by the locked catalog and actual player
# form. Release with the session or on a changed publication.
var _grants := {}
var _grant_ticket := -1
var _grant_registry := 0
var _source_keys := {} # In-flight source -> operation only.
var _assigned := {} # Current source fact, retained even after its contents leave.
func _init(authority: RefCounted) -> void: _authority = weakref(authority)
func retire() -> void:
	_states.clear()
	_grants.clear()
	_source_keys.clear()
	_assigned.clear()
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
	if not Data.ids(profiles): return false
	var declarations: Array[Dictionary] = _authority.get_ref().visit_custody._binding_methods(owner)
	if not preload("res://scripts/item/accounting.gd").signature_in(declarations,"loot_complete",1,TYPE_DICTIONARY): return false
	for id in profiles:
		if not definition(id,"profile").ok: return false
	return true
func _player_appearance(scope: String) -> Dictionary:
	var core: RefCounted = _authority.get_ref()._core.get_ref()
	var view: Dictionary = core.actors.appearance_projection(scope,core.player_actor)
	return {"race":view.race,"gender":view.gender} if view.ok else {}

func _player_form(pool: Dictionary, appearance: Variant) -> Dictionary:
	if not appearance is Dictionary or not Data.fields(appearance,["race","gender"]): return {}
	return pool.forms.get(appearance.race,{}).get(appearance.gender,{})

## Layout preflight precedes CHAR and checks all forms. A live construction
## grant only needs the form for the current player.
func required_templates(profile_id: String, scope := "") -> Dictionary:
	var authority: RefCounted = _authority.get_ref()
	var ticket: int = authority.definitions.content_ticket()
	var registry: int = authority.definitions.get_instance_id()
	if ticket != _grant_ticket or registry != _grant_registry:
		_grant_registry = registry
		_grants.clear()
		_grant_ticket = ticket
	var appearance := _player_appearance(scope) if not scope.is_empty() else {}
	var key := profile_id+":"+str(appearance.get("gender",""))+":"+str(appearance.get("race",""))+":"+str(scope.is_empty())
	if ticket >= 0 and _grants.has(key): return _grants[key].duplicate(true)
	var profile := definition(profile_id,"profile")
	if not profile.ok: return profile
	if not profile.record.value.gold.is_empty():
		var a: RefCounted = _authority.get_ref()
		var money: Dictionary = a.capacity.policy("baseline-money","money")
		var coin: Dictionary = a.capacity.policy(profile.record.value.gold,"denomination")
		if not money.ok or not coin.ok or profile.record.value.gold not in money.value.order or coin.value.unit != money.value.unit: return failure("unsupported_loot_money","Selected coin requires the explicit supported accounting/custody mapping.")
	var pools: Array = profile.record.value.pools.values()
	for stage in profile.record.value.stages: pools.append(stage.pool)
	var result := {}
	var leaves := {}
	var visited := {}
	while not pools.is_empty():
		var id: String = pools.pop_back()
		if visited.has(id): continue
		visited[id] = true
		var pool := definition(id,"pool")
		if not pool.ok: return pool
		var value: Dictionary = pool.record.value
		if value.provider == "item.magic-v1":
			pools.append_array(Data.Magic.bases(value))
		elif value.provider in Data.PLAYER_POOL_TYPES:
			if scope.is_empty():
				for pair: Dictionary in value.forms.values():
					for form: Dictionary in pair.values(): leaves[form.pool] = true
			else:
				if appearance.is_empty(): appearance = _player_appearance(scope)
				var selected := _player_form(value,appearance)
				if selected.is_empty(): return failure("invalid_loot_appearance",id)
				leaves[selected.pool] = true
		elif value.provider==Data.FILLED:
			var stock: Dictionary = authority.stock.policy()
			if stock.is_empty(): return failure("missing_soul_catalog")
			result[stock.trap] = true
		elif value.provider in ["item.generated-v1",Data.ALCHEMY]:
			for candidate in value.candidates: result[candidate] = true
	for id in leaves:
		var leaf := definition(id,"pool")
		if not leaf.ok: return leaf
		for candidate in leaf.record.value.candidates: result[candidate] = true
	var grant := {"ok":true,"pool":result.keys(),"coin":profile.record.value.gold}
	if ticket >= 0: _grants[key] = grant.duplicate(true)
	return grant

## Only an unfinished assignment may authorize its selected denomination/count.
## Inspection, committed NPCs and native hydration have no issuance grant.
func coin_request_current(owner: Object, request: Dictionary) -> bool:
	var a: RefCounted = _authority.get_ref()
	var s: Dictionary = _states.get(a.operation_key(owner,request),{})
	if s.is_empty() or not s.resolved or not s.publication.is_empty() or s.input.session != request.get("session") or s.input.context != request.get("context"): return false
	for selected: Dictionary in s.selected:
		if selected.provider != "item.coin-v1" or selected.profile != request.get("profile"): continue
		var amount: Dictionary = a.money.gold_formula_amount(owner,request,selected.quantity)
		var denomination: Dictionary = a.capacity.policy(selected.profile,"denomination")
		if amount.ok and denomination.ok and amount.unit == denomination.value.unit and int(amount.value)%int(denomination.value.value) == 0 and int(amount.value)/int(denomination.value.value) == request.get("quantity"): return true
	return false
func projection(owner: Object, request: Dictionary) -> Dictionary:
	var a: RefCounted = _authority.get_ref()
	var auth: Dictionary = a.context(owner,request)
	if not auth.ok: return auth
	var key: String = a.operation_key(owner,request)
	if request.has("source") and request.has("generation"):
		var source_key := _source_key(key,request)
		if _assigned.has(source_key): return {"ok":true,"assignment":_assigned[source_key].duplicate(true)}
	return {"ok":true,"assignment":_states.get(key,{}).duplicate(true)}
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
	if _assigned.has(source_key):
		var fact: Dictionary = _assigned[source_key]
		if fact.profile != request.profile or fact.destination != request.destination: return failure("source_already_assigned")
		return {"ok":true,"kind":"empty" if fact.empty else "ready","assignment":fact.duplicate(true)}
	if _source_keys.has(source_key) and _source_keys[source_key] != key: return failure("request_conflict")
	if a._receipts.has(key) or a._generation.has(key) or a.collections._receipts.has(key) or a.money.request_claimed(key) or a.equipment.request_claimed(key) or a.condition.request_claimed(key): return failure("request_conflict")
	if not a._begin(request): return failure("busy")
	if not _states.has(key):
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
	var body := ""
	var mapping: Dictionary = pool.record.value
	if mapping.provider == "item.magic-v1":
		return _authority.get_ref().enchantments.pick(s,key,pool,source)
	if mapping.provider in [Data.ALCHEMY,Data.FILLED]:
		var total := 0
		for weight in mapping.weights: total += int(weight)
		var roll := _draw(s,"pool-"+key,1 if mapping.candidates.size()==1 else total,source)
		if not roll.ok: return roll
		var index := 0
		var cursor: int = roll.value
		while cursor>=int(mapping.weights[index]):
			cursor -= int(mapping.weights[index])
			index += 1
		var id: String = mapping.candidates[index]
		var choice := {"pool":pool_id,"pool_identity":pool.record.identity.duplicate(true),"provider":"item.generated-v1","profile":id,"quantity":int(mapping.quantity)}
		if mapping.provider==Data.FILLED:
			var stock: Dictionary = _authority.get_ref().stock.policy()
			if not stock.get("souls",{}).has(id): return failure("missing_soul_definition")
			choice.profile = stock.trap
			choice["soul"] = id
		return {"ok":true,"value":choice}
	if mapping.provider in Data.PLAYER_POOL_TYPES:
		# Pin the player's form before the first template draw. Repeats and
		# retries share it until publication. Diagnostics supply a detached pair.
		if not s.has("appearance"): s.appearance = _player_appearance(s.input.session)
		var form := _player_form(mapping,s.appearance)
		if form.is_empty(): return failure("invalid_loot_appearance",pool_id)
		body = form.body
		pool_id = form.pool
		pool = definition(pool_id,"pool")
		if not pool.ok: return pool
	var p: Dictionary = pool.record.value
	var draw := _draw(s,"pool-"+key,p.candidates.size(),source)
	if not draw.ok: return draw
	var pick := {"provider":p.provider,"profile":p.candidates[int(draw.value)],"pool":pool_id,"pool_identity":pool.record.identity.duplicate(true)}
	if p.has("fixed_power"):
		pick["enchantment"] = p.fixed_power
		pick["fixed"] = true
	if mapping.provider == Data.PLAYER_WEAPON:
		# Resolve the drawn template's type, including modded ammunition.
		var template: Dictionary = _authority.get_ref().definition(pick.profile)
		if not template.ok: return template
		body = Data.player_item_body(mapping,body,template.record.value.type)
		if body.is_empty(): return failure("invalid_loot_appearance",pool_id)
	if not body.is_empty(): pick.body = body
	return {"ok":true,"value":pick}

func _advance(owner: Object, request: Dictionary, auth: Dictionary, s: Dictionary) -> Dictionary:
	var a: RefCounted = _authority.get_ref()
	if not s.publication.is_empty(): return _acknowledge(owner,request,s)
	var lease: Dictionary = a._core.get_ref().item_random_source(a,request.session)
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
				var subset := auth.duplicate()
				subset.pool = [selected.profile]
				if selected.has("soul"):
					var stock: Dictionary = a.stock.policy()
					if not stock.get("souls",{}).has(selected.soul) or stock.trap!=selected.profile: return failure("incompatible_trap")
					prepared = a._fresh_spellbook(stock.trap,{"custody":auth.custody,"id":request.context})
					if prepared.ok:
						prepared.record.value = int(stock.trap_value)+int(stock.souls[selected.soul])
						prepared.record.state.provenance["contained-soul"] = selected.soul
				elif selected.get("fixed",false):
					var power: Dictionary = a.enchantments.profile(selected.enchantment)
					if not power.ok: return power
					var base := {"profile":selected.profile,"body":selected.get("body",request.body),"quantity":1,"category":"neutral"}
					if not power.artifact.material.is_empty():
						base.category = "weapon"
						base["material"] = power.artifact.material
					prepared = a._calculate(base,subset)
				else:
					if selected.has("quantity"): item.decisions.quantity = selected.quantity
					prepared = a.prepare_generated({"session":request.session,"context":request.context,"request":request.request,"level":request.level,"body":selected.get("body",request.body)},subset,item)
			elif selected.provider == "item.coin-v1":
				prepared = a.money.prepare_loot_coin(owner,{"session":request.session,"context":request.context,"request":request.request,"profile":selected.profile,"quantity":selected.quantity},auth)
			else: return failure("required_loot_provider",selected.provider+"; resolved selection retained, including authored additions.")
			if not prepared.ok: return prepared
			if selected.has("enchantment"):
				prepared = a.enchantments.apply(prepared.record,selected.enchantment)
				if not prepared.ok: return prepared
			item.record = prepared.record.duplicate(true)
			if item.record.has("money"): item.record["origin"] = {"owner":auth.custody,"context":request.context,"source":request.source,"generation":request.generation}
			if not item.record.has("state"):
				item.record.state = State.ordinary_state()
				item.record.stack_type = "arrow" if item.record.kind == "ammo" else item.record.kind
			item.record.revision = 1
			item.record.custody = {"owner":auth.custody,"context":request.context,"container":request.destination.duplicate(true)}
		if item.record.state.enchanted or item.record.kind in a.Data.SPECIAL_TYPES:
			if not a.special_record(item.record): return failure("invalid_special_item")
			var checked: Dictionary = a.collections._policy(item.record)
			if not checked.ok: return checked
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
		if not a.context_current(owner,request): return failure("stale_session")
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
		if not a.context_current(owner,request): return failure("stale_session")
		s.acknowledged = true
	s.status = "empty" if s.selected.is_empty() else "ready"
	s.failure = {}
	var fact := {"context":request.context,"source":request.source,"generation":request.generation,"profile":request.profile,"destination":request.destination.duplicate(true),"empty":s.selected.is_empty()}
	var key: String = a.operation_key(owner,request)
	var source_key := _source_key(key,request)
	_assigned[source_key] = fact
	_states.erase(key)
	_source_keys.erase(source_key)
	return {"ok":true,"kind":s.status,"assignment":fact.duplicate(true)}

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
	var state := {"profile":profile.record,"table":table.record,"draws":{},"selected":[],"resolved":false,"appearance":request.get("appearance",{})}
	var result := _resolve(state,request,source)
	return {"ok":result.ok,"result":result,"selected":state.selected,"draws":state.draws,"mode":"isolated-loot-diagnostic-v1"}

## Participant validation does not draw or resolve a reward. Changed DATA requires
## migration at ITEM's existing compatibility fence, never generation on restore.
func validate_saved(facts: Variant, payload: Dictionary) -> Dictionary:
	if not facts is Dictionary: return failure("invalid_loot_fact")
	var a: RefCounted = _authority.get_ref()
	for key in facts:
		var f: Variant = facts[key]
		if not f is Dictionary or not Data.fields(f,["context","source","generation","profile","destination","empty"]) or typeof(f.empty) != TYPE_BOOL: return failure("invalid_loot_fact")
		var claim: String = key.get_slice(":",0)+":"+key.get_slice(":",1)
		var context: Dictionary = payload.contexts.get(claim,{})
		if context.is_empty() or f.context != context.id or key != claim+":"+str(f.source)+":"+str(f.generation) or f.profile not in context.get("loot",[]) or not Data.Paths.valid_id(f.source) or not Data.Paths.valid_id(f.generation): return failure("invalid_loot_fact")
		if not definition(f.profile,"profile").ok: return failure("incompatible_loot_fact")
		var found := false
		for c: Dictionary in payload.containers:
			if c.id == f.destination and c.context == f.context and c.owner == context.custody: found = true
		if not found: return failure("invalid_loot_destination")
	return {"ok":true}
