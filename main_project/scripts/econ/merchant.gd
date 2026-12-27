extends RefCounted
## ECON owns the audience, offer and unacknowledged settlement. All item
## membership and quantities are read from the current ITEM collections.
const Buildings = preload("res://scripts/world/building_routes.gd")
const Access = preload("res://scripts/econ/provider_access.gd")
const Words = preload("res://scripts/ui/talk_words.gd")
const Price = preload("res://scripts/rule/trade_price.gd")
const Plan = preload("res://scripts/item/merchant_plan.gd")
var _basket := {}
var _slots := {}
var _draft := 0
var _serial := 0
var _review := {}
var _operation := {}
var _handoff := {}
var _preview := {}
var _busy := false
var _pricing_source := ""
var receiver := Callable()
var interrupt := Callable()
var _pending := {}
var _requesting_practice := false
var _choice := "coin"
var _seller := {}
var _world: WeakRef
var _sequence := 0
var _route := {}
var _shop := {}
var _contact := {}
var _sources := {}
var _eligible := {}
var _selection := {}
var _revision := -1
var _empty := ""

func _init(w: RefCounted) -> void: _world = weakref(w)
func world() -> RefCounted: return _world.get_ref()
func core() -> RefCounted: return world()._core.get_ref()
func shell() -> RefCounted: return core().placed_people.shell.get_ref()
func active() -> bool: return not _route.is_empty()
func selling() -> bool: return _route.get("mode") in ["sell","combined"]
func buying() -> bool: return _route.get("mode")!="sell"
func day() -> int: return world().collection_now()/86400000
func sequence() -> int: return _route.get("sequence",-1)
func selection() -> Dictionary: return _selection.duplicate(true)
func phrase(key: String, fallback: String) -> String: return Words.line(shell(),"trade."+key,fallback)
func empty_reason() -> String: return _empty

func close() -> void:
	if not active(): return
	var kind: String = _route.kind
	_route = {}
	_basket = {}
	_slots = {}
	_edited()
	if not pending(): receiver = Callable()
	_choice = "coin"
	_seller = {}
	_shop = {}
	_contact = {}
	_sources = {}
	_eligible = {}
	_selection = {}
	_empty = ""
	_revision = -1
	if kind=="guild": core().placed_people.guild.close()
	if kind=="merchant": core().conversation.close()

func browse_shelf(offer: Dictionary) -> bool:
	return not active() and offer.access.session==world()._scope and offer.access.allowed

func redeem(offer: Dictionary) -> bool:
	if not world().fixtures.confirm_shelf(self,offer): return false
	return _open("shelf",offer,"buy")

func merchant(owner: RefCounted, claim: Dictionary) -> bool:
	if owner!=core().conversation or owner.menu!=claim or claim.service.capability not in ["sell","sell-repair"]: return false
	return _open("merchant",claim,"sell")

func guild(visit: RefCounted) -> Dictionary:
	if visit!=core().placed_people.guild or visit.route.id not in ["items","souls","sell"] or not visit.benefits().current(visit,visit.route.id): return {"ok":false}
	return {"ok":_open("guild",visit.claim,"sell" if visit.route.id=="sell" else "buy"),"kind":"browse"}

func _staff(room: RefCounted) -> Dictionary:
	var result := {}
	for r in room.rows.values():
		if not r.provider or not core().placed_people.bound(r): continue
		var service := Access.resolve(room,r)
		Access.regional(core(),world()._scope,room,service)
		if service.get("capability") not in ["sell","sell-repair"] or service.reason!="" or service.owner!=room.establishment: continue
		if not result.is_empty(): return {}
		result = {"actor":r.actor,"revision":r.revision,"service":service}
	return result

func contact(claim: Dictionary) -> Dictionary:
	if _contact.is_empty() or _route.get("claim")!=claim: return {}
	return _contact.duplicate(true)

