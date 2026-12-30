extends "res://tests/magic_timed_cases.gd"
## Real production owners and stock modal handlers; only authored fixtures and
## initial pools/clock/input are controlled. No replacement door/item/death owner.
## Only for permuting detached projection inputs after a real death. Never
## installed in CORE. Uses the same readable nonempty ITEM summary for both.
class RemainsOrder extends "res://scripts/combat/corpse_preparation.gd":
	func current(scope: String, actor: String) -> bool:
		return _deaths.has(actor) and _deaths[actor].session == scope

func result() -> Dictionary:
	var r := super.result(); r.fixture = "magic-objects-v1"; return r
func install_objects() -> void:
	if stage not in ["publication","basic"]: install_cases()
	var root: String = host.controller.mods.root.path_join("Mods/Objects")
	var package: Dictionary = manifest("objects.fixture")
	package.content = ["spells.json"]
	package.capabilities = ["data.magic-definitions-v1"]
	if stage not in ["publication","basic"]:
		package.dependencies = [{"id":"health.fixture","version":"1.0.0"}]
		install_object_encounter(root,package)
	var patches := []
	for row: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/object_spells.json")).entries:
		if row.value.kind != "spell": continue
		var effects: Array = row.value.effects.duplicate(true)
		for entry: Dictionary in effects:
			if entry.settings.has("chance"): entry.settings.chance = {"base":100,"plus":0,"per_level":1}
		var changes := {"effects":effects}
		if stage in ["doors","basic","native","native-reader"] and row.id in ["starter-open","starter-lock"]: changes.target = "self"
		patches.append({"id":row.id,"value":changes})
	if stage == "doors":
		write(host.controller.mods.root.path_join("Overrides/prepared.csv"),csv([row("door.lock.locked","en","WARD secured.","replace","en","",false,false,false,"spellbook")]))
	if stage in ["mod-review","invalid","authoring"]: install_mod_objects(root,package)
	if stage in ["touch","direct","billing","conflict","contacts","authoring"]: followup_content(root,package,patches)
	if stage in ["native","native-reader"]:
		var strong: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/timed.json")).entries.filter(func(row): return row.id=="fortify-strength")[0].value.value
		strong.stacking = "strongest"
		package.content.append("strongest.json")
		package.capabilities.append("data.magic-timed-v1")
		write(root.path_join("strongest.json"),JSON.stringify({"domain":"magic.timed","path":"profiles","operation":"patch","entries":[{"id":"fortify-strength","value":{"value":strong}}]}))
		patches.append({"id":"starter-fortify-strength","value":{"effects":[timed_component("fortify-strength",35,2)]}})
	write(root.path_join("spells.json"),JSON.stringify({"domain":Magic.DOMAIN,"path":"catalog","operation":"patch","entries":patches}))
	write(root.path_join("mod.json"),JSON.stringify(package))
	host.controller.mods.rescan()
	if not host.controller.mods.pending().entries.any(func(e): return e.id == "objects.fixture" and e.enabled): host.controller.mods.edit("objects.fixture","toggle")
func install_object_encounter(root: String, package: Dictionary) -> void:
	if stage == "banish-live":
		# Keep the actual PH population, including all of its admission guards.
		package.content.append("dispel.json")
		package.capabilities.append("data.magic-objects-v1")
		var row: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/object_models.json")).entries.filter(func(e): return e.id == "dispel-undead")[0]
		var model: Dictionary = row.value.value
		model.options = {"groups":["animals","undead","daedra","humanoid"],"scope":"interior","radius":5,"line_of_sight":false}
		var patch := {"domain":"magic.objects","path":"profiles","operation":"patch","entries":[{"id":"dispel-undead","value":{"value":model}}]}
		write(root.path_join("dispel.json"),JSON.stringify(patch))
		model.options.radius = 8
		write(host.controller.mods.root.path_join("Overrides/dispel.json"),JSON.stringify(patch))
		return
	package.content.append_array(["layout.json","scenario.json","actors.json","slots.json","melee.json","motion.json","object-models.json","reach.json"])
	package.capabilities.append_array(["data.layout-inputs-v1","data.m2-scenario-v1","data.npc-archetypes-v1","data.enemy-attacks-v1","data.npc-movement-v1","data.magic-objects-v1","data.world-interaction-v1"])
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry_layout.json")).entries[0].value.data
	layout.erase("population")
	write(root.path_join("layout.json"),JSON.stringify({"domain":"layout.inputs","path":"packs/ph","operation":"patch","entries":[{"id":"privateers-hold","value":{"data":layout}}]}))
	var requirements: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry.json")).entries[0].value.requirements
	requirements.erase("population"); requirements.opponents = []
	var actor_records: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/dungeon_enemies.json")).entries
	actor_records.append_array(JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/casters.json")).entries)
	var slot: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/m2_encounter.json")).entries[0].value
	var actors := []; var slots := []
	for index in 1:
		var source: String = "dungeon-imp" if stage == "banish-daedra" else "dungeon-skeleton" if stage in ["banishment","native","native-reader"] else "dungeon-rat"
		var id: String = "objects-actor-"+str(index)
		var actor: Dictionary = actor_records.filter(func(r): return r.id == source)[0].value.duplicate(true)
		actor.attack = "objects-melee"; actor.spells = {"mode":"explicit","entries":[],"tiers":[]}; actor.spellcasting = "none"
		if stage in ["mod-review","souls"]: actor.loadout = "dungeon-skeleton-loadout" # Actual carried loot for competing casters and corpse detection.
		if actor.body != "dungeon-imp-body": actor.movement = "objects-motion"
		actors.append({"id":id,"value":actor})
		var placed: Dictionary = slot.duplicate(true)
		placed.layout = "packs/ph#privateers-hold"; placed.archetypes = [id]
		placed.poses = slot.poses.duplicate(true)
		if source == "dungeon-imp":
			for pose: Dictionary in placed.poses: pose.sole[1] = 1
		slots.append({"id":"objects-slot-"+str(index),"value":placed})
		requirements.opponents.append({"slot":"objects-slot-"+str(index),"archetype":id})
	var melee: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/enemy_attacks.json")).entries[0].value
	melee.reach = 0.01
	write(root.path_join("melee.json"),JSON.stringify({"domain":"combat.enemy-attacks","path":"profiles","operation":"add","entries":[{"id":"objects-melee","value":melee}]}))
	var motion: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/movement.json")).entries.filter(func(r): return r.id == "stock")[0].value
	motion.speed = 0.05; motion.enhanced_positioning = false
	write(root.path_join("motion.json"),JSON.stringify({"domain":"npc.movement","path":"profiles","operation":"add","entries":[{"id":"objects-motion","value":motion}]}))
	write(root.path_join("actors.json"),JSON.stringify({"domain":"npc.archetypes","path":"catalog","operation":"add","entries":actors}))
	write(root.path_join("slots.json"),JSON.stringify({"domain":"npc.archetypes","path":"catalog","operation":"add","entries":slots}))
	var grants: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry.json")).entries[0].value.magic.grants
	for row: Dictionary in case_spells: grants.append({"spell":row.id,"source":"objects-fixture","protected":false})
	var scenario := {"requirements":requirements,"magic":{"grants":grants}}
	if stage in ["control","growth"]:
		scenario.actor = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry.json")).entries[0].value.actor
		scenario.actor.attributes.intelligence = 100 # 50 points on both sides of the price change.
		if stage == "control": grants.resize(38)
	write(root.path_join("scenario.json"),JSON.stringify({"domain":"session.scenarios","path":"catalog","operation":"patch","entries":[{"id":"privateers-hold-geometry","value":scenario}]}))
	var soul: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/object_models.json")).entries.filter(func(r): return r.id == "soul-trap")[0].value.value
	soul.save_modifier = -10000
	var overrides := [{"id":"soul-trap","value":{"value":soul}}]
	if stage == "items":
		var arrows: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/object_models.json")).entries.filter(func(r): return r.id == "create-arrows")[0].value.value
		arrows.allow_drop = true
		overrides.append({"id":"create-arrows","value":{"value":arrows}})
		var blade: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/object_models.json")).entries.filter(func(r): return r.id == "create-steel-dagger")[0].value.value
		blade.enchantment = "regular-035"
		overrides.append({"id":"create-steel-dagger","value":{"value":blade}})
		package.content.append("blade-power.json")
		package.capabilities.append("data.loot-v1")
		var events := {"equipped":{"attribute":"luck","amount":7,"minutes":1440},"breaks":{"attribute":"personality","amount":5,"minutes":10}}
		write(root.path_join("blade-power.json"),JSON.stringify({"domain":"item.loot","path":"catalog","operation":"patch","entries":[{"id":"regular-035","value":{"events":events}}]}))
	write(root.path_join("object-models.json"),JSON.stringify({"domain":"magic.objects","path":"profiles","operation":"patch","entries":overrides}))
	var interaction: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/move/interactions.json")).entries[0].value
	if stage != "direct":
		interaction.reach.door = 32; interaction.info_reach.door = 32
	write(root.path_join("reach.json"),JSON.stringify({"domain":"move.interactions","path":"profiles","operation":"patch","entries":[{"id":"ordinary","value":interaction}]}))
func install_mod_objects(root: String, package: Dictionary) -> void:
	package.content.append_array(["extra-spells.json","extra-costs.json","extra-models.json","soul-policy.json","supplies.json","npc-payment.json"])
	package.capabilities.append("data.item-construction-v1")
	var definitions: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/object_spells.json")).entries
	var models: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/object_models.json")).entries
	var costs: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/object_costs.json")).entries
	var new_defs := []; var new_models := []; var new_costs := []; var new_spells := []
	for spec in [["open","mod-open","objects-open"],["create-item","weave-arrows","objects-weave-arrows"],["create-item","other-body-weave","objects-other-body"]]:
		var effect: Dictionary = definitions.filter(func(r): return r.id == spec[0])[0].value.duplicate(true)
		effect.classic = []; effect.variants = [spec[1]+".default"]; effect.label = "Authored "+spec[1]
		new_defs.append({"id":spec[1],"value":effect})
		var model: Dictionary = models.filter(func(r): return r.id == spec[0])[0].value.duplicate(true)
		if spec[0] == "open": model.value.options.charges = 2
		else: model.value.options.choices = ["woven-arrows","other-body-only","create-steel-dagger"]; model.value.options.unit_ms = 1000
		if spec[1] == "other-body-weave": model.value.options.choices = ["other-body-only"]
		new_models.append({"id":spec[1],"value":model})
		new_costs.append({"id":spec[1],"value":costs.filter(func(r): return r.id == spec[0])[0].value.duplicate(true)})
		var entry := {"effect":spec[1],"variant":spec[1]+".default","settings":{"chance":{"base":100,"plus":0,"per_level":1}} if spec[0] == "open" else {"duration":{"base":3,"plus":0,"per_level":1}}}
		var spell: Dictionary = authored(spec[2],"self","magic",[entry])
		new_defs.append(spell); new_spells.append(spell.id)
	var npc_effect: Dictionary = definitions.filter(func(r): return r.id == "soul-trap")[0].value.duplicate(true)
	npc_effect.classic = []; npc_effect.targets = ["self"]; npc_effect.variants = ["npc-soul-zero.default"]
	new_defs.append({"id":"npc-soul-zero","value":npc_effect})
	var npc_model: Dictionary = models.filter(func(r): return r.id == "soul-trap")[0].value.duplicate(true)
	npc_model.value.recipients = "living-any"; npc_model.value.save_modifier = -10000; npc_model.value.options.maximum_marks = 1
	new_models.append({"id":"npc-soul-zero","value":npc_model})
	new_costs.append({"id":"npc-soul-zero","value":costs.filter(func(r): return r.id == "soul-trap")[0].value.duplicate(true)})
	new_defs.append(authored("objects-npc-soul","self","magic",[{"effect":"npc-soul-zero","variant":"npc-soul-zero.default","settings":{"duration":{"base":6,"plus":0,"per_level":1},"chance":{"base":0,"plus":0,"per_level":1}}}]))
	new_spells.append("objects-npc-soul")
	new_defs.append(authored("objects-npc-soul-full","self","magic",[{"effect":"npc-soul-zero","variant":"npc-soul-zero.default","settings":{"duration":{"base":6,"plus":0,"per_level":1},"chance":{"base":100,"plus":0,"per_level":1}}}]))
	new_spells.append("objects-npc-soul-full")
	var identify_entry: Dictionary = definitions.filter(func(r): return r.id == "starter-identify")[0].value.effects[0].duplicate(true)
	identify_entry.settings.chance = {"base":100,"plus":0,"per_level":1}
	new_defs.append(authored("objects-mixed-identify","self","magic",[{"effect":"mod-open","variant":"mod-open.default","settings":{"chance":{"base":100,"plus":0,"per_level":1}}},identify_entry]))
	new_spells.append("objects-mixed-identify")
	var payment: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(host.controller.mods.root.path_join("Mods/Health/policy.json"))).entries[0].value.value
	payment.spells["objects-npc-soul"] = {"automatic":false,"npc_mode":"free"}
	payment.spells["objects-npc-soul-full"] = {"automatic":false,"npc_mode":"free"}
	write(root.path_join("npc-payment.json"),JSON.stringify({"domain":"magic.casting","path":"profiles","operation":"patch","entries":[{"id":"default","value":{"value":payment}}]}))
	var choice: Dictionary = models.filter(func(r): return r.id == "create-arrows")[0].value.duplicate(true)
	choice.value.label = "Woven arrows · seventeen"; choice.value.quantity = 17
	if stage == "invalid": choice.value.profiles["male-human"] = "missing-creation-profile"
	new_models.append({"id":"woven-arrows","value":choice})
	var other_body: Dictionary = models.filter(func(r): return r.id == "create-robes")[0].value.duplicate(true)
	var actor_gender: String = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry.json")).entries[0].value.actor.identity.gender
	for body: String in other_body.value.profiles.keys():
		if body.begins_with(actor_gender+"-"): other_body.value.profiles.erase(body)
	new_models.append({"id":"other-body-only","value":other_body})
	var soul: Dictionary = models.filter(func(r): return r.id == "soul-dungeon-rat-body")[0].value.duplicate(true)
	soul.value.label = "Runed rat"; soul.value.strength = 444
	new_models.append({"id":"mod-rat-soul","value":soul})
	var policy: Dictionary = models.filter(func(r): return r.id == "soul-trap")[0].value.value.duplicate(true)
	policy.options.souls["dungeon-rat-body"] = "mod-rat-soul"; policy.save_modifier = -10000
	write(root.path_join("extra-spells.json"),JSON.stringify({"domain":Magic.DOMAIN,"path":"catalog","operation":"add","entries":new_defs}))
	write(root.path_join("extra-costs.json"),JSON.stringify({"domain":"magic.casting","path":"profiles","operation":"add","entries":new_costs}))
	write(root.path_join("extra-models.json"),JSON.stringify({"domain":"magic.objects","path":"profiles","operation":"add","entries":new_models}))
	write(root.path_join("soul-policy.json"),JSON.stringify({"domain":"magic.objects","path":"profiles","operation":"patch","entries":[{"id":"soul-trap","value":{"value":policy}}]}))
	var supply: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/items/object_supplies.json")).entries[0].value.supply.duplicate(true)
	supply.capacity = 400; supply.label = "Package vessel"
	write(root.path_join("supplies.json"),JSON.stringify({"domain":"item.construction","path":"profiles","operation":"patch","entries":[{"id":"ordinary-soul-container","value":{"supply":supply}}]}))
	supply.capacity = 500; supply.label = "Runed vessel"
	write(host.controller.mods.root.path_join("Overrides/object-supplies.json"),JSON.stringify({"domain":"item.construction","path":"profiles","operation":"patch","entries":[{"id":"ordinary-soul-container","value":{"supply":supply}}]}))
	var open_policy: Dictionary = new_models[0].value.value.duplicate(true); open_policy.options.charges = 3
	var create_policy: Dictionary = new_models[1].value.value.duplicate(true); create_policy.options.choices.reverse(); create_policy.options.unit_ms = 2500
	write(host.controller.mods.root.path_join("Overrides/object-policy.json"),JSON.stringify({"domain":"magic.objects","path":"profiles","operation":"patch","entries":[{"id":"mod-open","value":{"value":open_policy}},{"id":"weave-arrows","value":{"value":create_policy}}]}))
	var scenario: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("scenario.json")))
	for id: String in new_spells: scenario.entries[0].value.magic.grants.append({"spell":id,"source":"objects-mod-review","protected":false})
	write(root.path_join("scenario.json"),JSON.stringify(scenario))
