extends RefCounted
## FACT-012. One ordered, settled LAW feed per character. A sequence
## represents a deed (not a unit), independent of detection or penalties.
const Clock = preload("res://scripts/time/calendar.gd")
signal notice(session: String, guild: String, kind: String)
var _owner: WeakRef
var source_owner: WeakRef
var cursor := 0
var serial := 0
var records := {}
var waiting := {}
var blocked := {}
var active := {}
var queued := {}
var deadlines := {}
var next_ms := Clock.MAX
var scheduled := false
var _dispatching := false
var _request := {}
var version := 0

func _init(owner: RefCounted) -> void: _owner = weakref(owner)
func owner() -> RefCounted: return _owner.get_ref()
func core() -> RefCounted: return owner().core()
func fact() -> RefCounted: return owner().fact()

func retire() -> void:
	source_owner = null
	cursor = 0
	serial = 0
	records = {}
	waiting = {}
	blocked = {}
	active = {}
	queued = {}
	deadlines = {}
	next_ms = Clock.MAX
	scheduled = false
	_dispatching = false
	_request = {}
	version = 0

func schedule(key: String, at: int) -> void:
	if not deadlines.has(at): deadlines[at] = []
	deadlines[at].append(key)
	next_ms = mini(next_ms,at)

func due(at: int) -> void:
	if at!=next_ms: return
	for key in deadlines[at]:
		var row: Dictionary = records[key]
		if row.status=="retry": records.erase(key)
		else:
			row.status = "due"
			waiting[key] = true
	deadlines.erase(at)
	next_ms = Clock.MAX if deadlines.is_empty() else deadlines.keys().min()
	version += 1
	wake()

func deed(source: Object, event: Dictionary) -> Dictionary:
	var c := core()
	var scope: String = fact()._scope
	var active_set: Dictionary = owner().context()
	var authority: Object = c.provider if source_owner==null else source_owner.get_ref()
	if source==null or source!=authority or active_set.is_empty() or not owner().available() or _dispatching: return fact().fail()
	if event.get("session")!=scope or event.get("character")!=c.saves.current_character() or event.get("actor")!=c.player_actor or event.get("committed")!=true or event.get("outcome")!="success" or not event.get("deed") is String or not event.get("sequence") is int or event.sequence!=cursor+1: return fact().fail()
	if cursor>=9007199254740991: return fact().fail()
	var matched: Dictionary = fact()._read("deed",event.deed)
	if not matched.ok or matched.ids.is_empty(): return fact().fail()
	var now: int = owner().now()
	var changes := {}
	for id: String in matched.ids:
		var key: String = active_set.set+"/"+id
		if owner().inactive.has(key) or (records.has(key) and records[key].status!="points"): continue
		var g: Dictionary = fact()._read("recruit",id)
		if not g.ok: return fact().fail()
		var p: Dictionary = g.rule
		var points: int = records.get(key,{}).get("points",0)+p.weights[event.deed]
		var row := {"guild":id,"variant":g.variant,"set":active_set.set,"status":"points","points":points}
		if points>=p.threshold:
			if now>=Clock.MAX-p.minutes*60000: return fact().fail()
			row = {"guild":id,"variant":g.variant,"set":active_set.set,"status":"scheduled","quest":p.quest,
				"crossed":str(now),"due":str(now+p.minutes*60000)}
		changes[key] = row
	if serial>9007199254740991-changes.size(): return fact().fail()
	cursor = event.sequence
	version += 1
	for key in changes:
		var row: Dictionary = changes[key]
		if row.status=="scheduled":
			serial += 1
			row["invitation"] = serial
			schedule(key,int(row.due))
		records[key] = row
	return {"ok":true,"sequence":cursor,"credited":changes.size()}

# No blocked deadline remains on TIME. The current session's gates and
# placement changes wake the queued work only after the triggering stack.
func wake(_event := {}) -> void:
	if scheduled or (waiting.is_empty() and active.is_empty()): return
	scheduled = true
	call_deferred("_dispatch",fact()._scope)

func eligible(row: Dictionary) -> bool:
	var c := core()
	if owner().context().get("set")!=row.set: return false
	var policy: Dictionary = fact()._read("recruit",row.guild)
	if not policy.ok: return false
	match policy.rule.context:
		"outside": return c.world.outdoors()
		"town": return c.world.outdoors() and c.world.presence(fact()._scope).get("town","")!=""
	return true

