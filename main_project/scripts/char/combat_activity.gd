extends RefCounted
## CHAR's narrow committed melee cost/practice ledger. No generic COMBAT drain
## permission, skill advancement, sensing-practice reuse or second actor store.
const F = preload("res://scripts/rule/actor_formulas.gd")
const E = preload("res://scripts/data/enemy_archetypes.gd")
const Math = preload("res://scripts/char/activity_math.gd")
var _owner: WeakRef
func _init(owner: RefCounted) -> void: _owner = weakref(owner)
func fail(kind: String) -> Dictionary: return {"ok":false,"kind":kind}
func _authorized(owner: Object, r: Dictionary, method: String) -> bool:
	var a: RefCounted = _owner.get_ref()
	var core: RefCounted = a._core.get_ref()
	return owner == core.physical and r.get("session") == core.snapshot().session and r.get("actor") == core.player_actor and a._actors.has(r.actor) and core.physical.call(method,r) == true
func retained(owner: Object, r: Dictionary, practice_request: bool) -> Dictionary:
	if not _authorized(owner,r,"practice_current" if practice_request else "cost_current"): return {}
	var a: RefCounted = _owner.get_ref()
	var attack: Dictionary = a._actors[r.actor].record.get("combat",{}).get("attacks",{}).get(r.get("attack"),{})
	if attack.is_empty(): return {}
	var old: Dictionary = attack.targets.get(r.get("target"),{}) if practice_request else {"request":attack.request,"result":attack.cost}
	if old.is_empty(): return {}
	return old.result.duplicate(true) if old.request == r else fail("combat_identity_conflict")
func cost(owner: Object, r: Dictionary) -> Dictionary:
	if not E.keys(r,["schema","session","actor","operation","attack","content","revision","amount","source"]) or r.schema != "combat-cost-v1" or not _authorized(owner,r,"cost_current"): return fail("unauthorized_combat_cost")
	for key in ["operation","attack","source"]:
		if not E.IDs.valid_id(r[key]): return fail("invalid_combat_cost")
	if not F.integer(r.amount,0,1000000000) or not F.integer(r.revision,1,1000000000): return fail("invalid_combat_cost")
	var a: RefCounted = _owner.get_ref()
	var entry: Dictionary = a._actors[r.actor]
	var record: Dictionary = entry.record
	var state: Dictionary = record.get("combat",{"schema":"char-combat-v1","attacks":{}})
	if state.attacks.has(r.attack): return state.attacks[r.attack].cost.duplicate(true) if state.attacks[r.attack].request == r else fail("combat_identity_conflict")
	if state.attacks.size() >= 4096 or record.revision >= 999999990 or record.revision != r.revision or record.content != r.content: return fail("combat_cost_capacity_or_stale")
	if record.current.health == 0 or record.current.fatigue == 0 or a.Activity.unresolved(record) > 0 or not record.get("lethal",{}).get("active",{}).is_empty() or a._motion_custody.has(r.actor): return fail("combat_cost_ineligible")
	var candidate: Dictionary = record.duplicate(false)
	candidate.current = record.current.duplicate()
	candidate.current.fatigue = maxi(0,int(record.current.fatigue)-int(r.amount))
	candidate.schema = "actor-state-v5"
	var prior: Dictionary = record.get("vitals",a.Vital.empty())
	candidate["vitals"] = prior.duplicate(false)
	candidate.vitals.transitions = prior.transitions.duplicate(true)
	var transition: Dictionary = a._record_transitions(candidate,record.current,{"kind":"combat-cost","caller":"combat-physical","operation":r.operation,"attack":r.attack,"attribution":{"source":r.source,"cause":"melee-fatigue","component":r.attack}})
	if not transition.ok: return transition
	var events: Array = a._transition_events(candidate,prior.next_transition)
	candidate.schema = "actor-state-v5"
	candidate.revision += 1
	var result := {"ok":true,"schema":"combat-cost-outcome-v1","attack":r.attack,"operation":r.operation,"requested":r.amount,"applied":record.current.fatigue-candidate.current.fatigue,"before":record.current.fatigue,"after":candidate.current.fatigue,"depleted":not events.is_empty(),"transition":events[0].transition if not events.is_empty() else "","revision":candidate.revision}
	state.attacks[r.attack] = {"request":r.duplicate(true),"cost":result.duplicate(true),"targets":{},"events":events,"finished":false}
	candidate["combat"] = state
	entry.record = candidate
	a._sync_vital_hold(r.actor) # The final strike continues under this exact hold.
	return result
