extends Control
## Asset-independent normal startup entry. Fixture contexts are explicitly isolated.
const Controller = preload("res://scripts/startup/startup_controller.gd")
const SESSION_SCRIPT := "res://scripts/session/session_shell.gd"
const MENU_TEXT := {
	"heading":"Daggerfall GD", "new_game":"New Game", "load_game":"Load Game",
	"settings":"Settings / Setup", "controls":"Controls", "controller":"Select Controller",
	"preferences":"Mod Preferences", "translations":"Translation Import / Export"
}
const POPULATION_TEXT := {
	"label":"Alternate Random Enemy Selection",
	"tooltip":"Create random enemies in dungeons with more variability.",
	"saved":"Preference saved for new games.",
	"unsaved":"Preference applied for new games. Saving failed. Use Retry Save."
}
var controller := Controller.new(true)
var launch_flow: RefCounted
var _launch_unfocused := false
var inputs: Dictionary
var panel: VBoxContainer
var picker: FileDialog
var fixture: Dictionary = {}
var _progression_fixture: RefCounted
var _magic_fixture: RefCounted # Explicit isolated fixture only; stages before DATA.
var registered_logger: StartupLaunchLogger
var logging_status: Label
var session_shell: RefCounted
var startup_elapsed_usec := 0 # Diagnostic duration through initial route/render.
var startup_ready_tick_usec := 0 # Engine monotonic offset; excludes process spawn overhead.
var render_generation := 0
var locale_editor: OptionButton
var locale_status: Label
var locale_notice: Label
var _setup_draft := {} # Staged widgets survive Controls and redraws until leaving setup.
var preference_view: Control
var authoring_view: Control
var npc_status: Label
var _population_notice := ""
var npc_setting_message := "":
	set(value):
		npc_setting_message = value
		if value.is_empty(): _population_notice = ""
var fps_counter: Label
var fps_setting_message := ""
var physics_probe: RefCounted # Opt-in observer. No profiler preload on ordinary launch.
var coverage_probe_usec := -1 # Timed only by the exterior course.
var play_capture: RefCounted

func _ready() -> void:
	var startup_started := Time.get_ticks_usec()
	startup_ready_tick_usec = startup_started
	# Leave empty world space out of GUI mouse capture. With PASS the
	# shell could grab a held Attack and steal clicks from a newly opened
	# spellbook. Child controls still get first refusal before gameplay.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_tree().auto_accept_quit = false
	get_window().min_size = Vector2i(640,480)
	var background := ColorRect.new()
	background.name = "StartupBackdrop"
	background.z_index = -5 # Covered world, below HUD and display-resolution menus.
	background.color = Color("17212a")
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var margin := MarginContainer.new()
	margin.z_index = 30 # Display-resolution active menus compose above gameplay HUD.
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 36)
	add_child(margin)
	# This resource is independent of startup, classic data and DATA publication.
	var recovery := preload("res://scripts/data/locale_fonts.gd").load_font({"bundled":"recovery-sans","sha256":preload("res://scripts/data/locale_fonts.gd").HASHES["recovery-sans"]})
	var recovery_theme := Theme.new()
	recovery_theme.default_font = recovery
	recovery_theme.default_font_size = 18
	theme = recovery_theme
	panel = VBoxContainer.new()
	panel.add_theme_constant_override("separation", 14)
	var scroll := ScrollContainer.new()
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margin.add_child(scroll)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(panel)
	inputs = launch_inputs()
	if inputs.is_empty():
		return
	if fixture.is_empty() or fixture.get("fixture") == "launch-audit-v1":
		launch_flow = preload("res://scripts/startup/launch_sequence.gd").new(self)
		launch_flow.begin()
		if not fixture.is_empty(): load("res://tests/startup_media_fixture.gd").configure(controller,fixture)
		startup_elapsed_usec = Time.get_ticks_usec()-startup_started
		if not fixture.is_empty(): call_deferred("run_fixture")
		return
	# Controlled compositions install their providers before declaring settings.
	controller.providers.dispose()
	controller.providers = load(Controller.PROVIDERS).new()
	create_session(load(SESSION_SCRIPT))
	if not register_providers(): return
	if controller.start_settings(inputs).ok:
		load("res://tests/startup_media_fixture.gd").configure(controller,fixture)
		controller.start_content()
	bind_logger()
	show_route()
	startup_elapsed_usec = Time.get_ticks_usec()-startup_started
	call_deferred("run_fixture")

func create_session(script: Script) -> void:
	session_shell = script.new(self,Callable(self,"fixture_actor_material") if not fixture.is_empty() else Callable())
	if _launch_unfocused: session_shell.focus_changed(false)
	if OS.has_feature("editor") and OS.get_cmdline_user_args().has("--profile-play") and (fixture.is_empty() or fixture.get("fixture") == "launch-audit-v1"):
		play_capture = load("res://scripts/performance/play_capture.gd").new()
		physics_probe = play_capture
		play_capture.attach(self)

func finish_play_capture(reason: String) -> void:
	if play_capture == null: return
	physics_probe = null
	play_capture.finish(controller,reason)
	play_capture = null

