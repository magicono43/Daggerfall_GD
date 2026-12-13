extends "res://tests/ph_hud_cases.gd"
## Selectable small stages share ordinary PH setup, owner checks and stock input.
class AutomapFactory:
	extends RefCounted
	var calls = 0
	func create() -> Control:
		calls += 1
		return preload("res://scripts/ui/automap_view.gd").new()
var _map_factory = AutomapFactory.new()
func result() -> Dictionary:
	var r = super.result(); r.fixture = "ph-automap-v1"; return r
func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage
	if stage in ["mod","mod-preview","invalid","invalid-assets"]: install_automap_mod(stage == "invalid")
	var started = Time.get_ticks_usec(); host.controller.select_folder(fixture.classic_source)
	observations.prepare_usec = Time.get_ticks_usec()-started
	var negative: bool = stage in ["invalid","invalid-assets"]
	check("complete current composition publishes" if not negative else "invalid map contribution rejects before publication",not negative,host.controller.prepared_content.ok)
	if negative:
		check("invalid profile cannot enter menu",false,host.controller.menu_entered); observations.rejection = host.controller.prepared_content; return result()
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
	select_control("Explore Privateer's Hold"); await wait_entry()
	# Unattended windows may start unfocused. Deliver normal focus return
	# before the counted scan intervals, leaving every other hold intact.
	if not fixture.get("interactive",false) and shell._focus_hold != 0: shell.focus_changed(true)
	await frames(35)
	check("ordinary PH entry ready",true,core.snapshot().ready)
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
	if stage == "cave":
		check("closed map has no live rendering viewport",true,shell.automap_view._viewport == null)
		check("stock discovery uses the prepared scan",true,owner.measurements.get("prepared_queries",false))
	var before: Dictionary = owner.memory.state.duplicate(true)
	started = Time.get_ticks_usec(); await press(KEY_V)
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
	if DisplayServer.get_name() != "headless": await capture(host,"automap-opening")
	if fixture.get("interactive",false):
		while is_instance_valid(host): await host.get_tree().process_frame
	if stage in ["controls","mod"]: await automap_controls()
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
		for i in 3:
			write(sandbox.path_join("progress.json"),JSON.stringify({"phase":"mode","index":i}))
			map.mode = i; map.update_materials(); await frames(8)
			if DisplayServer.get_name() != "headless": await capture(host,"automap-mode-"+str(i))
		map.recenter()
	if stage == "child-reopen":
		map.selected = selected_disclosed(); map.edit_selection(); map._editor.text = "Renderer child test"; map.submit_note(); await frames(5)
		write(sandbox.path_join("progress.json"),JSON.stringify({"phase":"child-reopen"}))
		map.close(); await frames(10); await press(KEY_V); await frames(10)
		check("note editor return and renderer reopen",true,map.active())
	if stage in ["mod","mod-preview"]: await automap_mod_checks()
	if stage == "writer": await automap_writer()
	if stage in ["cave","exploration"]: map.close(); await automap_exploration()
	if stage == "incompatible": await incompatible_checks()
	if map.active(): map.close()
	await return_title()
	check("retirement releases map geometry and callbacks",true,core.automap._index == null and shell.automap_view.layer.is_empty())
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
	var before_yaw: float = map.yaw
	key(int(map.profile.keys.rotate_right),true); await frames(5); key(int(map.profile.keys.rotate_right),false); await frames(1)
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
	map._editor.text = "Stairs and the way back"; map.submit_note(); await present_frames()
	check("return preserves camera and selection",camera_state,[map.center,map.pivot,map.distance,map.yaw,map.pitch,map.slice_y,map.selected])
	check("note is committed through LOC",1,owner.memory.current().notes.size())
	map.selected = selected_disclosed(); map.edit_selection(); map._editor.text = "discard this draft"; map.back()
	check("cancel discards transient draft",1,owner.memory.current().notes.size())
	var saved: Dictionary = owner.memory.current().notes.values()[0]
	map.selected = {"segment":saved.segment,"compatibility":saved.compatibility,"anchor":preload("res://scripts/save/native_context.gd").unpack(saved.anchor),"position":map._entries[saved.segment].transform*preload("res://scripts/save/native_context.gd").unpack(saved.anchor),"note":saved.id,"text":saved.text}
	map.edit_selection(); map._editor.text = "Remember the entrance stairs"; map.submit_note(); await present_frames()
	check("edit keeps stable typed identity",[saved.id],owner.memory.current().notes.keys())
	map.selected = {}; map.archive(); check("text archive child opens",false,map._child.is_empty()); map.dismiss()
	map.help_popup(); check("hover/control help is accessible as child",false,map._child.is_empty()); map.dismiss()
	var token = core.gates.acquire("automap-independent",core.snapshot().session,["simulation","input"])
	write(sandbox.path_join("progress.json"),JSON.stringify({"phase":"close-independent"}))
	map.close(); check("map close preserves independent hold",false,core.gates.simulation()); core.gates.release(token,"automap-independent")
	shell.windows.no_ui_pause = true; await press(KEY_V)
	write(sandbox.path_join("progress.json"),JSON.stringify({"phase":"live-opened"}))
	check("live map owns UI input",true,map.active() and not core.gates.gameplay_input())
	check("no-UI-pause profile keeps simulation",true,core.gates.simulation())
	map.command("rotate_right",false,0.1); check("live orbit never becomes player look",facing,shell.view.facing)
	map.close(); shell.windows.no_ui_pause = false; await press(KEY_V)
	write(sandbox.path_join("progress.json"),JSON.stringify({"phase":"fresh-opened"}))
	check("full reopen resets view",true,map.center.is_equal_approx(map.model.position) and is_zero_approx(map.yaw) and map.selected.is_empty())
	check("full reopen preserves viewport fitting",true,map._canvas.scale.x > 1.0 or host.get_viewport_rect().size.x <= 320)
	var window: Window = host.get_window(); var original: Vector2i = window.size
	if DisplayServer.get_name() != "headless": window.size = Vector2i(1100,650); await frames(3); map.refresh()
	map.command("grid"); map.mode = 0; map.update_materials(); map.recenter()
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
	await press(KEY_F6); check("remapped action opens actual map",true,map.active())
	await press(KEY_F6); check("remapped action closes actual map",true,not map.active())
	bindings.begin(); bindings.reset_action("automap"); bindings.apply(); await press(KEY_V)
