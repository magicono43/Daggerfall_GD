extends "res://scripts/session/session_provider.gd"
## Bounded static local native composition. No effect, quest, legal, AI or mod
## defaults are supplied. Those required payloads/providers remain unsupported.
const Plain = preload("res://scripts/save/bounded_json.gd")
var _shell: WeakRef
var _contexts := {}
var _player := ""
var _rules := {}
var _inventory := {}
var _selection := {}
var motion: RefCounted
var encounter: RefCounted
var _encounter_scenario := {}
var _door_scenario := {}
var _bow_adjustment := {}
func door_combat_service(actor: String, combat: Dictionary) -> Dictionary:
	var shell: RefCounted = _shell.get_ref()
	return {"role":"nonmagical-player-combat","owner":"COMBAT","lifetime":"session","ready":true,"required":true,"provider":self,"player_combat":true,"actor":actor,"profile":combat.profile,"physical_combat":{"contract":"physical-settlement-v1","policy":combat.policy,"player_model":combat.player_model},"contact_contract":"player-contact-v1","settlement_contract":"physical-settlement-v1","contact_world":preload("res://scripts/combat/player_contact_world.gd").new(lifecycle(),shell.view,shell.placement,shell.dungeon_assembly,true)}

func _init(shell: RefCounted) -> void: _shell = weakref(shell)
func lifecycle() -> RefCounted: return _shell.get_ref().core
func unavailable(reason: String) -> Dictionary: return {"ok":false,"kind":"unsupported_native_local","reason":reason}
func guild_locale() -> String: return _shell.get_ref().host.controller.providers.presentation.locale
# Shared by the fresh M2 provider and native local load.
func authorizes_map_link(request: Dictionary) -> bool:
	var c := lifecycle()
	return c.provider==self and c.quests.journal.attests(request)

func save_restore_profile(_ticket: Dictionary) -> Dictionary:
	var core := lifecycle()
	var owners := {"base/character":[core.actors.persistence,"char-native-v4"],"base/npc":[core.enemies.persistence,"npc-native-v4"],"base/corpse":[core.corpses.persistence,"corpse-native-v2"],"base/interaction":[core.interactions.persistence,"interaction-native-v2"],"base/world":[core.world,"world-local-native-v1"],"base/movement":[core.placement.persistence,"movement-native-v6"],"base/rules":[core.physical.persistence,"combat-native-v2"]}
	var profile := {}
	# No record before the character first sets a flag. A written
	# record is always required and has no recovery substitution.
	profile[core.dungeon_flags.RECORD] = {"owner":core.dungeon_flags,"schema":core.dungeon_flags.VERSION,"required":false,"recovery":"","consequence":""}
	# Only pre-declaration saves may omit the notebook. Declared v1 fails
	# the schema check before teardown. Every new capture requires v2,
	# even after deleting the final note, to preserve the allocation cursor.
	profile[core.notebook.RECORD] = {"owner":core.notebook,"schema":core.notebook.VERSION,"required":false,"recovery":"","consequence":""}
	# Format 1 predates QUEST. Format 2 enforces requiredness in the decoder.
	var quest: RefCounted = core.quests.persistence
	profile[quest.RECORD] = {"owner":quest,"schema":quest.VERSION,"required":false,"recovery":"","consequence":""}
	var placed: RefCounted = core.placed_people.persistence
	owners[core.economy.RECORD] = [core.economy,core.economy.VERSION]
	owners[placed.RECORD] = [placed,placed.VERSION]
	if core.magic.definitions!=null: owners[core.factions.RECORD] = [core.factions,core.factions.VERSION]
	owners[core.civilians.persistence.RECORD] = [core.civilians.persistence,core.civilians.persistence.VERSION]
	owners["base/automap"] = [core.automap,"automap-native-v1"]
	owners["base/arrows"] = [core.archery.persistence,"physical-arrows-native-v1"]
	if core.magic.definitions != null: owners["base/magic"] = [core.magic.persistence,"magic-knowledge-native-v3"]
	owners["base/mechanisms"] = [_shell.get_ref().dungeon_assembly.mechanism_native_owner(),"mechanisms-native-v2"]
	for id in owners: profile[id] = {"owner":owners[id][0],"schema":owners[id][1],"required":true,"recovery":"","consequence":""}
	if not _ticket.is_empty():
		profile["base/world"].consequence = inactive_map_consequence()
	# Absent only in generations written before autonomous casting existed.
	# A declared record has no omission/corruption recovery; caster links below
	# require it whenever a saved actor actually owns this new capability.
	if core.magic.definitions != null: profile["base/enemy-spells"] = {"owner":core.enemy_spells.persistence,"schema":"npc-spellcasting-native-v1","required":false,"recovery":"","consequence":""}
	if core.magic.definitions != null: profile["base/active-effects"] = {"owner":core.timed_effects.persistence,"schema":preload("res://scripts/magic/timed_native.gd").VERSION,"required":false,"recovery":"","consequence":""}
	if core.magic.definitions != null: profile["base/recall"] = {"owner":core.recall,"schema":"magic-recall-native-v1","required":true,"recovery":"","consequence":""}
	if core.magic.definitions != null: profile["base/conditions"] = {"owner":core.conditions.persistence,"schema":"ordinary-conditions-native-v1","required":true,"recovery":"","consequence":""}
	if core.magic.definitions != null: profile["base/object-spells"] = {"owner":core.object_spells.persistence,"schema":"magic-objects-native-v2","required":true,"recovery":"","consequence":""}
	if core.magic.definitions != null: profile["base/item-utility"] = {"owner":core.items.utility.persistence,"schema":"item-utility-native-v1","required":true,"recovery":"","consequence":""}
	return profile

