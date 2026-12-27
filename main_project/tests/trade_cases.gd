extends RefCounted
## Isolated mutations between reads represent other owners changing facts.
## Restore every input before returning to the street.
static func current(h) -> Dictionary:
	var c: RefCounted = h.core
	var items: Array = c.items.collections._records(h.shell.inventory_view.context.inventory)
	return {"carried":items,"practice":c.actors._actors[c.player_actor].record.progression.practice.mercantile}

static func purchase(h, stack: Dictionary, other: Dictionary) -> void:
	var c: RefCounted = h.core
	var a: RefCounted = c.items
	var t: RefCounted = c.world.trade
	var view: RefCounted = h.shell.inventory_view
	var market: RefCounted = c.factions.politics.market
	var region: String = c.placed_people.live.region
	var start: int = market.values[region]
	var sent := []
	t.receiver = func(offer): sent.append(offer)
	var first: Dictionary = t.review()
	if not first.ok:
		h.check("initial two-line offer",true,false)
		return
	var original: Dictionary = first.quote.duplicate(true)
	var load_row: Dictionary = a._possessions[a._id_key(other.id)]
	var previous_weight: Variant = load_row.get("weight_nanokg")
	var unit: int = a.capacity.unit_weight(load_row,{"quantum_nanokg":2500000}).value
	load_row.weight_nanokg = (unit+original.terms.capacity-original.terms.after)*2500000
	var fit: Dictionary = t.review()
	load_row.weight_nanokg += 2500000
	var over: Dictionary = t.reply(fit.token,true)
	if previous_weight==null: load_row.erase("weight_nanokg")
	else: load_row.weight_nanokg = previous_weight
	h.check("exact fit and one unit over",true,fit.ok and fit.quote.terms.capacity==fit.quote.terms.after and over.kind=="admission_rejected" and sent.is_empty())
	first = t.review()
	first.quote.price.amount = -1
	h.check("detached breakdown",original.price.amount,t.preview().price.amount)
	market.values[region] = 1050
	var up: Dictionary = t.reply(first.token,true)
	market.values[region] = 750
	var down: Dictionary = t.reply(up.token,true)
	market.values[region] = start
	h.check("successive price changes",true,up.changed and down.changed and up.quote.price.amount>original.price.amount and down.quote.price.amount<original.price.amount and sent.is_empty())
	h.check("opaque and stale replies",true,t.reply(RefCounted.new(),true).kind=="obsolete" and t.reply(first.token,true).kind=="obsolete" and t.reply(up.token,false).kind=="obsolete")
	var final: Dictionary = t.reply(down.token,true)
	var tick := Time.get_ticks_usec()
	var answer: Dictionary = t.reply(final.token,false)
	h.observations.accept_us = Time.get_ticks_usec()-tick
	h.check("decline latest revised offer",true,answer.kind=="back" and sent.is_empty() and t.reply(final.token,true).kind=="obsolete")
	t.receiver = Callable()
	var locked: Dictionary = a.stock.policy()
	var old_terms: Dictionary = t.review()
	a.stock._policy = locked.merged({"pricing":{"fee":1}},true)
	var added: Dictionary = t.reply(old_terms.token,true)
	a.stock._policy = locked
	var removed: Dictionary = t.reply(added.token,true)
	h.check("fee alone requires fresh confirmation",true,added.changed and removed.changed and added.quote.terms.fees==1 and removed.quote.terms.fees==0 and added.quote.price.amount==removed.quote.price.amount)
	var before: Dictionary = t.review()
	var capacity: Dictionary = c.actors._actors[c.player_actor].derived.formulas.capacity
	var kg: int = capacity.value
	capacity.value = 0
	var blocked: Dictionary = t.reply(before.token,true)
	capacity.value = kg
	h.check("overweight despite debit",true,blocked.kind=="admission_rejected" and t.quantity(stack.id)==2)
	var source: Dictionary = a._possessions[a._id_key(stack.id)]
	var count: int = source.quantity
	var rev: int = source.revision
	var stale: Dictionary = view._capture(stack,view.context)
	t.select(stale,5)
	var five: Dictionary = t.review()
	source.quantity = 3
	source.revision += 1
	var changed: Dictionary = t.reply(five.token,true)
	h.check("five of three",true,changed.kind=="invalid" and changed.quote.lines.size()==2 and changed.quote.lines[0].quantity==5 and changed.quote.lines[0].available==3 and not changed.quote.lines[0].eligible and changed.quote.lines[1].eligible)
	h.check("obsolete amount",false,t.select(stale,1).ok)
	h.check("explicit correction",true,t.select(view._capture(source,view.context),2).ok and t.quantity(other.id)==1 and t.reply(changed.token,true).kind=="obsolete")
	source.quantity = count
	source.revision = rev
	t.select(view._capture(stack,view.context),2)
	var money: Dictionary = a.collections._records(view.context.inventory).filter(func(r):return r.has("money"))[0]
	var coin: Dictionary = a._possessions[a._id_key(money.id)]
	var quoted: Dictionary = t.review()
	coin.quantity = 1
	a.capacity._loads.clear()
	var poor: Dictionary = t.reply(quoted.token,true)
	h.check("no automatic subset",true,poor.kind=="insufficient_funds" and poor.quote.lines.size()==2)
	var id := {"category":"item","number":"18446744073709551615"}
	var key: String = a._id_key(id)
	var collection: String = a._id_key(view.context.inventory)
	var auth: Dictionary = a.context(c.provider,view.context).value
	var paper: Dictionary = a.capacity.policy("merchant-letter","letter")
	var credit: Dictionary = a.money._instrument_record({"profile":"merchant-letter","context":view.context.context,"quantity":1,"face":200},auth,paper,"letter").record
	credit.id = id
	credit.custody.container = view.context.inventory
	a._possessions[key] = credit
	a.collections._members[collection][key] = true
	a.collections._ordered[collection].append(key)
	var issuer: String = credit.money.issuer
	credit.money.issuer = "foreign"
	h.check("no credit outside supported rate",true,t.review().kind=="unsupported_rate")
	credit.money.issuer = issuer
	var held: Dictionary = t._shop
	t._shop = held.merged({"exchange":{"forms":["coin"]}},true)
	h.check("credit excluded",true,t.review().kind=="insufficient_funds")
	t._shop = held.merged({"exchange":{"delivery":"wagon-missing"}},true)
	h.check("missing delivery stays blocked",true,t.review().kind=="wagon_unavailable")
	t._shop = held
	var paid: Dictionary = t.review()
	coin.quantity = money.quantity
	a.capacity._loads.clear()
	var switched: Dictionary = t.reply(paid.token,true)
	h.check("partial letter preserves face and changes to coins",true,paid.ok and paid.quote.terms.face_debits[0].id==id and paid.quote.terms.face_debits[0].remaining==200-paid.quote.price.amount and credit.money.remaining==200 and switched.changed and switched.quote.terms.face_debits.is_empty() and switched.quote.terms.coin_debit==paid.quote.price.amount)
	a.collections._ordered[collection].erase(key)
	a.collections._members[collection].erase(key)
	a._possessions.erase(key)
	a.capacity._loads.clear()
	t.reply(switched.token,false)
	var latest: Dictionary = t.review()
	t.select(view._capture(stack,view.context),2)
	h.check("edit revokes Yes",true,t.reply(latest.token,true).kind=="obsolete")
	h.check("same id, new quantity",true,t.preview().lines.size()==2)