func run(h: Control, input: Dictionary) -> Dictionary:
	configure(h); host.set_physics_process(false)
	if stage != "publication": install_objects()
	var started_at: int = Time.get_ticks_usec()
	host.controller.select_folder(input.classic_source)
	observations.preparation_usec = Time.get_ticks_usec()-started_at
	check("complete current DATA adapter composition publishes",stage not in ["invalid","conflict"],host.controller.prepared_content.ok)
	if stage == "conflict":
		var issues: Array = host.controller.prepared_content.get("issues",[])
		observations.issues = issues
		for id in ["starter-recall","starter-lock","starter-open"]:
			check("conflict identifies the responsible effects provider for "+id,true,issues.any(func(r): return r.get("source") == id and r.get("provider",{}).get("provider") == "objects.fixture"))
		check("both choice slots named",true,str(issues).contains("Slot 1 (magic.recall) conflicts with slot 2 (magic.identify)"))
		check("broken sibling names missing reference",true,str(issues).contains("missing-door-effect"))
		check("no partial publication",true,host.controller.providers.magic_data._index.is_empty())
		var bad: Array = issues.filter(func(issue): return issue.get("source") == "starter-recall")
		if bad.size() != 1: check("one exact rejection",1,bad.size()); return result()
		var registry: RefCounted = host.controller.providers.definitions
		var ticket: int = host.controller.prepared_content.get("ticket",-1)
		var removed: Dictionary = registry.omit(bad[0].token,ticket,host.controller.mods)
		check("omit responsible contribution only",true,removed.ok)
		if not removed.ok: observations.omission = removed; return result()
		host.controller.check_content()
		check("new candidate validates",true,host.controller.prepared_content.ok)
		if not host.controller.prepared_content.ok: observations.rebuild = host.controller.prepared_content.get("issues",[]); return result()
		if not host.controller.menu_entered: host.controller.continue_to_menu("run")
		for id in ["starter-recall","starter-open","starter-lock"]:
			var resolved: Dictionary = registry.query(Magic.DOMAIN,"catalog",id)
			check("unrelated loose label survives "+id,true,resolved.ok and resolved.record.value.name == "Later name only" and resolved.record.fields.name.provider == "@loose" and resolved.record.value.effects.size() == 1)
		check("active publication cannot be replaced",false,registry.prepare(host.controller.mods,false).ok)
		check("post-rejection point query remains usable",true,registry.point_query(Magic.DOMAIN,{"op":"spell","id":"starter-recall"}).ok)
		return result()
	if stage == "invalid":
		observations.rejected_candidate = host.controller.prepared_content.get("issues",[])
		check("invalid creation reference rejects without partial catalog",true,not host.controller.prepared_content.ok and host.controller.providers.magic_data._index.is_empty())
		check("invalid diagnostics identify the creation mapping",true,host.controller.prepared_content.get("issues",[]).any(func(r): return str(r.get("reason","")).contains("Creation requires")))
		return result()
	if not host.controller.prepared_content.ok: observations.publication_failure = host.controller.prepared_content; return result()
	host.controller.continue_to_menu("save" if stage in ["native","native-reader","flight","flight-reader"] else "run"); host.render(); shell.synchronize_startup()
	for id in ["open","lock","identify","create-item","soul-trap","dispel-undead","dispel-daedra"]:
		check("qualified published object family resolves "+id,true,host.controller.providers.definitions.query("magic.objects","profiles",id).ok)
	if stage == "publication": return result()
	core.provider = HealthEntry.new(shell); core.provider.laboratory = lab; lab.core = weakref(core)
	core.health_effects.applied.connect(observe); core.health_effects.resolved.connect(resolved)
	core.state_changed.connect(entry_state); core.state_changed.connect(hold_native)
	if stage in ["native-reader","flight-reader"]:
		if stage == "flight-reader": await read_doors()
		else: await object_cold_reader()
		if hold != 0: core.gates.release(hold,"casting-test"); hold = 0
		if core.snapshot().ready: await return_title()
		return result()
	start_scenario("survey-lock" if stage in ["touch","authoring"] else "survey-1" if stage in ["doors","direct","flight","contacts"] else ""); await wait_entry(); await frames(3)
	check("ordinary PH enters through real owners",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.entry_failure = {"state":core.snapshot(),"message":shell.message,"timings":core.provider.timings,"reason":observations.get("entry_reason","")}; return result()
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
	if stage in ["control","growth"]: await control_checks()
	elif stage == "doors": await door_objects()
	elif stage == "touch": await touch_checks()
	elif stage == "contacts": await contact_checks()
	elif stage == "authoring": await authoring_checks()
	elif stage == "starter": await starter_checks()
	elif stage == "billing": await billing_checks()
	elif stage in ["direct","flight"]: await direct_checks()
	elif stage == "items": await item_objects()
	elif stage in ["souls","soul-empty"]: await soul_objects()
	elif stage in ["banishment","banish-daedra"]: await banish_objects()
	elif stage == "banish-live": await live_banishment()
	elif stage == "native": await object_native_checks()
	elif stage == "mod-review": await mod_object_checks()
	else: await basic_objects()
	core.gates.release(hold,"casting-test"); hold = 0
	await return_title()
	return result()
func basic_objects() -> void:
	await cast_checked("starter-open")
	check("paid Open prepares one real source",1,core.object_spells._prepared.get("open",{}).get("charges",0))
	await cast_checked("starter-lock")
	check("Open and Lock coexist independently",2,core.object_spells._prepared.size())
	await cast_checked("starter-create-item")
	shell.sync_magic_choices()
	var top: Dictionary = shell.windows.top()
	check("Create Item opens its real stock modal","create-item",top.get("data",{}).get("kind",""))
	check("the stock picker offers every DATA choice",29,top.get("data",{}).get("choices",[]).size())
	if top.get("data",{}).get("kind") != "create-item": observations.choice_failure = core.object_spells.choice_projection(); return
	if DisplayServer.get_name() != "headless": shell.schedule_render(); await frames(3); await shot("create-item-picker")
	var before: int = core.items._possessions.size()
	var made: Dictionary = shell.respond_object_choice(top,["create-steel-dagger"])
	check("stock confirmation creates through ITEM",true,made.ok)
	if not made.ok: observations.creation_failure = made; return
	check("one selected possession is inserted",before+1,core.items._possessions.size())
	var item: Dictionary = core.items.inspect(core.snapshot().session,made.item).record
	check("the created item is not automatically equipped",false,item.state.equipped)
	check("the item has an actual positive expiry",true,item.state.summoned and int(item.state.expiry) > int(core.calendar.query().timestamp))
	check("creation releases recovery",true,tick(100).ok)
	refill(); var mana_before: int = mana()
	check("Identify can start normally",true,begin_spell("starter-identify").ok)
	check("Identify release opens without deferred debit",true,tick(200).ok)
	check("opening Identify does not spend magicka",mana_before,mana())
	shell.sync_magic_choices(); top = shell.windows.top()
	check("Identify uses the stock batch modal","identify",top.get("data",{}).get("kind",""))
	if top.get("data",{}).get("kind") != "identify": return
	var choices: Array = top.data.choices
	check("real unknown soul container is offered",1,choices.size())
	if choices.is_empty(): return
	if DisplayServer.get_name() != "headless": shell.schedule_render(); await frames(3); await shot("identify-picker")
	var identified: Dictionary = shell.respond_object_choice(top,[choices[0].id])
	check("one selected batch identifies through ITEM",true,identified.ok)
	if not identified.ok: observations.identify_failure = identified; return
	check("a nonempty batch pays exactly its declared quote",mana_before-int(identified.cost),mana())
	check("captured item knowledge is authoritative",true,core.items.inspect(core.snapshot().session,choices[0].item).record.state.knowledge.identity)
	shell.sync_magic_choices(); top = shell.windows.top()
	check("completed batch leaves no already-known item offered",[],top.data.choices)
	check("stock cancel closes remaining Identify session",true,shell.respond_object_choice(top,[],true).ok)
	check("Identify recovery settles",true,tick(100).ok)
	check("object delivery results are released",{},core.object_spells._results)
	var disclosed: Dictionary = core.timed_effects.disclosed_effects(core.snapshot().session,core.player_actor)
	check("prepared Open/Lock are disclosed by the real effects owner",2,disclosed.groups.filter(func(g): return str(g.id).begins_with("prepared-")).size())
	if DisplayServer.get_name() != "headless":
		shell.vitals_view.open_details(); await frames(3)
		shell.vitals_view._details_scroll.grab_focus()
		check("actual effects details accepts navigation focus",true,shell.vitals_view._details_scroll.has_focus())
		await shot("prepared-door-powers"); shell.vitals_view.close_details()
	var started: int = Time.get_ticks_usec(); var builds: int = host.controller.providers.magic_data.builds
	var draws: Dictionary = core.randomness.snapshot()
	for i in 1000: core.object_spells.model("open"); core.object_spells.prepared_projection()
	observations.point_queries = {"count":1000,"elapsed_usec":Time.get_ticks_usec()-started,"catalog_builds_before":builds,"catalog_builds_after":host.controller.providers.magic_data.builds,"real_residents":core.enemies._actors.size()}
	check("object point queries never rebuild the complete catalog",builds,host.controller.providers.magic_data.builds)
	check("object point queries never roll",draws,core.randomness.snapshot())
	shell.focus_changed(true); await press(KEY_C); shell.deliver_input()
	check("stock Abort Spell cancels prepared door powers",{},core.object_spells.prepared_projection())
func aim_object(point: Vector3) -> void:
	var eye: Vector3 = shell.view.combat_aim(core.snapshot().session).origin
	var d: Vector3 = (point-eye).normalized()
	check("aim uses actual MOVE view authority",true,shell.view.place_facing(core.snapshot().session,{"version":1,"yaw":rad_to_deg(atan2(d.x,-d.z)),"pitch":-rad_to_deg(asin(d.y))}))
func visible_door(unlocked_only := false) -> Dictionary:
	var loc: Node = shell.dungeon_assembly.mechanism_owner()
	var candidates: Array = loc._states.values().filter(func(r): return r.ordinary and (not unlocked_only or int(r.lock) == 0))
	var position: Vector3 = shell.view.combat_aim(core.snapshot().session).origin
	candidates.sort_custom(func(x,y): return position.distance_squared_to(x.node.global_transform*x.centre) < position.distance_squared_to(y.node.global_transform*y.centre))
	for row: Dictionary in candidates:
		aim_object(row.node.global_transform*row.centre)
		await frames(1)
		var target: Dictionary = core.interactions.target()
		if target.ok and target.target.get("id") == row.id: return target
	return {}
func door_objects() -> void:
	var found: Dictionary = await visible_door(true)
	check("actual PH ray finds an unlocked ordinary door",true,not found.is_empty())
	if found.is_empty(): return
	var loc: Node = shell.dungeon_assembly.mechanism_owner()
	var key: String = found.target.key
	var level: int = core.actors.magic_context(core.snapshot().session,core.player_actor,[]).level
	var practice := training("mysticism")
	await cast_checked("starter-lock")
	check("no practice on preparation",practice,training("mysticism"))
	var locked: Dictionary = core.interactions.activate()
	check("prepared mod activation routes prepared Lock",true,locked.ok)
	core.interactions._feedback(locked)
	check("single prepared activation uses replacement text","WARD secured.",shell.gameplay_hud.notices.announcement.get("text"))
	core.interactions._feedback(core.interactions.result("handled","Ordinary lock.","mechanism.locked"))
	check("ordinary matching mechanism kind keeps its literal","Ordinary lock.",shell.gameplay_hud.notices.announcement.get("text"))
	shell.gameplay_hud.notices.announcement.clear()
	check("first valid use earns practice",practice+1,training("mysticism"))
	check("LOC commits captured caster difficulty",level,loc.projection(key).lock)
	check("genuine Lock consumes preparation",false,core.object_spells._prepared.has("lock"))
	await cast_checked("starter-open")
	var opened: Dictionary = core.interactions.activate()
	check("prepared mod activation routes prepared Open",true,opened.ok)
	check("Open changes authoritative LOC lock",0,loc.projection(key).lock)
	check("Open requests actual door motion",true,loc.projection(key).moving or loc.projection(key).open)
	check("genuine Open consumes preparation",false,core.object_spells._prepared.has("open"))
	core.gates.release(hold,"casting-test"); hold = 0
	for i in 180:
		if not loc.projection(key).moving: break
		await host.get_tree().physics_frame
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
	check("real motion reaches the open endpoint",true,loc.projection(key).open)
	await cast_checked("starter-open"); await cast_checked("starter-lock")
	found = await visible_door()
	check("current ray reacquires a real door",true,not found.is_empty())
	if found.is_empty(): return
	var old: Dictionary = core.object_spells.prepared_projection()
	# Let the actual Open/Lock dialog be the sole pause during this check.
	core.gates.release(hold,"casting-test")
	var audio: Node3D = shell.local_audio
	var clip: Dictionary = audio.play_enemy(core.snapshot().session,"door-test",161,"creature-voice",audio.listener.global_position)
	check("world sound before door choice",true,clip.ok)
	check("both preparations defer to an explicit choice",true,core.interactions.activate().ok)
	shell.sync_magic_choices(); var top: Dictionary = shell.windows.top()
	check("door choice permits menu playback and blocks saves",true,core.gates.menu_pause_only() and core.gates.blocked("save"))
	if clip.ok:
		# Spatial playback starts on a mixer update after play().
		await frames(6)
		var voice: Dictionary = audio.voices.get("door-test",{})
		check("world sound continues under door choice",true,not voice.is_empty() and not voice.node.stream_paused and voice.node.get_playback_position() > 0)
		audio.stop_source("door-test")
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
	check("stock Open/Lock choice is explicit","door",top.get("data",{}).get("kind",""))
	if top.get("data",{}).get("kind") != "door": return
	if DisplayServer.get_name() != "headless": shell.schedule_render(); await frames(3); await shot("prepared-door-choice")
	var canceled_token: Dictionary = top.data.token.duplicate(true)
	check("door choice cancel is accepted",true,shell.respond_object_choice(top,[],true).ok)
	check("picker cancel earns nothing extra",practice+2,training("mysticism"))
	check("cancel preserves both prepared sources",old,core.object_spells.prepared_projection())
	check("fresh door activation opens another choice",true,core.interactions.activate().ok)
	shell.sync_magic_choices(); top = shell.windows.top()
	check("reopened door dialog has a fresh owner token",true,top.data.token != canceled_token)
	check("canceled owner token cannot operate a later door choice",false,core.object_spells.choose(canceled_token,["lock"]).ok)
	check("canceled owner token cannot cancel a later door choice",false,core.object_spells.cancel(canceled_token).ok)
	check("stale owner callback preserves both preparations",old,core.object_spells.prepared_projection())
	var selected: Dictionary = shell.respond_object_choice(top,["lock"])
	check("selected door operation commits through LOC",true,selected.ok)
	for i in 3: await host.get_tree().process_frame
	check("LOC reports an actual success","locked",selected.get("kind","missing"))
	check("picker result reaches visible gameplay","WARD secured.",shell.gameplay_hud.canvas._announcement.text)
	if DisplayServer.get_name() != "headless": await shot("prepared-choice-result")
	check("one operation leaves the other preparation",true,core.object_spells._prepared.has("open") and not core.object_spells._prepared.has("lock"))
	check("stale door choice cannot repeat",false,shell.respond_object_choice(top,["lock"]).ok)
func item_objects() -> void:
	var notices := []
	var listener := func(session: String, key: String):
		if session == core.snapshot().session: notices.append(key)
	core.items.utility.possession_expired.connect(listener)
	await cast_checked("starter-create-item"); shell.sync_magic_choices()
	var made: Dictionary = shell.respond_object_choice(shell.windows.top(),["create-steel-dagger"])
	check("temporary weapon inserts through the stock picker",true,made.ok)
	if not made.ok: observations.creation_failure = made; return
	check("committed creation reaches HUD with time",true,shell.gameplay_hud.notices.announcement.get("text","").begins_with("You have created ") and shell.gameplay_hud.notices.announcement.text.contains("will vanish in"))
	check("post-choice cast recovery finishes",true,tick(100).ok)
	var item: Dictionary = core.items.inspect(core.snapshot().session,made.item).record
	check("stock inventory opens for the created weapon",true,shell.inventory_view.open().ok)
	var inventory: RefCounted = shell.inventory_view
	var info := preload("res://scripts/ui/inventory_info.gd")
	var hidden: Dictionary = item.duplicate(true)
	hidden.state.knowledge.lifetime = false
	check("summoned Info respects knowledge",true,info.describe(inventory,item).contains("Vanishes in") and not info.describe(inventory,hidden).contains("Vanishes in"))
	if DisplayServer.get_name()!="headless":
		inventory.set_mode("info")
		await frames(2)
		check("summoned Info opens",true,inventory.activate(inventory._capture(item,inventory.context)).ok)
		await frames(3)
		check("lifetime visible without revealing power",true,inventory.feedback.contains("Vanishes in") and not inventory.feedback.contains("Strength"))
		await shot("summoned-info")
		inventory.dismiss_feedback()
		await frames(2)
	inventory.set_mode("remove"); await frames(2)
	inventory.select(inventory._capture(item,inventory.context))
	check("default refuses ground transfer","summoned_restricted",inventory._transfer(inventory.selection,1,false).get("kind"))
	check("no stock drop mutation",true,core.world.piles.records.is_empty() and core.items.inspect(core.snapshot().session,item.id).record == item)
	inventory.set_mode("equip"); await frames(2)
	inventory.select(inventory._capture(item,inventory.context))
	var equipped: Dictionary = inventory.equip_to_slot("")
	check("stock Equip admits the temporary weapon",true,equipped.ok)
	if not equipped.ok: observations.equipment_failure = equipped
	inventory.close()
	var key: String = core.items.collections._key(made.item)
	check("created source is in actual equipped arrangement",true,core.items.equipment._actors[core.player_actor].items.has(key))
	check("created weapon becomes the actual hand source",made.item,core.player_combat.source().source.id)
	var live: Array = core.timed_effects._states.get(core.player_actor,{}).values()
	var released := live.filter(func(r): return r.origin.kind=="item-event" and r.origin.number==made.item.number)
	check("temporary held power",1,live.filter(func(r): return r.origin.kind=="equipment" and r.origin.item==key).size())
	check("released equip effect",[7],released.map(func(r): return r.power))
	check("both provenances qualify for capture",true,core.items.special_record(core.items._possessions[key]))
	var altered: Dictionary = core.items._possessions[key].duplicate(true)
	altered.state.provenance["created-choice-model"] = "invalid"
	check("temporary magic rejects changed choice",false,core.items.special_record(altered))
	check("ordinary COMBAT ready draws the temporary weapon",true,core.player_combat.request_ready().ok)
	for i in 240:
		if not core.items._possessions.has(key): break
		var clock: Dictionary = core.calendar.query()
		var remaining: int = int(item.state.expiry)-int(clock.timestamp)
		if remaining <= 120: break
		var step := tick(clampi((remaining-120)*1000000/int(clock.rate_units),1,1000))
		if not step.ok: observations.expiry_failure = step; break
	var attack: Dictionary = core.player_combat.admit()
	check("real COMBAT admits an unreleased attack just before source expiry",true,attack.ok)
	if not attack.ok: observations.expiry_attack_failure = attack
	# Controlled unresolved custody at the actual deadline. Release only
	# the barrier, leaving the original TIME assignment for CORE to resume.
	core.items.outdoor._holds[key] = {"fixture":true}
	var blocked := tick(100)
	check("protected expiry retains the assigned cleanup",true,not blocked.ok and core.calendar.pending() and not core.items.utility.capture_ready())
	check("pending cleanup retains the exact unit without a notice",true,core.items._possessions.has(key) and notices.is_empty())
	check("pending cleanup cannot extend eligibility","expired",core.items.condition.usable(core.snapshot().session,made.item).get("kind"))
	core.items.outdoor._holds.erase(key)
	core.gates.release(hold,"casting-test")
	var resumed: Dictionary = shell.retry_calendar_settlement()
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
	check("TIME resumes expiry before that attack's contact marker",true,resumed.ok)
	if not resumed.ok: observations.expiry_retry = resumed
	check("actual TIME expires the created possession",false,core.items._possessions.has(key))
	check("outgoing time cannot expire an earlier saved weapon",false,core.items.utility.expired(item,int(item.state.expiry)-1))
	check("saved deadline remains exclusive",true,core.items.utility.expired(item,int(item.state.expiry)))
	check("expiry removes the real equipment reference",false,core.items.equipment._actors[core.player_actor].items.has(key))
	check("expiry releases its processing record",{},core.items.utility._expiry)
	check("one equipped removal notice",[key],notices)
	check("expired unit no longer promises future lifetime",false,shell.gameplay_hud.notices.announcement.get("context","")=="created-"+key)
	live = core.timed_effects._states.get(core.player_actor,{}).values()
	check("held power gone",[],live.filter(func(r): return r.origin.kind=="equipment" and r.origin.item==key))
	check("released equip effect survived with original deadline and no Breaks",released,live.filter(func(r): return r.origin.kind=="item-event" and r.origin.number==made.item.number))
	check("expiry completes its TIME handoff",false,core.calendar.pending())
	check("expiry restores a usable equipment source",true,core.items.equipment.player_hand_source(core.snapshot().session,core.player_actor,"right").ok)
	check("expired weapon cannot remain the drawn attack source",true,core.player_combat.source().source.get("id",{}) != made.item)
	check("expiry cancels unreleased COMBAT intent",false,core.player_combat._unfinished())
	if DisplayServer.get_name()!="headless":
		shell.schedule_render()
		await frames(3)
		await shot("summoned-expiry")
	await cast_checked("starter-create-item"); shell.sync_magic_choices()
	var arrows: Dictionary = shell.respond_object_choice(shell.windows.top(),["create-arrows"])
	check("temporary arrows create through the actual picker",true,arrows.ok)
	if not arrows.ok: observations.arrow_failure = arrows; return
	tick(100)
	var source: Dictionary = core.items.inspect(core.snapshot().session,arrows.item).record
	check("created arrow quantity is DATA-defined",10,source.quantity)
	check("stock inventory opens for partial temporary drop",true,inventory.open().ok)
	inventory.set_mode("remove"); await frames(2); inventory.select(inventory._capture(source,inventory.context))
	var moved: Dictionary = inventory._transfer(inventory.selection,4,false)
	check("actual ITEM/WORLD splits and transfers temporary arrows",true,moved.ok)
	if not moved.ok: observations.arrow_transfer_failure = moved; inventory.close(); return
	inventory.close()
	var copies: Array = core.items._possessions.values().filter(func(r): return r.state.summoned and r.profile == source.profile)
	check("partial transfer preserves the exact unit count",10,copies.reduce(func(total,r): return total+int(r.quantity),0))
	check("both custodians preserve absolute expiry",true,copies.size() == 2 and copies.all(func(r): return r.state.expiry == source.state.expiry))
	for i in 240:
		if not core.items._possessions.values().any(func(r): return r.state.summoned): break
		var step := tick(1000)
		if not step.ok: observations.transferred_expiry_failure = step; break
	check("TIME expires all transferred summoned arrow units",false,core.items._possessions.values().any(func(r): return r.state.summoned))
	core.world.piles.collect_empty()
	check("WORLD releases the emptied ground pile",{},core.world.piles.records)
	check("carried split only, no remote notice",2,notices.size())
	core.items.utility.possession_expired.disconnect(listener)
func object_target() -> String:
	var roster: Array = core.enemies.sensory_roster(core.snapshot().session)
	check("qualified real object recipient exists",1,roster.size())
	if roster.is_empty(): return ""
	var target: String = roster[0]
	var context: Dictionary = core.casting.world.context()
	aim_object(context.poses[target].position)
	return target
func projectile_object(spell: String, target: String, tolerate_failure := false) -> bool:
	if not core.vital_consumer(core.snapshot().session,lab,"casting-laboratory").is_empty(): refill()
	var context: Dictionary = core.casting.world.context()
	aim_object(context.poses[target].position)
	var begun := begin_spell(spell)
	check("actual object projectile begins "+spell,true,begun.ok)
	if not begun.ok: observations[spell] = begun; return false
	for i in 40:
		var step := tick(50)
		if not step.ok:
			observations[spell] = step
			return tolerate_failure
		if not core.casting.casting(core.player_actor) and core.casting._flights.is_empty(): return true
	observations[spell] = {"flights":str(core.casting._flights),"casts":str(core.casting._casts)}
	return false
func soul_objects() -> void:
	var endings := []
	core.object_spells.souls.settled.connect(func(_session, outcome): endings.append(outcome))
	var target := object_target()
	if target.is_empty(): return
	check("real projectile marks a living eligible monster",true,await projectile_object("starter-soul-trap",target))
	check("mark is visible before any lethal roll",true,"Trap active." in shell.gameplay_hud.notices.rows())
	var records: Dictionary = core.object_spells.souls._marks.get(target,{})
	check("one current claim survives after payload release",1,records.size())
	if records.is_empty(): observations.mark_failure = {"outcomes":outcomes,"resolutions":resolutions}; return
	var av: Node3D = shell.utility_presentation
	var before_death := {}
	if stage == "souls":
		for spell: String in ["starter-detect-enemy","starter-detect-magic","starter-detect-treasure"]:
			if not await cast_checked(spell): return
		av.refresh()
		before_death = av._binding
		var categories: Array = av._subjects.filter(func(s): return s.kind == "actor" and s.id == target).map(func(s): return s.category)
		categories.sort()
		check("marked live monster has two independent indicators",["enemy","magic"],categories)
		if not result().ok: return
	var old: Dictionary = records.values()[0].duplicate(true)
	var draws: Dictionary = core.randomness.snapshot()
	var bundles: Dictionary = core.health_effects.counter.bundles(core.snapshot().session,target)
	check("Soul Trap exposes its actual dispellable source",true,bundles.ok and bundles.choices.any(func(b): return old.id in b.components))
	check("claim/source queries never draw capture RNG",draws,core.randomness.snapshot())
	check("compatible recast uses actual projectile delivery",true,await projectile_object("starter-soul-trap",target))
	check("same-source recast extends without a duplicate claim",1,records.size())
	check("extension does not announce a second start",["Trap active."],shell.gameplay_hud.notices.rows().filter(func(row): return row.begins_with("Trap active.")))
	check("same-source lifetime actually extends",true,int(records[old.id].expiry) > int(old.expiry))
	if stage == "soul-empty":
		var gem: Dictionary = core.items._possessions.values().filter(func(r): return r.kind == "soul-container")[0]
		check("stock inventory opens for soul-container drop",true,shell.inventory_view.open().ok)
		var inv: RefCounted = shell.inventory_view
		inv.set_mode("remove"); await frames(2); inv.select(inv._capture(gem,inv.context))
		var moved: Dictionary = inv._transfer(inv.selection,1,false)
		check("actual ITEM/WORLD drop removes carried container",true,moved.ok)
		if not moved.ok: observations.drop_failure = moved; inv.close(); return
		inv.close()
		check("lethal damage reaches real no-container policy",true,await projectile_object("health-test-kill-bolt",target))
		check("successful trap without a carried container prevents death",1,core.actors.vital_projection(core.snapshot().session,target).current.health)
		check("visible reason for survival",true,"You have no empty soul traps!\nThe creature survives." in shell.gameplay_hud.notices.rows())
		if DisplayServer.get_name() != "headless":
			await shot("soul-trap-survival") # Wait for the HUD to draw, not just physics frames.
			var canvas: Control = shell.gameplay_hud.canvas
			var shown: Array = canvas._popup_labels.filter(func(label): return label.visible and label.text.begins_with("You have no empty soul traps!"))
			check("survival draws on the current HUD",1,shown.size())
			if shown.size() == 1:
				var line: Label = shown[0]
				observations.survival = [line.get_line_count(),line.get_visible_line_count(),str(line.size)]
				check("all wrapped survival lines fit",line.get_line_count(),line.get_visible_line_count())
				check("survival lies within the routine clip",true,Rect2(Vector2.ZERO,canvas._popup_clip.size).encloses(line.get_rect()))
		check("prevented lethal attempt captures no soul",{},core.items.utility._stored)
		check("prevented attempt retains the useful current claim",true,core.object_spells.souls._marks.has(target))
		check("fulfilled prevented attempt releases its decisions",{},core.object_spells.souls._lethal)
		check("another genuine lethal attempt is independently evaluated",true,await projectile_object("health-test-kill-bolt",target))
		check("one outcome per actual prevention",["trap-survival","trap-survival"],endings)
		check("second prevented attempt still leaves one health",1,core.actors.vital_projection(core.snapshot().session,target).current.health)
	else:
		core.object_spells.faults.soul_after_insert = true
		check("controlled lost acknowledgement reaches actual lethal capture",true,await projectile_object("health-test-kill-bolt",target,true))
		check("unfinished capture has no final popup",[],endings)
		check("one soul is committed before acknowledgement",1,core.items.utility._stored.size())
		var assigned_draws: Dictionary = core.randomness.snapshot().sources.magic
		var recovered: Dictionary = core.casting.retry_timing()
		check("same-ticket casting recovery completes lethal work",true,recovered.ok)
		if not recovered.ok: observations.lethal_recovery = recovered; return
		shell.message = ""
		for i in 60:
			if core.object_spells.souls._lethal.is_empty() and core.casting._flights.is_empty(): break
			var step := tick(50)
			if not step.ok: observations.lethal_recovery = step; break
		check("recovery announces capture once",["trap-success"],endings)
		check("visible capture",true,"Trapped soul." in shell.gameplay_hud.notices.rows())
		check("exact lethal recovery never rerolls capture",assigned_draws,core.randomness.snapshot().sources.magic)
		check("exact lethal recovery never inserts a second soul",1,core.items.utility._stored.size())
		check("captured victim dies through actual CHAR",true,core.actors.terminal_projection(core.snapshot().session,target).dead)
		check("actual death retires its magical marks",false,core.object_spells.souls._marks.has(target))
		check("fulfilled capture releases lethal decisions",{},core.object_spells.souls._lethal)
		check("real death creates a corpse through its ordinary owner",true,core.corpses._deaths.has(target))
		if not result().ok: return
		var death: Dictionary = core.corpses._deaths[target]
		av.refresh()
		check("no treasure before preparation",true,death.ready or not av._subjects.any(func(s): return s.kind == "corpse"))
		# Normal preparation is deferred. A simulated spell tick alone
		# never runs the deferred placement and inventory callbacks.
		for i in 30:
			if death.ready: break
			await frames(1)
		av.refresh()
		observations.after_death = {"ready":death.ready,"empty":death.empty,"reason":death.reason,"subjects":av._subjects.duplicate(true)}
		check("death invalidates observation and both actor categories",true,not core.world.nearby.current(before_death) and not av._subjects.any(func(s): return s.kind == "actor" and s.id == target))
		check("one ready nonempty corpse replaces its victim",true,death.ready and not death.empty and av._subjects.filter(func(s): return s.kind == "corpse" and s.id == death.corpse and s.category == "treasure").size() == 1)
		if not result().ok: return
		for order: Array in [["z","a"],["a","z"]]:
			var probe := RemainsOrder.new(core)
			for id: String in order:
				probe._deaths[id] = death.merged({"actor":id,"corpse":"corpse-"+id},true)
			var subjects := probe.utility_subjects(death.session,death.source.layout_ticket)
			check("corpse projection stable across provider order "+str(order),["corpse-a","corpse-z"],subjects.get("subjects",[]).map(func(s): return s.id))
	check("all delivered soul operations are released",{},core.object_spells._results)
func live_banishment() -> void:
	var scope: String = core.snapshot().session
	var roster: Array = core.enemies.sensory_roster(scope)
	var settings: Dictionary = core.object_spells.model("dispel-undead").value.options
	var eligible := []
	for actor: String in roster:
		var facts: Dictionary = core.enemies.utility_actor(scope,actor)
		if facts.categories.any(func(group): return group in settings.groups): eligible.append(actor)
	check("real mixed population, package groups, loose radius",true,roster.size() == 42 and eligible.size() >= 4 and settings.radius == 8 and settings.scope == "interior")
	if eligible.size() < 4: return
	var bodies: Dictionary = core.enemies.placement._bodies
	var origin: Vector3 = shell.placement.frame_position()
	var chosen: Array = eligible.slice(0,2)
	var old: String = eligible[2]
	var later: String = eligible[3]
	var poses := {}
	for id: String in eligible: poses[id] = bodies[id].node.global_position
	if not await cast_checked("starter-detect-enemy"): return
	bodies[old].node.global_position = origin+Vector3.RIGHT*3
	var av: Node3D = shell.utility_presentation
	av._stamp = -1
	av.refresh()
	check("real passive sample before changing eligibility",true,av._subjects.size() == 1 and av._subjects[0].id == old)
	if av._subjects.size() != 1: return
	var stale: Dictionary = av._binding
	refill()
	var pool := mana()
	check("paid Dispel begins",true,begin_spell("starter-dispel-undead").ok)
	bodies[old].node.global_position = poses[old]
	bodies[chosen[0]].node.global_position = origin+Vector3.UP*6
	bodies[chosen[1]].node.global_position = origin+Vector3.RIGHT*7
	bodies[later].node.global_position = origin+Vector3.LEFT*10
	var started_at := Time.get_ticks_usec()
	var observed := {}
	for i in 10:
		observed = core.world.nearby.banish(core.object_spells,scope,core.player_actor,settings)
	observations.assignment_10_usec = Time.get_ticks_usec()-started_at
	check("ten fresh assignments stable",true,observed.ok and observed.matches[0].map(func(s): return s.id) == chosen)
	check("immediate reads never become passive grants",false,core.world.nearby.current(observed.get("binding",{})))
	core.object_spells.faults.banish_after_roll = true
	var first := tick(200)
	var assigned: Dictionary = core.object_spells._banishing.duplicate(true)
	observations.first_delivery = {"assigned":assigned,"message":shell.message}
	check("fresh commitment includes both newcomers in order, stale subject omitted",true,not first.ok and assigned.get("targets",[]) == chosen and assigned.get("accepted",{}) == {chosen[0]:true})
	if first.ok or assigned.get("targets",[]) != chosen: return
	var paid := mana()
	check("one actual debit",true,paid < pool)
	bodies[later].node.global_position = origin+Vector3.BACK*2
	core.object_spells.faults.banish_after_roll = true
	var second: Dictionary = core.casting.retry_timing()
	check("only the second roll remains",true,not second.ok and core.object_spells._banishing.cursor == 1 and core.object_spells._banishing.accepted == {chosen[1]:true} and core.enemies._banished.has(chosen[0]))
	var draws: Dictionary = core.randomness.snapshot().sources.magic
	var completed: Dictionary = core.casting.retry_timing()
	check("no reroll or widening on retry",true,completed.ok and draws == core.randomness.snapshot().sources.magic and core.enemies._banished.keys() == chosen and mana() == paid)
	check("no duplicate recipient, loot or unfinished work",true,core.enemies._actors.has(old) and core.enemies._actors.has(later) and core.corpses._deaths.is_empty() and core.object_spells._banishing.is_empty() and core.enemies._banishment.is_empty())
	check("stale observation invalid even before passive refresh",false,core.world.nearby.current(stale))
	bodies[later].node.global_position = poses[later]
	av.refresh()
	check("banished targets gone",true,av._subjects.is_empty())
	shell.message = ""
	check("one settled cast",true,tick(100).ok and mana() == paid)

func banish_objects() -> void:
	var target := object_target()
	if target.is_empty(): return
	var source: Dictionary = core.enemies._residents[core.enemies._actors[target]].request.duplicate(true)
	var inventory_before: int = core.items._possessions.size()
	var spell := "starter-dispel-daedra" if stage == "banish-daedra" else "starter-dispel-undead"
	if DisplayServer.get_name() != "headless": shell.enemy_visuals.synchronize(); await frames(3); await shot("banishment-before")
	check("actual self cast completes banishment",true,await cast_checked(spell))
	if DisplayServer.get_name() != "headless":
		shell.enemy_visuals.synchronize(); await frames(3); await shot("banishment-after")
		check("actual rendered actor presentation is retired",false,shell.enemy_visuals.instances.has(target))
	check("eligible actor is absent from NPC",false,core.enemies._actors.has(target))
	check("eligible actor is absent from CHAR",false,core.actors._actors.has(target))
	check("actual source absence is retained",true,core.enemies._banished.has(target))
	check("banishment creates no corpse",false,core.corpses._deaths.has(target))
	check("banishment captures no soul",{},core.items.utility._stored)
	check("banishment does not invent player possessions",true,core.items._possessions.size() <= inventory_before)
	check("finished banishment releases processing",{},core.enemies._banishment)
	check("finished magical target work is released",{},core.object_spells._banishing)
	var repeated: Dictionary = core.enemies.request(core.provider,source)
	check("same layout source cannot respawn its banished actor","banished-source",repeated.kind)
func prepare_source_snapshot() -> bool:
	const Gear = preload("res://tests/effect_gear.gd")
	var ring := await Gear.equip(self)
	if ring.is_empty(): return false
	var book := await Gear.grant(self,"relic-oghma","artifact-oghma",false)
	if book.is_empty(): return false
	var inv: RefCounted = shell.inventory_view
	if not shell.open_inventory().ok: return false
	await frames(3)
	inv.set_mode("use")
	await frames(2)
	var result: Dictionary = inv.activate(inv._capture(core.items._possessions[book],inv.context))
	check("native queue consumes an actual book",true,result.ok and not core.items._possessions.has(book))
	inv.dismiss_feedback()
	inv.close()
	await frames(2)
	if not result.ok or not await cast_checked("starter-fortify-strength"): return false
	var facts := snapshot_sources()
	check("strong spell overlaps held contribution",true,facts.active.size()==2 and facts.winners.size()==1 and facts.claims.size()==1)
	return facts.active.size()==2

func snapshot_sources() -> Dictionary:
	var actor: String = core.player_actor
	var active: Array = effect_rows("fortify-strength")
	var powers := {}
	for r: Dictionary in active:
		if r.origin.kind=="equipment":
			var item: Dictionary = core.items._possessions.get(r.origin.item,{})
			powers[r.origin.item] = [item.get("condition"),item.get("revision"),item.get("state",{}).get("resources")]
	var winners: Array = core.timed_effects.effective_ids(core.timed_effects._states.get(actor,{}))
	active.sort_custom(func(a,b): return a.id<b.id)
	return {"active":active,"winners":active.filter(func(r): return r.id in winners).map(func(r): return r.origin.kind),"equipment":powers,"claims":core.actors._actors[actor].record.progression.pending}

func after_spell() -> Dictionary:
	var until := 0
	for r: Dictionary in effect_rows("fortify-strength"):
		if r.origin.kind=="spell": until = int(r.expires_ms)
	for i in 240:
		var clock: Dictionary = core.calendar.query()
		if int(clock.timestamp)>=until: break
		if not tick(clampi(ceili(float(until-int(clock.timestamp))*1000000.0/float(clock.rate_units)),1,1000)).ok:
			check("advance to the spell deadline",true,false)
			break
	var facts := snapshot_sources()
	check("held grant exposed after spell deadline",true,until>0 and facts.active.size()==1 and facts.winners==["equipment"] and facts.claims.size()==1)
	var made: Array = core.items._possessions.values().filter(func(r): return r.state.summoned)
	check("one imminent temporary deadline",1,made.size())
	if made.size()!=1: return facts
	var item: Dictionary = made.front()
	var key: String = core.items.collections._key(item.id)
	var notices := []
	var expired := func(_session: String, retired: String): notices.append(retired)
	core.items.utility.possession_expired.connect(expired)
	for i in 240:
		var clock: Dictionary = core.calendar.query()
		var delta: int = int(item.state.expiry)-int(clock.timestamp)
		if delta<=0: break
		if not tick(clampi(ceili(delta*1000000.0/float(clock.rate_units)),1,1000)).ok:
			check("advance to item deadline",true,false)
			break
	core.items.utility.possession_expired.disconnect(expired)
	check("exact unit retired once after capture",[key],notices)
	check("deadline leaves no item or outstanding cleanup",true,not core.items._possessions.has(key) and core.items.utility.capture_ready())
	facts["after_item"] = snapshot_sources()
	facts["expired"] = notices
	return facts.duplicate(true)

func current_object_facts() -> Dictionary:
	var items := []; var absent := {}
	for key: String in core.items._possessions:
		var r: Dictionary = core.items._possessions[key]
		if not r.state.summoned and r.kind != "soul-container": continue
		items.append({"id":r.id,"profile":r.profile,"quantity":r.quantity,"revision":r.revision,"custodian":r.custody.owner,"state":r.state})
	items.sort_custom(func(a,b): return str(a.id) < str(b.id))
	for actor: String in core.enemies._banished:
		var r: Dictionary = core.enemies._banished[actor]
		absent[actor] = {"slot":r.request.slot,"layout":r.request.layout_ticket.request.layout,"definition":r.definition}
	return preload("res://scripts/save/bounded_json.gd").normalize({"prepared":core.object_spells.prepared_projection(),"marks":core.object_spells.souls._marks,"souls":core.items.utility._stored,"items":items,"banished":absent,"source_state":snapshot_sources(),"transformation":core.actors.forms.current(),"abilities":core.magic._actors[core.player_actor].order,"pools":core.actors.vital_projection(core.snapshot().session,core.player_actor).current,"practice":core.actors.activity_projection(core.snapshot().session,core.player_actor).practice}.duplicate(true))
func object_native_checks() -> void:
	if not core.automap.ensure().ok: check("current map ready",true,false); return
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	await cast_checked("starter-open"); await cast_checked("starter-lock")
	await cast_checked("starter-create-item"); shell.sync_magic_choices()
	check("native fixture creates through stock picker",true,shell.respond_object_choice(shell.windows.top(),["create-steel-dagger"]).ok)
	check("native creation recovery settles",true,tick(100).ok)
	if not await prepare_source_snapshot(): return
	var target := object_target()
	if target.is_empty(): return
	check("native fixture has an actual current soul claim",true,await projectile_object("starter-soul-trap",target))
	var records := []
	for phase in ["active","banished","captured"]:
		if phase == "banished":
			# Native restore intentionally does not bind the test-only vital setup
			# provider. Use the genuinely restored remaining magicka for this cast.
			check("native fixture banishment starts with restored magicka",true,begin_spell("starter-dispel-undead").ok)
			check("native fixture banishment releases normally",true,tick(200).ok)
			check("native fixture banishment recovery settles",true,tick(100).ok)
			check("banishment removes the marked actor without a soul",true,core.enemies._banished.has(target) and core.items.utility._stored.is_empty())
		elif phase == "captured":
			_native_origin = core.snapshot().session; _pause_native = true
			await load_slot(records[0].identity)
			check("capture course restores the earlier live marked victim",true,core.snapshot().ready and core.snapshot().session != _native_origin and core.object_spells.souls._marks.has(target))
			if not core.snapshot().ready or not core.object_spells.souls._marks.has(target): return
			check("restored soul claim captures through a new real lethal projectile",true,await projectile_object("health-test-kill-bolt",target))
			check("captured native fixture has exactly one stored soul",1,core.items.utility._stored.size())
			for i in 120:
				core.corpses.retry_preparations(core.snapshot().session)
				if core.corpses.projection(core.snapshot().session,target).get("ready",false): break
				await frames(1)
			check("native fixture uses ordinary Identify release",true,begin_spell("starter-identify").ok)
			check("native Identify opens without its deferred payment",true,tick(200).ok)
			shell.sync_magic_choices(); var choice: Dictionary = shell.windows.top()
			if choice.get("data",{}).get("kind") != "identify": check("native Identify stock picker exists",true,false); return
			check("native fixture identifies actual stored contents",true,shell.respond_object_choice(choice,[choice.data.choices[0].id]).ok)
			shell.sync_magic_choices(); shell.respond_object_choice(shell.windows.top(),[],true); tick(100)
			var scope: String = core.snapshot().session
			var actor: String = core.player_actor
			var boundary: Dictionary = core.provider.magic_actor_boundary({"session":scope,"actor":actor})
			check("settled before transformation",true,boundary.ok)
			var admitted: Dictionary = core.actors.forms.change(core.conditions,{"session":scope,"actor":actor,"revision":core.actors._actors[actor].record.revision,"action":"establish","id":"vampire"})
			check("controlled admission on restored actor",true,admitted.ok)
			if not admitted.ok:
				observations.transformation_failure = admitted
				return
			var invalid_form: Dictionary = core.actors._actors[actor].record.duplicate(true)
			invalid_form.transformation.abilities.clear()
			check("malformed grant links rejected",false,core.actors.forms.valid(invalid_form))
			var copies := {actor:{"record":core.actors._actors[actor].record.duplicate(true)}}
			var linked := {"base/character":{"player":actor,"records":copies},"base/item":{"counters":{"item":"0"},"possessions":[]},"base/active-effects":{},"base/time":{"timestamp":str(core.calendar.query().timestamp)}}
			var unissued: Dictionary = core.actors.persistence.save_validate_links(linked)
			check("unissued consumed book cannot support the pending entitlement",true,not unissued.ok and unissued.reason.contains("issued book"))
			linked["base/item"].counters = core.items._allocator.projection()
			copies[actor].record.transformation.next_entry = core.calendar.query().timestamp+86400001
			var too_late: Dictionary = core.actors.persistence.save_validate_links(linked)
			check("an impossible cooldown cannot survive restore",true,not too_late.ok and too_late.reason.contains("cooldown"))
			var stored := {"schema":core.items.utility.persistence.VERSION,"souls":core.items.utility._stored.duplicate(true)}
			check("stored soul has a valid typed unit",true,not stored.souls.is_empty() and core.items.utility.persistence.save_validate(stored).ok)
			if not stored.souls.is_empty():
				stored.souls.values()[0].item.number = int(stored.souls.values()[0].item.number)
				check("a numeric lookalike cannot replace the soul container ID",false,core.items.utility.persistence.save_validate(stored).ok)
		var before := current_object_facts()
		var p := {"schema":"magic-objects-native-v2","serial":core.object_spells._serial,"prepared":core.object_spells._prepared.duplicate(true),"soul_serial":core.object_spells.souls._serial,"marks":core.object_spells.souls._marks.duplicate(true)}
		check("current object state validates before capture",true,core.object_spells.persistence.save_validate(p).ok)
		var invalid := p.duplicate(true); invalid.prepared.open.spell_signature = "changed"
		check("changed prepared spell fingerprint rejects",false,core.object_spells.persistence.save_validate(invalid).ok)
		if not p.marks.is_empty():
			invalid = p.duplicate(true); invalid.marks.values()[0].values()[0].spell_signature = "changed"
			check("changed soul source fingerprint rejects",false,core.object_spells.persistence.save_validate(invalid).ok)
		check("rejected native input preserves outgoing owner state",before,current_object_facts())
		var slot: Dictionary = await save_named("Object utility "+phase)
		check("actual native object snapshot commits "+phase,true,not slot.is_empty())
		if slot.is_empty(): observations.native_capture_failure = {"message":shell.message,"intent":core.last_intent}; return
		var facts := current_object_facts()
		records.append({"identity":slot,"facts":facts})
		if shell.save_picker.active(): shell.save_picker.back()
		if shell.windows.top().get("window") == "pause": shell.windows.close(shell.windows.top().id)
		if phase=="captured":
			await frames(3)
			records.back()["next"] = after_spell()
		_native_origin = core.snapshot().session; _pause_native = true
		var count: int = outcomes.size()
		await load_slot(slot)
		check("actual native object reconstruction ready "+phase,true,core.snapshot().ready)
		check("native load actually replaces the outgoing session "+phase,true,core.snapshot().session != _native_origin)
		if not core.snapshot().ready or core.snapshot().session == _native_origin: observations.native_restore_failure = {"state":core.snapshot(),"message":shell.message,"intent":core.last_intent,"receipt":core._receipts.get(core.last_intent.get("id",""),{})}; return
		check("native preserves exact current object facts "+phase,facts,current_object_facts())
		check("native emits no effect application "+phase,count,outcomes.size())
		check("native reconstruction draws no RNG "+phase,true,core.randomness.snapshot().sources.values().all(func(r): return int(r.logical_count) == 0))
		check("native emits no object processing records "+phase,true,core.object_spells.capture_ready() and core.items.utility.capture_ready())
	write(sandbox.path_join("objects-native-expected.json"),JSON.stringify(records))
func object_cold_reader() -> void:
	var decoded: Dictionary = preload("res://scripts/save/bounded_json.gd").new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("objects-native-expected.json")))
	check("separate process decodes recorded object expectations",true,decoded.ok)
	if not decoded.ok: return
	for record: Dictionary in decoded.value:
		_native_origin = core.snapshot().session; _pause_native = true
		await load_slot(record.identity)
		check("separate process reconstructs object snapshot",true,core.snapshot().ready)
		check("separate process actually loads a new session",true,core.snapshot().session != _native_origin)
		if not core.snapshot().ready or core.snapshot().session == _native_origin: observations.cold_failure = {"state":core.snapshot(),"message":shell.message,"intent":core.last_intent,"receipt":core._receipts.get(core.last_intent.get("id",""),{})}; return
		check("separate process preserves exact captured object state",record.facts,current_object_facts())
		check("separate process has no replayed application",[],outcomes)
		check("separate process reconstruction draws no RNG",true,core.randomness.snapshot().sources.values().all(func(r): return int(r.logical_count) == 0))
	check("cold reconstruction preserves transformation membership","vampire",core.factions.membership.context().get("set"))
	check("cold reconstruction preserves exactly one captured soul",1,core.items.utility._stored.size())
	var gem: Dictionary = core.items._possessions.values().filter(func(r): return r.kind == "soul-container")[0]
	check("cold reconstruction preserves durable soul knowledge",true,gem.state.knowledge.identity and gem.state.knowledge.soul)
	check("stock inventory Info discloses the known captured soul",true,core.items.utility.disclosure(gem).info.contains("Contains:"))
	await frames(3)
	check("same next expiration in fresh process",decoded.value.back().next,after_spell())
