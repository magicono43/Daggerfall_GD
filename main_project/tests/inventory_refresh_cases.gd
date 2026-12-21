extends RefCounted
## Run at ordinary PH entry or from special-items after acquiring the controlled
## loot. Timings are observations. Work counts and player outcomes are assertions.

func _settle(h, count := 3) -> void:
	for i in count: await h.host.get_tree().process_frame

func run(h) -> bool:
	var inv: RefCounted = h.shell.inventory_view
	var openings := []
	await _settle(h)
	for attempt in 2:
		var before: int = inv._generation
		var start := Time.get_ticks_usec()
		h.key(KEY_B,true)
		h.key(KEY_B,false)
		# Input can reach the session after this frame's draw. Wait for the
		# new surface, never the previous gameplay frame or detached controls.
		for frame in 10:
			if h.rendered: await RenderingServer.frame_post_draw
			else: await h.host.get_tree().process_frame
			if inv._generation > before and inv.active() and is_instance_valid(inv.buttons.get("exit")) and inv.buttons.exit.is_visible_in_tree(): break
		openings.append(Time.get_ticks_usec()-start)
		if not inv.active() or not is_instance_valid(inv.buttons.get("exit")) or not inv.buttons.exit.is_visible_in_tree(): return false
		await _settle(h)
		if not inv.active() or not inv._classic or inv.mode != "equip": return false
		if attempt == 0:
			inv.buttons.exit.pressed.emit()
			await _settle(h)
			if inv.active(): return false
	h.observations.inventory_open = {"rendered":h.rendered,"elapsed_us":openings}
	var generation: int = inv._generation
	await _settle(h,30)
	h.check("idle stock inventory retains its controls",generation,inv._generation)
	if not await measure(h): return false
	# An explicit category change must still replace the actual rows.
	generation = inv._generation
	inv.category = "ingredients"
	inv.set_mode("info")
	await _settle(h)
	h.check("changed category refreshes rows",true,inv._generation > generation and inv.buttons.keys().all(func(key): return not key.begins_with("item-carried-")))
	inv.buttons.exit.pressed.emit()
	await _settle(h)
	return not inv.active()

func measure(h) -> bool:
	var inv: RefCounted = h.shell.inventory_view
	if not inv.active() or not inv._classic or not inv.feedback.is_empty(): return false
	var sound: RefCounted = h.host.controller.providers.creation_art
	var clicks: int = sound.click_submissions
	var generation: int = inv._generation
	var host_generation: int = h.host.render_generation
	var original: Button = inv.buttons["mode-equip"]
	var stale: Callable = original.pressed.get_connections()[0].callable
	var art: RefCounted = h.host.controller.providers.inventory_art
	var normal: Dictionary = art.resolve("inventory.frame")
	var selected: Dictionary = art.resolve("inventory.selected")
	if not normal.ok or not selected.ok: return false
	var modes := {"info":36,"equip":58,"remove":80,"use":103}
	var samples := {"buttons":inv.buttons.size(),"mode_callback_us":[],"mode_to_draw_us":[],"rebuild_us":[]}
	h.observations.inventory_modes = samples
	for action in ["info","use","use","equip","remove","info","remove","use"]:
		var control: Button = inv.buttons.get("mode-"+action)
		if not is_instance_valid(control) or control.disabled: return false
		var start := Time.get_ticks_usec()
		control.pressed.emit()
		samples.mode_callback_us.append(Time.get_ticks_usec()-start)
		if h.rendered:
			await RenderingServer.frame_post_draw
			samples.mode_to_draw_us.append(Time.get_ticks_usec()-start)
		await _settle(h)
		if inv.mode != action or not inv.active(): return false
		for key: String in modes:
			var image: TextureRect = inv._pane_nodes.get("mode-"+key)
			if not is_instance_valid(image) or not image.texture is AtlasTexture: return false
			var crop: AtlasTexture = image.texture
			if crop.region != Rect2(226,modes[key],31,14) or crop.atlas != (selected.texture if key == action else normal.texture): return false
	samples.rebuilds = inv._generation-generation
	samples.host_rebuilds = h.host.render_generation-host_generation
	h.check("mode and repeat presses reuse both surfaces",[0,0,true],[samples.rebuilds,samples.host_rebuilds,original == inv.buttons["mode-equip"]])
	h.check("one click cue per mode selection",8,sound.click_submissions-clicks)
	if h.rendered: await h.capture(h.host,"inventory-use")
	for repeat in 5:
		var start := Time.get_ticks_usec()
		h.shell.render()
		samples.rebuild_us.append(Time.get_ticks_usec()-start)
		await _settle(h)
	h.check("five explicit inventory refreshes",5,inv._generation-generation)
	stale.call()
	h.check("retired control cannot change mode or click",["use",samples.buttons,8],[inv.mode,inv.buttons.size(),sound.click_submissions-clicks])
	return true