# Spatial authority is controlled. All quantity, access, money and load
# calculations are the real ITEM implementation. No wagon ships in play.
class Wagon:
	extends RefCounted
	var access := true
	var now: int
	func collection_revision() -> int: return 1
	func collection_now() -> int: return now
	func collection_admit(_request: Dictionary) -> Dictionary: return {"ok":true}
	func item_capacity_context(request: Dictionary) -> Dictionary:
		var context := {}
		if request.binding.kind=="wagon":
			context = {"owned":true,"available":access,"valid_exit":true,"reach_mm":5000,"feet_mm":[0,0,0],
				"location_mm":[0,0,0],"anchor_mm":[0,0,0],"wagon":"cart","exit":"original",
				"context_id":"store","context":"exterior"}
		return {"ok":true,"revision":1,"modifiers":[],"wagon":context}

static func wagon(h, item: Dictionary, quote: Dictionary) -> void:
	var c: RefCounted = h.core
	var a: RefCounted = c.items
	var col: RefCounted = a.collections
	var view: RefCounted = h.shell.inventory_view
	var owner := Wagon.new()
	owner.now = c.world.collection_now()
	var storage := {"category":"container","number":"18446744073709551615"}
	var id := {"category":item.id.category,"number":"18446744073709551615"}
	var source := "wagon-owned"
	var req := {"session":view.context.session,"context":view.context.context,"request":"wagon-preview","action":"merchant"}
	var carried: Dictionary = a.context(c.provider,view.context).value
	var cart: Dictionary = carried.duplicate(true)
	cart.id = source
	cart.capacity.merge({"kind":"wagon","wagon":"cart","exit":"original"},true)
	a._contexts[owner.get_instance_id()] = {"owner":weakref(owner),"contexts":{carried.id:carried,source:cart}}
	var unit := item.duplicate(true)
	unit.id = id
	unit.custody = {"owner":cart.custody,"context":source,"container":storage}
	var key: String = col._key(storage)
	var unit_key: String = col._key(id)
	col._containers[key] = {"id":storage,"owner":cart.custody,"context":source,"revision":1,"name":"wagon"}
	col._members[key] = {unit_key:true}
	col._ordered[key] = [unit_key]
	a._possessions[unit_key] = unit
	var planner := preload("res://scripts/item/merchant_plan.gd")
	var line: Dictionary = quote.lines[0].merged({"id":id,"custody":unit.custody},true)
	var wallet: Dictionary = col._container(owner,req,view.context.inventory)
	var dest: Dictionary = col._container(owner,req,storage)
	var work := {"plan":{},"categories":[],"moves":[],"issued":[],"originals":{},"options":quote.terms.options.merged({"sale_source":source},true)}
	var paid := {}
	if dest.ok and wallet.ok and a._begin(req):
		paid = a._end(planner._plan(a,owner,req,wallet,dest,[line],quote.price,quote.terms.area,work))
	h.observations.cart = [dest.get("kind"),paid.get("kind"),paid.get("after"),quote.terms.after]
	h.check("wagon sale does not free carried weight",true,paid.get("ok",false) and paid.after>quote.terms.after and paid.loads[key].planned_load==0 and a.stock.cart_in_use(c.player_actor))
	owner.access = false
	h.check("loss of wagon access before admission",true,not col._container(owner,req,storage).ok and not a.capacity.validate(owner,req,work.plan,true).ok)
	a._contexts.erase(owner.get_instance_id())
	col._containers.erase(key)
	col._members.erase(key)
	col._ordered.erase(key)
	a._possessions.erase(unit_key)
	a.capacity._loads.clear()


