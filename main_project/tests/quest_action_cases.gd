extends "res://tests/guild_offer_cases.gd"
const Fast = preload("res://tests/fast_travel_cases.gd")
const JOB := "packs/dfu#sky-ledger"
const SKIES := ["Sunny","Cloudy","Overcast","Fog","Rain","Snow","Thunder"]

const SIGNAL := "packs/classic#place-05362"
var variant := false

static func install_signal(h) -> bool:
	var root: String = h.host.controller.mods.root
	var author := Pack.new()
	const Folder := "res://tests/fixtures/quest/GuildSignal/"
	for file in ["mod.json","signal.json"]:
		author.write(root.path_join("Mods/GuildSignal/"+file),FileAccess.get_file_as_string(Folder+file))
	if FileAccess.file_exists(h.sandbox.path_join("item-watch")):
		var program := "QuestFormat: 1\nQuest: ItemSignal\nStart: giverless deferred repeat\nQRC:\nQBN:\nvariable signaled\ntask watch event\ncondition @quest:cast@1 player-item effects light\noperation @quest:set@1 signaled\n"
		var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Folder+"mod.json"))
		manifest.content.append("watch.json")
		author.write(root.path_join("Mods/GuildSignal/mod.json"),JSON.stringify(manifest))
		var observer := {"domain":Pack.Inputs.DOMAIN,"path":"packs/guild.signal","operation":"add","entries":[{"id":"signal","value":Pack.Inputs.from_text("quest",program).value}]}
		author.write(root.path_join("Mods/GuildSignal/watch.json"),JSON.stringify(observer))
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Folder+"signal.json"))
	var source: String = base.entries[0].value.data.text
	var zip := author.manifest("signal.edits")
	zip.dependencies = [{"id":"guild.signal"}]
	zip.content = ["edits.json"]
	zip.capabilities = ["data."+Pack.Inputs.VERSION]
	var edited := source.replace("player-learned","player-item").replace("learned","enchanted").replace("place-05362","place-04329")
	base.entries[0].value.data = Pack.Inputs.from_text("quest",edited).value.data
	author.archive(root.path_join("Mods/Edits.zip"),{"mod.json":JSON.stringify(zip),"edits.json":JSON.stringify(base)})
	var winner := source.replace("general waive","general-reverse waive").replace("fixed 9","fixed 11").replace("nine gold","eleven gold")
	winner = winner.replace("brought","escorted").replace("The guide brought me","A guide escorted me")
	winner = winner.replace("condition @quest:when@1 spark","condition @quest:when@1 spark\ncondition @quest:weather@1 road Cloudy")
	winner = winner.replace("to signal the guild.","under cloudy skies.")
	base.entries[0].value.data = Pack.Inputs.from_text("quest",winner).value.data
	author.write(root.path_join("Overrides/signal.json"),JSON.stringify(base))
	var climate := {}
	for group in preload("res://scripts/data/travel_policy.gd").ROWS: climate[group] = {"winter":{"Cloudy":1}}
	if not Mods._put(root.path_join("Overrides/clouds.json"),Fast._policy({"weather":climate})): return false
	var msg := preload("res://scripts/quest/message_templates.gd").key(JOB,"1011")
	var csv := "schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value\n"
	var tokens := [{"kind":"text","text":"Passage gratuit vers "},preload("res://scripts/data/message_macros.gd").reference_token("resource.road"),{"kind":"text","text":" ?"},{"kind":"justify_center"}]
	for line in ["La guilde paie le sort.","Le trajet est instantané.","Vous pouvez aussi partir seul."]:
		tokens.append({"kind":"text","text":line})
		tokens.append({"kind":"justify_center"})
	tokens.append({"kind":"record_end"})
	var encoded := preload("res://scripts/data/text_author.gd").encode(tokens,[0],["resource.road:string:plain"])
	csv += 'text-catalog-v1,text-author-v1,quest-text,en,'+msg+',add,en,false,false,resource.road:string:plain,false,"'+encoded.text.replace('"','""')+'"\n'
	author.write(root.path_join("Overrides/passage.csv"),csv)
	return Mods._enable(h.host.controller.mods,"guild.signal") and Mods._enable(h.host.controller.mods,"signal.edits")

