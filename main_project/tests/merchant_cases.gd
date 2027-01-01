extends "res://tests/placed_cases.gd"
## DEV-014. The fixture arranges position and clock. Open with the real
## activation and use the same buttons and quantity modal as the player.
const Stock = preload("res://scripts/item/merchant_stock.gd")

var stale_reply: RefCounted

static func install_shop(h) -> bool:
	var mods: RefCounted = h.host.controller.mods
	var variation := FileAccess.get_file_as_string(h.sandbox.path_join("commerce")).strip_edges()
	if variation in ["empty","many","potion"]:
		var edit := {"pairs":[],"guaranteed":[]}
		if variation=="potion": edit.guaranteed = ["potion-4975678"]
		if variation=="many":
			edit.guaranteed = ["dfu-item-094","dfu-item-093"]
			for i in 8: edit.pairs.append_array([[3,20],[7,10]])
		var patch := Mods.envelope("item.loot","catalog","patch",[{"id":"shop-9","value":edit}])
		if not Mods._put(mods.root.path_join("Overrides/shelves.json"),patch): return false
		mods.rescan()
		return true
	var author := preload("res://tests/mod_cases.gd").new()
	var root: String = mods.root.path_join("Mods/MerchantExchange")
	for file in ["mod.json","store.json","sources.json","market.json","words.csv"]:
		author.write(root.path_join(file),FileAccess.get_file_as_string("res://tests/fixtures/MerchantExchange/"+file))
	if variation=="seller":
		author.write(root.path_join("z-seller.json"),FileAccess.get_file_as_string("res://tests/fixtures/MerchantExchange/z-seller.json"))
		var addon: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("mod.json")))
		addon.content.append("z-seller.json")
		if not Mods._put(root.path_join("mod.json"),addon): return false
	if variation=="invalid":
		var source: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("sources.json")))
		var bindings: Dictionary = source.entries[0].value.types
		bindings["2"] = "missing-shop"
		var error := Mods.envelope("item.loot","catalog","patch",[
			{"id":"exchange-store","value":{"guaranteed":["missing-profile"]}},
			{"id":"stock-sources","value":{"types":bindings}}])
		if not Mods._put(root.path_join("z-missing.json"),error): return false
		var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("mod.json")))
		manifest.content.append("z-missing.json")
		if not Mods._put(root.path_join("mod.json"),manifest): return false
	var zip := author.manifest("exchange.zip")
	zip.dependencies = [{"id":"exchange.shop"}]
	zip.capabilities = ["data.loot-v1","data.dungeon-crossing-v1"]
	zip.content = ["store.json","hours.json","prices.json"]
	var profile := Mods.envelope("item.loot","catalog","patch",[{"id":"exchange-store","value":{"days":4,"pairs":[[9,100],[7,70]]}}])
	var hours := Mods.envelope(Mods.DOMAIN,"packs/ph","patch",[{"id":"entrance","value":{"building_rules":{"types":{"11":{"open":8}}}}}])
	var prices := Mods.envelope("item.loot","catalog","patch",[{"id":"stock-sources","value":{"pricing":{"buy_min":8,"fee":1}}}])
	author.archive(mods.root.path_join("Mods/Exchange.zip"),{"prices.json":JSON.stringify(prices),"mod.json":JSON.stringify(zip),"store.json":JSON.stringify(profile),"hours.json":JSON.stringify(hours)})
	var loose := Mods.envelope("item.loot","catalog","patch",[{"id":"exchange-store","value":{"days":2}},{"id":"stock-sources","value":{"pricing":{"buy_min":7,"sell_min":3,"fee":2,"condition":"durable-ratio"}}}])
	if not Mods._put(mods.root.path_join("Overrides/exchange.json"),loose): return false
	if variation=="seller":
		var note := Mods.envelope("item.capacity-tender","profiles","patch",[{"id":"merchant-letter","value":{"nanokg":2500000}}])
		if not Mods._put(mods.root.path_join("Overrides/paper.json"),note): return false
	var ui := Mods.envelope("item.equipment","profiles","patch",[{"id":"stock-view","value":{"accent":"eed284"}}])
	if not Mods._put(mods.root.path_join("Overrides/exchange-ui.json"),ui): return false
	if not Mods._enable(mods,"exchange.shop") or not Mods._enable(mods,"exchange.zip"): return false
	var registry: RefCounted = h.host.controller.providers.formulas
	var unit := "trade.buy-unit"
	var first := {"hook":unit,"contract":unit+"-v1","callback":registry._hooks[unit]}
	if not registry.stage("exchange.shop","1.0.0",[first]).ok: return false
	var wrong := first.merged({"contract":"trade.sell-unit-v1"},true)
	if not registry.stage("exchange.zip","1.0.0",[wrong]).ok: return false
	var rejected: Dictionary = registry.prepare(mods)
	h.check("incompatible stage rejects all",true,not rejected.ok and rejected.winners.is_empty() and rejected.issues.any(func(i):return i.kind=="signature" and i.provider=="exchange.zip"))
	var entries := [first.duplicate()]
	if variation=="seller":
		entries.append({"hook":"trade.practice","contract":"trade.practice-v1","callback":registry._hooks["trade.practice"]})
	if variation=="fault": entries[0].callback = h.rejected_trade_unit
	for hook in ["trade.buy-basket","trade.rise-score"]:
		entries.append({"hook":hook,"contract":hook+"-v1","callback":registry._hooks[hook]})
	if not registry.replace_stage("exchange.zip","1.0.0",entries).ok: return false
	var repaired: Dictionary = registry.prepare(mods)
	h.check("ordered trade providers",true,repaired.ok and repaired.winners[unit]=="exchange.zip" and repaired.winners["trade.sell-unit"]=="@builtin" and repaired.provenance.size()==4+int(variation=="seller"))
	registry.discard_candidate()
	return h.result().ok

static func retry(h) -> bool:
	var controller: RefCounted = h.host.controller
	var registry: RefCounted = controller.providers.definitions
	var failed: Dictionary = controller.prepared_content
	h.observations.failure = failed.get("issues",[])
	h.check("bad author held privately",true,not failed.ok and registry.content_ticket()<0 and not registry.check_commit(failed.ticket,controller.mods).ok)
	if not h.result().ok: return false
	h.check("unresolved source attributed to its editor",true,failed.issues.any(func(i):return i.reason.contains("Missing merchant profile missing-shop") and i.get("provider",{}).get("file")=="z-missing.json" and i.omittable))
	h.check("attributed before later patch",true,failed.issues.any(func(i):return i.reason.contains("Missing merchant goods") and i.get("provider",{}).get("file")=="z-missing.json" and i.omittable))
	if not h.result().ok: return false
	var root: String = controller.mods.root.path_join("Mods/MerchantExchange")
	var repair := Mods.envelope("item.loot","catalog","patch",[{"id":"exchange-store","value":{"guaranteed":["dfu-item-094","dfu-item-093"]}}])
	if not Mods._put(root.path_join("z-missing.json"),repair): return false
	controller.mods.rescan()
	controller.check_content()
	h.check("fresh candidate",true,controller.prepared_content.ok and controller.prepared_content.ticket!=failed.ticket)
	return h.result().ok

