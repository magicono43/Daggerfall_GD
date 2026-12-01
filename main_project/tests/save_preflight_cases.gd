extends "res://tests/save_publication_cases.gd"
## Controlled CHAR/MOVE/WORLD/RULE/MOD validators; real SAVE/CORE/ITEM/TIME/DATA.
var restore_entry: RefCounted
var live := {}
var loaded := 0

func terminal(fixture: Dictionary) -> Dictionary:
	var result: Dictionary = super.terminal(fixture)
	result.downstream = "Exact-generation preflight only; controlled CHAR/MOVE/WORLD/RULE/MOD validators. No native reconstruction, physical MOVE pose, Session Restored or M2 readiness."
	return result

class RestoreOwner:
	extends RefCounted
	var declarations := {"ok":true,"identities":[],"references":[],"later":[]}
	var callback := Callable()
	func save_validate(p: Dictionary) -> Dictionary:
		if callback.is_valid():
			var invoke := callback
			callback = Callable()
			invoke.call()
		return {"ok":p.size() == 1 and p.get("value") is int,"kind":"invalid_payload"}
	func save_restore_dependencies(_p: Dictionary) -> Dictionary: return declarations.duplicate(true)

class RestoreEntry:
	extends Requester
	var profile := {}
	var callback := Callable()
	func save_restore_profile(_ticket: Dictionary) -> Dictionary:
		if callback.is_valid():
			var invoke := callback
			callback = Callable()
			invoke.call()
		return profile.duplicate(true)
	func save_target_context() -> Dictionary: return {"identity":{"character":"1"}}

class PolicySource:
	extends RefCounted
	var value := preload("res://scripts/data/save_policy.gd").defaults()
	func query(_domain: String, _path: String, _id: String) -> Dictionary: return {"ok":true,"record":{"value":value.duplicate(true)}}

func before() -> Dictionary:
	var rng: Dictionary = core.randomness.snapshot()
	rng.erase("candidate") # A separate staged seed is not outgoing RNG state.
	var holds := {}
	for token in core.gates._holds:
		var hold: Dictionary = core.gates._holds[token]
		if not hold.owner.begins_with("operation:"): holds[str(token)] = hold.duplicate(true)
	return {"session":core.snapshot().session,"status":core.snapshot().status,"ready":core.snapshot().ready,"items":item_owner.counters(),"possessions":item_owner._possessions.duplicate(true),"clock":core.calendar.query(),"rng":rng,"initializations":restore_entry.initializations,"cleanup_count":restore_entry.cleanups,"unrelated_holds":holds}

func select(identity: Dictionary, origin := "manual") -> Dictionary:
	var chosen: Dictionary = catalog.selected(identity)
	return {"schema":"native-load-selection-v1","root":chosen.root,"revision":chosen.revision,"reference":chosen.reference,"origin":origin}

func begin(selection: Dictionary) -> Dictionary:
	serial += 1
	return core.request({"id":"preflight-"+str(serial),"mode":"load","origin":core.snapshot().session,"selection":selection})

func settle(shell: Control) -> void:
	for i in 3: await shell.get_tree().process_frame

func reject(shell: Control, selection: Dictionary, expected: String, name: String) -> void:
	var original := before()
	var outcome := []
	var listener := func(value: Dictionary): outcome.append(value)
	core.terminal.connect(listener)
	begin(selection)
	await settle(shell)
	check(name+" terminal count",1,outcome.size())
	if not outcome.is_empty(): check(name+" reason",expected,outcome[0].get("failure_kind",""))
	check(name+" unchanged outgoing facts",original,before())
	check(name+" no prepared input",true,core.saves.restore._candidate.is_empty() and item_owner.persistence._candidate.is_empty())
	core.terminal.disconnect(listener)

