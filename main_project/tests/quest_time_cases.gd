extends RefCounted
const Cases = preload("res://tests/quest_execution_cases.gd")
const Runtime = Cases.Runtime
const PACK := Cases.PACK
var c: RefCounted
var r: RefCounted
var scope: String
var ticket := {}
var origin := 0
var ends := []
var serial := 0
var peak_us := 0
var recovery_us := 0

class ClosingOwners:
	extends "res://tests/quest_execution_cases.gd".LaterOwners
	var steps := []
	var lost := true
	var stale := false
	func supports(id: String) -> bool: return id in ["cleanup-site","cleanup-item"] or super.supports(id)
	func can_reconcile(work: Dictionary) -> bool: return work.phase=="cleanup" or super.can_reconcile(work)
	func compatible_cleanup(work: Dictionary) -> bool:
		return work.step==1 and steps==["cleanup-1/0","cleanup-1/1"] and work.kind=="uncertain"
	func cleanup(op: Dictionary,reconcile: bool) -> Dictionary:
		if stale: return {"id":"cleanup-1/0","session":op.session,"kind":"committed"}
		if reconcile:
			return {"id":op.id,"session":op.session,"kind":"committed" if op.id in steps else "uncertain"}
		steps.append(op.id)
		if lost and op.owner=="site":
			lost = false
			return {"kind":"uncertain"}
		return {"id":op.id,"session":op.session,"kind":"committed"}

class LostDelivery:
	extends "res://scripts/magic/timed_calendar.gd"
	var calls := 0
	var releases := 0
	func apply_due(p: Dictionary) -> Dictionary:
		var result := super.apply_due(p)
		calls += 1
		return {} if calls==1 else result
	func release_due(p: Dictionary) -> Dictionary:
		releases += 1
		if releases==1: return {"ok":false}
		return super.release_due(p)

func quest_started(_event: Dictionary) -> bool: return true
func quest_ended(event: Dictionary) -> bool:
	ends.append(event)
	return false

func _bind(core: RefCounted) -> void:
	c = core
	r = c.quests
	scope = c.gates.session

func _start(a,id: String) -> int:
	var seq: int = r._sequence+1
	var req := Cases.request(c,seq,PACK+id,"",0)
	var result: Dictionary = r.start(c.provider,req)
	a.check("admit "+id,"committed",result.get("kind"))
	if result.ok: a.check("ack "+id,true,r.acknowledge(c.provider,scope,seq))
	return result.get("instance",0)

func start_activity(h) -> bool:
	_bind(h.core)
	origin = c.calendar.committed_ms(scope)
	r.measure(c.provider,scope,true)
	var id := _start(h,"crossing")
	h.observations.timer_setup = [id,origin,r.book.earliest,c.calendar._continuous_effects,c.calendar.scheduler.order]
	h.check("timers under sole qualified provider",true,id==1 and c.calendar._continuous_effects and c.calendar.scheduler.order==["magic-timed"] and r.book.earliest==origin+600000 and r.deadlines(id).is_empty())
	return h.result().ok

func finish_activity(h,stopped: bool) -> void:
	var state: Dictionary = r.view(1)
	var probe: Dictionary = r.measure(c.provider,scope,false)
	h.observations.quest_elapsed = [origin,state,probe]
	h.check("ordered expiry under activity",[1] if stopped else [1,1],probe.expired)
	if not h.result().ok: return
	h.check("real cutoff",true,state.clocks.first.status=="expired" and state.clocks.first.due==origin+600000)
	h.check("exact mutation without synthetic pass",true,state.tasks.first.run==1 and state.locals.late and not state.tasks.first.on)
	h.check("later clock", "running" if stopped else "expired",state.clocks.second.status)
	if stopped:
		h.check("actual unspent tail",true,state.clocks.second.due-r.now()>0 and state.clocks.second.due-r.now()<=900000)
	var usual: Array = probe.occurrences.filter(func(row):return row[1]=="usual")
	h.check("no leg or paced catch-up",true,usual.size()<=2 and not usual.is_empty())
	var minutes: Array = probe.occurrences.map(func(row): return (row[2]-origin)/60000)
	var ordered := minutes.duplicate()
	ordered.sort()
	h.check("chronological activity writes",ordered,minutes)

