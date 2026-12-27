extends "res://tests/placed_cases.gd"
## DEV-014. The fixture arranges position and clock. Open with the real
## activation and use the same buttons and quantity modal as the player.
const Stock = preload("res://scripts/item/merchant_stock.gd")

static func install_shop(h) -> bool:
	var mods: RefCounted = h.host.controller.mods
	var variation := FileAccess.get_file_as_string(h.sandbox.path_join("commerce")).strip_edges()
	if variation in ["empty","many"]:
		var edit := {"pairs":[],"guaranteed":[]}
		if variation=="many":
			edit.guaranteed = ["dfu-item-094","dfu-item-093"]
			for i in 8: edit.pairs.append_array([[3,20],[7,10]])
		var patch := Mods.envelope("item.loot","catalog","patch",[{"id":"shop-9","value":edit}])
		if not Mods._put(mods.root.path_join("Overrides/shelves.json"),patch): return false
		mods.rescan()
		return true
	var author := preload("res://tests/mod_cases.gd").new()
	var root: String = mods.root.path_join("Mods/MerchantExchange")
	for file in ["mod.json","store.json","sources.json","words.csv"]:
		author.write(root.path_join(file),FileAccess.get_file_as_string("res://tests/fixtures/MerchantExchange/"+file))
	if FileAccess.get_file_as_string(h.sandbox.path_join("commerce")).strip_edges()=="invalid":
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
	zip.content = ["store.json","hours.json"]
	var profile := Mods.envelope("item.loot","catalog","patch",[{"id":"exchange-store","value":{"days":4,"pairs":[[9,100],[7,70]]}}])
	var hours := Mods.envelope(Mods.DOMAIN,"packs/ph","patch",[{"id":"entrance","value":{"building_rules":{"types":{"11":{"open":8}}}}}])
	author.archive(mods.root.path_join("Mods/Exchange.zip"),{"mod.json":JSON.stringify(zip),"store.json":JSON.stringify(profile),"hours.json":JSON.stringify(hours)})
	var loose := Mods.envelope("item.loot","catalog","patch",[{"id":"exchange-store","value":{"days":2}}])
	if not Mods._put(mods.root.path_join("Overrides/exchange.json"),loose): return false
	var ui := Mods.envelope("item.equipment","profiles","patch",[{"id":"stock-view","value":{"accent":"eed284"}}])
	if not Mods._put(mods.root.path_join("Overrides/exchange-ui.json"),ui): return false
	return Mods._enable(mods,"exchange.shop") and Mods._enable(mods,"exchange.zip")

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
	for edit in [{"pairs":[[9]]},{"sold":{"mode":"buyback"}},{"days":0},{"accept":[1,1]}]:
		h.check("reject invalid policy "+str(edit),true,check.reason("exchange-store",store.value.merged(edit,true))!="")
	for edit in [{"oil":[6,1]},{"types":{}},{"filled":101},{"bands":[[]]}]:
		h.check("reject invalid sources "+str(edit),true,check.reason("stock-sources",source.merged(edit,true))!="")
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
		intent = view.activate(view._capture(rows[0],view.context),1).get("intent",{})
		h.check("valid before midnight",true,trade.revalidate(intent))
		if modified: h.check("shared buyback",true,intent.get("direction")=="buyback")
	if not h.result().ok: return false
	# Stock UI suspends TIME. Remove just its window gate synchronously
	# to model a non-pausing presentation while ECON still holds the intent.
	h.check("suspend presentation",true,h.shell.windows.close(view.layer).kind=="applied" and trade.revalidate(intent))
	if not h.result().ok or not _advance(h,86400000,"merchant-midnight"): return false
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
	await use._press(h,KEY_C)
	h.check("clear with no changes",true,trade.selection().is_empty() and snapshot(h)==old and draws==h.core.randomness.snapshot().sources.loot)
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

func shop(h, reader: bool) -> void:
	var c: RefCounted = h.core
	var w: RefCounted = c.world
	var scope: String = w._scope
	if reader:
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
		var custom: Dictionary = c.items.loot.definition("exchange-store","merchant").record
		h.check("installed and loose rule winners",true,custom.fields.days.provider=="@loose" and custom.fields.pairs.provider=="exchange.zip" and custom.value.days==2 and custom.value.require_staff and custom.value.combined and custom.value.accept.is_empty())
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
		if variation=="empty":
			h.check("empty generation retained",true,w.fixtures.records[id].generation.empty and w.trade.list_items(true).is_empty() and not w.trade.empty_reason().is_empty())
			await use._press(h,KEY_ESCAPE)
			continue
		if variation=="many":
			h.check("larger authored pool",true,w.trade.list_items(true).size()>=26)
			if not await _goods(h,record,true): return
			continue
		if modified: h.check("replacement layout",true,not h.shell.inventory_view._classic)
		if not reader and not modified and record=="record-00653":
			if not await controls(h): return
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
		h.check("controlled disposition",true,change(h,shelf,"resale" if modified else "deplete"))
		h.check("stale after custody change",false,w.trade.revalidate(intent))
		h.check("invalidation releases view",true,not w.trade.active() and not view.active())
		await h.frames(4)
		if not modified:
			var second := await _aim_fixture(h,"record-00653")
			h.check("partial depletion",true,change(h,w.fixtures.custody(second.id),"partial"))
		if not h.result().ok: return
	if not await _leg(h,"back aisle",Vector2(-1.6,-0.65),false) or not await _leg(h,"back door",Vector2(start.x,start.z),false): return
	var merchandise := snapshot(h)
	if not await visit(h): return
	var after := snapshot(h)
	h.check("Sell preserves current merchandise",true,merchandise.goods.keys().all(func(id):return (modified and reader and merchandise.rows[id].generation.day<w.trade.day()) or merchandise.goods[id]==after.goods[id]))
	if modified:
		h.check("combined menu visits all shelves",true,after.rows.size()>=2)
		merchandise = after
	if not h.result().ok: return
	await _leave(h)
	if not h.result().ok: return
	h.check("dormant sources",true,c.placed_people.live==null and w.fixtures.validate(w.fixtures.records).ok and snapshot(h)==merchandise)
	var bad: Dictionary = merchandise.rows.duplicate(true)
	bad.values()[0].fixture.stock += "-foreign"
	h.check("foreign source refused",false,w.fixtures.validate(bad).ok)
	h.check("still playing",true,c.gates.gameplay_input() and snapshot(h)==merchandise)
	if not h.result().ok: return
	h.expected.merchandise = merchandise
	await h._save("outside")
