extends RefCounted
## SAVE policy. Only catalog.json selects committed generations. intent.json is
## a bounded recovery witness and ownership ledger, never a second authority.
const Bundle = preload("res://scripts/save/generation_bundle.gd")
const Plain = preload("res://scripts/save/bounded_json.gd")
const IDs = preload("res://scripts/item/identity_allocator.gd")
const LIMIT := 2097152
const MAX_SLOTS := 4096
var adapter: RefCounted
var root := ""
var _catalog := {}
var _witness := {}
var _ready := false
var _busy := false
var _mutating := false
var _warnings: Array = []
var _generation_ids := {}
var _availability := {}
var _allocated := "0" # Burned reservations in this lifetime; durable on commitment.
var _character_high_water := "0"
var _authority_digest := ""
var catalog: Dictionary:
	get: return _catalog.duplicate(true) if _ready else {}
var witness: Dictionary:
	get: return _witness.duplicate(true)
var ready: bool:
	get: return _ready
var busy: bool:
	get: return _busy or _mutating

func settle() -> Dictionary:
	if _mutating: return fail("busy","A catalog transition is already active.")
	if not _ready: return fail("recovery_required","Resolve catalog authority before settlement.")
	_mutating = true
	var result := _cleanup()
	_warnings = [] if result.ok else [result.reason]
	_busy = false
	_mutating = false
	return result

func index_generations() -> void:
	_generation_ids.clear()
	_allocated = maximum(_allocated,maximum(_catalog.revision,_catalog.get("sequence","0")))
	for r in _catalog.slots.values():
		_character_high_water = maximum(_character_high_water,r.identity.character)
		_generation_ids[r.identity.generation] = true
		_allocated = maximum(_allocated,maximum(r.identity.slot,r.identity.generation))
	# v1 compatibility: remember identities even when the last transition deleted
	# their only live reference. v2 persists the resulting high-water mark.
	if not _witness.is_empty():
		for state in [_witness.old,_witness.next]:
			_allocated = maximum(_allocated,state.get("sequence","0"))
			for r in state.slots.values(): _allocated = maximum(_allocated,maximum(r.identity.slot,r.identity.generation))
# Controlled process/fault boundary observer, absent in ordinary composition.
var checkpoint := Callable()

func _init(storage_adapter: RefCounted, save_root: String) -> void:
	adapter = storage_adapter
	root = save_root

static func fail(kind: String, reason: String) -> Dictionary:
	return {"ok":false,"kind":kind,"reason":reason,"committed":false}

static func empty_catalog() -> Dictionary:
	return {"schema":"save-catalog-v1","revision":"0","slots":{},"quick":{}}

static func key(identity: Dictionary) -> String:
	return identity.character+"/"+identity.slot

static func filename(value: Variant) -> bool:
	if not value is String or value.length() != 69 or not value.begins_with("gen-") or not value.ends_with(".zip"): return false
	for c in value.substr(4,61):
		if c not in "0123456789abcdef": return false
	return true

static func valid_reference(value: Variant) -> bool:
	return value is Dictionary and value.size() == 5 and Bundle.identity(value.get("identity")) and filename(value.get("file")) and value.get("sha256") is String and value.sha256.length() == 64 and IDs.valid(value.get("bytes")) and value.bytes.length() <= 8 and int(value.bytes) <= Bundle.Zip.MAX_ARCHIVE and display_metadata(value.get("metadata"))

static func display_metadata(value: Variant) -> bool:
	# Display loss cannot erase a recoverable catalog identity. Required capture
	# metadata stays strict in Bundle; catalog presentation uses bounded fallbacks.
	if not value is Dictionary or not Plain.plain(value) or value.size() > 5: return false
	for field in value:
		if field not in ["character_name","slot_name","utc_unix_ms","game_clock","known_location"]: return false
	return true # Display values are bounded by the authority document, then sanitized.

static func maximum(a: String, b: String) -> String:
	return a if a.length() > b.length() or a.length() == b.length() and a > b else b

func revision() -> String:
	return _catalog.get("revision","") if _ready else ""

func character_high_water() -> String:
	return _character_high_water if _ready and not busy else ""

