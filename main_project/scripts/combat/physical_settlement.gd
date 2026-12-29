extends RefCounted
## COMBAT coordinates retained component phases; CHAR/ITEM/MAGIC own mutations.
const Data = preload("res://scripts/data/physical_combat.gd")
const Rule = preload("res://scripts/rule/physical_hit.gd")
const Numeric = preload("res://scripts/combat/physical_numeric.gd")
const E = preload("res://scripts/data/enemy_archetypes.gd")
const Adjust = preload("res://scripts/rule/physical_adjustments.gd")
const CONTRACT := "physical-settlement-v1"
const MAX_OPERATIONS := 65536
var _core: WeakRef
var _scope := ""
var _provider: WeakRef
var _player_model := ""
var _policy := {}
var _policy_origin := {}
var _definitions := {}
var _attacks := {}
var _targets := {}
var _issued := {}
var _costs := {}
var _practice := {}
var _wear_issued := {}
var _formula := {}
var _effects := {}
var _frequency := {}
var _frequency_retirement := {} # Only actors whose current delivery must close first.
var _elapsed_ns := 0
var _last_packet := {}
var _busy := false
var _effect_dispatch := {} # Synchronous exact phase proof; never SAVE/history.
var _effect_release := {}
var _visuals: WeakRef
var _cue_results := {}
var _impulse_issued := {}
var persistence: RefCounted
var faults := {} # Failure-only fixture seam; no player setting or alternate math.
var _audio_sequence := 0 # Scoped delivery cursor; never saved or an outcome journal.
var _environment_pending := {} # Contact delivery only; released by player acknowledgment.
signal environment_struck(outcome: Dictionary)
func environment_feedback_current(event: Dictionary) -> bool:
	return event.get("session") == _scope and current(true) and _environment_pending.get(event.get("operation"),{}).get("result",{}).get("settlement",{}) == event
func environment_request_current(owner: Object, request: Dictionary) -> bool:
	return current(true) and is_instance_valid(_core.get_ref().placement) and owner == _core.get_ref().placement.assembly.mechanism_owner() and _environment_pending.get(request.get("operation"),{}).get("request") == request
signal component_settled(outcome: Dictionary)
var _settled_event := {} # Synchronous authority proof, released after listeners.
func outcome_current(event: Dictionary) -> bool: return current(true) and not _settled_event.is_empty() and event == _settled_event
signal attack_settled(outcome: Dictionary)

## Only the current player melee delivery has a later attack_settled boundary.
func player_melee_outcome(event: Dictionary) -> bool:
	if not outcome_current(event): return false
	var request: Dictionary = _targets.get(event.operation,{}).get("request",{})
	return request.get("origin") == "player" and not request.has("captured")

## Only landed contact contributes a direction. Use the captured melee origin
## or the incoming arrow segment, never the attacker's subsequent position.
func perception_outcome(scope: String, id: String) -> Dictionary:
	var state: Dictionary = _targets.get(id,{})
	if scope != _scope or state.is_empty() or state.get("components",[]).is_empty(): return fail("settled_hostile_outcome_unavailable")
	var r: Dictionary = state.request
	var clue := {}
	if state.components.back().kind in ["positive","zero"]:
		var aim: Dictionary = r.get("aim",{})
		var origin: Variant = aim.get("position",aim.get("origin",r.get("contact",{}).get("origin")))
		if origin is Vector3:
			clue = _core.get_ref().sensing.impact_area(self,scope,r.target,origin,r.layout)
	return {"ok":true,"session":scope,"id":id,"settled":true,"victim":r.target,"attacker":r.actor,"clue":clue,"provenance":"Settled COMBAT physical component and available contact direction"}

func _init(core: RefCounted) -> void:
	_core = weakref(core)
	persistence = preload("res://scripts/combat/native_persistence.gd").new(self)
func fail(kind: String) -> Dictionary: return {"ok":false,"kind":kind}
static func child(parts: Array) -> String: return "physical-"+JSON.stringify(parts).sha256_text()
func service_binding() -> Dictionary:
	return {"role":"physical-settlement","owner":"COMBAT","lifetime":"session","ready":true,"required":true,"provider":self,"vital_intake":"combat-physical","formula_hooks":Adjust.HOOKS.duplicate(),"random_purposes":["combat"]}
func bind(scope: String, services: Array) -> Dictionary:
	_scope = scope; _provider = null; _effects.clear()
	var selected := services.filter(func(s: Dictionary): return s.has("physical_combat"))
	if selected.size() > 1: return fail("ambiguous_physical_composition")
	if selected.is_empty(): return {"ok":true,"available":false}
	var service: Dictionary = selected[0]
	var binding: Variant = service.physical_combat
	if service.get("owner") != "COMBAT" or service.get("lifetime") != "session" or service.get("ready") != true or not is_instance_valid(service.get("provider")) or not service.provider.has_method("physical_restrictions") or not E.keys(binding,["contract","policy","player_model"]) or binding.contract != CONTRACT or not E.IDs.valid_id(binding.policy) or not E.IDs.valid_id(binding.player_model): return fail("invalid_physical_composition")
	_provider = weakref(service.provider); _player_model = binding.player_model
	var policy := definition(binding.policy,"policy")
	var model := definition(_player_model,"model")
	if not policy.ok or not model.ok or model.value.model != "humanoid": return fail("physical_definitions_unavailable")
	_policy = policy.value
	_policy_origin = {"identity":policy.identity,"winner":policy.winner,"fields":policy.fields}
	for s: Dictionary in services:
		if not s.has("physical_phase_provider"): continue
		if s.get("owner") != "MAGIC" or s.get("lifetime") != "session" or s.get("ready") != true or not E.IDs.valid_id(s.physical_phase_provider) or _effects.has(s.physical_phase_provider) or not is_instance_valid(s.get("provider")) or not s.provider.has_method("physical_phase"): return fail("invalid_physical_phase_provider")
		_effects[s.physical_phase_provider] = weakref(s.provider)
	return {"ok":true,"available":true}
func available() -> bool: return _provider != null and is_instance_valid(_provider.get_ref())
func binding_matches(provider: Object) -> bool: return available() and _provider.get_ref() == provider
func owns_actor_boundaries() -> bool:
	if get_script().resource_path != "res://scripts/combat/physical_settlement.gd" or not available(): return false
	var provider: RefCounted = _provider.get_ref()
	return provider.has_method("prepared_physical_actor_boundaries") and provider.prepared_physical_actor_boundaries() == true and provider.has_method("physical_actor_boundary")
func _activity_boundary(request: Dictionary) -> Dictionary:
	if not owns_actor_boundaries(): return {"ok":true}
	var core: RefCounted = _core.get_ref()
	# A captured projectile never reacquires its original attacker. Only a
	# current player participant can hold performed player MOVE custody.
	var actors: Array = [request.target] if request.has("captured") else [request.actor,request.target]
	if core.player_actor not in actors: return {"ok":true}
	return _callback(_provider.get_ref(),"physical_actor_boundary",{"session":_scope,"actor":core.player_actor})
func attach_visuals(visuals: Node3D) -> void: _visuals = weakref(visuals)
func cue_result(id: String) -> Dictionary: return _cue_results.get(id,{}).duplicate(true)
func _present(event: Dictionary) -> void:
	if _visuals == null or not is_instance_valid(_visuals.get_ref()) or event.session != _scope or not current(true): return
	var v: Node3D = _visuals.get_ref()
	var outcome: Dictionary = event.component
	if not outcome.death and outcome.actual_loss <= 0: return
	var id := child([event.operation,outcome.id,"death" if outcome.death else "hurt"])
	if _cue_results.has(id): return
	if faults.get("cosmetic_cue_failure",false): _cue_results[id] = {"ok":false,"kind":"controlled-cosmetic-cue-failure","controlled":true}; return
	if not v.bind_cues(self,false): _cue_results[id] = {"ok":false,"kind":"cosmetic-cue-provider-unavailable"}; return
	_cue_results[id] = v.cue(self,{"token":v.token(event.target),"id":id,"state":"death" if outcome.death else "hurt","provenance":"Actual COMBAT component / CHAR terminal and physical intake facts"})
func armor_policy() -> Dictionary: return {"enemy_armor_scale":_policy.enemy_armor_scale,"enemy_armor_offset":_policy.enemy_armor_offset,"enemy_armor_mode":_policy.get("enemy_armor_mode","base")}
func current(terminal := false) -> bool:
	var core: RefCounted = _core.get_ref()
	return available() and core.snapshot().session == _scope and core.gates.safe and not core.busy() and (core.snapshot().ready or (terminal and core.snapshot().status == "dead"))
## Read-only base range used by the humanoid settlement route, before Strength,
## swing, target, critical and other per-attack adjustments. Nothing is retained.
func hand_damage_projection(scope: String, actor: String) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if scope != _scope or not current() or core.player_actor != actor: return fail("stale_hand_projection")
	var facts: Dictionary = core.actors.physical_projection(scope,actor)
	if not facts.ok: return facts
	var result: Dictionary = Rule.hand_range(facts.skills["hand-to-hand"],_policy.numeric)
	return result.merged({"session":scope,"actor":actor,"revision":facts.revision,"content":facts.content}) if result.ok else result
func definition(id: String, kind: String) -> Dictionary:
	var selected := _definition(id,kind)
	return selected.duplicate(true) if selected.ok else selected

## Private read of locked DATA. Public definitions, model results and
## retained settlement requests remain detached from this directory.
func _definition(id: String, kind: String) -> Dictionary:
	if not _definitions.has(id):
		var read: Dictionary = _core.get_ref().actors.definitions.query(Data.DOMAIN,"profiles",id)
		if not read.ok: return read
		_definitions[id] = {"value":Data.runtime(read.record.value),"identity":read.record.identity.duplicate(true),"winner":read.record.winner.duplicate(true),"fields":read.record.get("fields",{}).duplicate(true)}
	return {"ok":true}.merged(_definitions[id]) if _definitions[id].value.kind == kind else fail("physical_definition_kind")

func model(actor: String) -> Dictionary:
	return _model(actor,false)