func automap_controller_checks() -> void:
	var input: RefCounted = shell.action_input; var old: int = input.selected_controller
	input.connection_changed(88,true); input.select_controller(88)
	var map: Control = shell.automap_view; map._map.grab_focus(); map.selected.clear()
	await map_joy(JOY_BUTTON_X)
	check("controller can leave map for controls",true,host.get_viewport().gui_get_focus_owner() == map.buttons.grid)
	map.buttons.rotate_left.grab_focus(); var yaw_before: float = map.yaw
	await map_joy(JOY_BUTTON_A)
	check("controller Confirm operates focused continuous control",true,map.yaw != yaw_before)
	map.buttons.up.grab_focus(); var slice_before: float = map.slice_y
	await map_joy(JOY_BUTTON_LEFT_SHOULDER)
	check("controller shoulder operates secondary slice control",true,map.slice_y > slice_before)
	await map_joy(JOY_BUTTON_X)
	var distance_before: float = map.distance
	for value: float in [1.0,0.0]:
		var trigger = InputEventJoypadMotion.new(); trigger.device = 88; trigger.axis = JOY_AXIS_TRIGGER_RIGHT; trigger.axis_value = value; host.get_viewport().push_input(trigger); await frames(3)
	check("controller trigger zoom reaches map camera",true,map.distance < distance_before)
	await map_joy(JOY_BUTTON_RIGHT_SHOULDER)
	check("simulated controller cycles only disclosed geometry",true,not map.selected.is_empty() and map._entries.has(map.selected.segment))
	var count: int = core.automap.memory.current().notes.size()
	await map_joy(JOY_BUTTON_A)
	check("controller Confirm opens note on selected geometry",true,is_instance_valid(map._editor))
	if is_instance_valid(map._editor):
		map._editor.text = "Controller-authored note"
		await map_joy(JOY_BUTTON_DPAD_DOWN); await map_joy(JOY_BUTTON_DPAD_LEFT)
		check("controller can reach explicit Save from text field",true,host.get_viewport().gui_get_focus_owner() == map._child_buttons[0])
		await map_joy(JOY_BUTTON_A)
		check("fresh controller Confirm commits one note",count+1,core.automap.memory.current().notes.size())
	input.select_controller(old); input.connection_changed(88,false)
	map.recenter()
func map_joy(code: JoyButton) -> void:
	for down in [true,false]:
		var event = InputEventJoypadButton.new(); event.device = 88; event.button_index = code; event.pressed = down
		host.get_viewport().push_input(event); await frames(2)
