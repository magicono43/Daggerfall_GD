extends "res://tests/save_publication_cases.gd"
const SlotCatalog = preload("res://scripts/save/publication_catalog.gd")
const Policy = preload("res://scripts/data/save_policy.gd")
var picker: RefCounted

class PolicyProjection:
	extends RefCounted
	var value := Policy.defaults()
	func query(_domain: String, _path: String, _id: String) -> Dictionary: return {"ok":true,"record":{"value":value.duplicate(true)}}

class PreparedEntry:
	extends "res://tests/controlled_session_provider.gd"
	var consequences := []
	func save_target_context() -> Dictionary:
		# Controlled CHAR identity only; no capture profile or native hydration.
		return {"root":"","identity":{"character":"1","slot":"2","generation":"3"},"catalog_revision":"0","expected_generation":"0","slot_name":"Controlled preflight character"}
	func prepare(ticket: Dictionary, intent: Dictionary) -> Dictionary:
		var result: Dictionary = super.prepare(ticket,intent)
		result["native_selection"] = intent.get("selection",{}).duplicate(true)
		result["recovery_consequences"] = consequences.duplicate(true)
		return result

func manual(label: String, overwrite: Dictionary = {}) -> Dictionary:
	var allocated: Dictionary = core.saves.new_target(label,overwrite)
	if not allocated.ok: return allocated
	return await core.saves.publish(core.saves.save_request(allocated.target))

func run(shell: Control, fixture: Dictionary) -> Dictionary:
	if not initialize(shell,fixture):
		print(shell.session_shell.message)
		print(shell.controller.providers.definitions.query("save.policy","policies","native"))
		return terminal(fixture)
	if fixture.get("slot_review",false): return await review_slots(shell,fixture)
	if fixture.get("slot_focus") == "management-recovery":
		var first_target: Dictionary = await manual("Recovery target")
		var other_target: Dictionary = await manual("Other recovery target")
		check("focused recovery first target commits",true,first_target.committed)
		check("focused recovery other target commits",true,other_target.committed)
		management_recovery_cases(first_target.identity,other_target.identity)
		return terminal(fixture)
	var catalog_owner: RefCounted = catalog
	check("empty catalog differs from failure","empty",catalog.discover("empty").kind)
	shell.session_shell.open_save_picker("load")
	check("empty current character remains the default group","1",shell.session_shell.save_picker.group)
	check("empty current character has a visible empty group",0,shell.session_shell.save_picker.listing.groups[0].slots.size())
	shell.session_shell.save_picker.back()
	check("blank label rejected","invalid_label",core.saves.new_target(" \t").kind)
	check("oversize label rejected","invalid_label",core.saves.new_target("a".repeat(257)).kind)
	var first: Dictionary = await manual("Twin")
	check("ordinary new save commits",true,first.get("committed",false))
	var first_id: Dictionary = first.identity.duplicate(true)
	var second: Dictionary = await manual("Twin")
	check("duplicate save label commits",true,second.get("committed",false))
	check("new slots distinct",true,first_id.slot != second.identity.slot)
	var selected: Dictionary = catalog.selected(first_id)
	var original: Dictionary = selected.reference.duplicate(true)
	var before: String = catalog.revision()
	check("rename blank rejects","invalid_label",core.saves.manage(first_id,before,"rename"," ").kind)
	check("rename unchanged is no-op","unchanged",core.saves.manage(first_id,before,"rename","Twin").kind)
	check("no-op preserves revision",before,catalog.revision())
	var renamed: Dictionary = core.saves.manage(first_id,before,"rename","By the stair")
	check("rename commits",true,renamed.committed)
	var reference: Dictionary = catalog.selected(first_id).reference
	var expected := original.duplicate(true)
	expected.metadata.slot_name = "By the stair"
	check("rename changes only display label",expected,reference)
	check("catalog-only witness has no candidate",{},catalog.witness.candidate)
	check("catalog-only witness version","save-publication-intent-v2",catalog.witness.schema)
	check("rename reopens safely",true,catalog.recover().ok)
	check("old revision cannot rename","stale_target",core.saves.manage(first_id,before,"rename","Stale").kind)
	var stale: Dictionary = core.saves.new_target("Stale overwrite",first_id)
	core.saves.storage.adapter.faults["save_cleanup"] = true
	var removed: Dictionary = core.saves.manage(first_id,catalog.revision(),"delete")
	check("delete commits before cleanup",true,removed.committed)
	check("cleanup failure disclosed",true,not removed.warnings.is_empty())
	check("logical deletion hides retained bytes","stale_target",catalog.selected(first_id).kind)
	check("physical failed cleanup retains owned file",true,FileAccess.file_exists(catalog.root.path_join(original.file)))
	var stale_result: Dictionary = await core.saves.publish(core.saves.save_request(stale.target))
	check("stale write cannot resurrect deletion","stale_target",stale_result.kind)
	var count := outcomes.size()
	core.saves.storage.adapter.faults.clear()
	check("cleanup retry succeeds",true,core.saves.retry_cleanup().ok)
	check("cleanup retry emits no operation outcome",count,outcomes.size())
	check("cleanup removes proven owned file",false,FileAccess.file_exists(catalog.root.path_join(original.file)))
	check("other slot survives deletion",true,catalog.selected(second.identity).ok)
	var quick1: Dictionary = await core.saves.quicksave()
	var quick2: Dictionary = await core.saves.quicksave()
	check("default quicksave creates then replaces",quick1.identity.slot,quick2.identity.slot)
	check("default quicksave advances generation",true,quick1.identity.generation != quick2.identity.generation)
	check("quickload captures designated identity",quick2.identity,core.saves.quick_target().reference.identity)
	var q_before: Dictionary = catalog.quick_record("1")
	core.saves.storage.adapter.faults["save_candidate"] = "write"
	var failed: Dictionary = await core.saves.quicksave()
	check("failed quicksave reports no commit",false,failed.committed)
	check("failed quicksave preserves atomic fields",q_before,catalog.quick_record("1"))
	core.saves.storage.adapter.faults.clear()
	check("quicksave rename preserves designation",true,core.saves.manage(quick2.identity,catalog.revision(),"rename","Renamed quick").committed)
	check("rename cannot redirect quickload",quick2.identity,core.saves.quick_target().reference.identity)
	check("delete designated quicksave commits",true,core.saves.manage(quick2.identity,catalog.revision(),"delete").committed)
	check("delete designated yields missing target","missing_quicksave",core.saves.quick_target().kind)
	check("delete retains durable number",q_before.number,catalog.quick_record("1").number)
	var policies := PolicyProjection.new()
	policies.value.quicksave = "append"
	core.saves.definitions = policies
	check("append session policy activates",true,restart_session())
	var append_ids := []
	for number in 3:
		var append: Dictionary = await core.saves.quicksave()
		check("append success "+str(number+1),true,append.committed)
		check("append number "+str(number+1),str(number+1),catalog.quick_record("1").number)
		append_ids.append(append.identity)
	check("append slots distinct",true,append_ids[0].slot != append_ids[1].slot and append_ids[1].slot != append_ids[2].slot)
	check("delete earlier append succeeds",true,core.saves.manage(append_ids[0],catalog.revision(),"delete").committed)
	check("earlier deletion preserves designation",append_ids[2],core.saves.quick_target().reference.identity)
	check("append state reopens",true,catalog.recover().ok)
	check("append numbering survives reopen","3",catalog.quick_record("1").number)
	policies.value.quicksave = "default"
	check("policy remains session activated","append",core.saves.policy(scope).quicksave)
	restart_session()
	var switched: Dictionary = await core.saves.quicksave()
	check("switch default replaces designated slot",append_ids[2].slot,switched.identity.slot)
	check("switch default retains append sequence","3",catalog.quick_record("1").number)
	check("switch keeps earlier append",true,catalog.selected(append_ids[1]).ok)
	check("quick origin cannot target another manual slot","stale_target",core.saves.load_selection(second.identity,catalog.revision(),"quick").kind)
	core.saves.definitions = shell.controller.providers.definitions
	restart_session()
	# Missing payloads remain recognized without weakening authority or preflight.
	var second_ref: Dictionary = catalog.selected(second.identity).reference
	var second_path: String = catalog.root.path_join(second_ref.file)
	var bytes := FileAccess.get_file_as_bytes(second_path)
	DirAccess.remove_absolute(second_path)
	check("missing payload does not block recovery",true,catalog.recover().ok)
	var listing: Dictionary = catalog.discover("missing")
	var missing: Dictionary = find_row(listing,second.identity)
	check("missing payload remains recognized",second.identity,missing.identity)
	check("missing payload unavailable",false,missing.availability.available)
	check("healthy slot remains available",true,find_row(listing,switched.identity).availability.available)
	check("missing payload cannot load","unavailable_slot",core.saves.load_selection(second.identity,catalog.revision()).kind)
	write_bytes(second_path,bytes)
	check("external payload returns on refresh",true,find_row(catalog.discover("restored"),second.identity).availability.available)
	write(catalog.root.path_join("orphan.zip"),"unrelated bytes")
	write(catalog.root.path_join("orphan.zip.staged"),"staging bytes")
	var external: Dictionary = catalog.discover("orphan")
	check("unidentified candidates diagnostics",2,external.diagnostics.size())
	check("orphan never becomes slot",catalog.catalog.slots.size(),external.groups[0].slots.size())
	policy_data_cases()
	availability_cases(second.identity,switched.identity)
	management_recovery_cases(second.identity,switched.identity)
	await picker_cases(shell,second.identity,fixture)
	await confirmation_cases(shell,switched.identity)
	await load_boundary_cases(switched.identity)
	await disclosure_ui_cases(shell,switched.identity)
	await quick_input_cases(shell)
	await library_cases(shell,fixture)
	check("unrelated bytes preserved","unrelated bytes",FileAccess.get_file_as_string(catalog.root.path_join("orphan.zip")))
	check("catalog owner remains composed",true,catalog_owner == core.saves.publication_catalog())
	if fixture.get("popup_preview",false):
		if not picker.active(): shell.session_shell.open_save_picker("load")
		return terminal(fixture)
	return terminal(fixture)