func inactive_map_consequence() -> String:
	return _shell.get_ref().save_text("load.inactive_map","Some places are missing. Your map marks and names will stay hidden until those places return.")

# Review has separate authority and can never be promoted to playable entry.
func quest_course(ticket: Dictionary) -> bool:
	var c := lifecycle()
	if c.provider!=self or not c.busy() or c.ticket()!=ticket or get_script().resource_path!="res://scripts/session/m2_entry_provider.gd": return false
	if c._operation.intent.has("reconstruction_course"): return quest_review(ticket)
	return c._operation.intent.mode=="load" and c.magic.definitions!=null and c.quests.ports.shell!=null and c.quests.ports.shell.get_ref()==_shell.get_ref()

func quest_review(ticket: Dictionary) -> bool:
	var c := lifecycle()
	if not OS.has_feature("editor") or c.provider!=self or not c.busy() or c.ticket()!=ticket or get_script().resource_path!="res://scripts/session/m2_entry_provider.gd": return false
	if c._operation.intent.get("reconstruction_course")!="phase-only-v1": return false
	var fixture: Dictionary = _shell.get_ref().host.fixture
	if fixture.get("fixture")!="ph-crossing-v1" or fixture.get("mode")!="m2-entry" or not fixture.get("quest_review",false): return false
	var root: String = fixture.sandbox.path_join("user").simplify_path().to_lower()
	return root==c.saves.storage.adapter.root.replace("\\","/").simplify_path().to_lower() and root.begins_with(ProjectSettings.globalize_path("res://tests/.checks/").simplify_path().trim_suffix("/").to_lower()+"/")

func save_completion_validate(request: Dictionary) -> Dictionary:
	if not request.payloads.get("base/quest",{}).get("state",{}).is_empty() and (not quest_course(request.ticket) or quest_review(request.ticket)):
		return unavailable("Playable QUEST composition required.")
	return _validate_local(request,false)

func validate_quest_review(request: Dictionary) -> Dictionary:
	if not quest_review(request.ticket): return unavailable("Isolated QUEST review required.")
	# Qualification must not mutate the outgoing provider's service plans.
	var supported: Dictionary = lifecycle().quests.persistence.Restore.capabilities(lifecycle().quests,request.payloads["base/quest"].state)
	if not supported.ok: return supported
	return get_script().new(_shell.get_ref())._validate_local(request,true)

