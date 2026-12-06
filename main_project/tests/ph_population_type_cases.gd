extends "res://tests/ph_population_play_cases.gd"
## Source skeleton course. Only a guarded player review landing and initialization
## seed are supplied; enemy positions, stats, health policy and combat stay stock.
var review_actor := ""
var orbit_left := true
var blocked_steps := 0
func before_population_prepare(_fixture: Dictionary) -> bool:
	core.randomness._material_provider = func(_ticket: Dictionary, _mode: String):
		var bytes := PackedByteArray(); bytes.resize(32); bytes[0] = 1
		return preload("res://scripts/rule/seed_derivation.gd").validate_material(bytes)
	observations.initialization_material_hex = "01"+"00".repeat(31)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry_layout.json")).entries[0].value.data
	# Read-only BLOCKS.BSA decode identifies this original 199/20 flat at
	# address 30872. It is an inspection anchor, with no executing marker role.
	data.arrivals.landings.append({"id":"population-skeleton-review","placement":"placement-00001","record":"record-00019","purpose":"geometry-review","frame":"classic-block-local-v1","forward":[-1,0,0],"guard":{"block":"packs/classic#block-1094","transform":{"frame":"classic-block-local-v1","position":[678,-1816,746],"position_unit":"classic-layout-integer","rotation":[0,0,0],"rotation_unit":"classic-angle-2048","scale":[1,1,1]},"payload_sha256":"761f5118289b237842045f110bca2d0b9384af55339e3a89950b3c1cae75818d"},"provenance":{"policy":"source-flat-geometry-review-v1","source_record":30872,"source_role":"editor-199/20; non-executing inspection only","qualification":"P1 player review anchor. Exact support/clearance remain required. Enemy declarations and poses unchanged."}})
	var route: Dictionary = data.arrivals.routes[1].duplicate(true)
	route.id = "population-skeleton-review"; route.default = route.id
	data.arrivals.routes.append(route)
	write(host.controller.mods.root.path_join("Overrides/population-type-layout.json"),JSON.stringify({"domain":"layout.inputs","path":"packs/ph","operation":"patch","entries":[{"id":"privateers-hold","value":{"data":data}}]}))
	write(host.controller.mods.root.path_join("Overrides/population-type-scenario.json"),JSON.stringify({"domain":"session.scenarios","path":"catalog","operation":"patch","entries":[{"id":"privateers-hold-geometry","value":{"review_routes":[{"id":route.id,"label":"P1 skeleton source"}]}}]}))
	return true
func population_entry_label() -> String: return "Survey: P1 skeleton source"
func population_gameplay() -> void:
	play_doors = shell.dungeon_assembly.mechanism_owner(); play_doors.set_physics_process(false)
	await equip_population_armor(); await equip_population_weapon("dfu-item-122")
	var scope: String = core.snapshot().session
	var candidates: Array = core.world.population.state.sources.values().filter(func(s: Dictionary): return s.archetype == "dungeon-skeleton")
	candidates.sort_custom(func(a: Dictionary,b: Dictionary): return shell.placement.snapshot().position.distance_squared_to(core.enemies.placement.projection(scope,a.actor).position) < shell.placement.snapshot().position.distance_squared_to(core.enemies.placement.projection(scope,b.actor).position))
	review_actor = candidates[0].actor
	observations.skeleton_initial = core.actors.vital_projection(scope,review_actor)
	check("seeded source health remains within its unchanged policy",true,observations.skeleton_initial.maximum.health in range(17,67))
	await perception_occlusion()
	observations.type_contacts = []
	contact_observer = func(e: Dictionary):
		if e.actor == review_actor or e.target == review_actor: observations.type_contacts.append(e.duplicate(true))
	core.physical.component_settled.connect(contact_observer)
	for attempt in 240:
		if core.enemies._defeated.has(review_actor) or core.snapshot().status == "dead" or not core.gates.simulation(): break
		for step in 10: await kite_step()
		face_enemy(review_actor)
		var event := InputEventMouseButton.new(); event.button_index = MOUSE_BUTTON_RIGHT; event.pressed = true
		host.get_viewport().push_input(event); await kite_step(false)
		var gesture := InputEventMouseMotion.new(); gesture.relative = Vector2(0,160)
		host.get_viewport().push_input(gesture); await kite_step(false)
		event = event.duplicate(); event.pressed = false; host.get_viewport().push_input(event)
		for step in 22: await kite_step()
		write(sandbox.path_join("type-progress.json"),JSON.stringify({"attempt":attempt,"input":shell.player_combat_input.last_result,"contacts":observations.type_contacts.size(),"player":core.actors.vital_projection(scope,core.player_actor),"skeleton":core.actors.vital_projection(scope,review_actor),"player_pose":str(shell.placement.snapshot().position),"enemy_pose":str(core.enemies.placement.projection(scope,review_actor))}))
	for code: Key in [KEY_W,KEY_S,KEY_A,KEY_D]: key(code,false)
	check("stock physical combat confirms source skeleton death",true,core.enemies._defeated.has(review_actor))
	if not core.enemies._defeated.has(review_actor): return
	await tick(8)
	check("source skeleton has real ordinary remains",true,core.corpses.projection(scope,review_actor).get("ready",false))
	check("other source enemies remain live",31,core.enemies.sensory_roster(scope).size())
	check("actual skeletal defense participated in physical resolution",true,observations.type_contacts.any(func(e: Dictionary): return e.target == review_actor and e.model_id == "dungeon-skeleton"))
	await drop_unused_review_kit()
	routes = PopulationRoutes.new(); routes.host = host; routes.shell = shell; routes.core = core; routes.sandbox = sandbox
	if DisplayServer.get_name() != "headless": await population_corpse_previews("source-skeleton")
	check("source skeleton corpse activates through stock ray",true,await open_population_remains(review_actor))
	if shell.inventory_view.active():
		var ui: RefCounted = shell.inventory_view
		for item: Dictionary in corpse_contents(review_actor).entries:
			check("ordinary skeletal loot transfers through stock handler",true,ui.activate(ui._capture(item,ui.context.remote)).get("committed",false)); shell.render(); await frames(2)
		await close_inventory()
	check("source skeleton corpse contents depleted",true,corpse_contents(review_actor).entries.is_empty())
	await save_branch("skeleton-depleted")
	write(sandbox.path_join("population-expected.json"),Bundle.json_bytes({"branches":branches}).get_string_from_utf8())
