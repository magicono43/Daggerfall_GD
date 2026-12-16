extends "res://tests/magic_selection_cases.gd"
## Selectable PH-27 course using ordinary entry and the stock inventory controls.
const RETRY := "Use built-in Spellbook for this opening"
const InventoryInput = preload("res://tests/inventory_input.gd")
var views := ReplacementFactory.new()

class ReplacementBook:
	extends "res://scripts/ui/spellbook_view.gd"
	var reject := false
	func open() -> Dictionary:
		var opened := super.open()
		if not opened.ok: return opened
		if reject: return {"ok":false,"kind":"unsupported_origin"}
		notice = "Replacement selector"
		set_ink(_notice,notice)
		return opened

class ReplacementFactory:
	extends RefCounted
	var fail_create := false
	var fail_open := false
	var latest: WeakRef
	func create() -> Control:
		if fail_create: return null
		var view := ReplacementBook.new()
		view.reject = fail_open
		latest = weakref(view)
		return view
	func inventory(game: RefCounted) -> RefCounted:
		return BookInventory.new(game)

# Independent inventory-view-v1 provider. No stock activation guard or optional
# feedback_message. Keep each button's original submission callable for replay.
class BookInventory:
	extends RefCounted
	var shell: RefCounted
	var requester: WeakRef
	var context := {}
	var layer := ""
	var rows := {}
	var last := {}
	func _init(game: RefCounted) -> void:
		shell = game
		shell.core.retiring.connect(retire)
	func bind(owner: Object, value: Dictionary) -> Dictionary:
		return install(owner,value,shell.core.items.equipment.projection(owner,value))
	func bind_native(owner: Object, value: Dictionary, packet: Dictionary) -> Dictionary:
		return install(owner,value,shell.core.items.equipment.native_view(owner,value,packet))
	func install(owner: Object, value: Dictionary, checked: Dictionary) -> Dictionary:
		if not checked.ok: return checked
		requester = weakref(owner)
		context = value.duplicate(true)
		return {"ok":true}
	func open() -> Dictionary:
		var opened: Dictionary = shell.windows.open("inventory",context.session)
		layer = opened.get("id","")
		return {"ok":not layer.is_empty()}
	func active() -> bool: return not layer.is_empty() and shell.windows.top().get("id") == layer
	func render() -> void:
		rows.clear()
		var read: Dictionary = shell.core.items.collections.projection(requester.get_ref(),context,context.inventory)
		if not read.ok: return
		for item: Dictionary in read.entries:
			if item.kind != "spellbook": continue
			var target := {"layer":layer,"session":context.session,"actor":context.actor,"inventory":context.inventory,
				"context":context.context,"id":item.id,"item_revision":item.revision,
				"render_generation":shell.host.render_generation,"window_generation":shell.windows.context_generation}
			rows[item.profile] = submit.bind(target)
			shell.host.button("Use "+item.profile,rows[item.profile])
	func submit(target: Dictionary) -> Dictionary:
		last = shell.use_inventory_item(requester.get_ref(),target)
		return last
	func render_quantity() -> void: pass
	func cancel_quantity() -> void: pass
	func close() -> void:
		if active(): shell.windows.close(layer)
		layer = ""
		rows.clear()
	func retire(scope: String) -> void:
		if scope == context.get("session"):
			layer = ""
			rows.clear()
			context.clear()
			last.clear()
	func dispose() -> void:
		shell.core.retiring.disconnect(retire)
		rows.clear()
		shell = null

