extends RefCounted
## Disposable installed/loose sources; no active player mod roots are touched.
static func install_icon_override(t: RefCounted, loose: bool) -> void:
	var root: String = t.host.controller.mods.root.path_join("Mods/Katana")
	var package: Dictionary = t.manifest("katana.icons")
	package.capabilities = ["data.item-equipment-v1","data.character-sheet-profile-v1"]
	package.content = ["display.json","sheet.json"]
	t.write(root.path_join("mod.json"),JSON.stringify(package))
	var icons := {"dfu-item-121":{"archives":[233,234],"expected":9,"record":5},
		"dfu-item-112":{"archives":[247],"expected":36,"record":35},
		"dfu-item-196":{"archives":[237],"expected":39,"record":39,"dye_target":"metal"}}
	# Match the actual right-hand record, independently of the list image.
	var equipped := {"dfu-item-121":{"archives":[233],"expected":10,"record":6},
		"dfu-item-112":{"archives":[247],"expected":36,"record":33},
		"dfu-item-196":{"archives":[237],"expected":39,"record":39,"dye_target":"metal"}}
	var offset := {"archive":247,"records":[33,34],"expected":[271,66],"position":[271,70]}
	t.patch_file(root.path_join("sheet.json"),"ui.character",[{"id":"default","value":{"doll":[200,8,112,184]}}])
	t.patch_file(root.path_join("display.json"),"item.equipment",[{"id":"weapon-display","value":{"inventory_records":icons}},
		{"id":"paperdoll-stock","value":{"equipped_records":equipped,"offset_corrections":[offset]}},
		{"id":"stock-view","value":{"equipment_icon_margin":3}}])
	if loose:
		t.patch_file(t.host.controller.mods.root.path_join("Overrides/katana-icon.json"),"item.equipment",[{"id":"weapon-display","value":{"inventory_records":{}}},
			{"id":"paperdoll-stock","value":{"equipped_records":{}}},
			{"id":"stock-view","value":{"equipment_icon_margin":1.5}}])
		t.patch_file(t.host.controller.mods.root.path_join("Overrides/sheet.json"),"ui.character",[{"id":"default","value":{"doll":[200,8,110,184]}}])
	t.host.controller.mods.rescan()
	if not t.host.controller.mods.rows().any(func(r): return r.id == "katana.icons" and r.enabled): t.host.controller.mods.edit("katana.icons","toggle")

