class_name StartupProviderBoundary
extends RefCounted
## DATA access has application lifetime; IMP-005 publication remains independent.
var classic := preload("res://scripts/data/classic_access.gd").new()
var definitions := preload("res://scripts/data/definition_registry.gd").new()
var formulas := preload("res://scripts/rule/formula_registry.gd").new()
var faults: Dictionary = {} # Controlled failure-only fixture seam.
var before_menu := Callable()
var classic_preparations := 0 # Diagnostic count of explicit source preparation requests.
var presentation: RefCounted # Explicitly enabled; legacy compositions keep their inventory.
var preferences: RefCounted
var media: RefCounted
var dungeon_music_data: RefCounted
var spell_cues: RefCounted
var spell_icons: RefCounted
var media_preferences: RefCounted
var local_audio_preferences: RefCounted
var combat_preferences: RefCounted
var world_materials: RefCounted
var view_composition: Node
var _preference_stores: Dictionary = {}
var _prepared_data := {} # Current validated DATA ticket/input identity, until replacement/commit/disposal.
var preparation_timings := {} # Latest call only; diagnostic microseconds, no acceptance budget.
var layouts: RefCounted
var arrivals: RefCounted
var production_m2 := false
var variants: RefCounted
var geography: RefCounted
var creation_art: RefCounted
var inventory_art: RefCounted
var inventory_views := preload("res://scripts/ui/inventory_views.gd").new()
var hud_views := preload("res://scripts/ui/hud_views.gd").new()
var hud_art: RefCounted
var rest_art: RefCounted
var rest_views := preload("res://scripts/ui/rest_views.gd").new()
var status_views := preload("res://scripts/ui/status_views.gd").new()
var character_art: RefCounted
var character_views := preload("res://scripts/ui/character_sheet_views.gd").new()
var magic_data: RefCounted
var spellbook_views := preload("res://scripts/ui/spellbook_views.gd").new()
var quick_use_views := preload("res://scripts/ui/quick_use_views.gd").new()
var spellbook_art: RefCounted
var automap_views := preload("res://scripts/ui/automap_views.gd").new()
var automap_art: RefCounted
var automap_data: RefCounted
var save_publication_text := false # Enabled by ordinary composition before DATA registration.
var item_collection_semantics: RefCounted
var item_equipment: RefCounted
var item_capacity_tender: RefCounted
var item_readables: RefCounted
var physical_data := preload("res://scripts/data/physical_combat.gd").new()
var rest_data := preload("res://scripts/data/rest_policy.gd").new()
var enemy_data := preload("res://scripts/data/enemy_archetypes.gd").new()
var relevance_data := preload("res://scripts/data/npc_relevance.gd").new()
var corpse_data := preload("res://scripts/data/corpses.gd").new()
var feedback_data := preload("res://scripts/data/combat_feedback.gd").new()
var _baseline_setup: Dictionary = {}

