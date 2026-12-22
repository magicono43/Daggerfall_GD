extends RefCounted
## CHAR owns applied source values. One prepared replacement until MAGIC releases it.
const D = preload("res://scripts/magic/definitions.gd")
var _owner: WeakRef
var _pending := {}
var _permanent := {} # Exact explicit CHAR operation until its numeric consumer finishes.
func _init(owner: RefCounted) -> void: _owner = weakref(owner)
func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"magic_modifier_recovery","reason":reason}
static func valid(v: Variant) -> bool:
	if not D.keys(v,["schema","revision","contributions"]) or v.schema != "magic-modifiers-v1" or not D.N.integer(v.revision,1,9007199254740990) or not v.contributions is Array or v.contributions.size() > 512: return false
	var ids := {}
	for row in v.contributions:
		if not D.keys(row,["id","kind","target","value"]) or not D.IDs.valid_id(row.id) or ids.has(row.id): return false
		if row.kind == "skill":
			if row.target != "dragonish" or row.value != 15: return false
		elif row.kind not in ["attribute","cap"] or row.target not in preload("res://scripts/data/timed_effect_rules.gd").ATTRIBUTES or not D.N.integer(row.value,-1000000000 if row.kind == "attribute" else 0,1000000000): return false
		ids[row.id] = true
	return true
static func include(record: Dictionary, sources: Dictionary) -> Dictionary:
	var result := sources.duplicate(true)
	result.erase("magic-timed")
	if record.has("magic_modifiers"):
		var projection: Dictionary = record.magic_modifiers
		var rows := {}
		for row: Dictionary in projection.contributions: rows[row.id] = row.duplicate(true)
		if not rows.is_empty(): result["magic-timed"] = {"revision":projection.revision,"contributions":rows}
	return result
func validate_native_domain(record: Dictionary, envelope: Array) -> bool:
	# This native profile admits no other required sources. Validate every future
	# numeric winner against CHAR's current domains before replacing a session.
	var a: RefCounted = _owner.get_ref()
	var policy: Dictionary = a.definitions.query("actor.baseline","policy","player")
	return policy.ok and _validate_domain(record,envelope,policy.record.value.attributes)

func _validate_domain(record: Dictionary, envelope: Array, baseline: Dictionary) -> bool:
	var a: RefCounted = _owner.get_ref()
	var values := {}; var caps := {}
	for id: String in record.attributes:
		values[id] = int(record.attributes[id]); caps[id] = int(baseline[id].cap)
	for row: Dictionary in envelope:
		if row.get("kind") not in ["attribute","cap"] or not values.has(row.get("target")) or not D.N.integer(row.get("value"),-128*a.MAXIMUM if row.kind == "attribute" else 0,128*a.MAXIMUM): return false
		if row.kind == "attribute": values[row.target] += int(row.value)
		else: caps[row.target] += int(row.value)
	var attributes := {}
	for id: String in values:
		if values[id] < -a.MAXIMUM or values[id] > a.MAXIMUM or caps[id] < 0 or caps[id] > a.MAXIMUM: return false
		attributes[id] = {"raw":values[id],"cap":caps[id]}
	return a.timed_attribute_domains(attributes)
## Only these providers have pure policy reads and local attribute views.
## A package or loose winner still comes from the current DATA publication.
func prepared_attribute_queries() -> bool:
	var a: RefCounted = _owner.get_ref()
	return (get_script().resource_path == "res://scripts/char/magic_modifiers.gd"
		and a.get_script() != null and a.get_script().resource_path == "res://scripts/char/actor_state.gd"
		and a.definitions != null and a.definitions.get_script() == preload("res://scripts/data/definition_registry.gd"))

## MAGIC established that neither the current nor proposed timed sources
## contribute attributes or caps. Check permanent and actual derived bounds
## directly, including non-MAGIC modifiers and the coupled fatigue limit.
func validate_unchanged_attributes(scope: String, actor: String) -> bool:
	var a: RefCounted = _owner.get_ref()
	if not a._current_actor(scope,actor): return false
	var state: Dictionary = a._actors[actor]
	var required: Array = preload("res://scripts/data/timed_effect_rules.gd").ATTRIBUTES
	return (state.record.attributes.has_all(required) and state.derived.attributes.has_all(required)
		and validate_source_envelopes(state.record,[],[]) and a.timed_attribute_domains(state.derived.attributes))