static func sale(h, record: Dictionary) -> void:
	var c: RefCounted = h.core
	var t: RefCounted = c.world.trade
	var initial: Dictionary = t.review()
	var old_shop: Dictionary = t._shop
	t._shop = old_shop.merged({"exchange":{"payout":"split","split":50}})
	var split: Dictionary = t.review()
	h.check("split conserved",true,split.ok and split.quote.terms.form=="split" and split.quote.terms.amount+split.quote.terms.coin_count==initial.quote.price.amount)
	t._shop = old_shop.merged({"exchange":{"proceeds":"wagon-missing"}})
	h.check("no implicit wagon",true,t.review().kind=="wagon_unavailable")
	t._shop = old_shop
	initial = t.review()
	h.check("eligible weapon sale",true,initial.ok and initial.quote.terms.form=="coin")
	if not h.result().ok: return
	wagon(h,record,initial.quote)
	if not h.result().ok: return
	# Isolate payout intake from the weapon's own weight.
	var a: RefCounted = c.items
	var coin: Dictionary = current(h).carried.filter(func(row):return row.profile=="gold")[0]
	var purse: Dictionary = a._possessions[a._id_key(coin.id)]
	var count: int = purse.quantity
	var weapon: Dictionary = a._possessions[a._id_key(record.id)]
	var weight_before: int = weapon.weight_nanokg
	weapon.weight_nanokg = 0
	a.capacity._loads.clear()
	var projected: Dictionary = t.review().quote.terms
	purse.quantity += projected.capacity-projected.after
	a.capacity._loads.clear()
	var exact: Dictionary = t.review().quote.terms
	purse.quantity += 1
	a.capacity._loads.clear()
	var excess: Dictionary = t.review().quote.terms
	h.check("exact fit and one coin over",true,exact.after==exact.capacity and exact.form=="coin" and excess.form=="letter")
	purse.quantity = count
	weapon.weight_nanokg = weight_before
	a.capacity._loads.clear()
	initial = t.review()
	var derived: Dictionary = c.actors._actors[c.player_actor].derived
	var capacity: Dictionary = derived.formulas.capacity
	var kg: int = capacity.value
	capacity.value = 0
	var credit: Dictionary = t.reply(initial.token,true)
	capacity.value = kg
	var coins: Dictionary = t.reply(credit.token,true)
	h.check("same proceeds different form",true,credit.changed and credit.quote.terms.form=="letter" and credit.quote.terms.amount==initial.quote.price.amount and coins.changed and coins.quote.terms.form=="coin")
	capacity.value = 0
	var policy: Dictionary = c.items.capacity._cache["merchant-letter"].value
	var weight: int = policy.nanokg
	policy.nanokg = 2500000
	var rejected: Dictionary = t.reply(coins.token,true)
	policy.nanokg = weight
	capacity.value = kg
	h.check("neither payout",true,rejected.kind=="admission_rejected")
	var r: Dictionary = c.items._possessions[c.items._id_key(record.id)]
	var original: int = r.value
	r.value = 0
	var zero: Dictionary = t.review()
	t._shop = old_shop.merged({"exchange":{"practice_divisor":7}})
	var scaled: Dictionary = t.review()
	h.check("value award includes zero",true,zero.quote.practice.amount==1 and scaled.quote.practice.input.value==0 and scaled.quote.practice.amount==0)
	t._shop = old_shop
	r.value = original
	h.check("explicit zero",true,zero.ok and zero.quote.price.amount==0 and zero.quote.terms.form=="none")
	var current: Dictionary = t.review()
	r.state.quest = true
	h.check("quest-bound at acceptance",true,t.reply(current.token,true).kind=="invalid")
	r.state.quest = false
	current = t.review()
	r.state.equipped = true
	var invalid: Dictionary = t.reply(current.token,true)
	r.state.equipped = false
	h.check("equipped before Yes",true,invalid.kind=="invalid" and not invalid.quote.lines[0].eligible)
	t.reply(invalid.token,false)