static func vectors(h) -> void:
	var registry: RefCounted = h.host.controller.providers.definitions
	var check := preload("res://scripts/data/merchant_policy.gd")
	var store: Dictionary = registry.query("item.loot","catalog","exchange-store").record
	var source: Dictionary = registry.query("item.loot","catalog","stock-sources").record.value
	h.check("independent contributors",true,store.fields.days.provider=="@loose" and store.fields.guaranteed.provider=="exchange.shop" and store.fields.pairs.provider=="exchange.zip")
	h.check("changed hall hours",8,registry.query(Mods.DOMAIN,"packs/ph","entrance").record.value.building_rules.types["11"].open)
	for edit in [{"pairs":[[9]]},{"accept":[9]},{"sold":{"mode":"buyback"}},{"days":0},{"accept":[1,1]}]:
		h.check("reject invalid policy "+str(edit),true,check.reason("exchange-store",store.value.merged(edit,true))!="")
	for edit in [{"pricing":{"quality_scale":0}},{"pricing":{"sell_min":-1}},{"pricing":{"rounding":"unknown"}},{"oil":[6,1]},{"types":{}},{"filled":101},{"bands":[[]]}]:
		h.check("reject invalid sources "+str(edit),true,check.reason("stock-sources",source.merged(edit,true))!="")
	for edit in [{"funding":"bank"},{"forms":[]},{"delivery":"wagon"},{"payout":"manual","split":20},{"payout":"split"},{"practice_divisor":-1}]:
		h.check("reject exchange "+str(edit),true,check.reason("exchange-store",store.value.merged({"exchange":edit},true))!="")
	var tender := preload("res://scripts/data/item_capacity_tender.gd").new()
	var rates: Dictionary = registry.query("item.capacity-tender","profiles","merchant-rates").record.value
	var bad_paper: Dictionary = registry.query("item.capacity-tender","profiles","merchant-letter").record.value
	bad_paper.nanokg = -1
	rates.regions[rates.regions.keys()[0]] = [1,0]
	h.check("reject rate and weight",true,tender.validate_record("merchant-rates",rates)!="" and tender.validate_record("merchant-letter",bad_paper)!="")
	var empty: Dictionary = registry.query("item.loot","catalog","shop-7").record.value
	h.check("furniture buyer, empty shelf",true,empty.accept.any(func(n):return int(n)==8) and empty.pairs.is_empty() and empty.guaranteed.is_empty())

func snapshot(h) -> Dictionary:
	var rows: Dictionary = h.core.world.fixtures.records
	var goods := {}
	for id in rows: goods[id] = h.core.items.collections._records(rows[id].container)
	return {"rows":rows.duplicate(true),"goods":goods}

# Controlled custody arrangement only. Keep the real collection admission,
# capacity, identity and final guards, with no production test interface.
func change(h, id: String, action: String) -> bool:
	var a: RefCounted = h.core.items
	var w: RefCounted = h.core.world
	var row: Dictionary = w.fixtures.records[id]
	var plan := {}
	for r: Dictionary in a.collections._records(row.container):
		var key: String = a._id_key(r.id)
		if action=="prior-year":
			r.revision += 1
			r.state.provenance["stock-day"] = str(int(row.generation.day)/360*360-1)
			plan[key] = r
		elif action=="deplete":
			plan[key] = {}
		elif action=="trap" and r.kind=="soul-container":
			plan[key] = {}
			break
		elif action=="partial" and r.quantity>1:
			r.revision += 1
			r.quantity -= 1
			plan[key] = r
			break
		elif action=="resale" and r.profile=="dfu-item-094":
			r.revision += 1
			r.state.provenance = {"merchant-sold":id,"sold-day":str(row.generation.day),"sold-by":row.character}
			plan[key] = r
			break
	var req := {"session":w._scope,"context":id,"request":"arrange-"+action,"action":"restock"}
	if plan.is_empty() or not a._begin(req): return false
	a.stock.publishing = req
	var result: Dictionary = a.collections._commit(w,req,plan,[],"restock")
	a.stock.publishing = {}
	if result.ok and action=="prior-year": row.generation.day = int(row.generation.day)/360*360-1
	return a._end(result).ok

func staffing(h, modified: bool) -> bool:
	var c: RefCounted = h.core
	var npc: RefCounted = c.placed_people
	var clerk: Dictionary = npc.live.rows[CLERK]
	var occupied: bool = npc._consumer!=null
	if not occupied and not _bind(h): return false
	var owner: Object = npc._consumer.get_ref()
	var before := snapshot(h)
	h.check("clerk restriction",true,npc.restrict_actor(owner,clerk.actor,"hidden",true))
	var away: Vector3 = h.shell.view_camera.global_position*2-clerk.point-Vector3.UP
	h.aim(away)
	await h.frames(24)
	if not h.result().ok: return false
	await _aim_fixture(h,"record-00652")
	var result := await _click(h,KEY_2)
	h.observations.staffing = [clerk.active,clerk.flags,result,c.world.trade.active(),before==snapshot(h)]
	h.check("independent shelf staffing",true,not clerk.active and result.ok!=modified and c.world.trade.active()!=modified and before==snapshot(h))
	if c.world.trade.active(): await use._press(h,KEY_ESCAPE)
	h.check("staff returns",true,npc.restrict_actor(owner,clerk.actor,"hidden",false))
	h.aim(away)
	await h.frames(24)
	if not occupied: npc._consumer = null
	h.check("no replacement inventory",true,clerk.active and before==snapshot(h))
	if modified:
		await _aim_fixture(h,"record-00652")
		await _click(h,KEY_2)
		var trade: RefCounted = c.world.trade
		var view: RefCounted = h.shell.inventory_view
		var item: Dictionary = trade.list_items(true)[0]
		trade.select(view._capture(item,view.context),1)
		var old: Dictionary = trade.review()
		clerk.revision += 1
		var denied: Dictionary = trade.reply(old.token,true) if old.ok else trade.review()
		clerk.revision -= 1
		await h.frames(4)
		h.check("staff changed at same prices",true,denied.kind=="route" and not trade.active() and not view.active() and before==snapshot(h))
	return h.result().ok

