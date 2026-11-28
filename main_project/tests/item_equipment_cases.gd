extends "res://tests/item_construction_cases.gd"
const EquipmentData = preload("res://scripts/data/item_equipment.gd")
var core: SessionLifecycle
var controlled: RefCounted
var storage := {}
var sequence := 0
var sources := preload("res://tests/controlled_actor_source.gd").new()
var actor_ticket := {}
var view_factory := ViewFactory.new()

class ViewFactory:
	extends RefCounted
	var calls := 0
	var fail_create := false
	func create(shell: RefCounted) -> RefCounted:
		calls += 1
		return null if fail_create else preload("res://scripts/ui/inventory_view.gd").new(shell)

class Participant:
	extends "res://tests/controlled_session_provider.gd"
	var items: RefCounted
	var actors: RefCounted
	var revision := 1
	var veto := false
	var fail_prepare := false
	var fail_delivery := false
	var changed := false
	var reenter := Callable()
	var reentry_result := {}
	var deliveries := {}
	var preparations := 0
	var applications := 0
	var initial_shields := 0
	var remote_limit := 0
	func initialize_baseline(_ticket: Dictionary) -> Dictionary: return {"pending":true}
	func bindings() -> Array:
		var contexts := []
		for actor in ["player","companion"]:
			contexts.append({"id":actor,"custody":"equipment-review","pool":["dfu-item-113","dfu-item-115","dfu-item-109","dfu-item-141","dfu-item-131"],"worn":true,"copy":true,"collections":{"provider":"builtin.ordinary-v1","types":[]},"equipment":{"contract":"equipment-transition-v1","actor":actor,"layout":"stock" if actor == "player" else "custom","provider":"controlled.equipment-v1","removal_providers":["controlled.curse-v1"]}})
		contexts.append({"id":"remote","custody":"equipment-review","pool":["dfu-item-113"],"worn":true,"copy":true,"collections":{"provider":"builtin.ordinary-v1","types":[]}})
		return [items.service_binding(),actors.service_binding(items._scope if not items._scope.is_empty() else actors._actors.player.record.session),{"role":"equipment-review","owner":"DEV","lifetime":"session","required":true,"ready":true,"provider":self,"item_contexts":contexts}]
	func collection_now() -> int: return 0
	func collection_revision() -> int: return revision
	func collection_intake(_r: Dictionary) -> Dictionary: return {"ok":false,"kind":"unsupported"}
	func collection_state(_r: Dictionary) -> Dictionary: return {"ok":true}
	func collection_admit(r: Dictionary) -> Dictionary:
		if remote_limit > 0 and r.collection.context == "remote":
			var total := 0
			for entry: Dictionary in r.after: total += entry.quantity
			if total > remote_limit: return {"ok":false,"kind":"admission_rejected"}
		return {"ok":true}
	func equipment_prepare(r: Dictionary) -> Dictionary:
		preparations += 1
		if reenter.is_valid():
			var callback := reenter
			reenter = Callable()
			reentry_result = callback.call()
		if changed: revision += 1
		if fail_prepare: return {"ok":false,"kind":"provider_failure"}
		if veto and not r.removal.is_empty(): return {"ok":false,"kind":"removal_resisted","reason":"Hidden provider metadata must not reach UI."}
		# Deliberately controlled timing, not stock gameplay durations. Nonweapon
		# timings are explicit and never index a weapon table.
		return {"ok":true,"contract":"equipment-transition-v1","timing":{"left":{"outgoing_ms":17,"incoming_ms":23},"right":{"outgoing_ms":19,"incoming_ms":29}},"provenance":"controlled-timing-only"}
	func equipment_complete(r: Dictionary) -> Dictionary:
		if not deliveries.has(r.operation):
			deliveries[r.operation] = r.duplicate(true)
			applications += 1
			if r.action == "equip" and r.hand_role == "shield": initial_shields += 1
		if fail_delivery: return {"ok":false,"kind":"provider_failure"}
		return {"ok":true}

func request(context_id := "player") -> Dictionary:
	sequence += 1
	return {"session":scope,"context":context_id,"request":"equipment-case-"+str(sequence)}
func view_context(actor := "player") -> Dictionary:
	return {"session":scope,"context":actor,"actor":actor,"layout":"stock" if actor == "player" else "custom","inventory":storage[actor]}
func equipment(actor := "player") -> Dictionary:
	return item_owner.equipment.projection(controlled,view_context(actor))
