extends RefCounted
## Disposable observer. No node ownership, draw forcing or per-draw I/O.
## One overwriting phase marker survives an interrupted crossing process.
var phases := {}
var current := {}
var last := 0
var tick := 0
var ticks := 0
var host_us := 0
var ui := {"requests":0,"editors":0,"removed":0}
var last_request := {}
var last_editor := {}
var board_ids := []
var draw := 0

func attach(h) -> void:
	h.host.physics_probe = self
	h.shell.windows.changed.connect(request.bind("window",h))
	h.core.gates.changed.connect(request.bind("gate",h))
	h.core.interactions.changed.connect(request.bind("interaction",h))
	h.host.panel.child_entered_tree.connect(_added.bind(h))
	h.host.panel.child_exiting_tree.connect(_removed.bind(h))
	if h.rendered: RenderingServer.frame_post_draw.connect(_draw)
	phase(h,"restore")

func detach(h) -> void:
	watch_boards([])
	if h.rendered: RenderingServer.frame_post_draw.disconnect(_draw)
	h.host.panel.child_exiting_tree.disconnect(_removed.bind(h))
	h.host.panel.child_entered_tree.disconnect(_added.bind(h))
	h.core.interactions.changed.disconnect(request.bind("interaction",h))
	h.core.gates.changed.disconnect(request.bind("gate",h))
	h.shell.windows.changed.disconnect(request.bind("window",h))
	h.host.physics_probe = null
	h.observations.phases = phases

func observe(start: int, _shell: RefCounted) -> void:
	host_us += Time.get_ticks_usec()-start
	ticks += 1

func watch_boards(ids: Array) -> void:
	for id: int in board_ids:
		if is_instance_id_valid(id): instance_from_id(id).measure_submissions = false
	board_ids = ids.duplicate()
	for id: int in board_ids: instance_from_id(id).measure_submissions = true

func _draw() -> void:
	var now := Time.get_ticks_usec()
	draw = Engine.get_frames_drawn()
	tick = Engine.get_physics_frames()
	if last and not current.is_empty():
		var gap := now-last
		current.count += 1
		current.total_us += gap
		current.host_us += host_us
		current.ticks += ticks
		current.max_ticks = maxi(ticks,current.max_ticks)
		if gap > current.max_us:
			current.max_us = gap
			current.worst = [draw,tick,ticks,host_us]
		current.last_draw = draw
		for id: int in board_ids:
			if not is_instance_id_valid(id): continue
			var submitted: Dictionary = instance_from_id(id).submission_counts
			current.frames += submitted.get("frames",0)
			current.transforms += submitted.get("transforms",0)
		current.peak_nodes = maxi(current.peak_nodes,int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
		current.peak_textures = maxi(current.peak_textures,int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)))
	last = now
	ticks = 0
	host_us = 0

func _state(h) -> Dictionary:
	var state: Dictionary = h.core.snapshot()
	return {"us":Time.get_ticks_usec(),"draw":draw,"tick":Engine.get_physics_frames(),
		"top":h.shell.windows.top().get("window",""),"generation":h.host.render_generation,
		"native":h.shell.native_gameplay_view(),"scope":state.session==h.shell._native_reveal_scope,
		"focus_hold":h.shell._focus_hold,"input":h.core.gates.gameplay_input(),"phase":state.phase}

func request(reason: String, h) -> void:
	ui.requests += 1
	last_request = _state(h)
	last_request.reason = reason

func _added(node: Node, h) -> void:
	if node is OptionButton and node==h.host.locale_editor:
		ui.editors += 1
		last_editor = _state(h)

func _removed(node: Node, h) -> void:
	if node is OptionButton and node==h.host.locale_editor:
		ui.removed += 1


func phase(h, label: String) -> void:
	if not current.is_empty():
		current.ui = ui.duplicate()
		current.request = last_request
		current.editor = last_editor
		current.end = _state(h)
		current.pipelines = preload("res://tests/climate_cases.gd")._pipelines() if h.rendered else {}
		current.textures = int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED))
	var state := _state(h)
	state.utc = Time.get_datetime_string_from_system(true)
	h.write(h.sandbox.path_join("night-phase.json"),JSON.stringify({"starting":label,"state":state,"completed":current}))
	current = {"label":label,"start":state,"count":0,"total_us":0,"max_us":0,"host_us":0,"ticks":0,"max_ticks":0,"peak_nodes":0,"peak_textures":0,"frames":0,"transforms":0}
	phases[label] = current
