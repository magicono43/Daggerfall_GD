extends "res://tests/save_generation_cases.gd"
var catalog: RefCounted
var outcomes = []
var phases = []
var generation = "10"

class NumericOwner:
	extends RefCounted
	var payload := {"value":7.0}
	func save_revision(_scope: String) -> String: return "1"
	func save_capture(_context: Dictionary) -> Dictionary: return {"ok":true,"payload":payload}
	func save_validate(value: Dictionary) -> Dictionary: return {"ok":typeof(value.get("value")) == TYPE_FLOAT}

class PublicationReviewSurface:
	extends Control
	var session_shell: RefCounted
	func _process(_delta: float) -> void:
		# Keep the normal checked quit/recovery controls above this fixture.
		visible = session_shell.quit_phase.is_empty()

func next_request() -> Dictionary:
	generation = Bundle.IDs.successor(generation)
	serial += 1
	var old: Dictionary = catalog.catalog.slots.get("1/2",{})
	var reserved: Dictionary = core.saves.reserve({"character":"1","slot":"2","generation":generation},catalog.catalog.revision,old.get("identity",{}).get("generation","0"),"At the threshold")
	if not reserved.ok: return {}
	return {"session":scope,"operation":"publish-"+str(serial),"mode":"quick","target":reserved.target}

func quick() -> Dictionary:
	var before: Dictionary = catalog.catalog.quick.get("1",{"slot":"0","number":"0"})
	return {"expected":before.duplicate(true),"slot":"2","number":Bundle.IDs.successor(before.number)}

func initialize(shell: Control, fixture: Dictionary) -> bool:
	sandbox = fixture.sandbox
	var started = Time.get_ticks_usec()
	var controller: RefCounted = shell.controller
	if controller.route == "storage_recovery":
		check("startup storage recovery blocks consumers",true,not controller.result.get("ok",true))
		if fixture.get("process_action") == "blocked_startup":
			var expected_kind: String = {"malformed":"corrupt_authority","unsupported":"unsupported_catalog","missing":"missing_authority","unwitnessed-revision":"uncertain_commit"}[fixture.checkpoint]
			check("startup recovery reason classified",expected_kind,controller.result.get("kind"))
		return false
	if not fixture.has("process_action"):
		var package: Dictionary = manifest("save.review")
		package.content = ["publication.csv"]
		package.capabilities = ["text-catalog-v1"]
		write(controller.mods.root.path_join("Mods/save-review/mod.json"),JSON.stringify(package))
		write(controller.mods.root.path_join("Mods/save-review/publication.csv"),"schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value\ntext-catalog-v1,text-token-v1,save-publication,en,action.save,replace,en,false,false,,false,Publish this moment\n")
		controller.mods.rescan()
		controller.mods.edit("save.review","toggle")
	controller.select_folder(fixture.classic_source)
	check("normal full composition publishes",true,controller.continue_to_menu("run").ok)
	observations.preparation_usec = Time.get_ticks_usec()-started
	core = shell.session_shell.core
	catalog = controller.storage.publication
	check("recovery precedes consumers",true,catalog.ready)
	item_owner = core.items
	requester = Entry.new()
	requester.items = item_owner
	requester.services = []
	requester.target = {"root":controller.storage.context.root,"identity":{"character":"1","slot":"2","generation":"3"},"catalog_revision":"0","expected_generation":"0","slot_name":"Controlled CHAR target"}
	core.provider = requester
	core.startup_route_changed("main_menu")
	check("real CORE enters controlled mode","Succeeded",core.request({"id":"publication-session","mode":"new","origin":""}).kind)
	scope = core.snapshot().session
	for id in ["base/character","base/movement","base/world","base/rules","mod/capture.example"]:
		var owner = Owner.new()
		if id == "base/character": owner.labels = {"character_name":"Aubk-i"}
		if id == "base/world": owner.labels = {"known_location":"Privateer's Hold"}
		owners[id] = owner
		requester.profile[id] = {"owner":owner,"schema":"controlled-v1" if id.begins_with("base/") else "mod-v9","required":true,"recovery":"","metadata":id in ["base/character","base/world"]}
	check("real ITEM captured possession",true,item_owner.construct(requester,explicit("saved-possession")).ok)
	core.saves.terminal.connect(func(value: Dictionary): outcomes.append(value))
	core.saves.progress.connect(func(value: Dictionary): phases.append({"operation":value.operation,"kind":value.kind,"ticks":Time.get_ticks_usec()}))
	return core.snapshot().ready

