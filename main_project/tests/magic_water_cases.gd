extends "res://tests/magic_traversal_cases.gd"
## Authored flooded PH chamber, published through normal LOC DATA. Real
## geometry, paid spells, MOVE motor, activity intake and native reconstruction.
func entry_state(previous: Dictionary, current: Dictionary, reason: String) -> void:
	if reason!="scope retiring": super.entry_state(previous,current,reason)

func key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new(); event.physical_keycode = code; event.keycode = code; event.pressed = pressed
	if code in [KEY_SHIFT,KEY_CTRL,KEY_ALT]: event.location = KEY_LOCATION_LEFT
	host.get_viewport().push_input(event)
func result() -> Dictionary:
	var r := super.result(); r.fixture = "magic-water-v1"; return r
func run(h: Control, input: Dictionary) -> Dictionary:
	if input.get("stage") != "invalid-breath": return await super.run(h,input)
	configure(h); host.set_physics_process(false); install_timed()
	host.controller.select_folder(input.classic_source)
	check("invalid breath policy rejects whole candidate",false,host.controller.prepared_content.ok)
	observations.publication = host.controller.prepared_content
	return result()
func install_timed() -> void:
	super.install_timed()
	var root: String = host.controller.mods.root.path_join("Mods/Timed")
	var path := root.path_join("layout.json")
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	layout.entries[0].value.data.context.water = [{"id":"water-review","pool":"water-review","surface":2.2,"bounds":[[10.0,0.001,-44.0],[15.0,2.2,-39.0]],"anchor":[12.75,2.1,-41.8],"priority":100,"source":{"kind":"project-authored-fixture"}}]
	write(path,JSON.stringify(layout))
	# Two independently learned source identities exercise overlap using the same
	# executable effect, without a second provider or direct source insertion.
	var extra_path := root.path_join("spells.json")
	var extra: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(extra_path))
	extra.entries.append(authored("review-water-breathing-spell","self","magic",[{"effect":"water-breathing","variant":"water-breathing.default","settings":{"duration":{"base":2 if stage == "expiry" else 100,"plus":0,"per_level":1}}}]))
	write(extra_path,JSON.stringify(extra))
	var scenario_path: String = host.controller.mods.root.path_join("Mods/Traversal/scenario.json")
	var scenario: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(scenario_path))
	scenario.entries[0].value.magic.grants.append({"spell":"review-water-breathing-spell","source":"water-fixture","protected":false})
	write(scenario_path,JSON.stringify(scenario))
	# A weather schedule is active behind the dungeon. It only drives
	# the authored sound layer. The flooded room retains its own light.
	var policy := {"weather":{"Woodlands":{}},"intervals":{"Woodlands":{"Thunder":[0.00125,0.00125]}},
		"layers":{"distant":{"area":"dungeon","condition":"storm","sounds":[350],"gain":0.15}},
		"water":{"blend":0,"fog":0.21,"attenuation":0.46}}
	for season in ["spring","summer","fall","winter"]: policy.weather.Woodlands[season] = {"Thunder":1}
	if stage=="basic":
		policy.zones = {"packs/ph#privateers-hold":[{"min":[10,2.2,-44],"max":[15,4.2,-39],"exposed":true,"precipitation":true}]}
	if stage in ["phase-native","phase-reader"]:
		# Offscreen schedule still splits the clock. The local cue alone
		# requires a daily draw, including before the first outdoor visit.
		policy.weather.Away = policy.weather.Woodlands.duplicate(true)
		policy.intervals = {"Away":policy.intervals.Woodlands}
		policy.profiles = {"Squall":"Thunder"}
		for season in policy.weather.Woodlands: policy.weather.Woodlands[season] = {"Squall":1}
	var patch := {"domain":"world.arrivals","path":"packs/ph","operation":"patch","entries":[{"id":"entrance","value":{"travel":policy}}]}
	write(host.controller.mods.root.path_join("Overrides/water-weather.json"),JSON.stringify(patch))
	if stage in ["lethal","invalid-breath"]:
		var package_path := root.path_join("mod.json")
		var package: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(package_path))
		package.content.append("breath.json"); package.capabilities.append("data.breath-policy-v1")
		write(package_path,JSON.stringify(package))
		write(root.path_join("breath.json"),JSON.stringify({"domain":"actor.breath","path":"policy","operation":"patch","entries":[{"id":"player","value":{"amount":1000,"decrement_usec":0 if stage == "invalid-breath" else 1250000,"provenance":{"fixture":"Explicit modded breath amount tests CHAR lethal boundary, not a direct health edit"}}}]}))
	host.controller.mods.rescan()

