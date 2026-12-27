extends "res://tests/quest_play_cases.gd"
const MAGES := "packs/dfu#faction-40"
const WARD := "packs/dfu#ward-round"
const CHALK := "packs/dfu#blue-chalk"
const DRAFT := "packs/dfu#cold-draft"
var visit: RefCounted
var course: RefCounted
var timings := {}

class RejectDisplay extends "res://scripts/quest/message_delivery.gd":
	func _open(_presentation: Dictionary, _replacing := "") -> bool:
		return false

func begin(h, caller) -> void:
	c = h.core
	runtime = c.quests
	session = c.gates.session
	course = caller
	visit = c.placed_people.guild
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
	h.check("guild job before Yes",true,runtime._serial==0 and not runtime.start(c.provider,o.input).ok and runtime.capture_blocked() and h.shell.dungeon_message._scroll.get_child(0).text.contains("saving"))
	if h.rendered: await h.capture(h.host,"job-offer")
	await _key(h,KEY_N)
	if not await _wait(h,"information"): return false
	h.check("refusal 1001",true,runtime.messages.pending[runtime.messages.active].message.scope.message=="1001")
	if h.rendered: await h.capture(h.host,"job-refusal")
	if not await course.press(h,KEY_ENTER,"menu"): return false
	h.check("reused visit and released refusal",true,visit.claim==claim and not runtime.capture_blocked() and not visit.benefits().enter(visit).ok and h.shell.dungeon_message.answers.cancel.has_focus())
	return await course.press(h,KEY_E,"")

func exercise(h,caller) -> void:
	begin(h,caller)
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

func pick_and_finish(h) -> void:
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
	h.check("native refused",true,c.saves.capture(c.saves.save_request({})).get("blocker")=="quest_state")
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
	await finish(h,1)
	if not h.result().ok: return
	await _key(h,KEY_K)
	if not await _journal(h,"history"): return
	h.check("terminal history",true,runtime.journal.view.visible_text.contains("blue mark") and runtime.outcome(1).guild.target==MAGES)
	if h.rendered: await h.capture(h.host,"jobs-history")
	await _key(h,KEY_ESCAPE)
	h.check("terminal native refusal",true,c.saves.capture(c.saves.save_request({})).get("blocker")=="quest_state")
	h.check("terminal reconstruction",true,runtime.restore(c.provider,session,runtime.snapshot()))

func finish(h,id: int) -> void:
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
	if not h.result().ok or not await course._trip(h,course.use,"exterior"): return
	await h.frames(15)
	h.observations.outcome = runtime.outcome(id)
	h.check("released giver",true,runtime.outcome(id).get("status")=="success" and not runtime.occupied(runtime.outcome(id).giver))

const Overlay = preload("res://tests/guild_overlay.gd")
const CUSTOM := "packs/lantern.pack#charter"
const NEXT := "packs/lantern.pack#copy"

static func install_mod(h) -> bool:
	var mods: RefCounted = h.host.controller.mods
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
	body.entries.append({"id":"charter","value":Pack.Inputs.from_text("quest",source).value})
	var follow := FileAccess.get_file_as_string("res://content/faction_quest/ColdDraft.txt").replace("Quest: ColdDraft","Quest: Copy")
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
	author.write(path,JSON.stringify(body))
	var zip := author.manifest("night.pack")
	zip.dependencies = [{"id":"lantern.pack"}]
	zip.capabilities = ["data."+Pack.Inputs.VERSION]
	zip.content = ["hall.json","overlap.json","patch.json"]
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
		"patch.json":author.patch([{"id":"jobs","value":{"list_edit_v1":edits}}])})
	var title := preload("res://scripts/quest/message_templates.gd").key(CUSTOM,"title")
	var replacement: Dictionary = Pack.Inputs.from_text("list","schema: "+Pack.Inputs.Formats.LIST_SCHEMA+"\nWinner,scribes,M,1,1,Whole list").value
	replacement.data.targets = {"Winner":Pack.Inputs.ref(Pack.PACK,"charter")}
	var winner := {"data":replacement.data,"guild_v1":{"Winner":rule}}
	author.write(mods.root.path_join("Overrides/replace-list.json"),JSON.stringify(Mods.envelope(Pack.Inputs.DOMAIN,Pack.ZIP,"patch",[{"id":"overlap","value":winner}])))
	author.write(mods.root.path_join("Overrides/desk.csv"),"schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value\ntext-catalog-v1,text-token-v1,hud,en,guild.quests.empty,add,en,false,false,,false,No manuscripts today.\ntext-catalog-v1,text-token-v1,quest-text,en,"+title+",add,en,false,false,,false,The Sealed Charter\n")
	author.write(mods.root.path_join("Overrides/desk.json"),author.patch([{"id":"charter","value":{"data":Pack.Inputs.from_text("quest",source.replace("I'll ask the apprentice to look instead.","I shall find another scribe.")).value.data}}]))
	return Mods._enable(mods,"lantern.pack") and Mods._enable(mods,"night.pack")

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
	await finish(h,1)
	h.check("target after ending",true,runtime.latest(CUSTOM).get("faction")==Overlay.Second and runtime.restore(c.provider,session,runtime.snapshot()))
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
		await finish(h,id)
		h.check("latest commit",id,runtime.latest(NEXT).get("instance"))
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
