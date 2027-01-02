extends RefCounted
## Drive the same committed TIME provider as the QUEST clock cases.
const Plan = preload("res://scripts/quest/startup_plan.gd")
const Packs = preload("res://tests/opening_pack.gd")
const Equal = preload("res://scripts/data/actor_input_formats.gd")
const LADY := "packs/dfu#faction-352"
var clock := preload("res://tests/quest_time_cases.gd").new()
var r: RefCounted
var h: RefCounted

class MissingHandler extends "res://scripts/quest/execution_ports.gd":
	var unavailable := ""
	var notified := []
	var blocked := false
	func handler(command: String) -> bool:
		var c: RefCounted = core.get_ref()
		var r: RefCounted = c.quests
		if unavailable=="" and r.opening.producing and r._observer==null:
			r._observer = weakref(self)
		return command!=unavailable and super.handler(command)
	func quest_started(event: Dictionary) -> bool:
		var c: RefCounted = core.get_ref()
		var r: RefCounted = c.quests
		if notified.is_empty() and r.opening._queue.is_empty() and r._busy:
			c.finish_opening(r.opening,c.ticket(),"")
			r.opening._present()
			blocked = c.busy() and not c.snapshot().ready and r.opening.current() and not r._eligible()
		notified.append(event.definition)
		return r._instances.has(event.instance)

class MissingStory extends RefCounted:
	func content_ticket() -> int: return 1
	func point_query(_domain: String, request: Dictionary) -> Dictionary:
		if request.quest_read=="startup": return {"ok":true,"value":Plan.BUILTINS}
		return {"ok":request.id!=Plan.STORY}

static func probe_results(a) -> void:
	var r: RefCounted = a.core.quests
	a.check("required story preflight",false,r.opening.prepare(MissingStory.new(),true).ok)
	a.check("one start notification per commitment",[Plan.TUTORIAL,Plan.STORY],r.ports.notified)
	a.check("empty queue during producer stays gated",true,r.ports.blocked)
	r._observer = null

static func deny(a,command: String) -> void:
	var ports := MissingHandler.new(a.core)
	ports.shell = a.core.quests.ports.shell
	ports.unavailable = command
	a.core.quests.ports = ports

static func ordering(a) -> void:
	var rows := [{"id":"b","definition":"qb","rank":0,"after":["d"]},{"id":"c","definition":"qc","rank":0,"after":[]},{"id":"a","definition":"qa","rank":0,"after":[]},{"id":"d","definition":"qd","rank":1,"after":[]}]
	a.check("dependency then pack then id",["a","c","d","b"],Plan.order(rows).rows.map(func(x):return x.id))
	for key in ["id","definition","after","cycle"]:
		var bad := rows.duplicate(true)
		if key=="cycle": bad[3].after = ["b"]
		elif key=="after": bad[3].after = ["missing"]
		else: bad[3][key] = bad[0][key]
		a.check("reject "+key,true,Plan.order(bad).has("error"))
	for n in [2,32,256]:
		var many := []
		for i in n: many.append({"id":str(i),"definition":"q"+str(i),"rank":i%4,"after":[]})
		var start := Time.get_ticks_usec()
		var plan := Plan.order(many)
		a.observations["order_us_"+str(n)] = Time.get_ticks_usec()-start
		a.check("all registrations",n,plan.rows.size())
	var registry: RefCounted = a.core.actors.definitions
	var d := preload("res://scripts/quest/definition_catalog.gd").read(registry,registry.content_ticket(),"definition",Plan.STORY)
	var sites: Array = d.value.startup_sites.values()
	a.check("two validated taverns",2,sites.size())
	for n in [2,32,256]:
		var accepted := 0
		var start := Time.get_ticks_usec()
		for i in n:
			var candidate: Dictionary = sites[i%sites.size()][0]
			if a.core.quests.sites.reserve(candidate,[]).has("links"): accepted += 1
		a.observations["reserve_us_"+str(n)] = Time.get_ticks_usec()-start
		a.check("candidate capacity checks",n,accepted)

static func facts(runtime) -> Dictionary:
	var active := []
	for q in runtime._instances.values(): active.append(q.state.duplicate(true))
	return {"flags":runtime._flags,"history":runtime._history,"active":active,"outcomes":runtime._outcomes.values(),"serial":runtime._serial}

