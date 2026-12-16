extends "res://tests/ph_population_type_cases.gd"
## Actual player path/input, source bat sensing/melee, airborne death and custody.
var populated_bat_loot := false
var bat_hits := []
var player_opened_bat_door := false
func before_population_prepare(_fixture: Dictionary) -> bool:
	if stage == "flight-death":
		# Explicit controlled player weapon definition isolates death at the first
		# physical hurt. The actual bat body/vitals/pose and attack pipeline stay stock.
		write(host.controller.mods.root.path_join("Overrides/flight-death-weapon.json"),JSON.stringify({"domain":"combat.physical","path":"profiles","operation":"patch","entries":[{"id":"dfu-item-122","value":{"range":[40,40]}}]}))
	populated_bat_loot = stage == "flight-play-loot"
	if populated_bat_loot:
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/dungeon_enemies.json"))
		var entry: Dictionary = data.entries.filter(func(e: Dictionary): return e.id == "dungeon-orc-loadout")[0].value.entries[0].duplicate(true)
		entry.equipped = false
		write(host.controller.mods.root.path_join("Overrides/bat-possession.json"),JSON.stringify({"domain":"npc.archetypes","path":"catalog","operation":"patch","entries":[{"id":"dungeon-bat-loadout","value":{"entries":[entry]}}]}))
	return true
