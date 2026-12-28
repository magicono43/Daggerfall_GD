class_name SessionLifecycle
extends RefCounted
## One CORE authority; providers own prepared data and actual service disposal.
signal state_changed(previous: Dictionary, current: Dictionary, reason: String)
signal milestone(name: String, context: Dictionary)
signal terminal(result: Dictionary)
signal retiring(scope: String)
var preferences: RefCounted
var placement: Node # Composed MOVE authority; never a replacement lifecycle.
var actors: RefCounted: # CHAR owns no physical body/pose.
	set(value):
		if actors != value:
			if actors != null and actors.has_method("_retire_runtime_reads"): actors._retire_runtime_reads()
			if enemies != null and enemies.has_method("_retire_runtime_reads"): enemies._retire_runtime_reads()
		actors = value
var items: RefCounted # ITEM privately owns possessions; no automatic grants.
var magic: RefCounted # MAGIC knowledge and scoped selection.
var enemies: RefCounted
var conversation: RefCounted
var civilians: RefCounted
var placed_people: RefCounted
var sensing: RefCounted
var movement: RefCounted
var combat: RefCounted
var player_combat: RefCounted
var archery: RefCounted
var casting: RefCounted
var enemy_spells: RefCounted
var health_effects: RefCounted
var timed_effects: RefCounted
var conditions: RefCounted
var object_spells: RefCounted
var resource_consequences: RefCounted
var recall: RefCounted
var corpses: RefCounted
var interactions: RefCounted
var physical: RefCounted
var saves: RefCounted
var reconstruction: RefCounted
var completion: RefCounted
var world: RefCounted # WORLD owns the supported local visit context, not LOC geometry.
# Optional ECON implementation supplied by composition before entry.
var regional_market: Script = preload("res://scripts/econ/market.gd")
var economy: RefCounted
var factions: RefCounted
var quests: RefCounted
var quest_members: RefCounted
var notebook: RefCounted
var dungeon_flags: RefCounted
var automap: RefCounted # LOC owns character knowledge; UI receives disclosure only.
var _save_capture := false
var _enemy_requesters := {}
signal enemy_requesters_changed
var _fresh_enemy_ticket := {}
var _fresh_enemy_declaration := {}

## Admit only authored slot grants from the current entry owner while covered.
## This permits construction, not simulation, input, save or early readiness.
func initialize_enemy_entry(owner: Object, value: Dictionary, services: Array, actor: String) -> Dictionary:
	if not fresh_entry_current(owner,value) or not actors.vital_projection(value.scope,actor).get("ok",false): return {"ok":false,"kind":"stale_fresh_enemy_entry"}
	var declaration := {"actor":actor,"services":[]}
	for service: Dictionary in services:
		if service.get("provider") != owner or not service.has("enemy_contexts"): return {"ok":false,"kind":"invalid_fresh_enemy_grant"}
		var facts: Dictionary = service.duplicate(true); facts.erase("provider")
		if not _plain_data(facts): return {"ok":false,"kind":"invalid_fresh_enemy_grant"}
		declaration.services.append(facts)
	if not _fresh_enemy_ticket.is_empty(): return {"ok":_fresh_enemy_ticket == value and _fresh_enemy_declaration == declaration}
	var checked := validate_bindings(services)
	if checked.ok: checked = _bind_enemy_requesters(services)
	if not checked.ok: return checked
	_fresh_enemy_ticket = value.duplicate(true)
	_fresh_enemy_declaration = declaration
	player_actor = actor
	return {"ok":true}

func population_random_source(owner: Object, scope: String) -> Dictionary:
	if owner != world.population or not visit_entry_current(provider,world.population._entry) or scope != world._scope: return {"ok":false,"error":"unauthorized_population_source"}
	var admission: Dictionary = world.population._entry if _state.ready else _operation.random_ticket
	return randomness.initialization_source(admission,scope,owner,func(): return visit_entry_current(provider,world.population._entry),"npc-population")

func enemy_random_source(owner: Object, scope: String) -> Dictionary:
	if owner != enemies: return {"ok":false,"error":"unauthorized_generation_source"}
	if not _crossing.is_empty() and visit_entry_current(provider,_crossing) and enemies._busy and not enemies._operations.is_empty():
		return randomness.initialization_source(_crossing,scope,owner,func(): return visit_entry_current(provider,_crossing) and enemies._busy)
	if fresh_entry_current(provider,_fresh_enemy_ticket) and scope == _fresh_enemy_ticket.scope:
		return randomness.initialization_source(_operation.random_ticket,scope,owner,func(): return fresh_entry_current(provider,_fresh_enemy_ticket))
	return randomness.source(scope,owner,"npc-generation")

## Only ITEM's real construction work for the currently admitted fresh NPC may
## calculate/assign loot behind cover. This grants no early gameplay readiness.
func item_initialization_current(scope: String) -> bool:
	if items != null and items.fresh_inventory_current(scope): return true
	if world != null and scope == _state.session and items._scope == scope and not world.treasure._work.is_empty() and visit_entry_current(provider,world.treasure._entry): return true
	if not _crossing.is_empty() and scope == _state.session and items._scope == scope and enemies._busy and not enemies._operations.is_empty() and visit_entry_current(provider,_crossing): return true
	return scope == _state.session and fresh_entry_current(provider,_fresh_enemy_ticket) and enemies._busy and not enemies._operations.is_empty() and items._scope == scope

func item_random_source(owner: Object, scope: String) -> Dictionary:
	if owner != items: return {"ok":false,"error":"unauthorized_loot_source"}
	if item_initialization_current(scope):
		return randomness.initialization_source(_crossing if _state.ready else _operation.random_ticket,scope,owner,func(): return item_initialization_current(scope),"loot")
	return randomness.source(scope,owner,"loot")

func enemy_operation_current(scope: String, operation: String, actor: String) -> bool:
	return enemies != null and enemies.live_operation_current(scope,operation,actor)

func enemy_requester_current(owner: Object, scope: String, context: String, slot: String) -> bool:
	if not is_instance_valid(owner) or scope != _state.session: return false
	# fresh_entry_current requires !ready; normal hot reads need no fresh-entry
	# boundary traversal. Keep that full check during covered initialization.
	var initializing: bool = not _state.ready and owner == provider and fresh_entry_current(owner,_fresh_enemy_ticket)
	if not initializing and (not _state.ready or not gates.safe or busy()): return false
	var binding: Dictionary = _enemy_requesters.get(owner.get_instance_id(),{})
	return not binding.is_empty() and binding.owner.get_ref() == owner and slot in binding.contexts.get(context,{})

## Pure ready-session requester queries may share this fence within one call.
## Derived lifecycle providers retain their individual authorization dispatch.
func prepared_enemy_requester_queries() -> bool:
	return get_script().resource_path == "res://scripts/session/session_lifecycle.gd" and _state.ready
## Read-only live requester binding. Replacement/removal is checked by identity;
## this never admits a construction or mutation request on a caller's behalf.
func enemy_requester_read(owner: Object, scope: String, context: String, slot: String) -> RefCounted:
	if not prepared_enemy_requester_queries() or not enemy_requester_current(owner,scope,context,slot): return null
	return preload("res://scripts/session/enemy_requester_read.gd").new(self,owner,scope,context,slot,_enemy_requesters[owner.get_instance_id()])
func enemy_requester_context_slots(owner: Object, scope: String, context: String) -> Dictionary:
	var allowed := {}
	if prepared_enemy_requester_queries() and is_instance_valid(owner) and scope == _state.session and gates.safe and not busy():
		var binding: Dictionary = _enemy_requesters.get(owner.get_instance_id(),{})
		if not binding.is_empty() and binding.owner.get_ref() == owner: allowed = binding.contexts.get(context,{})
	var result: Dictionary = allowed.duplicate()
	result.make_read_only()
	return result

## Grant exactly one QUEST slot while its physical member or retained NPC
## still needs it. Never expose a catalog-wide construction capability.
func quest_enemy_slot(owner: RefCounted, slot: String, enabled: bool) -> bool:
	if owner!=enemies or (enabled and (not quests.current() or not quests._busy)): return false
	var id := quests.get_instance_id()
	if not _enemy_requesters.has(id):
		if not enabled: return false
		_enemy_requesters[id] = {"owner":weakref(quests),"contexts":{"quest-member":{}}}
	var slots: Dictionary = _enemy_requesters[id].contexts["quest-member"]
	if enabled: slots[slot] = true
	else:
		slots.erase(slot)
		if slots.is_empty(): _enemy_requesters.erase(id)
	return true

func _bind_enemy_requesters(services: Array) -> Dictionary:
	var checked := _enemy_bindings(services)
	if not checked.ok: return checked
	_enemy_requesters = checked.bindings
	enemy_requesters_changed.emit()
	return {"ok":true}

func _enemy_bindings(services: Array) -> Dictionary:
	var pending := {}
	for service: Dictionary in services:
		if not service.has("enemy_contexts"): continue
		if service.owner not in ["LOC","NPC","QUEST"] or service.lifetime != "session" or not service.get("ready",false) or not service.enemy_contexts is Dictionary: return {"ok":false,"reason":"Typed NPC requester context required."}
		var owner: Object = service.provider
		if pending.has(owner.get_instance_id()): return {"ok":false,"reason":"Duplicate NPC requester."}
		var contexts := {}
		for context in service.enemy_contexts:
			if not preload("res://scripts/mod/package_library.gd").valid_id(context) or not preload("res://scripts/data/enemy_archetypes.gd").ids(service.enemy_contexts[context],1024 if context == "dungeon-population" and service.owner == "LOC" and owner == provider else 64): return {"ok":false,"reason":"Unique authored slot grants required."}
			var slots := {}
			for slot: String in service.enemy_contexts[context]: slots[slot] = true
			contexts[context] = slots
		pending[owner.get_instance_id()] = {"owner":weakref(owner),"contexts":contexts}
	return {"ok":true,"bindings":pending}

## Exchange only the authored requester. Ambient and other session grants
## stay scoped; no observer is notified during provisional construction.
func stage_visit_slots(owner: RefCounted, value: Dictionary, services: Array) -> Dictionary:
	if owner != world.visit or not visit_entry_current(provider,value) or not crossing_current(value): return {"ok":false}
	var checked := _enemy_bindings(services)
	if not checked.ok: return checked
	var id := provider.get_instance_id()
	var old: Dictionary = _enemy_requesters.get(id,{})
	if services.is_empty(): _enemy_requesters.erase(id)
	elif checked.bindings.size() == 1 and checked.bindings.has(id):
		_enemy_requesters[id] = checked.bindings[id]
	else: return {"ok":false}
	return {"ok":true,"id":id,"old":old,"binding":checked.bindings.get(id,{})}