func mod_object_checks() -> void:
	refill(); core.health_effects.faults.after_utility_intake = true
	check("ordinary object cast begins before controlled lost acknowledgement",true,begin_spell("objects-open").ok)
	check("lost object response enters exact release recovery",false,tick(200).ok)
	var pending: Dictionary = core.object_spells._results.duplicate(true)
	check("actual prepared result remains for its consumer",1,pending.size())
	check("wrong owner cannot release an object result",false,core.object_spells.release(core.provider,pending.keys()[0]).ok)
	check("a premature MAGIC result release rejects",false,core.object_spells.release(core.health_effects,pending.keys()[0]).ok)
	check("rejected releases retain the exact assigned result",pending,core.object_spells._results)
	check("actual object delivery retry completes",true,core.casting.retry_timing().ok)
	shell.message = ""; tick(100)
	check("fulfilled object result releases",{},core.object_spells._results)
	check("package alias uses loose-overridden prepared charges",3,core.object_spells._prepared.get("open",{}).get("charges",0))
	refill(); var unqualified_mana: int = mana(); var unqualified_rng: Dictionary = core.randomness.snapshot()
	check("body-incompatible creation rejects before release",false,begin_spell("objects-other-body").ok)
	check("unsupported creation body pays no magicka",unqualified_mana,mana())
	check("unsupported creation body assigns no roll",unqualified_rng,core.randomness.snapshot())
	await cast_checked("objects-weave-arrows"); shell.sync_magic_choices(); shell.render(); await frames(2)
	var top: Dictionary = shell.windows.top()
	if top.get("data",{}).get("kind") != "create-item": check("mod creation picker actually opened",true,false); observations.mod_picker = core.object_spells.choice_projection(); return
	check("stock picker uses reordered stable DATA choice IDs",["create-steel-dagger","woven-arrows"],top.data.choices.map(func(r): return r.id))
	var buttons: Array[Node] = host.panel.find_children("*","Button",true,false).filter(func(b): return b.get_meta("choice_id","") == "woven-arrows")
	check("actual stock button carries the added identity",1,buttons.size())
	if buttons.is_empty(): return
	var now: int = core.calendar.query().timestamp
	buttons[0].get_parent().get_parent().ensure_control_visible(buttons[0]); buttons[0].grab_focus()
	if DisplayServer.get_name() != "headless": await frames(2); await shot("mod-created-choice")
	buttons[0].pressed.emit()
	var made: Array = core.items._possessions.values().filter(func(r): return r.state.provenance.get("created-choice") == "woven-arrows")
	check("real button creates the selected added item once",1,made.size())
	if made.is_empty(): return
	check("added quantity reaches ITEM",17,made[0].quantity)
	check("loose lifetime override reaches actual expiry",now+7500,int(made[0].state.expiry))
	var combined: Dictionary = made[0].duplicate(true); combined.quantity = 34
	check("temporary ammo validator supports legally merged unit counts",true,core.items.utility.temporary_valid(combined).ok)
	combined.material = "steel"
	check("temporary item validator rejects a substituted material",false,core.items.utility.temporary_valid(combined).ok)
	var item_payload := {"base/item-utility":{"schema":"item-utility-native-v1","souls":{}},"base/item":{"possessions":[made[0].duplicate(true)]},"base/time":{"timestamp":str(now)}}
	check("current created ITEM deadline validates with native TIME",true,core.items.utility.persistence.save_validate_links(item_payload).ok)
	item_payload["base/item"].possessions[0].state.expiry = now
	check("native preflight rejects an already expired temporary item",false,core.items.utility.persistence.save_validate_links(item_payload).ok)
	var collection: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/items/object_collections.json")).entries[0].value
	collection.eligible = true; collection.cap = 100
	check("unsupported generic soul-container stacking rejects",true,not preload("res://scripts/data/item_collections.gd").new().validate_record("soul-container",collection).is_empty())
	check("post-choice mod cast recovers",true,tick(100).ok)
	await mod_identify_checks()
	var target := object_target()
	if target.is_empty(): return
	var scope: String = core.snapshot().session
	var selected: Dictionary = selection(core.player_actor,"starter-soul-trap")
	var draws: Dictionary = core.randomness.snapshot()
	check("pure Soul Trap utility admits a useful unmarked target",true,core.health_effects.ai_useful(scope,core.player_actor,target,selected.settings,{"purpose":"harm"},selected).useful)
	check("pure utility refuses the player as a soul recipient",false,core.health_effects.ai_useful(scope,core.player_actor,core.player_actor,selected.settings,{"purpose":"harm"},selected).useful)
	check("utility queries consume no capture RNG",draws,core.randomness.snapshot())
	core.magic.release_npc(core.provider,scope,target)
	check("coordinator grants the actual competing caster",true,core.magic.initialize_npc(core.provider,scope,target,[{"spell":"objects-npc-soul","source":"objects-claim-order-fixture","protected":false},{"spell":"objects-npc-soul-full","source":"objects-caster-container-fixture","protected":false}]).ok)
	var context: Dictionary = core.casting.world.context()
	check("competing NPC has an actual carried inventory",true,core.enemies.utility_inventory(scope,target).available)
	check("NPC prepares a positive claim through the authored self adapter",true,npc_selection(target,"objects-npc-soul-full",{"origin":context.poses[target].eye,"direction":Vector3.FORWARD}).ok)
	check("positive NPC claim starts through real casting",true,attempt_cast(target).ok)
	check("positive NPC claim releases and recovers",true,tick(300).ok)
	check("player adds a later independent real claim",true,await projectile_object("starter-soul-trap",target))
	var full_claim: Dictionary = core.object_spells.souls._marks[target].values().filter(func(r): return r.caster == target)[0]
	check("first positive NPC claim reaches a genuine lethal attempt",true,await projectile_object("health-test-kill-bolt",target))
	check("successful first claim with no NPC container stops at one health",1,core.actors.vital_projection(scope,target).current.health)
	check("NPC claim never falls back to the carried player container",{},core.items.utility._stored)
	check("first successful no-container claim retains later live claims",2,core.object_spells.souls._marks[target].size())
	check("fulfilled no-container evaluation releases its processing",{},core.object_spells.souls._lethal)
	check("explicit source removal retires the first positive NPC claim",true,core.health_effects.counter.remove(scope,target,"objects-remove-full-claim",[full_claim.id]).ok)
	context = core.casting.world.context()
	check("NPC self-mark uses the explicitly authored supported targeting adapter",true,npc_selection(target,"objects-npc-soul",{"origin":context.poses[target].eye,"direction":Vector3.FORWARD}).ok)
	check("competing caster starts through real casting",true,attempt_cast(target).ok)
	check("competing claim releases and recovers",true,tick(300).ok)
	check("modded body mapping receives real Soul Trap",true,await projectile_object("starter-soul-trap",target))
	var marks: Array = core.object_spells.souls._marks[target].values()
	check("independent casters retain two ordered claims",2,marks.size())
	check("mapped player mark uses the alternate soul identity",true,marks.any(func(r): return r.caster == core.player_actor and r.soul == "mod-rat-soul"))
	check("same-source long mark is not useful to cast again",false,core.health_effects.ai_useful(scope,core.player_actor,target,selected.settings,{"purpose":"harm"},selected).useful)
	var player_mark: Dictionary = marks.filter(func(r): return r.caster == core.player_actor)[0]
	var other: Dictionary = marks.filter(func(r): return r.caster == target)[0].duplicate(true)
	var removed: Dictionary = core.health_effects.counter.remove(scope,target,"object-review-remove",[player_mark.id])
	check("coordinator removes one actual dispellable soul contribution",[player_mark.id],removed.get("removed",[]))
	check("source removal preserves the other caster's exact claim",other,core.object_spells.souls._marks[target].values()[0])
	check("source removal releases processing",true,core.health_effects.counter.capture_ready())
	check("removed player claim can be genuinely reapplied",true,await projectile_object("starter-soul-trap",target))
	marks = core.object_spells.souls._marks[target].values()
	var object_payload := {"schema":"magic-objects-native-v2","serial":core.object_spells._serial,"prepared":core.object_spells._prepared.duplicate(true),"soul_serial":core.object_spells.souls._serial,"marks":core.object_spells.souls._marks.duplicate(true)}
	check("different model mark limits survive native validation",true,core.object_spells.persistence.save_validate(object_payload).ok)
	var invalid: Dictionary = object_payload.duplicate(true); invalid.marks[target].values()[0].soul_signature = "changed"
	check("native rejects changed required soul properties",false,core.object_spells.persistence.save_validate(invalid).ok)
	invalid = object_payload.duplicate(true); invalid.marks[target].values()[0].chance = 1
	check("native rejects bounded but unauthored capture chance",false,core.object_spells.persistence.save_validate(invalid).ok)
	invalid = object_payload.duplicate(true); invalid.marks[target].values()[0].source = "0".repeat(64)
	check("native rejects a mismatched stable claim source",false,core.object_spells.persistence.save_validate(invalid).ok)
	invalid = object_payload.duplicate(true); invalid.prepared.open.spell = "starter-lesser-healing"; invalid.prepared.open.spell_signature = core.magic.definition("starter-lesser-healing").fingerprint
	check("native rejects a compatible spell that lacks the prepared effect",false,core.object_spells.persistence.save_validate(invalid).ok)
	var chars := {core.player_actor:{"record":core.actors._actors[core.player_actor].record.duplicate(true)},target:{"record":core.actors._actors[target].record.duplicate(true)}}
	var links := {"base/object-spells":object_payload,"base/character":{"player":core.player_actor,"records":chars},"base/npc":{"actors":core.enemies._actors.duplicate(true),"records":core.enemies._residents.duplicate(true)},"base/time":{"timestamp":str(core.calendar.query().timestamp)}}
	check("actual current soul/CHAR/NPC/TIME links validate",true,core.object_spells.persistence.save_validate_links(links).ok)
	links["base/time"].timestamp = str(marks[0].expiry)
	check("native preflight rejects expired active soul claims",false,core.object_spells.persistence.save_validate_links(links).ok)
	core.object_spells.faults.soul_after_insert = true
	check("real lethal damage reaches competing capture arbitration",true,await projectile_object("health-test-kill-bolt",target,true))
	check("one mod-defined soul is actually stored",1,core.items.utility._stored.size())
	if core.items.utility._stored.is_empty(): return
	var lethal: Dictionary = core.object_spells.souls._lethal.values()[0]
	check("failed first claim advances to the next caster",1,lethal.cursor)
	check("finished first claim releases its assigned facts",{},lethal.claims[0])
	check("wrong owner cannot release unfinished lethal work",false,core.object_spells.souls.release_lethal(core.provider,lethal.request).ok)
	check("CHAR cannot release an unfinished capture evaluation",false,core.object_spells.souls.release_lethal(core.actors.lethal,lethal.request).ok)
	check("rejected early release preserves committed capture work",1,core.object_spells.souls._lethal.size())
	draws = core.randomness.snapshot().sources.magic
	check("competing capture recovers through the exact casting ticket",true,core.casting.retry_timing().ok)
	check("competing capture recovery assigns no new roll",draws,core.randomness.snapshot().sources.magic)
	shell.message = ""; tick(100)
	check("stored soul properties come from the added definition",444,int(core.items.utility._stored.values()[0].value.strength))
	check("completed competing lethal decisions are released",{},core.object_spells.souls._lethal)