static func combined(h,label: String) -> void:
	var a: RefCounted = h.core.items
	var t: RefCounted = h.core.world.trade
	var view: RefCounted = h.shell.inventory_view
	var row: Dictionary = a.collections._records(view.context.inventory).filter(func(r):return r.has("money"))[0]
	var coin: Dictionary = a._possessions[a._id_key(row.id)]
	# Rebuild from two different shelves using small goods. The expensive
	# transport pair above also exercises the insufficient funds panel.
	var light: Array = t.list_items(true).filter(func(item):return item.profile.begins_with("book-") or item.profile.begins_with("dfu-item-2"))
	light.sort_custom(func(x,y):return x.value<y.value)
	var sources := {}
	t.clear()
	for item: Dictionary in light:
		if sources.has(item.custody.context): continue
		if t.select(view._capture(item,view.context),1).ok: sources[item.custody.context] = item
		if sources.size()==2: break
	h.check("two light sources",2,sources.size())
	if not h.result().ok: return
	var goods: Dictionary = a._possessions[a._id_key(sources.values()[0].id)]
	var condition: int = goods.condition
	var maximum: int = goods.maximum_condition
	goods.condition = 1
	goods.maximum_condition = 2
	coin.quantity = 3000
	a.capacity._loads.clear()
	view.trade_review()
	await h.frames(5)
	h.observations["funded-"+label] = [view.trade_panel.get("kind"),view.trade_panel.get("quote",{}).get("terms",{})]
	h.check("funded combined "+label,true,view.trade_panel.get("ok",false))
	if h.result().ok:
		var old: RefCounted = view.trade_panel.token
		var terms: Dictionary = view.trade_panel.quote.terms
		h.check("condition applied once",true,view.trade_panel.quote.price.lines[0].adjusted==int(goods.value)/2)
		h.check("local fee and funds",true,terms.fees==2 and terms.total==terms.price+2 and terms.available==3000)
		coin.quantity -= 1
		a.capacity._loads.clear()
		view.buttons["trade-yes"].pressed.emit()
		await h.frames(5)
		h.check("fresh localized review",true,view.trade_panel.get("changed",false) and view.buttons["trade-no"].has_focus() and t.reply(old,true).kind=="obsolete" and view.trade_panel.quote.terms.available==2999)
		if h.result().ok:
			if h.rendered:
				await h.capture(h.host,label+"-reconfirm")
				visible(h,view,["trade-yes","trade-no","trade-details","trade-remove","trade-next"])
			var final: Dictionary = view.trade_panel.quote
			var captured := []
			t.receiver = func(event): captured.append(event)
			view.buttons["trade-yes"].pressed.emit()
			await h.frames(5)
			h.check("combined debit "+label,true,captured.size()==1 and captured[0].payment==final.terms and a.inspect(view.context.session,row.id).record.quantity==2999-final.terms.total and t._handoff.is_empty())
			if h.rendered: await h.capture(h.host,label+"-settled")
			h.check("returns to empty draft "+label,true,view.active() and view.feedback.is_empty() and view.trade_panel.is_empty() and t.preview().is_empty() and view.buttons.has("exit"))
	if not h.result().ok: return
	# Restore the controlled wear input on its new owner after checking the price.
	var owned: Dictionary = a._possessions[a._id_key(goods.id)]
	owned.condition = condition
	owned.maximum_condition = maximum
	a.capacity._loads.clear()

