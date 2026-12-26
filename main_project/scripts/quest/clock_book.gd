extends RefCounted
## Exact clocks participate in TIME. Repeating writes cannot change an
## activity endpoint and run only at its actual (possibly interrupted) end.
const Calendar = preload("res://scripts/time/calendar.gd")
const Route = preload("res://scripts/time/travel_route.gd")
var _runtime: WeakRef
var exact := []
var recurring := []
var revision := 1
var session := ""
var earliest := Calendar.MAX
var next_repeat := Calendar.MAX

func _init(runtime: RefCounted) -> void:
	_runtime = weakref(runtime)

func reset(scope: String) -> void:
	session = scope
	exact.clear()
	recurring.clear()
	_refresh()

func _refresh() -> void:
	revision += 1
	earliest = Calendar.MAX if exact.is_empty() else exact.back()[0]
	next_repeat = Calendar.MAX if recurring.is_empty() else recurring.back()[0]

static func _later(a: Array,b: Array) -> bool:
	if a[0]!=b[0]: return a[0]>b[0]
	if a[1]!=b[1]: return a[1]>b[1]
	return a[2]>b[2]

func _index(rows: Array, q: RefCounted, key: String, due: int, add: bool) -> void:
	var row := [due,q.state.instance,key]
	var pos := rows.bsearch_custom(row,_later)
	if add: rows.insert(pos,row)
	elif pos<rows.size() and rows[pos]==row: rows.remove_at(pos)
	_refresh()

func index_instance(q: RefCounted, add: bool) -> void:
	for key in q.state.clocks:
		var c: Dictionary = q.state.clocks[key]
		if c.status=="running": _index(exact,q,key,c.due,add)
	for key in q.state.periods:
		var due: int = q.state.periods[key]
		if due>0: _index(recurring,q,key,due,add)

func _sample(point: Vector2i) -> Dictionary:
	return _runtime.get_ref()._registry.point_query("geography.inputs",{"op":"travel","pixel":[point.x,point.y]})

func _duration(v: Dictionary, now: int, q: RefCounted) -> int:
	var r: RefCounted = _runtime.get_ref()
	if v.has("duration_ms"): return v.duration_ms
	if v.has("low"):
		if v.high*60000>Calendar.MAX-now: return -1
		var lease: Dictionary = r.core().randomness.source(r.scope,r,"quest")
		if not lease.ok: return -1
		var draw: Dictionary = lease.source.bounded(v.high-v.low+1)
		return (v.low+draw.value)*60000 if draw.ok else -1
	var config: Dictionary = r._registry.point_query("world.arrivals",{"op":"travel","host":v.host})
	if not config.ok: return -1
	var policy: Dictionary = config.policy
	var points: Array = v.get("route",[])
	var origin := "origin"
	var destination := "destination"
	if v.has("destination"):
		var b: Dictionary = q.state.sites.get(v.destination,{})
		if b.is_empty() or q.state.origin.is_empty(): return -1
		points = q.state.origin.pixel+b.pixel
		origin = q.state.origin.id
		destination = b.site
		if not r._probe.is_empty(): r._probe.endpoints = [origin,destination,points]
	var start := Vector2i(points[0],points[1])
	var end := Vector2i(points[2],points[3])
	if policy.is_empty() or not _sample(start).get("ok",false) or not _sample(end).get("ok",false): return -1
	var result := Route.calculate({"id":origin,"pixel":start},{"id":destination,"pixel":end},v.options,policy,_sample,r._ticket)
	if not result.ok or result.duration_ms<=0 or result.duration_ms>Calendar.MAX/v.multiplier: return -1
	return maxi(v.minimum,result.duration_ms*v.multiplier)

func activate(q: RefCounted) -> bool:
	var now: int = q.state.activated
	var draws := []
	# Check every deterministic input before drawing or publishing any index.
	for key: String in q.definition.model.resources:
		var v: Dictionary = q.definition.model.resources[key]
		if v.kind=="every":
			if v.period>Calendar.MAX-now: return false
			q.state.periods[key] = now+v.period
		if v.kind!="clock" or not v.get("activation",false): continue
		if v.has("low"):
			if v.high*60000>Calendar.MAX-now: return false
			draws.append(key)
		elif not change(q,key,"start",now,false): return false
	for key in draws:
		if not change(q,key,"start",now,false): return false
	index_instance(q,true)
	return true

func change(q: RefCounted, key: String, mode: String, now: int, publish := true) -> bool:
	var c: Dictionary = q.state.clocks.get(key,{})
	if mode=="stop":
		if c.get("status")!="running": return true
		if c.due<=now: return false
		_index(exact,q,key,c.due,false)
		c.status = "stopped"
		c.remaining = c.due-now
		c.due = 0
		return true
	if c.get("status")=="running": return mode!="restart"
	if c.get("status")=="expired" and mode!="restart": return false
	if mode=="restart" and (c.get("status")!="expired" or q.state.tasks[key].on): return false
	if c.get("status")=="stopped":
		if c.remaining>Calendar.MAX-now: return false
		c.due = now+c.remaining
		c.remaining = 0
		c.status = "running"
	else:
		var length := _duration(q.definition.model.resources[key],now,q)
		if length<=0 or length>Calendar.MAX-now: return false
		c = {"status":"running","duration":length,"run":c.get("run",0)+1,"due":now+length,"remaining":0}
		q.state.clocks[key] = c
	if publish: _index(exact,q,key,c.due,true)
	return true

