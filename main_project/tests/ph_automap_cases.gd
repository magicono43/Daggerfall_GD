extends "res://tests/ph_hud_cases.gd"
const Pointer = preload("res://tests/pointer_focus_cases.gd")
var through_cave := false
## Selectable small stages share ordinary PH setup, owner checks and stock input.
class FailedOpening:
	extends "res://scripts/ui/automap_view.gd"
	func open() -> Dictionary:
		var opened := super.open()
		return {"ok":false,"kind":"test_partial_open"} if opened.ok else opened

# Exercise the real child controls without taking over the user's OS input method.
class PasteEdit:
	extends TextEdit
	func _paste(caret_index: int) -> void:
		# Substitute only the clipboard contents, leaving Ctrl+V to TextEdit.
		insert_text_at_caret("À bientôt\n東",caret_index)

class ComposingView:
	extends "res://scripts/ui/automap_view.gd"
	var composing := false
	func _text_area(value: String, editable: bool) -> TextEdit:
		var area := super._text_area(value,editable)
		if editable: area.set_script(PasteEdit)
		return area
	func _composing() -> bool: return composing or super._composing()

class AutomapFactory:
	extends RefCounted
	var calls = 0
	var refuse := false
	var ime_fixture := false
	func create() -> Control:
		calls += 1
		if refuse: return FailedOpening.new()
		if ime_fixture: return ComposingView.new()
		return preload("res://scripts/ui/automap_view.gd").new()
var _map_factory = AutomapFactory.new()
var timing: RefCounted
var movement_focus := "automap-pillars" # Shared PH marker-only fixture.
func result() -> Dictionary:
	var r = super.result(); r.fixture = "ph-automap-v1"; return r