func access_limits(h, target: Dictionary) -> bool:
	var c: RefCounted = h.core
	var w: RefCounted = c.world
	var move: RefCounted = c.interactions
	var clock: RefCounted = c.calendar
	var now: int = clock.query().timestamp
	var year: int = now/(360*Stock.DAY)
	var day: int = now/Stock.DAY
	var before := snapshot(h)
	var draws: Dictionary = c.randomness.snapshot().sources.loot
	var v: Dictionary = move.policy().record.value
	# DEV-014 synchronous time samples. No clock advancement or simulated
	# frames while the fixture projects a different authorization instant.
	for sample in [[day,5,false],[day,6,true],[day,22,true],[day,23,false],[year*360+199,12,false]]:
		clock._timestamp = int(sample[0])*Stock.DAY+int(sample[1])*3600000
		h.check("hour and holiday "+str(sample),sample[2],move._access(target).ok)
		if not sample[2]: h.check("blocked without offer",true,move._fixture(target,"grab",v).kind=="blocked" and not w.trade.active())
	clock._timestamp = now
	var permitted: bool = w._state.access.permitted
	w._state.access.permitted = false
	h.check("forced entry denies shopping",true,move._fixture(target,"grab",v).kind=="blocked" and not w.trade.active())
	w._state.access.permitted = permitted
	h.check("denial leaves all stock alone",true,draws==c.randomness.snapshot().sources.loot and before==snapshot(h))
	return h.result().ok

func cycle(h, target: Dictionary, modified: bool) -> bool:
	var c: RefCounted = h.core
	var w: RefCounted = c.world
	var stock: RefCounted = c.items.stock
	var id: String = w.fixtures.custody(target.id)
	var row: Dictionary = w.fixtures.records[id]
	var before := snapshot(h)
	var profile: Dictionary = c.items.loot.definition(stock.policy().types["9"],"merchant").record.value
	var trade: RefCounted = w.trade
	var view: RefCounted = h.shell.inventory_view
	var rows: Array = trade.list_items(true)
	var intent := {}
	if not rows.is_empty():
		var selected: Dictionary = rows.filter(func(r):return r.state.provenance.has("merchant-sold"))[0] if modified else rows[0]
		intent = view.activate(view._capture(selected,view.context),1).get("intent",{})
		h.check("valid before midnight",true,trade.revalidate(intent))
		if modified: h.check("shared buyback",true,intent.get("direction")=="buyback")
	if not h.result().ok: return false
	# Stock UI suspends TIME. Remove just its window gate synchronously
	# to model a non-pausing presentation while ECON still holds the intent.
	h.check("suspend presentation",true,h.shell.windows.close(view.layer).kind=="applied" and trade.revalidate(intent))
	var previous: Dictionary = c.factions.politics.market.capture()
	var rolls: int = c.randomness.snapshot().sources.economy.logical_count
	if not h.result().ok: return false
	if not _advance(h,86400000,"merchant-midnight"):
		var market: RefCounted = c.factions.politics.market
		h.observations.market_failure = [market.pending.get("request"),market.pending.get("phase"),c._plain_data(market.pending.get("request")),c.formulas.active().last_failure]
		return false
	var published: Dictionary = c.factions.politics.market.capture()
	var due: bool = not modified or int(published.day)%2==0
	h.check("restored day and exact next draws",true,published.day==previous.day+1 and c.randomness.snapshot().sources.economy.logical_count-rolls==(44 if due else 0))
	if modified: h.check("installed cadence and factors",true,published.values.values().all(func(v):return v==(884 if due else 850)))
	h.check("no retargeting",true,not trade.revalidate(intent) and not trade.active() and snapshot(h)==before)
	# The controlled presentation detached its own layer above.
	view.trading = false
	view.layer = ""
	h.shell.schedule_render()
	await h.frames(4)
	if not h.result().ok: return false
	if modified:
		await _aim_fixture(h,target.fixture.record)
		await _click(h,KEY_2)
		h.check("not due after one day",true,trade.active() and snapshot(h)==before)
		await use._press(h,KEY_ESCAPE)
		if not h.result().ok: return false
	if not _advance(h,2*86400000,"merchant-skipped"): return false
	if not modified:
		# Place the last successful collection just before New Year. The
		# actual clock, day calculation, retrieval and refresh stay live.
		h.check("previous year custody",true,change(h,id,"prior-year") and row.generation.day/360<trade.day()/360)
		if not h.result().ok: return false
		before = snapshot(h)
	var fresh := await _aim_fixture(h,target.fixture.record)
	var facts: Dictionary = c.interactions._access(fresh).facts
	var calls := [0]
	var interrupted := func():
		calls[0] += 1
		return calls[0]==1 and w.fixtures.current(fresh,facts)
	var interrupted_start := Time.get_ticks_usec()
	h.check("failed final fence",false,stock.refresh(w.fixtures,id,row,trade.day(),profile,interrupted))
	h.observations.interrupted_us = Time.get_ticks_usec()-interrupted_start
	h.check("old stock intact",true,snapshot(h)==before and stock.pending.has(id) and not stock.pending[id].units.is_empty())
	if not h.result().ok: return false
	var draws: Dictionary = c.randomness.snapshot().sources.loot
	var start := Time.get_ticks_usec()
	await _click(h,KEY_2)
	h.observations.retry_us = Time.get_ticks_usec()-start
	h.check("exact recovery with no draws",true,trade.active() and stock.pending.is_empty() and c.randomness.snapshot().sources.loot==draws and row.generation.day==trade.day())
	var next := snapshot(h)
	h.check("only due source changed",true,next.goods[id]!=before.goods[id] and before.goods.keys().all(func(k):return k==id or next.goods[k]==before.goods[k]))
	h.check("expired sale gone",true,not next.goods[id].any(func(r):return r.state.provenance.has("merchant-sold")))
	if not h.result().ok: return false
	await use._press(h,KEY_ESCAPE)
	await _click(h,KEY_2)
	h.check("duplicate access",true,trade.active() and snapshot(h)==next)
	await use._press(h,KEY_ESCAPE)
	return h.result().ok