static func recovery(h, stack: Dictionary) -> void:
	var c: RefCounted = h.core
	var a: RefCounted = c.items
	var t: RefCounted = c.world.trade
	var view: RefCounted = h.shell.inventory_view
	var row: Dictionary = a.inspect(view.context.session,stack.id).record
	var market: RefCounted = c.factions.politics.market
	var region: String = c.placed_people.live.region
	var start: int = market.values[region]
	var before := current(h)
	t.select(view._capture(row,view.context),1)
	var q: Dictionary = t.review()
	var counts: Dictionary = a._allocator.projection()
	t.interrupt = func(step):
		if step=="guard": market.values[region] = start+200
		return false
	var stale: Dictionary = t.reply(q.token,true)
	market.values[region] = start
	h.check("last guard market change",true,stale.get("changed",false) and stale.quote.price.region!=start and counts==a._allocator.projection() and before==current(h))
	if not h.result().ok: return
	var seen := []
	var stops := ["item","received","publish","credit","ack"]
	t.interrupt = func(step):
		if stops.is_empty() or step!=stops.front(): return false
		stops.pop_front()
		return true
	t.receiver = func(event):
		seen.append(event.serial)
		h.check("observer cannot acknowledge practice",false,c.actors.trade_practice(t,t._pending.request,true).ok)
		h.check("settled before listener",true,a.inspect(view.context.session,event.transfers[0].id).record.custody.container==view.context.inventory and not c.retry_trade(view.context.session).ok)
		event.payment.total = 100000
		return false
	view.trade_review()
	var token: RefCounted = view.trade_panel.token
	var art: RefCounted = h.host.controller.providers.inventory_art
	var cues: int = art.pickup_submissions
	var times := []
	var tick := Time.get_ticks_usec()
	view.trade_reply(token,true)
	times.append(Time.get_ticks_usec()-tick)
	var carried: Array = current(h).carried
	for phase in ["item","received","publish","credit","ack"]:
		if h.rendered: h.check("no premature cue "+phase,cues,art.pickup_submissions)
		h.check("pending "+phase,true,t.pending() and a.stock._posted.is_empty()==(phase!="item") and t.reply(token,true).kind=="obsolete" and not t.review().ok and not view.feedback.is_empty() and current(h).carried==carried and not c.world.capture_records(c.provider,view.context.session).ok and c.request({"mode":"return"}).kind=="busy")
		if not h.result().ok: return
		tick = Time.get_ticks_usec()
		view.dismiss_feedback()
		times.append(Time.get_ticks_usec()-tick)
	if h.rendered: h.check("once after recovery",true,art.pickup_submissions==cues+1 and art.last_pickup_target=="inventory.trade.gold")
	h.observations.recovery_us = times
	t.interrupt = Callable()
	t.receiver = Callable()
	h.check("all acknowledgements released",true,seen.size()==1 and stops.is_empty() and not t.pending() and a.stock.exchange.is_empty() and a.stock._posted.is_empty() and c.actors._trade_pending.is_empty() and not c.retry_trade(view.context.session).ok and view.feedback.is_empty() and current(h).practice==before.practice+1 and current(h).carried==carried and a.inspect(view.context.session,row.id).record.quantity==row.quantity-1)
	await h.frames(4)

