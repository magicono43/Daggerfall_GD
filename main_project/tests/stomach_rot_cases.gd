extends RefCounted
## AA. Only the exposure, level, approach to midnight and two endpoint
## draws are staged. Observe detached CHAR results, never write the pools.
const Illness = preload("res://tests/status_illness.gd")
const ROT = Illness.ROT
const DAY = Illness.DAY
const HOLD := "controlled-status-observation"
const MOD := "review.stomach-rot"
const SAVE := "rot-expected.json"
var core: RefCounted
var losses := []
var notices := 0
var hold := 0

func now() -> int:
	return core.calendar.query().timestamp

func draws() -> int:
	return core.randomness.snapshot().sources["magic-conditions"].logical_count

func pools() -> Dictionary:
	return core.actors.vital_projection(core.gates.session,core.player_actor)

func receipts() -> Dictionary:
	return core.actors._actors[core.player_actor].record.get("vitals",{}).get("receipts",{}).get("magic-condition",{})

func observe(result: Dictionary) -> void:
	if result.actor != core.player_actor or result.caller != "magic-condition": return
	if result.attribution.cause != "disease" or result.attribution.component != ROT: return
	losses.append({"at":str(now()),"before":result.before,"after":result.after,"maximum":result.maximum,
		"requested":result.requested,"applied":result.applied,"source":result.attribution.source,
		"pool":result.pool,"action":result.action,"shield":result.has("shield"),"draws":draws()})

func symptom(event: Dictionary) -> void:
	if event.actor == core.player_actor and event.family == "disease": notices += 1

func watch(t) -> void:
	core = t.core
	t.observations.daily = losses
	core.actors.vital_committed.connect(observe)
	core.conditions.symptom.connect(symptom)

func finish(t) -> void:
	core.actors.vital_committed.disconnect(observe)
	core.conditions.symptom.disconnect(symptom)
	if hold: core.gates.release(hold,HOLD)
	if core.snapshot().ready: await t.return_title()

func daily(t, index: int, deadline: int, before: int, maximum: int, count: int, amount := 0) -> int:
	t.check("day committed "+str(deadline),true,index < losses.size())
	if index >= losses.size(): return -1
	var r: Dictionary = losses[index]
	if amount == 0:
		amount = r.requested
		t.check("inclusive stock roll",true,amount >= 1 and amount <= 5)
	t.check("unshielded CHAR result "+str(deadline),
		[str(deadline),before,before-amount,maximum,amount,amount,core.player_actor,"health","damage",false,count],
		[r.at,r.before,r.after,r.maximum,r.requested,r.applied,r.source,r.pool,r.action,r.shield,r.draws])
	return before-amount

func settled(t, sequence: int, due: int, health: int, maximum: int, events: int, rolls: int) -> void:
	var states: Dictionary = core.conditions._states.get(core.player_actor,{})
	var r: Dictionary = states.values().front() if states.size()==1 else {}
	var v := pools()
	t.check("current course "+str(sequence),[ROT,"active","identified",sequence,-1,due,0],
		[r.get("profile"),r.get("state"),r.get("knowledge"),r.get("sequence"),r.get("remaining"),r.get("next_ms"),r.get("next_fraction")])
	t.check("settled projection and counts",[health,maximum,events,events,rolls,2],
		[v.current.health,v.maximum.health,losses.size(),notices,draws(),core.actors.magic_context(core.gates.session,core.player_actor,[]).level])
	t.check("released MAGIC TIME CHAR",true,core.conditions.capture_ready() and core.timed_effects.calendar_facade.capture_ready()
		and receipts().is_empty() and not core.calendar.pending() and not core.gates.blocked("save"))

func views(t, identified: bool) -> void:
	var label := "identified" if identified else "hidden"
	var before: Array = [t.facts(),core.randomness.snapshot(),core.conditions.persistence.capture_state()]
	await t.press(KEY_I)
	var view: Control = t.shell.vitals_view
	var v := pools()
	var lines := []
	for child in view._details.get_children(): lines.append(child.text)
	t.observations[label] = lines
	t.check("I opens "+label,true,t.shell.windows.top().get("window")=="vitals_details" and view._details_scroll.is_visible_in_tree())
	var exact := ["Health  %d / %d" % [v.current.health,v.maximum.health],
		"Fatigue  %s / %s" % [String.num(v.current.fatigue/64.0,6).trim_suffix(".0"),String.num(v.maximum.fatigue/64.0,6).trim_suffix(".0")],
		"Magicka  %d / %d" % [v.current.magicka,v.maximum.magicka]]
	t.check("I exact pools "+label,exact,lines.slice(0,3))
	t.check("I diagnosis "+label,identified,lines.has("Stomach Rot"))
	t.check("no compact icon "+label,true,view._order.is_empty())
	await t.shot("rot-"+label+"-vitals")
	await t.press(KEY_ESCAPE)
	await Illness.inspect(t,Illness.TEXT if identified else "You are healthy.",label)
	await t.press(KEY_ESCAPE)
	t.check("pause returns no time",true,t.shell.windows.top().get("window")=="pause" and not core.gates.simulation())
	await t.press(KEY_ESCAPE)
	t.check("views read only "+label,before,[t.facts(),core.randomness.snapshot(),core.conditions.persistence.capture_state()])
	t.check("back to play "+label,true,t.shell.windows.top().is_empty() and core.gates.gameplay_input())