func register_providers() -> bool:
	# Combined verification retains every ordinary registration; only roots differ.
	var ordinary_composition: bool = fixture.is_empty() or fixture.get("mode") in ["world-retrieval","corpse-preparation","loot-assignment","enemy-catalog","combat-feedback","physical-settlement","player-attacks","player-attacks_reload","enemy-visuals","enemy-attacks","npc-movement","npc-sensing","enemy-construction","dungeon-assembly","dungeon-assembly_reload","m1-composition","m1-composition_reload","creation-draft","creation-draft_reload","creation-review","calendar-clock","calendar-review","calendar-scheduler-review","calendar-activity-review","ground-review","ground-movement","ground-movement_reload","actor-state","actor-state_reload","item-equipment","save-generation","save-publication","item-construction","item-collections","item-persistence","item-persistence_reload","item-capacity-tender"]
	if fixture.get("mode") in ["world-presentation","view-composition","m2-entry","m2-persistence","native-library"]: ordinary_composition = true
	controller.providers.production_m2 = ordinary_composition
	var scenario_data: RefCounted
	if ordinary_composition:
		scenario_data = preload("res://scripts/data/m2_scenarios.gd").new()
		var registered: Dictionary = controller.providers.register_content_adapter(scenario_data,"",[])
		if not registered.ok:
			label("M2 scenario registration failed: "+registered.reason)
			return false
	if ordinary_composition:
		var scenery_sources := preload("res://scripts/data/world_presentation.gd").sources()
		if not controller.providers.classic.register_adapter("world-scenery-v1",scenery_sources) or not controller.providers.classic.enable_capability("world-scenery-v1"):
			label("Required world scenery sources could not register.")
			return false
	if ordinary_composition or fixture.get("mode") in ["variant-inputs","variant-inputs_reload","layout-inputs","layout-inputs_reload"]:
		var resource_sources: Array = []
		if fixture.get("mode") in ["dungeon-assembly","dungeon-assembly_reload"]:
			var source: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/dungeon_source_observation.json"))
			resource_sources = source.resource_sources
			if fixture.get("fixture") == "location-assembly-v1":
				var location_source: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/location_source_observation.json"))
				resource_sources += location_source.resource_sources
		if fixture.get("mode") in ["variant-inputs","variant-inputs_reload","layout-inputs","layout-inputs_reload"]:
			var observation: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/layout_source_observation.json"))
			resource_sources = observation.resource_sources
		if ordinary_composition:
			var m2_sources: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/m2_resources.json"))
			resource_sources += m2_sources.resource_sources
			var geometry_sources: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry_resources.json"))
			resource_sources += geometry_sources.resource_sources
			var contexts: Dictionary = preload("res://scripts/data/layout_inputs.gd").context_annotations()
			if not contexts.ok:
				label("Dungeon context registration failed: "+contexts.reason)
				return false
			resource_sources += contexts.data.resource_sources
			var location_input: Dictionary = preload("res://scripts/data/layout_inputs.gd").location_annotations()
			if not location_input.ok:
				label("Location registration failed: "+location_input.reason)
				return false
			resource_sources += location_input.data.resource_sources
			# Explicit texture readers for the supported temperate RMB palette.
			for archive: int in [0,9,29,33,41,63,67,69,71,72,73,74,85,87,88,90,92,97,112,114,116,126,135,138,141,142,158,161,164,166,169,171,184,201,205,210,211,212,213,302,309,312,314,316,326,329,333,335,338,341,342,358,361,364,369,374,504]:
				resource_sources.append({"file":"TEXTURE.%03d" % archive,"format":"classic-texture-v1"})
			if fixture.get("fixture") in ["dungeon-context-v1","dungeon-markers-v1"]:
				var source_contexts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/dungeon_context_observation.json"))
				for source_block: Dictionary in source_contexts.fixture_blocks.values():
					for archive: int in source_block.texture_archives: resource_sources.append({"file":"TEXTURE.%03d" % archive,"format":"classic-texture-v1"})
		var registered: Dictionary = controller.providers.enable_layout_inputs(resource_sources)
		if fixture.get("fixture") == "room-review-v1":
			# Explicit bounded review inventory; never enable arbitrary classic readers.
			var room_sources: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/room_review_resources.json"))
			if not controller.providers.classic.register_adapter("room-review-resources-v1",room_sources.resource_sources) or not controller.providers.classic.enable_capability("room-review-resources-v1"):
				label("Required room review sources could not register.")
				return false
		if not registered.ok:
			label("Layout registration failed: " + registered.reason)
			return false
	if ordinary_composition or fixture.get("mode") in ["variant-inputs","variant-inputs_reload"]:
		var registered: Dictionary = controller.providers.enable_variant_inputs()
		if not registered.ok:
			label("Variant registration failed: " + registered.reason)
			return false
	if ordinary_composition or fixture.get("mode") in ["variant-inputs","variant-inputs_reload","geography-inputs","layout-inputs","layout-inputs_reload"]:
		var registered: Dictionary = controller.providers.enable_geography_inputs()
		if not registered.ok:
			label("Geographic registration failed: " + registered.reason)
			return false
	if ordinary_composition or fixture.get("mode") in ["faction-quest-inputs","geography-inputs"]:
		var registered: Dictionary = controller.providers.enable_faction_quest_inputs()
		if not registered.ok:
			label("Faction/quest input registration failed: " + registered.reason)
			return false
	if ordinary_composition or fixture.get("mode") in ["item-spell-inputs","faction-quest-inputs","geography-inputs"]:
		var registered: Dictionary = controller.providers.enable_item_spell_inputs()
		if not registered.ok:
			label("Item/spell input registration failed: " + registered.reason)
			return false
	if ordinary_composition or fixture.get("mode") == "item-construction":
		var registered: Dictionary = controller.providers.enable_item_construction()
		if not registered.ok:
			label("Item construction registration failed: "+registered.reason)
			return false
	elif fixture.get("mode") == "faction-quest-inputs":
		# The narrow reader needs ITEM categories, weapon and bow bindings,
		# and the career restrictions and material labels used by equipment.
		var registered: Dictionary = controller.providers.enable_item_templates()
		if registered.ok: registered = controller.providers.enable_equipment_inputs()
		if registered.ok: registered = controller.providers.enable_career_inputs()
		if registered.ok: registered = controller.providers.register_bundled_text()
		if not registered.ok:
			label("Item registration failed: "+registered.reason)
			return false
	if ordinary_composition:
		var registered: Dictionary = controller.providers.enable_magic_selection()
		if not registered.ok:
			label("Magic selection registration failed: "+registered.get("reason",registered.get("kind","unknown")))
			return false
		scenario_data.magic_definitions = controller.providers.magic_data
	if ordinary_composition or fixture.get("mode") in ["actor-inputs","item-spell-inputs","faction-quest-inputs","geography-inputs"]:
		var registered: Dictionary = controller.providers.enable_actor_inputs()
		if not registered.ok:
			label("Actor input registration failed: " + registered.reason)
			return false
	if ordinary_composition or fixture.get("mode") in ["variant-inputs","variant-inputs_reload","layout-inputs","layout-inputs_reload","replacements","replacements_reload","native","native_reload","native-library"]:
		var registered: Dictionary = controller.providers.enable_media_replacements()
		if not registered.ok:
			label("Media adapter registration failed: " + registered.reason)
			return false
	if ordinary_composition:
		var registered: Dictionary = controller.providers.enable_dungeon_music()
		if not registered.ok:
			label("Dungeon music registration failed: "+registered.reason)
			return false
	if ordinary_composition or fixture.get("mode") in ["translation-preferences", "translation-preferences_reload"]:
		if ordinary_composition:
			var creation_registered: Dictionary = controller.providers.enable_creation()
			if not creation_registered.ok:
				label("Creation registration failed: "+creation_registered.reason)
				return false
		var registered: Dictionary = controller.providers.enable_mod_preferences()
		if not registered.ok:
			label(registered.reason)
			return false
	if ordinary_composition or fixture.get("mode") in ["text", "structured-text", "locale-fonts", "locale-fonts_reload", "translation-preferences", "translation-preferences_reload"]:
		controller.providers.save_publication_text = ordinary_composition
		var registered: Dictionary = controller.providers.register_bundled_text()
		if not registered.ok:
			label("Bundled text registration failed: " + registered.reason)
			return false
	if ordinary_composition or fixture.get("mode") in ["binding-config", "binding-config_reload", "locale-fonts", "locale-fonts_reload", "translation-preferences", "translation-preferences_reload"]:
		var registered: Dictionary = controller.providers.enable_locale_fonts()
		if not registered.ok:
			label("Bundled font registration failed: " + registered.reason)
			return false
		controller.providers.presentation.changed.connect(refresh_language_controls)
	if ordinary_composition or fixture.get("mode") in ["structured-text", "locale-fonts", "locale-fonts_reload", "translation-preferences", "translation-preferences_reload"]:
		if not controller.providers.enable_structured_text():
			label("Required structured text reader registration failed.")
			return false
	# An isolated cold reader can discover an installed package on startup.
	# Its trusted factories must be staged before that first preparation.
	if fixture.get("fixture") == "ph-crossing-v1" and fixture.get("portable_views",false):
		if not load("res://tests/portable_light_mods.gd").new().stage(controller.providers): return false
	if fixture.get("mode") in ["publication", "publication_reload"]:
		load("res://tests/publication_fixture.gd").configure(self, fixture)
	if fixture.get("mode") in ["replacements","replacements_reload"]:
		load("res://tests/replacement_fixture.gd").configure(self)
	if fixture.get("mode") in ["native","native_reload"]:
		load("res://tests/native_fixture.gd").configure(self)
	if fixture.get("mode") == "native-library":
		load("res://tests/native_library_fixture.gd").configure(self)
	if fixture.get("mode") in ["formula","formula-fault"]:
		load("res://tests/formula_fixture.gd").configure(self,fixture)
	if fixture.get("mode") in ["creation-draft","creation-draft_reload","creation-review"]: load("res://tests/creation_setup.gd").configure(fixture)
	if fixture.get("fixture") == "ph-rest-v1" and fixture.get("stage") in ["progress-mod","progress-hook","progress-deferred","progress-invalid"]:
		_progression_fixture = load("res://tests/ph_progression_cases.gd").new()
		_progression_fixture.configure(self)
	if fixture.get("fixture") == "physical-spellbook-v1":
		_magic_fixture = load("res://tests/physical_spellbook_cases.gd").new()
		_magic_fixture.configure(self)
	if fixture.get("fixture") in ["magic-selection-v1","magic-casting-v1","magic-health-v1","magic-mod-support-v1","spell-presentation-v1","enemy-spellcasting-v1","magic-timed-v1"]:
		var magic_script: String = {"magic-timed-v1":"magic_timed","magic-selection-v1":"spell_icon_pack" if str(fixture.get("stage","")).begins_with("packs") else "spellbook_appearance" if str(fixture.get("stage","")).begins_with("appearance") else "spellbook_polish" if fixture.get("stage") in ["polish","polish-mod","polish-small"] else "magic_selection","magic-casting-v1":"magic_casting","magic-health-v1":"magic_health","magic-mod-support-v1":"magic_mod_support","enemy-spellcasting-v1":"enemy_spellcasting_mod" if fixture.get("stage") in ["mod-review","mod-invalid"] else "enemy_spellcasting"}.get(fixture.fixture,"spell_presentation_mod" if str(fixture.get("stage","" )).begins_with("mod-") else "spell_presentation")
		_magic_fixture = load("res://tests/"+magic_script+"_cases.gd").new()
		_magic_fixture.configure(self)
	return true

func bind_logger() -> void:
	registered_logger = controller.logger
	OS.add_logger(registered_logger)

func show_route() -> void:
	if fps_counter == null:
		fps_counter = preload("res://scripts/ui/framerate_counter.gd").new()
		add_child(fps_counter)
	fps_counter.load_effective(controller.settings)
	render()

func launch_inputs() -> Dictionary:
	var development := OS.has_feature("editor")
	var normal := OS.get_cmdline_user_args().has("--use-player-storage")
	var standard := controller.storage.adapter.per_user_root(development and not normal)
	if not standard.ok:
		label("Storage adapter unavailable", 30)
		label(standard.detail)
		button("Quit", get_tree().quit)
		return {}
	var executable := OS.get_executable_path().get_base_dir()
	# Editor executable directories are shared engine installations. Never use their
	# Portable.txt marker implicitly; project runs have a separate development base.
	if development and not normal:
		executable = ProjectSettings.globalize_path("res://").trim_suffix("/")
	var launch_context := {"executable_dir": executable, "per_user_dir": standard.path, "development": development and not normal}
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--startup-fixture="):
			var file := arg.trim_prefix("--startup-fixture=")
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(file))
			if not parsed is Dictionary or not parsed.has("sandbox"):
				get_tree().quit(2)
				return {}
			fixture = parsed
			# Fixture roots must be children of the task's disposable workspace.
			var fixture_base := ProjectSettings.globalize_path("res://tests/.runs/") if OS.has_feature("editor") else OS.get_executable_path().get_base_dir().path_join("tests/.runs")
			var allowed := fixture_base.replace("\\", "/").simplify_path().trim_suffix("/") + "/"
			# Small current checks can stay isolated from historical run artifacts.
			# Both roots remain confined to this project's disposable test workspace.
			var checks_base := ProjectSettings.globalize_path("res://tests/.checks/") if development else executable.path_join("tests/.checks")
			var current_checks := checks_base.replace("\\", "/").simplify_path().trim_suffix("/") + "/"
			var sandbox := str(fixture.sandbox).replace("\\", "/").simplify_path().trim_suffix("/") + "/"
			if not sandbox.to_lower().begins_with(allowed.to_lower()) and not sandbox.to_lower().begins_with(current_checks.to_lower()):
				get_tree().quit(2)
				return {}
			launch_context = {"executable_dir": sandbox.path_join("executable"), "per_user_dir": sandbox.path_join("user"), "development": true}
			if fixture.get("alias", "") == "dot":
				launch_context.per_user_dir += "/./"
			elif fixture.get("alias", "") == "case":
				launch_context.per_user_dir = str(launch_context.per_user_dir).to_upper()
			elif fixture.get("alias", "") == "junction":
				launch_context.per_user_dir = sandbox.path_join("user-junction")
			if fixture.get("portable", false):
				DirAccess.make_dir_recursive_absolute(launch_context.executable_dir)
				FileAccess.open(str(launch_context.executable_dir).path_join("Portable.txt"), FileAccess.WRITE).close()
			for fault: String in fixture.get("faults", []):
				controller.storage.adapter.faults[fault] = true
			# Manual review uses only the isolated storage override, with ordinary routing.
			if fixture.get("mode") == "startup-review": fixture = {}
	return launch_context

func clear() -> void:
	render_generation += 1
	panel.alignment = BoxContainer.ALIGNMENT_BEGIN
	panel.size_flags_vertical = Control.SIZE_FILL
	for child in panel.get_children():
		panel.remove_child(child)
		child.queue_free()

func label(text: String, size := 18) -> void:
	var item := Label.new()
	item.text = text
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var view_scale: float = controller.providers.view_composition.effective_ui_scale() if controller.providers.get("view_composition") != null else 1.0
	item.add_theme_font_size_override("font_size", ceili(size*view_scale))
	item.autowrap_trim_flags = 0
	if controller.providers.get("presentation") != null:
		var role := "title" if size >= 24 else "small-ui" if size <= 15 else "body"
		item.set_meta("font_role",role)
		item.add_theme_font_override("font",controller.providers.presentation.font(role))
	panel.add_child(item)

