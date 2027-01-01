extends RefCounted
## Controlled level and accepted exposure, then production MAGIC and TIME.
## The English oracle is independent of the live Status and RSC readers.
const ROT := "disease-stomach-rot"
const TEXT := "You have contracted Stomach Rot.\nIt is a permanent condition, unless\nyou are cured, characterized by a\nslight daily drop in health."
const DAY := 86400000

static func expose(t, profile: String) -> bool:
	var owner: RefCounted = t.core.conditions
	var effect := "inflict-"+profile
	var read: Dictionary = owner.model(effect)
	t.check("stock exposure "+profile,true,read.ok and owner.capture_ready() and read.value.candidates.front().profile == profile)
	if not read.ok or not owner.capture_ready(): return false
	var actor: String = t.core.player_actor
	var op := "status-"+profile
	# Like save_cost_cases.infect, supply the accepted source. Start at
	# selection so actual level, susceptibility and onset rules all run.
	var source := {"kind":"spell","caster":actor,"spell":"starter-"+effect,"cast":op,"effect":effect}
	owner._application = {"actor":actor,"operation":op,"source":source,"phase":"select","model":read.value}
	owner._busy = true
	var result: Dictionary = owner._apply()
	owner._busy = false
	t.observations[profile] = result
	var accepted: bool = result.get("accepted",false) and owner.release(op).ok
	t.check("eligible and applied "+profile,true,accepted)
	return accepted

static func advance(t, target: int) -> bool:
	var calendar: RefCounted = t.core.calendar
	var clock := preload("res://tests/magic_conditions_cases.gd").CourseClock.new()
	clock.request = {"session":t.core.gates.session,"owner":"condition-course","operation":"status-"+str(target),"reason":"condition-course","duration_ms":target-int(calendar.query().timestamp)}
	calendar._activities["condition-course"] = weakref(clock)
	var outcome: Dictionary = calendar.activity(clock,clock.request)
	for i in 200:
		if not outcome.ok or not calendar.pending(): break
		outcome = calendar.continue_pending(clock,calendar.scheduler.ticket())
	if outcome.ok and not calendar.pending(): outcome = calendar.release_activity(clock,clock.request)
	calendar._activities.erase("condition-course")
	var reached: bool = outcome.ok and int(calendar.query().timestamp) == target
	t.check("settled calendar "+str(target),true,reached)
	if not reached: t.observations.calendar_failure = outcome
	return reached

static func inspect(t, expected: String, label: String) -> void:
	var before: Array = [t.facts(),t.core.conditions.persistence.capture_state(),t.core.randomness.snapshot()]
	await t.press(KEY_H)
	await t.messages(label,expected,KEY_H,label)
	if not t.shell.windows.top().is_empty(): return
	await t.press(KEY_N)
	var sheet: Control = t.shell.character_view
	t.check("sheet opens "+label,true,sheet.active() and sheet.buttons.has("health"))
	if not sheet.active() or not sheet.buttons.has("health"): return
	sheet.buttons.health.grab_focus()
	await t.press(KEY_ENTER)
	t.check("sheet Health popup "+label,true,is_instance_valid(sheet._scroll))
	if is_instance_valid(sheet._scroll):
		t.check("sheet Health only "+label,expected,sheet._scroll.get_child(0).get_child(0).text)
		await t.shot(label+"-sheet")
		await t.press(KEY_ESCAPE)
		t.check("Health returns to sheet",true,sheet.active() and not t.shell.status_view.active())
	await t.press(KEY_ESCAPE)
	t.check("read-only "+label,before,[t.facts(),t.core.conditions.persistence.capture_state(),t.core.randomness.snapshot()])

static func run(t, hold: int) -> void:
	var c: RefCounted = t.core
	var actor: String = c.player_actor
	var scope: String = c.snapshot().session
	var progression: Dictionary = c.actors._actors[actor].record.progression
	progression.actual_level = 2
	progression.earned_target = 2
	t.check("eligible created player",2,c.actors.magic_context(scope,actor,[]).level)
	t.check("independent RSC 103",preload("res://tests/disease_profile_cases.gd").STATUS[103][2],TEXT.sha256_text())
	if not expose(t,ROT): return
	var row: Dictionary = c.conditions._states[actor].values().front()
	var day := (int(c.calendar.query().timestamp)/DAY+1)*DAY
	t.check("incubation",["waiting","hidden",day],[row.state,row.knowledge,row.next_ms])
	await inspect(t,"You are healthy.","hidden")
	c.gates.release(hold,"controlled-status-observation")
	if not advance(t,day): return
	hold = c.gates.acquire("controlled-status-observation",scope,["simulation"])
	row = c.conditions._states[actor][row.id]
	t.check("first eligible day",["active","identified",1],[row.state,row.knowledge,row.sequence])
	await inspect(t,TEXT,"identified")
	c.gates.release(hold,"controlled-status-observation")
	var grant: Dictionary = c.magic.learn(c.provider,scope,{"spell":"starter-light","source":"status-course","protected":false})
	t.check("learn Light",true,grant.ok)
	if grant.ok and await t.cast_light(2):
		hold = c.gates.acquire("controlled-status-observation",scope,["simulation"])
		await inspect(t,TEXT,"mixed")
		await t.press(KEY_I)
		t.check("separate mixed details",true,t.shell.windows.top().get("window") == "vitals_details" and t.shell.vitals_view._details.get_child_count() >= 8)
		await t.shot("mixed-details")
		await t.press(KEY_ESCAPE)
		await t.shot("mixed-return")
		c.gates.release(hold,"controlled-status-observation")
	if expose(t,"poison-nux-vomica"):
		var poison: Dictionary = c.conditions._states[actor].values().back()
		var due := int(poison.next_ms)+int(poison.next_fraction > 0)
		if advance(t,due):
			t.check("partial poison knowledge","symptomatic",c.conditions._states[actor][poison.id].knowledge)
			hold = c.gates.acquire("controlled-status-observation",scope,["simulation"])
			await inspect(t,TEXT+"\n\nPoison symptoms: You feel unwell. Treatment may be needed.","poison")
			c.gates.release(hold,"controlled-status-observation")
	await t.return_title()
