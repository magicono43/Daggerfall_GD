extends RefCounted
## Controlled occupancy only. The actual actor/custody transfer is IMP-029 I2.
const Cases = preload("res://tests/quest_execution_cases.gd")
var bound := {}
var blocked := true
var defeated := false
var version := 1
var suppressed := false
var attempts := 0
var commits := 0
var runner: RefCounted

func inspect_slot(request: Dictionary) -> Dictionary:
	attempts += 1
	if bound.has(request.member): return {"bound":true,"request":request}
	return {"slot":request.slot,"owner":"NPC","occupant":"original","defeated":defeated,"looted":false,
		"reserved":false,"revision":version,"free":not defeated and (not blocked or request.member!="guard")}

func commit_member(request: Dictionary, report: Dictionary) -> bool:
	if report.revision!=version or report.occupant!="original" or report.slot!=request.slot or bound.has(request.member): return false
	if request.slot.mode=="replace":
		if suppressed or report.defeated or report.looted or report.reserved: return false
		suppressed = true
	bound[request.member] = request.instance
	version += 1
	commits += 1
	return true

func release_member(id: int, _place: String, member: String) -> bool:
	if bound.get(member)==id: bound.erase(member)
	return true

func start(h) -> bool:
	var c: RefCounted = h.core
	runner = c.quests
	var s: String = c.gates.session
	# This course intentionally withdraws the composed placement provider.
	h.check("session owner installed",true,runner.sites.participant()==c.quest_members)
	runner.sites._participant = null
	var req := Cases.request(c,2,Cases.PACK+"member","",0)
	h.check("replacement requires provider",true,runner.start(c.provider,req).kind=="unavailable_resource" and runner._sequence==1)
	if not h.result().ok: return false
	h.check("trusted placement only",true,not runner.sites.bind_placement(self,s,self) and runner.sites.bind_placement(c.provider,s,self))
	h.check("replacement reserved only",true,runner.start(c.provider,req).get("instance")==2 and runner.acknowledge(c.provider,s,2) and not suppressed)
	return h.result().ok

func inside(h) -> bool:
	var c: RefCounted = h.core
	var s: String = c.gates.session
	var sites: RefCounted = runner.sites
	var state: Dictionary = runner.view(2)
	h.observations.member = state
	h.check("entrance, type and bounded area",true,state.locals.door and state.locals.typed and state.locals.same and state.sites.alcove.links.letter.mode=="point")
	if not h.result().ok: return false
	var slot: Dictionary = state.sites.watch.links.sentry
	var info := inspect_slot({"member":"sentry","slot":slot})
	for field in ["defeated","looted","reserved","owner","occupant","slot"]:
		var changed := info.merged({field:true},true)
		h.check("refuse replacement "+field,false,sites.status(slot,changed)=="free")
	h.check("unrelated owner refused","stale",sites.supply(RefCounted.new(),2,"watch","sentry"))
	defeated = true
	h.check("unsatisfiable replacement",true,sites.supply(self,2,"watch","sentry")=="unavailable" and runner.recovery(2).get("kind")=="resource_unavailable" and not suppressed and commits==0)
	if not h.result().ok: return false
	# Correct the participant's conflicting observation. No character reset.
	defeated = false
	h.check("explicit participant recovery",true,runner.retry(c.provider,runner.episodes.control(2),"retry"))
	await h.frames(12)
	h.check("suppression and member atomic",true,suppressed and bound.get("sentry")==2 and runner.recovery(2).is_empty() and runner.view(2).needed.is_empty())
	if not h.result().ok: return false
	h.check("sibling placed","bound",sites.supply(self,1,"keep","guide"))
	h.check("explicit blockage","blocked",sites.supply(self,1,"keep","guard"))
	var total := attempts
	var image: Dictionary = runner.snapshot()
	h.check("blocked retains only need",true,runner.view(1).needed=={"keep/guard":true} and runner.rest_query({}).kind=="allowed" and runner.restore(c.provider,s,image))
	if not h.result().ok: return false
	await h.frames(12)
	h.check("no polling or free progress",true,attempts==total and commits==2 and bound.guide==1 and not bound.has("guard") and runner.outcome(1).is_empty())
	var loc: Node = c.world._assembly()
	var key := "placement-00003/record-00144"
	var record: Dictionary = loc._committed.bindings[key]
	var q: RefCounted = runner._instances[1]
	var saved: Dictionary = q.state.sites.duplicate(true)
	# Remove only the selected attachment for one synchronous refresh.
	loc._committed.bindings.erase(key)
	sites._handles.erase([1,"keep","letter"])
	sites._attach(q,c.world.spatial._view)
	loc._committed.bindings[key] = record
	var failure: Dictionary = runner.recovery(1)
	h.observations.missing = failure
	h.check("retained site and resource, no relocation",true,failure.get("kind")=="resource_unavailable" and failure.reason.contains("place-04311/keep/letter") and q.state.sites==saved and sites.handle(1,"keep","letter").is_empty())
	if not h.result().ok: return false
	h.check("retry admitted",true,runner.retry(c.provider,runner.episodes.control(1),"retry"))
	await h.frames(12)
	h.check("same requirement recovered",true,q.state.sites==saved and sites.live(sites.handle(1,"keep","letter")) and runner.recovery(1).is_empty())
	return h.result().ok

func returned(h) -> void:
	var c: RefCounted = h.core
	h.check("room exit and no duplicate town",true,runner.view(2).locals.exit and runner.view(2).tasks.threshold.run==2)
	h.check("retained blockage after detach",{"keep/guard":true},runner.view(1).needed)
	blocked = false
	for i in 2: h.check("same member","bound",runner.sites.supply(self,1,"keep","guard"))
	h.check("single recovery with siblings",true,commits==3 and bound.guard==1 and bound.guide==1 and runner.view(1).needed.is_empty())
	h.check("release participant",true,runner.release(c.provider,c.gates.session,2) and not bound.has("sentry"))
