extends RefCounted
## One active instance. State is detached for inspection/capture. The compiled
## plan and wake list are derived, never serialized as progress.
var definition: Dictionary
var state: Dictionary
var wake: Array[int] = []
var routes := {}
var groups := {} # Member role -> shared objective, compiled once per instance.
var drops := {}
var milestones := {}
var _index := {}
var _read_error := ""
var _read_ordinal := -1
var pending_deadlines := {}
var replay := {} # Only between slices of one actual destination.

func _init(source: Dictionary, request: Dictionary, serial: int, now: int) -> void:
	definition = source
	state = {"instance":serial,"definition":source.id,"activated":now,"giver":request.giver,
		"faction":request.faction,"political":{},"locals":{},"tasks":{},"fault":{},"terminal":false,"resume":-1,
		"clocks":{},"periods":{},"deferred":{},"closing":{},"journal":[],"objectives":{},"earned":{},"shown":{},"clues":{},"links":{},"origin":{},"sites":{},"needed":{},"actors":{},"foes":{},"injuries":{},"defeats":{},"reached":{},"restrictions":{},"objects":{},"dispositions":{},"delivered":{}}
	if source.model.has("transport"): state.transfer = {}
	if source.model.has("rewards"): state.reward_targets = {}
	if request.has("guild"): state.guild = request.guild.duplicate(true)
	for id: String in source.model.resources:
		if source.model.resources[id].kind=="variable": state.locals[id] = false
		var b: Dictionary = source.model.resources[id].get("bound",{})
		if b.has("objective"):
			for role in b.objective.members: groups[role] = b.objective
			if b.objective.has("after"): milestones[b.objective.after] = true
		if b.get("source")=="corpse":
			if not drops.has(b.foe): drops[b.foe] = []
			drops[b.foe].append(id)
	for i in source.model.tasks.size():
		var task: Dictionary = source.model.tasks[i]
		_index[task.id] = i
		state.tasks[task.id] = {"on":task.mode in ["entry","monitor"],"prior":false,"run":0,"next":0,
			"done":[],"reset":false,"claim":{},"receipts":[],"dropped":false,"primary":false}
	rebuild()

func index_roles() -> void:
	routes.clear()
	for i in definition.model.tasks.size():
		var task: Dictionary = definition.model.tasks[i]
		if task.has("interaction"):
			var actor: String = state.actors[task.interaction.person]
			var key: String = actor+"/"+task.interaction.action
			if not routes.has(key): routes[key] = []
			routes[key].append(i)

func rebuild() -> void:
	wake.clear()
	pending_deadlines.clear()
	for i in definition.model.tasks.size():
		var t: Dictionary = definition.model.tasks[i]
		var s: Dictionary = state.tasks[t.id]
		if s.dropped or t.mode=="recurring": continue
		if not allowed(t): continue
		if t.mode=="deadline":
			if not s.on: continue
			pending_deadlines[t.id] = true
		if t.mode=="closing" and (not s.on or (t.has("interaction") and s.claim.is_empty())): continue
		if t.mode=="event" and s.claim.is_empty(): continue
		if t.has("assigned_only") and (not s.on or (s.next==0 and not s.done.is_empty())): continue
		if t.mode=="entry" and s.run>0 and s.next==0 and not s.done.is_empty(): continue
		wake.append(i)

func _wake(i: int) -> void:
	var pos := wake.bsearch(i)
	if pos==wake.size() or wake[pos]!=i: wake.insert(pos,i)

func _read(runtime: RefCounted, key: String) -> bool:
	if state.locals.has(key): return state.locals[key]
	if state.tasks.has(key): return state.tasks[key].on
	var global: Dictionary = definition.model.resources[key]
	if global.has("story"): return runtime._flags.get(global.story,global.initial)
	var flag: Dictionary = runtime.core().dungeon_flags.read(runtime.scope,int(global.flag.right(2)))
	if not flag.ok: _read_error = "global_unavailable"
	return flag.get("value",false)

