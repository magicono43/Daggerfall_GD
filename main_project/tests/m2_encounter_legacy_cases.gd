extends "res://tests/m2_persistence_cases.gd"
## One actual accepted P2 generation, supplied as an unmodified archived input.
func tick(count := 1) -> void:
	for i in count: host._physics_process(0.05); await host.get_tree().physics_frame
func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage
	core.saves.terminal.connect(func(r: Dictionary): terminals.append(r.duplicate(true)))
	host.controller.select_folder(fixture.classic_source)
	check("P3 legacy current full publication",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok: return result()
	host.controller.continue_to_menu("run"); host.render(); shell.synchronize_startup(); host.set_physics_process(false)
	var read: Dictionary = Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("legacy-expected.json")))
	check("P3 actual accepted P2 expectation available",true,read.ok)
	if not read.ok: return result()
	observations.input = Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("legacy-input-source.json"))).get("value",{})
	await load_slot(read.value.identity)
	check("P3 actual P2 cold load ready",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.load = core._receipts; return result()
	shell.pause(); shell.render()
	var restored := snapshot()
	for owner in ["actor","world","movement","time","item"]: check("P3 actual P2 retains "+owner,true,preload("res://scripts/data/actor_input_formats.gd").equal_input(read.value.state[owner].get("payload"),restored[owner].get("payload")))
	check("P3 legacy saved capability stays walking","m2-walking-native-v1",core.world.projection(core.snapshot().session).state.scenario.capability)
	check("P3 legacy no opponent constructed",0,core.enemies._actors.size())
	check("P3 legacy combat remains disabled",false,core.physical.available() or core.player_combat.available() or core.combat.available())
	check("P3 legacy sensing/motion remain unbound",true,core.sensing._provider == null and core.movement._provider == null)
	select_control("Resume")
	var jump: int = shell.ground._jump_sequence
	key(KEY_SPACE,true); await tick(2); key(KEY_SPACE,false); await tick(26)
	check("P3 actual P2 first standing jump still works",true,shell.ground._jump_sequence > jump)
	var before: Vector3 = shell.placement.snapshot().position
	key(KEY_A,true); await tick(4); key(KEY_A,false); await tick(2)
	check("P3 actual P2 continues walking",true,shell.placement.snapshot().position.distance_to(before) > 0.01)
	var saved := await save_named("P2 walking retained under P3")
	check("P3 legacy production re-save committed",true,not saved.is_empty())
	await load_slot(saved)
	check("P3 legacy re-saved generation reloads",true,core.snapshot().ready)
	check("P3 legacy second load still has no enemy",0,core.enemies._actors.size())
	check("P3 legacy second load still disables combat",false,core.physical.available() or core.player_combat.available())
	if DisplayServer.get_name() != "headless": await capture(host,"p3-legacy-walking")
	shell.request_quit(); shell.render(); select_control("Discard and Quit")
	return result()
