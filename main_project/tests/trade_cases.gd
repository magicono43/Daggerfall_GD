extends RefCounted
## Isolated mutations between reads represent other owners changing facts.
## Restore every input before returning to the street.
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
	var answer: Dictionary = t.reply(final.token,true)
	h.observations.accept_us = Time.get_ticks_usec()-tick
	h.check("only latest accepted once",true,answer.kind=="unavailable" and sent==[final.quote] and t.reply(final.token,true).kind=="obsolete")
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

static func sale(h, record: Dictionary) -> void:
	var c: RefCounted = h.core
	var t: RefCounted = c.world.trade
	var initial: Dictionary = t.review()
	h.check("eligible weapon sale",true,initial.ok and initial.quote.terms.form=="coin")
	if not h.result().ok: return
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
	r.value = original
	h.check("explicit zero",true,zero.ok and zero.quote.price.amount==0 and zero.quote.terms.form=="none")
	var current: Dictionary = t.review()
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
	var original: int = coin.quantity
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
			view.buttons["trade-yes"].pressed.emit()
			await h.frames(5)
			h.check("no charge on new terms",true,not view.feedback.is_empty() and coin.quantity==2999 and t._handoff.is_empty())
			if h.rendered:
				await h.capture(h.host,label+"-unavailable")
				visible(h,view,["notice/dismiss"])
			view.buttons["notice/dismiss"].pressed.emit()
			await h.frames(5)
			h.check("dismiss returns to same draft "+label,true,view.active() and view.feedback.is_empty() and view.trade_panel.is_empty() and t.preview().lines.size()==2 and view.buttons.has("exit"))
	goods.condition = condition
	goods.maximum_condition = maximum
	coin.quantity = original
	a.capacity._loads.clear()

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