func signal_cast(h) -> void:
	var actor: String = c.player_actor
	var casting: RefCounted = c.casting
	var selected := {}
	var listed: Dictionary = c.magic.browse(session,actor)
	h.observations.spells = listed
	for entry in listed.get("entries",[]):
		if entry.spell=="starter-fire-dart": selected = c.magic.capture(session,actor,entry.id).intent
	h.check("learned projectile available",true,not selected.is_empty() and casting.ready(c.magic,selected).ok)
	if not h.result().ok: return
	var old: Dictionary = casting.ready_context(session,actor)
	h.check("cancel release",true,casting.cancel(session,actor,old).ok and runtime.view(2).tasks.signal.claim.is_empty())
	if not Payload.playing(h):
		h.check("no book replay",true,runtime.restore(c.provider,session,runtime.snapshot()) and runtime.casts.waiting.size()==2)
	elif Payload.enabled(h):
		await Payload.stage(h,"waiting")
		if not h.result().ok: return
	var ready: Dictionary = casting.ready(c.magic,selected)
	var facts := []
	var gate := {}
	if Payload.enabled(h):
		var target: Dictionary = c.saves.new_target("Payload signal")
		h.check("signal reserved",true,target.ok)
		if not target.ok: return
		gate.request = c.saves.save_request(target.target)
		gate.original = gate.request.duplicate(true)
		if Payload.playing(h): h.terminals.clear()
	if Payload.playing(h) and Payload.enabled(h):
		c.saves.progress.connect(func(value):
			if value.kind=="quest_deferred":
				gate.waiting = not c._save_capture and c.casting.announcing_release and c.saves.pending()
				h.observations.wait = value)
	casting.released.connect(func(e):
		facts.append([e,casting._flights.has(e.cast),runtime.view(2).tasks.signal.claim,runtime.view(2).tasks.flash.claim])
		if Payload.enabled(h):
			if Payload.playing(h):
				gate.token = c.gates.acquire("quest-test",session,["input"])
				gate.result = await c.saves.publish(gate.request)
				return
			var deferred: Dictionary = Payload.collect(c,gate.request)
			h.observations.deferred_capture = deferred.get("reason","")
			h.check("no sampling in release",true,deferred.get("kind")=="unsettled" and not deferred.has("snapshot") and not c._save_capture and not c.saves.pending())
			gate.token = c.gates.acquire("quest-test",session,["input"])
	,CONNECT_ONE_SHOT)
	var request := {"session":session,"actor":actor,"origin":"input","sequence":1,"ready":casting.ready_context(session,actor)}
	var start: Dictionary = casting.attempt(c.magic,request)
	h.observations.signal_cast = [ready,start,facts]
	h.check("permitted activation",true,ready.ok and start.ok)
	if not h.result().ok: return
	for i in 180:
		if not facts.is_empty(): break
		await h.frames(1)
	h.check("real released flight before hit",true,facts.size()==1 and facts[0][0].spent>0 and facts[0][1] and facts[0][2]=={"cast":facts[0][0].cast} and facts[0][3]==facts[0][2])
	if gate.has("token"):
		for i in 180:
			if casting.frame_ready(): break
			await h.frames(1)
		h.check("matched before next eligible pass",true,casting.frame_ready() and runtime.view(2).tasks.signal.claim==facts[0][2])
		h.check("same deferred target",gate.original,gate.request)
		if Payload.playing(h):
			for i in 1800:
				if not c.saves.pending(): break
				await h.frames(1)
			load("res://tests/quest_entry_cases.gd").record(h,"signal")
			h.check("same target at settlement",true,gate.get("result",{}).get("identity")==gate.original.target.identity and gate.get("waiting",false))
		else: await Payload.stage(h,"signal",gate.request)
		c.gates.release(gate.token,"quest-test")
	await h.frames(24)
	h.check("watches released",{},runtime.casts.waiting)

