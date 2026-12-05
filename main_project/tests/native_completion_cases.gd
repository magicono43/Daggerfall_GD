extends "res://tests/native_room_cases.gd"
## Native source stimuli remain labelled by the inherited course. Continuation
## replaces that test participant with the production local provider.
var completion_provider: RefCounted
var completion_results: Array = []
var completion_cover_failures := 0
var observer_calls := 0
var observer_coherent := true
var diagnostics: Array = []
var native_view_factory := NativeViewFactory.new()

class NativeViewFactory extends "res://tests/item_equipment_cases.gd".ViewFactory:
	var native_mode := ""
	func create(shell: RefCounted) -> RefCounted:
		calls += 1
		return null if fail_create else preload("res://tests/native_restore_mod_cases.gd").create_view(native_mode,shell)

class BoundaryProvider extends "res://scripts/session/native_local_provider.gd":
	var pause_phase := ""
	var pending := {}
	var failure := false
	var fail_cleanup := false
	var skip := false
	var modal := 0
	var cleanup_calls := 0
	var omit_item_requester := false
	var reentrant := false
	var reentry_attempts := 0
	func save_complete(packet: Dictionary) -> Dictionary:
		if packet.phase == pause_phase:
			pending = packet.duplicate(true)
			return {"pending":true,"request":packet}
		var result: Dictionary = super.save_complete(packet)
		reentry_attempts += 1
		reentrant = reentrant or lifecycle().completion.complete(self,packet,result)
		return result
	func release_pending() -> Dictionary:
		var packet := pending.duplicate(true); pending.clear()
		if failure: return {"ok":false,"request":packet,"reason":"Injected required completion failure: "+packet.phase}
		if skip: return {"ok":true,"request":packet}
		return super.save_complete(packet)
	func cleanup(ticket: Dictionary, old_scope: String) -> Dictionary:
		cleanup_calls += 1
		if fail_cleanup and not old_scope.is_empty(): return {"ok":false,"reason":"Injected late cleanup failure"}
		return super.cleanup(ticket,old_scope)
	func save_restore_services(ticket: Dictionary) -> Dictionary:
		var result: Dictionary = super.save_restore_services(ticket)
		if result.ok and omit_item_requester: result.services = result.services.filter(func(service): return service.provider != self)
		return result

func configure_combat_content(controller: RefCounted, root: String, package: Dictionary) -> void:
	view_factory = native_view_factory
	check("completion real inventory factory registration",true,controller.providers.stage_inventory_view("player.course","1.0.0",view_factory.create).ok)
	write(controller.mods.root.path_join("Overrides/native-inventory-view.json"),JSON.stringify({"domain":"item.equipment","path":"profiles","operation":"patch","entries":[{"id":"stock-view","value":{"provider":"player.course"}}]}))
	var visual_profiles: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/first_person.json")).entries[0].value.profiles
	visual_profiles.dagger.required = true
	write(controller.mods.root.path_join("Overrides/native-first-person.json"),JSON.stringify({"domain":"av.first-person","path":"profiles","operation":"patch","entries":[{"id":"stock","value":{"profiles":visual_profiles}}]}))
	super.configure_combat_content(controller,root,package)
	package.capabilities.append("text-catalog-v1")
	package.content.append("completion.csv")
	write(root.path_join("completion.csv"),"schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value\ntext-catalog-v1,text-token-v1,save-slots,fr,load.complete.presentation,add,en,false,false,,false,Préparation de la vue restaurée ; jeu suspendu.\ntext-catalog-v1,text-token-v1,save-slots,fr,load.retry_cleanup,add,en,false,false,,false,Réessayer le nettoyage\ntext-catalog-v1,text-token-v1,save-slots,fr,load.complete.input,add,en,false,false,,false,{unexpected:string:plain}\n")
	write(root.path_join("mod.json"),JSON.stringify(package))

func held_key(code: int, down: bool) -> void:
	var event := InputEventKey.new(); event.physical_keycode = code; event.pressed = down
	shell_owner.action_input.observe(event); shell_owner.action_input.accept(event)
func control_texts(node: Node) -> Array:
	var texts := []
	if node is Label or node is Button: texts.append(node.text)
	for child in node.get_children(): texts.append_array(control_texts(child))
	return texts
func held_mouse(code: int, down: bool) -> void:
	var event := InputEventMouseButton.new(); event.button_index = code; event.pressed = down
	shell_owner.action_input.observe(event); shell_owner.action_input.accept(event)