func find_row(listing: Dictionary, identity: Dictionary) -> Dictionary:
	for group: Dictionary in listing.get("groups",[]):
		for row: Dictionary in group.slots:
			if row.identity == identity: return row
	return {}

func restart_session() -> bool:
	serial += 1
	core.request({"id":"policy-return-"+str(serial),"mode":"return","origin":core.snapshot().session})
	if core.snapshot().phase == "confirmation": core.confirm(core.ticket(),true)
	var result: Dictionary = core.request({"id":"policy-entry-"+str(serial),"mode":"new","origin":""})
	scope = core.snapshot().session
	return result.kind == "Succeeded"

func write_bytes(path: String, bytes: PackedByteArray) -> void:
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()

func picker_cases(shell: Control, identity: Dictionary, fixture: Dictionary) -> void:
	check("normal Save picker opens",true,shell.session_shell.open_save_picker("save").ok)
	picker = shell.session_shell.save_picker
	var count_before: int = catalog.catalog.slots.size()
	picker.begin("new")
	picker.draft = "  "
	await picker.submit()
	check("picker invalid name retains prompt","new",picker.prompt.get("action"))
	picker.draft = "Picker save"
	await picker.submit()
	check("picker New Save commits",count_before+1,catalog.catalog.slots.size())
	var new_id: Dictionary = outcomes.back().identity.duplicate(true)
	check("New Save selects its exact committed result",new_id,picker.selection.identity)
	picker.choose(new_id)
	picker.begin("overwrite")
	var cancel_revision: String = catalog.revision()
	picker.cancel_prompt()
	check("overwrite cancellation retains selection",new_id,picker.selection.identity)
	check("overwrite cancellation does not submit",cancel_revision,catalog.revision())
	picker.begin("overwrite")
	await picker.submit()
	var replaced_id: Dictionary = outcomes.back().identity.duplicate(true)
	check("overwrite selects its exact committed result",replaced_id,picker.selection.identity)
	check("picker overwrite keeps stable slot",new_id.slot,replaced_id.slot)
	check("picker overwrite changes generation",true,new_id.generation != replaced_id.generation)
	picker.choose(replaced_id)
	picker.begin("rename")
	cancel_revision = catalog.revision()
	await picker.submit()
	check("unchanged rename is a no-op",cancel_revision,catalog.revision())
	picker.begin("delete")
	picker.cancel_prompt()
	check("delete cancellation retains selection",replaced_id,picker.selection.identity)
	picker.begin("delete")
	await picker.submit()
	check("picker permanent delete clears selection",{},picker.selection)
	check("picker permanent delete removes exact slot",false,catalog.selected(replaced_id).ok)
	picker.back()
	var before: String = catalog.revision()
	check("normal picker entry opens",true,shell.session_shell.open_save_picker("load").ok)
	picker = shell.session_shell.save_picker
	check("in-session picker defaults current character","1",picker.group)
	check("opening never submits",before,catalog.revision())
	picker.choose(identity)
	check("selection is exact generation",identity,picker.selection.identity)
	requester.hold_preflight = true
	var cancelled_load: Dictionary = picker.load_selected()
	check("picker load enters cancellable preflight","pending",cancelled_load.kind)
	core.cancel(core.ticket())
	requester.hold_preflight = false
	check("picker preflight Cancel preserves selection",identity,picker.selection.identity)
	check("picker Cancel reports terminal feedback",true,picker.feedback.to_lower().contains("cancel"))
	check("picker Cancel clears pending work",false,core.busy() or picker.pending)
	check("selecting never submits",before,catalog.revision())
	picker.begin("delete")
	check("delete prompt captures exact target",identity,picker.prompt.identity)
	picker.cancel_prompt()
	check("cancel delete retains selection",identity,picker.selection.identity)
	picker.begin("rename")
	picker.draft = "Picker rename"
	await picker.submit()
	check("picker rename commits","Picker rename",catalog.selected(identity).reference.metadata.slot_name)
	picker.begin("delete")
	core.saves.manage(identity,catalog.revision(),"rename","Changed externally")
	await picker.submit()
	check("stale confirmation clears selection",{},picker.selection)
	check("stale confirmation cannot delete",true,catalog.selected(identity).ok)
	picker.choose(identity)
	var stock := preload("res://scripts/session/session_provider.gd").new()
	var original: RefCounted = core.provider
	core.provider = stock
	var loaded: Dictionary = picker.load_selected()
	check("stock restore stays truthful","Failed",loaded.kind)
	check("preflight failure preserves live scope",scope,core.snapshot().session)
	check("preflight failure keeps selection",identity,picker.selection.identity)
	core.provider = original
	var authority_path: String = catalog.root.path_join("catalog.json")
	var authority_bytes := FileAccess.get_file_as_bytes(authority_path)
	write(authority_path,"{broken authority")
	picker.refresh()
	check("index error differs from empty",false,picker.listing.ok)
	check("index error clears actionable selection",{},picker.selection)
	await shell.get_tree().process_frame
	write_bytes(authority_path,authority_bytes)
	picker.refresh()
	check("index error retry recovers",true,picker.listing.ok)
	picker.choose(identity)
	picker.begin("delete")
	await shell.get_tree().process_frame
	await shell.get_tree().process_frame
	var retired_view: Control = shell.panel.get_child(shell.panel.get_child_count()-1)
	var retired_confirmation: Button = retired_view.buttons.confirm
	picker.cancel_prompt()
	shell.session_shell.render()
	picker.choose(identity)
	picker.begin("rename")
	picker.draft = "A new prompt requires its own confirmation"
	var guarded_revision: String = catalog.revision()
	retired_confirmation.pressed.emit()
	check("retired confirmation cannot commit new prompt",guarded_revision,catalog.revision())
	check("retired confirmation leaves fresh prompt waiting","rename",picker.prompt.get("action"))
	picker.cancel_prompt()
	shell.session_shell.render()
	var covered_view: Control = shell.panel.get_child(shell.panel.get_child_count()-1)
	shell.session_shell.request_quit()
	covered_view.buttons.delete.pressed.emit()
	check("Quit-covered picker cannot open a confirmation",{},picker.prompt)
	shell.session_shell.cancel_quit()
	if DisplayServer.get_name() != "headless":
		await shell.get_tree().process_frame
		await shell.get_tree().process_frame
		var view: Control = shell.panel.get_child(shell.panel.get_child_count()-1)
		check("rendered picker has reachable back",true,view.buttons.has("back") and not view.buttons.back.disabled)
		check("rendered picker truthful placeholder",true,view.find_child("GenerationPlaceholder",true,false) != null)
		await RenderingServer.frame_post_draw
		check("picker screenshot saved",OK,shell.get_viewport().get_texture().get_image().save_png(sandbox.path_join("save-slots.png")))
	if not fixture.get("popup_preview",false): picker.back()

