extends "res://tests/ph_population_play_cases.gd"
## Ordinary source population, current owner flight and independent native checks.
const FlightVectors = preload("res://scripts/save/native_vectors.gd")
var flight_actor := ""
var flight_samples := []
var flight_valid := true
var height_detour := false
var flight_branches := []
func before_population_prepare(_fixture: Dictionary) -> bool:
	if stage == "flight-doors":
		write(host.controller.mods.root.path_join("Overrides/flight-lock.json"),JSON.stringify({"domain":"loc.mechanisms","path":"layouts","operation":"patch","entries":[{"id":"privateers-hold","value":{"overrides":{"placement-00001/record-00072":{"model":55003,"raw_lock":0,"lock":2}}}}]}))
	return true
func population_entry_label() -> String: return "Explore Privateer's Hold"
func before_population_entry() -> void:
	core.enemies.faults.before_commit = func():
		var bindings: Dictionary = shell.dungeon_assembly._committed.bindings
		var source := {}
		for key: String in bindings:
			if key in ["placement-00001/record-00003","placement-00001/record-00006","placement-00001/record-00103","placement-00001/record-00111","placement-00001/record-00116","placement-00001/record-00298","placement-00001/record-00206"]: source[key] = bindings[key]
		var door_geometry := {}
		for key: String in shell.dungeon_assembly.mechanism_owner()._states:
			var s: Dictionary = shell.dungeon_assembly.mechanism_owner()._states[key]
			if s.ordinary: door_geometry[key] = {"centre":s.node.global_transform*s.centre,"size":s.box.size,"transform":s.node.global_transform,"lock":s.lock,"model":bindings[key].record.model_id,"raw_lock":bindings[key].record.trigger_starting_lock}
		write(sandbox.path_join("flight-source-geometry.json"),JSON.stringify(FlightVectors.encode({"sources":source,"doors":door_geometry}),"  "))
func population_gameplay() -> void:
	var sources: Array = core.world.population.state.sources.values().filter(func(s: Dictionary): return s.status == "assigned" and s.archetype == "dungeon-bat")
	check("all six original bat sources commit",6,sources.size())
	for source: Dictionary in sources:
		var policy: Dictionary = core.movement.profile(source.actor)
		check("stock bat retains independent door refusal "+source.id,[false,false],[policy.value.open_doors,policy.value.bash_doors])
		var pose: Dictionary = core.enemies.placement.sensory_pose(core.snapshot().session,source.actor,core.world._ticket)
		check("normal full-height bat capsule "+source.id,[1.6,0.4],[snapped(pose.shape.height,0.001),snapped(pose.shape.radius,0.001)])
	observations.flight_sources = sources
	if stage == "flight":
		stock_enemy_traits()
		await imp_detour()
	if stage in ["flight-doors","flight-writer"]: await source_door_course(sources)

## A historical point below the floor forces ordinary blocked pursuit.
## Keep the actual imp, door owner, simulation and full collision volume.
func imp_detour() -> void:
	var scope: String = core.snapshot().session
	for source: Dictionary in core.world.population.state.sources.values():
		if source.status == "assigned" and source.archetype == "dungeon-imp":
			flight_actor = source.actor
			break
	check("original imp available",true,not flight_actor.is_empty())
	if flight_actor.is_empty(): return
	var placement: Node = core.enemies.placement
	var start: Vector3 = placement.projection(scope,flight_actor).position
	remember(flight_actor,start+Vector3(1,-10,0))
	var counts := []
	placement.measure_motion = true
	for step in 75:
		placement.motion_costs.clear()
		await tick(1,1.0/60.0)
		var cost: Dictionary = placement.motion_costs.get(flight_actor,{})
		if cost.get("searches",0) > 0: counts.append([cost.candidates,cost.segments])
		if not counts.is_empty(): break
	placement.measure_motion = false
	placement.motion_costs.clear()
	observations.imp_avoidance = {"actor":flight_actor,"candidates_and_segments":counts,"start":str(start),"end":str(placement.projection(scope,flight_actor).position)}
	check("real door-capable imp takes the bounded search",true,not counts.is_empty() and counts[0][0] > 0 and counts[0][0] <= 19)
	check("imp stays at full valid capsule",true,flight_valid)
	flight_actor = ""

