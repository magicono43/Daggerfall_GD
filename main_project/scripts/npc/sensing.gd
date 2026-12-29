extends RefCounted
## NPC observation/intent authority. No navigation, hit, death, rest or SAVE authority.
signal language_pacified(session: String, subject: String, skill: String, sequence: int)
const Language = preload("res://scripts/rule/language_pacification.gd")
const Policy = preload("res://scripts/data/sensing_policy.gd")
const E = preload("res://scripts/data/enemy_archetypes.gd")
const Stealth = preload("res://scripts/rule/stealth_formula.gd")
const Mapping = preload("res://scripts/rule/random_mapping.gd")
const RELATION_FIELDS := ["ok","allowed","hostile","ally","suppressed_observer","suppressed_target","protection","quest_allowed","provenance"]
const CONTEXT_FIELDS := ["ok","active","speed_fraction","invisibility","chameleon","shadow","counter","alternate","noise","dungeon","provenance"]
var _core: WeakRef
var _provider: WeakRef
var _candidate_targets := [] # Optional declared relationship domain; runtime only.
var _bounded_candidates := false
var _paired_perception := false # Optional pure provider; no frame-spanning cache.
var _batch_perception := false
var _read_epoch := 0 # Invalidates invocation-local facts at any external handoff.
var _scope := ""
var _policy := {}
var _content := -1
var _policies := {}
var _profiles := {}
var _tracks := {}
var _targets := {}
var _retaliation := {}
var _language := {} # First encounter and current protection for this NPC lifetime.
var _language_pending := [] # Only this interval's undelivered cancellations / practice.
var _notice_sequence := 0 # Session-local presentation identity, never a SAVE fact.
var _peace := {} # Current NPC -> protected caster relationships, no timed expiry.
var _outcomes := {}
var _alert_minute := -1
# One {minute, decay} for the player, or visit -> actor -> timing for
# contributor mode. The session's locked rest policy selects one shape.
var _alerts := {}
var _practice_cursor := 0 # Last reported game minute + 1; no per-minute collection.
var _practice_pending := {} # Only the current unacknowledged request.
var _practice_delivering := false # A provider callback cannot recursively deliver.
var _operation := {}
var _elapsed := 0
var _last_interval := -1
var _last_packet := {}
var _last_result := {}
var stage_sample: Variant = null # Optional course timestamps, one interval only.
var geometry_sample: Variant = null # Opt-in observer, cleared each measured interval.
var _retired_interval := {} # An actual settled interval invalidated by defeat.
var _revision := 0
var _relationship_revision := 0
var _next_reassessment := {}
var _busy := false
var _geometry_generation := 0
var infighting := false
var enhanced := true
var faults := {} # Failure-only acknowledgement qualification.
var relevance: RefCounted # NPC work selection, independent of resident lifetime.

func _init(core: RefCounted) -> void:
	_core = weakref(core)
	relevance = preload("res://scripts/npc/relevance.gd").new(core,self)
func failure(kind: String) -> Dictionary: return {"ok":false,"kind":kind}
func service_binding() -> Dictionary:
	return {"role":"npc-sensing","owner":"NPC","provider":self,"lifetime":"session","ready":true,"required":true,"random_purposes":["npc-perception"],"formula_hooks":[Stealth.HOOK]}
func bind(scope: String, services: Array) -> Dictionary:
	_candidate_targets.clear(); _bounded_candidates = false; _paired_perception = false; _batch_perception = false
	_read_epoch += 1
	var providers: Array = services.filter(func(s: Dictionary): return s.get("npc_perception",false))
	if providers.size() > 1: return failure("ambiguous_perception_provider")
	_scope = scope
	relevance.bind(scope,false)
	_provider = null # Hydrated idle state is not a live perception provider.
	if providers.is_empty(): return {"ok":true,"available":false} # No fabricated MAGIC/relationship defaults.
	var service: Dictionary = providers[0]
	_bounded_candidates = service.has("npc_perception_targets")
	_candidate_targets = service.get("npc_perception_targets",[]).duplicate(true) if service.get("npc_perception_targets",[]) is Array else []
	if _bounded_candidates and (not service.npc_perception_targets is Array or _candidate_targets.size() > 256 or _candidate_targets.any(func(id): return not E.IDs.valid_id(id))): return failure("invalid_perception_targets")
	if service.owner != "NPC" or service.lifetime != "session" or not service.get("ready",false) or not is_instance_valid(service.provider): return failure("invalid_perception_provider")
	for method in ["perception_context","perception_relation","perception_outcome"]:
		if not service.provider.has_method(method): return failure("missing_perception_method")
	if typeof(service.get("npc_relevance",false)) != TYPE_BOOL or (service.get("npc_relevance",false) and not service.provider.has_method("perception_relevance")): return failure("invalid_relevance_provider")
	if typeof(service.get("npc_perception_pair",false)) != TYPE_BOOL or (service.get("npc_perception_pair",false) and not service.provider.has_method("perception_pair")): return failure("invalid_pair_provider")
	_paired_perception = service.get("npc_perception_pair",false)
	if typeof(service.get("npc_perception_batch",false)) != TYPE_BOOL or (service.get("npc_perception_batch",false) and (not _paired_perception or not service.provider.has_method("perception_pairs"))): return failure("invalid_perception_batch")
	_batch_perception = service.get("npc_perception_batch",false)
	_provider = weakref(service.provider)
	relevance.bind(scope,service.get("npc_relevance",false))
	return {"ok":true,"available":true}

func formula_operation_current(operation: Dictionary) -> bool:
	return not _operation.is_empty() and operation == _operation and _current() and _core.get_ref().gates.simulation() and _operation.get("geometry") == _geometry_generation and _core.get_ref().calendar_interval_current(_last_packet)
func _current() -> bool:
	var core: RefCounted = _core.get_ref()
	return core != null and not _scope.is_empty() and core.snapshot().session == _scope and core.snapshot().ready and core.gates.safe and not core.busy() and _provider != null and is_instance_valid(_provider.get_ref())
func _call(method: String, packet: Dictionary) -> Dictionary:
	_read_epoch += 1
	if not _current(): return failure("provider_unavailable")
	var generation := _geometry_generation
	var monitor := preload("res://scripts/rule/formula_error_monitor.gd").new()
	OS.add_logger(monitor)
	var value: Variant = _provider.get_ref().call(method,packet.duplicate(true))
	OS.remove_logger(monitor)
	if not monitor.errors.is_empty() or not value is Dictionary or typeof(value.get("ok")) != TYPE_BOOL or not value.ok or not _current() or generation != _geometry_generation: return failure("provider_unavailable")
	return value
func _prepare(observer: String, preparation: Variant = null) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if core.actors.definitions == null: return failure("definitions_unavailable")
	var content: int = core.actors.definitions.content_ticket()
	if _content != content: _policies.clear(); _profiles.clear()
	var actor := _read_actor(observer,preparation)
	if not actor.ok or actor.player: return failure("observer_unavailable")
	var id: String = actor.sensing
	if _policies.has(id):
		_policy = _policies[id]
		_profiles[observer] = _policy
		return {"ok":true}
	var read: Dictionary = core.actors.definitions.query(Policy.DOMAIN,"policies",id)
	if not read.ok: return read
	_policy = read.record.value.duplicate(true)
	_policies[id] = _policy
	_profiles[observer] = _policy
	_content = content
	return {"ok":true}

func apply_settings(values: Dictionary) -> bool:
	for id in values:
		if id not in ["npc/infighting","npc/enhanced_combat_ai"] or typeof(values[id]) != TYPE_BOOL: return false
	if faults.get("settings_reject",false) or _busy: return false
	infighting = values.get("npc/infighting",infighting)
	enhanced = values.get("npc/enhanced_combat_ai",enhanced)
	_revision += 1
	_next_reassessment.clear()
	# Eligibility is checked afresh on the next eligible interval. Invalidate immediately
	# when possible, without a sensory draw or memory refresh.
	if _current(): _invalidate_targets()
	return true

func _actor(actor: String) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	var vital: Dictionary = core.actors.perception_capabilities(_scope,actor)
	if not vital.get("ok",false) or not vital.living: return failure("actor_unavailable")
	if actor == core.player_actor: return {"ok":true,"actor":actor,"player":true,"team":"player","reaction":"friendly"}
	var runtime: RefCounted = core.enemies.runtime_actor(_scope,actor) if core.enemies.has_method("runtime_actor") else null
	if runtime != null: return runtime.sensory if runtime.sensory.activated else failure("actor_unavailable")
	var npc: Dictionary = core.enemies.sensory_actor(_scope,actor,true)
	if not npc.ok or not npc.activated: return failure("actor_unavailable")
	npc.player = false
	return npc

## Only the current pure perception batch owns this preparation. Its epoch is
## discarded at a provider/formula handoff; ordinary calls always read afresh.
func _read_actor(actor: String, read: Variant = null) -> Dictionary:
	if read == null: return _actor(actor)
	if not read.has("actors"): read.actors = {}
	if not read.actors.has(actor): read.actors[actor] = _actor(actor)
	return read.actors[actor]
