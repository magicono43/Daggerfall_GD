extends "res://tests/magic_selection_cases.gd"
## Selectable PH-27 course using ordinary entry and the stock inventory controls.

func configure(h: Control) -> void:
	host = h; shell = h.session_shell; core = shell.core; sandbox = h.fixture.sandbox; stage = h.fixture.stage
	if stage == "item-use-mod":
		check("package-attested selector staged",true,host.controller.providers.spellbook_views.stage("magic.fixture","1.0.0",book_factory.create).ok)

func result() -> Dictionary:
	var report := super.result()
	report.fixture = "physical-spellbook-v1"; report.stage = stage
	return report

func patch_at(path: String, domain: String, resource: String, entries: Array, operation := "patch") -> void:
	write(host.controller.mods.root.path_join(path),JSON.stringify({"domain":domain,"path":resource,"operation":operation,"entries":entries}))

func install_item_profiles() -> void:
	var root: String = host.controller.mods.root
	var package := manifest("magic.fixture")
	package.content = ["profile.json"]; package.capabilities = ["data.spellbook-profile-v1"]
	write(root.path_join("Mods/Book/mod.json"),JSON.stringify(package))
	patch_at("Mods/Book/profile.json","ui.spellbook","profiles",[{"id":"default","value":{"view":"magic.fixture"}}])
	var construction: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/items/construction.json")).entries
	var baseline: Dictionary = construction.filter(func(row: Dictionary): return row.id == "starter-spellbook")[0].value
	patch_at("Overrides/extra-books.json","item.construction","profiles",[
		{"id":"review-spare-book","value":baseline.merged({"default_action":"open-spellbook"})},
		{"id":"review-disabled-book","value":baseline.merged({"default_action":"none"})}],"add")
	var opening: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry.json")).entries[0].value
	opening.requirements.possessions.supplies.append_array([
		{"id":"spare-book","profile":"review-spare-book"},{"id":"disabled-book","profile":"review-disabled-book"}])
	patch_at("Overrides/book-kit.json","session.scenarios","catalog",[{"id":"privateers-hold-geometry","value":{"requirements":opening.requirements}}])
	patch_at("Overrides/book-access.json",Magic.DOMAIN,"catalog",[{"id":"access","value":{"require_spellbook":false}}])
	host.controller.mods.rescan()
	host.controller.mods.edit("magic.fixture","toggle")