func _current() -> bool:
	var c := core()
	var w := world()
	var room: RefCounted = c.placed_people.live
	if not active() or room==null or _route.session!=w._scope or room.establishment!=_route.establishment or _route.day!=day() or _route.actor!=c.player_actor or c._save_capture or c.calendar.pending() or c.calendar.committing(): return false
	if not w._state.access.permitted or not w.unclaimed_physical_context(w._scope).ok: return false
	var claim: Dictionary = _route.claim
	var hours := Buildings.hours(c,w._scope,room.region,room.rule)
	if not hours.ok or hours.holiday or hours.locked or not hours.permission: return false
	match _route.kind:
		"shelf":
			if _shop.require_staff and _staff(room)!=_route.staff: return false
			return w.fixtures.current(claim.target,claim.access)
		"merchant":
			return c.conversation.menu==claim and c.placed_people.speaking(claim,true) and claim.service.reason=="" and claim.service.provider==claim.actor and (not buying() or hours.allowed)
		"guild":
			var visit: RefCounted = c.placed_people.guild
			return visit.claim==claim and visit.route==_route.entitlement and visit.benefits().current(visit,_route.service) and claim.service.reason in ["","restricted","closed"]
	return false

func _open(kind: String, claim: Dictionary, mode: String) -> bool:
	var c := core()
	var room: RefCounted = c.placed_people.live
	if locked() or active() or room==null or not shell().windows.top().is_empty(): return false
	_shop = {}
	_contact = {}
	var policy: Dictionary = c.items.stock.policy()
	if policy.is_empty(): return false
	_pricing_source = c.items.stock.pricing_source
	var profile: String = policy.types.get(str(int(room.rule.type)),"")
	if kind!="guild":
		var read: Dictionary = c.items.loot.definition(profile,"merchant")
		if not read.ok: return false
		_shop = read.record.value
		if kind=="merchant" and _shop.combined and claim.service.ownership=="establishment": mode = "combined"
	else: profile = "stock-sources"
	var staff := {}
	if kind=="shelf" and _shop.require_staff:
		staff = _staff(room)
		if staff.is_empty():
			_shop = {}
			return false
	if kind!="shelf":
		_contact = c.interactions.target().get("target",{})
		if _contact.get("actor")!=claim.actor:
			_contact = {}
			_shop = {}
			return false
	var entitlement: Dictionary = c.placed_people.guild.route.duplicate(true) if kind=="guild" else {}
	_sequence += 1
	_route = {"kind":kind,"mode":mode,"session":world()._scope,"actor":c.player_actor,"day":day(),"sequence":_sequence,
		"claim":claim.duplicate(true),"establishment":room.establishment,"provider":claim.get("actor",staff.get("actor","")),
		"service":entitlement.get("id",claim.get("service",{}).get("service","shelf")),"entitlement":entitlement,"staff":staff,
		"price_inputs":{"region":room.region,"quality":int(room.rule.quality),"type":int(room.rule.type),"policy":profile,
			"market":_market(room.region)}}
	if not _current() or not _collect(room) or not _current():
		_reset_failed()
		return false
	_revision = c.items.inventory_revision()
	var view: RefCounted = shell().inventory_view
	if not view.open().ok:
		_reset_failed()
		return false
	view.mode = "select"
	view.category = "all"
	view.notice = _empty
	view._focus = "mode-select"
	return true

func _reset_failed() -> void:
	# The caller still owns refusal and releasing the audience.
	_route.kind = "failed"
	close()

static func visible_at_guild(r: Dictionary, entitlement: Dictionary) -> bool:
	if entitlement.get("kind")!="authorized": return false
	if entitlement.id=="souls": return r.kind=="soul-container"
	return entitlement.id=="items" and (r.kind!="soul-container" or entitlement.souls)