class LostAnswer extends "res://scripts/quest/execution_ports.gd":
	var staged := {}
	var host := preload("res://tests/quest_owner_cases.gd").HostPlan.new()
	var lost := false
	var blocked := false
	var spoof_denied := false
	var change_denied := false
	var stale := {}
	var swallow := false
	func supports(command: String) -> bool:
		return not (blocked and command=="@quest:transport") and super.supports(command)
	var writes := 0
	func effect(op: Dictionary, reconcile: bool) -> Dictionary:
		var answer: Dictionary
		if op.command=="@quest:transport" and not reconcile:
			if not staged.is_empty():
				var residency: RefCounted = core.get_ref().world.residency
				residency._jobs.merge(staged)
				staged.clear()
			stale = op.duplicate(true)
			spoof_denied = host.dispatch(self,"tools.pack:passage@2",op).is_empty()
			change_denied = host.dispatch(self,"tools.pack:passage@1",op.merged({"site":Fast.HOME},true)).is_empty()
			answer = host.dispatch(self,"tools.pack:passage@1",op)
		else: answer = super.effect(op,reconcile)
		if op.command=="@quest:transport":
			if not reconcile: writes += 1
			if swallow and not lost and answer.get("kind")=="committed":
				lost = true
				return answer.merged({"ticket":{"id":"obsolete"}},true)
		return answer

func pick(h,id: String) -> bool:
	if not await course.open_menu(h) or not await course.press(h,KEY_G,"getting") or not await course.press(h,KEY_ENTER,"jobs"): return false
	h.observations[id] = visit.picker.ids
	h.check("eligible after the right outcome", [CHALK,DRAFT] if id==DRAFT else [CHALK,DRAFT,JOB],visit.picker.ids)
	if not h.result().ok: return false
	for i in visit.picker.ids.find(id): await _key(h,KEY_DOWN)
	await _key(h,KEY_ENTER)
	if not await _wait(h,"quest-response"): return false
	h.check("selected "+id,id,runtime.social.offers.values()[0].input.definition)
	if h.rendered and id==JOB: await h.capture(h.host,"ledger-offer")
	if not await timed(h,KEY_Y,id.get_slice("#",1),"information"): return false
	await _key(h,KEY_ENTER)
	await h.frames(12)
	return h.result().ok

func climate_checks(h,site: String) -> void:
	var climate: RefCounted = c.climate
	var weather: Dictionary = c.world._state.weather
	var saved := weather.duplicate(true)
	var view: Dictionary = climate.view.duplicate(true)
	var random: Dictionary = c.randomness.snapshot()
	var cost := Time.get_ticks_usec()
	var correct := true
	for sky in SKIES:
		weather.id = sky
		weather.groups[view.group] = sky
		climate.view.weather = sky
		correct = correct and climate.outdoor_sky(session,site)=={"ok":true,"sky":sky}
	h.observations.seven_reads_us = Time.get_ticks_usec()-cost
	h.check("all committed skies",true,correct)
	weather.groups.erase(view.group)
	h.check("no remote initialization",false,climate.outdoor_sky(session,site).ok)
	weather.merge(saved,true)
	climate.view = view.duplicate(true)
	climate.view.group = "different"
	h.check("stale group",false,climate.outdoor_sky(session,site).ok)
	climate.view = view
	weather.day -= 1
	h.check("midnight invalidation",false,climate.outdoor_sky(session,site).ok)
	weather.day += 1
	h.check("returned to current truth",{"ok":true,"sky":saved.id},climate.outdoor_sky(session,site))
	h.check("remote is not here",{"ok":true,"sky":""},climate.outdoor_sky(session,Fast.HOME))
	h.check("read only",true,random==c.randomness.snapshot() and saved==weather)

