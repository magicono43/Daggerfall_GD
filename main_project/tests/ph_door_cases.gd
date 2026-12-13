extends "res://tests/ph_geometry_cases.gd"
## Test-only navigation witnesses choose swept motor waypoints; they never write
## actor or door poses. All execution uses stock input and current owner queries.
var passage_only := false
var route_nodes := {}
var route_parents := {}
var _planned := []
var extra_saves := []
var strike_events := []
var strike_costs := []
func _strike_event(event: Dictionary) -> void: strike_events.append(event.duplicate(true))
func _strike_settled(event: Dictionary) -> void:
	var attack: Dictionary = core.physical._attacks.get(event.attack,{})
	if attack.is_empty(): check("settled physical result remains until producer consumption",true,false); return
	if not strike_costs.has(attack.cost.operation):
		strike_costs.append(attack.cost.operation)
		check("actual once-per-swing CHAR fatigue",11,attack.cost.applied)
func swing() -> void:
	if not core.player_combat._drawn:
		key(KEY_X,true); await frames(1); key(KEY_X,false); await frames(120)
	for pressed in [true,false]:
		var event := InputEventMouseButton.new(); event.button_index = MOUSE_BUTTON_RIGHT; event.pressed = pressed; event.position = host.get_viewport().get_visible_rect().get_center()
		host.get_viewport().push_input(event); await frames(2)
		if pressed:
			var gesture := InputEventMouseMotion.new(); gesture.relative = Vector2(100,0); gesture.position = event.position
			host.get_viewport().push_input(gesture); await frames(2)
	for tick in 160:
		await host.get_tree().physics_frame
		var record: Dictionary = core.actors.projection(core.snapshot().session,"player").get("record",{})
		for attack: Dictionary in record.get("combat",{}).get("attacks",{}).values():
			if not strike_costs.has(attack.request.operation): strike_costs.append(attack.request.operation); check("actual once-per-swing CHAR fatigue",11,attack.cost.requested)
		if shell._player_recovery_hold != 0: shell.retry_player_attacks()
		if tick > 8 and core.player_combat._active.is_empty(): break
	observations.last_swing = {"input":shell.player_combat_input.last_result,"combat":core.player_combat.projection(),"pending":core.physical._environment_pending.size()}
func run(h: Control, fixture: Dictionary) -> Dictionary:
	var root: String = h.controller.mods.root
	var package := manifest("door.review")
	package.content = ["profile.json","locks.json"]; package.capabilities = ["data.nonmagical-mechanisms-v1"]
	write(root.path_join("Mods/Doors/mod.json"),JSON.stringify(package))
	write(root.path_join("Mods/Doors/profile.json"),JSON.stringify({"domain":"loc.mechanisms","path":"profiles","operation":"patch","entries":[{"id":"ordinary","value":{"duration":1.4,"show_exact":true}}]}))
	write(root.path_join("Mods/Doors/locks.json"),JSON.stringify({"domain":"loc.mechanisms","path":"layouts","operation":"patch","entries":[{"id":"privateers-hold","value":{"overrides":{"placement-00001/record-00284":{"model":55005,"raw_lock":16,"lock":3}}}}]}))
	write(root.path_join("Overrides/door-profile.json"),JSON.stringify({"domain":"loc.mechanisms","path":"profiles","operation":"patch","entries":[{"id":"ordinary","value":{"duration":1.3}}]}))
	write(root.path_join("Overrides/door-locks.json"),JSON.stringify({"domain":"loc.mechanisms","path":"layouts","operation":"patch","entries":[{"id":"privateers-hold","value":{"overrides":{"placement-00001/record-00284":{"model":55005,"raw_lock":16,"lock":2}}}}]}))
	h.controller.mods.rescan()
	if not h.controller.mods.rows().any(func(r: Dictionary): return r.id == "door.review" and r.enabled): h.controller.mods.edit("door.review","toggle")
	passage_only = fixture.stage == "passage"
	if not passage_only: return await super.run(h,fixture)
	var selected := fixture.duplicate(true)
	selected.stage = "mechanism-probe"
	return await super.run(h,selected)