func _collect(room: RefCounted, refresh := true) -> bool:
	var c := core()
	var fixtures: RefCounted = world().fixtures
	var rows := []
	if _route.kind=="shelf": rows.append(_route.claim.target.fixture)
	elif _route.mode=="combined":
		for f in room.fixtures.values():
			if f.facts.role=="shop": rows.append(f.facts)
		if rows.is_empty(): return false
	elif selling() and _shop.get("sold",{}).has("fixture"):
		for f in room.fixtures.values():
			if f.facts.role=="shop" and f.facts.record==_shop.sold.fixture: rows.append(f.facts)
		if rows.size()!=1: return false
	elif _route.kind=="guild" and buying():
		var source: String = room.establishment+"|guild"
		rows.append({"room":room.room,"establishment":room.establishment,"id":source,"role":"guild","record":"guild","stock":source})
	for f: Dictionary in rows:
		var id: String = fixtures.custody(f.id)
		var row: Dictionary = fixtures.ensure(f) if refresh else fixtures.records.get(id,{})
		if row.is_empty() or (refresh and not c.items.stock.refresh(fixtures,id,row,day(),_shop,_current)): return false
		_sources[id] = {"source":f.stock,"inventory":row.container,"context":id,"generation":row.generation.duplicate()}
		if not buying(): continue
		for r: Dictionary in c.items.collections._records(row.container):
			if r.state.provenance.has("merchant-sold"):
				if c.items.stock.resale(r,row,day())!="buyback": return false
				_add(r,"buyback",f.stock)
				continue
			if r.state.provenance.get("merchandise")!=id: continue
			if _route.kind=="guild" and not visible_at_guild(r,_route.entitlement): continue
			_add(r,"buy",f.stock)
	if buying() and _eligible.is_empty():
		var empty := _sources.values().all(func(s): return s.generation.empty)
		_empty = phrase("empty","There is nothing here.") if empty else phrase("depleted","There is nothing left.")
	if selling():
		var view: RefCounted = shell().inventory_view
		var storage := Plan.storage(c.items,options().sale_source)
		if not storage.ok: return false
		_seller = storage.record
		var local: Dictionary = c.items.collections.projection(view.requester.get_ref(),view.context,_seller.id)
		if not local.ok: return false
		for r: Dictionary in local.entries:
			if _can_sell(r): _add(r,"sell",r.custody.context)
		if _shop.get("accept",[1]).is_empty() or _eligible.is_empty():
			_empty = phrase("none","I buy nothing.") if _shop.get("accept",[1]).is_empty() else phrase("refuse","You have nothing I wish to buy.")
	return true

func _can_sell(r: Dictionary) -> bool:
	var c := core()
	var view: RefCounted = shell().inventory_view
	if r.custody.get("container")!=_seller.id or view.context.actor!=c.player_actor or r.custody.context!=_seller.context or r.state.equipped or r.state.quest or r.state.summoned or not r.state.bindings.is_empty() or r.has("money"): return false
	var request := {"session":_route.session,"context":_seller.context,"request":"merchant-check"}
	if not c.items.collections.access(view.requester.get_ref(),request,r).ok or not c.items.collections._state_check(view.requester.get_ref(),request,r,"merchant-offer").ok: return false
	if r.profile=="dfu-item-093" and c.items.stock.cart_in_use(c.player_actor): return false
	if _route.kind=="guild": return r.state.enchanted
	if _disposition(r).is_empty(): return false
	# Buyers follow the resolved item classification even for groups
	# absent from generated shelves, e.g. furniture at type 7.
	var definition: Dictionary = c.items.definitions.query("item-spell.inputs","catalog",r.definition.record)
	if not definition.ok: return false
	for mapping: String in definition.record.value.mappings:
		if not mapping.begins_with("group:"): continue
		var group := int(mapping.get_slice(":",1))
		if _shop.accept.any(func(value):return int(value)==group): return true
	return false

func _add(r: Dictionary, direction: String, source: String) -> void:
	_eligible[core().items._id_key(r.id)] = {"direction":direction,"source":source,"id":r.id.duplicate(),"revision":r.revision,
		"available":r.quantity,"custody":r.custody.duplicate(true),"eligible":true,
		"generation":_sources.get(r.custody.context,{}).get("generation",{}).duplicate(),
		"disposition":_shop.sold.duplicate(true) if direction=="buyback" else (_disposition(r) if direction=="sell" else {})}

func _record(line: Dictionary) -> Dictionary:
	var c := core()
	var read: Dictionary = c.items.inspect(_route.session,line.id)
	if not read.ok or read.record.custody!=line.custody: return {}
	var r: Dictionary = read.record
	if line.direction=="sell": return r if _can_sell(r) and _disposition(r)==line.disposition else {}
	var row: Dictionary = world().fixtures.records.get(line.custody.context,{})
	if row.get("generation")!=line.generation or row.get("container")!=line.custody.container or row.fixture.stock!=line.source: return {}
	if line.direction=="buyback":
		if c.items.stock.resale(r,row,day())!="buyback": return {}
	elif r.state.provenance.get("merchandise")!=line.custody.context or r.state.provenance.has("merchant-sold"): return {}
	if _route.kind=="guild" and not visible_at_guild(r,_route.entitlement): return {}
	return r