func stock_enemy_traits() -> void:
	var scope: String = core.snapshot().session
	var defenses: Dictionary = core.magic.definitions.query("magic.health","profiles","default").record.value.value
	var seen := {}
	for source: Dictionary in core.world.population.state.sources.values():
		var id: String = source.archetype
		if seen.has(id): continue
		var actor: String = source.actor
		var body: Dictionary = core.enemies.utility_actor(scope,actor)
		var policy: Dictionary = core.movement.profile(actor).value
		var stats: Dictionary = core.actors.movement_capabilities(scope,actor)
		var magic: Dictionary = core.actors.magic_defender(scope,actor,defenses)
		if not body.ok or not stats.ok or not magic.ok:
			check("qualified traits "+id,true,false)
			return
		var expected: Dictionary = {"dungeon-imp":70,"dungeon-bat":70,"dungeon-rat":45,"dungeon-skeleton":70,"dungeon-orc":50,"dungeon-orc-shaman":50,"dungeon-thief":58,"dungeon-archer":53,"dungeon-rogue":50,"dungeon-grizzly-bear":70,"dungeon-nightblade":50,"dungeon-warrior":47}
		var counters := ["invisibility","chameleon","shadow"] if id in ["dungeon-imp","dungeon-skeleton"] else []
		var pace: float = float(policy.speed)+float(stats.speed)*float(policy.speed_per_point)
		var doors: bool = id not in ["dungeon-rat","dungeon-bat","dungeon-grizzly-bear"]
		check("pace from live Speed "+id,true,is_equal_approx(0.025*(150+int(expected[id])),pace))
		check("door profile "+id,[doors,doors],[policy.open_doors,policy.bash_doors])
		check("concealment counters "+id,counters,body.counters)
		check("innate career resistance "+id,{"dungeon-rat":68,"dungeon-orc":64}.get(id,0),int(magic.career.resistance))
		seen[id] = {"pace":pace,"counters":body.counters,"career":magic.career,"doors":doors}
	check("both flying archetypes present",true,seen.has_all(["dungeon-bat","dungeon-imp"]))
	observations.traits = seen

func remember(actor: String, destination: Vector3) -> void:
	# One explicitly controlled historical clue per approach. The production
	# sensing owner expires it normally; blocked probes cannot refresh awareness.
	var sensing: RefCounted = core.sensing
	sensing._policy = sensing._profiles[actor]
	var clue: Dictionary = sensing._observation("sight","exact",destination,int(core.calendar.query().timestamp)/60000)
	clue.simulation_ns = sensing._elapsed-1
	clue.observer = actor; clue.target = core.player_actor; clue.layout_ticket = core.world._ticket.duplicate(true)
	sensing._accept(sensing._track(actor,core.player_actor),clue)
	sensing._targets[actor] = core.player_actor

