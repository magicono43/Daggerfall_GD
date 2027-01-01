extends "res://tests/ph_geometry_cases.gd"
## Focused HUD course through the ordinary PH title/entry and actual owners.
const HudData = preload("res://scripts/data/hud_profiles.gd")
const Bindings = preload("res://scripts/input/binding_configuration.gd")
var _factory := HudFactory.new()
var _flash := false
func observe_hud_draw() -> void:
	if not core.snapshot().ready or core.busy() or shell.gameplay_hud.profile.is_empty(): return
	if host.controller.providers.view_composition.configuration.hud_style == "minimal" and shell.vitals_view._configuration.get("view") == "minimal" and shell.vitals_view._rows.is_visible_in_tree(): _flash = true
class HudFactory:
	extends RefCounted
	var calls := 0
	func create() -> Control:
		calls += 1
		return preload("res://scripts/ui/minimal_hud_canvas.gd").new()
class BadHudFactory:
	extends RefCounted
	func create() -> Control: return Control.new()

func result() -> Dictionary:
	var r := super.result(); r.fixture = "ph-hud-v1"; return r

func run(h: Control, fixture: Dictionary) -> Dictionary:
	if fixture.get("stage") in ["subjects","subjects-reader"]: return await preload("res://tests/ph_interaction_cases.gd").new().run(h,fixture)
	if str(fixture.get("stage","")).begins_with("locks-"): return await preload("res://tests/ph_lock_cases.gd").new().run(h,fixture)
	if str(fixture.get("stage","")).begins_with("imp-"): return await preload("res://tests/ph_imp_performance_cases.gd").new().run(h,fixture)
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.get("stage","review")
	if stage in ["mod","invalid"]: install_mod(stage == "invalid")
	var started := Time.get_ticks_usec()
	host.controller.select_folder(fixture.classic_source)
	observations.prepare_usec = Time.get_ticks_usec()-started
	check("complete ordinary composition publishes" if stage != "invalid" else "invalid HUD contribution rejects publication",stage != "invalid",host.controller.prepared_content.ok)
	if stage == "invalid":
		check("invalid content remains outside menu",false,host.controller.menu_entered)
		var rejected: Dictionary = host.controller.prepared_content
		observations.rejection = {"kind":rejected.get("kind"),"reason":rejected.get("reason"),"issues":rejected.get("issues",[])}
		return result()
	if not host.controller.prepared_content.ok:
		observations.failure = host.controller.prepared_content; return result()
	host.controller.continue_to_menu("save" if stage == "mod" else "run"); host.render(); shell.synchronize_startup()
	if stage == "framerate-reader":
		await preload("res://tests/framerate_counter_cases.gd").new().reader(self)
		return result()
	if DisplayServer.get_name() != "headless": RenderingServer.frame_pre_draw.connect(observe_hud_draw)
	if stage == "reader":
		await reader_checks(); await return_title()
		if DisplayServer.get_name() != "headless": RenderingServer.frame_pre_draw.disconnect(observe_hud_draw)
		return result()
	start_scenario(); await wait_entry(); await frames(12)
	check("ordinary PH entry ready",true,core.snapshot().ready)
	if not core.snapshot().ready: return result()
	if stage.begins_with("concealment-"):
		await preload("res://tests/ph_concealment_performance.gd").new().run(self,fixture)
		await return_title()
		if DisplayServer.get_name() != "headless": RenderingServer.frame_pre_draw.disconnect(observe_hud_draw)
		return result()
	if DisplayServer.get_name() != "headless": await capture(host,"hud-"+stage)
	if fixture.get("interactive",false):
		while is_instance_valid(host): await host.get_tree().process_frame
	if stage == "check":
		notice_checks()
		await live_checks()
		await settings_checks()
		await controlled_checks()
		await save_checks()
	elif stage == "mod": await mod_checks()
	elif stage == "interaction":
		await interaction_checks()
		await controlled_checks()
	elif stage in ["settled","updates"]: await update_checks()
	elif stage == "burst": measure_notice_burst()
	elif stage == "boundaries": await controlled_checks()
	elif stage == "details":
		await native_details_checks()
		await sampled_details_checks()
		await controlled_checks()
	elif stage == "dfu": await preload("res://tests/hud_dfu_checks.gd").new().run(self)
	elif stage == "framerate": await preload("res://tests/framerate_counter_cases.gd").new().run(self)
	await return_title()
	if DisplayServer.get_name() != "headless":
		RenderingServer.frame_pre_draw.disconnect(observe_hud_draw)
		check("no stale labeled HUD flashes on Minimal reveal",false,_flash)
	check("retirement drops transient notice work",true,shell.gameplay_hud.notices.current.is_empty() and shell.gameplay_hud.notices.queued.is_empty() and shell.gameplay_hud.notices.scope.is_empty())
	check("retirement releases the old presentation packet",true,shell.gameplay_hud.canvas == null)
	if stage in ["settled","burst"]:
		check("retirement releases reserve layers and skill labels",true,shell.gameplay_hud.vital_animation.projection().is_empty() and shell.gameplay_hud._skill_labels.is_empty())
	return result()

func notice_checks() -> void:
	var course := preload("res://tests/hud_dfu_checks.gd").new()
	course.h = self
	course.notice_cases(shell.gameplay_hud.profile.notices)

func open_exact_vitals() -> void:
	if shell.vitals_view._model.effects.groups.is_empty():
		await open_labeled_details()
	else:
		await press(KEY_H)
		check("Status with overflow opens summary",["status-info",1],[shell.windows.top().get("window"),shell.status_view.stage])
		if not shell.status_view.active(): return
		await press(KEY_H)
		check("overflow leaves health reachable",2,shell.status_view.stage)
		await press(KEY_ESCAPE)
		await press(KEY_I)
		check("Vitals reaches disclosed effects","vitals_details",shell.windows.top().get("window"))
	await present_frames()
