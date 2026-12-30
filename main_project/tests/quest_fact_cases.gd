extends RefCounted
const F = preload("res://scripts/fact/standing.gd")
const Catalog = F.Catalog
const Inputs = preload("res://scripts/data/faction_quest_inputs.gd")
const Timers = preload("res://tests/quest_time_cases.gd")
const PACK := "packs/lantern.pack#"
const ISSUER := PACK+"chapter"
const OTHER := PACK+"neighbor"
const DFU := "packs/dfu#faction-"
const FIGHTERS := DFU+"41"
const REGION := "packs/classic#region-17"
const PROGRAM := PACK+"standing"
var c: RefCounted
var f: RefCounted
var scope: String
var events := []
var live := 0
var activity := {}

static func entry(id: String, parent: String, initial: int, policy := {}) -> Dictionary:
	var d := {"metadata":{"type":4,"name":"Clerks","sgroup":1},"defaults":{"rep":initial},"line":0,"field_lines":{},"parent":{} if parent=="" else Inputs.ref(parent.get_slice("#",0),parent.get_slice("#",1)),"allies":[],"enemies":[],"flats":[]}
	return {"id":id,"value":Inputs.value("faction",d).merged({"fact_v1":policy})}

static func additions() -> Array:
	var guild := Catalog.Guild.duplicate(true)
	guild.skills = ["medical","etiquette"]
	guild.group = "temple"
	guild.variant = "east"
	var second := guild.duplicate(true)
	second.variant = "west"
	return [entry("neighbor","",0,{"guild":second}),entry("chapter",OTHER,-2,{"guild":guild}),
		entry("fixed","",4,{"normalize":false}),{"id":"standing","value":Inputs.from_text("quest",FileAccess.get_file_as_string("res://tests/fixtures/quest/standing.txt").strip_edges()).value}]

static func observer() -> String:
	return "QuestFormat: 1\nQuest: Observer\nStart: giverless deferred repeat\nQRC:\nQBN:\nvariable informed\ntask response rising\ncondition @quest:power@1 packs/dfu#faction-201 1\ncondition @quest:political@1 packs/dfu#faction-201 declaration\noperation @quest:set@1 informed"

static func install(author,root: String,path: String,growth: bool) -> void:
	var body: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var rows := additions()
	preload("res://tests/quest_politics_cases.gd").setup(rows)
	body.entries.append_array(rows)
	var script := "QuestFormat: 1\nQuest: Equal\nStart: giverless deferred repeat\nQRC:\nQBN:\nvariable late\nClock first 00:10 activation\ntask first deadline\noperation @quest:set@1 late"
	body.entries.append({"id":"equal","value":Inputs.from_text("quest",script).value})
	body.entries.append({"id":"observer","value":Inputs.from_text("quest",observer()).value})
	if growth:
		for i in 128: body.entries.append(entry("section-"+str(i),ISSUER,1))
	author.write(path,JSON.stringify(body))
	var scenario: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry.json"))
	var actor: Dictionary = scenario.entries[0].value.actor
	for skill in Catalog.Guild.skills: actor.skills[skill] = 3
	actor.skills.archery = 22
	actor.skills.axe = 4
	actor.skills.medical = 23
	actor.skills.etiquette = 5
	scenario.operation = "patch"
	var spells: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_grants.json")).entries[0].value["class-00"].spells
	var grants := []
	for spell in spells: grants.append({"spell":spell,"protected":false,"source":"ph-created-grants"})
	scenario.entries = [{"id":scenario.entries[0].id,"value":{"actor":actor,"magic":{"grants":grants}}}]
	author.write(root.path_join("Overrides/applicant.json"),JSON.stringify(scenario))

func query(kind: String,key: Variant) -> Dictionary:
	return Catalog.read(c.actors.definitions,f._ticket,kind,key)

func request(id: String,amount: int,mode := "set") -> Dictionary:
	return {"session":scope,"target":id,"sequence":f._serial+1,"revision":f.revision,"amount":amount,"mode":mode}

func write(id: String,amount: int,mode := "set") -> Dictionary:
	var packet := request(id,amount,mode)
	var result: Dictionary = f.change(c.provider,packet)
	if result.ok: f.acknowledge(c.provider,scope,packet.sequence)
	return result

