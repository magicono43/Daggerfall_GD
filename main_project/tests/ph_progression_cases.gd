extends "res://tests/ph_rest_cases.gd"
## Disposable PH fixture. Each stage uses the production session.
func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage
	if stage == "progress-sheet": install_sheet_override()
	if stage in ["progress-safe","progress-live-interrupt"]: install_rest_override()
	if stage in ["progress-mod","progress-hook","progress-invalid"]: install_progression(stage == "progress-invalid")
	if stage in ["progress-mod","progress-hook","progress-deferred","progress-invalid"]:
		check("trusted sheet replacement registered",true,_registered)
		if not _registered: return result()
	var started := Time.get_ticks_usec()
	host.controller.select_folder(fixture.classic_source)
	observations.prepare_usec = Time.get_ticks_usec()-started
	if stage == "progress-sheet":
		check("malformed detailed setting blocks publication",true,not host.controller.prepared_content.ok and host.controller.providers.definitions.content_ticket() < 0)
		var failed: Dictionary = host.controller.prepared_content
		var issues: Array = failed.get("issues",[])
		check("one invalid sheet contribution",1,issues.size())
		if issues.size() != 1: return result()
		observations.rejection = issues[0].reason
		check("diagnostic identifies the invalid loose file",["@loose","z-invalid.json","Character Sheet detailed_progression must be boolean."],[issues[0].provider.provider,issues[0].provider.file,issues[0].reason])
		# Loose bytes are locked for this launch. Omit only the malformed
		# contribution and retain both earlier valid layers.
		var omission: Dictionary = host.controller.providers.definitions.omit(issues[0].token,failed.ticket,host.controller.mods)
		check("exact invalid setting omitted",true,omission.ok)
		if not omission.ok: return result()
		host.controller.check_content()
	if stage == "progress-invalid":
		invalid_profiles()
		return result()
	check("complete candidate published",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok: observations.failure = host.controller.prepared_content; return result()
	host.controller.continue_to_menu("save" if stage == "progress-mod" else "run")
	check("published menu ready",true,host.controller.menu_entered)
	if not host.controller.menu_entered: observations.failure = host.controller.result; return result()
	host.render(); shell.synchronize_startup()
	shell.focus_changed(true)
	if stage in ["progress-reader","progress-deferred"]:
		await read_generations()
		if core.snapshot().ready and not core.actors.rewards.active(): await return_title()
		return result()
	if stage in ["progress-mod","progress-hook"]:
		var opened: Dictionary = shell.open_creation()
		check("actual creation preview available",true,opened.ok)
		if not opened.ok: return result()
		var v: RefCounted = shell.creation_view
		var actor: Dictionary = core.provider.scenario().record.value.actor
		var preview: Dictionary = v.owner.attribute_preview(core,v.owner.token(),Scenario.captured_actor({"actor":actor}).attributes,{"numerator":1,"denominator":1},v.inputs.numeric.progression.reward)
		check("creation preview and actual HP modifier agree",_first_gain()-20,preview.get("values",{}).get("growth"))
		v.exit(); shell.render()
	var mode := "live-ranked-v1" if stage in ["progress-live","progress-live-interrupt"] else ""
	if not start_scenario("","",mode): return result()
	await wait_entry(); await frames(5)
	check("PH ready",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.state = core.snapshot(); return result()
	shell.focus_changed(true)
	var career: Dictionary = core.actors._career(player().career)
	observations.career = [career.tiers,career.record.value.data.advancement_fixed_16_16,career.hp]
	if stage in ["progress-cost","progress-live"]:
		motion_sample()
		if stage == "progress-live":
			live_check()
			if not core.rest.active() and player().skills.medical == 11:
				await save_state("Live practice",[])
	elif stage == "progress-rules": rule_checks()
	elif stage == "progress-stealth": stealth_checkpoints()
	elif stage == "progress-skills": await skill_only_route()
	elif stage == "progress-sheet": await sheet_route()
	elif stage in ["progress-interrupt","progress-stop","progress-safe","progress-live-interrupt"]: await interrupt_route()
	elif stage in ["progress-mod","progress-hook"]: await mod_route()
	elif stage in ["progress-writer","progress-stock"]: await stock_progression_route(stage == "progress-writer")
	if not core.actors.rewards.active() and not core.rest.active(): await return_title()
	return result()

func player() -> Dictionary: return core.actors._actors[core.player_actor].record

func motion_sample() -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_SHIFT; event.physical_keycode = KEY_SHIFT; event.location = KEY_LOCATION_LEFT; event.pressed = true
	host.get_viewport().push_input(event)
	var times := []
	var before: int = player().current.fatigue
	var revision: int = player().revision
	for batch in 5:
		var start := Time.get_ticks_usec()
		for i in 240:
			if i%12 == 0:
				key(KEY_S,i%24 != 0); key(KEY_W,i%24 == 0); shell.deliver_input()
			if not shell.advance_calendar(1.0/60.0): check("calendar",true,false); return
			var step: Dictionary = shell.ground.physics_step(1.0/60.0)
			if not step.ok: check("step",true,step); return
		check("settled",true,shell.ground.retry_activity().ok)
		times.append(Time.get_ticks_usec()-start)
	key(KEY_W,false); key(KEY_S,false); event.pressed = false; host.get_viewport().push_input(event)
	observations.motion = {"usec_240":times,"fatigue":before-player().current.fatigue,"commits":player().revision-revision,"running":player().progression.practice.running,"skill":player().skills.running}
	check("earned running practice",true,player().progression.practice.running > 0)

const Rule = preload("res://scripts/rule/progression.gd")
func live_check() -> void:
	var p: Dictionary = player().progression
	check("fixed live mode","live-ranked-v1",p.policy.mode)
	check("unaffected practice after 1200 steps",80,p.practice.running)
	var last: int = p.last_advancement.instant
	p.practice.medical = 37
	reopen(); start_owned("timed"); drive()
	check("real recovery awards live Medical at 38",[11,0],[player().skills.medical,medical()])
	shell.rest_view.close()
	# Carry a separately qualified counter. Neither rest nor another skill's
	# update is allowed to consume this untouched live counter.
	p.practice.axe = 7
	reopen(); start_owned("timed","7"); drive()
	check("no second rest award in live mode",[10,7,last],[player().skills.axe,p.practice.axe,p.last_advancement.instant])
	shell.rest_view.close()

## Separate from the unseeded cave course. Control only the initial counters
## and a guard cutoff, as in rule_checks(), to isolate endpoint semantics.
func stealth_checkpoints() -> void:
	var scope: String = core.snapshot().session
	var p: Dictionary = player().progression
	var cost: Dictionary = core.actors.level_projection(scope,core.player_actor).view.requirements.stealth
	var guard := Hook.new()
	guard.core = core
	guard.scope = scope
	var start: int = core.calendar.query().timestamp
	check("stock Rest character",["vanilla-ranked-v1",10,7],[p.policy.mode,player().skills.stealth,cost.raw])
	var bound: Dictionary = core.rest.participants.bind(scope,[core.actors.advancement.service_binding(),guard.service("stealth-cutoff",["guard"])])
	check("controlled checkpoint guard",true,bound.ok)
	if not bound.ok or p.policy.mode != "vanilla-ranked-v1": return
	p.last_advancement.instant = start
	p.practice.stealth = cost.raw-1
	guard.blocked = true
	reopen()
	check("refusal keeps clock and bank",["blocked",start,6],[core.rest.start("timed","7").kind,p.last_advancement.instant,p.practice.stealth])
	guard.blocked = false
	reopen()
	start_owned("timed")
	core.rest.stop(core.rest.projection().activity)
	drive()
	check("zero elapsed Stop cannot evaluate",[0,start,6],[core.rest.projection().elapsed_ms,p.last_advancement.instant,p.practice.stealth])
	reopen()
	start_owned("timed","6")
	drive()
	check("six hours exactly leave check untouched",[21600000,start,6],[core.calendar.query().timestamp-start,p.last_advancement.instant,p.practice.stealth])
	guard.cutoff = start+21600001
	reopen()
	start_owned("timed")
	drive()
	check("interrupted one millisecond later evaluates one short",["interrupted",guard.cutoff,10,6],[core.rest.projection().terminal,p.last_advancement.instant,player().skills.stealth,p.practice.stealth])
	guard.cutoff = -1
	var last: int = p.last_advancement.instant
	p.practice.stealth = cost.raw*3
	reopen()
	start_owned("loiter","1")
	drive()
	check("loiter preserves bank",[last,10,21],[p.last_advancement.instant,player().skills.stealth,p.practice.stealth])
	reopen()
	start_owned("timed","6")
	drive()
	check("excess earns one point and resets",[last+25200000,11,0],[p.last_advancement.instant,player().skills.stealth,p.practice.stealth])
	last = p.last_advancement.instant
	reopen()
	start_owned("timed","7")
	drive()
	check("next empty evaluation advances only the instant",[last+25200000,11,0],[p.last_advancement.instant,player().skills.stealth,p.practice.stealth])
	shell.rest_view.close()
	var ctx: Dictionary = core.actors.advancement.context(player())
	var skills: Dictionary = player().skills.duplicate()
	for value in [95,100]:
		skills.stealth = value
		skills[ctx.tiers.primary[0]] = 100 if value == 95 else 10
		var result := Rule.stage(skills,{"stealth":20000},["stealth"],1,ctx,core.actors._policy.value)
		check("mastery or cap clears qualifying Stealth "+str(value),[{},{"stealth":0}],[result.gains,result.consumed])

func rule_checks() -> void:
	var entry: Dictionary = core.actors._actors[core.player_actor]
	var rules: Dictionary = core.actors._policy.value.progression
	var policy: Dictionary = core.actors._policy.value.duplicate(true)
	var ctx: Dictionary = core.actors.advancement.context(player())
	var p: Dictionary = player().progression
	var scope: String = core.snapshot().session
	var reference := {"value":{"layout":"mock#room","location":"room","actor":{"career":"missing-class"},"lighting":{}},
		"identity":"fixture","fields":{"actor":{"provider":"career.fixture","file":"actor.json","token":"candidate-actor"}}}
	var resources := {"session.scenarios:catalog":{"records":{Scenario.KEY:reference}},
		"layout.inputs:mock":{"records":{"room":{"value":{"kind":"layout","data":{"location":"room"}}}}}}
	var issues := Scenario.new().validate_references(resources)
	check("missing career selects the referring field",true,issues.size() == 1 and issues[0].token == "candidate-actor" and issues[0].target == "missing-class" and issues[0].omittable)
	check("start at 13/15",13,Rule.progress(p,rules).progress)
	check("loss and recovery retain the same earned level",[3,3,4],[Rule.earned(3,36,60,rules),Rule.earned(3,77,60,rules),Rule.earned(3,92,60,rules)])
	check("mathematical floor",-1,Rule.candidate(31,60,rules))
	check("first eligibility and subsequent step",[1,2,2,3],[Rule.candidate(61,60,rules),Rule.candidate(62,60,rules),Rule.candidate(76,60,rules),Rule.candidate(77,60,rules)])
	check("zero and fractional ceiling",2,Rule.requirement(0,1,65536,1,{"practice_q16":49152},rules).raw)
	check("exact integral product",53,Rule.requirement(25,5,65536,1,{"practice_q16":81920},rules).threshold)
	check("unsafe arithmetic fails",false,Rule.requirement(1000000,10000,4294967295,1024,ctx.reflex,rules).ok)
	check("below, at and above use claimed level",{"axe":11,"long-blade":11},Rule.stage(player().skills,{"axe":7,"long-blade":8,"blunt-weapon":6},ctx.tiers.primary,1,ctx,policy).gains)
	var at_cap: Dictionary = preload("res://scripts/char/activity_math.gd").practice(20000,1,20000)
	check("already full cannot create practice",[0,20000],[at_cap.applied,at_cap.after])
	var skills: Dictionary = player().skills.duplicate()
	skills.axe = 99; skills["long-blade"] = 99
	var qualified := {"axe":1000,"long-blade":1000}
	for order in [["axe","long-blade"],["long-blade","axe"]]:
		var tied := Rule.stage(skills,qualified,order,1,ctx,policy)
		check("mastery unaffected by enumeration",[{"axe":100,"long-blade":100},2,{"axe":0,"long-blade":0}],[tied.gains,tied.mastery.size(),tied.consumed])
	skills.axe = 100
	check("mastered and capped clear",{"axe":0,"long-blade":0},Rule.stage(skills,qualified,qualified.keys(),1,ctx,policy).consumed)
	policy.progression.consume_blocked = false
	check("alternate blocked preservation",{},Rule.stage(skills,qualified,qualified.keys(),1,ctx,policy).consumed)
	policy.progression.carryover = true; policy.progression.consume_blocked = true; policy.progression.max_gains = 4
	skills["long-blade"] = 94
	var limited := Rule.stage(skills,qualified,qualified.keys(),1,ctx,policy)
	check("carryover stops at restriction and charges blocked once",[{"long-blade":95},{"axe":937,"long-blade":882}],[limited.gains,limited.consumed])
	policy.progression.restrict = false
	check("limit disabled still respects max gains",98,Rule.stage(skills,qualified,qualified.keys(),1,ctx,policy).gains["long-blade"])
	var before: int = core.calendar.query().timestamp
	p.last_advancement.instant = before
	p.practice.axe = 7
	var guard := Hook.new(); guard.core = core; guard.scope = scope
	check("production checkpoint with controlled interruption",true,core.rest.participants.bind(scope,[core.actors.advancement.service_binding(),guard.service("progress-cutoff",["guard"])]).ok)
	reopen(); start_owned("timed","6"); drive()
	check("exactly 360 minutes does not qualify",[21600000,before,7],[core.calendar.query().timestamp-before,p.last_advancement.instant,p.practice.axe])
	guard.cutoff = before+21600001
	reopen(); start_owned("timed"); drive()
	check("interruption one millisecond beyond qualifies",["interrupted",guard.cutoff,11,0],[core.rest.projection().terminal,p.last_advancement.instant,player().skills.axe,p.practice.axe])
	guard.cutoff = -1
	reopen(); start_owned("timed","7")
	for i in 100:
		if core.calendar.query().timestamp-p.last_advancement.instant > 21600000 or not core.rest.active(): break
		core.rest.advance(0.05,true)
	core.rest.stop(core.rest.projection().activity); drive()
	check("positive Stop no gain moves timestamp",["stopped",core.calendar.query().timestamp,11],[core.rest.projection().terminal,p.last_advancement.instant,player().skills.axe])
	var after: int = p.last_advancement.instant
	reopen(); start_owned("loiter"); drive()
	check("loiter never checks",after,p.last_advancement.instant)
	shell.rest_view.close()
	check("derived permanent stat refreshed",11,entry.derived.skills.axe.live)

func draws() -> int: return core.randomness.snapshot().sources.progression.logical_count
func facts_now() -> Dictionary:
	var record := player()
	var enemies := {}
	for id in core.actors._actors:
		if id != core.player_actor: enemies[id] = core.actors._actors[id].record.enemy.assignment.duplicate(true)
	return {"progression":record.progression.duplicate(true),"skills":record.skills.duplicate(),"attributes":record.attributes.duplicate(),"base":record.base_health,"health":record.current.health,"enemies":enemies}

func save_state(label: String, rows: Array) -> bool:
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	var hold: int = core.gates.acquire("progress-check",core.snapshot().session,["simulation"])
	shell.ground.retry_activity()
	var capture: Dictionary = core.actors.persistence.capture_records(core.provider,core.snapshot().session)
	var clock: Dictionary = core.calendar.capture_payload().payload
	core.gates.release(hold,"progress-check")
	check("owner capture serializes "+label,true,capture.ok)
	if not capture.ok:
		observations.failure = capture
		return false
	var original: Dictionary = capture.payload.records[core.player_actor].record
	for field in ["pending","practice","policy","draft","current_sum","base_health","recent_skills","recent_flag"]:
		var changed: Dictionary = capture.payload.duplicate(true)
		var p: Dictionary = changed.records[core.player_actor].record.progression
		match field:
			"pending": p.pending.append({"kind":"level","level":4})
			"practice": p.practice.medical = 20001
			"recent_skills": p.recent_skills = {"unknown":true}
			"recent_flag": p.recent_skills = {"medical":1}
			"policy": p.policy.mode = "vanilla-ranked-v1" if p.policy.mode == "live-ranked-v1" else "live-ranked-v1"
			"base_health": changed.records[core.player_actor].record.base_health = 1
			"draft":
				if p.draft.is_empty(): p.draft = {"pool":-1}
				else: p.draft.gain += 1
			"current_sum": p.current_sum += 1
		check("malformed "+field+" rejected before replacement",false,core.actors.persistence.save_validate(changed).ok)
	var origin: Dictionary = core.provider.scenario().record.value.actor
	check("clock and starting skills match",true,core.actors.persistence.progression_links(original,origin,clock))
	var unchanged := original.duplicate(true)
	unchanged.progression.recent_skills = {"long-blade":true}
	check("unchanged skill cannot be marked recent",false,core.actors.persistence.progression_links(unchanged,origin,clock))
	original.progression.last_advancement.instant = int(clock.timestamp)+1
	check("future check rejected",false,core.actors.persistence.progression_links(original,origin,clock))
	var identity := await save_named(label)
	check("native save "+label,true,not identity.is_empty())
	if identity.is_empty(): return false
	rows.append({"identity":identity,"state":facts_now()})
	if shell.save_picker != null and shell.save_picker.active(): shell.save_picker.back()
	if shell.windows.top().get("window") == "pause": shell.windows.close(shell.windows.top().id)
	write(sandbox.path_join("development.json"),JSON.stringify({"branches":rows}))
	return true

func install_rest_override() -> void:
	var policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/actors/baseline.json")).entries[0].value
	var reward: Dictionary = policy.progression.reward
	var sheet: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/ui/character_sheet.json")).entries[0].value
	reward.rest_requires_safety = "true"
	sheet.level_up_sound = 0
	check("mistyped rest safety rejected",false,preload("res://scripts/data/progression_policy.gd").validate(policy.progression,policy.skills).is_empty())
	check("mistyped sound switch rejected",false,preload("res://scripts/data/character_sheet_profile.gd").new().validate_record("default",sheet).is_empty())
	var folder: String = host.controller.mods.root.path_join("Overrides")
	if stage == "progress-safe":
		reward.rest_requires_safety = true
		write(folder.path_join("silent.json"),patch("ui.character","profiles","default",{"level_up_sound":false}))
	else:
		reward.erase("rest_requires_safety")
		# A single recovery gain reaches a real live-mode level.
		policy.progression.step = 1; policy.progression.offset = 1
	write(folder.path_join("growth.json"),patch("actor.baseline","policy","player",{"progression":policy.progression}))
	host.controller.mods.rescan()

func gong(v: Control, replacement := false) -> void:
	var source := "character-level-"+str(v.progression.allocation.ticket.serial)
	var voice: Dictionary = shell.local_audio.voices.get(source,{})
	check("allocation submits a level voice",false,voice.is_empty())
	if voice.is_empty(): return
	var node: AudioStreamPlayer = voice.node
	var stream: AudioStreamWAV = node.stream
	check("nonspatial one-shot runs during the reward hold",[true,true,false,false,false],[voice.started,voice.presentation_clock,voice.ongoing,node.stream_paused,core.gates.simulation()])
	var media: Dictionary = host.controller.providers.media.resolve("character.level-up","audio")
	observations.gong = {"source":source,"rate":stream.mix_rate,"seconds":stream.get_length(),"bytes":stream.data.size(),"provenance":media.get("provenance",{})}
	if replacement:
		check("package audio reaches the real interface voice",[22050,AudioStreamWAV.FORMAT_16_BITS,8],[stream.mix_rate,stream.format,stream.data.size()])
		return
	var decoded: Dictionary = host.controller.providers.classic.decode_sound({"ordinal":96})
	check("classic LevelUp resource available",true,decoded.ok)
	if not decoded.ok: return
	var clip: Dictionary = decoded.value.projection()
	var original: PackedByteArray = stream.data
	var samples: PackedInt32Array = clip.samples
	var same := original.size() == samples.size() and not samples.is_empty()
	if same:
		for i in samples.size():
			if original[i] != (samples[i] & 255): same = false; break
	check("exact ordinal 96 PCM reaches playback",[true,11025,false,AudioStreamWAV.FORMAT_8_BITS],[same,stream.mix_rate,stream.stereo,stream.format])

func measure_gong() -> void:
	# Isolate the actual one-shot from music and the Rest dismissal click.
	if not observations.has("gong"): return
	var source: String = observations.gong.source
	if not shell.local_audio.voices.has(source): check("gong still playing",true,false); return
	var node: AudioStreamPlayer = shell.local_audio.voices[source].node
	var original := node.bus
	AudioServer.add_bus()
	var bus := AudioServer.bus_count-1
	AudioServer.set_bus_name(bus,"LevelTest")
	AudioServer.set_bus_send(bus,original)
	var meter := AudioEffectCapture.new()
	meter.buffer_length = 0.6
	AudioServer.add_bus_effect(bus,meter)
	node.bus = AudioServer.get_bus_name(bus)
	await host.get_tree().create_timer(0.3).timeout
	var count := meter.get_frames_available()
	var peak := 0.0
	if count:
		for frame in meter.get_buffer(count): peak = maxf(peak,maxf(absf(frame.x),absf(frame.y)))
	if is_instance_valid(node): node.bus = original
	AudioServer.remove_bus(bus)
	observations.gong.mix = {"frames":count,"rate":AudioServer.get_mix_rate(),"peak":peak}
	check("gong reaches mixer while gameplay paused",true,count > 0 and peak > 0.00001 and not core.gates.simulation())
	await host.get_tree().create_timer(observations.gong.seconds+0.25).timeout
	check("finished one-shot released during allocation",true,not shell.local_audio.voices.has(source) and not is_instance_valid(node))

func interrupt_route() -> void:
	var scope: String = core.snapshot().session
	var live := stage == "progress-live-interrupt"
	var p: Dictionary = player().progression
	var origin: Dictionary = shell.placement.sensory_pose(scope,core.world._ticket)
	var body: CharacterBody3D
	for id: String in core.enemies.sensory_roster(scope):
		var resident: Dictionary = core.enemies.sensory_actor(scope,id)
		if resident.ok and resident.activated and resident.reaction == "hostile":
			body = core.enemies.placement._bodies[id].node
			break
	check("real hostile for interruption",true,origin.ok and is_instance_valid(body))
	if not origin.ok or not is_instance_valid(body): return
	var original := body.global_transform
	if stage == "progress-stop":
		var audio: Node3D = shell.local_audio
		check("world sound before Rest",true,audio.play_enemy(scope,"level-test",161,"creature-voice",audio.listener.global_position).ok)
	await press(KEY_R)
	if not shell.rest_view.active(): check("ordinary Rest opens",true,false); return
	if not live: p.practice.axe = 9
	p.practice.medical = 31
	player().revision += 1
	if not start_owned("timed","8").ok: return
	if stage == "progress-stop":
		check("sleep still suspends world sound",true,shell.local_audio.voices.has("level-test") and shell.local_audio.voices["level-test"].node.stream_paused)
	for i in 30000:
		if not core.rest.active() or core.rest.projection().recovered_hours == 7: break
		core.rest.advance(0.05,true)
	check("seven hours of real recovery before interruption",true,core.rest.active() and core.rest.projection().recovered_hours == 7)
	if not core.rest.active(): return
	# On Stop the hostile arrives after settlement, before dismissal.
	if stage == "progress-stop":
		shell.rest_view.refresh()
		shell.rest_view.buttons.stop.pressed.emit()
	else: body.global_position = origin.position+Vector3.FORWARD*2
	drive()
	var outcome: Dictionary = core.rest.projection()
	observations.rest = outcome
	var stopped := stage == "progress-stop"
	check("qualifying sleep ends before requested hour eight",["stopped" if stopped else "threat","stopped" if stopped else "interrupted",25200000,1,1,0],[outcome.reason,outcome.terminal,outcome.elapsed_ms,p.actual_level,p.pending.size(),draws()])
	if core.rest.active() or p.pending.size() != 1: body.global_transform = original; return
	if stopped: body.global_position = origin.position+Vector3.FORWARD*2
	shell.rest_view.refresh()
	var v: Control = shell.character_view
	check("result stays first and silent",[true,false,false],[shell.rest_view.active(),v.active(),core.actors.rewards.rest_claim_due(scope)])
	var count: int = shell.local_audio.submissions
	key(KEY_ENTER,true); key(KEY_ENTER,false)
	check("dismissal authority expired",false,core.actors.rewards.rest_claim_due(scope))
	if live or stage == "progress-safe":
		check("guarded interruption preserves pending without sound",[false,false,1,0,count],[v.active(),core.actors.rewards.active(),p.pending.size(),draws(),shell.local_audio.submissions])
		check("manual opening still sees the enemy",false,core.actors.rewards.safety(scope).ok)
		body.global_transform = original
		shell.open_character()
	check("allocation owns input",true,v.active() and v.progression.inline_active() and not shell.rest_view.active() and not core.gates.simulation())
	if not v.progression.inline_active(): body.global_transform = original; return
	if stage == "progress-stop":
		check("allocation permits menu playback and blocks saves",true,core.gates.menu_pause_only() and core.gates.blocked("save"))
		check("world sound continues during allocation",true,shell.local_audio.voices.has("level-test") and not shell.local_audio.voices["level-test"].node.stream_paused)
	if stage == "progress-safe":
		check("disabled cue does not block reward",[count,2],[shell.local_audio.submissions,draws()])
	else:
		gong(v)
		check("exactly one new voice",count+1,shell.local_audio.submissions)
	var submitted: int = shell.local_audio.submissions
	if stage in ["progress-interrupt","progress-stop"]:
		check("hostile still in range during allocation",true,core.sensing.rest_threat(scope,core.player_actor,core.rest.policy.safety).get("blocked",false))
		if DisplayServer.get_name() != "headless":
			await measure_gong()
			await capture(host,"level-interrupted")
		body.global_transform = original
	for i in v.progression.allocation.pool: v.progression.controls["spend/strength"].pressed.emit()
	v.buttons.exit.pressed.emit()
	check("one confirmation, no extra sound or roll",[2,[],2,submitted,false],[player().progression.actual_level,player().progression.pending,draws(),shell.local_audio.submissions,v.active()])

func earn(expected_level := 2) -> bool:
	await press(KEY_R)
	if not shell.rest_view.active(): observations.failure = shell.message; check("real rest opens",true,false); return false
	var p: Dictionary = player().progression
	var projection: Dictionary = core.actors.level_projection(core.snapshot().session,core.player_actor)
	if not projection.ok: check("starting costs",true,projection); return false
	check("pinned explorer career and initial sum",[48896,60,7,38],[projection.view.career,p.s0,projection.view.requirements.axe.raw,projection.view.requirements.medical.raw])
	# Only fixture inputs are preloaded. Axe is ready, Medical needs all seven
	# real recovery hours, and the third Primary stays one use short.
	p.practice.axe = 9; p.practice.medical = 31; p.practice["long-blade"] = 6
	# Miscellaneous gains exercise HUD ordering without affecting the level sum.
	if stage in ["progress-stock","progress-sheet"]:
		p.practice.destruction = projection.view.requirements.destruction.raw
	if stage == "progress-sheet":
		p.practice.restoration = projection.view.requirements.restoration.raw
		p.practice.alteration = projection.view.requirements.alteration.raw
	player().revision += 1
	var started := start_owned("timed","7")
	if not started.ok: return false
	drive()
	observations.rest = core.rest.projection()
	check("positive sleep completes at seven hours",25200000,observations.rest.elapsed_ms)
	check("Axe and Medical earn levels only at endpoint",[11,11,0,0,6,62,1,expected_level,expected_level-1],[player().skills.axe,player().skills.medical,p.practice.axe,medical(),p.practice["long-blade"],p.current_sum,p.actual_level,p.earned_target,p.pending.size()])
	check("clock advanced before dismissal",core.calendar.query().timestamp,p.last_advancement.instant)
	if core.rest.active() or p.pending.size() != expected_level-1: return false
	await frames(2)
	check("result owns input until dismissal",true,shell.rest_view.active() and not shell.character_view.active() and draws() == 0)
	var hud: Control = shell.gameplay_hud
	check("committed gains wait while Rest covers the HUD",true,hud._pending_skills.has("axe") and hud._pending_skills.has("medical") and hud.notices.announcement.get("group") != "skills" and hud.notices.current.get("group") != "skills")
	check("one use short is not highlighted",false,p.recent_skills.has("long-blade"))
	return true

func skill_lines(expected: Array) -> void:
	var hud: Control = shell.gameplay_hud
	check("visible HUD receives one line per gain in classic order",expected,hud.canvas.model.routine_rows)
	check("no gain announcement or outstanding delivery",[false,{}],[hud.notices.announcement.get("group") == "skills",hud._pending_skills])
	for i in expected.size():
		var label: Label = hud.canvas._popup_labels[i]
		check("rendered skill row "+str(i),[true,expected[i],1],[label.visible,label.text,label.get_line_count()])

func skill_rows(v: Control, title: String, color: Color) -> void:
	await click_reward(v.buttons.primary)
	if v._popup_kind != "skills" or v._popup_buttons.size() != 3:
		check("three Primary skills open",true,false)
		return
	var first: Button = v._popup_buttons[0]
	check("compact Primary parchment and row pitch",[38.0,6.0,false],[v._popup.size.y,v._popup_buttons[1].position.y-first.position.y,v._scroll.get_v_scroll_bar().visible])
	check("resolved skill name and live value",[title,"11%"],[first.get_child(0).text,first.get_child(1).text])
	for i in 3:
		var expected := color if i == 0 else Color("f3ef2c")
		var row: Button = v._popup_buttons[i]
		check("all three cells in Primary row "+str(i),[expected,expected,expected],row.get_children().map(func(label): return label.get_theme_color("font_color")))
	if DisplayServer.get_name() != "headless" and stage == "progress-stock" and color != Color("f3ef2c"): await capture(host,"recent-skills")
	await press(KEY_ESCAPE)
	check("closing skills keeps the sheet open",true,v.active() and v._popup_kind.is_empty())

func skill_only_route() -> void:
	# The Warrior's spell schools are miscellaneous. No level or allocation
	# should intervene between closing Rest and showing the notices.
	var p: Dictionary = player().progression
	var projection: Dictionary = core.actors.level_projection(core.snapshot().session,core.player_actor)
	if not projection.ok: check("skill costs available",true,false); return
	var recent := {}
	var hud: Control = shell.gameplay_hud
	for batch in [["alteration","restoration","destruction"],["illusion"]]:
		await press(KEY_R)
		if not shell.rest_view.active(): check("Rest opens",true,false); return
		for id: String in batch:
			p.practice[id] = projection.view.requirements[id].raw
			recent[id] = true
		player().revision += 1
		check("practice alone never queues a gain",{},hud._pending_skills)
		if not start_owned("timed","7").ok: return
		drive()
		await frames(3)
		check("unseen skills accumulate across rests",[recent.duplicate(),[],0],[p.get("recent_skills",{}),p.pending,draws()])
		if core.rest.active() or not p.pending.is_empty(): check("rest settled without leveling",true,false); return
		check("exact pending skill set while covered",true,hud._pending_skills.size()==batch.size() and hud._pending_skills.has_all(batch))
		# Observe the first actual UI submission after the Rest cover lifts.
		# A later frame cannot mask a missing first-frame notification.
		var first := []
		var observe := func():
			if first.is_empty() and hud.visible and not hud.canvas.model.get("vitals_only",true):
				first.append(hud.canvas.model.routine_rows.duplicate())
		if DisplayServer.get_name() != "headless": RenderingServer.frame_pre_draw.connect(observe)
		if host.fixture.get("interactive",false):
			while is_instance_valid(host): await host.get_tree().process_frame
		await click_reward(shell.rest_view.buttons.dismiss)
		# click_reward waits for physics ticks. They can run back-to-back
		# before the HUD's first _process after a synchronous Rest drive.
		for i in 2: await host.get_tree().process_frame
		if DisplayServer.get_name() != "headless":
			RenderingServer.frame_pre_draw.disconnect(observe)
			var expected := ["Your Destruction skill has improved.","Your Restoration skill has improved.","Your Alteration skill has improved."] if batch.size()==3 else ["Your Illusion skill has improved."]
			check("new gains on first drawable frame",true,first.size()==1 and first[0].slice(-expected.size()) == expected)
		if shell.rest_view.active() or shell.character_view.active() or not shell.gameplay_hud.visible:
			check("dismissal returns to the visible HUD",true,false)
			return
		if batch.size() == 3:
			skill_lines(["Your Destruction skill has improved.","Your Restoration skill has improved.","Your Alteration skill has improved."])
			if DisplayServer.get_name() != "headless": await capture(host,"skill-popups")
	await press(KEY_N)
	var v: Control = shell.character_view
	if not v.active(): check("ordinary sheet opens",true,false); return
	await click_reward(v.buttons.miscellaneous)
	if v._popup_kind != "skills" or v._popup_buttons.size() != 23:
		check("all Miscellaneous skills available",true,false)
		return
	var first: Button = v._popup_buttons.front()
	var last: Button = v._popup_buttons.back()
	check("compact two-column parchment and row pitch",[92.0,6.0,false],[v._popup.size.y,v._popup_buttons[2].position.y-first.position.y,v._scroll.get_v_scroll_bar().visible])
	check("last skill fully visible",true,v._scroll.get_global_rect().encloses(last.get_global_rect()))
	if DisplayServer.get_name() != "headless": await capture(host,"recent-miscellaneous")
	var tinted := []
	for row: Button in v._popup_buttons:
		if row.get_child(0).get_theme_color("font_color") == Color("b2cfff"): tinted.append(row.get_child(0).text)
	tinted.sort()
	check("only the four improved schools are tinted",["Alteration","Destruction","Illusion","Restoration"],tinted)
	await press(KEY_TAB)
	check("focus moves to second skill",true,v._popup_buttons[1].has_focus())
	if DisplayServer.get_name() != "headless":
		var clicks := [0]
		last.pressed.connect(func(): clicks[0] += 1)
		await click_reward(last)
		check("bottom skill accepts a single click",[1,""],[clicks[0],v._popup_kind])
		await click_reward(v.buttons.miscellaneous)
	await press(KEY_ESCAPE)
	await press(KEY_ESCAPE)
	check("keyboard exit releases recent marks",[false,false],[v.active(),p.has("recent_skills")])

func threat_refusal(scope: String, start: int) -> bool:
	# Place a real resident within the published near radius without taking
	# a simulation step. Neither the sheet pause nor retry may mask it.
	var origin: Dictionary = shell.placement.sensory_pose(scope,core.world._ticket)
	for id: String in core.enemies.sensory_roster(scope):
		var resident: Dictionary = core.enemies.sensory_actor(scope,id)
		if not resident.ok or not resident.activated or resident.reaction != "hostile": continue
		var body: CharacterBody3D = core.enemies.placement._bodies[id].node
		var original := body.global_transform
		body.global_position = origin.position+Vector3.FORWARD*2
		var opened: Dictionary = shell.open_character()
		var v: Control = shell.character_view
		var refused: bool = opened.ok and v._popup_kind == "progress" and v.progression.controls.has("claim")
		check("real nearby hostile prevents automatic claim",true,refused)
		if refused:
			v.progression.controls.claim.pressed.emit()
			check("sheet pause cannot conceal real enemy",[false,start],[core.actors.rewards.active(),draws()])
			v.dismiss(); v.close()
		body.global_transform = original
		return refused and not core.actors.rewards.active()
	check("real nearby hostile available",true,false)
	return false

func click_reward(button: Button) -> void:
	await frames(3)
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = button.get_global_rect().get_center()
	for pressed in [true,false]:
		event.pressed = pressed
		host.get_viewport().push_input(event,true)
		await frames(2)

func pending_route(scope: String, start: int, rows: Array) -> void:
	var blocked: int = core.gates.acquire("controlled-unsafe",scope,["simulation"])
	await press(KEY_ENTER)
	check("unsafe Rest dismissal preserves pending reward",[false,false,start],[shell.rest_view.active(),shell.character_view.active(),draws()])
	core.gates.release(blocked,"controlled-unsafe")
	if shell.character_view.active() or not await save_state("Pending level",rows): return
	if not threat_refusal(scope,start): return
	var hold: int = core.gates.acquire("controlled-unsafe",scope,["simulation"])
	var opened: Dictionary = shell.open_character()
	var v: Control = shell.character_view
	check("other hold leaves pending sheet usable",true,opened.ok and v._popup_kind == "progress" and v.progression.controls.has("claim"))
	if not opened.ok or not v.progression.controls.has("claim"): return
	v.progression.controls.claim.pressed.emit()
	core.gates.release(hold,"controlled-unsafe")
	v.refresh()
	check("unsafe retry and passive refresh cannot prepare",[start,false],[draws(),core.actors.rewards.active()])
	v.dismiss(); v.close()
	await press(KEY_N)
	check("safe deliberate N allocates under no-pause profile",true,v.progression.inline_active())

func stock_progression_route(save: bool) -> void:
	var v: Control = shell.character_view
	await press(KEY_N)
	if not v.active(): check("ordinary sheet opens",true,false); return
	await click_reward(v.buttons.level)
	if not is_instance_valid(v._scroll): check("Level opens parchment",true,false); return
	check("one-line truncated progress, no controls",["Progress made to the next level: 86%",0],[v._scroll.get_child(0).get_child(0).text,v._popup_buttons.size()])
	if DisplayServer.get_name() != "headless": await capture(host,"level-progress")
	await press(KEY_ESCAPE)
	v.close()
	if not await earn(): return
	var rows := []
	var scope: String = core.snapshot().session
	var before := facts_now()
	var start := draws()
	shell.windows.no_ui_pause = save # Writer also verifies the opt-out from ordinary UI pause.
	if save: await pending_route(scope,start,rows)
	else:
		await click_reward(shell.rest_view.buttons.dismiss)
		check("dismissing Rest opens allocation on the sheet",true,v.active() and v.progression.inline_active() and not is_instance_valid(v._popup))
	if not v.progression.inline_active():
		observations.reason = v._scroll.get_child(0).get_child(0).text if is_instance_valid(v._scroll) else shell.message
		return
	if not save: gong(v)
	if host.fixture.get("interactive",false):
		while is_instance_valid(host): await host.get_tree().process_frame
	var d: Dictionary = v.progression.allocation
	observations.reward = d
	check("stock reward prepared exactly once",true,d.pool >= 4 and d.pool <= 6 and d.roll >= 10 and d.roll <= 20 and d.gain == d.roll and draws() == start+2)
	check("no early benefits",[before.attributes,1,before.base,before.health],[player().attributes,player().progression.actual_level,player().base_health,player().current.health])
	check("proposed level, health and pool",["2","%d/%d" % [before.health,before.base+d.gain],str(d.pool),Vector2(176,6)],[v._values.level.text,v._values.health.text,v.progression._points.text,v.progression._spinner.position])
	if DisplayServer.get_name() != "headless": await capture(host,"level-allocation")
	var generation: int = v._generation
	var art: RefCounted = host.controller.providers.creation_art
	var decodes: int = art.measurements.baseline_decodes
	await click_reward(v.buttons.exit)
	check("incomplete Exit warns without committing","reward-notice",v._popup_kind)
	await press(KEY_ESCAPE)
	check("warning returns to allocation",true,v.progression.inline_active() and v._popup_kind.is_empty())
	check("save blocked during allocation",false,core.begin_save_capture(core.saves,scope).ok)
	v.back(); v.close(); v.dismiss(); v.refresh()
	check("stock allocation cannot escape",true,v.active() and not core.gates.simulation() and shell.windows.close(v.layer,true).kind == "busy" and shell.windows.return_to_game(scope).kind == "busy")
	check("incomplete confirmation rejected",false,core.actors.rewards.request(d.ticket,"confirm").ok)
	check("stock deferral rejected",false,core.actors.rewards.request(d.ticket,"defer").ok)
	check("no spending below permanent start",false,core.actors.rewards.request(d.ticket,"refund","endurance").ok)
	var old: Button = v.progression.controls["spend/strength"]
	# Pending SAVE and the unsafe route can consume fatigue before the hold.
	var current_fatigue: int = player().current.fatigue
	var displayed_fatigue: int = current_fatigue/v.model.facts.fatigue_scale
	await click_reward(old)
	check("strength previews the capacity formula and fatigue",["51","%d/76" % v.model.carried.load,"%d/101" % displayed_fatigue,current_fatigue],[v._attributes.strength.text,v._values.encumbrance.text,v._values.fatigue.text,player().current.fatigue])
	await click_reward(v.buttons["attribute/intelligence"])
	await click_reward(v.progression.controls["spend/intelligence"])
	await click_reward(v.buttons["attribute/willpower"])
	for i in d.pool-2: await click_reward(v.progression.controls["spend/willpower"])
	check("split allocation follows the final row",["0",Vector2(176,54),Color.GREEN,Color.GREEN,Color.GREEN,before.attributes],[v.progression._points.text,v.progression._spinner.position,v._attributes.strength.get_theme_color("font_color"),v._attributes.intelligence.get_theme_color("font_color"),v._attributes.willpower.get_theme_color("font_color"),player().attributes])
	if DisplayServer.get_name() != "headless": await capture(host,"level-distributed")
	for i in d.pool-2: v.progression.controls["refund/willpower"].pressed.emit()
	v.buttons["attribute/intelligence"].pressed.emit()
	v.progression.controls["refund/intelligence"].pressed.emit()
	v.buttons["attribute/strength"].pressed.emit()
	await click_reward(v.progression.controls["refund/strength"])
	check("refund restores yellow and derived previews",[Color("f3ef2c"),v.model.values.encumbrance,v.model.values.fatigue],[v._attributes.strength.get_theme_color("font_color"),v._values.encumbrance.text,v._values.fatigue.text])
	await click_reward(v.buttons["attribute/endurance"])
	check("counter follows selected row",Vector2(176,102),v.progression._spinner.position)
	if not v.progression.controls.has("spend/endurance"): return
	old = v.progression.controls["spend/endurance"]
	await click_reward(old)
	check("pointer spends through the stock control",d.pool-1,v.progression.allocation.remaining)
	if v.progression.allocation.remaining == d.pool: return
	# Capture a second control and repeat its callback before tree cleanup.
	old = v.progression.controls["refund/endurance"]
	old.pressed.emit(); old.pressed.emit()
	check("stale control cannot refund twice",d.pool,v.progression.allocation.remaining)
	old = v.progression.controls["spend/endurance"]
	old.pressed.emit(); old.pressed.emit()
	check("stale control cannot spend twice",d.pool-1,v.progression.allocation.remaining)
	v.progression.controls["refund/endurance"].pressed.emit()
	check("refund exactly restores budget",d.pool,v.progression.allocation.remaining)
	for i in d.pool:
		v.progression.controls["spend/endurance"].pressed.emit()
		if i == 1:
			await frames(3)
			check("allocation owns focus",true,host.get_viewport().gui_get_focus_owner() in v.progression.controls.values())
	v._process(0.3)
	check("green working value and zero remain until Exit",["0",Color.GREEN,str(50+d.pool),50,1],[v.progression._points.text,v._attributes.endurance.get_theme_color("font_color"),v._attributes.endurance.text,player().attributes.endurance,player().progression.actual_level])
	check("idle and edits reuse canvas and art",[generation,decodes],[v._generation,art.measurements.baseline_decodes])
	await frames(3)
	var final: Dictionary = v.progression.allocation.ticket
	var covered: int = core.gates.acquire("controlled-focus-loss",scope,["simulation","input"])
	check("covered confirmation leaves complete draft intact",[false,1,before.base,start+2,final],[core.actors.rewards.request(final,"confirm").ok,player().progression.actual_level,player().base_health,draws(),v.progression.allocation.ticket])
	core.gates.release(covered,"controlled-focus-loss")
	if save:
		v.buttons.exit.grab_focus()
		await press(KEY_ENTER)
	else: await click_reward(v.buttons.exit)
	check("atomic confirmation",[2,0,50+d.pool,before.base+d.gain,before.health,{},start+2],[player().progression.actual_level,player().progression.pending.size(),player().attributes.endurance,player().base_health,player().current.health,player().progression.draft,draws()])
	if core.actors.rewards.active(): observations.failure = "confirmation still active"; return
	check("no repeat from obsolete ticket",false,core.actors.rewards.request(final,"confirm").ok)
	check("this visit keeps assigned opponents",before.enemies,facts_now().enemies)
	check("recomputed fatigue maximum",6400+d.pool*64,core.actors.vital_projection(scope,core.player_actor).maximum.fatigue)
	check("Exit returns to play",false,v.active())
	if not save:
		await frames(2)
		skill_lines(["Your Medical skill has improved.","Your Destruction skill has improved.","Your Axe skill has improved."])
		if DisplayServer.get_name() != "headless": await capture(host,"skill-gains")
	await press(KEY_N)
	if not v.active(): check("sheet reopens",true,false); return
	check("level UI refreshed",2,v.model.facts.level)
	await frames(2)
	if DisplayServer.get_name() != "headless": await capture(host,"level-confirmed")
	if not save:
		await skill_rows(v,"Axe",Color("b2cfff"))
		check("level Exit and popup dismissal preserve all gains",{"axe":true,"destruction":true,"medical":true},player().progression.get("recent_skills",{}))
	v.activate("level")
	check("new level progress resets to zero","Progress made to the next level: 0%",v._scroll.get_child(0).get_child(0).text)
	check("detailed requirements absent by default",true,v.progression.controls.is_empty())
	check("no current raw counters on sheet",false,v.model.facts.has("practice"))
	v.dismiss(); v.close()
	shell.windows.no_ui_pause = false
	if not save:
		check("ordinary close acknowledges all recent gains",false,player().progression.has("recent_skills"))
		await press(KEY_N)
		await skill_rows(v,"Axe",Color("f3ef2c"))
		v.close()
	if save: await save_state("Claimed level",rows)

func read_generations() -> void:
	var expected: Dictionary = Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("development.json"))).value
	var hold: int = core.gates.acquire("controlled-cold-observation","",["simulation","input"])
	for branch: Dictionary in expected.branches:
		await load_slot(branch.identity)
		check("cold generation restored",true,core.snapshot().ready)
		if not core.snapshot().ready: observations.load_failure = core.snapshot(); return
		check("restore without replay",branch.state,facts_now())
		check("restore does not draw",0,draws())
		if branch.state.progression.policy.mode == "live-ranked-v1":
			check("loaded character retains live selection",["live-ranked-v1",11,7],[player().progression.policy.mode,player().skills.medical,player().progression.practice.axe])
		check("no gain or reward UI replay",true,not shell.character_view.active() and not core.actors.rewards.active())
		var hud: Control = shell.gameplay_hud
		check("no restored gain notices",true,hud._pending_skills.is_empty() and hud.notices.current.get("group") != "skills" and hud.notices.announcement.get("group") != "skills" and hud.notices.queued.all(func(n): return n.get("group") != "skills"))
		core.gates.release(hold,"controlled-cold-observation")
		if shell.windows.top().get("window") == "pause": shell.windows.close(shell.windows.top().id)
		check("ordinary opening after load",true,shell.open_character().ok)
		var v: Control = shell.character_view
		check("restored highlights available on the sheet",branch.state.progression.get("recent_skills",{}),v.model.facts.recent_skills)
		if branch.state.progression.pending.is_empty():
			check("no second claim after restore",[0,false],[draws(),core.actors.rewards.active()])
		elif stage == "progress-deferred":
			await resume_deferred(v,branch.state.progression.draft)
		else:
			check("unprepared level prepares only on safe opening",2,draws())
			if not core.actors.rewards.active(): return
			v.buttons["attribute/luck"].pressed.emit()
			for i in v.progression.allocation.pool: v.progression.controls["spend/luck"].pressed.emit()
			v.buttons.exit.pressed.emit()
			check("loaded pending level can commit",2,player().progression.actual_level)
		v.dismiss(); v.close()
		hold = core.gates.acquire("controlled-cold-observation","",["simulation","input"])
	core.gates.release(hold,"controlled-cold-observation")

