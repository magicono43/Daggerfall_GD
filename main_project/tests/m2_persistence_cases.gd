extends "res://tests/m2_entry_cases.gd"
## Separate writer/reader processes select production entry, capture, publication,
## preflight and completion. Only storage, input and failure boundaries are controlled.
const Plain = preload("res://scripts/save/bounded_json.gd")
const Bundle = preload("res://scripts/save/generation_bundle.gd")
var stage := ""
var terminals := []
var _load_serial := 0
var _covered_frames := 0
var _uncovered_frames := 0

func observe_native_cover() -> void:
	if core.busy() and core.last_intent.get("mode") == "load" and not core.snapshot().ready:
		_covered_frames += 1
		if not host.get_node("StartupBackdrop").is_visible_in_tree() or shell.vitals_view.is_visible_in_tree(): _uncovered_frames += 1

func result() -> Dictionary:
	var r := super.result()
	r.fixture = "m2-persistence-v1"; r.stage = stage
	return r

func frames(count := 3) -> void:
	for i in count: await host.get_tree().physics_frame

func return_title() -> void:
	if shell.save_picker != null and shell.save_picker.active(): shell.save_picker.back()
	if shell.windows.top().get("window") != "pause": shell.pause()
	shell.render(); select_control("Return to Title"); confirm_discard(); await wait_entry(); shell.render()

# Exercise exact retry at the real admitted CHAR gate, before the stock entry
# requests the same reservation. No actor or save generation is fabricated.
func allocation_retry(attempts: Array) -> Callable:
	return func(_old: Dictionary, current: Dictionary, _reason: String):
		if current.phase == "initializing" and not core._operation.has("native_original") and attempts.is_empty():
			var ticket: Dictionary = core.ticket()
			attempts.append(core.actors.save_characters.allocate(core.provider,ticket))
			attempts.append(core.actors.save_characters.allocate(core.provider,{"scope":ticket.scope,"generation":ticket.generation,"id":ticket.id}))

func allocation_checks() -> void:
	var first: String = core.saves.current_character()
	await return_title()
	var attempts := []
	var retry := allocation_retry(attempts)
	core.state_changed.connect(retry)
	start_scenario(); await wait_entry()
	core.state_changed.disconnect(retry)
	check("distinct fresh entry ready",true,core.snapshot().ready)
	check("fresh CHAR reservation retry retained",true,attempts.size() == 2 and attempts[0].get("ok",false) and attempts[0] == attempts[1])
	check("actual entry uses retained CHAR reservation",attempts[0].get("character","") if not attempts.is_empty() else "missing",core.saves.current_character())
	var second: String = core.saves.current_character()
	check("distinct fresh character identity",true,second != first and preload("res://scripts/item/identity_allocator.gd").valid(second))
	await return_title()
	host.controller.storage.adapter.faults["character_reserve"] = true
	start_scenario(); await wait_entry()
	host.controller.storage.adapter.faults.clear()
	check("failed durable reservation cannot reveal",true,not core.snapshot().ready and core.snapshot().session.is_empty())
	check("failed reservation cleans actor and geometry",true,core.actors._actors.is_empty() and shell.dungeon_assembly._committed.is_empty())
	check("reservation failure has safe recovery",true,core.recover_menu())
	shell.render(); start_scenario(); await wait_entry()
	check("fresh retry after reservation failure ready",true,core.snapshot().ready)
	var after: String = core.saves.current_character()
	var ids = preload("res://scripts/item/identity_allocator.gd")
	check("staged failed character number never reused",ids.successor(ids.successor(second)),after)
	write(sandbox.path_join("allocation.json"),JSON.stringify({"last_writer_character":after}))

func snapshot() -> Dictionary:
	var scope: String = core.snapshot().session
	var item: Dictionary = core.items.persistence.capture_native_checkpoint(core.provider,scope)
	item.erase("revision") # Transient transaction/freshness serial is not a durable owner fact.
	return {"character":core.saves.current_character(),"actor":core.actors.persistence.capture_records(core.provider,scope),"world":core.world.capture_records(core.provider,scope),"movement":shell.placement.persistence.capture_records(core.provider,scope),"time":core.calendar.capture_payload(),"item":item}

