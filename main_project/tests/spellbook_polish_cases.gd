extends "res://tests/magic_selection_cases.gd"
## A direct screen review: real owners and handlers, disposable learned content.
func configure(h: Control) -> void:
	host = h; shell = h.session_shell; core = shell.core; sandbox = h.fixture.sandbox; stage = h.fixture.stage
func install_polish() -> void:
	var root: String = host.controller.mods.root.path_join("Mods/SpellbookPolish")
	var package := manifest("spellbook.polish")
	package.content = ["spells.json","scenario.json","health.json","costs.json","text.csv"]
	package.capabilities = ["data.magic-definitions-v1","data.m2-scenario-v1","data.magic-health-v1","data.magic-casting-v1","text-catalog-v1"]
	var base: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/definitions.json")).entries
	var source: Dictionary = base.filter(func(e: Dictionary): return e.id == "starter-lesser-healing")[0].value
	var timed: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/timed_spells.json")).entries
	var entries := []; var grants := []
	var effects := []
	for id: String in ["starter-free-action","starter-fortify-strength","starter-regeneration"]:
		effects.append_array(timed.filter(func(e: Dictionary): return e.id == id)[0].value.effects.duplicate(true))
	effects[1].settings.magnitude.base_min = 100; effects[1].settings.magnitude.base_max = 100
	effects[1].settings.duration.base = 5
	for i in 25:
		var value: Dictionary = source.duplicate(true)
		value.name = "Tri-Effect" if i == 0 else "Four Effects" if i == 1 else "A Very Long Spell Name For Clipping" if i == 2 else "Review Spell %02d" % i
		if i in [0,1]: value.effects = effects.duplicate(true)
		if i == 1: value.effects.append(effects[1].duplicate(true))
		var id := "polish-%02d" % i
		entries.append({"id":id,"value":value}); grants.append({"spell":id,"source":"disposable-ui-review","protected":false})
	var effect: Dictionary = base.filter(func(e: Dictionary): return e.id == "lesser-heal-health")[0].value.duplicate(true)
	effect.label = "Long {unexpanded} Description"; effect.variants = ["polish-long.default"]; effect.classic = []
	entries.append({"id":"polish-long","value":effect})
	var long_spell: Dictionary = source.duplicate(true); long_spell.name = "Long Description"; long_spell.effects[0].effect = "polish-long"; long_spell.effects[0].variant = "polish-long.default"
	entries.append({"id":"polish-long-spell","value":long_spell}); grants.append({"spell":"polish-long-spell","source":"disposable-ui-review","protected":false})
	var shipped: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry.json")).entries[0].value.magic.grants
	grants.append_array(shipped)
	write(root.path_join("spells.json"),JSON.stringify({"domain":Magic.DOMAIN,"path":"catalog","operation":"add","entries":entries}))
	write(root.path_join("scenario.json"),JSON.stringify({"domain":"session.scenarios","path":"catalog","operation":"patch","entries":[{"id":"privateers-hold-geometry","value":{"magic":{"grants":grants}}}]}))
	for kind: String in ["health","casting"]:
		var rows: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/"+kind+".json")).entries
		var rule: Dictionary = rows.filter(func(e: Dictionary): return e.id == "lesser-heal-health")[0].value
		write(root.path_join("health.json" if kind == "health" else "costs.json"),JSON.stringify({"domain":"magic."+kind,"path":"profiles","operation":"add","entries":[{"id":"polish-long","value":rule}]}))
	var text := [row("effects.polish-long.description","en","A deliberately long mod description. "+"Every sentence remains available through this scrollable parchment. ".repeat(65),"add","en","",false,false,false,"spellbook")]
	if stage == "polish-mod":
		var Media = preload("res://tests/replacement_fixture.gd")
		var image := Image.create(518,328,false,Image.FORMAT_RGBA8); image.fill(Color("31465e")); image.save_png(root.path_join("frame.png"))
		package.content.append_array(["exports.json","targets.json","profile.json"]); package.capabilities.append_array(["data.media-v1","data.spellbook-profile-v1"])
		write(root.path_join("exports.json"),JSON.stringify(Media.envelope("exports","add",[Media.export_entry("frame","frame.png")])))
		write(root.path_join("targets.json"),JSON.stringify(Media.envelope("targets","add",[Media.target("spellbook.frame","spellbook.polish","frame")])))
		var profile: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/ui/spellbook.json")).entries[0].value
		profile.fields.details[2] = 70; profile.fields.magicka = [221,2,35,10]; profile.labels.ready = "Prepare"
		write(root.path_join("profile.json"),JSON.stringify({"domain":"ui.spellbook","path":"profiles","operation":"patch","entries":[{"id":"default","value":profile}]}))
		text.append(row("labels.exit","en","Leave","replace","en","",false,false,false,"spellbook"))
		text.append(row("labels.sort","en","Change sorting order","replace","en","",false,false,false,"spellbook"))
		text.append(row("effects.lesser-heal-health.description","en","A modded healing description: {magnitude_prose:string:plain}.","replace","en","magnitude_prose:string:plain",false,false,false,"spellbook"))
		text.append(row("targets.self","en","Package target","replace","en","",false,false,false,"spellbook"))
		text.append(row("targets.self","zz-Test","Localized target","add","en","",false,false,false,"spellbook"))
		text.append(row("feedback.trap-success","en","A soul, safely stored.","replace","en","",false,false,false,"spellbook"))
		text.append(row("identify.quote","en","Batch {batch:string:plain} / now {now:string:plain}","replace","en","now:string:plain|batch:string:plain",false,false,false,"spellbook"))
		var loose: String = host.controller.mods.root.path_join("Overrides")
		DirAccess.make_dir_recursive_absolute(loose)
		write(loose.path_join("tips.csv"),csv([row("targets.self","en","Loose 50% [self]","replace","en","",false,false,false,"spellbook")]))
	write(root.path_join("text.csv"),csv(text))
	write(root.path_join("mod.json"),JSON.stringify(package))
	host.controller.mods.rescan()
	if not host.controller.mods.pending().entries.any(func(e: Dictionary): return e.id == "spellbook.polish" and e.enabled): host.controller.mods.edit("spellbook.polish","toggle")