func mod_identify_checks() -> void:
	refill(); var before: int = mana()
	var quote: Dictionary = core.casting.selection_quote(selection(core.player_actor,"objects-mixed-identify"))
	check("mixed Identify quote has two nonempty cost buckets",true,quote.ok and int(quote.release_cost) > 0 and int(quote.deferred_cost) > 0 and int(quote.cost) == int(quote.release_cost)+int(quote.deferred_cost))
	check("mixed mod Identify opens through ordinary casting",true,begin_spell("objects-mixed-identify").ok)
	check("mod Identify defers its debit",true,tick(200).ok)
	shell.sync_magic_choices(); var top: Dictionary = shell.windows.top()
	check("mixed release pays only the ordinary Open bucket",before-int(quote.release_cost),mana())
	before = mana()
	var practice: Dictionary = core.actors.activity_projection(core.snapshot().session,core.player_actor).practice.duplicate(true)
	check("unidentified item labels preserve identity knowledge","Unidentified gem",top.data.choices[0].label)
	var id: String = top.data.choices[0].id
	shell.render(); await frames(2)
	var boxes: Array[Node] = host.panel.find_children("*","CheckBox",true,false).filter(func(b): return b.get_meta("item_id","") == id)
	check("actual Identify checkbox has the stable ITEM identity",1,boxes.size())
	if boxes.is_empty(): return
	boxes[0].button_pressed = true; shell.render(); await frames(2)
	boxes = host.panel.find_children("*","CheckBox",true,false).filter(func(b): return b.get_meta("item_id","") == id)
	check("Identify selection survives a stock repaint",true,boxes.size() == 1 and boxes[0].button_pressed)
	var draws: Dictionary = core.randomness.snapshot().sources.magic
	check("empty Identify batch rejects",false,shell.respond_object_choice(top,[]).ok)
	check("empty batch has no payment",before,mana())
	check("empty batch has no roll",draws,core.randomness.snapshot().sources.magic)
	check("real CHAR establishes insufficient batch funds",true,set_pool(core.player_actor,"magicka",0).ok)
	check("unaffordable nonempty batch rejects",false,shell.respond_object_choice(top,[id]).ok)
	check("unaffordable batch leaves magicka at zero",0,mana())
	check("unaffordable batch has no roll",draws,core.randomness.snapshot().sources.magic)
	refill(); before = mana()
	core.object_spells.faults.identify_after_item = true
	shell.render(); select_control("Identify selected")
	check("lost response leaves one assigned paid Identify batch",true,not core.object_spells._choice.batch.is_empty())
	var paid: int = mana(); draws = core.randomness.snapshot().sources.magic
	check("one actual batch charge committed",true,paid < before)
	check("completed item decisions release before response recovery",{},core.object_spells._choice.batch.decisions)
	var result: Dictionary = shell.respond_object_choice(top,[id])
	check("exact paid batch recovery completes",true,result.ok)
	check("recovery never debits again",paid,mana())
	check("recovery never rolls again",draws,core.randomness.snapshot().sources.magic)
	practice.thaumaturgy += 1
	check("first paid batch earns only its Identify practice",practice,core.actors.activity_projection(core.snapshot().session,core.player_actor).practice)
	check("stale batch callback cannot repeat",false,shell.respond_object_choice(top,[id]).ok)
	shell.sync_magic_choices(); shell.respond_object_choice(shell.windows.top(),[],true); tick(100)
	var gem: Dictionary = core.items._possessions.values().filter(func(r): return r.kind == "soul-container")[0]
	check("resolved mod label reaches stock ITEM disclosure","Runed vessel",core.items.utility.disclosure(gem).name)

