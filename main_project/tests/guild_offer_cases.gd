extends "res://tests/quest_play_cases.gd"
const MAGES := "packs/dfu#faction-40"
const WARD := "packs/dfu#ward-round"
const CHALK := "packs/dfu#blue-chalk"
const DRAFT := "packs/dfu#cold-draft"
var visit: RefCounted
var course: RefCounted
var timings := {}

class RejectDisplay extends "res://scripts/quest/message_delivery.gd":
	func _open(_presentation: Dictionary, _replacing := "", _packet := {}) -> bool:
		return false

func begin(h, caller) -> void:
	c = h.core
	runtime = c.quests
	session = c.gates.session
	course = caller
	visit = c.placed_people.guild
	runtime.rewards.probe = {"calls":[]}
	h.observations.reward_probe = runtime.rewards.probe
	runtime.guild.probe = {"calls":0,"draws":[]}
	h.observations.offer_probe = runtime.guild.probe
	h.observations.offer_times = timings
	c.diagnostic.connect(func(reason): h.observations.guild_diagnostic = reason)

func timed(h,k: Key,tag: String,kind: String) -> bool:
	var start := Time.get_ticks_usec()
	var bytes := OS.get_static_memory_usage()
	await _key(h,k)
	if not await _wait(h,kind): return false
	timings[tag] = [Time.get_ticks_usec()-start,OS.get_static_memory_usage()-bytes]
	return true

func decline(h,caller,member: bool) -> bool:
	begin(h,caller)
	var claim: Dictionary = visit.claim.duplicate(true)
	var art: RefCounted = h.host.controller.providers.creation_art
	var clicks: int = art.click_submissions
	if h.rendered: await h.capture(h.host,"job-menu")
	h.key(KEY_G,true)
	await h.frames(2)
	h.check("G press cue before release",true,visit.stage=="menu" and (not h.rendered or art.click_submissions==clicks+1))
	h.key(KEY_G,false)
	if not await _wait(h,"quest-response"): return false
	var o: Dictionary = runtime.social.offers.values()[0]
	h.observations.offered = o.duplicate(true)
	h.check("one distinct draw",true,runtime.guild.probe.draws.size()==1 and runtime.guild.probe.draws[0][0]==([WARD] if member else [CHALK,DRAFT]))
	h.check("guild job before Yes",true,runtime._serial==0 and not runtime.start(c.provider,o.input).ok and runtime.capture_blocked() and not h.shell.dungeon_message._scroll.get_child(0).text.contains("prevents saving"))
	if h.rendered: await h.capture(h.host,"job-offer")
	await _key(h,KEY_N)
	if not await _wait(h,"information"): return false
	h.check("refusal 1001",true,runtime.messages.pending[runtime.messages.active].message.scope.message=="1001")
	if h.rendered: await h.capture(h.host,"job-refusal")
	if not await course.press(h,KEY_ENTER,"menu"): return false
	h.check("reused visit and released refusal",true,visit.claim==claim and not runtime.capture_blocked() and not visit.benefits().enter(visit).ok and h.shell.dungeon_message.answers.cancel.has_focus())
	return await course.press(h,KEY_E,"")

func outsider(h,caller) -> void:
	c = h.core
	session = c.gates.session
	h.check("no membership before work",true,caller.m.members.is_empty() and not c.quests.capture_blocked())
	var time: int = c.calendar.query().timestamp%86400000
	if time/3600000!=12:
		if not caller._advance(h,(129600000-time)%86400000,"noon"): return
		await h.frames(6)
	var before := possessions()
	h.observations.hour = c.calendar.query().timestamp%86400000
	h.check("noon",12,h.observations.hour/3600000)
	if not h.result().ok or not await caller.open_menu(h): return
	if not await decline(h,caller,false): return
	h.check("decline paid nothing",before,possessions())
	h.check("observer bound",true,runtime.observe(c.provider,session,self))
	if not h.result().ok: return
	await _preference(h,"guild_picker")
	if h.result().ok: await pick_and_finish(h)

func exercise(h,caller) -> void:
	begin(h,caller)
	if FileAccess.file_exists(h.sandbox.path_join("pre-job")):
		await Payload.pre_job(h,possessions())
		return
	var m: RefCounted = course.m
	var row: Dictionary = c.placed_people.live.rows["record-00230"]
	h.check("observer bound",true,runtime.observe(c.provider,session,self))
	if not await course.open_menu(h,"refilled") or not await course.press(h,KEY_ENTER,"menu"): return
	if not await timed(h,KEY_G,"first","quest-response"): return
	var o: Dictionary = runtime.social.offers.values()[0]
	h.check("rank two member",true,o.input.guild.earned==2 and o.input.definition==WARD and o.input.guild.speaker!=MAGES and o.input.faction==MAGES)
	var input: Dictionary = o.input
	var control: Callable = h.shell.dungeon_message.resolve
	var token: String = h.shell.windows.top().id
	m._commit(m.qualify(session,MAGES),1,"demoted")
	await _key(h,KEY_Y)
	if not await _wait(h,"information"): return
	h.check("rank changed",true,runtime._serial==0 and runtime._instances.is_empty() and runtime._history.is_empty() and not control.call({"prompt":token,"response":"yes"}).ok)
	await _key(h,KEY_ENTER)
	if not h.result().ok: return
	for fault in ["provider","reservation","set","queued"]:
		if not await course.open_menu(h): return
		if not await timed(h,KEY_G,fault,"quest-response"): return
		if fault=="queued":
			h.key(KEY_Y,true)
			h.key(KEY_Y,false)
			h.shell.pause()
			h.shell.render()
			await h.frames(5)
			h.check("waiting for play",true,runtime._pending.size()==1 and runtime._serial==0)
			m._commit(m.qualify(session,MAGES),-1,"resigned")
			if not h.select_control("Resume"): return
		else:
			if fault=="provider": c.placed_people.changed(row)
			elif fault=="set":
				h.check("controlled set",true,m.bind([{"owner":"MAGIC","provider":course,"lifetime":"session","ready":true,"membership_set":true}]))
				course.switch_set("vampire")
			else:
				if c.placed_people._consumer==null: c.placed_people.bind_participant(c.provider,session,runtime)
				h.check("grab reserved",true,c.placed_people.reserve(runtime,row.actor,"grab","test","observe"))
			await _key(h,KEY_Y)
		if not await _wait(h,"information"): return
		if fault=="reservation": c.placed_people.reserve(runtime,row.actor,"grab","test","release")
		if fault=="set":
			course.switch_set("ordinary")
			m._transform = null
		await _key(h,KEY_ENTER)
		h.check("no leaks "+fault,true,not runtime.capture_blocked() and not visit.opened() and notifications.is_empty() and runtime._serial==0 and c.placed_people.reservations.is_empty())
		if not h.result().ok: return
	h.check("former member",true,m.qualify(session,MAGES).earned==-1 and input.guild.member!=0)
	if not await course.open_menu(h): return
	if not await timed(h,KEY_G,"outsider","quest-response"): return
	h.check("fresh outsider draw",true,runtime.guild.probe.draws.back()[0]==[CHALK,DRAFT])
	var closed := Time.get_ticks_usec()
	await _key(h,KEY_ESCAPE)
	timings.teardown = Time.get_ticks_usec()-closed
	h.check("close spends opportunity",true,not runtime.capture_blocked() and not visit.opened())
	if not h.result().ok: return
	await _preference(h,"guild_picker")
	if h.result().ok: await _preference(h)
	if not h.result().ok: return
	await pick_and_finish(h)