func run(shell: Control, fixture: Dictionary) -> Dictionary:
	if not initialize(shell,fixture): return terminal(fixture)
	if fixture.has("process_action"): return await process_case(shell,fixture)
	var volume = true
	var started = Time.get_ticks_usec()
	for i in 500: volume = item_owner.construct(requester,explicit("volume-"+str(i))).ok and volume
	check("realistic ITEM volume",true,volume)
	observations.volume_construction_usec = Time.get_ticks_usec()-started
	core.saves.storage.adapter.faults["save_candidate"] = "write"
	var first_failure: Dictionary = await core.saves.publish(next_request(),quick())
	check("failed first save unpublished",false,first_failure.committed)
	check("failed first save has no catalog slot",0,catalog.catalog.slots.size())
	check("failed first save preserves numbering",{},catalog.catalog.quick)
	check("failed first save reopens empty",true,catalog.recover().ok)
	core.saves.storage.adapter.faults.clear()
	var pause = core.gates.acquire("publication-review:pause",scope,["simulation"])
	var first = next_request()
	var intended_first: Dictionary = first.duplicate(true)
	var designation = quick()
	var during = {}
	var captured_clock = {}
	var observer = func(value: Dictionary):
		if value.kind == "capturing": during["exact_capture_reentry"] = core.saves.capture(intended_first).kind
		if value.kind != "encoding": return
		captured_clock.merge(core.calendar.capture_payload().payload)
		first.target.identity.generation = "999"
		first.target.slot_name = "Mutated request"
		designation.number = "999"
		owners["base/character"].payload.value = 99
		item_owner.construct(requester,explicit("after-detach"))
		during["pending"] = core.saves.pending()
		during["early_recovery"] = core.saves.retry_recovery().kind
		during["capture_conflict"] = core.saves.capture(request()).kind
		var nested: Dictionary = await core.saves.publish(first)
		during["publication_reentry"] = nested.kind
		during["pause"] = core.gates.blocked("simulation")
		during["input"] = core.gates.blocked("input")
		during["conflict"] = core.request({"id":"conflicting-return","mode":"return","origin":scope}).kind
		during["lease_root"] = core.saves.storage.adapter.root
		core.saves.storage.adapter.release()
		during["lease_kept"] = core.saves.storage.adapter.root == during.lease_root
		core.gates.release(pause,"publication-review:pause")
		during["advance"] = core.advance_calendar_frame(shell.session_shell,0.25).ok
		during["simulation"] = core.gates.simulation()
		var advance_worker_frame := func():
			during["worker_pending"] = core.saves.pending()
			during["worker_advance"] = core.advance_calendar_frame(shell.session_shell,0.25).ok
		advance_worker_frame.call_deferred()
	core.saves.progress.connect(observer)
	started = Time.get_ticks_usec()
	var result: Dictionary = await core.saves.publish(first,designation)
	observations.first_publication_usec = Time.get_ticks_usec()-started
	observations.first_publication_phases_usec = {}
	for phase: Dictionary in phases:
		if phase.operation == first.operation: observations.first_publication_phases_usec[phase.kind] = phase.ticks-started
	core.saves.progress.disconnect(observer)
	check("first publication commits",true,result.get("committed",false))
	if not result.get("committed",false): observations.failure = result; return terminal(fixture)
	check("pending after capture",true,during.pending)
	check("exact capture reentry cannot steal admission","busy",during.exact_capture_reentry)
	check("active worker cannot be resolved early","busy",during.early_recovery)
	check("pending capture conflict rejects","busy",during.capture_conflict)
	check("reentrant publication rejects","busy",during.publication_reentry)
	check("independent pause retained",true,during.pause)
	check("capture input hold released",false,during.input)
	check("lifecycle excludes pending publication","busy",during.conflict)
	check("lease cannot release pending work",true,during.lease_kept)
	check("gameplay resumes during encoding",true,during.simulation)
	check("real TIME advances during encoding",true,during.advance)
	check("worker remains pending across frame",true,during.worker_pending)
	check("real TIME advances on worker frame",true,during.worker_advance)
	check("one scoped terminal per admitted request",2,outcomes.size())
	check("terminal operation scoped",first.operation,result.operation)
	check("terminal session scoped",scope,result.session)
	check("first catalog revision","1",catalog.catalog.revision)
	check("quicksave designation atomic",{"slot":"2","number":"1"},catalog.catalog.quick["1"])
	var r: Dictionary = catalog.catalog.slots["1/2"]
	observations.generation_bytes = int(r.bytes)
	check("caller target mutation cannot retarget","12",r.identity.generation)
	check("caller label mutation cannot retarget","At the threshold",r.metadata.slot_name)
	validators = core.saves.contracts(requester.profile,core,captured_clock)
	var loaded = Bundle.new().read_file(catalog.root.path_join(r.file),validators,item_owner.persistence.capture(requester,scope).payload.compatibility,r.identity)
	check("committed bundle validates",true,loaded.ok)
	check("captured owner value isolated",7,loaded.payloads["base/character"].value)
	check("captured ITEM count isolated",501,loaded.payloads["base/item"].possessions.size())
	check("captured TIME isolated",captured_clock,loaded.payloads["base/time"])
	check("mod independent schema retained","mod-v9",loaded.manifest.records["mod/capture.example"].schema)
	check("matching generation metadata",r.metadata,loaded.manifest.metadata)
	check("no inherited preview",0,loaded.preview.size())
	check("repeated operation rejects","stale_target",(await core.saves.publish(first,designation)).get("kind"))
	# Capture's repeated-input guard must remain authoritative even if target stale
	# is detected first by publication. A stale request cannot execute either way.
	var old_catalog = catalog.catalog.duplicate(true)
	var old_bytes = FileAccess.get_file_as_bytes(catalog.root.path_join(r.file))
	for fault in ["write","short","read","validate"]:
		core.saves.storage.adapter.faults["save_candidate"] = fault
		var failed: Dictionary = await core.saves.publish(next_request(),quick())
		check("candidate "+fault+" rejects",false,failed.ok)
		check("candidate "+fault+" preserves authority",old_catalog,catalog.catalog)
		check("candidate "+fault+" preserves bytes",old_bytes,FileAccess.get_file_as_bytes(catalog.root.path_join(r.file)))
		check("candidate "+fault+" reopen",true,catalog.recover().ok)
	core.saves.storage.adapter.faults.clear()
	var live_before: Dictionary = core.snapshot()
	var possession_before: Dictionary = item_owner.persistence.capture(requester,scope).payload
	for fault in ["save_generation","catalog_stage","save_catalog","intent_stage","save_intent"]:
		core.saves.storage.adapter.faults[fault] = true
		var fault_request := next_request()
		var reentrant := {}
		if fault == "save_catalog":
			catalog.checkpoint = func(name: String):
				if name != "catalog_before_replace": return
				reentrant["commit"] = catalog.commit(fault_request.target).kind
				reentrant["recover"] = catalog.recover(true).kind
				reentrant["cleanup"] = catalog.cleanup().kind
		var failed: Dictionary = await core.saves.publish(fault_request,quick())
		catalog.checkpoint = Callable()
		if fault == "save_catalog":
			check("catalog reentrant commit rejects","busy",reentrant.commit)
			check("catalog reentrant recovery rejects","busy",reentrant.recover)
			check("catalog reentrant cleanup rejects","busy",reentrant.cleanup)
		if core.saves.pending():
			core.saves.storage.adapter.faults.clear()
			failed = core.saves.retry_recovery()
		check(fault+" rejects",false,failed.ok)
		check(fault+" preserves authority",old_catalog,catalog.catalog)
		check(fault+" preserves bytes",old_bytes,FileAccess.get_file_as_bytes(catalog.root.path_join(r.file)))
		check(fault+" preserves live session",live_before,core.snapshot())
		check(fault+" preserves live ITEM",possession_before,item_owner.persistence.capture(requester,scope).payload)
		core.saves.storage.adapter.faults.clear()
		check(fault+" reopen",true,catalog.recover().ok)
	catalog.checkpoint = func(name: String):
		if name == "catalog_staged": FileAccess.open(catalog.root.path_join("catalog.json.staged"),FileAccess.WRITE).store_string("bad staged bytes")
	var bad_readback: Dictionary = await core.saves.publish(next_request(),quick())
	catalog.checkpoint = Callable()
	check("actual catalog readback corruption rejects","stage_readback",bad_readback.kind)
	check("actual catalog readback preserves old",old_catalog,catalog.catalog)
	var unrelated = catalog.root.path_join("gen-"+"a".repeat(61)+".zip")
	FileAccess.open(unrelated,FileAccess.WRITE).store_string("unowned orphan; preserve")
	var stale = next_request()
	var replacement = next_request()
	core.saves.storage.adapter.faults["save_cleanup"] = true
	var overwrite: Dictionary = await core.saves.publish(replacement,quick())
	check("overwrite commits despite cleanup failure",true,overwrite.committed)
	check("cleanup warning disclosed",true,not overwrite.warnings.is_empty())
	check("new catalog coherent quick fields",{"slot":"2","number":"2"},catalog.catalog.quick["1"])
	check("old file awaits cleanup",true,FileAccess.file_exists(catalog.root.path_join(r.file)))
	check("cleanup failure reopen preserves new",true,catalog.recover().ok)
	check("stale revision rejects","stale_target",(await core.saves.publish(stale,quick())).kind)
	core.saves.storage.adapter.faults.clear()
	var count = outcomes.size()
	check("cleanup retry passes",true,core.saves.retry_cleanup().ok)
	check("cleanup retry clears owner warning",true,catalog.projection().warnings.is_empty())
	check("cleanup retry emits no save outcome",count,outcomes.size())
	check("zero recovery generation retained",false,FileAccess.file_exists(catalog.root.path_join(r.file)))
	check("cleanup retains live generation",true,FileAccess.file_exists(catalog.root.path_join(catalog.catalog.slots["1/2"].file)))
	check("cleanup preserves unowned orphan","unowned orphan; preserve",FileAccess.get_file_as_string(unrelated))
	check("late commit rejects","stale_completion",catalog.commit(first.target).kind)
	var detached = catalog.projection()
	detached.catalog.slots.clear()
	check("catalog projection detached",1,catalog.projection().catalog.slots.size())
	var wrong = replacement.target.identity.duplicate(true)
	wrong.character = "99"
	check("CHAR identity cannot retarget","character_mismatch",core.saves.reserve(wrong,catalog.catalog.revision,"0","foreign").kind)
	check("blank publication label rejects","invalid_target",core.saves.reserve({"character":"1","slot":"5","generation":"555"},catalog.catalog.revision,"0","   ").kind)
	await uncertainty(shell)
	var manual = next_request()
	manual.mode = "manual"
	var prior_quick = catalog.catalog.quick.duplicate(true)
	check("manual cannot acquire designation fields","invalid_request",(await core.saves.publish(manual,quick())).kind)
	check("manual publication commits",true,(await core.saves.publish(manual)).committed)
	check("manual preserves designation and numbering",prior_quick,catalog.catalog.quick)
	await shutdown_waiting(shell)
	if DisplayServer.get_name() != "headless": await publication_rendered(shell,fixture)
	await retired_storage()
	await numeric_transport()
	await stale_completion(shell)
	observations.catalog_slots = catalog.catalog.slots.size()
	return terminal(fixture)