func run(h: Control, fixture: Dictionary) -> Dictionary:
	through_cave = fixture.get("through_cave",false)
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage
	_map_factory.ime_fixture = stage in ["mod","mod-preview"]
	if stage in ["mod","mod-preview","invalid","invalid-assets"]: install_automap_mod(stage == "invalid")
	if stage == "room":
		var mods: RefCounted = host.controller.mods
		preload("res://tests/ph_border_slopes.gd").install_markers(self,mods,{"pillars":[Vector3(13.8,12.8,-28.8),Vector3.FORWARD]})
		var saved: Dictionary = mods.save_profile()
		check("isolated pillar landing prepared",true,saved.ok)
		if not saved.ok: return result()
	var definitions: RefCounted = host.controller.providers.definitions
	var measure_art := stage in ["smoke","mod-preview","invalid-assets"]
	if measure_art: definitions.measure_reference_inputs = true
	var started = Time.get_ticks_usec(); host.controller.select_folder(fixture.classic_source)
	observations.prepare_usec = Time.get_ticks_usec()-started
	if measure_art:
		definitions.measure_reference_inputs = false
		var timing_art: Dictionary = definitions.timings.get("validators",{}).get("loc.automap",{})
		observations.art_validation = timing_art.duplicate(true)
		var counts: Dictionary = timing_art.get("supplied",{})
		# Registry invokes selectors only for domains present in the candidate.
		# Classic art comes from registered baselines, not media package rows.
		var expected := [4,2,2] if stage == "mod-preview" else [0,1,1]
		check("selected artwork requests, projected records and resources",expected,
			[counts.get("requested_targets"),counts.get("records"),counts.get("resources")])
	var negative: bool = stage in ["invalid","invalid-assets"]
	check("complete current composition publishes" if not negative else "invalid map contribution rejects before publication",not negative,host.controller.prepared_content.ok)
	if negative:
		check("invalid profile cannot enter menu",false,host.controller.menu_entered)
		observations.rejection = host.controller.prepared_content.duplicate(true)
		if stage == "invalid-assets": _repair_missing_art()
		else: check("rejects the invalid map range",true,str(observations.rejection).contains("range_m"))
		return result()
	if not host.controller.prepared_content.ok: observations.failure = host.controller.prepared_content; return result()
	host.controller.continue_to_menu("save" if stage in ["mod","mod-preview"] else "run"); host.render(); shell.synchronize_startup()
	if stage in ["reader","styles"]: await automap_reader(); await return_title(); return result()
	if stage == "bookshelf":
		var checkpoint_path: String = sandbox.path_join("automap-bookshelf-checkpoint.json")
		var checkpoint: bool = FileAccess.file_exists(checkpoint_path)
		var saved: Dictionary = preload("res://scripts/save/bounded_json.gd").new().decode(FileAccess.get_file_as_bytes(checkpoint_path if checkpoint else sandbox.path_join("automap-native.json"))).value
		await load_slot(saved if checkpoint else saved.identity)
		check("bookshelf continuation uses actual ordinary-route save",true,core.snapshot().ready)
		if core.snapshot().ready:
			var route = preload("res://tests/automap_ph_route.gd").new()
			if checkpoint: await route.bookshelf_at_door(self)
			else: await route.bookshelf_from_save(self)
		await return_title(); return result()
	start_scenario({"room":"border-0","panel":"survey-1"}.get(stage,"")); await wait_entry()
	# Unattended windows may start unfocused. Deliver normal focus return
	# before the counted scan intervals, leaving every other hold intact.
	if not fixture.get("interactive",false) and shell._focus_hold != 0: shell.focus_changed(true)
	await frames(35)
	check("review landing ready" if stage in ["room","panel"] else "ordinary PH entry ready",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.entry = core.snapshot(); return result()
	var owner: RefCounted = core.automap
	var setup: Dictionary = owner.ensure(); check("real map index ready",true,setup.ok)
	if not setup.ok: observations.failure = setup; return result()
	observations.index = owner.measurements.duplicate(true); observations.geometry = shell.dungeon_assembly.measurements.duplicate(true); observations.preparation = host.controller.providers.preparation_timings.duplicate(true)
	check("five placed sources have an independent segment index",365,owner._index.sources.size())
	check("closed map earns ordinary discovery",true,owner.memory.current().discovery.size() > 0)
	if owner.memory.current().discovery.is_empty():
		observations.scan_setup = {"state":core.snapshot(),"holds":core.gates._holds.duplicate(true),"ground":shell.ground.reason,"intervals":shell.ground._sequence,"simulation":core.gates.simulation(),"view":shell.view.automap_context(core.snapshot().session),"elapsed":owner._elapsed,"window":shell.windows.top()}
		await return_title()
		return result()
	if stage in ["room","panel"]:
		await automap_exploration()
		if core.snapshot().ready: await return_title()
		return result()
	if stage == "cave":
		check("closed map has no live rendering viewport",true,shell.automap_view._viewport == null)
		check("stock discovery uses the prepared scan",true,owner.measurements.get("prepared_queries",false))
	var before: Dictionary = owner.memory.state.duplicate(true)
	if fixture.get("capture_performance",false):
		timing = preload("res://tests/automap_timing.gd").new()
		observations.timing = timing.samples
	started = Time.get_ticks_usec()
	if timing != null: await timing.open(self,"first")
	else: await press(KEY_V)
	observations.open_usec = Time.get_ticks_usec()-started
	check("normal remappable action opens automap","automap",shell.windows.top().get("window"))
	if shell.windows.top().get("window") != "automap": observations.message = shell.message; return result()
	var map: Control = shell.automap_view
	check("map texture cannot enlarge the logical map panel",Vector2(318,169),map._map.size)
	check("stock map holds simulation",false,core.gates.simulation())
	check("opening grants no disclosure or visit",before,owner.memory.state)
	check("render projection omits hidden geometry",owner.memory.current().discovery.size(),map.model.entries.size())
	check("map-only world is isolated",true,map._viewport.own_world_3d and map._viewport.find_world_3d() != host.get_viewport().find_world_3d())
	check("map scene has no gameplay collision",0,map._world.find_children("*","CollisionObject3D",true,false).size())
	preload("res://tests/automap_micro_cases.gd").opening(self)
	if stage not in ["mod","mod-preview"]:
		check("dungeon opens in Transparent 3D",[false,2],[map.top_view,map.mode])
		check("fresh camera looks north at gameplay eye",true,map.camera.position.is_equal_approx(map.model.eye+Vector3(0,8,20)) and is_equal_approx(map.camera.fov,45.0))
		check("fresh slice follows the gameplay eye",true,is_equal_approx(map.slice_y,map.model.eye.y+0.2))
		check("no extra stock buttons or focus targets",map.Profile.CONTROLS.filter(func(id): return id not in map.Profile.OPTIONAL_CONTROLS),map.buttons.keys())
	if DisplayServer.get_name() != "headless": await capture(host,"automap-opening")
	if timing != null:
		await timing.sample(self,"opening")
		await timing.reopen(self)
		check("timed viewing and reopening preserve discovery",before,owner.memory.state)
		if not map.active(): return result()
	if fixture.get("interactive",false):
		while is_instance_valid(host): await host.get_tree().process_frame
	if stage in ["controls","mod"]: await automap_controls()
	if stage == "markers": _marker_samples(map)
	if stage == "reopen":
		var expected_scale: Vector2 = map._canvas.scale
		for i in 3:
			write(sandbox.path_join("progress.json"),JSON.stringify({"phase":"reopen-close","index":i}))
			map.close(); await frames(10)
			write(sandbox.path_join("progress.json"),JSON.stringify({"phase":"reopen-open","index":i}))
			await press(KEY_V); await frames(10)
			check("plain renderer reopen "+str(i),true,map.active())
			check("full close reapplies fit scale "+str(i),true,map._canvas.scale.is_equal_approx(expected_scale))
	if stage == "modes":
		var window: Window = host.get_window()
		if DisplayServer.get_name() != "headless":
			window.size = Vector2i(1276,800)
			await present_frames(5)
			await capture(host,"automap-reference-scale")
		for i in 3:
			write(sandbox.path_join("progress.json"),JSON.stringify({"phase":"mode","index":i}))
			map.mode = i; map.update_materials(); await frames(8)
			preload("res://tests/automap_surface_cases.gd").mode(self,i)
			if DisplayServer.get_name() != "headless": await capture(host,"automap-mode-"+str(i))
		map.command("grid")
		await present_frames()
		if DisplayServer.get_name() != "headless": await capture(host,"automap-top")
		map.command("grid")
		for i in 23: map._zoom(-map.profile.navigation.wheel_step); map.update_camera()
		await present_frames()
		if DisplayServer.get_name() != "headless": await capture(host,"automap-near")
		map.command("slice_up",false,0.18)
		await present_frames()
		if DisplayServer.get_name() != "headless": await capture(host,"automap-raised")
		map.command("background_black")
		map.command("slice_down",false,0.18)
		await present_frames()
		if DisplayServer.get_name() != "headless": await capture(host,"automap-black")
		map.close()
		await present_frames(5)
		await press(KEY_V)
		check("actual renderer reopens after all modes and backgrounds",true,map.active() and map.mode == 2 and not map.top_view and not map._background.visible)
		map.recenter()
	if stage == "child-reopen":
		map.selected = selected_disclosed(); map.edit_selection(); map._editor.text = "Renderer child test"; map.submit_note(); await frames(5)
		write(sandbox.path_join("progress.json"),JSON.stringify({"phase":"child-reopen"}))
		map.close(); await frames(10); await press(KEY_V); await frames(10)
		check("note editor return and renderer reopen",true,map.active())
	if stage in ["mod","mod-preview"]: await automap_mod_checks()
	if stage == "writer": await automap_writer()
	if stage in ["cave","live-door","exploration"]: map.close(); await automap_exploration()
	if stage == "incompatible": await incompatible_checks()
	if shell.automap_view.active(): shell.automap_view.close()
	await return_title()
	check("retirement releases map geometry and callbacks",true,core.automap._index == null and shell.automap_view.layer.is_empty() and shell.automap_view._visit_camera.is_empty())
	return result()
func selected_disclosed() -> Dictionary:
	var map: Control = shell.automap_view
	for e: Dictionary in map.model.entries:
		var p: PackedVector3Array = e.points; var point: Vector3 = e.transform*((p[0]+p[1]+p[2])/3)
		if point.y > map.slice_y: continue
		return {"segment":e.id,"compatibility":e.compatibility,"anchor":(p[0]+p[1]+p[2])/3,"position":point}
	return {}
func automap_controls() -> void:
	var map: Control = shell.automap_view; var owner: RefCounted = core.automap
	var facts: Dictionary = owner.memory.state.duplicate(true); var pose: Dictionary = shell.placement.ground_context(core.snapshot().session)
	var facing: Vector2 = shell.view.facing
	var random_state: Dictionary = core.randomness.snapshot().sources.duplicate(true)
	write(sandbox.path_join("progress.json"),JSON.stringify({"phase":"keyboard-pointer"}))
	if stage == "controls":
		await preload("res://tests/automap_controls_cases.gd").new().run(self)
		if not map.active(): return
		map.recenter()
		map._map.grab_focus()
	var micro_id: int = map._overlay.micromap.texture.get_instance_id()
	var before_yaw: float = map.yaw
	await map_chord(map.profile.keys.rotate_right,5)
	preload("res://tests/automap_micro_cases.gd").stable(self,micro_id,"rotation")
	check("actual stock keyboard handler rotates map",true,map.yaw != before_yaw)
	var before_center: Vector3 = map.center; var before_pivot: Vector3 = map.pivot
	await map_mouse_button(map.buttons.forward,MOUSE_BUTTON_RIGHT,5)
	check("actual right-hold moves only the rotation pivot",true,map.center.is_equal_approx(before_center) and not map.pivot.is_equal_approx(before_pivot))
	map.recenter()
	write(sandbox.path_join("progress.json"),JSON.stringify({"phase":"modes"}))
	for render_mode in 3:
		map.mode = render_mode; map.update_materials(); map.command("grid"); map.command("rotate_right",false,0.4); map.command("forward",false,0.3); map.command("zoom_in",false,0.2); map.command("slice_up",false,0.1)
		await present_frames(2)
	check("map navigation grants no knowledge",facts,owner.memory.state)
	check("map navigation draws no gameplay RNG",random_state,core.randomness.snapshot().sources)
	check("map navigation does not move player",pose.position,shell.placement.ground_context(core.snapshot().session).position)
	check("map navigation cannot turn gameplay look",facing,shell.view.facing)
	map.recenter(); map.selected = selected_disclosed()
	check("note fixture has disclosed geometry",false,map.selected.is_empty())
	if map.selected.is_empty(): return
	map.command("forward",false,0.1); map.command("rotate_left",false,0.1)
	var camera_state = [map.center,map.pivot,map.distance,map.yaw,map.pitch,map.slice_y,map.selected.duplicate(true)]
	map.edit_selection(); check("note editor is a child layer","automap-child",shell.windows.top().get("window"))
	write(sandbox.path_join("progress.json"),JSON.stringify({"phase":"note-child"}))
	if not is_instance_valid(map._editor): return
	var inline: bool = stage == "controls"
	check("stock prompt or published button row",0 if inline else 2,map._child_buttons.size())
	map._editor.text = "   "
	observations.note_window_focused = map.get_window().has_focus()
	if inline: await press(KEY_ENTER)
	else: map.submit_note()
	check("LOC rejection preserves the draft, focus and explanation",true,is_instance_valid(map._editor) and map._editor.text == "   " and not map._notice.text.is_empty() and map._editor.has_focus())
	if not is_instance_valid(map._editor): return
	map._editor.clear()
	map._editor.insert_text_at_caret("À".repeat(int(map.profile.notes.max_chars)+1))
	if inline: await press(KEY_KP_ENTER)
	else: map._child_buttons[0].pressed.emit()
	check("oversize insertion remains editable",true,is_instance_valid(map._editor) and map._editor.has_focus() and map._editor.text.length()==int(map.profile.notes.max_chars)+1)
	if not is_instance_valid(map._editor): return
	await present_frames()
	if stage=="controls":
		var bounds: Control = map._notice.get_parent()
		observations.long_editor = [map._popup.get_rect(),map._editor.get_rect(),map._editor.scroll_vertical,map._editor.get_total_visible_line_count(),bounds.get_rect(),map._notice.get_rect()]
		check("long rejection wraps, scrolls and keeps readable notice within panel",true,map._editor.scroll_vertical>0 and map._notice.is_visible_in_tree() and map._notice.size.y>=7 and bounds.size.y>=map._notice.size.y and bounds.get_rect().end.y<=map._popup.size.y-16)
		if DisplayServer.get_name() != "headless": await capture(host,"automap-long-rejection")
	map._editor.text = "Stairs and the way back"
	map._editor.set_caret_column(map._editor.text.length())
	if inline: await map_chord(KEY_ENTER | KEY_MASK_SHIFT,1)
	else: await press(KEY_ENTER)
	check("Shift+Enter or legacy Enter adds a line without saving",true,is_instance_valid(map._editor) and map._editor.text.contains("\n") and owner.memory.current().notes.is_empty())
	if not is_instance_valid(map._editor): return
	map._editor.insert_text_at_caret("Through the cave door")
	var draft: String = map._editor.text
	if inline:
		await press(KEY_TAB)
		await map_chord(KEY_TAB | KEY_MASK_SHIFT,1)
	check("Save and Cancel fit their panel",true,map._child_buttons.size()==2 and map._child_buttons.all(func(b): return Rect2(Vector2.ZERO,map._popup.size).encloses(b.get_rect())))
	var stale_button: Button = map._child_buttons[0]
	if DisplayServer.get_name() != "headless": await capture(host,"automap-note")
	if inline: key(KEY_ENTER,true)
	else: map._child_buttons[0].pressed.emit()
	check("submission preserves both lines",draft,owner.memory.current().notes.values()[0].text if not owner.memory.current().notes.is_empty() else "")
	map.edit_selection()
	if inline:
		var held := InputEventKey.new()
		held.physical_keycode = KEY_ENTER
		held.keycode = KEY_ENTER
		held.pressed = true
		held.echo = true
		host.get_viewport().push_input(held)
		check("held Return cannot submit or edit the next draft",true,is_instance_valid(map._editor) and map._editor.text.is_empty())
		key(KEY_ENTER,false)
	map._editor.text = "not for the previous button"
	stale_button.pressed.emit()
	check("a stale Save callback cannot commit the next draft",true,is_instance_valid(map._editor) and owner.memory.current().notes.size()==1)
	if inline: await press(KEY_ESCAPE)
	else: map._child_buttons[1].pressed.emit()
	await present_frames()
	check("return preserves camera and selection",camera_state,[map.center,map.pivot,map.distance,map.yaw,map.pitch,map.slice_y,map.selected])
	check("note is committed through LOC",1,owner.memory.current().notes.size())
	map.selected = selected_disclosed(); map.edit_selection(); map._editor.text = "discard this draft"; map.back()
	check("cancel discards transient draft",1,owner.memory.current().notes.size())
	if stage == "controls":
		# Detached presentation stress case. The installed localization and
		# loose style are exercised separately by the mod stage.
		var original: Dictionary = map.profile.text
		map.profile.text = original.merged({"you_note":"Note de voyage\n".repeat(7),"rejected":"Texte trop long\n".repeat(7)},true)
		map.edit_selection()
		map._editor.insert_text_at_caret("北\n".repeat(251))
		map.submit_note()
		await present_frames()
		var notice: Control = map._notice.get_parent()
		observations.tall_editor = [map._popup.get_rect(),map._editor.get_rect(),map._editor.get_line_height(),notice.get_rect()]
		check("tall fallback and scrollable translations fit together",true,map._canvas.get_global_rect().encloses(map._popup.get_global_rect()) and notice.get_rect().end.y<=map._popup.size.y-16 and map._editor.scroll_vertical>0 and map._editor.text.length()==502)
		if DisplayServer.get_name() != "headless": await capture(host,"automap-tall-note")
		map.back()
		map.profile.text = original
	var saved: Dictionary = owner.memory.current().notes.values()[0]
	map.selected = {"segment":saved.segment,"compatibility":saved.compatibility,"anchor":preload("res://scripts/save/native_context.gd").unpack(saved.anchor),"position":map._entries[saved.segment].transform*preload("res://scripts/save/native_context.gd").unpack(saved.anchor),"note":saved.id,"text":saved.text}
	map.edit_selection(); map._editor.text = "Remember the entrance stairs"
	var before_mode: int = map.mode
	if inline: await press(KEY_KP_ENTER)
	else: map.submit_note()
	await present_frames()
	check("edit commits once without parent Enter",true,map._child.is_empty() and map.mode==before_mode and owner.memory.current().notes[saved.id].text=="Remember the entrance stairs")
	check("edit keeps stable typed identity",[saved.id],owner.memory.current().notes.keys())
	map.selected = {}; map.archive(); check("text archive child opens",false,map._child.is_empty()); map.dismiss()
	map.help_popup()
	check("hover/control help is accessible as child",false,map._child.is_empty())
	if DisplayServer.get_name() != "headless": await capture(host,"automap-help")
	map.dismiss()
	var token = core.gates.acquire("automap-independent",core.snapshot().session,["simulation","input"])
	write(sandbox.path_join("progress.json"),JSON.stringify({"phase":"close-independent"}))
	var clicks: int = host.controller.providers.creation_art.click_submissions
	var retired: Button = map.buttons.grid
	var old_frame: WeakRef = weakref(map._frame)
	var previous_pose: Transform3D = map.camera.transform
	map.close(); check("map close preserves independent hold",false,core.gates.simulation()); core.gates.release(token,"automap-independent")
	retired.pressed.emit()
	shell.windows.no_ui_pause = true; await press(KEY_V)
	write(sandbox.path_join("progress.json"),JSON.stringify({"phase":"live-opened"}))
	map = shell.automap_view
	check("reopen drops old frame, cue, hold and callbacks",true,old_frame.get_ref()==null and map._map.has_focus() and not map.top_view and map._held.is_empty() and host.controller.providers.creation_art.click_submissions==clicks)
	check("live map owns UI input",true,map.active() and not core.gates.gameplay_input())
	if stage == "controls":
		check("panned 3D refocuses at the previous camera range",true,map.center.is_equal_approx(map.model.position) and map.camera.basis.is_equal_approx(previous_pose.basis) and is_equal_approx(map.distance,previous_pose.origin.distance_to(map.model.position)))
	check("no-UI-pause profile keeps simulation",true,core.gates.simulation())
	map.command("rotate_right",false,0.1); check("live orbit never becomes player look",facing,shell.view.facing)
	var angle: float = map.yaw
	map.close(); shell.windows.no_ui_pause = false; await press(KEY_V)
	write(sandbox.path_join("progress.json"),JSON.stringify({"phase":"fresh-opened"}))
	map = shell.automap_view
	if stage == "controls":
		check("reopen remembers yaw without selection",true,map.center.is_equal_approx(map.model.position) and map.yaw==angle and map.selected.is_empty())
		await preload("res://tests/automap_controls_cases.gd").new().reopen(self,map)
	else:
		check("opt-in full reset",true,map.center.is_equal_approx(map.model.eye) and is_zero_approx(map.yaw) and map.selected.is_empty() and map._visit_camera.is_empty())
	check("full reopen preserves viewport fitting",true,map._canvas.scale.x > 1.0 or host.get_viewport_rect().size.x <= 320)
	micro_id = map._overlay.micromap.texture.get_instance_id()
	var window: Window = host.get_window(); var original: Vector2i = window.size
	if DisplayServer.get_name() != "headless": window.size = Vector2i(1100,650); await frames(3); map.refresh()
	preload("res://tests/automap_micro_cases.gd").stable(self,micro_id,"resize")
	map.recenter()
	if DisplayServer.get_name() != "headless":
		map.selected = selected_disclosed()
		map.edit_selection()
		map._editor.text = "The stairs\nAbove the cave"
		await capture(host,"automap-note-resized")
		map.back()
	map.command("grid")
	map.mode = 0
	map.update_materials()
	var picked = false
	for e: Dictionary in map.model.entries:
		var p: PackedVector3Array = e.points; var at: Vector3 = e.transform*((p[0]+p[1]+p[2])/3)
		if at.y > map.slice_y or map.camera.is_position_behind(at): continue
		var point: Vector2 = map.screen_point(at)
		var hit: Dictionary = map.pick(point)
		if not hit.is_empty(): picked = true; break
	check("same camera transform supports map picking",true,picked)
	if DisplayServer.get_name() != "headless": await capture(host,"automap-controls"); window.size = original; await frames(3)
	check("current render materials have non-color prior support",true,map._materials.values().all(func(m): return m.shader.code.contains("map_prior") and m.shader.code.contains("FRAGCOORD")))
	await automap_controller_checks()
	map.close()
	var bindings: RefCounted = host.controller.controls
	bindings.begin(); check("ordinary Automap remap stages",true,bindings.propose("automap","keyboard",0,{"kind":"key","code":KEY_F6}).ok)
	check("ordinary Automap remap applies",true,bindings.apply().ok)
	await press(KEY_F6)
	map = shell.automap_view
	check("remapped action opens actual map",true,map.active())
	check("map shortcut conflicting with Automap has a visible Home fallback",true,map._controls.binding_text("background_black").to_lower()=="home")
	await press(KEY_HOME)
	check("effective fallback key selects black background",true,map._background.visible and map._background.color == Color.BLACK)
	key(KEY_F6,true)
	await frames(2)
	check("fresh close press is deferred until release",true,map.active())
	key(KEY_F6,false)
	await frames(2)
	check("remapped action closes actual map",true,not map.active())
	bindings.begin(); bindings.reset_action("automap"); bindings.apply(); await press(KEY_V)
func automap_controller_checks() -> void:
	var input: RefCounted = shell.action_input; var old: int = input.selected_controller
	input.connection_changed(88,true); input.select_controller(88)
	var map: Control = shell.automap_view
	map.selected.clear()
	if host.get_viewport().gui_get_focus_owner() in map.buttons.values(): await map_joy(JOY_BUTTON_X)
	await map_joy(JOY_BUTTON_X)
	check("controller can leave map for controls",true,host.get_viewport().gui_get_focus_owner() == map.buttons.grid)
	await Pointer.inspect(self,map.buttons.grid,"grid-controller",true,Color(map.profile.colors.ink))
	for i in map.buttons.size():
		if map.buttons.rotate_left.has_focus(): break
		await map_joy(JOY_BUTTON_DPAD_RIGHT)
	check("D-pad reaches rotate",true,map.buttons.rotate_left.has_focus())
	var yaw_before: float = map.yaw
	await map_joy(JOY_BUTTON_A)
	check("controller Confirm operates focused continuous control",true,map.yaw != yaw_before)
	for i in map.buttons.size():
		if map.buttons.up.has_focus(): break
		await map_joy(JOY_BUTTON_DPAD_RIGHT)
	check("D-pad reaches stairs",true,map.buttons.up.has_focus())
	var slice_before: float = map.slice_y
	await map_joy(JOY_BUTTON_LEFT_SHOULDER)
	check("controller shoulder operates secondary slice control",true,map.slice_y > slice_before)
	await map_joy(JOY_BUTTON_X)
	var distance_before: float = map.distance
	for value: float in [1.0,0.0]:
		var trigger = InputEventJoypadMotion.new(); trigger.device = 88; trigger.axis = JOY_AXIS_TRIGGER_RIGHT; trigger.axis_value = value; host.get_viewport().push_input(trigger); await present_frames(3)
	check("controller trigger zoom reaches map camera",true,map.distance < distance_before)
	await map_joy(JOY_BUTTON_RIGHT_SHOULDER)
	check("simulated controller cycles only disclosed geometry",true,not map.selected.is_empty() and map._entries.has(map.selected.segment))
	var count: int = core.automap.memory.current().notes.size()
	await map_joy(JOY_BUTTON_A)
	check("controller Confirm opens note on selected geometry",true,is_instance_valid(map._editor))
	if is_instance_valid(map._editor):
		if stage=="controls":
			await map_joy(JOY_BUTTON_A)
			check("direct Confirm rejects a blank inline draft without navigation",true,is_instance_valid(map._editor) and not map._notice.text.is_empty() and map._child_buttons.is_empty())
		map._editor.text = "Controller-authored note"
		await map_joy(JOY_BUTTON_DPAD_DOWN); await map_joy(JOY_BUTTON_DPAD_LEFT)
		var other := InputEventJoypadButton.new()
		other.device = 87
		other.button_index = JOY_BUTTON_A
		other.pressed = true
		host.get_viewport().push_input(other)
		other.pressed = false
		host.get_viewport().push_input(other)
		await frames(2)
		check("unselected controller cannot save",true,is_instance_valid(map._editor) and core.automap.memory.current().notes.size() == count)
		check("controller can reach explicit Save from text field",true,host.get_viewport().gui_get_focus_owner() == map._child_buttons[0])
		await map_joy(JOY_BUTTON_A)
		check("fresh controller Confirm commits one note",count+1,core.automap.memory.current().notes.size())
	var hold := InputEventJoypadMotion.new()
	hold.device = 88
	hold.axis = JOY_AXIS_TRIGGER_RIGHT
	hold.axis_value = 1.0
	host.get_viewport().push_input(hold)
	await frames(2)
	input.connection_changed(88,false)
	check("controller disconnect clears held camera commands",true,map._held.is_empty())
	input.select_controller(old)
	map.recenter()
func map_chord(chord: int, count: int) -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.physical_keycode = chord & KEY_CODE_MASK
		event.keycode = event.physical_keycode
		event.alt_pressed = (chord & KEY_MASK_ALT) != 0
		event.ctrl_pressed = (chord & KEY_MASK_CTRL) != 0
		event.shift_pressed = (chord & KEY_MASK_SHIFT) != 0
		event.pressed = down
		host.get_viewport().push_input(event)
		await present_frames(count if down else 1)

func map_joy(code: JoyButton) -> void:
	# Continuous controls advance in _process. Two physics ticks can occur
	# before the first presentation update, especially after a capture.
	for down in [true,false]:
		var event = InputEventJoypadButton.new(); event.device = 88; event.button_index = code; event.pressed = down
		host.get_viewport().push_input(event); await present_frames(2)
func map_mouse_button(button: Button, mouse: MouseButton, held_frames: int) -> void:
	var point: Vector2 = button.get_global_rect().get_center()
	var motion = InputEventMouseMotion.new(); motion.position = point; motion.global_position = point; host.get_viewport().push_input(motion,true); await present_frames(1)
	for down in [true,false]:
		var event = InputEventMouseButton.new(); event.button_index = mouse; event.pressed = down; event.position = point; event.global_position = point
		host.get_viewport().push_input(event,true); await present_frames(held_frames if down else 1)
func automap_writer() -> void:
	var map: Control = shell.automap_view
	map.selected = selected_disclosed(); check("native note setup has disclosed selection",false,map.selected.is_empty())
	if map.selected.is_empty(): return
	map.edit_selection(); map._editor.text = "Remember the entrance stairs"; map.submit_note(); map.close()
	check("ordinary close before native load retains visit only",true,not map._visit_camera.is_empty())
	# Fence before an eligible post-load scan, so this compares restored facts.
	core.saves.terminal.connect(_record_save_terminal)
	var expected: Dictionary = core.automap.memory.state.duplicate(true)
	var identity = await save_named("Dungeon automap knowledge")
	core.saves.terminal.disconnect(_record_save_terminal)
	check("actual native save committed",false,identity.is_empty())
	if identity.is_empty(): return
	write(sandbox.path_join("automap-native.json"),Bundle.json_bytes({"identity":identity,"state":expected}).get_string_from_utf8())
	await resume()
	var outgoing: String = core.snapshot().session
	await load_slot(identity)
	var hold = core.gates.acquire("automap-reader",core.snapshot().session,["simulation","input"])
	check("native load replaced scope",true,core.snapshot().ready and core.snapshot().session != outgoing)
	check("native replacement releases closed map camera",true,shell.automap_view._visit_camera.is_empty())
	check("load restores exact discovery/highlights/recency/notes",true,preload("res://scripts/data/actor_input_formats.gd").equal_input(expected,core.automap.memory.state))
	check("old-scope map callbacks rejected",false,core.automap.edit_note(outgoing,{"segment":"none","compatibility":"none","anchor":Vector3.ZERO},"stale").ok)
	core.gates.release(hold,"automap-reader")
func automap_reader() -> void:
	var expected: Dictionary = preload("res://scripts/save/bounded_json.gd").new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("automap-native.json"))).value
	var reader_hold = [0]
	var fence = func(_old: Dictionary, now: Dictionary, _reason: String):
		if now.ready and core.last_intent.get("mode") == "load" and reader_hold[0] == 0: reader_hold[0] = core.gates.acquire("automap-reader",now.session,["simulation","input"])
	core.state_changed.connect(fence)
	await load_slot(expected.identity)
	core.state_changed.disconnect(fence)
	var hold: int = reader_hold[0]
	check("native reader fences before first eligible exploration frame",true,hold != 0)
	check("separate-process stock native entry ready",true,core.snapshot().ready)
	check("cold native mechanism targets bind after interaction scope",true,not core.interactions._targets.is_empty() and core.interactions._targets.values().all(func(t): return t.session == core.snapshot().session))
	check("cold load preserves current map facts",true,preload("res://scripts/data/actor_input_formats.gd").equal_input(expected.state,core.automap.memory.state))
	if not preload("res://scripts/data/actor_input_formats.gd").equal_input(expected.state,core.automap.memory.state):
		write(sandbox.path_join("reader-actual.json"),JSON.stringify(core.automap.memory.state,"",true,true))
	var before: Dictionary = core.automap.memory.state.duplicate(true)
	var opened_started: int = Time.get_ticks_usec()
	var opened: Dictionary = shell.open_automap(); check("native map opens",true,opened.ok)
	observations.native_map_open = {"usec":Time.get_ticks_usec()-opened_started,"segments":shell.automap_view.model.get("entries",[]).size(),"render_nodes":shell.automap_view._world.find_children("*","MeshInstance3D",true,false).size() if is_instance_valid(shell.automap_view._world) else 0,"index":core.automap.measurements.duplicate(true)}
	check("load/open creates no visit or discovery",before,core.automap.memory.state)
	if stage == "styles": await prior_style_preview()
	if DisplayServer.get_name() != "headless": await capture(host,"automap-cold-native")
	if shell.automap_view.active(): shell.automap_view.close()
	core.gates.release(hold,"automap-reader")