func confirmation_cases(shell: Control, identity: Dictionary) -> void:
	var selected: Dictionary = core.saves.load_selection(identity,catalog.revision())
	for manual_prompt in [false,true]:
		for quick_prompt in [false,true]:
			for origin in ["manual","quick"]:
				var prefix: String = "policy "+str(manual_prompt)+"/"+str(quick_prompt)+" "+origin
				var lifecycle := SessionLifecycle.new()
				var provider := PreparedEntry.new()
				lifecycle.provider = provider
				lifecycle.saves.storage = core.saves.storage
				var policy_source := PolicyProjection.new()
				policy_source.value.prompt_manual = manual_prompt
				policy_source.value.prompt_quick = quick_prompt
				lifecycle.saves.definitions = policy_source
				lifecycle.startup_route_changed("main_menu")
				lifecycle.request({"id":"entry","mode":"new","origin":""})
				var alive: String = lifecycle.snapshot().session
				var selection: Dictionary = selected.selection.duplicate(true)
				selection.origin = origin
				var independent := lifecycle.gates.acquire("independent",alive,["simulation"])
				provider.hold_preflight = true
				lifecycle.request({"id":"load","mode":"load","origin":alive,"selection":selection})
				check(prefix+" preflight first","preflight",lifecycle.snapshot().phase)
				provider.consequences = [{"owner":"controlled-world","policy":"qualified-recovery-fixture","text":"Controlled consequence disclosure."}]
				lifecycle.complete_preflight(lifecycle.ticket(),{"ok":true,"native_selection":selection,"recovery_consequences":provider.consequences})
				check(prefix+" independent prompt","confirmation" if (manual_prompt if origin == "manual" else quick_prompt) else "disclosure",lifecycle.snapshot().phase)
				check(prefix+" consequence retained",provider.consequences,lifecycle.operation_details().consequences)
				check(prefix+" cancel preserves",true,lifecycle.cancel(lifecycle.ticket()) and lifecycle.snapshot().session == alive)
				check(prefix+" independent hold survives",true,lifecycle.gates.blocked("simulation"))
				lifecycle.gates.release(independent,"independent")
				provider.prepare_ok = false
				provider.hold_preflight = false
				check(prefix+" required failure before prompt","Failed",lifecycle.request({"id":"invalid","mode":"load","origin":alive,"selection":selection}).kind)
				lifecycle.dispose()
	check("quick conflict rejects both","none",shell.session_shell.windows.dispatch_actions(["quicksave","quickload"]).kind)

