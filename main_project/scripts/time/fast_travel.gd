extends RefCounted
## TIME-014/015. A map opening can have one replaceable quote. Only the
## current trip has authority after the gated handoff. Settled trips have
## no durable representation beyond the facts changed in their owners.
signal departed(event: Dictionary)
signal finished(event: Dictionary)
const Route = preload("res://scripts/time/travel_route.gd")
const Calendar = preload("res://scripts/time/calendar.gd")
const Policy = preload("res://scripts/data/travel_policy.gd")
const Fare = preload("res://scripts/econ/travel_fare.gd")
const ID := "fast-travel"
var fare: RefCounted
var _core: WeakRef
var _serial := 0
var _draft := {}
var _work := {}
var _busy := false
var _hold := 0
var _gate := ""

func _init(c: RefCounted) -> void:
	_core = weakref(c)
	fare = Fare.new(c)
	_gate = c.calendar.activity_hold_owner(ID)

func service_binding() -> Dictionary:
	return {"role":"travel","owner":"TIME","provider":self,"lifetime":"session","ready":true,"required":true,"calendar_activity":ID}

func active() -> bool: return not _work.is_empty()
func failed() -> bool: return _work.get("failed",false)
func failure_text() -> String: return _work.text.travel_failed if failed() else ""
func phase() -> String: return _work.get("phase","idle")
func _shell() -> RefCounted: return _core.get_ref().world.crossing.shell()

func _current(scope: String, id: String) -> bool:
	var c: RefCounted = _core.get_ref()
	return _work.get("id")==id and _work.session==scope and scope==c.gates.session and c.gates.safe and not c.busy() and _work.content==c.actors.definitions.content_ticket()

func paying(scope: String, id: String) -> bool: return _busy and phase()=="payment" and _current(scope,id)
func placing(scope: String, id: String) -> bool: return _busy and phase()=="placement" and _current(scope,id)
func exposing(scope: String, id: String) -> bool: return _busy and phase()=="advance" and _current(scope,id)

func completing(request: Dictionary, step: String) -> bool:
	var c: RefCounted = _core.get_ref()
	return _busy and phase()==step and _work.completion==request and _current(request.session,request.id) and c.player_actor==request.actor and request.endpoint==c.calendar.committed_ms(request.session) and c.snapshot().status=="alive" and c.world.playable(request.session)

func calendar_activity_current(request: Dictionary) -> bool:
	return phase()=="advance" and _work.segment==request and _current(_work.session,_work.id)

func calendar_release_current(request: Dictionary) -> bool:
	return calendar_activity_current(request) and not _work.result.is_empty()

func landing(owner: Object, id: String) -> Dictionary:
	if owner!=_core.get_ref().world.crossing or not placing(_work.get("session",""),id): return {}
	return _work.plan.duplicate(true)

func cancel(selection: RefCounted) -> void:
	if not _draft.is_empty() and _draft.selection.get_ref()==selection: _draft = {}

func _blocked(reason: String) -> Dictionary: return {"ok":false,"reason":reason}

func _sample(p: Vector2i) -> Dictionary:
	return _core.get_ref().actors.definitions.point_query("geography.inputs",{"op":"travel","pixel":[p.x,p.y]})

