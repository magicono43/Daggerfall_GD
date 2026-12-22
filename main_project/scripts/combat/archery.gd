extends RefCounted
## Physical release/flight owner. Flights are current location facts. A release
## or frozen impact lasts only until its ITEM/CHAR/COMBAT consumers finish.
const Data = preload("res://scripts/data/archery.gd")
const Geometry = preload("res://scripts/combat/magic_contact_world.gd")
var _core: WeakRef
var _release := {}
var _item_request := {}
var _account := {}
var _impact_request := {}
var _flights := {}
var _packet := {}
var _step := {}
var _scope := ""
var _serial := 0 # Scoped release cursor; saved so airborne identities cannot repeat.
var _hold := 0
var faults := {}
var persistence: RefCounted
signal presentation_cue(event: Dictionary)
var _cue := {}
func _init(core: RefCounted) -> void:
	_core = weakref(core)
	persistence = preload("res://scripts/combat/archery_native.gd").new(self)
func core() -> RefCounted: return _core.get_ref()
func fail(kind: String) -> Dictionary: return {"ok":false,"kind":kind}
func _fault(key: String) -> bool:
	if not faults.get(key,false): return false
	faults.erase(key); return true
func policy(id := "stock") -> Dictionary:
	var read: Dictionary = core().actors.definitions.query(Data.DOMAIN,"profiles",id)
	return {"ok":true,"value":read.record.value} if read.ok else read
func current(scope: String) -> bool: return scope == core().snapshot().session and core().physical.current(true)
func item_request_current(r: Dictionary) -> bool: return current(r.get("session","")) and not _item_request.is_empty() and r == _item_request
func account_request_current(r: Dictionary) -> bool: return current(r.get("session","")) and not _account.is_empty() and r == _account
func impact_request_current(r: Dictionary) -> bool: return current(r.get("session","")) and not _impact_request.is_empty() and r == _impact_request
func cue_current(event: Dictionary) -> bool: return not _cue.is_empty() and _cue == event and current(event.session)
func cue(kind: String, flight: Dictionary) -> void:
	_cue = {"session":_scope,"kind":kind,"id":flight.id,"actor":flight.actor,"source":flight.source.duplicate(true),"target":flight.impact.get("actor",""),"point":flight.position.duplicate(),"profile":flight.policy.duplicate(true),"recovery":flight.impact.get("recovery","")}
	presentation_cue.emit(_cue.duplicate(true)); _cue.clear()
func available(scope: String, actor: String, source: Dictionary, p: Dictionary) -> Dictionary:
	if not current(scope) or source.get("profile","") not in p.bows: return {"ok":true,"available":false}
	return core().items.ammunition.select(scope,actor,p)
func _authorized(owner: Object, request: Dictionary) -> bool:
	return current(request.get("session","")) and ((owner == core().player_combat and owner.bow_release_current(request)) or (owner == core().enemy_spells and owner.bow_release_current(request)))
