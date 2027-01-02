extends RefCounted
const Policy = preload("res://scripts/data/talk_policy.gd")
const Reception = preload("res://scripts/fact/talk_reception.gd")
var use := preload("res://tests/exterior_area_cases.gd").new()

static func vectors(h) -> void:
	var p := Policy.DEFAULTS
	var classic: RefCounted = h.host.controller.providers.classic
	for face in [0,60]:
		var image: Dictionary = classic.talk_portrait(face,true)
		h.check("named face "+str(face),true,image.ok and image.image.get_size()==Vector2i(64,64))
	h.check("face bounds",false,classic.talk_portrait(61,true).ok or classic.talk_portrait(503,false).ok)
	h.check("stock policy","",Policy.validate(p))
	h.check("greetings",[7206,7207,7207,7208,7208,7209],[-1,0,9,10,29,30].map(func(x):return Policy.generic(x,p)))
	for n in [-10,0,5]:
		h.check("faction equality "+str(n),true,Reception.refused(n-1,n) and not Reception.refused(n,n) and not Reception.refused(n+1,n))
	for n in [0,20]:
		h.check("response edges "+str(n),[0,1,1,2],[-1,0,19,20].map(func(x):return Policy.band(x+n,n)))
	h.check("commoner then merchant",true,Policy.knows(15,0,0,p) and not Policy.knows(16,0,0,p) and Policy.knows(17,0,1,p) and not Policy.knows(18,0,1,p))
	h.check("zero retained and different question", [0,5,20,20],[Policy.score(25,2,"polite",0,true,p),Policy.score(25,0,"polite",0,true,p),Policy.score(50,2,"polite",1,true,p),Policy.score(50,2,"blunt",1,true,p)])
	for bad in [{"groups":[0,1,2,3,4]},{"blunt":[1]},{"knowledge":[]},{"regional":"all"},{"bands":[0,0,3]},{"practice":-1},{"topics":{"packs/x#p":{"kind":"organization","label":"x","answer":"x"}}}]:
		h.check("invalid policy "+str(bad.keys()),true,Policy.validate(bad)!="")

func practice(c: RefCounted) -> int:
	return int(c.actors.projection(c.gates.session,c.player_actor).record.progression.practice.etiquette)

func draws(c: RefCounted) -> int:
	return c.randomness.snapshot().sources["npc-dialogue"].logical_count

func _lookup(h) -> void:
	var c: RefCounted = h.core
	var npc: RefCounted = c.civilians
	var talk: RefCounted = c.conversation
	var n: int = npc.actors.size()
	var token: Dictionary = npc.actors.values().back().token
	var rows: Array = talk.topics.values()
	var last: String = rows.back().id
	var samples := []
	for i in 3:
		var t := Time.get_ticks_usec()
		for k in 500: npc.current(token)
		var indexed := Time.get_ticks_usec()-t
		t = Time.get_ticks_usec()
		for k in 500:
			for id in npc.actors:
				if npc.actors[id].token==token: break
		var scan := Time.get_ticks_usec()-t
		t = Time.get_ticks_usec()
		for k in 500: talk.topics.get(last)
		var lookup := Time.get_ticks_usec()-t
		t = Time.get_ticks_usec()
		for k in 500:
			for row in rows:
				if row.id==last: break
		samples.append([indexed,scan,lookup,Time.get_ticks_usec()-t])
	h.observations["lookup_"+str(n)] = [rows.size(),samples]

func _click(h,label: String) -> Dictionary:
	var duration := 0
	var delta := 0
	var art: RefCounted = h.host.controller.providers.creation_art
	var start: Dictionary = art.measurements.duplicate()
	var opened := [0]
	var edge := func(): opened[0] = Time.get_ticks_usec()
	h.shell.windows.changed.connect(edge)
	for down: bool in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = h.host.controller.providers.view_composition.world_center()
		var memory := OS.get_static_memory_usage()
		var t := Time.get_ticks_usec()
		h.host.get_viewport().push_input(event)
		h.shell.deliver_input()
		if opened[0]>=t: h.observations[label+"_to_stack_us"] = opened[0]-t
		duration += Time.get_ticks_usec()-t
		delta += OS.get_static_memory_usage()-memory
		await h.frames(2)
	h.shell.windows.changed.disconnect(edge)
	if is_instance_valid(h.shell.talk_view): h.observations[label+"_cost"] = [h.core.conversation.places.build_us,h.shell.talk_view.art_us]
	h.observations[label+"_dispatch"] = [duration,delta,art.measurements.textures-start.textures,art.measurements.rgba_bytes-start.rgba_bytes]
	return h.core.interactions.last_result.duplicate(true)

func _reach(h,course,terrain,skip := {}) -> String:
	var c: RefCounted = h.core
	var npc: RefCounted = c.civilians
	if c.player_combat.drawn_intent(): c.player_combat.request_ready()
	for id in npc.actors.keys():
		if skip.has(id) or not npc.actors.has(id): continue
		var pose: Dictionary = npc.motion.poses[id]
		for dir: Vector3 in npc.motion.DIRECTIONS:
			var at: Vector3 = npc.motion.support(pose.foot+dir*2.15)
			if not at.is_finite() or not npc.motion.clear_segment(id,pose.foot,at): continue
			if not await terrain._place(h,at.x,at.z,0): return ""
			if not npc.actors.has(id): break
			course._target(h,id)
			await h.frames(4)
			if course._target(h,id).get("actor")==id: return id
			break
	return ""