func interaction_checks() -> void:
	var scope: String = core.snapshot().session
	key(KEY_H,true); key(KEY_B,true); await frames(2)
	key(KEY_H,false); key(KEY_B,false); await present_frames()
	check("simultaneous Inventory retains priority over Status","inventory",shell.windows.top().get("window"))
	await press(KEY_ESCAPE)
	await press(KEY_H)
	check("Status dispatch reaches summary through shortcut priority","status-info",shell.windows.top().get("window"))
	await press(KEY_ESCAPE); await press(KEY_ESCAPE)
	await press(KEY_3)
	var mechanisms: Node = shell.dungeon_assembly.mechanism_owner()
	# Reuse only the maintained real-capsule walking helper to reach the cave
	# door from PH fixture. No door qualification course or teleport is run.
	var walking := preload("res://tests/ph_door_cases.gd").new()
	walking.host = host; walking.shell = shell; walking.core = core; walking.sandbox = sandbox
	var cave: Dictionary = mechanisms._states["placement-00001/record-00091"]
	var centre: Vector3 = cave.node.global_transform*cave.centre
	var route: Array = walking.plan(Vector3(centre.x,0.92,centre.z))
	check("HUD interaction route uses actual capsule",true,not route.is_empty())
	if route.is_empty(): return
	check("HUD interaction physically walks from PH fixture",true,await walking.walk_path(route))
	observations.walk = walking.observations
	await press(KEY_3)
	var candidates: Array = mechanisms._states.values()
	var eye: Vector3 = shell.view_camera.global_position
	candidates.sort_custom(func(a: Dictionary,b: Dictionary): return eye.distance_squared_to(a.node.global_transform*a.centre) < eye.distance_squared_to(b.node.global_transform*b.centre))
	var selected := {}
	for door: Dictionary in candidates:
		var point: Vector3 = door.node.global_transform*door.centre
		if eye.distance_to(point) > 32: continue
		var direction := (point-eye).normalized()
		shell.view.place_facing(scope,{"version":1,"yaw":rad_to_deg(atan2(direction.x,-direction.z)),"pitch":-rad_to_deg(asin(direction.y))})
		await present_frames()
		var found: Dictionary = core.interactions.target()
		if found.ok and found.target.category == "door": selected = found.target; break
	check("ordinary opening has a real visible interaction target",false,selected.is_empty())
	if selected.is_empty(): return
	var hud: Control = shell.gameplay_hud
	hud.notices.current.clear(); hud.notices.queued.clear()
	var state: Dictionary = mechanisms._states[selected.key]
	for attempt in 2:
		for down in [true,false]:
			var event := InputEventMouseButton.new(); event.button_index = MOUSE_BUTTON_LEFT; event.pressed = down; event.position = host.controller.providers.view_composition.world_center()
			host.get_viewport().push_input(event); await frames(2)
		await present_frames(2)
		check("Info toggles the unlocked door once "+str(attempt),"mechanism.moving",core.interactions.last_result.get("notice_key"))
		await frames(100)
		check("Info door endpoint "+str(attempt),attempt == 0,state.open)
		walking.aim_at(state.node.global_transform*state.centre); await present_frames()
	check("unlocked toggle has no invented popup",{},hud.notices.current)
	observations.interaction = {"target":selected.id,"outcome":core.interactions.last_result,"text":hud.notices.current.get("text")}
	if DisplayServer.get_name() != "headless": await capture(host,"hud-real-interaction")

func press(code: Key) -> void:
	key(code,true); await frames(2); key(code,false); await frames(2)
	await present_frames(2)
func present_frames(count := 3) -> void:
	for i in count: await host.get_tree().process_frame

func live_checks() -> void:
	var hud: Control = shell.gameplay_hud
	var view: Node = host.controller.providers.view_composition
	var scope: String = core.snapshot().session
	check("fresh default Minimal","minimal",view.configuration.hud_style)
	check("cues default on",true,view.configuration.crosshair and view.configuration.compass)
	check("three full reserves remain shown",true,hud.canvas.model.minimal and hud.canvas.model.vitals.current.health == hud.canvas.model.vitals.maximum.health)
	check("no developer vital chrome",false,shell.vitals_view._hud_scroll.is_visible_in_tree())
	check("mode is real committed grab","grab",hud.canvas.model.mode)
	for pair in [[0.0,"N",Vector3.FORWARD],[90.0,"E",Vector3.RIGHT],[180.0,"S",Vector3.BACK],[-90.0,"W",Vector3.LEFT]]:
		shell.view.place_facing(scope,{"version":1,"yaw":pair[0],"pitch":0.0}); await frames(2)
		var look: Dictionary = shell.view.hud_projection(scope)
		check("cardinal "+pair[1],pair[1],look.cardinal)
		check("actual camera cardinal basis "+pair[1],true,(-shell.view_camera.global_basis.z).is_equal_approx(pair[2]))
		check("cue aim is displayed viewport centre "+pair[1],true,hud.canvas.geometry.crosshair.get_center().is_equal_approx(view.world_center()))
		check("cue has a valid camera mapping "+pair[1],true,hud.canvas.model.aim_valid)
	shell.view.place_facing(scope,{"version":1,"yaw":0.0,"pitch":0.0})
	await present_frames()
	var look := InputEventMouseMotion.new(); look.relative = Vector2(40,0); look.position = view.world_center()
	host.get_viewport().push_input(look); await present_frames()
	check("ordinary mouse looking updates compass",true,hud.canvas.model.heading > 0.1)
	shell.view.place_facing(scope,{"version":1,"yaw":0.0,"pitch":0.0})
	var count: int = hud.submitted
	await press(KEY_3)
	check("stock Info changes owner","info",core.interactions.mode)
	check("stock Info changes icon","info",hud.canvas.model.mode)
	check("one committed mode notice",count+1,hud.submitted)
	await press(KEY_3); shell.render(); await frames(2)
	check("same mode and redraw do not notify",count+1,hud.submitted)
	await press(KEY_BRACKETRIGHT); check("forward cycle stock","talk",core.interactions.mode)
	await press(KEY_BRACKETLEFT); check("reverse cycle stock","info",core.interactions.mode)
	var bindings: RefCounted = host.controller.controls
	bindings.begin()
	check("remap direct mode stages",true,bindings.propose("talk_mode","keyboard",0,{"kind":"key","code":KEY_F6}).ok)
	check("remap applies through input owner",true,bindings.apply().ok)
	await press(KEY_F6); check("remapped mode reaches HUD","talk",hud.canvas.model.mode)
	bindings.begin(); bindings.reset_action("talk_mode"); bindings.apply()
	# Observe a real Jump -> CHAR fatigue change through ordinary input.
	var fatigue: int = core.actors.vital_projection(scope,core.player_actor).current.fatigue
	await press(KEY_SPACE); await frames(40)
	check("real jump changes projected reserve",true,core.actors.vital_projection(scope,core.player_actor).current.fatigue < fatigue)
	if DisplayServer.get_name() != "headless": await capture(host,"hud-mode-notice")
	await native_details_checks()
	var hidden: int = core.gates.acquire("hud-check",scope,["hud"])
	await frames(2); check("independent hide suppresses cues",false,hud.is_visible_in_tree())
	core.gates.hud_preference = false; core.gates.release(hidden,"hud-check"); await frames(2)
	check("release hide preserves player preference",false,hud.is_visible_in_tree())
	core.gates.hud_preference = true; await frames(2)
	check("reveal reconstructs current mode","talk",hud.canvas.model.mode)
	# No waiting on a gameplay clock. Use the real presenter with a short finite
	# policy, then let engine real time expire while simulation and HUD are held.
	hud.notices.current.clear(); hud.notices.queued.clear()
	var saved_policy: Dictionary = hud.notices.policy.duplicate(true)
	hud.notices.policy.duration = 0.1; hud.notices.policy.scroll_seconds = 0.1; hud.notices.policy.queued_seconds = 0.2
	hud.notify(scope,{"key":"combat.hand","context":"pause","text":"Short UI timing probe"})
	var hold: int = core.gates.acquire("hud-expiry",scope,["simulation","hud"])
	var calendar: Dictionary = core.calendar.capture_payload()
	await host.get_tree().create_timer(0.25,true,false,true).timeout
	check("real UI expires while paused and hidden",{},hud.notices.current)
	check("UI timing never advances calendar",calendar,core.calendar.capture_payload())
	core.gates.release(hold,"hud-expiry"); hud.notices.policy = saved_policy
	await frames(2); check("expired notices do not replay",{},hud.notices.current)
	await press(KEY_2)
	# Sample the live composed path repeatedly without competing preparation.
	var art: RefCounted = host.controller.providers.hud_art
	var decodes: int = art.measurements.baseline_decodes
	var nodes: int = hud.get_child_count()
	var rebuilds: int = shell.vitals_view.effect_rebuilds
	var started := Time.get_ticks_usec()
	for i in 1000: hud._process(0.0)
	observations.steady_hud_1000_usec = Time.get_ticks_usec()-started
	measure_presenters()
	observations.full_composition_registry_timings = host.controller.providers.definitions.timings.duplicate(true)
	check("steady HUD never decodes art again",decodes,art.measurements.baseline_decodes)
	check("steady HUD never reconstructs nodes",nodes,hud.get_child_count())
	check("steady HUD never rebuilds effect details",rebuilds,shell.vitals_view.effect_rebuilds)
	# Real committed weapon hand feedback uses the same routine presenter.
	hud.notices.current.clear(); hud.notices.queued.clear()
	await press(KEY_Z)
	var notice_count: int = hud.submitted
	await press(KEY_F11)
	check("missing quicksave is brief and nonblocking",[true,true,"session.quick_blocked"],[shell.windows.top().is_empty(),core.gates.gameplay_input(),hud.notices.announcement.get("key")])
	check("one notice for the rejected shortcut",notice_count+1,hud.submitted)
	check("real hand request emits one routine outcome","combat.hand",hud.notices.current.get("key"))
	check("hand notice reflects committed owner",true,hud.notices.current.get("text","").contains(core.player_combat.projection().hand))
	if DisplayServer.get_name() != "headless": await capture(host,"hud-hand-notice")
	await press(KEY_Z)