func source_door_course(sources: Array) -> void:
	play_doors = shell.dungeon_assembly.mechanism_owner(); play_doors.set_physics_process(false)
	flight_actor = sources.filter(func(s: Dictionary): return s.identity.record == "record-00003")[0].actor
	var scope: String = core.snapshot().session
	var door: Dictionary = play_doors._states["placement-00001/record-00094"]
	var centre: Vector3 = door.node.global_transform*door.centre
	var normal: Vector3 = door.node.global_basis.z
	var start: Vector3 = core.enemies.placement.projection(scope,flight_actor).position
	check("source bat begins above the full-height header limit",true,start.y+0.8 > centre.y+door.box.size.y*0.5)
	var high_clue := centre+normal*3.8; high_clue.y = start.y
	remember(flight_actor,high_clue)
	var clue_time: int = core.sensing._tracks[flight_actor][core.player_actor].observation.simulation_ns
	var revision: int = door.revision
	await tick(100)
	var pose: Vector3 = core.enemies.placement.projection(scope,flight_actor).position
	check("closed unlocked source door blocks stock bat",true,(pose-centre).dot(normal) < -0.45)
	check("stock bat cannot mutate unlocked door",[false,revision],[door.open,door.revision])
	check("blocked route cannot refresh historical clue",clue_time,core.sensing._tracks[flight_actor][core.player_actor].observation.simulation_ns)
	var locked: Dictionary = play_doors._states["placement-00001/record-00072"]
	var locked_centre: Vector3 = locked.node.global_transform*locked.centre
	var locked_revision: int = locked.revision
	remember(flight_actor,locked_centre+Vector3.LEFT*3.5)
	await tick(80)
	if stage == "flight-doors": check("stock bat cannot open or bash guarded locked source door",[2,false,locked_revision],[locked.lock,locked.open,locked.revision])
	check("stock bat offers no bash intent",false,core.movement._bash_intents.has(flight_actor))
	# Controlled door-owner activation isolates aperture routing. The separate
	# play course exercises player input; this does not claim a player activation.
	check("real source door owner begins opening",true,play_doors._begin(door).ok)
	var aperture: Dictionary = play_doors.npc_opening(scope,core.world._ticket,centre)
	check("opening uses original frame",true,not aperture.is_empty() and aperture.frame.origin.is_equal_approx(centre))
	remember(flight_actor,high_clue)
	await tick(30)
	check("source door settles open",true,door.open and door.motion.is_empty())
	check("swinging the leaf never moves the aperture",aperture,play_doors.npc_opening(scope,core.world._ticket,centre))
	var passes := 0
	for side: int in [1,-1,1,-1]:
		var clue := centre+normal*3.8*float(side); clue.y = start.y
		remember(flight_actor,clue)
		var crossed := false
		for step in 180:
			await tick()
			pose = core.enemies.placement.projection(scope,flight_actor).position
			if stage == "flight-writer" and flight_branches.is_empty() and absf((pose-centre).dot(normal)) < 0.15:
				await save_flight("inside-open-source-doorway")
			if (pose-centre).dot(normal)*side > 0.65: crossed = true; break
		check("actual full-height source doorway pass "+str(passes),true,crossed)
		if not crossed:
			observations.flight_blockage = {"pose":str(pose),"clue":str(clue),"movement":str(core.movement._states.get(flight_actor,{})),"sensing":str(core.sensing.movement_intent(scope,flight_actor))}; break
		passes += 1
	check("source aperture supports both directions repeatedly",4,passes)
	check("height-aware full-body route was used",true,height_detour)
	check("every sampled flight capsule remains physically valid",true,flight_valid)
	observations.flight_door = {"key":door.key,"source_start":str(start),"centre":str(centre),"passes":passes,"height_detour":height_detour,"samples":flight_samples.duplicate(true)}
	observations.flight_primary_phases = observations.update_phase_totals.duplicate(true)
	if stage == "flight-doors" and passes == 4: await closing_source_door(door,centre,normal)
	if stage == "flight-writer" and passes == 4:
		check("ordinary flight crosses a native-saveable open aperture",true,not flight_branches.is_empty())
		await save_flight("clear-active-air")
		write(sandbox.path_join("population-expected.json"),Bundle.json_bytes({"branches":flight_branches}).get_string_from_utf8())
	flight_actor = ""