func _validate_local(request: Dictionary, review: bool) -> Dictionary:
	var p: Dictionary = request.payloads
	if not p.has_all(["base/item","base/character","base/movement","base/world","base/rules"]): return unavailable("Complete native local owner records required.")
	if not p.has("base/enemy-spells"):
		for record: Dictionary in p.get("base/npc",{}).get("records",{}).values():
			if record.get("archetype",{}).get("spellcasting","none") != "none": return unavailable("Saved autonomous casters require their current tactical cadence.")
	if int(p.get("base/time",{}).get("rate_units",0))%preload("res://scripts/data/calendar_policy.gd").RATE_SCALE != 0: return unavailable("Fractional calendar rates require a qualified fractional physical-activity bridge.")
	var item: Dictionary = p["base/item"]
	var character: Dictionary = p["base/character"]
	var knowledge: Dictionary = p["base/world"].get("knowledge",{})
	if p.has(lifecycle().notebook.RECORD) and p[lifecycle().notebook.RECORD].character!=request.selection.reference.identity.character:
		return unavailable("Notebook belongs to a different character.")
	var flags: Dictionary = p.get(lifecycle().dungeon_flags.RECORD,{})
	if not flags.is_empty() and flags.character != request.selection.reference.identity.character:
		return unavailable("Story flags belong to a different character.")
	var character_id: String = request.selection.reference.identity.character
	if knowledge.get("discovery",{}).get("character") != character_id or p.get(lifecycle().economy.RECORD,{}).get("character") != character_id:
		return unavailable("Discovery and regional accounts must belong to the saved character.")
	for source: Dictionary in p["base/world"].get("fixtures",{}).values():
		if source.get("character")!=character_id or int(source.get("generation",{}).get("day",0))>int(p.get("base/time",{}).get("timestamp",-1))/86400000:
			return unavailable("Merchant stock belongs to another character or a later day.")
	var disabled: bool = p["base/rules"].owners.physical.get("disabled",false)
	_encounter_scenario.clear()
	_door_scenario.clear()
	var saved_scenario: Dictionary = p["base/world"].get("scenario",{})
	if saved_scenario.get("capability") == "m2-melee-native-v1":
		var scenarios := preload("res://scripts/data/m2_scenarios.gd")
		var read: Dictionary = lifecycle().actors.definitions.query(scenarios.DOMAIN,"catalog",saved_scenario.get("key",""))
		if not read.ok or scenarios.native_identity(read.record) != saved_scenario: return unavailable("Required encounter capability changed.")
		_encounter_scenario = read.record.value.duplicate(true)
	elif saved_scenario.get("capability") == "dungeon-doors-native-v1":
		var scenarios := preload("res://scripts/data/m2_scenarios.gd")
		var read: Dictionary = lifecycle().actors.definitions.query(scenarios.DOMAIN,"catalog",saved_scenario.get("key",""))
		if not read.ok or not scenarios.matches(read.record,saved_scenario) or disabled or not p.has("base/mechanisms"): return unavailable("Complete nonmagical door capability and compatible saved outfit required.")
		if saved_scenario.has("start"):
			_door_scenario = scenarios.created_site(read.record.value)
		else:
			_door_scenario = read.record.value.duplicate(true)
			_door_scenario.requirements.possessions = scenarios.possessions(read.record.value,saved_scenario.get("outfit",""))
		if not _door_scenario.requirements.opponents.is_empty() or _door_scenario.requirements.get("population",false): _encounter_scenario = _door_scenario.duplicate(true)
	elif not p["base/rules"].owners.enemy.get("states",{}).is_empty() or not p["base/rules"].owners.sensing.get("tracks",{}).is_empty() or not p["base/rules"].owners.motion.get("states",{}).is_empty(): return unavailable("Live AI records require the explicit encounter capability.")
	if disabled and (not p["base/world"].has("scenario") or character.records.size() != 1 or not item.possessions.is_empty()): return unavailable("Walking-only native completion requires the qualified scenario, sole player and empty possessions.")
	var models: Array = [] if disabled else [p["base/rules"].owners.physical.configuration.player_model]
	for operation: Dictionary in p.get("base/npc",{}).get("records",{}).values():
		var model: String = operation.archetype.get("physical","")
		if not model.is_empty() and model not in models: models.append(model)
	for model: String in models:
		var read: Dictionary = lifecycle().actors.definitions.query("combat.physical","profiles",model)
		if not read.ok or read.record.value.get("kind") != "model": return unavailable("Actual physical model definitions are required.")
		for phase in ["payload","strike","reaction"]:
			var id: String = read.record.value.get(phase,"missing")
			if id == "none": continue
			var declared: Dictionary = lifecycle().actors.definitions.query("combat.physical","profiles",id)
			if phase != "strike" or not declared.ok or declared.record.value.get("provider") != "magic.condition-contact-v1" or not lifecycle().conditions.physical_supported(id).ok: return unavailable("Required physical effect phase lacks its qualified native MAGIC contact owner.")
	if saved_scenario.has("key"):
		var origin: Dictionary = lifecycle().actors.definitions.query("session.scenarios","catalog",saved_scenario.key)
		var player: Dictionary = character.records[character.player].record
		if not origin.ok or saved_scenario.has("start") != player.choices.has("origin"): return unavailable("Saved player and location origins differ.")
		var baseline: Dictionary = origin.record.value.actor
		if saved_scenario.has("start"):
			if character.player != "player": return unavailable("Created player binding differs.")
			baseline = {"career":player.career,"identity":player.identity,"skills":player.choices.origin.starting_skills}
		if not lifecycle().actors.persistence.progression_links(player,baseline,p["base/time"]): return unavailable("The starting skills, progression clock or career is inconsistent.")
	if character.records[character.player].record.current.health == 0: return unavailable("A dead player needs its qualified native death-entry owner.")
	for possession: Dictionary in item.possessions:
		if possession.state.quest and possession.kind=="book" and not possession.state.enchanted and possession.state.bindings.is_empty() and p.get("base/quest",{}).get("state",{}).get("items",{}).get("links",{}).has(lifecycle().items._id_key(possession.id)): continue
		if possession.state.quest or (possession.state.enchanted and not lifecycle().items.special_record(possession)) or not possession.state.bindings.is_empty(): return unavailable("Required item quest, effect or binding owner is unsupported.")
		if possession.state.expiry != 0 and (not p.has("base/item-utility") or not lifecycle().items.utility.qualified_record(possession)): return unavailable("Temporary possession requires its exact qualified ITEM expiry owner.")
	for entry: Dictionary in character.records.values():
		if (not entry.record.required_sources.is_empty() and (not entry.record.has("magic_modifiers") or not entry.record.required_sources is Dictionary or entry.record.required_sources.keys() != ["magic-timed"])) or not entry.record.obligations.is_empty(): return unavailable("Required CHAR sources need their qualified runtime owner.")
		if entry.record.get("activity",{}).get("interval_owner","") not in ["","native-local-motion"]: return unavailable("Required retained activity interval provider is unsupported.")
	for context: Dictionary in item.contexts.values():
		if context.get("collections",{}).get("provider","builtin.ordinary-v1") != "builtin.ordinary-v1" or not context.get("collections",{}).get("types",[]).is_empty(): return unavailable("Required collection provider is unsupported.")
		if context.has("money"):
			var binding: Dictionary = context.money.duplicate(true)
			if binding.get("operations") == ["custody","loot"] and item.native.requesters.get(context.custody+":"+context.id) == "npc": binding.operations = ["custody"]
			var payer: bool = context.custody=="m2-player" and context.id==character.player and context.has("capacity")
			var expected: Dictionary = lifecycle().items.money.travel_binding(lifecycle().items.definitions) if payer else lifecycle().items.money.custody_binding(lifecycle().items.definitions)
			if binding != expected: return unavailable("Required money issuance, credit or settlement provider is unsupported.")
		if context.has("capacity") and ((_encounter_scenario.is_empty() and _door_scenario.is_empty()) or not lifecycle().items.ordinary_inventory_context(context) or context.capacity != lifecycle().items.carried_encounter_binding(character.player)): return unavailable("Required capacity provider is unsupported.")
		if context.has("capacity"):
			var kit: Variant = _door_scenario.get("requirements",{}).get("possessions",[])
			var pool: Array = preload("res://scripts/data/slice_item_kit.gd").pool(kit) if kit is Dictionary else []
			if context.pool != pool: return unavailable("Saved inventory construction pool differs from the captured slice definition.")
		if context.has("equipment"):
			var e: Dictionary = context.equipment
			# Completed historical transitions need no callback replay. The legacy
			# course identity remains provenance; it confers no new equip authority.
			if e.provider not in ["builtin.native-local-v1","builtin.walking-inventory-v1","controlled.equipment-v1","npc.initial-loadout-v1"] or not e.get("power_providers",[]).is_empty() or not e.get("removal_providers",[]).is_empty() or e.has("property_provider") or not e.get("condition_participants",[]).is_empty(): return unavailable("Required equipment provider is unsupported.")
	_contexts = item.contexts.duplicate(true)
	_player = character.player
	var rules: Dictionary = p["base/rules"].owners
	_rules = {} if disabled else {"physical":{"definitions":rules.physical.definitions.duplicate(true),"configuration":rules.physical.configuration.duplicate(true)},"player":{"configuration":rules.player.configuration.duplicate(true)}}
	_inventory = item.native.equipment.actors.get(_player,{}).duplicate(true)
	if _inventory.is_empty(): return unavailable("A supported player inventory binding is required.")
	for unit: Dictionary in item.possessions:
		if unit.state.resources.get("lit",0) == 1 and (unit.custody.get("container") != _inventory.inventory or unit.custody.context != _inventory.context):
			return unavailable("An active light must belong to this player's inventory.")
	_bow_adjustment = lifecycle().items.bow_restore.plan(item,p["base/rules"].owners.player,_player)
	if not _bow_adjustment.ok: return _bow_adjustment
	if review: return {"ok":true}
	var ui: Dictionary = _shell.get_ref().validate_native_ui()
	if not ui.ok: return ui
	return {"ok":true,"request":request,"phases":preload("res://scripts/save/completion.gd").PHASES}