func cold(h,caller) -> void:
	begin(h,caller)
	var settings: RefCounted = h.host.controller.settings
	for key in ["quest/mature","quest/guild_picker"]:
		h.check("fresh settings "+key,true,settings.effective[key] and settings.value(settings.persisted,key))
	if not await course.open_menu(h,"refilled") or not await course.press(h,KEY_ENTER,"menu"): return
	if not await course.press(h,KEY_G,"getting") or not await course.press(h,KEY_ENTER,"jobs"): return
	h.check("one member choice without a draw",true,visit.picker.ids==[WARD] and runtime.guild.probe.draws.is_empty())
	if not await course.press(h,KEY_ESCAPE,"menu") or not await course.press(h,KEY_E,""): return
	h.check("no job carried through save",false,runtime.capture_blocked())
	settings.apply({"quest/guild_picker":false},h.host._apply_npc_settings)
	if not await course.open_menu(h): return
	var original: RefCounted = runtime.messages
	runtime.messages = RejectDisplay.new(runtime)
	if not await course.press(h,KEY_G,"technical"): return
	runtime.messages = original
	var o: Dictionary = runtime.social.offers.values()[0]
	var settled := [o.id,o.sites.duplicate(true),o.message.duplicate(true)]
	var draws: Dictionary = c.randomness.snapshot()
	if not await course.press(h,KEY_ENTER,"") or not await course.open_menu(h): return
	await _key(h,KEY_G)
	if not await _wait(h,"quest-response"): return
	h.check("retry exact failed display",true,runtime.social.serial==1 and settled==[o.id,o.sites,o.message] and c.randomness.snapshot()==draws)
	await _key(h,KEY_ESCAPE)
	h.check("ordinary closed",false,runtime.capture_blocked())

func possessions(target := MAGES) -> Dictionary:
	var a = c.items
	var access: Dictionary = a.quest.inventory()
	if access.is_empty(): return {}
	var loadout: Dictionary = a.capacity.projection(access.player,access.context,access.container.id)
	var wallet: Dictionary = a.money.wallet(access.player,access.context,access.container.id)
	if not loadout.ok or not wallet.ok: return {}
	var result := {"gold":wallet.counts.get("gold",0),"standing":c.factions.standing(session,target).value,
		"weight":loadout.load,"capacity":loadout.capacity,"arrows":0,"ammunition":[],"daggers":[],"coins":[]}
	for unit in a.collections._records(access.container.id):
		if unit.profile=="dfu-item-131":
			result.arrows += unit.quantity
			result.ammunition.append({"id":unit.id,"quantity":unit.quantity,"revision":unit.revision,"condition":unit.condition,"material":unit.material})
		if unit.profile=="dfu-item-113": result.daggers.append(unit.id)
		if unit.profile=="gold": result.coins.append(unit)
	return result

func fill(h, free: int) -> void:
	var a = c.items
	var before := possessions()
	var access: Dictionary = a.quest.inventory()
	var coin: Dictionary = before.coins[0]
	coin.quantity += before.capacity-before.weight-free
	coin.revision += 1
	if not a._begin({}):
		h.check("fixture lock",true,false)
		return
	var result: Dictionary = a.quest._commit(access,{a._id_key(coin.id):coin},[],"fixture-ballast")
	a._end(result)
	h.check("exact coin ballast",true,result.ok and possessions().weight==before.capacity-free)

const Payload = preload("res://tests/quest_payload_cases.gd")

