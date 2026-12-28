extends RefCounted
## MAGIC local delivery objects live in casting._flights. During a step only,
## remaining_step records the unconsumed interval across technical retries.
const D = preload("res://scripts/magic/definitions.gd")
const Geo = preload("res://scripts/combat/magic_contact_world.gd")
const MS := 1000000
const SECOND := 1000000000

static func valid_object(active: Dictionary, p: Dictionary) -> bool:
	var f: Dictionary = active.flight
	if f.get("profile")!=p or f.get("area_radius")!=p.area_radius: return false
	var event: Variant = active.payload.get("event",0)
	if f.kind=="field":
		if not p.has("field") or not D.keys(f,["kind","mode","position","profile","speed","radius","area_radius","following","next_ns","phase_ms","inside","cooldowns"]): return false
		var spec: Dictionary = p.field
		if f.mode not in ["area-self","area-range"] or f.speed!=0 or f.radius!=0 or not f.following is bool: return false
		if (f.following and spec.anchor!="caster") or (not f.following and spec.loss=="expire"): return false
		var interval := 100 if spec.entry else int(spec.pulse_ms)
		if active.remaining_ns>int(spec.duration_ms)*MS or not D.N.integer(f.next_ns,1,interval*MS): return false
		if not D.N.integer(f.phase_ms,0,maxi(0,int(spec.pulse_ms)-1)) or int(f.phase_ms)%interval: return false
		if not D.ids(f.inside) or not f.cooldowns is Dictionary or (not spec.entry and (not f.inside.is_empty() or not f.cooldowns.is_empty())): return false
		for actor in f.cooldowns:
			if not D.IDs.valid_id(actor) or not D.N.integer(f.cooldowns[actor],1,spec.cooldown_ms): return false
		return D.N.integer(event,1,9007199254740990)
	var keys := ["ok","kind","mode","position","direction","radius","speed","area_radius","profile"]
	if f.has("door"): keys.append("door")
	if p.has("turn_degrees"):
		keys.append("lock")
		if f.get("lock")!="" and not D.IDs.valid_id(f.get("lock")): return false
	if p.has("range") or p.has("pierce"):
		keys.append("distance")
		var distance: Variant = f.get("distance")
		if typeof(distance) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(distance) or distance<=0 or distance>Geo.travel(p): return false
	if p.has("pierce"):
		keys.append("hits")
		if not D.ids(f.get("hits")) or f.hits.size()>p.pierce or f.hits.size()!=event or active.payload.caster in f.hits: return false
	elif event!=0 and not active.payload.has("return_path"): return false
	return D.keys(f,keys) and f.kind=="flight" and f.mode in ["area-range","projectile"] and f.ok==true and active.remaining_ns<=int(p.lifetime_ms)*MS and f.speed==p.speed and f.radius==p.radius

static func launch(work: Dictionary) -> Dictionary:
	var f: Dictionary = work.delivery.duplicate(true)
	return {"payload":work.payload.duplicate(true),"prepared":work.prepared.duplicate(true),"flight":f,"remaining_ns":int(f.profile.lifetime_ms)*MS}

static func _next(active: Dictionary, budget: int) -> void:
	var payload: Dictionary = active.payload
	payload["event"] = int(payload.get("event",0))+1
	payload["budget"] = budget
	active.prepared.ticket["event"] = payload.event