func loiter(t, day: int) -> bool:
	var view: Control = t.shell.rest_view
	await t.press(KEY_R)
	t.check("R opens Rest",true,view.active())
	if not view.active(): return false
	await t.press(KEY_L)
	t.check("L selects Loiter",true,view.prompt and view._edit.has_focus())
	if not view.prompt: return false
	var typed := InputEventKey.new()
	typed.physical_keycode = KEY_1
	typed.keycode = KEY_1
	typed.unicode = 49
	for down in [true,false]:
		typed.pressed = down
		t.host.get_viewport().push_input(typed)
		await t.frames(2)
	t.check("one hour typed","1",view._edit.text)
	var start := now()
	await t.press(KEY_ENTER)
	for i in 300:
		if not core.rest.active() or core.rest.projection().phase=="failed": break
		await t.frames(1)
	var p: Dictionary = core.rest.projection()
	t.observations.loiter = p
	t.check("Loiter interrupted at midnight",["loiter","interrupted","restricted",true,start,day,day-start,0],
		[p.get("mode"),p.get("terminal"),p.get("reason"),p.get("settled"),p.get("start"),p.get("endpoint"),p.get("elapsed_ms"),p.get("recovered_hours")])
	if not p.get("settled",false): return false
	t.check("notice on actual loss",true,t.shell.gameplay_hud.notices.rows().has("You feel somewhat bad."))
	await t.shot("rot-interruption")
	await t.press(KEY_ENTER)
	t.check("dismiss returns control",true,t.shell.windows.top().is_empty() and core.gates.gameplay_input() and core.gates.simulation() and core.rest.projection().is_empty())
	await t.shot("rot-return")
	return t.result().ok

func run(t) -> void:
	watch(t)
	await course(t)
	await finish(t)

# Stage only the earned claim before opening the sheet. Native CHAR checks that
# claimed levels have actual health growth. Confirm through the reward owner.
func level_two(t) -> bool:
	var progress: Dictionary = core.actors._actors[core.player_actor].record.progression
	progress.earned_target = 2
	progress.pending.append({"kind":"level","level":2})
	var view: Control = t.shell.character_view
	await t.press(KEY_N)
	var reward: RefCounted = view.progression
	t.check("pending claim opens",true,reward.inline_active())
	if not reward.inline_active():
		t.observations.level = core.actors.rewards.safety(core.gates.session,view.layer)
		t.observations.holds = core.gates._holds.duplicate(true)
		return false
	for i in reward.allocation.pool: reward.change("spend","luck")
	view.buttons.exit.pressed.emit()
	t.check("level two with real growth",true,not view.active() and core.actors.magic_context(core.gates.session,core.player_actor,[]).level==2)
	return t.result().ok