func initialize_baseline(ticket: Dictionary) -> Dictionary:
	var core := lifecycle()
	return {"ok":core.world.projection(ticket.scope).get("ok",false) and core.calendar.query().get("ok",false),"services":[{"role":"native-local-context","owner":"WORLD","lifetime":"session","ready":core.world.projection(ticket.scope).get("ok",false),"required":true,"provider":core.world}]}

func save_restore_services(ticket: Dictionary) -> Dictionary:
	var core := lifecycle()
	var item: Dictionary = core.saves.restore.item_services(self,ticket)
	if item.is_empty(): return unavailable("ITEM service candidate retired.")
	var groups := {"entry":[],"npc":[],"world":[]}
	for key in item.contexts: groups[item.native.requesters[key]].append(item.contexts[key].duplicate(true))
	var services := [core.items.service_binding()]
	for role in groups:
		if groups[role].is_empty(): continue
		services.append({"role":"native-item-"+role,"owner":"LOC" if role == "entry" else "WORLD" if role == "world" else "NPC","lifetime":"session","required":true,"ready":true,"provider":self if role == "entry" else core.world if role == "world" else core.enemies,"item_contexts":groups[role]})
	return {"ok":true,"services":services}
func item_restore_links(packet: Dictionary) -> Dictionary: return lifecycle().items.persistence.native_restore_links(self,packet)
func native_layout_ticket(layout: String) -> Dictionary: return lifecycle().world.native_layout_ticket(layout)
func save_target_context() -> Dictionary:
	var core := lifecycle()
	return {"identity":{"character":_selection.get("reference",{}).get("identity",{}).get("character","") if core.snapshot().ready and core.provider == self else ""}}