func native_details_checks() -> void:
	await open_exact_vitals()
	check("stock Labeled action opens exact values","vitals_details",shell.windows.top().get("window"))
	check("exact health label accessible",true,shell.vitals_view._details.get_child(0).text.contains("/"))
	check("details remain display resolution",true,shell.vitals_view._details_scroll.get_viewport() == host.get_viewport())
	var before_mode: String = core.interactions.mode
	await press(KEY_1); check("covered mode input rejected",before_mode,core.interactions.mode)
	if DisplayServer.get_name() != "headless": await capture(host,"hud-details")
	await press(KEY_ESCAPE); await frames(3)
	check("Back closes details",true,shell.windows.top().is_empty())
	restore_game_cursor()

func open_settings() -> void:
	if shell.windows.top().is_empty(): shell.pause()
	if shell.windows.top().get("window") == "pause": shell.render(); select_control("Settings")
	shell.render(); await frames(2)
func setting_toggle(name_: String, value: bool) -> void:
	await open_settings()
	var control := host.panel.find_child("View"+name_,true,false) as CheckButton
	check("actual stock toggle "+name_,true,is_instance_valid(control))
	if control != null: control.button_pressed = value; control.toggled.emit(value)
	await frames(2)
func setting_choice(name_: String, index: int) -> void:
	await open_settings()
	var control := host.panel.find_child("View"+name_,true,false) as OptionButton
	check("actual stock choice "+name_,true,is_instance_valid(control))
	if control != null: control.select(index); control.item_selected.emit(index)
	await frames(2)
func resume() -> void:
	while not shell.windows.top().is_empty(): shell.windows.close(shell.windows.top().id,true)
	shell.render(); await frames(4)
	await present_frames()

func settings_checks() -> void:
	var view: Node = host.controller.providers.view_composition
	await setting_toggle("Crosshair",false)
	check("crosshair accepted independently",false,view.configuration.crosshair)
	check("compass remains enabled",true,view.configuration.compass)
	await setting_toggle("Compass",false); check("compass accepts own preference",false,view.configuration.compass)
	await setting_toggle("Crosshair",true); await setting_toggle("Compass",true)
	await setting_choice("HudStyle",1); await resume()
	check("explicit labeled choice uses existing view",true,shell.vitals_view._hud_scroll.is_visible_in_tree())
	if DisplayServer.get_name() != "headless": await capture(host,"hud-labeled")
	await setting_choice("HudStyle",0); await resume()
	check("Minimal reapplies through stock handler",false,shell.vitals_view._hud_scroll.is_visible_in_tree())
	check("invalid style rejected",false,view.select("hud_style","fake").ok)
	check("invalid visibility type rejected",false,view.select("crosshair","yes").ok)
	host.controller.storage.adapter.faults.settings_publish = true
	await setting_toggle("Compass",false)
	check("failed save keeps live cue choice",false,view.configuration.compass)
	check("failed save separately reports unsaved application",true,host.controller.settings.accepted.encode_to_text() != host.controller.settings.persisted.encode_to_text() and shell.message.contains("not saved"))
	host.controller.storage.adapter.faults.clear()
	check("settings retry saves accepted choice",true,host.controller.settings.save_accepted().ok)
	await setting_toggle("Compass",true)
	await sampled_details_checks()

