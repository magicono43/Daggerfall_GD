extends SceneTree
## Narrow protocol child. Real Windows lease/replacement and catalog policy;
## deliberately minimal native transport bytes, never owner reconstruction.
const Catalog = preload("res://scripts/save/publication_catalog.gd")
const Bundle = preload("res://scripts/save/generation_bundle.gd")
var fixture := {}
var catalog: RefCounted
var adapter: RefCounted
var initial := {}
var checks := []

func _init() -> void:
	call_deferred("run")

func check(name: String, expected: Variant, actual: Variant) -> void:
	checks.append({"scenario":name,"expected":expected,"actual":actual})

func write(path: String, value: Dictionary) -> void:
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify(value))
	file.close()

func boundary(name: String) -> void:
	if name != fixture.get("boundary",""): return
	var intent_path: String = catalog.root.path_join("intent.json.staged")
	if not FileAccess.file_exists(intent_path): intent_path = catalog.root.path_join("intent.json")
	var witness: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(intent_path))
	write(fixture.sandbox.path_join("ready.json"),{"boundary":name,"old":initial,"next":witness.next})
	while true: OS.delay_msec(20) # Only the owning harness terminates this child.

func publish(_append: bool) -> Dictionary:
	var q: Dictionary = catalog.quick_record("1")
	var allocated: Dictionary = catalog.allocate("1","Protocol quicksave "+Bundle.IDs.successor(q.number))
	if not allocated.ok: return allocated
	var metadata := {"character_name":"Protocol character","slot_name":allocated.target.slot_name,"utc_unix_ms":"1796083200000","game_clock":{"timestamp":"0"}}
	var manifest := {"native":Bundle.FORMAT,"base_format":Bundle.VERSION,"manifest_schema":"generation-manifest-v1","identity":allocated.target.identity,"metadata":metadata}
	var encoded: Dictionary = Bundle.Zip.encode({"manifest.json":Bundle.json_bytes(manifest)})
	encoded["manifest"] = manifest
	var prepared: Dictionary = catalog.prepare(allocated.target,encoded,{"expected":q,"slot":allocated.target.identity.slot,"number":Bundle.IDs.successor(q.number)})
	if not prepared.ok: return prepared
	var file := FileAccess.open(prepared.path,FileAccess.WRITE)
	file.store_buffer(encoded.bytes)
	file.close()
	catalog.point("candidate_validated")
	return catalog.commit(allocated.target)

func run() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--slot-process="): fixture = JSON.parse_string(FileAccess.get_file_as_string(argument.trim_prefix("--slot-process=")))
	adapter = preload("res://scripts/startup/storage_adapter.gd").new()
	var leased: Dictionary = adapter.acquire(fixture.sandbox.path_join("user"))
	check("Windows lease acquired",true,leased.ok)
	if not leased.ok: finish(); return
	adapter.directory(adapter.root.path_join("saves"))
	catalog = Catalog.new(adapter,adapter.root.path_join("saves"))
	var recovered: Dictionary = catalog.recover()
	check("authority recovers",true,recovered.ok)
	if not recovered.ok: finish(); return
	initial = catalog.catalog
	if fixture.action == "reopen":
		check("fresh reopen exact authority",fixture.expected,catalog.catalog)
		var complete := true
		for reference: Dictionary in catalog.catalog.slots.values():
			var payload: Dictionary = catalog.read(catalog.root.path_join(reference.file),Bundle.Zip.MAX_ARCHIVE)
			complete = payload.ok and not payload.get("absent",true) and str(payload.bytes.size()) == reference.bytes and Bundle.digest(payload.bytes) == reference.sha256 and complete
		check("fresh reopen selected payloads complete",true,complete)
		check("fresh reopen no pending mutation",false,catalog.busy)
		check("unrelated bytes preserved","protocol unrelated",FileAccess.get_file_as_string(catalog.root.path_join("unrelated.bin")))
		finish(); return
	if fixture.action == "seed":
		var file := FileAccess.open(catalog.root.path_join("unrelated.bin"),FileAccess.WRITE)
		file.store_string("protocol unrelated"); file.close()
	var result: Dictionary
	catalog.checkpoint = boundary
	if fixture.action in ["seed","append"]: result = publish(fixture.action == "append")
	elif fixture.action == "sequence":
		var succeeded := true
		for i in 2:
			var appended := publish(true)
			succeeded = appended.get("committed",false) and succeeded
			catalog.settle()
		check("sequence publications commit",true,succeeded)
		check("three permanent append slots",3,catalog.catalog.slots.size())
		result = catalog.manage(initial.slots.values()[0].identity,catalog.revision(),"delete")
		check("durable sequence after earlier deletion","3",catalog.quick_record("1").number)
	else:
		var identity: Dictionary = initial.slots.values()[0].identity
		result = catalog.manage(identity,initial.revision,fixture.action,"Renamed protocol")
	var cleanup: Dictionary = catalog.settle() if catalog.ready else {"ok":false}
	check("mutation commitment",fixture.get("commit",true),result.get("committed",false))
	check("cleanup outcome",fixture.get("cleanup",true),cleanup.ok)
	write(fixture.sandbox.path_join("outcome.json"),result)
	finish()

func finish() -> void:
	var ok := true
	for value: Dictionary in checks:
		if value.expected is Dictionary: ok = ok and Bundle.json_bytes(value.expected) == Bundle.json_bytes(value.actual)
		else: ok = ok and value.expected == value.actual
	var result := {"ok":ok,"checks":checks,"count":checks.size(),"catalog":catalog.catalog if catalog != null else {},"engine":Engine.get_version_info(),"display":DisplayServer.get_name()}
	write(fixture.sandbox.path_join("result.json"),result)
	if adapter != null: adapter.release()
	catalog = null
	adapter = null
	quit(0 if ok else 1)