func prior_style_preview() -> void:
	# Detached presentation fixture only: never manufacture a visit or alter LOC
	# knowledge. The saved ordinary-route projection is already fully disclosed.
	var map: Control = shell.automap_view
	map.set_process(false)
	var facts: Dictionary = core.automap.memory.state.duplicate(true)
	var original: Array = map.model.entries.duplicate(true)
	for e: Dictionary in map.model.entries:
		e.current = (e.id.hash() & 1) == 0
	map.rebuild_geometry(); map.recenter()
	await present_frames(4)
	check("controlled presentation includes prior and current geometry",true,map.model.entries.any(func(e): return e.current) and map.model.entries.any(func(e): return not e.current))
	check("style preview does not edit owner facts",true,facts == core.automap.memory.state)
	if DisplayServer.get_name() != "headless": await capture(host,"automap-prior-current-controlled")
	map.model.entries = original; map.rebuild_geometry(); map.set_process(true)
func automap_exploration() -> void:
	await preload("res://tests/automap_ph_route.gd").new().run(self)
func install_automap_mod(invalid: bool) -> void:
	var root: String = host.controller.mods.root; var package = manifest("automap.fixture")
	package.content = ["automap.json"]; package.capabilities = ["data.automap-profile-v1"]
	var directory := root.path_join("Mods/Automap")
	if stage in ["mod","mod-preview"]:
		package.content.append_array(["grid-export.json","grid-target.json"])
		package.capabilities.append("data.media-v1")
	write(directory.path_join("mod.json"),JSON.stringify(package))
	var p: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/ui/automap.json")).entries[0].value
	p.scan.range_m = -1 if invalid else 12; p.retention.cap = 7; p.colors.background = "192b36"; p.background = "solid"; p.labels.note = "My notes"; p.labels.exit = "Leave"; p.mode_labels.cutout = "Stone view"; p.keys.rotate_left = KEY_Z
	p.notes.max_chars = 96
	p.entrance_source = "arrival"
	p.micromap.entrance = "ee7733ff"
	p.text.teleporter_in = "portail (entrée)"
	p.text.teleporter_out = "portail (sortie)"
	p.colors.teleporter_in = "37ffd9"
	p.colors.teleporter_out = "22bff4"
	p.colors.connection = "33f1ac"
	p.optional_controls = ["mode","note","inspect","help"]
	p.navigation.mode = "cutout"
	p.navigation.fov = 49
	p.camera.distance_m = 19
	p.micromap.rect = [32,55,35,35]
	p.micromap.inner = "14d79aff"
	p.micromap.player = "55eeeeff"
	p.tooltip = {"delay_s":0.1,"ink":"eeaa33","background":"101039fa"}
	p.help.rotate_left = "Tourner ({rotate_left})"
	p.shortcut_labels.zoom_out = "Vue large"
	p.text.you_note = "Ma note pour retrouver la sortie du donjon"
	p.text.save = "Garder"
	p.text.cancel = "Retour"
	p.text.rejected = "Note de {limit} signes maximum."
	p.colors.camera_clear = "336688"
	if not invalid:
		p.view = "automap.fixture"; p.controls.grid = [8,145,27,19]
		check("trusted whole automap view stages through publication",true,host.controller.providers.stage_automap_view("automap.fixture","1.0.0",_map_factory.create).ok)
	if stage in ["mod","mod-preview"]:
		p.art.grid = "asset.automap.fixture.grid"
		p.note_editor = "buttons"
		p.help.note = "Garder pour enregistrer. Entrée ajoute une ligne."
		var raster := Image.create(54,38,false,Image.FORMAT_RGBA8)
		raster.fill(Color("205461"))
		for column in range(2,54,10): raster.fill_rect(Rect2i(column,0,2,38),Color("72cfbc"))
		for row in range(2,38,8): raster.fill_rect(Rect2i(0,row,54,2),Color("72cfbc"))
		check("authored grid packaged",OK,raster.save_png(directory.path_join("grid.png")))
		var media := {"schema":"media-declarations-v1","type":"image"}
		var grid_export := media.merged({"kind":"export","file":"grid.png","profile":"png-v1"})
		var grid_target := media.merged({"kind":"target","asset":{"provider":"automap.fixture","key":"grid"}})
		write(directory.path_join("grid-export.json"),JSON.stringify({"domain":"media.assets","path":"exports","operation":"add","entries":[{"id":"grid","value":grid_export}]}))
		write(directory.path_join("grid-target.json"),JSON.stringify({"domain":"media.assets","path":"targets","operation":"add","entries":[{"id":p.art.grid,"value":grid_target}]}))
	if stage == "rdb-markers-mod":
		p.micromap.enabled = false
		p.retention.cap = 1
		p.notes.max_chars = 12
		p.keys.note = KEY_J
		p = {"view":p.view,"notes":p.notes,"retention":p.retention,"keys":p.keys,
			"text":p.text,"colors":p.colors,"scan":p.scan,"micromap":p.micromap}
	if stage == "invalid-assets": p.art.frame = "missing.automap-image"
	write(root.path_join("Mods/Automap/automap.json"),JSON.stringify({"domain":"loc.automap","path":"profiles","operation":"patch","entries":[{"id":"default","value":p}]}))
	var scan: Dictionary = p.scan.duplicate(); scan.range_m = -1 if invalid else 10
	var loose := {"scan":scan}
	if stage in ["mod","mod-preview"]:
		loose.dungeon_reopen = "reset"
		loose.hover_outline = true
		loose.note_style = {"input":"ffb73b","caret":"c7fdeaff"}
		loose.colors = p.colors.duplicate()
		loose.colors.ink = "57f0c9"
	write(root.path_join("Overrides/automap.json"),JSON.stringify({"domain":"loc.automap","path":"profiles","operation":"patch","entries":[{"id":"default","value":loose}]}))
	host.controller.mods.rescan()
	if not host.controller.mods.rows().any(func(r): return r.id == "automap.fixture" and r.enabled): host.controller.mods.edit("automap.fixture","toggle")