func authority_current() -> bool:
	# External edits are not adopted by a point query. Hash the bounded authority
	# without rebuilding/copying its graph; refresh alone adopts a new catalog.
	if not _ready or busy or not safe_root(): return false
	var path := root.path_join("catalog.json")
	var info := inspect(path)
	if not info.ok: return false
	if _authority_digest.is_empty(): return _catalog.revision == "0" and info.detail == "missing"
	return info.detail == "file" and FileAccess.get_sha256(path) == _authority_digest

func quick_record(character: String) -> Dictionary:
	return _catalog.quick.get(character,{"slot":"0","number":"0"}).duplicate(true) if _ready else {}

func designated(character: String) -> Dictionary:
	if not _ready or busy: return fail("busy","Resolve save authority before quickload.")
	var q := quick_record(character)
	if q.is_empty() or q.slot == "0": return fail("missing_quicksave","There is no designated quicksave for the current character.")
	var reference: Dictionary = _catalog.slots.get(character+"/"+q.slot,{})
	if reference.is_empty(): return fail("missing_quicksave","The designated quicksave is missing.")
	return selected(reference.identity)

func selected(identity: Dictionary, expected_revision: String = "") -> Dictionary:
	if not _ready or busy: return fail("busy","Resolve save authority before selecting a target.")
	if not Bundle.identity(identity) or not expected_revision.is_empty() and expected_revision != _catalog.revision: return fail("stale_target","The catalog changed. Refresh and select again.")
	var reference: Dictionary = _catalog.slots.get(key(identity),{})
	if reference.is_empty() or reference.identity != identity: return fail("stale_target","The selected generation changed or disappeared. Refresh and select again.")
	return {"ok":true,"root":adapter.root,"revision":_catalog.revision,"reference":reference.duplicate(true)}

func allocate(character: String, label: String, overwrite: Dictionary = {}) -> Dictionary:
	if not _ready or busy: return fail("busy","Resolve save authority before allocation.")
	if not IDs.valid(character) or not label_valid(label): return fail("invalid_label","Enter a nonblank save name of at most 256 characters.")
	var slot := ""
	var previous := "0"
	if not overwrite.is_empty():
		var checked := selected(overwrite)
		if not checked.ok: return checked
		if overwrite.character != character: return fail("character_mismatch","Save mode targets the current character only.")
		slot = overwrite.slot
		previous = overwrite.generation
	var high := _allocated
	if slot.is_empty():
		high = IDs.successor(high)
		if high.is_empty(): return fail("identity_exhausted","Save identities are exhausted.")
		slot = high
	high = IDs.successor(high)
	if high.is_empty(): return fail("identity_exhausted","Save identities are exhausted.")
	_allocated = high # Failed attempts burn identities in this owner lifetime.
	return target({"character":character,"slot":slot,"generation":high},_catalog.revision,previous,label)

