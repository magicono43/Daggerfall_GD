extends RefCounted
## Required work precedes observers. Packets bind one operation, provider,
## publication and actual layout/visit; they are not reusable ready promises.
const Interfaces = preload("res://scripts/item/accounting.gd")
const Plain = preload("res://scripts/save/bounded_json.gd")
const PHASES := ["runtime","derived","ui","input","presentation"]
var _core: WeakRef
var _plan := {}
var _work := {}
var _serial := 0
var _calling := false
var presentation_owner: WeakRef
var _ready := {}

func _init(core: RefCounted) -> void: _core = weakref(core)
func fail(kind: String, reason: String) -> Dictionary: return {"ok":false,"kind":kind,"reason":reason}

func prepare(owner: Object, ticket: Dictionary, token: int) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if not _plan.is_empty() or not _work.is_empty(): return fail("busy","A native completion is already retained.")
	if not Interfaces.signature(owner,"save_completion_validate",1,TYPE_DICTIONARY) or not Interfaces.signature(owner,"save_complete",1,TYPE_DICTIONARY): return fail("completion_unavailable","Required native runtime and presentation composition is unavailable.")
	var input: Dictionary = core.saves.restore.prepared(owner,ticket,token)
	if not input.ok: return input
	var request := {"ticket":ticket.duplicate(true),"selection":input.selection.duplicate(true),"payloads":input.payloads.duplicate(true)}
	var checked: Variant = owner.save_completion_validate(request.duplicate(true))
	if core.ticket() != ticket or core.provider != owner: return fail("stale_candidate","Completion validation retired its request.")
	if not checked is Dictionary or checked != {"ok":true,"request":request,"phases":PHASES}: return fail("completion_unavailable","Required native runtime or presentation is unsupported for this saved profile.")
	_plan = {"owner":weakref(owner),"ticket":ticket.duplicate(true)}
	return {"ok":true}

func begin(ticket: Dictionary, reconstruction: Dictionary) -> void:
	var core: RefCounted = _core.get_ref()
	if _plan.is_empty() or not _work.is_empty() or _plan.owner.get_ref() != core.provider or ticket.id != _plan.ticket.id or ticket.generation != _plan.ticket.generation or core.reconstruction.result(ticket) != reconstruction: return
	_work = {"ticket":ticket.duplicate(true),"reconstruction":reconstruction.duplicate(true),"next":0,"awaiting":{},"outcomes":[],"result":{}}
	if core.reconstruction.measure: _work.starts = {}
	call_deferred("_advance")

func current() -> bool:
	var core: RefCounted = _core.get_ref()
	return not _work.is_empty() and not _plan.is_empty() and is_instance_valid(core.provider) and core.ticket() == _work.ticket and core.provider == _plan.owner.get_ref() and core.snapshot().phase == "initializing" and not core.snapshot().ready and not core.gates.simulation() and core.saves.restore.attest_reconstruction(core.provider,_work.ticket).ok and core.world.geometry(_work.ticket.scope) == _work.reconstruction.geometry

func participant_current(owner: Object, packet: Dictionary, phase: String) -> bool:
	return Thread.is_main_thread() and _work.get("awaiting",{}).get("dispatched",false) and progress_current(owner,packet,phase)

func progress_current(owner: Object, packet: Dictionary, phase: String) -> bool:
	return current() and not _work.awaiting.is_empty() and _work.awaiting.request == packet and packet.phase == phase and owner == _plan.owner.get_ref()

func attest(owner: Object, packet: Dictionary) -> bool:
	var core: RefCounted = _core.get_ref()
	if not participant_current(core.provider,packet,packet.get("phase","")): return false
	var expected: Object = core if packet.phase == "runtime" else core.items.equipment if packet.phase == "derived" else presentation_owner.get_ref() if presentation_owner != null else null
	if owner != expected or _ready.has(packet.phase): return false
	_ready[packet.phase] = packet.duplicate(true)
	return true

func _advance() -> void:
	if not current():
		_fail("stale_completion","Native completion lost its exact provider, input or layout.")
		return
	if not _work.awaiting.is_empty() or not _work.result.is_empty(): return
	if _work.next == PHASES.size():
		_work.result = {"ok":true,"ticket":_work.ticket.duplicate(true),"reconstruction":_work.reconstruction.duplicate(true),"outcomes":_work.outcomes.duplicate(true)}
		_core.get_ref().complete_native_entry(_work.ticket,_work.result.duplicate(true))
		return
	_serial += 1
	var packet := {"contract":"native-completion-v1","ticket":_work.ticket.duplicate(true),"provider":str(_plan.owner.get_ref().get_instance_id()),"serial":_serial,"phase":PHASES[_work.next],"selection":_work.reconstruction.selection.duplicate(true),"content":_work.reconstruction.content,"geometry":_work.reconstruction.geometry.duplicate(true)}
	if _work.has("starts"): _work.starts[packet.phase] = Time.get_ticks_usec()
	_work.awaiting = {"request":packet,"dispatched":false}
	_core.get_ref().native_completion_progress(packet)
	if not current(): _fail("stale_completion","Completion retired during progress publication."); return
	_work.awaiting.dispatched = true
	_calling = true
	var owner: Object = _plan.owner.get_ref()
	var result: Variant = owner.save_complete(packet.duplicate(true))
	_calling = false
	if _work.is_empty() or _plan.is_empty(): return
	if result is Dictionary and result == {"pending":true,"request":packet}: return
	complete(owner,packet,result if result is Dictionary else {})

func complete(owner: Object, packet: Dictionary, result: Dictionary) -> bool:
	if not Thread.is_main_thread() or _calling or _plan.is_empty() or owner != _plan.owner.get_ref() or _work.is_empty() or _work.awaiting.get("request") != packet or not _work.awaiting.dispatched: return false
	if not current(): _fail("stale_completion","Native completion context changed."); return false
	if not Plain.plain(result,0,[],[0],true) or result.get("ok") != true or result.get("request") != packet:
		_fail("completion_failed",str(result.get("reason","Invalid completion envelope: "+packet.phase+" / ok="+str(result.get("ok"))+" / exact="+str(result.get("request") == packet)+" / plain="+str(Plain.plain(result,0,[],[0],true)))).left(2048))
		return true
	if _ready.get(packet.phase) != packet:
		_fail("completion_failed","Required owner did not attest native readiness: "+packet.phase)
		return true
	_work.awaiting = {}
	_work.outcomes.append(result.duplicate(true))
	_work.next += 1
	call_deferred("_advance")
	return true

func _fail(kind: String, reason: String) -> void:
	if _work.is_empty() or not _work.result.is_empty(): return
	_work.result = fail(kind,reason)
	_core.get_ref().complete_native_entry(_work.ticket,_work.result.duplicate(true))

func result(ticket: Dictionary) -> Dictionary:
	return _work.result.duplicate(true) if not _work.is_empty() and _work.ticket == ticket else {}

func retire(ticket: Dictionary) -> void:
	if not _plan.is_empty() and (ticket == _plan.ticket or (not _work.is_empty() and ticket == _work.ticket)):
		_plan.clear(); _work.clear()
		_ready.clear()

func dispose() -> void: _plan.clear(); _work.clear(); _ready.clear(); presentation_owner = null
