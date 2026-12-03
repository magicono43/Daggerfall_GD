extends "res://tests/item_construction_cases.gd"
const Bundle = preload("res://scripts/save/generation_bundle.gd")
const Zip = preload("res://scripts/save/stored_zip.gd")
const Plain = preload("res://scripts/save/bounded_json.gd")
var core: SessionLifecycle
var candidate := {}
var validators := {}
var owners := {}
var serial := 0
var encoder := Bundle.new()

func check(id: String, expected: Variant, actual: Variant) -> void:
	if expected is PackedByteArray and actual is PackedByteArray:
		super.check(id,Bundle.digest(expected),Bundle.digest(actual))
	elif (expected is Dictionary or expected is Array) and (actual is Dictionary or actual is Array):
		super.check(id,Bundle.digest(Bundle.json_bytes(expected)),Bundle.digest(Bundle.json_bytes(actual)))
	else: super.check(id,expected,actual)

class Owner:
	extends RefCounted
	var revision := "1"
	var payload := {"value":7}
	var labels := {}
	var mutate := Callable()
	var reject := false
	func save_revision(_scope: String) -> String: return revision
	func save_capture(_context: Dictionary) -> Dictionary:
		if mutate.is_valid():
			var callback := mutate
			mutate = Callable()
			callback.call()
		return {"ok":not reject,"payload":payload,"labels":labels}
	func save_validate(value: Dictionary) -> Dictionary:
		return {"ok":not reject and value.size() == 1 and value.get("value") is int,"kind":"invalid_controlled_payload"}
	func save_restore_dependencies(_payload: Dictionary) -> Dictionary:
		return {"ok":true,"identities":[],"references":[],"later":["Controlled participant only; real owner reconstruction remains pending."]}

class Entry:
	extends Requester
	var target := {}
	var profile := {}
	var settled := true
	var restore_consequence := "Controlled optional record will be omitted."
	func save_target_context() -> Dictionary: return target.duplicate(true)
	func save_capture_profile(_scope: String) -> Dictionary: return profile.duplicate(true)
	func save_capture_boundary(_scope: String) -> Dictionary: return {"ok":settled,"phase":"settled-owner-boundary-v1"}
	func save_restore_profile(_ticket: Dictionary) -> Dictionary:
		var result := {}
		for id in profile:
			var d: Dictionary = profile[id]
			result[id] = {"owner":d.owner,"schema":d.schema,"required":d.required,"recovery":d.recovery,"consequence":restore_consequence if not d.recovery.is_empty() else ""}
		return result

func request() -> Dictionary:
	serial += 1
	return {"session":scope,"operation":"capture-"+str(serial),"mode":"quick","target":requester.target.duplicate(true)}