func discover(scope: String, refresh := true) -> Dictionary:
	if scope.is_empty(): return fail("invalid_scope","A picker scope is required.")
	if busy: return fail("busy","A save transition is active.")
	if refresh:
		var recovered := recover()
		if not recovered.ok: return recovered
	if not _ready: return fail("recovery_required","Save authority is unavailable. Retry or go back.")
	var groups := {}
	for id in _catalog.slots:
		var r: Dictionary = _catalog.slots[id]
		var metadata: Dictionary = r.metadata.duplicate(true)
		var unknown_fields := []
		for field in ["character_name","slot_name"]:
			if not metadata.get(field) is String or metadata[field].strip_edges().is_empty() or metadata[field].length() > 256:
				unknown_fields.append(field)
				metadata[field] = "Unknown character" if field == "character_name" else "Unnamed save"
		if not metadata.get("known_location") is String or metadata.known_location.is_empty() or metadata.known_location.length() > 256:
			unknown_fields.append("known_location")
			metadata["known_location"] = "Unknown location"
		if not Bundle.real_instant(metadata.get("utc_unix_ms")): metadata["utc_unix_ms"] = ""
		if not _availability.has(id):
			var info := inspect(root.path_join(r.file))
			_availability[id] = preload("res://scripts/save/bundle_probe.gd").inspect_file(root.path_join(r.file),r) if info.ok and info.detail == "file" else {"available":false,"reason":"The committed file is missing or inaccessible. Restore the exact file or delete this slot.","preview":"placeholder"}
		var row := {"identity":r.identity.duplicate(true),"metadata":metadata,"unknown_fields":unknown_fields,"revision":_catalog.revision,"availability":_availability[id].duplicate(true)}
		var character: String = r.identity.character
		if not groups.has(character): groups[character] = {"character":character,"label":metadata.character_name,"unknown_label":"character_name" in unknown_fields,"slots":[]}
		groups[character].slots.append(row)
	var ordered: Array = groups.values()
	for group in ordered:
		group.slots.sort_custom(newer)
		group.label = group.slots[0].metadata.character_name
	ordered.sort_custom(func(a: Dictionary,b: Dictionary): return newer(a.slots[0],b.slots[0]))
	var directory := DirAccess.open(root)
	if directory == null: return fail("index_error","The save directory cannot be listed. Restore access and retry, or go back.")
	var live := {}
	for reference in _catalog.slots.values(): live[reference.file] = true
	var diagnostics := []
	if directory.list_dir_begin() != OK: return fail("index_error","The save directory cannot be listed. Restore access and retry, or go back.")
	var name := directory.get_next()
	while not name.is_empty():
		if not directory.current_is_dir() and (name.ends_with(".zip") or name.ends_with(".zip.staged")) and not live.has(name):
			if diagnostics.size() < MAX_SLOTS: diagnostics.append({"file":name,"reason":"Not catalog-authoritative; never offered as a slot."})
		name = directory.get_next()
	directory.list_dir_end()
	return {"ok":true,"kind":"empty" if ordered.is_empty() else "slots","scope":scope,"root":adapter.root,"revision":_catalog.revision,"groups":ordered,"warnings":_warnings.duplicate(),"diagnostics":diagnostics}

static func newer(a: Dictionary, b: Dictionary) -> bool:
	var x: String = a.metadata.get("utc_unix_ms","")
	var y: String = b.metadata.get("utc_unix_ms","")
	if x != y: return not x.is_empty() and (y.is_empty() or maximum(x,y) == x)
	for field in ["character","slot","generation"]:
		if a.identity[field] != b.identity[field]: return maximum(a.identity[field],b.identity[field]) == b.identity[field]
	return false

static func label_valid(value: Variant) -> bool:
	return value is String and not value.strip_edges().is_empty() and value.length() <= 256

static func valid_witness(w: Variant) -> bool:
	if not w is Dictionary or w.size() != 5 or w.get("schema") not in ["save-publication-intent-v1","save-publication-intent-v2"] or not valid(w.get("old")) or not valid(w.get("next")) or not w.get("retire") is Array or w.retire.size() > MAX_SLOTS or w.next.revision != IDs.successor(w.old.revision): return false
	if w.old.schema == "save-catalog-v2" and (w.next.schema != "save-catalog-v2" or maximum(w.old.sequence,w.next.sequence) != w.next.sequence): return false
	for r in w.retire:
		if not valid_reference(r): return false
	if w.get("candidate") == {}:
		# v2 permits catalog-only rename/delete; every retained payload reference
		# must be unchanged except its display label. No dummy generation exists.
		if w.schema != "save-publication-intent-v2": return false
		var changes := 0
		for id in w.next.slots:
			if not w.old.slots.has(id): return false
			var before: Dictionary = w.old.slots[id].duplicate(true)
			var after: Dictionary = w.next.slots[id]
			if before != after:
				before.metadata.slot_name = after.metadata.slot_name
				if before != after or not label_valid(after.metadata.slot_name): return false
				changes += 1
		for id in w.old.slots:
			if not w.next.slots.has(id):
				if w.old.slots[id] not in w.retire: return false
				changes += 1
		if changes != 1: return false
		var quick: Dictionary = w.old.quick.duplicate(true)
		for character in quick:
			if quick[character].slot != "0" and not w.next.slots.has(character+"/"+quick[character].slot): quick[character].slot = "0"
		return quick == w.next.quick
	return valid_reference(w.get("candidate")) and w.next.slots.get(key(w.candidate.identity)) == w.candidate

