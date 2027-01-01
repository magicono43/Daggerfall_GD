extends RefCounted
## ITEM monetary instruments and scoped tender participant. ECON quotes/accepts
## terms and acknowledges local credits; it never acquires a second coin store.
const A = preload("res://scripts/item/accounting.gd")
const Data = preload("res://scripts/data/item_capacity_tender.gd")
const IDs = preload("res://scripts/item/identity_allocator.gd")
var _authority: WeakRef
var _receipts := {}
var _committed_quotes := {}
var _cursors := {} # Current requester sequence; no completed operation history.
var _quote_cursors := {} # Current provider/context quote sequence only.
func _init(authority: RefCounted) -> void:
	_authority = weakref(authority)
func retire() -> void:
	_receipts.clear()
	_committed_quotes.clear()
	_cursors.clear()
	_quote_cursors.clear()
func _claim(owner: Object, request: Dictionary) -> String:
	var auth: Dictionary = _authority.get_ref().context(owner,request)
	return auth.value.custody+":"+request.context if auth.ok else ""
func _sequence_current(owner: Object, request: Dictionary) -> bool:
	return A.integer(request.get("sequence"),1) and request.sequence > _cursors.get(_claim(owner,request),0)
func release_delivery(owner: Object, request: Dictionary) -> Dictionary:
	var authority: RefCounted = _authority.get_ref()
	if not authority.context(owner,request).ok: return A.fail("stale_session")
	var key := _key(owner,request)
	var receipt: Dictionary = _receipts.get(key,{})
	if receipt.is_empty() or receipt.input != request or not receipt.outcome.get("obligations",[]).is_empty(): return A.fail("unfinished_money_delivery")
	if receipt.outcome.has("quote"):
		var q: Dictionary = receipt.outcome.quote
		_committed_quotes.erase(q.provider+":"+q.id)
	_receipts.erase(key)
	return {"ok":true}
static func permits(binding: Dictionary, operation: String) -> bool:
	return operation in binding.get("operations",["custody","intake","tender"])
static func custody_binding(definitions: RefCounted) -> Dictionary:
	var read: Dictionary = definitions.query(Data.DOMAIN,"profiles","baseline-money")
	return {"profile":"baseline-money","provider":"builtin.physical-coins-v1","coins":read.record.value.order.duplicate(),"letters":[],"operations":["custody"]} if read.ok else {}
static func travel_binding(definitions: RefCounted) -> Dictionary:
	var binding := custody_binding(definitions)
	if not binding.is_empty():
		binding.operations.append("tender")
		binding.letters = ["merchant-letter"]
	return binding

func request_claimed(key: String) -> bool:
	return _receipts.has(key)
func binding_valid(owner: Object, value: Variant) -> bool:
	if not value is Dictionary or value.size() != 4+int(value.has("operations")) or not Data.Paths.valid_id(value.get("provider","")) or not Data.Paths.valid_id(value.get("profile","")) or not Data.keys(value.get("coins")) or not Data.keys(value.get("letters")): return false
	if value.has("operations"):
		if not Data.keys(value.operations) or value.operations.is_empty(): return false
		for operation in value.operations:
			if operation not in ["custody","loot","intake","tender"]: return false
	var authority: RefCounted = _authority.get_ref()
	var adapter: RefCounted = authority.definitions._adapters.get(Data.DOMAIN,{}).get("adapter")
	if adapter == null or not adapter.supports(value.provider,"custody-v1"): return false
	if not authority.capacity.policy(value.get("profile",""),"money").ok: return false
	var methods: Array = []
	if permits(value,"intake") or permits(value,"loot"): methods.append_array(["money_intake","money_revision"])
	if permits(value,"tender"): methods.append_array(["money_quote","money_complete","money_revision"])
	if (permits(value,"intake") or permits(value,"loot")) and not adapter.supports(value.provider,"intake-v1"): return false
	if permits(value,"tender") and not adapter.supports(value.provider,"quote-v1"): return false
	if not methods.is_empty():
		var declarations: Array[Dictionary] = authority.visit_custody._binding_methods(owner)
		for method in methods:
			if not A.signature_in(declarations,method,0 if method == "money_revision" else 1,TYPE_INT if method == "money_revision" else TYPE_DICTIONARY): return false
	for id in value.coins:
		if not authority.capacity.policy(id,"denomination").ok: return false
	for id in value.letters:
		var p: Dictionary = authority.capacity.policy(id,"letter")
		if not p.ok or p.value.provider != value.provider: return false
	return true