func button(text: String, action: Callable, container: Node = null) -> Button:
	var item := Button.new()
	item.text = text
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.clip_text = false
	item.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	if container is HBoxContainer:
		# Wrapped controls have no text-derived minimum width. Share the row's
		# available width instead of collapsing MOD/profile actions to padding.
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var view_scale: float = controller.providers.view_composition.effective_ui_scale() if controller.providers.get("view_composition") != null else 1.0
	item.custom_minimum_size.y = 40*view_scale
	var generation := render_generation
	item.pressed.connect(func():
		if generation == render_generation and not is_instance_valid(preference_view) and not is_instance_valid(authoring_view):
			action.call())
	(panel if container == null else container).add_child(item)
	return item

func menu_text(key: String) -> String:
	var presentation: RefCounted = controller.providers.get("presentation")
	var locale: String = presentation.locale if presentation != null else "en"
	var value := preload("res://scripts/save/presentation.gd").text(controller.providers.get("definitions"),locale,key,MENU_TEXT[key],{},"main-menu")
	return MENU_TEXT[key] if value.strip_edges().is_empty() else value

func menu_button(key: String, action: Callable) -> Button:
	var item := button(menu_text(key),action)
	item.set_meta("menu_key",key)
	item.set_meta("focus_id",key)
	return item

func essential_button(key: String, action: Callable, container: Node = null) -> void:
	if controller.providers.get("presentation") != null:
		var readable: Dictionary = controller.providers.presentation.essential(key)
		button(readable.text,action,container)
		var parent: Node = panel if container == null else container
		parent.get_child(parent.get_child_count() - 1).add_theme_font_override("font",readable.font)
		parent.get_child(parent.get_child_count() - 1).set_meta("essential_key",key)
		return
	var catalogs = preload("res://scripts/data/text_catalog.gd")
	var resolved: Dictionary = catalogs.lookup(controller.providers.get("definitions"), "recovery", key)
	# Essential catalog keys have no context references. Draw their validated
	# literal runs, so escaped braces remain literal rather than exposing syntax.
	button(catalogs.essential_literal(resolved,key), action, container)

func retry(fallback := false, reset := false) -> void:
	controller.start(inputs, fallback, reset)
	if is_instance_valid(fps_counter): fps_counter.load_effective(controller.settings)
	render()

func render() -> void:
	if launch_flow != null and launch_flow.busy: return
	if is_instance_valid(preference_view) or is_instance_valid(authoring_view):
		return # Modal editors retain their controls, draft, confirmation and focus.
	if controller.providers.get("presentation") != null:
		# Initial font activation occurs after the checked menu transaction returns.
		theme.default_font = controller.providers.presentation.font()
	session_shell._render_pending = false
	session_shell.synchronize_startup()
	if controller.route=="startup_movie":
		panel.get_parent().get_parent().hide()
		return
	var settings_page := controller.menu_entered and controller.route == "optional_setup"
	if not settings_page: _setup_draft.clear()
	if controller.route == "main_menu" or not session_shell.quit_phase.is_empty() or (settings_page and session_shell.windows.top().get("window") == "controls"):
		session_shell.render()
		call_deferred("restore_session_focus", render_generation)
		return
	clear()
	panel.get_parent().get_parent().show()
	var route := controller.route
	if settings_page:
		label(menu_text("settings"),30)
		panel.get_child(-1).set_meta("menu_key","settings")
		_setup_button("controls",session_shell.open_controls)
		session_shell.show_controller_choices()
	else:
		label("Daggerfall GD · Startup", 30)
		label(route.replace("_", " ").capitalize(), 24)
	logging_status = Label.new()
	logging_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(logging_status)
	update_logging_warning()
	if not controller.storage.context.is_empty():
		label("Storage: %s\n%s" % [controller.storage.context.mode, controller.storage.context.root], 15)
	if not controller.active_source.is_empty():
		label("Active classic source: " + controller.active_source, 15)
	for text: String in controller.warnings:
		label(text)
	var result := controller.result
	var detail := str(result.get("reason", result.get("detail", "")))
	if not detail.is_empty(): label(detail)
	if result.has("path"):
		label("%s: %s" % [result.get("operation", "Access"), result.path])
	match route:
		"storage_recovery":
			label("Each storage location has its own data. Switching does not move saves.")
			essential_button("retry", retry)
			if result.get("choices", []).has("Use standard storage"):
				essential_button("standard_storage", func(): retry(true))
		"settings_recovery":
			if result.get("kind") == "incompatible":
				essential_button("reset_settings", func(): retry(false, true))
			elif result.get("kind") != "installation_error":
				essential_button("retry", retry)
		"mandatory_setup", "optional_setup", "package_recovery":
			label("Select ARENA2 or its immediate parent folder. Classic data remains read-only.")
			essential_button("choose_folder", choose_folder)
			essential_button("retry", func(): controller.check_content(); render())
			if route == "optional_setup":
				essential_button("continue", func(): controller.continue_to_menu(); render())
				essential_button("cancel", func(): controller.cancel_setup(); render())
			if controller.settings != null and controller.settings.accepted != null:
				var check := CheckBox.new()
				check.text = "Show setup at startup (takes effect next launch)"
				check.button_pressed = _setup_draft.get("startup",controller.settings.value(controller.settings.accepted, "startup/show_setup"))
				if settings_page:
					var generation := render_generation
					check.toggled.connect(func(value: bool):
						if generation == render_generation: _setup_draft.startup = value)
				panel.add_child(check)
				button("Apply startup preference", func():
					var saved := controller.settings.apply({"startup/show_setup": check.button_pressed})
					_setup_draft.erase("startup")
					controller.result = {"detail": "Saved; pending next launch." if saved.ok else "Accepted, not saved. Retry saving preferences."}
					render())
				essential_button("retry_save", func():
					var saved := controller.settings.save_accepted()
					if saved.ok: npc_setting_message = ""
					controller.result = {"detail": "Saved." if saved.ok else "Accepted, not saved."}
					render())
		"menu_recovery":
			essential_button("retry", func(): controller.continue_to_menu(); render())
			essential_button("return_setup", func(): controller.open_setup(); render())
	if controller.mods != null and not controller.menu_entered:
		preload("res://scripts/mod/mod_setup_view.gd").new(self, controller.mods).show()
	essential_button("quit", func(): session_shell.request_quit())
	if controller.providers.get("presentation") != null and controller.menu_entered:
		show_language_settings()
	if controller.menu_entered and controller.providers.get("preferences") != null:
		_setup_button("preferences", open_preferences)
		_setup_button("translations", open_authoring)
	if controller.menu_entered:
		show_startup_video_setting()
		_creation_setting("start_in_dungeon","Start In Dungeon")
		_creation_setting("live_advancement","Advance new characters’ skills during play (default is after rest)")
		_creation_setting("item_lights","Start new characters with five torches and two candles")
		show_npc_settings()
		show_fps_setting()

func show_startup_video_setting() -> void:
	var media: RefCounted = controller.providers.get("media_preferences")
	if media==null or media.settings==null: return
	var generation := render_generation
	var toggle := CheckBox.new()
	toggle.name = "StartupVideo"
	var presentation: RefCounted = controller.providers.get("presentation")
	var locale: String = presentation.locale if presentation != null else "en"
	var translate := func(key: String, fallback: String) -> String:
		return preload("res://scripts/save/presentation.gd").text(controller.providers.definitions,locale,"video."+key,fallback,{},"settings")
	toggle.text = translate.call("startup","Play startup video")
	toggle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toggle.button_pressed = media.settings.effective.get("media/startup_video",true)
	panel.add_child(toggle)
	var status := Label.new()
	status.name = "StartupVideoStatus"
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.hide()
	panel.add_child(status)
	toggle.toggled.connect(func(enabled: bool):
		if generation!=render_generation or not toggle.is_visible_in_tree(): return
		var checked: Dictionary = media.select_startup_video(enabled)
		toggle.set_pressed_no_signal(media.settings.effective.get("media/startup_video",true))
		if checked.get("application")!="accepted" or not checked.get("rejected",[]).is_empty():
			status.text = translate.call("rejected","The startup video setting could not be changed.")
		elif not checked.ok: status.text = translate.call("unsaved","The change could not be saved. Retry saving preferences.")
		else: status.text = translate.call("saved","Startup video setting saved for the next launch.")
		status.show()
		await get_tree().process_frame
		if generation==render_generation and is_instance_valid(status) and status.is_visible_in_tree():
			panel.get_parent().ensure_control_visible(status))

func _creation_setting(option: String, fallback: String) -> void:
	var setting := "creation/"+option
	var generation := render_generation
	var toggle := CheckBox.new()
	toggle.name = "Creation_"+option
	var presentation: RefCounted = controller.providers.get("presentation")
	var locale: String = presentation.locale if presentation != null else "en"
	var translate := func(key: String, value: String) -> String:
		return preload("res://scripts/save/presentation.gd").text(controller.providers.definitions,locale,"creation."+key,value,{},"settings")
	toggle.text = translate.call(option,fallback)
	if option == "start_in_dungeon":
		toggle.tooltip_text = translate.call("start_in_dungeon_info","Start new game inside the first dungeon")
		toggle.accessibility_description = toggle.tooltip_text
		for color_name in ["font_color","font_focus_color","font_hover_color","font_pressed_color","font_hover_pressed_color"]:
			toggle.add_theme_color_override(color_name,Color(0,0.8,0))
		var focus := StyleBoxFlat.new()
		focus.draw_center = false
		focus.set_border_width_all(1)
		focus.border_color = Color(0,0.8,0)
		toggle.add_theme_stylebox_override("focus",focus)
		toggle.custom_minimum_size.y = 32
	toggle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toggle.button_pressed = controller.settings.effective.get(setting,false)
	panel.add_child(toggle)
	var status := Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.hide()
	panel.add_child(status)
	toggle.toggled.connect(func(enabled: bool):
		if generation != render_generation or not toggle.is_visible_in_tree(): return
		var result: Dictionary = controller.settings.apply({setting:enabled},func(changes: Dictionary): return changes.size() == 1 and changes.get(setting) is bool)
		toggle.set_pressed_no_signal(controller.settings.effective.get(setting,false))
		if result.get("application") != "accepted" or not result.get("rejected",[]).is_empty():
			status.text = translate.call("rejected","New character setting rejected.")
		elif not result.ok: status.text = translate.call("unsaved","Setting applied for new characters. Choose Retry saving preferences to save it.")
		else: status.text = translate.call("saved","Setting saved for new characters.")
		status.show()
		# Let the VBox size the newly visible (possibly wrapped) feedback.
		await get_tree().process_frame
		if generation == render_generation and is_instance_valid(status) and status.is_visible_in_tree():
			panel.get_parent().ensure_control_visible(status))

