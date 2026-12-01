extends RefCounted
## Maintained IMP-023 regressions through real locked publication and owners.
## Only factory faults and detached semantic-invalid source bytes are controlled.
const StockView = preload("res://scripts/ui/inventory_view.gd")
const Bundle = preload("res://scripts/save/generation_bundle.gd")
const Zip = preload("res://scripts/save/stored_zip.gd")
const Plain = preload("res://scripts/save/bounded_json.gd")

class OrdinaryView extends RefCounted:
	var inner: RefCounted
	func _init(shell: RefCounted) -> void: inner = StockView.new(shell)
	func bind(owner: Object, context: Dictionary) -> Dictionary: return inner.bind(owner,context)
	func open() -> Dictionary: return inner.open()
	func active() -> bool: return inner.active()
	func render() -> void: inner.render()
	func render_quantity() -> void: inner.render_quantity()
	func close() -> void: inner.close()
	func cancel_quantity() -> void: inner.cancel_quantity()
	func dispose() -> void: inner.dispose()

class WrongSignature extends OrdinaryView:
	func bind_native(_context: Dictionary) -> Dictionary: return {"ok":true}

class WrongResult extends OrdinaryView:
	func bind_native(_owner: Object, _context: Dictionary, _packet: Dictionary) -> Dictionary: return {"ok":"true"}

static func create_view(mode: String, shell: RefCounted) -> RefCounted:
	match mode:
		"reuse": return shell.inventory_view
		"ordinary": return OrdinaryView.new(shell)
		"signature": return WrongSignature.new(shell)
		"result": return WrongResult.new(shell)
	return StockView.new(shell)

func facts(core: RefCounted) -> Dictionary:
	return {"session":core.snapshot().session,"ready":core.snapshot().ready,"actors":core.actors._actors.duplicate(true),"items":core.items._possessions.duplicate(true),"counters":core.items.counters(),"clock":core.calendar.query().duplicate(true),"world":core.world.projection(core.snapshot().session),"holds":core.gates._holds.duplicate(true),"character":core.saves.current_character()}

func run(cases: RefCounted, shell: Control, hold: int) -> void:
	var core: RefCounted = cases.core
	var factory: RefCounted = cases.native_view_factory
	var original: Dictionary = cases.completion_source.rules.owners.physical.duplicate(true)
	cases.check("native mod valid policy owner accepts",true,core.physical.native_validate(original).ok)
	for field in ["copy","origin","missing","kind"]:
		var invalid := original.duplicate(true)
		match field:
			"copy": invalid.configuration.policy.enemy_armor_offset += 1
			"origin": invalid.configuration.origin.identity.package = "unrelated.package"
			"missing": invalid.definitions.erase(invalid.configuration.origin.identity.record)
			"kind": invalid.configuration.origin.identity = core.actors.definitions.query("combat.physical","profiles",invalid.configuration.player_model).record.identity
		cases.check("native mod invalid policy rejects "+field,false,core.physical.native_validate(invalid).ok)
	var reordered := original.duplicate(true)
	reordered.definitions = {}
	var keys: Array = original.definitions.keys(); keys.reverse()
	for key in keys: reordered.definitions[key] = original.definitions[key].duplicate(true)
	cases.check("native mod policy survives definition order",true,core.physical.native_validate(reordered).ok)
	var selected: String = shell.controller.providers.definitions.query("item.equipment","profiles","stock-view").record.value.provider
	var view_before: RefCounted = cases.shell_owner.inventory_view
	var connections: int = core.retiring.get_connections().size()
	for mode in ["ordinary","signature","factory","reuse"]:
		factory.native_mode = mode
		factory.fail_create = mode == "factory"
		if mode == "ordinary":
			var ordinary: Dictionary = shell.controller.providers.inventory_views.create(selected,cases.shell_owner)
			cases.check("native mod ordinary view still binds",true,ordinary.ok and ordinary.view.bind(core.provider,view_before.context).ok)
			ordinary.view.dispose()
		var before := facts(core)
		var restored: int = cases.restored_count
		var request_id: String = "native-mod-view-"+mode
		core.request({"id":request_id,"mode":"load","origin":before.session,"selection":cases.completion_source.selection})
		await cases.settle_load(shell)
		var result: Dictionary = core._receipts[request_id].result
		cases.check("native mod view preflight rejects "+mode,["Failed","completion_unavailable"],[result.kind,result.get("failure_kind")])
		cases.check("native mod view rejection preserves owners "+mode,before,facts(core))
		cases.check("native mod view rejection preserves UI "+mode,true,cases.shell_owner.inventory_view == view_before and core.retiring.get_connections().size() == connections)
		cases.check("native mod view rejection emits no success "+mode,restored,cases.restored_count)
		if mode == "ordinary" and DisplayServer.get_name() != "headless":
			cases.shell_owner.schedule_render()
			for i in 2: await shell.get_tree().process_frame
			await cases.capture(shell,"native-mod-preflight-rejection")
		factory.fail_create = false
	factory.native_mode = ""
	await invalid_generation(cases,shell)
	# Restore the original selected reference at the new catalog revision. The
	# invalid detached generation must never retarget the live character/source.
	var source: Dictionary = core.saves.publication_catalog().selected(cases.completion_source.selection.reference.identity)
	cases.completion_source.selection = {"schema":"native-load-selection-v1","root":source.root,"revision":source.revision,"reference":source.reference,"origin":"manual"}
	var before_count: int = cases.restored_count
	core.request({"id":"native-mod-healthy-retry","mode":"load","origin":core.snapshot().session,"selection":cases.completion_source.selection})
	await cases.settle_load(shell)
	cases.check("native mod healthy retry completes once",[true,before_count+1],[core.snapshot().ready,cases.restored_count])
	cases.check("native mod retry retains requester hold",true,core.gates._holds.has(hold))
	cases.check("native mod retry retains stable policy",original.configuration.origin.identity,core.physical._policy_origin.identity)
	# A typed method may still return a semantically malformed result at actual
	# binding. Its late failure must remain covered, settle once and clean safely.
	var pending: RefCounted = cases.BoundaryProvider.new(cases.shell_owner)
	pending.pause_phase = "ui"; core.provider = pending
	core.request({"id":"native-mod-result-failure","mode":"load","origin":core.snapshot().session,"selection":cases.completion_source.selection})
	await cases.settle_load(shell,pending)
	cases.check("native mod malformed bind reaches UI",true,not pending.pending.is_empty())
	if not pending.pending.is_empty():
		factory.native_mode = "result"
		var packet: Dictionary = pending.pending.duplicate(true)
		core.completion.complete(pending,packet,pending.release_pending())
		cases.check("native mod malformed bind cleans safely",[false,false],[core.snapshot().ready,core.busy()])
		factory.native_mode = ""
	core.provider = cases.completion_provider
	core.request({"id":"native-mod-final-retry","mode":"load","origin":core.snapshot().session,"selection":cases.completion_source.selection})
	await cases.settle_load(shell)
	cases.check("native mod final retry restores actual consumers",true,core.snapshot().ready and cases.shell_owner.inventory_view.open().ok)
	cases.shell_owner.inventory_view.close()