func _key(owner: Object, request: Dictionary) -> String:
	return _authority.get_ref().operation_key(owner,request)
func _response(owner: Object, method: String, request: Dictionary) -> Dictionary:
	return _authority.get_ref().collections._provider_result(owner.call(method,request.duplicate(true)))
func policy(record: Dictionary) -> Dictionary:
	var m: Dictionary = record.get("money",{})
	if m.get("form") not in ["coin","letter"]: return A.fail("invalid_money")
	if record.get("state") != preload("res://scripts/data/item_collections.gd").ordinary_state(): return A.fail("required_money_state_provider")
	return {"ok":true,"eligible":m.form == "coin","cap":0,"contract":{"provider":"builtin.money-v1","state_rule":"exact-per-unit-v1","contents":{}},"provenance":m.provenance.duplicate(true)}
func physical_coin(record: Dictionary) -> bool:
	var m: Dictionary = record.get("money",{})
	if record.kind != "money" or m.get("form") != "coin" or m.get("profile") != record.profile or record.id.category != "stack": return false
	var p: Dictionary = _authority.get_ref().capacity.policy(record.profile,"denomination")
	return p.ok and record.definition == p.identity and m.get("unit") == p.value.unit and m.get("value") == p.value.value and record.weight_nanokg == p.value.nanokg and policy(record).ok

func state_check(owner: Object, request: Dictionary, record: Dictionary, action: String) -> Dictionary:
	var authority: RefCounted = _authority.get_ref()
	var auth: Dictionary = authority.context(owner,request)
	if not auth.ok: return auth
	if not auth.value.has("money") or not permits(auth.value.money,"custody"): return A.fail("unauthorized")
	var m: Dictionary = record.money
	if m.profile not in auth.value.money["coins" if m.form == "coin" else "letters"]: return A.fail("unauthorized")
	if action in ["consume","intake"]: return A.fail("required_money_participant")
	if m.form == "letter" and action in ["split","merge"]: return A.fail("unsupported_split")
	return policy(record)
func intake(owner: Object, request: Dictionary) -> Dictionary:
	var authority: RefCounted = _authority.get_ref()
	var auth: Dictionary = authority.context(owner,request)
	if not auth.ok: return auth
	if not auth.value.has("money") or not permits(auth.value.money,"intake") or not Data.Paths.valid_id(request.get("request","")): return A.fail("unauthorized")
	for field in request:
		if field not in ["session","context","request","sequence","profile","quantity","face"]: return A.fail("invalid_request")
	var key := _key(owner,request)
	if authority.loot.claimed(key) or authority._receipts.has(key) or authority._generation.has(key) or authority.collections._receipts.has(key) or authority.equipment.request_claimed(key) or authority.condition.request_claimed(key): return A.fail("request_conflict")
	if _receipts.has(key): return _receipts[key].outcome.duplicate(true) if _receipts[key].input == request else A.fail("request_conflict")
	if not _sequence_current(owner,request): return A.fail("stale_money_sequence")
	if not authority._begin(request): return A.fail("busy")
	var result := _intake(owner,request,auth.value)
	if result.get("committed",false):
		_cursors[_claim(owner,request)] = request.sequence
		_receipts[key] = {"input":request.duplicate(true),"outcome":result.duplicate(true)}
	return authority._end(result)