func reaction_group(session: String,group: int) -> Dictionary:
	return {"ok":session==scope,"amount":live if group==1 else 0}

func listen(result: Dictionary) -> void:
	events.append([result.target,result.actual,f.standing(scope,result.target).value])

func exercise(a,play) -> void:
	c = play.core
	f = c.factions
	scope = c.gates.session
	var count := 497 if a.fixture.stage=="quest-fact-growth" else 369
	a.check("scoped standing ready",true,f.current(scope) and f._values.size()==count and f._pending.is_empty())
	# A created Mage carries this corrected classic grant in the same save.
	var buoyancy: Dictionary = c.magic.definition("classic-spell-001")
	if buoyancy.ok:
		var source: Dictionary = buoyancy.spell.provenance.input
		a.observations.correction = source.get("correction")
	a.check("created spell fits native payload",true,buoyancy.ok and preload("res://scripts/save/bounded_json.gd").plain(buoyancy.spell))
	var magic: RefCounted = c.magic
	var learned := {"schema":magic.persistence.VERSION,"serial":magic._serial,"actors":magic._actors.duplicate(true),
		"casting":c.casting.native_state(),"active_effects":c.timed_effects.has_effects()}
	a.check("all five Mage grants pass native validation",true,learned.actors[c.player_actor].entries.size()==5 and magic.persistence.save_validate(learned).ok)
	if not a.result().ok: return
	a.check("stale candidate",false,Catalog.read(c.actors.definitions,f._ticket-1,"identity",ISSUER).ok)
	var profile := {"count":count}
	var packet_idle := {"endpoint":c.calendar.query().timestamp,"reason":"eligible-simulation"}
	var t := Time.get_ticks_usec()
	for i in 1000: c.timed_effects.calendar_next_due(packet_idle)
	profile.idle = Time.get_ticks_usec()-t
	t = Time.get_ticks_usec()
	for i in 1000: query("identity",ISSUER)
	profile.identity = Time.get_ticks_usec()-t
	t = Time.get_ticks_usec()
	for i in 1000: query("reaction",ISSUER)
	profile.reaction = Time.get_ticks_usec()-t
	a.observations.fact = profile
	a.check("regional roles", [44,44],[query("filter",{"type":15}).ids.size(),query("filter",{"type":14}).ids.size()])
	for raw in [0,242,852,853,510]:
		for kind in [9,16]:
			var id := 510 if raw==510 else 518 if raw==0 and kind==9 else 595
			a.check("classic %s/%s"%[raw,kind],DFU+str(id),query("affiliation",{"raw":raw,"region":REGION,"type":kind}).get("id"))
	a.check("authorized establishment",FIGHTERS,query("affiliation",{"mode":"building","building":41}).get("id"))
	a.check("bad affiliation",false,query("affiliation",{"mode":"exact","id":"missing"}).ok)
	a.check("optional","unaffiliated",query("affiliation",{"mode":"none"}).kind)
	a.check("broken speaker",false,f.reaction(scope,{"ok":true,"kind":"unaffiliated","id":"broken"}).ok)
	a.check("missing explicit reference",false,query("affiliation",{"mode":"exact","id":true}).ok)
	var saved := {"schema":f.VERSION,"actor":c.player_actor,"values":f._values.duplicate(),"boundary":f.boundary,"social":f._social.duplicate(),"reaction":f._reaction,
		"membership":F.Native.capture(f.membership),"politics":f._links.capture(),"government":f.politics.capture(),"press":F.news_digest(c.conversation.press.entries)}
	t = Time.get_ticks_usec()
	a.check("complete payload",true,f.save_validate(saved).ok)
	profile.validate_us = Time.get_ticks_usec()-t
	saved.values.erase(ISSUER)
	a.check("removed target refused",false,f.save_validate(saved).ok)
	saved.values[ISSUER] = 101
	a.check("out of bounds refused",false,f.save_validate(saved).ok)
	a.check("bad boundary refused",false,f.save_validate_links({"base/time":{"timestamp":"0"},f.RECORD:saved}).ok)
	var g := query("identity",DFU+"357")
	a.check("Gortwog",[DFU+"357",DFU+"358",-10,-5],[g.opening,g.organization,f.standing(scope,g.opening).value,f.standing(scope,g.organization).value])
	a.check("chapter",true,query("identity",ISSUER).ancestry==[OTHER] and ISSUER in query("identity",OTHER).children and query("identity",ISSUER).name==query("identity",OTHER).name)
	var choices := {"custom_career":{"reputation":{"merchants":6,"commoners":-6}},"origin":{"social":{"classic.social:1":2},"factions":{"classic.faction:41":4},"modifiers":{"reaction_modifier":3}}}
	var fresh := F.creation(choices,{"41":FIGHTERS})
	a.check("career and biography",[-6,8,3],[fresh.social["0"],fresh.social["1"],fresh.reaction])
	a.check("missing propagation target",false,F.creation(choices,{}).ok)
	if not a.result().ok: return
	f.changed.connect(listen)
	t = Time.get_ticks_usec()
	var direct := write(ISSUER,-1)
	profile.direct_us = Time.get_ticks_usec()-t
	t = Time.get_ticks_usec()
	for i in 100: write(ISSUER,-1 if i%2 else -2)
	profile.direct_100_us = Time.get_ticks_usec()-t
	write(ISSUER,-2)
	a.check("direct delivery and release",true,direct.get("actual")==1 and events.size()==102 and f._pending.is_empty())
	events.clear()
	var bad := request(ISSUER,95)
	for delta in [{"amount":1.0},{"amount":true},{"target":""},{"session":"gone"},{"mode":"grant"},{"target":"missing"},{"revision":0},{"sequence":-1}]:
		a.check("reject "+str(delta),false,f.change(c.provider,bad.merged(delta,true)).ok)
	a.check("authority",false,f.change(self,bad).ok)
	a.check("no rejection mutations",true,events.is_empty() and f.standing(scope,ISSUER).value==-2)
	a.check("trusted absolute",95,write(ISSUER,95).get("new"))
	if not a.result().ok: return
	var packet := request(ISSUER,10,"delta")
	var first: Dictionary = f.change(c.provider,packet)
	var zero := write(ISSUER,10,"delta")
	a.check("capped and silent",true,first.actual==5 and zero.actual==0 and events.size()==2 and events.back()==[ISSUER,5,100])
	write(ISSUER,-10,"delta")
	a.check("exact late retry",true,f.change(c.provider,packet)==first and f.standing(scope,ISSUER).value==90 and events.size()==3 and f.standing(scope,OTHER).value==0)
	a.check("consume then obsolete",true,f.acknowledge(c.provider,scope,packet.sequence) and not f.change(c.provider,packet).ok and f._pending.is_empty())
	a.check("int64 bounds",[-100,100],[write(ISSUER,-9223372036854775807-1,"delta").new,write(ISSUER,9223372036854775807,"delta").new])
	var speaker := query("affiliation",{"mode":"exact","id":ISSUER})
	f._magic = weakref(self)
	live = 10
	a.check("unclamped",110,f.reaction(scope,speaker).value)
	write(ISSUER,-25)
	a.check("live group once",[-25,-15],[f.standing(scope,ISSUER).value,f.reaction(scope,speaker).value])
	live = 0
	a.check("expired",-25,f.reaction(scope,speaker).value)
	f._magic = null
	a.check("shop vs bad mapping",true,f.qualify(scope,DFU+"510").kind=="no_provider" and not f.qualify(scope,"missing").ok)
	var arkay: Dictionary = f.qualify(scope,DFU+"82")
	a.check("exact temples",true,arkay.group=="temple" and arkay.target==DFU+"21" and arkay.variant=="arkay" and f.qualify(scope,DFU+"92").variant=="akatosh")
	a.check("exact orders",true,f.qualify(scope,DFU+"368").group=="knightly-order" and f.qualify(scope,DFU+"368").variant=="dragon" and f.qualify(scope,DFU+"411").variant=="horn")
	a.check("duplicate permanent skills refused",false,c.actors.standing_inputs(scope,c.player_actor,["axe","axe"]).ok)
	for pair in [[FIGHTERS,0],[ISSUER,1]]:
		for n in range(-1,12):
			write(pair[0],n)
			var status: Dictionary = f.qualify(scope,pair[0])
			a.check("permanent thresholds %s %d"%[pair[0],n],-1 if n<0 else pair[1] if n>=10 else 0,status.get("qualified"))
	a.check("separate contexts",true,f.qualify(scope,OTHER).variant=="west" and f.qualify(scope,ISSUER).set=="ordinary" and f.qualify(scope,ISSUER).kind=="nonmember")
	if not a.result().ok: return
	a.check("settled movement for skill source",true,play.shell.ground.retry_activity().ok)
	if not a.result().ok or not _boost(a): return
	var before: Dictionary = f.qualify(scope,ISSUER)
	a.check("qualification current",true,f.qualification_current(before))
	write(ISSUER,0)
	a.check("standing invalidates qualification",false,f.qualification_current(before))
	if not a.result().ok: return
	var baseline: Dictionary = f._values.duplicate()
	var original: RefCounted = f._links
	f._links = original.stage()
	preload("res://tests/quest_politics_cases.gd").new().exercise(a,self)
	f._links = original
	f._values = baseline
	if a.result().ok: _calendar(a)
	if a.result().ok: _growth(a)

