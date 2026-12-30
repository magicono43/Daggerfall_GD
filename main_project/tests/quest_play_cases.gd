extends RefCounted
const Cases = preload("res://tests/quest_execution_cases.gd")
const Pack = preload("res://tests/quest_pack_cases.gd")
const Mods = preload("res://tests/ph_crossing_mods.gd")
const ID := Cases.PACK+"errand"
var notifications := []
var c: RefCounted
var runtime: RefCounted
var session: String
var actor: String
var faction: int
var sequence := 0

static func install(h) -> bool:
	var mods: RefCounted = h.host.controller.mods
	var author := Pack.new()
	author.journal_mod = FileAccess.file_exists(h.sandbox.path_join("quest-recovery"))
	author.work = FileAccess.file_exists(h.sandbox.path_join("work"))
	author.standing = FileAccess.file_exists(h.sandbox.path_join("standing"))
	author.politics = FileAccess.file_exists(h.sandbox.path_join("politics"))
	if FileAccess.file_exists(h.sandbox.path_join("updates")): author.updates = FileAccess.get_file_as_string(h.sandbox.path_join("updates")).strip_edges()
	author.regional = FileAccess.file_exists(h.sandbox.path_join("regional"))
	if author.regional: h.core.regional_market = preload("res://tests/controlled_regional_market.gd")
	var incompatible := FileAccess.file_exists(h.sandbox.path_join("standing-mismatch"))
	if incompatible and not author.updates.begins_with("mod"): author.fixed_id = "unrelated"
	author.deaths = FileAccess.file_exists(h.sandbox.path_join("quest-deaths"))
	if author.deaths:
		author.group = FileAccess.get_file_as_string(h.sandbox.path_join("quest-deaths")).strip_edges()=="group"
		if FileAccess.get_file_as_string(h.sandbox.path_join("quest-deaths")).strip_edges()=="recovery":
			author.write(mods.root.path_join("Overrides/remains.csv"),"schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value\ntext-catalog-v1,text-token-v1,recovery,en,play.retry_remains,replace,en,false,false,,false,Reessayer la preparation\n")
		var skeleton := {"id":"dungeon-skeleton","value":{"health":{"mode":"monster","minimum":1,"maximum":1},"base_armor":10}}
		author.write(mods.root.path_join("Overrides/guard.json"),JSON.stringify({"domain":"npc.archetypes","path":"catalog","operation":"patch","entries":[skeleton]}))
	var stage: String = "town-placed-quest-read" if h.stage=="town-placed-quest" and FileAccess.file_exists(h.sandbox.path_join("play-quest")) else h.stage
	author.runnable(mods.root,true,FileAccess.file_exists(h.sandbox.path_join("quest-sites")),stage.begins_with("town-fast") or FileAccess.file_exists(h.sandbox.path_join("quest-knowledge")),stage if FileAccess.file_exists(h.sandbox.path_join("quest-resources")) else "")
	if incompatible and author.updates.begins_with("mod"):
		# Keep every stable key and change only the active expiry policy.
		var borders_path: String = mods.root.path_join("Overrides/borders.json")
		var borders: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(borders_path))
		borders.entries[0].value.simulation_v1.minutes += 1
		author.write(borders_path,JSON.stringify(borders))
	if FileAccess.file_exists(h.sandbox.path_join("talk")) and (not author.standing or author.work): _messages(author,mods.root)
	if author.work:
		if FileAccess.file_exists(h.sandbox.path_join("work-policy")):
			var path: String = mods.root.path_join("Mods/Lantern/quests.json")
			var body: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
			var text := FileAccess.get_file_as_string("res://content/faction_quest/StreetWatch.txt")
			text = text.replace("Quest: StreetWatch","Quest: Shift").replace("A Watchful Eye","The Shift").replace("deferred repeat","deferred once")
			text = text.replace("I can't leave","<page>\nI can't leave").replace("Message: 1008","Message: 1005\nThere was a cart outside.\n\nMessage: 1007\nThe street is clear.\n\nMessage: 1009\nIt is too late!\n\nMessage: 1008")
			text = text.replace("Person host giver","Person host giver\nclue 1002 host").replace("Step outside","I am {resource.host:string:plain}. Step outside")
			body.entries.append({"id":"shift","value":Pack.Inputs.from_text("quest",text).value})
			var list: Dictionary = Pack.Inputs.from_text("list","schema: "+Pack.Inputs.Formats.LIST_SCHEMA+"\nShift,Merchants,N,0,1,").value
			list.data.targets = {"Shift":Pack.Inputs.ref(Pack.PACK,"shift")}
			list.social_v1 = {"Shift":{"owner":"establishment","defer_ms":3600000,"expiry_ms":3600000,"repeat":2,"mature":true,"reveal":true}}
			body.entries.append({"id":"shifts","value":list})
			var trial := text.replace("Quest: Shift","Quest: Trial").replace("The Shift","One Trip").replace("<page>\n","").replace("ending success 1004","ending success 1004\nending abandoned 1001")
			body.entries.append({"id":"trial","value":Pack.Inputs.from_text("quest",trial).value})
			var personal: Dictionary = Pack.Inputs.from_text("list","schema: "+Pack.Inputs.Formats.LIST_SCHEMA+"\nTrial,Merchants,N,0,1,").value
			personal.data.targets = {"Trial":Pack.Inputs.ref(Pack.PACK,"trial")}
			personal.social_v1 = {"Trial":{"defer_ms":3600000,"mature":true}}
			body.entries.append({"id":"trials","value":personal})
			author.write(path,JSON.stringify(body))
		Mods._put(mods.root.path_join("Overrides/reputation.json"),Mods.envelope(Pack.Inputs.DOMAIN,"packs/dfu","patch",
			[{"id":"work-merchants","value":{"list_edit_v1":[{"op":"patch","id":"Watch","fields":{"minimum":20,"maximum":60}}]}}]))
	if stage=="town-placed-quest-read" and FileAccess.file_exists(h.sandbox.path_join("quest-sites")) and not FileAccess.file_exists(h.sandbox.path_join("quest-knowledge")):
		author.add_annex(mods.root)
		if FileAccess.file_exists(h.sandbox.path_join("quest-resources")):
			author.write(mods.root.path_join("Overrides/hand-in.csv"),"schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value\ntext-catalog-v1,text-token-v1,quest-items,en,deliver,add,en,false,false,count:string:plain,false,Donner {count:string:plain}\n")
	if FileAccess.file_exists(h.sandbox.path_join("quest-recovery")):
		var folder: String = mods.root.path_join("Mods/Lantern")
		var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("mod.json")))
		info.content.append_array(["journal.csv","locale.json"])
		info.capabilities.append_array(["text-catalog-v1","locale-fonts-v1"])
		author.write(folder.path_join("mod.json"),JSON.stringify(info))
		var locale := {"schema":"locale-fonts-v1","kind":"locale","locale":"fr","roles":{"body":"recovery-sans","title":"recovery-sans","small-ui":"recovery-sans"},"coverage":"Journal test only","offer":false}
		Mods._put(folder.path_join("locale.json"),Mods.envelope("text.fonts","installed","add",[{"id":"french","value":locale}]))
		var title := preload("res://scripts/quest/message_templates.gd").key(Cases.PACK+"courier","title")
		var csv := "schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value\n"
		csv += "text-catalog-v1,text-token-v1,quest-text,fr,"+title+",add,en,false,false,,false,Le messager nocturne\n"
		csv += "text-catalog-v1,text-token-v1,recovery,fr,journal.enter,add,en,false,false,,false,Saisissez votre note :\n"
		author.write(folder.path_join("journal.csv"),csv)
		author.write(mods.root.path_join("Overrides/recovery.csv"),"schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value\ntext-catalog-v1,text-token-v1,recovery,en,quest.resource,replace,en,false,false,,false,Une ressource est indisponible.\ntext-catalog-v1,text-token-v1,recovery,en,journal.search,replace,en,false,false,,false,Rechercher\n")
	return Mods._enable(mods,"lantern.pack") and Mods._enable(mods,"night.pack")

static func _messages(author: RefCounted, root: String) -> void:
	var folder := root.path_join("Mods/Lantern")
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("mod.json")))
	manifest.content.append_array(["choice.csv","locale.json"])
	manifest.capabilities.append_array(["text-catalog-v1","locale-fonts-v1"])
	author.write(folder.path_join("mod.json"),JSON.stringify(manifest))
	var path := folder.path_join("quests.json")
	var body: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	for id in ["watch","watchbell","watchhour"]:
		var script := FileAccess.get_file_as_string(Pack.ROOT+"../"+id+".txt").strip_edges()
		body.entries.append({"id":id,"value":Pack.Inputs.from_text("quest",script).value})
	author.write(path,JSON.stringify(body))
	var locale := {"schema":"locale-fonts-v1","kind":"locale","locale":"fr","roles":{"body":"recovery-sans","title":"recovery-sans","small-ui":"recovery-sans"},"coverage":"Quest test only","offer":false}
	Mods._put(folder.path_join("locale.json"),Mods.envelope("text.fonts","installed","add",[{"id":"french","value":locale}]))
	var csv := "schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value\n"
	if author.work:
		for response in ["yes","no"]:
			var key := preload("res://scripts/quest/message_templates.gd").key("packs/dfu#street-watch","1000",response)
			csv += "text-catalog-v1,text-token-v1,quest-text,fr,"+key+",add,en,false,false,,false,Choix\n"
	var prefix := preload("res://scripts/quest/message_templates.gd").key(Cases.PACK+"watch","42")
	var title := preload("res://scripts/quest/message_templates.gd").key(Cases.PACK+"watch","title")
	csv += "text-catalog-v1,text-token-v1,quest-text,fr,"+title+",add,en,false,false,,false,La veille nocturne\n"
	for id in ["west","east"]:
		csv += "text-catalog-v1,text-token-v1,quest-text,fr,"+prefix+".answer."+id+",add,en,false,false,,false,Écouter\n"
	const Macro = preload("res://scripts/data/message_macros.gd")
	var translated := [Macro.reference_token("player"),{"kind":"text","text":" !"},{"kind":"justify_center"},{"kind":"page_break"},{"kind":"text","text":"Avec "},Macro.reference_token("resource.host"),{"kind":"text","text":" ?"},{"kind":"record_end"}]
	var encoded := preload("res://scripts/data/text_author.gd").encode(translated,[0],["player:string:plain","resource.host:string:plain"])
	csv += 'text-catalog-v1,text-author-v1,quest-text,fr,'+prefix+',add,en,false,false,player:string:plain|resource.host:string:plain,false,"'+encoded.text.replace('"','""')+'"\n'
	author.write(folder.path_join("choice.csv"),csv)

func quest_started(event: Dictionary) -> bool:
	notifications.append([event.definition,event.instance,event.origin])
	return not runtime.view(event.instance).is_empty()

func _work_open(h,course,row: Dictionary) -> bool:
	var menu: Dictionary = await course._choose(h,row,KEY_4)
	if menu.get("route")=="service":
		var start := Time.get_ticks_usec()
		h.key(KEY_T,true)
		h.key(KEY_T,false)
		await h.frames(4)
		h.observations.offer_to_frame_us = Time.get_ticks_usec()-start
	await h.frames(5)
	var work: RefCounted = c.conversation.work
	h.observations.work = {"offers":runtime.social.offers.duplicate(true),"menu":menu,"policy":c.conversation.policy,"visit":work.visit,"actor":work.roster.get(row.actor,{}),"top":h.shell.windows.top(),"speaker":c.conversation.speaker}
	return await _wait(h,"quest-response")

func _preference(h, setting := "mature") -> void:
	var KEY := "quest/"+setting
	var owner: RefCounted = h.host.controller.settings
	h.shell.pause()
	h.shell.render()
	if not h.select_control("Settings"): return
	h.shell.render()
	await h.frames(3)
	var toggle := h.host.panel.find_child(setting,true,false) as CheckBox
	h.check(setting+" default off",true,toggle!=null and not toggle.button_pressed and not owner.effective[KEY])
	if not h.result().ok: return
	var disk := FileAccess.get_file_as_string(owner.path)
	h.check("reject wrong preference type",false,owner.apply({KEY:"yes"},h.host._apply_npc_settings).ok)
	var reject: Dictionary = owner.apply({KEY:true},func(_values):return false)
	h.check("rejected consumer leaves effective off",true,KEY in reject.rejected and not owner.effective[KEY])
	owner.adapter.faults.settings_stage = true
	toggle.button_pressed = true
	owner.adapter.faults.erase("settings_stage")
	h.check("applied but unsaved",true,owner.effective[KEY] and not owner.value(owner.persisted,KEY) and disk==FileAccess.get_file_as_string(owner.path))
	if not h.select_control("Retry Save"): return
	h.check("retry durable",true,owner.value(owner.persisted,KEY))
	await h.frames(3)
	if not h.select_control("Cancel / Back"): return
	await h.frames(3)
	if not h.select_control("Resume"): return
	await h.frames(4)

func _contact(h,course,row: Dictionary,kind: String) -> bool:
	var menu: Dictionary = await course._choose(h,row,KEY_4)
	var start := Time.get_ticks_usec()
	if menu.get("route")=="service": await _key(h,KEY_T)
	if not h.observations.has("openings_us"): h.observations.openings_us = []
	h.observations.openings_us.append([kind,Time.get_ticks_usec()-start])
	h.observations["contact_"+str(h.checks.size())] = [menu,h.shell.windows.top(),c.conversation.work.visit.duplicate(true)]
	return await _wait(h,kind)

# The long standing setup crosses the invitation deadline. Accept only
# that authored page, through the same input used by the opening course.
func prepare_work(h) -> bool:
	c = h.core
	runtime = c.quests
	session = c.gates.session
	if FileAccess.file_exists(h.sandbox.path_join("work-issuer")):
		h.check("empty arrival before Work",true,runtime._serial==0 and not runtime.capture_blocked())
	else:
		var plan := preload("res://scripts/quest/startup_plan.gd")
		if not await _wait(h,"information"): return false
		var ui: Control = h.shell.dungeon_message
		var message: Dictionary = ui._plan.scope
		h.check("campaign invitation before Work",true,ui._shown and message.quest==plan.STORY and message.message=="1026" and runtime.messages.active==2)
		if not h.result().ok: return false
		await _key(h,KEY_ENTER)
		await h.frames(12)
		var story: Dictionary = runtime.view(2)
		h.check("invitation delivered once",true,runtime._serial==2 and runtime.outcome(1).get("definition")==plan.TUTORIAL and story.get("definition")==plan.STORY and story.locals.invited and story.tasks.invite.run==1 and story.clocks.has("remind") and c.gates.gameplay_input())
		if not h.result().ok: return false
		var ordinary := {"giver":"","faction":0,"settlement":plan.HOLD}
		h.check("ordinary quest cannot start at the Hold",true,runtime._instances[2].state.origin.id==plan.HOLD and runtime.sites.origin(ordinary,runtime._instances[2].definition.model).get("error")=="invalid_origin")
	h.expected.work_background = _work_background()
	h.check("settled before Work",true,_work_idle(h))
	return h.result().ok

# Compare existing campaign facts separately from outstanding Work. The
# legacy capture_blocked() includes even a completed tutorial.
func _work_background() -> Dictionary:
	var active := []
	for q in runtime._instances.values():
		var s: Dictionary = q.state
		active.append([s.instance,s.definition,s.journal.duplicate(),s.locals.duplicate(),s.clocks.duplicate(true)])
	var ended := []
	for outcome: Dictionary in runtime._outcomes.values():
		ended.append([outcome.instance,outcome.definition,outcome.status])
	return {"serial":runtime._serial,"active":active,"ended":ended,"flags":runtime._flags.duplicate(),"history":runtime._history.duplicate()}

func _work_idle(h) -> bool:
	return _work_background()==h.expected.work_background and not runtime.social.blocked() and not runtime._busy and runtime.messages.active==0 and runtime.messages.pending.is_empty() and runtime._pending.is_empty() and runtime._deliveries.is_empty() and c.placed_people.guild.stage not in ["getting","jobs","job"]