static func valid(value: Variant) -> bool:
	if not value is Dictionary or value.get("schema") not in ["save-catalog-v1","save-catalog-v2"] or value.size() != (5 if value.schema == "save-catalog-v2" else 4) or not IDs.valid(value.get("revision"),true) or not value.get("slots") is Dictionary or not value.get("quick") is Dictionary or value.slots.size() > MAX_SLOTS or value.quick.size() > MAX_SLOTS: return false
	if value.schema == "save-catalog-v2" and not IDs.valid(value.get("sequence"),true): return false
	var files := {}
	for id in value.slots:
		var r: Variant = value.slots[id]
		if not valid_reference(r) or key(r.identity) != id or files.has(r.file): return false
		if value.schema == "save-catalog-v2" and maximum(value.sequence,maximum(r.identity.slot,r.identity.generation)) != value.sequence: return false
		files[r.file] = true
	for character in value.quick:
		var q: Variant = value.quick[character]
		if not IDs.valid(character) or not q is Dictionary or q.size() != 2 or not IDs.valid(q.get("slot"),true) or not IDs.valid(q.get("number"),true): return false
		if q.slot != "0" and not value.slots.has(character+"/"+q.slot): return false
	return true

func point(name: String) -> void:
	if checkpoint.is_valid(): checkpoint.call(name)

func inspect(path: String) -> Dictionary:
	return adapter.platform("inspect",path)

func read(path: String, maximum := LIMIT) -> Dictionary:
	var info := inspect(path)
	if not info.ok: return fail("storage_unavailable","Cannot inspect "+path+". Restore access and retry.")
	if info.detail == "missing": return {"ok":true,"absent":true}
	if info.detail != "file": return fail("unsafe_path","Expected an ordinary owned file: "+path)
	var file := FileAccess.open(path,FileAccess.READ)
	if file == null: return fail("read_failed","Cannot open "+path+". Restore access and retry.")
	var length := file.get_length()
	if length > maximum: file.close(); return fail("input_limit","Storage input exceeds its bound: "+path)
	var bytes := file.get_buffer(length)
	file.close()
	if bytes.size() != length: return fail("read_failed","Incomplete read: "+path)
	return {"ok":true,"absent":false,"bytes":bytes}

func document(path: String) -> Dictionary:
	var result := read(path)
	if not result.ok or result.absent: return result
	var decoded := Plain.new().decode(result.bytes,100000)
	if not decoded.ok: return fail("corrupt_authority","Unreadable save authority at "+path+". Preserve the files; repair or restore this save area before retrying.")
	return {"ok":true,"absent":false,"value":decoded.value,"bytes":result.bytes}

func safe_root() -> bool:
	if adapter.root.is_empty() or root != adapter.root.path_join("saves"): return false
	var info := inspect(root)
	return info.ok and info.detail == "directory"

func recover(resolving := false) -> Dictionary:
	if _mutating: return fail("busy","A catalog transition is already active.")
	_mutating = true
	var result := _recover(resolving)
	_mutating = false
	return result

func _recover(resolving: bool) -> Dictionary:
	if _busy and not resolving: return fail("busy","Save publication must settle before recovery can run.")
	_ready = false
	_warnings.clear()
	if not safe_root(): return fail("storage_unavailable","The original leased save root is unavailable. Restore access and retry; the root will not change.")
	var active := document(root.path_join("catalog.json"))
	var intent := document(root.path_join("intent.json"))
	if not active.ok: return active
	if not intent.ok: return intent
	if active.absent:
		if not intent.absent: return fail("missing_authority","Catalog missing beside a publication witness. Preserve the save area and restore catalog authority; staging will not be promoted.")
		_catalog = empty_catalog()
		_authority_digest = ""
		index_generations()
		_witness = {}
		_ready = true
		return {"ok":true,"kind":"empty","warnings":[]}
	if active.value is Dictionary and active.value.get("schema") is String and active.value.schema not in ["save-catalog-v1","save-catalog-v2"]: return fail("unsupported_catalog","This save catalog format requires a compatible game version. Preserve the save area and reopen it with that version; no migration was attempted.")
	if not valid(active.value): return fail("corrupt_authority","Damaged save catalog. Preserve the save area and repair its catalog before retrying.")
	_catalog = active.value
	_authority_digest = Bundle.digest(active.bytes)
	_witness = {}
	if not intent.absent:
		var w: Variant = intent.value
		if w is Dictionary and w.get("schema") is String and w.schema not in ["save-publication-intent-v1","save-publication-intent-v2"]: return fail("unsupported_recovery","This publication recovery format requires a compatible game version. Preserve all files and reopen with that version.")
		if not valid_witness(w): return fail("corrupt_recovery","Publication witness is invalid. Preserve the save area; repair authority before retrying.")
		for r in w.retire:
			if not valid_reference(r): return fail("corrupt_recovery","Invalid cleanup ownership record. Preserve it for repair.")
		if _catalog != w.old and _catalog != w.next: return fail("uncertain_commit","Catalog matches neither witnessed revision. Preserve all files and repair authority before retrying.")
		_witness = w
	# Catalog/witness authority is independent of payload availability. A missing
	# generation never hides healthy slots and never becomes an empty collection.
	_availability.clear()
	_ready = true
	index_generations()
	var cleaned := _cleanup()
	if not cleaned.ok: _warnings.append(cleaned.reason)
	return {"ok":true,"kind":"recovered","revision":_catalog.revision,"warnings":_warnings.duplicate()}

