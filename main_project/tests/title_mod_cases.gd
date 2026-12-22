extends "res://tests/title_cases.gd"
## Two independent contributions. The last writer of description must not
## receive the diagnostic for a bad review_routes reference.
const ID := "menu.review"
const HALL := "menu-hall"
const KIT := "menu-archer"
const LONG := "Start a new adventure with a custom character and choose a homeland, a class, a biography, a portrait and a name. Review attributes, skills and reflexes before confirming your choices and beginning the journey."
const Scenario = preload("res://scripts/data/m2_scenarios.gd")
const Preferences = preload("res://scripts/mod/preference_definitions.gd")

func scenario_patch(change: Dictionary) -> String:
	return JSON.stringify({"domain":Scenario.DOMAIN,"path":"catalog","operation":"patch","entries":[{"id":Scenario.ENTRY_KEY,"value":change}]})

func menu_row(key: String, locale: String, text: String, op := "add") -> Array:
	return row(key,locale,text,op,"en","",false,false,false,"main-menu")

func install(root: String) -> String:
	var directory := root.path_join("Mods/Menu")
	var package := manifest(ID)
	package.content = ["text.csv","fonts.json","preferences.json","arrival.json","kit.json","route.json"]
	write(directory.path_join("mod.json"),JSON.stringify(package))
	write(directory.path_join("text.csv"),csv([
		menu_row("new_game","en","Create a character"),menu_row("new_game","zz-Test",LONG),
		menu_row("settings","en","Package settings"),menu_row("settings","zz-Test","Package alternate"),
		menu_row("controls","en","Input options"),menu_row("controls","zz-Test","Configure keys"),
		menu_row("load_game","zz-Test","   "),
		row("quit","zz-Test","Leave","add","en","",false,true,false,"recovery"),
		row("hint","en","Package hint","add","en","",false,false,false,"prefs")]))
	write(root.path_join("Overrides/menu.csv"),csv([menu_row("settings","en","Loose settings","replace"),
		menu_row("settings","zz-Test","Loose alternate","replace"),
		row("hint","en","Loose hint","replace","en","",false,false,false,"prefs")]))
	var font := {"schema":"locale-fonts-v1","kind":"locale","locale":"zz-Test","roles":{"body":"recovery-sans","title":"recovery-sans","small-ui":"recovery-sans"},"coverage":"Synthetic verification only","offer":false}
	write(directory.path_join("fonts.json"),JSON.stringify({"domain":"text.fonts","path":"installed","operation":"add","entries":[{"id":"menu-synthetic","value":font}]}))
	var label := {"collection":"prefs","key":"hint"}
	var setting := {"name":label,"description":label,"type":"bool","default":false,"timing":"live","group":"live"}
	var definition := {"schema":Preferences.VERSION,"version":1,"mod_id":ID,"name":label,"description":label,"settings":{"hint":setting},"groups":{"live":{"constraints":[]}},"presets":{}}
	write(directory.path_join("preferences.json"),JSON.stringify({"domain":Preferences.DOMAIN,"path":"installed","operation":"add","entries":[{"id":ID,"value":definition}]}))
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry_layout.json")).entries[0].value.data
	var route: Dictionary = layout.arrivals.routes.filter(func(r): return r.id == "survey-1")[0].duplicate(true)
	route.id = HALL
	layout.arrivals.routes.append(route)
	write(directory.path_join("arrival.json"),JSON.stringify({"domain":"layout.inputs","path":"packs/ph","operation":"patch","entries":[{"id":"privateers-hold","value":{"data":layout}}]}))
	var stock: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry.json")).entries[0].value
	var choice: Dictionary = stock.outfits.filter(func(o): return o.id == "ph-archer-kit")[0].duplicate(true)
	choice.id = KIT
	choice.kit.coins[0].quantity = 177
	stock.outfits.push_front(choice) # Duplicate labels and changed order are deliberate.
	write(directory.path_join("kit.json"),scenario_patch({"outfits":stock.outfits}))
	write(root.path_join("Overrides/later.json"),scenario_patch({"description":"Later valid change"}))
	var bad := directory.path_join("route.json")
	write(bad,scenario_patch({"review_routes":[{"id":"absent","label":"Upper central hall"}]}))
	return bad

