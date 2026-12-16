extends RefCounted
## MAGIC-027: current prepared door powers and one unresolved stock interaction.
## Item facts stay in ITEM; soul claims and their unfinished lethal work are separate.
const D = preload("res://scripts/magic/definitions.gd")
const Rules = preload("res://scripts/data/object_spell_rules.gd")
const Math = preload("res://scripts/rule/effect_health_math.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
var _core: WeakRef
var _scope := ""
var _serial := 0
var _prepared := {}
var _results := {} # Only until the actual health-delivery consumer releases.
var _choice := {}
var _door_request := {}
var _practice := {} # Synchronous request, cleared before returning to a caller.
var _refund := {}
var _hold := 0
var _rolling := false
var _banishing := {}
var souls: RefCounted
var persistence: RefCounted
var faults := {}
signal changed()
signal door_result(session: String, action: String, result: Dictionary, cast: String)

func _init(core: RefCounted) -> void:
	_core = weakref(core)
	souls = preload("res://scripts/magic/soul_trap.gd").new(self)
	persistence = preload("res://scripts/magic/object_native.gd").new(self)
func core() -> RefCounted: return _core.get_ref()
func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"object_spell_recovery","reason":reason}
func service_binding() -> Dictionary:
	return {"role":"magic-objects","owner":"MAGIC","lifetime":"session","ready":true,"required":true,"provider":self,"vital_intake":"magic-objects","random_purposes":["magic"]}
func bind(scope: String) -> void: _scope = scope
func retire(scope: String) -> void:
	if scope != _scope: return
	persistence.retire()
	_close(); _prepared.clear(); _results.clear(); _door_request.clear(); _practice.clear(); _refund.clear(); _banishing.clear(); _serial = 0; _scope = ""; souls.retire(); faults.clear()
func capture_ready() -> bool:
	return _results.is_empty() and _choice.is_empty() and _banishing.is_empty() and _door_request.is_empty() and souls.capture_ready()
func model(id: String) -> Dictionary:
	var read: Dictionary = core().magic.definitions.query(Rules.DOMAIN,"profiles",id)
	return {"ok":true,"value":read.record.value.value.merged({"family":"object"},true)} if read.ok and read.record.value.kind == "effect" else fail("Required executable object model unavailable: "+id)
func validate_component(entry: Dictionary, level: int) -> Dictionary:
	var read := model(entry.effect)
	if not read.ok: return read
	if not entry.settings.has("duration"): return {"ok":true}
	var duration: Dictionary = entry.settings.duration
	var units: int = int(duration.base)+int(duration.plus)*(level/int(duration.per_level))
	var o: Dictionary = read.value.options
	if units < 0 or units > int(o.maximum_units) or units*int(o.unit_ms) > 9007199254740991-int(core().calendar.query().get("timestamp",0)): return fail("Object lifetime exceeds its declared safe calendar domain.")
	return {"ok":true,"units":units,"duration_ms":units*int(o.unit_ms)}
func creation_context(actor: String, profile: Dictionary) -> Dictionary:
	var identity: Dictionary = core().actors.appearance_projection(_scope,actor)
	if not identity.ok: return identity
	var body: String = profile.options.bodies.get(identity.race,{}).get(identity.gender,"")
	var choices := []
	for id: String in profile.options.choices:
		var row: Dictionary = core().magic.definitions.query(Rules.DOMAIN,"profiles",id)
		if not row.ok: return row
		if row.record.value.value.profiles.has(body): choices.append({"id":id,"label":row.record.value.value.label})
	return {"ok":true,"body":body,"choices":choices}
func random_current(scope: String) -> bool: return _rolling and scope == _scope and scope == core().snapshot().session
func vital_operation_current(request: Dictionary) -> bool: return (not _refund.is_empty() and request == _refund) or core().items.utility.vital_current(request)
func roll(percent: int) -> Dictionary:
	_rolling = true
	var source: Dictionary = core().randomness.source(_scope,self,"magic")
	var result: Dictionary = source.source.bounded(100) if source.ok else source
	_rolling = false
	return {"ok":true,"success":int(result.value)+1 <= percent,"roll":int(result.value)+1} if result.ok else result
func _fault(id: String) -> bool:
	if faults.get(id,false): faults.erase(id); return true
	return false
