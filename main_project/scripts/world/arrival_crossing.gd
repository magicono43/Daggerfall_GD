extends RefCounted
## One current same-session WORLD operation. Providers can prepare collision
## immediately or defer for residency. Only the current lease can publish.
const Areas = preload("res://scripts/data/exterior_areas.gd")
const Buildings = preload("res://scripts/world/building_routes.gd")
const Local = preload("res://scripts/world/local_arrival.gd")
const Routes = preload("res://scripts/world/arrival_routes.gd")
const Frame = preload("res://scripts/data/layout_geometry_frame.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const PHYSICAL := {"intent":"doorway","mode":"standing","transport":"foot","effects":[],"fall_history":{},"velocity":Vector3.ZERO,"posture":"standing"}
var _world: WeakRef
var _shell: WeakRef
var _work := {}
# Only outstanding QUEST delivery. One physical crossing may run at a time.
var _quest_answers := {}
var _residency := 0
var _frame := 0
var _outside_initialized := false
var _factory := Callable()
var observer := Callable() # Optional, no retained samples or callbacks per trip.
signal finished(result: Dictionary)

func _init(world: RefCounted) -> void: _world = weakref(world)
func world() -> RefCounted: return _world.get_ref()
func core() -> RefCounted: return world()._core.get_ref()
func shell() -> RefCounted: return _shell.get_ref()
func bind(controller: RefCounted, factory := Callable()) -> bool:
	if busy() or controller.core.world != world(): return false
	_shell = weakref(controller)
	_factory = factory
	return true

func busy() -> bool: return not _work.is_empty()
func phase() -> String: return _work.get("phase","idle")
func current(ticket: Dictionary) -> bool:
	return _work.get("ticket") == ticket and core().crossing_current(ticket) and _work.lease.content == core().actors.definitions.content_ticket() and _work.lease.frame == _frame and _work.get("committed_frame",_work.lease.spatial) == world().spatial.generation() and _work.lease.assignment == _residency and _permitted()
func _permitted() -> bool:
	var state: Dictionary = world()._state
	return not state.is_empty() and state.access.permitted and state.access.barriers.is_empty() and state.claims.is_empty() and state.ownership.claims.is_empty()
func activating(ticket: Dictionary) -> bool:
	return phase() in ["activating","visit","releasing"] and current(ticket)
func publishing_visit(ticket: Dictionary) -> bool:
	return phase() == "visit" and current(ticket)
func owns_layout(layout: Dictionary) -> bool:
	return _work.get("layout") == layout and current(_work.ticket)
func _mark(stage: String) -> void:
	if observer.is_valid(): observer.call(stage,Time.get_ticks_usec())

func request(owner: Object, target: Dictionary) -> Dictionary:
	var c := core()
	if busy() or owner != c.interactions or _shell == null or not owner.crossing_ready() or not target.has_all(["site","id","session","ticket","hit"]): return {"ok":false}
	var building: bool = target.get("category") in ["entrance","building_exit"]
	var intent := "enter" if world().outdoors() else "exit"
	var selected: Dictionary
	if building:
		if owner.mode not in ["grab","talk"] or owner.target().get("target") != target or not Buildings.settled(world()): return {"ok":false}
		selected = Buildings.select(world(),target)
		if not selected.ok: return {"ok":false}
	else:
		if not target.has("version") or not owner.passage_current(target): return {"ok":false}
		selected = world().routes().resolve(target.site,target.id,intent)
		if not selected.ok or selected.route.version != target.version: return {"ok":false}
		if selected.route.get("automatic_dungeon",false):
			var generated: Dictionary = selected.route
			if intent == "enter":
				if not target.has("area") or generated.home_site != world()._state.location: return {"ok":false}
			else:
				if target.site != world()._state.location or world()._state.traversal.doorway != target.id: return {"ok":false}
				var host: Dictionary = world().routes().home(generated)
				if not host.ok: return {"ok":false}
				var id: String = target.site+"/"+generated.entrance.placement
				var area: Dictionary = world()._assembly().registry.point_query(Routes.DOMAIN,{"op":"area","host":generated.exterior,"id":id})
				if not area.ok or not area.get("portals",[]).has(generated.entrance) or not area.area.has("bounds"): return {"ok":false}
				selected.street = {"id":id,"portal":generated,"version":area.area.version,"point":area.area.bounds.get_center()}
				selected.host = host.route
		elif target.site != world()._state.location: return {"ok":false}
	if selected.source != world()._state.layout or not world().piles.can_retire(): return {"ok":false}
	var route: Dictionary = selected.route
	var refused := {"ok":false,"reason":route.blocked}
	if not world().spatial.current(c.placement) or not _permitted() or not shell().ground.retry_activity().ok or not _settled(target.session): return refused
	var ticket: Dictionary = c.admit_crossing(self,target.session)
	if ticket.is_empty(): return refused
	_residency += 1
	var lease := {"ticket":ticket,"assignment":_residency,"frame":_frame,"spatial":world().spatial.generation(),"conversion":Routes.FRAME,"content":c.actors.definitions.content_ticket(),"version":route.version}
	var request_data := {"id":ticket.id,"requester":"world-arrival","session":ticket.scope,"core_ticket":ticket,
		"content_ticket":lease.content,"preparation":"world-arrival-v1","layout":selected.destination,
		"arrival":{"kind":"doorway","route":route.arrival,"doorway":route.doorway}}
	if intent == "exit": request_data.area = {"kind":"exterior"}
	elif building: request_data.area = Buildings.room(route.child,route.site)
	var provider: RefCounted = _factory.call() if _factory.is_valid() else Local.new()
	_work = {"ticket":ticket,"phase":"black","intent":intent,"target":target.duplicate(true),"route":route,
		"revision":world().interaction_revision(),"lease":lease,"request":request_data,"provider":provider,
		"source_pose":c.placement.frame_position(),"source_serial":c.placement.placement_serial(),
		"kind":"exterior" if intent == "exit" else ("building" if building else "dungeon"),
		"building":building,"marker":target.id if building else route.arrival,"offset":Vector3.ZERO}
	_work.anchor = selected.get("host",route)
	if selected.has("host"):
		request_data.arrival = {"kind":"doorway","route":selected.host.arrival,"doorway":selected.host.doorway}
	if selected.has("street"): _work.street = selected.street
	if selected.has("policy"): _work.policy = selected.policy
	_mark("accepted")
	var greeting := ""
	if _work.has("policy") and _work.policy.access.quality_text > 0:
		greeting = preload("res://scripts/ui/shop_greeting.gd").quality(shell(),int(_work.policy.access.quality_text))
	if not greeting.is_empty():
		_work.phase = "greeting"
		shell().show_greeting(ticket,greeting)
	else:
		shell().begin_crossing()
		_prepare.call_deferred(lease)
	return {"ok":true,"kind":"pending","ticket":ticket.duplicate()}

func proceed(ticket: Dictionary) -> void:
	if phase() != "greeting" or _work.ticket != ticket: return
	shell().cover_greeting()
	if not current(ticket) or not _source_current() or not Buildings.select(world(),_work.target).ok: return _fail("Source access changed during the greeting.")
	_work.phase = "black"
	_prepare.call_deferred(_work.lease)

## Synchronous transfer within one live dungeon. No change to visit, region,
## outstanding crossing or exterior return gate. MOVE validates the capsule.
var _teleporter := {}
func dungeon_teleport(owner: Node, op: Dictionary) -> Dictionary:
	var c := core()
	var w := world()
	if busy() or not _teleporter.is_empty() or not _permitted() or not w.playable(w._scope) or owner != c.placement.assembly.mechanism_owner() or not owner.script_current(op) or op.kind != 14:
		return {"ok":false,"reason":"Stale dungeon teleport."}
	if not shell().ground.retry_activity().ok: return {"ok":false,"reason":"Movement settlement required."}
	var gate: int = c.gates.acquire("dungeon-teleport",w._scope,["simulation","input","save"])
	if gate == 0: return {"ok":false,"reason":"Placement gate unavailable."}
	var pose: Transform3D = op.destination
	var forward := -pose.basis.z
	_teleporter = {"layout":w._state.layout,"position":[pose.origin.x,pose.origin.y,pose.origin.z],
		"facing":{"version":1,"yaw":rad_to_deg(atan2(forward.x,-forward.z)),"pitch":0.0}}
	var result: Dictionary = c.placement.dungeon_arrival(self,_teleporter,owner.ticket)
	_teleporter = {}
	c.gates.release(gate,"dungeon-teleport")
	return result

func teleport_current(anchor: Dictionary) -> bool:
	return not _teleporter.is_empty() and _teleporter == anchor

## Only the current composed route owner can request a local teleport.
## Positions are authored layout metres. General routes resolve from locked
## DATA, never caller-supplied markers. No-hint selects the declared default.
func teleport(owner: Object, request_data: Dictionary, access: Callable) -> Dictionary:
	var w := world()
	var denied := {"ok":false,"reason":"Current route authority and exterior required."}
	if busy() or owner != core().provider or not access.is_valid() or not w.outdoors() or not w.spatial.current(core().placement): return denied
	if request_data.size() != 5 or request_data.get("session") != w._scope or request_data.get("layout") != w._state.layout or request_data.get("generation") != w.spatial.generation(): return denied
	var targets := []
	var intent: Variant = request_data.get("intent")
	var site := ""
	if intent == "general" and request_data.get("site") is String:
		site = request_data.site
		var result: Dictionary = w.residency.site(site)
		if not result.ok: return result
		for marker: Dictionary in result.area.markers:
			targets.append({"layout":w._state.layout,"position":marker.position,"marker":marker.id,
				"bounds":Areas.box(result.area),"street":result.area.kind == "settlement",
				"facing":{"version":1,"yaw":marker.yaw,"pitch":0.0}})
	elif intent == "coordinate" and request_data.get("point") is Dictionary:
		var point: Dictionary = request_data.point
		if point.size() != 2 or not preload("res://scripts/save/native_context.gd").finite_vector(point.get("position"),Frame.MAX_LOCAL_METRES): return denied
		if not (point.get("yaw") is float or point.get("yaw") is int) or not is_finite(float(point.yaw)) or absf(point.yaw) > 180: return denied
		targets.append({"layout":w._state.layout,"position":point.position.duplicate(),"marker":"",
			"facing":{"version":1,"yaw":point.yaw,"pitch":0.0}})
	else: return denied
	return _local_request(intent,targets,access,site)

## A quote binds only published approach facts. No terrain or streets are
## instantiated until TIME owns a paid trip and requests the selected site.
func travel_plan(site: String, pixel: Array) -> Dictionary:
	var w := world()
	var refused := {"ok":false,"reason":"approach"}
	if _shell==null or busy() or not w.outdoors() or not _permitted() or not w.playable(w._scope) or w.residency.waiting(): return refused
	if not _settled(w._scope,true) or not Buildings.settled(w) or core().placement.air.airborne: return {"ok":false,"reason":"movement"}
	var route: Dictionary = w.spatial._route
	# The exterior host has a real, paired entrance anchor, not an RMB
	# settlement. Use its checked outside offset in the original layout.
	if route.get("site")==site and route.has("doorway"):
		var door: Dictionary = w._assembly().traversal_binding(w._ticket,route.doorway)
		if not door.get("ok",false) or door.get("route",{}).get("version")!=route.version: return refused
		var at: Vector3 = door.layout_position+Frame.vector(route.outside_offset)
		if Routes.exterior_point(route,at).get("pixel")!=pixel: return refused
		var yaw := rad_to_deg(atan2(door.normal.x,-door.normal.z))
		return {"ok":true,"site":site,"version":route.version,"targets":[{
			"layout":w._state.layout,"position":[at.x,at.y,at.z],"marker":route.doorway,
			"travel_pixel":pixel,"town":"","street":false,"bounds":AABB(at-Vector3.ONE,Vector3.ONE*2),
			"threshold":{"position":door.layout_position,"normal":door.normal,"points":door.points},
			"facing":{"version":1,"yaw":yaw,"pitch":0.0}}]}
	return _general_targets(site,pixel)

func _general_targets(site: String, pixel: Array) -> Dictionary:
	var w := world()
	var refused := {"ok":false,"reason":"approach"}
	var read: Dictionary = w.residency.site(site)
	if not read.ok or not read.area.has("markers"): return refused
	var a: Dictionary = read.area
	var targets := []
	for marker: Dictionary in a.markers:
		var point := Frame.vector(marker.position)
		var projected := Routes.exterior_point(w.spatial._route,point)
		if not projected.ok or projected.pixel!=pixel or not Frame.origin_bounded(point): continue
		# General teleportation can use an approach beyond the town's edge.
		# A travel promise to arrive in town requires its actual footprint.
		if a.kind=="settlement":
			var bounds: Array = a.footprint.bounds
			if point.x<bounds[0] or point.x>=bounds[2] or point.z<bounds[1] or point.z>=bounds[3]: continue
		targets.append({"layout":w._state.layout,"position":marker.position.duplicate(),"marker":marker.id,
			"bounds":Areas.box(a),"travel_pixel":pixel,"town":site if a.has("footprint") else "","street":a.kind=="settlement",
			"facing":{"version":1,"yaw":marker.yaw,"pitch":0.0}})
	if targets.is_empty(): return refused
	return {"ok":true,"site":site,"version":a.version,"targets":targets}

## A living interruption keeps its subcell approach along the route. Use
## the reached cell, without a destination town or general marker fallback.
func interrupted_plan(pixel: Vector2i, origin: Dictionary) -> Dictionary:
	var w := world()
	var r: Dictionary = w.spatial._route
	var saved := {"frame":Routes.FRAME,"pixel":[pixel.x,pixel.y],"offset":origin.offset,"height":0}
	var shift := Vector3((r.pixel[0]-pixel.x)*Routes.PIXEL_METRES,0,(r.pixel[1]-pixel.y)*Routes.PIXEL_METRES)
	var local := Routes.unproject(r,saved,shift)
	if not local.ok: return local
	var p: Vector3 = local.position-shift
	return {"ok":true,"site":"","targets":[{"layout":w._state.layout,"position":[p.x,0.91,p.z],
		"marker":"","travel_pixel":saved.pixel,"town":"","street":true,"bounds":AABB(p-Vector3(2,64,2),Vector3(4,128,4)),
		"facing":{"version":1,"yaw":0,"pitch":0.0}}]}

func matches_landing(anchor: Dictionary, position: Vector3) -> bool:
	var w := world()
	if _work.get("intent") not in ["travel","scripted"] or not placing(_work.ticket,anchor): return false
	# The original frame is provisional during land(). Check the exact
	# source lease and route grant again before accepting any correction.
	if _work.intent=="scripted" and (w.interaction_revision()!=_work.revision or not _work.access.call(_work.ticket,_work.site,anchor.marker)): return false
	var offset: Vector3 = w.spatial.translation
	var point := Routes.travel(w.spatial._route,position,"exterior",offset)
	if not point.ok or point.pixel!=anchor.travel_pixel: return false
	var m: Dictionary = w.residency.membership(position,offset,point)
	return m.ok and (anchor.town.is_empty() or anchor.town in m.towns)

func scripted(provider: Object, op: Dictionary) -> Dictionary:
	var c := core()
	var w := world()
	if provider!=c.provider or c.quests._operation!=op or not c.quests._busy or not c.quests.transport._bound(op): return {}
	if _quest_answers.has(op.id): return quest_result(c.quests,op)
	if busy() or not _settled(w._scope,true) or not Buildings.settled(w) or c.placement.air.airborne:
		return _answer(op,{},"refused")
	var plan := _general_targets(op.site,op.pixel)
	if not plan.ok or not plan.targets.all(func(target):return target.town==op.site and target.street):
		return _answer(op,{},"refused")
	if op.markers=="general-reverse": plan.targets.reverse()
	elif op.markers!="general": return {}
	var response := _local_request("scripted",plan.targets,c.quests.transport.permitted.bind(op),op.site,"",op)
	if response.get("kind")=="pending":
		return {"id":op.id,"session":op.session,"kind":"pending","ticket":response.ticket}
	if _quest_answers.has(op.id): return quest_result(c.quests,op)
	if not response.has("ticket") and not busy() and c.quests.transport._bound(op):
		return _answer(op,{},"rejected")
	return {}

func _answer(op: Dictionary,ticket: Dictionary,kind: String) -> Dictionary:
	var reply := {"id":op.id,"session":op.session,"ticket":ticket.duplicate(),"kind":kind}
	_quest_answers[op.id] = {"request":op.duplicate(true),"reply":reply}
	return reply.duplicate(true)

# Validate the original ticket while both participants are live. Only the
# logical request and committed decision survive the crossing.
func restore_quest_answers(owner: Object,packet: Dictionary,answers: Dictionary) -> bool:
	var c := core()
	if owner!=c.quests.persistence or packet.phase!="link" or not c.reconstruction.participant_current(owner,packet) or not _quest_answers.is_empty(): return false
	for id in answers:
		var row: Dictionary = answers[id]
		var q: RefCounted = c.quests._instances.get(row.request.instance)
		if q==null or q.state.transfer.request!=row.request: return false
		# Completed decision only. No crossing ticket, dispatch or arrival.
		var request: Dictionary = q.state.transfer.request
		request.session = packet.ticket.scope
		request.content = packet.content
		q.state.transfer.ticket = {}
		_answer(request,{},row.result)
	return true

func native_answers() -> Dictionary:
	var rows := {}
	for id in _quest_answers:
		var op: Dictionary = _quest_answers[id].request
		var r: RefCounted = core().quests
		var answer := quest_result(r,op)
		if answer.is_empty() or answer.ticket!=r._instances[op.instance].state.transfer.ticket: return {"ok":false}
		rows[id] = {"request":op,"result":answer.kind}
	return {"ok":true,"rows":rows}

func quest_result(owner: Object, op: Dictionary) -> Dictionary:
	if owner!=core().quests or not owner.transport._bound(op): return {}
	var record: Dictionary = _quest_answers.get(op.id,{})
	if record.get("request")!=op: return {}
	return record.reply.duplicate(true)

func consume_quest(owner: Object, op: Dictionary, reply: Dictionary) -> bool:
	if reply.is_empty() or quest_result(owner,op)!=reply or not owner._busy: return false
	return _quest_answers.erase(op.id)

func land_trip(owner: Object, id: String) -> Dictionary:
	var w := world()
	if owner!=core().travel or not owner.placing(w._scope,id): return {"ok":false}
	if busy():
		if _work.get("trip")!=id: return {"ok":false}
		return _advance_local(_work.ticket)
	var plan: Dictionary = owner.landing(self,id)
	if not plan.get("ok",false): return plan
	return _local_request("travel",plan.targets,Callable(),plan.site,id)

func recall(owner: Object, anchor: Dictionary) -> Dictionary:
	var c := core()
	if owner != c.recall or not c.recall.arrival_current(anchor) or anchor.layout != world()._state.layout: return {"ok":false}
	# Legacy unmapped rooms still use their qualified MOVE-only placement.
	if not world().spatial.active(): return c.placement.recall_arrival(owner,anchor)
	return _local_request("recall",[anchor.duplicate(true)],Callable(),"")

func _local_request(intent: String, targets: Array, access: Callable, site: String, trip := "", quest := {}) -> Dictionary:
	var c := core()
	var w := world()
	var refused := {"ok":false,"reason":"Arrival source unavailable."}
	if busy() or _shell == null or targets.is_empty() or not w.piles.can_retire() or not _permitted() or w.residency.waiting() or not w.spatial.current(c.placement): return refused
	if not shell().ground.retry_activity().ok or not shell().ground.crossing_ready(w._scope) or not c.interactions.crossing_ready(): return refused
	if not c.archery.crossing_ready() or not c.casting.frame_ready() or not c.player_combat.native_capture().ok: return refused
	var ticket: Dictionary = c.admit_crossing(self,w._scope,targets[0] if intent == "recall" else {},trip)
	if ticket.is_empty(): return refused
	_residency += 1
	var lease := {"ticket":ticket,"assignment":_residency,"spatial":w.spatial.generation(),"frame":_frame,"content":c.actors.definitions.content_ticket()}
	_work = {"ticket":ticket,"lease":lease,"phase":"preparing","intent":intent,"targets":targets,"index":0,"access":access,"site":site,
		"source_pose":c.placement.frame_position(),"source_serial":c.placement.placement_serial(),"revision":w.interaction_revision(),
		"deadline_ms":Time.get_ticks_msec()+30000,"deferred":false}
	if intent=="travel": _work.trip = trip
	if intent=="scripted":
		_work.quest = quest
		if not c.quests.transport.bind_ticket(self,quest,ticket): return _end_local(ticket,refused)
	return _advance_local(ticket)

func _authorized(ticket: Dictionary, target: Dictionary) -> bool:
	if not current(ticket) or not _source_current() or not world().playable(ticket.scope) or world().interaction_revision() != _work.revision: return false
	if _work.intent=="travel": return core().travel.placing(ticket.scope,_work.trip)
	if _work.intent == "recall": return core().recall.arrival_current(target)
	var access: Callable = _work.access
	if not access.is_valid(): return false
	var allowed: Variant = access.call(ticket.duplicate(),_work.site,target.marker)
	return allowed is bool and allowed and current(ticket) and _source_current() and world().playable(ticket.scope) and world().interaction_revision() == _work.revision

func placing(ticket: Dictionary, target: Dictionary) -> bool:
	return phase() == "placing" and current(ticket) and _work.targets[_work.index] == target and _source_current()

func placement_cause() -> String:
	return _work.intent if phase() == "placing" else "placement"

func _detach_retry() -> void:
	if not _work.has("retry"): return
	var tick: Signal = shell().host.get_tree().physics_frame
	if tick.is_connected(_work.retry): tick.disconnect(_work.retry)
	_work.erase("retry")

func _advance_local(ticket: Dictionary) -> Dictionary:
	if _work.get("ticket") != ticket: return {"ok":false,"reason":"Obsolete assignment."}
	_detach_retry()
	var w := world()
	var c := core()
	while _work.get("ticket") == ticket:
		var target: Dictionary = _work.targets[_work.index]
		if Time.get_ticks_msec() >= _work.deadline_ms: return _end_local(ticket,{"ok":false,"reason":"Destination preparation timed out."})
		if not _authorized(ticket,target): return _end_local(ticket,{"ok":false,"reason":"Destination access revoked.","denied":true})
		var point := Frame.vector(target.position)
		var projected := Routes.exterior_point(w.spatial._route,point) if _work.intent in ["travel","scripted"] else Routes.travel(w.spatial._route,point,w._state.area.kind)
		if not projected.ok: return _end_local(ticket,{"ok":false,"reason":"Outside the supported destination."})
		var status: Dictionary = w.residency.destination(point,4.0,ticket)
		if _work.get("ticket") != ticket: return {"ok":false,"reason":"Superseded."}
		if not status.ok: return _end_local(ticket,status)
		if status.pending:
			if _work.intent=="travel": return {"ok":true,"kind":"pending","ticket":ticket.duplicate()}
			if not _work.deferred:
				_work.deferred = true
				shell().begin_crossing()
			_work.retry = _advance_local.bind(ticket)
			shell().host.get_tree().physics_frame.connect(_work.retry,CONNECT_ONE_SHOT)
			return {"ok":true,"kind":"pending","ticket":ticket.duplicate()}
		if Time.get_ticks_msec() >= _work.deadline_ms or not _authorized(ticket,target) or not w.residency.ready(point,4.0): return _end_local(ticket,{"ok":false,"reason":"Access or coverage changed."})
		if target.get("street",false):
			var fit: Dictionary = w.residency.approach_height(point,ticket)
			if not fit.ok: return _end_local(ticket,fit)
			target.position[1] += fit.height
			var limits: AABB = target.bounds.grow(Areas.Streets.TILE)
			limits.position.y += fit.height
			target.bounds = limits
		_work.phase = "placing"
		if _work.intent=="travel": _mark("travel_collision")
		var result: Dictionary
		if _work.intent in ["travel","scripted"]: result = w.spatial.land(self,ticket,target)
		elif _work.intent == "recall": result = c.placement.recall_arrival(c.recall,target)
		else: result = c.placement.local_arrival(self,ticket,target)
		if _work.get("ticket") != ticket: return {"ok":false,"reason":"Arrival scope retired."}
		if result.ok:
			if _work.intent=="travel": _mark("travel_pose")
			result.site = _work.site
			result.marker = target.get("marker",target.get("id",""))
			result.backup = _work.index
			return _end_local(ticket,result)
		if not result.get("unplaceable",false) or _work.intent not in ["general","travel","scripted"] or _work.index+1 >= _work.targets.size(): return _end_local(ticket,result)
		_work.index += 1
		_work.phase = "preparing"
	return {"ok":false,"reason":"Obsolete assignment."}

func _end_local(ticket: Dictionary, result: Dictionary) -> Dictionary:
	if _work.get("ticket") != ticket: return {"ok":false,"reason":"Obsolete arrival."}
	_detach_retry()
	result = result.duplicate(true)
	result.ticket = ticket.duplicate()
	result.intent = _work.intent
	# A still-registered floor alone cannot qualify a lost source occurrence.
	if not world().playable(ticket.scope) or (not result.ok and not _source_current()):
		if not _work.deferred: shell().begin_crossing()
		_recovery("Local placement or source lost.")
		return {"ok":false,"reason":"Arrival recovery required."}
	if result.intent=="scripted" and result.ok:
		if result.site not in world().spatial._view.towns or not shell().quest_arrival(ticket) or not world().playable(ticket.scope):
			if not _work.deferred: shell().begin_crossing()
			_recovery("Scripted arrival could not publish the destination.")
			return {"ok":false,"recovery":true,"ticket":ticket}
	_work.phase = "releasing"
	world().residency.end_arrival(ticket,result.ok)
	if result.intent=="scripted":
		var ordinary: bool = result.get("denied",false) or result.get("unplaceable",false) or result.get("reason")=="cancelled"
		_answer(_work.quest,ticket,"committed" if result.ok else ("refused" if ordinary else "rejected"))
		core().quests.transport.completed(self,_work.quest,ticket)
	var deferred: bool = _work.deferred
	if deferred: shell().end_crossing("")
	var anchor: Dictionary = _work.targets[0] if result.intent == "recall" else {}
	_work = {}
	if not anchor.is_empty(): result = core().recall.arrived(self,anchor,result,deferred)
	core().finish_crossing(self,ticket)
	finished.emit(result.duplicate(true))
	return result

func _settled(scope: String, preview := false) -> bool:
	var c := core()
	var ground: RefCounted = shell().ground
	var ready: bool = ground.travel_preview_ready(scope) if preview else ground.crossing_ready(scope)
	return ready and c.interactions.crossing_ready() and c.archery.crossing_ready() and c.casting.crossing_ready() and c.player_combat.native_capture().ok and not c.rest.pending()

func _prepare(lease: Dictionary) -> void:
	if _work.get("lease") != lease: return
	# Black must be drawn before expensive preparation. No gameplay clocks run.
	var tree: SceneTree = shell().host.get_tree()
	await tree.process_frame
	if _work.get("lease") != lease: return
	await tree.process_frame
	if _work.get("lease") != lease: return
	if not current(lease.ticket): return _fail("Arrival scope changed.")
	_work.phase = "preparing"
	var checked: Dictionary = {"ok":Buildings.settled(world())} if _work.building else world().visit.preflight(lease.ticket,_work.kind)
	if not checked.ok: return _fail(checked.get("reason","Source has unresolved obligations."))
	if _work.get("lease") != lease: return
	_mark("prepare")
	if _work.get("lease") != lease: return
	# Even a provider which never completes cannot strand simulation. End
	# the callback with this assignment, including on immediate completion.
	_work.deadline = Timer.new()
	_work.deadline.one_shot = true
	_work.deadline.ignore_time_scale = true
	shell().host.add_child(_work.deadline)
	_work.deadline.start(30.0)
	_work.deadline_ms = Time.get_ticks_msec()+30000
	_work.deadline.timeout.connect(_timeout.bind(lease),CONNECT_ONE_SHOT)
	_work.provider.begin(world()._assembly(),lease.duplicate(true),_work.request.duplicate(true),complete)

func _timeout(lease: Dictionary) -> void:
	if phase() in ["preparing","checking"] and _work.lease == lease: _fail("Destination preparation timed out.")

func _stop_deadline() -> void:
	var timer: Timer = _work.get("deadline")
	if timer != null:
		timer.stop()
		timer.queue_free()
	_work.erase("deadline")

## A stale completion cannot even release the active operation's provider.
func complete(lease: Dictionary, ready: Dictionary) -> void:
	if phase() != "preparing" or lease != _work.lease: return
	var ticket: Dictionary = lease.ticket
	if not current(ticket) or ready.get("ok") != true or ready.get("collision_ready") != true or ready.get("frame") != Frame.FRAME or not ready.get("ticket") is Dictionary or ready.ticket.get("request") != _work.request:
		return _fail(ready.reason if ready.get("reason") is String else "Matching destination collision unavailable.")
	_work.phase = "checking"
	_work.layout = ready.ticket.duplicate(true)
	var loc: Node = world()._assembly()
	if _work.kind == "building":
		if not ready.get("binding_ready",false) or not ready.pending_door_bindings.is_empty() or not ready.pending_action_bindings.is_empty() or not ready.population.is_empty() or not ready.treasure.is_empty(): return _fail("Unresolved interior owners. Doors %s, actions %d, population %d, treasure %d." % [ready.pending_door_bindings,ready.pending_action_bindings.size(),ready.population.size(),ready.treasure.size()])
	else:
		var binding: Dictionary = loc.traversal_binding(_work.layout,_work.anchor.doorway)
		if not binding.ok or binding.route.version != _work.anchor.version: return _fail("Unmatched arrival binding.")
	_mark("collision")
	if _work.get("lease") != lease: return
	var candidate: Dictionary
	if _work.has("street"):
		# Establish the destination's own origin in its private physics space.
		_work.offset = world().spatial.delta_for(_work.street.point,world().spatial._policy)
		if not loc.prepare_offset(_work.layout,_work.offset): return _fail("Destination origin unavailable.")
		candidate = {"ok":true,"position":_work.street.point}
	else: candidate = loc.marker_candidate(_work.layout,_work.marker)
	if not candidate.get("ok",false): return _fail("Destination marker unavailable.")
	var areas := preload("res://scripts/world/exterior_residency.gd").new(world())
	_work.areas = areas
	var coverage := areas.configure(_work.layout,lease.spatial)
	if not coverage.ok: return _fail(coverage.reason)
	if _work.kind == "exterior":
		if not _work.has("street") and not _work.building and not Routes.geography(_work.route,candidate.position).ok: return _fail("Door marker outside authored floor.")
	var scenery := {}
	while true:
		if Time.get_ticks_msec() >= _work.deadline_ms: return _fail("Destination preparation timed out.")
		coverage = areas.destination(candidate.position,5.0)
		if phase() != "checking" or _work.lease != lease: return
		if not current(ticket): return _fail("Area assignment changed.")
		if not coverage.ok: return _fail(coverage.reason)
		if not coverage.pending: break
		if _work.building and _work.has("street"):
			areas.decorate_return(_work.street,candidate.position,scenery)
		await loc.get_tree().physics_frame
		if phase() != "checking" or _work.lease != lease: return
		if not current(ticket): return _fail("Area assignment changed.")
	_mark("coverage")
	if _work.get("lease") != lease: return
	if not current(ticket) or Time.get_ticks_msec() >= _work.deadline_ms: return _fail("Destination preparation timed out or changed.")
	if _work.has("street"):
		candidate = loc.marker_candidate(_work.layout,_work.marker)
		if not candidate.ok: return _fail("Unmatched live street doorway.")
	var checked: Dictionary = core().placement.validate(candidate,PHYSICAL)
	if checked.get("kind") not in ["exact","corrected"]: return _fail("Arrival clearance: "+str(checked.get("reason","missing")))
	if (_work.has("street") or _work.building) and not Routes.travel(_work.anchor,checked.position,_work.kind,_work.offset).ok: return _fail("Invalid street geography.")
	if not _work.has("street") and not _work.building and not Routes.geography(_work.route,checked.position,_work.kind).ok: return _fail("Departure from the qualified doorway.")
	var projected: Dictionary = world().spatial.prepare(_work.anchor,_work.kind,checked.position,_work.offset,areas)
	if not projected.ok: return _fail(projected.get("reason","Destination geography unavailable."))
	_work.landing = projected
	_work.placement = {"placement":checked.kind,"correction":checked.provenance.candidate,"position":checked.position,"doorway":_work.marker if _work.building else _work.route.doorway}
	_mark("placement")
	# Separate collision, resource qualification and covered construction.
	# No inactive owner may start simulation between these frames.
	await shell().host.get_tree().process_frame
	if phase() != "checking" or _work.lease != lease: return
	if not current(ticket) or Time.get_ticks_msec() >= _work.deadline_ms: return _fail("Preparation timed out or changed before owner checks.")
	_mark("owners")
	if _work.get("lease") != lease: return
	var prepared: Dictionary = {"ok":Buildings.settled(world())} if _work.building else world().visit.prepare(ticket,_work.kind,_work.layout)
	if not prepared.ok: return _fail(prepared.get("reason","Destination owners unavailable."))
	_mark("qualified")
	await shell().host.get_tree().process_frame
	if phase() != "checking" or _work.lease != lease: return
	if not current(ticket) or Time.get_ticks_msec() >= _work.deadline_ms: return _fail("Destination assignment timed out or changed.")
	var input: Dictionary = loc.layouts.location_inputs(loc.registry,_work.request.layout)
	if not input.ok or input.data.location != _work.anchor.site: return _fail("Destination changed.")
	var definition := Hash.digest(input.data)
	var access: Dictionary = world().interaction_access({"session":ticket.scope,"actor":core().player_actor,"target":_work.target})
	if not current(ticket) or not world().spatial.current(core().placement) or not access.ok or not access.allowed or _work.revision != access.revision or not _settled(ticket.scope): return _fail("Source permission or placement changed.")
	if not _source_current() or not world().playable(ticket.scope) or not areas.ready(checked.position-_work.offset): return _fail("Arrival source or coverage changed.")
	if Time.get_ticks_msec() >= _work.deadline_ms: return _fail("Destination preparation timed out.")
	_stop_deadline()
	_mark("join")
	if _work.get("lease") != lease: return
	if _work.building and (not current(ticket) or not _source_current() or _work.revision != world().interaction_revision() or not Buildings.select(world(),_work.target).ok):
		return _fail("Entrance access changed before commitment.")
	_commit(ticket,checked,definition)

func _source_current() -> bool:
	var placement: Node3D = core().placement
	return world().spatial.current(placement) and placement.frame_position() == _work.source_pose and placement.placement_serial() == _work.source_serial

func owns_residency(owner: RefCounted) -> bool:
	return phase() == "checking" and _work.get("areas") == owner and current(_work.ticket)

func street_link(layout: Dictionary, route: String) -> Dictionary:
	if not _work.has("street") or _work.marker != route or not owns_layout(layout) or phase() not in ["checking","activating"]: return {}
	return _work.areas.return_link(self,layout,_work.street)

func committed_building(outcome: Dictionary) -> Dictionary:
	if phase() != "releasing" or not _work.has("attestation") or outcome != _work.attestation or not current(_work.ticket): return {}
	var w := world()
	var t: Dictionary = _work.target
	var view: Dictionary = w.presence(outcome.session)
	if w._ticket != _work.layout or w._state.area != _work.route.child or not w.playable(outcome.session) or not view.ok or view.doorway != t.id or view.interior != [t.site,w._state.layout,t.placement,t.building,t.interior]: return {}
	var link: Dictionary = w._assembly().building_link(_work.layout,t.id)
	if link.is_empty() or link.interior.id != t.interior or link.exterior.location != t.site or link.get("entry_alias_of",t.id) != t.return_id or w._state.area.host != t.area.host: return {}
	view.host = w._state.area.host
	return view

func destination_residency() -> RefCounted: return _work.areas
func landing() -> Dictionary: return _work.landing

func _commit(ticket: Dictionary, checked: Dictionary, definition: String) -> void:
	# Only a parked, unpublished return can yield. Keep the final join synchronous.
	var loc: Node = world()._assembly()
	var c := core()
	var layout: Dictionary = _work.layout
	_work.phase = "activating"
	var live: Dictionary = loc.activate_provisional(layout)
	if not live.get("activated",false): return _fail(live.get("reason","Activation failed."))
	_work.provisional = true
	if not loc.registered(layout) or not _work.areas.recheck_space() or not _work.areas.ready(checked.position-_work.offset): return _fail("Live collision registration failed.")
	if not world().stage_boundary(self,ticket,layout,_work.route,definition): return _fail("Destination context changed.")
	var value: Dictionary = loc.marker_candidate(layout,_work.marker)
	# The activation session is part of the handoff. Reissue its proof against
	# live physics and require the same prepared landing and correction.
	var fresh: Dictionary = c.placement.validate(value,PHYSICAL)
	if fresh.get("position") != checked.position or fresh.get("forward") != checked.forward or fresh.get("policy") != checked.policy: return _fail("Prepared placement changed.")
	var placed: Dictionary = c.placement.stage_crossing(self,value,fresh)
	if not placed.get("placement_committed",false): return _fail(placed.get("reason","Placement failed."))
	_work.placed = true
	_work.phase = "visit"
	_mark("reset")
	if _work.building and (not current(ticket) or world().interaction_revision() != _work.revision+1 or not c.placement.crossing_pose_current(self,layout)):
		return _fail("Building authority or placement lost before release.")
	if _work.kind=="building":
		var staff: Dictionary = c.placed_people.recheck(layout)
		if not staff.ok: return _fail(staff.reason)
	var visit: Dictionary = Buildings.verify_destination(world(),ticket.scope) if _work.building else world().visit.publish(ticket,_work.kind,_work.route)
	while visit.get("ok",false) and visit.get("pending",false):
		_work.phase = "constructing"
		_mark("population_paused")
		if _work.get("ticket") != ticket: return
		await shell().host.get_tree().process_frame
		# Cancellation can already have restored the exterior and admitted a
		# new crossing. The old continuation must never touch that operation.
		if _work.get("ticket") != ticket or phase() != "constructing": return
		if not current(ticket) or not c.gates.safe or not c.gates.blocked("save") or c.gates.simulation() or c.gates.gameplay_input() or world().interaction_revision() != _work.revision or not _settled(ticket.scope): return _fail("Crossing changed during construction.")
		_work.phase = "visit"
		visit = world().visit.continue_return(self,ticket)
	if visit.get("recovery",false): return _recovery(visit.reason)
	if not visit.ok: return _fail(visit.get("reason","Visit failed."))
	_mark("release")
	if _work.building and (not current(ticket) or not c.placement.crossing_pose_current(self,layout)): return _fail("Building handoff changed.")
	_work.phase = "releasing"
	if not current(ticket) or not c.casting.leave_geometry(self,ticket): return _recovery("Source effects need recovery.")
	c.archery.leave_geometry(self,ticket)
	shell().local_audio.leave_geometry(ticket.scope)
	c.interactions.retire_geometry(_work.target.ticket)
	shell().ground.crossed(self,ticket)
	if not loc.finish_provisional(layout,true).ok or not c.placement.finish_crossing(self,layout,true): return _recovery("Location publication failed.")
	world().finish_boundary(self,true)
	_work.committed_frame = world().spatial.generation()
	if not _work.building: world().visit.notify_committed(ticket)
	elif _work.kind == "exterior": c.automap.depart(self,ticket.scope)
	elif _work.policy.enter:
		_work.attestation = {"status":"committed","session":ticket.scope,"operation":ticket.id,"assignment":layout.serial}
		var grant: Dictionary = world().discovery.building_arrived(self,_work.attestation)
		_work.erase("attestation")
		if not grant.ok: return _recovery("Building entry disclosure failed.")
	_release_provider(true)
	var shown: Dictionary = shell().present_arrival(ticket,_work.kind,layout)
	if not shown.ok: return _recovery(shown.get("reason","Arrival presentation failed."))
	_mark("released")
	var fade: Dictionary = _work.route.fade
	var duration: float = fade.enter if _work.intent == "enter" else (fade.exit if _outside_initialized or _work.building else fade.first)
	_outside_initialized = true
	_work.phase = "fade"
	await shell().host.get_tree().process_frame
	if _work.get("ticket") != ticket: return
	_mark("reveal")
	var revealed: bool = await shell().reveal_arrival(duration,func(): return current(ticket) and world().playable(ticket.scope))
	if _work.get("ticket") != ticket: return
	if not revealed or not current(ticket) or not world().playable(ticket.scope): return _recovery("Lost destination before control release.")
	_mark("playable")
	_finish(true,"")

func cancel(ticket: Dictionary) -> bool:
	if _work.get("ticket") != ticket or phase() not in ["greeting","black","preparing","checking","constructing"]: return false
	if _work.has("targets"):
		_end_local(ticket,{"ok":false,"reason":"cancelled"})
	else: _fail("cancelled")
	return true

func dismiss() -> bool:
	if not busy(): return false
	cancel(_work.ticket)
	return true

func invalidate(lease: Dictionary, changed_frame: bool) -> bool:
	if phase() not in ["preparing","checking","constructing"] or _work.lease != lease: return false
	if changed_frame: _frame += 1
	else: _residency += 1
	return cancel(lease.ticket)

func _context_reason(reason: String) -> String:
	if not _work.get("building",false) or reason=="cancelled": return reason
	var placement: String = _work.target.get("placement",world()._state.area.get("placement",""))
	return "%s/%s/%s [%s] %s" % [_work.target.site,placement,_work.marker,phase(),reason]

func _fail(reason: String) -> void:
	_stop_deadline()
	var loc: Node = world()._assembly()
	var ticket: Dictionary = _work.ticket
	reason = _context_reason(reason)
	_work.phase = "rollback"
	world().visit.cancel(ticket)
	if _work.get("placed",false) and not core().placement.finish_crossing(self,_work.layout,false): return _recovery(reason,"placement")
	world().finish_boundary(self,false)
	if _work.get("provisional",false) and not loc.finish_provisional(_work.layout,false).ok: return _recovery(reason,"provisional")
	_release_provider(false)
	if _work.has("areas"): _work.areas.retire()
	if world().geometry(ticket.scope).is_empty(): return _recovery(reason,"geometry")
	if not core().placement.ground_context(ticket.scope).ok: return _recovery(reason,"ground")
	if not _source_current(): return _recovery(reason,"source_pose_or_frame")
	var failure: String = world().playability_failure(ticket.scope)
	if not failure.is_empty(): return _recovery(reason,failure)
	_finish(false,reason)

func _finish(success: bool, reason: String) -> void:
	var ticket: Dictionary = _work.ticket
	var result := {"ok":success,"intent":_work.intent,"reason":reason,"ticket":ticket.duplicate()}
	if success: result.merge(_work.placement)
	var message: String = "" if success or reason == "cancelled" else _work.route.blocked
	_work = {}
	shell().end_crossing(message)
	core().finish_crossing(self,ticket)
	if not success and reason != "cancelled": core().diagnostic.emit(reason)
	finished.emit(result)

func _recovery(reason: String, rollback := "") -> void:
	if phase() == "recovery": return
	if rollback.is_empty(): reason = _context_reason(reason)
	_detach_retry()
	var result := {"ok":false,"recovery":true,"ticket":_work.ticket.duplicate(),"intent":_work.intent,"reason":reason}
	if not rollback.is_empty(): result.rollback = rollback
	_work.phase = "recovery"
	shell().crossing_recovery()
	core().diagnostic.emit(reason if rollback.is_empty() else reason+" (source rollback failed at "+rollback+")")
	finished.emit(result)

func _release_provider(committed: bool) -> void:
	var provider: RefCounted = _work.get("provider")
	if provider == null: return
	_work.erase("provider")
	provider.release(_work.lease,committed)

func return_to_title() -> void:
	if phase() != "recovery" or core().busy(): return
	var ticket: Dictionary = _work.ticket
	if not _work.has("recovery_hold"):
		# CORE retires this hold with the failing scope. A failed replacement
		# admission must never uncover or resume a partially published visit.
		_work.recovery_hold = core().gates.acquire("arrival-recovery",ticket.scope,["simulation","input","save","music"])
		core().finish_crossing(self,ticket)
	# The recovery control explicitly confirms discard. No second path
	# through an ordinary "Keep Playing" button can resume this world.
	var result: Dictionary = shell().request("return")
	if result.kind == "pending" and core().snapshot().phase == "confirmation" and core().last_intent.id == result.id:
		core().confirm(core().ticket(),true)

func restored_outside() -> void:
	if world().outdoors(): _outside_initialized = true

func retire(scope: String) -> void:
	_quest_answers.clear()
	if busy() and _work.ticket.scope == scope:
		var notify := phase() != "recovery"
		var result := {"ok":false,"ticket":_work.ticket.duplicate(),"intent":_work.intent,"reason":"retired"}
		_detach_retry()
		_stop_deadline()
		if phase() == "constructing":
			world().visit.cancel(_work.ticket)
			core().placement.finish_crossing(self,_work.layout,false)
			world().finish_boundary(self,false)
			world()._assembly().finish_provisional(_work.layout,false)
		if _work.has("areas") and world().residency != _work.areas: _work.areas.retire()
		_release_provider(false)
		core().finish_crossing(self,_work.ticket)
		shell().end_crossing("")
		_work = {}
		if notify: finished.emit(result)
	_outside_initialized = false
	_frame += 1