func sampled_details_checks() -> void:
	var view: Node = host.controller.providers.view_composition
	# Representative changed geometry: 4:3 retro framing, enlarged sampled HUD,
	# then narrow resized dock. This is not a configuration matrix.
	view.select("resolution","retro-320"); view.select("ui_scale",1.5); view.select("hud_pixelated",true)
	await resume(); await frames(4)
	check("sampled passive HUD uses own target",true,shell.gameplay_hud._viewport != null and shell.gameplay_hud._viewport.gui_disable_input)
	check("sampled aim remains displayed centre",true,shell.gameplay_hud.canvas.geometry.crosshair.get_center().is_equal_approx(view.world_center()))
	check("first person remains below HUD",true,shell.first_person_visuals.get_viewport() == view.processed and shell.gameplay_hud.z_index < 30)
	if DisplayServer.get_name() != "headless": await capture(host,"hud-enlarged-sampled")
	var window := host.get_window(); var original: Vector2i = window.size
	window.size = Vector2i(800,600); view.select("hud_layout","docked"); await frames(8)
	check("dock world centre aligns cue",true,shell.gameplay_hud.canvas.geometry.crosshair.get_center().is_equal_approx(view.world_center()))
	check("docked compass stays in dock",true,view.geometry.hud.encloses(shell.gameplay_hud.canvas.geometry.compass))
	check("dock rejects world input",false,view.world_point(view.geometry.hud.get_center()).ok)
	if DisplayServer.get_name() != "headless": await capture(host,"hud-resized-docked")
	if stage in ["updates","details"]:
		view.select("hud_style","labeled")
		await present_frames(6)
		var ui: Control = shell.vitals_view
		ui._hud_scroll.scroll_vertical = 80
		await present_frames(3)
		observations.dock = [ui.get_global_rect(),ui._hud_scroll.scroll_vertical,ui._hud_viewport.size_2d_override,ui._status.get_global_rect()]
		if DisplayServer.get_name() != "headless": await capture(host,"hud-dock-labeled")
		if DisplayServer.get_name() != "headless": await sampled_input_checks(ui,view)
		view.select("hud_style","minimal")
		await present_frames()
	await open_exact_vitals()
	check("Minimal disables sampled pointer on style change",true,shell.vitals_view._hud_viewport.gui_disable_input)
	check("sampled Labeled control opens native details","vitals_details",shell.windows.top().get("window"))
	if DisplayServer.get_name() != "headless":
		shell.render(); await present_frames()
		var close := button("Close details")
		check("displayed close control exists",true,is_instance_valid(close))
		if close != null:
			host.panel.get_parent().ensure_control_visible(close); await present_frames()
			var serial: int = core.interactions._serial
			var point := close.get_global_rect().get_center()
			var mouse_motion := InputEventMouseMotion.new(); mouse_motion.position = point; mouse_motion.global_position = point
			host.get_viewport().push_input(mouse_motion,true)
			for down in [true,false]:
				var event := InputEventMouseButton.new(); event.button_index = MOUSE_BUTTON_LEFT; event.pressed = down; event.position = point; event.global_position = point
				host.get_viewport().push_input(event,true); await present_frames(1)
			await frames(3)
			check("actual pointer hits displayed native Close",true,shell.windows.top().is_empty())
			check("details close cannot activate world behind it",serial,core.interactions._serial)
			check("details close cannot attack",true,core.player_combat._active.is_empty())
	else: await press(KEY_ESCAPE)
	restore_game_cursor()
	await resume()
	window.size = original; view.select("hud_layout","overlay"); view.select("resolution","off"); view.select("ui_scale",1.0); view.select("hud_pixelated",false)
	await frames(6)
	check("composition choices do not generate notices",true,shell.gameplay_hud.notices.queued.size() <= int(shell.gameplay_hud.profile.notices.capacity))
	# Cursor cue comes from the very same point consumed by owner targeting.
	check("cursor mode restored before aim check",false,shell.view.cursor_mode)
	check("cursor toggled for aiming",true,shell.view.toggle())
	await present_frames()
	var motion := InputEventMouseMotion.new(); motion.position = view.geometry.frame.position+view.geometry.frame.size*Vector2(0.4,0.35)
	host.get_viewport().push_input(motion,true)
	# HUD geometry updates in _process. Multiple physics ticks can precede one paint.
	await present_frames()
	observations.cursor_aim = [shell.view.cursor_mode,shell.view.cursor,shell.gameplay_hud.canvas.geometry.crosshair.get_center()]
	check("cursor aim cue follows actual view cursor",true,shell.gameplay_hud.canvas.geometry.crosshair.get_center().is_equal_approx(shell.view.cursor))
	shell.view.toggle(); await frames(3)

func sampled_input_checks(ui: Control, view: Node) -> void:
	var scroll: int = ui._hud_scroll.scroll_vertical
	check("enlarged dock scrolls",true,scroll > 0)
	check("sampled text keeps glyph floor",true,18*ui._ui_scale/ui.hud_effective_shrink >= 8)
	ui._status.grab_focus()
	check("sampled focus admitted",true,ui._status.has_focus())
	var events := [0]
	var moved := func(): events[0] += 1
	ui.item_rect_changed.connect(moved)
	ui._status.focus_exited.connect(moved)
	for i in 20: ui.refresh()
	ui.item_rect_changed.disconnect(moved)
	ui._status.focus_exited.disconnect(moved)
	check("settled layout and focus are untouched",[0,scroll,false],[events[0],ui._hud_scroll.scroll_vertical,ui._layout_dirty])
	view.select("hud_pixelated",false)
	check("native focus survives reparent",true,ui._status.has_focus())
	view.select("hud_pixelated",true)
	check("sampled focus survives reparent",true,ui._status.has_focus())
	await present_frames(5)
	check("sampled scroll retained",scroll,ui._hud_scroll.scroll_vertical)
	var logical: Vector2 = ui._status.get_global_rect().get_center()
	var rect: Rect2 = ui._hud_container.get_global_rect()
	var point: Vector2 = rect.position+logical/Vector2(ui._hud_viewport.size_2d_override)*rect.size
	check("display point inside sampled bounds",true,rect.has_point(point))
	check("cursor available",true,shell.view.toggle())
	await present_frames()
	var serial: int = core.interactions._serial
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	host.get_viewport().push_input(motion,true)
	for down in [true,false]:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.pressed = down
		mouse.position = point
		mouse.global_position = point
		host.get_viewport().push_input(mouse,true)
	check("display hit opens focused native details immediately",true,ui._details_scroll.has_focus() and ui._details_scroll.is_visible_in_tree())
	await present_frames()
	check("sampled hit did not reach world",serial,core.interactions._serial)
	if shell.windows.top().get("window") == "vitals_details": await press(KEY_ESCAPE)
	check("Back from sampled details restores input",true,shell.windows.top().is_empty() and not ui._status.disabled)
	if shell.view.cursor_mode: shell.view.toggle()
	var base_height: float = ui._status.get_combined_minimum_size().y
	ui._status.add_theme_font_size_override("font_size",42)
	await present_frames(6)
	check("font invalidates layout with unchanged pools",true,ui._status.get_combined_minimum_size().y > base_height and not ui._layout_dirty)
	ui._status.remove_theme_font_size_override("font_size")
	await present_frames(5)