func run(shell: Control, fixture: Dictionary) -> Dictionary:
	sandbox = fixture.sandbox
	var controller: RefCounted = shell.controller
	var started := Time.get_ticks_usec()
	controller.select_folder(fixture.classic_source)
	check("normal full composition publishes",true,controller.continue_to_menu("run").ok)
	observations.preparation_usec = Time.get_ticks_usec()-started
	core = shell.session_shell.core
	check("normal capture service composed",true,core.saves.storage == controller.storage)
	check("stock missing native participants reject","missing_required_owner",core.saves.capture({"mode":"manual","session":"","operation":"stock","target":{}}).get("kind"))
	item_owner = core.items
	requester = Entry.new()
	requester.items = item_owner
	requester.services = []
	core.provider = requester
	core.startup_route_changed("main_menu")
	check("real CORE enters controlled mode","Succeeded",core.request({"id":"generation-session","mode":"new","origin":""}).kind)
	scope = core.snapshot().session
	if not core.snapshot().ready: return terminal(fixture)
	requester.target = {"root":controller.storage.context.root,"identity":{"character":"1","slot":"2","generation":"3"},"catalog_revision":"0","expected_generation":"0","slot_name":"At the threshold"}
	for id in ["base/character","base/movement","base/world","base/rules","mod/capture.example"]:
		var owner := Owner.new()
		if id == "base/character": owner.labels = {"character_name":"Aubk-i"}
		if id == "base/world": owner.labels = {"known_location":"Privateer's Hold"}
		owners[id] = owner
		requester.profile[id] = {"owner":owner,"schema":"controlled-v1" if id.begins_with("base/") else "mod-v9","required":true,"recovery":"","metadata":id in ["base/character","base/world"]}
	var made: Dictionary = item_owner.construct(requester,explicit("saved-possession"))
	check("real ITEM possession constructed",true,made.ok)
	var volume_ok := true
	started = Time.get_ticks_usec()
	for i in 500:
		volume_ok = item_owner.construct(requester,explicit("volume-"+str(i))).ok and volume_ok
	observations.volume_construction_usec = Time.get_ticks_usec()-started
	check("realistic ITEM volume constructs",true,volume_ok)
	var other := core.gates.acquire("review:pause",scope,["simulation"])
	started = Time.get_ticks_usec()
	var first_request := request()
	var captured: Dictionary = core.saves.capture(first_request)
	observations.capture_usec = Time.get_ticks_usec()-started
	check("supported owner capture",true,captured.ok)
	if not captured.ok: observations.capture_failure = captured; return terminal(fixture)
	candidate = captured.snapshot
	validators = core.saves.contracts(requester.profile,core,candidate.records["base/time"].payload)
	check("capture keeps independent pause",true,core.gates.blocked("simulation"))
	check("capture releases own input hold",false,core.gates.blocked("input"))
	check("candidate-only recapture needs no completed-request history",true,core.saves.capture(first_request).ok)
	check("captured result not committed",false,captured.committed)
	check("captured context retains originating operation",first_request,captured.context)
	check("preview defaults to placeholder","placeholder",captured.preview_state)
	check("real ITEM payload retained",made.record.id,candidate.records["base/item"].payload.possessions[0].id)
	check("decimal identity preserved","3",candidate.identity.generation)
	check("metadata clock matches payload",candidate.records["base/time"].payload,candidate.metadata.game_clock)
	check("absolute clock stored as decimal",true,Bundle.IDs.valid(candidate.metadata.utc_unix_ms))
	var before := Bundle.json_bytes(candidate)
	owners["base/character"].payload.value = 99
	owners["base/character"].labels.character_name = "Changed live"
	item_owner.construct(requester,explicit("later-possession"))
	check("live mutations cannot change snapshot",before,Bundle.json_bytes(candidate))
	check("independent hold releases",true,core.gates.release(other,"review:pause"))
	check("gameplay resumes after capture",true,core.gates.simulation())
	var clock_before: Dictionary = core.calendar.query()
	check("real TIME advances after capture",true,core.advance_calendar_frame(shell.session_shell,0.25).ok)
	check("live clock advances independently",true,core.calendar.query().timestamp > clock_before.timestamp)
	check("time advance preserves snapshot",before,Bundle.json_bytes(candidate))
	started = Time.get_ticks_usec()
	var encoded: Dictionary = encoder.encode(candidate,validators)
	observations.encode_validate_usec = Time.get_ticks_usec()-started
	check("candidate bundle encodes",true,encoded.ok)
	if not encoded.ok: observations.encode_failure = encoded; return terminal(fixture)
	var bytes: PackedByteArray = encoded.bytes
	check("deterministic bundle bytes",bytes,encoder.encode(candidate,validators).bytes)
	var result := read(bytes)
	check("round trip validates",true,result.ok)
	check("actual ITEM round trip",Bundle.json_bytes(candidate.records["base/item"].payload),Bundle.json_bytes(result.payloads["base/item"]))
	check("uint64 transport exact","18446744073709551615",Plain.new().decode('{"id":"18446744073709551615"}'.to_utf8_buffer()).value.id)
	var time_record: Dictionary = candidate.records["base/time"].payload.duplicate(true)
	time_record.timestamp = "9223372036854775807"
	check("TIME full int64 timestamp preserved",9223372036854775807,core.calendar.decode_payload(Plain.new().decode(Bundle.json_bytes(time_record)).value,time_record.compatibility).state.timestamp)
	time_record.timestamp = "9223372036854775808"
	check("TIME timestamp overflow rejects","invalid_time_timestamp",core.calendar.decode_payload(time_record,time_record.compatibility).kind)
	FileAccess.open(sandbox.path_join("generation.zip"),FileAccess.WRITE).store_buffer(bytes)
	check("bounded file reader round trips",true,encoder.read_file(sandbox.path_join("generation.zip"),validators,candidate.compatibility,candidate.identity).ok)
	var huge := FileAccess.open(sandbox.path_join("oversized.zip"),FileAccess.WRITE)
	huge.seek(Zip.MAX_ARCHIVE); huge.store_8(0); huge.close()
	check("file size bounded before reading","archive_limit",encoder.read_file(sandbox.path_join("oversized.zip"),validators,candidate.compatibility,candidate.identity).kind)
	DirAccess.remove_absolute(sandbox.path_join("oversized.zip"))
	archive_checks(bytes)
	capture_checks()
	if DisplayServer.get_name() != "headless": await rendered(shell,fixture)
	var outgoing: Dictionary = core.snapshot()
	owners["base/world"].mutate = func(): core.required_service_lost(scope,"controlled-world")
	check("retired callback rejects","stale_context",core.saves.capture(request()).kind)
	check("retired capture leaks no input hold",false,core.gates.blocked("input"))
	check("retirement does not replace session",outgoing.session,core.snapshot().session)
	var retired_request := request()
	var leaving: Dictionary = core.request({"id":"retire-capture-fixture","mode":"return","origin":scope})
	check("actual CORE retirement requests consent","pending",leaving.kind)
	core.confirm(core.ticket(),true) # Controlled affirmative discard input.
	check("actual CORE retirement completes","",core.snapshot().session)
	check("actually retired session rejects capture","stale_session",core.saves.capture(retired_request).kind)
	var final := terminal(fixture)
	final.downstream = "Real CORE/TIME/ITEM/DATA/RULE composition; controlled character/movement/world/rules and package persistence participants. Candidate only; no committed slots or native restore."
	return final

