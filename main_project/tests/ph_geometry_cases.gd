extends "res://tests/m2_persistence_cases.gd"
## One selected PH-01 composition, real entry/owners and cold native reader.
## Controlled inputs: seed/storage/UI events and named failure injections.
const Frame = preload("res://scripts/data/layout_geometry_frame.gd")
const Scenario = preload("res://scripts/data/m2_scenarios.gd")
var _entry_order := []
var _published_prepare_serial := -1
func changed_boundary_checks() -> void: pass
func restored_boundary_checks(_expected: Dictionary) -> void: pass
func survey_boundary_checks(_review: Dictionary) -> void: pass
func after_save_boundary_checks() -> void: pass
func mechanism_probe() -> void: pass
func texture_review() -> void: pass
func movement_review() -> void: pass
func content_profile_choice() -> String: return "run"
func _record_save_terminal(value: Dictionary) -> void: terminals.append(value.duplicate(true))

# No disclosed groups. Use the Labeled control, then restore the original style
# while details are open. The details panel stays in the native viewport.
var _restore_game_cursor := false
func restore_game_cursor() -> void:
	if _restore_game_cursor and shell.view.cursor_mode: shell.view.toggle()
	_restore_game_cursor = false

func open_labeled_details(first_effect := false) -> bool:
	var composition: Node = host.controller.providers.view_composition
	var previous: String = composition.configuration.hud_style
	var ui: Control = shell.vitals_view
	composition.select("hud_style","labeled")
	for i in 3: await host.get_tree().process_frame
	var target: Button = ui._status
	if first_effect:
		check("Labeled Light button exposed",true,ui._effects.get_child_count() == 1)
		if ui._effects.get_child_count() != 1:
			composition.select("hud_style",previous)
			return false
		target = ui._effects.get_child(0)
	ui._hud_scroll.ensure_control_visible(target)
	for i in 2: await host.get_tree().process_frame
	var ready: bool = target.is_visible_in_tree() and not target.disabled
	check("Labeled HUD Details available",true,ready)
	if ready:
		if DisplayServer.get_name() == "headless":
			target.pressed.emit()
		else:
			_restore_game_cursor = not shell.view.cursor_mode and shell.view.toggle()
			var point: Vector2 = target.get_global_rect().get_center()
			if ui._hud_viewport != null:
				var rect: Rect2 = ui._hud_container.get_global_rect()
				point = rect.position+point/Vector2(ui._hud_viewport.size_2d_override)*rect.size
			var motion := InputEventMouseMotion.new()
			motion.position = point
			motion.global_position = point
			host.get_viewport().push_input(motion,true)
			for down in [true,false]:
				var event := InputEventMouseButton.new()
				event.position = point
				event.global_position = point
				event.button_index = MOUSE_BUTTON_LEFT
				event.pressed = down
				host.get_viewport().push_input(event,true)
	composition.select("hud_style",previous)
	for i in 3: await host.get_tree().process_frame
	var opened: bool = shell.windows.top().get("window") == "vitals_details"
	check("Labeled control opens native detail",true,opened and ui._details_scroll.is_visible_in_tree())
	return opened

func result() -> Dictionary:
	var r := super.result()
	r.fixture = "ph-geometry-v1"
	return r

func record_order(_old: Dictionary, current: Dictionary, _reason: String) -> void:
	if core.last_intent.get("mode") == "new" and current.phase in ["preflight","baseline","initializing"]:
		_entry_order.append(not core.gates.simulation() and (not current.ready or current.phase == "preflight"))