func closing_source_door(door: Dictionary, centre: Vector3, normal: Vector3) -> void:
	var scope: String = core.snapshot().session
	var spacing: float = core.movement.profile(flight_actor).value.spacing
	remember(flight_actor,centre+normal*spacing)
	await tick(55)
	check("ordinary pursuit can pause with full body in the source aperture",true,core.enemies.placement.current_box_occupied(scope,core.world._ticket,door.node.get_parent().global_transform*door.base*Transform3D(Basis.IDENTITY,door.centre),door.box.size))
	check("source door starts ordinary closing",true,play_doors._begin(door).ok)
	check("closing stops guidance immediately",{},play_doors.npc_opening(scope,core.world._ticket,centre))
	check("ordinary moving door remains nonblocking",0,door.body.collision_layer)
	await tick(30)
	check("closing waits for current airborne occupant",[false,true,0],[door.open,door.pending,door.body.collision_layer])
	check("pending closure does not attract pursuers",{},play_doors.npc_opening(scope,core.world._ticket,centre))
	check("closing never embeds the full flying capsule",true,flight_valid)
	remember(flight_actor,centre+normal*5)
	await tick(55)
	check("departure restores ordinary closed collision",[false,false,1],[door.open,door.pending,door.body.collision_layer])

func save_flight(label: String) -> void:
	var scope: String = core.snapshot().session
	var hold: int = core.gates.acquire("flight-save-observation",scope,["simulation","input"])
	check("flight settles performed player activity "+label,true,shell.ground.prepare_save_capture(scope).ok)
	check("full-height active air state can capture "+label,true,core.movement.native_capture().ok)
	check("living air MOVE capture succeeds "+label,true,population_snapshot().movement.get("ok",false))
	var snapshot := population_snapshot()
	var payloads := {"base/mechanisms":play_doors.snapshot()}
	for name: String in ["character","world","movement","item","rules","npc","corpse","interaction"]:
		payloads["base/"+name] = snapshot["actor" if name == "character" else name].get("payload",{}).duplicate(true)
	var links := preload("res://scripts/combat/npc_native_links.gd")
	var valid: Dictionary = shell.placement.persistence.save_validate_links(payloads)
	if valid.ok: valid = links.validate(payloads,core.items.definitions)
	check("living air owner links agree "+label,true,valid.ok)
	if not valid.ok:
		observations.link_failure = valid
		core.gates.release(hold,"flight-save-observation")
		return
	var bad := payloads.duplicate(true)
	bad["base/rules"].owners.motion.states[flight_actor].mode = "ground"
	check("native body and tactical air mode cannot disagree "+label,false,links.validate(bad,core.items.definitions).ok)
	bad = payloads.duplicate(true)
	# MOVE stores the settled body and sequence. Completed requests are released.
	bad["base/movement"].npcs[flight_actor].body.locomotion = "ground"
	check("native current air body cannot be relabeled ground "+label,false,shell.placement.persistence.save_validate_links(bad).ok)
	var identity: Dictionary = await save_named(label)
	check("living air generation publishes "+label,true,not identity.is_empty())
	flight_branches.append({"label":label,"identity":identity,"state":population_snapshot(),"open_door":"placement-00001/record-00094"})
	if shell.save_picker != null and shell.save_picker.active(): shell.save_picker.back()
	if shell.windows.top().get("window") == "pause": shell.render(); select_control("Resume")
	if DisplayServer.get_name() != "headless" and label == "inside-open-source-doorway": shell.render(); await frames(3); await population_previews()
	core.gates.release(hold,"flight-save-observation")

func tick(count := 1, delta := 0.05) -> void:
	for step in count:
		await super.tick(1,delta)
		if flight_actor.is_empty(): continue
		var body: Dictionary = core.enemies.placement._bodies.get(flight_actor,{})
		if body.is_empty(): flight_valid = false; continue
		var policy: Dictionary = core.movement.profile(flight_actor)
		flight_valid = flight_valid and body.motor.contact_volume_clear(body.node.get_world_3d().direct_space_state,body.motor._shape.shape,body.node.global_position,policy.value.surface)
		height_detour = height_detour or not core.movement._states.get(flight_actor,{}).get("air_route",[]).is_empty()
		flight_samples.append([body.node.position.x,body.node.position.y,body.node.position.z])
		if flight_samples.size()%20 == 0: write(sandbox.path_join("flight-progress.json"),JSON.stringify({"ticks":flight_samples.size(),"position":str(body.node.position),"state":str(core.movement._states.get(flight_actor,{})),"valid":flight_valid,"ready":core.snapshot().ready}))