func exercise(audit: RefCounted) -> void:
	bind_title(audit)
	var c: RefCounted = host.controller
	var registry: RefCounted = c.providers.definitions
	var bad := install(c.mods.root)
	c.mods.rescan()
	check("enable installed package",true,c.mods.edit(ID,"toggle").ok and c.mods.save_profile().ok)
	c.settings.effective["startup/show_setup"] = true
	c.select_folder(audit.fixture.classic_source)
	await audit.wait_route()
	var issues: Array = c.prepared_content.get("issues",[])
	observations.rejected = issues
	check("bad route attributed to its file",true,issues.size() == 1 and issues[0].source == ID+"/route.json" and issues[0].get("target") == "absent" and issues[0].omittable)
	check("atomic rejection",true,c.route == "package_recovery" and not c.menu_entered and registry.content_ticket() == -1 and not registry.query(Catalog.DOMAIN,"main-menu","settings").ok)
	check("independent recovery and quit",true,button("New Game") == null and button("Quit") != null and button("Retry") != null)
	if c.route != "package_recovery": return
	write(bad,scenario_patch({"review_routes":[{"id":HALL,"label":"Upper central hall"},{"id":"survey-1","label":"Upper central hall"}]}))
	if not select_control("Retry"): return
	await audit.wait_route()
	observations.rebuilt = c.prepared_content.get("issues",[])
	check("corrected contribution validates","optional_setup",c.route)
	if c.route != "optional_setup" or not select_control("Continue"): return
	await audit.wait_route()
	await settle()
	check("publication locks content",true,c.menu_entered and c.mods.locked and registry.prepare(c.mods).kind == "locked")
	if not c.menu_entered: return
	var record: Dictionary = core.provider.scenario().record
	check("later edit retained",true,record.value.description == "Later valid change" and record.fields.description.provider == "@loose" and record.fields.review_routes.provider == ID)
	check("installed and loose titles",true,button("Create a character") != null and button("Loose settings") != null and button("Package settings") == null)
	if not title("modified entry","new_game",false): return
	if not await editors(c): return
	if not await overflow(c): return
	await scenario_and_load()

func preference_action(view: Control, text: String) -> bool:
	for item: Button in view.find_children("*","Button",true,false):
		if item.text == text and item.is_visible_in_tree():
			item.pressed.emit()
			return true
	check("preference button "+text,true,false)
	return false

func editors(c: RefCounted) -> bool:
	if not select_control("Loose settings"): return false
	var owner: RefCounted = c.providers.preferences
	var consumer := preload("res://tests/controlled_preference_consumer.gd").new()
	check("attached live preference",true,owner.bind(ID,"live",consumer,{"generation":1}))
	if not select_control("Mod Preferences"): return false
	await settle()
	var editor: Control = host.preference_view
	check("exclusive preference editor",true,editor != null and editor.is_visible_in_tree() and not host.panel.is_visible_in_tree() and editor.selected == ID)
	if editor == null or not editor.fields.has("hint"): return false
	check("loose preference label","Loose hint",editor.captions[0].label.text)
	editor.fields.hint.button_pressed = true
	check("staged only",true,owner.projection(ID).values.hint.staged and not owner.projection(ID).values.hint.effective)
	if not preference_action(editor,"Cancel / Close"): return false
	await settle()
	check("Cancel drops draft",false,owner.projection(ID).values.hint.staged)
	if not select_control("Mod Preferences"): return false
	await settle()
	editor = host.preference_view
	editor.fields.hint.button_pressed = true
	c.storage.adapter.faults.settings_publish = true
	if not preference_action(editor,"Apply"): return false
	check("live mod value applied once while unsaved",true,consumer.values.get("values/hint",false) and owner.projection(ID).unsaved and not owner.projection(ID).values.hint.persisted)
	c.storage.adapter.faults.erase("settings_publish")
	var calls := consumer.calls
	if not preference_action(editor,"Retry saving accepted values"): return false
	check("saved mod value without replay",true,consumer.calls == calls and owner.projection(ID).values.hint.persisted and not owner.projection(ID).unsaved)
	if DisplayServer.get_name() != "headless": await capture(host,"preference")
	if not preference_action(editor,"Cancel / Close"): return false
	await settle()
	if not select_control("Translation Import / Export"): return false
	await settle()
	check("exclusive translation workspace",true,is_instance_valid(host.authoring_view) and host.authoring_view.workspace.has_focus() and not host.panel.is_visible_in_tree())
	button("Cancel").pressed.emit()
	check("covered setup cannot navigate","optional_setup",c.route)
	await tap(KEY_ESCAPE)
	# A focused LineEdit can consume the first Escape to end its edit.
	if is_instance_valid(host.authoring_view): await tap(KEY_ESCAPE)
	check("workspace closed",true,not is_instance_valid(host.authoring_view) and host.panel.is_visible_in_tree() and button("Translation Import / Export").has_focus())
	if is_instance_valid(host.authoring_view): return false
	# Only English has accepted coverage. Offer the registered synthetic
	# locale in this disposable selector just as in the locale-font fixture.
	var choice: OptionButton = host.locale_editor
	choice.add_item("zz-Test")
	choice.select(choice.item_count-1)
	choice.item_selected.emit(choice.selected)
	if not select_control("Cancel language edit"): return false
	check("cancel locale edit","en",choice.get_item_text(choice.selected))
	choice.select(choice.item_count-1)
	choice.item_selected.emit(choice.selected)
	var apply := button("Apply language")
	apply.grab_focus()
	apply.pressed.emit()
	check("live language refresh retains focus",true,apply.has_focus() and c.providers.presentation.locale == "zz-Test" and button("Configure keys") != null)
	if not select_control("Cancel"): return false
	await settle()
	check("loose localized settings, English fallback and essential Quit",true,button(LONG) != null and button("Loose alternate") != null and button("Load Game") != null and button("Leave") != null)
	if not title("localized title","settings",false): return false
	button(LONG).grab_focus()
	await tap(KEY_ENTER)
	check("renamed New Game opens creator",true,shell.creation_view != null and shell.creation_view.active())
	await tap(KEY_ESCAPE)
	return title("localized creation exit","new_game",false)