func save_capture_profile(_scope: String) -> Dictionary:
	var profile := save_restore_profile({})
	profile[lifecycle().notebook.RECORD].required = true
	profile[lifecycle().quests.persistence.RECORD].required = true
	var flags: RefCounted = lifecycle().dungeon_flags
	if flags.populated(): profile[flags.RECORD].required = true
	else: profile.erase(flags.RECORD)
	for id in profile:
		profile[id].erase("consequence")
		profile[id].metadata = id in ["base/character","base/world"]
	return profile
func save_capture_boundary(scope: String) -> Dictionary:
	var core := lifecycle()
	if _shell.get_ref().ground.climbing.state.mode in ["rappel","top-out"]: return unavailable("Finish the ledge transition before saving.")
	var mechanisms: Node = _shell.get_ref().dungeon_assembly.mechanism_owner()
	if mechanisms != null and not mechanisms.save_status().ok: return unavailable(mechanisms.save_status().reason)
	return {"ok":core.snapshot().ready and scope == core.snapshot().session and not core.world.projection(scope).get("state",{}).is_empty(),"phase":"settled-owner-boundary-v1"}

func save_complete(packet: Dictionary) -> Dictionary:
	var core := lifecycle()
	var shell: RefCounted = _shell.get_ref()
	if not core.completion.participant_current(self,packet,packet.phase): return unavailable("Exact native completion packet required.")
	var result := {"ok":false}
	match packet.phase:
		"runtime":
			if not core.economy.ready(packet.ticket.scope,packet.selection.reference.identity.character): return unavailable("Regional accounts did not restore.")
			var stage := "motion proof binding"
			motion = preload("res://scripts/session/native_local_motion.gd").new(core,shell)
			result = motion.bind(packet.ticket.scope,_player)
			if result.ok:
				stage = "ground supplier binding"
				result = core.placement.persistence.bind_runtime(self,packet,motion,motion.traits,motion)
			if result.ok:
				stage = "CORE runtime service installation"
				var services: Array = core._operation.item_restore_services.duplicate()
				var actor: Dictionary = core.actors.service_binding(packet.ticket.scope); actor.player_actor = _player
				services.append(actor)
				# COMBAT preflight validated this stable origin and its exact policy.
				if not _encounter_scenario.is_empty():
					stage = "encounter fact/runtime binding"
					encounter = preload("res://scripts/session/m2_encounter_facts.gd").new(core,shell)
					result = encounter.bind(packet.ticket.scope,_encounter_scenario)
					if result.ok: services.append_array(encounter.services())
				elif not _rules.is_empty():
					var policy_id: String = _rules.physical.configuration.origin.identity.record
					if not _door_scenario.is_empty(): services.append(core.actors.physical_prevention_service())
					services.append({"role":"native-local-combat","owner":"COMBAT","lifetime":"session","ready":true,"required":true,"provider":self,"player_combat":true,"actor":_player,"profile":_rules.player.configuration.profile_id,"physical_combat":{"contract":"physical-settlement-v1","policy":policy_id,"player_model":_rules.physical.configuration.player_model},"contact_contract":"player-contact-v1","settlement_contract":"physical-settlement-v1","contact_world":preload("res://scripts/combat/player_contact_world.gd").new(core,shell.view,shell.placement,shell.dungeon_assembly,true)})
				services.append(core.world.interaction_service())
				var mechanisms: Node = shell.dungeon_assembly.mechanism_owner()
				if mechanisms != null and not mechanisms.empty():
					services.append(mechanisms.service_binding())
					if mechanisms.motion_provider != null: services.append(mechanisms.motion_provider.service_binding())
				services.append(shell.ground.service_binding(packet.ticket.scope))
				services.append(motion.time_binding())
				services.append(motion.trait_binding())
				if result.ok: result = core.install_native_runtime(self,packet,services)
				if result.ok: _selection = packet.selection.duplicate(true)
			if not result.ok: result.reason = "Native "+stage+": "+str(result.get("reason",result.get("kind","required owner rejected readiness")))
		"derived":
			result = core.items.bow_restore.apply(self,packet,_bow_adjustment)
			if result.ok: result = core.items.equipment.restore_protection(self,packet)
			if result.ok: result = core.items.light.check_environment()
		"ui": result = shell.prepare_native_ui(self,packet,{"session":packet.ticket.scope,"context":_inventory.context,"actor":_player,"layout":_inventory.layout,"inventory":_inventory.inventory})
		"input": result = shell.prepare_native_input(self,packet)
		"presentation":
			if not core.world.playable(packet.ticket.scope): return unavailable("Restored area or placement changed before reveal.")
			result = shell.prepare_native_presentation(self,packet)
			if result.ok and _bow_adjustment.get("adjusted",false): shell.message = "Bow equipment adjusted to your current hand setting. All possessions and recovery were preserved."
			if result.ok: _bow_adjustment.clear()
	return result.merged({"request":packet},true)

