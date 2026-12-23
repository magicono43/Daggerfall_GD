extends RefCounted
## Disposable local accelerators for the pinned classic edition. Nothing read
## from the cache supplies its own trust anchors, schemas or live tickets.
const VERSION := "launch-baseline-v1"
const PINS := {
	"geography.inputs":{"bytes":23931464,"hash":"d22a2a49a18482fa45164e075c3534bc392d70251343af1b6ed42102a906f16a","original":"479d24d8f75778bfe2f4d75bda30556b22f3bdb1e4758d8efad3c3c3537b553f"},
	"layout.inputs":{"bytes":39703376,"hash":"0d2d1193886d5c209bd2e9a884f9132ad75044224a5264c74480c3111d801623","original":"5c91b79e56a64cb298005fc4022803462de5aa7c28e32d584e0833a87cc2e912"}
}
const GENERATORS := ["actor_input_formats","bsa_reader","classic_access","geography_formats","geography_source_reader","geography_inputs","layout_formats","layout_inputs","m2_layout_inputs","shipped_baseline"]
const GENERATOR_HASH := "e4ef7c406377738d9837b3a539bca75791934a002e424ffdeb9dd8eafecd6340"
var storage: StartupStorageAdapter
var metrics := {}
var generator_digest := "" # Report the actual eligibility input, even on mismatch.
var _read_lock := Mutex.new()
var _root := ""
var _writer: Thread
var _writing := ""

static func supported_engine() -> bool:
	return Engine.get_version_info().hash.begins_with("ed1daf0bf")

func _init(adapter: StartupStorageAdapter) -> void:
	storage = adapter
	if storage.root.is_empty() or not supported_engine(): return
	var directory := storage.root.path_join("cache")
	if _kind(directory) != "directory": return
	var code := ""
	for name in GENERATORS:
		var path := "res://scripts/data/"+str(name)+".gd"
		if not FileAccess.file_exists(path): return
		code += FileAccess.get_file_as_string(path).replace("\r\n","\n").sha256_text()
	generator_digest = code.sha256_text()
	if generator_digest != GENERATOR_HASH: return
	_root = directory

func _kind(path: String) -> String:
	var state := storage.platform("inspect",path)
	return state.detail if state.ok else "unavailable"

func path_for(domain: String) -> String:
	return _root.path_join(VERSION+"-"+domain+".bin")

static func _digest(bytes: PackedByteArray) -> String:
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(bytes)
	return hash.finish().hex_encode()

func read(domain: String) -> Dictionary:
	if _root.is_empty() or not PINS.has(domain): return {}
	var started := Time.get_ticks_usec()
	var data := _read(domain)
	# Independent geography and layout reads can complete concurrently.
	_read_lock.lock()
	metrics[domain] = {"hit":not data.is_empty(),"read_usec":Time.get_ticks_usec()-started}
	_read_lock.unlock()
	return data

func _read(domain: String) -> Dictionary:
	var path := path_for(domain)
	if _kind(_root) != "directory" or _kind(path) != "file": return {}
	var file := FileAccess.open(path,FileAccess.READ)
	var pin: Dictionary = PINS[domain]
	if file == null or file.get_length() != pin.bytes: return {}
	var bytes := file.get_buffer(pin.bytes)
	file.close()
	# Check the exact bounded, known plain-data encoding *before* decoding.
	if bytes.size() != pin.bytes or _digest(bytes) != pin.hash: return {}
	var data: Variant = bytes_to_var(bytes)
	if not data is Dictionary or not data.get("rows") is Dictionary or data.rows.is_empty(): return {}
	if domain == "layout.inputs" and not data.get("profile") is Dictionary: return {}
	return data

func store(baseline: RefCounted, resources: Dictionary, original: String) -> void:
	var domain: String = baseline.domain
	var profile: Dictionary = baseline.profile
	if _root.is_empty() or not PINS.has(domain) or original != PINS[domain].original: return
	if storage.before_replace.is_valid(): return # Never dispatch an external callback here.
	var started := Time.get_ticks_usec()
	var resource: Dictionary = resources[domain+":"+baseline.path]
	var rows := {}
	for id: String in resource.records: rows[id] = resource.records[id].value
	var data := {"rows":rows}
	if domain == "layout.inputs": data.profile = profile
	var bytes := var_to_bytes(data)
	var encoded := Time.get_ticks_usec()-started
	# Serialize on the candidate owner. Only detached bytes cross to the
	# writer. Overlap verification and durable replacement with remaining DATA.
	finish_write()
	metrics[domain] = {"hit":false,"written":false,"bytes":bytes.size(),"encode_usec":encoded}
	_writer = Thread.new()
	_writing = domain
	if _writer.start(_publish.bind(domain,bytes)) != OK:
		_writer = null
		_writing = ""

func _publish(domain: String, bytes: PackedByteArray) -> Dictionary:
	var started := Time.get_ticks_usec()
	var path := path_for(domain)
	var wrote := false
	if bytes.size() == PINS[domain].bytes and _digest(bytes) == PINS[domain].hash:
		if _kind(_root) == "directory" and _kind(path) in ["missing","file"] and _kind(path+".staged") in ["missing","file"]:
			wrote = storage.publish_bytes(path,bytes,"launch_cache").ok
	return {"written":wrote,"write_usec":Time.get_ticks_usec()-started}

func finish_write() -> void:
	if _writer == null: return
	var started := Time.get_ticks_usec()
	var outcome: Variant = _writer.wait_to_finish()
	var report: Dictionary = metrics[_writing]
	report.wait_usec = Time.get_ticks_usec()-started
	if outcome is Dictionary: report.merge(outcome,true)
	_writer = null
	_writing = ""