func result() -> Dictionary:
	var r := super.result()
	r.fixture = "ph-doors-v1"
	if passage_only: r.stage = "passage"
	return r
func content_profile_choice() -> String: return "save"
func mechanism_probe() -> void:
	if passage_only:
		await changed_boundary_checks()
		if not checks.all(func(c: Dictionary): return c.expected == c.actual): return
		await save_checks()
		if not checks.all(func(c: Dictionary): return c.expected == c.actual): return
		await after_save_boundary_checks()
		await return_title()
		return
	select_control("Survey: Upper central hall"); await wait_entry(); await frames(12)
	check("mechanism probe ordinary entry",true,core.snapshot().ready)
	if not core.snapshot().ready: return
	var a: Node = shell.dungeon_assembly; var owner: Node = a.mechanism_owner()
	var control: Dictionary = owner._states["placement-00001/record-00231"]
	var panel: Dictionary = owner._states["placement-00001/record-00230"]
	aim_at(control.node.global_transform*control.centre); await frames(2); await activate_door(); await frames(120)
	check("mechanism probe reaches source endpoint",true,panel.open)
	var passage := plan(Vector3(7.95,32.92,-49.125),0.4,0.2)
	observations.secret_passage_route = observations.route_plan.duplicate(true)
	check("probe bookshelf capsule route",true,not passage.is_empty())
	if not passage.is_empty(): check("probe actual bookshelf walk",true,await walk_path(passage,0.06))
	aim_at(panel.node.global_transform*panel.centre); await frames(2)
	observations.mechanism_progress = panel.motion.duplicate(true)
	observations.mechanism_obstructions = []
	for progress in [0.0,0.001,0.01,0.1,0.5,1.0]:
		var query := PhysicsShapeQueryParameters3D.new(); query.shape = panel.box; query.transform = panel.node.get_parent().global_transform*owner._pose(panel,progress)*Transform3D(Basis.IDENTITY,panel.centre)
		query.collision_mask = 1; query.exclude = [panel.body.get_rid(),shell.placement._actor.get_rid()]
		var bindings := []
		for hit: Dictionary in panel.node.get_world_3d().direct_space_state.intersect_shape(query,128):
			var key: String = a._hit_record(hit.collider,int(hit.shape)) if hit.collider is StaticBody3D else "actor"
			var b: Dictionary = a._committed.bindings.get(key,{})
			bindings.append({"key":key,"model":b.get("record",{}).get("model_id"),"record_sha256":preload("res://scripts/data/variant_resolution.gd").digest(b.get("record",{})),"bounds":b.get("bounds"),"class":hit.collider.get_class()})
		observations.mechanism_obstructions.append({"progress":progress,"hits":bindings})
	await labelled_capture("mechanism-obstruction-probe","Source bookshelf motion / obstruction witness")
	await return_title()
func aim_at(point: Vector3) -> void:
	var eye: Vector3 = shell.view.combat_aim(core.snapshot().session).origin
	var d := (point-eye).normalized()
	shell.view.place_facing(core.snapshot().session,{"version":1,"yaw":rad_to_deg(atan2(d.x,-d.z)),"pitch":-rad_to_deg(asin(d.y))})
func activate_door(mode_key: Key = KEY_2) -> void:
	key(mode_key,true); await frames(1); key(mode_key,false); await frames(1)
	for pressed in [true,false]:
		var event := InputEventMouseButton.new(); event.button_index = MOUSE_BUTTON_LEFT; event.pressed = pressed; event.position = host.get_viewport().get_visible_rect().get_center()
		host.get_viewport().push_input(event); await frames(1)
func sample(point: Vector3, excluded: Array[RID]) -> Vector3:
	var space: PhysicsDirectSpaceState3D = shell.dungeon_assembly.placement_space(shell.dungeon_assembly._committed.ticket)
	var ray := PhysicsRayQueryParameters3D.create(point+Vector3.UP*0.9,point-Vector3.UP*0.9,1,excluded)
	var floor_hit := space.intersect_ray(ray)
	if floor_hit.is_empty() or floor_hit.normal.y < 0.707: return Vector3.INF
	var centre: Vector3 = floor_hit.position+Vector3.UP*0.92
	var q := PhysicsShapeQueryParameters3D.new(); q.shape = shell.placement._shape.shape; q.transform.origin = centre; q.collision_mask = 1; q.exclude = excluded
	return centre if space.intersect_shape(q,1).is_empty() else Vector3.INF