## Only install the original grant inside its active return step. Removing
## it between steps also invalidates any retained requester read handles.
func resume_visit_slots(owner: RefCounted, value: Dictionary, staged: Dictionary) -> bool:
	if owner != world.visit or not crossing_current(value) or not visit_entry_current(provider,value): return false
	if staged.id != provider.get_instance_id() or staged.binding.is_empty(): return false
	if not is_same(_enemy_requesters.get(staged.id),null if staged.old.is_empty() else staged.old): return false
	_enemy_requesters[staged.id] = staged.binding
	return true

func release_visit_slots(owner: RefCounted, previous: Dictionary) -> void:
	if owner != world.visit or not previous.get("ok",false): return
	if not is_same(_enemy_requesters.get(previous.id),previous.binding): return
	if previous.old.is_empty(): _enemy_requesters.erase(previous.id)
	else: _enemy_requesters[previous.id] = previous.old

func visit_mechanism_bindings(owner: RefCounted, value: Dictionary, loc: Node) -> Dictionary:
	if owner != world.visit or not crossing_current(value) or rest.participants._calling: return {"ok":false}
	if loc == null: return {"ok":true,"service":{},"activity":{},"formulas":{}}
	var service: Dictionary = loc.service_binding()
	var services := [service]
	if loc.motion_provider != null:
		if not actors.definitions.query("move.mechanism","policy",loc.motion_provider.policy_id).ok: return {"ok":false}
		services.append(loc.motion_provider.service_binding())
	var activity := _validate_activity_bindings(services)
	var hooks := _validate_formula_bindings(services)
	var guards := preload("res://scripts/time/rest_participants.gd").new().bind(value.scope,services)
	if not activity.ok or not hooks.ok or not guards.ok or service.get("random_purposes") != ["combat"]: return {"ok":false}
	return {"ok":true,"service":service,"activity":activity.bindings,"formulas":hooks.bindings}

func publish_visit_bindings(owner: RefCounted, value: Dictionary, previous_id: int, bindings: Dictionary) -> void:
	if owner != world.visit or not crossing_current(value) or not bindings.ok: return
	_activity_bindings.erase("source-mechanism-motion")
	_activity_bindings.merge(bindings.activity)
	_formula_bindings.erase(previous_id)
	_formula_bindings.merge(bindings.formulas)
	randomness.replace_mechanisms(self,value,previous_id,bindings.service)
	rest.participants.switch_mechanisms(value.scope,bindings.service)
var creation := preload("res://scripts/char/creation_draft.gd").new() # Runtime CHAR draft, separate from actors and UI instances.

func require_placement(original: Dictionary, layout_ticket: Dictionary) -> bool:
	if not layout_operation_owns(original): return false
	if not _plain_data(layout_ticket,true) or not layout_ticket.get("request") is Dictionary or layout_ticket.request.get("core_ticket") != original: return false
	if crossing_current(original): return world.crossing.owns_layout(layout_ticket)
	if _operation.has("placement_ticket"): return _operation.placement_ticket == layout_ticket
	_operation.placement_ticket = layout_ticket.duplicate(true)
	return true

func preferences_boundary_current(value: Dictionary) -> bool:
	# A point query can legitimately be false during other entry phases. Only
	# attempted stale completions use _matches() and emit a rejection diagnostic.
	return not _operation.is_empty() and value == ticket() and _state.phase == "initializing"

func fresh_entry_current(owner: Object, value: Dictionary) -> bool:
	return owner == provider and preferences_boundary_current(value) and _operation.intent.mode == "new" and not _state.ready and not gates.simulation()

## A live doorway changes residency within the same session. Keep this permit
## separate from replacement, the character grant and native restore tickets.
var _crossing := {}
var _crossing_hold := 0

func admit_crossing(owner: Object, scope: String, anchor := {}, trip := "") -> Dictionary:
	if owner != world.crossing or not _crossing.is_empty() or busy() or _blocked or _publishing or _finishing or _save_capture or saves.pending() or saves.restore.busy() or rest.pending() or world.trade.locked(): return {}
	if not _state.ready or _state.session != scope or _state.status != "alive" or not gates.safe: return {}
	if not trip.is_empty():
		if not anchor.is_empty() or not travel.placing(scope,trip) or gates.simulation(): return {}
	elif anchor.is_empty():
		if not gates.simulation() or not gates.gameplay_input() or gates.blocked("save"): return {}
	elif not recall.arrival_current(anchor) or gates.simulation(): return {}
	_serial += 1
	_crossing = {"id":"crossing-"+str(_serial),"scope":scope,"generation":_serial}
	_crossing_hold = gates.acquire(_crossing.id,scope,["simulation","input","save","music"])
	return _crossing.duplicate()

func crossing_current(value: Dictionary) -> bool:
	return not _crossing.is_empty() and value == _crossing and _state.ready and _state.status == "alive" and _state.session == _crossing.scope

func visit_entry_current(owner: Object, value: Dictionary) -> bool:
	return fresh_entry_current(owner,value) or (owner == provider and crossing_current(value) and world.crossing.publishing_visit(value))

func finish_crossing(owner: Object, value: Dictionary) -> bool:
	if owner != world.crossing or value.is_empty() or _crossing != value: return false
	var token := _crossing_hold
	_crossing = {}
	_crossing_hold = 0
	return gates.release(token,value.id)

signal diagnostic(reason: String)
const Gates = preload("res://scripts/session/session_gates.gd")
var gates := Gates.new()
var randomness: RefCounted
var formulas: RefCounted # Application-owned; CORE only binds current consumers.
var provider: RefCounted = preload("res://scripts/session/session_provider.gd").new()
var _state := {"application": "startup", "session": "", "status": "absent", "ready": false, "baseline_ready": false, "operation": "", "phase": "idle", "version": 0}
var _snapshot_view := {} # One immutable scalar-state projection until next commit.
var _operation: Dictionary = {}
var _receipts: Dictionary = {}
var _serial := 0
var _publishing := false
var _deferred: Array[Callable] = []
var _cleanup: Dictionary = {}
var _menu_recovery: Dictionary = {}
var _blocked := false
var _operation_hold := 0
var last_intent: Dictionary = {}
var _death_authority: RefCounted
var _cleanup_serial := 0
var _scope_provider: RefCounted
var _startup_ready := false
var _finishing := false
var _formula_bindings: Dictionary = {}
var _vital_bindings: Dictionary = {}
var _activity_bindings: Dictionary = {}
var _prevention_binding: Dictionary = {}
var _effects_binding: WeakRef
var player_actor := ""
var calendar: RefCounted
var rest: RefCounted
var travel: RefCounted
var climate: RefCounted
var status_info: RefCounted
var _calendar_owner: WeakRef
var _calendar_interval := 0
var _calendar_eligibility := 0
var _calendar_current: Dictionary = {}
var _calendar_provider_serial := 0
var _combat_continuation_serial := 0
var _combat_continuation_current := {}

## Only the exhausting committed swing may progress under its own CHAR hold.
## TIME, NPC cadence and MOVE receive no interval and no new input is admitted.
func combat_continuation_interval(owner: Object, attack: String, ns: int) -> Dictionary:
	if _calendar_owner == null or _calendar_owner.get_ref() != owner or not physical.continuation_time_allowed(attack) or ns < 1 or ns > 1000000000: return {}
	if not _combat_continuation_current.is_empty() and not player_combat.continuation_settled(_combat_continuation_current): return _combat_continuation_current.duplicate(true)
	_combat_continuation_serial += 1
	_combat_continuation_current = {"contract":"combat-continuation-v1","session":_state.session,"attack":attack,"serial":_combat_continuation_serial,"elapsed_ns":ns}
	return _combat_continuation_current.duplicate(true)

func _init(material_provider: Callable = Callable()) -> void:
	saves = preload("res://scripts/save/capture_coordinator.gd").new(self)
	reconstruction = preload("res://scripts/save/reconstruction.gd").new(self)
	completion = preload("res://scripts/save/completion.gd").new(self)
	world = preload("res://scripts/world/local_session.gd").new(self)
	conversation = preload("res://scripts/npc/conversation.gd").new(self)
	retiring.connect(conversation.retire)
	civilians = preload("res://scripts/npc/civilian_population.gd").new(self)
	retiring.connect(civilians.retire)
	world.origin_shifted.connect(civilians.rebase)
	retiring.connect(world.retire_scope)
	automap = preload("res://scripts/loc/automap.gd").new(self)
	retiring.connect(automap.retire)
	dungeon_flags = preload("res://scripts/quest/dungeon_flags.gd").new(self)
	retiring.connect(dungeon_flags.retire)
	notebook = preload("res://scripts/char/notebook.gd").new(self)
	retiring.connect(notebook.retire)
	calendar = preload("res://scripts/time/calendar_clock.gd").new(self)
	retiring.connect(calendar.retire)
	placed_people = preload("res://scripts/npc/placed_people.gd").new(self)
	factions = preload("res://scripts/fact/standing.gd").new(self)
	retiring.connect(factions.retire)
	economy = preload("res://scripts/econ/accounts.gd").new(self)
	retiring.connect(economy.retire)
	gates.changed.connect(factions.membership.recruitment.wake)
	world.crossing.finished.connect(factions.membership.recruitment.wake)
	quests = preload("res://scripts/quest/runtime.gd").new(self)
	retiring.connect(quests.retire)
	quest_members = preload("res://scripts/loc/quest_members.gd").new(self)
	world.crossing.finished.connect(quest_members.crossed)
	retiring.connect(quest_members.retire)
	retiring.connect(placed_people.retire)
	calendar.committed.connect(conversation.time_changed)
	calendar.committed.connect(placed_people.time_changed)
	calendar.settled.connect(placed_people.time_settled)
	gates.changed.connect(func(): _calendar_eligibility += 1)
	randomness = preload("res://scripts/rule/session_randomness.gd").new(gates, material_provider, self)
	actors = preload("res://scripts/char/actor_state.gd").new(self)
	resource_consequences = actors.resource_consequences
	retiring.connect(resource_consequences.retire)
	retiring.connect(actors.retire_scope)
	items = preload("res://scripts/item/construction_owner.gd").new(self)
	retiring.connect(items.retire_scope)
	magic = preload("res://scripts/magic/spellbook.gd").new(self)
	retiring.connect(magic.retire)
	enemies = preload("res://scripts/npc/enemy_construction.gd").new(self)
	retiring.connect(enemies.retire_scope)
	sensing = preload("res://scripts/npc/sensing.gd").new(self)
	retiring.connect(sensing.retire_scope)
	movement = preload("res://scripts/npc/movement.gd").new(self)
	retiring.connect(movement.retire_scope)
	combat = preload("res://scripts/combat/enemy_attacks.gd").new(self)
	retiring.connect(combat.retire_scope)
	player_combat = preload("res://scripts/combat/player_attacks.gd").new(self)
	archery = preload("res://scripts/combat/archery.gd").new(self)
	retiring.connect(archery.retire)
	casting = preload("res://scripts/magic/casting.gd").new(self)
	health_effects = preload("res://scripts/magic/health_effects.gd").new(self)
	timed_effects = preload("res://scripts/magic/timed_effects.gd").new(self)
	conditions = preload("res://scripts/magic/conditions.gd").new(self)
	retiring.connect(conditions.retire)
	object_spells = preload("res://scripts/magic/object_spells.gd").new(self)
	retiring.connect(object_spells.retire)
	recall = preload("res://scripts/magic/recall.gd").new(self)
	retiring.connect(recall.retire)
	calendar.committed.connect(timed_effects.time_committed)
	casting.bind_health_receiver(health_effects)
	enemy_spells = preload("res://scripts/npc/spellcasting.gd").new(self)
	retiring.connect(enemy_spells.retire_scope)
	enemies.actor_defeated.connect(enemy_spells.actor_defeated)
	enemies.actor_defeated.connect(casting.actor_defeated)
	enemies.actor_defeated.connect(timed_effects.actor_defeated)
	enemies.actor_defeated.connect(conditions.actor_defeated)
	enemies.actor_defeated.connect(object_spells.souls.actor_defeated)
	retiring.connect(casting.retire)
	retiring.connect(health_effects.retire)
	retiring.connect(timed_effects.retire)
	retiring.connect(actors.magic_modifiers.retire)
	retiring.connect(player_combat.retire_scope)
	physical = preload("res://scripts/combat/physical_settlement.gd").new(self)
	retiring.connect(physical.retire_scope)
	corpses = preload("res://scripts/combat/corpse_preparation.gd").new(self)
	retiring.connect(corpses.retire_scope)
	interactions = preload("res://scripts/move/world_interaction.gd").new(self)
	retiring.connect(interactions.retire_scope)
	rest = preload("res://scripts/time/rest_activity.gd").new(self)
	retiring.connect(rest.retire)
	climate = preload("res://scripts/time/exterior_climate.gd").new(self)
	retiring.connect(climate.retire)
	travel = preload("res://scripts/time/fast_travel.gd").new(self)
	retiring.connect(travel.retire)
	status_info = preload("res://scripts/session/status_info.gd").new(self)
	retiring.connect(status_info.retire)