func map_mouse_button(button: Button, mouse: MouseButton, held_frames: int) -> void:
	var point: Vector2 = button.get_global_rect().get_center()
	var motion = InputEventMouseMotion.new(); motion.position = point; motion.global_position = point; host.get_viewport().push_input(motion,true); await present_frames(1)
	for down in [true,false]:
		var event = InputEventMouseButton.new(); event.button_index = mouse; event.pressed = down; event.position = point; event.global_position = point
		host.get_viewport().push_input(event,true); await frames(held_frames if down else 1)
func automap_writer() -> void:
	var map: Control = shell.automap_view
	map.selected = selected_disclosed(); check("native note setup has disclosed selection",false,map.selected.is_empty())
	if map.selected.is_empty(): return
	map.edit_selection(); map._editor.text = "Remember the entrance stairs"; map.submit_note(); map.close()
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
	map.rebuild_geometry(); map.command("grid"); map.recenter()
	var caption = Label.new(); caption.text = "Controlled styling preview: hatched prior / textured current"; caption.position = Vector2(12,12); caption.z_index = 100; caption.add_theme_font_size_override("font_size",16); host.add_child(caption)
	await present_frames(4)
	check("controlled presentation includes prior and current geometry",true,map.model.entries.any(func(e): return e.current) and map.model.entries.any(func(e): return not e.current))
	check("style preview does not edit owner facts",facts,core.automap.memory.state)
	if DisplayServer.get_name() != "headless": await capture(host,"automap-prior-current-controlled")
	caption.free(); map.model.entries = original; map.rebuild_geometry(); map.set_process(true)
func automap_exploration() -> void:
	await preload("res://tests/automap_ph_route.gd").new().run(self)
func install_automap_mod(invalid: bool) -> void:
	var root: String = host.controller.mods.root; var package = manifest("automap.fixture")
	package.content = ["automap.json"]; package.capabilities = ["data.automap-profile-v1"]
	write(root.path_join("Mods/Automap/mod.json"),JSON.stringify(package))
	var p: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/ui/automap.json")).entries[0].value
	p.scan.range_m = -1 if invalid else 12; p.retention.cap = 7; p.colors.background = "192b36"; p.background = "solid"; p.labels.note = "My notes"; p.labels.exit = "Leave"; p.mode_labels.cutout = "Stone view"; p.keys.rotate_left = KEY_Z
	if not invalid:
		p.view = "automap.fixture"; p.controls.grid = [8,145,27,19]
		check("trusted whole automap view stages through publication",true,host.controller.providers.stage_automap_view("automap.fixture","1.0.0",_map_factory.create).ok)
	if stage == "invalid-assets": p.art.frame = "missing.automap-image"
	write(root.path_join("Mods/Automap/automap.json"),JSON.stringify({"domain":"loc.automap","path":"profiles","operation":"patch","entries":[{"id":"default","value":p}]}))
	var scan: Dictionary = p.scan.duplicate(); scan.range_m = -1 if invalid else 10
	write(root.path_join("Overrides/automap.json"),JSON.stringify({"domain":"loc.automap","path":"profiles","operation":"patch","entries":[{"id":"default","value":{"scan":scan}}]}))
	host.controller.mods.rescan()
	if not host.controller.mods.rows().any(func(r): return r.id == "automap.fixture" and r.enabled): host.controller.mods.edit("automap.fixture","toggle")
func automap_mod_checks() -> void:
	var read: Dictionary = host.controller.providers.definitions.query("loc.automap","profiles","default")
	check("installed map policy reaches owner",7,int(core.automap._policy.retention.cap))
	check("later captured loose scan winner reaches owner",10.0,float(core.automap._policy.scan.range_m))
	check("installed field attribution","automap.fixture",read.record.fields.retention.provider)
	check("loose field attribution","@loose",read.record.fields.scan.provider)
	check("visible mod label reaches stock UI","My notes",shell.automap_view.buttons.note.text)
	check("resolved mode caption reaches actual button","Stone view",shell.automap_view.buttons.mode.text)
	check("custom binding reaches view",KEY_Z,int(shell.automap_view.profile.keys.rotate_left))
	check("trusted whole view is probed and instantiated",true,_map_factory.calls >= 2)
	check("modded grid art and hit region move together",true,shell.automap_view._grid.position == Vector2(8,145) and shell.automap_view.buttons.grid.position == Vector2(8,145))
	var validator = preload("res://scripts/data/automap_profile.gd").new()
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
	payload.active.visit = "controlled-wrong-visit"; payload.maps[payload.active.site].visit = payload.active.visit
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