static func started(a) -> void:
	var runtime: RefCounted = a.core.quests
	a.check("retired startup",true,runtime.opening.ticket.is_empty() and runtime.messages.pending.is_empty() and runtime._pending.is_empty() and runtime._deliveries.is_empty())
	var journal: Array = runtime.journal.keys("active")
	a.check("step zero transferred once",true,journal.filter(func(k):return k[2]=="mission").size()==1 and not journal.any(func(k):return k[2]=="1010"))
	var request := {"session":runtime.scope,"character":runtime._character,"definition":Plan.STORY,"origin":"script","giver":"","faction":0,"mode":"immediate","offer":{},"sequence":runtime._sequence+1,"after":0,"wait":false,"prerequisites":[],"settlement":Plan.HOLD}
	a.check("one-time history blocks competing start","consumed",runtime.start(a.core.provider,request).kind)
	request.origin = "startup/forged"
	a.check("no external activation","unauthorized",runtime.start(a.core.provider,request).kind)
	a.check("independent story",true,runtime.taken(Plan.STORY) and not runtime.taken(Plan.TUTORIAL) and runtime._flags.get("dfu:await-quest-257",false))
	if a.opening_case=="warning":
		a.check("no optional residue",true,runtime._serial==1 and runtime.view(1).definition==Plan.STORY and not runtime._flags.has("dfu:await-quest-255") and runtime.book.exact.size()==1 and runtime._outcomes.is_empty())
		return
	a.check("story journal",["1010"],runtime.view(2).get("journal"))
	a.check("No handoff",a.observations.opening.size()==2,runtime._flags.get("dfu:await-quest-255",false))
	a.check("one start each",5 if a.opening_case=="pack" else 2,runtime._serial)
	if a.opening_case=="pack": Packs.check_pack(a)
	a.observations.inn = runtime.view(2).get("sites",{})

static func loaded(a,saved: Dictionary) -> void:
	var runtime: RefCounted = a.core.quests
	if saved.has("quests"):
		a.check("same assignments and story facts",true,Equal.equal_input(saved.quests,facts(runtime)))
	elif runtime._serial==0:
		a.check("legacy stays unstarted",true,runtime._flags.is_empty() and runtime._history.is_empty())
	a.check("no startup dispatch",true,runtime.opening.ticket.is_empty() and runtime.messages.pending.is_empty())
	if runtime._serial>0:
		var handoffs: Array = Plan.HANDOFFS.values()
		if runtime._instances.has(1): handoffs.pop_front()
		a.check("only outstanding stable targets",handoffs,runtime.campaign_handoffs())

static func pointer_answer(a, ui: Control, id: String) -> void:
	const Pointer = preload("res://tests/pointer_focus_cases.gd")
	var button: Button = ui.answers[id]
	var point := button.get_global_rect().get_center()
	var ink: Color = preload("res://scripts/ui/creation_popup.gd").TEXT_COLOR
	var art: RefCounted = a.host.controller.providers.creation_art
	var before: int = art.click_submissions
	var token: String = ui.layer.id
	var label := "tutorial-"+id
	a.check(label+" starts unselected",true,ui._selected=="" and button.size==Vector2(32,16))
	a.key(KEY_ENTER,true)
	a.key(KEY_ENTER,false)
	Pointer.move(a,point)
	await Pointer.inspect(a,button,label+"-hover",false,ink,false)
	a.key(KEY_RIGHT if id=="yes" else KEY_LEFT,true)
	a.key(KEY_RIGHT if id=="yes" else KEY_LEFT,false)
	await Pointer.inspect(a,button,label+"-keyboard",true,ink)
	a.check(label+" silent navigation",true,art.click_submissions==before and ui._armed=="" and ui._selected==id)
	Pointer.edge(a,point,true)
	await Pointer.inspect(a,button,label+"-held",false,ink)
	a.check(label+" armed once",true,ui._armed==id and ui._selected==id and ui.layer.id==token and art.click_submissions==before+1)
	Pointer.edge(a,point,false)
	await Pointer.frame(a,label+"-release")
	a.check(label+" released once",true,a.shell.windows.top().get("id")!=token and art.click_submissions==before+1)