static func spend(h, reader: bool) -> void:
	var c: RefCounted = h.core
	var a: RefCounted = c.items
	var t: RefCounted = c.world.trade
	var view: RefCounted = h.shell.inventory_view
	var before := current(h)
	var notes: Array = before.carried.filter(func(r):return r.profile=="merchant-letter")
	h.check("earned physical credit",1,notes.size())
	if not h.result().ok: return
	var letter: Dictionary = notes[0]
	var rows: Array = t.list_items(true)
	var selected := []
	t.clear()
	var q := {}
	if not reader:
		var oil: Dictionary = rows.filter(func(r):return r.profile=="dfu-item-252")[0]
		t.select(view._capture(oil,view.context),7)
		q = t.review()
	else:
		rows.sort_custom(func(x,y):return x.value>y.value)
		for r in rows:
			if not t.select(view._capture(r,view.context),1).ok: continue
			q = t.review()
			if not q.ok:
				t.remove_line(r.id,t._draft)
				continue
			selected.append(r.profile)
			if q.quote.terms.coin_debit>0 and not q.quote.terms.face_debits.is_empty(): break
	h.observations.credit_terms = [selected,q.get("kind"),q.get("quote",{}).get("terms",{})]
	h.check("partial then mixed tender",true,q.ok and q.quote.terms.face_debits.size()==1 and q.quote.terms.face_debits[0].id==letter.id and (q.quote.terms.coin_debit>0)==reader)
	if not h.result().ok: return
	var paid: Dictionary = t.reply(q.token,true)
	var remainder: Dictionary = a.inspect(view.context.session,letter.id)
	h.check("physical face conserved",true,paid.ok and remainder.ok!=reader and (reader or remainder.record.money.remaining==letter.money.remaining-q.quote.terms.total) and current(h).practice==before.practice+1)
	view.refresh()
	await h.frames(4)

