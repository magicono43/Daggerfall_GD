extends "res://tests/ph_population_cases.gd"
## Installed packages and captured loose files reach actual population consumers.
var review_root := ""
func stock(file: String, id: String) -> Dictionary:
	for entry: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://content/"+file)).entries:
		if entry.id == id: return entry.value.duplicate(true)
	return {}
func patch(path: String, domain: String, entries: Array, resource := "catalog", operation := "patch") -> void:
	write(path,JSON.stringify({"domain":domain,"path":resource,"operation":operation,"entries":entries}))
func before_population_prepare(fixture: Dictionary) -> bool:
	review_root = host.controller.mods.root.path_join("Mods/PopulationReview")
	if stage == "mod":
		write(host.controller.mods.root.path_join("Overrides/population-text.csv"),csv([
			row("npc.alternate_random_enemy_selection.label","en","Independent encounters","add","en","",false,false,false,"settings"),
			row("npc.alternate_random_enemy_selection.tooltip","en","Roll once at each random marker.","add","en","",false,false,false,"settings")]))
	var package := manifest("population.review")
	package.capabilities = ["data.layout-inputs-v1","data.npc-archetypes-v1","data.enemy-visuals-v1","data.m2-scenario-v1","data.nonmagical-mechanisms-v1"]
	package.content = ["layout.json","npc.json","visual.json"]
	if stage == "definitions":
		package.capabilities.append("data.loot-v1"); package.content.append("loot.json")
		patch(review_root.path_join("loot.json"),"item.loot",[])
	var data: Dictionary = stock("scenarios/ph_geometry_layout.json","privateers-hold").data
	if stage == "reuse":
		package.content.append_array(["scenario.json","doors.json"])
		write(review_root.path_join("layout.json"),FileAccess.get_file_as_string("res://tests/fixtures/population_two_blocks.json"))
		patch(review_root.path_join("scenario.json"),"session.scenarios",[{"id":preload("res://scripts/data/m2_scenarios.gd").ENTRY_KEY,"value":{"layout":"packs/population.review#two-blocks","review_routes":[]}}])
		patch(review_root.path_join("doors.json"),"loc.mechanisms",[{"id":"two-blocks","value":{"schema":"nonmagical-mechanisms-v1","kind":"layout","layout":"packs/population.review#two-blocks","profile":"ordinary","secrets":[],"overrides":{},"provenance":{"source":"P1 two-block example; ordinary doors only"}}}],"layouts","add")
	else:
		for source: Dictionary in data.population.sources:
			if source.placement == "placement-00001" and source.record == "record-00107": source.enabled = false; source.required = false
			if source.placement == "placement-00001" and source.record == "record-00002": source.selection.id = "dungeon-orc"
		patch(review_root.path_join("layout.json"),"layout.inputs",[{"id":"privateers-hold","value":{"data":data}}],"packs/ph")
	var profile: Dictionary = stock("npc/dungeon_enemies.json","ground-melee-baseline")
	profile.candidates = [{"archetype":"dungeon-orc","weight":1},{"archetype":"dungeon-thief","weight":2}]
	var loadout: Dictionary = stock("npc/dungeon_enemies.json","dungeon-orc-loadout")
	loadout.entries = [fixed_weapon("dfu-item-113",true)]
	patch(review_root.path_join("npc.json"),"npc.archetypes",[{"id":"ground-melee-baseline","value":{"candidates":profile.candidates}},{"id":"dungeon-orc-body","value":{"radius":0.34}},{"id":"dungeon-orc-loadout","value":{"entries":loadout.entries,"quality":"fixed"}}])
	patch(review_root.path_join("visual.json"),"av.enemy-visuals",[{"id":"classic-7-male","value":{"scale":0.95}}])
	patch(host.controller.mods.root.path_join("Overrides/population.json"),"npc.archetypes",[{"id":"ground-melee-baseline","value":{"candidates":[{"archetype":"dungeon-orc","weight":3},{"archetype":"dungeon-thief","weight":1}]}},{"id":"dungeon-orc-body","value":{"radius":0.33}}])
	if stage == "definitions":
		patch(host.controller.mods.root.path_join("Overrides/population.json"),"npc.archetypes",[
			{"id":"dungeon-orc-body","value":{"radius":0.33}},
			{"id":"ground-melee-baseline","value":{"provenance":{"source":"Later annotation"}}}])
	patch(host.controller.mods.root.path_join("Overrides/population-art.json"),"av.enemy-visuals",[{"id":"classic-7-male","value":{"scale":1.05}}])
	write(review_root.path_join("mod.json"),JSON.stringify(package))
	host.controller.mods.rescan(); host.controller.mods.edit("population.review","toggle")
	if stage == "definitions":
		publication_rejections(fixture.classic_source)
		return false
	return true
