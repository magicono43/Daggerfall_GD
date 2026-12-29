extends "res://tests/ph_back_room_cases.gd"
## Short PH courses. Collect the real consumer selections without a second
## scheduling call. The observer lives only for this disposable session.
var details := false
var leg := -1
var ticks := []
var trace := []
var peak := 0

var events := []
var complete_trace := []
var window := ""
var finished := false
var action := ""
var scheduler: RefCounted

func install_overrides(_mods: RefCounted) -> void:
	details = host.fixture.ai_details
	scheduler = core.sensing.relevance

func ready_pair() -> bool:
	var receipt: Dictionary = shell.placement._receipts[shell.placement._state.handoff_id]
	var exact: bool = receipt.kind == "exact" and receipt.anchor.distance_to(arrival_marker()[0]) < 0.001 and Engine.physics_ticks_per_second == 60
	check("exact checked start at 60 Hz",true,exact)
	var bodies: Dictionary = core.enemies.placement._bodies
	var expected := enabled_population_count()
	check("complete stock population",42,expected)
	check("all bodies present",expected,bodies.size())
	if not exact or expected != bodies.size(): return false
	observations.residents = {}
	observations.markers = {}
	for s: Dictionary in core.world.population.state.sources.values():
		if s.status != "assigned": continue
		observations.residents[s.actor] = [s.archetype,str(bodies[s.actor].node.global_position)]
		observations.markers[s.identity.placement+"/"+s.identity.record] = s.actor
	check("unique WORLD assignments",expected,observations.markers.size())
	var rng: Dictionary = core.randomness.snapshot()
	observations.initial = {"rng":rng.sources,"seed":rng.material_hex,"time":core.calendar.query().timestamp,
		"elapsed":core.sensing._elapsed,"enhanced":core.sensing.enhanced,"infighting":core.sensing.infighting,
		"position":shell.placement._actor.global_position}
	check("no earlier eligible step or different seed",true,core.sensing._elapsed == 0 and rng.material_hex == "00".repeat(32))
	return observations.markers.size() == expected and core.sensing._elapsed == 0

func started_cast(event: Dictionary) -> void:
	events.append([ticks.size(),"cast",event.actor,event.cast,core.casting._casts[event.actor].selection.get("spell","")])
func released_cast(event: Dictionary) -> void: events.append([ticks.size(),"release",event.actor,event.cast])
func settled_hit(event: Dictionary) -> void: events.append([ticks.size(),"settled",event.duplicate(true)])
func missed(_session: String, actor: String, attack: String, profile: String) -> void:
	events.append([ticks.size(),"miss",actor,attack,profile])

func turn(_next: int) -> void: pass
func next_leg() -> bool: return false