func _repair_missing_art() -> void:
	var issues: Array = observations.rejection.get("issues",[])
	var attributed: bool = issues.size() == 1 and issues[0].get("target") == "missing.automap-image" and issues[0].get("provider",{}).get("provider") == "automap.fixture" and issues[0].get("omittable",false)
	check("broken reference belongs to installed art, not later loose scan",true,attributed)
	if not attributed: return
	var providers: RefCounted = host.controller.providers
	var mods: RefCounted = host.controller.mods
	var removed: Dictionary = providers.definitions.omit(issues[0].token,observations.rejection.ticket,mods)
	check("explicit omission of the faulty contribution",true,removed.ok)
	if not removed.ok: return
	check("old omission cannot be repeated",false,providers.definitions.omit(issues[0].token,observations.rejection.ticket,mods).ok)
	var rebuilt: Dictionary = providers.prepare_content(mods,-1,true,false)
	check("rebuilt candidate validates after omission",true,rebuilt.ok)
	if not rebuilt.ok:
		observations.rebuild = rebuilt
		return
	var candidate: Dictionary = providers.definitions.candidate_domains(rebuilt.ticket,["loc.automap"])
	var record: Dictionary = candidate.resources["loc.automap:profiles"].records.default
	check("omission preserves loose scan and restores actual required art",true,record.value.art.frame == "automap.frame" and record.value.scan.range_m == 10 and record.fields.scan.provider == "@loose")

