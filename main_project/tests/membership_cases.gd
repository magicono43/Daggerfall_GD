extends "res://tests/placed_cases.gd"
const BLOCK := "placement-00009"

const Overlay = preload("res://tests/guild_overlay.gd")

static func install_membership(h) -> bool:
	var chosen := FileAccess.get_file_as_string(h.sandbox.path_join("membership")).strip_edges()
	if chosen=="sky-mod": return load("res://tests/quest_action_cases.gd").install_signal(h)
	if chosen=="guild-mod": return load("res://tests/guild_offer_cases.gd").install_mod(h)
	if chosen in ["order","claim","blocked","retry","used","inactive","return","services"]: return load("res://tests/benefit_cases.gd").install(h,chosen)
	if chosen=="shop": return setup(h)
	if chosen not in ["mod","reload","mismatch"]: return true
	if not Overlay.install(h,chosen): return false
	var scenario: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry.json"))
	var actor: Dictionary = scenario.entries[0].value.actor
	actor.skills.illusion = 43
	actor.skills.mysticism = 34
	scenario.operation = "patch"
	scenario.entries = [{"id":scenario.entries[0].id,"value":{"actor":actor}}]
	return Mods._put(h.host.controller.mods.root.path_join("Overrides/applicant.json"),scenario)

func hall(h) -> void:
	if FileAccess.get_file_as_string(h.sandbox.path_join("membership")).strip_edges()=="shop":
		await outside(h)
		return
	var w: RefCounted = h.core.world
	var terrain := preload("res://tests/terrain_play_cases.gd").new()
	h.observations.placements = []
	var area: Dictionary = h.core.actors.definitions.point_query("world.arrivals",{"op":"area","host":HOST,"site":SITE,"placement":BLOCK})
	if not area.ok:
		h.observations.unavailable = area
		h.check("guild block",true,false)
		return
	var halls: Array = area.area.buildings.filter(func(b):return b.access.faction==40)
	h.observations.halls = [area.area.center,halls]
	h.check("Mages Guild",1,halls.size())
	if not h.result().ok: return
	var room: Dictionary = area.doorways.interiors.filter(func(r):return r.building==halls[0].building)[0]
	var gate: String = area.doorways.links.filter(func(d):return d.get("interior")==room.id and not d.has("return_only"))[0].id
	h.observations.gate = gate
	if not await terrain._settle(h) or not await terrain._place(h,51.2,430,180): return
	if not await terrain._place(h,-51.2,686.0,-90) or not await _settle_streets(h,"hall"): return
	var elapsed: int = h.core.calendar.query().timestamp%86400000
	if elapsed<39600000 or elapsed>=82800000:
		if not _advance(h,(129600000-elapsed)%86400000,"open-hour"): return
	var job: Dictionary = w.residency._jobs.get(area.area.id+"/"+BLOCK,{})
	h.check("physical threshold",true,not job.is_empty() and job.unit.doors.has(gate))
	if not h.result().ok: return
	h.observations.doors = {}
	for key: String in job.unit.doors:
		if key.begins_with(room.id):
			var exterior: Dictionary = job.unit.doors[key].link.exterior
			h.observations.doors[key] = [exterior.position,exterior.normal]
			if exterior.position.y<job.unit.doors[gate].link.exterior.position.y: gate = key
	h.observations.gate = gate
	var door: Dictionary = job.unit.doors[gate].link.exterior
	var target: Vector3 = job.unit.root.global_position+door.position
	var point: Vector3 = target+door.normal*1.7-w.spatial.translation
	h.observations.door = [point,target]
	if not await terrain._place(h,point.x,point.z,0): return
	h.aim(job.unit.root.global_position+door.position)
	await h.frames(6)
	h.observations.aimed = [h.core.interactions.target(),_position(h),job.unit.root.global_position+door.position]
	h.check("guild door",gate,h.core.interactions.target().get("target",{}).get("id",""))
	if not h.result().ok: return
	var sorcerer := FileAccess.get_file_as_string(h.sandbox.path_join("membership")).strip_edges()=="sorcerer"
	if sorcerer:
		var owner: RefCounted = h.core.factions.membership
		var scope: String = h.core.gates.session
		if not _advance(h,11*3600000,"closed"): return
		var doorways := preload("res://scripts/world/building_routes.gd")
		var entry: Dictionary = h.core.interactions.target().target
		owner._commit(owner.qualify(scope,MAGES),5,"joined")
		h.check("rank 5 closed",false,doorways.status(w,entry).allowed)
		owner._commit(owner.qualify(scope,MAGES),6,"promoted")
		h.check("rank 6 entrance",true,doorways.status(w,entry).allowed and not doorways.status(w,entry).hours)
		if not h.result().ok: return
	await use._press(h,KEY_2)
	if not await _trip(h,use,"building",false): return
	await h.frames(6)
	var live: RefCounted = h.core.placed_people.live
	h.observations.hall_staff = [live.room,live.rule,live.clock,_position(h),live.rows.values().map(func(r):return [r.key,r.point,r.actor,r.provider,r.faction])]
	var row: Dictionary = live.rows["record-00230"]
	if sorcerer:
		h.check("valid after-hours audience",true,not live.clock.hours and preload("res://scripts/econ/provider_access.gd").guild_staff(live,row,h.core).reason=="")
		if FileAccess.file_exists(h.sandbox.path_join("commerce")):
			ready(h)
			await load("res://tests/quest_politics_cases.gd").new().merchandise(h,self)
			return
		if not _advance(h,13*3600000,"reopen"): return
		await h.frames(4)
	h.check("staffed",true,row.provider and row.faction==63 and live.clock.hours)
	if not h.result().ok: return
	if not await h._approach(false,Vector3(6.4,0.91,2.5)):
		h.check("placed applicant",true,false)
		return
	var t := await _aim(h,row)
	h.observations.clerk = [t,h.core.placed_people.people[row.actor]]
	h.check("reach",true,t.get("actor")==row.actor)
	if not h.result().ok: return
	ready(h)
	if mode=="applicant":
		h.check("created outsider before work",true,m.members.is_empty() and not c.quests.capture_blocked())
		h.expected.membership = Native.capture(m)
		if h.result().ok: await h._save("occupied")
		return
	if mode=="sky-mod":
		await load("res://tests/quest_action_cases.gd").new().play(h,self)
		return
	if mode=="guild-mod":
		await load("res://tests/guild_offer_cases.gd").new().mod_play(h,self)
		return
	if mode in ["sorcerer","order"]:
		await load("res://tests/benefit_cases.gd").new().write_hall(h,self)
		return
	if mode=="mod":
		await Overlay.new().exercise(h,self)
		return
	if mode=="write":
		await writer(h)
		return
	h.observations.activation = await _click(h,KEY_4)
	await h.frames(5)
	h.observations.popup = h.shell.windows.top()
	h.check("applicant menu","menu",h.shell.windows.top().get("data",{}).get("stage"))
	if h.result().ok: await use._press(h,KEY_E)

