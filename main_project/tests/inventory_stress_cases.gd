extends RefCounted
## Same seed and actions at small and large populations. Measure population
## separately, then check committed contents before timing the Inventory.
var rendered := false
var report := {"open_us":[],"rebuild_us":[],"mode_us":[],"step_us":[],"jump_us":[]}
var inv: RefCounted
var review: RefCounted

func settle(host: Control, frames := 3) -> void:
	for i in frames: await host.get_tree().process_frame

func key(id: Dictionary) -> String:
	return "item-carried-"+id.category+"-"+id.number

func run(h, host: Control, count: int, mod_review: RefCounted = null) -> bool:
	if count < 32 or count > 1000: return false
	review = mod_review
	# The controlled actor does not supply an active world between openings.
	var pause: int = h.core.gates.acquire_menu_pause("inventory-stress",h.scope,[])
	var ok := await _measure(h,host,count)
	h.controlled.admission_sample = {}
	h.core.gates.release(pause,"inventory-stress")
	return ok

func _deliveries(h) -> Array:
	return [h.item_owner.counters().receipts,h.item_owner.collections._receipts.size(),h.item_owner.collections._delivery_owners.size()]

func _grant(h, profile: String, mode: String, phase: Dictionary) -> Dictionary:
	var request: Dictionary = h.grant_request(profile,"player",1)
	var start := Time.get_ticks_usec()
	var made: Dictionary = h.item_owner.construct(h.controlled,request)
	if not made.ok: return made
	var insert: Dictionary = h.request().merged({"action":"insert","id":made.record.id,"quantity":1,"destination":h.storage.player,"mode":mode})
	var built := Time.get_ticks_usec()
	var inserted: Dictionary = h.item_owner.collections.execute(h.controlled,insert)
	phase.construct_us += built-start
	phase.insert_us += Time.get_ticks_usec()-built
	if not inserted.ok: return inserted
	var accepted: Dictionary = h.item_owner.accept_inventory_grant(h.controlled,request,insert)
	if not accepted.ok: return accepted
	return h.item_owner.inspect(h.scope,made.record.id)