func list_items(remote: bool) -> Array:
	var entries := []
	if not active(): return entries
	var changed: bool = core().items.inventory_revision()!=_revision
	for line in _eligible.values():
		if (line.direction!="sell")!=remote: continue
		var r: Dictionary = _record(line) if changed else core().items.inspect(_route.session,line.id).get("record",{})
		if not r.is_empty() and r.custody==line.custody: entries.append(r)
	return entries

func quantity(id: Dictionary) -> int:
	return _basket.get(core().items._id_key(id),{}).get("quantity",0)

func direction() -> String:
	if _basket.is_empty(): return "buy" if buying() else "sell"
	return "sell" if _basket.values().front().direction=="sell" else "buy"

func protects(id: String) -> bool:
	return active() and _sources.has(id) and not _basket.is_empty()

func check(target: Dictionary, amount: int) -> Dictionary:
	var stale := {"ok":false,"kind":"obsolete"}
	if locked() or not _current() or target.get("merchant")!=sequence(): return stale
	if target.get("draft",_draft)!=_draft: return stale
	if not target.get("id") is Dictionary or not target.id.get("number") is String or target.id.get("category") not in ["item","stack"]: return stale
	var key: String = core().items._id_key(target.id)
	var line: Dictionary = _eligible.get(key,{})
	if line.is_empty() or line.id!=target.id or target.get("inventory")!=line.custody.container: return stale
	var r := _record(line)
	if r.is_empty() or target.get("item_revision")!=r.revision or target.get("quantity",r.quantity)!=r.quantity: return stale
	if amount<1 or amount>r.quantity: return {"ok":false,"kind":"quantity"}
	return {"ok":true,"intent":line.duplicate(true).merged({"quantity":amount,"available":r.quantity,"revision":r.revision,
		"route":_route.duplicate(true),"inventory_revision":core().items.inventory_revision()},true)}

func available() -> bool: return _current()

func _edited() -> void:
	_draft += 1
	_review = {}
	_selection = {}
	_preview = {}

func select(target: Dictionary, amount: int) -> Dictionary:
	var result := check(target,amount)
	if not result.ok: return result
	if not _basket.is_empty() and (result.intent.direction=="sell")!=(direction()=="sell"):
		return {"ok":false,"kind":"mixed"}
	var prior := _preview
	_edited()
	var key: String = core().items._id_key(target.id)
	if not _slots.has(key): _slots[key] = _basket.size()
	_basket[key] = _eligible[key].merged({"quantity":amount})
	_selection = result.intent.duplicate(true)
	_selection.draft = _draft
	result.intent = selection()
	_preview = _calculate(false,key,prior)
	return result

func remove_line(id: Dictionary, draft: int) -> bool:
	if not id.get("number") is String or id.get("category") not in ["item","stack"]: return false
	if locked() or draft!=_draft or not active(): return false
	var key: String = core().items._id_key(id)
	if _basket.get(key,{}).get("id")!=id: return false
	_basket.erase(key)
	_slots.clear()
	for remaining in _basket: _slots[remaining] = _slots.size()
	_edited()
	if not _basket.is_empty(): _preview = _calculate(false)
	return true

func revalidate(intent: Dictionary) -> bool:
	if _busy or _selection.is_empty() or intent!=_selection: return false
	if not _current():
		_expire()
		return false
	for line in _basket.values():
		var row := _record(line)
		if row.is_empty() or row.quantity<line.quantity or (line.id==intent.id and row.revision!=intent.revision): return false
	return true

func _expire() -> void:
	var view: RefCounted = shell().inventory_view
	if view.trading:
		if not view.quantity_draft.is_empty(): view.cancel_quantity()
		if view.active():
			view.feedback = ""
			view.trade_panel = {}
			view.close()
	if active(): close()

func clear() -> void:
	if locked(): return
	_basket = {}
	_slots = {}
	_edited()

func preview() -> Dictionary: return _preview.duplicate(true)

func display_cost() -> String:
	if _basket.is_empty(): return "0"
	return str(_preview.price.base) if _preview.has("price") and _preview.inventory_revision==core().items.inventory_revision() else "!"

