extends RefCounted
## One actual timed-owner payload, retained only until that owner consumes it.
## The existing health receiver remains CHAR/RNG/reaction authority, not a cast.
const Pools = preload("res://scripts/magic/resource_effects.gd")
const Math = preload("res://scripts/rule/effect_health_math.gd")
var _health: WeakRef
var work := {}
var running := false
var faults := {}
func _init(health: RefCounted) -> void: _health = weakref(health)
func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"periodic_payload_recovery","reason":reason}
func run(owner: Object, request: Dictionary) -> Dictionary:
	var h: RefCounted = _health.get_ref(); var c: RefCounted = h._core.get_ref()
	if running or owner != c.timed_effects or not owner.periodic_request_current(request): return fail("Actual assigned timed payload required.")
	if work.is_empty(): work = {"request":request.duplicate(true),"phase":"base" if request.initial.is_empty() else "intake","outcome":{}}
	elif work.request != request: return fail("Consume the preceding periodic payload first.")
	if not request.initial.is_empty() and not work.has("raw"):
		work.raw = int(request.initial.raw); work.amount = int(request.initial.amount)
	running = true
	var result: Variant = _run(h,c)
	running = false
	return result if result is Dictionary else fail("Periodic payload callback failed.")
## Initial intake always uses the original admission result. A subsequent
## pulse can request a fresh RULE-017 save against the current recipient.
## No new interception, chance, caster lookup or extension happens here.
func _defense(h: RefCounted, c: RefCounted, r: Dictionary, actor: String) -> Dictionary:
	match r.model.pulse.defense:
		"retained": return {"ok":true,"value":int(r.percentage)}
		"full-after-admission": return {"ok":true,"value":100}
	var rules: Dictionary = h._counter_policy()
	if not rules.ok: return rules
	if not preload("res://scripts/magic/countermagic.gd").permits_origin(rules.value,r.periodic.save_origin,r.effect,"save"): return {"ok":true,"value":100}
	var defender: Dictionary = c.actors.magic_defender(work.request.session,actor,h._policy)
	if not defender.ok: return defender
	var score := Math.save_score(defender,h.save_flags(r.model,r.periodic.element),h._policy.save,int(r.model.save_modifier))
	if score.early: return {"ok":true,"value":0}
	var roll: Dictionary = h._roll(1,100)
	if not roll.ok: return roll
	return {"ok":true,"value":Math.retained(int(score.score),int(roll.value),int(h._policy.save.margin))}