func control_checks() -> void:
	var book: Control = shell.spellbook_view
	book.open()
	await frames(2)
	check("selector enters",true,book.active())
	if not book.active(): return
	var rows: Array = book.model.entries
	check("controlled learned rows",38 if stage == "control" else 38+case_spells.size(),rows.size())
	observations.samples = []
	observations.hz = Engine.physics_ticks_per_second
	for sample in 6:
		var started_at := Time.get_ticks_usec()
		var matches := 0
		for row: Dictionary in rows:
			var captured: Dictionary = core.magic.capture(book.scope,book.model.actor,row.id)
			var q: Dictionary = core.magic.current_quote(captured.intent)
			if q.ok and q.cost == book._quotes[row.id].cost: matches += 1
		var quoted := Time.get_ticks_usec()
		book.rebuild_rows()
		observations.samples.append([matches,quoted-started_at,Time.get_ticks_usec()-quoted])
		check("same live quotes",rows.size(),matches)
	book.close()
	await frames(2)
	var target := object_target()
	if target.is_empty(): check("target present",true,false); return
	var before := mana()
	var q: Dictionary = core.casting.selection_quote(selection(core.player_actor,"starter-silence"))
	observations.control = [before,q.cost]
	check("adequate fixture magicka",50,before)
	if before < int(q.cost): return
	core.casting.world.sweep_probe = {"enabled":true}
	var start := Time.get_ticks_usec()
	check("Silencing Dart completes",true,await projectile_object("starter-silence",target))
	observations.control.append_array([before-mana(),Time.get_ticks_usec()-start,resolutions,core.casting.world.sweep_probe])
	check("Silencing Dart pays live quote",int(q.cost),before-mana())
	check("ordinary projectile reaches actor",true,resolutions.any(func(r): return r.target == target))