func save_named(label: String, expected_commit := true) -> Dictionary:
	if shell.windows.top().get("window") != "pause": shell.pause()
	shell.render(); select_control("Save"); shell.render()
	if shell.save_picker == null or not shell.save_picker.active(): return {}
	select_control("New Save"); shell.render()
	var edit := host.panel.find_child("SaveName",true,false) as LineEdit
	check("stock save name field",true,is_instance_valid(edit))
	if not is_instance_valid(edit): return {}
	edit.text = label; edit.text_changed.emit(label)
	select_control("Confirm")
	for i in 18000:
		await host.get_tree().process_frame
		if not shell.save_picker.pending: break
	check("stock publication committed" if expected_commit else "stock unsupported phase rejects capture",expected_commit,not terminals.is_empty() and terminals[-1].get("committed",false))
	if terminals.is_empty() or not terminals[-1].get("committed",false): observations.capture_failure = shell.placement.persistence.capture_records(core.provider,core.snapshot().session)
	observations["save-"+label] = terminals[-1] if not terminals.is_empty() else {"feedback":shell.save_picker.feedback,"diagnostic":shell.save_picker.feedback_diagnostic}
	shell.render()
	return shell.save_picker.selection.get("identity",{}).duplicate(true) if not terminals.is_empty() and terminals[-1].get("committed",false) else {}

func load_slot(identity: Dictionary, cancel := false, disclosure := "", guild := false) -> void:
	_load_serial += 1
	if shell.save_picker != null and shell.save_picker.active(): shell.save_picker.back()
	if core.snapshot().ready and shell.windows.top().get("window") != "pause": shell.pause()
	shell.render(); select_control("Load" if core.snapshot().ready else "Load Game"); shell.render()
	var picker: RefCounted = shell.save_picker
	# A focused course can save several fresh visits/characters. Navigate the
	# actual stock group controls before looking for the exact saved slot.
	for group in picker.listing.get("groups",[]).size():
		if picker.group == identity.character: break
		var next := host.panel.find_child("next-character",true,false) as Button
		if not is_instance_valid(next): break
		next.pressed.emit(); shell.render()
	check("stock saved character group",identity.character,picker.group)
	var control := host.panel.find_child(("slot-"+identity.character+"/"+identity.slot).validate_node_name(),true,false) as Button
	check("stock exact slot control",true,is_instance_valid(control))
	if not is_instance_valid(control): return
	control.pressed.emit(); shell.render(); select_control("Load selected save")
	host.render()
	check("load covered before completion",true,core.busy() and not core.gates.simulation())
	if DisplayServer.get_name() != "headless": await capture(host,"m2-"+stage+"-covered-load-"+str(_load_serial))
	if not disclosure.is_empty():
		for frame in 1800:
			if not core.busy() or core.snapshot().phase in ["confirmation","disclosure"]: break
			await host.get_tree().process_frame
		var details: Dictionary = core.operation_details()
		observations["warning-"+str(_load_serial)] = details
		var notices: Array = details.get("consequences",[])
		if guild:
			_stale_guild_selection(details)
			check("exact inactive membership",true,core.snapshot().phase=="disclosure" and notices.size()==1 and notices[0].policy=="inactive-guild-v1" and notices[0].text.contains("south") and notices[0].text.contains("inactive"))
		else: check("disclosure without extra discard prompt",true,core.snapshot().phase=="disclosure" and notices.size()==1 and notices[0].policy=="inactive-map-v1" and not notices[0].text.contains("Archive"))
		if core.snapshot().phase != "disclosure": return
		if disclosure=="timer" and not guild: check("loose localized disclosure","Your unavailable marks will be kept.",notices[0].text)
		shell.render()
		await frames(2)
		if DisplayServer.get_name()!="headless": await capture(host,"warning-"+disclosure)
		var timer: SceneTreeTimer = shell._disclosure_timer
		check("disclosure owns the reading timer",true,timer!=null and timer.timeout.is_connected(shell._disclosure_elapsed))
		if timer==null: return
		if disclosure != "timer": select_control(disclosure)
		await wait_entry()
		shell.render()
		check("disclosure callback released",true,shell._disclosure_request.is_empty() and shell._disclosure_timer==null and not timer.timeout.is_connected(shell._disclosure_elapsed))
		if disclosure=="Cancel":
			check("stale disclosure cannot proceed",false,core.continue_disclosure(details.ticket))
			if DisplayServer.get_name()!="headless": await capture(host,"cancelled")
		return
	await wait_entry()
	if guild:
		var decision: Dictionary = core.operation_details()
		_stale_guild_selection(decision)
		check("discard includes recovery",true,core.snapshot().phase=="confirmation" and decision.consequences.size()==1 and decision.consequences[0].policy=="inactive-guild-v1")
	if cancel and core.snapshot().phase == "confirmation":
		shell.render(); select_control("Keep Playing")
	else: confirm_discard()
	await wait_entry()
	shell.render()
	observations["load-"+str(checks.size())] = {"state":core.snapshot(),"outcome":core._receipts.get(core.last_intent.id,{})}