## Accounted eligible simulation nanoseconds, after CORE rate. MOVE activity
## proofs, slow cadence and wall-clock gaps never feed this single writer path.
func bind_calendar_source(owner: RefCounted) -> bool:
	if _calendar_owner != null and is_instance_valid(_calendar_owner.get_ref()) and _calendar_owner.get_ref() != owner: return false
	if not calendar.bind_ordinary(owner): return false
	if _calendar_owner == null or _calendar_owner.get_ref() != owner:
		_calendar_provider_serial += 1
		_calendar_current.clear()
	_calendar_owner = weakref(owner)
	return true

func calendar_interval(owner: RefCounted, eligible_ns: Variant) -> Dictionary:
	if _calendar_owner == null or _calendar_owner.get_ref() != owner or calendar.committing() or busy() or _publishing or _finishing or not gates.simulation() or not preload("res://scripts/time/calendar.gd").integer(eligible_ns,0,9223372036854775807): return {}
	if not _calendar_current.is_empty(): calendar.release_ordinary(owner,_calendar_current)
	_calendar_interval += 1
	_calendar_current = {"session":_state.session,"interval":_calendar_interval,"elapsed_ns":eligible_ns,"eligibility":_calendar_eligibility,"provider":_calendar_provider_serial}
	return _calendar_current.duplicate(true)

func calendar_interval_current(value: Dictionary) -> bool:
	return value == _calendar_current and value.session == _state.session and value.eligibility == _calendar_eligibility and gates.simulation() and not busy() and not _publishing and not _finishing

func calendar_source_current(generation: int) -> bool:
	return generation == _calendar_provider_serial
func continue_continuous_calendar_interval(owner: Object) -> Dictionary:
	if _calendar_owner == null or _calendar_owner.get_ref() != owner or busy() or not gates.simulation(): return {"ok":false,"kind":"stale_continuous_interval"}
	var approved: Dictionary = calendar.continuous_continuation(self,_calendar_current.duplicate(true))
	if not approved.ok: return approved
	_calendar_current = approved.packet
	return {"ok":true}

func advance_calendar_request(owner: RefCounted, request: Dictionary) -> Dictionary:
	return calendar.activity(owner,request)

func advance_calendar_frame(owner: RefCounted, seconds: Variant) -> Dictionary:
	# A held frame resumes only admitted backlog and contributes no fresh delta.
	if calendar.pending():
		if calendar.scheduler.operation.failed: return calendar.scheduler.operation.result.duplicate(true)
		return calendar.continue_pending(owner,calendar.scheduler.ticket())
	# Quantize stock physics input once to nearest eligible nanosecond. Integer
	# interval callers have exact split/combine equivalence at this precision.
	if not (seconds is int or seconds is float) or not is_finite(float(seconds)) or seconds < 0.0 or not is_finite(gates.intended_rate) or gates.intended_rate <= 0.0: return {"ok":false,"reason":"Invalid CORE elapsed/rate."}
	var ns: float = float(seconds)*gates.intended_rate*1000000000.0
	if not is_finite(ns) or ns >= 9223372036854775807.0: return {"ok":false,"reason":"CORE elapsed overflow."}
	if ns > 0.0 and ns < 0.5: return {"ok":false,"reason":"Elapsed input is below the supported nanosecond precision."}
	var interval := calendar_interval(owner,int(round(ns)))
	return calendar.ordinary(owner,interval) if not interval.is_empty() else {"ok":false,"reason":"No eligible calendar interval."}

func actor_formula_valid(scope: String, owner: Object, hook: String, operation: Dictionary) -> bool:
	# Only the composed CHAR owner may derive a baseline while entry is gated.
	if owner != actors or hook not in preload("res://scripts/rule/actor_formulas.gd").HOOKS or scope != _state.session or _publishing or _finishing or _blocked or not gates.safe: return false
	if actors.persistence != null and actors.persistence.validation_current(operation): return true
	if scope.is_empty(): return false
	var original: Variant = operation.get("core_ticket")
	if not original is Dictionary: return false
	if _state.phase in ["baseline","initializing"]: return original == ticket() and busy()
	return false # Ready-session consumers use the ordinary declared hook bindings.

func creation_formula_valid(owner: Object, hook: String, operation: Dictionary) -> bool:
	# Pre-session, read-only CHAR projection. No actor/session binding is created.
	return owner == creation and hook in preload("res://scripts/rule/actor_formulas.gd").HOOKS and _startup_ready and _state.application == "menu" and _state.session.is_empty() and not busy() and not _blocked and not _publishing and not _finishing and creation.current(operation.get("token",{}))

func snapshot() -> Dictionary:
	if _snapshot_view.is_empty():
		_snapshot_view = _state.duplicate(true)
		_snapshot_view.make_read_only()
	return _snapshot_view

## Point identity query: no detached state construction for hot owner checks.
func session_matches(scope: String) -> bool:
	return _state.session == scope

func busy() -> bool:
	return not _operation.is_empty()

## SAVE admission is synchronous on the owning thread, outside notifications and
## owner callbacks. The hold does not block presentation or another requester.
func begin_save_capture(owner: Object, scope: String) -> Dictionary:
	if owner != saves or _save_capture or _publishing or _finishing or _blocked or busy() or not _state.ready or _state.status != "alive" or scope != _state.session or not gates.safe or gates.blocked("save"):
		return {"ok":false,"kind":"unsettled","reason":"A ready living settled session is required for capture."}
	_save_capture = true
	var token := gates.acquire("save:capture",scope,["simulation","input"])
	return {"ok":true,"token":token}

func end_save_capture(owner: Object, token: int) -> void:
	if owner != saves: return
	gates.release(token,"save:capture")
	_save_capture = false

func layout_request_current(scope: String, original_ticket: Dictionary) -> bool:
	if crossing_current(original_ticket): return scope == _state.session
	if not original_ticket.is_empty():
		return layout_operation_owns(original_ticket) and scope == original_ticket.scope and _state.phase in ["preflight","initializing","reconstruction"]
	return not scope.is_empty() and scope == _state.session and _state.status == "alive" and not busy() and not _blocked

func layout_operation_owns(original_ticket: Dictionary) -> bool:
	if crossing_current(original_ticket): return true
	# LOC preparation retains its admission scope across replacement. General
	# complete_* callbacks still require their exact current phase ticket.
	return busy() and original_ticket.size() == 3 and original_ticket.get("id") == _operation.intent.id and original_ticket.get("generation") == _operation.generation and original_ticket.get("scope") in [_operation.intent.get("origin",""),_operation.scope]

func layout_activation_session(original_ticket: Dictionary) -> String:
	if crossing_current(original_ticket) and world.crossing.activating(original_ticket): return _state.session
	return str(_state.session) if layout_operation_owns(original_ticket) and _state.phase in ["initializing","reconstruction"] else ""

func cleanup_blocked() -> bool:
	return _blocked

func startup_route_changed(route: String) -> bool:
	if busy() or _blocked or not _state.session.is_empty():
		return false
	var phase := "menu" if route == "main_menu" else "setup" if route in ["mandatory_setup", "optional_setup", "package_recovery","startup_movie"] else "startup_recovery"
	_startup_ready = phase == "menu"
	# Startup synchronization can be delayed while a native course is busy. A
	# delayed menu projection must not replace the independent late-failure UI.
	if _state.application == "recovery" and phase == "menu": return true
	_commit({"application": phase}, "checked startup route: " + route, "menu_ready" if phase == "menu" else "")
	return true

func ticket() -> Dictionary:
	return {} if not busy() else {"id": _operation.intent.id, "generation": _operation.generation, "scope": _operation.scope}