func calendar_activity_current(request: Dictionary) -> bool: return request==ticket

func _jump(a,ms: int,fault := false,actual := -1) -> bool:
	var clock: RefCounted = c.calendar
	serial += 1
	ticket = {"session":scope,"owner":"controlled-jail","operation":"sentence-"+str(serial),"duration_ms":ms,"reason":"jail"}
	var before: int = r.now()
	var fraction: int = clock.query().fraction
	var started := Time.get_ticks_usec()
	var result: Dictionary = c.advance_calendar_request(self,ticket)
	peak_us = maxi(peak_us,Time.get_ticks_usec()-started)
	var passes := 1
	var failures := 0
	while clock.pending() and passes<300:
		if not result.ok:
			failures += 1
			if not fault or failures>2: break
		var pass_id: Dictionary = clock.scheduler.ticket()
		var retry: bool = not result.ok
		var tick := Time.get_ticks_usec()
		result = clock.continue_pending(self,pass_id)
		var elapsed := Time.get_ticks_usec()-tick
		peak_us = maxi(peak_us,elapsed)
		if retry: recovery_us += elapsed
		if clock.continue_pending(self,pass_id)!=result:
			a.check("duplicate pass",result,clock.continue_pending(self,pass_id))
			return false
		passes += 1
	a.observations.jumps.append([ms,passes,failures,Time.get_ticks_usec()-started,result])
	var kind := "completed" if actual<0 else "interrupted"
	a.check("settled "+str(serial),true,result.get("kind")==kind and r.now()==before+(ms if actual<0 else actual) and clock.query().fraction==fraction and failures==(2 if fault else 0))
	if not a.result().ok: return false
	a.check("duplicate and release "+str(serial),true,c.advance_calendar_request(self,ticket)==result and clock.release_activity(self,ticket).ok)
	return a.result().ok

func _closing(a) -> void:
	for failure in ["before","after"]:
		var port := ClosingOwners.new(c)
		port.failure = failure
		var runner := Runtime.new(c,port)
		var req := Cases.request(c,1,PACK+"closing")
		a.check("authorized closing",true,runner.start(c.provider,req).ok and runner.acknowledge(c.provider,scope,1))
		if not a.result().ok: return
		runner._tick()
		var state := runner.view(1)
		a.check("technical suspension "+failure,true,not state.closing.is_empty() and not state.fault.is_empty() and port.grants==1 and not runner.release(c.provider,scope,1) and not runner.abandon(c.provider,scope,1,"cancel"))
		if not a.result().ok: return
		runner._tick()
		var action := "retry" if failure=="before" else "check"
		if failure=="before":
			var incomplete := runner.snapshot()
			incomplete.active[0].state.tasks.settle.receipts.clear()
			incomplete.active[0].state.tasks.settle.done.clear()
			incomplete.erase("coherence")
			incomplete.coherence = Runtime.Reconstruction.Hash.digest(incomplete)
			var mismatch := Runtime.new(c,port)
			a.check("required closing prefix cannot disappear",true,not mismatch.restore(c.provider,scope,incomplete) and mismatch.scope.is_empty())
		var old := runner.episodes.control(1)
		port.unknown = true
		a.check("accept one attempt "+failure,true,runner.retry(c.provider,old,action) and not runner.retry(c.provider,old,action))
		runner._tick()
		a.check("failed attempt stays suspended "+failure,true,runner.recovery(1).episode==state.fault.episode and port.grants==1 and port.messages==0 and runner.episodes.notices==[1] and not runner.retry(c.provider,old,action))
		port.unknown = false
		var fresh := Runtime.new(c,port)
		a.check("recover closing "+failure,true,fresh.restore(c.provider,scope,runner.snapshot()) and fresh.observe(c.provider,scope,self))
		if not a.result().ok: return
		port.failure = ""
		a.check("outstanding command",true,fresh.retry(c.provider,fresh.episodes.control(1),action))
		fresh._tick()
		a.check("last prompt pending",true,port.messages==1 and fresh.outcome(1).is_empty() and port.grants==1)
		fresh._tick()
		var record := fresh.outcome(1)
		var after := Runtime.new(c,port)
		a.check("postcommit tombstone "+failure,true,record.get("status")=="success" and record.journal==["1"] and fresh._cleanup.has(1) and fresh.view(1).is_empty() and after.restore(c.provider,scope,fresh.snapshot()))
		if not a.result().ok: return
		var forged := fresh.snapshot()
		forged.cleanup["1"].step = 0
		forged.erase("coherence")
		forged.coherence = Runtime.Reconstruction.Hash.digest(forged)
		var invalid := Runtime.new(c,port)
		a.check("cleanup step bound",true,not invalid.restore(c.provider,scope,forged) and not invalid.capture_blocked())
		var site := after.episodes.control(1)
		port.stale = true
		a.check("stale item reply cannot settle site",true,after.retry(c.provider,site,"check") and after.recovery(1).operation=="cleanup-1/1" and after.outcome(1)==record and not after.retry(c.provider,site,"check"))
		port.stale = false
		a.check("cleanup only "+failure,true,after.retry(c.provider,after.episodes.control(1),"check") and after._cleanup.is_empty() and port.steps==["cleanup-1/0","cleanup-1/1"] and after.outcome(1)==record and port.grants==1 and port.held.is_empty())
		req.sequence = 2
		a.check("one time remains consumed","consumed",after.start(c.provider,req).kind)
	a.check("observer failure cannot roll back",2,ends.size())

