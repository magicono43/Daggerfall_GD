extends RefCounted
## Ordinary PH, stock spellbook/payment and live host physics. Measurement state
## belongs only to this disposable DEV course and is never a gameplay/SAVE cache.
var h: RefCounted
var collecting := false
var last_draw := 0
var family := "invisibility"
var frames := []
var physics := []
var viewports := []
var physics_start := 0
var process_start := 0
var process_usec := 0
var detail_frames := false # Optional route-spike diagnostics, never gameplay state.
var detail_viewport: Viewport
var pipeline_monitors := {}
func prepare_frame_details(viewport: Viewport) -> void:
	detail_frames = true; detail_viewport = viewport
	for name: String in ClassDB.class_get_integer_constant_list("Performance"):
		if name.begins_with("PIPELINE_COMPILATIONS_"):
			pipeline_monitors[name] = ClassDB.class_get_integer_constant("Performance",name)
class Probe:
	extends Node
	var process_callback: Callable
	var physics_callback: Callable
	func _process(delta: float) -> void: process_callback.call(delta)
	func _physics_process(delta: float) -> void: physics_callback.call(delta)
func begin_physics(_delta: float) -> void: physics_start = Time.get_ticks_usec()
func begin_process(_delta: float) -> void: process_start = Time.get_ticks_usec()
func end_process(_delta: float) -> void: process_usec = Time.get_ticks_usec()-process_start
func end_physics(_delta: float) -> void:
	if collecting: physics.append({"usec":Time.get_ticks_usec()-physics_start,"phases":h.shell.update_costs.duplicate()})