static func inspect_letter(h) -> void:
	var view: RefCounted = h.shell.inventory_view
	var rows: Array = current(h).carried.filter(func(r):return r.profile=="merchant-letter")
	h.check("one real letter",1,rows.size())
	if not h.result().ok: return
	var r: Dictionary = rows[0]
	var art: RefCounted = h.host.controller.providers.inventory_art
	var info := preload("res://scripts/ui/inventory_info.gd").describe(view,r)
	h.check("issuer face icon",true,view._name(r)=="Letter of Credit" and info.contains(str(r.money.remaining)) and info.contains(r.money.issuer) and (not h.rendered or art.item_icon(r).ok))

static func seller(h,label: String) -> void:
	var c: RefCounted = h.core
	var t: RefCounted = c.world.trade
	var v: RefCounted = h.shell.inventory_view
	var before := current(h)
	if label=="stock-grab":
		var sources := {}
		for r in t.list_items(true):
			if r.profile!="dfu-item-253" or sources.has(r.custody.context): continue
			sources[r.custody.context] = r
			v.activate(v._capture(r,v.context),1)
			if sources.size()==2: break
		v.trade_review()
		await h.frames(4)
		var buy: Dictionary = v.trade_panel
		h.check("affordable combined review",true,sources.size()==2 and buy.ok and buy.quote.practice.source=="exchange.zip" and buy.quote.practice.input.fees==2 and buy.quote.practice.input.value==7 and buy.quote.terms.fees==2 and buy.quote.price.amount==7 and t.phrase("review","")=="Do we have a bargain?")
		if not h.result().ok: return
		v.buttons["trade-yes"].pressed.emit()
		await h.frames(5)
		h.check("combined shared depletion",true,current(h).practice==before.practice+2 and sources.values().all(func(r):return c.items.inspect(v.context.session,r.id).record.custody.container==v.context.inventory) and t.list_items(false).size()>=2)
		if not h.result().ok: return
	var choices: Array = t.list_items(false).filter(func(r):return r.profile=="dfu-item-253")
	h.check("seller's goods",true,not choices.is_empty())
	if not h.result().ok: return
	var chosen: Dictionary = choices[0]
	v.activate(v._capture(chosen,v.context),1)
	v.trade_review()
	await h.frames(5)
	var q: Dictionary = v.trade_panel
	h.check("bound disposition",true,q.ok and q.quote.lines[0].disposition.policy.fixture=="record-00652" and q.quote.terms.form=="coin")
	if not h.result().ok: return
	if label=="stock-grab":
		v.trade_toggle()
		await h.frames(5)
		v.buttons["trade-payout"].pressed.emit()
		await h.frames(4)
		h.check("credit election",true,v.trade_panel.ok and v.trade_panel.quote.terms.form=="letter" and t.reply(q.token,true).kind=="obsolete")
		if not h.result().ok: return
	var seen := []
	t.receiver = func(e): seen.append(e)
	t.interrupt = func(step): return step=="credit"
	v.buttons["trade-yes"].pressed.emit()
	await h.frames(4)
	t.interrupt = Callable()
	h.check("installed recovery",true,seen.size()==1 and t.pending())
	if not h.result().ok: return
	v.dismiss_feedback()
	await h.frames(5)
	if label=="stock-grab":
		h.check("localized credit",true,v.feedback=="A note for your goods.")
		if h.rendered: await h.capture(h.host,"seller-credit")
		v.dismiss_feedback()
		await h.frames(4)
	var sold: Dictionary = c.items.inspect(v.context.session,chosen.id).record
	h.check("seller-only shared listing",true,seen.size()==1 and sold.custody.container==q.quote.lines[0].disposition.inventory and t.list_items(true).count(sold)==1 and not t.list_items(false).has(chosen) and not t.pending())
	var row: Dictionary = c.world.fixtures.records[sold.custody.context]
	h.check("another seller refused",true,c.items.stock.resale(sold,row.merged({"character":"foreign"},true),t.day())=="invalid")

static func visible(h,view,keys: Array) -> void:
	for key in keys:
		var b: Button = view.buttons[key]
		var rect := b.get_global_rect()
		h.observations["bounds-"+key] = str(rect)
		h.check("visible review action "+key,true,b.is_visible_in_tree() and rect.has_area() and b.get_viewport_rect().encloses(rect) and not b.disabled)

