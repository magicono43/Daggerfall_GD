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
	Pack.new().runnable(mods.root,true)
	return Mods._enable(mods,"lantern.pack") and Mods._enable(mods,"night.pack")

func quest_started(event: Dictionary) -> bool:
	notifications.append([event.definition,event.instance,event.origin])
	return not runtime.view(event.instance).is_empty()

func _start(h,id: String) -> int:
	sequence += 1
	var request := Cases.request(c,sequence,id,actor,faction)
	var at := Time.get_ticks_usec()
	var accepted: Dictionary = runtime.start(c.provider,request)
	var us := Time.get_ticks_usec()-at
	h.observations.admission.append([id,us,accepted])
	h.check("start "+str(sequence),true,accepted.get("kind")=="committed" and runtime.start(c.provider,request)==accepted and runtime.acknowledge(c.provider,session,sequence) and not runtime.start(c.provider,request).ok)
	return accepted.get("instance",0)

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
	h.key(k,true)
	h.key(k,false)
	await h.frames(4)

func _sample(h,label: String) -> void:
	runtime.measure(c.provider,session,true)
	await h.frames(60)
	var probe: Dictionary = runtime.measure(c.provider,session,false)
	h.observations.costs[label] = probe
	h.check("10 settled ticks "+label,10,probe.ticks)
	h.check("no repeat update on same interval "+label,true,_same_packet())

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
	h.check("ready, locked, no automatic start",true,room!=null and c.gates.simulation() and not runtime.capture_blocked() and read.ok and h.host.controller.mods.locked)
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
	await _sample(h,"idle")
	if not h.result().ok: return
	var demo := _start(h,Cases.STOCK)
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
	h.check("explicit unsupported SAVE", "unsettled",c.saves.capture(c.saves.save_request({})).get("kind"))
	if not h.result().ok: return
	await room_case._aim(h,other)
	var unrelated: Dictionary = await room_case._click(h,KEY_4)
	h.observations.unrelated = unrelated
	h.check("unrelated talk keeps normal service",true,unrelated.get("interaction",{}).get("actor")==other.actor and unrelated.interaction.reservation.is_empty() and unrelated.interaction.route!="quest")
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
	h.check("loose popup, focus and no repeated confirmation",true,h.shell.windows.top().data.text=="The watch has begun." and view._scroll.has_focus() and not npc.confirm(runtime,stale).ok and runtime.snapshot().is_empty())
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