func _boost(a) -> bool:
	var actors: RefCounted = c.actors
	var player: String = c.player_actor
	var provider := preload("res://tests/controlled_actor_source.gd").new()
	provider.contributions = [{"id":"bow","kind":"skill","target":"archery","value":10},
		{"id":"blade","kind":"skill","target":"axe","value":10}]
	# Supply only the temporary source. CHAR owns reconciliation and expiry.
	var prior: Array = actors._bindings[player].duplicate()
	var old: Dictionary = actors.projection(scope,player).record
	var before: Dictionary = f.qualify(scope,FIGHTERS)
	actors._bindings[player] = prior+[{"id":"trial","provider":provider}]
	var applied: Dictionary = actors.reconcile(scope,{},player,old.revision,old.content)
	var view: Dictionary = actors.projection(scope,player)
	var qualification: Dictionary = f.qualify(scope,FIGHTERS)
	var stale: bool = not f.qualification_current(before)
	actors._bindings[player] = prior
	var released: Dictionary = actors.reconcile(scope,{},player,view.record.revision,old.content)
	a.observations.boost = [applied,view.derived.skills.archery,view.derived.skills.axe,qualification.qualified,stale,released]
	a.check("temporary skills visible but excluded",true,applied.ok and stale and view.derived.skills.archery.live==32 and view.derived.skills.axe.live==14 and qualification.skills.archery==22 and qualification.skills.axe==4 and qualification.qualified==0)
	a.check("source released",true,released.ok and actors.projection(scope,player).derived.skills.archery.live==22 and not f.qualification_current(qualification))
	return a.result().ok