func grant(profile := "dfu-item-113", actor := "player", quantity := 1, condition := -1) -> Dictionary:
	var r := request(actor).merged({"profile":profile,"body":"male-human","category":"neutral" if profile in ["dfu-item-141","dfu-item-131"] else ("plate" if profile == "dfu-item-109" else "weapon"),"quantity":quantity,"style":"default"})
	if profile not in ["dfu-item-141","dfu-item-131"]: r.material = "steel"
	if condition >= 0: r.condition = condition
	var made: Dictionary = item_owner.construct(controlled,r)
	if not made.ok: return made
	var inserted: Dictionary = item_owner.collections.execute(controlled,request(actor).merged({"action":"insert","id":made.record.id,"quantity":quantity,"destination":storage[actor],"mode":"no_stack"}))
	return item_owner.inspect(scope,made.record.id) if inserted.ok else inserted
func command(record: Dictionary, action := "equip", slot := "", displace := true, actor := "player") -> Dictionary:
	return request(actor).merged(view_context(actor),true).merged({"action":action,"id":record.id,"item_revision":record.revision,"equipment_revision":equipment(actor).revision,"slot":slot,"displace":displace},true)
func execute(record: Dictionary, action := "equip", slot := "", displace := true, actor := "player") -> Dictionary:
	return item_owner.equipment.execute(controlled,command(record,action,slot,displace,actor))
func inspect(record: Dictionary) -> Dictionary:
	return item_owner.inspect(scope,record.id).record
func snapshot() -> Dictionary:
	return {"possessions":item_owner._possessions.duplicate(true),"equipment":item_owner.equipment._actors.duplicate(true),"counters":item_owner.counters(),"deliveries":controlled.applications,"randomness":core.randomness.snapshot()}