func _market(area: String) -> Dictionary:
	var region: Dictionary = core().factions.regional(world()._scope,area)
	if not region.get("ok",false): return {"ready":false}
	return region.market.merged({"source":region.price_source,"score":core().formulas.trade_provider("trade.rise-score")})

func planning() -> bool:
	return _busy and active() and _operation.get("session")==world()._scope and _operation.get("draft")==_draft

func formula_operation_current(operation: Dictionary) -> bool:
	return planning() and operation==_operation

func _invoke(hook: String, data: Dictionary) -> Dictionary:
	var c := core()
	if c.formulas.trade_builtin(hook): return {"ok":true,"value":data.baseline,"provider":"@builtin"}
	return c.formulas.invoke(hook,data,c,self,_route.session,_operation)

func _calculate(full: bool, key := "", prior := {}) -> Dictionary:
	if locked() or not active() or not core().gates.safe: return {"ok":false,"kind":"obsolete"}
	if _basket.is_empty(): return {"ok":false,"kind":"empty"}
	_busy = true
	_operation = {"session":_route.session,"sequence":sequence(),"draft":_draft,"review":_serial}
	var result := _quote(full,key,prior)
	if not planning(): result = {"ok":false,"kind":"obsolete"}
	_operation = {}
	_busy = false
	return result

func _quote(full: bool, key: String, prior: Dictionary) -> Dictionary:
	if core().calendar.pending() or core().calendar.committing(): return {"ok":false,"kind":"market"}
	if not _current(): return {"ok":false,"kind":"route"}
	var c := core()
	var room: RefCounted = c.placed_people.live
	var area: String = room.region
	if area!=_route.price_inputs.region: return {"ok":false,"kind":"route"}
	var quote := {"ok":false,"kind":"invalid","direction":direction(),"lines":[],"draft":_draft}
	var market := _market(area)
	var revision: int = c.items.inventory_revision()
	# Reuse only detached builtin results in this audience. A change of
	# inventory, region, policy inputs or an invalid line forces a rebuild.
	var reuse: bool = not full and key!="" and prior.has("price") and prior.inventory_revision==revision and prior.market==market and prior.price.quality==int(room.rule.quality) and c.formulas.trade_builtin("trade."+quote.direction+"-unit") and c.formulas.trade_builtin("trade."+quote.direction+"-basket")
	var slot: int = _slots[key] if reuse else -1
	if reuse: quote.lines = prior.lines.duplicate()
	var units := []
	for original: Dictionary in ([_basket[key]] if reuse else _basket.values()):
		var r := _record(original)
		var line: Dictionary = original.duplicate(true)
		line.available = r.get("quantity",0)
		line.eligible = line.available>=line.quantity
		if reuse and slot<quote.lines.size(): quote.lines[slot] = line
		else: quote.lines.append(line)
		if not line.eligible: continue
		line.revision = r.revision
		line.condition = r.condition
		line.maximum = r.maximum_condition
		units.append({"profile":r.profile,"quantity":line.quantity,"value":r.value,"condition":r.condition,"maximum":r.maximum_condition})
	if units.size()!=(1 if reuse else _basket.size()): return quote
	quote.inventory_revision = revision
	if not market.ready:
		quote.kind = "market"
		return quote
	var live: Dictionary = c.actors.trade_inputs(_route.session,_route.actor)
	if not live.ok: return quote
	var pricing: Dictionary = c.items.stock.policy().get("pricing",{})
	var price := Price.edit(prior.price,slot,units[0],live.skill,live.personality) if reuse else Price.evaluate(units,quote.direction,market.value,int(room.rule.quality),live.skill,live.personality,pricing,_invoke)
	if not price.ok:
		quote.kind = price.get("kind","price")
		return quote
	price.source = _pricing_source
	quote.price = price
	quote.market = market
	if full:
		quote.route = _route.duplicate(true)
		quote.route.price_inputs.market = market
		quote.route.price_inputs.quality = int(room.rule.quality)
		quote.operation = _operation.duplicate()
		var terms := Plan.preview(c.items,self,quote.lines,price,area)
		quote.terms = terms
		if not terms.ok:
			quote.kind = terms.kind
			return quote
		quote.practice = _award(quote)
		if not quote.practice.ok: return {"ok":false,"kind":"invalid"}
		if not _current(): return {"ok":false,"kind":"route"}
	quote.kind = "offer" if full else "preview"
	quote.ok = true
	return quote