func configure(h: Control) -> void:
	host = h; shell = h.session_shell; core = shell.core; sandbox = h.fixture.sandbox; stage = h.fixture.stage
	if stage in ["item-use-mod","item-use-replacement"]:
		check("package-attested selector staged",true,host.controller.providers.spellbook_views.stage("magic.fixture","1.0.0",views.create).ok)
	if stage == "item-use-replacement":
		check("package-attested Inventory staged",true,host.controller.providers.stage_inventory_view("magic.fixture","1.0.0",views.inventory).ok)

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
	if stage == "item-use-replacement":
		package.content.append("inventory.json")
		package.capabilities.append("data.item-equipment-v1")
		patch_at("Mods/Book/inventory.json","item.equipment","profiles",[{"id":"stock-view","value":{"provider":"magic.fixture"}}])
	write(root.path_join("Mods/Book/mod.json"),JSON.stringify(package))
	var labels: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/ui/spellbook.json")).entries[0].value.labels
	labels.exit = "Leave"
	patch_at("Mods/Book/profile.json","ui.spellbook","profiles",[{"id":"default","value":{"view":"magic.fixture","labels":labels}}])
	var construction: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/items/construction.json")).entries
	var baseline: Dictionary = construction.filter(func(row: Dictionary): return row.id == "starter-spellbook")[0].value
	patch_at("Overrides/extra-books.json","item.construction","profiles",[
		{"id":"review-spare-book","value":baseline.merged({"default_action":"open-spellbook"})},
		{"id":"review-other-book","value":baseline.merged({"template":"dfu-item-141"},true)},
		{"id":"review-disabled-book","value":baseline.merged({"default_action":"none"})}],"add")
	var opening: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry.json")).entries[0].value
	opening.requirements.possessions.supplies.append_array([
		{"id":"spare-book","profile":"review-spare-book"},{"id":"disabled-book","profile":"review-disabled-book"},
		{"id":"other-book","profile":"review-other-book"}])
	patch_at("Overrides/book-kit.json","session.scenarios","catalog",[{"id":"privateers-hold-geometry","value":{"requirements":opening.requirements}}])
	if stage == "item-use-mod":
		patch_at("Overrides/book-access.json",Magic.DOMAIN,"catalog",[{"id":"access","value":{"require_spellbook":false}}])
		# Expose enough real rows to scroll without changing the matched stock control.
		patch_at("Overrides/book-grid.json","item.equipment","profiles",[{"id":"stock-view","value":{
			"inventory":{"hide_equipped":false,"show_all":true,"default_category":"equipment"}}}])
	host.controller.mods.rescan()
	host.controller.mods.edit("magic.fixture","toggle")

func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage
	if stage in ["item-use-mod","item-use-replacement"]: install_item_profiles()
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
	if not core.snapshot().ready:
		observations.entry_failure = shell.message
		return result()
	var hold: int = core.gates.acquire("spellbook-check",core.snapshot().session,["simulation"])
	if not await InventoryInput.prepare(self,host): return result()
	await press(KEY_B)
	if shell.windows.top().get("window") != "inventory":
		observations.failed_open = {"input":InventoryInput.snapshot(host),"reason":shell.message}
	elif fixture.get("check_focus",false):
		await InventoryInput.check_open_menu(self,host)
	if stage == "item-use-replacement":
		await replacement_course()
		if core.snapshot().ready: await retire_opening()
		return result()
	if not await setup_inventory(): return result()
	if stage == "item-use-opening":
		await opening_course()
		if core.snapshot().ready: await retire_opening()
		return result()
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
	if core.snapshot().ready:
		core.gates.release(hold,"spellbook-check")
		await return_title()
	check("retirement releases inventory and spellbook views",true,shell.windows.top().is_empty() and not shell.spellbook_view.active() and core.magic._actors.is_empty())
	return result()

func knowledge() -> Array:
	return core.magic.browse(core.snapshot().session,core.player_actor).entries.map(func(entry: Dictionary): return [entry.id,entry.spell])

func retire_opening() -> void:
	shell.request("return")
	await wait_entry()
	confirm_discard()
	await wait_entry()
	await settle_ui()
	check("live retirement releases layers, gates and selector",true,shell.windows.layers().is_empty() and not shell.spellbook_view.active() and shell.spellbook_view.layer.is_empty() and core.magic._actors.is_empty() and core.gates._holds.values().all(func(g: Dictionary): return g.scope.is_empty()))

func opening_facts(book: Dictionary) -> Array:
	return [facts(),knowledge(),core.casting.native_state(),core.items.inspect(core.snapshot().session,book.id).record]