class MissingCleanup:
	extends "res://scripts/quest/execution_ports.gd"
	func supports(id: String) -> bool: return id!="cleanup-item" and super.supports(id)

func exercise(a,play) -> void:
	_bind(play.core)
	a.observations.jumps = []
	a.check("real scheduler",true,c.calendar._continuous_effects and c.calendar.scheduler.order==["magic-timed"] and r.book.session==scope)
	a.check("absent cleanup denied","unavailable_cleanup",Runtime.new(c,MissingCleanup.new(c)).capability(c.provider,scope,PACK+"closing").get("kind"))
	if not a.result().ok: return
	_closing(a)
	if a.result().ok: _child_gate(a)
	if not a.result().ok: return
	var clock: RefCounted = c.calendar
	clock._activities["controlled-jail"] = weakref(self)
	a.check("scoped quest stream",true,c.randomness.source(scope,r,"quest").ok and not c.randomness.source(scope,self,"quest").ok)
	var prior: Dictionary = c.randomness.snapshot()
	var route := _start(a,"route")
	if not a.result().ok: return
	var before: Dictionary = c.randomness.snapshot()
	a.check("fresh run draws",prior.sources.quest.logical_count+1,before.sources.quest.logical_count)
	var image: Dictionary = r.snapshot()
	var clocks: Dictionary = r.view(route).clocks
	a.observations.route = clocks
	var fresh := Runtime.new(c)
	var forged := image.duplicate(true)
	forged.active[0].state.clocks.random.due = r.now()
	forged.erase("coherence")
	forged.coherence = Runtime.Reconstruction.Hash.digest(forged)
	a.check("expired proposal cannot reopen",true,not fresh.restore(c.provider,scope,forged) and fresh.book.exact.is_empty())
	a.check("reconstruct without route refresh or draw",true,fresh.restore(c.provider,scope,image) and fresh.view(route).clocks==clocks and before==c.randomness.snapshot())
	a.check("retire route",true,r.release(c.provider,scope,route) and r.book.exact.is_empty())
	if not a.result().ok: return
	var window := _start(a,"window")
	var id := _start(a,"hourglass")
	if not a.result().ok: return
	var q: RefCounted = r._instances[id]
	var due: int = r.view(id).clocks.sand.due
	a.check("no extension",true,r.book.change(q,"sand","start",r.now()) and r.book.earliest==due)
	a.check("stop",true,r.book.change(q,"sand","stop",r.now()) and r.book.exact.is_empty())
	if not _jump(a,120000): return
	r._tick()
	a.check("skipped daily window makes no visit",true,not r.view(window).locals.visited and r.release(c.provider,scope,window))
	a.check("stopped remainder",true,r.deadlines(id)[0].remaining==60000 and r.restore(c.provider,scope,r.snapshot()))
	q = r._instances[id]
	a.check("resume",true,r.book.change(q,"sand","start",r.now()) and r.book.earliest==due+120000)
	if not _jump(a,59999): return
	a.check("before cutoff",1,r.deadlines(id)[0].remaining)
	var original: RefCounted = c.timed_effects.calendar_facade
	var lost := LostDelivery.new(c.timed_effects)
	c.timed_effects.calendar_facade = lost
	clock.scheduler.budget = 1
	var ok := _jump(a,1,true)
	c.timed_effects.calendar_facade = original
	if not ok: return
	a.check("reconcile and release once",true,lost.calls==1 and lost.releases==2 and lost._route.is_empty() and r.deadlines(id)[0].status=="expired")
	if not _jump(a,1): return
	a.check("no reopening after cutoff",true,not r.book.change(r._instances[id],"sand","start",r.now()))
	r._tick()
	a.check("authored terminal",true,r.outcome(id).get("status")=="failure" and r.view(id).is_empty())
	if not a.result().ok: return
	origin = r.now()
	var active := _start(a,"crossing")
	r.measure(c.provider,scope,true)
	if not _jump(a,2400000): return
	var probe: Dictionary = r.measure(c.provider,scope,false)
	a.observations.calendar = probe
	a.check("merged occurrence order",[10,20,30,40,40,40],probe.occurrences.map(func(row): return (row[2]-origin)/60000))
	for key in ["usual","scarce","replay"]:
		var rows: Array = probe.occurrences.filter(func(row): return row[1]==key).map(func(row): return (row[2]-origin)/60000)
		a.check("destination "+key,{"usual":[30,40],"scarce":[40],"replay":[10,20,40]}[key],rows)
	var rebuilt := Runtime.new(c)
	a.check("restore processed recurrence",true,rebuilt.restore(c.provider,scope,r.snapshot()) and rebuilt.view(active)==r.view(active) and rebuilt.book.next_repeat==origin+3000000)
	if not a.result().ok: return
	clock.scheduler.budget = 64
	if not _jump(a,86400000*30): return
	r._tick()
	a.check("sparse jump expiry",true,r.outcome(active).get("status")=="failure")
	var p := _start(a,"parent")
	var other := _start(a,"parent")
	r._tick()
	a.check("pending links restored",true,r.restore(c.provider,scope,r.snapshot()))
	r._tick()
	a.check("specific child",true,r.view(p).links.values()[0].child==other+1 and r.view(other).links.values()[0].child==other+2)
	a.check("owed results restored",true,r.restore(c.provider,scope,r.snapshot()))
	r._tick()
	a.check("two continuations, no duplicate children",true,r.outcome(p).get("status")=="success" and r.outcome(other).get("status")=="success" and r._parents.is_empty() and r._serial==other+2 and r.capture_blocked())
	if not a.result().ok: return
	var changed := _start(a,"change")
	if not a.result().ok or not _jump(a,120000): return
	var row: Dictionary = r.view(changed)
	a.check("replan after mutation and exclude prior interval",true,row.clocks.later.status=="stopped" and row.clocks.later.remaining==60000 and row.clocks.added.due-r.now()==60000)
	if not a.result().ok: return
	_overdue(a)
	if a.result().ok: _hand_in(a)
	if a.result().ok: _parent_end(a)
	if a.result().ok: _interrupt(a)
	clock._activities.erase("controlled-jail")

