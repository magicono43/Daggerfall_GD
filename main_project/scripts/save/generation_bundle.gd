extends RefCounted
## Transport only: an accepted candidate is never a committed/catalog save.
const Zip = preload("res://scripts/save/stored_zip.gd")
const Plain = preload("res://scripts/save/bounded_json.gd")
const IDs = preload("res://scripts/item/identity_allocator.gd")
const Packages = preload("res://scripts/mod/package_library.gd")
const FORMAT := "daggerfall-gd-generation"
const VERSION := "1" # Original component and pre-QUEST generations.
const QUEST_VERSION := "2"
const QUEST := "base/quest"

static func supported(version: Variant) -> bool:
	return version in [VERSION,QUEST_VERSION]
const MAX_PREVIEW := 262144
const MANDATORY := ["base/character","base/movement","base/world","base/rules","base/time","base/item"]

static func failure(kind: String, reason: String) -> Dictionary:
	return {"ok":false,"kind":kind,"reason":reason}

static func identity(value: Variant) -> bool:
	if not value is Dictionary or value.size() != 3: return false
	for key in ["character","slot","generation"]:
		if not IDs.valid(value.get(key)): return false
	return true

static func record_id(value: Variant) -> bool:
	if not value is String or value.get_slice_count("/") != 2: return false
	return value.get_slice("/",0) in ["base","mod"] and Packages.valid_id(value.get_slice("/",1)) and Zip.safe_path(value)

static func real_instant(value: Variant) -> bool:
	return IDs.valid(value) and (value.length() < 19 or (value.length() == 19 and value <= "9223372036854775807"))

static func metadata(value: Variant) -> bool:
	if not value is Dictionary or not Plain.plain(value): return false
	if value.keys().any(func(key): return key not in ["character_name","slot_name","utc_unix_ms","game_clock","known_location"]): return false
	if not real_instant(value.get("utc_unix_ms")) or not value.get("game_clock") is Dictionary: return false
	for key in ["character_name","slot_name"]:
		if not value.get(key) is String or value[key].length() > 256: return false
	return not value.has("known_location") or (value.known_location is String and value.known_location.length() <= 256)

static func presentation_metadata(value: Variant, clock: Dictionary) -> Dictionary:
	# Display fields never identify the target or restore authoritative TIME.
	# Preserve availability when only these fields are unreadable (SAVE-002).
	var source: Dictionary = value if value is Dictionary else {}
	if source.get("game_clock") is Dictionary and source.game_clock != clock: return failure("metadata_mismatch","Metadata does not describe the captured TIME record.")
	var result := {"game_clock":clock.duplicate(true)}
	var recovered := []
	if not source.get("game_clock") is Dictionary: recovered.append("game_clock")
	for field in ["character_name","slot_name"]:
		if source.get(field) is String and not source[field].is_empty() and source[field].length() <= 256: result[field] = source[field]
		else:
			result[field] = "Unknown character" if field == "character_name" else "Unnamed slot"
			recovered.append(field)
	result["utc_unix_ms"] = source.utc_unix_ms if real_instant(source.get("utc_unix_ms")) else ""
	if result.utc_unix_ms.is_empty(): recovered.append("utc_unix_ms")
	if source.get("known_location") is String and source.known_location.length() <= 256: result["known_location"] = source.known_location
	elif source.has("known_location"): recovered.append("known_location")
	return {"ok":true,"metadata":result,"recovered":recovered}

static func digest(bytes: PackedByteArray) -> String:
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	if not bytes.is_empty(): hash.update(bytes)
	return hash.finish().hex_encode()

static func json_bytes(value: Variant) -> PackedByteArray:
	var detached: Variant = value.duplicate(true) if value is Dictionary or value is Array else value
	return JSON.stringify(Plain.normalize(detached),"",true,true).to_utf8_buffer()

