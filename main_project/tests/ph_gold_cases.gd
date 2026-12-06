extends "res://tests/ph_material_cases.gd"
## PH-14 G1: actual Explore PH, stock inventory, current ITEM and native owners.
var gold_serial := 0
var coin_profile := "gold"
func check(id: String, expected: Variant, actual: Variant) -> void:
	super.check(id,expected,actual)
	print("GOLD: ",id," ","PASS" if expected == actual else "FAIL expected="+str(expected)+" actual="+str(actual))
func result() -> Dictionary:
	var value := super.result(); value.fixture = "ph-gold-v1"; return value
func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage; classic_root = fixture.classic_source
	preload("res://tests/starting_coins_fixture.gd").source_only(host)
	if stage == "mod-writer": preload("res://tests/ph_gold_mods.gd").install(self,"mod")
	if stage == "cosmetic-reader":
		coin_profile = "silver"
	if stage in ["gold-only","empty"]: preload("res://tests/ph_gold_mods.gd").install(self,stage)
	if stage.begins_with("mod-"): coin_profile = "silver"
	core.saves.terminal.connect(func(r: Dictionary): terminals.append(r.duplicate(true)))
	var started := Time.get_ticks_usec()
	host.controller.select_folder(classic_root)
	observations.prepare_usec = Time.get_ticks_usec()-started
	check("G1 complete production composition publishes",true,host.controller.prepared_content.get("ok",false))
	if not host.controller.prepared_content.get("ok",false): observations.failure = host.controller.prepared_content; return result()
	host.controller.continue_to_menu("save"); host.render(); shell.synchronize_startup()
	if stage.ends_with("reader"):
		await gold_reader()
		return finish_course()
	if stage == "armor":
		var outfit := host.panel.find_child("FreshEntryOutfit",true,false) as OptionButton
		var choices: Array = [{"id":""}]+core.provider.scenario().record.value.outfits
		var index := choices.find_custom(func(c): return c.id == "ph-armor-steel")
		check("G1 stock armor outfit choice remains available",true,is_instance_valid(outfit) and index >= 0)
		if not is_instance_valid(outfit) or index < 0: return result()
		outfit.select(index); outfit.item_selected.emit(index)
	if stage == "unavailable": core.enemies.faults.money_unavailable = true
	select_control("Explore Privateer's Hold"); await wait_entry(); await frames(4)
	if stage == "unavailable":
		check("G1 missing selected money authority rejects readiness",false,core.snapshot().ready)
		check("G1 missing money authority publishes no partial reward",true,core.items._possessions.is_empty() and core.items.loot._assigned.is_empty())
		check("G1 missing monetary provider reports actual boundary","required_money_provider",core.provider.timings.get("initialization_failure",{}).get("kind"))
		return result()
	check("G1 ordinary Explore PH reveals",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.failure = core._receipts.get(core.last_intent.id,{}); observations.initialization = core.provider.timings; return result()
	observations.entry_timings = core.provider.timings.duplicate(true)
	if stage == "writer":
		var started_query := Time.get_ticks_usec()
		for n in 1000: core.items.money.wallet(core.provider,shell.inventory_view.context,shell.inventory_view.context.inventory)
		observations.carried_wallet_1000_usec = Time.get_ticks_usec()-started_query
		observations.current_adapter_domains = core.items.definitions._adapters.size()
	check("G1 one declared ordinary encounter",1,core.enemies._actors.size())
	var actor: String = core.enemies._actors.keys()[0]
	var s: Dictionary = core.enemies._operations[core.enemies._actors[actor]]
	var entries: Array = core.items.collections._records(s.inventory)
	check("G1 publishes complete selected source",[] if stage == "empty" else ["money"] if stage == "gold-only" else ["ammo","money","weapon"],sorted_kinds(entries))
	var coins: Array = entries.filter(func(r: Dictionary): return r.get("money",{}).get("form") == "coin")
	check("G1 actual assigned gold",0 if stage == "empty" else 12,coins[0].quantity if not coins.is_empty() else 0)
	if not coins.is_empty(): check("G1 live monetary quantity/value/weight are integers",[TYPE_INT,TYPE_INT,TYPE_INT],[typeof(coins[0].quantity),typeof(coins[0].money.value),typeof(coins[0].weight_nanokg)])
	if not coins.is_empty():
		var info: String = preload("res://scripts/ui/inventory_info.gd").describe(shell.inventory_view,coins[0])
		check("G1 current coin Info exposes exact baseline mass",true,info.contains("Weight: 0.0300 kg") and info.contains("0.0025 kg each")) if coin_profile == "gold" else check("G1 current mod Info exposes exact mass",true,info.contains("Weight: 0.0900 kg") and info.contains("0.0075 kg each"))
		check("G1 finer authored mass never displays weightless","0.000000001 kg",preload("res://scripts/ui/inventory_info.gd").coin_weight(1,1))
	check("G1 assigned empty fact",stage == "empty",s.get("loot_result",{}).get("empty"))
	check("G1 source processing released",true,core.items.loot._states.is_empty() and core.items.loot._source_keys.is_empty())
	check("G1 player has no mint authority",false,core.items.money.intake(core.provider,{"session":core.snapshot().session,"context":"player","request":"invalid-ui-mint","sequence":1,"profile":"gold","quantity":1}).ok)
	if stage in ["gold-only","empty"]:
		var branches := {"source":await branch(stage)}
		write(sandbox.path_join("gold-expected.json"),Bundle.json_bytes({"branches":branches}).get_string_from_utf8())
		return finish_course()
	if stage == "armor":
		key(KEY_B,true); await frames(3); key(KEY_B,false); shell.render(); await frames(2)
		var view: RefCounted = shell.inventory_view
		var armor: Array = core.items.collections._records(view.context.inventory).filter(func(r: Dictionary): return r.kind == "armor")
		check("G1 ordinary steel outfit retains eight armor/shield records",8,armor.size())
		view.set_mode("equip"); shell.render(); await frames(2)
		for record: Dictionary in armor:
			check("G1 stock armor equip alongside gold source "+record.profile,true,view.activate(view._capture(record,view.context)).ok)
			shell.render(); await frames(2)
		var equipment: Dictionary = core.items.equipment.projection(core.provider,view.context)
		var doll: Dictionary = host.controller.providers.inventory_art.paperdoll(core,view.context,equipment)
		check("G1 real eight-layer armored doll remains available",true,doll.ok and doll.layers == 8)
		if DisplayServer.get_name() != "headless": await capture(host,"gold-steel-outfit")
		await close_inventory_gold()
		var branches := {"armored":await branch("armored")}
		write(sandbox.path_join("gold-expected.json"),Bundle.json_bytes({"branches":branches}).get_string_from_utf8())
		return finish_course()
	if stage != "entry":
		await gold_gameplay(actor)
	return finish_course()
func sorted_kinds(entries: Array) -> Array:
	var kinds: Array = entries.map(func(r: Dictionary): return r.kind); kinds.sort(); return kinds

func pointer_button(id: String) -> void:
	var button: Button = shell.inventory_view.buttons[id]
	var point: Vector2 = button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new(); motion.position = point; motion.global_position = point
	host.get_viewport().push_input(motion,true); await frames(2)
	var event := InputEventMouseButton.new(); event.button_index = MOUSE_BUTTON_LEFT; event.position = point; event.global_position = point; event.pressed = true
	host.get_viewport().push_input(event,true); await frames(2)
	event = event.duplicate(); event.pressed = false
	host.get_viewport().push_input(event,true); await frames(3); shell.render(); await frames(2)

func quantity_input_checks(record: Dictionary) -> void:
	var ui: RefCounted = shell.inventory_view
	var before: Dictionary = core.items._possessions.duplicate(true)
	for device: String in ["keyboard","controller"]:
		ui.select(ui._capture(record,ui.context)); ui.buttons.gold.grab_focus()
		var event: InputEvent
		if device == "keyboard":
			var keyboard := InputEventKey.new(); keyboard.keycode = KEY_MENU; keyboard.pressed = true; event = keyboard
		else:
			var pad := InputEventJoypadButton.new(); pad.button_index = JOY_BUTTON_X; pad.pressed = true; event = pad
		host.get_viewport().push_input(event); await frames(2); shell.render(); await frames(2)
		check("G1 simulated "+device+" opens stock quantity",true,not ui.quantity_draft.is_empty())
		check("G1 "+device+" quantity owns editor focus",true,is_instance_valid(ui._quantity) and ui._quantity.has_focus())
		check("G1 "+device+" quantity holds simulation",false,core.gates.simulation())
		if device == "keyboard":
			key(KEY_ESCAPE,true); await frames(4); key(KEY_ESCAPE,false)
		else:
			var back := InputEventJoypadButton.new(); back.button_index = JOY_BUTTON_B; back.pressed = true
			host.get_viewport().push_input(back); await frames(4)
			back = back.duplicate(); back.pressed = false; host.get_viewport().push_input(back)
		await frames(3); shell.render(); await frames(2)
		check("G1 "+device+" Back cancels only quantity",true,ui.quantity_draft.is_empty() and ui.active())
		if not ui.quantity_draft.is_empty() or not ui.active(): observations[device+"-back"] = {"top":shell.windows.top(),"draft":ui.quantity_draft,"active":ui.active()}
	check("G1 input cancellation never changes funds",true,Equal.equal_input(before,core.items._possessions))

func aim_enemy(actor: String) -> void:
	var npc: Dictionary = core.enemies.sensory_actor(core.snapshot().session,actor)
	var pose: Dictionary = core.enemies.placement.sensory_pose(core.snapshot().session,actor,npc.layout_ticket)
	if pose.ok: aim_at(pose.position)
func swipe() -> void:
	var event := InputEventMouseButton.new(); event.button_index = MOUSE_BUTTON_RIGHT; event.pressed = true; event.position = host.get_viewport().get_visible_rect().get_center()
	host.get_viewport().push_input(event); await frames(2)
	var gesture := InputEventMouseMotion.new(); gesture.relative = Vector2(0,160); gesture.position = event.position; host.get_viewport().push_input(gesture); await frames(2)
	event = event.duplicate(); event.pressed = false; host.get_viewport().push_input(event); await frames(55)
func settle() -> void:
	for i in 300:
		if core.combat.native_capture().ok and core.player_combat.native_capture().ok and core.movement.native_capture().ok: return
		await frames(1)
func close_inventory_gold() -> void:
	var ui: RefCounted = shell.inventory_view
	if not ui.feedback.is_empty(): ui.dismiss_feedback()
	if not ui.quantity_draft.is_empty(): ui.cancel_quantity()
	ui.close(); shell.render(); await frames(2)
	check("G1 inventory closure releases its modal layers",true,shell.windows.top().get("window") not in ["inventory","inventory-quantity"])
	if shell.windows.top().get("window") in ["inventory","inventory-quantity"]: observations.close_failure = {"top":shell.windows.top(),"layer":ui.layer,"draft":ui.quantity_draft,"feedback":ui.feedback,"active":ui.active()}
func open_target(point: Vector3) -> bool:
	if shell._focus_hold != 0: shell.focus_changed(true)
	shell.interaction_targets.synchronize(); await frames(2); aim_at(point)
	await activate_door()
	shell.render(); await frames(2)
	check("G1 Grab opens actual stock remote pane",true,shell.inventory_view.active())
	if not shell.inventory_view.active(): observations.target_failure = {"ray":core.interactions.target(),"result":core.interactions.last_result,"top":shell.windows.top(),"focus":shell._focus_hold,"gates":core.gates.simulation(),"draft":shell.inventory_view.quantity_draft,"feedback":shell.inventory_view.feedback,"lease":core.interactions._lease}
	return shell.inventory_view.active()
func coin_entries(container: Dictionary) -> Array:
	return core.items.collections._records(container).filter(func(r: Dictionary): return r.get("money",{}).get("form") == "coin")
func gold_state() -> Dictionary:
	var scope: String = core.snapshot().session
	return {"item":core.items.persistence.capture_native_checkpoint(core.provider,scope),"world":core.world.capture_records(core.provider,scope),"npc":core.enemies.persistence.capture_records(core.provider,scope),"corpse":core.corpses.persistence.capture_records(core.provider,scope)}
func branch(name: String) -> Dictionary:
	await settle()
	var identity := await save_named("G1 "+name)
	check("G1 native "+name+" commits",true,not identity.is_empty())
	if identity.is_empty(): return {}
	var state := gold_state()
	for owner: String in state: check("G1 "+name+" captures "+owner,true,state[owner].get("ok",false))
	if shell.save_picker != null and shell.save_picker.active(): shell.save_picker.back()
	if shell.windows.top().get("window") == "pause": shell.render(); select_control("Resume")
	return {"identity":identity,"state":state}
func gold_gameplay(actor: String) -> void:
	var scope: String = core.snapshot().session
	var branches := {"living":await branch("living")}
	check("G1 living branch saved",true,not branches.living.is_empty())
	if branches.living.is_empty(): observations.save_failure = {"terminals":terminals,"core":core.snapshot(),"message":shell.message}; return
	key(KEY_X,true); await frames(2); key(KEY_X,false); await frames(30)
	var dagger: Dictionary = core.items.collections._records(shell.inventory_view.context.inventory).filter(func(r: Dictionary): return r.profile == "dfu-item-113" and r.material == "daedric")[0]
	await equip_record(dagger)
	core.physical.component_settled.connect(func(event: Dictionary):
		if event.target == actor: print("GOLD contact: ",event.component.kind," loss=",event.component.actual_loss))
	for i in 100:
		if core.enemies._defeated.has(actor): break
		aim_enemy(actor)
		var npc: Dictionary = core.enemies.sensory_actor(scope,actor)
		var pose: Dictionary = core.enemies.placement.sensory_pose(scope,actor,npc.layout_ticket)
		if pose.ok and pose.position.distance_to(shell.placement.snapshot().position) > 1.1:
			key(KEY_W,true); await frames(4); key(KEY_W,false); await frames(2)
		await swipe()
	await frames(6); await settle()
	check("G1 stock weapon attacks defeat actual rat",true,core.enemies._defeated.has(actor))
	if not core.enemies._defeated.has(actor): observations.kill = {"player":core.actors.vital_projection(scope,"player"),"enemy":core.actors.vital_projection(scope,actor),"core":core.snapshot(),"message":shell.message}; return
	var remains: Dictionary = core.corpses.access(scope,actor)
	check("G1 actual corpse preparation ready",true,remains.ok)
	if not remains.ok: observations.corpse = core.corpses.projection(scope,actor); return
	var coins: Dictionary = coin_entries(remains.container)[0]
	check("G1 corpse preserves assigned physical count",12,coins.quantity)
	var icon: Dictionary = host.controller.providers.inventory_art.item_icon(coins)
	check("G1 actual denomination icon realizes a texture",true,icon.ok and icon.get("texture") is Texture2D)
	branches.untouched = await branch("untouched")
	var placed: Dictionary = core.corpses.projection(scope,actor)
	if not await open_target(Vector3(placed.placement.position[0],placed.placement.position[1]+0.04,placed.placement.position[2])): return
	var ui: RefCounted = shell.inventory_view
	ui.category = "misc"; ui.refresh(); shell.render(); await frames(2)
	var target: Dictionary = ui._capture(coins,ui.context.remote)
	ui.open_quantity(target); shell.render(); await frames(2)
	check("G1 remote exact quantity takes five",true,ui.submit_quantity(5).ok)
	shell.render(); await frames(2)
	check("G1 partial remainder stays in corpse",7,coin_entries(remains.container)[0].quantity)
	check("G1 carried balance projects actual funds",5,core.items.money.wallet(core.provider,ui.context,ui.context.inventory).counts.get(coin_profile,0))
	if stage == "mod-writer": await mod_consumers(coins)
	ui.set_mode("info"); shell.render(); await frames(2)
	var split_source: Dictionary = coin_entries(ui.context.inventory)[0]
	ui.open_quantity(ui._capture(split_source,ui.context)); shell.render(); await frames(2)
	check("G1 stock quantity splits actual carried coins",true,ui.submit_quantity(2).ok)
	check("G1 split retains denomination and source lineage",true,coin_entries(ui.context.inventory).size() == 2 and coin_entries(ui.context.inventory).all(func(r: Dictionary): return r.money == coins.money and r.origin == coins.origin))
	ui.set_mode("remove"); shell.render(); await frames(2)
	var split_coin: Dictionary = coin_entries(ui.context.inventory).filter(func(r: Dictionary): return r.quantity == 2)[0]
	check("G1 explicit deposit merges compatible corpse coins",true,ui.activate(ui._capture(split_coin,ui.context)).ok)
	check("G1 deposit uses existing pile without minting",9,coin_entries(remains.container)[0].quantity)
	shell.render(); await frames(2)
	ui.open_quantity(ui._capture(coin_entries(remains.container)[0],ui.context.remote)); shell.render(); await frames(2)
	check("G1 exact re-retrieval merges compatible carried coins",true,ui.submit_quantity(2).ok)
	check("G1 split and deposit conserve carried/source quantities",[5,7],[coin_entries(ui.context.inventory)[0].quantity,coin_entries(remains.container)[0].quantity])
	ui.set_mode("transfer"); shell.render(); await frames(2)
	if DisplayServer.get_name() != "headless": await capture(host,"gold-partial-corpse")
	await close_inventory_gold()
	branches.partial = await branch("partial")
	key(KEY_B,true); await frames(2); key(KEY_B,false); await frames(2); shell.render()
	await pointer_button("gold")
	check("G1 pointer activates actual Gold handler","gold",ui.category)
	var carried: Dictionary = coin_entries(ui.context.inventory)[0]
	await quantity_input_checks(carried)
	var item_control: String = "item-carried-"+carried.id.category+"-"+carried.id.number
	await inventory_button(item_control)
	check("G1 Gold opens explicit drop prompt","drop",ui.quantity_draft.get("quantity_action"))
	var before: Dictionary = core.items._possessions.duplicate(true)
	var old_prompt: String = ui.quantity_draft.prompt
	ui.cancel_quantity(); shell.render(); await frames(2)
	check("G1 cancellation leaves original coins",true,Equal.equal_input(before,core.items._possessions))
	check("G1 cancelled prompt cannot mutate",false,ui.submit_quantity(2,false,old_prompt).ok)
	await inventory_button(item_control)
	check("G1 invalid zero drop unchanged",false,ui.submit_quantity_text("0",ui.quantity_draft.prompt).ok)
	check("G1 invalid overflow drop unchanged",false,ui.submit_quantity_text("9223372036854775808",ui.quantity_draft.prompt).ok)
	var candidate: Dictionary = shell.placement.prepare_ground_pile(core.world,scope)
	if candidate.ok:
		var obstruction := StaticBody3D.new(); var collision := CollisionShape3D.new(); var box := BoxShape3D.new(); box.size = Vector3(0.4,0.7,0.4)
		collision.shape = box; obstruction.add_child(collision); host.add_child(obstruction)
		obstruction.global_position = Vector3(candidate.position[0],candidate.position[1]+0.2,candidate.position[2]); await frames(2)
		var funds: Dictionary = core.items._possessions.duplicate(true)
		check("G1 real blocked placement rejects",false,ui.submit_quantity(3).ok)
		check("G1 blocked drop leaves exact funds",true,Equal.equal_input(funds,core.items._possessions))
		obstruction.free(); await frames(2)
	var dropped: Dictionary = ui.submit_quantity(3)
	check("G1 explicit drop commits new reachable pile",true,dropped.ok)
	if not dropped.ok: observations.drop = dropped; observations.placement = shell.placement.prepare_ground_pile(core.world,scope); return
	check("G1 drop leaves exact carried remainder",2,coin_entries(ui.context.inventory)[0].quantity)
	check("G1 new pile stores actual transferred coins",3,coin_entries(dropped.pile.container)[0].quantity)
	shell.render(); await frames(2)
	if DisplayServer.get_name() != "headless": await capture(host,"gold-inventory-after-drop")
	await close_inventory_gold()
	branches.dropped = await branch("dropped")
	if branches.dropped.is_empty(): return
	shell.interaction_targets.synchronize(); await frames(3)
	check("G1 pile visible and targetable",true,shell.interaction_targets.instances.has(dropped.pile.id))
	var p: Array = dropped.pile.placement
	aim_at(Vector3(p[0],p[1]+0.06,p[2])); await frames(2)
	if DisplayServer.get_name() != "headless": await capture(host,"gold-ground-pile")
	if not await open_target(Vector3(p[0],p[1]+0.06,p[2])): return
	ui.category = "misc"; shell.render(); await frames(2)
	var ground: Dictionary = coin_entries(dropped.pile.container)[0]
	ui.open_quantity(ui._capture(ground,ui.context.remote)); shell.render(); await frames(2)
	var retained_target: Dictionary = core.interactions._lease.target.duplicate(true)
	var area: Area3D = shell.interaction_targets.instances[dropped.pile.id]
	core.interactions.unregister(area); area.free(); shell.interaction_targets.instances.erase(dropped.pile.id)
	shell.interaction_targets.synchronize(); await frames(2)
	check("G1 unload/rebind preserves durable nonempty pile",true,core.world.piles.records.has(dropped.pile.id) and coin_entries(dropped.pile.container)[0].quantity == 3)
	check("G1 replaced target rejects old incarnation",false,core.interactions._current(retained_target))
	var unchanged: Dictionary = core.items._possessions.duplicate(true)
	check("G1 stale target quantity cannot acquire funds",false,ui.submit_quantity(1).ok)
	check("G1 stale target rejection preserves funds",true,Equal.equal_input(unchanged,core.items._possessions))
	await close_inventory_gold()
	var rng: Dictionary = core.randomness.snapshot()
	shell.interaction_targets.free()
	shell.interaction_targets = preload("res://scripts/move/interaction_targets.gd").new()
	host.add_child(shell.interaction_targets); shell.interaction_targets.bind(core); shell.interaction_targets.synchronize(); await frames(2)
	check("G1 complete target scene teardown/rebind preserves pile",true,core.world.piles.records.has(dropped.pile.id) and shell.interaction_targets.instances.has(dropped.pile.id))
	check("G1 scene rebind neither mints nor rerolls",rng,core.randomness.snapshot())
	if not await open_target(Vector3(p[0],p[1]+0.06,p[2])): return
	ground = coin_entries(dropped.pile.container)[0]
	ui.open_quantity(ui._capture(ground,ui.context.remote)); shell.render(); await frames(2)
	var access: Dictionary = core.world._state.access.duplicate(true)
	core.world._state.access.permitted = false; core.world._state.access.revision += 1 # Failure-only access change.
	check("G1 actual WORLD access loss rejects pending quantity",false,ui.submit_quantity(1).ok)
	check("G1 access rejection preserves funds",true,Equal.equal_input(unchanged,core.items._possessions))
	core.world._state.access = access
	await close_inventory_gold()
	if not await open_target(Vector3(p[0],p[1]+0.06,p[2])): return
	ground = coin_entries(dropped.pile.container)[0]
	ui.open_quantity(ui._capture(ground,ui.context.remote)); shell.render(); await frames(2)
	check("G1 partial ground recovery",true,ui.submit_quantity(1).ok)
	check("G1 ground remainder remains",2,coin_entries(dropped.pile.container)[0].quantity)
	shell.render(); await frames(2)
	ground = coin_entries(dropped.pile.container)[0]
	check("G1 full ground recovery",true,ui.activate(ui._capture(ground,ui.context.remote)).ok)
	check("G1 active lease retains empty pile",true,core.world.piles.records.has(dropped.pile.id))
	await close_inventory_gold()
	check("G1 closed empty disposable pile releases",false,core.world.piles.records.has(dropped.pile.id))
	check("G1 completed delivery has no retained money history",true,core.items.money._receipts.is_empty() and core.items.money._committed_quotes.is_empty() and core.items.collections._receipts.is_empty() and core.interactions._moves.is_empty())
	branches.recovered = await branch("recovered")
	if await open_target(Vector3(placed.placement.position[0],placed.placement.position[1]+0.04,placed.placement.position[2])):
		ui.category = "all"; shell.render(); await frames(2)
		for entry: Dictionary in core.items.collections._records(remains.container):
			check("G1 exact final corpse retrieval "+entry.kind,true,ui.activate(ui._capture(entry,ui.context.remote)).ok)
			shell.render(); await frames(2)
		await close_inventory_gold()
		check("G1 corpse retains actual empty state",true,core.corpses.projection(scope,actor).empty)
		check("G1 all recovered coins conserve count",12,coin_entries(ui.context.inventory).reduce(func(total: int,r: Dictionary): return total+r.quantity,0))
		branches.empty = await branch("empty")
	write(sandbox.path_join("gold-expected.json"),Bundle.json_bytes({"branches":branches}).get_string_from_utf8())
	var hold: int = core.gates.acquire("g1-stale-ui-native","",["simulation","input"])
	await load_slot(branches.recovered.identity)
	check("G1 same-process native restoration ready",true,core.snapshot().ready)
	check("G1 old-session stock selection cannot act","stale_ui",ui.activate(target).get("kind"))
	check("G1 old-session quantity prompt cannot act","stale_prompt",ui.submit_quantity(1,false,old_prompt).get("kind"))
	core.gates.release(hold,"g1-stale-ui-native")
func gold_reader() -> void:
	var decoded: Dictionary = Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("gold-expected.json")))
	var expected: Variant = decoded.get("value")
	check("G1 independent writer expectations available",true,expected is Dictionary)
	if not expected is Dictionary: return
	for name: String in expected.branches:
		var saved: Dictionary = expected.branches[name]
		if saved.is_empty(): check("G1 writer branch complete "+name,true,false); continue
		var hold: int = core.gates.acquire("g1-native-observation","",["simulation","input"])
		await load_slot(saved.identity)
		check("G1 cold native branch ready "+name,true,core.snapshot().ready)
		if not core.snapshot().ready: observations.load_failure = core._receipts; core.gates.release(hold,"g1-native-observation"); return
		shell.pause(); shell.render()
		var actual := gold_state()
		if stage == "cosmetic-reader":
			var records: Array = core.items._possessions.values().filter(func(r: Dictionary): return r.get("money",{}).get("form") == "coin" and r.quantity > 1)
			check("G1 actual cosmetic override reaches restored coin labels",true,not records.is_empty() and shell.inventory_view._name(records[0]) == "Gold coins")
			check("G1 actual cosmetic override reaches restored coin icon","inventory.coin.gold",core.items.definitions.query("item.capacity-tender","profiles","display-silver").record.value.icon)
		for owner: String in actual:
			var wanted: Dictionary = saved.state[owner].duplicate(true); var current: Dictionary = actual[owner].duplicate(true)
			wanted.erase("revision"); current.erase("revision")
			check("G1 cold exact "+name+" "+owner,true,Equal.equal_input(wanted,current))
			if not Equal.equal_input(wanted,current): observations["mismatch-"+name+"-"+owner] = {"expected":wanted,"actual":current}
		core.gates.release(hold,"g1-native-observation")