func apply(payload: Dictionary, entry: Dictionary, target: String, operation: String, component: int) -> Dictionary:
	var c := core()
	if payload.get("session") != _scope or not c.health_effects.utility_operation_current(operation,target): return fail("Exact admitted object delivery required.")
	if _results.has(operation): return _results[operation].duplicate(true)
	var read := model(entry.effect)
	if not read.ok: return read
	var p: Dictionary = read.value
	var result: Dictionary
	match p.action:
		"open","lock":
			if _serial >= 9007199254740990: return fail("Prepared power identity exhausted; existing preparation retained.")
			var entitlement: Dictionary = c.casting.deferred_award(payload,component)
			if not entitlement.ok: return entitlement
			_serial += 1
			var r := {"id":"prepared-"+str(_serial),"effect":entry.effect,"signature":Hash.digest(p),"level":int(payload.power.level),"charges":int(p.options.charges),"caster":payload.caster,"spell":payload.selection.spell,"spell_signature":payload.selection.fingerprint}
			r["training"] = {} if entitlement.awards.is_empty() else {"cast":payload.cast,"component":component,"skills":payload.power.skills.duplicate(true),"terms":payload.effect_rules}
			var old: Dictionary = _prepared.get(p.action,{})
			if p.options.recast == "strongest" and not old.is_empty() and int(old.level) > int(r.level): r = old
			_prepared[p.action] = r
			result = {"ok":true,"kind":"prepared","actual":1}
		"identify","create-item":
			if not _choice.is_empty(): return fail("Another object interaction is unfinished.")
			var duration := validate_component(entry,int(payload.power.level))
			if not duration.ok: return duration
			if p.action == "create-item" and int(duration.units) == 0: result = {"ok":true,"kind":"no-effect","actual":0}
			else:
				_choice = {"token":{"session":_scope,"actor":target,"operation":operation,"sequence":0},"kind":p.action,"effect":entry.effect,"model":p.duplicate(true),"entry":entry.duplicate(true),"level":int(payload.power.level),"payload":payload.duplicate(true),"duration_ms":int(duration.get("duration_ms",0)),"batch":{}}
				if p.action == "identify": _choice["component"] = component
				_hold = c.gates.acquire("object-spell-choice",_scope,["simulation","input","save"])
				result = {"ok":true,"kind":"choice","actual":0}
		"soul-trap": result = souls.admit(payload,entry,target,operation,component)
		"banish": result = _banish(payload,entry,operation)
		_: return fail("Unsupported object operation.")
	if result.ok: _results[operation] = result.duplicate(true); changed.emit()
	return result
func release(owner: Object, operation: String) -> Dictionary:
	if owner != core().health_effects or not owner.object_release_current(operation): return fail("Exact current MAGIC utility result consumer required.")
	_results.erase(operation)
	return {"ok":true}
func choice_current(token: Dictionary, kind: String) -> bool:
	return not _choice.is_empty() and _choice.token == token and _choice.kind == kind and _scope == core().snapshot().session
func choice_projection() -> Dictionary:
	if _choice.is_empty(): return {"ok":true,"active":false}
	var result := {"ok":true,"active":true,"kind":_choice.kind,"token":_choice.token.duplicate(true),"choices":[],"pending":not _choice.get("batch",{}).is_empty()}
	if result.pending: result["selection"] = _choice.batch.get("selection",[]).duplicate() if _choice.batch.get("selection") is Array else [_choice.batch.get("selection","")]
	if _choice.kind == "door":
		for action: String in _prepared: result.choices.append({"id":action,"label":action.capitalize()})
		return result
	if _choice.kind == "identify":
		var items: Dictionary = core().items.utility.identifiable(self,_choice.token,_choice.model.options)
		if not items.ok: result["notice"] = items.get("reason","Current inventory unavailable; cancel or recover access."); return result
		if not _choice.has("offered"): _choice.offered = items.choices.duplicate(true)
		result.choices = _choice.offered.duplicate(true)
		result["batch_limit"] = int(_choice.model.options.batch_limit)
		var quote: Dictionary = deferred_quote(_choice.payload)
		if not quote.ok: result["notice"] = quote.get("reason","The original quote is unavailable; cancel or recover content."); return result
		result["cost"] = int(quote.cost)
		var vital: Dictionary = core().actors.vital_projection(_scope,_choice.token.actor)
		result["available"] = int(vital.current.magicka) if vital.ok else 0
	else:
		var available := creation_context(_choice.token.actor,_choice.model)
		if available.ok: result.choices = available.choices
		else: result["notice"] = available.get("reason","Current creation context unavailable; cancel or recover access.")
	return result
func deferred_quote(payload: Dictionary) -> Dictionary:
	var quote: Dictionary = core().casting.quote_power(payload.selection.settings,payload.power.skills)
	if not quote.ok: return quote
	return {"ok":true,"cost":int(quote.get("deferred_cost",0))}