static func growth(h) -> void:
	var t: RefCounted = h.core.world.trade
	var view: RefCounted = h.shell.inventory_view
	var rows: Array = t.list_items(true)
	var times := {}
	for i in mini(rows.size(),26):
		if not t.select(view._capture(rows[i],view.context),1).ok: break
		if i+1 not in [1,8,26]: continue
		var edits := 0
		var rebuilds := 0
		var match_all := true
		for repeat in 6:
			var target: Dictionary = view._capture(rows[0],view.context)
			var tick := Time.get_ticks_usec()
			t.select(target,1)
			edits += Time.get_ticks_usec()-tick
			tick = Time.get_ticks_usec()
			var full: Dictionary = t._calculate(false)
			rebuilds += Time.get_ticks_usec()-tick
			match_all = match_all and full==t.preview()
		times[str(i+1)] = [edits/6,rebuilds/6]
		h.check("incremental preview equals rebuild "+str(i+1),true,match_all and t.preview().lines.size()==i+1)
	h.observations.lines_us = times
	view.trade_review()
	await h.frames(5)
	var scroll: ScrollContainer = view._pane_nodes["review-scroll"]
	h.key(KEY_PAGEDOWN,true)
	h.key(KEY_PAGEDOWN,false)
	await h.frames(4)
	h.check("scroll and retain actions",true,times.size()==3 and scroll.scroll_vertical>0 and view.buttons["trade-no"].has_focus())
	view.trade_reply(view.trade_panel.token,false)
	view.trade_clear()
	await h.frames(4)

	# Controlled high-load actor and purse, same published shop and RULE.
	var a: RefCounted = h.core.items
	var capacity: Dictionary = h.core.actors._actors[h.core.player_actor].derived.formulas.capacity
	var kg: int = capacity.value
	var coin: Dictionary = current(h).carried.filter(func(r):return r.profile=="gold")[0]
	a._possessions[a._id_key(coin.id)].quantity = 50000
	a.capacity._loads.clear()
	capacity.value = 10000
	var samples := {}
	for size in [1,8,26]:
		var candidates: Array = t.list_items(true).filter(func(r):return r.profile not in ["dfu-item-093","dfu-item-094"])
		if candidates.size()<size:
			h.check("expanded supply",true,false)
			return
		for i in size:
			if not t.select(view._capture(candidates[i],view.context),1).ok:
				h.check("growth selection",true,false)
				return
		var started := Time.get_ticks_usec()
		var offer: Dictionary = t.review()
		var reviewed := Time.get_ticks_usec()
		var posted: Dictionary = t.reply(offer.token,true) if offer.ok else offer
		samples[str(size)] = [reviewed-started,Time.get_ticks_usec()-reviewed,offer.kind,posted.kind,t.list_items(true).size()]
		h.observations.settlement_us = samples
		h.check("commit and release "+str(size),true,posted.ok and posted.event.transfers.size()==size and not t.pending() and t._basket.is_empty() and a.stock._posted.is_empty())
		if not h.result().ok: return
	# A zero price is an explicit policy, including the minimum.
	var held: Dictionary = a.stock._policy
	a.stock._policy = held.merged({"pricing":{"buy_min":0,"buy_personality":0,"buy_skill":0}},true)
	var free: Dictionary = t.list_items(true).filter(func(r):return r.profile not in ["dfu-item-093","dfu-item-094"])[0]
	var before := current(h)
	t.select(view._capture(free,view.context),1)
	var gift: Dictionary = t.review()
	var accepted: Dictionary = t.reply(gift.token,true) if gift.ok else gift
	a.stock._policy = held
	h.check("free purchase without practice or tender",true,accepted.ok and accepted.event.payment.total==0 and accepted.event.payment.payments.is_empty() and accepted.event.payment.face_debits.is_empty() and accepted.event.transfers.size()==1 and current(h).practice==before.practice)
	capacity.value = kg
	view.refresh()
	await h.frames(4)