func entry_for(spell: String) -> String:
	var read: Dictionary = core.magic.browse(core.snapshot().session,core.player_actor)
	for e: Dictionary in read.entries:
		if e.spell == spell: return e.id
	return ""
func inside_popup(view: Control) -> bool:
	return get_rect_inside(view._popup.get_global_rect(),host.get_viewport_rect())
func mod_ui_checks(view: Control) -> void:
	var art: Dictionary = host.controller.providers.spellbook_art.resolve("spellbook.frame")
	check("packaged frame replacement reaches the screen","replacement",art.resolution)
	check("high resolution frame retains native geometry",Vector2i(518,328),art.pixel_size)
	for id: String in ["forget","up","sort","down","exit"]:
		check("replacement frame keeps semantic caption "+id,true,view.buttons[id].get_children().any(func(c): return c is Label and not c.text.is_empty()))
	check("legacy Ready metadata does not create a button",false,view.buttons.has("ready"))
	check("text catalog caption wins","Leave",view.buttons.exit.get_meta("accessible_label"))
	await hover_check(view.buttons.exit,"spellbook-short-caption")
	await hover_check(view.buttons.sort,"spellbook-clipped-caption","Change sorting order")
	check("optional header geometry reaches actual label",221,int(view._magicka.position.x))
	check("targeted details width reaches actual panel",70,int(view._details.size.x))
	view.highlight(entry_for("starter-lesser-healing")); await frames(2)
	var copy = preload("res://scripts/ui/spellbook_text.gd")
	var data: RefCounted = core.magic.definitions
	check("loose target wins on the actual control","Loose 50% [self]",view._icons.target.tooltip_text)
	check("package locale survives a loose base edit","Localized target",copy.text(data,"zz-Test","targets.self",""))
	check("base falls back to loose literal","Loose 50% [self]",copy.text(data,"fr","targets.self",""))
	var hud = shell.gameplay_hud
	hud._soul_settled(core.snapshot().session,"trap-success")
	check("package trap line reaches real HUD",true,"A soul, safely stored." in hud.notices.rows())
	check("stale session cannot deliver trap line",true,hud.notify("expired",{"key":"magic.ready"}) == "stale")
	check("typed reordering keeps substitutions literal","Batch 5 / now {x}",copy.text(data,"en","identify.quote","",{"now":"{x}","batch":"5"}))
	var adapter := Catalog.new()
	var base := adapter.apply_csv({},FileAccess.get_file_as_bytes("res://content/text/spellbook.csv"),source("baseline.csv"))
	check("stock book text validates",true,base.ok)
	if not base.ok: return
	var bad := apply(adapter,base.resources,[row("identify.quote","en","{now:string:plain}","replace","en","now:string:plain",false,false,false,"spellbook")])
	check("changing the required price signature is rejected",false,bad.ok)
	check("bad replacement keeps live typed quote","Batch 5 / now 0",copy.text(data,"en","identify.quote","",{"now":"0","batch":"5"}))
	check("effect text fits narrower authored panel",true,view._effect_buttons[0].get_child(0).size.x <= 70)
	await pointer(view._effect_buttons[0].get_global_rect().get_center()); await frames(2)
	check("custom description uses captured spell settings",true,view.modal() and view._popup.get_meta("text").contains("A modded healing description: 5 to 10 points"))
	await shot("spellbook-replaced-frame-details"); view.back()
	view.highlight(entry_for("polish-long-spell")); await frames(2); view.inspect_effect(0); await frames(2)
	var scroll: ScrollContainer = view._popup.get_meta("scroll")
	await press(KEY_PAGEDOWN); await frames(2)
	check("unexpanded mod label remains literal",true,view._popup.get_meta("text").begins_with("Long {unexpanded} Description"))
	check("keyboard moves long parchment",true,scroll.scroll_vertical > 0)
	check("long custom description still scrolls",true,scroll.get_v_scroll_bar().max_value > scroll.get_v_scroll_bar().page)
	view.back(); await shot("spellbook-replaced-frame")
	# Exercise an older detached layout projection through the same stock rebuild.
	var fields: Dictionary = view.profile.fields.duplicate(true)
	view.profile.fields.erase("magicka"); view.profile.fields.name = [123,2,133,10]; view.rebuild(); await frames(2)
	check("legacy layout keeps original full-width title",133,int(view._name.size.x))
	check("legacy layout does not gain an overlapping header",false,view._magicka.visible)
	view.profile.fields = fields
	view.close()