func choose(token: Dictionary, selected: Array) -> Dictionary:
	if _choice.is_empty() or _choice.token != token or _scope != core().snapshot().session: return fail("Exact current object choice required.")
	if _choice.kind == "door":
		if selected.size() != 1 or selected[0] not in _prepared: return fail("Choose one currently prepared operation.")
		var target: Dictionary = _choice.target.duplicate(true)
		var action: String = selected[0]
		var result := _operate_door(target,action)
		_close()
		return result
	if _choice.kind == "identify":
		var result: Dictionary = core().items.utility.identify(self,token,selected,_choice)
		if not result.ok: return result
		if _choice.has("component") and result.cost > 0:
			var award: Dictionary = core().casting.deferred_award(_choice.payload,_choice.component)
			if not award.ok: return award
			var earned := _train(_choice.payload.cast,award)
			if not earned.ok: return earned
			_choice.erase("component")
			if _fault("identify_after_practice"): return fail("The paid batch awaits acknowledgement.")
		_choice.token.sequence += 1; _choice.batch = {}; _choice.erase("offered"); changed.emit()
		return result
	if _choice.kind != "create-item" or selected.size() != 1 or not selected[0] is String or selected[0] not in _choice.model.options.choices: return fail("Choose one offered creation identity.")
	var id: String = selected[0]
	if not _choice.batch.is_empty() and _choice.batch.get("selection") != id: return fail("Recover the selected creation first.")
	if _choice.batch.is_empty(): _choice.batch = {"selection":id}
	var row: Dictionary = core().magic.definitions.query(Rules.DOMAIN,"profiles",id)
	if not row.ok: return row
	var result: Dictionary = core().items.utility.create(self,token,row.record.value.value,int(_choice.duration_ms),_choice.batch)
	if result.ok: _close()
	return result
func cancel(token: Dictionary) -> Dictionary:
	if _choice.is_empty() or _choice.token != token: return fail("Exact current object choice required.")
	var batch: Dictionary = _choice.get("batch",{})
	if not batch.is_empty() and (_choice.kind != "create-item" or batch.has("result")): return fail("An assigned batch must finish before cancellation.")
	_close(); return {"ok":true,"kind":"canceled"}
func _close() -> void:
	_choice.clear()
	var hold := _hold; _hold = 0
	if hold != 0: core().gates.release(hold,"object-spell-choice")
	changed.emit()
func prepared_projection() -> Dictionary: return _prepared.duplicate(true)
func cancel_prepared(scope: String, action: String, id: String) -> Dictionary:
	if scope != _scope or scope != core().snapshot().session or not core().gates.gameplay_input() or not _choice.is_empty() or _prepared.get(action,{}).get("id") != id: return fail("Exact current prepared power required.")
	_prepared.erase(action); changed.emit(); return {"ok":true}
func cancel_preparations(scope: String) -> Dictionary:
	if scope != _scope or not core().gates.gameplay_input() or not _choice.is_empty(): return fail("Current gameplay input required to cancel prepared powers.")
	var count := _prepared.size(); _prepared.clear(); changed.emit()
	return {"ok":true,"kind":"canceled","reason":"Prepared door powers canceled.","count":count}
func door(owner: Object, target: Dictionary, mode: String) -> Dictionary:
	var c := core()
	if owner != c.interactions or not owner.mechanism_request_current(target,mode): return fail("Exact MOVE door activation required.")
	if "open" not in target.get("capabilities",[]) or "lock" not in target.get("capabilities",[]) or mode not in ["grab","talk"] or _prepared.is_empty(): return {"ok":true,"kind":"not-applicable"}
	if not _choice.is_empty(): return fail("Another utility operation requires completion.")
	var loc: Node = c.placement.assembly.mechanism_owner()
	var state: Dictionary = loc.projection(target.key)
	if not state.ok or not state.ordinary or state.moving: return {"ok":true,"kind":"not-applicable"}
	if _prepared.size() == 1: return _operate_door(target,_prepared.keys()[0])
	if _serial >= 9007199254740990: return fail("Door choice identity exhausted; preparations remain available.")
	# A new dialog gets a new scoped cursor even after cancellation on an unchanged
	# door. Target revisions alone can repeat, including across distinct doors.
	_serial += 1
	_choice = {"kind":"door","token":{"session":_scope,"actor":c.player_actor,"operation":"door-"+str(_serial),"sequence":0},"target":target.duplicate(true),"batch":{}}
	_hold = c.gates.acquire("object-spell-choice",_scope,["simulation","input","save"])
	changed.emit()
	return {"ok":true,"kind":"choice","reason":"Choose Open or Lock."}
