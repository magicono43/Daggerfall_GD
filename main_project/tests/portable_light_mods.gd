extends RefCounted
## Disposable package contributions pass through the actual planner and registry.
const Files = preload("res://tests/ph_crossing_mods.gd")
const PACKAGE := "portable.trial"
const LAMP := "dfu-item-248"
const BOTTLE := "dfu-item-252"
const LOOSE := "47c5ff"
const PROMPT := "Choisissez une lanterne"

class Inventory:
	extends "res://scripts/ui/inventory_view.gd"
	var paints := 0
	func render() -> void:
		paints += 1
		super()

class Picker:
	extends "res://scripts/ui/quick_use_surface.gd"
	var last := {}
	func present(page: Dictionary) -> bool:
		last = page.duplicate(true)
		return super(page)

func stage(providers: RefCounted) -> bool:
	return providers.stage_inventory_view(PACKAGE,"1.0.0",create_inventory).ok and providers.quick_use_views.stage(PACKAGE,"1.0.0",create_picker).ok

func create_inventory(game: RefCounted) -> RefCounted:
	return Inventory.new(game)

func create_picker() -> Control:
	return Picker.new()

func profile(id: String, fields: Dictionary) -> Dictionary:
	return Files.envelope("item.construction","profiles","patch",[{"id":id,"value":{"special":fields}}])

func install(h) -> bool:
	var mods: RefCounted = h.host.controller.mods
	if h.stage == "lights-changed":
		if not Files._put(mods.root.path_join("Overrides/changed.json"),profile(LAMP,{"interval_ms":12345})): return false
		mods.rescan()
		return true
	if h.case_mode not in ["lights-mod","lights-review"]: return true
	var root: String = mods.root.path_join("Mods/PortableTrial")
	var package := {"manifest_version":1,"id":PACKAGE,"name":"Portable trial","version":"1.0.0",
		"capabilities":["data.item-construction-v1","data.item-collections-v1"],"content":[]}
	var inputs := {}
	if h.case_mode == "lights-review":
		inputs["rate.json"] = profile("dfu-item-247",{"interval_ms":0})
		inputs["capacity.json"] = profile("dfu-item-253",{"fuel":-1})
		inputs["provider.json"] = Files.envelope("item.collections","policies","patch",[{"id":"oil","value":{"provider":"absent.owner"}}])
		inputs["reference.json"] = profile(LAMP,{"refuel":"dfu-item-247"})
	else:
		if h.stage == "reader": return mods.rows().any(func(row): return row.id == PACKAGE and row.enabled)
		if not stage(h.host.controller.providers): return false
		package.capabilities.append_array(["data.m2-scenario-v1","data.item-equipment-v1","data.quick-use-profile-v1","text-catalog-v1","locale-fonts-v1"])
		inputs["lights.json"] = Files.envelope("item.construction","profiles","patch",[
			{"id":LAMP,"value":{"special":{"fuel":12,"interval_ms":5000,"waterproof":true,"range":11,"energy":1.6,"color":"ff0000","warning":4}}},
			{"id":BOTTLE,"value":{"special":{"volume":7,"empty":"retain"}}},
			{"id":"dfu-item-247","value":{"identity":"stack","special":{"interval_ms":1000,"fuel":2,"warning":2,"exhaustion":"retain"}}}])
		inputs["stacks.json"] = Files.envelope("item.collections","policies","patch",[{"id":"light","value":{"eligible":true,"cap":2}},{"id":"oil","value":{"cap":2}}])
		var source: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/items/portable_lights.json")).entries
		var other: Array = source.filter(func(row): return row.id in [LAMP,BOTTLE])
		for row: Dictionary in other:
			if row.id == LAMP:
				row.id = "other-lamp"
				row.value.special.refuel = "other-oil"
			else:
				row.id = "other-oil"
				row.value.special.substance = "other-substance"
		inputs["alternatives.json"] = Files.envelope("item.construction","profiles","add",other)
		var scenario: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry.json")).entries[0]
		for outfit: Dictionary in scenario.value.outfits:
			if outfit.id != "ph-portable-lights": continue
			for n in 9:
				var id := "dfu-item-247" if n == 0 else ("other-lamp" if n == 8 else LAMP)
				outfit.kit.entries.append({"id":"added-"+str(n),"profile":id,"category":"neutral","body":"female-human","style":"0"})
		inputs["kit.json"] = Files.envelope("session.scenarios","catalog","patch",[{"id":scenario.id,"value":{"outfits":scenario.value.outfits}}])
		inputs["inventory.json"] = Files.envelope("item.equipment","profiles","patch",[{"id":"stock-view","value":{"provider":PACKAGE}}])
		inputs["picker.json"] = Files.envelope("ui.quick-use","profiles","patch",[{"id":"default","value":{"view":PACKAGE}}])
		var french := {"schema":"locale-fonts-v1","kind":"locale","locale":"fr","roles":{"body":"recovery-sans","title":"recovery-sans","small-ui":"recovery-sans"},"coverage":"Portable lights fixture","offer":false}
		inputs["fonts.json"] = Files.envelope("text.fonts","installed","add",[{"id":"portable-fr","value":french}])
	for file: String in inputs:
		if not Files._put(root.path_join(file),inputs[file]): return false
		package.content.append(file)
	if h.case_mode == "lights-mod":
		var labels := FileAccess.open(root.path_join("labels.csv"),FileAccess.WRITE)
		if labels == null: return false
		labels.store_line("schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value")
		for row in [["use","Remplir"],["list",PROMPT],["back","Retour"],["active","Allumée"],["incompatible","Huile incompatible"]]:
			labels.store_line("text-catalog-v1,text-token-v1,portable-lights,fr,"+row[0]+",add,en,false,false,,false,"+row[1])
		labels.store_line("text-catalog-v1,text-token-v1,portable-lights,fr,partial,add,en,false,false,amount:string:plain|item:string:plain|remaining:string:plain,false,{item:string:plain} +{amount:string:plain}. Il reste {remaining:string:plain} dans la bouteille.")
		labels.close()
		package.content.append("labels.csv")
	if not Files._put(root.path_join("mod.json"),package): return false
	if not Files._put(mods.root.path_join("Overrides/later.json"),profile(LAMP,{"color":LOOSE})): return false
	return Files._enable(mods,PACKAGE)