func page(number: String, code := KEY_Y) -> bool:
	for i in 180:
		var ui: Control = h.shell.dungeon_message
		if is_instance_valid(ui) and ui._shown and r.messages.active!=0:
			var msg: Dictionary = ui._plan.scope
			h.observations.pages.append([msg.quest,msg.message,ui._pages])
			h.check("page "+number,number,msg.message)
			if msg.message!=number: return false
			var token: String = ui.layer.id
			if h.opening_case=="pointer" and code==KEY_N:
				await pointer_answer(h,ui,"no")
			else: await h.tap(code)
			h.check("closed "+number,true,h.shell.windows.top().get("id")!=token)
			return h.result().ok
		await h.frames(1)
	h.observations.missing = [number,r._awake,r.view(1),r.view(2),h.shell.windows.top(),r._eligible()]
	h.check("missing "+number,true,false)
	return false

func expire(id: int, name: String) -> bool:
	var row: Dictionary = r.view(id).clocks.get(name,{})
	h.check("armed "+name,"running",row.get("status"))
	if not h.result().ok: return false
	if not clock._jump(h,row.due-r.now()-1): return false
	h.check("last millisecond "+name,"running",r.view(id).clocks[name].status)
	if not clock._jump(h,1): return false
	h.check("cutoff "+name,"expired",r.view(id).clocks[name].status)
	return h.result().ok

func letter(role: String, number: String) -> bool:
	var id: Dictionary = r.view(2).objects[role]
	var record: Dictionary = h.core.items.inspect(r.scope,id).record
	var input := preload("res://tests/reading_inventory_cases.gd").new()
	input._host = weakref(h)
	await h.tap(KEY_B)
	if not await input._click("filter-misc") or not await input._click("mode-use") or not await input._click(input._key(record)): return false
	var reader: Control = h.core.world.readables._view
	h.check("real letter "+role,true,is_instance_valid(reader) and reader.current() and reader.edition.get("letter")==number)
	if not h.result().ok: return false
	h.observations[role] = reader.edition
	await h.tap(KEY_ESCAPE)
	await h.tap(KEY_ESCAPE)
	return true

func setup(a) -> void:
	h = a
	r = h.core.quests
	clock._bind(h.core)
	h.observations.jumps = []
	h.observations.pages = []
	h.core.calendar._activities["controlled-jail"] = weakref(clock)

func lessons() -> bool:
	var n := 0
	for number in ["1013","1015","1020","1025","1030","1031","1035","1040","1041"]:
		n += 1
		if not expire(1,"page"+str(n)) or not await page(number): return false
		await h.frames(12)
	h.check("real PH predicate",true,r.view(1).locals.travel and (h.core.world.outdoors() or r.messages.active==0))
	return h.result().ok

func exercise(a,doors) -> void:
	setup(a)
	h.observations.story = r.view(2)
	if h.opening_case=="meeting":
		var topic := "clue/2/dialogue.lady"
		h.check("information and news",true,r.talk_topics(r.scope).get(topic,{}).get("label")=="Lady Brisienna" and r.talk_topics(r.scope)[topic].answer!=r.talk_topics(r.scope,2,true)[topic].answer)
		if await letter("invitation","1020"): await meeting(doors)
		return
	if h.opening_case=="city":
		await city(doors)
		return
	if h.opening_case=="terminal":
		h.check("mission still active",true,r.journal.keys("active")==[["active",2,"mission"]] and r.journal.record(["active",2,"mission"],{}).text.contains("mission"))
		h.check("both earned handoffs",true,r._flags.get("dfu:await-quest-255",false) and r._flags.get("dfu:await-quest-257",false))
		h.check("terminal story",true,r.latest(Plan.STORY).get("status")=="failure" and r._instances.is_empty() and r.messages.active==0 and r.book.exact.is_empty())
		h.observations.created_complete = true
		return
	if not expire(1,"page1") or not await page("1013",KEY_N): return
	await h.frames(14)
	h.check("later decline",true,r.view(1).is_empty() and r._flags.get("dfu:await-quest-255",false))
	var story: Dictionary = r.view(2)
	var delay: int = story.clocks.invite.due-story.activated
	h.check("assigned invitation",true,delay>=7*86400000 and delay<=14*86400000)
	if h.opening_case=="overdue":
		var start: int = story.clocks.invite.due
		var standing: int = h.core.factions.standing(r.scope,LADY).value
		if not clock._jump(h,start+45*86400000-r.now()): return
		var clocks: Dictionary = r.view(2).clocks
		for row in [["remind",30],["failure",44],["depart",45]]:
			h.check("exact overdue "+row[0],start+row[1]*86400000,clocks.get(row[0],{}).get("due"))
		h.check("suffix waits",standing,h.core.factions.standing(r.scope,LADY).value)
		if not h.result().ok: return
		for i in 3:
			if not await page("1026",KEY_ENTER): return
		await h.frames(24)
		h.check("aged out in order",true,r.latest(Plan.STORY).get("status")=="failure" and r._instances.is_empty() and h.core.items.quest.links.is_empty() and h.core.factions.standing(r.scope,LADY).value==standing-15)
		h.observations.created_complete = true
		return
	if not expire(2,"invite") or not await page("1026",KEY_ENTER): return
	await h.frames(12)
	if not await letter("invitation","1020"): return
	if h.opening_case=="active":
		h.observations.created_complete = await h.write_character()
		return
	var before: int = h.core.factions.standing(r.scope,LADY).value
	for step in [["remind","reminder","1021",30,"invite"],["failure","rebuke","1022",14,"remind"]]:
		var clocks: Dictionary = r.view(2).clocks
		h.check(step[0]+" days",step[3]*86400000,clocks[step[0]].due-clocks[step[4]].due)
		if not expire(2,step[0]) or not await page("1026",KEY_ENTER): return
		await h.frames(12)
		if not await letter(step[1],step[2]): return
	h.check("single penalty",before-15,h.core.factions.standing(r.scope,LADY).value)
	if not expire(2,"depart"): return
	await h.frames(24)
	h.check("failure ended",true,r.latest(Plan.STORY).get("status")=="failure" and r._cleanup.is_empty() and r._instances.is_empty() and h.core.items.quest.links.is_empty())
	h.observations.created_complete = await h.write_character()