func _condition(runtime: RefCounted, call: Dictionary, clicked: bool) -> bool:
	var arg: Dictionary = call.args[0]
	match call.id:
		"@quest:enter","@quest:exit","@quest:enter-type","@quest:exit-type": return clicked
		"@quest:cast": return clicked
		"@quest:weather":
			if not runtime.ports.supports(call.id):
				_read_error = "climate_unavailable"
				return false
			var weather: Dictionary = runtime.core().climate.outdoor_sky(runtime.scope,state.sites[arg.value].site)
			runtime.count("weather_reads")
			if not weather.ok:
				_read_error = "climate_unavailable"
				return false
			return weather.sky==call.args[1].value
		"@quest:present-type": return runtime.sites.typed(call,runtime.core().world.spatial._view)
		"@quest:present":
			var frame: RefCounted = runtime.core().world.spatial
			return runtime.sites.contains(state.sites[arg.value],frame._view,frame._pose-frame.translation)
		"@quest:before","@quest:expired":
			var clock: Dictionary = state.clocks.get(arg.value,{})
			if call.id=="@quest:expired": return clock.get("status")=="expired"
			return clock.get("status")=="stopped" or (clock.get("status")=="running" and clock.due>runtime.now())
		"@quest:window":
			var minute: int = runtime.now()/60000%1440
			var stop: int = call.args[1].value
			return minute>=arg.value and minute<stop if arg.value<stop else minute>=arg.value or minute<stop
		"@quest:latest":
			return runtime.latest(arg.value).get("status")==call.args[1].value
		"@quest:clicked","@quest:used","@quest:recovered","@quest:dropped": return clicked
		"@quest:regional","@quest:transition":
			var context: Dictionary = runtime.core().factions.regional(runtime.scope,arg.value)
			if not context.ok or not runtime.ports.supports(call.id) or runtime!=runtime.core().quests:
				_read_error = "faction_unavailable"
				return false
			if call.id=="@quest:transition": return state.political.has(runtime.regional_key(call.args))
			var live: Dictionary = context.conditions.get(call.args[1].value,{})
			if live.is_empty(): return call.args[2].value=="inactive"
			return live.phase==call.args[2].value and live.subject==call.args[3].value
		"@quest:power","@quest:political":
			var context: Dictionary = runtime.core().factions.political(runtime.scope,arg.value)
			if not context.ok or not runtime.ports.supports(call.id) or runtime!=runtime.core().quests:
				_read_error = "faction_unavailable"
				return false
			if call.id=="@quest:power": return context.power>=call.args[1].value
			return state.political.has(call.args[1].value+"|"+arg.value)
		"@quest:standing","@quest:reaction":
			var fact: Dictionary = runtime.ports.faction_input(state,call.id=="@quest:reaction")
			if not fact.ok:
				_read_error = "faction_unavailable"
				return false
			return fact.value>=arg.value
		"@quest:carrying": return runtime.core().items.quest.carrying(self,arg.value)
		"@quest:when":
			var result := false
			var terms: Array = arg.value
			for i in terms.size():
				var term: Dictionary = terms[i]
				var right: bool = _read(runtime,term.symbol) != term["not"]
				match term.join:
					"when": result = right
					"or": result = result or right
					"and":
						result = result and right
						if result and i+1<terms.size() and terms[i+1].join=="or": return true
			return result
		"@quest:has-item","@quest:has-category":
			var checked: Dictionary = runtime.ports.predicate(runtime.scope,arg,call.args[1].value)
			if not checked.get("ok",false) or not checked.get("value") is bool: _read_error = "inventory_unavailable"
			return checked.get("value",false)
	return false

func _matches(runtime: RefCounted, task: Dictionary, clicked: bool) -> bool:
	for n in task.commands.size():
		var call: Dictionary = task.commands[n]
		if call.role=="operation": break
		if not _condition(runtime,call,clicked) or not _read_error.is_empty():
			_read_ordinal = n
			return false
	return true

func candidates(runtime: RefCounted, action: String) -> Dictionary:
	var eligible := {"consumer":-1,"observers":[]}
	if state.terminal or not state.fault.is_empty() or pending_expiry(): return eligible
	for i: int in routes.get(action,[]):
		var t: Dictionary = definition.model.tasks[i]
		var s: Dictionary = state.tasks[t.id]
		if not allowed(t) or s.dropped or not s.claim.is_empty() or s.next>0: continue
		if t.mode=="legacy" and s.on: continue
		# Preview may not fault or advance a task. Re-evaluate on confirmation.
		_read_error = ""
		if t.mode=="event" and (not _matches(runtime,t,true) or not _read_error.is_empty()): continue
		if t.interaction.role=="observe": eligible.observers.append(i)
		elif eligible.consumer<0:
			if t.has("delivery"):
				var units: Array = runtime.core().items.quest.choices(self,t.delivery)
				if units.is_empty(): continue
				eligible.units = units
			eligible.consumer = i
	return eligible

