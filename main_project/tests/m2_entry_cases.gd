extends "res://tests/text_cases.gd"
## Select the checked scenario only from tests, after ordinary menu publication.
## Native loads and player New Game never use this setup path.
var host: Control
var shell: RefCounted
var core: RefCounted
var observations := {}
var ordering := []
func result() -> Dictionary:
	return {"ok":not checks.is_empty() and checks.all(func(c: Dictionary): return c.expected == c.actual),"count":checks.size(),"checks":checks,"observations":observations,"fixture":"m2-entry-v1","engine":Engine.get_version_info(),"display":DisplayServer.get_name()}
func button(text: String) -> Button:
	for child in host.panel.find_children("*","Button",true,false):
		if child.text == text: return child
	return null
func select_control(text: String) -> bool:
	var control := button(text)
	check("stock control available: "+text,true,is_instance_valid(control))
	if not is_instance_valid(control): return false
	control.pressed.emit()
	return true

func request_scenario(route := "", outfit := "", advancement := "") -> Dictionary:
	if not host.controller.menu_entered or host.controller.route != "main_menu" or not core.provider.has_method("selection"):
		return {"kind":"unavailable"}
	var selected: Dictionary = core.provider.selection(route,outfit,advancement)
	if selected.is_empty(): return {"kind":"invalid_selection"}
	return shell.request("new",selected)

func start_scenario(route := "", outfit := "", advancement := "") -> bool:
	var response := request_scenario(route,outfit,advancement)
	var admitted: bool = response.get("kind") in ["pending","Succeeded"]
	check("fixture scenario admitted [%s / %s / %s]" % [route,outfit,advancement],true,admitted)
	return admitted

func wait_entry() -> void:
	for frame in 18000:
		await host.get_tree().process_frame
		if core.snapshot().phase == "confirmation": return
		if not core.busy(): return
func confirm_discard() -> void:
	if core.snapshot().phase == "confirmation":
		shell.render()
		select_control("Discard and Continue")
func key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new(); event.physical_keycode = code; event.keycode = code; event.pressed = pressed
	host.get_viewport().push_input(event)
