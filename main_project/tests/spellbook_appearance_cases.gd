extends "res://tests/spellbook_polish_cases.gd"
## Requested presentation and per-entry cosmetics, through real owner/UI/SAVE seams.
var _appearance_root := ""
var _appearance_profile := {}
func install_appearance_mod() -> void:
	_appearance_root = host.controller.mods.root.path_join("Mods/SpellbookAppearance")
	var package := manifest("spellbook.appearance")
	package.content = ["profile.json","exports.json","targets.json","spell.json","text.csv"]
	package.capabilities = ["data.spellbook-profile-v1","data.media-v1","data.magic-definitions-v1","text-catalog-v1"]
	_appearance_profile = JSON.parse_string(FileAccess.get_file_as_string("res://content/ui/spellbook.json")).entries[0].value
	_appearance_profile.fields.icon = [141,14,16,16]
	_appearance_profile.row_colors = {"normal":"35e0c0","hover":"65aaff","selected":"fc71e9","selected_hover":"ffffff","unaffordable":"63758a","unaffordable_mix":0.4}
	var Media = preload("res://tests/replacement_fixture.gd")
	var image := Image.create(640,128,false,Image.FORMAT_RGBA8); image.fill(Color.TRANSPARENT)
	for index in Magic.SPELL_ICON_COUNT: image.fill_rect(Rect2i((index%20)*32,(index/20)*32,32,32),Color8((index*37)%256,(index*61)%256,(index*19)%256))
	DirAccess.make_dir_recursive_absolute(_appearance_root); image.save_png(_appearance_root.path_join("icons.png"))
	image = Image.create(518,328,false,Image.FORMAT_RGBA8); image.fill(Color.BLACK); image.set_pixel(0,0,Color.TRANSPARENT); image.save_png(_appearance_root.path_join("frame.png"))
	write(_appearance_root.path_join("exports.json"),JSON.stringify(Media.envelope("exports","add",[Media.export_entry("icons","icons.png"),Media.export_entry("frame","frame.png")])))
	write(_appearance_root.path_join("targets.json"),JSON.stringify(Media.envelope("targets","add",[Media.target("spellbook.icons","spellbook.appearance","icons"),Media.target("spellbook.frame","spellbook.appearance","frame")])))
	write(_appearance_root.path_join("spell.json"),JSON.stringify({"domain":Magic.DOMAIN,"path":"catalog","operation":"patch","entries":[{"id":"starter-fire-dart","value":{"icon":68}}]}))
	write(_appearance_root.path_join("text.csv"),csv([row("labels.choose_icon","en","Custom spell symbols","replace","en","",false,false,false,"spellbook"),row("labels.cancel","en","Keep current","replace","en","",false,false,false,"spellbook")]))
	write(_appearance_root.path_join("profile.json"),JSON.stringify({"domain":"ui.spellbook","path":"profiles","operation":"patch","entries":[{"id":"default","value":_appearance_profile}]}))
	write(_appearance_root.path_join("mod.json"),JSON.stringify(package)); host.controller.mods.rescan()
	if not host.controller.mods.pending().entries.any(func(e: Dictionary): return e.id == "spellbook.appearance" and e.enabled): host.controller.mods.edit("spellbook.appearance","toggle")
	var loose: Dictionary = _appearance_profile.row_colors.duplicate(true); loose.hover = "90ff65"
	write(host.controller.mods.root.path_join("Overrides/spellbook-colors.json"),JSON.stringify({"domain":"ui.spellbook","path":"profiles","operation":"patch","entries":[{"id":"default","value":{"row_colors":loose}}]}))
func row_motion(view: Control, id: String) -> void:
	await frames(2)
	var index: int = view._row_indexes[id]
	var point: Vector2 = view._list.get_item_rect(index).get_center()-Vector2(0,view._list.get_v_scroll_bar().value)
	var event := InputEventMouseMotion.new(); event.position = view._list.get_global_transform()*point
	host.get_viewport().push_input(event,true); await frames(2)
func current_icon(view: Control) -> int: return int(view._rows[view._row_indexes[view.selected]].icon)
func native_payload() -> Dictionary:
	return {"schema":"magic-knowledge-native-v3","serial":core.magic._serial,"actors":core.magic._actors.duplicate(true),"casting":core.casting.native_state(),"active_effects":false}