func invalid_generation(cases: RefCounted, shell: Control) -> void:
	var core: RefCounted = cases.core
	var catalog: RefCounted = core.saves.publication_catalog()
	var entries: Dictionary = Zip.decode(FileAccess.get_file_as_bytes(catalog.root.path_join(cases.completion_source.selection.reference.file))).entries
	var manifest: Dictionary = Plain.new().decode(entries["manifest.json"]).value
	var target: Dictionary = catalog.allocate("1","Controlled incompatible policy").target
	manifest.identity = target.identity.duplicate(true)
	manifest.metadata.slot_name = target.slot_name
	var rules: Dictionary = cases.completion_source.rules.duplicate(true)
	rules.owners.physical.configuration.policy.enemy_armor_offset += 1
	var path: String = manifest.records["base/rules"].path
	entries[path] = Bundle.json_bytes(rules)
	manifest.records["base/rules"].bytes = str(entries[path].size())
	manifest.records["base/rules"].sha256 = Bundle.digest(entries[path])
	entries["manifest.json"] = Bundle.json_bytes(manifest)
	var bytes: PackedByteArray = Zip.encode(entries).bytes
	# Catalog transport deliberately admits this semantic-invalid adversarial
	# source. It is not produced by normal SAVE capture or a production mod edit.
	var prepared: Dictionary = catalog.prepare(target,{"ok":true,"manifest":manifest,"bytes":bytes},{})
	cases.check("native mod invalid source stages real catalog",true,prepared.ok)
	if not prepared.ok: return
	var file := FileAccess.open(prepared.path,FileAccess.WRITE); file.store_buffer(bytes); file.close()
	var committed: Dictionary = catalog.commit(target); catalog.settle()
	cases.check("native mod invalid source commits exact bytes",true,committed.get("committed",false))
	if not committed.get("committed",false): return
	file = FileAccess.open(cases.sandbox.path_join("native-invalid-policy.generation.zip"),FileAccess.WRITE); file.store_buffer(bytes); file.close()
	var selected: Dictionary = catalog.selected(target.identity)
	var selection := {"schema":"native-load-selection-v1","root":selected.root,"revision":selected.revision,"reference":selected.reference,"origin":"manual"}
	var before := facts(core)
	var restored: int = cases.restored_count
	core.request({"id":"native-mod-invalid-policy","mode":"load","origin":before.session,"selection":selection})
	await cases.settle_load(shell)
	var result: Dictionary = core._receipts["native-mod-invalid-policy"].result
	cases.check("native mod invalid policy rejects before replacement",["Failed","invalid_native_combat"],[result.kind,result.get("failure_kind")])
	cases.check("native mod invalid policy preserves live owners",before,facts(core))
	cases.check("native mod invalid policy emits no success",restored,cases.restored_count)
	cases.observations.native_mod_invalid_policy = {"reference":selected.reference,"result":result,"outgoing_scope":before.session,"after_scope":core.snapshot().session}
