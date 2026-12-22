extends "res://tests/m2_persistence_cases.gd"
## Real startup and native picker, with a separate reader process.
const Bindings = preload("res://scripts/input/binding_configuration.gd")
const Equal = preload("res://scripts/data/actor_input_formats.gd")

class RejectControls extends RefCounted:
	func can_configure(_candidate: Dictionary) -> bool: return false
	func configure(_candidate: Dictionary) -> bool: return true

func bind_title(audit: RefCounted) -> void:
	host = audit.host
	shell = host.session_shell
	core = shell.core
	sandbox = audit.fixture.sandbox
	stage = audit.fixture.stage
	checks = audit.checks
	observations = audit.observations

func enter_creator() -> RefCounted:
	if not title("before New Game","new_game"): return null
	await tap(KEY_ENTER)
	var view: RefCounted = shell.creation_view
	var entered: bool = view != null and view.active() and not view.controlled and view.navigation.step().hook == "race"
	check("focused New Game opens the real race page",true,entered)
	return view if entered else null

func exercise(audit: RefCounted) -> void:
	bind_title(audit)
	var c: RefCounted = host.controller
	if stage == "title-write":
		check("fresh root requires setup","mandatory_setup",c.route)
		if c.route != "mandatory_setup": return
		check("no action before commitment",true,button("New Game") == null and button("Controls") == null and request_scenario().kind == "unavailable")
		if not select_control("Retry"): return
		await audit.wait_route()
		check("missing classic still blocks title",true,c.route == "mandatory_setup" and not c.menu_entered and button("Quit") != null)
		c.settings.effective["startup/show_setup"] = true
		c.select_folder(audit.fixture.classic_source)
		await audit.wait_route()
		check("source ready","optional_setup",c.route)
		if c.route != "optional_setup": return
		check("prepare next direct launch",true,c.settings.apply({"startup/show_setup":false}).ok)
		var next := button("Continue")
		check("Continue reachable",true,next != null)
		if next == null: return
		next.grab_focus()
		# Use controller Confirm to keep the opening press down across the handoff.
		joy(JOY_BUTTON_A,true)
		await audit.wait_route()
		if c.result.get("kind") == "unsaved_profile":
			if not select_control("Save and Continue"): return
			await audit.wait_route()
	check("menu committed",true,c.route == "main_menu" and c.menu_entered)
	if not c.menu_entered: return
	await settle()
	if stage == "title-write":
		joy(JOY_BUTTON_A,true)
		joy(JOY_BUTTON_A,false)
		var repeat := InputEventKey.new()
		repeat.pressed = true
		repeat.echo = true
		repeat.keycode = KEY_ENTER
		host.get_viewport().push_input(repeat)
		key(KEY_ENTER,false)
		await settle()
	if not title("first entrance","new_game"): return
	check("no editor created on entry",true,shell.binding_editor == null and shell.creation_view == null and shell.save_picker == null)
	check("ordinary title needs no scrolling",true,host.panel.get_parent().get_v_scroll_bar().visible == false)
	if DisplayServer.get_name() != "headless": await capture(host,stage+"-title")
	if stage == "title-read":
		if FileAccess.file_exists(sandbox.path_join("title-controls.json")):
			check("new process restores effective Controls",true,c.controls.effective().response.mouse_invert and shell.view._response.mouse_invert)
		await read_save()
		return
	if not await navigation(): return
	if not await settings(): return
	if not await fixture_guards(): return
	if not start_scenario(): return
	await wait_entry()
	await settle()
	check("stock PH ready",true,core.snapshot().ready)
	if not core.snapshot().ready: return
	check("stock cave placement",true,shell.placement.snapshot().position.distance_to(Vector3(12.75,0.91,-41.8)) < 0.08)
	if not await pause_settings(): return
	core.saves.terminal.connect(func(r: Dictionary): terminals.append(r.duplicate(true)))
	var identity := await save_named("Title compatibility")
	if identity.is_empty(): return
	var facts := snapshot()
	write(sandbox.path_join("title-save.json"),JSON.stringify({"identity":identity,"item":facts.item,"character":facts.character,"mode":core.last_intent.selection.advancement}))
	await return_title()
	await settle()
	observations.title_complete = title("return after saving","new_game")