func followup_content(root: String, package: Dictionary, patches: Array) -> void:
	var extra := []
	var grants: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("scenario.json")))
	var catalog: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/object_spells.json")).entries
	if stage == "conflict":
		var recall: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/movement_spells.json")).entries.filter(func(r): return r.id == "starter-recall")[0].value
		var identify: Dictionary = catalog.filter(func(r): return r.id == "starter-identify")[0].value.effects[0]
		patches.append({"id":"starter-recall","value":{"effects":recall.effects+[identify]}})
		var labels := []
		for patch: Dictionary in patches:
			if patch.id == "starter-lock": patch.value.effects.append_array(patch.value.effects.duplicate(true))
			if patch.id == "starter-open": patch.value.effects[0].effect = "missing-door-effect"
			if patch.id in ["starter-recall","starter-open","starter-lock"]: labels.append({"id":patch.id,"value":{"name":"Later name only"}})
		write(host.controller.mods.root.path_join("Overrides/labels.json"),JSON.stringify({"domain":Magic.DOMAIN,"path":"catalog","operation":"patch","entries":labels}))
		return
	for patch: Dictionary in patches:
		if stage == "touch" and patch.id in ["starter-open","starter-lock"]:
			extra.append(authored("touch-"+patch.id,"touch","magic",patch.value.effects))
		if stage == "billing" and patch.id == "starter-identify":
			patch.value.effects[0].settings.chance.base = 0
			extra.append(authored("mixed-batch","self","magic",[component("health-test-flat",1)]+patch.value.effects))
			var same: Dictionary = component("health-test-chance",1)
			same.settings["chance"] = {"base":100,"plus":0,"per_level":1}
			extra.append(authored("same-school","self","magic",[same]+patch.value.effects))
			for file in ["models","costs"]:
				var records: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(host.controller.mods.root.path_join("Mods/Health/"+file+".json")))
				var model: Dictionary = records.entries.filter(func(e): return e.id == "health-test-chance")[0]
				model.value.value.school = "thaumaturgy"
				write(host.controller.mods.root.path_join("Overrides/same-"+file+".json"),JSON.stringify({"domain":records.domain,"path":"profiles","operation":"patch","entries":[{"id":model.id,"value":{"value":model.value.value}}]}))
	if not extra.is_empty():
		package.content.append("fixed.json")
		write(root.path_join("fixed.json"),JSON.stringify({"domain":Magic.DOMAIN,"path":"catalog","operation":"add","entries":extra}))
		for spell: Dictionary in extra: grants.entries[0].value.magic.grants.append({"spell":spell.id,"source":"fixed-fixture","protected":false})
		write(root.path_join("scenario.json"),JSON.stringify(grants))
	if stage == "authoring":
		var guarded := {"placement-00001/record-00284":{"model":55005,"raw_lock":16,"lock":2,"magic_protected":true}}
		write(host.controller.mods.root.path_join("Overrides/guarded.json"),JSON.stringify({"domain":"loc.mechanisms","path":"layouts","operation":"patch","entries":[{"id":"privateers-hold","value":{"overrides":guarded}}]}))
		write(host.controller.mods.root.path_join("Overrides/words.csv"),csv([row("effects.mod-open.prepared","en","Three tries. Use a door.","add","en","",false,false,false,"spellbook"),row("effects.mod-open.prepared","fr","Trois essais.","add","en","",false,false,false,"spellbook"),row("door.protected","en","WARD holds.","replace","en","",false,false,false,"spellbook")]))
	if stage == "touch":
		var stock: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/casting.json")).entries[0].value.value
		write(host.controller.mods.root.path_join("Overrides/touch.json"),JSON.stringify({"domain":"magic.casting","path":"profiles","operation":"patch","entries":[{"id":"default","value":{"value":stock}}]}))
	if stage == "contacts":
		var flight_policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(host.controller.mods.root.path_join("Mods/Health/policy.json"))).entries[0].value.value
		flight_policy.flight.speed = 2
		flight_policy.flight.lifetime_ms = 1000
		write(host.controller.mods.root.path_join("Overrides/slow.json"),JSON.stringify({"domain":"magic.casting","path":"profiles","operation":"patch","entries":[{"id":"default","value":{"value":flight_policy}}]}))
	if stage == "direct":
		var policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(host.controller.mods.root.path_join("Mods/Health/policy.json"))).entries[0].value.value
		policy.flight.touch_reach = 3
		policy.practice = {"mode":"actual-debit","numerator":1,"denominator":2}
		var prices := []
		for id in ["open","lock"]:
			var price: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/object_costs.json")).entries.filter(func(r): return r.id == id)[0].value.value
			price.components.chance = {"offset":24,"a":0,"b":0}
			prices.append({"id":id,"value":{"value":price}})
		write(host.controller.mods.root.path_join("Overrides/billing.json"),JSON.stringify({"domain":"magic.casting","path":"profiles","operation":"patch","entries":prices+[{"id":"default","value":{"value":policy}}]}))
		var art: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/presentation.json")).entries.filter(func(r): return r.id == "magic")[0].value.flight
		art.height_metres = 0.88
		write(host.controller.mods.root.path_join("Overrides/art.json"),JSON.stringify({"domain":"av.spells","path":"profiles","operation":"patch","entries":[{"id":"magic","value":{"flight":art}}]}))
		write(host.controller.mods.root.path_join("Overrides/words.csv"),csv([row("door.lock.locked","en","Sealed by MAGIC.","replace","en","",false,false,false,"spellbook")]))
		write(host.controller.mods.root.path_join("Overrides/rename.json"),JSON.stringify({"domain":Magic.DOMAIN,"path":"catalog","operation":"patch","entries":[{"id":"lock","value":{"label":"Seal the portal"}}]}))

