extends RefCounted
## A single decision belongs to the current command cursor. WORLD keeps
## its own answer until the exact branch assignment consumes it.
const Reconstruction = preload("res://scripts/quest/reconstruction.gd")
const Ports = preload("res://scripts/quest/execution_ports.gd")
var _runtime: WeakRef

func _init(runtime: RefCounted) -> void:
	_runtime = weakref(runtime)

func _request(q: RefCounted, t: Dictionary, s: Dictionary, ordinal: int) -> Dictionary:
	var r: RefCounted = _runtime.get_ref()
	var call: Dictionary = t.commands[ordinal]
	var args: Array = call.args
	var site: Dictionary = q.state.sites[args[0].value]
	var w: RefCounted = r.core().world
	return {"id":q.operation_id(t.id,s.run,ordinal),"session":r.scope,"character":r._character,
		"instance":q.state.instance,"definition":q.definition.id,"signature":Reconstruction.fingerprint(q.definition),
		"command":call.id,"provider":call.provider,"version":call.version,"content":r._ticket,
		"generation":w.spatial.generation(),"layout":w._state.layout,"origin":q.state.origin.id,
		"site":site.site,"pixel":site.pixel.duplicate(),"markers":args[2].value,"exception":args[3].value}

func _bound(op: Dictionary) -> bool:
	var r: RefCounted = _runtime.get_ref()
	if r==null or not op.has_all(["session","content","instance","character","id"]) or r!=r.core().quests or not r.current() or r.scope!=op.session or r._ticket!=op.content: return false
	var q: RefCounted = r._instances.get(op.instance)
	if q==null or q.state.resume<0 or q.state.get("transfer",{}).get("request")!=op: return false
	var t: Dictionary = q.definition.model.tasks[q.state.resume]
	var s: Dictionary = q.state.tasks[t.id]
	return t.has("transport") and s.on and not s.dropped and s.next==0 and s.done.is_empty() and q.state.closing.is_empty() and op.id==q.operation_id(t.id,s.run,0) and r._character==op.character and r.core().saves.current_character()==op.character

func bind_ticket(crossing: RefCounted, op: Dictionary, ticket: Dictionary) -> bool:
	var r: RefCounted = _runtime.get_ref()
	if crossing!=r.core().world.crossing or not r.core().crossing_current(ticket) or not _bound(op) or op!=r._operation: return false
	var transfer: Dictionary = r._instances[op.instance].state.transfer
	if not transfer.ticket.is_empty(): return false
	transfer.ticket = ticket.duplicate()
	return true

func permitted(ticket: Dictionary, site: String, marker: String, op: Dictionary) -> bool:
	if not _bound(op): return false
	var r: RefCounted = _runtime.get_ref()
	var w: RefCounted = r.core().world
	var q: RefCounted = r._instances[op.instance]
	var task: Dictionary = q.definition.model.tasks[q.state.resume]
	var args: Array = task.commands[0].args
	var clock: Dictionary = q.state.clocks[args[1].value]
	if q.definition.model.resources[args[1].value].host!=op.layout: return false
	if not ticket.is_empty() and (marker=="" or q.state.transfer.ticket!=ticket or not r.core().crossing_current(ticket)): return false
	return r.ports.supports(op.command) and w.crossing._permitted() and w.outdoors() and op.generation==w.spatial.generation() and op.layout==w._state.layout and op.layout==q.state.origin.host and op.origin in w.spatial._view.towns and site!=op.origin and site==op.site and site==q.state.sites[args[0].value].site and w.discovery.exact(r.scope,site) and op.exception=="waive-spell-cost" and clock.status=="running" and r.now()<clock.due

# The private completion path can run before dispatch returns. It only
# wakes the same cursor. A missed wake still has the original awake pass
# on the first eligible interval after CORE releases its crossing hold.
func completed(owner: RefCounted, op: Dictionary, ticket: Dictionary) -> void:
	var r: RefCounted = _runtime.get_ref()
	if owner!=r.core().world.crossing or not _bound(op) or not r.core().crossing_current(ticket): return
	if r._instances[op.instance].state.transfer.ticket!=ticket: return
	if owner.quest_result(r,op).get("ticket")==ticket: r._wake(op.instance)

func compatible(state: Dictionary) -> bool:
	if state.transfer.is_empty(): return true
	var r: RefCounted = _runtime.get_ref()
	var op: Dictionary = state.transfer.request
	var answer: Dictionary = r.core().world.crossing.quest_result(r,op)
	return answer.get("ticket")==state.transfer.ticket and answer.get("kind") in ["refused","committed","rejected"]

func perform(q: RefCounted,t: Dictionary,s: Dictionary,call: Dictionary,ordinal: int) -> Dictionary:
	var r: RefCounted = _runtime.get_ref()
	var state: Dictionary = q.state
	var lookup: bool = not state.transfer.is_empty()
	if not r.ports.supports(call.id): return {"kind":"uncertain" if lookup else "rejected"}
	if not lookup:
		var op := _request(q,t,s,ordinal)
		state.transfer = {"request":op,"ticket":{}}
		if not permitted({},op.site,"",op):
			state.transfer = {}
			q._assign(call.args[5].value,true,s)
			return {"kind":"committed"}
	var request: Dictionary = state.transfer.request
	var result: Dictionary = r.deliver(request,lookup)
	if not _bound(request): return {"kind":"uncertain"}
	var kind := Ports.decision(request,result)
	if result.get("ticket")!=state.transfer.ticket: return {"kind":"uncertain"}
	if kind=="pending" and r.core().crossing_current(state.transfer.ticket): return {"kind":"pending"}
	if kind not in ["committed","refused","rejected"]: return {"kind":"uncertain"}
	var crossing: RefCounted = r.core().world.crossing
	if not crossing.consume_quest(r,request,result): return {"kind":"uncertain"}
	state.transfer = {}
	if kind=="rejected": return {"kind":"rejected"}
	q._assign(call.args[4 if kind=="committed" else 5].value,true,s)
	return {"kind":"committed"}