func work_policy(h,course) -> void:
	var start_id: int = runtime._serial
	var trial_id := start_id+1
	var shift_id := trial_id+1
	# Keep the campaign's live dialogue and reminder topics intact.
	var prior_topics: Array = runtime.talk_topics(session).keys()
	var after_contact := ["post/%d"%shift_id] + prior_topics
	await _preference(h)
	if not h.result().ok: return
	# The campaign has already reserved its placed speaker for QUEST.
	h.check("QUEST participant",true,c.placed_people._authorized(runtime))
	if not h.result().ok: return
	var f: RefCounted = load("res://tests/quest_fact_cases.gd").new()
	f.c = c
	f.f = c.factions
	f.scope = session
	for target in [f.ISSUER,f.OTHER]: f.write(target,50)
	var npc: RefCounted = c.placed_people
	var row: Dictionary = npc.live.rows[course.CLERK]
	var other: Dictionary = npc.live.rows[course.EXTRA_PERSON]
	var owner: RefCounted = runtime.social
	var work: RefCounted = c.conversation.work
	if not await _contact(h,course,row,"quest-choice"): return
	h.check("castle first contact only",true,work.visit.checks=={row.actor:"ready"} and owner.picker.ids==["packs/dfu#street-watch",Cases.PACK+"shift",Cases.PACK+"trial"] and owner.offers.is_empty())
	if not h.result().ok: return
	await _key(h,KEY_DOWN)
	await _key(h,KEY_ENTER)
	if not await _wait(h,"quest-response"): return
	var o: Dictionary = owner.offers.values()[0]
	var actor_id: String = row.actor
	var exact := [o.id,o.message.duplicate(true),o.sites.duplicate(true),o.until]
	h.check("partial display cannot accept",true,o.input.definition==Cases.PACK+"shift" and work.visit.checks[row.actor]=="ready" and not runtime.messages.respond({"prompt":h.shell.windows.top().id,"response":"yes"}).ok)
	if not h.result().ok: return
	await _key(h,KEY_ESCAPE)
	var draws: Dictionary = c.randomness.snapshot()
	if not await _contact(h,course,row,"quest-response"): return
	h.check("same incomplete terms",true,owner.serial==1 and work.visit.checks[row.actor]=="ready" and owner.offers[o.owner].id==o.id)
	await _key(h,KEY_ENTER)
	h.check("spend after final page",true,work.visit.checks[row.actor]=="spent" and o.owner.begins_with("place/"))
	await _key(h,KEY_ESCAPE)
	var snapshot: Dictionary = runtime.snapshot()
	var deferred: Dictionary = owner.offers
	h.check("defer outside K",true,not runtime.messages.deferred() and owner.blocked() and snapshot.has("social") and runtime.restore(c.provider,session,snapshot) and not is_same(deferred,owner.offers) and not owner.offers[o.owner].has("claim") and runtime.snapshot()==snapshot and work.visit.checks[row.actor]=="spent")
	if not h.result().ok: return
	var target: Dictionary = c.interactions.target().target
	h.check("current deputy",true,npc.substitute(runtime,target,"deputy","away",true) and row.actor!=actor_id)
	if not h.result().ok: return
	# Controlled visit reset here. Street selector exercises WORLD publication.
	work.depart(c.conversation,"")
	if not await _contact(h,course,row,"quest-response"): return
	var retry: Dictionary = owner.offers.values()[0]
	var message: Dictionary = retry.message.duplicate(true)
	message.scope.actor = actor_id
	h.check("new presentation exact job",true,retry.input.giver==row.actor and exact==[retry.id,message,retry.sites,retry.until] and owner.serial==1)
	await _key(h,KEY_ENTER)
	await _key(h,KEY_ESCAPE)
	owner.expire(o.until)
	h.check("deadline releases deferred terms",true,owner.offers.is_empty() and _work_idle(h))
	if not h.result().ok: return
	if not await _contact(h,course,other,"quest-choice"): return
	await _key(h,KEY_ENTER)
	if not await _wait(h,"quest-response"): return
	await _key(h,KEY_N)
	if not await _wait(h,"information"): return
	h.check("authored refusal only",true,h.shell.windows.top().data.text.contains("someone else") and runtime._serial==start_id and owner.offers.is_empty())
	await _key(h,KEY_ENTER)
	h.check("closed refusal",true,_work_idle(h) and work.visit.checks[other.actor]=="spent")
	h.observations.pre_retry_draws = draws
	if not h.result().ok: return
	# Two independent personal settlements of a single one-time job.
	work.depart(c.conversation,"")
	var job := Cases.PACK+"trial"
	for person in [row,other]:
		if not await _contact(h,course,person,"quest-choice"): return
		await _key(h,KEY_DOWN)
		await _key(h,KEY_DOWN)
		await _key(h,KEY_ENTER)
		if not await _wait(h,"quest-response"): return
		h.check("eligible until committed "+person.actor,true,not runtime.taken(job) and owner.offers["actor/"+person.actor].input.definition==job)
		if person==row: await _key(h,KEY_ESCAPE)
	h.check("both outstanding",2,owner.offers.size())
	var request: Dictionary = h.shell.windows.top()
	h.key(KEY_Y,true)
	h.key(KEY_Y,false)
	h.shell.pause()
	h.shell.render()
	await h.frames(5)
	h.observations.delay = [h.shell.windows.top(),runtime._pending.keys(),runtime._serial,owner.offers.keys()]
	h.check("accepted input queued behind Pause",true,runtime._pending.size()==1 and runtime._serial==start_id and not runtime.taken(job) and not runtime.messages.respond({"prompt":request.id,"response":"yes"}).ok)
	if not h.result().ok or not h.select_control("Resume"): return
	if not await _wait(h,"information"): return
	h.check("only second giver accepted",true,runtime.view(trial_id).giver==other.actor and runtime.taken(job) and owner.rumors[trial_id].id=="news/%d/1005"%trial_id and owner.offers.is_empty())
	await _key(h,KEY_ENTER)
	await h.frames(10)
	var rumors: Dictionary = owner.rumors
	h.check("live news rebuilt",true,runtime.restore(c.provider,session,runtime.snapshot()) and not is_same(rumors,owner.rumors) and rumors==owner.rumors)
	h.check("abandon after settlement",true,runtime.abandon(c.provider,session,trial_id,"test-abandon"))
	await h.frames(12)
	h.check("once remains after abandon",true,runtime.outcome(trial_id).get("status")=="abandoned" and runtime.taken(job) and owner.rumors.is_empty() and runtime._givers.is_empty())
	if not h.result().ok: return
	h.check("race loser cannot activate",true,not owner._pool(work.roster[row.actor],{}).has(job) and runtime._serial==trial_id)
	h.check("race loser retired",true,owner.offers.is_empty() and owner.follow.is_empty())
	if not h.result().ok: return
	# Mature access must still be current at Yes. A later settings edit
	# must leave the accepted job and earned clue alone.
	var settings: RefCounted = h.host.controller.settings
	for reject in [true,false]:
		work.depart(c.conversation,"")
		if not await _contact(h,course,other,"quest-choice"): return
		h.check("once filtered before picker",true,owner.picker.ids==["packs/dfu#street-watch",Cases.PACK+"shift"])
		await _key(h,KEY_DOWN)
		await _key(h,KEY_ENTER)
		if not await _wait(h,"quest-response"): return
		await _key(h,KEY_ENTER)
		if reject: settings.apply({"quest/mature":false},h.host._apply_npc_settings)
		await _key(h,KEY_Y)
		if not await _wait(h,"information"): return
		if reject:
			h.check("preference loss before Yes",true,runtime._serial==trial_id and h.shell.windows.top().data.text.contains("qualify"))
			settings.apply({"quest/mature":true},h.host._apply_npc_settings)
		else:
			settings.apply({"quest/mature":false},h.host._apply_npc_settings)
			h.check("active clue and news survive setting",true,runtime.taken(Cases.PACK+"shift") and owner.rumors.has(shift_id) and runtime.talk_topics(session).has("clue/%d/host"%shift_id))
		await _key(h,KEY_ENTER)
		await h.frames(10)
		if not h.result().ok: return
	await _key(h,KEY_2)
	if not await course._return(h): return
	await h.frames(15)
	h.check("active topics retire, post news authorized",true,runtime.outcome(shift_id).get("status")=="success" and owner.rumors.get(shift_id,{}).get("id")=="news/%d/1007"%shift_id and runtime.talk_topics(session).keys()==prior_topics)
	if not h.result().ok: return
	for i in 2:
		var issuer: Dictionary = c.placed_people.live.rows[course.EXTRA_PERSON]
		await course._choose(h,issuer,KEY_4)
		await _key(h,KEY_T)
		await h.frames(5)
		h.check("post policy "+str(i),true,c.conversation.speaker.get("actor")==issuer.actor and runtime.talk_topics(session).keys()==after_contact and owner.follow.size()==1-i)
		if not h.result().ok: return
		await _key(h,KEY_G)
	var later: Dictionary = runtime.snapshot()
	h.check("no old greeting restored",true,not later.is_empty() and runtime.restore(c.provider,session,later) and owner.follow.is_empty() and runtime.talk_topics(session).keys()==after_contact)
	owner.expire(owner.rumors[shift_id].until)
	h.check("post rumor expiry independent of authorized topic",true,owner.rumors.is_empty() and runtime.talk_topics(session).has("post/%d"%shift_id))

func work_writer(h,course) -> void:
	await _preference(h)
	if not h.result().ok: return
	var f: RefCounted = load("res://tests/quest_fact_cases.gd").new()
	f.c = c
	f.f = c.factions
	f.scope = session
	f.write(f.ISSUER,50)
	f.write(f.OTHER,50)
	var row: Dictionary = c.placed_people.live.rows[course.CLERK]
	if not await _work_open(h,course,row): return
	var pending: Dictionary = runtime.social.offers.values()[0]
	h.check("no forged social start",true,runtime.start(c.provider,pending.input).kind=="unauthorized" and runtime.social.blocked())
	h.check("two qualifying sources one offer",true,pending.sources.size()==2 and pending.input.giver==row.actor and _work_background()==h.expected.work_background)
	var view: Control = h.shell.dungeon_message
	var callback: Callable = view.resolve
	var token: String = view.layer.id
	if h.rendered: await h.capture(h.host,"work-stale")
	if FileAccess.file_exists(h.sandbox.path_join("politics")):
		var draws: Dictionary = c.randomness.snapshot()
		var loss: Dictionary = f.propagate(f.FIGHTERS,-62)
		h.check("indirect loss before Yes",true,loss.ok and loss.results[f.ISSUER].new==19 and c.randomness.snapshot()==draws and runtime.social.offers.values()[0].input.giver==row.actor)
	else: f.write(f.ISSUER,19)
	await _key(h,KEY_Y)
	if not await _wait(h,"information"): return
	h.check("standing rejected before activation",true,h.shell.windows.top().data.text.contains("qualify") and not callback.call({"prompt":token,"response":"yes"}).ok and runtime.social.offers.is_empty() and _work_background()==h.expected.work_background)
	await _key(h,KEY_ENTER)
	h.check("rejection acknowledged",true,_work_idle(h))
	f.write(f.ISSUER,50)
	h.expected.mature = true
	h.expected.work = c.conversation.work.visit.duplicate(true)
	h.check("castle overlap and spent",true,h.expected.work.checks[row.actor]=="spent" and h.expected.work.checks[c.placed_people.live.rows[course.EXTRA_PERSON].actor]=="ready")

func work_reader(h,course,row: Dictionary,other: Dictionary) -> void:
	var talk: RefCounted = c.conversation
	if h.expected.get("mature",false): h.check("cold preference applied",true,h.host.controller.settings.effective["quest/mature"])
	h.check("same visit after restore",h.expected.work,talk.work.visit)
	var menu: Dictionary = await course._choose(h,row,KEY_4)
	await _key(h,KEY_T)
	h.check("spent clerk ordinary talk",true,talk.speaker.get("actor")==row.actor and talk.window!="" and runtime.social.offers.is_empty())
	if not h.result().ok: return
	await _key(h,KEY_G)
	if not await _work_open(h,course,other): return
	var view: Control = h.shell.dungeon_message
	var callback: Callable = view.resolve
	var token: String = view.layer.id
	var p: RefCounted = h.host.controller.providers.presentation
	await _key(h,KEY_RIGHT)
	var facts: Dictionary = runtime.social.offers.duplicate(true)
	var draws: Dictionary = c.randomness.snapshot()
	if h.rendered: await h.capture(h.host,"work-offer")
	h.check("distinct service, role and person",true,menu.service!=h.observations.work.menu.service and facts.values()[0].input.giver==other.actor and row.affiliation.id!=other.affiliation.id)
	h.check("live locale",true,p.switch_locale("fr"))
	await h.frames(4)
	h.check("identical captions keep exact decision",true,view.answers.yes.text=="Choix" and view.answers.no.text=="Choix" and view._selected=="yes" and facts==runtime.social.offers and draws==c.randomness.snapshot())
	if h.rendered: await h.capture(h.host,"work-choice")
	h.check("return language",true,p.switch_locale("en"))
	await h.frames(4)
	if not h.result().ok: return
	await _finish_work(h,course,other,callback,token)

func stock_work(h,course,row: Dictionary) -> void:
	c = h.core
	runtime = c.quests
	session = c.gates.session
	h.check("normal observer",true,runtime.observe(c.provider,session,self))
	if not await _work_open(h,course,row): return
	var view: Control = h.shell.dungeon_message
	h.check("stock offer one specific job",true,runtime.social.offers.values()[0].input.definition=="packs/dfu#street-watch" and view._scroll.get_child(0).text.contains("A cart nearly struck a boy") and view._scroll.get_child(0).text.contains("no coin"))
	if h.rendered: await h.capture(h.host,"stock-offer")
	if h.result().ok: await _finish_work(h,course,row,view.resolve,view.layer.id)

func _work_title(h, journal: Control, id: int) -> bool:
	# The campaign mission or a completed tutorial can precede this job.
	var key := [journal.tab,id,"title"]
	var index: int = journal.keys.find(key)
	while journal.selected<index and journal.current():
		var old := Vector2i(journal.selected,journal.offset)
		await _key(h,KEY_DOWN)
		if old==Vector2i(journal.selected,journal.offset): break
	h.check("reach Work title in "+journal.tab,true,journal.current() and journal.anchor()==key)
	return h.result().ok

func _finish_work(h,course,other: Dictionary,callback: Callable,token: String) -> void:
	var talk: RefCounted = c.conversation
	var previous: int = runtime._serial
	var art: RefCounted = h.host.controller.providers.creation_art
	var clicks: int = art.click_submissions
	if h.rendered:
		await _mouse(h,h.shell.dungeon_message.answers.yes.get_global_rect().get_center())
		h.check("one Yes cue",clicks+1,art.click_submissions)
	else: await _key(h,KEY_Y)
	if not await _wait(h,"information"): return
	var id: int = notifications[0][1] if notifications.size()==1 else 0
	h.observations.accepted = [runtime.view(id),notifications,h.shell.windows.top()]
	h.check("once only",true,id==previous+1 and runtime._serial==id and notifications[0][0]=="packs/dfu#street-watch" and runtime.view(id).get("giver")==other.actor and not callback.call({"prompt":token,"response":"yes"}).ok and runtime.social.offers.is_empty())
	if h.rendered: await h.capture(h.host,"work-accepted")
	await _key(h,KEY_ENTER)
	await h.frames(10)
	if not h.result().ok: return
	h.check("earned entry is required",true,not runtime.view(id).journal.is_empty() and runtime.has_native_state())
	await _key(h,KEY_K)
	if not await _journal(h): return
	var journal: Control = runtime.journal.view
	if not await _work_title(h,journal,id): return
	h.check("K opens objective and earned entry",true,journal.visible_text.count("check the street")==2 and journal.visible_text.contains("Objective") and runtime.view(id).objectives=={"street":"1010"})
	if h.rendered: await h.capture(h.host,"journal-active")
	await _controller(h)
	h.check("pad chooses category without activating",true,journal.buttons.category.has_focus() and journal.tab=="active")
	await _key(h,KEY_LEFT)
	h.check("back to entry focus",true,journal.buttons.body.has_focus())
	await _key(h,KEY_DOWN)
	var mark: Dictionary = runtime.journal.map_request(journal.anchor())
	h.observations.shop_link = mark
	var knowledge: Dictionary = c.world._state.knowledge.duplicate(true)
	await _key(h,KEY_M)
	if mark.has("site"):
		var map: Control = h.shell.place_map
		h.check("only issuing shop",true,map.active() and map.local and map.selected==mark.building)
		if not h.result().ok: return
		if h.rendered: await h.capture(h.host,"journal-shop")
		await _key(h,KEY_ESCAPE)
		await _key(h,KEY_ESCAPE)
	else:
		h.check("unlearned shop stays undisclosed",true,mark.get("reason")=="unknown" and journal._notice!="")
	h.check("read-only shop record",true,journal.current() and journal.anchor()==["active",id,"1010"] and knowledge==c.world._state.knowledge)
	if not h.result().ok: return
	await _key(h,KEY_ESCAPE)
	await _key(h,KEY_2)
	if not h.result().ok or not await course._return(h): return
	await h.frames(15)
	h.observations.outcome = [runtime.outcome(id),runtime.social.follow]
	h.check("door completed and registered greeting",true,runtime.outcome(id).get("status")=="success" and runtime.social.follow.size()==1)
	if not h.result().ok: return
	var due: Dictionary = runtime.social.follow.duplicate(true)
	await _key(h,KEY_K)
	if not await _journal(h,"history"): return
	journal = runtime.journal.view
	if not await _work_title(h,journal,id): return
	h.check("History before recontact",true,journal.visible_text.contains("Success") and journal.visible_text.contains("check the street") and journal.visible_text.contains("checked the street") and due==runtime.social.follow)
	if h.rendered: await h.capture(h.host,"journal-history")
	await _key(h,KEY_ESCAPE)
	# Street Watch is repeatable. Journal History belongs to its outcome,
	# while taken() records only one-time starts.
	var finished: Dictionary = runtime.outcome(id)
	h.check("history requires native participant",true,runtime.has_native_state() and finished.get("definition")=="packs/dfu#street-watch" and finished.get("status")=="success" and "1010" in finished.journal and not runtime.taken(finished.definition))
	var old_follow: Dictionary = runtime.social.follow
	var projection: Dictionary = runtime.snapshot()
	h.check("same-session greeting rebuilt",true,projection.has("social") and runtime.restore(c.provider,session,projection) and projection==runtime.snapshot() and not is_same(runtime.social.follow,old_follow))
	if not h.result().ok: return
	for i in 2:
		var issuer: Dictionary = c.placed_people.live.rows[other.key]
		await course._choose(h,issuer,KEY_4)
		await _key(h,KEY_T)
		await h.frames(5)
		var refused: bool = h.shell.windows.top().get("data",{}).has("refusal")
		h.observations["recontact_"+str(i)] = [talk.greeting,refused,talk.work.visit,h.shell.windows.top()]
		var admitted: bool = talk.speaker.get("actor")==other.actor and talk.greeting.message.scope.has("earned")==(i==0)
		h.check("correct speaker once "+str(i),true,runtime.social.follow.is_empty() and (admitted or (i==1 and refused and talk.menu.actor==other.actor)))
		if h.rendered: await h.capture(h.host,"work-greeting-"+str(i))
		await _key(h,KEY_ENTER if refused else KEY_G)

