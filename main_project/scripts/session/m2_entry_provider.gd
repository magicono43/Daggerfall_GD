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
func fresh_active() -> bool: return not _m2_scope.is_empty() and _m2_scope == lifecycle().snapshot().session
func _current(ticket: Dictionary, phase: String) -> bool:
	return lifecycle().provider == self and lifecycle().ticket() == ticket and lifecycle().snapshot().phase == phase
func prepare(ticket: Dictionary, intent: Dictionary) -> Dictionary:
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
	var v: Dictionary = _entry.scenario
	var ui: Dictionary = shell.validate_native_ui()
	if not ui.ok: lifecycle().complete_preflight(ticket,ui); return
	var request := {"id":ticket.id,"requester":"CORE-m2-entry","session":ticket.scope,"core_ticket":ticket.duplicate(true),"content_ticket":lifecycle().actors.definitions.content_ticket(),"preparation":"authored-dungeon-entry-v1","layout":v.layout,"arrival":{"route":_entry.route,"kind":"opening" if _entry.route == v.route else "general","doorway":""}}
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
	result = lifecycle().world.treasure.preflight(_entry.layout)
	_mark("treasure_check")
	if not result.ok:
		lifecycle().complete_preflight(ticket,result); return
	var appearance: RefCounted
	if v.requirements.get("population",false) or not v.requirements.opponents.is_empty():
		appearance = shell.enemy_visuals.resources.preparation()
	if v.requirements.get("population",false):
		result = lifecycle().world.population.preflight(_entry.layout)
		_mark("population_check")
		if not result.ok: lifecycle().complete_preflight(ticket,result); return
		for id: String in result.archetypes:
			var a: Dictionary = lifecycle().enemies._definition(id,"archetype")
			var art: Dictionary = appearance.profile(a.record.value.visual)
			if not art.ok: lifecycle().complete_preflight(ticket,unavailable("Required population appearance unavailable: "+id)); return
	for opponent: Dictionary in v.requirements.opponents:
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
	var input: Dictionary = shell.dungeon_assembly.layouts.location_inputs(shell.dungeon_assembly.registry,v.layout)
	if not input.ok:
		lifecycle().complete_preflight(ticket,input); return
	_entry.definition = Hash.digest(input.data)
	_entry.layout_inputs = input.data.duplicate(true)
	timings.merge({"preparation_usec":Time.get_ticks_usec()-int(_entry.started),"layout_serial":layout.serial,"content":request.content_ticket})
	lifecycle().complete_preflight(ticket,{"ok":true,"scenario":v.duplicate(true),"layout":_entry.layout.duplicate(true),"appearance":appearance})

func initialize_baseline(ticket: Dictionary) -> Dictionary:
	if lifecycle().last_intent.get("selection",{}).get("schema") != "m2-scenario-selection-v1": return super.initialize_baseline(ticket)
	if _entry.is_empty() or not _current(ticket,"baseline") or not lifecycle().layout_operation_owns(_entry.ticket): return unavailable("Captured fresh scenario required.")
	var core := lifecycle()
	var now: Dictionary = core.calendar.fresh_actor_clock(ticket)
	if not now.ok: return now
	var actor: Dictionary = core.actors.fresh(ticket.scope,ticket,Scenario.captured_actor(_entry.scenario),now.clock,[],core.calendar.query().timestamp)
	_mark("player")
	if not actor.ok: return actor
	return {"ok":true,"services":[core.actors.service_binding(ticket.scope)]}

func initialize(ticket: Dictionary, prepared: Dictionary) -> Dictionary:
	if prepared.get("scenario") != _entry.get("scenario") or prepared.get("layout") != _entry.get("layout"): return unavailable("Captured fresh entry changed.")
	call_deferred("_initialize_m2",ticket.duplicate(true),prepared.appearance)
	return {"pending":true}
func magic_effect_outcome(event: Dictionary) -> Dictionary:
	return encounter.magic_effect_outcome(event) if encounter != null else super.magic_effect_outcome(event)
func release_magic_effect_outcome(event: Dictionary) -> Dictionary:
	return encounter.release_magic_effect_outcome(event) if encounter != null else super.release_magic_effect_outcome(event)