func run(shell: Control, fixture: Dictionary) -> Dictionary:
	sandbox = fixture.sandbox
	var controller: RefCounted = shell.controller
	check("removal provider declared before publication",true,controller.providers.declare_item_removal_provider("controlled.curse-v1").ok)
	check("inventory factory staged through registration",true,controller.providers.stage_inventory_view("equipment.test","1.0.0",view_factory.create).ok)
	var original: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/items/equipment.json"))
	var view_profile := {}
	for entry: Dictionary in original.entries:
		if entry.id == "stock-view": view_profile = entry.value.duplicate(true)
	if not fixture.get("inventory_review",false): view_profile.actions.quantity = "Move Quantity"
	view_profile.provider = "equipment.test"
	if not fixture.get("inventory_review",false): view_profile.pane_order = ["equipment","accessories","carried","actions","remote"]
	write(controller.mods.root.path_join("Overrides/inventory-view.json"),JSON.stringify({"domain":EquipmentData.DOMAIN,"path":"profiles","operation":"patch","entries":[{"id":"stock-view","value":view_profile}]}))
	var stock: Dictionary = original.entries[0].value.duplicate(true)
	var custom := stock.duplicate(true)
	custom.slots["rune-first"] = {"label":"First rune","region":"accessory","hand":"none"}
	custom.slots["rune-second"] = {"label":"Second rune","region":"accessory","hand":"none"}
	var dagger: Dictionary
	var clothing: Dictionary
	for entry: Dictionary in original.entries:
		if entry.id == "stock-dfu-item-113": dagger = entry.value.duplicate(true)
		if entry.id == "stock-dfu-item-141": clothing = entry.value.duplicate(true)
	dagger.placements.reverse() # Automatic order is mod data, independent of UI.
	dagger.materials["bronze"] = ["forbidden_material/iron"]
	var companion_dagger := dagger.duplicate(true)
	companion_dagger.layout = "custom"
	clothing.layout = "custom"
	clothing["removal"] = {"provider":"controlled.curse-v1","forced":"recovery-required","feedback":"resisted"}
	clothing.placements = [{"slot":"rune-first","reserves":["rune-first","rune-second"],"conflicts":[]}]
	var package := manifest("equipment.test")
	package.content = ["equipment.json","stack.json","construction.json"]
	package.capabilities = ["data.item-equipment-v1","data.item-collections-v1","data.item-construction-v1"]
	var root: String = controller.mods.root.path_join("Mods/Equipment")
	write(root.path_join("mod.json"),JSON.stringify(package))
	var additions := [{"id":"custom","value":custom},{"id":"custom-dfu-item-141","value":clothing},{"id":"custom-dfu-item-113","value":companion_dagger}]
	var construction: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/items/construction.json"))
	var bronze := {}
	var dagger_construction := {}
	for entry: Dictionary in construction.entries:
		if entry.id == "steel": bronze = entry.value.duplicate(true)
		if entry.id == "dfu-item-113": dagger_construction = entry.value.duplicate(true)
	dagger_construction.materials.append("bronze")
	write(root.path_join("construction.json"),JSON.stringify({"domain":"item.construction","path":"profiles","operation":"add","entries":[{"id":"bronze","value":bronze}]}))
	write(controller.mods.root.path_join("Overrides/equipment-construction.json"),JSON.stringify({"domain":"item.construction","path":"profiles","operation":"patch","entries":[{"id":"dfu-item-113","value":dagger_construction}]}))
	var invalid := custom.duplicate(true)
	invalid.slots["extra-hand"] = {"label":"Forbidden extra hand","region":"body","hand":"right"}
	if not fixture.get("inventory_review",false):
		check("extra hand schema rejects",false,EquipmentData.new().validate_record("custom",invalid).is_empty())
		check("nonrestriction ability cannot masquerade as career prohibition",false,EquipmentData.traits(["expertise/short_blade"]))
	write(root.path_join("equipment.json"),JSON.stringify({"domain":EquipmentData.DOMAIN,"path":"profiles","operation":"add","entries":additions}))
	write(root.path_join("stack.json"),JSON.stringify({"domain":"item.collections","path":"policies","operation":"patch","entries":[{"id":"weapon","value":{"eligible":true}}]}))
	var invalid_dagger := companion_dagger.duplicate(true)
	invalid_dagger.materials.bronze = ["forbidden_material/irno"]
	var invalid_additions := additions.duplicate(true)
	invalid_additions[2].value = invalid_dagger
	# Loose overrides are captured once per application. Repair a package input,
	# while the separate valid stock loose override proves its retained precedence.
	write(root.path_join("equipment.json"),JSON.stringify({"domain":EquipmentData.DOMAIN,"path":"profiles","operation":"add","entries":invalid_additions}))
	write(controller.mods.root.path_join("Overrides/equipment.json"),JSON.stringify({"domain":EquipmentData.DOMAIN,"path":"profiles","operation":"patch","entries":[{"id":"stock-dfu-item-113","value":dagger}]}))
	controller.mods.rescan()
	controller.mods.edit("equipment.test","toggle")
	if fixture.get("inventory_review",false):
		write(root.path_join("equipment.json"),JSON.stringify({"domain":EquipmentData.DOMAIN,"path":"profiles","operation":"add","entries":additions}))
		write(controller.mods.root.path_join("Overrides/equipment.json"),JSON.stringify({"domain":EquipmentData.DOMAIN,"path":"profiles","operation":"patch","entries":[{"id":"stock-dfu-item-113","value":dagger}]}))
		controller.mods.rescan()
		controller.mods.save_profile()
		controller.settings.apply({"startup/show_setup":false})
	controller.select_folder(fixture.classic_source)
	if not fixture.get("inventory_review",false):
		check("invalid equipment package rejects atomically",false,controller.prepared_content.ok)
		check("invalid candidate publishes nothing",-1,controller.providers.definitions.content_ticket())
		check("unknown career mapping rejects package",true,controller.prepared_content.get("issues",[]).any(func(issue: Dictionary): return str(issue).contains("forbidden_material/irno")))
		write(root.path_join("equipment.json"),JSON.stringify({"domain":EquipmentData.DOMAIN,"path":"profiles","operation":"add","entries":additions}))
		write(controller.mods.root.path_join("Overrides/equipment.json"),JSON.stringify({"domain":EquipmentData.DOMAIN,"path":"profiles","operation":"patch","entries":[{"id":"stock-dfu-item-113","value":dagger}]}))
		controller.mods.rescan()
	var started := Time.get_ticks_usec()
	var published: Dictionary = controller.continue_to_menu("run")
	if not published.ok: observations.publication_failure = {"reason":published.get("reason"),"issues":published.get("issues",[])}
	observations.complete_preparation_usec = Time.get_ticks_usec()-started
	check("complete composition publishes equipment",true,published.ok)
	if not published.ok: return terminal(fixture)
	core = shell.session_shell.core
	core.formulas = controller.providers.formulas
	item_owner = core.items
	controlled = Participant.new()
	controlled.items = item_owner
	controlled.actors = core.actors
	core.provider = controlled
	core.startup_route_changed("main_menu")
	check("equipment controlled baseline pending","pending",core.request({"id":"equipment-session","mode":"new","origin":""}).kind)
	scope = core.snapshot().session
	actor_ticket = core.ticket()
	for actor in ["player","companion"]:
		var capture: Dictionary = preload("res://tests/actor_state_cases.gd").new().captured(actor)
		capture.skills.erase("added-skill")
		# Captured custom-career facts are owned by CHAR. The alternate actor
		# proves actor-specific source selection rather than a global-player test.
		capture.choices.custom_career = {"traits":["forbidden_weaponry/short_blade"] if actor == "companion" else []}
		check("CHAR initializes "+actor,true,core.actors.fresh(scope,core.ticket(),capture,{"provider":"controlled-clock-v1","unit":"game-millisecond","instant":0},[{"id":"controlled-source","provider":sources}]).ok)
	core.complete_baseline(core.ticket(),{"ok":true,"services":controlled.bindings()})
	check("real equipment requester ready",true,core.snapshot().ready)
	if not core.snapshot().ready: return terminal(fixture)
	for actor in ["player","companion","remote"]:
		storage[actor] = item_owner.collections.execute(controlled,request(actor).merged({"action":"create","name":"inventory"})).collection.id
	if fixture.get("inventory_review",false): return await review(shell,fixture)
	owner_cases()
	performance_cases()
	await ui_cases(shell)
	var stale := command(grant().record)
	core.request({"id":"end-equipment-session","mode":"return","origin":scope})
	core.confirm(core.ticket(),true)
	check("retired equipment request rejects","stale_session",item_owner.equipment.execute(controlled,stale).kind)
	check("retirement clears equipment references",true,item_owner.equipment._actors.is_empty())
	var result := terminal(fixture)
	result.downstream = "Real DATA/MOD/CORE/CHAR/ITEM and stock UI handlers; explicit controlled timing/removal participant. Combat/MAGIC/native equipment restore and physical device acceptance remain open."
	return result