func release(owner: Object, request: Dictionary) -> Dictionary:
	if not _authorized(owner,request): return fail("unauthorized_bow_release")
	if _release.is_empty():
		if _flights.size()+int(request.policy.volley) > 65536: return fail("arrow_flight_capacity")
		if _serial >= 9007199254740991: return fail("arrow_identity_capacity")
		var selected := available(request.session,request.actor,request.source,request.policy)
		if not selected.ok: return selected
		if not selected.available: return fail("no_release_ammunition")
		var ctx: Dictionary = core().casting.world.context()
		if not ctx.ok: return ctx
		var aim: Dictionary = core().casting.world.resolved_aim(ctx,request.actor,request.get("aim",{}))
		if not aim.ok: return aim
		var captured: Dictionary = core().physical.capture_arrow(self,request.actor,request.source,request.policy)
		if not captured.ok: return captured
		var position: Vector3 = aim.origin; var direction: Vector3 = aim.direction
		# This is gameplay clearance, before optional AV allocation. A near solid
		# is a successful release with immediate contact, never a free cancellation.
		var offset: Dictionary = core().casting.world.sweep(ctx,request.actor,position,position+direction*float(request.policy.offset),float(request.policy.radius))
		# Admission keeps identity/timing, while positive condition/revisions may
		# change before release. Give hooks/feedback the same release-time source
		# facts as the authoritative captured physical weapon.
		var source: Dictionary = request.source.duplicate(true)
		var weapon: Dictionary = captured.captured.weapon
		source.actor = request.actor; source.condition = weapon.condition
		source.item_revision = weapon.revision; source.equipment_revision = weapon.equipment_revision
		_scope = request.session
		_serial += 1
		_release = {"request":request.duplicate(true),"source":source,"serial":_serial,"units":selected.units,"captured":captured.captured,"position":Geometry.vector(offset.point),"direction":Geometry.vector(direction),"offset":offset,"layout":ctx.ticket.duplicate(true),"next":0,"consuming":{},"paid":false,"done":false}
	elif _release.request != request: return fail("pending_bow_release")
	var w: Dictionary = _release
	if w.done: return {"ok":true,"released":w.units.size()}
	while int(w.next) < w.units.size():
		var id: String = "physical-arrow-"+str(w.serial)+"-"+str(w.next)
		if w.consuming.is_empty(): w.consuming = {"session":_scope,"operation":id+"-consume","actor":request.actor,"unit":w.units[w.next]}
		_item_request = w.consuming
		var spent: Dictionary = core().items.ammunition.consume(self,_item_request)
		if not current(request.session) or _release.is_empty(): return fail("retired_arrow_release")
		if not spent.ok: return spent
		if not _flights.has(id):
			var flight := {"id":id,"actor":request.actor,"attack":"physical-release-"+str(w.serial),"source":w.source.duplicate(true),"captured":w.captured.duplicate(true),"payload":spent.payload,"position":w.position.duplicate(),"direction":w.direction.duplicate(),"remaining_ns":int(request.policy.lifetime_ns),"policy":request.policy.duplicate(true),"layout":w.layout.duplicate(true),"born":int(core()._calendar_current.get("interval",-1)),"impact":{}}
			if w.offset.hit: flight.impact = {"actor":w.offset.actor,"point":w.position.duplicate(),"phase":"recover","request":{},"living":false,"qualified":false}
			_flights[id] = flight
			cue("release",flight)
			if not current(request.session) or _release.is_empty(): return fail("retired_arrow_release")
		if not core().items.ammunition.release(self,_item_request): return fail("arrow_consumption_release_pending")
		_item_request.clear(); w.consuming.clear(); w.next += 1
		if _fault("after_projectile"): return fail("arrow_activation_ack_lost")
	if request.player and not w.paid:
		if _account.is_empty(): _account = {"session":_scope,"operation":request.attack,"actor":request.actor,"fatigue":int(request.fatigue),"practice":int(request.practice)*w.units.size(),"skills":request.skills.duplicate()}
		var accounted: Dictionary = core().physical.account_arrow(self,_account)
		if not current(request.session) or _release.is_empty(): return fail("retired_arrow_release")
		if not accounted.ok: return accounted
		w.paid = true; _account.clear()
	w.done = true
	return {"ok":true,"released":w.units.size()}
func accept_release(owner: Object, request: Dictionary) -> bool:
	if not _authorized(owner,request) or _release.get("request") != request or not _release.get("done",false): return false
	_release.clear(); return true
func _impact(f: Dictionary, ctx: Dictionary) -> Dictionary:
	var w: Dictionary = f.impact
	if not w.qualified:
		var vital: Dictionary = core().actors.vital_projection(_scope,w.actor) if not w.actor.is_empty() else {}
		w.living = vital.get("ok",false) and not vital.get("zero_health",true)
		w.qualified = true
	if w.phase == "recover":
		if w.living and not f.payload.state.summoned:
			if w.request.is_empty(): w.request = {"session":_scope,"operation":f.id+"-recover","target":w.actor,"payload":f.payload.duplicate(true)}
			_item_request = w.request
			var recovery: Dictionary = core().items.ammunition.recover(self,_item_request)
			if not current(f.captured.actor.session) or not _flights.has(f.id): return fail("retired_arrow_impact")
			if not recovery.ok: return recovery
			w.recovery = recovery.kind
			if not core().items.ammunition.release(self,_item_request): return fail("arrow_recovery_release_pending")
			_item_request.clear()
		else: w.recovery = "summoned-loss" if f.payload.state.summoned else "not-living-recipient"
		w.request = {}; w.phase = "physical"
	if w.phase == "physical":
		if w.living:
			if w.request.is_empty(): w.request = {"session":_scope,"operation":f.id+"-impact","attack":f.attack,"actor":f.actor,"target":w.actor,"source":f.source.duplicate(true),"captured":f.captured.duplicate(true),"direction":"","elapsed_ms":0,"layout":ctx.ticket.duplicate(true),"origin":"player" if f.captured.player else "enemy","contact":{"point":Geometry.point(w.point),"origin":Geometry.point(f.position)-Geometry.point(f.direction)},"aim":{"origin":Geometry.point(f.position)-Geometry.point(f.direction),"forward":Geometry.point(f.direction)}}
			_impact_request = w.request
			var settled: Dictionary = core().physical.arrow_contact(self,_impact_request)
			if not current(f.captured.actor.session) or not _flights.has(f.id): return fail("retired_arrow_impact")
			if not settled.ok: return settled
			var released: Dictionary = core().physical.release_target(self,w.request.operation)
			if not released.ok: return released
			_impact_request.clear()
		w.phase = "done"; cue("impact",f)
	return {"ok":true}