static func preview_valid(bytes: PackedByteArray) -> bool:
	# Check dimensions before the native image decoder can allocate pixels.
	if bytes.size() < 33 or bytes.size() > MAX_PREVIEW or bytes.slice(0,8) != PackedByteArray([137,80,78,71,13,10,26,10]) or bytes.slice(12,16).get_string_from_ascii() != "IHDR": return false
	var width := int(bytes[16])*16777216+int(bytes[17])*65536+int(bytes[18])*256+bytes[19]
	var height := int(bytes[20])*16777216+int(bytes[21])*65536+int(bytes[22])*256+bytes[23]
	if width < 1 or width > 320 or height < 1 or height > 200: return false
	# PNG may not replace its sole IHDR with a second allocation request.
	var at := 8
	var headers := 0
	while at+12 <= bytes.size():
		var length := int(bytes[at])*16777216+int(bytes[at+1])*65536+int(bytes[at+2])*256+bytes[at+3]
		if length > MAX_PREVIEW or at+12+length > bytes.size(): return false
		var type := bytes.slice(at+4,at+8).get_string_from_ascii()
		# Exclude compressed ancillary metadata (e.g. iCCP/zTXt) whose expansion
		# is unrelated to the already bounded pixel dimensions.
		if type not in ["IHDR","PLTE","tRNS","sRGB","IDAT","IEND"]: return false
		if type == "IHDR" and (length != 13 or bytes[at+16] != 8 or bytes[at+17] not in [0,2,3,4,6] or bytes[at+18] != 0 or bytes[at+19] != 0 or bytes[at+20] > 1): return false
		if type == "PLTE" and (length == 0 or length > 768 or length%3 != 0): return false
		if type == "tRNS" and length > 256: return false
		if type == "sRGB" and (length != 1 or bytes[at+8] > 3): return false
		var expected_crc := int(bytes[at+8+length])*16777216+int(bytes[at+9+length])*65536+int(bytes[at+10+length])*256+bytes[at+11+length]
		if Zip.crc(bytes.slice(at+4,at+8+length)) != expected_crc: return false
		if type == "IHDR": headers += 1
		if headers != 1 or type in ["acTL","fcTL","fdAT"]: return false
		at += length+12
		if type == "IEND": return length == 0 and at == bytes.size()
	return false

# Whole records read by each native save_validate_links implementation,
# starting with its own. Include conditional and indirect consumers (e.g.
# CHAR exposure reads MOVE, source support reads LOC, and issued IDs use
# ITEM counters). A change to those reads must update this list and coverage.
# The script AND participant must match. Replacements, derived scripts and
# undeclared participants keep the whole detached packet.
const LINK_RECORDS := {
	"res://scripts/char/native_persistence.gd":[
		"base/character","base/active-effects","base/item","base/movement","base/time","base/world"],
	"res://scripts/char/notebook.gd":["base/notebook","base/character","base/time"],
	"res://scripts/combat/archery_native.gd":["base/arrows","base/item","base/rules","base/world"],
	"res://scripts/combat/corpse_persistence.gd":["base/corpse","base/character","base/item","base/mechanisms","base/npc","base/world"],
	"res://scripts/combat/native_persistence.gd":["base/rules","base/character","base/movement","base/npc","base/world"],
	"res://scripts/fact/standing.gd":["base/standing","base/character","base/placed","base/time"],
	"res://scripts/item/magic_utility_native.gd":["base/item-utility","base/item","base/time"],
	"res://scripts/loc/automap.gd":["base/automap","base/character","base/world"],
	"res://scripts/loc/mechanism_persistence.gd":["base/mechanisms","base/world"],
	"res://scripts/magic/conditions_native.gd":["base/conditions","base/active-effects","base/character","base/item","base/time"],
	"res://scripts/magic/native_persistence.gd":["base/magic","base/active-effects","base/character","base/item","base/time"],
	"res://scripts/magic/object_native.gd":["base/object-spells","base/character","base/magic","base/npc","base/time"],
	"res://scripts/magic/recall.gd":["base/recall","base/character"],
	"res://scripts/magic/timed_native.gd":["base/active-effects","base/character","base/item","base/time"],
	"res://scripts/move/interaction_persistence.gd":["base/interaction","base/character","base/corpse","base/item"],
	"res://scripts/move/native_persistence.gd":[
		"base/movement","base/active-effects","base/character","base/mechanisms","base/npc","base/rules","base/world"],
	"res://scripts/npc/civilian_native.gd":["base/civilians","base/character","base/movement","base/npc","base/world"],
	"res://scripts/npc/native_persistence.gd":[
		"base/npc","base/character","base/corpse","base/item","base/movement","base/quest","base/world"],
	"res://scripts/npc/placed_native.gd":[
		"base/placed","base/character","base/civilians","base/npc","base/quest","base/standing","base/time","base/world"],
	"res://scripts/npc/spellcasting_native.gd":["base/enemy-spells","base/magic","base/npc"],
	"res://scripts/quest/dungeon_flags.gd":["base/dungeon-flags","base/character"],
	"res://scripts/world/local_session.gd":[
		"base/world","base/economy","base/item","base/item-utility","base/mechanisms","base/movement","base/npc","base/quest","base/rules","base/time"],
}