func review(shell: Control, fixture: Dictionary) -> Dictionary:
	var dagger: Dictionary = grant().record
	grant("dfu-item-115")
	grant("dfu-item-109")
	var stack: Dictionary = grant("dfu-item-113","player",8).record
	for index in 35: grant("dfu-item-141")
	grant("dfu-item-113","remote")
	var ui: RefCounted = shell.session_shell
	check("review binds stock owner",true,ui.bind_inventory(controlled,view_context().merged({"remote":{"context":"remote","inventory":storage.remote}})).ok)
	check("review opens stock inventory",true,ui.open_inventory().ok)
	ui.inventory_view.notice = "Controlled review: ITEM possessions and stock UI are real. Timing/removal participants are controlled; combat, powers and native equipment restore remain pending."
	await shell.get_tree().process_frame
	if fixture.get("review_smoke",false):
		var stock: RefCounted = ui.inventory_view
		var sound: RefCounted = shell.controller.providers.creation_art
		stock.buttons.quantity.pressed.emit()
		await shell.get_tree().process_frame
		check("review missing selection has readable feedback",true,stock.feedback.contains("Select a current item"))
		ui.options()
		await shell.get_tree().process_frame
		var clicks: int = sound.click_submissions
		stock.buttons["mode-equip"].pressed.emit()
		await shell.get_tree().process_frame
		stock.buttons["item-carried-item-"+dagger.id.number].pressed.emit()
		await shell.get_tree().process_frame
		check("review actual equip control",true,inspect(dagger).state.equipped)
		stock.buttons["mode-remove"].pressed.emit()
		await shell.get_tree().process_frame
		stock.buttons["slot-left-hand"].pressed.emit()
		await shell.get_tree().process_frame
		check("review actual remove control",false,inspect(dagger).state.equipped)
		check("review stock handlers submit click sounds",4,sound.click_submissions-clicks)
		var item_button: Button = stock.buttons["item-carried-item-"+dagger.id.number]
		check("review compact grid has two columns",2,item_button.get_parent().get_parent().columns)
		check("review compact cell dimensions",Vector2(25,19),item_button.size)
		var icons: Array = item_button.get_children().filter(func(child): return child is TextureRect)
		check("review actual item icon present",true,not icons.is_empty())
		check("review item icon fits cell",true,not icons.is_empty() and icons[0].position.x >= 0 and icons[0].position.y >= 0 and icons[0].get_rect().end.x <= 25 and icons[0].get_rect().end.y <= 19)
		stock.buttons["scroll-carried1"].pressed.emit()
		await shell.get_tree().process_frame
		check("review compact arrow scrolls",true,stock._scrollers.carried.scroll_vertical > 0)
		var last: Button
		for key: String in stock.buttons:
			if key.begins_with("item-carried-"): last = stock.buttons[key]
		last.grab_focus()
		for frame in 3: await shell.get_tree().process_frame
		check("review keyboard focus scrolls last item into view",true,stock._scrollers.carried.scroll_vertical > 19)
		var unchanged := snapshot()
		var right := InputEventMouseButton.new(); right.button_index = MOUSE_BUTTON_RIGHT; right.pressed = true
		last.gui_input.emit(right)
		await shell.get_tree().process_frame
		check("review item quantity handler opens dialog","inventory-quantity",ui.windows.top().window)
		stock.buttons.cancel.pressed.emit()
		await shell.get_tree().process_frame
		check("review quantity cancel restores inventory","inventory",ui.windows.top().window)
		check("review quantity cancel preserves owner state",unchanged,snapshot())
		stock.buttons["mode-use"].pressed.emit()
		await shell.get_tree().process_frame
		stock.buttons["item-carried-item-"+dagger.id.number].pressed.emit()
		await shell.get_tree().process_frame
		check("review owner rejection uses readable popup",true,stock.feedback.contains("Item Use requires") and stock.buttons.has("notice/dismiss"))
		check("review notice blocks underlying controls",true,stock.buttons["mode-equip"].disabled)
		await capture(shell,"inventory-review-message")
		ui.options()
		await shell.get_tree().process_frame
		check("review Back dismisses notice without closing inventory",true,stock.active() and stock.feedback.is_empty())
		check("review rejected Use preserves owner state",unchanged,snapshot())
		stock.buttons["mode-transfer"].pressed.emit()
		await shell.get_tree().process_frame
		stock.buttons["item-carried-item-"+stack.id.number].grab_focus()
		await shell.get_tree().process_frame
		stock.buttons.quantity.pressed.emit()
		await shell.get_tree().process_frame
		check("review transfer quantity exposes explicit fitting",true,stock.buttons.has("fitting"))
		controlled.remote_limit = 3 # Existing one plus two admitted units.
		stock.buttons.fitting.pressed.emit()
		await shell.get_tree().process_frame
		check("review fitting commits owner quantity",6,inspect(stack).quantity)
		check("review fitting reports moved and remainder",true,stock.feedback.contains("moved 2; remainder 6"))
		ui.options()
		await shell.get_tree().process_frame
		controlled.remote_limit = 0
		stock.buttons["filter-equipment"].pressed.emit()
		await shell.get_tree().process_frame
		check("review classic category handler","equipment",stock.category)
		stock.buttons["mode-equip"].pressed.emit()
		await shell.get_tree().process_frame
		stock.buttons["item-carried-item-"+dagger.id.number].grab_focus()
		await shell.get_tree().process_frame
		await capture(shell,"inventory-review")
		check("review action column readable",true,stock.buttons["mode-equip"].get_global_rect().size.x >= 60)
		observations.classic_exit = {"bottom":stock.buttons.exit.get_global_rect().end.y,"viewport":shell.get_viewport_rect().end.y,"source_size":str(stock.buttons.exit.size),"minimum":str(stock.buttons.exit.get_combined_minimum_size())}
		check("review exit fits viewport",true,stock.buttons.exit.get_global_rect().end.y <= shell.get_viewport_rect().end.y)
		var window := shell.get_window()
		var original_size: Vector2i = window.size
		window.size = Vector2i(960,600)
		for frame in 3: await shell.get_tree().process_frame
		check("review resized classic frame fits",true,stock.buttons.exit.get_global_rect().end.y <= shell.get_viewport_rect().end.y)
		await capture(shell,"inventory-review-resized")
		window.size = original_size
		for frame in 3: await shell.get_tree().process_frame
		stock.close()
		await shell.get_tree().process_frame
	var result := terminal(fixture)
	result["review_smoke"] = fixture.get("review_smoke",false)
	result["human_pass"] = false
	result.downstream = "Disposable stock inventory review; controlled initialization/timing/removal only."
	return result