func review() -> Dictionary:
	if locked() or not active(): return {"ok":false,"kind":"obsolete"}
	_serial += 1
	_review = {}
	return _present(_calculate(true),false)

func _present(quote: Dictionary, changed: bool) -> Dictionary:
	if quote.kind=="route":
		_expire()
		return quote
	_preview = quote.duplicate()
	for field in ["operation","terms","route"]: _preview.erase(field)
	if not quote.has("lines"): return quote.duplicate(true)
	# An opaque, unique capability. Reopening the same actor, including
	# after Load Game, cannot recreate the earlier callback.
	_review = {"token":RefCounted.new(),"quote":quote}
	return {"token":_review.token,"quote":quote.duplicate(true),"ok":quote.ok,"kind":quote.kind,"changed":changed}

func reply(token: RefCounted, yes: bool) -> Dictionary:
	if locked() or token==null or _review.get("token")!=token: return {"ok":false,"kind":"obsolete"}
	var accepted: Dictionary = _review.quote
	_review = {}
	if not yes or not accepted.ok: return {"ok":false,"kind":"back"}
	var latest := _calculate(true)
	if latest!=accepted:
		_serial += 1
		if latest.has("operation"): latest.operation.review = _serial
		return _present(latest,true)
	_busy = true
	_handoff = latest
	var response := _settle()
	_handoff = {}
	_busy = false
	if not response.ok and not pending():
		if not _current():
			_expire()
			return {"ok":false,"kind":"route"}
		_serial += 1
		var updated := _calculate(true)
		if updated.has("lines"):
			if updated.ok and updated.terms==accepted.terms and updated.price==accepted.price:
				updated.ok = false
				updated.kind = response.kind
			return _present(updated,true)
	return response

func options() -> Dictionary:
	var policy := preload("res://scripts/data/merchant_policy.gd").exchange(_shop.get("exchange",{}))
	if policy.payout=="manual": policy.payout = _choice
	return policy

func manual() -> bool:
	return selling() and _shop.get("exchange",{}).get("payout")=="manual" and direction()=="sell"

func choose(token: RefCounted, form: String) -> Dictionary:
	if locked() or token==null or token!=_review.get("token") or not manual() or form not in ["coin","letter"]: return {"ok":false,"kind":"obsolete"}
	_choice = form
	_edited()
	return review()

func _disposition(r: Dictionary) -> Dictionary:
	var rule: Dictionary = _shop.get("sold",{})
	if rule.get("mode")!="buyback" or r.profile not in rule.goods: return {"mode":"retire"}
	for id in _sources:
		var row: Dictionary = world().fixtures.records.get(id,{})
		if not row.has("generation") or row.fixture.record!=rule.get("fixture") or row.fixture.establishment!=_route.establishment: continue
		if row.generation!=_sources[id].generation or row.container!=_sources[id].inventory or row.fixture.stock!=_sources[id].source: return {}
		if row.character!=world().discovery._facts().character: return {}
		return _sources[id].merged({"mode":"buyback","seller":row.character,"day":day(),"policy":rule.duplicate(true)})
	return {}

func _award(quote: Dictionary) -> Dictionary:
	var t: Dictionary = quote.terms
	var face: int = t.amount if t.form in ["letter","split"] else 0
	for debit in t.face_debits:
		var sum := Plan.A.add(face,debit.face)
		if not sum.ok: return sum
		face = sum.value
	var amount := int(quote.direction=="sell" or t.price>0)
	if t.options.practice_divisor>0: amount = mini(1000000000,t.price/int(t.options.practice_divisor))
	var data := {"direction":quote.direction,"value":t.price,"unit":t.unit,"fees":t.fees,"face":face,"change":t.change,"baseline":amount}
	var award := _invoke("trade.practice",data)
	if not award.ok: return award
	return {"ok":true,"amount":award.value,"source":award.provider,"input":data}

func locked() -> bool: return _busy or pending()
func pending() -> bool: return not _pending.is_empty()

func committing(offer: Dictionary) -> bool:
	return planning() and is_same(_handoff,offer) and offer.operation==_operation and not pending()