func street(h,course,loaded: bool) -> void:
	var c: RefCounted = h.core
	var npc: RefCounted = c.civilians
	var talk: RefCounted = c.conversation
	var terrain := preload("res://tests/terrain_play_cases.gd").new()
	if loaded:
		h.check("closed fresh reader",true,not talk.busy() and h.shell.windows.top().is_empty() and draws(c)==0 and practice(c)==h.expected.practice)
		h.check("restored speaker memory",h.expected.talk,talk.memory)
		h.check("no leases",false,npc.actors.values().any(func(r):return r.hold))
		if not h.result().ok: return
		h.observations.placements = []
		if not await course._settle_streets(h,"reader"): return
	else:
		if not await course._fill(h,24): return
	if loaded and FileAccess.file_exists(h.sandbox.path_join("work")):
		if not await _notes(h,true,course): return
		if FileAccess.file_exists(h.sandbox.path_join("work-empty")): return
		if FileAccess.file_exists(h.sandbox.path_join("work-notes")):
			await h._save("outside")
			return
	await sample(h,"closed")
	var id := await _reach(h,course,terrain)
	h.check("reachable pedestrian",true,id!="")
	if not h.result().ok: return
	var token: Dictionary = npc.actors[id].token
	await use._press(h,KEY_3)
	course._target(h,id)
	var info: Dictionary = await use._click_entrance(h)
	h.check("descriptive Info",true,info.ok and not npc.actors[id].hold and info.reason.contains(npc.subject(token).name) and draws(c)==0)
	if not h.result().ok: return
	await use._press(h,KEY_4)
	course._target(h,id)
	h.observations.speaker = npc.subject(token)
	var t := Time.get_ticks_usec()
	var activation: Dictionary = await _click(h,"open")
	h.observations.open_us = Time.get_ticks_usec()-t
	h.observations.activation = [activation,h.shell.windows.top(),talk.speaker]
	h.check("live Talk",true,activation.ok and talk.speaker.get("actor")==id and npc.actors[id].hold and npc.actors.values().filter(func(r):return r.hold).size()==1)
	if not h.result().ok: return
	if FileAccess.file_exists(h.sandbox.path_join("work")):
		if not loaded:
			# Zero-seed street course. Greet four different people before
			# asking the fifth. No rolls, staff or thresholds are injected.
			var seen := {}
			for i in 4:
				seen[talk.speaker.actor] = true
				await use._press(h,KEY_G)
				id = await _reach(h,course,terrain,seen)
				h.check("another pedestrian "+str(i),true,id!="")
				if not h.result().ok: return
				course._target(h,id)
				await _click(h,"work-"+str(i))
				h.check("speaker "+str(i),id,talk.speaker.get("actor"))
				if not h.result().ok: return
		await _work(h,loaded)
		if loaded and h.result().ok:
			if FileAccess.file_exists(h.sandbox.path_join("work-visit")):
				await _work_visit(h,course,terrain)
				return
			var room_case: RefCounted = load("res://tests/placed_cases.gd").new()
			if not await terrain._place(h,62.6,856.625,-90): return
			if not await course._settle_streets(h,"shop"): return
			await use._press(h,KEY_2)
			if not await course._trip(h,use,"building"): return
			await h.frames(8)
			var clerk: Dictionary = c.placed_people.live.rows[room_case.CLERK]
			h.check("first room matches lead",true,clerk.actor==h.expected.lead.actor and c.placed_people.people[clerk.actor].name==h.expected.lead.provider and talk.work.visit==h.expected.work)
			if not h.result().ok: return
			await load("res://tests/quest_play_cases.gd").new().stock_work(h,room_case,clerk)
		return
	_lookup(h)
	await sample(h,"open")
	await exercise(h,"street")
	if not h.result().ok: return
	h.check("no motion recovery",true,h.shell.ground.recovery_kind()=="" and h.observations.diagnostics.is_empty())
	h.check("hold released",true,not npc.actors[id].hold and c.gates.gameplay_input())
	var memory: Dictionary = talk.memory.duplicate(true)
	course._target(h,id)
	t = Time.get_ticks_usec()
	await _click(h,"second")
	h.observations.second_us = Time.get_ticks_usec()-t
	h.check("new conversation",true,talk.speaker.get("actor")==id and talk.count==0 and talk.spent==0 and talk.rolls.is_empty() and talk.memory==memory)
	if not h.result().ok: return
	if not talk.policy.pause:
		var view: Control = h.shell.talk_view
		for k in [KEY_A,KEY_DOWN,KEY_O,KEY_O]: await use._press(h,k)
		var spoken: Dictionary = view.transcript.back().result.answer
		h.observations.spoken = [talk.news,spoken]
		h.check("same spoken rumor across uses",true,spoken==view.transcript[-2].result.answer and talk.spent==2 and not talk.news.is_empty())
	if loaded:
		for key in npc.actors.keys():
			if key!=id: npc._remove(key)
		_lookup(h)
	await use._press(h,KEY_ESCAPE)
	if loaded:
		course._target(h,id)
		await use._click_entrance(h)
		npc._remove(id)
		await h.frames(3)
		h.check("removed speaker closes without transferring hold",true,not npc.current(token) and not talk.memory.has(id) and not talk.busy() and c.gates.gameplay_input())
		return
	await _map(h)
	h.expected.practice = practice(c)
	h.expected.talk = talk.memory.duplicate(true)
	if h.result().ok: await h._save("outside")

func _work_visit(h,course,terrain) -> void:
	var c: RefCounted = h.core
	var talk: RefCounted = c.conversation
	var work: RefCounted = talk.work
	var generation: int = work.generation
	if not await terrain._place(h,48.5,612.0,0): return
	if not await course._settle_streets(h,"boundary"): return
	if not await terrain._walk(h,"walk out",Vector3.FORWARD,6.0,KEY_W,0): return
	h.check("foot releases work and signs",true,c.civilians.town=="" and work.visit.is_empty() and work.roster.is_empty() and talk.places.staff.is_empty() and work.generation>generation)
	if not h.result().ok or not await terrain._walk(h,"walk back",Vector3.BACK,6.0,KEY_S,0): return
	if not await course._fill(h,12): return
	var id := await _reach(h,course,terrain,{})
	if id=="":
		h.check("return pedestrian",true,false)
		return
	course._target(h,id)
	await _click(h,"returned")
	await use._press(h,KEY_J)
	await use._press(h,KEY_O)
	h.check("same identities fresh rolls",true,work.visit.get("town")==h.expected.work.town and work.visit.checks.size()==h.expected.work.checks.size() and work.visit.checks!=h.expected.work.checks and work.visit.checks.has(h.expected.lead.actor))
	if not h.result().ok: return
	await use._press(h,KEY_G)
	generation = work.generation
	var journey := preload("res://tests/fast_travel_cases.gd").new()
	if not await journey.map._open(h,KEY_M,"world"): return
	var menu: Control = h.shell.place_map
	menu.select_place(journey.AWAY,"picker")
	await h.frames(3)
	h.check("Burgley preview retains source",true,menu.dialog.kind=="preview" and work.visit.town==journey.HOME)
	if not h.result().ok: return
	for key in [KEY_S,KEY_N,KEY_B]: await journey.map.press(h,key)
	if not await journey.map.await_departure(h): return
	for i in 540:
		if not c.travel.active() or c.travel.failed(): break
		await h.frames(1)
	h.observations.arrival = [c.civilians.town,c.travel.projection(),work.visit,work.generation]
	h.check("actual trip releases old visit",true,c.civilians.town==journey.AWAY and not c.travel.active() and work.visit.is_empty() and work.generation>generation)

