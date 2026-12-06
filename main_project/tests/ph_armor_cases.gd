extends "res://tests/ph_material_cases.gd"
## A1: bounded ordinary outfits, actual owners, installed/loose data and cold SAVE.
const Kit = preload("res://scripts/data/slice_item_kit.gd")
const Names = preload("res://scripts/ui/inventory_names.gd")
const Info = preload("res://scripts/ui/inventory_info.gd")
const Protection = preload("res://scripts/data/equipment_protection.gd")
const LABEL := "Métal %qua {lune} kilograms"
var armor_serial := 0
var armor_root := ""
var selected_outfit := ""

func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage; classic_root = fixture.classic_source
	preload("res://tests/starting_coins_fixture.gd").source_only(host)
	expected_remaps = JSON.parse_string(FileAccess.get_file_as_string("res://tests/weapon_material_observation.json")).materials
	# DFU aliases code 18; source-index inspection below records whether a
	# particular leather/chain shape actually contains any metal-ramp pixels.
	expected_remaps.leather = expected_remaps.silver
	expected_remaps.chain = expected_remaps.silver
	if stage.begins_with("armor-mod-") or stage == "armor-definitions": install_armor_mod()
	var started := Time.get_ticks_usec()
	host.controller.select_folder(classic_root)
	observations.prepare_usec = Time.get_ticks_usec()-started
	check("complete armor composition prepares",true,host.controller.prepared_content.get("ok",false))
	if not host.controller.prepared_content.get("ok",false): observations.failure = host.controller.prepared_content; return result()
	if stage == "armor-definitions":
		await armor_definitions()
		return finish_course()
	host.controller.continue_to_menu("save"); host.render(); shell.synchronize_startup()
	if stage.ends_with("reader"):
		await armor_reader()
		return finish_course()
	var choices: Array = core.provider.scenario().record.value.outfits
	if DisplayServer.get_name() != "headless": await capture(host,"armor-title-outfits")
	check("twelve authored armor outfits",12,choices.size())
	if stage == "armor-mod-writer": choices = choices.filter(func(c): return c.id in ["ph-armor-leather","ph-armor-steel"])
	if stage == "armor-save-writer": choices = choices.filter(func(c): return c.id == "ph-armor-daedric")
	check("unknown outfit rejected before entry",{},core.provider.selection("","removed-outfit"))
	check("malformed outfit rejected before entry",{},core.provider.selection("",12))
	var stale: Dictionary = core.provider.selection(); stale.content -= 1
	shell.request("new",stale); await wait_entry()
	check("stale selection reveals no actor or possessions",true,not core.snapshot().ready and core.items._possessions.is_empty())
	check("stale selection recovers title",true,core.recover_menu())
	shell.render()
	for choice: Dictionary in choices:
		await choose_outfit(choice.id)
		if not core.snapshot().ready: break
		await armor_outfit(choice)
		if choice.id == ("ph-armor-steel" if stage == "armor-mod-writer" else "ph-armor-daedric"):
			await armor_cosmetic_save()
		await return_title()
	if stage == "armor-writer":
		# Default entry is still the C2 weapon kit through the same title control.
		await choose_outfit("")
		check("default weapon kit retained",13,kit_entries().size())
		await return_title()
	check("retirement releases outfit work",{},core.items._fresh_inventory)
	return finish_course()

func choose_outfit(id: String) -> void:
	shell.render()
	var control := host.panel.find_child("FreshEntryOutfit",true,false) as OptionButton
	check("ordinary outfit control reachable",true,is_instance_valid(control))
	if not is_instance_valid(control): return
	var choices: Array = [{"id":""}]+core.provider.scenario().record.value.outfits
	var index := choices.find_custom(func(c): return c.id == id)
	check("ordinary outfit identity reachable "+id,true,index >= 0)
	if index < 0: return
	control.select(index); control.item_selected.emit(index)
	selected_outfit = id
	select_control("Explore Privateer's Hold"); await wait_entry(); await frames(5)
	check("ordinary selected outfit enters "+id,true,core.snapshot().ready)
	if not core.snapshot().ready: observations.entry_failure = {"result":core._receipts.get(core.last_intent.id,{}),"timings":core.provider.timings}; return
	observations["entry-"+id] = core.provider.timings.duplicate(true)

func equipment_request(record: Dictionary, action := "equip", slot := "", displace := true) -> Dictionary:
	armor_serial += 1
	var view: RefCounted = shell.inventory_view
	var current: Dictionary = core.items.inspect(view.context.session,record.id).record
	return view.context.merged({"request":"armor-"+str(armor_serial),"action":action,"id":current.id,"item_revision":current.revision,"equipment_revision":core.items.equipment._actors.player.revision,"slot":slot,"displace":displace},true)