func _measure(h, host: Control, count: int) -> bool:
	rendered = DisplayServer.get_name() != "headless"
	h.observations.stress = report
	# Source selection can already have prepared the content by the time
	# continue_to_menu is timed. Read the actual registry preparation.
	var registry: RefCounted = h.item_owner.definitions
	report.publication = registry.catalog_counts()
	report.publication.prepare_us = registry.timings.prepare_usec
	report.publication.ticket = registry.content_ticket()
	var pending := _deliveries(h)
	var started := Time.get_ticks_usec()
	var ids := []
	var seen := {}
	var admission := {"calls":0,"entries":0}
	h.controlled.admission_sample = admission
	var phase := {"construct_us":0,"insert_us":0}
	report.grants = []
	report.admission = admission
	for i in count:
		var granted := _grant(h,"dfu-item-115" if i%3 == 1 else "dfu-item-113","no_stack",phase)
		if not granted.ok or granted.record.quantity != 1 or seen.has(key(granted.record.id)):
			report.setup_failure = [i,granted.get("kind","identity")]
			return false
		seen[key(granted.record.id)] = true
		ids.append(granted.record.id)
		if i%250 == 249 or i+1 == count:
			report.grants.append(phase.merged({"through":i+1}))
			phase = {"construct_us":0,"insert_us":0}
		if i%50 == 49:
			h.write(h.sandbox.path_join("setup.json"),JSON.stringify({"created":i+1,"elapsed_us":Time.get_ticks_usec()-started}))
			await settle(host,1)
	report.setup_us = Time.get_ticks_usec()-started
	h.controlled.admission_sample = {}
	h.check("one admission per individual insert",count,admission.calls)
	h.check("no detached rows for context-only admission",0,admission.entries)
	h.check("completed grants release both deliveries",pending,_deliveries(h))
	var ctx: Dictionary = h.view_context()
	var rows: Dictionary = h.item_owner.collections.projection(h.controlled,ctx,ctx.inventory)
	if not rows.ok: return false
	report.entries = rows.entries.size()
	var admitted: bool = rows.entries.size() == count and rows.entries.map(func(r): return r.id) == ids and rows.entries.all(func(r): return r.quantity == 1 and r.kind == "weapon")
	h.check("distinct admitted singles in stable order",true,admitted)
	if not admitted: return false
	var load_view := _check_load(h,ctx,rows,"population")
	if not load_view.ok: return false
	report.load_units = load_view.load
	if review != null and not review.population(h,host,rows,load_view): return false
	var ui: RefCounted = host.session_shell
	var bound: Dictionary = ui.bind_inventory(h.controlled,ctx)
	h.check("stress player bound",true,bound.ok)
	if not bound.ok:
		report.bind_failure = bound
		return false
	inv = ui.inventory_view
	await settle(host)
	for attempt in 2:
		started = Time.get_ticks_usec()
		var opened: Dictionary = ui.open_inventory()
		h.check("inventory opened "+str(attempt),true,opened.ok)
		if not opened.ok:
			report.open_failure = opened
			return false
		if rendered: await RenderingServer.frame_post_draw
		else: await settle(host,1)
		report.open_us.append(Time.get_ticks_usec()-started)
		await settle(host)
		if not inv.active() or not inv._classic or not inv.buttons.has(key(ids[0])): return false
		if attempt == 0:
			inv.close()
			await settle(host)
	report.live_items = inv.buttons.keys().filter(func(k): return k.begins_with("item-carried-")).size()
	h.check("long list limits live row controls",true,report.live_items <= (26 if count > 64 else count))
	report.nodes = host.panel.find_children("*","",true,false).size()
	var generation: int = inv._generation
	await settle(host,15)
	h.check("idle holds the surface",generation,inv._generation)
	if review != null: review.opened(h,host,self,ids)
	for action in ["info","equip","remove","use","info"]:
		started = Time.get_ticks_usec()
		inv.buttons["mode-"+action].pressed.emit()
		if rendered: await RenderingServer.frame_post_draw
		report.mode_us.append(Time.get_ticks_usec()-started)
		await settle(host,2)
		if inv.mode != action: return false
		if review != null: review.mode(h,host,inv,action)
	h.check("large inventory mode changes stay in place",generation,inv._generation)
	for i in 3:
		started = Time.get_ticks_usec()
		ui.render()
		report.rebuild_us.append(Time.get_ticks_usec()-started)
		await settle(host)
	if rendered: await h.capture(host,"inventory-first")
	var rail: VScrollBar = inv._pane_nodes["rail-carried"]
	var limit := 19*(ceili(count/2.0)-8)
	h.check("scroll range covers every pair of entries",limit,int(rail.max_value-rail.page))
	if not rail.visible or int(rail.max_value-rail.page) != limit: return false
	var stale: Callable = inv.buttons[key(ids[0])].pressed.get_connections()[0].callable
	if review != null and count > 64: review.before_scroll(inv.buttons[key(ids[0])])
	generation = inv._generation
	for i in 8:
		started = Time.get_ticks_usec()
		inv.buttons["scroll-carried1"].pressed.emit()
		if rendered: await RenderingServer.frame_post_draw
		report.step_us.append(Time.get_ticks_usec()-started)
		await settle(host,2)
	h.check("eight arrow steps reach row nine",152,inv._scrollers.carried.scroll_vertical)
	var drawn := true
	for offset in [limit/2,0,limit]:
		var first: int = 2*(int(offset)/19)
		started = Time.get_ticks_usec()
		rail.value = offset
		if rendered: await RenderingServer.frame_post_draw
		report.jump_us.append(Time.get_ticks_usec()-started)
		if rendered:
			var row: Button = inv.buttons.get(key(ids[first]))
			drawn = drawn and is_instance_valid(row) and inv._scrollers.carried.get_global_rect().intersects(row.get_global_rect())
		await settle(host,2)
		if inv._scrollers.carried.scroll_vertical != offset or not inv.buttons.has(key(ids[first])): return false
		if count > 64 and offset == 0:
			var clicks: int = host.controller.providers.creation_art.click_submissions
			stale.call()
			h.check("old callback cannot activate remounted item",true,inv.feedback.is_empty() and host.controller.providers.creation_art.click_submissions == clicks)
	if rendered: h.check("requested rows present on first draw of each jump",true,drawn)
	h.check("scrolling retains the surface",generation,inv._generation)
	if review != null: review.at_end(h,self,ids)
	if not inv.buttons.has(key(ids.back())): return false
	var last: Button = inv.buttons[key(ids.back())]
	var end: Rect2 = inv._scrollers.carried.get_global_rect()
	h.check("last entry visible",true,end.has_point(last.get_global_rect().get_center()))
	if rendered: await h.capture(host,"inventory-last")
	last.grab_focus()
	await settle(host)
	h.check("focus reaches exact last identity",ids.back(),inv.selection.get("id"))
	started = Time.get_ticks_usec()
	last.pressed.emit()
	if rendered: await RenderingServer.frame_post_draw
	report.info_us = Time.get_ticks_usec()-started
	await settle(host)
	if not inv.buttons.has("notice/dismiss"): return false
	h.check("last Info identifies the selected weapon",true,not inv.feedback.is_empty() and inv.selection.id == ids.back())
	h.check("covered page stays at the last row",limit,inv._scrollers.carried.scroll_vertical)
	report.covered = [inv._scroll.get("carried"),inv._scrollers.carried.scroll_vertical,inv._feedback_focus]
	inv.buttons["notice/dismiss"].pressed.emit()
	await settle(host)
	h.check("return restores last page",limit,inv._scrollers.carried.scroll_vertical)
	report.restored = [inv._scroll.get("carried"),inv._scrollers.carried.scroll_vertical,inv._focus]
	h.check("return restores exact item focus",true,inv.buttons.has(key(ids.back())) and inv.buttons[key(ids.back())].has_focus())
	if not inv.buttons.has(key(ids.back())): return false
	if count > 64:
		# A burst of thumb positions before one draw should bind one window.
		var before: int = inv._serial
		for i in range(1,25): inv._pane_nodes["rail-carried"].value = limit*(24-i)/24
		await settle(host)
		report.drag_captures = inv._serial-before
		h.check("one range for 24 thumb positions",true,report.drag_captures <= 26 and inv.buttons.has(key(ids[0])) and not inv.buttons.has(key(ids.back())))
		inv._pane_nodes["rail-carried"].value = limit
		await settle(host)
		if not inv.buttons.has(key(ids.back())): return false
		# A held mouse button must not become a click on the replacement row.
		var held: Button = inv.buttons[key(ids.back())]
		var pointer := InputEventMouseButton.new()
		pointer.position = held.get_global_transform_with_canvas()*(held.size/2)
		pointer.button_index = MOUSE_BUTTON_LEFT
		pointer.pressed = true
		host.get_viewport().push_input(pointer,true)
		h.check("press reaches last row",true,held.is_pressed())
		var clicks: int = host.controller.providers.creation_art.click_submissions
		inv._pane_nodes["rail-carried"].value = 0
		await settle(host)
		pointer.pressed = false
		host.get_viewport().push_input(pointer,true)
		await settle(host)
		h.check("release cannot activate a replacement",true,inv.feedback.is_empty() and host.controller.providers.creation_art.click_submissions == clicks)
		if not inv.feedback.is_empty(): return false
		inv._pane_nodes["rail-carried"].value = limit
		await settle(host)
		if not inv.buttons.has(key(ids.back())): return false
	inv.buttons["mode-equip"].pressed.emit()
	inv.buttons[key(ids.back())].pressed.emit()
	await settle(host)
	var worn: Dictionary = h.item_owner.inspect(h.scope,ids.back())
	h.check("last action equips exact identity",true,worn.ok and worn.record.state.equipped and not inv.buttons.has(key(ids.back())))
	if not worn.ok or not worn.record.state.equipped: return false
	h.check("shrinking the list clamps its range",19*(ceili((count-1)/2.0)-8),int(inv._pane_nodes["rail-carried"].max_value-152))
	if count > 64:
		inv._pane_nodes["rail-carried"].value = 0
		await settle(host)
		if not inv.buttons.has(key(ids[14])): return false
		inv.buttons[key(ids[14])].grab_focus()
		await settle(host)
		for i in 10:
			for down in [true,false]:
				var event := InputEventKey.new()
				event.physical_keycode = KEY_DOWN
				event.keycode = KEY_DOWN
				event.pressed = down
				host.get_viewport().push_input(event)
			await settle(host,2)
		h.check("keyboard crosses pages in the same column",ids[34],inv.selection.get("id"))
		h.check("keyboard scroll follows a newly visible row",true,inv._scrollers.carried.scroll_vertical >= 190)
	if review != null: await review.capacity(h,host,self)
	inv.close()
	await settle(host)
	report.finished = not inv.active()
	if not report.finished: return false
	# Normal starting equipment uses automatic admission. Measure one extra
	# non-stackable weapon after the same list and menu checks in every run.
	report.automatic = {"construct_us":0,"insert_us":0}
	var extra := _grant(h,"dfu-item-113","automatic",report.automatic)
	if not extra.ok: return false
	var size: Dictionary = h.item_owner.collections.entry_count(h.controlled,ctx,ctx.inventory)
	h.check("automatic insertion keeps an individual weapon",true,size.ok and size.count == count+1 and extra.record.quantity == 1 and not seen.has(key(extra.record.id)))
	ids.append(extra.record.id)
	if review != null and not review.stack(h,ctx,ids): return false
	if review != null and count > 64 and not await review.custom_layout(h,host,self): return false
	# Exercise the changed owner branches outside every timing interval.
	return count != 32 or _check_mutations(h,ctx,ids,load_view.actor.kg)

