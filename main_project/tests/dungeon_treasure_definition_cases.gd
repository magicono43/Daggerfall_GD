extends "res://tests/dungeon_treasure_cases.gd"
func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage; classic_root = fixture.classic_source
	var root: String = preload("res://tests/dungeon_treasure_mods.gd").install(self,"definitions")
	var path := root.path_join("layout.json")
	var good: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var good_loot: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("loot.json")))
	var first := true
	var defects: Array = ["missing-candidate","candidate-body","npc-body","player-form","constructor"] if stage == "pool-definitions" else ["missing-profile","wrong-profile-kind","missing-appearance","wrong-appearance-kind","unknown-body","duplicate-source","malformed-guard"]
	for defect: String in defects:
		var candidate := good.duplicate(true)
		var loot: Dictionary = good_loot.duplicate(true)
		var construction := [{"id":"dfu-item-102","value":{}}]
		var source: Dictionary = candidate.entries[0].value.data.treasure[0]
		var pool_patch := []
		var npc_patch := []
		match defect:
			"missing-profile": source.profile = "not-installed"
			"wrong-profile-kind": source.profile = "ph-ordinary-table"
			"missing-appearance": source.appearances = "not-installed"
			"wrong-appearance-kind": source.appearances = "dropped-loot-216-0"
			"unknown-body": source.body = "not-a-body"
			"duplicate-source": candidate.entries[0].value.data.treasure.append(source.duplicate(true))
			"malformed-guard": source.guard.payload_sha256 = "x".repeat(64)
			"missing-candidate":
				pool_patch.append({"id":"ph-ordinary-weapons","value":{"candidates":["dfu-item-113","not-installed"]}})
			"player-form":
				# Even a race absent from this visit must be constructible.
				var forms: Dictionary = stock("items/loot.json","ph-player-clothing").forms
				forms.khajiit.female.pool = "ph-ordinary-clothing"
				pool_patch.append({"id":"ph-player-clothing","value":{"forms":forms}})
				var armor_forms: Dictionary = stock("items/loot.json","ph-player-armor").forms
				armor_forms.khajiit.female.pool = "ph-ordinary-clothing-female"
				pool_patch.append({"id":"ph-player-armor","value":{"forms":armor_forms}})
				pool_patch.append({"id":"ph-player-weapons","value":{"ammo_body":"unknown"}})
			"npc-body":
				# Even an undrawn, zero-count category must be constructible.
				loot.entries[0].value.chances.CL = 0
				npc_patch.append({"id":"dungeon-thief-loadout","value":{"loot":{"profile":"review-ordinary-treasure","body":"female-human","level":1}}})
			"constructor":
				var shirt := stock("items/construction.json","dfu-item-165")
				shirt.dyes.erase("grey") # Keep blue, the explicit default.
				var armor := stock("items/construction.json","dfu-item-102")
				armor.styles.erase("chain")
				var weapon := stock("items/construction.json","dfu-item-113")
				weapon.materials.erase("silver")
				construction = [{"id":"dfu-item-165","value":{"dyes":shirt.dyes}},{"id":"dfu-item-102","value":{"styles":armor.styles}},{"id":"dfu-item-113","value":{"materials":weapon.materials}},{"id":"dfu-item-131","value":{"materials":["iron"]}}]
				var adapter := preload("res://scripts/data/item_construction.gd").new()
				for entry: Dictionary in construction:
					var explicit: Dictionary = stock("items/construction.json",entry.id).merged(entry.value,true)
					var error: String = adapter.validate_record(entry.id,explicit)
					check("Explicit-only template valid "+entry.id,"",error)
					if not error.is_empty(): return result()
			"candidate-body":
				source.body = "female-human"
				var narrowed := stock("items/construction.json","dfu-item-102")
				narrowed.bodies = ["male-human"]; narrowed.visual.archives = {"male-human":narrowed.visual.archives["male-human"]}
				check("Treasure narrowed constructor is independently valid","",preload("res://scripts/data/item_construction.gd").new().validate_record("dfu-item-102",narrowed))
				construction[0].value = narrowed
		patch_file(root.path_join("npc.json"),"npc.archetypes",npc_patch,"patch","catalog")
		patch_file(root.path_join("pool.json"),"item.loot",pool_patch,"patch","catalog")
		patch_file(root.path_join("construction.json"),"item.construction",construction)
		write(root.path_join("loot.json"),JSON.stringify(loot))
		write(path,JSON.stringify(candidate)); host.controller.mods.rescan()
		if first: host.controller.select_folder(classic_root); first = false
		else: host.controller.check_content()
		check("Treasure installed "+defect+" rejects atomically",false,host.controller.prepared_content.get("ok",false))
		check("Treasure invalid "+defect+" publishes no DATA",true,host.controller.providers.definitions._active.is_empty())
		observations[defect] = host.controller.prepared_content.get("issues",[])
		if defect == "missing-candidate": recover_pool()
		if defect == "player-form":
			check("Incompatible player clothing identifies overridable map",true,observations[defect].any(func(issue):
				return issue.get("target") == "dfu-item-141" and issue.reason.contains("female-khajiit") and issue.omittable and issue.provider.provider == "treasure.review"))
			check("Clothing in armor pool identifies overridable map",true,observations[defect].any(func(issue):
				return issue.get("source") == "ph-player-armor" and issue.reason.contains("Expected armor compatible with female-khajiit") and issue.omittable and issue.provider.provider == "treasure.review"))
			check("Unknown arrow body identifies weapon map",true,observations[defect].any(func(issue):
				return issue.get("source") == "ph-player-weapons" and issue.target == "unknown" and issue.omittable and issue.provider.provider == "treasure.review"))
		if defect == "candidate-body":
			check("Treasure candidate body fails source pool closure",true,observations[defect].any(func(issue): return str(issue.get("reason","")).contains("not closed")))
			check("Incompatible player armor identifies overridden template",true,observations[defect].any(func(issue):
				return issue.get("source") == "dfu-item-102" and issue.reason.begins_with("Expected armor compatible") and issue.omittable and issue.provider.provider == "treasure.review"))
		if defect == "npc-body": check("NPC body rejects incompatible undrawn clothes",true,observations[defect].any(func(issue): return issue.get("target") == "dfu-item-165" and issue.reason.contains("female-human")))
		if defect == "constructor":
			for reason: String in ["Generated clothing dye","Generated armor category","Generated material","Random ammunition"]:
				check(reason+" rejected before assignment",true,observations[defect].any(func(issue): return issue.reason.begins_with(reason)))
	write(path,JSON.stringify(good)); write(root.path_join("loot.json"),JSON.stringify(good_loot)); patch_file(root.path_join("construction.json"),"item.construction",[{"id":"dfu-item-102","value":{}}]); host.controller.mods.rescan(); host.controller.check_content()
	check("Treasure valid installed source/profile publishes",true,host.controller.prepared_content.get("ok",false))
	if stage == "pool-definitions" and host.controller.prepared_content.ok: check_bindings()
	return result()