## Bind to one already bounded, locally validated set for this synchronous
## join pass. Never freeze the source or share a validator's mutable copy.
## Single-consumer records (notably notebook) need no read-only traversal.
static func link_reader(payloads: Dictionary) -> Callable:
	var uses := {}
	for records: Array in LINK_RECORDS.values():
		for record: String in records:
			uses[record] = uses.get(record,0)+1
	var shared := {}
	return func(id: String, owner: Object) -> Dictionary:
		return _link_input(id,payloads,owner,uses,shared)

static func _freeze(value: Variant) -> void:
	# Dictionary and Array read-only flags are shallow. Plain excludes
	# cycles, objects and other mutable types before this point.
	var dictionary := value is Dictionary
	for entry: Variant in value:
		var child: Variant = value[entry] if dictionary else entry
		if child is Array or child is Dictionary: _freeze(child)
	value.make_read_only()

## Standalone callers keep a fully mutable private copy.
static func link_input(id: String, payloads: Dictionary, owner: Object = null) -> Dictionary:
	return _link_input(id,payloads,owner,{},{})

static func _link_input(id: String, payloads: Dictionary, owner: Object, uses: Dictionary, shared: Dictionary) -> Dictionary:
	var script: Script = owner.get_script() if is_instance_valid(owner) else null
	if script == null: return payloads.duplicate(true)
	if id == QUEST and script.resource_path == "res://scripts/quest/native.gd":
		return _quest_links(payloads)
	var records: Array = LINK_RECORDS.get(script.resource_path,[])
	if records.is_empty() or records[0] != id: return payloads.duplicate(true)
	var selected := {}
	for record: String in records:
		if not payloads.has(record): continue
		if uses.get(record,0) < 2:
			selected[record] = payloads[record].duplicate(true)
			continue
		if not shared.has(record):
			var detached: Dictionary = payloads[record].duplicate(true)
			_freeze(detached)
			shared[record] = detached
		selected[record] = shared[record]
	return selected

# QUEST joins need only a few projections of large peers.
static func _quest_links(p: Dictionary) -> Dictionary:
	var result := {QUEST:p[QUEST],"base/time":p["base/time"]}
	for key in p:
		if key in result: continue
		result[key] = {}
	var fields := {"base/item":["possessions","native","counters","collection_serial"],
		"base/magic":["casting"],"base/world":["geography","knowledge"],"base/placed":["people","changes","reservations"],
		"base/standing":["membership","values","politics"]}
	if not p[QUEST].state.is_empty() and p[QUEST].state.get("foes",[]).size()>0:
		fields["base/character"] = ["records"]
		fields["base/npc"] = ["actors","records"]
		fields["base/world"].append("population")
		fields["base/corpse"] = ["deaths"]
	for owner in fields:
		if not p.has(owner): continue
		for field in fields[owner]:
			if p[owner].has(field): result[owner][field] = p[owner][field]
	if not p[QUEST].state.is_empty() and not p[QUEST].state.items.answers.is_empty():
		result["base/item"].contexts = {"m2-player:player":p["base/item"].contexts.get("m2-player:player",{})}
	result["base/world"].knowledge = {"discovery":p["base/world"].get("knowledge",{}).get("discovery",{})}
	return result.duplicate(true)

func encode(snapshot: Dictionary, contracts: Dictionary, preview: Dictionary = {}) -> Dictionary:
	return _encode(snapshot,contracts,preview,false)

## Worker only. SAVE already validated both numeric forms under the hold.
## Preserve the exact canonical bytes independently of the ZIP buffers.
## The round trip must still decode every owner and reserialize its value.
func encode_captured(snapshot: Dictionary, preview: Dictionary) -> Dictionary:
	return _encode(snapshot,{},preview,true)

static func _attestation(record: Dictionary, bytes: PackedByteArray) -> Dictionary:
	var expected := bytes.duplicate()
	return {"schema":record.schema,"required":record.required,"recovery":record.recovery,
		"validate":func(value: Dictionary): return {"ok":json_bytes(value)==expected}}