func claim(i: int, event: Dictionary) -> void:
	var task: Dictionary = definition.model.tasks[i]
	state.tasks[task.id].claim = event.duplicate(true)
	if task.has("interaction"): state.tasks[task.id].claim.person = task.interaction.person
	_wake(i)

func _clear(s: Dictionary) -> void:
	s.on = false
	s.done.clear()
	s.reset = false
	s.prior = false

func _assign(key: String, on: bool, current: Dictionary) -> void:
	if state.locals.has(key):
		state.locals[key] = on
		if on and milestones.has(key): state.reached[key] = true
		return
	var s: Dictionary = state.tasks[key]
	if s.dropped: return
	# A clear must not erase the remaining suffix or a pending owner result.
	if not on and (is_same(s,current) or s.next>0): s.reset = true
	elif not on: _clear(s)
	else:
		s.on = true
		if definition.model.tasks[_index[key]].mode!="event": _wake(_index[key])

func operation_id(task: String, run: int, ordinal: int) -> String:
	return "quest-%d/%s/%d/%d"%[state.instance,task,run,ordinal]

func _perform(runtime: RefCounted, t: Dictionary, s: Dictionary, call: Dictionary, ordinal: int, reconcile: bool) -> Dictionary:
	var arg: Variant = call.args[0].value if not call.args.is_empty() else null
	match call.id:
		"@quest:if-away":
			var spatial: RefCounted = runtime.core().world.spatial
			if spatial._view.is_empty(): return {"kind":"rejected"}
			if not runtime.sites.contains(state.sites[arg],spatial._view,spatial._local_pose):
				_assign(call.args[1].value,true,s)
		"@quest:transport": return runtime.transport.perform(self,t,s,call,ordinal)
		"@quest:reward": return runtime.rewards.perform(self,t,s,ordinal,arg)
		"@quest:permanent","@quest:forfeit":
			var operation := operation_id(t.id,s.run,ordinal)
			if not runtime.core().items.quest.disposition(runtime,self,call,operation): return {"kind":"rejected"}
			if state.dispositions.get(arg)=="fail": begin_end("failure",operation,t.id)
		"@quest:hide","@quest:show","@quest:mute","@quest:unmute":
			var flag := "hidden" if call.id in ["@quest:hide","@quest:show"] else "muted"
			var on: bool = call.id in ["@quest:hide","@quest:mute"]
			if not runtime.core().placed_people.quest_restrict(runtime,self,arg,flag,on): return {"kind":"rejected"}
		"@quest:move-person":
			var b: Dictionary = definition.model.resources[arg].bound
			if not runtime.sites.relocate(runtime,runtime.scope,state.instance,b.place,b.member,call.args[1].value-1):
				return {"kind":"rejected"}
		"@quest:set","@quest:clear": _assign(arg,call.id=="@quest:set",s)
		"@quest:write","@quest:unset": runtime._flags[definition.model.resources[arg].story] = call.id=="@quest:write"
		"@quest:journal":
			if str(arg) not in state.journal:
				var entry := preload("res://scripts/quest/message_text.gd").earn(runtime,self,str(arg),operation_id(t.id,s.run,ordinal))
				if entry.is_empty(): return {"kind":"rejected"}
				var link: Dictionary = definition.model.get("map_links",{}).get(str(arg),{})
				if not link.is_empty():
					var site: Dictionary = state.sites.get(link.role,{})
					if site.is_empty(): return {"kind":"rejected"}
					entry.link = preload("res://scripts/quest/message_text.gd").place_link(link,site)
				preload("res://scripts/quest/message_text.gd").objective(definition.model,state.objectives,str(arg))
				runtime.journal.revision += 1
				state.journal.append(str(arg))
				state.earned[str(arg)] = entry
		"@quest:start-clock","@quest:stop-clock","@quest:restart-clock":
			var mode: String = call.id.trim_prefix("@quest:").trim_suffix("-clock")
			if not runtime.book.change(self,arg,mode,runtime.now()): return {"kind":"rejected","reason":"invalid_clock_start"}
		"@quest:end","@quest:fail":
			if not begin_end("success" if call.id=="@quest:end" else "failure",operation_id(t.id,s.run,ordinal),t.id):
				return {"kind":"rejected","reason":"ending_conflict"}
		"@quest:schedule","@quest:link","@quest:follow":
			var child: Dictionary = runtime.chain(state,arg,operation_id(t.id,s.run,ordinal),call)
			if not child.ok: return {"kind":"rejected","reason":child.kind}
		_:
			var op := {"session":runtime.scope,"id":operation_id(t.id,s.run,ordinal),"command":call.id,"args":call.args.duplicate(true)}
			if call.id=="@quest:reveal":
				op.instance = state.instance
				op.place = arg
			if call.id in ["@quest:say","@quest:prompt","@quest:promptmulti","@quest:notice"]:
				if state.shown.has(str(arg)): return {"kind":"committed"}
				op.instance = state.instance
				op.actor = s.claim.get("actor","")
				op.lines = definition.model.messages[str(arg)].duplicate()
				op.delivery = weakref(runtime.messages)
			if call.id in ["@quest:give","@quest:deliver"]:
				op.instance = state.instance
				if call.id=="@quest:deliver":
					op.actor = s.claim.actor
					op.selection = s.claim.selection.duplicate(true)
				op.resource = definition.model.resources[arg].duplicate(true)
			var outcome: Dictionary = runtime.deliver(op,reconcile)
			var kind := preload("res://scripts/quest/execution_ports.gd").decision(op,outcome)
			if kind!="committed": return {"kind":kind}
			if call.id in ["@quest:give","@quest:deliver"]:
				var receipt := {"id":op.id,"ordinal":ordinal,"value":outcome.receipt}
				if not runtime.core()._plain_data(receipt,true) or not runtime.ports.compatible(receipt): return {"kind":"uncertain"}
				if call.id=="@quest:deliver":
					var result: Dictionary = outcome.receipt
					if result.instance!=op.instance or result.role!=arg or result.destination!=op.actor: return {"kind":"uncertain"}
					state.delivered[arg] = state.delivered.get(arg,0)+result.quantity
					state.objects.erase(arg)
					if state.delivered[arg]<op.resource.bound.quantity:
						s.reset = true
						s.on = false
				return {"kind":"committed","receipt":outcome.receipt}
			return {"kind":"committed","break":call.id in ["@quest:say","@quest:prompt","@quest:promptmulti"]}
	return {"kind":"committed"}

