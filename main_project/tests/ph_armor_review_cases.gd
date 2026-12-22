extends "res://tests/ph_armor_cases.gd"
## Independent A1 mod review: aliased profiles/categories/dyes and hidden display.
const PROFILE := "review-cuirass"
const BASE_NAME := "Cuirasse étincelante %qua {base} kilograms"
const HIDE_NAME := "Peau %qua {cuir} kilograms"

func install_review() -> void:
	install_armor_mod()
	var manifest_path := armor_root.path_join("mod.json")
	var package: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(manifest_path))
	package.content.append_array(["review-construction.json","review-equipment.json","review-display.json","review-outfit.json","review-base.json","review-names.csv","zz-review.json"])
	package.capabilities.append("data.item-spell-inputs-v1")
	write(manifest_path,JSON.stringify(package))
	var policy := stock("items/construction.json","policy")
	policy.dyes.append_array(["review-pearl","review-azure"])
	policy.dye_adapters["review-pearl"] = {"provider":"classic-dye-v1","code":18}
	policy.dye_adapters["review-azure"] = {"provider":"classic-dye-v1","code":21}
	policy.categories["review-hide"] = {"mode":"leather","dye":"review-pearl"}
	var entries := [{"id":"policy","value":policy},{"id":"moon-alloy","value":{"dye":"review-pearl"}}]
	for number in range(102,113):
		var id := "dfu-item-"+str(number)
		var dyes: Array = stock("items/construction.json",id).dyes
		dyes.append_array(["review-pearl","review-azure"])
		entries.append({"id":id,"value":{"dyes":dyes}})
	patch_file(armor_root.path_join("review-construction.json"),"item.construction",entries)
	var profile := stock("items/construction.json","dfu-item-102")
	profile.materials = ["moon-alloy"]; profile.dyes = policy.dyes.duplicate()
	profile.styles = {"plate":{"review-cut":1,"review-crest":3},"review-hide":{"review-cut":0}}
	profile.default_dye = "review-pearl"
	patch_file(armor_root.path_join("review-profile.json"),"item.construction",[{"id":PROFILE,"value":profile}],"add")
	package.content.append("review-profile.json")
	# Addition precedes later patches; profile discovery is through ordinary DATA.
	package.content.erase("review-profile.json"); package.content.insert(0,"review-profile.json")
	write(manifest_path,JSON.stringify(package))
	var mapping := stock("items/equipment.json","stock-dfu-item-102")
	mapping.profile = PROFILE; mapping.categories = {"plate":[],"review-hide":[]}; mapping.materials = {"none":[],"moon-alloy":[]}; mapping.protection = "review-cuirass-protection"
	var protection := stock("items/protection.json","protection-dfu-item-102")
	protection.values = {"plate":{"none":0,"moon-alloy":-47},"review-hide":{"none":-17,"moon-alloy":0}}
	patch_file(armor_root.path_join("review-equipment.json"),"item.equipment",[{"id":"stock-"+PROFILE,"value":mapping},{"id":"review-cuirass-protection","value":protection}],"add")
	var display := stock("items/weapon_display.json","weapon-display")
	display.armor.profiles[PROFILE] = "ordinary-material"
	display.armor.profiles["dfu-item-107"] = "hidden-material"
	display.armor.profiles["dfu-item-112"] = "hidden-material"
	display.armor.categories["review-hide"] = {"collection":"weapon-materials","key":"review-hide"}
	patch_file(armor_root.path_join("review-display.json"),"item.equipment",[{"id":"weapon-display","value":{"armor":display.armor}}])
	var scenario: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(armor_root.path_join("outfit.json"))).entries[0].value
	for choice: Dictionary in scenario.outfits:
		if choice.id != "ph-armor-steel": continue
		choice.kit.entries[0].profile = PROFILE; choice.kit.entries[0].style = "review-cut"
		choice.kit.entries[1] = {"id":"review-hide-cuirass","profile":PROFILE,"category":"review-hide","body":"male-khajiit","style":"review-cut"}
	patch_file(armor_root.path_join("review-outfit.json"),Scenario.DOMAIN,[{"id":Scenario.ENTRY_KEY,"value":{"outfits":scenario.outfits}}],"patch","catalog")
	patch_file(armor_root.path_join("review-base.json"),"item-spell.inputs",[{"id":"dfu-item-102","value":{"data":base_item().merged({"name":BASE_NAME},true)}}],"patch","catalog")
	var header := "schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value\n"
	var authored: Dictionary = preload("res://scripts/data/text_author.gd").encode([{"kind":"text","text":HIDE_NAME},{"kind":"record_end"}],[0])
	check("visible authored category label with record-end encodes",true,authored.ok)
	write(armor_root.path_join("review-names.csv"),header+csv_row("review-hide","add",authored.text).replace('"text-token-v1"','"text-author-v1"'))
	patch_file(armor_root.path_join("zz-review.json"),"item.equipment",[{"id":"stock-view","value":{}}])
	host.controller.mods.rescan()

