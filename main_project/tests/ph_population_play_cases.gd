extends "res://tests/ph_population_cases.gd"
## Stock upper-hall review entry, source positions and stock equipped attacks.
var routes: RefCounted
var branches := []
var play_doors: Node
var contact_observer: Callable
var environment_observer: Callable
var death_contents := {}

## Observe actor custody synchronously, before deferred corpse preparation.
## A broken transfer must never be its own oracle, including in a new process.
func possessions(rows: Array) -> Dictionary:
	var items := {}
	for item: Dictionary in rows:
		items[item.id.category+"/"+item.id.number] = [item.profile,item.quantity,item.condition,item.material,item.get("body",""),item.get("style",""),item.get("dye","")]
	return items

func observe_death(fact: Dictionary) -> void:
	if fact.state != "death-confirmed": return
	var actor: Dictionary = core.enemies._residents[core.enemies._actors[fact.actor]]
	death_contents[fact.actor] = possessions(core.items.collections._records(actor.inventory)) if actor.has("inventory") else {}

func visible_remote(ui: RefCounted, entries: Array) -> Array:
	var visible := []
	for item: Dictionary in entries:
		var control: Button = ui.buttons.get("item-remote-"+item.id.category+"-"+item.id.number)
		if control == null or control.disabled or not control.is_visible_in_tree(): continue
		if not ui._scrollers.remote.get_global_rect().has_point(control.get_global_rect().get_center()): continue
		visible.append(item)
	return visible

func desired_population_kills() -> int: return 2
func population_target_supported(archetype: String) -> bool: return archetype in ["dungeon-orc","dungeon-thief"]
func population_combat_complete(defeated: Array) -> void: await retrieve_population(defeated)
func finish_population() -> Dictionary:
	if core.corpses.changed.is_connected(observe_death): core.corpses.changed.disconnect(observe_death)
	if contact_observer.is_valid() and core.physical.component_settled.is_connected(contact_observer): core.physical.component_settled.disconnect(contact_observer)
	if environment_observer.is_valid() and core.physical.environment_struck.is_connected(environment_observer): core.physical.environment_struck.disconnect(environment_observer)
	contact_observer = Callable(); environment_observer = Callable()
	routes = null; play_doors = null
	return super.finish_population()