func numeric_transport() -> void:
	var owner := NumericOwner.new()
	var previous: Dictionary = catalog.catalog
	requester.profile["mod/numeric.example"] = {"owner":owner,"schema":"float-only-v1","required":true,"recovery":"","metadata":false}
	var result: Dictionary = await core.saves.publish(next_request(),quick())
	requester.profile.erase("mod/numeric.example")
	check("canonical numeric schema rejects before publication","invalid_payload",result.kind)
	check("canonical numeric rejection preserves authority",previous,catalog.catalog)
	check("canonical validation preserves source numeric type",TYPE_FLOAT,typeof(owner.payload.value))

func shutdown_waiting(shell: Control) -> void:
	var during := {}
	var old_scope := scope
	var observer := func(value: Dictionary):
		if value.kind != "encoding": return
		shell.session_shell.request_quit()
		during["phase"] = shell.session_shell.quit_phase
		during["scope"] = core.snapshot().session
		during["intent"] = core.request({"id":"pending-save-shutdown","mode":"shutdown","origin":scope}).kind
	core.saves.progress.connect(observer)
	var result: Dictionary = await core.saves.publish(next_request(),quick())
	core.saves.progress.disconnect(observer)
	check("shutdown waits for pending publication","waiting",during.phase)
	check("pending shutdown preserves original session",old_scope,during.scope)
	check("pending shutdown CORE intent rejects","busy",during.intent)
	check("save completes before quit confirmation",true,result.committed)
	await shell.get_tree().process_frame
	await shell.get_tree().process_frame
	check("quit confirmation follows known commitment","confirmation",shell.session_shell.quit_phase)
	shell.session_shell.cancel_quit()
	check("quit cancellation retains original session",old_scope,core.snapshot().session)

