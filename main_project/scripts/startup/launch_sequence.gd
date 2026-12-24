extends RefCounted
## Main-thread startup coordinator. One outstanding request owns the unpublished
## providers exclusively. No SceneTree, input or commit callbacks on the worker.
var host: Control
var controller: RefCounted
var busy := true
var _loading := ""
var _script_worker: Thread
var _session: Script
var _settings_ready := false
var _registered := false
var _picking := false
var _pending := ""
var _folder := ""
var _worker: Thread
var _interrupt: Semaphore
var _work := {}
var _phase := ""
var _content := {}
var _status: Label
var _quitting := false
var _request := {}
var _failed := false
var measurements := {}

func _init(shell: Control) -> void:
	host = shell
	controller = shell.controller

func begin() -> void:
	_settings_ready = controller.start_settings(host.inputs).ok
	host.bind_logger()
	_draw()
	if DisplayServer.get_name() == "headless":
		await host.get_tree().process_frame
	else:
		await RenderingServer.frame_post_draw
	if _quitting: return
	measurements.first_draw_usec = Time.get_ticks_usec()
	# Let the first input dispatch (including immediate quit) run before a script load.
	await host.get_tree().process_frame
	if not _quitting: _load(controller.PROVIDERS)

func _load(path: String) -> void:
	# Godot 4.7.2 leaves zero-reference objects at exit for these two
	# threaded requests. Own and join the loader, including on early quit.
	_script_worker = Thread.new()
	if _script_worker.start(ResourceLoader.load.bind(path,"Script")) != OK:
		_script_worker = null
		_error("Cannot load required component: "+path)
	else:
		_loading = path

func _error(reason: String) -> void:
	_failed = true
	_loading = ""
	host.clear()
	host.label("Startup failed",30)
	host.label(reason)
	host.button("Quit",quit)
	host.panel.get_child(-1).grab_focus()

func _draw() -> void:
	host.clear()
	host.label("Daggerfall GD",30)
	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.text = "Checking game data…" if _registered else "Loading game components…"
	host.panel.add_child(_status)
	if _settings_ready:
		if controller.setup_requested:
			host.label("Setup will open before the main menu.")
			var path: String = controller.settings.effective["startup/classic_path"]
			host.label("Game data: "+(path if not path.is_empty() else "Choose ARENA2 or its parent folder."))
			host.button("Back",_request_setup.bind(false))
		else:
			host.button("Settings / Setup",_request_setup.bind(true))
		host.button("Choose Folder",_pick)
		if _registered: host.button("Cancel Preparation",_supersede.bind("cancel"))
	host.button("Quit",quit)
	for item in host.panel.get_children():
		if item is Button:
			item.grab_focus()
			break

func _request_setup(enabled: bool) -> void:
	controller.setup_requested = enabled
	_draw()

func _pick() -> void:
	if _picking: return
	_picking = true
	host.choose_folder()

func cancel_picker() -> void:
	_picking = false
	_draw()

func select_folder(path: String) -> void:
	_picking = false
	if path.is_empty(): return
	_folder = path
	_supersede("select")

func _supersede(next: String) -> void:
	if _quitting: return
	_pending = next
	if next != "select": _folder = ""
	if _interrupt != null: _interrupt.post()
	_status.text = "Checking selected folder…" if next == "select" else "Canceling…"

func check_classic(path: String, selection: bool) -> Dictionary:
	controller.transition_busy = true
	busy = true
	_settings_ready = true
	_draw()
	_interrupt = Semaphore.new()
	_run("selection" if selection else "classic",controller.providers.check_classic.bind(path))
	return controller.set_route("preparing",{"ok":true,"kind":"pending","ready":false})

func prepare(ticket: int, track: bool, choice: String, automatic: bool) -> Dictionary:
	if controller.transition_busy: return {"ok":false,"kind":"busy"}
	controller.transition_busy = true
	busy = true
	_request = {"choice":choice,"automatic":automatic}
	_draw()
	_work = controller.providers.begin_preparation(controller.mods)
	if not _work.ok:
		_content = _work
		_phase = "complete"
	else:
		_interrupt = Semaphore.new()
		controller.providers.definitions.interrupt = _interrupt
		_run("data",controller.providers.prepare_data.bind(_work,controller.mods,ticket,track,false))
	return controller.set_route("preparing",{"ok":true,"kind":"pending","ready":false})

