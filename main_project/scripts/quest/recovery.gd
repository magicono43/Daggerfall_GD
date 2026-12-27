extends RefCounted
## Current episodes only. Active state and cleanup own the suspended cursor.
## Pending confirmations are transient and cannot cross reconstruction.
const Trace = preload("res://scripts/quest/fault_trace.gd")
static var application := Trace.new()
static var _sequence := 0
var diagnostic_scope := 0
var trace := application
var serial := 0
var notices: Array[int] = []
var attempts := {}
var providers := {}
var _runtime: WeakRef
var _epoch := 0

func _init(runtime: RefCounted) -> void:
	_runtime = weakref(runtime)

func begin_scope() -> void:
	_sequence += 1
	diagnostic_scope = _sequence

func reset() -> void:
	_epoch += 1
	serial = 0
	notices.clear()
	attempts.clear()
	providers.clear()

func fault(id: int) -> Dictionary:
	var r: RefCounted = _runtime.get_ref()
	if r._cleanup.has(id): return r._cleanup[id]
	if r.rewards.faults.has(id): return r.rewards.faults[id]
	if r._instances.has(id): return r._instances[id].state.fault
	return {}

func definition(id: int) -> String:
	var r: RefCounted = _runtime.get_ref()
	return r._instances[id].state.definition if r._instances.has(id) else r._outcomes[id].definition

func control(id: int) -> Dictionary:
	var r: RefCounted = _runtime.get_ref()
	var f := fault(id)
	if not f.has("episode") or not r.current(): return {}
	return {"session":r.scope,"character":r._character,"ticket":r._ticket,"epoch":_epoch,
		"runtime":r.get_instance_id(),"instance":id,"definition":definition(id),"phase":f.phase,
		"operation":f.operation,"episode":f.episode,"revision":f.revision}

func actions(id: int) -> Array:
	var r: RefCounted = _runtime.get_ref()
	var f := fault(id)
	if not f.has("episode") or not r.current() or attempts.has(id) or providers.get(id)!=r.ports: return []
	var options := []
	if r.ports.available(f.duplicate(true)): options.append("check" if f.kind=="uncertain" else "retry")
	if r._instances.has(id) and r.can_abandon(r._instances[id]): options.append("abandon")
	return options

func resolve(id: int) -> void:
	_runtime.get_ref().journal.revision += 1
	attempts.erase(id)
	providers.erase(id)
	notices.erase(id)
	var r: RefCounted = _runtime.get_ref()
	if r._instances.has(id): r._instances[id].state.fault = {}

func suspend(q: RefCounted, work: Dictionary) -> void:
	var s: Dictionary = q.state
	var phase := "execution" if s.closing.is_empty() else "finalization"
	if work.kind=="activation_failed": phase = "activation"
	var context := {"status":s.closing.get("status","active"),"owner":"QUEST","requester":"QUEST"}
	if work.kind in ["activation_failed","cancel_refused"]:
		var op: String = work.operation
		var task_id := op.get_slice("/",1)
		var ordinal := op.get_slice("/",3).to_int()
		context.merge({"task":task_id,"run":op.get_slice("/",2).to_int(),"version":1})
		work.command = s.links[op].mode
		work.ordinal = ordinal
		work.span = q.definition.spans["command:%s:%d"%[task_id,ordinal]]
	if s.resume>=0:
		var t: Dictionary = q.definition.model.tasks[s.resume]
		var task: Dictionary = s.tasks[t.id]
		context.merge({"task":t.id,"run":task.run,"receipts":task.receipts.size()})
		if not work.has("operation") and work.kind!="resource_unavailable":
			work.operation = q.operation_id(t.id,task.run,task.next)+"/read"
			work.ordinal = work.get("ordinal",task.next)
			if work.ordinal<t.commands.size(): work.command = t.commands[work.ordinal].id
		if work.has("ordinal") and work.ordinal<t.commands.size():
			context.version = t.commands[work.ordinal].version
			work.span = q.definition.spans["command:%s:%d"%[t.id,work.ordinal]]
	if not work.has("operation"): work.operation = "resources-"+str(s.instance)
	if work.get("command") in ["@quest:give","@quest:deliver"] or work.kind=="inventory_unavailable": context.owner = "ITEM"
	elif work.kind=="climate_unavailable": context.owner = "TIME"
	elif work.get("command")=="@quest:transport": context.owner = "WORLD"
	elif work.kind=="faction_unavailable": context.owner = "FACT"
	elif work.get("command") in ["@quest:say","@quest:prompt","@quest:promptmulti","@quest:notice"]: context.owner = "UI"
	# A prerequisite read failing during retry cannot replace the original
	# owner decision or its operation key.
	var prior: Dictionary = s.fault
	if not prior.is_empty() and work.operation!=prior.operation:
		work = prior.merged({"blocked":work.kind},true)
	_record(s.instance,phase,work,prior,q.definition.source,context)
	s.fault = work

func reward_fault(id: int, row: Dictionary) -> void:
	var r = _runtime.get_ref()
	var work := {"kind":row.state,"operation":row.op.id,"command":"@quest:reward"}
	_record(id,"claim",work,r.rewards.faults.get(id,{}),{},{"owner":"ITEM","status":"claim"})
	r.rewards.faults[id] = work

func cleanup(id: int, work: Dictionary, prior: Dictionary, source: Dictionary) -> void:
	var r: RefCounted = _runtime.get_ref()
	_record(id,"cleanup",work,prior,source,{"owner":work.owner,"status":r._outcomes[id].status})
	r._cleanup[id] = work

func _record(id: int, phase: String, work: Dictionary, prior: Dictionary, source: Dictionary, context: Dictionary) -> void:
	_runtime.get_ref().journal.revision += 1
	var r: RefCounted = _runtime.get_ref()
	attempts.erase(id)
	if prior.is_empty():
		serial += 1
		work.episode = serial
		work.delivered = false
		work.revision = 1
		providers[id] = r.ports
		notices.append(id)
	else:
		work.episode = prior.episode
		work.delivered = prior.delivered
		work.revision = prior.revision+1
	work.phase = phase
	r._awake.erase(id)
	context.scope = diagnostic_scope
	if trace!=null: trace.record(phase,work.get("blocked",work.get("reason",work.kind)),definition(id),id,source,work,context)

func acknowledge(view: Object, token: Dictionary) -> bool:
	var r: RefCounted = _runtime.get_ref()
	if notices.is_empty() or r.ports.shell==null or r.ports.shell.get_ref()==null: return false
	var id: int = notices.front()
	if view!=r.ports.shell.get_ref().gameplay_hud or not r._eligible() or not r.core().gates.hud_visible() or token!=control(id): return false
	fault(id).delivered = true
	notices.pop_front()
	return true