func projection() -> Dictionary:
	if not _ready or _busy or _mutating: return fail("recovery_required","Save authority is pending recovery or publication.")
	return {"ok":true,"catalog":_catalog.duplicate(true),"warnings":_warnings.duplicate()}

func target(identity: Dictionary, revision: String, previous: String, label: String) -> Dictionary:
	if not _ready or _busy: return fail("busy","Save publication/recovery must finish first.")
	if not Bundle.identity(identity) or not IDs.valid(revision,true) or not IDs.valid(previous,true) or not label_valid(label): return fail("invalid_target","Exact stable identity, revision, prior generation and a nonblank slot label are required.")
	var old: Dictionary = _catalog.slots.get(key(identity),{})
	if revision != _catalog.revision or (old.get("identity",{}).get("generation","0") != previous) or (not old.is_empty() and old.identity.generation == identity.generation): return fail("stale_target","Catalog or selected generation changed. Select again.")
	if _generation_ids.has(identity.generation): return fail("reused_generation","A new generation identity is required.")
	return {"ok":true,"target":{"root":adapter.root,"identity":identity.duplicate(true),"catalog_revision":revision,"expected_generation":previous,"slot_name":label}}

func stage_document(name: String, value: Dictionary, operation: String) -> Dictionary:
	var bytes := Bundle.json_bytes(value)
	if bytes.size() > LIMIT: return fail("catalog_limit","Save catalog/recovery record exceeds its bound.")
	var path := root.path_join(name)
	var info := inspect(path)
	var stage_info := inspect(path+".staged")
	if not info.ok or info.detail not in ["missing","file"] or not stage_info.ok or stage_info.detail not in ["missing","file"]: return fail("unsafe_path","Save authority path is not an ordinary file.")
	var wrote: Dictionary = adapter.write_bytes(path+".staged",bytes,operation+"_stage")
	if not wrote.ok: return fail("stage_failed","Could not stage "+name+". Restore writable storage and retry.")
	point(operation+"_staged")
	var check := read(path+".staged")
	if not check.ok or check.get("absent",true) or check.bytes != bytes: return fail("stage_readback","Staged "+name+" failed exact readback.")
	return {"ok":true,"path":path,"staged":path+".staged"}

func prepare(target_value: Dictionary, encoded: Dictionary, quick: Dictionary) -> Dictionary:
	if _mutating: return fail("busy","A catalog transition is already active.")
	_mutating = true
	var result := _prepare(target_value,encoded,quick)
	_mutating = false
	return result