func movement_checks() -> void:
	var actor: String = core.player_actor
	var water: Dictionary = core.placement.traversal_water_context()
	observations.initial_water = water
	var view: Node = core.provider._lighting.get_node("Immersion")
	check("covered entry established immersed eye",true,view.immersed and view._camera.environment==view._overlay and view._overlay.fog_enabled)
	if stage=="basic" and DisplayServer.get_name()!="headless":
		var opening: Node = core.provider._lighting.get_node("Openings").get_child(0)
		var rain: CPUParticles3D = opening._precipitation
		check("one fixed local rain column",true,rain.local_coords and not opening.is_processing() and rain.amount==75 and rain.spread==0 and rain.gravity==Vector3.ZERO)
		check("drops end above the pool",true,rain.position.y<4.2 and rain.position.y-rain.lifetime*rain.initial_velocity_max>2.2)
	check("indoor storm and water override",true,core.climate.view.profile=="Thunder" and is_equal_approx(view._overlay.fog_density,0.21) and shell.environment_audio.live.has("distant") and not shell.environment_audio.live.has("rain"))
	var initial_end: int = core.climate.deadline
	var samples: int = view.samples
	check("unchanged eye reuses depth",true,view.refresh() and view.samples==samples)
	check("real LOC flooded chamber resolves",true,water.ok and water.swimming and water.submerged)
	if not water.ok or not water.swimming: return
	check("real swim motor commits",true,step_motion().ok)
	check("swimming is the actual MOVE authority","swimming",core.placement.snapshot().physical.mode)
	var maximum: int = core.actors.vital_projection(core.snapshot().session,actor).maximum.breath
	var initial: int = core.actors._actors[actor].record.breath.reserve
	check("fresh ordinary reserve uses CHAR maximum",maximum,initial)
	if stage == "lethal":
		var result := step_motion(80)
		observations.lethal_step = result
		check("modded zero breath reaches actual confirmed death","dead",core.snapshot().status)
		check("drowning retains current death fact",true,not core.actors._actors[actor].record.get("lethal",{}).get("dead",{}).is_empty())
		check("drowning is not an active completed processing tree",{},core.actors._actors[actor].record.lethal.events)
		return
	check("submerged consumption advances",true,step_motion(80).ok)
	check("committed weather advances under water",true,core.climate.deadline>initial_end and view.immersed)
	if stage=="basic" and DisplayServer.get_name()!="headless": await shot("storm-immersed")
	var reserve: int = core.actors._actors[actor].record.breath.reserve
	check("DFU cadence consumes actual reserve",initial-1,reserve)
	var phase: int = core.actors._actors[actor].record.activity.breath.decrement_usec
	check("fractional consumption phase retained",true,phase > 0 and phase < 1250000)
	check("no private breath draws/results remain after acknowledgement",{},core.actors.activity.pending)
	if stage == "expiry":
		await water_expiry()
		return
	if stage == "phase-native":
		await water_native(true)
		return
	var before: Vector3 = core.placement._actor.position
	var feedback: RefCounted = shell.ground.feedback
	var phase_before: float = feedback.phase
	var cues_before: int = feedback.cue_sequence
	check("neutral swimming holds actual depth",true,step_motion(5).ok and absf(core.placement._actor.position.y-before.y)<0.0001)
	check("idle has no strokes",cues_before,feedback.cue_sequence)
	var origin: Vector3 = core.placement._actor.position
	key(KEY_W,true); check("ordinary swim intent commits",true,step_motion(6).ok); key(KEY_W,false)
	var ordinary_distance: float = origin.distance_to(core.placement._actor.position)
	check("flooded motion feeds strokes without gait distance",true,shell.ground.last.get("stroke_distance",0)>0 and shell.ground.last.surface_distance==0 and feedback.phase==phase_before)
	await cast_checked("starter-water-walking")
	var caps: Dictionary = preload("res://scripts/magic/traversal.gd").capabilities(core.timed_effects,actor)
	check("Water Walking source is independently active",true,caps.water_walking and not caps.water_breathing)
	check("Water Walking creates no solid water floor",true,core.placement.traversal_water_context().submerged and core.placement.snapshot().physical.mode == "swimming")
	origin = core.placement._actor.position
	key(KEY_W,true); check("water-walking swim intent commits",true,step_motion(6).ok); key(KEY_W,false)
	var walking_distance: float = origin.distance_to(core.placement._actor.position)
	var expected_ratio: float = 1.0/(float(core.actors.ground_capabilities(core.snapshot().session,actor).swimming)/200.0+0.25)
	check("real swim speed substitutes standing Walk exactly",true,ordinary_distance > 0.0 and absf(walking_distance/ordinary_distance-expected_ratio)<0.02)
	await cast_checked("starter-water-breathing")
	await cast_checked("review-water-breathing-spell")
	reserve = core.actors._actors[actor].record.breath.reserve
	check("protection does not fabricate an activation refill",true,reserve < maximum)
	check("protected real submersion advances",true,step_motion(90).ok)
	check("Water Breathing freezes actual reserve",reserve,core.actors._actors[actor].record.breath.reserve)
	var records: Dictionary = core.timed_effects._states[actor]
	var sources: Array = records.values().filter(func(r: Dictionary): return r.model.action == "water-breathing")
	check("two genuine independent spell contributions",2,sources.size())
	selected_remove([sources[0].id],"water-remove-first")
	check("ending one source preserves protection",true,preload("res://scripts/magic/traversal.gd").capabilities(core.timed_effects,actor).water_breathing)
	check("nonlast source cannot refill breath",reserve,core.actors._actors[actor].record.breath.reserve)
	if stage == "native": await water_native()
	records = core.timed_effects._states[core.player_actor]
	var last: Array = records.values().filter(func(r: Dictionary): return r.model.action == "water-breathing")
	selected_remove([last[0].id],"water-remove-last")
	check("genuine last-source end underwater grants full reserve",maximum,core.actors._actors[core.player_actor].record.breath.reserve)
	check("last-source consumption starts once",true,step_motion(80).ok)
	check("post-protection ordinary reserve depletes",maximum-1,core.actors._actors[core.player_actor].record.breath.reserve)
	if stage == "native": return # The controlled fresh-entry refill provider is intentionally absent after native load.
	await cast_checked("starter-water-breathing")
	await cast_checked("starter-levitation")
	check("levitation still observes actual underwater breathing",true,step_motion().ok and core.placement.traversal_water_context().submerged)
	var ascent_start: Vector3 = core.placement.frame_position()
	var epoch: int = shell.action_input._epoch
	var deadline: int = core.climate.deadline
	key(KEY_SPACE,true); check("actual ascent leaves water",true,step_motion(30).ok); key(KEY_SPACE,false)
	observations.ascent = [ascent_start,core.placement.frame_position(),epoch,shell.action_input._epoch,deadline,core.climate.deadline,view.samples]
	check("weather splits preserve continuous ascent",true,core.climate.deadline>deadline and epoch==shell.action_input._epoch)
	check("committed ascent clears immersion",true,view.refresh() and not view.immersed)
	# The overlay is released in Immersion._process. Consecutive physics
	# ticks during catch-up can both precede the first presentation pass.
	var before_draw := Engine.get_process_frames()
	await frames(2)
	observations.after_physics = [Engine.get_process_frames()-before_draw,view._camera.environment==null,view._blend,core.climate.view.profile]
	await host.get_tree().process_frame
	await host.get_tree().process_frame
	observations.after_presentation = [Engine.get_process_frames()-before_draw,view._camera.environment==null,view._blend,core.climate.view.profile]
	check("ascent restores current local atmosphere",true,view._camera.environment==null and core.climate.view.profile=="Thunder")
	check("physical breathing point is now in air",false,core.placement.traversal_water_context().submerged)
	reserve = core.actors._actors[core.player_actor].record.breath.reserve
	clear_traversal("water-breathing")
	check("last source ending in air grants no extra reserve",reserve,core.actors._actors[core.player_actor].record.breath.reserve)
	if stage == "recall": await water_recall()
	if DisplayServer.get_name() != "headless": await frames(2); await shot("water-real-swimming")
	clear_traversal()
	check("water source processing releases",true,core.timed_effects.capture_ready())