func _work(h,loaded: bool) -> void:
	var c: RefCounted = h.core
	var talk: RefCounted = c.conversation
	var view: Control = h.shell.talk_view
	var work: RefCounted = talk.work
	if loaded: h.check("retained visit",h.expected.work,work.visit)
	var before := draws(c)
	var revision: int = c.world.discovery.revision
	await use._press(h,KEY_J)
	h.check("pure Work preview",true,view.selected=="work" and not view._preview.is_empty() and draws(c)==before and talk.count==0)
	if h.rendered: await h.capture(h.host,"work-preview")
	if not h.result().ok: return
	var costs := []
	var results := []
	for i in 2:
		var at := Time.get_ticks_usec()
		h.key(KEY_O,true)
		h.key(KEY_O,false)
		costs.append(Time.get_ticks_usec()-at)
		await h.frames(4)
		if view.transcript.size()>i: results.append(view.transcript.back().result)
	h.observations.work = {"signs_us":talk.places.build_us,"asks_us":costs,"responses":results,"visit":work.visit,
		"roster":work.roster.values().map(func(v):return [v.actor,v.provider,v.location,v.group,v.room]),"staff":talk.places.staff.size(),"shop":talk.places.staff.filter(func(v):return v.room[4]=="general-store"),"draws":draws(c)-before}
	h.check("stock visit includes both outcomes",true,work.visit.get("checks",{}).values().has("ready") and work.visit.checks.values().has("miss"))
	h.check("no grant or starts",true,revision==c.world.discovery.revision and talk.spent==0 and not c.quests.capture_blocked())
	if not h.result().ok: return
	if loaded: h.check("no reroll",h.expected.work,work.visit)
	h.check("two explicit replies",2,results.size())
	h.check("unvisited shop materialized logically",true,work.roster.values().any(func(v):return v.room[4]=="general-store"))
	if not loaded: h.check("named referral",true,results.any(func(v):return v.answer.kind=="referral" and work.roster[v.answer.actor].provider==v.answer.provider and v.answer.location!=""))
	if h.rendered: await h.capture(h.host,"referral")
	if not loaded: _measure_work(h,work)
	await use._press(h,KEY_G)
	await h.frames(3)
	if not loaded and h.result().ok:
		var shop: Array = results.filter(func(v):return v.answer.kind=="referral" and work.roster[v.answer.actor].room[4]=="general-store")
		h.check("stock lead to occupied door",false,shop.is_empty())
		if not h.result().ok: return
		if not await _notes(h,false): return
		h.expected.lead = shop.front().answer
		h.expected.work = work.visit.duplicate(true)
		h.expected.talk = talk.memory.duplicate(true)
		h.expected.practice = practice(c)
		await h._save("outside")

func _book_click(h, v: Control, at: Vector2, button := MOUSE_BUTTON_LEFT, release := Vector2.INF) -> void:
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.pressed = down
		event.position = v._canvas.get_global_transform_with_canvas()*(at if down or release==Vector2.INF else release)
		h.host.get_viewport().push_input(event,true)
		await h.frames(2)

func _messages(h, scope: String, loaded: bool) -> void:
	var hud: Control = h.shell.gameplay_hud
	var owner: RefCounted = hud.notices
	var ids: Array = owner.message_ids(scope)
	if loaded:
		h.check("new load only",["Game loaded."],ids.map(func(id):return owner.message(scope,id)))
		if not h.result().ok: return
		await use._press(h,KEY_K)
		var v: Control = h.core.quests.journal.view
		for expected in ["history","notebook","messages","active"]:
			await _book_click(h,v,Vector2(62,191))
			h.check("category "+expected,expected,v.tab)
			if expected=="messages":
				h.check("load appears once",true,v.visible_text.strip_edges()=="Game loaded." and not v.buttons.map.visible and not v.buttons.edit.visible)
				if h.rendered: await h.capture(h.host,"journal-messages")
		await use._press(h,KEY_ESCAPE)
	var n: int = owner.sequence
	h.check("ignored notices",["filtered","invalid","stale",n],[hud.notify(scope,{"key":"combat.ready"}),hud.notify(scope,{"key":"combat.hand"}),hud.notify("stale",{}),owner.sequence])
	await use._press(h,KEY_Z)
	await use._press(h,KEY_Z)
	h.check("two hand publications",true,owner.sequence==n+2 and owner.message(scope,n+1).begins_with("Using weapon in ") and owner.message(scope,n+2)!=owner.message(scope,n+1))
	hud.bind(scope)
	owner.bind(scope,hud.profile.notices)
	hud.queue_redraw()
	await h.frames(3)
	h.check("same session redraw and rebind",n+2,owner.sequence)
	if not loaded: return
	# Bounded delivery control, journal closed. No frame-clock timing claims.
	var descriptor := {"key":"combat.hand","context":"test","text":"Repeated"}
	var start := Time.get_ticks_usec()
	for i in 51:
		if i>1: descriptor.text = "Message "+str(i)
		hud.notify(scope,descriptor)
	h.observations.hud_51_us = Time.get_ticks_usec()-start
	ids = owner.message_ids(scope)
	h.check("50 live messages after rollover",true,ids.size()==50 and owner.message(scope,ids.front()-1)=="" and owner.message(scope,ids.front())=="Repeated" and owner.message(scope,ids.back())=="Message 50")
	await use._press(h,KEY_J)
	await use._press(h,KEY_N)
	var messages: Control = h.core.quests.journal.view
	h.check("message page",true,messages.tab=="messages" and messages.keys.size()==50 and messages.visible_text.contains("Message 2") and not messages.visible_text.contains("Message 50"))
	var old: Array = messages.anchor()
	hud.notify(scope,{"key":"interaction.mechanism.protected","context":"boundary","text":"Guarded"})
	await h.frames(2)
	h.check("eviction drops stale selection",true,old!=messages.anchor() and not messages.keys.has(old) and messages.keys.size()==50 and owner.message(scope,owner.sequence)=="Guarded")
	await use._press(h,KEY_DOWN)
	h.check("page and read only",true,messages.selected==1 and not messages._can_add() and not messages.buttons.delete.visible)
	await use._press(h,KEY_ESCAPE)

func _note_damage(h, book: RefCounted, sample: Dictionary) -> void:
	h.check("damage control",true,book.save_validate(sample).ok)
	var future := sample.duplicate(true)
	future.notes[0].created = h.core.calendar.query().timestamp+1
	h.check("future timestamp refused",false,book.save_validate_links({book.RECORD:future,"base/character":{"player":h.core.player_actor},"base/time":{"timestamp":h.core.calendar.query().timestamp}}).ok)
	for patch in [{"id":0},{"text":"x\ny"},{"created":-1},{"created":"now"},{"place":false},{"place":"bad\nname"},{"place":" "},{"extra":1}]:
		var damaged := sample.duplicate(true)
		damaged.notes[0].merge(patch,true)
		h.check("refuse row "+str(patch),false,book.save_validate(damaged).ok)
	var duplicate := sample.duplicate(true)
	duplicate.notes.append(duplicate.notes[0].duplicate())
	duplicate.order.append(duplicate.order[0])
	h.check("refuse duplicate",false,book.save_validate(duplicate).ok)
	for damage in [{"revision":-1},{"last":9223372036854775807},{"schema":"other"},{"order":[]},{"order":[0]}]:
		h.check("invalid notebook "+str(damage),false,book.save_validate(sample.merged(damage,true)).ok)