# Project the closing instant and a lost line of contact synchronously.
# Restore each input before the next frame, keeping actual gameplay time
# and MOVE's standing pose unchanged.
func stale_shelf(h) -> bool:
	var c: RefCounted = h.core
	var trade: RefCounted = c.world.trade
	var view: RefCounted = h.shell.inventory_view
	var before := snapshot(h)
	var draws: Dictionary = c.randomness.snapshot().sources.loot
	for cause in ["closing","reach"]:
		await _aim_fixture(h,"record-00653")
		await _click(h,KEY_2)
		var rows: Array = trade.list_items(true)
		h.check("fresh audience before "+cause,true,trade.active() and not rows.is_empty())
		if not h.result().ok: return false
		var intent: Dictionary = view.activate(view._capture(rows[0],view.context),1).get("intent",{})
		h.check("current before "+cause,true,trade.revalidate(intent))
		if not h.result().ok: return false
		var now: int = c.calendar.query().timestamp
		var eye: Vector3 = h.shell.view_camera.global_position
		if cause=="closing": c.calendar._timestamp = now/Stock.DAY*Stock.DAY+23*3600000
		else: h.shell.view_camera.global_position = eye+Vector3.UP*10.0
		var expired: bool = not trade.revalidate(intent)
		c.calendar._timestamp = now
		h.shell.view_camera.global_position = eye
		await h.frames(4)
		h.check("stale after "+cause,true,expired and not trade.active() and not view.active() and not trade.revalidate(intent))
		h.check("no theft or refill at "+cause,true,c.interactions.pending.is_empty() and snapshot(h)==before and c.randomness.snapshot().sources.loot==draws and c.gates.gameplay_input())
		if not h.result().ok: return false
	return true

func purchase_potion(h) -> void:
	var c: RefCounted = h.core
	var view: RefCounted = h.shell.inventory_view
	var rows: Array = c.world.trade.list_items(true).filter(func(r): return r.profile=="potion-4975678")
	h.check("one guaranteed shop bottle",1,rows.size())
	if rows.size()!=1: return
	var bottle: Dictionary = rows[0]
	var target: Dictionary = view._capture(bottle,view.context)
	var owner: Object = view.requester.get_ref()
	h.check("labelled stock",true,bottle.state.knowledge.identity and view._name(bottle)=="Potion of Healing" and bottle.state.provenance.has("merchandise"))
	h.check("unpaid dose cannot be consumed",true,not c.items.use_item(owner,target).ok and c.items.inspect(target.session,target.id).record==bottle)
	var before := trade_facts(h)
	view.buttons["item-remote-"+str(bottle.id.category)+"-"+str(bottle.id.number)].pressed.emit()
	await h.frames(4)
	await use._press(h,KEY_B)
	h.observations.offer = view.trade_panel.get("quote",{}).get("price",{})
	h.check("purchase review",true,view.trade_panel.get("ok",false))
	if not h.result().ok: return
	var price: int = view.trade_panel.quote.price.amount
	view.buttons["trade-yes"].pressed.emit()
	await h.frames(5)
	var bought: Dictionary = c.items.inspect(target.session,bottle.id).record
	h.check("paid for exact bottle",true,price>0 and before!=trade_facts(h) and bought.custody.container==view.context.inventory and not bought.state.provenance.has("merchandise"))
	h.check("purchase keeps known contents",true,bought.state.contents==bottle.state.contents and bought.state.knowledge.identity and view._name(bought)=="Potion of Healing")
	await use._press(h,KEY_ESCAPE)
	h.check("open pack after purchase",true,h.shell.open_inventory().ok)
	if not h.result().ok: return
	await h.frames(3)
	view.set_mode("use")
	await h.frames(3)
	var result: Dictionary = view.activate(view._capture(bought,view.context))
	h.check("consume after purchase",true,result.get("kind")=="drank" and not c.items.inspect(target.session,bottle.id).ok)
	view.close()

func controls(h) -> bool:
	var trade: RefCounted = h.core.world.trade
	var view: RefCounted = h.shell.inventory_view
	var art: RefCounted = h.host.controller.providers.creation_art
	var before: int = art.click_submissions
	var rows: Array = trade.list_items(true)
	var old := snapshot(h)
	var draws: Dictionary = h.core.randomness.snapshot().sources.loot
	await use._press(h,KEY_I)
	h.check("Info key and cue",true,view.mode=="info" and (not h.rendered or art.click_submissions==before+1))
	if not h.result().ok: return false
	var item: Dictionary = rows[0]
	var key := "item-remote-"+str(item.id.category)+"-"+str(item.id.number)
	var before_hover: int = trade._serial
	var tick := Time.get_ticks_usec()
	for i in 64: view.buttons[key].mouse_entered.emit()
	h.observations.hover_us = (Time.get_ticks_usec()-tick)/64
	h.check("hover has no quote",true,trade._serial==before_hover and trade.preview().is_empty())
	var point: Vector2 = view.buttons[key].get_global_rect().get_center()
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = point
		h.host.get_viewport().push_input(event,true)
	await h.frames(4)
	h.observations.mouse = [point,view.feedback,view._focus,view.mode,view.selection]
	h.check("mouse inspection without intent",true,not view.feedback.is_empty() and trade.selection().is_empty())
	if not h.result().ok: return false
	await use._press(h,KEY_ESCAPE)
	await use._press(h,KEY_S)
	view.buttons["filter-equipment"].pressed.emit()
	await h.frames(4)
	h.check("only carried filter changes",true,view.category=="equipment" and view.mode=="select" and view.buttons.has(key))
	if rows.size()>16:
		view.buttons["scroll-remote1"].pressed.emit()
		await h.frames(3)
		h.check("scroll to last row",true,view._scrollers.remote.scroll_vertical>0)
	var stack := rows.filter(func(r):return r.quantity>1)
	h.check("quantity source",true,not stack.is_empty())
	if not h.result().ok: return false
	item = stack[0]
	key = "item-remote-"+str(item.id.category)+"-"+str(item.id.number)
	view.buttons[key].pressed.emit()
	await h.frames(5)
	h.check("quantity focused",true,not view.quantity_draft.is_empty() and view._quantity.has_focus())
	if not h.result().ok: return false
	var nonce: String = view.quantity_draft.prompt
	h.check("excess refused",false,view.submit_quantity_text(str(item.quantity+1),nonce).ok)
	await use._press(h,KEY_ESCAPE)
	h.check("queued submit denied",false,view.submit_quantity_text("1",nonce).ok)
	view.buttons[key].pressed.emit()
	await h.frames(4)
	h.check("checked partial quantity",true,view.submit_quantity_text("2",view.quantity_draft.prompt).ok and trade.selection().quantity==2)
	await h.frames(5)
	if h.rendered: await h.capture(h.host,"merchant-quantity")
	if not await review_controls(h,item,rows): return false
	await preload("res://tests/trade_cases.gd").recovery(h,item)
	if not h.result().ok: return false
	var bought := snapshot(h)
	await use._press(h,KEY_C)
	h.check("clear with no further changes",true,trade.selection().is_empty() and snapshot(h)==bought and bought!=old and draws==h.core.randomness.snapshot().sources.loot)
	return h.result().ok