func pick_and_finish(h) -> void:
	var initial := possessions()
	h.check("real inventory",true,not initial.is_empty())
	if not h.result().ok: return
	var before: Dictionary = c.randomness.snapshot()
	if not await course.open_menu(h,"menu","jobs-menu"): return
	if h.rendered:
		await _mouse(h,h.shell.dungeon_message.answers.service.get_global_rect().get_center())
		if not await course.see(h,"getting","jobs-intro"): return
	elif not await course.press(h,KEY_G,"getting"): return
	if not await timed(h,KEY_ENTER,"list","quest-choice"): return
	var old: Callable = h.shell.dungeon_message.resolve
	var prompt: String = visit.prompt
	h.check("only eligible titles",true,visit.picker.ids==[CHALK,DRAFT] and visit.picker.labels==["Blue Chalk","A Cold Draft"])
	if h.rendered: await h.capture(h.host,"jobs-picker")
	if not await course.press(h,KEY_ESCAPE,"menu"): return
	if not await course.press(h,KEY_G,"getting") or not await course.press(h,KEY_ENTER,"jobs"): return
	h.check("stale picker",false,old.call({"prompt":prompt,"response":DRAFT}).ok)
	h.check("picker no draw",before,c.randomness.snapshot())
	if not h.result().ok: return
	if h.rendered:
		await _mouse(h,h.shell.dungeon_message.picker.buttons[0].get_global_rect().get_center())
	else: await _key(h,KEY_ENTER)
	if not await _wait(h,"quest-response"): return
	var decision: Control = h.shell.dungeon_message
	var callback: Callable = decision.resolve
	var token: String = decision.layer.id
	h.check("exact choice no activation",true,runtime.social.offers.values()[0].input.definition==CHALK and runtime._serial==0 and not runtime.taken(CHALK))
	if Payload.enabled(h):
		var pages: Array = runtime.messages.project(token,"en").pages
		h.check("no obsolete warning",false,pages.back().back()[0].contains("prevents saving"))
	if h.rendered: await h.capture(h.host,"jobs-decision")
	if not await timed(h,KEY_Y,"accept","information"): return
	h.observations.committed = runtime.view(1)
	h.check("commit before acknowledgment",true,runtime.taken(CHALK) and notifications==[[CHALK,1,"guild"]] and not callback.call({"prompt":token,"response":"yes"}).ok and runtime.social.offers.is_empty())
	if h.rendered: await h.capture(h.host,"jobs-accepted")
	await _key(h,KEY_ENTER)
	await h.frames(10)
	if not h.result().ok: return
	var image: Dictionary = runtime.snapshot()
	h.check("same session active",true,not image.is_empty() and runtime.restore(c.provider,session,image))
	var start := Time.get_ticks_usec()
	h.check("active requires a valid target",true,runtime.has_native_state() and not c.saves.capture(c.saves.save_request({})).ok)
	timings.preflight = Time.get_ticks_usec()-start
	await _key(h,KEY_K)
	if not await _journal(h): return
	h.check("objective",true,runtime.journal.view.visible_text.contains("chalk mark"))
	if h.rendered: await h.capture(h.host,"jobs-active")
	await _key(h,KEY_ESCAPE)
	if not await course.open_menu(h) or not await course.press(h,KEY_G,"occupied") or not await course.press(h,KEY_ENTER,"menu") or not await course.press(h,KEY_E,""): return
	var calls: int = runtime.guild.probe.calls
	start = Time.get_ticks_usec()
	await h.frames(20)
	timings.idle20 = Time.get_ticks_usec()-start
	h.check("no idle selection",calls,runtime.guild.probe.calls)
	h.check("preview and acceptance no reward",initial,possessions())
	var blocked: bool = course.mode=="rewards"
	if blocked: fill(h,12)
	if not h.result().ok: return
	var prior := possessions()
	h.observations.before_rewards = prior
	var ordinary = runtime.ports
	if blocked and Payload.enabled(h) and (not h.rendered or Payload.playing(h)):
		var port := LostGold.new(c)
		port.shell = ordinary.shell
		runtime.ports = port
	await cross_door(h)
	if runtime.ports is LostGold:
		h.check("lost committed tender",true,runtime.ports.dropped and runtime.ports.unsafe and runtime.recovery(1).get("kind")=="uncertain" and possessions().gold==prior.gold+12)
		if not h.result().ok: return
		await Payload.stage(h,"committed")
		if Payload.playing(h): return
		var lost_token: Dictionary = runtime.episodes.control(1)
		h.check("recover once",true,runtime.retry(c.provider,lost_token,"check") and not runtime.retry(c.provider,lost_token,"check"))
		await h.frames(18)
		runtime.ports = ordinary
	if not h.result().ok: return
	var after := possessions()
	h.observations.after_rewards = after
	h.observations.closing = runtime.view(1)
	h.observations.lines = runtime.rewards.public_lines
	h.check("credit issuer and ammo",true,after.gold==prior.gold+12 and after.standing==prior.standing+1 and after.arrows==prior.arrows+6)
	h.check("nonmember unchanged",true,course.m.qualify(session,MAGES).earned==-1)
	if not h.result().ok: return
	if blocked: await partial(h,prior,after)
	elif h.rendered: await h.capture(h.host,"reward-hud")
	if not h.result().ok: return
	released(h,1)
	var final := possessions()
	h.observations.settled = final
	if blocked and Payload.enabled(h):
		await Payload.stage(h,"released")
		if not h.result().ok: return
		await Payload.refuse(h,"ended")
	h.check("ammunition unchanged by claim",after.ammunition,final.ammunition)
	h.check("one dagger",prior.daggers.size()+1,final.daggers.size())
	var ready: Dictionary = c.items.ammunition.select(session,c.player_actor,c.archery.policy().value)
	h.check("normal archery can select the reward",true,ready.get("available",false) and final.ammunition.any(func(stack):return stack.id==ready.units[0].id))
	h.check("released processing",true,runtime.rewards.active.is_empty() and runtime.rewards.post.is_empty() and c.items.quest.rewards.held.is_empty() and c.items.quest.rewards.deliveries.is_empty())
	if not h.result().ok: return
	await _key(h,KEY_K)
	if not await _journal(h,"history"): return
	h.check("terminal history",true,runtime.journal.view.visible_text.contains("blue mark") and runtime.outcome(1).guild.target==MAGES)
	if h.rendered: await h.capture(h.host,"jobs-history")
	await _key(h,KEY_ESCAPE)
	h.check("terminal requires a valid target",true,runtime.has_native_state() and not c.saves.capture(c.saves.save_request({})).ok)
	h.check("terminal reconstruction",true,runtime.restore(c.provider,session,runtime.snapshot()))
	if not h.result().ok: return
	var input := preload("res://tests/reading_inventory_cases.gd").new()
	input._host = weakref(h)
	var blade: Dictionary = final.daggers.filter(func(key):return key not in prior.daggers)[0]
	var item: Dictionary = c.items.inspect(session,blade).record
	var capacity: Dictionary = c.items.capacity.policy("baseline-accounting","accounting")
	var weight: Dictionary = c.items.capacity.unit_weight(item,capacity.value)
	h.observations.permanent = item
	h.check("weight in quanta",after.weight+(weight.value-400 if blocked else 0),final.weight)
	h.check("net increase",prior.weight+12+(0 if blocked else weight.value),after.weight)
	await _key(h,KEY_B)
	if not await input._click("filter-equipment") or not await input._click("mode-equip") or not await input._click(input._key(item)): return
	h.check("permanent blade equips",true,c.items.inspect(session,blade).record.state.equipped)
	if h.rendered: await h.capture(h.host,"reward-equipped")
	await _key(h,KEY_ESCAPE)
	if not h.result().ok or not await reenter(h): return
	h.check("desk return",true,await h._approach(false,Vector3(6.4,0.91,2.5)))
	if not h.result().ok or not await course.open_menu(h): return
	if not await course.press(h,KEY_G,"getting") or not await course.press(h,KEY_ENTER,"jobs"): return
	h.check("only unrewarded job remains",true,visit.picker.ids==[DRAFT])
	if not await course.press(h,KEY_ESCAPE,"menu"): return
	await course.press(h,KEY_E,"")