func _run(h: RefCounted, c: RefCounted) -> Dictionary:
	var r: Dictionary = work.request.record; var actor: String = work.request.actor
	var context: Dictionary = r.periodic
	if work.phase == "base":
		if not work.has("percentage"):
			var defense := _defense(h,c,r,actor)
			if not defense.ok: return defense
			work.percentage = defense.value
		if r.model.pulse.magnitude == "fixed":
			work.raw = int(context.fixed_raw); work.amount = Math.scaled(work.raw,int(work.percentage)); work.phase = "intake"
		else:
			var roll: Dictionary = h._roll(int(context.magnitude.base_min),int(context.magnitude.base_max))
			if not roll.ok: return roll
			work.base = roll.value; work.phase = "increase"
	if work.phase == "increase":
		var roll: Dictionary = h._roll(int(context.magnitude.plus_min),int(context.magnitude.plus_max))
		if not roll.ok: return roll
		work.raw = Math.magnitude(context.magnitude,int(context.level),int(work.base),int(roll.value))
		work.amount = Math.scaled(work.raw,int(work.percentage)); work.phase = "intake"
	if work.phase == "intake":
		if not work.has("requested"):
			var amount: Dictionary = Pools.to_intake(int(work.amount),r.model)
			var raw: Dictionary = Pools.to_intake(int(work.raw),r.model)
			if not amount.ok: return amount
			if not raw.ok: return raw
			work.amount = amount.amount; work["requested"] = raw.amount
		if not work.has("vital"):
			var boundary: Dictionary = c.provider.magic_actor_boundary({"session":work.request.session,"actor":actor})
			if not boundary.get("ok",false): return boundary
			var vital: Dictionary = c.actors.vital_projection(work.request.session,actor)
			if not vital.ok or vital.zero_health:
				work.phase = "done"; work.result = {"ok":true,"actual":0,"kind":"recipient-retired"}; return work.result.duplicate(true)
			work.vital = {"schema":"vital-intake-v1","session":work.request.session,"actor":actor,"caller":"magic-health","operation":work.request.operation,"content":vital.content,"revision":vital.revision,"action":"heal" if r.model.action == "regeneration" else "damage","pool":Pools.pool(r.model),"unit":Pools.unit(r.model),"amount":work.amount,"attribution":{"source":r.caster,"cause":r.get("cause","spell-"+context.element),"component":r.effect}}
		var admission: Dictionary = h.resource_admit(work.vital)
		if not admission.ok: return admission
		if not admission.allowed:
			work.phase = "done"; work.result = {"ok":true,"actual":0,"kind":"ineligible","reason":admission.get("reason","Unsupported resource recipient.")}; return work.result.duplicate(true)
		var result: Dictionary = c.actors.vital_intake(h,work.vital)
		if not result.get("ok",false): return result
		if faults.get("after_intake",false): faults.erase("after_intake"); return fail("Committed periodic intake awaits exact recovery.")
		work.result = result; work.phase = "resource-settle"
	if work.phase == "resource-settle":
		var settled: Dictionary = h.resource_settle(work.vital,work.result)
		if not settled.ok: return settled
		work["settlement"] = settled; work.phase = "consequence"
	if work.phase == "consequence":
		work.outcome = {"session":work.request.session,"operation":work.request.operation,"cast":context.cast,"caster":r.caster,"target":actor,"effect":r.effect,"element":context.element,"action":work.vital.action,"pool":Pools.pool(r.model),"unit":Pools.unit(r.model),"requested":work.requested,"modified":work.amount,"actual":work.result.applied,"death":work.result.get("phase") == "dead","absorbed":false,"periodic":true,"contribution":r.id,"tick":int(context.sequence)}
		work.outcome["settlement"] = work.settlement.duplicate(true)
		var notified: Dictionary = c.provider.magic_effect_outcome(work.outcome.duplicate(true))
		if not notified.get("ok",false): return notified
		work.phase = "release"
	if work.phase == "release":
		if work.result.get("phase") != "dead" and not work.get("acknowledged",false):
			var acknowledged: Dictionary = c.actors.acknowledge_vital(h,work.vital)
			if not acknowledged.ok: return acknowledged
			work.acknowledged = true
		var released: Dictionary = c.actors.release_vital(h,work.vital)
		if not released.ok: return released
		work.phase = "reaction-release"
	if work.phase == "reaction-release":
		var released: Dictionary = c.provider.release_magic_effect_outcome(work.outcome.duplicate(true))
		if not released.get("ok",false): return released
		work.phase = "notice"
	if work.phase == "notice":
		h.applied.emit(work.outcome.duplicate(true))
		work.result = {"ok":true,"actual":int(work.outcome.actual),"kind":"applied","death":work.outcome.death,"terminal":work.settlement.get("terminal",false),"interrupted":work.settlement.get("interrupted",false)}
		work.erase("vital"); work.outcome = {}; work.phase = "done"
	return work.result.duplicate(true)
func release(owner: Object, request: Dictionary) -> Dictionary:
	var c: RefCounted = _health.get_ref()._core.get_ref()
	if running or owner != c.timed_effects or not owner.periodic_request_current(request) or work.get("request") != request or work.get("phase") != "done": return fail("Exact fulfilled periodic payload required.")
	work.clear(); return {"ok":true}
func current_vital(request: Dictionary) -> bool: return running and work.get("phase") == "intake" and work.get("vital") == request
func resource_current(request: Dictionary) -> bool: return running and work.get("phase") in ["intake","resource-settle"] and work.get("vital") == request
func current_outcome(event: Dictionary) -> bool: return running and not event.is_empty() and work.get("outcome") == event
func random_current(scope: String) -> bool: return running and work.get("request",{}).get("session") == scope
func retire() -> void: work.clear(); running = false