func plan(destination: Vector3, tolerance := 1.6, step_size := 0.4) -> Array:
	var origin: Vector3 = shell.placement.snapshot().position
	var owner: Node = shell.dungeon_assembly.mechanism_owner()
	var excluded: Array[RID] = [shell.placement._actor.get_rid()]
	for s: Dictionary in owner._states.values():
		if s.ordinary: excluded.append(s.body.get_rid())
	var first := Vector3i(0,0,roundi(origin.y/0.4)); var queue := [first]; var cursor := 0
	route_nodes = {first:origin}; route_parents = {}
	var found := Vector3i(99999,99999,99999)
	while cursor < queue.size() and queue.size() < 32000:
		var at: Vector3i = queue[cursor]; cursor += 1
		var current: Vector3 = route_nodes[at]
		if Vector2(current.x-destination.x,current.z-destination.z).length() < tolerance and absf(current.y-destination.y) < 1.0: found = at; break
		for step: Vector3i in [Vector3i(1,0,0),Vector3i(-1,0,0),Vector3i(0,1,0),Vector3i(0,-1,0)]:
			var next := at+step
			if absi(next.x) > 150 or absi(next.y) > 150: continue
			var point := Vector3(origin.x+next.x*step_size,current.y-0.92,origin.z+next.y*step_size)
			var centre := sample(point,excluded)
			if not centre.is_finite() or absf(centre.y-current.y) > 0.42: continue
			next.z = roundi(centre.y/0.4)
			if route_nodes.has(next): continue
			route_nodes[next] = centre; route_parents[next] = at; queue.append(next)
	var path := []
	if found.x != 99999:
		while found != first: path.push_front(route_nodes[found]); found = route_parents[found]
		if path.is_empty(): path.append(origin)
	observations.route_plan = {"samples":queue.size(),"expanded":cursor,"points":path.size(),"from":origin,"destination":destination}
	return path
func walk_path(path: Array, tolerance := 0.14) -> bool:
	for index in path.size():
		if not core.snapshot().ready or not core.gates.simulation():
			key(KEY_W,false); observations.route_stopped = {"index":index,"reason":"Session no longer permits live navigation."}; return false
		var destination: Vector3 = path[index]
		var origin: Vector3 = shell.placement.snapshot().position
		var direction := Vector3(destination.x-origin.x,0,destination.z-origin.z)
		if direction.length() < tolerance: continue
		var q := PhysicsShapeQueryParameters3D.new(); q.shape = shell.placement._shape.shape; q.transform.origin = destination; q.collision_mask = 1; q.exclude = [shell.placement._actor.get_rid()]
		var space: PhysicsDirectSpaceState3D = shell.dungeon_assembly.placement_space(shell.dungeon_assembly._committed.ticket)
		if space == null:
			key(KEY_W,false); observations.route_stopped = {"index":index,"reason":"Current geometry unavailable."}; return false
		var owner: Node = shell.dungeon_assembly.mechanism_owner()
		for hit: Dictionary in space.intersect_shape(q,16):
			var door: String = owner.key_for(hit.collider)
			if door.is_empty(): continue
			var s: Dictionary = owner._states[door]
			if not s.ordinary or s.open: continue
			if s.lock > 0: return false
			aim_at(s.node.global_transform*s.centre); await frames(2)
			var target: Dictionary = core.interactions.target()
			if target.get("target",{}).get("id") != s.id: return false
			await activate_door(); await frames(110)
			if not s.open: return false
		aim_at(origin+direction*4+Vector3.UP*0.63)
		await frames(1); key(KEY_W,true)
		var reached := false
		for tick in 35:
			await host.get_tree().physics_frame
			var pose: Vector3 = shell.placement.snapshot().position
			if Vector2(pose.x-destination.x,pose.z-destination.z).length() < tolerance or (pose-origin).dot(direction) >= direction.length_squared(): reached = true; break
		key(KEY_W,false); await frames(1)
		if not reached:
			observations.route_stopped = {"index":index,"destination":destination,"position":shell.placement.snapshot().position,"reason":shell.ground.reason}
			return false
	return true