func read(bytes: PackedByteArray, context := {}) -> Dictionary:
	return encoder.decode(bytes,validators,candidate.compatibility if context.is_empty() else context,candidate.identity)

func modified(bytes: PackedByteArray, action: Callable) -> PackedByteArray:
	var entries: Dictionary = Zip.decode(bytes).entries
	var manifest: Dictionary = Plain.new().decode(entries["manifest.json"]).value
	action.call(entries,manifest)
	entries["manifest.json"] = Bundle.json_bytes(manifest)
	return Zip.encode(entries).bytes

func replace_payload(entries: Dictionary, manifest: Dictionary, id: String, value: PackedByteArray) -> void:
	entries[id+".json"] = value
	manifest.records[id].bytes = str(value.size())
	manifest.records[id].sha256 = Bundle.digest(value)

func archive_checks(bytes: PackedByteArray) -> void:
	var source_hash := Bundle.digest(bytes)
	var live_before: Dictionary = core.snapshot()
	var live_items_before: Dictionary = item_owner.persistence.capture(requester,scope).payload
	check("malformed archive rejects","malformed_archive",read(PackedByteArray([0,1,2])).kind)
	check("unsupported base rejects","unsupported_version",read(modified(bytes,func(_e,m): m.base_format = "999")).kind)
	check("missing owner declaration rejects","missing_required",read(modified(bytes,func(e,m): m.records.erase("base/world"); e.erase("base/world.json"))).kind)
	check("missing payload rejects","missing_required",read(modified(bytes,func(e,_m): e.erase("base/world.json"))).kind)
	check("corrupt required hash rejects","corrupt_required",read(modified(bytes,func(e,_m): e["base/world.json"] = '{}'.to_utf8_buffer())).kind)
	check("malformed required JSON rejects","malformed_json",read(modified(bytes,func(e,m): replace_payload(e,m,"base/world",'{bad}'.to_utf8_buffer()))).kind)
	check("invalid required owner schema rejects","invalid_controlled_payload",read(modified(bytes,func(e,m): replace_payload(e,m,"base/world",'{"value":"invalid"}'.to_utf8_buffer()))).kind)
	var unsupported: Dictionary = candidate.records["base/item"].payload.duplicate(true)
	unsupported.contexts["inspection-owner:weapon"]["equipment"] = {}
	check("real ITEM unsupported equipment remains gated","unsupported_equipment_restore",read(modified(bytes,func(e,m): replace_payload(e,m,"base/item",Bundle.json_bytes(unsupported)))).kind)
	check("unavailable content rejects","unavailable_content",read(bytes,{"missing":"content"}).kind)
	check("generation identity rejects","generation_mismatch",read(modified(bytes,func(_e,m): m.identity.generation = "4")).kind)
	check("metadata clock mismatch rejects","metadata_mismatch",read(modified(bytes,func(_e,m): m.metadata.game_clock.timestamp = "0")).kind)
	var damaged_display := read(modified(bytes,func(_e,m): m.metadata = {"character_name":false,"slot_name":42,"utc_unix_ms":"unreadable","known_location":[],"game_clock":m.metadata.game_clock}))
	check("cosmetic metadata damage retains payload",true,damaged_display.ok)
	check("cosmetic metadata recovery visible","metadata",damaged_display.disclosures[0].participant)
	var absent_display := read(modified(bytes,func(_e,m): m.erase("metadata")))
	check("missing metadata retains generation",true,absent_display.ok)
	check("recovered metadata clock from payload",candidate.records["base/time"].payload,absent_display.manifest.metadata.game_clock)
	check("mod version independent rejects","unsupported_participant_version",read(modified(bytes,func(_e,m): m.records["mod/capture.example"].schema = "mod-v10")).kind)
	check("required mod cannot disappear","missing_required",read(modified(bytes,func(e,m): m.records.erase("mod/capture.example"); e.erase("mod/capture.example.json"))).kind)
	check("required mod owner unavailable rejects","missing_required_owner",encoder.decode(bytes,validators.duplicate().merged({"mod/capture.example":{}},true),candidate.compatibility,candidate.identity).kind)
	var optional: Dictionary = candidate.duplicate(true)
	optional.records["mod/capture.example"].required = false
	optional.records["mod/capture.example"].recovery = "omit-controlled-v1"
	var opt_contracts := validators.duplicate(true)
	opt_contracts["mod/capture.example"].required = false
	opt_contracts["mod/capture.example"].recovery = "omit-controlled-v1"
	var opt_bytes: PackedByteArray = encoder.encode(optional,opt_contracts).bytes
	opt_bytes = modified(opt_bytes,func(_e,m): m.records["mod/capture.example"].schema = "unsupported-mod")
	var recovered: Dictionary = encoder.decode(opt_bytes,opt_contracts,candidate.compatibility,candidate.identity)
	check("explicit optional recovery accepted",true,recovered.ok)
	check("optional recovery disclosed",1,recovered.disclosures.size())
	check("optional policy absent rejects","unsupported_participant_version",encoder.decode(opt_bytes,opt_contracts.duplicate(true).merged({"mod/capture.example":{"schema":"mod-v9","required":false,"validate":owners["mod/capture.example"].save_validate}},true),candidate.compatibility,candidate.identity).kind)
	check("unsafe path writer rejects","unsafe_path",Zip.encode({"../escape.json":PackedByteArray()}).kind)
	check("ambiguous case path rejects","unsafe_path",Zip.encode({"Base/item.json":PackedByteArray()}).kind)
	check("backslash archive path rejects","unsafe_path",Zip.encode({"base\\item.json":PackedByteArray()}).kind)
	check("absolute archive path rejects","unsafe_path",Zip.encode({"/base/item.json":PackedByteArray()}).kind)
	var traversal := bytes.duplicate()
	# Same-length substitution in both local and central names tests the reader.
	var original := "base/item.json".to_ascii_buffer()
	var replacement := "../x/item.json".to_ascii_buffer()
	for at in range(traversal.size()-original.size()+1):
		if traversal.slice(at,at+original.size()) == original:
			for i in original.size(): traversal[at+i] = replacement[i]
	check("traversal reader rejects","unsafe_path",read(traversal).kind)
	var duplicate := duplicate_zip(bytes)
	check("duplicate archive names reject","duplicate_entry",read(duplicate).kind)
	var compressed := bytes.duplicate()
	compressed.encode_u16(compressed.decode_u32(compressed.size()-6)+10,8)
	check("compressed entry profile rejects","unsupported_archive",read(compressed).kind)
	var oversized := bytes.duplicate()
	oversized.encode_u32(oversized.decode_u32(oversized.size()-6)+24,Zip.MAX_ENTRY+1)
	check("oversized directory rejects before allocation","archive_limit",read(oversized).kind)
	var corrupt := bytes.duplicate()
	corrupt[30+corrupt.decode_u16(26)] ^= 1
	check("zip crc integrity rejects","corrupt_required",read(corrupt).kind)
	check("duplicate JSON keys reject","duplicate_json_key",Plain.new().decode('{"a":1,"\\u0061":2}'.to_utf8_buffer()).kind)
	check("deep JSON rejected before decode","json_limit",Plain.new().decode(("[".repeat(34)+"0"+"]".repeat(34)).to_utf8_buffer()).kind)
	check("large JSON token rejected","json_limit",Plain.new().decode(('"'+"a".repeat(393219)+'"').to_utf8_buffer()).kind)
	check("unsafe exact number rejects","malformed_json",Plain.new().decode('9007199254740992'.to_utf8_buffer()).kind)
	check("rounded fractional integer rejects","malformed_json",Plain.new().decode('9007199254740990.9'.to_utf8_buffer()).kind)
	check("int64 minimum rejects plain numeric",false,Plain.plain(-9223372036854775807-1))
	check("runtime Objects reject",false,Plain.plain({"node":core}))
	var cyclic := []; cyclic.append(cyclic)
	check("cyclic data rejects",false,Plain.plain(cyclic))
	cyclic.clear()
	var png := Image.create(160,100,false,Image.FORMAT_RGBA8)
	png.fill(Color("263c46"))
	var preview_bytes := png.save_png_to_buffer()
	var preview_context := {"identity":candidate.identity,"world_only":true,"png":preview_bytes}
	var with_preview: Dictionary = encoder.encode(candidate,validators,preview_context)
	check("matching bounded preview encodes","present",with_preview.get("manifest",{}).get("preview",{}).get("state","failed"))
	check("matching preview round trips",preview_bytes,read(with_preview.bytes).preview)
	var mismatched := modified(with_preview.bytes,func(_e,m): m.preview.identity = {"character":"1","slot":"2","generation":"9"})
	var preview_read := read(mismatched)
	check("mismatched preview remains optional",true,preview_read.ok)
	check("mismatched preview placeholder",true,preview_read.preview.is_empty())
	var broken := modified(with_preview.bytes,func(e,_m): e["preview.png"] = PackedByteArray([0]))
	check("preview corruption optional",true,read(broken).ok)
	check("bad preview no old image",true,read(broken).preview.is_empty())
	check("missing preview optional",true,read(modified(with_preview.bytes,func(e,_m): e.erase("preview.png"))).ok)
	check("preview encode failure uses absence","absent",encoder.encode(candidate,validators,{"identity":candidate.identity,"world_only":true,"png":PackedByteArray([1])}).manifest.preview.state)
	check("old preview cannot bind new capture","absent",encoder.encode(candidate,validators,{"identity":{"character":"1","slot":"2","generation":"1"},"world_only":true,"png":preview_bytes}).manifest.preview.state)
	check("overlay preview cannot bind capture","absent",encoder.encode(candidate,validators,{"identity":candidate.identity,"world_only":false,"png":preview_bytes}).manifest.preview.state)
	check("rejections preserve input bytes",source_hash,Bundle.digest(bytes))
	check("rejections preserve outgoing session",live_before,core.snapshot())
	check("rejections preserve outgoing possessions",live_items_before,item_owner.persistence.capture(requester,scope).payload)