func show_fps_setting(context_current := Callable()) -> void:
	var toggle := CheckBox.new()
	toggle.name = "ShowFramerate"
	toggle.text = "Show FPS counter"
	toggle.button_pressed = bool(controller.settings.effective.get("presentation/show_fps",false))
	panel.add_child(toggle)
	var status := Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.text = fps_setting_message; status.visible = not status.text.is_empty()
	panel.add_child(status)
	toggle.toggled.connect(func(enabled: bool):
		if context_current.is_valid() and not context_current.call(): return
		apply_fps_setting(enabled)
		toggle.set_pressed_no_signal(bool(controller.settings.effective.get("presentation/show_fps",false)))
		status.text = fps_setting_message; status.visible = true)

func apply_fps_setting(enabled: bool) -> Dictionary:
	var result: Dictionary = controller.settings.apply({"presentation/show_fps":enabled},fps_counter.apply)
	if result.get("application") != "accepted" or not result.get("rejected",[]).is_empty(): fps_setting_message = "FPS counter preference rejected."
	elif not result.ok: fps_setting_message = "FPS counter applied, not saved. Use Retry Save."
	else: fps_setting_message = "FPS counter preference saved."
	return result

func _population_text(part: String) -> String:
	var presentation: RefCounted = controller.providers.get("presentation")
	var locale: String = presentation.locale if presentation != null else "en"
	# Use the shared literal catalog renderer. Keep recovery independent of DATA.
	return preload("res://scripts/save/presentation.gd").text(controller.providers.get("definitions"),locale,
		"npc.alternate_random_enemy_selection."+part,POPULATION_TEXT[part],{},"settings")

func show_npc_settings(context_current := Callable()) -> void:
	if controller.settings == null or controller.settings.accepted == null: return
	var titles := {
		Controller.ALTERNATE_RANDOM_ENEMY_SELECTION:_population_text("label"),
		"quest/guild_picker":preload("res://scripts/save/presentation.gd").text(controller.providers.definitions,controller.providers.presentation.locale,"guild.settings.picker","Guild quest player selection",{},"hud"),
		"quest/mature":preload("res://scripts/save/presentation.gd").text(controller.providers.definitions,controller.providers.presentation.locale,"talk.settings.mature","Allow mature quests",{},"hud"),
		"npc/infighting":"Enemy infighting",
		"npc/enhanced_combat_ai":"Enhanced Combat AI"
	}
	var generation := render_generation
	for id: String in titles:
		if not controller.settings.effective.has(id): continue
		var toggle := CheckBox.new()
		toggle.name = id.get_slice("/",1)
		toggle.text = titles[id]
		if id == Controller.ALTERNATE_RANDOM_ENEMY_SELECTION:
			toggle.set_meta("focus_id",id)
			toggle.tooltip_text = _population_text("tooltip")
			toggle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		toggle.button_pressed = bool(controller.settings.effective[id])
		toggle.toggled.connect(func(value: bool):
			if generation != render_generation or (context_current.is_valid() and not context_current.call()): return
			apply_npc_setting(id,value)
			toggle.set_pressed_no_signal(bool(controller.settings.effective[id])))
		panel.add_child(toggle)
	npc_status = Label.new()
	npc_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	npc_status.text = npc_setting_message
	npc_status.visible = not npc_setting_message.is_empty()
	panel.add_child(npc_status)

func _apply_npc_settings(values: Dictionary) -> bool:
	if values.has("quest/guild_picker"): return values.size()==1 and values["quest/guild_picker"] is bool
	if values.has("quest/mature"):
		# QUEST reads the committed CORE preference at selection and activation.
		return values.size()==1 and values["quest/mature"] is bool
	if values.has(Controller.ALTERNATE_RANDOM_ENEMY_SELECTION):
		# WORLD consumes the choice when assigning a fresh visit. An active
		# roster, including one loaded from a save, keeps its original actors.
		var world: RefCounted = session_shell.core.world
		return world != null and world.population != null and world.population.apply_settings(values)
	return session_shell.core.sensing.apply_settings(values)

func apply_npc_setting(id: String, value: bool) -> Dictionary:
	var saved: Dictionary = controller.settings.apply({id:value},_apply_npc_settings)
	_population_notice = ""
	if not saved.get("rejected",[]).is_empty() or saved.get("kind") == "rejected": npc_setting_message = "Preference was not changed."
	elif id == Controller.ALTERNATE_RANDOM_ENEMY_SELECTION:
		_population_notice = "saved" if saved.ok else "unsaved"
		npc_setting_message = _population_text(_population_notice)
	elif not saved.ok: npc_setting_message = "Preference applied, but could not be saved. Use Retry Save."
	else: npc_setting_message = "Preference applied and saved."
	controller.result = {"detail":npc_setting_message}
	if is_instance_valid(npc_status):
		npc_status.text = npc_setting_message
		npc_status.show()
	return saved

func _setup_button(key: String, action: Callable) -> void:
	var item := menu_button(key,func():
		_setup_draft.focus = key
		action.call())
	if _setup_draft.get("focus","controls") == key: item.grab_focus()

func open_preferences() -> void:
	if is_instance_valid(preference_view) or is_instance_valid(authoring_view):
		return
	preference_view = preload("res://scripts/mod/preferences_view.gd").new()
	panel.get_parent().get_parent().hide()
	add_child(preference_view)
	preference_view.bind(self, controller.providers.preferences, controller.providers.presentation)

func open_authoring() -> void:
	if is_instance_valid(preference_view) or is_instance_valid(authoring_view):
		return
	authoring_view = preload("res://scripts/data/translation_view.gd").new()
	panel.get_parent().get_parent().hide()
	add_child(authoring_view)
	authoring_view.bind(self)

func show_language_settings() -> void:
	var owner: RefCounted = controller.providers.presentation
	label("Language (live presentation). Requested: %s; effective: %s" % [controller.settings.value(controller.settings.accepted,"presentation/locale"),owner.locale])
	locale_status = panel.get_child(panel.get_child_count() - 1)
	label(owner.notice)
	locale_notice = panel.get_child(panel.get_child_count() - 1)
	locale_notice.visible = not owner.notice.is_empty()
	locale_editor = OptionButton.new()
	for id: String in owner.available():
		locale_editor.add_item(id)
		if id == _setup_draft.get("language",owner.locale):
			locale_editor.select(locale_editor.item_count - 1)
	if controller.route == "optional_setup":
		var generation := render_generation
		locale_editor.item_selected.connect(func(index: int):
			if generation == render_generation: _setup_draft.language = locale_editor.get_item_text(index))
	panel.add_child(locale_editor)
	button("Apply language", apply_language)
	button("Cancel language edit", cancel_language)
	button("Retry saving language", func():
		var saved := controller.settings.save_accepted()
		label("Saved." if saved.ok else "Applied, not saved. Retry saving language."))

func apply_language() -> Dictionary:
	var selected := locale_editor.get_item_text(locale_editor.selected)
	var saved := controller.settings.apply({"presentation/locale":selected},controller.providers.presentation.apply)
	_setup_draft.erase("language")
	update_language_status()
	label("Language rejected; previous presentation retained." if not saved.rejected.is_empty() else "Applied and saved." if saved.ok else "Applied, not saved. Retry saving language.")
	return saved

func update_language_status() -> void:
	if is_instance_valid(locale_status):
		locale_status.text = "Language (live presentation). Requested: %s; effective: %s" % [controller.settings.value(controller.settings.accepted,"presentation/locale"),controller.providers.presentation.locale]
	if is_instance_valid(locale_notice):
		locale_notice.text = controller.providers.presentation.notice
		locale_notice.visible = not locale_notice.text.is_empty()

func cancel_language() -> void:
	_setup_draft.erase("language")
	for index in locale_editor.item_count:
		if locale_editor.get_item_text(index) == controller.providers.presentation.locale:
			locale_editor.select(index)

func refresh_language_controls() -> void:
	# Runs synchronously with prompt commit, before the next layout/draw pass.
	theme.default_font = controller.providers.presentation.font()
	if not _population_notice.is_empty():
		npc_setting_message = _population_text(_population_notice)
		if is_instance_valid(npc_status): npc_status.text = npc_setting_message
	refresh_language_children(panel)

func refresh_language_children(parent: Node) -> void:
	for child in parent.get_children():
		if child.has_meta("menu_key"):
			child.text = menu_text(child.get_meta("menu_key")) + child.get_meta("menu_suffix","")
		if child is CheckBox and child.get_meta("focus_id","") == Controller.ALTERNATE_RANDOM_ENEMY_SELECTION:
			child.text = _population_text("label")
			child.tooltip_text = _population_text("tooltip")
		if child.has_meta("font_role"):
			child.add_theme_font_override("font",controller.providers.presentation.font(child.get_meta("font_role")))
		if child.has_meta("essential_key"):
			var readable: Dictionary = controller.providers.presentation.essential(child.get_meta("essential_key"))
			child.text = readable.text
			child.add_theme_font_override("font",readable.font)
		refresh_language_children(child)

func advance_shutdown() -> void:
	session_shell.advance_shutdown()

func settle_media_shutdown() -> void:
	await session_shell.settle_media_shutdown()

func restore_session_focus(generation: int) -> void:
	if generation == render_generation:
		session_shell.restore_focus()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and (session_shell == null or (launch_flow != null and launch_flow.busy)):
		if launch_flow != null: launch_flow.quit()
		elif is_inside_tree(): get_tree().quit()
		return
	if session_shell == null:
		if what == NOTIFICATION_APPLICATION_FOCUS_OUT: _launch_unfocused = true
		elif what == NOTIFICATION_APPLICATION_FOCUS_IN: _launch_unfocused = false
		return
	# This disposable course accounts explicit eligible intervals and supplies
	# its own Pause control. Desktop focus must not invalidate setup mid-await.
	# Ordinary gameplay and all non-review fixtures retain normal focus gates.
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_IN] and fixture.get("mode") == "view-composition" and fixture.get("controlled_focus",false): return
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_IN] and fixture.get("mode") in ["world-retrieval","corpse-preparation","loot-assignment","enemy-catalog","combat-feedback","physical-settlement","enemy-visuals","enemy-attacks","npc-movement"] and fixture.get("interactive_review",false):
		return
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if fixture.get("mode") in ["enemy-catalog","enemy-visuals"] and fixture.get("interactive_review",false) and fixture.get("preview_close") is Callable:
			fixture.preview_close.call()
			return
		close_editor()
		session_shell.request_quit()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		session_shell.focus_changed(false)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		session_shell.focus_changed(true)