func _notes(h, loaded: bool, course = null) -> bool:
	var c: RefCounted = h.core
	var book: RefCounted = c.notebook
	var owner: RefCounted = c.quests.journal
	var sample_text := "Éloi [b] {player} .*?"
	var empty := FileAccess.file_exists(h.sandbox.path_join("work-empty"))
	var memory: Dictionary = c.conversation.memory.duplicate(true)
	var scope: String = c.gates.session
	var character: String = c.saves.current_character()
	var prior: Dictionary = book.snapshot(character,c.player_actor)
	h.check("restore closes notebook and conversation",true,not is_instance_valid(owner.view) and not c.conversation.busy() and h.shell.windows.top().is_empty())
	h.check("branch cursor",2 if loaded else 0,prior.last)
	h.check("closed notes",0 if empty or not loaded else 1,prior.notes.size())
	if not h.result().ok: return false
	if not empty: await _messages(h,scope,loaded)
	if not h.result().ok: return false
	await use._press(h,KEY_K)
	h.check("empty character K",true,is_instance_valid(owner.view) and owner.view.tab=="active" and owner.view.keys.is_empty() and owner.view.query=="" and not c.gates.simulation())
	if not h.result().ok: return false
	if h.rendered: await h.capture(h.host,"journal-empty")
	await use._press(h,KEY_ESCAPE)
	await use._press(h,KEY_J)
	var v: Control = owner.view
	h.check("notebook ready",true,is_instance_valid(v) and v.current() and v.tab=="notebook" and v.buttons.body.has_focus())
	if not h.result().ok: return false
	await use._press(h,KEY_F)
	await use._press(h,KEY_SLASH)
	h.check("stock omits controls",true,not v.buttons.has("add") and not v.buttons.has("search") and not v.buttons.has("open") and not v.buttons.has("clear") and v._edit.is_empty() and owner.keys("other").is_empty())
	if not h.result().ok: return false
	if empty:
		if h.rendered: await h.capture(h.host,"journal-notebook-empty")
		h.check("last deletion persists",true,v.keys.is_empty() and prior.revision==5)
		h.observations.note_growth = []
		var before: int = v._audio
		for count in [0,1,16,64]:
			while book.ids(scope,character).size()<count:
				v._begin("add")
				v._field.text = ("The long road north" if h.rendered else sample_text)+" "+str(book.revision)
				v._finish(true,v._edit)
				if not v._edit.is_empty():
					h.check("growth edit refused",true,false)
					return false
			await h.frames(2)
			var begin := Time.get_ticks_usec()
			var data: Dictionary = book.snapshot(character,c.player_actor)
			var capture := Time.get_ticks_usec()-begin
			begin = Time.get_ticks_usec()
			v._refresh()
			var layout := Time.get_ticks_usec()-begin
			var size := var_to_bytes([v.keys,v.visible_text]).size()
			h.check("visible page "+str(count),true,v.keys.size()==count and v.lines.size()<=28 and book.save_validate(data).ok)
			var layouts: int = v.layouts
			await h.frames(3)
			h.check("idle layout "+str(count),layouts,v.layouts)
			h.observations.note_growth.append([count,capture,layout,null,var_to_bytes(data).size(),size])
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_WHEEL_DOWN
		event.pressed = true
		h.host.get_viewport().push_input(event)
		event.pressed = false
		h.host.get_viewport().push_input(event)
		await h.frames(2)
		h.check("silent wheel",true,v.selected==1 and (not is_instance_valid(h.shell.local_audio) or v._audio==before+64))
		await use._press(h,KEY_UP)
		h.check("key turns once",true,v.selected==0 and (not is_instance_valid(h.shell.local_audio) or v._audio==before+65))
		if h.rendered: await h.capture(h.host,"journal-full")
		var input: RefCounted = h.shell.action_input
		var prior_pad: int = input.selected_controller
		input._connected[88] = true
		input.selected_controller = 88
		await preload("res://tests/map_cases.gd").new()._pad(h,JOY_BUTTON_Y)
		input._connected.erase(88)
		input.selected_controller = prior_pad
		h.check("pad opens add",true,v._edit.get("action")=="add")
		if not h.result().ok: return false
		await use._press(h,KEY_ESCAPE)
		await _book_click(h,v,Vector2(140,26))
		h.check("full heading editor",true,is_instance_valid(v._field))
		if not h.result().ok: return false
		v._field.text = "W".repeat(70)
		await use._press(h,KEY_ENTER)
		var first: int = book.snapshot(character,c.player_actor).last
		h.check("heading inserts at current top",true,v.anchor()[1]==first and v.lines[1].index==v.lines[2].index)
		var gap: int = v.lines.filter(func(line):return line.index==1).front().y-2
		await _book_click(h,v,Vector2(50,38+gap))
		h.check("blank between notes",true,is_instance_valid(v._field))
		if not h.result().ok: return false
		v._field.text = "Inserted"
		await use._press(h,KEY_ENTER)
		h.check("gap order",true,book.ids(scope,character).slice(0,3)==[first,first+1,3])
		await _book_click(h,v,Vector2(50,39+v.lines[2].y))
		h.check("wrapped hit",true,v._edit.get("id")==first and v._edit.action=="move" and v._cancel.has_focus())
		if not h.result().ok: return false
		if h.rendered: await h.capture(h.host,"journal-move")
		await use._press(h,KEY_LEFT)
		await use._press(h,KEY_ENTER)
		var dest: int = v.lines.filter(func(line):return line.index==2).front().y
		await _book_click(h,v,Vector2(50,39+dest))
		h.check("move before destination",true,book.ids(scope,character).slice(0,3)==[first+1,first,3] and book.save_validate(book.snapshot(character,c.player_actor)).ok)
		var old: WeakRef = weakref(v)
		await use._press(h,KEY_E)
		await h.frames(4)
		h.check("released projection",true,old.get_ref()==null and owner.view==null)
		_notebook_archive(h,book,prior)
		if not h.result().ok: return false
		var terrain := preload("res://tests/terrain_play_cases.gd").new()
		var facts: Dictionary = book.entry(scope,character,first+1)
		if not await terrain._place(h,48.5,612.0,0): return false
		if not await course._settle_streets(h,"boundary"): return false
		if not await terrain._walk(h,"leave town with notebook",Vector3.FORWARD,6.0,KEY_W,0): return false
		await use._press(h,KEY_J)
		v = owner.view
		var place: String = c.status_info.public_place(scope,"en")
		h.check("new place and time",true,place!="" and place!=facts.place and c.calendar.query().timestamp>facts.created)
		h.check("moved order and original place",true,v.anchor()==["notebook",first+1,"note"] and v._record.header.contains(facts.place) and book.entry(scope,character,first+1)==facts)
		await use._press(h,KEY_A)
		v._field.text = "Outside town"
		await use._press(h,KEY_ENTER)
		h.check("public region on new note",true,v._record.header.contains(place) and book.entry(scope,character,first+2).place==place)
		await use._press(h,KEY_ESCAPE)
		return h.result().ok
	var now: int = c.calendar.query().timestamp
	var snapshot: Dictionary = c.randomness.snapshot()
	if not loaded:
		for i in 2:
			if i==0: await _book_click(h,v,Vector2(65,65))
			else: await use._press(h,KEY_A)
			h.check("safe editor "+str(i),true,is_instance_valid(v._field) and v._field.has_focus())
			if not h.result().ok: return false
			v._field.text = "x".repeat(71)
			await use._press(h,KEY_ENTER)
			h.check("overlong retained",true,v._field.text.length()==71 and v._error.text!="" and book.revision==i)
			v._field.text = sample_text
			await use._press(h,KEY_ENTER)
			h.check("distinct note "+str(i),true,book.revision==i+1 and v.anchor()[1]==i+1)
			if not h.result().ok: return false
		await use._press(h,KEY_ENTER)
		v._field.text = "cancel"
		await use._press(h,KEY_ESCAPE)
		h.check("cancelled edit",sample_text,book.read(scope,character,2))
		await use._press(h,KEY_DELETE)
		var stale: Dictionary = v._edit.duplicate(true)
		h.check("stale session refused",false,book.change(v,stale.merged({"session":"retired"},true),"").ok)
		h.check("wrong revision refused",false,book.change(v,stale.merged({"revision":-1},true),"").ok)
		h.check("safe No",true,v._cancel.has_focus())
		await use._press(h,KEY_ENTER)
		await use._press(h,KEY_DELETE)
		h.check("old confirmation refused",false,book.change(v,stale,"").ok)
		await use._press(h,KEY_LEFT)
		await use._press(h,KEY_ENTER)
		h.expected.note = book.entry(scope,character,1)
		h.expected.header = v._record.header
		h.check("captured once",true,h.expected.note.created==now and h.expected.note.place!="" and h.expected.header.contains(h.expected.note.place))
		h.check("delete second only",true,book.revision==3 and book.ids(scope,character)==[1])
	else:
		h.check("restored literal note",true,v._record.text==sample_text and book.ids(scope,character)==[1] and book.ids(scope,"alien").is_empty())
		if h.rendered: await h.capture(h.host,"journal-notebook")
		h.check("original facts after reload",true,book.entry(scope,character,1)==h.expected.note and v._record.header==h.expected.header)
		_note_damage(h,book,prior)
		await _book_click(h,v,Vector2(52,40),MOUSE_BUTTON_LEFT,Vector2(52,90))
		h.check("mismatched release",true,v._edit.is_empty())
		await _book_click(h,v,Vector2(52,40))
		h.check("move defaults to No",true,v._edit.get("action")=="move" and v._cancel.has_focus())
		if not h.result().ok: return false
		if h.rendered: await h.capture(h.host,"journal-move")
		await use._press(h,KEY_ENTER)
		await _book_click(h,v,Vector2(52,90))
		h.check("populated blank opens editor",true,is_instance_valid(v._field))
		if not h.result().ok: return false
		v._field.text = "Leave a light here"
		await h.frames(3)
		if h.rendered: await h.capture(h.host,"journal-add")
		await use._press(h,KEY_ESCAPE)
		await use._press(h,KEY_ENTER)
		var typed := InputEventKey.new()
		typed.keycode = KEY_K
		typed.physical_keycode = KEY_K
		typed.unicode = "k".unicode_at(0)
		for pressed in [true,false]:
			typed.pressed = pressed
			h.host.get_viewport().push_input(typed,true)
		await h.frames(2)
		h.check("typing Journal key stays literal",true,v._field.text=="k" and book.read(scope,character,1)==sample_text)
		v._field.text = "Changed"
		if h.rendered: await h.capture(h.host,"journal-edit")
		await use._press(h,KEY_ENTER)
		h.check("edit once","Changed",book.read(scope,character,1))
		h.check("immutable header after edit",true,v._record.header==h.expected.header and book.entry(scope,character,1)==h.expected.note.merged({"text":"Changed"},true))
		await _book_click(h,v,Vector2(50,45),MOUSE_BUTTON_RIGHT)
		h.check("right button delete",true,v._edit.get("action")=="delete" and v._cancel.has_focus())
		if h.rendered: await h.capture(h.host,"journal-delete")
		await use._press(h,KEY_LEFT)
		await use._press(h,KEY_ENTER)
		h.check("explicit delete",true,book.revision==5 and book.ids(scope,character).is_empty())
	h.check("observations inert",true,now==c.calendar.query().timestamp and memory==c.conversation.memory and snapshot==c.randomness.snapshot())
	await use._press(h,KEY_ESCAPE)
	h.check("closed",true,not is_instance_valid(owner.view) and c.gates.gameplay_input())
	var payload: Dictionary = book.snapshot(character,c.player_actor)
	var other := payload.duplicate(true)
	other.actor = "someone-else"
	var fake := {"base/item":{},"base/character":{},"base/movement":{},"base/world":{},"base/rules":{},book.RECORD:payload}
	h.check("foreign character refused",true,c.provider.save_completion_validate({"payloads":fake,"selection":{"reference":{"identity":{"character":"foreign"}}}}).reason.contains("Notebook"))
	h.check("foreign actor refused",false,book.save_validate_links({book.RECORD:other,"base/character":{"player":c.player_actor}}).ok)
	h.check("required on capture",true,c.provider.save_capture_profile(scope)[book.RECORD].required and not c.provider.save_restore_profile({})[book.RECORD].required)
	return h.result().ok