func automap_mod_checks() -> void:
	var read: Dictionary = host.controller.providers.definitions.query("loc.automap","profiles","default")
	var registry: RefCounted = host.controller.providers.definitions
	var ticket: int = registry.content_ticket()
	var keys: Dictionary = read.record.value.keys.duplicate()
	keys.note = keys.inspect
	var base := {"loc.automap:profiles":{"records":{"default":read.record},"contributors":[]}}
	var bad_patch := {"domain":"loc.automap","path":"profiles","operation":"patch","entries":[{"id":"default","value":{"keys":keys}}]}
	var refused: Dictionary = registry.apply_contribution(base,JSON.stringify(bad_patch).to_utf8_buffer(),{"provider":"broken.keys","file":"keys.json","version":"1.0.0","root":sandbox})
	check("conflicting keys reject without replacing the published map",true,not refused.ok and registry.content_ticket()==ticket and registry.query("loc.automap","profiles","default").record==read.record)
	check("installed map policy reaches owner",7,int(core.automap._policy.retention.cap))
	check("later captured loose scan winner reaches owner",10.0,float(core.automap._policy.scan.range_m))
	check("installed field attribution","automap.fixture",read.record.fields.retention.provider)
	check("loose field attribution","@loose",read.record.fields.scan.provider)
	var map: Control = shell.automap_view
	check("opt-in controls retain all supported targets",map.Profile.CONTROLS,map.buttons.keys())
	check("installed layout and loose navigation ink at locked ticket",true,read.record.fields.controls.provider=="automap.fixture" and read.record.fields.colors.provider=="@loose" and map.profile.colors.ink=="57f0c9" and registry.content_ticket()==ticket)
	if not map.buttons.has_all(["note","mode","help","inspect"]): return
	for target: String in map.buttons:
		var r: Array = map.profile.controls[target]
		check("resolved hit size "+target,Rect2(r[0],r[1],r[2],r[3]),map.buttons[target].get_rect())
	var caption := map.find_child("MapExitCaption",true,false) as Label
	check("translated Exit stays inside the frame",true,is_instance_valid(caption) and caption.get_rect().size == caption.get_parent().size and caption.text == "Leave")
	check("visible mod label reaches stock UI","My notes",shell.automap_view.buttons.note.text)
	check("resolved mode caption reaches actual button","Stone view",shell.automap_view.buttons.mode.text)
	check("custom binding reaches view",KEY_Z,int(shell.automap_view.profile.keys.rotate_left))
	check("trusted whole view is probed and instantiated",true,_map_factory.calls >= 2)
	check("modded grid art and hit region move together",true,shell.automap_view._grid.position == Vector2(8,145) and shell.automap_view.buttons.grid.position == Vector2(8,145))
	var validator = preload("res://scripts/data/automap_profile.gd").new()
	check("policy winners and identity",true,read.record.fields.entrance_source.provider=="automap.fixture" and read.record.fields.dungeon_reopen.provider=="@loose" and read.record.identity.local=="profiles#default" and map.profile.dungeon_reopen=="reset" and map.profile.entrance_source=="arrival")
	var legacy: Dictionary = read.record.value.duplicate(true)
	check("installed button mode and loose hover style",true,read.record.fields.note_editor.provider=="automap.fixture" and map.profile.note_editor=="buttons" and read.record.fields.hover_outline.provider=="@loose" and map.buttons.exit.get_theme_stylebox("hover").get_border_width(SIDE_TOP)==1)
	for field in ["entrance_source","dungeon_reopen","note_style","note_editor","hover_outline"]: legacy.erase(field)
	var resolved := preload("res://scripts/data/automap_profile.gd").resolved(legacy)
	check("older v1 inputs resolve new defaults",true,resolved.note_editor=="inline" and not resolved.hover_outline)
	check("omitted optional fields retain valid stock defaults",true,validator.validate_record("default",legacy)=="" and resolved.dungeon_reopen=="refocus" and resolved.entrance_source=="start" and resolved.note_style.input=="e3df00")
	var source := {"provider":"test.style","file":"style.json","version":"1.0.0","root":sandbox}
	var patch: Dictionary = bad_patch.duplicate(true)
	for fields: Dictionary in [{"note_editor":"exit"},{"hover_outline":1},{"entrance_source":"exit"},{"dungeon_reopen":true},{"note_style":{"input":"ffffff"}},{"note_style":{"input":"00ff00","caret":"xx000000"}},{"micromap":false},{"navigation":null},{"notes":{"max_chars":23,"unknown":1}},{"text":{"save":"Save"}}]:
		patch.entries[0].value = fields
		var invalid: Dictionary = registry.apply_contribution(base,JSON.stringify(patch).to_utf8_buffer(),source)
		check("reject without partial publication "+str(fields),true,not invalid.ok and invalid.kind=="invalid" and registry.content_ticket()==ticket and registry.query("loc.automap","profiles","default").record==read.record)
	patch.entries[0].value = {"note_style":map.profile.note_style,"dungeon_reopen":"refocus"}
	var retry: Dictionary = registry.apply_contribution(base,JSON.stringify(patch).to_utf8_buffer(),source)
	check("corrected candidate retains stable ID, lock and unrelated winner",true,retry.ok and retry.resources["loc.automap:profiles"].records.default.identity==read.record.identity and retry.resources["loc.automap:profiles"].records.default.fields.scan.provider=="@loose" and registry.content_ticket()==ticket)
	check("overridden opening camera and mode",true,map.mode == 0 and is_equal_approx(map.distance,19.0) and is_equal_approx(map.camera.fov,49.0))
	check("mod micromap is relocated and recolored",true,map._overlay.micromap.get_rect() == Rect2(32,55,35,35) and map.profile.micromap.inner == "14d79aff")
	check("resolved alternate clear reaches shader",true,map._materials.values().all(func(m): return m.get_meta("automap_upper").get_shader_parameter("camera_clear") == Color("336688")))
	check("rebound help uses the localized shortcut",true,map._controls.help_text("rotate_left").to_lower() == "tourner (z)")
	for kind in ["nonfinite","range","binding","overlap","required-art"]:
		var bad: Dictionary = read.record.value.duplicate(true)
		match kind:
			"nonfinite": bad.scan.range_m = NAN
			"range": bad.retention.cap = 0
			"binding": bad.keys.note = KEY_ESCAPE
			"overlap": bad.controls.help = bad.controls.note.duplicate()
			"required-art": bad.art.erase("frame")
		check("invalid mod boundary rejects "+kind,false,validator.validate_record("default",bad).is_empty())
	check("active publication rejects late view registration",false,host.controller.providers.stage_automap_view("automap.fixture","1.0.0",_map_factory.create).ok)
	if DisplayServer.get_name() != "headless": await capture(host,"automap-mod-overrides")
	var angle: float = map.yaw
	await map_chord(KEY_Z,4)
	check("actual new binding rotates",true,map.yaw != angle)
	await map_mouse_button(map.buttons.grid,MOUSE_BUTTON_LEFT,1)
	check("relocated art takes the click",true,map.top_view)
	await map_mouse_button(map.buttons.grid,MOUSE_BUTTON_LEFT,1)
	var art: Dictionary = host.controller.providers.automap_art.resolve("asset.automap.fixture.grid")
	check("resolved package grid reaches the moved 3D control",true,art.ok and not map.top_view and map._grid.texture == art.texture and art.pixel_size == Vector2i(54,38) and map._grid.size == Vector2(27,19))
	if DisplayServer.get_name() != "headless": await capture(host,"automap-mod-grid")
	await _mod_focus(map)
	map.recenter()
	var motion := InputEventMouseMotion.new()
	motion.position = map.buttons.rotate_left.get_global_rect().get_center()
	motion.global_position = motion.position
	host.get_viewport().push_input(motion,true)
	await present_frames(12)
	var tip: ColorRect = map._controls._tip
	check("replacement tooltip color delay and resolved binding",true,is_instance_valid(tip) and tip.color == Color("101039fa") and tip.get_child(0).text.to_lower() == "tourner (z)")
	await map_mouse_button(map.buttons.help,MOUSE_BUTTON_LEFT,1)
	check("localized shortcut list",true,is_instance_valid(map._reader) and map._reader.text.contains("Vue large"))
	if not map._child.is_empty(): map.back()
	map.selected = selected_disclosed()
	await map_mouse_button(map.buttons.note,MOUSE_BUTTON_LEFT,1)
	check("optional note control uses published child text",true,is_instance_valid(map._editor) and map._child_buttons[0].text == "Garder" and map._child_buttons[1].text == "Retour")
	check("loose style and long localized prompt reach editor",true,is_instance_valid(map._editor) and map._editor.get_theme_color("font_color")==Color("ffb73b") and map._editor.get_theme_color("caret_color")==Color("c7fdeaff") and map._editor.get_meta("accessible_label")=="Ma note pour retrouver la sortie du donjon" and map._editor.position.x==14)
	if is_instance_valid(map._editor):
		if map is ComposingView:
			var prior_notes: Dictionary = core.automap.memory.current().notes.duplicate(true)
			await map_chord(KEY_V | KEY_MASK_CTRL,1)
			check("TextEdit accepts multiline paste without closing the map",true,is_instance_valid(map._editor) and map._editor.text=="À bientôt\n東")
			if not is_instance_valid(map._editor): return
			map.composing = true
			check("composing draft begins focused",true,map._editor.has_focus())
			# Exercise the default inline handler on the same controlled IME.
			var published: String = map.profile.note_editor
			map.profile.note_editor = "inline"
			await press(KEY_ENTER)
			await press(KEY_KP_ENTER)
			map.profile.note_editor = published
			check("preedit consumes both Returns without submission or newline",true,is_instance_valid(map._editor) and map._editor.text=="À bientôt\n東" and core.automap.memory.current().notes==prior_notes)
			await press(KEY_ESCAPE)
			check("composition survives shell Back",true,is_instance_valid(map._editor))
			if is_instance_valid(map._editor): map._child_buttons[0].pressed.emit()
			check("active composition blocks Escape and Save",true,is_instance_valid(map._editor) and map._editor.text=="À bientôt\n東" and core.automap.memory.current().notes==prior_notes)
			map.composing = false
			if not is_instance_valid(map._editor): return
		map._editor.text = "  "
		map.submit_note()
		check("localized rejection keeps original text",true,map._editor.text == "  " and map._notice.text == "Note de 96 signes maximum.")
		if DisplayServer.get_name() != "headless": await capture(host,"automap-mod-editor")
		await map_mouse_button(map._child_buttons[1],MOUSE_BUTTON_LEFT,1)
		await Pointer.inspect(self,map.buttons.note,"mod-note-return",false,Color(map.profile.colors.ink))
	var stale: Button = map.buttons.grid
	var facts: Dictionary = core.automap.memory.state.duplicate(true)
	map.close()
	stale.pressed.emit()
	check("retired buttons cannot reopen the frame",true,shell.windows.top().is_empty())
	_map_factory.refuse = true
	var failed: Dictionary = shell.open_automap()
	check("failed partial view withdrawn",true,not failed.ok and shell.windows.layers().size() == 1 and shell.windows.top().get("window") == "automap-view-recovery" and shell.automap_view == map)
	if shell.windows.top().get("window") != "automap-view-recovery": return
	var first: String = shell.windows.top().id
	shell.render()
	if not select_control("Cancel"): return
	check("cancel releases the failed view's holds",true,shell.windows.top().is_empty() and core.gates.simulation())
	shell.open_automap()
	var current: String = shell.windows.top().get("id","")
	shell._recover_automap(first)
	check("stale recovery cannot open or dismiss a later choice",true,current != first and shell.windows.top().get("id") == current)
	shell.render()
	if not select_control("Use built-in Automap for this opening"): return
	var fallback: Control = shell.automap_view
	check("built-in recovery is scoped to this opening",true,fallback.active() and fallback.get_meta("provider") == "stock.automap-v1" and fallback.profile.view == "automap.fixture")
	if not fallback.active(): return
	check("failed replacement and recovery keep disclosure",true,core.automap.memory.state == facts and fallback.model.entries.size() == core.automap.memory.current().discovery.size())
	fallback.close()
	_map_factory.refuse = false
	var retried: Dictionary = shell.open_automap()
	check("next opening retries installed replacement",true,retried.ok and shell.automap_view.get_meta("provider") == "automap.fixture")