func _init(bindings: RefCounted = null) -> void:
	local_audio_preferences = bindings.local_audio_preferences if bindings != null else preload("res://scripts/av/local_audio_preferences.gd").new()
	combat_preferences = bindings.combat_preferences if bindings != null else preload("res://scripts/av/combat_preferences.gd").new()
	world_materials = bindings.world_materials if bindings != null else preload("res://scripts/av/world_materials.gd").new()
	view_composition = bindings.view_composition if bindings != null else preload("res://scripts/av/view_composition.gd").new()
	if bindings != null:
		presentation = bindings.presentation
		media_preferences = bindings.media_preferences
	# Application hooks and numeric DATA policy exist before any candidate/lock.
	_baseline_setup = preload("res://scripts/rule/actor_formulas.gd").new().declare(formulas)
	if _baseline_setup.ok: _baseline_setup = preload("res://scripts/rule/activity_formulas.gd").new().declare(formulas)
	if _baseline_setup.ok: _baseline_setup = formulas.declare_ground_hook(preload("res://scripts/rule/ground_formulas.gd").new().calculate)
	if _baseline_setup.ok: _baseline_setup = formulas.declare_air_hook("move.jump-impulse",preload("res://scripts/rule/air_formulas.gd").new().impulse)
	if _baseline_setup.ok: _baseline_setup = formulas.declare_air_hook("move.landing-damage",preload("res://scripts/rule/air_formulas.gd").new().damage)
	if _baseline_setup.ok: _baseline_setup = preload("res://scripts/rule/trade_price.gd").new().declare(formulas)
	if _baseline_setup.ok: _baseline_setup = preload("res://scripts/rule/item_formulas.gd").new().declare(formulas)
	if _baseline_setup.ok: _baseline_setup = formulas.declare_stealth_hook(preload("res://scripts/rule/stealth_formula.gd").new().calculate)
	if _baseline_setup.ok: _baseline_setup = formulas.declare_climbing_hook(preload("res://scripts/rule/climbing_formula.gd").new().calculate)
	if _baseline_setup.ok: _baseline_setup = formulas.declare_lockpick_hook("loc.lockpick-raw",preload("res://scripts/rule/lockpicking.gd").new().raw)
	if _baseline_setup.ok: _baseline_setup = formulas.declare_lockpick_hook("loc.lockpick-chance",preload("res://scripts/rule/lockpicking.gd").new().chance)
	var player_timing := preload("res://scripts/rule/player_timing.gd").new()
	if _baseline_setup.ok: _baseline_setup = formulas.declare_player_timing_hook("combat.melee-frame",player_timing.melee)
	if _baseline_setup.ok: _baseline_setup = formulas.declare_player_timing_hook("combat.bow-cooldown",player_timing.bow)
	if _baseline_setup.ok: _baseline_setup = preload("res://scripts/rule/physical_adjustments.gd").new().declare(formulas)
	physical_data.include_weapons = false
	if _baseline_setup.ok: _baseline_setup = register_content_adapter(physical_data,"",[])
	if _baseline_setup.ok: _baseline_setup = register_content_adapter(preload("res://scripts/data/player_attacks.gd").new(),"",[])
	if _baseline_setup.ok: _baseline_setup = register_content_adapter(preload("res://scripts/data/archery.gd").new(),"",[])
	if _baseline_setup.ok: _baseline_setup = register_content_adapter(preload("res://scripts/data/sensing_policy.gd").new(),"",[])
	if _baseline_setup.ok: _baseline_setup = register_content_adapter(relevance_data,"",[])
	if _baseline_setup.ok: _baseline_setup = register_content_adapter(preload("res://scripts/data/npc_movement.gd").new(),"",[])
	if _baseline_setup.ok: _baseline_setup = register_content_adapter(preload("res://scripts/data/enemy_attacks.gd").new(),"",[])
	if _baseline_setup.ok: _baseline_setup = register_content_adapter(preload("res://scripts/data/actor_baseline.gd").new(),"",[])
	if _baseline_setup.ok: _baseline_setup = register_content_adapter(enemy_data,"",[])
	if _baseline_setup.ok: _baseline_setup = register_content_adapter(preload("res://scripts/data/enemy_visuals.gd").new(),"",[])
	if _baseline_setup.ok: _baseline_setup = register_content_adapter(preload("res://scripts/data/world_presentation.gd").new(),"",[])
	if _baseline_setup.ok: _baseline_setup = register_content_adapter(preload("res://scripts/data/view_profiles.gd").new(),"",[])
	var hud_data := preload("res://scripts/data/hud_profiles.gd").new()
	hud_data.views = hud_views
	if _baseline_setup.ok: _baseline_setup = register_content_adapter(hud_data,"",[])
	automap_data = preload("res://scripts/data/automap_profile.gd").new(); automap_data.views = automap_views
	if _baseline_setup.ok: _baseline_setup = register_content_adapter(automap_data,"",[])
	if _baseline_setup.ok: _baseline_setup = register_content_adapter(preload("res://scripts/data/local_audio_policy.gd").new(),"",[])
	if _baseline_setup.ok: _baseline_setup = register_content_adapter(preload("res://scripts/data/dungeon_lighting.gd").new(),"",[])
	view_composition.definitions = definitions
	view_composition.classic = classic
	world_materials.definitions = definitions
	world_materials.classic = classic
	if _baseline_setup.ok: _baseline_setup = register_content_adapter(preload("res://scripts/data/interactions.gd").new(),"",[])
	if _baseline_setup.ok: _baseline_setup = register_content_adapter(preload("res://scripts/data/mechanisms.gd").new(classic),"",[])
	if _baseline_setup.ok: _baseline_setup = register_content_adapter(corpse_data,"",[])
	if _baseline_setup.ok: _baseline_setup = register_content_adapter(preload("res://scripts/data/first_person_visuals.gd").new(),"",[])
	if _baseline_setup.ok: _baseline_setup = register_content_adapter(feedback_data,"",[])
	if _baseline_setup.ok: _baseline_setup = register_content_adapter(preload("res://scripts/data/ground_policy.gd").new(),"",[])
	if _baseline_setup.ok: _baseline_setup = register_content_adapter(preload("res://scripts/data/calendar_policy.gd").new(),"",[])
	rest_data.views = rest_views
	if _baseline_setup.ok: _baseline_setup = register_content_adapter(rest_data,"",[])
	var status_data := preload("res://scripts/data/status_profile.gd").new()
	status_data.views = status_views
	if _baseline_setup.ok: _baseline_setup = register_content_adapter(status_data,"",[])
	var character_data := preload("res://scripts/data/character_sheet_profile.gd").new()
	character_data.views = character_views
	if _baseline_setup.ok: _baseline_setup = register_content_adapter(character_data,"",[])
	if _baseline_setup.ok: _baseline_setup = register_content_adapter(preload("res://scripts/data/air_policy.gd").new(),"",[])
	if _baseline_setup.ok: _baseline_setup = register_content_adapter(preload("res://scripts/data/breath_policy.gd").new(),"",[])
	if _baseline_setup.ok: _baseline_setup = register_content_adapter(preload("res://scripts/data/climb_policy.gd").new(),"",[])
	if _baseline_setup.ok: _baseline_setup = register_content_adapter(preload("res://scripts/data/geometry_solidity.gd").new(),"",[])
	if _baseline_setup.ok: _baseline_setup = register_content_adapter(preload("res://scripts/data/movement_feedback_policy.gd").new(),"",[])
	if _baseline_setup.ok: _baseline_setup = register_content_adapter(preload("res://scripts/data/mechanism_policy.gd").new(),"",[])
	if _baseline_setup.ok: _baseline_setup = register_content_adapter(preload("res://scripts/data/save_policy.gd").new(),"",[])