func partial(h,prior: Dictionary,after: Dictionary) -> void:
	var owner = runtime.rewards
	var escrow = c.items.quest.rewards
	h.check("blocked and occupied",true,runtime.outcome(1).is_empty() and owner.asleep(1) and runtime.occupied(runtime.view(1).giver) and runtime.recovery(1).is_empty())
	h.check("only dagger",true,escrow.held.size()==1 and after.weight==after.capacity and after.daggers==prior.daggers)
	if not h.result().ok: return
	var unit: Dictionary = escrow.held.values()[0].record.duplicate(true)
	h.check("not spendable",true,not c.items.inspect(session,unit.id).ok and unit.material=="iron" and unit.condition>0)
	if Payload.enabled(h):
		await Payload.stage(h,"blue")
		if not h.result().ok: return
		await Payload.refuse(h,"owed")
	var controls := {}
	owner.present(1,[],controls)
	var stale: Dictionary = controls.values()[0].token
	var start := Time.get_ticks_usec()
	var image: Dictionary = runtime.snapshot()
	timings.capture = Time.get_ticks_usec()-start
	h.check("partial capture",true,image.has("rewards") and runtime._awake.is_empty())
	if not h.result().ok: return
	var bad := image.duplicate(true)
	bad.rewards.records[0].rows.reverse()
	bad.erase("coherence")
	bad.coherence = runtime.Reconstruction.Hash.digest(bad)
	h.check("reorder rejected",false,runtime.restore(c.provider,session,bad))
	for defect in ["missing","extra","quantity","target","session"]:
		bad = image.duplicate(true)
		var record: Dictionary = bad.rewards.records[0]
		match defect:
			"missing": record.rows.pop_back()
			"extra": record.rows.append(record.rows.back().duplicate(true))
			"quantity": record.units[0].quantity += 1
			"target": record.rows.back().op.target = MAGES
			"session": record.rows.back().op.session = "obsolete"
		bad.erase("coherence")
		bad.coherence = runtime.Reconstruction.Hash.digest(bad)
		h.check("partial rejected "+defect,false,runtime.restore(c.provider,session,bad))
	h.check("restore waiting",true,runtime.restore(c.provider,session,image) and not owner.submit(c.provider,stale,"claim"))
	h.check("protected",false,runtime.abandon(c.provider,session,1,"drop"))
	var calls: int = owner.probe.calls.size()
	await h.frames(18)
	h.check("sleep",true,owner.probe.calls.size()==calls and runtime._awake.is_empty())
	if not h.result().ok: return
	await _key(h,KEY_K)
	if not await _journal(h): return
	h.check("owed action",true,runtime.journal.view.visible_text.contains("Owed") and runtime.journal.view.buttons.recover.visible)
	if h.rendered: await h.capture(h.host,"reward-blocked")
	var view = runtime.journal.view
	runtime.journal.revision += 1
	view._recover()
	h.check("changed page refreshes without claim",true,view.current() and view._stamp==view._version() and owner.asleep(1))
	await _key(h,KEY_DOWN)
	h.check("scroll past claim",true,view.current() and not view.buttons.recover.visible)
	await _key(h,KEY_UP)
	h.check("return without submission",true,view.buttons.recover.visible and owner.asleep(1))
	await _key(h,KEY_ENTER)
	if not await _wait(h,"quest-choice"): return
	await _key(h,KEY_ESCAPE)
	h.check("cancel returns to K",true,view.current() and owner.asleep(1))
	await _key(h,KEY_ESCAPE)
	h.check("close no payment",after,possessions())
	h.check("partial requires a valid target",true,runtime.has_native_state() and not c.saves.capture(c.saves.save_request({})).ok)
	await collect_blade(h,after,unit)

func collect_blade(h,after: Dictionary,unit: Dictionary) -> void:
	var owner = runtime.rewards
	await _key(h,KEY_B)
	h.check("inventory usable while closing",true,h.shell.inventory_view.active())
	if h.rendered: await h.capture(h.host,"reward-room")
	await _key(h,KEY_ESCAPE)
	var coin: Dictionary = after.coins[0]
	var dropped: Dictionary = c.world.piles.drop(c.provider,{"session":session,"context":coin.custody.context,"request":"free-space","id":coin.id,"quantity":400},coin.revision)
	h.observations.room = dropped
	h.check("real drop",true,dropped.has("pile"))
	if not h.result().ok: return
	# The fixture drops directly through WORLD after closing inventory.
	# Let the normal frame publish the new pile before sending the next shortcut.
	h.observations.drop_boundary = [h.shell.windows.top(),c.gates.gameplay_input(),c.gates.simulation(),runtime._busy]
	await h.frames(1)
	h.check("ready for claim after drop",true,h.shell.windows.top().is_empty() and c.gates.gameplay_input() and not runtime._busy and owner.asleep(1))
	if not h.result().ok: return
	await claim_action(h,false)
	if not h.result().ok: return
	var delivered: Dictionary = c.items.inspect(session,unit.id)
	var final := possessions()
	h.check("settled exact unit",true,delivered.ok and delivered.record.condition==unit.condition and delivered.record.material==unit.material and delivered.record.state==unit.state and not delivered.record.state.quest)
	h.check("no duplicate",true,final.gold==after.gold-400 and final.standing==after.standing and final.arrows==after.arrows and owner.public_lines[1].size()==4)
	if h.rendered: await h.capture(h.host,"reward-settled")

func claim_action(h,history: bool) -> void:
	await _key(h,KEY_K)
	h.observations.claim_boundary = [h.shell.windows.top(),c.gates.gameplay_input(),c.gates.simulation(),h.shell.message,is_instance_valid(runtime.journal.view)]
	if not await _journal(h,"history" if history else "active"): return
	var v = runtime.journal.view
	if history and v.keys[0][1]!=1:
		v.selected = v.keys.find(["history",1,"title"])
		v._layout_page()
	var choices: Dictionary = v._record.actions
	h.check("one action",1,choices.size())
	if not h.result().ok: return
	var chosen: Dictionary = choices.values()[0]
	if h.rendered:
		await h.capture(h.host,"reward-claim-history" if history else "reward-return")
		await _mouse(h,v.buttons.recover.get_global_rect().get_center())
	else: await _key(h,KEY_ENTER)
	if not await _wait(h,"quest-choice"): return
	if h.rendered: await h.capture(h.host,"reward-choose")
	await _key(h,KEY_DOWN)
	var at := Time.get_ticks_usec()
	await _key(h,KEY_ENTER)
	await h.frames(12)
	timings.claim = Time.get_ticks_usec()-at
	h.check("duplicate ignored",false,runtime.rewards.submit(c.provider,chosen.token,chosen.action))
	h.check("play returned",true,c.gates.gameplay_input())