# The normal Load above has already validated all participants. Isolate
# notebook transport damage on in-memory copies of that same generation.
func _notebook_archive(h, book: RefCounted, expected: Dictionary) -> void:
	const Bundle = preload("res://scripts/save/generation_bundle.gd")
	var root: String = h.sandbox.path_join("user/saves")
	var catalog: Dictionary = Bundle.Plain.new().decode(FileAccess.get_file_as_bytes(root.path_join("catalog.json"))).value
	var identity: Dictionary = h.expected.outside.identity
	var slot: Dictionary = catalog.slots[identity.character+"/"+identity.slot]
	var bytes := FileAccess.get_file_as_bytes(root.path_join(slot.file))
	var entries: Dictionary = Bundle.Zip.decode(bytes).entries
	var manifest: Dictionary = Bundle.Plain.new().decode(entries["manifest.json"]).value
	var contracts := {}
	for id in manifest.records:
		contracts[id] = {"schema":manifest.records[id].schema,"validate":func(_row): return {"ok":true}}
	contracts[book.RECORD] = {"schema":book.VERSION,"required":false,"validate":book.save_validate}
	var codec := Bundle.new()
	var original := codec.decode(bytes,contracts,manifest.compatibility,identity)
	h.check("required valid empty payload",true,original.ok and manifest.records[book.RECORD].required and original.payloads[book.RECORD]==expected)
	if not h.result().ok: return
	var path: String = manifest.records[book.RECORD].path
	var old := manifest.duplicate(true)
	old.records[book.RECORD].schema = "personal-notes-v1"
	var old_entries := entries.duplicate()
	old_entries["manifest.json"] = Bundle.json_bytes(old)
	h.check("v1 fails explicitly","unsupported_participant_version",codec.decode(Bundle.Zip.encode(old_entries).bytes,contracts,manifest.compatibility,identity).kind)
	entries[path] = "{}".to_utf8_buffer()
	h.check("damaged notebook","corrupt_required",codec.decode(Bundle.Zip.encode(entries).bytes,contracts,manifest.compatibility,identity).kind)
	entries.erase(path)
	h.check("declared notebook missing","missing_required",codec.decode(Bundle.Zip.encode(entries).bytes,contracts,manifest.compatibility,identity).kind)
	manifest.records.erase(book.RECORD)
	entries["manifest.json"] = Bundle.json_bytes(manifest)
	var legacy := codec.decode(Bundle.Zip.encode(entries).bytes,contracts,manifest.compatibility,identity)
	h.check("no legacy declaration",true,legacy.ok and not legacy.payloads.has(book.RECORD))