func _intake(owner: Object, request: Dictionary, auth: Dictionary) -> Dictionary:
	var authority: RefCounted = _authority.get_ref()
	var prepared := prepare_intake(owner,request,auth)
	if not prepared.ok: return prepared
	var record: Dictionary = prepared.record
	var allocated: Dictionary = authority._allocator.allocate(record.identity_category)
	if not allocated.ok: return allocated
	record.id = allocated.id
	authority._possessions[authority._id_key(record.id)] = record
	return {"ok":true,"committed":true,"kind":"money_intake","record":record.duplicate(true)}

func prepare_intake(owner: Object, request: Dictionary, auth: Dictionary) -> Dictionary:
	var authority: RefCounted = _authority.get_ref()
	if not auth.has("money") or not (permits(auth.money,"intake") or permits(auth.money,"loot")): return A.fail("unauthorized_intake")
	var form: String = "coin" if request.get("profile") in auth.money.coins else "letter"
	if request.get("profile") not in auth.money["coins" if form == "coin" else "letters"] or not A.integer(request.get("quantity"),1,2147483647): return A.fail("unauthorized_intake")
	if form == "letter" and (request.quantity != 1 or not A.integer(request.get("face"),1)): return A.fail("invalid_letter")
	if form == "coin" and request.has("face"): return A.fail("invalid_request")
	var p: Dictionary = authority.capacity.policy(request.profile,"denomination" if form == "coin" else "letter")
	if not p.ok: return p
	if form == "coin" and not A.multiply(request.quantity,p.value.value).ok: return A.fail("overflow")
	var revision: Variant = owner.money_revision()
	if not A.integer(revision): return A.fail("provider_failure")
	var authorized := _response(owner,"money_intake",request)
	if not authorized.ok: return authorized
	if authorized != {"ok":true,"authorized":true}: return A.fail("provider_failure")
	if not authority.context(owner,request).ok: return A.fail("stale_session")
	if owner.money_revision() != revision: return A.fail("stale_admission")
	return _instrument_record(request,auth,p,form)

## Fresh scenario setup only, with no persistent intake permission or receipt.
func prepare_fresh_coin(owner: Object, ticket: Dictionary, entry: Dictionary, auth: Dictionary) -> Dictionary:
	var authority: RefCounted = _authority.get_ref()
	if not authority._core.get_ref().fresh_entry_current(owner,ticket) or authority._fresh_inventory.get("ticket") != ticket or authority._fresh_inventory.get("declaration") != auth or entry not in authority._fresh_inventory.get("kit",{}).get("coins",[]): return A.fail("unauthorized_fresh_coins")
	if not auth.has("money") or entry.profile not in auth.money.coins or not A.integer(int(entry.quantity),1,2147483647): return A.fail("unauthorized_fresh_coins")
	var p: Dictionary = authority.capacity.policy(entry.profile,"denomination")
	if not p.ok: return p
	if not A.multiply(int(entry.quantity),int(p.value.value)).ok: return A.fail("overflow")
	return _instrument_record({"context":auth.id,"profile":entry.profile,"quantity":int(entry.quantity)},auth,p,"coin")

func _instrument_record(request: Dictionary, auth: Dictionary, p: Dictionary, form: String) -> Dictionary:
	var monetary := {"form":form,"profile":request.profile,"unit":p.value.unit,"provenance":p.value.provenance.duplicate(true)}
	if form == "coin": monetary.value = int(p.value.value)
	else: monetary.merge({"issuer":p.value.issuer,"remaining":request.face,"provider":p.value.provider,"version":Data.VERSION})
	var record := {"definition":p.identity.duplicate(true),"profile":request.profile,"kind":"money","category":"semantic","stack_type":"money","material":"","style":"","dye":"","condition":0,"maximum_condition":0,"value":0,"weight_nanokg":p.value.nanokg,"weight_kg":float(p.value.nanokg)/1000000000.0,"quantity":request.quantity,"revision":1,"state":preload("res://scripts/data/item_collections.gd").ordinary_state(),"money":monetary,"custody":{"owner":auth.custody,"context":request.context},"identity_category":"stack" if form == "coin" else "item","pending_consumers":["save"]}
	# DATA's JSON reader admits integral numeric values; live money remains integer.
	record.weight_nanokg = int(p.value.nanokg); record.quantity = int(request.quantity)
	record["origin"] = {"owner":auth.custody,"context":request.context}
	return {"ok":true,"record":record}

