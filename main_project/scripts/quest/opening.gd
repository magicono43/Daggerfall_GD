extends RefCounted
## A single CORE creation operation owns this driver. No interval, physics
## callback or general eligibility is involved. Every blocked producer has
## one outstanding message, and every message resumes exactly its producer.
const Plan = preload("res://scripts/quest/startup_plan.gd")
const Words = preload("res://scripts/quest/message_text.gd")
var _runtime: WeakRef
var ticket := {}
var producing := false
var sealed := false
var _queue := []
var _waiting := {}
var _base := ""
var _warning := 0
var _clock := {}
var _continuation := ""

func _init(runtime: RefCounted) -> void:
	_runtime = weakref(runtime)

static func prepare(registry: RefCounted, inside: bool) -> Dictionary:
	var version: int = registry.content_ticket()
	var catalog = preload("res://scripts/quest/definition_catalog.gd")
	var plan: Dictionary = catalog.read(registry,version,"startup","")
	if not plan.ok or plan.value.size()<2: return {"ok":false,"reason":"Restore the opening quest registrations."}
	for row in plan.value:
		if row.required and not catalog.read(registry,version,"definition",row.definition).ok:
			return {"ok":false,"reason":"Restore required opening quest "+row.id+" ("+row.definition+")."}
	return {"ok":true,"rows":plan.value,"registry":registry,"version":version,"inside":inside}

func current() -> bool:
	if ticket.is_empty(): return false
	var r: RefCounted = _runtime.get_ref()
	if r==null: return false
	var c: RefCounted = r.core()
	return c!=null and c.quests==r and c._operation.get("opening")==self and c.fresh_entry_current(c.provider,ticket) and c.gates.session==ticket.scope

func begin(owner: RefCounted, value: Dictionary, plan: Dictionary) -> void:
	var r: RefCounted = _runtime.get_ref()
	if owner!=r.core() or owner._operation.get("opening")!=self or not ticket.is_empty(): return
	ticket = value.duplicate()
	if not current(): return
	if plan.get("registry")!=owner.actors.definitions or plan.version!=plan.registry.content_ticket() or plan.inside!=owner.last_intent.selection.creation.start.in_dungeon:
		_fail("Opening content changed. Retry Begin Game.")
		return
	_clock = owner.calendar.query()
	var shell: RefCounted = r.ports.shell.get_ref()
	var top: Dictionary = shell.windows.top()
	_base = top.get("id","")
	if not top.is_empty() and top.window!="creation":
		_fail("Close the previous window and retry Begin Game.")
		return
	producing = true
	if not r._bind(owner.provider,value.scope,self) or r._character!=owner.world._state.knowledge.discovery.character:
		_fail("Opening character binding failed.")
		return
	var failures := {}
	for row in plan.rows:
		var reason := ""
		for dep in row.after:
			if failures.has(dep):
				reason = dep+" ("+failures[dep]+")"
				break
		if reason=="":
			var request := {"session":r.scope,"character":r._character,"definition":row.definition,
				"origin":"startup/"+row.id,"giver":"","faction":0,"mode":"immediate","offer":{},
				"sequence":0,"after":0,"wait":false,"prerequisites":[],"settlement":Plan.HOLD}
			var result: Dictionary = r._submit(request)
			if not current(): return
			if result.ok and result.has("instance"):
				var q: RefCounted = r._instances[result.instance]
				if q.definition.model.has("exterior"): q.state.locals.StartOutside = not plan.inside
				if not _advance(q,row.id): return
				continue
			reason = result.kind.replace("_"," ")
			if result.ok:
				_fail(row.id+" did not settle during opening.")
				return
		if row.required:
			var failure: String = owner.provider._start_text("opening_required","A required quest could not start. Restore its content and retry Begin Game.")
			_fail(failure+" "+row.id+" ("+reason+")")
			return
		failures[row.id] = reason
		_warning -= 1
		var scope := {"session":r.scope,"character":r._character,"quest":row.definition,"message":"startup-warning"}
		var text: String
		if row.definition==Plan.TUTORIAL:
			text = owner.provider._start_text("tutorial_warning","The tutorial could not start.\nYou can continue your adventure.\nTo try the tutorial, check your quest files\nand start a new character.")
		else:
			text = owner.provider._start_text("opening_warning","An optional quest could not start. Check your quest files before starting another character.")
			text += "\n"+row.id+" ("+reason+")"
		var message := Words.literal(r._registry,scope,row.definition,"startup-warning",text)
		_queue.append({"instance":_warning,"social":"","operation":"warning/"+row.id,"message":message,
			"answers":{"policy":"locked","branches":{}},"clue":{},"page":0,"seen":-1,"status":"queued","prompt":""})
	sealed = true
	producing = false
	_present()

func _advance(q: RefCounted, registration: String) -> bool:
	var r: RefCounted = _runtime.get_ref()
	var id: int = q.state.instance
	r._busy = true
	q.advance(r)
	if not current(): return false
	if q.state.fault.is_empty() and q.state.resume<0 and not q.state.closing.is_empty() and q.state.closing.steps.is_empty() and q.state.closing.delay==0:
		r._commit_end(q)
	r._busy = false
	if not current(): return false
	if not q.state.fault.is_empty() or (q.state.resume>=0 and not _waiting.has(id)):
		_fail("Opening quest "+registration+" could not continue. Check its resources and retry Begin Game.")
		return false
	if q.wake.is_empty(): r._awake.erase(id)
	return true

func enqueue(p: Dictionary) -> bool:
	if not producing or not current() or _waiting.has(p.instance): return false
	_waiting[p.instance] = p.operation
	# Keep the approved tutorial continuation behind the independent
	# story opening, ahead of any additional registrations.
	if sealed and p.message.scope.quest==Plan.TUTORIAL:
		_queue.insert(1 if not _queue.is_empty() and _queue.front().message.scope.quest==Plan.STORY else 0,p)
	else:
		_queue.append(p)
	return true

func _present() -> void:
	if not sealed or producing or not current() or _continuation!="": return
	var r: RefCounted = _runtime.get_ref()
	var ui: RefCounted = r.ports.shell.get_ref()
	if r.messages.active!=0: return
	if ui.windows.top().get("id","")!=_base or not r.current() or r.core().calendar.query()!=_clock:
		_fail("The opening context changed. Retry Begin Game.")
		return
	if not _queue.is_empty():
		var p: Dictionary = _queue.pop_front()
		if not r.messages._open(p,_base): _fail("Could not display "+p.operation+". Check the opening text.")
		return
	if not _waiting.is_empty() or not r.messages.pending.is_empty(): return
	ui.action_input.native_handoff()
	r.core().finish_opening(self,ticket,"")

func answered(p: Dictionary, prompt: String) -> void:
	if not current() or _continuation!="": return
	_continuation = prompt
	call_deferred("_resume",prompt,p.instance,p.operation)

func _resume(prompt: String,id: int,operation: String) -> void:
	if not current() or prompt!=_continuation: return
	_continuation = ""
	var r: RefCounted = _runtime.get_ref()
	if id>0:
		if _waiting.get(id)!=operation or not r._instances.has(id):
			_fail("Opening response is no longer current.")
			return
		_waiting.erase(id)
		producing = true
		if not _advance(r._instances[id],operation): return
		producing = false
	_present()

func _fail(reason: String) -> void:
	if current(): _runtime.get_ref().core().finish_opening(self,ticket,reason)