func _measure_work(h,work: RefCounted) -> void:
	var owner: RefCounted = h.core.quests.social
	var before: Dictionary = h.core.randomness.snapshot()
	var ids: Array = work.roster.keys()
	var lead: Dictionary = work.roster[h.shell.talk_view.transcript.back().result.answer.actor]
	var samples := []
	for volume in [1,ids.size()]:
		var cache := {}
		var match_count := 0
		var memory := OS.get_static_memory_usage()
		var at := Time.get_ticks_usec()
		for i in volume:
			var id: String = ids[i]
			if work.available(h.core,id) and owner.eligible(work.roster[id],work.visit.checks.get(id),cache): match_count += 1
		samples.append(["roster",volume,Time.get_ticks_usec()-at,OS.get_static_memory_usage()-memory,match_count])
	var base := {}
	owner._pool(lead,base)
	var group: String = owner.Rules.GROUPS[lead.group]
	for volume in [1,128]:
		var cache := {}
		var entries := []
		for i in volume: entries.append(base[group][0].merged({"entry":"item"+str(i)},true))
		cache[group] = entries
		var memory := OS.get_static_memory_usage()
		var at := Time.get_ticks_usec()
		var result: Dictionary = owner._pool(lead,cache)
		samples.append(["entries",volume,Time.get_ticks_usec()-at,OS.get_static_memory_usage()-memory,result.size()])
		h.check("all qualifying sources "+str(volume),true,result.size()==1 and result.values()[0].sources.size()==volume)
	h.observations.work_growth = samples
	h.check("selection inspection is inert",true,before==h.core.randomness.snapshot() and owner.offers.is_empty())

func directions(h,view: Control) -> void:
	var c: RefCounted = h.core
	var talk: RefCounted = c.conversation
	var discovery: RefCounted = c.world.discovery
	var revision: int = discovery.revision
	var marked := []
	for i in mini(22,view.ids.size()-2):
		await use._press(h,KEY_DOWN)
		h.check("hover is inert "+str(i),revision,discovery.revision)
		await use._press(h,KEY_O)
		var a: Dictionary = view.transcript.back().result.answer
		if a.kind!="marked": continue
		marked = talk.topics[view.selected].key
		h.observations.marked = marked
		var after: int = discovery.revision
		var n := draws(c)
		await use._press(h,KEY_O)
		h.check("exact mark once",true,after==revision+1 and discovery.revision==after and draws(c)==n)
		break
	h.check("outdoor hint on real sign",false,marked.is_empty())
	if not h.result().ok: return
	for i in view.ids.find(view.selected): await use._press(h,KEY_UP)
	var t := Time.get_ticks_usec()
	await use._press(h,KEY_O)
	h.observations.bank_us = Time.get_ticks_usec()-t
	var bank: Dictionary = view.transcript.back().result.answer
	h.observations.bank = [view.selected,bank]
	var source: Dictionary = c.actors.definitions.point_query("layout.inputs",{"op":"regional-banks","region":talk.speaker.region})
	h.observations.banks = source if not source.ok else [source.records.size(),source.records.slice(0,2)]
	h.check("regional service settlement only",true,bank.get("kind")=="regional" and bank.size()==3 and not bank.name.is_empty() and discovery.revision==revision+1)
	if h.rendered: await h.capture(h.host,"local-directions")

func _map(h) -> void:
	var maps := preload("res://tests/map_cases.gd").new()
	if not await maps._open(h,KEY_V,"talk"): return
	var marks: Array = h.shell.place_map.model.marks
	h.observations.marks = marks
	h.check("visible on local map",true,marks.any(func(m):return m.building==h.observations.marked and m.name!=""))
	if h.rendered: await h.capture(h.host,"talk-mark")
	await maps._close(h,KEY_V)

func sample(h,label: String) -> void:
	var t := Time.get_ticks_usec()
	var memory := OS.get_static_memory_usage()
	var c: RefCounted = h.core
	var n := draws(c)
	var ticket: int = c.conversation.revision
	var art: Dictionary = h.host.controller.providers.creation_art.measurements.duplicate()
	await h.frames(12)
	h.observations[label] = [Time.get_ticks_usec()-t,OS.get_static_memory_usage()-memory,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),c.conversation.places.builds]
	h.check(label+" idle",true,draws(c)==n and c.conversation.revision==ticket and art==h.host.controller.providers.creation_art.measurements)

func _merchant(h,course,row: Dictionary) -> bool:
	var offer: Dictionary = await course._choose(h,row,KEY_4)
	var talk: RefCounted = h.core.conversation
	h.check("mixed provider "+row.actor,true,offer.get("route")=="service" and offer.actor==row.actor and talk.menu==offer)
	if not h.result().ok: return false
	if h.rendered and not h.observations.has("merchant"):
		h.observations.merchant = offer
		await h.capture(h.host,"merchant")
	await use._press(h,KEY_T)
	await h.frames(3)
	h.observations.last_menu = [talk.speaker,talk.menu,h.shell.windows.top()]
	h.check("resolved original provider",row.actor,talk.speaker.get("actor",talk.menu.get("actor","")))
	return h.result().ok