func cleanup(_ticket: Dictionary, _scope: String) -> Dictionary:
	if encounter != null: encounter.retire(); encounter = null
	# Validated candidate definitions survive outgoing teardown, like _rules and
	# _inventory. Runtime handles retire here; preflight facts belong to the load.
	if motion != null: motion.retire(); motion = null
	return {"ok":true}

## ITEM binds this requester to the player's inventory. Only ECON can
## supply a current service quote or consume the resulting delivery.
func money_revision() -> int: return lifecycle().travel.fare.revision
func money_quote(request: Dictionary) -> Dictionary: return lifecycle().travel.fare.quote(self,request)
func money_complete(result: Dictionary) -> Dictionary: return lifecycle().travel.fare.complete(self,result)

func collection_now() -> int: return int(lifecycle().calendar.query().get("timestamp",-1))
func collection_revision() -> int: return lifecycle().items.definitions.content_ticket()+1
func collection_admission_context_only(_request: Dictionary) -> bool:
	# Stock admission does not inspect rows. Custom subclasses keep the
	# complete before/after contract unless they explicitly opt in.
	return get_script().resource_path in ["res://scripts/session/native_local_provider.gd","res://scripts/session/m2_entry_provider.gd"]
func collection_admit(_request: Dictionary) -> Dictionary: return {"ok":true} # ITEM enforces ordinary custody/stack rules.
func collection_state(_request: Dictionary) -> Dictionary: return unavailable("Custom item state requires its owner.")
func collection_intake(_request: Dictionary) -> Dictionary: return unavailable("New intake is not a native restoration operation.")
func item_capacity_context(request: Dictionary) -> Dictionary:
	var core := lifecycle()
	var actor: String = core.player_actor
	# Covered fresh construction precedes CORE publishing its player service.
	# Only ITEM's current original declaration supplies that actor in this phase.
	if core.items.fresh_inventory_current(request.get("session","")):
		actor = core.items.fresh_inventory_actor(self,request.session)
	if request.get("session") != core.snapshot().session or request.get("context") != actor or request.get("binding") != core.items.carried_encounter_binding(actor) or not core.world.unclaimed_physical_context(request.session).ok or not core.items.ordinary_encounter_state(request.session).ok or not core.actors.encounter_capabilities(request.session,actor).ok: return unavailable("Actual unclaimed no-effects carried context required.")
	return {"ok":true,"revision":core.items.definitions.content_ticket(),"modifiers":[],"wagon":{}}