func _check_load(h, ctx: Dictionary, rows: Dictionary, label: String) -> Dictionary:
	if not rows.ok: return rows
	var capacity: RefCounted = h.item_owner.capacity
	var prior: Dictionary = capacity._loads.duplicate(true)
	var projected: Dictionary = capacity.projection(h.controlled,ctx,ctx.inventory)
	if not projected.ok: return projected
	var sum: Dictionary = capacity.total_load(rows.entries,projected.accounting)
	h.check(label+" already published the current load",prior,capacity._loads.duplicate(true))
	h.check(label+" agrees with independent full weight",true,sum.ok and sum.value == projected.load and rows.collection.revision == projected.collection_revision)
	return projected

func _check_mutations(h, ctx: Dictionary, ids: Array, base_kg: int) -> bool:
	var items: RefCounted = h.item_owner
	var c: RefCounted = items.collections
	var owner: RefCounted = h.controlled
	var remote: Dictionary = h.view_context("remote")
	var initial: Dictionary = c.projection(owner,ctx,ctx.inventory)
	var move: Dictionary = h.request("player").merged({"action":"transfer","mode":"no_stack","quantity":1,"id":ids[2],"destination":remote.inventory})
	owner.remote_limit = 1
	owner.admission_sample = {"calls":0,"entries":0,"stale_once":true}
	var stale: Dictionary = c.execute(owner,move)
	h.check("changed admission revision rejects before publication","stale_admission",stale.get("kind"))
	h.check("stale plan leaves player unchanged",true,initial == c.projection(owner,ctx,ctx.inventory))
	if stale.ok: return false
	owner.admission_sample = {"calls":0,"entries":0}
	var moved: Dictionary = c.execute(owner,move)
	if not moved.ok: return false
	h.check("retry returns same committed transfer",true,c.execute(owner,move) == moved)
	h.check("one callback per end, only remote consumes rows",{"calls":2,"entries":1},owner.admission_sample.duplicate())
	c.release_delivery(owner,move)
	var remaining: Dictionary = c.projection(owner,ctx,ctx.inventory)
	var stored: Dictionary = c.projection(owner,remote,remote.inventory)
	if not _check_load(h,ctx,remaining,"removal").ok: return false
	var blocked: Dictionary = move.merged(h.request("player"),true)
	blocked.id = ids[9]
	var rejected: Dictionary = c.execute(owner,blocked)
	h.check("full before and after lists enforce remote limit",["admission_rejected",4],[rejected.get("kind"),owner.admission_sample.entries])
	owner.admission_sample = {}
	var back: Dictionary = h.request("remote").merged({"action":"transfer","mode":"no_stack","quantity":1,"id":ids[2],"destination":ctx.inventory})
	var explicit: Dictionary = back.merged({"mode":"target","target":ids[0]},true)
	h.check("individual weapon still rejects an incompatible target","incompatible",c.execute(owner,explicit).get("kind"))
	var bonus: int = owner.capacity_bonus
	owner.capacity_bonus = -base_kg
	owner.revision += 1
	var overweight: Dictionary = c.execute(owner,back)
	owner.capacity_bonus = bonus
	owner.revision += 1
	h.check("live capacity loss blocks positive intake","admission_rejected",overweight.get("kind"))
	h.check("both rejections preserve ordered contents and revisions",true,remaining == c.projection(owner,ctx,ctx.inventory) and stored == c.projection(owner,remote,remote.inventory))
	if not c.execute(owner,back).ok: return false
	c.release_delivery(owner,back)
	var restored: Dictionary = c.projection(owner,ctx,ctx.inventory)
	h.check("older returning identity regains its numeric position",true,restored.entries.map(func(r): return r.id) == ids)
	if not _check_load(h,ctx,restored,"return").ok: return false
	return _check_stack(h,ctx)