func advance(packet: Dictionary) -> Dictionary:
	if not current(packet.get("session","")) or not core().calendar.ordinary_interval_settled(packet) or packet != core()._calendar_current: return fail("stale_arrow_interval")
	if packet == _packet and _step.is_empty(): return {"ok":true}
	if _step.is_empty(): _step = {"packet":packet.duplicate(true),"ids":_flights.keys(),"next":0,"progressed":false}
	elif _step.packet != packet: return fail("unfinished_arrow_interval")
	return _advance()
func _advance() -> Dictionary:
	var packet: Dictionary = _step.packet
	if _flights.is_empty(): _packet = packet; _step.clear(); return {"ok":true}
	var ctx: Dictionary = core().casting.world.context()
	if not ctx.ok: return _recover(ctx)
	while int(_step.next) < _step.ids.size():
		var id: String = _step.ids[_step.next]; var f: Dictionary = _flights[id]
		if f.impact.is_empty() and int(f.born) != int(packet.interval):
			var ns: int = mini(int(packet.elapsed_ns),int(f.remaining_ns))
			var start := Geometry.point(f.position); var end := start+Geometry.point(f.direction)*float(f.policy.speed)*float(ns)/1e9
			var hit: Dictionary = core().casting.world.sweep(ctx,f.actor,start,end,float(f.policy.radius))
			f.position = Geometry.vector(hit.point); f.remaining_ns -= ns
			if hit.hit: f.impact = {"actor":hit.actor,"point":f.position.duplicate(),"phase":"recover","request":{},"living":false,"qualified":false}
		if not f.impact.is_empty():
			var settled := _impact(f,ctx)
			if _step.is_empty(): return fail("retired_arrow_interval")
			if not settled.ok: return _recover(settled)
			_flights.erase(id)
		elif f.remaining_ns <= 0: _flights.erase(id)
		_step.next += 1
	_packet = packet; _step.clear()
	if _hold != 0: core().gates.release(_hold,"physical-arrows"); _hold = 0
	return {"ok":true}
func _recover(r: Dictionary) -> Dictionary:
	if _hold == 0: _hold = core().gates.acquire("physical-arrows",_scope,["simulation","input","save"])
	return r
func retry() -> Dictionary:
	if _step.is_empty(): return fail("no_arrow_recovery")
	if _hold != 0: core().gates.release(_hold,"physical-arrows"); _hold = 0
	return _advance()
func visible_flights() -> Dictionary:
	var result := {}
	for id: String in _flights:
		var f: Dictionary = _flights[id]
		if f.impact.is_empty(): result[id] = {"position":f.position.duplicate(),"direction":f.direction.duplicate(),"visual":f.policy.visual.duplicate()}
	return result
func requires_actor_boundary() -> bool: return not _flights.is_empty() or not _release.is_empty()
func translate_frame(delta: Vector3) -> void:
	for flight: Dictionary in _flights.values():
		flight.position = Geometry.vector(Geometry.point(flight.position)+delta)

func rest_quiet() -> bool: return _flights.is_empty() and _release.is_empty() and _step.is_empty()
func exterior_sweeps(seconds: float) -> Array:
	return flight_demand(_flights,seconds)

func flight_demand(flights: Dictionary, seconds: float) -> Array:
	var result := []
	for f: Dictionary in flights.values():
		result.append({"position":Geometry.point(f.position),"radius":f.policy.radius+f.policy.speed*seconds})
	return result

func crossing_ready() -> bool:
	return _release.is_empty() and _step.is_empty() and _hold == 0 and _flights.values().all(func(f: Dictionary): return f.impact.is_empty())
func leave_geometry(owner: Object, ticket: Dictionary) -> void:
	if owner == core().world.crossing and core().crossing_current(ticket) and crossing_ready(): _flights.clear()
func retire(scope: String) -> void:
	if _scope != scope: return
	if _hold != 0: core().gates.release(_hold,"physical-arrows"); _hold = 0
	_flights.clear(); _release.clear(); _item_request.clear(); _account.clear(); _impact_request.clear(); _step.clear(); _packet.clear(); _scope = ""
	_serial = 0