# Count calls in a synchronous test view without adding counters to normal frames.
class ObservedVitals extends "res://scripts/char/vitals_view.gd":
	var layouts := 0
	var inputs := 0
	func _apply_layout(area: Vector2) -> void:
		layouts += 1
		super._apply_layout(area)
	func _apply_input(blocked: bool) -> void:
		inputs += 1
		super._apply_input(blocked)

func count_applications() -> void:
	var ui := ObservedVitals.new()
	ui.core = core
	ui.windows = shell.windows
	host.add_child(ui)
	ui.minimal = true
	var bound := ui.bind(core.snapshot().session,core.player_actor)
	check("application probe bound to current CHAR",true,bound)
	if not bound:
		ui.free()
		return
	ui.refresh()
	var layout := ui.layouts
	var input := ui.inputs
	check("initial layout and input applied",true,layout > 0 and input > 0)
	for i in 1000: ui.refresh()
	observations.settled_applications = [ui.layouts-layout,ui.inputs-input]
	check("no redundant layout or input applications",[0,0],observations.settled_applications)
	ui.minimal = false
	check("late style applies current layout immediately",layout+1,ui.layouts)
	var layer: Dictionary = shell.windows.open("hud-probe",ui.scope)
	check("cover disables input immediately",true,layer.kind == "applied" and ui._status.disabled)
	if layer.kind == "applied":
		for i in 20: ui.refresh()
		shell.windows.close(layer.id)
		check("one application per input boundary",input+2,ui.inputs)
	ui.retire(ui.scope)
	ui.free()

func update_checks() -> void:
	var ui: Control = shell.vitals_view
	var hud: Control = shell.gameplay_hud
	var first: Dictionary = ui.projection()
	check("ordinary entry has a current owner model",true,first.has("vitals") and first.has("effects"))
	if not first.has("vitals") or not first.has("effects"): return
	ui.hide()
	ui.refresh()
	check("shell hide reconciles without a data change",true,ui.visible)
	var sibling := Control.new()
	host.add_child(sibling)
	ui.refresh()
	check("eligible HUD recovers sibling order",host.get_child_count()-1,ui.get_index())
	sibling.queue_free()
	observations.initial_effects = [first.effects_available,first.effects.groups.size(),ui.effect_rebuilds]
	var rebuilds: int = ui.effect_rebuilds
	var revision: int = ui._effects_revision
	var revisions := 0
	for i in 30:
		await present_frames(1)
		if revision != ui._effects_revision: revisions += 1
		revision = ui._effects_revision
	observations.real_effects = {"frames":30,"revision_changes":revisions,"rebuilds":ui.effect_rebuilds-rebuilds}
	var start := Time.get_ticks_usec()
	for i in 1000: ui.refresh()
	observations.vitals_1000_usec = Time.get_ticks_usec()-start
	measure_presenters()
	check("settled frames do not rebuild empty effects",0,ui.effect_rebuilds-rebuilds)
	check("layout remains settled",false,ui._layout_dirty)
	check("real owner projection after settled refresh",core.actors.presentation_projection(ui.scope,ui.actor),ui.projection().vitals)
	if stage == "settled":
		# Keep probes outside the historical 1,000-pair timing window.
		var packet: Dictionary = hud.canvas.model
		var queue: Array = hud.notices.queued
		check("settled stock HUD is drawing without notices",true,hud.visible and not packet.is_empty() and hud.notices.rows().is_empty())
		for i in 20:
			ui.refresh()
			hud._process(0.0)
		check("unchanged reserves reuse the same snapshot",true,is_same(packet.vital_layers,hud.vital_animation.projection()))
		check("no fresh empty queue or duplicate canvas submission",true,is_same(queue,hud.notices.queued) and is_same(packet,hud.canvas.model))
		check("idle HUD needs no skill labels",true,hud._skill_labels.is_empty())
		count_applications()
		return
	await press(KEY_SPACE)
	check("ordinary jump reduces fatigue",true,ui.projection().vitals.current.fatigue < first.vitals.current.fatigue)
	check("jump reaches both views",ui.projection().vitals.current,hud.canvas.model.vitals.current)
	check("immediate reserve trail",true,hud.canvas.model.vital_layers.fatigue.loss > hud.canvas.model.vital_layers.fatigue.fill)
	await frames(40)
	await press(KEY_3)
	if DisplayServer.get_name() != "headless": await capture(host,"hud-moving-mode")
	await settings_checks()
	await controlled_checks()

func measure_notice_burst() -> void:
	var hud: Control = shell.gameplay_hud
	check("clean notice stack",[],hud.notices.rows())
	check("no eager career preparation",true,hud._skill_labels.is_empty())
	if not result().ok: return
	var before: int = hud.submitted
	var start := Time.get_ticks_usec()
	for i in 12:
		shell.vitals_view.refresh()
		hud._process(0.0)
	observations.idle_12_usec = Time.get_ticks_usec()-start
	start = Time.get_ticks_usec()
	for i in 12:
		hud._language_pacified(hud.scope,"Imp","impish",i+1)
		shell.vitals_view.refresh()
		hud._process(0.0)
	observations.delivery_12_usec = Time.get_ticks_usec()-start
	observations.burst = [hud.submitted-before,hud.notices.queued.size(),hud.canvas.model.routine_rows.count("Pacified Imp using Impish skill.")]
	check("twelve distinct deliveries with bounded visible stack",[12,11,8],observations.burst)
	check("one set of published skill labels",[35,"Impish"],[hud._skill_labels.size(),hud._skill_labels.get("impish")])
	check("legacy line agrees with top of stack",hud.canvas.model.routine_rows.front(),hud.canvas.model.routine)
	check_career_reads()