func retired_storage() -> void:
	var original: RefCounted = core.saves.storage
	var old: Dictionary = catalog.catalog
	var req := next_request()
	var observer := func(value: Dictionary):
		if value.kind == "staging": core.saves.storage = null
	core.saves.progress.connect(observer)
	var result: Dictionary = await core.saves.publish(req,quick())
	core.saves.progress.disconnect(observer)
	core.saves.storage = original
	check("retired storage binding rejects","stale_session",result.kind)
	check("retired storage preserves authority",old,catalog.catalog)
	check("retired storage settles operation",false,core.saves.pending())
	var unpinned: bool = original.adapter.begin_save_work(self)
	check("retired storage releases original pin",true,unpinned)
	if unpinned: original.adapter.end_save_work(self)

func uncertainty(_shell: Control) -> void:
	var request_value = next_request()
	var old = catalog.catalog.duplicate(true)
	var saved = PackedByteArray()
	var hook = func(name: String):
		if name != "catalog_after_replace": return
		saved.append_array(FileAccess.get_file_as_bytes(catalog.root.path_join("catalog.json")))
		FileAccess.open(catalog.root.path_join("catalog.json"),FileAccess.WRITE).store_string("broken")
	catalog.checkpoint = hook
	var recovery_reentry := {}
	var observer := func(value: Dictionary):
		if value.kind == "recovery_required": recovery_reentry["kind"] = core.saves.retry_recovery().kind
	core.saves.progress.connect(observer)
	var count = outcomes.size()
	var result: Dictionary = await core.saves.publish(request_value,quick())
	core.saves.progress.disconnect(observer)
	catalog.checkpoint = Callable()
	check("reentrant recovery notification rejects","busy",recovery_reentry.kind)
	check("uncertain commit blocks",true,core.saves.pending())
	check("uncertain commit emits no terminal",count,outcomes.size())
	check("uncertain catalog hides consumers",false,catalog.projection().ok)
	check("uncertain recovery preserves evidence",false,core.saves.retry_recovery().ok)
	FileAccess.open(catalog.root.path_join("catalog.json"),FileAccess.WRITE).store_buffer(saved)
	result = core.saves.retry_recovery()
	check("post OS commitment recovery succeeds",true,result.committed)
	check("uncertain resolves exactly one outcome",count+1,outcomes.size())
	check("new revision recovered",Bundle.IDs.successor(old.revision),catalog.catalog.revision)