func _mod_focus(map: Control) -> void:
	var ink := Color(map.profile.colors.ink)
	var grid: Button = map.buttons.grid
	await Pointer.inspect(self,grid,"mod-grid-pointer",false,ink)
	var input: RefCounted = shell.action_input
	var old: int = input.selected_controller
	input.connection_changed(88,true)
	input.select_controller(88)
	await map_joy(JOY_BUTTON_DPAD_LEFT)
	await map_joy(JOY_BUTTON_DPAD_RIGHT)
	await Pointer.inspect(self,grid,"mod-grid-controller",true,ink)
	input.select_controller(old)
	input.connection_changed(88,false)
	var mode: Button = map.buttons.mode
	await map_mouse_button(mode,MOUSE_BUTTON_LEFT,1)
	await Pointer.inspect(self,mode,"mod-mode-pointer",false,ink)
	check("restyled mode retains the published caption",true,mode.text==map.profile.mode_labels[map.MODES[map.mode]] and mode.text==mode.get_meta("accessible_label"))
	await press(KEY_F2)
	await Pointer.inspect(self,mode,"mod-mode-keyboard",true,ink)
	check("restored caption remains localized",map.profile.mode_labels.cutout,mode.text)
	await map_mouse_button(map.buttons.help,MOUSE_BUTTON_LEFT,1)
	await Pointer.inspect(self,map._reader,"mod-help-reader",false,ink)
	await press(KEY_TAB)
	await Pointer.inspect(self,map._child_buttons.back(),"mod-help-keyboard",true,ink)
	await press(KEY_ESCAPE)
	await Pointer.inspect(self,map.buttons.help,"mod-help-return",true,ink)