func finish(h,id: int) -> void:
	await cross_door(h)
	if h.result().ok: released(h,id)

# Fault at the reply boundary only. ITEM has committed the real tender.
class LostGold extends "res://scripts/quest/execution_ports.gd":
	var dropped := false
	var unsafe := false
	func effect(op: Dictionary, check: bool) -> Dictionary:
		var reply := super.effect(op,check)
		if not check and not dropped and op.command=="@quest:reward" and op.entry.verb=="gold" and reply.get("kind")=="committed":
			dropped = true
			var c = core.get_ref()
			unsafe = not c.quests.persistence.collection_boundary(c.gates.session).ok
			return {}
		return reply

func cross_door(h) -> void:
	var w: RefCounted = c.world
	await _key(h,KEY_2)
	var gate := "rmb-00009-0000-record-00000-141"
	var door: Dictionary = w._assembly().building_link(w._ticket,gate)
	h.observations.return_gate = door
	h.check("exit position",true,not door.is_empty() and await h._approach(false,Vector3(10.15,0.91,-0.975)))
	if not h.result().ok: return
	h.aim(door.exit.position)
	await h.frames(5)
	h.observations.exit = c.interactions.target()
	h.check("actual exit",gate,h.observations.exit.get("target",{}).get("id"))
	var began := Time.get_ticks_usec()
	if not h.result().ok or not await course._trip(h,course.use,"exterior"): return
	timings.crossing = Time.get_ticks_usec()-began
	await h.frames(15)

func released(h,id: int) -> void:
	h.observations.outcome = runtime.outcome(id)
	h.check("released giver",true,runtime.outcome(id).get("status")=="success" and not runtime.occupied(runtime.outcome(id).giver))

const Overlay = preload("res://tests/guild_overlay.gd")
const CUSTOM := "packs/lantern.pack#charter"
const NEXT := "packs/lantern.pack#copy"