func stale_completion(_shell: Control) -> void:
	var old = catalog.catalog.duplicate(true)
	var old_scope = scope
	var observer = func(value: Dictionary):
		if value.kind == "staging": core.required_service_lost(scope,"controlled-world")
	core.saves.progress.connect(observer)
	var result: Dictionary = await core.saves.publish(next_request(),quick())
	core.saves.progress.disconnect(observer)
	check("retired readiness completion rejects","stale_session",result.kind)
	check("retired completion preserves authority",old,catalog.catalog)
	check("storage failure retains session",old_scope,core.snapshot().session)

func publication_rendered(shell: Control, fixture: Dictionary) -> void:
	# Uses the same actual button and async publication path as the review surface.
	var view = preload("res://scripts/save/publication_view.gd").new()
	shell.add_child(view)
	view.position = Vector2(32,32)
	view.size = Vector2(560,440)
	view.configure_presentation(shell.controller.providers.definitions,shell.controller.providers.presentation)
	check("publication copy uses resolved mod catalog","Publish this moment",view.capture_button.text)
	var req = next_request()
	req.mode = "manual"
	view.bind(core.saves,req)
	await shell.get_tree().process_frame
	await shell.get_tree().process_frame
	view.capture_button.grab_focus()
	check("publication button focus",true,view.capture_button.has_focus())
	owners["base/world"].reject = true
	view.capture_button.pressed.emit()
	check("publication rejection feedback",true,view.status.text.begins_with("Save unavailable:"))
	check("publication rejection permits fresh press",false,view.capture_button.disabled)
	owners["base/world"].reject = false
	core.saves.storage.adapter.faults["save_cleanup"] = true
	view.capture_button.pressed.emit() # Simulated press, not a physical device.
	var pending_seen = core.saves.pending()
	while core.saves.pending(): await shell.get_tree().process_frame
	await shell.get_tree().process_frame
	check("rendered button starts isolated work",true,pending_seen)
	check("rendered truthful committed status",true,view.status.text.begins_with("Save committed."))
	check("rendered stale committed target disabled",true,view.capture_button.disabled)
	check("rendered placeholder retained",true,view.placeholder.visible)
	check("rendered clocks have separate lines",true,"\nGame " in view.details.text)
	check("rendered cleanup warning offers retry",true,view.cleanup_button.visible)
	core.saves.storage.adapter.faults.clear()
	var outcomes_before := outcomes.size()
	view.cleanup_button.pressed.emit()
	check("rendered cleanup retry handler",true,"Cleanup complete." in view.status.text and not view.cleanup_button.visible)
	check("rendered cleanup retry no duplicate outcome",outcomes_before,outcomes.size())
	check("rendered shell cleanup feedback refreshed","Save file cleanup complete.",shell.session_shell.message)
	check("rendered panel within viewport",true,view.get_global_rect().end.y <= shell.get_viewport_rect().size.y)
	await shell.get_tree().process_frame
	await RenderingServer.frame_post_draw
	check("publication review capture",OK,shell.get_viewport().get_texture().get_image().save_png(sandbox.path_join("publication-review.png")))
	view.queue_free()