## Gold formula units map through the source's existing monetary policy. No
## rounding, silently dropped remainder or invented fractional coin is allowed.
func prepare_loot_coin(owner: Object, request: Dictionary, auth: Dictionary) -> Dictionary:
	var authority: RefCounted = _authority.get_ref()
	if not auth.has("money") or not (permits(auth.money,"loot") or permits(auth.money,"intake")): return A.fail("unauthorized_loot_money")
	var amount := gold_formula_amount(owner,request,request.quantity)
	if not amount.ok: return amount
	var denomination: Dictionary = authority.capacity.policy(request.profile,"denomination")
	if not denomination.ok: return denomination
	if denomination.value.unit != amount.unit or int(amount.value)%int(denomination.value.value) != 0: return A.fail("unrepresentable_loot_gold")
	var count: int = int(amount.value)/int(denomination.value.value)
	if not A.integer(count,1,2147483647): return A.fail("loot_overflow")
	return prepare_intake(owner,request.merged({"quantity":count},true),auth)

## A summary projects counts from the only possession store. Bank balances have
## no entry here and cannot become a source merely by appearing in a quote.
func wallet(owner: Object, request: Dictionary, container: Dictionary) -> Dictionary:
	var authority: RefCounted = _authority.get_ref()
	var found: Dictionary = authority.collections.projection(owner,request,container)
	if not found.ok: return found
	var counts := {}
	var totals := {}
	var letters: Array = []
	for r: Dictionary in found.entries:
		if not r.has("money"): continue
		if r.money.form == "letter": letters.append({"id":r.id,"instrument":r.money.duplicate(true)})
		else:
			var sum := A.add(counts.get(r.profile,0),r.quantity)
			if not sum.ok: return sum
			counts[r.profile] = sum.value
			var value := A.multiply(r.quantity,r.money.value)
			if not value.ok: return value
			var total := A.add(totals.get(r.money.unit,0),value.value)
			if not total.ok: return total
			totals[r.money.unit] = total.value
	return {"ok":true,"counts":counts,"totals":totals,"letters":letters}

func gold_formula_amount(owner: Object, request: Dictionary, gold: Variant) -> Dictionary:
	var authority: RefCounted = _authority.get_ref()
	var auth: Dictionary = authority.context(owner,request)
	if not auth.ok: return auth
	if not auth.value.has("money") or not A.integer(gold): return A.fail("invalid_money")
	var profile: Dictionary = authority.capacity.policy(auth.value.money.profile,"money")
	if not profile.ok: return profile
	var mapped := A.multiply(gold,profile.value.gold_value)
	if mapped.ok: mapped.unit = profile.value.unit
	return mapped

func _quote(owner: Object, request: Dictionary, auth: Dictionary) -> Dictionary:
	var result := _response(owner,"money_quote",request)
	if not result.ok: return result
	var q: Variant = result.get("quote")
	if result.size() != 2 or not quote_valid(q,auth.money.provider): return A.fail("provider_failure")
	for field: String in ["sequence","revision","price","fees","coin_offer"]: q[field] = int(q[field])
	return {"ok":true,"quote":q}