class ChildGate:
	extends "res://scripts/quest/execution_ports.gd"
	var unavailable := true
	var suspended := true
	var refuse := false
	func disposition(_id: int) -> bool: return not refuse
	func context(request: Dictionary, policy: Dictionary, now: int) -> String:
		if unavailable and request.definition==PACK+"child": return "unavailable_context"
		return super.context(request,policy,now)
	func update_resources(state: Dictionary, _model: Dictionary) -> bool:
		return not suspended or state.definition not in [PACK+"watching",PACK+"child",PACK+"protected",PACK+"retire"]

func _child_gate(a) -> void:
	var gate := ChildGate.new(c)
	var runner := Runtime.new(c,gate)
	var req := Cases.request(c,1,PACK+"parent","",0)
	a.check("gate parent",true,runner.start(c.provider,req).ok and runner.acknowledge(c.provider,scope,1))
	if not a.result().ok: return
	runner._tick()
	runner._tick()
	var state := runner.view(1)
	a.check("activation failed without narrative result",true,state.fault.get("kind")=="activation_failed" and not state.locals.no and not state.locals.missing and runner._serial==1)
	if not a.result().ok: return
	var fresh := Runtime.new(c,gate)
	gate.unavailable = false
	a.check("recover owed activation",true,fresh.restore(c.provider,scope,runner.snapshot()) and fresh.retry(c.provider,fresh.episodes.control(1),"retry"))
	if not a.result().ok: return
	fresh._tick()
	fresh._tick()
	a.check("child fault preserves specific wait",true,fresh.view(2).fault.get("kind")=="resource_unavailable" and fresh.view(1).links.get(state.fault.operation,{}).get("child")==2 and fresh.outcome(1).is_empty())
	if not a.result().ok: return
	var prior := fresh.episodes.control(2)
	a.check("stable resource target",true,prior.operation=="resources-2" and fresh.retry(c.provider,prior,"retry"))
	fresh._tick()
	a.check("same episode, different attempt",true,not fresh.retry(c.provider,prior,"retry") and fresh.recovery(2).episode==prior.episode)
	gate.suspended = false
	a.check("retry only the child",true,fresh.retry(c.provider,fresh.episodes.control(2),"retry"))
	fresh._tick()
	fresh._tick()
	fresh._tick()
	a.check("one recovered continuation",true,fresh._serial==2 and fresh.outcome(1).get("status")=="success" and fresh.outcome(2).get("status")=="success" and fresh._parents.is_empty())

	# Another linked child stays active after the first successful read.
	var later := Runtime.new(c,gate)
	gate.suspended = true
	a.check("start longer wait",true,later.start(c.provider,Cases.request(c,1,PACK+"watch","",0)).ok and later.acknowledge(c.provider,scope,1))
	if not a.result().ok: return
	later._tick()
	later._tick()
	var first := later.episodes.control(2)
	gate.suspended = false
	a.check("child read recovers",true,later.retry(c.provider,first,"retry"))
	later._tick()
	gate.suspended = true
	later._tick()
	a.check("later child episode refuses original action",true,later.recovery(2).get("episode",0)>first.episode and not later.retry(c.provider,first,"retry") and later._parents.has(2))
	var ordinary := Runtime.new(c,gate)
	gate.suspended = true
	for id in ["retire","protected"]:
		var seq: int = ordinary._sequence+1
		a.check("start "+id,true,ordinary.start(c.provider,Cases.request(c,seq,PACK+id,"",0)).ok and ordinary.acknowledge(c.provider,scope,seq))
	if not a.result().ok: return
	ordinary._tick()
	var control := ordinary.episodes.control(1)
	a.check("authorization from declaration",true,"abandon" in ordinary.episodes.actions(1) and not ordinary.retry(c.provider,ordinary.episodes.control(2),"abandon"))
	gate.refuse = true
	a.check("disposition changed",false,ordinary.retry(c.provider,control,"abandon"))
	gate.refuse = false
	a.check("explicit ordinary abandonment",true,ordinary.retry(c.provider,control,"abandon"))
	gate.suspended = false
	ordinary._tick()
	a.check("abandoned once protected still suspended",true,ordinary.outcome(1).get("status")=="abandoned" and ordinary.recovery(2).get("kind")=="resource_unavailable" and not ordinary.retry(c.provider,control,"abandon"))