const MAGES := "packs/dfu#faction-40"
const Native = preload("res://scripts/fact/membership_native.gd")
var facts := preload("res://tests/quest_fact_cases.gd").new()
var m: RefCounted
var c: RefCounted
var mode := ""
var form := "ordinary"
var version := 1
var events := []

func membership_context(_scope: String,_actor: String) -> Dictionary:
	return {"set":form,"revision":version}

func switch_set(next: String) -> void:
	form = next
	version += 1
	m.recruitment.wake()

func ready(h) -> void:
	c = h.core
	m = c.factions.membership
	facts.c = c
	facts.f = c.factions
	facts.scope = c.gates.session
	mode = FileAccess.get_file_as_string(h.sandbox.path_join("membership")).strip_edges()
	h.observations.stages = []
	h.observations.transitions = events
	h.observations.applicant = c.factions.qualify(facts.scope,MAGES)
	m.changed.connect(observe_change)

func observe_change(event: Dictionary) -> void:
	events.append([event,c.factions.qualify(facts.scope,event.guild).get("earned")])

func see(h,label: String, shot := "") -> bool:
	await h.frames(4)
	var data: Dictionary = h.shell.windows.top().get("data",{})
	h.observations.stages.append(data)
	if data.get("stage")=="stale":
		var visit: RefCounted = c.placed_people.guild
		var q: Dictionary = visit.offer.terms
		var fresh: Dictionary = m.qualify(facts.scope,q.provider)
		h.observations.delta = [q.actor_revision,fresh.get("actor_revision"),q.keys().filter(func(key):return fresh.get(key)!=q[key]),visit.offer.get("result")]
	h.check("guild stage "+label,label,data.get("stage",""))
	if h.rendered and shot!="" and h.result().ok: await h.capture(h.host,shot)
	return h.result().ok

func open_menu(h, label := "menu", shot := "", staff := "record-00230") -> bool:
	var row: Dictionary = c.placed_people.live.rows[staff]
	if (await _aim(h,row)).get("actor")!=row.actor:
		h.check("speaker visible",true,false)
		return false
	var t := Time.get_ticks_usec()
	h.observations.activation = await _click(h,KEY_4)
	if not h.observations.has("first_us"): h.observations.first_us = Time.get_ticks_usec()-t
	else: h.observations.repeat_us = Time.get_ticks_usec()-t
	return await see(h,label,shot)