func _dispatch(scope: String) -> void:
	if owner()==null or fact()==null or scope=="" or scope!=fact()._scope: return
	scheduled = false
	if _dispatching or not owner().available(): return
	var c := core()
	var r: RefCounted = c.quests
	if not r._bind(c.provider,scope) or not r._eligible() or r._busy: return
	_dispatching = true
	for id in active:
		var q: RefCounted = r._instances.get(id)
		if q!=null and not q.state.closing.is_empty() and owner().context().get("set")==records[active[id]].set: r._wake(id)
	var keys := waiting.keys()
	keys.sort_custom(func(a,b):return records[a].invitation<records[b].invitation)
	for key in keys:
		var row: Dictionary = records[key]
		if row.status!="due" or not eligible(row): continue
		var request := {"session":scope,"character":c.saves.current_character(),"giver":"","faction":0,"definition":row.quest,
			"mode":"scheduled","wait":false,"after":0,"sequence":0,"origin":"invitation-"+str(row.invitation),"prerequisites":[],
			"offer":{"key":key,"invitation":row.invitation,"guild":row.guild,"variant":row.variant,"set":row.set}}
		_request = request
		var result: Dictionary = r.initiate(self,request)
		_request = {}
		if result.ok:
			queued[result.order] = key
			row.status = "queued"
			waiting.erase(key)
		else:
			waiting.erase(key)
			blocked[key] = true
			row.status = "blocked"
			row["failure"] = result.kind
			notice.emit(scope,row.guild,"blocked")
			c.diagnostic.emit("Initiation "+row.quest+" unavailable: "+result.kind)
		version += 1
	_dispatching = false

func recover(source: Object, scope: String) -> bool:
	if source==null or source!=core().provider or not fact().current(scope) or _dispatching: return false
	for key in blocked:
		var row: Dictionary = records[key]
		row.status = "due"
		row.erase("failure")
		waiting[key] = true
		version += 1
	blocked.clear()
	wake()
	return true

func unfinished() -> Dictionary:
	var result := {}
	for pair in [["queued",queued],["active",active]]:
		for id in pair[1]:
			var row: Dictionary = records[pair[1][id]]
			result[pair[0]+"/"+str(id)] = row.duplicate()
	return result

func authorized(r: RefCounted, request: Dictionary, admission: bool) -> bool:
	if r!=core().quests or not r._eligible() or request.session!=fact()._scope or request.character!=core().saves.current_character(): return false
	if request.mode!="scheduled" or request.wait or request.after!=0 or request.sequence!=0 or request.giver!="" or request.faction!=0 or not request.prerequisites.is_empty(): return false
	var claim: Dictionary = request.offer
	var row: Dictionary = records.get(claim.get("key"),{})
	if row.is_empty() or row.status!=("due" if admission else "queued") or (admission and (not _dispatching or not is_same(_request,request))): return false
	return claim=={"key":row.set+"/"+row.guild,"invitation":row.invitation,"guild":row.guild,"variant":row.variant,"set":row.set} and request.definition==row.quest and request.origin=="invitation-"+str(row.invitation) and (admission or eligible(row))

func activation(r: RefCounted, order: int, instance: int, kind: String) -> void:
	if r!=core().quests or not queued.has(order): return
	var key: String = queued[order]
	var row: Dictionary = records[key]
	queued.erase(order)
	if instance>0:
		row.status = "active"
		active[instance] = key
	else:
		row.status = "due" if kind=="invitation_deferred" else "blocked"
		if row.status=="blocked":
			row["failure"] = kind
			notice.emit(fact()._scope,row.guild,"blocked")
			blocked[key] = true
		else: waiting[key] = true
	version += 1

## Required QUEST closing consequence. Receipt survives loss of the
## reply only until QUEST acknowledges removal of this exact instance.
func settle(r: RefCounted, q: RefCounted) -> bool:
	var s: Dictionary = q.state
	var id: int = s.instance
	if not active.has(id): return true
	var key: String = active[id]
	var row: Dictionary = records[key]
	if r!=core().quests or not r._busy or not is_same(r._instances.get(id),q) or s.definition!=row.quest or s.closing.is_empty() or owner().busy: return false
	if row.status=="settled": return true
	if owner().context().get("set")!=row.set: return false
	if s.closing.status=="success":
		if not owner().members.has(key):
			if not owner().award(self,q,row): return false
			notice.emit(r.scope,row.guild,"initiated")
	else:
		notice.emit(r.scope,row.guild,"failed")
	row.status = "settled"
	version += 1
	return true

func acknowledge(r: RefCounted, id: int, status: String) -> void:
	if r!=core().quests or not active.has(id) or r._instances.has(id): return
	var key: String = active[id]
	var row: Dictionary = records[key]
	if row.status!="settled": return
	active.erase(id)
	var retry: int = fact()._read("recruit",row.guild).rule.retry
	if status=="abandoned": status = "refused"
	var closed := {"guild":row.guild,"variant":row.variant,"set":row.set,"status":"closed","outcome":status}
	if status!="success" and retry>=0:
		if retry==0: records.erase(key)
		elif owner().now()>=Clock.MAX-retry*60000: records[key] = closed
		else:
			var at: int = owner().now()+retry*60000
			records[key] = closed.merged({"status":"retry","due":str(at),"ended":str(owner().now())},true)
			schedule(key,at)
	else: records[key] = closed
	version += 1
