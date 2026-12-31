extends "res://tests/town_night_probe.gd"
## DEV-014. A crossing replaces the residency. Never hold the retired host.
var h: RefCounted
var visual := false
var label := ""
var began := 0
var marks := {}
var stages := []
var steps := []
var draws := []
var pictures := []
var previous := []
var first := {}
var peak_subscriptions := 0
var origin := Vector3.INF
var isolated := true
var clock := 0
var prior: Callable
var people := {"owner_us":[],"steps":0,"pairs":0,"sight":0}
var terrain := {"enabled":true}
var display := {"enabled":true}
const LIMIT := 1800

func begin(host, tag: String, capture: bool) -> void:
	h = host
	label = tag
	visual = capture
	h.lightweight_sample = true
	prior = h.core.world.crossing.observer
	h.core.world.crossing.observer = _crossing
	h.host.physics_probe = self
	h.host.coverage_probe_usec = 0
	h.core.civilians.motion.probe = people
	h.core.gates.changed.connect(_gate)
	if h.rendered: RenderingServer.frame_post_draw.connect(_draw)
	began = Time.get_ticks_usec()

func _gate() -> void:
	if marks.has("playable") and h.core.gates.gameplay_input(): stamp("control")

func _owner() -> RefCounted:
	var w: RefCounted = h.core.world
	return w.crossing._work.get("areas",w.residency)

func _crossing(stage: String, time: int) -> void:
	prior.call(stage,time)
	if stage=="accepted": clock = h.core.calendar.committed_ms(h.core.gates.session)
	stamp(stage)
	if stage=="released" and h.core.world.outdoors():
		var r := _owner()
		var coverage: RefCounted = r._window.coverage
		first = {"registered":r._jobs.size(),"patches":r._patch_scenery.keys(),"views":coverage._views.size(),
			"cells":coverage.active.size(),"decorated":terrain.get("decorated",0),"people":h.core.civilians.actors.size(),
			"weather":h.core.climate.view.weather,"season":h.core.climate.view.season}

func stamp(tag: String) -> void:
	if marks.has(tag): return
	var r := _owner()
	marks[tag] = [Time.get_ticks_usec()-began,steps.size(),draws.size(),r._jobs.size(),r.revision]

func _street(id: int, stage: String, start: int, end: int, detail: Array) -> void:
	if stages.size()<LIMIT: stages.append([id,stage,start-began,end-start,Engine.get_process_frames(),Engine.get_physics_frames(),detail])

func observe(start: int, shell: RefCounted) -> void:
	super.observe(start,shell)
	if steps.size()>=LIMIT: return
	var c: RefCounted = h.core
	var w: RefCounted = c.world
	var r := _owner()
	var window: RefCounted = r._window
	var coverage: RefCounted = window.coverage if window!=null else null
	if window!=null and window.metrics.is_empty():
		r.street_probe = _street
		window.metrics = terrain
	if coverage!=null and coverage.display.metrics.is_empty(): coverage.display.metrics = display
	if w.crossing.busy():
		isolated = isolated and c.gates.blocked("save") and not c.gates.simulation() and not c.gates.gameplay_input() and c.calendar.committed_ms(w._scope)==clock
	var pose: Vector3 = c.placement.frame_position()-w.spatial.translation
	if origin.is_finite() and c.gates.gameplay_input():
		if shell.ground.last.get("voluntary_displacement",Vector3.ZERO).length()>0.001: stamp("input")
		if Vector2(pose.x-origin.x,pose.z-origin.z).length()>0.01: stamp("moved")
	var pending: int = coverage.display._pending.size() if coverage!=null else -1
	if marks.has("control") and coverage!=null and not window.pending() and pending==0 and coverage.active.size()==9 and r._stationary.size()==9 and r._jobs.size()==9 and r.revision>=9 and not c.civilians.visuals.preparing():
		stamp("detail")
	# On a cold indoor load no street worker has been requested yet.
	var worker: RefCounted = h.shell.dungeon_assembly.street_thread
	steps.append([Time.get_ticks_usec()-began,w.crossing.phase(),Time.get_ticks_usec()-start,h.host.coverage_probe_usec,
		r._jobs.size(),r.revision,r.waiting(),window._queue.size() if window!=null else -1,
		coverage.active.size() if coverage!=null else -1,terrain.get("decorated",0),pending,
		c.civilians.actors.size(),pose,shell.view.facing,c.gates.gameplay_input(),worker.count() if worker!=null else 0])