func geometry_checks() -> void:
	var assembly: Node = shell.dungeon_assembly
	var geometry: Dictionary = assembly.projection(assembly._committed.ticket)
	check("five original occurrences",5,geometry.occurrences.size())
	check("all source models instantiated",365,assembly.measurements.geometry_instances)
	check("shared builds for all selected models",137,assembly.measurements.unique_geometry_builds)
	check("all declared source seams qualified",8,geometry.connections.size())
	check("all source door bindings retained",58,geometry.door_bindings.size())
	check("all ordinary doors have their state owner",58,geometry.operating_door_bindings.size())
	check("no ordinary door owner is pending",0,geometry.pending_door_bindings.size())
	check("no review door suppression",{},geometry.suppressed)
	var counts := {"model":0,"flat":0,"light":0,"fixed":0,"random":0,"treasure":0}
	for binding: Dictionary in geometry.bindings.values():
		var r: Dictionary = binding.record
		counts[r.type] = counts.get(r.type,0)+1
		if r.type == "flat" and r.texture.archive == 199:
			if r.texture.record == 16: counts.fixed += 1
			if r.texture.record == 15: counts.random += 1
			if r.texture.record == 19: counts.treasure += 1
	for field in ["model","flat","light","fixed","random","treasure"]:
		check("retained source "+field,{"model":365,"flat":186,"light":71,"fixed":25,"random":17,"treasure":8}[field],counts[field])
	check("one player and all fixed and random PH spawns",1+counts.fixed+counts.random,core.actors._actors.size())
	check("no enemy construction retained",0,core.enemies._operations.size())
	check("real player physical combat available",true,core.physical.available())
	check("all ordinary source doors owned",58,assembly.mechanism_owner()._states.values().filter(func(s: Dictionary): return s.ordinary).size())
	check("ordinary doors, bookshelf pair and lift trio",63,assembly.mechanism_owner()._states.size())
	var unknown: Dictionary = geometry.bindings["placement-00001/record-00371"].record
	check("unknown27 raw target retained",{"kind":27,"target_address":-2},unknown.unused_action.raw)
	check("unknown27 parameters retained",[3,4,31,19568],[unknown.flags,unknown.magnitude,unknown.sound_index,unknown.address])
	check("unknown27 has no executable action",false,unknown.has("action"))
	check("unknown27 owner pending",false,geometry.unknown_action_owner_ready)
	for edge in [["record-00231","record-00230"],["record-00301","record-00304"],["record-00304","record-00303"]]:
		check("known deferred edge "+edge[0],"placement-00001/"+edge[1],geometry.bindings["placement-00001/"+edge[0]].action_target)
	var source: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/dungeon_opening_geometry_observation.json"))
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry_resources.json"))
	for name in source.sources: check("independent source identity "+name,source.sources[name],manifest.sources[name])
	for p: Dictionary in source.placements:
		var occurrence: Dictionary = geometry.occurrences.filter(func(o: Dictionary): return o.placement.id == p.id)[0]
		check("source placement "+p.id,true,occurrence.transform.origin.distance_to(Vector3(float(p.grid[0])*51.2,0,-float(p.grid[1])*51.2)) < 0.001)
		for r: Dictionary in p.records:
			if not r.has("expected_bounds"): continue
			var b: Dictionary = geometry.bindings[p.id+"/"+r.id]
			var low: Array = r.expected_bounds[0]; var high: Array = r.expected_bounds[1]
			check("independent bounds "+p.id+"/"+r.id,true,b.bounds.position.distance_to(Vector3(low[0],low[1],low[2])) < Frame.POSITION_TOLERANCE and b.bounds.end.distance_to(Vector3(high[0],high[1],high[2])) < Frame.POSITION_TOLERANCE)
			var normal: Array = r.first_plane_normal
			check("independent normal "+p.id+"/"+r.id,true,b.geometry_probe.normal.distance_to(Vector3(normal[0],normal[1],normal[2])) < Frame.NORMAL_TOLERANCE)
	var scenery_count := 0
	for node: Node in assembly._live.get_children():
		for visuals: Node in node.get_children():
			if visuals.get_script() == preload("res://scripts/av/world_billboards.gd"): scenery_count += visuals._instances.size()
	check("all non-editor flats use real AV billboards",130,scenery_count)
	observations.inventory = counts
	observations.assembly = assembly.measurements.duplicate(true)
	observations.memory = {"static_bytes":OS.get_static_memory_usage(),"static_peak_bytes":OS.get_static_memory_peak_usage()}
	var serial: int = assembly._serial
	var started := Time.get_ticks_usec()
	for i in 100:
		assembly.binding(geometry.ticket,"placement-00001","record-00216")
		assembly.readiness(geometry.ticket)
	observations.point_queries_usec = Time.get_ticks_usec()-started
	check("point queries never reconstruct",serial,assembly._serial)