func _segmented(reason: String) -> bool:
	return reason in ["travel","sleep","loiter"]

func plan(p: Dictionary) -> Dictionary:
	var end: int = p.get("committed",p.endpoint) if p.get("interrupted",false) else p.endpoint
	if not exact.is_empty() and earliest<=end:
		var row: Array = exact.back()
		var r: RefCounted = _runtime.get_ref()
		var run: int = r._instances[row[1]].state.clocks[row[2]].run
		return {"kind":"due","timestamp":earliest,"occurrence":"quest-%d-%s-%d"%[row[1],row[2].sha256_text(),run],"revision":revision}
	if not _segmented(p.reason) and not recurring.is_empty() and next_repeat<=end:
		return {"kind":"due","timestamp":end,"occurrence":"quest-repeat-"+str(revision),"revision":revision}
	return {"kind":"none"}

func matches(p: Dictionary) -> bool:
	var r: RefCounted = _runtime.get_ref()
	if p.get("session")!=session or session!=r.scope or p.get("revision")!=revision or not r.current(): return false
	var work := plan(p)
	return work.get("timestamp")==p.timestamp and work.get("occurrence")==p.occurrence

func apply(p: Dictionary) -> bool:
	var r: RefCounted = _runtime.get_ref()
	if not r.core().timed_effects._due_authorized(p,false) or not matches(p) or r.now()!=p.timestamp: return false
	if p.occurrence.begins_with("quest-repeat-"):
		settle_one(p.timestamp)
		return true
	var row: Array = exact.pop_back()
	_refresh()
	var q: RefCounted = r._instances[row[1]]
	var key: String = row[2]
	q.state.clocks[key].status = "expired"
	q.expire(r,key)
	if not r._probe.is_empty(): r._probe.expired.append(row[1])
	return true

## One useful occurrence or one skipped range per budget unit. No elapsed
## second scan. Keep a replay allowance only across this destination.
func settle_one(end: int) -> bool:
	if recurring.is_empty() or next_repeat>end: return true
	var r: RefCounted = _runtime.get_ref()
	var row: Array = recurring.pop_back()
	var q: RefCounted = r._instances[row[1]]
	var id: String = row[2]
	var spec: Dictionary = q.definition.model.resources[id]
	var due: int = row[0]
	var period: int = spec.period
	var missed := 0 if due==end else 1+(end-due-1)/period
	var left: int = q.replay.get(id,spec.limit)
	var selected := due
	if missed>0:
		if spec.policy=="latest":
			if missed>1:
				# Coalesce the skipped range first. An earlier replay in a
				# different schedule still precedes this selected write.
				selected += (missed-1)*period
				q.state.periods[id] = selected
				_index(recurring,q,id,selected,true)
				return false
		elif spec.policy=="skip" or (spec.policy=="replay" and left==0):
			if spec.policy=="replay": r.core().diagnostic.emit("QUEST %d %s skipped %d occurrence(s) from %d"%[row[1],id,missed,due])
			selected = due+(missed-1)*period
		else: q.replay[id] = left-1
	if missed==0 or spec.policy=="latest" or (spec.policy=="replay" and left>0):
		if q.state.closing.is_empty() and not q.state.tasks[id].dropped:
			if not q.state.fault.is_empty() or not q.state.deferred.is_empty(): q.defer_repeat(id,selected)
			else: q.repeat_write(r,id)
		if not r._probe.is_empty(): r._probe.occurrences.append([row[1],id,selected])
	var next := selected+period if selected<=Calendar.MAX-period else 0
	q.state.periods[id] = next
	if next==0 or next>end: q.replay.erase(id)
	if next>0: _index(recurring,q,id,next,true)
	else: _refresh()
	return recurring.is_empty() or next_repeat>end

func visible(q: RefCounted, now: int) -> Array:
	var result := []
	for key in q.state.clocks:
		var spec: Dictionary = q.definition.model.resources[key]
		if not spec.has("display"): continue
		var c: Dictionary = q.state.clocks[key]
		var index := 0 if c.status=="running" else 1 if c.status=="stopped" else 2
		var remaining: int = maxi(0,c.due-now) if index==0 else c.remaining
		var seconds := remaining/1000+int(remaining%1000!=0)
		var date := Calendar.decode(c.due)
		var label := "%04d-%02d-%02d %02d:%02d:%02d"%[date.year,date.month,date.day,date.hour,date.minute,date.second]
		var r: RefCounted = _runtime.get_ref()
		var facts := {"due":label,"remaining":"%d:%02d:%02d"%[seconds/3600,seconds/60%60,seconds%60]}
		var retained := preload("res://scripts/quest/message_text.gd").prepare(r,q,spec.display[index],"clock/"+key,"",facts)
		var output: Dictionary = r.Words.render(r,retained,r.Words.locale(r))
		var text: String = output.get("text","Message unavailable.")
		result.append({"clock":key,"status":c.status,"due":c.due,"remaining":remaining,"text":text,"retained":retained.duplicate(true)})
	return result