func request(intent: Dictionary) -> Dictionary:
	var abandoning: bool = travel.active() and intent.get("mode") in ["shutdown","death"]
	if not _crossing.is_empty() and not abandoning: return {"kind":"busy","reason":"A location transition is in progress."}
	if travel.active() and not abandoning and not (travel.failed() and intent.get("mode")=="return"): return {"kind":"busy","reason":"Travel in progress."}
	if world.trade.locked(): return {"kind":"busy","reason":"Finish the committed trade with Retry before replacing this session."}
	if rest.pending(): return {"kind":"busy","reason":"Finish rest and required settlement before replacing this session."}
	if not _plain_data(intent):
		return {"kind": "invalid", "reason": "Intent must contain immutable value data, not runtime objects."}
	var captured := intent.duplicate(true)
	if not captured.get("selection",{}) is Dictionary:
		return {"kind":"invalid","reason":"Session selection must be a record."}
	if captured.get("selection",{}).has("creation") and (captured.get("mode") != "new" or not captured.selection.creation is Dictionary):
		return {"kind":"invalid","reason":"Creation requires a New Game submission."}
	var id := str(captured.get("id", ""))
	if id.is_empty():
		return {"kind": "invalid", "reason": "Request identity required."}
	if _receipts.has(id):
		var same: bool = creation.same_value(_receipts[id].intent,captured) if captured.get("selection",{}).has("creation") else _receipts[id].intent == captured
		return _receipts[id].result.duplicate(true) if same else {"kind": "invalid", "reason": "Identity reused with changed intent."}
	if _publishing or _finishing:
		return {"kind": "busy", "reason": "Lifecycle notification in progress; submit at a safe boundary."}
	if busy() or _blocked or _save_capture or saves.pending() or saves.restore.busy() or actors.persistence.busy():
		return {"kind": "busy", "reason": "Cleanup required." if _blocked else "Another session operation is active."}
	var mode := str(captured.get("mode", ""))
	if mode != "shutdown" and not _startup_ready:
		return {"kind": "unavailable", "reason": "Required startup checks and menu readiness are incomplete."}
	if gates.blocked("admission") and mode != "shutdown":
		return {"kind": "busy", "reason": "Shutdown is pending."}
	if mode not in ["new", "load", "return", "death", "shutdown"]:
		return {"kind": "unsupported", "reason": "Unsupported session mode."}
	if str(captured.get("origin", "")) != _state.session:
		return {"kind": "stale"}
	if mode == "death" and _state.status != "dead":
		return {"kind": "invalid", "reason": "CHAR-confirmed current-session death required."}
	_serial += 1
	_operation = {"intent": captured, "generation": _serial, "scope": _state.session, "prepared": {}}
	if mode == "load" and captured.get("selection",{}).get("schema") == "native-load-selection-v1": _operation["native_provider"] = weakref(provider)
	last_intent = captured.duplicate(true)
	var delivery := {"intent": captured, "result": {"kind": "pending", "id": id}}
	_receipts[id] = delivery
	randomness.suspend_operation(true)
	_operation_hold = gates.acquire("operation:" + id, "", ["simulation", "input", "save"])
	_commit({"operation": id, "phase": "preflight"}, "request admitted")
	if not busy() or _operation.intent.id != id or _state.phase != "preflight":
		return delivery.result.duplicate(true)
	if mode == "return" and _state.session.is_empty():
		_finish("Succeeded", "Already at menu; unchanged.")
		return delivery.result.duplicate(true)
	var current := ticket()
	if mode in ["new", "load"]:
		_operation.random_ticket = current.duplicate(true)
		var initialized: Dictionary = randomness.prepare(current, mode)
		if not _matches(current, "preflight"):
			return delivery.result.duplicate(true)
		if not initialized.ok:
			complete_preflight(current, initialized)
			return delivery.result.duplicate(true)
	if mode == "load" and captured.get("selection",{}).get("schema") == "native-load-selection-v1":
		# Allow the stock busy/cancel view to present before bounded owner-thread work.
		call_deferred("_prepare_native",current.duplicate(true),captured.selection.duplicate(true))
		return delivery.result.duplicate(true)
	var checked: Dictionary = {"ok": true} if mode in ["return", "death", "shutdown"] else provider.prepare(current, captured.duplicate(true))
	if not checked.get("pending", false):
		complete_preflight(current, checked)
	return delivery.result.duplicate(true)

func _prepare_native(value: Dictionary, selection: Dictionary) -> void:
	# Deferred calls may drain before drawing. A warm hall can otherwise
	# validate and finish in that same frame. Don't block on GPU presentation
	# (a minimized window may skip draws). Recheck cancellation after yielding.
	if DisplayServer.get_name() != "headless":
		await Engine.get_main_loop().process_frame
	if not _matches(value,"preflight"): return
	if _operation.native_provider.get_ref() != provider:
		complete_preflight(value,{"ok":false,"kind":"stale_context","reason":"The native entry provider changed. Retry with a fresh request."})
		return
	var result: Dictionary = saves.restore.prepare(provider,value,selection)
	complete_preflight(value,result)

func _matches(value: Dictionary, phase: String) -> bool:
	if not busy() or value != ticket() or _state.phase != phase:
		diagnostic.emit("Rejected stale session completion: " + phase)
		return false
	return true

func complete_preflight(value: Dictionary, result: Dictionary) -> bool:
	if _defer_completion("complete_preflight", value, result):
		return true
	if not _matches(value, "preflight"):
		return false
	if not result.get("ok", false):
		if _operation.intent.get("selection",{}).has("creation"): provider.cancel_preparation(value)
		_operation["failure_kind"] = result.get("kind","Failed")
		_finish("Failed", result.get("reason", "Preparation failed."))
		return true
	var selection: Dictionary = _operation.intent.get("selection",{})
	var native: bool = _operation.intent.mode == "load" and selection.get("schema") == "native-load-selection-v1"
	if native:
		var exact: Dictionary = saves.restore.attest(provider,value,int(result.get("prepared_input",0)))
		if not _matches(value,"preflight"): return false # A declaration callback may cancel.
		if not exact.ok or result.get("native_selection") != selection or exact.get("selection") != selection or result.get("calendar_state") != exact.get("calendar_state") or result.get("recovery_consequences",[]) != exact.get("recovery_consequences",[]) or result.get("entry_ready") != false:
			_operation["failure_kind"] = exact.get("kind","stale_candidate")
			provider.cancel_preparation(value)
			_finish("Failed",exact.get("reason","Preflight did not attest the exact captured native generation."))
			return true
	var consequences: Variant = result.get("recovery_consequences",[])
	if not consequences is Array or consequences.size() > 128 or consequences.any(func(row): return not row is Dictionary or row.size() != 3 or not row.get("owner") is String or row.owner.is_empty() or not row.get("policy") is String or row.policy.is_empty() or not row.get("text") is String or row.text.is_empty() or row.text.length() > 2048):
		provider.cancel_preparation(value)
		_finish("Failed","Preflight supplied an invalid recovery consequence disclosure.")
		return true
	if _operation.intent.mode in ["new","load"] and calendar.definitions != null:
		var clock_checked: Dictionary = calendar.preflight(_operation.intent.mode,result.get("calendar_state"))
		if not clock_checked.ok:
			provider.cancel_preparation(value)
			_finish("Failed",clock_checked.reason)
			return true
	_operation.prepared = result.duplicate(true)
	var prompt: bool = _state.status == "alive"
	if prompt and native:
		var policy: Dictionary = saves.policy(_state.session)
		prompt = policy.prompt_quick if selection.origin == "quick" else policy.prompt_manual
	if prompt:
		_commit({"phase": "confirmation"}, "Discard unsaved progress? No automatic save.")
	elif not consequences.is_empty():
		_commit({"phase":"disclosure"},"Prepared recovery consequences; cancellation remains available.")
	else:
		_begin_replacement()
	return true

func operation_details() -> Dictionary:
	if not busy(): return {}
	return {"ticket":ticket(),"selection":_operation.intent.get("selection",{}).duplicate(true),"consequences":_operation.get("prepared",{}).get("recovery_consequences",[]).duplicate(true),"reconstruction":_operation.get("reconstruction_progress",{}).duplicate(true),"completion":_operation.get("completion_phase","")}

func continue_disclosure(value: Dictionary) -> bool:
	if _publishing:
		var captured := value.duplicate(true)
		_deferred.append(func(): continue_disclosure(captured))
		return true
	if not _matches(value,"disclosure"): return false
	_begin_replacement()
	return true

func confirm(value: Dictionary, accepted: bool) -> bool:
	if _publishing:
		var captured := value.duplicate(true)
		_deferred.append(func(): confirm(captured, accepted))
		return true
	if not _matches(value, "confirmation"):
		return false
	if not accepted:
		_commit({"phase": "cancelling"}, "discard declined")
		provider.cancel_preparation(value)
		_finish("Cancelled", "Discard declined.")
	else:
		_begin_replacement()
	return true

func cancel(value: Dictionary) -> bool:
	if _publishing:
		var captured := value.duplicate(true)
		_deferred.append(func(): cancel(captured))
		return true
	if not busy() or ticket() != value or _state.phase not in ["preflight", "confirmation", "disclosure"]:
		return false
	_commit({"phase": "cancelling"}, "cancelling preparation")
	provider.cancel_preparation(value)
	_finish("Cancelled", "Cancelled before replacement; outgoing session retained.")
	return true

func _begin_replacement() -> void:
	var selection: Dictionary = _operation.intent.get("selection",{})
	if _operation.intent.mode == "load" and selection.get("schema") == "native-load-selection-v1":
		var original_ticket := ticket()
		var checked: Dictionary = saves.restore.attest(provider,original_ticket,int(_operation.prepared.get("prepared_input",0)))
		if not busy() or ticket() != original_ticket: return
		if not checked.ok or _operation.prepared.get("native_selection") != selection:
			_operation["failure_kind"] = checked.get("kind","stale_candidate")
			provider.cancel_preparation(ticket())
			_finish("Failed",checked.get("reason","The prepared native request changed before replacement."))
			return
		var qualified: Dictionary = reconstruction.prepare(provider,original_ticket,int(_operation.prepared.get("prepared_input",0)))
		if not busy() or ticket() != original_ticket: return
		if qualified.ok: qualified = saves.restore.seal_reconstruction(provider,original_ticket,int(_operation.prepared.get("prepared_input",0)))
		if not busy() or ticket() != original_ticket: return
		if not qualified.ok:
			_operation["failure_kind"] = qualified.kind
			_finish("Failed",qualified.reason)
			return
		_operation.native_original = original_ticket
		_operation.native_cleanup_provider = provider
	_commit({"phase": "replacement", "ready": false}, "Replacement started; cancellation unavailable.")
	_cleanup_scope(_state.session, "replace")

func _cleanup_scope(scope: String, purpose: String) -> void:
	_cleanup_serial += 1
	var cleanup_ticket := ticket()
	cleanup_ticket.cleanup_generation = _cleanup_serial
	var cleanup_provider: RefCounted = _scope_provider if not scope.is_empty() and _scope_provider != null else _operation.get("native_cleanup_provider",provider)
	_cleanup = {"scope": scope, "purpose": purpose, "ticket": cleanup_ticket.duplicate(true), "awaiting": true,"provider":cleanup_provider}
	if not scope.is_empty():
		_commit({"status": "ending", "ready": false}, "scope retiring")
		randomness.retire(scope)
		_formula_bindings.clear()
		_vital_bindings.clear()
		_activity_bindings.clear()
		_prevention_binding.clear()
		_effects_binding = null
		player_actor = ""
		_fresh_enemy_ticket.clear()
		_fresh_enemy_declaration.clear()
		_enemy_requesters.clear()
		enemy_requesters_changed.emit()
		retiring.emit(scope) # UI disconnects and retires session-owned requests first.
		gates.retire(scope)
	var checked: Dictionary = cleanup_provider.cleanup(cleanup_ticket.duplicate(true), scope)
	if not checked.get("pending", false):
		complete_cleanup(cleanup_ticket, checked)

