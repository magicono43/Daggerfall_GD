extends "res://tests/ph_gold_cases.gd"
const Currency = preload("res://scripts/ui/inventory_currency.gd")
## Stock DFU-style presentation over the same physical ITEM records and leases.
func result() -> Dictionary:
	var value := super.result(); value.fixture = "ph-gold-stock-v1"; return value
func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage; classic_root = fixture.classic_source
	if stage.begins_with("equip-"): preload("res://tests/ph_inventory_equip.gd").install(self)
	elif stage not in ["kit-focus","loot-polish"]: preload("res://tests/starting_coins_fixture.gd").source_only(host)
	if stage == "mod-writer": install_stock_mod()
	if stage in ["mod-writer","mod-reader","rows-reader"]: coin_profile = "silver"
	core.saves.terminal.connect(func(r: Dictionary): terminals.append(r.duplicate(true)))
	var started := Time.get_ticks_usec()
	host.controller.select_folder(classic_root)
	observations.prepare_usec = Time.get_ticks_usec()-started
	check("Stock complete composition publishes",true,host.controller.prepared_content.get("ok",false))
	if not host.controller.prepared_content.get("ok",false): observations.failure = host.controller.prepared_content; return result()
	host.controller.continue_to_menu("save"); host.render(); shell.synchronize_startup()
	if stage in ["preview","native-preview"]:
		var expected: Dictionary = Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("gold-expected.json"))).value
		await load_slot(expected.branches.carried.identity)
		check("Stock preview restores actual carried save",true,core.snapshot().ready)
		key(KEY_B,true); await frames(3); key(KEY_B,false); shell.render(); await frames(2)
		if stage == "native-preview":
			check("Stock authored view selects native presentation",false,shell.inventory_view._classic)
			check("Stock native Gold has no balance label or tooltip",true,shell.inventory_view.buttons.gold.text == "Gold" and shell.inventory_view.buttons.gold.tooltip_text.is_empty())
			shell.inventory_view.buttons.gold.mouse_entered.emit()
			check("Stock native Gold hover reaches owner projection",shell.inventory_view.gold_hover_text(),shell.inventory_view._pane_nodes["hover-details"].text)
			await stock_capture("native-gold-hover")
		await pointer_button("gold"); await stock_capture("stock-gold-prompt")
		var surface: Dictionary = shell.inventory_view._quantity_surface
		observations.caption_layout = {"size":surface.caption.size,"minimum":surface.caption.get_minimum_size(),"lines":surface.caption.get_line_count(),"scroll":surface.caption_scroll.size,"line_spacing":surface.caption.get_theme_constant("line_spacing")}
		check("Stock caption fits or exposes scrolling",true,shell.inventory_view._quantity_surface.caption_scroll.size.y <= 88)
		check("Stock zero preview closes without drop",true,shell.inventory_view.submit_quantity_text("0",shell.inventory_view.quantity_draft.prompt).ok)
		await pointer_button("gold")
		check("Stock preview drops four actual coins",true,shell.inventory_view.submit_quantity_text("4",shell.inventory_view.quantity_draft.prompt).ok)
		shell.render(); await frames(2)
		await pointer_button("gold")
		var singular: String = preload("res://scripts/ui/inventory_currency.gd").label(shell.inventory_view,shell.inventory_view.currency_policy().primary,"singular")
		check("Stock single-coin prompt uses authored singular",true,shell.inventory_view._quantity_surface.caption.text.contains(singular))
		check("Stock single-coin hover uses authored singular",true,shell.inventory_view.gold_hover_text().contains(singular))
		await stock_capture("stock-gold-single-prompt")
		check("Stock single-coin preview cancels unchanged",true,shell.inventory_view.submit_quantity_text("0",shell.inventory_view.quantity_draft.prompt).ok)
		return finish_course()
	if stage.ends_with("reader"):
		await gold_reader()
		if shell.windows.top().get("window") == "pause": shell.render(); select_control("Resume"); await frames(3)
		key(KEY_B,true); await frames(3); key(KEY_B,false); shell.render(); await frames(2)
		var view: RefCounted = shell.inventory_view
		check("Stock cold reader opens actual inventory",true,view.active())
		view.category = "misc"; view.refresh(); shell.render(); await frames(2)
		var record: Dictionary = coin_entries(view.context.inventory)[0]
		check("Stock restored cosmetic mode reaches actual rows",stage == "rows-reader",view.buttons.has("item-carried-stack-"+record.id.number))
		check("Stock optional denomination mode survives cold publication","stacks" if stage == "rows-reader" else "balance",view.currency_policy().mode)
		if stage == "rows-reader":
			await pointer_button("gold")
			check("Stock optional rows Gold retains denomination filter",true,view.category == "gold" and view.quantity_draft.is_empty() and view.buttons.has("item-carried-stack-"+record.id.number))
		await close_inventory_gold()
		return finish_course()
	start_scenario(); await wait_entry(); await frames(3)
	check("Stock PH fixture ready",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.failure = core._receipts; return result()
	check("Stock requested primary denomination",coin_profile,shell.inventory_view.currency_policy().primary)
	if stage.begins_with("equip-"):
		await preload("res://tests/ph_inventory_equip.gd").run(self)
		return finish_course()
	if stage == "loot-polish":
		await loot_mode_and_details()
		return finish_course()
	if stage == "kit-focus":
		await starting_gold_focus()
		return finish_course()
	var actor: String = core.enemies._actors.keys()[0]
	if stage == "entry":
		key(KEY_B,true); await frames(3); key(KEY_B,false); shell.render(); await frames(2)
		var ui: RefCounted = shell.inventory_view
		var state: Dictionary = core.items._possessions.duplicate(true)
		await pointer_button("gold")
		check("Stock zero-funds prompt is available",0,ui.quantity_draft.quantity)
		check("Stock zero-funds confirmation closes unchanged",true,ui.submit_quantity_text("0",ui.quantity_draft.prompt).ok)
		check("Stock zero-funds interaction does not mint or place",true,Equal.equal_input(state,core.items._possessions) and core.world.piles.records.is_empty())
		var standalone := preload("res://scripts/av/inventory_art.gd").new()
		standalone.media = host.controller.providers.media
		standalone.play_coin_pickup(host,ui.currency_policy().pickup_sound)
		check("Stock standalone pickup voice has owner",1,standalone._equip_voices.size())
		var voice: WeakRef = standalone._equip_voices[0]
		standalone.dispose(); await frames(2)
		check("Stock standalone pickup releases on art disposal",true,voice.get_ref() == null and standalone.pickup_submissions == 0)
		await close_inventory_gold(); return finish_course()
	await stock_gameplay(actor)
	return finish_course()
func loot_mode_and_details() -> void:
	var view: RefCounted = shell.inventory_view
	key(KEY_B,true); await frames(2); key(KEY_B,false); shell.render(); await frames(2)
	check("Standalone inventory starts in Equip","equip",view.mode)
	await pointer_button("gold")
	var dropped: Dictionary = view.submit_quantity(4)
	check("Loot review creates real four-coin pile",true,dropped.ok)
	if not dropped.ok: return
	shell.render(); await frames(2)
	var gear: Dictionary = core.items.collections._records(view.context.inventory).filter(func(r): return r.profile == "dfu-item-113" and r.material == "steel")[0]
	view.set_mode("remove"); shell.render(); await frames(2)
	check("Loot review deposits ordinary weapon",true,view.activate(view._capture(gear,view.context)).ok)
	await close_inventory_gold()
	key(KEY_S,true); await frames(18); key(KEY_S,false); await frames(3)
	var pile: Dictionary = dropped.pile
	if not await open_target(Vector3(pile.placement[0],pile.placement[1]+0.12,pile.placement[2])): return
	check("Loot entry selects Remove","remove",view.mode)
	var remove: Button = view.buttons["mode-remove"]
	var selected: Texture2D = host.controller.providers.inventory_art.resolve("inventory.selected").texture
	check("Loot Remove renders selected skin",true,remove.get_parent().get_children().any(func(n): return n is TextureRect and n.position == remove.position and n.texture is AtlasTexture and n.texture.atlas == selected))
	await stock_capture("loot-remove-default")
	var coin: Dictionary = coin_entries(pile.container)[0]
	await contextual_gold(view,coin,pile.container)
	if not result().ok: return
	coin = coin_entries(pile.container)[0]
	await pointer_button("mode-equip")
	await hover_loot_button("item-remote-stack-"+coin.id.number)
	var ctrl := InputEventKey.new()
	ctrl.keycode = KEY_CTRL; ctrl.physical_keycode = KEY_CTRL; ctrl.pressed = true
	Input.parse_input_event(ctrl); await frames(2)
	await pointer_button("item-remote-stack-"+coin.id.number)
	ctrl = ctrl.duplicate(); ctrl.pressed = false
	Input.parse_input_event(ctrl); await frames(2)
	check("Ctrl-click opens transfer with Fit",["transfer",true],[view.quantity_draft.get("quantity_action"),view.buttons.has("fitting")])
	if not result().ok: return
	check("Loot partial gold pickup succeeds",true,view.submit_quantity(1).ok)
	shell.render(); await frames(2)
	var remaining: Dictionary = coin_entries(pile.container)[0]
	check("Exact pickup leaves three",["equip",3,147],[view.mode,remaining.quantity,Currency.snapshot(view).quantity])
	check("Loot gold retains current item details",preload("res://scripts/ui/inventory_info.gd").describe(view,remaining,true),view._pane_nodes["hover-details"].text)
	check("Loot gold does not publish hover status",true,view.world_transfer_notice.is_empty())
	await stock_capture("loot-gold-info-after-take")
	await pointer_button("mode-remove")
	await hover_loot_button("item-remote-item-"+gear.id.number)
	await pointer_button("item-remote-item-"+gear.id.number)
	check("Loot ordinary weapon enters carried collection",true,core.items.collections._records(view.context.inventory).any(func(r): return r.id == gear.id))
	check("Loot ordinary pickup keeps status out of details",true,view.world_transfer_notice.is_empty() and not view._pane_nodes["hover-details"].text.contains("taken"))
	await stock_capture("loot-item-info-after-take")
	await pointer_button("item-remote-stack-"+remaining.id.number)
	check("Loot Remove takes remaining gold in one click",150,preload("res://scripts/ui/inventory_currency.gd").snapshot(view).quantity)
	# Return the weapon to the still-open pile and equip its last item.
	var carried: Dictionary = core.items.inspect(view.context.session,gear.id).record
	var deposited: Dictionary = view.activate(view._capture(carried,view.context))
	check("Weapon returns to current ground pile",true,deposited.ok)
	if not deposited.ok: return
	shell.render(); await frames(2)
	await pointer_button("mode-equip")
	var remote: String = "item-remote-item-"+gear.id.number
	check("Deposited weapon is visible",true,view.buttons.has(remote))
	if not view.buttons.has(remote): return
	await pointer_button(remote)
	var equipped: Dictionary = core.items.inspect(view.context.session,gear.id).record
	check("Equip takes the last item without closing the pile",[true,view.context.inventory,true,[]],
		[equipped.state.equipped,equipped.custody.container,view.active(),core.items.collections._records(pile.container)])
	await close_inventory_gold()
	check("Loot empty pile releases normally",true,core.world.piles.records.is_empty())

func contextual_gold(view: RefCounted, coin: Dictionary, container: Dictionary) -> void:
	var id: String = "item-remote-stack-"+coin.id.number
	var items: RefCounted = core.items
	var art: RefCounted = host.controller.providers.inventory_art
	var owner: Object = view.requester.get_ref()
	var worn: Dictionary = view._equipment.duplicate(true)
	var purse: Dictionary = Currency.snapshot(view)
	var serial: int = items.collections._serial
	var cues := [art.pickup_submissions,art.equip_submissions]
	for action: String in ["info","use"]:
		await pointer_button("mode-"+action)
		await pointer_button(id)
		observations["coin_"+action] = view.feedback
		check("Coin "+action+" is informative",true,not view.feedback.is_empty())
		if view.feedback.is_empty(): return
		if action == "info":
			check("Coin Info disclosure",preload("res://scripts/ui/inventory_info.gd").describe(view,coin),view.feedback)
			await stock_capture("loot-coin-info")
		await pointer_button("notice/dismiss")
		check("Dismiss "+action+" returns to grid",[action,"",true],[view.mode,view.feedback,view.buttons[id].has_focus()])
	await pointer_button("mode-equip")
	await quantity_input_checks(coin,true)
	if not result().ok: return
	for ctrl in [false,true]:
		var point: Vector2 = view.buttons[id].get_global_rect().get_center()
		for down in [true,false]:
			var event := InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_RIGHT; event.ctrl_pressed = ctrl; event.pressed = down
			event.position = point; event.global_position = point
			host.get_viewport().push_input(event,true); await frames(3)
		check("Stack shortcut moves, ctrl="+str(ctrl),"transfer",view.quantity_draft.get("quantity_action"))
		if not result().ok: return
		await pointer_button("cancel")
	var cap: Dictionary = items.capacity.projection(owner,view.context,view.context.inventory)
	var ballast: Dictionary = items.collections._records(view.context.inventory).filter(func(r): return r.quantity == 1 and r.kind != "money")[0]
	var live: Dictionary = items._possessions[items._id_key(ballast.id)]
	var previous: int = live.weight_nanokg
	live.weight_nanokg += (cap.capacity-cap.load)*int(cap.accounting.quantum_nanokg)
	items.capacity._loads.clear()
	await pointer_button(id)
	check("Whole Take refused",["You cannot carry any more.",true],[view.feedback,view.quantity_draft.is_empty()])
	await stock_capture("loot-coin-full")
	live.weight_nanokg = previous
	items.capacity._loads.clear()
	if not view.feedback.is_empty(): await pointer_button("notice/dismiss")
	check("Inspect, unsupported Use, cancel and capacity leave custody intact",[purse,[coin],serial,cues[0],cues[1],worn],[Currency.snapshot(view),coin_entries(container),items.collections._serial,art.pickup_submissions,art.equip_submissions,view._equipment])
	if not result().ok: return
	await hover_loot_button(id)
	await stock_capture("loot-equip-before")
	var stale: Dictionary = view._capture(coin,view.context.remote)
	var clicks: int = host.controller.providers.creation_art.click_submissions
	await pointer_button(id)
	var voice: Dictionary = shell.local_audio.voices.get("inventory-coins-"+str(art.pickup_submissions),{})
	observations.coin_playback = [voice.get("started",false),not voice.is_empty() and voice.node.playing]
	var after: Dictionary = Currency.snapshot(view)
	var final_load: Dictionary = items.capacity.projection(owner,view.context,view.context.inventory)
	check("Old row cannot repeat","stale_ui",view.activate(stale).kind)
	check("Four merge into same ID, exact weight and value",[150,1,purse.records[0].id,4,10000000,10000000],
		[after.quantity,after.records.size(),after.records[0].id,(after.quantity-purse.quantity)*coin.money.value,after.weight-purse.weight,(final_load.load-cap.load)*int(cap.accounting.quantum_nanokg)])
	check("Committed once, one click and one pickup",[serial+1,clicks+1,cues[0]+1,cues[1],worn],[items.collections._serial,host.controller.providers.creation_art.click_submissions,art.pickup_submissions,art.equip_submissions,view._equipment])
	check("Refreshed Equip pane",["equip","Took 4.","",[],false,true,true],[view.mode,view.notice,view.feedback,coin_entries(container),view.buttons.has(id),view.selection.is_empty(),view.buttons["filter-equipment"].has_focus()])
	await stock_capture("loot-equip-after")
	# Exercise explicit Fit with space for two, then All in the alternate
	# layout. Only this disposable view's accent changes to select that skin.
	await pointer_button("gold")
	check("Stage four for Fit",true,view.submit_quantity(4).ok)
	shell.render(); await frames(3)
	var row: Dictionary = coin_entries(container)[0]
	live.weight_nanokg += (cap.capacity-cap.load-2)*int(cap.accounting.quantum_nanokg)
	items.capacity._loads.clear()
	view.open_quantity(view._capture(row,view.context.remote)); shell.render(); await frames(3)
	await pointer_button("fitting")
	live.weight_nanokg = previous
	items.capacity._loads.clear()
	check("Explicit Fit reports two moved and two left",[148,2,"Took 2; 2 remain."],[Currency.snapshot(view).quantity,coin_entries(container)[0].quantity,view.feedback])
	if not result().ok: return
	await pointer_button("notice/dismiss")
	var accent: String = view._presentation.accent
	view._presentation.accent = "ffffcc"
	shell.render(); await frames(3)
	row = coin_entries(container)[0]
	view.buttons["item-remote-stack-"+row.id.number].grab_focus()
	await frames(3)
	await pointer_button("quantity")
	check("Alternate layout quantity moves",[false,"transfer"],[view._classic,view.quantity_draft.get("quantity_action")])
	if not result().ok: return
	await pointer_button("all")
	check("Explicit All collects the last two",[150,[],"equip"],[Currency.snapshot(view).quantity,coin_entries(container),view.mode])
	view._presentation.accent = accent
	shell.render(); await frames(3)
	# Recreate the original four-coin input for the partial Take and hover checks.
	await pointer_button("mode-remove")
	await pointer_button("gold")
	check("Return four coins",true,view.submit_quantity(4).ok)
	shell.render(); await frames(3)

func hover_loot_button(id: String) -> void:
	var button: Button = shell.inventory_view.buttons[id]
	var motion := InputEventMouseMotion.new(); motion.position = button.get_global_rect().get_center(); motion.global_position = motion.position
	host.get_viewport().push_input(motion,true); await frames(3)

func starting_gold_focus() -> void:
	var view: RefCounted = shell.inventory_view
	key(KEY_B,true); await frames(2); key(KEY_B,false); shell.render(); await frames(2)
	check("Kit fresh primary coins",150,Currency.snapshot(view).quantity)
	check("Kit retains physical coin mass",375000000,Currency.snapshot(view).weight)
	check("Kit grants no ongoing money intake",["custody"],core.items._contexts[core.provider.get_instance_id()].contexts.player.money.operations)
	check("Kit fresh grant cannot run after entry",false,core.items.money.prepare_fresh_coin(core.provider,core.ticket(),{"id":"starting-gold","profile":"gold","quantity":150},{}).ok)
	await pointer_button("gold")
	for code in [KEY_1,KEY_5]:
		var event := InputEventKey.new(); event.keycode = code; event.unicode = code; event.pressed = true
		host.get_viewport().push_input(event); await frames(1)
		event = event.duplicate(); event.pressed = false; host.get_viewport().push_input(event); await frames(1)
	check("Mouse Gold accepts typed amount","15",view._quantity.text)
	key(KEY_LEFT,true); await frames(1); key(KEY_LEFT,false)
	key(KEY_END,true); await frames(1); key(KEY_END,false)
	check("Mouse amount editing retains mouse modality",false,view.navigation_focus)
	await stock_capture("starting-gold-typed")
	key(KEY_ENTER,true); await frames(3); key(KEY_ENTER,false); shell.render(); await frames(3)
	check("Mouse Enter confirms actual drop",135,Currency.snapshot(view).quantity)
	check("Mouse Enter retains no focus border",true,not view.navigation_focus and view.buttons.gold.get_theme_stylebox("focus") is StyleBoxEmpty)
	await stock_capture("starting-gold-mouse-confirmed")
	view.buttons.gold.grab_focus(); key(KEY_ENTER,true); await frames(3); key(KEY_ENTER,false)
	check("Keyboard Gold retains navigation focus",true,view.navigation_focus and not view.quantity_draft.is_empty())
	key(KEY_ENTER,true); await frames(3); key(KEY_ENTER,false); shell.render(); await frames(2)
	check("Keyboard zero confirmation retains focus border",true,view.navigation_focus and view.buttons.gold.get_theme_stylebox("focus") is StyleBoxFlat)
	view.buttons.gold.grab_focus()
	var pad := InputEventJoypadButton.new(); pad.button_index = JOY_BUTTON_A; pad.pressed = true
	host.get_viewport().push_input(pad); await frames(3); pad = pad.duplicate(); pad.pressed = false; host.get_viewport().push_input(pad); await frames(2)
	check("Controller Gold opens focused prompt",true,view.navigation_focus and not view.quantity_draft.is_empty())
	pad = InputEventJoypadButton.new(); pad.button_index = JOY_BUTTON_B; pad.pressed = true
	host.get_viewport().push_input(pad); await frames(3); pad = pad.duplicate(); pad.pressed = false; host.get_viewport().push_input(pad); await frames(2)
	check("Controller Back closes prompt",true,view.quantity_draft.is_empty() and view.active())
	await close_inventory_gold()
	var saved := await branch("starting kit after drop")
	await load_slot(saved.identity)
	view = shell.inventory_view
	if shell.windows.top().get("window") == "pause": shell.render(); select_control("Resume"); await frames(2)
	key(KEY_B,true); await frames(2); key(KEY_B,false); shell.render(); await frames(2)
	check("Native load restores spent purse without regrant",135,Currency.snapshot(view).quantity)
	await close_inventory_gold(); await return_title()
	if start_scenario("","ph-armor-steel"):
		await wait_entry(); await frames(2)
		check("Kit armor entry ready",true,core.snapshot().ready)
		if not core.snapshot().ready: return
		view = shell.inventory_view
		key(KEY_B,true); await frames(2); key(KEY_B,false); shell.render(); await frames(2)
		check("Kit armor outfit also starts with purse",150,Currency.snapshot(view).quantity)
		check("Kit armor equipment retained",12,core.items.collections._records(view.context.inventory).filter(func(r): return r.kind != "money").size())
		await close_inventory_gold()

func install_stock_mod() -> void:
	var root: String = preload("res://tests/ph_gold_mods.gd").install(self,"mod")
	var package: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("mod.json")))
	package.capabilities.append("data.world-presentation-v1"); package.content.append_array(["currency-view.json","pile.json"])
	write(root.path_join("mod.json"),JSON.stringify(package))
	var Media = preload("res://tests/replacement_fixture.gd")
	var exports: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("exports.json")))
	exports.entries.append(Media.export_entry("coin-cue","coin.wav.bytes","pcm-wav-v1","audio"))
	write(root.path_join("exports.json"),JSON.stringify(exports))
	var targets: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("targets.json")))
	targets.entries.append(Media.target("inventory.coin.pickup","gold.review","coin-cue","audio"))
	write(root.path_join("targets.json"),JSON.stringify(targets))
	var audio := FileAccess.open(root.path_join("coin.wav.bytes"),FileAccess.WRITE)
	audio.store_buffer(FileAccess.get_file_as_bytes("res://content/media/verification/pcm-16-1-22050.wav.bytes")); audio.close()
	patch_file(root.path_join("currency-view.json"),"item.capacity-tender",[{"id":"inventory-currency","value":{"primary":"silver","mode":"balance"}}])
	var pile: Dictionary = stock("av/dropped_loot.json","dropped-loot-216-0")
	pile.frames = [{"kind":"media","provider":"gold.review","key":"silver"}]; pile.size = [0.5,0.3]
	patch_file(root.path_join("pile.json"),"av.world-presentation",[{"id":"mod-loot","value":pile}],"add","catalog")
	package.content.append("pile-choice.json"); write(root.path_join("mod.json"),JSON.stringify(package))
	patch_file(root.path_join("pile-choice.json"),"av.world-presentation",[{"id":"dropped-loot","value":{"variants":["mod-loot"]}}],"patch","catalog")
	patch_file(host.controller.mods.root.path_join("Overrides/pile-size.json"),"av.world-presentation",[{"id":"mod-loot","value":{"size":[0.6,0.4]}}],"patch","catalog")
	host.controller.mods.rescan()
