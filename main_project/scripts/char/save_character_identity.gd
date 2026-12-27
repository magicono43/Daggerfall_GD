extends RefCounted
## CHAR reserves save-character identities before fresh entry can be revealed.
## The durable high-water mark is independent of SAVE's slot/generation catalog.
const IDs = preload("res://scripts/item/identity_allocator.gd")
const Plain = preload("res://scripts/save/bounded_json.gd")
var _core: WeakRef
var _busy := false

func _init(core: RefCounted) -> void: _core = weakref(core)
func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"character_identity_unavailable","reason":reason}
func reserved(owner: Object, ticket: Dictionary, character: String) -> bool:
	var core: RefCounted = _core.get_ref()
	if not core.fresh_entry_current(owner,ticket): return false
	var proof: Dictionary = core._operation.get("character_reservation",{})
	return proof.get("provider") == owner.get_instance_id() and proof.get("ticket") == ticket and proof.get("result",{}).get("character") == character

func allocate(owner: Object, ticket: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if _busy or not core.fresh_entry_current(owner,ticket): return fail("Current gated fresh CHAR allocation required.")
	var storage: RefCounted = core.saves.storage
	if storage == null or storage.publication == null or storage.adapter.root != storage.context.get("root") or not storage.publication.authority_current(): return fail("Original leased storage and settled SAVE authority required.")
	var proof: Dictionary = core._operation.get("character_reservation",{})
	if not proof.is_empty():
		if proof.provider != owner.get_instance_id() or proof.ticket != ticket or proof.root != storage.adapter.root: return fail("Conflicting CHAR reservation.")
		return proof.result.duplicate(true)
	if not storage.adapter.begin_save_work(self): return fail("Storage has an active operation.")
	_busy = true
	var result := _reserve(storage)
	if result.ok and (not core.fresh_entry_current(owner,ticket) or not storage.publication.authority_current()): result = fail("Fresh entry retired during durable reservation; its identity remains burned.")
	# Retain admitted failures too. Retry means a new CORE entry operation.
	# CORE drops this private proof with the operation at every terminal.
	if core.fresh_entry_current(owner,ticket):
		core._operation.character_reservation = {"provider":owner.get_instance_id(),"ticket":ticket.duplicate(),"root":storage.adapter.root,"result":result.duplicate(true)}
	_busy = false
	storage.adapter.end_save_work(self)
	return result

func _reserve(storage: RefCounted) -> Dictionary:
	var catalog: RefCounted = storage.publication
	var path: String = storage.context.saves.path_join("character-sequence.json")
	var high := "0"
	# A complete staged reservation also burns its number across interruption.
	# Corrupt/partial authority is never interpreted as a fresh sequence.
	for candidate in [path,path+".staged"]:
		var read: Dictionary = catalog.read(candidate,1024)
		if not read.ok: return read
		if read.absent: continue
		var decoded := Plain.new().decode(read.bytes)
		if not decoded.ok or not decoded.value is Dictionary or decoded.value.size() != 2 or decoded.value.get("schema") != "char-save-sequence-v1" or not IDs.valid(decoded.value.get("high_water"),true): return fail("Invalid CHAR allocation authority. Preserve and repair the sequence before fresh entry.")
		high = catalog.maximum(high,decoded.value.high_water)
	# Existing pre-allocation saves occupy the same character namespace.
	high = catalog.maximum(high,catalog.character_high_water())
	var next := IDs.successor(high)
	if next.is_empty(): return fail("The save-character uint64 sequence is exhausted.")
	var bytes := JSON.stringify({"schema":"char-save-sequence-v1","high_water":next}).to_utf8_buffer()
	var written: Dictionary = storage.adapter.publish_bytes(path,bytes,"character_reserve")
	if not written.ok: return fail("Could not commit CHAR reservation. Retry fresh entry after repairing storage; staged reservations are never reused.")
	var readback: Dictionary = catalog.read(path,1024)
	if not readback.ok or readback.absent or readback.bytes != bytes: return fail("CHAR reservation commitment is uncertain. Preserve sequence files and retry with a new entry.")
	return {"ok":true,"character":next}