func equipment_prepare(request: Dictionary) -> Dictionary:
	if lifecycle().items.fresh_inventory_current(request.get("session","")) and request.get("action") == "equip" and request.get("incoming",{}).get("kind") == "clothing" and request.get("hand_role") == "none" and request.get("outgoing") == []:
		# The entry-owned shirt and pants leave both hands untouched.
		var zero := {"outgoing_ms":0,"incoming_ms":0}
		return {"ok":true,"contract":"equipment-transition-v1","timing":{"left":zero,"right":zero},"provenance":"Starting attire"}
	# COMBAT already owns per-hand timing from the selected weapon profiles.
	# Revalidate its pure plan; never substitute historical fixture durations.
	var plan: Dictionary = lifecycle().player_combat.equipment_prepare(request)
	if not plan.ok or not preload("res://scripts/data/actor_input_formats.gd").equal_input(plan,request.get("player_preparation",{})): return unavailable("Current COMBAT equipment timing is required.")
	return {"ok":true,"contract":"equipment-transition-v1","timing":plan.timing,"provenance":"Actual selected COMBAT per-hand equipment preparation"}
func equipment_complete(request: Dictionary) -> Dictionary:
	var core := lifecycle()
	var retained: Dictionary = core.items.equipment._receipts.get(request.get("operation"),{})
	return {"ok":true} if request.get("session") == core.snapshot().session and request.get("phase") == "complete" and retained.get("transition") == request else unavailable("An actual retained ITEM transition is required.")
func condition_prepare(_request: Dictionary) -> Dictionary: return unavailable("Condition changes require their qualified participant.")
func condition_phase(_request: Dictionary) -> Dictionary: return unavailable("No condition change was admitted.")

func _actor(request: Dictionary) -> Dictionary:
	var core := lifecycle()
	if request.get("session") != core.snapshot().session or not core.snapshot().ready or core.busy(): return unavailable("Current ready native actor required.")
	return core.actors.ground_capabilities(request.session,request.get("actor",""))