func _stale_guild_selection(details: Dictionary) -> void:
	var stale: Dictionary = details.selection.duplicate(true)
	stale.revision = str(int(stale.revision)+1)
	check("stale recovery selection","stale_target",core.saves.validate_load(stale,false).get("kind"))
	check("attested selection remains current",true,core.saves.validate_load(details.selection,false).ok and core.operation_details()==details)

func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage
	if DisplayServer.get_name() != "headless": RenderingServer.frame_pre_draw.connect(observe_native_cover)
	core.saves.terminal.connect(func(r: Dictionary): terminals.append(r.duplicate(true)))
	var controller: RefCounted = host.controller
	var light: float = 0.9 if stage == "writer" else 1.1
	if stage == "writer": write(controller.mods.root.path_join("Overrides/p2-presentation.json"),JSON.stringify({"domain":"session.scenarios","path":"catalog","operation":"patch","entries":[{"id":"m2-walking-room","value":{"description":"P2 walking persistence presentation override.","lighting":{"ambient":0.6,"energy":light,"range":14}}}]}))
	var started := Time.get_ticks_usec()
	controller.select_folder(fixture.classic_source)
	observations.prepare_usec = Time.get_ticks_usec()-started
	check("complete production composition publishes",true,controller.prepared_content.ok)
	if not controller.prepared_content.ok: return result()
	controller.continue_to_menu("run"); host.render(); shell.synchronize_startup()
	check("production M2 provider selected",true,core.provider.get_script() == preload("res://scripts/session/m2_entry_provider.gd"))
	check("normal scenario loose presentation attribution","@loose",core.provider.scenario().record.fields.lighting.provider)
	if stage == "writer":
		start_scenario(); await wait_entry()
		check("fresh walking session ready",true,core.snapshot().ready)
		if not core.snapshot().ready:
			observations.failure = core._receipts.get(core.last_intent.id,{}); return result()
		var character: String = core.saves.current_character()
		check("CHAR allocated canonical nonzero uint64",true,preload("res://scripts/item/identity_allocator.gd").valid(character))
		check("empty real ITEM baseline",0,core.items._possessions.size())
		check("real inventory bound",true,shell.inventory_view != null and not shell.inventory_view.context.is_empty())
		check("fresh stock inventory opens",true,shell.open_inventory().ok)
		shell.render(); await frames()
		check("fresh actual inventory window","inventory",shell.windows.top().get("window"))
		check("fresh inventory composes real actor paper doll",true,shell.inventory_view._pane_nodes.has("paperdoll"))
		if DisplayServer.get_name() != "headless": await capture(host,"m2-fresh-empty-inventory")
		shell.inventory_view.close()
		await frames()
		var before: Vector3 = shell.placement.snapshot().position
		key(KEY_S,true); await frames(25); key(KEY_S,false); await frames()
		check("writer walked away from opening",true,shell.placement.snapshot().position.distance_to(before) > 0.1)
		var look := InputEventMouseMotion.new(); look.relative = Vector2(67,-12); host.get_viewport().push_input(look); await frames()
		var identity := await save_named("P2 cold continuation")
		if identity.is_empty(): return result()
		var saved := snapshot()
		for owner in ["actor","world","movement","time","item"]: check("writer settled "+owner,true,saved[owner].get("ok",false))
		var invalid_clock: Dictionary = saved.movement.payload.duplicate(true)
		invalid_clock.ground.clock.remainder_ns = 1000
		check("native clock rejects non-submicrosecond remainder",false,shell.placement.persistence.save_validate(invalid_clock).ok)
		invalid_clock = saved.movement.payload.duplicate(true); invalid_clock.ground.clock.serial = 0
		check("native clock rejects proof identity reuse",false,shell.placement.persistence.save_validate_links({"base/movement":invalid_clock,"base/character":saved.actor.payload,"base/world":saved.world.payload}).ok)
		check("fresh capture preserved CHAR identity",character,saved.character)
		write(sandbox.path_join("expected.json"),Bundle.json_bytes({"identity":identity,"state":saved}).get_string_from_utf8())
		if DisplayServer.get_name() != "headless": await capture(host,"m2-writer-save-picker")
		# Failed overwrite at real publication boundary cannot replace the slot.
		var catalog: RefCounted = core.saves.publication_catalog()
		var committed: Dictionary = catalog.catalog
		select_control("Overwrite…"); shell.render(); select_control("Cancel"); shell.render()
		check("overwrite cancellation preserves committed authority",committed,catalog.catalog)
		select_control("New Save"); shell.render(); select_control("Cancel"); shell.render()
		check("new-save cancellation creates no slot",committed,catalog.catalog)
		check("save cancellation preserves current character",character,core.saves.current_character())
		controller.storage.adapter.faults["catalog_stage"] = true
		shell.save_picker.begin("overwrite"); shell.render(); select_control("Confirm")
		for i in 18000:
			await host.get_tree().process_frame
			if not shell.save_picker.pending: break
		controller.storage.adapter.faults.clear()
		check("failed overwrite preserves committed authority",committed,catalog.catalog)
		check("failed overwrite reported failure",false,terminals[-1].get("committed",false))
		check("failure preserves live session",true,core.snapshot().ready and core.saves.current_character() == character)
		await allocation_checks()
	else:
		var decoded := Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("expected.json")))
		check("cold reader has independent writer evidence",true,decoded.ok)
		if not decoded.ok: return result()
		var expected: Dictionary = decoded.value
		var observation_hold: int = core.gates.acquire("p2-observation","",["simulation","input"])
		await load_slot(expected.identity)
		check("cold native session ready",true,core.snapshot().ready)
		if not core.snapshot().ready: return result()
		# Pause before another ordinary physics interval can alter saved endpoints.
		shell.pause(); shell.render()
		var actual := snapshot()
		for owner in ["actor","world","movement","time","item"]:
			check("cold reader exact saved "+owner,expected.state[owner].get("payload"),actual[owner].get("payload"))
		check("cold reader retained character identity",expected.state.character,actual.character)
		check("cold load walking capability",true,shell.m2_walking() and not core.player_combat.available() and not core.physical.available())
		check("cold load actual lighting",true,is_instance_valid(core.provider._light))
		check("cold load uses current allowed presentation override",true,is_instance_valid(core.provider._light) and absf(core.provider._light.light_energy-light) < 0.000001)
		check("cold load real HUD",core.player_actor,shell.vitals_view.actor)
		check("cold load single capsule",1,shell.placement.find_children("*","CharacterBody3D",true,false).size())
		check("load retains independent observation hold",false,core.gates.simulation())
		core.gates.release(observation_hold,"p2-observation")
		check("restored stock inventory opens",true,shell.open_inventory().ok)
		shell.render(); await frames()
		check("restored inventory composes saved actor paper doll",true,shell.inventory_view._pane_nodes.has("paperdoll"))
		shell.inventory_view.close(); shell.render()
		select_control("Resume"); await frames()
		var pose: Vector3 = shell.placement.snapshot().position
		key(KEY_S,true); await frames(12); key(KEY_S,false); await frames()
		check("cold load walking resumes",true,shell.placement.snapshot().position.distance_to(pose) > 0.05)
		if DisplayServer.get_name() != "headless": await capture(host,"m2-reader-restored-walking")
		var again := await save_named("P2 saved again")
		check("continued walking actually settles CHAR work",true,core.actors.ground_capabilities(core.snapshot().session,core.player_actor).activity_game > expected.state.movement.payload.ground.clock.game)
		check("loaded save keeps character",expected.identity.character,again.get("character"))
		if not again.is_empty():
			await load_slot(again)
			check("save-again reload ready",true,core.snapshot().ready)
			check("save-again same character",expected.identity.character,core.saves.current_character())
			await rejected_load_check(again)
			var outgoing: String = core.snapshot().session
			await load_slot(again,true)
			check("stock load cancellation preserves outgoing session",true,core.snapshot().ready and core.snapshot().session == outgoing and core._receipts[core.last_intent.id].result.kind == "Cancelled")
			if shell.save_picker.active(): shell.save_picker.back()
			shell.pause(); shell.render()
			var quick: Dictionary = await core.saves.quicksave()
			check("loaded session real quicksave commits",true,quick.get("committed",false))
			check("quicksave retains current character",expected.identity.character,quick.get("identity",{}).get("character"))
		var last_writer: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(sandbox.path_join("allocation.json")))
		await return_title()
		start_scenario(); await wait_entry()
		check("cold process allocates distinct fresh character",preload("res://scripts/item/identity_allocator.gd").successor(last_writer.last_writer_character),core.saves.current_character())
		if not core.snapshot().ready: observations.fresh_failure = core._receipts.get(core.last_intent.id,{})
	observations.publication = controller.providers.definitions.timings.duplicate(true)
	if DisplayServer.get_name() != "headless":
		RenderingServer.frame_pre_draw.disconnect(observe_native_cover)
		check("actual native render frames stay covered",0,_uncovered_frames)
		if stage == "reader": check("cold native reconstruction actually rendered covered frames",true,_covered_frames > 0)
		observations.native_covered_frames = _covered_frames
	shell.request_quit(); shell.render()
	check("normal quit requests discard confirmation","confirmation",shell.quit_phase)
	select_control("Discard and Quit")
	check("normal quit retires current session",true,core.snapshot().session.is_empty() and not core.snapshot().ready)
	observations.shutdown_phase = shell.quit_phase
	return result()