# Bounded work counts. Sample the synchronous invalidation separately from a
# repaint, and compare selector generations before close (clear also bumps it).
func opening_work(book: Dictionary) -> bool:
	var inv: RefCounted = shell.inventory_view
	var view: Control = shell.spellbook_view
	var before := opening_facts(book)
	var idle: int = inv._generation
	await settle_ui()
	var work := {"carried":core.items.collections._records(inv.context.inventory).size(),"learned":before[1].size(),"idle_delta":inv._generation-idle}
	observations.work = work
	check("inventory idle for three frames",0,work.idle_delta)
	for route in ["use","hotkey","repeat"]:
		var physical: bool = route != "hotkey"
		if not physical: await press(KEY_ESCAPE)
		elif route == "repeat":
			await press(KEY_B)
			if not await setup_inventory(): return false
		var start: int = view._generation
		var original: int = inv._generation
		var submit := original
		if physical:
			var row: Button = inv.buttons.get(item_key(book))
			check(route+" has carried row",true,is_instance_valid(row))
			if not is_instance_valid(row): return false
			row.grab_focus()
			row.pressed.emit()
			submit = inv._generation
			await settle_ui()
		else: await press(KEY_F)
		check(route+" opened",true,view.active())
		if not view.active(): return false
		var sample := {"selector":view._generation-start,"rows":view._rows.size(),"slots":view._quotes.size(),"invalidated":submit-original,"covered":inv._generation-submit}
		work[route] = sample
		check(route+" builds once, no hidden redraw",[1,work.learned,work.learned,int(physical),0],sample.values())
		if route == "use":
			var list: ItemList = view._list
			var rows: Array = view._rows # rebuild_rows replaces this array, even on the same list.
			var previous: float = view._poll
			var polls := 0
			for i in 40:
				await host.get_tree().process_frame
				if view._poll < previous: polls += 1
				previous = view._poll
			work.visible = {"frames":40,"poll_resets":polls,"selector":view._generation-start-sample.selector,
				"inventory":inv._generation-submit,"same_rows":is_same(rows,view._rows)}
			check("live polling keeps the same list and both generations",true,polls > 0 and view._list == list and work.visible.same_rows and work.visible.selector == 0 and work.visible.inventory == 0)
		check(route+" preserves owner facts",true,before == opening_facts(book))
		await press(KEY_ESCAPE)
		sample.back = inv._generation-submit
		check(route+" Back repaint count",int(physical),sample.back)
		if physical: check(route+" restores focus",true,inv.active() and host.get_viewport().gui_get_focus_owner() == inv.buttons.get(item_key(book)))
		else:
			check("hotkey Back leaves no window",true,shell.windows.top().is_empty())
			if not shell.windows.top().is_empty(): return false
	return inv.active()