func stock_gameplay(actor: String) -> void:
	var scope: String = core.snapshot().session
	var view: RefCounted = shell.inventory_view
	var art: RefCounted = host.controller.providers.inventory_art
	var branches := {"living":await branch("living")}
	key(KEY_X,true); await frames(2); key(KEY_X,false); await frames(15)
	var dagger: Dictionary = core.items.collections._records(view.context.inventory).filter(func(r: Dictionary): return r.profile == "dfu-item-113" and r.material == "daedric")[0]
	await equip_record(dagger)
	for i in 100:
		if core.enemies._defeated.has(actor): break
		aim_enemy(actor)
		var npc: Dictionary = core.enemies.sensory_actor(scope,actor)
		var pose: Dictionary = core.enemies.placement.sensory_pose(scope,actor,npc.layout_ticket)
		if pose.ok and pose.position.distance_to(shell.placement.snapshot().position) > 1.1:
			key(KEY_W,true); await frames(4); key(KEY_W,false); await frames(2)
		await swipe()
	await settle()
	check("Stock ordinary attacks prepare actual corpse",true,core.enemies._defeated.has(actor))
	if not core.enemies._defeated.has(actor): return
	var remains: Dictionary = core.corpses.access(scope,actor)
	var placed: Dictionary = core.corpses.projection(scope,actor)
	if not await open_target(Vector3(placed.placement.position[0],placed.placement.position[1]+0.04,placed.placement.position[2])): return
	var remote_coin: Dictionary = coin_entries(remains.container)[0]
	check("Stock remote coins visible in equipment category",true,view.buttons.has("item-remote-stack-"+remote_coin.id.number))
	var sounds: int = art.pickup_submissions
	view.open_quantity(view._capture(remote_coin,view.context.remote)); shell.render(); await frames(2)
	check("Stock partial take succeeds",true,view.submit_quantity(5).ok); shell.render(); await frames(2)
	check("Stock pickup submits one clink",sounds+1,art.pickup_submissions)
	check("Stock pickup uses declared audio target",view.currency_policy().pickup_sound,art.last_pickup_target)
	var cue: Dictionary = host.controller.providers.media.resolve(view.currency_policy().pickup_sound,"audio")
	check("Stock real audio resource has frames",true,cue.ok and cue.get("resource",{}).get("frames",0) > 0)
	if stage == "mod-writer": check("Stock installed pickup audio reaches resolver",4,cue.get("resource",{}).get("frames",0))
	check("Stock pickup hides carried primary rows",true,coin_entries(view.context.inventory).all(func(r: Dictionary): return not view.buttons.has("item-carried-stack-"+r.id.number)))
	check("Stock backpack has no balance label",false,view._pane_nodes.has("coin-balance"))
	if stage == "writer":
		var query_start := Time.get_ticks_usec()
		for i in 1000: preload("res://scripts/ui/inventory_currency.gd").snapshot(view)
		observations.currency_queries_1000_usec = Time.get_ticks_usec()-query_start
		observations.adapter_domains = core.items.definitions._adapters.size()
		observations.current_possessions = core.items._possessions.size()
	check("Stock Gold has no tooltip","",view.buttons.gold.tooltip_text)
	view.buttons.gold.mouse_entered.emit()
	check("Stock Gold hover reports actual amount and weight",true,view._pane_nodes["hover-details"].text.contains("5 ") and view._pane_nodes["hover-details"].text.contains("Weight:"))
	await stock_capture("stock-gold-hover")
	view.set_mode("info"); shell.render(); await frames(2)
	remote_coin = coin_entries(remains.container)[0]
	view.activate(view._capture(remote_coin,view.context.remote)); shell.render(); await frames(2)
	check("Stock coin Info reports condition worth and weight",true,view.feedback.contains("Condition: New") and view.feedback.contains("Worth:") and view.feedback.contains("kilograms"))
	if stage == "mod-writer": check("Stock mod literals remain unexpanded",true,view.feedback.contains("%qua {lune}"))
	await stock_capture("stock-remote-info"); view.dismiss_feedback(); shell.render(); await frames(2)
	# Controlled preparation through the real ITEM split request: the hidden balance
	# must debit multiple actual stacks atomically, never just the first row.
	var carried: Dictionary = coin_entries(view.context.inventory)[0]
	var split := {"session":scope,"context":"player","request":"stock-coin-split","action":"split","id":carried.id,"quantity":2}
	check("Stock aggregate fixture uses actual ITEM split",true,core.items.collections.execute(core.provider,split).ok)
	core.items.collections.release_delivery(core.provider,split)
	var before: Dictionary = core.items._possessions.duplicate(true)
	var mode_before: String = view.mode; var category_before: String = view.category
	await pointer_button("gold")
	check("Stock Gold preserves mode and category",[mode_before,category_before],[view.mode,view.category])
	check("Stock Gold immediately opens quantity","gold",view.quantity_draft.get("quantity_action"))
	check("Stock prompt starts at zero","0",view._quantity.text)
	check("Stock prompt aggregates hidden source stacks",5,view.quantity_draft.quantity)
	var old_prompt: String = view.quantity_draft.prompt
	await stock_capture("stock-gold-prompt")
	if stage == "mod-writer":
		var state_before: Dictionary = core.items._possessions.duplicate(true)
		check("Stock non-English currency locale switches",true,host.controller.providers.presentation.switch_locale("fr"))
		shell.render(); await frames(2)
		check("Stock locale changes leave funds intact",true,Equal.equal_input(state_before,core.items._possessions))
		check("Stock localized prompt preserves literal glyphs",true,view._quantity_surface.caption.text.contains("Ω %qua {lune}"))
		await stock_capture("stock-gold-localized-prompt")
		host.controller.providers.presentation.switch_locale("en"); shell.render(); await frames(2)
	check("Stock zero closes without transfer",true,view.submit_quantity_text("0",old_prompt).ok)
	check("Stock zero preserves exact possessions",true,Equal.equal_input(before,core.items._possessions))
	shell.render(); await frames(2); view.buttons.gold.grab_focus()
	key(KEY_ENTER,true); await frames(3); key(KEY_ENTER,false); await frames(3)
	check("Stock keyboard Gold gives editor focus",true,not view.quantity_draft.is_empty() and is_instance_valid(view._quantity) and view._quantity.has_focus())
	key(KEY_ESCAPE,true); await frames(3); key(KEY_ESCAPE,false); await frames(3)
	check("Stock keyboard Back closes only Gold prompt",true,view.quantity_draft.is_empty() and view.active())
	shell.render(); await frames(2); view.buttons.gold.grab_focus()
	var confirm := InputEventJoypadButton.new(); confirm.button_index = JOY_BUTTON_A; confirm.pressed = true
	host.get_viewport().push_input(confirm); await frames(3); confirm = confirm.duplicate(); confirm.pressed = false; host.get_viewport().push_input(confirm); await frames(3)
	check("Stock controller Confirm opens Gold prompt",true,not view.quantity_draft.is_empty())
	var back := InputEventJoypadButton.new(); back.button_index = JOY_BUTTON_B; back.pressed = true
	host.get_viewport().push_input(back); await frames(3); back = back.duplicate(); back.pressed = false; host.get_viewport().push_input(back); await frames(3)
	check("Stock controller Back closes only Gold prompt",true,view.quantity_draft.is_empty() and view.active())
	shell.render(); await frames(2); await pointer_button("gold")
	check("Stock overflow rejects unchanged",false,view.submit_quantity_text("9223372036854775808",view.quantity_draft.prompt).ok)
	check("Stock Gold deposit into existing corpse",true,view.submit_quantity(4).ok); shell.render(); await frames(2)
	check("Stock aggregate debit spans actual stacks",[1,11],[preload("res://scripts/ui/inventory_currency.gd").snapshot(view).quantity,coin_entries(remains.container)[0].quantity])
	check("Stock corpse deposit creates no world pile",true,core.world.piles.records.is_empty())
	var stale: Dictionary = view._capture(coin_entries(view.context.inventory)[0],view.context)
	await pointer_button("gold")
	var held: Dictionary = coin_entries(view.context.inventory)[0]
	# A real owner request changes the hidden selection while the prompt is open.
	var take := {"session":scope,"context":"player","request":"stock-concurrent-coin-deposit","action":"transfer","id":held.id,"quantity":1,"destination":remains.container,"mode":"automatic"}
	check("Stock controlled current owner changes funds",true,core.interactions.transfer(core.provider,take,held.revision).ok)
	before = core.items._possessions.duplicate(true)
	check("Stock stale Gold source rejects unchanged",false,view.submit_quantity(1).ok)
	check("Stock stale Gold leaves current funds intact",true,Equal.equal_input(before,core.items._possessions))
	view.cancel_quantity(); shell.render(); await frames(2)
	view.set_mode("transfer"); shell.render(); await frames(2)
	view.open_quantity(view._capture(coin_entries(remains.container)[0],view.context.remote)); shell.render(); await frames(2)
	check("Stock corpse re-retrieval",true,view.submit_quantity(5).ok)
	check("Stock stale row cannot repeat pickup",false,view.activate(stale).ok)
	await close_inventory_gold(); branches.carried = await branch("carried")
	key(KEY_B,true); await frames(3); key(KEY_B,false); shell.render(); await frames(2)
	await pointer_button("gold")
	var candidate: Dictionary = shell.placement.prepare_ground_pile(core.world,scope)
	check("Stock below-player placement prepares",true,candidate.ok)
	if not candidate.ok: observations.placement = candidate; return
	var obstruction := StaticBody3D.new(); var collision := CollisionShape3D.new(); var box := BoxShape3D.new(); box.size = Vector3(0.4,0.7,0.4)
	collision.shape = box; obstruction.add_child(collision); host.add_child(obstruction)
	obstruction.global_position = Vector3(candidate.position[0],candidate.position[1]+0.2,candidate.position[2]); await frames(2)
	before = core.items._possessions.duplicate(true)
	check("Stock blocked ground drop rejects",false,view.submit_quantity(3).ok)
	check("Stock blocked drop preserves funds and no pile",true,Equal.equal_input(before,core.items._possessions) and core.world.piles.records.is_empty())
	obstruction.free(); await frames(2)
	var dropped: Dictionary = view.submit_quantity(3)
	check("Stock first drop binds its live remote pile",true,dropped.ok and view.context.has("remote") and view.context.remote.inventory == dropped.get("pile",{}).get("container"))
	if not dropped.ok: observations.drop = dropped; return
	check("Stock closed-destination callback cannot acquire new remote","stale_ui",view.activate(stale).get("kind"))
	var pile: Dictionary = dropped.pile
	var pose: Dictionary = shell.placement.snapshot()
	check("Stock pile is directly below original player",true,Vector2(pile.placement[0]-pose.position.x,pile.placement[2]-pose.position.z).length() < 0.01)
	check("Stock pile has retained billboard selection",true,not pile.appearance.is_empty())
	if stage == "mod-writer":
		check("Stock installed pile variant reaches WORLD","mod-loot",pile.appearance)
		check("Stock captured loose billboard geometry wins",[0.6,0.4],core.items.definitions.query("av.world-presentation","catalog","mod-loot").record.value.size)
		var area: Area3D = shell.interaction_targets.instances[pile.id]
		var sprite: Sprite3D = area.find_children("*","Sprite3D",true,false)[0]
		check("Stock installed pile image reaches live sprite",Vector2(16,16),sprite.texture.get_size())
	var gear: Dictionary = core.items.collections._records(view.context.inventory).filter(func(r: Dictionary): return r.profile == "dfu-item-113" and r.material == "steel")[0]
	view.set_mode("remove"); shell.render(); await frames(2)
	check("Stock ordinary item joins current dropped remote",true,view.activate(view._capture(gear,view.context)).ok)
	shell.render(); await frames(2); await pointer_button("gold")
	check("Stock later gold joins same inventory-session remote",true,view.submit_quantity(1).ok)
	check("Stock one session has one mixed pile",true,core.world.piles.records.size() == 1 and core.items.collections._records(pile.container).size() == 2 and coin_entries(pile.container)[0].quantity == 4)
	shell.render(); await frames(2); await stock_capture("stock-remote-dropped")
	await close_inventory_gold(); branches.dropped = await branch("dropped")
	key(KEY_B,true); await frames(3); key(KEY_B,false); shell.render(); await frames(2); await pointer_button("gold")
	var second: Dictionary = view.submit_quantity(1)
	check("Stock new inventory session creates distinct pile",true,second.ok and second.get("pile",{}).get("id") != pile.id and core.world.piles.records.size() == 2)
	if not second.ok: observations.second_drop = second; return
	shell.render(); await frames(2); view.set_mode("transfer"); shell.render(); await frames(2)
	var second_coin: Dictionary = coin_entries(second.pile.container)[0]
	check("Stock new pile pickup",true,view.activate(view._capture(second_coin,view.context.remote)).ok)
	await close_inventory_gold()
	check("Stock empty second pile releases independently",true,core.world.piles.records.size() == 1 and core.world.piles.records.has(pile.id))
	key(KEY_S,true); await frames(18); key(KEY_S,false); await frames(3)
	var point := Vector3(pile.placement[0],pile.placement[1]+0.12,pile.placement[2])
	aim_at(point); await frames(3); await stock_capture("stock-world-pile")
	if not await open_target(point): return
	var ground: Dictionary = coin_entries(pile.container)[0]
	view.set_mode("transfer"); shell.render(); await frames(2)
	view.open_quantity(view._capture(ground,view.context.remote)); shell.render(); await frames(2)
	check("Stock partial world pickup",true,view.submit_quantity(1).ok)
	check("Stock partial world remainder",3,coin_entries(pile.container)[0].quantity)
	await close_inventory_gold()
	var appearance_before: String = core.world.piles.records[pile.id].appearance
	var rng: Dictionary = core.randomness.snapshot()
	shell.interaction_targets.free(); shell.interaction_targets = preload("res://scripts/move/interaction_targets.gd").new(); host.add_child(shell.interaction_targets); shell.interaction_targets.bind(core); shell.interaction_targets.synchronize(); await frames(2)
	check("Stock scene rebind preserves selected sprite",appearance_before,core.world.piles.records[pile.id].appearance)
	check("Stock sprite rebind consumes no gameplay RNG",rng,core.randomness.snapshot())
	if not await open_target(point): return
	view.set_mode("transfer"); shell.render(); await frames(2)
	for record: Dictionary in core.items.collections._records(pile.container):
		check("Stock recover mixed pile "+record.kind,true,view.activate(view._capture(record,view.context.remote)).ok); shell.render(); await frames(2)
	check("Stock active lease retains emptied pile",true,core.world.piles.records.has(pile.id))
	await close_inventory_gold()
	check("Stock empty disposable pile releases",true,core.world.piles.records.is_empty())
	check("Stock final hidden carried quantity conserved",5,preload("res://scripts/ui/inventory_currency.gd").snapshot(view).quantity)
	check("Stock delivered processing work released",true,core.items.collections._receipts.is_empty() and core.interactions._moves.is_empty())
	branches.recovered = await branch("recovered")
	write(sandbox.path_join("gold-expected.json"),Bundle.json_bytes({"branches":branches}).get_string_from_utf8())
	var hold: int = core.gates.acquire("stock-old-ui","",["simulation","input"])
	await load_slot(branches.recovered.identity)
	check("Stock old Gold prompt cannot mutate restored session","stale_prompt",view.submit_quantity(1,false,old_prompt).get("kind"))
	view.gold()
	check("Stock retired Gold handler cannot open another prompt",true,view.quantity_draft.is_empty())
	core.gates.release(hold,"stock-old-ui")
func stock_capture(name_: String) -> void:
	if DisplayServer.get_name() != "headless": await capture(host,name_)