func _capture_gate(h) -> void:
	var target: Dictionary = c.saves.new_target("Unsettled")
	var hold: int = c.gates.acquire("control",session,["save"])
	h.check("quest work respects unrelated hold",true,target.ok and c.saves.capture(c.saves.save_request(target.target)).kind=="unsettled")
	c.gates.release(hold,"control")

func _start(h,id: String) -> int:
	sequence += 1
	var request := Cases.request(c,sequence,id,actor,faction)
	var at := Time.get_ticks_usec()
	var accepted: Dictionary = runtime.start(c.provider,request)
	var us := Time.get_ticks_usec()-at
	h.observations.admission.append([id,us,accepted])
	h.check("start "+str(sequence),true,accepted.get("kind")=="committed" and runtime.start(c.provider,request)==accepted and runtime.acknowledge(c.provider,session,sequence) and not runtime.start(c.provider,request).ok)
	return accepted.get("instance",0)

func _journal(h,tab := "active") -> bool:
	if tab=="history": await _key(h,KEY_N)
	var v: Control = runtime.journal.view
	h.check("Journal "+tab,true,is_instance_valid(v) and v.current() and v.tab==tab and not c.gates.gameplay_input() and not c.gates.simulation())
	if is_instance_valid(v): h.observations.last_journal = [v.keys,v.visible_text,v._record]
	return h.result().ok

func _wait(h,kind: String) -> bool:
	for i in 90:
		if is_instance_valid(h.shell.dungeon_message) and h.shell.windows.top().get("data",{}).get("kind")==kind: break
		await h.frames(1)
	await h.frames(3)
	var top: Dictionary = h.shell.windows.top()
	h.observations.last_top = top
	h.check("ready modal "+kind,true,top.get("data",{}).get("kind")==kind and is_instance_valid(h.shell.dungeon_message) and not c.gates.gameplay_input() and not c.gates.simulation())
	return h.result().ok

func _key(h,k: Key) -> void:
	var at := Time.get_ticks_usec()
	h.key(k,true)
	h.key(k,false)
	if k==KEY_K:
		if not h.observations.has("journal_us"): h.observations.journal_us = []
		h.observations.journal_us.append(Time.get_ticks_usec()-at)
	await h.frames(4)

func _sample(h,label: String) -> void:
	runtime.measure(c.provider,session,true)
	var calendar := {"total":0,"peak":0,"first":-1,"start":c.calendar.committed_ms(session)}
	for i in 60:
		await h.frames(1)
		var us: int = h.shell.update_costs.get("calendar_usec",0)
		if i==0: calendar.first = us
		calendar.total += us
		calendar.peak = maxi(calendar.peak,us)
	calendar.end = c.calendar.committed_ms(session)
	var probe: Dictionary = runtime.measure(c.provider,session,false)
	probe.calendar = calendar
	h.observations.costs[label] = probe
	h.check("10 settled ticks "+label,10,probe.ticks)
	h.check("no repeat update on same interval "+label,true,_same_packet())

# Synchronous projection and window acquisition, excluding render and input queues.
func _journal_cost(h,label: String) -> void:
	var costs := []
	for i in 8:
		var at := Time.get_ticks_usec()
		var opened: Dictionary = runtime.present_journal()
		costs.append(Time.get_ticks_usec()-at)
		if not opened.ok:
			h.check("journal open "+label,true,false)
			return
		h.shell.options()
	h.observations.costs[label] = costs

func _same_packet() -> bool:
	var frame: Dictionary = c._calendar_current
	var original: int = runtime._elapsed
	runtime.advance(c._calendar_owner.get_ref(),frame)
	return runtime._elapsed==original

func play(h,room_case) -> void:
	c = h.core
	runtime = c.quests
	session = c.gates.session
	var npc: RefCounted = c.placed_people
	var room: RefCounted = npc.live
	var defs: RefCounted = c.actors.definitions
	h.observations.admission = []
	h.observations.notifications = notifications
	h.observations.costs = {}
	var read := Pack.Q.read(defs,defs.content_ticket(),"definition",ID)
	var restored_clue: bool = h.expected.has("earned_flags") and FileAccess.file_exists(h.sandbox.path_join("quest-knowledge"))
	var quiet: bool = _only_clue_outcome() if restored_clue else not runtime.capture_blocked()
	if h.expected.has("work_background") and FileAccess.file_exists(h.sandbox.path_join("work")):
		quiet = _work_idle(h)
	h.check("ready, locked, no automatic start",true,room!=null and c.gates.simulation() and quiet and read.ok and h.host.controller.mods.locked)
	if not h.result().ok: return
	var source: Dictionary = read.value
	h.observations.source = source.source
	h.observations.publication = defs.timings.validators.get("faction-quest.inputs",{})
	h.check("winning definition and command order",true,source.source.provider.provider=="@loose" and source.source.identity.package=="lantern.pack" and source.id==ID and source.metadata.title=="The Night Watch" and source.model.messages["1010"]==["The watch has begun."] and source.model.tasks[1].commands[1].args[0].value[1].symbol=="other" and source.model.tasks[1].commands[3].id=="@quest:say")
	var row: Dictionary = room.rows[room_case.CLERK]
	var other: Dictionary = room.rows[room_case.EXTRA_PERSON]
	actor = row.actor
	faction = row.faction
	h.check("two identical unrelated clerks",true,other.actor!=actor and npc.people[actor].name==npc.people[other.actor].name and row.art==other.art)
	h.check("scope observer",true,runtime.observe(c.provider,session,self))
	if not h.result().ok: return
	var began := Time.get_ticks_usec()
	var initial: Dictionary = npc._offer(row,"talk","dialogue")
	var costs := {"offer":Time.get_ticks_usec()-began}
	var packet := {"endpoint":c.calendar.query().timestamp,"reason":"eligible-simulation"}
	began = Time.get_ticks_usec()
	for i in 1000: c.timed_effects.calendar_next_due(packet)
	costs.idle = Time.get_ticks_usec()-began
	began = Time.get_ticks_usec()
	for i in 1000: defs.point_query("faction-quest.inputs",{"mapping":"faction:518"})
	costs.mapping = Time.get_ticks_usec()-began
	h.observations.fact_costs = costs
	h.check("first offer",actor,initial.actor)
	await _sample(h,"idle")
	if FileAccess.file_exists(h.sandbox.path_join("work")):
		await work_reader(h,room_case,row,other)
		return
	if FileAccess.file_exists(h.sandbox.path_join("standing")):
		if FileAccess.file_exists(h.sandbox.path_join("talk")):
			await load("res://tests/talk_cases.gd").new().shop(h,room_case,true)
			return
		await load("res://tests/quest_fact_cases.gd").new().shop(h,room_case,self,row,other)
		return
	if not h.result().ok: return
	if FileAccess.file_exists(h.sandbox.path_join("play-quest")) and FileAccess.file_exists(h.sandbox.path_join("talk")):
		await _authored(h,room_case,row)
		return
	if FileAccess.file_exists(h.sandbox.path_join("quest-recovery")):
		await _recover(h,room_case,row,other)
		return
	if FileAccess.file_exists(h.sandbox.path_join("quest-knowledge")):
		await _knowledge(h)
		return
	if FileAccess.file_exists(h.sandbox.path_join("quest-sites")):
		if FileAccess.file_exists(h.sandbox.path_join("quest-resources")): await _resources(h,room_case,row,other)
		else: await _sites(h,room_case)
		return
	var demo := _start(h,Cases.STOCK)
	if demo>0 and faction>0:
		h.check("legacy request keeps stable authority",row.affiliation.id,runtime.view(demo).faction)
	if not h.result().ok or not await _wait(h,"information"): return
	h.check("one actual stock popup",true,h.shell.windows.top().data.text=="Wearing hat and shades" and runtime.view(demo).locals=={"hat":true,"shades":true})
	if h.rendered: await h.capture(h.host,"hats")
	await _key(h,KEY_ENTER)
	await h.frames(9)
	h.check("actual stock dismissal",true,c.gates.gameplay_input() and runtime.release(c.provider,session,demo))
	if not h.result().ok: return
	var first := _start(h,ID)
	var second := _start(h,ID)
	await h.frames(9)
	h.check("cannot replace real participant",false,npc.bind_participant(c.provider,session,room_case.consumer))
	h.check("one reservation two instances",true,npc.reservations.size()==1 and runtime.view(first).locals.ready and runtime.view(second).locals.ready)
	_capture_gate(h)
	if not h.result().ok: return
	await room_case._aim(h,other)
	var unrelated: Dictionary = await room_case._click(h,KEY_4)
	h.observations.unrelated = unrelated
	h.check("unrelated talk keeps normal service",true,unrelated.get("interaction",{}).get("actor")==other.actor and unrelated.interaction.reservation.is_empty() and unrelated.interaction.route!="quest")
	if c.conversation.busy(): await _key(h,KEY_ESCAPE)
	await room_case._aim(h,row)
	var info: Dictionary = await room_case._click(h,KEY_3)
	h.check("unchanged public Info",true,not info.has("interaction") and info.reason.contains(npc.people[actor].name))
	if not h.result().ok: return
	await room_case._clear_feedback(h)
	var offer: Dictionary = await room_case._choose(h,row,KEY_4)
	h.observations.offer = offer
	if not await _wait(h,"quest-choice"): return
	h.check("scoped picker focus",true,h.shell.dungeon_message.picker.buttons[0].has_focus() and not c.gates.hud_visible() and h.shell.windows.top().data.labels==["The Night Watch #2","The Night Watch #3"])
	if h.rendered: await h.capture(h.host,"choice")
	await _key(h,KEY_ESCAPE)
	h.check("cancel consumes nothing",true,not npc.held(actor) and c.gates.gameplay_input() and not runtime.view(first).locals.delivered and not runtime.view(second).locals.delivered)
	if not h.result().ok: return
	await room_case._choose(h,row,KEY_4)
	if not await _wait(h,"quest-choice"): return
	var stale: Dictionary = runtime._choice.offer.duplicate(true)
	if not await Cases.review_step(h,"select-second",{"offer":stale,"labels":h.shell.windows.top().data.labels}): return
	await _key(h,KEY_DOWN)
	await _key(h,KEY_ENTER)
	if not await _wait(h,"information"):
		h.observations.failed_state = [runtime.view(first),runtime.view(second),npc.held(actor)]
		return
	var state: Dictionary = runtime.view(second)
	var view: Control = h.shell.dungeon_message
	var panel: Panel = view._scroll.get_parent()
	h.observations.popup = [panel.position,panel.size,view._scroll.size,view._scroll.get_child(0).text,view.scale]
	h.check("chosen quest alone and retained claim",true,not runtime.view(first).locals.delivered and state.locals.delivered and not state.locals.other and state.tasks.first.run==1 and not state.tasks.first.claim.is_empty() and state.tasks.first.next==4)
	h.check("loose popup, focus and no repeated confirmation",true,h.shell.windows.top().data.text=="The watch has begun." and view._scroll.has_focus() and not npc.confirm(runtime,stale).ok and not runtime.snapshot().get("presentations",[]).is_empty())
	var instant: int = c.calendar.query().timestamp
	await h.frames(12)
	h.check("pause before suffix",true,c.calendar.query().timestamp==instant and runtime.view(second)==state and notifications.size()==3)
	if not h.result().ok: return
	if h.rendered: await h.capture(h.host,"message")
	if not await Cases.review_step(h,"read",{"state":state,"title":h.shell.windows.top().data.text}): return
	h.key(KEY_ENTER,true)
	h.key(KEY_ENTER,false)
	var image: Dictionary = runtime.snapshot()
	h.check("restore interrupted claim",true,not image.is_empty() and runtime.restore(c.provider,session,image) and runtime.view(second)==state)
	if not h.result().ok: return
	for i in 10:
		if runtime.view(second).resume<0: break
		await h.frames(1)
	h.check("suffix, one observer, child queued",true,notifications.size()==3 and runtime.view(second).locals.seen and not runtime.view(second).locals.other and runtime.snapshot().pending.size()==1)
	await h.frames(7)
	h.check("next eligible child",true,notifications.size()==4 and runtime.view(second+1).locals.arrived and h.shell.windows.top().is_empty())
	if not h.result().ok: return
	await room_case._choose(h,row,KEY_4)
	if not await _wait(h,"quest-choice"): return
	h.check("drop stale candidate",true,runtime.drop(c.provider,session,first,"first") and runtime.drop(c.provider,session,first,"second"))
	await _key(h,KEY_ENTER)
	await h.frames(9)
	h.check("choice revalidation rejects dropped task",true,runtime.view(second).tasks.first.run==1 and not npc.held(actor) and h.shell.windows.top().is_empty())
	if not h.result().ok: return
	await room_case._choose(h,row,KEY_4)
	if not await _wait(h,"information"): return
	h.check("fresh event new run",2,runtime.view(second).tasks.first.run)
	await room_case.use._click_entrance(h)
	await h.frames(15)
	h.check("mouse close no activation leak",true,notifications.size()==5 and not npc.held(actor) and c.gates.gameplay_input() and h.shell.windows.top().is_empty())
	if not h.result().ok: return
	for id in range(first,second+3): h.check("settled release "+str(id),true,runtime.release(c.provider,session,id))
	h.check("release reservations and capture",true,npc.reservations.is_empty() and npc._consumer==null and not runtime.capture_blocked())
	if not h.result().ok: return
	if FileAccess.file_exists(h.sandbox.path_join("talk")):
		await room_case._choose(h,row,KEY_4)
		h.check("released actor has ordinary menu",row.actor,c.conversation.menu.get("actor"))
		await _key(h,KEY_ESCAPE)
		if not h.result().ok: return
		var listener := _start(h,ID)
		await h.frames(8)
		h.check("observation only",true,runtime.drop(c.provider,session,listener,"first") and runtime.drop(c.provider,session,listener,"second"))
		h.check("scoped exception",true,not runtime.authorize_talk(c.provider,session,listener,other.actor,"both","No.") and runtime.authorize_talk(c.provider,session,listener,row.actor,"both","Good evening."))
		if not h.result().ok: return
		var before_observe: Dictionary = npc._offer(row,"talk","service")
		var observed: Dictionary = await room_case._choose(h,row,KEY_4)
		h.check("listener plus same menu",true,observed.get("actor")==row.actor and before_observe.reservation.get("mode")=="observe" and c.conversation.menu.get("actor")==row.actor)
		if not h.result().ok: return
		await _key(h,KEY_T)
		h.check("authored greeting",true,c.conversation.greeting.get("authored")=="Good evening." and c.conversation.speaker.actor==row.actor)
		if not h.result().ok: return
		await _key(h,KEY_G)
		await h.frames(8)
		var seen: Dictionary = runtime.view(listener)
		h.check("observer once",true,seen.locals.seen and seen.tasks.witness.run==1 and not seen.locals.delivered and not npc.held(row.actor))
		h.check("retired authorization",true,runtime.release(c.provider,session,listener) and runtime.talk_context(session,row.actor).is_empty())
		if h.result().ok: await _authored(h,room_case,row)
		return
	var active := []
	for i in 16:
		active.append(_start(h,Cases.PACK+"modes"))
		if i==0: await _sample(h,"one")
	await _sample(h,"sixteen")
	for id: int in active: runtime.release(c.provider,session,id)
	active.clear()
	for i in 16: active.append(_start(h,ID))
	await h.frames(7)
	await _sample(h,"waiting_for_click")
	h.check("sleep until actor event",0,h.observations.costs.waiting_for_click.tasks)
	for id: int in active: runtime.release(c.provider,session,id)
	h.check("released idle",false,runtime.capture_blocked())
	h.check("admission notifications",37,notifications.size())
	h.check("unchanged late plan",true,not h.host.controller.mods.edit("night.pack","toggle").ok and Pack.Q.read(defs,defs.content_ticket(), "definition",ID).value==source)
	if not h.result().ok: return
	var fault := Cases.new()
	fault.core = c
	await fault._fault(h,"before",h)
	h.check("fault route did not change live quests",false,runtime.capture_blocked())
	if h.result().ok: await _timed(h,room_case,row)

# Native coverage only after QUEST has released all processing state.
func _counters() -> Array:
	var talk: RefCounted = load("res://tests/talk_cases.gd").new()
	return [talk.draws(c),talk.practice(c),c.world.discovery.revision,c.items.persistence.capture_revision(),notifications.size()]

func _controller(h) -> void:
	var input: RefCounted = h.shell.action_input
	var prior: int = input.selected_controller
	input._connected[77] = true
	input.selected_controller = 77
	for down in [true,false]:
		var event := InputEventJoypadButton.new()
		event.device = 77
		event.button_index = JOY_BUTTON_DPAD_RIGHT
		event.pressed = down
		h.host.get_viewport().push_input(event)
	input._connected.erase(77)
	input.selected_controller = prior
	await h.frames(2)

func _mouse(h,at: Vector2) -> void:
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.pressed = down
		h.host.get_viewport().push_input(event,true)
		h.shell.deliver_input()
		await h.frames(1)
	await h.frames(4)