static func install_mod(h) -> bool:
	var mods: RefCounted = h.host.controller.mods
	if FileAccess.file_exists(h.sandbox.path_join("haven")):
		var root: String = mods.root.path_join("Mods/Haven")
		var tables := load("res://tests/map_mod_cases.gd")
		var site: Dictionary = tables._site("haven",true,tables.AREA,[111,159],"Haven")
		var manifest := {"manifest_version":1,"id":"haven.pack","version":"1.0.0","name":"Haven","capabilities":["data.geography-inputs-v1"],"content":["haven.json"]}
		if not Mods._put(root.path_join("mod.json"),manifest) or not Mods._put(root.path_join("haven.json"),Mods.envelope("geography.inputs","packs/haven.pack","add",[site])) or not Mods._enable(mods,"haven.pack"): return false
	var author := Pack.new()
	var path := author.install(mods.root,false)
	var body: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var chapter := Overlay.variant("north")
	chapter.offers = {"level":false,"variant_level":true,"standing":Overlay.Guild,"target":Overlay.Second}
	chapter.rules.benefits = {"routes":{"guild-63":["quests","Manuscripts","P",-1,-1],"guild-802":["quests","Manuscripts","P",-1,-1]}}
	body.entries.append(Overlay.Cases.entry("chapter","",5,{"guild":chapter}))
	body.entries.append(Overlay.Cases.entry("neighbor","",0,{"guild":Overlay.variant("south")}))
	var source := FileAccess.get_file_as_string("res://content/faction_quest/BlueChalk.txt")
	source = source.replace("Quest: BlueChalk","Quest: Charter").replace("Blue Chalk","First Copy").replace("Will you step","<page>\nWill you step")
	var stock := source.substr(source.find("reward-v1"),source.find("ending success")-source.find("reward-v1"))
	var terms := "reward-v1 inspection copy standing issuer 5\nreward-v1 inspection seal standing issuer 5 after=copy\nreward-v1 inspection honor gold player fixed 15\nreward-v1 inspection fletching item player charter-arrow 3 silver post\n"
	source = source.replace(stock,terms).replace("12 gold pieces, six arrows\nand an iron dagger.","19 gold pieces and three silver arrows.").replace("12 gold, six arrows and a dagger.","19 gold and three silver arrows.")
	# Each layer advertises its own price. The folder works without
	# the ZIP's construction and ammunition registrations.
	var folder := source.replace("19 gold","15 gold").replace("three silver arrows","three arrows").replace("charter-arrow 3 silver","dfu-item-131 3 -")
	var zipped := source.replace("19 gold","17 gold").replace("fixed 15","fixed 17")
	body.entries.append({"id":"charter","value":Pack.Inputs.from_text("quest",folder).value})
	var follow := FileAccess.get_file_as_string("res://content/faction_quest/ColdDraft.txt").replace("Quest: ColdDraft","Quest: Copy")
	if Payload.enabled(h) or Payload.playing(h):
		var sky := FileAccess.get_file_as_string("res://content/faction_quest/SkyLedger.txt")
		var trip := sky.substr(sky.find("Place road"),sky.find("variable asked")-sky.find("Place road"))
		var lines := sky.substr(sky.find("Message: 1014"),sky.find("Message: 1020")-sky.find("Message: 1014"))
		follow = follow.replace("QBN:",lines+"QBN:").replace("objective 1010",trip+"objective 1010")
		follow = follow.replace("task $entry entry","task $entry entry\noperation @quest:reveal@1 road")
		follow += "\ntask due deadline\noperation @quest:fail@1\n"
	body.entries.append({"id":"copy","value":Pack.Inputs.from_text("quest",follow).value})
	# Same fixed installed content. Change only standing to vary matches,
	# then add qualifying overlaps without adding distinct definitions.
	var lines := "schema: "+Pack.Inputs.Formats.LIST_SCHEMA
	var targets := {}
	for i in 11:
		var key := "folio"+str(i)
		var title := "Copy" if i<10 else "A very long translated manuscript title for the scriptorium"
		var text := follow.replace("Quest: Copy","Quest: Folio"+str(i)).replace("A Cold Draft",title)
		body.entries.append({"id":key,"value":Pack.Inputs.from_text("quest",text).value})
		lines += "\n"+key+",scribes,M,0,0,Archive"
		targets[key] = Pack.Inputs.ref(Pack.PACK,key)
	for n in 3:
		var extra: Dictionary = Pack.Inputs.from_text("list",lines).value
		extra.data.targets = targets
		extra.guild_v1 = {}
		for key in targets: extra.guild_v1[key] = {"standing":6 if n==0 else 7}
		body.entries.append({"id":"copies"+str(n),"value":extra})
	var list: Dictionary = Pack.Inputs.from_text("list","schema: "+Pack.Inputs.Formats.LIST_SCHEMA+"\nFirst,scribes,M,0,1,First\nRemove,scribes,N,0,0,Structural").value
	list.data.targets = {"First":Pack.Inputs.ref(Pack.PACK,"charter"),"Remove":Pack.Inputs.ref(Pack.PACK,"copy")}
	list.guild_v1 = {"First":{"standing":6}}
	body.entries.append({"id":"jobs","value":list})
	if FileAccess.file_exists(h.sandbox.path_join("payload-relabel")):
		body.entries.reverse()
		# Compatible installed target replacement. Preserve identity and rules.
		for entry in body.entries:
			if entry.id=="neighbor": entry.value.data.metadata.name = "South Archive"
	author.write(path,JSON.stringify(body))
	var zip := author.manifest("night.pack")
	zip.dependencies = [{"id":"lantern.pack"}]
	zip.capabilities = ["data."+Pack.Inputs.VERSION,"data.item-construction-v1","data.archery-v1"]
	zip.content = ["hall.json","overlap.json","patch.json","arrows.json","archery.json"]
	var ammo: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/items/construction.json")).entries.filter(func(v):return v.id=="dfu-item-131")[0].value
	ammo.materials = ["silver"]
	ammo.default_dye = "silver"
	var arrows := Mods.envelope("item.construction","profiles","add",[{"id":"charter-arrow","value":ammo}])
	var archery := Mods.envelope("combat.archery","profiles","patch",[{"id":"stock","value":{"ammo":{"charter-arrow":0,"dfu-item-131":5}}}])
	var map := Mods.envelope(Pack.Inputs.DOMAIN,"packs/dfu","patch",[{"id":"faction-40","value":{"fact_v1":{"provider":Overlay.Guild}}}])
	var rule := {"rank":1,"standing":5,"mature":true,"defer_ms":600000}
	var overlap: Dictionary = Pack.Inputs.from_text("list","schema: "+Pack.Inputs.Formats.LIST_SCHEMA+"\nAgain,scribes,M,1,1,Same job").value
	overlap.data.targets = {"Again":Pack.Inputs.ref(Pack.PACK,"charter")}
	overlap.guild_v1 = {"Again":rule}
	var lists := Mods.envelope(Pack.Inputs.DOMAIN,Pack.ZIP,"add",[{"id":"overlap","value":overlap}])
	var edits := [{"op":"remove","id":"Remove"},{"op":"patch","id":"First","fields":{"guild_v1":rule}},
		{"op":"add","id":"Next","fields":{"target":Pack.Inputs.ref(Pack.PACK,"copy"),"group":"scribes","membership":"M","minReq":0,"flag":"0","notes":"Next",
			"guild_v1":{"actual_rank":0,"standing":5,"outcome":{"quest":CUSTOM,"selector":"latest","status":"success"}}}}]
	author.archive(mods.root.path_join("Mods/Night.zip"),{"mod.json":JSON.stringify(zip),"hall.json":JSON.stringify(map),"overlap.json":JSON.stringify(lists),
		"arrows.json":JSON.stringify(arrows),"archery.json":JSON.stringify(archery),
		"patch.json":author.patch([{"id":"jobs","value":{"list_edit_v1":edits}},{"id":"charter","value":{"data":Pack.Inputs.from_text("quest",zipped).value.data}}])})
	var title := preload("res://scripts/quest/message_templates.gd").key(CUSTOM,"title")
	var replacement: Dictionary = Pack.Inputs.from_text("list","schema: "+Pack.Inputs.Formats.LIST_SCHEMA+"\nWinner,scribes,M,1,1,Whole list").value
	replacement.data.targets = {"Winner":Pack.Inputs.ref(Pack.PACK,"charter")}
	var winner := {"data":replacement.data,"guild_v1":{"Winner":rule}}
	var audit := FileAccess.file_exists(h.sandbox.path_join("payload-audit"))
	var write := func(pathname: String, content: String):
		if audit:
			h.payload_layers.folder = path
			if not pathname.ends_with(".csv"): return
		if FileAccess.file_exists(h.sandbox.path_join("payload-relabel")):
			content = content.replace("The Sealed Charter","Another Charter")
			if pathname.ends_with("desk.csv"):
				content += "text-catalog-v1,text-token-v1,save-slots,en,result.loaded,replace,en,false,false,,false,Journal chargé.\ntext-catalog-v1,text-token-v1,save-slots,en,result.committed,replace,en,false,false,,false,Journal enregistré.\n"
		author.write(pathname,content)
	write.call(mods.root.path_join("Overrides/replace-list.json"),JSON.stringify(Mods.envelope(Pack.Inputs.DOMAIN,Pack.ZIP,"patch",[{"id":"overlap","value":winner}])))
	write.call(mods.root.path_join("Overrides/desk.csv"),"schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value\ntext-catalog-v1,text-token-v1,hud,en,guild.quests.empty,add,en,false,false,,false,No manuscripts today.\ntext-catalog-v1,text-token-v1,quest-text,en,"+title+",add,en,false,false,,false,The Sealed Charter\ntext-catalog-v1,text-token-v1,hud,en,reward.post,add,en,false,false,,false,Your silver arrows await you in History.\n")
	write.call(mods.root.path_join("Overrides/desk.json"),author.patch([{"id":"charter","value":{"data":Pack.Inputs.from_text("quest",source.replace("fixed 15","fixed 19").replace("I'll ask the apprentice to look instead.","I shall find another scribe.")).value.data}}]))
	return Mods._enable(mods,"lantern.pack") and (audit or Mods._enable(mods,"night.pack"))