func review_controls(h, item: Dictionary, rows: Array) -> bool:
	var t: RefCounted = h.core.world.trade
	var view: RefCounted = h.shell.inventory_view
	var before := trade_facts(h)
	var goods := snapshot(h)
	var random: Dictionary = h.core.randomness.snapshot().sources
	var sent := []
	var other: Dictionary = rows[2]
	var start := Time.get_ticks_usec()
	var added: Dictionary = view.activate(view._capture(other,view.context),1)
	h.observations.edit_us = Time.get_ticks_usec()-start
	await h.frames(5)
	h.observations.preview = t.preview().get("price",{})
	h.check("basket contains both identities",true,added.ok and t.quantity(item.id)==2 and t.quantity(other.id)==1 and t.preview().get("ok",false))
	if not h.result().ok: return false
	if h.rendered: await h.capture(h.host,"merchant-basket")
	var click: RefCounted = h.host.controller.providers.creation_art
	var art: RefCounted = h.host.controller.providers.inventory_art
	var clicks: int = click.click_submissions
	var cues: int = art.pickup_submissions
	h.key(KEY_B,true)
	await h.frames(2)
	h.check("wait for release",true,view.trade_panel.is_empty())
	if h.rendered: h.check("click on Buy press",clicks+1,click.click_submissions)
	h.key(KEY_B,false)
	await h.frames(5)
	h.observations.review = [view.trade_panel.get("kind"),view.trade_panel.get("quote",{}).get("terms",{})]
	h.check("review focus",true,view.trade_panel.has("token") and view.buttons.has("trade-no") and view.buttons["trade-no"].has_focus())
	if not h.result().ok: return false
	if h.rendered:
		await h.capture(h.host,"merchant-review")
		preload("res://tests/trade_cases.gd").visible(h,view,["trade-yes","trade-no","trade-details","trade-remove","trade-next"])
	view.buttons["trade-details"].pressed.emit()
	await h.frames(4)
	h.check("details",true,view.trade_details)
	if h.rendered: await h.capture(h.host,"merchant-details")
	await use._press(h,KEY_ESCAPE)
	h.check("Back retains basket",true,view.active() and t.quantity(item.id)==2 and t.quantity(other.id)==1)
	if not h.result().ok: return false
	preload("res://tests/trade_cases.gd").purchase(h,item,other)
	if not h.result().ok: return false
	t.remove_line(other.id,t._draft)
	view.activate(view._capture(other,view.context),1)
	await h.frames(4)
	await use._press(h,KEY_B)
	h.observations.second = [view.trade_panel.get("kind"),view.trade_panel.get("quote",{}).get("terms",{})]
	h.check("affordable",true,view.trade_panel.get("ok",false))
	if not h.result().ok: return false
	var token: RefCounted = view.trade_panel.token
	stale_reply = token
	var shown: Dictionary = view.trade_panel.quote.duplicate(true)
	t.receiver = func(offer):
		sent.append(offer)
		h.check("reentrant callback",true,t.reply(token,true).kind=="obsolete")
	if h.rendered: h.check("no success cue before agreement",cues,art.pickup_submissions)
	h.check("no mutation through review",true,before==trade_facts(h) and goods==snapshot(h) and random==h.core.randomness.snapshot().sources)
	var tick := Time.get_ticks_usec()
	view.buttons["trade-yes"].pressed.emit()
	h.observations.commit_us = Time.get_ticks_usec()-tick
	await h.frames(5)
	var after := trade_facts(h)
	h.observations.purchase = [view.feedback,view.trade_panel.get("kind"),sent]
	if h.rendered: h.check("one purchase cue",true,art.pickup_submissions==cues+1 and art.last_pickup_target=="inventory.trade.gold")
	h.check("one exact offer",true,sent.size()==1 and sent[0].payment==shown.terms and t.reply(token,true).kind=="obsolete" and t._review.is_empty() and t._handoff.is_empty() and view.feedback.is_empty())
	if not h.result().ok: return false
	var delivered: Dictionary = h.core.items.inspect(view.context.session,sent[0].transfers[0].id).record
	var remainder: Dictionary = h.core.items.inspect(view.context.session,item.id).record
	h.check("whole and partial identities",true,delivered.quantity==2 and delivered.id!=item.id and delivered.custody.container==view.context.inventory and not delivered.state.provenance.has("merchandise") and remainder.quantity==item.quantity-2 and remainder.custody==item.custody and sent[0].transfers[1].id==other.id)
	h.check("paid once",true,shown.price.amount==73 and after.practice.mercantile==before.practice.mercantile+1 and after.accounts==before.accounts and after.carried.any(func(r):return r.profile=="gold" and r.quantity==27) and t.selection().is_empty() and t.active() and t.preview().is_empty() and not t.pending())
	t.receiver = Callable()
	if h.rendered: await h.capture(h.host,"merchant-settled")
	return h.result().ok