## Same complete typed quote envelope for live admission and retained facts.
static func quote_valid(q: Variant, provider: String) -> bool:
	if not q is Dictionary or q.size() != 18 or not A.integer(q.get("sequence"),1): return false
	for field in ["id","unit","region","institution","provider"]:
		if not Data.Paths.valid_id(q.get(field,"")): return false
	if q.provider != provider or not A.integer(q.get("revision")) or not A.integer(q.get("price")) or not A.integer(q.get("fees")) or not A.integer(q.get("coin_offer")) or q.get("tender") not in ["exact","change"] or typeof(q.get("wagon")) != TYPE_BOOL or not Data.keys(q.get("rates")): return false
	for field in ["sources","outputs","change"]:
		if not q.get(field) is Array: return false
	for field in ["recipient","destination"]:
		if not q.get(field) is Dictionary: return false
	return true
func _source(owner: Object, request: Dictionary, id: Variant, wagon_allowed: bool) -> Dictionary:
	var authority: RefCounted = _authority.get_ref()
	var c: Dictionary = authority.collections._container(owner,request,id)
	if not c.ok: return c
	if c.authorization.get("capacity",{}).get("kind") == "wagon" and not wagon_allowed: return A.fail("wagon_funds_denied")
	return {"ok":true,"collection":c.record,"records":authority.collections._records(id)}
func _subset(denominations: Array, counts: Dictionary, values: Dictionary, target: int, limit: int) -> Dictionary:
	# Explicit deterministic depth-first subset search. Earlier profile denominations
	# take the largest count first; no hidden greedy fallback or optimal packing.
	var stack: Array = [{"index":0,"remaining":target,"selected":{}}]
	var steps := 0
	while not stack.is_empty():
		steps += 1
		if steps > limit: return A.fail("tender_search_limit")
		var node: Dictionary = stack.pop_back()
		if node.remaining == 0: return {"ok":true,"selected":node.selected}
		if node.index >= denominations.size(): continue
		var id: String = denominations[node.index]
		var maximum: int = mini(counts.get(id,0),node.remaining/int(values[id]))
		if node.index == denominations.size()-1:
			if node.remaining%int(values[id]) == 0 and node.remaining/int(values[id]) <= maximum:
				var selected: Dictionary = node.selected.duplicate()
				selected[id] = node.remaining/int(values[id])
				return {"ok":true,"selected":selected}
			continue
		if maximum > limit-stack.size(): return A.fail("tender_search_limit")
		for n in maximum+1:
			var selected: Dictionary = node.selected.duplicate()
			selected[id] = n
			stack.append({"index":node.index+1,"remaining":node.remaining-n*int(values[id]),"selected":selected})
	return A.fail("exact_tender_unavailable")
# Shared exact denomination and credit selection. The caller supplies
# accessible records and a resolved rate table, never a second wallet.
func funding(records: Array, money: Dictionary, total: int, rates: Array, offer := -1) -> Dictionary:
	var authority: RefCounted = _authority.get_ref()
	var remaining := total
	var values := {}
	var counts := {}
	var coin_value := 0
	for denomination in money.order:
		var d: Dictionary = authority.capacity.policy(denomination,"denomination")
		if not d.ok: return d
		values[denomination] = int(d.value.value)
		counts[denomination] = 0
	for r: Dictionary in records:
		if not r.has("money") or r.money.form!="coin" or not values.has(r.profile): continue
		var count := A.add(counts[r.profile],r.quantity)
		var product := A.multiply(r.quantity,values[r.profile])
		if not product.ok or not count.ok: return A.fail("overflow")
		counts[r.profile] = count.value
		var sum := A.add(coin_value,product.value)
		if not sum.ok: return sum
		coin_value = sum.value
	var debits := []
	var available := coin_value
	var unsupported := false
	for r: Dictionary in records:
		if not r.has("money") or r.money.form!="letter": continue
		var instrument: Dictionary = r.money
		var rate := {}
		for candidate: Dictionary in rates:
			if candidate.issuer!=instrument.issuer or candidate.face_unit!=instrument.unit or candidate.provider!=instrument.provider or candidate.local_unit!=money.unit: continue
			if not rate.is_empty(): return A.fail("conflicting_rate")
			rate = candidate
		if rate.is_empty():
			unsupported = true
			if coin_value<total and remaining>0: return A.fail("unsupported_rate")
			continue
		var lots: int = int(instrument.remaining)/int(rate.denominator)
		var possible := A.multiply(lots,rate.numerator)
		if not possible.ok: return possible
		var sum := A.add(available,possible.value)
		if not sum.ok: return sum
		available = sum.value
		if coin_value>=total or remaining==0: continue
		lots = mini(lots,remaining/int(rate.numerator))
		if lots==0: continue
		var debit: int = lots*int(rate.denominator)
		var credit: int = lots*int(rate.numerator)
		remaining -= credit
		debits.append({"id":r.id.duplicate(),"face_unit":instrument.unit,"face":debit,"local_unit":money.unit,"local":credit,"rate":rate.duplicate(true)})
	var offered: int = remaining if offer<0 else offer
	if offered<remaining or offered>coin_value: return A.fail("insufficient_funds").merged({"available":available})
	var selected := _subset(money.order,counts,values,offered,money.search_limit)
	if not selected.ok: return selected
	return {"ok":true,"selected":selected.selected,"offered":offered,"remaining":remaining,"debits":debits,"available":available,"coins":coin_value,"unsupported":unsupported}