func load_boundary_cases(identity: Dictionary) -> void:
	var captured: Dictionary = core.saves.load_selection(identity,catalog.revision()).selection
	var lifecycle := SessionLifecycle.new()
	var provider := PreparedEntry.new()
	lifecycle.provider = provider
	lifecycle.saves.storage = core.saves.storage
	lifecycle.startup_route_changed("main_menu")
	lifecycle.request({"id":"entry","mode":"new","origin":""})
	var living: String = lifecycle.snapshot().session
	lifecycle.request({"id":"load","mode":"load","origin":living,"selection":captured})
	check("clean living load prompts after preflight","confirmation",lifecycle.snapshot().phase)
	var old_ticket: Dictionary = lifecycle.ticket()
	var cleanup_count: int = provider.cleanups
	var path: String = catalog.root.path_join("catalog.json")
	var authority := FileAccess.get_file_as_bytes(path)
	var changed := authority.duplicate()
	changed.append(32)
	write_bytes(path,changed)
	lifecycle.confirm(old_ticket,true)
	check("external authority change rejects replacement",living,lifecycle.snapshot().session)
	check("changed authority never tears down live session",cleanup_count,provider.cleanups)
	check("stale preflight callback retires",false,lifecycle.complete_preflight(old_ticket,{"ok":true,"native_selection":captured}))
	write_bytes(path,authority)
	lifecycle.dispose()
	for entry in ["title","suppressed manual","suppressed quick"]:
		lifecycle = SessionLifecycle.new()
		provider = PreparedEntry.new()
		lifecycle.provider = provider
		lifecycle.saves.storage = core.saves.storage
		var source := PolicyProjection.new()
		source.value.prompt_manual = false
		source.value.prompt_quick = false
		lifecycle.saves.definitions = source
		lifecycle.startup_route_changed("main_menu")
		if entry != "title": lifecycle.request({"id":"entry","mode":"new","origin":""})
		var selection: Dictionary = captured.duplicate(true)
		selection.origin = "quick" if entry == "suppressed quick" else "manual"
		provider.hold_cleanup = true
		var restored := []
		lifecycle.milestone.connect(func(event: String,_context: Dictionary):
			if event == "session_restored": restored.append(event))
		lifecycle.request({"id":"load","mode":"load","origin":lifecycle.snapshot().session,"selection":selection})
		check(entry+" clean preflight enters replacement","replacement",lifecycle.snapshot().phase)
		check(entry+" cancellation stops at boundary",false,lifecycle.cancel(lifecycle.ticket()))
		lifecycle.complete_cleanup(provider.last_cleanup_ticket,{"ok":false,"reason":"Controlled stop before reconstruction."})
		provider.hold_cleanup = false
		lifecycle.retry_cleanup()
		check(entry+" never claims native restored",[],restored)
		lifecycle.dispose()