func _authored(h,room_case,row: Dictionary) -> void:
	var p: RefCounted = h.host.controller.providers.presentation
	var owner: RefCounted = runtime.messages
	var reg: RefCounted = c.actors.definitions
	var watch := Cases.PACK+"watch"
	var first := _start(h,watch)
	var second := _start(h,watch)
	await h.frames(8)
	if not h.result().ok: return
	var before := _counters()
	var preview := Pack.Q.preview(reg,reg.content_ticket(),watch,"42",0,"fr",{"player":"Ada","resource.host":"Éloi"})
	h.observations.preview = preview
	h.check("real locked preview",true,preview.ok and preview.kind=="selected" and preview.clue.role=="host" and preview.links.west=="listen" and preview.policy=="defer" and preview.answers.west.text=="Écouter" and preview.answers.wait.kind=="source" and runtime.talk_topics(session).is_empty() and before==_counters())
	if not h.result().ok: return
	await room_case._choose(h,row,KEY_4)
	if not await _wait(h,"quest-choice"): return
	await _key(h,KEY_DOWN)
	await _key(h,KEY_ENTER)
	if not await _wait(h,"quest-response"): return
	var view: Control = h.shell.dungeon_message
	var state: Dictionary = runtime.view(second)
	var token: String = view.layer.id
	var callback: Callable = view.resolve
	h.check("first page no reveal",true,owner.active==second and view.answers.is_empty() and state.locals.begun and not state.locals.chosen and not runtime.view(first).locals.begun and runtime.talk_topics(session).is_empty() and owner.pending[second].seen==0)
	if not h.result().ok: return
	if h.rendered: await h.capture(h.host,"watch-first")
	# Withdraw after advancing but before the next layout can report presentation.
	h.key(KEY_ENTER,true)
	h.key(KEY_ENTER,false)
	h.check("incomplete display refuses snapshot",true,runtime.snapshot().is_empty())
	h.shell.windows.retire_layer(token,session)
	await h.frames(12)
	h.observations.interruption = [runtime.recovery(second),runtime.view(second).tasks.ask,owner.pending]
	h.check("last page lost",true,not runtime.recovery(second).is_empty() and runtime.talk_topics(session).is_empty() and not callback.call({"prompt":token,"response":"west"}).ok)
	h.check("one retry",true,runtime.retry(c.provider,runtime.episodes.control(second),"retry"))
	if not h.result().ok or not await _wait(h,"quest-response"): return
	view = h.shell.dungeon_message
	h.check("same command and prefix",true,runtime.view(second).tasks.ask==state.tasks.ask and runtime.talk_topics(session).is_empty() and owner.pending[second].operation==view.layer.data.quest)
	await _key(h,KEY_ENTER)
	var topic := "clue/%d/host"%second
	var facts: Dictionary = runtime.view(second).clues
	h.check("only exact resource published",true,view._page_index==1 and runtime.talk_topics(session).keys()==[topic] and facts.host.entity.id==actor and view.answers.keys()==["east","west","wait"] and view._selected=="")
	if not h.result().ok: return
	h.check("source page and distinct captions",true,view._scroll.get_child(0).text.contains("Will you help Éloi") and view.answers.west.text=="Listen" and view.answers.east.text=="Watch")
	var borrowed: Dictionary = runtime.talk_topics(session)[topic].retained
	borrowed.tokens.clear()
	borrowed.values.clear()
	h.check("detached clue",true,not runtime.talk_topics(session)[topic].retained.tokens.is_empty() and runtime.view(second).clues==facts)
	if h.rendered: await h.capture(h.host,"watch-second")
	await _key(h,KEY_ENTER)
	await _mouse(h,Vector2(8,8))
	h.check("no implicit answer",true,owner.current(view.layer.id) and view._selected=="" and view._armed=="")
	var at := Time.get_ticks_usec()
	h.check("refresh page two",true,p.switch_locale("fr"))
	h.observations.choice_us = Time.get_ticks_usec()-at
	await h.frames(4)
	h.check("localized second page",true,view._page_index==1 and view._scroll.get_child(0).text.contains("Avec Éloi") and view.answers.west.text==view.answers.east.text)
	await _controller(h)
	h.check("pad first","east",view._selected)
	const Pointer = preload("res://tests/pointer_focus_cases.gd")
	var ink: Color = view.answers.east.get_theme_stylebox("focus").border_color
	await Pointer.inspect(h,view.answers.east,"watch-pad",true,ink)
	var input: RefCounted = h.shell.action_input
	var prior: int = input.selected_controller
	input.connection_changed(77,true)
	input.connection_changed(78,true)
	input.select_controller(77)
	var pad := InputEventJoypadButton.new()
	pad.device = 77
	pad.button_index = JOY_BUTTON_A
	pad.pressed = true
	h.host.get_viewport().push_input(pad)
	h.check("selected pad arms", "east",view._armed)
	input.select_controller(78)
	pad.pressed = false
	h.host.get_viewport().push_input(pad)
	pad.device = 78
	h.host.get_viewport().push_input(pad)
	h.check("controller handoff cannot answer",true,view._armed=="" and owner.current(view.layer.id) and view._selected=="east")
	input.select_controller(prior)
	input.connection_changed(77,false)
	input.connection_changed(78,false)
	await _key(h,KEY_RIGHT)
	h.key(KEY_ENTER,true)
	h.check("held key refresh",true,p.switch_locale("en"))
	await h.frames(4)
	h.key(KEY_ENTER,false)
	h.check("retains second",true,view.answers.west.has_focus() and view._selected=="west" and view.answers.west.text=="Listen" and p.switch_locale("fr"))
	await h.frames(4)
	h.check("identical captions hold ID",true,view._selected=="west" and view.answers.west.has_focus() and runtime.view(second).clues==facts and runtime.view(second).tasks.ask==state.tasks.ask and _counters()==before)
	if not h.result().ok: return
	if h.rendered: await h.capture(h.host,"watch-selected")
	var art: RefCounted = h.host.controller.providers.creation_art
	var cues: int = art.click_submissions
	var west: Vector2 = view.answers.west.get_global_rect().get_center()
	Pointer.edge(h,west,true)
	await Pointer.inspect(h,view.answers.west,"watch-down",false,ink)
	h.check("mouse held through translation",true,view._armed=="west" and p.switch_locale("en"))
	await h.frames(4)
	Pointer.edge(h,view.answers.west.get_global_rect().get_center(),false)
	await Pointer.inspect(h,view.answers.west,"watch-reflow",false,ink)
	h.check("reflow discards the old edge",true,view._armed=="" and owner.current(view.layer.id) and view._selected=="west" and p.switch_locale("fr"))
	await h.frames(4)
	for missed in [Vector2(8,8),view.answers.east.get_global_rect().get_center()]:
		Pointer.edge(h,view.answers.west.get_global_rect().get_center(),true)
		Pointer.edge(h,missed,false)
		h.check("mismatched release ignored "+str(missed),true,owner.current(view.layer.id) and view._selected=="west" and view._armed=="" and not runtime.view(second).locals.chosen)
	h.check("one cue per valid press only",cues+3,art.click_submissions)
	if not h.result().ok: return
	var terms: Dictionary = owner.pending[second].message.duplicate(true)
	await _key(h,KEY_ESCAPE)
	var frozen: Dictionary = runtime.snapshot()
	var old_pending: Dictionary = owner.pending
	h.observations.deferred = frozen.get("presentations",[])
	h.check("defer only",true,owner.deferred() and not runtime.view(second).locals.chosen and c.gates.gameplay_input() and frozen.get("presentations",[]).size()==1 and not frozen.active.back().state.tasks.ask.claim.has("incarnation"))
	if not h.result().ok: return
	if FileAccess.file_exists(h.sandbox.path_join("play-quest")):
		await load("res://tests/quest_entry_cases.gd").write(h,"deferred")
		return
	var invalid := frozen.duplicate(true)
	invalid.presentations[0].actor = "different"
	invalid.erase("coherence")
	invalid.coherence = Cases.Runtime.Reconstruction.Hash.digest(invalid)
	h.check("bad terms and stale scope refused",true,not runtime.restore(c.provider,session,invalid) and not runtime.restore(c.provider,session+"-stale",frozen) and runtime.snapshot()==frozen)
	var at_restore := Time.get_ticks_usec()
	var restored: bool = runtime.restore(c.provider,session,frozen)
	h.observations.restore_choice_us = Time.get_ticks_usec()-at_restore
	h.check("detached deferral rebuilt asleep",true,restored and not is_same(old_pending,owner.pending) and runtime.snapshot()==frozen and not runtime._awake.has(second) and owner.active==0 and before==_counters())
	if not h.result().ok: return
	await _key(h,KEY_K)
	if not await _wait(h,"quest-response"): return
	view = h.shell.dungeon_message
	token = view.layer.id
	h.check("same terms after deferral",true,view._page_index==1 and owner.pending[second].message==terms and runtime.view(second).clues==facts and view.answers.west.text==view.answers.east.text and view.answers.keys()==["east","west","wait"])
	var old_token := token
	var required: Dictionary = runtime.snapshot()
	h.check("shown page settled",false,required.is_empty())
	var during_response := func(_answer: String,_data: Dictionary) -> Dictionary:
		return {"ok":false,"refused":runtime.snapshot().is_empty() and not runtime.restore(c.provider,session,required)}
	var blocked: Dictionary = h.shell.windows.respond(old_token,"west",during_response)
	h.check("cannot replace during answer callback",true,blocked.get("refused",false) and owner.current(old_token) and runtime.snapshot()==required and before==_counters())
	if not h.result().ok: return
	h.check("shown unanswered rebuilt",true,runtime.restore(c.provider,session,required))
	h.check("old display retired",false,callback.call({"prompt":old_token,"response":"west"}).ok)
	if not h.result().ok or not await _wait(h,"quest-response"): return
	view = h.shell.dungeon_message
	token = view.layer.id
	h.check("new token terms and no replay",true,old_token!=token and view._page_index==1 and owner.pending[second].message==terms and runtime.snapshot()==required and before==_counters() and runtime.view(second).clues==facts)
	if h.rendered: await h.capture(h.host,"watch-restored")
	h.observations.mouse = [view.answers.west.get_global_rect(),view._shown,view._page_index]
	await _mouse(h,view.answers.west.get_global_rect().get_center())
	h.observations.mouse.append(runtime.view(second).locals)
	if not await _wait(h,"information"): return
	h.check("duplicate input rejected",false,callback.call({"prompt":token,"response":"east"}).ok)
	h.check("only one shown",true,runtime.view(second).shown=={"43":true} and runtime.view(second).locals.chosen and not runtime.view(second).locals.refused and runtime.view(second).journal==["43"])
	var required_ack: Dictionary = runtime.snapshot()
	var ack: String = h.shell.windows.top().id
	h.check("required acknowledgement rebuilt",true,not required_ack.is_empty() and runtime.restore(c.provider,session,required_ack) and h.shell.windows.top().id!=ack and not owner.respond({"prompt":ack,"response":"ok"}).ok)
	if not h.result().ok or not await _wait(h,"information"): return
	await _key(h,KEY_ENTER)
	await h.frames(10)
	state = runtime.view(second)
	h.observations.consequence = [state.locals,state.tasks.listen,state.clues,_counters(),before]
	h.check("answer assignment once",true,state.locals.refused and not state.locals.accepted and not state.locals.waited and state.tasks.listen.run==1 and not runtime.view(first).locals.chosen and owner.pending.is_empty() and before==_counters() and c.gates.gameplay_input())
	if not h.result().ok: return
	await _key(h,KEY_K)
	if not await _journal(h): return
	var journal: Control = runtime.journal.view
	h.check("reopen earned journal",true,journal.visible_text.contains("Éloi keeps watch.") and runtime.view(second).clues==facts and journal.visible_text.contains("La veille nocturne"))
	await _key(h,KEY_F)
	h.check("stock title browsing",true,journal._edit.is_empty() and journal.keys.has(["active",second,"title"]) and p.switch_locale("en"))
	await h.frames(5)
	h.check("localized browsing refreshed",true,not journal.visible_text.contains("La veille nocturne") and p.switch_locale("fr"))
	await h.frames(5)
	h.check("localized title returned",true,journal.visible_text.contains("La veille nocturne") and before==_counters() and state==runtime.view(second))
	await _key(h,KEY_ESCAPE)
	var image: Dictionary = runtime.snapshot()
	h.check("settled earned entries reconstruct",true,not image.is_empty() and runtime.restore(c.provider,session,image) and runtime.view(second)==state)
	h.check("ordinary Talk after prompts",true,p.switch_locale("en") and runtime.release(c.provider,session,first) and runtime.drop(c.provider,session,second,"ask") and runtime.authorize_talk(c.provider,session,second,row.actor,"both","Good evening."))
	if not h.result().ok: return
	var permission: Dictionary = runtime._talk
	h.check("permission relinked before Talk",true,runtime.restore(c.provider,session,runtime.snapshot()) and permission==runtime._talk and not is_same(permission,runtime._talk))
	if not h.result().ok: return
	await room_case._choose(h,row,KEY_4)
	await _key(h,KEY_T)
	await _key(h,KEY_A)
	view = h.shell.talk_view
	h.check("exposed in ordinary Talk",true,is_instance_valid(view) and view.ids.has(topic))
	if not h.result().ok: return
	for i in view.ids.find(topic)+1: await _key(h,KEY_DOWN)
	await _key(h,KEY_O)
	h.check("ordinary knowledge check",true,view.selected==topic and view.transcript.back().id==topic and runtime.view(second).clues==facts and c.conversation.memory[actor].knowledge.has(topic))
	if h.rendered: await h.capture(h.host,"watch-topic")
	await _key(h,KEY_G)
	await h.frames(6)
	h.check("topic released",true,runtime.release(c.provider,session,second) and runtime.talk_topics(session).is_empty() and not c.conversation.memory.get(actor,{}).get("knowledge",{}).has(topic))
	if not h.result().ok: return
	await _binary(h)

func _binary(h) -> void:
	var bell := Cases.PACK+"watchbell"
	var first := _start(h,bell)
	var second := _start(h,bell)
	if not await _wait(h,"quest-response"): return
	h.check("committed enqueue order",true,runtime.messages.active==first and runtime.view(second).resume<0)
	if h.rendered: await h.capture(h.host,"watch-binary")
	await _key(h,KEY_ESCAPE)
	if not await _wait(h,"quest-response"): return
	h.check("cancel skips suffix",true,not runtime.view(first).locals.finished and runtime.messages.active==second)
	await _key(h,KEY_N)
	await h.frames(8)
	var s: Dictionary = runtime.view(second)
	h.check("explicit decline",true,s.locals.finished and s.locals.refused and not s.locals.accepted and runtime.release(c.provider,session,first) and runtime.release(c.provider,session,second))
	if not h.result().ok: return
	var stale := _start(h,bell)
	if not await _wait(h,"quest-response"): return
	h.check("lost target",true,runtime.drop(c.provider,session,stale,"ring"))
	await _key(h,KEY_Y)
	await h.frames(8)
	s = runtime.view(stale)
	h.check("lost target never redirects",true,not s.locals.finished and not s.locals.accepted and not s.locals.refused and runtime.messages.pending.is_empty() and runtime.release(c.provider,session,stale) and c.gates.gameplay_input() and not runtime.capture_blocked())

	if not h.result().ok: return
	var timed := _start(h,Cases.PACK+"watchhour")
	if not await _wait(h,"quest-response"): return
	h.check("activation not automatic",true,runtime.view(timed).clues.is_empty() and runtime.view(timed).tasks["$entry"].next==1)
	await _key(h,KEY_RIGHT)
	await _key(h,KEY_ENTER)
	if not await _wait(h,"quest-response"): return
	var clue: Dictionary = runtime.view(timed).clues
	h.check("activation reaches only linked resource",true,clue.keys()==["host"] and runtime.view(timed).tasks["$entry"].next==2)
	await _key(h,KEY_RIGHT)
	await _key(h,KEY_ENTER)
	if not await _wait(h,"quest-response"): return
	h.check("redelivery grants nothing and notice follows",true,clue==runtime.view(timed).clues and runtime.view(timed).tasks["$entry"].next==4 and h.shell.dungeon_message.answers.has("yes"))
	var old: String = h.shell.windows.top().id
	await _key(h,KEY_ESCAPE)
	var pending: Dictionary = runtime.snapshot()
	var clocks: Dictionary = runtime.view(timed).clocks
	h.check("deferred deadline and activation survive",true,not pending.is_empty() and runtime.restore(c.provider,session,pending) and clocks==runtime.view(timed).clocks and runtime.view(timed).clues==clue and runtime.messages.active==0)
	for i in 420:
		if not runtime.outcome(timed).is_empty(): break
		await h.frames(1)
	h.check("deferred expiry hands off to TIME",true,runtime.outcome(timed).get("status")=="failure" and runtime.messages.pending.is_empty() and not runtime.messages.respond({"prompt":old,"response":"yes"}).ok and runtime.talk_topics(session).is_empty() and c.gates.gameplay_input())