func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox
	var controller: RefCounted = host.controller
	var override_path: String = controller.mods.root.path_join("Overrides/m2-scenario.json")
	var patch := {"domain":"session.scenarios","path":"catalog","operation":"patch","entries":[{"id":"m2-walking-room","value":{"layout":"packs/m2#absent"}}]}
	if fixture.get("invalid_reference",false):
		write(override_path,JSON.stringify(patch))
		controller.select_folder(fixture.classic_source)
		check("invalid required scenario reference rejects publication",false,controller.prepared_content.ok)
		check("invalid candidate cannot publish",-1,controller.providers.definitions.content_ticket())
		observations.rejection = {"ok":controller.prepared_content.ok,"reason":controller.prepared_content.get("reason",""),"issues":controller.prepared_content.get("issues",[])}
		return result()
	patch.entries[0].value = {"lighting":{"ambient":0.6,"energy":0.9,"range":14},"description":"M2 Explorer: authored walking area with save/load. Combat, opponents and loot pending. Lighting overridden through DATA."}
	write(override_path,JSON.stringify(patch))
	var started := Time.get_ticks_usec()
	controller.select_folder(fixture.classic_source)
	observations.prepare_usec = Time.get_ticks_usec()-started
	observations.publication = controller.providers.definitions.timings.duplicate(true)
	check("complete composition publishes scenario",true,controller.prepared_content.ok)
	if not controller.prepared_content.ok:
		observations.publication_failure = {"reason":controller.prepared_content.get("reason",""),"issues":controller.prepared_content.get("issues",[])}; return result()
	controller.continue_to_menu("run"); host.render(); shell.synchronize_startup()
	check("normal title reached","main_menu",controller.route)
	check("production provider selected",true,core.provider.get_script() == preload("res://scripts/session/m2_entry_provider.gd"))
	var definition: Dictionary = core.provider.scenario()
	observations.scenario = definition
	check("authored scenario has attribution",true,definition.ok and not definition.record.winner.is_empty())
	check("loose override changes production description",true,definition.record.value.description.ends_with("Lighting overridden through DATA."))
	check("loose override retains field attribution",true,definition.record.fields.lighting.provider == "@loose")
	check("ordinary native provider remains available",true,core.provider.has_method("save_complete"))
	core.state_changed.connect(func(_old: Dictionary, state: Dictionary, reason: String):
		ordering.append({"phase":state.phase,"ready":state.ready,"simulation":core.gates.simulation(),"placed":shell.placement.snapshot().get("placement_committed",false),"reason":reason}))
	if DisplayServer.get_name() != "headless": await capture(host,"m2-title")
	start_scenario()
	check("selection covered before work",true,core.busy() and not core.snapshot().ready and not core.gates.simulation())
	host.render()
	check("loading shows cancellation",true,is_instance_valid(button("Cancel")))
	await wait_entry()
	observations.entry = core.snapshot(); observations.entry_timings = core.provider.timings.duplicate(true)
	check("production entry ready",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.ordering = ordering; return result()
	var scope: String = core.snapshot().session
	var pose: Dictionary = shell.placement.snapshot()
	check("actual capsule committed",true,pose.get("placement_committed",false))
	check("source opening capsule position",true,pose.position.distance_to(Vector3(12.75,0.91,-41.8)) < 0.08)
	check("DFU authored north facing",true,pose.forward.distance_to(Vector3.FORWARD) < 0.00001)
	check("fresh WORLD context explicit",true,core.world.projection(scope).get("state",{}).get("area") == {"kind":"dungeon"})
	check("fresh dungeon not native loadable",false,core.world.save_validate(core.world.projection(scope).state).ok)
	check("HUD binds actual actor","player",shell.vitals_view.actor)
	check("CHAR baseline uses TIME elapsed domain","time-session-elapsed-v1",core.actors.projection(scope,"player").record.progression.activity_baseline.provider)
	check("world calendar keeps real opening year",405,core.calendar.query().calendar.year)
	check("stale TIME baseline clock rejects",false,core.calendar.fresh_actor_clock({}).ok)
	check("published lighting applied independently",true,absf(core.provider._light.light_energy-0.9) < 0.00001)
	check("no simulation during initialization",true,ordering.filter(func(row: Dictionary): return row.phase in ["preflight","baseline","initializing"]).all(func(row: Dictionary): return not row.simulation and not row.ready))
	for i in 4: await host.get_tree().physics_frame
	shell.render()
	check("live shell chrome hidden",true,shell.native_gameplay_view() and not host.panel.is_visible_in_tree())
	if DisplayServer.get_name() != "headless": await capture(host,"m2-opening")
	var facing: Vector2 = shell.view.facing
	var look := InputEventMouseMotion.new(); look.relative = Vector2(80,12)
	host.get_viewport().push_input(look)
	for i in 4: await host.get_tree().process_frame
	check("stock mouse look changes actual facing",true,shell.view.facing.distance_to(facing) > 0.1)
	check("resolved view camera follows look",true,shell.view.camera.global_basis != Basis.IDENTITY)
	shell.view.place_facing(scope,{"version":1,"yaw":0.0,"pitch":0.0})
	var before: Vector3 = shell.placement.snapshot().position
	var clock: int = core.calendar.query().timestamp
	key(KEY_W,true)
	var collided := false
	for i in 180:
		await host.get_tree().physics_frame
		collided = collided or shell.ground.last.get("collisions",0) > 0
	key(KEY_W,false)
	for i in 4: await host.get_tree().physics_frame
	var after: Vector3 = shell.placement.snapshot().position
	observations.walk = {"before":str(before),"after":str(after),"ground":shell.ground.reason,"clock_before":clock,"clock_after":core.calendar.query().timestamp}
	check("stock WASD moves actual capsule",true,after.distance_to(before) > 0.5)
	check("walking collides with actual source geometry",true,collided)
	check("ordinary TIME advances",true,core.calendar.query().timestamp > clock)
	check("real CHAR performed activity",true,core.actors.ground_capabilities(scope,"player").activity_sim > 0)
	key(KEY_ESCAPE,true); key(KEY_ESCAPE,false)
	for i in 3: await host.get_tree().physics_frame
	shell.render()
	check("stock Escape pauses","pause",shell.windows.top().get("window"))
	check("pause hides HUD",false,core.gates.hud_visible())
	var held: Vector3 = shell.placement.snapshot().position
	clock = core.calendar.query().timestamp
	select_control("Settings"); shell.render()
	check("settings opened","settings",shell.windows.top().get("window"))
	if shell.windows.top().get("window") != "settings": return result()
	var sampled := host.panel.find_child("ViewHudPixelated",true,false) as CheckButton
	check("stock HUD sampling control available",true,is_instance_valid(sampled))
	if is_instance_valid(sampled): sampled.button_pressed = true
	for i in 8: await host.get_tree().physics_frame
	check("settings holds actual pose",held,shell.placement.snapshot().position)
	check("settings holds TIME",clock,core.calendar.query().timestamp)
	check("stock setting applies to real HUD",true,controller.providers.view_composition.configuration.hud_pixelated and shell.vitals_view._hud_viewport != null)
	shell.windows.close(shell.windows.top().id); shell.render()
	select_control("Resume")
	for i in 4: await host.get_tree().physics_frame
	shell.render()
	check("resume returns fresh gameplay",true,core.gates.gameplay_input() and shell.native_gameplay_view())
	check("sampled HUD redraw hides shell chrome",false,host.panel.is_visible_in_tree())
	key(KEY_S,true)
	for i in 20: await host.get_tree().physics_frame
	key(KEY_S,false)
	check("resume accepts fresh walking input",true,shell.placement.snapshot().position.distance_to(held) > 0.1)
	var hold: int = core.gates.acquire("m2-test-recovery",scope,["simulation","input"])
	shell.ground.reason = "Controlled missing ground owner"; shell.render()
	check("independent recovery controls visible",true,host.panel.is_visible_in_tree())
	shell.ground.reason = ""; core.gates.release(hold,"m2-test-recovery"); shell.render()
	check("redraw retains live chrome policy",false,host.panel.is_visible_in_tree())
	check("P2 stock save picker available",true,shell.open_save_picker("save").ok)
	shell.save_picker.back()
	# Changed selection fails before replacing the current live session.
	var invalid: Dictionary = core.provider.selection(); invalid.key = "absent"
	shell.request("new",invalid)
	check("missing scenario preserves live session",true,core.snapshot().session == scope and core.snapshot().ready)
	var classic: RefCounted = controller.providers.classic
	var source: RefCounted = classic._active["ARCH3D.BSA"]
	classic._active.erase("ARCH3D.BSA") # Controlled loss at the real reader boundary; bytes remain read-only.
	request_scenario(); await wait_entry()
	classic._active["ARCH3D.BSA"] = source
	if core.snapshot().phase == "confirmation": core.confirm(core.ticket(),false)
	check("missing geometry resource preserves live session",true,core.snapshot().session == scope and core.snapshot().ready and core._receipts[core.last_intent.id].result.kind == "Failed")
	shell.pause(); shell.render(); select_control("Return to Title"); confirm_discard(); await wait_entry(); shell.render()
	check("return retires actor",false,core.actors.projection(scope,"player").ok)
	check("return retires geometry",true,shell.dungeon_assembly._committed.is_empty())
	check("return retires motion",true,core.provider.motion == null)
	start_scenario()
	var cancelled: Dictionary = core.ticket()
	core.cancel(cancelled)
	await host.get_tree().process_frame
	check("cancelled entry stays at title",true,not core.busy() and core.snapshot().session.is_empty())
	check("obsolete readiness rejects",false,core.complete_readiness(cancelled,{"ok":true,"services":[]}))
	shell.render(); start_scenario(); await wait_entry()
	check("fresh re-entry ready",true,core.snapshot().ready and core.snapshot().session != scope)
	check("fresh re-entry has one actor",1,core.actors._actors.size())
	check("fresh re-entry has one capsule",1,shell.placement.find_children("*","CharacterBody3D",true,false).size())
	check("queries reuse publication",1,controller.providers.definitions.timings.prepare_serial)
	var serial: int = shell.dungeon_assembly._serial
	for i in 5: core.provider.selection(); core.world.projection(core.snapshot().session)
	check("point queries never reconstruct geometry",serial,shell.dungeon_assembly._serial)
	check("point queries never reprepare classic",2,controller.providers.classic_preparations)
	shell.request("return"); confirm_discard(); await wait_entry(); shell.render()
	var blocker := StaticBody3D.new(); var shape := CollisionShape3D.new(); var box := BoxShape3D.new()
	box.size = Vector3(6,6,6); shape.shape = box; blocker.add_child(shape)
	var inject := func(_ticket: Dictionary):
		if blocker.get_parent() == null:
			host.add_child(blocker); blocker.position = Vector3(12.75,1.5,-41.8)
	shell.dungeon_assembly.geometry_committed.connect(inject)
	start_scenario(); await wait_entry()
	shell.dungeon_assembly.geometry_committed.disconnect(inject); blocker.free(); shell.render()
	check("real blocked placement enters safe recovery","recovery",core.snapshot().application)
	check("failed placement cannot reveal gameplay",false,core.snapshot().ready)
	check("failed placement retires incomplete actor",0,core.actors._actors.size())
	check("recovery controls remain visible",true,host.panel.is_visible_in_tree() and is_instance_valid(button("Return to Main Menu")))
	observations.ordering = ordering
	return result()