func duplicate_zip(bytes: PackedByteArray) -> PackedByteArray:
	# Build duplicate local/central entries without using the rejecting writer.
	var entries: Dictionary = Zip.decode(bytes).entries
	var single: PackedByteArray = Zip.encode({"manifest.json":entries["manifest.json"]}).bytes
	var central := single.decode_u32(single.size()-6)
	var directory := single.slice(central,single.size()-22)
	var local := single.slice(0,central)
	var result := local+local
	result.append_array(directory)
	directory.encode_u32(42,central)
	result.append_array(directory)
	Zip.u32(result,0x06054b50); Zip.u16(result,0); Zip.u16(result,0); Zip.u16(result,2); Zip.u16(result,2); Zip.u32(result,directory.size()*2); Zip.u32(result,central*2); Zip.u16(result,0)
	return result

func capture_checks() -> void:
	var threaded_request := request()
	var worker := Thread.new()
	worker.start(func(): return core.saves.capture(threaded_request))
	check("off-thread capture rejects","wrong_thread",worker.wait_to_finish().kind)
	var stale := request(); stale.session = "retired"
	check("stale session rejects","stale_session",core.saves.capture(stale).kind)
	stale = request(); stale.target.catalog_revision = "99"
	check("stale target rejects","stale_target",core.saves.capture(stale).kind)
	requester.settled = false
	check("unsettled phase rejects","unsettled",core.saves.capture(request()).kind)
	requester.settled = true
	var held := core.gates.acquire("other:save",scope,["save"])
	check("other save restriction rejects","unsettled",core.saves.capture(request()).kind)
	check("other save hold preserved",true,core.gates.release(held,"other:save"))
	owners["base/world"].reject = true
	var live_before: Dictionary = item_owner.counters()
	check("required owner failure rejects","required_capture_failed",core.saves.capture(request()).kind)
	check("required owner rejection preserves possessions",live_before,item_owner.counters())
	owners["base/world"].reject = false
	var previous: Dictionary = requester.profile["base/world"]
	requester.profile.erase("base/world")
	check("missing composed owner rejects","missing_required_owner",core.saves.capture(request()).kind)
	requester.profile["base/world"] = previous
	requester.profile["mod/capture.example"].required = false
	requester.profile["mod/capture.example"].recovery = "omit-controlled-v1"
	owners["mod/capture.example"].reject = true
	var optional: Dictionary = core.saves.capture(request())
	check("optional capture uses declared omission",true,optional.ok)
	check("optional capture discloses missing data",1,optional.disclosures.size())
	var optional_contracts: Dictionary = core.saves.contracts(requester.profile,core,optional.snapshot.records["base/time"].payload)
	check("optional omitted capture encodes",true,encoder.encode(optional.snapshot,optional_contracts).ok)
	owners["mod/capture.example"].reject = false
	requester.profile["mod/capture.example"].required = true
	requester.profile["mod/capture.example"].recovery = ""
	var reentry := {}
	owners["base/world"].mutate = func(): reentry.merge(core.saves.capture(request()))
	check("outer capture survives rejected reentry",true,core.saves.capture(request()).ok)
	check("reentrant capture rejects","busy",reentry.kind)
	owners["base/world"].mutate = func(): owners["base/character"].revision = "2"
	check("owner revision mutation rejects","unsettled",core.saves.capture(request()).kind)
	owners["base/world"].mutate = func(): item_owner.construct(requester,explicit("during-other-capture"))
	check("ITEM mutation during other capture rejects","unsettled",core.saves.capture(request()).kind)
	var lifecycle := {}
	owners["base/world"].mutate = func(): lifecycle.merge(core.request({"id":"nested-load","mode":"load","origin":scope}))
	check("capture blocks session replacement",true,core.saves.capture(request()).ok)
	check("nested lifecycle reports busy","busy",lifecycle.kind)
	var original_target: Dictionary = requester.target.duplicate(true)
	owners["base/world"].mutate = func(): requester.target.identity.generation = "4"
	check("target change during callbacks rejects","stale_context",core.saves.capture(request()).kind)
	requester.target = original_target
	var active_storage: RefCounted = core.saves.storage
	owners["base/world"].mutate = func(): core.saves.storage = null
	check("root retirement during callbacks rejects","stale_context",core.saves.capture(request()).kind)
	core.saves.storage = active_storage

