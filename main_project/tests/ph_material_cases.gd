extends "res://tests/ph_combat_cases.gd"
## Bounded C2 course through ordinary PH, stock controls and independent SAVE reader.
const Dye = preload("res://scripts/data/classic_dye.gd")
const Display = preload("res://scripts/data/weapon_display.gd")
const Codec = preload("res://scripts/data/classic_image.gd")
const Equal = preload("res://scripts/data/actor_input_formats.gd")
var classic_root := ""
var expected_remaps := {}
var _material_samples := 0
class DisplayRegistry extends RefCounted:
	var definitions: RefCounted
	var policy: Dictionary
	func query(domain: String, path: String, id: String) -> Dictionary:
		if domain == "item.equipment" and id == "weapon-display": return {"ok":true,"record":{"value":policy.duplicate(true)}}
		return definitions.query(domain,path,id)

func stock(file: String, id: String) -> Dictionary:
	for entry: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://content/"+file)).entries:
		if entry.id == id: return entry.value.duplicate(true)
	return {}

func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage; classic_root = fixture.classic_source
	preload("res://tests/starting_coins_fixture.gd").source_only(host)
	expected_remaps = JSON.parse_string(FileAccess.get_file_as_string("res://tests/weapon_material_observation.json")).materials
	if stage in ["materials-mod","materials-definitions"]: install_material_mod()
	if stage == "materials-definitions":
		await material_rejections()
		return finish_course()
	var started := Time.get_ticks_usec()
	host.controller.select_folder(classic_root)
	observations.prepare_usec = Time.get_ticks_usec()-started
	check("complete material composition prepares",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok: observations.failure = host.controller.prepared_content; return result()
	host.controller.continue_to_menu("save" if stage == "materials-writer" else "run"); host.render(); shell.synchronize_startup()
	if stage == "materials-reader":
		await kit_reader()
		return finish_course()
	select_control("Explore Privateer's Hold"); await wait_entry(); await frames(8)
	check("ordinary material PH entry ready",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.failure = core._receipts.get(core.last_intent.id,{}); return result()
	observations.entry_timings = core.provider.timings.duplicate(true)
	key(KEY_X,true); await frames(1); key(KEY_X,false); await frames(3)
	if stage == "materials-info": await material_information()
	else: await material_roster()
	if stage == "materials-writer": await material_save()
	await return_title()
	check("retirement clears material/name caches",true,shell.inventory_view._names.is_empty() and shell.first_person_visuals._textures.is_empty())
	return finish_course()

func material_roster() -> void:
	var records := kit_entries()
	check("thirteen ordinary possessions",13,records.size())
	check("fresh grant work released",{},core.items._fresh_inventory)
	check("construction deliveries released",{},core.items._receipts)
	var view: RefCounted = shell.inventory_view
	var cap: Dictionary = core.items.capacity.projection(core.provider,{"session":view.context.session,"context":view.context.context},view.context.inventory)
	check("real career and carried capacity admit roster",true,cap.ok and cap.load > 0 and cap.load <= cap.capacity)
	var daggers: Array = records.filter(func(r): return r.profile == "dfu-item-113")
	check("ten same-template material variants",10,daggers.size())
	for profile in ["dfu-item-124","dfu-item-127","dfu-item-122"]: check("C1 family retained "+profile,1,records.filter(func(r): return r.profile == profile and r.material == "steel").size())
	var observed := {}
	var first_steel: Dictionary = daggers.filter(func(r): return r.material == "steel")[0]
	var original_presentation: RefCounted = host.controller.providers.presentation
	var stock_name: String = view._name(first_steel)
	var old_epoch: String = view._name_epoch
	var fake_text := preload("res://scripts/session/text_presentation.gd").new()
	fake_text._registry = core.items.definitions; fake_text.locale = "fr"; fake_text.generation = original_presentation.generation+1
	host.controller.providers.presentation = fake_text
	check("locale fallback keeps material text",stock_name,view._name(first_steel))
	check("locale/generation invalidates name epoch",false,old_epoch == view._name_epoch)
	host.controller.providers.presentation = original_presentation; fake_text.dispose()
	view._name(first_steel)
	var hidden_registry := DisplayRegistry.new(); hidden_registry.definitions = core.items.definitions
	hidden_registry.policy = core.items.definitions.query("item.equipment","profiles","weapon-display").record.value
	hidden_registry.policy.profiles["dfu-item-113"] = "hidden-material"
	check("hidden profile returns generic name only","Dagger",preload("res://scripts/ui/inventory_names.gd").resolve(hidden_registry,original_presentation,first_steel).name)
	# Check capacity rejection with an oversized candidate plan. The real owner
	# validates it without committing or granting another possession.
	var intake := first_steel.duplicate(true); intake.quantity = 1000000
	var original_items: Dictionary = core.items._possessions.duplicate(true)
	var rejected: Dictionary = core.items.capacity.validate(core.provider,{"session":view.context.session,"context":view.context.context}, {core.items._id_key(intake.id):intake})
	check("real capacity rejects oversized intake",false,rejected.ok)
	check("rejected capacity leaves roster unchanged",true,Equal.equal_input(original_items,core.items._possessions))
	for record: Dictionary in daggers:
		observed[record.material] = true
		var before: Dictionary = core.items.inspect(view.context.session,record.id).record
		var names: Dictionary = view._name_facts(record)
		var label: String = "Métal lunaire" if record.material == "moon-alloy" else "Acier clair" if stage == "materials-mod" and record.material == "steel" else record.material.capitalize()
		check("readable long name "+record.material,label+" Dagger",names.name)
		check("separate template name "+record.material,"Dagger",names.base)
		var info := preload("res://scripts/ui/inventory_info.gd").describe(view,record)
		check("info uses same material without doubling "+record.material,true,info.contains(label+" Dagger") and not info.contains(label+" "+label))
		var hidden := record.duplicate(true); hidden.state.enchanted = true; hidden.state.resources = {"secret":"Do not reveal me"}
		check("name does not disclose hidden magical payload "+record.material,names.name,view._name(hidden))
		var material: Dictionary = core.items.definition(record.material).record.value
		var base: Dictionary = core.items.definitions.query("item-spell.inputs","catalog",record.profile).record.value.data
		check("base-derived value "+record.material,int(base.basePrice)*int(material.coefficients.value),record.value)
		check("base-derived condition "+record.material,int(int(base.hitPoints)*int(material.coefficients.condition)/4),record.maximum_condition)
		# Existing formula owner is authoritative for exact source pounds and quarter-kg rounding.
		var preview: Dictionary = core.items.preview(core.provider,{"session":view.context.session,"context":view.context.context,"request":"material-preview-"+record.material,"profile":record.profile,"body":record.body,"category":"weapon","material":record.material,"quantity":1})
		check("pure preview preserves approved weight "+record.material,true,preview.ok and preview.record.weight_nanokg == record.weight_nanokg)
		var art: RefCounted = host.controller.providers.inventory_art
		var icon: Dictionary = art.item_icon(record)
		check("real material icon "+record.material,true,icon.ok)
		if icon.ok: assert_inventory_pixels(record,icon)
		await equip_record(record)
		var state: Dictionary = core.player_combat.presentation()
		check("ITEM combat source material "+record.material,record.material,state.source.material)
		check("art source retains current dye "+record.material,record.dye,state.source.appearance.dye)
		assert_material_pose(state)
		await labelled_capture("material-"+record.material+"-idle","PH / "+names.name)
		await sampled_swing(Vector2(0,100),"material-"+record.material)
		var after_swing: Dictionary = core.items.inspect(view.context.session,record.id).record
		for field in ["id","material","dye","value","weight_nanokg","maximum_condition","condition","quantity","custody"]: check("inspection/air swing preserves "+record.material+"/"+field,before[field],after_swing[field])
		# Equipped labels and actual doll composition consume that same instance.
		key(KEY_B,true); await frames(2); key(KEY_B,false); await frames(2); shell.render()
		check("equipped tooltip material "+record.material,true,view.buttons["slot-right-hand"].tooltip_text.contains(names.name))
		var equipment: Dictionary = core.items.equipment.projection(core.provider,view.context)
		var doll: Dictionary = art.paperdoll(core,view.context,equipment)
		check("real doll material layer "+record.material,true,doll.ok and doll.entries.any(func(e): return e.id == record.id and int(e.record) == int(record.visual.record)+1))
		var right_record := record.duplicate(true); right_record.visual.record = int(right_record.visual.record)+1
		var doll_icon: Dictionary = art.item_icon(right_record)
		if doll_icon.ok: assert_inventory_pixels(right_record,doll_icon)
		await labelled_capture("material-"+record.material+"-inventory","PH inventory / "+names.name)
		await inventory_button("exit")
	if stage == "materials-writer": check("all ten classic materials accessible",true,expected_remaps.keys().all(func(id): return observed.has(id)))
	else:
		check("custom name mapping package",true,core.items.definitions.query("item.equipment","profiles","weapon-display").record.fields.materials.provider == "materials.review")
		check("captured loose property wins",777,core.items.definition("moon-alloy").record.value.coefficients.value)
		check("captured loose text wins","Acier clair Dagger",view._name(daggers.filter(func(r): return r.material == "steel")[0]))
	await cosmetic_and_hand(daggers)
	observations.material_samples = _material_samples
	observations.roster = kit_entries()

func assert_inventory_pixels(record: Dictionary, icon: Dictionary) -> void:
	var source: Dictionary = host.controller.providers.classic.inventory_icon_source(int(record.visual.archive),int(record.visual.record))
	var pixels: Dictionary = source.pixels.duplicate(true)
	pixels.ok = true # Reader projection is structural; converter requires attested decode.
	var ramp: Array = expected_remaps.get(record.dye,range(112,128))
	var masks := PackedByteArray(); var metal := 0; var nonmetal := 0
	for index in pixels.indices.size():
		var original: int = pixels.indices[index]
		masks.append(1 if original == 255 else 0)
		if original == 255: pixels.indices[index] = 0
		elif original >= 112 and original <= 127: pixels.indices[index] = ramp[original-112]; metal += 1
		else: nonmetal += 1
	var rgba: Dictionary = Codec.new().rgba(pixels,source.colors,0)
	check("inventory exact source-index RGBA "+record.material+"/"+str(record.visual.record),true,rgba.ok and icon.image.get_data() == rgba.rgba)
	check("inventory 0xff mask retained "+record.material,true,icon.mask == masks)
	check("inventory source includes metal and nonmetal "+record.material,true,metal > 0 and nonmetal > 0)

func assert_material_pose(state: Dictionary) -> void:
	var visual: Control = shell.first_person_visuals
	visual._sample(state,0)
	check("material AV available",true,visual.diagnostic.get("ok",false) and visual._texture != null)
	if visual._texture == null or not visual.diagnostic.get("ok",false): return
	var key: Array = JSON.parse_string(visual.diagnostic.key)
	var codec := Codec.new()
	var pixels := codec.decode(FileAccess.get_file_as_bytes(classic_root.path_join(key[0])),key[0],int(key[1]),int(key[2]))
	var material: String = state.source.material
	var ramp: Array = expected_remaps.get(material,expected_remaps.elven)
	if stage == "materials-mod" and material == "steel": ramp = expected_remaps.silver
	if state.source.appearance.dye != state.source.appearance.default_dye: ramp = expected_remaps[state.source.appearance.dye]
	var metal := 0; var nonmetal := 0; var transparent := 0
	for index in pixels.indices.size():
		var original: int = pixels.indices[index]
		if original >= 112 and original <= 127: pixels.indices[index] = ramp[original-112]; metal += 1
		else: nonmetal += 1; transparent += int(original == 0)
	var colors := codec.palette(FileAccess.get_file_as_bytes(classic_root.path_join("ART_PAL.COL")))
	var rgba := codec.rgba(pixels,colors,0)
	check("first-person exact source indices, hands and alpha "+material,true,rgba.ok and rgba.rgba == visual._texture.get_image().get_data() and metal > 0 and nonmetal > 0 and transparent > 0)
	check("stock material art remains unmirrored",false,visual._mirror)
	_material_samples += 1

func cosmetic_and_hand(daggers: Array) -> void:
	var record: Dictionary = daggers.filter(func(r): return r.material == "iron")[0]
	# Owner-authorized appearance modification is performed while unequipped.
	key(KEY_B,true); await frames(2); key(KEY_B,false); await frames(2); shell.render()
	var view: RefCounted = shell.inventory_view
	await inventory_button("mode-equip")
	if view._equipment.items.values().any(func(e): return "right-hand" in e.reserves): await inventory_button("slot-right-hand")
	await inventory_button("exit")
	var before: Dictionary = core.items.inspect(view.context.session,record.id).record
	var request := {"session":view.context.session,"context":view.context.context,"request":"material-cosmetic-review"}
	var changed: Dictionary = core.items.modify(core.provider,request,record.id,{"dye":"daedric"})
	check("supported cosmetic dye override",true,changed.ok)
	if not changed.ok: observations.cosmetic_failure = changed; return
	var after: Dictionary = changed.record
	for field in ["id","material","value","weight_nanokg","maximum_condition","condition","quantity","custody"]: check("cosmetic preserves "+field,before[field],after[field])
	var recalculated: Dictionary = core.items.recalculate(core.provider,request,record.id)
	check("recalculation keeps cosmetic override",true,recalculated.ok and recalculated.record.dye == "daedric" and recalculated.record.condition == before.condition)
	# Existing owner wear path, without a new game repair/dye service.
	var live: Dictionary = core.items._possessions[core.items._id_key(record.id)]
	live.condition = maxi(1,live.condition-3); live.revision += 1
	observations.controlled_wear = "Fixture seeds an owned worn item directly; no production wear/repair service changed."
	after = core.items.inspect(view.context.session,record.id).record
	await equip_record(after,"left-hand")
	key(KEY_Z,true); await frames(2); key(KEY_Z,false); await frames(3)
	check("stock selects left material source","left",core.player_combat.presentation().hand)
	check("cosmetic does not change combat material","iron",core.player_combat.presentation().source.material)
	assert_material_pose(core.player_combat.presentation())
	await sampled_swing(Vector2(-100,0),"material-iron-daedric-dye-left")
	check("inspection cannot repair worn override",after.condition,core.items.inspect(view.context.session,record.id).record.condition)
	var other: Dictionary = daggers.filter(func(r): return r.material == "steel")[0]
	check("same-template dye does not recolor sibling","steel",core.items.inspect(view.context.session,other.id).record.dye)
	await labelled_capture("material-cosmetic-left","PH / Iron Dagger, explicit Daedric dye, selected left")

func material_save() -> void:
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	var identity := await save_named("PH ten material continuation")
	check("material native save commits",true,not identity.is_empty())
	if identity.is_empty(): return
	var saved := snapshot()
	check("material native capture",true,saved.item.get("ok",false))
	write(sandbox.path_join("expected-kit.json"),Bundle.json_bytes({"identity":identity,"state":saved,"source":core.player_combat.presentation().source}).get_string_from_utf8())
	var hold: int = core.gates.acquire("ph-combat-load-observation","",["simulation","input"])
	await load_slot(identity)
	check("material same-process load",true,core.snapshot().ready)
	if core.snapshot().ready:
		shell.pause(); shell.render()
		var actual := snapshot()
		check("material same-process ITEM exact",true,Equal.equal_input(saved.item.get("payload"),actual.item.get("payload")))
		check("same-process load grants nothing",13,core.items._possessions.size())
	core.gates.release(hold,"ph-combat-load-observation")

func restored_material_source(expected: Dictionary) -> void:
	var source: Dictionary = core.player_combat.presentation().source
	for field in ["id","profile","material","hand","appearance","condition"]: check("cold selected source "+field,true,Equal.equal_input(expected.source[field],source[field]))
	assert_material_pose(core.player_combat.presentation())

func patch_file(path: String, domain: String, entries: Array, operation := "patch", resource := "profiles") -> void:
	write(path,JSON.stringify({"domain":domain,"path":resource,"operation":operation,"entries":entries}))

func install_material_mod() -> void:
	var root: String = host.controller.mods.root.path_join("Mods/MaterialReview")
	var package := manifest("materials.review")
	package.content = ["material.json","template.json","equipment.json","combat.json","visual.json","display.json","kit.json","names.csv"]
	package.capabilities = ["data.item-construction-v1","data.item-equipment-v1","data.physical-combat-v1","data.first-person-visuals-v1","data.m2-scenario-v1","text-catalog-v1"]
	write(root.path_join("mod.json"),JSON.stringify(package))
	var material := stock("items/construction.json","elven")
	material.coefficients.value = 555; material.provenance = {"source":"C2 installed material fixture"}
	patch_file(root.path_join("material.json"),"item.construction",[{"id":"moon-alloy","value":material}],"add")
	var template := stock("items/construction.json","dfu-item-113")
	template.materials.append("moon-alloy")
	patch_file(root.path_join("template.json"),"item.construction",[{"id":"dfu-item-113","value":{"materials":template.materials}}])
	var equipment := stock("items/equipment.json","stock-dfu-item-113")
	equipment.materials["moon-alloy"] = []
	var protection := stock("items/protection.json","protection-dfu-item-113")
	protection.values.weapon["moon-alloy"] = 0
	patch_file(root.path_join("equipment.json"),"item.equipment",[{"id":"stock-dfu-item-113","value":{"materials":equipment.materials}},{"id":"protection-dfu-item-113","value":{"values":protection.values}}])
	var physical := stock("combat/physical.json","stock")
	physical.ranks["moon-alloy"] = 7
	var weapon := stock("combat/physical.json","dfu-item-113")
	weapon.material_accuracy["moon-alloy"] = 17; weapon.material_damage["moon-alloy"] = 2
	patch_file(root.path_join("combat.json"),"combat.physical",[{"id":"stock","value":{"ranks":physical.ranks}},{"id":"dfu-item-113","value":{"material_accuracy":weapon.material_accuracy,"material_damage":weapon.material_damage}}])
	var visual := stock("combat/first_person.json","stock")
	visual.materials["moon-alloy"] = expected_remaps.elven
	visual.materials.steel = expected_remaps.iron
	patch_file(root.path_join("visual.json"),"av.first-person",[{"id":"stock","value":{"materials":visual.materials}}])
	visual.materials.steel = expected_remaps.silver
	patch_file(host.controller.mods.root.path_join("Overrides/material-visual.json"),"av.first-person",[{"id":"stock","value":{"materials":visual.materials}}])
	var display := stock("items/weapon_display.json","weapon-display")
	display.materials["moon-alloy"] = {"collection":"weapon-materials","key":"moon"}
	patch_file(root.path_join("display.json"),"item.equipment",[{"id":"weapon-display","value":{"materials":display.materials}}])
	var requirements: Dictionary = stock("scenarios/ph_geometry.json",Scenario.ENTRY_KEY).requirements
	requirements.possessions.entries[-1].material = "moon-alloy"
	patch_file(root.path_join("kit.json"),"session.scenarios",[{"id":Scenario.ENTRY_KEY,"value":{"requirements":requirements}}],"patch","catalog")
	var header := "schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value\n"
	write(root.path_join("names.csv"),header+"text-catalog-v1,text-token-v1,weapon-materials,en,moon,add,en,false,false,,false,Métal lunaire\ntext-catalog-v1,text-token-v1,weapon-materials,en,steel,replace,en,false,false,,false,Acier sombre\n")
	write(host.controller.mods.root.path_join("Overrides/material-names.csv"),header+"text-catalog-v1,text-token-v1,weapon-materials,en,steel,replace,en,false,false,,false,Acier clair\n")
	material.coefficients.value = 777
	patch_file(host.controller.mods.root.path_join("Overrides/material-property.json"),"item.construction",[{"id":"moon-alloy","value":{"coefficients":material.coefficients}}])
	host.controller.mods.rescan()
	if not host.controller.mods.rows().any(func(r): return r.id == "materials.review" and r.enabled): host.controller.mods.edit("materials.review","toggle")

func material_rejections() -> void:
	var root: String = host.controller.mods.root.path_join("Mods/MaterialReview")
	var display_path := root.path_join("display.json")
	var good := FileAccess.get_file_as_string(display_path)
	var display := stock("items/weapon_display.json","weapon-display")
	display.materials["moon-alloy"] = {"collection":"weapon-materials","key":"missing-name"}
	patch_file(display_path,"item.equipment",[{"id":"weapon-display","value":{"materials":display.materials}}])
	host.controller.mods.rescan(); host.controller.select_folder(classic_root)
	check("actual publication rejects missing material text",false,host.controller.prepared_content.get("ok",false))
	check("failed material publication leaves active DATA empty",true,host.controller.providers.definitions._active.is_empty())
	write(display_path,good); host.controller.mods.rescan(); host.controller.check_content()
	check("valid material package recovers atomically",true,host.controller.prepared_content.get("ok",false))
	if not host.controller.prepared_content.get("ok",false): observations.failure = host.controller.prepared_content; return
	var resources: Dictionary = host.controller.providers.definitions._candidate.resources.duplicate(true)
	var kit: Dictionary = stock("scenarios/ph_geometry.json",Scenario.ENTRY_KEY).requirements.possessions
	var Kit = preload("res://scripts/data/slice_item_kit.gd")
	check("thirteen entries validate","",Kit.reason(kit))
	while kit.entries.size() < 16:
		var entry: Dictionary = kit.entries[0].duplicate(true); entry.id = "extra-"+str(kit.entries.size()); kit.entries.append(entry)
	check("sixteen bounded entries validate","",Kit.reason(kit))
	var extra: Dictionary = kit.entries[0].duplicate(true); extra.id = "extra-16"; kit.entries.append(extra)
	check("seventeen entries reject",false,Kit.reason(kit).is_empty())
	kit.entries.resize(13)
	kit.entries[0].material = "missing-material"
	check("missing material rejects at kit boundary",false,Kit.reference_reason(resources,kit).is_empty())
	kit = stock("scenarios/ph_geometry.json",Scenario.ENTRY_KEY).requirements.possessions
	var career: Dictionary = resources["char.inputs:catalog"].records.get("class-00",{}).get("value",{}) if resources.has("char.inputs:catalog") else {}
	# Find the real DATA career record by stable identity, not an invented flag.
	for resource: Dictionary in resources.values():
		if resource.records.has("class-00"): career = resource.records["class-00"].value
	check("career rejection uses actual decoded Mage",true,career.get("data",{}).get("flags") is Dictionary)
	check("actual Mage career rejects C1 axe/blade roster",false,Kit.actor_reason(resources,kit,career).is_empty())
	var visual := stock("combat/first_person.json","stock")
	var adapter := preload("res://scripts/data/first_person_visuals.gd").new()
	visual.materials.silver = [1,2]
	check("malformed palette rejects",false,adapter.validate_record("stock",visual).is_empty())
	visual = stock("combat/first_person.json","stock"); visual.materials.erase("silver")
	resources["av.first-person:profiles"].records.stock.value = visual
	check("missing required weapon remap rejects",true,adapter.validate_references(resources).any(func(issue): return issue.get("target") == "silver" and issue.get("reason") == "Required classic weapon material remap absent."))
	var policy: Dictionary = resources["item.equipment:profiles"].records["weapon-display"].value.duplicate(true)
	policy.materials.erase("silver")
	check("missing disclosed material mapping rejects",true,not Display.references(resources,policy).is_empty())
	policy = resources["item.equipment:profiles"].records["weapon-display"].value.duplicate(true)
	policy.profiles["dfu-item-113"] = "hidden-material"
	check("narrow hidden-material policy is authorable","",Display.validate(policy))
	check("unsupported dye code stays rejected",[],Dye.weapon_remap(17))
	host.controller.continue_to_menu("run"); host.render(); shell.synchronize_startup()
	check("valid content publishes after rejection probes",true,not host.controller.providers.definitions._active.is_empty())
	check("palette byte validation at ready classic reader","invalid_weapon_remap",host.controller.providers.classic.weapon_image("WEAPON02.CIF",0,0,[999,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15]).get("kind"))
	check("no inspection grants items",0,core.items._possessions.size())

func material_information() -> void:
	var view: RefCounted = shell.inventory_view
	var records := kit_entries()
	var before: Dictionary = core.items._possessions.duplicate(true)
	key(KEY_B,true); await frames(2); key(KEY_B,false); await frames(2); shell.render()
	check("ordinary inventory exposes thirteen entries",13,records.size())
	for record: Dictionary in records:
		var id: String = "item-carried-"+record.id.category+"-"+record.id.number
		var expected: String = record.material.capitalize()+" "+view._name_facts(record).base
		var button: Button = view.buttons.get(id)
		check("ordinary carried tooltip "+expected,expected,button.tooltip_text if button != null else "")
		if button == null: continue
		button.grab_focus(); await frames(3)
		var visible: Rect2 = view._scrollers.carried.get_global_rect().intersection(button.get_global_rect())
		check("stock focus/scroll reaches "+expected,true,button.is_visible_in_tree() and visible.size.is_equal_approx(button.get_global_rect().size))
		button.mouse_entered.emit()
		check("stock hover material "+expected,true,view._pane_nodes["hover-details"].text.contains(expected))
		await inventory_button("mode-info")
		await inventory_button(id)
		check("stock Info handler displays "+expected,true,view.feedback.contains(expected) and not view.feedback.contains(record.material.capitalize()+" "+expected))
		if record.profile == "dfu-item-113" and record.material in ["silver","elven","daedric"]: await capture(host,"material-info-"+record.material)
		await inventory_button("notice/dismiss")
	check("hover/Info leaves every possession exact",true,Equal.equal_input(before,core.items._possessions))
	await inventory_button("exit")
	key(KEY_B,true); await frames(2); key(KEY_B,false); await frames(2); shell.render()
	check("closing/reopening does not regrant",13,core.items._possessions.size())
	check("closing/reopening does not change state",true,Equal.equal_input(before,core.items._possessions))
	await inventory_button("exit")
	var record: Dictionary = records[0]
	var live: Dictionary = core.items._possessions[core.items._id_key(record.id)]
	live.state.enchanted = true
	var request := {"session":view.context.session,"context":view.context.context,"request":"reject-special-cosmetic"}
	var rejected: Dictionary = core.items.modify(core.provider,request,record.id,{"dye":"daedric"})
	check("effect-bearing appearance remains gated","unsupported",rejected.get("kind"))
	check("rejected appearance keeps dye",record.dye,live.dye)
	live.state.enchanted = false
	check("negative probe restores unchanged input",true,Equal.equal_input(before,core.items._possessions))