func kite_step(aim := true) -> void:
	if core.enemies._defeated.has(review_actor) or core.snapshot().status == "dead" or not core.gates.simulation(): return
	if aim: face_enemy(review_actor)
	var before: Vector3 = shell.placement.snapshot().position
	var enemy: Vector3 = core.enemies.placement.projection(core.snapshot().session,review_actor).position
	var distance: float = Vector2(before.x-enemy.x,before.z-enemy.z).length()
	key(KEY_S,distance < 2.5); key(KEY_W,distance > 2.65)
	key(KEY_A,blocked_steps > 0 and orbit_left); key(KEY_D,blocked_steps > 0 and not orbit_left)
	await tick()
	if before.distance_to(shell.placement.snapshot().position) < 0.005 and distance < 2.5:
		if blocked_steps == 0: orbit_left = not orbit_left
		blocked_steps = 20
	elif blocked_steps > 0: blocked_steps -= 1
func perception_occlusion() -> void:
	var scope: String = core.snapshot().session
	face_enemy(review_actor); key(KEY_S,true); await tick(20); key(KEY_S,false); await tick()
	var before: Dictionary = core.sensing.projection(scope,review_actor)
	check("actual source acquires the real player",true,not before.destination.is_empty())
	var player: Vector3 = shell.placement.snapshot().position
	var enemy: Vector3 = core.enemies.placement.projection(scope,review_actor).position
	var wall := StaticBody3D.new(); var collider := CollisionShape3D.new(); var box := BoxShape3D.new()
	box.size = Vector3(10,3,0.12); collider.shape = box; wall.add_child(collider); shell.dungeon_assembly._live.add_child(wall)
	wall.global_position = (player+enemy)*0.5+Vector3.UP*0.5
	var horizontal := Vector3(player.x-enemy.x,0,player.z-enemy.z).normalized()
	wall.global_basis = Basis.looking_at(horizontal,Vector3.UP)
	await host.get_tree().physics_frame; await host.get_tree().physics_frame
	await tick(280)
	var hidden: Dictionary = core.sensing.projection(scope,review_actor)
	check("real solid occlusion expires source pursuit memory",true,hidden.destination.is_empty() and hidden.track.get("remaining",-1) == 0)
	wall.free(); await host.get_tree().physics_frame; await host.get_tree().physics_frame
	for i in 40:
		await tick()
		if not core.sensing.projection(scope,review_actor).destination.is_empty(): break
	check("source reacquires after actual occluder removal",true,not core.sensing.projection(scope,review_actor).destination.is_empty())
