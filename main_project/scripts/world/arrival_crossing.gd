extends RefCounted
## One current same-session WORLD operation. Providers can prepare collision
## immediately or defer for residency. Only the current lease can publish.
const Local = preload("res://scripts/world/local_arrival.gd")
const Routes = preload("res://scripts/world/arrival_routes.gd")
const Frame = preload("res://scripts/data/layout_geometry_frame.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const PHYSICAL := {"intent":"doorway","mode":"standing","transport":"foot","effects":[],"fall_history":{},"velocity":Vector3.ZERO,"posture":"standing"}
var _world: WeakRef
var _shell: WeakRef
var _work := {}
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
	if busy() or owner != c.interactions or _shell == null or not owner.crossing_ready() or not target.has_all(["site","id","session","version","ticket","hit"]) or not owner.passage_current(target): return {"ok":false}
	var intent := "enter" if world().outdoors() else "exit"
	var selected: Dictionary = world().routes().resolve(target.site,target.id,intent)
	if not selected.ok or selected.source != world()._state.layout or selected.route.version != target.version or target.site != world()._state.location: return {"ok":false}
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
	var provider: RefCounted = _factory.call() if _factory.is_valid() else Local.new()
	_work = {"ticket":ticket,"phase":"black","intent":intent,"target":target.duplicate(true),"route":route,
		"revision":world().interaction_revision(),"lease":lease,"request":request_data,"provider":provider,
		"kind":"exterior" if intent == "exit" else "dungeon"}
	_mark("accepted")
	shell().begin_crossing()
	_prepare.call_deferred(lease)
	return {"ok":true,"kind":"pending","ticket":ticket.duplicate()}

func _settled(scope: String) -> bool:
	var c := core()
	return shell().ground.crossing_ready(scope) and c.interactions.crossing_ready() and c.archery.crossing_ready() and c.casting.crossing_ready() and c.player_combat.native_capture().ok and not c.rest.pending()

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
	var checked: Dictionary = world().visit.preflight(lease.ticket,_work.kind)
	if not checked.ok: return _fail(checked.get("reason","Source has unresolved obligations."))
	if _work.get("lease") != lease: return
	_mark("prepare")
	# Even a provider which never completes cannot strand simulation. End
	# the callback with this assignment, including on immediate completion.
	_work.deadline = Timer.new()
	_work.deadline.one_shot = true
	_work.deadline.ignore_time_scale = true
	shell().host.add_child(_work.deadline)
	_work.deadline.start(30.0)
	_work.deadline.timeout.connect(_timeout,CONNECT_ONE_SHOT)
	_work.provider.begin(world()._assembly(),lease.duplicate(true),_work.request.duplicate(true),complete)

func _timeout() -> void:
	if phase() == "preparing": _fail("Destination preparation timed out.")

func _stop_deadline() -> void:
	var timer: Timer = _work.get("deadline")
	if timer != null and timer.timeout.is_connected(_timeout): timer.timeout.disconnect(_timeout)
	if timer != null: timer.queue_free()
	_work.erase("deadline")

## A stale completion cannot even release the active operation's provider.
func complete(lease: Dictionary, ready: Dictionary) -> void:
	if phase() != "preparing" or lease != _work.lease: return
	_stop_deadline()
	var ticket: Dictionary = lease.ticket
	if not current(ticket) or ready.get("ok") != true or ready.get("collision_ready") != true or ready.get("frame") != Frame.FRAME or not ready.get("ticket") is Dictionary or ready.ticket.get("request") != _work.request:
		return _fail(ready.reason if ready.get("reason") is String else "Matching destination collision unavailable.")
	_work.phase = "checking"
	_work.layout = ready.ticket.duplicate(true)
	var loc: Node = world()._assembly()
	var binding: Dictionary = loc.traversal_binding(_work.layout,_work.route.doorway)
	if not binding.ok or binding.route.version != lease.version: return _fail("Unmatched arrival binding.")
	_mark("collision")
	var candidate: Dictionary = loc.marker_candidate(_work.layout,_work.route.arrival)
	var checked: Dictionary = core().placement.validate(candidate,PHYSICAL)
	if checked.get("kind") not in ["exact","corrected"]: return _fail("Arrival clearance: "+str(checked.get("reason","missing")))
	var projected: Dictionary = world().spatial.prepare(_work.route,_work.kind,checked.position)
	if not projected.ok: return _fail(projected.get("reason","Destination geography unavailable."))
	_work.landing = projected
	_mark("placement")
	# Separate collision, resource qualification and covered construction.
	# No inactive owner may start simulation between these frames.
	await shell().host.get_tree().process_frame
	if phase() != "checking" or _work.lease != lease: return
	if not current(ticket): return _fail("Preparation changed before owner checks.")
	_mark("owners")
	var prepared: Dictionary = world().visit.prepare(ticket,_work.kind,_work.layout)
	if not prepared.ok: return _fail(prepared.get("reason","Destination owners unavailable."))
	_mark("qualified")
	await shell().host.get_tree().process_frame
	if phase() != "checking" or _work.lease != lease: return
	if not current(ticket): return _fail("Destination assignment changed.")
	var input: Dictionary = loc.layouts.location_inputs(loc.registry,_work.request.layout)
	if not input.ok or input.data.location != _work.route.site: return _fail("Destination changed.")
	var definition := Hash.digest(input.data)
	var access: Dictionary = world().interaction_access({"session":ticket.scope,"actor":core().player_actor,"target":_work.target})
	if not current(ticket) or not world().spatial.current(core().placement) or not access.ok or not access.allowed or _work.revision != access.revision or not _settled(ticket.scope): return _fail("Source permission or placement changed.")
	_mark("join")
	_commit(ticket,checked,definition)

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
	if not world().stage_boundary(self,ticket,layout,_work.route,definition): return _fail("Destination context changed.")
	var value: Dictionary = loc.marker_candidate(layout,_work.route.arrival)
	# The activation session is part of the handoff. Reissue its proof against
	# live physics and require the same prepared landing and correction.
	var fresh: Dictionary = c.placement.validate(value,PHYSICAL)
	if fresh.get("position") != checked.position or fresh.get("forward") != checked.forward or fresh.get("policy") != checked.policy: return _fail("Prepared placement changed.")
	var placed: Dictionary = c.placement.stage_crossing(self,value,fresh)
	if not placed.get("placement_committed",false): return _fail(placed.get("reason","Placement failed."))
	_work.placed = true
	_work.phase = "visit"
	_mark("reset")
	var visit: Dictionary = world().visit.publish(ticket,_work.kind,_work.route)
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
	_work.phase = "releasing"
	if not current(ticket) or not c.casting.leave_geometry(self,ticket): return _recovery("Source effects need recovery.")
	c.archery.leave_geometry(self,ticket)
	shell().local_audio.leave_geometry(ticket.scope)
	c.interactions.retire_geometry(_work.target.ticket)
	shell().ground.crossed(self,ticket)
	if not loc.finish_provisional(layout,true).ok or not c.placement.finish_crossing(self,layout,true): return _recovery("Location publication failed.")
	world().finish_boundary(self,true)
	_work.committed_frame = world().spatial.generation()
	world().visit.notify_committed(ticket)
	_release_provider(true)
	var shown: Dictionary = shell().present_arrival(ticket,_work.kind,layout)
	if not shown.ok: return _recovery(shown.get("reason","Arrival presentation failed."))
	_mark("released")
	var fade: Dictionary = _work.route.fade
	var duration: float = fade.enter if _work.intent == "enter" else (fade.exit if _outside_initialized else fade.first)
	_outside_initialized = true
	_work.phase = "fade"
	await shell().host.get_tree().process_frame
	if _work.get("ticket") != ticket: return
	_mark("reveal")
	await shell().reveal_arrival(duration)
	if _work.get("ticket") != ticket: return
	_mark("playable")
	_finish(true,"")

func cancel(ticket: Dictionary) -> bool:
	if _work.get("ticket") != ticket or phase() not in ["black","preparing","checking","constructing"]: return false
	_fail("cancelled")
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

func _fail(reason: String) -> void:
	_stop_deadline()
	var loc: Node = world()._assembly()
	var ticket: Dictionary = _work.ticket
	_work.phase = "rollback"
	world().visit.cancel(ticket)
	if _work.get("placed",false) and not core().placement.finish_crossing(self,_work.layout,false): return _recovery(reason)
	world().finish_boundary(self,false)
	if _work.get("provisional",false) and not loc.finish_provisional(_work.layout,false).ok: return _recovery(reason)
	_release_provider(false)
	if world().geometry(ticket.scope).is_empty() or not core().placement.ground_context(ticket.scope).ok: return _recovery(reason)
	_finish(false,reason)

func _finish(success: bool, reason: String) -> void:
	var ticket: Dictionary = _work.ticket
	var result := {"ok":success,"intent":_work.intent,"reason":reason,"ticket":ticket.duplicate()}
	var message: String = "" if success or reason == "cancelled" else _work.route.blocked
	_work = {}
	shell().end_crossing(message)
	core().finish_crossing(self,ticket)
	if not success and reason != "cancelled": core().diagnostic.emit(reason)
	finished.emit(result)

func _recovery(reason: String) -> void:
	_work.phase = "recovery"
	shell().crossing_recovery()
	core().diagnostic.emit(reason)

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
	if busy() and _work.ticket.scope == scope:
		_stop_deadline()
		if phase() == "constructing":
			world().visit.cancel(_work.ticket)
			core().placement.finish_crossing(self,_work.layout,false)
			world().finish_boundary(self,false)
			world()._assembly().finish_provisional(_work.layout,false)
		_release_provider(false)
		core().finish_crossing(self,_work.ticket)
		shell().end_crossing("")
		_work = {}
	_outside_initialized = false
	_frame += 1