func press(h,k: Key,label: String,shot := "") -> bool:
	await use._press(h,k)
	return await see(h,label,shot)

func deeds(kind: String,count: int) -> bool:
	for i in count:
		var event := {"session":facts.scope,"character":c.saves.current_character(),"actor":c.player_actor,"sequence":m.recruitment.cursor+1,"outcome":"success","deed":kind,"committed":true}
		if not m.recruitment.deed(c.provider,event).ok or m.recruitment.deed(c.provider,event).ok: return false
	return true

func writer(h) -> void:
	h.check("Mage qualifies",true,h.observations.applicant.get("admission",false))
	if not h.result().ok: return
	if not await open_menu(h) or not await press(h,KEY_J,"confirm") or not await press(h,KEY_Y,"joined") or not await press(h,KEY_ENTER,""): return
	h.check("one join after commitment",true,events.size()==1 and events[0][1]==0)
	h.check("qualified theft",true,deeds("theft",10))
	h.check("partial watch progress",true,deeds("watch-kill",2))
	if not h.result().ok: return
	if not _advance(h,28*86400000,"due-review"): return
	h.check("no review on tick",1,events.size())
	h.check("indoor due",1,m.recruitment.waiting.size())
	if not facts.write(MAGES,20).ok: h.check("prepared rank",true,false)
	if not await open_menu(h,"promoted") or not await press(h,KEY_ENTER,"menu") or not await press(h,KEY_E,""): return
	h.check("controlled transformation binding",true,m.bind([{"owner":"MAGIC","provider":self,"lifetime":"session","ready":true,"membership_set":true}]))
	switch_set("vampire")
	if not await open_menu(h) or not await press(h,KEY_J,"confirm") or not await press(h,KEY_Y,"joined") or not await press(h,KEY_ENTER,""): return
	switch_set("ordinary")
	m._transform = null
	h.check("independent memberships",true,m.members.size()==2 and m.members["ordinary/"+MAGES].rank>0 and m.members["vampire/"+MAGES].rank==0)
	if not h.result().ok: return
	h.expected.membership = Native.capture(m)
	h.observations.native = h.expected.membership
	await h._save("occupied")

