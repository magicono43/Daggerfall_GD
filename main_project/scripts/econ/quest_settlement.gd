extends RefCounted
## Separate from service quotes and merchant practice. Only the actual
## QUEST dispatch can open an ITEM money transaction. No general intake.
var _runtime: WeakRef
var _posting := {}
var _sequence := 0

func _init(runtime) -> void:
	_runtime = weakref(runtime)

# Money operations have their own cursor. Older open payables remain
# valid only under their matching live QUEST dispatch.
func restore_sequence(owner: Object,packet: Dictionary,value: int) -> bool:
	var r: RefCounted = _runtime.get_ref()
	if r.persistence!=owner or not r.core().reconstruction.participant_current(owner,packet) or packet.phase!="hydrate" or not _posting.is_empty(): return false
	_sequence = value
	return true

func native_sequence() -> int:
	return _sequence if _posting.is_empty() else -1

func allocate() -> int:
	_sequence += 1
	return _sequence

func accepts(op: Dictionary) -> bool:
	var r = _runtime.get_ref()
	return not _posting.is_empty() and _posting==op and r.rewards.economy==self and r.rewards.authorized(op)

func post(op: Dictionary, reconcile: bool) -> Dictionary:
	var r = _runtime.get_ref()
	if op.get("sequence",0)<1 or op.sequence>_sequence: return {}
	if not _posting.is_empty() or not r.rewards.authorized(op) or op.entry.verb not in ["gold","pay"]: return {}
	if op.entry.verb=="gold" and (op.entry.target!="player" or op.amount<1 or op.amount>2147483647): return {}
	if op.entry.verb=="pay" and (op.target=="" or not r.valid_faction(op.target)): return {}
	_posting = op
	var reply: Dictionary = r.core().items.quest.rewards.apply(r,op,reconcile)
	_posting = {}
	return reply