func complete_cleanup(value: Dictionary, result: Dictionary) -> bool:
	if _defer_completion("complete_cleanup", value, result):
		return true
	if _cleanup.is_empty() or not _cleanup.awaiting or value != _cleanup.ticket:
		diagnostic.emit("Rejected stale cleanup completion")
		return false
	if not result.get("ok", false):
		_cleanup.awaiting = false
		_blocked = true
		gates.safe = false
		_commit({"application": "recovery", "ready": false, "phase": "cleanup_failed"}, "Unsafe cleanup: Retry Cleanup or Quit.")
		if busy():
			if _operation.has("native_original"):
				_operation.failure_cause = _operation.get("failure_kind","")
				_operation.failure_kind = "cleanup_failed"
			var reason: String = result.get("reason","Cleanup failed.")
			if _cleanup.purpose=="failure" and _operation.intent.get("selection",{}).has("creation"):
				# The attempt ends now. Only its draft may return to Overview
				# once cleanup succeeds, without a second terminal delivery.
				_cleanup.creator = creation.token()
				reason = _operation.get("entry_failure",reason)
			_finish("Failed",reason,true)
		return true
	var work := _cleanup.duplicate(true)
	_cleanup.clear()
	_blocked = false
	gates.safe = true
	var old: String = _state.session
	_scope_provider = null
	_death_authority = null
	gates.hud_bound = false
	_commit({"session": "", "status": "absent", "ready": false, "baseline_ready": false}, "scope safely ended", "session_ended" if not old.is_empty() else "", {"session": old, "reason": last_intent.get("mode", "failure")})
	if work.purpose == "failure" or not busy():
		var creator: bool = not creation.token().is_empty() and (work.get("creator")==creation.token() or (busy() and _operation.intent.get("selection",{}).has("creation")))
		_commit({"application": "menu" if creator else "recovery", "phase": "failed"}, "Safe cleanup complete. Retry, Main Menu or Quit.")
		if busy():
			_finish("Failed", _operation.get("entry_failure","Initialization failed; incomplete session cleaned."))
		return true
	if _operation.intent.mode in ["return", "death", "shutdown"]:
		_arrive_menu()
	else:
		_serial += 1
		_operation.scope = "session-%d" % _serial
		_scope_provider = provider
		if _operation.has("native_original"): _operation.native_cleanup_provider = provider
		_commit({"session": _operation.scope, "status": "initializing", "application": "session", "phase": "baseline"}, "clean replacement scope")
		if not busy() or _state.phase != "baseline":
			return true
		if _operation.has("native_original"):
			var transferred: Dictionary = saves.restore.transfer_reconstruction(provider,_operation.native_original,ticket())
			if not transferred.ok:
				_operation.failure_kind = transferred.kind
				# No transfer took place; release only this original input/lease.
				saves.restore.retire(_operation.native_original)
				complete_baseline(ticket(),transferred)
				return true
		if calendar.definitions != null:
			var initialized: Dictionary = calendar.initialize(ticket(),_operation.intent.mode,_operation.prepared.get("calendar_state"))
			if not initialized.ok:
				complete_baseline(ticket(),initialized)
				return true
		if _operation.has("native_original"):
			var started: Dictionary = reconstruction.begin(provider,ticket())
			if not started.ok: complete_baseline(ticket(),started)
			return true
		var checked: Dictionary = provider.initialize_baseline(ticket())
		if not checked.get("pending", false):
			complete_baseline(ticket(), checked)
	return true

func reconstruction_early_ready(value: Dictionary) -> bool:
	if not _matches(value,"baseline") or not _operation.has("native_original") or not reconstruction.early_ready(value): return false
	if _operation.get("native_baseline_started",false): return false
	_operation.native_baseline_started = true
	var checked: Dictionary = provider.initialize_baseline(value.duplicate(true))
	if not checked.get("pending",false): complete_baseline(value,checked)
	return true

func reconstruction_progress(value: Dictionary, phase: String, participant: String) -> void:
	if ticket() != value or not _operation.has("native_original"): return
	_operation.reconstruction_progress = {"phase":phase,"participant":participant}
	_commit({},"native reconstruction: "+phase)

func bind_restored_character(owner: Object, packet: Dictionary, player: String) -> bool:
	if owner != actors.persistence or not reconstruction.participant_current(owner,packet) or packet.phase != "hydrate" or packet.participant != "base/character" or not actors.vital_projection(packet.ticket.scope,player).ok: return false
	if _operation.has("restored_player") and _operation.restored_player != player: return false
	_operation.restored_player = player
	player_actor = player
	return true

func complete_reconstruction(value: Dictionary, result: Dictionary) -> bool:
	if _defer_completion("complete_reconstruction",value,result): return true
	if not busy() or ticket() != value or not _operation.has("native_original") or _state.phase not in ["baseline","initializing"]: return false
	if reconstruction.result(value) != result: return false
	if not result.get("ok",false):
		_operation.failure_kind = result.get("kind","reconstruction_failed")
		_operation.reconstruction_failure = result.duplicate(true)
		_commit({"ready":false,"phase":"replacement"},result.get("reason","Native reconstruction failed."))
		_cleanup_scope(_state.session,"failure")
		return true
	_operation.reconstruction_result = result.duplicate(true)
	if _operation.intent.get("reconstruction_course") != "phase-only-v1":
		_commit({"ready":false,"phase":"initializing"},"Required native completion remains covered.")
		completion.begin(value,result)
		return true
	_commit({"ready":false,"phase":"reconstruction"},"Reconstruction complete; derived/UI/input readiness remains pending.")
	return true

func native_completion_progress(packet: Dictionary) -> void:
	if completion.progress_current(provider,packet,packet.phase):
		_operation.completion_phase = packet.phase
		_commit({},"native completion: "+packet.phase)

func install_native_runtime(owner: Object, packet: Dictionary, services: Array) -> Dictionary:
	if not completion.participant_current(owner,packet,"runtime"): return {"ok":false,"reason":"Exact runtime completion permit required."}
	_operation.native_runtime_permit = packet.duplicate(true)
	var quest_revision: String = quests.persistence.save_revision(packet.ticket.scope) if not quests.scope.is_empty() else ""
	var continuation: Dictionary = randomness.staged_quest(packet) if not quest_revision.is_empty() else {}
	var accepted := complete_readiness(packet.ticket,{"ok":true,"services":services})
	if not busy() or ticket() != packet.ticket: return {"ok":false,"reason":"Runtime binding failed or retired."}
	_operation.erase("native_runtime_permit")
	var ready: bool = accepted and _operation.get("native_runtime_ready",false)
	if ready and not quest_revision.is_empty():
		if continuation.is_empty() or continuation!=randomness.staged_quest(packet): return {"ok":false,"reason":"QUEST random continuation changed during binding."}
		if quest_revision!=quests.persistence.save_revision(packet.ticket.scope): return {"ok":false,"reason":"QUEST facts changed during runtime binding."}
		if not quests.persistence.Restore.resume_runtime(quests,owner,packet): return {"ok":false,"reason":"QUEST runtime scope changed."}
	return {"ok":ready and completion.attest(self,packet)}

func complete_native_entry(value: Dictionary, result: Dictionary) -> bool:
	if _defer_completion("complete_native_entry",value,result): return true
	if not busy() or ticket() != value or not _operation.has("native_original") or completion.result(value) != result or result.is_empty(): return false
	if not result.get("ok",false) or not _operation.get("native_runtime_ready",false):
		_operation.failure_kind = result.get("kind","completion_failed")
		_operation.completion_failure = result.duplicate(true)
		_commit({"ready":false,"phase":"replacement"},result.get("reason","Required native readiness failed."))
		_cleanup_scope(_state.session,"failure")
		return true
	if not completion.current(): return false
	randomness.suspend_operation(false)
	_commit({"status":"alive","ready":true,"phase":"ready"},"native session ready","session_restored")
	_finish("Succeeded","Required native readiness completed.")
	return true

## Phase-course review ends by cleaning the incomplete scope, never by revealing
## gameplay or allowing escalation to a playable replacement.
func end_reconstruction_review(value: Dictionary) -> bool:
	if _publishing or not busy() or ticket() != value or _state.phase not in ["baseline","initializing","reconstruction"] or not _operation.has("native_original") or _operation.intent.get("reconstruction_course") != "phase-only-v1": return false
	_operation.failure_kind = "completion_unavailable"
	_commit({"phase":"replacement","ready":false},"Ending gated reconstruction review.")
	_cleanup_scope(_state.session,"failure")
	return true

func complete_baseline(value: Dictionary, result: Dictionary) -> bool:
	if _defer_completion("complete_baseline", value, result):
		return true
	if not _matches(value, "baseline"):
		return false
	if result.get("ok",false) and _operation.has("native_original") and (not _operation.get("native_baseline_started",false) or not reconstruction.early_ready(value)): return false
	var checked := validate_bindings(result.get("services", []))
	if not result.get("ok", false) or not checked.ok:
		if _operation.intent.get("selection",{}).has("creation"):
			_operation.entry_failure = result.get("reason",checked.get("reason","Required readiness failed."))
		_commit({"ready": false, "phase": "replacement"}, result.get("reason",checked.get("reason","Required baseline initialization failed.")))
		_cleanup_scope(_state.session, "failure")
		return true
	_commit({"baseline_ready": true}, "required baseline owners initialized", "baseline_ready")
	_commit({"phase": "initializing"}, "entry owner placement/restoration/readiness")
	if not busy() or _state.phase != "initializing":
		return true
	if _operation.has("native_original"):
		var resumed: Dictionary = reconstruction.resume(ticket())
		if not resumed.ok: complete_reconstruction(ticket(),resumed)
		return true
	var ready: Dictionary = provider.initialize(ticket(), _operation.prepared.duplicate(true))
	if not ready.get("pending", false):
		complete_readiness(ticket(), ready)
	return true

func retry_trade(scope: String) -> Dictionary:
	if not session_matches(scope) or not world.trade.pending(): return {"ok":false,"kind":"obsolete"}
	return world.trade.retry()

func retry_cleanup() -> bool:
	if _publishing:
		_deferred.append(retry_cleanup)
		return true
	if not _blocked or _cleanup.is_empty() or _cleanup.awaiting:
		return false
	_cleanup_serial += 1
	_cleanup.ticket = _cleanup.ticket.duplicate(true)
	_cleanup.ticket.cleanup_generation = _cleanup_serial
	_cleanup.awaiting = true
	var checked: Dictionary = _cleanup.provider.cleanup(_cleanup.ticket.duplicate(true), _cleanup.scope)
	if not checked.get("pending", false):
		complete_cleanup(_cleanup.ticket, checked)
	return true