func incompatible_checks() -> void:
	if shell.automap_view.active(): shell.automap_view.close()
	check("incompatible stage requires supplied saved input",true,FileAccess.file_exists(sandbox.path_join("automap-native.json")))
	if not FileAccess.file_exists(sandbox.path_join("automap-native.json")): return
	shell.pause(); shell.render()
	var expected: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(sandbox.path_join("automap-native.json")))
	var catalog: RefCounted = core.saves.publication_catalog()
	var selected_generation: Dictionary = catalog.selected(expected.identity)
	check("required-binding source generation is available",true,selected_generation.ok)
	if not selected_generation.ok: return
	var zip = preload("res://scripts/save/stored_zip.gd")
	var entries: Dictionary = zip.decode(FileAccess.get_file_as_bytes(catalog.root.path_join(selected_generation.reference.file))).entries
	var plain = preload("res://scripts/save/bounded_json.gd").new()
	var manifest_: Dictionary = plain.decode(entries["manifest.json"]).value
	var path: String = manifest_.records["base/automap"].path
	var payload: Dictionary = plain.decode(entries[path]).value
	payload.active.visit = "controlled-wrong-visit"
	payload.maps[preload("res://scripts/loc/automap_memory.gd").address(payload.active)].visit = payload.active.visit
	check("isolated changed map payload remains locally well-formed",true,core.automap.save_validate(payload).ok)
	var target: Dictionary = catalog.allocate(expected.identity.character,"Controlled incompatible map visit").target
	manifest_.identity = target.identity.duplicate(true); manifest_.metadata.slot_name = "Controlled incompatible map visit"
	entries[path] = Bundle.json_bytes(payload); manifest_.records["base/automap"].bytes = str(entries[path].size()); manifest_.records["base/automap"].sha256 = Bundle.digest(entries[path])
	entries["manifest.json"] = Bundle.json_bytes(manifest_)
	var bytes: PackedByteArray = zip.encode(entries).bytes
	var prepared: Dictionary = catalog.prepare(target,{"ok":true,"manifest":manifest_,"bytes":bytes},{})
	check("controlled incompatible generation prepares",true,prepared.ok)
	if not prepared.ok: return
	var file = FileAccess.open(prepared.path,FileAccess.WRITE); file.store_buffer(bytes); file.close()
	var committed: Dictionary = catalog.commit(target); catalog.settle()
	check("controlled invalid-binding input commits to disposable storage",true,committed.get("committed",false))
	if not committed.get("committed",false): return
	var scope: String = core.snapshot().session; var pose: Vector3 = shell.placement.snapshot().position
	var facts: Dictionary = core.automap.memory.state.duplicate(true); var view: Control = shell.automap_view
	await load_slot(target.identity)
	check("required map/WORLD visit join rejects before replacement",true,core.snapshot().ready and core.snapshot().session == scope)
	check("rejection preserves outgoing player pose",pose,shell.placement.snapshot().position)
	check("rejection preserves outgoing map knowledge",facts,core.automap.memory.state)
	check("rejection preserves old scoped view callbacks",true,shell.automap_view == view and view.scope.is_empty())
	check("rejection preserves independent pause",false,core.gates.simulation())
	observations.incompatible = core._receipts.get(core.last_intent.id,{})
	check("actual preflight outcome is failure","Failed",observations.incompatible.get("result",{}).get("kind"))