func owner_cases() -> void:
	check("missing transition participant rejects binding",false,item_owner.equipment.binding_valid(RefCounted.new(),{"contract":"equipment-transition-v1","actor":"player","layout":"stock","provider":"unavailable.v1"}))
	var decoded: Dictionary = preload("res://scripts/char/preset_career.gd").equipment_restrictions({"weapon_armor_shields":1153,"forbidden_materials":2})
	check("shared imported career restriction interpretation",["forbidden_weaponry/short_blade","forbidden_armor/chain","forbidden_shield/round","forbidden_material/steel"],decoded.restrictions)
	var first: Dictionary = grant().record
	var second: Dictionary = grant().record
	var r := command(first)
	var equipped: Dictionary = item_owner.equipment.execute(controlled,r)
	check("mod automatic order reaches owner","left-hand",equipped.items.values()[0].slot)
	var once: int = controlled.applications
	check("exact retry retains outcome",equipped,item_owner.equipment.execute(controlled,r))
	check("retry cannot repeat participant",once,controlled.applications)
	check("changed retry conflicts","request_conflict",item_owner.equipment.execute(controlled,r.merged({"slot":"right-hand"},true)).kind)
	check("construction cannot reuse equipment operation","request_conflict",item_owner.construct(controlled,request().merged({"request":r.request,"profile":"dfu-item-113","body":"male-human","category":"weapon","material":"steel","quantity":1,"style":"default"},true)).kind)
	check("second automatic paired slot","equip",execute(second).kind)
	check("two committed items",2,equipment().items.size())
	var before := snapshot()
	var blocked: Dictionary = grant("dfu-item-115").record
	before = snapshot()
	check("indirect hand displacement denied","displacement_denied",execute(blocked,"equip","",false).kind)
	check("denied plan preserves complete state",before,snapshot())
	check("explicit incompatible slot rejects","incompatible_slot",execute(blocked,"equip","head").kind)
	check("two handed complete displacement",true,execute(blocked).ok)
	check("two handed reserves both slots",["right-hand","left-hand"],equipment().items.values()[0].reserves)
	check("displaced possessions retained",true,item_owner.inspect(scope,first.id).ok and item_owner.inspect(scope,second.id).ok)
	check("valid same arrangement no op","unchanged",execute(inspect(blocked)).kind)
	check("whole two handed removal",true,execute(inspect(blocked),"unequip","left-hand").ok)
	check("all reservations released",0,equipment().items.size())
	var stack: Dictionary = grant("dfu-item-113","player",3).record
	check("equip separates exactly one unit",true,execute(stack).ok)
	check("split original remainder retained",2,inspect(stack).quantity)
	check("equipped singleton count",1,item_owner.inspect(scope,equipment().items.values()[0].id).record.quantity)
	var broken: Dictionary = grant("dfu-item-113","player",1,0).record
	before = snapshot()
	check("broken admission rejects","broken",execute(broken).kind)
	check("broken rejection preserves state",before,snapshot())
	var custom_item: Dictionary = grant("dfu-item-141","companion").record
	check("custom multi slot equipment",true,execute(custom_item,"equip","",true,"companion").ok)
	check("custom layout uses both reservations",["rune-first","rune-second"],equipment("companion").items.values()[0].reserves)
	check("committed projection hides removal provider",false,str(equipment("companion")).contains("controlled.curse"))
	var replacement: Dictionary = grant("dfu-item-141","companion").record
	check("multi slot displacement commits whole item",true,execute(replacement,"equip","",true,"companion").ok)
	check("displaced multi slot item retained unequipped",false,inspect(custom_item).state.equipped)
	check("multi slot replacement owns all reservations",replacement.id,equipment("companion").items.values()[0].id)
	custom_item = replacement
	check("actual companion career projection",["forbidden_weaponry/short_blade"],core.actors.equipment_projection(scope,"companion").restrictions)
	check("actor inventory cannot cross authorize","unauthorized",item_owner.equipment.execute(controlled,command(custom_item,"unequip","",true,"companion").merged({"actor":"player"},true)).kind)
	controlled.veto = true
	before = snapshot()
	var vetoed := execute(inspect(custom_item),"unequip","rune-second",true,"companion")
	check("controlled removal veto","removal_resisted",vetoed.kind)
	check("removal veto keeps whole arrangement",before,snapshot())
	check("veto feedback hides exact metadata",false,str(vetoed).contains("Hidden provider metadata"))
	controlled.veto = false
	check("custom whole removal",true,execute(inspect(custom_item),"unequip","rune-second",true,"companion").ok)
	var companion_weapon: Dictionary = grant("dfu-item-113","companion").record
	before = snapshot()
	check("actual actor career rejects equip","career_restriction",execute(companion_weapon,"equip","",true,"companion").kind)
	check("career rejection preserves both actors",before,snapshot())
	check("forced removal explicitly requires recovery","required_equipment_recovery",item_owner.equipment.forced_removal_status(controlled,view_context("companion"),custom_item.id,"break").kind)
	var unsupported: Dictionary = grant("dfu-item-131","player",7).record
	before = snapshot()
	check("unsupported stack equipment rejects before split","missing_equipment_definition",execute(unsupported).kind)
	check("unsupported split preserves quantity identity",before,snapshot())
	var bronze_request := request().merged({"profile":"dfu-item-113","body":"male-human","category":"weapon","material":"bronze","style":"default","quantity":1})
	var bronze_item: Dictionary = item_owner.construct(controlled,bronze_request)
	check("custom material constructs through published profile",true,bronze_item.ok)
	check("custom material inserts",true,item_owner.collections.execute(controlled,request().merged({"action":"insert","id":bronze_item.record.id,"quantity":1,"destination":storage.player,"mode":"no_stack"})).ok)
	check("explicit custom material mapping reaches admission",true,execute(inspect(bronze_item.record)).ok)
	var incoming: Dictionary = grant().record
	controlled.fail_prepare = true
	before = snapshot()
	check("prepare provider failure rejects","provider_failure",execute(incoming).kind)
	check("prepare failure preserves state",before,snapshot())
	controlled.fail_prepare = false
	controlled.changed = true
	before = snapshot()
	check("changed provider input rejects","stale_admission",execute(incoming).kind)
	check("changed input preserves state",before,snapshot())
	controlled.changed = false
	controlled.reenter = func():
		sources.revision += 1
		var actor: Dictionary = core.actors.projection(scope,"player")
		return core.actors.reconcile(scope,{},"player",actor.record.revision,actor.record.content)
	before = snapshot()
	check("actor changes invalidate staged equipment","stale_admission",execute(incoming).kind)
	check("stale actor plan preserves ITEM",before,snapshot())
	controlled.reenter = func(): return execute(incoming)
	check("outer equipment succeeds",true,execute(incoming).ok)
	check("provider reentry rejects","busy",controlled.reentry_result.kind)
	var shield: Dictionary = grant("dfu-item-109").record
	controlled.fail_delivery = true
	r = command(shield)
	check("failed delivery retains commitment","recovery_required",item_owner.equipment.execute(controlled,r).kind)
	check("pending participant gates gameplay observation",false,core.gates.simulation())
	once = controlled.applications
	check("pending transition blocks next change","recovery_required",execute(inspect(incoming),"unequip").kind)
	controlled.fail_delivery = false
	check("retry recovers acknowledgment only",true,item_owner.equipment.execute(controlled,r).ok)
	check("recovery cannot repeat timing",once,controlled.applications)
	check("acknowledged transition releases its gate",true,core.gates.simulation())
	check("shield initially selects once",1,controlled.initial_shields)
	check("shield transition explicitly selects opposite hand","right",controlled.deliveries[item_owner.operation_key(controlled,r)].initial_hand_selection)
	check("shield no op adds no selection","unchanged",execute(inspect(shield)).kind)
	check("shield selection remains once",1,controlled.initial_shields)
	check("equipment capture explicitly gated","unsupported_equipment_restore",item_owner.persistence.capture(controlled,scope).kind)
	var transfer := request().merged({"action":"transfer","id":shield.id,"quantity":1,"destination":storage.remote,"mode":"automatic"})
	check("collection cannot bypass equipment owner","required_equipment_transition",item_owner.collections.execute(controlled,transfer).kind)
