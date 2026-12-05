extends "res://tests/ph_material_cases.gd"
## C2 mod-review regressions; real package/loose publication and ordinary PH.
const LABEL := "Métal %qua {lune} kilograms"
const HEADER := "schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value\n"
var review_root := ""
var sprite_bytes := PackedByteArray()

func csv_row(key: String, operation: String, value: String, codec := "text-token-v1", required := "", locale := "en") -> String:
	var fields := ["text-catalog-v1",codec,"weapon-materials",locale,key,operation,"en","false","false",required,"false",value]
	return ",".join(fields.map(func(field): return '"'+field.replace('"','""')+'"'))+"\n"

func install_review() -> void:
	install_material_mod()
	review_root = host.controller.mods.root.path_join("Mods/MaterialReview")
	var package: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(review_root.path_join("mod.json")))
	package.content.append_array(["review-media.json","zz-review-equipment.json"])
	package.capabilities.append("data.media-v1")
	write(review_root.path_join("mod.json"),JSON.stringify(package))
	var image := Image.create(4,4,false,Image.FORMAT_RGBA8)
	image.fill(Color(0.3,0.7,0.9,1)); image.set_pixel(0,0,Color(1,0,1,0)); image.set_pixel(2,2,Color(1,0.2,0.4,0.5))
	image.save_png(review_root.path_join("review.png")); sprite_bytes = image.get_data()
	patch_file(review_root.path_join("review-media.json"),"media.assets",[{"id":"review-image","value":{"schema":"media-declarations-v1","kind":"export","type":"image","file":"review.png","profile":"png-v1"}}],"add","exports")
	patch_file(review_root.path_join("zz-review-equipment.json"),"item.equipment",[{"id":"stock-view","value":{}}])
	var authored: Dictionary = preload("res://scripts/data/text_author.gd").encode([{"kind":"text","text":"Argent édité"},{"kind":"record_end"}],[0])
	check("editable label source encodes",true,authored.ok)
	write(review_root.path_join("names.csv"),HEADER+csv_row("moon","add",LABEL.replace("{","{{").replace("}","}}"))+csv_row("silver","replace",authored.text,"text-author-v1")+csv_row("long-name","replace","{weapon:string:plain} en {material:string:plain}","text-token-v1","material:string:plain|weapon:string:plain"))
	write(host.controller.mods.root.path_join("Overrides/material-names.csv"),HEADER+csv_row("steel","replace","Acier clair")+csv_row("long-name","replace","{weapon:string:plain} / {material:string:plain}","text-token-v1","material:string:plain|weapon:string:plain"))
	var display := stock("items/weapon_display.json","weapon-display")
	display.materials["moon-alloy"] = {"collection":"weapon-materials","key":"moon"}
	display.profiles["dfu-item-124"] = "hidden-material"
	patch_file(review_root.path_join("display.json"),"item.equipment",[{"id":"weapon-display","value":{"materials":display.materials,"profiles":display.profiles}}])
	var visual := review_visual()
	patch_file(review_root.path_join("visual.json"),"av.first-person",[{"id":"stock","value":visual}])
	if stage == "materials-review-definitions":
		# Captured loose bytes stay fixed after first intake. Let this stage edit
		# installed material maps; consumer stage retains the real loose palette.
		patch_file(host.controller.mods.root.path_join("Overrides/material-visual.json"),"av.first-person",[{"id":"stock","value":{"sway":visual.sway}}])
	host.controller.mods.rescan()

func review_visual() -> Dictionary:
	var visual := stock("combat/first_person.json","stock")
	visual.materials["moon-alloy"] = expected_remaps.elven
	visual.profiles["review-sprite"] = {"kind":"sprite","sequences":{"idle":[{"provider":"materials.review","key":"review-image"}]},"strike":0.4,"placements":{"left":{"anchor":[0.7,0.8],"scale":4.0,"mirror":false},"right":{"anchor":[0.7,0.8],"scale":4.0,"mirror":false}},"required":false,"fallback":"dagger"}
	visual.sources["dfu-item-113"] = "review-sprite"
	return visual