static func field(owner: RefCounted, active: Dictionary, delivery: Dictionary, budget: int) -> void:
	var p: Dictionary = delivery.profile
	var spec: Dictionary = p.field
	var id: String = active.payload.cast
	var duration := int(spec.duration_ms)*MS
	var interval := (100 if spec.entry else int(spec.pulse_ms))*MS
	if spec.stack!="stack":
		for other: String in owner._flights.keys():
			var prior: Dictionary = owner._flights[other]
			if other==id or prior.flight.kind!="field" or prior.payload.caster!=active.payload.caster or prior.payload.selection.spell!=active.payload.selection.spell: continue
			if spec.stack=="refresh":
				# Keep the original power, anchor, overlap and cadence.
				prior.remaining_ns = duration
				owner._flights.erase(id)
				return
			owner._flights.erase(other)
	var f := {"kind":"field","mode":delivery.mode,"position":delivery.origin.duplicate(),"profile":p,"speed":0,"radius":0,"area_radius":p.area_radius,
		"following":spec.anchor=="caster","next_ns":interval,"phase_ms":0,"inside":[],"cooldowns":{}}
	if spec.entry:
		f.inside = delivery.targets.duplicate()
		if spec.cooldown_ms>0:
			for actor: String in f.inside: f.cooldowns[actor] = int(spec.cooldown_ms)
	active["flight"] = f
	active["remaining_ns"] = duration
	_next(active,budget)
	owner._flights[id] = active

## First application is the impact. Entry samples share a 100 ms grid
## with pulses. Re-entry cooldown does not suppress scheduled pulses.
static func _sample(owner: RefCounted, active: Dictionary) -> Dictionary:
	var f: Dictionary = active.flight
	var p: Dictionary = f.profile
	var spec: Dictionary = p.field
	var caster: String = active.payload.caster
	var ctx: Dictionary = owner.world.context()
	if not ctx.ok: return ctx
	if f.following:
		if ctx.poses.has(caster): f.position = Geo.vector(ctx.poses[caster].position)
		elif spec.loss=="expire":
			active.remaining_ns = 0
			return {"ok":true}
		else: f.following = false
	var delivery: Dictionary = owner.world.blast(ctx,Geo.point(f.position),caster,f.mode,p)
	if not delivery.ok: return delivery
	var qualified: Dictionary = owner.world.qualify(delivery,caster,active.payload.selection.settings)
	if not qualified.ok: return qualified
	var interval := 100 if spec.entry else int(spec.pulse_ms)
	f.next_ns = interval*MS
	f.phase_ms = (int(f.phase_ms)+interval)%int(spec.pulse_ms) if spec.pulse_ms else 0
	var pulse: bool = spec.pulse_ms>0 and f.phase_ms==0
	if spec.entry:
		for actor: String in f.cooldowns.keys():
			f.cooldowns[actor] -= interval
			if f.cooldowns[actor]<=0: f.cooldowns.erase(actor)
		var prior := {}
		for actor: String in f.inside: prior[actor] = true
		f.inside = delivery.targets
		var targets := []
		for actor: String in f.inside:
			if pulse or (not prior.has(actor) and not f.cooldowns.has(actor)):
				targets.append(actor)
				if spec.cooldown_ms: f.cooldowns[actor] = int(spec.cooldown_ms)
		delivery.targets = targets
		if p.get("distribution")=="split" and not targets.is_empty():
			for actor: String in targets: delivery.weights[actor] *= float(f.inside.size())/targets.size()
	if not delivery.targets.is_empty(): active["impact"] = {"delivery":delivery}
	return {"ok":true}

static func _travel(owner: RefCounted, active: Dictionary) -> Dictionary:
	var step := mini(active.remaining_step,active.remaining_ns)
	var path: Dictionary = active.payload.get("return_path",{})
	var contact: Dictionary = owner.world.flight(path.get("sender",active.payload.caster),active.flight,float(step)/SECOND)
	if not contact.ok: return contact
	if contact.impact:
		if path.is_empty():
			var qualified: Dictionary = owner.world.qualify(contact.delivery,active.payload.caster,active.payload.selection.settings)
			if not qualified.ok: return qualified
		else:
			# No collateral hit, retargeting, blast or new distribution.
			if contact.delivery.targets != [path.destination]: contact.delivery.targets = []
			contact.delivery["weights"] = {path.destination:path.weight}
		step = clampi(roundi(contact.elapsed*SECOND),0,step)
		active["impact"] = {"delivery":contact.delivery,"through":contact.get("through",false)}
	active.flight = contact.flight
	# Segment times round to integer ns. Collapse only accumulated
	# sub-nanosecond contact error at the end of the travel budget.
	if active.flight.has("hits") and active.flight.distance<=active.flight.speed*(active.flight.hits.size()+1)/float(SECOND):
		active.flight.distance = 0.0
		if contact.impact: active.impact.through = false
	active.remaining_ns -= step
	active.remaining_step -= step
	if not contact.impact and active.flight.get("distance",1)<=0: active.remaining_ns = 0
	if not contact.impact and active.remaining_ns==0 and active.flight.has("door"):
		active["impact"] = {"expired":true,"delivery":{"door":{},"origin":active.flight.position,"targets":[],"mode":"projectile"}}
	return {"ok":true}