func _run(phase: String, action: Callable) -> void:
	_phase = phase
	_worker = Thread.new()
	if _worker.start(action) != OK:
		_worker = null
		_content = {"ok":false,"reason":"Cannot start content validation. Retry or quit."}
		_phase = "complete"

func _loaded() -> void:
	var path := _loading
	if _script_worker.is_alive(): return
	var script := _script_worker.wait_to_finish() as Script
	_script_worker = null
	_loading = ""
	if script == null or not script.can_instantiate():
		_error("Cannot initialize required component: "+path)
		return
	if path == controller.PROVIDERS:
		controller.providers = script.new(controller.providers)
		host.clear()
		if not host.register_providers():
			_error(host.panel.get_child(-1).text if host.panel.get_child_count() else "Required provider registration failed.")
			return
		_registered = true
		controller.providers.definitions.launch_cache = host.fixture.get("stage") != "baselines"
		controller.prepare_launch = prepare
		controller.prepare_classic = check_classic
		measurements.providers_usec = Time.get_ticks_usec()
		if host.fixture.has("scripts"):
			measurements.provider_scripts = host.fixture.scripts.filter(ResourceLoader.has_cached).size()
			measurements.lifecycle_loaded = ResourceLoader.has_cached("res://scripts/session/session_lifecycle.gd")
		_draw()
		_load(host.SESSION_SCRIPT)
		if _settings_ready:
			controller.initialize_mods()
			if _pending.is_empty(): _pending = "check"
	else:
		_session = script
		measurements.session_script_usec = Time.get_ticks_usec()

func advance() -> void:
	if _failed or _quitting or not measurements.has("first_draw_usec"): return
	if not _loading.is_empty(): _loaded()
	if _failed or not _registered or _picking: return
	if _worker != null:
		if _worker.is_alive(): return
		var reply: Variant = _worker.wait_to_finish()
		_worker = null
		_content = reply if reply is Dictionary and reply.has("ok") else {"ok":false,"reason":"Content preparation failed."}
		if _phase in ["selection","classic"]:
			var selection := _phase == "selection"
			var checked := _content
			_release()
			if not _pending.is_empty(): controller.providers.discard_classic_candidate()
			elif selection: controller.checked_selection(checked)
			else: controller.checked_source(checked)
			return
		if _pending.is_empty() and _phase == "data" and _content.ok:
			_content = controller.providers.stage_companions(_work,controller.mods,_content,false)
			if _content.ok and _work.inputs.ok and not _work.reuse:
				_run("verify",controller.providers.finish_preparation.bind(_work,controller.mods,_content))
				return
			if _content.ok: _content = controller.providers.finish_preparation(_work,controller.mods,_content)
		_phase = "complete"
	if not _pending.is_empty():
		var next := _pending
		_pending = ""
		if not _phase.is_empty():
			controller.providers.discard_preparation()
			controller.prepared_content = {}
			_release()
		match next:
			"check": controller.check_content()
			"select":
				controller.select_folder(_folder)
				_folder = ""
			"cancel": controller.open_setup()
	if _session == null or _worker != null: return
	if host.session_shell == null:
		var started := Time.get_ticks_usec()
		host.create_session(_session)
		measurements.instantiate_usec = Time.get_ticks_usec()-started
		if host.fixture.has("scripts"):
			measurements.session_scripts = host.fixture.scripts.filter(ResourceLoader.has_cached).size()
	if _phase == "complete":
		controller.prepared_content = _content
		var request := _request
		_release()
		if not controller.prepared_content.ok:
			controller.set_route("package_recovery",controller.prepared_content)
		elif controller.setup_requested or (request.automatic and (controller.settings.effective["startup/show_setup"] or controller.mods.dirty())):
			controller.set_route("optional_setup",controller.prepared_content)
		else:
			controller._commit_prepared_content(request.choice)
	busy = false
	controller.setup_requested = false
	host.show_route()

func _release() -> void:
	controller.providers.definitions.interrupt = null
	controller.transition_busy = false
	_work = {}
	_request = {}
	_content = {}
	_phase = ""
	_interrupt = null

func quit() -> void:
	if _quitting: return
	_quitting = true
	if _interrupt != null: _interrupt.post()
	host.get_tree().quit()

func close() -> void:
	_quitting = true
	if _script_worker != null:
		_script_worker.wait_to_finish()
		_script_worker = null
		_loading = ""
	if _worker != null:
		_interrupt.post()
		_worker.wait_to_finish()
		_worker = null
	if _registered: _release()
	controller.prepare_launch = Callable()
	controller.prepare_classic = Callable()