# Use existing streaming providers while the choice holds simulation.
# This covers the synchronous return plus completion callback ordering.
func warm(h) -> bool:
	var w: RefCounted = c.world
	var r: RefCounted = w.residency
	var info: Dictionary = runtime.view(2).sites.road
	var target: Dictionary = w.crossing._general_targets(info.site,info.pixel).targets[0]
	var p := Vector3(target.position[0],target.position[1],target.position[2])
	var demand := {}
	var cells := {}
	var paths := []
	if not r._sweep(p,4.0,cells,paths) or not r._window.claim("practice",cells).ok: return false
	var start := Time.get_ticks_usec()
	for i in 600:
		r._window.advance(false)
		if r._window.status(cells).get("pending")==false:
			demand.clear()
			r._collect(p,4.0,0,demand)
			if not r._apply(demand,false).ok: break
			if r.ready(p,4.0):
				# Reserve only the prepared distant jobs outside normal pruning
				# until dispatch. Leave their real units, floor and leases intact.
				# WORLD must revalidate them at destination and MOVE must land.
				h.observations.warm = [i,Time.get_ticks_usec()-start,demand.keys()]
				for id in demand:
					runtime.ports.staged[id] = r._jobs[id]
					r._jobs.erase(id)
				return true
		await h.frames(1)
	return false

func obstruct(w: RefCounted) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(20,3000,20)
	shape.shape = box
	body.add_child(shape)
	var target: Array = w.crossing._work.targets[0].position
	body.position = Vector3(target[0],0,target[2])
	w._assembly()._live.add_child(body)
	return body