func _prepare(target_value: Dictionary, encoded: Dictionary, quick: Dictionary) -> Dictionary:
	if not _ready or _busy: return fail("busy","Publication/recovery is active.")
	var checked := target(target_value.identity,target_value.catalog_revision,target_value.expected_generation,target_value.slot_name)
	if not checked.ok or checked.target != target_value: return fail("stale_target","Exact reserved target no longer matches.")
	if not encoded.get("ok",false) or encoded.manifest.identity != target_value.identity: return fail("generation_mismatch","Encoded candidate differs from the reserved generation.")
	if _catalog.slots.size() >= MAX_SLOTS and not _catalog.slots.has(key(target_value.identity)): return fail("catalog_limit","Save slot bound reached.")
	var next := _catalog.duplicate(true)
	next.revision = IDs.successor(_catalog.revision)
	_allocated = maximum(_allocated,maximum(target_value.identity.slot,target_value.identity.generation))
	next.schema = "save-catalog-v2"
	next["sequence"] = _allocated
	if next.revision.is_empty(): return fail("revision_exhausted","Catalog revision exhausted.")
	if not quick.is_empty():
		var character: String = target_value.identity.character
		var old: Dictionary = _catalog.quick.get(character,{"slot":"0","number":"0"})
		if quick.size() != 3 or quick.get("expected") != old or quick.get("slot") != target_value.identity.slot or not IDs.valid(quick.get("number"),true) or quick.number not in [old.number,IDs.successor(old.number)]: return fail("stale_quick_fields","Checked designation/numbering no longer matches.")
		next.quick[character] = {"slot":quick.slot,"number":quick.number}
	var nonce := Crypto.new().generate_random_bytes(32).hex_encode().left(61)
	if nonce.length() != 61: return fail("identity_unavailable","A unique save filename could not be created. Retry with fresh input.")
	var candidate := {"identity":target_value.identity.duplicate(true),"file":"gen-"+nonce+".zip","sha256":Bundle.digest(encoded.bytes),"bytes":str(encoded.bytes.size()),"metadata":encoded.manifest.metadata.duplicate(true)}
	for name in [candidate.file,candidate.file+".staged"]:
		var info := inspect(root.path_join(name))
		if not info.ok or info.detail != "missing": return fail("candidate_collision","Unique candidate path is occupied; retry with fresh input.")
	var retire := []
	if not _witness.is_empty():
		for r in _witness.retire:
			var info := inspect(root.path_join(r.file))
			var stage_info := inspect(root.path_join(r.file)+".staged")
			if not info.ok or not stage_info.ok or info.detail != "missing" or stage_info.detail != "missing": retire.append(r.duplicate(true))
		if _catalog == _witness.old and not _witness.candidate.is_empty():
			var info := inspect(root.path_join(_witness.candidate.file))
			var stage_info := inspect(root.path_join(_witness.candidate.file)+".staged")
			if not info.ok or not stage_info.ok or info.detail != "missing" or stage_info.detail != "missing": retire.append(_witness.candidate.duplicate(true))
	var old: Dictionary = _catalog.slots.get(key(target_value.identity),{})
	if not old.is_empty(): retire.append(old.duplicate(true))
	next.slots[key(target_value.identity)] = candidate
	var intent := {"schema":"save-publication-intent-v1","old":_catalog.duplicate(true),"next":next,"candidate":candidate,"retire":retire}
	if retire.size() > MAX_SLOTS or not valid(next): return fail("cleanup_required","Pending cleanup/catalog bounds must be resolved before another publication.")
	# Establish explicit empty authority before the first intent. Missing authority
	# with a _witness is always corruption/uncertainty, never an empty-save fallback.
	if _catalog.revision == "0" and not FileAccess.file_exists(root.path_join("catalog.json")):
		var initial := stage_document("catalog.json",_catalog,"bootstrap")
		if not initial.ok: return initial
		point("bootstrap_before_replace")
		var initialized: Dictionary = adapter.replace(initial.staged,initial.path,"save_bootstrap")
		point("bootstrap_after_replace")
		var actual := document(initial.path)
		if not actual.ok or actual.get("absent",true) or actual.value != _catalog: _ready = false; return fail("recovery_required","Initial catalog commitment could not be verified. Retry recovery.")
	var staged := stage_document("intent.json",intent,"intent")
	if not staged.ok: return staged
	point("intent_before_replace")
	var published: Dictionary = adapter.replace(staged.staged,staged.path,"save_intent")
	point("intent_after_replace")
	var actual := document(staged.path)
	if not actual.ok or actual.get("absent",true) or actual.value != intent:
		_ready = false
		return fail("recovery_required","Publication ownership commitment is uncertain. Retry recovery before another save.")
	_witness = intent
	_busy = true
	return {"ok":true,"candidate":candidate.duplicate(true),"path":root.path_join(candidate.file)+".staged"}

