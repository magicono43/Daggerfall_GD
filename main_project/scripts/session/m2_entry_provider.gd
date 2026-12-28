extends "res://scripts/session/native_local_provider.gd"
## Fresh authored M2 entry alongside the existing qualified native-load provider.
## Owners retain facts; this coordinator retains only captured work and receipts.
const Scenario = preload("res://scripts/data/m2_scenarios.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const DungeonLighting = preload("res://scripts/av/dungeon_lighting.gd")
const LightingData = preload("res://scripts/data/dungeon_lighting.gd")
var _entry := {}
var _m2_scope := ""
var _lighting: Node3D
var _light: OmniLight3D
var _fresh_character := ""
var _inventory_services := []
var timings := {}
var _profile_entry := OS.get_cmdline_user_args().has("--profile-launch")

func _mark(stage: String) -> void:
	if _profile_entry:
		timings.stages[stage] = Time.get_ticks_usec()-timings.started_usec

func scenario() -> Dictionary:
	return lifecycle().actors.definitions.query(Scenario.DOMAIN,"catalog",Scenario.ENTRY_KEY)
func selection(route: Variant = "", outfit: Variant = "", advancement: Variant = "") -> Dictionary:
	if advancement != "" and advancement not in preload("res://scripts/rule/progression.gd").MODES: return {}
	if not route is String or not outfit is String: return {}
	var read := scenario()
	if not read.ok: return {}
	if route.is_empty(): route = read.record.value.route
	if route != read.record.value.route and not read.record.value.get("review_routes",[]).any(func(r: Dictionary): return r.id == route): return {}
	if not outfit.is_empty() and Scenario.possessions(read.record.value,outfit).is_empty(): return {}
	return {"schema":"m2-scenario-selection-v1","key":Scenario.ENTRY_KEY,"content":lifecycle().actors.definitions.content_ticket(),"definition":Hash.digest(read.record),"route":route,"outfit":outfit,"advancement":read.record.value.actor.policy.mode if advancement == "" else advancement}
## Only the composed executor may request the declared, no-spell-cost route.
func quest_transfer(owner: RefCounted, op: Dictionary) -> Dictionary:
	var c: RefCounted = lifecycle()
	if c.provider!=self or owner!=c.quests or owner._operation!=op or not owner._busy: return {}
	return c.world.crossing.scripted(self,op)

func fresh_active() -> bool: return not _m2_scope.is_empty() and _m2_scope == lifecycle().snapshot().session
func _current(ticket: Dictionary, phase: String) -> bool:
	return lifecycle().provider == self and lifecycle().ticket() == ticket and lifecycle().snapshot().phase == phase
func _start_text(key: String, fallback: String) -> String:
	var shell: RefCounted = _shell.get_ref()
	var presentation: RefCounted = shell.host.controller.providers.get("presentation")
	var locale: String = presentation.locale if presentation != null else "en"
	return preload("res://scripts/save/presentation.gd").text(lifecycle().actors.definitions,locale,"creation."+key,fallback,{},"settings")

func _prepare_created(ticket: Dictionary, intent: Dictionary) -> Dictionary:
	var core := lifecycle()
	if intent.mode != "new" or not core.creation.authentic(intent,core.actors.definitions):
		return unavailable("This creation submission has changed. Return to the overview or restart.")
	var selected: Dictionary = intent.selection.creation
	var opening := preload("res://scripts/quest/opening.gd").prepare(core.actors.definitions,selected.start.in_dungeon)
	if not opening.ok: return unavailable(opening.reason)
	var site := scenario()
	var table: Dictionary = core.actors.definitions.query(Scenario.DOMAIN,"catalog",Scenario.Grants.KEY)
	if not site.ok or not table.ok: return unavailable("Privateer's Hold or the starting grants are unavailable.")
	var v := Scenario.created_site(site.record.value)
	var entrance := {}
	if not selected.start.in_dungeon:
		if not v.requirements.get("population",false):
			return unavailable(_start_text("visit_required","Restore the starting dungeon's population profile."))
		var found: Dictionary = core.world.routes().opening(v.location,v.layout)
		if not found.ok: return unavailable(_start_text("entrance_required",found.reason))
		entrance = found.route
		var travel: Dictionary = core.actors.definitions.point_query("world.arrivals",{"op":"travel","host":entrance.exterior})
		var climate: Dictionary = core.actors.definitions.point_query("geography.inputs",{"op":"travel","pixel":[int(entrance.pixel[0]),int(entrance.pixel[1])]})
		if not travel.ok or not climate.ok or not travel.policy.groups.has(climate.category):
			return unavailable(_start_text("climate_required","Privateer's Hold needs a supported outdoor climate."))
	var player := preload("res://scripts/char/created_player.gd").capture(selected)
	var started := Time.get_ticks_usec()
	var plan := plan_grants(selected,player,table.record.value)
	if not plan.ok: return plan
	if not _current(ticket,"preflight"): return unavailable("Entry operation changed.")
	_entry = {"ticket":ticket.duplicate(true),"scenario":v,"route":v.route,"started":started,
		"player":player,"opening":opening,"kit":plan.kit,"grants":plan.grants,"identity":Scenario.created_identity(site.record,selected.start.in_dungeon),"awaiting_intro":true}
	if not entrance.is_empty():
		_entry.entrance = entrance
		_entry.route = entrance.arrival
	timings = {"started_usec":started,"stages":{}}
	_mark("created_plan")
	if creation_video.is_valid(): return creation_video.call(ticket,intent,_resume_created)
	_resume_created(ticket)
	return {"pending":true}

func plan_grants(selected: Dictionary, player: Dictionary, table: Dictionary) -> Dictionary:
	var core := lifecycle()
	var plan := preload("res://scripts/item/starting_inventory.gd").prepare(core.items,selected,player,table)
	if not plan.ok: return plan
	var spells := []
	var custom: Dictionary = player.choices.custom_career
	if custom.is_empty() or (custom.tiers.primary+custom.tiers.major).any(func(skill: String): return skill in table.magic_skills):
		for id: String in table[player.career].spells:
			var read: Dictionary = core.magic.definition(id)
			if not read.ok: return unavailable("Required starting spell unavailable: "+id+". "+str(read.get("reason","")))
			spells.append({"spell":id,"protected":false,"source":"ph-created-grants"})
	return {"ok":true,"kit":plan.kit,"grants":spells}

func _resume_created(ticket: Dictionary) -> void:
	if not _current(ticket,"preflight") or _entry.get("ticket") != ticket or not _entry.get("awaiting_intro",false): return
	_entry.erase("awaiting_intro")
	_mark("intro_released")
	call_deferred("_prepare_m2",ticket.duplicate(true))

func accounts_current(ticket: Dictionary, character: String) -> bool:
	return _current(ticket,"initializing") and _entry.get("grants_complete",false) and _fresh_character==character and lifecycle().layout_operation_owns(_entry.ticket)

func starting_inventory_current(ticket: Dictionary, kit: Dictionary) -> bool:
	return _current(ticket,"initializing") and _entry.get("kit") == kit and lifecycle().layout_operation_owns(_entry.ticket)

func prepare(ticket: Dictionary, intent: Dictionary) -> Dictionary:
	if intent.get("selection",{}).has("creation"): return _prepare_created(ticket,intent)
	if intent.get("selection",{}).get("schema") != "m2-scenario-selection-v1": return super.prepare(ticket,intent)
	if intent.mode != "new" or intent.selection != selection(intent.selection.get("route",""),intent.selection.get("outfit",""),intent.selection.get("advancement","")): return unavailable("The selected scenario, outfit or review route is missing or changed. Return to title and select again.")
	_entry = {"ticket":ticket.duplicate(true),"scenario":scenario().record.value.duplicate(true),"route":intent.selection.route,"outfit":intent.selection.outfit,"started":Time.get_ticks_usec()}
	_entry.scenario.actor.policy.mode = intent.selection.advancement
	timings = {"started_usec":_entry.started,"stages":{}}
	call_deferred("_prepare_m2",ticket.duplicate(true))
	return {"pending":true}
func _prepare_m2(ticket: Dictionary) -> void:
	if not _current(ticket,"preflight") or _entry.get("ticket") != ticket: return
	var shell: RefCounted = _shell.get_ref()
	if _entry.has("entrance") and DisplayServer.get_name() != "headless":
		# Exterior staging can finish synchronously. Present CORE's loading
		# cover and service Cancel before building the terrain and collision.
		await RenderingServer.frame_post_draw
		if _entry.get("ticket") != ticket or not _current(ticket,"preflight"): return
		await shell.host.get_tree().process_frame
		if _entry.get("ticket") != ticket or not _current(ticket,"preflight"): return
	var v: Dictionary = _entry.scenario
	if _entry.has("player"):
		var core := lifecycle()
		if not core.creation.authentic(core.last_intent,core.actors.definitions) or _entry.opening.registry!=core.actors.definitions or _entry.opening.version!=core.actors.definitions.content_ticket() or _entry.opening.inside!=core.last_intent.selection.creation.start.in_dungeon:
			core.complete_preflight(ticket,unavailable("The submitted character has changed. Restart creation."))
			return
	var ui: Dictionary = shell.validate_native_ui()
	if not ui.ok: lifecycle().complete_preflight(ticket,ui); return
	var request := {"id":ticket.id,"requester":"CORE-m2-entry","session":ticket.scope,"core_ticket":ticket.duplicate(true),"content_ticket":lifecycle().actors.definitions.content_ticket(),"preparation":"authored-dungeon-entry-v1","layout":v.layout,"arrival":{"route":_entry.route,"kind":"opening" if _entry.route == v.route else "general","doorway":""}}
	if _entry.has("entrance"):
		request.layout = _entry.entrance.exterior
		request.area = {"kind":"exterior"}
		request.arrival = {"kind":"doorway","route":_entry.route,"doorway":_entry.entrance.doorway}
		request.preparation = "fresh-exterior-v1"
	var result: Dictionary = shell.dungeon_assembly.begin(request)
	var layout: Dictionary = result.get("ticket",{})
	_mark("layout_begin")
	while result.get("kind") == "staging":
		if not _current(ticket,"preflight"): return
		result = shell.dungeon_assembly.step(layout)
		if result.get("kind") == "staging": await shell.host.get_tree().process_frame
	if result.get("kind") == "staged": result = await shell.dungeon_assembly.finish(layout)
	if not _current(ticket,"preflight"): return
	if not result.get("collision_ready",false):
		lifecycle().complete_preflight(ticket,result); return
	_entry.layout = result.ticket.duplicate(true)
	_mark("collision")
	if _entry.has("entrance"):
		result = _check_entrance(shell)
	else:
		result = prepare_visit(_entry.layout,v,_mark)
	if not result.ok:
		lifecycle().complete_preflight(ticket,result); return
	var appearance: RefCounted = result.get("appearance")
	for opponent: Dictionary in ([] if _entry.has("entrance") else v.requirements.opponents):
		var slot: Dictionary = lifecycle().actors.definitions.query("npc.archetypes","catalog",opponent.slot)
		var archetype: Dictionary = lifecycle().actors.definitions.query("npc.archetypes","catalog",opponent.archetype)
		if not slot.ok or not archetype.ok or not shell.dungeon_assembly.binding(_entry.layout,slot.record.value.placement,slot.record.value.record).get("ok",false):
			lifecycle().complete_preflight(ticket,unavailable("Required authored opponent slot binding unavailable.")); return
		var art: Dictionary = appearance.profile(archetype.record.value.get("visual","none"))
		if not art.ok:
			lifecycle().complete_preflight(ticket,unavailable("Required opponent appearance unavailable.")); return
	# Required early context comes from declared inputs, never a rendered mesh.
	_mark("appearance")
	if _profile_entry and appearance != null: timings.preflight_images = appearance.decodes
	var input: Dictionary = shell.dungeon_assembly.layouts.location_inputs(shell.dungeon_assembly.registry,request.layout)
	if input.ok and input.data.location != v.location: input = unavailable("The starting layout belongs to a different site.")
	if not input.ok:
		lifecycle().complete_preflight(ticket,input); return
	_entry.definition = Hash.digest(input.data)
	if _entry.has("player") and not lifecycle().creation.authentic(lifecycle().last_intent,lifecycle().actors.definitions):
		lifecycle().complete_preflight(ticket,unavailable("The character or content changed during loading.")); return
	timings.merge({"preparation_usec":Time.get_ticks_usec()-int(_entry.started),"layout_serial":layout.serial,"content":request.content_ticket})
	lifecycle().complete_preflight(ticket,{"ok":true,"scenario":v.duplicate(true),"layout":_entry.layout.duplicate(true),"appearance":appearance})

func _check_entrance(shell: RefCounted) -> Dictionary:
	var loc: Node = shell.dungeon_assembly
	var route: Dictionary = _entry.entrance
	var binding: Dictionary = loc.traversal_binding(_entry.layout,route.doorway)
	var candidate: Dictionary = loc.marker_candidate(_entry.layout,route.arrival)
	if not binding.ok or binding.route != route or not candidate.ok or candidate.doorway != route.doorway or candidate.forward != binding.normal:
		return unavailable(_start_text("entrance_changed","Restore the matching entrance and return markers."))
	if not preload("res://scripts/world/arrival_routes.gd").geography(route,candidate.position).ok:
		return unavailable("The entrance is outside the supported floor.")
	return {"ok":true,"candidate":candidate}

func _prepare_outside(ticket: Dictionary, shell: RefCounted) -> Dictionary:
	var core := lifecycle()
	var result := _check_entrance(shell)
	if not result.ok: return result
	var point: Vector3 = result.candidate.position
	var generation: int = core.world.spatial.generation()
	var areas: RefCounted = core.world.residency
	if _profile_entry and areas._window != null:
		areas._window.metrics = {"initial":areas._window._slots.size()}
	var deadline := Time.get_ticks_msec()+preload("res://scripts/world/exterior_residency.gd").TIMEOUT_MS
	while _current(ticket,"initializing") and areas == core.world.residency and generation == core.world.spatial.generation():
		if Time.get_ticks_msec() >= deadline: return unavailable(_start_text("terrain_timeout","Starting terrain took too long to load. Please retry."))
		result = areas.destination(point,5.0)
		if not result.ok or not result.pending: return result
		await shell.host.get_tree().physics_frame
	return unavailable("Starting terrain assignment changed.")

## Identical LOC/ITEM/NPC/AV qualification on a gated fresh entry and on
## a return. This read grants no actor, inventory, magic or visit authority.
func prepare_visit(layout: Dictionary, scenario_value: Dictionary, mark := Callable()) -> Dictionary:
	var c := lifecycle()
	var result: Dictionary = c.world.treasure.preflight(layout)
	if mark.is_valid(): mark.call("treasure_check")
	if not result.ok: return result
	var appearance: RefCounted
	var resident: RefCounted
	var requirements: Dictionary = scenario_value.requirements
	if requirements.get("population",false) or not requirements.opponents.is_empty():
		var resources: RefCounted = _shell.get_ref().enemy_visuals.resources
		appearance = resources.preparation()
		# Only a return may borrow live textures. The detached candidate
		# still resolves each DATA winner and rechecks non-pinned providers.
		var operation: Dictionary = layout.request.core_ticket
		if c.crossing_current(operation) and c.world.visit.preparing_return(operation,layout):
			resident = resources
	if requirements.get("population",false):
		var level: int = c.world.visit.prepared_level(layout.request.core_ticket) if resident != null else int(scenario_value.actor.level)
		result = c.world.population.preflight(layout,level)
		if mark.is_valid(): mark.call("population_check")
		if not result.ok: return result
		for visual: String in result.visuals:
			var art: Dictionary = appearance.profile(visual,resident)
			if not art.ok: return unavailable("Required population appearance unavailable: "+visual)
	return {"ok":true,"appearance":appearance}

func visit_requester(slots: Array, population: bool) -> Dictionary:
	return {"role":"m2-authored-opponents","owner":"LOC","lifetime":"session","ready":true,"required":true,"provider":self,"enemy_contexts":{"dungeon-population" if population else "m2-opening":slots}}

func announce_visit(ticket: Dictionary, appearance: RefCounted) -> void:
	if not lifecycle().crossing_current(ticket): return
	var shell: RefCounted = _shell.get_ref()
	if is_instance_valid(shell.enemy_visuals):
		shell.enemy_visuals.synchronize(ticket,appearance)
		shell.enemy_visuals.render()

func initialize_baseline(ticket: Dictionary) -> Dictionary:
	if not _entry.has("player") and lifecycle().last_intent.get("selection",{}).get("schema") != "m2-scenario-selection-v1": return super.initialize_baseline(ticket)
	if _entry.is_empty() or not _current(ticket,"baseline") or not lifecycle().layout_operation_owns(_entry.ticket): return unavailable("Captured fresh scenario required.")
	var core := lifecycle()
	var now: Dictionary = core.calendar.fresh_actor_clock(ticket)
	if not now.ok: return now
	var captured: Dictionary = _entry.player if _entry.has("player") else Scenario.captured_actor(_entry.scenario)
	var actor: Dictionary = core.actors.fresh(ticket.scope,ticket,captured,now.clock,[],core.calendar.query().timestamp)
	_mark("player")
	if not actor.ok: return actor
	if _entry.has("player"):
		var selected: Dictionary = core.last_intent.selection.creation
		var effects := preload("res://scripts/char/created_player.gd").faction_effects(selected)
		var standing: Dictionary = core.factions.initialize_created(self,ticket,captured.choices,effects)
		if not standing.ok: return standing
	return {"ok":true,"services":[core.actors.service_binding(ticket.scope)]}

func initialize(ticket: Dictionary, prepared: Dictionary) -> Dictionary:
	if prepared.get("scenario") != _entry.get("scenario") or prepared.get("layout") != _entry.get("layout"): return unavailable("Captured fresh entry changed.")
	call_deferred("_initialize_m2",ticket.duplicate(true),prepared.appearance)
	return {"pending":true}
func magic_effect_outcome(event: Dictionary) -> Dictionary:
	return encounter.magic_effect_outcome(event) if encounter != null else super.magic_effect_outcome(event)
func release_magic_effect_outcome(event: Dictionary) -> Dictionary:
	return encounter.release_magic_effect_outcome(event) if encounter != null else super.release_magic_effect_outcome(event)

func _initialize_visit_actors(core: RefCounted, ticket: Dictionary, v: Dictionary) -> Dictionary:
	var result := {"ok":true}
	var population: bool = v.requirements.get("population",false)
	var slots := []
	if population:
		result = core.world.population.begin(self,ticket,v.actor.actor)
		_mark("population_begin")
		if not result.ok: return result
		slots = result.slots
	else:
		for opponent: Dictionary in v.requirements.opponents: slots.append(opponent.slot)
	var requester := visit_requester(slots,population)
	result = core.initialize_enemy_entry(self,ticket,[requester],v.actor.actor)
	_mark("enemies_begin")
	if result.ok and population: result = core.world.population.initialize(self,ticket)
	_mark("enemies_ready")
	if result.ok and not population:
		for opponent: Dictionary in v.requirements.opponents:
			result = core.enemies.request(self,{"session":ticket.scope,"operation":"authored-"+Hash.digest(opponent),"context":"m2-opening","slot":opponent.slot,"archetype":opponent.archetype,"layout_ticket":_entry.layout.duplicate(true)})
			if not result.get("activated",false): break
	if result.ok: _inventory_services.append(requester)
	return result

func _initialize_m2(ticket: Dictionary, appearance: RefCounted) -> void:
	if not _current(ticket,"initializing"): return
	var core := lifecycle()
	if not core.magic.initialized(ticket.scope,_entry.scenario.actor.actor):
		var learned: Dictionary = core.magic.initialize(self,ticket,_entry.scenario.actor.actor,_entry.grants if _entry.has("player") else _entry.scenario.get("magic",{}).get("grants",[]))
		if not learned.ok: core.complete_readiness(ticket,learned); return
	var shell: RefCounted = _shell.get_ref()
	var v: Dictionary = _entry.scenario
	var outside := _entry.has("entrance")
	var result: Dictionary = shell.dungeon_assembly.activate(_entry.layout)
	_mark("activation")
	if result.ok:
		await shell.host.get_tree().physics_frame
		if not _current(ticket,"initializing"): return
		var state := {"schema":core.world.FRESH_DUNGEON,"layout":v.layout,"location":v.location,"definition":_entry.definition,"area":{"kind":"dungeon"},"visit":{"id":"m2-visit-"+ticket.scope,"entered_ms":core.calendar.query().timestamp,"reset_due_after_departure":false,"reset_eligible_ms":0},"weather":core.climate.initial(core.calendar.query().timestamp),"access":{"revision":1,"permitted":true,"barriers":[]},"ownership":{"revision":1,"claims":[]},"knowledge":{"discovered":true,"label":"Privateer's Hold — M2 opening block","map_records":[]},"variants":[],"claims":[]}
		state["scenario"] = _entry.identity if _entry.has("player") else Scenario.native_identity(scenario().record,_entry.outfit)
		# Preserve named survey legs. Real visits retain the published site
		# label across both layouts, independent of opening and return markers.
		var status: Dictionary = core.actors.definitions.query("ui.status","profiles","default")
		var site_label: String = status.record.value.locations.get(v.location,{}).get("name",v.label) if status.ok else v.label
		state.knowledge.label = site_label if outside or _entry.route == v.route else site_label+" — geometry review / "+str(_entry.route)
		if outside:
			var r: Dictionary = _entry.entrance
			state.schema = core.world.FRESH_EXTERIOR
			state.area = {"kind":"exterior"}
			state.layout = r.exterior
			state.visit.id = "outside-"+r.version
			state["traversal"] = {"version":r.version,"doorway":r.doorway,"dungeon":r.dungeon,"exterior":r.exterior,"serial":0}
		result = core.world.initialize_fresh(self,ticket,state,_entry.layout)
		if result.ok and outside:
			result = await _prepare_outside(ticket,shell)
			if not _current(ticket,"initializing"): return
			if _profile_entry and core.world.residency._window != null:
				timings.terrain_entry = core.world.residency._window.metrics.duplicate()
				core.world.residency._window.metrics.clear()
			_mark("terrain")
		_mark("world")
	if result.ok:
		var candidate: Dictionary = shell.dungeon_assembly.marker_candidate(_entry.layout,_entry.route)
		var physical := {"intent":"doorway","mode":"standing","transport":"foot","effects":[],"fall_history":{},"velocity":Vector3.ZERO,"posture":"standing"}
		var checked: Dictionary = shell.placement.validate(candidate,physical)
		if checked.kind not in ["exact","corrected"]:
			result = unavailable(_start_text("blocked","Starting position is blocked. Check the location and retry."))
			result.placement = checked.duplicate(true)
		elif outside and not preload("res://scripts/world/arrival_routes.gd").geography(_entry.entrance,checked.position).ok:
			result = unavailable("The entrance landing left its floor.")
		else:
			result = shell.placement.commit(candidate,checked,core.world.entry_access)
		if result.get("placement_committed",false):
			var frame: Dictionary = core.world.spatial.initialize(ticket.scope)
			if not frame.ok: result = frame
		_mark("placement")
	if result.get("placement_committed",false):
		# No yield or early return before the matching join, including failures.
		if not outside:
			core.automap.begin_fresh_index(self,ticket,_entry.layout)
			_mark("map_begin")
		motion = preload("res://scripts/session/native_local_motion.gd").new(core,shell)
		result = motion.bind(ticket.scope,v.actor.actor)
		if result.ok: result = shell.ground.bind(ticket.scope,v.actor.actor,motion,motion.traits,motion)
		if result.ok:
			result = core.actors.save_characters.allocate(self,ticket)
			_mark("character")
			if result.ok:
				_fresh_character = result.character
				result = core.world.discovery.begin(self,ticket,_fresh_character)
				_mark("discovery")
		if result.ok:
			var declaration := {"id":v.actor.actor,"custody":"m2-player","pool":[],"worn":false,"copy":false,"collections":{"provider":"builtin.ordinary-v1","types":[]},"equipment":{"contract":"equipment-transition-v1","actor":v.actor.actor,"layout":"stock","provider":"builtin.walking-inventory-v1"}}
			var kit: Dictionary = _entry.kit if _entry.has("player") else Scenario.possessions(v,_entry.outfit)
			if not kit.is_empty(): declaration.pool = preload("res://scripts/data/slice_item_kit.gd").pool(kit)
			if v.requirements.has("combat"):
				declaration.capacity = core.items.carried_encounter_binding(v.actor.actor)
				declaration.money = core.items.money.travel_binding(core.items.definitions)
			result = core.items.initialize_fresh_inventory(self,ticket,declaration,kit)
			if not result.ok and _entry.has("player"):
				result = result.duplicate(true)
				result.reason = "Could not prepare starting items. "+str(result.get("reason",result.get("kind","")))
			_mark("inventory")
			if result.ok:
				_inventory_services = result.services
				result = shell.bind_inventory(self,result.view)
				if result.ok: result = core.items.release_fresh_inventory(self,ticket)
		if result.ok:
			_entry.grants_complete = true
			_mark("inventory_bound")
			result = core.economy.initialize(self,ticket,_fresh_character)
			_mark("economy")
		if result.ok and v.requirements.has("combat") and (not v.requirements.opponents.is_empty() or v.requirements.get("population",false)):
			# Keep player combat and custody services live even before a visit.
			if not outside: result = _initialize_visit_actors(core,ticket,v)
			if result.ok:
				var inventory_service: Dictionary = core.items.fresh_enemy_service(self,ticket)
				if inventory_service.ok: _inventory_services.append(inventory_service.service)
				encounter = preload("res://scripts/session/m2_encounter_facts.gd").new(core,shell)
				result = encounter.bind(ticket.scope,v)
				_mark("encounter")
				if result.ok: _inventory_services.append_array(encounter.services())
		if result.ok and v.requirements.has("combat") and v.requirements.opponents.is_empty() and not v.requirements.get("population",false):
			_inventory_services.append(door_combat_service(v.actor.actor,v.requirements.combat))
			_inventory_services.append(core.actors.physical_prevention_service())
		if result.ok and not outside:
			result = core.world.treasure.initialize(self,ticket)
			_mark("treasure")
			if result.ok and not core.world.treasure.records.is_empty(): _inventory_services.append({"role":"dungeon-treasure","owner":"WORLD","lifetime":"session","required":true,"ready":true,"provider":core.world,"item_contexts":core.world.treasure.contexts()})
		if result.ok and _entry.has("opening"):
			result = core.placed_people.arrive(_entry.layout,"exterior" if outside else "dungeon")
		if result.ok: result = shell.prepare_fresh_entry(self,ticket,v.actor.actor,_entry.layout,appearance)
		if result.ok:
			if outside: result = arrival_lighting(ticket.scope,"exterior",_entry.layout,ticket)
			elif not core.climate.establish(ticket.scope,true,ticket): result = unavailable("Required climate schedule is unavailable.")
			else: result = _prepare_lighting(v.lighting,_entry.layout,ticket.scope)
		_mark("view")
		if result.ok and not core.economy.ready(ticket.scope,_fresh_character):
			result = unavailable("Regional accounts changed during entry.")
		if not outside:
			core.automap.finish_fresh_index(self,ticket,result.ok)
			_mark("map_join")
		if result.ok and not core.world.playable(ticket.scope):
			result = {"ok":false,"reason":"Required opening collision or placement changed."}
		if result.ok:
			if outside: core.world.crossing.restored_outside()
			_m2_scope = ticket.scope
			var mechanisms: Node = shell.dungeon_assembly.mechanism_owner()
			if mechanisms != null and not mechanisms.empty():
				_inventory_services.append(mechanisms.service_binding())
				if mechanisms.motion_provider != null: _inventory_services.append(mechanisms.motion_provider.service_binding())
			var actor: Dictionary = core.actors.service_binding(ticket.scope); actor.player_actor = v.actor.actor
			timings.entry_usec = Time.get_ticks_usec()-int(_entry.started)
			var opening: Dictionary = _entry.get("opening",{})
			_entry.clear() # Captured preparation has been delivered to its owners.
			core.complete_readiness(ticket,{"ok":true,"opening":opening,"services":_inventory_services+[actor,core.world.interaction_service(),shell.ground.service_binding(ticket.scope),motion.time_binding(),motion.trait_binding()]})
			_inventory_services.clear()
			_mark("readiness" if opening.is_empty() else "opening")
			return
	if _current(ticket,"initializing"):
		if _profile_entry: timings.initialization_failure = result.duplicate(true)
		var reason := str(result.get("reason",""))
		if not _entry.has("player"): reason = str(result.get("kind","Required fresh readiness failed."))+": "+reason
		elif reason.is_empty(): reason = "The starting location could not be prepared."
		_entry.clear()
		core.complete_readiness(ticket,{"ok":false,"reason":reason})

func created_view_ready(scope: String, pose: Dictionary) -> bool:
	var shell: RefCounted = _shell.get_ref()
	var w: RefCounted = lifecycle().world
	if scope != _m2_scope or shell == null or not is_instance_valid(shell.view_camera) or -shell.view_camera.global_basis.z.dot(pose.forward) < 0.9999: return false
	if w.outdoors():
		if not is_instance_valid(_lighting) or not w.visit.unvisited(w._state): return false
		if not lifecycle().climate.current_outside(scope): return false
	return true

func arrival_lighting(scope: String, kind: String, layout: Dictionary, fresh_ticket := {}) -> Dictionary:
	if scope != lifecycle().snapshot().session or lifecycle().world.native_layout_ticket(layout.request.layout) != layout: return unavailable("Lighting requires the committed destination.")
	if is_instance_valid(_lighting): _lighting.free()
	if is_instance_valid(_light): _light.free()
	if not lifecycle().climate.establish(scope,true,fresh_ticket): return unavailable(_start_text("weather_required","Required outdoor weather is unavailable. Check the area settings."))
	if kind == "building":
		var room: Dictionary = lifecycle().world.building_lighting(scope)
		if room.is_empty(): return unavailable("Committed room lighting unavailable.")
		return _prepare_lighting(room,layout,scope)
	if kind == "exterior":
		_lighting = preload("res://scripts/av/exterior_lighting.gd").new()
		var prepared: Dictionary = _lighting.prepare(lifecycle().actors.definitions,lifecycle().world._assembly().terrain_owner(layout) != null)
		if not prepared.ok:
			_lighting.free()
			return prepared
		var host: Control = _shell.get_ref().host
		_lighting.camera = _shell.get_ref().view_camera
		_lighting.classic_sky = preload("res://scripts/av/classic_sky.gd").new(host.controller.providers.classic,host.controller.providers.media)
		_lighting.apply(lifecycle().climate.view,true)
		host.add_child(_lighting)
		if not _water_view(scope,_lighting._environment): return unavailable("The destination water context is unavailable.")
		var view: Node = host.controller.providers.get("view_composition")
		if is_instance_valid(view):
			view.set_procedural_sky(true)
			_lighting.tree_exiting.connect(view.set_procedural_sky.bind(false),CONNECT_ONE_SHOT)
		return {"ok":true}
	var read: Dictionary = lifecycle().actors.definitions.query(Scenario.DOMAIN,"catalog",lifecycle().world._state.scenario.key)
	if not read.ok: return unavailable("Committed lighting definition unavailable.")
	return _prepare_lighting(read.record.value.lighting,layout,scope)

func _water_view(scope: String, environment: Environment) -> bool:
	var overlay := preload("res://scripts/av/immersion.gd").new()
	overlay.name = "Immersion"
	_lighting.add_child(overlay)
	var c: RefCounted = lifecycle()
	var shell: RefCounted = _shell.get_ref()
	var area: Dictionary = c.world._state.area
	if area.kind!="exterior":
		for zone: Dictionary in c.climate.policy.get("zones",{}).get(c.world._state.layout,[]):
			if not zone.get("precipitation",false): continue
			var openings := _lighting.get_node_or_null("Openings")
			if openings==null:
				openings = Node3D.new()
				openings.name = "Openings"
				_lighting.add_child(openings)
				openings.global_position = c.world.spatial.translation
			var low := Vector3(zone.min[0],zone.min[1],zone.min[2])
			var high := Vector3(zone.max[0],zone.max[1],zone.max[2])
			var column := preload("res://scripts/av/precipitation.gd").new()
			column.camera = shell.view_camera
			openings.add_child(column)
			column.prepare_precipitation(AABB(low,high-low))
			column._weather(c.climate.view.profile,0)
	if area.kind=="building" and c.climate.policy.windows.has(area.entrance):
		var window := preload("res://scripts/av/exterior_window.gd").new()
		window.name = "ExteriorWindow"
		_lighting.add_child(window)
		window.bind(c.world,c.climate,shell.host.controller.providers,c.climate.policy.windows[area.entrance])
	if not overlay.bind(shell.view_camera,c.placement,scope,environment,c.climate.policy.get("water",{})): return false
	if is_instance_valid(shell.environment_audio):
		overlay.changed.connect(shell.environment_audio.immersion)
		shell.environment_audio.immersion(overlay.immersed)
		shell.environment_audio.refresh(true)
	return true

func _prepare_lighting(policy: Dictionary, layout: Dictionary, scope: String) -> Dictionary:
	var shell: RefCounted = _shell.get_ref()
	if is_instance_valid(_lighting): return {"ok":true} if _m2_scope == scope else unavailable("Previous lighting scope still active.")
	if policy.has("profile"):
		var data: Dictionary = lifecycle().actors.definitions.query(LightingData.DOMAIN,LightingData.PATH,policy.profile)
		var sources: Dictionary = shell.dungeon_assembly.dungeon_light_sources(layout)
		if not data.ok or not sources.ok or sources.session != scope:
			return unavailable("Dungeon lighting requires its current profile and activated LOC sources.")
		var lighting := DungeonLighting.new()
		lighting.name = "DungeonLighting"
		lighting.position = shell.dungeon_assembly.layout_offset(layout)
		lighting.prepare(data.record.value,sources)
		_lighting = lighting
		shell.host.add_child(lighting)
		lighting.bind_view(shell.view)
		lighting.bind_materials(shell.dungeon_assembly.presentation,shell.utility_presentation)
		if not _water_view(scope,lighting.get_child(0).environment): return unavailable("The local water context is unavailable.")
		return {"ok":true}
	# Existing M2 room fixtures and previously authored inspection overrides.
	_lighting = Node3D.new(); _lighting.name = "M2Presentation"
	var environment := WorldEnvironment.new(); environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color(0.012,0.01,0.008)
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color(0.65,0.61,0.54)
	environment.environment.ambient_light_energy = policy.ambient
	_lighting.add_child(environment); shell.host.add_child(_lighting)
	_light = OmniLight3D.new(); _light.light_color = Color(1,0.85,0.67)
	_light.light_energy = policy.energy; _light.omni_range = policy.range
	shell.view.camera.add_child(_light)
	if not _water_view(scope,environment.environment): return unavailable("The room water context is unavailable.")
	return {"ok":true}
func cancel_preparation(ticket: Dictionary) -> void:
	if _entry.get("ticket") == ticket: _entry.clear()
	super.cancel_preparation(ticket)
func cleanup(ticket: Dictionary, scope: String) -> Dictionary:
	if not scope.is_empty() and (scope == _m2_scope or _m2_scope.is_empty()):
		if is_instance_valid(_lighting): _lighting.free()
		if is_instance_valid(_light): _light.free()
		_m2_scope = ""
	_fresh_character = ""; _inventory_services.clear()
	if not _entry.is_empty() and (scope != _entry.ticket.scope or not lifecycle().layout_operation_owns(_entry.ticket)): _entry.clear()
	return super.cleanup(ticket,scope)
func save_capture_boundary(scope: String) -> Dictionary:
	if not fresh_active(): return super.save_capture_boundary(scope)
	var shell: RefCounted = _shell.get_ref()
	if not lifecycle()._save_capture or shell.ground.scope != scope: return unavailable("Actual capture fence and scoped MOVE owner required.")
	return super.save_capture_boundary(scope)

func save_prepare_capture(request: Dictionary) -> Dictionary:
	var shell: RefCounted = _shell.get_ref()
	if request.get("session") != lifecycle().snapshot().session: return unavailable("Current capture preparation scope required.")
	# Deliver the already-finalized cosmetic observation before SAVE freezes its
	# retained no-replay flag. No simulation or remains preparation is requested.
	if is_instance_valid(shell.corpse_visuals): shell.corpse_visuals.synchronize()
	if not fresh_active(): return {"ok":true}
	return shell.ground.prepare_save_capture(request.get("session",""))

func save_target_context() -> Dictionary:
	if fresh_active() and not _fresh_character.is_empty(): return {"identity":{"character":_fresh_character}}
	return super.save_target_context()

func save_complete(packet: Dictionary) -> Dictionary:
	if not lifecycle().completion.participant_current(self,packet,packet.phase): return unavailable("Exact walking completion required.")
	var state: Dictionary = lifecycle().world.projection(packet.ticket.scope).get("state",{})
	if state.has("scenario") and packet.phase == "presentation":
		var checked: Dictionary = lifecycle().world.validate_presence(packet.ticket.scope)
		if not checked.ok: return checked
		var lighting := arrival_lighting(packet.ticket.scope,state.area.kind,lifecycle().world.native_layout_ticket(packet.geometry.layout))
		if not lighting.ok: return lighting
		lifecycle().world.crossing.restored_outside()
		_m2_scope = packet.ticket.scope
	return super.save_complete(packet)