func preflight(h) -> bool:
	var c: RefCounted = h.core
	var w: RefCounted = c.world
	var catalog: RefCounted = c.saves.publication_catalog()
	var native := DirAccess.get_files_at(catalog.root)
	var zip := preload("res://scripts/save/stored_zip.gd")
	var plain := preload("res://scripts/save/bounded_json.gd").new()
	var before := snapshot(h)
	var original: String = c.snapshot().session
	var found := false
	for file in native:
		if not file.begins_with("gen-") or not file.ends_with(".zip"): continue
		var bytes := FileAccess.get_file_as_bytes(catalog.root.path_join(file))
		var entries: Dictionary = zip.decode(bytes).entries
		var manifest: Dictionary = plain.decode(entries["manifest.json"]).value
		var payloads := {}
		for key in manifest.records: payloads[key] = plain.decode(entries[manifest.records[key].path]).value
		var world: Dictionary = payloads["base/world"]
		if not world.has("fixtures"): continue
		found = true
		var start := Time.get_ticks_usec()
		h.check("native stock links",true,w.save_validate(world).ok and w.save_validate_links(payloads).ok)
		h.observations.link_us = Time.get_ticks_usec()-start
		h.observations.archive_bytes = bytes.size()
		if not h.result().ok: return false
		var items: Dictionary = payloads["base/item"]
		for item in items.possessions:
			if item.profile=="merchant-letter":
				h.check("valid partial credit",true,c.items.persistence._record(item,items).ok)
				for field in ["issuer","version","remaining","origin","id"]:
					var corrupt: Dictionary = item.duplicate(true)
					match field:
						"remaining": corrupt.money.remaining = 0
						"origin": corrupt.origin.owner = "other"
						"id": corrupt.id.number = "18446744073709551615"
						_: corrupt.money[field] = "other"
					h.check("reject credit "+field,false,c.items.persistence._record(corrupt,items).ok)
			elif item.state.provenance.has("contained-soul"):
				var corrupt: Dictionary = item.duplicate(true)
				corrupt.value += 1
				h.check("validate purchased trap value",true,c.items.persistence._record(item,items).ok and not c.items.persistence._record(corrupt,items).ok)
		if not h.result().ok: return false
		var standing: Dictionary = payloads["base/standing"]
		var market: Dictionary = standing.government.market
		var saved := market.duplicate(true)
		var actual: Dictionary = c.factions.politics.market.capture()
		h.check("load settled market without draws",true,Policy.N.equal_input(saved,actual) and c.randomness.snapshot().sources.economy.logical_count==0 and c.factions.politics.market.next_ms==(actual.day+1)*Stock.DAY)
		h.check("live preflight",true,c.factions.save_validate(standing).ok and c.factions.save_validate_links(payloads).ok)
		for field in ["day","area","multiplier","policy","old"]:
			standing.government.market = saved.duplicate(true)
			var bad: Dictionary = standing.government.market
			match field:
				"day": bad.day += 1
				"area": bad.values.erase(bad.values.keys()[0])
				"multiplier": bad.values[bad.values.keys()[0]] = 0
				"policy": bad.policy = "other"
				"old": bad.clear()
			h.check("reject market "+field,false,c.factions.save_validate(standing).ok and c.factions.save_validate_links(payloads).ok)
		standing.government.market = saved
		h.check("unchanged original publication",true,actual==c.factions.politics.market.capture() and c.factions.save_validate(standing).ok)
		var fixtures: Dictionary = world.fixtures
		var id: String = fixtures.keys()[0]
		var row: Dictionary = fixtures[id]
		var declaration := {"selection":{"reference":{"identity":{"character":row.character}}},"payloads":payloads}
		var old: String = row.character
		row.character = old+"-another"
		h.check("foreign character",false,c.provider.save_completion_validate(declaration).ok)
		row.character = old
		var generation: Dictionary = row.generation
		row.erase("generation")
		h.check("missing generation",false,w.save_validate(world).ok)
		row["generation"] = generation
		fixtures.erase(id)
		h.check("orphan item context",false,w.save_validate_links(payloads).ok)
		fixtures[id] = row
		var list: Array = payloads["base/item"].containers
		list.append(list.filter(func(r):return r.context==id)[0].duplicate(true))
		h.check("duplicate binding",false,w.save_validate_links(payloads).ok)
		list.pop_back()
		h.check("corrected preflight",true,w.save_validate(world).ok and w.save_validate_links(payloads).ok)
		h.check("original generation unchanged",true,FileAccess.get_file_as_bytes(catalog.root.path_join(file))==bytes)
		break
	h.check("live character preserved",true,found and original==c.snapshot().session and c.snapshot().ready and snapshot(h)==before)
	return h.result().ok

# Controlled service assignments at the occupied supplier, using the
# actual placed target, qualifier, menu, guild and settlement owners.
func guild_routes(h, visit, supplier: Dictionary) -> void:
	var c: RefCounted = h.core
	var m: RefCounted = c.factions.membership
	var scope: String = c.gates.session
	var t: RefCounted = c.world.trade
	var v: RefCounted = h.shell.inventory_view
	var service: Dictionary = supplier.service
	var hall: RefCounted = c.placed_people.live
	var rule: Dictionary = hall.rule
	var remaining: Array = snapshot(h).goods.values()[0].filter(func(r):return r.kind=="soul-container")
	supplier.service = service.merged({"id":"guild-843"},true)
	if not await visit.open_menu(h,"menu","",supplier.key): return
	await use._press(h,KEY_B)
	await h.frames(4)
	h.check("overlapping soul service stays depleted",true,t.active() and t._route.service=="souls" and t.list_items(true)==remaining)
	if not h.result().ok: return
	await use._press(h,KEY_ESCAPE)
	var organization := "packs/dfu#faction-42"
	var thieves: Dictionary = m.qualify(scope,organization)
	h.check("secret provider",true,thieves.get("reason")=="secret")
	if not h.result().ok: return
	m._commit(thieves,2,"promoted")
	hall.rule = rule.merged({"faction":42},true)
	supplier.service = service.merged({"id":"guild-805"},true)
	if not await visit.open_menu(h,"menu","",supplier.key): return
	await use._press(h,KEY_S)
	await h.frames(4)
	var choices: Array = t.list_items(false)
	h.observations.thieves = [c.placed_people.guild.stage,t._route.get("service"),choices.map(func(r):return r.profile)]
	h.check("Thieves Guild Sell Magic",true,t.active() and t._route.service=="sell" and not choices.is_empty() and choices.all(func(r):return r.state.enchanted and not r.state.equipped))
	if not h.result().ok: return
	var item: Dictionary = choices[0]
	v.activate(v._capture(item,v.context),1)
	await use._press(h,KEY_L)
	h.check("Sell Magic offer",true,v.trade_panel.get("ok",false))
	if not h.result().ok: return
	v.buttons["trade-yes"].pressed.emit()
	await h.frames(4)
	h.check("Sell Magic retires once",true,not c.items.inspect(scope,item.id).ok and not t.pending() and t.preview().is_empty())
	if not v.feedback.is_empty(): await use._press(h,KEY_ESCAPE)
	await use._press(h,KEY_ESCAPE)
	hall.rule = rule
	supplier.service = service