func rendered(shell: Control, _fixture: Dictionary) -> void:
	var background := ColorRect.new()
	background.color = Color("10171e")
	shell.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var view := preload("res://scripts/save/capture_view.gd").new()
	shell.add_child(view)
	view.position = Vector2(32,32)
	view.size = Vector2(560,360)
	view.configure_presentation(shell.controller.providers.definitions,shell.controller.providers.presentation)
	view.bind(core.saves,request())
	# Let the ordinary shell finish its deferred entry render/focus restoration
	# before the independent review surface claims keyboard focus.
	await shell.get_tree().process_frame
	await shell.get_tree().process_frame
	view.capture_button.grab_focus()
	await shell.get_tree().process_frame
	check("stock capture button accepts focus",true,view.capture_button.has_focus())
	owners["base/world"].reject = true
	view.capture_button.pressed.emit()
	check("stock rejection handler reports failure",false,view.result.ok)
	check("stock rejection allows fresh press",false,view.capture_button.disabled)
	owners["base/world"].reject = false
	view.capture_button.pressed.emit() # Simulated stock handler, not physical input.
	check("stock capture handler accepts",true,view.result.ok)
	check("stock candidate feedback truthful",true,"not committed" in view.status.text)
	check("stock placeholder visible",true,view.placeholder.visible)
	check("stock display uses captured labels",true,"Changed live" in view.details.text)
	var simulated_world := Image.create(160,100,false,Image.FORMAT_RGBA8)
	simulated_world.fill(Color("263c46"))
	view.show_candidate(view.result.snapshot,simulated_world.save_png_to_buffer())
	check("stock matching preview decoded",true,view.preview.texture != null and not view.placeholder.visible)
	view.show_candidate(view.result.snapshot,PackedByteArray([0]))
	check("stock bad preview returns placeholder",true,view.preview.texture == null and view.placeholder.visible)
	var unavailable_date: Dictionary = view.result.snapshot.duplicate(true)
	unavailable_date.metadata.utc_unix_ms = ""
	view.show_candidate(unavailable_date)
	check("stock unknown real time shown",true,"Unknown real time" in view.details.text)
	view.show_candidate(view.result.snapshot)
	await shell.get_tree().process_frame
	await RenderingServer.frame_post_draw
	check("stock review panel fits viewport",true,shell.get_viewport_rect().encloses(view.get_global_rect()))
	shell.get_viewport().get_texture().get_image().save_png(sandbox.path_join("capture-review.png"))
	view.queue_free()
	background.queue_free()
	await shell.get_tree().process_frame