func _input(event: InputEvent) -> void:
	if session_shell == null or (launch_flow != null and launch_flow.busy): return
	# Observe releases even when a GUI control/IME consumes the event. Only
	# unhandled eligible presses can become gameplay intent.
	session_shell.action_input.observe(event)
	if (is_instance_valid(session_shell.talk_view) and session_shell.talk_view.route(event)) or (is_instance_valid(session_shell.dungeon_message) and session_shell.dungeon_message.route(event)) or (is_instance_valid(session_shell.greeting) and session_shell.greeting.route(event)):
		session_shell.action_input.finish_consumed(event)
		get_viewport().set_input_as_handled()
		return
	if (session_shell.lantern_picker != null and session_shell.lantern_picker.route(event)) or (session_shell.quick_use != null and session_shell.quick_use.route(event)):
		session_shell.action_input.finish_consumed(event)
		get_viewport().set_input_as_handled()
		return
	var journal: Control = session_shell.core.quests.journal.view
	if (is_instance_valid(journal) and journal.route(event)) or session_shell.core.world.readables.route(event):
		session_shell.action_input.finish_consumed(event)
		get_viewport().set_input_as_handled()
		return
	if (session_shell.place_map != null and session_shell.place_map.route(event)) or (session_shell.automap_view != null and session_shell.automap_view.route(event)):
		session_shell.action_input.finish_consumed(event)
		get_viewport().set_input_as_handled()
		return
	if session_shell.spellbook_view != null and session_shell.spellbook_view.route(event):
		session_shell.action_input.finish_consumed(event)
		get_viewport().set_input_as_handled()
		return
	if session_shell.character_view != null and session_shell.character_view.route(event):
		session_shell.action_input.finish_consumed(event)
		get_viewport().set_input_as_handled()
		return
	if session_shell.status_view != null and session_shell.status_view.route(event):
		session_shell.action_input.finish_consumed(event)
		get_viewport().set_input_as_handled()
		return
	if session_shell.rest_view != null and session_shell.rest_view.route(event):
		session_shell.action_input.finish_consumed(event)
		get_viewport().set_input_as_handled()
		return
	if session_shell.creation_view != null and session_shell.creation_view.route_keyboard(event):
		get_viewport().set_input_as_handled()
		return
	if session_shell.route_controls(event):
		session_shell.action_input.finish_consumed(event)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.keycode == KEY_ESCAPE and not event.pressed:
		session_shell.capture_recovery(false)
	if event is InputEventJoypadButton and event.button_index in [JOY_BUTTON_START,JOY_BUTTON_B] and not event.pressed:
		session_shell.capture_recovery(false,false,"joy:%d:%d" % [event.device,event.button_index])

func _physics_process(_delta: float) -> void:
	if launch_flow != null and launch_flow.busy: return
	if session_shell != null:
		var started := Time.get_ticks_usec() if physics_probe != null else 0
		session_shell.refresh_control_labels()
		var before_coverage := Time.get_ticks_usec() if coverage_probe_usec >= 0 else 0
		var eligible: bool = session_shell.core.world.residency.before_step(_delta)
		if coverage_probe_usec >= 0: coverage_probe_usec = Time.get_ticks_usec()-before_coverage
		if not eligible:
			if physics_probe != null: physics_probe.observe(started,session_shell)
			return
		# Controlled scheduler profiles have no qualified MOVE/CHAR interval bridge.
		# Account/settle before any consequential input; independent recovery/menu
		# input still uses _unhandled_input and the normal stock handlers.
		var scheduled: bool = not session_shell.core.calendar.scheduler.bindings.is_empty() and not session_shell.core.calendar._continuous_effects
		if not scheduled: session_shell.deliver_input()
		if not session_shell.advance_calendar(_delta):
			if physics_probe != null: physics_probe.observe(started,session_shell)
			return
		if scheduled: session_shell.deliver_input()
		var ground_started := Time.get_ticks_usec()
		if session_shell.ground != null: session_shell.ground.physics_step(_delta)
		session_shell.update_costs.player_motion_usec = Time.get_ticks_usec()-ground_started
		session_shell.core.civilians.step(_delta)
		if session_shell.core.placed_people.pending(): session_shell.core.placed_people.step(_delta)
		# Navigation acquires its input/simulation hold before exploration scans.
		# A map-opening press cannot donate one extra disclosure frame.
		var map_started := Time.get_ticks_usec()
		session_shell.core.automap.advance(_delta)
		session_shell.update_costs.automap_usec = Time.get_ticks_usec()-map_started
		if physics_probe != null: physics_probe.observe(started,session_shell)

func _unhandled_input(event: InputEvent) -> void:
	if session_shell == null or (launch_flow != null and launch_flow.busy): return
	if play_capture != null and play_capture.handle(event,self):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.keycode == KEY_ESCAPE:
		if is_instance_valid(preference_view) or is_instance_valid(authoring_view):
			if event.pressed and not event.echo:
				close_editor()
			get_viewport().set_input_as_handled()
			return
		session_shell.capture_recovery(event.pressed, event.echo)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadButton and event.button_index == JOY_BUTTON_START:
		# Reserved recovery works from any controller, including an unselected one.
		session_shell.capture_recovery(event.pressed,false,"joy:%d:%d" % [event.device,event.button_index])
		get_viewport().set_input_as_handled()
		return
	if session_shell.action_input.accept(event): get_viewport().set_input_as_handled()

func choose_folder() -> void:
	if picker != null:
		picker.queue_free()
	picker = FileDialog.new()
	picker.file_mode = FileDialog.FILE_MODE_OPEN_DIR
	picker.access = FileDialog.ACCESS_FILESYSTEM
	picker.title = "Choose ARENA2 or its immediate parent"
	if launch_flow != null and launch_flow.busy:
		picker.dir_selected.connect(launch_flow.select_folder)
		picker.canceled.connect(launch_flow.cancel_picker)
	else:
		picker.dir_selected.connect(func(path: String): controller.select_folder(path); render())
	add_child(picker)
	picker.popup_centered_ratio(0.75)

func _process(_delta: float) -> void:
	if launch_flow != null and launch_flow.busy:
		launch_flow.advance()
		return
	update_logging_warning()
	if session_shell != null:
		session_shell.view.advance(_delta)
		session_shell.advance_actor_presentation(_delta)
		var dispatched: Dictionary = session_shell.windows.dispatch()
		if dispatched.get("action") == "options" and dispatched.kind == "dispatch":
			if not close_editor():
				session_shell.options()
		session_shell.finish_recovery_dispatch()

func fixture_actor_material(_ticket: Dictionary, _mode: String) -> Dictionary:
	# Pass through the existing CORE constructor seam; no second lifecycle/RNG.
	var seeds = preload("res://scripts/rule/seed_derivation.gd")
	if fixture.get("mode") in ["m2-entry","m2-persistence"]:
		var material_hex: Variant = fixture.get("actor_material_hex","")
		if fixture.get("fixture") == "ph-doors-v1" and material_hex is String and material_hex.length() == 64 and material_hex.is_valid_hex_number(false): return seeds.validate_material(material_hex.hex_decode())
		var material := PackedByteArray(); material.resize(32)
		return seeds.validate_material(material)
	if fixture.get("mode") in ["world-retrieval","corpse-preparation","loot-assignment","enemy-catalog","combat-feedback","physical-settlement","player-attacks","player-attacks_reload","enemy-visuals","enemy-attacks","npc-movement","npc-sensing","enemy-construction","creation-draft","creation-draft_reload","creation-review","calendar-clock","calendar-review","calendar-scheduler-review","calendar-activity-review","actor-state","actor-state_reload","item-equipment","save-generation","save-publication","item-construction","item-collections","item-persistence","item-persistence_reload","item-capacity-tender"]:
		var material := PackedByteArray()
		material.resize(32)
		return seeds.validate_material(material)
	return seeds.material_from_os()

func close_editor() -> bool:
	if is_instance_valid(preference_view):
		preference_view.close()
		return true
	if is_instance_valid(authoring_view):
		authoring_view.close()
		return true
	return false

func update_logging_warning() -> void:
	if is_instance_valid(logging_status):
		logging_status.text = controller.logger.warning
		logging_status.visible = not logging_status.text.is_empty()