func change_equipment(record: Dictionary, action := "equip", slot := "", displace := true) -> Dictionary:
	var request := equipment_request(record,action,slot,displace)
	var result: Dictionary = core.items.equipment.execute(core.provider,request)
	if result.ok: check("equipment delivery released",true,core.items.equipment.release_delivery(core.provider,request).ok)
	return result

func armor_outfit(choice: Dictionary) -> void:
	var records := kit_entries()
	check("outfit has twelve current possessions "+choice.id,12,records.size())
	check("fresh outfit work released",{},core.items._fresh_inventory)
	check("fresh construction receipts released",{},core.items._receipts)
	var view: RefCounted = shell.inventory_view
	var cap: Dictionary = core.items.capacity.projection(core.provider,{"session":view.context.session,"context":view.context.context},view.context.inventory)
	check("actual career/capacity accepts "+choice.id,true,cap.ok and cap.load > 0 and cap.load <= cap.capacity)
	observations["capacity-"+choice.id] = cap
	check("only declared template pool bound",Kit.pool(choice.kit),core.items._contexts[core.provider.get_instance_id()].contexts.player.pool)
	check("initial equipment explicitly empty",{},core.items.equipment._actors.player.items)
	var armor: Array = records.filter(func(r): return r.kind == "armor")
	check("seven armor pieces and declared shield",8,armor.size())
	var first: Dictionary = armor[0]
	var before_rejection: Dictionary = core.items._possessions.duplicate(true)
	var counters: Dictionary = core.items.counters()
	for field in ["category","material","style","body"]:
		var invalid: Dictionary = Kit.construction(choice.kit.entries[0]).merged({"session":view.context.session,"context":view.context.context,"request":"invalid-armor-"+field})
		invalid[field] = "missing-"+field
		check("real construction rejects invalid "+field,false,core.items.construct(core.provider,invalid).ok)
	check("invalid constructions grant nothing",true,Equal.equal_input(before_rejection,core.items._possessions))
	check("invalid constructions allocate no identity",counters,core.items.counters())
	var oversized := first.duplicate(true); oversized.quantity = 1000000
	check("actual capacity rejects overweight candidate",false,core.items.capacity.validate(core.provider,{"session":view.context.session,"context":view.context.context},{core.items._id_key(first.id):oversized}).ok)
	for record: Dictionary in records:
		var declared: Dictionary = choice.kit.entries.filter(func(e): return e.profile == record.profile)[0]
		check("entry provenance "+record.profile,declared.id,record.state.provenance["slice-entry"])
		check("outfit provenance "+record.profile,choice.kit.id,record.state.provenance["slice-kit"])
		if record.kind != "armor":
			check("C1 steel family remains",true,record.material == "steel" and record.profile in ["dfu-item-113","dfu-item-124","dfu-item-127","dfu-item-122"])
			continue
		check("explicit category "+record.profile,declared.category,record.category)
		check("native material neutrality "+record.profile,declared.get("material",""),record.material)
		check("explicit style "+record.profile,declared.style,record.style)
		armor_properties(record)
		armor_names(record)
		armor_pixels(record)
		check("ordinary equipment admission "+record.profile,true,change_equipment(record).ok)
		assert_protection()
	check("eight armor/shield sources equipped",8,core.items.equipment._actors.player.items.size())
	var art: RefCounted = host.controller.providers.inventory_art
	var equipment: Dictionary = core.items.equipment.projection(core.provider,view.context)
	var doll: Dictionary = art.paperdoll(core,view.context,equipment)
	check("complete outfit composes",true,doll.ok and doll.layers == 8 and doll.diagnostics.is_empty())
	if doll.ok:
		for entry: Dictionary in doll.entries:
			var record: Dictionary = records.filter(func(r): return r.profile == entry.profile)[0]
			check("armor/shield has no weapon right-record increment "+entry.profile,int(record.visual.record),entry.record)
		check("repeat composition reuses bounded cache",true,doll == art.paperdoll(core,view.context,equipment))
		check("same hit map has real armor targets",true,not doll.bounds.is_empty())
		assert_doll(doll)
		if DisplayServer.get_name() != "headless": doll.image.save_png(sandbox.path_join(choice.id+"-doll.png"))
	await armor_information(armor)
	await armor_conflicts(records)
	# Remove only the cuirass contribution, preserving every other source.
	var cuirass: Dictionary = armor.filter(func(r): return r.profile == "dfu-item-102")[0]
	var before: Dictionary = core.actors.protection.projection(view.context.session,"player")
	check("independent cuirass removal",true,change_equipment(cuirass,"unequip").ok)
	var after: Dictionary = core.actors.protection.projection(view.context.session,"player")
	check("one source removed",before.sources.size()-1,after.sources.size())
	assert_protection()
	check("cuirass re-equips",true,change_equipment(cuirass).ok)
	var current: Dictionary = core.items.inspect(view.context.session,cuirass.id).record
	var snapshot_before: Dictionary = core.items._possessions.duplicate(true)
	for repeat in 3:
		var r: Dictionary = core.items.recalculate(core.provider,{"session":view.context.session,"context":view.context.context},current.id)
		check("pure recalculation keeps current condition",true,r.ok and r.record.condition == current.condition)
		view._name(current); Info.describe(view,current); assert_protection()
	check("Info/recalculation never mutates possessions",true,Equal.equal_input(snapshot_before,core.items._possessions))
	# Same profile with another category must use another narrowly scoped cache key.
	var alternate := current.duplicate(true); alternate.category = "chain" if current.category == "leather" else "leather"; alternate.material = ""
	check("same-template category cache remains distinct",false,view._name(alternate) == view._name(current))
	if stage == "armor-mod-writer":
		var registry := DisplayRegistry.new(); registry.definitions = core.items.definitions
		registry.policy = core.items.equipment.definition("weapon-display").value
		registry.policy.armor.profiles[current.profile] = "hidden-material"
		check("authorable armor omission hides only construction label",view._name_facts(current).base,Names.resolve(registry,host.controller.providers.presentation,current).name)
		check("installed/loose coefficient wins",777,core.items.definition("moon-alloy").record.value.coefficients.value)
		check("actor morphology reaches real doll","male-khajiit",doll.morphology)