func water_recall() -> void:
	await cast_checked("starter-recall")
	shell.sync_magic_choices()
	check("real paid Recall picker opens from flight","recall",shell.windows.top().data.kind)
	check("dry anchor captures through stock choice",true,shell.respond_magic_choice(shell.windows.top(),"anchor").ok)
	var anchor: Dictionary = core.recall.current_anchor()
	check("paid Recall recovery resumes after choice",true,tick(100).ok)
	check("neutral frame accepts fresh contextual controls after UI handoff",true,step_motion().ok)
	key(KEY_CTRL,true); check("contextual descent reaches submerged pose",true,step_motion(30).ok); key(KEY_CTRL,false)
	clear_traversal("levitation")
	var departure_step := step_motion()
	observations.recall_swim_departure = {"step":departure_step,"water":core.placement.traversal_water_context(),"pose":core.placement.snapshot(),"input":shell.action_input.held("crouch")}
	check("departure re-enters the actual swim motor",true,departure_step.ok and core.placement.snapshot().physical.mode == "swimming")
	await cast_checked("starter-recall"); shell.sync_magic_choices()
	var before: Dictionary = core.actors._actors[core.player_actor].record.current.duplicate(true)
	var breath: Dictionary = core.actors._actors[core.player_actor].record.breath.duplicate(true)
	var arrived: Dictionary = shell.respond_magic_choice(shell.windows.top(),"teleport")
	check("swimming departure reaches dry anchor",true,arrived.ok)
	check("dry arrival uses current full land capsule",true,absf(core.placement._shape.shape.height-1.8)<0.00001)
	check("dry unsupported arrival falls instead of swimming","airborne",core.placement.snapshot().physical.mode)
	check("arrival uses the anchored physical position",true,core.placement._actor.position.distance_to(Vector3(anchor.position[0],anchor.position[1],anchor.position[2]))<0.0001)
	check("arrival retains current paid pools",before,core.actors._actors[core.player_actor].record.current)
	check("arrival retains current breath",breath,core.actors._actors[core.player_actor].record.breath)