func recover_pool() -> void:
	var failed: Dictionary = host.controller.prepared_content
	var broken: Array = failed.issues.filter(func(issue): return issue.get("target") == "not-installed")
	check("Broken pool points to installed candidates field",true,broken.size() == 1 and broken[0].omittable and broken[0].provider.provider == "treasure.review")
	if broken.size() != 1 or not broken[0].omittable: return
	var defs: RefCounted = host.controller.providers.definitions
	check("Omit only offending pool file",true,defs.omit(broken[0].token,failed.ticket,host.controller.mods).ok)
	host.controller.check_content()
	check("Rebuild restores valid pool",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok: return
	var current: Dictionary = defs.candidate_domains(host.controller.prepared_content.ticket,["item.loot"])
	var row: Dictionary = current.resources["item.loot:catalog"].records["ph-ordinary-weapons"]
	check("Later provenance and stock candidates survive",["@loose",stock("items/loot.json","ph-ordinary-weapons").candidates],[row.fields.provenance.provider,row.value.candidates])

func check_bindings() -> void:
	var defs: RefCounted = host.controller.providers.definitions
	var detached: Dictionary = defs.candidate_domains(host.controller.prepared_content.ticket,["item.loot","item.construction","npc.archetypes","item.capacity-tender"]).resources
	var row: Dictionary = detached["npc.archetypes:catalog"].records["dungeon-thief-loadout"]
	var profile: Dictionary = detached["item.loot:catalog"].records[row.value.loot.profile].value
	var loot := preload("res://scripts/data/loot.gd")
	var catalog: Dictionary = detached["item.loot:catalog"].records
	var construction: Dictionary = detached["item.construction:profiles"].records
	for kind: String in ["clothing","armor","weapons"]:
		var mapping: Dictionary = catalog["ph-player-"+kind]
		for key: String in ["race","gender","pool","body"]:
			var incomplete: Dictionary = mapping.value.duplicate(true)
			match key:
				"race": incomplete.forms.erase("argonian")
				"gender": incomplete.forms.argonian.erase("male")
				_: incomplete.forms.argonian.male.erase(key)
			check("Missing "+kind+" "+key+" rejects",false,loot.new().validate_record("check",incomplete).is_empty())
		for id: String in ["missing","ph-player-clothing","ph-player-armor","ph-player-weapons","ph-ordinary-armor","ph-ordinary-clothing","ph-ordinary-weapons","ph-ordinary-table"]:
			if id == "ph-ordinary-"+kind: continue
			var altered: Dictionary = mapping.duplicate(true)
			altered.value.forms.argonian.male.pool = id
			check("Invalid mapped "+kind+" "+id+" rejects",false,loot.player_pool_issue(altered,catalog,construction).is_empty())
	var weapons: Dictionary = catalog["ph-player-weapons"].duplicate(true)
	weapons.value.erase("ammo_body")
	check("Weapon map requires explicit ammo body",false,loot.new().validate_record("check",weapons.value).is_empty())
	weapons.value.ammo_body = "female-elf"
	weapons.fields.ammo_body = {"provider":"example.mod","token":"ammo-body-token"}
	var candidates := construction.duplicate()
	var arrows: Dictionary = construction["dfu-item-131"].duplicate(true)
	arrows.value.bodies = ["male-human"]
	candidates["dfu-item-131"] = arrows
	check("Incompatible ammunition identifies mod field","ammo-body-token",loot.player_pool_issue(weapons,catalog,candidates).get("token"))
	weapons.value.ammo_body = "male-human"
	check("Neutral ammunition only needs its declared body",{},loot.player_pool_issue(weapons,catalog,candidates))
	for mode: String in ["enemy","player","fixed","location"]:
		profile.level_mode = mode
		var error := loot.binding_issue(detached,row,"loot",row.value.loot,["player","enemy","fixed"])
		check("NPC loot level "+mode,mode != "location",error.is_empty())
	profile.level_mode = "fixed"
	row.value.loot.body = "unknown"
	check("NPC unknown body rejects",false,loot.binding_issue(detached,row,"loot",row.value.loot,["fixed"]).is_empty())
	var currency: Dictionary = detached["item.capacity-tender:profiles"].records
	currency["unlisted"] = currency.gold.duplicate(true)
	profile.gold = "unlisted"
	check("Declared but unavailable denomination rejects",true,loot.new().validate_references(detached).any(func(issue):
		return issue.get("target") == "unlisted" and issue.reason.contains("money order")))
	profile.gold = "gold"
	var selector: Dictionary = detached["item.construction:profiles"].records.policy
	selector.value.selector.materials.append("extra")
	selector.fields.selector = {"provider":"example.mod","token":"selector-token"}
	check("Unsupported generated material identifies overriding selector",true,loot.new().validate_references(detached).any(func(issue):
		return issue.get("target") == "extra" and issue.token == "selector-token" and issue.omittable))
	selector.value.selector.materials.pop_back()
	profile.table = profile.pools.WP
	check("Table and pool cannot alias one record",true,loot.new().validate_references(detached).any(func(issue): return issue.reason.begins_with("Missing typed loot table")))
	profile.table = "ph-ordinary-treasure"
	check("Wrong-kind profile cannot supply a gold interval",true,loot.new().validate_references(detached).any(func(issue):
		return issue.get("target") == "ph-ordinary-treasure" and issue.reason.begins_with("Missing typed loot table")))