func shop(h,course,loaded: bool) -> void:
	var c: RefCounted = h.core
	var npc: RefCounted = c.placed_people
	var talk: RefCounted = c.conversation
	var clerk: Dictionary = npc.live.rows[course.CLERK]
	var twin: Dictionary = npc.live.rows[course.EXTRA_PERSON]
	var f := preload("res://tests/quest_fact_cases.gd").new()
	f.c = c
	f.f = c.factions
	f.scope = c.gates.session
	var actor: String = clerk.actor
	var r := Reception.resolve(f.f,f.scope,clerk.affiliation)
	h.observations.opening = r
	h.check("applicable reception",true,r.get("faction",false) and r.target==f.ISSUER and r.organization!=r.target)
	if not h.result().ok: return
	if loaded:
		h.check("fresh closed refusal",true,draws(c)==0 and not talk.busy() and talk.memory==h.expected.talk and practice(c)==h.expected.practice)
		if not h.result().ok: return
		var expiry: int = talk.memory[actor].refusal.until
		if not await _merchant(h,course,clerk): return
		h.check("short repeat after reload",true,talk.window=="" and draws(c)==0 and expiry==talk.memory[actor].refusal.until)
		if h.rendered: await h.capture(h.host,"short-refusal")
		await use._press(h,KEY_ENTER)
		if not h.result().ok: return
		if not course._advance(h,expiry-talk.now(),"expiry"): return
		h.check("expired at equality",true,talk.now()==expiry and not talk.memory[actor].has("refusal"))
		f.write(f.ISSUER,50)
		if not await _merchant(h,course,clerk): return
		h.check("new after expiry",true,talk.window!="" and draws(c)==1 and talk.count==0)
		if not h.result().ok: return
		await exercise(h,"restored")
		return
	await course._choose(h,clerk,KEY_4)
	var prior_draws := draws(c)
	npc.changed(clerk)
	await use._press(h,KEY_T)
	h.check("stale menu cannot open Talk",true,not talk.busy() and c.gates.gameplay_input() and draws(c)==prior_draws)
	if not h.result().ok: return
	f.write(f.ISSUER,50)
	f.write(f.OTHER,50)
	if not await _merchant(h,course,clerk): return
	var old: Dictionary = talk.request("here","normal")
	await exercise(h,"clerk")
	if not h.result().ok: return
	var first: Dictionary = talk.memory[actor].duplicate(true)
	if not await _merchant(h,course,twin): return
	h.check("lookalike separate",true,talk.speaker.get("actor")==twin.actor and talk.speaker.reaction.target==f.OTHER and not talk.submit(old).ok)
	if not h.result().ok: return
	await exercise(h,"assistant")
	if not h.result().ok: return
	var sibling: Dictionary = talk.memory[twin.actor].duplicate(true)
	if not await _merchant(h,course,clerk): return
	h.check("A B A fresh",true,talk.count==0 and talk.spent==0 and talk.rolls.is_empty() and talk.memory[actor]==first and not talk.submit(old).ok)
	await use._press(h,KEY_ESCAPE)
	h.check("back one menu",true,talk.window=="" and talk.menu.get("actor")==actor and talk.prompt!="")
	await use._press(h,KEY_ESCAPE)
	if not h.result().ok: return
	var boundary: int = -20-r.social-r.biography-r.live
	f.write(f.ISSUER,boundary-1)
	var n := draws(c)
	if not await _merchant(h,course,clerk): return
	h.check("below hard",true,draws(c)==n and talk.window=="" and not talk.memory[actor].has("refusal"))
	await use._press(h,KEY_ENTER)
	f.write(f.ISSUER,boundary)
	for i in 2:
		if not await _merchant(h,course,clerk): return
		h.check("at hard, faction check",true,draws(c)==n+1 and talk.window=="" and talk.memory[actor].has("refusal"))
		if not h.result().ok: return
		var stamp: Dictionary = talk.memory[actor].refusal.duplicate(true)
		if h.rendered and i==0: await h.capture(h.host,"faction-refusal")
		await use._press(h,KEY_ENTER)
		f.write(f.OTHER,i)
		if not await _merchant(h,course,clerk): return
		h.check("unrelated change no reroll",true,draws(c)==n+1 and talk.window=="" and talk.memory[actor].refusal==stamp and talk.memory[twin.actor]==sibling)
		await use._press(h,KEY_ENTER)
		if i==0:
			f.write(f.ISSUER,boundary+1)
			h.check("relevant change clears",false,talk.memory[actor].has("refusal"))
			n = draws(c)
	h.expected.practice = practice(c)
	h.expected.talk = talk.memory.duplicate(true)

