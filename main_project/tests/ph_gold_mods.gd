extends RefCounted
## Actual installed and captured-loose inputs, all under the fixture root.
const HEADER := "schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value\n"
const LABEL := "Pièces d’argent %qua {lune} kilograms — monnaie très longue"
static func row(key: String, value: String, operation := "add", locale := "en") -> String:
	var fields := ["text-catalog-v1","text-token-v1","currency",locale,key,operation,"en","false","false","","false",value.replace("{","{{").replace("}","}}")]
	return ",".join(fields.map(func(field): return '"'+field.replace('"','""')+'"'))+"\n"
static func install(t: RefCounted, mode: String) -> String:
	var root: String = t.host.controller.mods.root.path_join("Mods/GoldReview")
	var package: Dictionary = t.manifest("gold.review")
	package.capabilities = ["data.item-capacity-tender-v1","data.loot-v1","text-catalog-v1","data.media-v1"]
	package.content = ["money.json","loot.json","names.csv","exports.json","targets.json"]
	t.write(root.path_join("mod.json"),JSON.stringify(package))
	var selected: Dictionary = t.stock("items/loot.json","m2-scavenged-loot")
	if mode in ["gold-only","empty"]:
		selected.stages = []; selected.pools = {}
		if mode == "empty": selected.table = "dfu-none"
		package.content = ["loot.json"]
		t.write(root.path_join("mod.json"),JSON.stringify(package))
		t.patch_file(root.path_join("loot.json"),"item.loot",[{"id":"m2-scavenged-loot","value":selected}],"patch","catalog")
	else:
		selected.gold = "silver"
		t.patch_file(root.path_join("loot.json"),"item.loot",[{"id":"m2-scavenged-loot","value":selected}],"patch","catalog")
		var provenance := {"source":"PH-14 G1 controlled denomination review; explicit values and weights, no universal exchange rates","license":"Project-authored"}
		var display: Dictionary = t.stock("items/capacity_tender.json","display-gold")
		display.denomination = "silver"; display.singular = {"collection":"currency","key":"silver_single"}; display.plural = {"collection":"currency","key":"silver_plural"}; display.unit_label = {"collection":"currency","key":"minim_unit"}; display.icon = "asset.gold.review.silver"; display.provenance = provenance
		var additions := [{"id":"silver","value":{"schema":"item-capacity-tender-v1","kind":"denomination","unit":"minims","value":3,"nanokg":5000000,"provenance":provenance}},{"id":"display-silver","value":display}]
		# One installed file can carry separate add and patch envelopes.
		var envelopes := [{"domain":"item.capacity-tender","path":"profiles","operation":"add","entries":additions},{"domain":"item.capacity-tender","path":"profiles","operation":"patch","entries":[{"id":"gold","value":{"unit":"minims","value":7,"provenance":provenance}},{"id":"baseline-money","value":{"unit":"minims","order":["gold","silver"],"gold_value":3}},{"id":"display-gold","value":{"unit_label":{"collection":"currency","key":"minim_unit"}}}]}]
		# DATA's standard JSON intake takes one envelope per file.
		package.content.append_array(["money-patch.json","fonts.json"])
		package.capabilities.append("locale-fonts-v1")
		t.write(root.path_join("mod.json"),JSON.stringify(package))
		t.write(root.path_join("money.json"),JSON.stringify(envelopes[0]))
		t.write(root.path_join("money-patch.json"),JSON.stringify(envelopes[1]))
		t.write(root.path_join("names.csv"),HEADER+row("silver_single","Pièce d’argent %qua {lune}")+row("silver_plural","Pièces installées")+row("minim_unit","minimes")+row("silver_single","Monnaie Ω %qua {lune}","add","fr")+row("silver_plural","Monnaies Ω %qua {lune}","add","fr"))
		t.write(root.path_join("fonts.json"),JSON.stringify({"domain":"text.fonts","path":"installed","operation":"add","entries":[{"id":"gold-review-fr","value":{"schema":"locale-fonts-v1","kind":"locale","locale":"fr","roles":{"body":"recovery-sans","title":"recovery-sans","small-ui":"recovery-sans"},"coverage":"Controlled currency label glyph fixture only, not an offered full-language translation","offer":false}}]}))
		var image := Image.create(16,16,false,Image.FORMAT_RGBA8)
		image.fill(Color("a8cfe8")); image.set_pixel(0,0,Color.TRANSPARENT); image.save_png(root.path_join("silver.png"))
		image.fill(Color("a67d23")); image.save_png(root.path_join("gold.png"))
		var Media = preload("res://tests/replacement_fixture.gd")
		t.write(root.path_join("exports.json"),JSON.stringify(Media.envelope("exports","add",[Media.export_entry("silver","silver.png"),Media.export_entry("gold","gold.png")])))
		t.write(root.path_join("targets.json"),JSON.stringify(Media.envelope("targets","add",[Media.target("asset.gold.review.silver","gold.review","silver"),Media.target("inventory.coin.gold","gold.review","gold")])))
		# Loose label and physical weight override separate fields. Both must win
		# at real consumers without copying nominal value from the display name.
		t.write(t.host.controller.mods.root.path_join("Overrides/gold-names.csv"),HEADER+row("silver_plural",LABEL,"replace"))
		t.patch_file(t.host.controller.mods.root.path_join("Overrides/gold-weight.json"),"item.capacity-tender",[{"id":"silver","value":{"nanokg":7500000}}])
	t.host.controller.mods.rescan()
	if not t.host.controller.mods.rows().any(func(r): return r.id == "gold.review" and r.enabled): t.host.controller.mods.edit("gold.review","toggle")
	return root
