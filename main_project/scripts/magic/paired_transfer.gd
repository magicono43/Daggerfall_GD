extends RefCounted
## One current admitted transfer. The delivery owns the pair dictionary; target
## receipts end after their actual result is retained, then only unfinished gain
## remains. There is no completed transfer history or arithmetic replay journal.
var _health: WeakRef
var _current := {}
var running := false
var faults := {}
func _init(health: RefCounted) -> void: _health = weakref(health)
func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"paired_transfer_recovery","reason":reason}
func run(payload: Dictionary, entry: Dictionary, profile: Dictionary, target: String, operation: String, amount: int, pair: Dictionary) -> Dictionary:
	if running: return fail("A transfer callback is already active.")
	if pair.is_empty(): pair.merge({"phase":"preflight","session":payload.session,"caster":payload.caster,"target":target,"operation":operation,"amount":amount,"entry":entry,"profile":profile,"loss":0,"gain":0,"settlement":{"terminal":false,"interrupted":false}})
	elif pair.session != payload.session or pair.caster != payload.caster or pair.target != target or pair.operation != operation or pair.amount != amount or pair.entry != entry or pair.profile != profile: return fail("Recover the exact assigned transfer.")
	_current = pair; running = true
	var result: Variant = _run(payload)
	running = false; _current = {}
	return result if result is Dictionary else fail("Required paired transfer callback failed.")
func _living(c: RefCounted, actor: String) -> Dictionary:
	var vital: Dictionary = c.actors.vital_projection(_current.session,actor)
	if vital.ok: return {"ok":true,"living":not vital.zero_health,"vital":vital}
	if c.enemies.sensory_actor(_current.session,actor,true).ok or (actor == c.player_actor and c.snapshot().status == "alive"): return vital
	return {"ok":true,"living":false}
func _boundary(c: RefCounted, actor: String) -> Dictionary: return c.provider.magic_actor_boundary({"session":_current.session,"actor":actor})
func _request(c: RefCounted, actor: String, action: String, amount: int, suffix: String) -> Dictionary:
	var vital: Dictionary = c.actors.vital_projection(_current.session,actor)
	if not vital.ok: return vital
	return {"ok":true,"request":{"schema":"vital-intake-v1","session":_current.session,"actor":actor,"caller":"magic-health","operation":_current.operation+suffix,"content":vital.content,"revision":vital.revision,"action":action,"pool":_current.profile.pool,"unit":preload("res://scripts/magic/resource_effects.gd").unit(_current.profile),"amount":amount,"attribution":{"source":_current.caster,"cause":"spell-"+_current.element,"component":_current.entry.effect}}}
