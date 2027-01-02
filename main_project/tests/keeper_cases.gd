extends "res://tests/placed_cases.gd"
const Pointer = preload("res://tests/pointer_focus_cases.gd")
const TalkPolicy = preload("res://scripts/data/talk_policy.gd")
const Media = preload("res://tests/replacement_fixture.gd")
const LONG := "Ask about meals and beverages for the entire travelling party"

static func install(h) -> bool:
	var mods: RefCounted = h.host.controller.mods
	var root: String = mods.root.path_join("Mods/InnStaff")
	var folder := file_input("InnStaff/mod.json")
	folder.capabilities.append_array(["text-catalog-v1","data.media-v1"])
	folder.content.append_array(["labels.csv","exports.json","targets.json"])
	var trainer: Dictionary = file_input("InnStaff/staff.json").entries[0].value.placed.slots[INN_PERSON]
	trainer.poses = [[0,0,0]]
	var keeper := {"room":trainer.room,"record":"record-00488","successors":{"deputy":{"name":"Deputy"}},
		"service":{"id":"lodging","capability":"inn","hours":[0,1],"owner":"establishment",
			"providers":["original","deputy"],"contexts":[trainer.room]}}
	var content := package_patch({"slots":{INN_PERSON:trainer,"packs/inn.staff#keeper":keeper}})
	content.entries[0].value.talk = {"return_menu":true,"tavern_order":["talk","food","room","goodbye"],
		"tavern_keys":{"room":"B","talk":"T","food":"F","goodbye":"G"}}
	if not Mods._put(root.path_join("staff.json"),content) or not Mods._put(root.path_join("mod.json"),folder): return false
	var image := Image.create(260,88,false,Image.FORMAT_RGBA8)
	image.fill(Color("247074"))
	if image.save_png(root.path_join("panel.png"))!=OK: return false
	if not Mods._put(root.path_join("exports.json"),Media.envelope("exports","add",[Media.export_entry("panel","panel.png")])): return false
	if not Mods._put(root.path_join("targets.json"),Media.envelope("targets","add",[Media.target("talk.tavern","inn.staff","panel")])): return false
	var loose := preload("res://tests/talk_mod_cases.gd").patch({"tavern_keys":{"room":"L","talk":"T","food":"D","goodbye":"G"}})
	if not Mods._put(mods.root.path_join("Overrides/keys.json"),loose): return false
	var author := preload("res://tests/mod_cases.gd").new()
	var header := "schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value\n"
	var prefix := "text-catalog-v1,text-token-v1,hud,en,talk.tavern."
	author.write(root.path_join("labels.csv"),header+prefix+"room,add,en,false,false,,false,Lodging\n"+prefix+"food,add,en,false,false,,false,Supper\n")
	author.write(mods.root.path_join("Overrides/labels.csv"),header+prefix+"food,replace,en,false,false,,false,"+LONG+"\n")
	return Mods._enable(mods,"inn.staff")