func population_entry_label() -> String: return "Survey: Upper central hall"
func population_gameplay() -> void:
	play_doors = shell.dungeon_assembly.mechanism_owner(); play_doors.set_physics_process(false)
	await equip_population_weapon("dfu-item-122")
	var scope: String = core.snapshot().session
	var selected: Dictionary = core.world.population.state.sources.values().filter(func(s: Dictionary): return s.identity.placement == "placement-00001" and s.identity.record == "record-00003")[0]
	review_actor = selected.actor
	check("combat uses the preserved actual fixed bat","dungeon-bat",selected.archetype)
	contact_observer = func(e: Dictionary):
		if e.actor == review_actor or e.target == review_actor:
			bat_hits.append(e.duplicate(true))
			if e.target == review_actor and e.component.get("death",false):
				observations.air_death = observations.get("last_living_air",{}).duplicate(true)
	core.physical.component_settled.connect(contact_observer)
	routes = PopulationRoutes.new(); routes.host = host; routes.shell = shell; routes.core = core; routes.sandbox = sandbox
	var destination: Vector3 = core.enemies.placement.projection(scope,review_actor).position
	var original_player: Vector3 = shell.placement.snapshot().position
	var path: Array = routes.plan(destination,1.6)
	observations.bat_player_route = routes.observations.route_plan.duplicate(true)
	check("actual player has a floor route to the original upper bat",true,not path.is_empty())
	if path.is_empty(): return
	play_doors.cue.connect(_source_door_cue)
	check("stock player walks the source route",true,await walk_population_path(path,review_actor))
	play_doors.cue.disconnect(_source_door_cue)
	check("stock player input opens the actual bat-room door",true,player_opened_bat_door)
	if not core.snapshot().ready or not core.gates.simulation(): observations.bat_route_failure = shell.message; return
	await perception_occlusion()
	if stage != "flight-death":
		var passage: Dictionary = play_doors._states["placement-00001/record-00263"]
		var passage_centre: Vector3 = passage.node.global_transform*passage.centre
		var passage_normal: Vector3 = passage.node.global_basis.z
		var outside := original_player # An independently walked, physically valid endpoint.
		var return_path: Array = routes.plan(outside,0.6)
		observations.bat_return_route = routes.observations.route_plan.duplicate(true)
		check("actual player can return through its opened source doorway",true,not return_path.is_empty() and await walk_population_path(return_path))
		var followed := false
		for step in 220:
			await tick()
			var enemy: Vector3 = core.enemies.placement.projection(scope,review_actor).position
			if (enemy-passage_centre).dot(passage_normal) > 0.65: followed = true; break
		check("actual bat resumes and follows through player-opened aperture",true,followed)
		for attempt in 400:
			face_enemy(review_actor)
			var enemy: Vector3 = core.enemies.placement.projection(scope,review_actor).position
			var distance: float = shell.placement.snapshot().position.distance_to(enemy)
			key(KEY_W,distance > 1.85); key(KEY_S,false)
			await tick()
			if bat_hits.any(func(e: Dictionary): return e.actor == review_actor and e.component.actual_loss > 0): break
		key(KEY_W,false); await tick()
		check("real bat melee damages the actual player",true,bat_hits.any(func(e: Dictionary): return e.actor == review_actor and e.component.actual_loss > 0))
		await save_branch("living-source-bat")
	await equip_population_armor()
	if stage != "flight-death":
		check("stock Enhanced AI preference applies Off for controlled close-combat continuation",true,host.apply_npc_setting("npc/enhanced_combat_ai",false).ok and not core.sensing.enhanced)
		var chase: Array = routes.plan(core.enemies.placement.projection(scope,review_actor).position,1.5)
		observations.bat_chase_route = routes.observations.route_plan.duplicate(true)
		check("stock player has a physical return route to the pursuing bat",true,not chase.is_empty() and await walk_population_path(chase))
		check("stock Enhanced AI preference restores On for the airborne fight",true,host.apply_npc_setting("npc/enhanced_combat_ai",true).ok and core.sensing.enhanced)
		# Restore the normal standing combat posture after the route.
		if shell.ground.gait.crouch_selected:
			key(KEY_CTRL,true); await tick(); key(KEY_CTRL,false); await tick(8)
	core.corpses.faults.before_ready = true
	for attempt in 60:
		if core.enemies._defeated.has(review_actor) or not core.gates.simulation(): break
		face_enemy(review_actor)
		var enemy: Vector3 = core.enemies.placement.projection(scope,review_actor).position
		key(KEY_W,shell.placement.snapshot().position.distance_to(enemy) > 1.85)
		await tick(3); key(KEY_W,false)
		await punch(true)
		write(sandbox.path_join("bat-combat-progress.json"),JSON.stringify({"attempt":attempt,"player":core.actors.vital_projection(scope,core.player_actor),"bat":core.actors.vital_projection(scope,review_actor),"player_position":str(shell.placement.snapshot().position),"bat_position":str(core.enemies.placement.projection(scope,review_actor).get("position")),"input":shell.player_combat_input.last_result,"hits":bat_hits.size(),"recovery":shell.message}))
	check("real melee confirms preserved flying source bat death",true,core.enemies._defeated.has(review_actor))
	if not core.enemies._defeated.has(review_actor): return
	await tick(6)
	check("real physical bat model receives actual hurt",true,bat_hits.any(func(e: Dictionary): return e.target == review_actor and e.model_id == "dungeon-bat" and e.component.actual_loss > 0))
	check("source death was innate air movement","air",observations.get("air_death",{}).get("mode",""))
	if stage == "flight-death": check("airborne body lacked short ground support",false,observations.get("air_death",{}).get("support",{}).get("ok",true))
	var pending: Dictionary = core.corpses.projection(scope,review_actor)
	check("injected final-readiness failure retains actual remains recovery",true,not pending.ready and core.corpses.recovery_preparations(scope).has(review_actor))
	var rng: Dictionary = core.randomness.snapshot()
	core.corpses.faults.clear(); shell.pause(); shell.render(); select_control("Retry remains preparation"); await frames(3)
	select_control("Resume"); await frames(2)
	var corpse: Dictionary = core.corpses.projection(scope,review_actor)
	check("airborne death settles to real downward support",true,corpse.ready and corpse.placement.correction_metres >= 0)
	check("recovery preserves assigned custody and RNG",[pending.container,rng],[corpse.container,core.randomness.snapshot()])
	var contents: Dictionary = corpse_contents(review_actor)
	check("ordinary bat empty or authored nonempty custody",1 if populated_bat_loot else 0,contents.entries.size())
	var repeated: Dictionary = core.corpses.capture(core.enemies,{"session":scope,"actor":review_actor,"event":corpse.event},corpse.source)
	check("repeated confirmed death retains one corpse and container",[corpse.corpse,corpse.container],[repeated.corpse,repeated.container])
	check("ready preparation retry consumes no new draw",true,core.corpses.resume(scope,review_actor).ok and core.randomness.snapshot() == rng)
	check("remaining residents continue living",core.enemies._actors.size()-1,core.enemies.sensory_roster(scope).size())
	await save_branch("airborne-bat-remains")
	if DisplayServer.get_name() != "headless": await population_corpse_previews("flying-bat")
	await approach_empty_remains()
	if populated_bat_loot:
		check("stock player opens authored bat possessions",true,await open_population_remains(review_actor))
		if shell.inventory_view.active():
			var ui: RefCounted = shell.inventory_view
			for item: Dictionary in corpse_contents(review_actor).entries:
				check("actual bat possession transfers through stock UI",true,ui.activate(ui._capture(item,ui.context.remote)).get("committed",false)); shell.render(); await frames(2)
			await close_inventory()
	for repeat in 2:
		shell.interaction_targets.synchronize(); await frames(2); aim_remains(review_actor)
		activate_edge(true); activate_edge(false); shell.render(); await tick(2)
		check("empty/depleted bat reports only once "+str(repeat),"The body has no treasure." if repeat == 0 else "",core.interactions.last_result.get("reason"))
	check("bat corpse is actually depleted",0,corpse_contents(review_actor).entries.size())
	await save_branch("bat-depleted")
	observations.bat_hits = bat_hits
	write(sandbox.path_join("population-expected.json"),Bundle.json_bytes({"branches":branches,"settings":{"enhanced":true}}).get_string_from_utf8())

func _source_door_cue(key: String, kind: String, _point: Vector3) -> void:
	if key == "placement-00001/record-00263" and kind == "open":
		player_opened_bat_door = core.interactions._mechanism_request.get("target",{}).get("key") == key

func tick(count := 1, delta := 0.05) -> void:
	for step in count:
		if not review_actor.is_empty() and not core.enemies._defeated.has(review_actor):
			var body: Dictionary = core.enemies.placement._bodies.get(review_actor,{})
			var policy: Dictionary = core.movement.profile(review_actor)
			if not body.is_empty() and policy.ok:
				observations.last_living_air = {"mode":core.movement._states.get(review_actor,{}).get("mode",""),"position":str(body.node.position),"support":body.motor.certify_ground_support(body.node.get_world_3d().direct_space_state,body.node.position,policy.value.surface,0.08)}
		await super.tick(1,delta)