func overflow(c: RefCounted) -> bool:
	var window := host.get_window()
	var size := window.size
	window.size = Vector2i(640,480)
	await settle()
	var composition: Node = c.providers.view_composition
	check("large UI applied",true,composition.select("ui_scale",2.0).ok)
	host.render()
	await settle()
	var scroll: ScrollContainer = host.panel.get_parent()
	var first := button(LONG)
	var last := button("Leave")
	check("long label reflows",true,first.size.y > last.size.y and first.size.x == last.size.x)
	check("overflow uses only vertical scrolling",true,scroll.get_v_scroll_bar().visible and not scroll.get_h_scroll_bar().visible)
	if DisplayServer.get_name() != "headless": await capture(host,"large-title")
	last.grab_focus()
	await settle()
	observations.overflow = {"canvas":str(host.get_viewport_rect()),"window":str(window.size),"view":str(scroll.get_global_rect()),"first":str(first.get_global_rect()),"last":str(last.get_global_rect()),"vertical":scroll.scroll_vertical,"focused":last.has_focus()}
	check("focused Quit remains reachable",true,scroll.get_global_rect().encloses(last.get_global_rect()) and scroll.scroll_vertical > 0)
	if DisplayServer.get_name() != "headless": await capture(host,"large-quit")
	first.grab_focus()
	window.size = size
	check("normal size restored",true,composition.select("ui_scale",1.0).ok)
	host.render()
	await settle()
	return title("restore size","new_game",false)

func scenario_and_load() -> void:
	var stale: Dictionary = core.provider.selection(HALL,KIT,"live-ranked-v1")
	check("checked mod selection",true,not stale.is_empty())
	if stale.is_empty(): return
	stale.content = -1
	check("stale ticket rejected by CORE","Failed",shell.request("new",stale).kind)
	check("no stale session or grant",true,core.snapshot().session.is_empty() and core.items._fresh_inventory.is_empty())
	if not start_scenario(HALL,KIT,"live-ranked-v1"): return
	await wait_entry()
	await frames(5)
	check("checked mod scenario reaches world",true,core.snapshot().ready)
	if not core.snapshot().ready:
		observations.failure = core.provider.timings
		return
	var scope: String = core.snapshot().session
	var world: Dictionary = core.world.projection(scope).state
	check("actual mod route and outfit",true,world.knowledge.label.ends_with(HALL) and world.scenario.outfit == KIT)
	var marker: Dictionary = shell.placement.snapshot().marker
	check("alias lands at survey-1",["placement-00001","record-00274"],[marker.placement,marker.record])
	check("live advancement committed","live-ranked-v1",core.actors.projection(scope,"player").record.progression.policy.mode)
	var pack: Array = core.items.collections._records(shell.inventory_view.context.inventory)
	check("modded grant delivered",true,pack.any(func(item): return item.kind == "money" and item.quantity == 177))
	core.saves.terminal.connect(func(r: Dictionary): terminals.append(r.duplicate(true)))
	var identity := await save_named("Modded hall")
	if identity.is_empty(): return
	var original := snapshot()
	await return_title()
	await settle()
	if not title("mod return","new_game",false): return
	var hold: int = core.gates.acquire("title-review","",["simulation","input"])
	await load_slot(identity)
	check("compatible mod save loaded",true,core.snapshot().ready)
	if not core.snapshot().ready: return
	var restored: String = core.snapshot().session
	check("modded character identity",original.character,core.saves.current_character())
	check("saved mode intact","live-ranked-v1",core.actors.projection(restored,"player").record.progression.policy.mode)
	check("no regrant",true,core.items._fresh_inventory.is_empty() and Equal.equal_input(original.item.payload,snapshot().item.payload))
	core.gates.release(hold,"title-review")
	await return_title()
	await settle()
	if not title("returned mod save","new_game",false): return
	if not select_control("Leave"): return
	check("localized idle quit",true,shell.quit_phase in ["ready","media_cleanup"])
	observations.title_complete = true