func reader(h) -> void:
	ready(h)
	if mode in ["inactive","return"]:
		var south := "ordinary/"+Overlay.Second
		var source: Dictionary = h.expected.membership
		var target: Dictionary = source.inactive if mode=="inactive" else source.members
		var prior: Dictionary = source.members if mode=="inactive" else source.inactive
		target[south] = prior[south]
		prior.erase(south)
	h.check("exact FACT with no replay",true,Native.N.equal_input(h.expected.membership,Native.capture(m)) and events.is_empty())
	if not h.result().ok: return
	if mode.begins_with("sky"):
		await load("res://tests/quest_action_cases.gd").new().play(h,self)
		return
	if mode=="inspection":
		await load("res://tests/guild_offer_cases.gd").new().outsider(h,self)
		return
	if mode in ["offers","rewards"]:
		await load("res://tests/guild_offer_cases.gd").new().exercise(h,self)
		return
	if mode=="picker":
		await load("res://tests/guild_offer_cases.gd").new().cold(h,self)
		return
	if mode=="services":
		await load("res://tests/guild_service_cases.gd").new().exercise(h,self)
		return
	if mode=="inactive":
		var old: String = c.gates.session
		var identity: Dictionary = h.expected.occupied.identity
		h.check("history without benefits",true,m.inactive.size()==1 and m.qualify(old,Overlay.Second).get("kind")=="no_provider" and m.group(old,"scribes").members.size()==1)
		await h.load_slot(identity,true,"",true)
		await h.frames(3)
		h.check("cancel releases motion custody",true,h.shell.ground._hold==0 and not h.shell.ground._attempted and h.shell.ground._pending.is_empty())
		h.check("live cancel preserves scope",true,c.snapshot().ready and old==c.gates.session)
		if not h.result().ok: return
		c.saves._policy.prompt_manual = false
		await h.load_slot(identity,false,"Cancel",true)
		await h.frames(3)
		h.check("suppressed cancel releases motion custody",true,h.shell.ground._hold==0 and not h.shell.ground._attempted and h.shell.ground._pending.is_empty())
		h.check("no discard cancel preserves scope",true,c.snapshot().ready and old==c.gates.session)
		if not h.result().ok: return
		var start := Time.get_ticks_msec()
		await h.load_slot(identity,false,"timer",true)
		h.check("suppressed prompt timer",true,c.snapshot().ready and old!=c.gates.session and Time.get_ticks_msec()-start>=4000)
		if not h.result().ok: return
		await h.frames(6)
		await h._save("occupied")
		return
	if mode in ["visit","claim","blocked","retry","used","return"]:
		await load("res://tests/benefit_cases.gd").new().read_hall(h,self)
		return
	if mode=="reload":
		await Overlay.new().read(h,self)
		return
	if not await open_menu(h,"menu","member"): return
	h.check("rank recognized",true,c.placed_people.guild.offer.terms.earned>0)
	var art: RefCounted = h.host.controller.providers.creation_art
	var clicks: int = art.click_submissions
	h.key(KEY_E,true)
	await h.frames(2)
	h.check("Exit waits for release",true,c.placed_people.guild.opened() and (not h.rendered or art.click_submissions==clicks+1))
	h.key(KEY_E,false)
	if not await see(h,""): return
	var key := "ordinary/"+MAGES
	var first: Dictionary = m.members[key].duplicate()
	var today: int = m.day()
	var original := Native.capture(m)
	var forged := original.duplicate(true)
	forged.contacts["ordinary/packs/dfu#faction-42"].due = str(m.now()+1)
	h.check("tampered deadline",false,Native.valid(c.actors.definitions,forged,m.now()))
	forged = original.duplicate(true)
	forged.members[key].rank_id = "rank-9"
	h.check("wrong rank identity",false,Native.valid(c.actors.definitions,forged,m.now()))
	forged = original.duplicate(true)
	forged.members[key].changed = today+1
	h.check("future rank date",false,Native.valid(c.actors.definitions,forged,m.now()))
	forged = original.duplicate(true)
	forged.members[key].instance = forged.members["vampire/"+MAGES].instance
	h.check("reused identity",false,Native.valid(c.actors.definitions,forged,m.now()))
	h.check("prior untouched",original,Native.capture(m))
	var old := {"session":facts.scope,"character":c.saves.current_character(),"actor":c.player_actor,"sequence":12,"outcome":"success","deed":"watch-kill","committed":true}
	h.check("deed cursor restored",false,m.recruitment.deed(c.provider,old).ok)
	if not h.result().ok: return
	if not await open_menu(h) or not await press(h,KEY_R,"confirm","resign"): return
	var stale: Dictionary = c.placed_people.guild.offer
	if not await press(h,KEY_N,"menu") or not await press(h,KEY_E,""): return
	h.check("declined resignation",first,m.members[key])
	if not await open_menu(h) or not await press(h,KEY_R,"confirm"): return
	if not await press(h,KEY_Y,"resigned") or not await press(h,KEY_ENTER,""): return
	h.check("standing retained",20,c.factions.standing(facts.scope,MAGES).value)
	h.check("denial prepared",true,facts.write(MAGES,-1).ok)
	if not await open_menu(h,"menu","applicant") or not await press(h,KEY_J,"standing","denial") or not await press(h,KEY_ENTER,""): return
	h.check("recognized again",true,facts.write(MAGES,0).ok)
	if not await open_menu(h) or not await press(h,KEY_J,"confirm","confirm"): return
	if not await press(h,KEY_N,"menu") or not await press(h,KEY_E,""): return
	h.check("no admission on decline",false,m.members.has(key))
	if not await open_menu(h) or not await press(h,KEY_J,"confirm"): return
	h.check("standing changed",true,facts.write(MAGES,1).ok)
	if not await press(h,KEY_Y,"stale") or not await press(h,KEY_ESCAPE,""): return
	if not await open_menu(h) or not await press(h,KEY_J,"confirm"): return
	h.aim(Vector3(6.4,1.2,-3)+c.world.spatial.translation)
	if not await press(h,KEY_Y,"stale") or not await press(h,KEY_ENTER,""): return
	h.check("no admission from stale claims",false,m.members.has(key))
	if not h.rendered and not await _adversarial(h): return
	if not await open_menu(h) or not await press(h,KEY_J,"confirm") or not await press(h,KEY_Y,"joined","welcome") or not await press(h,KEY_ENTER,""): return
	var rejoined: Dictionary = m.members[key].duplicate()
	h.check("new membership dates",true,rejoined.instance!=first.instance and rejoined.joined==today and rejoined.changed==today and rejoined.rank==0)
	h.check("old resignation",false,m.confirm(c.placed_people,stale,"resign").ok)
	h.check("promotion prepared",true,facts.write(MAGES,20).ok)
	if not _advance(h,27*86400000,"not-yet"): return
	if not await open_menu(h) or not await press(h,KEY_E,""): return
	h.check("unchanged at day 27",rejoined,m.members[key])
	if not _advance(h,86400000,"day28"): return
	h.check("read inert",0,m.qualify(facts.scope,MAGES).earned)
	if not await open_menu(h,"promoted","promotion") or not await press(h,KEY_ENTER,"menu") or not await press(h,KEY_E,""): return
	h.check("highest contiguous",2,m.members[key].rank)
	if not _advance(h,28*86400000,"unchanged"): return
	if not await open_menu(h) or not await press(h,KEY_E,""): return
	h.check("no date renewal",today+28,m.members[key].changed)
	h.check("demotion prepared",true,facts.write(MAGES,0).ok)
	if not await open_menu(h,"demoted","demotion") or not await press(h,KEY_ENTER,"menu") or not await press(h,KEY_E,""): return
	h.check("multi-rank demotion",0,m.members[key].rank)
	if not _advance(h,28*86400000,"expulsion"): return
	h.check("standing lost",true,facts.write(MAGES,-5).ok)
	if not await open_menu(h,"expelled","expelled") or not await press(h,KEY_ENTER,""): return
	h.check("only ordinary expelled",true,not m.members.has(key) and m.members.has("vampire/"+MAGES) and events.size()==5)
	h.check("expulsion cause","standing",events.back()[0].get("requirement"))
	h.check("no retained authority",true,c.gates.gameplay_input() and not c.placed_people.guild.opened() and c.placed_people._choice.is_empty())