func _pose(actor: String, ticket: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if actor == core.player_actor: return core.placement.sensory_pose(_scope,ticket) if is_instance_valid(core.placement) else failure("pose_unavailable")
	return core.enemies.placement.sensory_pose(_scope,actor,ticket)
func _relation(observer: String, target: String) -> Dictionary:
	var r := _call("perception_relation",{"session":_scope,"observer":observer,"target":target})
	return _checked_relation(r)
func _checked_relation(r: Dictionary) -> Dictionary:
	if typeof(r.get("ok")) != TYPE_BOOL: return failure("invalid_relationship")
	if not r.ok: return r
	if r.size() != RELATION_FIELDS.size() or not r.has_all(RELATION_FIELDS): return failure("invalid_relationship")
	for key in ["allowed","hostile","ally","suppressed_observer","suppressed_target","protection","quest_allowed"]:
		if typeof(r[key]) != TYPE_BOOL: return failure("invalid_relationship")
	if not r.provenance is String or r.provenance.is_empty(): return failure("missing_relationship_provenance")
	return r
func _eligible(observer: String, target: String) -> bool:
	var result := _eligibility(observer,target)
	return result.ok and result.eligible
func _eligibility(observer: String, target: String, relation: Dictionary = {}, read: Variant = null) -> Dictionary:
	if observer == target: return {"ok":true,"eligible":false}
	if protects(observer,target): return {"ok":true,"eligible":false}
	var a := _read_actor(observer,read)
	var b: Dictionary = read.target_actor if read != null and read.has("target_actor") else _actor(target)
	if read != null: read.observer = a; read.target_actor = b
	if not a.ok or not b.ok or a.player: return {"ok":true,"eligible":false}
	if not b.player:
		if a.layout_ticket != b.layout_ticket: return {"ok":true,"eligible":false}
		var motion: RefCounted = _core.get_ref().movement
		if motion != null and (motion.winged(observer) or motion.winged(target)): return {"ok":true,"eligible":false}
	var r := _relation(observer,target) if relation.is_empty() else relation
	if not r.ok: return r
	if not r.allowed or not r.quest_allowed or r.protection: return {"ok":true,"eligible":false}
	if _retaliation.get(observer,{}).has(target): return {"ok":true,"eligible":true,"hostile":true}
	if not r.hostile: return {"ok":true,"eligible":false}
	var summons: Dictionary = _core.get_ref().enemies.ambient.summons.living
	if summons.has(observer)!=summons.has(target): return {"ok":true,"eligible":true,"hostile":true}
	var profile: Dictionary = _profiles.get(observer,_policy)
	if profile.is_empty(): return failure("policy_unavailable")
	if b.player or (r.ally and profile.ally_exception): return {"ok":true,"eligible":true,"hostile":true}
	return {"ok":true,"eligible":infighting and profile.infighting_policy != "disabled" and (a.team != b.team or profile.infighting_policy == "all-teams") and not r.suppressed_observer and not r.suppressed_target,"hostile":true}
func _invalidate_targets(observers: Variant = null) -> Dictionary:
	for observer in _targets.keys():
		if observers != null and observer not in observers: continue
		var eligibility := _eligibility(observer,_targets[observer])
		if not eligibility.ok: return eligibility
		if not eligibility.eligible:
			_targets.erase(observer)
			for track in _tracks.get(observer,{}).values(): track.detected = false; track.destination = {}; track.remaining = 0; track.erase("prediction"); track.visual_sequence = false
	return {"ok":true}

func _can_pair(observer: String) -> bool:
	if not _core.get_ref().enemies.ambient.summons.living.is_empty(): return false
	var player: String = _core.get_ref().player_actor
	if not _paired_perception or not _bounded_candidates or _candidate_targets.size() != 1: return false
	if _candidate_targets[0] != player or _targets.get(observer,player) != player: return false
	if not _retaliation.has(observer): return true
	var targets: Dictionary = _retaliation[observer]
	return targets.is_empty() or (targets.size() == 1 and targets.has(player))

## One explicitly pure provider snapshot followed by current owner eligibility
## and geometry. No provider handoff occurs before its context is consumed.
## Broader target domains/retaliation keep the ordinary reassessment path.
func _pair_samples(observers: Array) -> Dictionary:
	if not _batch_perception or observers.is_empty(): return {"ok":true}
	# Only the actual M2 collaborator for this sensing owner can supply the
	# current NPC headers it already needs for allegiance. _call still monitors
	# the provider, detaches the request and checks session and geometry.
	var provider: Object = _provider.get_ref() if _provider != null else null
	var core: RefCounted = _core.get_ref()
	var stock: bool = (get_script().resource_path == "res://scripts/npc/sensing.gd"
		and is_instance_valid(provider) and provider.get_script() == preload("res://scripts/session/m2_encounter_facts.gd")
		and provider.prepared_sensing_queries(core) and core.sensing == self)
	var sample := _call("_sensing_pairs" if stock else "perception_pairs",{"session":_scope,"observers":observers})
	if not sample.ok: return sample
	var headers := {}
	if stock and sample.has("headers"):
		if not sample.headers is Dictionary or sample.headers.size() != observers.size() or not sample.headers.has_all(observers): return failure("invalid_perception_batch")
		headers = sample.headers
		sample.erase("headers")
	if not E.keys(sample,["ok","pairs"]) or not sample.pairs is Dictionary or sample.pairs.size() != observers.size(): return failure("invalid_perception_batch")
	for actor: String in observers:
		if not sample.pairs.get(actor) is Dictionary or typeof(sample.pairs[actor].get("ok")) != TYPE_BOOL: return failure("invalid_perception_batch")
	var batch := {"ok":true,"pairs":sample.pairs,"epoch":_read_epoch,"geometry":_geometry_generation}
	batch.read = _prepare_pair_reads(observers) if headers.is_empty() else _prepare_observers(observers,headers)
	return batch

## Fresh owner reads after the provider returns. Only qualified stock owners
## can share requester/LOC preparation; custom actor/pose overrides keep points.
## This detached bundle lives until the next handoff/geometry fence or return.
func _prepare_pair_reads(observers: Array) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if get_script().resource_path != "res://scripts/npc/sensing.gd" or not core.enemies.has_method("_prepared_residency_queries") or not core.enemies._prepared_residency_queries(core): return {}
	return _prepare_observers(observers,{})

func _prepare_observers(observers: Array, headers: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	var actors := {}; var requested := {}
	for observer: String in observers:
		# Encounter eligibility doesn't establish current DATA and live Stealth.
		var vital: Dictionary = core.actors.perception_capabilities(_scope,observer)
		var npc: Dictionary
		if headers.is_empty():
			var runtime: RefCounted = core.enemies.runtime_actor(_scope,observer)
			npc = runtime.sensory if runtime != null else core.enemies.sensory_actor(_scope,observer,true)
		else:
			npc = headers[observer]
		if not vital.ok or not vital.living or not npc.ok or not npc.activated: actors[observer] = failure("actor_unavailable"); continue
		if not npc.has("player"): npc.player = false
		actors[observer] = npc; requested[observer] = npc.layout_ticket
	var read := {"actors":actors}
	var placement: Object = core.enemies.placement
	if is_instance_valid(placement) and placement.has_method("prepared_contact_queries") and placement.prepared_contact_queries() == true:
		read.pose_requests = requested
	return read

func _observe_pair(observer: String, minute: int, reassess: bool, batch: Dictionary = {}) -> Dictionary:
	var target: String = _core.get_ref().player_actor
	# No body movement or callback may occur while shared reads are consumed.
	# A formula/provider handoff invalidates the rest, which rereads ordinary pairs.
	var shared: bool = batch.has("pairs") and batch.epoch == _read_epoch and batch.geometry == _geometry_generation
	if batch.has("pairs") and not shared: batch.clear()
	var sample: Dictionary = batch.pairs[observer] if shared else _call("perception_pair",{"session":_scope,"observer":observer,"target":target})
	if not sample.ok: return sample
	if not _can_pair(observer): return failure("perception_pair_changed")
	if not E.keys(sample,["ok","relation","context"]) or not sample.relation is Dictionary or not sample.context is Dictionary: return failure("invalid_pair_sample")
	var relation := _checked_relation(sample.relation)
	if not relation.ok: return relation
	var read: Dictionary = batch.read if shared else {}
	var eligible := _eligibility(observer,target,relation,read)
	if not eligible.ok: return eligible
	if not eligible.eligible:
		if _targets.has(observer):
			_targets.erase(observer)
			for track in _tracks.get(observer,{}).values(): track.detected = false; track.destination = {}; track.remaining = 0; track.erase("prediction"); track.visual_sequence = false
		return {"ok":true}
	var context := _checked_context(sample.context)
	if not context.ok: return context
	var geometry := _geometry(observer,target,true,read)
	if not geometry.ok: return geometry
	geometry.hostile = eligible.hostile
	if _targets.get(observer,"") != target:
		var switched := _track(observer,target)
		switched.detected = false; switched.visual_sequence = false; switched.previous_visual = {}; switched.erase("prediction")
	_targets[observer] = target
	var result := _observe(observer,target,geometry,minute,context)
	if reassess: _next_reassessment[observer] = _elapsed+int(_policy.reassessment_ns)
	return result

func relationships_changed(owner: Object, scope: String, revision: int) -> Dictionary:
	if _busy or not _current() or owner != _provider.get_ref() or scope != _scope or revision < _relationship_revision or revision < 1: return failure("unauthorized_or_stale")
	if revision == _relationship_revision: return {"ok":true,"revision":revision}
	_relationship_revision = revision
	_next_reassessment.clear()
	var invalidated := _invalidate_targets()
	if not invalidated.ok: return invalidated
	return {"ok":true,"revision":revision}

func protects(observer: String, target: String) -> bool:
	if _peace.get(observer,{}).has(target): return true
	return target == _core.get_ref().player_actor and _language.get(observer,"") in ["peace","protected"]

## Encounter relations are directional and require an NPC observer.
## Peace changes classification without making the body transparent.
func spell_relation(scope: String, caster: String, target: String) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if scope!=core.gates.session: return failure("stale_spell_relation")
	if caster==target: return {"ok":true,"relation":"self"}
	var observer := target if caster==core.player_actor else caster
	var peer := caster if observer==target else target
	if not core.enemies.sensory_actor(scope,observer,true).ok:
		# Independent flight can outlive its caster. Never invent hostility.
		return {"ok":true,"relation":"peaceful"}
	var relation := _relation(observer,peer)
	if not relation.ok: return relation
	if not relation.allowed or not relation.quest_allowed or (relation.protection and not protects(observer,peer)):
		return {"ok":true,"relation":"protected"}
	if protects(observer,peer): return {"ok":true,"relation":"peaceful"}
	if _retaliation.get(observer,{}).has(peer) or relation.hostile: return {"ok":true,"relation":"enemy"}
	return {"ok":true,"relation":"ally" if relation.ally else "peaceful"}

func _first_detection(observer: String, target: String, sight: bool) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	var policy: Dictionary = _policy.get("language",{})
	if not policy.get("enabled",false):
		_language[observer] = "excluded"
		return {"ok":true}
	var mapping: Dictionary = core.enemies.encounter_language(_scope,observer)
	if not mapping.ok: return mapping
	if not mapping.eligible:
		_language[observer] = "excluded"
		return {"ok":true}
	var inputs: Dictionary = core.actors.language_inputs(_scope,mapping.skill)
	if not inputs.ok: return inputs
	var bonus: int = core.timed_effects.utility.language_bonus(target)
	var score := Language.score(mapping.skill,inputs.skill,inputs.personality,not core.player_combat.drawn_intent(),bonus,policy)
	var lease: Dictionary = core.randomness.source(_scope,self,"npc-perception")
	if not lease.ok: return lease
	var draw: Dictionary = lease.source.bounded(200)
	if not draw.ok: return draw
	var success: bool = draw.value < score
	var amount := Language.practice(mapping.skill,success,policy)
	_language[observer] = ("peace" if policy.break_on_hostile else "protected") if success else "failed"
	if success:
		if _retaliation.has(observer): _retaliation[observer].erase(target)
		_targets.erase(observer)
		var track: Dictionary = _tracks[observer][target]
		track.detected = false; track.destination = {}; track.remaining = 0
		track.erase("prediction"); track.visual_sequence = false
		_revision += 1
	if success or amount > 0:
		var disclose: bool = sight or policy.get("disclosure","all") == "all"
		_language_pending.append({"actor":observer,"target":target,"skill":mapping.skill,"amount":amount,"cancel":success,"feedback":success and policy.feedback,"disclose":disclose})
	return {"ok":true,"pacified":success}

func language_cancellation_current(actor: String, target: String) -> bool:
	return _practice_delivering and not _language_pending.is_empty() and _language_pending[0].cancel and _language_pending[0].actor == actor and _language_pending[0].target == target and protects(actor,target)

func _settle_encounters() -> Dictionary:
	# Finish the one Stealth report first. Several observers can acquire on
	# this interval. Do not overwrite a previous CHAR request on a retry.
	if not _practice_pending.is_empty() and _practice_pending.request.source == "npc-stealth-roll-v1":
		var stealth := _deliver_practice()
		if not stealth.ok: return stealth
	var core: RefCounted = _core.get_ref()
	while not _language_pending.is_empty():
		var work: Dictionary = _language_pending[0]
		if work.cancel:
			var attack: Dictionary = core.combat.cancel_protected_target(self,_scope,work.actor,work.target)
			if not attack.ok: return failure("practice_ack_pending")
			var cast: Dictionary = core.enemy_spells.cancel_unreleased_to(self,work.actor,work.target)
			if not cast.ok: return failure("practice_ack_pending")
			work.cancel = false
		if work.amount > 0:
			if _practice_pending.is_empty():
				_practice_pending = {"request":{"session":_scope,"actor":work.target,"observer":work.actor,"skill":work.skill,"amount":work.amount,"source":"npc-language-v1"}}
			var reported := _deliver_practice()
			if not reported.ok: return reported
		_language_pending.pop_front()
		# Consume before callbacks. Neither a retry nor a second identical
		# public type may reuse this notice. Anonymous outcomes reveal no skill.
		if work.feedback and _current():
			var subject := ""
			if work.disclose:
				var public_type: Dictionary = core.enemies.interaction_subject(_scope,work.actor,false)
				if public_type.is_empty(): continue # No longer a current resident.
				subject = public_type.name
			_notice_sequence += 1
			language_pacified.emit(_scope,subject,work.skill if not subject.is_empty() else "",_notice_sequence)
	return {"ok":true}

func pacify(owner: Object, scope: String, request: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if owner != core.timed_effects.utility or scope != _scope or not owner.social_current(request) or not _actor(request.target).ok or request.target == request.caster: return failure("unauthorized_pacification")
	# Prepare cancellation before publishing relationship. Released payloads are
	# separate owners and are deliberately untouched by both cancellation calls.
	var cancelled: Dictionary = core.combat.cancel_protected_target(self,scope,request.target,request.caster)
	if not cancelled.ok: return cancelled
	var spells: Dictionary = core.enemy_spells.cancel_unreleased_to(self,request.target,request.caster)
	if not spells.ok: return spells
	if not _peace.has(request.target): _peace[request.target] = {}
	_peace[request.target][request.caster] = {"effect":request.effect,"policy":request.policy.duplicate(true)}
	if _retaliation.has(request.target): _retaliation[request.target].erase(request.caster)
	if _targets.get(request.target,"") == request.caster: _targets.erase(request.target)
	var track: Dictionary = _tracks.get(request.target,{}).get(request.caster,{})
	if not track.is_empty(): track.detected = false; track.destination = {}; track.remaining = 0; track.erase("prediction"); track.visual_sequence = false
	_next_reassessment.erase(request.target); _revision += 1
	return {"ok":true,"actual":1,"kind":"pacified"}
func break_peace(owner: Object, scope: String, victim: String, attacker: String) -> Dictionary:
	if owner != _core.get_ref().timed_effects.utility or scope != _scope: return failure("unauthorized_social_break")
	if attacker == _core.get_ref().player_actor and _language.get(victim,"") == "peace":
		_language[victim] = "broken"
		_next_reassessment.erase(victim); _revision += 1
	var record: Dictionary = _peace.get(victim,{}).get(attacker,{})
	if record.is_empty() or not record.policy.break_on_hostile: return {"ok":true}
	_peace[victim].erase(attacker)
	if _peace[victim].is_empty(): _peace.erase(victim)
	_next_reassessment.erase(victim); _revision += 1
	return {"ok":true}

func _track(observer: String, target: String) -> Dictionary:
	if not _tracks.has(observer): _tracks[observer] = {}
	if not _tracks[observer].has(target):
		_tracks[observer][target] = {"prior":false,"observation":{},"visual":{},"previous_visual":{},"visual_sequence":false,"destination":{},"remaining":0,"illusion":{},"stealth":{},"reason":"unobserved"}
	return _tracks[observer][target]
func _geometry(observer: String, target: String, observation_only := false, read: Variant = null) -> Dictionary:
	if geometry_sample != null: geometry_sample.append([observer,target,observation_only])
	var profile: Dictionary = _profiles.get(observer,_policy)
	if profile.is_empty(): return failure("policy_unavailable")
	var a: Dictionary = read.observer if read != null and read.has("observer") else _actor(observer)
	if not a.ok: return a
	# Resolve only when an eligible pair actually needs geometry. The existing
	# epoch fence discards this entire read before a later callback can reuse it.
	if read != null and read.has("pose_requests"):
		read.poses = _core.get_ref().enemies.placement.sensory_poses(_scope,read.pose_requests)
		read.erase("pose_requests")
	var o: Dictionary = read.poses[observer] if read != null and read.has("poses") and read.poses.has(observer) else _pose(observer,a.layout_ticket)
	var t: Dictionary = read.target_pose if read != null and read.get("ticket") == a.layout_ticket and read.has("target_pose") else _pose(target,a.layout_ticket)
	if not o.ok or not t.ok: return failure("pose_unavailable")
	if read != null: read.ticket = a.layout_ticket; read.target_pose = t
	var delta: Vector3 = t.eye-o.eye
	var distance: float = o.position.distance_to(t.position)
	var angle := rad_to_deg(o.forward.angle_to(delta)) if delta.length() > 0.000001 else 0.0
	var skip: Array[RID] = [o.rid,t.rid]
	var loc: Node = _core.get_ref().enemies.placement.assembly
	var sight: bool = distance < float(profile.sight_range) and angle < float(profile.full_cone_degrees)*0.5
	# Keep the short visual ray even behind the observer. It can settle
	# ordinary acoustics cheaply and supplies the optional clear-path rule.
	var visual_needed: bool = not observation_only or sight or distance <= Vector3(profile.stealth_range,0,0).x
	var visual: Dictionary
	var acoustic: Dictionary
	if loc.has_method("prepared_actor_queries") and loc.prepared_actor_queries() == true:
		var channels: Dictionary = loc.sensory_paths(a.layout_ticket,o.eye,t.eye,skip,visual_needed,not observation_only or distance < float(profile.hearing_range),observation_only and sight)
		if not channels.get("ok",false): return failure("geometry_unavailable")
		visual = channels.visual; acoustic = channels.acoustic
	else:
		visual = loc.sensory_path(a.layout_ticket,o.eye,t.eye,skip,false,visual_needed)
		# Like DFU, hearing is only relevant when current sight has not succeeded.
		# Raw diagnostic queries retain both channels; no range/timer is weakened.
		var acoustic_needed: bool = not observation_only or (not (sight and visual.get("clear",false)) and distance < float(profile.hearing_range))
		# LOC is pure here. The successful visual-channel call already validated
		# the same live space/endpoints, so an unused channel needs no second read.
		acoustic = loc.sensory_path(a.layout_ticket,o.eye,t.eye,skip,true) if acoustic_needed else {"ok":true,"clear":false}
	if not visual.ok or not acoustic.ok: return failure("geometry_unavailable")
	return {"ok":true,"distance":distance,"visible":sight and visual.clear,"acoustic":acoustic.clear and distance < float(profile.hearing_range),"clue_clear":visual.clear,"position":t.position,"ticket":a.layout_ticket,"observer_pose":o}

func candidate_score(scope: String, observer: String, target: String) -> Dictionary:
	if scope != _scope or not _eligible(observer,target): return failure("ineligible_candidate")
	var geometry := _geometry(observer,target)
	if not geometry.ok: return geometry
	var profile: Dictionary = _profiles.get(observer,_policy)
	return {"ok":true,"score":maxf(0,float(profile.score_radius)-geometry.distance)+float(profile.visible_bonus)*int(geometry.visible)+float(profile.untargeted_bonus)*int(target != _core.get_ref().player_actor and not _targets.has(target)),"raw_visible":geometry.visible,"distance":geometry.distance}

func _context(observer: String, target: String) -> Dictionary:
	var c := _call("perception_context",{"session":_scope,"observer":observer,"target":target})
	return _checked_context(c)
func _checked_context(c: Dictionary) -> Dictionary:
	if typeof(c.get("ok")) != TYPE_BOOL: return failure("invalid_capabilities")
	if not c.ok: return c
	if c.size() != CONTEXT_FIELDS.size() or not c.has_all(CONTEXT_FIELDS): return failure("invalid_capabilities")
	for key in ["active","invisibility","chameleon","shadow","counter","noise"]:
		if typeof(c[key]) != TYPE_BOOL: return failure("invalid_capabilities")
	if not E.number(c.speed_fraction,0,16) or c.alternate not in ["none","presence","area","exact"] or not c.dungeon is String or not c.provenance is String or c.provenance.is_empty(): return failure("invalid_capabilities")
	return c
func _roll(chance: int) -> Dictionary:
	if not formula_operation_current(_operation): return failure("ineligible_interval")
	var lease: Dictionary = _core.get_ref().randomness.source(_scope,self,"npc-perception")
	return Mapping.percentile(chance,lease.source) if lease.ok else failure("perception_source_unavailable")
func _illusion(track: Dictionary, context: Dictionary) -> Dictionary:
	# Categorical barriers are current even when a probabilistic result is retained.
	if context.counter: return {"ok":true,"passes":true,"kind":"counter"}
	if context.invisibility: return {"ok":true,"passes":false,"kind":"invisibility"}
	var family: String = "chameleon" if context.chameleon else ("shadow" if context.shadow else "none")
	if family == "none": return {"ok":true,"passes":true,"kind":"unconcealed"}
	var chance: int = int(_policy.chameleon_percent if family == "chameleon" else _policy.shadow_percent)
	@warning_ignore("integer_division")
	var window: int = _elapsed/int(_policy.illusion_ns)
	if track.illusion.get("window",-1) != window:
		var result := _roll(chance)
		if not result.ok: return result
		track.illusion = {"window":window,"family":family,"roll":result,"passes":result.success}
	# Family changes reuse the assigned percentile, interpreted against the current
	# family's probability. They never inherit a weaker family's passing barrier.
	return {"ok":true,"passes":int(track.illusion.roll.roll) <= chance,"kind":family}

func practice_current(request: Dictionary) -> bool:
	return _current() and not _practice_pending.is_empty() and _practice_pending.get("request") == request
func _recover_practice() -> Dictionary:
	if _practice_pending.is_empty() and _language_pending.is_empty(): return {"ok":true}
	if _practice_delivering: return failure("practice_ack_pending")
	_practice_delivering = true
	var result := _settle_encounters()
	_practice_delivering = false
	return result
func _deliver_practice() -> Dictionary:
	var request: Dictionary = _practice_pending.request.duplicate(true)
	if _provider != null and _provider.get_ref() != null and _provider.get_ref().has_method("perception_prepare_practice"):
		var prepared := _call("perception_prepare_practice",request)
		if not prepared.ok: return {"ok":false,"kind":"practice_ack_pending","provider_result":prepared}
	var core: RefCounted = _core.get_ref()
	var result: Dictionary = core.actors.perception_practice(self,request)
	if not result.ok: return {"ok":false,"kind":"practice_ack_pending","provider_result":result}
	if not practice_current(request): return failure("practice_scope_retired")
	if faults.get("practice_ack",false) or faults.get("practice_release",false): return failure("practice_ack_pending")
	var released: Dictionary = core.actors.release_perception_practice(self,request)
	if not released.ok: return {"ok":false,"kind":"practice_ack_pending","provider_result":released}
	_practice_pending.clear()
	return {"ok":true}
func _stealth(track: Dictionary, target: String, geometry: Dictionary, context: Dictionary, minute: int) -> Dictionary:
	if not _fallback_usable(track,target,geometry,context,minute): return {"ok":true,"detected":false,"kind":"no_stealth_clue"}
	var core: RefCounted = _core.get_ref()
	# DFU checks an existing window before the speed shortcut. It reuses
	# current detection, which can change after the roll (e.g. fresh sight).
	@warning_ignore("integer_division")
	var window: int = minute/int(_policy.stealth_minutes)
	if track.stealth.get("window",-1) == window: return {"ok":true,"detected":track.get("detected",false),"kind":"reused_stealth"}
	if target == core.player_actor:
		if context.speed_fraction < float(_policy.slow_threshold):
			if _policy.slow_even_minutes and minute%2 != 0: return {"ok":true,"detected":track.get("detected",false),"kind":"slow_odd_minute"}
		elif track.prior: return {"ok":true,"detected":true,"kind":"prior_fast_clue"}
	var capability: Dictionary = core.actors.perception_capabilities(_scope,target)
	if not capability.ok: return capability
	_read_epoch += 1
	var chance: Dictionary = core.formulas.invoke(Stealth.HOOK,{"distance":geometry.distance,"classic_scale":_policy.classic_scale,"skill":int(capability.stealth)},core,self,_scope,_operation)
	if not chance.ok: return chance
	var roll := _roll(chance.value)
	if not roll.ok: return roll
	track.stealth = {"meaning":"remaining hidden for this check","minute":minute,"window":window,"roll":roll.duplicate(true),"inputs":{"distance":geometry.distance,"skill":capability.stealth}}
	if target == core.player_actor and minute >= _practice_cursor:
		_practice_cursor = minute+1
		_practice_pending = {"request":{"session":_scope,"actor":target,"minute":minute,"amount":int(_policy.practice_amount),"source":"npc-stealth-roll-v1"}}
	return {"ok":true,"detected":roll.failure,"kind":"stealth_roll"}

func _fallback_usable(track: Dictionary, target: String, geometry: Dictionary, context: Dictionary, minute: int) -> bool:
	if not context.active or geometry.distance > Vector3(_policy.stealth_range,0,0).x: return false
	if _policy.get("stealth_requires_clear_path",false) and not geometry.clue_clear: return false
	if target == _core.get_ref().player_actor and _policy.slow_even_minutes and context.speed_fraction < float(_policy.slow_threshold) and minute%2 != 0: return track.get("detected",false)
	return true

func translate_frame(delta: Vector3) -> void:
	# Visual, observation and destination may alias. Replace each projection
	# instead of mutating shared samples (and moving the same point twice).
	for row: Dictionary in _tracks.values():
		for track: Dictionary in row.values():
			for key: String in ["visual","previous_visual","observation","destination","prediction"]:
				var sample: Dictionary = track.get(key,{})
				if sample.is_empty(): continue
				var relocated := sample.duplicate()
				if sample.has("position"): relocated.position += delta
				if sample.has("centre"): relocated.centre += delta
				track[key] = relocated
	_read_epoch += 1
	_revision += 1

func _observation(sense: String, precision: String, position: Vector3, minute: int, listener: Variant = null) -> Dictionary:
	if precision == "area": return _area(sense,position,minute,_policy,listener)
	var result := {"sense":sense,"precision":precision,"session":_scope,"simulation_ns":_elapsed,"game_minute":minute}
	if precision == "exact": result.position = position
	return result

func _area(sense: String, position: Vector3, minute: int, profile: Dictionary, listener: Variant = null) -> Dictionary:
	var translation: Vector3 = _core.get_ref().world.spatial.translation
	position -= translation
	if listener is Vector3: listener -= translation
	var grid: float = profile.hearing_grid
	var radius: float = profile.hearing_radius
	var centre := Vector3(roundf(position.x/grid)*grid,roundf(position.y/grid)*grid,roundf(position.z/grid)*grid)
	# Within one cell, nearest rounding can point behind the listener or
	# directly underfoot. Prefer a grid point along the sampled bearing only
	# if the same search radius still encloses the original sound.
	if listener is Vector3 and centre.distance_squared_to(listener) <= radius*radius:
		var bearing: Vector3 = position-listener
		bearing.y = 0
		if bearing.length_squared() > 1e-12 and bearing.length_squared() < grid*grid:
			var offset: Vector3 = centre-listener
			offset.y = 0
			bearing = bearing.normalized()
			if offset.normalized().dot(bearing) < cos(PI/4.0):
				var projected: Vector3 = listener+bearing*grid
				var nearby := Vector3(roundf(projected.x/grid)*grid,centre.y,roundf(projected.z/grid)*grid)
				if nearby.distance_squared_to(position) <= radius*radius and nearby.distance_squared_to(listener) <= radius*radius:
					centre = nearby
	return {"sense":sense,"precision":"area","session":_scope,"simulation_ns":_elapsed,"game_minute":minute,"centre":centre+translation,"radius":radius}

func _accept(track: Dictionary, observation: Dictionary, observer_pose: Dictionary = {}) -> void:
	track.prior = true
	# One detached sample. All internal consumers replace their references
	# independently on refresh/loss, never edit a past observation in place.
	track.observation = observation.duplicate(true)
	if observation.sense == "sight":
		var due: bool = not track.visual_sequence or track.visual.is_empty() or observation.simulation_ns-int(track.visual.simulation_ns) >= preload("res://scripts/data/sensing_policy.gd").prediction_interval(_policy)
		if due:
			if track.visual_sequence and not track.visual.is_empty() and observation.simulation_ns-track.visual.simulation_ns <= int(_policy.prediction_ns): track.previous_visual = track.visual
			else: track.previous_visual = {}
			track.visual = track.observation
			track.prediction = _predict(track,observation.observer,observer_pose)
		track.visual_sequence = true
	else:
		track.visual_sequence = false; track.erase("prediction")
	if observation.precision != "presence":
		track.destination = track.observation
		track.remaining = maxi(0,int(_policy.pursuit_ns)-(_elapsed-int(observation.simulation_ns)))
		if track.remaining == 0: track.destination = {}; track.erase("prediction"); track.visual_sequence = false
	track.reason = "accepted-"+observation.sense

func _observe(observer: String, target: String, geometry: Dictionary, minute: int, supplied_context: Dictionary = {}) -> Dictionary:
	var track := _track(observer,target)
	if not geometry.visible: track.visual_sequence = false
	var context := _context(observer,target) if supplied_context.is_empty() else supplied_context
	if not context.ok: track.reason = context.kind; return context
	if not formula_operation_current(_operation): return failure("ineligible_interval")
	var hearing: bool = geometry.acoustic and not geometry.visible and (track.prior or (_policy.noise_acquisition and context.noise))
	var alternate: bool = _policy.alternate != "none" and context.alternate == _policy.alternate
	var fallback: bool = not geometry.visible and not hearing and not alternate
	if fallback and (not relevance.stealth_active(observer) or not _fallback_usable(track,target,geometry,context,minute)):
		track.detected = false
		track.reason = "no-geometric-opportunity"
		return {"ok":true}
	var illusion := _illusion(track,context)
	if not illusion.ok: return illusion
	var accepted := {}
	if illusion.passes:
		if geometry.visible: accepted = _observation("sight","exact",geometry.position,minute)
		elif hearing: accepted = _observation("hearing","area",geometry.position,minute,geometry.get("observer_pose",{}).get("position"))
		elif alternate: accepted = _observation("alternate",_policy.alternate,geometry.position,minute)
		elif fallback:
			var stealth := _stealth(track,target,geometry,context,minute)
			if not stealth.ok: return stealth
			if stealth.detected:
				# EnemySenses.lastHadLOSTimer protects the last real sight
				# or sound. Do not move or re-date it on a Stealth success.
				if track.remaining > 0 and track.observation.get("sense") in ["sight","hearing"]:
					track.detected = true
					track.reason = "retained-contact"
					return {"ok":true}
				accepted = _observation("stealth-clue","exact",geometry.position,minute)
	track.detected = not accepted.is_empty()
	if not accepted.is_empty():
		accepted.observer = observer
		accepted.target = target
		accepted.layout_ticket = geometry.ticket # Detached with the sample in _accept.
		# Supplied context was sampled before this geometry, with no subsequent
		# provider handoff on accepted sight. Legacy context callbacks reread pose.
		_accept(track,accepted,geometry.get("observer_pose",{}) if not supplied_context.is_empty() and accepted.sense == "sight" else {})
		if target == _core.get_ref().player_actor and not _language.has(observer) and geometry.get("hostile",false):
			var encounter := _first_detection(observer,target,accepted.sense == "sight")
			if not encounter.ok or encounter.get("pacified",false): return encounter
		if accepted.sense == "sight" and target == _core.get_ref().player_actor:
			if _shared_alerts():
				_refresh_shared_alert(minute,int(_policy.alert_minutes))
			elif geometry.get("hostile",false) and not context.dungeon.is_empty():
				if not _alerts.has(context.dungeon): _alerts[context.dungeon] = {}
				_alerts[context.dungeon][observer] = {"minute":minute,"decay":int(_policy.alert_minutes)}
	else: track.reason = "concealed-or-no-clue"; track.visual_sequence = false
	return {"ok":true}

## CORE supplies a unique accounted eligible interval after TIME commits. Retrying
## this packet recovers practice only; it never resamples poses or redraws.
func advance(packet: Dictionary) -> Dictionary:
	if _busy or _practice_delivering or not _current() or not _core.get_ref().gates.simulation(): return failure("ineligible_or_stale")
	if not _core.get_ref().calendar.ordinary_interval_settled(packet): return failure("clock_interval_unsettled")
	if packet == _last_packet:
		if not _practice_pending.is_empty() or not _language_pending.is_empty():
			var recovered := _recover_practice()
			if not recovered.ok: return recovered
			if _last_result.get("kind") == "practice_ack_pending": _last_result = recovered
		return _last_result.duplicate(true)
	if not _core.get_ref().calendar_interval_current(packet): return failure("ineligible_or_stale")
	if packet.interval <= _last_interval or packet.elapsed_ns <= 0: return failure("obsolete_interval")
	# Do not accumulate reports or advance clocks past unfinished practice.
	var recovered := _recover_practice()
	if not recovered.ok: return recovered
	var core: RefCounted = _core.get_ref()
	if stage_sample != null: stage_sample.start = Time.get_ticks_usec()
	var roster: Array = core.enemies.sensory_roster(_scope)
	if stage_sample != null: stage_sample.roster = Time.get_ticks_usec()
	# Validate each real binding before clocks/memory change. A complete replacement
	# need not retain stock when no archetype uses the legacy stock mapping.
	var prepared: Dictionary = relevance.prepare(roster)
	if not prepared.ok: return prepared
	var clock: Dictionary = _core.get_ref().calendar.query()
	if not clock.ok: return failure("clock_unavailable")
	@warning_ignore("integer_division")
	var minute: int = int(clock.timestamp)/60000
	if packet.elapsed_ns > 60000000000 or _elapsed > 9000000000000000-packet.elapsed_ns: return failure("interval_capacity")
	_busy = true
	_retired_interval.clear()
	expire_alerts(_scope,minute)
	_last_packet = packet.duplicate(true)
	_last_interval = packet.interval
	_elapsed += packet.elapsed_ns
	_operation = {"session":_scope,"interval":packet.interval,"revision":_revision,"geometry":_geometry_generation}
	for observer: String in _tracks:
		var policy: Dictionary = _profiles.get(observer,_policy)
		for track: Dictionary in _tracks[observer].values():
			track.remaining = maxi(0,int(track.remaining)-int(packet.elapsed_ns))
			if track.has("prediction") and _elapsed-int(track.prediction.sample_ns) > int(policy.prediction_ns): track.erase("prediction")
			if track.remaining == 0: track.destination = {}; track.erase("prediction"); track.visual_sequence = false
	if stage_sample != null: stage_sample.memory = Time.get_ticks_usec()
	var schedule: Dictionary = relevance.advance(packet,roster,_elapsed)
	if stage_sample != null: stage_sample.relevance = Time.get_ticks_usec()
	var selected: Array = relevance.scheduled(_scope,packet) if schedule.ok else []
	var paired: Array = selected.filter(_can_pair)
	var invalidated := _invalidate_targets(selected.filter(func(observer): return observer not in paired)) if schedule.ok else schedule
	var candidates := []
	if not _bounded_candidates:
		candidates = roster.duplicate()
		if not core.player_actor.is_empty(): candidates.append(core.player_actor)
		candidates.sort()
	var result := {"ok":true,"kind":"settled","interval":packet.interval}
	if not invalidated.ok: result = invalidated
	if stage_sample != null: stage_sample.selection = Time.get_ticks_usec()
	var batch := _pair_samples(paired) if result.ok else {}
	if stage_sample != null: stage_sample.batch = Time.get_ticks_usec()
	if result.ok and not batch.get("ok",false): result = batch
	for observer in selected:
		if not result.ok: break
		var read: Variant = batch.read if batch.has("pairs") and batch.epoch == _read_epoch and batch.geometry == _geometry_generation else null
		var profile := _prepare(observer,read)
		if not profile.ok: result = profile; break
		var reassess: bool = _elapsed >= int(_next_reassessment.get(observer,0))
		if observer in paired:
			if _can_pair(observer):
				result = _observe_pair(observer,minute,reassess,batch)
				continue
			# An earlier provider handoff may have introduced another target or
			# retaliation. Revalidate before taking the ordinary broader path.
			var refreshed := _invalidate_targets([observer])
			if not refreshed.ok: result = refreshed; break
		var best := ""
		var score := -INF
		var geometry := {}
		# A bounded relationship owner can declare its complete ordinary target
		# domain. Retaliation remains authoritative even outside that domain.
		var observer_candidates: Array = candidates
		if _bounded_candidates:
			var summons: Dictionary = core.enemies.ambient.summons.living
			var current: String = _targets.get(observer,"")
			# Between reassessments the existing filter admits only this
			# target. Check membership without copying and sorting the roster.
			if not reassess and current!="":
				var ordinary: bool = current in roster if summons.has(observer) else (current in _candidate_targets or summons.has(current))
				observer_candidates = [current] if ordinary or _retaliation.get(observer,{}).has(current) else []
			else:
				if summons.has(observer): observer_candidates = roster.duplicate()
				else:
					observer_candidates = _candidate_targets.duplicate()
					if not summons.is_empty(): observer_candidates.append_array(summons.keys())
				for target: String in _retaliation.get(observer,{}):
					if target not in observer_candidates: observer_candidates.append(target)
				observer_candidates.sort()
		for target in observer_candidates:
			if not reassess and _targets.has(observer) and target != _targets[observer]: continue
			var eligibility := _eligibility(observer,target)
			if not eligibility.ok: result = eligibility; break
			if not eligibility.eligible: continue
			var g := _geometry(observer,target,true)
			if not g.ok: result = g; break
			g.hostile = eligibility.hostile
			var value: float = maxf(0,float(_policy.score_radius)-g.distance)+float(_policy.visible_bonus)*int(g.visible)+float(_policy.untargeted_bonus)*int(target != core.player_actor and not _targets.has(target))
			if value > score or (value == score and _policy.current_on_tie and target == _targets.get(observer,"")):
				best = target; score = value; geometry = g
		if not result.ok: break
		if best.is_empty(): _targets.erase(observer); continue
		if best != _targets.get(observer,""):
			var switched := _track(observer,best)
			switched.detected = false; switched.visual_sequence = false
			switched.previous_visual = {}; switched.erase("prediction")
		_targets[observer] = best
		var observed := _observe(observer,best,geometry,minute)
		if reassess: _next_reassessment[observer] = _elapsed+int(_policy.reassessment_ns)
		if not observed.ok: result = observed; break
	if stage_sample != null: stage_sample.observations = Time.get_ticks_usec()
	if result.ok: result = _recover_practice()
	if stage_sample != null: stage_sample.delivery = Time.get_ticks_usec()
	if result.ok: relevance.observed(selected)
	_last_result = result.duplicate(true)
	_operation.clear()
	_busy = false
	return result

func projection(scope: String, observer: String) -> Dictionary:
	return _projection(scope,observer,false)

## MOVE needs current pursuit/observation, not detached copies of every sensory
## memory field. Validation and prediction are identical to the full projection.
func movement_intent(scope: String, observer: String) -> Dictionary:
	return _projection(scope,observer,true)

## Only the stock melee distance rejection needs this yes/no answer. The
## prediction in _projection can replace a sight point but cannot supply a
## missing destination. Keep the same live admission as runtime_movement_read.
func pursuing_player(scope: String, observer: String) -> bool:
	if scope != _scope or _provider == null or not is_instance_valid(_provider.get_ref()): return false
	var core: RefCounted = _core.get_ref()
	var target: String = _targets.get(observer,"")
	if target.is_empty() or target != core.player_actor or _tracks.get(observer,{}).get(target,{}).get("destination",{}).is_empty(): return false
	var vital: Dictionary = core.actors.movement_capabilities(scope,observer)
	return vital.ok and vital.living

## Use the caster's own condition and current accepted sight. Pursuit
## memory and a readied spell cannot supply visible threat cues.
func defensive_context(scope: String, observer: String, target: String, near_metres: float) -> Dictionary:
	if scope != _scope or not _current(): return {}
	var c: RefCounted = _core.get_ref()
	var context := {"fire":c.timed_effects.suffering_element(observer,"fire")}
	var seen: Dictionary = _tracks.get(observer,{}).get(target,{}).get("observation",{})
	if seen.get("sense") != "sight" or seen.get("simulation_ns",-1) != _elapsed: return context
	var own := _pose(observer,seen.layout_ticket)
	if not own.ok: return context
	var near: bool = own.position.distance_to(seen.position) <= near_metres
	context.near = near
	context.approach = not near
	context.spell = c.casting.casting(target)
	context.physical = near or (target == c.player_actor and c.player_combat.drawn_intent())
	return context

## AV-only current target cursor. Registration is removed on defeat/retirement;
## this grants no destination, observation, provider call or attack permission.
func presentation_target(scope: String, observer: String) -> String:
	if scope != _scope or not _profiles.has(observer) or _provider == null or not is_instance_valid(_provider.get_ref()): return ""
	return _targets.get(observer,"")

## Only this synchronous sensing composition permits grouped spell reads.
func prepared_spell_queries() -> bool:
	var provider: Object = _provider.get_ref() if _provider != null else null
	var c: RefCounted = _core.get_ref()
	return (get_script().resource_path == "res://scripts/npc/sensing.gd"
		and is_instance_valid(provider) and provider.get_script() == preload("res://scripts/session/m2_encounter_facts.gd")
		and provider.prepared_sensing_queries(c) and c.sensing == self
		and c.world.get_script() != null and c.world.get_script().resource_path == "res://scripts/world/local_session.gd"
		and c.items.get_script() != null and c.items.get_script().resource_path == "res://scripts/item/construction_owner.gd")

## Tactical authorization from a fresh accepted visual sample, never pursuit alone.
## Release may query the retained identity; changing AI target does not retarget it.
func spell_observation(scope: String, observer: String, target: String) -> Dictionary:
	if scope != _scope or not _current(): return failure("stale_spell_observation")
	var eligible := _eligibility(observer,target)
	if not eligible.ok: return eligible
	if not eligible.eligible: return {"ok":true,"eligible":false}
	var track: Dictionary = _tracks.get(observer,{}).get(target,{})
	var visual: Dictionary = track.get("visual",{})
	var observation: Dictionary = track.get("observation",{})
	# Prediction samples are deliberately throttled. Current accepted sight is
	# the authorization; its older velocity samples must not suppress firing.
	if not track.get("visual_sequence",false) or observation.get("sense") != "sight" or observation.get("simulation_ns",-1) != _elapsed: return {"ok":true,"eligible":false}
	var geometry := _geometry(observer,target,true)
	if not geometry.ok: return geometry
	if not geometry.visible: return {"ok":true,"eligible":false}
	var velocity := Vector3.ZERO
	var previous: Dictionary = track.get("previous_visual",{})
	var policy: Dictionary = _profiles.get(observer,_policy)
	var ns: int = int(visual.simulation_ns)-int(previous.get("simulation_ns",visual.simulation_ns))
	if ns > 0 and ns <= int(policy.prediction_ns) and _elapsed-int(visual.simulation_ns) <= int(policy.prediction_ns):
		var proposed: Vector3 = (visual.position-previous.position)/(float(ns)/1e9)
		if proposed.length() <= float(policy.prediction_speed): velocity = proposed
	return {"ok":true,"eligible":true,"position":visual.position,"velocity":velocity,"sample_ns":visual.simulation_ns}

## Friendly bodies can be visible without being hostile target candidates. This
## read never creates a track or rolls to reveal a concealed friendly actor.
func visible_ally(scope: String, observer: String, actor: String) -> Dictionary:
	if scope != _scope or not _current(): return failure("stale_ally_observation")
	var relation := _relation(observer,actor)
	if not relation.ok: return relation
	if not relation.ally: return {"ok":true,"visible":false,"ally":false}
	var context := _context(observer,actor)
	if not context.ok: return context
	if not context.active: return {"ok":true,"visible":false,"ally":true}
	if not context.counter:
		if context.invisibility: return {"ok":true,"visible":false,"ally":true}
		if context.chameleon or context.shadow:
			var track: Dictionary = _tracks.get(observer,{}).get(actor,{})
			if not track.get("visual_sequence",false) or track.get("observation",{}).get("sense") != "sight" or track.get("observation",{}).get("simulation_ns",-1) != _elapsed: return {"ok":true,"visible":false,"ally":true}
	var geometry := _geometry(observer,actor,true)
	return geometry if not geometry.ok else {"ok":true,"visible":geometry.visible,"ally":true}

## One callback-free owner read for a tactical update. The normal intent API
## still revalidates after every later callback; this bundle is never retained.
func movement_read(scope: String, observer: String) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	return _movement_facts(scope,observer,core.enemies.movement_actor(scope,observer,true))
## Explicit borrowed setup; the existing public bundle retains detached values.
## Derived sensing keeps its existing two-argument movement_read dispatch.
func runtime_movement_read(scope: String, observer: String) -> Dictionary:
	if get_script().resource_path != "res://scripts/npc/sensing.gd": return movement_read(scope,observer)
	var core: RefCounted = _core.get_ref()
	var runtime: RefCounted = core.enemies.runtime_actor(scope,observer) if core.enemies.has_method("runtime_actor") else null
	var actor: Dictionary = runtime.movement if runtime != null else core.enemies.movement_actor(scope,observer,true)
	return _movement_facts(scope,observer,actor)
func _movement_facts(scope: String, observer: String, actor: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	var vital: Dictionary = core.actors.movement_capabilities(scope,observer) if actor.ok else {"ok":false}
	var intent := _projection(scope,observer,true,false) if actor.ok and actor.activated and vital.ok and vital.living else failure("actor_unavailable")
	return {"actor":actor,"vital":vital,"intent":intent}

func _projection(scope: String, observer: String, movement_only: bool, validate_actor := true) -> Dictionary:
	if _provider == null or not is_instance_valid(_provider.get_ref()): return failure("perception_provider_unavailable")
	if scope != _scope or (validate_actor and not _actor(observer).ok): return failure("stale")
	var target: String = _targets.get(observer,"")
	var track: Dictionary = _tracks.get(observer,{}).get(target,{})
	var destination: Dictionary = track.get("destination",{}).duplicate(true)
	var profile: Dictionary = _profiles.get(observer,_policy)
	var prediction: Dictionary = track.get("prediction",{})
	if enhanced and destination.get("sense") == "sight" and not prediction.is_empty() and _elapsed-int(prediction.sample_ns) <= int(profile.prediction_ns):
		destination = {"sense":"prediction","precision":"derived","position":prediction.position,"sample_ns":prediction.sample_ns,"age_ns":_elapsed-int(prediction.sample_ns),"session":_scope,"method":prediction.method}
	var view: Dictionary = {"remaining":track.get("remaining",0),"observation":track.get("observation",{}).duplicate(true)} if movement_only else track.duplicate(true)
	return {"ok":true,"session":scope,"observer":observer,"target":target,"track":view,"destination":destination,"attack_authorized":false,"native_restore_available":false}

## One current prediction, prepared only from accepted visual samples. Reads
## never refresh it or query hidden target poses. Actual sight stays continuous.
func _predict(track: Dictionary, observer: String, observer_pose: Dictionary = {}) -> Dictionary:
	var result := {"position":track.visual.position,"sample_ns":track.visual.simulation_ns,"method":"sample"}
	if not enhanced or track.previous_visual.is_empty(): return result
	var ns: int = int(track.visual.simulation_ns)-int(track.previous_visual.simulation_ns)
	if ns <= 0: return result
	var velocity: Vector3 = (track.visual.position-track.previous_visual.position)/(float(ns)/1e9)
	if velocity.length() > float(_policy.prediction_speed): return result
	var pose := _pose(observer,track.visual.layout_ticket) if observer_pose.is_empty() else observer_pose
	if not pose.ok: return result
	var intercept := intercept_seconds(track.visual.position-pose.position,velocity,float(_policy.prediction_pursuer_speed))
	if intercept > 0 and intercept <= float(_policy.prediction_ns)/1e9 and (velocity*intercept).length() <= float(_policy.prediction_distance):
		result.position += velocity*intercept; result.method = "intercept"
	return result

static func intercept_seconds(relative: Vector3, velocity: Vector3, speed: float) -> float:
	var a := velocity.length_squared()-speed*speed
	var b := 2.0*relative.dot(velocity)
	var c := relative.length_squared()
	if c < 0.000001: return 0.0
	if absf(a) < 0.000001: return -c/b if b < -0.000001 else -1.0
	var discriminant := b*b-4.0*a*c
	if discriminant < 0.0: return -1.0
	var roots := [(-b-sqrt(discriminant))/(2.0*a),(-b+sqrt(discriminant))/(2.0*a)]
	var result := INF
	for root in roots:
		if root > 0.0: result = minf(result,root)
	return result if is_finite(result) else -1.0
func history(scope: String, observer: String, target: String) -> Dictionary:
	return {"ok":true,"track":_tracks.get(observer,{}).get(target,{}).duplicate(true)} if scope == _scope else failure("stale")
## A rest query never acquires a target, ages pursuit or rolls detection.
func _rest_sight(enemy: String, actor: String, track: Dictionary) -> Dictionary:
	var observation: Dictionary = track.get("observation",{})
	if _targets.get(enemy) != actor or not track.get("visual_sequence",false) or observation.get("sense") != "sight" or observation.get("simulation_ns",-1) != _elapsed:
		return {"ok":true,"visible":false}
	var context := _context(enemy,actor)
	if not context.ok: return context
	if not context.active or (context.invisibility and not context.counter):
		return {"ok":true,"visible":false}
	# MOVE or a door can change after the accepted observation. Recheck
	# the current cone and obstruction without refreshing the observation.
	return _geometry(enemy,actor,true)

## Independent civilian calm check. No rest bands, stealth rolls or pursuit history.
func civilian_threat(scope: String, actor: String, metres: float) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if scope!=c.gates.session or actor!=c.player_actor: return failure("civilian_scope")
	if c.enemies.sensory_roster(scope).is_empty(): return {"ok":true,"blocked":false}
	return _local_threat(scope,actor,{"near_metres":metres,"aware_metres":0},false)

func rest_threat(scope: String, actor: String, safety: Dictionary) -> Dictionary:
	return _local_threat(scope,actor,safety,true,safety.get("rule") == "target-sight")
## Exhaustion uses its own declared criteria, independent of rest vetoes.
func exhaustion_threat(scope: String, actor: String, safety: Dictionary) -> Dictionary:
	return _local_threat(scope,actor,safety,bool(safety.pursuit))
func _local_threat(scope: String, actor: String, safety: Dictionary, include_pursuit: bool, target_sight := false, contributors: Variant = null) -> Dictionary:
	if scope != _scope or not _current(): return failure("rest_facts_unavailable")
	var core: RefCounted = _core.get_ref()
	var blocked := false
	for enemy: String in core.enemies.sensory_roster(scope):
		var npc: Dictionary = core.enemies.sensory_actor(scope,enemy,true)
		var vital: Dictionary = core.actors.perception_capabilities(scope,enemy)
		if not npc.ok or not vital.ok: return failure("rest_actor_unavailable")
		if not npc.activated or not vital.living: continue
		var relation := _relation(enemy,actor)
		if not relation.ok: return relation
		if target_sight and relation.ally: continue
		var retaliation: bool = _retaliation.get(enemy,{}).has(actor)
		if not relation.allowed or not relation.quest_allowed or relation.protection or (not relation.hostile and not retaliation) or (relation.ally and not retaliation): continue
		var player_pose := _pose(actor,npc.layout_ticket)
		var enemy_pose := _pose(enemy,npc.layout_ticket)
		if not player_pose.ok or not enemy_pose.ok: return failure("rest_pose_unavailable")
		var delta: Vector3 = enemy_pose.position-player_pose.position
		var track: Dictionary = _tracks.get(enemy,{}).get(actor,{})
		var contributes := false
		if target_sight:
			# Compare at MOVE precision, including fractional mod radii.
			if delta.length_squared() <= Vector3(float(safety.near_metres),0,0).length_squared():
				if not safety.require_spawn_band:
					contributes = true
				else:
					var band: Dictionary = relevance.rest_proximity(scope,enemy,delta)
					if not band.ok: return band
					contributes = band.near
			if not contributes and safety.sight_blocks:
				var sight := _rest_sight(enemy,actor,track)
				if not sight.ok: return sight
				contributes = sight.visible
		else:
			# Exhaustion and explicit legacy rest overrides keep their own policy.
			var distance := delta.length()
			var pursuing: bool = track.get("remaining",0) > 0
			var aware: bool = not track.get("observation",{}).is_empty() and track.get("prior",false)
			contributes = distance <= safety.near_metres or (include_pursuit and pursuing) or (aware and distance <= safety.aware_metres)
		if contributes:
			blocked = true
			if contributors != null: contributors.append(enemy)
	return {"ok":true,"blocked":blocked,"revision":_revision,"relationship_revision":_relationship_revision,"simulation_ns":_elapsed}

func _shared_alerts() -> bool:
	return preload("res://scripts/data/rest_policy.gd").shared_alerts(_core.get_ref().rest.policy)

func _refresh_shared_alert(minute: int, decay: int) -> void:
	# Mixed profiles in one game minute use the longest duration independent
	# of observer order. Repeated sight in that minute needs no new record.
	if _alerts.get("minute",-1) == minute and _alerts.decay >= decay: return
	_alerts.minute = minute
	_alerts.decay = decay

## Only an actual denial raises the alert here. Polling cannot reveal
## the player to any NPC or refresh the timer.
func rest_denied(owner: Object, scope: String) -> void:
	var c: RefCounted = _core.get_ref()
	if owner != c.rest or scope != _scope or not _current(): return
	var site: Dictionary = c.world.nonmagical_context(scope)
	if not site.ok: return
	var contributors := []
	var safety: Dictionary = owner.policy.safety
	var result := _local_threat(scope,c.player_actor,safety,true,safety.get("rule") == "target-sight",contributors)
	if not result.ok or contributors.is_empty(): return
	@warning_ignore("integer_division")
	var minute: int = int(c.calendar.query().timestamp)/60000
	var shared := _shared_alerts()
	var longest := 0
	var updates := {}
	for actor: String in contributors:
		if not _profiles.has(actor) and not _prepare(actor).ok: return
		var decay := int(_profiles[actor].alert_minutes)
		if shared: longest = maxi(longest,decay)
		else: updates[actor] = {"minute":minute,"decay":decay}
	if shared:
		_refresh_shared_alert(minute,longest)
	else:
		if not _alerts.has(site.visit): _alerts[site.visit] = {}
		_alerts[site.visit].merge(updates,true)

func alert_deadline(scope: String, dungeon: String) -> int:
	if scope != _scope or _alerts.is_empty(): return -1
	if _shared_alerts(): return int(_alerts.minute)+int(_alerts.decay)
	var last := -1
	for contribution: Dictionary in _alerts.get(dungeon,{}).values():
		last = maxi(last,int(contribution.minute)+int(contribution.decay))
	return last

func expire_alerts(scope: String, minute: int) -> void:
	if scope != _scope or _alert_minute == minute: return
	_alert_minute = minute
	if _alerts.is_empty(): return
	if _shared_alerts():
		if minute > int(_alerts.minute)+int(_alerts.decay): _alerts.clear()
		return
	for dungeon in _alerts.keys():
		var entries: Dictionary = _alerts[dungeon]
		for actor in entries.keys():
			if minute-int(entries[actor].minute) > int(entries[actor].decay): entries.erase(actor)
		if entries.is_empty(): _alerts.erase(dungeon)

func alert(scope: String, dungeon: String) -> Dictionary:
	if scope != _scope: return failure("stale")
	var clock: Dictionary = _core.get_ref().calendar.query()
	# Shared alert is a player fact. It has no list of contributing actors.
	if not clock.ok: return failure("clock_or_policy_unavailable")
	@warning_ignore("integer_division")
	var minute: int = int(clock.timestamp)/60000
	if _shared_alerts():
		return {"ok":true,"dungeon":dungeon,"active":minute <= alert_deadline(scope,dungeon),"contributors":[],"rest_authorized":false}
	var contributors: Array = []
	for actor in _alerts.get(dungeon,{}):
		var contribution: Dictionary = _alerts[dungeon][actor]
		if minute-int(contribution.minute) <= int(contribution.decay): contributors.append(actor)
	contributors.sort()
	return {"ok":true,"dungeon":dungeon,"active":not contributors.is_empty(),"contributors":contributors,"rest_authorized":false}

## Project the historical contact through the victim's resolved area policy.
## This read grants neither detection nor a live query of the attacker.
func impact_area(owner: Object, scope: String, victim: String, origin: Vector3, ticket: Dictionary = {}) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if scope != _scope or owner not in [core.physical,core.health_effects] or not preload("res://scripts/data/layout_geometry_frame.gd").bounded(origin): return {}
	var actor := _actor(victim)
	if not actor.ok or actor.player or (owner == core.physical and actor.layout_ticket != ticket): return {}
	# This read can run inside a provider callback. Never change the active
	# observer's policy or install a profile on behalf of a rejected outcome.
	var definitions: RefCounted = core.actors.definitions
	if definitions == null: return {}
	var profile: Dictionary = _policies.get(actor.sensing,{}) if _content == definitions.content_ticket() else {}
	if profile.is_empty():
		var read: Dictionary = definitions.query(Policy.DOMAIN,"policies",actor.sensing)
		if not read.ok: return {}
		profile = read.record.value
	return _area("settled-impact",origin,int(core.calendar.query().timestamp/60000),profile)

## Only a bound attributed settled outcome can establish local retaliation.
func hostile_outcome(owner: Object, id: String) -> Dictionary:
	if _busy or not _current() or owner != _provider.get_ref() or not E.IDs.valid_id(id): return failure("unauthorized_or_stale")
	if _outcomes.has(id): return _outcomes[id].duplicate(true)
	if _outcomes.size() >= 4096: return failure("outcome_retention_capacity")
	_busy = true
	var result := _hostile_outcome(id)
	_busy = false
	return result

func _hostile_outcome(id: String) -> Dictionary:
	var outcome := _call("perception_outcome",{"session":_scope,"id":id})
	if not E.keys(outcome,["ok","session","id","settled","victim","attacker","clue","provenance"]) or outcome.get("session") != _scope or outcome.get("id") != id or outcome.get("settled") != true or not outcome.get("victim") is String or not outcome.get("attacker") is String or not _actor(outcome.victim).ok or not _actor(outcome.attacker).ok or outcome.victim == outcome.attacker or not outcome.clue is Dictionary: return failure("invalid_settled_outcome")
	if _actor(outcome.victim).player or not outcome.provenance is String or outcome.provenance.is_empty(): return failure("invalid_settled_outcome")
	var prepared := _prepare(outcome.victim)
	if not prepared.ok or _policy.retaliation == "disabled": return failure("retaliation_disabled")
	var r := _relation(outcome.victim,outcome.attacker)
	if not r.ok or not r.allowed or not r.quest_allowed or r.protection: return failure("relationship_blocks_retaliation")
	var clue: Dictionary = outcome.clue
	if not clue.is_empty():
		var fields := ["session","precision","simulation_ns","game_minute","sense"]
		if clue.get("precision") == "exact": fields.append("position")
		elif clue.get("precision") == "area": fields.append_array(["centre","radius"])
		if not E.keys(clue,fields): return failure("invalid_clue")
		if clue.get("session") != _scope or clue.get("precision") not in ["presence","area","exact"] or not clue.get("simulation_ns") is int or clue.simulation_ns < 0 or clue.simulation_ns > _elapsed or not clue.get("game_minute") is int or clue.get("sense") != "settled-impact": return failure("invalid_clue")
		if clue.game_minute < 0 or clue.game_minute > int(_core.get_ref().calendar.query().timestamp/60000): return failure("invalid_clue")
		if clue.precision == "exact" and (not clue.get("position") is Vector3 or not preload("res://scripts/data/layout_geometry_frame.gd").bounded(clue.position)): return failure("invalid_clue")
		if clue.precision == "area" and (not clue.get("centre") is Vector3 or not preload("res://scripts/data/layout_geometry_frame.gd").bounded(clue.centre) or not E.number(clue.get("radius"),0.01,64)): return failure("invalid_clue")
	if not _retaliation.has(outcome.victim): _retaliation[outcome.victim] = {}
	_retaliation[outcome.victim][outcome.attacker] = true
	relevance.wake(outcome.victim)
	_targets[outcome.victim] = outcome.attacker
	if not clue.is_empty():
		clue = clue.duplicate(true)
		clue.observer = outcome.victim
		clue.target = outcome.attacker
		clue.layout_ticket = _actor(outcome.victim).layout_ticket
		var track := _track(outcome.victim,outcome.attacker)
		# Incoming contact cannot downgrade fresh sight of the same attacker.
		if not (clue.precision == "area" and track.visual_sequence and track.observation.get("sense") == "sight" and track.observation.simulation_ns == _elapsed):
			_accept(track,clue)
	_outcomes[id] = {"ok":true,"kind":"local_retaliation","session":_scope,"outcome":id,"provenance":outcome.provenance,"victim":outcome.victim,"attacker":outcome.attacker,"clue":clue.duplicate(true)}
	return _outcomes[id].duplicate(true)

func remove_contributor(owner: Object, scope: String, dungeon: String, actor: String) -> Dictionary:
	if not _current() or scope != _scope or owner != _provider.get_ref(): return failure("unauthorized_or_stale")
	# Explicit controlled removal seam. No death/loot/quest outcome is manufactured.
	if _shared_alerts(): return failure("shared_alert_has_no_contributors")
	if _alerts.has(dungeon):
		_alerts[dungeon].erase(actor)
		if _alerts[dungeon].is_empty(): _alerts.erase(dungeon)
	return {"ok":true,"death_reported":false}

func geometry_changed(_ticket: Dictionary) -> void:
	relevance.geometry_changed()
	_geometry_generation += 1
	_last_packet.clear()
	_last_result.clear()
	# Construction's preceding geometry notification retires unavailable actor IDs.
	# Historical dungeon contributions deliberately survive residency, not session end.
	for observer in _tracks.keys():
		if not _actor(observer).ok:
			_tracks.erase(observer)
			_targets.erase(observer)
			_profiles.erase(observer)
			_next_reassessment.erase(observer)
		else:
			for track in _tracks[observer].values(): track.detected = false; track.destination = {}; track.remaining = 0; track.erase("prediction"); track.visual_sequence = false

func actor_unavailable(owner: Object, scope: String, actor: String, reason: String) -> bool:
	if scope != _scope or owner != _core.get_ref().enemies or _core.get_ref().enemies.sensory_actor(scope,actor).ok: return false
	# DFU EnemyDeath checks the victim's target at death, before the target
	# is forgotten. Loss of sight, banishment and unloading do not clear it.
	var shared := _shared_alerts()
	if shared and reason == "defeated" and _targets.get(actor) == _core.get_ref().player_actor:
		_alerts.clear()
	relevance.remove(actor)
	_geometry_generation += 1
	if not _last_packet.is_empty() and _last_packet == _core.get_ref()._calendar_current and _core.get_ref().calendar.ordinary_interval_settled(_last_packet): _retired_interval = _last_packet.duplicate(true)
	_last_packet.clear()
	_last_result.clear()
	_tracks.erase(actor)
	_targets.erase(actor)
	_profiles.erase(actor)
	_next_reassessment.erase(actor)
	for observer in _targets.keys():
		if _targets[observer] == actor: _targets.erase(observer)
	for tracks in _tracks.values():
		if tracks.has(actor): tracks[actor].detected = false; tracks[actor].destination = {}; tracks[actor].remaining = 0; tracks[actor].erase("prediction"); tracks[actor].visual_sequence = false
	# Explicit construction cancellation confirms removal. Geometry residency
	# retirement deliberately retains original dungeon contributions until expiry.
	if reason != "retired":
		if not shared:
			for dungeon in _alerts.keys():
				_alerts[dungeon].erase(actor)
				if _alerts[dungeon].is_empty(): _alerts.erase(dungeon)
		_retaliation.erase(actor)
		_language.erase(actor)
		_peace.erase(actor) # Target's actual actor lifetime ended; caster absence does not end another target's peace.
		for observers in _retaliation.values(): observers.erase(actor)
	return true
func interval_retired(packet: Dictionary) -> bool:
	return not packet.is_empty() and packet == _retired_interval and _last_packet.is_empty() and packet == _core.get_ref()._calendar_current and _core.get_ref().calendar.ordinary_interval_settled(packet)
func depart_visit(owner: RefCounted, scope: String) -> void:
	if owner != _core.get_ref().enemies or scope != _scope or not owner._actors.is_empty(): return
	# Shared alert and language memory belong only to the departed roster.
	_alerts.clear()
	_retaliation.clear()
	_language.clear()
	_peace.clear()
	_targets.clear()
	_tracks.clear()
	_next_reassessment.clear()
func retire_scope(scope: String) -> void:
	if scope != _scope: return
	_read_epoch += 1; _paired_perception = false; _batch_perception = false
	_alert_minute = -1
	relevance.retire()
	_candidate_targets.clear(); _bounded_candidates = false
	_scope = ""; _provider = null; _content = -1; _elapsed = 0; _last_interval = -1
	_relationship_revision = 0
	_practice_cursor = 0
	_next_reassessment.clear()
	_language_pending.clear()
	_notice_sequence = 0
	for dictionary in [_policy,_policies,_profiles,_tracks,_targets,_retaliation,_peace,_language,_outcomes,_alerts,_practice_pending,_operation,_last_packet,_last_result]: dictionary.clear()
	_retired_interval.clear()

func native_capture() -> Dictionary:
	if _busy or _practice_delivering or not _practice_pending.is_empty() or not _language_pending.is_empty() or not _operation.is_empty(): return failure("unsettled_native_sensing")
	var payload := preload("res://scripts/save/native_vectors.gd").portable({"schema":"sensing-native-idle-v2","tracks":_tracks,"targets":_targets,"retaliation":_retaliation,"outcomes":_outcomes,"alerts":_alerts,"practice_cursor":_practice_cursor,"reassessment":_next_reassessment,"elapsed":_elapsed,"revision":_revision,"relationship_revision":_relationship_revision},_scope,_core.get_ref().actors.definitions.content_ticket())
	if not _tracks.is_empty() or not _targets.is_empty() or not _retaliation.is_empty() or not _outcomes.is_empty() or not _alerts.is_empty() or _practice_cursor > 0 or not _next_reassessment.is_empty():
		payload.schema = "sensing-native-live-v2"
		payload["policies"] = _policies.duplicate(true)
		payload["profiles"] = _profiles.duplicate(true)
	var scheduled: Dictionary = relevance.native_capture()
	if not scheduled.is_empty():
		payload.schema = str(payload.schema).replace("-v2","-v3")
		payload["relevance"] = scheduled
	if not _peace.is_empty():
		payload["previous_schema"] = payload.schema; payload.schema = "sensing-native-peace-v1"
		payload["peace"] = _peace.duplicate(true)
	if not _language.is_empty(): payload["language"] = _language.duplicate()
	var checked := native_validate(payload)
	return {"ok":true,"payload":payload} if checked.ok else checked

func native_revision() -> int:
	return hash([_scope,_busy,_practice_delivering,_operation,_tracks,_targets,_retaliation,_peace,_language,_outcomes,_alerts,_practice_cursor,_practice_pending,_elapsed,_revision,_relationship_revision,_next_reassessment,relevance.native_capture()])

func native_validate(payload: Dictionary) -> Dictionary:
	if payload.has("language"):
		if not payload.language is Dictionary or payload.language.is_empty() or payload.language.size()>4096: return failure("invalid_native_language")
		for actor: Variant in payload.language:
			if not E.IDs.valid_id(actor) or payload.language[actor] not in ["excluded","failed","peace","protected","broken"]: return failure("invalid_native_language_memory")
		var base := payload.duplicate()
		base.erase("language")
		return native_validate(base)
	if payload.get("schema") == "sensing-native-peace-v1":
		if payload.get("previous_schema") not in ["sensing-native-idle-v2","sensing-native-live-v2","sensing-native-idle-v3","sensing-native-live-v3"] or not payload.get("peace") is Dictionary or payload.peace.is_empty() or payload.peace.size() > 4096: return failure("invalid_native_peace")
		for npc: Variant in payload.peace:
			if not E.IDs.valid_id(npc) or not payload.peace[npc] is Dictionary or payload.peace[npc].is_empty() or payload.peace[npc].size() > 4096: return failure("invalid_native_peace")
			for caster: Variant in payload.peace[npc]:
				var r: Variant = payload.peace[npc][caster]
				if not E.IDs.valid_id(caster) or caster == npc or not E.keys(r,["effect","policy"]) or not E.IDs.valid_id(r.effect): return failure("invalid_native_peace")
				var read: Dictionary = _core.get_ref().actors.definitions.query("magic.health","profiles",r.effect)
				if not read.ok or read.record.value.value.get("action") not in ["charm","pacify"] or read.record.value.value.get("social") != r.policy: return failure("incompatible_native_peace_policy")
		var previous: Dictionary = payload.duplicate(true)
		previous.schema = previous.previous_schema; previous.erase("previous_schema"); previous.erase("peace")
		return native_validate(previous)
	if payload.get("schema") in ["sensing-native-idle-v3","sensing-native-live-v3"]:
		if not payload.get("relevance") is Dictionary: return failure("invalid_native_relevance")
		var previous: Dictionary = payload.duplicate(true)
		previous.erase("relevance"); previous.schema = str(previous.schema).replace("-v3","-v2")
		var checked := native_validate(previous)
		return preload("res://scripts/npc/relevance.gd").validate(payload.relevance,_core.get_ref().actors.definitions,int(payload.elapsed)) if checked.ok else checked
	if payload.get("schema") == "sensing-native-live-v2": return preload("res://scripts/npc/sensing_native.gd").validate(payload,_core.get_ref().actors.definitions)
	if not preload("res://scripts/save/native_records.gd").shape(payload,"sensing-native-idle-v2",["tracks","targets","retaliation","outcomes","alerts","reassessment"],["elapsed","revision","relationship_revision","practice_cursor"]): return failure("invalid_native_sensing")
	if payload.practice_cursor != 0: return failure("invalid_native_sensing_cursor")
	# This M2 profile proves absence instead of silently clearing active stealth,
	# observation, relationship or alert work. Their extensions need owner schemas.
	for field in ["tracks","targets","retaliation","outcomes","alerts","reassessment"]:
		if not payload[field].is_empty(): return failure("required_native_active_sensing_provider")
	return {"ok":true}

func native_hydrate(owner: Object, packet: Dictionary, payload: Dictionary, layouts: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if owner != core.physical.persistence or not core.reconstruction.participant_current(owner,packet) or packet.phase != "hydrate": return failure("unauthorized_native_sensing_hydration")
	var checked := native_validate(payload)
	if not checked.ok: return checked
	_scope = packet.ticket.scope; _content = packet.content; _provider = weakref(core.provider)
	_elapsed = int(payload.elapsed); _revision = int(payload.revision); _relationship_revision = int(payload.relationship_revision)
	var state: Dictionary = preload("res://scripts/save/native_vectors.gd").runtime(payload,packet.ticket.scope,packet.content,layouts)
	_tracks = state.tracks; _targets = state.targets; _retaliation = state.retaliation; _outcomes = state.outcomes
	_language = state.get("language",{}).duplicate()
	_peace = state.get("peace",{}).duplicate(true)
	_alerts = state.alerts; _practice_cursor = int(state.practice_cursor); _next_reassessment = state.reassessment
	_policies = state.get("policies",{}); _profiles = state.get("profiles",{})
	relevance.hydrate(packet.ticket.scope,state.get("relevance",{}))
	_last_interval = -1; _last_packet.clear(); _last_result.clear(); _operation.clear(); _practice_pending.clear()
	_retired_interval.clear()
	# Application infighting/enhanced preferences remain current, never SAVE data.
	return {"ok":true}

func release_combat_outcome(owner: Object, id: String) -> void:
	if owner == _core.get_ref().physical: _outcomes.erase(id)
func release_magic_outcome(owner: Object, id: String) -> void:
	if owner == _core.get_ref().health_effects: _outcomes.erase(id)
