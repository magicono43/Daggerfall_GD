extends "res://tests/m2_entry_cases.gd"
## Two fresh processes, ordinary complete startup composition, disposable settings.
## Measures only; no skipped validators or alternate successful entry provider.
func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox
	var c: RefCounted = host.controller
	observations.initial = {"ready_tick_usec":host.startup_ready_tick_usec,"ready_work_usec":host.startup_elapsed_usec,"fixture_tick_usec":Time.get_ticks_usec(),"route":c.route,"classic_preparations":c.providers.classic_preparations}
	if fixture.stage == "fresh":
		# Simulate the player's optional setup preference for this process only.
		# The next process uses persisted defaults and automatic menu entry.
		c.settings.effective["startup/show_setup"] = true
		var started := Time.get_ticks_usec()
		c.select_folder(fixture.classic_source)
		observations.folder_selection_usec = Time.get_ticks_usec()-started
		observations.setup_preparation = c.providers.definitions.timings.duplicate(true)
		observations.setup_preparation_status = c.providers.preparation_timings.duplicate(true)
		check("full catalog prepares",true,c.prepared_content.get("ok",false))
		check("startup setting persists",true,c.settings.apply({"startup/show_setup":false}).ok)
		started = Time.get_ticks_usec()
		c.continue_to_menu("save")
		observations.continue_usec = Time.get_ticks_usec()-started
		observations.continue_preparation_status = c.providers.preparation_timings.duplicate(true)
	else:
		check("saved startup enters menu directly","main_menu",c.route)
	check("ordinary menu publication",true,c.menu_entered)
	observations.menu_preparation = c.providers.definitions.timings.duplicate(true)
	observations.menu_preparation_status = c.providers.preparation_timings.duplicate(true)
	observations.domains = c.providers.definitions._adapters.size()
	observations.resources = c.published.get("resources",{}).size()
	var records := 0
	for resource: Dictionary in c.published.get("resources",{}).values(): records += resource.get("records",{}).size()
	observations.records = records
	host.render(); shell.synchronize_startup()
	await host.get_tree().process_frame
	if DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw
	observations.menu_frame_tick_usec = Time.get_ticks_usec()
	write(sandbox.path_join(fixture.stage+"-menu-marker.json"),JSON.stringify({"engine_tick_usec":Time.get_ticks_usec()}))
	var entry_started := Time.get_ticks_usec()
	select_control("Explore Privateer's Hold")
	await wait_entry()
	check("real PH ready",true,core.snapshot().ready)
	observations.ph_ready_usec = Time.get_ticks_usec()-entry_started
	observations.entry = core.provider.timings.duplicate(true)
	observations.geometry = shell.dungeon_assembly.measurements.duplicate(true)
	await host.get_tree().process_frame
	if DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw
	observations.ph_frame_tick_usec = Time.get_ticks_usec()
	write(sandbox.path_join(fixture.stage+"-ph-marker.json"),JSON.stringify({"engine_tick_usec":Time.get_ticks_usec()}))
	# Teardown is outside all measured milestones. Retire the session normally.
	shell.pause(); shell.render(); select_control("Return to Title")
	await confirm_discard(); await wait_entry(); shell.render()
	check("session retired before exit",false,core.snapshot().ready)
	return {"ok":checks.all(func(c: Dictionary): return c.expected == c.actual),"fixture":"launch-audit-v1","count":checks.size(),"checks":checks,"observations":observations,"engine":Engine.get_version_info(),"display":DisplayServer.get_name()}
