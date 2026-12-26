extends RefCounted
const Runtime = preload("res://scripts/quest/runtime.gd")
const PACK := "packs/lantern.pack#"
const STOCK := "packs/dfu#quest-001"
const Item = preload("res://scripts/item/construction_owner.gd")

static func request(c: RefCounted, sequence: int, id: String, giver := "logical", faction := 510) -> Dictionary:
	return {"session":c.gates.session,"character":c.saves.current_character(),"definition":id,"giver":giver,
		"faction":faction,"origin":"quest-giver","mode":"immediate","sequence":sequence,"after":0,
		"wait":false,"offer":{},"prerequisites":[]}

class LaterOwners:
	extends "res://scripts/quest/execution_ports.gd"
	var ready := true
	var events := []
	var held := {}
	var failure := ""
	var grants := 0
	var messages := 0
	var lookups := 0
	var unknown := false
	var unreadable := false
	var show := false
	var rows := []
	func issuer(giver: String) -> Dictionary:
		if giver!="logical": return {}
		var town := "packs/classic#place-04328"
		return {"faction":510,"host":"packs/ph#exterior","room":[town,town,"placement-00003","building-0014","general-store"]}
	func context(r: Dictionary, p: Dictionary, now: int) -> String:
		if r.giver!="logical" or r.faction!=510: return "invalid_giver"
		if r.offer.get("expires",now+1)<=now: return "expired"
		if not r.prerequisites.is_empty(): return "lost_eligibility"
		return "ready" if ready or p.attachment=="deferred" else "waiting"
	func resource(_v: Dictionary) -> bool: return true
	func supports(id: String) -> bool: return id in ["@quest:start-clock","@quest:give","@quest:say","@quest:fail","@quest:end"]
	func predicate(_scope: String, arg: Dictionary, minimum: int) -> Dictionary:
		if unreadable: return {"ok":false}
		var units := 0
		for row: Dictionary in rows: units += Item.objective_units(row,arg.type,arg.value,100)
		events.append([arg.type,units,minimum])
		return {"ok":true,"value":units>=minimum}
	func effect(op: Dictionary, reconcile: bool) -> Dictionary:
		return _answer(op,reconcile).merged({"session":op.session,"id":op.id})
	func _answer(op: Dictionary, reconcile: bool) -> Dictionary:
		if reconcile:
			lookups += 1
			if unknown: return {"kind":"uncertain"}
			return held.get(op.id,{"kind":"uncertain"})
		events.append([op.command,op.id])
		match op.command:
			"@quest:start-clock": return {"kind":"unexpected"}
			"@quest:give":
				grants += 1
				held[op.id] = {"kind":"committed","receipt":"granted"}
				if failure=="after": return {"kind":"uncertain"}
				return held[op.id]
			"@quest:say":
				if failure=="before": return {"kind":"rejected"}
				messages += 1
				events.append(op.lines)
				if show: return super.effect(op,reconcile)
				return {"kind":"committed","break":true}
			"@quest:end","@quest:fail": return {"kind":"committed","terminal":true}
		return {"kind":"committed"}
	func can_reconcile(work: Dictionary) -> bool: return work.command=="@quest:give"
	func compatible_work(work: Dictionary) -> bool:
		return held.has(work.operation) if work.kind=="uncertain" else not held.has(work.operation)
	func compatible(receipt: Dictionary) -> bool: return held.get(receipt.id,{}).get("receipt")==receipt.value
	func release(receipt: Dictionary) -> void: held.erase(receipt.id)

var starts := []
var nested := {}
var core: RefCounted
var runner: RefCounted
func quest_started(event: Dictionary) -> bool:
	starts.append([event.order,event.origin,runner.view(event.instance).definition,runner.taken(event.definition)])
	if event.order==1:
		nested = runner.start(core.provider,request(core,4,PACK+"modes"))
		runner._tick()
		return false
	return true

class Selection extends "res://scripts/quest/social_offers.gd":
	var attempts := []
	var responses := []
	var final := ""
	func _generate(_session: Dictionary, id: String, _slot: Dictionary) -> Dictionary:
		attempts.append(id)
		var kind: String = responses.pop_front()
		return {"ok":kind=="ready","owner":"actor/foo","kind":kind}
	func _display(_offer: Dictionary) -> bool:
		final = "ready"
		return true
	func _feedback(kind: String) -> bool:
		final = kind
		return true