func opening_course() -> void:
	var inv: RefCounted = shell.inventory_view
	var book := carried("starter-spellbook")
	if book.is_empty() or not await opening_work(book): return
	var same: Dictionary = inv.selection.duplicate(true)
	check("current Misc Use selection",[book.id,"misc","use",true],[same.get("id"),inv.category,inv.mode,inv._current(same)])
	if not inv._current(same) or same.id != book.id: return
	var before := opening_facts(book)
	var layers: Array = shell.windows.layers()
	var holds: Dictionary = core.gates._holds.duplicate(true)
	var scroll: int = inv._scrollers.carried.scroll_vertical
	var trial := {"calls":0}
	var observe := func() -> void:
		if trial.calls > 0: return
		trial.calls += 1
		trial.inner = inv.activate(same)
	core.gates.changed.connect(observe)
	trial.outer = inv.activate(same)
	core.gates.changed.disconnect(observe)
	trial.added = [shell.windows.layers().size()-layers.size(),core.gates._holds.size()-holds.size()]
	observations.reentry = trial
	check("only the outer activation succeeds",[1,true,false],[trial.calls,trial.outer.ok,trial.get("inner",{}).get("ok")])
	check("one child and one additional hold",[1,1],trial.added)
	if not shell.spellbook_view.active(): return
	await press(KEY_ESCAPE)
	trial.after_back = [shell.windows.layers().size()-layers.size(),core.gates._holds.size()-holds.size()]
	check("one Back restores original layer and holds",true,inv.active() and shell.windows.layers() == layers and core.gates._holds == holds)
	if not inv.active(): return
	check("same focused row and scroll after Back",true,host.get_viewport().gui_get_focus_owner() == inv.buttons.get(item_key(book)) and inv._scrollers.carried.scroll_vertical == scroll)
	check("opening has no gameplay effect",true,before == opening_facts(book))
	var cover := func() -> void:
		shell.windows.open("message",same.session,{"text":"Independent window"})
	shell.windows.changed.connect(cover,CONNECT_ONE_SHOT)
	var interrupted: Dictionary = inv.activate(inv.selection.duplicate(true))
	check("publication interruption preserves the independent window",true,not interrupted.ok and shell.windows.top().get("window") == "message" and shell.windows.layers().size() == layers.size()+1 and core.gates._holds.size() == holds.size()+1 and shell.spellbook_view.layer.is_empty())
	await press(KEY_ESCAPE)
	if not inv.active(): return
	var interrupt := func() -> void: inv.close()
	core.gates.changed.connect(interrupt,CONNECT_ONE_SHOT)
	var cancelled: Dictionary = inv.activate(inv.selection.duplicate(true))
	await settle_ui()
	check("closing origin during acquisition cancels only its child",true,not cancelled.ok and shell.windows.top().is_empty() and core.gates._holds.size() == holds.size()-1)
	if not shell.windows.top().is_empty(): return
	await press(KEY_B)
	if not await setup_inventory(): return
	await click_inventory(item_key(book))
	check("fresh reopen after interruption",true,shell.spellbook_view.active())
	if not shell.spellbook_view.active(): return
	var late: Dictionary = inv.selection.duplicate(true)
	await retire_opening()
	check("retired row cannot reopen",false,inv.activate(late).ok)
	check("retired scope stays closed",true,shell.windows.layers().is_empty())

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
	var refusal: Dictionary = core.items.resolve_use(inventory.requester.get_ref(),inventory.selection)
	check("unsupported ordinary item reaches ITEM","unsupported_use",refusal.get("kind"))
	check("unsupported ordinary item remains in inventory",true,inventory.active() and inventory.feedback == refusal.get("reason") and inventory.feedback.contains("no available use action"))
	check("unsupported Use notice blocks input",true,inventory.buttons["mode-equip"].disabled and not core.gates.gameplay_input())
	if not await click_inventory("notice/dismiss"): return
	check("dismissal restores inventory and leaves exact item",true,inventory.active() and inventory.feedback.is_empty() and not inventory.buttons["mode-equip"].disabled and core.items.inspect(scope,weapon.id).record == weapon)
	await click_inventory("filter-misc")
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
	check("expired stock row rejected by view","stale_ui",inventory.activate(target).get("kind"))
	check("expired stock row rejected at shell","stale_ui",shell.use_inventory_item(owner,target).get("kind"))
	var painted: Dictionary = inventory.selection.duplicate(true)
	shell.render()
	await settle_ui()
	check("repaint retires shell callbacks","stale_ui",shell.use_inventory_item(owner,painted).get("kind"))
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
	if not sheet.active(): return
	await click_control(sheet.buttons.inventory)
	if not await setup_inventory(): return
	await click_inventory(book_key)
	check("Sheet Inventory opens selector",true,view.active())
	if not view.active(): return
	view.highlight(known.filter(func(entry: Array): return entry[1] == "starter-open")[0][0])
	await press(KEY_ENTER)
	check("Inventory Use hands off the aimed Open prompt","Cast at a locked door.",shell.gameplay_hud.notices.announcement.get("text"))
	check("Ready unwinds Sheet and Inventory to gameplay",true,shell.windows.layers().is_empty() and core.gates.gameplay_input() and core.casting.readied(actor) and not core.casting.casting(actor))
	core.casting.cancel(scope,actor,core.casting.ready_context(scope,actor))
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

func choose(label: String) -> bool:
	var control := button(label)
	check("visible control: "+label,true,is_instance_valid(control) and control.is_visible_in_tree())
	if not is_instance_valid(control) or not control.is_visible_in_tree(): return false
	await click_control(control)
	return true