func changed_boundary_checks() -> void:
	# The independent wall test finishes on a steep collision face. Use
	# ordinary entry again so the door course starts on supported ground.
	if not passage_only: await return_title()
	select_control("Explore Privateer's Hold"); await wait_entry(); await frames(6)
	check("ordinary cave door entry",true,core.snapshot().ready)
	if not core.snapshot().ready: return
	var owner: Node = shell.dungeon_assembly.mechanism_owner()
	var policy: Dictionary = core.items.definitions.query("loc.mechanisms","profiles","ordinary").record
	check("loose door motion wins over MOD",1.3,owner.profile.duration)
	check("MOD exact-chance option reaches actual owner",true,owner.profile.show_exact)
	check("door motion loose provenance","@loose",policy.fields.duration.provider)
	check("door option MOD provenance","door.review",policy.fields.show_exact.provider)
	check("source physical lock guarded interpretation",2,owner._states["placement-00001/record-00284"].lock)
	var s: Dictionary = owner._states["placement-00001/record-00091"]
	var centre: Vector3 = s.node.global_transform*s.centre
	var path := plan(Vector3(centre.x,0.92,centre.z))
	observations.cave_route = observations.route_plan.duplicate(true)
	check("cave route planned against actual full capsule",true,not path.is_empty())
	if path.is_empty(): return
	var walked := await walk_path(path)
	check("walked ordinary cave route",true,walked)
	if not walked: return
	await labelled_capture("door-cave-approach","Cave source door — placement-00001 / record-00091")
	aim_at(centre); await frames(3)
	var found: Dictionary = core.interactions.target()
	observations.first_door_target = found
	check("stock aim selects actual cave door",s.id,found.get("target",{}).get("id"))
	if found.get("target",{}).get("id") != s.id: return
	var wall := StaticBody3D.new(); var shape := CollisionShape3D.new(); var box := BoxShape3D.new(); box.size = Vector3(0.3,2,2)
	shape.shape = box; wall.add_child(shape); shell.dungeon_assembly._live.add_child(wall)
	var eye: Vector3 = shell.view.combat_aim(core.snapshot().session).origin
	wall.global_position = eye+(centre-eye).normalized()*0.6
	await frames(3); check("nearer physical wall is never skipped",false,core.interactions.target().ok)
	wall.free(); await frames(3)
	await activate_door(KEY_3)
	check("Info leaves cave door closed",false,s.open or not s.motion.is_empty())
	await activate_door(KEY_2)
	check("stock Activate starts door motion",true,not s.motion.is_empty())
	check("moving door nonblocking",0,s.body.collision_layer)
	check("active transition exposes exact save restriction",false,owner.save_status().ok)
	check("prior closed target is stale after motion starts",false,owner.target_current(found.target))
	var moving: Dictionary = s.motion.duplicate(true)
	await activate_door()
	check("busy click does not reverse",moving.get("to"),s.motion.get("to"))
	shell.pause(); await frames(2)
	var frozen: Transform3D = s.node.transform
	await frames(5); check("pause freezes door pose",frozen,s.node.transform)
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	await save_named("PH moving transition rejected",false)
	check("moving save failure explains owner restriction",true,terminals[-1].get("reason","").contains("finish moving"))
	if shell.save_picker.active(): shell.save_picker.back()
	shell.render(); select_control("Resume"); await frames(110)
	check("source cave door opens",true,s.open)
	check("open door remains nonblocking",0,s.body.collision_layer)
	var normal: Vector3 = (s.node.get_parent().global_transform*s.base).basis*Vector3.BACK
	var solid_ray := PhysicsRayQueryParameters3D.create(centre-normal*0.6,centre+normal*0.6,1,[shell.placement._actor.get_rid()])
	var hit: Dictionary = s.node.get_world_3d().direct_space_state.intersect_ray(solid_ray)
	check("applicable projectile-mask witness passes open door",false,hit.get("collider") == s.body)
	await labelled_capture("door-cave-open","Operating source door — no leaf omission")
	# A coarse 0.4 m grid can miss the entire tolerance disk at a cell corner.
	path = plan(Vector3(centre.x,0.92,centre.z),0.12,0.1)
	var inside := not path.is_empty() and await walk_path(path,0.05)
	check("walked full capsule into open doorway",true,inside)
	if not inside: return
	observations.open_doorway = shell.placement.snapshot()
	await labelled_capture("door-cave-passage","Actual capsule in the open cave doorway")
	await save_extra("PH open passage")
	# Open leaf remains a deliberate target. The short closure stays visually closed
	# and nonblocking while the real actor occupies its closed volume.
	aim_at(s.node.global_transform*s.centre); await frames(2); await activate_door()
	await frames(110)
	check("occupied closed door waits without pushing",true,s.pending)
	check("occupied closed door stays nonblocking",0,s.body.collision_layer)
	check("occupied closure remains saveable",true,owner.save_status().ok)
	observations.door_state = owner.snapshot()
	var invalid: Dictionary = owner.snapshot(); invalid.records.erase("placement-00001/record-00091")
	check("required missing native door data rejects",false,shell.dungeon_assembly.mechanism_native_owner().save_validate(invalid).ok)
	invalid = owner.snapshot(); invalid.records["placement-00001/record-00230"].pending = true
	check("non-door native blocking state rejects",false,shell.dungeon_assembly.mechanism_native_owner().save_validate(invalid).ok)
	await labelled_capture("door-occupied-close","Closed appearance; blocking waits for capsule clearance")