func mod_consumers(record: Dictionary) -> void:
	var view: RefCounted = shell.inventory_view
	var defs: RefCounted = core.items.definitions
	check("G1 installed denomination value reaches coins",3,record.money.value)
	check("G1 captured loose weight reaches coins",7500000,record.weight_nanokg)
	check("G1 explicit mod accounting unit","minims",record.money.unit)
	check("G1 actual localized literal name",preload("res://tests/ph_gold_mods.gd").LABEL,view._name(record))
	var info: String = preload("res://scripts/ui/inventory_info.gd").describe(view,record)
	check("G1 inserted percent/braces stay literal",true,info.contains("%qua {lune} kilograms"))
	check("G1 coin Info uses face value",true,info.contains("Unit value: 3 minimes"))
	var icon: Dictionary = host.controller.providers.inventory_art.item_icon(record)
	check("G1 installed icon reaches stock consumer",true,icon.ok and icon.get("pixel_size") == Vector2i(16,16) and icon.get("resolution") == "replacement")
	var display: Dictionary = defs.query("item.capacity-tender","profiles","display-silver")
	check("G1 display remains separate denomination identity","silver",display.record.value.denomination)
	check("G1 captured loose weight attribution","@loose",defs.query("item.capacity-tender","profiles","silver").record.fields.nanokg.provider)
	check("G1 captured loose literal label attribution","@loose",defs.query("text.catalogs","currency","silver_plural").record.winner.provider)
	var before: Dictionary = core.items._possessions.duplicate(true)
	for i in 20: view._name(record); preload("res://scripts/ui/inventory_info.gd").describe(view,record); host.controller.providers.inventory_art.item_icon(record)
	check("G1 repeated cosmetic queries preserve custody/value/weight",true,Equal.equal_input(before,core.items._possessions))
	view.set_mode("info"); shell.render(); await frames(2)
	var english: Dictionary = core.items.inspect(view.context.session,record.id).record
	check("G1 actual Info opens full long denomination label",true,view.activate(view._capture(english,view.context.remote)).ok)
	shell.render(); await frames(2)
	if DisplayServer.get_name() != "headless": await capture(host,"gold-mod-long-info")
	view.dismiss_feedback()
	check("G1 actual text owner switches controlled locale",true,host.controller.providers.presentation.switch_locale("fr"))
	check("G1 locale invalidates coin name cache","Monnaies Ω %qua {lune}",view._name(record))
	view.set_mode("info"); shell.render(); await frames(2)
	var live: Dictionary = core.items.inspect(view.context.session,record.id).record
	check("G1 stock coin Info handler accepts localized name",true,view.activate(view._capture(live,view.context.remote)).ok)
	shell.render(); await frames(2)
	check("G1 stock Info preserves inserted percent/braces",true,view.feedback.contains("Monnaies Ω %qua {lune}"))
	if DisplayServer.get_name() != "headless": await capture(host,"gold-mod-literal-info")
	view.dismiss_feedback(); host.controller.providers.presentation.switch_locale("en"); view.set_mode("transfer"); shell.render(); await frames(2)
	check("G1 locale/cosmetic changes preserve current funds",true,Equal.equal_input(before,core.items._possessions))
