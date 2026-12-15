extends "res://tests/ph_population_opening_cases.gd"
## Real PH bevels in 00027 and 00226 meet at (14.4,38.4,-19.2).
## Control poses, lethal weapon stats and one loot item. Keep stock collision, input,
## death, preparation, targeting, inspection and UI dispatch.
const CORNER := Vector3(14.48,39.11,-19.18)
var pinned := ""
var deaths := 0
var ready_count := 0

func before_population_prepare(_fixture: Dictionary) -> bool:
	var root: String = host.controller.mods.root.path_join("Overrides")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/dungeon_enemies.json"))
	var entry: Dictionary = data.entries.filter(func(e: Dictionary): return e.id == "dungeon-orc-loadout")[0].value.entries[0]
	entry.equipped = false
	write(root.path_join("rat-item.json"),JSON.stringify({"domain":"npc.archetypes","path":"catalog","operation":"patch","entries":[{"id":"dungeon-rat-loadout","value":{"entries":[entry]}}]}))
	var weapon: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/physical.json")).entries.filter(func(e: Dictionary): return e.id == "dfu-item-122")[0].value
	weapon.material_accuracy.steel = 200
	write(root.path_join("corner-weapon.json"),JSON.stringify({"domain":"combat.physical","path":"profiles","operation":"patch","entries":[{"id":"dfu-item-122","value":{"range":[100,100],"material_accuracy":weapon.material_accuracy}}]}))
	return true

func tick(count := 1, delta := 0.05) -> void:
	for i in count:
		if not pinned.is_empty() and not core.enemies._defeated.has(pinned):
			var move: Node = core.enemies.placement
			move._bodies[pinned].node.global_position = CORNER
			move._bodies[pinned].position = CORNER
			move._index_body(pinned)
			move._invalidate_pose(pinned)
		await super.tick(1,delta)

func population_gameplay() -> void:
	var scope: String = core.snapshot().session
	var actor: String = core.world.population.state.sources.values().filter(func(s: Dictionary): return s.identity.placement == "placement-00001" and s.identity.record == "record-00108")[0].actor
	var move: Node = core.enemies.placement
	var rat: Dictionary = move._bodies[actor]
	var policy: Dictionary = core.items.definitions.query("combat.corpses","profiles","dungeon-rat").record.value
	var adapter := preload("res://scripts/data/corpses.gd").new()
	check("slope beyond dungeon bound rejected",false,adapter.validate_record("fixture",policy.merged({"slope":55.01},true)).is_empty())
	var space: PhysicsDirectSpaceState3D = shell.dungeon_assembly.placement_space(core.world._ticket)
	check("real rat capsule fits at junction",true,space.intersect_shape(move._query(rat.motor._shape.shape,CORNER),1).is_empty())
	var rows := []
	for point: Vector3 in [Vector3(16,39.11,-19.2),Vector3(16.08,39.11,-17.6),CORNER]:
		var box := BoxShape3D.new()
		box.size = Vector3(policy.radius*2,policy.height,policy.radius*2)
		var q: PhysicsShapeQueryParameters3D = move._query(box,point)
		q.motion = Vector3.DOWN * policy.drop
		var cast := space.cast_motion(q)
		q.transform.origin += q.motion * cast[1]
		q.motion = Vector3.ZERO
		var hit := space.get_rest_info(q)
		check("support present "+str(point),false,hit.is_empty())
		if hit.is_empty(): return
		var support: Dictionary = shell.dungeon_assembly.corpse_support(core.world._ticket,hit)
		rows.append([str(point),str(hit.normal),support.record.record])
		check("published full-volume slope permits "+str(point),true,hit.normal.y >= cos(deg_to_rad(policy.slope)))
		check("former 45 degree limit "+str(point),point.x == 16,hit.normal.y >= cos(deg_to_rad(45)))
	observations.support = rows
	await equip_population_weapon("dfu-item-122")
	shell.placement._actor.position = Vector3(15.68,38.41+shell.placement._shape.shape.height*0.5,-19.18)
	shell.placement._state.position = shell.placement._actor.position
	key(KEY_CTRL,true); await tick(); key(KEY_CTRL,false); await tick(8)
	observations.attacks = []
	contact_observer = func(e: Dictionary): observations.attacks.append([e.target,e.component.actual_loss])
	core.physical.component_settled.connect(contact_observer)
	var on_death := func(f: Dictionary):
		if f.actor == actor: deaths += 1
	var on_ready := func(f: Dictionary):
		if f.actor == actor: ready_count += 1
	core.enemies.actor_defeated.connect(on_death)
	core.corpses.remains_ready.connect(on_ready)
	var on_pending := func(f: Dictionary):
		if f.actor == actor and f.state == "failed-with-recovery":
			check("recoverable failure produces timed announcement","interaction.remains_pending",shell.gameplay_hud.notices.announcement.get("key"))
	core.corpses.changed.connect(on_pending)
	if stage == "corner": core.corpses.faults.before_ready = true
	pinned = actor
	for attempt in 10:
		await tick()
		face_enemy(actor)
		await punch()
		observations.last = [str(shell.placement.snapshot().position),str(shell.view.camera.global_position),str(shell.player_combat_input.last_result),str(core.enemies.placement.projection(scope,actor).get("position"))]
		if deaths > 0 or not core.gates.simulation(): break
	pinned = ""
	await frames(2)
	var pending: Dictionary = core.corpses.projection(scope,actor)
	observations.pending = [deaths,pending.get("reason"),pending.get("source",{}).get("pose"),shell.message,shell.native_gameplay_view()]
	check("single confirmed death",1,deaths)
	check("death leaves live view",true,shell.native_gameplay_view())
	if stage == "corner":
		check("independent interruption after placement","controlled-before-ready",pending.get("reason"))
		if pending.get("reason") == "controlled-before-ready":
			await recover_and_inspect(scope,actor,pending)
	else:
		check("junction remains ready without retry",[true,1],[pending.get("ready"),ready_count])
		if pending.get("ready",false):
			check("first support at junction","record-00027",pending.placement.support.record.record)
			await take_once(scope,actor)
	core.corpses.faults.clear()
	core.enemies.actor_defeated.disconnect(on_death)
	core.corpses.remains_ready.disconnect(on_ready)
	core.corpses.changed.disconnect(on_pending)