func _reduce(record: Dictionary, amount: int, plan: Dictionary) -> void:
	var key: String = _authority.get_ref()._id_key(record.id)
	var changed := record.duplicate(true)
	changed.revision += 1
	if changed.has("money") and changed.money.form=="letter":
		changed.money.remaining -= amount
		plan[key] = changed if changed.money.remaining>0 else {}
	else:
		changed.quantity -= amount
		plan[key] = changed if changed.quantity>0 else {}

func _move(owner: Object, request: Dictionary, record: Dictionary, quantity: int, destination: Dictionary, plan: Dictionary, categories: Array) -> Dictionary:
	var authority: RefCounted = _authority.get_ref()
	var local: Dictionary = request.merged({"context":record.custody.context,"action":"transfer","id":record.id,"quantity":quantity,"destination":destination,"mode":"no_stack"},true)
	var access: Dictionary = authority.collections.access(owner,local,record)
	if not access.ok: return access
	var checked: Dictionary = authority.collections._state_check(owner,local,record,"transfer")
	if not checked.ok: return checked
	var dest: Dictionary = authority.collections._container(owner,request,destination)
	if not dest.ok: return dest
	return authority.collections._move_plan(owner,local,record,dest.record,plan,categories)
func prepare(owner: Object, request: Dictionary) -> Dictionary:
	var authority: RefCounted = _authority.get_ref()
	var auth: Dictionary = authority.context(owner,request)
	if not auth.ok: return auth
	if not auth.value.has("money") or not permits(auth.value.money,"tender") or not Data.Paths.valid_id(request.get("request","")): return A.fail("unauthorized")
	if request.size() != 4 or not _sequence_current(owner,request): return A.fail("stale_money_sequence")
	if not authority._begin(request): return A.fail("busy")
	return authority._end(_prepare(owner,request,auth.value))
