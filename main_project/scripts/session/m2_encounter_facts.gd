extends RefCounted
## Bounded dry-dungeon facts from the actual owners. Ordinary equipment and LOC
## door intents are supported; unavailable effects, claims and hazards reject.
var _core: WeakRef
var _shell: WeakRef
var _scope := ""
var _scenario := {}
var _contact: RefCounted
func _init(core: RefCounted, shell: RefCounted) -> void: _core = weakref(core); _shell = weakref(shell)
func fail(reason := "Required encounter collaborator unavailable.") -> Dictionary: return {"ok":false,"kind":"unsupported_encounter_fact","reason":reason}
func bind(scope: String, scenario: Dictionary) -> Dictionary:
	_scope = scope; _scenario = scenario.duplicate(true)
	if not _context(scope).ok: return fail()
	var shell: RefCounted = _shell.get_ref()
	_contact = preload("res://scripts/combat/player_contact_world.gd").new(_core.get_ref(),shell.view,shell.placement,shell.dungeon_assembly,true)
	if not _core.get_ref().physical.component_settled.is_connected(_settled): _core.get_ref().physical.component_settled.connect(_settled)
	return {"ok":true}
func retire() -> void:
	var core: RefCounted = _core.get_ref()
	if core != null and core.physical.component_settled.is_connected(_settled): core.physical.component_settled.disconnect(_settled)
	_scope = ""; _scenario.clear(); _contact = null
func services() -> Array:
	var combat: Dictionary = _scenario.requirements.combat
	var slots := []
	for opponent: Dictionary in _scenario.requirements.opponents: slots.append(opponent.slot)
	return [
		{"role":"m2-death-directory","owner":"CHAR","lifetime":"session","ready":true,"required":true,"provider":_core.get_ref().actors,"death_prevention":_core.get_ref().actors.ENCOUNTER_PREVENTION},
		{"role":"m2-encounter-npc","owner":"NPC","lifetime":"session","ready":true,"required":true,"provider":self,"npc_perception":true,"npc_perception_pair":true,"npc_perception_batch":true,"npc_movement":true,"npc_decision_preparation":true,"npc_relevance":true,"npc_perception_targets":[_scenario.actor.actor]},
		{"role":"m2-encounter-combat","owner":"COMBAT","lifetime":"session","ready":true,"required":true,"provider":self,"enemy_attack_resolution":true,"player_combat":true,"actor":_scenario.actor.actor,"profile":combat.profile,"physical_combat":{"contract":"physical-settlement-v1","policy":combat.policy,"player_model":combat.player_model},"contact_contract":"player-contact-v1","settlement_contract":"physical-settlement-v1","contact_world":_contact},
		{"role":"m2-enemy-spellcasting-context","owner":"NPC","lifetime":"session","ready":true,"required":true,"provider":_core.get_ref().provider,"npc_spellcasting":true}
	]
func _context(scope: String) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if scope.is_empty() or scope != _scope or core.snapshot().session != scope or not core.items.ordinary_encounter_state(scope).ok: return fail("Current ordinary-possession encounter required.")
	return core.world.encounter_context(scope)
func _actor(r: Dictionary, key := "actor") -> Dictionary:
	if not _context(r.get("session","")).ok: return fail()
	return _core.get_ref().actors.encounter_capabilities(_scope,r.get(key,""))

func perception_relevance(r: Dictionary) -> Dictionary:
	var context := _context(r.get("session",""))
	if not context.ok: return context
	return {"ok":true,"always":[],"provenance":"Current WORLD unclaimed local visit and actual ITEM ordinary-possession proof; no remote quest/effect wake provider composed"}

## These CHAR reads are synchronous and have no provider callbacks. Check the
## shared WORLD/ITEM boundary once per pair, never across separate invocations.
func _pair(r: Dictionary, first: String, second: String) -> Dictionary:
	var context := _context(r.get("session",""))
	if not context.ok: return {"a":fail(),"b":fail(),"context":context}
	var actors: RefCounted = _core.get_ref().actors
	return {"a":actors.encounter_capabilities(_scope,r.get(first,"")),"b":actors.encounter_capabilities(_scope,r.get(second,"")),"context":context}
