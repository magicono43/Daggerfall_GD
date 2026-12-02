extends "res://tests/m2_persistence_cases.gd"
## Ordinary fresh entry, without the round-trip course's inventory/walk prelude.
func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage
	core.saves.terminal.connect(func(r: Dictionary): terminals.append(r.duplicate(true)))
	var controller: RefCounted = host.controller
	controller.select_folder(fixture.classic_source)
	check("ordinary composition publishes",true,controller.prepared_content.ok)
	if not controller.prepared_content.ok: return result()
	controller.continue_to_menu("run"); host.render(); shell.synchronize_startup()
	if stage == "save-regression-reader": return await cold_walkoff_reader()
	select_control("Start M2 Encounter"); await wait_entry(); await frames(3)
	check("ordinary fresh entry ready",true,core.snapshot().ready)
	var first := await save_named("Immediate fresh save")
	observations.first_save_diagnostic = shell.save_picker.feedback_diagnostic
	observations.first_save_movement = shell.placement.persistence.capture_records(core.provider,core.snapshot().session)
	if first.is_empty(): return result()
	shell.save_picker.back(); shell.render(); select_control("Resume")
	await frames(4300 if fixture.get("long_idle",false) else 3)
	var second := await save_named("Save after ordinary idle")
	observations.idle_save_diagnostic = shell.save_picker.feedback_diagnostic
	observations.idle_ground_reason = shell.ground.reason
	observations.idle_native_clock = core.provider.motion.native_capture(core.snapshot().session)
	check("idle save preserves character",first.character,second.get("character"))
	shell.save_picker.back(); shell.render(); select_control("Resume")
	key(KEY_SPACE,true); await frames(2); key(KEY_SPACE,false); await frames(120)
	check("actual jump has landed",true,not shell.placement.air.airborne and shell.placement.air.segment > 0)
	var jumped := await save_named("Save after jump")
	observations.jump_save_diagnostic = shell.save_picker.feedback_diagnostic
	check("jump save preserves character",first.character,jumped.get("character"))
	shell.save_picker.back(); shell.render(); select_control("Resume")
	var crouch := InputEventKey.new(); crouch.physical_keycode = KEY_CTRL; crouch.keycode = KEY_CTRL; crouch.location = KEY_LOCATION_LEFT; crouch.pressed = true
	host.get_viewport().push_input(crouch); await frames(2); crouch = crouch.duplicate(); crouch.pressed = false; host.get_viewport().push_input(crouch); await frames(3)
	check("actual CTRL control crouches the capsule","crouched",shell.placement.snapshot().physical.posture)
	var crouched := await save_named("Save while crouched")
	observations.crouch_save_diagnostic = shell.save_picker.feedback_diagnostic
	check("crouch save preserves character",first.character,crouched.get("character"))
	shell.save_picker.back(); shell.render(); select_control("Resume")
	crouch = crouch.duplicate(); crouch.pressed = true; host.get_viewport().push_input(crouch); await frames(2)
	crouch = crouch.duplicate(); crouch.pressed = false; host.get_viewport().push_input(crouch)
	key(KEY_W,true)
	for i in 4:
		key(KEY_SPACE,true); await frames(2); key(KEY_SPACE,false); await frames(80)
	key(KEY_W,false); await frames(10)
	key(KEY_S,true); await frames(90); key(KEY_S,false); await frames(90)
	if DisplayServer.get_name() != "headless": await capture(host,"m2-exploration-before-save")
	var explored := await save_named("P2 Test 1")
	observations.exploration_save_diagnostic = shell.save_picker.feedback_diagnostic
	observations.exploration_movement = shell.placement.persistence.capture_records(core.provider,core.snapshot().session)
	check("exploration save preserves character",first.character,explored.get("character"))
	shell.save_picker.back(); shell.render(); select_control("Resume")
	var walked_off := false
	for movement_key in [KEY_W,KEY_S,KEY_D,KEY_A,KEY_W,KEY_S]:
		key(movement_key,true)
		for frame in 100:
			await frames(1)
			if shell.placement.air.takeoff.has("inherited"):
				walked_off = true
				break
		key(movement_key,false)
		if walked_off: break
	await frames(90)
	check("ordinary obstacle traversal produced retained walk-off",true,walked_off)
	var walked := await save_named("Save after walking off obstacle")
	observations.walkoff_save_diagnostic = shell.save_picker.feedback_diagnostic
	observations.walkoff_movement = shell.placement.persistence.capture_records(core.provider,core.snapshot().session)
	check("walk-off save preserves character",first.character,walked.get("character"))
	if not walked.is_empty():
		var saved := snapshot()
		write(sandbox.path_join("expected-walkoff.json"),Bundle.json_bytes({"identity":walked,"state":saved}).get_string_from_utf8())
		var history = preload("res://scripts/move/native_history.gd")
		var air: Dictionary = saved.movement.payload.player.air
		check("saved walk-off retains bounded inherited velocity",true,air.takeoff.inherited.has(history.VELOCITY))
		check("decoded inherited velocity equals actual owner",shell.placement.air.takeoff.inherited,history.decode(air.takeoff.inherited))
		for bad in [[0,0], [1001,0,0], [800,800,0], [NAN,0,0], ["0",0,0]]:
			var invalid: Dictionary = saved.movement.payload.duplicate(true)
			invalid.player.air.takeoff.inherited = {history.VELOCITY:bad}
			check("invalid inherited velocity rejects before native restore "+str(bad),false,shell.placement.persistence.save_validate(invalid).ok)
		var hold: int = core.gates.acquire("save-regression-observation","",["simulation","input"])
		await load_slot(walked)
		check("walk-off native restore ready",true,core.snapshot().ready)
		shell.pause(); shell.render()
		var restored := snapshot()
		for owner in ["actor","world","movement","time","item"]:
			check("walk-off round trip preserves "+owner,saved[owner].get("payload"),restored[owner].get("payload"))
		check("restored runtime retains actual inherited vector",true,shell.placement.air.takeoff.inherited is Vector3)
		core.gates.release(hold,"save-regression-observation")
		if shell.windows.top().get("window") == "pause": select_control("Resume")
		key(KEY_A,true); await frames(8); key(KEY_A,false); await frames(3)
		var continued := await save_named("Walk-off native continuation")
		check("restored walk-off continues and saves",first.character,continued.get("character"))
	shell.request_quit(); shell.render(); select_control("Discard and Quit")
	check("normal quit retires current session",true,core.snapshot().session.is_empty() and not core.snapshot().ready)
	return result()