var _sheet_factory := preload("res://tests/ph_character_sheet_cases.gd").SheetFactory.new()

func patch(domain: String, path: String, id: String, value: Dictionary) -> String:
	return JSON.stringify({"domain":domain,"path":path,"operation":"patch","entries":[{"id":id,"value":value}]})

func install_sheet_override() -> void:
	var root: String = host.controller.mods.root
	var folder := root.path_join("Mods/Sheet")
	var package := manifest("sheet.fixture")
	package.content = ["sheet.json","text.csv","growth.json","skills.json"]
	package.capabilities = ["data.character-sheet-profile-v1","text-catalog-v1","data.actor-baseline-v1","data.creation-career-v1"]
	write(folder.path_join("mod.json"),JSON.stringify(package))
	var order: Array = preload("res://scripts/data/actor_baseline.gd").ATTRIBUTES.duplicate()
	order.reverse()
	write(folder.path_join("sheet.json"),patch("ui.character","profiles","default",{"attributes":order,"detailed_progression":true,"recent_skill_color":"#77ee99"}))
	var skills: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/char/career.json")).entries[0].value.skills
	skills.axe.label = "Hatchets"
	write(folder.path_join("skills.json"),patch("char.career","policy","stock",{"skills":skills}))
	write(folder.path_join("text.csv"),csv([
		row("level.progress","en","Next rank {percent:string:plain}%","add","en","percent:string:plain",false,false,false,"character"),
		row("skill.improved","en","Improved {skill:string:plain}!","add","en","skill:string:plain",false,false,false,"character")]))
	var rules: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/actors/baseline.json")).entries[0].value.progression
	rules.offset = 1; rules.step = 1
	write(folder.path_join("growth.json"),patch("actor.baseline","policy","player",{"progression":rules}))
	write(root.path_join("Overrides/sheet.json"),patch("ui.character","profiles","default",{"detailed_progression":false}))
	write(root.path_join("Overrides/z-invalid.json"),patch("ui.character","profiles","default",{"detailed_progression":"false"}))
	host.controller.mods.rescan(); host.controller.mods.edit("sheet.fixture","toggle")