func assert_doll(doll: Dictionary) -> void:
	# Independent final hit oracle: draw visible opaque armor pixels in the
	# published order and explicitly erase index-255 ownership. Body has no item hit.
	var compositor: RefCounted = host.controller.providers.inventory_art.doll_compositor
	var expected := PackedInt32Array(); expected.resize(doll.hits.size()); expected.fill(-1)
	var erased := 0; var transparent := 0
	for layer: Dictionary in compositor._layers:
		var image: Image = layer.image.image
		var offset: Vector2i = layer.image.offset-Vector2i(doll.policy.origin[0],doll.policy.origin[1])
		for y in image.get_height():
			for x in image.get_width():
				var point := offset+Vector2i(x,y)
				if point.x < 0 or point.y < 0 or point.x >= doll.image.get_width() or point.y >= doll.image.get_height(): continue
				var index: int = point.y*doll.image.get_width()+point.x
				if layer.image.mask[y*image.get_width()+x] != 0: expected[index] = -1; erased += 1
				elif image.get_pixel(x,y).a != 0: expected[index] = int(layer.index)
				else: transparent += 1
	check("full-suit layering/transparency/erase-hit oracle",true,expected == doll.hits)
	observations["doll-masks-"+selected_outfit] = {"erased":erased,"transparent":transparent,"order":doll.draw_order,"morphology":doll.morphology}

func armor_properties(record: Dictionary) -> void:
	var base: Dictionary = core.items.definitions.query("item-spell.inputs","catalog",record.profile).record.value.data
	var coefficient := {"value":1,"weight":4,"condition":4}
	if not record.material.is_empty(): coefficient = core.items.definition(record.material).record.value.coefficients
	var price: int = int(base.basePrice)*(int(coefficient.value) if not record.material.is_empty() else 2 if record.category == "chain" else 1)
	check("pure base value "+record.profile,price,record.value)
	var weight: float = float(base.baseWeight)
	if record.category == "leather": weight /= 2
	elif not record.material.is_empty():
		var scaled: float = floor(weight*4)*int(coefficient.weight)/4.0
		var low: int = int(floor(scaled))
		var fraction: float = scaled-low
		weight = (low+int(fraction > 0.5 or (fraction == 0.5 and low%2 == 1)))/4.0
	check("approved nearest-even weight "+record.profile,int(round(weight*1000000000)),record.weight_nanokg)
	check("base condition "+record.profile,int(int(base.hitPoints)*int(coefficient.condition)/4),record.maximum_condition)

func armor_names(record: Dictionary) -> void:
	var view: RefCounted = shell.inventory_view
	var facts: Dictionary = view._name_facts(record)
	var base: String = core.items.definitions.query("item-spell.inputs","catalog",record.profile).record.value.data.name
	var label: String = (record.category if record.material.is_empty() else record.material).capitalize()
	if record.material == "moon-alloy": label = LABEL
	if stage == "armor-mod-writer" and record.category == "leather": label = "Cuir %qua {peau} kilograms"
	var expected: String = base+" / "+label if stage == "armor-mod-writer" else label+" "+base
	check("localized armor long name "+record.profile,expected,facts.name)
	var full := Info.describe(view,record)
	var compact := Info.describe(view,record,true)
	check("same localized name in Info/hover "+record.profile,true,full.contains(expected) and compact.contains(expected))
	check("disclosure does not mutate secrets "+record.profile,"ordinary-material",facts.disclosure)
	var hidden := record.duplicate(true); hidden.state.enchanted = true; hidden.state.resources = {"secret":"Hidden curse"}
	check("hidden powers never leak "+record.profile,expected,view._name(hidden))