func _clue_links(h,id: int) -> bool:
	await _key(h,KEY_K)
	if not await _journal(h): return false
	var journal: Control = runtime.journal.view
	var map: Control = h.shell.place_map
	var state: Dictionary = runtime.view(id)
	var controls := preload("res://tests/map_cases.gd").new()
	var before := controls._effects(h)
	h.check("objective removed and no implicit target",true,state.objectives.is_empty() and not state.earned["4"].has("link") and journal.visible_text.contains("Burgley") and not journal.visible_text.contains("Objective"))
	if not h.result().ok: return false
	if not await _work_title(h,journal,id): return false
	await _key(h,KEY_DOWN)
	h.check("browse earned clue",true,not journal.results and journal.anchor()==["active",id,"1"] and journal._record.text.contains("Burgley"))
	var request: Dictionary = runtime.journal.map_request(journal.anchor())
	h.observations.request = [request,state.earned["1"],c.world.discovery.site(session,state.earned["1"].link.site)]
	h.check("unmodified authorization",true,request.get("site")=="packs/classic#place-04329" and c.provider.authorizes_map_link(request))
	if not h.result().ok: return false
	for edit in [{"character":"foreign"},{"ticket":-1},{"session":"stale"},{"site":Cases.PACK+"secret"},{"pixel":[112,159]},{"layout":"moved"},{"entry":["active",id,"4"]}]:
		var refused: Dictionary = h.shell.open_map_link(c.provider,request.merged(edit,true))
		h.check("reject changed link "+str(edit),true,not refused.ok and refused.get("kind")!="travel_indoors" and not is_instance_valid(journal._map_notice))
	map.preferences_scope = session
	map.filters = {"towns":true}
	var filters: Dictionary = map.filters.duplicate()
	var denied: bool = not c.world.outdoors() and h.indoor_map!="installed"
	var wording: String = h.map_factory.TRANSLATED if h.indoor_map=="loose" else controls.INDOORS
	for msg in ["1","2","3"]:
		var anchor: Array = journal.anchor()
		var count: int = journal.layouts
		if denied:
			var target: Dictionary = runtime.journal.map_request(anchor)
			h.check("authorized indoor clue "+msg,true,anchor==["active",id,msg] and target.get("precision")==("partial" if msg=="2" else "exact") and c.provider.authorizes_map_link(target))
			if not h.result().ok or not await controls.denied_link(h,journal,"clue-indoor-"+msg,wording): return false
			h.check("unchanged clue and filters "+msg,true,before==controls._effects(h) and runtime.view(id)==state and filters==map.filters)
			await _key(h,KEY_DOWN)
			continue
		await _key(h,KEY_M)
		var ok: bool = map.active()
		h.observations["map_"+msg] = [ok,journal._notice,map.dialog.kind,journal.anchor()]
		h.check("map opened "+msg,true,ok and anchor==["active",id,msg] and not journal.visible)
		if not h.result().ok: return false
		var preview: Dictionary = map.destinations.preview()
		if msg=="1": h.check("explicit filtered link",true,map.destinations.hidden.has("towns") and not map.pins.any(func(pin): return pin.id==request.site))
		if msg=="2": h.check("partial region only",true,not map._origin_link.has("pixel") and not preview.ok and not map.surface.identify.is_finite() and map.dialog.kind=="missing")
		else: h.check("exact identity "+msg,true,preview.get("site")==state.earned[msg].link.site and map.dialog.kind=="preview")
		var at_idle := Time.get_ticks_usec()
		for i in 32: journal._process(0.016)
		h.observations["covered_32_us_"+msg] = Time.get_ticks_usec()-at_idle
		if h.rendered: await h.capture(h.host,"journal-map-"+msg)
		await _key(h,KEY_ESCAPE)
		await _key(h,KEY_M)
		h.check("map return "+msg,true,journal.current() and journal.anchor()==anchor and journal.query=="" and journal.buttons.body.has_focus() and journal.layouts==count and filters==map.filters and controls._effects(h)==before)
		if not h.result().ok: return false
		if h.rendered and msg=="1": await h.capture(h.host,"journal-map-return")
		await _key(h,KEY_DOWN)
	h.check("text remains text",true,not journal.buttons.map.visible and runtime.view(id)==state)
	await _key(h,KEY_DOWN)
	var expiring: Dictionary = runtime.journal.map_request(journal.anchor())
	await _key(h,KEY_M)
	h.check("disclosure live",true,expiring.get("site")==Cases.PACK+"fading" and c.provider.authorizes_map_link(expiring) and (map.active() if not denied else journal.current() and is_instance_valid(journal._map_notice) and not map.active()))
	if not h.result().ok: return false
	# Controlled loss of this grant through WORLD's expiry operation.
	# The original grant came only from the authored reveal above.
	c.world.discovery._remove("sites",expiring.site,"quest/earned")
	await h.frames(12)
	h.check("expired link cannot give indoor feedback",true,h.shell.open_map_link(c.provider,expiring)=={"ok":false})
	h.check("expired disclosure retires preview",true,not map.active() and journal.current() and journal.anchor()==["active",id,"5"] and not c.provider.authorizes_map_link(expiring) and journal._notice==journal._text("unknown") and journal.visible_text.contains("lost trail") and runtime.view(id)==state)
	if not h.result().ok: return false
	await _key(h,KEY_ESCAPE)
	h.check("stock Back closes",true,not is_instance_valid(runtime.journal.view))
	h.check("retired parent rejected",false,c.provider.authorizes_map_link(request))
	return h.result().ok

# The legacy capture_blocked() includes settled journal outcomes.
func _only_clue_outcome() -> bool:
	var outcome: Dictionary = runtime.outcome(1)
	return runtime._outcomes.keys()==[1] and outcome.get("definition")==Cases.PACK+"clue" and outcome.get("status")=="abandoned" and runtime._instances.is_empty() and runtime.sites.observers.is_empty()

func _knowledge(h) -> void:
	var d: RefCounted = c.world.discovery
	var fresh: bool = not h.expected.has("earned_flags")
	var flags: String = c.dungeon_flags.save_revision(session)
	var serial: int = c.world.spatial._transition
	if fresh:
		h.check("no initial clue",true,not d.exact(session,Cases.PACK+"secret") and d.site(session,Cases.PACK+"rumor").precision=="none")
		if not h.result().ok: return
		var id := _start(h,Cases.PACK+"clue")
		if not h.result().ok: return
		await h.frames(10)
		if FileAccess.file_exists(h.sandbox.path_join("play-quest")):
			var request := Cases.request(c,sequence+1,Cases.PACK+"crossing","",0)
			var started: Dictionary = runtime.start(c.provider,request)
			h.check("companion recurrence",true,started.get("instance")==2 and runtime.acknowledge(c.provider,session,sequence+1))
			if not h.result().ok: return
			await load("res://tests/quest_entry_cases.gd").write(h,"knowledge")
			return
		if not await _clue_links(h,id): return
		# Native continuation accounts for every allocated quest. End the
		# fixture through QUEST so only its outcome survives the save.
		h.check("earned, no entry",true,runtime.view(id).journal==["1","2","3","4","5"] and runtime.view(id).tasks.arrive.run==0 and runtime.abandon(c.provider,session,id,"end-search"))
		await h.frames(10)
		h.expected.earned_flags = flags
	else:
		h.check("no notification on load",true,notifications.is_empty())
	h.check("only the settled Clue outcome",true,_only_clue_outcome())
	h.check("no outstanding work",true,not runtime._busy and runtime.messages.active==0 and not runtime.social.blocked() and c.placed_people.guild.stage not in ["getting","jobs","job"] and runtime._pending.is_empty() and runtime._deliveries.is_empty() and runtime._flags.is_empty() and runtime._history.is_empty())
	for key in ["secret","rumor","words"]:
		var read: Dictionary = d.site(session,Cases.PACK+key)
		h.check("knowledge "+key,{"secret":"exact","rumor":"partial","words":"none"}[key],read.get("precision"))
	h.check("flags and no crossing",true,h.expected.earned_flags==c.dungeon_flags.save_revision(session) and c.world.spatial._transition==serial)
	if fresh and h.result().ok: await h._save("occupied")

class NoRoom extends "res://scripts/item/capacity.gd":
	var checked := 0
	func projection(owner: Object, request: Dictionary, container: Dictionary, plan: Dictionary = {}) -> Dictionary:
		var actual := super.projection(owner,request,container,plan)
		if actual.ok and request.get("action")=="quest":
			actual.capacity = actual.load
			checked += 1
		return actual

class LostItemReply extends "res://scripts/quest/execution_ports.gd":
	var commits := 0
	var lookups := 0
	var last := {}
	var block_cleanup := false
	var cleaned := []
	func cleanup(op: Dictionary,reconcile: bool) -> Dictionary:
		cleaned.append(op.owner)
		if block_cleanup and op.owner=="item": return {"session":op.session,"id":op.id,"kind":"rejected"}
		return super.cleanup(op,reconcile)

	func effect(op: Dictionary,reconcile: bool) -> Dictionary:
		var at := Time.get_ticks_usec()
		var answer := super.effect(op,reconcile)
		last = {"us":Time.get_ticks_usec()-at,"operation":op,"answer":answer}
		if op.command=="@quest:deliver" and answer.get("kind")=="committed":
			if reconcile: lookups += 1
			else:
				commits += 1
				return {}
		return answer

func _resources(h,room_case,row: Dictionary,other: Dictionary) -> void:
	var port := LostItemReply.new(c)
	port.shell = runtime.ports.shell
	runtime.ports = port
	var id := _start(h,Cases.PACK+"dispatch")
	if not h.result().ok: return
	await h.frames(12)
	var state: Dictionary = runtime.view(id)
	h.observations.grant = [state,port.last]
	h.check("real grant and two scoped actors",true,state.objects.has("letter") and state.actors=={"sender":actor,"recipient":other.actor} and c.items.quest.links.size()==1 and c.items.quest.pending.is_empty())
	if not h.result().ok: return
	var letter: Dictionary = state.objects.letter
	var actual: Dictionary = c.items.inspect(session,letter)
	h.check("real carried letter",true,actual.ok and actual.record.custody.container==c.items.quest.inventory().container.id and c.items.quest.current(actual.record) and c.items.quest.can_read(actual.record) and c.items.ordinary_encounter_state(session).ok)
	h.check("ordinary predicate excludes letter",0,c.items.objective_units(actual.record,"exact",actual.record.definition.record,runtime.now()))
	h.check("active still requires valid target",true,runtime.has_native_state() and not c.saves.capture(c.saves.save_request({})).ok)
	if not h.result().ok: return
	await _sample(h,"bound")
	if not await _use_letter(h,actual.record): return
	await h.frames(10)
	h.check("one committed read",true,runtime.view(id).locals.opened and runtime.view(id).tasks.read.run==1)
	await room_case._choose(h,row,KEY_4)
	h.check("sender service menu",actor,c.conversation.menu.get("actor"))
	if not h.result().ok: return
	await _key(h,KEY_T)
	await _key(h,KEY_G)
	await h.frames(10)
	h.check("lookalike only observes",true,runtime.view(id).locals.greeted and c.items.inspect(session,letter).ok and port.commits==0)
	if not h.result().ok: return
	await room_case._clear_feedback(h)
	await room_case._choose(h,other,KEY_4)
	if not await _wait(h,"quest-choice"): return
	h.check("focused confirmation",true,h.shell.dungeon_message.picker.buttons[0].has_focus() and h.shell.windows.top().data.labels.size()==1)
	if h.rendered: await h.capture(h.host,"letter-review")
	await _key(h,KEY_ESCAPE)
	h.check("cancel preserves exact letter",true,c.items.inspect(session,letter)==actual and not c.placed_people.held(other.actor))
	if not h.result().ok: return
	await room_case._choose(h,other,KEY_4)
	if not await _wait(h,"quest-choice"): return
	h.check("change permission during review",true,c.placed_people.restrict_actor(runtime,other.actor,"muted",true))
	await _key(h,KEY_ENTER)
	h.check("stale choice releases hold",true,port.commits==0 and not c.placed_people.held(other.actor) and c.items.inspect(session,letter)==actual)
	h.check("restore permission",true,c.placed_people.restrict_actor(runtime,other.actor,"muted",false))
	if not h.result().ok: return
	await room_case._clear_feedback(h)
	if not await room_case._return(h): return
	other = c.placed_people.live.rows[room_case.EXTRA_PERSON]
	h.check("same person and custody on return",true,runtime.view(id).actors.recipient==other.actor and c.items.inspect(session,letter)==actual)
	if not h.result().ok: return
	await room_case._choose(h,other,KEY_4)
	if not await _wait(h,"quest-choice"): return
	var stale: Dictionary = runtime._choice.offer.duplicate(true)
	var hide: int = c.gates.acquire("missing-hud",session,["hud"])
	await _key(h,KEY_ENTER)
	await h.frames(12)
	c.gates.release(hide,"missing-hud")
	h.observations.transfer = [runtime.view(id),port.last]
	h.check("one transfer despite lost answer",true,port.commits==1 and not c.items.inspect(session,letter).ok and runtime.recovery(id).get("kind")=="uncertain" and not c.placed_people.confirm(runtime,stale).ok)
	if not h.result().ok: return
	if FileAccess.file_exists(h.sandbox.path_join("play-quest")):
		await load("res://tests/quest_entry_cases.gd").write(h,"handin")
		return
	var image: Dictionary = runtime.snapshot()
	var tampered := image.duplicate(true)
	tampered.active[0].state.objects.letter.number = "9999"
	tampered.erase("coherence")
	tampered.coherence = runtime.Reconstruction.Hash.digest(tampered)
	h.check("altered instance rejected",true,not runtime.restore(c.provider,session,tampered) and runtime.snapshot()==image)
	h.check("reconstruct in flight",true,not image.is_empty() and runtime.restore(c.provider,session,image))
	if not h.result().ok: return
	var control: Dictionary = runtime.episodes.control(id)
	if not await _resolve_in_journal(h,id,"active","check"): return
	h.check("reconcile exact ITEM result",true,not runtime.retry(c.provider,control,"check"))
	await h.frames(12)
	h.observations.resolved = [runtime.outcome(id),port.last,runtime.recovery(id)]
	h.check("one outcome, no receipts",true,port.commits==1 and port.lookups==1 and runtime.outcome(id).get("status")=="success" and runtime.outcome(id).journal==["1"] and c.items.quest.links.is_empty() and c.items.quest.pending.is_empty() and c.placed_people.reservations.is_empty() and runtime._cleanup.is_empty())
	if not h.result().ok: return
	await _sample(h,"released")
	await _dispositions(h,port)
	if not h.result().ok: return
	runtime.ports = preload("res://scripts/quest/execution_ports.gd").new(c)
	runtime.ports.shell = port.shell
	await _books(h,room_case,other)
	if h.result().ok: await _deputy(h,room_case)
	if h.result().ok: await _arsenal(h,room_case,other)

func _arsenal(h,room_case,other: Dictionary) -> void:
	# The pre-quest save has multiple kinds of ordinary weapon. A selection
	# spanning two different definitions must settle together or not at all.
	var id := _start(h,Cases.PACK+"arsenal")
	if not h.result().ok: return
	await h.frames(10)
	await room_case._choose(h,other,KEY_4)
	if not await _wait(h,"quest-choice"): return
	var units: Array = runtime._choice.offer.candidates[str(id)].units
	h.observations.weapons = units
	h.check("whole category review",true,units.size()>9 and units.size()==h.shell.dungeon_message.picker.buttons.size())
	if not h.result().ok: return
	var picker: Control = h.shell.dungeon_message.picker
	await _key(h,KEY_END)
	h.check("last row focused",true,picker.buttons.back().has_focus() and picker.scroll_index==units.size()-9)
	if h.rendered: await h.capture(h.host,"hand-in-scroll")
	await _key(h,KEY_HOME)
	h.check("return to first",true,picker.buttons.front().has_focus() and picker.scroll_index==0)
	await _key(h,KEY_ENTER)
	if not await _wait(h,"quest-choice"): return
	h.check("one unit cannot commit",true,units.size()==h.shell.dungeon_message.picker.buttons.size()+1 and runtime.view(id).delivered.is_empty())
	await _key(h,KEY_ESCAPE)
	h.check("cancel restores input and both items",true,c.gates.gameplay_input() and c.items.inspect(session,units[0].id).ok and c.items.inspect(session,units[1].id).ok and not c.placed_people.held(other.actor))
	if not h.result().ok: return
	await room_case._choose(h,other,KEY_4)
	if not await _wait(h,"quest-choice"): return
	var first: Dictionary = c.items.inspect(session,units[0].id).record
	var different := -1
	for i in range(1,units.size()):
		if c.items.inspect(session,units[i].id).record.definition!=first.definition:
			different = i
			break
	h.check("mixed alternatives",true,different>0 and units==runtime._choice.offer.candidates[str(id)].units)
	if not h.result().ok: return
	await _key(h,KEY_ENTER)
	if not await _wait(h,"quest-choice"): return
	for i in different-1: await _key(h,KEY_DOWN)
	await _key(h,KEY_ENTER)
	await h.frames(12)
	var correct := true
	for i in units.size():
		if c.items.inspect(session,units[i].id).ok!=(i not in [0,different]): correct = false
	h.check("exact two removed atomically",true,correct and runtime.outcome(id).get("status")=="success" and c.items.quest.pending.is_empty())