func population_reader() -> void:
	if stage != "retrieve": await super.population_reader(); return
	var decoded: Dictionary = Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("population-expected.json")))
	var first: Dictionary = decoded.get("value",{}).get("branches",[{}])[0]
	death_contents = decoded.get("value",{}).get("death_contents",{})
	check("real mixed native fixture available","mixed",first.get("label"))
	if first.is_empty(): return
	await load_slot(first.identity)
	check("real mixed corpse continuation ready",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.restore_failure = core._receipts; return
	var hold: int = core.gates.acquire("mixed-inspection",core.snapshot().session,["simulation","input"])
	var actual := population_snapshot()
	for owner: String in first.state: check("mixed native continuation exact "+owner,true,Equal.equal_input(first.state[owner],actual[owner]))
	population_checks()
	core.gates.release(hold,"mixed-inspection")
	play_doors = shell.dungeon_assembly.mechanism_owner(); play_doors.set_physics_process(false)
	routes = PopulationRoutes.new(); routes.host = host; routes.shell = shell; routes.core = core; routes.sandbox = sandbox
	await retrieve_population(core.enemies._defeated.keys())
	await return_title()
func population_entry_label() -> String: return "Survey: Upper central hall"
func before_population_entry() -> void:
	var control := host.panel.find_child("FreshEntryOutfit",true,false) as OptionButton
	var choices: Array = [{"id":""}]+core.provider.scenario().record.value.outfits
	var index := choices.find_custom(func(c: Dictionary): return c.id == "ph-armor-daedric")
	check("stock armor review outfit available",true,control != null and index >= 0)
	if control != null and index >= 0: control.select(index); control.item_selected.emit(index)
func equip_population_armor() -> void:
	key(KEY_B,true); await tick(); key(KEY_B,false); await tick(); shell.render()
	var ui: RefCounted = shell.inventory_view
	ui.buttons["mode-equip"].pressed.emit(); shell.render()
	var records: Array = core.items.collections._records(ui.context.inventory).filter(func(r: Dictionary): return r.kind == "armor" and r.profile != "dfu-item-112")
	for record: Dictionary in records:
		var equipped: Dictionary = ui.activate(ui._capture(record,ui.context))
		shell.render(); await frames(2)
		check("stock handler equips review armor "+record.profile,true,equipped.get("ok",false) and core.items.inspect(core.snapshot().session,record.id).record.state.equipped)
	ui.buttons["exit"].pressed.emit(); shell.render(); await frames(2)
func tick(count := 1, delta := 0.05) -> void:
	for i in count:
		await super.tick(1,delta)
		if play_doors != null: play_doors._physics_process(delta)
func key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new(); event.physical_keycode = code; event.keycode = code; event.pressed = pressed
	if code in [KEY_CTRL,KEY_ALT,KEY_SHIFT]: event.location = KEY_LOCATION_LEFT
	host.get_viewport().push_input(event)
func punch(_down := false) -> void:
	var event := InputEventMouseButton.new(); event.button_index = MOUSE_BUTTON_RIGHT; event.pressed = true
	host.get_viewport().push_input(event); await tick()
	var gesture := InputEventMouseMotion.new(); gesture.relative = Vector2(0,-160)
	host.get_viewport().push_input(gesture); await tick()
	event = event.duplicate(); event.pressed = false; host.get_viewport().push_input(event)
	await tick(22)
class PopulationRoutes extends "res://tests/ph_door_cases.gd":
	func sample(point: Vector3, excluded: Array[RID]) -> Vector3:
		# The shared standing planner subtracts 0.92 m. Recover this fixture's
		# actual crouched sole before probing a potential stair/doorway floor.
		point.y += 0.92-shell.placement._shape.shape.height*0.5
		var space: PhysicsDirectSpaceState3D = shell.dungeon_assembly.placement_space(core.world._ticket)
		var ray := PhysicsRayQueryParameters3D.create(point+Vector3.UP*0.9,point-Vector3.UP*0.9,1,excluded)
		var hit: Dictionary = space.intersect_ray(ray)
		if hit.is_empty() or hit.normal.y < 0.707: return Vector3.INF
		var centre: Vector3 = hit.position+Vector3.UP*(shell.placement._shape.shape.height*0.5+0.02)
		var q := PhysicsShapeQueryParameters3D.new(); q.shape = shell.placement._shape.shape; q.transform.origin = centre; q.collision_mask = 1; q.exclude = excluded
		return centre if space.intersect_shape(q,1).is_empty() else Vector3.INF
func population_gameplay() -> void:
	core.corpses.changed.connect(observe_death)
	play_doors = shell.dungeon_assembly.mechanism_owner(); play_doors.set_physics_process(false)
	observations.play_contacts = []
	contact_observer = func(e: Dictionary): observations.play_contacts.append(e.duplicate(true))
	environment_observer = func(e: Dictionary): observations.play_contacts.append(e.duplicate(true))
	core.physical.component_settled.connect(contact_observer)
	core.physical.environment_struck.connect(environment_observer)
	routes = PopulationRoutes.new()
	routes.host = host; routes.shell = shell; routes.core = core; routes.sandbox = sandbox
	var scope: String = core.snapshot().session
	var origin: Vector3 = shell.placement.snapshot().position
	var targets: Array = core.enemies.sensory_roster(scope)
	targets.sort_custom(func(a: String,b: String): return origin.distance_squared_to(core.enemies.placement.projection(scope,a).position) < origin.distance_squared_to(core.enemies.placement.projection(scope,b).position))
	observations.play_targets = targets
	await equip_population_armor()
	await equip_population_weapon("dfu-item-122")
	key(KEY_CTRL,true); await tick(); key(KEY_CTRL,false); await tick(8)
	observations.play_posture = {"posture":shell.placement.snapshot().physical.posture,"height":shell.placement._shape.shape.height}
	var defeated := []
	var wanted := desired_population_kills()
	for actor: String in targets:
		if defeated.size() == wanted: break
		if not population_target_supported(core.enemies._residents[core.enemies._actors[actor]].request.archetype): continue
		var index: int = defeated.size()
		var destination: Vector3 = core.enemies.placement.projection(scope,actor).position
		write(sandbox.path_join("play-progress.json"),JSON.stringify({"actor":actor,"phase":"plan","pose":str(shell.placement.snapshot().position),"updates":observations.get("update_compute",{})}))
		var path: Array = routes.plan(destination,0.95)
		observations["route-"+str(index)] = routes.observations.route_plan.duplicate(true)
		if path.is_empty(): continue
		check("actual source route found "+actor,true,not path.is_empty())
		var walked := await walk_population_path(path,actor)
		check("walked actual source route "+actor,true,walked)
		if not walked: return
		for attempt in 80:
			if core.enemies._defeated.has(actor) or core.snapshot().status == "dead" or not core.gates.simulation(): break
			for step in 40:
				face_enemy(actor)
				var pose: Dictionary = core.enemies.placement.projection(scope,actor)
				if shell.placement.snapshot().position.distance_to(pose.position) <= 1.2: break
				key(KEY_W,true); await tick(); key(KEY_W,false)
			face_enemy(actor)
			await punch(true)
			write(sandbox.path_join("play-progress.json"),JSON.stringify({"actor":actor,"phase":"melee","attempt":attempt,"pose":str(shell.placement.snapshot().position),"updates":observations.get("update_compute",{})}))
		check("stock melee defeats actual source "+actor,true,core.enemies._defeated.has(actor))
		if not core.enemies._defeated.has(actor):
			observations.play_failure = {"enemy_pose":str(core.enemies.placement.projection(scope,actor)),"core":core.snapshot(),"message":shell.message,"ground":shell.ground.reason,"enemy":core.actors.vital_projection(scope,actor),"player":core.actors.vital_projection(scope,core.player_actor),"contact":core.player_combat.presentation()}; return
		await tick(6)
		defeated.append(actor)
	check("requested confirmed corpse count",wanted,core.corpses._deaths.size())
	check("other enemies remain living",core.enemies._actors.size()-wanted,core.enemies.sensory_roster(scope).size())
	if defeated.size() != wanted: return
	await population_combat_complete(defeated)
func retrieve_population(defeated: Array) -> void:
	var scope: String = core.snapshot().session
	var assignments: Dictionary = core.world.population.state.duplicate(true)
	var treasure: Dictionary = core.world.treasure.records.duplicate(true)
	await drop_unused_review_kit()
	await save_branch("mixed")
	var partial_saved := false
	for index in 2:
		var actor: String = defeated[index]
		var corpse: Dictionary = core.corpses.projection(scope,actor)
		var point := Vector3(corpse.placement.position[0],corpse.placement.position[1]+0.9,corpse.placement.position[2])
		var path: Array = routes.plan(point,1.7)
		if not path.is_empty(): await walk_population_path(path)
		var contents := corpse_contents(actor)
		check("actual ready corpse matches actor custody "+actor,true,death_contents.has(actor) and contents.ok and Equal.equal_input(death_contents[actor],possessions(contents.entries)))
		if not checks.back().actual: return
		if death_contents[actor].is_empty():
			aim_remains(actor); activate_edge(true); activate_edge(false); shell.render(); await tick(2)
			check("empty actual remains reports nothing to take","The body has no treasure.",core.interactions.last_result.get("reason"))
			continue
		check("stock loot opens actual corpse "+actor,true,await open_population_remains(actor))
		if not shell.inventory_view.active(): return
		var ui: RefCounted = shell.inventory_view
		check("stock loot targets requested corpse custody "+actor,core.corpses.access(scope,actor).container,ui.context.remote.inventory)
		var entries: Array = corpse_contents(actor).entries
		check("first pane opens in Remove with actual possessions",["remove",mini(16,entries.size())],[ui.mode,visible_remote(ui,entries).size()])
		if not partial_saved and entries.size() > 1:
			var item: Dictionary = entries[0]
			ui.open_quantity(ui._capture(item,ui.context.remote)); shell.render(); await frames(2)
			var moved: Dictionary = ui.submit_quantity(1)
			check("partial actual corpse retrieval commits",true,moved.get("committed",false))
			shell.render(); await frames(3)
			await close_inventory(); await save_branch("partial")
			partial_saved = true
			if not await open_population_remains(actor): return
			check("reopened loot defaults to Remove","remove",ui.mode)
		for attempt in 20:
			entries = corpse_contents(actor).entries
			if entries.is_empty(): break
			var item: Dictionary = entries[0]
			var moved: Dictionary = ui.activate(ui._capture(item,ui.context.remote))
			check("whole actual corpse row retrieval commits "+item.profile,true,moved.get("committed",false))
			if not moved.get("committed",false):
				observations.retrieval_failure = {"result":moved,"row":item,"pane":ui.context.remote,"target":core.interactions.target(),"actual":core.items.inspect(scope,item.id)}
				await close_inventory(); return
			shell.render(); await frames(2)
		check("corpse is depleted "+actor,true,corpse_contents(actor).entries.is_empty())
		await close_inventory()
	check("actual nonempty corpse partial branch captured",true,partial_saved)
	await coin_drop_and_return()
	check("traversal and retrieval preserve every source assignment",true,Equal.equal_input(assignments,core.world.population.state))
	check("eight dungeon treasure assignments remain unchanged",true,Equal.equal_input(treasure,core.world.treasure.records))
	await save_branch("depleted")
	write(sandbox.path_join("population-expected.json"),Bundle.json_bytes({"branches":branches,"death_contents":death_contents}).get_string_from_utf8())
func drop_unused_review_kit() -> void:
	# Step away before dropping, so the newly created ordinary pile does not
	# cover the current corpse's short physical activation ray.
	key(KEY_S,true); await tick(20); key(KEY_S,false); await tick()
	key(KEY_B,true); await tick(); key(KEY_B,false); await tick(); shell.render()
	var ui: RefCounted = shell.inventory_view
	check("normal carried inventory opens for ground drops",true,ui.active())
	if not ui.active(): return
	ui.buttons["mode-remove"].pressed.emit(); shell.render()
	var unused: Array = core.items.collections._records(ui.context.inventory).filter(func(r: Dictionary): return r.profile in ["dfu-item-124","dfu-item-127","dfu-item-112"])
	for item: Dictionary in unused:
		var dropped: Dictionary = ui.activate(ui._capture(item,ui.context))
		check("normal stock drop/deposit commits "+item.profile,true,dropped.get("committed",false))
		shell.render(); await frames(2)
	await close_inventory()
	check("actual ground pile retains dropped kit",true,not core.world.piles.records.is_empty())
func open_population_remains(actor: String) -> bool:
	var expected: String = core.corpses.projection(core.snapshot().session,actor).corpse
	for attempt in 8:
		shell.interaction_targets.synchronize(); await frames(2); aim_remains(actor); await frames(1)
		if core.interactions.target().get("target",{}).get("id") == expected: return await open_remains(actor)
		key(KEY_A,true); await tick(4); key(KEY_A,false); await tick()
	observations.requested_corpse_target = {"expected":expected,"actual":core.interactions.target()}
	return false
func coin_drop_and_return() -> void:
	key(KEY_B,true); await tick(); key(KEY_B,false); await tick(); shell.render()
	var ui: RefCounted = shell.inventory_view
	var before: int = preload("res://scripts/ui/inventory_currency.gd").snapshot(ui).quantity
	ui.buttons.gold.pressed.emit(); shell.render(); await frames(2)
	var dropped: Dictionary = ui.submit_quantity_text("4",ui.quantity_draft.prompt)
	check("stock Gold drops four real coins",true,dropped.get("committed",false))
	shell.render(); await frames(2)
	check("actual carried coins decrease by four",before-4,preload("res://scripts/ui/inventory_currency.gd").snapshot(ui).quantity)
	ui.buttons["mode-remove"].pressed.emit(); shell.render(); await frames(2)
	var coins: Array = core.items.collections._records(ui.context.remote.inventory).filter(func(r: Dictionary): return r.get("money",{}).get("form") == "coin")
	check("new ordinary pile contains four actual coins",4,coins[0].quantity if coins.size() == 1 else -1)
	if coins.size() == 1:
		check("stock Remove retrieves the actual dropped coins",true,ui.activate(ui._capture(coins[0],ui.context.remote)).get("committed",false))
		shell.render(); await frames(2)
	check("coin drop and pickup restore exact physical purse",before,preload("res://scripts/ui/inventory_currency.gd").snapshot(ui).quantity)
	await close_inventory()
func save_branch(label: String) -> void:
	check("live gameplay settles before native "+label,true,await settle_play_boundary())
	var identity: Dictionary = await save_named("PH population "+label)
	check("native branch committed "+label,true,not identity.is_empty())
	var state := population_snapshot()
	native_boundaries(state)
	branches.append({"label":label,"identity":identity,"state":state})
	if shell.save_picker != null and shell.save_picker.active(): shell.save_picker.back()
	if shell.windows.top().get("window") == "pause": shell.render(); select_control("Resume")
func walk_population_path(path: Array, target := "") -> bool:
	for destination: Vector3 in path:
		if not await open_population_route_door(destination): return false
		var origin: Vector3 = shell.placement.snapshot().position
		var direction := Vector3(destination.x-origin.x,0,destination.z-origin.z)
		if direction.length() < 0.18: continue
		routes.aim_at(origin+direction*4+Vector3.UP*0.63); await frames(1)
		key(KEY_W,true)
		var reached := false
		for step in 20:
			await tick()
			var pose: Vector3 = shell.placement.snapshot().position
			if Vector2(pose.x-destination.x,pose.z-destination.z).length() < 0.18 or (pose-origin).dot(direction) >= direction.length_squared(): reached = true; break
			if core.snapshot().status == "dead" or not core.gates.simulation(): break
		key(KEY_W,false); await tick()
		if not reached:
			if not target.is_empty():
				var contact: Dictionary = core.enemies.placement.projection(core.snapshot().session,target)
				if contact.ok and shell.placement.snapshot().position.distance_to(contact.position) <= 2.4:
					observations.moving_target_reached = {"actor":target,"position":str(contact.position),"player":str(shell.placement.snapshot().position)}
					return true
			observations.route_stopped = {"destination":destination,"pose":shell.placement.snapshot().position,"ground":shell.ground.reason,"message":shell.message}
			return false
	return true
func open_population_route_door(destination: Vector3) -> bool:
	var owner: Node = shell.dungeon_assembly.mechanism_owner()
	var space: PhysicsDirectSpaceState3D = shell.dungeon_assembly.placement_space(core.world._ticket)
	var query := PhysicsShapeQueryParameters3D.new(); query.shape = shell.placement._shape.shape
	query.transform.origin = destination; query.collision_mask = 1; query.exclude = [shell.placement._actor.get_rid()]
	for hit: Dictionary in space.intersect_shape(query,16):
		var key: String = owner.key_for(hit.collider)
		if key.is_empty(): continue
		var door: Dictionary = owner._states[key]
		if not door.ordinary or door.open: continue
		if door.lock > 0: observations.locked_route = key; return false
		routes.aim_at(door.node.global_transform*door.centre)
		core.interactions.select_mode("grab"); shell.interaction_targets.synchronize(); await frames(2)
		check("ordinary route ray selects source door",door.id,core.interactions.target().get("target",{}).get("id"))
		activate_edge(true); activate_edge(false); shell.render()
		observations.route_door_activation = {"result":core.interactions.last_result.duplicate(true),"message":shell.message,"gates":core.gates.simulation(),"motion":door.motion.duplicate(true)}
		for i in 80:
			await tick()
			if door.open and door.motion.is_empty(): break
		check("ordinary route opens real door",true,door.open)
		if not door.open: return false
	return true