func armor_pixels(record: Dictionary) -> void:
	var source: Dictionary = host.controller.providers.classic.inventory_icon_source(int(record.visual.archive),int(record.visual.record))
	check("real armor source pixels "+record.profile,true,source.ok)
	if not source.ok: return
	var icon: Dictionary = host.controller.providers.inventory_art.item_icon(record)
	check("actual armor icon "+record.profile,true,icon.ok)
	if not icon.ok: return
	var pixels: Dictionary = source.pixels.duplicate(true); pixels.ok = true
	var ramp: Array = expected_remaps.get(record.dye,range(112,128))
	var counts := {"metal":0,"transparent":0,"erase":0,"other":0}
	var masks := PackedByteArray()
	for i in pixels.indices.size():
		var original: int = pixels.indices[i]
		masks.append(int(original == 255))
		if original == 255: pixels.indices[i] = 0; counts.erase += 1
		elif original >= 112 and original <= 127: pixels.indices[i] = ramp[original-112]; counts.metal += 1
		elif original == 0: counts.transparent += 1
		else: counts.other += 1
	var rgba: Dictionary = Codec.new().rgba(pixels,source.colors,0)
	check("exact armor source-index palette/alpha "+record.profile,true,rgba.ok and icon.image.get_data() == rgba.rgba)
	check("separate erase-mask 255 "+record.profile,true,masks == icon.mask)
	check("encoded offset retained "+record.profile,Vector2i(pixels.offset_x,pixels.offset_y),icon.offset)
	observations["pixels-"+selected_outfit+"-"+record.profile] = {"archive":record.visual.archive,"record":record.visual.record,"dye":record.dye,"counts":counts}

func assert_protection() -> void:
	var view: RefCounted = shell.inventory_view
	var projected: Dictionary = core.actors.protection.projection(view.context.session,"player")
	check("actual CHAR protection qualified",true,projected.ok)
	if not projected.ok: return
	var expected := {}
	for part in Protection.PARTS: expected[part] = int(projected.policy.base)
	for entry: Dictionary in core.items.equipment._actors.player.items.values():
		var record: Dictionary = core.items.inspect(view.context.session,entry.id).record
		var mapping: Dictionary = core.items.equipment.definition("stock-"+record.profile).value
		var protection: Dictionary = core.items.equipment.definition(mapping.protection).value
		var contribution: int = int(protection.values[record.category][record.material if not record.material.is_empty() else "none"])
		for part in protection.coverage:
			if projected.policy.composition == "sum": expected[part] += contribution
			else: expected[part] = mini(expected[part],int(projected.policy.base)+contribution)
	check("authored coverage/overlap independent of appearance",expected,projected.values)
	check("repeat projection never compounds",projected,core.actors.protection.projection(view.context.session,"player"))

func armor_information(records: Array) -> void:
	key(KEY_B,true); await frames(2); key(KEY_B,false); await frames(2); shell.render()
	await inventory_button("mode-info")
	var view: RefCounted = shell.inventory_view
	for record: Dictionary in records:
		# Equipped slot targets and carried targets share the same stock handler.
		var slot: String = core.items.equipment._actors.player.items[core.items._id_key(record.id)].slot
		var button: Button = view.buttons.get("slot-"+slot)
		check("equipped armor control reachable "+slot,true,is_instance_valid(button))
		if not is_instance_valid(button): continue
		button.mouse_entered.emit()
		var hover: Label = view._pane_nodes["hover-details"]
		var expected: String = view._name(record)
		check("actual armor hover uses same name",true,hover.text.contains(expected))
		var covered := true
		for index in expected.length():
			if expected.unicode_at(index) != 32 and not hover.get_theme_font("font").has_char(expected.unicode_at(index)): covered = false
		check("rendered armor name glyph coverage",true,covered)
		button.grab_focus(); await frames(1)
		# Focus may rebuild the stock view; reacquire the current generation.
		button = view.buttons.get("slot-"+slot)
		if is_instance_valid(button): button.pressed.emit()
		shell.render(); await frames(1)
		check("stock Info targets correct armor",true,view.notice.contains(view._name(record)))
		if DisplayServer.get_name() != "headless" and record.profile in ["dfu-item-102","dfu-item-107","dfu-item-112"]: await capture(host,selected_outfit+"-info-"+record.profile)
		view.dismiss_feedback(); shell.render()
	if DisplayServer.get_name() != "headless": await capture(host,selected_outfit+"-inventory")
	if selected_outfit == "ph-armor-leather":
		# Exercise all eight actual stock equipment handlers, not only the owner
		# requests used for precise coverage/conflict assertions elsewhere.
		await inventory_button("mode-equip")
		for record: Dictionary in records:
			var slot: String = core.items.equipment._actors.player.items[core.items._id_key(record.id)].slot
			await inventory_button("slot-"+slot)
			check("stock removes armor "+record.profile,false,core.items.inspect(view.context.session,record.id).record.state.equipped)
			var carried: String = "item-carried-"+record.id.category+"-"+record.id.number
			check("stock carried armor remains reachable",true,is_instance_valid(view.buttons.get(carried)))
			if is_instance_valid(view.buttons.get(carried)): view.buttons[carried].grab_focus()
			await frames(2)
			await inventory_button("slot-"+slot)
			check("stock re-equips armor "+record.profile,true,core.items.inspect(view.context.session,record.id).record.state.equipped)
		assert_protection()
	await inventory_button("exit")