func _parent_end(a) -> void:
	for id in ["continue","cancel","refused"]:
		var parent := _start(a,id)
		if not a.result().ok: return
		r._tick()
		r._tick()
		var child: int = r.view(parent).links.values()[0].child
		a.check("parent ends first "+id,true,r.abandon(c.provider,scope,parent,"leave"))
		r._tick()
		r._tick()
		if id=="refused":
			var guard: Dictionary = r.episodes.control(parent)
			a.check("retry refused cancellation",true,r.retry(c.provider,guard,"retry"))
			r._tick()
			a.check("refusal still suspended",true,r.recovery(parent).get("episode")==guard.episode and not r.retry(c.provider,guard,"retry"))
			a.check("protected refusal retains wait",true,r.view(parent).fault.get("kind")=="cancel_refused" and r._parents.has(child) and r.outcome(child).is_empty())
		else:
			a.check("authored child policy "+id,true,r.outcome(parent).get("status")=="abandoned" and not r._parents.has(child) and (r.outcome(child).get("status")=="abandoned" if id=="cancel" else not r.view(child).is_empty()))
		if not a.result().ok: return
	var parent := _start(a,"consumed")
	r._tick()
	r._tick()
	r._tick()
	a.check("authored child failure",true,r.view(parent).locals.no and not r.view(parent).locals.unavailable)
	var second := _start(a,"consumed")
	r._tick()
	a.check("unavailable one-time",true,r.view(second).locals.unavailable and not r.view(second).locals.no and r._pending.is_empty())