func _calendar(a) -> void:
	var clock: RefCounted = c.calendar
	var timer := Timers.new()
	timer._bind(c)
	a.check("typed conditions available",true,c.quests.capability(c.provider,scope,PROGRAM).ok)
	if not a.result().ok: return
	clock._activities["controlled-jail"] = weakref(timer)
	a.observations.jumps = []
	preload("res://tests/quest_politics_cases.gd").new().calendar(a,self,timer)
	if not a.result().ok: return
	write(ISSUER,-2)
	write(FIGHTERS,2)
	events.clear()
	clock._timestamp = f.normalization-2
	f.politics.schedule(clock._timestamp)
	f.politics.market.publish(clock._timestamp/86400000,f.politics.market.values)
	preload("res://tests/quest_politics_cases.gd").align_wars(f)
	c.conversation.press.expire(clock._timestamp)
	if not timer._jump(a,1): return
	var original: RefCounted = c.timed_effects.calendar_facade
	var lost := Timers.LostDelivery.new(c.timed_effects)
	c.timed_effects.calendar_facade = lost
	clock.scheduler.budget = 1
	var ok := timer._jump(a,1,true)
	c.timed_effects.calendar_facade = original
	clock.scheduler.budget = 64
	if not ok: return
	a.check("failed acknowledgment reconciled",true,lost.calls==5 and lost.releases==6 and f.politics.market.day==clock._timestamp/86400000 and lost._route.is_empty() and f.standing(scope,ISSUER).value==-1 and f.standing(scope,FIGHTERS).value==1)
	a.check("silent neutral and opt-out",true,f.standing(scope,PACK+"fixed").value==4 and not events.any(func(row):return row[0] in [OTHER,PACK+"fixed"]))
	if not timer._jump(a,1): return
	a.check("no duplicate",-1,f.standing(scope,ISSUER).value)
	var spoof := timer.ticket.merged({"operation":"spoof","reason":"sentence","owner":"controlled-jail","session":scope,"duration_ms":1},true)
	a.check("spoof",false,clock.activity(timer,spoof).ok)
	a.check("backward",false,clock.activity(timer,spoof.merged({"duration_ms":-1,"reason":"jail"},true)).ok)
	clock._timestamp = f.normalization-1
	f.politics.schedule(clock._timestamp)
	f.politics.market.publish(clock._timestamp/86400000,f.politics.market.values)
	preload("res://tests/quest_politics_cases.gd").align_wars(f)
	c.conversation.press.expire(clock._timestamp)
	clock._activities["sentence"] = weakref(self)
	activity = {"session":scope,"owner":"sentence","reason":"sentence","operation":"served","duration_ms":F.INTERVAL+1}
	a.check("declaring the activity alone cannot excuse standing",false,clock.activity(self,activity).ok)
	f._law = weakref(self)
	var result: Dictionary = clock.activity(self,activity)
	for i in 100:
		if not clock.pending(): break
		result = clock.continue_pending(self,clock.scheduler.ticket())
	a.check("LAW discards two",true,result.ok and clock.release_activity(self,activity).ok and f.standing(scope,ISSUER).value==-1 and f.normalization==clock.query().timestamp+F.INTERVAL)
	f._law = null
	clock._activities.erase("sentence")
	if not a.result().ok: return
	clock._timestamp = f.normalization-14400000
	f.politics.schedule(clock._timestamp)
	f.politics.market.publish(clock._timestamp/86400000,f.politics.market.values)
	preload("res://tests/quest_politics_cases.gd").align_wars(f)
	c.conversation.press.expire(clock._timestamp)
	if not timer._jump(a,14400000): return
	a.check("ordinary four hour release crosses boundary",0,f.standing(scope,ISSUER).value)
	write(ISSUER,-2)
	if not timer._jump(a,2*F.INTERVAL): return
	var combined: int = f.standing(scope,ISSUER).value
	write(ISSUER,-2)
	if not timer._jump(a,F.INTERVAL) or not timer._jump(a,F.INTERVAL): return
	a.check("split and combined",true,combined==0 and f.standing(scope,ISSUER).value==0)
	write(ISSUER,-1)
	clock._timestamp = f.normalization-600000
	f.politics.schedule(clock._timestamp)
	f.politics.market.publish(clock._timestamp/86400000,f.politics.market.values)
	preload("res://tests/quest_politics_cases.gd").align_wars(f)
	c.conversation.press.expire(clock._timestamp)
	var id := timer._start(a,"equal")
	if not a.result().ok: return
	var tie := []
	var observer := func(result):
		if result.target==ISSUER: tie.append(c.quests.view(id).clocks.first.status)
	f.changed.connect(observer)
	var completed := timer._jump(a,600000)
	f.changed.disconnect(observer)
	if not completed: return
	a.check("deadline precedes standing at exact tie",["expired"],tie)
	if not a.result().ok: return
	write(ISSUER,-1)
	clock._activities.erase("controlled-jail")
	clock._timestamp = f.normalization-60000
	f.politics.schedule(clock._timestamp)
	f.politics.market.publish(clock._timestamp/86400000,f.politics.market.values)
	preload("res://tests/quest_politics_cases.gd").align_wars(f)
	c.conversation.press.expire(clock._timestamp)
	var prior_week: int = f.politics.week
	var opened: Dictionary = c.rest.open_menu()
	var started: Dictionary = c.rest.start("loiter","1")
	a.observations.rest = [opened,started]
	if not started.ok:
		a.check("start loiter",true,false)
		return
	for i in 2000:
		if not c.rest.active() or c.rest.projection().phase=="failed": break
		c.rest.advance(0.05,true)
	a.observations.rest.append(c.rest.projection())
	a.check("real rest reaches zero",true,not c.rest.active() and c.rest.close_menu().ok and f.politics.market.day==clock._timestamp/86400000 and f.politics.week==prior_week+1 and f.standing(scope,ISSUER).value==0)