func outside(h) -> void:
	var terrain := preload("res://tests/terrain_play_cases.gd").new()
	if not await terrain._settle(h): return
	h.observations.placements = []
	if h.stage=="town-keeper-shop":
		await _shop_control(h,terrain)
		return
	await _enter_inn(h,terrain)
	var room: RefCounted = h.core.placed_people.live
	if not h.result().ok: return
	h.check("live inn",true,room!=null and room.rule.type==15)
	if not h.result().ok: return
	h.observations.room = [room.room,_position(h),room.clock,room.rows.values().map(func(r):return [r.key,r.point,r.actor,r.service,r.provider,r.dialogue])]
	var row: Dictionary = room.rows["record-00488"]
	await h._approach(false,Vector3(3.8,0.91,2.1))
	h.observations.location = _position(h)
	h.check("keeper",true,row.provider and row.service.get("capability")=="inn" and h.observations.controlled_approach.ok)
	if not h.result().ok: return
	if FileAccess.file_exists(h.sandbox.path_join("keeper-costs")):
		await _costs(h,room,row)
		if not h.result().ok: return
	var c: RefCounted = h.core
	var npc: RefCounted = c.placed_people
	var talk: RefCounted = c.conversation
	var windows: RefCounted = h.shell.windows
	if h.stage=="town-keeper":
		# Frame the speaker and nearby patrons for visual review after costs.
		await h._approach(false,Vector3(2.6,0.91,2.5))
		h.observations.review_pose = _position(h)
	await _aim(h,row)
	var info := await _click(h,KEY_3)
	h.check("Info only",true,info.get("reason")=="You see "+npc.people[row.actor].name+"." and windows.top().is_empty())
	if h.stage=="town-keeper-mod":
		await _modified(h,row)
		return
	var offer := await _choose(h,row,KEY_4)
	h.observations.offer = offer
	h.check("Talk targets keeper",true,offer.get("actor")==row.actor and offer.service.provider==row.actor and offer.service.owner==room.establishment and windows.top().get("data",{}).get("tavern",false))
	if not h.result().ok: return
	var view: Control = h.shell.dungeon_message
	var art: RefCounted = h.host.controller.providers.creation_art
	h.observations.panel = [view._tavern.position,view._tavern.size,view.scale,view._tavern._art.get("resolution"),view.answers.keys()]
	h.check("center and art",true,view._tavern.position==Vector2(95,78) and view._tavern.texture!=null and view._tavern.texture.get_size()==Vector2(130,44))
	h.check("four rows",TalkPolicy.TAVERN,view.answers.keys())
	for id in TalkPolicy.TAVERN:
		h.check(id+" hit",Rect2(5,5+9*TalkPolicy.TAVERN.find(id),120,7),view.answers[id].get_rect())
	if h.rendered: await h.capture(h.host,"keeper")
	var old: String = talk.prompt
	var start := _facts(c)
	h.check("reject generic service","invalid",view.submit("service").kind)
	await use._press(h,KEY_S)
	await use._press(h,KEY_E)
	h.check("no merchant shortcuts",old,talk.prompt)
	if not h.result().ok: return
	var cues: int = art.click_submissions
	h.key(KEY_R,true)
	await h.frames(3)
	h.observations.room_refusal = windows.top()
	h.check("room down",true,windows.top().get("data",{}).get("text")=="Rooms are unavailable." and art.click_submissions==cues+1)
	h.key(KEY_R,false)
	await h.frames(3)
	if not h.result().ok: return
	if h.rendered: await h.capture(h.host,"room")
	await use._press(h,KEY_ESCAPE)
	h.check("Back resumes Room",true,windows.top().get("focus")=="room" and talk.prompt!=old)
	h.check("old response rejected",false,talk._reply({"prompt":old,"response":"talk"}).ok)
	if not h.result().ok: return
	if h.rendered: await h.capture(h.host,"resumed")
	await _hotkey(h,KEY_F,"food")
	h.check("food release","Food and drinks are unavailable.",windows.top().data.get("text"))
	if not h.result().ok: return
	if h.rendered: await h.capture(h.host,"food")
	await use._press(h,KEY_ENTER)
	h.check("OK resumes Food","food",windows.top().get("focus"))
	var after := _facts(c)
	h.observations.effects = [start[0],after[0],c.world.trade.active()]
	for n in start.size():
		if start[n]!=after[n]: h.observations["delta"+str(n)] = [start[n],after[n]]
	var unchanged: bool = start==after and not c.world.trade.active()
	await _hotkey(h,KEY_T,"talk")
	h.observations.talk = [talk.speaker,windows.top()]
	h.check("keeper Talk",row.actor,talk.speaker.get("actor"))
	if not h.result().ok: return
	if h.rendered: await h.capture(h.host,"talk")
	await use._press(h,KEY_ESCAPE)
	h.check("Back resumes Talk","talk",windows.top().get("focus"))
	await _hotkey(h,KEY_G,"goodbye")
	h.check("released",true,not talk.busy() and c.gates.gameplay_input() and h.shell._prompt_owners.is_empty())
	if not h.result().ok: return
	if h.rendered: await h.capture(h.host,"play")
	await _choose(h,row)
	h.check("Grab reopens",true,windows.top().get("data",{}).get("tavern",false))
	if not h.result().ok: return
	await _controls(h)
	if not h.result().ok: return
	await _choose(h,row)
	npc.changed(row)
	await use._press(h,KEY_F)
	h.check("stale provider",true,not talk.busy() and windows.top().is_empty())
	if not h.result().ok: return
	windows.no_ui_pause = true
	await _choose(h,row)
	h.check("live menu",true,talk.busy() and c.gates.simulation() and not c.gates.gameplay_input())
	h.key(KEY_F,true)
	await h.frames(2)
	c.interactions.select_mode("talk")
	h.key(KEY_F,false)
	await h.frames(4)
	windows.no_ui_pause = false
	h.check("mode changed while armed",true,not talk.busy() and windows.top().is_empty() and c.gates.gameplay_input())
	if not h.result().ok: return
	await h._approach(false,Vector3(3.8,0.91,2.1))
	var patron: Dictionary = room.rows["record-00490"]
	var answered := await _choose(h,patron,KEY_4)
	h.observations.patron = [answered,talk.speaker,windows.top()]
	h.check("patron direct dialogue",true,answered.get("route")=="dialogue" and answered.service.is_empty() and talk.speaker.get("actor",talk.menu.get("actor"))==patron.actor)
	if not h.result().ok: return
	if h.rendered: await h.capture(h.host,"patron")
	await use._press(h,KEY_ESCAPE)
	h.check("patron exit",true,not talk.busy() and c.gates.gameplay_input())
	h.check("no service effects",true,unchanged)