func water_native(phase_only := false) -> void:
	var map_ready: Dictionary = core.automap.ensure()
	check("current automap visit prepared for native capture",true,map_ready.ok)
	if not map_ready.ok: return
	var actor: String = core.player_actor
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	var breath: Dictionary = core.actors._actors[actor].record.breath.duplicate(true)
	var effects: Dictionary = core.timed_effects.persistence.capture_state()
	var phase: int = core.actors._actors[actor].record.activity.breath.get("decrement_usec",0)
	var slot := await save_named("Underwater active protection")
	check("actual underwater save commits",true,not slot.is_empty())
	if slot.is_empty(): observations.save_failure = {"message":shell.message,"state":core.snapshot()}; return
	if phase_only:
		write(sandbox.path_join("water-native.json"),JSON.stringify({"slot":slot,"reserve":breath.reserve,"phase":phase,"end":core.climate.deadline,"timestamp":core.calendar.query().timestamp}))
	if shell.save_picker.active(): shell.save_picker.back()
	if shell.windows.top().get("window") == "pause": shell.windows.close(shell.windows.top().id)
	_native_origin = core.snapshot().session; _pause_native = true
	await load_slot(slot)
	check("underwater native reconstruction ready",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.load_failure = {"message":shell.message,"state":core.snapshot()}; return
	check("restore does not refill protected reserve",preload("res://scripts/save/bounded_json.gd").normalize(breath),core.actors._actors[actor].record.breath)
	check("restore rebuilds current magical sources without activation",effects.states.get(actor,{}).size(),core.timed_effects._states.get(actor,{}).size())
	check("restore preserves real swimming mode","swimming",core.placement.snapshot().physical.mode)
	var restored: Node = core.provider._lighting.get_node("Immersion")
	check("underwater restore ready before simulation",true,restored.immersed and restored._camera.environment==restored._overlay)
	if phase_only:
		check("unprotected native phase restores exactly",phase,core.actors._actors[actor].record.activity.breath.get("decrement_usec",0))
		check("restored ordinary breath interval advances",true,step_motion(70).ok)
		check("restored phase reaches exactly the next decrement",int(breath.reserve)-1,core.actors._actors[actor].record.breath.reserve)

func water_reader() -> void:
	var expected: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(sandbox.path_join("water-native.json")))
	_pause_native = true
	_native_origin = ""
	await load_slot(expected.slot)
	check("cold underwater session",true,core.snapshot().ready)
	if not core.snapshot().ready:
		observations.failure = shell.message
		return
	var view: Node = core.provider._lighting.get_node("Immersion")
	var record: Dictionary = core.actors._actors[core.player_actor].record
	check("cold cover includes immersion",true,view.immersed and view._camera.environment==view._overlay and view._overlay.fog_enabled)
	check("cold exact breath and phase",true,expected.reserve==record.breath.reserve and expected.phase==record.activity.breath.decrement_usec)
	check("cold exact clock and weather",true,core.calendar.query().timestamp==expected.timestamp and core.climate.deadline==expected.end)
	check("daily alias and offscreen interval retained",true,core.world._state.weather.get("daily_profiles")=={"Woodlands":"Thunder"} and core.climate.view.weather=="Squall" and core.world._state.weather.intervals.has("Away") and shell.environment_audio.live.has("distant"))
	check("cold continued swim",true,step_motion(70).ok)
	check("one decrement after cold swim",int(expected.reserve)-1,core.actors._actors[core.player_actor].record.breath.reserve)

