extends "res://tests/ph_enemy_course.gd"
## Checked cave arrival only. Let Godot drive the normal host, doors and input.
const NOTICE := "Your Stealth skill has improved."
var player_record: Dictionary:
	get: return core.actors._actors[core.player_actor].record
var start_us := 0
var assigned := {}
var raw := 0
var previous_motion := {}
var rat := ""
var required := 0
var earned := 0
var credited_minute := -1

func arrival_marker() -> Array:
	return [Vector3(12.8,0,-38),Vector3.BACK]

func practice_state() -> Dictionary:
	var p: Dictionary = player_record.progression
	return {"instant":core.calendar.query().timestamp,"check":p.last_advancement.instant,
		"permanent":player_record.skills.stealth,"live":core.actors.perception_capabilities(scope,core.player_actor).stealth,
		"raw":p.practice.stealth,"mode":p.policy.mode,"cursor":player_record.get("stealth_practice_cursor",0),
		"recent":p.get("recent_skills",{}).has("stealth"),"sum":p.current_sum,"level":p.actual_level}

func characterize() -> bool:
	var state := practice_state()
	var projection: Dictionary = core.actors.level_projection(scope,core.player_actor)
	check("saved Rest mode and requirements",true,state.mode == "vanilla-ranked-v1" and projection.ok)
	if not projection.ok or state.mode != "vanilla-ranked-v1": return false
	var v: Dictionary = projection.view
	var threshold := floori(state.permanent*2.0*v.career/65536.0*pow(1.04,state.level)*0.4)+1
	required = ceili(threshold*65536.0/v.reflex)
	observations.character = {"start":state,"career":player_record.career,"career_q16":v.career,
		"reflexes":player_record.identity.reflexes,"reflex_q16":v.reflex,"cost":v.requirements.stealth}
	check("independent threshold and raw requirement",[2,threshold,required],
		[v.requirements.stealth.factor,v.requirements.stealth.threshold,v.requirements.stealth.raw])
	return true

func motion() -> Dictionary:
	var last: Dictionary = shell.ground.last
	if last.get("session") != scope or last.get("gait",{}).is_empty(): return {"gait":"none","fraction":0.0}
	var v: Vector3 = last.performed_velocity
	return {"gait":last.gait.gait,"fraction":Vector2(v.x,v.z).length()/last.gait.reference_metres_per_second}

func sample(i: int) -> void:
	var sense: RefCounted = core.sensing
	var rolls := {}
	for actor: String in sense._tracks:
		var pair: Dictionary = sense._tracks[actor].get(core.player_actor,{}).get("stealth",{})
		if pair.is_empty() or assigned.get(actor) == pair.window: continue
		assigned[actor] = pair.window
		rolls[actor] = [pair.minute,pair.inputs.distance,pair.inputs.skill,pair.roll.effective_chance,pair.roll.roll,pair.roll.failure]
	var current: int = player_record.progression.practice.stealth
	var after := motion()
	if not rolls.is_empty() or current != raw or i in [1,60,299,300,301,359,420,599,600,601,900,1200,1500]:
		var state := practice_state()
		var counted := 0
		var minute := int(state.instant/60000.0)
		if not rolls.is_empty() and minute != credited_minute:
			credited_minute = minute
			counted = 1
			earned += counted
		var row := {"tick":i,"wall_us":Time.get_ticks_usec()-start_us,"eligible_ns":sense._elapsed,
			"ms":state.instant,"minute":minute,"pose":shell.placement._actor.global_position,
			"before":previous_motion,"after":after,"near":sense.relevance._near.keys(),"rolls":rolls,
			"draws":core.randomness.snapshot().sources["npc-perception"].logical_count,
			"accepted":counted,"delta":current-raw,"raw":current,"cursor":state.cursor}
		observations.timeline.append(row)
		check("one award per newly credited minute "+str(i),[counted,state.cursor,true,true],
			[current-raw,sense._practice_cursor,sense._practice_pending.is_empty(),core.actors._perception_pending.is_empty()])
		if not rolls.is_empty(): check("cursor follows roll "+str(i),row.minute+1,state.cursor)
		raw = current
	if i == 1: check("first observation before MOVE",["none",0.0],[previous_motion.gait,previous_motion.fraction])
	if i == 300:
		check("walking into closed door is stationary",[true,"walk",0.0,1],[core.sensing.relevance.stealth_active(rat),previous_motion.gait,previous_motion.fraction,earned])
		check("rat still prevents sleep","threat",core.rest.query("timed").get("reason"))
	if i == 600:
		check("new Walk follows the sampled Sneak",true,previous_motion.gait == "sneak" and previous_motion.fraction > 0 and previous_motion.fraction < 0.5 and after.gait == "walk" and after.fraction > 0.5 and rolls.has(rat))
	if i == 1200: check("stationary without Sneak still rolls",["walk",0.0,true],[previous_motion.gait,previous_motion.fraction,rolls.has(rat)])
	previous_motion = after