func enable_variant_inputs() -> Dictionary:
	if layouts == null: return {"ok":false,"reason":"Register layout provider before variants."}
	var candidate := preload("res://scripts/data/variant_inputs.gd").new()
	candidate.layouts = layouts
	var registered := register_content_adapter(candidate,"",[])
	if registered.ok: variants = candidate
	return registered

func enable_career_inputs() -> Dictionary:
	var career := preload("res://scripts/data/creation_career.gd").new()
	career.classic = classic
	return register_content_adapter(career,"",[])

func enable_creation() -> Dictionary:
	var registered := register_content_adapter(preload("res://scripts/data/creation_flow.gd").new(),"",[])
	if not registered.ok: return registered
	registered = enable_career_inputs()
	if not registered.ok: return registered
	registered = register_content_adapter(preload("res://scripts/data/creation_starting.gd").new(),"",[])
	if not registered.ok: return registered
	var biography := preload("res://scripts/data/creation_biography.gd").new()
	biography.classic = classic
	registered = register_content_adapter(biography,"",[])
	if not registered.ok: return registered
	registered = register_content_adapter(preload("res://scripts/data/creation_identity.gd").new(),"",[])
	if not registered.ok: return registered
	creation_art = preload("res://scripts/av/creation_art.gd").new()
	return creation_art.declare(self)

func enable_layout_inputs(required_resource_sources: Array = []) -> Dictionary:
	rest_data.include_m2 = production_m2
	enemy_data.include_m2 = production_m2
	relevance_data.include_m2 = production_m2
	corpse_data.include_m2 = production_m2
	feedback_data.include_m2 = production_m2
	var candidate := preload("res://scripts/data/layout_inputs.gd").new()
	if production_m2: candidate = preload("res://scripts/data/m2_layout_inputs.gd").new()
	candidate.classic = classic
	candidate.resource_sources = required_resource_sources.duplicate(true)
	candidate.media = media
	var registered := register_content_adapter(candidate,"",[])
	if registered.ok: layouts = candidate
	if registered.ok and production_m2:
		arrivals = preload("res://scripts/data/dungeon_crossings.gd").new()
		arrivals.media = media
		registered = register_content_adapter(arrivals,"",[])
		if registered.ok: registered = register_content_adapter(preload("res://scripts/data/origin_policy.gd").new(),"",[])
		if registered.ok: registered = register_content_adapter(preload("res://scripts/data/terrain_inputs.gd").new(),"",[])
	return registered