func armor_conflicts(records: Array) -> void:
	var dagger: Dictionary = records.filter(func(r): return r.profile == "dfu-item-113")[0]
	var claymore: Dictionary = records.filter(func(r): return r.profile == "dfu-item-122")[0]
	var shield: Dictionary = records.filter(func(r): return int(r.profile.trim_prefix("dfu-item-")) in range(109,113))[0]
	check("one-hand weapon plus shield",true,change_equipment(dagger,"equip","right-hand").ok)
	var before: Dictionary = core.items._possessions.duplicate(true)
	check("two-hand conflict rejects without displacement",false,change_equipment(claymore,"equip","right-hand",false).ok)
	check("rejected hand conflict unchanged",true,Equal.equal_input(before,core.items._possessions))
	check("two-hand replacement commits",true,change_equipment(claymore,"equip","right-hand",true).ok)
	check("shield displaced into inventory",false,core.items.inspect(core.snapshot().session,shield.id).record.state.equipped)
	check("shield replaces conflicting two-hand",true,change_equipment(shield).ok)
	check("two-hand displaced independently",false,core.items.inspect(core.snapshot().session,claymore.id).record.state.equipped)
	check("restore ordinary one-hand beside shield",true,change_equipment(dagger,"equip","right-hand").ok)
	assert_protection()

func armor_cosmetic_save() -> void:
	var view: RefCounted = shell.inventory_view
	var record: Dictionary = kit_entries().filter(func(r): return r.profile == "dfu-item-102")[0]
	# Explicit controlled wear fixture; no repair/wear gameplay service is added.
	var live: Dictionary = core.items._possessions[core.items._id_key(record.id)]
	live.condition -= 3; live.revision += 1
	record = live.duplicate(true)
	var equipment: Dictionary = core.items.equipment._actors.duplicate(true)
	var protection: Dictionary = core.actors.protection.projection(view.context.session,"player")
	var request := {"session":view.context.session,"context":view.context.context,"request":"armor-cosmetic"}
	var changed: Dictionary = core.items.modify(core.provider,request,record.id,{"dye":"daedric" if record.dye == "elven" else "elven","style":"1"})
	check("owned equipped worn armor accepts cosmetic edit",true,changed.ok)
	if not changed.ok: observations.cosmetic_failure = changed; return
	for field in ["id","category","material","condition","maximum_condition","value","weight_nanokg","quantity","custody","state"]: check("cosmetic preserves "+field,true,Equal.equal_input(record[field],changed.record[field]))
	check("cosmetic keeps equipment exact",equipment,core.items.equipment._actors)
	check("cosmetic keeps protection exact",protection,core.actors.protection.projection(view.context.session,"player"))
	check("cosmetic actually changes dye/style",true,changed.record.dye != record.dye and changed.record.style != record.style)
	check("cosmetic never changes disclosure",view._name(record),view._name(changed.record))
	armor_pixels(changed.record)
	var failed: Dictionary = core.items.modify(core.provider,request,record.id,{"material":"iron"})
	check("cosmetic cannot reconstruct material",false,failed.ok)
	check("invalid cosmetic style rejects",false,core.items.modify(core.provider,request,record.id,{"style":"missing-style"}).ok)
	var pure: Dictionary = core.items.recalculate(core.provider,request,record.id)
	check("worn recalculation retains condition",true,pure.ok and pure.record.condition == record.condition)
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	var identity := await save_named("PH armor continuation")
	check("ordinary armor native save commits",true,not identity.is_empty())
	if identity.is_empty(): return
	var saved := snapshot()
	check("current ITEM capture supported",true,saved.item.get("ok",false))
	var invalid: Dictionary = saved.item.payload.duplicate(true)
	invalid.possessions[0].material = "missing-armor-material"
	check("missing saved material rejects at ITEM preflight",false,core.items.persistence.validate_payload(invalid).ok)
	var invalid_world: Dictionary = saved.world.payload.duplicate(true)
	invalid_world.scenario.outfit = "missing-outfit"
	check("missing saved outfit rejects at WORLD preflight",false,core.world.save_validate(invalid_world).ok)
	# These point queries must remain scoped to the bounded item combinations.
	var started := Time.get_ticks_usec()
	for query in 1000: view._name(changed.record)
	observations.name_cache_1000_usec = Time.get_ticks_usec()-started
	write(sandbox.path_join("expected-armor.json"),Bundle.json_bytes({"identity":identity,"state":saved,"outfit":selected_outfit,"worn":changed.record}).get_string_from_utf8())
	# An independent cold reader also changes the title choice before loading.
	shell._m2_outfit = "ph-armor-leather"
	var hold: int = core.gates.acquire("armor-load-observation","",["simulation","input"])
	await load_slot(identity)
	check("same-process armor load ready",true,core.snapshot().ready)
	if core.snapshot().ready:
		shell.pause(); shell.render()
		var actual := snapshot()
		write(sandbox.path_join("same-process-item.json"),JSON.stringify(actual.item))
		check("same-process current ITEM exact",true,Equal.equal_input(saved.item.payload,actual.item.get("payload")))
		check("load cannot grant menu outfit",12,core.items._possessions.size())
	core.gates.release(hold,"armor-load-observation")

