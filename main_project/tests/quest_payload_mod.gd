extends RefCounted
const Mods = preload("res://tests/ph_crossing_mods.gd")
const Pack = preload("res://tests/quest_pack_cases.gd")

static func winner(h,price: int) -> bool:
	var c = h.host.controller
	var prepared: Dictionary = c.prepared_content
	var registry = c.providers.definitions
	var result: Dictionary = registry.candidate_domains(prepared.ticket,[Pack.Inputs.DOMAIN])
	var source: Dictionary = result.get("resources",{}).get(Pack.Inputs.DOMAIN+":"+Pack.PACK,{}).get("records",{}).get("charter",{})
	var text := JSON.stringify(source.get("value",{}))
	h.observations[str(price)+"_gold"] = [prepared.ticket,source.get("fields",{}).get("data",{}),prepared.get("issues",[])]
	h.check("private winner "+str(price),true,prepared.ok and registry.content_ticket()<0 and text.contains("fixed "+str(price)) and text.contains("charter-arrow")== (price!=15))
	return h.result().ok

static func review(h) -> bool:
	var c = h.host.controller
	var m = c.mods
	var registry = c.providers.definitions
	if not winner(h,15): return false
	var old: int = c.prepared_content.ticket
	var author := Pack.new()
	var path: String = h.payload_layers.folder
	var valid := FileAccess.get_file_as_string(path)
	# A later field on the same record must not steal the data diagnostic.
	author.write(m.root.path_join("Overrides/independent.json"),author.patch([{"id":"charter","value":{"mappings":[]}}]))
	author.write(path,valid.replace("dfu-item-131 3 -","missing-arrow 3 -"))
	m.rescan()
	c.check_content()
	var bad: Dictionary = c.prepared_content
	var issues: Array = bad.get("issues",[bad.get("provider",{}),bad.get("reason","")])
	h.observations.invalid_profile = issues
	h.check("no fallback, original source",true,not bad.ok and registry.content_ticket()<0 and not registry.reserve_commit(bad.ticket,m).ok and JSON.stringify(issues).contains("quests.json") and JSON.stringify(issues).contains("missing-arrow"))
	if not h.result().ok: return false
	author.write(path,valid)
	if not Mods._enable(m,"night.pack"): return false
	c.check_content()
	h.check("Retry uses fresh inputs",true,c.prepared_content.ticket!=bad.ticket and not registry.check_commit(bad.ticket,m).ok and not registry.check_commit(old,m).ok)
	return winner(h,17)