func pause_course() -> void:
	var before := practice_state()
	var elapsed: int = core.sensing._elapsed
	var draws: int = core.randomness.snapshot().sources["npc-perception"].logical_count
	var stamp := Time.get_ticks_usec()
	shell.pause()
	shell.render()
	for i in 30:
		core.sensing.projection(scope,rat)
		await frames(1)
	observations.pause_us = Time.get_ticks_usec()-stamp
	check("paused reads leave both clocks, draws and practice alone",[before,elapsed,draws,false],
		[practice_state(),core.sensing._elapsed,core.randomness.snapshot().sources["npc-perception"].logical_count,core.gates.simulation()])
	select_control("Resume")

func face(yaw: float) -> void:
	shell.view.place_facing(scope,{"version":1,"yaw":yaw,"pitch":0.0})

func encounter() -> void:
	if not characterize(): return
	rat = observations.markers["placement-00001/record-00117"]
	check("stock living rat and clean practice",["dungeon-rat",0],[observations.residents[rat][0],practice_state().raw])
	observations.timeline = []
	var duration := 3900 if stage == "stealth-sleep" else 1500
	if stage == "stealth-sleep":
		core.saves.terminal.connect(func(r: Dictionary): terminals.append(r.duplicate(true)))
	raw = practice_state().raw
	observations.banked = raw
	previous_motion = motion()
	shell.focus_changed(true)
	await frames(3)
	start_us = Time.get_ticks_usec()
	play_doors.set_physics_process(true)
	host.set_physics_process(true)
	key(KEY_ALT,true)
	key(KEY_W,true)
	var east := false
	var north := false
	for i in range(1,duration+1):
		await frames(1)
		if not core.gates.simulation() or not core.snapshot().ready:
			check("course remains playable",true,false)
			break
		sample(i)
		var pos: Vector3 = shell.placement._actor.global_position
		if i == 60:
			check("moving Sneak without observers",[true,0,0],[previous_motion.gait == "sneak" and previous_motion.fraction > 0 and previous_motion.fraction < 0.5,assigned.size(),earned])
			key(KEY_ALT,false)
			key(KEY_SHIFT,true)
		if not east and pos.z >= -19.26:
			face(90)
			east = true
		if i == 290: key(KEY_SHIFT,false)
		if i == 302: key(KEY_W,false)
		if i == 360:
			await pause_course()
		if i == 420:
			face(-90)
			key(KEY_W,true)
		if i == 456: key(KEY_W,false)
		if i == 580:
			face(90)
			key(KEY_ALT,true)
			key(KEY_W,true)
		if i == 599: key(KEY_ALT,false)
		if i == 606: key(KEY_W,false)
		if i == duration-290:
			face(-90)
			key(KEY_SHIFT,true)
			key(KEY_W,true)
		if i > duration-290 and not north and pos.x <= 12.85:
			face(0)
			north = true
		if north and pos.z <= -37.9:
			key(KEY_W,false)
			key(KEY_SHIFT,false)
	host.set_physics_process(false)
	play_doors.set_physics_process(false)
	observations.wall_us = Time.get_ticks_usec()-start_us
	observations.before_sleep = practice_state()
	check("settled ordinary intervals",[duration*16666667,duration*200],[core.sensing._elapsed,practice_state().instant-observations.character.start.instant])
	check("back in the safe cave",true,shell.placement._actor.global_position.z < -37.8 and not core.sensing.relevance.stealth_active(rat))
	check("one real credit per covered even window",7 if stage == "stealth-sleep" else 3,earned)
	if stage == "stealth-sleep": check("exactly enough before Rest",required,practice_state().raw)
	check("real hidden observer trains before rest",true,assigned.has(rat) and earned > 0)
	check("no permanent point or popup from practice",[10,{},false],[player_record.skills.stealth,shell.gameplay_hud._pending_skills,practice_state().recent])
	if earned == 0: return
	await sleep_and_check()