func after_save_boundary_checks() -> void:
	if shell.windows.top().get("window") == "pause": shell.render(); select_control("Resume"); await frames(3)
	var owner: Node = shell.dungeon_assembly.mechanism_owner(); var s: Dictionary = owner._states["placement-00001/record-00091"]
	# Main generation already captured the occupied closed state.
	aim_at(s.node.global_transform*s.centre); await frames(2); await activate_door(); await frames(110)
	var path := plan(Vector3(23.4,0.92,-19.2),0.2,0.2)
	check("ordinary route leaves cave through operating door",true,not path.is_empty() and await walk_path(path))
	check("full capsule crossed the source doorway",true,shell.placement.snapshot().position.x > 22.9)
	await frames(3)
	check("ordinary doorway occupancy released",false,s.pending)
	await labelled_capture("door-cave-exited","On foot beyond source cave door — ordinary Explore entry")
	shell.pause(); await frames(2)

func save_checks() -> void:
	await super.save_checks()
	var path: String = sandbox.path_join("native-expected.json")
	if FileAccess.file_exists(path):
		var expected: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		expected.mechanisms = shell.dungeon_assembly.mechanism_owner().snapshot()
		write(path,JSON.stringify(expected))
func restored_boundary_checks(expected: Dictionary) -> void:
	var owner: Node = shell.dungeon_assembly.mechanism_owner()
	check("cold native current door state exactly restored",true,preload("res://scripts/data/actor_input_formats.gd").equal_input(expected.get("mechanisms"),owner.snapshot()))
	check("restored occupied closure remains pending",true,owner._states["placement-00001/record-00091"].pending)
	check("native door hydration consumes no draws",0,core.randomness.snapshot().sources.combat.logical_count)

func save_extra(label: String) -> void:
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	if shell.windows.top().get("window") != "pause": shell.pause(); await frames(2)
	var identity: Dictionary = await save_named(label)
	if not identity.is_empty():
		extra_saves.append({"label":label,"identity":identity,"mechanisms":shell.dungeon_assembly.mechanism_owner().snapshot(),"position":shell.placement.snapshot().position,"practice":core.actors.projection(core.snapshot().session,"player").record.progression.practice.lockpicking})
		extra_saves[-1].mode = core.interactions.mode
		write(sandbox.path_join("native-extras.json"),JSON.stringify(preload("res://scripts/save/native_vectors.gd").encode(extra_saves)))
	if shell.save_picker.active(): shell.save_picker.back()
	shell.render(); select_control("Resume"); await frames(2)