func _prepare(owner: Object, request: Dictionary, auth: Dictionary) -> Dictionary:
	var authority: RefCounted = _authority.get_ref()
	var quoted := _quote(owner,request,auth)
	if not quoted.ok: return quoted
	var q: Dictionary = quoted.quote
	var money: Dictionary = authority.capacity.policy(auth.money.profile,"money")
	if not money.ok: return money
	if money.value.unit != q.unit: return A.fail("unsupported_unit")
	var total := A.add(q.price,q.fees)
	if not total.ok: return total
	var remaining: int = total.value
	var records: Array = []
	var seen := {}
	var facts := {}
	for source in q.sources:
		var found := _source(owner,request,source,q.wagon)
		if not found.ok: return found
		var key: String = authority.collections._key(source)
		if seen.has(key) or source == q.recipient: return A.fail("invalid_sources")
		seen[key] = true
		facts[key] = found.collection.revision
		records.append_array(found.records)
	records.sort_custom(func(a: Dictionary,b: Dictionary): return IDs.less(a.id,b.id))
	var rates := []
	if records.any(func(row):return row.get("money",{}).get("form")=="letter"):
		for rate_id in q.rates:
			var read: Dictionary = authority.capacity.policy(rate_id,"rate")
			if not read.ok: return read
			var v: Dictionary = read.value
			if v.institution==q.institution and v.region==q.region and v.local_unit==q.unit and v.provider==q.provider: rates.append(v)
	var selected := funding(records,money.value,remaining,rates,-1 if q.tender=="exact" else q.coin_offer)
	if not selected.ok: return selected
	remaining = selected.remaining
	var offered: int = selected.offered
	var face_debits: Array = selected.debits
	var plan := {}
	var categories: Array = []
	for debit in face_debits:
		_reduce(authority._possessions[authority._id_key(debit.id)],debit.face,plan)
	# A virtual inn supplies a consumed service. Retire exactly the selected
	# coin units in the same guarded collection plan as any other tender.
	# No reusable service inventory or unbounded stock of paid coins.
	var service: bool = q.provider=="builtin.physical-coins-v1"
	if service:
		var core: RefCounted = authority._core.get_ref()
		if owner!=core.provider or auth.custody!="m2-player" or not core.travel.fare.accepts(owner,request,q): return A.fail("unauthorized")
	else:
		var recipient := _source(owner,request,q.recipient,true)
		if not recipient.ok: return recipient
	for r: Dictionary in records:
		if not r.has("money") or r.money.form != "coin": continue
		var quantity: int = mini(r.quantity,selected.selected.get(r.profile,0))
		if quantity == 0: continue
		if service:
			var access: Dictionary = authority.collections.access(owner,request,r)
			if not access.ok: return access
			var key: String = authority._id_key(r.id)
			plan[key] = {} if quantity==r.quantity else r.merged({"quantity":r.quantity-quantity,"revision":r.revision+1},true)
		else:
			var moved := _move(owner,request,r,quantity,q.recipient,plan,categories)
			if not moved.ok: return moved
		selected.selected[r.profile] -= quantity
	var change_value := 0
	var output_seen := {}
	for group in ["outputs","change"]:
		for output in q[group]:
			if not output is Dictionary or output.size() != 2 or not A.integer(output.get("quantity"),1,2147483647) or not authority.collections._valid_id(output.get("id")): return A.fail("invalid_output")
			var key: String = authority._id_key(output.id)
			if output_seen.has(key) or plan.has(key): return A.fail("conflicting_output")
			output_seen[key] = true
			var found: Dictionary = authority.inspect(request.session,output.id)
			if not found.ok or found.record.custody.get("container") != q.recipient or output.quantity > found.record.quantity: return A.fail("missing_output_supply")
			if group == "change":
				if not found.record.has("money") or found.record.money.form != "coin" or found.record.money.unit != q.unit or found.record.profile not in money.value.order: return A.fail("invalid_change")
				var product := A.multiply(output.quantity,found.record.money.value)
				if not product.ok: return product
				var sum := A.add(change_value,product.value)
				if not sum.ok: return sum
				change_value = sum.value
			var moved := _move(owner,request,found.record,output.quantity,q.destination,plan,categories)
			if not moved.ok: return moved
	if change_value != offered-remaining: return A.fail("change_mismatch")
	var admitted: Dictionary = authority.collections._admit(owner,request.merged({"action":"tender"},true),plan)
	if not admitted.ok: return admitted
	var capacity: Dictionary = authority.capacity.validate(owner,request,plan)
	if not capacity.ok: return capacity
	if not authority.context(owner,request).ok: return A.fail("stale_session")
	return {"ok":true,"quote":q.duplicate(true),"plan":plan,"categories":categories,"face_debits":face_debits,"coin_debit":offered,"change_value":change_value,"capacity":capacity,"source_revisions":facts,"money_revision":owner.money_revision(),"collection_revision":owner.collection_revision()}