func _build(selection: RefCounted, options: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	var scope: String = c.gates.session
	if c.busy() or not c.gates.ready or not c.gates.safe or not c.world.outdoors(): return _blocked("indoors")
	if c.rest.pending() or c.resource_consequences.active() or c.calendar.pending() or c.saves.pending() or c._save_capture or c.gates.blocked("admission"): return _blocked("movement")
	if _shell().place_map.destinations!=selection or not _shell().place_map.active(): return _blocked("lost")
	var selected: Dictionary = selection.preview()
	if not selected.ok: return _blocked("lost")
	var site: String = selected.site
	var disclosure: Dictionary = c.world.discovery.site(scope,site)
	if disclosure.get("precision")!="exact" or Vector2i(disclosure.pixel[0],disclosure.pixel[1])!=selected.destination.pixel: return _blocked("lost")
	var actor: String = c.player_actor
	var vital: Dictionary = c.actors.vital_projection(scope,actor)
	if not vital.ok or vital.zero_health or vital.zero_fatigue or vital.pending_outcomes>0 or c.snapshot().status!="alive": return _blocked("movement")
	var gear: Dictionary = c.items.equipment.contribution_status(scope,actor)
	if not gear.ok or gear.pending or c.placement.swimming(scope): return _blocked("movement")
	var frame: Dictionary = c.world.spatial.context(scope)
	if not frame.ok or frame.area!="exterior" or not c.world.spatial.current(c.placement): return _blocked("movement")
	var pixel := [int(disclosure.pixel[0]),int(disclosure.pixel[1])]
	if frame.pixel==pixel: return _blocked("same_cell")
	if not c.combat.rest_quiet() or not c.player_combat.rest_quiet() or not c.archery.rest_quiet(): return _blocked("threat")
	if not c.rest.policy.has("safety"): return _blocked("unavailable")
	var threat: Dictionary = c.sensing.rest_threat(scope,actor,c.rest.policy.safety)
	if not threat.ok: return _blocked("unavailable")
	if threat.blocked: return _blocked("threat")
	if not c.casting.rest_quiet() or not c.health_effects.capture_ready() or not c.conditions.capture_ready(): return _blocked("movement")
	var access: Dictionary = c.world.crossing.travel_plan(site,pixel)
	if not access.ok: return access
	var policy: Dictionary = c.climate.policy
	if policy.is_empty() or site in policy.closed: return _blocked("unavailable")
	if options.size()!=2 or not options.get("inn") is bool or not options.get("cautious") is bool: return _blocked("options")
	if not (policy.inn_allowed if options.inn else policy.camp_allowed): return _blocked("options")
	var start := {"id":frame.town if not frame.town.is_empty() else frame.layout,"pixel":Vector2i(frame.pixel[0],frame.pixel[1])}
	var end := {"id":site,"pixel":Vector2i(disclosure.pixel[0],disclosure.pixel[1])}
	var content: int = c.actors.definitions.content_ticket()
	var route := Route.calculate(start,end,options,policy,_sample,content)
	if not route.ok: return route
	var now: int = c.calendar.committed_ms(scope)
	if route.duration_ms<=0 or now<0 or route.duration_ms>Calendar.MAX-now: return _blocked("overflow")
	if not c.timed_effects.before_activity(route.duration_ms).ok: return _blocked("movement")
	var waived := {}
	var orders := {}
	if options.inn:
		var lodging: Dictionary = c.factions.membership.benefits.travel(scope,route.segments)
		if not lodging.ok: return _blocked("tender")
		waived = lodging.waived
		if not waived.is_empty(): orders = {"sources":lodging.sources,"regions":waived}
	var line := Fare.price(route.segments,options.inn,int(policy.inn),waived)
	if not line.ok: return _blocked("overflow")
	var price: Dictionary = fare.terms(scope,actor,line)
	if not price.ok: return _blocked("tender")
	var known: Dictionary = c.conditions.disclosed_effects(scope,actor)
	if known.is_empty(): return _blocked("movement")
	var risks := []
	for row: Dictionary in known.groups: risks.append([row.id,row.label])
	var traits: Dictionary = c.timed_effects.career.travel_risks()
	if traits.vampire and c.climate.view.daylight: return _blocked("sunlight")
	# This switch only adds informed consent. MAGIC still receives every
	# leg's exposure context, regardless of the forecast or the answer.
	if traits.sun and _shell().place_map.settings.trip_sun_warning and _sunlight(route,now,policy):
		risks.append(["sun"])
	return {"ok":true,"session":scope,"actor":actor,"content":content,"origin":c.world.spatial.point(),
		"frame":frame.generation,"serial":c.placement.placement_serial(),"start":now,"plan":access,
		"equipment":gear.revision,"capabilities":traits,
		"site":site,"route":route,"orders":orders,"price":price,"risks":risks,"pools":policy.recovery if options.cautious else []}

func leg_hours(timestamp: int) -> Array:
	if phase()!="advance" or not _work.has("index"): return []
	var leg: Dictionary = _work.route.segments[_work.index]
	return _hours(timestamp,leg.region,_core.get_ref().climate.policy)

func _hours(timestamp: int, region: String, policy: Dictionary) -> Array:
	var calendar: RefCounted = _core.get_ref().calendar
	return Policy.hours(policy,region,Calendar.context(timestamp,calendar._policy).season)

func _sunlight(route: Dictionary, start: int, policy: Dictionary) -> bool:
	for leg: Dictionary in route.segments:
		if leg.get("sheltered",false): continue
		var at: int = start+leg.offset_ms
		var end: int = at+leg.minutes*60000
		while at<end:
			var hours := _hours(at,leg.region,policy)
			var midnight := at-at%Calendar.DAY
			if at%Calendar.DAY<int(hours[1])*3600000 and end-midnight>=int(hours[0])*3600000: return true
			at += mini(end-at,Calendar.DAY-at%Calendar.DAY)
	return false

func quote(selection: RefCounted, options: Dictionary) -> Dictionary:
	if _busy or active(): return _blocked("movement")
	_draft = {}
	_busy = true
	var terms := _build(selection,options.duplicate())
	_busy = false
	if not terms.ok: return terms
	_serial += 1
	_draft = {"selection":weakref(selection),"terms":terms,"revision":_serial}
	var p: Dictionary = terms.price
	return {"ok":true,"revision":_serial,"site":terms.site,"minutes":terms.route.minutes,"wait":terms.route.wait,
		"tender":p.tender,"slots":p.slots,"rate":p.rate,"waived":p.waived,"funds":p.funds,"gold":p.gold,
		"warning":not terms.risks.is_empty(),"sun":["sun"] in terms.risks,
		"ill":terms.risks.any(func(row): return row.size()==2)}

func _admitted(selection: RefCounted) -> bool:
	var c: RefCounted = _core.get_ref()
	var shell := _shell()
	var map: Control = shell.place_map
	if not map.active() or map.destinations!=selection or map.dialog.kind!="preview": return false
	var layers: Array = shell.windows.layers()
	if layers.size()!=2 or layers[0].id!=map.layer or layers[1].id!=map.dialog.layer: return false
	var tokens := {_gate:_hold}
	for layer: Dictionary in layers: tokens[layer.id] = layer.token
	for channel in ["simulation","input","save"]:
		if c.gates.blocked_except_scoped(channel,tokens.keys(),map.scope,tokens): return false
	return true

func countdown_ready(selection: RefCounted) -> bool:
	return not active() and not _busy and _admitted(selection)

func _check(selection: RefCounted, revision: int, consent: bool) -> Dictionary:
	if _draft.get("revision")!=revision or _draft.selection.get_ref()!=selection: return _blocked("changed")
	var accepted: Dictionary = _draft.terms
	if not _admitted(selection): return _blocked("movement")
	var fresh := _build(selection,accepted.route.options)
	if not fresh.ok: return fresh
	if not _admitted(selection) or _draft.get("revision")!=revision or not _same_terms(accepted,fresh):
		return _blocked("changed")
	if not fresh.risks.is_empty() and not consent: return _blocked("warning")
	if not fresh.price.covered: return _blocked("funds")
	return fresh

## Read-only admission before animating. Leave the accepted draft untouched
## and let live menus continue. Only begin may flush movement and pay.
func preflight(selection: RefCounted, revision: int, consent: bool) -> Dictionary:
	if _busy or active(): return _blocked("changed")
	_busy = true
	var fresh := _check(selection,revision,consent)
	_busy = false
	return {"ok":true} if fresh.ok else fresh

func begin(selection: RefCounted, revision: int, consent: bool) -> Dictionary:
	if _busy or active() or _draft.get("revision")!=revision or _draft.selection.get_ref()!=selection: return _blocked("changed")
	if not _admitted(selection): return _blocked("movement")
	var c: RefCounted = _core.get_ref()
	var scope: String = _draft.terms.session
	_busy = true
	_hold = c.gates.acquire(_gate,scope,["simulation","input","hud","save","suspend_menu_audio","music"])
	var fresh := _check(selection,revision,consent)
	if fresh.ok and not _shell().ground.crossing_ready(scope):
		# Settle only already-performed movement, then recheck any CHAR
		# consequences before the payer or the advance can be authorized.
		if not _shell().ground.retry_activity().ok or not _shell().ground.crossing_ready(scope):
			fresh = _blocked("movement")
		else:
			fresh = _check(selection,revision,consent)
	if not fresh.ok:
		_release()
		_busy = false
		return fresh
	_draft = {}
	_work = fresh
	# Consent and admission are settled. Remaining owners need the accepted
	# timeline, payment, landing and completion inputs only.
	for key in ["ok","frame","serial","equipment","capabilities","risks","orders"]: _work.erase(key)
	_work.route = {"segments":fresh.route.segments,"duration_ms":fresh.route.duration_ms,"minutes":fresh.route.minutes}
	var map: Control = _shell().place_map
	var words := {"travel_failed":map.text.travel_failed,"interrupted":map.text.interrupted}
	if map.settings.trip_progress:
		for key in ["departing","travelling","preparing"]: words[key] = map.text[key]
		words.ink = map.settings.colors.ink
	_work.merge({"id":"trip-"+str(revision),"phase":"payment","index":0,"segment":{},"result":{},
		"elapsed":0,"interrupted":false,"text":words,"failed":false})
	var payment: Dictionary = fare.settle(self,_work.session,_work.id,_work.price)
	if not payment.ok and not payment.get("committed",false):
		_work = {}
		_release()
		_busy = false
		c.diagnostic.emit("Travel fare refused: "+str(payment.get("reason",payment.get("kind",""))))
		return _blocked("tender")
	var id: String = _work.id
	var shell := _shell()
	shell.begin_crossing()
	shell.place_map.close()
	shell.cover_travel(true)
	if words.has("departing"): shell.travel_progress(words.departing,words.ink)
	if payment.ok: _depart()
	else: _fail("payment")
	_busy = false
	return {"ok":true,"id":id}

func _same_terms(accepted: Dictionary, fresh: Dictionary) -> bool:
	# A live menu displays duration. The clock keeps moving while the player
	# reads it. Recompute the route and all risks at the actual departure.
	if fresh.start!=accepted.start and _shell().windows.no_ui_pause and fresh.start>accepted.start:
		return accepted.merged({"start":fresh.start},true)==fresh
	return accepted==fresh

func _depart() -> void:
	_work.phase = "advance"
	departed.emit({"session":_work.session,"id":_work.id,"start":_work.start,"duration":_work.route.duration_ms,"gold":_work.price.gold})
	_work.erase("price")

func projection() -> Dictionary:
	if not active(): return {}
	return {"session":_work.session,"id":_work.id,"phase":phase(),"elapsed":_work.elapsed,"duration":_work.route.duration_ms,"failed":failed()}

func _paused() -> bool:
	var c: RefCounted = _core.get_ref()
	if c.calendar.pending():
		var check: Dictionary = c.calendar.activity_suspension(self,_work.segment)
		return not check.ok or check.suspended
	var tokens := {_gate:_hold}
	if phase()=="placement" and not c._crossing.is_empty(): tokens[c._crossing.id] = c._crossing_hold
	return c.gates.blocked_except_scoped("simulation",tokens.keys(),_work.session,tokens)

func advance(delta: float) -> void:
	if not active() or failed() or _busy or not _current(_work.session,_work.id): return
	var c: RefCounted = _core.get_ref()
	if c.snapshot().status=="dead" and not c.calendar.pending():
		_finish("death")
		return
	if _paused(): return
	_busy = true
	match phase():
		"payment":
			if fare.settle(self,_work.session,_work.id,_work.price).ok: _depart()
			else: _fail("payment")
		"advance": _advance()
		"destination": _destination()
		"placement": _place()
		"presentation": _present()
		"refill":
			if c.actors.rest.arrive(self,_work.completion).ok: _work.phase = "checkpoint"
			else: _fail("refill")
		"checkpoint":
			if c.actors.advancement.travel_checkpoint(self,_work.completion).get("kind")=="completed": _reveal()
			else: _fail("checkpoint")
		"fade":
			if not c.world.playable(_work.session): _fail("fade")
			else:
				_work.fade = minf(0.5,_work.fade+delta)
				_shell()._arrival_cover.color.a = 1.0-_work.fade/0.5
				if _work.fade>=0.5: _finish("interrupted" if _work.interrupted else "arrived")
	_busy = false

## At most one region/day slice per physics pass, with TIME's independent
## due-work budget inside it. The cursor advances only after owner release.
func _advance() -> void:
	var c: RefCounted = _core.get_ref()
	var clock: RefCounted = c.calendar
	var leg: Dictionary = _work.route.segments[_work.index]
	if _work.segment.is_empty():
		var now: int = clock.committed_ms(_work.session)
		var end: int = _work.start+leg.offset_ms+leg.minutes*60000
		var duration := mini(end-now,Calendar.DAY-now%Calendar.DAY)
		var hours := _hours(now,leg.region,c.climate.policy)
		if duration<=0 or not c.timed_effects.career.route_context(self,_work.id,hours,leg.get("sheltered",false)).ok: return _fail("exposure")
		_work.segment = {"session":_work.session,"owner":ID,"operation":_work.id+"-"+str(_work.elapsed),
			"context":"overland","reason":"travel","duration_ms":duration,"start":now,"endpoint":now+duration}
	if _work.result.is_empty():
		var result: Dictionary
		if clock.pending():
			if clock.scheduler.operation.failed: result = clock.scheduler.recover(self,clock.scheduler.ticket())
			else: result = clock.continue_pending(self,clock.scheduler.ticket())
		else: result = c.advance_calendar_request(self,_work.segment)
		_work.elapsed = clock.committed_ms(_work.session)-_work.start
		if _work.text.has("travelling"):
			_shell().travel_progress(_work.text.travelling.format({"minutes":_work.elapsed/60000,"total":_work.route.minutes}),_work.text.ink)
		if result.get("kind")=="pending-budget": return
		if not result.ok: return _fail(result.get("reason","clock"))
		_work.result = result
	if not clock.release_activity(self,_work.segment).ok: return _fail("release")
	var interrupted: bool = _work.result.kind=="interrupted"
	_work.segment = {}
	_work.result = {}
	if c.snapshot().status=="dead": return _finish("death")
	if interrupted:
		_work.interrupted = true
		_work.plan = c.world.crossing.interrupted_plan(leg.pixel,_work.origin)
	elif _work.elapsed==leg.offset_ms+leg.minutes*60000:
		_work.route.segments[_work.index] = null
		_work.index += 1
	if interrupted or _work.index==_work.route.segments.size():
		_work.route.erase("segments")
		for key in ["index","origin","segment","result"]: _work.erase(key)
		_work.phase = "destination"
		_destination()

func _destination() -> void:
	var c: RefCounted = _core.get_ref()
	if c.quests.book.settle_one(c.calendar.committed_ms(_work.session)):
		_work.phase = "placement"
		if _work.text.has("preparing"): _shell().travel_progress(_work.text.preparing,_work.text.ink)

func _place() -> void:
	var c: RefCounted = _core.get_ref()
	var result: Dictionary = c.world.crossing.land_trip(self,_work.id)
	if not result.ok: return _fail(result.get("reason","placement"))
	if result.get("kind")=="pending": return
	_work.phase = "presentation"
	_work.erase("plan")
	_work.placement = result

func _present() -> void:
	var c: RefCounted = _core.get_ref()
	if not c.world.playable(_work.session) or not _shell().travel_arrival(_work.session): return _fail("presentation")
	if not c.timed_effects.career.refresh_environment().ok: return _fail("effects")
	if _work.interrupted: return _reveal()
	_work.completion = {"session":_work.session,"actor":_work.actor,"id":_work.id,"pools":_work.pools,
		"endpoint":c.calendar.committed_ms(_work.session)}
	_work.phase = "checkpoint" if _work.pools.is_empty() else "refill"

func _reveal() -> void:
	for key in ["completion","pools"]: _work.erase(key)
	_work.phase = "fade"
	_work.fade = 0.0
	_shell().clear_travel_progress()

func _fail(reason: String) -> void:
	_work.failed = true
	_core.get_ref().diagnostic.emit("Travel "+phase()+": "+reason)
	_shell()._arrival_cover.color = Color.BLACK
	_shell().clear_travel_progress()
	_shell().cover_travel(false)
	_shell().recovery.synchronize()

func retry(owner: Object, id: String) -> bool:
	if _busy or not failed() or not _current(_work.session,id) or owner!=_shell().recovery: return false
	_work.failed = false
	_shell().cover_travel(true)
	if _work.text.has("preparing") and phase()!="fade":
		var value: String = _work.text.preparing
		if phase()=="payment": value = _work.text.departing
		elif phase()=="advance": value = _work.text.travelling.format({"minutes":_work.elapsed/60000,"total":_work.route.minutes})
		_shell().travel_progress(value,_work.text.ink)
	return true

func _release() -> void:
	var token := _hold
	_hold = 0
	if token!=0: _core.get_ref().gates.release(token,_gate)

func _finish(kind: String) -> void:
	var result := {"session":_work.session,"id":_work.id,"kind":kind,"elapsed":_work.elapsed,"placement":_work.get("placement",{})}
	if kind=="arrived": result.site = _work.site
	var text: String = _work.text.interrupted if kind=="interrupted" else ""
	_work = {}
	_shell().end_crossing(text)
	finished.emit(result)
	_release()

func retire(_scope: String) -> void:
	_draft = {}
	fare.retire()
	if active(): _shell().end_crossing("")
	_work = {}
	_release()