static func install(t: RefCounted, mode: String) -> String:
	if mode in ["clothing-writer","armor-writer","weapon-writer"] or mode.begins_with("katana"):
		# Force the selected drops through the normal player mapping and constructor.
		var selected: String = {"armor-writer":"AM","clothing-writer":"CL"}.get(mode,"WP")
		var chances: Dictionary = t.stock("items/loot.json","ph-ordinary-table").chances
		for category: String in chances: chances[category] = 1 if category == selected else 0
		var path: String = t.host.controller.mods.root.path_join("Overrides/"+mode.trim_suffix("-writer")+".json")
		var patches := [{"id":"ph-ordinary-table","value":{"gold":[4,4],"chances":chances}},
			{"id":"ph-ordinary-treasure","value":{"probability":"count-v1"}}]
		if mode in ["katana-installed","katana-mod"]: install_icon_override(t,mode == "katana-mod")
		if selected == "WP":
			var profile := "dfu-item-121" if mode.begins_with("katana") else "dfu-item-130"
			patches.append({"id":"ph-ordinary-weapons","value":{"candidates":[profile]}})
		if mode.begins_with("katana"):
			chances.AM = 1; chances.CL = 1
			patches.append({"id":"ph-ordinary-armor","value":{"candidates":["dfu-item-112"]}})
			patches.append({"id":"ph-ordinary-clothing-female","value":{"candidates":["dfu-item-196"]}})
			# Force a Day gown with metal trim and an explicit non-clothing dye.
			t.patch_file(t.host.controller.mods.root.path_join("Overrides/gown.json"),"item.construction",[
				{"id":"policy","value":{"clothing_dyes":["unchanged"]}},
				{"id":"dfu-item-196","value":{"styles":{"neutral":{"0":0}}}}])
		t.patch_file(path,"item.loot",patches,"patch","catalog")
		return path
	var root: String = t.host.controller.mods.root.path_join("Mods/TreasureReview")
	var package: Dictionary = t.manifest("treasure.review")
	package.capabilities = ["data.loot-v1","data.layout-inputs-v1","data.world-presentation-v1"]
	package.content = ["loot.json","layout.json","appearance.json"]
	if mode == "definitions":
		package.capabilities.append("data.npc-archetypes-v1")
		package.content.append_array(["npc.json","pool.json"])
		t.patch_file(root.path_join("npc.json"),"npc.archetypes",[],"patch","catalog")
		t.patch_file(root.path_join("pool.json"),"item.loot",[],"patch","catalog")
		t.patch_file(t.host.controller.mods.root.path_join("Overrides/treasure-provenance.json"),"item.loot",[{"id":"ph-ordinary-weapons","value":{"provenance":{"source":"Unrelated later change"}}}],"patch","catalog")
	if mode in ["definitions","mod-writer"]:
		package.capabilities.append("data.item-construction-v1")
		package.content.append("construction.json")
		var construction := [{"id":"dfu-item-102","value":{}}]
		if mode == "mod-writer":
			var generation: Dictionary = t.stock("items/construction.json","policy").generation
			generation.ammo_min = 7
			generation.ammo_max = 7
			construction = [{"id":"policy","value":{"generation":generation}}]
		t.patch_file(root.path_join("construction.json"),"item.construction",construction)
	t.write(root.path_join("mod.json"),JSON.stringify(package))
	var layout: Dictionary = t.stock("scenarios/ph_geometry_layout.json","privateers-hold")
	var loot: Dictionary = t.stock("items/loot.json","ph-ordinary-treasure")
	var table: Dictionary = t.stock("items/loot.json","ph-ordinary-table")
	var art: Dictionary = t.stock("av/dropped_loot.json","dropped-loot")
	loot.table = "review-ordinary-table"
	table.classic_key = "review-ordinary"; table.gold = [9,9]
	for key: String in table.chances: table.chances[key] = 0
	var entries := [{"id":"review-ordinary-table","value":table},{"id":"review-ordinary-treasure","value":loot}]
	if mode in ["mod-writer","definitions","retry","bounded"]:
		loot.probability = "count-v1"; table.chances.WP = 1; table.chances.AM = 1
		# Guarantee each constructor independently, including clothing hidden by
		# the old equipment-tab filter. A regular WP roll may itself yield arrows.
		var weapons: Dictionary = t.stock("items/loot.json","ph-ordinary-weapons")
		weapons.candidates = ["dfu-item-113"]
		entries.append({"id":"review-weapons","value":weapons})
		loot.pools.WP = "review-weapons"
		var clothes: Dictionary = weapons.duplicate(true)
		clothes.candidates = ["dfu-item-165"]
		entries.append({"id":"review-shirts","value":clothes})
		if mode != "retry":
			# Direct pools must retain the source body for all three categories.
			loot.pools.CL = "review-shirts"
			loot.pools.AM = "ph-ordinary-armor"
		table.chances.CL = 1
		loot.stages = [{"id":"ammunition","mode":"guaranteed","chance":100,"count":1,"pool":"ph-ordinary-ammo","provenance":{"source":"Explicit ammunition quantity control"}}]
		if mode == "retry":
			# Both WP choices route through the new provider, even when the
			# only candidate is ammo. Its body differs from source and player.
			var mapped: Dictionary = t.stock("items/loot.json","ph-player-weapons")
			mapped.forms.breton.female.pool = "review-weapons"
			entries.append({"id":"review-player-weapons","value":mapped})
			loot.pools.WP = "review-player-weapons"
			var arrows: Dictionary = mapped.duplicate(true)
			arrows.forms.breton.female.pool = "ph-ordinary-ammo"
			arrows.ammo_body = "male-elf"
			entries.append({"id":"review-player-arrows","value":arrows})
			loot.stages[0].pool = "review-player-arrows"
	if mode == "mod-writer": loot.level_mode = "fixed"
	if mode == "bounded": loot.limit = 1
	if mode == "empty": table.gold = [0,0]; loot.pools = {}; loot.stages = []
	if mode == "gold-only": loot.pools = {}; loot.stages = []
	if mode == "pending":
		loot.pools = {}; loot.stages = [{"id":"special","mode":"guaranteed","chance":100,"count":1,"pool":"review-pending","provenance":{"source":"Explicit unsupported-provider failure"}}]
	if mode == "pending": entries.append({"id":"review-pending","value":{"schema":"loot-v1","kind":"pool","provider":"pending.magic","candidates":["future-special"],"provenance":{"source":"Retained selected unsupported provider fixture"}}})
	t.patch_file(root.path_join("loot.json"),"item.loot",entries,"add","catalog")
	for s: Dictionary in layout.data.treasure:
		s.profile = "review-ordinary-treasure"; s.appearances = "review-treasure-art"
		if mode == "mod-writer":
			s.level_mode = "fixed"
			s.level = 2
			s.body = "male-elf"
	if mode == "mod-writer":
		layout.data.treasure[1].enabled = false
		# Disabled source intentionally names an unavailable provider identity.
		layout.data.treasure[1].profile = "disabled-profile-is-not-required"
	if mode in ["optional","blocked"]:
		layout.data.treasure[0].required = mode == "blocked"
		layout.data.treasure[0].placement_policy = {"bottom_offset":2.0,"lift":0.05,"depth":0.05}
	if mode == "authored":
		var placed: Dictionary = layout.data.placements[0].duplicate(true)
		placed.id = "repeat-native"
		placed.transform = {"frame":"dungeon-geometry-metres-v1","position":[200,0,0],"position_unit":"metre","rotation":[0,PI/2,0],"rotation_unit":"radian","scale":[1,1,1]}
		layout.data.placements.append(placed)
		layout.data.location_assembly.actor_environment.bounds.maximum[0] = 330
		var source: Dictionary = layout.data.treasure[4].duplicate(true); source.placement = placed.id
		layout.data.treasure.append(source)
	t.patch_file(root.path_join("layout.json"),"layout.inputs",[{"id":"privateers-hold","value":{"data":layout.data}}],"patch","packs/ph")
	art.variants = ["dropped-loot-216-0"]
	t.patch_file(root.path_join("appearance.json"),"av.world-presentation",[{"id":"review-treasure-art","value":art}],"add","catalog")
	if mode == "mod-writer":
		# Captured loose fields win over installed data through the ordinary path.
		t.patch_file(t.host.controller.mods.root.path_join("Overrides/treasure-loot.json"),"item.loot",[{"id":"review-ordinary-table","value":{"gold":[17,17]}}],"patch","catalog")
		t.patch_file(t.host.controller.mods.root.path_join("Overrides/treasure-art.json"),"av.world-presentation",[{"id":"review-treasure-art","value":{"variants":["dropped-loot-216-37"]}}],"patch","catalog")
	t.host.controller.mods.rescan()
	if not t.host.controller.mods.rows().any(func(r): return r.id == "treasure.review" and r.enabled): t.host.controller.mods.edit("treasure.review","toggle")
	return root