func play(h,caller) -> void:
	begin(h,caller)
	variant = caller.mode=="sky-mod"
	var destination := SIGNAL if variant else Fast.AWAY
	var w: RefCounted = c.world
	h.check("clean applicant",true,not runtime.capture_blocked() and caller.m.members.is_empty())
	var time: int = c.calendar.query().timestamp%86400000
	if time/3600000!=12 and not caller._advance(h,(129600000-time)%86400000,"noon"): return
	await h.frames(6)
	await _preference(h,"guild_picker")
	if not h.result().ok or not await pick(h,DRAFT): return
	await finish(h,1)
	if not h.result().ok or not await reenter(h): return
	h.check("return to desk",true,await h._approach(false,Vector3(6.4,0.91,2.5)))
	if not h.result().ok: return
	var before := possessions()
	if not await pick(h,JOB): return
	var q: Dictionary = runtime.view(2)
	h.observations.assigned = q
	h.check("assigned and disclosed",true,q.get("origin",{}).get("id")==Fast.HOME and q.sites.road.site==destination and w.discovery.exact(session,destination) and q.clocks.due.due>runtime.now() and q.journal==["1010"])
	h.check("no preview grant",before,possessions())
	h.check("native requires a valid target",true,runtime.has_native_state() and not c.saves.capture(c.saves.save_request({})).ok)
	if not h.result().ok: return
	h.check("sheltered",{"ok":true,"sky":""},c.climate.outdoor_sky(session,Fast.HOME))
	var image: Dictionary = runtime.snapshot()
	h.check("waiting reconstruction",true,not image.is_empty() and runtime.restore(c.provider,session,image))
	if not h.result().ok: return
	var bad := image.duplicate(true)
	bad.active[0].state.sites.road.site = Fast.HOME
	bad.erase("coherence")
	bad.coherence = runtime.Reconstruction.Hash.digest(bad)
	h.check("target substitution refused",true,not runtime.restore(c.provider,session,bad) and runtime.snapshot()==image)
	await _key(h,KEY_K)
	if not await _journal(h): return
	h.check("visible task and due",true,runtime.journal.view.visible_text.contains("Fire Dart" if variant else "Burgley") and runtime.journal.view.visible_text.contains("Report due"))
	if h.rendered: await h.capture(h.host,"ledger-active")
	await _key(h,KEY_ESCAPE)
	if not h.result().ok: return
	runtime.measure(c.provider,session,true)
	await cross_door(h)
	if not h.result().ok or not await _wait(h,"quest-response"): return
	var pos: Vector3 = c.placement.frame_position()
	var callback: Callable = h.shell.dungeon_message.resolve
	var token: String = h.shell.dungeon_message.layer.id
	h.observations.question = h.shell.windows.top().data.get("text",h.shell.dungeon_message._scroll.get_child(0).text)
	if variant:
		h.check("localized loose choice",true,h.observations.question.contains("Passage gratuit") and h.host.controller.mods.locked)
	if Payload.enabled(h) and caller.mode=="sky-road":
		await Payload.stage(h,"prompt")
		if not h.result().ok: return
		h.check("guide question saved before response",true,runtime.messages.active==2 and runtime.messages.pending[2].answers.policy=="locked" and possessions()==before)
	if h.rendered: await h.capture(h.host,"ledger-question")
	var art: RefCounted = h.host.controller.providers.creation_art
	var clicks: int = art.click_submissions
	await _key(h,KEY_ESCAPE)
	await _key(h,KEY_RIGHT)
	if h.rendered: await _mouse(h,Vector2(12,12))
	var prompt: Control = h.shell.dungeon_message
	h.check("selection and outside click stay silent",true,art.click_submissions==clicks and prompt.answers.has(prompt._selected) and prompt.answers[prompt._selected].has_focus())
	h.check("Escape gives no answer",true,runtime.messages.active==2 and not w.crossing.busy() and pos==c.placement.frame_position())
	if not h.result().ok: return
	var start: int = runtime.now()
	var completions := []
	var done := func(result): completions.append([result,runtime.now(),w.spatial.point(),c.climate.view.duplicate(),runtime.view(2).tasks.depart.run])
	w.crossing.finished.connect(done)
	var road: bool = caller.mode in ["sky-road","sky-stop","sky-late"]
	if caller.mode in ["sky-check","sky-revoke","sky-block","sky-ready","sky-retry"]:
		var port := LostAnswer.new(c)
		port.shell = runtime.ports.shell
		port.swallow = caller.mode=="sky-check"
		h.check("approved plan",true,port.host.install())
		runtime.ports = port
		port.blocked = caller.mode=="sky-retry"
	var disclosure: int = w.discovery._exact[destination]
	var frame_before: Vector3 = w.spatial.translation
	var blocker: StaticBody3D
	var is_warm: bool = caller.mode=="sky-ready"
	if is_warm:
		h.check("warm coverage",true,await warm(h))
		if not h.result().ok: return
	var vitals: Dictionary = c.actors.vital_projection(session,c.player_actor)
	var initial: Dictionary = runtime.view(2)
	var held := []
	var repeat_answer := []
	var callback_cost := []
	var on_complete := func(result):
		var clock := Time.get_ticks_usec()
		var pending: Dictionary = runtime.view(2).get("transfer",{})
		if not pending.is_empty():
			var op: Dictionary = pending.request
			held.append([op,result.ticket])
			runtime.transport.completed(w.crossing,op,result.ticket)
			runtime.transport.completed(w.crossing,op,{"id":"wrong"})
			repeat_answer.append(w.crossing.quest_result(runtime,op))
			callback_cost.append(Time.get_ticks_usec()-clock)
	w.crossing.finished.connect(on_complete)
	var at := Time.get_ticks_usec()
	var memory := OS.get_static_memory_usage()
	if h.rendered:
		var center: Vector2 = prompt.answers["no" if road else "yes"].get_global_rect().get_center()
		for down in [true,false]:
			var event := InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_LEFT
			event.position = center
			event.pressed = down
			h.host.get_viewport().push_input(event,true)
			h.shell.deliver_input()
			if down: h.check("cue before release",true,art.click_submissions==clicks+1 and runtime.messages.active==2 and not w.crossing.busy())
			await h.frames(1)
		h.check("just one cue",clicks+1,art.click_submissions)
	else: await _key(h,KEY_N if road else KEY_Y)
	h.check("obsolete answer",false,callback.call({"prompt":token,"response":"yes"}).ok)
	if caller.mode=="sky-retry":
		await h.frames(18)
		h.observations.retry = [runtime.recovery(2),runtime.view(2)]
		h.check("lost owner after publication",true,runtime.recovery(2).get("kind")=="rejected" and runtime.ports.writes==0 and runtime.view(2).tasks.depart.run==1 and runtime.view(2).journal==["1010"])
		runtime.ports.blocked = false
		if Payload.playing(h):
			w.crossing.finished.disconnect(on_complete)
			w.crossing.finished.disconnect(done)
			await Payload.stage(h,"retry")
			return
		if not h.result().ok or not await _resolve_in_journal(h,2,"active","retry"): return
	var covered := false
	var worst := 0
	for i in 900:
		if w.crossing.busy() and not covered:
			covered = true
			h.observations.pending = [pos,c.placement.frame_position(),w.crossing._work.source_pose,runtime.view(2).tasks.depart,c.gates.simulation(),runtime.view(2).journal]
			h.check("pending covered",true,not c.gates.simulation() and runtime.snapshot().is_empty() and w.crossing._work.source_pose==c.placement.frame_position() and w.presence(session).town==Fast.HOME and runtime.view(2).tasks.depart.run==1 and runtime.view(2).journal==["1010"])
			if h.rendered: await h.capture(h.host,"ledger-cover")
			if caller.mode=="sky-cancel": w.crossing.dismiss()
			if caller.mode=="sky-revoke": w.discovery._exact.erase(destination)
			if caller.mode=="sky-block": blocker = obstruct(w)
			if caller.mode=="sky-retire":
				var pending: Dictionary = runtime.view(2).transfer
				w.crossing.dismiss()
				w.crossing.finished.disconnect(on_complete)
				w.crossing.finished.disconnect(done)
				await h.return_title()
				runtime.transport.completed(w.crossing,pending.request,pending.ticket)
				h.check("retired answer",true,runtime._instances.is_empty() and runtime.casts.waiting.is_empty() and w.crossing._quest_answers.is_empty() and w.crossing.quest_result(runtime,pending.request).is_empty())
				return
		if not completions.is_empty() or road and i>=12 or not runtime.recovery(2).is_empty(): break
		var tick := Time.get_ticks_usec()
		await h.frames(1)
		worst = maxi(worst,Time.get_ticks_usec()-tick)
	w.crossing.finished.disconnect(done)
	w.crossing.finished.disconnect(on_complete)
	if is_instance_valid(blocker): blocker.queue_free()
	if caller.mode=="sky-revoke": w.discovery._exact[destination] = disclosure
	if is_warm:
		w.residency._jobs.merge(runtime.ports.staged)
		runtime.ports.staged.clear()
		w.residency._window.claim("practice",{})
	h.observations.lookup = [callback_cost,repeat_answer]
	if runtime.ports is LostAnswer:
		h.check("single authorized host dispatch",true,runtime.ports.writes==1 and runtime.ports.spoof_denied and runtime.ports.change_denied)
		h.check("no authority outside dispatch",{},runtime.ports.host.dispatch(runtime.ports,"tools.pack:passage@1",runtime.ports.stale))
	if not road:
		h.check("one exact answer",true,held.size()==1 and repeat_answer[0].get("ticket")==held[0][1])
		h.check("synchronous or streamed",not is_warm,covered)
		h.check("unchanged spell pool",vitals.current.magicka,c.actors.vital_projection(session,c.player_actor).current.magicka)
	h.observations.transfer = [completions,covered,Time.get_ticks_usec()-at,worst,OS.get_static_memory_usage()-memory,runtime.view(2)]
	if h.rendered: await h.capture(h.host,"ledger-arrival")
	await h.frames(20)
	h.observations.after = [runtime.outcome(2),runtime.view(2),runtime.recovery(2)]
	h.check("single crossing",0 if road else 1,completions.size())
	if not h.result().ok: return
	var gold: int = before.gold
	if road or caller.mode in ["sky-cancel","sky-block","sky-revoke"]:
		h.check("same frame and clock",true,frame_before==w.spatial.translation and initial.clocks.due.due==runtime.view(2).clocks.due.due and w.discovery.exact(session,Fast.AWAY))
		if not road: h.check("ordinary refusal",true,repeat_answer[0].kind=="refused" and (caller.mode!="sky-block" or completions[0][0].get("unplaceable",false)))
		h.check("valid source and alternative",true,w.presence(session).town==Fast.HOME and w.playable(session) and runtime.view(2).journal==["1010","1013"] and possessions()==before and c.gates.gameplay_input())
		if h.rendered:
			await _key(h,KEY_K)
			await h.capture(h.host,"ledger-alternative")
			await _key(h,KEY_ESCAPE)
		if not road or not h.result().ok: return
		# Close the live prompt through No before retiring this writer.
		# The reader takes the earlier open-question slot.
		if FileAccess.file_exists(h.sandbox.path_join("guide-prompt")): return
		gold = await ordinary(h,before.gold,caller.mode)
		if not h.result().ok or caller.mode=="sky-stop": return
	else:
		h.check("validated zero journey",true,completions[0][0].ok and completions[0][0].intent=="scripted" and completions[0][4]==1 and completions[0][1]-start<10000 and w.presence(session).town==destination and c.travel._work.is_empty())
		if caller.mode=="sky-check":
			var old: Dictionary = runtime.episodes.control(2)
			h.check("lost answer suspends suffix",true,runtime.recovery(2).get("kind")=="uncertain" and runtime.ports.writes==1 and possessions()==before)
			if not h.result().ok: return
			await Payload.stage(h,"answer")
			if not h.result().ok: return
			h.check("rebind exact outstanding answer",true,runtime.restore(c.provider,session,runtime.snapshot()) and not runtime.retry(c.provider,old,"check"))
			if h.rendered:
				await _key(h,KEY_K)
				await h.capture(h.host,"ledger-recovery")
				await _key(h,KEY_ESCAPE)
			if not h.result().ok or not await _resolve_in_journal(h,2,"active","check"): return
			await h.frames(18)
			h.check("one request",1,runtime.ports.writes)
	if variant:
		h.check("spell required after actual arrival",true,runtime.view(2).journal==["1010","1012"] and runtime.view(2).tasks.escorted.run==1 and c.climate.view.weather=="Cloudy")
		if not h.result().ok: return
		await signal_cast(h)
	var late: bool = caller.mode=="sky-late"
	var outcome: Dictionary = runtime.outcome(2)
	h.observations.completed = [outcome,possessions(),runtime.measure(c.provider,session,false)]
	h.check("terminal settlement","failure" if late else "success",outcome.get("status"))
	if not h.result().ok: return
	climate_checks(h,destination)
	for pair in held:
		runtime.transport.completed(w.crossing,pair[0],pair[1])
		h.check("answer consumed",{},w.crossing.quest_result(runtime,pair[0]))
	var sky: String = c.climate.view.weather
	h.check("actual earned report",["1010","1013"] if late else ["1010","1013" if road else "1012","1020" if variant else str(1020+SKIES.find(sky))],outcome.journal)
	h.check("paid once",gold+(0 if late else (11 if variant else 8)),possessions().gold)
	h.check("released",true,w.crossing._quest_answers.is_empty() and not runtime.occupied(outcome.giver) and c.gates.gameplay_input() and runtime._awake.is_empty())
	h.check("terminal requires a valid target",true,runtime.has_native_state() and not c.saves.capture(c.saves.save_request({})).ok)
	if caller.mode=="sky-road": await Payload.stage(h,"road")
	h.check("terminal reconstruction",true,runtime.restore(c.provider,session,runtime.snapshot()))
	await _key(h,KEY_K)
	if not await _journal(h,"history"): return
	for i in runtime.journal.view.keys.find(["history",2,"title"]): await _key(h,KEY_DOWN)
	h.check("readable History",true,runtime.journal.view.visible_text.contains("report"))
	if h.rendered: await h.capture(h.host,"ledger-history")
	await _key(h,KEY_ESCAPE)