func recover(h) -> bool:
	var controller: RefCounted = h.host.controller
	var registry: RefCounted = controller.providers.definitions
	var mods: RefCounted = controller.mods
	var remaining := {"rate.json":"interval_ms","capacity.json":"capacity","provider.json":"builtin.ordinary-v1","reference.json":"dfu-item-247"}
	h.observations.portable_issues = []
	while not remaining.is_empty():
		var failed: Dictionary = controller.prepared_content
		var issues: Array = failed.get("issues",[])
		h.observations.portable_issues.append(issues)
		h.check("atomic rejection "+str(remaining.size()),true,not failed.ok and not issues.is_empty() and registry.content_ticket() < 0 and not registry.check_commit(failed.ticket,mods).ok)
		if not h.result().ok: return false
		var issue: Dictionary = issues.front()
		var file: String = issue.get("provider",{}).get("file","")
		h.check("specific faulty input "+file,true,issue.get("omittable",false) and issue.provider.provider == PACKAGE and remaining.has(file) and issue.reason.contains(remaining[file]))
		if not h.result().ok: return false
		h.check("omit only "+file,true,registry.omit(issue.token,failed.ticket,mods).ok)
		if not h.result().ok: return false
		remaining.erase(file)
		controller.check_content()
		h.check("spent ticket "+file,false,registry.omit(issue.token,failed.ticket,mods).ok)
	h.check("recovered candidate",true,controller.prepared_content.ok)
	if not h.result().ok: return false
	var valid: Dictionary = controller.prepared_content
	var read: Dictionary = registry.candidate_domains(valid.ticket,["item.construction"]).resources["item.construction:profiles"].records[LAMP]
	h.check("later color survives bad reference",true,read.fields["special.color"].provider == "@loose" and read.value.special.color == LOOSE and read.value.special.refuel == BOTTLE)
	controller.check_content()
	h.check("superseded valid ticket cannot commit",false,registry.check_commit(valid.ticket,mods).ok)
	return h.result().ok