func boundary_checks() -> void:
	await super.boundary_checks()
	var a: Node = shell.dungeon_assembly
	var live: Dictionary = a._committed.ticket.duplicate(true)
	var scope: String = core.snapshot().session
	var hold: int = core.gates.acquire("door-boundary",scope,["simulation","input"])
	for fault in ["missing-secret-link","changed-lock-input","changed-sweep-peer"]:
		var build: Dictionary = a.begin({"id":fault,"requester":"door-source-guard","session":scope,"core_ticket":{},"content_ticket":core.items.definitions.content_ticket(),"preparation":"door-boundary","layout":"packs/ph#privateers-hold"})
		var ticket: Dictionary = build.get("ticket",{})
		while build.get("kind") == "staging": build = a.step(ticket)
		if build.get("kind") != "staged": check("door guard stages "+fault,"staged",build.get("kind")); continue
		if fault == "missing-secret-link": a._stage.bindings["placement-00001/record-00231"].action_target = ""
		elif fault == "changed-sweep-peer": a._stage.bindings["placement-00001/record-00232"].record.model_id = 41018
		else: a._stage.bindings["placement-00001/record-00284"].record.trigger_starting_lock = 32
		var rejected: Dictionary = await a.finish(ticket)
		check("source guard rejects "+fault,"invalid_mechanisms",rejected.get("kind"))
		check("source guard preserves live owner "+fault,live,a._committed.ticket)
		check("source guard releases preparation "+fault,true,a._stage.is_empty() and a._prepared.is_empty())
	core.gates.release(hold,"door-boundary")

