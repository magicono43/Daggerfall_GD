extends RefCounted
## Isolated worker input: value data only. No CORE, owner, scene, render,
## leased adapter, or live validator Callable crosses this boundary.
const Bundle = preload("res://scripts/save/generation_bundle.gd")
var snapshot := {}
var preview := {} # Detached verified PNG bytes and exact generation only.
var bytes := PackedByteArray()
var path := ""
var fault := ""

func encode() -> Dictionary:
	var contracts := {}
	for id in snapshot.records:
		var record: Dictionary = snapshot.records[id]
		var attested: PackedByteArray = Bundle.json_bytes(record.payload)
		contracts[id] = {"schema":record.schema,"required":record.required,"recovery":record.recovery,"validate":func(value: Dictionary): return {"ok":Bundle.json_bytes(value) == attested}}
	return Bundle.new().encode(snapshot,contracts,preview)

func stage() -> Dictionary:
	if fault == "write": return {"ok":false,"kind":"candidate_write","reason":"Controlled candidate write failure."}
	var file := FileAccess.open(path,FileAccess.WRITE)
	if file == null: return {"ok":false,"kind":"candidate_write","reason":"Candidate file cannot be opened. Restore writable storage and retry."}
	file.store_buffer(bytes.slice(0,bytes.size()/2) if fault == "short" else bytes)
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK: return {"ok":false,"kind":"candidate_write","reason":"Candidate write failed. Restore writable storage and retry."}
	var input := FileAccess.open(path,FileAccess.READ)
	if input == null: return {"ok":false,"kind":"candidate_read","reason":"Candidate cannot be reopened."}
	var length := input.get_length()
	if length != bytes.size() or length > Bundle.Zip.MAX_ARCHIVE: input.close(); return {"ok":false,"kind":"candidate_read","reason":"Candidate length differs from its validated bytes."}
	var readback := input.get_buffer(length)
	input.close()
	if fault == "read" or readback != bytes: return {"ok":false,"kind":"candidate_read","reason":"Candidate exact readback failed."}
	var decoded := Bundle.Zip.decode(readback)
	if fault == "validate" or not decoded.ok or not decoded.corrupt.is_empty(): return {"ok":false,"kind":"candidate_validation","reason":"Staged archive integrity validation failed."}
	return {"ok":true}