func open_custom(h, staff := "record-00230") -> bool:
	var row: Dictionary = c.placed_people.live.rows[staff]
	var position: Vector3 = Vector3(6.4,0.91,2.5) if staff=="record-00230" else row.point+Vector3(0,0.91,1.6)
	if not await h._approach(false,position):
		h.check("approach custom desk "+staff,true,false)
		return false
	if not await course.open_menu(h,"menu","",staff): return false
	h.check("resolved custom service",true,visit.route.id=="quests" and visit.route.caption=="Manuscripts" and visit.route.shortcut==KEY_P)
	await _key(h,KEY_P)
	return h.result().ok

func mod_play(h,caller) -> void:
	begin(h,caller)
	var m: RefCounted = course.m
	var settings: RefCounted = h.host.controller.settings
	var q: Dictionary = m.qualify(session,MAGES)
	h.observations.north = q
	h.check("custom authorization and lock",true,q.guild==Overlay.Guild and q.variant=="north" and not h.host.controller.mods.edit("night.pack","toggle").ok)
	m._commit(q,0,"joined")
	if not await open_custom(h) or not await course.see(h,"empty","custom-empty"): return
	h.check("no hidden titles or thresholds","No manuscripts today.",h.shell.windows.top().data.text)
	if not await course.press(h,KEY_ENTER,"menu") or not await course.press(h,KEY_E,""): return
	settings.apply({"quest/mature":true},h.host._apply_npc_settings)
	if not await open_custom(h) or not await _wait(h,"quest-response"): return
	var owner: RefCounted = runtime.social
	var o: Dictionary = owner.offers.values()[0]
	var prior := [o.id,o.message.duplicate(true),o.sites.duplicate(true),o.until]
	h.observations.custom = o.duplicate(true)
	h.check("winning offer matches payable",true,o.message.source.provider.provider=="@loose" and o.message.tokens.back().text=="You'll earn 19 gold pieces and three silver arrows.")
	h.check("whole list replaced",true,o.sources.any(func(s): return s.entry=="Winner"))
	h.check("one draw two sources",true,o.sources.size()==2 and o.input.definition==CUSTOM and o.input.guild.substitute and o.input.guild.earned==0 and o.input.faction==Overlay.Second and runtime.guild.probe.draws==[[[CUSTOM],0]])
	h.check("partial page cannot accept",false,runtime.messages.respond({"prompt":h.shell.windows.top().id,"response":"yes"}).ok)
	if not h.result().ok: return
	await _key(h,KEY_ESCAPE)
	var draws: Dictionary = c.randomness.snapshot()
	settings.apply({"quest/guild_picker":true},h.host._apply_npc_settings)
	if not await open_custom(h) or not await _wait(h,"quest-response"): return
	await _key(h,KEY_ENTER)
	await _key(h,KEY_ESCAPE)
	var image: Dictionary = runtime.snapshot()
	h.check("deferred restore",true,not image.is_empty() and runtime.restore(c.provider,session,image))
	if not h.result().ok or not await open_custom(h) or not await _wait(h,"quest-response"): return
	o = owner.offers.values()[0]
	h.check("retained exact terms",true,prior==[o.id,o.message,o.sites,o.until] and draws==c.randomness.snapshot())
	await _key(h,KEY_ENTER)
	await _key(h,KEY_N)
	if not await _wait(h,"information"): return
	h.check("winning loose refusal",true,h.shell.windows.top().data.text.contains("another scribe"))
	if not await course.press(h,KEY_ENTER,"menu") or not await course.press(h,KEY_E,""): return
	await growth(h)
	if not h.result().ok: return
	var retired_offer := {}
	var retired_request := {}
	for loss in ["standing","mature","binding","defer","commit"]:
		if not await open_custom(h,"record-00227" if loss=="defer" else "record-00230"): return
		if not await course.see(h,"getting") or not await course.press(h,KEY_ENTER,"jobs"): return
		h.check("only translated winner",true,visit.picker.labels==["The Sealed Charter"] and visit.picker.ids==[CUSTOM])
		if h.rendered and loss=="commit": await h.capture(h.host,"custom-picker")
		await _key(h,KEY_ENTER)
		if not await _wait(h,"quest-response"): return
		await _key(h,KEY_ENTER)
		if loss=="defer":
			await _key(h,KEY_ESCAPE)
			continue
		match loss:
			"standing": h.check("standing changed",true,course.facts.write(Overlay.Guild,4).ok)
			"mature": settings.apply({"quest/mature":false},h.host._apply_npc_settings)
			"binding":
				# Controlled corruption after generation must unwind attachment.
				owner.offers.values()[0].sites.hall.tier = -1
			"commit":
				retired_offer = runtime.messages.pending[runtime.messages.active].duplicate(true)
				retired_request = owner.offers[retired_offer.social].input.duplicate(true)
				h.check("two outstanding",2,owner.offers.size())
				h.check("observer",true,runtime.observe(c.provider,session,self))
		if not h.result().ok: return
		await _key(h,KEY_Y)
		if not await _wait(h,"information"): return
		await _key(h,KEY_ENTER)
		await h.frames(8)
		if loss=="commit": break
		h.check("unchanged "+loss,true,runtime._serial==0 and not runtime.capture_blocked() and not runtime.taken(CUSTOM) and c.placed_people.reservations.is_empty())
		if loss=="standing": course.facts.write(Overlay.Guild,5)
		if loss=="mature": settings.apply({"quest/mature":true},h.host._apply_npc_settings)
		if not h.result().ok: return
	h.check("race loser retired",true,owner.offers.is_empty() and runtime.taken(CUSTOM) and notifications==[[CUSTOM,1,"guild"]])
	if not h.result().ok: return
	m._commit(m.qualify(session,MAGES),-1,"resigned")
	course.facts.write(Overlay.Guild,3)
	image = runtime.snapshot()
	var wrong := image.duplicate(true)
	wrong.active[0].state.faction = Overlay.Guild
	h.check("target remains locked",true,not runtime.restore(c.provider,session,wrong) and runtime.restore(c.provider,session,image) and runtime.view(1).faction==Overlay.Second)
	if not h.result().ok: return
	course.facts.write(Overlay.Second,99)
	var previous := possessions(Overlay.Second)
	await finish(h,1)
	var after := possessions(Overlay.Second)
	h.observations.charter = runtime.rewards.public_lines.duplicate(true)
	h.check("loose winner paid once",true,after.gold==previous.gold+19 and after.standing==100 and c.factions.standing(session,Overlay.Guild).value==3)
	var results: Array = runtime.rewards.public_lines.get(1,[])
	h.check("ordered changes +1 and zero",true,results.size()==3 and results[0].text.contains("+1") and results[1].text.contains(" 0.") and results[2].text.contains("19"))
	h.check("deferred custody",true,runtime.rewards.post.has(1) and c.items.quest.rewards.held.size()==1)
	if not h.result().ok: return
	var unit: Dictionary = c.items.quest.rewards.held.values()[0].record.duplicate(true)
	h.check("custom profile",true,unit.profile=="charter-arrow" and unit.material=="silver" and unit.quantity==3)
	var ammo: Dictionary = c.archery.policy().value
	var before: Dictionary = c.items.ammunition.select(session,c.player_actor,ammo)
	h.check("reserved arrows unavailable",true,before.ok and not before.units.any(func(arrow):return arrow.id==unit.id))
	var saved: Dictionary = runtime.snapshot()
	var missing := saved.duplicate(true)
	missing.rewards.records.clear()
	missing.erase("coherence")
	missing.coherence = runtime.Reconstruction.Hash.digest(missing)
	h.check("missing claim refused",false,runtime.restore(c.provider,session,missing))
	var actions := {}
	var lines := []
	runtime.rewards.present(1,lines,actions)
	h.check("winning claim instructions",true,"\n".join(lines).contains("Your silver arrows await you in History.") and actions.size()==1)
	if not h.result().ok: return
	var stale: Dictionary = actions.values()[0].token
	h.check("target after ending",true,runtime.latest(CUSTOM).get("faction")==Overlay.Second and runtime.restore(c.provider,session,runtime.snapshot()))
	h.check("obsolete history control",false,runtime.rewards.submit(c.provider,stale,"claim"))
	h.check("terminal requires a valid target",true,runtime.has_native_state() and not c.saves.capture(c.saves.save_request({})).ok)
	if not h.result().ok: return
	course.facts.write(Overlay.Guild,5)
	m._commit(m.qualify(session,MAGES),0,"joined")
	for id in [2,3]:
		if not await reenter(h) or not await open_custom(h): return
		if not await course.press(h,KEY_ENTER,"jobs"): return
		h.check("latest unlock and once filter",true,visit.picker.ids==[NEXT])
		await _key(h,KEY_ENTER)
		if not await _wait(h,"quest-response"): return
		await _key(h,KEY_Y)
		if not await _wait(h,"information"): return
		await _key(h,KEY_ENTER)
		await h.frames(8)
		h.check("repeat "+str(id),true,runtime.view(id).get("definition")==NEXT and notifications.size()==id)
		if not h.result().ok: return
		if Payload.enabled(h) and id==2:
			var assigned: Dictionary = runtime.view(id)
			h.check("new earned discovery and running clock",true,assigned.clocks.due.due>runtime.now() and c.world.discovery.exact(session,assigned.sites.road.site))
			await Payload.stage(h,"mixed")
			if Payload.playing(h):
				if not h.result().ok or FileAccess.file_exists(h.sandbox.path_join("haven")): return
				await h.load_slot(h.observations.mixed_save.identity)
				await h.frames(6)
				h.check("fresh occupied hall",true,c.gates.session!=session and c.gates.gameplay_input() and runtime.occupied("placed-5"))
				session = c.gates.session
				h.check("obsolete offer and start rejected",true,not owner.answer(retired_offer,"yes") and not runtime.start(c.provider,retired_request).ok and not runtime.rewards.submit(c.provider,stale,"claim"))
				h.check("one Charter after live replacement",true,runtime.latest(CUSTOM).instance==1 and runtime._serial==2 and runtime.rewards.post.has(1) and possessions(Overlay.Second).gold==169)
				return
			if not h.result().ok: return
		await finish(h,id)
		h.check("latest commit",id,runtime.latest(NEXT).get("instance"))
		if id==2:
			h.check("claim outlives next job",true,runtime.rewards.post.has(1) and runtime.restore(c.provider,session,runtime.snapshot()))
			if not h.result().ok: return
			await claim_action(h,true)
			var delivered: Dictionary = c.items.inspect(session,unit.id)
			var selected: Dictionary = c.items.ammunition.select(session,c.player_actor,ammo)
			h.check("ZIP arrow priority",true,selected.get("available",false) and selected.units[0].id==unit.id)
			h.check("post once",true,delivered.ok and delivered.record.profile=="charter-arrow" and delivered.record.quantity==3 and runtime.rewards.post.is_empty() and c.items.quest.rewards.held.is_empty() and possessions().gold==after.gold)
		if not h.result().ok: return

