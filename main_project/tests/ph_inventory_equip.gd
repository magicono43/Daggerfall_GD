extends RefCounted
## Focused PH stock controls. Add ordinary arrows to the melee kit so its
## carried list includes both weapons and ammunition without a second trip.
static func install(t: RefCounted) -> void:
	var mods: RefCounted = t.host.controller.mods
	var loose: String = mods.root.path_join("Overrides")
	var scenario: Dictionary = t.stock("scenarios/ph_geometry.json","privateers-hold-geometry")
	var archer: Dictionary = scenario.outfits.filter(func(v): return v.id == "ph-archer-kit")[0]
	var arrow: Dictionary = archer.kit.entries.filter(func(v): return v.profile == "dfu-item-131")[0]
	scenario.requirements.possessions.entries.append(arrow)
	t.patch_file(loose.path_join("kit.json"),"session.scenarios",[
		{"id":"privateers-hold-geometry","value":{"requirements":scenario.requirements}}],"patch","catalog")
	if t.stage != "equip-mod": return
	var root: String = mods.root.path_join("Mods/Equipment")
	var package: Dictionary = t.manifest("equipment.feedback")
	package.capabilities = ["data.item-equipment-v1","text-catalog-v1"]
	package.content = ["inventory.json","hud.csv"]
	t.write(root.path_join("mod.json"),JSON.stringify(package))
	t.patch_file(root.path_join("inventory.json"),"item.equipment",[{"id":"stock-view","value":{
		"carried_mode":"info","doll_right_click":false,"equip_messages":{
			"broken":"Repair %it.","career_restriction":"Unavailable to this class.","unmapped_ammo":"Keep arrows in your pack."}}}])
	var header := "schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value\n"
	t.write(root.path_join("hud.csv"),header+"text-catalog-v1,text-token-v1,hud,en,combat.equipping,replace,en,false,false,item:string:plain,false,Preparing {item:string:plain}\n")
	var notices: Dictionary = t.stock("ui/hud.json","minimal").notices
	notices.routes["combat.equipped"] = "off"
	t.patch_file(loose.path_join("mute.json"),"ui.hud",[{"id":"minimal","value":{"notices":notices}}])
	mods.rescan()
	if not mods.rows().any(func(r): return r.id == package.id and r.enabled): mods.edit(package.id,"toggle")

static func messages(t: RefCounted, key: String) -> Array:
	var notices: RefCounted = t.shell.gameplay_hud.notices
	var rows: Array = [notices.current]+notices.queued
	return rows.filter(func(v): return v.get("key") == key).map(func(v): return [v.context,v.text,v.count])

static func dismiss(t: RefCounted, name_: String, expected: String) -> bool:
	var view: RefCounted = t.shell.inventory_view
	t.check(name_+" message",expected,view.feedback)
	if view.feedback.is_empty(): return expected.is_empty()
	t.check(name_+" blocks equip",true,view.buttons["mode-equip"].disabled)
	await t.stock_capture(name_)
	await t.pointer_button("notice/dismiss")
	t.check(name_+" dismissal stays in Equip",[true,"equip",""],[view.active(),view.mode,view.feedback])
	return view.feedback.is_empty()

static func right_click(t: RefCounted) -> void:
	var doll: Control = t.shell.inventory_view._pane_nodes.paperdoll
	var index: int = doll.pose.hits.find(0)
	t.check("Weapon has clickable pixels",true,index >= 0)
	if index < 0: return
	var pixel := Vector2(index%int(doll.size.x),floori(index/doll.size.x))+Vector2(0.5,0.5)
	var point: Vector2 = doll.get_global_transform()*pixel
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT; event.position = point; event.global_position = point
	for down in [true,false]:
		event.pressed = down
		t.host.get_viewport().push_input(event.duplicate(),true)
		await t.frames(2)
	t.shell.render(); await t.frames(2)

static func cell(record: Dictionary) -> String:
	return "item-carried-"+record.id.category+"-"+record.id.number