func ordinary(h,gold: int,mode: String,cutoff := {}) -> int:
	var fast := Fast.new()
	if mode=="sky-late":
		var until: int = runtime.view(2).clocks.due.due-runtime.now()
		if not course._advance(h,until-60000,"one minute left"): return -1
	if not await fast.map._open(h,KEY_M,"world"): return -1
	var v: Control = h.shell.place_map
	v.select_place(Fast.AWAY,"picker")
	h.observations.terms = v.dialog.token
	h.check("actual preview",true,v.dialog.kind=="preview" and v.dialog.token.get("ok",false) and v.dialog.token.site==Fast.AWAY)
	if not h.result().ok: return -1
	await fast.map.press(h,KEY_E)
	h.check("cancel no fare or reward",true,not c.travel.active() and possessions().gold==gold and runtime.view(2).journal==["1010","1013"])
	if not cutoff.is_empty():
		v.close()
		await h.frames(2)
		h.check("calendar setup in play",true,c.gates.gameplay_input() and not v.active())
		if not h.result().ok: return -1
		var delta: int = cutoff.due+cutoff.offset-runtime.now()-(1800000 if mode=="sky-stop" else h.observations.terms.minutes*60000)
		if not course._advance(h,delta,"approach-cutoff"): return -1
		if not await fast.map._open(h,KEY_M,"world"): return -1
	v.select_place(Fast.AWAY,"picker")
	var terms: Dictionary = v.dialog.token
	var start: int = runtime.now()
	var stop := mode=="sky-stop"
	if stop: h.check("controlled interrupt",true,fast._interrupt(c,start))
	var results := []
	c.travel.finished.connect(func(e):results.append([e,runtime.now(),possessions().gold]),CONNECT_ONE_SHOT)
	await fast.map.press(h,KEY_B)
	if not await fast.map.await_departure(h): return -1
	for i in 2400:
		if not c.travel.active() or c.travel.failed(): break
		await h.frames(1)
	h.observations.ordinary = [results,runtime.view(2),c.travel.phase()]
	h.check("fare and elapsed only",true,results.size()==1 and results[0][1]-start==(1800000 if stop else terms.minutes*60000) and results[0][2]==gold-terms.gold)
	if not h.result().ok: return -1
	await h.frames(18)
	if not cutoff.is_empty():
		cutoff.finish = results[0][1]
		cutoff.kind = results[0][0].kind
		cutoff.fare = terms.gold
		cutoff.paid = results[0][2]
		cutoff.weather = c.climate.view.weather
		cutoff.outcome = runtime.outcome(2).get("status","active")
		cutoff.now = runtime.now()
		return gold-terms.gold
	if stop:
		h.check("interrupt no arrival",true,results[0][0].kind=="interrupted" and c.world.presence(session).town!=Fast.AWAY and runtime.view(2).journal==["1010","1013"] and possessions().gold==gold-terms.gold)
		h.check("interrupted reconstruction",true,runtime.restore(c.provider,session,runtime.snapshot()))
	return gold-terms.gold