func _overdue(a) -> void:
	var live: RefCounted = r.ports
	var port := Delayed.new(c)
	port.shell = live.shell
	r.ports = port
	var id := _start(a,"overdue")
	if not a.result().ok: return
	if not _jump(a,60000): return
	r._tick()
	var old: Dictionary = r.episodes.control(id)
	a.check("failed required deadline",true,old.get("operation")=="quest-%d/first/1/0"%id and port.calls==1)
	if not a.result().ok or not _jump(a,300000): return
	r._tick()
	var s: Dictionary = r.view(id)
	a.check("two expiries and recurring writes await recovery",true,s.tasks.second.on and s.tasks.third.on and s.tasks.bell.run==0 and not s.locals.finished and port.calls==1)
	if not a.result().ok: return
	var saved: Dictionary = r.snapshot()
	a.check("restore deadline work",true,r.restore(c.provider,scope,saved) and not r.retry(c.provider,old,"retry") and r.retry(c.provider,r.episodes.control(id),"retry"))
	if not a.result().ok: return
	r._tick()
	r._tick()
	s = r.view(id)
	a.check("ordered overdue tasks only",true,s.locals.finished and s.locals.rang and s.tasks.bell.run==3 and s.tasks.first.run==1 and s.tasks.second.run==1 and s.tasks.third.run==1 and port.calls==2 and s.deferred.is_empty() and s.fault.is_empty())
	if not a.result().ok or not _jump(a,60000): return
	r._tick()
	a.check("release reconciled work",true,r.outcome(id).get("status")=="failure")
	r.ports = live

class Delayed:
	extends "res://scripts/quest/execution_ports.gd"
	var calls := 0
	func effect(op: Dictionary,_reconcile: bool) -> Dictionary:
		calls += 1
		return {"session":op.session,"id":op.id,"kind":"rejected" if calls==1 else "committed"}


func _hand_in(a) -> void:
	var live: RefCounted = r.ports
	var controlled := HandIn.new(c)
	r.ports = controlled
	for mode in ["before","uncertain","noncommit","at","after"]:
		var id := _start(a,"handoff")
		if not a.result().ok: break
		if not _jump(a,59999): break
		var n := controlled.grants
		controlled.failure = mode
		r._tick()
		if mode=="before":
			a.check("one millisecond early",true,r.outcome(id).get("status")=="success" and controlled.grants==n+1)
			continue
		var state: Dictionary = r.view(id)
		a.check("suspended until owner reconciliation",true,not state.fault.is_empty())
		if mode=="noncommit":
			a.check("lookup first",true,r.retry(c.provider,r.episodes.control(id),"check"))
			r._tick()
			a.check("noncommit allows retry only",true,controlled.grants==n and r.recovery(id).kind=="rejected" and r.recovery(id).episode==state.fault.episode)
			controlled.failure = ""
			a.check("fresh authorized request",true,r.retry(c.provider,r.episodes.control(id),"retry"))
			r._tick()
			a.check("one grant after noncommit",true,controlled.grants==n+1 and r.outcome(id).status=="success")
			continue
		if not a.result().ok or not _jump(a,1 if mode=="at" else 2): break
		controlled.failure = ""
		a.check("retry at boundary",true,r.retry(c.provider,r.episodes.control(id),"check" if mode=="uncertain" else "retry"))
		r._tick()
		if mode=="uncertain":
			a.check("earlier committed transfer stands",true,r.outcome(id).get("status")=="success" and controlled.grants==n+1 and controlled.lookups==1)
		else:
			a.check("uncommitted loses "+mode,true,r.outcome(id).is_empty() and r.view(id).locals.late and controlled.grants==n)
		if not a.result().ok: break
	r.ports = live

