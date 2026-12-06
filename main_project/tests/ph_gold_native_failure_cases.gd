extends "res://tests/ph_gold_cases.gd"
## Actual saved generations and production load preflight; outgoing state survives.
func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage; classic_root = fixture.classic_source
	var decoded: Dictionary = Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("gold-expected.json")))
	if not decoded.ok: check("G1 native failure fixture has actual writer input",true,false); return result()
	var expected: Dictionary = decoded.value
	host.controller.select_folder(classic_root)
	check("G1 current replacement monetary definitions prepare",true,host.controller.prepared_content.get("ok",false))
	if not host.controller.prepared_content.get("ok",false): observations.failure = host.controller.prepared_content; return result()
	if stage == "incompatible": check("G1 incompatible weight is actually published",5000000,host.controller.providers.definitions.query("item.capacity-tender","profiles","gold").record.value.nanokg)
	host.controller.continue_to_menu("run"); host.render(); shell.synchronize_startup()
	select_control("Explore Privateer's Hold"); await wait_entry()
	check("G1 real outgoing session ready before incompatible load",true,core.snapshot().ready)
	if not core.snapshot().ready: return result()
	shell.pause(); shell.render()
	var outgoing: String = core.snapshot().session
	var items: Dictionary = core.items._possessions.duplicate(true)
	var counters: Dictionary = core.items._allocator.projection()
	var world: Dictionary = core.world._state.duplicate(true)
	var adapter: RefCounted = core.items.definitions._adapters["item.capacity-tender"].adapter
	var providers: Dictionary = adapter._providers.duplicate(true)
	if stage == "native-provider": adapter._providers.erase("builtin.physical-coins-v1") # Failure-only provider loss.
	await load_slot(expected.branches.dropped.identity)
	check("G1 incompatible "+stage+" preflight leaves outgoing ready",true,core.snapshot().ready)
	check("G1 incompatible "+stage+" never tears down outgoing scope",outgoing,core.snapshot().session)
	check("G1 incompatible "+stage+" preserves current funds/custody",true,Equal.equal_input(items,core.items._possessions))
	check("G1 incompatible "+stage+" preserves allocator",counters,core.items._allocator.projection())
	check("G1 incompatible "+stage+" preserves WORLD",true,Equal.equal_input(world,core.world._state))
	observations.rejection = core._receipts.get(core.last_intent.id,{})
	adapter._providers = providers
	return finish_course()