func _social_cases(a) -> void:
	const Social = preload("res://scripts/quest/social_offers.gd")
	var r: RefCounted = core.quests
	var pool := {"first":{},"second":{}}
	for row in [[true,false,["site_exhausted","ready"]],[true,false,["site_exhausted","site_exhausted"]],
			[false,false,["site_exhausted"]],[true,true,["site_exhausted"]],[true,false,["site_blocked"]],
			[true,false,["unresolved_site"]],[true,false,["binding_failed"]],[true,false,["uncertain"]]]:
		var selection := Selection.new(r)
		selection.responses = row[2].duplicate()
		var before: Dictionary = core.randomness.snapshot()
		selection._select({"retry":row[0]},pool,["first"] if row[1] else pool.keys(),row[1])
		var after: Dictionary = core.randomness.snapshot()
		a.check("attempts "+str(row),true,selection.final==row[2].back() and selection.attempts.size()==row[2].size() and selection.attempts.count(selection.attempts[0])==1 and (row[1]==(before==after)))
		if not a.result().ok: return
	var social := Social.new(r)
	var definition: Dictionary = r._resolve("packs/dfu#street-watch").value
	var templates: Dictionary = definition.model.templates
	templates["1009"] = templates["1001"]
	templates["1006"] = templates["1001"]
	var stamp: int = r.now()
	for n in [3,1]:
		var q := Social.Pass.new(definition,{"giver":"issuer","faction":0},n,stamp)
		social.policies[n] = {"expiry_ms":500}
		social.outcome(q,"success" if n==3 else "failure")
	var g := social.greeting("issuer")
	a.check("equal time latest commit only",true,g.outcome==1 and social.greeting("issuer")==g and social.greeting("namesake").is_empty() and social.rumors[1].id=="news/1/1006")
	social.delivered(core.conversation,"missing-window")
	a.check("failed display leaves both",2,social.follow.size())
	social._consume(1)
	social._consume(1)
	a.check("earlier outcome still available",3,social.greeting("issuer").outcome)
	social.expire(stamp+500)
	a.check("greetings and news released",true,social.follow.is_empty() and social.rumors.is_empty())
	social.offers.a = {"id":-1,"until":0}
	var p := {"social":"a","instance":-1,"answers":{"policy":"cancel"}}
	a.check("failed final page retains terms",true,social.answer(p,"cancel") and social.offers.has("a"))
	p.completed = true
	a.check("close without decline",true,social.answer(p,"cancel") and not social.blocked() and not social.answer(p,"cancel"))

func _social_vectors(a,scope: String) -> void:
	const Rules = preload("res://scripts/quest/list_edits.gd")
	var inputs := {"level":30,"reputation":-50,"gender":"M","mature":false}
	var row := {"membership":"N","minReq":9,"flag":"0"}
	a.check("social threshold nine",true,Rules.qualifies(row,{},inputs))
	row.minReq = 10
	a.check("social threshold ten",false,Rules.qualifies(row,{},inputs))
	var limits := {"minimum":-40,"maximum":-10}
	for n in [-41,-40,-10,-9]:
		inputs.reputation = n
		a.check("inclusive signed gate "+str(n),n in [-40,-10],Rules.qualifies(row,limits,inputs))
	a.check("explicit alternative",true,Rules.qualifies(row,limits.merged({"level":30,"either":true}),inputs))
	a.check("no implicit alternative",false,Rules.qualifies(row,limits.merged({"level":30}),inputs))
	row.membership = "F"
	a.check("giver not player",false,Rules.qualifies(row,{"level":1},inputs))
	inputs.gender = "F"
	row.flag = "X"
	a.check("mature off",false,Rules.qualifies(row,{"level":1},inputs))
	inputs.mature = true
	a.check("mature on",true,Rules.qualifies(row,{"level":1},inputs))
	for bad in [{"minimum":-101},{"maximum":101},{"minimum":1,"maximum":-1},{"level":0},{"either":true},{"owner":"name"},{"defer_ms":-1}]:
		a.check("reject "+str(bad),true,Rules.validate_social({"data":{"targets":{"entry":{}}},"social_v1":{"entry":bad}})!="")
	var id := "packs/dfu#street-watch"
	var r: RefCounted = core.quests
	var forged := request(core,1,id,"placed-1",510)
	forged.offer = {"social":1}
	a.check("cannot inject social start",true,not r.start(core.provider,forged).ok and r._sequence==0 and not r.capture_blocked())
	var registry: RefCounted = core.actors.definitions
	var ticket: int = registry.content_ticket()
	var stock := Runtime.Catalog.read(registry,ticket,"social","Merchants")
	a.check("admitted stock only",true,stock.ok and stock.value.size()==1 and stock.value[0].quest==id)
	a.check("no stale social ticket",false,Runtime.Catalog.read(registry,ticket+1,"social","Merchants").ok)
	var samples := []
	for n in [1,128]:
		var rows := []
		for i in n: rows.append({"list":"packs/dfu#work-merchants","entry":"Watch"})
		var at := Time.get_ticks_usec()
		var pool := Runtime.Catalog.pool(registry,ticket,rows)
		samples.append([n,Time.get_ticks_usec()-at])
		a.check("one slot under repeated source "+str(n),true,pool.ok and pool.slots.size()==1 and pool.slots[0].sources.size()==1)
	a.observations.social_pool_us = samples