func enable_geography_inputs() -> Dictionary:
	var candidate := preload("res://scripts/data/geography_inputs.gd").new()
	candidate.classic = classic
	var registered := register_content_adapter(candidate,"",[])
	if registered.ok:
		geography = candidate
		registered = register_content_adapter(preload("res://scripts/data/holiday_definitions.gd").new(),"",[])
	return registered

func enable_faction_quest_inputs() -> Dictionary:
	return register_content_adapter(preload("res://scripts/data/faction_quest_inputs.gd").new(),"",[])

func enable_item_spell_inputs() -> Dictionary:
	var candidate := preload("res://scripts/data/item_spell_inputs.gd").new()
	candidate.classic = classic
	return register_content_adapter(candidate,"",[])

func enable_magic_selection() -> Dictionary:
	spell_icons = preload("res://scripts/data/spell_icons.gd").new(); spell_icons.media = media
	var icon_registration := register_content_adapter(spell_icons,"",[])
	if not icon_registration.ok: return icon_registration
	magic_data = preload("res://scripts/magic/definitions.gd").new()
	magic_data.enable_health_families()
	var registered := register_content_adapter(magic_data,"",[])
	if not registered.ok: return registered
	var profile := preload("res://scripts/data/spellbook_profile.gd").new()
	registered = register_content_adapter(preload("res://scripts/data/casting_rules.gd").new(),"",[])
	if not registered.ok: return registered
	registered = register_content_adapter(preload("res://scripts/data/health_effect_rules.gd").new(),"",[])
	if not registered.ok: return registered
	registered = register_content_adapter(preload("res://scripts/data/timed_effect_rules.gd").new(),"",[])
	if not registered.ok: return registered
	registered = register_content_adapter(preload("res://scripts/data/counter_rules.gd").new(),"",[])
	if not registered.ok: return registered
	registered = register_content_adapter(preload("res://scripts/data/object_spell_rules.gd").new(),"",[])
	if not registered.ok: return registered
	registered = register_content_adapter(preload("res://scripts/data/attribute_effect_rules.gd").new(),"",[])
	if not registered.ok: return registered
	var conditions := preload("res://scripts/data/condition_rules.gd").new()
	conditions.classic = classic
	registered = register_content_adapter(conditions,"",[])
	if not registered.ok: return registered
	registered = register_content_adapter(preload("res://scripts/data/resource_consequence_rules.gd").new(),"",[])
	if not registered.ok: return registered
	registered = register_content_adapter(preload("res://scripts/data/traversal_motion_rules.gd").new(),"",[])
	if not registered.ok: return registered
	spell_cues = preload("res://scripts/data/spell_presentation.gd").new()
	spell_cues.media = media
	registered = register_content_adapter(spell_cues,"",[])
	if not registered.ok: return registered
	var enemy_casting := preload("res://scripts/data/npc_spellcasting.gd").new()
	enemy_casting.magic_definitions = magic_data
	registered = register_content_adapter(enemy_casting,"",[])
	if not registered.ok: return registered
	profile.views = spellbook_views
	registered = register_content_adapter(profile,"",[])
	if not registered.ok: return registered
	var picker := preload("res://scripts/data/quick_use_profile.gd").new()
	picker.views = quick_use_views
	registered = register_content_adapter(picker,"",[])
	if not registered.ok: return registered
	spellbook_art = preload("res://scripts/av/spellbook_art.gd").new()
	return spellbook_art.declare(self) if media != null else {"ok":true}

func enable_item_templates() -> Dictionary:
	var candidate := preload("res://scripts/data/item_construction.gd").new()
	candidate.classic = classic
	var registered := register_content_adapter(candidate,"",[])
	if registered.ok: physical_data.include_weapons = true
	return registered