func base_item() -> Dictionary:
	for item: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://content/items/dfu-item-templates.json")):
		if int(item.index) == 102:
			item.dfu_extensions = {}
			return item
	return {}

func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage; classic_root = fixture.classic_source
	expected_remaps = JSON.parse_string(FileAccess.get_file_as_string("res://tests/weapon_material_observation.json")).materials
	expected_remaps["review-pearl"] = expected_remaps.silver
	expected_remaps["review-azure"] = expected_remaps.mithril
	if stage != "armor-review-reader": install_review()
	var started := Time.get_ticks_usec()
	host.controller.select_folder(classic_root)
	observations.prepare_usec = Time.get_ticks_usec()-started
	check("review installed custom profiles/categories/dyes prepare",true,host.controller.prepared_content.get("ok",false))
	if not host.controller.prepared_content.get("ok",false): observations.failure = host.controller.prepared_content; return result()
	if stage == "armor-review-definitions": await definition_review(); return finish_course()
	host.controller.continue_to_menu("save"); host.render(); shell.synchronize_startup()
	if stage == "armor-review-reader": await review_reader(); return finish_course()
	await choose_outfit("ph-armor-steel")
	if not core.snapshot().ready: return result()
	await consumers()
	await return_title()
	return finish_course()

func definition_review() -> void:
	var names_path := armor_root.path_join("review-names.csv")
	var names := FileAccess.get_file_as_string(names_path)
	var empty: Dictionary = preload("res://scripts/data/text_author.gd").encode([{"kind":"record_end"}],[0])
	check("empty rendered author label encodes structurally",true,empty.ok)
	var header := "schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value\n"
	write(names_path,header+csv_row("review-hide","add",empty.text).replace('"text-token-v1"','"text-author-v1"'))
	await reprepare("required armor label with only record-end rejects",false)
	write(names_path,names)
	var path := armor_root.path_join("zz-review.json")
	var dyes: Array = stock("items/construction.json","dfu-item-103").dyes
	# The global dye exists and the template's own default remains valid. Only
	# the compatible material default is excluded from this template.
	dyes.append("review-azure")
	patch_file(path,"item.construction",[{"id":"dfu-item-103","value":{"dyes":dyes}}])
	await reprepare("material default dye outside consuming template rejects",false)
	dyes = stock("items/construction.json","dfu-item-103").dyes; dyes.erase("chain"); dyes.append_array(["review-pearl","review-azure"])
	patch_file(path,"item.construction",[{"id":"dfu-item-103","value":{"dyes":dyes}}])
	await reprepare("category default dye outside consuming template rejects",false)
	var display: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(armor_root.path_join("review-display.json"))).entries[0].value.armor
	for profile in display.profiles: display.profiles[profile] = "hidden-material"
	display.categories = {}; display.format.key = "unused-hidden-armor-format"
	patch_file(path,"item.equipment",[{"id":"weapon-display","value":{"armor":display}}])
	await reprepare("all-hidden armor needs no unused labels or format text",true)
	display.profiles[PROFILE] = "ordinary-material"
	patch_file(path,"item.equipment",[{"id":"weapon-display","value":{"armor":display}}])
	await reprepare("one disclosed armor requires its labels and format text",false)
	patch_file(path,"item.equipment",[{"id":"stock-view","value":{}}])
	await reprepare("review complete final mappings recover",true)
	check("definition review allocates no possessions",0,core.items._possessions.size())