func _deputy(h,room_case) -> void:
	var npc: RefCounted = c.placed_people
	var original: Dictionary = npc.people[actor].duplicate(true)
	var row: Dictionary = npc.live.rows[room_case.CLERK]
	sequence += 1
	var result: Dictionary = runtime.start(c.provider,Cases.request(c,sequence,Cases.PACK+"deputy","",0))
	h.observations.deputy = [result,npc.changes.duplicate(true),actor,row.actor]
	h.check("successor activation",true,result.get("kind")=="committed" and runtime.acknowledge(c.provider,session,sequence))
	if not h.result().ok: return
	var id: int = result.instance
	var deputy: String = row.actor
	h.check("deputy owns assignment only",true,deputy!=actor and runtime.view(id).actors.clerk==deputy and row.provider and npc.people[actor]==original and npc.people[deputy].service.is_empty() and runtime.restore(c.provider,session,runtime.snapshot()))
	if not h.result().ok: return
	var offer: Dictionary = await room_case._choose(h,row,KEY_4)
	h.check("deputy service menu",deputy,c.conversation.menu.get("actor"))
	if not h.result().ok: return
	await _key(h,KEY_T)
	await _key(h,KEY_G)
	await h.frames(10)
	h.check("same service, new actor",true,offer.get("route")=="service" and offer.service.provider==deputy and offer.service.owner==original.service.owner and runtime.view(id).locals.met)
	await room_case._clear_feedback(h)
	h.check("end substitution",true,runtime.abandon(c.provider,session,id,"clerk-returns"))
	await h.frames(12)
	h.check("original returns, no inherited history",true,row.actor==actor and row.provider and npc.people[actor]==original and npc.changes.is_empty() and npc._replacements.is_empty() and not npc.confirm(runtime,offer).ok)

func _resolve_in_journal(h,id: int,tab: String,action: String) -> bool:
	await _key(h,KEY_K)
	if not await _journal(h,tab): return false
	var book: Control = runtime.journal.view
	var target := [tab,id,"title"]
	if target not in book.keys:
		h.check("required record "+tab,true,false)
		return false
	for i in book.keys.find(target): await _key(h,KEY_DOWN)
	var option := action+"/"+str(id)
	if h.rendered and FileAccess.file_exists(h.sandbox.path_join("resume-quest.json")):
		await h.capture(h.host,"journal-"+action)
	h.check("one eligible action "+action,true,book.anchor()==target and book._record.actions.keys()==[option] and book._record.text.contains(runtime.journal.label("cleanup" if tab=="history" else ("action" if action=="retry" else "uncertain"))))
	if not h.result().ok: return false
	await _key(h,KEY_ENTER)
	if not await _wait(h,"quest-choice"): return false
	if h.rendered and FileAccess.file_exists(h.sandbox.path_join("resume-quest.json")):
		await h.capture(h.host,"actions-"+action)
	h.check("only outstanding work "+action,["cancel",option],h.shell.windows.top().data.responses)
	await _key(h,KEY_DOWN)
	await _key(h,KEY_ENTER)
	return h.result().ok

func _dispositions(h,port) -> void:
	var id := _start(h,Cases.PACK+"cache")
	if not h.result().ok: return
	await h.frames(10)
	var parcel: Dictionary = runtime.view(id).objects.parcel
	port.block_cleanup = true
	port.cleaned.clear()
	h.check("unloaded exact custody",true,c.items.inspect(session,parcel).record.custody.owner=="quest" and c.quest_members.rows.is_empty() and runtime.abandon(c.provider,session,id,"abandon-cache"))
	await h.frames(12)
	var ended: Dictionary = runtime.outcome(id)
	var image: Dictionary = runtime.snapshot()
	h.observations.cleanup = [ended,runtime.recovery(id),port.cleaned.duplicate()]
	h.check("only failed item remains",true,ended.get("status")=="abandoned" and ended.journal==["1"] and runtime.view(id).is_empty() and runtime.recovery(id).get("step")==1 and c.quest_members.roles.is_empty() and c.items.inspect(session,parcel).ok)
	if not h.result().ok: return
	port.block_cleanup = false
	if FileAccess.file_exists(h.sandbox.path_join("play-quest")):
		await load("res://tests/quest_entry_cases.gd").write(h,"cleanup")
		return
	h.check("restore item cleanup",true,runtime.restore(c.provider,session,image))
	var token: Dictionary = runtime.episodes.control(id)
	if not await _resolve_in_journal(h,id,"history","retry"): return
	h.check("resume exact cleanup",true,not runtime.retry(c.provider,token,"retry") and runtime.outcome(id)==ended and runtime._cleanup.is_empty() and not c.items.inspect(session,parcel).ok and port.cleaned==["members","item","item"])
	if not h.result().ok: return
	var view: RefCounted = h.shell.view
	var facing: Dictionary = view.capture_facing(session)
	facing.yaw = wrapf(facing.yaw+180.0,-180.0,180.0)
	view.place_facing(session,facing)
	var first := _start(h,Cases.PACK+"hold")
	var second := _start(h,Cases.PACK+"hold")
	if not h.result().ok: return
	await h.frames(10)
	await _sample(h,"overlap")
	var npc: RefCounted = c.placed_people
	var other: String = runtime.view(first).actors.other
	h.observations.restricted = [runtime.view(first).restrictions,npc._flags(actor),npc._flags(other),npc._by_actor[other].active]
	h.check("independent claims",true,npc._flags(actor).has("muted") and npc._flags(other).has("hidden") and not npc._by_actor[other].active and runtime.abandon(c.provider,session,first,"first"))
	if not h.result().ok: return
	await h.frames(12)
	h.check("other scope survives",true,npc._flags(actor).has("muted") and npc._flags(other).has("hidden") and runtime.restore(c.provider,session,runtime.snapshot()) and runtime.abandon(c.provider,session,second,"second"))
	for tick in 48:
		await h.frames(1)
		if npc._by_actor[other].active: break
	h.observations.released = [npc._flags(actor),npc._flags(other),npc._by_actor[other].active,npc.live._pending,runtime.view(second),runtime.outcome(second)]
	h.check("last scope releases",true,not npc._flags(actor).has("muted") and npc._by_actor[other].active and npc._scoped.is_empty())
	if not h.result().ok: return
	var owner: RefCounted = c.items.capacity
	var full := NoRoom.new(c.items)
	c.items.capacity = full
	var test := _start(h,Cases.PACK+"copy")
	await h.frames(12)
	c.items.capacity = owner
	h.observations.full = [full.checked,runtime.view(test)]
	h.check("actual acquisition capacity rejected",true,full.checked>0 and runtime.recovery(test).get("kind")=="rejected" and runtime.view(test).objects.is_empty() and c.items.quest.links.is_empty())
	if h.result().ok:
		h.check("abandon denied grant",true,runtime.retry(c.provider,runtime.episodes.control(test),"abandon"))
		await h.frames(12)

func _use_letter(h,record: Dictionary) -> bool:
	var inv: RefCounted = h.shell.inventory_view
	var input := preload("res://tests/reading_inventory_cases.gd").new()
	input._host = weakref(h)
	await _key(h,KEY_B)
	h.check("stock inventory",true,inv.active())
	if not h.result().ok or not await input._click("filter-misc") or not await input._click("mode-remove"): return false
	var key := input._key(record)
	if not await input._click(key): return false
	h.observations.blocked = [inv.feedback,inv.notice]
	h.check("blocked stock removal",true,inv.feedback=="You cannot remove this item." and c.items.inspect(session,record.id).record==record)
	if not h.result().ok: return false
	if h.rendered: await h.capture(h.host,"protected")
	await _key(h,KEY_ESCAPE)
	if not await input._click("mode-use") or not await input._click(key): return false
	await h.frames(5)
	h.observations.reading = [inv.feedback,inv.notice]
	var reader: Control = c.world.readables._view
	h.check("permitted book opens paused",true,is_instance_valid(reader) and reader.current() and not c.gates.simulation())
	if not h.result().ok: return false
	await _key(h,KEY_ESCAPE)
	h.check("reader returns focus",true,inv.active() and inv.mode=="use" and inv.buttons.get(key)==h.host.get_viewport().gui_get_focus_owner() and c.items.inspect(session,record.id).record==record)
	await _key(h,KEY_ESCAPE)
	return h.result().ok

func _copy(h) -> Dictionary:
	var id := _start(h,Cases.PACK+"copy")
	if not h.result().ok: return {}
	await h.frames(12)
	var book: Dictionary = runtime.view(id).objects.get("copy",{})
	h.check("linked copy",true,not book.is_empty() and runtime.abandon(c.provider,session,id,"return-copy"))
	if not h.result().ok: return {}
	var record: Dictionary = c.items.inspect(session,book).record
	await h.frames(12)
	record.state.quest = false
	record.revision += 1
	h.check("permanent in place",true,runtime.outcome(id).get("status")=="abandoned" and c.items.inspect(session,book).get("record")==record and c.items.quest.links.is_empty())
	return book

func _books(h,room_case,other: Dictionary) -> void:
	var books := []
	for i in 2:
		books.append(await _copy(h))
		if not h.result().ok: return
	sequence += 1
	var serial: int = runtime._serial
	var rejected: Dictionary = runtime.start(c.provider,Cases.request(c,sequence,Cases.PACK+"exchange",actor,faction))
	h.observations.ambiguous = rejected
	h.check("ambiguous existing admission has no effects",true,rejected.kind=="item_binding_failed" and runtime.acknowledge(c.provider,session,sequence) and runtime._serial==serial and c.items.quest.links.is_empty() and c.placed_people.reservations.is_empty())
	if not h.result().ok: return
	var id := _start(h,Cases.PACK+"library")
	if not h.result().ok: return
	await h.frames(10)
	await room_case._choose(h,other,KEY_4)
	if not await _wait(h,"quest-choice"): return
	var offer: Dictionary = runtime._choice.offer.duplicate(true)
	var proposed: Array = offer.candidates[str(id)].units
	h.observations.proposal = proposed
	h.check("two ordinary units offered",true,proposed.size()==2 and proposed[0].id!=proposed[1].id and proposed[0].id in books and proposed[1].id in books)
	if not h.result().ok: return
	for button: Button in h.shell.dungeon_message.picker.buttons:
		var font := button.get_theme_font("font")
		var width := font.get_string_size(button.text,HORIZONTAL_ALIGNMENT_LEFT,-1,button.get_theme_font_size("font_size")).x
		h.check("full numbered book fits",true,width<=button.size.x and button.clip_text)
	if h.rendered: await h.capture(h.host,"ordinary")
	await _key(h,KEY_DOWN)
	await _key(h,KEY_ENTER)
	if not await _wait(h,"quest-choice"): return
	h.check("localized partial control",true,h.shell.windows.top().data.labels.back()=="Donner 1" and c.items.inspect(session,books[0]).ok and c.items.inspect(session,books[1]).ok)
	await _key(h,KEY_ENTER)
	await h.frames(12)
	h.observations.partial = runtime.view(id)
	h.check("partial committed exactly once",true,runtime.view(id).get("delivered")=={"books":2} and not c.placed_people.confirm(runtime,offer).ok and not c.items.inspect(session,books[0]).ok and not c.items.inspect(session,books[1]).ok and c.items.quest.pending.is_empty())
	if not h.result().ok: return
	h.check("restore partial",true,runtime.restore(c.provider,session,runtime.snapshot()))
	if not h.result().ok: return
	for i in 2:
		books.append(await _copy(h))
		if not h.result().ok: return
	await room_case._choose(h,other,KEY_4)
	if not await _wait(h,"quest-choice"): return
	var choices: Array = runtime._choice.offer.candidates[str(id)].units
	await _key(h,KEY_DOWN)
	await _key(h,KEY_ENTER)
	await h.frames(10)
	h.check("second selected, first retained",true,runtime.outcome(id).get("status")=="success" and c.items.inspect(session,choices[0].id).ok and not c.items.inspect(session,choices[1].id).ok and c.items.quest.pending.is_empty())

	if not h.result().ok: return
	id = _start(h,Cases.PACK+"exchange")
	if not h.result().ok: return
	await h.frames(10)
	var prior: Dictionary = choices[0].id
	h.check("existing exact link",true,runtime.view(id).objects.get("copy")==prior and c.items.quest.links.size()==1)
	if not h.result().ok: return
	var input := preload("res://tests/reading_inventory_cases.gd").new()
	input._host = weakref(h)
	await _key(h,KEY_B)
	if not await input._click("filter-misc") or not await input._click("mode-use") or not await input._click(input._key(c.items.inspect(session,prior).record)): return
	await _key(h,KEY_ESCAPE)
	await h.frames(12)
	h.observations.exchange = runtime.view(id)
	var found := []
	var access: Dictionary = c.items.quest.inventory()
	for key in c.items.collections._members[c.items._id_key(access.container.id)]:
		var item: Dictionary = c.items._possessions[key]
		if item.profile=="book-0": found.append(item)
	h.check("one new ordinary copy",true,not c.items.inspect(session,prior).ok and found.size()==1 and found[0].id!=prior and not found[0].state.quest and runtime.view(id).dispositions=={"copy":"permanent"} and c.items.quest.links.is_empty() and runtime.restore(c.provider,session,runtime.snapshot()))
	if not h.result().ok: return
	h.check("release converted item",true,runtime.abandon(c.provider,session,id,"keep"))
	await h.frames(10)
	h.check("no reclamation",true,c.items.inspect(session,found[0].id).record==found[0])

class LostSiteReply extends "res://scripts/quest/execution_ports.gd":
	var reveal := true
	var withdraw := true
	func effect(op: Dictionary,reconcile: bool) -> Dictionary:
		var answer := super.effect(op,reconcile)
		if op.command=="@quest:reveal" and answer.kind=="committed" and reveal:
			reveal = false
			return {}
		return answer
	func cleanup(op: Dictionary,reconcile: bool) -> Dictionary:
		var answer := super.cleanup(op,reconcile)
		if op.owner=="site" and answer.kind=="committed" and withdraw:
			withdraw = false
			return {}
		return answer