func enable_equipment_inputs() -> Dictionary:
	item_equipment = preload("res://scripts/data/item_equipment.gd").new()
	item_equipment.views = inventory_views
	return register_content_adapter(item_equipment,"",[])

func enable_item_construction() -> Dictionary:
	var reading := preload("res://scripts/data/readables.gd").new()
	reading.classic = classic
	reading.media = media
	var books := register_content_adapter(reading,"",[])
	if not books.ok: return books
	item_readables = reading
	var loot_registered := register_content_adapter(preload("res://scripts/data/loot.gd").new(),"",[])
	if not loot_registered.ok: return loot_registered
	var registered := enable_item_templates()
	if not registered.ok: return registered
	item_collection_semantics = preload("res://scripts/data/item_collections.gd").new()
	registered = register_content_adapter(item_collection_semantics,"",[])
	if not registered.ok: return registered
	item_capacity_tender = preload("res://scripts/data/item_capacity_tender.gd").new()
	item_capacity_tender.media = media
	item_capacity_tender.declare_provider("builtin.physical-coins-v1",["custody-v1","intake-v1","quote-v1","valuation-v1"])
	registered = register_content_adapter(item_capacity_tender,"",[])
	if not registered.ok: return registered
	registered = enable_equipment_inputs()
	if not registered.ok: return registered
	inventory_art = preload("res://scripts/av/inventory_art.gd").new()
	return inventory_art.declare(self) if media != null else {"ok":true}

func declare_item_money_provider(id: String, rules: Array) -> Dictionary:
	if item_capacity_tender == null or not definitions.registration_open(): return {"ok":false,"kind":"registration_closed"}
	return item_capacity_tender.declare_provider(id,rules)

func declare_item_collection_semantics(id: String, rules: Array) -> Dictionary:
	if item_collection_semantics == null or not definitions.registration_open(): return {"ok":false,"kind":"registration_closed"}
	return item_collection_semantics.declare_provider(id,rules)

func declare_item_removal_provider(id: String) -> Dictionary:
	if item_equipment == null or not definitions.registration_open(): return {"ok":false,"kind":"registration_closed"}
	return item_equipment.declare_removal_provider(id)

func declare_item_power_provider(id: String) -> Dictionary:
	if item_equipment == null or not definitions.registration_open(): return {"ok":false,"kind":"registration_closed"}
	return item_equipment.declare_power_provider(id)

func stage_inventory_view(provider: String, version: String, factory: Callable) -> Dictionary:
	if not definitions.registration_open(): return {"ok":false,"kind":"registration_closed"}
	return inventory_views.stage(provider,version,factory)

func stage_hud_view(provider: String, version: String, factory: Callable) -> Dictionary:
	if not definitions.registration_open(): return {"ok":false,"kind":"registration_closed"}
	return hud_views.stage(provider,version,factory)

func stage_automap_view(provider: String, version: String, factory: Callable) -> Dictionary:
	if not definitions.registration_open(): return {"ok":false,"kind":"registration_closed"}
	return automap_views.stage(provider,version,factory)

func enable_actor_inputs() -> Dictionary:
	var candidate := preload("res://scripts/data/actor_inputs.gd").new()
	candidate.classic = classic
	return register_content_adapter(candidate,"",[])

func enable_media_replacements() -> Dictionary:
	var candidate := preload("res://scripts/data/media_replacements.gd").new()
	var registered := register_content_adapter(candidate,"",[])
	if registered.ok:
		media = candidate
		automap_data.media = candidate
		automap_art = preload("res://scripts/av/automap_art.gd").new()
		var automap_registered: Dictionary = automap_art.declare(self)
		if not automap_registered.ok: return automap_registered
		if spell_cues != null: spell_cues.media = candidate
		if spell_icons != null: spell_icons.media = candidate
		if item_readables != null: item_readables.media = candidate
		if layouts != null: layouts.media = candidate
		if arrivals != null: arrivals.media = candidate
		if media_preferences == null: media_preferences = preload("res://scripts/av/media_preferences.gd").new()
		media_preferences.media = candidate
		hud_art = preload("res://scripts/av/hud_art.gd").new()
		rest_art = preload("res://scripts/av/rest_art.gd").new()
		var rest_registered: Dictionary = rest_art.declare(self)
		if not rest_registered.ok: return rest_registered
		character_art = preload("res://scripts/av/character_art.gd").new()
		var character_registered: Dictionary = character_art.declare(self)
		if not character_registered.ok: return character_registered
		if spellbook_art != null:
			var spellbook_registered: Dictionary = spellbook_art.declare(self)
			if not spellbook_registered.ok: return spellbook_registered
		var hud_registered: Dictionary = hud_art.declare(self)
		if not hud_registered.ok: return hud_registered
		if inventory_art != null:
			if item_capacity_tender != null: item_capacity_tender.media = media
			var art_registered: Dictionary = inventory_art.declare(self)
			if not art_registered.ok: return art_registered
	return registered

