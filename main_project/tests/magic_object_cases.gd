extends "res://tests/magic_timed_cases.gd"
## Real production owners and stock modal handlers; only authored fixtures and
## initial pools/clock/input are controlled. No replacement door/item/death owner.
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
		patches.append({"id":row.id,"value":{"effects":effects}})
	if stage in ["mod-review","invalid"]: install_mod_objects(root,package)
	write(root.path_join("spells.json"),JSON.stringify({"domain":Magic.DOMAIN,"path":"catalog","operation":"patch","entries":patches}))
	write(root.path_join("mod.json"),JSON.stringify(package))
	host.controller.mods.rescan()
	if not host.controller.mods.pending().entries.any(func(e): return e.id == "objects.fixture" and e.enabled): host.controller.mods.edit("objects.fixture","toggle")
func install_object_encounter(root: String, package: Dictionary) -> void:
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
		if stage == "mod-review": actor.loadout = "dungeon-skeleton-loadout" # Explicit actual carried-loot context for the competing caster.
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
	write(root.path_join("scenario.json"),JSON.stringify({"domain":"session.scenarios","path":"catalog","operation":"patch","entries":[{"id":"privateers-hold-geometry","value":{"requirements":requirements,"magic":{"grants":grants}}}]}))
	var soul: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/object_models.json")).entries.filter(func(r): return r.id == "soul-trap")[0].value.value
	soul.save_modifier = -10000
	write(root.path_join("object-models.json"),JSON.stringify({"domain":"magic.objects","path":"profiles","operation":"patch","entries":[{"id":"soul-trap","value":{"value":soul}}]}))
	var interaction: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/move/interactions.json")).entries[0].value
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
	check("complete current DATA adapter composition publishes",stage != "invalid",host.controller.prepared_content.ok)
	if stage == "invalid":
		observations.rejected_candidate = host.controller.prepared_content.get("issues",[])
		check("invalid creation reference rejects without partial catalog",true,not host.controller.prepared_content.ok and host.controller.providers.magic_data._index.is_empty())
		check("invalid diagnostics identify the creation mapping",true,host.controller.prepared_content.get("issues",[]).any(func(r): return str(r.get("reason","")).contains("Creation requires")))
		return result()
	if not host.controller.prepared_content.ok: observations.publication_failure = host.controller.prepared_content; return result()
	host.controller.continue_to_menu("save" if stage in ["native","native-reader"] else "run"); host.render(); shell.synchronize_startup()
	for id in ["open","lock","identify","create-item","soul-trap","dispel-undead","dispel-daedra"]:
		check("qualified published object family resolves "+id,true,host.controller.providers.definitions.query("magic.objects","profiles",id).ok)
	if stage == "publication": return result()
	core.provider = HealthEntry.new(shell); core.provider.laboratory = lab; lab.core = weakref(core)
	core.health_effects.applied.connect(observe); core.health_effects.resolved.connect(resolved)
	core.state_changed.connect(entry_state); core.state_changed.connect(hold_native)
	if stage == "native-reader":
		await object_cold_reader()
		if hold != 0: core.gates.release(hold,"casting-test"); hold = 0
		if core.snapshot().ready: await return_title()
		return result()
	select_control("Survey: Upper central hall" if stage == "doors" else "Explore Privateer's Hold"); await wait_entry(); await frames(3)
	check("ordinary PH enters through real owners",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.entry_failure = {"state":core.snapshot(),"message":shell.message,"timings":core.provider.timings,"reason":observations.get("entry_reason","")}; return result()
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
	if stage == "doors": await door_objects()
	elif stage == "items": await item_objects()
	elif stage in ["souls","soul-empty"]: await soul_objects()
	elif stage in ["banishment","banish-daedra"]: await banish_objects()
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
	await cast_checked("starter-lock")
	var locked: Dictionary = core.interactions.activate()
	check("stock door activation routes prepared Lock",true,locked.ok)
	check("LOC commits captured caster difficulty",level,loc.projection(key).lock)
	check("genuine Lock consumes preparation",false,core.object_spells._prepared.has("lock"))
	await cast_checked("starter-open")
	var opened: Dictionary = core.interactions.activate()
	check("stock door activation routes prepared Open",true,opened.ok)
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
	check("both preparations defer to an explicit choice",true,core.interactions.activate().ok)
	shell.sync_magic_choices(); var top: Dictionary = shell.windows.top()
	check("stock Open/Lock choice is explicit","door",top.get("data",{}).get("kind",""))
	if top.get("data",{}).get("kind") != "door": return
	if DisplayServer.get_name() != "headless": shell.schedule_render(); await frames(3); await shot("prepared-door-choice")
	var canceled_token: Dictionary = top.data.token.duplicate(true)
	check("door choice cancel is accepted",true,shell.respond_object_choice(top,[],true).ok)
	check("cancel preserves both prepared sources",old,core.object_spells.prepared_projection())
	check("fresh door activation opens another choice",true,core.interactions.activate().ok)
	shell.sync_magic_choices(); top = shell.windows.top()
	check("reopened door dialog has a fresh owner token",true,top.data.token != canceled_token)
	check("canceled owner token cannot operate a later door choice",false,core.object_spells.choose(canceled_token,["lock"]).ok)
	check("canceled owner token cannot cancel a later door choice",false,core.object_spells.cancel(canceled_token).ok)
	check("stale owner callback preserves both preparations",old,core.object_spells.prepared_projection())
	var selected: Dictionary = shell.respond_object_choice(top,["lock"])
	check("selected door operation commits through LOC",true,selected.ok)
	check("one operation leaves the other preparation",true,core.object_spells._prepared.has("open") and not core.object_spells._prepared.has("lock"))
	check("stale door choice cannot repeat",false,shell.respond_object_choice(top,["lock"]).ok)
func item_objects() -> void:
	await cast_checked("starter-create-item"); shell.sync_magic_choices()
	var made: Dictionary = shell.respond_object_choice(shell.windows.top(),["create-steel-dagger"])
	check("temporary weapon inserts through the stock picker",true,made.ok)
	if not made.ok: observations.creation_failure = made; return
	check("post-choice cast recovery finishes",true,tick(100).ok)
	var item: Dictionary = core.items.inspect(core.snapshot().session,made.item).record
	check("stock inventory opens for the created weapon",true,shell.inventory_view.open().ok)
	var inventory: RefCounted = shell.inventory_view
	inventory.set_mode("equip"); await frames(2)
	inventory.select(inventory._capture(item,inventory.context))
	var equipped: Dictionary = inventory.equip_to_slot("")
	check("stock Equip admits the temporary weapon",true,equipped.ok)
	if not equipped.ok: observations.equipment_failure = equipped
	inventory.close()
	var key: String = core.items.collections._key(made.item)
	check("created source is in actual equipped arrangement",true,core.items.equipment._actors[core.player_actor].items.has(key))
	check("created weapon becomes the actual hand source",made.item,core.player_combat.source().source.id)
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
	check("TIME crosses expiry before that attack's contact marker",true,tick(100).ok)
	check("actual TIME expires the created possession",false,core.items._possessions.has(key))
	check("expiry removes the real equipment reference",false,core.items.equipment._actors[core.player_actor].items.has(key))
	check("expiry releases its processing record",{},core.items.utility._expiry)
	check("expiry completes its TIME handoff",false,core.calendar.pending())
	check("expiry restores a usable equipment source",true,core.items.equipment.player_hand_source(core.snapshot().session,core.player_actor,"right").ok)
	check("expired weapon cannot remain the drawn attack source",true,core.player_combat.source().source.get("id",{}) != made.item)
	check("expiry cancels unreleased COMBAT intent",false,core.player_combat._unfinished())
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
	var target := object_target()
	if target.is_empty(): return
	check("real projectile marks a living eligible monster",true,await projectile_object("starter-soul-trap",target))
	var records: Dictionary = core.object_spells.souls._marks.get(target,{})
	check("one current claim survives after payload release",1,records.size())
	if records.is_empty(): observations.mark_failure = {"outcomes":outcomes,"resolutions":resolutions}; return
	var old: Dictionary = records.values()[0].duplicate(true)
	var draws: Dictionary = core.randomness.snapshot()
	var bundles: Dictionary = core.health_effects.counter.bundles(core.snapshot().session,target)
	check("Soul Trap exposes its actual dispellable source",true,bundles.ok and bundles.choices.any(func(b): return old.id in b.components))
	check("claim/source queries never draw capture RNG",draws,core.randomness.snapshot())
	check("compatible recast uses actual projectile delivery",true,await projectile_object("starter-soul-trap",target))
	check("same-source recast extends without a duplicate claim",1,records.size())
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
		check("prevented lethal attempt captures no soul",{},core.items.utility._stored)
		check("prevented attempt retains the useful current claim",true,core.object_spells.souls._marks.has(target))
		check("fulfilled prevented attempt releases its decisions",{},core.object_spells.souls._lethal)
		check("another genuine lethal attempt is independently evaluated",true,await projectile_object("health-test-kill-bolt",target))
		check("second prevented attempt still leaves one health",1,core.actors.vital_projection(core.snapshot().session,target).current.health)
	else:
		core.object_spells.faults.soul_after_insert = true
		check("controlled lost acknowledgement reaches actual lethal capture",true,await projectile_object("health-test-kill-bolt",target,true))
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
		check("exact lethal recovery never rerolls capture",assigned_draws,core.randomness.snapshot().sources.magic)
		check("exact lethal recovery never inserts a second soul",1,core.items.utility._stored.size())
		check("captured victim dies through actual CHAR",true,core.actors.terminal_projection(core.snapshot().session,target).dead)
		check("actual death retires its magical marks",false,core.object_spells.souls._marks.has(target))
		check("fulfilled capture releases lethal decisions",{},core.object_spells.souls._lethal)
		check("real death creates a corpse through its ordinary owner",true,core.corpses._deaths.has(target))
	check("all delivered soul operations are released",{},core.object_spells._results)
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
	return preload("res://scripts/save/bounded_json.gd").normalize({"prepared":core.object_spells.prepared_projection(),"marks":core.object_spells.souls._marks,"souls":core.items.utility._stored,"items":items,"banished":absent,"pools":core.actors.vital_projection(core.snapshot().session,core.player_actor).current,"practice":core.actors.activity_projection(core.snapshot().session,core.player_actor).practice}.duplicate(true))
func object_native_checks() -> void:
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	await cast_checked("starter-open"); await cast_checked("starter-lock")
	await cast_checked("starter-create-item"); shell.sync_magic_choices()
	check("native fixture creates through stock picker",true,shell.respond_object_choice(shell.windows.top(),["create-steel-dagger"]).ok)
	check("native creation recovery settles",true,tick(100).ok)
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
		var before := current_object_facts()
		var p := {"schema":"magic-objects-native-v1","serial":core.object_spells._serial,"prepared":core.object_spells._prepared.duplicate(true),"soul_serial":core.object_spells.souls._serial,"marks":core.object_spells.souls._marks.duplicate(true)}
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
	check("cold reconstruction preserves exactly one captured soul",1,core.items.utility._stored.size())
	var gem: Dictionary = core.items._possessions.values().filter(func(r): return r.kind == "soul-container")[0]
	check("cold reconstruction preserves durable soul knowledge",true,gem.state.knowledge.identity and gem.state.knowledge.soul)
	check("stock inventory Info discloses the known captured soul",true,core.items.utility.disclosure(gem).info.contains("Contains:"))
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
	var object_payload := {"schema":"magic-objects-native-v1","serial":core.object_spells._serial,"prepared":core.object_spells._prepared.duplicate(true),"soul_serial":core.object_spells.souls._serial,"marks":core.object_spells.souls._marks.duplicate(true)}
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
	check("paid batches add no extra release practice",practice,core.actors.activity_projection(core.snapshot().session,core.player_actor).practice)
	check("stale batch callback cannot repeat",false,shell.respond_object_choice(top,[id]).ok)
	shell.sync_magic_choices(); shell.respond_object_choice(shell.windows.top(),[],true); tick(100)
	var gem: Dictionary = core.items._possessions.values().filter(func(r): return r.kind == "soul-container")[0]
	check("resolved mod label reaches stock ITEM disclosure","Runed vessel",core.items.utility.disclosure(gem).name)