## Narrow ITEM participant composition during an existing gated load. This does
## not admit gameplay or implement SAVE's transport/phased room orchestration.
func bind_item_restore_participants(value: Dictionary, services: Array) -> Dictionary:
	if _publishing or _finishing: return {"ok":false,"kind":"busy"}
	if not _matches(value,"initializing") or _operation.intent.mode != "load": return {"ok":false,"kind":"stale_session"}
	var checked := validate_bindings(services)
	if not checked.ok: return checked
	if _operation.has("item_restore_services") and _operation.item_restore_services != services: return {"ok":false,"kind":"request_conflict"}
	var bound: Dictionary = items.bind_services(_state.session,services)
	if bound.ok: _operation.item_restore_services = services.duplicate()
	return bound

func complete_readiness(value: Dictionary, result: Dictionary) -> bool:
	if _operation.has("opening"): return false
	if _defer_completion("complete_readiness", value, result):
		return true
	if not _matches(value, "initializing"):
		return false
	if _operation.has("native_original"):
		if not completion.participant_current(provider,_operation.get("native_runtime_permit",{}),"runtime"): return false
	if result.get("ok",false) and _operation.has("item_restore_services") and ((not _operation.has("native_original") and _operation.item_restore_services != result.get("services")) or not items.persistence.restore_ready(value)):
		diagnostic.emit("Required ITEM restore participant is unresolved; initialization remains gated.")
		return false
	if result.get("ok",false) and _operation.has("placement_ticket"):
		if not is_instance_valid(placement) or not placement.placement_ready(_operation.placement_ticket,_state.session):
			if _operation.intent.get("selection",{}).has("creation"):
				result = {"ok":false,"reason":"Starting position changed. Retry Begin Game."}
			else:
				diagnostic.emit("Required MOVE placement is unresolved; initialization remains gated.")
				return false
	var checked := validate_bindings(result.get("services", []))
	if not result.get("ok", false) or not checked.ok:
		if _operation.intent.get("selection",{}).has("creation"):
			_operation.entry_failure = result.get("reason",checked.get("reason","Required readiness failed."))
		_commit({"ready": false, "phase": "replacement"}, result.get("reason", checked.get("reason", "Required readiness failed.")))
		_cleanup_scope(_state.session, "failure")
		return true
	var sensory_binding: Dictionary = _bind_runtime_owner(sensing,result.services)
	if not sensory_binding.ok:
		_commit({"ready":false,"phase":"replacement"},sensory_binding.kind)
		_cleanup_scope(_state.session,"failure")
		return true
	var bound_services: Array = result.services.duplicate()
	if magic.definitions != null: bound_services.append(casting.service_binding())
	if magic.definitions != null: bound_services.append(health_effects.service_binding())
	if magic.definitions != null: bound_services.append(timed_effects.service_binding())
	if magic.definitions != null: bound_services.append(conditions.service_binding())
	if magic.definitions != null: bound_services.append(object_spells.service_binding())
	if magic.definitions != null: bound_services.append(resource_consequences.service_binding())
	var physical_services: Array = result.services.duplicate()
	if magic.definitions != null: physical_services.append(conditions.service_binding())
	var physical_binding: Dictionary = _bind_runtime_owner(physical,physical_services)
	if not physical_binding.ok:
		_commit({"ready":false,"phase":"replacement"},physical_binding.kind)
		_cleanup_scope(_state.session,"failure")
		return true
	if physical_binding.available: bound_services.append(physical.service_binding())
	var player_binding: Dictionary = _bind_runtime_owner(player_combat,result.services)
	if not player_binding.ok:
		_commit({"ready":false,"phase":"replacement"},player_binding.kind)
		_cleanup_scope(_state.session,"failure")
		return true
	if player_binding.available: bound_services.append(player_combat.service_binding())
	var attack_binding: Dictionary = _bind_runtime_owner(combat,result.services)
	if not attack_binding.ok:
		_commit({"ready":false,"phase":"replacement"},attack_binding.kind)
		_cleanup_scope(_state.session,"failure")
		return true
	if attack_binding.available: bound_services.append(combat.service_binding())
	var movement_binding: Dictionary = _bind_runtime_owner(movement,result.services)
	if not movement_binding.ok:
		_commit({"ready":false,"phase":"replacement"},movement_binding.kind)
		_cleanup_scope(_state.session,"failure")
		return true
	if movement_binding.available:
		bound_services.append(movement.service_binding())
		bound_services.append(movement.falls.service_binding())
	var spell_binding: Dictionary = _bind_runtime_owner(enemy_spells,result.services)
	if not spell_binding.ok:
		_commit({"ready":false,"phase":"replacement"},spell_binding.kind)
		_cleanup_scope(_state.session,"failure")
		return true
	if spell_binding.available: bound_services.append(enemy_spells.service_binding())
	if sensory_binding.available: bound_services.append(sensing.service_binding())
	var composed_bindings := validate_bindings(bound_services)
	if not composed_bindings.ok:
		_commit({"ready":false,"phase":"replacement"},composed_bindings.reason)
		_cleanup_scope(_state.session,"failure")
		return true
	var formula_bindings := _validate_formula_bindings(bound_services)
	var item_bindings: Dictionary = items.bind_services(_state.session,result.services)
	if not item_bindings.ok:
		_commit({"ready":false,"phase":"replacement"},item_bindings.reason)
		_cleanup_scope(_state.session,"failure")
		return true
	var status_services: Array = result.services.duplicate()
	if magic.definitions != null: status_services.append(conditions.service_binding())
	var status_bound: Dictionary = status_info.bind(_state.session,status_services)
	if not status_bound.ok:
		_commit({"ready":false,"phase":"replacement"},"Invalid Status section declaration")
		_cleanup_scope(_state.session,"failure")
		return true
	if calendar.definitions != null:
		if magic.definitions != null:
			# QUEST hydration already indexed the exact and recurring deadlines.
			if quests.scope!=_state.session: quests.book.reset(_state.session)
			timed_effects.bind(_state.session)
			recall.bind(_state.session)
			conditions.bind(_state.session)
			object_spells.bind(_state.session)
		var rest_services: Array = result.services.duplicate()
		rest_services.append(actors.advancement.service_binding())
		if magic.definitions!=null: rest_services.append(quests.service_binding())
		if magic.definitions != null: rest_services.append(casting.service_binding())
		if magic.definitions != null: rest_services.append(health_effects.service_binding())
		if magic.definitions != null: rest_services.append(timed_effects.service_binding())
		if magic.definitions != null: rest_services.append(conditions.service_binding())
		var rest_bound: Dictionary = rest.bind(_state.session,rest_services)
		var calendar_services: Array = result.services.duplicate()
		if magic.definitions != null: calendar_services.append(timed_effects.service_binding())
		if magic.definitions != null: calendar_services.append(resource_consequences.service_binding())
		if rest_bound.get("available",false): calendar_services.append(rest.service_binding())
		if magic.definitions!=null: calendar_services.append(travel.service_binding())
		var calendar_bindings: Dictionary = calendar.bind_activities(calendar_services) if rest_bound.ok else rest_bound
		if not calendar_bindings.ok:
			_commit({"ready":false,"phase":"replacement"},calendar_bindings.reason)
			_cleanup_scope(_state.session,"failure")
			return true
	if not formula_bindings.ok:
		_commit({"ready":false,"phase":"replacement"},formula_bindings.reason)
		_cleanup_scope(_state.session,"failure")
		return true
	bound_services.append({"owner":"CHAR","lifetime":"session","ready":true,"provider":actors.rest,"vital_intake":"guild-recharge"})
	var vital_bindings := _validate_vital_bindings(bound_services)
	if not vital_bindings.ok:
		_commit({"ready":false,"phase":"replacement"},vital_bindings.reason)
		_cleanup_scope(_state.session,"failure")
		return true
	var corpse_bindings: Dictionary = corpses.bind_services(self,_state.session,result.services,quests)
	if corpse_bindings.ok: corpse_bindings = interactions.bind_services(_state.session,result.services)
	if not corpse_bindings.ok:
		_commit({"ready":false,"phase":"replacement"},corpse_bindings.kind)
		_cleanup_scope(_state.session,"failure")
		return true
	var enemy_services: Array = result.services.duplicate()
	if rest.policy.has("encounters"): enemy_services.append(enemies.ambient.service_binding())
	var enemy_bindings := _bind_enemy_requesters(enemy_services)
	if not enemy_bindings.ok:
		_commit({"ready":false,"phase":"replacement"},enemy_bindings.reason)
		_cleanup_scope(_state.session,"failure")
		return true
	var random_services: Array = enemy_services.duplicate()
	if physical_binding.available: random_services.append(physical.service_binding())
	if player_binding.available: random_services.append(player_combat.service_binding())
	if attack_binding.available: random_services.append(combat.service_binding())
	if movement_binding.available: random_services.append(movement.service_binding())
	random_services.append(enemies.service_binding())
	random_services.append(civilians.service_binding())
	random_services.append({"provider":conversation,"lifetime":"session","ready":true,"random_purposes":["npc-dialogue"]})
	random_services.append({"provider":factions,"lifetime":"session","ready":true,"random_purposes":["fact-politics","economy"]})
	random_services.append(climate.service_binding())
	if magic.definitions!=null: random_services.append(quests.service_binding())
	if sensory_binding.available: random_services.append(sensing.service_binding())
	if magic.definitions != null: random_services.append(health_effects.service_binding())
	if magic.definitions != null: random_services.append(conditions.service_binding())
	if magic.definitions != null: random_services.append(object_spells.service_binding())
	if spell_binding.available: random_services.append(enemy_spells.service_binding())
	var activated: Dictionary = randomness.activate(_operation.random_ticket, _state.session, random_services)
	var activity_bindings := _validate_activity_bindings(result.services)
	if not activity_bindings.ok:
		_commit({"ready":false,"phase":"replacement"},activity_bindings.reason)
		_cleanup_scope(_state.session,"failure")
		return true
	if not activated.ok:
		_commit({"ready": false, "phase": "replacement"}, activated.reason)
		_cleanup_scope(_state.session, "failure")
		return true
	if preferences != null:
		var preference_result: Dictionary = preferences.activate("next_session", self, value)
		if not preference_result.ok:
			_commit({"ready":false,"phase":"replacement"}, "Required preference boundary consumer rejected activation.")
			_cleanup_scope(_state.session, "failure")
			return true
	_formula_bindings = formula_bindings.bindings
	_vital_bindings = vital_bindings.bindings
	_activity_bindings = activity_bindings.bindings
	_prevention_binding = {}
	_effects_binding = null
	player_actor = ""
	for service: Dictionary in bound_services:
		if service.has("disclosed_effects"):
			if typeof(service.disclosed_effects) != TYPE_BOOL or (service.disclosed_effects and (_effects_binding != null or service.owner != "MAGIC" or service.lifetime != "session" or typeof(service.get("ready")) != TYPE_BOOL or not service.ready or not service.provider.has_method("disclosed_effects") or not service.provider.has_method("disclosed_effects_revision"))):
				_commit({"ready":false,"phase":"replacement"},"Malformed disclosed-effect binding.")
				_cleanup_scope(_state.session,"failure")
				return true
			if service.disclosed_effects: _effects_binding = weakref(service.provider)
		if service.has("player_actor"):
			if service.provider != actors or not service.player_actor is String or not actors.vital_projection(_state.session,service.player_actor).ok:
				_commit({"ready":false,"phase":"replacement"},"Malformed player HUD binding.")
				_cleanup_scope(_state.session,"failure")
				return true
			player_actor = service.player_actor
		if service.has("death_prevention"):
			if not _prevention_binding.is_empty() or service.owner not in ["FACT","MAGIC","ITEM","CHAR"] or service.lifetime != "session" or typeof(service.get("ready")) != TYPE_BOOL or not service.ready or not service.death_prevention is String or not preload("res://scripts/mod/package_library.gd").valid_id(service.death_prevention) or not service.provider.has_method("lethal_sources") or not service.provider.has_method("lethal_evaluate") or not service.provider.has_method("lethal_consume"):
				_commit({"ready":false,"phase":"replacement"},"Malformed prevention-directory binding.")
				_cleanup_scope(_state.session,"failure")
				return true
			_prevention_binding = {"id":service.death_prevention,"owner":weakref(service.provider)}
	if not player_actor.is_empty() and calendar.definitions != null and magic.definitions != null:
		var standing: Dictionary = factions.bind(_state.session,_operation.has("native_original"),bound_services)
		if not standing.ok:
			_commit({"ready":false,"phase":"replacement"},standing.reason)
			_cleanup_scope(_state.session,"failure")
			return true
		factions.reaction_targets.connect(conversation.standing_changed)
		var passives: Dictionary = timed_effects.career.bind()
		if not passives.ok:
			_commit({"ready":false,"phase":"replacement"},passives.get("reason","Career passive activation failed."))
			_cleanup_scope(_state.session,"failure")
			return true
	if not _operation.has("native_original"): randomness.suspend_operation(false)
	_death_authority = result.get("death_authority")
	var save_policy: Dictionary = saves.activate_policy(_state.session)
	if not save_policy.ok:
		_commit({"ready":false,"phase":"replacement"},save_policy.get("reason","Save policy activation failed."))
		_cleanup_scope(_state.session,"failure")
		return true
	if _operation.has("native_original"):
		_operation.native_runtime_ready = true
		return true
	if _operation.intent.get("selection",{}).has("creation"):
		if not _created_ready(value):
			return _opening_failed("The starting position or region changed during loading.")
		_operation.opening = quests.opening
		quests.opening.begin(self,value,result.get("opening",{}))
		return true
	return _publish_ready()