func advance(runtime: RefCounted) -> void:
	if state.terminal or runtime.rewards.asleep(state.instance) or not runtime.messages.resume(self): return
	var fault: Dictionary = state.fault
	var retrying := not fault.is_empty()
	if retrying and not runtime.episodes.attempts.has(state.instance): return
	_read_error = ""
	_read_ordinal = -1
	if fault.get("kind")=="resource_unavailable" and not state.sites.is_empty():
		if not runtime.sites.retry_ready(self):
			if runtime.episodes.attempts.has(state.instance): runtime.episodes.suspend(self,fault.duplicate(true))
			return
		runtime.sites._attach(self,runtime.core().world.spatial._view)
		if not runtime.episodes.attempts.has(state.instance): return
	if fault.get("kind")!="uncertain" and not runtime.ports.update_resources(state,definition.model):
		if runtime.current(): runtime.episodes.suspend(self,{"kind":"resource_unavailable"})
		return
	if not runtime.current(): return
	if fault.get("kind")=="resource_unavailable": runtime.episodes.resolve(state.instance)
	if not retrying and not state.closing.is_empty() and state.closing.delay>0: state.closing.delay -= 1
	if state.fault.is_empty() and state.resume<0:
		runtime.continuations(self)
		if not state.fault.is_empty(): return
	# Authored order. A suspended pass resumes at the outstanding command.
	var position := 0 if state.resume<0 else wake.bsearch(state.resume)
	while position<wake.size():
		var i := wake[position]
		# Overdue deadlines retain TIME order, independent of task declaration.
		if state.resume<0 and pending_expiry():
			for name in pending_deadlines:
				var other: int = _index[name]
				if not pending_deadlines.has(definition.model.tasks[i].id) or _earlier(name,definition.model.tasks[i].id): i = other
		var t: Dictionary = definition.model.tasks[i]
		var s: Dictionary = state.tasks[t.id]
		if runtime.opening.producing and t.mode!="entry" and not (t.mode=="legacy" and s.on):
			position += 1
			continue
		if not allowed(t) and state.resume!=i:
			wake.erase(i)
			continue
		if state.resume<0 and not state.deferred.is_empty():
			_flush_repeats(runtime,state.clocks[t.id].due if t.mode=="deadline" else 9223372036854775807)
		state.resume = i
		runtime.count("tasks")
		var remaining: int = s.claim.get("remaining",0)
		var completed := _visit(runtime,t,s)
		if not _read_error.is_empty():
			var ordinal: int = s.next if _read_ordinal<0 else _read_ordinal
			runtime.episodes.suspend(self,{"kind":_read_error,"ordinal":ordinal})
			return
		if not completed: return
		state.resume = -1
		if s.dropped or t.mode in ["event","entry","deadline","closing"]: wake.erase(i)
		if t.has("assigned_only"): wake.erase(i)
		if t.has("cast_event"): runtime.casts.watch(self,i,true)
		if remaining>1 and state.closing.is_empty(): claim(i,{"crossing":t.crossing,"remaining":remaining-1})
		if t.mode=="rising" and t.commands.size()>1 and t.commands[0].id in ["@quest:present","@quest:present-type"] and t.commands[1].role=="operation": wake.erase(i)
		if t.mode in ["deadline","closing"]: s.on = false
		if t.mode=="deadline": pending_deadlines.erase(t.id)
		if not state.closing.is_empty():
			state.closing.steps.erase(t.id)
			if t.id==state.closing.source: state.closing.source = ""
			rebuild()
		position = 0 if pending_expiry() else wake.bsearch(i+1)
		if state.terminal: return

	if not state.deferred.is_empty() and not pending_expiry(): _flush_repeats(runtime,9223372036854775807)