func _sites(h,room_case) -> void:
	var defs: RefCounted = c.actors.definitions
	var d: RefCounted = c.world.discovery
	var source := Pack.Q.read(defs,defs.content_ticket(),"definition",Cases.PACK+"threshold")
	h.check("locked loose place and stale ticket",true,source.ok and source.value.source.provider.provider=="@loose" and source.value.model.resources.destination.site.reveal=="exact" and source.value.model.resources.destination.site.tiers[0].type==2 and not Pack.Q.read(defs,defs.content_ticket()-1,"definition",ID).ok and not h.host.controller.mods.edit("night.pack","toggle").ok)
	if not h.result().ok: return
	var ids := []
	var places := {}
	runtime.measure(c.provider,session,true)
	for i in 8:
		ids.append(_start(h,Cases.PACK+"scout"))
		if not h.result().ok: return
		places[runtime.view(ids.back()).sites.anywhere.site] = true
		if i==0:
			h.observations.first_scout = runtime.measure(c.provider,session,false)
			await _sample(h,"one_site")
	await _sample(h,"eight_sites")
	var scout: Dictionary = runtime.view(ids.front())
	h.observations.scout = scout.sites
	var snapshot: Dictionary = runtime.snapshot()
	var streams: Dictionary = c.randomness.snapshot()
	h.check("drawn destinations retained",true,places.size()>1 and not places.has(scout.origin.id) and runtime.restore(c.provider,session,snapshot) and runtime.snapshot()==snapshot and streams==c.randomness.snapshot())
	if not h.result().ok: return
	h.check("declared fallback, cross region and sleeping observers",true,scout.sites.town.tier==1 and scout.sites.beyond.region!=scout.origin.region and h.observations.costs.eight_sites.tasks==0)
	for id in ids: h.check("release sites",true,runtime.release(c.provider,session,id))
	if not h.result().ok: return
	await _sample(h,"released_sites")
	for test in [["empty","site_exhausted"],["late","clock_start_failed"]]:
		sequence += 1
		var req := Cases.request(c,sequence,Cases.PACK+test[0],actor,faction)
		req.mode = "scheduled"
		var count := notifications.size()
		h.check("queued "+test[0],"queued",runtime.start(c.provider,req).kind)
		if not h.result().ok: return
		await h.frames(10)
		h.check("classified "+test[0],test[1],runtime.start(c.provider,req).kind)
		h.check("no partial publication "+test[0],true,notifications.size()==count and not runtime.taken(req.definition) and c.placed_people.reservations.is_empty() and runtime.sites.observers.is_empty() and runtime.book.exact.is_empty() and runtime.acknowledge(c.provider,session,sequence))
		if not h.result().ok: return
	var saved_actor := actor
	var saved_faction := faction
	actor = ""
	faction = 0
	runtime.measure(c.provider,session,true)
	var gate := _start(h,Cases.PACK+"gate")
	h.observations.first_gate = runtime.measure(c.provider,session,false)
	if not h.result().ok: return
	var binding: Dictionary = runtime.view(gate).sites.keep
	h.observations.bound_gate = binding
	h.check("real purpose and capacity",true,binding.links.guide.purpose=="quest" and binding.links.letter.purpose=="quest-item" and binding.links.guard.capacity==2)
	var conflict: Dictionary = runtime.start(c.provider,Cases.request(c,sequence+1,Cases.PACK+"gate","",0))
	sequence += 1
	h.check("exhausted capacity before second attachment",true,conflict.kind=="site_blocked" and runtime.acknowledge(c.provider,session,sequence))
	h.check("atomic failed move",true,not runtime.sites.relocate(c.provider,session,gate,"keep","letter",7) and runtime.view(gate).sites.keep==binding)
	h.check("ordered compatible relocation",true,runtime.sites.relocate(c.provider,session,gate,"keep","letter",1) and runtime.view(gate).sites.keep.links.letter.placement=="placement-00006")
	var image: Dictionary = runtime.snapshot()
	var detached := preload("res://scripts/quest/runtime.gd").new(c)
	for damage in ["layout","orphan","conflict"]:
		var invalid := image.duplicate(true)
		var row: Dictionary = invalid.active[0]
		if damage=="layout": row.state.sites.keep.layout = "packs/classic#place-04329"
		if damage=="orphan": row.state.needed["keep/other"] = true
		if damage=="conflict":
			var extra := row.duplicate(true)
			invalid.serial += 1
			invalid.order += 1
			extra.state.instance = invalid.serial
			invalid.active.append(extra)
		invalid.erase("coherence")
		invalid.coherence = Cases.Runtime.Reconstruction.Hash.digest(invalid)
		h.check("reject corrupt "+damage,true,not detached.restore(c.provider,session,invalid) and detached.sites.observers.is_empty() and not detached.capture_blocked())
	h.check("reject obsolete session",false,detached.restore(c.provider,session+"/old",image))
	h.check("retain moved link without draw",true,not image.is_empty() and runtime.restore(c.provider,session,image) and runtime.snapshot()==image)
	h.check("unloaded release",true,runtime.release(c.provider,session,gate))
	if not h.result().ok: return
	var annex := _start(h,Cases.PACK+"annex")
	if not h.result().ok: return
	var planned: Dictionary = runtime.view(annex).sites
	h.observations.annex = planned
	var pair: Dictionary = planned.twins.links
	h.check("two copies of one marker",true,pair.a.block==pair.b.block and pair.a.record==pair.b.record and pair.a.placement!=pair.b.placement and is_equal_approx(pair.b.position[0]-pair.a.position[0],51.2))
	h.check("distinct authored site and retained point",true,planned.hall.site!=planned.twins.site and planned.hall.pixel==planned.twins.pixel and planned.hall.links.parcel.position==[2.0,1.0,2.0] and not d.exact(session,planned.hall.site))
	h.check("release authored placement",true,runtime.release(c.provider,session,annex))
	if not h.result().ok: return
	actor = saved_actor
	faction = saved_faction
	var port := LostSiteReply.new(c)
	port.shell = runtime.ports.shell
	runtime.ports = port
	var before: int = d.revision
	runtime.measure(c.provider,session,true)
	var id := _start(h,Cases.PACK+"threshold")
	h.observations.first_shop = runtime.measure(c.provider,session,false)
	if not h.result().ok: return
	var state: Dictionary = runtime.view(id)
	h.observations.threshold = state
	h.check("route to bound objective",[state.origin.id,state.sites.destination.site,state.origin.pixel+state.sites.destination.pixel],h.observations.first_shop.get("endpoints"))
	h.check("unscoped reveal rejected","rejected",d.quest_disclosure(runtime,{"id":"outside","instance":id,"session":session,"place":"destination"},false).kind)
	h.check("origin, clock, no reveal or fictitious entry",true,state.origin.room==state.sites.shop.room and state.origin.room[3]=="building-0014" and state.giver==actor and state.clocks.journey.due>runtime.now() and before==d.revision and state.tasks.visit.run==0)
	_capture_gate(h)
	await h.frames(10)
	var target: String = state.sites.destination.site
	h.check("owner committed before lost reply",true,runtime.recovery(id).get("kind")=="uncertain" and d.exact(session,target) and d.revision==before+1)
	if not h.result().ok: return
	image = runtime.snapshot()
	h.check("uncertain reconstruct",true,not image.is_empty() and runtime.restore(c.provider,session,image))
	h.check("reconcile actual grant",true,runtime.retry(c.provider,runtime.episodes.control(id),"check"))
	await h.frames(10)
	state = runtime.view(id)
	h.check("inside is presence alone",true,state.locals.inside and not state.locals.returned and not state.locals.wrongly and state.journal==["2"] and d.revision==before+1)
	if not h.result().ok: return
	runtime.measure(c.provider,session,true)
	if not await room_case._return(h): return
	if not await _wait(h,"information"): return
	state = runtime.view(id)
	h.observations.crossing_cost = runtime.measure(c.provider,session,false)
	h.check("shop only, one visible return",true,state.locals.returned and state.locals.outside and not state.locals.wrongly and state.tasks.visit.run==1 and h.shell.windows.top().data.text=="You have returned to the shop.")
	h.check("crossing interrupted after effect",true,state.resume>=0 and not state.tasks.visit.claim.is_empty() and h.shell.dungeon_message._scroll.has_focus() and not c.gates.hud_visible())
	if h.rendered: await h.capture(h.host,"shop-return")
	await _key(h,KEY_ENTER)
	await h.frames(10)
	h.check("finished exactly once",true,runtime.view(id).tasks.visit.claim.is_empty() and runtime.view(id).tasks.visit.run==1 and h.shell.windows.top().is_empty())
	if not h.result().ok: return
	var other := _start(h,Cases.PACK+"threshold")
	await h.frames(10)
	h.check("two temporary sources",2,d._temporary.size())
	h.check("admit abandonment",true,runtime.abandon(c.provider,session,id,"retire-first"))
	await h.frames(10)
	before = d.revision
	h.check("withdraw one only",true,d._temporary.size()==1 and d.exact(session,target) and runtime.recovery(id).get("kind")=="uncertain")
	image = runtime.snapshot()
	h.check("unfinished withdrawal retained",true,not image.is_empty() and runtime.restore(c.provider,session,image))
	h.check("withdrawal lookup",true,runtime.retry(c.provider,runtime.episodes.control(id),"check") and runtime.recovery(id).is_empty() and d.revision==before)
	h.check("second abandonment",true,runtime.abandon(c.provider,session,other,"retire-second"))
	await h.frames(10)
	h.check("release all, independent starting knowledge",true,d._temporary.is_empty() and d.exact(session,target) and runtime.sites.observers.is_empty() and runtime.outcome(id).journal==["2"])

func _timed(h,room_case,row: Dictionary) -> void:
	var name := Cases.PACK+"courier"
	var data := Pack.Q.read(c.actors.definitions,c.actors.definitions.content_ticket(),"definition",name)
	h.check("published courier",true,data.ok and data.value.source.provider.provider=="@loose" and data.value.source.identity.package=="lantern.pack" and data.value.model.resources.bell.duration_ms==60000)
	if not h.result().ok: return
	var early := _start(h,name)
	if not h.result().ok: return
	var deadline: Dictionary = runtime.deadlines(early)[0]
	h.observations.deadline = deadline
	await h.frames(8)
	h.check("countdown changes",true,runtime.deadlines(early)[0].remaining<deadline.remaining)
	_journal_cost(h,"journal_one")
	await _key(h,KEY_K)
	if not await _journal(h): return
	h.check("journal countdown",true,runtime.journal.view.visible_text.contains("Time remaining") and runtime.journal.view.buttons.body.has_focus())
	if h.rendered: await h.capture(h.host,"deadline")
	var frozen: Array = runtime.deadlines(early)
	await h.frames(7)
	h.check("covered deadline paused",frozen,runtime.deadlines(early))
	await _key(h,KEY_ESCAPE)
	await room_case._choose(h,row,KEY_4)
	if not await _wait(h,"information"): return
	h.check("on-time claim",true,h.shell.windows.top().data.text=="You returned in time." and runtime.view(early).closing.status=="success" and runtime.outcome(early).is_empty())
	await _key(h,KEY_ENTER)
	await h.frames(14)
	h.check("committed early follow-up",true,runtime.outcome(early).get("journal")==["4"] and runtime.view(early+1).get("locals",{}).get("acknowledged")==true and c.placed_people.reservations.is_empty())
	if not h.result().ok: return
	var cross := _start(h,"packs/night.pack#night")
	await h.frames(8)
	h.check("same short name, separate grants",true,runtime._flags=={"lantern.pack:served":true,"night.pack:served":true} and runtime.release(c.provider,session,cross))
	if not h.result().ok: return
	var late := _start(h,name)
	if not h.result().ok: return
	for i in 340:
		if not h.shell.windows.top().is_empty(): break
		await h.frames(1)
	if not await _wait(h,"information"): return
	h.check("crossed bell, late objective",true,runtime.deadlines(late)[0].status=="expired" and h.shell.windows.top().data.text=="The watch has ended. Speak to the clerk.")
	if h.rendered: await h.capture(h.host,"expired")
	if not await Cases.review_step(h,"cutoff",{"clock":runtime.deadlines(late),"event":runtime.view(late).tasks.bell}): return
	await _key(h,KEY_ENTER)
	await h.frames(8)
	await room_case._choose(h,row,KEY_4)
	if not await _wait(h,"information"): return
	h.check("winning late branch",true,h.shell.windows.top().data.text=="La garde est terminee." and runtime.view(late).tasks.early.run==0)
	if h.rendered: await h.capture(h.host,"translated")
	await _key(h,KEY_ENTER)
	await h.frames(14)
	h.check("late follow-up and permanent history",true,runtime.outcome(late).get("journal")==["5"] and runtime.outcome(late).get("summary")=="La lettre est en retard." and runtime.view(late+1).get("locals",{}).get("late")==true and c.placed_people.reservations.is_empty() and runtime.capture_blocked())
	if not h.result().ok: return
	await _key(h,KEY_K)
	if not await _journal(h,"history"): return
	h.check("summaries",true,runtime.journal.view.visible_text.contains("The letter arrived before the bell.") and runtime.journal.view.visible_text.contains("La lettre est en retard."))
	if h.rendered: await h.capture(h.host,"outcomes")
	await _key(h,KEY_ESCAPE)
	for id in [early+1,late+1]: h.check("retire reader",true,runtime.release(c.provider,session,id))
	h.check("history alone retains native facts",true,runtime.has_native_state() and not runtime._outcomes.is_empty())
	h.check("restore two outcomes and separate flags",true,runtime.restore(c.provider,session,runtime.snapshot()))
	if not h.result().ok: return
	var clock := _start(h,Cases.PACK+"hourglass")
	await _sample(h,"single_clock")
	var instance: RefCounted = runtime._instances[clock]
	h.check("controlled pause command",true,runtime.book.change(instance,"sand","stop",runtime.now()))
	await _key(h,KEY_K)
	if not await _journal(h): return
	h.check("retained remainder visible",true,runtime.journal.view.visible_text.contains("Paused"))
	if h.rendered: await h.capture(h.host,"paused")
	await _key(h,KEY_ESCAPE)
	h.check("cancel current timer",true,runtime.release(c.provider,session,clock) and runtime.book.exact.is_empty())
	if not h.result().ok: return
	var clocks := []
	for i in 16: clocks.append(_start(h,Cases.PACK+"hourglass"))
	await _sample(h,"sleeping_clocks")
	if not h.result().ok: return
	runtime.measure(c.provider,session,true)
	var start: int = runtime.now()
	var total := 0
	var peak := 0
	var frames := 0
	while runtime.outcome(clocks.back()).is_empty() and frames<280:
		await h.frames(1)
		frames += 1
		var elapsed: int = h.shell.update_costs.get("calendar_usec",0)
		peak = maxi(peak,elapsed)
		total += elapsed
	var probe: Dictionary = runtime.measure(c.provider,session,false)
	h.observations.burst = {"probe":probe,"sum":total,"peak":peak,"frames":frames,"elapsed":runtime.now()-start}
	h.check("stable simultaneous burst",clocks,probe.expired)
	h.check("all committed, head released",true,clocks.all(func(id): return runtime.outcome(id).get("status")=="failure") and runtime.book.exact.is_empty() and c.timed_effects.calendar_facade._route.is_empty())

# Only the named responses fail. Everything else, including actual Say,
# HUD, scheduling and continuation, still belongs to the live session.
class InterruptedPresentation:
	extends "res://scripts/quest/execution_ports.gd"
	var target := ""
	var rejects := 2
	var available_now := true
	var reads := false
	var calls := 0
	var commits := 0
	func available(work: Dictionary) -> bool:
		return available_now and super.available(work)
	func update_resources(state: Dictionary, model: Dictionary) -> bool:
		if reads and state.definition in [Cases.PACK+"modes",Cases.PACK+"ledger"]: return false
		return super.update_resources(state,model)
	func effect(op: Dictionary, reconcile: bool) -> Dictionary:
		if op.id!=target: return super.effect(op,reconcile)
		calls += 1
		if calls<=rejects: return {"session":op.session,"id":op.id,"kind":"rejected"}
		var reply := super.effect(op,reconcile)
		if reply.kind=="committed": commits += 1
		return reply

func _visible(h,id: int) -> bool:
	var hud: Control = h.shell.gameplay_hud
	for i in 280:
		if runtime.recovery(id).get("delivered",false): break
		await h.frames(1)
	var text: String = runtime.journal.label("notice",{"number":str(id)})
	h.observations["notice_"+str(id)] = [hud._quest_notice,hud.canvas._announcement.text,hud.canvas._announcement.get_line_count(),hud.canvas._announcement.max_lines_visible]
	h.check("visible HUD announcement "+str(id),true,runtime.recovery(id).get("delivered",false) and hud.canvas.announcement_visible(text))
	return h.result().ok

func _picker(h,id: int, mouse := false) -> bool:
	await _key(h,KEY_K)
	if not await _journal(h): return false
	var book: Control = runtime.journal.view
	var value: String = book.visible_text
	h.check("actionable Journal without diagnostics",true,value.contains("Quest suspended") and value.contains("A message could not be shown.") and value.contains("La garde est terminee.") and not value.contains("quest-") and not value.contains("@") and book.buttons.body.has_focus())
	if not h.result().ok: return false
	if h.rendered: await h.capture(h.host,"fault")
	var now: int = runtime.now()
	if mouse and h.rendered: await _mouse(h,book.buttons.recover.get_global_rect().get_center())
	else: await _key(h,KEY_ENTER)
	if not await _wait(h,"quest-choice"): return false
	var data: Dictionary = h.shell.windows.top().data
	var picker: Control = h.shell.dungeon_message.picker
	h.check("picker focus and pause",true,picker!=null and picker.buttons[0].has_focus() and data.responses==["cancel","retry/"+str(id)] and picker.buttons[1].text=="#%d  Retry"%id and runtime.now()==now)
	if not h.result().ok: return false
	await _key(h,KEY_DOWN)
	h.check("retry selected",true,picker.selected==1 and picker.buttons[1].has_focus())
	return h.result().ok

func _courier_chain(root: String) -> bool:
	var zip := ZIPReader.new()
	if zip.open(root.path_join("Mods/Night.zip"))!=OK: return false
	var patch: Dictionary = JSON.parse_string(zip.read_file("errand.json").get_string_from_utf8())
	zip.close()
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("Mods/Lantern/quests.json")))
	var loose: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("Overrides/watch.json")))
	var minutes := 3
	for layer in [base,patch,loose]:
		var rows: Array = layer.entries.filter(func(entry): return entry.id=="courier")
		if rows.size()!=1 or not rows[0].value.data.text.contains("Clock bell 00:0%d activation"%minutes): return false
		minutes -= 1
	return true

func _journal_mod(h) -> bool:
	var art: RefCounted = h.host.controller.providers.inventory_art
	var frame: Dictionary = art.resolve("reading.notebook")
	await _key(h,KEY_N)
	var sheet: Control = h.shell.character_view
	h.check("sheet opened",true,sheet.active())
	if not h.result().ok: return false
	await _key(h,KEY_K)
	if not await _journal(h): return false
	var v: Control = runtime.journal.view
	h.observations.journal_mod = [v._profile,frame.get("resolution"),frame.get("provenance")]
	h.check("composed Journal",true,v._profile.search=="H" and v._profile.ink=="ffdf77" and v._body==Rect2(31,39,236,135) and v.buttons.has("shortcut") and v._art==frame.texture and frame.resolution!="classic" and v._text("search")=="Rechercher")
	if not h.result().ok: return false
	if h.rendered: await h.capture(h.host,"journal-override")
	await _key(h,KEY_F)
	h.check("no stock alias",true,v._edit.is_empty() and h.host.controller.mods.locked)
	await _key(h,KEY_H)
	h.check("bound search",true,is_instance_valid(v._field) and v._field.has_focus())
	if not h.result().ok: return false
	var p: RefCounted = h.host.controller.providers.presentation
	v._field.text = "nocturne"
	await _key(h,KEY_ENTER)
	h.check("no English title hit",true,v.results and v.keys.is_empty() and p.switch_locale("fr"))
	await h.frames(4)
	h.check("title hits on locale change",true,v.keys.size()==2 and v.keys.all(func(key):return key[0]=="history" and key[2]=="title") and v.visible_text.contains("Le messager nocturne"))
	if not h.result().ok: return false
	h.check("back to English",true,p.switch_locale("en"))
	await h.frames(4)
	h.check("stale title hits removed",true,v.keys.is_empty())
	await _key(h,KEY_H)
	v._field.text = "la GARDE est terminee."
	await _key(h,KEY_ENTER)
	h.check("earned only",true,v.results and not v.keys.is_empty() and v.keys.all(func(key):return key[0]=="history" and key[2]!="title"))
	if not h.result().ok: return false
	await _key(h,KEY_ENTER)
	h.check("navigation without action",true,not v.results and v.tab=="history" and v.current())
	await _key(h,KEY_ESCAPE)
	h.check("Back returns to results",true,v.results and v.buttons.clear.visible)
	var controls := preload("res://tests/map_cases.gd").new()
	await controls.click(h,v.buttons.clear)
	await _key(h,KEY_N)
	h.check("installed order",true,v.tab=="messages" and not v.buttons.add.visible)
	await _key(h,KEY_N)
	h.check("opt-in Add",true,v.tab=="notebook" and v.buttons.add.visible)
	if not h.result().ok: return false
	h.check("French fields",true,p.switch_locale("fr"))
	await h.frames(4)
	await controls.click(h,v.buttons.add)
	h.check("localized editor",true,v._text("enter").begins_with("Saisissez"))
	if not is_instance_valid(v._field): h.check("add opens",true,false); return false
	v._field.text = "Éloi [b] {player} .*?"
	await _key(h,KEY_ENTER)
	var target: Array = v.anchor()
	h.check("mod creates personal row",true,target==["notebook",1,"note"] and v._record.has("header"))
	if not h.result().ok: return false
	h.check("English fields",true,p.switch_locale("en"))
	await h.frames(4)
	await _key(h,KEY_B)
	h.check("mapped Add",true,v._edit.get("action")=="add")
	await _key(h,KEY_ESCAPE)
	await controls.click(h,v.buttons.shortcut)
	if not is_instance_valid(v._field): h.check("shortcut opens",true,false); return false
	v._field.text = "éLOI [b] {player} .*?"
	await _key(h,KEY_ENTER)
	h.check("literal search",true,v.results and v.keys==[target] and v.visible_text.contains("Notebook"))
	if h.rendered: await h.capture(h.host,"journal-search")
	await controls.click(h,v.buttons.open)
	h.check("stable result",true,not v.results and v.anchor()==target and v._edit.is_empty())
	await _key(h,KEY_SLASH)
	if not is_instance_valid(v._field): h.check("slash opens",true,false); return false
	v._field.text = "Game loaded."
	await _key(h,KEY_ENTER)
	h.check("no message or metadata hits",true,v.results and v.keys.is_empty())
	await _key(h,KEY_ESCAPE)
	h.check("Log focus restored",true,sheet.active() and sheet.buttons.log.has_focus())
	if not h.result().ok: return false
	# Inject a post-publication renderer failure. Keep the installed
	# configuration, the original sheet and its pause owner.
	art._textures["reading.notebook"] = {"ok":false,"provenance":{"provider":"lantern.pack"}}
	await _key(h,KEY_K)
	art._textures["reading.notebook"] = frame
	if not await _wait(h,"quest-choice"): return false
	h.check("no partial Journal",true,runtime.journal.view==null and h.shell.windows.top().data.problem.contains("lantern.pack"))
	await _key(h,KEY_ENTER)
	h.check("cancel failed frame",true,runtime.journal.view==null and sheet.active() and sheet.buttons.log.has_focus())
	if not h.result().ok: return false
	art._textures["reading.notebook"] = {"ok":false,"provenance":{"provider":"lantern.pack"}}
	await _key(h,KEY_K)
	art._textures["reading.notebook"] = frame
	if not await _wait(h,"quest-choice"): return false
	await _key(h,KEY_DOWN)
	await _key(h,KEY_ENTER)
	if not await _journal(h): return false
	v = runtime.journal.view
	h.check("explicit safe fallback",true,v._profile.is_empty() and not v.buttons.has("search") and not v.buttons.has("add") and v._art==null and v.sheet_layer==sheet.layer)
	await _key(h,KEY_ESCAPE)
	await _key(h,KEY_ESCAPE)
	return h.result().ok

