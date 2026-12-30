extends "res://tests/ph_geometry_cases.gd"
const Backdrop = preload("res://tests/paperdoll_review.gd")
## Scoped real PH integration through the ordinary stock controls.
func press(code: Key) -> void:
	key(code,true); await frames(2); key(code,false); await frames(2)
func shot(name: String) -> void:
	if DisplayServer.get_name() != "headless": await capture(host,name)
func pointer(point: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new(); event.button_index = button; event.position = point; event.pressed = true
	host.get_viewport().push_input(event,true); await host.get_tree().process_frame
	event.pressed = false; host.get_viewport().push_input(event,true); await host.get_tree().process_frame
func facts() -> Dictionary:
	return {"time":core.calendar.query().timestamp,"vitals":core.actors.vital_projection(core.snapshot().session,core.player_actor).current,"practice":core.actors.activity_projection(core.snapshot().session,core.player_actor).practice.duplicate()}
var sheet_factory := SheetFactory.new()
var sheet_path := ""
var sheet_profile := {}
class SheetFactory:
	extends RefCounted
	var fail_after_probe := false
	func create() -> Control:
		if fail_after_probe: return null
		var v := preload("res://scripts/ui/character_sheet_view.gd").new(); v.set_meta("review_factory",true); return v
class MissingArt:
	extends RefCounted
	func resolve(_target: String) -> Dictionary: return {"ok":false,"reason":"Controlled missing artwork"}
func result() -> Dictionary:
	var r := super.result(); r.fixture = "ph-character-v1"; return r
func install_sheet() -> void:
	var root: String = host.controller.mods.root
	var package := manifest("sheet.fixture"); package.content = ["sheet.json"]; package.capabilities = ["data.character-sheet-profile-v1"]
	write(root.path_join("Mods/Sheet/mod.json"),JSON.stringify(package))
	sheet_profile = JSON.parse_string(FileAccess.get_file_as_string("res://content/ui/character_sheet.json")).entries[0].value
	sheet_profile.view = "sheet.fixture"; sheet_profile.labels.history = "Origins"
	if stage == "mod": sheet_profile.values.level[2] = 1
	sheet_profile.attributes.reverse()
	sheet_path = root.path_join("Mods/Sheet/sheet.json")
	var candidate := sheet_profile.duplicate(true)
	if stage == "invalid": candidate.doll = [250,0,120,184]
	write(sheet_path,JSON.stringify({"domain":"ui.character","path":"profiles","operation":"patch","entries":[{"id":"default","value":candidate}]}))
	if stage in ["mod","skill-mod"]:
		var catalog := [row("label.gold","en","Coins","replace","en","",false,false,false,"character"),
			row("hint.gold","en","Inspect your bank accounts.","add","en","",false,false,false,"character")]
		if stage == "skill-mod":
			catalog.append(row("label.attribute.luck","en","Destinée","replace","en","",false,false,false,"character"))
		write(root.path_join("Mods/Sheet/text.csv"),csv(catalog))
		package.content.append("text.csv"); package.capabilities.append("text-catalog-v1")
		var details: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/ui/character_details.json")).entries[0].value
		details.attributes.strength.title = "MIGHT"
		for id in details.skill_attributes: details.skill_attributes[id] = "luck"
		write(root.path_join("Mods/Sheet/details.json"),JSON.stringify({"domain":"ui.character","path":"profiles","operation":"patch","entries":[{"id":"details","value":details}]}))
		package.content.append("details.json"); write(root.path_join("Mods/Sheet/mod.json"),JSON.stringify(package))
		if stage == "skill-mod":
			var layout := {"maximum_width":224,"maximum_height":80,"line_height":12,"padding":16}
			write(root.path_join("Overrides/skills.json"),JSON.stringify({"domain":"ui.character","path":"profiles","operation":"patch","entries":[
				{"id":"details","value":{"layout":layout}},{"id":"default","value":{"recent_skill_color":"#77eeaa"}}]}))
	if stage != "invalid":
		var controls: Dictionary = sheet_profile.controls.duplicate(true); controls.history = [70,165,64,12]
		write(root.path_join("Overrides/sheet.json"),JSON.stringify({"domain":"ui.character","path":"profiles","operation":"patch","entries":[{"id":"default","value":{"controls":controls}}]}))
	host.controller.mods.rescan(); host.controller.mods.edit("sheet.fixture","toggle")
	check("package-attested Character factory staged",true,host.controller.providers.character_views.stage("sheet.fixture","1.0.0",sheet_factory.create).ok)
func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage
	var review: RefCounted
	if stage.begins_with("doll-"):
		return await Backdrop.new().review(self,fixture)
	if stage.begins_with("review"):
		review = preload("res://tests/character_sheet_mod_review.gd").new(); review.install(self)
	if stage in ["mod","invalid","factory","skill-mod"]: install_sheet()
	host.controller.select_folder(fixture.classic_source)
	if review != null: return await review.run(fixture)
	if stage == "invalid":
		check("invalid sheet geometry rejects before publication",false,host.controller.prepared_content.ok)
		check("invalid sheet has no DATA ticket",true,host.controller.providers.definitions.content_ticket() < 0)
		var invalid := {"padding":14,"line_height":7,"maximum_height":180,"maximum_width":304}
		write(sheet_path,JSON.stringify({"domain":"ui.character","path":"profiles","operation":"patch","entries":[
			{"id":"default","value":sheet_profile},{"id":"details","value":{"layout":invalid}}]}))
		host.controller.mods.rescan(); host.controller.check_content()
		check("invalid skill geometry also rejects atomically",true,not host.controller.prepared_content.ok and host.controller.providers.definitions.content_ticket()<0)
		write(sheet_path,JSON.stringify({"domain":"ui.character","path":"profiles","operation":"patch","entries":[{"id":"default","value":sheet_profile}]}))
		host.controller.mods.rescan(); host.controller.check_content()
		check("corrected profile publishes atomically",true,host.controller.prepared_content.ok); return result()
	check("real composition publishes",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok: observations.failure = host.controller.prepared_content; return result()
	host.controller.continue_to_menu("run"); host.render(); shell.synchronize_startup()
	if stage in ["popup","skill-mod"] and not fixture.interactive: shell.focus_changed(true)
	start_scenario(); await wait_entry(); await frames(5)
	check("actual PH entry ready",true,core.snapshot().ready)
	if not core.snapshot().ready: return result()
	if stage in ["popup","skill-mod"] and not fixture.interactive: shell.focus_changed(true)
	var scope: String = core.snapshot().session
	var hold: int = core.gates.acquire("sheet-review",scope,["simulation"])
	var before := facts()
	observations.preparation = host.controller.providers.preparation_timings.duplicate()
	if stage == "logic":
		check("large admitted whole-kg capacity displays exactly",9007199254740991,preload("res://scripts/ui/character_sheet_model.gd").kilograms(9007199254740991,1000000000))
		check("large finer quantum floors without multiplication overflow",9007199254740,preload("res://scripts/ui/character_sheet_model.gd").kilograms(9007199254740991,1000000))
		# Complete real adapter/content composition; one demanding job at a time
		# for this observational point-read measurement. No invented time budget.
		var art: RefCounted = host.controller.providers.inventory_art
		observations.art_before = art.measurements.duplicate()
		var started := Time.get_ticks_usec()
		var first: Dictionary = preload("res://scripts/ui/character_sheet_model.gd").read(shell)
		var warm := Time.get_ticks_usec()
		observations.cold = [warm-started,first.pose.get("build_usec"),art.measurements.duplicate(),art._doll_sources.keys()]
		var builds: int = host.controller.providers.inventory_art.doll_compositor.builds
		var reads_ok: bool = first.ok
		for i in 100: reads_ok = preload("res://scripts/ui/character_sheet_model.gd").read(shell).ok and reads_ok
		observations.warm = [Time.get_ticks_usec()-warm,art.measurements.duplicate(),builds]
		check("repeat sheet reads do not decode again",observations.cold[2],art.measurements)
		observations.point_queries = {"count":101,"elapsed_usec":Time.get_ticks_usec()-started,"residents":core.enemies.sensory_roster(scope).size(),"content":core.actors.definitions.content_ticket()}
		check("real repeated sheet reads remain current",true,reads_ok)
		check("repeated reads reuse current paper-doll composition",builds,host.controller.providers.inventory_art.doll_compositor.builds)
		var place: Dictionary = core.world.spatial.location_classification(scope)
		started = Time.get_ticks_usec()
		for i in 100:
			var current: Dictionary = core.world.spatial.location_classification(scope)
			if current!=place: reads_ok = false
		observations.place_100_us = Time.get_ticks_usec()-started
		check("stable WORLD input",true,reads_ok and place.get("region")==17 and place.get("area")=="dungeon")
	if stage == "factory": sheet_factory.fail_after_probe = true
	await press(KEY_N)
	if stage == "factory":
		check("failed runtime factory offers recovery","character-view-recovery",shell.windows.top().get("window"))
		shell.render(); select_control("Use built-in Character Sheet for this opening"); shell.render(); await frames(2)
	var view: Control = shell.character_view
	check("documented N opens Character Sheet","character-sheet",shell.windows.top().get("window"))
	if not view.active(): observations.reason = shell.message; return result()
	check("full screen hides HUD",true,core.gates.blocked("hud"))
	check("opening does not change gameplay facts",before,facts())
	check("all semantic main controls present",22,view.buttons.size())
	var bounds_ok := true
	for id in view.model.profile.controls:
		var rect: Array = view.model.profile.controls[id]
		if view.buttons[id].size != Vector2(rect[2],rect[3]): bounds_ok = false
	check("native theme minimums do not enlarge classic hit regions",true,bounds_ok)
	var captions_fit := true
	for button: Button in view.buttons.values():
		for child in button.get_children():
			if child is Label and not button.get_global_rect().encloses(child.get_global_rect()): captions_fit = false
	check("replacement caption surfaces stay inside their controls",true,captions_fit)
	check("actual name reaches sheet",core.actors.sheet_projection(scope,core.player_actor).identity.name,view._values.name.text)
	check("fatigue uses owner scale",str(int(view.model.facts.current.fatigue/view.model.facts.fatigue_scale))+"/"+str(int(view.model.facts.maximum.fatigue/view.model.facts.fatigue_scale)),view._values.fatigue.text)
	check("equipment paper-doll reuses inventory compositor",true,view.model.pose.get("ok",false) and view._canvas.has_node("PaperDoll"))
	if stage in ["logic","preview"] and view.model.pose.get("ok",false):
		Backdrop.stock(self,view.model.pose)
	check("real gold available",true,view.model.money.get("ok",false) and view.model.values.gold != "?")
	check("real encumbrance available",false,view.model.values.encumbrance.contains("?"))
	check("mouse mode starts without focus border",0,view.buttons.history.get_theme_stylebox("focus").border_width_left)
	check("canvas covers fitted viewport",true,view._canvas.get_global_rect().get_center().distance_to(host.get_viewport_rect().get_center()) < 1 and view._canvas.scale.x > 1)
	if stage == "skill-mod":
		await skill_override(view)
		view.close()
		check("normal close acknowledges tint",true,core.actors.sheet_projection(scope,core.player_actor).recent_skills.is_empty())
		core.gates.release(hold,"sheet-review")
		await return_title()
		return result()
	if stage == "popup":
		if fixture.interactive:
			core.gates.release(hold,"sheet-review")
			view.activate("primary")
			while is_instance_valid(host): await host.get_tree().process_frame
		await popup_clicks(view)
		check("popup inspection preserves owner state",before,facts())
		view.close()
		core.gates.release(hold,"sheet-review")
		await return_title()
		return result()
	if stage == "hover":
		await hover_checks(view)
		core.gates.release(hold,"sheet-review")
		await return_title()
		return result()
	if stage == "mod":
		check("catalog names the Gold target","Coins",view.buttons.gold.get_meta("accessible_label"))
		check("catalog redraws Gold caption",true,all_text(view.buttons.gold).contains("Coins:"))
		await hover_check(view.buttons.gold,"mod-gold","Inspect your bank accounts.")
		check("clipped Level value remains readable",view.model.values.level,view.buttons.level.get_tooltip())
		check("reordered attribute expands to mod title","MIGHT",view.buttons["attribute/strength"].get_tooltip())
	await shot("character-sheet")
	if DisplayServer.get_name() == "headless":
		# Match the maintained Rest fixture: headless has no native pointer hit
		# surface. The independent rendered command verifies real GUI picking.
		view.buttons.name.pressed.emit()
		check("headless Name control signal opens the input prompt","rename",view._popup_kind)
	else:
		await pointer(view.buttons.name.get_global_rect().get_center())
		check("actual Name hit region opens the input prompt","rename",view._popup_kind)
	view.dismiss()
	if stage in ["mod","factory"]:
		check("loose geometry wins through actual control",Vector2(70,165),view.buttons.history.position)
		check("package caption reaches actual control","Origins",view.buttons.history.get_meta("accessible_label"))
		check("attribute reorder preserves stable identity",float(view.model.profile.attribute_rect[1]+7*view.model.profile.attribute_step),view.buttons["attribute/strength"].position.y)
		check("requested replacement or explicit fallback",true,view.get_meta("review_factory",false) if stage == "mod" else view.get_meta("provider") == "stock.character-v1")
	await press(KEY_TAB)
	check("keyboard navigation enables focus border",1,view.buttons.history.get_theme_stylebox("focus").border_width_left)
	view.activate("primary")
	check("primary dialog uses current career group",view.model.facts.groups.primary.size(),view._popup_buttons.size())
	var first_id: String = view.model.facts.groups.primary[0]
	check("skill rows show effective percentage",str(view.model.facts.skills[first_id].live)+"%",view._popup_buttons[0].get_child(1).text)
	check("skill rows use resolved governing attribute",view.text("attribute."+view.model.details.skill_attributes[first_id]),view._popup_buttons[0].get_child(2).text)
	await shot("character-primary-skills")
	var old_skill: Button = view._popup_buttons[0]
	var modified: bool = view.model.facts.skills[first_id].live != view.model.facts.skills[first_id].permanent
	old_skill.pressed.emit()
	check("ordinary skill row dismisses; modified row exposes details","info" if modified else "",view._popup_kind)
	var detail: Control = view._popup; old_skill.pressed.emit()
	check("stale skill callback cannot replace current detail",true,detail == view._popup)
	await pointer(Vector2(4,4)); check("outside click dismisses child only",true,view.active() and not is_instance_valid(view._popup))
	view.activate("major"); await frames(2); await press(KEY_ENTER)
	check("keyboard confirms ordinary grouped skill row","",view._popup_kind); view.dismiss()
	view.stat("attributes","strength"); await press(KEY_ESCAPE)
	check("Esc dismisses detail without closing sheet",true,view.active() and not is_instance_valid(view._popup))
	view.activate("health"); check("health uses qualified Status condition projection","You are healthy.",view._scroll.get_child(0).get_child(0).text); view.dismiss()
	view.activate("spellbook"); await frames(2)
	check("Spellbook opens the real selector",true,shell.spellbook_view.active())
	shell.spellbook_view.close(); await frames(3)
	view.activate("log")
	var journal: Control = core.quests.journal.view
	check("Log opens journal",true,is_instance_valid(journal) and journal.active())
	if is_instance_valid(journal): journal.back()
	await frames(3)
	check("journal returns to sheet",true,view.active())
	for id in ["level","gold","affiliations","history"]:
		view.activate(id); check("button opens truthful details: "+id,true,is_instance_valid(view._popup)); view.dismiss()
	if is_instance_valid(core.world.readables._view) and core.world.readables._view.active():
		core.world.readables._view.buttons.exit.pressed.emit()
		await frames(3)
	await dialog_cases(view)
	view.activate("inventory"); await frames(2); shell.render()
	check("Inventory navigation opens real admitted view","inventory",shell.windows.top().get("window"))
	shell.inventory_view.close(); await frames(3)
	check("closing Inventory returns to Character Sheet",true,view.active())
	if stage in ["preview","logic"]:
		view.activate("health"); shell.request("return"); shell.render(); await frames(2)
		check("CORE confirmation covers sheet","confirmation",core.snapshot().phase)
		var covered := InputEventMouseButton.new(); covered.pressed = true; covered.button_index = MOUSE_BUTTON_LEFT
		check("covered sheet yields confirmation input",false,view.route(covered))
		select_control("Keep Playing"); shell.render(); await frames(2)
		check("cancel returns to same child popup",true,view.active() and is_instance_valid(view._popup)); view.dismiss()
		var selected: int = shell.action_input.selected_controller
		shell.action_input._connected[77] = true; shell.action_input.selected_controller = 77
		view.buttons.primary.grab_focus()
		var joy := InputEventJoypadButton.new(); joy.device = 77; joy.button_index = JOY_BUTTON_A; joy.pressed = true
		view.route(joy); joy.pressed = false; view.route(joy)
		check("simulated selected controller opens skill list","skills",view._popup_kind)
		joy.button_index = JOY_BUTTON_B; joy.pressed = true; view.route(joy); joy.pressed = false; view.route(joy)
		check("simulated Back closes child only",true,view.active() and not is_instance_valid(view._popup))
		view.buttons.gold.grab_focus()
		joy.button_index = JOY_BUTTON_A; joy.pressed = true; view.route(joy); joy.pressed = false; view.route(joy)
		await frames(2)
		check("controller confirms empty accounts",true,view._popup_kind == "banking" and all_text(view._popup).contains("None"))
		await pointer(Vector2(4,4))
		check("outside click dismisses accounts",true,view.active() and not is_instance_valid(view._popup))
		shell.action_input._connected.erase(77); shell.action_input.selected_controller = selected
	if stage in ["preview","logic"]: await rename_cases(view)
	view.close()
	check("close releases sheet snapshot",{},view.model)
	check("independent simulation hold survives",false,core.gates.simulation())
	if stage == "factory":
		await press(KEY_N)
		check("fallback is scoped to one opening","character-view-recovery",shell.windows.top().get("window"))
		shell.render(); select_control("Cancel"); shell.render()
		check("factory cancellation releases recovery window",true,shell.windows.top().is_empty())
	else:
		shell.windows.no_ui_pause = true; await press(KEY_N)
		check("no-UI-pause adds no simulation hold",false,core.gates.blocked_except("simulation","sheet-review",scope))
		view.close(); shell.windows.no_ui_pause = false
		var map: Dictionary = host.controller.controls.effective(); var remapped := map.duplicate(true); remapped.actions.character.keyboard[0] = {"kind":"key","code":KEY_P}
		shell.action_input.configure(remapped)
		await press(KEY_N); check("old key inactive after remap",false,view.active())
		await press(KEY_P); check("remapped key opens",true,view.active())
		await press(KEY_P); check("remapped key closes",false,view.active()); shell.action_input.configure(map)
	if stage in ["preview","logic"]:
		var art: RefCounted = host.controller.providers.character_art
		host.controller.providers.character_art = MissingArt.new()
		check("controlled missing artwork rejects opening",false,shell.open_character().ok)
		check("art failure creates no window or pause token",true,shell.windows.top().is_empty() and not core.gates.blocked_except("simulation","sheet-review",scope))
		host.controller.providers.character_art = art
	core.gates.release(hold,"sheet-review")
	if stage == "logic":
		await native_continuation()
		check("renamed character survives actual native load","Renamed Explorer",core.actors.sheet_projection(core.snapshot().session,core.player_actor).identity.name)
	if fixture.get("interactive",false):
		await press(KEY_N)
		while is_instance_valid(host): await host.get_tree().process_frame
	await return_title()
	check("retirement releases Character Sheet",true,view.model.is_empty() and view.scope.is_empty())
	return result()
func skill_override(view: Control) -> void:
	var definitions: RefCounted = core.actors.definitions
	var fields: Dictionary = definitions.query("ui.character","profiles","details").record.fields
	check("installed mapping, loose layout, locked session",["sheet.fixture","@loose","locked"],
		[fields.skill_attributes.provider,fields.layout.provider,definitions.preparation_gate().kind])
	var gains := {"axe":true}
	core.actors._actors[core.player_actor].record.progression.recent_skills = gains
	await pointer(view.buttons.primary.get_global_rect().get_center())
	await frames(4)
	if view._popup_buttons.is_empty(): check("package skill controls",true,false); return
	var first: Button = view._popup_buttons.front()
	var stat: Label = first.get_child(2)
	check("localized mapped attribute uses small-ui",["Destinée",true],[stat.text,stat.get_theme_font("font") == host.controller.providers.presentation.font("small-ui")])
	check("loose recent color across all cells",true,first.get_children().all(func(cell): return cell.get_theme_color("font_color")==Color("77eeaa")))
	check("configured row pitch",11.0,first.size.y)
	await shot("override-primary")
	await press(KEY_ESCAPE)
	check("popup Back preserves recent mark",true,gains.has("axe"))
	await pointer(view.buttons.miscellaneous.get_global_rect().get_center())
	await frames(4)
	if view._popup_buttons.is_empty(): check("package Miscellaneous",true,false); return
	var last: Button = view._popup_buttons.back()
	var bar: VScrollBar = view._scroll.get_v_scroll_bar()
	check("alternate two-column limit and scroll",true,bar.visible and view._popup.size.x <= 224 and view._popup.size.y == 80)
	check("localized rows wrap within hit targets",true,view._popup_buttons.all(func(b):
		return b.get_children().all(func(cell): return Rect2(Vector2.ZERO,b.size).encloses(cell.get_rect()))))
	await shot("override-misc")
	await pointer(view._scroll.get_global_rect().get_center(),MOUSE_BUTTON_WHEEL_DOWN)
	check("wheel keeps skill list",true,view._popup_kind=="skills" and view._scroll.scroll_vertical>0)
	last.grab_focus()
	await frames(4)
	check("focused last target visible",true,view._scroll.get_global_rect().grow(0.1).encloses(last.get_global_rect()))
	await shot("override-last")
	await pointer(last.get_global_rect().get_center())
	check("last target closes list","",view._popup_kind)
	check("recent survives child dismissal",true,gains.has("axe"))

func skill_panels(view: Control) -> void:
	for group in ["primary","major","minor","miscellaneous","primary"]:
		var id: String = group if not observations.has("rows-"+group) else "reopen"
		var start := Time.get_ticks_usec()
		await pointer(view.buttons[group].get_global_rect().get_center())
		var elapsed := Time.get_ticks_usec()-start
		await frames(4)
		check("viewport opens "+id,"skills",view._popup_kind)
		if view._popup_buttons.is_empty(): return
		var first: Button = view._popup_buttons.front()
		var last: Button = view._popup_buttons.back()
		var percent: Label = first.get_child(1)
		var pitch: float = view._popup_buttons[2 if group == "miscellaneous" else 1].position.y-first.position.y
		var bar: VScrollBar = view._scroll.get_v_scroll_bar()
		observations["rows-"+id] = {"two_frame_us":elapsed,"font":percent.get_theme_font("font").get_font_name(),
			"locale":host.controller.providers.presentation.locale,"ui_scale":view._scale,"viewport":str(host.get_window().size),
			"transform":str(view._canvas.get_screen_transform()),"panel":str(view._popup.size),
			"bounds":str(view._popup.get_screen_transform()*Rect2(Vector2.ZERO,view._popup.size)),
			"first":str(first.get_rect()),"last":str(last.get_rect()),"pitch":pitch,"label":str(percent.get_rect()),
			"rows":view._popup_buttons.map(func(b): return b.get_meta("accessible_label")),"bar":bar.visible}
		var expected := Vector2(286,110) if group == "miscellaneous" else Vector2(154,44 if group == "primary" else 66)
		check("DFU tile fit "+id,[expected,7.0,false],[view._popup.size,pitch,bar.visible])
		check("tab stops "+id,[0.0,85.0,112.0],first.get_children().map(func(cell): return cell.position.x))
		check("last target fully visible "+id,true,view._scroll.get_global_rect().grow(0.01).encloses(last.get_global_rect()))
		check("all hit rows contain ink "+id,true,view._popup_buttons.all(func(b):
			return b.get_children().all(func(cell): return Rect2(Vector2.ZERO,b.size).encloses(cell.get_rect()) and cell.get_line_count()==1)))
		if group == "miscellaneous": check("odd second column",[23,136.0,0.0],[view._popup_buttons.size(),view._popup_buttons[1].position.x,last.position.x])
		if group == "major":
			var damage: Dictionary = core.physical.hand_damage_projection(view.scope,view.model.actor)
			check("hand footer reads COMBAT",true,damage.ok and all_text(view._popup).contains("%d-%d"%damage.range))
		await shot("rows-"+id)
		await pointer(last.get_global_rect().get_center())
		check("last row dismisses "+id,"",view._popup_kind)
		if is_instance_valid(view._popup): view.dismiss()

	# Controlled display inputs only. Restore before any further gameplay.
	var actor: Dictionary = core.actors._actors[core.player_actor]
	var axe: Dictionary = actor.derived.skills.axe
	var prior: int = axe.live
	axe.live = 100
	await pointer(view.buttons.primary.get_global_rect().get_center())
	await frames(3)
	if view._popup_buttons.is_empty():
		axe.live = prior
		check("modified list opens",true,false)
		return
	var target: Button = view._popup_buttons.front()
	var value: Label = target.get_child(1)
	check("three-digit live skill fits",["100%",1],[value.text,value.get_line_count()])
	await shot("rows-100")
	await pointer(target.get_global_rect().get_center())
	check("modified row opens permanent detail","info",view._popup_kind)
	axe.live = prior
	await press(KEY_ESCAPE)
	var previous: int = shell.action_input.selected_controller
	shell.action_input._connected[77] = true
	shell.action_input.selected_controller = 77
	view.buttons.primary.grab_focus()
	for expected_kind in ["skills",""]:
		var pad := InputEventJoypadButton.new()
		pad.device = 77
		pad.button_index = JOY_BUTTON_A
		for down in [true,false]:
			pad.pressed = down
			host.get_viewport().push_input(pad,true)
			await frames(3)
		check("controller confirms focused group or row",expected_kind,view._popup_kind)
	shell.action_input._connected.erase(77)
	shell.action_input.selected_controller = previous
	if DisplayServer.get_name() != "headless":
		# Draw actual isolated and stacked FONT0003 labels at 1:1 and
		# the fitted display scale, separate from the stock captures.
		var sample := Control.new()
		view.add_child(sample)
		sample.z_index = 100
		for factor: Vector2 in [Vector2.ONE,view._canvas.scale]:
			var strip := ColorRect.new()
			strip.color = Color("957044")
			strip.size = Vector2(160,44)
			strip.scale = factor
			strip.position.y = 10 if factor == Vector2.ONE else 64
			sample.add_child(strip)
			for pitch in [0,6,7,8]:
				for row in (1 if pitch == 0 else 3):
					view.ink(strip,"100%",Rect2(5 if pitch == 0 else (pitch-5)*38,8+pitch*row,26,8))
		await shot("pitch-comparison")
		sample.queue_free()

func popup_clicks(view: Control) -> void:
	await skill_panels(view)
	# Use viewport input at the actual scaled bounds, including the space
	# between the parchment and the clipped list of interactive rows.
	for id in ["primary","level","attribute/strength"]:
		for edge in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
			if id == "attribute/strength": view.stat("attributes","strength")
			else: view.activate(id)
			await frames(3)
			if not is_instance_valid(view._popup): check("opened "+id,true,false); return
			var panel: Rect2 = view._popup.get_global_rect()
			var inner: Rect2 = view._scroll.get_global_rect()
			var point: Vector2 = panel.get_center()+edge*(panel.size+inner.size)/4.0
			if not panel.has_point(point) or inner.has_point(point): check("inside padding "+id,true,false); return
			if edge == Vector2.LEFT:
				observations[id] = {"panel":str(panel),"inner":str(inner),"scale":str(view._canvas.scale)}
				if id == "primary": await shot("parchment-skills")
			await pointer(point)
			check(id+" parchment "+str(edge)+" dismisses only popup",true,view.active() and not is_instance_valid(view._popup))
			if not view.active(): return
			if is_instance_valid(view._popup): view.dismiss()
	view.activate("level"); await frames(3)
	check("stock Level is a plain progress message",true,view._popup_buttons.is_empty() and all_text(view._popup).contains("Progress made to the next level: 86%"))
	view.dismiss()
	# Exercise the optional long page directly here. The package route in
	# ph_progression_cases verifies its opt-in and native button.
	view.progression.requirements()
	if view._popup_kind != "requirements": return
	await frames(3)
	var bar: VScrollBar = view._scroll.get_v_scroll_bar()
	check("requirements scrollbar visible",true,bar.is_visible_in_tree())
	if not bar.is_visible_in_tree(): return
	await pointer(view._scroll.get_global_rect().get_center(),MOUSE_BUTTON_WHEEL_DOWN)
	check("wheel scrolls without dismissing",true,view._popup_kind == "requirements" and view._scroll.scroll_vertical > 0)
	if view._popup_kind != "requirements": return
	await pointer(bar.get_global_rect().get_center())
	check("scrollbar stays interactive","requirements",view._popup_kind)
	if view._popup_kind != "requirements": return
	await pointer(view._scroll.get_global_rect().get_center())
	check("plain requirements text dismisses","",view._popup_kind)
	if is_instance_valid(view._popup): view.dismiss()
	view.progression.requirements()
	if view._popup_kind != "requirements": check("requirements reopen",true,false); return
	await frames(3)
	await pointer(view._popup.get_global_rect().position+Vector2(3,3))
	check("requirements corner dismisses","",view._popup_kind)
	view.activate("level"); await frames(3)
	await pointer(view.buttons.name.get_global_rect().get_center())
	check("outside click cannot open the editor behind the popup","",view._popup_kind)
	view.activate("primary"); await frames(3)
	var row: Button = view._popup_buttons[0]
	var clicks := [0]
	row.pressed.connect(func(): clicks[0] += 1)
	await pointer(row.get_global_rect().get_center())
	check("skill row still receives exactly one native click",[1,""],[clicks[0],view._popup_kind])
	view.activate("major"); await frames(3); await press(KEY_ENTER)
	check("reopened list retains keyboard focus and confirm","",view._popup_kind)
	view.activate("name"); await frames(3)
	await pointer(view._popup.get_global_rect().position+Vector2(3,3))
	check("name editor retains explicit cancel","rename",view._popup_kind)
	await press(KEY_ESCAPE)
	check("cancel returns to sheet",true,view.active() and not is_instance_valid(view._popup))

func hover_check(target: Control, id: String, expected := "") -> void:
	check(id+" resolved hover",expected,target.get_tooltip())
	if DisplayServer.get_name() == "headless": return
	var viewport := host.get_viewport()
	var motion := InputEventMouseMotion.new()
	motion.position = target.get_global_rect().get_center(); motion.global_position = motion.position
	viewport.push_input(motion,true)
	var delay: float = ProjectSettings.get_setting("gui/timers/tooltip_delay_sec",0.5)
	await host.get_tree().create_timer(delay+0.2).timeout
	check(id+" real GUI pick after delay",true,viewport.gui_get_hovered_control() == target)
	var tips := viewport.find_children("*","PopupPanel",true,false).filter(func(p): return p.visible)
	check(id+" delayed popup",0 if expected.is_empty() else 1,tips.size())
	await shot("hover-"+id)
func hover_click(target: Button) -> void:
	if DisplayServer.get_name() == "headless": target.pressed.emit()
	else: await pointer(target.get_global_rect().get_center())
	await frames(3)
func hover_checks(view: Control) -> void:
	var before := facts()
	for id in view.model.profile.controls:
		check("named sheet action "+id,view.text(id),view.buttons[id].get_meta("accessible_label"))
		check("quiet sheet action "+id,"",view.buttons[id].get_tooltip())
	for id: String in ["gold","level"]:
		var target: Button = view.buttons[id]
		check("visible value "+id,view.model.values[id],view._values[id].text)
		check("no overlapping value hint "+id,"",view._values[id].get_tooltip())
		await hover_check(target,"sheet-"+id)
		for keyboard in [false,true]:
			if keyboard:
				target.grab_focus(); await press(KEY_ENTER)
			else: await hover_click(target)
			var body := all_text(view._popup) if is_instance_valid(view._popup) else ""
			var expected: String = "None" if id == "gold" else "Progress made to the next level: 86%"
			check(id+(" Enter" if keyboard else " button")+" opens details",true,body.contains(expected))
			if not is_instance_valid(view._popup): return
			if not keyboard: await shot("detail-"+id)
			await press(KEY_ESCAPE)
			check("dismiss "+id+" returns to sheet",true,view.active() and not is_instance_valid(view._popup))
	await hover_check(view.buttons["attribute/strength"],"attribute",view.model.details.attributes.strength.title)
	await press(KEY_B)
	var inventory: RefCounted = shell.inventory_view
	check("stock Inventory opened from sheet",true,inventory.active() and inventory._classic)
	if not inventory.active() or not inventory._classic: return
	for id in ["filter-equipment","filter-magic","filter-misc","filter-ingredients","mode-info","mode-equip","mode-remove","mode-use","gold","exit"]:
		check("quiet named Inventory control "+id,true,inventory.buttons[id].get_tooltip().is_empty() and not inventory.buttons[id].get_meta("accessible_label").is_empty())
	check("Inventory keeps unavailable reason",true,inventory.buttons.wagon.get_tooltip().contains("unavailable"))
	var items: Array = inventory.buttons.keys().filter(func(id): return id.begins_with("item-carried-"))
	check("Inventory keeps carried item details",true,not items.is_empty() and not inventory.buttons[items[0]].get_tooltip().is_empty())
	await hover_check(inventory.buttons["mode-use"],"inventory-use")
	await hover_click(inventory.buttons["mode-use"])
	check("Use still selects its action","use",inventory.mode)
	await press(KEY_ESCAPE); await press(KEY_F)
	var book: Control = shell.spellbook_view
	check("stock Spellbook opened from sheet",true,book.active() and not book._rows.is_empty())
	if not book.active() or book._rows.is_empty(): return
	for id in book.buttons:
		check("named spell action "+id,book.phrase("labels",id),book.buttons[id].get_meta("accessible_label"))
		check("quiet spell action "+id,"",book.buttons[id].get_tooltip())
	book.highlight(book._rows[0].id)
	await hover_check(book.buttons.forget,"spellbook-delete")
	await hover_click(book.buttons.forget)
	check("Delete opens confirmation",true,book.modal() and book._popup_buttons.has("no"))
	if not book._popup_buttons.has("no"): return
	await hover_check(book._popup_buttons.no,"spellbook-no")
	await hover_click(book._popup_buttons.no)
	check("No keeps selected spell",true,not book.modal() and not book.intent.is_empty())
	check("icon keeps its action",true,not book._icon_button.get_tooltip().is_empty())
	await hover_click(book._icon_button)
	check("icon chooser opened",true,book._popup_buttons.has("cancel"))
	if not book._popup_buttons.has("cancel"): return
	check("icon number resolves in shipped catalog",true,Catalog.lookup(core.magic.definitions,"spellbook","labels.icon_number","en").ok)
	check("icon choices retain names","Spell icon 1",book._popup.choice_buttons[0].get_tooltip())
	await hover_check(book._popup_buttons.cancel,"icon-cancel")
	await hover_click(book._popup_buttons.cancel)
	check("Cancel returns to book",false,book.modal())
	await press(KEY_ESCAPE); await press(KEY_ESCAPE); await press(KEY_R)
	var rest: Control = shell.rest_view
	check("Rest choices available",true,rest.active() and rest.buttons.has("timed"))
	if not rest.buttons.has("timed"): return
	var timed: Button = rest.buttons.timed
	check("Rest retains resolved caption",rest.label("timed"),timed.get_meta("accessible_label"))
	rest.choice_hint(timed,{"kind":"blocked","reason":"restricted"})
	check("blocked choice explains refusal",true,timed.get_tooltip().contains(rest.message("restricted")))
	await host.get_tree().create_timer(0.35).timeout
	await hover_check(timed,"rest-timed")
	await hover_click(timed)
	check("timed prompt keeps entry guidance",true,rest.prompt and rest._edit.get_tooltip().contains("Enter"))
	await press(KEY_ESCAPE); await press(KEY_ESCAPE)
	check("Back closes without starting Rest",true,not rest.active() and not core.rest.active())
	check("inspection preserved owner state",before,facts())
func rename_cases(view: Control) -> void:
	var actor: Dictionary = core.actors.sheet_projection(view.scope,view.model.actor)
	view.activate("name"); view._edit.text = "   "; view.submit_name()
	check("name field does not truncate code points",0,view._edit.max_length)
	check("raw multiline paste rejects without normalization",false,view._edit.paste_candidate("bad\nname").ok)
	await shot("character-rename")
	check("blank name rejected without closing edit",true,is_instance_valid(view._edit) and view.model.values.name == actor.identity.name)
	view._edit.text = "x".repeat(32); view.submit_name()
	check("grapheme limit enforced by CHAR",actor.identity.name,core.actors.sheet_projection(view.scope,view.model.actor).identity.name)
	view._edit.text = "Renamed Explorer"; await press(KEY_ENTER)
	check("native Enter commits validated rename","Renamed Explorer",view._values.name.text)
	var renamed: Dictionary = core.actors.sheet_projection(view.scope,view.model.actor)
	check("rename preserves biography and character identity",actor.identity.biography,renamed.identity.biography)
	check("rename preserves permanent/live skills",actor.skills,renamed.skills)
	check("stale rename callback rejects",false,core.actors.rename(view.scope,view.model.actor,actor.revision,view.model.content,"Stale Name").ok)
	view.activate("name"); view._edit.text = "Cancelled Name"; await press(KEY_ESCAPE)
	check("cancel preserves name","Renamed Explorer",core.actors.sheet_projection(view.scope,view.model.actor).identity.name)
	view.activate("name"); var old_edit: LineEdit = view._edit; view.dismiss(); view.activate("name"); view._edit.text = "Unsubmitted Name"
	old_edit.text_submitted.emit("Old callback")
	check("stale name callback cannot commit a newer draft","Renamed Explorer",core.actors.sheet_projection(view.scope,view.model.actor).identity.name)
	view.dismiss()
func all_text(node: Node) -> String:
	var text: String = node.text+"\n" if node is Label else ""
	for child in node.get_children(): text += all_text(child)
	return text
func dialog_cases(view: Control) -> void:
	var before := facts()
	var data: Dictionary = view.model.details
	var Validator = preload("res://scripts/data/character_details.gd")
	check("stock/installed details validate","",Validator.validate(data))
	var broken := data.duplicate(true); broken.skill_attributes.axe = "unpublished"
	check("unknown skill display attribute rejects",false,Validator.validate(broken).is_empty())
	broken = data.duplicate(true); broken.templates.erase("empty")
	check("pre-ECON complete replacement remains valid","",Validator.validate(broken))
	broken.templates.empty = "{unsupported}"
	check("malformed account text rejects",false,Validator.validate(broken).is_empty())
	broken = data.duplicate(true); broken.templates.rating = "{unknown}"
	check("unsupported macro placeholder rejects",false,Validator.validate(broken).is_empty())
	broken = data.duplicate(true); broken.attributes.strength.ratings.pop_back()
	check("incomplete rating tiers reject",false,Validator.validate(broken).is_empty())
	broken = data.duplicate(true); broken.layout.maximum_width = 160
	check("layout too narrow for name editor rejects",false,Validator.validate(broken).is_empty())
	check("literal profile braces remain literal","Literal {braces}",view.phrase("missing-literal-test","Literal {braces}"))
	for id in data.attributes:
		view.stat("attributes",id)
		var actual := all_text(view._popup)
		check("attribute live value expands: "+id,true,actual.contains(str(view.model.facts.attributes[id].live)) and not actual.contains("%ark") and not actual.contains("{value}"))
		check("attribute heading resolves: "+id,view.phrase("detail."+id+".title",data.attributes[id].title),view._scroll.get_child(0).get_child(0).text)
		if id == "agility": check("Agility retains its related-skills explanation",true,actual.contains("agility-related skills."))
		if stage == "preview": await shot("character-attribute-"+id)
		view.dismiss()
	if stage == "mod": check("installed DATA override reaches attribute title","MIGHT",data.attributes.strength.title)
	view.stat("attributes","strength")
	check("strength modifier comes from CHAR formula",true,all_text(view._popup).contains(str(view.model.facts.modifiers.damage)))
	check("capacity comes from CHAR formula",true,all_text(view._popup).contains(str(view.model.facts.modifiers.capacity)))
	view.dismiss()
	for tier in ["major","minor","miscellaneous"]:
		view.skills(tier); await frames(2)
		check("skill table column count: "+tier,2 if tier == "miscellaneous" else 1,view._scroll.get_child(0).get_child(1).columns)
		if stage == "preview": await shot("character-skills-"+tier)
		view.dismiss()
	var hand: Dictionary = core.physical.hand_damage_projection(view.scope,view.model.actor)
	check("hand range is qualified from current combat owner",true,hand.ok and hand.range.size() == 2)
	check("foreign scope cannot read hand range",false,core.physical.hand_damage_projection("foreign",view.model.actor).ok)
	view.activate("name"); await frames(2)
	check("rename label and field share inline row",true,view._edit.get_parent() is HBoxContainer)
	if stage == "preview": await shot("character-name-input")
	view.dismiss(); view.activate("gold"); await frames(2)
	check("banking table has four columns",4,view._scroll.get_child(0).get_child(1).columns)
	check("known empty bank",true,all_text(view._popup).contains("None"))
	var table: GridContainer = view._scroll.get_child(0).get_child(1)
	check("native heading tab stops",[0,60,120,180],table.get_children().map(func(cell): return int(cell.position.x)))
	if stage == "preview": await shot("character-banking")
	view.dismiss()
	var current: RefCounted = core.economy
	core.economy = preload("res://scripts/econ/accounts.gd").new(core)
	view.activate("gold")
	core.economy = current
	check("unknown banking does not fabricate no accounts",true,all_text(view._popup).contains(view.message_text("bank")) and not all_text(view._popup).contains("None"))
	view.dismiss(); view.popup("Short message."); await frames(2)
	check("short popup fits content instead of fixed 100px box",true,view._popup.size.y < 60 and view._popup.size.x < 200)
	await pointer(Vector2(4,4)); check("compact info still dismisses from anywhere",true,view.active() and not is_instance_valid(view._popup))
	view.popup("Long localized message. ".repeat(100)); await frames(2)
	check("long text uses bounded scrolling popup",true,view._popup.size.y <= data.layout.maximum_height and view._scroll.get_child(0).size.y > view._scroll.size.y)
	var wheel := InputEventMouseButton.new(); wheel.pressed = true; wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	view.route(wheel); check("wheel scrolls long detail without dismissal",true,view._scroll.scroll_vertical > 0 and is_instance_valid(view._popup)); view.dismiss()
	check("dialog inspection preserves gameplay facts",before,facts())
func native_continuation() -> void:
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	var slot: Dictionary = await save_named("Character Sheet renamed continuation")
	check("real settled native generation",false,slot.is_empty())
	await load_slot(slot)
	check("native restored session ready",true,core.snapshot().ready)
