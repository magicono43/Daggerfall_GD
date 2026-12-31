extends "res://tests/town_night_probe.gd"
## Short DEV-014 windows. Record one row per physics step (including catch-up)
## and per post-draw (including zero ticks). No readback or disk access here.
const LIMIT := 2400
var name := ""
var began := 0
var marks := {}
var steps := []
var draws := []
var jobs := []
var stages := []
var compact_streets := 0

func _compact(prepared: Dictionary) -> bool:
	if prepared.is_empty() or prepared.block.definition.has("subrecords"): return false
	var exits := {}
	for link: Dictionary in prepared.unit.doorways.links:
		if link.has("exit"): exits[link.exit.record] = true
	for row: Dictionary in prepared.block.definition.records:
		if row.record_context!="exterior" and not exits.has(row.id): return false
	for model: Dictionary in prepared.models.values():
		if model.has("projection") or model.resource.has("value"): return false
		for plane: Dictionary in model.resource.street_doors.planes:
			if not preload("res://scripts/loc/street_preparation.gd").is_door_plane(plane): return false
	return true

func street(id: int, stage: String, start: int, end: int, detail: Array) -> void:
	if stages.size()>=LIMIT:
		dropped = true
		return
	if stage=="area":
		for job: Dictionary in harness.core.world.residency._jobs.values():
			if job.lease.assignment==id and _compact(job.unit.prepared): compact_streets += 1
	stages.append([id,stage,start-began,end-start,Engine.get_process_frames(),Engine.get_physics_frames(),detail])
var changes := []
var previous := {}
var assignment := -1
var dropped := false
var before := ""
var harness: RefCounted
var view: RID
var actors := {"owner_us":[],"steps":0,"pairs":0,"sight":0}
var start_pose := Vector3.INF
var submissions := {"frames":0,"positions":0,"visibility":0,"transforms":0}
var applied := 0
var phase_counts := {}
var prior_observer: Callable

func _crossing(stage: String, _usec: int) -> void:
	stamp(stage)

func begin(h, label: String) -> void:
	harness = h
	name = label
	var w: RefCounted = h.core.world
	before = h.core.travel.phase()
	prior_observer = w.crossing.observer
	w.crossing.observer = _crossing
	w.residency.street_probe = street
	var window: RefCounted = w.residency._window
	window.metrics = {"enabled":true}
	window.coverage.display.metrics = {"enabled":true}
	h.core.civilians.motion.probe = actors
	h.host.physics_probe = self
	h.host.coverage_probe_usec = 0
	h.core.calendar.committed.connect(_calendar)
	h.core.gates.changed.connect(_release)
	if h.rendered:
		view = h.shell.view_camera.get_viewport().get_viewport_rid()
		RenderingServer.frame_post_draw.connect(_draw)
	began = Time.get_ticks_usec()

func finish(h) -> Dictionary:
	if h.rendered: RenderingServer.frame_post_draw.disconnect(_draw)
	h.core.gates.changed.disconnect(_release)
	h.core.calendar.committed.disconnect(_calendar)
	h.core.world.crossing.observer = prior_observer
	h.core.world.residency.street_probe = Callable()
	h.host.physics_probe = null
	h.host.coverage_probe_usec = -1
	h.core.civilians.motion.probe = {}
	var window: RefCounted = h.core.world.residency._window
	watch_boards([])
	var report := {"compact_streets":compact_streets,"stages":stages,"main":OS.get_main_thread_id(),"submissions":submissions,"marks":marks,"ticks":steps,"draws":draws,"jobs":jobs,"claims":changes,
		"terrain":window.metrics,"display":window.coverage.display.metrics,"people":actors,"phases":phase_counts}
	window.metrics = {}
	window.coverage.display.metrics = {}
	harness = null
	h.check("complete bounded window "+name,true,not dropped)
	return report

func _calendar(e: Dictionary) -> void:
	applied += 1

func _release() -> void:
	if marks.has("finished") and harness.core.gates.gameplay_input(): stamp("release")

func stamp(label: String) -> void:
	if marks.has(label): return
	var r: RefCounted = harness.core.world.residency
	var window: RefCounted = r._window
	marks[label] = [Time.get_ticks_usec()-began,Engine.get_physics_frames(),Engine.get_frames_drawn(),
		r._jobs.size(),r._stationary.size(),r.revision,window._queue.size(),window.coverage._decorations.size(),
		window.coverage.display._pending.size(),window.coverage.active.size(),r.waiting()]

func _work(r, window) -> void:
	var state := {}
	for id: String in r._jobs:
		var job: Dictionary = r._jobs[id]
		state[id] = [job.lease.assignment,job.phase,r._stationary.get(id)]
	if state!=previous:
		previous = state
		jobs.append([steps.size(),state,r._stationary.duplicate()])
	if assignment!=window._serial or changes.is_empty() or changes.back()[2]!=window._claims:
		assignment = window._serial
		changes.append([steps.size(),assignment,window._claims.duplicate(true)])

func _front(window) -> Array:
	if window._queue.is_empty(): return []
	var p: Vector2i = window._queue.front()
	var s: Dictionary = window._slots[p]
	if s.has("candidate"): return [p,s.assignment,"upload" if s.get("built",false) else "mesh",s.candidate._row]
	if s.phase=="building": return [p,s.assignment,s.cell._work.stage,s.cell._work.get("row",0)]
	return [p,s.assignment,s.phase]

func observe(start: int, shell: RefCounted) -> void:
	super.observe(start,shell)
	if steps.size()>=LIMIT:
		dropped = true
		return
	var c: RefCounted = shell.core
	var w: RefCounted = c.world
	var r: RefCounted = w.residency
	var window: RefCounted = r._window
	var phase: String = c.travel.phase()
	var pose: Vector3 = c.placement.frame_position()-w.spatial.translation
	if phase!=before: stamp(phase)
	phase_counts[before] = phase_counts.get(before,0)+1
	if start_pose.is_finite() and c.gates.gameplay_input() and not r.waiting():
		if shell.ground.last.get("voluntary_displacement",Vector3.ZERO).length()>0.001: stamp("accepted")
		if Vector2(pose.x-start_pose.x,pose.z-start_pose.z).length()>0.01: stamp("movement")
	_work(r,window)
	var people: RefCounted = c.civilians
	var coverage: RefCounted = window.coverage
	steps.append([name,Engine.get_physics_frames(),Time.get_ticks_usec()-began,before,phase,
		harness.host.coverage_probe_usec,pose,shell.view.facing,w.spatial._view.pixel,window._center,
		r.revision,r.waiting(),coverage.revision,coverage.active.size(),window._queue.size(),_front(window),
		coverage._decorations.size(),coverage.display._pending.size(),people.actors.size(),people.motion._revision,
		people._timer,people.visuals.preparing(),applied,c.gates.gameplay_input(),r._stationary.size(),Time.get_ticks_usec()-start])
	applied = 0
	before = phase

func _draw() -> void:
	var now := Time.get_ticks_usec()
	if draws.size()>=LIMIT:
		dropped = true
		return
	var h := harness
	if h.core.travel.phase()=="fade" and h.shell._arrival_cover.color.a<1.0: stamp("exposed")
	for id: int in board_ids:
		if not is_instance_id_valid(id): continue
		var counts: Dictionary = instance_from_id(id).submission_counts
		for key: String in submissions: submissions[key] += counts.get(key,0)
	draws.append([name,Engine.get_frames_drawn(),now-began,now-last if last else 0,ticks,host_us,steps.size(),
		RenderingServer.viewport_get_render_info(view,RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT),Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED),
		Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW)])
	last = now
	ticks = 0
	host_us = 0