func exercise(a,play) -> void:
	core = play.core
	var owner: RefCounted = core.provider
	var scope: String = core.gates.session
	var services := LaterOwners.new(core)
	runner = Runtime.new(core,services)
	_social_vectors(a,scope)
	a.check("ready composition",true,core.gates.simulation() and core.actors.definitions.content_ticket()>0 and not core.saves.current_character().is_empty())
	a.check("real owner rejects reward prefix","unavailable_resource",core.quests.capability(owner,scope,PACK+"lantern").kind)
	a.check("unsupported stock","unavailable",core.quests.capability(owner,scope,"packs/dfu#quest-000").kind)
	a.check("real stock handler",true,core.quests.capability(owner,scope,STOCK).ok)
	a.check("no inferred giver",false,core.quests.start(owner,request(core,1,STOCK,"",0)).ok)
	a.check("failed start releases",true,core.quests.acknowledge(owner,scope,1) and not core.quests.capture_blocked())
	a.check("no foreign requester",false,runner.start(self,request(core,1,STOCK)).ok)
	a.check("single listener",true,runner.observe(owner,scope,self))
	var inventory_before: int = core.items.inventory_revision()
	var streams: Dictionary = core.randomness.snapshot()
	var shortfall: Dictionary = core.items.quest_units(scope,"exact","dfu-item-000",2147483647)
	var category: Dictionary = core.items.quest_units(scope,"category","plate",2147483647)
	a.check("real ITEM shortfall does not mutate or draw",true,shortfall.ok and category.ok and not shortfall.value and not category.value and inventory_before==core.items.inventory_revision() and streams==core.randomness.snapshot())
	if not a.result().ok: return
	var first := request(core,1,PACK+"monitor").merged({"mode":"scheduled"},true)
	var second := first.merged({"sequence":2},true)
	var third := request(core,3,PACK+"modes").merged({"mode":"scheduled"},true)
	for r: Dictionary in [first,second,third]: a.check("queue "+str(r.sequence),"queued",runner.start(owner,r).kind)
	a.check("duplicate pending",runner.start(owner,first),runner.start(owner,first))
	var token: int = core.gates.acquire("quest-review",scope,["simulation"])
	runner._tick()
	a.check("pause blocks activation",true,starts.is_empty() and runner.view(1).is_empty())
	core.gates.release(token,"quest-review")
	if not a.result().ok: return
	runner._tick()
	a.observations.starts = starts
	a.check("race and nested immediate",[[1,"quest-giver",PACK+"monitor",true],[3,"quest-giver",PACK+"modes",false]],starts.duplicate(true))
	a.check("observer schedules", "queued",nested.get("kind"))
	a.check("definitive loser","eligibility_lost",runner.start(owner,second).kind)
	a.check("duplicate committed",1,runner.start(owner,first).get("instance"))
	if not a.result().ok: return
	var monitor: Dictionary = runner.view(1)
	var modes: Dictionary = runner.view(2)
	a.check("post-pass stop and rearm",true,monitor.locals.mark and monitor.tasks["$monitor.1"].dropped and not monitor.tasks["$monitor.2"].dropped)
	a.check("primary clears, secondaries set only",true,modes.locals.rose and modes.locals.steady and modes.locals.stopped and modes.locals.later and not modes.locals.missed)
	runner._tick()
	a.check("rearmed monitor after second pass",2,runner.view(1).tasks["$monitor.2"].run)
	a.check("observer request next tick",3,starts.size())
	for n in range(1,5): a.check("release "+str(n),true,runner.acknowledge(owner,scope,n))
	a.check("obsolete delivery","obsolete",runner.start(owner,first).kind)
	a.check("one time outlives active",true,runner.release(owner,scope,1) and runner.taken(first.definition))
	if not a.result().ok: return
	services.ready = false
	var waiting := request(core,5,PACK+"modes").merged({"wait":true},true)
	var planned: Dictionary = runner.start(owner,waiting)
	a.check("original binding waits","waiting",planned.kind)
	if not a.result().ok: return
	var depends := request(core,6,PACK+"modes").merged({"after":planned.order},true)
	a.check("dependency stays queued","queued",runner.start(owner,depends).kind)
	var expired := request(core,7,PACK+"modes").merged({"mode":"scheduled","offer":{"expires":0}},true)
	runner.start(owner,expired)
	runner._tick()
	a.check("expired offer removed","expired",runner.start(owner,expired).kind)
	runner.acknowledge(owner,scope,7)
	var lost := request(core,8,PACK+"modes").merged({"mode":"scheduled","prerequisites":["lost"]},true)
	var failed: Dictionary = runner.start(owner,lost)
	var child := request(core,9,PACK+"modes").merged({"after":failed.order},true)
	runner.start(owner,child)
	runner._tick()
	a.check("lost eligibility blocks dependent",true,runner.start(owner,lost).kind=="lost_eligibility" and runner.start(owner,child).kind=="dependency_failed")
	for n in [8,9]: runner.acknowledge(owner,scope,n)
	var image: Dictionary = runner.snapshot()
	var fresh := Runtime.new(core,services)
	a.check("restore waiting and active",true,fresh.restore(owner,scope,image))
	var broken := image.duplicate(true)
	broken.pending[1].depends = 555
	var reject := Runtime.new(core,services)
	a.check("no partial queue on broken reference",true,not reject.restore(owner,scope,broken) and not reject.capture_blocked())
	var gated := Runtime.new(core,services)
	for i in 16:
		gated.start(owner,request(core,i+1,PACK+"modes").merged({"wait":true},true))
	gated.measure(owner,scope,true)
	for i in 10: gated._tick()
	a.observations.waits = gated.measure(owner,scope,false)
	a.check("sixteen pending waits",true,gated.snapshot().pending.size()==16 and a.observations.waits.notifications==0 and a.observations.waits.tasks==0)
	if not a.result().ok: return
	var bad := image.duplicate(true)
	bad.active[0].signature = "incompatible"
	var incompatible := Runtime.new(core,services)
	a.check("incompatible source atomic",true,not incompatible.restore(owner,scope,bad) and not incompatible.capture_blocked())
	services.ready = true
	fresh._tick()
	a.check("wait order and no new edge",true,fresh.view(4).giver=="logical" and fresh.view(5).instance==5 and fresh.view(2).tasks.edge.run==1 and fresh.view(2).tasks.truth.run==1 and fresh.taken(first.definition))
	gated.measure(owner,scope,true)
	gated._tick()
	a.observations.wake = gated.measure(owner,scope,false)
	a.check("wake all in order",true,gated.view(16).locals.rose and gated.start(owner,request(core,16,PACK+"modes").merged({"wait":true},true)).instance==16 and a.observations.wake.notifications==16)
	gated.retire(scope)
	a.check("retire releases work",true,not gated.capture_blocked() and gated.view(1).is_empty())
	for id: String in [STOCK,PACK+"hats"]:
		var port := LaterOwners.new(core)
		var q := Runtime.new(core,port)
		var accepted := q.start(owner,request(core,1,id))
		a.check("immediate no prefix "+id,true,accepted.ok and q.view(1).locals=={"hat":false,"shades":false})
		if not a.result().ok: return
		q._tick()
		q._tick()
		a.check("hat shades and single 1010 "+id,true,q.view(1).locals=={"hat":true,"shades":true} and q.view(1).tasks["$entry"].done==[0,1] and port.messages==1 and port.events.back()==["Wearing hat and shades"])
	for failure: String in ["before","after"]:
		await _fault(a,failure,play)
		if not a.result().ok: return
	_recovery(a)
	if a.result().ok: _social_cases(a)
	if a.result().ok: await _pages(a,play)