func label_count(fragment: String) -> int:
	var count := 0
	for label: Label in host.panel.find_children("*","Label",true,false):
		if label.is_visible_in_tree() and fragment in label.text: count += 1
	return count

func check_recovery(holds: int) -> bool:
	var top: Dictionary = shell.windows.top()
	check("replacement offers one scoped recovery","spellbook-view-recovery",top.get("window"))
	if top.get("window") != "spellbook-view-recovery": return false
	check("one recovery hold and no partial selector",true,core.gates._holds.size() == holds+1 and not shell.spellbook_view.active())
	check("identifies failing window and provider",true,label_count("Spellbook") == 1 and label_count("magic.fixture") == 1)
	return true

func replacement_course() -> void:
	var inv: RefCounted = shell.inventory_view
	check("real replacement inventory without local notices",true,inv is BookInventory and inv.active() and not inv.has_method("feedback_message"))
	if not inv is BookInventory or not inv.active(): return
	var book := carried("starter-spellbook")
	var other := carried("review-other-book")
	var spare := carried("review-spare-book")
	if book.is_empty() or other.is_empty() or spare.is_empty(): return
	var origin: String = inv.layer
	var owner: Object = inv.requester.get_ref()
	var holds: int = core.gates._holds.size()
	var plan: Dictionary = host.controller.mods.selection()
	check("two distinct carried templates",true,book.definition.record != other.definition.record and core.magic.access(core.snapshot().session,core.player_actor).allowed)
	if not await choose("Use review-other-book"): return
	check("another eligible book cannot qualify selected template","ineligible_spellbook",inv.last.get("kind"))
	check("MAGIC refusal leaves origin, no recovery",true,inv.active() and core.gates._holds.size() == holds)
	if not await choose("Use review-disabled-book"): return
	check("ITEM refusal stays separate","unsupported_use",inv.last.get("kind"))
	var late: Callable = inv.rows["starter-spellbook"]
	if not await choose("Use starter-spellbook"): return
	var view: Control = shell.spellbook_view
	check("replacement presents visible label edit",true,view is ReplacementBook and view.active() and view.buttons.exit.get_meta("accessible_label") == "Leave" and view.notice == "Replacement selector")
	if not view.active(): return
	await shot("replacement-edit")
	await click_control(view.buttons.exit)
	var stale: Dictionary = late.call()
	check("replacement row after Back is stale","stale_ui",stale.get("kind"))
	if stale.ok: await press(KEY_ESCAPE)
	late = inv.rows["starter-spellbook"]
	shell.render()
	await settle_ui()
	stale = late.call()
	check("replacement row after repaint is stale","stale_ui",stale.get("kind"))
	if stale.ok: await press(KEY_ESCAPE)
	views.fail_create = true
	if not await choose("Use starter-spellbook") or not check_recovery(holds): return
	var cancelled: Dictionary = shell.windows.top()
	if not await choose("Cancel"): return
	check("Cancel releases recovery",true,inv.active() and inv.layer == origin and core.gates._holds.size() == holds)
	if not await choose("Use starter-spellbook") or not check_recovery(holds): return
	shell._recover_spellbook(cancelled.id)
	check("late retry cannot act on newer recovery","spellbook-view-recovery",shell.windows.top().get("window"))
	var trial := {}
	var nested := func() -> void:
		if trial.is_empty(): trial.result = late.call()
	core.gates.changed.connect(nested)
	var retried := await choose(RETRY)
	core.gates.changed.disconnect(nested)
	if not retried: return
	check("recovery release rejects synchronous nested Use","opening",trial.get("result",{}).get("kind"))
	view = shell.spellbook_view
	check("explicit retry opens stock",true,view.active() and view.get_meta("provider") == "stock.spellbook-v1")
	if not view.active(): return
	check("stock opening excludes targeted edit","Exit",view.buttons.exit.get_meta("accessible_label"))
	await shot("replacement-fallback")
	await click_control(view.buttons.exit)
	check("fallback preserves locked load order",plan,host.controller.mods.selection())
	views.fail_create = false
	if not await choose("Use starter-spellbook"): return
	check("fresh opening restores edited provider",true,shell.spellbook_view is ReplacementBook and shell.spellbook_view.active() and shell.spellbook_view.buttons.exit.get_meta("accessible_label") == "Leave")
	await press(KEY_ESCAPE)
	views.fail_create = true
	if not await choose("Use review-spare-book") or not check_recovery(holds): return
	var packet: Dictionary = shell.windows.top().data.item_use
	check("retry holds only exact owner and layer facts",true,packet.size() == 8 and packet.id == spare.id and packet.template == spare.definition.record and packet.item_revision == spare.revision and packet.actor == core.player_actor and packet.layer == origin and packet.inventory == inv.context.inventory and packet.session == inv.context.session and packet.context == inv.context.context)
	var dropped: Dictionary = core.world.piles.drop(owner,{"session":packet.session,"context":packet.context,
		"id":packet.id,"request":"replacement-drop","quantity":spare.quantity},packet.item_revision)
	check("move selected source during recovery",true,dropped.ok)
	if not dropped.ok or not await choose(RETRY): return
	var reason: String = core.items.resolve_use(owner,packet).get("reason","")
	check("one visible stale refusal without optional feedback",true,not reason.is_empty() and label_count(reason) == 1 and shell.windows.top().get("window") == "message")
	if shell.windows.top().get("window") == "message":
		await shot("replacement-refusal")
		if not await choose("OK"): return
	check("dismissal leaves original inventory",true,inv.active() and core.gates._holds.size() == holds)
	await press(KEY_ESCAPE)
	await press(KEY_ESCAPE)
	check("Pause cannot replay refusal",true,shell.windows.top().get("window") == "pause" and label_count(reason) == 0 and shell.message != reason)
	await press(KEY_ESCAPE)
	await press(KEY_N)
	var sheet: Control = shell.character_view
	check("Sheet ready for provider recovery",true,sheet.active())
	if not sheet.active(): return
	await click_control(sheet.buttons.spellbook)
	if not check_recovery(holds): return
	if not await choose(RETRY): return
	check("Sheet recovery reaches stock selector",true,shell.spellbook_view.active() and shell.spellbook_view.buttons.exit.get_meta("accessible_label") == "Exit")
	await press(KEY_ESCAPE)
	check("Back returns to Sheet without a second error",true,sheet.active() and not is_instance_valid(sheet._popup))
	await press(KEY_ESCAPE)
	await press(KEY_F)
	if not check_recovery(holds-1): return
	if not await choose("Cancel"): return
	check("F recovery Cancel restores gameplay without a second error",true,shell.message.is_empty() and core.gates.gameplay_input() and shell.windows.top().is_empty())
	await press(KEY_B)
	check("Inventory still usable after cancelled F",true,inv.active())
	if not inv.active(): return
	views.fail_create = false
	views.fail_open = true
	if not await choose("Use starter-spellbook"): return
	check("failed open releases partial view",true,views.latest.get_ref() == null)
	if not check_recovery(holds): return
	await shot("replacement-recovery")
	if not await choose(RETRY): return
	check("failed open also supports explicit clean retry",true,shell.spellbook_view.active() and shell.spellbook_view.buttons.exit.get_meta("accessible_label") == "Exit")
	await press(KEY_ESCAPE)
	if not await choose("Use starter-spellbook") or not check_recovery(holds): return
	var pending: Dictionary = shell.windows.top()
	await retire_opening()
	shell._recover_spellbook(pending.id)
	check("retired retry cannot revive a layer",true,shell.windows.layers().is_empty() and not shell.spellbook_view.active())

