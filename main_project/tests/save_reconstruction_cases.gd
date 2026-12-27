extends "res://tests/save_preflight_cases.gd"
## Phase-contract qualification only. TIME/ITEM/transport/CORE are real;
## CHAR/MOVE/WORLD/RULE/MOD reconstruction remains explicitly controlled.
var phase_trace: Array = []
var states: Array = []

func terminal(fixture: Dictionary) -> Dictionary:
	var result: Dictionary = super.terminal(fixture)
	result.downstream = "Phase orchestration only; real CORE/SAVE/ITEM/TIME/DATA, controlled CHAR/MOVE/WORLD/RULE/MOD/geometry/placement. Full Increment 2 and native room reconstruction remain incomplete."
	return result

class PhaseOwner:
	extends RestoreOwner
	var id := ""
	var core: SessionLifecycle
	var trace: Array
	var fail_phase := ""
	var hold_phase := ""
	var waiting := {}
	var values := {}
	var bad_registration := false
	var malformed_phase := ""
	var reverse_registration := false
	var reentrant_completion := false
	var reentrant_accepted := false
	var phase_callback := Callable()
	var geometry := {"layout":"controlled-room","visit":"saved-visit","geometry_version":"1","context_version":"1"}
	func phases() -> Array:
		if id == "base/world": return ["early","geometry","hydrate","link"]
		if id == "base/rules": return ["early","hydrate","link"]
		if id == "base/movement": return ["hydrate","link","placement"]
		return ["hydrate","link"]
	func save_reconstruction_validate(packet: Dictionary) -> Dictionary:
		return {"ok":true,"request":packet,"phases":phases()}
	func save_reconstruct(packet: Dictionary) -> Dictionary:
		trace.append([id,packet.phase,core.calendar.query().get("timestamp"),core.snapshot().phase])
		if reentrant_completion: reentrant_accepted = core.reconstruction.complete(self,packet,outcome(packet))
		if phase_callback.is_valid():
			var callback_once := phase_callback
			phase_callback = Callable()
			callback_once.call()
		if packet.phase == hold_phase:
			waiting = packet.duplicate(true)
			return {"pending":true,"request":packet}
		return outcome(packet)
	func outcome(packet: Dictionary) -> Dictionary:
		if packet.phase == malformed_phase: return {"ok":false,"request":packet,"reason":core}
		if packet.phase == fail_phase: return {"ok":false,"request":packet,"kind":packet.phase+"_failed","reason":"Injected phase failure"}
		values[packet.phase] = packet.payload.duplicate(true)
		var result := {"ok":true,"request":packet}
		match packet.phase:
			"hydrate":
				result.identities = [] if bad_registration else declarations.identities.duplicate(true)
				if reverse_registration: result.identities.reverse()
			"link": result.linked = true
			"geometry":
				result.geometry = geometry.duplicate(true)
				result.collision_ready = true
			"placement":
				result.geometry = geometry.duplicate(true)
				result.placement = {"committed":true,"session":packet.ticket.scope,"position":[1,2,3],"forward":[0,0,-1]}
		return result

class PhaseEntry:
	extends RestoreEntry
	var core: SessionLifecycle
	var fail_cleanup_after_replace := false
	var baseline_time := -1
	func save_restore_services(_ticket: Dictionary) -> Dictionary:
		return {"ok":true,"services":bindings()}
	func item_restore_links(_packet: Dictionary) -> Dictionary:
		return {"ok":true,"clock_ready":core.calendar.query().ok,"references_ready":true,"sources_ready":true}
	func initialize_baseline(ticket: Dictionary) -> Dictionary:
		baseline_time = core.calendar.query().timestamp
		return super.initialize_baseline(ticket)
	func cleanup(ticket: Dictionary, old_scope: String) -> Dictionary:
		if fail_cleanup_after_replace and old_scope == core.ticket().scope and core._operation.has("native_original") and old_scope != core._operation.native_original.scope:
			return {"ok":false,"reason":"Injected replacement cleanup failure"}
		return super.cleanup(ticket,old_scope)

func settle_phases(shell: Control) -> void:
	for i in 40: await shell.get_tree().process_frame

func control_texts(node: Node) -> Array:
	var result := []
	if node is Label or node is Button: result.append(node.text)
	for child in node.get_children(): result.append_array(control_texts(child))
	return result