func sheet_route() -> void:
	var v: Control = shell.character_view
	await press(KEY_N)
	if not v.active(): check("custom sheet opens",true,false); return
	check("loose classic wins and preserves package row order",["@loose",false,"luck"],[v.model.profile_fields.detailed_progression.provider,v.model.profile.detailed_progression,v.model.profile.attributes[0]])
	var invalid: Dictionary = v.model.profile.duplicate(true)
	invalid.recent_skill_color = "#gg9900"
	check("invalid recent skill color rejected","Recent skill color must be #RRGGBB.",preload("res://scripts/data/character_sheet_profile.gd").new().validate_record("default",invalid))
	await click_reward(v.buttons.level)
	if not is_instance_valid(v._scroll): check("translated Level opens",true,false); return
	check("localized percentage uses selected step","Next rank 0%",v._scroll.get_child(0).get_child(0).text)
	v.dismiss(); v.close()
	if not await earn(3): return
	await press(KEY_ENTER)
	check("reordered sheet selects first stable attribute",true,v.progression.controls.has("spend/luck"))
	if not v.progression.controls.has("spend/luck"): return
	var pool: int = v.progression.allocation.pool
	var initial: int = player().attributes.luck
	for i in pool: v.progression.controls["spend/luck"].pressed.emit()
	v.buttons.exit.pressed.emit()
	check("first Exit leaves later reward unprepared",[initial+pool,2,2,true],[player().attributes.luck,player().progression.actual_level,draws(),v.progression.controls.has("claim")])
	if not v.progression.controls.has("claim"): return
	await click_reward(v.progression.controls.claim)
	if not v.progression.inline_active(): check("next claim ready",true,false); return
	check("second reward needs deliberate action",[3,4],[v.progression.allocation.claim.level,draws()])
	for i in v.progression.allocation.pool: v.progression.controls["spend/luck"].pressed.emit()
	v.buttons.exit.pressed.emit()
	check("last Exit closes without extra draw",[false,3,4],[v.active(),player().progression.actual_level,draws()])
	await frames(3)
	skill_lines(["Improved Medical!","Improved Destruction!","Improved Restoration!","Improved Alteration!","Improved Hatchets!"])
	await press(KEY_N)
	await skill_rows(v,"Hatchets",Color("77ee99"))
	v.close()