func _earlier(a: String,b: String) -> bool:
	var due: int = state.clocks[a].due
	return due<state.clocks[b].due or (due==state.clocks[b].due and a<b)

func _read_ok(runtime: RefCounted) -> void:
	if state.fault.get("kind") in ["inventory_unavailable","global_unavailable","faction_unavailable","climate_unavailable"]:
		runtime.episodes.resolve(state.instance)

func _visit(runtime: RefCounted, t: Dictionary, s: Dictionary) -> bool:
	_read_ordinal = -1
	var legacy: bool = t.mode in ["legacy","monitor","entry","deadline","closing"]
	# A click is intent. The delivery is still revocable at owner intake.
	var resuming_reward: bool = runtime.rewards.active.has(state.instance)
	var retrying: bool = s.get("retry")=="rejected" and not resuming_reward
	if not resuming_reward and (t.mode=="event" and s.next==0 or retrying and t.mode in ["event","rising","continuous"]) and state.closing.is_empty():
		var eligible := _matches(runtime,t,t.mode=="event")
		if not _read_error.is_empty(): return false
		_read_ok(runtime)
		if not eligible and (s.receipts.is_empty() or t.commands[s.next].id=="@quest:give"):
			for receipt: Dictionary in s.receipts:
				runtime.ports.release(receipt)
				if not runtime.current(): return false
			s.receipts.clear()
			if retrying:
				runtime.episodes.resolve(state.instance)
				runtime.messages.pending.erase(state.instance)
			s.claim = {}
			s.erase("retry")
			s.next = 0
			_clear(s)
			return true
	if s.next==0 and not legacy and not resuming_reward:
		if t.mode=="event":
			if s.claim.is_empty(): return true
			_clear(s)
			s.on = true
		else:
			var truth := _matches(runtime,t,false)
			if not _read_error.is_empty(): return false
			_read_ok(runtime)
			var edge: bool = truth and not s.prior
			s.prior = truth
			s.on = truth
			if not truth or (t.mode=="rising" and not edge): return true
			if edge: s.done.clear()
	while s.next<t.commands.size():
		var ordinal: int = s.next
		var call: Dictionary = t.commands[ordinal]
		if call.role=="condition":
			if legacy:
				var always: bool = call.id in ["@quest:when","@quest:has-item","@quest:has-category"]
				if always or not s.on:
					var truth := _condition(runtime,call,not s.claim.is_empty())
					if not _read_error.is_empty(): return false
					_read_ok(runtime)
					if always and not s.primary:
						s.primary = true
						if not truth: _clear(s)
					if truth: s.on = true
			s.next += 1
			continue
		# An earlier prompt or local write does not commit a transfer. A
		# retained uncertain owner decision must be looked up even after cutoff.
		if not runtime.rewards.active.has(state.instance) and call.id in ["@quest:give","@quest:deliver","@quest:reward"] and s.get("retry")!="uncertain" and t.mode in ["event","rising","continuous"]:
			for condition: Dictionary in t.commands:
				if condition.id in ["@quest:before","@quest:expired","@quest:window"] and not _condition(runtime,condition,t.mode=="event"):
					if s.has("retry"):
						runtime.episodes.resolve(state.instance)
						s.erase("retry")
					s.on = false
					s.reset = true
					break
		var pos: int = s.done.bsearch(ordinal)
		if not s.on or (pos<s.done.size() and s.done[pos]==ordinal):
			s.next += 1
			continue
		if s.done.is_empty() and not s.has("retry") and state.get("transfer",{}).is_empty() and not runtime.rewards.active.has(state.instance): s.run += 1
		var outcome := _perform(runtime,t,s,call,ordinal,s.get("retry")=="uncertain")
		if call.id not in ["@quest:set","@quest:clear"] and not runtime.current(): return false
		if call.id=="@quest:deliver" and outcome.kind=="rejected":
			# The user must review the new selection on a new interaction.
			if s.has("retry"): runtime.episodes.resolve(state.instance)
			s.erase("retry")
			s.claim = {}
			s.next = 0
			_clear(s)
			return true
		if outcome.get("kind")=="pending":
			# The new ticket now owns delivery, even when Retry initiated
			# the crossing. Keep this cursor awake across a missed wake.
			if s.has("retry"):
				runtime.episodes.resolve(state.instance)
				s.erase("retry")
			return false
		if outcome.get("kind")=="waiting":
			if s.has("retry"):
				runtime.episodes.resolve(state.instance)
				s.erase("retry")
			return false
		if outcome.get("kind")!="committed":
			s.retry = "rejected" if outcome.get("kind")=="rejected" else "uncertain"
			runtime.episodes.suspend(self,{"kind":s.retry,"operation":operation_id(t.id,s.run,ordinal),"command":call.id,"ordinal":ordinal,
				"reason":outcome.get("reason",s.retry)})
			return false
		if s.has("retry"):
			runtime.episodes.resolve(state.instance)
			s.erase("retry")
		s.done.insert(pos,ordinal)
		s.next += 1
		if outcome.has("receipt"): s.receipts.append({"id":operation_id(t.id,s.run,ordinal),"value":outcome.receipt,"ordinal":ordinal})
		runtime.count("effects")
		if outcome.get("terminal",false):
			begin_end("success",operation_id(t.id,s.run,ordinal),t.id)
		if outcome.get("break",false): return false
	var stopped := false
	if t.mode=="monitor":
		stopped = _read(runtime,t.until)
		if not _read_error.is_empty(): return false
		_read_ok(runtime)
	# Boundary: release deliveries only after the suffix has settled.
	for receipt: Dictionary in s.receipts:
		runtime.ports.release(receipt)
		if not runtime.current(): return false
	s.receipts.clear()
	s.next = 0
	s.primary = false
	s.claim = {}
	if t.mode=="monitor":
		if stopped:
			s.dropped = true
			s.on = false
		else:
			_clear(s)
			s.on = true
	elif s.reset: _clear(s)
	return true