func commit(target_value: Dictionary) -> Dictionary:
	if _mutating: return fail("busy","A catalog transition is already active.")
	_mutating = true
	var result := _commit(target_value)
	_mutating = false
	return result

func manage(identity: Dictionary, expected_revision: String, action: String, label := "") -> Dictionary:
	if _mutating or busy or not _ready: return fail("busy","Save authority is active or unavailable.")
	var checked := selected(identity,expected_revision)
	if not checked.ok: return checked
	if action not in ["rename","delete"]: return fail("invalid_request","Rename or permanent deletion required.")
	if action == "rename" and not label_valid(label): return fail("invalid_label","Enter a nonblank save name of at most 256 characters.")
	if action == "rename" and checked.reference.metadata.get("slot_name") is String and checked.reference.metadata.slot_name == label: return {"ok":true,"kind":"unchanged","committed":false,"reason":"The name is unchanged."}
	_mutating = true
	var result := _manage(checked.reference,action,label)
	_mutating = false
	return result

func _manage(reference: Dictionary, action: String, label: String) -> Dictionary:
	if not safe_root():
		_ready = false
		return fail("recovery_required","The original leased save root is unavailable. Restore access and retry recovery.")
	# Preserve pending owned retirement before replacing its witness. The old
	# catalog and all live references remain protected even when cleanup failed.
	var retire := pending_retirement()
	var next := _catalog.duplicate(true)
	next.schema = "save-catalog-v2"
	next["sequence"] = _allocated
	next.revision = IDs.successor(_catalog.revision)
	if next.revision.is_empty(): return fail("revision_exhausted","Catalog revision exhausted.")
	var id := key(reference.identity)
	if action == "rename": next.slots[id].metadata["slot_name"] = label
	else:
		next.slots.erase(id)
		retire.append(reference.duplicate(true))
		if next.quick.get(reference.identity.character,{}).get("slot") == reference.identity.slot: next.quick[reference.identity.character].slot = "0"
	var intent := {"schema":"save-publication-intent-v2","old":_catalog.duplicate(true),"next":next,"candidate":{},"retire":retire}
	if not valid_witness(intent): return fail("cleanup_required","Resolve pending cleanup or catalog bounds before changing this slot.")
	var prior := document(root.path_join("catalog.json"))
	if not prior.ok or prior.get("absent",true) or prior.value != _catalog:
		_ready = false
		return fail("recovery_required","Catalog changed externally. Refresh and select again.")
	var staged := stage_document("intent.json",intent,"intent")
	if not staged.ok: return staged
	point("intent_before_replace")
	adapter.replace(staged.staged,staged.path,"save_intent")
	point("intent_after_replace")
	var actual := document(staged.path)
	if not actual.ok or actual.get("absent",true) or actual.value != intent:
		_ready = false
		return fail("recovery_required","Management ownership is uncertain. Retry recovery before another operation.")
	_witness = intent
	_busy = true
	var result := _commit_catalog()
	if result.get("committed",false): result.reason = "Save renamed." if action == "rename" else "Save permanently deleted."
	return result

func pending_retirement() -> Array:
	if _witness.is_empty(): return []
	var candidates: Array = _witness.retire.duplicate(true)
	if _catalog == _witness.old and not _witness.candidate.is_empty(): candidates.append(_witness.candidate.duplicate(true))
	var retained := {}
	for reference: Dictionary in candidates:
		var final_info := inspect(root.path_join(reference.file))
		var stage_info := inspect(root.path_join(reference.file)+".staged")
		if not final_info.ok or not stage_info.ok or final_info.detail != "missing" or stage_info.detail != "missing": retained[reference.file] = reference
	return retained.values()