func publication_rejections(classic: String) -> void:
	var npc_file: String = review_root.path_join("npc.json"); var original := FileAccess.get_file_as_string(npc_file)
	var cases := {"missing-candidate":[{"archetype":"missing-type","weight":1}],"wrong-kind":[{"archetype":"dungeon-orc-body","weight":1}],"zero-weight":[{"archetype":"dungeon-orc","weight":0}]}
	cases["duplicate-weighted-type"] = [{"archetype":"dungeon-rat","weight":1},{"archetype":"dungeon-rat","weight":2}]
	# Legacy packages patch just the mapped array. Check inferred flag
	# coverage separately from explicitly requesting incompatible source draws.
	var mapping: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/StrongholdNightblade/population.json")).entries[0].value
	var mapped: Array = mapping.candidates
	cases["independent-flags"] = mapped
	cases["missing-flag"] = mapped.slice(0,5)
	cases["duplicate-flag"] = mapped+[{"flag":1,"archetype":"dungeon-nightblade"}]
	cases["mixed-selection"] = mapped+[{"archetype":"dungeon-nightblade","weight":1}]
	for label: String in cases:
		var fields := {"candidates":cases[label]}
		if label == "independent-flags": fields.correlation = "source"
		if label in ["duplicate-flag","mixed-selection"]: fields.correlation = "classic-flags"
		patch(npc_file,"npc.archetypes",[{"id":"ground-melee-baseline","value":fields}])
		host.controller.mods.rescan()
		if label == "missing-candidate": host.controller.select_folder(classic)
		else: host.controller.check_content()
		check("atomic publication rejects "+label,false,host.controller.prepared_content.ok)
		check("failed population publishes no active DATA "+label,{},host.controller.providers.definitions._active)
		if label == "missing-candidate":
			# A later provenance patch must not receive blame for the bad array.
			var failed: Dictionary = host.controller.prepared_content
			var broken: Array = failed.get("issues",[]).filter(func(issue): return issue.get("target") == "missing-type")
			check("bad candidate is attributed to the installed array",true,broken.size() == 1 and broken[0].get("provider",{}).get("provider") == "population.review" and broken[0].omittable)
			if broken.size() == 1 and broken[0].omittable:
				var defs: RefCounted = host.controller.providers.definitions
				check("only offending file omitted",true,defs.omit(broken[0].token,failed.ticket,host.controller.mods).ok)
				host.controller.check_content()
				check("rebuild restores valid stock pool",true,host.controller.prepared_content.ok)
				if host.controller.prepared_content.ok:
					var repaired: Dictionary = defs.candidate_domains(host.controller.prepared_content.ticket,["npc.archetypes"])
					var row: Dictionary = repaired.resources["npc.archetypes:catalog"].records["ground-melee-baseline"]
					check("unrelated loose field survives recovery","@loose",row.fields.provenance.provider)
					check("candidate array restored",true,Equal.equal_input(stock("npc/caster_population.json","ground-melee-baseline").candidates,row.value.candidates))
	var body := stock("npc/dungeon_enemies.json","dungeon-thief-body"); body.locomotion = "flying"
	patch(npc_file,"npc.archetypes",[{"id":"dungeon-thief-body","value":{"locomotion":"flying"}}])
	host.controller.mods.rescan(); host.controller.check_content()
	check("undrawn unsupported candidate closure rejects",false,host.controller.prepared_content.ok)
	check("unsupported closure publishes no DATA",{},host.controller.providers.definitions._active)
	var loadout := stock("npc/dungeon_enemies.json","dungeon-thief-loadout")
	loadout.entries = [fixed_weapon("dfu-item-129",true)]
	patch(npc_file,"npc.archetypes",[{"id":"dungeon-thief-loadout","value":{"entries":loadout.entries,"quality":"fixed"}}])
	host.controller.mods.rescan(); host.controller.check_content()
	check("unsupported equipped bow rejects entire candidate closure",false,host.controller.prepared_content.ok)
	check("unsupported weapon publishes no DATA",{},host.controller.providers.definitions._active)
	write(npc_file,original)
	var ordinary := stock("items/loot.json",loadout.loot.profile)
	patch(review_root.path_join("loot.json"),"item.loot",[{"id":ordinary.pools.values()[0],"value":{"provider":"pending.magic"}}])
	host.controller.mods.rescan(); host.controller.check_content()
	check("unsupported special loot rejects entire candidate closure",false,host.controller.prepared_content.ok)
	check("unsupported loot publishes no DATA",{},host.controller.providers.definitions._active)
	patch(review_root.path_join("loot.json"),"item.loot",[])
	write(npc_file,original); host.controller.mods.rescan(); host.controller.check_content()
	check("valid population recovers atomically",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok: observations.failure = host.controller.prepared_content
	host.controller.continue_to_menu("run"); host.render(); shell.synchronize_startup()
	check("definitions checks do not create actors",0,core.enemies._actors.size())
func before_population_entry() -> void:
	if stage != "mod" or not select_control("Settings / Setup"): return
	var toggle := host.panel.find_child("alternate_random_enemy_selection",true,false) as CheckBox
	check("loose catalog reaches selection control",true,toggle != null)
	if toggle != null:
		check("modded selection label and tooltip",["Independent encounters","Roll once at each random marker."],[toggle.text,toggle.tooltip_text])
		check("modded text preserves off default",false,toggle.button_pressed)
	select_control("Cancel")

func check_inventory(inventory: Array) -> void:
	if stage == "reuse":
		check("two repeated block source inventory",6,inventory.size())
		check("second authored layout selected","packs/population.review#two-blocks",core.world._state.layout)
	else: super.check_inventory(inventory)
func population_checks() -> void:
	var p: Dictionary = core.world.population.state
	var expected := enabled_population_count()
	check("actual modded source roster",expected,core.enemies._actors.size())
	check("mod disabled source remains identified",1,p.sources.values().filter(func(r: Dictionary): return r.status == "disabled").size())
	check("completed mod construction released",{},core.enemies._operations)
	check("completed mod MOVE placements released",{},core.enemies.placement._receipts)
	var ids := {}; var changed_fixed := false; var orcs := 0
	for source: Dictionary in p.sources.values():
		check("stable independently composed source identity "+source.id,false,ids.has(source.id)); ids[source.id] = true
		if source.status != "assigned": continue
		var s: Dictionary = core.enemies._residents[core.enemies._actors[source.actor]]
		if source.identity.role == "random-enemy":
			check("captured loose candidate reaches actual actor "+source.id,true,source.archetype in ["dungeon-orc","dungeon-thief"])
			check("independent source retains no correlated flag "+source.id,-1,source.slot_index)
		if source.identity.placement == "placement-00001" and source.identity.record == "record-00002": changed_fixed = s.request.archetype == "dungeon-orc"
		if source.archetype != "dungeon-orc": continue
		orcs += 1
		check("loose body reaches actual MOVE "+source.id,true,absf(core.enemies.placement._bodies[source.actor].body.radius-0.33) < 0.000001)
		var equipment: Dictionary = core.items.equipment.attack_sources(core.snapshot().session,source.actor)
		check("installed loadout reaches actual equipped source "+source.id,true,equipment.ok and equipment.sources.any(func(r): return r.kind == "weapon" and core.items.inspect(core.snapshot().session,r.id).get("record",{}).get("profile") == "dfu-item-113"))
		check("loose art reaches actual AV "+source.id,true,shell.enemy_visuals.instances.has(source.actor) and shell.enemy_visuals.instances[source.actor].profile.value.scale == 1.05)
	check("modded candidate actually selected",true,orcs > 0)
	if stage != "reuse": check("fixed type mod reaches actor",true,changed_fixed)
	var profile: Dictionary = core.actors.definitions.query("npc.archetypes","catalog","ground-melee-baseline")
	check("loose profile attribution","@loose",profile.record.fields.candidates.provider)
	check("changing weights preserves independent selection","source",profile.record.value.correlation)
	check("loose weighted replacement clears inherited default bindings",[],profile.record.value.classic_candidates)
	var before: Array = profile.record.value.candidates.duplicate(true)
	patch(host.controller.mods.root.path_join("Overrides/population.json"),"npc.archetypes",[{"id":"ground-melee-baseline","value":{"candidates":[{"archetype":"dungeon-rat","weight":1}]}}])
	check("published population remains locked",true,Equal.equal_input(before,core.actors.definitions.query("npc.archetypes","catalog","ground-melee-baseline").record.value.candidates))