func practice(owner: Object, r: Dictionary) -> Dictionary:
	if not E.keys(r,["schema","session","actor","operation","attack","target","skills","amount","revision"]) or r.schema != "combat-practice-v1" or not _authorized(owner,r,"practice_current"): return fail("unauthorized_combat_practice")
	var a: RefCounted = _owner.get_ref()
	var record: Dictionary = a._actors[r.actor].record
	var attack: Dictionary = record.get("combat",{}).get("attacks",{}).get(r.attack,{})
	if attack.is_empty() or not E.IDs.valid_id(r.target) or not E.IDs.valid_id(r.operation): return fail("invalid_combat_practice")
	if attack.targets.has(r.target): return attack.targets[r.target].result.duplicate(true) if attack.targets[r.target].request == r else fail("combat_practice_identity_conflict")
	if attack.finished or record.current.health == 0 or record.revision != r.revision or not record.get("lethal",{}).get("active",{}).is_empty() or not F.integer(r.amount,0,1000000) or not r.skills is Array or r.skills.size() != 2: return fail("combat_practice_ineligible")
	var cap_ready: Dictionary = a.activity.prepare()
	if not cap_ready.ok: return cap_ready
	var totals := {}
	for skill in r.skills:
		if not skill is String or not record.progression.practice.has(skill): return fail("unknown_combat_practice_skill")
		totals[skill] = totals.get(skill,0)+int(r.amount)
	var awards := {}
	for skill in totals:
		var award := Math.practice(record.progression.practice[skill],totals[skill],int(a.activity._policy.activity.practice_cap))
		if not award.ok: return award
		awards[skill] = award
	for skill in awards: record.progression.practice[skill] = awards[skill].after
	record.revision += 1
	var result := {"ok":true,"schema":"combat-practice-outcome-v1","attack":r.attack,"target":r.target,"awards":awards,"revision":record.revision}
	attack.targets[r.target] = {"request":r.duplicate(true),"result":result.duplicate(true)}
	return result
func continuation(scope: String, actor: String, attack: String) -> bool:
	var a: RefCounted = _owner.get_ref()
	if not a._actors.has(actor) or a._actors[actor].record.session != scope: return false
	var r: Dictionary = a._actors[actor].record
	var state: Dictionary = r.get("combat",{}).get("attacks",{}).get(attack,{})
	if state.is_empty() or state.finished or not state.cost.depleted or r.current.health == 0 or not r.get("lethal",{}).get("active",{}).is_empty() or a._motion_custody.has(actor): return false
	return r.vitals.transitions.get(state.cost.transition,{}).get("context",{}).get("attack") == attack
func finish(owner: Object, scope: String, actor: String, attack: String) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	if owner != a._core.get_ref().physical or scope != a._core.get_ref().snapshot().session or not a._actors.has(actor): return fail("stale_combat_finish")
	var state: Dictionary = a._actors[actor].record.get("combat",{}).get("attacks",{}).get(attack,{})
	if state.is_empty(): return fail("unknown_combat_attack")
	if not state.finished:
		state.finished = true
		for event: Dictionary in state.events: a.vital_transition.emit(event.duplicate(true))
	return {"ok":true,"attack":attack,"depleted":state.cost.depleted,"transition":state.cost.transition,"practice_targets":state.targets.size()}