func rejected_load_check(identity: Dictionary) -> void:
	shell.pause(); shell.render()
	check("rejected-load comparison settles actual performed work",true,shell.ground.prepare_save_capture(core.snapshot().session).get("ok",false))
	# Corrupt only the selected bytes after the stock control captured its exact
	# selection. Real preflight must reject before retiring the outgoing session.
	var catalog: RefCounted = core.saves.publication_catalog()
	var reference: Dictionary = catalog.selected(identity).reference
	var path: String = catalog.root.path_join(reference.file)
	var bytes := FileAccess.get_file_as_bytes(path)
	var scope: String = core.snapshot().session
	var actor: Dictionary = core.actors.projection(scope,core.player_actor).record
	var world: Dictionary = core.world.projection(scope).state
	var inventory: RefCounted = shell.inventory_view
	var mutated := [false]
	var corrupt := func(_old: Dictionary, current: Dictionary, _reason: String):
		if current.phase == "preflight" and not mutated[0]:
			mutated[0] = true
			var file := FileAccess.open(path,FileAccess.WRITE); file.store_buffer("corrupt required generation".to_utf8_buffer()); file.close()
	core.state_changed.connect(corrupt)
	await load_slot(identity)
	core.state_changed.disconnect(corrupt)
	var file := FileAccess.open(path,FileAccess.WRITE); file.store_buffer(bytes); file.close()
	check("real preflight rejects selected required bytes",true,mutated[0] and core._receipts[core.last_intent.id].result.kind == "Failed")
	check("rejected load preserves outgoing session",true,core.snapshot().ready and core.snapshot().session == scope)
	check("rejected load preserves actual actor",actor,core.actors.projection(scope,core.player_actor).record)
	check("rejected load preserves WORLD visit",world,core.world.projection(scope).state)
	check("rejected load preserves bound inventory",true,shell.inventory_view == inventory)
	check("source bytes restored after controlled failure",reference.sha256,FileAccess.get_sha256(path))
	if shell.save_picker != null and shell.save_picker.active(): shell.save_picker.back()