func controller_axis(axis: int, value: float) -> void:
	var event := InputEventJoypadMotion.new(); event.device = 71; event.axis = axis; event.axis_value = value
	shell_owner.action_input.observe(event); shell_owner.route_controls(event); shell_owner.action_input.accept(event)
func observe_restored(name: String, context: Dictionary) -> void:
	if name != "session_restored": return
	observer_calls += 1
	observer_coherent = observer_coherent and core.snapshot() == context and context.ready and shell_owner.vitals_view.scope == context.session and shell_owner.inventory_view.context.session == context.session
func failing_observer(name: String, _context: Dictionary) -> void:
	if name == "session_restored": push_error("Injected optional observer failure")
func settle_load(shell: Control, pending_provider: RefCounted = null) -> void:
	for i in 300:
		if core.snapshot().phase == "confirmation": core.confirm(core.ticket(),true)
		if not core.busy() or (pending_provider != null and not pending_provider.pending.is_empty()): break
		await shell.get_tree().physics_frame

func boundary_checks(shell: Control, fixture: Dictionary, hold: int) -> void:
	var cover := func():
		if core.busy() and not core.snapshot().ready and (not shell.get_node("StartupBackdrop").is_visible_in_tree() or shell_owner.vitals_view.is_visible_in_tree()): completion_cover_failures += 1
	RenderingServer.frame_pre_draw.connect(cover)
	core.milestone.connect(failing_observer)
	core.milestone.connect(observe_restored)
	core.diagnostic.connect(func(reason): diagnostics.append(reason))
	for phase in ["runtime","derived","ui","input","presentation"]:
		var provider := BoundaryProvider.new(shell_owner); provider.pause_phase = phase
		core.provider = provider
		var before := restored_count
		core.request({"id":"completion-delayed-"+phase,"mode":"load","origin":core.snapshot().session,"selection":completion_source.selection})
		await settle_load(shell,provider)
		var packet := provider.pending.duplicate(true)
		check("completion required delay retains "+phase,true,not packet.is_empty() and core.busy() and not core.snapshot().ready and restored_count == before and not core.gates.simulation() and not core.gates.gameplay_input())
		if packet.is_empty(): continue
		check("completion wrong-owner rejects "+phase,false,core.completion.complete(self,packet,{"ok":true,"request":packet}))
		var stale := packet.duplicate(true); stale.ticket.scope = "retired-scope"
		check("completion stale-scope rejects "+phase,false,core.completion.complete(provider,stale,{"ok":true,"request":stale}))
		stale = packet.duplicate(true); stale.provider = "wrong-provider"
		check("completion wrong-provider rejects "+phase,false,core.completion.complete(provider,stale,{"ok":true,"request":stale}))
		shell_owner.schedule_render()
		for i in 2: await shell.get_tree().process_frame
		check("completion delayed loading cover "+phase,true,shell.get_node("StartupBackdrop").is_visible_in_tree() and not shell_owner.vitals_view.is_visible_in_tree())
		if phase == "presentation":
			shell.controller.providers.presentation.locale = "fr"
			shell_owner.schedule_render()
			for i in 2: await shell.get_tree().process_frame
			check("completion actual mod locale text",true,control_texts(shell.panel).has("Préparation de la vue restaurée ; jeu suspendu."))
			check("completion missing text independent fallback","Fallback",shell_owner.save_text("completion.missing","Fallback"))
			check("completion malformed translation recovers base English","Preparing a fresh input handoff. Gameplay remains suspended.",shell_owner.save_text("load.complete.input","Input fallback"))
			if DisplayServer.get_name() != "headless": await capture(shell,"native-completion-covered-fr")
			shell.controller.providers.presentation.locale = "en"
		# Calling complete from inside a required participant cannot consume it.
		var outcome: Dictionary = provider.release_pending()
		check("completion exact owner result accepted "+phase,true,core.completion.complete(provider,packet,outcome))
		check("completion duplicate owner result rejects "+phase,false,core.completion.complete(provider,packet,outcome))
		await settle_load(shell)
		check("completion synchronous reentry is owned "+phase,true,provider.reentry_attempts > 0 and not provider.reentrant)
		check("completion delayed entry succeeds once "+phase,[true,before+1],[core.snapshot().ready,restored_count])
	check("completion observers see coherent committed state",true,observer_coherent and observer_calls == 5)
	check("completion observer failure diagnosed",true,diagnostics.any(func(reason): return reason.contains("optional Session Restored observer failed")))
	core.milestone.disconnect(failing_observer)
	observations.optional_observer_failures = diagnostics.filter(func(reason): return reason.contains("optional Session Restored observer failed")).size()
	# The selected registered view really fails after preflight, rather than
	# replacing a required UI result with a synthetic phase failure.
	var ui_failure := BoundaryProvider.new(shell_owner); ui_failure.pause_phase = "ui"
	core.provider = ui_failure
	core.request({"id":"completion-real-ui-failure","mode":"load","origin":core.snapshot().session,"selection":completion_source.selection})
	await settle_load(shell,ui_failure)
	var ui_packet := ui_failure.pending.duplicate(true)
	check("completion real UI fault reaches required participant",true,not ui_packet.is_empty())
	view_factory.fail_create = true
	core.completion.complete(ui_failure,ui_packet,ui_failure.release_pending())
	check("completion real selected UI failure cleans",[false,false],[core.snapshot().ready,core.busy()])
	view_factory.fail_create = false
	var art_failure := BoundaryProvider.new(shell_owner); art_failure.pause_phase = "presentation"
	core.provider = art_failure
	core.request({"id":"completion-real-art-failure","mode":"load","origin":core.snapshot().session,"selection":completion_source.selection})
	await settle_load(shell,art_failure)
	var art_packet := art_failure.pending.duplicate(true)
	check("completion real art fault reaches required participant",true,not art_packet.is_empty())
	shell_owner.first_person_visuals.faults.art_unavailable = true
	core.completion.complete(art_failure,art_packet,art_failure.release_pending())
	check("completion real required art failure cleans",[false,false],[core.snapshot().ready,core.busy()])
	shell_owner.first_person_visuals.faults.clear()
	for phase in ["runtime","derived","ui","input","presentation"]:
		var provider := BoundaryProvider.new(shell_owner); provider.pause_phase = phase; provider.failure = true
		core.provider = provider
		var before := restored_count
		core.request({"id":"completion-failed-"+phase,"mode":"load","origin":core.snapshot().session,"selection":completion_source.selection})
		await settle_load(shell,provider)
		var packet := provider.pending.duplicate(true)
		check("completion failure reaches boundary "+phase,true,not packet.is_empty())
		if packet.is_empty(): continue
		core.completion.complete(provider,packet,provider.release_pending())
		check("completion late failure cleans safely "+phase,[false,false,false,before],[core.busy(),core.snapshot().ready,core.cleanup_blocked(),restored_count])
		check("completion late failure preserves source "+phase,completion_source.bytes,NativeBundle.digest(FileAccess.get_file_as_bytes(core.saves.publication_catalog().root.path_join(completion_source.selection.reference.file))))
	# An unperformed derived phase cannot be replaced by a matching Boolean ack.
	var missing := BoundaryProvider.new(shell_owner); missing.pause_phase = "derived"; missing.skip = true
	core.provider = missing
	core.request({"id":"completion-missing-participant","mode":"load","origin":core.snapshot().session,"selection":completion_source.selection})
	await settle_load(shell,missing)
	var missing_packet := missing.pending.duplicate(true)
	core.completion.complete(missing,missing_packet,missing.release_pending())
	check("completion Boolean ack cannot replace required owner",false,core.snapshot().ready)
	var early := BoundaryProvider.new(shell_owner); early.omit_item_requester = true
	core.provider = early
	core.request({"id":"completion-early-link-failure","mode":"load","origin":core.snapshot().session,"selection":completion_source.selection})
	await settle_load(shell)
	check("completion early failure retires prepared completion",true,not core.snapshot().ready and core.completion._plan.is_empty() and not core.busy())
	# Keep the actual retiring provider when the configured incoming provider changes.
	var unsafe := BoundaryProvider.new(shell_owner); unsafe.pause_phase = "presentation"; unsafe.failure = true; unsafe.fail_cleanup = true
	core.provider = unsafe
	core.request({"id":"completion-unsafe-cleanup","mode":"load","origin":core.snapshot().session,"selection":completion_source.selection})
	await settle_load(shell,unsafe)
	var unsafe_packet := unsafe.pending.duplicate(true)
	check("completion cleanup fault follows real presentation boundary",true,not unsafe_packet.is_empty() and core.snapshot().session == unsafe_packet.get("ticket",{}).get("scope"))
	core.completion.complete(unsafe,unsafe_packet,unsafe.release_pending())
	check("completion cleanup failure blocks entry",true,core.cleanup_blocked())
	var retiring_calls := unsafe.cleanup_calls
	core.provider = preload("res://scripts/session/native_local_provider.gd").new(shell_owner)
	check("completion unsafe new request rejects","busy",core.request({"id":"completion-unsafe-new","mode":"load","origin":core.snapshot().session,"selection":completion_source.selection}).kind)
	unsafe.fail_cleanup = false
	shell.controller.providers.presentation.locale = "fr"
	shell_owner.schedule_render()
	for i in 2: await shell.get_tree().process_frame
	var retry_button: Button
	for node in shell.panel.get_children():
		if node is Button and node.text == "Réessayer le nettoyage": retry_button = node
	check("completion recovery localized retry visible",true,retry_button != null and shell.get_viewport_rect().encloses(retry_button.get_global_rect()))
	if retry_button != null: retry_button.grab_focus()
	if DisplayServer.get_name() != "headless": await capture(shell,"native-completion-cleanup-fr")
	shell_owner.action_input.connection_changed(71,true); shell_owner.action_input.select_controller(71)
	var confirm := InputEventJoypadButton.new(); confirm.device = 71; confirm.button_index = JOY_BUTTON_A; confirm.pressed = true
	var routed: bool = shell_owner.route_controls(confirm)
	confirm.pressed = false; shell_owner.route_controls(confirm)
	check("completion simulated controller retries retiring provider",true,routed and unsafe.cleanup_calls == retiring_calls+1 and not core.cleanup_blocked())
	shell.controller.providers.presentation.locale = "en"
	core.request({"id":"completion-fresh-retry","mode":"load","origin":core.snapshot().session,"selection":completion_source.selection})
	await settle_load(shell)
	check("completion fresh retry reaches usable entry",true,core.snapshot().ready)
	check("completion independent hold survives all cleanup",true,core.gates._holds.has(hold))
	RenderingServer.frame_pre_draw.disconnect(cover)
	check("completion no incomplete rendered reveal",0,completion_cover_failures)