func boundary_checks() -> void:
	var assembly: Node = shell.dungeon_assembly
	var live: Dictionary = assembly._committed.ticket.duplicate(true)
	var scope: String = core.snapshot().session
	var hold: int = core.gates.acquire("PH-boundary",scope,["simulation","input"])
	for fault in ["cancel","stale","required-edge","required-resource"]:
		var request := {"id":"ph-"+fault,"requester":"PH-focused-check","session":scope,"core_ticket":{},"content_ticket":core.actors.definitions.content_ticket(),"preparation":"PH-boundary","layout":"packs/ph#privateers-hold"}
		var built: Dictionary = assembly.begin(request)
		check("boundary stages "+fault,"staging",built.get("kind"))
		if built.get("kind") != "staging": continue
		var ticket: Dictionary = built.ticket
		if fault == "cancel":
			var wrong := ticket.duplicate(true); wrong.serial += 100
			check("foreign cancel preserves stage","stale",assembly.cancel(wrong).kind)
			check("own stage cancels","cancelled",assembly.cancel(ticket).kind)
			check("cancelled step cannot publish","stale",assembly.step(ticket).kind)
		elif fault == "stale":
			assembly._stage.ticket.request.content_ticket = -1 # Controlled ticket retirement.
			check("stale candidate cannot stage","stale",assembly.step(assembly._stage.ticket.duplicate(true)).kind)
		elif fault == "required-resource":
			var classic: RefCounted = host.controller.providers.classic
			var model_source: RefCounted = classic._active["ARCH3D.BSA"]
			classic._active.erase("ARCH3D.BSA")
			built = assembly.step(ticket)
			classic._active["ARCH3D.BSA"] = model_source
			check("missing required resource rejects",false,built.get("ok",false))
		else:
			while built.get("kind") == "staging": built = assembly.step(ticket)
			assembly._stage.assembly.connections[0].b.path[-1][0] += 32 # Controlled bad seam.
			built = await assembly.finish(ticket)
			check("bad required edge rejects","broken_connection",built.get("kind"))
		check("failure preserves live geometry "+fault,live,assembly._committed.ticket)
		check("failure releases staging "+fault,true,assembly._stage.is_empty() and assembly._prepared.is_empty())
		check("failure keeps other hold "+fault,true,core.gates._holds.has(hold))
	core.gates.release(hold,"PH-boundary")
	# Real original-operation preparation coexists with the outgoing geometry.
	request_scenario(); await wait_entry()
	check("replacement preparation asks before retiring live session","confirmation",core.snapshot().phase)
	check("prepared replacement retains original live geometry",live,assembly._committed.ticket)
	if core.snapshot().phase == "confirmation":
		check("current and prepared requests alone retained",2,assembly._receipts.size())
		core.confirm(core.ticket(),false); await frames(3)
		check("cancelled checked preparation released",true,assembly._prepared.is_empty())
		check("cancel releases only prepared receipt",1,assembly._receipts.size())
		check("cancel preserves outgoing ready session",true,core.snapshot().ready and core.snapshot().session == scope)

func labelled_capture(name: String, label: String) -> void:
	if DisplayServer.get_name() == "headless": return
	var panel := PanelContainer.new(); panel.position = Vector2(12,12)
	var text := Label.new(); text.text = label+"\n"+str(shell.placement.snapshot().position)+" m | nonmagical door review"
	panel.add_child(text); host.add_child(panel)
	await capture(host,name)
	panel.free()