## Opposite signs may end/repair independently. A currently masked total cannot
## authorize an unsafe future source configuration or unavailable NPC depletion.
func validate_source_envelopes(record: Dictionary, timed: Array, sources: Array) -> bool:
	var positive: Array = timed.duplicate(); var negative := []
	for row: Dictionary in sources:
		if int(row.value) < 0: negative.append(row)
		else: positive.append(row)
	var a: RefCounted = _owner.get_ref()
	var policy := {}
	if prepared_attribute_queries():
		# Invocation-local only. Both empty envelopes describe the same base.
		policy = a.definitions.query("actor.baseline","policy","player")
		if not policy.ok or not _validate_domain(record,negative,policy.record.value.attributes): return false
		if not (positive.is_empty() and negative.is_empty()) and not _validate_domain(record,positive,policy.record.value.attributes): return false
	elif not validate_native_domain(record,negative) or not validate_native_domain(record,positive):
		return false
	if record.has("enemy") and int(record.current.fatigue) > 0:
		if policy.is_empty(): policy = a.definitions.query("actor.baseline","policy","player")
		if not policy.ok: return false
		var values := {"strength":int(record.attributes.strength),"endurance":int(record.attributes.endurance)}
		for row: Dictionary in negative:
			if values.has(row.target): values[row.target] += int(row.value)
		if clampi(values.strength,0,int(policy.record.value.attributes.strength.cap))+clampi(values.endurance,0,int(policy.record.value.attributes.endurance.cap)) == 0: return false
	return true