func _recovery(a) -> void:
	var port := LaterOwners.new(core)
	var q := Runtime.new(core,port)
	var owner: RefCounted = core.provider
	var scope: String = core.gates.session
	var trace := preload("res://scripts/quest/fault_trace.gd").new(2,6400)
	q.episodes.trace = trace
	port.unreadable = true
	for i in 2:
		a.check("admit inventory reader "+str(i),true,q.start(owner,request(core,i+1,PACK+"reader")).ok and q.acknowledge(owner,scope,i+1))
	if not a.result().ok: return
	q._tick()
	var streams: Dictionary = core.randomness.snapshot()
	var first := q.episodes.control(1)
	var saved := q.snapshot()
	a.check("two unreadable inventories preserve cursor",true,q.recovery(1).get("kind")=="inventory_unavailable" and q.view(1).tasks.find.next==0 and q.episodes.notices==[1,2] and q._awake.is_empty())
	if not a.result().ok: return
	for field in ["episode","operation","ordinal","phase","delivered"]:
		var bad := saved.duplicate(true)
		bad.active[0].state.fault[field] = {"episode":2,"operation":"bad","ordinal":1,"phase":"cleanup","delivered":true}[field]
		bad.erase("coherence")
		bad.coherence = Runtime.Reconstruction.Hash.digest(bad)
		var other := Runtime.new(core,port)
		a.check("reject mismatched "+field,true,not other.restore(owner,scope,bad) and not other.capture_blocked() and other.episodes.notices.is_empty())
	a.check("explicit read retry",true,q.retry(owner,first,"retry"))
	q._tick()
	var report := trace.report()
	a.check("same episode grouped",true,report.rows.size()==2 and report.rows.back().count==2 and report.rows.back().instance==1)
	trace.record("validation","invalid","test",0,{"provider":{"file":"C:/Users/secret","provider":"user=pass"}})
	report = trace.report()
	a.check("least recent removed and no private path",true,report.lost and report.rows[0].instance==1 and not JSON.stringify(report).contains("secret") and not JSON.stringify(report).contains("pass") and q.episodes.notices==[1,2])
	report.rows.clear()
	var tiny := preload("res://scripts/quest/fault_trace.gd").new(3,1)
	tiny.record("activation","blocked","test",0,{})
	a.check("detached and byte bound",true,trace.report().rows.size()==2 and tiny.report().lost and tiny.report().bytes==0 and streams==core.randomness.snapshot())
	q.episodes.trace = null
	port.unreadable = false
	a.check("read fault reconstructs without log",true,q.restore(owner,scope,q.snapshot()) and not q.retry(owner,first,"retry") and q.retry(owner,q.episodes.control(1),"retry"))
	q._tick()
	a.check("independent resolution",true,q.recovery(1).is_empty() and q.episodes.notices==[2] and port.grants==0)
	port.unreadable = true
	q._tick()
	a.check("later fault gets new identity",true,q.recovery(1).get("episode",0)>first.episode and not q.retry(owner,first,"retry"))
	q.retire(scope)
	a.check("retire faults and controls",true,q.episodes.notices.is_empty() and q.episodes.providers.is_empty() and not q.retry(owner,first,"retry") and not q.capture_blocked())