func process_case(_shell: Control, fixture: Dictionary) -> Dictionary:
	var action: String = fixture.process_action
	if action == "review": return await review(_shell,fixture)
	if action == "reopen":
		var expected: Dictionary = fixture.expected_catalog
		check("fresh process exact authority",expected,catalog.catalog)
		check("fresh process no staged slot",1 if expected.revision != "0" else 0,catalog.catalog.slots.size())
		check("fresh process no pending write",false,core.saves.pending())
		return terminal(fixture)
	if action == "blocked_replace":
		generation = "20"
		var old = catalog.catalog.duplicate(true)
		var result: Dictionary = await core.saves.publish(next_request(),quick())
		check("Windows sharing lock rejects actual replacement",false,result.ok)
		check("Windows sharing lock preserves authority",old,catalog.catalog)
		check("Windows sharing lock outcome settled",false,core.saves.pending())
		return terminal(fixture)
	if action == "locked_cleanup":
		generation = "20"
		var result: Dictionary = await core.saves.publish(next_request(),quick())
		check("Windows locked cleanup still commits",true,result.committed)
		check("Windows locked cleanup warns",true,not result.warnings.is_empty())
		observations.catalog = catalog.catalog.duplicate(true)
		return terminal(fixture)
	if action == "overwrite":
		generation = "20"
		var expected = catalog.catalog.duplicate(true)
		catalog.checkpoint = func(name: String):
			if name != fixture.checkpoint: return
			var record = {"checkpoint":name,"old":expected,"next":catalog.witness.get("next",expected)}
			var file = FileAccess.open(sandbox.path_join("ready.json"),FileAccess.WRITE)
			file.store_string(JSON.stringify(record)); file.flush(); file.close()
			# Intentional owned-child stop: only the harness may kill this process.
			while true: OS.delay_msec(20)
	var result: Dictionary = await core.saves.publish(next_request(),quick())
	check("process publication commits",true,result.get("committed",false))
	observations.catalog = catalog.catalog.duplicate(true)
	return terminal(fixture)