func _encode(snapshot: Dictionary, contracts: Dictionary, preview: Dictionary, captured: bool) -> Dictionary:
	if not Plain.plain(snapshot) or not identity(snapshot.get("identity")) or not metadata(snapshot.get("metadata")) or not snapshot.get("compatibility") is Dictionary or not snapshot.get("records") is Dictionary: return failure("invalid_snapshot","A detached bounded snapshot is required.")
	if snapshot.records.has("base/notebook") and not snapshot.records.has(QUEST): return failure("missing_required","Native writes require base/quest.")
	var entries := {}
	var declarations := {}
	for id in snapshot.records:
		if not record_id(id): return failure("invalid_record","Stable base owner or mod package identity required.")
		var record: Variant = snapshot.records[id]
		if not record is Dictionary or record.size() != 4 or not record.get("schema") is String or record.schema.is_empty() or record.schema.length() > 128 or not record.get("required") is bool or not record.get("recovery") is String: return failure("invalid_record","Explicit versioned owner declaration required.")
		var omitted: bool = record.get("payload") == null and not record.required and not record.recovery.is_empty()
		if not omitted and not record.get("payload") is Dictionary: return failure("invalid_record","Required owner payload is unavailable.")
		var path: String = id+".json"
		var bytes := PackedByteArray() if omitted else json_bytes(record.payload)
		if bytes.size() > Plain.MAX_BYTES: return failure("json_limit","Owner payload exceeds transport bound.")
		if captured: contracts[id] = _attestation(record,bytes)
		if not omitted: entries[path] = bytes
		declarations[id] = {"schema":record.schema,"required":record.required,"recovery":record.recovery,"path":path,"bytes":str(bytes.size()),"sha256":digest(bytes)}
	var manifest := {"native":FORMAT,"base_format":QUEST_VERSION if declarations.has(QUEST) else VERSION,"manifest_schema":"generation-manifest-v1","identity":snapshot.identity,"metadata":snapshot.metadata,"compatibility":snapshot.compatibility,"records":declarations,"preview":{"state":"absent"}}
	if preview.size() == 3 and preview.get("identity") == snapshot.identity and preview.get("world_only") == true and typeof(preview.get("world_only")) == TYPE_BOOL and preview.get("png") is PackedByteArray and preview_valid(preview.png):
		entries["preview.png"] = preview.png
		manifest.preview = {"state":"present","identity":snapshot.identity,"path":"preview.png","bytes":str(preview.png.size()),"sha256":digest(preview.png)}
	entries["manifest.json"] = json_bytes(manifest)
	var encoded := Zip.encode(entries)
	if not encoded.ok: return encoded
	var checked := decode(encoded.bytes,contracts,snapshot.compatibility,snapshot.identity)
	if not checked.ok: return checked
	return {"ok":true,"kind":"encoded_candidate","committed":false,"bytes":encoded.bytes,"manifest":checked.manifest,"disclosures":checked.disclosures}