var travel := preload("res://tests/fast_travel_cases.gd").new()

func journey(doors,target: String,kind: int) -> bool:
	var w: RefCounted = h.core.world
	var geo: Dictionary = r.sites._inputs().geography(target)
	h.check("destination type",kind,geo.get("type"))
	if not await travel.map._open(doors,KEY_M,"world"): return false
	var menu: Control = h.shell.place_map
	menu.select_place(target,"picker")
	await h.frames(3)
	h.observations.preview = menu.dialog
	h.check("preview alone",true,menu.dialog.get("kind")=="preview" and menu.dialog.token.ok and r.messages.active==0)
	if not h.result().ok: return false
	for key in [KEY_S,KEY_N,KEY_B]: await travel.map.press(doors,key)
	if not await travel.map.await_departure(doors): return false
	for i in 1500:
		if not h.core.travel.active() or h.core.travel.failed(): break
		await h.frames(1)
	h.observations.arrived = [h.core.travel.projection(),w.presence(w._scope),w.spatial._view]
	h.check("physical arrival",target,w.presence(w._scope).town)
	return h.result().ok

func city(doors) -> void:
	if not await journey(doors,travel.map.CITY,0): return
	if not await page("1013") or not await page("1045"): return
	await h.frames(12)
	h.check("independent city",true,r.view(1).locals.arrived and r.view(1).tasks.arrival.run==1)
	var pages := {2:"1015",3:"1020",4:"1025",5:"1030",6:"1031",7:"1035",8:"1040",9:"1041",12:"1047",13:"1048",14:"1050",15:"1055",17:"1057"}
	while r._instances.has(1) and not pages.is_empty():
		var next := 0
		var due := 9223372036854775807
		for n in pages:
			var row: Dictionary = r.view(1).clocks.get("page"+str(n),{})
			if row.get("status")=="running" and row.due<due:
				next = n
				due = row.due
		if next==0:
			h.observations.stuck = r.view(1)
			return
		if not expire(1,"page"+str(next)) or not await page(pages[next],KEY_ENTER if next==17 else KEY_Y): return
		if next==9 and not await page("1042"): return
		if next==15 and not await page("1056"): return
		pages.erase(next)
		await h.frames(12)
	h.check("completion",true,r._flags.get("dfu:await-quest-255",false) and r.view(1).is_empty())
	h.observations.created_complete = true

