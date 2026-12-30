extends "res://tests/quest_action_cases.gd"
## Public slot publications only. The reader takes an identity and digest,
## then compares the live replacement to the actual selected owner records.
const Reference = preload("res://tests/quest_reference_cases.gd")
const Pointer = preload("res://tests/pointer_focus_cases.gd")

static func write(h,tag: String,request := {}) -> void:
	var core = h.core
	var saves = core.saves
	var at := Time.get_ticks_usec()
	var finish: Callable = h._measure_native_cost(true)
	h.terminals.clear()
	if tag=="committed":
		await h.save_named("Blue Chalk")
		if h.rendered:
			var picker = h.shell.save_picker
			for i in 180:
				if picker.preview_texture!=null: break
				await h.frames(1)
			await h.frames(3)
			h.check("settled matching preview",true,picker.preview_texture!=null and picker.preview_identity==picker.selection.get("identity"))
			await h.capture(h.host,"blue-saved")
		h.shell.save_picker.back()
		h.shell.render()
		h.select_control("Resume")
	elif tag in ["blue","released","claimed"]:
		await h.shell.quicksave()
	else:
		if request.is_empty():
			var target: Dictionary = saves.new_target("Quest "+tag)
			h.check(tag+" manual target",true,target.ok)
			if not target.ok: return
			request = saves.save_request(target.target)
		await saves.publish(request)
	finish.call()
	h.observations[tag+"_write_us"] = Time.get_ticks_usec()-at
	h.observations[tag+"_cost"] = h.observations.native_cost
	record(h,tag)

