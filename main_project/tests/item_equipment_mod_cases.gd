extends RefCounted
## Focused R1/R2 regressions. Publication candidates use an isolated real MOD/DATA
## registry; the parent fixture also publishes a complete replacement at menu entry.
const EquipmentData = preload("res://scripts/data/item_equipment.gd")

func publication(h: RefCounted, controller: RefCounted) -> void:
	var root: String = h.sandbox.path_join("equipment-replacement")
	var package_root := root.path_join("Mods/Equipment")
	var package: Dictionary = h.manifest("equipment.roots")
	package.content = ["equipment.json"]
	package.capabilities = ["data.item-equipment-v1"]
	h.write(package_root.path_join("mod.json"),JSON.stringify(package))
	var original: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/items/equipment.json"))
	var view: Dictionary = original.entries.filter(func(e: Dictionary): return e.id == "stock-view")[0]
	var policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/items/protection.json")).entries[0]
	var layout := {"id":"reduced-layout","value":{"schema":EquipmentData.VERSION,"kind":"layout","provenance":{"source":"Controlled reduced-layout regression"},"slots":{"torso":{"label":"Custom torso","hand":"none","region":"body"}}}}
	var registry := preload("res://scripts/data/definition_registry.gd").new()
	var registered: Dictionary = registry.register_adapter(EquipmentData.new(),"",[])
	DirAccess.make_dir_recursive_absolute(root.path_join("settings"))
	var mods := preload("res://scripts/mod/mod_configuration.gd").new(controller.storage.adapter,root)
	var initialized: Dictionary = mods.initialize()
	mods.rescan()
	var selected: Dictionary = mods.edit("equipment.roots","toggle")
	h.check("equipment replacement fixture composes production adapters",true,registered.ok and initialized.ok and selected.ok)
	if not registered.ok or not initialized.ok or not selected.ok:
		h.observations["equipment_root_setup_failure"] = {"registration":registered,"storage":initialized,"selection":selected}
		return
	var cases := [
		{"id":"layout-only","entries":[layout],"missing":"stock-view"},
		{"id":"missing-view","entries":[layout,policy],"missing":"stock-view"},
		{"id":"missing-policy","entries":[layout,view],"missing":"protection-policy"},
		{"id":"wrong-view-kind","entries":[layout,policy,{"id":"stock-view","value":layout.value}],"missing":"stock-view"},
		{"id":"wrong-policy-kind","entries":[layout,view,{"id":"protection-policy","value":layout.value}],"missing":"protection-policy"}
	]
	for test: Dictionary in cases:
		h.write(package_root.path_join("equipment.json"),JSON.stringify({"domain":EquipmentData.DOMAIN,"path":"profiles","operation":"replace","entries":test.entries}))
		mods.rescan()
		var candidate: Dictionary = registry.prepare(mods)
		h.check("equipment replacement "+test.id+" rejects",false,candidate.ok)
		h.check("equipment replacement "+test.id+" identifies service",true,candidate.get("issues",[]).any(func(issue: Dictionary): return issue.source == EquipmentData.DOMAIN+":profiles#"+test.missing and str(issue.reason).contains("Required equipment service record")))
		if not candidate.has("ticket"):
			h.observations["equipment_root_setup_failure"] = candidate
			return
		h.check("equipment replacement "+test.id+" cannot publish",true,not registry.reserve_commit(candidate.ticket,mods).ok and registry.content_ticket() == -1)
	# Reduced layouts and omitted optional media remain valid. An ordinary small
	# patch inherits all required view fields after a complete whole replacement.
	h.write(package_root.path_join("equipment.json"),JSON.stringify({"domain":EquipmentData.DOMAIN,"path":"profiles","operation":"replace","entries":[layout,view,policy]}))
	package.content.append("z-view-patch.json")
	h.write(package_root.path_join("mod.json"),JSON.stringify(package))
	h.write(package_root.path_join("z-view-patch.json"),JSON.stringify({"domain":EquipmentData.DOMAIN,"path":"profiles","operation":"patch","entries":[{"id":"stock-view","value":{"accent":"abcdef"}}]}))
	mods.rescan()
	var valid: Dictionary = registry.prepare(mods)
	h.check("equipment reduced replacement accepts inheriting patch",true,valid.ok)
	var records: Dictionary = valid.resources[EquipmentData.DOMAIN+":profiles"].records
	h.check("equipment replacement keeps custom layout and optional media",["torso",false,false],[records["reduced-layout"].value.slots.keys()[0],records.has("paperdoll-reduced-layout"),records.has("equip-sounds")])
	h.check("equipment replacement patch preserves required actions",["abcdef",view.value.actions],[records["stock-view"].value.accent,records["stock-view"].value.actions])
	h.observations["equipment_root_validation"] = {"cases":cases.size(),"valid_records":records.size(),"candidate_ok":valid.ok}
	registry.dispose()

func placement(h: RefCounted) -> void:
	var armor: Dictionary = h.grant("dfu-item-102").record
	var dagger: Dictionary = h.grant().record
	h.check("reverse conflict incumbent equips",true,h.execute(armor).ok)
	var incumbent: Dictionary = h.inspect(armor)
	var before: Dictionary = h.snapshot()
	h.check("reverse conflict explicit blocked slot rejects","displacement_denied",h.execute(h.inspect(dagger),"equip","left-hand",false).kind)
	h.check("reverse conflict rejection preserves owners",before,h.snapshot())
	var placed: Dictionary = h.execute(h.inspect(dagger),"equip","",false)
	h.check("reverse conflict automatic free alternative succeeds",true,placed.ok)
	var key: String = h.item_owner.collections._key(dagger.id)
	h.check("reverse conflict chooses declared free alternative","right-hand",h.equipment().items.get(key,{}).get("slot",""))
	h.check("reverse conflict preserves incumbent record",incumbent,h.inspect(armor))
	var protection: Dictionary = h.core.actors.protection.projection(h.scope,"player")
	h.check("reverse conflict preserves CHAR source protection",[55,2],[protection.values.chest,protection.sources.size()])
	before = h.snapshot()
	h.check("reverse conflict automatic repeated equip is no op","unchanged",h.execute(h.inspect(dagger)).kind)
	h.check("reverse conflict no op preserves owner state",before,h.snapshot())
	h.execute(h.inspect(dagger),"unequip","right-hand")
	h.check("reverse conflict permitted displacement still prefers free slot",true,h.execute(h.inspect(dagger),"equip","",true).ok and h.inspect(armor).state.equipped and h.equipment().items[key].slot == "right-hand")
	h.execute(h.inspect(armor),"unequip","chest")
	h.check("reverse conflict explicit relocation releases own slot",true,h.execute(h.inspect(dagger),"equip","left-hand",false).ok and h.equipment().items[key].slot == "left-hand")
	h.check("reverse conflict ordinary declaration order restored",true,h.execute(h.inspect(dagger),"unequip","left-hand").ok and h.execute(h.inspect(dagger),"equip","",false).ok and h.equipment().items[key].slot == "left-hand")
	h.execute(h.inspect(dagger),"unequip","left-hand")