func _shop_control(h,terrain) -> void:
	if not await terrain._place(h,51.2,430,180): return
	if not await terrain._place(h,62.6,856.625,-90): return
	if not await _settle_streets(h,"shop"): return
	await use._press(h,KEY_2)
	if not await _trip(h,use,"building"): return
	await h.frames(8)
	var clerk: Dictionary = h.core.placed_people.live.rows[CLERK]
	var offer := await _choose(h,clerk,KEY_4)
	h.check("shop stays merchant",true,offer.get("service",{}).get("capability")=="sell-repair" and h.shell.windows.top().data.get("merchant",false))
	if not h.result().ok: return
	await use._press(h,KEY_S)
	var trade: RefCounted = h.core.world.trade
	h.check("real selling route",true,trade.active() and trade.selling() and trade._route.provider==clerk.actor)
	if not h.result().ok: return
	await use._press(h,KEY_ESCAPE)
	h.check("shop released",true,not trade.active() and h.core.gates.gameplay_input())

func _modified(h,row: Dictionary) -> void:
	var c: RefCounted = h.core
	var npc: RefCounted = c.placed_people
	var talk: RefCounted = c.conversation
	var windows: RefCounted = h.shell.windows
	h.check("content locked",false,h.host.controller.mods.edit("inn.staff","toggle").ok)
	h.check("reject duplicate key",false,TalkPolicy.validate({"tavern_keys":{"room":"T","talk":"T","food":"F","goodbye":"G"}}).is_empty())
	h.check("reject sale",false,TalkPolicy.validate({"tavern_order":["talk","service","room","goodbye"]}).is_empty())
	var offer := await _choose(h,row,KEY_4)
	h.observations.closed = offer
	h.check("specific closed service",true,offer.get("service",{}).get("reason")=="closed" and offer.service.service=="lodging" and offer.service.owner==npc.live.establishment)
	if not h.result().ok: return
	var view: Control = h.shell.dungeon_message
	var rows: Dictionary = view.answers
	h.check("custom order",["talk","food","room","goodbye"],rows.keys())
	h.check("package and loose winners",true,rows.room.text=="Lodging" and rows.food.text==LONG and view._tavern.texture.get_size()==Vector2(260,88))
	h.check("wrapped rows",true,rows.food.size.y>rows.room.size.y and not rows.room.get_global_rect().intersects(rows.food.get_global_rect()))
	if not h.result().ok: return
	if h.rendered: await h.capture(h.host,"custom")
	var start := _facts(c)
	for key in [KEY_R,KEY_B,KEY_F]: await use._press(h,key)
	h.check("removed bindings inert",offer,talk.menu)
	await use._press(h,KEY_L)
	h.check("loose L closed","This service is closed.",windows.top().get("data",{}).get("text"))
	if not h.result().ok: return
	if h.rendered: await h.capture(h.host,"closed")
	await use._press(h,KEY_ENTER)
	await _hotkey(h,KEY_D,"food")
	h.check("loose D closed","This service is closed.",windows.top().get("data",{}).get("text"))
	await use._press(h,KEY_ESCAPE)
	h.check("no closed settlement",true,start==_facts(c) and not c.world.trade.active())
	if not h.result().ok: return
	await _hotkey(h,KEY_T,"talk")
	h.check("closed still talks",row.actor,talk.speaker.get("actor"))
	if not h.result().ok: return
	await use._press(h,KEY_G)
	h.check("installed Talk return","talk",windows.top().get("focus"))
	await use._press(h,KEY_G)
	var trainer: Dictionary = npc.live.rows["record-00491"]
	var other := await _choose(h,trainer)
	h.observations.trainer = [other,windows.top()]
	h.check("distinct actor-owned trainer",true,other.get("service",{}).get("capability")=="train" and other.service.owner==trainer.actor and windows.top().data.get("merchant",false))
	if not h.result().ok: return
	await use._press(h,KEY_E)
	if npc._consumer==null: h.check("real QUEST owner",true,npc.bind_participant(c.provider,c.gates.session,c.quests))
	var original: String = row.actor
	var target := await _aim(h,row)
	await _click(h,KEY_4)
	h.check("explicit substitution",true,npc.substitute(c.quests,target,"deputy","away",true))
	if not h.result().ok: return
	await use._press(h,KEY_L)
	h.check("old menu expires",true,row.actor!=original and not talk.busy() and windows.top().is_empty())
	if not h.result().ok: return
	var fresh := await _choose(h,row)
	h.check("deputy needs fresh entry",true,fresh.get("actor")==row.actor and fresh.service.provider==row.actor and fresh.service.owner==offer.service.owner and windows.top().data.get("tavern",false))
	await use._press(h,KEY_ESCAPE)
	h.check("custom release",true,not talk.busy() and c.gates.gameplay_input())