func physical_restrictions(request: Dictionary) -> Dictionary:
	var actor := _actor(request)
	if not actor.ok: return actor
	var proof: Dictionary = lifecycle().actors.encounter_capabilities(request.session,request.actor)
	if not proof.ok: return proof
	return {"ok":true,"paralyzed":lifecycle().timed_effects.statuses(request.actor).paralyzed,"disabled":not actor.voluntary_allowed and not (request.get("resource_target_continuation",false) and proof.fatigue_only_disabled),"interrupt":false,"provenance":"Actual CHAR voluntary state and exact admitted resource target continuation"}
func player_attack_restrictions(request: Dictionary) -> Dictionary:
	var actor := _actor(request)
	if not actor.ok: return actor
	var proof: Dictionary = lifecycle().actors.encounter_capabilities(request.session,request.actor)
	if not proof.ok: return proof
	return {"ok":true,"paralyzed":false,"climbing":_shell.get_ref().ground.climbing.active(),"casting":lifecycle().casting.casting(request.actor),"ready_spell":lifecycle().casting.readied(request.actor),"disabled":not actor.voluntary_allowed,"provenance":"Qualified no-effects local native profile; actual CHAR/MOVE/MAGIC state"}
func player_abort_ready_spell(request: Dictionary) -> Dictionary: return lifecycle().casting.cancel(request.get("session",""),request.get("actor",""),lifecycle().casting.ready_context(request.get("session",""),request.get("actor","")))
func magic_restrictions(request: Dictionary) -> Dictionary:
	var core := lifecycle()
	var actor: Dictionary = core.actors.encounter_capabilities(request.get("session",""),request.get("actor",""))
	if not actor.ok: return actor
	var vital: Dictionary = core.actors.vital_projection(request.session,request.actor)
	var status: Dictionary = core.timed_effects.statuses(request.actor)
	return {"ok":true,"living":actor.living,"silenced":status.silenced,"paralyzed":status.paralyzed,"climbing":request.actor == core.player_actor and _shell.get_ref().ground != null and _shell.get_ref().ground.climbing.active(),"health":vital.current.health,"provenance":"Actual CHAR/MOVE and supported current MAGIC timed conditions"}
func magic_actor_boundary(request: Dictionary) -> Dictionary:
	var core := lifecycle()
	if request.get("session") != core.snapshot().session: return unavailable("Current caster boundary required.")
	if request.get("actor") == core.player_actor:
		return _shell.get_ref().ground.retry_activity() if _shell.get_ref().ground != null else unavailable("The actual MOVE activity owner is required.")
	return core.actors.encounter_capabilities(request.session,request.get("actor",""))
func prepared_physical_actor_boundaries() -> bool:
	return get_script().resource_path == "res://scripts/session/native_local_provider.gd"
func physical_actor_boundary(request: Dictionary) -> Dictionary:
	# Same actual MOVE owner as casting; this is a distinct COMBAT intake seam.
	var settled := magic_actor_boundary(request)
	return {"ok":true} if settled.get("ok",false) else unavailable(settled.get("reason","Actual performed MOVE settlement remains unfinished."))
func magic_effect_outcome(event: Dictionary) -> Dictionary:
	if not lifecycle().health_effects.outcome_current(event): return unavailable("Current committed health outcome required.")
	return {"ok":true} # No NPC/faction consumer in the empty local profile.
func magic_resource_admit(request: Dictionary) -> Dictionary:
	return lifecycle().resource_consequences.admit(lifecycle().health_effects,request)
func magic_resource_settle(request: Dictionary, result: Dictionary) -> Dictionary:
	return lifecycle().resource_consequences.settle(lifecycle().health_effects,request,result)
func release_magic_effect_outcome(event: Dictionary) -> Dictionary:
	return {"ok":true} if lifecycle().health_effects.outcome_current(event) else unavailable("Current delivered health outcome required.")
func player_attack_marker(_request: Dictionary) -> Dictionary: return unavailable("Actual physical settlement is required.")
func player_attack_contact(_request: Dictionary) -> Dictionary: return unavailable("Actual physical settlement is required.")