func training(school: String) -> int:
	return core.actors._actors[core.player_actor].record.progression.practice[school]

func door_state(key: String) -> Array:
	return [mana(),training("mysticism"),core.randomness.snapshot().sources.magic.logical_count,shell.dungeon_assembly.mechanism_owner().projection(key).lock,training("lockpicking")]

func settle_motion(key: String) -> void:
	var loc: Node = shell.dungeon_assembly.mechanism_owner()
	core.gates.release(hold,"casting-test"); hold = 0
	for i in 180:
		if not loc.projection(key).moving: break
		await host.get_tree().physics_frame
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
	check("LOC motion settled",false,loc.projection(key).moving)

func recover_timing() -> void:
	core.gates.release(hold,"casting-test"); hold = 0
	shell.retry_magic_timing()
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
	check("original delivery clears recovery",true,core.casting._step.is_empty() and core.casting._work.is_empty())

func touch_checks() -> void:
	var found := await visible_door()
	if found.is_empty(): check("touch landing setup",true,false); return
	var key: String = found.target.key
	var loc: Node = shell.dungeon_assembly.mechanism_owner()
	var s: Dictionary = loc._states[key]
	var actor: String = core.player_actor
	var scope: String = core.snapshot().session
	check("touch natural target",[16,2],[s.trigger,s.lock])
	var p: Dictionary = core.actors._actors[actor].record.progression
	p.actual_level = 2; p.earned_target = 2
	var before := door_state(key)
	var refused := begin_spell("touch-starter-lock")
	check("already locked touch is free and retained",["door_refused",true,before],[refused.kind,core.casting.readied(actor),door_state(key)])
	var started_cast := begin_spell("touch-starter-open")
	check("touch Open starts",true,started_cast.ok)
	if not started_cast.ok: observations.touch = started_cast; return
	var eye: Vector3 = shell.view.combat_aim(scope).origin
	aim_object(eye+Vector3.FORWARD)
	check("touch must requalify after windup",true,tick(200).ok)
	check("lost contact, no last spell",[before,true,{}],[door_state(key),core.casting.readied(actor),core.casting._last])
	aim_object(s.node.global_transform*s.centre)
	s.magic_protected = true
	refused = attempt_cast(actor)
	check("explicit protection before roll",["protected",before],[refused.get("reason"),door_state(key)])
	s.magic_protected = false
	check("fresh input retains selection",true,attempt_cast(actor).ok)
	check("touch recovery settles",true,tick(300).ok)
	check("paid touch unlock",[before[0]-5,before[1]+1,before[2]+1,0,before[4]],door_state(key))
	await settle_motion(key)
	if not s.open: check("open targetable leaf",true,false); return
	aim_object(s.node.global_transform*s.centre)
	await frames(2)
	var lock := begin_spell("touch-starter-lock")
	check("touch Lock acquires nonblocking leaf",true,lock.ok)
	if not lock.ok: observations.touch_lock = lock; return
	check("touch Lock releases",true,tick(300).ok)
	check("paid touch Lock",[before[0]-10,before[1]+2,before[2]+2,2,before[4]],door_state(key))
	check("Lock requests closing",true,not s.motion.is_empty())
	await settle_motion(key)
	check("closed and secured",[false,2],[s.open,s.lock])

func starter_checks() -> void:
	var target := object_target()
	if target.is_empty(): check("starter setup",true,false); return
	var before := mana()
	var price: Dictionary = core.casting.selection_quote(selection(core.player_actor,"starter-silence"))
	var enemy: Dictionary = core.casting.quote_power(core.magic.definition("enemy-silence").spell,{"illusion":10})
	check("full pool, training and enemy quotes",[25,18,37],[before,price.cost,enemy.cost])
	check("fresh paid Dart starts",true,begin_spell("starter-silence").ok)
	for i in 40:
		if not tick(50).ok: check("dart step",true,false); return
		if core.casting._flights.is_empty() and not core.casting.casting(core.player_actor): break
	check("real hit",[7,true],[mana(),resolutions.any(func(r): return r.target == target)])
	check("low funds refuse", "insufficient_magicka",begin_spell("starter-silence").get("kind"))
	check("refusal free",7,mana())
	var prior := training("mysticism")
	var draws: int = core.randomness.snapshot().sources.magic.logical_count
	var hp: int = core.actors.vital_projection(core.snapshot().session,target).current.health
	if not launch_door("lock"): return
	check("actor intercepts",true,tick(700).ok)
	check("actor blocks without collateral",[7,prior,draws,hp],[mana(),training("mysticism"),core.randomness.snapshot().sources.magic.logical_count,core.actors.vital_projection(core.snapshot().session,target).current.health])

func launch_door(action: String) -> bool:
	var started_cast := begin_spell("starter-"+action)
	check("aimed "+action,true,started_cast.ok)
	if not started_cast.ok: observations.launch_failure = started_cast; return false
	var released := tick(200)
	check("released real flight",true,released.ok and core.casting._flights.has(started_cast.cast))
	return released.ok and core.casting._flights.has(started_cast.cast)

# A centre ray can graze a jamb with the much wider stock missile.
# Find a clear firing angle during setup only. Launch always uses the live view.
func line_to_leaf(s: Dictionary) -> bool:
	var world: RefCounted = core.casting.world
	var ctx: Dictionary = world.context()
	var eye: Vector3 = shell.view.combat_aim(core.snapshot().session).origin
	for offset: Vector3 in [Vector3.ZERO,Vector3.LEFT*0.4,Vector3.RIGHT*0.4,Vector3.FORWARD*0.4,Vector3.BACK*0.4,Vector3.LEFT*0.8,Vector3.RIGHT*0.8,Vector3.FORWARD*0.8,Vector3.BACK*0.8]:
		var spot: Vector3 = s.node.global_transform*s.centre+offset
		var hit: Dictionary = world.sweep(ctx,core.player_actor,eye,eye+eye.direction_to(spot)*10,0.45,false,true)
		if hit.get("door",{}).get("id") != s.id: continue
		aim_object(spot)
		observations["offset-"+str(s.open)] = str(offset)
		return true
	check("unobstructed projectile setup "+str(s.open),true,false)
	return false

func direct_checks() -> void:
	var loc: Node = shell.dungeon_assembly.mechanism_owner()
	var key := "placement-00005/record-00001"
	var s: Dictionary = loc._states.get(key,{})
	if s.is_empty() or not s.ordinary or s.lock != 0: check("upper hall doorway setup",true,false); return
	var eye: Vector3 = shell.view.combat_aim(core.snapshot().session).origin
	observations.range_metres = eye.distance_to(s.node.global_transform*s.centre)
	observations.key = key
	if not line_to_leaf(s): return
	if stage == "flight":
		await save_doors(key)
		return
	var scope: String = core.snapshot().session
	core.casting.world.sweep_probe = {"enabled":true}
	var before := door_state(key)
	if not launch_door("lock"): return
	check("authored multiplier and no early practice",[before[0]-9,before[1],before[2],0,before[4]],door_state(key))
	var reach: float = core.interactions.policy().record.value.reach.door
	check("beyond touch and ordinary interaction range",true,reach == 3.2 and observations.range_metres > reach and core.interactions.target().get("target",{}).get("distance",0) > reach)
	check("first 2m travel",true,tick(80).ok)
	for frame in 3: await host.get_tree().process_frame
	var av: Node = shell.spell_presentation
	check("visible Magic missile",1,av.flights.size())
	if av.flights.is_empty(): return
	check("winning presentation",0.88,av.flights.values()[0].profile.height_metres)
	if DisplayServer.get_name() != "headless": await shot("magic-flight")
	if not tick(80).ok or core.casting.visible_flights().size() != 1: check("travel beyond touch",true,false); return
	var position: Array = core.casting.visible_flights().values()[0].position
	var travelled: float = eye.distance_to(Vector3(position[0],position[1],position[2]))
	observations.travelled_metres = travelled
	check("4m still in flight before impact",true,is_equal_approx(travelled,4.0) and training("mysticism") == before[1] and s.lock == 0)
	if DisplayServer.get_name() != "headless": await shot("magic-flight-far")
	aim_object(shell.view.combat_aim(scope).origin+Vector3.FORWARD)
	core.object_spells.faults.door_after_operation = true
	core.object_spells.faults.door_after_practice = true
	check("lost LOC result holds impact",false,tick(800).ok)
	var revision: int = s.revision
	check("exact LOC state frozen",[1,before[2]+1],[s.lock,door_state(key)[2]])
	if s.lock != 1: observations.failed = [door_state(key),core.casting.world.sweep_probe,shell.gameplay_hud.notices.announcement]; return
	check("lost training acknowledgement holds",false,core.casting.retry_timing().ok)
	recover_timing()
	check("retained lock, one actual-debit award, no repeat",[revision,[before[0]-9,before[1]+4,before[2]+1,1,before[4]]],[s.revision,door_state(key)])
	check("loose success wording","Sealed by MAGIC.",shell.gameplay_hud.notices.announcement.get("text"))
	if DisplayServer.get_name() != "headless":
		await shot("sealed")
		var view: Control = shell.spellbook_view
		view.open()
		if not view.active(): check("direct selector",true,false); return
		view.highlight(selection(core.player_actor,"starter-lock").entry)
		check("direct mod caption and prose",true,view._effect_buttons[0].tooltip_text == "Seal the portal")
		view.inspect_effect(0); await frames(3); await shot("direct-description")
		view.dismiss(); view.close()
	if not line_to_leaf(s): return
	before = door_state(key)
	if not launch_door("lock"): return
	check("intervening CHAR refill",true,set_pool(core.player_actor,"magicka",24).ok)
	core.object_spells.faults.door_after_refund = true
	check("lost refund acknowledgement",false,tick(800).ok)
	recover_timing()
	check("no overfill or practice",[25,before[1],before[2],1,before[4]],door_state(key))
	check("wrong state feedback","Door is already locked.",shell.gameplay_hud.notices.announcement.get("text"))
	if not launch_door("open"): return
	check("Open resolves",true,tick(800).ok)
	check("direct Open applies",[16,before[1]+4,before[2]+1,0,before[4]],door_state(key))
	await settle_motion(key)
	if not s.open: check("open leaf available",true,false); return
	await frames(2)
	if not line_to_leaf(s): return
	if not launch_door("lock"): return
	check("open leaf resolves",true,tick(800).ok)
	check("ranged Lock secures open leaf",[1,true],[s.lock,not s.motion.is_empty()])
	observations.sweeps = core.casting.world.sweep_probe
	check("receiver releases all paid work",true,core.casting._flights.is_empty() and core.health_effects._pending.is_empty())

func save_doors(key: String) -> void:
	if not core.automap.ensure().ok: check("map ready",true,false); return
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	var records := []
	for action in ["open","lock"]:
		var before := door_state(key)
		if not launch_door(action): return
		if not tick(100).ok or core.casting._flights.size() != 1: check("flight after recovery",true,false); return
		var next: Dictionary = core.casting.ready(core.magic,selection(core.player_actor,"starter-open"))
		check("second selection is manually aimed",true,next.ok and not next.automatic)
		if not next.ok: return
		var saved: Dictionary = core.casting.native_state()
		var id: String = saved.flights.keys()[0]
		var tampered := saved.duplicate(true)
		tampered.flights[id].payload.payment.debit = 0
		check("invalid refund rejected",false,core.casting.validate_native(tampered,core.magic._actors).ok)
		tampered = saved.duplicate(true); tampered.flights[id].flight.door = "lock" if action == "open" else "open"
		check("substitution rejected",false,core.casting.validate_native(tampered,core.magic._actors).ok)
		tampered = saved.duplicate(true); tampered.flights[id].payload.selection.source.grant = "different"
		check("wrong learned source rejected",false,core.casting.validate_native(tampered,core.magic._actors).ok)
		tampered = saved.duplicate(true); tampered.flights[id].payload.power.skills.clear()
		check("missing practice basis rejected",false,core.casting.validate_native(tampered,core.magic._actors).ok)
		tampered = saved.duplicate(true); tampered.flights[id].payload.effect_rules = "0".repeat(64)
		check("wrong effect and practice terms rejected",false,core.casting.validate_native(tampered,core.magic._actors).ok)
		tampered = saved.duplicate(true); tampered.flights[id].flight.speed += 1
		check("wrong flight terms rejected",false,core.casting.validate_native(tampered,core.magic._actors).ok)
		check("release debit only",before[0]-5,mana())
		var slot := await save_named("Door flight "+action)
		check("live flight saves",true,not slot.is_empty())
		if slot.is_empty(): return
		records.append({"identity":slot,"before":before,"key":key,"action":action,"id":id,"remaining":saved.flights[id].remaining_ns})
		if shell.save_picker.active(): shell.save_picker.back()
		if shell.windows.top().get("window") == "pause": shell.windows.close(shell.windows.top().id)
		check("original impact resolves",true,tick(800).ok)
		if action == "open": check("invalid Open restored once",before,door_state(key))
	write(sandbox.path_join("door-flights.json"),JSON.stringify(records))