func _model(actor: String, selecting: bool) -> Dictionary:
	var id := _player_model
	if actor != _core.get_ref().player_actor:
		var enemies: RefCounted = _core.get_ref().enemies
		var binding: RefCounted = enemies.runtime_actor(_scope,actor) if selecting and enemies.get_script() == preload("res://scripts/npc/enemy_construction.gd") else null
		var npc: Dictionary = binding.movement if binding != null else enemies.movement_actor(_scope,actor,true)
		if not npc.ok or npc.physical.is_empty(): return fail("physical_actor_model_unavailable")
		id = npc.physical
	var selected := _definition(id,"model") if selecting else definition(id,"model")
	if not selected.ok: return selected
	for field in ["natural_rank","minimum_rank"]:
		if selected.value[field] not in _policy.ranks.values(): return fail("selected_physical_rank_unavailable")
	return selected
func observe(packet: Dictionary) -> void:
	if not available() or packet == _last_packet or packet != _core.get_ref()._calendar_current or not _core.get_ref().calendar.ordinary_interval_settled(packet): return
	_elapsed_ns += int(packet.elapsed_ns); _last_packet = packet.duplicate(true)
func formula_operation_current(operation: Dictionary) -> bool: return current() and not _formula.is_empty() and _formula == operation
## Contact consequences originate only in the live, compiled LOC program.
## Use the normal CHAR shield, depletion, prevention and death boundary.
func dungeon_trap(owner: Node, op: Dictionary, amount: int) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if not current() or owner != c.placement.assembly.mechanism_owner() or not owner.script_current(op) or op.kind not in [21,22,23,24,25] or amount < 0:
		return fail("stale_dungeon_trap")
	var v: Dictionary = c.actors.vital_projection(_scope,c.player_actor)
	if not v.ok: return v
	var source := "trap-"+str(op.source)
	var operation := child([owner.visit(),op.key,v.revision,source])
	var request := {"schema":"vital-intake-v1","session":_scope,"actor":c.player_actor,"caller":"combat-physical",
		"operation":operation,"content":v.content,"revision":v.revision,"action":"damage",
		"pool":"health","unit":"points","amount":amount,
		"attribution":{"source":source,"cause":"dungeon-trap","component":operation}}
	_issued[operation] = request
	var result: Dictionary = c.actors.vital_intake(self,request)
	var dead: bool = result.get("schema") == "lethal-outcome-v1" and result.get("phase") == "dead"
	if result.ok or dead:
		if not dead and not c.actors.acknowledge_vital(self,request).ok: return fail("trap_acknowledgement")
		if not c.actors.release_vital(self,request).ok: return fail("trap_release")
	_issued.erase(operation)
	return {"ok":true,"kind":"terminal"} if dead else result

func vital_operation_current(request: Dictionary) -> bool: return current(true) and _issued.get(request.get("operation"),{}) == request
func cost_current(request: Dictionary) -> bool: return current(true) and _costs.get(request.get("operation"),{}) == request
func practice_current(request: Dictionary) -> bool: return current(true) and _practice.get(request.get("operation"),{}) == request
func wear_current(request: Dictionary) -> bool: return current(true) and _wear_issued.get(request.get("operation"),{}) == request
func impulse_current(request: Dictionary) -> bool: return current(true) and _impulse_issued.get(request.get("operation"),{}) == request
func effect_request_current(owner: Object, request: Dictionary, releasing := false) -> bool:
	var proof: Dictionary = _effect_release if releasing else _effect_dispatch
	return current(true) and proof.get("owner") == owner and proof.get("request") == request
## The collapse owner needs only the parent component still owed its physical
## result. Capture this during the exact synchronous contact dispatch.
func resource_handoff_context(owner: Object, request: Dictionary) -> Dictionary:
	if owner != _core.get_ref().conditions or not effect_request_current(owner,request): return {}
	for s: Dictionary in _targets.values():
		var component: Dictionary = s.get("component",{})
		if component.get("requests",{}).get(request.phase) == request and component.get("id") == request.component:
			return {"session":_scope,"operation":s.id,"attack":s.request.attack,"actor":s.request.actor,"target":s.request.target,"component":component.id}
	return {}

func _resource_target(s: Dictionary) -> bool:
	return _core.get_ref().resource_consequences.physical_continuation(self,_scope,s.id,s.get("component",{}).get("id",""),s.request.target)

func _callback(provider: Object, method: String, request: Dictionary) -> Dictionary:
	if not is_instance_valid(provider) or not provider.has_method(method): return fail("physical_provider_unavailable")
	var captured_scope := _scope
	var monitor := preload("res://scripts/rule/formula_error_monitor.gd").new()
	OS.add_logger(monitor)
	var value: Variant = provider.call(method,request.duplicate(true))
	OS.remove_logger(monitor)
	if _scope != captured_scope or not current(true) or not monitor.errors.is_empty() or not value is Dictionary or not _core.get_ref()._plain_data(value): return fail("physical_provider_failure")
	return value
func _restrictions(actor: String, resource_target: bool, receiving: bool) -> Dictionary:
	var request := {"session":_scope,"actor":actor}
	if resource_target: request["resource_target_continuation"] = true
	var r := _callback(_provider.get_ref(),"physical_restrictions",request)
	if not r.get("ok",false): return r
	if not E.keys(r,["ok","paralyzed","disabled","interrupt","provenance"]) or not r.provenance is String or r.provenance.is_empty(): return fail("invalid_physical_restrictions")
	for key in ["paralyzed","disabled","interrupt"]:
		if typeof(r[key]) != TYPE_BOOL: return fail("invalid_physical_restrictions")
	# COMBAT-010. Paralysis interrupts an attacker's remaining work. A
	# living target can still receive the impact that just paralyzed it.
	return {"ok":true,"eligible":(receiving or not r.paralyzed) and not r.disabled and not r.interrupt}
func _living(actor: String, resource_target := false, receiving := false) -> Dictionary:
	var v: Dictionary = _core.get_ref().actors.vital_projection(_scope,actor)
	if not v.ok: return {"ok":true,"eligible":false,"reason":"actor-removed"}
	if v.zero_health: return {"ok":true,"eligible":false,"reason":"actor-dead"}
	if actor != _core.get_ref().player_actor and not _core.get_ref().enemies.sensory_actor(_scope,actor).ok: return {"ok":true,"eligible":false,"reason":"actor-retired"}
	return _restrictions(actor,resource_target,receiving)
func _geometry(layout: Dictionary) -> Dictionary:
	var p: Node3D = _core.get_ref().enemies.placement
	if not is_instance_valid(p) or not is_instance_valid(p.assembly): return fail("physical_geometry_unavailable")
	# Both stock LOC owners publish collision when activated. Ask for
	# that fact without copying its layout and ticket on every damage phase.
	if p.assembly.get_script() in [preload("res://scripts/loc/dungeon_assembly.gd"),preload("res://scripts/loc/location_assembly.gd")] and p.assembly.activation_current(layout):
		return {"ok":true,"eligible":true,"reason":"layout-replaced"}
	var ready: Dictionary = p.assembly.readiness(layout)
	if not ready.get("ok",false) or not ready.get("collision_ready",false): return fail("physical_geometry_unavailable")
	return {"ok":true,"eligible":ready.get("activated",false),"reason":"layout-replaced"}
func _allowed(s: Dictionary) -> bool:
	var core: RefCounted = _core.get_ref()
	var names: Array = []; var tokens := {}
	if s.get("hold",0) != 0:
		var name: String = "COMBAT:physical:"+s.id
		names.append(name); tokens[name] = s.hold
	for actor in [s.request.actor,s.request.target]:
		var request: Dictionary = s.get("component",{}).get("health_request",{}) if actor == s.request.target else {}
		var token: int = core.actors.combat_continuation_hold(self,_scope,actor,s.request.attack,request)
		if token != 0:
			var name: String = "CHAR:vitals:"+actor
			names.append(name); tokens[name] = token
	if _resource_target(s):
		var collapse: RefCounted = core.resource_consequences
		var holds: Dictionary = collapse.physical_holds(self,_scope,s.id,s.component.id,s.request.target)
		var name: String = preload("res://scripts/time/calendar_clock.gd").activity_hold_owner(collapse.ID)
		names.append(name); tokens[name] = holds.activity
		var vital_name: String = "CHAR:vitals:"+s.request.target
		var vital_token: int = holds.vital
		if vital_token != 0: names.append(vital_name); tokens[vital_name] = vital_token
	return not core.gates.blocked_except_scoped("simulation",names,_scope,tokens)
func _recovery(s: Dictionary, result: Dictionary) -> Dictionary:
	if s.request.session == _scope and current(true) and s.get("hold",0) == 0: s.hold = _core.get_ref().gates.acquire("COMBAT:physical:"+s.id,_scope,["simulation","input","save"])
	return result
func _fault(s: Dictionary, key: String) -> bool:
	if not faults.get(key,false) or s.faults.has(key): return false
	s.faults[key] = true
	return true
func _draw(state: Dictionary, key: String, bound: int) -> Dictionary:
	if state.draws.has(key): return {"ok":true,"value":state.draws[key]}
	var lease: Dictionary = _core.get_ref().randomness.source(_scope,self,"combat")
	if not lease.ok: return lease
	var result: Dictionary = lease.source.bounded(bound)
	if result.ok: state.draws[key] = result.value
	return result