func _controls(h) -> void:
	var c: RefCounted = h.core
	var windows: RefCounted = h.shell.windows
	var handler: RefCounted = h.shell.action_input
	var prior: int = handler.selected_controller
	handler._connected[77] = true
	handler.selected_controller = 77
	for code in [JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_A,JOY_BUTTON_B]:
		for pressed in [true,false]:
			var pad := InputEventJoypadButton.new()
			pad.device = 77
			pad.button_index = code
			pad.pressed = pressed
			h.host.get_viewport().push_input(pad)
			await h.frames(3)
		h.observations["pad"+str(code)] = windows.top()
		if code==JOY_BUTTON_A: h.check("controller confirm","Rooms are unavailable.",windows.top().get("data",{}).get("text"))
		else: h.check("controller move/back","room",windows.top().get("focus"))
	handler._connected.erase(77)
	handler.selected_controller = prior
	if not h.result().ok: return
	await use._press(h,KEY_DOWN)
	h.check("keyboard focus","talk",windows.top().focus)
	var view: Control = h.shell.dungeon_message
	var point: Vector2 = view.answers.food.get_global_rect().get_center()
	var art: RefCounted = h.host.controller.providers.creation_art
	var cues: int = art.click_submissions
	Pointer.move(h,point)
	await h.frames(2)
	for pressed in [true,false]:
		Pointer.edge(h,point,pressed)
		await h.frames(3)
	h.check("mouse click once",true,windows.top().data.get("text")=="Food and drinks are unavailable." and art.click_submissions==cues+1)
	if not h.result().ok: return
	await use._press(h,KEY_ENTER)
	var token: int = c.gates.acquire("keeper-test",c.gates.session,["input"])
	await use._press(h,KEY_ESCAPE)
	h.check("independent hold survives",true,not c.gates.gameplay_input() and not c.conversation.busy())
	h.check("only independent hold",true,c.gates.release(token,"keeper-test") and c.gates.gameplay_input())