func meeting(doors) -> void:
	var site: Dictionary = r.view(2).sites.inn
	if not await journey(doors,site.site,2): return
	if not await travel.towns._settle_streets(doors,"destination"): return
	var w: RefCounted = h.core.world
	var job: Dictionary = w.residency._jobs.get(site.site+"/"+site.room[2],{})
	if job.is_empty(): return
	var id: String = site.room[4]+"-record-00416-33"
	h.observations.doors = job.unit.doors.keys()
	h.check("real inn",true,job.unit.doors.has(id))
	if not h.result().ok: return
	var door: Dictionary = job.unit.doors[id].link.exterior
	var target: Vector3 = job.unit.root.global_position+door.position
	var point: Vector3 = target+door.normal*1.7-w.spatial.translation
	# The coordinate helper is local to PH. Use MOVE's supported
	# capsule search on already resident ground in the rebased town.
	var ground: Dictionary = w.residency._window.coverage.at(point+w.spatial.translation)
	if not ground.available: return
	point.y = ground.local_y-w.spatial.translation.y+0.935
	if not h.shell.ground.retry_activity().ok: return
	var hold: int = h.core.gates.acquire("inn-approach",r.scope,["simulation","input"])
	var placed_at: Dictionary = h.shell.placement._arrive({"layout":w._state.layout,"position":[point.x,point.y,point.z],"facing":{"version":1,"yaw":0.0,"pitch":0.0}},false)
	h.core.gates.release(hold,"inn-approach")
	h.observations.placement = placed_at
	h.check("supported approach",true,placed_at.ok)
	if not placed_at.ok: return
	await h.frames(7)
	doors.aim(target)
	await h.frames(6)
	h.check("actual inn door",id,h.core.interactions.target().get("target",{}).get("id",""))
	if not h.result().ok: return
	await travel.map.press(doors,KEY_2)
	if not await travel.towns._trip(doors,travel.map.move,"building",false): return
	await h.frames(8)
	var room: RefCounted = h.core.placed_people.live
	var actor: String = r.view(2).actors.lady
	var people: Array = h.core.quest_members.rows.values().filter(func(row):return row.get("actor")==actor and row.active)
	h.observations.roles = [h.core.quest_members.rows.keys(),r.view(2).fault,r.sites.handle(2,"inn","agent"),r.view(2).needed]
	h.observations.inn = [room.room,room.rule,room.rows.values().map(func(row):return [row.key,row.point,row.actor,row.active]),travel.towns._position(doors)]
	h.check("one appointed Lady",1,people.size())
	if not h.result().ok: return
	var link: Dictionary = w._assembly().building_link(w._ticket,id)
	doors.aim(link.exit.position)
	await h.frames(5)
	if not await travel.towns._trip(doors,travel.map.move,"exterior"): return
	await h.frames(8)
	h.check("no stray body",true,h.core.quest_members.rows.is_empty())
	job = w.residency._jobs[site.site+"/"+site.room[2]]
	doors.aim(job.unit.root.global_position+door.position)
	await h.frames(6)
	if not await travel.towns._trip(doors,travel.map.move,"building",false): return
	await h.frames(8)
	people = h.core.quest_members.rows.values().filter(func(row):return row.get("actor")==actor and row.active)
	h.check("single return",1,people.size())
	if not h.result().ok: return
	var placed := preload("res://tests/placed_cases.gd").new()
	# Start on the same side of the partition as the quest marker.
	# MOVE checks the capsule. Interaction still requires a clear ray.
	var person: Dictionary = people[0]
	h.observations.aims = []
	for offset: Vector3 in [Vector3.ZERO,Vector3.BACK,Vector3.RIGHT,Vector3.FORWARD,Vector3.LEFT]:
		if offset!=Vector3.ZERO and not await doors._approach(false,person.point+offset*1.35+Vector3.UP*0.91): continue
		var hit: Dictionary = await placed._aim(doors,person)
		h.observations.aims.append([person.point,person.body.global_position,travel.towns._position(doors),hit.get("actor","")])
		if hit.get("actor")==actor: break
	var offer := await placed._choose(doors,people[0],KEY_4)
	h.observations.interaction = [offer,h.core.interactions.target()]
	if not await page("1015",KEY_ENTER) or not await page("1016",KEY_ENTER): return
	await h.frames(12)
	h.check("met",true,r._flags.get("dfu:met-lady-brisienna",false) and r.view(2).journal==["1010","1011"] and r.view(2).clocks.remind.status=="stopped")
	if not expire(2,"close"): return
	await h.frames(18)
	h.check("one clean result",true,r.latest(Plan.STORY).get("status")=="success" and r._cleanup.is_empty() and not h.core.placed_people.people.has(actor))
	h.observations.created_complete = true