func run(h: Control, input: Dictionary) -> Dictionary:
	configure(h)
	if stage != "polish-small": install_polish()
	if DisplayServer.get_name() != "headless": host.get_window().size = Vector2i(1280,800)
	host.controller.select_folder(input.classic_source)
	check("complete screen-review content validates",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok: observations.failure = host.controller.prepared_content; return result()
	host.controller.continue_to_menu("run"); host.render(); shell.synchronize_startup()
	start_scenario(); await wait_entry(); await frames(4)
	check("ordinary PH entry ready",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.failure = shell.message; return result()
	var hold: int = core.gates.acquire("spellbook-polish",core.snapshot().session,["simulation"])
	var before := facts(); var rng: Dictionary = core.randomness.snapshot()
	if DisplayServer.get_name() != "headless": shell.focus_changed(true)
	await press(KEY_F); await frames(2)
	var view: Control = shell.spellbook_view
	check("stock F opens production spellbook",true,view.active())
	if not view.active(): observations.failure = {"message":shell.message,"windows":shell.windows.top()}; return result()
	if stage == "polish-small":
		check("current PH grants",45,view.model.entries.size())
		check("no visible Ready button",false,view.buttons.has("ready"))
		check("first row opens for inspection only","starter-lesser-healing",view.intent.get("spell"))
		check("current stock book scrolls",true,view._scroller.visible)
		check("opening does not ready",false,core.casting.readied(core.player_actor))
		check("first panel and title",["Heal\nHealth","Heal Health"],[view._effect_buttons[0].get_child(0).text,view._effect_buttons[0].tooltip_text])
		await pointer(view._effect_buttons[0].get_global_rect().get_center()); await frames(2)
		if not view.modal(): check("inspect first effect",true,false); return result()
		var scroll: ScrollContainer = view._popup.get_meta("scroll")
		check("all healing lines visible",true,scroll.get_v_scroll_bar().max_value <= scroll.get_v_scroll_bar().page)
		observations.healing_box = [str(view._popup.size),view._popup.get_meta("text")]
		await shot("lesser-healing")
		while Time.get_ticks_usec() <= view._dismiss_after: await frames(1)
		await pointer(view._canvas.get_global_rect().position+Vector2(5,5))
		check("outside click restores the book",false,view.modal())
		# Controlled short and empty projections keep the original scrollbar and
		# empty-state checks without changing the actor's real PH knowledge.
		var current: Array = view.model.entries
		view.model.entries = current.slice(0,2); view.rebuild_rows(); await frames(3)
		view.sync_list_scroll(view._generation)
		check("short book has no scrollbar",false,view._scroller.visible)
		view.model.entries = []; view.rebuild_rows(); await frames(2)
		check("unselected details retain no tooltip or action",true,view._icons.target.tooltip_text.is_empty() and view._icons.element.tooltip_text.is_empty() and view._effect_buttons.is_empty())
		view.model.entries = current; view.rebuild_rows(); await frames(3)
		view.highlight(entry_for("starter-fire-dart")); await frames(2)
		await hover_check(view._icons.target,"fire-dart-target","Single target at range")
		await hover_check(view._icons.element,"fire-dart-element","Fire based")
		await hover_check(view._icon_button,"fire-dart-icon","Select icon")
		await hover_check(view._effect_buttons[0],"fire-dart-effect","Damage -- Health")
		view._icons.target.grab_focus(); await frames(2)
		check("focused target explains range","Single target at range",view._notice.text)
		await press(KEY_ENTER)
		check("target is informational",true,view.active() and not core.casting.readied(core.player_actor))
		await pointer(view._icons.element.get_global_rect().get_center())
		check("element is informational",true,view.active() and not view.modal())
		var cursor := InputEventMouseMotion.new(); cursor.position = view._list.get_global_transform()*view._list.get_item_rect(view._row_indexes[view.selected]).get_center(); host.get_viewport().push_input(cursor,true); await frames(2)
		await shot("spellbook-fire-dart-hover")
		view._list.grab_focus(); await press(KEY_ENTER); await frames(2)
		check("Enter selects real ranged spell",true,not view.active() and core.casting.readied(core.player_actor) and not core.casting.casting(core.player_actor))
		check("uncast keyboard selection cancels",true,core.casting.cancel(core.snapshot().session,core.player_actor,core.casting.ready_context(core.snapshot().session,core.player_actor)).ok)
		check("cancel removes fire prompt",false,"Press button to fire spell." in shell.gameplay_hud.notices.rows())
		check("reopen ordinary selector",true,shell.open_spellbook().ok)
		view.highlight(entry_for("starter-fire-dart")); await double_click_selected(view); await frames(2)
		observations.double_click = {"active":view.active(),"readied":core.casting.readied(core.player_actor),"casting":core.casting.casting(core.player_actor),"cast_spell":core.casting._casts.get(core.player_actor,{}).get("selection",{}).get("spell",""),"selection":view.selected,"window":shell.windows.top()}
		check("double-click selects without leaking attack",true,not view.active() and core.casting.readied(core.player_actor) and not core.casting.casting(core.player_actor))
		check("uncast pointer selection cancels",true,core.casting.cancel(core.snapshot().session,core.player_actor,core.casting.ready_context(core.snapshot().session,core.player_actor)).ok)
		check("reopen stock for refusal",true,shell.open_spellbook().ok)
		await frames(3)
		var blocked := ""
		for id: String in view._unaffordable:
			if view._unaffordable[id]: blocked = id; break
		check("stock costly spell available",true,blocked!="")
		if blocked!="":
			view.highlight(blocked)
			view._list.grab_focus()
			await press(KEY_ENTER)
			await frames(3)
			check("refusal retains book and selection",true,view.active() and view.selected==blocked and not view.notice.is_empty() and not core.casting.readied(core.player_actor))
			await shot("spellbook-refusal")
		var old: int = shell.action_input.selected_controller
		shell.action_input._connected[77] = true
		shell.action_input.selected_controller = 77
		view.highlight(entry_for("starter-fire-dart"))
		view._list.grab_focus()
		var joy := InputEventJoypadButton.new()
		joy.device = 77
		joy.button_index = JOY_BUTTON_A
		joy.pressed = true
		view.route(joy)
		joy.pressed = false
		view.route(joy)
		await frames(2)
		shell.action_input._connected.erase(77)
		shell.action_input.selected_controller = old
		check("controller readies without casting",true,not view.active() and core.casting.readied(core.player_actor) and not core.casting.casting(core.player_actor))
		check("controller selection cancels",true,core.casting.cancel(core.snapshot().session,core.player_actor,core.casting.ready_context(core.snapshot().session,core.player_actor)).ok)
		core.gates.release(hold,"spellbook-polish"); await return_title(); return result()
	if stage == "polish-mod":
		await mod_ui_checks(view)
		check("custom screen inspection changes no gameplay facts",before,facts())
		check("custom screen inspection draws no RNG",rng,core.randomness.snapshot())
		core.gates.release(hold,"spellbook-polish"); await return_title(); return result()
	view.highlight(entry_for("polish-00")); await frames(3)
	check("complex spell uses three effect panels",3,view._effect_buttons.size())
	check("long book exposes classic white scrollbar",true,view._scroller.visible)
	check("stock does not create a Ready button",false,view.buttons.has("ready"))
	check("parameter dump is absent from effect captions",false,view._effect_buttons[0].get_child(0).text.contains("Duration"))
	var vital: Dictionary = core.actors.vital_projection(core.snapshot().session,core.player_actor)
	check("header reads actual magicka","%d/%d" % [vital.current.magicka,vital.maximum.magicka],view._magicka.text)
	var price: Dictionary = core.magic.current_quote(view.intent)
	observations.complex_quote = price
	check("list shows current owner cost",true,price.ok and view._list.get_item_text(0).begins_with(str(price.cost)+" - "))
	check("unaffordable spell remains inspectable",true,int(price.cost) > int(vital.current.magicka) and not view._effect_buttons[0].disabled)
	check("stock book shows dungeon rather than setup backdrop",false,host.get_node("StartupBackdrop").visible)
	var frame: Dictionary = host.controller.providers.spellbook_art.resolve("spellbook.frame")
	observations.frame = {"resolution":frame.get("resolution"),"forget_geometry":view.profile.controls.forget}
	check("stock caption reuses exact baseline artwork",true,host.controller.providers.spellbook_art.caption_in_frame(frame,"forget",view.profile.controls.forget,view.phrase("labels","forget")))
	check("moved control cannot borrow old caption pixels",false,host.controller.providers.spellbook_art.caption_in_frame(frame,"forget",[4,152,38,9],"Delete"))
	var legacy: Dictionary = view.profile.duplicate(true); legacy.fields.erase("magicka")
	var validator := preload("res://scripts/data/spellbook_profile.gd").new()
	check("existing v1 profile without optional header field validates","",validator.validate_record("default",legacy))
	legacy.fields.magicka = [250,2,40,10]
	check("new header field keeps bounded geometry validation",true,not validator.validate_record("default",legacy).is_empty())
	await pointer(view._list_arrows[1].get_global_rect().get_center())
	check("classic list arrow selects the next spell",entry_for("polish-01"),view.selected)
	await pointer(view._list_arrows[0].get_global_rect().get_center())
	check("classic list arrow returns to previous spell",entry_for("polish-00"),view.selected)
	await shot("spellbook-three-effects")
	if input.get("interactive",false):
		while is_instance_valid(host): await host.get_tree().process_frame
	for i in 3:
		await pointer(view._effect_buttons[i].get_global_rect().get_center()); await frames(2)
		check("actual effect click opens parchment "+str(i),true,view.modal())
		if not view.modal(): continue
		check("effect popup fits viewport "+str(i),true,inside_popup(view))
		check("descriptions include exact component settings "+str(i),true,view._popup.get_meta("text").contains("Duration:"))
		check("popup suspends underlying actions "+str(i),true,view.buttons.forget.disabled)
		await shot("spellbook-effect-"+str(i)); await press(KEY_ESCAPE)
		check("Escape dismisses details without closing book "+str(i),true,view.active() and not view.modal())
	view.highlight(entry_for("starter-lesser-healing")); await frames(2)
	check("simple spell leaves the other effect panels empty",1,view._effect_buttons.size())
	check("classic two-line caption","Heal\nHealth",view._effect_buttons[0].get_child(0).text)
	check("ASCII panel text keeps native bitmap font","Daggerfall FONT0003",view._effect_buttons[0].get_child(0).get_theme_font("font").get_font_name())
	await shot("spellbook-one-effect")
	await pointer(view._effect_buttons[0].get_global_rect().get_center()); await frames(2)
	observations.healing_details = view._popup.get_meta("text") if view.modal() else "missing"
	check("instant effect has no invented duration/chance",true,view._popup.get_meta("text").contains("Duration: N/A\nChance: N/A"))
	check("healing prose expands captured magnitude",true,view._popup.get_meta("text").contains("5 to 10 points"))
	check("punctuation does not force tiny scalable font",false,view._popup.get_meta("text").contains("–"))
	await shot("spellbook-healing-details"); await press(KEY_ENTER)
	check("Enter dismisses inspection without readying",true,view.active() and not view.modal() and not core.casting.readied(core.player_actor))
	view.inspect_effect(0); await frames(2)
	while Time.get_ticks_usec() <= view._dismiss_after: await frames(1)
	await pointer(view._popup.get_global_rect().get_center())
	check("clicking parchment also dismisses inspection",true,view.active() and not view.modal())
	var exact: Dictionary = view.intent.duplicate(true)
	await pointer(view.buttons.forget.get_global_rect().get_center()); await frames(2)
	check("Delete captures exact selection",exact,view._confirm)
	check("delete parchment stays within viewport",true,inside_popup(view))
	check("No is the safe initial focus",view._popup_buttons.no,host.get_viewport().gui_get_focus_owner())
	check("mouse prompt hides keyboard focus outline",0,view._popup_buttons.no.get_theme_stylebox("focus").border_width_left)
	await shot("spellbook-delete-confirmation")
	var retired_yes: Callable = view._popup_buttons.yes.pressed.get_connections()[0].callable
	await pointer(view._popup_buttons.no.get_global_rect().get_center())
	check("No keeps learned spell",true,core.magic.validate(exact).ok and not view.modal())
	view.activate("forget"); retired_yes.call()
	check("cancelled callback cannot confirm a new prompt",true,view.modal() and core.magic.validate(exact).ok)
	await press(KEY_TAB); check("Tab moves within confirmation",view._popup_buttons.yes,host.get_viewport().gui_get_focus_owner())
	check("keyboard navigation reveals prompt focus",1,view._popup_buttons.yes.get_theme_stylebox("focus").border_width_left)
	await press(KEY_ENTER); await frames(2)
	check("Yes deletes only the captured learned spell",false,core.magic.validate(exact).ok)
	check("deletion clears removed highlight",true,view.active() and view.selected.is_empty())
	view.highlight(entry_for("polish-01")); await frames(2)
	view._details.scroll_vertical = 10000; await frames(2)
	check("native spells beyond three effects remain reachable",true,view._effect_buttons.size() == 4 and view._details.scroll_vertical > 0)
	view.highlight(entry_for("polish-long-spell")); await frames(2)
	check("mod labels stay literal rather than becoming macros",true,view._effect_buttons[0].get_child(0).text.contains("{unexpanded}"))
	await pointer(view._effect_buttons[0].get_global_rect().get_center()); await frames(2)
	var scroll: ScrollContainer = view._popup.get_meta("scroll")
	check("long mod prose scrolls without overflowing parchment",true,scroll.get_v_scroll_bar().max_value > scroll.get_v_scroll_bar().page and inside_popup(view))
	scroll.scroll_vertical = 10000; await frames(2); await shot("spellbook-long-description-end"); view.back()
	view._list.get_v_scroll_bar().value = view._list.get_v_scroll_bar().max_value; await frames(2)
	check("long learned list scrolls",true,view._list.get_v_scroll_bar().value > 0)
	view._scroller.value = view._scroller.min_value; await frames(2)
	check("classic narrow track drives actual list scrolling",0,int(view._list.get_v_scroll_bar().value))
	view.highlight(entry_for("polish-02")); await frames(2)
	check("long header stays clear of magicka",true,view._name.get_rect().end.x <= view._magicka.position.x)
	var selection: String = view.selected; view.activate("sort"); check("sorting retains stable selected entry",selection,view.selected)
	view.activate("down"); check("manual reorder retains stable selected entry",selection,view.selected)
	check("inspection changes no pools/practice/time",before,facts())
	check("inspection and organization draw no RNG",rng,core.randomness.snapshot())
	var comp: Node = host.controller.providers.view_composition; var scale_before: float = comp.configuration.ui_scale
	comp.configuration.ui_scale = 0.75; view.refresh(); await frames(2)
	check("smaller layout keeps controls inside viewport",true,get_rect_inside(view._canvas.get_global_rect(),host.get_viewport_rect()))
	comp.configuration.ui_scale = scale_before; view.refresh()
	view.highlight(entry_for("starter-fire-dart")); await double_click_selected(view); await frames(2)
	check("explicit Ready still uses actual ranged readiness",true,not view.active() and core.casting.readied(core.player_actor) and not core.casting.casting(core.player_actor))
	check("uncast selection cancels through actual owner",true,core.casting.cancel(core.snapshot().session,core.player_actor,core.casting.ready_context(core.snapshot().session,core.player_actor)).ok)
	core.gates.release(hold,"spellbook-polish"); await return_title()
	check("scope teardown releases view",true,view.layer.is_empty() and view._popup == null)
	observations.preview = "Real spellbook/owners with disposable grants, fixed seed, simulation hold and generated input; not hardware input or human visual acceptance."
	return result()