func _check_stack(h, ctx: Dictionary) -> bool:
	var items: RefCounted = h.item_owner
	var owner: RefCounted = h.controlled
	var c: RefCounted = items.collections
	var pending := _deliveries(h)
	var request: Dictionary = h.grant_request("dfu-item-131","player",3)
	var made: Dictionary = items.construct(owner,request)
	if not made.ok: return false
	var insert: Dictionary = h.request().merged({"action":"insert","mode":"no_stack","quantity":3,"id":made.record.id,"destination":ctx.inventory})
	var inserted: Dictionary = c.execute(owner,insert)
	if not inserted.ok: return false
	var wrong: Dictionary = insert.merged({"quantity":2},true)
	h.check("wrong grant acknowledgement rejected",false,items.accept_inventory_grant(owner,request,wrong).ok)
	h.check("both original outcomes are retryable",true,items.construct(owner,request) == made and c.execute(owner,insert) == inserted)
	if not items.accept_inventory_grant(owner,request,insert).ok: return false
	h.check("only matching deliveries released",pending,_deliveries(h))
	var split: Dictionary = h.request().merged({"action":"split","id":made.record.id,"quantity":1})
	if not c.execute(owner,split).ok: return false
	c.release_delivery(owner,split)
	var rows: Dictionary = c.projection(owner,ctx,ctx.inventory)
	if not _check_load(h,ctx,rows,"split").ok: return false
	var last: Dictionary = rows.entries.back()
	h.check("split preserves category and numeric order",true,rows.entries[-2].id == made.record.id and rows.entries[-2].quantity == 2 and last.id.category == "stack" and last.quantity == 1)
	var consume: Dictionary = h.request().merged({"action":"consume","id":last.id,"quantity":1})
	if not c.execute(owner,consume).ok: return false
	c.release_delivery(owner,consume)
	if not _check_load(h,ctx,c.projection(owner,ctx,ctx.inventory),"consume").ok: return false
	var incoming: Dictionary = h.grant_request("dfu-item-131","player",1)
	var one: Dictionary = items.construct(owner,incoming)
	if not one.ok: return false
	var merge: Dictionary = h.request().merged({"action":"insert","mode":"automatic","quantity":1,"id":one.record.id,"destination":ctx.inventory})
	if not c.execute(owner,merge).ok or not items.accept_inventory_grant(owner,incoming,merge).ok: return false
	var survivor: Dictionary = items.inspect(h.scope,made.record.id)
	h.check("automatic stacking retains original arrow identity",true,survivor.ok and survivor.record.quantity == 3 and not items.inspect(h.scope,one.record.id).ok)
	return _check_load(h,ctx,c.projection(owner,ctx,ctx.inventory),"merge").ok