func completion_input_checks(shell: Control, hold: int) -> void:
	core.gates.release(hold,"completion-review")
	var actions: RefCounted = shell_owner.action_input
	actions.connection_changed(71,true); actions.select_controller(71)
	controller_axis(JOY_AXIS_LEFT_Y,-1.0); controller_axis(JOY_AXIS_RIGHT_X,1.0); controller_axis(JOY_AXIS_TRIGGER_RIGHT,1.0)
	held_key(KEY_W,true); held_key(KEY_F11,true); held_key(KEY_ENTER,true)
	held_mouse(MOUSE_BUTTON_LEFT,true); held_mouse(MOUSE_BUTTON_RIGHT,true)
	var motion := InputEventMouseMotion.new(); motion.relative = Vector2(45,25)
	actions.observe(motion); actions.accept(motion)
	var incoming_hold := core.gates.acquire("completion-input-review","",["simulation"])
	check("completion stock pause picker opens",true,shell_owner.open_save_picker("load").ok)
	shell_owner.save_picker.choose(completion_source.selection.reference.identity)
	check("completion stock pause picker starts native request","pending",shell_owner.save_picker.load_selected().kind)
	await settle_load(shell)
	check("completion held-input native entry succeeds",true,core.snapshot().ready)
	check("completion idle NPC owner has no fabricated live perception",true,core.sensing._provider == null)
	check("completion held keys cannot move",Vector2.ZERO,actions.movement())
	check("completion held look stick cannot turn",Vector2.ZERO,actions.stick(true))
	check("completion stale attack and load edges consumed",[],shell_owner.deliver_input())
	check("completion stale view deltas consumed",[Vector2.ZERO,Vector2.ZERO],[shell_owner.view._tail,shell_owner.view._velocity])
	check("completion held attack has no admitted gesture",false,actions.held("attack"))
	check("completion held-input preserves exact pose",completion_source.movement.player.position,NativeContext.vector(shell_owner.placement.ground_context(core.snapshot().session).position))
	check("completion held-input preserves exact TIME",completion_source.clock,core.calendar.query().timestamp)
	held_key(KEY_W,false); held_key(KEY_F11,false); held_key(KEY_ENTER,false)
	held_mouse(MOUSE_BUTTON_LEFT,false); held_mouse(MOUSE_BUTTON_RIGHT,false)
	check("completion held controller still quarantined",Vector2.ZERO,actions.movement())
	controller_axis(JOY_AXIS_LEFT_Y,0.0); controller_axis(JOY_AXIS_RIGHT_X,0.0); controller_axis(JOY_AXIS_TRIGGER_RIGHT,0.0)
	held_key(KEY_W,true)
	check("completion fresh movement admitted",Vector2(0,-1),actions.movement())
	core.gates.release(incoming_hold,"completion-input-review")
	core.gates.release(clock_hold,"player-course"); clock_hold = 0
	var before: Vector3 = shell_owner.placement.ground_context(core.snapshot().session).position
	var clock_before: int = core.calendar.query().timestamp
	var calendar_result: bool = shell_owner.advance_calendar(1.0/60.0)
	var moved: Dictionary = shell_owner.ground.physics_step(1.0/60.0) if calendar_result else {"ok":false,"reason":"Calendar did not settle"}
	check("completion actual movement continuation",true,moved.get("ok",false) and moved.has("gait") and shell_owner.placement.ground_context(core.snapshot().session).position.distance_to(before) > 0.001)
	if not moved.get("ok",false): observations.motion_failure = moved
	check("completion movement TIME accounted once",200,core.calendar.query().timestamp-clock_before)
	held_key(KEY_W,false)
	var settled: Dictionary = shell_owner.ground.retry_activity()
	check("completion real CHAR movement settlement",true,settled.ok)
	var stopped := core.gates.acquire("completion-stopped","",["simulation"])
	check("completion actual inventory after movement",true,shell_owner.open_inventory().ok)
	shell_owner.inventory_view.close()
	var roster: Array = core.corpses.presentation_roster(core.snapshot().session)
	check("completion restored corpse interaction available",true,not roster.is_empty())
	if not roster.is_empty():
		var remains: Dictionary = roster[0]
		var old_facing: Vector2 = shell_owner.view.facing
		var target_position := NativeContext.unpack(remains.placement.position)+Vector3.UP*float(remains.policy.height)*0.5
		var direction: Vector3 = target_position-shell_owner.view.camera.global_position
		shell_owner.view.place_facing(core.snapshot().session,{"version":1,"yaw":rad_to_deg(atan2(direction.x,-direction.z)),"pitch":rad_to_deg(atan2(-direction.y,Vector2(direction.x,direction.z).length()))})
		var target: Dictionary = core.interactions.target()
		check("completion actual restored corpse target",remains.corpse,target.get("target",{}).get("id",""))
		var activated: Dictionary = core.interactions.activate()
		check("completion actual restored interaction handled","handled",activated.kind)
		if activated.kind != "handled": observations.restored_interaction = [target,activated]
		shell_owner.inventory_view.close()
		check("completion restored interaction lease closes",true,core.interactions._lease.is_empty())
		shell_owner.view.place_facing(core.snapshot().session,{"version":1,"yaw":old_facing.x,"pitch":old_facing.y})
	var context: Dictionary = shell_owner.inventory_view.context.duplicate(true)
	var arrangement: Dictionary = core.items.equipment._actors[core.player_actor]
	var equipped_id: Dictionary = arrangement.items.values()[0].id.duplicate(true)
	var original_count: int = core.items._possessions.size()
	for action in ["unequip","equip"]:
		var item: Dictionary = core.items.inspect(core.snapshot().session,equipped_id).record
		var command: Dictionary = context.merged({"request":"native-continuation-"+action,"action":action,"id":equipped_id,"item_revision":item.revision,"equipment_revision":core.items.equipment._actors[core.player_actor].revision,"slot":"","displace":false})
		var changed: Dictionary = core.items.equipment.execute(core.provider,command)
		check("completion actual subsequent equipment "+action,true,changed.get("ok",false) and changed.get("committed",false))
		if not changed.get("ok",false): observations["equipment_"+action] = changed
	check("completion equipment continuation grants no new items",original_count,core.items._possessions.size())
	var preparation: Dictionary = core.player_combat.projection().preparation_ns.duplicate(true)
	var checkpoint: Dictionary = shell_owner.placement.persistence.capture_records(core.provider,core.snapshot().session)
	check("completion native motion clock captures real continuation",true,checkpoint.ok and checkpoint.get("payload",{}).get("ground",{}).has("clock"))
	if checkpoint.ok:
		check("completion captures operation high water",1,checkpoint.payload.ground.clock.serial)
		check("completion retained clock cross-owner validation",true,shell_owner.placement.persistence.save_validate_links({"base/movement":checkpoint.payload,"base/world":completion_source.world,"base/character":core.actors.persistence.capture_records(core.provider,core.snapshot().session).get("payload",{}),"base/npc":completion_source.npc}).ok)
	check("completion subsequent native SAVE character","1",core.saves.current_character())
	var saved: Dictionary = await core.saves.quicksave()
	check("completion subsequent generation commits real owners",true,saved.get("committed",false))
	if saved.get("committed",false):
		var selected: Dictionary = core.saves.publication_catalog().selected(saved.identity)
		var selection := {"schema":"native-load-selection-v1","root":selected.root,"revision":selected.revision,"reference":selected.reference,"origin":"manual"}
		var pose: Dictionary = checkpoint.get("payload",{}).duplicate(true)
		var clock: int = core.calendar.query().timestamp
		check("completion stock quickload starts native request","pending",shell_owner.quickload().kind)
		await settle_load(shell)
		check("completion stock quickload preserves origin","quick",core.last_intent.selection.origin)
		check("completion subsequent real generation reloads",true,core.snapshot().ready)
		check("completion subsequent TIME exact",clock,core.calendar.query().timestamp)
		check("completion subsequent motion clock exact",pose.ground.clock,core.provider.motion.native_capture(core.snapshot().session).get("state",{}))
		check("completion subsequent moved pose exact",pose.player.position,NativeContext.vector(shell_owner.placement.ground_context(core.snapshot().session).position))
		check("completion subsequent serial does not reset",1,core.provider.motion.serial)
		check("completion subsequent COMBAT preparation is retained",preparation,core.player_combat.projection().preparation_ns)
	core.gates.release(stopped,"completion-stopped")
	await restored_owner_hold(shell)