func install_progression(invalid: bool) -> void:
	var root: String = host.controller.mods.root
	var folder := root.path_join("Mods/Development")
	var package := manifest("development.fixture")
	package.content = ["growth.json","class.json","actor.json","sheet.json","reflex.json"]
	package.capabilities = ["data.actor-baseline-v1","data.actor-inputs-v1","data.m2-scenario-v1","data.character-sheet-profile-v1","data.creation-identity-v1"]
	if stage == "progress-mod":
		const Media = preload("res://tests/replacement_fixture.gd")
		package.capabilities.append("data.media-v1")
		package.content.append_array(["exports.json","targets.json"])
		write(folder.path_join("exports.json"),JSON.stringify(Media.envelope("exports","add",[Media.export_entry("cue","cue.wav.bytes","pcm-wav-v1","audio")])))
		write(folder.path_join("targets.json"),JSON.stringify(Media.envelope("targets","add",[Media.target("character.level-up","development.fixture","cue","audio")])))
		var file := FileAccess.open(folder.path_join("cue.wav.bytes"),FileAccess.WRITE)
		file.store_buffer(FileAccess.get_file_as_bytes("res://content/media/verification/pcm-16-1-22050.wav.bytes")); file.close()
	write(folder.path_join("mod.json"),JSON.stringify(package))
	var source: String = host.fixture.classic_source.path_join("CLASS16.CFG")
	var career: Dictionary = preload("res://scripts/data/actor_input_formats.gd").decode("career-cfg-v1",FileAccess.get_file_as_bytes(source),source).records.career
	career.erase("kind"); career.advancement_fixed_16_16 = 65536
	write(folder.path_join("class.json"),patch("actor.inputs","catalog","class-16",{"data":career}))
	var actor: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry.json")).entries[0].value.actor
	for id in actor.attributes: actor.attributes[id] = 100
	actor.attributes.endurance = 99
	write(folder.path_join("actor.json"),patch("session.scenarios","catalog",Scenario.ENTRY_KEY,{"actor":actor}))
	var reflexes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/char/identity.json")).entries[0].value.reflexes
	reflexes.average.practice_q16 = 49152
	write(folder.path_join("reflex.json"),patch("char.identity","policy","stock",{"reflexes":reflexes}))
	var order: Array = preload("res://scripts/data/actor_baseline.gd").ATTRIBUTES.duplicate()
	order.reverse()
	write(folder.path_join("sheet.json"),patch("ui.character","profiles","default",{"view":"development.fixture","attributes":order,"detailed_progression":true}))
	var r: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/actors/baseline.json")).entries[0].value.progression
	r.factors.medical = 4; r.cap = 12; r.mastery = 11; r.restricted_at = 11
	r.carryover = true; r.consume_blocked = false; r.max_gains = 3; r.interval_minutes = 0
	r.counts = {"primary":0,"major":0,"minor":1}; r.offset = 1; r.step = 1
	r.reward.pool_min = 5; r.reward.pool_max = 5; r.reward.hp_divisor = 1; r.reward.hp_offset = 1
	r.reward.automatic = false; r.reward.defer = true
	write(folder.path_join("growth.json"),patch("actor.baseline","policy","player",{"progression":r}))
	r.factors.medical = 3
	_mod_path = root.path_join("Overrides/development.json")
	_valid_mod = r.duplicate(true)
	if invalid: r.factors.erase("medical")
	write(_mod_path,patch("actor.baseline","policy","player",{"progression":r}))
	host.controller.mods.rescan()
	if not host.controller.mods.pending().entries.any(func(e: Dictionary): return e.id == "development.fixture" and e.enabled): host.controller.mods.edit("development.fixture","toggle")