func cold_walkoff_reader() -> Dictionary:
	var decoded := Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("expected-walkoff.json")))
	check("cold process reads actual walk-off writer evidence",true,decoded.ok)
	if not decoded.ok: return result()
	var expected: Dictionary = decoded.value
	var hold: int = core.gates.acquire("save-regression-observation","",["simulation","input"])
	await load_slot(expected.identity)
	check("cold walk-off native restore ready",true,core.snapshot().ready)
	if not core.snapshot().ready: return result()
	shell.pause(); shell.render()
	var restored := snapshot()
	for owner in ["actor","world","movement","time","item"]:
		check("cold walk-off preserves "+owner,expected.state[owner].get("payload"),restored[owner].get("payload"))
	check("cold walk-off retains character",expected.state.character,core.saves.current_character())
	check("cold runtime retains inherited vector",true,shell.placement.air.takeoff.inherited is Vector3)
	core.gates.release(hold,"save-regression-observation")
	select_control("Resume")
	var old_segment: int = shell.placement.air.segment
	var old_jump: int = shell.ground._jump_sequence
	key(KEY_SPACE,true); await frames(3); key(KEY_SPACE,false)
	check("cold first standing jump works without running",true,shell.placement.air.airborne and shell.placement.air.segment > old_segment)
	check("cold jump uses a new durable identity",true,shell.ground._jump_sequence > old_jump)
	check("cold input serial remains below saved durable jump ID",true,shell.action_input._edge_serial < old_jump)
	check("cold jump is actually charged under the new identity","jump-"+str(shell.ground._jump_sequence),shell.ground._jump_result.get("operation",""))
	observations.cold_first_jump = {"saved_jump":old_jump,"current_jump":shell.ground._jump_sequence,"input_serial":shell.action_input._edge_serial,"ground_reason":shell.ground.reason,"motion":shell.ground.last.duplicate(true)}
	await frames(90)
	var next_segment: int = shell.placement.air.segment
	key(KEY_SPACE,true); await frames(3); key(KEY_SPACE,false)
	check("second standing jump needs no movement",true,shell.placement.air.airborne and shell.placement.air.segment > next_segment)
	await frames(90)
	# A held key across replacement stays quarantined; only a fresh press jumps.
	shell.pause(); shell.render(); key(KEY_SPACE,true)
	await load_slot(expected.identity)
	check("held-jump replacement restores",true,core.snapshot().ready)
	if not core.snapshot().ready: return result()
	shell.pause(); shell.render(); select_control("Resume"); await frames(3)
	var held_segment: int = shell.placement.air.segment
	check("held Space cannot replay on loaded actor",false,shell.placement.air.airborne)
	key(KEY_SPACE,false); await frames(2)
	key(KEY_SPACE,true); await frames(3); key(KEY_SPACE,false)
	check("release and fresh press jumps after replacement",true,shell.placement.air.airborne and shell.placement.air.segment > held_segment)
	await frames(90)
	key(KEY_A,true); await frames(8); key(KEY_A,false); await frames(3)
	if DisplayServer.get_name() != "headless": await capture(host,"m2-walkoff-cold-restored")
	var continued := await save_named("Cold walk-off continuation")
	check("cold walk-off continues and saves",expected.identity.character,continued.get("character"))
	if DisplayServer.get_name() != "headless": await capture(host,"m2-walkoff-cold-save-picker")
	shell.request_quit(); shell.render(); select_control("Discard and Quit")
	check("cold normal quit retires current session",true,core.snapshot().session.is_empty() and not core.snapshot().ready)
	return result()