static func _commit(owner: RefCounted, active: Dictionary) -> Dictionary:
	var impact: Dictionary = active.impact
	var payload: Dictionary = active.payload
	var ticket: Dictionary = active.prepared.ticket
	if not impact.get("committed",false):
		if payload.has("event"):
			var prepared: Dictionary = owner._receive("delivery_prepare",[payload.duplicate(true),impact.delivery.duplicate(true)])
			if not prepared.ok or prepared.ticket!=ticket: return owner.fail("impact_recovery","The next event requires its original receiver.")
		var result: Dictionary = owner._receive("delivery_commit",[ticket,payload.duplicate(true),impact.delivery])
		if not result.ok: return owner.fail("impact_recovery","Released impact requires its exact-ticket recovery.")
		impact["committed"] = true
		impact["budget"] = int(result.get("budget",0))
		if not impact.get("expired",false) and not payload.has("return_path"):
			owner._cue("impact",{"session":payload.session,"cast":payload.cast,"caster":payload.caster,"spell":payload.selection.spell,"element":payload.selection.settings.element,"mode":active.flight.mode,"point":impact.delivery.origin.duplicate(),"source":[],"flight":true,"event":payload.get("event",0)})
	var finished: Dictionary = owner._receive("delivery_finish",[ticket])
	if not finished.ok: return owner.fail("impact_cleanup_recovery","Impact cleanup remains unfinished.")
	active.erase("impact")
	if owner._flights.size() > 1: publish_budget(owner,payload.cast,impact.budget)
	if active.flight.kind=="field" or impact.get("through",false):
		_next(active,impact.budget)
	elif active.flight.get("profile",{}).has("field"):
		field(owner,active,impact.delivery,impact.budget)
	else: owner._flights.erase(ticket.get("return_id",payload.cast))
	return {"ok":true}

## Returns use an independent flight key, but retain the original paid cast,
## selection and component ordinal. Only a contact acquires receiver work.
static func key(path: Dictionary) -> String:
	return "return-"+preload("res://scripts/data/variant_resolution.gd").digest_plain([path.chain,int(path.bounces)])

static func launch_return(owner: RefCounted, state: Dictionary, payload: Dictionary, destination: String, profile: Dictionary) -> Dictionary:
	var w: Dictionary = state.current
	var ctx: Dictionary = owner.world.context()
	if not ctx.ok: return ctx
	if not ctx.poses.has(destination): return {"ok":true,"kind":"reflection-dissipated"}
	if not ctx.poses.has(w.target): return owner.fail("return_recovery","Missing reflector pose.")
	var start: Vector3 = ctx.poses[w.target].eye
	var direction := start.direction_to(ctx.poses[destination].position)
	if direction.is_zero_approx(): return {"ok":true,"kind":"reflection-dissipated"}
	var old: Dictionary = payload.get("return_path",{})
	var path := {"recipient":old.get("recipient",state.target),"chain":old.get("chain",w.operation),"sender":w.target,"destination":destination,
		"component":state.entry,"bounces":int(w.get("bounces",0))+1,
		"weight":state.delivery.get("weights",{}).get(w.target,1.0)}
	var id := key(path)
	if owner._flights.has(id): return owner.fail("return_recovery","Duplicate live return.")
	var copy := payload.duplicate(true)
	copy["return_path"] = path
	copy["event"] = int(payload.get("event",0)) if not old.is_empty() else int(payload.get("event",0))+1
	copy["budget"] = state.budget
	var ticket := {"cast":payload.cast,"session":payload.session,"receiver":payload.receiver,"event":copy.event,"return_id":id}
	var f := {"ok":true,"kind":"flight","mode":"projectile","position":Geo.vector(start),"direction":Geo.vector(direction),
		"radius":profile.radius,"speed":profile.speed,"area_radius":0,"profile":profile.merged({"area_radius":0})}
	owner._flights[id] = {"payload":copy,"prepared":{"ok":true,"ticket":ticket},"flight":f,"remaining_ns":int(profile.lifetime_ms)*MS}
	return {"ok":true,"kind":"reflected"}