func enable_dungeon_music() -> Dictionary:
	var candidate := preload("res://scripts/data/dungeon_music_policy.gd").new()
	candidate.media = media
	var checked := candidate.declare_targets(classic)
	if not checked.ok: return checked
	checked = register_content_adapter(candidate,"",[])
	if checked.ok:
		dungeon_music_data = candidate
		classic.enable_optional_dungeon_score()
	return checked

func enable_classic_media(required_sources: Array) -> bool:
	# Required sources are an explicit consumer declaration, never directory discovery.
	# Startup and death have separate optional readers after publication.
	return classic.register_adapter("classic-media-v1",required_sources) and classic.enable_capability("classic-media-v1")

func enable_mod_preferences() -> Dictionary:
	var registered := register_content_adapter(preload("res://scripts/mod/preference_definitions.gd").new(), "", [])
	if registered.ok:
		preferences = preload("res://scripts/mod/preferences.gd").new()
	return registered

func enable_locale_fonts() -> Dictionary:
	var registered := register_content_adapter(preload("res://scripts/data/locale_fonts.gd").new(),"",[])
	if registered.ok and presentation == null:
		presentation = preload("res://scripts/session/text_presentation.gd").new()
	return registered

func enable_structured_text() -> bool:
	return classic.register_adapter("classic-text-v1", [{"file":"TEXT.RSC","format":"text-rsc-v1"}]) and classic.enable_capability("classic-text-v1")

func register_bundled_text() -> Dictionary:
	# Catalogs need no classic source; bundled intake also works from an exported PCK.
	var catalog := preload("res://scripts/data/text_catalog.gd").new()
	if rest_art != null: catalog.extra_bundled.append("rest.csv")
	if character_art != null: catalog.extra_bundled.append("character.csv")
	if magic_data != null: catalog.extra_bundled.append_array(["spellbook.csv","quick_use.csv","portable_lights.csv"])
	if creation_art != null: catalog.extra_bundled.append("creation.csv")
	if creation_art != null: catalog.extra_bundled.append("status.csv")
	if item_equipment != null: catalog.extra_bundled.append("weapon_materials.csv")
	if item_equipment != null: catalog.extra_bundled.append("hud.csv")
	if item_capacity_tender != null: catalog.extra_bundled.append("currency.csv")
	if save_publication_text:
		catalog.extra_bundled.append("save_publication.csv")
		catalog.extra_bundled.append("save_slots.csv")
	return register_content_adapter(catalog, "", [])

func uses_definition_pipeline() -> bool:
	return true

func register_content_adapter(adapter: RefCounted, root: String, files: Array) -> Dictionary:
	if classic.ready() or classic.prepared_count() > 0:
		return {"ok": false, "reason": "Content adapters and required classic sources must register before reader preparation."}
	var checked := definitions.validate_adapter(adapter)
	if not checked.ok:
		return checked
	var declaration: Dictionary = adapter.declaration()
	var sources: Array = declaration.get("classic_sources", [])
	if not sources.is_empty():
		var capability: String = "content-" + str(declaration.id)
		if not classic.register_adapter(capability, sources) or not classic.enable_capability(capability):
			return {"ok": false, "reason": "Required classic-source declaration cannot be satisfied by the registered reader contract."}
	return definitions.register_adapter(adapter, root, files)