func restored_owner_hold(shell: Control) -> void:
	# Explicit controlled source: alter only static saved fatigue in a detached
	# copy, then commit a distinct generation through the actual catalog. This
	# tests real CHAR hydration/hold restoration, not live exhaustion gameplay.
	var guard := core.gates.acquire("completion-owner-review","",["simulation"])
	var catalog: RefCounted = core.saves.publication_catalog()
	var source_path: String = catalog.root.path_join(completion_source.selection.reference.file)
	var zip = preload("res://scripts/save/stored_zip.gd")
	var entries: Dictionary = zip.decode(FileAccess.get_file_as_bytes(source_path)).entries
	var plain = preload("res://scripts/save/bounded_json.gd")
	var manifest: Dictionary = plain.new().decode(entries["manifest.json"]).value
	var declaration := {"ticket":{},"selection":completion_source.selection.duplicate(true),"payloads":{}}
	for id in manifest.records: declaration.payloads[id] = plain.new().decode(entries[manifest.records[id].path]).value
	declaration.selection.reference.identity.character = "2"
	check("completion preflight declaration keeps live character target",true,core.provider.save_completion_validate(declaration).get("ok",false) and core.saves.current_character() == "1")
	declaration.payloads["base/time"].rate_units += 1
	check("completion fractional activity bridge rejects explicitly",false,core.provider.save_completion_validate(declaration).get("ok",false))
	declaration.payloads["base/time"].rate_units -= 1
	declaration.payloads["base/rules"].owners.physical.configuration.player_model = "payload-model"
	var effect_rejection: Dictionary = core.provider.save_completion_validate(declaration)
	check("completion required physical effect owner rejects explicitly",true,not effect_rejection.get("ok",false) and effect_rejection.get("reason","") == "Required physical effect phases need their qualified native MAGIC owner.")
	var target: Dictionary = catalog.allocate("1","Controlled static-fatigue hold").target
	manifest.identity = target.identity.duplicate(true)
	manifest.metadata.slot_name = "Controlled static-fatigue hold"
	var character: Dictionary = plain.new().decode(entries[manifest.records["base/character"].path]).value
	character.records[character.player].record.current.fatigue = 0
	entries[manifest.records["base/character"].path] = NativeBundle.json_bytes(character)
	manifest.records["base/character"].bytes = str(entries[manifest.records["base/character"].path].size())
	manifest.records["base/character"].sha256 = NativeBundle.digest(entries[manifest.records["base/character"].path])
	entries["manifest.json"] = NativeBundle.json_bytes(manifest)
	var bytes: PackedByteArray = zip.encode(entries).bytes
	var prepared: Dictionary = catalog.prepare(target,{"ok":true,"manifest":manifest,"bytes":bytes},{})
	check("completion controlled static-fatigue source prepares",true,prepared.ok)
	if not prepared.ok: core.gates.release(guard,"completion-owner-review"); return
	var file := FileAccess.open(prepared.path,FileAccess.WRITE); file.store_buffer(bytes); file.close()
	var committed: Dictionary = catalog.commit(target); catalog.settle()
	check("completion controlled static-fatigue source commits",true,committed.get("committed",false))
	if not committed.get("committed",false): core.gates.release(guard,"completion-owner-review"); return
	var selected: Dictionary = catalog.selected(target.identity)
	var selection := {"schema":"native-load-selection-v1","root":selected.root,"revision":selected.revision,"reference":selected.reference,"origin":"manual"}
	core.request({"id":"completion-real-char-hold","mode":"load","origin":core.snapshot().session,"selection":selection})
	await settle_load(shell)
	check("completion static-fatigue native source completes",true,core.snapshot().ready)
	var scope_now: String = core.snapshot().session
	check("completion real restored CHAR suspension exists",true,core.actors._vital_holds.has(core.player_actor))
	core.gates.release(guard,"completion-owner-review")
	check("completion releases only load gates with CHAR hold",[false,false],[core.gates.simulation(),core.gates.gameplay_input()])
	check("completion owner hold retains exact actor fact",0,core.actors.vital_projection(scope_now,core.player_actor).current.fatigue)
	observations.restored_hold = "Real CHAR static-zero-fatigue hydration/hold; controlled detached source mutation. No active modal or live exhaustion integration claimed."
	var ending := core.gates.acquire("completion-final-review","",["simulation"])
	var original: Dictionary = catalog.selected(completion_source.selection.reference.identity)
	var original_selection := {"schema":"native-load-selection-v1","root":original.root,"revision":original.revision,"reference":original.reference,"origin":"manual"}
	core.request({"id":"completion-final-healthy","mode":"load","origin":scope_now,"selection":original_selection})
	await settle_load(shell)
	check("completion old owner hold retires with its scope",true,core.snapshot().ready and core.actors._vital_holds.is_empty())
	core.gates.release(ending,"completion-final-review")
	await realistic_volume_completion(shell)

