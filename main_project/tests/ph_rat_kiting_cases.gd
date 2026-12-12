extends "res://tests/ph_population_play_cases.gd"
## Source room/rat bodies unchanged. One-case disables only the second source at
## publication; stock running/look inputs circle the room without player attacks.
const Vectors = preload("res://scripts/save/native_vectors.gd")
var measuring := false
var samples := []
var trace := []
var rats := []
var circle_centre := Vector3.ZERO
var profile_functions := false
var detailed_trace := []
var activity_commits := 0
var visual_checks := 0
var visual_difference := {}
var visual_reference := preload("res://tests/enemy_visual_reference.gd").new()
func tracked_records() -> Array: return ["record-00113","record-00114"]
func baseline_population_count() -> int:
	# Every currently published PH source is now qualified. Older crowd courses
	# omit later shipped sources; derive the complete current expectation.
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry_layout.json"))
	return layout.entries[0].value.data.population.sources.filter(func(source: Dictionary): return source.get("enabled",true)).size()
func before_population_prepare(_fixture: Dictionary) -> bool:
	profile_functions = _fixture.get("profile_functions",false)
	if _fixture.get("continuous_bands",false):
		write(host.controller.mods.root.path_join("Overrides/rat-continuous-bands.json"),JSON.stringify({"domain":"npc.relevance","path":"profiles","operation":"patch","entries":[{"id":"dungeon-ground","value":{"band_ns":0}}]}))
	if _fixture.get("instant_turning",false):
		var entries := []
		for entry: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/movement.json")).entries:
			entries.append({"id":entry.id,"value":{"turning":{"mode":"instant"}}})
		write(host.controller.mods.root.path_join("Overrides/rat-instant-turning.json"),JSON.stringify({"domain":"npc.movement","path":"profiles","operation":"patch","entries":entries}))
	if float(_fixture.get("motion_stride",0)) > 0:
		var profiles: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/movement.json"))
		var entries := []
		for entry: Dictionary in profiles.entries:
			var surface: Dictionary = entry.value.surface.duplicate(true)
			surface.probe_stride = float(_fixture.motion_stride)
			entries.append({"id":entry.id,"value":{"surface":surface}})
		write(host.controller.mods.root.path_join("Overrides/rat-kiting-stride.json"),JSON.stringify({"domain":"npc.movement","path":"profiles","operation":"patch","entries":entries}))
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry_layout.json")).entries[0].value.data
	if stage in ["kiting-one","frames-one"]:
		for source: Dictionary in data.population.sources:
			if source.placement == "placement-00001" and source.record == "record-00114": source.enabled = false
	data.arrivals.landings.append({"id":"rat-room-review","placement":"placement-00001","record":"record-00201","purpose":"geometry-review","frame":"classic-block-local-v1","forward":[-1,0,0],"guard":{"block":"packs/classic#block-1094","transform":{"frame":"classic-block-local-v1","position":[1408,-539,272],"position_unit":"classic-layout-integer","rotation":[0,0,0],"rotation_unit":"classic-angle-2048","scale":[1,1,1]},"payload_sha256":"761f5118289b237842045f110bca2d0b9384af55339e3a89950b3c1cae75818d"},"provenance":{"policy":"source-flat-geometry-review-v1","source_record":14366,"source_role":"decorative-210; nonexecuting review only","qualification":"Source rat room after U tables; no NPC relocation or stat change. Exact player support and clearance required."}})
	var route: Dictionary = data.arrivals.routes[1].duplicate(true)
	route.id = "rat-room-review"; route.default = route.id; data.arrivals.routes.append(route)
	write(host.controller.mods.root.path_join("Overrides/rat-kiting-layout.json"),JSON.stringify({"domain":"layout.inputs","path":"packs/ph","operation":"patch","entries":[{"id":"privateers-hold","value":{"data":data}}]}))
	write(host.controller.mods.root.path_join("Overrides/rat-kiting-scenario.json"),JSON.stringify({"domain":"session.scenarios","path":"catalog","operation":"patch","entries":[{"id":"privateers-hold-geometry","value":{"review_routes":[{"id":route.id,"label":"Rat room kiting"}]}}]}))
	return true