func run_fixture() -> void:
	if fixture.get("mode") == "m2-persistence":
		var script: String = "res://tests/m2_exterior_compatibility_cases.gd" if fixture.get("stage") == "exterior" else "res://tests/m2_persistence_boundary_cases.gd" if fixture.get("stage") == "boundaries" else "res://tests/m2_persistence_cases.gd"
		if str(fixture.get("stage","")).begins_with("encounter-"): script = "res://tests/m2_encounter_cases.gd"
		if fixture.get("stage") == "encounter-boundaries": script = "res://tests/m2_encounter_boundary_cases.gd"
		if fixture.get("stage") == "encounter-legacy": script = "res://tests/m2_encounter_legacy_cases.gd"
		if fixture.get("stage") in ["activity-writer","activity-reader"]: script = "res://tests/m2_activity_cases.gd"
		if fixture.get("stage") in ["consequences-writer","consequences-reader"]: script = "res://tests/m2_consequence_cases.gd"
		if fixture.get("stage") in ["stealth-writer","stealth-reader"]: script = "res://tests/m2_stealth_cases.gd"
		if fixture.get("stage") == "audio-defeat": script = "res://tests/m2_audio_defeat_cases.gd"
		if str(fixture.get("stage","")).begins_with("audio-invalid-"): script = "res://tests/m2_audio_rejection_cases.gd"
		if fixture.get("stage") in ["presentation-writer","presentation-reader"]: script = "res://tests/m2_presentation_cases.gd"
		if fixture.get("stage") in ["custody-writer","custody-reader"]: script = "res://tests/m2_custody_cases.gd"
		if fixture.get("stage") in ["save-regression","save-regression-reader"]: script = "res://tests/m2_save_regression_cases.gd"
		var returned: Variant = await load(script).new().run(self,fixture)
		var result: Dictionary = returned if returned is Dictionary and returned.has("ok") else {"ok":false,"kind":"incomplete","count":0,"checks":[]}
		var output := FileAccess.open(str(fixture.sandbox).path_join(str(fixture.stage)+"-result.json"),FileAccess.WRITE)
		output.store_string(JSON.stringify(result,"\t")); output.close()
		if not result.ok or session_shell.quit_phase.is_empty(): get_tree().quit(0 if result.ok else 1)
		return
	if fixture.get("mode") == "m2-entry":
		var script := "res://tests/ph_lift_cases.gd" if fixture.get("fixture") == "ph-lift-v1" else "res://tests/ph_climbing_cases.gd" if fixture.get("fixture") == "ph-climbing-v1" else "res://tests/ph_stair_feel_cases.gd" if fixture.get("fixture") == "ph-stair-feel-v1" else "res://tests/ph_movement_cases.gd" if fixture.get("fixture") == "ph-movement-v1" else "res://tests/ph_texture_cases.gd" if fixture.get("fixture") == "ph-textures-v1" else "res://tests/ph_door_cases.gd" if fixture.get("fixture") == "ph-doors-v1" else "res://tests/ph_geometry_cases.gd" if fixture.get("fixture") == "ph-geometry-v1" else "res://tests/m2_entry_cases.gd"
		if fixture.get("fixture") == "ph-climbing-v1" and fixture.get("movement_focus") in ["polish-probe","polish","footings","transitions","throne-lip"]: script = "res://tests/ph_climb_polish_cases.gd"
		if fixture.get("fixture") == "ph-climbing-v1" and fixture.get("movement_focus") in ["grips","ramp-probe"]: script = "res://tests/ph_climb_grip_cases.gd"
		if fixture.get("fixture") == "ph-combat-v1": script = "res://tests/ph_material_cases.gd" if str(fixture.get("stage","")).begins_with("materials-") else "res://tests/ph_combat_cases.gd"
		if fixture.get("fixture") == "ph-combat-v1" and str(fixture.get("stage","")).begins_with("materials-review-"): script = "res://tests/ph_material_review_cases.gd"
		if fixture.get("fixture") == "ph-combat-v1" and str(fixture.get("stage","")).begins_with("armor-"): script = "res://tests/ph_armor_cases.gd"
		if fixture.get("fixture") == "ph-combat-v1" and str(fixture.get("stage","")).begins_with("armor-review-"): script = "res://tests/ph_armor_review_cases.gd"
		if fixture.get("fixture") == "ph-population-v1":
			script = "res://tests/ph_population_cases.gd"
			if fixture.get("stage") in ["shaman","shaman-quiet","shaman-mod","shaman-independent","shaman-ranged","shaman-expanded","shaman-uniform","shaman-wounded","shaman-melee","shaman-cost","shaman-pair","shaman-pair-cost","shaman-pair-blocked","shaman-pair-custom","shaman-pair-stock","shaman-pair-classic","shaman-pair-imp"]: script = "res://tests/ph_shaman_cases.gd"
			if fixture.get("stage") == "retry": script = "res://tests/ph_population_retry_cases.gd"
			if fixture.get("stage") in ["mod","definitions","reuse"]: script = "res://tests/ph_population_mod_cases.gd"
			if fixture.get("stage") in ["required","optional","cancel","flight-required"]: script = "res://tests/ph_population_failure_cases.gd"
			if fixture.get("stage") in ["play-writer","retrieve"]: script = "res://tests/ph_population_play_cases.gd"
			if str(fixture.get("stage","")).begins_with("loot"): script = "res://tests/ph_population_loot_cases.gd"
			if fixture.get("stage") == "types": script = "res://tests/ph_population_type_cases.gd"
			if fixture.get("stage") == "opening": script = "res://tests/ph_population_opening_cases.gd"
			if fixture.get("stage") in ["corner","corner-ready"]: script = "res://tests/ph_corner_cases.gd"
			if fixture.get("stage") == "recovery": script = "res://tests/ph_recovery_cases.gd"
			if fixture.get("stage") in ["human","rear-hit","shots","moving-shots","archer-pursuit","strafe"]: script = "res://tests/ph_human_combat_cases.gd"
			if fixture.get("stage") == "voices": script = "res://tests/ph_enemy_voice_cases.gd"
			if fixture.get("stage") == "combo": script = "res://tests/ph_combo_cases.gd"
			if str(fixture.get("stage","")).begins_with("orc-") and fixture.stage != "orc-doors": script = "res://tests/ph_orc_damage.gd"
			if fixture.get("stage") == "doors": script = "res://tests/ph_population_door_cases.gd"
			if fixture.get("stage") in ["flight","flight-doors","flight-writer"]: script = "res://tests/ph_population_flight_cases.gd"
			if fixture.get("stage") in ["flight-mod","flight-mod-reader","flight-definitions"]: script = "res://tests/ph_population_flight_mod_cases.gd"
			if fixture.get("stage") in ["flight-play","flight-play-loot","flight-death"]: script = "res://tests/ph_population_flight_play_cases.gd"
			if fixture.get("stage") == "flight-large": script = "res://tests/ph_population_flight_large_cases.gd"
			if fixture.get("stage") == "flight-mixed": script = "res://tests/ph_population_flight_mixed_cases.gd"
			if str(fixture.get("stage")).begins_with("fall-"): script = "res://tests/ph_enemy_fall_cases.gd"
			if fixture.get("stage") == "flight-ground": script = "res://tests/ph_population_flight_ground_cases.gd"
			if fixture.get("stage") == "stairs-diagnose": script = "res://tests/ph_stairs_feedback_cases.gd"
			if fixture.get("stage") in ["stairs-writer","stairs-reader"]: script = "res://tests/ph_stairs_death_cases.gd"
			if fixture.get("stage") == "feedback-mod": script = "res://tests/enemy_slice_feedback_mod_cases.gd"
			if fixture.get("stage") in ["orc-doors","door-crowd"]: script = "res://tests/ph_orc_door_cases.gd"
			if fixture.get("stage") == "first-aggro": script = "res://tests/ph_first_aggro.gd"
			if fixture.get("stage") in ["prop-impact","prop-impact-clear"]: script = "res://tests/ph_prop_impact.gd"
			if fixture.get("stage") in ["prop-melee","prop-lethal","prop-cleave","prop-stock","prop-miss"]: script = "res://tests/ph_melee.gd"
			if fixture.get("stage") in ["prop-swing","prop-swing-hit","prop-swing-installed","prop-swing-loose"]: script = "res://tests/ph_swing_audio.gd"
			if fixture.get("stage") in ["prop-cap","prop-loose","prop-melee-reader"]: script = "res://tests/ph_melee_mod.gd"
			if fixture.get("stage") == "prop-return": script = "res://tests/ph_prop_return.gd"
			if fixture.get("stage") in ["prop-pedestal","prop-center","prop-tables","prop-gap"]: script = "res://tests/ph_prop_pursuit.gd"
			if fixture.get("stage") in ["prop-mod","prop-table-mod","prop-reader"]: script = "res://tests/ph_prop_mod.gd"
			if fixture.get("stage") == "bear-stairs": script = "res://tests/ph_bear_stairs.gd"
			if fixture.get("stage") in ["back-rooms-writer","back-rooms-reader","back-rooms-lure","back-rooms-stealth","back-rooms","back-rooms-close","back-rooms-south"]: script = "res://tests/ph_back_room_cases.gd"
			if fixture.get("stage") in ["back-rooms-mod","back-rooms-refusal","back-rooms-invalid"]: script = "res://tests/ph_back_room_mod.gd"
			if fixture.get("stage") in ["stealth-pace","stealth-sleep","stealth-reader"]: script = "res://tests/ph_stealth_practice.gd"
			if fixture.get("stage") in ["stealth-managed","stealth-loose","stealth-invalid","stealth-mod-reader"]: script = "res://tests/ph_stealth_mod.gd"
			if fixture.get("stage") in ["performance","performance-active","performance-mod"]: script = "res://tests/ph_population_performance_cases.gd"
			if fixture.get("stage") in ["performance-combat","performance-combat-hidden"]: script = "res://tests/ph_combat_performance_cases.gd"
			if fixture.get("stage") in ["kiting-one","kiting-two"]: script = "res://tests/ph_rat_kiting_cases.gd"
			if fixture.get("stage") in ["frames-one","frames-two"]: script = "res://tests/ph_rat_frame_cases.gd"
			if fixture.get("stage") in ["frames-crowd","kiting-crowd"]: script = "res://tests/ph_pursuit_crowd_cases.gd"
			if fixture.get("stage") == "turning-mod": script = "res://tests/ph_turning_mod_cases.gd"
			if fixture.get("stage") in ["relevance-writer","relevance-reader","relevance-mod","relevance-definitions"]: script = "res://tests/ph_population_relevance_cases.gd"
		if fixture.get("fixture") == "ph-hud-v1": script = "res://tests/ph_hud_cases.gd"
		if fixture.get("fixture") == "ph-scenery-audio-v1": script = "res://tests/ph_scenery_audio_cases.gd"
		if fixture.get("fixture") == "ph-dungeon-music-v1": script = "res://tests/ph_dungeon_music_cases.gd"
		if fixture.get("fixture") == "ph-lighting-v1": script = "res://tests/ph_lighting_cases.gd"
		if fixture.get("fixture") == "ph-doorway-probe-v1": script = "res://tests/ph_doorway_probe.gd"
		if fixture.get("fixture") == "ph-crossing-v1": script = "res://tests/ph_crossing_cases.gd"
		if fixture.get("fixture") == "ph-arrival-data-v1": script = "res://tests/ph_arrival_data.gd"
		if fixture.get("fixture") == "ph-automap-v1": script = "res://tests/ph_automap_cases.gd"
		if fixture.get("fixture") == "ph-rest-v1": script = "res://tests/ph_progression_cases.gd" if str(fixture.get("stage","")).begins_with("progress-") else "res://tests/ph_rest_cases.gd"
		if fixture.get("fixture") == "ph-status-v1": script = "res://tests/ph_status_cases.gd"
		if fixture.get("fixture") == "ph-character-v1": script = "res://tests/ph_character_sheet_cases.gd"
		if fixture.get("fixture") == "magic-selection-v1": script = "res://tests/spell_icon_pack_cases.gd" if str(fixture.get("stage","")).begins_with("packs") else "res://tests/spellbook_appearance_cases.gd" if str(fixture.get("stage","")).begins_with("appearance") else "res://tests/spellbook_polish_cases.gd" if fixture.get("stage") in ["polish","polish-mod","polish-small"] else "res://tests/magic_selection_cases.gd"
		if fixture.get("fixture") == "magic-casting-v1": script = "res://tests/magic_casting_cases.gd"
		if fixture.get("fixture") == "enemy-spellcasting-v1": script = "res://tests/enemy_spellcasting_mod_cases.gd" if fixture.get("stage") in ["mod-review","mod-invalid"] else "res://tests/enemy_spellcasting_cases.gd"
		if fixture.get("fixture") == "magic-health-v1": script = "res://tests/magic_health_cases.gd"
		if fixture.get("fixture") == "magic-timed-v1": script = "res://tests/magic_timed_cases.gd"
		if fixture.get("fixture") == "magic-periodic-v1": script = "res://tests/casting_hands_polish_cases.gd" if fixture.get("stage") == "hands" else "res://tests/magic_periodic_cases.gd"
		if fixture.get("fixture") == "magic-periodic-mod-v1": script = "res://tests/magic_periodic_mod_cases.gd"
		if fixture.get("fixture") == "magic-timed-mod-v1": script = "res://tests/magic_timed_mod_cases.gd"
		if fixture.get("fixture") == "magic-defense-v1": script = "res://tests/magic_defense_cases.gd"
		if fixture.get("fixture") == "magic-counter-v1": script = "res://tests/magic_counter_cases.gd"
		if fixture.get("fixture") == "magic-objects-v1": script = "res://tests/magic_object_cases.gd"
		if fixture.get("fixture") == "physical-archery-v1": script = "res://tests/archery_cases.gd"
		if fixture.get("fixture") == "magic-utility-v1": script = "res://tests/magic_utility_cases.gd"
		if fixture.get("fixture") == "magic-traversal-v1": script = "res://tests/magic_traversal_cases.gd"
		if fixture.get("fixture") == "magic-water-v1": script = "res://tests/magic_water_cases.gd"
		if fixture.get("fixture") == "magic-resource-v1": script = "res://tests/magic_resource_cases.gd"
		if fixture.get("fixture") == "magic-attribute-v1": script = "res://tests/magic_attribute_cases.gd"
		if fixture.get("fixture") == "magic-conditions-v1": script = "res://tests/magic_conditions_cases.gd"
		if fixture.get("fixture") == "magic-exhaustion-v1": script = "res://tests/magic_exhaustion_cases.gd"
		if fixture.get("fixture") == "magic-mod-support-v1": script = "res://tests/magic_mod_support_cases.gd"
		if fixture.get("fixture") == "spell-presentation-v1": script = "res://tests/spell_presentation_mod_cases.gd" if str(fixture.get("stage","")).begins_with("mod-") else "res://tests/spell_presentation_cases.gd"
		if fixture.get("fixture") == "ph-weapon-draw-v1": script = "res://tests/ph_weapon_draw_cases.gd"
		if fixture.get("fixture") == "ph-attack-look-v1": script = "res://tests/ph_attack_look_cases.gd"
		if fixture.get("fixture") == "popup-mod-review-v1": script = "res://tests/popup_mod_review_cases.gd"
		if fixture.get("fixture") == "ph-gold-v1": script = "res://tests/ph_gold_cases.gd"
		if fixture.get("fixture") == "ph-gold-stock-v1": script = "res://tests/ph_gold_stock_cases.gd"
		if fixture.get("fixture") == "dungeon-treasure-v1": script = "res://tests/dungeon_treasure_cases.gd"
		if fixture.get("fixture") == "dungeon-treasure-v1" and fixture.get("stage") in ["definitions","pool-definitions"]: script = "res://tests/dungeon_treasure_definition_cases.gd"
		if fixture.get("fixture") == "dungeon-treasure-v1" and fixture.get("stage") == "retry": script = "res://tests/dungeon_treasure_retry_cases.gd"
		if fixture.get("fixture") == "dungeon-treasure-v1" and fixture.get("stage") in ["incompatible","native-provider","native-source"]: script = "res://tests/dungeon_treasure_native_failure_cases.gd"
		if fixture.get("fixture") == "ph-gold-stock-v1" and fixture.get("stage") == "definitions": script = "res://tests/ph_gold_stock_definition_cases.gd"
		if fixture.get("fixture") == "ph-gold-v1" and fixture.get("stage") in ["tender","tender-recovery"]: script = "res://tests/ph_gold_tender_cases.gd"
		if fixture.get("fixture") == "ph-gold-v1" and fixture.get("stage") == "tender-mod": script = "res://tests/ph_gold_mod_tender_cases.gd"
		if fixture.get("fixture") == "ph-gold-v1" and fixture.get("stage") == "definitions": script = "res://tests/ph_gold_definition_cases.gd"
		if fixture.get("fixture") == "ph-gold-v1" and fixture.get("stage") in ["incompatible","native-provider"]: script = "res://tests/ph_gold_native_failure_cases.gd"
		if fixture.get("fixture") == "launch-audit-v1": script = "res://tests/launch_audit.gd"
		if fixture.get("fixture") == "catalog-projections-v1": script = "res://tests/catalog_projection_cases.gd"
		var suite: RefCounted = _magic_fixture if _magic_fixture != null else _progression_fixture
		if suite == null: suite = load(script).new()
		_progression_fixture = null
		var returned: Variant = await suite.run(self,fixture)
		_magic_fixture = null
		var result: Dictionary = returned if returned is Dictionary and returned.has("ok") else {"ok":false,"kind":"incomplete","count":0,"checks":[]}
		var output := FileAccess.open(str(fixture.sandbox).path_join("result.json"),FileAccess.WRITE)
		output.store_string(JSON.stringify(result,"\t")); output.close()
		get_tree().quit(0 if result.ok else 1)
		return
	if fixture.get("mode") == "corpse-preference-relaunch":
		var probe: Dictionary = load("res://tests/corpse_preferences_probe.gd").read_saved(fixture.settings_root)
		probe.export_context = {"editor":OS.has_feature("editor"),"executable":OS.get_executable_path()}
		var output := FileAccess.open(str(fixture.sandbox).path_join("preference-relaunch.json"),FileAccess.WRITE)
		output.store_string(JSON.stringify(probe)); output.close()
		get_tree().quit(0 if probe.ok else 1)
		return
	var script_path := "res://tests/startup_cases.gd"
	if fixture.get("mode") == "session":
		script_path = "res://tests/session_cases.gd"
	elif fixture.get("mode") == "view-cursor":
		script_path = "res://tests/view_cursor_cases.gd"
	elif fixture.get("mode") == "view-cursor_reload":
		script_path = "res://tests/view_cursor_reload_cases.gd"
	elif fixture.get("mode") == "view-review":
		script_path = "res://tests/view_review.gd"
	elif fixture.get("mode") == "binding-review":
		script_path = "res://tests/binding_review.gd"
	elif fixture.get("mode") == "binding-config_reload":
		script_path = "res://tests/binding_config_reload_cases.gd"
	elif fixture.get("mode") == "binding-config":
		script_path = "res://tests/binding_config_cases.gd"
	elif fixture.get("mode") == "action-input":
		script_path = "res://tests/action_input_cases.gd"
	elif fixture.get("mode") == "qualification":
		script_path = "res://tests/verification_cases.gd"
	elif fixture.get("mode") == "view-composition":
		script_path = "res://tests/view_composition_cases.gd"
	elif fixture.get("mode") == "world-presentation":
		script_path = "res://tests/world_preference_relaunch_cases.gd" if fixture.get("relaunch",false) else "res://tests/world_presentation_cases.gd"
	elif fixture.get("mode") == "classic":
		script_path = "res://tests/classic_cases.gd"
	elif fixture.get("mode") == "media":
		script_path = "res://tests/media_cases.gd"
	elif fixture.get("mode") == "replacements":
		script_path = "res://tests/replacement_cases.gd"
	elif fixture.get("mode") == "replacements_reload":
		script_path = "res://tests/replacement_reload_cases.gd"
	elif fixture.get("mode") == "native":
		script_path = "res://tests/native_cases.gd"
	elif fixture.get("mode") == "native_reload":
		script_path = "res://tests/native_reload_cases.gd"
	elif fixture.get("mode") == "native-library":
		script_path = "res://tests/native_library_cases.gd"
	elif fixture.get("mode") == "mods":
		script_path = "res://tests/mod_cases.gd"
	elif fixture.get("mode") == "mods_reload":
		script_path = "res://tests/mod_reload_cases.gd"
	elif fixture.get("mode") == "planning":
		script_path = "res://tests/dependency_cases.gd"
	elif fixture.get("mode") == "planning_reload":
		script_path = "res://tests/dependency_reload_cases.gd"
	elif fixture.get("mode") == "randomness":
		script_path = "res://tests/randomness_cases.gd"
	elif fixture.get("mode") == "player-attacks_reload":
		script_path = "res://tests/player_attack_reload.gd"
	elif fixture.get("mode") == "player-attacks":
		script_path = "res://tests/player_attack_cases.gd"
	elif fixture.get("mode") == "physical-settlement":
		script_path = "res://tests/physical_settlement_cases.gd"
		if fixture.get("fixture") == "combat-transient-v1": script_path = "res://tests/combat_transient_cases.gd"
		if fixture.get("fixture") == "native-room-v1": script_path = "res://tests/native_room_cases.gd"
		if fixture.get("fixture") == "native-completion-v1": script_path = "res://tests/native_completion_cases.gd"
		if fixture.get("fixture") == "room-review-v1": script_path = "res://tests/room_review_cases.gd"
	elif fixture.get("mode") == "combat-feedback":
		script_path = "res://tests/combat_mod_support_cases.gd" if fixture.get("fixture") == "combat-mod-support-v1" else "res://tests/combat_feedback_cases.gd"
	elif fixture.get("mode") == "enemy-catalog":
		script_path = "res://tests/enemy_visual_catalog_cases.gd"
	elif fixture.get("mode") == "enemy-visuals":
		script_path = "res://tests/enemy_visual_cases.gd"
	elif fixture.get("mode") == "enemy-attacks":
		script_path = "res://tests/attack_cases.gd"
	elif fixture.get("mode") == "npc-movement":
		script_path = "res://tests/movement_cases.gd"
	elif fixture.get("mode") == "npc-movement_reload":
		script_path = "res://tests/movement_reload.gd"
	elif fixture.get("mode") == "npc-sensing":
		script_path = "res://tests/sensing_cases.gd"
	elif fixture.get("mode") == "npc-sensing_reload":
		script_path = "res://tests/sensing_reload.gd"
	elif fixture.get("mode") == "enemy-construction":
		script_path = "res://tests/enemy_construction_cases.gd"
	elif fixture.get("mode") == "formula":
		script_path = "res://tests/formula_cases.gd"
	elif fixture.get("mode") == "text":
		script_path = "res://tests/text_cases.gd"
	elif fixture.get("mode") == "structured-text":
		script_path = "res://tests/structured_text_cases.gd"
	elif fixture.get("mode") == "ground-movement_reload":
		script_path = "res://tests/ground_reload.gd"
	elif fixture.get("mode") == "ground-review":
		script_path = "res://tests/ground_review.gd"
		if fixture.get("fixture") == "impact-transient-v1": script_path = "res://tests/impact_transient_cases.gd"
	elif fixture.get("mode") == "calendar-clock":
		script_path = "res://tests/calendar_cases.gd"
	elif fixture.get("mode") == "creation-draft":
		script_path = "res://tests/creation_cases.gd"
	elif fixture.get("mode") == "creation-draft_reload":
		script_path = "res://tests/creation_identity_reload.gd"
	elif fixture.get("mode") == "creation-review":
		script_path = "res://tests/creation_review.gd"
	elif fixture.get("mode") == "calendar-activity-review":
		script_path = "res://tests/activity_review.gd"
	elif fixture.get("mode") == "calendar-scheduler-review":
		script_path = "res://tests/scheduler_review.gd"
	elif fixture.get("mode") == "calendar-review":
		script_path = "res://tests/calendar_review.gd"
	elif fixture.get("mode") == "ground-movement":
		script_path = "res://tests/ground_cases.gd"
	elif fixture.get("mode") in ["actor-state","actor-state_reload"]:
		script_path = "res://tests/actor_state_cases.gd"
	elif fixture.get("mode") == "actor-inputs":
		script_path = "res://tests/actor_input_cases.gd"
	elif fixture.get("mode") in ["item-persistence","item-persistence_reload"]:
		script_path = "res://tests/item_persistence_cases.gd"
	elif fixture.get("mode") == "item-capacity-tender":
		script_path = "res://tests/item_capacity_tender_cases.gd"
	elif fixture.get("mode") == "item-equipment":
		script_path = "res://tests/item_equipment_cases.gd"
	elif fixture.get("mode") == "item-collections":
		script_path = "res://tests/item_collections_cases.gd"
	elif fixture.get("mode") == "world-retrieval":
		script_path = "res://tests/world_retrieval_cases.gd"
		if fixture.get("imp021_review",false):
			script_path = "res://tests/reviews/imp021_mod_support/npc_probe.gd" if fixture.get("npc_probe",false) else "res://tests/reviews/imp021_mod_support/cases.gd"
	elif fixture.get("mode") == "corpse-preparation":
		script_path = "res://tests/corpse_preparation_cases.gd"
	elif fixture.get("mode") == "loot-assignment":
		script_path = "res://tests/loot_assignment_cases.gd"
	elif fixture.get("mode") == "save-publication":
		script_path = "res://tests/save_preflight_cases.gd" if fixture.get("fixture") == "save-preflight-v1" else "res://tests/save_text_cases.gd" if fixture.get("fixture") == "save-text-v1" else "res://tests/save_slot_cases.gd" if str(fixture.get("fixture","")).begins_with("save-slots-") else "res://tests/save_publication_cases.gd"
		if fixture.get("fixture") == "save-reconstruction-v1": script_path = "res://tests/save_reconstruction_cases.gd"
	elif fixture.get("mode") == "save-generation":
		script_path = "res://tests/save_generation_cases.gd"
	elif fixture.get("mode") == "item-construction":
		script_path = "res://tests/item_construction_cases.gd"
	elif fixture.get("mode") == "item-spell-inputs":
		script_path = "res://tests/item_spell_cases.gd"
	elif fixture.get("mode") == "geography-inputs":
		script_path = "res://tests/geography_cases.gd"
	elif fixture.get("mode") == "dungeon-assembly":
		script_path = "res://tests/dungeon_marker_cases.gd" if fixture.get("fixture") == "dungeon-markers-v1" else ("res://tests/dungeon_context_cases.gd" if fixture.get("fixture") == "dungeon-context-v1" else "res://tests/dungeon_cases.gd")
	elif fixture.get("mode") == "dungeon-assembly_reload":
		script_path = "res://tests/dungeon_marker_reload_cases.gd" if fixture.get("fixture") == "dungeon-markers-v1" else ("res://tests/dungeon_context_reload_cases.gd" if fixture.get("fixture") == "dungeon-context-v1" else "res://tests/dungeon_reload_cases.gd")
	elif fixture.get("mode") == "layout-inputs":
		script_path = "res://tests/layout_cases.gd"
	elif fixture.get("mode") == "layout-inputs_reload":
		script_path = "res://tests/layout_reload_cases.gd"
	elif fixture.get("mode") == "variant-inputs":
		script_path = "res://tests/variant_cases.gd"
	elif fixture.get("mode") == "variant-inputs_reload":
		script_path = "res://tests/variant_reload_cases.gd"
	elif fixture.get("mode") == "faction-quest-inputs":
		script_path = "res://tests/faction_quest_cases.gd"
	elif fixture.get("mode") == "translation-preferences_reload":
		script_path = "res://tests/translation_preference_reload_cases.gd"
	elif fixture.get("mode") == "translation-preferences":
		script_path = "res://tests/translation_preference_cases.gd"
	elif fixture.get("mode") == "locale-fonts":
		script_path = "res://tests/locale_font_cases.gd"
	elif fixture.get("mode") == "locale-fonts_reload":
		script_path = "res://tests/locale_font_reload_cases.gd"
	elif fixture.get("mode") == "formula-fault":
		script_path = "res://tests/formula_fault_cases.gd"
	elif fixture.get("mode") == "randomness-session":
		script_path = "res://tests/random_session_cases.gd"
	elif fixture.get("mode") == "randomness-session_reload":
		script_path = "res://tests/random_session_reload_cases.gd"
	elif fixture.get("mode") == "publication":
		script_path = "res://tests/publication_cases.gd"
	elif fixture.get("mode") == "publication_reload":
		script_path = "res://tests/publication_reload_cases.gd"
	if fixture.get("mode") in ["m1-composition","m1-composition_reload"]:
		script_path = "res://tests/m1_composition_cases.gd"
	if fixture.get("fixture") == "location-assembly-v1":
		script_path = "res://tests/location_cases.gd"
	var suite_script: Script = load(script_path)
	if suite_script == null or not suite_script.can_instantiate():
		var incomplete := {"ok":false,"kind":"fixture_script_unavailable","count":0,"checks":[],"fixture":fixture.get("fixture","")}
		var failure_file := FileAccess.open(str(fixture.sandbox).path_join("result.json"),FileAccess.WRITE)
		failure_file.store_string(JSON.stringify(incomplete,"\t")); failure_file.close()
		get_tree().quit(1)
		return
	var suite = suite_script.new()
	var returned: Variant = await suite.run(self, fixture)
	# A failed fixture script must still terminate the owned process. Its original
	# diagnostics remain visible and a zero-count failure can never satisfy an
	# inventory; do not cascade into another nil access and wait for timeout.
	var checks: Dictionary = returned if returned is Dictionary and returned.has("ok") else {"ok":false,"kind":"incomplete","checks":[],"count":0,"engine":Engine.get_version_info(),"display":DisplayServer.get_name(),"fixture":fixture.get("fixture",""),"inputs":fixture.get("inputs",{})}
	if fixture.get("imp021_export",false) or fixture.get("imp022_export",false): checks.export_context = {"editor":OS.has_feature("editor"),"executable":OS.get_executable_path()}
	if fixture.get("imp023_export",false): checks.export_context = {"editor":OS.has_feature("editor"),"debug":OS.has_feature("debug"),"executable":OS.get_executable_path()}
	if fixture.get("popup_preview",false) and not fixture.get("review_smoke",false) and checks.ok:
		# Interactive previews only initialize controls. Let their coroutine stack
		# unwind; the normal scene tree owns the window and production quit path.
		suite = null
		if fixture.get("preview_close_test",false): call_deferred("_notification",NOTIFICATION_WM_CLOSE_REQUEST)
		return
	if fixture.get("mode") in ["native","native-library"] and session_shell.music_playback != null:
		var video_cleanup: Dictionary = await session_shell.video_playback.shutdown()
		var music_cleanup: Dictionary = await session_shell.music_playback.shutdown()
		checks.native_cleanup = {"ok":video_cleanup.ok and music_cleanup.ok,"video":video_cleanup,"music":music_cleanup}
		checks.ok = checks.ok and checks.native_cleanup.ok
	var target := str(fixture.sandbox).path_join("reload-result.json" if fixture.get("mode") in ["player-attacks_reload","npc-movement_reload","npc-sensing_reload","item-persistence_reload","creation-draft_reload","ground-movement_reload","actor-state_reload","dungeon-assembly_reload", "view-cursor_reload", "binding-config_reload", "m1-composition_reload", "variant-inputs_reload", "layout-inputs_reload", "mods_reload", "planning_reload", "publication_reload", "randomness-session_reload", "locale-fonts_reload", "translation-preferences_reload", "replacements_reload","native_reload"] else "result.json")
	if fixture.get("mode") in ["world-presentation","view-composition"] and fixture.get("relaunch",false): target = str(fixture.sandbox).path_join("relaunch-result.json")
	var file := FileAccess.open(target, FileAccess.WRITE)
	file.store_string(JSON.stringify(checks, "\t"))
	file.close()
	get_tree().quit(0 if checks.ok else 1)

func _exit_tree() -> void:
	physics_probe = null
	if launch_flow != null: launch_flow.close()
	finish_play_capture("exit")
	if session_shell != null:
		session_shell.dispose()
	if controller.providers.has_method("dispose"):
		controller.providers.dispose()
	if registered_logger != null:
		OS.remove_logger(registered_logger)
		registered_logger.stop("Process shutdown")
	controller.storage.adapter.release()