func read_doors() -> void:
	var data := preload("res://scripts/save/bounded_json.gd").new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("door-flights.json")))
	check("two pre-impact generations",true,data.ok and data.value.size() == 2)
	if not data.ok: return
	var cues := []
	var listen := func(event): cues.append(event.kind)
	core.casting.presentation_cue.connect(listen)
	for record: Dictionary in data.value:
		_native_origin = core.snapshot().session; _pause_native = true
		await load_slot(record.identity)
		check("fresh reader replaces session",true,core.snapshot().ready and core.snapshot().session != _native_origin)
		if not core.snapshot().ready or core.snapshot().session == _native_origin: observations.load_failure = [shell.message,core.last_intent]; break
		var before: Array = record.before
		check("no launch, debit or practice replay",[before[0]-5,before[1],0,0,before[4]],door_state(record.key))
		check("exact flight lifetime",record.remaining,core.casting._flights.get(record.id,{}).get("remaining_ns"))
		check("loaded aim requires a fresh edge",true,core.casting.readied(core.player_actor) and not core.casting._ready[core.player_actor].automatic and not core.casting.casting(core.player_actor))
		check("no launch replay",[],cues.duplicate())
		check("restored impact",true,tick(800).ok)
		var hit: bool = record.action == "lock"
		var expected := [before[0]-5 if hit else before[0],before[1]+1 if hit else before[1],1 if hit else 0,1 if hit else 0,before[4]]
		check("restored hit or single refund",expected,door_state(record.key))
		check("no replay on next step",true,tick(100).ok and door_state(record.key) == expected and core.casting._flights.is_empty())
		check("restored readiness retained",true,core.casting.readied(core.player_actor))
		check("impact only",["impact"],cues.duplicate())
		cues.clear()
	core.casting.presentation_cue.disconnect(listen)

func billing_checks() -> void:
	var actor: String = core.player_actor
	if not set_pool(actor,"magicka",0).ok: check("zero magicka setup",true,false); return
	var initial := training("thaumaturgy")
	var book: Control = shell.spellbook_view
	book.open()
	if not book.active(): check("selector",true,false); return
	var row_id: String = selection(actor,"starter-identify").entry
	var text: String = book._list.get_item_text(book._row_indexes[row_id])
	book.highlight(row_id)
	var caption: String = book._effect_buttons[0].get_child(0).text
	check("actual split quote",true,text == "0 - Identify" and caption.contains("0 now") and caption.contains("5 per batch") and not book._unaffordable[row_id])
	if DisplayServer.get_name() != "headless":
		await frames(3); await shot("identify-cost")
		book.inspect_effect(0); await frames(3); await shot("identify-description")
		book.dismiss()
	book.close()
	if not begin_spell("starter-identify").ok or not tick(200).ok: check("free release",true,false); return
	shell.sync_magic_choices()
	var top: Dictionary = shell.windows.top()
	check("empty pool opens with no training",[0,initial,0],[mana(),training("thaumaturgy"),top.data.get("available")])
	if top.data.choices.is_empty(): check("item to identify",true,false); return
	var key: String = top.data.choices[0].id
	check("unaffordable",false,shell.respond_object_choice(top,[key]).ok)
	check("error visible",true,not shell.windows.top().data.get("notice","").is_empty())
	check("cancel preserves practice",true,shell.respond_object_choice(top,[],true).ok and training("thaumaturgy") == initial)
	tick(100); refill()
	var healing := training("restoration")
	if not begin_spell("mixed-batch").ok or not tick(200).ok: check("mixed release",true,false); return
	check("ordinary release only",[20,healing+1,initial],[mana(),training("restoration"),training("thaumaturgy")])
	shell.sync_magic_choices(); top = shell.windows.top()
	for invalid in [[],["stale"],[key,key]]:
		check("invalid selection",false,shell.respond_object_choice(top,invalid).ok)
	check("Identify exposes actual batch limit",64,top.data.get("batch_limit"))
	check("no invalid payment or practice",[20,initial],[mana(),training("thaumaturgy")])
	for fault in ["identify_after_payment","identify_after_item","identify_after_practice"]:
		core.object_spells.faults[fault] = true
		check("retain "+fault,false,shell.respond_object_choice(top,[key]).ok)
		check("no repeated payment",15,mana())
		check("outstanding work blocks cancel",false,shell.respond_object_choice(top,[],true).ok)
	check("recovery finishes",true,shell.respond_object_choice(top,[key]).ok)
	for batch in [1,2]:
		top = shell.windows.top()
		check("failed rolls still train once",[25-5*(batch+1),initial+1,"0 out of 1 identified."],[mana(),training("thaumaturgy"),top.data.get("notice")])
		if batch == 1: check("repeat failed batch",true,shell.respond_object_choice(top,[key]).ok)
	if DisplayServer.get_name() != "headless": shell.render(); await frames(3); await shot("batch-result")
	check("cancel releases picker",true,shell.respond_object_choice(top,[],true).ok and core.object_spells._choice.is_empty())
	tick(100); refill()
	if not begin_spell("same-school").ok or not tick(200).ok: check("same school setup",true,false); return
	shell.sync_magic_choices(); top = shell.windows.top()
	check("same school immediate component still trains",[20,initial+2],[mana(),training("thaumaturgy")])
	check("same school paid component trains independently",true,shell.respond_object_choice(top,[key]).ok and mana() == 15 and training("thaumaturgy") == initial+3)
	shell.respond_object_choice(shell.windows.top(),[],true)

func contact_checks() -> void:
	var found := await visible_door(true)
	if found.is_empty(): check("visible doorway",true,false); return
	var key: String = found.target.key
	var s: Dictionary = shell.dungeon_assembly.mechanism_owner()._states[key]
	if not line_to_leaf(s): return
	var actor: String = core.player_actor
	var scope: String = core.snapshot().session
	var world: RefCounted = core.casting.world
	var aim: Dictionary = shell.view.ray_context(scope)
	var eye: Vector3 = aim.origin
	var ctx: Dictionary = world.context()
	var end: Vector3 = eye+aim.direction*10
	var hit: Dictionary = world.sweep(ctx,actor,eye,end,0.45,false,true)
	if hit.get("door",{}).get("key") != key: check("door binding",true,false); return
	var stale: Dictionary = hit.door.duplicate(true)
	stale.owner_revision += 1
	check("stale contact rejected","miss",core.interactions.spell_admission(stale,"lock"))
	var ticket: int = core.magic.definitions.content_ticket()
	check("active content blocks republication",false,core.magic.definitions.prepare(host.controller.mods,false).ok)
	check("old ticket remains usable",[ticket,true],[core.magic.definitions.content_ticket(),core.magic.definition("starter-lock").ok])
	var walls := []
	for n in [1,4]:
		while walls.size() < n:
			var body := StaticBody3D.new()
			var shape := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(0.2,0.2,0.2); shape.shape = box; body.add_child(shape)
			shell.dungeon_assembly._live.add_child(body)
			body.global_position = eye+aim.direction*1.5
			walls.append(body)
		await frames(2)
		world.sweep_probe = {"enabled":true}
		for doors in [false,true]:
			for distance in [0.2,3.0]:
				var sample: Dictionary = world.sweep(ctx,actor,eye,eye+aim.direction*distance,0.45,false,doors)
				check("first solid or empty flight",[distance > 1,{}],[sample.hit,sample.get("door",{})])
		var overlap: Dictionary = world.sweep(ctx,actor,walls[0].global_position,end,0.45,false,true)
		check("initial overlap refuses door",[0.0,{}],[overlap.fraction,overlap.get("door",{})])
		observations["queries-"+str(n)] = world.sweep_probe
		check("bounded queries independent of count",{"enabled":true,"door-step-2":1,"door-impact-3":1,"door-impact-1":1,"ordinary-step-2":1,"ordinary-impact-2":1},world.sweep_probe)
	for wall: Node in walls: wall.free()
	await frames(2)
	world.sweep_probe = {}
	var original := door_state(key)
	var cues := []
	core.casting.presentation_cue.connect(func(event): cues.append(event.kind))
	if not launch_door("lock"): return
	if not tick(150).ok: check("first flight advances",true,false); return
	if not launch_door("open"): return
	check("independent payments before expiry",[2,original[0]-10],[core.casting._flights.size(),mana()])
	if core.casting._flights.size() != 2: return
	check("unchanged while paused",false,core.gates.simulation())
	await frames(3)
	check("paused flight count",2,core.casting._flights.size())
	check("second recovery ends",true,tick(150).ok)
	var ready: Dictionary = core.casting.ready(core.magic,selection(actor,"starter-lock"))
	core.casting.feedback(actor,ready)
	check("new prompt","Cast at an unlocked door.",shell.gameplay_hud.notices.announcement.get("text"))
	check("first expiry",true,tick(550).ok)
	check("only one refund",[1,original[0]-5],[core.casting._flights.size(),mana()])
	check("second expiry",true,tick(400).ok)
	check("expiry refunds without roll or impact",[original,0,0],[door_state(key),cues.count("impact"),core.casting._flights.size()])
	check("late result leaves new readiness","Cast at an unlocked door.",shell.gameplay_hud.notices.announcement.get("text"))
	check("stale results still delivered",true,"You must target a door." in shell.gameplay_hud.notices.rows())
	if not launch_door("lock"): return
	if not tick(150).ok: check("terminal flight advances",true,false); return
	check("terminal cast",true,begin_spell("health-test-kill").ok)
	check("death settles",true,tick(200).ok)
	check("no orphaned refund or practice",["dead",0,0,original[1]],[core.snapshot().status,core.casting._flights.size(),core.health_effects._pending.size(),training("mysticism")])

func authoring_checks() -> void:
	var found := await visible_door()
	if found.is_empty(): check("guarded landing",true,false); return
	var loc: Node = shell.dungeon_assembly.mechanism_owner()
	var key: String = found.target.key
	var s: Dictionary = loc._states[key]
	var actor: String = core.player_actor
	check("published protection bound to exact PH lock",[16,2,true],[s.trigger,s.lock,s.magic_protected])
	if not s.magic_protected: return
	var before := door_state(key)
	if not launch_door("open"): return
	check("protected impact refunds",true,tick(400).ok and door_state(key) == before)
	check("literal protected wording","WARD holds.",shell.gameplay_hud.notices.announcement.get("text"))
	var notices: RefCounted = shell.gameplay_hud.notices
	check("protected message published once",1,notices.message_ids(notices.scope).filter(func(id):return notices.message(notices.scope,id)=="WARD holds.").size())
	var definitions: RefCounted = core.magic.definitions
	const Text = preload("res://scripts/ui/spellbook_text.gd")
	for id in ["open","lock","identify","create-item","soul-trap","dispel-undead","dispel-daedra"]:
		var spell: Dictionary = selection(actor,"starter-"+id).settings
		var copy: Dictionary = Text.describe(definitions,"en",spell.effects[0],spell.target)
		# Door descriptions keep a paragraph break. Other shipped English
		# effects put their quoted prose directly below the settings.
		var prose := Text.text(definitions,"en","effects."+id+".description","")
		var door: bool = id in ["open","lock"]
		var separator := "\n\n" if door else "\n"
		check("stock prose for "+id,true,not prose.is_empty() and copy.description.ends_with(separator+prose)
			and (door or (prose.begins_with("\"") and prose.ends_with("\"") and not copy.description.contains("\n\n"))))
	var mixed: Dictionary = selection(actor,"starter-recall").settings.duplicate(true)
	mixed.effects.append(selection(actor,"starter-identify").settings.effects[0])
	var adapter: RefCounted = host.controller.providers.magic_data
	check("structural inspection remains available",true,adapter._check_spell(mixed,adapter._index,false).ok)
	check("executable path rejects invalid interaction pair",false,core.health_effects.compatibility(mixed).ok)
	check("published Recall remains resolvable",true,core.magic.definition("starter-recall").ok)
	var book: Control = shell.spellbook_view
	book.open()
	if not book.active(): check("prepared book setup",true,false); return
	book.highlight(selection(actor,"objects-open").entry)
	var copy: Dictionary = Text.describe(definitions,"en",book.intent.settings.effects[0],"self")
	check("translated prepared description",true,Text.describe(definitions,"fr",book.intent.settings.effects[0],"self").description.ends_with("Trois essais."))
	check("renamed prepared alias and literal override",true,copy.label == "Authored mod-open" and copy.description.contains("Three tries. Use a door."))
	if DisplayServer.get_name() != "headless":
		book.inspect_effect(0); await frames(3)
		check("deferred list focus leaves effect popup in control",true,book.modal() and book._popup_blocker.has_focus())
		await shot("prepared-description"); book.dismiss()
		check("dismiss restores normal list navigation",Control.FOCUS_ALL,book._list.focus_mode)
	book.close()
	await mod_identify_checks()
	var practice := training("mysticism")
	check("prepared alias follows loose charge count",3,core.object_spells._prepared.get("open",{}).get("charges"))
	var refusal: Dictionary = core.interactions.activate()
	check("protected activation preserves charge and practice",true,refusal.ok and core.object_spells._prepared.open.charges == 3 and training("mysticism") == practice)
	shell.gameplay_hud.notices.announcement.clear()
	core.interactions._feedback(refusal)
	check("protected preparation also honors literal text","WARD holds.",shell.gameplay_hud.notices.announcement.get("text"))
	# Drop only this controlled protection after proving the real published guard.
	s.magic_protected = false
	for remaining in [2,1]:
		var result: Dictionary = core.interactions.activate()
		check("valid paid failure consumes one charge, trains once",[true,remaining,practice+1,2],[result.ok,core.object_spells._prepared.open.charges,training("mysticism"),s.lock])
	check("spent training terms released",{},core.object_spells._prepared.open.training)