func button(shell: Control, text: String) -> Button:
	for child in shell.panel.get_children():
		if child is Button and child.text == text: return child
	return null

func phase_entry() -> PhaseEntry:
	var entry := PhaseEntry.new()
	entry.core = core
	entry.items = item_owner
	for id in requester.profile:
		var participant := PhaseOwner.new()
		participant.id = id
		participant.core = core
		participant.trace = phase_trace
		participant.declarations = {"ok":true,"identities":[{"scope":"saved-visit","kind":"record","id":id}],"references":[],"later":[]}
		var d: Dictionary = requester.profile[id]
		entry.profile[id] = {"owner":participant,"schema":d.schema,"required":true,"recovery":"","consequence":""}
	# References resolve by stable scope, regardless of the sorted hydration order.
	entry.profile["base/character"].owner.declarations.references = [{"participant":"base/world","scope":"saved-visit","kind":"record","id":"base/world"}]
	return entry

func start_course(entry: PhaseEntry) -> Dictionary:
	core.provider = entry
	serial += 1
	var result: Dictionary = core.request({"id":"reconstruction-"+str(serial),"mode":"load","origin":core.snapshot().session,"selection":live,"reconstruction_course":"phase-only-v1"})
	return result

func run(shell: Control, fixture: Dictionary) -> Dictionary:
	var mods: RefCounted = shell.controller.mods
	var package: Dictionary = manifest("save.reconstruction.review")
	package.capabilities = ["text-catalog-v1"]
	package.content = ["reconstruction.csv"]
	write(mods.root.path_join("Mods/reconstruction/mod.json"),JSON.stringify(package))
	write(mods.root.path_join("Mods/reconstruction/reconstruction.csv"),"schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value\ntext-catalog-v1,text-token-v1,save-slots,fr,load.reconstruction_gated,add,en,false,false,,false,Reconstruction vérifiée ; jeu suspendu.\ntext-catalog-v1,text-token-v1,save-slots,fr,load.end_review,add,en,false,false,,false,{unexpected:string:plain}\ntext-catalog-v1,text-token-v1,save-slots,fr,load.retry_cleanup,add,en,false,false,,false,Réessayer le nettoyage\n")
	mods.rescan()
	mods.edit("save.reconstruction.review","toggle")
	if not initialize(shell,fixture): return terminal(fixture)
	for i in 500: item_owner.construct(requester,explicit("reconstruction-volume-"+str(i)))
	var captured: Dictionary = core.saves.capture(request())
	check("reconstruction source capture",true,captured.ok)
	if not captured.ok: return terminal(fixture)
	candidate = captured.snapshot
	# The controlled entry has no gameplay interval providers. Pause while
	# the real publication worker runs, before the independent save hold.
	var pause: int = core.gates.acquire("reconstruction-publish",scope,["simulation"])
	var published: Dictionary = await core.saves.publish(next_request(),quick())
	core.gates.release(pause,"reconstruction-publish")
	check("reconstruction source committed",true,published.get("committed",false))
	if not published.get("committed",false):
		observations.publication_failure = published
		return terminal(fixture)
	live = select(published.identity)
	core.milestone.connect(func(name: String, _context: Dictionary):
		if name == "session_restored": loaded += 1)
	var saved_items: Dictionary = item_owner._possessions.duplicate(true)
	var saved_timestamp := int(candidate.records["base/time"].payload.timestamp)
	core.state_changed.connect(func(_old: Dictionary, current: Dictionary, reason: String): states.append({"state":current,"reason":reason}))
	core.gates.acquire("reconstruction-independent","",["simulation","input","save"])
	var entry := phase_entry()
	core.provider = entry
	restore_entry = entry
	var original := before()
	begin(live)
	await settle_phases(shell)
	core.confirm(core.ticket(),true)
	await settle_phases(shell)
	# The trusted phase provider has reconstruction, but no usable-entry contract.
	check("ordinary load still rejects reconstruction","completion_unavailable",core._receipts[core.last_intent.id].result.get("failure_kind"))
	check("ordinary load retains live facts",original,before())
	var unsupported := phase_entry()
	var absent := RestoreOwner.new()
	absent.declarations = unsupported.profile["base/world"].owner.declarations.duplicate(true)
	unsupported.profile["base/world"].owner = absent
	restore_entry = unsupported
	core.provider = unsupported
	original = before()
	start_course(unsupported)
	await settle(shell)
	core.confirm(core.ticket(),true)
	await settle(shell)
	check("missing real reconstruction interface rejects before teardown","missing_reconstruction_owner",core._receipts[core.last_intent.id].result.get("failure_kind"))
	check("unsupported reconstruction retains outgoing owners",original,before())
	var unresolved := phase_entry()
	unresolved.profile["base/world"].owner.declarations.later = ["Required saved owner work has no qualified native phase."]
	start_course(unresolved)
	await settle(shell)
	core.confirm(core.ticket(),true)
	check("unqualified required owner obligation rejects","unsupported_reconstruction",core._receipts[core.last_intent.id].result.get("failure_kind"))
	check("required owner obligation never tears down outgoing scope",0,unresolved.cleanups)
	core.provider = entry
	restore_entry = entry
	start_course(entry)
	await settle(shell)
	item_owner.persistence.cancel_preparation(core.ticket())
	core.confirm(core.ticket(),true)
	check("retired ITEM input rejects before teardown","stale_candidate",core._receipts[core.last_intent.id].result.get("failure_kind"))
	check("retired ITEM input did not clean outgoing scope",0,entry.cleanups)
	var started := Time.get_ticks_usec()
	start_course(entry)
	await settle(shell)
	var original_ticket: Dictionary = core.ticket()
	var token: int = core._operation.prepared.prepared_input
	check("phase course remains cancellable before replacement","confirmation",core.snapshot().phase)
	var digest: String = core.saves.restore.prepared(entry,original_ticket,token).sha256
	check("unsealed scope transfer rejects",false,core.saves.restore.transfer_reconstruction(entry,original_ticket,original_ticket).ok)
	var source_file: String = catalog.root.path_join(live.reference.file)
	var source_bytes := FileAccess.get_file_as_bytes(source_file)
	entry.profile["base/rules"].owner.phase_callback = func():
		var changed_file := FileAccess.open(source_file,FileAccess.WRITE)
		changed_file.store_buffer(PackedByteArray([1,2,3]))
		changed_file.close()
	core.confirm(original_ticket,true)
	await settle_phases(shell)
	var restored_file := FileAccess.open(source_file,FileAccess.WRITE)
	restored_file.store_buffer(source_bytes)
	restored_file.close()
	observations.reconstruction_usec = Time.get_ticks_usec()-started
	observations.controlled_geometry = true
	check("phase course retains gated reconstruction","reconstruction",core.snapshot().phase)
	if core.snapshot().phase != "reconstruction":
		observations.failure = core._receipts[core.last_intent.id].result
		observations.trace = phase_trace.duplicate(true)
		print("RECONSTRUCTION FAILURE ",JSON.stringify(observations))
		return terminal(fixture)
	check("replacement scope differs",true,core.ticket().scope != original_ticket.scope)
	check("replacement retains exact selection",live,core.reconstruction.result(core.ticket()).get("selection"))
	check("phase result identifies exact entry provider",entry.get_instance_id(),core.reconstruction.result(core.ticket()).provider)
	check("phase result identifies exact layout and visit",entry.profile["base/world"].owner.geometry,core.reconstruction.result(core.ticket()).geometry)
	check("replacement retains byte digest",digest,core.saves.restore._candidate.selection.reference.sha256)
	check("replacement consumes retained bytes after file swap",digest,Bundle.digest(core.saves.restore._candidate.bytes))
	check("ITEM hydration preserves actual records",saved_items,item_owner._possessions)
	check("TIME restored exact timestamp",saved_timestamp,core.calendar.query().timestamp)
	check("TIME precedes baseline builders",saved_timestamp,entry.baseline_time)
	check("early context precedes geometry",["base/rules","early"],phase_trace[0].slice(0,2))
	check("world early before baseline","baseline",phase_trace[1][3])
	check("hydration uses retained payload",candidate.records["base/character"].payload,entry.profile["base/character"].owner.values.hydrate)
	check("real ITEM publication attests replacement",true,item_owner.persistence.restore_ready(core.ticket()))
	check("phase course simulation gated",false,core.gates.simulation())
	check("phase course gameplay input gated",false,core.gates.gameplay_input())
	check("phase course no Session Restored",0,loaded)
	var started_attestation := Time.get_ticks_usec()
	for i in 100: core.saves.restore.attest_reconstruction(entry,core.ticket())
	observations.reconstruction_attestation_100_usec = Time.get_ticks_usec()-started_attestation
	var presentation: RefCounted = shell.controller.providers.presentation
	presentation.locale = "fr"
	shell.session_shell.schedule_render()
	await settle(shell)
	check("stock phase review uses actual mod locale",true,control_texts(shell.panel).has("Reconstruction vérifiée ; jeu suspendu."))
	check("malformed translated cleanup has safe base fallback",true,button(shell,"Clean up reconstruction review") != null)
	check("stock review has keyboard focus",true,shell.get_viewport().gui_get_focus_owner() != null)
	if DisplayServer.get_name() != "headless": await capture(shell,"reconstruction-gated-fr")
	presentation.locale = "en"
	core.saves.restore.retire(original_ticket)
	check("old ticket cannot retire transferred input",true,core.saves.restore.attest_reconstruction(entry,core.ticket()).ok)
	check("old ticket cannot read transferred input",false,core.saves.restore.prepared(entry,original_ticket,token).ok)
	check("second transfer rejects",false,core.saves.restore.transfer_reconstruction(entry,original_ticket,core.ticket()).ok)
	check("forged phase completion rejects",false,core.reconstruction.complete(entry,{},{}))
	var new_ticket := core.ticket()
	check("review cleanup starts",true,core.end_reconstruction_review(new_ticket))
	check("review safely cleans incomplete scope","recovery",core.snapshot().application)
	core.startup_route_changed("main_menu")
	check("delayed startup projection preserves recovery","recovery",core.snapshot().application)
	check("review releases candidate and original lease",true,core.saves.restore._candidate.is_empty() and core.saves.restore._lease.is_empty())
	check("review retires ITEM preparation",true,item_owner.persistence._candidate.is_empty())
	check("review never restores session",0,loaded)
	check("unrelated application hold survives replacement",true,core.gates._holds.values().any(func(hold: Dictionary): return hold.owner == "reconstruction-independent"))
	for pair in [["base/world","geometry"],["base/character","hydrate"],["base/character","link"],["base/movement","placement"]]:
		states.clear()
		var failing := phase_entry()
		failing.profile[pair[0]].owner.fail_phase = pair[1]
		start_course(failing)
		await settle_phases(shell)
		check(pair[1]+" failure safely cleaned","recovery",core.snapshot().application)
		if core.snapshot().application != "recovery": observations[pair[1]+"_states"] = states.duplicate(true)
		check(pair[1]+" failure no busy continuation",false,core.busy())
		check(pair[1]+" failure retained kind",pair[1]+"_failed",core._receipts[core.last_intent.id].result.get("failure_kind"))
		check(pair[1]+" failure no gameplay",false,core.gates.gameplay_input())
		check(pair[1]+" failure no retained lease",true,core.saves.restore._lease.is_empty())
	var duplicate := phase_entry()
	duplicate.profile["base/character"].owner.bad_registration = true
	start_course(duplicate)
	await settle_phases(shell)
	check("missing required registration fails","registration_failed",core._receipts[core.last_intent.id].result.get("failure_kind"))
	var async_entry := phase_entry()
	var movement: PhaseOwner = async_entry.profile["base/movement"].owner
	movement.hold_phase = "placement"
	start_course(async_entry)
	await settle_phases(shell)
	check("explicit pending callback awaited","initializing",core.snapshot().phase)
	check("native readiness cannot bypass completion increment",false,core.complete_readiness(core.ticket(),{"ok":true,"services":async_entry.bindings()}))
	var packet: Dictionary = movement.waiting.duplicate(true)
	var wrong := packet.duplicate(true)
	wrong.ticket.scope = "wrong-scope"
	check("wrong scope callback rejects",false,core.reconstruction.complete(movement,wrong,movement.outcome(wrong)))
	check("wrong owner callback rejects",false,core.reconstruction.complete(async_entry,packet,movement.outcome(packet)))
	check("real pending callback accepted",true,core.reconstruction.complete(movement,packet,movement.outcome(packet)))
	check("duplicate callback rejects",false,core.reconstruction.complete(movement,packet,movement.outcome(packet)))
	await settle_phases(shell)
	check("pending phase ends gated","reconstruction",core.snapshot().phase)
	async_entry.fail_cleanup_after_replace = true
	core.end_reconstruction_review(core.ticket())
	check("unsafe cleanup blocks new entry",true,core.cleanup_blocked())
	check("unsafe cleanup independent recovery","recovery",core.snapshot().application)
	check("unsafe cleanup has truthful failure classification","cleanup_failed",core._receipts[core.last_intent.id].result.get("failure_kind"))
	presentation.locale = "fr"
	shell.session_shell.schedule_render()
	await settle(shell)
	check("unsafe cleanup exposes localized retry",true,button(shell,"Réessayer le nettoyage") != null)
	check("unsafe cleanup hides new-entry retry",false,control_texts(shell.panel).has("Return to Main Menu"))
	if DisplayServer.get_name() != "headless": await capture(shell,"reconstruction-cleanup-fr")
	check("unsafe cleanup rejects retry request","busy",start_course(phase_entry()).kind)
	async_entry.fail_cleanup_after_replace = false
	check("cleanup retains actual scope provider",true,async_entry == core._cleanup.provider)
	var cleanup_button := button(shell,"Réessayer le nettoyage")
	if cleanup_button != null:
		cleanup_button.grab_focus()
		var confirm := InputEventJoypadButton.new()
		confirm.device = 7
		confirm.button_index = JOY_BUTTON_A
		confirm.pressed = true
		shell.session_shell.route_controls(confirm)
		confirm.pressed = false
		shell.session_shell.route_controls(confirm)
	else: core.retry_cleanup()
	check("simulated controller cleanup retry completes",false,core.cleanup_blocked())
	check("cleanup retry clears unsafe gate",false,core.cleanup_blocked())
	presentation.locale = "en"
	var interrupted := phase_entry()
	var held: PhaseOwner = interrupted.profile["base/world"].owner
	held.hold_phase = "geometry"
	start_course(interrupted)
	await settle_phases(shell)
	var obsolete: Dictionary = held.waiting.duplicate(true)
	check("pending destructive course cleanup accepted",true,core.end_reconstruction_review(core.ticket()))
	check("late interrupted callback rejects",false,core.reconstruction.complete(held,obsolete,held.outcome(obsolete)))
	check("interrupted review stays unplayable",false,core.gates.gameplay_input())
	var malformed := phase_entry()
	malformed.profile["base/world"].owner.malformed_phase = "geometry"
	start_course(malformed)
	await settle_phases(shell)
	check("malformed owner result fails safely","invalid_phase_result",core._receipts[core.last_intent.id].result.get("failure_kind"))
	check("malformed owner result releases lease",true,core.saves.restore._lease.is_empty())
	var early := phase_entry()
	var early_owner: PhaseOwner = early.profile["base/rules"].owner
	early_owner.hold_phase = "early"
	start_course(early)
	await settle_phases(shell)
	check("baseline cannot precede saved early context",false,core.complete_baseline(core.ticket(),{"ok":true,"services":early.bindings()}))
	check("early course stays gated","baseline",core.snapshot().phase)
	var early_packet := early_owner.waiting.duplicate(true)
	var replacement := phase_entry()
	core.provider = replacement
	check("provider swap cannot complete active phase",false,core.reconstruction.complete(early_owner,early_packet,early_owner.outcome(early_packet)))
	check("provider swap uses original cleanup owner",2,early.cleanups)
	check("provider swap never cleans unrelated provider",0,replacement.cleanups)
	check("provider swap reaches independent recovery","recovery",core.snapshot().application)
	var reordered := phase_entry()
	var reordered_owner: PhaseOwner = reordered.profile["base/world"].owner
	reordered_owner.declarations.identities.append({"scope":"saved-visit","kind":"record","id":"second-world-record"})
	reordered_owner.reverse_registration = true
	reordered_owner.reentrant_completion = true
	start_course(reordered)
	await settle_phases(shell)
	check("registration order preserves required stable links","reconstruction",core.snapshot().phase)
	check("reentrant phase callbacks reject",false,reordered_owner.reentrant_accepted)
	check("reentrant callbacks do not duplicate phase outcomes",14,core.reconstruction.result(core.ticket()).outcomes.size())
	core.end_reconstruction_review(core.ticket())
	check("no failure publishes Session Restored",0,loaded)
	return terminal(fixture)