func pause_settings() -> bool:
	var session: String = core.snapshot().session
	shell.pause()
	await settle()
	if not select_control("Settings"): return false
	await settle()
	var label := "Show setup at startup (next launch)"
	var toggle := button(label)
	check("Pause settings accessible",true,toggle != null and button("Controls") != null)
	if toggle == null or button("Controls") == null: return false
	toggle.button_pressed = true
	button("Controls").grab_focus()
	if not select_control("Controls"): return false
	await settle()
	if not select_control("Cancel / Close Controls"): return false
	await settle()
	check("Pause retains draft and opener focus",true,shell.windows.top().get("window") == "settings" and button(label).button_pressed and button("Controls").has_focus())
	if not select_control("Cancel / Back"): return false
	await settle()
	if not select_control("Discard"): return false
	await settle()
	host.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	await settle()
	check("living session requires consent","confirmation",shell.quit_phase)
	if not select_control("Keep Playing"): return false
	await settle()
	check("cancel quit leaves paused character in place",true,shell.quit_phase.is_empty() and core.snapshot().session == session and shell.windows.top().get("window") == "pause")
	return checks.all(func(row): return row.expected == row.actual)

func settle() -> void:
	for frame in 3: await host.get_tree().process_frame

func title(label: String, focus: String, stock := true) -> bool:
	var ids := []
	var labels := []
	var visible := true
	for item: Control in host.panel.find_children("*","Control",true,false):
		if item is BaseButton or item.focus_mode != Control.FOCUS_NONE:
			ids.append(item.get_meta("title_action","other"))
			labels.append(item.text if item is Button else item.name)
			visible = visible and item is Button and not item.disabled and item.is_visible_in_tree() and item.focus_mode == Control.FOCUS_ALL
	check(label+" exact controls including hidden",["new_game","load_game","settings","quit"],ids)
	if stock: check(label+" visible spelling",["New Game","Load Game","Settings / Setup","Quit"],labels)
	check(label+" focusable and visible",true,visible)
	var focused := host.get_viewport().gui_get_focus_owner()
	check(label+" focus",focus,focused.get_meta("title_action","") if focused != null else "")
	check(label+" idle",true,not core.busy() and core.snapshot().session.is_empty() and shell.windows.top().is_empty() and shell.quit_phase.is_empty())
	return checks.all(func(row): return row.expected == row.actual)

func read_save() -> void:
	var expected: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(sandbox.path_join("title-save.json")))
	if not await unavailable_save(expected.identity): return
	var hold: int = core.gates.acquire("title-observe","",["simulation","input"])
	await load_slot(expected.identity)
	check("native ready",true,core.snapshot().ready)
	if not core.snapshot().ready: return
	check("saved character",expected.character,core.saves.current_character())
	check("saved advancement",expected.mode,core.actors.projection(core.snapshot().session,"player").record.progression.policy.mode)
	check("exact saved possessions",true,Equal.equal_input(expected.item.payload,snapshot().item.payload))
	check("native path bypasses fresh grants",true,core.items._fresh_inventory.is_empty() and core.last_intent.selection.schema == "native-load-selection-v1")
	core.gates.release(hold,"title-observe")
	await return_title()
	await settle()
	title("return from load","new_game")
	if DisplayServer.get_name() != "headless": await capture(host,"returned-title")
	await quit_check()

func tap(code: Key) -> void:
	key(code,true)
	key(code,false)
	await settle()