## Versioned retained facts, validated without dispatching any cost or practice.
## Unfinished strikes need their combat continuation participant and cannot save.
func valid_native(record: Dictionary) -> bool:
	var a: RefCounted = _owner.get_ref()
	var state: Variant = record.get("combat")
	if not state is Dictionary or state.size() != 2 or state.get("schema") != "char-combat-v1" or not state.get("attacks") is Dictionary or state.attacks.size() > 4096 or not a.activity.prepare().ok: return false
	var revisions := {}
	for ledger: Dictionary in record.get("vitals",{}).get("receipts",{}).values():
		for receipt: Dictionary in ledger.values(): revisions[receipt.result.revision] = true
	for ledger: Dictionary in record.get("activity",{}).get("receipts",{}).values():
		for receipt: Dictionary in ledger.values():
			if receipt.result.has("revision"): revisions[receipt.result.revision] = true
	for id in state.attacks:
		var entry: Variant = state.attacks[id]
		if not E.IDs.valid_id(id) or not entry is Dictionary or entry.size() != 5 or entry.get("finished") != true or not entry.get("request") is Dictionary or not entry.get("cost") is Dictionary or not entry.get("targets") is Dictionary or not entry.get("events") is Array: return false
		var r: Dictionary = entry.request; var out: Dictionary = entry.cost
		if not E.keys(r,["schema","session","actor","operation","attack","content","revision","amount","source"]) or r.schema != "combat-cost-v1" or r.session != record.session or r.actor != record.actor or r.content != record.content or r.attack != id or not E.IDs.valid_id(r.operation) or not E.IDs.valid_id(r.source) or not F.integer(r.revision,1,record.revision-1) or not F.integer(r.amount,0,1000000000): return false
		if out.size() != 11 or out.get("ok") != true or out.get("schema") != "combat-cost-outcome-v1" or out.get("attack") != id or out.get("operation") != r.operation or out.get("requested") != r.amount or not F.integer(out.get("before"),1,1000000000) or out.get("after") != maxi(0,int(out.before)-int(r.amount)) or out.get("applied") != out.before-out.after or out.get("revision") != r.revision+1 or revisions.has(out.revision) or typeof(out.get("depleted")) != TYPE_BOOL or out.depleted != (out.after == 0) or not out.get("transition") is String: return false
		revisions[out.revision] = true
		if out.depleted:
			var transition: Dictionary = record.get("vitals",{}).get("transitions",{}).get(out.transition,{})
			if transition.is_empty() or entry.events.size() != 1: return false
			var event := transition.duplicate(true)
			event.merge({"schema":"vital-transition-v1","session":record.session,"actor":record.actor,"transition":out.transition},true)
			if entry.events[0] != event: return false
		elif out.transition != "" or not entry.events.is_empty(): return false
		if entry.targets.size() > 4096: return false
		for target in entry.targets:
			var retained: Variant = entry.targets[target]
			if not E.IDs.valid_id(target) or not retained is Dictionary or retained.size() != 2 or not retained.get("request") is Dictionary or not retained.get("result") is Dictionary: return false
			var p: Dictionary = retained.request; var result: Dictionary = retained.result
			if not E.keys(p,["schema","session","actor","operation","attack","target","skills","amount","revision"]) or p.schema != "combat-practice-v1" or p.session != record.session or p.actor != record.actor or p.attack != id or p.target != target or not E.IDs.valid_id(p.operation) or not p.skills is Array or p.skills.size() != 2 or not F.integer(p.amount,0,1000000) or not F.integer(p.revision,out.revision,record.revision-1): return false
			if result.size() != 6 or result.get("ok") != true or result.get("schema") != "combat-practice-outcome-v1" or result.get("attack") != id or result.get("target") != target or result.get("revision") != p.revision+1 or revisions.has(result.revision) or not result.get("awards") is Dictionary: return false
			revisions[result.revision] = true
			var totals := {}
			for skill in p.skills:
				if not skill is String or not record.progression.practice.has(skill): return false
				totals[skill] = totals.get(skill,0)+int(p.amount)
			if result.awards.size() != totals.size(): return false
			for skill in totals:
				var award: Variant = result.awards.get(skill)
				if not award is Dictionary or not F.integer(award.get("before"),0,1000000000) or award != Math.practice(award.before,totals[skill],int(a.activity._policy.activity.practice_cap)): return false
	return true