func walk_checks(label: String, ticks := 50, direction: Key = KEY_W) -> void:
	await frames(12)
	var before: Vector3 = shell.placement.snapshot().position
	key(direction,true)
	var collided := false
	for i in ticks:
		await host.get_tree().physics_frame
		collided = collided or shell.ground.last.get("collisions",0) > 0
		# The motor can stop on the steep cave face at support qualification,
		# before it attempts a slide. Confirm the actual capsule against stone.
		if label == "opening" and not collided and not shell.ground.last.get("contact_reason","").is_empty():
			var actor: CharacterBody3D = shell.placement._actor
			var hit := KinematicCollision3D.new()
			collided = actor.test_move(actor.global_transform,Vector3.FORWARD*0.15,hit) and hit.get_collider() is StaticBody3D
	key(direction,false); await frames(4)
	var after: Vector3 = shell.placement.snapshot().position
	check("ordinary movement "+label,true,before.distance_to(after) > 0.1)
	check("supported MOVE "+label,true,shell.ground.reason.is_empty())
	observations["walk-"+label] = {"before":before,"after":after,"collided":collided}
	if label == "opening": check("source cave collision encountered",true,collided)

func save_checks() -> void:
	observations.mechanism_native = shell.dungeon_assembly.mechanism_native_owner().save_validate(shell.dungeon_assembly.mechanism_owner().snapshot())
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	var identity: Dictionary = await save_named("PH geometry review")
	check("geometry generation saved",true,not identity.is_empty())
	if identity.is_empty(): return
	var pose: Vector3 = shell.placement.snapshot().position
	var scope: String = core.snapshot().session
	var expected := {"identity":identity,"position":[pose.x,pose.y,pose.z],"scenario":core.world.projection(scope).state.scenario,"current":core.actors.projection(scope,"player").record.current}
	write(sandbox.path_join("native-expected.json"),JSON.stringify(expected))
	var catalog: RefCounted = core.saves.publication_catalog()
	var selected: Dictionary = catalog.selected(identity,catalog.catalog.revision)
	var job := preload("res://scripts/save/preview_job.gd").new()
	job.path = catalog.root.path_join(selected.reference.file); job.reference = selected.reference
	var bytes: PackedByteArray = job.read().get("png",PackedByteArray())
	check("preview matches actual renderer",DisplayServer.get_name() != "headless",not bytes.is_empty())
	if not bytes.is_empty():
		var file := FileAccess.open(sandbox.path_join("ph-saved-preview.png"),FileAccess.WRITE); file.store_buffer(bytes); file.close()
		check("preview binds fresh generation",identity,terminals[-1].preview_evidence.identity)
	observations.native = {"identity":identity,"preview_bytes":bytes.size(),"capability":expected.scenario.capability}
	if shell.save_picker.active(): shell.save_picker.back()

func cold_reader() -> void:
	var expected: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(sandbox.path_join("native-expected.json")))
	var restored_pools := []
	var observe_restore := func(_old: Dictionary, current: Dictionary, _reason: String):
		if current.ready and current.phase == "ready" and core.last_intent.get("mode") == "load" and restored_pools.is_empty():
			restored_pools.append(core.actors.projection(current.session,"player").record.current.duplicate(true))
	core.state_changed.connect(observe_restore)
	await load_slot(expected.identity)
	core.state_changed.disconnect(observe_restore)
	check("fresh process restores five-block session",true,core.snapshot().ready)
	if not core.snapshot().ready: return
	shell.pause(); await frames(3)
	var scope: String = core.snapshot().session
	check("native capability preserved",expected.scenario,core.world.projection(scope).state.scenario)
	check("native capsule restores centre",true,shell.placement.snapshot().position.distance_to(Vector3(expected.position[0],expected.position[1],expected.position[2])) < 0.08)
	check("restored pools sampled before resumed simulation",1,restored_pools.size())
	if not restored_pools.is_empty():
		for pool in expected.current:
			check("native CHAR pool preserved "+pool,float(expected.current[pool]),float(restored_pools[0][pool]))
	check("native five placements",5,shell.dungeon_assembly._committed.occurrences.size())
	check("native player and 42 PH spawns",43,core.actors._actors.size())
	check("native lighting restored",true,is_instance_valid(core.provider._light))
	check("native player combat restored",true,core.physical.available())
	await restored_boundary_checks(expected)
	shell.render(); select_control("Resume"); await frames(4)
	await walk_checks("cold-load",20,KEY_S) # Saved at the cave wall; back away from it.
	await labelled_capture("ph-cold-load","Cold native continuation — after resumed WALK")
	await return_title()