func physical_restrictions(r: Dictionary) -> Dictionary:
	var a := _actor(r)
	return {"ok":true,"paralyzed":_core.get_ref().timed_effects.statuses(r.actor).paralyzed,"disabled":not a.voluntary and not (r.get("resource_target_continuation",false) and a.fatigue_only_disabled),"interrupt":false,"provenance":"Actual CHAR voluntary state and exact admitted resource target continuation"} if a.ok else a

## Only the stock, callback-free composition can share the WORLD/ITEM proof.
## Recheck the complete binding before each read, including after phase writes.
func prepared_melee_queries(c: RefCounted) -> bool:
	return (get_script().resource_path == "res://scripts/session/m2_encounter_facts.gd"
		and prepared_movement_queries(c)
		and c.movement != null and c.movement.get_script() == preload("res://scripts/npc/movement.gd")
		and c.timed_effects.utility != null and c.timed_effects.utility.get_script() == preload("res://scripts/magic/utility_effects.gd")
		and c.resource_consequences != null and c.resource_consequences.get_script() == preload("res://scripts/char/resource_consequences.gd"))

## Positive proof only. The caller keeps the ordered single-actor path for
## interruption, unsupported facts and exhaustion continuation.
func physical_melee_eligible(c: RefCounted, scope: String, attacker: String, target: String) -> bool:
	if not prepared_melee_queries(c) or not _context(scope).ok: return false
	for actor: String in [attacker,target]:
		var facts: Dictionary = c.actors.encounter_capabilities(scope,actor)
		if not facts.ok or not facts.living or not facts.voluntary: return false
		if actor != c.player_actor and c.enemies.runtime_actor(scope,actor) == null: return false
		if c.timed_effects.statuses(actor).paralyzed: return false
	return true

func player_attack_restrictions(r: Dictionary) -> Dictionary:
	var a := _actor(r)
	return {"ok":true,"paralyzed":_core.get_ref().timed_effects.statuses(r.actor).paralyzed,"climbing":_shell.get_ref().ground != null and _shell.get_ref().ground.climbing.active(),"casting":_core.get_ref().casting.casting(r.actor),"ready_spell":_core.get_ref().casting.readied(r.actor),"disabled":not a.voluntary,"provenance":"Actual CHAR/MOVE/MAGIC; validated no-effects encounter"} if a.ok else a
func player_abort_ready_spell(r: Dictionary) -> Dictionary: return _core.get_ref().casting.cancel(r.get("session",""),r.get("actor",""),_core.get_ref().casting.ready_context(r.get("session",""),r.get("actor","")))
func player_attack_marker(_r: Dictionary) -> Dictionary: return fail("Real physical settlement required.")
func player_attack_contact(_r: Dictionary) -> Dictionary: return fail("Real physical settlement required.")
func attack_restrictions(r: Dictionary) -> Dictionary:
	var a := _actor(r)
	return _attack_flags(r.actor,a)