func press_key(code: Key) -> void:
	key(code,true)
	await tick(1,STEP)
	key(code,false)
	await tick(1,STEP)

func sleep_and_check() -> void:
	var before := practice_state()
	var gain := int(before.raw >= required)
	await press_key(KEY_R)
	var view: Control = shell.rest_view
	check("safe Rest opens",true,view.active() and not view._admission_only)
	if not view.active() or view._admission_only:
		observations.blocked = view.feedback
		if view.active(): view.close()
		return
	await press_key(KEY_F)
	check("timed sleep duration",true,view.prompt)
	if not view.prompt: return
	view._edit.text = "6"
	view.submit()
	for i in 1800:
		if not core.rest.active(): break
		await tick(1,STEP)
	await frames(3)
	var wake := practice_state()
	var hud: Control = shell.gameplay_hud
	observations.rest = core.rest.projection()
	observations.wake = wake
	check("six hours plus prior play",[21600000,wake.instant,before.cursor],[wake.instant-before.instant,wake.check,wake.cursor])
	check("consume only qualification and cover notice",[before.permanent+gain,0 if gain else before.raw,bool(gain),bool(gain)],
		[wake.permanent,wake.raw,wake.recent,hud._pending_skills.has("stealth")])
	if core.rest.active(): return
	var first := []
	var observe := func():
		if first.is_empty() and hud.visible and not hud.canvas.model.get("vitals_only",true):
			first.append(hud.canvas.model.routine_rows.duplicate())
	if DisplayServer.get_name() != "headless": RenderingServer.frame_pre_draw.connect(observe)
	await press_key(KEY_ENTER)
	await frames(4)
	if DisplayServer.get_name() != "headless":
		RenderingServer.frame_pre_draw.disconnect(observe)
		check("first drawable frame",true,first.size() == 1 and first[0].count(NOTICE) == gain)
		if gain: await capture(host,"stealth-gain")
	observations.notices = hud.canvas.model.routine_rows.duplicate()
	check("one line only for an actual point",[false,gain,{}],[view.active(),observations.notices.count(NOTICE),hud._pending_skills])
	if stage == "stealth-sleep" and gain:
		var identity := await save_named("After Stealth gain")
		check("settled gain saved",true,not identity.is_empty())
		if not identity.is_empty():
			write(sandbox.path_join("population-expected.json"),Bundle.json_bytes({"identity":identity,"state":practice_state()}).get_string_from_utf8())
		close_picker()

func load_stealth() -> void:
	var decoded: Dictionary = Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("population-expected.json")))
	check("after sleep writer",true,decoded.ok)
	if not decoded.ok: return
	await load_slot(decoded.value.identity)
	check("after sleep restored",true,core.snapshot().ready)
	if not core.snapshot().ready: return
	scope = core.snapshot().session
	if not characterize(): return
	check("saved point, mark and clocks",true,Equal.equal_input(decoded.value.state,practice_state()) and practice_state().recent)
	close_picker()
	await tick(3,STEP)
	var hud: Control = shell.gameplay_hud
	check("no replay after loading",[11,0,{},false,practice_state().cursor],
		[practice_state().permanent,practice_state().raw,hud._pending_skills,NOTICE in hud.canvas.model.routine_rows,core.sensing._practice_cursor])
	await press_key(KEY_N)
	var sheet: Control = shell.character_view
	check("ordinary sheet after load",true,sheet.active())
	if sheet.active():
		var group := "miscellaneous"
		for tier: String in sheet.model.facts.groups:
			if "stealth" in sheet.model.facts.groups[tier]: group = tier
		sheet.buttons[group].pressed.emit()
		await frames(3)
		var marked := false
		for row: Button in sheet._popup_buttons:
			if row.get_child(0).text == "Stealth":
				marked = row.get_child(1).text == "11%" and row.get_child(0).get_theme_color("font_color") == Color("b2cfff")
		check("recent live skill without counters",true,marked and not sheet.model.facts.has("practice"))
		if DisplayServer.get_name() != "headless": await capture(host,"stealth-recent")
		await press_key(KEY_ESCAPE)
		await press_key(KEY_ESCAPE)
		check("sheet exit releases mark without changing the point",[false,false,11],[sheet.active(),practice_state().recent,practice_state().permanent])
	await return_title()