func course(t) -> void:
	var actor: String = core.player_actor
	var scope: String = core.gates.session
	var stock: bool = t.stage=="rot-writer"
	var amount := 0 if stock else (6 if t.stage=="rot-package" else 7)
	if not stock: winner(t,amount)
	t.check("level one",1,core.actors.magic_context(scope,actor,[]).level)
	if not Illness.expose(t,ROT,"ineligible"): return
	t.check("no level one illness",false,core.conditions._states.has(actor))
	if not await level_two(t): return
	var day := (now()/DAY+1)*DAY
	if not Illness.advance(t,day-300000): return
	var v := pools()
	t.observations.initial = {"at":str(now()),"current":v.current,"maximum":v.maximum,"draws":draws()}
	t.check("room for daily damage",true,v.current.health>16)
	if not Illness.expose(t,ROT): return
	var row: Dictionary = core.conditions._states[actor].values().front()
	t.check("next shared midnight",[ROT,"waiting","hidden",0,day,0],[row.profile,row.state,row.knowledge,row.sequence,row.next_ms,row.next_fraction])
	var waiting: Dictionary = core.conditions.persistence.capture_state()
	if not Illness.advance(t,day-120000) or not Illness.expose(t,ROT,"redundant"): return
	t.check("unchanged incubation",waiting,core.conditions.persistence.capture_state())
	t.check("silent, no loss or draw",[v.current,v.maximum,0,0,0],[pools().current,pools().maximum,losses.size(),notices,draws()])
	if not t.result().ok: return
	if stock:
		hold = core.gates.acquire(HOLD,scope,["simulation"])
		await views(t,false)
		core.gates.release(hold,HOLD)
		hold = 0
		if not t.result().ok or not await loiter(t,day): return
	elif not Illness.advance(t,day): return
	var hp := daily(t,0,day,v.current.health,v.maximum.health,int(stock),amount)
	settled(t,1,day+DAY,hp,v.maximum.health,1,int(stock))
	var current: Dictionary = v.current.duplicate()
	current.health = hp
	t.check("only current HP changed",[current,v.maximum],[pools().current,pools().maximum])
	t.check("no attribute sources",true,core.timed_effects.attribute_damage._states.get(actor,{}).is_empty())
	var active: Dictionary = core.conditions.persistence.capture_state()
	if not Illness.expose(t,ROT,"redundant"): return
	t.check("same active course and source",active,core.conditions.persistence.capture_state())
	if not t.result().ok: return
	if stock:
		hold = core.gates.acquire(HOLD,scope,["simulation"])
		await views(t,true)
		core.gates.release(hold,HOLD)
		hold = 0
	if t.stage=="rot-loose":
		await incompatible(t)
		return
	if not Illness.advance(t,day+DAY-1000): return
	settled(t,1,day+DAY,hp,v.maximum.health,1,int(stock))
	if not t.result().ok: return
	core.saves.terminal.connect(t._record_save_terminal)
	var slot: Dictionary = await t.save_named("Stomach Rot")
	t.check("native save committed",false,slot.is_empty())
	if slot.is_empty(): return
	var expected := {"identity":slot,"conditions":active,"hp":hp,"maximum":v.maximum.health,"due":str(day+DAY)}
	t.write(t.sandbox.path_join(SAVE),t.Bundle.json_bytes(expected).get_string_from_utf8())

func pause_on_load(_before: Dictionary, state: Dictionary, _reason: String) -> void:
	if state.ready and not hold: hold = core.gates.acquire(HOLD,state.session,["simulation"])

func read_save(t) -> void:
	watch(t)
	var decoded: Dictionary = t.Plain.new().decode(FileAccess.get_file_as_bytes(t.sandbox.path_join(SAVE)))
	t.check("writer facts",true,decoded.ok)
	if decoded.ok:
		core.state_changed.connect(pause_on_load)
		await t.load_slot(decoded.value.identity)
		core.state_changed.disconnect(pause_on_load)
		t.check("cold reconstruction ready",true,core.snapshot().ready and hold != 0)
		if core.snapshot().ready: await resume_play(t,decoded.value)
	await finish(t)
	# With a saved classic path, startup can publish before the next fixture
	# callback. Stage the loose input for that restart after retiring play.
	if t.stage=="rot-compatible" and t.result().ok:
		t.write(t.host.controller.mods.root.path_join("Overrides/rot.json"),patch([7,7]))

func resume_play(t, saved: Dictionary) -> void:
	var day := int(saved.due)
	var stock: bool = t.stage=="rot-reader"
	if not stock: winner(t,6)
	t.check("no replay on load",saved.conditions,core.conditions.persistence.capture_state())
	t.check("one second to next day",1000,day-now())
	t.check("restored diagnosis",Illness.TEXT,core.status_info.query("en").health)
	settled(t,1,day,saved.hp,saved.maximum,0,0)
	if not t.result().ok: return
	t.shell.focus_changed(true)
	core.gates.release(hold,HOLD)
	hold = 0
	for i in 120:
		await t.frames(1)
		if now() >= day and not core.calendar.pending(): break
	t.check("ordinary simulation crossed day",true,now()>=day)
	var hp := daily(t,0,day,saved.hp,saved.maximum,int(stock),0 if stock else 6)
	settled(t,2,day+DAY,hp,saved.maximum,1,int(stock))
	if not stock or not t.result().ok: return

	# Two more midnights in one TIME request. Interrupt the first after
	# CHAR committed, before acknowledgement, knowledge and notification.
	var dice := preload("res://tests/ph_weapon_poison.gd").Fixed.new()
	dice.values = [0,4]
	var streams: Dictionary = core.randomness._active.sources
	var original: RefCounted = streams["magic-conditions"]
	streams["magic-conditions"] = dice
	core.conditions.faults.after_intake = true
	var interrupted := func(outcome: Dictionary):
		t.observations.interrupted = outcome
		t.check("uncertain committed loss",[day+DAY,hp-1,2,1,1,1],[now(),pools().current.health,losses.size(),notices,draws(),receipts().size()])
		t.check("capture blocked",true,not core.conditions.capture_ready() and core.gates.blocked("save") and not core.timed_effects.calendar_facade.capture_ready()
			and not core.begin_save_capture(core.saves,core.gates.session).ok)
	var reached := Illness.advance(t,day+2*DAY+1,interrupted)
	streams["magic-conditions"] = original
	t.check("fault reached and settled",true,reached and t.observations.has("interrupted"))
	t.check("exact inclusive bounds, no extra save or reroll",[5,5],dice.bounds)
	if not reached: return
	hp = daily(t,1,day+DAY,hp,saved.maximum,1,1)
	hp = daily(t,2,day+2*DAY,hp,saved.maximum,2,5)
	settled(t,4,day+3*DAY,hp,saved.maximum,3,1)