func mod_course() -> void:
	var inventory: RefCounted = shell.inventory_view
	var starter := carried("starter-spellbook")
	var spare := carried("review-spare-book")
	var disabled := carried("review-disabled-book")
	var other := carried("review-other-book")
	if starter.is_empty() or spare.is_empty() or disabled.is_empty() or other.is_empty(): return
	var known := knowledge()
	check("loose learned access policy wins","disabled",core.magic.access(core.snapshot().session,core.player_actor).get("policy"))
	await click_inventory(item_key(disabled))
	check("mod declaration disables the selected copy alone",true,inventory.active() and inventory.feedback.contains("no available use"))
	await press(KEY_ESCAPE)
	if not await click_inventory("filter-all"): return
	var last: Button = inventory.buttons.get(item_key(other))
	check("other book visible in expanded grid",true,is_instance_valid(last))
	if not is_instance_valid(last): return
	last.grab_focus()
	await settle_ui()
	var scroll: int = inventory._scrollers.carried.scroll_vertical
	observations.scroll_before = scroll
	check("focused source scrolls the pane",true,scroll > 0)
	await click_inventory(item_key(other))
	check("disabled requirement admits distinct declared template",true,shell.spellbook_view.active() and other.definition.record != starter.definition.record)
	await press(KEY_ESCAPE)
	observations.scroll_after = inventory._scrollers.carried.scroll_vertical
	check("Back restores a nonzero scroll and the actual row",true,scroll > 0 and observations.scroll_after == scroll and inventory.buttons[item_key(other)].has_focus())
	var exact: Dictionary = inventory.selection.duplicate(true)
	var observer := {}
	var holds: int = core.gates._holds.size()
	var move_source := func() -> void:
		if observer.has("moving"): return
		observer.moving = true
		observer.result = core.world.piles.drop(inventory.requester.get_ref(),{"session":exact.session,"context":exact.context,
			"id":exact.id,"request":"review-drop-during-open","quantity":other.quantity},exact.item_revision)
	core.gates.changed.connect(move_source)
	var stopped: Dictionary = inventory.activate(exact)
	core.gates.changed.disconnect(move_source)
	await settle_ui()
	check("moving selected copy inside gate rejects without substitute or recovery",true,observer.get("result",{}).get("ok",false) and not stopped.ok and inventory.active() and core.gates._holds.size() == holds)
	if not inventory.active(): return
	if not inventory.feedback.is_empty(): await click_inventory("notice/dismiss")
	await click_inventory(item_key(starter))
	check("physical use follows modded view selection",true,shell.spellbook_view.active() and shell.spellbook_view is ReplacementBook)
	await press(KEY_ESCAPE)
	# Force a runtime factory failure only after real publication and a
	# successful modified view. Switch via the built-in fallback on retry.
	views.fail_create = true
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
	var reason: String = core.items.resolve_use(inventory.requester.get_ref(),old_copy).reason
	check("fallback refuses a changed original source",true,inventory.active() and inventory.feedback == reason and not reason.is_empty())
	check("moved copy cannot substitute a remaining book",false,core.items.resolve_use(inventory.requester.get_ref(),old_copy).ok)
	await click_inventory("notice/dismiss")
	check("stock dismissal clears the only notice",true,inventory.feedback.is_empty() and shell.message != reason)
	views.fail_create = false
	await click_inventory(item_key(starter))
	check("remaining carried copy can still be used",true,shell.spellbook_view.active())
	await press(KEY_ESCAPE)
	await press(KEY_ESCAPE)
	await press(KEY_ESCAPE)
	check("stock refusal does not leak to Pause",true,shell.windows.top().get("window") == "pause" and label_count(reason) == 0)
	await press(KEY_ESCAPE)
	# Retire inside acquire, before a layer exists to own the new token.
	await press(KEY_B)
	if not await setup_inventory(): return
	inventory.buttons[item_key(starter)].grab_focus()
	var target: Dictionary = inventory.selection.duplicate(true)
	var retire := func() -> void:
		shell.request("return")
		if core.snapshot().phase == "confirmation": core.confirm(core.ticket(),true)
	core.gates.changed.connect(retire,CONNECT_ONE_SHOT)
	var retired: Dictionary = inventory.activate(target)
	await wait_entry()
	await settle_ui()
	check("retirement during acquire cancels unpublished child",true,not retired.ok and not core.snapshot().ready and not shell._opening_spellbook and shell.windows.layers().is_empty() and core.gates._holds.values().all(func(g: Dictionary): return g.scope.is_empty()))
	check("late callback stays retired","stale_ui",inventory.activate(target).get("kind"))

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