func _attack_flags(actor: String, a: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	return {"ok":true,"paralyzed":c.timed_effects.statuses(actor).paralyzed,"disabled":not a.voluntary or c.movement.transforming(actor),"knockback":c.movement.knocked_back(actor),"block_start":c.casting.casting(actor),"interrupt":false,"provenance":"Actual CHAR voluntary state/NPC impulse/MAGIC busy state; validated no-effects encounter"} if a.ok else a

## The step port spans only consecutive pure actor reads. A custom schedule,
## source, or authority keeps the ordinary monitored restriction path.
func attack_step_read(c: RefCounted, scope: String) -> RefCounted:
	if not prepared_melee_queries(c): return null
	if c.sensing.relevance == null or c.sensing.relevance.get_script() != preload("res://scripts/npc/relevance.gd"): return null
	if c.physical == null or c.physical.get_script() != preload("res://scripts/combat/physical_settlement.gd"): return null
	if c.items.equipment == null or c.items.equipment.get_script() != preload("res://scripts/item/equipment.gd"): return null
	if c.items.condition == null or c.items.condition.get_script() != preload("res://scripts/item/condition.gd"): return null
	if not _context(scope).ok: return null
	var read := preload("res://scripts/session/enemy_waiting_read.gd").new(c,scope)
	read.restrictions = _step_restrictions
	return read

func _step_restrictions(actor: String) -> Dictionary:
	return _attack_flags(actor,_core.get_ref().actors.encounter_capabilities(_scope,actor))

## Optional pure waiting interface. Custom owners keep ordinary restriction
## callbacks unless they explicitly provide this complete interface themselves.
func attack_waiting_read(scope: String) -> RefCounted:
	if not _prepared_attack_waiting_queries() or not _context(scope).ok: return null
	return preload("res://scripts/session/enemy_waiting_read.gd").new(_core.get_ref(),scope)
func _prepared_attack_waiting_queries() -> bool:
	if get_script().resource_path != "res://scripts/session/m2_encounter_facts.gd": return false
	var c: RefCounted = _core.get_ref()
	if not c.enemies.has_method("_prepared_residency_queries") or not c.enemies._prepared_residency_queries(c): return false
	# COMBAT reads resource consequences between actors; a custom active() can
	# invoke callbacks and cannot share a callback-free waiting run.
	for pair: Array in [[c.world,"res://scripts/world/local_session.gd"],[c.items,"res://scripts/item/construction_owner.gd"],[c.timed_effects,"res://scripts/magic/timed_effects.gd"],[c.casting,"res://scripts/magic/casting.gd"],[c.movement,"res://scripts/npc/movement.gd"],[c.resource_consequences,"res://scripts/char/resource_consequences.gd"]]:
		var script: Script = pair[0].get_script() if is_instance_valid(pair[0]) else null
		if script == null or script.resource_path != pair[1]: return false
	var utility: Script = c.timed_effects.utility.get_script()
	if utility == null or utility.resource_path != "res://scripts/magic/utility_effects.gd": return false
	return is_instance_valid(c.placement) and c.placement.has_method("prepared_player_queries") and c.placement.prepared_player_queries() == true and is_instance_valid(c.enemies.placement) and c.enemies.placement.has_method("prepared_contact_queries") and c.enemies.placement.prepared_contact_queries() == true
func prepared_physical_actor_boundaries() -> bool:
	return get_script().resource_path == "res://scripts/session/m2_encounter_facts.gd"
func physical_actor_boundary(r: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if r.get("session") != _scope or _scope != core.snapshot().session: return fail("Current physical actor boundary required.")
	if r.get("actor") == core.player_actor:
		var ground: RefCounted = _shell.get_ref().ground
		if ground == null: return fail("Actual performed MOVE settlement required.")
		var settled: Dictionary = ground.retry_activity()
		return {"ok":true} if settled.get("ok",false) else fail(settled.get("reason","Actual performed MOVE settlement remains unfinished."))
	return core.actors.encounter_capabilities(_scope,r.get("actor",""))
func attack_resolve(_r: Dictionary) -> Dictionary: return fail("Real physical settlement required.")
func attack_door(r: Dictionary) -> Dictionary:
	var owner: Node = _shell.get_ref().dungeon_assembly.mechanism_owner()
	return owner.npc_attack_door(r) if owner != null and _actor(r).ok else fail("Current LOC door owner required.")
func perception_relation(r: Dictionary) -> Dictionary:
	var pair := _pair(r,"observer","target")
	return _relation_facts(r,pair)
func _relation_facts(r: Dictionary, pair: Dictionary) -> Dictionary:
	var a: Dictionary = pair.a; var b: Dictionary = pair.b
	if not a.ok or not b.ok or r.observer == r.target: return fail()
	var core: RefCounted = _core.get_ref()
	var npc: Dictionary = pair.observer_npc if pair.has("observer_npc") else core.enemies.sensory_actor(_scope,r.observer,true)
	if not npc.ok: return npc
	var hostile: bool = npc.reaction == "hostile" and r.target == core.player_actor
	var summoned: Dictionary = core.enemies.ambient.summons.living
	var ally: bool = summoned.has(r.observer) and r.target==core.player_actor
	if ally: hostile = false
	if r.target != core.player_actor:
		var peer: Dictionary = core.enemies.sensory_actor(_scope,r.target,true)
		if not peer.ok: return peer
		ally = npc.team != "none" and npc.team == peer.team
		if summoned.has(r.observer) or summoned.has(r.target):
			ally = summoned.has(r.observer) and summoned.has(r.target)
			hostile = not ally
		# This bounded ordinary composition has no faction/quest hostility owner.
		# Different teams alone do not fabricate a hostile relationship.
	return {"ok":true,"allowed":a.living and b.living,"hostile":hostile,"ally":ally,"suppressed_observer":false,"suppressed_target":false,"protection":core.sensing.protects(r.observer,r.target),"quest_allowed":true,"provenance":"Encounter teams, active summoned allies and NPC per-caster peace"}
func perception_context(r: Dictionary) -> Dictionary:
	var pair := _pair(r,"observer","target")
	return _perception_facts(r,pair)
func _perception_facts(r: Dictionary, pair: Dictionary) -> Dictionary:
	var a: Dictionary = pair.a; var b: Dictionary = pair.b
	if not a.ok or not b.ok: return fail()
	var result := _perception_target(r.target,b,pair.context)
	if result.ok: result.counter = _illusion_counter(r.observer,result)
	return result

func _perception_target(target: String, b: Dictionary, context: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	var hidden: Dictionary = core.timed_effects.utility.concealment(target)
	if target != core.player_actor:
		if not core.enemies.sensory_actor(_scope,target,true).ok: return fail("Unsupported perception target.")
		return {"ok":true,"active":b.living,"speed_fraction":0.0,"invisibility":hidden.invisibility,"chameleon":hidden.chameleon,"shadow":hidden.shadow,"counter":false,"alternate":"none","noise":false,"dungeon":context.visit,"provenance":"Current resident NPC/CHAR and MAGIC source projection"}
	var shell: RefCounted = _shell.get_ref()
	var motion: Dictionary = shell.ground.last if shell.ground.last.get("session","") == _scope else {}
	var gait: Dictionary = motion.get("gait",{})
	# A retained airborne launch command can point into a blocking wall.
	# MOVE publishes the actually performed travel separately from momentum.
	var velocity: Vector3 = motion.get("performed_velocity",Vector3.ZERO)
	var fraction := 0.0
	if not gait.is_empty() and float(gait.get("reference_metres_per_second",0)) > 0:
		fraction = clampf(Vector2(velocity.x,velocity.z).length()/float(gait.reference_metres_per_second),0,16)
	return {"ok":true,"active":b.living,"speed_fraction":fraction,"invisibility":hidden.invisibility,"chameleon":hidden.chameleon,"shadow":hidden.shadow,"counter":false,"alternate":"none","noise":velocity.length_squared() > 0.000001,"dungeon":context.visit,"provenance":"Actual MOVE velocity, CHAR and MAGIC current concealment sources"}

## Opt-in pure pair facts. The shared WORLD/ITEM/CHAR proof is evaluated once
## here, never cached across calls, movement, settings or mod provider changes.
func perception_pair(r: Dictionary) -> Dictionary:
	var pair := _pair(r,"observer","target")
	return {"ok":true,"relation":_relation_facts(r,pair),"context":_perception_facts(r,pair)}

## Pure crowd read: shared WORLD/ITEM/player facts have no intervening writes.
## NPC consumes these only until its next formula/provider callback, then falls
## back to ordinary pairs. Individual failures remain individual ordered results.
func perception_pairs(r: Dictionary) -> Dictionary:
	return _perception_pairs(r,false)

## Internal NPC batch only. Attest the owner pairing, never a grant. Actual
## observer admission follows the WORLD/ITEM and player reads in the call.
func prepared_sensing_queries(c: RefCounted) -> bool:
	return (c != null and c == _core.get_ref() and c.get_script() == SessionLifecycle
		and c.enemies != null and c.enemies.get_script() == preload("res://scripts/npc/enemy_construction.gd"))

func _sensing_pairs(r: Dictionary) -> Dictionary:
	return _perception_pairs(r,true)

func _perception_pairs(r: Dictionary, include_headers: bool) -> Dictionary:
	if not r.get("observers") is Array: return fail("Explicit unique observer IDs required.")
	var seen := {}
	for observer: Variant in r.observers:
		if not preload("res://scripts/mod/package_library.gd").valid_id(observer) or seen.has(observer): return fail("Explicit unique observer IDs required.")
		seen[observer] = true
	var context := _context(r.get("session",""))
	if not context.ok: return context
	var core: RefCounted = _core.get_ref()
	var target: String = core.player_actor
	var b: Dictionary = core.actors.encounter_capabilities(_scope,target)
	var shared := _perception_target(target,b,context) if b.ok else fail()
	# Only this stock pure implementation consumes the optional detached batch.
	# Derived relationship providers keep their existing individual dispatch.
	var npcs := {}
	if _prepared_perception_queries(shared):
		for observer: String in r.observers:
			var runtime: RefCounted = core.enemies.runtime_actor(_scope,observer)
			npcs[observer] = runtime.sensory if runtime != null else core.enemies.sensory_actor(_scope,observer,true)
	var share: bool = (include_headers and not npcs.is_empty()
		and core.timed_effects.get_script() == preload("res://scripts/magic/timed_effects.gd")
		and core.timed_effects.utility.get_script() == preload("res://scripts/magic/utility_effects.gd"))
	# Without concealment the context is identical for all observers. Never
	# expose this shared value to public pair consumers or a counter override.
	var common: bool = share and shared.ok and not (shared.invisibility or shared.chameleon or shared.shadow)
	if common: shared.make_read_only()
	var pairs := {}
	for observer: String in r.observers:
		var a: Dictionary = core.actors.encounter_capabilities(_scope,observer)
		var request := {"session":_scope,"observer":observer,"target":target}
		var observer_context := shared
		if not a.ok or not b.ok:
			observer_context = fail()
		elif not common:
			observer_context = shared.duplicate()
			if observer_context.ok: observer_context.counter = _illusion_counter(observer,observer_context)
		var pair := {"a":a,"b":b,"context":context}
		if npcs.has(observer): pair.observer_npc = npcs[observer]
		pairs[observer] = {"ok":true,"relation":_relation_facts(request,pair),"context":observer_context}
		if share:
			# The nested layout ticket is already detached and recursively frozen.
			# Do not return a port, resident, or a live grant to the caller.
			npcs[observer] = npcs[observer].duplicate()
	if share: return {"ok":true,"pairs":pairs,"headers":npcs}
	return {"ok":true,"pairs":pairs}
func _prepared_perception_queries(shared: Dictionary) -> bool:
	var c: RefCounted = _core.get_ref()
	if get_script().resource_path != "res://scripts/session/m2_encounter_facts.gd" or not c.enemies.has_method("_prepared_residency_queries") or not c.enemies._prepared_residency_queries(c): return false
	var sensing: Script = c.sensing.get_script()
	if sensing == null or sensing.resource_path != "res://scripts/npc/sensing.gd": return false
	# Counter callbacks precede the original observer read. Custom MAGIC owners
	# keep that order; the stock counter is itself a pure current NPC query.
	if not (shared.get("invisibility",false) or shared.get("chameleon",false) or shared.get("shadow",false)): return true
	var timed: Script = c.timed_effects.get_script(); var utility: Script = c.timed_effects.utility.get_script()
	return timed != null and timed.resource_path == "res://scripts/magic/timed_effects.gd" and utility != null and utility.resource_path == "res://scripts/magic/utility_effects.gd"
func _illusion_counter(observer: String, context: Dictionary) -> bool:
	var active: bool = context.invisibility or context.chameleon or context.shadow
	for family in ["invisibility","chameleon","shadow"]:
		if context[family] and _core.get_ref().timed_effects.utility.counter(observer,family): context[family] = false
	return active and not (context.invisibility or context.chameleon or context.shadow)
func perception_prepare_practice(r: Dictionary) -> Dictionary:
	if not _actor(r).ok or r.actor != _core.get_ref().player_actor: return fail()
	return _shell.get_ref().ground.retry_activity()
func perception_outcome(r: Dictionary) -> Dictionary:
	if not _context(r.get("session","")).ok: return fail()
	var core: RefCounted = _core.get_ref()
	var physical: Dictionary = core.physical.perception_outcome(_scope,r.get("id",""))
	return physical if physical.ok else core.health_effects.perception_outcome(_scope,r.get("id",""))
func magic_effect_outcome(event: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if event.session != _scope or not core.health_effects.outcome_current(event): return fail("Current actual spell outcome required.")
	var relationships: Dictionary = core.timed_effects.utility.magic_relationship_outcome(event)
	if not relationships.ok: return relationships
	# Pulse notifications represent already accepted ongoing work. Renewed peace
	# is not a new hostile action; the separate source-admission consequence
	# classifies a fresh/extended hostile source after its initial intake settles.
	if event.get("periodic",false) and core.sensing.protects(event.target,event.caster): return {"ok":true}
	var hostile: bool = core.timed_effects.utility.hostile_reaction(event)
	if not hostile or event.target == core.player_actor or event.target == event.caster or not core.actors.encounter_capabilities(_scope,event.target).get("living",false): return {"ok":true}
	# Accepted independent payloads retain source attribution after the original
	# actor leaves/dies. There is no current actor to acquire for retaliation;
	# absence is not a technical failure of already committed health/effects.
	if not core.actors.encounter_capabilities(_scope,event.caster).get("living",false): return {"ok":true}
	var reacted: Dictionary = core.sensing.hostile_outcome(self,event.operation)
	if not reacted.ok: return reacted
	return {"ok":true}
func release_magic_effect_outcome(event: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if not core.health_effects.outcome_current(event): return fail("Current delivered spell outcome required.")
	var hidden: Dictionary = core.timed_effects.utility.release_magic_outcome(event)
	if not hidden.ok: return hidden
	core.sensing.release_magic_outcome(core.health_effects,event.operation)
	return {"ok":true}
func _settled(event: Dictionary) -> void:
	var core: RefCounted = _core.get_ref()
	if event.session != _scope: return
	var broken: Dictionary = core.timed_effects.utility.physical_outcome(event)
	if not broken.ok: core.diagnostic.emit(broken.get("reason","Required offensive source cleanup failed."))
	# Retaliation is keyed by target operation. An earlier missed or gated
	# component must not consume the opportunity for a later landed one.
	if event.component.kind not in ["positive","zero"]: return
	if event.target == core.player_actor or not core.actors.encounter_capabilities(_scope,event.target).get("living",false): return
	core.sensing.hostile_outcome(self,event.operation)
func movement_context(r: Dictionary) -> Dictionary:
	var pair := _pair(r,"actor","target")
	return _movement_facts(r,pair)
## Ordinary idle restrictions remain current without constructing an unused
## route/media proof. Derived providers keep movement_plan_context dispatch.
func prepared_idle_movement_queries() -> bool:
	return get_script().resource_path == "res://scripts/session/m2_encounter_facts.gd"

## Exact stock composition only. Check at each use so replacing a collaborator
## immediately restores detached, monitored provider calls.
func prepared_movement_queries(c: RefCounted) -> bool:
	if c != _core.get_ref() or c.get_script() != SessionLifecycle: return false
	if c.enemies == null or c.enemies.get_script() != preload("res://scripts/npc/enemy_construction.gd") or not c.enemies._prepared_residency_queries(c): return false
	var placement: Node = c.enemies.placement
	if not is_instance_valid(placement) or placement.get_script() != preload("res://scripts/move/actor_placement.gd"): return false
	if not is_instance_valid(c.placement) or c.placement.get_script() != preload("res://scripts/move/placement_authority.gd"): return false
	var loc: Node = placement.assembly
	var shell: RefCounted = _shell.get_ref()
	if shell == null or not is_instance_valid(loc) or c.placement.assembly != loc or shell.dungeon_assembly != loc: return false
	if loc.get_script() != preload("res://scripts/loc/dungeon_assembly.gd") and loc.get_script() != preload("res://scripts/loc/location_assembly.gd"): return false
	if loc.core != c or loc.registry != c.actors.definitions or loc.layouts == null: return false
	var classic: RefCounted = loc.layouts.classic
	return (classic != null and classic.get_script() == preload("res://scripts/data/classic_access.gd")
		and c.sensing != null and c.sensing.get_script() == preload("res://scripts/npc/sensing.gd")
		and c.world != null and c.world.get_script() == preload("res://scripts/world/local_session.gd")
		and c.items != null and c.items.get_script() == preload("res://scripts/item/construction_owner.gd")
		and c.items.utility != null and c.items.utility.get_script() == preload("res://scripts/item/magic_utility.gd")
		and c.timed_effects != null and c.timed_effects.get_script() == preload("res://scripts/magic/timed_effects.gd")
		and c.combat != null and c.combat.get_script() == preload("res://scripts/combat/enemy_attacks.gd")
		and c.player_combat != null and c.player_combat.get_script() == preload("res://scripts/combat/player_attacks.gd")
		and c.enemy_spells != null and c.enemy_spells.get_script() == preload("res://scripts/npc/spellcasting.gd")
		and c.casting != null and c.casting.get_script() == preload("res://scripts/magic/casting.gd")
		and c.gates.get_script() == SessionGates)

## In-process read. No interval, detached layout or provider request is
## needed. A missing target requires no second CHAR admission.
func movement_fragment(scope: String, actor: String, target: String, seen: Dictionary, prepare: bool, ticket: Dictionary, pose: Dictionary, idle: bool) -> Dictionary:
	var world := _context(scope)
	if not world.ok: return fail()
	var actors: RefCounted = _core.get_ref().actors
	var a: Dictionary = actors.encounter_capabilities(scope,actor)
	if not a.ok: return a
	if not target.is_empty():
		var b: Dictionary = actors.encounter_capabilities(scope,target)
		if not b.ok: return b
	var observer := pose if prepare and seen.get("layout_ticket") == ticket else {}
	var facts := _restrictions(actor,target,seen,prepare,a.voluntary,observer)
	if not facts.ok: return facts
	var media := {}
	if not idle:
		media = _dry_media(world,pose.environment) if _core.get_ref().world.layout_ticket_matches(world.layout,ticket) else fail()
	return {"ok":true,"context":facts,"media":media}

func _movement_facts(r: Dictionary, pair: Dictionary) -> Dictionary:
	var a: Dictionary = pair.a; var b: Dictionary = pair.b
	if not a.ok: return a
	if not r.target.is_empty() and not b.ok: return b
	return _restrictions(r.actor,r.target,r.observation,r.get("prepare_observed",true),a.voluntary,{})

func _restrictions(actor: String, id: String, seen: Dictionary, prepare: bool, voluntary: bool, observer: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	var observed := {}
	if prepare and seen.get("sense") == "sight" and seen.get("simulation_ns") == core.sensing._elapsed:
		var target: Dictionary = core.sensing._pose(id,seen.layout_ticket)
		if observer.is_empty(): observer = core.sensing._pose(actor,seen.layout_ticket)
		var level: Dictionary = core.actors.enemy_generation_context(_scope,id)
		if not target.ok or not observer.ok or not level.ok: return fail("Observed owner facts unavailable.")
		observed = {"sample_ns":seen.simulation_ns,"level":level.level,"paralyzed":core.timed_effects.statuses(id).paralyzed,"facing_away":target.forward.dot((observer.position-target.position).normalized()) < 0,"bow":false,"weapon_sheathed":not core.player_combat._drawn}
	return {"ok":true,"paralyzed":not voluntary or core.timed_effects.statuses(actor).paralyzed,"knockback":core.movement.knocked_back(actor),"mode":"profile","attack_movement":"free","attack_multiplier":1.0,"observed":observed,"provenance":"Actual CHAR, current sight/MOVE pose, COMBAT drawn state and NPC impulse; resolved locomotion profile; no required effects"}
func movement_media(r: Dictionary) -> Dictionary:
	var context := _context(r.get("session",""))
	return _media_facts(r,context)
func _media_facts(r: Dictionary, context: Dictionary) -> Dictionary:
	if not context.ok or not _core.get_ref().world.layout_ticket_matches(context.layout,r.layout_ticket): return fail()
	var env: Dictionary = _shell.get_ref().dungeon_assembly.actor_environment_facts(r.layout_ticket)
	return _dry_media(context,env)
func _dry_media(context: Dictionary, env: Dictionary) -> Dictionary:
	if not env.get("ok",false) or env.get("water") != "dry": return fail("Declared dry LOC media required.")
	return {"ok":true,"revision":context.revision,"bounds":env.bounds,"water":env.get("volumes",[]),"hazards":[],"provenance":"Registered LOC actor environment and water extents"}
## Pure route-independent dry facts, consumed only in this synchronous attempt.
## Opt-in to one complete MOVE probe after the last provider handoff. This has
## the same restrictions/media as the ordinary path; it grants no hazard effect.
func movement_plan_context(r: Dictionary) -> Dictionary:
	var pair := _pair(r,"actor","target")
	return {"ok":true,"context":_movement_facts(r,pair),"media":_media_facts(r,pair.context)}
## Pure geometry projection inside the admitted stock movement fragment.
func movement_opening(session: String, ticket: Dictionary, position: Vector3) -> Dictionary:
	var owner: Node = _shell.get_ref().dungeon_assembly.mechanism_owner()
	if owner == null or owner.get_script() != preload("res://scripts/loc/mechanisms.gd"): return {}
	return owner.npc_opening(session,ticket,position)

func movement_door(r: Dictionary) -> Dictionary:
	if not _actor(r).ok: return fail()
	var owner: Node = _shell.get_ref().dungeon_assembly.mechanism_owner()
	return owner.npc_route_door(r) if owner != null else {"ok":true,"found":false}
func movement_open(r: Dictionary) -> Dictionary:
	var owner: Node = _shell.get_ref().dungeon_assembly.mechanism_owner()
	return owner.npc_open(_core.get_ref().movement,r) if owner != null else fail("Current LOC door owner required.")
func movement_bash(_r: Dictionary) -> Dictionary: return fail("Door bashing unavailable.")
func movement_contact(_r: Dictionary) -> Dictionary: return fail("Required hazard contact owner unavailable.")
func movement_attack_source(r: Dictionary) -> Dictionary:
	if not _actor(r).ok: return fail()
	# Actual ITEM projection; COMBAT applies its published source preference.
	for source: Dictionary in r.sources:
		if source.get("kind") == "weapon": return {"ok":true,"source":source.duplicate(true)}
	for source: Dictionary in r.sources:
		if source.get("kind") == "natural": return {"ok":true,"source":source.duplicate(true)}
	return fail("No actual ordinary natural source.")