var _registered := false
func configure(h: Control) -> void:
	# A returning installation has already selected its classic source. The
	# trusted view must be staged before the first DATA preparation there too.
	_registered = h.controller.providers.character_views.stage("development.fixture","1.0.0",_sheet_factory.create).ok
	if h.fixture.stage == "progress-hook":
		_registered = _registered and h.controller.providers.formulas.stage("development.fixture","1.0.0",[{"hook":"char.growth","contract":"actor-rational-v1","callback":growth_override}]).ok

func growth_override(input: Dictionary) -> int:
	return floori(input.value/10.0)+2

func _first_gain() -> int: return 31 if stage == "progress-hook" else 30

func invalid_profiles() -> void:
	observations.rejection = host.controller.prepared_content.get("reason","")
	check("missing loose factor prevents publication",true,not host.controller.prepared_content.ok and host.controller.providers.definitions.content_ticket() < 0)
	var policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/actors/baseline.json")).entries[0].value
	var adapter := preload("res://scripts/data/actor_baseline.gd").new()
	for pair in [["growth_milli",INF],["max_gains",0],["cap",9],["counts",{"primary":4,"major":0,"minor":0}],["step",0],["offset",2],["carryover",false],["consume_blocked",1]]:
		policy.progression = _valid_mod.duplicate(true)
		policy.progression[pair[0]] = pair[1]
		check("invalid policy rejects "+pair[0],false,adapter.validate_record("player",policy).is_empty())
	var start: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry.json")).entries[0].value
	start.actor.career = ["class-16"]
	check("malformed career reference rejects",false,Scenario.new().validate_record(Scenario.ENTRY_KEY,start).is_empty())
	var source := "CLASS16.CFG"
	var career: Dictionary = preload("res://scripts/data/actor_input_formats.gd").decode("career-cfg-v1",FileAccess.get_file_as_bytes(host.fixture.classic_source.path_join(source)),source).records.career
	const validation = preload("res://scripts/data/progression_policy.gd")
	policy.progression = _valid_mod.duplicate(true)
	career.advancement_fixed_16_16 = 0
	check("zero career factor rejects",false,validation.career_error(policy,career).is_empty())
	career.advancement_fixed_16_16 = 65536
	career.skills.major[0] = career.skills.primary[0]
	check("overlapping career tier rejects",false,validation.career_error(policy,career).is_empty())
	policy.progression = _valid_mod.duplicate(true); policy.progression.reward.pool_min = 6
	check("inverted pool rejects",false,adapter.validate_record("player",policy).is_empty())
	# Loose bytes are locked for this process. Exercise explicit omission on
	# this exact failed candidate, then verify the underlying package wins.
	var failed: Dictionary = host.controller.prepared_content
	var issues: Array = failed.get("issues",[])
	check("single bad loose contribution",1,issues.size())
	if issues.size() != 1: return
	check("rejection attributed to missing factor",["@loose","One practice factor per skill required."],[issues[0].provider.provider,issues[0].reason])
	var definitions: RefCounted = host.controller.providers.definitions
	var omission: Dictionary = definitions.omit(issues[0].token,failed.ticket,host.controller.mods)
	check("explicit omission accepted",true,omission.ok)
	if not omission.ok: return
	host.controller.check_content()
	check("valid underlying package recovers",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok: return
	host.controller.continue_to_menu("run")
	var read: Dictionary = definitions.query("actor.baseline","policy","player")
	check("no failed fields leak into publication",true,read.ok and read.record.value.progression.factors.medical == 4)

func mod_route() -> void:
	var scope: String = core.snapshot().session
	var read: Dictionary = core.actors.definitions.query("actor.baseline","policy","player")
	check("loose profile wins package","@loose",read.record.fields.progression.provider)
	var p: Dictionary = player().progression
	var view: Dictionary = core.actors.level_projection(scope,core.player_actor).view
	check("package career and reflex plus loose skill factor reach sheet",[65536,49152,3,13,18,10,1],[view.career,view.reflex,view.requirements.medical.factor,view.requirements.medical.threshold,view.requirements.medical.raw,p.s0,view.step])
	reopen()
	p.practice.medical = 100; p.practice.axe = 12
	start_owned("timed"); drive()
	check("multipoint, simultaneous mastery and blocked preservation",[12,11,64,12,3,2],[player().skills.medical,player().skills.axe,medical(),p.current_sum,p.earned_target,p.pending.size()])
	if p.pending.size() != 2: return
	shell.rest_view.close()
	check("manual profile suppresses post-rest opening",[false,0],[shell.character_view.active(),draws()])
	var before := facts_now()
	await press(KEY_N)
	var v: Control = shell.character_view
	check("trusted replacement manual opening",true,v.get_meta("review_factory",false) and v._popup_kind == "progress" and v.model.profile.attributes[0] == "luck" and draws() == 0)
	if not v.progression.controls.has("claim"): return
	check("displayed Endurance modifier matches selected rule",_first_gain()-20,v.model.facts.modifiers.growth)
	check("package selects detailed sheet",true,v.model.profile.get("detailed_progression",false) and v.progression.controls.has("requirements"))
	if not v.progression.controls.has("requirements"): return
	await click_reward(v.progression.controls.requirements)
	check("requirements reachable","requirements",v._popup_kind)
	if v._popup_kind != "requirements": return
	if DisplayServer.get_name() != "headless": await capture(host,"skill-requirements")
	var explanation: String = v._scroll.get_child(0).get_child(0).text
	check("resolved carryover and loose values explained",true,explanation.contains("up to 3") and explanation.contains("keep practice") and explanation.contains("x3") and explanation.contains("Reflex 0.75"))
	v.back()
	v.progression.controls.claim.pressed.emit()
	var d: Dictionary = v.progression.allocation
	if d.is_empty(): check("manual claim prepared",true,false); return
	if stage == "progress-mod": gong(v,true)
	check("modded roll, reward order and gain",[2,5,20,_first_gain(),2],[d.claim.level,d.pool,d.roll,d.gain,draws()])
	v.progression.controls["spend/endurance"].pressed.emit()
	check("capped allocation requires explicit discard",false,core.actors.rewards.request(v.progression.allocation.ticket,"confirm").ok)
	v.progression.controls.defer.pressed.emit(); v.close()
	check("no deferred benefit",[before.base,99,1,2,false],[player().base_health,player().attributes.endurance,p.actual_level,draws(),core.actors.rewards.active()])
	var rows := []
	if not await save_state("Deferred level",rows): return
	check("deferred edits persist",100,p.draft.working.endurance)
	await resume_deferred_after_open(p.draft.duplicate(true))

func resume_deferred_after_open(draft: Dictionary) -> void:
	var opened: Dictionary = shell.open_character()
	check("deferred opening",true,opened.ok)
	if opened.ok: await resume_deferred(shell.character_view,draft)

func resume_deferred(v: Control, draft: Dictionary) -> void:
	var before := draws()
	var initial: int = player().base_health
	if not v.progression.controls.has("claim"): check("claim present",true,false); return
	var submitted: int = shell.local_audio.submissions
	v.progression.controls.claim.pressed.emit()
	check("resuming a deferred roll is silent",submitted,shell.local_audio.submissions)
	var d: Dictionary = v.progression.allocation
	check("resumed without draws",[draft.working,draft.gain,before],[d.working,d.gain,draws()])
	v.progression.controls.defer.pressed.emit(); v.close()
	# Controlled intervening permanent change. CHAR must not overwrite this
	# newer permanent value with the old deferred snapshot.
	player().attributes.luck = 99; player().revision += 1
	var opened: Dictionary = shell.open_character()
	if not opened.ok: check("reopen conflict",true,opened); return
	v.progression.controls.claim.pressed.emit()
	check("changed start requires explicit reconciliation",true,v.progression.controls.has("reconcile"))
	if not v.progression.controls.has("reconcile"): return
	check("cannot confirm stale changes",false,core.actors.rewards.request(v.progression.allocation.ticket,"discard").ok)
	v.progression.controls.reconcile.pressed.emit()
	check("rebase preserves inputs",[99,5,d.gain,before],[v.progression.allocation.start.luck,v.progression.allocation.remaining,v.progression.allocation.gain,draws()])
	for id in ["luck","endurance"]: v.progression.controls["spend/"+id].pressed.emit()
	check("explicit unusable remainder",3,v.progression.allocation.remaining)
	v.progression.controls.discard.pressed.emit()
	check("first claim only",[2,initial+_first_gain(),1,before],[player().progression.actual_level,player().base_health,player().progression.pending.size(),draws()])
	v.progression.controls.claim.pressed.emit()
	var second: Dictionary = v.progression.allocation
	check("second uses newly committed Endurance",[3,100,_first_gain()+1,before+2],[second.claim.level,second.endurance,second.gain,draws()])
	v.progression.controls.discard.pressed.emit()
	check("second consumes backlog",[3,initial+2*_first_gain()+1,[],{}],[player().progression.actual_level,player().base_health,player().progression.pending,player().progression.draft])
	v.dismiss(); v.close()
	await frames(1)
