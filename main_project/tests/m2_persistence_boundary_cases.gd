extends "res://tests/m2_persistence_cases.gd"
## Failure-only factory and detached invalid source bytes. Healthy sessions still
## use the stock view and production M2 owner through normal capture/publication.
var factory := Factory.new()
class Factory extends RefCounted:
	var mode := ""
	func create(session_shell: RefCounted) -> RefCounted:
		if mode == "factory": return null
		return preload("res://tests/native_restore_mod_cases.gd").create_view(mode,session_shell)

func result() -> Dictionary:
	var r := super.result(); r.stage = "boundaries"; return r
func run(h: Control, fixture: Dictionary) -> Dictionary:
	var controller: RefCounted = h.controller
	var package: Dictionary = manifest("p2.inventory")
	package.capabilities = ["data.item-equipment-v1"]; package.content = ["inventory.json"]
	var root: String = controller.mods.root.path_join("Mods/P2Inventory")
	write(root.path_join("mod.json"),JSON.stringify(package))
	write(root.path_join("inventory.json"),JSON.stringify({"domain":"item.equipment","path":"profiles","operation":"patch","entries":[{"id":"stock-view","value":{"provider":"p2.inventory"}}]}))
	check("boundary inventory factory registered",true,controller.providers.stage_inventory_view("p2.inventory","1.0.0",factory.create).ok)
	controller.mods.rescan(); controller.mods.edit("p2.inventory","toggle")
	var selected := fixture.duplicate(true); selected.stage = "writer"
	return await super.run(h,selected)

func allocation_checks() -> void:
	var identity: Dictionary = shell.save_picker.selection.identity.duplicate(true)
	shell.save_picker.back(); shell.pause(); shell.render()
	var preserved := snapshot()
	var scope: String = core.snapshot().session
	var installed: RefCounted = shell.inventory_view
	var hold: int = core.gates.acquire("p2-boundary-observer","",["simulation"])
	for fault in ["ordinary","signature","factory","reuse"]:
		factory.mode = fault
		await load_slot(identity)
		var outcome: Dictionary = core._receipts[core.last_intent.id].result
		check("unqualified inventory rejected before teardown: "+fault,["Failed","completion_unavailable"],[outcome.kind,outcome.get("failure_kind")])
		check("unqualified inventory preserves scope: "+fault,true,core.snapshot().ready and core.snapshot().session == scope)
		check("unqualified inventory preserves owner facts: "+fault,preserved,snapshot())
		check("unqualified inventory preserves installed view: "+fault,true,shell.inventory_view == installed)
		if shell.save_picker.active(): shell.save_picker.back()
		factory.mode = ""
	await invalid_required_source(identity)
	# A semantically malformed result is detectable only at actual native bind.
	factory.mode = "result"
	await load_slot(identity)
	check("late actual UI bind failure remains covered",true,not core.snapshot().ready and core.snapshot().application == "recovery")
	check("late UI failure cleans real owners",true,core.actors._actors.is_empty() and core.items._possessions.is_empty() and shell.dungeon_assembly._committed.is_empty())
	factory.mode = ""
	check("late UI failure offers safe menu recovery",true,core.recover_menu())
	shell.render()
	# Obstruct the actual saved pose after real geometry registration.
	var expected: Dictionary = Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("expected.json"))).value
	var centre: Array = expected.state.movement.payload.player.position
	var blocker := StaticBody3D.new(); var shape := CollisionShape3D.new(); var box := BoxShape3D.new()
	box.size = Vector3(6,6,6); shape.shape = box; blocker.add_child(shape)
	var original := {}
	var inject := func(_ticket: Dictionary):
		if blocker.get_parent() == null:
			original.merge(core.ticket(),true)
			host.add_child(blocker); blocker.position = Vector3(centre[0],centre[1],centre[2])
	shell.dungeon_assembly.geometry_committed.connect(inject)
	await load_slot(identity)
	shell.dungeon_assembly.geometry_committed.disconnect(inject); blocker.free()
	check("actual blocked saved pose fails covered",true,not core.snapshot().ready and core.snapshot().application == "recovery")
	check("placement failure leaves no partial geometry",true,core.actors._actors.is_empty() and shell.dungeon_assembly._committed.is_empty())
	check("obsolete native readiness rejected",false,core.complete_readiness(original,{"ok":true,"services":[]}))
	shell.render()
	check("independent recovery controls rendered",true,host.panel.is_visible_in_tree() and is_instance_valid(button("Return to Main Menu")))
	if DisplayServer.get_name() != "headless": await capture(host,"m2-native-placement-recovery")
	check("placement recovery returns menu",true,core.recover_menu()); shell.render()
	await load_slot(identity)
	check("healthy native retry succeeds",true,core.snapshot().ready)
	check("healthy retry keeps saved character",identity.character,core.saves.current_character())
	check("independent hold survives all failure paths",true,core.gates._holds.has(hold))
	core.gates.release(hold,"p2-boundary-observer")

func invalid_required_source(identity: Dictionary) -> void:
	var catalog: RefCounted = core.saves.publication_catalog()
	var reference: Dictionary = catalog.selected(identity).reference
	var zip = preload("res://scripts/save/stored_zip.gd")
	var entries: Dictionary = zip.decode(FileAccess.get_file_as_bytes(catalog.root.path_join(reference.file))).entries
	var metadata: Dictionary = Plain.new().decode(entries["manifest.json"]).value
	var target: Dictionary = catalog.allocate(identity.character,"Controlled missing scenario capability").target
	metadata.identity = target.identity.duplicate(true); metadata.metadata.slot_name = target.slot_name
	var path: String = metadata.records["base/world"].path
	var payload: Dictionary = Plain.new().decode(entries[path]).value
	payload.scenario.key = "missing-required-scenario"
	entries[path] = Bundle.json_bytes(payload)
	metadata.records["base/world"].bytes = str(entries[path].size()); metadata.records["base/world"].sha256 = Bundle.digest(entries[path])
	entries["manifest.json"] = Bundle.json_bytes(metadata)
	var bytes: PackedByteArray = zip.encode(entries).bytes
	var prepared: Dictionary = catalog.prepare(target,{"ok":true,"manifest":metadata,"bytes":bytes},{})
	check("invalid required payload source stages exact catalog",true,prepared.ok)
	if not prepared.ok: return
	var file := FileAccess.open(prepared.path,FileAccess.WRITE); file.store_buffer(bytes); file.close()
	var committed: Dictionary = catalog.commit(target); catalog.settle()
	check("invalid required source has real integrity-valid reference",true,committed.get("committed",false))
	if not committed.get("committed",false): return
	write(sandbox.path_join("invalid-source-reference.json"),JSON.stringify(catalog.selected(target.identity)))
	var before := snapshot()
	var scope: String = core.snapshot().session
	await load_slot(target.identity)
	check("incompatible required scenario rejects preflight",true,core._receipts[core.last_intent.id].result.kind == "Failed")
	check("required payload rejection preserves live scope",true,core.snapshot().ready and core.snapshot().session == scope)
	check("required payload rejection preserves complete owners",before,snapshot())
	if shell.save_picker.active(): shell.save_picker.back()
