extends "res://tests/dungeon_treasure_cases.gd"
func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage; classic_root = fixture.classic_source
	var expected: Dictionary = Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("treasure-expected.json"))).value
	host.controller.select_folder(classic_root)
	check("Treasure native failure composition prepares",true,host.controller.prepared_content.get("ok",false))
	if not host.controller.prepared_content.get("ok",false): observations.failure = host.controller.prepared_content; return result()
	host.controller.continue_to_menu("run"); host.render(); shell.synchronize_startup()
	if stage == "incompatible" and expected.branches.has("alchemy"):
		check("Required Healing contents changed",2,core.items.definitions.query("item.construction","profiles",Alchemy.HEAL).record.value.special.potency)
	start_scenario(); await wait_entry(); await frames(2)
	check("Treasure real outgoing session ready",true,core.snapshot().ready)
	if not core.snapshot().ready: return result()
	shell.pause(); shell.render()
	var outgoing: String = core.snapshot().session
	var items: Dictionary = core.items._possessions.duplicate(true)
	var sources: Dictionary = core.world.treasure.snapshot()
	var counters: Dictionary = core.items._allocator.projection()
	var adapter: RefCounted = core.items.definitions._adapters["item.capacity-tender"].adapter
	var providers: Dictionary = adapter._providers.duplicate(true)
	var classic: RefCounted = host.controller.providers.classic
	var block_source: RefCounted = classic._active.get("BLOCKS.BSA")
	if stage == "native-provider": adapter._providers.erase("builtin.physical-coins-v1") # Failure-only loss, no success substitute.
	if stage == "native-source": classic._active.erase("BLOCKS.BSA")
	await load_slot(expected.branches[expected.branches.keys()[0]].identity)
	check("Treasure required input rejection preserves ready",true,core.snapshot().ready)
	check("Treasure required input rejection never replaces session",outgoing,core.snapshot().session)
	check("Treasure required input rejection preserves exact possessions",true,Equal.equal_input(items,core.items._possessions))
	check("Treasure required input rejection preserves source facts",sources,core.world.treasure.snapshot())
	check("Treasure required input rejection preserves allocator",counters,core.items._allocator.projection())
	observations.rejection = core._receipts.get(core.last_intent.id,{})
	check("Treasure native load actually fails","Failed",observations.rejection.get("result",{}).get("kind"))
	adapter._providers = providers
	if block_source != null: classic._active["BLOCKS.BSA"] = block_source
	return finish_course()