func _created_ready(value: Dictionary) -> bool:
	var pose: Dictionary = placement.snapshot()
	return world.playable(value.scope) and pose.has("shape") and placement.prepared_capsule_current(pose,pose.shape) and provider.created_view_ready(value.scope,pose) and economy.ready(value.scope,world._state.knowledge.discovery.character) and world.regional(value.scope).ok

func _opening_failed(reason: String) -> bool:
	_operation.entry_failure = reason
	_commit({"ready":false,"phase":"replacement"},reason)
	_cleanup_scope(_state.session,"failure")
	return true

func finish_opening(owner: RefCounted, value: Dictionary, reason: String) -> void:
	if owner!=quests.opening or not owner.current() or ticket()!=value: return
	if reason!="":
		_opening_failed(reason)
		return
	if not owner.sealed or owner.producing or owner._continuation!="" or not owner._waiting.is_empty() or not owner._queue.is_empty() or not quests.messages.pending.is_empty(): return
	if not _created_ready(value) or not quests.current() or saves.current_character()!=quests._character:
		_opening_failed("The starting location or character changed during the opening.")
		return
	_operation.erase("opening")
	quests.opening = preload("res://scripts/quest/opening.gd").new(quests)
	provider._mark("readiness")
	_publish_ready()

func _publish_ready() -> bool:
	items._fresh_inventory.clear() # Its only consumer was this covered initialization.
	_fresh_enemy_ticket.clear()
	_fresh_enemy_declaration.clear()
	_commit({"status": "alive", "ready": true, "phase": "ready"}, "session ready", "session_restored" if _operation.intent.mode == "load" else "new_session_ready")
	_finish("Succeeded", "Required readiness completed.")
	return true

func _bind_runtime_owner(owner: RefCounted, services: Array) -> Dictionary:
	var native: bool = _operation.has("native_original")
	var before: Dictionary = owner.native_capture() if native else {}
	if native and not before.get("ok",false): return {"ok":false,"kind":"unsettled_native_runtime"}
	var bound: Dictionary = owner.bind(_state.session,services)
	if native and (not completion.current() or not preload("res://scripts/data/actor_input_formats.gd").equal_input(before,owner.native_capture())): return {"ok":false,"kind":"native_runtime_changed_history"}
	return bound

func validate_bindings(services: Array) -> Dictionary:
	# Inventory is declared by the mode owner, not inferred from object names.
	var roles: Dictionary = {}
	for service: Dictionary in services:
		var role := str(service.get("role", ""))
		if role.is_empty() or service.get("owner", "").is_empty() or service.get("lifetime", "") not in ["session", "location"]:
			return {"ok": false, "reason": "Invalid service declaration."}
		roles[role] = roles.get(role, 0) + 1
	for service: Dictionary in services:
		var valid: bool = roles[service.role] == 1 and service.get("ready", false) and is_instance_valid(service.get("provider"))
		if not valid:
			if service.get("required", true) or service.get("fallback", "").is_empty():
				return {"ok": false, "reason": "Missing/ambiguous required binding: " + service.role}
			diagnostic.emit("Optional capability disabled: " + service.role)
		for dependency: String in service.get("dependencies", []):
			if not roles.has(dependency):
				return {"ok": false, "reason": "Missing dependency: " + dependency}
	return {"ok": not services.is_empty(), "reason": "Mode owner must declare required services."}

func _validate_formula_bindings(services: Array) -> Dictionary:
	var bindings: Dictionary = {}
	for service: Dictionary in services:
		var hooks: Variant = service.get("formula_hooks",[])
		if not hooks is Array:
			return {"ok":false,"reason":"Invalid formula consumer declaration."}
		if hooks.is_empty():
			continue
		var owner: Object = service.get("provider")
		if service.lifetime != "session" or not service.get("ready",false) or not is_instance_valid(owner) or not owner.has_method("formula_operation_current"):
			return {"ok":false,"reason":"Formula consumers require a session owner and current-operation validator."}
		if bindings.has(owner.get_instance_id()):
			return {"ok":false,"reason":"Declare one complete formula binding per owner."}
		var names: Array = []
		for hook: Variant in hooks:
			if not hook is String or hook.is_empty() or hook in names:
				return {"ok":false,"reason":"Invalid/duplicate formula consumer hook."}
			if formulas == null or not formulas.active().get("locked",false) or not formulas.active().winners.has(hook):
				return {"ok":false,"reason":"Required formula hook is not published for this application."}
			names.append(hook)
		bindings[owner.get_instance_id()] = {"owner":weakref(owner),"hooks":names}
	return {"ok":true,"bindings":bindings}

func formula_owner_valid(scope: String, owner: Object, hook: String) -> bool:
	# A live return already has a ready-session binding. Check it first on
	# every call, including after callbacks. Only the independent initialization
	# grant needs to walk the visit lease. RNG still requires its own permit.
	if _state.ready and is_instance_valid(owner) and not scope.is_empty() and scope == _state.session and gates.safe and not busy() and not _publishing and not _finishing:
		if hook=="trade.rise-score": return owner==factions.politics.market.provider and factions._busy
		if hook in preload("res://scripts/rule/trade_price.gd").HOOKS: return owner==world.trade and world.trade.active()
		var binding: Dictionary = _formula_bindings.get(owner.get_instance_id(),{})
		if not binding.is_empty() and binding.owner.get_ref() == owner and hook in binding.hooks: return true
	return owner == items and hook in preload("res://scripts/rule/item_formulas.gd").HOOKS and item_initialization_current(scope)

func _validate_vital_bindings(services: Array) -> Dictionary:
	var bindings := {}
	var identities := {}
	for service: Dictionary in services:
		if not service.has("vital_intake"): continue
		var id: Variant = service.vital_intake
		var owner: Object = service.get("provider")
		if not id is String or not preload("res://scripts/mod/package_library.gd").valid_id(id) or identities.has(id) or service.owner not in ["COMBAT","MAGIC","ITEM","CHAR","MOVE"] or service.lifetime != "session" or not is_instance_valid(owner) or not owner.has_method("vital_operation_current") or bindings.has(owner.get_instance_id()):
			return {"ok":false,"reason":"Vital intake requires one explicit eligible session owner binding and stable consumer handle."}
		identities[id] = true
		bindings[owner.get_instance_id()] = {"owner":weakref(owner),"id":id,"domain":service.owner}
	return {"ok":true,"bindings":bindings}

func vital_consumer(scope: String, owner: Object, id: String) -> Dictionary:
	if not is_instance_valid(owner) or scope.is_empty() or scope != _state.session or not _state.ready or _state.status != "alive" or not gates.safe or busy() or _publishing or _finishing:
		return {}
	var binding: Dictionary = _vital_bindings.get(owner.get_instance_id(),{})
	if binding.is_empty() or binding.owner.get_ref() != owner or binding.id != id: return {}
	return {"id":id,"domain":binding.domain}

func required_service_lost(scope: String, role: String) -> bool:
	if scope != _state.session or scope.is_empty() or _state.status == "ending":
		return false
	gates.safe = false
	if _publishing:
		_deferred.append(func(): required_service_lost(scope, role))
		return true
	_commit({"ready": false, "application": "recovery"}, "Required service lost: " + role)
	return true

func _validate_activity_bindings(services: Array) -> Dictionary:
	var bindings := {}
	var domains := {"motion":["MOVE"],"interval":["TIME"],"traits":["CHAR","MAGIC"],"threat":["NPC","COMBAT"],"time":["TIME"],"recovery":["CHAR","MAGIC"],"resolution":["CHAR"],"lethal":["CHAR"]}
	for service: Dictionary in services:
		if not service.has("actor_activity"): continue
		var declaration: Variant = service.actor_activity
		var owner: Object = service.get("provider")
		if not declaration is Dictionary or declaration.size() != 2 or not preload("res://scripts/mod/package_library.gd").valid_id(declaration.get("id")) or bindings.has(declaration.id) or not declaration.get("roles") is Array or declaration.roles.is_empty() or not is_instance_valid(owner) or not owner.has_method("activity_current") or service.lifetime != "session" or not service.get("ready",false):
			return {"ok":false,"reason":"Explicit ready activity owner and complete binding required."}
		var seen := {}
		for role: Variant in declaration.roles:
			if not role is String or not domains.has(role) or service.owner not in domains[role] or seen.has(role): return {"ok":false,"reason":"Invalid activity role/domain."}
			seen[role] = true
		bindings[declaration.id] = {"owner":weakref(owner),"roles":declaration.roles.duplicate()}
	return {"ok":true,"bindings":bindings}