# Bounded, synchronous work on the paused opening. Excludes GPU submission.
func _marker_samples(map: Control) -> void:
	map.recenter()
	map.update_camera()
	observations.annotations = []
	for count in [1,6]:
		for y in range(60,155,3):
			if map.model.notes.size() >= count: break
			var hit: Dictionary = map.pick(Vector2(145+y%30,y))
			if hit.is_empty() or hit.has("note"): continue
			map.selected = hit
			map.edit_selection()
			map._editor.text = "Probe"
			map.submit_note()
		if map.model.notes.is_empty(): return
		var n: Dictionary = map.model.notes.back()
		map.selected = {"segment":n.segment,"compatibility":n.compatibility,"anchor":preload("res://scripts/save/native_context.gd").unpack(n.anchor),"position":n.position,"note":n.id,"text":n.text}
		map.edit_selection()
		map._editor.text = "Probe edited"
		var entries: Array = map.model.entries
		var start := Time.get_ticks_usec()
		map.submit_note()
		var cost := Time.get_ticks_usec()-start
		var event := InputEventMouseMotion.new()
		event.position = preload("res://tests/automap_marker_input.gd").pixel(map,n.id)
		check("visible hover sample "+str(count),true,event.position.is_finite() and map.model.notes.size()==count)
		if not event.position.is_finite(): return
		var hits := 0
		start = Time.get_ticks_usec()
		for i in 500:
			map.map_input(event,map._map)
			if map._status.text == "Probe edited": hits += 1
		var elapsed := Time.get_ticks_usec()-start
		check("all steady hits retain geometry "+str(count),true,hits==500 and is_same(entries,map.model.entries))
		observations.annotations.append({"hover500_usec":elapsed,"hits":hits,"edit_usec":cost,"rebuilt":not is_same(entries,map.model.entries),"pins":map.model.notes.size(),"entries":map._entries.size()})
		# Alternate two different points over the same visible fragment to
		# isolate real ray work from repeated stationary pointer notifications.
		var original := event.position
		var alternate := Vector2.INF
		for shift in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
			var next: Vector2 = original+shift/map._canvas.scale
			if map.pick(next).get("note")==n.id:
				alternate = next
				break
		check("adjacent visible pixel "+str(count),true,alternate.is_finite())
		if not alternate.is_finite(): return
		hits = 0
		start = Time.get_ticks_usec()
		for i in 500:
			event.position = alternate if i%2==0 else original
			map.map_input(event,map._map)
			if map._status.text=="Probe edited": hits += 1
		observations.annotations.back().motion500_usec = Time.get_ticks_usec()-start
		observations.annotations.back().motion_hits = hits
		check("moving hover without geometry refresh "+str(count),true,hits==500 and is_same(entries,map.model.entries))