func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage; classic_root = fixture.classic_source
	expected_remaps = JSON.parse_string(FileAccess.get_file_as_string("res://tests/weapon_material_observation.json")).materials
	if stage == "materials-review-reader":
		host.controller.select_folder(classic_root)
		check("review reader content prepares",true,host.controller.prepared_content.ok)
		host.controller.continue_to_menu("run"); host.render(); shell.synchronize_startup()
		await kit_reader()
		return finish_course()
	install_review()
	var started := Time.get_ticks_usec()
	host.controller.select_folder(classic_root)
	observations.prepare_usec = Time.get_ticks_usec()-started
	check("review real package prepares",true,host.controller.prepared_content.get("ok",false))
	if not host.controller.prepared_content.get("ok",false): observations.failure = host.controller.prepared_content; return result()
	if stage == "materials-review-definitions":
		definition_review()
		return finish_course()
	host.controller.continue_to_menu("save"); host.render(); shell.synchronize_startup()
	select_control("Explore Privateer's Hold"); await wait_entry(); await frames(8)
	check("review enters ordinary PH",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.failure = core._receipts.get(core.last_intent.id,{}); return result()
	key(KEY_X,true); await frames(1); key(KEY_X,false); await frames(3)
	await consumer_review()
	await material_save()
	await return_title()
	return finish_course()

func recheck(label: String, expected: bool) -> void:
	host.controller.mods.rescan(); host.controller.check_content()
	check(label,expected,host.controller.prepared_content.get("ok",false))
	check(label+" leaves active DATA unpublished",true,host.controller.providers.definitions._active.is_empty())
	observations[label] = host.controller.prepared_content.duplicate(true)

func definition_review() -> void:
	var records: Dictionary = host.controller.providers.definitions._candidate.resources["item.equipment:profiles"].records
	var entries: Array = []
	for id in records:
		if id != "weapon-display": entries.append({"id":id,"value":records[id].value.duplicate(true)})
	var path := review_root.path_join("zz-review-equipment.json")
	patch_file(path,"item.equipment",entries,"replace")
	recheck("missing display service rejects whole replacement",false)
	entries.append({"id":"weapon-display","value":stock("items/equipment.json","stock")})
	patch_file(path,"item.equipment",entries,"replace")
	recheck("wrong-kind display service rejects whole replacement",false)
	patch_file(path,"item.equipment",[{"id":"stock-view","value":{}}])
	var visual := review_visual()
	visual.materials.erase("moon-alloy")
	visual.sources.erase("dfu-item-113-enchanted")
	patch_file(review_root.path_join("visual.json"),"av.first-person",[{"id":"stock","value":visual}])
	recheck("classic fallback requires custom material remap",false)
	visual = review_visual(); visual.materials.erase("moon-alloy"); visual.profiles["review-sprite"].erase("fallback")
	patch_file(review_root.path_join("visual.json"),"av.first-person",[{"id":"stock","value":visual}])
	recheck("enchanted classic source requires custom remap",false)
	visual.sources.erase("dfu-item-113-enchanted")
	patch_file(review_root.path_join("visual.json"),"av.first-person",[{"id":"stock","value":visual}])
	recheck("media-only source needs no classic remap",true)
	patch_file(review_root.path_join("visual.json"),"av.first-person",[{"id":"stock","value":review_visual()}])
	recheck("complete mappings recover final candidate",true)
	var text_path := review_root.path_join("names.csv")
	var valid_text := FileAccess.get_file_as_string(text_path)
	var unsupported: Dictionary = preload("res://scripts/data/text_author.gd").encode([{"kind":"text","text":"Argent"},{"kind":"font","operand":1},{"kind":"record_end"}],[0])
	# Keep exactly one row per target; probe label controls, not CSV duplicates.
	write(text_path,HEADER+csv_row("moon","add",LABEL.replace("{","{{").replace("}","}}"))+csv_row("silver","replace",unsupported.text,"text-author-v1")+csv_row("long-name","replace","{weapon:string:plain} en {material:string:plain}","text-token-v1","material:string:plain|weapon:string:plain"))
	recheck("structured label font remains unsupported",false)
	write(text_path,valid_text); recheck("literal label recovery keeps valid mappings",true)
	host.controller.continue_to_menu("run"); host.render(); shell.synchronize_startup()
	check("valid review package locks normally",true,not host.controller.providers.definitions._active.is_empty())
	check("definition probes grant no items",0,core.items._possessions.size())
	preload("res://tests/item_equipment_mod_cases.gd").new().publication(self,host.controller)

func consumer_review() -> void:
	var view: RefCounted = shell.inventory_view
	var records := kit_entries()
	var custom: Dictionary = records.filter(func(r): return r.material == "moon-alloy")[0]
	var silver: Dictionary = records.filter(func(r): return r.material == "silver")[0]
	var hidden: Dictionary = records.filter(func(r): return r.profile == "dfu-item-124")[0]
	var before: Dictionary = core.items._possessions.duplicate(true)
	check("custom literal name uses loose format","Dagger / "+LABEL,view._name(custom))
	check("editable text record end is accepted","Dagger / Argent édité",view._name(silver))
	check("authorable hidden material stays generic","Mace",view._name(hidden))
	var info := preload("res://scripts/ui/inventory_info.gd")
	check("macro prefix cannot hide an unknown gameplay field",false,info.expand_line("%it_secret",{"%it":"Dagger"},false).ok)
	check("inserted unit-like names stay literal","kilograms %qua",info.expand_line("%it",{"%it":"kilograms %qua"},true).text)
	var sidecar := ConfigFile.new()
	check("raw material text stays out of translation importer",true,sidecar.load("res://content/text/weapon_materials.csv.import") == OK and sidecar.get_value("remap","importer","") == "keep")
	for compact in [false,true]:
		var described: String = info.describe(view,custom,compact)
		check("Info preserves literal macros and long format "+str(compact),true,described.contains("Dagger / "+LABEL))
		check("hidden material never appears in Info "+str(compact),false,info.describe(view,hidden,compact).contains("Acier"))
	check("physical information is read only",true,Equal.equal_input(before,core.items._possessions))
	key(KEY_B,true); await frames(2); key(KEY_B,false); await frames(2); shell.render()
	for record: Dictionary in [custom,silver,hidden]:
		var expected: String = "Dagger / "+LABEL if record.id == custom.id else "Dagger / Argent édité" if record.id == silver.id else "Mace"
		var id: String = "item-carried-"+record.id.category+"-"+record.id.number
		check("actual modded carried tooltip",expected,view.buttons[id].tooltip_text)
		view.buttons[id].mouse_entered.emit()
		check("actual modded hover",true,view._pane_nodes["hover-details"].text.contains(expected))
		var hover: Label = view._pane_nodes["hover-details"]
		var covered := true
		for index in expected.length():
			if expected.unicode_at(index) != 32 and not hover.get_theme_font("font").has_char(expected.unicode_at(index)): covered = false
		check("actual hover font covers mod name",true,covered)
		check("hover restores classic font for ASCII-only name",true,record.id != hidden.id or hover.get_theme_font("font") == host.controller.providers.inventory_art.popup_font(ThemeDB.fallback_font))
		await inventory_button("mode-info"); await inventory_button(id)
		check("actual modded Info",true,view.feedback.contains(expected))
		if DisplayServer.get_name() != "headless": await capture(host,"review-info-"+record.material+"-"+record.profile)
		await inventory_button("notice/dismiss")
	await inventory_button("exit")
	await equip_record(custom)
	assert_material_pose(core.player_combat.presentation())
	if DisplayServer.get_name() != "headless": await capture(host,"review-custom-sprite")
	key(KEY_B,true); await frames(2); key(KEY_B,false); await frames(2); shell.render()
	await inventory_button("mode-equip"); await inventory_button("slot-right-hand"); await inventory_button("exit")
	var live: Dictionary = core.items._possessions[core.items._id_key(custom.id)]
	live.condition -= 3; live.revision += 1 # Explicit worn fixture, no wear/repair service added.
	var worn: Dictionary = live.duplicate(true)
	var request := {"session":view.context.session,"context":view.context.context,"request":"review-custom-cosmetic"}
	var changed: Dictionary = core.items.modify(core.provider,request,custom.id,{"dye":"daedric"})
	check("custom material accepts supported cosmetic dye",true,changed.ok)
	if not changed.ok: observations.cosmetic_failure = changed; return
	for field in ["id","material","condition","maximum_condition","value","weight_nanokg","quantity","custody","state"]: check("custom cosmetic preserves "+field,true,Equal.equal_input(worn[field],changed.record[field]))
	var rebuilt: Dictionary = core.items.recalculate(core.provider,request,custom.id)
	check("worn custom recalculation does not repair",true,rebuilt.ok and rebuilt.record.condition == worn.condition and rebuilt.record.dye == "daedric")
	await equip_record(changed.record,"left-hand")
	key(KEY_Z,true); await frames(2); key(KEY_Z,false); await frames(3)
	check("custom selected hand","left",core.player_combat.presentation().hand)
	assert_material_pose(core.player_combat.presentation())
	await sampled_swing(Vector2(0,100),"review-custom-classic-fallback-dyed")
	check("custom cosmetic retains declared mechanics","moon-alloy",core.player_combat.presentation().source.material)
	check("custom wear remains after presentation",worn.condition,core.items.inspect(view.context.session,custom.id).record.condition)
	observations.custom = core.items.inspect(view.context.session,custom.id).record
	check("loose property wins declared coefficient",777,core.items.definition("moon-alloy").record.value.coefficients.value)

func assert_material_pose(state: Dictionary) -> void:
	var visual: Control = shell.first_person_visuals
	visual._sample(state,0)
	if visual.diagnostic.get("kind") == "sprite":
		var original: Dictionary = host.controller.providers.media.export_resource("materials.review","review-image","image")
		check("arbitrary mod sprite remains exact and unrecolored",true,original.ok and visual._texture.get_image().get_data() == original.resource.image.get_data())
		check("media source retains current ITEM material","moon-alloy",state.source.material)
		return
	super.assert_material_pose(state)