func disclosure_ui_cases(shell: Control, identity: Dictionary) -> void:
	var definitions: RefCounted = core.saves.definitions
	var source := PolicyProjection.new()
	source.value.prompt_manual = false
	core.saves.definitions = source
	check("disclosure policy activates next session",true,restart_session())
	var selected: Dictionary = core.saves.load_selection(identity,catalog.revision())
	var consequences := [{"owner":"controlled-world","policy":"qualified-recovery-fixture","text":"Controlled recovery consequence. Cancel remains available."}]
	var independent := core.gates.acquire("disclosure-independent",scope,["simulation"])
	var clock: Dictionary = core.calendar.capture_snapshot()
	check("controlled disclosure TIME boundary captures",true,clock.ok)
	var prepared := {"ok":true,"native_selection":selected.selection,"calendar_state":clock.state,"recovery_consequences":consequences}
	requester.hold_preflight = true
	shell.session_shell.request("load",selected.selection)
	core.complete_preflight(core.ticket(),prepared)
	await shell.get_tree().process_frame
	await shell.get_tree().process_frame
	check("actual suppressed load shows disclosure","disclosure",core.snapshot().phase)
	var cancel_button: Button
	for child in shell.panel.get_children():
		if child is Button and child.get_meta("essential_key","") == "cancel": cancel_button = child
	check("disclosure Cancel handler reachable",true,cancel_button != null)
	if cancel_button != null: cancel_button.pressed.emit()
	check("disclosure Cancel preserves scope",scope,core.snapshot().session)
	check("disclosure Cancel preserves independent hold",true,core.gates.blocked("simulation"))
	shell.session_shell.request("load",selected.selection)
	await shell.get_tree().create_timer(4.2).timeout
	check("retired disclosure timer cannot advance newer request","preflight",core.snapshot().phase)
	core.cancel(core.ticket())
	core.gates.release(independent,"disclosure-independent")
	var restored := []
	var observer := func(event: String,_context: Dictionary):
		if event == "session_restored": restored.append(event)
	core.milestone.connect(observer)
	requester.hold_cleanup = true
	shell.session_shell.request("load",selected.selection)
	core.complete_preflight(core.ticket(),prepared)
	await shell.get_tree().process_frame
	await shell.get_tree().process_frame
	await shell.get_tree().create_timer(4.2).timeout
	check("disclosure advances without extra acknowledgement","replacement",core.snapshot().phase)
	core.complete_cleanup(requester.last_cleanup_ticket,{"ok":false,"reason":"Controlled stop before native reconstruction."})
	requester.hold_cleanup = false
	requester.hold_preflight = false
	core.retry_cleanup()
	check("disclosure consumer never claims restoration",[],restored)
	core.milestone.disconnect(observer)
	core.saves.definitions = definitions
	core.startup_route_changed("main_menu")
	serial += 1
	var entered: Dictionary = core.request({"id":"after-disclosure-"+str(serial),"mode":"new","origin":""})
	scope = core.snapshot().session
	check("controlled context recovers after disclosure test","Succeeded",entered.kind)