func calendar_activity_current(request_: Dictionary) -> bool: return activity==request_

func prepare(h, chapter := -1) -> void:
	c = h.core
	scope = c.gates.session
	f = c.factions
	var policy: Dictionary = f.qualify(scope,ISSUER)
	h.observations.applicant = policy
	var actor: Dictionary = c.actors.projection(scope,c.player_actor).record
	h.observations.origin = [actor.identity.name,actor.choices.get("origin",{}).get("social"),f._social.duplicate(),f._reaction]
	h.check("created applicant",true,actor.identity.name=="Mirielle" and actor.choices.has("origin"))
	h.check("locked content",true,h.host.controller.mods.locked)
	h.check("loose guild",true,policy.get("group")=="clerks" and policy.policy.rows[0]==[-1,10,10])
	h.check("ZIP parent",FIGHTERS,query("identity",ISSUER).get("parent"))
	h.check("ZIP rename","Guild clerks",query("identity",ISSUER).get("name"))
	h.check("new or restored exact chapter",chapter,f.standing(scope,ISSUER).get("value"))
	h.check("other neutral",0,f.standing(scope,OTHER).get("value"))
	h.check("DATA stale ticket blocked",false,Catalog.read(c.actors.definitions,f._ticket-1,"identity",ISSUER).ok)
	h.check("live placement",true,c.placed_people.live!=null and c.placed_people.live.rows["record-00661"].affiliation.id==ISSUER and c.placed_people.live.rows["packs/inn.staff#assistant"].affiliation.id==OTHER)

