extends RefCounted
## Does not preload session-dependent case helpers before measuring entry.
var host: Control
var fixture: Dictionary
var observations := {}
var checks: Array[Dictionary] = []
var previous := 0
var gap := 0
var gap_phase := ""
var phase := ""
var last_input := 0
var max_gap := 0
var responses := 0

func check(scenario: String, expected: Variant, actual: Variant) -> void:
	checks.append({"scenario":scenario,"expected":expected,"actual":actual})

## Bounded comparison after the first PH frame, outside launch timing.
func measure_quest_reads(registry: RefCounted) -> void:
	var quests := preload("res://scripts/quest/definition_catalog.gd")
	var ticket: int = registry.content_ticket()
	var id := "packs/dfu#quest-001"
	var start := Time.get_ticks_usec()
	var first := quests.read(registry,ticket,"definition",id)
	var elapsed := Time.get_ticks_usec()-start
	check("stock quest at PH",true,first.ok and first.value.model.messages.has("1010"))
	if not first.ok: return
	start = Time.get_ticks_usec()
	var last: Dictionary
	for i in 100: last = quests.read(registry,ticket,"definition",id)
	observations.stock_quest_reads = {"first_us":elapsed,"next_100_us":Time.get_ticks_usec()-start}
	check("same definition after repeated reads",true,last == first)

func stock_check(registry: RefCounted, resources: Dictionary) -> bool:
	var stock: Dictionary = load("res://tests/stock_composition.gd").compare(registry,resources)
	observations.stock = stock
	check("stock publication counts",stock.expected,stock.actual)
	check("stock domains and resource sizes",[],stock.changes)
	return stock.expected == stock.actual and stock.changes.is_empty()

func _compatible_entries() -> bool:
	# Load only on request, before preparing the catalog. No live services.
	for id: String in ["casting","health","conditions","defense"]:
		var path := "res://tests/magic_"+id+"_cases.gd"
		var script := load(path) as GDScript
		var valid := script != null and script.can_instantiate()
		check("fixture compiles "+path,true,valid)
		if not valid: return false
	return true

func _controlled_drift(registry: RefCounted, resources: Dictionary) -> void:
	# Exchange one key in a detached map. Never mutate the candidate or EXPECTED.
	var altered := resources.duplicate()
	var key := "av.dungeon-lighting:profiles"
	altered["av.dungeon-lighting:renamed"] = altered[key]
	altered.erase(key)
	var drift: Dictionary = load("res://tests/stock_composition.gd").compare(registry,altered)
	check("unchanged totals still detect resource rename",
		["added av.dungeon-lighting:renamed (+1 records)","removed av.dungeon-lighting:profiles (-1 records)"],drift.changes)
	var stock := load("res://tests/stock_composition.gd")
	var cases: Dictionary = load("res://tests/catalog_projection_faults.gd").cases()
	var cold := {"cache_generator":"current","cache":{"geography.inputs":{"hit":false},"layout.inputs":{"hit":false}}}
	check("cold misses are explicit",[],stock.guards(registry,cases,cold,true,"current").problems)
	check("unqualified launch may lack cache metrics",[],stock.guards(registry,cases,{},false,"current").problems)
	var absent := {"cache_generator":"current","cache":{}}
	check("missing observations name both domains",
		["missing cache observation geography.inputs","missing cache observation layout.inputs"],
		stock.guards(registry,cases,absent,true,"current").problems)
	check("stale pin distinguished from cold misses",["cache generator pin mismatch: expected old, measured current"],
		stock.guards(registry,cases,cold,true,"old").problems)
	var renamed := cases.duplicate()
	renamed["obsolete.domain"] = renamed["av.dungeon-music"]
	renamed.erase("av.dungeon-music")
	check("unchanged case count still detects coverage drift",["stale projection case obsolete.domain","uncovered projection av.dungeon-music"],
		stock.guards(registry,renamed,cold,true,"current").problems)

