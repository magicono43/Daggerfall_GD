extends "res://tests/ph_geometry_cases.gd"
var case_mode := "poison-play"
var rendered := DisplayServer.get_name() != "headless"
## Ordinary PH uses MAGIC. Controlled sections exercise missing and invalid reads.
func press(code: Key) -> void:
	key(code,true); await frames(2); key(code,false); await frames(2)
func shot(name: String) -> void:
	if DisplayServer.get_name() != "headless": await capture(host,name)
func pointer(point: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new(); event.button_index = button; event.position = point; event.pressed = true
	host.get_viewport().push_input(event); await host.get_tree().process_frame
	event.pressed = false; host.get_viewport().push_input(event); await host.get_tree().process_frame
func facts() -> Dictionary:
	return {"time":core.calendar.query().timestamp,"vitals":core.actors.vital_projection(core.snapshot().session,core.player_actor).current,"practice":core.actors.activity_projection(core.snapshot().session,core.player_actor).practice.duplicate()}
func result() -> Dictionary:
	var r := super.result(); r.fixture = "ph-status-v1"; r.stage = stage; return r
class Section:
	extends RefCounted
	var scope := ""
	var stale := false
	var value := {}
	var during_read := Callable()
	func status_current(session: String, version: int) -> bool: return session == scope and version == 1 and not stale
	func status_read(_request: Dictionary) -> Dictionary:
		if during_read.is_valid(): during_read.call()
		return value.duplicate(true)
	func service(section: String, owner: String) -> Dictionary:
		return {"role":"controlled-status-"+section,"owner":owner,"provider":self,"lifetime":"session","ready":true,"required":true,"status_section":{"section":section,"version":1}}
var _valid_mod := {}
var _mod_path := ""
var factory := Factory.new()
class Factory:
	extends RefCounted
	var calls := 0
	var fail_after_probe := false
	func create() -> Control:
		calls += 1
		if fail_after_probe and calls > 1: return null
		var view := preload("res://scripts/ui/status_view.gd").new(); view.set_meta("controlled_replacement",true); return view
var rot_fr := "Maladie de l'estomac.\n"+"Chaque jour, votre santé diminue légèrement. ".repeat(14)+"Fin du diagnostic."
const Illness = preload("res://tests/status_illness.gd")
const Rot = preload("res://tests/stomach_rot_cases.gd")

func install_mod(invalid: bool) -> void:
	var root: String = host.controller.mods.root
	var package := manifest("status.fixture"); package.content = ["status.json"]; package.capabilities = ["data.status-profile-v1"]
	if stage == "mod":
		package.content.append_array(["text.csv","fonts.json"])
		package.capabilities.append_array(["text-catalog-v1","locale-fonts-v1"])
		var french := {"schema":"locale-fonts-v1","kind":"locale","locale":"fr","roles":{"body":"recovery-sans","title":"recovery-sans","small-ui":"recovery-sans"},"coverage":"Status fixture","offer":false}
		write(root.path_join("Mods/Status/fonts.json"),JSON.stringify({"domain":"text.fonts","path":"installed","operation":"add","entries":[{"id":"status-fr","value":french}]}))
		write(root.path_join("Mods/Status/text.csv"),csv([
			row("healthy","fr","Vous êtes en bonne santé.","add","en","",false,false,false,"status"),
			row("condition.disease-stomach-rot","fr",rot_fr,"add","en","",false,false,false,"status"),
			row("effects.menu","en","Old menu translation","replace","en","",false,false,false,"hud"),
			row("effects.details","en","Inspect reserves","replace","en","",false,false,false,"hud")]))
	write(root.path_join("Mods/Status/mod.json"),JSON.stringify(package))
	var profile: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/ui/status.json")).entries[0].value
	profile.details_first = true
	if stage in ["mod","factory"]: profile.view = "status.fixture"
	profile.locations["packs/classic#place-04310"].name = "Modded Hold"
	if stage == "mod": profile.templates.healthy = "You feel well."
	_valid_mod = {"domain":"ui.status","path":"profiles","operation":"patch","entries":[{"id":"default","value":profile}]}
	var candidate := _valid_mod.duplicate(true)
	if invalid:
		var validator := preload("res://scripts/data/status_profile.gd").new()
		for patch in [{"weekdays":[]},{"unknown_key":false},{"details_first":null},{"details_first":1}]:
			check("invalid Status field "+str(patch),false,validator.validate_record("default",profile.merged(patch,true)).is_empty())
		candidate.entries[0].value.details_first = "true"
	_mod_path = root.path_join("Mods/Status/status.json"); write(_mod_path,JSON.stringify(candidate))
	var loose := {"locations":{"packs/classic#place-04310":{"name":"Loose Hold","region":""}}}
	if stage == "loose": loose.details_first = false
	write(root.path_join("Overrides/status.json"),JSON.stringify({"domain":"ui.status","path":"profiles","operation":"patch","entries":[{"id":"default","value":loose}]}))
	host.controller.mods.rescan(); host.controller.mods.edit("status.fixture","toggle")
	check("package-attested Status replacement staged",true,host.controller.providers.status_views.stage("status.fixture","1.0.0",factory.create).ok)
func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage
	if stage in ["mod","invalid","factory","loose"]:
		install_mod(stage == "invalid")
	if stage.begins_with("icons-"): Illness.install(self)
	if stage == "rot-package": Rot.install(self)
	if stage == "weapon-icons" and not preload("res://tests/ph_weapon_poison.gd").install(self): return result()
	var preparation := Time.get_ticks_usec()
	host.controller.select_folder(fixture.classic_source)
	observations.prepare_usec = Time.get_ticks_usec()-preparation
	if stage == "icons-package": Illness.repair(self)
	if stage == "rot-package": Rot.repair(self)
	check("actual complete PH publication",stage != "invalid",host.controller.prepared_content.ok)
	if stage == "invalid":
		check("invalid Status data never publishes",true,not host.controller.prepared_content.ok and host.controller.providers.definitions.content_ticket() < 0)
		var issues: Array = host.controller.prepared_content.get("issues",[])
		observations.rejection = issues
		check("invalid policy identifies package",true,issues.size() == 1 and issues[0].provider.provider == "status.fixture" and issues[0].provider.file == "status.json" and issues[0].referring == "ui.status:profiles#default" and issues[0].reason.contains("details_first"))
		write(_mod_path,JSON.stringify(_valid_mod)); host.controller.mods.rescan(); host.controller.check_content()
		check("corrected Status data recovers atomically",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok: observations.failure = host.controller.prepared_content; return result()
	host.controller.continue_to_menu("save" if stage == "rot-package" else "run"); host.render(); shell.synchronize_startup()
	if stage in ["rot-reader","rot-compatible"]:
		await Rot.new().read_save(self)
		return result()
	if stage in ["illness","weapon-icons","item-icons"] or stage.begins_with("icons-") or stage.begins_with("rot-"):
		host.set_physics_process(false)
		# Physics catch-up can finish before the title's first visible frame.
		for i in 5: await host.get_tree().process_frame
		shell.focus_changed(true)
		if not await preload("res://tests/ph_potion_cases.gd").created_player(self): return result()
		if stage != "weapon-icons": host.set_physics_process(true)
	else:
		start_scenario()
		await wait_entry()
	await frames(5)
	check("actual PH entry ready",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.state = core.snapshot(); return result()
	# The isolated rendered window can start in the background.
	shell.focus_changed(true)
	await host.get_tree().process_frame
	if stage.begins_with("rot-"):
		await Rot.new().run(self)
		return result()
	if stage == "item-icons":
		await Illness.item_art(self)
		await return_title()
		return result()
	if stage == "weapon-icons":
		if preload("res://tests/ph_weapon_poison.gd").published(self):
			await preload("res://tests/ph_weapon_duels.gd").new().icon_encounter(self)
		host.set_physics_process(true)
		await return_title()
		return result()
	if stage == "factory": factory.fail_after_probe = true # Fail only after all pre-menu probes.
	var scope: String = core.snapshot().session
	var hold: int = core.gates.acquire("controlled-status-observation",scope,["simulation"])
	if stage == "illness" or stage.begins_with("icons-"):
		await Illness.run(self,hold)
		return result()
	if stage in ["mod","invalid","factory","loose"]:
		var data: RefCounted = core.actors.definitions
		var ticket: int = data.content_ticket()
		var record: Dictionary = data.query("ui.status","profiles","default").record
		check("winning policy",["@loose" if stage == "loose" else "status.fixture",stage != "loose","@loose"],[record.fields.details_first.provider,record.value.details_first,record.fields.locations.provider])
		check("no live restaging",true,host.controller.mods.locked and data.prepare(host.controller.mods,false).get("kind") == "locked" and ticket == data.content_ticket())
	if stage in ["invalid","loose"]:
		await policy_checks(hold)
		await return_title()
		return result()
	if stage == "pause":
		await pause_checks("plain")
		await empty_routes()
		core.gates.release(hold,"controlled-status-observation")
		await unpaused()
		check("ready to test active spell",true,shell.windows.top().is_empty())
		if shell.windows.top().is_empty() and await cast_light():
			hold = core.gates.acquire("controlled-status-observation",scope,["simulation"])
			await pause_checks("active")
			await inspect_light()
			core.gates.release(hold,"controlled-status-observation")
			var gear := preload("res://tests/effect_gear.gd")
			var ring: String = await gear.equip(self)
			check("equipped contribution active",true,not gear.active(core,ring).is_empty())
			await press(KEY_H)
			await messages("equipped","You are healthy.")
			await press(KEY_I)
			check("equipped contribution in Details",true,shell.windows.top().get("window") == "vitals_details" and shell.vitals_view._details.get_child_count() >= 8)
			await press(KEY_ESCAPE)
		await return_title()
		return result()
	var before := facts()
	var started := Time.get_ticks_usec()
	for i in 100: core.status_info.query("en")
	observations.point_queries = {"count":100,"elapsed_usec":Time.get_ticks_usec()-started,"residents":core.enemies.sensory_roster(scope).size(),"content":core.actors.definitions.content_ticket()}
	await press(KEY_H)
	if stage == "factory":
		check("runtime replacement failure has explicit recovery","status-view-recovery",shell.windows.top().get("window"))
		shell.render()
		if not select_control("Cancel"): return result()
		await frames(3)
		check("cancel returns to play",true,shell.windows.top().is_empty() and core.gates.gameplay_input())
		await press(KEY_H)
		check("retry still requests replacement","status-view-recovery",shell.windows.top().get("window"))
		shell.render(); select_control("Use built-in Status for this opening"); shell.render()
		check("explicit stock fallback preserves requested profile","stock.status-v1",shell.status_view.get_meta("provider"))
	var view: Control = shell.status_view
	check("default H opens Status","status-info",shell.windows.top().get("window"))
	if not view.active(): observations.message = shell.message; return result()
	check("first popup is summary",1,view.stage)
	check("opening Status preserves time/pools/practice",before,facts())
	check("live TIME calendar is present",true,view.model.summary.contains("13:30") and view.model.summary.contains("Middas") and view.model.summary.contains("4th") and view.model.summary.contains("Morning Star"))
	check("missing LAW is explicit",true,view.model.summary.contains("standing is unknown"))
	var expected := "You feel well." if stage == "mod" else "You are healthy."
	check("ordinary PH has a qualified conditions provider","known",view.model.capabilities.conditions)
	check("current conditions select healthy text",expected,view.model.health)
	if stage == "mod": check("localized catalog overrides the profile","Vous êtes en bonne santé.",core.status_info.query("fr").health)
	check("normal gameplay backdrop stays visible",false,host.get_node("StartupBackdrop").visible)
	check("one current popup retained",1,view._panels.size())
	check("actual WORLD name",true,view.model.summary.contains("Loose Hold" if stage in ["mod","factory"] else "Privateer's Hold"))
	await shot("status-summary")
	# Echo and motion never skip a page.
	var echo := InputEventKey.new(); echo.physical_keycode = KEY_H; echo.keycode = KEY_H; echo.pressed = true; echo.echo = true
	host.get_viewport().push_input(echo); await frames(1)
	check("held opening echo cannot advance",1,view.stage)
	await pointer(Vector2(20,20))
	check("outside click opens second popup",2,view.stage)
	check("actual second popup displays resolved wording",expected,view._scroll.get_child(0).text)
	check("summary remains behind health",2,view._panels.size())
	check("summary remains visible",true,view._panels[0].is_visible_in_tree())
	await shot("status-health")
	var attack_serial: int = core.player_combat._serial
	await pointer(Vector2(20,20),MOUSE_BUTTON_RIGHT)
	check("second outside click closes entire Status",false,view.active())
	check("closing releases current snapshot",{},view.model)
	check("dismissal cannot attack",attack_serial,core.player_combat._serial)
	check("two popup chain is read-only",before,facts())
	check("independent hold survives closure",false,core.gates.simulation())
	if stage in ["mod","factory"]:
		if stage == "mod": check("real replacement factory reached ordinary path",true,factory.calls >= 2 and view.get_meta("controlled_replacement",false))
		var read: Dictionary = host.controller.providers.definitions.query("ui.status","profiles","default")
		check("captured loose precedence","@loose",read.record.fields.locations.provider)
		if stage == "mod":
			check("legacy translation remains available","Old menu translation",shell.vitals_view.effect_text.menu)
			await pause_checks("translated")
			if await open_labeled_details():
				check("translated Labeled Details reaches player",true,shell.vitals_view._status.text.ends_with("Inspect reserves"))
				await press(KEY_ESCAPE)
				restore_game_cursor()
	else: await hooks_and_input()
	core.gates.release(hold,"controlled-status-observation")
	if stage in ["mod","factory"]: check("ready for provider with Light",true,shell.windows.top().is_empty())
	if stage in ["mod","factory"] and shell.windows.top().is_empty() and await cast_light():
		await press(KEY_H)
		if stage == "factory":
			check("effect does not bypass failed replacement","status-view-recovery",shell.windows.top().get("window"))
			select_control("Use built-in Status for this opening")
			await frames(3)
		else: check("effect preserves replacement",true,shell.status_view.get_meta("controlled_replacement",false))
		check("replacement or explicit recovery keeps summary","status-info",shell.windows.top().get("window"))
		await press(KEY_H)
		check("active health from replacement or fallback",2,shell.status_view.stage)
		await press(KEY_ESCAPE)
		if stage == "factory":
			factory.fail_after_probe = false
			await press(KEY_H)
			check("provider retried after explicit fallback",true,shell.status_view.get_meta("controlled_replacement",false))
			await messages("repaired provider","You are healthy.")
		else: await localized_diagnosis()
	if stage == "logic": await native_continuation()
	if fixture.get("interactive",false):
		await press(KEY_H)
		while is_instance_valid(host): await host.get_tree().process_frame
	if stage == "preview":
		await press(KEY_H)
		await press(KEY_H)
		check("retire an open health page",2,shell.status_view.stage)
		shell.request("return")
		confirm_discard()
		await wait_entry()
		await frames(3)
	else: await return_title()
	check("retirement releases Status registrations",{},core.status_info.entries)
	check("retirement releases Status view",true,shell.status_view.model.is_empty() and shell.status_view.scope.is_empty())
	return result()
func policy_checks(hold: int) -> void:
	await press(KEY_H)
	await messages("empty opt-in","You are healthy.")
	core.gates.release(hold,"controlled-status-observation")
	if not await cast_light(): return
	await press(KEY_H)
	if stage == "invalid":
		check("installed opt-in reaches Details","vitals_details",shell.windows.top().get("window"))
		if not select_control("Status"): return
		await frames(3)
	await messages("built-in bypass or loose winner","You are healthy.")
	await press(KEY_H)
	check("next opening retains policy","vitals_details" if stage == "invalid" else "status-info",shell.windows.top().get("window"))
	if stage == "loose": await press(KEY_H)
	await press(KEY_ESCAPE)
	check("policy dismissed",true,shell.windows.top().is_empty())

func localized_diagnosis() -> void:
	var presentation: RefCounted = host.controller.providers.presentation
	check("French presentation selected",true,presentation.switch_locale("fr"))
	var progression: Dictionary = core.actors._actors[core.player_actor].record.progression
	progression.actual_level = 2
	progression.earned_target = 2
	if not Illness.expose(self,Illness.ROT): return
	var row: Dictionary = core.conditions._states[core.player_actor].values().front()
	await press(KEY_H)
	await messages("translation stays hidden","Vous êtes en bonne santé.")
	if not Illness.advance(self,int(row.next_ms)): return
	await press(KEY_H)
	await press(KEY_H)
	var v: Control = shell.status_view
	check("translated diagnosis disclosed",true,v.stage == 2 and v._scroll.get_child(0).text == rot_fr)
	if v.stage != 2: return
	await shot("localized-health")
	var bar: VScrollBar = v._scroll.get_v_scroll_bar()
	for i in 20: await pointer(v._scroll.get_global_rect().get_center(),MOUSE_BUTTON_WHEEL_DOWN)
	check("translated paragraph scrolls through last line",true,v.stage == 2 and bar.value > 0 and bar.value >= bar.max_value-bar.page-1)
	await shot("localized-tail")
	await press(KEY_ESCAPE)
	check("restore English",true,presentation.switch_locale("en"))

func hooks_and_input() -> void:
	var scope: String = core.snapshot().session
	check("detach actual MAGIC status section",true,core.status_info.remove(core.conditions,scope,"conditions"))
	await press(KEY_H); await press(KEY_H)
	var missing: String = shell.status_view._scroll.get_child(0).text
	check("missing effects do not claim healthy",true,missing.begins_with("Disease and poison status is unknown.") and not missing.contains("You are healthy."))
	check("current pools remain available",true,missing.contains("Health:"))
	await press(KEY_ESCAPE)
	var law := Section.new(); law.scope = scope; law.value = {"kind":"known","revision":1,"jurisdiction":"Daggerfall","standing":"a common citizen"}
	var effects := Section.new(); effects.scope = scope; effects.value = {"kind":"known","revision":1,"healthy":true,"messages":[]}
	check("future real-owner section interface binds",true,core.status_info.bind(scope,[law.service("legal","LAW"),effects.service("conditions","MAGIC")]).ok)
	await press(KEY_H)
	check("known legal hook reaches normal Status",true,shell.status_view.model.summary.contains("law of Daggerfall"))
	await press(KEY_H)
	check("known health hook supplies second page","You are healthy.",shell.status_view.model.health)
	await shot("status-controlled-healthy")
	await press(KEY_ESCAPE)
	check("Esc closes second page",false,shell.status_view.active())
	effects.value = {"kind":"known","revision":2,"healthy":false,"messages":["You have been poisoned."]}
	check("disclosed conditions are owner supplied",true,core.status_info.query("en").health.contains("poisoned"))
	effects.stale = true
	check("stale condition provider never claims healthy","unknown",core.status_info.query("en").capabilities.conditions)
	effects.stale = false; effects.value.messages = []
	check("malformed condition facts fail closed","unknown",core.status_info.query("en").capabilities.conditions)
	check("scoped removal releases provider",true,core.status_info.remove(effects,scope,"conditions"))
	check("removed provider remains unknown","unknown",core.status_info.query("en").capabilities.conditions)
	check("foreign section owner rejects",false,core.status_info.bind(scope,[law.service("legal","MAGIC")]).ok)
	law.during_read = func(): core.status_info.retire(scope)
	core.status_info.bind(scope,[law.service("legal","LAW")])
	check("synchronous retirement rejects the stale snapshot",false,core.status_info.query("en").ok)
	law.during_read = Callable()
	core.status_info.bind(scope,[])
	var original: Dictionary = host.controller.controls.effective()
	var remapped := original.duplicate(true); remapped.actions.status.keyboard[0] = {"kind":"key","code":KEY_P}
	shell.action_input.configure(remapped)
	await press(KEY_H); check("old default is inactive after remap",false,shell.status_view.active())
	await press(KEY_P); check("remapped Status opens",true,shell.status_view.active())
	check("reopened canvas remains centered",true,shell.status_view._panels[0].get_global_rect().get_center().is_equal_approx(host.get_viewport_rect().get_center()))
	await press(KEY_P); check("remapped key advances",2,shell.status_view.stage)
	await press(KEY_P); check("remapped key closes",false,shell.status_view.active())
	remapped.actions.status.keyboard[0] = {"kind":"mouse","code":MOUSE_BUTTON_WHEEL_UP}
	check("wheel Status binding applies",true,shell.action_input.configure(remapped))
	for part in 3:
		var wheel := InputEventMouseButton.new(); wheel.button_index = MOUSE_BUTTON_WHEEL_UP; wheel.pressed = true; wheel.position = Vector2(20,20)
		host.get_viewport().push_input(wheel); await frames(2)
		check("fresh wheel Status step "+str(part),part+1 if part < 2 else 0,shell.status_view.stage)
	shell.action_input.configure(original)
	await press(KEY_H)
	var cover: Dictionary = shell.windows.open("controlled-status-cover",scope,{"required_choice":true})
	await press(KEY_H); check("cover prevents Status fallthrough",1,shell.status_view.stage)
	shell.windows.close(cover.id,true)
	await press(KEY_W); check("ordinary key advances one page",2,shell.status_view.stage)
	await press(KEY_W); check("fresh ordinary key closes",false,shell.status_view.active())
	var composition: Node = host.controller.providers.view_composition
	var scale_: float = composition.configuration.ui_scale
	composition.select("ui_scale",1.5)
	await press(KEY_H); await host.get_tree().process_frame; await host.get_tree().process_frame
	check("scaled summary fits",true,host.get_viewport_rect().encloses(shell.status_view._panels[0].get_global_rect()))
	await press(KEY_H)
	check("scaled health fits",true,host.get_viewport_rect().encloses(shell.status_view._panels[1].get_global_rect()))
	await press(KEY_H); composition.select("ui_scale",scale_)
	await press(KEY_H)
	shell.request("return"); shell.render(); await frames(2)
	check("lifecycle confirmation remains reachable","confirmation",core.snapshot().phase)
	var confirmation_input := InputEventMouseButton.new(); confirmation_input.pressed = true; confirmation_input.button_index = MOUSE_BUTTON_LEFT
	check("Status does not consume lifecycle confirmation input",false,shell.status_view.route(confirmation_input))
	select_control("Keep Playing"); shell.render(); await frames(2)
	check("cancelled operation returns to same Status page",true,shell.status_view.active() and shell.status_view.stage == 1 and shell.status_view._scroll.has_focus())
	await press(KEY_H); await press(KEY_H)
	# Future disclosed conditions can exceed one page; scrolling stays local.
	effects.value = {"kind":"known","revision":3,"healthy":false,"messages":["A disclosed condition. ".repeat(35)]}
	core.status_info.bind(scope,[effects.service("conditions","MAGIC")])
	await press(KEY_H); await press(KEY_H)
	await host.get_tree().process_frame; await host.get_tree().process_frame
	var scroll: ScrollContainer = shell.status_view._scroll
	observations.long_scroll = {"health_chars":shell.status_view.model.health.length(),"conditions":shell.status_view.model.capabilities.conditions,"label_size":str(scroll.get_child(0).size),"lines":scroll.get_child(0).get_line_count(),"range":scroll.get_v_scroll_bar().max_value,"page":scroll.size.y}
	check("long condition popup stays on screen",true,host.get_viewport_rect().encloses(shell.status_view._panels[1].get_global_rect()))
	if DisplayServer.get_name() == "headless": scroll.scroll_vertical = 30
	else:
		var motion := InputEventMouseMotion.new(); motion.position = scroll.get_global_rect().get_center(); motion.global_position = motion.position
		host.get_viewport().push_input(motion); await host.get_tree().process_frame
		var wheel := InputEventMouseButton.new(); wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN; wheel.position = scroll.get_global_rect().get_center(); wheel.pressed = true
		host.get_viewport().push_input(wheel); await host.get_tree().process_frame
	await shot("status-long-scroll")
	observations.long_scroll.after_wheel = scroll.scroll_vertical
	check("long disclosed conditions can scroll without closing",true,scroll.scroll_vertical > 0 and shell.status_view.stage == 2)
	await press(KEY_H); core.status_info.bind(scope,[])
	for i in 12:
		await press(KEY_H); await press(KEY_H); await press(KEY_H)
	check("repeated chains retain no snapshot/history",true,shell.status_view.model.is_empty() and shell.status_view._panels.is_empty())
	# Existing exact-vitals owner remains independently reachable.
	if not await open_labeled_details(): return
	check("exact vitals details remain available","vitals_details",shell.windows.top().get("window"))
	await press(KEY_ESCAPE)
	check("Back returns from Labeled details",true,shell.windows.top().is_empty())
	restore_game_cursor()

func pad_tap(code: JoyButton) -> void:
	for down in [true,false]:
		var event := InputEventJoypadButton.new()
		event.device = 42
		event.button_index = code
		event.pressed = down
		host.get_viewport().push_input(event,true)
		await frames(3)
		await host.get_tree().process_frame

func pause_order(label: String, focus: String) -> bool:
	var controls: Array = host.panel.find_children("*","Button",true,false)
	var names: Array = controls.map(func(b: Button): return b.text)
	var expected := ["Resume","Save","Load","Settings","Return to Title","Return to Setup",
		"Quit","Mod Preferences","Translation Import / Export","en","Apply language","Cancel language edit","Retry saving language"]
	check(label+" exact Pause controls including hidden",expected,names)
	check(label+" live actions",true,controls.all(func(b: Button): return b.is_visible_in_tree() and not b.disabled and b.focus_mode == Control.FOCUS_ALL))
	check(label+" focused "+focus,true,button(focus) != null and button(focus).has_focus())
	check(label+" Pause gates",true,shell.windows.top().get("window") == "pause" and not core.gates.gameplay_input() and not core.gates.simulation())
	return names == expected

func pause_click(id: String) -> void:
	var target := button(id)
	host.panel.get_parent().ensure_control_visible(target)
	await frames(3)
	if DisplayServer.get_name() == "headless":
		target.grab_focus()
		target.pressed.emit()
	else:
		var motion := InputEventMouseMotion.new()
		motion.position = target.get_global_rect().get_center()
		motion.global_position = motion.position
		host.get_viewport().push_input(motion,true)
		for down in [true,false]:
			var event := InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_LEFT
			event.position = motion.position
			event.global_position = event.position
			event.pressed = down
			host.get_viewport().push_input(event,true)
			await frames(2)

func pause_checks(label: String) -> void:
	# Deliver activity performed before the independent observation hold.
	check("settled prior activity "+label,true,shell.ground.retry_activity().ok)
	var before := facts()
	var actions := [core.player_combat._serial,core.interactions._serial]
	var holds: Dictionary = core.gates._holds.duplicate(true)
	await press(KEY_ESCAPE)
	if not pause_order(label,"Resume"): return
	await shot("pause-"+label)
	await press(KEY_TAB)
	check("Tab from Resume goes to Save",true,button("Save").has_focus())
	await press(KEY_ENTER)
	check("Confirm opens Save","save-picker",shell.windows.top().get("window"))
	if shell.windows.top().get("window") != "save-picker": return
	await press(KEY_ESCAPE)
	if not pause_order("Save cancel","Save"): return
	await pad_tap(JOY_BUTTON_DPAD_DOWN)
	check("controller moves from Save to Load",true,button("Load").has_focus())
	await pad_tap(JOY_BUTTON_A)
	check("controller Confirm opens Load","save-picker",shell.windows.top().get("window"))
	if shell.windows.top().get("window") != "save-picker": return
	await pad_tap(JOY_BUTTON_B)
	if not pause_order("Load cancel","Load"): return
	await pause_click("Settings")
	await frames(3)
	check("pointer opens Settings","settings",shell.windows.top().get("window"))
	if shell.windows.top().get("window") != "settings": return
	await press(KEY_ESCAPE)
	if not pause_order("Settings return","Settings"): return
	var stale := button("Resume").pressed.get_connections()[0].callable as Callable
	shell.render()
	stale.call()
	if not pause_order("redraw","Settings"): return
	await pause_click("Resume")
	await frames(3)
	check("Resume releases only menu gates",true,shell.windows.top().is_empty() and core.gates._holds == holds and core.gates.gameplay_input() and not core.gates.simulation())
	await press(KEY_ESCAPE)
	if not pause_order("reopened","Resume"): return
	await press(KEY_ESCAPE)
	check("Escape restores gameplay focus",true,shell.windows.top().is_empty() and host.get_viewport().gui_get_focus_owner() == null and core.gates._holds == holds)
	check("no input leaks",actions,[core.player_combat._serial,core.interactions._serial])
	check("inspection preserves clock, pools and practice",before,facts())

# One actual learned spell and the same controlled release interval as
# magic_seven_cases.active_checks. No fabricated disclosure rows.
func cast_light(expected_groups := 1) -> bool:
	var scope: String = core.snapshot().session
	var actor: String = core.player_actor
	var rows: Array = core.magic.browse(scope,actor).entries.filter(func(e): return e.spell == "starter-light")
	check("one stock Light grant",1,rows.size())
	if rows.size() != 1: return false
	var selected: Dictionary = core.magic.capture(scope,actor,rows[0].id)
	var ready: Dictionary = core.casting.ready(core.magic,selected.intent)
	check("Light ready",true,ready.ok)
	if not ready.ok: return false
	var cast: Dictionary = core.casting.attempt(core.provider,{"session":scope,"actor":actor,"ready":core.casting.ready_context(scope,actor),"origin":"coordinator","sequence":1})
	observations.light = cast
	check("Light admission and release",true,cast.ok and shell.advance_calendar(0.2) and shell.advance_calendar(0.1))
	await frames(3)
	shell.vitals_view.refresh()
	var groups: Array = shell.vitals_view._model.effects.groups
	check("real disclosed groups after Light",expected_groups,groups.size())
	return groups.size() == expected_groups

func messages(label: String, expected: String, code := KEY_H, capture_name := "") -> void:
	var v: Control = shell.status_view
	check(label+" opens summary",["status-info",1,1],[shell.windows.top().get("window"),v.stage,shell.windows.layers().size()])
	if not v.active(): return
	var layer: Dictionary = shell.windows.top()
	check(label+" actual summary and focus",true,v._scroll.get_child(0).text == v.model.summary and v.model.summary.contains("standing") and v._scroll.has_focus())
	check(label+" cursor and input",true,shell.view.requested_mouse_mode == Input.MOUSE_MODE_VISIBLE and not core.gates.gameplay_input())
	if capture_name != "": await shot(capture_name+"-summary")
	await press(code)
	check(label+" same layer and token",layer,shell.windows.top())
	check(label+" layered health",[2,2,expected],[v.stage,v._panels.size(),v._scroll.get_child(0).text])
	if capture_name != "": await shot(capture_name+"-health")
	await press(KEY_ESCAPE)
	check(label+" released",true,shell.windows.top().is_empty() and v.model.is_empty() and v.get_child_count() == 0 and core.gates.gameplay_input() and host.get_viewport().gui_get_focus_owner() == null)

func unpaused() -> void:
	shell.windows.no_ui_pause = true
	await press(KEY_H)
	var view: Control = shell.status_view
	var before: Dictionary = view.model.duplicate(true)
	var clock: int = core.calendar.query().timestamp
	await frames(6)
	check("no UI pause keeps independent simulation",true,core.gates.simulation() and not core.gates.gameplay_input() and core.calendar.query().timestamp > clock)
	await press(KEY_H)
	check("one opening snapshot despite clock",true,view.stage == 2 and view.model == before)
	await press(KEY_ESCAPE)
	shell.windows.no_ui_pause = false
	await press(KEY_H)
	check("menu pause restored",true,not core.gates.simulation() and shell.status_view.stage == 1)
	var replaced: Dictionary = shell.windows.replace(view.layer,"controlled-replacement",func(_layer): return {"ok":true})
	check("replacement clears Status without closing successor",true,replaced.kind == "applied" and view.layer.is_empty() and view.model.is_empty() and not core.gates.gameplay_input())
	if replaced.kind == "applied": shell.windows.close(shell.windows.top().id)
	await frames(3)
	check("replacement releases controls",0,view.get_child_count())

func empty_routes() -> void:
	var composition: Node = host.controller.providers.view_composition
	var original: Dictionary = host.controller.controls.effective()
	var remap := original.duplicate(true)
	remap.actions.vitals.keyboard[0] = {"kind":"key","code":KEY_U}
	check("remapped Vitals",true,shell.action_input.configure(remap))
	for style in ["minimal","labeled"]:
		composition.select("hud_style",style)
		await frames(3)
		key(KEY_H,true); await frames(3)
		key(KEY_H,true); await frames(2); key(KEY_H,false); await frames(2)
		await messages(style+" empty","You are healthy.")
		await press(KEY_I)
		check("old I idle",true,shell.windows.top().is_empty())
		await press(KEY_U)
		check(style+" exact when empty",true,shell.windows.top().get("window") == "vitals_details" and shell.vitals_view._details_scroll.is_visible_in_tree() and shell.vitals_view._details.get_child_count()==4 and composition.configuration.hud_style == style)
		await shot("empty-"+style)
		await press(KEY_ESCAPE)
		check(style+" Back to play",true,shell.windows.top().is_empty() and core.gates.gameplay_input())
	composition.select("hud_style","minimal")
	shell.action_input.configure(original)
	key(KEY_V,true); key(KEY_I,true); key(KEY_H,true); await frames(3)
	key(KEY_H,false); key(KEY_I,false); key(KEY_V,false)
	await messages("H before I before map","You are healthy.")
	await press(KEY_B)
	await press(KEY_I)
	check("Inventory retains I",true,shell.windows.top().get("window") == "inventory" and not shell.vitals_view._details_scroll.is_visible_in_tree())
	await press(KEY_ESCAPE)
	check("no delayed Vitals after Inventory",true,shell.windows.top().is_empty())
	key(KEY_V,true); key(KEY_I,true); await frames(3)
	key(KEY_I,false); key(KEY_V,false)
	check("I wins over Automap","vitals_details",shell.windows.top().get("window"))
	await press(KEY_ESCAPE)
	check("no replay or quick pair",true,shell.windows.top().is_empty() and shell.windows.dispatch_actions(["quicksave","quickload","vitals"]).action == "vitals" and not shell.windows.last_feedback.is_empty())

func device_checks(original: Dictionary) -> void:
	var remap := original.duplicate(true)
	remap.actions.status.controller[0] = {"kind":"button","code":JOY_BUTTON_LEFT_STICK}
	remap.actions.status.controller[1] = {"kind":"trigger","code":JOY_AXIS_TRIGGER_LEFT}
	remap.actions.status.keyboard[1] = {"kind":"mouse","code":MOUSE_BUTTON_XBUTTON1}
	var input: RefCounted = shell.action_input
	var prior: int = input.selected_controller
	input.connection_changed(42,true)
	check("configure selected test pad",true,input.select_controller(42) and input.configure(remap))
	var serials := [core.player_combat._serial,core.interactions._serial]
	await pad_tap(JOY_BUTTON_LEFT_STICK)
	check("pad Status opens summary",1,shell.status_view.stage)
	await pad_tap(JOY_BUTTON_A)
	check("pad Confirm adds health",2,shell.status_view.stage)
	await pad_tap(JOY_BUTTON_B)
	check("pad Back closes both",true,shell.windows.top().is_empty())
	for amount in [0.7,0.9,0.8,0.0]:
		var event := InputEventJoypadMotion.new()
		event.device = 42
		event.axis = JOY_AXIS_TRIGGER_LEFT
		event.axis_value = amount
		host.get_viewport().push_input(event,true)
		await frames(3)
		check("held trigger stays on summary "+str(amount),1,shell.status_view.stage)
	await pad_tap(JOY_BUTTON_LEFT_STICK)
	await pad_tap(JOY_BUTTON_B)
	input.select_controller(prior)
	input.connection_changed(42,false)
	await press(KEY_F7)
	check("HUD hidden",false,core.gates.hud_visible())
	await press(KEY_I)
	check("hidden HUD admits native Details",true,shell.windows.top().get("window") == "vitals_details" and shell.vitals_view._details_scroll.is_visible_in_tree())
	await press(KEY_ESCAPE)
	check("return preserves hidden HUD",true,shell.windows.top().is_empty() and not core.gates.hud_visible())
	await pointer(host.get_viewport_rect().get_center(),MOUSE_BUTTON_XBUTTON1)
	await frames(3)
	check("mouse opens summary despite hidden HUD",1,shell.status_view.stage)
	await press(KEY_B)
	check("Inventory key only advances",2,shell.status_view.stage)
	key(KEY_W,true); await frames(4)
	check("movement quarantined through dismissal",true,shell.windows.top().is_empty() and input.movement().is_zero_approx() and input.pending_count()==0)
	key(KEY_W,false)
	await press(KEY_F7)
	input.configure(original)
	check("no attack or interaction",serials,[core.player_combat._serial,core.interactions._serial])

func inspect_light() -> void:
	var before: Dictionary = core.timed_effects._states[core.player_actor].duplicate(true)
	await press(KEY_H)
	await messages("Light","You are healthy.")
	await press(KEY_I)
	check("stock I opens exact active details","vitals_details",shell.windows.top().get("window"))
	if shell.windows.top().get("window") != "vitals_details": return
	await shot("active-details")
	await press(KEY_ESCAPE)
	var original: Dictionary = host.controller.controls.effective()
	var remap := original.duplicate(true)
	remap.actions.status.keyboard[0] = {"kind":"key","code":KEY_P}
	check("remap Status",true,shell.action_input.configure(remap))
	await press(KEY_H)
	check("old H stays idle",true,shell.windows.top().is_empty())
	await press(KEY_P)
	await messages("mapped Light","You are healthy.",KEY_P)
	await press(KEY_I)
	check("independent Vitals reaches effects","vitals_details",shell.windows.top().get("window"))
	if not select_control("Status"): return
	await frames(3)
	check("Status proceeds to summary",1,shell.status_view.stage)
	await press(KEY_P)
	check("next message is health",2,shell.status_view.stage)
	await press(KEY_ESCAPE)
	shell.action_input.configure(original)
	await device_checks(original)
	if await open_labeled_details(true):
		await press(KEY_ESCAPE)
		restore_game_cursor()
	check("inspection leaves active facts intact",before,core.timed_effects._states[core.player_actor])
func native_continuation() -> void:
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	var slot: Dictionary = await save_named("Status settled continuation")
	check("real settled native generation",false,slot.is_empty())
	await load_slot(slot)
	check("native restored session ready",true,core.snapshot().ready)
	await press(KEY_H)
	check("restored Status uses current scope",core.snapshot().session,shell.status_view.scope)
	check("restored location remains real",true,shell.status_view.model.summary.contains("Privateer's Hold"))
	await press(KEY_H); await press(KEY_H)