func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage
	if stage == "item-use-mod": install_item_profiles()
	core.saves.terminal.connect(_record_save_terminal)
	host.controller.select_folder(fixture.classic_source)
	check("real content composition available",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok: observations.failure = host.controller.prepared_content; return result()
	host.controller.continue_to_menu("run"); host.render(); shell.synchronize_startup()
	if stage == "item-use-reader":
		await native_reader()
		if core.snapshot().ready: await return_title()
		return result()
	select_control("Explore Privateer's Hold"); await wait_entry(); await frames(4)
	check("ordinary PH ready",true,core.snapshot().ready)
	if not core.snapshot().ready: return result()
	var hold: int = core.gates.acquire("spellbook-check",core.snapshot().session,["simulation"])
	await press(KEY_B)
	if not await setup_inventory(): return result()
	if stage == "item-use-mod": await mod_course()
	elif stage == "item-use-native":
		var book := carried("starter-spellbook")
		if book.is_empty(): return result()
		await click_inventory(item_key(book))
		check("writer opened physical book","spellbook",shell.windows.top().get("window"))
		if not shell.spellbook_view.active(): return result()
		await press(KEY_ESCAPE); await press(KEY_ESCAPE)
		core.gates.release(hold,"spellbook-check")
		var identity := await save_named("After physical spellbook use")
		if not identity.is_empty():
			write(sandbox.path_join("item-use-expected.json"),JSON.stringify({"identity":identity,"book":book,"entries":knowledge()}))
		await return_title()
		return result()
	else: await stock_course(hold)
	core.gates.release(hold,"spellbook-check")
	await return_title()
	check("retirement releases inventory and spellbook views",true,shell.windows.top().is_empty() and not shell.spellbook_view.active() and core.magic._actors.is_empty())
	return result()

func knowledge() -> Array:
	return core.magic.browse(core.snapshot().session,core.player_actor).entries.map(func(entry: Dictionary): return [entry.id,entry.spell])

func carried(profile: String) -> Dictionary:
	var items: Array = core.items.collections._records(shell.inventory_view.context.inventory)
	for item: Dictionary in items:
		if item.profile == profile: return item
	check("carried profile present: "+profile,true,false)
	return {}

func item_key(item: Dictionary, pane := "carried") -> String:
	return "item-"+pane+"-"+item.id.category+"-"+item.id.number

func settle_ui() -> void:
	for i in 3: await host.get_tree().process_frame

func press(code: Key) -> void:
	key(code,true); await settle_ui(); key(code,false); await settle_ui()

func click_control(control: Button) -> void:
	control.grab_focus()
	if DisplayServer.get_name() == "headless": control.pressed.emit()
	else: await pointer(control.get_global_rect().get_center())
	await settle_ui()

func click_inventory(id: String) -> bool:
	var control: Variant = shell.inventory_view.buttons.get(id)
	check("stock inventory control: "+id,true,is_instance_valid(control))
	if not is_instance_valid(control): return false
	await click_control(control)
	return true

func setup_inventory() -> bool:
	check("ordinary inventory active","inventory",shell.windows.top().get("window"))
	if not shell.inventory_view.active(): return false
	if not await click_inventory("filter-misc"): return false
	if not await click_inventory("mode-use"): return false
	check("stock Use mode selected","use",shell.inventory_view.mode)
	return shell.inventory_view.mode == "use"

func pad(button_code: JoyButton, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.device = 77; event.button_index = button_code; event.pressed = pressed
	host.get_viewport().push_input(event,true)
	await frames(2)

func stock_course(hold: int) -> void:
	var scope: String = core.snapshot().session
	var actor: String = core.player_actor
	var inventory: RefCounted = shell.inventory_view
	var book := carried("starter-spellbook")
	if book.is_empty(): return
	var book_key := item_key(book)
	var before := facts()
	var known := knowledge()
	var casting: Dictionary = core.casting.native_state()
	var layer: String = inventory.layer
	var weapon := carried("dfu-item-113")
	if weapon.is_empty(): return
	await click_inventory("filter-equipment")
	await click_inventory(item_key(weapon))
	check("unsupported ordinary item remains in inventory",true,inventory.active() and not inventory.feedback.is_empty())
	await press(KEY_ESCAPE); await click_inventory("filter-misc")
	var control: Button = inventory.buttons.get(book_key)
	check("physical book row exists",true,is_instance_valid(control))
	if not is_instance_valid(control): return
	control.grab_focus()
	var target: Dictionary = inventory.selection.duplicate(true)
	var owner: Object = inventory.requester.get_ref()
	check("explicit unsupported action has no fallback","unsupported_use",core.items.resolve_use(owner,target,"drink").get("kind"))
	check("stale selected revision rejected","stale_item",shell.use_inventory_item(owner,target.merged({"item_revision":-1},true)).get("kind"))
	check("stale session rejected","stale_ui",shell.use_inventory_item(owner,target.merged({"session":"expired"},true)).get("kind"))
	check("foreign requester rejected","stale_session",core.items.resolve_use(RefCounted.new(),target).get("kind"))
	check("policy rejects unqualified physical template","ineligible_spellbook",core.magic.physical_book_access(scope,actor,"dfu-item-113").get("kind"))
	await click_control(control)
	var view: Control = shell.spellbook_view
	check("physical book opens the existing learned selector",true,view.active())
	if not view.active(): return
	check("inventory and book own input/HUD gates",true,not core.gates.gameplay_input() and core.gates.blocked("hud"))
	core.gates.release(hold,"spellbook-check")
	check("selector and inventory each hold simulation",2,core.gates._holds.values().filter(func(gate: Dictionary): return "simulation" in gate.channels).size())
	check("opening preserves pools, practice and clock",before,facts())
	check("opening preserves knowledge",known,knowledge())
	check("opening preserves exact physical record",book,core.items.inspect(scope,book.id).record)
	check("opening does not enter casting",casting,core.casting.native_state())
	check("duplicate activation cannot open a child",false,shell.use_inventory_item(owner,target).ok)
	await shot("physical-book-from-inventory")
	await press(KEY_ESCAPE)
	check("Back returns to same inventory and mode",[layer,"use"],[shell.windows.top().get("id"),inventory.mode])
	check("Back restores originating item focus",true,inventory.buttons.get(book_key) == host.get_viewport().gui_get_focus_owner())
	check("Back keeps inventory paused",false,core.gates.simulation())
	await press(KEY_ENTER)
	check("keyboard confirmation activates stock item",true,view.active())
	if not view.active(): return
	var selected_controller: int = shell.action_input.selected_controller
	shell.action_input._connected[77] = true; shell.action_input.selected_controller = 77
	await pad(JOY_BUTTON_B,true); await pad(JOY_BUTTON_B,false)
	check("controller Back returns to inventory",true,inventory.active())
	await pad(JOY_BUTTON_A,true)
	check("held controller Confirm only opens selector",true,view.active() and view.selected.is_empty() and not core.casting.readied(actor))
	await pad(JOY_BUTTON_A,true); await pad(JOY_BUTTON_A,false)
	if not view.active(): return
	view._list.grab_focus(); await pad(JOY_BUTTON_DPAD_DOWN,true); await pad(JOY_BUTTON_DPAD_DOWN,false)
	check("controller navigates learned entries",false,view.selected.is_empty())
	var fire: String = known.filter(func(entry: Array): return entry[1] == "starter-fire-dart")[0][0]
	view.highlight(fire)
	await pad(JOY_BUTTON_A,true); await pad(JOY_BUTTON_A,false)
	check("Ready returns to gameplay with ranged spell ready",true,shell.windows.top().is_empty() and core.gates.gameplay_input() and core.casting.readied(actor) and not core.casting.casting(actor))
	check("ranged readiness spends no magicka",before.vitals.magicka,core.actors.vital_projection(scope,actor).current.magicka)
	core.casting.cancel(scope,actor,core.casting.ready_context(scope,actor))
	shell.action_input._connected.erase(77); shell.action_input.selected_controller = selected_controller
	await press(KEY_F); check("spellbook hotkey still opens",true,view.active()); await press(KEY_F)
	await press(KEY_N)
	var sheet: Control = shell.character_view
	if sheet.active(): await click_control(sheet.buttons.spellbook)
	check("Character Sheet control still opens",true,view.active()); await press(KEY_ESCAPE)
	check("sheet origin still restored",true,sheet.active())
	await press(KEY_ESCAPE)
	await drop_course(book)

func drop_course(book: Dictionary) -> void:
	await press(KEY_B)
	if not await setup_inventory(): return
	var inventory: RefCounted = shell.inventory_view
	var key_name := item_key(book)
	var control: Button = inventory.buttons.get(key_name)
	if not is_instance_valid(control): return
	control.grab_focus()
	var old_target: Dictionary = inventory.selection.duplicate(true)
	var owner: Object = inventory.requester.get_ref()
	await click_inventory("mode-remove"); await click_inventory(key_name)
	var remote: Dictionary = inventory.context.get("remote",{})
	check("stock Remove creates accessible ground pane",false,remote.is_empty())
	if remote.is_empty(): return
	check("moved/retired selection rejected",false,core.items.resolve_use(owner,old_target).ok)
	var ground: Array = core.items.collections._records(remote.inventory)
	check("ground pane contains the physical book",1,ground.size())
	if ground.size() != 1: return
	await click_inventory("mode-use"); await click_inventory(item_key(ground[0],"remote"))
	check("ground book requests retrieval",true,inventory.feedback.contains("Take this spellbook"))
	await click_inventory("notice/dismiss"); await click_inventory("exit")
	check("closing loot inventory hands back input",true,shell.windows.top().is_empty() and core.gates.gameplay_input())
	var access: Dictionary = core.magic.access(core.snapshot().session,core.player_actor)
	check("dropping last book blocks MAGIC access",false,access.get("allowed",true))
	await press(KEY_F)
	observations.lost_book = {"windows":shell.windows.layers(),"message":shell.message,"access":access}
	var view: Control = shell.spellbook_view
	check("lost book preserves inspectable spells with access blocked",true,view.active() and not view.model.access.allowed and not knowledge().is_empty())
	if view.active():
		view.highlight(knowledge()[1][0]); await press(KEY_ENTER)
		check("refused Ready retains the chosen spell and reason",true,view.active() and view.selected == knowledge()[1][0] and view.notice.contains("spellbook item is required"))
	await press(KEY_ESCAPE)

func mod_course() -> void:
	var inventory: RefCounted = shell.inventory_view
	var starter := carried("starter-spellbook")
	var spare := carried("review-spare-book")
	var disabled := carried("review-disabled-book")
	if starter.is_empty() or spare.is_empty() or disabled.is_empty(): return
	var known := knowledge()
	check("loose learned access policy wins","disabled",core.magic.access(core.snapshot().session,core.player_actor).get("policy"))
	await click_inventory(item_key(disabled))
	check("mod declaration disables the selected copy alone",true,inventory.active() and inventory.feedback.contains("no available use"))
	await press(KEY_ESCAPE)
	await click_inventory(item_key(starter))
	check("physical use follows modded view selection",true,shell.spellbook_view.active() and shell.spellbook_view.get_meta("controlled_factory",false))
	await press(KEY_ESCAPE)
	# Force a runtime factory failure only after real publication and a
	# successful modified view. Switch via the built-in fallback on retry.
	shell.spellbook_view.set_meta("provider","review-force-recreate")
	book_factory.fail_next = true
	await click_inventory(item_key(spare))
	check("replacement failure has scoped recovery","spellbook-view-recovery",shell.windows.top().get("window"))
	select_control("Cancel"); await settle_ui()
	check("recovery Cancel returns to the same inventory",true,inventory.active() and inventory.selection.get("id") == spare.id)
	await click_inventory(item_key(spare))
	check("fallback control present",true,select_control("Use built-in Spellbook for this opening"))
	await frames(3)
	check("fallback reopens exact inventory route using stock selector",true,shell.spellbook_view.active() and shell.spellbook_view.get_meta("provider") == "stock.spellbook-v1")
	check("multiple copies share one knowledge list",known,knowledge())
	await press(KEY_ESCAPE)
	check("fallback Back restores exact spare copy",spare.id,inventory.selection.get("id"))
	var old_copy: Dictionary = inventory.selection.duplicate(true)
	await click_inventory(item_key(spare))
	if shell.windows.top().get("window") != "spellbook-view-recovery":
		check("fresh modded opening retries the chosen provider","spellbook-view-recovery",shell.windows.top().get("window")); return
	# A provider changes custody while the recovery option is displayed. Use
	# the normal WORLD/ITEM drop authority, with no direct fixture state edits.
	var moved: Dictionary = core.world.piles.drop(inventory.requester.get_ref(),{
		"session":old_copy.session,"context":old_copy.context,"id":old_copy.id,
		"request":"review-drop-during-recovery","quantity":spare.quantity},old_copy.item_revision)
	check("ITEM moved the exact selected spare during recovery",true,moved.ok)
	select_control("Use built-in Spellbook for this opening"); await settle_ui()
	check("fallback refuses a changed original source",true,inventory.active() and not inventory.feedback.is_empty())
	check("moved copy cannot substitute a remaining book",false,core.items.resolve_use(inventory.requester.get_ref(),old_copy).ok)
	await click_inventory("notice/dismiss")
	book_factory.fail_next = false
	await click_inventory(item_key(starter))
	check("remaining carried copy can still be used",true,shell.spellbook_view.active())
	await press(KEY_ESCAPE)
	await press(KEY_ESCAPE)

func native_reader() -> void:
	var read: Dictionary = Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("item-use-expected.json")))
	check("writer supplies the expected native identity",true,read.ok)
	if not read.ok: return
	var expected: Dictionary = read.value
	await load_slot(expected.identity)
	check("separate-process restore succeeds",true,core.snapshot().ready)
	if not core.snapshot().ready: return
	check("restore leaves item-use and spellbook transients closed",true,shell.windows.top().is_empty() and not shell.spellbook_view.active() and not core.casting.readied(core.player_actor))
	check("learned entries survive without replay",expected.entries,knowledge())
	await press(KEY_B)
	if not await setup_inventory(): return
	var book := carried("starter-spellbook")
	if book.is_empty(): return
	check("physical identity and quantity survive",[expected.book.id,expected.book.quantity],[book.id,book.quantity])
	await click_inventory(item_key(book))
	check("restored physical book opens via stock control",true,shell.spellbook_view.active())
	await press(KEY_ESCAPE); await press(KEY_ESCAPE)
