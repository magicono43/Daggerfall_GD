extends RefCounted
## CHAR owns applied source values. One prepared replacement until MAGIC releases it.
const D = preload("res://scripts/magic/definitions.gd")
var _owner: WeakRef
var _pending := {}
func _init(owner: RefCounted) -> void: _owner = weakref(owner)
func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"magic_modifier_recovery","reason":reason}
static func valid(v: Variant) -> bool:
	if not D.keys(v,["schema","revision","contributions"]) or v.schema != "magic-modifiers-v1" or not D.N.integer(v.revision,1,9007199254740990) or not v.contributions is Array or v.contributions.size() > 256: return false
	var ids := {}
	for row in v.contributions:
		if not D.keys(row,["id","kind","target","value"]) or not D.IDs.valid_id(row.id) or ids.has(row.id) or row.kind not in ["attribute","cap"] or row.target not in preload("res://scripts/data/timed_effect_rules.gd").ATTRIBUTES or not D.N.integer(row.value,0,1000000000): return false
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
	if not policy.ok: return false
	var values := {}; var caps := {}
	for id: String in record.attributes:
		values[id] = int(record.attributes[id]); caps[id] = int(policy.record.value.attributes[id].cap)
	for row: Dictionary in envelope:
		if row.get("kind") not in ["attribute","cap"] or not values.has(row.get("target")) or not D.N.integer(row.get("value"),0,128*a.MAXIMUM): return false
		if row.kind == "attribute": values[row.target] += int(row.value)
		else: caps[row.target] += int(row.value)
	var attributes := {}
	for id: String in values:
		if values[id] < 0 or values[id] > a.MAXIMUM or caps[id] < 0 or caps[id] > a.MAXIMUM: return false
		attributes[id] = {"raw":values[id],"cap":caps[id]}
	return a.timed_attribute_domains(attributes)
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
	if request.projection.contributions.is_empty(): record.erase("magic_modifiers")
	else: record.magic_modifiers = request.projection.duplicate(true)
	var career: Dictionary
	var npc := record.has("enemy")
	if npc:
		var read: Dictionary = a.definitions.query("npc.archetypes","catalog",record.career)
		if not read.ok: return a._end(read)
		career = {"ok":true,"record":read.record,"hp":int(read.record.value.health.get("hp_per_level",0)),"multiplier":{"numerator":0,"denominator":1}}
	else: career = a._career(record.career)
	if not career.get("ok",true): return a._end(career)
	var sources: Dictionary = old.derived.sources.duplicate(true); sources.erase("magic-timed")
	var derived: Dictionary = a._derive(record,sources,career)
	if not derived.ok: return a._end(derived)
	if not caller.modifier_request_current(request) or not a._actors.has(actor) or a._actors[actor].record.revision != old.record.revision: return a._end(fail("Actor/source retired during modifier preparation."))
	if npc: derived.limits.magicka = old.derived.limits.magicka # NPC setup owns its level-based pool, not the player Intelligence formula.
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
	if _pending.published: return {"ok":true}
	if not a._actors.has(token.actor) or a._actors[token.actor].record.revision != token.revision: return fail("Actor changed before source publication.")
	a._actors[token.actor] = {"record":_pending.record,"derived":_pending.derived,"definition":_pending.definition}
	if a._enemy_candidates.has(token.actor): a._enemy_candidates[token.actor].entry = a._actors[token.actor]
	_pending.published = true
	a._sync_vital_hold(token.actor)
	var events: Array = _pending.events.duplicate(true)
	a._vital_busy = true
	for event: Dictionary in events: a.vital_transition.emit(event.duplicate(true))
	a._vital_busy = false
	return {"ok":true}
func release(caller: Object, token: Dictionary) -> Dictionary:
	if caller != _owner.get_ref()._core.get_ref().timed_effects or _pending.is_empty() or _pending.prepared.token != token or not _pending.published: return fail("Published source replacement required before release.")
	_pending.clear(); return {"ok":true}
func retire_recipient(caller: Object, scope: String, actor: String) -> void:
	var a: RefCounted = _owner.get_ref(); var c: RefCounted = a._core.get_ref()
	if caller != c.timed_effects or scope != c.snapshot().session: return
	var vital: Dictionary = a.vital_projection(scope,actor)
	if vital.ok and not vital.zero_health: return
	_retire_actor(scope,actor)
func _retire_actor(scope: String, actor: String) -> void:
	if _pending.get("request",{}).get("session") == scope and _pending.request.actor == actor: _pending.clear()
func retire(_scope: String) -> void: _pending.clear()