func input_key(input: RefCounted, code: int, pressed: bool, echo := false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	event.echo = echo
	input.observe(event)
	input.accept(event)

func quick_input_cases(shell: Control) -> void:
	if picker.active(): picker.back()
	var input: RefCounted = shell.session_shell.action_input
	var before: String = catalog.revision()
	input_key(input,KEY_F9,true)
	input_key(input,KEY_F11,true)
	shell.session_shell.deliver_input()
	check("input simultaneous quick actions do not submit",before,catalog.revision())
	input_key(input,KEY_F9,false)
	input_key(input,KEY_F11,false)
	shell.session_shell.deliver_input()
	var busy_result := {}
	var busy_observer := func(value: Dictionary):
		if value.get("kind") != "encoding": return
		busy_result.merge(shell.session_shell.quickload())
		busy_result["feedback"] = shell.session_shell.message
	core.saves.progress.connect(busy_observer)
	input_key(input,KEY_F9,true)
	shell.session_shell.deliver_input()
	while core.saves.pending(): await shell.get_tree().process_frame
	core.saves.progress.disconnect(busy_observer)
	check("busy quickload rejects during background save","busy",busy_result.get("kind"))
	check("busy quickload reports visible reason",true,str(busy_result.get("feedback","")).contains("active"))
	check("busy quickload never queues a load",false,core.busy())
	check("configured quicksave reaches normal owner",true,catalog.revision() != before)
	before = catalog.revision()
	input_key(input,KEY_F9,true,true)
	shell.session_shell.deliver_input()
	check("quick autorepeat cannot submit",before,catalog.revision())
	shell.session_shell.open_save_picker("load")
	input_key(input,KEY_F9,true)
	shell.session_shell.deliver_input()
	check("menu context cannot leak quicksave",before,catalog.revision())
	picker = shell.session_shell.save_picker
	picker.back()
	input_key(input,KEY_F9,true)
	shell.session_shell.deliver_input()
	check("held press across picker close cannot submit",before,catalog.revision())
	input_key(input,KEY_F9,false)
	shell.session_shell.deliver_input()

func library_cases(shell: Control, _fixture: Dictionary) -> void:
	var constructed := true
	for i in 250: constructed = item_owner.construct(requester,explicit("library-volume-"+str(i))).ok and constructed
	check("realistic library ITEM volume",true,constructed)
	var volume: Dictionary = await manual("Library snapshot")
	check("realistic library snapshot commits",true,volume.committed)
	var source: Dictionary = catalog.catalog
	var old_witness: Dictionary = catalog.witness
	var reference: Dictionary = catalog.selected(volume.identity).reference
	var source_bytes := FileAccess.get_file_as_bytes(catalog.root.path_join(reference.file))
	var entries: Dictionary = Bundle.Zip.decode(source_bytes).entries
	var manifest_value: Dictionary = JSON.parse_string(entries["manifest.json"].get_string_from_utf8())
	var library: Dictionary = source.duplicate(true)
	library.slots.clear()
	library.quick.clear()
	library.sequence = "100000"
	for character in 8:
		for slot in 32:
			var r: Dictionary = reference.duplicate(true)
			r.identity = {"character":str(character+100),"slot":str(slot+1000),"generation":str(character*32+slot+10000)}
			r.file = "gen-"+str(character*32+slot).sha256_text().left(61)+".zip"
			r.metadata.character_name = "Duplicate character"
			r.metadata.slot_name = "Duplicate slot"
			r.metadata.utc_unix_ms = "" if slot == 31 else str(1000000+slot/2)
			library.slots[SlotCatalog.key(r.identity)] = r
			# Most rows exercise complete available archives. Only metadata identity
			# is changed here: explicit test transport, no owner restore qualification.
			manifest_value.identity = r.identity
			manifest_value.metadata = r.metadata
			entries["manifest.json"] = Bundle.json_bytes(manifest_value)
			var encoded: Dictionary = Bundle.Zip.encode(entries)
			r.bytes = str(encoded.bytes.size())
			r.sha256 = Bundle.digest(encoded.bytes)
			write_bytes(catalog.root.path_join(r.file),encoded.bytes)
	write(catalog.root.path_join("catalog.json"),JSON.stringify(library))
	DirAccess.remove_absolute(catalog.root.path_join("intent.json"))
	var started := Time.get_ticks_usec()
	var listing: Dictionary = catalog.discover("volume")
	observations.discovery_256_slots_usec = Time.get_ticks_usec()-started
	observations.library_archive_bytes = source_bytes.size()
	observations.library_archive_count = 256
	check("realistic library groups",8,listing.groups.size())
	check("duplicate character labels remain distinct",true,listing.groups[0].character != listing.groups[1].character)
	check("unknown date sorted last","",listing.groups[0].slots[31].metadata.utc_unix_ms)
	check("dated newest first",true,int(listing.groups[0].slots[0].metadata.utc_unix_ms) >= int(listing.groups[0].slots[1].metadata.utc_unix_ms))
	check("date ties use stable slot identity","1028",listing.groups[0].slots[1].identity.slot)
	check("volume uses available bundles",true,listing.groups.all(func(g: Dictionary): return g.slots.all(func(r: Dictionary): return r.availability.available)))
	var expected: Dictionary = listing.groups[0].slots[0].identity.duplicate(true)
	started = Time.get_ticks_usec()
	var all_points := true
	for i in 1000: all_points = catalog.selected(expected).ok and all_points
	observations.point_1000_queries_usec = Time.get_ticks_usec()-started
	check("indexed point queries stay scoped",true,all_points)
	listing.groups[0].slots[0].metadata.slot_name = "Mutated projection"
	check("browse projection detached","Duplicate slot",catalog.selected(expected).reference.metadata.slot_name)
	serial += 1
	core.request({"id":"title-picker-"+str(serial),"mode":"return","origin":scope})
	core.confirm(core.ticket(),true)
	check("title picker opens through normal entry",true,shell.session_shell.open_save_picker("load").ok)
	picker = shell.session_shell.save_picker
	check("title picker chooses latest group","100",picker.group)
	check("title Save mode stays gated",false,shell.session_shell.open_save_picker("save").ok)
	picker.back()
	write(catalog.root.path_join("catalog.json"),JSON.stringify(source))
	write(catalog.root.path_join("intent.json"),JSON.stringify(old_witness))
	check("library fixture restores original authority",true,catalog.recover().ok)
	serial += 1
	var result: Dictionary = core.request({"id":"review-entry-"+str(serial),"mode":"new","origin":""})
	scope = core.snapshot().session
	check("review context reenters controlled session","Succeeded",result.kind)
	for r in library.slots.values(): DirAccess.remove_absolute(catalog.root.path_join(r.file))

func policy_data_cases() -> void:
	var policy_root := sandbox.path_join("policy-data")
	DirAccess.make_dir_recursive_absolute(policy_root.path_join("settings"))
	var config := Configuration.new(core.saves.storage.adapter,policy_root)
	check("policy configuration initializes",true,config.initialize().ok)
	var package: Dictionary = manifest("save.policy.test")
	package.capabilities = ["data.save-policy-v1"]
	package.content = ["policy.json"]
	write(policy_root.path_join("Mods/Policy/mod.json"),JSON.stringify(package))
	var contribution := {"domain":"save.policy","path":"policies","operation":"patch","entries":[{"id":"native","value":{"quicksave":"append","prompt_manual":false}}]}
	write(policy_root.path_join("Mods/Policy/policy.json"),JSON.stringify(contribution))
	config.rescan()
	config.edit("save.policy.test","toggle")
	var definitions := preload("res://scripts/data/definition_registry.gd").new()
	definitions.register_adapter(Policy.new(),"",[])
	var candidate: Dictionary = definitions.prepare(config)
	check("save policy normal mod publication prepares",true,candidate.ok)
	var resource: Dictionary = candidate.resources["save.policy:policies"].records.native
	check("mod policy sets append","append",resource.value.quicksave)
	check("mod manual prompt independent",false,resource.value.prompt_manual)
	check("mod retains quick prompt default",true,resource.value.prompt_quick)
	definitions.dispose()
	contribution.entries[0].value = {"quicksave":"default","prompt_quick":false}
	write(policy_root.path_join("Overrides/save-policy.json"),JSON.stringify(contribution))
	definitions = preload("res://scripts/data/definition_registry.gd").new()
	definitions.register_adapter(Policy.new(),"",[])
	candidate = definitions.prepare(config)
	check("save policy loose override prepares",true,candidate.ok)
	resource = candidate.resources["save.policy:policies"].records.native
	check("loose policy has final precedence","default",resource.value.quicksave)
	check("loose provenance retained","@loose",resource.fields.quicksave.provider)
	check("loose independent prompt override",false,resource.value.prompt_quick)
	check("policy reserved publication",true,definitions.reserve_commit(candidate.ticket,config).ok)
	check("policy commits through DATA",true,definitions.commit(candidate.ticket).ok)
	check("published save policy query","default",definitions.query("save.policy","policies","native").record.value.quicksave)
	definitions.dispose()
	var invalid: Dictionary = Policy.defaults()
	invalid.prompt_quick = "false"
	check("policy rejects string Boolean",true,not Policy.reason(invalid).is_empty())
	invalid = Policy.defaults()
	invalid.quicksave = "prune"
	check("policy rejects unknown retention",true,not Policy.reason(invalid).is_empty())

func management_recovery_cases(identity: Dictionary, other: Dictionary) -> void:
	var path: String = catalog.root.path_join("catalog.json")
	var held: String = catalog.root.path_join("unacknowledged-catalog.json")
	var captured := {}
	var observer := func(point: String):
		if point != "catalog_after_replace": return
		captured["witness"] = catalog.witness
		DirAccess.rename_absolute(path,held)
	catalog.checkpoint = observer
	var before := outcomes.size()
	var result: Dictionary = core.saves.manage(identity,catalog.revision(),"rename","Recovered rename")
	catalog.checkpoint = Callable()
	check("management uncertain rename retains pending scope",true,result.get("pending",false) and core.saves.pending())
	check("uncertain management has no premature outcome",before,outcomes.size())
	DirAccess.rename_absolute(held,path)
	var recovered: Dictionary = core.saves.retry_recovery()
	check("management recovery attests exact requested rename",true,recovered.committed)
	check("management recovery emits once",before+1,outcomes.size())
	for action in ["rename","delete"]:
		captured.clear()
		catalog.checkpoint = observer
		result = core.saves.manage(identity,catalog.revision(),action,"Uncommitted requested label")
		catalog.checkpoint = Callable()
		check("uncertain "+action+" waits for authority",true,result.get("pending",false))
		# A coherent external catalog-only revision for a DIFFERENT target must
		# not become an acknowledgement of this retained operation.
		var alternate: Dictionary = captured.witness.duplicate(true)
		alternate.next = alternate.old.duplicate(true)
		alternate.next.revision = captured.witness.next.revision
		alternate.next.sequence = captured.witness.next.sequence
		alternate.next.slots[SlotCatalog.key(other)].metadata.slot_name = "External "+action
		write(catalog.root.path_join("intent.json"),JSON.stringify(alternate))
		write(path,JSON.stringify(alternate.next))
		DirAccess.remove_absolute(held)
		recovered = core.saves.retry_recovery()
		check("recovered "+action+" cannot acknowledge another target",false,recovered.committed)
		check("recovered "+action+" retains exact original target",true,catalog.selected(identity).ok)
		check("recovered "+action+" preserves live reference bytes",true,FileAccess.file_exists(catalog.root.path_join(catalog.selected(identity).reference.file)))

func availability_cases(identity: Dictionary, healthy: Dictionary) -> void:
	var original_catalog: Dictionary = catalog.catalog
	var original_witness: Dictionary = catalog.witness
	var modified: Dictionary = original_catalog.duplicate(true)
	var reference: Dictionary = modified.slots[SlotCatalog.key(identity)]
	var path: String = catalog.root.path_join(reference.file)
	var original_bytes := FileAccess.get_file_as_bytes(path)
	reference.metadata.slot_name = 42
	reference.metadata.character_name = null
	reference.metadata.known_location = false
	reference.metadata.utc_unix_ms = ""
	write(catalog.root.path_join("catalog.json"),JSON.stringify(modified))
	DirAccess.remove_absolute(catalog.root.path_join("intent.json"))
	var listing: Dictionary = catalog.discover("display-loss")
	check("display loss preserves recognized identity",identity,find_row(listing,identity).identity)
	check("unreadable label uses fallback","Unnamed save",find_row(listing,identity).metadata.slot_name)
	check("unknown location uses fallback","Unknown location",find_row(listing,identity).metadata.known_location)
	check("unknown timestamp remains unknown","",find_row(listing,identity).metadata.utc_unix_ms)
	var presentation: String = preload("res://scripts/save/slot_picker_view.gd").details(reference.metadata,identity)
	check("corrupt metadata confirmation uses placeholders",true,presentation.contains("Unknown character") and presentation.contains("Unnamed save") and presentation.contains("Unknown location"))
	reference.metadata.game_clock = {"timestamp":"18446744073709551615"}
	check("out of range display clock remains unknown",true,preload("res://scripts/save/slot_picker_view.gd").details(reference.metadata,identity).contains("Unknown game time"))
	reference.sha256 = "0".repeat(64)
	write(catalog.root.path_join("catalog.json"),JSON.stringify(modified))
	listing = catalog.discover("wrong-digest")
	check("wrong digest preserves catalog authority",true,listing.ok)
	check("wrong digest marks only affected slot",false,find_row(listing,identity).availability.available)
	check("wrong digest leaves healthy slot visible",true,find_row(listing,healthy).availability.available)
	var entries: Dictionary = Bundle.Zip.decode(original_bytes).entries
	var manifest_value: Dictionary = JSON.parse_string(entries["manifest.json"].get_string_from_utf8())
	manifest_value.base_format = "999"
	entries["manifest.json"] = Bundle.json_bytes(manifest_value)
	var unsupported: Dictionary = Bundle.Zip.encode(entries)
	write_bytes(path,unsupported.bytes)
	reference.bytes = str(unsupported.bytes.size())
	reference.sha256 = Bundle.digest(unsupported.bytes)
	write(catalog.root.path_join("catalog.json"),JSON.stringify(modified))
	listing = catalog.discover("unsupported")
	check("unsupported native slot remains recognized",identity,find_row(listing,identity).identity)
	check("unsupported native slot is unavailable",false,find_row(listing,identity).availability.available)
	check("recognized unavailable rename is safe",true,core.saves.manage(identity,catalog.revision(),"rename","Unavailable renamed").committed)
	check("recognized unavailable delete is safe",true,core.saves.manage(identity,catalog.revision(),"delete").committed)
	check("unavailable delete cannot resurrect",false,catalog.selected(identity).ok)
	# Restore only this disposable fixture's explicitly held original inputs.
	write_bytes(path,original_bytes)
	write(catalog.root.path_join("catalog.json"),JSON.stringify(original_catalog))
	write(catalog.root.path_join("intent.json"),JSON.stringify(original_witness))
	check("availability fixture restores authority",true,catalog.recover().ok)

func review_slots(shell: Control, fixture: Dictionary) -> Dictionary:
	var caption := Label.new()
	caption.text = "Controlled provider fixture · Save/Load workflow review"
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.position = Vector2(36,8)
	caption.add_theme_font_size_override("font_size",14)
	caption.add_theme_color_override("font_color",Color("d2bc86"))
	shell.add_child(caption)
	var first: Dictionary = await manual("At the threshold")
	check("review first slot commits",true,first.committed)
	check("review duplicate label commits",true,(await manual("At the threshold")).committed)
	check("review designated quicksave commits",true,(await core.saves.quicksave()).committed)
	requester.target.identity.character = "2"
	check("review duplicate character group commits",true,(await manual("A distant road")).committed)
	requester.target.identity.character = "1"
	var seeded := true
	for i in 8: seeded = (await manual("Before the gate "+str(i+1))).committed and seeded
	check("review scrollable library seeds",true,seeded)
	shell.session_shell.message = "Controlled review: CORE, TIME, ITEM, DATA and Windows storage are real. Native character, movement, world, rules and package participants are controlled. Loading remains gated; no native restoration is supplied."
	shell.session_shell.open_save_picker("save")
	picker = shell.session_shell.save_picker
	picker.choose(first.identity)
	await shell.get_tree().process_frame
	await shell.get_tree().process_frame
	check("review normal picker is active",true,picker.active())
	if not fixture.get("review_smoke",false): return terminal(fixture)
	var view: Control = shell.panel.get_child(shell.panel.get_child_count()-1)
	view.buttons.new.pressed.emit()
	await shell.get_tree().process_frame
	await shell.get_tree().process_frame
	view = shell.panel.get_child(shell.panel.get_child_count()-1)
	view.name_edit.text = "Reviewed new save"
	view.name_edit.text_changed.emit(view.name_edit.text)
	view.buttons.confirm.pressed.emit()
	while core.saves.pending(): await shell.get_tree().process_frame
	await shell.get_tree().process_frame
	var saved: Dictionary = outcomes.back().identity.duplicate(true)
	check("review actual New Save handler commits",true,catalog.selected(saved).ok)
	picker.choose(saved)
	await shell.get_tree().process_frame
	await shell.get_tree().process_frame
	view = shell.panel.get_child(shell.panel.get_child_count()-1)
	view.buttons.rename.pressed.emit()
	await shell.get_tree().process_frame
	await shell.get_tree().process_frame
	view = shell.panel.get_child(shell.panel.get_child_count()-1)
	view.name_edit.text = "Reviewed rename"
	view.name_edit.text_changed.emit(view.name_edit.text)
	view.buttons.confirm.pressed.emit()
	check("review actual rename handler commits","Reviewed rename",catalog.selected(saved).reference.metadata.slot_name)
	picker.begin("delete")
	await shell.get_tree().process_frame
	await shell.get_tree().process_frame
	view = shell.panel.get_child(shell.panel.get_child_count()-1)
	check("review delete safe focus",true,view.buttons.cancel.has_focus())
	await RenderingServer.frame_post_draw
	check("review delete confirmation capture",OK,shell.get_viewport().get_texture().get_image().save_png(sandbox.path_join("delete-confirmation.png")))
	view.buttons.cancel.pressed.emit()
	check("review delete cancellation keeps selection",saved,picker.selection.identity)
	picker.begin("delete")
	await shell.get_tree().process_frame
	await shell.get_tree().process_frame
	view = shell.panel.get_child(shell.panel.get_child_count()-1)
	view.buttons.confirm.pressed.emit()
	check("review actual permanent delete handler commits",false,catalog.selected(saved).ok)
	picker.choose(first.identity)
	await shell.get_tree().process_frame
	await shell.get_tree().process_frame
	view = shell.panel.get_child(shell.panel.get_child_count()-1)
	check("review default primary actions visible",true,view.buttons.delete.get_global_rect().end.y <= shell.get_viewport_rect().size.y)
	var scroll: ScrollContainer = view.find_child("SlotList",true,false)
	check("review selected row scrolls into view",true,scroll.scroll_vertical > 0)
	await RenderingServer.frame_post_draw
	check("review picker capture",OK,shell.get_viewport().get_texture().get_image().save_png(sandbox.path_join("save-slots-review.png")))
	picker.back()
	shell.session_shell.open_save_picker("load")
	picker = shell.session_shell.save_picker
	await shell.get_tree().process_frame
	await shell.get_tree().process_frame
	view = shell.panel.get_child(shell.panel.get_child_count()-1)
	var group_before: String = picker.group
	var revision_before: String = catalog.revision()
	view.buttons["next-character"].grab_focus()
	var confirm := InputEventJoypadButton.new()
	confirm.device = 7
	confirm.button_index = JOY_BUTTON_A
	confirm.pressed = true
	shell.session_shell.route_controls(confirm)
	check("review controller Confirm changes character group",true,picker.group != group_before)
	var group_after: String = picker.group
	await shell.get_tree().process_frame
	await shell.get_tree().process_frame
	shell.session_shell.route_controls(confirm)
	check("review held controller Confirm cannot repeat group step",group_after,picker.group)
	confirm.pressed = false
	shell.session_shell.route_controls(confirm)
	check("review group browsing keeps quickload character","1",core.saves.quick_target().reference.identity.character)
	check("review group navigation never submits",revision_before,catalog.revision())
	picker.choose_group("1")
	picker.choose(first.identity)
	DisplayServer.window_set_size(Vector2i(640,720))
	await shell.get_tree().process_frame
	await shell.get_tree().process_frame
	await shell.get_tree().process_frame
	view = shell.panel.get_child(shell.panel.get_child_count()-1)
	check("review compact layout has no horizontal overflow",true,view.get_combined_minimum_size().x <= shell.get_viewport_rect().size.x-48)
	view.buttons.back.grab_focus()
	check("review compact Back focus reachable",true,view.buttons.back.has_focus())
	var ratio: float = float(shell.get_window().size.x)/shell.get_viewport_rect().size.x
	check("review compact text remains readable",true,view.buttons.back.get_theme_font_size("font_size")*ratio >= 17.5)
	await RenderingServer.frame_post_draw
	check("review compact picker capture",OK,shell.get_viewport().get_texture().get_image().save_png(sandbox.path_join("save-slots-compact.png")))
	return terminal(fixture)