func consumers() -> void:
	var view: RefCounted = shell.inventory_view
	var records := kit_entries()
	var plate: Dictionary = records.filter(func(r): return r.profile == PROFILE and r.category == "plate")[0]
	var hide: Dictionary = records.filter(func(r): return r.profile == PROFILE and r.category == "review-hide")[0]
	var helm: Dictionary = records.filter(func(r): return r.profile == "dfu-item-107")[0]
	var shield: Dictionary = records.filter(func(r): return r.profile == "dfu-item-112")[0]
	check("construction profile differs from resolved base",true,plate.profile != plate.definition.record and plate.definition.record == "dfu-item-102")
	for pair: Array in [[plate,BASE_NAME+" / "+LABEL],[hide,BASE_NAME+" / "+HIDE_NAME]]:
		check("aliased profile uses authoritative base name "+pair[0].category,pair[1],view._name(pair[0]))
		for compact in [false,true]: check("aliased profile Info preserves literals "+pair[0].category+str(compact),true,Info.describe(view,pair[0],compact).contains(pair[1]))
		armor_pixels(pair[0])
	check("same-profile category cache entries differ",false,view._name(plate) == view._name(hide))
	for record: Dictionary in [helm,shield]:
		var base: String = core.items.definitions.query("item-spell.inputs","catalog",record.definition.record).record.value.data.name
		check("authored hidden armor stays generic",base,view._name(record))
		check("hidden Info does not reveal material",false,Info.describe(view,record).contains(LABEL))
	check("captured loose custom property wins",777,core.items.definition("moon-alloy").record.value.coefficients.value)
	check("custom dye identity uses declared alias","review-pearl",plate.dye)
	var capacity: Dictionary = core.items.capacity.projection(core.provider,{"session":view.context.session,"context":view.context.context},view.context.inventory)
	check("review ordinary capacity admitted",true,capacity.ok and capacity.load <= capacity.capacity)
	check("custom material coefficient reaches value",int(base_item().basePrice)*777,plate.value)
	check("custom category uses leather weight",int(round(float(base_item().baseWeight)*500000000)),hide.weight_nanokg)
	check("custom category uses base value",int(base_item().basePrice),hide.value)
	var silver: Dictionary = core.items.preview(core.provider,{"session":view.context.session,"context":view.context.context,"request":"review-real-silver","profile":"dfu-item-104","body":"male-khajiit","category":"plate","material":"silver","style":"2","quantity":1})
	check("custom dye aliases preserve real Silver default",true,silver.ok and silver.record.dye == "silver" and int(silver.record.visual.dye_adapter.code) == 18)
	if silver.ok: armor_pixels(silver.record)
	check("real custom armor equips",true,change_equipment(plate).ok)
	assert_protection()
	check("real hidden shield equips",true,change_equipment(shield).ok)
	assert_protection()
	key(KEY_B,true); await frames(2); key(KEY_B,false); await frames(2); shell.render()
	await inventory_button("mode-info")
	for record: Dictionary in [plate,hide,helm,shield]:
		var key: String = "item-carried-"+record.id.category+"-"+record.id.number
		if record.id in [plate.id,shield.id]: key = "slot-"+("chest" if record.id == plate.id else "left-hand")
		check("review actual stock target exists",true,is_instance_valid(view.buttons.get(key)))
		if not is_instance_valid(view.buttons.get(key)): continue
		view.buttons[key].mouse_entered.emit()
		var hover: Label = view._pane_nodes["hover-details"]
		check("review actual hover uses same facts",true,hover.text.contains(view._name(record)))
		var covered := true
		var name: String = view._name(record)
		for i in name.length():
			if name.unicode_at(i) != 32 and not hover.get_theme_font("font").has_char(name.unicode_at(i)): covered = false
		check("review actual fallback font covers name",true,covered)
		await inventory_button(key)
		check("review actual Info uses same facts",true,view.feedback.contains(view._name(record)))
		if DisplayServer.get_name() != "headless": await capture(host,"armor-review-"+record.category+"-"+record.profile)
		await inventory_button("notice/dismiss")
	await inventory_button("exit")
	var live: Dictionary = core.items._possessions[core.items._id_key(plate.id)]
	live.condition -= 3; live.revision += 1
	plate = live.duplicate(true)
	var equipment: Dictionary = core.items.equipment._actors.duplicate(true)
	var protection: Dictionary = core.actors.protection.projection(view.context.session,"player")
	var request := {"session":view.context.session,"context":view.context.context,"request":"review-armor-cosmetic"}
	var changed: Dictionary = core.items.modify(core.provider,request,plate.id,{"dye":"review-azure","style":"review-crest"})
	check("custom dye/style edit on equipped worn armor",true,changed.ok)
	if not changed.ok: observations.failure = changed; return
	for field in ["id","definition","profile","category","material","condition","maximum_condition","weight_nanokg","value","custody","state"]: check("review cosmetic preserves "+field,true,Equal.equal_input(plate[field],changed.record[field]))
	check("review cosmetic keeps equipment",equipment,core.items.equipment._actors)
	check("review cosmetic keeps protection",protection,core.actors.protection.projection(view.context.session,"player"))
	check("review cosmetic keeps name",view._name(plate),view._name(changed.record))
	var started := Time.get_ticks_usec()
	for query in 1000: view._name(changed.record)
	observations.cached_names_1000_usec = Time.get_ticks_usec()-started
	armor_pixels(changed.record)
	var projected: Dictionary = core.items.equipment.projection(core.provider,view.context)
	var doll: Dictionary = host.controller.providers.inventory_art.paperdoll(core,view.context,projected)
	check("custom profile/dye reaches actual paper doll",true,doll.ok and doll.entries.any(func(e): return e.profile == PROFILE and e.record == int(changed.record.visual.record)))
	if doll.ok: assert_doll(doll)
	if DisplayServer.get_name() != "headless":
		check("cosmetic inventory opens through stock interface",true,shell.open_inventory().ok)
		shell.render(); await frames(2); await capture(host,"armor-review-cosmetic")
		await inventory_button("exit")
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	var identity := await save_named("A1 armor mod review")
	check("review native save commits",true,not identity.is_empty())
	if identity.is_empty(): return
	var saved := snapshot()
	write(sandbox.path_join("expected-review.json"),Bundle.json_bytes({"identity":identity,"item":saved.item,"worn":changed.record}).get_string_from_utf8())

func review_reader() -> void:
	var expected: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(sandbox.path_join("expected-review.json")))
	var hold: int = core.gates.acquire("armor-review-load","",["simulation","input"])
	check("alternative fresh choice validates independently",true,not core.provider.selection("","ph-armor-leather").is_empty())
	await load_slot(expected.identity)
	check("review cold reader enters",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.failure = core._receipts.get(core.last_intent.id,{}); return
	shell.pause(); shell.render()
	check("review cold current ITEM exact",true,Equal.equal_input(expected.item.payload,snapshot().item.get("payload")))
	var record: Dictionary = core.items.inspect(core.snapshot().session,expected.worn.id).record
	check("review cold custom worn armor exact",true,Equal.equal_input(expected.worn,record))
	check("review cold aliased name",BASE_NAME+" / "+LABEL,shell.inventory_view._name(record))
	check("review cold has no grant work",{},core.items._fresh_inventory)
	armor_pixels(record); assert_protection()
	if DisplayServer.get_name() != "headless":
		check("review cold inventory opens through stock interface",true,shell.open_inventory().ok)
		shell.render(); await frames(2); await capture(host,"armor-review-cold")
		await inventory_button("exit")
	core.gates.release(hold,"armor-review-load")
	await return_title()