func _facts(c) -> Array:
	return [c.conversation.now(),c.actors.vital_projection(c.gates.session,c.player_actor).current,
		c.actors._actors[c.player_actor].record.progression.practice,c.economy._facts,
		c.items.collections._records(c.interactions._context.inventory),c.world._state.access,c.quests.snapshot()].duplicate(true)

func _hotkey(h, key: Key, id: String) -> void:
	var art: RefCounted = h.host.controller.providers.creation_art
	var cues: int = art.click_submissions
	var old: String = h.core.conversation.prompt
	h.key(key,true)
	await h.frames(2)
	var echo := InputEventKey.new()
	echo.physical_keycode = key
	echo.keycode = key
	echo.pressed = true
	echo.echo = true
	h.host.get_viewport().push_input(echo)
	h.key(KEY_S,false)
	h.check(id+" armed once",true,art.click_submissions==cues+1 and old==h.core.conversation.prompt and h.shell.windows.top().focus==id)
	h.key(key,false)
	await h.frames(4)
	h.check(id+" release",true,art.click_submissions==cues+1 and old!=h.core.conversation.prompt)

func _costs(h,room,row: Dictionary) -> void:
	for i in 3:
		var t := await _aim(h,row)
		h.observations.hit = t
		h.check("keeper ray",row.actor,t.get("actor",""))
		if not h.result().ok: return
		await use._press(h,KEY_4)
		var art: RefCounted = h.host.controller.providers.creation_art
		var before: Dictionary = art.measurements.duplicate()
		var start := Time.get_ticks_usec()
		await use._click_entrance(h)
		var top: Dictionary = h.shell.windows.top()
		h.observations["menu"+str(i)] = top
		h.check("service entry",row.actor,h.core.conversation.menu.get("actor",""))
		if not h.result().ok: return
		var opened := Time.get_ticks_usec()
		var nodes: int = h.host.get_tree().get_node_count()
		h.observations["art"+str(i)] = [before,art.measurements.duplicate(),room.probe.duplicate()]
		var intervals := []
		for tick in 12:
			var then := Time.get_ticks_usec()
			await h.frames(1)
			intervals.append(Time.get_ticks_usec()-then)
		h.observations["art"+str(i)].append_array([art.measurements.duplicate(),room.probe.duplicate()])
		h.check("idle art",true,h.observations["art"+str(i)][1]==art.measurements and (i==0 or before.baseline_decodes==art.measurements.baseline_decodes))
		var end := Time.get_ticks_usec()
		await use._press(h,KEY_ESCAPE)
		h.observations["cost"+str(i)] = [opened-start,intervals,nodes,Time.get_ticks_usec()-end,h.host.get_tree().get_node_count()]
		h.check("closed",true,h.core.gates.gameplay_input())
	if not h.result().ok: return
	await _choose(h,row)
	room.probe = {"lookups":0,"sight":0}
	await h.frames(12)
	h.check("no idle provider queries",{"lookups":0,"sight":0},room.probe.duplicate())
	room.probe = {}
	await use._press(h,KEY_ESCAPE)