func _pages(a,play) -> void:
	var q: RefCounted = core.quests
	var scope: String = core.gates.session
	var letter := request(core,2,PACK+"letter","",0)
	var start: Dictionary = q.start(core.provider,letter)
	a.check("explicit giverless",true,start.ok and q.acknowledge(core.provider,scope,2))
	if not a.result().ok: return
	for i in 60:
		await play.host.get_tree().process_frame
		if is_instance_valid(play.shell.dungeon_message): break
	var box: Control = play.shell.dungeon_message
	a.check("real paged display",true,is_instance_valid(box) and box._pages.size()==2)
	if not a.result().ok: return
	await play.host.get_tree().process_frame
	var label: Label = box._scroll.get_child(0)
	a.check("wrap and scroll",true,label.get_line_count()>23 and box._scroll.get_v_scroll_bar().max_value>box._scroll.size.y and label.text.ends_with("Line 23"))
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		play.host.get_viewport().get_texture().get_image().save_png(a.fixture.sandbox.path_join("wrapped.png"))
	var wheel := InputEventMouseButton.new()
	wheel.pressed = true
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	play.host.get_viewport().push_input(wheel)
	await play.host.get_tree().process_frame
	var bar: VScrollBar = box._scroll.get_v_scroll_bar()
	a.check("last visible line",true,bar.value>0 and bar.value+bar.page>=bar.max_value)
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		play.host.get_viewport().get_texture().get_image().save_png(a.fixture.sandbox.path_join("scrolled.png"))
	play.key(KEY_ENTER,true)
	a.check("wait for release",0,box._page_index)
	play.key(KEY_ENTER,false)
	a.check("next page","Farewell.",box._scroll.get_child(0).text)
	play.key(KEY_ESCAPE,true)
	play.key(KEY_ESCAPE,false)
	for i in 10: await play.host.get_tree().physics_frame
	a.check("escape dismisses without pause menu",true,play.shell.windows.top().is_empty() and q.release(core.provider,scope,start.instance))

	var failed: Dictionary = q.start(core.provider,request(core,3,PACK+"unreadable","",0))
	a.check("unrenderable source admitted for live validation",true,failed.ok and q.acknowledge(core.provider,scope,3))
	if not a.result().ok: return
	for i in 60:
		await play.host.get_tree().physics_frame
		if not q.recovery(failed.instance).is_empty(): break
	var state: Dictionary = q.view(failed.instance)
	a.check("unreadable choice cannot decide",true,state.fault.get("command")=="@quest:prompt" and state.tasks.accept.run==0 and state.tasks.refuse.run==0 and state.shown.is_empty() and play.shell.windows.top().is_empty())
	if not a.result().ok: return
	a.check("readable recovery",true,q.present_journal().ok and play.shell.windows.top().data.text.contains("A message could not be shown."))
	for i in 3: await play.host.get_tree().process_frame
	play.key(KEY_ESCAPE,true)
	play.key(KEY_ESCAPE,false)
	for i in 4: await play.host.get_tree().physics_frame
	a.check("no ambiguous dismissal",true,q.view(failed.instance).tasks==state.tasks and core.gates.gameplay_input())