func before_population_entry() -> void: pass
func population_entry_label() -> String: return "Survey: Rat room kiting"
func population_checks() -> void:
	var expected := baseline_population_count()-(1 if stage == "kiting-one" else 0)
	check("rat comparison retains all other residents",expected,core.enemies._actors.size())
	check("rat comparison uses current physical bodies",expected,core.enemies.placement._bodies.size())
	check("construction work released",{},core.enemies._operations)
func population_gameplay() -> void:
	var scope: String = core.snapshot().session
	var ticket: Dictionary = core.world._ticket
	var narrow: Dictionary = shell.dungeon_assembly.actor_space(ticket)
	var full: Dictionary = shell.dungeon_assembly.readiness(ticket)
	check("narrow actor view preserves activation",full.activated,narrow.activated)
	check("narrow actor view preserves collision readiness",full.collision_ready,narrow.collision_ready)
	check("narrow actor view preserves actual space",shell.dungeon_assembly.placement_space(ticket),narrow.space)
	check("narrow actor view rejects stale ticket",false,shell.dungeon_assembly.actor_space({}).ok)
	for record: String in tracked_records():
		var source: Dictionary = core.world.population.state.sources.values().filter(func(s: Dictionary): return s.identity.placement == "placement-00001" and s.identity.record == record)[0]
		if source.status == "assigned": rats.append(source.actor)
	check("comparison selects expected actual rats",1 if stage == "kiting-one" else tracked_records().size(),rats.size())
	# Same authored centre in both cases; not computed from the remaining rat.
	circle_centre = Vector3(34.3,0,-7.0)
	key(KEY_CTRL,true); await tick(1,1.0/60.0); key(KEY_CTRL,false); await tick(2,1.0/60.0)
	core.enemies.placement.measure_motion = true
	shell.enemy_visuals.measure_process = true
	var activity_observer := func(event: Dictionary):
		if measuring and event.actor == core.player_actor: activity_commits += 1
	core.actors.activity_committed.connect(activity_observer)
	measuring = true; key(KEY_SHIFT,true)
	if profile_functions:
		check("function profiler has active debugger",true,EngineDebugger.is_active())
		EngineDebugger.send_message("rat-profile:begin",[])
		EngineDebugger.profiler_enable("servers",true,[512,true])
	# Keep the original gameplay digests comparable. The motion supplement also
	# captures the committed view origin and cadence before any draw interpolation.
	var player_steps := []
	for i in 720:
		if not core.snapshot().ready or not core.gates.simulation() or core.snapshot().status == "dead": break
		var position: Vector3 = shell.placement.snapshot().position
		var delta := circle_centre-position; delta.y = 0
		var yaw := rad_to_deg(atan2(delta.x,-delta.z))
		var look := InputEventMouseMotion.new(); look.position = host.get_viewport_rect().get_center()
		look.relative = Vector2(wrapf(yaw-shell.view.facing.x,-180,180)/float(shell.view._response.mouse_x),0)
		host.get_viewport().push_input(look); shell.view.advance(1.0/60.0)
		key(KEY_D,true); key(KEY_W,delta.length() > 4.2); key(KEY_S,delta.length() < 3.8)
		core.enemies.placement.motion_costs.clear()
		await tick(1,1.0/60.0)
		var poses := {}
		for actor: String in core.enemies.sensory_roster(scope): poses[actor] = core.enemies.placement.projection(scope,actor).position
		var state: Dictionary = Vectors.portable({"player":shell.placement.snapshot().position,"poses":poses,"sensing":core.sensing._tracks,"movement":core.movement._states,"combat":core.combat._states,"rng":core.randomness.snapshot()},scope,core.actors.definitions.content_ticket())
		trace.append(JSON.stringify(state).sha256_text()); detailed_trace.append(state)
		var motion: Dictionary = shell.ground.last
		var feedback: RefCounted = shell.ground.feedback
		player_steps.append(Vectors.encode({
			"sequence":motion.sequence,"gait":motion.gait.gait,"target":motion.gait.target_metres_per_second,
			"posture":motion.posture.actual,"pending_stand":motion.posture.pending_stand,
			"velocity":motion.performed_velocity,"voluntary":motion.voluntary_displacement,
			"passive":motion.passive_displacement,"distance":motion.surface_distance,
			"view":motion.view_position,"offset":motion.cosmetic_offset,
			"stride":feedback.phase,"steps":feedback.steps,"cues":feedback.cue_sequence}))
		if DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw
		var equivalent: Dictionary = visual_reference.verify(shell.enemy_visuals)
		visual_checks += equivalent.samples
		if not equivalent.ok and visual_difference.is_empty(): visual_difference = equivalent
	measuring = false; core.enemies.placement.measure_motion = false; core.enemies.placement.motion_costs.clear()
	core.actors.activity_committed.disconnect(activity_observer)
	if profile_functions:
		EngineDebugger.profiler_enable("servers",false)
		EngineDebugger.send_message("rat-profile:end",[])
	for code: Key in [KEY_SHIFT,KEY_D,KEY_W,KEY_S]: key(code,false)
	check("sustained kiting completes normal 60 Hz ticks",720,samples.size())
	check("actual running travels around room",true,samples.reduce(func(total: float,s: Dictionary): return total+s.travel,0.0) > 20.0)
	check("every compared rat actively pursues",true,rats.all(func(actor: String): return samples.filter(func(s: Dictionary): return s.pursuing.has(actor)).size() > 500))
	check("sustained kiting has no technical hold",true,core.gates.simulation() and shell._attack_recovery_packet.is_empty() and shell._player_recovery_packet.is_empty())
	check("native sprite properties match former calculations on each current frame",{},visual_difference)
	observations.visual_equivalence_samples = visual_checks
	observations.kiting = {"rats":rats,"samples":samples,"message":shell.message,"centre":str(circle_centre),"activity_commits":activity_commits}
	write(sandbox.path_join("kiting-behavior-trace.json"),JSON.stringify(trace))
	write(sandbox.path_join("kiting-behavior-detail.json"),JSON.stringify(detailed_trace))
	write(sandbox.path_join("kiting-player-steps.json"),JSON.stringify(player_steps,"",true,true))
	var settled: Dictionary = shell.ground.prepare_save_capture(scope)
	check("performed kiting activity settles at final boundary",true,settled.get("ok",false))
	var activity: Dictionary = core.actors.activity_projection(scope,core.player_actor)
	for key_: String in ["actor","session","revision","content","receipt","episode"]: activity.erase(key_)
	write(sandbox.path_join("kiting-activity-state.json"),JSON.stringify(Vectors.portable({"activity":activity,"rng":core.randomness.snapshot()},scope,core.actors.definitions.content_ticket())))
	if DisplayServer.get_name() != "headless":
		await frames(2); await RenderingServer.frame_post_draw
		host.get_viewport().get_texture().get_image().save_png(sandbox.path_join("rat-kiting-room.png"))
func tick(count := 1, delta := 0.05) -> void:
	for i in count:
		var previous: int = observations.get("update_compute",{}).get("total_usec",0)
		var position: Vector3 = shell.placement.snapshot().get("position",Vector3.ZERO)
		await super.tick(1,delta)
		if not measuring: continue
		var pursuing := []
		for actor: String in rats:
			if not core.sensing.projection(core.snapshot().session,actor).destination.is_empty(): pursuing.append(actor)
		samples.append({"usec":observations.update_compute.total_usec-previous,"phases":shell.update_costs.duplicate(),"motion":core.enemies.placement.motion_costs.duplicate(true),"travel":position.distance_to(shell.placement.snapshot().position),"position":str(shell.placement.snapshot().position),"pursuing":pursuing,"results":core.movement._result.get("actors",{}).duplicate(true)})