func run(h: Control, input: Dictionary) -> Dictionary:
	configure(h)
	var ordinary: bool = stage in ["appearance-native","appearance-reader"]
	if not ordinary: install_polish()
	else:
		# Controlled high cost across both native processes. All stock rows
		# now fit a full Explore pool, including the training Silence alias.
		var price: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/timed_costs.json")).entries.filter(func(e): return e.id == "training-silence")[0].value.value
		price.components.chance.a = 1
		write(host.controller.mods.root.path_join("Overrides/appearance-price.json"),JSON.stringify({"domain":"magic.casting","path":"profiles","operation":"patch","entries":[{"id":"training-silence","value":{"value":price}}]}))
		host.controller.mods.rescan()
	if stage in ["appearance-mod","appearance-invalid"]: install_appearance_mod()
	if DisplayServer.get_name() != "headless": host.get_window().size = Vector2i(1280,800)
	if stage == "appearance-invalid":
		var bad := _appearance_profile.duplicate(true); bad.row_colors.unaffordable_mix = 1.5
		write(host.controller.mods.root.path_join("Overrides/spellbook-colors.json"),JSON.stringify({"domain":"ui.spellbook","path":"profiles","operation":"patch","entries":[{"id":"default","value":{"row_colors":bad.row_colors}}]}))
		host.controller.mods.rescan()
	host.controller.select_folder(input.classic_source)
	if stage == "appearance-invalid":
		check("invalid loose row palette rejects candidate atomically",false,host.controller.prepared_content.ok)
		check("invalid palette installs no partial magic index",true,host.controller.providers.magic_data._index.is_empty())
		observations.rejected_candidate = host.controller.prepared_content
		return result()
	check("complete appearance review composition validates",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok: observations.failure = host.controller.prepared_content; return result()
	host.controller.continue_to_menu("run"); host.render(); shell.synchronize_startup()
	if stage == "appearance-reader": await cold_appearance_reader(); return result()
	select_control("Explore Privateer's Hold"); await wait_entry(); await frames(4)
	check("ordinary PH entry ready",true,core.snapshot().ready)
	if not core.snapshot().ready: return result()
	var hold: int = core.gates.acquire("appearance-review",core.snapshot().session,["simulation"])
	if DisplayServer.get_name() != "headless": shell.focus_changed(true)
	var before := facts(); var rng: Dictionary = core.randomness.snapshot()
	await press(KEY_F); await frames(2); var view: Control = shell.spellbook_view
	check("actual spellbook opens",true,view.active())
	if not view.active(): return result()
	var frame: Dictionary = host.controller.providers.spellbook_art.resolve("spellbook.frame")
	var pixels: Image = frame.texture.get_image()
	if stage == "appearance-mod":
		check("replacement black pixels remain authored opaque",1.0,pixels.get_pixel(1,1).a)
		check("replacement alpha stays authored transparent",0.0,pixels.get_pixel(0,0).a)
		check("packaged palette reaches actual view","35e0c0",view._palette.normal)
		check("captured loose palette wins package","90ff65",view._palette.hover)
		var resolved: Dictionary = core.magic.definitions.query("ui.spellbook","profiles","default")
		check("winning profile retains loose provenance","@loose",resolved.record.winner.provider)
		var uncaptured: Dictionary = view.profile.row_colors.duplicate(true); uncaptured.hover = "000000"
		write(host.controller.mods.root.path_join("Overrides/spellbook-colors.json"),JSON.stringify({"domain":"ui.spellbook","path":"profiles","operation":"patch","entries":[{"id":"default","value":{"row_colors":uncaptured}}]}))
		check("locked loose edits do not alter published profile","90ff65",core.magic.definitions.query("ui.spellbook","profiles","default").record.value.row_colors.hover)
		write(host.controller.mods.root.path_join("Overrides/spellbook-colors.json"),JSON.stringify({"domain":"ui.spellbook","path":"profiles","operation":"patch","entries":[{"id":"default","value":{"row_colors":view.profile.row_colors}}]}))
		check("replaced spell definition supplies default icon",68,int(core.magic.definition("starter-fire-dart").spell.icon))
		check("authored icon hit area moves with profile",141,int(view._icon_button.position.x))
		check("icon-picker label resolves text catalog","Custom spell symbols",view._icon_button.tooltip_text)
	else:
		check("classic frame palette-zero gap is transparent",0.0,pixels.get_pixel(135,25).a)
		check("classic stone stays opaque",1.0,pixels.get_pixel(2,2).a)
	check("Godot row guide lines have no ink",0.0,view._list.get_theme_color("guide_color").a)
	var validator := preload("res://scripts/data/spellbook_profile.gd").new()
	var legacy: Dictionary = view.profile.duplicate(true); legacy.erase("row_colors")
	check("older complete profiles keep contextual defaults","",validator.validate_record("default",legacy))
	legacy = view.profile.duplicate(true); legacy.row_colors.hover = "-12345"
	check("signed numeric strings cannot masquerade as RGB",true,not validator.validate_record("default",legacy).is_empty())
	var picked := entry_for("starter-lesser-healing" if ordinary else "polish-02"); var hovered := entry_for("starter-fire-dart" if ordinary else "polish-03")
	view.highlight(picked); await row_motion(view,hovered)
	var selected_index: int = view._row_indexes[picked]; var hover_index: int = view._row_indexes[hovered]
	check("real pointer uses exact hovered row",hover_index,view._hovered)
	check("ordinary selected ink follows palette",Color(view._palette.selected),view._list.get_item_custom_fg_color(selected_index))
	check("ordinary hover ink follows palette",Color(view._palette.hover),view._list.get_item_custom_fg_color(hover_index))
	var blocked: int = view._row_indexes[entry_for("starter-silence" if ordinary else "polish-00")]
	check("palette control is genuinely unaffordable",true,view._unaffordable[view._rows[blocked].id])
	check("unaffordable normal ink uses declared blend",true,view._list.get_item_custom_fg_color(blocked).is_equal_approx(Color(view._palette.normal).lerp(Color(view._palette.unaffordable),view._palette.unaffordable_mix)))
	await shot("spellbook-context-colors")
	await row_motion(view,picked)
	check("selected hover uses brighter selected color",Color(view._palette.selected_hover),view._list.get_item_custom_fg_color(selected_index))
	await shot("spellbook-selected-hover")
	view._list.grab_focus(); await press(KEY_DOWN); await frames(2)
	check("keyboard focus updates exact selection",hovered,view.selected)
	if input.get("interactive",false):
		while is_instance_valid(host): await host.get_tree().process_frame
	var spell_id := entry_for("starter-fire-dart")
	view.highlight(spell_id); await frames(2)
	var exact: Dictionary = view.intent.duplicate(true); var original: int = current_icon(view)
	var readied: Dictionary = core.magic.submit(exact)
	check("range spell can be readied before cosmetic editing",true,readied.ok and core.casting.readied(core.player_actor))
	await pointer(view._icon_button.get_global_rect().get_center())
	check("actual icon click opens picker",true,view.modal() and not view._icon_edit.is_empty())
	if not view.modal(): return result()
	check("all supported classic cells are offered",Magic.SPELL_ICON_COUNT,view._popup.choice_buttons.size())
	check("icon picker fits actual viewport",true,inside_popup(view))
	check("popup blocks underlying delete",true,view.buttons.forget.disabled)
	if stage == "appearance-mod":
		var texture: AtlasTexture = view._popup_buttons["icon-68"].get_child(0).texture
		check("high resolution atlas crops declared logical cell",Rect2(256,96,32,32),texture.region)
		check("picker uses published replacement pixels",Color8((68*37)%256,(68*61)%256,(68*19)%256),texture.atlas.get_image().get_pixel(256,96))
		check("Cancel label resolves text catalog","Keep current",view._popup_buttons.cancel.text)
	await shot("spellbook-icon-picker")
	var chosen := 67 if original == 68 else 68
	await pointer(view._popup_buttons["icon-"+str(chosen)].get_global_rect().get_center()); await frames(2)
	check("GUI applies chosen icon to same learned entry",chosen,current_icon(view))
	check("cosmetic edit keeps gameplay selection exact",exact,core.magic.capture(exact.session,exact.actor,exact.entry).intent)
	check("cosmetic edit preserves existing readiness",true,core.casting.readied(core.player_actor))
	check("cosmetic edit never changes resolved definition",original,int(core.magic.definition("starter-fire-dart").spell.icon))
	check("chosen atlas cell reaches detail image",true,view._icons.icon.texture.region.is_equal_approx(host.controller.providers.spellbook_art.icon("icon",chosen).region))
	await shot("spellbook-changed-icon")
	var revision: int = core.magic.revision(exact.session,exact.actor).revision
	check("repeat same icon is a no-op",false,core.magic.set_icon(exact,chosen,chosen).changed)
	check("no-op leaves book revision unchanged",revision,core.magic.revision(exact.session,exact.actor).revision)
	check("stale expected appearance rejects","stale_spell_icon",core.magic.set_icon(exact,original,1).kind)
	for invalid: Variant in [-1,Magic.SPELL_ICON_COUNT,1.5,"1",true]: check("invalid icon rejects "+str(invalid),"invalid_spell_icon",core.magic.set_icon(exact,chosen,invalid).kind)
	var forged := exact.duplicate(true); forged.settings.icon = 1
	check("forged settings cannot use appearance API","stale_selection",core.magic.set_icon(forged,chosen,1).kind)
	view.choose_icon(); await frames(2); await press(KEY_ESCAPE)
	check("Escape cancels without changing appearance",chosen,current_icon(view))
	check("Escape restores icon control focus",true,view.get_viewport().gui_get_focus_owner() == view._icon_button)
	view.choose_icon(); await frames(2)
	var stale_apply: Callable = view._popup_buttons["icon-0"].pressed.get_connections()[0].callable
	var stale_cancel: Callable = view._popup_buttons.cancel.pressed.get_connections()[0].callable
	await pointer(view._popup_buttons.cancel.get_global_rect().get_center())
	check("Cancel leaves current appearance",chosen,current_icon(view))
	view.close(); shell.open_spellbook(); await frames(2); view.highlight(spell_id); view.choose_icon(); await frames(2)
	stale_apply.call(); stale_cancel.call()
	check("old picker callbacks cannot edit or dismiss a later picker",true,view.modal() and current_icon(view) == chosen)
	await pointer(view._popup_buttons["default"].get_global_rect().get_center())
	check("Default restores resolved current spell icon",original,current_icon(view))
	check("Default releases redundant override",false,core.magic._state(exact.actor).entries[exact.entry].has("icon"))
	view.choose_icon(); await frames(2); view._popup_buttons["icon-1"].grab_focus(); await press(KEY_RIGHT)
	check("keyboard moves focus to the next exact icon","icon-2",str(view.get_viewport().gui_get_focus_owner().name))
	await press(KEY_ENTER); await frames(2)
	check("keyboard can move and confirm an icon",2,current_icon(view))
	var current: Dictionary = view.intent.duplicate(true)
	view.choose_icon(); await frames(2)
	var concurrent: Dictionary = core.magic.set_icon(current,current_icon(view),3)
	check("independent appearance edit succeeds",true,concurrent.ok)
	await pointer(view._popup_buttons["icon-4"].get_global_rect().get_center())
	check("concurrent appearance edit cannot be overwritten",3,current_icon(view))
	check("stale picker reports owner reason",true,view.notice.contains("icon changed"))
	check("appearance changes no pools/practice/time",before,facts())
	check("appearance and inspection draw no RNG",rng,core.randomness.snapshot())
	view.activate("sort"); check("sorting preserves learned identity",spell_id,view.selected)
	view.activate("down"); check("manual movement preserves learned identity",spell_id,view.selected)
	check("current cosmetic state survives organization",3,current_icon(view))
	var payload := native_payload()
	check("appearance keeps owner state JSON-plain",true,preload("res://scripts/save/bounded_json.gd").plain(payload))
	var validated: Dictionary = core.magic.persistence.save_validate(payload)
	observations.native_validation = validated
	check("current optional appearance validates",true,validated.ok)
	var damaged := payload.duplicate(true); damaged.actors[exact.actor].entries[exact.entry].icon = 69
	check("native out-of-range appearance rejects",false,core.magic.persistence.save_validate(damaged).ok)
	damaged = payload.duplicate(true); damaged.actors[exact.actor].entries[exact.entry].icon = "3"
	check("native untyped appearance rejects",false,core.magic.persistence.save_validate(damaged).ok)
	view.close()
	check("appearance state does not cancel actual readiness",true,core.casting.cancel(exact.session,exact.actor,core.casting.ready_context(exact.session,exact.actor)).ok)
	core.gates.release(hold,"appearance-review")
	if stage == "appearance-native": await save_appearance()
	else: await return_title()
	check("view retires its exact picker draft",true,view._icon_edit.is_empty() and view._popup == null)
	return result()
func save_appearance() -> void:
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	var expected: Dictionary = core.magic._actors.duplicate(true)
	var slot: Dictionary = await save_named("Spell icon appearance")
	check("real native appearance generation commits",false,slot.is_empty())
	if slot.is_empty(): return
	write(sandbox.path_join("appearance-expected.json"),JSON.stringify({"slot":slot,"actors":expected}))
	await load_slot(slot)
	check("same-process native appearance restores",true,core.snapshot().ready and core.magic._actors == expected)
	await return_title()
func cold_appearance_reader() -> void:
	var decoded: Dictionary = preload("res://scripts/save/bounded_json.gd").new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("appearance-expected.json")))
	check("cold appearance facts decode through canonical transport",true,decoded.ok)
	if not decoded.ok: return
	var expected: Dictionary = decoded.value
	await load_slot(expected.slot)
	check("fresh process restores a ready native session",true,core.snapshot().ready)
	if not core.snapshot().ready: return
	check("fresh process restores same current learned appearance",expected.actors,core.magic._actors)
	shell.open_spellbook(); await frames(2); var view: Control = shell.spellbook_view
	view.highlight(entry_for("starter-fire-dart")); await frames(2)
	check("restored appearance reaches actual detail icon",3,current_icon(view))
	check("restored picker draft and input are empty",true,view._icon_edit.is_empty() and not view.modal() and not core.casting.readied(core.player_actor))
	await shot("spellbook-restored-icon"); view.close(); await return_title()