func _stock_guards(registry: RefCounted) -> bool:
	var cache := load("res://scripts/data/shipped_cache.gd")
	var cases: Dictionary = load("res://tests/catalog_projection_faults.gd").cases()
	# These stages run against the source checkout and disposable storage.
	# The exported runtime has no obligation to ship generator source scripts.
	var qualified: bool = OS.has_feature("editor") and cache.supported_engine()
	var guards: Dictionary = load("res://tests/stock_composition.gd").guards(
		registry,cases,observations.setup_preparation,qualified,cache.GENERATOR_HASH)
	observations.stock.guards = guards
	check("stock cache and reference coverage",[],guards.problems)
	return guards.problems.is_empty()

func result() -> Dictionary:
	observations.launch = host.launch_flow.measurements.duplicate()
	observations.launch.worst_frame_gap_usec = gap
	observations.launch.gap_phase = gap_phase
	var r := {"ok":not checks.is_empty() and checks.all(func(c: Dictionary): return c.expected == c.actual),"fixture":"launch-audit-v1","stage":fixture.stage,"count":checks.size(),"checks":checks,"observations":observations,"engine":Engine.get_version_info(),"display":DisplayServer.get_name()}
	if fixture.has("profile_data") and r.ok and observations.has("menu_frame_tick_usec"):
		r.profile_draft = load("res://tests/performance_profiles.gd").launch(fixture,r)
	return r

func marker(name: String) -> void:
	var path: String = fixture.sandbox.path_join(fixture.stage+"-"+name+"-marker.json")
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify({"engine_tick_usec":Time.get_ticks_usec()}))
	file.close()

func count_scripts() -> int:
	var count := 0
	for path: String in fixture.scripts:
		if ResourceLoader.has_cached(path): count += 1
	return count

func sample() -> void:
	var now := Time.get_ticks_usec()
	if previous > 0 and now-previous > gap:
		gap = now-previous
		gap_phase = phase
	previous = now
	phase = host.launch_flow._phase + host.launch_flow._loading
	if fixture.stage != "controls" or not host.launch_flow.busy or host.launch_flow._phase != "data":
		last_input = 0
		return
	var focused := host.get_viewport().gui_get_focus_owner()
	for pressed in [true,false]:
		var event := InputEventKey.new()
		event.keycode = KEY_TAB
		event.pressed = pressed
		host.get_viewport().push_input(event)
	if focused != host.get_viewport().gui_get_focus_owner():
		responses += 1
		if last_input: max_gap = maxi(max_gap,now-last_input)
		last_input = now

func wait_route() -> void:
	while host.launch_flow.busy and not host.launch_flow._failed:
		await host.get_tree().process_frame
		sample()

func control(text: String) -> Button:
	for child in host.panel.get_children():
		if child is Button and child.text == text: return child
	return null

func profile_key(code: Key) -> void:
	for pressed in [true,false]:
		var key := InputEventKey.new()
		key.physical_keycode = code
		key.keycode = code
		key.pressed = pressed
		host.get_viewport().push_input(key)

func check_play_capture() -> void:
	var folder: String = host.controller.storage.context.logs.path_join("profiles")
	if fixture.stage == "fresh":
		profile_key(KEY_F6)
		profile_key(KEY_F5)
		check("disabled has no subscriber or files",true,host.physics_probe == null and host.play_capture == null and not DirAccess.dir_exists_absolute(folder))
		check("disabled stays lazy",false,ResourceLoader.has_cached("res://scripts/performance/play_capture.gd"))
		return
	check("play observer installed",true,host.play_capture != null)
	if host.play_capture == null: return
	if host.session_shell._focus_hold != 0: host.session_shell.focus_changed(true)
	for i in 6: await RenderingServer.frame_post_draw
	var eligible: bool = host.session_shell.core.gates.gameplay_input() and host.get_viewport().gui_get_focus_owner() == null
	check("ordinary gameplay input eligible",true,eligible)
	if not eligible: return
	profile_key(KEY_F6)
	profile_key(KEY_F6)
	check("both markers handled",2,host.play_capture.window.marker_count)
	host.session_shell.pause()
	host.session_shell.render()
	profile_key(KEY_F6)
	check("pause owns keys",2,host.play_capture.window.marker_count)
	var resume := control("Resume")
	check("pause offers Resume",true,resume != null)
	if not resume: return
	resume.pressed.emit()
	for i in 8: await RenderingServer.frame_post_draw
	profile_key(KEY_F5)
	check("finish detaches observers",true,host.physics_probe == null and host.play_capture == null)
	if not DirAccess.dir_exists_absolute(folder): return
	var files := DirAccess.get_files_at(folder)
	check("one publication",1,files.size())
	if files.size() != 1: return
	var raw := FileAccess.get_file_as_string(folder.path_join(files[0]))
	var report: Dictionary = JSON.parse_string(raw)
	check("sanitized",true,not raw.contains(fixture.sandbox) and not raw.contains(":/") and not raw.contains("keycode") and not raw.contains("session"))
	check("real draws, host ticks and completed marker",true,report.windows.frames > 10 and report.windows.markers.size() == 2 and report.windows.markers[0].complete and report.metrics.has("main/physics/host/update/elapsed") and report.metrics.has("main/draw/frame/interval/elapsed"))