func propagate(id: String, amount: int, policy := "dfu") -> Dictionary:
	var packet := request(id,amount,"delta").merged({"policy":policy,"graph_revision":f._links.revision})
	var result: Dictionary = f.change(c.provider,packet)
	if result.ok: f.acknowledge(c.provider,scope,packet.sequence)
	return result

func political_shop(h, loaded: bool) -> void:
	var politics := preload("res://tests/quest_politics_cases.gd").new()
	politics.bind(self)
	var fixed := PACK+"fixed"
	var west := DFU+"201"
	var east := DFU+"207"
	if not loaded:
		h.check("modded province border war",true,politics.transition("rival",west,east).ok and politics.transition("declare",west,east).ok and politics.transition("end_rivalry",west,east,"expiry").changed)
		h.check("expire authored position",true,politics.transition("end_alliance",fixed,west,"authored_expiry").changed)
		h.expected.war = f.relationship(scope,west,east).war
	var rel: Dictionary = f.relationship(scope,fixed,ISSUER)
	h.check("ZIP slot winner and loose capacity",true,rel.capacity==4 and rel.slots.allies==[[],[ISSUER,1],[]] and not f.relationship(scope,ISSUER,fixed).ally)
	h.check("reciprocal single war",true,h.expected.war.get("id")==1 and F.N.equal_input(f.relationship(scope,east,west).war,h.expected.war) and f.relationship(scope,west,east).slots.enemies[0]==[east,4])
	if loaded and h.result().ok:
		h.check("loaded war-only hostility expires at peace",true,politics.transition("peace",west,east,"native").changed and not f.relationship(scope,east,west).enemy)
		var plus := propagate(fixed,1,"patron")
		h.check("next native route rounds to chapter only",true,plus.ok and plus.results.keys()==[ISSUER] and plus.results[ISSUER].new==0 and f.standing(scope,OTHER).value==0)
		propagate(fixed,-1,"patron")