# A patch replaces the entire nested value. Keep stock payload, cadence,
# eligibility, lifetime and localization identical across all preparations.
static func patch(bounds: Array) -> String:
	var profiles: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/condition_profiles.json"))
	for entry: Dictionary in profiles.entries:
		if entry.id != ROT: continue
		entry.value.value.tick_roll = bounds
		return JSON.stringify({"domain":"magic.conditions","path":"profiles","operation":"patch",
			"entries":[{"id":ROT,"value":{"value":entry.value.value}}]})
	return ""

static func install(t) -> void:
	var mods: RefCounted = t.host.controller.mods
	var package: Dictionary = t.manifest(MOD)
	package.capabilities = ["data.magic-conditions-v1"]
	package.content = ["rot.json"]
	t.write(mods.root.path_join("Mods/Rot/mod.json"),JSON.stringify(package))
	t.write(mods.root.path_join("Mods/Rot/rot.json"),patch([6,5]))
	mods.rescan()
	mods.edit(MOD,"toggle")

static func repair(t) -> void:
	var controller: RefCounted = t.host.controller
	var issues: Array = controller.prepared_content.get("issues",[])
	t.observations.rejection = issues
	t.check("reversed range rejected atomically",true,not controller.prepared_content.ok and controller.providers.definitions.content_ticket()<0)
	t.check("exact invalid provider",true,issues.size()==1 and issues[0].provider.provider==MOD and issues[0].provider.file=="rot.json"
		and issues[0].referring=="magic.conditions:profiles#"+ROT and issues[0].reason.contains("bounded ordinary condition lifecycle"))
	t.write(controller.mods.root.path_join("Mods/Rot/rot.json"),patch([6,6]))
	controller.mods.rescan()
	controller.check_content()

func winner(t, amount: int) -> void:
	var registry: RefCounted = core.magic.definitions
	var record: Dictionary = registry.query("magic.conditions","profiles",ROT).record
	var provider := MOD if amount==6 else "@loose"
	t.observations.provider = record.fields.value
	var order: Array = record.contributors.map(func(source): return source.provider)
	t.check("shipped, installed, then optional loose",["@shipped/magic-conditions-v1",MOD]+(["@loose"] if amount==7 else []),order)
	var bounds: Array = t.Plain.normalize(record.value.value.tick_roll)
	t.check("winner at DATA and MAGIC",[provider,provider,[amount,amount],[amount,amount]],
		[record.winner.provider,record.fields.value.provider,bounds,core.conditions.profile(ROT).value.tick_roll])
	var mods: RefCounted = t.host.controller.mods
	t.check("locked publication",true,mods.locked and not mods.rescan().ok and registry.preparation_gate().kind=="locked")

func incompatible(t) -> void:
	var saved: Dictionary = t.Plain.new().decode(FileAccess.get_file_as_bytes(t.sandbox.path_join(SAVE))).value
	var before: Dictionary = core.conditions.persistence.capture_state()
	var scope: String = core.gates.session
	var v := pools()
	var rejected: Dictionary = core.conditions.persistence.save_validate(saved.conditions)
	t.check("changed active profile rejected","Required current condition profile is absent or changed.",rejected.get("reason"))
	await t.load_slot(saved.identity)
	var outcome: Dictionary = core._receipts.get(core.last_intent.id,{}).get("result",{})
	t.check("native preflight rejects before replacement",["Failed","invalid_conditions_native"],[outcome.get("kind"),outcome.get("failure_kind")])
	t.check("live game preserved",true,core.snapshot().ready and core.gates.session==scope and before==core.conditions.persistence.capture_state()
		and v.current==pools().current and v.maximum==pools().maximum and draws()==0 and losses.size()==1 and notices==1)