func _recover(h,room_case,row: Dictionary,other: Dictionary) -> void:
	var original: RefCounted = runtime.ports
	var port := InterruptedPresentation.new(c)
	port.shell = runtime.ports.shell
	runtime.ports = port
	var name := Cases.PACK+"courier"
	h.check("three, two, one minute Courier inputs",true,_courier_chain(h.host.controller.mods.root))
	var defs: RefCounted = c.actors.definitions
	var source := Pack.Q.read(defs,defs.content_ticket(),"definition",name)
	h.check("one minute loose Courier with translated late branch",true,source.ok and source.value.source.provider.provider=="@loose" and source.value.source.identity.package=="lantern.pack" and source.value.model.resources.bell.duration_ms==60000 and source.value.model.messages["5"]==["La garde est terminee."] and not h.host.controller.mods.edit("night.pack","toggle").ok)
	if not h.result().ok: return
	for interrupt in [false,true]:
		var id := _start(h,name)
		if not h.result().ok: return
		if not interrupt: _journal_cost(h,"journal_one")
		for i in 340:
			if not h.shell.windows.top().is_empty(): break
			await h.frames(1)
		if not await _wait(h,"information"): return
		h.check("deadline before Talk",true,runtime.deadlines(id)[0].status=="expired" and h.shell.windows.top().data.text=="The watch has ended. Speak to the clerk.")
		if not h.result().ok: return
		await _key(h,KEY_ENTER)
		await h.frames(8)
		if interrupt:
			port.target = "quest-%d/late/1/4"%id
			await _key(h,KEY_F7)
			h.check("covered HUD",false,c.gates.hud_visible())
		if not h.result().ok: return
		await room_case._choose(h,row,KEY_4)
		if interrupt:
			await h.frames(12)
			var f: Dictionary = runtime.recovery(id)
			h.observations.interrupted = [id,f,port.calls]
			h.check("suspended late Say before commit",true,f.get("operation")==port.target and f.phase=="finalization" and not f.delivered and port.calls==1 and runtime.outcome(id).is_empty() and runtime.view(id).closing.status=="failure" and runtime.view(id).journal==["5"] and runtime.candidates(actor,"talk").is_empty())
			if not h.result().ok: return
			h.check("foreign delivery cannot acknowledge",false,runtime.episodes.acknowledge(self,runtime.episodes.control(id)))
			h.check("hidden delivery cannot acknowledge",false,runtime.episodes.acknowledge(h.shell.gameplay_hud,runtime.episodes.control(id)))
			h.check("undelivered reconstructs",true,runtime.restore(c.provider,session,runtime.snapshot()) and runtime.episodes.notices==[id])
			await _key(h,KEY_F7)
			if not await _visible(h,id): return
			if h.rendered:
				await h.capture(h.host,"notice")
				# Return from frame_post_draw to the same physics boundary
				# as the headless reader before counting settled intervals.
				await h.frames(1)
			var image: Dictionary = runtime.snapshot()
			h.check("delivered survives reconstruction",true,runtime.restore(c.provider,session,image) and runtime.episodes.notices.is_empty() and runtime.recovery(id).delivered)
			if not h.result().ok: return
			await _sample(h,"one_suspended")
			if not h.result().ok: return
			_journal_cost(h,"journal_fault")
			await _key(h,KEY_K)
			if not await _journal(h): return
			await _key(h,KEY_ESCAPE)
			h.check("dismissal stays passive",true,c.gates.simulation() and port.calls==1 and h.shell.windows.top().is_empty())
			if not h.result().ok or not await _picker(h,id,true): return
			port.available_now = false
			await _key(h,KEY_ENTER)
			await h.frames(9)
			h.check("authority changed",true,port.calls==1 and runtime.episodes.actions(id).is_empty())
			await _key(h,KEY_K)
			if not await _journal(h): return
			h.check("no-action status",true,runtime.journal.view.visible_text.contains("check back later") and not runtime.journal.view.visible_text.contains("Retry"))
			await _key(h,KEY_ESCAPE)
			port.available_now = true
			if not h.result().ok or not await _picker(h,id): return
			var old: Control = h.shell.dungeon_message
			var stale: Callable = old.resolve
			var reply := {"prompt":old.layer.id,"response":"retry/"+str(id)}
			h.key(KEY_ENTER,true)
			h.key(KEY_ENTER,false)
			h.check("duplicate refused before dispatch",true,port.calls==1 and not stale.call(reply).ok)
			await h.frames(12)
			var report: Dictionary = runtime.episodes.trace.report()
			h.observations.reproduction = report
			h.check("same episode after failed retry",true,port.calls==2 and runtime.recovery(id).episode==f.episode and runtime.episodes.notices.is_empty() and runtime.recovery(id).delivered and report.rows.back().count==2 and report.rows.back().provider=="@loose" and report.rows.back().operation==port.target)
			if not h.result().ok or not await _picker(h,id): return
			if h.rendered: await h.capture(h.host,"recover")
			if not await Cases.review_step(h,"recover",report): return
			runtime.measure(c.provider,session,true)
			await _key(h,KEY_ENTER)
		if not await _wait(h,"information"): return
		if interrupt: h.observations.costs.resume = runtime.measure(c.provider,session,false)
		h.check("one late message",true,h.shell.windows.top().data.text=="La garde est terminee." and runtime.view(id).tasks.early.run==0 and runtime.recovery(id).is_empty() and runtime.episodes.notices.is_empty() and port.commits==int(interrupt))
		if not h.result().ok: return
		if h.rendered and interrupt: await h.capture(h.host,"resumed")
		await _key(h,KEY_ENTER)
		await h.frames(16)
		h.check("one failure and continuation",true,runtime.outcome(id).get("status")=="failure" and runtime.outcome(id).journal==["5"] and runtime.outcome(id).summary=="La lettre est en retard." and runtime.view(id+1).get("locals",{}).get("late")==true and runtime._serial==id+1 and c.placed_people.reservations.is_empty() and runtime.episodes.serial==int(interrupt))
		if not h.result().ok: return
		h.check("settled continuation",true,runtime.release(c.provider,session,id+1))
		if interrupt and not await _journal_mod(h): return
	await _key(h,KEY_K)
	if not await _journal(h,"history"): return
	var value: String = runtime.journal.view.visible_text
	h.check("earned entries and final summaries",true,value.count("La lettre est en retard.")==2 and value.count("La garde est terminee.")==2 and not value.contains("suspended"))
	if h.rendered: await h.capture(h.host,"resolved")
	await _key(h,KEY_ESCAPE)
	if h.result().ok: await _population(h,room_case,other,port)
	if not h.result().ok or h.stage!="town-placed-quest-read": return
	await _key(h,KEY_K)
	if not await _journal(h): return
	await _key(h,KEY_ENTER)
	if not await _wait(h,"quest-choice"): return
	var modal: Control = h.shell.dungeon_message
	var response: Callable = modal.resolve
	var old := {"prompt":modal.layer.id,"response":modal.layer.data.responses[1]}
	await _key(h,KEY_ESCAPE)
	await _key(h,KEY_ESCAPE)
	await h.return_title()
	h.check("release all recovery obligations on retirement",true,runtime.episodes.providers.is_empty() and runtime.episodes.notices.is_empty() and not runtime.capture_blocked() and h.shell.gameplay_hud._quest_notice.is_empty())
	if not h.result().ok: return
	runtime.ports = original
	await h.load_slot(h.expected.occupied.identity)
	h.check("replacement rejects stale Journal response",true,c.snapshot().ready and session!=c.gates.session and not response.call(old).ok and runtime.journal.pending.is_empty() and not runtime.capture_blocked())

func _history_growth(h) -> void:
	h.observations.history_growth = []
	for volume in [0,1,15]:
		var ids := []
		for i in volume: ids.append(_start(h,Cases.PACK+"ledger"))
		await h.frames(10)
		if not h.result().ok: return
		for id in ids:
			var state: Dictionary = runtime.view(id)
			h.check("latest objective "+str(id),true,state.get("objectives")=={"note":"2"} and state.journal==["1","2"] and runtime.abandon(c.provider,session,id,"withdraw-"+str(id)))
		await h.frames(12)
		if not h.result().ok: return
		if not ids.is_empty():
			h.check("same-time commitment "+str(volume),true,runtime.outcome(ids.front()).get("status")=="abandoned" and runtime.outcome(ids.front()).timestamp==runtime.outcome(ids.back()).timestamp)
		var data: Dictionary = runtime.snapshot()
		h.check("history rebuild "+str(volume),true,not data.is_empty() and runtime.restore(c.provider,session,data))
		if not h.result().ok: return
		await _key(h,KEY_K)
		var v: Control = runtime.journal.view
		var at := Time.get_ticks_usec()
		v._category()
		var elapsed := Time.get_ticks_usec()-at
		var bytes := var_to_bytes([v.keys,v.visible_text]).size()
		await _key(h,KEY_H)
		h.check("enabled title search",true,is_instance_valid(v._field))
		if not h.result().ok: return
		v._field.text = "watchman's letter"
		var start := Time.get_ticks_usec()
		h.key(KEY_ENTER,true)
		h.key(KEY_ENTER,false)
		var search := Time.get_ticks_usec()-start
		await h.frames(3)
		h.observations.history_growth.append([runtime._outcomes.size(),elapsed,search,bytes,var_to_bytes(data.outcomes).size()])
		h.check("duplicate titles retain committed order "+str(volume),runtime._outcomes.keys(),v.keys.map(func(key):return key[1]))
		if volume>0:
			_key_for_result(v,ids.back())
			h.check("exact terminal summary "+str(volume),true,v.visible_text.contains("Abandoned") and v.visible_text.contains("The letter was withdrawn."))
		v._clear()
		await _key(h,KEY_ESCAPE)
		if not h.result().ok: return

func _key_for_result(view: Control, id: int) -> void:
	view.selected = view.keys.find(["history",id,"title"])
	if view.selected>=0: view._navigate()

func _abandon_control(h,port: RefCounted) -> void:
	# A failed resource read is eligible for retry and, for this definition,
	# explicit abandonment. No actor or reward has been replaced.
	port.reads = true
	var id := _start(h,Cases.PACK+"ledger")
	await h.frames(12)
	port.reads = false
	var token: Dictionary = runtime.episodes.control(id)
	h.check("authorized abandonment",true,not token.is_empty() and runtime.episodes.actions(id)==["retry","abandon"])
	if not h.result().ok: return
	await _key(h,KEY_K)
	if not await _journal(h): return
	var v: Control = runtime.journal.view
	var prior := {}
	for accept in [false,true]:
		await _key(h,KEY_ENTER)
		if not await _wait(h,"quest-choice"): return
		await _key(h,KEY_DOWN)
		await _key(h,KEY_DOWN)
		await _key(h,KEY_ENTER)
		h.check("separate safe confirmation",true,v._edit.get("action")=="abandon" and v._cancel.has_focus() and not v.editing(prior))
		if not h.result().ok: return
		prior = v._edit.duplicate()
		if accept: await _key(h,KEY_LEFT)
		await _key(h,KEY_ENTER)
		if not accept:
			h.check("cancel preserves debt",true,v.current() and runtime.episodes.control(id)==token and runtime.outcome(id).is_empty())
			if not h.result().ok: return
	await h.frames(16)
	h.check("withdrawn once",true,runtime.outcome(id).get("status")=="abandoned" and not runtime.retry(c.provider,token,"retry") and not runtime.retry(c.provider,token,"abandon") and runtime.recovery(id).is_empty())

func _population(h,room_case,other: Dictionary,port: RefCounted) -> void:
	await _history_growth(h)
	if not h.result().ok: return
	await _abandon_control(h,port)
	if not h.result().ok: return
	port.reads = true
	var ids := []
	for i in 2: ids.append(_start(h,Cases.PACK+"modes"))
	await h.frames(10)
	h.check("two independent resource faults",true,runtime.recovery(ids[0]).get("kind")=="resource_unavailable" and runtime.recovery(ids[1]).get("kind")=="resource_unavailable")
	if not h.result().ok or not await _visible(h,ids[0]): return
	if not await _visible(h,ids[1]): return
	h.check("two distinct notices delivered",true,runtime.episodes.notices.is_empty() and runtime.restore(c.provider,session,runtime.snapshot()))
	await _key(h,KEY_K)
	if not await _journal(h): return
	var book: Control = runtime.journal.view
	var value: String = book.visible_text
	h.check("no timer or entry required",true,value.contains("Modes #"+str(ids[0])) and value.contains("Modes #"+str(ids[1])) and value.count("Une ressource est indisponible.")==2 and book._record.actions.keys()==["retry/"+str(ids[0])] and runtime.journal.record(["active",ids[1],"title"],{}).actions.keys()==["retry/"+str(ids[1])])
	if not h.result().ok: return
	if h.rendered: await h.capture(h.host,"translated-recovery")
	await _key(h,KEY_ESCAPE)
	await room_case._aim(h,other)
	var unrelated: Dictionary = await room_case._click(h,KEY_4)
	h.check("unrelated Talk during recovery",true,unrelated.get("interaction",{}).get("actor")==other.actor and unrelated.interaction.reservation.is_empty() and unrelated.interaction.route!="quest")
	if c.conversation.busy(): await _key(h,KEY_ESCAPE)
	if not h.result().ok: return
	await room_case._clear_feedback(h)
	for i in 14: ids.append(_start(h,Cases.PACK+"modes"))
	await h.frames(10)
	if not h.result().ok: return
	await _sample(h,"sixteen_suspended")
	if not h.result().ok: return
	var before: Dictionary = c.randomness.snapshot()
	_journal_cost(h,"journal_sixteen")
	var report: Dictionary = runtime.episodes.trace.report()
	var times := []
	var last: Dictionary = report.rows.back()
	for i in 16:
		var began := Time.get_ticks_usec()
		runtime.episodes.trace.record(last.phase,last.reason,last.definition,last.instance,runtime._instances[ids.back()].definition.source,runtime.recovery(ids.back()),{"scope":runtime.episodes.diagnostic_scope,"requester":"QUEST","owner":"QUEST","status":"active"})
		times.append(Time.get_ticks_usec()-began)
	var repeated: Dictionary = runtime.episodes.trace.report()
	h.observations.costs.reports = {"us":times,"before_bytes":report.bytes,"bytes":repeated.bytes,"count":repeated.rows.back().count,"rows":repeated.rows.size(),"fault_bytes":var_to_bytes(ids.map(func(id):return runtime.recovery(id))).size()}
	h.check("inert inspection and grouped reports",true,before==c.randomness.snapshot() and repeated.rows.back().count==17 and repeated.bytes==report.bytes and runtime._awake.is_empty() and port.calls==3)
	for key in ["one_suspended","sixteen_suspended"]:
		var sample: Dictionary = h.observations.costs[key]
		h.check("no suspended dispatch "+key,true,sample.tasks==0 and sample.effects==0)
	_capture_gate(h)