func allowed(t: Dictionary) -> bool:
	if state.closing.is_empty(): return t.mode!="closing"
	return state.closing.source==t.id or state.closing.steps.has(t.id)

func begin_end(status: String, operation: String, source: String) -> bool:
	if not state.closing.is_empty(): return state.closing.operation==operation
	var plan: Dictionary = definition.model.get("endings",{}).get(status,{})
	if status=="abandoned" and plan.is_empty(): return false
	var legacy: bool = definition.metadata.format=="dfu"
	var steps := []
	if not plan.get("task","").is_empty(): steps.append(plan.task)
	if legacy:
		for t: Dictionary in definition.model.tasks:
			var s: Dictionary = state.tasks[t.id]
			if t.id!=source and t.mode=="legacy" and s.on and s.done.is_empty(): steps.append(t.id)
	state.closing = {"operation":operation,"status":status,"steps":steps,"source":source,"delay":2 if legacy else 0}
	for id: String in steps:
		state.tasks[id].on = true
		if not definition.model.tasks[_index[id]].has("interaction"): _wake(_index[id])
	return true

func pending_expiry() -> bool:
	return not pending_deadlines.is_empty()

func expire(runtime: RefCounted, key: String) -> void:
	var s: Dictionary = state.tasks[key]
	if s.dropped or not state.closing.is_empty(): return
	_clear(s)
	s.on = true
	pending_deadlines[key] = true
	_wake(_index[key])
	runtime._wake(state.instance)
	# TIME owns the exact instant. Run only nonblocking, ordered schedule
	# changes and writes here. Leave UI and effects for the eligible suffix.
	if not state.fault.is_empty() or state.resume>=0: return
	var t: Dictionary = definition.model.tasks[_index[key]]
	var behind: bool = pending_deadlines.size()>1
	if behind and not _independent_timer(t): return
	while s.next<t.commands.size():
		if behind and s.next>0: break
		var cmd: Dictionary = t.commands[s.next]
		if cmd.id not in ["@quest:set","@quest:clear","@quest:write","@quest:unset","@quest:start-clock","@quest:stop-clock"]: break
		if s.next==0: s.run += 1
		var result := _perform(runtime,t,s,cmd,s.next,false)
		if result.kind!="committed":
			state.resume = _index[key]
			s.retry = "rejected"
			runtime.episodes.suspend(self,{"kind":"rejected","operation":operation_id(key,s.run,s.next),"command":cmd.id,"ordinal":s.next,"reason":result.reason})
			return
		s.done.append(s.next)
		s.next += 1
		runtime.count("effects")
	if s.next==t.commands.size():
		s.next = 0
		s.on = false
		wake.erase(_index[key])
		pending_deadlines.erase(key)