class CareerProbe extends RefCounted:
	var ticket := 1
	var reads := 0
	var label := "Impish"
	var available := true
	func content_ticket() -> int: return ticket
	func query(domain: String, path: String, id: String) -> Dictionary:
		reads += 1
		if not available or [domain,path,id] != ["char.career","policy","stock"]: return {"ok":false}
		return {"ok":true,"record":{"value":{"skills":{"impish":{"label":label}}}}}

func check_career_reads() -> void:
	var hud := preload("res://scripts/ui/gameplay_hud.gd").new()
	var source := CareerProbe.new()
	for i in 12: hud._career_labels(source)
	check("one complete read per current publication",1,source.reads)
	source.ticket += 1
	source.label = "New label"
	source.available = false
	check("failed replacement leaves no old labels",{},hud._career_labels(source))
	source.available = true
	check("same ticket can recover after failure","New label",hud._career_labels(source).get("impish"))
	var other := CareerProbe.new()
	other.ticket = source.ticket
	check("equal ticket on another registry cannot borrow labels","Impish",hud._career_labels(other).get("impish"))
	other.ticket = -1
	check("unpublished source stays empty without a query",[{},1],[hud._career_labels(other),other.reads])
	hud.free()

func measure_presenters() -> void:
	var started := Time.get_ticks_usec()
	for i in 1000:
		shell.vitals_view.refresh()
		shell.gameplay_hud._process(0.0)
	observations.both_1000_usec = Time.get_ticks_usec()-started

func disclosure_changes(provider: RefCounted) -> void:
	var ui: Control = shell.vitals_view
	var hud: Control = shell.gameplay_hud
	var first: Button = ui._effects.get_child(0)
	var exact: Label = ui._details.get_child(5)
	var rebuilds: int = ui.effect_rebuilds
	var reads: int = provider.snapshots
	var icon: Texture2D = first.icon
	check("warned art has only the warning",true,icon != null and first.text.begins_with("! ") and not first.text.contains("◆") and first.tooltip_text == provider.groups[11].label)
	for key in ["spellbook:69","spellbook:-1","spellbook:{\"pack\":\"absent\",\"icon\":\"missing\"}"]:
		var missing: Dictionary = ui._resolve_icon(key)
		check("missing art never remaps "+key,true,missing.passive==null and missing.labeled==null)
	var image_target: Dictionary = ui._resolve_icon("spellbook.icons")
	check("registered classic Image reaches both",true,image_target.passive != null and image_target.passive == image_target.labeled)
	var before_media: RefCounted = ui.media
	ui.media = BitmapFixture.new()
	for key in ["image","rgba"]:
		var pair: Dictionary = ui._resolve_icon(key)
		check("shared MEDIA "+key,true,pair.passive != null and pair.passive == pair.labeled and pair.labeled.get_image().get_pixel(0,0) == Color.RED)
	ui.media = before_media
	var model: Dictionary = ui.projection()
	model.effects.groups.clear()
	check("disclosure returned to callers is detached",12,ui.projection().effects.groups.size())
	ui._details_scroll.scroll_vertical = 96
	await present_frames(3)
	var scroll: int = ui._details_scroll.scroll_vertical
	check("open long details scrolls",true,scroll > 0)
	provider.revision += 1
	ui.refresh()
	hud._process(0.0)
	check("new revision validated once",reads+1,provider.snapshots)
	check("equal snapshot still publishes new metadata",provider.revision,ui.projection().effects.revision)
	check("equal snapshot retains compact and detail controls",true,ui._effects.get_child(0) == first and ui._details.get_child(5) == exact)
	check("equal snapshot retains icon and row preparation",true,first.icon == icon and ui.effect_rebuilds == rebuilds)
	await present_frames(3)
	check("settled disclosure preserves exact scroll",scroll,ui._details_scroll.scroll_vertical)
	provider.groups[0].components[0].lifetime = "1 second"
	provider.revision += 1
	ui.refresh()
	check("lifetime updates exact row in place",true,exact.text.contains("1 second") and ui._details.get_child(5) == exact)
	check("lifetime retains icon",true,first.icon == icon)
	provider.groups[11].components[0].effective = false
	provider.groups[11].components[0].suppressed = true
	provider.groups[0].components[0].warning = true
	provider.revision += 1
	ui.refresh()
	hud._process(0.0)
	check("warning wins on both surfaces this frame",true,first.text.contains("! Long disclosed effect label 0") and hud.canvas.model.effects[0].id == "hud-effect-00" and hud.canvas.model.effects[0].warning)
	check("reused fallback drops previous art and tooltip",true,first.icon == null and first.text.begins_with("◆ ! ") and first.tooltip_text == provider.groups[0].label)
	check("suppressed contribution never warns",true,ui._details.get_child(27).text.contains("suppressed") and not ui._details.get_child(27).text.contains("warning"))
	provider.groups.pop_front()
	provider.revision += 1
	ui.refresh()
	hud._process(0.0)
	check("expired group removed immediately",[11,26,"hud-effect-11",false],[hud.canvas.model.effect_total,ui._details.get_child_count(),hud.canvas.model.effects[0].id,hud.canvas.model.effects[0].warning])
	check("overflow counts only remaining eligible groups",maxi(0,11-ui._display_capacity),ui.projection().overflow)
	provider.groups[0].components[0].effective = 1
	provider.revision += 1
	ui.refresh()
	hud._process(0.0)
	check("invalid data clears all disclosed slots",true,not ui.projection().effects_available and hud.canvas.model.effect_total == 0 and ui._details.get_child(4).text.contains("unavailable"))
	provider.groups.clear()
	provider.revision += 1
	ui.refresh()
	check("valid empty removes unavailable label",true,ui.projection().effects_available and ui._details.get_child_count() == 4)

class BitmapFixture:
	extends RefCounted
	func resolve(key: String, _kind: String) -> Dictionary:
		var red := Image.create(2,2,false,Image.FORMAT_RGBA8)
		red.fill(Color.RED)
		if key == "image": return {"ok":true,"resource":{"image":red}}
		return {"ok":true,"resource":{"rgba":red.get_data(),"width":2,"height":2}}

