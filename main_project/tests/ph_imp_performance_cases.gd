extends "res://tests/ph_geometry_cases.gd"
## Focused ordinary opening/corridor/first-Imp course. Navigation witnesses use
## the existing floor planner; actual input, doors, NPCs and combat remain live.
const Timing = preload("res://tests/ph_concealment_performance.gd")
var timing: RefCounted
var routes: RefCounted
var imp := ""
var rat := ""
var starts := []
var releases := []
var settlements := []
var imp_body: CharacterBody3D
var ai_details := false
class StairRoutes extends "res://tests/ph_door_cases.gd":
	var terrain: RefCounted
	func sample(point: Vector3, excluded: Array[RID]) -> Vector3: return terrain.sample(point,excluded)
func result() -> Dictionary:
	var r := super.result(); r.fixture = "ph-hud-v1"; return r
func press(code: Key) -> void:
	key(code,true); await frames(2); key(code,false); await frames(2)
func key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new(); event.physical_keycode = code; event.keycode = code; event.pressed = pressed
	if code in [KEY_CTRL,KEY_SHIFT,KEY_ALT]: event.location = KEY_LOCATION_LEFT
	host.get_viewport().push_input(event)
func cast_started(event: Dictionary) -> void:
	starts.append({"actor":event.actor,"cast":event.cast,"spell":core.casting._casts.get(event.actor,{}).get("selection",{}).get("spell","")})
func cast_released(event: Dictionary) -> void: releases.append(event.duplicate(true))
func settled(event: Dictionary) -> void: settlements.append(event.duplicate(true))
func end_physics(delta: float) -> void:
	timing.end_physics(delta)
	if not timing.collecting: return
	var current: Dictionary = timing.physics[-1]
	current.scheduled = core.sensing.relevance.scheduled(core.snapshot().session,core._calendar_current).duplicate()
	current.casts = core.casting._casts.size(); current.flights = core.casting._flights.size()
	current.enemy_claims = core.enemy_spells._claims.size()
	current.player = str(shell.placement._actor.global_position)
	if timing.detail_frames:
		current.merge({"wall_usec":Time.get_ticks_usec(),"physics_frame":Engine.get_physics_frames(),"process_frame":Engine.get_process_frames()})
		var map: Dictionary = core.automap.measurements
		if map.get("scan_physics_frame") == Engine.get_physics_frames(): current.map_scan = {"usec":map.scan_usec,"rays":map.scan_rays,"prepared":map.prepared_queries}
	if ai_details:
		current.ai = {"relevance":core.sensing.relevance.diagnostics.duplicate(),"movement":core.movement.update_measurements.duplicate(true),"spellcasting":core.enemy_spells.update_measurements.duplicate(true),"actors":{}}
		for actor: String in current.scheduled:
			var target: String = core.sensing._targets.get(actor,"")
			var track: Dictionary = core.sensing._tracks.get(actor,{}).get(target,{})
			var body: CharacterBody3D = core.enemies.placement._bodies.get(actor,{}).get("node")
			current.ai.actors[actor] = {"target":target,"remaining_ns":track.get("remaining",0),"destination":not track.get("destination",{}).is_empty(),"sense":track.get("observation",{}).get("sense",""),"position":str(body.global_position) if is_instance_valid(body) else ""}
	if is_instance_valid(imp_body): current.imp = str(imp_body.global_position)
func sample(label: String, seconds: float, walking := false) -> void:
	timing.frames = []; timing.physics = []; timing.last_draw = 0
	var origin: Vector3 = shell.placement._actor.global_position
	var cast_count := starts.size(); var release_count := releases.size()
	timing.collecting = true
	var until := Time.get_ticks_usec()+int(seconds*1000000)
	var leg := -1
	while Time.get_ticks_usec() < until and core.gates.simulation():
		if walking:
			var next := int((until-Time.get_ticks_usec())/250000)%2
			if next != leg:
				key(KEY_W,next == 0); key(KEY_S,next == 1); leg = next
		await host.get_tree().process_frame
	key(KEY_W,false); key(KEY_S,false)
	timing.collecting = false
	var packet := {"label":label,"frames":timing.frames,"physics":timing.physics,"start":str(origin),"end":str(shell.placement._actor.global_position),"new_casts":starts.size()-cast_count,"new_releases":releases.size()-release_count,"status":core.snapshot().status,"simulation":core.gates.simulation(),"message":shell.message}
	observations.samples.append(packet)
	check(label+" ends in ordinary live or defeated state",true,core.gates.simulation() or core.snapshot().status == "dead")