func captured(id: String) -> Dictionary:
	var actor: Dictionary = load("res://tests/actor_state_cases.gd").new().captured(id)
	actor.skills.erase("added-skill")
	return actor

func capture(shell: Control, name: String) -> void:
	await RenderingServer.frame_post_draw
	shell.get_viewport().get_texture().get_image().save_png(fixture.sandbox.path_join(name+".png"))

func run(h: Control, context: Dictionary) -> Dictionary:
	host = h
	fixture = context
	var flow: RefCounted = h.launch_flow
	var c: RefCounted = host.controller
	observations.initial = {"ready_tick_usec":host.startup_ready_tick_usec,"ready_work_usec":host.startup_elapsed_usec,"fixture_tick_usec":Time.get_ticks_usec(),"scripts":count_scripts()}
	while not flow.measurements.has("first_draw_usec"):
		await host.get_tree().process_frame
	sample()
	marker("draw")
	var cache_case: RefCounted
	if fixture.stage.begins_with("cache-"):
		cache_case = load("res://tests/launch_cache_cases.gd").new()
		cache_case.before_discovery(c,fixture.stage)
	var setup := control("Settings / Setup")
	check("early setup has keyboard focus",true,is_instance_valid(setup) and setup.has_focus())
	check("early actions precede publication",false,c.menu_entered)
	if not is_instance_valid(setup): return result()
	if fixture.stage == "quit":
		control("Quit").pressed.emit()
		check("immediate quit accepted",true,flow._quitting)
		return result()
	if fixture.stage == "controls":
		observations.action_tick_usec = Time.get_ticks_usec()
		for pressed in [true,false]:
			var event := InputEventKey.new()
			event.keycode = KEY_ENTER
			event.pressed = pressed
			host.get_viewport().push_input(event)
		await host.get_tree().process_frame
		if DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw
		observations.response_tick_usec = Time.get_ticks_usec()
		marker("response")
		check("keyboard opens setup and focuses Back",true,c.setup_requested and control("Back") != null and control("Back").has_focus())
		if not c.setup_requested: return result()
		if DisplayServer.get_name() != "headless":
			host.get_viewport().get_texture().get_image().save_png(fixture.sandbox.path_join("setup-response.png"))
		setup = control("Back")
		setup.pressed.emit()
		setup.pressed.emit()
		check("obsolete action ignored",false,c.setup_requested)
		control("Choose Folder").pressed.emit()
		host.picker.hide()
		host.picker.canceled.emit()
		check("picker cancellation leaves source unchanged","",c.settings.effective["startup/classic_path"])
		flow.select_folder(fixture.sandbox.path_join("missing"))
	await wait_route()
	check("required providers load",false,flow._failed)
	if flow._failed: return result()
	if fixture.stage=="media-marker":
		var marker_case: RefCounted = load("res://tests/environment_media_cases.gd").new()
		await marker_case.exercise(h,self)
		checks.append_array(marker_case.checks)
		return result()
	if fixture.stage=="death-clip":
		c.select_folder(fixture.classic_source)
		await wait_route()
		check("committed title before death",true,c.route=="main_menu")
		if c.route!="main_menu": return result()
		var course: RefCounted = load("res://tests/lethal_event_cases.gd").new()
		course.suite = self
		course.core = h.session_shell.core
		course.actors = course.core.actors
		course.prevention.randomness = course.core.randomness
		course.prevention.ready = true
		course.prevention.sources = []
		observations.movie = await course.real_movie(h)
		return result()
	if fixture.stage=="startup-missing":
		check("unready setup has not consumed launch",true,not c.startup_resolved and not c.menu_entered)
		c.setup_requested = true
		c.select_folder(fixture.classic_source)
		await wait_route()
		check("prepared route before missing source",true,c.route=="optional_setup" and c.prepared_content.ok)
		if c.route!="optional_setup": return result()
		c._commit_prepared_content("run")
		check("first title still owed","startup_movie",c.route)
		# Redirect only the optional source lookup after successful validation.
		var access: RefCounted = c.providers.classic
		var active: String = access._active_source
		access._active_source = fixture.sandbox
		h.session_shell.synchronize_startup()
		access._active_source = active
		for tick in 60:
			await host.get_tree().process_frame
			if h.session_shell.core.snapshot().application=="menu": break
		check("missing source satisfies first title once",true,c.startup_resolved and c.route=="main_menu" and h.session_shell.core.snapshot().application=="menu" and not c.finish_startup_movie())
		check("missing source opens no window",true,h.session_shell.windows.top().is_empty() and h.session_shell.video_playback.measurements.terminals==0)
		return result()
	if fixture.stage=="startup-disabled":
		check("persisted startup preference",false,c.settings.effective["media/startup_video"])
		check("direct menu without movie",true,c.route=="main_menu" and c.startup_resolved and h.session_shell.video_playback.measurements.terminals==0)
		return result()
	if fixture.stage=="startup-clip":
		var shell: RefCounted = h.session_shell
		var video: Control = shell.video_playback
		check("startup default enabled",true,c.settings.effective["media/startup_video"])
		var held := InputEventKey.new()
		held.keycode = KEY_ENTER
		held.pressed = true
		video._input(held)
		c.select_folder(fixture.classic_source)
		await wait_route()
		check("title waits for original movie",true,c.route=="startup_movie" and video.owns_scope(shell.STARTUP_MOVIE) and shell.core.snapshot().application!="menu")
		if c.route!="startup_movie": return result()
		video._input(held)
		held.pressed = false
		video._input(held)
		check("held Continue did not skip",true,video.owns_scope(shell.STARTUP_MOVIE))
		for frame in 300:
			if video.measurements.frames>1: break
			await host.get_tree().process_frame
		check("classic startup frame presented",true,video.measurements.frames>0)
		if DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			host.get_viewport().get_texture().get_image().save_png(fixture.sandbox.path_join("startup.png"))
		profile_key(KEY_F10)
		for frame in 120:
			await host.get_tree().process_frame
			if shell.core.snapshot().application=="menu": break
		check("single cleaned title handoff",true,c.startup_resolved and c.route=="main_menu" and shell.core.snapshot().application=="menu" and video.measurements.terminals==1 and shell.windows.top().is_empty())
		check("late finish ignored",false,c.finish_startup_movie())
		observations.startup = video.measurements.duplicate(true)
		var title: RefCounted = load("res://tests/title_cases.gd").new()
		title.bind_title(self)
		if not title.select_control("Settings / Setup"): return result()
		await title.settle()
		var toggle: CheckBox = host.panel.get_node_or_null("StartupVideo")
		check("stock startup setting",true,is_instance_valid(toggle) and toggle.button_pressed)
		if not is_instance_valid(toggle): return result()
		var owner: RefCounted = c.providers.media_preferences
		check("invalid preference rejected",false,owner.select_startup_video(1).ok)
		var settings: RefCounted = c.settings
		settings.adapter.faults.settings_stage = true
		toggle.grab_focus()
		toggle.button_pressed = false
		await title.settle()
		check("live change before failed persistence",true,not settings.effective["media/startup_video"] and settings.value(settings.persisted,"media/startup_video"))
		var feedback: Label = host.panel.get_node("StartupVideoStatus")
		check("visible unsaved feedback",true,feedback.is_visible_in_tree() and feedback.text.contains("could not be saved"))
		settings.adapter.faults.erase("settings_stage")
		toggle.button_pressed = true
		toggle.button_pressed = false
		await title.settle()
		check("independent startup choice",true,not settings.value(settings.persisted,"media/startup_video") and settings.effective["media/creation_videos"] and video.measurements.terminals==1)
		if DisplayServer.get_name()!="headless": await title.capture(host,"startup-setting")
		if title.select_control("Continue"):
			await title.settle()
			check("return without replay",true,c.route=="main_menu" and video.measurements.terminals==1)
		return result()
	if fixture.stage.begins_with("quest-"):
		var script := "quest_owner_cases" if fixture.stage == "quest-owner" else "quest_pack_cases"
		if fixture.stage=="quest-messages": script = "locale_font_cases"
		await load("res://tests/"+script+".gd").new().exercise(self)
		check("quest course complete",true,observations.get("quest_complete",false))
		return result()
	if fixture.stage.begins_with("traits-"):
		await load("res://tests/career_trait_cases.gd").new().exercise(self)
		check("career course reached final assertion",true,observations.get("traits_complete",false))
		return result()
	if fixture.stage.begins_with("created-"):
		var course := "res://tests/creation_fit_cases.gd" if fixture.stage.begins_with("created-fit") else "res://tests/created_entry_cases.gd"
		if fixture.stage.begins_with("created-doll"): course = "res://tests/paperdoll_course.gd"
		if fixture.stage in ["created-polish","created-popup"]: course = "res://tests/presentation_polish_cases.gd"
		if fixture.has("save_case"): course = "res://tests/save_cost_cases.gd"
		if fixture.has("enemy_course"): course = "res://tests/ph_created_encounter.gd"
		await load(course).new().exercise(self)
		check("created course reached its final assertion",true,observations.get("created_complete",false))
		return result()
	if fixture.stage.begins_with("title-"):
		var course := "res://tests/title_mod_cases.gd" if fixture.stage == "title-mod" else "res://tests/title_cases.gd"
		if fixture.stage == "created-polish": course = "res://tests/presentation_polish_cases.gd"
		await load(course).new().exercise(self)
		check("title course reached terminal assertion",true,observations.get("title_complete",false))
		return result()
	if cache_case != null:
		if fixture.stage == "cache-seed":
			check("select installed mod",true,c.mods.edit("launch.audit","toggle").ok)
			check("persist enabled choice",true,c.mods.save_profile().ok)
			c.settings.effective["startup/show_setup"] = true
			c.select_folder(fixture.classic_source)
			await wait_route()
			check("seed validates",true,c.prepared_content.get("ok",false))
			if not c.prepared_content.get("ok",false):
				observations.failure = c.result
				return result()
		cache_case.verify(c,fixture.stage,self)
		return result()
	if fixture.stage == "smoke":
		check("fresh installation requires selection","mandatory_setup",c.route)
		check("registration does not load a session",false,flow.measurements.lifecycle_loaded)
		check("wrong invocation type rejects",false,c.providers.formulas._context(RefCounted.new(),self,"bad","",{}))
		load("res://tests/launch_baseline_cases.gd").new().selected_references(c.providers.definitions,self)
		check("invalid view provider is staged",true,c.providers.stage_inventory_view("invalid","1",Callable()).ok)
		check("invalid view provider rejected before DATA",false,c.providers.begin_preparation(c.mods).ok)
		check("preflight failure leaves DATA unpublished",-1,c.providers.definitions.content_ticket())
		return result()
	if fixture.stage in ["fresh","setup-hit","controls","interrupt","baselines","costs","stock","compatibility"]:
		check("missing selection stays mandatory","mandatory_setup",c.route)
		if c.route != "mandatory_setup": return result()
		c.settings.effective["startup/show_setup"] = true
		if fixture.stage == "compatibility" and not _compatible_entries(): return result()
		if fixture.stage == "stock":
			c.providers.definitions.measure_reference_inputs = fixture.get("count_inputs",false)
		var started := Time.get_ticks_usec()
		var dispatched: Semaphore
		if fixture.stage in ["controls","interrupt"] and OS.get_processor_count() >= 4:
			dispatched = Semaphore.new()
			c.providers.definitions.faults.helpers_started = dispatched
		c.select_folder(fixture.classic_source)
		if fixture.stage in ["controls","interrupt"]:
			while flow.busy and flow._phase in ["selection","classic"]:
				await host.get_tree().process_frame
				sample()
			check("selection starts preparation",true,flow.busy)
			check("repeat continue blocked","busy",c.continue_to_menu().get("kind"))
			if not flow.busy: return result()
			if dispatched != null:
				while flow.busy and not dispatched.try_wait():
					await host.get_tree().process_frame
					sample()
				check("request active after helper dispatch",true,flow.busy)
				if not flow.busy: return result()
			if fixture.stage == "interrupt":
				control("Quit").pressed.emit()
				check("quit with work in flight",true,flow._quitting and not c.menu_entered)
				return result()
			flow.select_folder(fixture.sandbox.path_join("invalid"))
			await wait_route()
			c.providers.definitions.faults.erase("helpers_started")
			check("superseded preparation cannot publish",true,c.route == "mandatory_setup" and not c.menu_entered and c.providers.definitions.content_ticket() == -1)
			check("superseded QUEST index released",true,c.providers.definitions._adapters["faction-quest.inputs"].adapter._quests == null)
			c.check_content()
			control("Cancel Preparation").pressed.emit()
			await wait_route()
			check("cancel returns to setup without a live ticket",true,c.route == "mandatory_setup" and not c.transition_busy and c.providers.definitions.content_ticket() == -1)
			check("canceled QUEST index released",true,c.providers.definitions._adapters["faction-quest.inputs"].adapter._quests == null)
			c.check_content()
		await wait_route()
		observations.folder_selection_usec = Time.get_ticks_usec()-started
		observations.setup_preparation = c.providers.definitions.timings.duplicate(true)
		observations.setup_preparation_status = c.providers.preparation_timings.duplicate(true)
		check("full catalog prepares",true,c.prepared_content.get("ok",false))
		if not c.prepared_content.get("ok",false):
			observations.failure = c.result
			return result()
		if fixture.stage in ["stock","compatibility"]:
			var registry: RefCounted = c.providers.definitions
			check("stock candidate still unpublished",-1,registry.content_ticket())
			var matches := stock_check(registry,registry._candidate.resources)
			var covered := _stock_guards(registry)
			if matches and covered and fixture.stage == "compatibility": _controlled_drift(registry,registry._candidate.resources)
			var measured: bool = fixture.get("count_inputs",false)
			var validators: Dictionary = observations.setup_preparation.validators
			check("all validator rows accounted for",registry._adapters.size(),validators.size())
			check("input counting follows opt-in",true,validators.values().all(func(v: Dictionary): return v.has("supplied") == measured and v.has("count_usec") == measured))
			if measured:
				var breath: Dictionary = validators["actor.breath"].get("supplied",{})
				check("breath receives one policy with one record",[1,1,0],[breath.get("resources"),breath.get("records"),breath.get("requested_targets")])
			return result()
		if fixture.stage == "costs":
			load("res://tests/launch_cost_cases.gd").new().measure(c,self)
			return result()
		if fixture.stage == "baselines":
			load("res://tests/launch_baseline_cases.gd").new().compare(c,self)
			return result()
		check("startup setting persists",true,c.settings.apply({"startup/show_setup":false}).ok)
		started = Time.get_ticks_usec()
		c.continue_to_menu("save")
		if fixture.stage == "controls":
			control("Settings / Setup").pressed.emit()
			await wait_route()
			check("requesting setup during Continue postpones commit",true,c.route == "optional_setup" and not c.menu_entered)
			if c.route != "optional_setup": return result()
			c.continue_to_menu("save")
		await wait_route()
		observations.continue_usec = Time.get_ticks_usec()-started
		observations.continue_preparation_status = c.providers.preparation_timings.duplicate(true)
		check("unchanged setup reused",true,c.providers.preparation_timings.reused_data)
	else:
		check("saved startup enters menu directly","main_menu",c.route)
	check("ordinary menu publication",true,c.menu_entered)
	if not c.menu_entered:
		observations.failure = c.result
		return result()
	var shell: RefCounted = host.session_shell
	var core: RefCounted = shell.core
	observations.menu_preparation = c.providers.definitions.timings.duplicate(true)
	observations.menu_preparation_status = c.providers.preparation_timings.duplicate(true)
	observations.domains = c.providers.definitions._adapters.size()
	var counts: Dictionary = c.providers.definitions.catalog_counts()
	observations.resources = counts.resources
	observations.records = counts.records
	if fixture.stage in ["fresh","saved","setup-hit","saved-miss"]:
		var cache: Dictionary = observations.menu_preparation.get("cache",{})
		for domain in ["geography.inputs","layout.inputs"]:
			check(domain+" cache hit",fixture.stage in ["saved","setup-hit"],cache.get(domain,{}).get("hit"))
		if not stock_check(c.providers.definitions,c.providers.definitions._active.resources): return result()
	host.render(); shell.synchronize_startup()
	await host.get_tree().process_frame
	if DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw
	observations.menu_frame_tick_usec = Time.get_ticks_usec()
	sample()
	marker("menu")
	var first := control("New Game")
	check("focused usable title before fixture dispatch",true,first != null and first.is_visible_in_tree() and first.has_focus() and not first.disabled)
	if first == null or not first.has_focus(): return result()
	observations.menu_scripts = count_scripts()
	if fixture.stage == "controls":
		observations.launch_input = {"responses":responses,"worst_gap_usec":max_gap}
		check("Tab advances focus while DATA is busy",true,responses > 1)
		return result()
	var play: RefCounted = load("res://tests/m2_entry_cases.gd").new()
	play.host = host
	play.shell = shell
	play.core = core
	play.checks = checks
	var entry_started := Time.get_ticks_usec()
	observations.scenario_request_tick_usec = entry_started
	if not play.start_scenario(): return result()
	observations.scenario_dispatch_usec = Time.get_ticks_usec()-entry_started
	await play.wait_entry()
	check("real PH ready",true,core.snapshot().ready)
	if not core.snapshot().ready: return result()
	observations.ph_ready_usec = Time.get_ticks_usec()-entry_started
	observations.entry = core.provider.timings.duplicate(true)
	observations.geometry = shell.dungeon_assembly.measurements.duplicate(true)
	await host.get_tree().process_frame
	if DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw
	observations.ph_frame_tick_usec = Time.get_ticks_usec()
	observations.scenario_to_draw_usec = observations.ph_frame_tick_usec-entry_started
	marker("ph")
	observations.automap = core.automap.measurements.duplicate(true)
	var art: RefCounted = shell.enemy_visuals.resources
	observations.enemy_images = {"reused":art.reused,"decoded_at_binding":art.decodes,"active":art._images.size()}
	check("PH reuses preflight sprites for the active roster",true,art.reused > 0 and art.reused <= observations.entry.preflight_images and art.decodes == 0)
	check("PH index prepared by first gameplay frame",true,observations.automap.get("ok",false) and observations.automap.get("segments",0) > 0)
	if OS.get_processor_count() >= 4:
		check("stock PH consumes the joined map index",true,observations.automap.has("join_usec") and core.automap._fresh.is_empty())
	observations.ph_scripts = count_scripts()
	if fixture.get("quest_reads",false): measure_quest_reads(core.actors.definitions)
	if fixture.get("play_control",false):
		await check_play_capture()
		if not checks.all(func(row): return row.expected == row.actual): return result()
	shell.pause(); shell.render(); play.select_control("Return to Title")
	await play.confirm_discard(); await play.wait_entry(); shell.render()
	check("session retired before exit",false,core.snapshot().ready)
	check("retirement releases PH visuals and index",true,art._textures.is_empty() and art._profiles.is_empty() and core.automap._index == null and core.automap._fresh.is_empty())
	return result()
