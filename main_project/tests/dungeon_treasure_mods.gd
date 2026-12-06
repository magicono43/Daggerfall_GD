extends RefCounted
## Disposable installed/loose sources; no active player mod roots are touched.
static func install(t: RefCounted, mode: String) -> String:
	var root: String = t.host.controller.mods.root.path_join("Mods/TreasureReview")
	var package: Dictionary = t.manifest("treasure.review")
	package.capabilities = ["data.loot-v1","data.layout-inputs-v1","data.world-presentation-v1"]
	package.content = ["loot.json","layout.json","appearance.json"]
	if mode == "definitions":
		package.capabilities.append("data.item-construction-v1")
		package.content.append("construction.json")
		t.patch_file(root.path_join("construction.json"),"item.construction",[{"id":"dfu-item-102","value":{}}])
	t.write(root.path_join("mod.json"),JSON.stringify(package))
	var layout: Dictionary = t.stock("scenarios/ph_geometry_layout.json","privateers-hold")
	var loot: Dictionary = t.stock("items/loot.json","ph-ordinary-treasure")
	var table: Dictionary = t.stock("items/loot.json","ph-ordinary-table")
	var art: Dictionary = t.stock("av/dropped_loot.json","dropped-loot")
	loot.table = "review-ordinary-table"
	table.classic_key = "review-ordinary"; table.gold = [9,9]
	for key: String in table.chances: table.chances[key] = 0
	if mode in ["mod-writer","definitions","retry","bounded"]:
		loot.probability = "count-v1"; table.chances.WP = 1; table.chances.AM = 1
		loot.stages[0].mode = "guaranteed"
	if mode == "bounded": loot.limit = 1
	if mode == "empty": table.gold = [0,0]; loot.pools = {}; loot.stages = []
	if mode == "gold-only": loot.pools = {}; loot.stages = []
	if mode == "pending":
		loot.pools = {}; loot.stages = [{"id":"special","mode":"guaranteed","chance":100,"count":1,"pool":"review-pending","provenance":{"source":"Explicit unsupported-provider failure"}}]
	var entries := [{"id":"review-ordinary-table","value":table},{"id":"review-ordinary-treasure","value":loot}]
	if mode == "pending": entries.append({"id":"review-pending","value":{"schema":"loot-v1","kind":"pool","provider":"pending.magic","candidates":["future-special"],"provenance":{"source":"Retained selected unsupported provider fixture"}}})
	t.patch_file(root.path_join("loot.json"),"item.loot",entries,"add","catalog")
	for s: Dictionary in layout.data.treasure:
		s.profile = "review-ordinary-treasure"; s.appearances = "review-treasure-art"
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