func capture_source(scope: String, actor: String, selected: Dictionary) -> Dictionary:
	if scope != _scope or not current(): return fail("stale_physical_source")
	# Natural selection still checks both model ranks, but only captures the
	# ITEM identity. No model data crosses a callback on this path.
	var natural: bool = selected.get("kind") == "natural"
	var m := _model(actor,true) if natural and get_script().resource_path == "res://scripts/combat/physical_settlement.gd" else model(actor)
	if not m.ok: return m
	if natural: return {"ok":true,"source":selected.duplicate(true)}
	var items: Dictionary = _core.get_ref().items.equipment.combat_sources(scope,actor,selected)
	if not items.ok: return items
	var weapon := definition(items.weapon.profile,"weapon")
	if not weapon.ok: return weapon
	var first: Dictionary = m.value.components[0] if not m.value.components.is_empty() else {"active":false,"range":[]}
	var preference := Rule.prefer_natural(weapon.value.range,first.range,first.active,_policy.get("source_preference","stronger-average"))
	if not preference.ok: return preference
	if preference.natural:
		var sources: Dictionary = _core.get_ref().items.equipment.attack_sources(scope,actor)
		if not sources.ok: return sources
		return {"ok":true,"source":sources.sources[0].duplicate(true)}
	var captured := selected.duplicate(true)
	for key in ["profile","material","condition"]: captured[key] = items.weapon[key]
	captured["item_revision"] = items.weapon.revision
	return {"ok":true,"source":captured}
func source_valid(actor: String, source: Dictionary) -> Dictionary:
	var actual: Dictionary = _core.get_ref().items.equipment.combat_sources(_scope,actor,source)
	if not actual.ok:
		if actual.get("kind") in ["captured_weapon_absent","combat_source_unusable"]: return {"ok":true,"valid":false}
		return actual
	if source.get("kind") == "natural": return {"ok":true,"valid":true}
	# Re-equipping a still-coated weapon invalidates the captured hand. Wear
	# can legitimately change the item revision between targets of one swing.
	if actual.weapon.has("coating") and source.get("equipment_revision") != actual.weapon.equipment_revision: return {"ok":true,"valid":false}
	return {"ok":true,"valid":actual.weapon.profile == source.get("profile") and actual.weapon.material == source.get("material") and actual.weapon.condition > 0}
## COMBAT-009's explicit captured-offense exception. No target/roll is captured.
func capture_arrow(owner: Object, actor: String, source: Dictionary, policy: Dictionary) -> Dictionary:
	if owner != _core.get_ref().archery or not current(): return fail("stale_arrow_offense")
	var a: Dictionary = _core.get_ref().actors.physical_projection(_scope,actor)
	var m := model(actor)
	var items: Dictionary = _core.get_ref().items.equipment.combat_sources(_scope,actor,source)
	if actor != _core.get_ref().player_actor:
		var npc: Dictionary = _core.get_ref().items.equipment.npc_bow(_scope,actor,policy)
		if not npc.ok or not npc.get("available",false) or npc.source.id != source.id: return fail("captured_npc_bow_absent")
		items = {"ok":true,"weapon":npc.weapon}
	if not a.ok or not m.ok or not items.ok: return fail("arrow_offense_unavailable")
	var weapon := definition(items.weapon.profile,"weapon")
	if not weapon.ok or weapon.value.skill != "archery": return fail("physical_bow_required")
	return {"ok":true,"captured":{"actor":a,"model":m,"weapon":items.weapon,"definition":weapon,"player":actor == _core.get_ref().player_actor}}