func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.get("stage","review")
	var started := Time.get_ticks_usec()
	write(host.controller.mods.root.path_join("Overrides/ph-review.json"),JSON.stringify({"domain":"session.scenarios","path":"catalog","operation":"patch","entries":[{"id":Scenario.ENTRY_KEY,"value":{"lighting":{"ambient":0.6,"energy":0.9,"range":14}}}]}))
	host.controller.select_folder(fixture.classic_source)
	observations.prepare_usec = Time.get_ticks_usec()-started
	_published_prepare_serial = host.controller.providers.definitions.timings.prepare_serial
	check("full ordinary composition publishes",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok:
		observations.failure = {"reason":host.controller.prepared_content.get("reason"),"issues":host.controller.prepared_content.get("issues",[])}
		return result()
	host.controller.continue_to_menu(content_profile_choice()); host.render(); shell.synchronize_startup()
	_published_prepare_serial = host.controller.providers.definitions.timings.prepare_serial
	observations.prepare_usec = Time.get_ticks_usec()-started
	check("normal title provider",true,core.provider.get_script() == preload("res://scripts/session/m2_entry_provider.gd"))
	if stage in ["movement-review","movement-contact-reader"]:
		await movement_review()
		return result()
	if stage == "texture-review":
		await texture_review()
		return result()
	if stage == "mechanism-probe":
		await mechanism_probe()
		return result()
	if stage == "reader":
		await cold_reader()
	else:
		check("explicit door capability","dungeon-doors-native-v1",Scenario.native_identity(core.provider.scenario().record).capability)
		check("loose presentation attribution","@loose",core.provider.scenario().record.fields.lighting.provider)
		check("unlisted review route rejected",{},core.provider.selection("absent"))
		core.state_changed.connect(record_order)
		start_scenario(); await host.get_tree().process_frame
		var cancelled: Dictionary = core.ticket()
		core.cancel(cancelled); await frames(3)
		check("cancelled entry leaves title",true,not core.busy() and core.snapshot().session.is_empty())
		check("cancelled entry releases candidates",true,shell.dungeon_assembly._stage.is_empty() and shell.dungeon_assembly._prepared.is_empty())
		check("late readiness rejected",false,core.complete_readiness(cancelled,{"ok":true,"services":[]}))
		shell.render()
		if DisplayServer.get_name() != "headless": await capture(host,"ph-title")
		start_scenario(); await wait_entry()
		check("ordinary entry ready",true,core.snapshot().ready)
		observations.entry_timings = core.provider.timings.duplicate(true)
		if not core.snapshot().ready:
			observations.failure = core._receipts.get(core.last_intent.id,{})
			core.state_changed.disconnect(record_order)
			return result()
		check("delivered preparation released",{},core.provider._entry)
		check("approved north facing",true,shell.placement.snapshot().forward.distance_to(Vector3.FORWARD) < 0.0001)
		check("opening capsule supported locally",true,shell.placement.snapshot().position.distance_to(Vector3(12.75,0.91,-41.8)) < 0.08)
		geometry_checks()
		await boundary_checks()
		await frames(4) # Input/view fence settles after the controlled hold is released.
		await labelled_capture("ph-opening","Opening cave — placement-00001 / record-00216")
		var facing: Vector2 = shell.view.facing
		for i in 4: await host.get_tree().process_frame
		observations.look_before = {"facing":facing,"eligible":shell.view._eligible,"fence":shell.view._fence,"chrome_visible":host.panel.is_visible_in_tree(),"top":shell.windows.top()}
		var look := InputEventMouseMotion.new(); look.relative = Vector2(80,12); look.position = host.get_viewport().get_visible_rect().get_center()
		host.get_viewport().push_input(look)
		for i in 4: await host.get_tree().process_frame
		observations.look_after = {"facing":shell.view.facing,"motion":shell.view._motion,"fence":shell.view._fence,"eligible":shell.view._eligible}
		check("ordinary look changes camera",true,shell.view.facing.distance_to(facing) > 0.1)
		shell.view.place_facing(core.snapshot().session,{"version":1,"yaw":0.0,"pitch":0.0})
		await walk_checks("opening",180)
		shell.pause(); shell.render(); select_control("Settings"); shell.render()
		var held: Vector3 = shell.placement.snapshot().position
		var clock: int = core.calendar.query().timestamp
		await frames(4)
		check("settings freezes pose",held,shell.placement.snapshot().position)
		check("settings freezes TIME",clock,core.calendar.query().timestamp)
		shell.windows.close(shell.windows.top().id); shell.render(); select_control("Resume"); await frames(3)
		await changed_boundary_checks()
		await save_checks()
		await after_save_boundary_checks()
		var previous: String = core.snapshot().session
		await return_title()
		check("title retires geometry",true,shell.dungeon_assembly._committed.is_empty())
		check("title retires motion",null,core.provider.motion)
		check("title retires actor",false,core.actors.projection(previous,"player").ok)
		check("title retires audio",true,shell.local_audio.voices.is_empty())
		check("title releases geometry receipts",true,shell.dungeon_assembly._receipts.is_empty())
		for review: Dictionary in core.provider.scenario().record.value.review_routes:
			start_scenario(review.id); await wait_entry()
			check("checked survey ready "+review.id,true,core.snapshot().ready)
			observations[review.id] = {"state":core.snapshot(),"timings":core.provider.timings.duplicate(true)}
			if core.snapshot().ready:
				await frames(12)
				observations[review.id].pose = shell.placement.snapshot()
				var input: Dictionary = shell.dungeon_assembly.layouts.location_inputs(core.actors.definitions,"packs/ph#privateers-hold")
				var route: Dictionary = input.data.arrivals.routes.filter(func(r: Dictionary): return r.id == review.id)[0]
				var landing: Dictionary = input.data.arrivals.landings.filter(func(l: Dictionary): return l.id == route.default)[0]
				check("survey facing follows published definition "+review.id,true,shell.placement.snapshot().forward.distance_to(Frame.normal(landing.forward)) < 0.0001)
				check("player and 42 PH capsules after reentry "+review.id,43,shell.placement.find_children("*","CharacterBody3D",true,false).size())
				check("player and 42 PH actors after reentry "+review.id,43,core.actors._actors.size())
				await survey_boundary_checks(review)
				await labelled_capture("ph-"+review.id,review.label+" — "+str(shell.placement.snapshot().marker.placement)+" / "+str(shell.placement.snapshot().marker.record))
				await return_title()
			else:
				observations[review.id].failure = core._receipts.get(core.last_intent.id,{})
				core.recover_menu(); shell.render()
		check("initialization stayed covered",true,not _entry_order.is_empty() and _entry_order.all(func(v: bool): return v))
		core.state_changed.disconnect(record_order)
		check("selected publication reused",_published_prepare_serial,host.controller.providers.definitions.timings.prepare_serial)
	shell.request_quit(); shell.render()
	if shell.quit_phase == "confirmation": select_control("Discard and Quit")
	return result()
