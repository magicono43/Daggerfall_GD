extends RefCounted
## A fixed treasure source exercises stock automatic equip through the actual
## carried-item controls. Only the two mod cases change equipment profiles.
const Bundle = preload("res://scripts/save/generation_bundle.gd")

static func install(t: RefCounted) -> void:
	var mods: RefCounted = t.host.controller.mods
	var loose: String = mods.root.path_join("Overrides")
	var chances: Dictionary = t.stock("items/loot.json","ph-ordinary-table").chances
	for key in chances: chances[key] = 0
	chances.AM = 1
	chances.CL = 2
	var stages := []
	var pools := []
	for profile: String in ["dfu-item-192","dfu-item-186"]:
		var direct: Dictionary = t.stock("items/loot.json","ph-ordinary-clothing-female")
		direct.candidates = [profile]
		var mapped: Dictionary = t.stock("items/loot.json","ph-player-clothing")
		mapped.forms.breton.female.pool = "fixed-"+profile
		pools.append({"id":"fixed-"+profile,"value":direct})
		pools.append({"id":"mapped-"+profile,"value":mapped})
		stages.append({"id":profile,"mode":"guaranteed","chance":100,"count":1,
			"pool":"mapped-"+profile,"provenance":{"source":"Equipment review"}})
	t.patch_file(loose.path_join("outfit-pools.json"),"item.loot",pools,"add","catalog")
	t.patch_file(loose.path_join("outfit-table.json"),"item.loot",[
		{"id":"ph-ordinary-table","value":{"gold":[4,4],"chances":chances}},
		{"id":"ph-ordinary-treasure","value":{"probability":"count-v1","stages":stages}},
		{"id":"ph-ordinary-armor","value":{"candidates":["dfu-item-108"]}},
		{"id":"ph-ordinary-clothing-female","value":{"candidates":["dfu-item-191"]}}],"patch","catalog")
	if t.stage not in ["outfit-installed","outfit-loose"]: return
	var root: String = mods.root.path_join("Mods/Outfit")
	var package: Dictionary = t.manifest("outfit.rules")
	package.capabilities = ["data.item-equipment-v1"]
	package.content = ["placements.json"]
	t.write(root.path_join("mod.json"),JSON.stringify(package))
	var inner := {"slot":"cloak-first","reserves":["cloak-first"],"conflicts":[]}
	var outer := {"slot":"cloak-second","reserves":["cloak-second"],"conflicts":[]}
	t.patch_file(root.path_join("placements.json"),"item.equipment",[
		{"id":"stock-dfu-item-191","value":{"placements":[inner,outer]}},
		{"id":"stock-dfu-item-186","value":{"placements":[{"slot":"shoes","reserves":["shoes"],"conflicts":[]}]}}])
	if t.stage == "outfit-loose":
		t.patch_file(loose.path_join("outer.json"),"item.equipment",[
			{"id":"stock-dfu-item-191","value":{"placements":[outer,inner]}}])
	mods.rescan()
	if not mods.rows().any(func(r): return r.id == package.id and r.enabled): mods.edit(package.id,"toggle")

static func feet(t: RefCounted) -> int:
	return t.core.actors.protection.projection(t.core.snapshot().session,t.core.player_actor).values.feet

static func equip(t: RefCounted, item: Dictionary, label: String) -> bool:
	var ui: RefCounted = t.shell.inventory_view
	var filter := "equipment" if item.kind == "armor" else "misc"
	if ui.category != filter: await t.pointer_button("filter-"+filter)
	var button: String = "item-carried-item-"+item.id.number
	t.check(label+" carried",true,ui.buttons.has(button))
	if not ui.buttons.has(button): return false
	ui.buttons[button].grab_focus()
	await t.frames(3)
	await t.pointer_button(button)
	var worn: Dictionary = t.core.items.inspect(ui.context.session,item.id).record
	t.check(label+" equipped",true,worn.state.equipped)
	return worn.state.equipped

static func check_unchanged(t: RefCounted, item: Dictionary, label: String, expected := "displacement_denied") -> void:
	var ui: RefCounted = t.shell.inventory_view
	var owner: Object = ui.requester.get_ref()
	var equipment: RefCounted = t.core.items.equipment
	var before: Dictionary = equipment.projection(owner,ui.context)
	var request: Dictionary = ui.context.duplicate(true)
	request.erase("remote")
	request.erase("world_access")
	request.merge({"request":ui._request_id(),"action":"equip","id":item.id,"slot":"","displace":false,
		"item_revision":t.core.items.inspect(ui.context.session,item.id).record.revision,"equipment_revision":before.revision})
	var protection := feet(t)
	var outcome: Dictionary = equipment.execute(owner,request)
	if outcome.ok: equipment.release_delivery(owner,request)
	t.check(label+" outcome",expected,outcome.get("kind"))
	t.check(label+" arrangement and protection",[before,protection],[equipment.projection(owner,ui.context),feet(t)])

static func bindings(t: RefCounted) -> Dictionary:
	var slots := {}
	for row: Dictionary in t.shell.inventory_view._equipment.items.values():
		slots[row.slot] = row.id
	return slots