func account_arrow(owner: Object, r: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if owner != core.archery or not owner.account_request_current(r) or not current(true): return fail("unauthorized_arrow_accounting")
	if not _attacks.has(r.operation):
		var v: Dictionary = core.actors.vital_projection(_scope,r.actor)
		if not v.ok: return v
		var cost := {"schema":"combat-cost-v1","session":_scope,"actor":r.actor,"operation":child([r.operation,"cost"]),"attack":r.operation,"content":v.content,"revision":v.revision,"amount":r.fatigue,"source":r.actor}
		_costs[cost.operation] = cost
		_attacks[r.operation] = {"request":r.duplicate(true),"cost_request":cost,"cost":{},"finished":false,"finish":{},"practice":{},"practice_done":false}
	var s: Dictionary = _attacks[r.operation]
	if s.request != r: return fail("changed_arrow_accounting")
	if s.cost.is_empty():
		var paid: Dictionary = core.actors.combat_cost(self,s.cost_request)
		if not paid.ok: return paid
		s.cost = paid
		if owner._fault("after_cost"): return fail("arrow_cost_ack_lost")
	if s.practice.is_empty():
		var v: Dictionary = core.actors.vital_projection(_scope,r.actor)
		if not v.ok: return v
		s.practice = {"schema":"combat-practice-v1","session":_scope,"actor":r.actor,"operation":child([r.operation,"release-practice"]),"attack":r.operation,"target":r.operation,"skills":r.skills,"amount":r.practice,"revision":v.revision}
		_practice[s.practice.operation] = s.practice
	if not s.practice_done:
		var practiced: Dictionary = core.actors.combat_practice(self,s.practice)
		if not practiced.ok: return practiced
		s.practice_done = true
		if owner._fault("after_practice"): return fail("arrow_practice_ack_lost")
	if not s.finished:
		var done: Dictionary = core.actors.combat_finish(self,_scope,r.actor,r.operation)
		if not done.ok: return done
		s.finished = true
	_costs.erase(s.cost_request.operation); _practice.erase(s.practice.operation); _attacks.erase(r.operation)
	return {"ok":true}
func arrow_contact(owner: Object, r: Dictionary) -> Dictionary:
	if owner != _core.get_ref().archery or not owner.impact_request_current(r): return fail("unauthorized_arrow_impact")
	return resolve(r)
func commit_player(owner: Object, r: Dictionary) -> Dictionary:
	if owner != _core.get_ref().player_combat or not owner.settlement_request_current(self,r) or not current(true) or r.get("session") != _scope or r.get("actor") != _core.get_ref().player_actor or r.get("contract") != "player-contact-v1": return fail("invalid_physical_commitment")
	if not _attacks.has(r.operation):
		if not current(): return fail("terminal_physical_commitment")
		if _attacks.size() >= MAX_OPERATIONS: return fail("physical_attack_capacity")
		var view: Dictionary = _core.get_ref().actors.vital_projection(_scope,r.actor)
		if not view.ok: return view
		var request := {"schema":"combat-cost-v1","session":_scope,"actor":r.actor,"operation":child([r.operation,"cost"]),"attack":r.operation,"content":view.content,"revision":view.revision,"amount":r.obligations.fatigue,"source":r.actor}
		_costs[request.operation] = request
		_attacks[r.operation] = {"request":r.duplicate(true),"cost_request":request,"cost":{},"finished":false,"finish":{}}
	var attack: Dictionary = _attacks[r.operation]
	if attack.request != r: return fail("physical_commitment_conflict")
	if attack.cost.is_empty():
		var applied: Dictionary = _core.get_ref().actors.combat_cost(self,attack.cost_request)
		if not applied.ok: return applied
		if faults.get("after_cost",false): faults.erase("after_cost"); return fail("physical_cost_ack_lost")
		attack.cost = applied
	return {"ok":true,"contract":CONTRACT,"operation":r.operation,"kind":"physical-commitment-v1","controlled":false,"cost":attack.cost.duplicate(true),"provenance":"COMBAT ordered physical commitment; CHAR cost receipt"}
func continuation(attack: String) -> bool:
	return current() and _attacks.has(attack) and not _attacks[attack].finished and _core.get_ref().actors.combat_activity.continuation(_scope,_core.get_ref().player_actor,attack)
func continuation_attack() -> String:
	var active: Dictionary = _core.get_ref().player_combat.projection().attack
	return active.get("id","") if not active.is_empty() and continuation(active.id) else ""
func continuation_time_allowed(attack: String) -> bool:
	if not continuation(attack): return false
	var core: RefCounted = _core.get_ref()
	var actor: String = core.player_actor
	var token: int = core.actors.combat_continuation_hold(self,_scope,actor,attack,{})
	var name := "CHAR:vitals:"+actor
	return token != 0 and not core.gates.blocked_except_scoped("simulation",[name],_scope,{name:token})
func finish_player(owner: Object, attack_id: String) -> Dictionary:
	if owner != _core.get_ref().player_combat or not current(true) or not _attacks.has(attack_id): return fail("stale_physical_finish")
	var attack: Dictionary = _attacks[attack_id]
	if attack.finished: return attack.finish.duplicate(true)
	var completed: Dictionary = _core.get_ref().actors.combat_finish(self,_scope,attack.request.actor,attack_id)
	if not completed.ok: return completed
	attack.finish = completed; attack.finished = true
	attack_settled.emit({"session":_scope,"attack":attack_id,"actor":attack.request.actor,"result":completed.duplicate(true)})
	return completed
func _award(s: Dictionary) -> Dictionary:
	var r: Dictionary = s.request
	if r.get("captured",{}).size() > 0 or r.origin != "player" or s.get("practice_done",false): return {"ok":true}
	if not s.has("practice_request"):
		var attack: Dictionary = _attacks[r.attack]
		var v: Dictionary = _core.get_ref().actors.vital_projection(_scope,r.actor)
		if not v.ok: return v
		var request := {"schema":"combat-practice-v1","session":_scope,"actor":r.actor,"operation":child([r.attack,r.target,"practice"]),"attack":r.attack,"target":r.target,"skills":[attack.request.obligations.practice_skill,attack.request.obligations.critical_skill],"amount":attack.request.obligations.practice,"revision":v.revision}
		_practice[request.operation] = request; s.practice_request = request
	var result: Dictionary = _core.get_ref().actors.combat_practice(self,s.practice_request)
	if not result.ok: return result
	if _fault(s,"after_practice"): return fail("physical_practice_ack_lost")
	s.practice_done = true; s["practice_result"] = result
	return {"ok":true}
func player_contact(owner: Object, r: Dictionary) -> Dictionary:
	if owner != _core.get_ref().player_combat or not current(true) or not owner.settlement_request_current(self,r) or not _attacks.has(r.get("attack")): return fail("invalid_physical_contact")
	if r.get("purpose") == "central":
		if r.contact.get("handling") == "mechanism": return _player_mechanism(r)
		if r.contact.get("kind") != "solid" or r.contact.get("handling") != "static-impact" or r.contact.get("target") != r.target: return fail("physical_environment_owner_unavailable")
		# This delivery exists only until player COMBAT consumes the contact.
		# AV observes the original committed source/point once, including lost ack.
		if _environment_pending.has(r.operation):
			var retained: Dictionary = _environment_pending[r.operation]
			return retained.result.duplicate(true) if retained.request == r else fail("changed_environment_delivery")
		var receipt := {"schema":CONTRACT,"session":_scope,"operation":r.operation,"attack":r.attack,"actor":r.actor,"target":r.target,"kind":"static-impact","source":r.source.duplicate(true),"components":[],"actual_loss":0,"stop_attack":false,"contact":r.contact.duplicate(true)}
		var result := {"ok":true,"contract":CONTRACT,"operation":r.operation,"target":r.target,"kind":"physical-contact-v1","controlled":false,"settlement":receipt,"provenance":"LOC classified static impact; no mutable environmental effect"}
		_environment_pending[r.operation] = {"request":r.duplicate(true),"result":result}
		environment_struck.emit(receipt.duplicate(true))
		if faults.get("after_static_impact",false): faults.erase("after_static_impact"); return fail("static_impact_ack_lost")
		return result.duplicate(true)
	if r.get("purpose") != "enemy": return fail("physical_environment_owner_unavailable")
	var result := resolve({"session":r.session,"operation":r.operation,"attack":r.attack,"actor":r.actor,"target":r.target,"source":r.source,"direction":r.direction,"elapsed_ms":r.elapsed_ms,"layout":r.aim.context.ticket,"origin":"player","contact":r.contact,"aim":r.aim})
	if not result.ok: return result
	return {"ok":true,"contract":CONTRACT,"operation":r.operation,"target":r.target,"kind":"physical-contact-v1","controlled":false,"settlement":result.receipt,"provenance":"COMBAT ordered settlement with actual CHAR/ITEM owner receipts"}

func _player_mechanism(r: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if not core.world.nonmagical_context(_scope).ok: return fail("required_environment_context")
	var owner: Node = core.placement.assembly.mechanism_owner()
	if owner == null: return fail("required_LOC_mechanism_owner")
	if not _environment_pending.has(r.operation): _environment_pending[r.operation] = {"request":r.duplicate(true),"result":{}}
	var work: Dictionary = _environment_pending[r.operation]
	if work.request != r: return fail("changed_environment_delivery")
	if not work.result.is_empty(): return work.result.duplicate(true)
	var outcome: Dictionary = owner.bash(self,r)
	if not outcome.ok: return outcome
	if r.session != _scope or not current(true) or not _environment_pending.has(r.operation): return fail("retired_environment_delivery")
	var receipt := {"schema":CONTRACT,"session":_scope,"operation":r.operation,"attack":r.attack,"actor":r.actor,"target":r.target,"kind":"mechanism","source":r.source.duplicate(true),"components":[],"actual_loss":0,"stop_attack":false,"outcome":outcome.duplicate(true),"contact":r.contact.duplicate(true),"context":core.world.nonmagical_context(_scope)}
	work.result = {"ok":true,"contract":CONTRACT,"operation":r.operation,"target":r.target,"kind":"physical-contact-v1","controlled":false,"settlement":receipt,"provenance":"Real deliberate environmental strike; committed CHAR swing cost, LOC lock/motion and unclaimed WORLD context"}
	environment_struck.emit(receipt.duplicate(true))
	if faults.get("after_mechanism",false): faults.erase("after_mechanism"); return fail("mechanism_ack_lost")
	return work.result.duplicate(true)
func enemy_contact(owner: Object, r: Dictionary) -> Dictionary:
	if owner != _core.get_ref().combat or not owner.settlement_request_current(self,r): return fail("invalid_enemy_contact")
	if r.get("intent",{}).get("purpose") == "door-bash": return _enemy_mechanism(r)
	if r.get("intent",{}).get("purpose") != "actor-melee": return fail("invalid_enemy_contact_purpose")
	var intent: Dictionary = r.intent
	var result := resolve({"session":r.session,"operation":r.operation,"attack":r.get("attack",r.operation),"actor":intent.actor,"target":intent.target,"source":intent.source,"direction":"","elapsed_ms":r.elapsed_ms,"layout":r.layout_ticket,"origin":"enemy","contact":r.contact,"aim":{}})
	if not result.ok: return result
	var kind: String = result.receipt.kind
	return {"ok":true,"contract":CONTRACT,"operation":r.operation,"kind":kind,"controlled":false,"completed":["physical-settlement"],"settlement":result.receipt,"provenance":"COMBAT shared physical settlement; actual CHAR/ITEM outcomes"}

func _enemy_mechanism(r: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if not current() or not core.world.nonmagical_context(_scope).ok: return fail("required_environment_context")
	var owner: Node = core.placement.assembly.mechanism_owner()
	if owner == null: return fail("required_LOC_mechanism_owner")
	if not _environment_pending.has(r.operation): _environment_pending[r.operation] = {"request":r.duplicate(true),"result":{}}
	var work: Dictionary = _environment_pending[r.operation]
	if work.request != r: return fail("changed_environment_delivery")
	if not work.result.is_empty(): return work.result.duplicate(true)
	var outcome: Dictionary = owner.npc_bash(self,r)
	if not outcome.ok: return outcome
	if not current() or not _environment_pending.has(r.operation): return fail("retired_environment_delivery")
	var receipt := {"schema":CONTRACT,"session":_scope,"operation":r.operation,"attack":r.operation,"actor":r.intent.actor,"target":r.intent.target,"kind":"mechanism","source":r.intent.source.duplicate(true),"components":[],"actual_loss":0,"stop_attack":false,"outcome":outcome.duplicate(true),"contact":r.contact.duplicate(true)}
	work.result = {"ok":true,"contract":CONTRACT,"operation":r.operation,"kind":"door-request","controlled":false,"completed":["loc-door-bash"],"settlement":receipt,"provenance":"Explicit NPC melee-cadence commitment; real LOC lock/motion, no player fatigue/crime or actor-miss fallback"}
	environment_struck.emit(receipt.duplicate(true))
	if faults.get("after_mechanism",false): faults.erase("after_mechanism"); return fail("mechanism_ack_lost")
	return work.result.duplicate(true)

func resolve(r: Dictionary) -> Dictionary:
	if _busy or not current(true) or r.get("session") != _scope or not E.IDs.valid_id(r.get("operation")) or not E.IDs.valid_id(r.get("target")) or r.actor == r.target: return fail("invalid_physical_operation")
	if not _targets.has(r.operation):
		if not current() or _targets.size() >= MAX_OPERATIONS: return fail("physical_retention_capacity_or_stale")
		var attacker: Dictionary = r.captured.model if r.has("captured") else model(r.actor)
		var defender := model(r.target)
		if not attacker.ok or not defender.ok: return fail("physical_model_unavailable")
		_targets[r.operation] = {"id":r.operation,"request":r.duplicate(true),"attacker":attacker,"defender":defender,"next":0,"component":{},"components":[],"shared_part":"","faults":{},"hold":0,"complete":false,"stop_attack":false,"termination":"","trace":[]}
	var s: Dictionary = _targets[r.operation]
	if s.request != r: return fail("physical_operation_conflict")
	if s.complete: return {"ok":true,"receipt":s.receipt.duplicate(true)}
	# Settle performed motion at the actual physical intake, before numeric
	# context/rolls or target writes. Empty melee opportunities need no flush.
	var scope := _scope
	_busy = true
	var boundary := _activity_boundary(r)
	if scope != _scope or _targets.get(r.operation) != s or not current(true): _busy = false; return fail("physical_scope_retired")
	if not boundary.ok: _busy = false; return _recovery(s,boundary)
	var result := _settle(s)
	_busy = false
	return result if result.ok else _recovery(s,result)
func _valid(s: Dictionary, broken_source_allowed := false, allow_adjacent := false) -> Dictionary:
	if _core.get_ref().snapshot().status == "dead": return {"ok":true,"eligible":false,"reason":"player-dead"}
	var geometry := _geometry(s.request.layout)
	if not geometry.ok or not geometry.eligible: return geometry
	var provider: Object = _provider.get_ref() if _provider != null else null
	var paired: bool = (not s.request.has("captured") and provider != null
		and get_script().resource_path == "res://scripts/combat/physical_settlement.gd"
		and provider.get_script() != null and provider.get_script().resource_path == "res://scripts/session/m2_encounter_facts.gd"
		and current(true) and provider.physical_melee_eligible(_core.get_ref(),_scope,s.request.actor,s.request.target))
	if not paired:
		for actor in ([s.request.target] if s.request.has("captured") else [s.request.actor,s.request.target]):
			var living := _living(actor,actor == s.request.target and _resource_target(s),actor == s.request.target)
			if not living.ok or not living.eligible: return living
	if not broken_source_allowed and not s.request.has("captured"):
		var source := source_valid(s.request.actor,s.request.source)
		if not source.ok: return source
		if not source.valid: return {"ok":true,"eligible":false,"reason":"source-changed"}
	# Only a positive, pure read may cover adjacent local bookkeeping.
	# Never retain it in the operation, including across a failed delivery.
	if allow_adjacent and paired and s.request.get("origin") == "enemy":
		var core: RefCounted = _core.get_ref()
		if (core.physical == self and core.items.equipment.get_script() == preload("res://scripts/item/equipment.gd")
				and core.items.condition.get_script() == preload("res://scripts/item/condition.gd")):
			return {"ok":true,"eligible":true,"adjacent":true}
	return {"ok":true,"eligible":true}
func _settle(s: Dictionary) -> Dictionary:
	if s.request.session != _scope or not current(true): return fail("physical_scope_retired")
	var first_valid := false
	if not s.has("slots"):
		if _core.get_ref().snapshot().status == "dead": s.termination = "player-dead"; s.stop_attack = true; return _complete(s)
		if not _allowed(s): return fail("physical_simulation_suspended")
		var valid := _valid(s,false,true)
		if not valid.ok: return valid
		if not valid.eligible: s.termination = valid.get("reason","interrupted"); s.stop_attack = true; return _complete(s)
		# _award has no work for an enemy. Slot selection reads local data.
		first_valid = valid.get("adjacent",false)
		var awarded := _award(s)
		if not awarded.ok: return awarded
		if s.request.source.kind == "weapon": s["slots"] = [{"id":"weapon","active":true}]
		elif s.attacker.value.model == "humanoid": s["slots"] = [{"id":"hand","active":true}]
		else: s["slots"] = s.attacker.value.components.duplicate(true)
	while s.next < s.slots.size():
		var slot: Dictionary = s.slots[s.next]
		if not slot.active:
			s.components.append({"id":slot.id,"kind":"inactive","D0":0,"Dp":0,"actual_loss":0}); s.next += 1; continue
		if s.component.is_empty():
			if not first_valid:
				var valid := _valid(s)
				if not valid.ok: return valid
				if not valid.eligible: s.termination = valid.get("reason","interrupted"); s.stop_attack = true; break
			first_valid = false
			if not _allowed(s): return fail("physical_simulation_suspended")
			var context := _numeric_context(s,slot)
			if not context.ok: return context
			var begun := Numeric.begin(_scope,child([s.id,slot.id,"numeric"]),context.value)
			if not begun.ok: return begun
			s.component = {"id":slot.id,"numeric":begun.state,"draws":{},"hooks":{},"phase":"numeric","outcomes":{},"requests":{},"Dp":0,"source_broken":false,"trace":[]}
		var completed := _component(s,s.component)
		if not completed.ok: return completed
		if s.request.session != _scope or not current(true): return fail("physical_scope_retired")
		var c: Dictionary = s.component
		var impulse := _settle_impulse(s,c)
		if not impulse.ok: return impulse
		var health: Dictionary = c.get("health_result",{})
		var terminal: Dictionary = _core.get_ref().actors.terminal_projection(_scope,s.request.target)
		var outcome := {"id":c.id,"kind":c.numeric.result.kind,"D0":c.numeric.result.D0,"Dp":c.Dp,"actual_loss":health.get("applied",0),"restored":health.get("restored",0),"death":terminal.get("dead",false),"terminal":terminal,"physical":health.duplicate(true),"part":c.numeric.result.part,"critical":c.numeric.result.critical,"numeric":c.numeric.duplicate(true),"outcomes":c.outcomes.duplicate(true),"trace":c.trace.duplicate(),"draws":c.draws.duplicate(),"termination":c.get("termination","")}
		outcome["knockback"] = impulse.duplicate(true)
		s.components.append(outcome); s.next += 1; s.component = {}
		var event := {"session":_scope,"operation":s.id,"attack":s.request.attack,"actor":s.request.actor,"target":s.request.target,"model":s.defender.value.model,"model_id":s.defender.identity.record,"source":s.request.source.duplicate(true),"point":s.request.contact.get("point",Vector3.ZERO),"component":outcome.duplicate(true)}
		_audio_sequence += 1
		event["cue_sequence"] = _audio_sequence
		if s.request.origin == "enemy" and not s.request.has("captured"):
			event["swing_origin"] = s.request.contact.get("origin",event.point)
		_present(event)
		_settled_event = event
		component_settled.emit(event)
		_settled_event = {}
		if s.request.session != _scope or not current(true): return fail("physical_scope_retired")
		if s.stop_attack or not outcome.termination.is_empty(): break
	return _complete(s)
func _numeric_context(s: Dictionary, slot: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	var airborne: bool = s.request.has("captured")
	var a: Dictionary = s.request.captured.actor if airborne else core.actors.physical_projection(_scope,s.request.actor)
	var d: Dictionary = core.actors.physical_projection(_scope,s.request.target)
	var defense: Dictionary = core.actors.protection.projection(_scope,s.request.target)
	if not a.ok: return a
	if not d.ok: return d
	if not defense.ok: return defense
	var route: String = "weapon" if s.request.source.kind == "weapon" else s.attacker.value.model
	var skill: String = s.attacker.value.skill
	var damage_range: Array = slot.get("range",[])
	var rank: int = s.attacker.value.natural_rank
	var material_damage := 0; var material_accuracy := 0; var factors: Array = []
	if route == "weapon":
		var source: Dictionary = {"ok":true,"weapon":s.request.captured.weapon} if airborne else core.items.equipment.combat_sources(_scope,s.request.actor,s.request.source)
		if not source.ok: return source
		var weapon: Dictionary = s.request.captured.definition if airborne else definition(source.weapon.profile,"weapon")
		if not weapon.ok: return weapon
		if not _policy.ranks.has(source.weapon.material) or not weapon.value.material_damage.has(source.weapon.material) or not weapon.value.material_accuracy.has(source.weapon.material): return fail("physical_material_mapping_unavailable")
		s["weapon_power"] = source.weapon.enchanted
		if not airborne and source.weapon.has("coating"):
			var item: Dictionary = source.weapon
			s.coated_weapon = {"id":item.id,"revision":item.revision,"equipment_revision":item.equipment_revision,"slot":item.slot,"coating":item.coating}
		skill = weapon.value.skill; damage_range = weapon.value.range
		rank = _policy.ranks[source.weapon.material]
		material_damage = weapon.value.material_damage[source.weapon.material]; material_accuracy = weapon.value.material_accuracy[source.weapon.material]
		for rule: Dictionary in s.defender.value.weapon_rules:
			if rule.category in ["any",weapon.value.category] and rule.material in ["any",source.weapon.material]: factors.append({"numerator":rule.numerator,"denominator":rule.denominator})
	if not a.skills.has(skill): return fail("physical_live_skill_unavailable")
	if route == "humanoid":
		var hand := Rule.hand_range(a.skills[skill],_policy.numeric)
		if not hand.ok: return hand
		damage_range = hand.range
	var offense: Dictionary = _policy.offense
	var hit_bonus := 0; var damage_bonus := 0; var backstab := 0
	if s.request.origin == "player":
		if not airborne:
			if not offense.swings.has(s.request.direction): return fail("physical_swing_policy_unavailable")
			hit_bonus = offense.swings[s.request.direction].hit; damage_bonus = offense.swings[s.request.direction].damage
		var expertise := Rule.proficiency(skill,a,offense)
		hit_bonus += expertise.hit
		damage_bonus += expertise.damage
		if route == "weapon" and offense.race_divisors.has(a.race):
			var racial: int = Rule.trunc_ratio(a.level,offense.race_divisors[a.race])
			hit_bonus += racial; damage_bonus += racial
		var pose: Dictionary = core.enemies.placement.sensory_pose(_scope,s.request.target,s.request.layout)
		if not pose.ok: return pose
		if pose.forward.dot(s.request.aim.forward) > float(offense.backstab_dot_min): backstab = int(a.skills.backstabbing)
	if route == "monster": damage_bonus = 0; hit_bonus = 0
	var enemy_damage: int = int(s.attacker.value.modifiers.enemy_damage)+Rule.group_damage(a,s.defender.value.group,offense)
	var reflex := 0
	if route == "monster":
		var gate: Dictionary = core.actors.combat_reflex(_scope)
		if not gate.ok: return gate
		reflex = gate.chance
	var attacker := _numeric_actor(a,s.attacker.value,s.request.actor == core.player_actor)
	var defender := _numeric_actor(d,s.defender.value,s.request.target == core.player_actor)
	var input := {"route":route,"range":damage_range,"rank":rank,"required_rank":maxi(int(s.defender.value.minimum_rank),int(_core.get_ref().actors._actors[s.request.target].record.get("transformation",{}).get("minimum_rank",0))),"unarmed_bypass":_policy.unarmed_bypass,"part_policy":_policy.part_policy,"parts":_policy.parts,"shared_part":s.shared_part if _policy.part_policy == "shared" else "","gate":reflex,"attacker":attacker,"defender":defender,"armor":defense.values,"route_modifier":int(a.skills[skill])+hit_bonus+material_accuracy+backstab,"supplied_damage":damage_bonus,"strength":a.strength_damage if route == "weapon" or (route == "humanoid" and s.request.origin == "player") else 0,"material_damage":material_damage,"enemy_damage":enemy_damage,"factors":factors,"backstab":backstab,"elapsed_ms":s.request.elapsed_ms,"policy":_policy.numeric}
	return {"ok":true,"value":input}
func _numeric_actor(v: Dictionary, m: Dictionary, player: bool) -> Dictionary:
	return {"luck":v.attributes.luck,"agility":v.attributes.agility,"dodging":v.skills.dodging,"critical":v.skills["critical-strike"],"accuracy":m.modifiers.accuracy,"biography":int(m.modifiers.biography)+int(v.get("avoid_hit",0)),"health":v.current.health,"maximum":v.maximum.health,"adrenaline":v.adrenaline,"improved":m.modifiers.improved_adrenaline,"class":"player" if player else m.model}
func _numeric(s: Dictionary, c: Dictionary) -> Dictionary:
	for index in 32:
		var result := Numeric.advance(c.numeric,c.draws,c.hooks)
		if not result.ok: return result
		if result.get("complete",false):
			c.Dp = result.result.D0
			if _policy.part_policy == "shared": s.shared_part = result.result.part
			return {"ok":true}
		if not _allowed(s): return fail("physical_simulation_suspended")
		if result.pending == "draw":
			var draw := _draw(c,result.key,result.bound)
			if not draw.ok: return draw
		else:
			_formula = {"session":_scope,"operation":s.id,"component":c.id,"hook":result.key}
			var input := {"value":result.value,"elapsed_ms":result.elapsed_ms,"attacker":s.request.actor,"target":s.request.target,"source":s.request.source,"component":c.id,"numeric":c.numeric.input}
			var adjusted: Dictionary = _core.get_ref().formulas.invoke(result.key,input,_core.get_ref(),self,_scope,_formula)
			_formula.clear()
			if not adjusted.ok: return adjusted
			c.hooks[result.key] = {"ok":true,"value":adjusted.value,"provider":adjusted.provider}
	return fail("physical_numeric_progress_limit")
func _component(s: Dictionary, c: Dictionary) -> Dictionary:
	if c.phase == "numeric":
		var valid := _valid(s)
		if not valid.ok: return valid
		if not valid.eligible:
			s.termination = valid.get("reason","interrupted"); s.stop_attack = true
			# A partially evaluated number is not a resolved component outcome.
			c.numeric["result"] = {"kind":"interrupted","D0":0,"part":"","critical":false}
			c["termination"] = s.termination; c.phase = "complete"
			return {"ok":true}
		var numeric := _numeric(s,c)
		if not numeric.ok: return numeric
		c.trace.append("numeric"); c.phase = "payload"
		if _fault(s,"after_numeric"): return fail("physical_numeric_ack_lost")
	# An explicitly absent payload or strike cannot change eligibility.
	# Every real effect, formula, wear, health write and retry checks afresh.
	var adjacent_valid := false
	for phase in ["payload","wear","strike","physical","reaction"]:
		if s.request.session != _scope or not current(true): return fail("physical_scope_retired")
		if c.phase != phase: continue
		if c.numeric.result.kind not in ["positive","zero"]:
			c.outcomes[phase] = {"ok":true,"kind":"not-hit"}
		else:
			var issued: bool = c.requests.has(phase) or (phase == "physical" and c.has("health_request")) or (phase == "wear" and c.has("wear_targets")) or (phase == "strike" and c.has("enchantment"))
			if phase=="reaction" and c.has("retaliation"): issued = true
			var skip_check := adjacent_valid
			adjacent_valid = false
			if not issued and not skip_check:
				var weapon_effect: bool = (phase == "strike" and s.get("weapon_power",false)) or (phase == "payload" and s.has("coated_weapon"))
				var empty_effect: bool = phase in ["payload","strike"] and s.attacker.value.get(phase) == "none" and not weapon_effect
				var valid := _valid(s,c.source_broken,empty_effect)
				adjacent_valid = valid.get("adjacent",false)
				if not valid.ok: return valid
				if not valid.eligible:
					c["termination"] = valid.get("reason","interrupted"); s.termination = c.termination
					var attacker := _living(s.request.actor)
					s.stop_attack = not attacker.get("eligible",false) or c.termination in ["source-changed","layout-replaced"]
					c.phase = "complete"
					return {"ok":true}
			if not issued and not _allowed(s): return fail("physical_simulation_suspended")
			var result := {}
			if phase == "wear": result = _wear(s,c)
			elif phase == "physical": result = _health(s,c)
			else: result = _effect(s,c,phase)
			if not result.ok: return result
			if s.request.session != _scope or not current(true): return fail("physical_scope_retired")
			c.outcomes[phase] = result
			if phase == "reaction":
				if not s.request.has("captured"):
					var attacker := _living(s.request.actor)
					if not attacker.ok: return attacker
					if not attacker.eligible: s.stop_attack = true; s.termination = "reaction-interruption"
		c.trace.append(phase)
		c.phase = {"payload":"wear","wear":"strike","strike":"physical","physical":"reaction","reaction":"complete"}[phase]
		if _fault(s,"after_"+phase): return fail("physical_phase_ack_lost")
	return {"ok":true}
func _health(s: Dictionary, c: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if not c.has("health_request"):
		var v: Dictionary = core.actors.vital_projection(_scope,s.request.target)
		if not v.ok: return v
		if s.request.target != core.player_actor:
			var pose: Dictionary = core.enemies.placement.sensory_pose(_scope,s.request.target,s.request.layout)
			if not pose.ok: return pose
			c["intake_position"] = pose.position
		var request := {"schema":"vital-intake-v1","session":_scope,"actor":s.request.target,"caller":"combat-physical","operation":child([s.id,c.id,"physical"]),"content":v.content,"revision":v.revision,"action":"damage","pool":"health","unit":"points","amount":c.Dp,"attribution":{"source":s.request.actor,"cause":"physical-arrow" if s.request.has("captured") else "physical-melee","component":c.id}}
		_issued[request.operation] = request; c.health_request = request
		if not s.has("vital_requests"): s["vital_requests"] = []
		s.vital_requests.append(request)
	if not c.has("health_result"):
		var result: Dictionary = core.actors.vital_intake(self,c.health_request)
		if not result.ok: return result
		if _fault(s,"after_health_commit"): return fail("physical_health_ack_lost")
		c.health_result = result
	if not c.get("health_ack",false) and c.health_result.get("phase") != "dead":
		var ack: Dictionary = core.actors.acknowledge_vital(self,c.health_request)
		if not ack.ok: return ack
		c.health_ack = true
	return {"ok":true,"kind":"physical","result":c.health_result.duplicate(true)}

func _settle_impulse(s: Dictionary, c: Dictionary) -> Dictionary:
	if c.has("impulse_result"): return c.impulse_result
	var core: RefCounted = _core.get_ref()
	var health: Dictionary = c.get("health_result",{})
	var terminal: Dictionary = core.actors.terminal_projection(_scope,s.request.target)
	if s.request.target == core.player_actor or health.is_empty() or c.Dp <= 0 or not c.has("intake_position") or terminal.get("dead",false):
		c["impulse_result"] = {"ok":true,"kind":"ineligible"}; return c.impulse_result
	var direction: Vector3 = s.request.aim.get("forward",Vector3.ZERO)
	if s.request.origin == "player": direction = s.request.contact.point-s.request.aim.origin
	if s.request.origin == "enemy": direction = s.request.contact.point-s.request.contact.origin
	var request := {"session":_scope,"operation":child([s.id,c.id,"impulse"]),"actor":s.request.target,"layout":s.request.layout.duplicate(true),"position":c.intake_position,"direction":direction,"Dp":int(c.Dp)}
	_impulse_issued[request.operation] = request
	if not s.has("impulse_requests"): s["impulse_requests"] = []
	if request not in s.impulse_requests: s.impulse_requests.append(request)
	var result: Dictionary = core.movement.physical_impulse(self,request)
	if not result.ok: return result
	if _fault(s,"after_impulse_commit"): return fail("physical_impulse_ack_lost")
	c["impulse_result"] = result
	return result
func _wear(s: Dictionary, c: Dictionary) -> Dictionary:
	if c.numeric.result.D0 <= 0: return {"ok":true,"kind":"no-positive-D0"}
	var core: RefCounted = _core.get_ref()
	if not c.has("wear_targets"):
		var offensive: Dictionary = core.items.equipment.arrow_wear_source(_scope,s.request.actor,s.request.source,s.request.captured.weapon) if s.request.has("captured") else core.items.equipment.combat_sources(_scope,s.request.actor,s.request.source)
		var defensive: Dictionary = core.items.equipment.combat_sources(_scope,s.request.target,{"kind":"natural"},c.numeric.result.part)
		var policy: Dictionary = core.items.equipment.definition("physical-wear")
		if not offensive.ok: return offensive
		if not defensive.ok: return defensive
		if not policy.ok: return policy
		var draws := {}
		for attempt in 4:
			var wear := preload("res://scripts/rule/item_wear.gd").resolve(policy.value,c.numeric.result.D0,c.numeric.result.part,offensive.weapon,defensive.shield,defensive.armor,draws)
			if wear.ok:
				var targets: Array = []
				for key in wear.targets:
					var target: Dictionary = wear.targets[key]
					if offensive.weapon.get("absent",false) and target.id == offensive.weapon.get("id"): continue
					target["actor"] = s.request.actor if target.id == offensive.weapon.get("id") else s.request.target
					targets.append(target)
				c["wear_targets"] = targets; c["wear_next"] = 0; c["wear_results"] = []; break
			if wear.get("kind") != "required_retained_wear_draw": return wear
			var drawn := _draw(c,"wear:"+wear.source,100)
			if not drawn.ok: return drawn
			draws[wear.source] = drawn.value
		if not c.has("wear_targets"): return fail("physical_wear_progress_limit")
	while c.wear_next < c.wear_targets.size():
		var target: Dictionary = c.wear_targets[c.wear_next]
		var result := {"ok":true,"kind":"zero-wear","applied":0,"new_break":false}
		if target.amount > 0:
			var request := {"session":_scope,"operation":child([s.id,c.id,"wear",target.id]),"actor":target.actor,"id":target.id,"revision":target.revision,"amount":target.amount,"outcome":child([s.id,c.id,"physical-wear"])}
			_wear_issued[request.operation] = request
			if not s.has("wear_requests"): s["wear_requests"] = []
			if request not in s.wear_requests: s.wear_requests.append(request)
			result = core.items.condition.combat_execute(self,request)
			if not result.ok: return result
			if _fault(s,"after_wear_commit"): return fail("physical_wear_ack_lost")
		if result.new_break and target.id == s.request.source.get("id"): c.source_broken = true; s.stop_attack = true
		c.wear_results.append(result.duplicate(true)); c.wear_next += 1
	return {"ok":true,"kind":"wear","results":c.wear_results.duplicate(true)}
func condition_prepare(event: Dictionary) -> Dictionary:
	var r: Dictionary = event.get("request",{})
	var request: Dictionary = _wear_issued.get(r.get("request"),{})
	var kind: String = event.get("profile",{}).get("classification","")
	var supported := kind == "physical" or (kind == "enchanted" and bool(_core.get_ref().items.enchantments.validate(event.before)))
	if request.is_empty() or not wear_current(request) or event.get("provider") != "combat.physical-v1" or r.get("outcome") != request.outcome or r.get("id") != request.id or r.get("amount") != request.amount or event.get("before",{}).get("revision") != request.revision or not supported or not event.get("requirements",["missing"]).is_empty(): return fail("unqualified_physical_condition_outcome")
	return {"ok":true,"contract":"item-condition-v1","phase":"physical-wear","participants":[]}
func condition_phase(event: Dictionary) -> Dictionary:
	var request: Dictionary = _wear_issued.get(event.get("request",{}).get("request"),{})
	if request.is_empty() or not wear_current(request) or event.get("delivery") != "feedback" or event.get("phase") != "physical-wear": return fail("required_condition_phase_provider")
	return {"ok":true}
## The dose was selected during creation. Use the exact physical dispatch
## and release proofs, without a creature activation counter or chance draw.
func _weapon_payload(s: Dictionary, c: Dictionary) -> Dictionary:
	var weapon: Dictionary = s.coated_weapon
	if weapon.coating.trigger == "critical-melee" and not c.numeric.result.critical: return {"ok":true,"kind":"trigger-ineligible"}
	var core: RefCounted = _core.get_ref()
	var provider := "magic.condition-contact-v1"
	var binding: WeakRef = _effects.get(provider)
	if binding == null or binding.get_ref() == null or binding.get_ref() != core.conditions: return fail("required_weapon_poison_provider")
	if not c.requests.has("payload"):
		c.requests.payload = {"session":_scope,"operation":child([s.id,c.id,"payload",weapon.id,weapon.coating.signature]),
			"attack":s.request.attack,"actor":s.request.actor,"target":s.request.target,"component":c.id,"phase":"payload",
			"source":s.request.source.duplicate(true),"weapon":weapon,"D0":c.numeric.result.D0,"Dp":c.Dp}
	var r: Dictionary = c.requests.payload
	_effect_dispatch = {"owner":core.conditions,"request":r}
	var result := _settle_dose(core,s,c,r)
	_effect_dispatch.clear()
	if result.ok:
		if not s.has("effect_requests"): s.effect_requests = []
		s.effect_requests.append({"provider":provider,"request":r})
	return result

func _settle_dose(core: RefCounted, s: Dictionary, c: Dictionary, r: Dictionary) -> Dictionary:
	var items: RefCounted = core.items.coatings
	var reserved: Dictionary = items.reserve(self,r)
	if not reserved.ok: return reserved
	if not c.has("exposure"):
		var outcome := _callback(core.conditions,"physical_phase",r)
		if not outcome.get("ok",false): return outcome
		if not core.conditions.contacts.admitted(r,outcome) or outcome.kind not in ["applied","resisted"] or outcome.pending_physical != r.Dp: return fail("invalid_weapon_exposure")
		if _fault(s,"after_payload_commit"): return fail("physical_effect_ack_lost")
		c.exposure = outcome
	var settled: Dictionary = items.settle(self,r,c.exposure)
	if not settled.ok: return settled
	if _fault(s,"after_coating_spend"): return fail("coating_ack_lost")
	if not items.acknowledge(self,r): return fail("coating_release_pending")
	return c.exposure.merged({"spent":settled.spent})

func _effect(s: Dictionary, c: Dictionary, phase: String) -> Dictionary:
	if c.numeric.result.D0 <= 0: return {"ok":true,"kind":"no-positive-D0"}
	if phase == "payload" and s.has("coated_weapon") and c.numeric.input.route == "weapon":
		return _weapon_payload(s,c)
	if phase == "strike" and c.source_broken: return {"ok":true,"kind":"broken-live-source"}
	if phase == "strike" and s.get("weapon_power",false):
		var result: Dictionary = _core.get_ref().items.enchantments.strike(self,s,c)
		if not result.ok or c.source_broken or s.attacker.value.strike == "none": return result
	var model_value: Dictionary = s.defender.value if phase == "reaction" else s.attacker.value
	var id: String = model_value[phase]
	if phase=="reaction":
		var ring: Dictionary = preload("res://scripts/magic/artifact_combat.gd").reaction(_core.get_ref().items.enchantments,s,c)
		if not ring.ok or id=="none": return ring
		if ring.kind=="namira":
			var attacker := _living(s.request.actor)
			if not attacker.ok: return attacker
			if not attacker.eligible: return ring
	if id == "none": return {"ok":true,"kind":"explicit-none"}
	var policy := definition(id,"phase")
	if not policy.ok: return policy
	if c.numeric.input.route not in policy.value.routes: return {"ok":true,"kind":"route-ineligible"}
	var binding: WeakRef = _effects.get(policy.value.provider)
	if binding == null or not is_instance_valid(binding.get_ref()): return fail("required_physical_phase_provider")
	if not c.requests.has(phase):
		var frequency_key: String = (s.request.target if phase == "reaction" else s.request.actor)+":"+id
		var state: Dictionary = _frequency.get(frequency_key,{"actor":s.request.target if phase == "reaction" else s.request.actor,"count":0,"last_ms":-1000000000000})
		if not c.has("frequency"): c["frequency"] = {}
		if not c.frequency.has(phase):
			if _frequency.size() >= MAX_OPERATIONS and not _frequency.has(frequency_key): return fail("physical_frequency_capacity")
			state.count += 1; _frequency[frequency_key] = state
			c.frequency[phase] = {"count":state.count,"last_ms":state.last_ms,"now_ms":Rule.trunc_ratio(_elapsed_ns,1000000)}
		var admitted: Dictionary = c.frequency[phase]
		var f: Dictionary = policy.value.frequency
		var now_ms: int = admitted.now_ms
		var reason := ""
		if admitted.count%int(f.every) != 0: reason = "frequency-count"
		elif now_ms-int(admitted.last_ms) < int(f.cooldown_ms): reason = "frequency-cooldown"
		else:
			var draw := _draw(c,"phase:"+phase,100)
			if not draw.ok: return draw
			if not Rule.percentile(f.chance,draw.value).success: reason = "frequency-chance"
		c.requests[phase] = {"session":_scope,"operation":child([s.id,c.id,phase]),"attack":s.request.attack,"actor":s.request.actor,"target":s.request.target,"component":c.id,"phase":phase,"source":s.request.source.duplicate(true),"D0":c.numeric.result.D0,"Dp":c.Dp,"elapsed_ms":now_ms,"origin":"primary","chain_depth":0,"definition":policy.identity,"frequency_key":frequency_key,"skip":reason}
	var request: Dictionary = c.requests[phase]
	if not s.has("effect_requests"): s["effect_requests"] = []
	var entry := {"provider":policy.value.provider,"request":request}
	if request.skip.is_empty() and entry not in s.effect_requests: s.effect_requests.append(entry)
	if not request.skip.is_empty(): return {"ok":true,"kind":request.skip}
	_effect_dispatch = {"owner":binding.get_ref(),"request":request}
	var result := _callback(binding.get_ref(),"physical_phase",request)
	_effect_dispatch.clear()
	if not result.get("ok",false): return result
	if not E.keys(result,["ok","session","operation","phase","kind","pending_physical","receipt"]) or result.session != _scope or result.operation != request.operation or result.phase != phase or result.kind not in ["applied","resisted"] or not Rule.integer(result.pending_physical,0,1000000000) or not result.receipt is Dictionary or result.receipt.is_empty() or (phase != "strike" and result.pending_physical != request.Dp): return fail("invalid_physical_phase_receipt")
	if _fault(s,"after_"+phase+"_commit"): return fail("physical_effect_ack_lost")
	if phase == "strike": c.Dp = result.pending_physical
	_frequency[request.frequency_key].last_ms = request.elapsed_ms
	return result
func _complete(s: Dictionary) -> Dictionary:
	var total := 0; var actual := 0; var restored := 0
	var kind := "interrupted" if not s.termination.is_empty() else "miss"
	for c: Dictionary in s.components:
		total += int(c.D0); actual += int(c.actual_loss); restored += int(c.get("restored",0))
		if c.kind == "positive": kind = "hit"
		elif kind != "hit" and c.kind in ["zero","ineffective"]: kind = c.kind
	# Components are final and private until release. Perception, release
	# and the pending receipt can read one set. Events and every outward
	# delivery (including retries) still get detached copies.
	s.receipt = {"schema":CONTRACT,"session":_scope,"operation":s.id,"attack":s.request.attack,"actor":s.request.actor,"target":s.request.target,"source":s.request.source.duplicate(true),"definitions":{"policy":_policy_origin.duplicate(true),"attacker":{"identity":s.attacker.identity,"winner":s.attacker.winner},"target":{"identity":s.defender.identity,"winner":s.defender.winner}},"kind":kind,"components":s.components,"resolved_total":total,"actual_loss":actual,"restored":restored,"stop_attack":s.stop_attack,"termination":s.termination,"practice":s.get("practice_result",{}).duplicate(true)}
	s.complete = true
	if s.hold != 0: _core.get_ref().gates.release(s.hold,"COMBAT:physical:"+s.id); s.hold = 0
	return {"ok":true,"receipt":s.receipt.duplicate(true)}
func retire_scope(scope: String) -> void:
	if scope != _scope: return
	for s: Dictionary in _targets.values():
		if s.get("hold",0) != 0: _core.get_ref().gates.release(s.hold,"COMBAT:physical:"+s.id)
	_scope = ""; _provider = null
	for records in [_definitions,_attacks,_targets,_issued,_costs,_practice,_wear_issued,_effects,_frequency,_frequency_retirement,_cue_results]: records.clear()
	_formula.clear(); _last_packet.clear(); _elapsed_ns = 0
	_impulse_issued.clear()
	_environment_pending.clear()

const NATIVE_DICTS := ["frequency","definitions","configuration"]
func native_capture() -> Dictionary:
	if not _environment_pending.is_empty(): return fail("unsettled_native_environment_contact")
	if _busy or not _formula.is_empty() or not _attacks.is_empty() or not _targets.is_empty() or not _issued.is_empty() or not _costs.is_empty() or not _practice.is_empty() or not _wear_issued.is_empty() or not _impulse_issued.is_empty(): return fail("unsettled_native_physical")
	if _provider == null and _effects.is_empty() and _player_model.is_empty() and _policy.is_empty() and _policy_origin.is_empty() and _elapsed_ns == 0:
		for records in [_attacks,_targets,_issued,_costs,_practice,_wear_issued,_frequency,_cue_results,_impulse_issued]:
			if not records.is_empty(): return fail("disabled_physical_has_history")
		return {"ok":true,"payload":{"schema":"physical-native-v2","disabled":true}}
	var selected := {}
	for key in _native_definition_keys({"player_model":_player_model,"origin":_policy_origin}):
		var read: Dictionary = _core.get_ref().actors.definitions.query(Data.DOMAIN,"profiles",key)
		if not read.ok: return fail("missing_native_physical_definition")
		selected[key] = Data.runtime(read.record.value)
	var value := {"schema":"physical-native-v2","frequency":_frequency,"definitions":selected,"elapsed_ns":_elapsed_ns,"configuration":{"player_model":_player_model,"policy":_policy,"origin":_policy_origin}}
	var payload := preload("res://scripts/save/native_vectors.gd").portable(value,_scope,_core.get_ref().actors.definitions.content_ticket())
	var checked := native_validate(payload)
	return {"ok":true,"payload":payload} if checked.ok else checked

func _native_definition_keys(configuration: Dictionary) -> Dictionary:
	var keys := {}
	keys[configuration.get("player_model","")] = true
	var origin: Variant = configuration.get("origin",{})
	if origin is Dictionary and origin.get("identity") is Dictionary: keys[origin.identity.get("record","")] = true
	return keys

func native_revision() -> int:
	return hash([_scope,_busy,_formula,_attacks,_targets,_issued,_costs,_practice,_wear_issued,_frequency,_elapsed_ns,_cue_results,_impulse_issued,_player_model,_policy,_policy_origin,_environment_pending])

func _native_policy(configuration: Dictionary, selected: Dictionary) -> Dictionary:
	var origin: Variant = configuration.get("origin")
	if not origin is Dictionary or not origin.get("identity") is Dictionary: return fail("invalid_native_physical_policy")
	var key: Variant = origin.identity.get("record")
	if not E.IDs.valid_id(key) or not selected.has(key): return fail("invalid_native_physical_policy")
	var read: Dictionary = _core.get_ref().actors.definitions.query(Data.DOMAIN,"profiles",key)
	if not read.ok or read.record.value.get("kind") != "policy": return fail("incompatible_native_physical_policy")
	var expected: Dictionary = Data.runtime(read.record.value)
	# Compare portable provenance: staging roots/tokens are deliberately absent
	# from native records, while definition identity and durable sources survive.
	var origin_expected: Dictionary = preload("res://scripts/save/native_vectors.gd").encode({"identity":read.record.identity,"winner":read.record.winner,"fields":read.record.get("fields",{})})
	var n = preload("res://scripts/data/actor_input_formats.gd")
	if not n.equal_input(origin,origin_expected) or not n.equal_input(configuration.get("policy"),expected) or not n.equal_input(selected[key],expected): return fail("incompatible_native_physical_policy")
	return {"ok":true}

func native_validate(payload: Dictionary) -> Dictionary:
	if payload == {"schema":"physical-native-v2","disabled":true}: return {"ok":true}
	var records = preload("res://scripts/save/native_records.gd")
	var vectors = preload("res://scripts/save/native_vectors.gd")
	var n = preload("res://scripts/data/actor_input_formats.gd")
	if not records.shape(payload,"physical-native-v2",NATIVE_DICTS,["elapsed_ns"]): return fail("invalid_native_physical_schema")
	var configuration: Dictionary = payload.configuration
	if configuration.size() != 3 or not payload.definitions.has(configuration.get("player_model")) or not configuration.get("policy") is Dictionary or not configuration.get("origin") is Dictionary: return fail("invalid_native_physical_configuration")
	var policy := _native_policy(configuration,payload.definitions)
	if not policy.ok: return policy
	var supplied_keys := {}
	for key in payload.definitions: supplied_keys[key] = true
	if supplied_keys != _native_definition_keys(configuration): return fail("incomplete_native_physical_definitions")
	for key in payload.definitions:
		var read: Dictionary = _core.get_ref().actors.definitions.query(Data.DOMAIN,"profiles",key)
		if not read.ok or not n.equal_input(payload.definitions[key],Data.runtime(read.record.value)): return fail("incompatible_native_physical_definition")
	for value in payload.frequency.values():
		if not value is Dictionary or not E.IDs.valid_id(value.get("actor")) or not n.integer(value.get("count"),0,9007199254740991) or not n.integer(value.get("last_ms"),-9007199254740991,9007199254740991): return fail("invalid_native_effect_cadence")
	if not vectors.valid(payload): return fail("invalid_native_physical_vectors")
	return {"ok":true}

func native_hydrate(owner: Object, packet: Dictionary, payload: Dictionary, layouts: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if owner != persistence or not core.reconstruction.participant_current(owner,packet) or packet.phase != "hydrate" or not _attacks.is_empty() or not _targets.is_empty(): return fail("unauthorized_native_physical_hydration")
	var checked := native_validate(payload)
	if not checked.ok: return checked
	if payload.get("disabled",false):
		return {"ok":native_capture() == {"ok":true,"payload":payload}}
	var state: Dictionary = preload("res://scripts/save/native_vectors.gd").runtime(payload,packet.ticket.scope,packet.content,layouts)
	_scope = packet.ticket.scope; _provider = weakref(core.provider)
	_player_model = state.configuration.player_model; _policy = state.configuration.policy; _policy_origin = state.configuration.origin
	_attacks.clear(); _targets.clear(); _issued.clear(); _costs.clear(); _practice.clear()
	_wear_issued.clear(); _frequency = state.frequency; _cue_results.clear(); _impulse_issued.clear(); _elapsed_ns = int(state.elapsed_ns)
	return {"ok":true}

func native_early(owner: Object, packet: Dictionary, payload: Dictionary) -> Dictionary:
	if owner != persistence or not _core.get_ref().reconstruction.participant_current(owner,packet) or packet.phase != "early": return fail("unauthorized_native_physical_early")
	if payload == {"schema":"physical-native-v2","disabled":true}: return {"ok":native_capture() == {"ok":true,"payload":payload}}
	var checked := _native_policy(payload.configuration,payload.definitions)
	if not checked.ok: return checked
	_elapsed_ns = int(payload.elapsed_ns)
	_policy = payload.configuration.policy.duplicate(true)
	return {"ok":true}

signal operation_released(operation: String)

## Called after the attack producer has accepted this exact settled contact.
func release_target(owner: Object, id: String) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if owner not in [core.player_combat,core.combat,core.archery] or not current(true): return fail("stale_physical_release")
	if _environment_pending.has(id):
		var npc: bool = _environment_pending[id].request.get("intent",{}).get("purpose") == "door-bash"
		if owner != (core.combat if npc else core.player_combat) or _environment_pending[id].result.is_empty(): return fail("unfinished_environment_delivery")
		_environment_pending.erase(id)
		operation_released.emit(id)
		return {"ok":true}
	var s: Dictionary = _targets.get(id,{})
	if s.is_empty(): return {"ok":true} # Static impacts have no mutable settlement.
	if not s.complete: return fail("unfinished_physical_release")
	if s.request.has("captured"):
		if owner != core.archery: return fail("unauthorized_arrow_release")
	elif (s.request.origin == "player" and owner != core.player_combat) or (s.request.origin == "enemy" and owner != core.combat): return fail("unfinished_physical_release")
	for request: Dictionary in s.get("vital_requests",[]):
		var result: Dictionary = core.actors.release_vital(self,request)
		if not result.ok: return result
	for request: Dictionary in s.get("wear_requests",[]):
		var result: Dictionary = core.items.condition.release_combat(self,request)
		if not result.ok: return result
	for request: Dictionary in s.get("impulse_requests",[]):
		if not core.movement.release_impulse(self,request): return fail("unfinished_impulse_release")
	# Effects own their current gameplay state; a phase provider must release its
	# delivery receipt before COMBAT can discard the coordinating request.
	for entry: Dictionary in s.get("effect_requests",[]):
		var binding: WeakRef = _effects.get(entry.provider)
		if binding == null or not is_instance_valid(binding.get_ref()): return fail("required_physical_phase_provider")
		_effect_release = {"owner":binding.get_ref(),"request":entry.request}
		var result := _callback(binding.get_ref(),"release_physical_phase",entry.request)
		_effect_release.clear()
		if typeof(result.get("ok")) != TYPE_BOOL or not result.ok: return fail("physical_phase_release_pending")
	for request: Dictionary in s.get("vital_requests",[]): _issued.erase(request.operation)
	for request: Dictionary in s.get("wear_requests",[]): _wear_issued.erase(request.operation)
	for request: Dictionary in s.get("impulse_requests",[]): _impulse_issued.erase(request.operation)
	if s.has("practice_request"): _practice.erase(s.practice_request.operation)
	for c: Dictionary in s.components:
		var cue_id := child([id,c.id,"death" if c.get("death",false) else "hurt"])
		_cue_results.erase(cue_id)
		if _visuals != null and is_instance_valid(_visuals.get_ref()): _visuals.get_ref().release_cue(self,s.request.target,cue_id)
	core.sensing.release_combat_outcome(self,id)
	core.resource_consequences.release_physical(self,_scope,id)
	_targets.erase(id)
	_retire_frequency()
	operation_released.emit(id)
	if s.request.session != _scope or not current(true): return fail("retired_physical_release")
	return {"ok":true}

func release_player(owner: Object, id: String) -> Dictionary:
	if owner != _core.get_ref().player_combat or not current(true): return fail("stale_player_release")
	for work: Dictionary in _environment_pending.values():
		if work.request.attack == id: return fail("unreleased_environment_contact")
	var attack: Dictionary = _attacks.get(id,{})
	if attack.is_empty(): return {"ok":true}
	if not attack.finished: return fail("unfinished_player_release")
	for s: Dictionary in _targets.values():
		if s.request.origin == "player" and s.request.attack == id: return fail("unreleased_player_contact")
	_costs.erase(attack.cost_request.operation); _attacks.erase(id)
	return {"ok":true}

func actor_unavailable(owner: Object, scope: String, actor: String) -> void:
	var core: RefCounted = _core.get_ref()
	if owner != core.enemies or scope != _scope or core.enemies.sensory_actor(scope,actor).ok: return
	_frequency_retirement[actor] = true
	_retire_frequency()

func _retire_frequency() -> void:
	for actor: String in _frequency_retirement.keys():
		var pending := false
		for s: Dictionary in _targets.values():
			if actor in [s.request.actor,s.request.target]: pending = true; break
		if pending: continue
		for key: String in _frequency.keys():
			if _frequency[key].actor == actor: _frequency.erase(key)
		_frequency_retirement.erase(actor)