func decode(bytes: PackedByteArray, contracts: Dictionary, compatibility: Dictionary, expected: Dictionary) -> Dictionary:
	if not identity(expected) or not Plain.plain(compatibility): return failure("invalid_context","Exact expected generation and compatibility required.")
	var archive := Zip.decode(bytes)
	if not archive.ok: return archive
	var entries: Dictionary = archive.entries
	if not entries.has("manifest.json"): return failure("missing_required","Generation manifest is missing.")
	if "manifest.json" in archive.corrupt: return failure("corrupt_required","Generation manifest integrity failed.")
	var decoded := Plain.new().decode(entries["manifest.json"])
	if not decoded.ok: return decoded
	var m: Variant = decoded.value
	var remaining: int = Plain.MAX_VALUES-decoded.values
	if not m is Dictionary or m.get("native") != FORMAT: return failure("not_native","Not a native generation bundle.")
	if not supported(m.get("base_format")) or m.get("manifest_schema") != "generation-manifest-v1": return failure("unsupported_version","Unsupported base generation format.")
	if not identity(m.get("identity")) or m.identity != expected: return failure("generation_mismatch","The bundle does not identify the expected generation.")
	if m.keys().any(func(key): return key not in ["native","base_format","manifest_schema","identity","metadata","compatibility","records","preview"]) or not m.get("records") is Dictionary or not m.get("preview") is Dictionary: return failure("malformed_manifest","Malformed generation declarations.")
	if m.get("compatibility") != compatibility: return failure("unavailable_content","Required resolved content/source compatibility is unavailable.")
	if m.base_format==QUEST_VERSION:
		var quest: Variant = m.records.get(QUEST)
		if not quest is Dictionary or quest.get("required")!=true or quest.get("recovery")!="":
			return failure("missing_required","Format 2 requires base/quest without recovery.")
	elif m.records.has(QUEST):
		return failure("unsupported_version","Format 1 cannot declare base/quest.")
	for id in MANDATORY:
		if not m.records.get(id) is Dictionary or m.records[id].get("required") != true: return failure("missing_required","Required participant missing: "+id)
	for id in contracts:
		if contracts[id].get("required",false) and (not m.records.get(id) is Dictionary or m.records[id].get("required") != true): return failure("missing_required","Current required participant missing: "+id).merged({"participant":id})
	var allowed := {"manifest.json":true}
	var payloads := {}
	var disclosures := []
	for id in m.records:
		var r: Variant = m.records[id]
		if not record_id(id) or not r is Dictionary or r.size() != 6 or not r.get("schema") is String or r.schema.is_empty() or r.schema.length() > 128 or not r.get("required") is bool or not r.get("recovery") is String or r.get("path") != id+".json" or not r.get("bytes") is String or not r.get("sha256") is String or r.sha256.length() != 64: return failure("malformed_manifest","Invalid participant declaration.")
		allowed[r.path] = true
		var issue := ""
		var detail := ""
		var contract: Variant = contracts.get(id)
		if not contract is Dictionary or not contract.get("validate") is Callable or not contract.validate.is_valid(): issue = "missing_required_owner"
		elif contract.get("schema") != r.schema: issue = "unsupported_participant_version"
		elif not entries.has(r.path): issue = "missing_required"
		elif r.path in archive.corrupt or str(entries[r.path].size()) != r.bytes or digest(entries[r.path]) != r.sha256: issue = "corrupt_required"
		else:
			var payload := Plain.new().decode(entries[r.path],remaining)
			if not payload.ok: issue = payload.kind
			elif not payload.value is Dictionary: issue = "invalid_payload"
			else:
				remaining -= payload.values
				var checked: Variant = contract.validate.call(payload.value.duplicate(true))
				if not checked is Dictionary or typeof(checked.get("ok")) != TYPE_BOOL or not checked.ok: issue = str(checked.get("kind","invalid_payload")) if checked is Dictionary else "invalid_payload"
				else: payloads[id] = payload.value
				if id in ["base/standing",QUEST] and checked is Dictionary and not issue.is_empty(): detail = " "+str(checked.get("reason",""))
		if not issue.is_empty():
			if r.required or not contract is Dictionary or r.recovery.is_empty() or contract.get("recovery") != r.recovery: return failure(issue,"Participant "+id+" rejected: "+issue+detail)
			disclosures.append({"participant":id,"policy":r.recovery,"reason":issue})
	if payloads.has(QUEST) and payloads[QUEST].get("identity")!=expected:
		return failure("generation_mismatch","base/quest belongs to another generation.")
	var preview := PackedByteArray()
	var display := presentation_metadata(m.get("metadata"),payloads["base/time"])
	if not display.ok: return display
	m["metadata"] = display.metadata
	if not display.recovered.is_empty(): disclosures.append({"participant":"metadata","policy":"display-unknown-v1","reason":"display_fields_unavailable","fields":display.recovered})
	var p: Dictionary = m.preview
	if p.get("state") == "present":
		allowed["preview.png"] = true
		if p.size() == 5 and p.get("identity") == expected and p.get("path") == "preview.png" and entries.has("preview.png") and "preview.png" not in archive.corrupt:
			var data: PackedByteArray = entries["preview.png"]
			if p.get("bytes") == str(data.size()) and p.get("sha256") == digest(data) and preview_valid(data): preview = data
		if preview.is_empty(): disclosures.append({"participant":"preview","policy":"placeholder","reason":"unavailable_or_mismatched"})
	elif p != {"state":"absent"}: return failure("malformed_manifest","Unknown preview declaration.")
	for path in entries:
		if not allowed.has(path): return failure("undeclared_entry","Archive contains an undeclared entry.")
	return {"ok":true,"kind":"validated_candidate","committed":false,"manifest":m,"payloads":payloads,"preview":preview,"disclosures":disclosures}

func read_file(path: String, contracts: Dictionary, compatibility: Dictionary, expected: Dictionary) -> Dictionary:
	var file := FileAccess.open(path,FileAccess.READ)
	if file == null: return failure("read_failed","Generation bundle could not be opened.")
	var length := file.get_length()
	if length > Zip.MAX_ARCHIVE: return failure("archive_limit","Generation bundle exceeds the input bound.")
	var bytes := file.get_buffer(length)
	if bytes.size() != length: return failure("read_failed","Generation bundle read was incomplete.")
	return decode(bytes,contracts,compatibility,expected)