func _operate_door(target: Dictionary, action: String) -> Dictionary:
	var c := core()
	var r: Dictionary = _prepared.get(action,{})
	if r.is_empty(): return fail("The selected preparation is no longer current.")
	# Activation can arrive between batched MOVE updates. A practice write
	# must never invalidate a performed interval's reserved actor revision.
	if not r.training.is_empty():
		var settled: Dictionary = c.provider.magic_actor_boundary({"session":_scope,"actor":r.caster})
		if not settled.ok: return settled
	if not is_same(r,_prepared.get(action)) or action not in target.get("capabilities",[]) or not c.interactions._current(target) or not c.interactions._access(target).ok: return fail("The original door or its access changed. Preparation remains available.")
	var read := model(r.effect)
	if not read.ok or Hash.digest(read.value) != r.signature: return fail("Prepared object policy changed; no substitution is permitted.")
	var level: int = int(r.level)
	if read.value.options.power == "current":
		var live: Dictionary = c.actors.magic_context(_scope,r.caster,[])
		if not live.ok: return live
		level = int(live.level)
	var loc: Node = c.placement.assembly.mechanism_owner()
	if loc.magic_admission(target,action,true) == "eligible" and not r.training.is_empty():
		var spell: Dictionary = c.magic.definition(r.spell)
		if not spell.ok or spell.fingerprint != r.spell_signature or spell.spell.target != "self": return fail("Prepared source changed.")
		var q: Dictionary = c.casting.quote_power(spell.spell,r.training.skills)
		if not q.ok: return q
		var award: Dictionary = c.casting.deferred_award({"caster":r.caster,"selection":{"settings":spell.spell},"power":r.training,"payment":{"debit":q.get("release_cost",q.cost)}},r.training.component)
		if not award.ok: return award
		var earned := _train(r.training.cast,award)
		if not earned.ok: return earned
		r.training = {}
	_door_request = {"session":_scope,"target":target.duplicate(true),"action":action,"power":level,"source":r.id}
	var result: Dictionary = c.placement.assembly.mechanism_owner().magic_operation(self,_door_request)
	_door_request.clear()
	if result.ok: result["prepared_action"] = action
	if result.ok and result.get("attempted",false):
		r.charges -= 1
		if r.charges == 0: _prepared.erase(action)
		changed.emit()
	return result
func practice_current(request: Dictionary) -> bool:
	return not _practice.is_empty() and _practice == request

func _train(cast: String, award: Dictionary) -> Dictionary:
	if award.awards.is_empty(): return {"ok":true}
	var c := core()
	_practice = {"session":_scope,"actor":c.player_actor,"cast":cast,"awards":award.awards}
	var result: Dictionary = c.actors.magic_practice(self,_practice)
	_practice = {}
	if result.ok and award.shared:
		# Shared-school modes allow either prepared component to be used first.
		for r: Dictionary in _prepared.values():
			if r.training.get("cast") == cast and award.awards.has(model(r.effect).value.school): r.training = {}
	return result