func survey_boundary_checks(review: Dictionary) -> void:
	var owner: Node = shell.dungeon_assembly.mechanism_owner()
	if review.id == "survey-1":
		var s: Dictionary = owner._states["placement-00001/record-00231"]
		var centre: Vector3 = s.node.global_transform*s.centre
		var path := plan(Vector3(centre.x,32.92,centre.z))
		check("source control has capsule approach",true,not path.is_empty())
		if not path.is_empty():
			check("walked source control approach",true,await walk_path(path))
			aim_at(centre); await frames(2)
			check("selected actual source control",s.id,core.interactions.target().get("target",{}).get("id"))
			await labelled_capture("secret-control","Source control 00231 — Activate30 linked to 00230")
			await activate_door(KEY_3)
			var panel: Dictionary = owner._states["placement-00001/record-00230"]
			check("secret Info is pure",true,panel.motion.is_empty() and not panel.open)
			await activate_door(KEY_1)
			check("wrong secret trigger leaves linked panel unchanged",true,panel.motion.is_empty() and not panel.open)
			var obstruction := StaticBody3D.new(); var shape := CollisionShape3D.new(); var box := BoxShape3D.new(); box.size = Vector3(0.4,0.4,0.4); shape.shape = box; obstruction.add_child(shape)
			shell.dungeon_assembly._live.add_child(obstruction); obstruction.global_position = panel.node.global_transform*panel.centre; await frames(2)
			await activate_door(); check("source link starts panel motion",true,not panel.motion.is_empty())
			await frames(12)
			check("unadmitted solid stops panel at last valid pose",0.0,panel.motion.get("elapsed",-1))
			check("blocked panel cannot publish endpoint",false,panel.open)
			obstruction.queue_free(); await frames(2)
			await activate_door(); await frames(125)
			check("source rotation completes once",true,panel.open)
			var retained: int = owner._states.size(); var targets: int = core.interactions._targets.size()
			for repeat in 4:
				aim_at(centre); await frames(2); await activate_door(); await frames(115)
			check("later deliberate source activations remain available",true,panel.open)
			check("repeated links retain only current records",retained,owner._states.size())
			check("repeated links do not grow target registrations",targets,core.interactions._targets.size())
			check("completed motion work released",true,panel.motion.is_empty())
			var started := Time.get_ticks_usec()
			for query in 1000: owner.projection("placement-00001/record-00230")
			observations.live_door_queries_usec = Time.get_ticks_usec()-started
			started = Time.get_ticks_usec(); owner.snapshot(); observations.door_snapshot_usec = Time.get_ticks_usec()-started
			aim_at(panel.node.global_transform*panel.centre); await frames(2)
			await labelled_capture("secret-panel-open","Source panel 00230 — endpoint, original concealed mesh retained")
			var passage := plan(Vector3(7.95,32.92,-49.125),0.4,0.2)
			observations.secret_passage_route = observations.route_plan.duplicate(true)
			check("opened bookshelf exposes actual capsule route",true,not passage.is_empty())
			if not passage.is_empty():
				check("walked through real source bookshelf passage",true,await walk_path(passage,0.06))
				await labelled_capture("secret-passage-walked","Walked into original concealed closet through opened 00230")
			await save_extra("PH selected secret state")
	elif review.id == "survey-lock":
		# The explicit lock-review landing is a source-bound fresh session. The
		# normal opening independently proves on-foot operation and passage.
		var locked: Dictionary = owner._states["placement-00001/record-00284"]
		var centre: Vector3 = locked.node.global_transform*locked.centre
		var path := plan(Vector3(centre.x,20.12,centre.z))
		observations.lock_route = observations.route_plan.duplicate(true)
		check("source lock capsule route found",true,not path.is_empty())
		if not path.is_empty():
			check("walked to real source lock",true,await walk_path(path))
			aim_at(centre); await frames(3)
			check("real source lock is targeted",locked.id,core.interactions.target().get("target",{}).get("id"))
			var before: int = core.randomness.snapshot().sources.combat.logical_count
			await activate_door(KEY_3); check("locked Info consumes no draw",before,core.randomness.snapshot().sources.combat.logical_count)
			await activate_door(KEY_1)
			check("real eligible pick uses one draw",before+1,core.randomness.snapshot().sources.combat.logical_count)
			observations.real_pick = {"failed_skill":locked.failed_skill,"lock":locked.lock,"feedback":core.interactions.last_result}
			if locked.lock > 0:
				check("failed live skill recorded",10,locked.failed_skill)
				await activate_door(KEY_1); check("failed-skill retry uses no draw",before+1,core.randomness.snapshot().sources.combat.logical_count)
			await frames(110); await save_extra("PH physical lock state")
			if not core.physical.environment_struck.is_connected(_strike_event): core.physical.environment_struck.connect(_strike_event)
			if not core.physical.attack_settled.is_connected(_strike_settled): core.physical.attack_settled.connect(_strike_settled)
			var practice: int = core.actors.projection(core.snapshot().session,"player").record.progression.practice["hand-to-hand"]
			core.physical.faults.after_mechanism = true
			var failures := 0
			for attempt in 24:
				if locked.lock == 0: break
				aim_at(locked.node.global_transform*locked.centre); await frames(2)
				await swing()
				if locked.lock > 0: failures += 1
			check("real locked bashing resolves a failure",true,failures > 0)
			check("real repeated bashing unlocks without door health",0,locked.lock)
			check("environment strikes award no hand practice",practice,core.actors.projection(core.snapshot().session,"player").record.progression.practice["hand-to-hand"])
			check("one environmental delivery per committed swing",strike_costs.size(),strike_events.size())
			check("environment delivery released after consumption",0,core.physical._environment_pending.size())
			check("CHAR swing processing released",0,core.actors.projection(core.snapshot().session,"player").record.get("combat",{}).get("attacks",{}).size())
			observations.real_bash = {"failures":failures,"events":strike_events,"costs":strike_costs.size(),"lock":locked.lock}
			await frames(110); await save_extra("PH unlocked physical door")
			await return_title()
			var material := PackedByteArray(); material.resize(32)
			for trial in range(1,4096):
				material.encode_u32(0,trial)
				var random: RefCounted = preload("res://scripts/rule/seed_derivation.gd").derive(material,"combat").source
				if preload("res://scripts/rule/random_mapping.gd").percentile(5,random).success: break
			host.fixture["actor_material_hex"] = material.hex_encode()
			observations.pick_success_material = material.hex_encode()
			select_control("Survey: Physical lock — review landing"); await wait_entry(); await frames(12)
			check("fresh source lock review ready",true,core.snapshot().ready)
			if not core.snapshot().ready: return
			owner = shell.dungeon_assembly.mechanism_owner(); locked = owner._states["placement-00001/record-00284"]
			check("fresh visit restores authored lock",2,locked.lock)
			check("fresh visit clears failed skill",null,locked.failed_skill)
			aim_at(locked.node.global_transform*locked.centre); await frames(2)
			before = core.randomness.snapshot().sources.combat.logical_count
			await activate_door(KEY_1)
			check("successful pick consumes one actual percentile",before+1,core.randomness.snapshot().sources.combat.logical_count)
			await frames(110)
			check("controlled seed succeeds under genuine five-percent chance",0,locked.lock)
			check("successful pick awards actual CHAR practice once",1,core.actors.projection(core.snapshot().session,"player").record.progression.practice.lockpicking)
			check("successful pick releases CHAR delivery",true,core.actors._lockpick_pending.is_empty())
			await save_extra("PH successful pick")
	else:
		var candidates: Array = owner._states.values().filter(func(s: Dictionary): return s.ordinary and s.key.begins_with("placement-0000"+str(int(review.id.trim_prefix("survey-")))) and absf(s.node.global_position.y-shell.placement.snapshot().position.y) < 2.5)
		candidates.sort_custom(func(a: Dictionary,b: Dictionary): return a.node.global_position.distance_squared_to(shell.placement.snapshot().position) < b.node.global_position.distance_squared_to(shell.placement.snapshot().position))
		if candidates.is_empty(): check("source door available "+review.id,true,false); return
		var s: Dictionary = candidates[0]; var centre: Vector3 = s.node.global_transform*s.centre
		var path := plan(Vector3(centre.x,s.node.global_position.y+0.92,centre.z))
		check("representative approach "+review.id,true,not path.is_empty())
		if path.is_empty(): return
		check("representative actual walk "+review.id,true,await walk_path(path))
		aim_at(centre); await frames(2); await activate_door(); await frames(110)
		check("representative source door opens "+review.id,true,s.open)
		await labelled_capture("door-"+review.id,s.key+" — real source door in independent placement")