func mutated(kind: String) -> Dictionary:
	var target: Dictionary = catalog.allocate("1","Adversarial "+kind).target
	var snap := candidate.duplicate(true)
	snap.identity = target.identity.duplicate(true)
	var encoded := encoder.encode(snap,validators)
	var archive: Dictionary = Zip.decode(encoded.bytes)
	var entries: Dictionary = archive.entries
	var m: Dictionary = Plain.new().decode(entries["manifest.json"]).value
	match kind:
		"version": m.base_format = "999"
		"content": m.compatibility = {}
		"missing": entries.erase("base/character.json")
		"payload":
			entries["base/character.json"] = Bundle.json_bytes({"value":"invalid"})
			m.records["base/character"].bytes = str(entries["base/character.json"].size())
			m.records["base/character"].sha256 = Bundle.digest(entries["base/character.json"])
		"integrity": m.records["base/character"].sha256 = "0".repeat(64)
		"participant": m.records["base/character"].schema = "future-v9"
		"item-duplicate":
			var payload: Dictionary = Plain.new().decode(entries["base/item.json"]).value
			payload.possessions.append(payload.possessions[0].duplicate(true))
			entries["base/item.json"] = Bundle.json_bytes(payload)
			m.records["base/item"].bytes = str(entries["base/item.json"].size())
			m.records["base/item"].sha256 = Bundle.digest(entries["base/item.json"])
	entries["manifest.json"] = Bundle.json_bytes(m)
	var bytes: PackedByteArray = Zip.encode(entries).bytes
	if kind == "truncated": bytes = bytes.slice(0,bytes.size()-10)
	var prepared: Dictionary = catalog.prepare(target,{"ok":true,"manifest":m,"bytes":bytes},{})
	if not prepared.ok: return prepared
	var file := FileAccess.open(prepared.path,FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()
	var result: Dictionary = catalog.commit(target)
	catalog.settle()
	return {"ok":true,"selection":select(target.identity)} if result.get("committed",false) else result

func run(shell: Control, fixture: Dictionary) -> Dictionary:
	var mods: RefCounted = shell.controller.mods
	var package: Dictionary = manifest("save.preflight.review")
	package.capabilities = ["text-catalog-v1"]
	package.content = ["preflight.csv"]
	write(mods.root.path_join("Mods/preflight-review/mod.json"),JSON.stringify(package))
	write(mods.root.path_join("Mods/preflight-review/preflight.csv"),"schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value\ntext-catalog-v1,text-token-v1,save-slots,fr,result.missing_reconstruction_owner,add,en,false,false,,false,Restauration indisponible : session conservée.\n")
	mods.rescan()
	mods.edit("save.preflight.review","toggle")
	if not initialize(shell,fixture): return terminal(fixture)
	var volume_ok := true
	for i in 500: volume_ok = item_owner.construct(requester,explicit("restore-volume-"+str(i))).ok and volume_ok
	check("preflight realistic ITEM volume",true,volume_ok)
	var captured: Dictionary = core.saves.capture(request())
	check("preflight source captured",true,captured.ok)
	if not captured.ok: return terminal(fixture)
	candidate = captured.snapshot
	validators = core.saves.contracts(requester.profile,core,candidate.records["base/time"].payload)
	var committed: Dictionary = await core.saves.publish(next_request(),quick())
	check("preflight exact source committed",true,committed.get("committed",false))
	if not committed.get("committed",false): return terminal(fixture)
	live = select(committed.identity)
	restore_entry = RestoreEntry.new()
	restore_entry.items = item_owner
	for id in requester.profile:
		var d: Dictionary = requester.profile[id]
		restore_entry.profile[id] = {"owner":RestoreOwner.new(),"schema":d.schema,"required":d.required,"recovery":"","consequence":""}
	core.provider = restore_entry
	core.milestone.connect(func(name: String, _context: Dictionary):
		if name == "session_restored": loaded += 1)
	var pause: int = core.gates.acquire("preflight-independent",scope,["simulation","input","save"])
	var original := before()
	var started := Time.get_ticks_usec()
	check("native request admitted","pending",begin(live).kind)
	await settle(shell)
	observations.preflight_usec = Time.get_ticks_usec()-started
	check("prepared stops at independent confirmation","confirmation",core.snapshot().phase)
	var ticket: Dictionary = core.ticket()
	var prepared: Dictionary = core.saves.restore.prepared(restore_entry,ticket,core._operation.prepared.get("prepared_input",0))
	check("prepared real coordinator input",true,prepared.ok)
	if not prepared.ok: observations.preflight_failure = core._receipts; return terminal(fixture)
	check("exact native selection retained",live,prepared.selection)
	check("same committed byte digest retained",live.reference.sha256,prepared.sha256)
	check("preparation cannot claim entry readiness",false,prepared.entry_ready)
	check("explicit later phase obligations",true,prepared.later.size() >= 6)
	check("real ITEM candidate request scoped",ticket,item_owner.persistence._candidate.ticket)
	var leased_root: String = core.saves.storage.adapter.root
	core.saves.storage.adapter.release()
	check("prepared input retains original storage lease",leased_root,core.saves.storage.adapter.root)
	prepared.payloads["base/character"].value = 999
	check("prepared projections deeply detached",7,core.saves.restore.prepared(restore_entry,ticket,core._operation.prepared.prepared_input).payloads["base/character"].value)
	started = Time.get_ticks_usec()
	var attested := true
	for i in 100: attested = core.saves.restore.attest(restore_entry,ticket,core._operation.prepared.prepared_input).ok and attested
	observations.attest_100_usec = Time.get_ticks_usec()-started
	observations.archive_bytes = int(live.reference.bytes)
	observations.possessions = prepared.payloads["base/item"].possessions.size()
	check("narrow repeated attestation at realistic volume",true,attested)
	check("another provider cannot retrieve prepared input","stale_candidate",core.saves.restore.prepared(requester,ticket,core._operation.prepared.prepared_input).kind)
	var path: String = catalog.root.path_join(live.reference.file)
	var bytes := FileAccess.get_file_as_bytes(path)
	var swapped := bytes.duplicate()
	swapped[swapped.size()-1] = swapped[swapped.size()-1] ^ 1
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_buffer(swapped)
	file.close()
	check("post-validation file swap cannot replace owned bytes",live.reference.sha256,core.saves.restore.prepared(restore_entry,ticket,core._operation.prepared.prepared_input).sha256)
	file = FileAccess.open(path,FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()
	check("same request cannot prepare twice","stale_context",core.saves.restore.prepare(restore_entry,ticket,live).kind)
	check("preflight unchanged outgoing facts",original,before())
	check("cancel before replacement",true,core.cancel(ticket))
	check("cancel retires SAVE and ITEM input",true,core.saves.restore._candidate.is_empty() and item_owner.persistence._candidate.is_empty())
	check("cancel releases only its native lease work",true,core.saves.restore._lease.is_empty() and core.saves.storage.adapter._save_work == null)
	check("stale completion rejected",false,core.complete_preflight(ticket,{"ok":true,"native_selection":live}))
	check("independent hold survives",true,core.gates.blocked("save"))
	check("no Session Restored",0,loaded)
	await adversarial_completions(shell)
	# Successful preparation still cannot destroy the outgoing scope on Continue.
	begin(live)
	await settle(shell)
	core.confirm(core.ticket(),true)
	check("entry guard keeps original scope",scope,core.snapshot().session)
	check("entry guard performs no cleanup",0,restore_entry.cleanups)
	check("entry guard retires prepared input",true,core.saves.restore._candidate.is_empty())
	check("entry guard failure classified","missing_reconstruction_owner",core._receipts[core.last_intent.id].result.failure_kind)
	for pair in [["version","unsupported_version"],["content","unavailable_content"],["missing","missing_required"],["payload","invalid_payload"],["integrity","corrupt_required"],["participant","unsupported_participant_version"],["truncated","malformed_archive"],["item-duplicate","duplicate_identity"]]:
		var invalid := mutated(pair[0])
		check(pair[0]+" adversarial catalog commitment",true,invalid.ok)
		if invalid.ok: await reject(shell,invalid.selection,pair[1],pair[0])
	live = select(committed.identity)
	var owner: RefCounted = restore_entry.profile["base/character"].owner
	owner.declarations.identities = [{"scope":"branch","kind":"actor","id":"1"},{"scope":"branch","kind":"actor","id":"1"}]
	await reject(shell,live,"duplicate_identity","duplicate stable IDs")
	owner.declarations.identities = []
	owner.declarations.references = [{"participant":"base/world","scope":"room","kind":"placement","id":"missing"}]
	await reject(shell,live,"unresolved_reference","required reference")
	owner.declarations.references = []
	var movement: Dictionary = restore_entry.profile["base/movement"]
	restore_entry.profile.erase("base/movement")
	await reject(shell,live,"missing_required_owner","missing MOVE validator")
	restore_entry.profile["base/movement"] = movement
	owner.callback = func(): core.cancel(core.ticket())
	begin(live)
	await settle(shell)
	check("cancellation in owner callback retires input",true,core.saves.restore._candidate.is_empty() and item_owner.persistence._candidate.is_empty())
	var stock := preload("res://scripts/session/session_provider.gd").new()
	core.provider = stock
	await reject(shell,live,"missing_required_owner","stock unsupported native owner")
	core.provider = restore_entry
	await presentation_cases(shell,fixture,committed.identity)
	core.gates.release(pause,"preflight-independent")
	check("all preflight scenarios emit zero restoration",0,loaded)
	await policy_and_recovery_cases(shell,fixture,committed.identity)
	return terminal(fixture)

func adversarial_completions(shell: Control) -> void:
	begin(live)
	var ticket: Dictionary = core.ticket()
	var result: Dictionary = core.saves.restore.prepare(restore_entry,ticket,live)
	check("direct active coordinator preparation",true,result.ok)
	check("duplicate active preparation rejected","repeated_request",core.saves.restore.prepare(restore_entry,ticket,live).kind)
	result.calendar_state.timestamp += 1
	core.complete_preflight(ticket,result)
	check("forged clock cannot replace prepared bytes",false,core.busy())
	check("forged clock retires prepared input",true,core.saves.restore._candidate.is_empty())
	await settle(shell)
	begin(live)
	ticket = core.ticket()
	result = core.saves.restore.prepare(restore_entry,ticket,live)
	restore_entry.callback = func(): core.cancel(ticket)
	check("cancel during receipt callback cannot complete",false,core.complete_preflight(ticket,result))
	check("receipt callback cancellation retires ITEM input",true,item_owner.persistence._candidate.is_empty())
	await settle(shell)
	begin(live)
	core.provider = requester
	await settle(shell)
	check("admitted provider swap rejects","stale_context",core._receipts[core.last_intent.id].result.get("failure_kind"))
	core.provider = restore_entry
	begin(live)
	var retired: Dictionary = core.ticket()
	core.cancel(retired)
	begin(live)
	await settle(shell)
	var newer: Dictionary = core.ticket()
	core.saves.restore.retire(retired)
	check("old retirement cannot clear newer prepared input",true,core.saves.restore.attest(restore_entry,newer,core._operation.prepared.prepared_input).ok)
	check("old completion cannot finish newer request",false,core.complete_preflight(retired,result))
	check("newer request identity survives old callback",newer,core.ticket())
	check("old retirement cannot release newer lease",newer,core.saves.restore._lease.ticket)
	core.cancel(newer)

func presentation_cases(shell: Control, fixture: Dictionary, identity: Dictionary) -> void:
	var selection := select(identity)
	check("actual pause Load picker opens",true,shell.session_shell.open_save_picker("load").ok)
	var picker: RefCounted = shell.session_shell.save_picker
	picker.choose(identity)
	check("actual picker submits native preflight","pending",picker.load_selected().kind)
	check("new preflight replaces prior rejection feedback",shell.session_shell.save_text("result.pending","Preparing the selected save…"),shell.session_shell.message)
	await settle(shell)
	check("successful confirmation clears stale rejection feedback","",shell.session_shell.message)
	check("stock confirmation keyboard focus",true,shell.get_viewport().gui_get_focus_owner() != null)
	if DisplayServer.get_name() != "headless": await capture(shell,"preflight-confirmation")
	var cancel: Button
	for child in shell.panel.get_children():
		if child is Button and child.text == shell.session_shell.save_text("load.keep","Keep Playing"): cancel = child
	check("actual confirmation safe Cancel first",true,cancel != null and cancel.has_focus())
	if cancel != null:
		var confirm := InputEventJoypadButton.new()
		confirm.device = 7
		confirm.button_index = JOY_BUTTON_A
		confirm.pressed = true
		shell.session_shell.route_controls(confirm)
		check("controller Confirm cancels focused load",false,core.busy())
		shell.session_shell.route_controls(confirm)
		check("held controller Confirm cannot restart load",false,core.busy())
		confirm.pressed = false
		shell.session_shell.route_controls(confirm)
	else: core.cancel(core.ticket())
	await settle(shell)
	check("stock localized failure fallback",true,preload("res://scripts/save/presentation.gd").outcome({"kind":"Failed","failure_kind":"reconstruction_unavailable"},null,"missing").contains("current session"))
	if picker.active(): picker.back()
	check("stock quick origin admitted","pending",shell.session_shell.quickload().kind)
	await settle(shell)
	check("quick origin retained","quick",core.operation_details().selection.origin)
	core.cancel(core.ticket())
	await settle(shell)
	var presentation: RefCounted = shell.controller.providers.presentation
	presentation.locale = "fr"
	begin(select(identity))
	await settle(shell)
	core.confirm(core.ticket(),true)
	await settle(shell)
	check("actual stock failure resolves mod locale","Restauration indisponible : session conservée.",shell.session_shell.message)
	if DisplayServer.get_name() != "headless": await capture(shell,"preflight-rejection-fr")
	presentation.locale = "en"
	var stale: Dictionary = select(identity)
	catalog.manage(identity,catalog.revision(),"rename","Changed after selection")
	catalog.settle()
	await reject(shell,stale,"stale_target","stale exact revision")
	var path: String = catalog.root.path_join(catalog.selected(identity).reference.file)
	var bytes := FileAccess.get_file_as_bytes(path)
	var swapped := bytes.duplicate()
	swapped[swapped.size()-1] = swapped[swapped.size()-1] ^ 1
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_buffer(swapped)
	file.close()
	await reject(shell,select(identity),"generation_mismatch","swapped exact bytes")
	file = FileAccess.open(path,FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()

func policy_and_recovery_cases(shell: Control, fixture: Dictionary, identity: Dictionary) -> void:
	# Session policy activates through its real owner interface once per new scope.
	var source := PolicySource.new()
	core.saves.definitions = source
	for manual_prompt in [false,true]:
		for quick_prompt in [false,true]:
			serial += 1
			core.request({"id":"policy-return-"+str(serial),"mode":"return","origin":core.snapshot().session})
			if core.snapshot().phase == "confirmation": core.confirm(core.ticket(),true)
			source.value.prompt_manual = manual_prompt
			source.value.prompt_quick = quick_prompt
			check("policy new scope "+str(manual_prompt)+"/"+str(quick_prompt),"Succeeded",core.request({"id":"policy-new-"+str(serial),"mode":"new","origin":""}).kind)
			scope = core.snapshot().session
			for origin in ["manual","quick"]:
				var prefix: String = "independent policy "+str(manual_prompt)+"/"+str(quick_prompt)+" "+origin
				var hold: int = core.gates.acquire("policy-independent",scope,["simulation"])
				var old := before()
				begin(select(identity,origin))
				await settle(shell)
				var prompt: bool = manual_prompt if origin == "manual" else quick_prompt
				check(prefix,"confirmation" if prompt else "idle",core.snapshot().phase)
				if prompt: core.cancel(core.ticket())
				else: check(prefix+" entry unavailable","missing_reconstruction_owner",core._receipts[core.last_intent.id].result.get("failure_kind"))
				check(prefix+" outgoing preserved",old,before())
				core.gates.release(hold,"policy-independent")
	# A supported optional record can be omitted only under the current owner policy.
	var id := "mod/capture.example"
	validators[id].required = false
	validators[id].recovery = "omit-controlled-note-v1"
	restore_entry.profile[id].required = false
	restore_entry.profile[id].recovery = "omit-controlled-note-v1"
	restore_entry.profile[id].consequence = "Controlled optional note will be omitted. No gameplay record is recovered."
	var target: Dictionary = catalog.allocate("1","Optional recovery").target
	var snap := candidate.duplicate(true)
	snap.identity = target.identity.duplicate(true)
	snap.records[id] = {"schema":"mod-v9","required":false,"recovery":"omit-controlled-note-v1","payload":null}
	var encoded := encoder.encode(snap,validators)
	check("optional recovery candidate encodes",true,encoded.ok)
	var staged: Dictionary = catalog.prepare(target,encoded,{})
	var file := FileAccess.open(staged.path,FileAccess.WRITE)
	file.store_buffer(encoded.bytes)
	file.close()
	check("optional recovery commits",true,catalog.commit(target).get("committed",false))
	catalog.settle()
	# Activate suppressed prompts in a new real scope to exercise disclosure.
	serial += 1
	core.request({"id":"optional-return","mode":"return","origin":scope})
	if core.snapshot().phase == "confirmation": core.confirm(core.ticket(),true)
	source.value.prompt_manual = false
	check("optional recovery fresh policy","Succeeded",core.request({"id":"optional-new","mode":"new","origin":""}).kind)
	scope = core.snapshot().session
	begin(select(target.identity))
	await settle(shell)
	check("owner authorized omission reaches disclosure","disclosure",core.snapshot().phase)
	check("specific optional consequence retained",restore_entry.profile[id].consequence,core.operation_details().consequences[0].text)
	if DisplayServer.get_name() != "headless": await capture(shell,"preflight-recovery")
	var old_ticket: Dictionary = core.ticket()
	core.cancel(old_ticket)
	check("disclosure cancellation retires input",true,core.saves.restore._candidate.is_empty() and item_owner.persistence._candidate.is_empty())
	check("retired disclosure cannot continue",false,core.continue_disclosure(old_ticket))
	begin(select(identity,"quick"))
	await settle(shell)
	await shell.get_tree().create_timer(4.2).timeout
	check("retired stock disclosure timer cannot advance newer prompt","confirmation",core.snapshot().phase)
	core.cancel(core.ticket())
	begin(select(target.identity))
	await settle(shell)
	await shell.get_tree().create_timer(4.2).timeout
	check("stock automatic disclosure stops before replacement",false,core.busy())
	check("stock automatic disclosure reports unavailable entry","missing_reconstruction_owner",core._receipts[core.last_intent.id].result.get("failure_kind"))
	var hold: int = core.gates.acquire("optional-independent",scope,["simulation"])
	restore_entry.profile[id].recovery = "different-policy"
	await reject(shell,select(target.identity),"missing_required","optional policy mismatch")
	restore_entry.profile[id].recovery = "omit-controlled-note-v1"
	core.gates.release(hold,"optional-independent")
	# Title picker takes the same preflight route and retains no living session.
	core.request({"id":"title-return","mode":"return","origin":scope})
	if core.snapshot().phase == "confirmation": core.confirm(core.ticket(),true)
	check("actual title Load opens",true,shell.session_shell.open_save_picker("load").ok)
	var picker: RefCounted = shell.session_shell.save_picker
	picker.choose(identity)
	check("title picker native request admitted","pending",picker.load_selected().kind)
	await settle(shell)
	check("title cannot initialize from preparation",false,core.busy())
	check("title remains without a session","",core.snapshot().session)
	# Stock entry now supplies the real local owner profile. This controlled
	# preflight-only archive lacks those records and must still fail before entry.
	check("title native guard classified","missing_reconstruction_owner",core._receipts[core.last_intent.id].result.get("failure_kind"))
	check("all policy/recovery scenarios emit zero restoration",0,loaded)