func activity_owner(scope: String, owner: Object, id: String, role: String) -> bool:
	if not is_instance_valid(owner) or scope.is_empty() or scope != _state.session or not _state.ready or _state.status != "alive" or not gates.safe or busy() or _publishing or _finishing: return false
	var binding: Dictionary = _activity_bindings.get(id,{})
	return not binding.is_empty() and binding.owner.get_ref() == owner and role in binding.roles

func confirm_death(scope: String, authority: RefCounted) -> bool:
	if _publishing:
		_deferred.append(func(): confirm_death(scope, authority))
		return true
	if scope != _state.session or _state.status != "alive" or authority == null or authority != _death_authority:
		return false # Actual CHAR provider must own this entry authority at integration.
	_commit({"status": "dead", "ready": false}, "authoritative death", "confirmed_death")
	return true

func lethal_consumer(scope: String, owner: Object, id: String) -> bool:
	if not is_instance_valid(owner) or scope.is_empty() or scope != _state.session or _state.status not in ["alive","dead"] or not gates.safe or busy() or _publishing or _finishing: return false
	var binding: Dictionary = _vital_bindings.get(owner.get_instance_id(),{})
	return not binding.is_empty() and binding.owner.get_ref() == owner and binding.id == id

func lethal_resolution_current(scope: String, authority: RefCounted, allow_dead := false) -> bool:
	return authority == actors and not scope.is_empty() and scope == _state.session and (_state.status == "alive" or (allow_dead and _state.status == "dead")) and gates.safe and not busy() and not _publishing and not _finishing

func prevention_provider(scope: String) -> Dictionary:
	if scope != _state.session or _state.status != "alive" or _prevention_binding.is_empty(): return {}
	var owner: Object = _prevention_binding.owner.get_ref()
	return {} if owner == null else {"id":_prevention_binding.id,"provider":owner}

func confirm_actor_death(scope: String, authority: RefCounted, actor: String, event: Dictionary) -> bool:
	# This narrow authority belongs exclusively to the lifecycle's composed CHAR.
	if authority != actors or scope != _state.session or _state.status != "alive": return false
	if not actors.death_fact_current(scope,actor,event): return false
	if _publishing or _finishing: return false
	if actors.enemy_construction_present(scope,actor): return enemies.confirm_defeat(actors,scope,actor,event)
	if not player_actor.is_empty() and actor != player_actor: return false
	_commit({"status":"dead","ready":false},"authoritative CHAR death","confirmed_death")
	return true

func disclosed_effects(scope: String, actor: String, labels := {}) -> Dictionary:
	if scope != _state.session or scope.is_empty() or _effects_binding == null: return {}
	var provider: Object = _effects_binding.get_ref()
	if provider == null or not provider.has_method("disclosed_effects"): return {}
	var result: Variant = provider.disclosed_effects(scope,actor,labels) if provider == timed_effects else provider.disclosed_effects(scope,actor)
	return result.duplicate(true) if result is Dictionary else {}

func disclosed_effects_revision(scope: String, actor: String) -> int:
	if scope != _state.session or scope.is_empty() or _effects_binding == null: return -1
	var provider: Object = _effects_binding.get_ref()
	if provider == null or not provider.has_method("disclosed_effects_revision"): return -1
	var revision: Variant = provider.disclosed_effects_revision(scope,actor)
	return revision if typeof(revision) == TYPE_INT and revision >= 0 and revision <= 1000000000 else -1

func _plain_data(value: Variant, owner_ticket := false) -> bool:
	if value is Dictionary:
		for key: Variant in value:
			# GDScript dot assignment gives owner receipts StringName keys. They
			# are immutable values; raw external session intents keep String keys.
			if not (key is String or (owner_ticket and key is StringName)) or not _plain_data(value[key],owner_ticket):
				return false
		return true
	if value is Array:
		for item: Variant in value:
			if not _plain_data(item,owner_ticket):
				return false
		return true
	return typeof(value) in [TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING]

func _arrive_menu() -> void:
	if _operation.intent.mode == "shutdown":
		_commit({"application": "ending"}, "safe shutdown teardown complete")
		_finish("Succeeded", "Safe shutdown teardown complete.")
	elif _operation.intent.mode == "death":
		_commit({"phase": "presentation"}, "independent death presentation")
		var checked: Dictionary = provider.death_presentation(ticket())
		if checked.get("pending", false):
			return
		complete_presentation(ticket(), checked)
	else:
		_open_menu()

func complete_presentation(value: Dictionary, result: Dictionary) -> bool:
	if _defer_completion("complete_presentation", value, result):
		return true
	if not _matches(value, "presentation"):
		return false
	_open_menu() # Failed/missing playback bypasses with no replacement death notice.
	return true

func _open_menu() -> void:
	_commit({"phase": "menu"}, "preparing usable menu")
	var checked: Dictionary = provider.open_menu(ticket())
	if not checked.get("pending", false):
		complete_menu(ticket(), checked)

func complete_menu(value: Dictionary, result: Dictionary) -> bool:
	if _defer_completion("complete_menu", value, result):
		return true
	if not _matches(value, "menu"):
		return false
	if not result.get("ok", false):
		_menu_recovery = {"reason": _operation.intent.mode}
		_commit({"application": "recovery"}, "Menu failed: Retry, Return to Setup or Quit.")
		_finish("Failed", result.get("reason", "Menu unavailable."))
	else:
		_menu_recovery.clear()
		_commit({"application": "menu"}, "usable menu", "menu_ready")
		_finish("Succeeded", "Menu ready.")
	return true

func recover_menu() -> bool:
	if _publishing:
		_deferred.append(recover_menu)
		return true
	if busy() or _blocked or not _state.session.is_empty() or not _startup_ready:
		return false
	# Cleanup and presentation already completed. Do not replay either on retry.
	_serial += 1
	var intent := {"id": "menu-retry-%d" % _serial, "mode": "return", "origin": ""}
	_operation = {"intent": intent, "generation": _serial, "scope": ""}
	_receipts[intent.id] = {"intent": intent, "result": {"kind": "pending"}}
	_operation_hold = gates.acquire("operation:" + intent.id, "", ["simulation", "input"])
	_commit({"operation": intent.id}, "menu recovery")
	_open_menu()
	return true

func _finish(kind: String, reason: String, unsafe_cleanup := false) -> void:
	_finishing = true
	var id: String = _operation.intent.id
	saves.restore.retire(ticket())
	reconstruction.retire(ticket())
	completion.retire(ticket())
	if _operation.has("native_original"):
		reconstruction.retire(_operation.native_original)
		completion.retire(_operation.native_original)
	randomness.discard(_operation.get("random_ticket", {}))
	var result := {"kind": kind, "id": id, "reason": reason, "session": _state.session}
	if kind == "Succeeded" and _operation.has("native_original"): result.loaded = true
	if _operation.has("failure_kind"): result["failure_kind"] = _operation.failure_kind
	if _operation.has("failure_cause"): result["failure_cause"] = _operation.failure_cause
	if _operation.has("reconstruction_failure"): result["reconstruction_failure"] = _operation.reconstruction_failure.duplicate(true)
	if _operation.has("completion_failure"): result["completion_failure"] = _operation.completion_failure.duplicate(true)
	_receipts[id].result = result.duplicate(true)
	if _operation.intent.get("selection",{}).has("creation"):
		# The creator owns the sole failed input up to Retry, Restart or Exit.
		# request() still has its local delivery if this terminal was synchronous.
		creation.settle(id,kind)
		_receipts.erase(id)
		last_intent = {}
	_operation.clear()
	randomness.suspend_operation(false)
	gates.release(_operation_hold, "operation:" + id)
	_commit({"operation": "", "phase": "cleanup_failed" if unsafe_cleanup else "idle"}, reason)
	_finishing = false
	terminal.emit(result.duplicate(true))

func dispose() -> void:
	if not saves.dispose(): return
	economy.retire(_state.session)
	if enemies != null and enemies.has_method("_retire_runtime_reads"): enemies._retire_runtime_reads()
	reconstruction.dispose()
	completion.dispose()
	creation.dispose()
	rest.dispose()
	status_info.retire(status_info.scope)
	# Application/test owner invokes after scopes end; break owned subscriptions.
	calendar.dispose()
	_calendar_owner = null
	_calendar_current.clear()
	provider = null
	_scope_provider = null
	_death_authority = null
	actors.dispose()
	items.dispose()
	randomness.dispose()
	_formula_bindings.clear()
	_vital_bindings.clear()
	_activity_bindings.clear()
	formulas = null
	preferences = null
	for event: Signal in [state_changed, milestone, terminal, retiring, diagnostic, enemy_requesters_changed, gates.changed]:
		for connection: Dictionary in event.get_connections():
			event.disconnect(connection.callable)
	_deferred.clear()

func _defer_completion(method: String, value: Dictionary, result: Dictionary) -> bool:
	if not _publishing:
		return false
	var captured_ticket := value.duplicate(true)
	var captured_result := result.duplicate(true)
	_deferred.append(func(): call(method, captured_ticket, captured_result))
	return true

func _commit(fields: Dictionary, reason: String, event := "", context: Dictionary = {}) -> void:
	if _publishing:
		_deferred.append(func(): _commit(fields, reason, event, context))
		return
	var previous := snapshot()
	_state.merge(fields, true)
	# Retire owner-backed ports before any observer can read the new scope.
	if previous.session != _state.session:
		if actors != null and actors.has_method("_retire_runtime_reads"): actors._retire_runtime_reads()
		if enemies != null and enemies.has_method("_retire_runtime_reads"): enemies._retire_runtime_reads()
	_snapshot_view = {} # Old detached views remain immutable for their consumers.
	gates.session = _state.session
	gates.ready = _state.ready
	if previous == _state and event.is_empty():
		return
	_state.version += 1
	_publishing = true
	state_changed.emit(previous, snapshot(), reason)
	if not event.is_empty():
		var monitor := preload("res://scripts/rule/formula_error_monitor.gd").new()
		if event == "session_restored": OS.add_logger(monitor)
		milestone.emit(event, context.duplicate(true) if not context.is_empty() else snapshot())
		if event == "session_restored":
			OS.remove_logger(monitor)
			if not monitor.errors.is_empty(): diagnostic.emit("An optional Session Restored observer failed; committed success is retained.")
	gates.changed.emit()
	_publishing = false
	while not _deferred.is_empty():
		var action: Callable = _deferred.pop_front()
		action.call()

## Release terminal delivery data without reopening prevention admission.
func prevention_release_provider(scope: String, authority: Object) -> Dictionary:
	if authority != actors or scope != _state.session or _state.status not in ["alive","dead"] or _prevention_binding.is_empty(): return {}
	var owner: Object = _prevention_binding.owner.get_ref()
	return {} if owner == null else {"id":_prevention_binding.id,"provider":owner}