func realistic_volume_completion(shell: Control) -> void:
	# Reuse this verified locked adapter composition; only create the explicit
	# realistic source population, then perform one focused real continuation.
	var guard := core.gates.acquire("completion-volume","",["simulation"])
	var context: Dictionary = shell_owner.inventory_view.context.duplicate(true)
	var ready := true
	for i in range(501-core.items._possessions.size()):
		var request := {"session":core.snapshot().session,"context":context.context,"request":"completion-volume-create-"+str(i),"profile":"dfu-item-113","body":"male-human","category":"weapon","material":"steel","style":"default","quantity":1}
		var made: Dictionary = core.items.construct(core.provider,request)
		if not made.ok: ready = false; break
		var inserted: Dictionary = core.items.collections.execute(core.provider,{"session":core.snapshot().session,"context":context.context,"request":"completion-volume-insert-"+str(i),"action":"insert","id":made.record.id,"quantity":1,"destination":context.inventory,"mode":"no_stack"})
		if not inserted.ok: ready = false; break
	check("completion realistic source has 501 possessions",true,ready and core.items._possessions.size() == 501)
	var expected: Dictionary = core.items._possessions.duplicate(true)
	var target: Dictionary = core.saves.new_target("501-possession native continuation")
	var saved: Dictionary = await core.saves.publish({"session":core.snapshot().session,"operation":"completion-volume-save","mode":"manual","target":target.get("target",{})})
	check("completion realistic source commits real owners",true,saved.get("committed",false))
	if saved.get("committed",false):
		var selected: Dictionary = core.saves.publication_catalog().selected(saved.identity)
		var selection := {"schema":"native-load-selection-v1","root":selected.root,"revision":selected.revision,"reference":selected.reference,"origin":"manual"}
		var started := Time.get_ticks_usec()
		core.request({"id":"completion-realistic-volume","mode":"load","origin":core.snapshot().session,"selection":selection})
		await settle_load(shell)
		observations.realistic_completion = {"possessions":501,"elapsed_usec":Time.get_ticks_usec()-started,"adapter_composition_reused":true,"content":core.items.definitions.content_ticket()}
		check("completion realistic volume reaches usable entry",true,core.snapshot().ready)
		check("completion realistic volume retains exact custody",expected,core.items._possessions)
		check("completion realistic volume does not duplicate identities",501,core.items._possessions.size())
		check("completion realistic volume preserves requester hold",true,core.gates._holds.has(guard))
	core.gates.release(guard,"completion-volume")