func armor_reader() -> void:
	var expected: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(sandbox.path_join("expected-armor.json")))
	check("independent writer evidence exists",true,not expected.is_empty())
	if expected.is_empty(): return
	shell._m2_outfit = "ph-armor-leather"
	var hold: int = core.gates.acquire("armor-load-observation","",["simulation","input"])
	await load_slot(expected.identity)
	check("cold armor load ready",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.load_failure = core._receipts.get(core.last_intent.id,{}); return
	shell.pause(); shell.render()
	var actual := snapshot()
	write(sandbox.path_join("cold-item.json"),JSON.stringify(actual.item))
	check("cold current ITEM exact",true,Equal.equal_input(expected.state.item.payload,actual.item.get("payload")))
	check("cold restore has twelve possessions",12,core.items._possessions.size())
	check("saved outfit compatibility independent of menu",expected.outfit,core.world.projection(core.snapshot().session).state.scenario.outfit)
	check("worn cosmetic armor exact",true,Equal.equal_input(expected.worn,core.items.inspect(core.snapshot().session,expected.worn.id).record))
	check("cold load never regrants",{},core.items._fresh_inventory)
	check("cold load never replays equipment",{},core.items.equipment._receipts)
	check("cold load never replays attack",{},core.player_combat.projection().attack)
	assert_protection(); armor_pixels(core.items.inspect(core.snapshot().session,expected.worn.id).record)
	if DisplayServer.get_name() != "headless":
		check("cold inventory opens through stock interface",true,shell.open_inventory().ok)
		shell.render(); await frames(2); await capture(host,"armor-cold-restored")
		await inventory_button("exit")
	core.gates.release(hold,"armor-load-observation")
	await return_title()

func csv_row(key: String, operation: String, value: String, required := "") -> String:
	var fields := ["text-catalog-v1","text-token-v1","weapon-materials","en",key,operation,"en","false","false",required,"false",value]
	return ",".join(fields.map(func(f): return '"'+f.replace('"','""')+'"'))+"\n"

func install_armor_mod() -> void:
	armor_root = host.controller.mods.root.path_join("Mods/ArmorReview")
	var package := manifest("armor.review")
	package.content = ["material.json","construction.json","equipment.json","display.json","outfit.json","names.csv"]
	package.capabilities = ["data.item-construction-v1","data.item-equipment-v1","data.m2-scenario-v1","text-catalog-v1"]
	write(armor_root.path_join("mod.json"),JSON.stringify(package))
	var material := stock("items/construction.json","elven")
	material.coefficients = {"value":555,"weight":2,"condition":7}; material.provenance = {"source":"A1 installed unrelated material identity"}
	patch_file(armor_root.path_join("material.json"),"item.construction",[{"id":"moon-alloy","value":material}],"add")
	var construction := []; var equipment := []
	for number in range(102,113):
		var id := "dfu-item-"+str(number)
		var template := stock("items/construction.json",id); template.materials.append("moon-alloy")
		# Supported stable style alias uses already validated classic geometry.
		template.styles.plate["review-cut"] = template.styles.plate.values()[0]
		construction.append({"id":id,"value":{"materials":template.materials,"styles":template.styles}})
		var mapping := stock("items/equipment.json","stock-"+id); mapping.materials["moon-alloy"] = []
		var protection := stock("items/protection.json",mapping.protection)
		for category in protection.values: protection.values[category]["moon-alloy"] = -47 if number < 109 else -13
		equipment.append({"id":"stock-"+id,"value":{"materials":mapping.materials}})
		equipment.append({"id":mapping.protection,"value":{"values":protection.values}})
	patch_file(armor_root.path_join("construction.json"),"item.construction",construction)
	patch_file(armor_root.path_join("equipment.json"),"item.equipment",equipment)
	var display := stock("items/weapon_display.json","weapon-display"); display.materials["moon-alloy"] = {"collection":"weapon-materials","key":"armor-moon"}
	patch_file(armor_root.path_join("display.json"),"item.equipment",[{"id":"weapon-display","value":{"materials":display.materials}}])
	var scenario := stock("scenarios/ph_geometry.json",Scenario.ENTRY_KEY)
	for choice: Dictionary in scenario.outfits:
		if choice.id == "ph-armor-steel":
			for entry: Dictionary in choice.kit.entries:
				entry.body = "male-khajiit"
				if entry.category == "plate": entry.material = "moon-alloy"; entry.style = "review-cut"
	scenario.actor.identity.gender = "male"; scenario.actor.identity.race = "khajiit"
	patch_file(armor_root.path_join("outfit.json"),Scenario.DOMAIN,[{"id":Scenario.ENTRY_KEY,"value":{"outfits":scenario.outfits,"actor":scenario.actor}}],"patch","catalog")
	var header := "schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value\n"
	write(armor_root.path_join("names.csv"),header+csv_row("armor-moon","add","Métal installé")+csv_row("armor-long-name","replace","{armor:string:plain} en {material:string:plain}","armor:string:plain|material:string:plain"))
	write(host.controller.mods.root.path_join("Overrides/armor-names.csv"),header+csv_row("armor-moon","replace",LABEL.replace("{","{{").replace("}","}}"))+csv_row("armor-leather","replace","Cuir %qua {{peau}} kilograms")+csv_row("armor-long-name","replace","{armor:string:plain} / {material:string:plain}","armor:string:plain|material:string:plain"))
	patch_file(host.controller.mods.root.path_join("Overrides/armor-property.json"),"item.construction",[{"id":"moon-alloy","value":{"coefficients":{"value":777,"weight":2,"condition":7}}}])
	host.controller.mods.rescan()
	if not host.controller.mods.rows().any(func(r): return r.id == "armor.review" and r.enabled): host.controller.mods.edit("armor.review","toggle")

func armor_definitions() -> void:
	var resources: Dictionary = host.controller.providers.definitions._candidate.resources.duplicate(true)
	var scenario := stock("scenarios/ph_geometry.json",Scenario.ENTRY_KEY)
	var career: Dictionary = resources["actor.inputs:catalog"].records[scenario.actor.career].value
	for choice: Dictionary in scenario.outfits:
		check("authored outfit validates "+choice.id,"",Kit.reason(choice.kit))
		check("all construction refs resolve "+choice.id,"",Kit.reference_reason(resources,choice.kit))
		check("actual Warrior career eligible "+choice.id,"",Kit.actor_reason(resources,choice.kit,career))
	var kit: Dictionary = scenario.outfits[0].kit.duplicate(true)
	for field in ["category","body","style"]:
		var invalid := kit.duplicate(true); invalid.entries[0].erase(field)
		check("missing explicit armor "+field+" rejects",false,Kit.reason(invalid).is_empty())
		invalid = kit.duplicate(true); invalid.entries[0][field] = "unsupported-"+field
		check("invalid armor "+field+" rejects",false,Kit.reference_reason(resources,invalid).is_empty())
	kit.entries[0].material = ""
	check("leather empty material field rejects",false,Kit.reason(kit).is_empty())
	kit.entries[0].material = "steel"
	check("leather fabricated material rejects",false,Kit.reference_reason(resources,kit).is_empty())
	kit = scenario.outfits[3].kit.duplicate(true); kit.entries[0].erase("material")
	check("plate missing material rejects",false,Kit.reference_reason(resources,kit).is_empty())
	kit = scenario.requirements.possessions.duplicate(true); kit.entries[0].profile = "dfu-item-129"
	check("armor extension preserves existing bow exclusion",false,Kit.reference_reason(resources,kit).is_empty())
	var display := stock("items/weapon_display.json","weapon-display")
	display.materials["moon-alloy"] = {"collection":"weapon-materials","key":"armor-moon"}
	var path := armor_root.path_join("display.json")
	var good := FileAccess.get_file_as_string(path)
	display.armor.categories.erase("chain")
	patch_file(path,"item.equipment",[{"id":"weapon-display","value":{"materials":display.materials,"armor":display.armor}}])
	await reprepare("missing required category label rejects",false)
	write(path,good)
	# Actual installed replace intake, with missing and wrong-kind service.
	var records: Dictionary = resources["item.equipment:profiles"].records
	var entries := []
	for id in records:
		if id != "weapon-display": entries.append({"id":id,"value":records[id].value})
	patch_file(path,"item.equipment",entries,"replace")
	await reprepare("missing display service rejects atomically",false)
	entries.append({"id":"weapon-display","value":stock("items/equipment.json","stock")})
	patch_file(path,"item.equipment",entries,"replace")
	await reprepare("wrong-kind display service rejects atomically",false)
	write(path,good)
	var mapping := stock("items/equipment.json","stock-dfu-item-102")
	mapping.materials.erase("none")
	patch_file(armor_root.path_join("zz-invalid.json"),"item.equipment",[{"id":"stock-dfu-item-102","value":{"materials":mapping.materials}}])
	var manifest_path := armor_root.path_join("mod.json")
	var package: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(manifest_path)); package.content.append("zz-invalid.json")
	write(manifest_path,JSON.stringify(package))
	await reprepare("nonmetal equipment missing none rejects",false)
	var original_invalid := FileAccess.get_file_as_string(armor_root.path_join("zz-invalid.json"))
	var protection := stock("items/protection.json","protection-dfu-item-102")
	protection.values.plate.erase("steel")
	patch_file(armor_root.path_join("zz-invalid.json"),"item.equipment",[{"id":"protection-dfu-item-102","value":{"values":protection.values}}])
	await reprepare("missing plate protection mapping rejects",false)
	var material := stock("items/construction.json","elven"); material.dye = "missing-dye"
	patch_file(armor_root.path_join("zz-invalid.json"),"item.construction",[{"id":"moon-alloy","value":{"dye":material.dye}}])
	await reprepare("custom material missing supported dye rejects",false)
	patch_file(armor_root.path_join("zz-invalid.json"),"item.equipment",[{"id":"weapon-display","value":{"materials":stock("items/weapon_display.json","weapon-display").materials}}])
	await reprepare("disclosed custom plate material missing label rejects",false)
	write(armor_root.path_join("zz-invalid.json"),original_invalid)
	patch_file(armor_root.path_join("zz-invalid.json"),"item.equipment",[{"id":"stock-dfu-item-102","value":{}}])
	await reprepare("complete armor composition recovers",true)
	# Preserve the reduced composition contract: no armor/weapon construction
	# consumers means no display service requirement.
	var reduced := {"item.equipment:profiles":{"records":{"stock-view":{"value":stock("items/equipment.json","stock-view")},"protection-policy":{"value":stock("items/protection.json","protection-policy")}}}}
	check("reduced equipment without construction stays valid",[],preload("res://scripts/data/item_equipment.gd").new().validate_references(reduced))
	var leather_display := stock("items/weapon_display.json","weapon-display")
	leather_display.profiles = {}; leather_display.materials = {}; leather_display.format.key = "unused-weapon-format"
	leather_display.armor.profiles = {"dfu-item-102":"ordinary-material"}
	leather_display.armor.categories = {"leather":leather_display.armor.categories.leather}
	var leather := stock("items/construction.json","dfu-item-102"); leather.styles = {"leather":{"0":0}}
	var reduced_armor := reduced.duplicate(true)
	reduced_armor["item.construction:profiles"] = {"records":{"policy":{"value":stock("items/construction.json","policy")},"dfu-item-102":{"value":leather}}}
	reduced_armor["text.catalogs:weapon-materials"] = resources["text.catalogs:weapon-materials"]
	reduced_armor["item.equipment:profiles"].records["weapon-display"] = {"value":leather_display}
	check("armor-only display accepts no weapon/metal consumers","",Display.validate(leather_display))
	check("armor-only display does not require unused weapon text",[],preload("res://scripts/data/item_equipment.gd").new().validate_references(reduced_armor))
	# Default native identity deliberately excludes the new optional outfits.
	var record: Dictionary = host.controller.providers.definitions._candidate.resources[Scenario.DOMAIN+":catalog"].records[Scenario.ENTRY_KEY].duplicate(true)
	var original := record.duplicate(true); original.value.erase("outfits"); original.fields.erase("outfits")
	check("default native identity does not depend on unselected outfits",Scenario.native_identity(original),Scenario.native_identity(record))
	check("missing saved outfit cannot fall back",{},Scenario.native_identity(record,"removed-outfit"))
	check("malformed saved outfit rejects truthfully",{},Scenario.native_identity(record,12))
	check("native outfit identity differs from default",false,Scenario.native_identity(record,"ph-armor-steel") == Scenario.native_identity(record))

func reprepare(label: String, expected: bool) -> void:
	host.controller.mods.rescan(); host.controller.check_content()
	check(label,expected,host.controller.prepared_content.get("ok",false))
	check(label+" leaves active DATA untouched",{},host.controller.providers.definitions._active)
	observations[label] = host.controller.prepared_content.duplicate(true)
	await host.get_tree().process_frame