func shop(h, reader: bool) -> void:
	var c: RefCounted = h.core
	var w: RefCounted = c.world
	var scope: String = w._scope
	if reader:
		h.check("settled goods, funds and practice",true,Policy.N.equal_input(h.expected.exchange,preload("res://tests/trade_cases.gd").current(h)))
		h.check("retained before access",true,Policy.N.equal_input(h.expected.merchandise,snapshot(h)))
		if not h.result().ok: return
		if not preflight(h): return
		if h.stage=="town-placed-quest-read":
			var visit := load("res://tests/membership_cases.gd").new() as RefCounted
			visit.ready(h)
			var suppliers: Array = c.placed_people.live.rows.values().filter(func(r):return r.provider and r.faction in [65,480])
			h.check("same occupied supplier",true,not suppliers.is_empty())
			if not h.result().ok: return
			var m: RefCounted = c.factions.membership
			m._commit(m.qualify(scope,visit.MAGES),4,"promoted")
			if not await visit.open_menu(h,"menu","",suppliers[0].key): return
			var before_open := snapshot(h)
			var loot: Dictionary = c.randomness.snapshot().sources.loot
			await use._press(h,KEY_B)
			await h.frames(5)
			h.check("guild returns without reroll",true,w.trade.active() and snapshot(h)==before_open and w.trade.list_items(true).size()==before_open.goods.values()[0].size() and c.randomness.snapshot().sources.loot==loot)
			if not h.result().ok: return
			await use._press(h,KEY_ESCAPE)
			await h._save("occupied")
			if h.result().ok: await guild_routes(h,visit,suppliers[0])
			return
	var terrain := preload("res://tests/terrain_play_cases.gd").new()
	h.observations.placements = []
	if not await terrain._settle(h): return
	if not reader and not await terrain._place(h,51.2,430,180): return
	if not await terrain._place(h,62.6,856.625,-90): return
	if not await _settle_streets(h,"shop"): return
	await use._press(h,KEY_2)
	if not await _trip(h,use,"building"): return
	await h.frames(8)
	var room: RefCounted = c.placed_people.live
	var start := _position(h)
	var before := snapshot(h)
	var policy: Dictionary = c.items.stock.policy()
	var end_of_year := preload("res://scripts/time/calendar.gd").encode({"year":405,"month":12,"day":30,"hour":23,"minute":59,"second":59,"millisecond":999})
	var last := int(end_of_year.timestamp)/Stock.DAY
	h.check("New Year and missed days",true,Stock.due(last,(int(end_of_year.timestamp)+1)/Stock.DAY,1) and not Stock.due(last,last+1,2) and Stock.due(last,last+4,2))
	h.check("resolved shop",true,room.rule.type==9 and policy.types.has("9") and policy.bands.size()==5)
	h.check("rare threshold, books, texture", [16,0,100,2,5,0,1,2,3,4],[Stock.chance(20,5),Stock.chance(0,5),Stock.chance(100,0),Stock.books(0),Stock.books(17),Stock.band(41001),Stock.band(41002),Stock.band(41010),Stock.band(41011),Stock.band(41015)])
	var modified: bool = policy.types["9"]=="exchange-store"
	if modified:
		h.check("locked hooks",true,c.formulas.active().winners["trade.buy-basket"]=="exchange.zip" and not c.formulas.stage("exchange.zip","1.0.0",[]).ok)
		var custom: Dictionary = c.items.loot.definition("exchange-store","merchant").record
		h.check("installed and loose rule winners",true,custom.fields.days.provider=="@loose" and custom.fields.pairs.provider=="exchange.zip" and custom.value.days==2 and custom.value.require_staff and custom.value.combined and (custom.value.accept.is_empty() or custom.value.sold.has("fixture")))
	h.check("idle no generation",true,before.rows.size()==(h.expected.merchandise.rows.size() if reader else 0))
	if not h.result().ok or not await _leg(h,"aisle",Vector2(-1.6,-0.65),false): return
	if not await _leg(h,"shelves",Vector2(1.25,-0.65),false): return
	var variation := FileAccess.get_file_as_string(h.sandbox.path_join("commerce")).strip_edges()
	var visit_order := ["record-00652","record-00653","record-00652"]
	for record in visit_order:
		var target := await _aim_fixture(h,record)
		var old := snapshot(h)
		await _click(h,KEY_3)
		h.check("inspection no generation "+record,true,snapshot(h)==old)
		if not h.result().ok: return
		await use._press(h,KEY_2)
		if reader and record=="record-00653" and not access_limits(h,target): return
		var time := Time.get_ticks_usec()
		var response: Dictionary = await use._click_entrance(h)
		var duration := Time.get_ticks_usec()-time
		var id: String = w.fixtures.custody(target.id)
		h.observations[record+str(old.rows.size())] = [duration,response,w.fixtures.records.keys(),c.items.stock.pending.keys()]
		h.check("open "+record,true,response.ok and w.trade.active() and w.fixtures.records.has(id))
		if not h.result().ok: return
		if old.rows.has(id): h.check("retained identity "+record,true,snapshot(h)==old)
		if variation=="potion":
			await purchase_potion(h)
			return
		if variation=="empty":
			h.check("empty generation retained",true,w.fixtures.records[id].generation.empty and w.trade.list_items(true).is_empty() and not w.trade.empty_reason().is_empty())
			await use._press(h,KEY_ESCAPE)
			continue
		if variation=="fault":
			var subject: Dictionary = w.trade.list_items(true)[0]
			var stock_before := snapshot(h)
			var money_before := trade_facts(h)
			var sent := []
			w.trade.receiver = func(value): sent.append(value)
			w.trade.select(h.shell.inventory_view._capture(subject,h.shell.inventory_view.context),1)
			var failure: Dictionary = c.formulas.active().last_failure
			h.check("bad unit enters recovery",true,failure.get("kind")=="invalid_result" and failure.provider=="exchange.zip" and failure.hook=="trade.buy-unit" and c.snapshot().application=="recovery")
			h.check("no partial quote or fallback",true,not w.trade.preview().has("price") and not w.trade.review().ok and sent.is_empty() and snapshot(h)==stock_before and trade_facts(h)==money_before)
			return
		if variation=="many":
			if not old.rows.has(id): h.check("larger authored pool",true,w.trade.list_items(true).size()>=26)
			if old.rows.is_empty():
				await preload("res://tests/trade_cases.gd").growth(h)
				if not h.result().ok: return
			if not await _goods(h,record,true): return
			continue
		if modified: h.check("replacement layout",true,not h.shell.inventory_view._classic)
		if not reader and not modified and record=="record-00653":
			if not await controls(h): return
		if reader and variation=="seller" and record=="record-00652" and not h.observations.has("repurchased"):
			var choices: Array = w.trade.list_items(true).filter(func(r):return r.state.provenance.has("merchant-sold"))
			h.check("two buybacks restored",2,choices.size())
			if not h.result().ok: return
			var inv: RefCounted = h.shell.inventory_view
			inv.activate(inv._capture(choices[0],inv.context),1)
			var buy: Dictionary = w.trade.review()
			h.check("repurchase",true,buy.ok and w.trade.reply(buy.token,true).ok and w.trade.list_items(true).filter(func(r):return r.state.provenance.has("merchant-sold")).size()==1 and not c.items.inspect(scope,choices[0].id).record.state.provenance.has("merchant-sold"))
			h.observations.repurchased = choices[0].id
			inv.refresh()
			await h.frames(4)
			if not h.result().ok: return
		if reader and variation=="stock" and record=="record-00653":
			await preload("res://tests/trade_cases.gd").spend(h,true)
			if not h.result().ok: return
		if reader and w.trade.list_items(true).is_empty():
			h.check("empty depletion persists",true,not w.fixtures.records[id].generation.empty and not w.trade.empty_reason().is_empty())
			await use._press(h,KEY_ESCAPE)
		else:
			if not await _goods(h,record,true): return
	if not reader and variation=="stock" and not await stale_shelf(h): return
	if reader and not await staffing(h,modified): return
	var first := await _aim_fixture(h,"record-00652")
	var shelf: String = w.fixtures.custody(first.id)
	if variation in ["empty","many"]:
		if reader:
			if not _advance(h,Stock.DAY,"next-day"): return
			await _aim_fixture(h,"record-00652")
			await _click(h,KEY_2)
			h.check("new generation retained",true,w.trade.active() and w.fixtures.records[shelf].generation.day==w.trade.day() and w.fixtures.records[shelf].generation.empty==(variation=="empty"))
			await use._press(h,KEY_ESCAPE)
	elif reader:
		var next := first if modified else await _aim_fixture(h,"record-00653")
		await _click(h,KEY_2)
		if not await cycle(h,next,modified): return
	else:
		await _click(h,KEY_2)
		var rows: Array = w.trade.list_items(true)
		var view: RefCounted = h.shell.inventory_view
		var intent: Dictionary = view.activate(view._capture(rows[0],view.context),1).get("intent",{})
		h.check("initial custody",true,w.trade.revalidate(intent))
		if variation=="seller":
			var temporary: Dictionary = c.items._possessions[c.items._id_key(rows[0].id)]
			temporary.state.quest = true
			temporary.custody = temporary.custody.merged({"context":"foreign"},true)
		else: h.check("controlled disposition",true,change(h,shelf,"resale" if modified else "deplete"))
		h.check("stale after custody change",false,w.trade.revalidate(intent))
		var invalid: Dictionary = w.trade.review()
		h.check("invalid line stays editable",true,w.trade.active() and view.active() and invalid.kind=="invalid" and invalid.quote.lines[0].quantity==1 and not invalid.quote.lines[0].eligible)
		if not h.result().ok: return
		if variation=="seller":
			var temporary: Dictionary = c.items._possessions[c.items._id_key(rows[0].id)]
			temporary.state.quest = false
			temporary.custody = rows[0].custody.duplicate(true)
		w.trade.reply(invalid.token,false)
		await use._press(h,KEY_ESCAPE)
		await h.frames(4)
		if not modified:
			var second := await _aim_fixture(h,"record-00653")
			h.check("partial depletion",true,change(h,w.fixtures.custody(second.id),"partial"))
		if not h.result().ok: return
	if not await _leg(h,"back aisle",Vector2(-1.6,-0.65),false) or not await _leg(h,"back door",Vector2(start.x,start.z),false): return
	var merchandise := snapshot(h)
	var cursor: int = w.trade._serial
	var idle := Time.get_ticks_usec()
	await h.frames(8)
	h.observations.idle_frames_us = Time.get_ticks_usec()-idle
	h.check("idle closed releases all terms",true,not w.trade.active() and w.trade._serial==cursor and w.trade.preview().is_empty() and w.trade._review.is_empty() and w.trade._basket.is_empty())
	if not await visit(h): return
	var after := snapshot(h)
	if variation=="stock" and not reader and h.result().ok:
		if not await _leg(h,"credit aisle",Vector2(-1.6,-0.65),false) or not await _leg(h,"credit shelf",Vector2(1.25,-0.65),false): return
		await _aim_fixture(h,"record-00653")
		await _click(h,KEY_2)
		await preload("res://tests/trade_cases.gd").spend(h,false)
		if not h.result().ok: return
		await use._press(h,KEY_ESCAPE)
		if not await _leg(h,"credit return",Vector2(-1.6,-0.65),false) or not await _leg(h,"credit exit",Vector2(start.x,start.z),false): return
		var inv: RefCounted = h.shell.inventory_view
		var weapon: Dictionary = trade_facts(h).carried.filter(func(r):return r.profile=="dfu-item-119")[0]
		h.shell.open_inventory()
		await h.frames(5)
		inv.set_mode("equip")
		inv.activate(inv._capture(weapon,inv.context))
		await h.frames(6)
		h.check("use purchased saber",true,c.items.inspect(scope,weapon.id).record.state.equipped)
		if not h.result().ok: return
		await use._press(h,KEY_ESCAPE)
		merchandise = snapshot(h)
	if not modified and (variation!="stock" or reader): h.check("Sell preserves current merchandise",true,merchandise.goods.keys().all(func(id):return (modified and reader and merchandise.rows[id].generation.day<w.trade.day()) or merchandise.goods[id]==after.goods[id]))
	if modified:
		h.check("combined menu visits all shelves",true,after.rows.size()>=2)
		merchandise = after
	if not h.result().ok: return
	# The camera visit checks the merchant again after the exchange snapshot.
	await _leave(h,true)
	if not h.result().ok: return
	h.check("dormant sources",true,c.placed_people.live==null and w.fixtures.validate(w.fixtures.records).ok and snapshot(h)==merchandise)
	var bad: Dictionary = merchandise.rows.duplicate(true)
	bad.values()[0].fixture.stock += "-foreign"
	h.check("foreign source refused",false,w.fixtures.validate(bad).ok)
	h.check("still playing",true,c.gates.gameplay_input() and snapshot(h)==merchandise)
	if not h.result().ok: return
	h.expected.exchange = preload("res://tests/trade_cases.gd").current(h)
	h.expected.merchandise = merchandise
	if not await h._save("outside"): return
	if stale_reply!=null and not h.rendered:
		var former: String = c.snapshot().session
		await h.load_slot(h.expected.outside.identity)
		await h.frames(5)
		h.check("reject actual pre-load callback",true,c.snapshot().ready and c.snapshot().session!=former and c.world.trade.reply(stale_reply,true).kind=="obsolete" and not c.world.trade.active())
		stale_reply = null
		if h.shell.windows.top().get("window")=="pause": await h.resume_play()