func recover_and_inspect(scope: String, actor: String, pending: Dictionary) -> void:
	check("unready corpse cannot be inspected",false,core.corpses.access(scope,actor).ok)
	check("interrupted before readiness",0,ready_count)
	check("junction support","record-00027",pending.placement.support.record.record)
	check("unchanged horizontal position",[CORNER.x,CORNER.z],[pending.placement.position[0],pending.placement.position[2]])
	for paused in [false,true,false,true]:
		if paused == shell.windows.top().is_empty():
			key(KEY_ESCAPE,true); await frames(2); key(KEY_ESCAPE,false); await frames(2)
		check("Escape window agrees with gates and view "+str(paused),["pause" if paused else "",not paused,not paused,not paused,Input.MOUSE_MODE_VISIBLE if paused else Input.MOUSE_MODE_CAPTURED],[shell.windows.top().get("window",""),core.gates.simulation(),core.gates.gameplay_input(),shell.native_gameplay_view(),shell.view.requested_mouse_mode])
		if DisplayServer.get_name() != "headless": check("actual mouse mode",shell.view.requested_mouse_mode,Input.mouse_mode)
	var rng: Dictionary = core.randomness.snapshot()
	core.corpses.faults.clear()
	if not select_control("Retry remains preparation"): return
	await frames(2)
	select_control("Resume"); await frames(2)
	var corpse: Dictionary = core.corpses.resume(scope,actor)
	check("one container and readiness after duplicate retry",[1,1,pending.container,rng],[deaths,ready_count,corpse.container,core.randomness.snapshot()])
	if corpse.ready: await take_once(scope,actor)

func take_once(scope: String, actor: String) -> void:
	var entries: Array = corpse_contents(actor).entries
	check("one original possession",1,entries.size())
	if entries.size() != 1 or not await open_remains(actor): return
	var ui: RefCounted = shell.inventory_view
	var inventory: Dictionary = ui.context.inventory
	check("original possession transfers once",true,ui.activate(ui._capture(entries[0],ui.context.remote)).get("committed",false))
	await close_inventory()
	core.corpses.retry_preparations(scope)
	check("no regenerated contents",[],corpse_contents(actor).entries)
	check("same item in player custody",1,core.items.collections._records(inventory).filter(func(e: Dictionary): return e.id == entries[0].id).size())