func draw() -> void:
	if not collecting: return
	var now := Time.get_ticks_usec()
	var gpu := {}; var cpu := {}
	for viewport: Viewport in viewports:
		var active: bool = not viewport is SubViewport or viewport.render_target_update_mode != SubViewport.UPDATE_DISABLED
		gpu[str(viewport.name)] = RenderingServer.viewport_get_measured_render_time_gpu(viewport.get_viewport_rid()) if active else 0.0
		cpu[str(viewport.name)] = RenderingServer.viewport_get_measured_render_time_cpu(viewport.get_viewport_rid()) if active else 0.0
	if last_draw > 0:
		var frame := {"usec":now-last_draw,"process_usec":process_usec,"gpu_ms":gpu,"render_cpu_ms":cpu,"physics_monitor_seconds":Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)}
		if detail_frames:
			frame.merge({"wall_usec":now,"drawn_frame":Engine.get_frames_drawn(),"process_frame":Engine.get_process_frames(),"physics_frame":Engine.get_physics_frames(),"player":str(h.shell.placement._actor.global_position),"pipelines":{}})
			for name: String in pipeline_monitors: frame.pipelines[name] = Performance.get_monitor(pipeline_monitors[name])
			frame.draw_calls = RenderingServer.viewport_get_render_info(detail_viewport.get_viewport_rid(),RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
			frame.primitives = RenderingServer.viewport_get_render_info(detail_viewport.get_viewport_rid(),RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
		frames.append(frame)
	last_draw = now
func wait_seconds(seconds: float) -> void:
	var until := Time.get_ticks_usec()+int(seconds*1000000)
	while Time.get_ticks_usec() < until: await h.host.get_tree().process_frame
func cast(spell: String) -> bool:
	await h.press(KEY_F)
	var book: Control = h.shell.spellbook_view
	var id := ""
	for entry: Dictionary in book.model.get("entries",[]):
		if entry.spell == spell: id = entry.id
	h.check("stock book contains "+spell,true,not id.is_empty())
	if id.is_empty(): return false
	var before: int = h.core.actors.vital_projection(h.core.snapshot().session,h.core.player_actor).current.magicka
	book.highlight(id); book.activate("ready")
	await wait_seconds(0.8)
	var after: int = h.core.actors.vital_projection(h.core.snapshot().session,h.core.player_actor).current.magicka
	h.check("paid stock cast "+spell,true,after < before)
	h.check("current "+family+" source "+spell,true,h.core.timed_effects.utility.concealment(h.core.player_actor)[family])
	return after < before and h.core.timed_effects.utility.concealment(h.core.player_actor)[family]
func remove() -> void:
	var owner: RefCounted = h.core.timed_effects
	var request := {"session":h.core.snapshot().session,"actor":h.core.player_actor,"operation":"concealment-perf-remove","ids":owner._states.get(h.core.player_actor,{}).keys()}
	# Explicit selected-removal requester seam, identical to maintained family checks.
	var authority: RefCounted = h.core.provider
	h.check("selected removal",true,owner.remove_contributions(authority,request).ok)
	h.check("selected removal released",true,owner.release_removal(authority,request).ok)
	h.check("inactive projection restored",false,owner.utility.concealment(h.core.player_actor)[family])
func sample(label: String, walking: bool, expected: bool, legs := 16) -> void:
	await wait_seconds(0.5)
	frames = []; physics = []; last_draw = 0
	h.core.timed_effects.utility.read_costs.clear()
	var body: CharacterBody3D = h.shell.placement._actor
	var origin := body.global_position
	var travel := 0.0; var previous := origin
	collecting = true
	# Short matched legs stay within the starting cave and avoid door/wall contact.
	for leg in legs:
		var key: Key = KEY_W if leg%2 == 0 else KEY_S
		if walking: h.key(key,true)
		var until := Time.get_ticks_usec()+250000
		while Time.get_ticks_usec() < until:
			await h.host.get_tree().process_frame
			travel += body.global_position.distance_to(previous); previous = body.global_position
		if walking: h.key(key,false)
	collecting = false
	h.check(label+" expected active effect",expected,h.core.timed_effects.utility.concealment(h.core.player_actor)[family])
	h.check(label+" ordinary simulation running",true,h.core.gates.simulation())
	if walking: h.check(label+" actually walks",true,travel > 1.0)
	var sources := []
	for record: Dictionary in h.core.timed_effects._states.get(h.core.player_actor,{}).values(): sources.append({"id":record.id,"effect":record.effect,"expires_ms":record.expires_ms})
	if expected: h.check(label+" exact tier remains current",[family+"-"+("normal" if label.begins_with("normal") else "true")],sources.map(func(r): return r.effect))
	h.observations.samples.append({"label":label,"walking":walking,"travel_m":travel,"start":str(origin),"end":str(body.global_position),"frames":frames,"physics":physics,"counter_reads":h.core.timed_effects.utility.read_costs.duplicate(),"sources":sources,"targets":h.core.sensing._targets.duplicate(),"elapsed_ns":h.core.sensing._elapsed})
	h.write(h.sandbox.path_join("concealment-samples.json"),JSON.stringify(h.observations.samples))
func run(course: RefCounted, fixture: Dictionary) -> void:
	h = course
	if fixture.stage == "concealment-shadow": family = "shadow"
	var composition: Node = h.host.controller.providers.view_composition
	var original_vsync := DisplayServer.window_get_vsync_mode()
	if Engine.max_fps == 0: DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	h.observations.environment = {"gpu":RenderingServer.get_video_adapter_name(),"api":RenderingServer.get_current_rendering_driver_name(),"renderer":RenderingServer.get_current_rendering_method(),"window":str(h.host.get_window().size),"viewport":str(composition.world.size),"vsync":DisplayServer.window_get_vsync_mode(),"max_fps":Engine.max_fps,"physics_hz":Engine.physics_ticks_per_second,"settings":h.host.controller.settings.effective.duplicate(true),"mods":h.host.controller.mods.pending(),"residents":h.core.enemies.sensory_roster(h.core.snapshot().session).size()}
	h.observations.samples = []
	if fixture.stage == "concealment-smoke":
		if await cast("starter-invisibility-normal"): remove()
		DisplayServer.window_set_vsync_mode(original_vsync)
		return
	h.core.timed_effects.utility.measure_reads = true
	viewports = [h.host.get_viewport(),composition.world,composition.sky,composition.world_only,composition.processed]
	viewports = viewports.filter(func(v): return v != null)
	for viewport: Viewport in viewports: RenderingServer.viewport_set_measure_render_time(viewport.get_viewport_rid(),true)
	var driver := Probe.new(); var tail := Probe.new()
	driver.process_priority = -10000; driver.process_physics_priority = -10000
	tail.process_priority = 10000; tail.process_physics_priority = 10000
	driver.process_callback = begin_process; driver.physics_callback = begin_physics
	tail.process_callback = end_process; tail.physics_callback = end_physics
	h.host.add_child(driver); h.host.add_child(tail)
	RenderingServer.frame_post_draw.connect(draw)
	await wait_seconds(2)
	h.key(KEY_S,true); await wait_seconds(0.4); h.key(KEY_S,false)
	await wait_seconds(0.4)
	var stationary: bool = fixture.stage == "concealment-stationary"
	await sample("inactive-still",false,false,32 if stationary else 16)
	if not stationary: await sample("inactive-walk",true,false)
	for tier: String in ["normal","true"]:
		var spell: String = ("classic-spell-042" if tier == "normal" else "starter-shadow-true") if family == "shadow" else "starter-invisibility-"+tier
		if not await cast(spell): break
		var legs := 6 if family == "shadow" and tier == "normal" else 16
		await sample(tier+"-still",false,true,32 if stationary else legs)
		if not stationary: await sample(tier+"-walk",true,true,legs)
		remove()
		await sample("removed-"+tier+"-still",false,false,32 if stationary else 16)
	RenderingServer.frame_post_draw.disconnect(draw)
	driver.free(); tail.free()
	h.core.timed_effects.utility.measure_reads = false; h.core.timed_effects.utility.read_costs.clear()
	for viewport: Viewport in viewports: RenderingServer.viewport_set_measure_render_time(viewport.get_viewport_rid(),false)
	DisplayServer.window_set_vsync_mode(original_vsync)