func sample_retreat(path: Array) -> void:
	timing.frames = []; timing.physics = []; timing.last_draw = 0
	var origin: Vector3 = shell.placement._actor.global_position
	var cast_count := starts.size(); var release_count := releases.size()
	var retreat := path.duplicate(); retreat.reverse()
	timing.collecting = true
	var walked: bool = await routes.walk_path(retreat)
	timing.collecting = false
	var packet := {"label":"imp-retreat","frames":timing.frames,"physics":timing.physics,"start":str(origin),"end":str(shell.placement._actor.global_position),"new_casts":starts.size()-cast_count,"new_releases":releases.size()-release_count,"status":core.snapshot().status,"simulation":core.gates.simulation(),"message":shell.message,"walked":walked}
	observations.samples.append(packet)
	if core.snapshot().status == "dead": observations.retreat = "Interrupted by actual player defeat; successful retreat is not claimed."
	else: check("nondefeated real retreat actually walks and stays live",true,walked and core.gates.simulation())
func setup_timing() -> Array:
	timing = Timing.new(); timing.h = self
	var composition: Node = host.controller.providers.view_composition
	timing.viewports = [host.get_viewport(),composition.world,composition.sky,composition.world_only,composition.processed]
	timing.viewports = timing.viewports.filter(func(v): return v != null)
	for viewport: Viewport in timing.viewports: RenderingServer.viewport_set_measure_render_time(viewport.get_viewport_rid(),true)
	var driver := Timing.Probe.new(); var tail := Timing.Probe.new()
	driver.process_priority = -10000; driver.process_physics_priority = -10000
	tail.process_priority = 10000; tail.process_physics_priority = 10000
	driver.process_callback = timing.begin_process; driver.physics_callback = timing.begin_physics
	tail.process_callback = timing.end_process; tail.physics_callback = end_physics
	host.add_child(driver); host.add_child(tail)
	RenderingServer.frame_post_draw.connect(timing.draw)
	return [driver,tail]
func measured_walk(path: Array, label: String) -> bool:
	timing.frames = []; timing.physics = []; timing.last_draw = 0
	timing.collecting = true
	var walked: bool = await routes.walk_path(path)
	timing.collecting = false
	var packet := {"label":label,"fixture_navigation":true,"frames":timing.frames,"physics":timing.physics,"walked":walked,"status":core.snapshot().status}
	observations.samples.append(packet)
	return walked
func occlusion_snapshot(label: String) -> void:
	if not ai_details: return
	var scope: String = core.snapshot().session
	var ticket: Dictionary = core.automap._ticket
	var player: Dictionary = shell.placement.sensory_pose(scope,ticket)
	if not player.ok: return
	var probes := []
	for source: Dictionary in observations.population:
		if not core.enemies.placement._bodies.has(source.actor): continue
		var pose: Dictionary = core.enemies.placement.sensory_pose(scope,source.actor,ticket)
		if not pose.ok: continue
		var delta: Vector3 = pose.position-player.position
		if absf(delta.y) < 1.0 or Vector2(delta.x,delta.z).length() > 18.0: continue
		var excluded: Array[RID] = [player.rid,pose.rid]
		var channels := {}
		for acoustic: bool in [false,true]:
			channels["hearing" if acoustic else "sight"] = {"to_player":shell.dungeon_assembly.sensory_path(ticket,pose.eye,player.eye,excluded,acoustic),"from_player":shell.dungeon_assembly.sensory_path(ticket,player.eye,pose.eye,excluded,acoustic)}
		probes.append({"actor":source.actor,"archetype":source.archetype,"position":str(pose.position),"eye":str(pose.eye),"delta":str(delta),"channels":channels,"target":core.sensing._targets.get(source.actor,"")})
	if not observations.has("occlusion"): observations.occlusion = []
	observations.occlusion.append({"label":label,"player":str(player.position),"eye":str(player.eye),"probes":probes})
