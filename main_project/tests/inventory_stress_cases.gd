extends RefCounted
## Same seed and actions at small and large populations. All measured work
## happens after construction, admission and the independent membership check.
var rendered := false
var report := {"open_us":[],"rebuild_us":[],"mode_us":[],"step_us":[],"jump_us":[]}
var inv: RefCounted

func settle(host: Control, frames := 3) -> void:
	for i in frames: await host.get_tree().process_frame

func key(id: Dictionary) -> String:
	return "item-carried-"+id.category+"-"+id.number

func run(h, host: Control, count: int) -> bool:
	if count < 32 or count > 1000: return false
	# The controlled actor does not supply an active world between openings.
	var pause: int = h.core.gates.acquire_menu_pause("inventory-stress",h.scope,[])
	var ok := await _measure(h,host,count)
	h.core.gates.release(pause,"inventory-stress")
	return ok

func _measure(h, host: Control, count: int) -> bool:
	rendered = DisplayServer.get_name() != "headless"
	h.observations.stress = report
	var started := Time.get_ticks_usec()
	var ids := []
	var seen := {}
	for i in count:
		var granted: Dictionary = h.grant("dfu-item-115" if i%3 == 1 else "dfu-item-113")
		if not granted.ok or granted.record.quantity != 1 or seen.has(key(granted.record.id)):
			report.setup_failure = [i,granted.get("kind","identity")]
			return false
		seen[key(granted.record.id)] = true
		ids.append(granted.record.id)
		if i%50 == 49:
			h.write(h.sandbox.path_join("setup.json"),JSON.stringify({"created":i+1,"elapsed_us":Time.get_ticks_usec()-started}))
			await settle(host,1)
	report.setup_us = Time.get_ticks_usec()-started
	var ctx: Dictionary = h.view_context()
	var rows: Dictionary = h.item_owner.collections.projection(h.controlled,ctx,ctx.inventory)
	if not rows.ok: return false
	report.entries = rows.entries.size()
	var admitted: bool = rows.entries.size() == count and rows.entries.map(func(r): return r.id) == ids and rows.entries.all(func(r): return r.quantity == 1 and r.kind == "weapon")
	h.check("distinct admitted singles in stable order",true,admitted)
	if not admitted: return false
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
	for action in ["info","equip","remove","use","info"]:
		started = Time.get_ticks_usec()
		inv.buttons["mode-"+action].pressed.emit()
		if rendered: await RenderingServer.frame_post_draw
		report.mode_us.append(Time.get_ticks_usec()-started)
		await settle(host,2)
		if inv.mode != action: return false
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
	inv.close()
	await settle(host)
	report.finished = not inv.active()
	return report.finished