func advance_to_due(timestamp: int) -> bool:
	for index in 120:
		if int(core.calendar.query().timestamp) >= timestamp: return true
		var stepped := tick(1000)
		if not stepped.ok: observations.expiry_failure = stepped; return false
	return false

func water_expiry() -> void:
	var actor: String = core.player_actor
	var maximum: int = core.actors.vital_projection(core.snapshot().session,actor).maximum.breath
	await cast_checked("starter-water-breathing")
	await cast_checked("review-water-breathing-spell")
	var reserve: int = core.actors._actors[actor].record.breath.reserve
	var sources: Array = core.timed_effects._states[actor].values().filter(func(r: Dictionary): return r.model.action == "water-breathing")
	sources.sort_custom(func(a,b): return core.timed_effects._due(a)<core.timed_effects._due(b))
	check("natural overlapping sources are distinct",2,sources.size())
	check("real TIME reaches first underwater expiry",true,advance_to_due(core.timed_effects._due(sources[0])))
	check("first natural expiry preserves remaining protection",true,preload("res://scripts/magic/traversal.gd").capabilities(core.timed_effects,actor).water_breathing)
	check("first natural expiry does not refill reserve",reserve,core.actors._actors[actor].record.breath.reserve)
	check("real TIME reaches last underwater expiry",true,advance_to_due(core.timed_effects._due(sources[1])))
	check("last natural underwater expiry refills once",maximum,core.actors._actors[actor].record.breath.reserve)
	check("natural expiry leaves no processing receipts",true,core.timed_effects.capture_ready())
	check("ordinary reserve resumes after natural expiry",true,step_motion(80).ok)
	check("natural expiry cannot keep refilling",maximum-1,core.actors._actors[actor].record.breath.reserve)
	await cast_checked("starter-water-breathing")
	await cast_checked("starter-levitation")
	check("real hover starts before air expiry",true,step_motion().ok)
	key(KEY_SPACE,true); check("actual flight reaches air for expiry",true,step_motion(30).ok); key(KEY_SPACE,false)
	check("expiry pose is physically in air",false,core.placement.traversal_water_context().submerged)
	reserve = core.actors._actors[actor].record.breath.reserve
	var water_record: Dictionary = core.timed_effects._states[actor].values().filter(func(r: Dictionary): return r.model.action == "water-breathing")[0]
	var flight_record: Dictionary = core.timed_effects._states[actor].values().filter(func(r: Dictionary): return r.model.action == "levitation")[0]
	check("TIME expires genuine final breath source in air",true,advance_to_due(core.timed_effects._due(water_record)))
	check("natural air expiry grants no reserve",reserve,core.actors._actors[actor].record.breath.reserve)
	check("TIME expires genuine final flight source",true,advance_to_due(core.timed_effects._due(flight_record)))
	check("real physics resumes after flight expiry",true,step_motion().ok)
	check("natural flight expiry leaves no hover","airborne",core.placement.snapshot().physical.mode)
	check("fresh expired-flight descent has bounded new momentum",true,core.placement.air.velocity.y<0.0 and core.placement.air.velocity.y> -1.0)