func _initialize_m2(ticket: Dictionary, appearance: RefCounted) -> void:
	if not _current(ticket,"initializing"): return
	var core := lifecycle()
	if not core.magic.initialized(ticket.scope,_entry.scenario.actor.actor):
		var learned: Dictionary = core.magic.initialize(self,ticket,_entry.scenario.actor.actor,_entry.scenario.get("magic",{}).get("grants",[]))
		if not learned.ok: core.complete_readiness(ticket,learned); return
	var shell: RefCounted = _shell.get_ref()
	var v: Dictionary = _entry.scenario
	var result: Dictionary = shell.dungeon_assembly.activate(_entry.layout)
	_mark("activation")
	if result.ok:
		await shell.host.get_tree().physics_frame
		if not _current(ticket,"initializing"): return
		var state := {"schema":core.world.FRESH_DUNGEON,"layout":v.layout,"location":v.location,"definition":_entry.definition,"area":{"kind":"dungeon"},"visit":{"id":"m2-visit-"+ticket.scope,"entered_ms":core.calendar.query().timestamp,"reset_due_after_departure":false,"reset_eligible_ms":0},"weather":{"schema":"local-static-weather-v1","id":"m2-interior","revision":1,"provenance":v.provenance.duplicate(true)},"access":{"revision":1,"permitted":true,"barriers":[]},"ownership":{"revision":1,"claims":[]},"knowledge":{"discovered":true,"label":"Privateer's Hold — M2 opening block","map_records":[]},"variants":[],"claims":[]}
		state["scenario"] = Scenario.native_identity(scenario().record,_entry.outfit)
		state.knowledge.label = "Privateer's Hold — geometry review / "+str(_entry.route)
		result = core.world.initialize_fresh(self,ticket,state,_entry.layout)
		_mark("world")
	if result.ok:
		var candidate: Dictionary = shell.dungeon_assembly.marker_candidate(_entry.layout,_entry.route)
		var physical := {"intent":"doorway","mode":"standing","transport":"foot","effects":[],"fall_history":{},"velocity":Vector3.ZERO,"posture":"standing"}
		var checked: Dictionary = shell.placement.validate(candidate,physical)
		result = shell.placement.commit(candidate,checked,core.world.entry_access) if checked.kind in ["exact","corrected"] else {"ok":false,"reason":"M2 capsule placement failed: "+str(checked.get("reason",checked.kind)),"placement":checked.duplicate(true)}
		_mark("placement")
	if result.get("placement_committed",false):
		# No yield or early return before the matching join, including failures.
		core.automap.begin_fresh_index(self,ticket,_entry.layout)
		_mark("map_begin")
		motion = preload("res://scripts/session/native_local_motion.gd").new(core,shell)
		result = motion.bind(ticket.scope,v.actor.actor)
		if result.ok: result = shell.ground.bind(ticket.scope,v.actor.actor,motion,motion.traits,motion)
		if result.ok:
			result = core.actors.save_characters.allocate(self,ticket)
			_mark("character")
			if result.ok: _fresh_character = result.character
		if result.ok:
			var declaration := {"id":v.actor.actor,"custody":"m2-player","pool":[],"worn":false,"copy":false,"collections":{"provider":"builtin.ordinary-v1","types":[]},"equipment":{"contract":"equipment-transition-v1","actor":v.actor.actor,"layout":"stock","provider":"builtin.walking-inventory-v1"}}
			var kit: Dictionary = Scenario.possessions(v,_entry.outfit)
			if not kit.is_empty(): declaration.pool = preload("res://scripts/data/slice_item_kit.gd").pool(kit)
			if v.requirements.has("combat"):
				declaration.capacity = core.items.carried_encounter_binding(v.actor.actor)
				declaration.money = core.items.money.custody_binding(core.items.definitions)
			result = core.items.initialize_fresh_inventory(self,ticket,declaration,kit)
			_mark("inventory")
			if result.ok:
				_inventory_services = result.services
				result = shell.bind_inventory(self,result.view)
				if result.ok: result = core.items.release_fresh_inventory(self,ticket)
		if result.ok and v.requirements.has("combat") and (not v.requirements.opponents.is_empty() or v.requirements.get("population",false)):
			var slots := []
			for opponent: Dictionary in v.requirements.opponents: slots.append(opponent.slot)
			if v.requirements.get("population",false):
				result = core.world.population.begin(self,ticket,v.actor.actor)
				_mark("population_begin")
				if result.ok: slots = result.slots
			var requester := {"role":"m2-authored-opponents","owner":"LOC","lifetime":"session","ready":true,"required":true,"provider":self,"enemy_contexts":{"dungeon-population" if v.requirements.get("population",false) else "m2-opening":slots}}
			if result.ok: result = core.initialize_enemy_entry(self,ticket,[requester],v.actor.actor)
			_mark("enemies_begin")
			if result.ok and v.requirements.get("population",false): result = core.world.population.initialize(self,ticket)
			_mark("enemies_ready")
			if result.ok and not v.requirements.get("population",false):
				for opponent: Dictionary in v.requirements.opponents:
					result = core.enemies.request(self,{"session":ticket.scope,"operation":"authored-"+Hash.digest(opponent),"context":"m2-opening","slot":opponent.slot,"archetype":opponent.archetype,"layout_ticket":_entry.layout.duplicate(true)})
					if not result.get("activated",false): break
			if result.ok:
				_inventory_services.append(requester)
				var inventory_service: Dictionary = core.items.fresh_enemy_service(self,ticket)
				if inventory_service.ok: _inventory_services.append(inventory_service.service)
				encounter = preload("res://scripts/session/m2_encounter_facts.gd").new(core,shell)
				result = encounter.bind(ticket.scope,v)
				_mark("encounter")
				if result.ok: _inventory_services.append_array(encounter.services())
		if result.ok and v.requirements.has("combat") and v.requirements.opponents.is_empty() and not v.requirements.get("population",false):
			_inventory_services.append(door_combat_service(v.actor.actor,v.requirements.combat))
			_inventory_services.append(core.actors.physical_prevention_service())
		if result.ok:
			result = core.world.treasure.initialize(self,ticket)
			_mark("treasure")
			if result.ok and not core.world.treasure.records.is_empty(): _inventory_services.append({"role":"dungeon-treasure","owner":"WORLD","lifetime":"session","required":true,"ready":true,"provider":core.world,"item_contexts":core.world.treasure.contexts()})
		if result.ok: result = shell.prepare_fresh_entry(self,ticket,v.actor.actor,_entry.layout,appearance)
		if result.ok: result = _prepare_lighting(v.lighting,_entry.layout,ticket.scope)
		_mark("view")
		core.automap.finish_fresh_index(self,ticket,result.ok)
		_mark("map_join")
		if result.ok:
			_m2_scope = ticket.scope
			var mechanisms: Node = shell.dungeon_assembly.mechanism_owner()
			if mechanisms != null and not mechanisms.empty():
				_inventory_services.append(mechanisms.service_binding())
				if mechanisms.motion_provider != null: _inventory_services.append(mechanisms.motion_provider.service_binding())
			var actor: Dictionary = core.actors.service_binding(ticket.scope); actor.player_actor = v.actor.actor
			timings.entry_usec = Time.get_ticks_usec()-int(_entry.started)
			_entry.clear() # Captured preparation has been delivered to its owners.
			core.complete_readiness(ticket,{"ok":true,"services":_inventory_services+[actor,core.world.interaction_service(),shell.ground.service_binding(ticket.scope),motion.time_binding(),motion.trait_binding()]})
			_mark("readiness")
			return
	if _current(ticket,"initializing"):
		timings.initialization_failure = result.duplicate(true)
		core.complete_readiness(ticket,{"ok":false,"reason":str(result.get("kind","Required fresh readiness failed."))+": "+str(result.get("reason",""))})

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
		lighting.prepare(data.record.value,sources)
		_lighting = lighting
		shell.host.add_child(lighting)
		lighting.bind_view(shell.view)
		lighting.bind_materials(shell.dungeon_assembly.presentation,shell.utility_presentation)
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
	return {"ok":true}