func prepare_content(mods: RefCounted, reuse_ticket := -1, track_candidate := true, include_resources := true) -> Dictionary:
	var work := begin_preparation(mods)
	if not work.ok: return work
	var content := prepare_data(work, mods, reuse_ticket, track_candidate, include_resources)
	if not content.ok: return content
	content = stage_companions(work, mods, content, include_resources)
	if not content.ok: return content
	return finish_preparation(work, mods, content)

# Registration callbacks and presentation stay on the main thread. The launch
# shell can lend the inactive DATA/MOD owners to one worker between these steps.
func begin_preparation(mods: RefCounted) -> Dictionary:
	var launch_started := Time.get_ticks_usec()
	var previous: Dictionary = _prepared_data; _prepared_data = {}
	preparation_timings = {"reused_data":false}
	if not _baseline_setup.get("ok",false): return _baseline_setup.duplicate(true)
	# DATA owns publication locking. Reject a published rebuild before staging
	# formula candidates or doing any full-catalog preparation.
	var gate: Dictionary = definitions.preparation_gate()
	if not gate.ok: return gate
	var hooks: Dictionary = formulas.prepare(mods)
	# An invalid executable selection cannot be published. Reject it before the
	# expensive full DATA preparation; valid requests still rebuild fresh DATA.
	if not hooks.ok:
		return {"ok":false,"kind":"formula_preflight","source":"formula_hooks","reason":"Repair or explicitly omit invalid formula contributions before entry.","formulas":hooks}
	var inventory: Dictionary = inventory_views.prepare(mods)
	if not inventory.ok: return inventory
	var hud: Dictionary = hud_views.prepare(mods)
	if not hud.ok: return hud
	var rest: Dictionary = rest_views.prepare(mods)
	if not rest.ok: return rest
	var status: Dictionary = status_views.prepare(mods)
	if not status.ok: return status
	var character: Dictionary = character_views.prepare(mods)
	if not character.ok: return character
	var spellbook: Dictionary = spellbook_views.prepare(mods)
	if not spellbook.ok: return spellbook
	var picker: Dictionary = quick_use_views.prepare(mods)
	if not picker.ok: return picker
	var automap: Dictionary = automap_views.prepare(mods)
	if not automap.ok: return automap
	if magic_data != null:
		var magic: Dictionary = magic_data.prepare_providers(mods)
		if not magic.ok: return magic
	return {"ok":true,"previous":previous,"hooks":hooks,"started":launch_started}

func prepare_data(work: Dictionary, mods: RefCounted, reuse_ticket: int, track_candidate: bool, include_resources: bool) -> Dictionary:
	var previous: Dictionary = work.previous
	# Factories above are trusted callbacks: observe inputs after they return.
	var identity_started := Time.get_ticks_usec()
	var inputs: Dictionary = preload("res://scripts/startup/preparation_inputs.gd").new().capture(mods,classic,definitions) if track_candidate else {"ok":false}
	preparation_timings.identity_usec = Time.get_ticks_usec()-identity_started
	preparation_timings.identity_files = inputs.get("files",0)
	preparation_timings.identity_bytes = inputs.get("bytes",0)
	var data_started := Time.get_ticks_usec()
	var reuse: bool = inputs.ok and previous.get("ticket",-1) == reuse_ticket and previous.get("digest","") == inputs.digest and definitions.candidate_current(reuse_ticket,mods)
	var content: Dictionary = definitions.projection(include_resources) if reuse else definitions.prepare(mods,include_resources)
	preparation_timings.reused_data = reuse
	work.data_started = data_started
	work.data_finished = Time.get_ticks_usec()
	work.inputs = inputs
	work.reuse = reuse
	return content