func writer(h,room_case) -> bool:
	prepare(h)
	if not h.result().ok: return false
	var packet := request(PACK+"fixed",-7)
	h.check("foreign write",false,f.change(self,packet).ok)
	h.check("commit before capture",-7,f.change(c.provider,packet).get("new"))
	if not h.result().ok: return false
	# Publication supplies the leased slot. A bare capture with an empty
	# target fails before QUEST can reject the unclaimed FACT reply.
	var target: Dictionary = c.saves.new_target("Pending standing")
	h.check("standing capture target",true,target.ok and c.quests.has_native_state())
	if not h.result().ok: return false
	var denied: Dictionary = await c.saves.publish(c.saves.save_request(target.target))
	h.check("unacknowledged capture denied",[false,false,"invalid_payload","Owner validation failed: base/quest Unclaimed ITEM or FACT result."],
		[denied.ok,denied.get("committed"),denied.get("kind"),denied.get("reason")])
	h.check("release",true,f.acknowledge(c.provider,scope,packet.sequence))
	if not h.result().ok: return false
	if not room_case._advance(h,f.normalization+43200000-c.calendar.committed_ms(scope),"prepare-standing"): return false
	h.check("effective and opted out",[0,-7],[f.standing(scope,ISSUER).value,f.standing(scope,PACK+"fixed").value])
	h.check("new consequence",-1,write(ISSUER,-1,"delta").get("new"))
	h.expected.standing = {"actor":c.placed_people.live.rows[room_case.CLERK].actor,"boundary":f.boundary}
	if FileAccess.file_exists(h.sandbox.path_join("politics")): political_shop(h,false)
	return h.result().ok

