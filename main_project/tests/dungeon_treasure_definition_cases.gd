extends "res://tests/dungeon_treasure_cases.gd"
func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage; classic_root = fixture.classic_source
	var root: String = preload("res://tests/dungeon_treasure_mods.gd").install(self,"definitions")
	var path := root.path_join("layout.json")
	var good: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var good_loot: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("loot.json")))
	var first := true
	var defects: Array = ["missing-candidate","candidate-body"] if stage == "pool-definitions" else ["missing-profile","wrong-profile-kind","missing-appearance","wrong-appearance-kind","unknown-body","duplicate-source","malformed-guard"]
	for defect: String in defects:
		var candidate := good.duplicate(true)
		var loot: Dictionary = good_loot.duplicate(true)
		var construction := [{"id":"dfu-item-102","value":{}}]
		var source: Dictionary = candidate.entries[0].value.data.treasure[0]
		match defect:
			"missing-profile": source.profile = "not-installed"
			"wrong-profile-kind": source.profile = "ph-ordinary-table"
			"missing-appearance": source.appearances = "not-installed"
			"wrong-appearance-kind": source.appearances = "dropped-loot-216-0"
			"unknown-body": source.body = "not-a-body"
			"duplicate-source": candidate.entries[0].value.data.treasure.append(source.duplicate(true))
			"malformed-guard": source.guard.payload_sha256 = "x".repeat(64)
			"missing-candidate":
				loot.entries.append({"id":"review-missing-candidate","value":{"schema":"loot-v1","kind":"pool","provider":"item.generated-v1","candidates":["not-installed"],"provenance":{"source":"Finite pool closure rejection"}}})
				loot.entries[1].value.pools.WP = "review-missing-candidate"
			"candidate-body":
				source.body = "female-human"
				var narrowed := stock("items/construction.json","dfu-item-102")
				narrowed.bodies = ["male-human"]; narrowed.visual.archives = {"male-human":narrowed.visual.archives["male-human"]}
				check("Treasure narrowed constructor is independently valid","",preload("res://scripts/data/item_construction.gd").new().validate_record("dfu-item-102",narrowed))
				construction[0].value = narrowed
		patch_file(root.path_join("construction.json"),"item.construction",construction)
		write(root.path_join("loot.json"),JSON.stringify(loot))
		write(path,JSON.stringify(candidate)); host.controller.mods.rescan()
		if first: host.controller.select_folder(classic_root); first = false
		else: host.controller.check_content()
		check("Treasure installed "+defect+" rejects atomically",false,host.controller.prepared_content.get("ok",false))
		check("Treasure invalid "+defect+" publishes no DATA",true,host.controller.providers.definitions._active.is_empty())
		observations[defect] = host.controller.prepared_content.get("issues",[])
		if defect == "candidate-body": check("Treasure candidate body fails source pool closure",true,observations[defect].any(func(issue): return str(issue.get("reason","")).contains("not closed")))
	write(path,JSON.stringify(good)); write(root.path_join("loot.json"),JSON.stringify(good_loot)); patch_file(root.path_join("construction.json"),"item.construction",[{"id":"dfu-item-102","value":{}}]); host.controller.mods.rescan(); host.controller.check_content()
	check("Treasure valid installed source/profile publishes",true,host.controller.prepared_content.get("ok",false))
	return result()