## The health receiver holds this work only for an unfinished exact delivery.
## Assign the roll and LOC outcome once, before any retriable consumer.
func direct(owner: Object, payload: Dictionary, action: String, target: Dictionary, work: Dictionary) -> Dictionary:
	var c := core()
	if owner != c.health_effects or not owner.direct_current(payload,action,target,work) or payload.session != _scope or payload.caster != c.player_actor: return fail("Current player door delivery required.")
	if work.is_empty():
		if c.snapshot().status != "alive": return {"ok":true}
		var admission: String = c.interactions.spell_admission(target,action)
		work.merge({"phase":"roll" if admission == "eligible" else "refund","result":{"kind":admission}})
	if work.phase == "roll":
		var chance: Dictionary = payload.selection.settings.effects[0].settings.chance
		var decision := roll(Math.chance(chance,int(payload.power.level)))
		if not decision.ok: return decision
		work.result = {"kind":"chance-failed"}
		if decision.success:
			_door_request = {"session":_scope,"target":target.duplicate(true),"action":action,"power":int(payload.power.level),"source":payload.cast,"direct":true}
			work.result = c.placement.assembly.mechanism_owner().magic_operation(self,_door_request)
			_door_request = {}
		work.phase = "practice"
		if _fault("door_after_operation"): return fail("Assigned door result awaits acknowledgement.")
	if work.phase in ["practice","refund"]:
		var settled: Dictionary = c.provider.magic_actor_boundary({"session":_scope,"actor":payload.caster})
		if not settled.ok: return settled
		if _scope != payload.session or c.snapshot().status != "alive": return {"ok":true}
		if work.phase == "practice":
			var award: Dictionary = c.casting.deferred_award(payload,0)
			if not award.ok: return award
			var earned := _train(payload.cast,award)
			if not earned.ok: return earned
			work.phase = "notice"
			if _fault("door_after_practice"): return fail("Door practice awaits acknowledgement.")
		elif int(payload.payment.debit) > 0:
			var v: Dictionary = c.actors.vital_projection(_scope,payload.caster)
			if not v.ok: return v
			work.request = {"schema":"vital-intake-v1","session":_scope,"actor":payload.caster,"caller":"magic-objects","operation":"refund-"+payload.cast,"content":v.content,"revision":v.revision,"pool":"magicka","unit":"points","action":"recover","amount":payload.payment.debit,"attribution":{"source":payload.caster,"cause":payload.cast,"component":"door-refund"}}
			work.phase = "credit"
		else: work.phase = "notice"
	if work.phase == "credit":
		_refund = work.request
		var credit: Dictionary = c.actors.vital_intake(self,_refund)
		_refund = {}
		if not credit.ok: return credit
		if _fault("door_after_refund"): return fail("The refund awaits acknowledgement.")
		work.phase = "acknowledge"
	if work.phase == "acknowledge":
		var acknowledged: Dictionary = c.actors.acknowledge_vital(self,work.request)
		if not acknowledged.ok: return acknowledged
		work.phase = "release"
	if work.phase == "release":
		var released: Dictionary = c.actors.release_vital(self,work.request)
		if not released.ok: return released
		work.erase("request")
		work.phase = "notice"
	if work.phase == "notice":
		work.phase = "done"
		door_result.emit(payload.session,action,work.result.duplicate(true),payload.cast)
	return {"ok":true}

func door_current(request: Dictionary) -> bool: return not _door_request.is_empty() and _door_request == request
func _banish(payload: Dictionary, entry: Dictionary, operation: String) -> Dictionary:
	var c := core()
	if _banishing.is_empty():
		var read := model(entry.effect)
		if not read.ok: return read
		var location: Dictionary = c.world.encounter_context(_scope)
		if not location.ok: return location
		var ticket: Dictionary = c.world.native_layout_ticket(location.layout)
		var context: Dictionary = c.sensing._pose(payload.caster,ticket)
		if not context.ok: return context
		var targets := []
		for actor: String in c.enemies.sensory_roster(_scope):
			var facts: Dictionary = c.enemies.utility_actor(_scope,actor)
			if not facts.ok: return facts
			if not facts.categories.any(func(group): return group in read.value.options.groups): continue
			if facts.layout_ticket != ticket: continue
			var pose: Dictionary = c.sensing._pose(actor,ticket)
			if not pose.ok: return pose
			if context.position.distance_to(pose.position) >= float(read.value.options.radius): continue
			if read.value.options.line_of_sight:
				var path: Dictionary = c.enemies.placement.assembly.sensory_path(facts.layout_ticket,context.eye,pose.position,[],false)
				if not path.ok: return path
				if not path.clear: continue
			var eligible: Dictionary = c.enemies.banish_eligibility(self,_scope,actor)
			if not eligible.ok: return eligible
			if eligible.eligible: targets.append(actor)
		_banishing = {"operation":operation,"targets":targets,"cursor":0,"accepted":{},"count":0,"chance":Math.chance(entry.settings.chance,int(payload.power.level))}
	elif _banishing.operation != operation: return fail("Finish the assigned banishment first.")
	while int(_banishing.cursor) < _banishing.targets.size():
		var actor: String = _banishing.targets[_banishing.cursor]
		if not _banishing.accepted.has(actor):
			var rolled := roll(int(_banishing.chance))
			if not rolled.ok: return rolled
			_banishing.accepted[actor] = rolled.success
		if _banishing.accepted[actor]:
			var removed: Dictionary = c.enemies.banish(self,_scope,actor,operation)
			if not removed.ok: return removed
			if removed.get("changed",false): _banishing.count += 1
		_banishing.accepted.erase(actor); _banishing.targets[_banishing.cursor] = ""
		_banishing.cursor += 1
	var count: int = int(_banishing.count)
	_banishing.clear()
	return {"ok":true,"kind":"banished","actual":count}
func banish_current(operation: String, actor: String) -> bool:
	return not _banishing.is_empty() and _banishing.operation == operation and int(_banishing.cursor) < _banishing.targets.size() and _banishing.targets[_banishing.cursor] == actor and _banishing.accepted.get(actor,false)