func prepare(caller: Object, request: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref(); var c: RefCounted = a._core.get_ref()
	if caller != c.timed_effects or not caller.modifier_request_current(request) or not valid(request.get("projection")) or request.get("session") != c.snapshot().session: return fail("Exact current MAGIC source replacement required.")
	if not _pending.is_empty(): return _pending.prepared.duplicate(true) if _pending.request == request else fail("A previous modifier replacement still needs its consumer.")
	var actor: String = request.actor
	if not a._current_actor(request.session,actor) or a._motion_custody.has(actor) or a._vital_busy: return fail("Settle the actual actor's physical/vital boundary first.")
	var begun: Dictionary = a._begin(request.session,{},actor)
	if not begun.ok: return begun
	var old: Dictionary = a._actors[actor]
	var record: Dictionary = old.record.duplicate(true)
	if request.has("permanent"):
		if not permanent_request_current(request.permanent) or request.permanent.actor != actor or int(request.permanent.revision) != int(old.record.revision): return a._end(fail("Current validated CHAR permanent mutation required."))
		record.attributes[request.permanent.attribute] = int(request.permanent.value)
	if request.projection.contributions.is_empty(): record.erase("magic_modifiers")
	else: record.magic_modifiers = request.projection.duplicate(true)
	var career: Dictionary
	var npc := record.has("enemy")
	if npc:
		var read: Dictionary = a.definitions.query("npc.archetypes","catalog",record.career)
		if not read.ok: return a._end(read)
		career = {"ok":true,"record":read.record,"hp":int(read.record.value.health.get("hp_per_level",0)),"multiplier":{"numerator":0,"denominator":1}}
	else: career = a._career(record.career,record.choices)
	if not career.get("ok",true): return a._end(career)
	var sources: Dictionary = old.derived.sources.duplicate(true); sources.erase("magic-timed")
	var derived: Dictionary = a._derive(record,sources,career)
	if not derived.ok: return a._end(derived)
	if not caller.modifier_request_current(request) or not a._actors.has(actor) or a._actors[actor].record.revision != old.record.revision: return a._end(fail("Actor/source retired during modifier preparation."))
	if npc: derived.limits.magicka = old.derived.limits.magicka # NPC setup owns its level-based pool, not the player Intelligence formula.
	if npc and int(old.record.current.fatigue) > 0 and int(derived.limits.fatigue) == 0: return a._end(fail("Required NPC source-change exhaustion adapter is unavailable."))
	record.required_sources = a._source_receipts(derived.sources) if not npc or not derived.sources.is_empty() else []
	for pool: String in record.current: record.current[pool] = mini(int(record.current[pool]),int(derived.limits[pool]))
	if record.breath.reserve != null: record.breath.reserve = mini(int(record.breath.reserve),int(derived.limits.breath))
	var transitions: Dictionary = a._record_transitions(record,old.record.current,{"kind":"magic-source-reconciliation"})
	if not transitions.ok: return a._end(transitions)
	record.revision += 1
	var token := {"actor":actor,"revision":old.record.revision,"source_revision":request.projection.revision}
	_pending = {"request":request.duplicate(true),"prepared":{"ok":true,"token":token},"record":record,"derived":derived,"definition":old.definition,"published":false,"events":a._transition_events(record,old.record.get("vitals",{}).get("next_transition",0))}
	return a._end(_pending.prepared.duplicate(true))
func commit(caller: Object, token: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref(); var c: RefCounted = a._core.get_ref()
	if caller != c.timed_effects or _pending.is_empty() or _pending.prepared.token != token or not caller.modifier_request_current(_pending.request): return fail("Current prepared MAGIC/CHAR replacement required.")
	if _pending.published: return c.resource_consequences.settle_modifiers(caller,_pending.request)
	if not a._actors.has(token.actor) or a._actors[token.actor].record.revision != token.revision: return fail("Actor changed before source publication.")
	a._forget_runtime_actor(token.actor)
	a._actors[token.actor] = {"record":_pending.record,"derived":_pending.derived,"definition":_pending.definition}
	if a._enemy_candidates.has(token.actor): a._enemy_candidates[token.actor].entry = a._actors[token.actor]
	_pending.published = true
	a._sync_vital_hold(token.actor)
	var events: Array = _pending.events.duplicate(true)
	a._vital_busy = true
	for event: Dictionary in events: a.vital_transition.emit(event.duplicate(true))
	a._vital_busy = false
	return c.resource_consequences.settle_modifiers(caller,_pending.request)
func release(caller: Object, token: Dictionary) -> Dictionary:
	if caller != _owner.get_ref()._core.get_ref().timed_effects or _pending.is_empty() or _pending.prepared.token != token or not _pending.published: return fail("Published source replacement required before release.")
	var cleanup: Variant = _owner.get_ref()._core.get_ref().resource_consequences.release_modifiers(caller,_pending.request)
	if cleanup is Dictionary and not cleanup.get("ok",false): return cleanup
	var a: RefCounted = _owner.get_ref()
	var record: Dictionary = a._actors.get(token.actor,{}).get("record",{})
	for event: Dictionary in _pending.events:
		# Synchronous presentation has consumed this nonpending notification.
		# No current gameplay fact or outstanding legal/death consumer needs it.
		if event.pool != "magicka" or event.pending: continue
		var transitions: Dictionary = record.get("vitals",{}).get("transitions",{})
		var current: Dictionary = transitions.get(event.transition,{})
		if current.get("context",{}).get("kind") == "magic-source-reconciliation" and not current.get("pending",true): transitions.erase(event.transition)
	_pending.clear(); return {"ok":true}
func retire_recipient(caller: Object, scope: String, actor: String) -> void:
	var a: RefCounted = _owner.get_ref(); var c: RefCounted = a._core.get_ref()
	if caller != c.timed_effects or scope != c.snapshot().session: return
	var vital: Dictionary = a.vital_projection(scope,actor)
	if vital.ok and not vital.zero_health: return
	_retire_actor(scope,actor)
func _retire_actor(scope: String, actor: String) -> void:
	if _pending.get("request",{}).get("session") == scope and _pending.request.actor == actor: _pending.clear()
func retire(_scope: String) -> void: _pending.clear(); _permanent.clear()
func permanent_request_current(request: Dictionary) -> bool: return not _permanent.is_empty() and _permanent.request == request
func npc_would_exhaust(scope: String, actor: String, rows: Array, without_positive := false) -> bool:
	var a: RefCounted = _owner.get_ref()
	if not a._current_actor(scope,actor) or not a._actors[actor].record.has("enemy") or int(a._actors[actor].record.current.fatigue) == 0: return false
	var values := {}; var caps := {}
	for attribute: String in ["strength","endurance"]:
		values[attribute] = int(a._actors[actor].derived.attributes[attribute].raw)
		caps[attribute] = int(a._actors[actor].derived.attributes[attribute].cap)
	for row: Dictionary in a._actors[actor].record.get("magic_modifiers",{}).get("contributions",[]):
		if values.has(row.target):
			if row.kind == "attribute": values[row.target] -= int(row.value)
			else: caps[row.target] -= int(row.value)
	for row: Dictionary in rows:
		if without_positive and int(row.value) > 0: continue
		if values.has(row.target):
			if row.kind == "attribute": values[row.target] += int(row.value)
			else: caps[row.target] += int(row.value)
	return clampi(values.strength,0,caps.strength)+clampi(values.endurance,0,caps.endurance) == 0
func permanent_intake(owner: Object, request: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref(); var c: RefCounted = a._core.get_ref()
	if owner != c.provider or not owner.has_method("permanent_attribute_request_current") or not owner.permanent_attribute_request_current(request) or not D.keys(request,["session","actor","operation","attribute","value","revision"]) or request.session != c.snapshot().session or request.attribute not in preload("res://scripts/data/timed_effect_rules.gd").ATTRIBUTES or not D.N.integer(request.value,0,a.MAXIMUM) or not D.IDs.valid_id(request.operation): return fail("Exact current authorized permanent-attribute request required.")
	if request.actor != c.player_actor: return fail("Permanent NPC attribute changes require an unavailable encounter-assignment adapter; current state is unchanged.")
	if _permanent.is_empty():
		if not a._current_actor(request.session,request.actor) or a._actors[request.actor].record.revision != request.revision or a._motion_custody.has(request.actor) or a._vital_busy: return fail("Current settled CHAR revision required.")
		var candidate: Dictionary = a._actors[request.actor].record.attributes.duplicate()
		candidate[request.attribute] = int(request.value)
		if not a._permanent(candidate,a._policy.value.attributes): return fail("Permanent attribute violates its published bounds.")
		_permanent = {"request":request.duplicate(true)}
	elif _permanent.request != request: return fail("Previous permanent mutation awaits recovery.")
	var applied: Dictionary = c.timed_effects.attribute_damage.permanent_change(self,request)
	if not applied.ok: return applied
	var released: Dictionary = c.timed_effects.attribute_damage.release(self,request.operation)
	if not released.ok: return released
	_permanent.clear()
	return applied.merged({"value":int(request.value),"revision":a._actors[request.actor].record.revision})