func cancel_preparation(ticket: Dictionary) -> void:
	if _entry.get("ticket") == ticket: _entry.clear()
	super.cancel_preparation(ticket)
func cleanup(ticket: Dictionary, scope: String) -> Dictionary:
	if scope == _m2_scope and not scope.is_empty():
		if is_instance_valid(_lighting): _lighting.free()
		if is_instance_valid(_light): _light.free()
		_m2_scope = ""
	_fresh_character = ""; _inventory_services.clear()
	if not _entry.is_empty() and not lifecycle().layout_operation_owns(_entry.ticket): _entry.clear()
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
		var current: Dictionary = state.duplicate(true)
		current["treasure"] = lifecycle().world.treasure.snapshot()
		if not lifecycle().world.population.state.is_empty(): current["population"] = lifecycle().world.population.state.duplicate(true)
		var checked: Dictionary = lifecycle().world.save_validate(current)
		if not checked.ok: return checked
		var saved: Dictionary = lifecycle().actors.definitions.query(Scenario.DOMAIN,"catalog",state.scenario.key)
		if not saved.ok: return unavailable("Saved scenario presentation unavailable.")
		var lighting := _prepare_lighting(saved.record.value.lighting,lifecycle().world.native_layout_ticket(packet.geometry.layout),packet.ticket.scope)
		if not lighting.ok: return lighting
		_m2_scope = packet.ticket.scope
	return super.save_complete(packet)