static func run(t: RefCounted) -> void:
	var view: RefCounted = t.shell.inventory_view
	var modded: bool = t.stage == "equip-mod"
	var adapter := preload("res://scripts/data/item_equipment.gd").new()
	var legacy: Dictionary = view._presentation.duplicate(true)
	for key in ["equip_messages","carried_mode","doll_right_click"]: legacy.erase(key)
	t.check("Legacy inventory presentation validates","",adapter.validate_record("stock-view",legacy))
	for invalid in [{"carried_mode":"drop"},{"doll_right_click":1},{"equip_messages":{}},
		{"equip_messages":{"broken":"","career_restriction":1068,"unmapped_ammo":""}},
		{"equip_messages":{"broken":29,"career_restriction":65535,"unmapped_ammo":""}}]:
		t.check("Reject invalid equip options "+str(invalid),false,adapter.validate_record("stock-view",legacy.merged(invalid)).is_empty())
	t.key(KEY_B,true); await t.frames(2); t.key(KEY_B,false); t.shell.render(); await t.frames(2)
	t.check("B opens carried inventory",[true,"info" if modded else "equip"],[view.active(),view.mode])
	if not view.active(): return
	if modded: await t.pointer_button("mode-equip")
	var gear := {}
	for row: Dictionary in t.core.items.collections._records(view.context.inventory):
		if row.profile == "dfu-item-131" or (row.material == "steel" and row.profile in ["dfu-item-113","dfu-item-124"]):
			gear[row.profile] = row
	t.check("Dagger, mace and arrows",3,gear.size())
	if gear.size() != 3: return
	for item: Dictionary in gear.values():
		t.check("Visible "+item.profile,true,view.buttons.has(cell(item)))
		if not view.buttons.has(cell(item)): return
	var dagger: Dictionary = gear["dfu-item-113"]
	var mace: Dictionary = gear["dfu-item-124"]
	var ammo: Dictionary = gear["dfu-item-131"]
	var art: RefCounted = t.host.controller.providers.inventory_art
	var cues: int = art.equip_submissions
	var revision: int = view._equipment.revision
	await t.pointer_button(cell(ammo))
	if not await dismiss(t,"equip-ammo","Keep arrows in your pack." if modded else ""): return
	t.check("Arrow stack unchanged",ammo.quantity,t.core.items.inspect(view.context.session,ammo.id).record.quantity)
	# Controlled career and condition inputs only during the synchronous button
	# callback. All validation, notices and actual mutations use real owners.
	var choices: Dictionary = t.core.actors._actors[t.core.player_actor].record.choices
	var original: Dictionary = choices.custom_career
	var live: Dictionary = t.core.items._possessions[t.core.items._id_key(dagger.id)]
	var condition: int = live.condition
	choices.custom_career = {"traits":["forbidden_weaponry/short_blade"]}
	live.condition = 0
	view.buttons[cell(dagger)].pressed.emit()
	live.condition = condition
	choices.custom_career = original
	t.shell.render(); await t.frames(2)
	if not await dismiss(t,"equip-broken","Repair Dagger." if modded else "Dagger is broken."): return
	choices.custom_career = {"traits":["forbidden_weaponry/short_blade"]}
	view.buttons[cell(dagger)].pressed.emit()
	choices.custom_career = original
	t.shell.render(); await t.frames(2)
	if not await dismiss(t,"equip-forbidden","Unavailable to this class." if modded else "Your class prohibits\nyou from equipping this."): return
	t.check("Rejections leave gear and cues untouched",[revision,{},cues],[view._equipment.revision,view._equipment.items,art.equip_submissions])
	await t.pointer_button(cell(dagger))
	t.check("First ordinary click equips dagger",true,t.core.items.inspect(view.context.session,dagger.id).record.state.equipped)
	if view._equipment.items.is_empty(): return
	await right_click(t)
	t.check("Equip mode alternate leaves weapon in place",[1,"equip"],[view._equipment.items.size(),view.mode])
	await t.pointer_button("mode-remove")
	await right_click(t)
	t.check("Remove mode alternate and override",[1 if modded else 0,"remove"],[view._equipment.items.size(),view.mode])
	if not t.result().ok: return
	await t.pointer_button("mode-equip")
	if not modded: await t.pointer_button(cell(dagger))
	await t.pointer_button(cell(mace))
	t.check("One equip cue per accepted item",2 if modded else 3,art.equip_submissions-cues)
	t.check("Inventory refresh does not post preparation",[],messages(t,"combat.equipping"))
	var combat: RefCounted = t.core.player_combat
	var delay: Dictionary = combat.hand_preparation(view.context.session,view.context.actor)
	t.check("Both hands pending",true,delay.left > 0 and delay.right > 0)
	var edges := []
	combat.hand_equipped.connect(func(session,hand): edges.append([session,hand]))
	await t.pointer_button("exit")
	var verb := "Preparing " if modded else "Equipping "
	t.check("Current hand names on inventory close",[["right",verb+"Dagger",1],["left",verb+"Mace",1]],messages(t,"combat.equipping"))
	await t.stock_capture("equip-start")
	for i in 360:
		if edges.size() >= 2: break
		await t.frames(1)
	await t.frames(4)
	var expected := [[view.context.session,"left"],[view.context.session,"right"]]
	edges.sort()
	t.check("Each hand reaches zero once",expected,edges)
	var ready := messages(t,"combat.equipped")
	ready.sort()
	t.check("Ready messages and route override",[] if modded else [["left","Left hand equipped.",1],["right","Right hand equipped.",1]],ready)
	t.observations.equip = {"delay_ns":delay,"ready":ready,"edges":edges}
	await t.stock_capture("equip-ready")