func exercise(h,label: String) -> void:
	var c: RefCounted = h.core
	var talk: RefCounted = c.conversation
	var view: Control = h.shell.talk_view
	h.check("window "+label,true,is_instance_valid(view) and view.layer==talk.window and c.gates.simulation()!=talk.policy.pause)
	if not h.result().ok: return
	h.check("capture waits","conversation",c.saves.capture(c.saves.save_request({})).get("blocker"))
	if talk.speaker.name=="Éloi": h.check("extended speaker name",true,view._face(talk.speaker.name).has_char(201))
	h.check("art and actual named signs",true,view.art.size()==5 and view.portrait!=null and talk.places.signs.size()>1)
	h.observations[label+"_facts"] = [view.art.keys(),talk.places.signs.keys(),talk.speaker,talk.greeting,talk.topics.keys()]
	if not h.result().ok: return
	if h.rendered: await h.capture(h.host,label+"-greeting")
	var before := draws(c)
	var start := practice(c)
	if label=="street":
		var handler: RefCounted = h.shell.action_input
		var prior_controller: int = handler.selected_controller
		handler._connected[77] = true
		handler.selected_controller = 77
		var pad := InputEventJoypadButton.new()
		pad.device = 77
		pad.button_index = JOY_BUTTON_DPAD_DOWN
		pad.pressed = true
		h.host.get_viewport().push_input(pad)
		await h.frames(2)
		pad.pressed = false
		h.host.get_viewport().push_input(pad)
		handler._connected.erase(77)
		handler.selected_controller = prior_controller
		h.check("controller focus inert",true,view.selected=="bank" and h.shell.windows.top().focus=="bank" and draws(c)==before and talk.count==0)
	for code in [KEY_A,KEY_DOWN,KEY_DOWN,KEY_F1]: await use._press(h,code)
	var prior: Dictionary = talk.request(view.selected,view.tone)
	var t := Time.get_ticks_usec()
	view.refresh()
	h.observations[label+"_refresh"] = Time.get_ticks_usec()-t
	h.check("selection inert",true,view.selected=="here" and view.tone=="polite" and before==draws(c) and start==practice(c) and talk.count==0)
	if not h.result().ok: return
	if h.rendered: await h.capture(h.host,label+"-selected")
	await use._press(h,KEY_O)
	h.observations[label+"_answer"] = view.transcript.duplicate(true)
	h.check("where am I",true,talk.count==1 and view.transcript.back().result.answer.kind=="here" and talk.spent==0 and draws(c)==before+1)
	if not h.result().ok: return
	h.check("no duplicate",false,talk.submit(prior).ok)
	await use._press(h,KEY_ENTER)
	h.check("practice each, one skill check",true,practice(c)==start+int(talk.policy.practice)*(1+int(talk.policy.cadence==1)) and draws(c)==before+1 and c.actors._talk_pending.is_empty())
	if not h.result().ok: return
	if h.rendered: await h.capture(h.host,label+"-answer")
	for key in [KEY_L,KEY_DOWN,KEY_DOWN,KEY_F2]: await use._press(h,key)
	var preview := " ".join(view._preview)
	h.check("question names intended place",true,preview.contains(view.labels[view.selected]))
	if h.rendered: await h.capture(h.host,label+"-question")
	await use._press(h,KEY_O)
	if h.rendered: await h.capture(h.host,label+"-transcript")
	h.observations[label+"_local"] = view.transcript.back()
	h.check("real directions",true,view.selected.begins_with("building/") and talk.count==3 and talk.spent==0)
	if not h.result().ok: return
	before = draws(c)
	await use._press(h,KEY_O)
	h.check("stable knowledge and hints",true,before==draws(c) and view.transcript.back().result==view.transcript[-2].result)
	if label=="street" and not h.expected.has("talk"): await directions(h,view)
	if not talk.speaker.mobile:
		await use._press(h,KEY_A)
		await use._press(h,KEY_L)
		var inside: String = "building/"+JSON.stringify(talk.speaker.building)
		var i: int = view.ids.find(inside)
		h.check("current room in public list",true,i>=0)
		if not h.result().ok: return
		for step in i+1: await use._press(h,KEY_DOWN)
		await use._press(h,KEY_O)
		h.check("already here",true,view.transcript.back().result.answer.kind=="inside" and talk.spent==0)
	var lost: Dictionary = talk.request("here","polite")
	var reply: Dictionary = talk.submit(lost)
	var after := [talk.count,draws(c),practice(c),talk.spent,c.world.discovery.revision]
	h.check("lost response retry",true,reply.ok and talk.submit(lost)==reply and not talk.submit(prior).ok and after==[talk.count,draws(c),practice(c),talk.spent,c.world.discovery.revision] and talk.acknowledge(lost) and not talk.submit(lost).ok and talk._delivery.is_empty())
	if label=="street":
		var streetwise: int = c.actors.projection(c.gates.session,c.player_actor).record.progression.practice.streetwise
		var at := draws(c)
		for button in [KEY_A,KEY_DOWN,KEY_DOWN,KEY_F3,KEY_O,KEY_O]: await use._press(h,button)
		h.check("blunt practice on both, one roll",true,talk.rolls.has("blunt") and draws(c)==at+1 and c.actors.projection(c.gates.session,c.player_actor).record.progression.practice.streetwise==streetwise+2*talk.policy.practice)
	if FileAccess.file_exists(h.sandbox.path_join("talk-mod")) and h.result().ok: await load("res://tests/talk_mod_cases.gd").exercise(h,view)
	h.observations[label+"_memory"] = talk.memory.duplicate(true)
	var cost := Time.get_ticks_usec()
	var mem := OS.get_static_memory_usage()
	view.refresh()
	h.observations[label+"_history_cost"] = [view.transcript.size(),Time.get_ticks_usec()-cost,OS.get_static_memory_usage()-mem]
	var presenter: RefCounted = h.host.controller.providers.presentation
	var bindings: int = presenter._views.size()
	var closed: WeakRef = weakref(view)
	await use._press(h,KEY_G)
	h.observations[label+"_close_memory"] = OS.get_static_memory_usage()-mem
	h.check("display released",true,presenter._views.size()<bindings and closed.get_ref()==null and talk.templates.is_empty() and talk._delivery.is_empty())
	h.check("goodbye returns to play",[false,true,{}],[talk.busy(),c.gates.gameplay_input(),h.shell.windows.top()])

func politics(h,course,notice: Dictionary,modded: bool) -> void:
	var c: RefCounted = h.core
	var talk: RefCounted = c.conversation
	var clerk: Dictionary = c.placed_people.live.rows[course.CLERK]
	var attempts := []
	h.observations.interviews = attempts
	for i in 10:
		if i==1: clerk = c.placed_people.live.rows[course.EXTRA_PERSON]
		if not await _merchant(h,course,clerk): return
		if talk.window=="":
			attempts.append(talk.memory.duplicate(true))
			await use._press(h,KEY_ENTER)
			break
		var view: Control = h.shell.talk_view
		for key in [KEY_A,KEY_DOWN]: await use._press(h,key)
		if i>=2: await use._press(h,KEY_F1 if i%2==0 else KEY_F3)
		var t := Time.get_ticks_usec()
		await use._press(h,KEY_O)
		var cost := Time.get_ticks_usec()-t
		await h.frames(3)
		var first: Dictionary = view.transcript.back().result
		var retained: Dictionary = talk.news.duplicate(true)
		var hit: bool = first.get("answer",{}).get("political",{}).get("id")==notice.id
		if hit and h.rendered: await h.capture(h.host,"political-news")
		t = Time.get_ticks_usec()
		await use._press(h,KEY_O)
		var repeat_us := Time.get_ticks_usec()-t
		var second: Dictionary = view.transcript.back().result
		attempts.append([cost,repeat_us,first,second,retained,talk.spent,talk.memory[clerk.actor].threshold,talk.speaker.group])
		if hit:
			h.check("same committed source",true,talk.news==retained and retained.id=="politics/"+notice.id)
			h.check("repeat rechecks allowance",true,first.answer==second.get("answer") or not modded and talk.spent==talk.policy.allowance)
			var rendered := preload("res://scripts/ui/talk_words.gd").display(h.shell,view.transcript[-2].answer,view.locale)
			h.observations.delivered = [rendered.get("text",""),view.lines]
			var expected := "The fleets of North Harbor sail against Daggerfall." if modded else "It's just dreadful. Daggerfall and Glenpoint are at war!"
			if notice.id.begins_with("regional/"): expected = "The plague has reached Daggerfall." if modded else "Daggerfall is beset by the plague."
			h.check("resolved speech",expected,rendered.get("text"))
		await use._press(h,KEY_G)
		h.check("goodbye after news",true,not talk.busy() and c.gates.gameplay_input() and h.shell.windows.top().is_empty())
		if hit or not h.result().ok: return
	h.check("declaration on Any news",true,false)