# Read actual inputs after all formula, state, admission and capacity callbacks.
# ITEM holds its operation lock and has already advanced the writer revision.
func final_current(offer: Dictionary) -> bool:
	if not committing(offer) or not _current() or not core().gates.safe: return false
	var c := core()
	var room: RefCounted = c.placed_people.live
	if c.items.inventory_revision()!=offer.inventory_revision+1 or room.region!=offer.terms.area or int(room.rule.quality)!=offer.price.quality or int(room.rule.type)!=offer.route.price_inputs.type: return false
	if _market(room.region)!=offer.market or options()!=offer.terms.options or _basket.size()!=offer.lines.size(): return false
	var live: Dictionary = c.actors.trade_inputs(_route.session,_route.actor)
	if not live.ok or live.skill!=offer.price.skill or live.personality!=offer.price.personality: return false
	for i in offer.lines.size():
		var line: Dictionary = offer.lines[i]
		var r := _record(line)
		if r.is_empty() or r.revision!=line.revision or r.quantity!=line.available or r.condition!=line.condition or r.maximum_condition!=line.maximum or quantity(line.id)!=line.quantity or r.value!=offer.price.lines[i].value: return false
	return true

func practice_current(request: Dictionary) -> bool:
	return _requesting_practice and _busy and pending() and request==_pending.request and _pending.phase in ["credit","ack"]

func _settle() -> Dictionary:
	var offer := _handoff
	var c := core()
	_operation = offer.operation
	var result := Plan.settle(c.items,self,offer)
	_operation = {}
	if not result.ok: return result
	var event := {"operation":offer.operation,"actor":offer.route.actor,"direction":offer.direction,
		"merchant":offer.route.establishment,"provider":offer.route.provider,"service":offer.route.service,
		"payment":offer.terms,"value":offer.terms.price,
		"unit":offer.terms.unit,"practice":offer.practice}
	var request := {"session":offer.route.session,"actor":offer.route.actor,"operation":offer.operation,
		"amount":offer.practice.amount,"value":event.value,"unit":event.unit}
	_pending = {"event":event,"request":request,"phase":"item"}
	_basket = {}
	_slots = {}
	_edited()
	_revision = -1
	_eligible = {}
	_empty = ""
	if _interrupted("item"): return _recovery()
	return _deliver()

func _recovery() -> Dictionary:
	return {"ok":false,"kind":"recovery","committed":true}

# A transport can lose a response at each boundary. This controlled
# interruption point never supplies an outcome, permission or award.
func _interrupted(step: String) -> bool:
	return interrupt.is_valid() and interrupt.call(step)==true

func receiving(operation: Dictionary) -> bool:
	return _busy and _pending.get("phase")=="item" and _pending.request.operation==operation

func _deliver() -> Dictionary:
	if _pending.phase=="item":
		var stock: RefCounted = core().items.stock
		var posted: Dictionary = stock.receive(self,_pending.request.operation)
		if not posted.ok: return _recovery()
		_pending.event.merge({"serial":posted.serial,"transfers":posted.transfers,"issued":posted.issued})
		stock._freeze(_pending.event)
		_pending.phase = "publish"
		if _interrupted("received"): return _recovery()
	if _pending.phase=="publish":
		_pending.phase = "credit"
		if receiver.is_valid(): receiver.call(_pending.event.duplicate(true))
		if _interrupted("publish"): return _recovery()
	if _pending.phase=="credit":
		_requesting_practice = true
		var credited: Dictionary = core().actors.trade_practice(self,_pending.request)
		_requesting_practice = false
		if not credited.ok or _interrupted("credit"): return _recovery()
		_pending.phase = "ack"
	if _pending.phase=="ack":
		_requesting_practice = true
		var released: Dictionary = core().actors.trade_practice(self,_pending.request,true)
		_requesting_practice = false
		if not released.ok: return _recovery()
		_pending.phase = "finish"
		if _interrupted("ack"): return _recovery()
	var result := {"ok":true,"kind":"settled","committed":true,"event":_pending.event}
	_pending = {}
	if not active(): receiver = Callable()
	if active():
		if _current() and _collect(core().placed_people.live,false):
			_revision = core().items.inventory_revision()
		else: _expire()
	return result

func retry() -> Dictionary:
	if _busy or not pending(): return {"ok":false,"kind":"obsolete"}
	_busy = true
	var result := _deliver()
	_busy = false
	return result