func cold_reader() -> void:
	var expected: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(sandbox.path_join("native-expected.json")))
	observations.native_mechanism_preflight = shell.dungeon_assembly.mechanism_native_owner().save_validate(expected.mechanisms)
	check("cold required mechanism preflight",true,observations.native_mechanism_preflight.ok)
	await super.cold_reader()
	var path: String = sandbox.path_join("native-extras.json")
	if not FileAccess.file_exists(path): return
	var extras: Array = JSON.parse_string(FileAccess.get_file_as_string(path))
	for saved: Dictionary in extras:
		await load_slot(saved.identity)
		check("cold extra native ready "+saved.label,true,core.snapshot().ready)
		if not core.snapshot().ready: return
		shell.pause(); await frames(2)
		check("cold extra current states "+saved.label,true,preload("res://scripts/data/actor_input_formats.gd").equal_input(saved.mechanisms,shell.dungeon_assembly.mechanism_owner().snapshot()))
		check("cold extra practice "+saved.label,float(saved.practice),float(core.actors.projection(core.snapshot().session,"player").record.progression.practice.lockpicking))
		var pose: Vector3 = preload("res://scripts/save/native_vectors.gd").decode(saved.position,{})
		check("cold extra saved pose "+saved.label,true,shell.placement.snapshot().position.distance_to(pose) < 0.08)
		check("cold extra selected mode "+saved.label,saved.mode,core.interactions.mode)
		check("cold extra no mechanism sound replay "+saved.label,false,shell.local_audio.voices.keys().any(func(key: String): return key.begins_with("mechanism-")))
		check("cold extra no replay draw "+saved.label,0,core.randomness.snapshot().sources.combat.logical_count)
		await return_title()