static func valid_return(owner: RefCounted, id: String, active: Dictionary) -> bool:
	var p: Dictionary = active.payload
	var path: Variant = p.return_path
	if not D.keys(path,["recipient","chain","sender","destination","component","bounces","weight"]): return false
	var read: Dictionary = owner._core.get_ref().health_effects._counter_policy()
	if not read.ok or not read.value.has("physical_return"): return false
	if not p.selection.settings.get("effects") is Array or not D.N.integer(path.recipient,0,9007199254740990): return false
	if not D.N.integer(path.bounces,1,read.value.reflection_limit) or not D.N.integer(path.component,0,p.selection.settings.get("effects",[]).size()-1): return false
	var expected := "effect-"+preload("res://scripts/data/variant_resolution.gd").digest_plain([p.cast,int(p.event)-1,path.recipient,path.component])
	if not path.chain is String or path.chain != expected: return false
	if not D.IDs.valid_id(path.sender) or not D.IDs.valid_id(path.destination) or path.sender == path.destination: return false
	if not D.IDs.valid_id(path.chain) or not path.chain.begins_with("effect-") or key(path) != id or active.prepared.ticket.return_id != id: return false
	if not preload("res://scripts/data/casting_rules.gd").number(path.weight,0,1): return false
	if (path.destination if int(path.bounces)%2 else path.sender) != p.caster: return false
	var profile: Dictionary = read.value.physical_return.merged({"area_radius":0})
	return active.flight.mode == "projectile" and not active.flight.has("door") and valid_object(active,profile)

## The current event owns the balance during settlement. Mirror it only to
## unresolved siblings at acknowledgement, before another event can run.
static func publish_budget(owner: RefCounted, cast: String, amount: int) -> void:
	var policy: Dictionary = owner._core.get_ref().health_effects._counter_policy()
	if not policy.get("value",{}).has("physical_return"): return
	for other: Dictionary in owner._flights.values():
		if other.payload.cast == cast and other.payload.has("budget"): other.payload.budget = amount

static func advance(owner: RefCounted, id: String, ns: int) -> Dictionary:
	if not owner._flights.has(id) or ns<=0: return {"ok":true}
	var active: Dictionary = owner._flights[id]
	if not active.has("remaining_step"): active["remaining_step"] = ns
	# Finite by construction: at most 16 penetrations or 600 grid events.
	while owner._flights.has(id):
		if active.has("impact"):
			var settled := _commit(owner,active)
			if not settled.ok: return settled
			if owner._core.get_ref().snapshot().status=="dead": break
			continue
		if active.remaining_ns<=0:
			var expired: Dictionary = owner._receive("delivery_cancel",[active.prepared.ticket])
			if not expired.ok: return owner.fail("expiry_recovery","Released expiry cleanup remains unfinished.")
			owner._flights.erase(id)
			break
		if active.flight.kind=="field" and active.flight.next_ns==0:
			var sampled := _sample(owner,active)
			if not sampled.ok: return sampled
			continue
		if active.remaining_step<=0: break
		if active.flight.kind=="field":
			var step := mini(active.remaining_step,mini(active.remaining_ns,active.flight.next_ns))
			active.remaining_ns -= step
			active.remaining_step -= step
			active.flight.next_ns -= step
		else:
			var moved := _travel(owner,active)
			if not moved.ok: return moved
	active.erase("remaining_step")
	return {"ok":true}