func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage
	host.controller.select_folder(fixture.classic_source)
	check("complete ordinary composition publishes",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok: return result()
	host.controller.continue_to_menu("save"); host.render(); shell.synchronize_startup()
	var resume: Dictionary = fixture.get("resume",{})
	if resume.is_empty(): select_control("Explore Privateer's Hold"); await wait_entry()
	else: await load_slot(resume.slot)
	await frames(12)
	check("ordinary PH entry ready",true,core.snapshot().ready)
	if not core.snapshot().ready: return result()
	var sources := []
	var origin: Vector3 = shell.placement._actor.global_position
	for source: Dictionary in core.world.population.state.sources.values():
		if not core.enemies.placement._bodies.has(source.get("actor","")): continue
		var body: CharacterBody3D = core.enemies.placement._bodies[source.actor].node
		sources.append({"actor":source.actor,"archetype":source.archetype,"identity":source.identity,"position":str(body.global_position),"distance":origin.distance_to(body.global_position)})
	sources.sort_custom(func(a,b): return a.distance < b.distance)
	observations.population = sources
	var imps: Array = sources.filter(func(s): return s.archetype == "dungeon-imp" and s.identity.placement == "placement-00001" and s.identity.record == "record-00115")
	var rats: Array = sources.filter(func(s): return s.archetype == "dungeon-rat" and s.identity.placement == "placement-00001" and s.identity.record == "record-00117")
	var retired_rat: bool = not resume.is_empty() and core.enemies._defeated.has(resume.rat)
	check("actual first Imp and opening rat identity exist",true,not imps.is_empty() and (not rats.is_empty() or retired_rat))
	if imps.is_empty() or (rats.is_empty() and not retired_rat): return result()
	imp = imps[0].actor; rat = rats[0].actor if not rats.is_empty() else resume.rat; imp_body = core.enemies.placement._bodies[imp].node
	var composition: Node = host.controller.providers.view_composition
	observations.environment = {"gpu":RenderingServer.get_video_adapter_name(),"api":RenderingServer.get_current_rendering_driver_name(),"renderer":RenderingServer.get_current_rendering_method(),"window":str(host.get_window().size),"viewport":str(composition.world.size),"max_fps":Engine.max_fps,"vsync":DisplayServer.window_get_vsync_mode(),"physics_hz":Engine.physics_ticks_per_second,"mods":host.controller.mods.pending(),"settings":host.controller.settings.effective.duplicate(true)}
	observations.imp = imp; observations.rat = rat; observations.samples = []
	observations.automap_index = core.automap.measurements.duplicate(true)
	if stage == "imp-smoke":
		await return_title()
		return result()
	routes = StairRoutes.new(); routes.host = host; routes.shell = shell; routes.core = core; routes.sandbox = sandbox
	routes.terrain = preload("res://tests/ph_movement_cases.gd").new(); routes.terrain.shell = shell; routes.terrain.core = core; routes.terrain.host = host
	core.casting.started.connect(cast_started); core.casting.released.connect(cast_released); core.physical.component_settled.connect(settled)
	var probes := setup_timing()
	ai_details = fixture.get("ai_details",false)
	core.movement.measure_updates = ai_details; core.enemy_spells.measure_updates = ai_details
	var gpu_profile: bool = stage == "imp-gpu"
	if gpu_profile or fixture.get("detail_frames",false): timing.prepare_frame_details(composition.world)
	if gpu_profile:
		check("GPU profiler is available on the rendered remote connection",true,DisplayServer.get_name() != "headless" and EngineDebugger.has_profiler("visual"))
		if DisplayServer.get_name() == "headless" or not EngineDebugger.has_profiler("visual"):
			RenderingServer.frame_post_draw.disconnect(timing.draw)
			for probe: Node in probes: probe.free()
			return result()
		EngineDebugger.send_message("rat-profile:begin",[])
		EngineDebugger.profiler_enable("visual",true)
		observations.gpu = [await preload("res://tests/ph_gpu_probe.gd").new().capture(self,"post-rat-cave")]
		await timing.wait_seconds(0.75) # Discard readback/compiler catch-up, not gameplay spikes.
	await timing.wait_seconds(1)
	if resume.is_empty(): await sample("opening",5)
	if not gpu_profile or observations.gpu[0].ok: await journey(fixture)
	if gpu_profile:
		EngineDebugger.profiler_enable("visual",false)
		EngineDebugger.send_message("rat-profile:end",[])
	# Large JSON serialization/readback is fixture work. Deliver it only after
	# every live sample, so it cannot manufacture catch-up ticks in the next one.
	for packet: Dictionary in observations.samples:
		write(sandbox.path_join(packet.label+"-samples.json"),JSON.stringify(packet))
	RenderingServer.frame_post_draw.disconnect(timing.draw)
	core.movement.measure_updates = false; core.enemy_spells.measure_updates = false
	for probe: Node in probes: probe.free()
	for viewport: Viewport in timing.viewports: RenderingServer.viewport_set_measure_render_time(viewport.get_viewport_rid(),false)
	core.casting.started.disconnect(cast_started); core.casting.released.disconnect(cast_released); core.physical.component_settled.disconnect(settled)
	observations.starts = starts; observations.releases = releases; observations.settlements = settlements
	routes = null; timing.h = null
	await return_title()
	return result()
func equip() -> bool:
	await press(KEY_B); shell.render()
	var ui: RefCounted = shell.inventory_view
	check("stock inventory opens",true,ui.active())
	if not ui.active(): return false
	ui.buttons["mode-equip"].pressed.emit(); shell.render()
	var entries: Array = core.items.collections._records(ui.context.inventory).filter(func(r): return r.profile == "dfu-item-113" and r.material == "daedric")
	check("stock Daedric dagger available",1,entries.size())
	if entries.size() != 1: return false
	var record: Dictionary = entries[0]
	ui.buttons["item-carried-"+record.id.category+"-"+record.id.number].grab_focus(); await frames(2)
	ui.buttons["slot-right-hand"].pressed.emit(); shell.render()
	check("stock equipment commits",true,core.items.inspect(core.snapshot().session,record.id).record.state.equipped)
	ui.buttons["exit"].pressed.emit(); shell.render(); await frames(2)
	await press(KEY_X)
	await timing.wait_seconds(1)
	return core.player_combat._drawn
func swing() -> void:
	var deadline := Time.get_ticks_usec()+6000000
	while not core.player_combat.readiness().get("available",false) and core.gates.simulation() and Time.get_ticks_usec() < deadline:
		await timing.wait_seconds(0.1)
	if is_instance_valid(core.enemies.placement._bodies.get(rat,{}).get("node")): routes.aim_at(core.enemies.placement._bodies[rat].node.global_position)
	var position: Vector2 = host.get_viewport().get_visible_rect().get_center()
	var down := InputEventMouseButton.new(); down.button_index = MOUSE_BUTTON_RIGHT; down.pressed = true; down.position = position
	host.get_viewport().push_input(down); await frames(2)
	var gesture := InputEventMouseMotion.new(); gesture.relative = Vector2(100,0); gesture.position = position
	host.get_viewport().push_input(gesture); await frames(2)
	var up := down.duplicate(); up.pressed = false; host.get_viewport().push_input(up)
	for i in 40:
		if core.enemies._defeated.has(rat): break
		routes.aim_at(core.enemies.placement._bodies[rat].node.global_position)
		await host.get_tree().physics_frame
func walk_to(destination: Vector3, tolerance: float, label: String) -> bool:
	var path: Array = routes.plan(destination,tolerance)
	observations[label+"-route"] = routes.observations.duplicate(true)
	write(sandbox.path_join("route-progress.json"),JSON.stringify(observations))
	check(label+" capsule route exists",true,not path.is_empty())
	if path.is_empty(): return false
	var walked: bool = await routes.walk_path(path)
	observations[label+"-walk"] = routes.observations.duplicate(true)
	check(label+" actually walked",true,walked)
	return walked
func journey(fixture: Dictionary) -> void:
	if fixture.get("resume",{}).is_empty():
		if not await equip(): return
		await sample("opening-armed",4)
		var rat_body: CharacterBody3D = core.enemies.placement._bodies[rat].node
		if not await walk_to(rat_body.global_position,1.0,"cave-rat"): return
		await press(KEY_CTRL); await frames(4)
		for attempt in 24:
			if core.enemies._defeated.has(rat) or not core.gates.simulation(): break
			routes.aim_at(rat_body.global_position)
			await swing()
			write(sandbox.path_join("rat-progress.json"),JSON.stringify({"attempt":attempt,"player":str(shell.placement._actor.global_position),"rat":str(rat_body.global_position),"health":core.actors.vital_projection(core.snapshot().session,rat),"input":shell.player_combat_input.last_result}))
		observations.rat_fight = {"player":core.actors.vital_projection(core.snapshot().session,core.player_actor),"rat":core.actors.vital_projection(core.snapshot().session,rat),"input":shell.player_combat_input.last_result,"attack":core.player_combat.projection()}
		check("opening source rat defeated by real combat",true,core.enemies._defeated.has(rat))
		if not core.enemies._defeated.has(rat): return
		await press(KEY_CTRL); await frames(4)
		# Native SAVE deliberately rejects an unfinished player swing. Let its
		# actual recovery finish before pausing; do not cancel or weaken the gate.
		for i in 240:
			if core.player_combat.native_capture().ok: break
			await host.get_tree().physics_frame
		check("rat swing recovery settles before checkpoint",true,core.player_combat.native_capture().ok)
		if not core.player_combat.native_capture().ok: return
		core.saves.terminal.connect(_record_save_terminal)
		var slot := await save_named("Imp route setup")
		check("post-rat checkpoint commits",true,not slot.is_empty())
		if slot.is_empty(): return
		write(sandbox.path_join("imp-checkpoint.json"),JSON.stringify({"slot":slot,"imp":imp,"rat":rat}))
		if shell.save_picker.active(): shell.save_picker.back()
		shell.render(); select_control("Resume"); await frames(4)
	var path: Array = routes.plan(imp_body.global_position,1.8,0.2)
	observations["imp-route"] = routes.observations.duplicate(true)
	check("actual source Imp has a floor approach route",true,not path.is_empty())
	if path.is_empty(): return
	var split := maxi(0,path.size()-18)
	if timing.detail_frames: await timing.wait_seconds(0.75) # The DEV route planner is synchronous.
	var reached_hall: bool = await measured_walk(path.slice(0,split),"cave-to-imp-travel") if timing.detail_frames else await routes.walk_path(path.slice(0,split))
	check("ordinary route reaches Imp hallway",true,reached_hall)
	if not core.gates.simulation(): return
	occlusion_snapshot("imp-hall")
	if stage == "imp-gpu":
		observations.gpu.append(await preload("res://tests/ph_gpu_probe.gd").new().capture(self,"imp-hall"))
		await timing.wait_seconds(0.75)
	var profile: bool = fixture.get("profile_functions",false)
	if profile:
		EngineDebugger.send_message("rat-profile:begin",[])
		EngineDebugger.profiler_enable("servers",true,[512,true])
	await sample("imp-hall",6,true)
	if stage in ["imp-combat","imp-gpu"] and core.gates.simulation():
		# Live pursuit/knockback can move us along the remaining hallway during
		# sampling. Resume at the nearest waypoint instead of backtracking into
		# the pursuing bodies to revisit an already traversed static route prefix.
		var approach: Array = path.slice(split)
		var nearest := 0; var distance := INF
		for i in approach.size():
			var next: float = shell.placement._actor.global_position.distance_squared_to(approach[i])
			if next < distance: nearest = i; distance = next
		var engaged: bool = await measured_walk(approach.slice(nearest),"imp-room-entry") if timing.detail_frames else await routes.walk_path(approach.slice(nearest))
		observations.imp_approach = {"resumed_waypoint":nearest,"walked":engaged,"stopped":routes.observations.get("route_stopped",{})}
		check("ordinary route reaches Imp engagement",true,engaged)
		if engaged:
			routes.aim_at(imp_body.global_position)
			occlusion_snapshot("imp-room")
			if stage == "imp-gpu":
				observations.gpu.append(await preload("res://tests/ph_gpu_probe.gd").new().capture(self,"imp-room"))
				await timing.wait_seconds(0.75)
			await sample("imp-engaged",12)
			if core.gates.simulation(): await sample_retreat(path)
			else: observations.retreat = "Not run: player was defeated in actual combat."
	if profile:
		EngineDebugger.profiler_enable("servers",false)
		EngineDebugger.send_message("rat-profile:end",[])
	check("encounter produced real enemy spell releases",true,releases.any(func(e): return e.actor == imp))
