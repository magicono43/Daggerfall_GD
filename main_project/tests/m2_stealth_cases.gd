extends "res://tests/m2_encounter_cases.gd"
## Narrow real-entry/native-save integration. A controlled eligible Stealth clue
## invokes actual NPC/RULE/RNG/CHAR; no geometry or detection qualification claimed.
func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage
	core.saves.terminal.connect(func(r: Dictionary): terminals.append(r.duplicate(true)))
	if DisplayServer.get_name() != "headless": RenderingServer.frame_pre_draw.connect(observe_native_cover)
	host.set_physics_process(false)
	host.controller.select_folder(fixture.classic_source)
	check("Stealth complete stock composition prepares",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok: return result()
	host.controller.continue_to_menu("run"); host.render(); shell.synchronize_startup()
	if stage == "stealth-reader":
		var read: Dictionary = Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("stealth-expected.json")))
		check("fresh writer expectation exists",true,read.ok)
		if not read.ok: return result()
		await load_slot(read.value.identity)
		check("fresh process actual native load ready",true,core.snapshot().ready)
		if not core.snapshot().ready: observations.load = core.snapshot(); return result()
		shell.pause(); shell.render()
		var restored := melee_snapshot()
		for owner in ["actor","world","movement","time","item","rules","npc"]:
			check("cold native preserves "+owner,true,preload("res://scripts/data/actor_input_formats.gd").equal_input(read.value.state[owner],restored[owner]))
		check("cold load contains no temporary CHAR report",true,core.actors._perception_pending.is_empty())
		check("cold load contains no temporary NPC report",true,core.sensing._practice_pending.is_empty())
		close_picker(); shell.render()
		var before: int = core.actors._actors.player.record.progression.practice.stealth
		await report_roll(read.value.opponent)
		check("same minute after actual Load cannot reaward",before,core.actors._actors.player.record.progression.practice.stealth)
	else:
		select_control("Start M2 Encounter"); await wait_entry()
		check("actual encounter ready",true,core.snapshot().ready)
		if not core.snapshot().ready: observations.entry = core.snapshot(); return result()
		var opponent: String = core.enemies.sensory_roster(core.snapshot().session)[0]
		var before: int = core.actors._actors.player.record.progression.practice.stealth
		await report_roll(opponent)
		check("actual CHAR awards one Stealth use",before+1,core.actors._actors.player.record.progression.practice.stealth)
		check("completed report leaves no temporary state",true,core.actors._perception_pending.is_empty() and core.sensing._practice_pending.is_empty())
		var identity := await save_named("Stealth current state")
		check("actual save identity committed",true,not identity.is_empty())
		if identity.is_empty(): observations.failure = terminals; return result()
		var state := melee_snapshot()
		for owner in ["actor","world","movement","time","item","rules","npc"]: check("settled stock capture "+owner,true,state[owner].get("ok",false))
		check("CHAR native format advances","char-native-v4",state.actor.payload.schema)
		check("CHAR contains no completed minute reports",false,state.actor.payload.records.player.record.has("perception_practice"))
		check("NPC contains no completed minute reports",false,state.rules.payload.owners.sensing.has("practice"))
		var bad: Dictionary = state.rules.payload.duplicate(true); bad.owners.sensing.practice_cursor += 1
		var payloads := {"base/rules":bad,"base/character":state.actor.payload,"base/npc":state.npc.payload,"base/world":state.world.payload,"base/movement":state.movement.payload}
		check("real aggregate rejects mismatched cursor",false,core.physical.persistence.save_validate_links(payloads).ok)
		var bad_char: Dictionary = state.actor.payload.duplicate(true)
		bad_char.records.player.record.perception_practice = {}
		check("actual CHAR rejects old receipt table",false,core.actors.persistence.save_validate(bad_char).ok)
		bad_char = state.actor.payload.duplicate(true); bad_char.records.player.record.stealth_practice_cursor = -1
		check("actual CHAR rejects invalid minute cursor",false,core.actors.persistence.save_validate(bad_char).ok)
		write(sandbox.path_join("stealth-expected.json"),Bundle.json_bytes({"identity":identity,"state":state,"opponent":opponent}).get_string_from_utf8())
	shell.request_quit(); shell.render(); select_control("Discard and Quit")
	return result()
func report_roll(opponent: String) -> void:
	var packet: Dictionary = core.calendar_interval(shell,62500000)
	var clock: Dictionary = core.calendar.ordinary(shell,packet)
	check("actual ordinary TIME commits",true,clock.ok and core.calendar.ordinary_interval_settled(packet))
	if not clock.ok: return
	var sense: RefCounted = core.sensing
	check("actual opponent sensing policy prepares",true,sense._prepare(opponent).ok)
	@warning_ignore("integer_division")
	var minute: int = int(core.calendar.query().timestamp)/60000
	sense._operation = {"session":core.snapshot().session,"interval":packet.interval,"revision":sense._revision,"geometry":sense._geometry_generation}
	sense._last_packet = packet.duplicate(true)
	# A controlled clue bypasses geometric opportunity only. Real declared formula
	# dispatch, source purpose, assigned percentile, minute admission and CHAR apply.
	var track := {"prior":false,"stealth":{}}
	var outcome: Dictionary = sense._stealth(track,"player",{"distance":5.0,"clue_clear":true},{"active":true,"speed_fraction":0.75},minute)
	check("real declared Stealth roll succeeds",true,outcome.ok)
	sense._operation.clear()
	check("real CHAR delivery settles",true,sense._recover_practice().ok)