func shop(h,room_case,play,row: Dictionary,other: Dictionary) -> void:
	prepare(h)
	if not h.result().ok: return
	var r: RefCounted = c.quests
	var npc: RefCounted = c.placed_people
	h.check("loaded change without replay",true,h.expected.standing.actor==row.actor and h.expected.standing.boundary==f.boundary and f.standing(scope,PACK+"fixed").value==-7 and f.revision==1 and f.qualify(scope,ISSUER).qualified==0)
	var political := FileAccess.file_exists(h.sandbox.path_join("politics"))
	if political: political_shop(h,true)
	if not h.result().ok: return
	var req := preload("res://tests/quest_execution_cases.gd").request(c,1,PROGRAM,row.actor)
	req.faction = ISSUER
	var wrong: Dictionary = r.start(c.provider,req.merged({"giver":other.actor},true))
	h.check("other clerk cannot acquire authority",true,not wrong.ok and not r.capture_blocked())
	if not h.result().ok: return
	var start: Dictionary = r.start(c.provider,req)
	h.observations.start = start
	h.check("trusted issuer",true,start.kind=="committed" and r.acknowledge(c.provider,scope,1))
	if not h.result().ok: return
	var id: int = start.instance
	await h.frames(8)
	h.check("exact reconstruction",true,r.restore(c.provider,scope,r.snapshot()) and r.view(id).faction==ISSUER)
	if not h.result().ok: return
	var twin: Dictionary = await room_case._choose(h,other,KEY_4)
	h.check("no redirect",true,twin.get("actor")==other.actor and twin.route!="quest")
	if c.conversation.busy(): await room_case.use._press(h,KEY_ESCAPE)
	await room_case._clear_feedback(h)
	write(ISSUER,-25)
	f._magic = weakref(self)
	live = 10
	var score: Dictionary = r.candidates(row.actor,"talk")
	live = 0
	h.check("explicit reaction only and expiry",true,score.get(str(id),{}).get("consumer")==1 and r.candidates(row.actor,"talk").is_empty())
	f._magic = null
	write(ISSUER,-1)
	if not h.result().ok: return
	var offer: Dictionary = await room_case._choose(h,row,KEY_4)
	if not await play._wait(h,"information"): return
	h.check("first branch",true,h.shell.windows.top().data.text=="I cannot sign your letter yet." and r.view(id).locals.refused and not r.view(id).locals.signed)
	var instant: int = c.calendar.committed_ms(scope)
	if h.rendered: await h.capture(h.host,"declined")
	await h.frames(6)
	h.check("paused",instant,c.calendar.committed_ms(scope))
	await play._key(h,KEY_ENTER)
	await h.frames(12)
	if not h.result().ok or not await room_case._return(h): return
	row = npc.live.rows[room_case.CLERK]
	h.check("same actor after return",true,row.actor==req.giver and r.view(id).giver==row.actor and r.view(id).faction==ISSUER and not npc.confirm(r,offer).ok)
	if not h.result().ok: return
	f.changed.connect(listen)
	var boundary: int = f.normalization
	if political:
		var old: Dictionary = f.qualify(scope,ISSUER)
		var result := propagate(FIGHTERS,2)
		var now: Dictionary = f.qualify(scope,ISSUER)
		h.observations.indirect = result
		h.check("only half on ZIP child",true,result.ok and result.results[ISSUER].actual==1 and not result.results.has(OTHER))
		h.check("qualification changes without rank",true,not f.qualification_current(old) and old.qualified==0 and now.qualified==1 and now.earned==-1 and c.calendar.committed_ms(scope)<boundary)
	else:
		if not room_case._advance(h,boundary-1-c.calendar.committed_ms(scope),"before-standing"): return
		h.check("not early",-1,f.standing(scope,ISSUER).value)
		for i in 40:
			await h.frames(1)
			if c.calendar.committed_ms(scope)>=boundary and not c.calendar.pending(): break
	h.observations.standing = [boundary,c.calendar.committed_ms(scope),events]
	h.check("ordinary crosses once",true,f.standing(scope,ISSUER).value==0 and f.standing(scope,OTHER).value==0 and f.standing(scope,PACK+"fixed").value==-7 and events.count([ISSUER,1,0])==1)
	if not h.result().ok: return
	await room_case._choose(h,row,KEY_4)
	if not await play._wait(h,"information"): return
	var view: Control = h.shell.dungeon_message
	h.observations.popup = [view._scroll.get_parent().position,view._scroll.get_parent().size,view._scroll.size,view._scroll.get_child(0).text,view.scale]
	h.check("changed branch",true,h.shell.windows.top().data.text=="You have our trust. I will sign the letter." and view._scroll.has_focus() and r.view(id).locals.signed)
	if h.rendered: await h.capture(h.host,"trusted")
	await play._key(h,KEY_ENTER)
	await h.frames(10)
	h.check("dismissed and quest state retained",true,c.gates.gameplay_input() and r.has_native_state())
	if not h.result().ok: return
	# A scheduled second copy must survive controlled reconstruction without
	# changing issuer or consuming the request. Hold the actual picker open.
	req.sequence = 2
	req.mode = "scheduled"
	var queued: Dictionary = r.start(c.provider,req)
	h.check("second pending",true,queued.kind=="queued" and r.restore(c.provider,scope,r.snapshot()) and r.start(c.provider,req)==queued)
	if not h.result().ok: return
	for i in 90:
		if not r.view(2).is_empty(): break
		await h.frames(1)
	h.check("second activated",true,r.view(2).get("faction")==ISSUER and r.acknowledge(c.provider,scope,2))
	if not h.result().ok: return
	await room_case._choose(h,row,KEY_4)
	if not await play._wait(h,"quest-choice"): return
	var stale: Dictionary = r._choice.offer.duplicate(true)
	var before: Dictionary = r.view(id).tasks
	if political: h.check("indirect change before confirmation",-1,propagate(FIGHTERS,-2).results[ISSUER].new)
	else: h.check("change before confirmation",-1,write(ISSUER,-1).get("new"))
	await play._key(h,KEY_ENTER)
	await h.frames(8)
	h.check("stale confirmation has no effect",true,not npc.held(row.actor) and h.shell.windows.top().is_empty() and before==r.view(id).tasks and not r.view(2).locals.signed and not r.view(2).locals.refused and not npc.confirm(r,stale).ok)

func _growth(a) -> void:
	a.observations.growth = []
	for pair in [[32,1],[128,1],[128,32]]:
		var depth: int = pair[1]
		var resources := {}
		var rows := {}
		for i in pair[0]:
			var parent := "" if i%depth==0 else PACK+"branch-"+str(i-1)
			var row := entry("branch-"+str(i),parent,1)
			rows[row.id] = {"value":row.value,"fields":{},"winner":{}}
		resources[Inputs.DOMAIN+":packs/lantern.pack"] = {"records":rows}
		var t := Time.get_ticks_usec()
		var graph := Inputs.graph(resources)
		var catalog := Catalog.new()
		var issues := catalog.build(Inputs.catalog(resources),graph,{})
		var built := Time.get_ticks_usec()-t
		t = Time.get_ticks_usec()
		var leaf := {}
		var read := {"fact":"identity","key":PACK+"branch-"+str(pair[0]-1)}
		for i in 1000: leaf = catalog.query(read)
		a.observations.growth.append([rows.size(),depth,built,Time.get_ticks_usec()-t])
		a.check("depth "+str(depth),true,issues.is_empty() and leaf.ancestry.size()==depth-1)