# A covered trip can cross several linked deadlines before the first
# letter is presented. Only a fresh fixed timer can start ahead of the
# older suffixes. Never reorder a roll, stop, decision or terminal action.
func _independent_timer(t: Dictionary) -> bool:
	if t.commands.is_empty() or t.commands[0].id!="@quest:start-clock": return false
	var target: String = t.commands[0].args[0].value
	if state.clocks.has(target) or not definition.model.resources[target].has("duration_ms"): return false
	for name in pending_deadlines:
		if name==t.id: continue
		var earlier: Dictionary = definition.model.tasks[_index[name]]
		for i in range(state.tasks[name].next,earlier.commands.size()):
			if earlier.commands[i].id not in ["@quest:give","@quest:show","@quest:set","@quest:say"]: return false
	return true

# Recurrence has only unconditional local/story assignments. Between two
# exact deadlines the final assignment by each schedule subsumes its
# earlier writes. Keep the run count and last position per open interval.
func defer_repeat(id: String, selected: int) -> void:
	var segment := 0
	for deadline in pending_deadlines:
		var due: int = state.clocks[deadline].due
		if due<=selected: segment = maxi(segment,due)
	var key := str(segment)+"/"+id
	var count: int = state.deferred.get(key,{}).get("count",0)
	state.deferred[key] = {"task":id,"at":selected,"count":count+1}

func _flush_repeats(runtime: RefCounted, before: int) -> void:
	if state.deferred.is_empty() or not state.fault.is_empty(): return
	if not state.closing.is_empty():
		state.deferred.clear()
		return
	var keys: Array = state.deferred.keys()
	keys.sort_custom(func(a,b):
		var x: Dictionary = state.deferred[a]
		var y: Dictionary = state.deferred[b]
		return x.at<y.at or x.at==y.at and x.task<y.task)
	for key: String in keys:
		var pending: Dictionary = state.deferred[key]
		if pending.at>=before: break
		state.deferred.erase(key)
		state.tasks[pending.task].run += pending.count-1
		repeat_write(runtime,pending.task)


func repeat_write(runtime: RefCounted,id: String) -> void:
	var t: Dictionary = definition.model.tasks[_index[id]]
	var s: Dictionary = state.tasks[id]
	if not state.fault.is_empty() or not state.closing.is_empty() or s.dropped: return
	s.run += 1
	for i in t.commands.size():
		_perform(runtime,t,s,t.commands[i],i,false)
		runtime.count("effects")