func stage_companions(work: Dictionary, mods: RefCounted, content: Dictionary, include_resources: bool) -> Dictionary:
	var hooks: Dictionary = work.hooks
	var staging_resources: Dictionary = content.get("resources",{})
	if not include_resources and (presentation != null or preferences != null):
		var staging: Dictionary = definitions.candidate_domains(content.ticket,["text.fonts","text.catalogs","mod.preferences"])
		if not staging.ok: return staging
		staging_resources = staging.resources
	if presentation != null:
		var fonts: Dictionary = presentation.prepare(staging_resources,content.ticket)
		if not fonts.ok:
			return fonts
	content.formula_ticket = hooks.ticket
	if media_preferences != null and (media.has_midi_exports() or (media_preferences.settings!=null and not str(media_preferences.settings.effective.get("media/midi_bank","")).is_empty())):
		var bank: Dictionary = media_preferences.capture(content.ticket,false)
		if not bank.ok: return {"ok":false,"kind":bank.kind,"source":"midi-bank","reason":bank.reason}
	if preferences != null:
		var prepared: Dictionary = preferences.prepare(staging_resources, mods.adapter, mods.root.path_join("settings/mod_preferences"))
		if not prepared.ok:
			return prepared
		_preference_stores = prepared.stores
	content.formulas = hooks
	return content

func finish_preparation(work: Dictionary, mods: RefCounted, content: Dictionary) -> Dictionary:
	var inputs: Dictionary = work.inputs
	var reuse: bool = work.reuse
	var launch_started: int = work.started
	var data_started: int = work.data_started
	var data_finished: int = work.data_finished
	if inputs.ok:
		# A source can change during a long validation pass. Only retain reuse
		# eligibility if both sides of the fresh preparation observed the same bytes.
		var stable := true
		if not reuse:
			var verify_started := Time.get_ticks_usec()
			var verified: Dictionary = preload("res://scripts/startup/preparation_inputs.gd").new().capture(mods,classic,definitions)
			preparation_timings.identity_usec += Time.get_ticks_usec()-verify_started
			stable = verified.ok and verified.digest == inputs.digest and definitions.candidate_current(content.ticket,mods)
		if stable: _prepared_data = {"ticket":content.ticket,"digest":inputs.digest}
	preparation_timings.total_usec = Time.get_ticks_usec()-launch_started
	if definitions.profile_launch:
		definitions.timings.provider = {"before_data_usec":data_started-launch_started,"data_usec":data_finished-data_started,"after_data_usec":Time.get_ticks_usec()-data_finished,"total_usec":Time.get_ticks_usec()-launch_started}
	return content

func discard_preparation() -> void:
	_prepared_data.clear()
	_preference_stores = {}
	formulas.discard_candidate()
	definitions.discard_candidate()
	if presentation != null: presentation.discard_staged()

func commit_preferences() -> void:
	_prepared_data.clear()
	if preferences != null:
		preferences.commit(_preference_stores)
		_preference_stores = {}

func check_classic(candidate: String) -> Dictionary:
	classic_preparations += 1
	return classic.prepare(candidate)

func activate_classic(checked: Dictionary) -> Dictionary:
	return classic.activate(checked)

func discard_classic_candidate() -> void:
	classic.discard_prepared()

func dispose() -> void:
	_prepared_data.clear()
	local_audio_preferences.dispose()
	world_materials.dispose()
	if is_instance_valid(view_composition) and not view_composition.is_inside_tree(): view_composition.free()
	before_menu = Callable()
	if creation_art != null: creation_art.dispose()
	if inventory_art != null: inventory_art.dispose()
	if hud_art != null: hud_art.dispose()
	if rest_art != null: rest_art.dispose()
	rest_views.dispose()
	status_views.dispose()
	if character_art != null: character_art.dispose()
	character_views.dispose()
	spellbook_views.dispose()
	quick_use_views.dispose()
	automap_views.dispose()
	if automap_art != null: automap_art.dispose()
	if spellbook_art != null: spellbook_art.dispose()
	if magic_data != null: magic_data.dispose()
	if spell_icons != null: spell_icons.dispose()
	hud_views.dispose()
	inventory_views.dispose()
	if media != null: media.dispose()
	if media_preferences != null: media_preferences.dispose()
	if presentation != null:
		presentation.dispose()
	definitions.dispose()
	formulas.dispose()
	classic.dispose()

func publish_packages(_classic: Dictionary) -> Dictionary:
	return {"ok": false, "source": "packages", "kind": "commit_required", "reason": "Direct publication is unavailable. Prepare definitions with a validated MOD plan and commit through actual menu entry."}

func open_menu() -> Dictionary:
	if before_menu.is_valid():
		before_menu.call()
	if faults.has("menu"):
		return {"ok": false, "reason": "Controlled menu creation failure."}
	return {"ok": true}