func performance_cases() -> void:
	var made := true
	var started := Time.get_ticks_usec()
	for index in 250: made = grant("dfu-item-141").ok and made
	observations.inventory_250_grants_usec = Time.get_ticks_usec()-started
	check("realistic carried inventory prepared",true,made)
	var before := snapshot()
	started = Time.get_ticks_usec()
	var queried := true
	for index in 1000: queried = equipment().ok and queried
	observations.equipment_1000_queries_usec = Time.get_ticks_usec()-started
	observations.equipment_cached_records = item_owner.equipment._profiles.size()
	check("bounded equipment point queries succeed",true,queried)
	check("point queries preserve authoritative state",before,snapshot())
func ui_cases(shell: Control) -> void:
	var ui: RefCounted = shell.session_shell
	var binding := view_context().merged({"remote":{"context":"remote","inventory":storage.remote}})
	check("stock inventory binds actual owner",true,ui.bind_inventory(controlled,binding).ok)
	check("published replacement factory reaches stock handlers",1,view_factory.calls)
	var opening := InputEventKey.new()
	opening.physical_keycode = KEY_B
	opening.keycode = KEY_B
	opening.pressed = true
	ui.action_input.observe(opening)
	ui.action_input.accept(opening)
	ui.deliver_input()
	opening.pressed = false
	ui.action_input.observe(opening)
	check("stock inventory opens normal input window",true,ui.inventory_view.active())
	check("stock inventory owns pause",false,core.gates.simulation())
	check("stock inventory owns input",false,core.gates.gameplay_input())
	await shell.get_tree().process_frame
	ui.render()
	await shell.get_tree().process_frame
	var stock: RefCounted = ui.inventory_view
	check("stock modes are real controls",true,stock.buttons.has("mode-equip") and stock.buttons.has("mode-transfer") and stock.buttons.has("quantity"))
	check("published UI edit reaches stock control","Move Quantity",stock.buttons.quantity.text.replace("\n"," "))
	check("open inventory rejects context rebinding","inventory_context_busy",ui.bind_inventory(controlled,binding).kind)
	var row: Dictionary = grant().record
	var target: Dictionary = stock._capture(row,binding)
	var before := snapshot()
	stock.select(target)
	check("selection is pure",before,snapshot())
	stock.mode = "equip"
	check("stock equip handler reaches ITEM",true,stock.activate(target).ok)
	# A retained stale target cannot act on the replacement arrangement.
	ui.render()
	check("stale stock row rejects","stale_ui",stock.activate(target).kind)
	stock.mode = "transfer"
	row = grant("dfu-item-113","player",4).record
	target = stock._capture(row,binding)
	check("separate quantity prompt opens","applied",stock.open_quantity(target).kind)
	before = snapshot()
	stock.cancel_quantity()
	check("quantity cancellation preserves state",before,snapshot())
	ui.render()
	target = stock._capture(inspect(row),binding)
	controlled.remote_limit = 2
	before = snapshot()
	check("whole stock transfer rejects atomically","admission_rejected",stock.activate(target).kind)
	check("whole failure leaves custody and quantities",before,snapshot())
	check("whole failure opens no automatic picker",true,stock.quantity_draft.is_empty())
	check("explicit rejected quantity prompt opens","applied",stock.open_quantity(target).kind)
	var old_prompt: String = stock.quantity_draft.prompt
	before = snapshot()
	check("exact quantity rejects atomically","admission_rejected",stock.submit_quantity(4,false,old_prompt).kind)
	check("rejected quantity keeps original draft",target.id,stock.quantity_draft.id)
	check("rejected quantity changes no ITEM state",before,snapshot())
	check("old quantity response cannot resolve replacement","stale_prompt",stock.submit_quantity(1,false,old_prompt).kind)
	stock.cancel_quantity()
	controlled.remote_limit = 0
	check("ordinary transfer succeeds whole",true,stock.activate(target).ok)
	check("ordinary transfer moved full stack",storage.remote,inspect(row).custody.container)
	row = grant("dfu-item-113","player",4).record
	ui.render()
	stock.mode = "transfer"
	target = stock._capture(row,binding)
	controlled.remote_limit = 6
	check("explicit fitting quantity prompt opens","applied",stock.open_quantity(target).kind)
	var fitted: Dictionary = stock.submit_quantity(4,true)
	check("explicit fitting moves only admitted quantity",2,fitted.fitting.quantity)
	check("explicit fitting retains original remainder",2,inspect(row).quantity)
	controlled.remote_limit = 0
	ui.render()
	target = stock._capture(inspect(row),binding)
	check("exact success prompt opens","applied",stock.open_quantity(target).kind)
	stock.mode = "info" # A covered draft retains its original action.
	check("exact quantity succeeds atomically","transfer",stock.submit_quantity(1).kind)
	check("exact quantity preserves remainder",1,inspect(row).quantity)
	stock.mode = "info"
	var local_stack: Dictionary = grant("dfu-item-113","player",3).record
	ui.render()
	target = stock._capture(local_stack,binding)
	check("local split quantity opens explicitly","applied",stock.open_quantity(target).kind)
	check("stock local split uses collection owner",true,stock.submit_quantity(1).ok)
	check("local split retains original remainder",2,inspect(local_stack).quantity)
	stock.mode = "use"
	ui.render()
	target = stock._capture(inspect(row),binding)
	check("unsupported use discloses owner","unavailable_owner",stock.activate(target).kind)
	if DisplayServer.get_name() != "headless":
		ui.render()
		await shell.get_tree().process_frame
		stock.buttons["mode-transfer"].pressed.emit()
		await shell.get_tree().process_frame
		stock.select(stock._capture(inspect(row),binding))
		stock.buttons.quantity.grab_focus()
		stock.buttons.quantity.pressed.emit()
		await shell.get_tree().process_frame
		ui.options()
		await shell.get_tree().process_frame
		check("rendered quantity returns parent focus",true,stock.buttons.quantity.has_focus())
		stock.buttons["mode-info"].grab_focus()
		var joy := InputEventJoypadButton.new()
		joy.button_index = JOY_BUTTON_A
		joy.pressed = true
		check("rendered controller confirms stock mode",true,ui.route_controls(joy))
		check("rendered controller uses stock handler","info",stock.mode)
		joy.pressed = false
		ui.route_controls(joy)
		await capture(shell,"stock-inventory")
		check("rendered stock controls visible",true,stock.buttons["mode-equip"].is_visible_in_tree())
		check("rendered native focus present",true,shell.get_viewport().gui_get_focus_owner() != null)
		check("rendered action column readable",true,stock.buttons["mode-equip"].size.x >= 120)
		check("rendered exit fits viewport",true,stock.buttons.exit.get_global_rect().end.y <= shell.get_viewport_rect().end.y)
		check("rendered inventory panes scroll",true,stock._scrollers.carried.get_v_scroll_bar().max_value > stock._scrollers.carried.size.y)
		var window := shell.get_window()
		var original_size: Vector2i = window.size
		window.size = Vector2i(960,600)
		for frame in 3: await shell.get_tree().process_frame
		check("rendered resized page fits viewport",true,stock._pane_nodes.actions.get_parent().get_parent().get_global_rect().end.y <= shell.get_viewport_rect().end.y)
		check("rendered resized action column readable",true,stock.buttons["mode-equip"].size.x >= 120)
		await capture(shell,"stock-inventory-resized")
		window.size = original_size
		for frame in 3: await shell.get_tree().process_frame
	stock.close()
	check("inventory close restores window",true,ui.windows.top().is_empty())
	view_factory.fail_create = true
	before = snapshot()
	check("failed replacement factory preserves previous view","inventory_view_failure",ui.bind_inventory(controlled,binding).kind)
	check("failed replacement keeps owner state",before,snapshot())
	check("failed replacement keeps prior binding",true,stock == ui.inventory_view)
	view_factory.fail_create = false
	ui.windows.no_ui_pause = true
	ui.open_inventory()
	check("live UI retains input gate",false,core.gates.gameplay_input())
	check("live UI suppresses ordinary pause",true,core.gates.simulation())
	stock.close()
	ui.windows.no_ui_pause = false