func reenter(h) -> bool:
	h.aim(h.shell.view_camera.global_position+Vector3.FORWARD)
	await h.frames(5)
	if not await course._trip(h,course.use,"building",false): return false
	await h.frames(8)
	return true

func growth(h) -> void:
	var rows := []
	h.observations.guild_growth = rows
	for threshold in [5,6,7]:
		h.check("fixed standing",true,course.facts.write(Overlay.Guild,threshold).ok)
		if not await open_custom(h): return
		var expected := 1 if threshold==5 else 12
		var probe: Array = runtime.guild.probe.last.duplicate()
		h.check("distinct slots "+str(threshold),true,probe[1]=={5:2,6:13,7:35}[threshold] and probe[2]==expected)
		var at := Time.get_ticks_usec()
		var bytes := OS.get_static_memory_usage()
		if not await course.press(h,KEY_ENTER,"jobs"): return
		var view: Control = h.shell.dungeon_message.picker
		rows.append([threshold,probe,Time.get_ticks_usec()-at,OS.get_static_memory_usage()-bytes,view.buttons.size(),runtime.guild.probe.last_us])
		if threshold==7:
			await _key(h,KEY_END)
			if h.rendered: await h.capture(h.host,"custom-end")
			h.check("scroll, identical titles and long text",true,view.scroll_index==3 and view.selected==11 and view.buttons[3].tooltip_text.contains("translated") and view.buttons[3].clip_text and visit.picker.ids[1]!=visit.picker.ids[2] and view.buttons[1].text==view.buttons[2].text)
			await _key(h,KEY_HOME)
			h.check("top again",0,view.scroll_index)
		if not await course.press(h,KEY_ESCAPE,"menu") or not await course.press(h,KEY_E,""): return
		h.check("released picker",true,visit.picker.is_empty() and runtime.social.offers.is_empty())
	course.facts.write(Overlay.Guild,5)

func quest_started(event: Dictionary) -> bool:
	super.quest_started(event)
	return event.definition!=CUSTOM