class HandIn:
	extends "res://scripts/quest/execution_ports.gd"
	var grants := 0
	var failure := ""
	var lookups := 0
	var pending := ""
	func can_reconcile(work: Dictionary) -> bool: return work.command=="@quest:give"
	func supports(id: String) -> bool: return id=="@quest:give"
	func resource(v: Dictionary) -> bool: return v.kind=="item" or super.resource(v)
	func compatible(receipt: Dictionary) -> bool: return receipt.id==pending and receipt.value=="grant"
	func effect(op: Dictionary,reconcile: bool) -> Dictionary:
		return _answer(op,reconcile).merged({"id":op.id,"session":op.session})
	func _answer(op: Dictionary,reconcile: bool) -> Dictionary:
		if failure=="noncommit": return {"kind":"rejected" if reconcile else "uncertain"}
		if reconcile:
			lookups += 1
			return {"kind":"committed","receipt":"grant"} if op.id==pending else {"kind":"uncertain"}
		if failure in ["at","after"]: return {"kind":"rejected"}
		grants += 1
		pending = op.id
		return {"kind":"uncertain"} if failure=="uncertain" else {"kind":"committed","receipt":"grant"}
	func release(receipt: Dictionary) -> void:
		if receipt.id==pending: pending = ""

func _interrupt(a) -> void:
	var queue: RefCounted = c.calendar.scheduler
	var barrier := preload("res://tests/fast_travel_cases.gd").Boundary.new()
	barrier.id = "boundary-a"
	barrier.scope = scope
	var first: Dictionary = c.timed_effects.service_binding()
	var other := barrier.service()
	other.calendar_schedule.interacts = ["magic-timed"]
	a.check("unresolved tie rejected",false,queue.bind([first,other]).ok)
	other.calendar_schedule.after = ["magic-timed"]
	first.calendar_schedule.after = ["boundary-a"]
	a.check("cycle rejected",false,queue.bind([other,first]).ok)
	# The interrupt determines the destination. Declaring the reverse
	# order would require inserting an earlier owner after its dependent.
	other.calendar_schedule.after = []
	for order in [[first,other],[other,first]]:
		a.check("ordered schedule "+order[0].calendar_schedule.id,true,queue.bind(order).ok and queue.order==["boundary-a","magic-timed"])
	if not a.result().ok: return
	origin = r.now()
	var active := _start(a,"crossing")
	if not a.result().ok: return
	barrier.at = origin+1500000
	queue.budget = 1
	r.measure(c.provider,scope,true)
	if not _jump(a,2400000,false,1500000): return
	var probe: Dictionary = r.measure(c.provider,scope,false)
	var usual: Array = probe.occurrences.filter(func(row):return row[0]==active and row[1]=="usual")
	a.check("actual interrupted destination",[[active,"usual",origin+1200000]],usual)
	a.check("earlier exact expiry",true,barrier.applied==1 and r.view(active).clocks.second.due-r.now()==1200000)
	a.check("stale provider",false,r.book.matches({"session":"retired"}))
	queue.budget = 64
	a.check("restore composition",true,queue.bind([c.timed_effects.service_binding()]).ok)
	var repeating := _start(a,"cooldown")
	for run in [1,2]:
		if not a.result().ok or not _jump(a,60000): return
		r._tick()
		a.check("fresh cooldown "+str(run),true,r.view(repeating).clocks.cooldown.run==run+1 and r._pending.size()==1)
		r._tick()
		a.check("no duplicate start "+str(run),true,r._pending.is_empty() and r.outcome(repeating+run).get("status")=="success")