func controlled_checks() -> void:
	# Only the disclosure provider is controlled. Keep the actual UI and session.
	# An isolated rendered launcher can begin in the background.
	shell.focus_changed(true)
	await present_frames()
	var previous: WeakRef = core._effects_binding
	var provider := preload("res://tests/controlled_disclosed_effects.gd").new()
	if stage in ["updates","boundaries"]:
		var ui: Control = shell.vitals_view
		provider.revision = -1
		core._effects_binding = weakref(provider)
		ui.refresh()
		check("missing provider is unavailable",false,ui.projection().effects_available)
		provider.revision = 0
		ui.refresh()
		check("valid empty provider is available",true,ui.projection().effects_available and ui._details.get_child_count() == 4)
		shell.pause()
		provider.revision = 1
	for i in 12:
		provider.groups.append({"id":"hud-effect-%02d" % i,"label":"Long disclosed effect label "+str(i),"icon":"","compact":true,"components":[{"id":"one","label":"Controlled contribution","lifetime":"Controlled unavailable MAGIC source","effective":true,"suppressed":false,"warning":i == 11}]})
	provider.groups[11].icon = "res://content/ui/hud/icon-grab.png"
	core._effects_binding = weakref(provider); await present_frames(4)
	check("controlled compact order populated",12,shell.vitals_view._order.size())
	if shell.vitals_view._order.size() != 12:
		core._effects_binding = previous
		return
	if stage in ["updates","boundaries"]:
		var ui: Control = shell.vitals_view
		check("buttons created under pause reject input",true,ui._status.disabled and ui._effects.get_child_count() > 0 and ui._effects.get_children().all(func(b: Button): return b.disabled))
		await resume()
		check("resume enables all compact buttons",true,ui._effects.get_children().all(func(b: Button): return not b.disabled))
	check("warned group gets compact priority","hud-effect-11",shell.vitals_view._order[0])
	check("hidden effect never enters count",12,shell.gameplay_hud.canvas.model.effect_total)
	check("Minimal preserves supported bundled effect icons",true,shell.gameplay_hud.canvas.model.effects[0].texture is Texture2D)
	check("effects projection cached by revision",2 if stage in ["updates","boundaries"] else 1,provider.snapshots)
	await frames(10); check("unchanged effects do not rebuild",2 if stage in ["updates","boundaries"] else 1,provider.snapshots)
	await open_exact_vitals()
	check("disclosed overflow exact details reachable",true,shell.vitals_view._details.get_child_count() >= 28)
	var owner: Dictionary = core.actors.presentation_projection(core.snapshot().session,core.player_actor)
	var fatigue_text := String.num(float(owner.current.fatigue)/owner.fatigue_scale,6).trim_suffix(".0")
	check("fractional fatigue agrees with live CHAR",true,shell.vitals_view._details.get_child(1).text.contains("  "+fatigue_text+" /"))
	if DisplayServer.get_name() != "headless": await capture(host,"hud-effect-details")
	var packet: Dictionary = shell.gameplay_hud.canvas.model.duplicate(true)
	if stage in ["updates","boundaries"]:
		if shell.vitals_view._details.get_child_count() < 28 or shell.vitals_view._effects.get_child_count() == 0:
			core._effects_binding = previous
			return
		await disclosure_changes(provider)
	await press(KEY_ESCAPE)
	if stage == "details":
		var composition: Node = host.controller.providers.view_composition
		var original: Dictionary = host.controller.controls.effective()
		var remap := original.duplicate(true)
		remap.actions.vitals.keyboard[0] = {"kind":"key","code":KEY_U}
		check("remap overflow inspection",true,shell.action_input.configure(remap))
		for style in ["minimal","labeled"]:
			composition.select("hud_style",style)
			await present_frames()
			await press(KEY_U)
			check(style+" remap retains full list",true,shell.windows.top().get("window") == "vitals_details" and composition.configuration.hud_style == style and shell.vitals_view._details.get_child_count() >= 28)
			await press(KEY_ESCAPE)
		composition.select("hud_style","minimal")
		shell.action_input.configure(original)
		# Let the HUD apply Minimal before the detached-packet test freezes it.
		await present_frames()
		check("live Minimal restored",true,shell.vitals_view.minimal)
	# Hard-to-trigger zero capacity/breath view boundary: change only a detached
	# presentation packet while live HUD processing is paused, never CHAR state.
	var hud: Control = shell.gameplay_hud
	packet.vitals.maximum.magicka = 0; packet.vitals.current.magicka = 0
	packet.vitals.breath = {"reserve":0,"holding":true,"visible":true}
	packet.routine = "Controlled: empty magicka / breath / disclosed effects"
	packet.routine_rows = [packet.routine]; packet.routine_scroll = 0.0
	hud.set_process(false); hud.canvas.present(packet)
	if DisplayServer.get_name() != "headless": await capture(host,"hud-controlled-boundaries")
	check("zero capacity and breath render safely",true,hud.canvas.model.vitals.maximum.magicka == 0 and hud.canvas.model.vitals.breath.visible)
	hud.set_process(true); hud._last_packet.clear()
	if stage in ["updates","boundaries"]:
		# The read callback retires this binding before it can publish the result.
		var ui: Control = shell.vitals_view
		var scope: String = ui.scope
		var actor: String = ui.actor
		provider.revision += 1
		provider.on_snapshot = ui.retire.bind(scope)
		ui.refresh()
		check("retired callback cannot publish",true,ui.projection().is_empty() and ui._details.get_child_count() == 0 and ui.passive_effects.is_empty())
		core._effects_binding = previous
		check("rebind reconstructs live owner model",true,ui.bind(scope,actor))
	else:
		core._effects_binding = previous
		shell.vitals_view._effects_revision = -2
	await present_frames(4)
	check("controlled provider released",0,hud.canvas.model.effect_total)

func save_checks() -> void:
	var scope: String = core.snapshot().session
	await press(KEY_4)
	shell.view.place_facing(scope,{"version":1,"yaw":90.0,"pitch":0.0}); await frames(3)
	core.saves.terminal.connect(_record_save_terminal)
	var identity := await save_named("Minimal HUD continuation")
	core.saves.terminal.disconnect(_record_save_terminal)
	check("native save created",false,identity.is_empty())
	if identity.is_empty(): return
	write(sandbox.path_join("hud-native.json"),JSON.stringify({"identity":identity,"mode":"talk","heading":90.0}))
	await resume()
	var old: String = core.snapshot().session
	await load_slot(identity); await frames(4)
	check("native load binds a new scope",true,core.snapshot().ready and core.snapshot().session != old and shell.gameplay_hud.scope == core.snapshot().session)
	if not core.snapshot().ready or core.snapshot().session == old: return
	check("fresh binding uses restored CHAR",core.actors.presentation_projection(core.snapshot().session,core.player_actor),shell.vitals_view.projection().vitals)
	check("load reconstructs current mode","talk",shell.gameplay_hud.canvas.model.mode)
	check("load reconstructs heading","E",shell.gameplay_hud.canvas.model.cardinal)
	check("only current load result retained","session.loaded",shell.gameplay_hud.notices.current.get("key"))
	check("old notices not replayed",0,shell.gameplay_hud.notices.queued.size())
	check("late old-scope callback rejected","stale",shell.gameplay_hud.notify(old,{"key":"late","context":"old","text":"late"}))
	if DisplayServer.get_name() != "headless": await capture(host,"hud-loaded")
	# Persist an explicit alternative and independent visibility for cold process.
	await setting_choice("HudStyle",1); await setting_toggle("Crosshair",false); await resume()