func _draw() -> void:
	if draws.size()>=LIMIT: return
	var now := Time.get_ticks_usec()
	var cover: ColorRect = h.shell._arrival_cover
	var alpha := cover.color.a if is_instance_valid(cover) else 0.0
	var w: RefCounted = h.core.world
	var r := _owner()
	var view: RID = h.shell.view_camera.get_viewport().get_viewport_rid()
	draws.append([now-began,now-last if last else 0,ticks,host_us,steps.size(),alpha,r.revision,
		terrain.get("decorated",0),Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED),Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW),
		RenderingServer.viewport_get_render_info(view,RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)])
	last = now
	ticks = 0
	host_us = 0
	if alpha==1.0: stamp("black")
	if visual:
		peak_subscriptions = maxi(peak_subscriptions,h.core.climate.lamps_changed.get_connections().size())
	# The first fractional fade step can still round to opaque black.
	# Keep timing free of readbacks. Check the actual screen in visual runs.
	if not marks.has("released") or roundi(alpha*255)==255: return
	var picture := ""
	if not marks.has("exposed"): picture = "exposed"
	elif alpha<=0.5 and not marks.has("mid"): picture = "mid"
	elif alpha==0.0 and not marks.has("full"): picture = "full"
	if not picture.is_empty(): stamp(picture)
	if not visual: return
	if picture=="exposed":
		first.anchors = anchors(r._patch_scenery,w.spatial.translation)
		first.subscriptions = h.core.climate.lamps_changed.get_connections().size()
	var state := []
	for key in r._jobs:
		if r._jobs[key].phase=="ready": state.append(key)
	var cells := []
	for surface in r._window.coverage.active.values():
		if is_instance_valid(surface.scenery): cells.append(surface.pixel)
	if picture.is_empty() and previous!=[state,cells]: picture = "change-"+str(draws.size())
	if not picture.is_empty() and pictures.size()<36:
		previous = [state,cells]
		pictures.append([picture,draws.size(),alpha,state,cells])
		var image: Image = h.shell.view_camera.get_viewport().get_texture().get_image()
		h.check("world "+picture,OK,image.save_png(h.sandbox.path_join(label+"-"+picture+".png")))
		if picture in ["exposed","mid","full"]: h._read_frame(label+"-screen-"+picture)
		if picture=="exposed":
			var screen: Image = h.host.get_viewport().get_texture().get_image()
			h.check(label+" visible sky through cover",true,screen.get_pixel(100,100).v>0.0)

static func anchors(roots: Dictionary, translation: Vector3) -> Dictionary:
	var result := {}
	for root: Node3D in roots.values():
		for group: Dictionary in root.get_meta("exterior_art").scenery:
			for plant in group.items:
				result[plant.id] = [group.view.to_global(plant.anchor)-translation,group.view._instances[plant.id].profile]
	return result

func finish() -> Dictionary:
	if h.rendered: RenderingServer.frame_post_draw.disconnect(_draw)
	h.core.gates.changed.disconnect(_gate)
	h.core.world.crossing.observer = prior
	h.host.physics_probe = null
	h.host.coverage_probe_usec = -1
	h.core.civilians.motion.probe = {}
	h.lightweight_sample = false
	var r := _owner()
	r.street_probe = Callable()
	if r._window!=null:
		r._window.metrics = {}
		if r._window.coverage!=null: r._window.coverage.display.metrics = {}
	h.check(label+" bounded and isolated",true,isolated and maxi(steps.size(),maxi(draws.size(),stages.size()))<LIMIT)
	if visual:
		first.peak_subscriptions = peak_subscriptions
		h.check(label+" no duplicate subscriptions",37,peak_subscriptions)
	h = null
	return {"marks":marks,"ticks":steps,"draws":draws,"stages":stages,"terrain":terrain,"display":display,"people":people,"pictures":pictures,"first":first}