func review(shell: Control, fixture: Dictionary) -> Dictionary:
	var seed: Dictionary = await core.saves.publish(next_request(),quick())
	check("controlled review baseline commits",true,seed.committed)
	var layer := PublicationReviewSurface.new()
	layer.session_shell = shell.session_shell
	shell.add_child(layer)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.color = Color("10171e")
	layer.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var view := preload("res://scripts/save/publication_view.gd").new()
	layer.add_child(view)
	view.position = Vector2(32,32)
	view.size = Vector2(560,440)
	view.configure_presentation(shell.controller.providers.definitions,shell.controller.providers.presentation)
	var reserve_view := func():
		if core.saves.pending(): return
		var req := next_request()
		req.mode = "manual"
		view.bind(core.saves,req)
	reserve_view.call()
	var controls := VBoxContainer.new()
	layer.add_child(controls)
	controls.position = Vector2(620,32)
	controls.size = Vector2(480,400)
	var caption := Label.new()
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.text = "Controlled save review\n\nCORE, TIME, ITEM, DATA and storage are real. Character, movement, world, rules and package persistence participants are controlled. A baseline save is seeded for overwrite review. No native room restoration is claimed.\n\nTry Save, prepare another save, or inject a cleanup failure. Restore storage before retrying cleanup. These extra controls belong only to this review fixture."
	controls.add_child(caption)
	for pair in [["Prepare another save",reserve_view],["Fail cleanup (controlled)",func(): core.saves.storage.adapter.faults["save_cleanup"] = true],["Restore storage (controlled)",func(): core.saves.storage.adapter.faults.clear()],["Close review",shell.session_shell.request_quit]]:
		var button := Button.new()
		button.text = pair[0]
		button.pressed.connect(pair[1])
		controls.add_child(button)
	await shell.get_tree().process_frame
	await shell.get_tree().process_frame
	view.capture_button.grab_focus()
	check("controlled review actual panel ready",true,view.capture_button.has_focus() and view.placeholder.visible)
	if fixture.get("review_smoke",false):
		core.saves.storage.adapter.faults["save_cleanup"] = true
		view.capture_button.pressed.emit()
		while core.saves.pending(): await shell.get_tree().process_frame
		check("review simulated button commits",true,view.result.get("committed",false))
		check("review simulated cleanup warning",true,view.cleanup_button.visible)
		core.saves.storage.adapter.faults.clear()
		view.cleanup_button.pressed.emit()
		check("review simulated cleanup retry",false,view.cleanup_button.visible)
		shell.session_shell.request_quit()
		await shell.get_tree().process_frame
		await shell.get_tree().process_frame
		check("review reveals normal quit controls",false,layer.visible)
		shell.session_shell.cancel_quit()
		await shell.get_tree().process_frame
		await shell.get_tree().process_frame
		check("review returns after quit cancellation",true,layer.visible)
		await shell.get_tree().process_frame
		await RenderingServer.frame_post_draw
		check("review current capture",OK,shell.get_viewport().get_texture().get_image().save_png(sandbox.path_join("publication-review.png")))
	return terminal(fixture)