func _run(payload: Dictionary) -> Dictionary:
	var h: RefCounted = _health.get_ref(); var c: RefCounted = h._core.get_ref(); var p: Dictionary = _current
	if p.profile.has("link"):
		if p.phase=="done": return p.result.duplicate(true)
		if p.phase=="preflight":
			for endpoint: String in [p.caster,p.target]:
				var live := _living(c,endpoint)
				if not live.ok: return live
				if not live.living: return _done("endpoint-unavailable","unavailable")
				var boundary := _boundary(c,endpoint)
				if not boundary.ok: return boundary
			var plan := preload("res://scripts/magic/linked_attributes.gd").prepare(c,payload,p)
			if not plan.ok: return _done("ineligible-link","no-link")
			p.plan = plan
			p.phase = "link-target"
		if p.phase=="link-target":
			var applied: Dictionary = c.timed_effects._publish(p.target,p.plan.rows[p.target],p.operation+"-target")
			if not applied.ok: return applied
			p.loss = p.plan.amount
			p.phase = "link-receiver"
			if _fault("after_target"): return fail("Link receiver outstanding.")
		var gained: Dictionary = c.timed_effects._publish(p.caster,p.plan.rows[p.caster],p.operation+"-gain")
		if not gained.ok: return gained
		p.gain = p.loss
		p.erase("plan")
		return _done("applied","linked")
	var attribute: bool = p.profile.get("family") == "attribute"
	if p.phase == "preflight":
		p["element"] = payload.selection.settings.element
		var receiver := _living(c,p.caster)
		if not receiver.ok: return receiver
		if not receiver.living and (attribute or p.profile.transfer.missing_receiver == "reject"): return _done("receiver-unavailable","unavailable")
		if receiver.living:
			var boundary := _boundary(c,p.caster)
			if not boundary.ok: return boundary
		p["recover"] = receiver.living
		p.phase = "attribute-target" if attribute else "target-prepare"
	if p.phase == "target-prepare":
		var boundary := _boundary(c,p.target)
		if not boundary.ok: return boundary
		var request := _request(c,p.target,"damage",p.amount,"-target")
		if not request.ok: return request
		p["target_request"] = request.request; p.phase = "target-intake"
	if p.phase == "attribute-target":
		var boundary := _boundary(c,p.target)
		if not boundary.ok: return boundary
		var applied: Dictionary = c.timed_effects.attribute_damage.apply_spell(payload,p.entry,p.operation+"-target",p.target,p.amount)
		if not applied.ok: return applied
		p["target_result"] = applied; p.loss = int(applied.actual)
		p.settlement = {"terminal":applied.get("terminal",false),"interrupted":applied.get("interrupted",false)}
		p.phase = "attribute-target-release"
	if p.phase == "attribute-target-release":
		var released: Dictionary = c.timed_effects.attribute_damage.release(h,p.operation+"-target")
		if not released.ok: return released
		p.phase = "gain-preflight"
	if p.phase == "target-intake":
		var admission: Dictionary = h.resource_admit(p.target_request)
		if not admission.ok: return admission
		if not admission.allowed: return _done("ineligible",admission.get("reason","unsupported"))
		var applied: Dictionary = c.actors.vital_intake(h,p.target_request)
		if not applied.ok: return applied
		p["target_result"] = applied; p.loss = int(applied.applied); p.phase = "target-settle"
		if _fault("after_target"): return fail("Assigned target loss awaits exact paired recovery.")
	if p.phase == "target-settle":
		var settled: Dictionary = h.resource_settle(p.target_request,p.target_result)
		if not settled.ok: return settled
		p.settlement = settled.duplicate(true); p.phase = "target-acknowledge"
	if p.phase == "target-acknowledge":
		if p.target_result.get("phase") != "dead":
			var acknowledged: Dictionary = c.actors.acknowledge_vital(h,p.target_request)
			if not acknowledged.ok: return acknowledged
		p.phase = "target-release"
	if p.phase == "target-release":
		var released: Dictionary = c.actors.release_vital(h,p.target_request)
		if not released.ok: return released
		p.erase("target_request"); p.phase = "gain-preflight"
	if p.phase == "gain-preflight":
		# Target death can end CORE's session while its NPC receiver still has a
		# represented record. Its gain lifetime ends here: CHAR permits finishing
		# assigned receipts, never a new mutation after confirmed player death.
		if c.snapshot().status == "dead": return _done("applied","session-terminal")
		if not p.recover: return _done("applied","damage-only")
		var receiver := _living(c,p.caster)
		if not receiver.ok: return receiver
		if not receiver.living: return _done("applied","receiver-retired")
		var boundary := _boundary(c,p.caster)
		if not boundary.ok: return boundary
		if attribute:
			p["gain_amount"] = p.loss; p.phase = "attribute-gain"
		else:
			var vital: Dictionary = c.actors.vital_projection(p.session,p.caster)
			if not vital.ok: return vital
			p["gain_amount"] = mini(int(vital.maximum[p.profile.pool])-int(vital.current[p.profile.pool]),int(p.loss)*int(p.profile.transfer.numerator)/int(p.profile.transfer.denominator))
			if p.gain_amount == 0: return _done("applied","no-capacity-or-loss")
			var request := _request(c,p.caster,"heal",p.gain_amount,"-gain")
			if not request.ok: return request
			p["gain_request"] = request.request; p.phase = "gain-intake"
	if p.phase == "attribute-gain":
		var gained: Dictionary = c.timed_effects.attribute_damage.repair_spell(payload,p.entry,p.operation+"-gain",p.caster,p.gain_amount)
		if not gained.ok: return gained
		p.gain = int(gained.actual); p.phase = "attribute-gain-release"
	if p.phase == "attribute-gain-release":
		var released: Dictionary = c.timed_effects.attribute_damage.release(h,p.operation+"-gain")
		if not released.ok: return released
		return _done("applied","repaired")
	if p.phase == "gain-intake":
		var gained: Dictionary = c.actors.vital_intake(h,p.gain_request)
		if not gained.ok: return gained
		p["gain_result"] = gained; p.gain = int(gained.applied); p.phase = "gain-acknowledge"
		if _fault("after_gain"): return fail("Assigned receiver recovery awaits exact acknowledgement.")
	if p.phase == "gain-acknowledge":
		var acknowledged: Dictionary = c.actors.acknowledge_vital(h,p.gain_request)
		if not acknowledged.ok: return acknowledged
		p.phase = "gain-release"
	if p.phase == "gain-release":
		var released: Dictionary = c.actors.release_vital(h,p.gain_request)
		if not released.ok: return released
		p.erase("gain_request"); return _done("applied","recovered")
	return p.result.duplicate(true)
func _done(kind: String, receiver_kind: String) -> Dictionary:
	_current.phase = "done"
	_current["result"] = {"ok":true,"kind":kind,"actual":int(_current.loss),"gain":int(_current.gain),"receiver_kind":receiver_kind,"settlement":_current.settlement.duplicate(true),"death":_current.get("target_result",{}).get("phase") == "dead"}
	if kind != "applied": _current.result["reason"] = receiver_kind
	return _current.result.duplicate(true)
func _fault(name: String) -> bool:
	if faults.get(name,false): faults.erase(name); return true
	return false
func current_vital(request: Dictionary) -> bool:
	return running and ((_current.get("phase") == "target-intake" and _current.get("target_request") == request) or (_current.get("phase") == "gain-intake" and _current.get("gain_request") == request))
func resource_current(request: Dictionary) -> bool: return running and _current.get("phase") in ["target-intake","target-settle"] and _current.get("target_request") == request
func attribute_current(operation: String, target: String, amount: int, action: String) -> bool:
	return running and ((_current.get("phase") == "attribute-target" and operation == _current.operation+"-target" and target == _current.target and amount == _current.amount and action == "drain-attribute") or (_current.get("phase") == "attribute-gain" and operation == _current.operation+"-gain" and target == _current.caster and amount == _current.gain_amount and action == "heal-attribute"))