# Optional manual stops in a disposable rendered fixture. Files release only
# the next fixed input in this test. No game command, owner or value is read.
static func review_step(h, name: String, facts: Dictionary) -> bool:
	if not FileAccess.file_exists(h.sandbox.path_join("review-quest")): return true
	h.write(h.sandbox.path_join(name+".json"),JSON.stringify(facts))
	var until := Time.get_ticks_msec()+90000
	while Time.get_ticks_msec()<until:
		if FileAccess.file_exists(h.sandbox.path_join(name+".continue")): return true
		await h.host.get_tree().create_timer(0.2).timeout
	h.check("manual step "+name,true,false)
	return false

func _fault(a,failure: String,play) -> void:
	var port := LaterOwners.new(core)
	port.failure = failure
	port.shell = weakref(play.shell)
	port.show = failure=="before"
	var scope: String = core.gates.session
	var owner: RefCounted = core.provider
	var q := Runtime.new(core,port)
	var row := {"definition":{"record":"dfu-item-000","domain":"item-spell.inputs"},"state":{"quest":false,"expiry":0,"bindings":{}},"category":"plate","quantity":1}
	port.rows = [row,row.duplicate(true),row.merged({"definition":{"domain":"item-spell.inputs","record":"dfu-item-001"}},true)]
	var arg := {"type":"exact","value":"dfu-item-000"}
	a.check("short exact mixed category",true,not port.predicate(scope,arg,3).value and port.predicate(scope,{"type":"category","value":"plate"},3).value)
	port.rows[0].quantity = 2
	a.check("split exact units",true,port.predicate(scope,arg,3).value)
	port.events.clear()
	var r := request(core,1,PACK+"lantern")
	var issued := q.start(owner,r)
	a.observations[failure+"_issue"] = issued
	a.check("controlled registered owners",true,issued.ok and q.acknowledge(owner,scope,1) and q.view(1).sites.site.region==q.view(1).origin.region and q.view(1).sites.site.site!=q.view(1).origin.id)
	if not a.result().ok: return
	q._tick()
	var state := q.view(1)
	a.observations[failure] = {"calls":port.events,"stopped":state}
	a.check("cutoff and handlers "+failure,true,state.clocks.cutoff.duration==5400000 and state.clocks.cutoff.due==state.activated+5400000 and ["exact",3,3] in port.events and ["category",4,3] in port.events and port.grants==1 and port.messages==0 and not state.terminal)
	a.check("owed closing step "+failure,true,state.fault.get("command")==("@quest:say" if failure=="before" else "@quest:give") and state.tasks.delivery.next==(4 if failure=="before" else 3) and state.tasks.delivery.receipts.size()==(1 if failure=="before" else 0))
	if not a.result().ok: return
	if failure=="before":
		var missing := q.snapshot()
		missing.active[0].state.tasks.delivery.receipts.clear()
		missing.erase("coherence")
		missing.coherence = Runtime.Reconstruction.Hash.digest(missing)
		var reject := Runtime.new(core,port)
		a.check("missing grant receipt rejected atomically",true,not reject.restore(owner,scope,missing) and not reject.capture_blocked())
	var copy := Runtime.new(core,port)
	a.check("partial reconstruction "+failure,true,copy.restore(owner,scope,q.snapshot()))
	if not a.result().ok: return
	if play==a and not await review_step(a,"retry",{"state":state,"held":port.held,"grants":port.grants}): return
	port.failure = ""
	var control := copy.episodes.control(1)
	var action := "retry" if failure=="before" else "check"
	a.check("exact outstanding action "+failure,true,not copy.retry(owner,control.merged({"operation":"wrong"},true),action) and not copy.retry(self,control,action) and not copy.retry(owner,q.episodes.control(1),action) and copy.retry(owner,control,action))
	a.check("one attempt pending",true,not copy.retry(owner,control,action) and not copy.recovery(1).is_empty() and copy.snapshot().is_empty())
	if not a.result().ok: return
	copy._tick()
	if port.show:
		for i in 4: await play.host.get_tree().process_frame
		a.check("real dismissal owed",true,is_instance_valid(play.shell.dungeon_message) and play.shell.windows.top().data.text.strip_edges()=="The lantern is lit." and port.held.size()==1)
		if not a.result().ok: return
		if DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			var root: String = a.sandbox if play==a else a.fixture.sandbox
			play.host.get_viewport().get_texture().get_image().save_png(root.path_join("retry.png"))
		if play==a and not await review_step(a,"dismiss",{"state":copy.view(1),"messages":port.messages,"grants":port.grants}): return
		play.key(KEY_ENTER,true)
		play.key(KEY_ENTER,false)
		for i in 3: await play.host.get_tree().process_frame
	a.check("one grant one message "+failure,true,port.messages==1 and port.grants==1 and port.lookups==(1 if failure=="after" else 0) and not copy.retry(owner,control,action))
	copy._tick()
	a.check("suffix settled and child waiting "+failure,true,port.held.is_empty() and copy.snapshot().pending.size()==1 and copy.view(2).is_empty())
	copy._tick()
	if port.show:
		a.check("child admitted before repeated presentation",true,copy.view(2).get("definition")==PACK+"after" and not copy.view(2).terminal and not core.gates.simulation())
		for i in 4: await play.host.get_tree().process_frame
		play.key(KEY_ENTER,true)
		play.key(KEY_ENTER,false)
		for i in 3: await play.host.get_tree().process_frame
		copy._tick()
	a.check("followup next tick "+failure,true,copy.view(2).get("closing",{}).get("delay")==2 and copy.view(1).tasks.delivery.run==2)
	port.show = false
	copy._tick()
	a.check("imported ending still pending "+failure,1,copy.view(2).closing.delay)
	copy._tick()
	a.check("imported ending commits "+failure,true,copy.outcome(2).get("status")=="success" and copy.view(2).is_empty())