func review_player(shell: Control, fixture: Dictionary) -> Dictionary:
	await super.review_player(shell,fixture)
	if completion_source.is_empty(): return terminal(fixture)
	completion_provider = preload("res://scripts/session/native_local_provider.gd").new(shell_owner)
	core.provider = completion_provider
	check("completion stock title menu recovery",true,core.recover_menu())
	core.terminal.connect(func(result): completion_results.append(result.duplicate(true)))
	var hold := core.gates.acquire("completion-review","",["simulation","input"])
	var started := Time.get_ticks_usec()
	check("completion stock title picker opens",true,shell_owner.open_save_picker("load").ok)
	shell_owner.save_picker.choose(completion_source.selection.reference.identity)
	check("completion stock title picker starts native request","pending",shell_owner.save_picker.load_selected().kind)
	for i in 300:
		if core.snapshot().phase == "confirmation": core.confirm(core.ticket(),true)
		if not core.busy(): break
		await shell.get_tree().physics_frame
	observations.completion_usec = Time.get_ticks_usec()-started
	observations.completion_result = completion_results.duplicate(true)
	check("completion production provider reaches usable entry",[true,false,1],[core.snapshot().ready,core.busy(),restored_count])
	check("completion retires only load-owned title picker",false,shell_owner.save_picker.active())
	if not core.snapshot().ready:
		print("COMPLETION FAILURE ",JSON.stringify([core.snapshot(),completion_results,native_trace]))
		return terminal(fixture)
	scope = core.snapshot().session
	check("completion preserves independent requester hold",true,core.gates._holds.has(hold))
	check("completion saved TIME unchanged at handoff",completion_source.clock,core.calendar.query().timestamp)
	check("completion saved WORLD visit unchanged",completion_source.world,core.world.projection(scope).state)
	check("completion saved pose unchanged",completion_source.movement.player.position,NativeContext.vector(shell_owner.placement.ground_context(scope).position))
	check("completion saved velocity unchanged",completion_source.movement.player.physical.velocity,NativeContext.vector(shell_owner.placement.ground_context(scope).velocity))
	check("completion saved facing unchanged",completion_source.movement.player.facing,preload("res://scripts/save/bounded_json.gd").normalize({"version":1,"yaw":shell_owner.view.facing.x,"pitch":shell_owner.view.facing.y}))
	for actor in completion_source.character.records:
		check("completion preserves CHAR history "+actor,completion_source.character.records[actor].record,preload("res://scripts/save/bounded_json.gd").normalize(NativeContext.rebind(core.actors._actors[actor].record,scope,NativeContext.SCOPE,core.actors.definitions.content_ticket(),0)))
		var protection: Dictionary = core.actors.protection.projection(scope,actor)
		check("completion actual protection ready "+actor,true,protection.ok)
	check("completion stock inventory opens",true,shell_owner.open_inventory().ok)
	shell_owner.inventory_view.close()
	shell_owner.schedule_render()
	for i in 3: await shell.get_tree().process_frame
	check("completion HUD bound before reveal",scope,shell_owner.vitals_view.scope)
	check("completion loading backdrop removed",false,shell.get_node("StartupBackdrop").is_visible_in_tree())
	check("completion native reveal hides startup controls",false,shell.panel.get_parent().get_parent().is_visible_in_tree())
	check("completion committed loaded notice visible",true,shell_owner.gameplay_hud.is_visible_in_tree() and shell_owner.gameplay_hud.notices.current.get("text") == "Saved session restored.")
	shell_owner.pause()
	for i in 2: await shell.get_tree().process_frame
	check("completion pause restores stock control focus",true,shell.panel.get_parent().get_parent().is_visible_in_tree() and shell.get_viewport().gui_get_focus_owner() != null)
	shell_owner.windows.close(shell_owner.windows.top().id)
	for i in 2: await shell.get_tree().process_frame
	check("completion pause resume restores native view",false,shell.panel.get_parent().get_parent().is_visible_in_tree())
	if DisplayServer.get_name() != "headless": await capture(shell,"native-completion-ready")
	await preload("res://tests/native_restore_mod_cases.gd").new().run(self,shell,hold)
	await boundary_checks(shell,fixture,hold)
	await completion_input_checks(shell,hold)
	return terminal(fixture)

func terminal(fixture: Dictionary) -> Dictionary:
	var result: Dictionary = super.terminal(fixture)
	result.fixture = "native-completion-v1"
	return result