func joy(code: JoyButton, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.device = 42
	event.button_index = code
	event.pressed = pressed
	host.get_viewport().push_input(event)

func mouse_click(item: Button) -> void:
	var point := item.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = point
	host.get_viewport().push_input(motion,true)
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.pressed = pressed
		host.get_viewport().push_input(event,true)
	await settle()

func navigation() -> bool:
	var generation: int = host.render_generation
	await frames(5)
	check("idle leaves controls intact",generation,host.render_generation)
	await tap(KEY_ENTER)
	var creator: RefCounted = shell.creation_view
	check("keyboard opens real race choice",true,creator != null and creator.active() and creator.navigation.step().hook == "race")
	if creator == null or not creator.active(): return false
	await tap(KEY_ESCAPE)
	check("exit retires draft",false,creator.active())
	if not title("exit creation","new_game"): return false
	await tap(KEY_DOWN)
	if not title("keyboard down","load_game"): return false
	var stale := button("Quit")
	button("Load Game").pressed.emit()
	stale.pressed.emit()
	await settle()
	check("opening picker invalidates quit before paint",true,shell.quit_phase.is_empty() and shell.windows.top().get("window") == "save-picker")
	if shell.save_picker == null: return false
	check("empty picker does not start a load",true,shell.save_picker.listing.get("groups",[1]).is_empty() and shell.save_picker.selection.is_empty() and not core.busy())
	if not select_control("Back"): return false
	await settle()
	if not title("exit empty picker","load_game"): return false
	stale = button("New Game")
	host.render()
	stale.pressed.emit()
	shell.focus_changed(false)
	button("Quit").pressed.emit()
	await settle()
	shell.focus_changed(true)
	await settle()
	if not title("stale press and refocus","load_game"): return false
	shell.controller_connection_changed(42,true)
	await settle()
	if not title("connected device","load_game"): return false
	shell.controller_connection_changed(42,false)
	await mouse_click(button("Settings / Setup"))
	check("mouse opens committed setup",true,host.controller.route == "optional_setup" and button("Controls") != null)
	return host.controller.route == "optional_setup" and button("Controls") != null

func settings() -> bool:
	var c: RefCounted = host.controller
	var ticket: int = c.providers.definitions.content_ticket()
	if DisplayServer.get_name() != "headless": await capture(host,stage+"-settings")
	check("settings tools remain available",true,button("Mod Preferences") != null and button("Translation Import / Export") != null and button("Apply language") != null)
	check("setup cannot republish",true,c.mods.locked and c.providers.definitions.prepare(c.mods).kind == "locked")
	shell.controller_connection_changed(42,true)
	await settle()
	if not select_control("Select Controller 42"): return false
	await settle()
	var startup := button(startup_label())
	if startup == null: check("setup checkbox",true,false); return false
	startup.button_pressed = true
	check("controller selected",42,shell.action_input.selected_controller)
	button("Controls").grab_focus()
	joy(JOY_BUTTON_A,true)
	await settle()
	joy(JOY_BUTTON_A,true)
	joy(JOY_BUTTON_A,false)
	check("exclusive editor",true,shell.windows.top().get("window") == "controls" and button("Apply Controls") != null and button("Continue") == null and button("Apply language") == null)
	if button("Apply Controls") == null: return false
	var invert := host.panel.find_child("mouse_invert",true,false) as CheckBox
	check("actual response toggle",true,invert != null)
	if invert == null: return false
	host.render()
	invert.toggled.emit(true)
	check("retired editor cannot change current draft",false,c.controls.draft().response.mouse_invert)
	invert = host.panel.find_child("mouse_invert",true,false)
	invert.button_pressed = true
	joy(JOY_BUTTON_B,true)
	joy(JOY_BUTTON_B,false)
	await settle()
	check("controller Back discards unapplied changes",true,not c.controls.effective().response.mouse_invert and c.controls.draft().is_empty())
	check("Back restores setup focus and draft",true,button("Controls") != null and button("Controls").has_focus() and button(startup_label()).button_pressed)
	if not select_control("Controls"): return false
	await settle()
	invert = host.panel.find_child("mouse_invert",true,false)
	invert.button_pressed = true
	var refusal := RejectControls.new()
	c.controls.attach(refusal)
	if not select_control("Apply Controls"): return false
	c.controls.detach(refusal)
	await settle()
	check("rejection retains prior controls",true,not c.controls.effective().response.mouse_invert and not shell.view._response.mouse_invert and c.controls.draft().response.mouse_invert)
	c.storage.adapter.faults.settings_stage = true
	if not select_control("Apply Controls"): return false
	await settle()
	var settings_owner: RefCounted = c.settings
	check("applied, failed publication",true,c.controls.effective().response.mouse_invert and shell.view._response.mouse_invert and not settings_owner.value(settings_owner.persisted,Bindings.SETTING).response.mouse_invert)
	c.storage.adapter.faults.erase("settings_stage")
	if not select_control("Retry Save Controls"): return false
	await settle()
	check("retry persisted",true,settings_owner.value(settings_owner.persisted,Bindings.SETTING).response.mouse_invert)
	write(sandbox.path_join("title-controls.json"),JSON.stringify({"mouse_invert":true}))
	await tap(KEY_ESCAPE)
	observations.controls_return = [c.route,shell.windows.top().get("window",""),host.render_generation]
	check("Escape back to setup",true,button("Controls") != null and button("Controls").has_focus())
	if not select_control("Cancel"): return false
	await settle()
	check("setup cancellation retains applied preferences only",true,not settings_owner.value(settings_owner.accepted,"startup/show_setup") and c.controls.effective().response.mouse_invert)
	check("same publication",ticket,c.providers.definitions.content_ticket())
	if not title("setup cancel","settings"): return false
	if DisplayServer.get_name() != "headless": await capture(host,"settings-return")
	button("Load Game").grab_focus()
	joy(JOY_BUTTON_A,true)
	await settle()
	check("selected controller opens picker",true,shell.save_picker.active())
	joy(JOY_BUTTON_B,true)
	joy(JOY_BUTTON_B,false)
	await settle()
	joy(JOY_BUTTON_A,true)
	joy(JOY_BUTTON_A,false)
	shell.controller_connection_changed(42,false)
	shell.controller_connection_changed(42,true)
	joy(JOY_BUTTON_A,false)
	await settle()
	return title("held confirm and reconnect","load_game")

func startup_label() -> String:
	return "Show setup at startup (takes effect next launch)"

func fixture_guards() -> bool:
	for invalid in [["absent","",""],["","absent",""],["","","absent"]]:
		check("no fixture fallback "+str(invalid),"invalid_selection",request_scenario(invalid[0],invalid[1],invalid[2]).kind)
	if not start_scenario("survey-1"): return false
	var ticket: Dictionary = core.ticket()
	check("selected upper hall through preflight",true,core.busy() and core.last_intent.selection.route == "survey-1" and not core.gates.simulation())
	host.render()
	if not select_control("Cancel"): return false
	await wait_entry()
	check("retired ticket rejected",false,core.complete_readiness(ticket,{"ok":true,"services":[]}))
	await settle()
	return title("cancelled preflight","load_game")

func unavailable_save(identity: Dictionary) -> bool:
	var catalog: RefCounted = core.saves.publication_catalog()
	catalog._busy = true
	if not select_control("Load Game"): return false
	await settle()
	catalog._busy = false
	check("unavailable listing recoverable",true,not shell.save_picker.listing.ok and button("Refresh / Retry") != null)
	if not select_control("Refresh / Retry"): return false
	await settle()
	check("retry lists unselected save",true,shell.save_picker.listing.ok and shell.save_picker.selection.is_empty())
	var row := host.panel.find_child(("slot-"+identity.character+"/"+identity.slot).validate_node_name(),true,false) as Button
	check("exact saved generation row",true,row != null)
	if row == null: return false
	row.pressed.emit()
	await settle()
	shell.save_picker.selection.revision = "stale" # Controlled index change before confirmation.
	if not select_control("Load selected save"): return false
	await settle()
	check("invalid selection refused without load",true,shell.save_picker.active() and not core.busy() and core.snapshot().session.is_empty() and not shell.save_picker.feedback.is_empty())
	await tap(KEY_ESCAPE)
	return title("picker Back","load_game")

func quit_check() -> void:
	var c: RefCounted = host.controller
	if not select_control("Settings / Setup"): return
	c.storage.adapter.faults.settings_stage = true
	button(startup_label()).button_pressed = true
	if not select_control("Apply startup preference") or not select_control("Cancel"): return
	if not select_control("Quit"): return
	host.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	await settle()
	check("no idle loss confirmation, repeated OS close preserves retry",true,shell.quit_phase == "preferences" and button("Retry") != null and button("Quit Without Saving Preferences") != null and button("Discard and Quit") == null)
	c.storage.adapter.faults.erase("settings_stage")
	if not select_control("Retry"): return
	check("quit retry persisted before teardown",true,c.settings.value(c.settings.persisted,"startup/show_setup") and shell.quit_phase in ["ready","media_cleanup"])
	observations.title_complete = true