func commit(owner: Object, request: Dictionary, accepted: Dictionary) -> Dictionary:
	var authority: RefCounted = _authority.get_ref()
	var auth: Dictionary = authority.context(owner,request)
	if not auth.ok: return auth
	if not auth.value.has("money") or not permits(auth.value.money,"tender") or not Data.Paths.valid_id(request.get("request","")): return A.fail("unauthorized")
	var key := _key(owner,request)
	if authority.loot.claimed(key) or authority._receipts.has(key) or authority._generation.has(key) or authority.collections._receipts.has(key) or authority.equipment.request_claimed(key) or authority.condition.request_claimed(key): return A.fail("request_conflict")
	if not authority._begin(request): return A.fail("busy")
	if _receipts.has(key):
		var previous: Dictionary = _receipts[key]
		if previous.has("recovery"): return authority._end(A.fail("restored_operation_requires_recovery"))
		if previous.input != request or previous.accepted != accepted: return authority._end(A.fail("request_conflict"))
		return authority._end(_acknowledge(owner,key))
	if not _sequence_current(owner,request): return authority._end(A.fail("stale_money_sequence"))
	var prepared := _prepare(owner,request,auth.value)
	if not prepared.ok: return authority._end(prepared)
	if prepared != accepted: return authority._end({"ok":false,"kind":"renewed_acceptance_required","prepared":prepared})
	var quote_key: String = auth.value.money.provider+":"+prepared.quote.id
	var quote_claim: String = _claim(owner,request)+":"+auth.value.money.provider
	if prepared.quote.sequence <= _quote_cursors.get(quote_claim,0): return authority._end(A.fail("stale_quote_sequence"))
	if _committed_quotes.has(quote_key): return authority._end(A.fail("quote_already_committed"))
	var result: Dictionary = authority.collections._commit(owner,request.merged({"action":"tender"},true),prepared.plan,prepared.categories,"tender",_guard.bind(owner,request,prepared))
	if not result.ok: return authority._end(result)
	result.quote = prepared.quote.duplicate(true)
	result.face_debits = prepared.face_debits.duplicate(true)
	result.coin_debit = prepared.coin_debit
	result.change_value = prepared.change_value
	result.operation = {"custody":auth.value.custody,"context":request.context,"request":request.request,"provider":auth.value.money.provider,"schema":"item-tender-operation-v1"}
	result.obligations = ["econ-acknowledgment"]
	_receipts[key] = {"input":request.duplicate(true),"accepted":accepted.duplicate(true),"outcome":result.duplicate(true)}
	_committed_quotes[quote_key] = key
	_cursors[_claim(owner,request)] = request.sequence
	_quote_cursors[quote_claim] = prepared.quote.sequence
	return authority._end(_acknowledge(owner,key))
func _guard(owner: Object, request: Dictionary, accepted: Dictionary) -> Dictionary:
	var authority: RefCounted = _authority.get_ref()
	var auth: Dictionary = authority.context(owner,request)
	if not auth.ok: return auth
	var current := _quote(owner,request,auth.value)
	if not current.ok: return current
	if current.quote != accepted.quote or owner.money_revision() != accepted.money_revision or owner.collection_revision() != accepted.collection_revision: return A.fail("renewed_acceptance_required")
	return {"ok":true}
func _acknowledge(owner: Object, key: String) -> Dictionary:
	var receipt: Dictionary = _receipts[key]
	if not receipt.outcome.obligations.is_empty():
		var response := _response(owner,"money_complete",receipt.outcome)
		if response == {"ok":true,"acknowledged":true}: receipt.outcome.obligations.clear()
		else:
			var recovery: Dictionary = receipt.outcome.duplicate(true)
			recovery.ok = false
			recovery.kind = "recovery_required"
			return recovery
	return receipt.outcome.duplicate(true)