# Keep controls outside the stock writer and rendered reader. The same
# projected service and ordinary UI run against controlled loss of authority.
func _adversarial(h) -> bool:
	var people: RefCounted = c.placed_people
	var row: Dictionary = people.live.rows["record-00230"]
	var prior := Native.capture(m)
	var scope: String = facts.scope
	var q: Dictionary = m.qualify(scope,MAGES)
	for field in ["ticket","character","session","set","transformation","guild","variant","member","earned","revision","actor","provider","group","day","version","skills","policy"]:
		var other := q.duplicate(true)
		other[field] = "different"
		h.check("revalidate "+field,false,m.same_terms(q,other))
	var access := preload("res://scripts/econ/provider_access.gd")
	var policy := preload("res://scripts/data/placed_policy.gd")
	h.check("service remains closed",true,access.resolve(people.live,row).reason=="restricted" and access.guild_staff(people.live,row).reason=="")
	h.check("lookalike has no authority",false,policy.guild_provider(c.actors.definitions,people.live.rule,row.merged({"provider":false},true)).ok)
	h.check("shop 510",false,policy.guild_provider(c.actors.definitions,people.live.rule.merged({"faction":510},true),row).ok)
	h.check("hours",false,access.guild_staff(people.live,row.merged({"active":false},true)).reason=="")
	h.check("one participant",true,people.bind_participant(c.provider,scope,c.quests))
	h.check("context bound",true,m.bind([{"owner":"MAGIC","provider":self,"lifetime":"session","ready":true,"membership_set":true}]))
	if not h.result().ok: return false
	if not await open_menu(h): return false
	await use._press(h,KEY_T)
	h.check("Talk or scoped refusal",true,c.conversation.busy() and not c.quests.capture_blocked())
	await use._press(h,KEY_G if c.conversation.window!="" else KEY_ENTER)
	if not await see(h,""): return false
	if not await open_menu(h) or not await load("res://tests/guild_offer_cases.gd").new().decline(h,self,false): return false
	for flag in ["permission","hidden","revision","set","retire"]:
		if not await open_menu(h) or not await press(h,KEY_J,"confirm"): return false
		match flag:
			"set": switch_set("vampire")
			"revision": people.changed(row)
			"retire":
				h.shell.windows.retire_layer(people.guild.prompt,scope)
				await h.frames(4)
				h.check("retired before confirmation",true,not people.guild.opened() and c.gates.gameplay_input())
				continue
			_: h.check("apply "+flag,true,people.restrict_actor(c.quests,row.actor,flag,true))
		if not await press(h,KEY_Y,"stale") or not await press(h,KEY_ESCAPE,""): return false
		if flag=="set": switch_set("ordinary")
		if flag in ["permission","hidden"]: h.check("release "+flag,true,people.restrict_actor(c.quests,row.actor,flag,false))
	h.check("no writes",true,Native.capture(m)==prior)
	return h.result().ok