func grab_edge(down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = host.get_viewport_rect().get_center()
	host.get_viewport().push_input(event,true)

func record_step(elapsed: int) -> void:
	var probe_start := Time.get_ticks_usec()
	var rows := {}
	var pos: Vector3 = shell.placement._actor.global_position
	var pursuit := []
	var actor_results: Dictionary = core.movement._result.get("actors",{})
	var state := []
	for actor: String in actor_results:
		var target: String = core.sensing._targets.get(actor,"")
		var track: Dictionary = core.sensing._tracks.get(actor,{}).get(target,{})
		if int(track.get("remaining",0)) > 0 and not track.get("destination",{}).is_empty(): pursuit.append(actor)
		state.append([actor,target,actor_results[actor].get("kind",""),core.enemies.placement._bodies[actor].node.global_position])
		var player_track: Dictionary = core.sensing._tracks.get(actor,{}).get(core.player_actor,{})
		var seen: Dictionary = player_track.get("observation",{})
		var motion: Dictionary = core.movement._states.get(actor,{})
		var melee: Dictionary = core.combat._states.get(actor,{})
		var attack: Dictionary = melee.get("attack",{})
		rows[actor] = [target,seen.get("sense","") if seen.get("simulation_ns",-1) == core.sensing._elapsed else "",
			player_track.get("reason",""),core.sensing._language.get(actor,""),state.back()[2],state.back()[3],
			motion.get("route") if motion.get("has_route",false) else null,motion.get("retry",0),
			core.combat._result.get("actors",{}).get(actor,{}).get("kind",""),melee.get("eligible_offsets",[]).duplicate(),
			attack.get("id",""),attack.get("phase",""),motion.get("forward"),actor_results[actor].get("reason",""),
			player_track.get("remaining",0),player_track.get("detected",false)]
	peak = maxi(peak,pursuit.size())
	var tick_sample := {"leg":leg,"player":pos,"usec":elapsed,"phases":shell.update_costs.duplicate(),"active":pursuit,"scheduled":actor_results.size()}
	if details:
		tick_sample.movement = core.movement.update_measurements.duplicate(true)
		tick_sample.motion = core.enemies.placement.motion_costs.duplicate(true)
		tick_sample.spells = core.enemy_spells.update_measurements.duplicate(true)
		tick_sample.relevance = core.sensing.relevance.diagnostics.duplicate()
		tick_sample.schedule = scheduler.sample
		tick_sample.geometry = core.sensing.geometry_sample
		tick_sample.stages = core.sensing.stage_sample
		tick_sample.ground = shell.placement.ground_sample
		if timing != null: tick_sample.start_us = timing.physics_start
		tick_sample.map = core.automap.measurements.get("scan_rays",0) if core.automap.measurements.get("scan_physics_frame") == Engine.get_physics_frames() else 0
		tick_sample.sweeps = {}
		for actor: String in actor_results:
			var motor: Node = core.enemies.placement._bodies[actor].motor
			tick_sample.sweeps[actor] = motor.measured_sweeps
			motor.measured_sweeps = 0
		tick_sample.rays = shell.dungeon_assembly.sensory_counts.duplicate()
	tick_sample.actors = rows
	tick_sample.input = action
	tick_sample.ns = core.sensing._elapsed
	tick_sample.rng = core.randomness.snapshot().sources
	ticks.append(tick_sample)
	trace.append(JSON.stringify([leg,pos,pursuit,state]).sha256_text())
	complete_trace.append(JSON.stringify([leg,action,pos,pursuit,rows,tick_sample.ns,tick_sample.rng]).sha256_text())
	tick_sample.observer_us = Time.get_ticks_usec()-probe_start

const Timing = preload("res://tests/ph_concealment_performance.gd")
var timing: RefCounted
var dwell := 0


func begin_step(delta: float) -> void:
	if not timing.collecting or finished: return
	reset_counters()
	timing.begin_physics(delta)

func end_step(_delta: float) -> void:
	if not timing.collecting or finished: return
	record_step(Time.get_ticks_usec()-timing.physics_start)
	if not next_leg():
		finished = true
		host.set_physics_process(false)
		play_doors.set_physics_process(false)

func drawn() -> void:
	if not timing.collecting: return
	timing.draw()
	if finished: timing.collecting = false
	if not timing.frames.is_empty():
		timing.frames.back().tick = ticks.size()
		if details:
			timing.frames.back().visuals = shell.enemy_visuals.process_costs.duplicate()
			timing.frames.back().draw_us = timing.last_draw
			timing.frames.back().process_start_us = timing.process_start

func natural_frames() -> void:
	timing = Timing.new()
	timing.h = self
	var world: Viewport = host.controller.providers.view_composition.world
	timing.viewports = [host.get_viewport(),world]
	for viewport: Viewport in timing.viewports:
		RenderingServer.viewport_set_measure_render_time(viewport.get_viewport_rid(),true)
	var first := Timing.Probe.new()
	var last := Timing.Probe.new()
	first.process_priority = -10000; first.process_physics_priority = -10000
	last.process_priority = 10000; last.process_physics_priority = 10000
	first.physics_callback = begin_step; last.physics_callback = end_step
	first.process_callback = timing.begin_process; last.process_callback = timing.end_process
	host.add_child(first); host.add_child(last)
	RenderingServer.frame_post_draw.connect(drawn)
	await frames(10)
	await RenderingServer.frame_post_draw
	timing.last_draw = Time.get_ticks_usec()
	turn(0)
	finished = false
	timing.collecting = true
	play_doors.set_physics_process(true)
	host.set_physics_process(true)
	var until := Time.get_ticks_msec()+45000
	while timing.collecting and Time.get_ticks_msec() < until: await host.get_tree().process_frame
	timing.collecting = false
	host.set_physics_process(false)
	play_doors.set_physics_process(false)
	RenderingServer.frame_post_draw.disconnect(drawn)
	first.free(); last.free()
	for viewport: Viewport in timing.viewports:
		RenderingServer.viewport_set_measure_render_time(viewport.get_viewport_rid(),false)
	write(sandbox.path_join(window+"draws.json"),JSON.stringify(timing.frames))
	observations.renderer = [RenderingServer.get_current_rendering_driver_name(),RenderingServer.get_current_rendering_method(),str(world.size)]
	observations.display = [RenderingServer.get_video_adapter_name(),str(host.get_window().size),Engine.max_fps,DisplayServer.window_get_vsync_mode()]
	timing.h = null
	timing = null

func controlled_steps() -> void:
	var previous: int = observations.get("update_compute",{}).get("total_usec",0)
	turn(0)
	while core.gates.simulation() and core.snapshot().status != "dead":
		reset_counters()
		await tick(1,STEP)
		var total: int = observations.update_compute.total_usec
		record_step(total-previous)
		previous = total
		if not next_leg(): break


func reset_counters() -> void:
	if details:
		core.enemies.placement.motion_costs.clear()
		shell.dungeon_assembly.sensory_counts.clear()
		scheduler.sample = {"choices":[],"forced":[],"probes":[],"policy_reads":0,"cones":0}
		core.sensing.geometry_sample = []
		core.sensing.stage_sample = {}
		shell.placement.ground_sample = {"support":0,"volumes":0,"routes":0}

func course() -> void:
	var start_ns: int = core.sensing._elapsed
	core.casting.started.connect(started_cast)
	core.casting.released.connect(released_cast)
	core.physical.component_settled.connect(settled_hit)
	core.combat.melee_missed.connect(missed)
	if details:
		shell.dungeon_assembly.sensory_counts = {}
		shell.enemy_visuals.measure_process = true
		for body: Dictionary in core.enemies.placement._bodies.values(): body.motor.measured_sweeps = 0
	core.movement.measure_updates = details
	core.enemy_spells.measure_updates = details
	core.enemies.placement.measure_motion = details
	if shell._focus_hold != 0: shell.focus_changed(true)
	if host.fixture.get("profile_functions",false):
		check("function profiler has active debugger",true,EngineDebugger.is_active())
		EngineDebugger.send_message("rat-profile:begin",[])
		EngineDebugger.profiler_enable("servers",true,[2048,true])
	if DisplayServer.get_name() == "headless": await controlled_steps()
	else: await natural_frames()
	if host.fixture.get("profile_functions",false):
		EngineDebugger.profiler_enable("servers",false)
		EngineDebugger.send_message("rat-profile:end",[])
	core.casting.started.disconnect(started_cast)
	core.casting.released.disconnect(released_cast)
	core.physical.component_settled.disconnect(settled_hit)
	core.combat.melee_missed.disconnect(missed)
	scheduler.sample = null
	core.sensing.geometry_sample = null
	core.sensing.stage_sample = null
	shell.placement.ground_sample = null
	shell.dungeon_assembly.sensory_counts = null
	shell.enemy_visuals.measure_process = false
	for body: Dictionary in core.enemies.placement._bodies.values(): body.motor.measured_sweeps = -1
	core.movement.measure_updates = false
	core.enemy_spells.measure_updates = false
	core.enemies.placement.measure_motion = false
	if details and window == "" and not ticks.is_empty():
		var kinds := {}
		for resident: Array in observations.residents.values(): kinds[resident[0]] = true
		check("one published relevance read per distinct archetype",kinds.size(),ticks[0].schedule.policy_reads)
		check("unchanged bindings need no further reads",true,ticks.slice(1).all(func(t): return t.schedule.policy_reads == 0))
		var cones := 0
		var probes := 0
		for t: Dictionary in ticks:
			cones += t.schedule.cones
			probes += t.schedule.probes.size()
		check("range alone resolves some probes",true,cones < probes)
	observations[window+"events"] = events
	observations[window+"approach"] = {"leg":leg,"steps":ticks.size(),"peak":peak,"end":str(shell.placement._actor.global_position),"rng":core.randomness.snapshot().sources}
	check("every step advances sensing",true,not ticks.is_empty() and ticks.back().ns-start_ns == ticks.size()*roundi(STEP*1e9))
	write(sandbox.path_join("behavior-trace.json" if stage == "first-aggro" else window+"encounter-trace.json"),JSON.stringify([observations.initial,observations.markers,observations.residents,complete_trace,events]))