static func run(t: RefCounted) -> void:
	var r: Dictionary = t.focus_record()
	t.check("Outfit source found",true,not r.is_empty())
	if r.is_empty(): return
	var gear := {}
	for item: Dictionary in t.core.items.collections._records(r.container):
		if item.kind == "money": continue
		var id: String = item.profile
		if gear.has(id): id += "-extra"
		gear[id] = item
	var expected := ["dfu-item-108","dfu-item-186","dfu-item-191","dfu-item-191-extra","dfu-item-192"]
	var found: Array = gear.keys()
	found.sort()
	t.check("Five fixed equipment drops",expected,found)
	if found != expected: return
	t.key(KEY_S,true); await t.frames(16); t.key(KEY_S,false); await t.frames(3)
	if not await t.open_target(Vector3(r.placement[0],r.placement[1]+0.12,r.placement[2])): return
	var ui: RefCounted = t.shell.inventory_view
	await t.pointer_button("mode-remove")
	for item: Dictionary in gear.values():
		var button: String = "item-remote-item-"+item.id.number
		t.check("Take "+item.id.number,true,ui.buttons.has(button))
		if not ui.buttons.has(button): return
		await t.pointer_button(button)
	await t.pointer_button("mode-equip")
	var stacking: bool = t.stage in ["outfit-installed","outfit-loose"]
	var inner_first: bool = t.stage == "outfit-installed"
	if stacking:
		var definitions: RefCounted = t.core.items.definitions
		var cloak: Dictionary = definitions.query("item.equipment","profiles","stock-dfu-item-191").record
		var footwear: Dictionary = definitions.query("item.equipment","profiles","stock-dfu-item-186").record
		t.check("Cloak placement provider","outfit.rules" if inner_first else "@loose",cloak.fields.placements.provider)
		t.check("Footwear placement provider","outfit.rules",footwear.fields.placements.provider)
	var first := "cloak-first" if inner_first else "cloak-second"
	var second := "cloak-second" if inner_first else "cloak-first"
	var casual: Dictionary = gear["dfu-item-191"]
	var formal: Dictionary = gear["dfu-item-192"]
	var extra: Dictionary = gear["dfu-item-191-extra"]
	var shoes: Dictionary = gear["dfu-item-186"]
	var boots: Dictionary = gear["dfu-item-108"]
	if not await equip(t,casual,"Casual cloak"): return
	var slots := {first:casual.id}
	t.check("First cloak and interior",[slots,first],[bindings(t),ui._pane_nodes.paperdoll.pose.interior])
	check_unchanged(t,casual,"Re-equip","unchanged")
	if not await equip(t,formal,"Formal cloak"): return
	slots[second] = formal.id
	t.check("Second cloak uses open slot",slots,bindings(t))
	var pose: Dictionary = ui._pane_nodes.paperdoll.pose
	t.check("Outermost interior and fronts",["cloak-second",["cloak-first","cloak-second"]],[pose.interior,pose.draw_order])
	await t.stock_capture("outfit-two-cloaks")
	check_unchanged(t,extra,"Full cloak refusal")
	if not await equip(t,extra,"Third cloak"): return
	slots[first] = extra.id
	t.check("Only preferred cloak replaced",slots,bindings(t))
	var returned: Dictionary = t.core.items.inspect(ui.context.session,casual.id).record
	t.check("Displaced cloak preserved",[false,ui.context.inventory,casual.condition],[returned.state.equipped,returned.custody.container,returned.condition])
	var base := feet(t)
	if not await equip(t,boots,"Armor boots"): return
	var armored := feet(t)
	t.check("Boot protection active",true,armored < base)
	if not stacking: check_unchanged(t,shoes,"Boot replacement refusal")
	if not await equip(t,shoes,"Shoes"): return
	slots.shoes = shoes.id
	if stacking: slots.feet = boots.id
	# DaggerfallEntity.UpdateEquippedArmorValues includes shoes (186) but not sandals.
	var with_shoes := (armored if stacking else base)-15
	t.check("Shoes and actual protection",[slots,with_shoes],[bindings(t),feet(t)])
	t.observations.outfit = {"slots":bindings(t),"bare":base,"boots":armored,"with_shoes":feet(t)}
	await t.stock_capture("outfit-footwear")
	if stacking: return
	check_unchanged(t,boots,"Shoe replacement refusal")
	if not await equip(t,boots,"Re-equip displaced boots"): return
	slots.erase("shoes")
	slots.feet = boots.id
	t.check("Reverse replacement and protection",[slots,armored],[bindings(t),feet(t)])
	if not await equip(t,shoes,"Re-equip displaced shoes"): return
	t.check("Removed boots no longer protect",with_shoes,feet(t))
	if t.stage == "outfit-writer" and t.result().ok:
		await t.close_inventory_gold()
		var branch: Dictionary = await t.treasure_branch("outfit")
		if branch.is_empty(): return
		branch.feet = with_shoes
		t.write(t.sandbox.path_join("treasure-expected.json"),Bundle.json_bytes({"branches":{"outfit":branch}}).get_string_from_utf8())