func _commit(target_value: Dictionary) -> Dictionary:
	if not _busy or not _ready or _witness.is_empty() or _witness.candidate.identity != target_value.identity or _witness.old != _catalog: return fail("stale_completion","Publication reservation retired.")
	if not safe_root(): _ready = false; return fail("recovery_required","Original save root unavailable; resolve authority before release.")
	var prior := document(root.path_join("catalog.json"))
	if not prior.ok or prior.get("absent",true) or prior.value != _witness.old: _ready = false; return fail("uncertain_commit","Catalog changed before commitment. Resolve authority before retrying.")
	var candidate: Dictionary = _witness.candidate
	var staged_path := root.path_join(candidate.file)+".staged"
	point("generation_before_replace")
	var moved: Dictionary = adapter.replace(staged_path,root.path_join(candidate.file),"save_generation")
	point("generation_after_replace")
	var generation := read(root.path_join(candidate.file),Bundle.Zip.MAX_ARCHIVE)
	if not generation.ok or generation.get("absent",true) or str(generation.bytes.size()) != candidate.bytes or Bundle.digest(generation.bytes) != candidate.sha256: return fail("generation_publish_failed","Generation could not be completed and verified. The old catalog remains authoritative.")
	return _commit_catalog()

func _commit_catalog() -> Dictionary:
	if not safe_root():
		_ready = false
		return fail("recovery_required","The original leased save root is unavailable. Restore access and retry recovery.")
	# Reopen before and after replacement. Native return codes are never authority.
	var prior := document(root.path_join("catalog.json"))
	if not prior.ok or prior.get("absent",true) or prior.value != _witness.old:
		_ready = false
		return fail("uncertain_commit","Catalog changed before commitment. Resolve authority before retrying.")
	var staged := stage_document("catalog.json",_witness.next,"catalog")
	if not staged.ok: return staged
	point("catalog_before_replace")
	# Once this call begins its return code is not authority. Always reopen.
	var replaced: Dictionary = adapter.replace(staged.staged,staged.path,"save_catalog")
	point("catalog_after_replace")
	_ready = false
	var actual := document(staged.path)
	if not actual.ok or actual.get("absent",true) or (actual.value != _witness.old and actual.value != _witness.next): return fail("uncertain_commit","Catalog commitment is uncertain. Restore storage access and retry recovery; conflicting work and lease release remain blocked.")
	_catalog = actual.value
	_authority_digest = Bundle.digest(actual.bytes)
	_availability.clear()
	index_generations()
	_ready = true
	point("catalog_resolved")
	return {"ok":_catalog == _witness.next,"committed":_catalog == _witness.next,"kind":"committed" if _catalog == _witness.next else "replace_failed","reason":"Save committed." if _catalog == _witness.next else "Catalog replacement failed; previous save preserved.","revision":_catalog.revision}

func cleanup() -> Dictionary:
	if _mutating or _busy: return fail("busy","Publication must settle before cleanup can be retried.")
	_mutating = true
	var result := _cleanup()
	_warnings = [] if result.ok else [result.reason]
	_mutating = false
	return result

func _cleanup() -> Dictionary:
	if not _ready: return fail("recovery_required","Resolve catalog authority before cleanup.")
	if not safe_root(): return fail("cleanup_pending","Original leased save directory is unavailable. Restore it before cleanup; files have been preserved.")
	if _witness.is_empty(): return {"ok":true}
	var retired: Array = _witness.retire.duplicate(true)
	if _catalog == _witness.old and not _witness.candidate.is_empty(): retired.append(_witness.candidate)
	var live := {}
	for r in _catalog.slots.values(): live[r.file] = true
	# Only the exact witnessed unique filenames, plus their staging partners.
	# No directory scan, recursive removal, backup retention or guessed ownership.
	var names := {}
	for r in retired:
		if not live.has(r.file): names[r.file] = true
		names[r.file+".staged"] = true
	if not _witness.candidate.is_empty(): names[_witness.candidate.file+".staged"] = true
	for name in names:
		if live.has(name): continue
		var path := root.path_join(name)
		var info := inspect(path)
		if not info.ok or info.detail not in ["missing","file"]: return fail("cleanup_pending","Save authority is resolved; cleanup needs ordinary owned-file access. Retry cleanup.")
		if info.detail == "missing": continue
		point("cleanup_before_remove")
		if adapter.faults.has("save_cleanup") or DirAccess.remove_absolute(path) != OK: return fail("cleanup_pending","Save authority is resolved; old/candidate file cleanup failed. Retry cleanup.")
		point("cleanup_after_remove")
	return {"ok":true}