static func record(h,tag: String) -> void:
	var result: Dictionary = h.terminals.back() if not h.terminals.is_empty() else {}
	h.observations[tag+"_save"] = result
	h.check(tag+" one public commit",true,h.terminals.size()==1 and result.get("committed",false) and not h.core.saves.pending())
	if not h.result().ok: return
	var catalog = h.core.saves.publication_catalog()
	var selected: Dictionary = catalog.selected(result.identity,catalog.revision())
	h.check(tag+" exact slot",true,selected.ok)
	if not selected.ok: return
	var data := {"tag":tag,"identity":result.identity,"sha256":selected.reference.sha256}
	h.observations[tag+"_slot"] = data
	var file := FileAccess.open(h.sandbox.path_join("quest-"+tag+".json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()

class LoseWindow extends "res://scripts/quest/message_delivery.gd":
	var staged := false
	var attempt := {}
	var rejected := false
	func prepare_native(packet: Dictionary) -> bool:
		var c = _runtime.get_ref().core()
		attempt = packet.duplicate(true)
		rejected = not c.completion.complete(c.provider,packet,{"ok":true,"request":packet})
		staged = super.prepare_native(packet)
		return false

func read_player(h) -> void:
	c = h.core
	runtime = c.quests
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(h.sandbox.path_join("resume-quest.json")))
	var tag: String = saved.tag
	var catalog = c.saves.publication_catalog()
	if not catalog.ready: catalog.recover()
	var selected: Dictionary = catalog.selected(saved.identity,catalog.revision())
	h.check("player slot and digest",true,selected.ok and selected.reference.sha256==saved.sha256)
	if not h.result().ok: return
	if not h.payload_layers.is_empty():
		if not h.start_scenario(): return
		await h.wait_entry()
		await h.frames(6)
		h.shell.pause()
		await h.frames(3)
		var before: Dictionary = Payload.catalog(h)
		var outgoing: String = c.gates.session
		var facts: Dictionary = h._facts()
		var random: Dictionary = c.randomness.snapshot()
		await h.load_slot(saved.identity)
		var refused: Dictionary = c._receipts.get(c.last_intent.id,{}).get("result",{})
		h.observations.incompatible = refused
		h.check("actionable quest feedback",true,h.shell.save_picker.feedback.contains("required quests and commands"))
		h.check("wrong terms refused before discard",true,refused.get("kind")=="Failed" and refused.get("reason","").contains(CUSTOM) and c.snapshot().ready and outgoing==c.gates.session and not c.gates.simulation())
		h.check("live game and bytes intact",true,Payload.catalog(h)==before and facts==h._facts() and random==c.randomness.snapshot() and c.saves.restore._lease.is_empty() and c.items.persistence._candidate.is_empty())
		return
	var bytes := FileAccess.get_file_as_bytes(catalog.root.path_join(selected.reference.file))
	var entries: Dictionary = Payload.Bundle.Zip.decode(bytes).entries
	var p := {}
	for id in ["quest","time","standing","world","item","movement"]:
		p["base/"+id] = Payload.Bundle.Plain.new().decode(entries["base/"+id+".json"]).value
	var sample := {"restored":0,"exposed":0,"covered":0}
	h.observations.entry = sample
	var event := func(name,_context):
		if name!="session_restored": return
		sample.restored += 1
		sample.ready_at = Time.get_ticks_usec()
		for phase in c.completion._work.starts:
			sample[phase+"_at"] = c.completion._work.starts[phase]
		sample.notices = runtime.episodes.notices.size()
		runtime.measure(c.provider,runtime.scope,true)
		sample.phases = c.reconstruction._work.get("cost",{}).duplicate(true)
		sample.holds = c.gates._holds.size()
		Reference._verify(h,{"tag":tag,"decoded":{"payloads":p}},true)
	var monitor := func():
		if not c.busy() or c.snapshot().ready: return
		var cover = h.host.get_node("StartupBackdrop")
		if not cover.is_visible_in_tree() or not cover.get_global_rect().encloses(h.host.get_viewport_rect()) or c.gates.simulation() or c.gates.gameplay_input(): sample.exposed += 1
		else: sample.covered += 1
	var cutoffs := FileAccess.file_exists(h.sandbox.path_join("cutoffs"))
	c.milestone.connect(event)
	if h.rendered: RenderingServer.frame_pre_draw.connect(monitor)
	var done: Callable = h._measure_native_cost(true)
	c.reconstruction.measure = true
	var at := Time.get_ticks_usec()
	var inactive := FileAccess.file_exists(h.sandbox.path_join("inactive-mark"))
	if tag=="prompt" and not cutoffs:
		var original = runtime.messages
		var fault := LoseWindow.new(runtime)
		runtime.messages = fault
		await h.load_slot(saved.identity)
		await h.frames(3)
		sample.failed = c._receipts[c.last_intent.id].result
		h.check("failed question retired under cover",true,fault.staged and sample.restored==0 and not c.busy() and not c.gates.ready and c.quests.scope=="" and not is_instance_valid(h.shell._staged_question) and h.shell._prompt_owners.is_empty() and c.saves.restore._lease.is_empty())
		runtime.messages = original
		h.check("reentrant and retired UI answers rejected",true,fault.rejected and not c.completion.attest(h.shell,fault.attempt) and not c.completion.complete(c.provider,fault.attempt,{}))
		if h.result().ok:
			h.key(KEY_Y,true)
			await _retry_load(h,saved)
			h.key(KEY_Y,false)
	elif inactive:
		await h.load_slot(saved.identity,false,"Cancel")
		h.check("cancel retains reusable selection",true,sample.restored==0 and c.saves.restore._lease.is_empty() and catalog.selected(saved.identity,catalog.revision()).ok)
		if h.result().ok: await h.load_slot(saved.identity,false,"Continue loading")
	else:
		await h.load_slot(saved.identity)
	sample.load_us = Time.get_ticks_usec()-at
	done.call()
	sample.cost = h.observations.native_cost
	sample.validation = c.reconstruction.preflight_cost
	if h.rendered: RenderingServer.frame_pre_draw.disconnect(monitor)
	c.milestone.disconnect(event)
	h.check(tag+" one playable entry",true,sample.restored==1 and sample.exposed==0 and (not h.rendered or sample.covered>0) and c.snapshot().ready and not c.busy() and runtime.current())
	if not h.result().ok: return
	# LOC switches from the initialization ticket to the live layout after
	# CORE finishes publishing its milestone. Check registration in play.
	h.check(tag+" registered placement",true,c.placement.persistence.placement_ready(c.world._ticket,runtime.scope) and c.world.playable(runtime.scope))
	if tag in ["mixed","claimed"]:
		h.check("issuer on live geometry",true,c.placed_people.bound(c.placed_people._by_actor["placed-5"]))
	if not h.result().ok: return
	begin(h,load("res://tests/placed_cases.gd").new())
	h.player = c.saves.current_character()
	sample.first = runtime._probe.duplicate(true)
	await h.frames(20)
	sample.idle = runtime._probe.duplicate(true)
	match tag:
		"committed":
			var token: Dictionary = runtime.episodes.control(1)
			h.check("fault waits for Check",true,sample.notices==0 and runtime.episodes.notices.is_empty() and runtime._awake.is_empty() and not runtime.retry(c.provider,token,"retry"))
			if h.rendered: await h.capture(h.host,"blue-recovery")
			if not await _resolve_in_journal(h,1,"active","check"): return
			await h.frames(24)
			h.check("only outstanding rewards",true,not runtime.retry(c.provider,token,"check") and runtime.rewards.asleep(1) and runtime.recovery(1).is_empty() and possessions().gold==30650 and possessions().standing==1 and possessions().arrows==6 and c.items.quest.rewards.deliveries.is_empty())
			if not h.result().ok: return
			await write(h,"blue")
			if not h.result().ok: return
			var actions := {}
			runtime.rewards.present(1,[],actions)
			var stale: Dictionary = actions.values()[0].token
			var prior: String = session
			h.shell.quickload()
			await h.wait_entry()
			h.confirm_discard()
			await h.wait_entry()
			h.shell.render()
			await h.frames(6)
			session = c.gates.session
			h.check("quickload fresh controls only",true,c.gates.session!=prior and c.gates.gameplay_input() and runtime.rewards.asleep(1) and not runtime.rewards.submit(c.provider,stale,"claim") and not runtime.retry(c.provider,token,"check") and possessions().gold==30650)
		"blue":
			await Payload.refuse(h,"owed",saved.identity)
			if not h.result().ok: return
			var after := possessions()
			await collect_blade(h,after,c.items.quest.rewards.held.values()[0].record)
			if h.result().ok: await write(h,"released")
		"released":
			await _key(h,KEY_K)
			if not await _journal(h,"history"): return
			h.check("four lines and no outstanding debt",true,runtime.journal.view.visible_text.contains("blue mark") and runtime.rewards.public_lines[1].size()==4 and runtime.episodes.notices.is_empty() and runtime._awake.is_empty())
			if h.rendered: await h.capture(h.host,"settled-history")
			await _key(h,KEY_ESCAPE)
			if h.result().ok: await _notes(h)
			if h.result().ok: await _withdraw(h)
		"inactive":
			h.check("compatible mark returns",true,c.world.discovery.exact(session,"packs/haven.pack#haven") and runtime.occupied("placed-5") and runtime.rewards.post.has(1))
		"mixed":
			if inactive:
				h.check("inactive retained only",true,c.world.discovery._inactive.has("packs/haven.pack#haven") and not c.world.discovery.exact(session,"packs/haven.pack#haven"))
				if h.result().ok: await write(h,"inactive")
				return
			if FileAccess.file_exists(h.sandbox.path_join("payload-relabel")):
				h.check("localized loaded cue",true,h.shell.gameplay_hud.notices.current.get("text")=="Journal chargé.")
				if h.rendered: await h.capture(h.host,"another-charter")
			await claim_action(h,true)
			h.check("same unit while Copy continues",true,c.items._possessions.get("stack:60",{}).get("profile")=="charter-arrow" and runtime.rewards.post.is_empty() and runtime.occupied("placed-5") and possessions().gold==169)
			if h.result().ok: await write(h,"claimed")
			if h.rendered and FileAccess.file_exists(h.sandbox.path_join("payload-relabel")):
				# An earned-item line can precede this cue. Observe its normal
				# HUD turn without clearing or advancing the player's queue.
				for frame in 300:
					await h.frames(1)
					if h.shell.gameplay_hud.notices.current.get("text")=="Journal enregistré.": break
				h.check("localized commit",true,h.shell.gameplay_hud.notices.current.get("text")=="Journal enregistré.")
				await h.capture(h.host,"another-saved")
		"claimed":
			h.check("Charter settled once",true,c.items._possessions["stack:60"].quantity==3 and runtime.rewards.post.is_empty() and runtime.occupied("placed-5") and possessions().gold==169)
			var due: int = runtime.book.earliest
			if not course._advance(h,due-runtime.now(),"copy-due"): return
			await h.frames(15)
			h.observations.copy_end = runtime.outcome(2)
			h.check("Copy alone expires",true,runtime.outcome(2).get("status")=="failure" and runtime.taken(CUSTOM) and not runtime.occupied("placed-5") and runtime._outcomes.size()==2 and possessions().gold==169)
			course = load("res://tests/membership_cases.gd").new()
			course.ready(h)
			h.host.controller.settings.apply({"quest/mature":true,"quest/guild_picker":true},h.host._apply_npc_settings)
			if not h.result().ok or not await open_custom(h): return
			if not await course.press(h,KEY_ENTER,"jobs"): return
			h.check("no second Charter on fresh visit",true,CUSTOM not in visit.picker.ids and NEXT in visit.picker.ids and runtime.latest(CUSTOM).instance==1)
			await _key(h,KEY_ESCAPE)
			await _key(h,KEY_E)
		"item":
			await _item_release(h)
		"completed","interrupted":
			h.check("settled travel only",true,not c.travel.active() and (c.world.presence(session).town==Fast.AWAY)==(tag=="completed") and possessions().gold==445 and runtime.outcome(2).get("status")=="failure" and runtime._awake.is_empty())
		"retry":
			var token: Dictionary = runtime.episodes.control(2)
			h.check("rejected before movement",true,runtime.recovery(2).get("kind")=="rejected" and not runtime.retry(c.provider,token,"check") and c.world.presence(session).town==Fast.HOME)
			if not await _resolve_in_journal(h,2,"active","retry"): return
			for i in 900:
				if not runtime.outcome(2).is_empty(): break
				await h.frames(1)
			h.check("one safe reissue",true,runtime.outcome(2).get("status")=="success" and possessions().gold==458 and c.world.presence(session).town==Fast.AWAY and not runtime.retry(c.provider,token,"retry"))
		"answer":
			var crossing = c.world.crossing
			var original: Dictionary = crossing._quest_answers
			for kind in ["absent","mismatch"]:
				crossing._quest_answers = {}
				if kind=="mismatch":
					crossing._quest_answers = original.duplicate(true)
					crossing._quest_answers.values()[0].request.instance = 99
				var token: Dictionary = runtime.episodes.control(2)
				h.check(kind+" permits Check only",true,not runtime.retry(c.provider,token,"retry") and runtime.retry(c.provider,token,"check"))
				await h.frames(12)
				h.check(kind+" answer stays uncertain",true,runtime.recovery(2).get("kind")=="uncertain" and not crossing.busy() and possessions().gold==450 and c.world.presence(session).town==Fast.AWAY)
				crossing._quest_answers = original
				if not h.result().ok: return
			if not await _resolve_in_journal(h,2,"active","check"): return
			await h.frames(24)
			h.check("arrival answer consumed",true,c.world.crossing._quest_answers.is_empty() and runtime.recovery(2).is_empty())
		"prompt":
			if cutoffs:
				await _cutoffs(h,saved)
				return
			if not await _wait(h,"quest-response"): return
			if h.rendered: await h.capture(h.host,"restored-guide")
			var initial_gold: int = possessions().gold
			if not FileAccess.file_exists(h.sandbox.path_join("guide-prompt")):
				h.check("created applicant's original purse",450,initial_gold)
			var prompt: Control = h.shell.dungeon_message
			var callback: Callable = prompt.resolve
			var token: String = prompt.layer.id
			await _key(h,KEY_ESCAPE)
			await _key(h,KEY_RIGHT)
			var button: Button = prompt.answers[prompt._selected]
			var ink: Color = button.get_theme_stylebox("focus").border_color
			await Pointer.inspect(h,button,"guide-keyboard",true,ink)
			await _mouse(h,Vector2(12,12))
			await Pointer.inspect(h,button,"guide-pointer",false,ink)
			h.check("locked and focused",true,prompt.answers[prompt._selected].has_focus() and not c.gates.gameplay_input())
			if h.rendered and FileAccess.file_exists(h.sandbox.path_join("guide-review")):
				# Give the reviewer the actual controls after the automatic
				# cancellation checks. Never submit an answer on timeout.
				var limit := Time.get_ticks_msec()+120000
				while Time.get_ticks_msec()<limit and runtime.messages.active==2:
					await h.host.get_tree().create_timer(0.1).timeout
				h.check("reviewer submitted",true,runtime.messages.active!=2)
				if not h.result().ok: return
			elif h.rendered:
				var art = h.host.controller.providers.creation_art
				var clicks: int = art.click_submissions
				h.key(KEY_Y,true)
				h.check("cue on press without committing",true,art.click_submissions==clicks+1 and runtime.messages.active==2)
				h.key(KEY_Y,false)
				h.check("one cue per choice",clicks+1,art.click_submissions)
			else: await _key(h,KEY_Y)
			h.check("obsolete answer",false,callback.call({"prompt":token,"response":"no"}).ok)
			await h.frames(48)
			if h.rendered: await h.capture(h.host,"guide-arrived")
			h.check("one guide arrival",true,possessions().gold==initial_gold+8 and runtime.outcome(2).get("status")=="success" and c.world.spatial.point().pixel==[111,159] and runtime.messages.pending.is_empty() and c.world.crossing._quest_answers.is_empty())
		"many":
			h.check("all watches indexed",true,runtime.book.recurring.size()==48 and runtime.book.exact.size()==31)
			await _key(h,KEY_K)
			if not await _journal(h): return
			await _key(h,KEY_ESCAPE)
			h.check("hidden browser released",true,not is_instance_valid(runtime.journal.view))
		"knowledge":
			if not await _clue_links(h,1): return
			var next: int = runtime.view(2).periods.usual
			if not course._advance(h,next-runtime.now()-1200,"first-repeat"): return
			for i in 180:
				if runtime.book.next_repeat>next: break
				await h.frames(1)
			h.observations.recurring = [next,runtime.book.recurring,runtime._probe.expired]
			h.check("three same-instant repeats",true,runtime.book.next_repeat==next+600000 and runtime._probe.occurrences==[[2,"replay",next],[2,"scarce",next],[2,"usual",next]])
			h.observations.repeat = runtime._probe.occurrences.duplicate(true)
			if not h.result().ok: return
			sequence = runtime._sequence
			h.observations.admission = []
			for i in 15: _start(h,Cases.PACK+"crossing")
			await h.frames(10)
			if h.result().ok: await write(h,"many")
		"deferred":
			var id: int = runtime.messages.pending.keys()[0]
			var before: Dictionary = runtime.view(id).clues.duplicate(true)
			h.check("deferred asleep",true,runtime.messages.deferred() and not runtime._awake.has(id) and c.gates.gameplay_input())
			var claim: Dictionary = runtime.view(id).tasks.ask.claim
			var target: Dictionary = await course._aim(h,c.placed_people._by_actor[claim.actor])
			await _key(h,KEY_4)
			h.observations.recontact = [claim,c.interactions.mode,target.get("actor")]
			h.check("fresh contact without authority",true,target.get("actor")==claim.actor and not claim.has("incarnation") and c.interactions.mode==claim.action)
			if not h.result().ok: return
			await _key(h,KEY_K)
			if not await _wait(h,"quest-response"): return
			var ui: Control = h.shell.dungeon_message
			h.check("same second page without another clue",true,ui._page_index==1 and ui.answers.keys()==["east","west","wait"] and runtime.view(id).clues==before)
			var token: String = ui.layer.id
			var reply: Callable = ui.resolve
			var presentation: RefCounted = h.host.controller.providers.presentation
			if presentation.locale!="fr":
				h.check("restore translation",true,presentation.switch_locale("fr"))
				await h.frames(4)
			h.check("same translated captions",true,ui.answers.west.text==ui.answers.east.text and ui._selected=="")
			await _key(h,KEY_RIGHT)
			var ink: Color = ui.answers.east.get_theme_stylebox("focus").border_color
			await Pointer.inspect(h,ui.answers.east,"watch-keyboard",true,ink)
			var point: Vector2 = ui.answers.west.get_global_rect().get_center()
			Pointer.move(h,point)
			await Pointer.inspect(h,ui.answers.east,"watch-hover",false,ink)
			var art: RefCounted = h.host.controller.providers.creation_art
			var cues: int = art.click_submissions
			Pointer.edge(h,point,true)
			await Pointer.inspect(h,ui.answers.west,"watch-held",false,ink)
			h.check("arm by ID once",true,ui._armed=="west" and ui._selected=="west" and runtime.messages.current(token) and art.click_submissions==cues+1)
			Pointer.edge(h,point,false)
			await Pointer.frame(h,"watch-release")
			h.observations.answered = [runtime.view(id),runtime.messages.active,runtime.recovery(id)]
			if not await _wait(h,"information"): return
			await Pointer.frame(h,"watch-successor")
			h.check("no duplicate cue or carried focus",true,art.click_submissions==cues+1 and h.shell.dungeon_message.answers.is_empty())
			h.check("renewed reach and exactly one answer",true,not reply.call({"prompt":token,"response":"east"}).ok and runtime.view(id).locals.chosen and runtime.view(id).journal==["43"] and runtime.view(id).shown=={"43":true})
			await _key(h,KEY_ENTER)
			await h.frames(12)
			h.check("earned topic survives",true,not runtime.talk_topics(session).is_empty() and runtime.view(id).clues==before)
			var state: Dictionary = runtime.view(id)
			h.check("one matching branch",true,state.tasks.listen.run==1 and state.locals.refused and not state.locals.accepted and not state.locals.waited)
			if h.result().ok: await _topic_and_deadline(h,id,claim.actor)
		"expired":
			var id: int = runtime.messages.pending.keys()[0]
			var topic := "clue/%d/host"%id
			var speaker: String = runtime.view(id).giver
			h.check("original knowledge roll",true,c.conversation.memory.get(speaker,{}).get("knowledge",{}).has("clue/2/host") and runtime.talk_context(session,speaker).get("instance")==2)
			h.check("deferred choice waits under deadline",true,runtime.messages.deferred() and runtime.talk_topics(session).has(topic) and runtime.book.earliest>runtime.now())
			for i in 420:
				if not runtime.outcome(id).is_empty(): break
				await h.frames(1)
			h.check("expired topic and request removed",true,runtime.outcome(id).get("status")=="failure" and runtime.messages.pending.is_empty() and not runtime.talk_topics(session).has(topic) and runtime.talk_topics(session).has("clue/2/host") and c.gates.gameplay_input())
			await _key(h,KEY_K)
			if await _journal(h): await _key(h,KEY_ESCAPE)
		"handin":
			h.check("undelivered notice restored",1,sample.notices)
			for i in 600:
				if runtime.episodes.notices.is_empty(): break
				await h.frames(1)
			h.check("notice acknowledged once",true,runtime.episodes.notices.is_empty() and runtime.recovery(1).get("delivered",false) and not runtime.episodes.acknowledge(h.shell.gameplay_hud,runtime.episodes.control(1)))
			if not h.result().ok: return
			if not await _resolve_in_journal(h,1,"active","check"): return
			await h.frames(16)
			h.check("transfer consumed once",true,runtime.outcome(1).get("status")=="success" and c.items.quest.pending.is_empty() and c.items.quest.links.is_empty())
			var port := LostItemReply.new(c)
			port.shell = runtime.ports.shell
			runtime.ports = port
			sequence = runtime._sequence
			actor = runtime.outcome(1).giver
			faction = c.placed_people._by_actor[actor].faction
			h.observations.admission = []
			if h.result().ok: await _dispositions(h,port)
		"cleanup":
			if not await _resolve_in_journal(h,2,"history","retry"): return
			await h.frames(15)
			h.check("cleanup released",true,runtime._cleanup.is_empty() and runtime.outcome(2).status=="abandoned")
		"waiting":
			h.check("two restored observers",true,runtime.casts.waiting.size()==2 and c.casting._serial==0)
			if FileAccess.file_exists(h.sandbox.path_join("item-watch")):
				await _prepare_item(h)
				return
			await signal_cast(h)
			h.check("only one learned release",true,c.casting._serial==1 and runtime.casts.waiting.is_empty())
		"signal":
			h.check("no second cast",true,c.casting._serial==1 and runtime.casts.waiting.is_empty())
		"gate":
			h.observations.starts = runtime._deliveries.duplicate(true)
			h.check("ordered starts consumed",true,runtime._pending.is_empty() and runtime._deliveries[2].result.kind=="site_blocked" and runtime._deliveries[3].result.kind=="dependency_failed")
			for sequence in [2,3]:
				var original: Dictionary = runtime._deliveries[sequence]
				h.check("unchanged result "+str(sequence),true,runtime.start(c.provider,original.input)==original.result and runtime.acknowledge(c.provider,session,sequence))
			if h.result().ok: await load("res://tests/classic_dungeon_cases.gd").new().at_gate(h,true)
		"road":
			var selection: Dictionary = c.saves.load_selection(saved.identity,catalog.revision())
			var original = runtime.ports
			var missing := LostAnswer.new(c)
			missing.shell = original.shell
			missing.blocked = true
			runtime.ports = missing
			var before := Payload.catalog(h)
			var refusal := await Reference._request(h,selection.selection,"no-transport",false)
			runtime.ports = original
			h.observations.missing_provider = refusal
			h.check("absent command preserves the living game",true,refusal.get("kind")=="Failed" and refusal.get("reason","").contains("@quest:transport") and c.snapshot().ready and session==c.gates.session and before==Payload.catalog(h) and c.saves.restore._candidate.is_empty() and c.saves.restore._lease.is_empty())
			if not h.result().ok: return
			await Reference._faults(h,selection.selection,{"tag":tag,"decoded":{"payloads":p}},false)
			if h.result().ok: await _retry_load(h,saved)
	sample.after = runtime._probe.duplicate(true)

func _notes(h) -> void:
	await _key(h,KEY_N)
	await _key(h,KEY_K)
	if not await _journal(h): return
	await _key(h,KEY_ESCAPE)
	h.check("Log returns focus",true,h.shell.character_view.buttons.log.has_focus())
	await _key(h,KEY_ESCAPE)
	await _key(h,KEY_J)
	var view: Control = runtime.journal.view
	h.check("J opens notebook",true,is_instance_valid(view) and view.tab=="notebook")
	if not h.result().ok: return
	await _key(h,KEY_A)
	view._field.text = "Chalk above the door"
	await _key(h,KEY_ENTER)
	await _key(h,KEY_ESCAPE)
	await write(h,"notes")
	if not h.result().ok: return
	await h.load_slot(h.observations.notes_save.identity)
	session = c.gates.session
	await h.frames(8)
	h.check("no browser restored",true,c.gates.gameplay_input() and not is_instance_valid(runtime.journal.view))
	await _key(h,KEY_J)
	view = runtime.journal.view
	h.check("personal entry once",true,is_instance_valid(view) and view.current() and view.keys.size()==1 and view._record.text=="Chalk above the door")
	await _key(h,KEY_ESCAPE)

func _withdraw(h) -> void:
	# A controlled in-flight owner stack. The success case uses the actual
	# MAGIC signal. Here cancel and lose the origin before it can unwind.
	var saves = c.saves
	var before := Payload.catalog(h)
	var origin: WeakRef = saves._core
	for mode in ["cancel","retire"]:
		var target: Dictionary = saves.new_target("Withdraw")
		var request: Dictionary = saves.save_request(target.target)
		var wait := func(value):
			if value.kind!="quest_deferred": return
			h.check("no second allocation",true,not c._save_capture and saves.new_target("Busy").kind=="busy")
			h.check("wrong operation",false,saves.cancel_deferred(session,"stale"))
			runtime._busy = false
			if mode=="cancel": h.check("exact withdrawal",true,saves.cancel_deferred(session,value.operation))
			else: saves._core = weakref(null)
		saves.progress.connect(wait)
		runtime._busy = true
		var reply: Dictionary = await saves.publish(request)
		runtime._busy = false
		saves._core = origin
		saves.progress.disconnect(wait)
		h.check("retired "+mode,true,reply.kind==("cancelled_save" if mode=="cancel" else "stale_session") and not saves.pending() and before==Payload.catalog(h) and not saves.cancel_deferred(session,request.operation))

func _cutoffs(h,saved: Dictionary) -> void:
	var rows := []
	h.observations.cutoffs = rows
	for mode in ["sky-road","sky-stop"]:
		for offset in [-60000,0,60000]:
			if not rows.is_empty():
				await h.load_slot(saved.identity)
				session = c.gates.session
			if not await _wait(h,"quest-response"): return
			var row := {"mode":mode,"offset":offset,"due":runtime.view(2).clocks.due.due}
			rows.append(row)
			await _key(h,KEY_N)
			await h.frames(18)
			var gold := await ordinary(h,450,mode,row)
			if not h.result().ok: return
			var stop: bool = mode=="sky-stop"
			var expected := ("active" if stop else "success") if offset<0 else "failure"
			h.check("cutoff %s %d"%[mode,offset],true,row.finish==row.due+offset and row.outcome==expected and row.paid==445 and gold==445 and possessions().gold==(453 if expected=="success" else 445) and (row.kind=="interrupted")==stop and (c.world.presence(session).town==Fast.AWAY)!=stop and c.world.playable(session) and not c.travel.active())
			if not h.result().ok: return
			if offset==0:
				await write(h,"interrupted" if stop else "completed")
				if not h.result().ok: return

func _retry_load(h,saved: Dictionary) -> void:
	var previous: Dictionary = c.last_intent
	h.shell.render()
	if not h.select_control("Retry"): return
	await h.wait_entry()
	h.shell.render()
	await h.frames(6)
	h.check("fresh validation of original generation",true,c.snapshot().ready and previous.id!=c.last_intent.id and not c.last_intent.has("reconstruction_course") and c.last_intent.selection.reference.identity==saved.identity and c.last_intent.selection.reference.sha256==saved.sha256 and c.saves.restore._lease.is_empty())

func _prepare_item(h) -> void:
	var next: int = runtime._sequence+1
	var request := Cases.request(c,next,"packs/guild.signal#signal","",0)
	var started: Dictionary = runtime.start(c.provider,request)
	h.observations.item_start = started
	h.check("item watch admitted",true,started.get("instance")==3 and runtime.acknowledge(c.provider,session,next))
	if not h.result().ok: return
	# Controlled setup, using the normal ITEM profile and an existing unit.
	var access: Dictionary = c.items.utility._access(c.player_actor)
	for row: Dictionary in c.items.collections._records(access.inventory):
		var enchanted: Dictionary = c.items.enchantments.apply(row,"regular-014")
		if not enchanted.ok: continue
		enchanted.record.state.knowledge.identity = true
		c.items._possessions[c.items._id_key(row.id)] = enchanted.record
		await h.frames(8)
		await write(h,"item")
		return
	h.check("enchantable carried unit",true,false)

func _item_release(h) -> void:
	var player: String = c.player_actor
	var mana: int = c.actors.vital_projection(session,player).current.magicka
	var wand := {}
	var access: Dictionary = c.items.utility._access(player)
	for row: Dictionary in c.items.collections._records(access.inventory):
		if row.state.provenance.get("enchantment")=="regular-014": wand = row.duplicate(true)
	h.check("item and watchers restored",true,not wand.is_empty() and runtime.casts.waiting.size()==3 and c.casting._serial==0)
	if not h.result().ok: return
	h.shell.open_inventory()
	await h.frames(2)
	var inv = h.shell.inventory_view
	inv.set_mode("use")
	await h.frames(2)
	var response: Dictionary = inv.activate(inv._capture(wand,inv.context))
	h.observations.item_use = response
	h.check("inventory handoff",true,response.has("handoff"))
	if not h.result().ok: return
	for i in 180:
		await h.frames(1)
		if not c.casting.casting(player) and not c.casting.readied(player): break
	await h.frames(20)
	h.observations.item_result = [runtime.view(3),runtime.casts.waiting.keys(),c.casting.last_result]
	h.check("one paid item release",true,c.casting._serial==1 and c.items._possessions[c.items._id_key(wand.id)].condition==wand.condition-10 and mana==c.actors.vital_projection(session,player).current.magicka and c.timed_effects._states.get(player,{}).values().any(func(r): return r.effect=="light"))
	h.check("learned watchers remain available",true,runtime.view(3).locals.signaled and runtime.view(3).tasks.watch.run==1 and runtime.casts.waiting.size()==3 and runtime._probe.cast_candidates==1 and runtime.view(2).tasks.signal.run==0 and runtime.view(2).tasks.flash.run==0)

func _topic_and_deadline(h,id: int,speaker: String) -> void:
	var row: Dictionary = c.placed_people._by_actor[speaker]
	# Remove the competing event and grant ordinary Talk for this fixture.
	# The topic and its substitutions must already be earned.
	actor = speaker
	faction = row.faction
	var topic := "clue/%d/host"%id
	h.check("speaker permits Talk",true,runtime.drop(c.provider,session,1,"ask") and runtime.drop(c.provider,session,id,"ask") and runtime.authorize_talk(c.provider,session,id,speaker,"both","Good evening."))
	if not h.result().ok: return
	await course._choose(h,row,KEY_4)
	await _key(h,KEY_T)
	await _key(h,KEY_A)
	var view = h.shell.talk_view
	h.check("earned option",true,is_instance_valid(view) and view.ids.has(topic))
	if not h.result().ok: return
	for i in view.ids.find(topic)+1: await _key(h,KEY_DOWN)
	await _key(h,KEY_O)
	h.check("only earned knowledge",true,view.selected==topic and view.transcript.back().id==topic and c.conversation.memory[speaker].knowledge.has(topic))
	await _key(h,KEY_G)
	await h.frames(6)
	h.check("earned topic retained",true,runtime.talk_topics(session).has(topic))
	if not h.result().ok: return
	sequence = runtime._sequence
	h.observations.admission = []
	var timed := _start(h,Cases.PACK+"watchhour")
	for i in 2:
		if not await _wait(h,"quest-response"): return
		await _key(h,KEY_RIGHT)
		await _key(h,KEY_ENTER)
	if not await _wait(h,"quest-response"): return
	await _key(h,KEY_ESCAPE)
	h.check("unanswered and timed",true,runtime.messages.deferred() and runtime.view(timed).clues.has("host"))
	if not h.result().ok: return
	var copied: Dictionary = c.conversation.memory[speaker].knowledge
	var stored: Dictionary = copied["clue/2/host"]
	copied["clue/999/host"] = stored.duplicate()
	var target: Dictionary = c.saves.new_target("Unknown topic")
	var prior := Payload.catalog(h)
	var denied: Dictionary = await c.saves.publish(c.saves.save_request(target.target))
	copied.erase("clue/999/host")
	h.check("unknown quest topic rejected",true,denied.get("kind")=="invalid_owner_links" and prior==Payload.catalog(h))
	if h.result().ok: await write(h,"expired")