func reader_checks() -> void:
	var expected: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(sandbox.path_join("hud-native.json")))
	await load_slot(expected.identity); await frames(4)
	check("cold native HUD ready",true,core.snapshot().ready)
	if not core.snapshot().ready: return
	check("cold binding uses restored CHAR",core.actors.presentation_projection(core.snapshot().session,core.player_actor),shell.vitals_view.projection().vitals)
	var hud: Control = shell.gameplay_hud
	check("cold process preserves explicit style","labeled",host.controller.providers.view_composition.configuration.hud_style)
	check("cold process preserves independent cue choice",false,hud.canvas.model.crosshair)
	check("cold process rebuilds current mode",expected.mode,hud.canvas.model.mode)
	check("cold process rebuilds actual heading","E",hud.canvas.model.cardinal)
	check("cold load has no prior mode or interaction queue",0,hud.notices.queued.size())
	check("cold load has one fresh load result","session.loaded",hud.notices.current.get("key"))
	if DisplayServer.get_name() != "headless": await capture(host,"hud-cold-explicit-choice")

func install_mod(invalid: bool) -> void:
	var root: String = host.controller.mods.root
	var package := manifest("hud.fixture")
	package.content = ["hud.json"]; package.capabilities = ["data.hud-profiles-v1"]
	write(root.path_join("Mods/HUD/mod.json"),JSON.stringify(package))
	var profile: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/ui/hud.json")).entries[0].value
	profile.provider = "stock.minimal-hud-v1" if invalid else "hud.fixture"
	profile.targets.compass.offset = [-12,-8]
	profile.targets.crosshair.color = [0.2,1,1,1]
	profile.notices.duration = -1.0 if invalid else 1.25
	profile.notices.mode_template = "Mode selected: {mode}"
	write(root.path_join("Mods/HUD/hud.json"),JSON.stringify({"domain":"ui.hud","path":"profiles","operation":"patch","entries":[{"id":"minimal","value":profile}]}))
	var loose: Dictionary = profile.notices.duplicate(true); loose.capacity = 2; loose.duration = -1.0 if invalid else 1.5
	write(root.path_join("Overrides/hud-notices.json"),JSON.stringify({"domain":"ui.hud","path":"profiles","operation":"patch","entries":[{"id":"minimal","value":{"notices":loose}}]}))
	host.controller.mods.rescan()
	if not host.controller.mods.rows().any(func(r: Dictionary): return r.id == "hud.fixture" and r.enabled): host.controller.mods.edit("hud.fixture","toggle")
	if not invalid: check("whole HUD provider registration staged",true,host.controller.providers.stage_hud_view("hud.fixture","1.0.0",_factory.create).ok)

func mod_checks() -> void:
	var read: Dictionary = host.controller.providers.definitions.query("ui.hud","profiles","minimal")
	check("whole replacement constructed before menu and at bind",true,_factory.calls >= 2)
	var offset: Array = shell.gameplay_hud.canvas.model.profile.targets.compass.offset
	check("mod target placement reaches active renderer",Vector2(-12,-8),Vector2(offset[0],offset[1]))
	check("mod field attribution","hud.fixture",read.record.fields.targets.provider)
	check("captured loose policy overrides mod",1.5,float(shell.gameplay_hud.notices.policy.duration))
	check("loose policy attribution","@loose",read.record.fields.notices.provider)
	check("replacement exposes all stable editable targets",HudData.TARGETS,shell.gameplay_hud.canvas.capabilities().targets)
	# Change only metadata on a detached view input for one synchronous dispatch.
	var hud: Control = shell.gameplay_hud
	var ui: Control = shell.vitals_view
	var current: Dictionary = ui.projection().vitals
	ui._model.vitals = current.duplicate(true)
	ui._model.vitals.revision += 1
	hud._process(0.0)
	check("replacement receives metadata-only change",current.revision+1,hud.canvas.model.vitals.revision)
	hud.canvas.model.vitals.current.health = -1
	check("custom packet cannot mutate the view projection",current.current,ui.projection().vitals.current)
	ui.refresh()
	hud._process(0.0)
	check("next owner refresh restores actual custom packet",current,hud.canvas.model.vitals)
	var layer: Dictionary = shell.windows.open("rest",ui.scope)
	if layer.kind == "applied":
		hud._process(0.0)
		check("rest packet retains only vital cues",true,hud.canvas.model.vitals_only and not hud.canvas.model.compass and not hud.canvas.model.crosshair)
		shell.windows.close(layer.id)
		hud._process(0.0)
		check("world cues resume immediately",false,hud.canvas.model.vitals_only)
	else: check("controlled Rest window admitted","applied",layer.kind)
	var bad_factory := BadHudFactory.new()
	var registry := preload("res://scripts/ui/hud_views.gd").new()
	registry.stage("hud.fixture","1.0.0",bad_factory.create)
	check("replacement missing targets rejects before publication",false,registry.prepare(host.controller.mods).ok)
	check("bad replacement leaves installed view intact",true,is_instance_valid(shell.gameplay_hud.canvas))
	registry.dispose()
	await press(KEY_3)
	check("mod notice template reaches real mode outcome","Mode selected: Info",shell.gameplay_hud.notices.announcement.get("text"))
	var v := HudData.new()
	var bad: Dictionary = read.record.value.duplicate(true); bad.targets.crosshair.offset[0] = NAN
	check("nonfinite placement rejects",false,v.validate_record("minimal",bad).is_empty())
	bad = read.record.value.duplicate(true); bad.notices.capacity = 0
	check("invalid notice capacity rejects",false,v.validate_record("minimal",bad).is_empty())
	if DisplayServer.get_name() != "headless": await capture(host,"hud-mod-overrides")
