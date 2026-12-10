extends "res://tests/spellbook_appearance_cases.gd"
## Actual package/loose intake, owner edits, bounded picker, and native cosmetics.
const Packs = preload("res://scripts/data/spell_icons.gd")
const PACK := "review.arcana"
const CHOICE := {"pack":PACK,"icon":"glyph-149"}
var _module := ""
var _catalog := {}
var _configured := false
func configure(h: Control) -> void:
	super.configure(h)
	if _configured: return
	_configured = true
	if stage not in ["packs-reader","packs-missing"]: return
	var path := sandbox.path_join("packs-expected.json")
	if not FileAccess.file_exists(path): return
	var expected: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	_module = expected.module
	if stage == "packs-reader":
		var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_module.path_join("packs.json")))
		catalog.entries[0].value.icons.reverse(); catalog.entries[0].value.label = "Reordered Arcana"
		write(_module.path_join("packs.json"),JSON.stringify(catalog))
	else:
		var package: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_module.path_join("mod.json")))
		package.content.erase("packs.json"); write(_module.path_join("mod.json"),JSON.stringify(package))
func pack_record(id: String, count: int, order: int) -> Dictionary:
	var icons := []
	for index in count: icons.append({"id":"glyph-%03d" % index,"label":"Review glyph %03d" % index,"cell":[index%16,index/16]})
	return {"id":id,"value":{"schema":Packs.VERSION,"label":"Review Arcana" if id == PACK else "Review collection "+id,"order":order,"atlas":{"provider":"review.spell-icons","key":"atlas"},"columns":16,"rows":10,"icons":icons,"provenance":{"fixture":"Original procedural review symbols; no copied classic pixels"}}}
func install_packs() -> void:
	_module = host.controller.mods.root.path_join("Mods/CustomSpellIcons")
	DirAccess.make_dir_recursive_absolute(_module)
	var image := Image.create(512,320,false,Image.FORMAT_RGBA8); image.fill(Color.TRANSPARENT)
	for index in 160:
		var color := Color8(60+(index*37)%196,60+(index*61)%196,60+(index*19)%196)
		for y in range(3,29):
			for x in range(3,29):
				if (abs(x-16)+abs(y-16) < 14 and (x+y+index)%4 != 0) or abs(x-16) < 2 or abs(y-16) < 2: image.set_pixel((index%16)*32+x,(index/16)*32+y,color)
	image.save_png(_module.path_join("atlas.png"))
	var Media = preload("res://tests/replacement_fixture.gd")
	write(_module.path_join("exports.json"),JSON.stringify(Media.envelope("exports","add",[Media.export_entry("atlas","atlas.png")])))
	_catalog = {"domain":Packs.DOMAIN,"path":"packs","operation":"add","entries":[pack_record(PACK,150,20),pack_record("review.secondary",4,10)]}
	_catalog.entries[1].value.icons[0].id = "glyph-149" # Same local ID, another pack/cell.
	if stage == "packs-scale":
		for index in 128: _catalog.entries.append(pack_record("scale-%03d" % index,128,100+index))
	write(_module.path_join("packs.json"),JSON.stringify(_catalog))
	write(sandbox.path_join("packs-authored-input.json"),JSON.stringify(_catalog))
	var spell: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/definitions.json")).entries.filter(func(e: Dictionary): return e.id == "starter-fire-dart")[0].value.duplicate(true)
	spell.name = "Custom icon default"; spell.icon = CHOICE.duplicate(true)
	write(_module.path_join("spell.json"),JSON.stringify({"domain":Magic.DOMAIN,"path":"catalog","operation":"add","entries":[{"id":"review-icon-default","value":spell}]}))
	var package := manifest("review.spell-icons"); package.content = ["exports.json","packs.json","spell.json"]
	package.capabilities = ["data.media-v1","data."+Packs.VERSION,"data.magic-definitions-v1"]
	write(_module.path_join("mod.json"),JSON.stringify(package)); host.controller.mods.rescan()
	if not host.controller.mods.pending().entries.any(func(e: Dictionary): return e.id == package.id and e.enabled): host.controller.mods.edit(package.id,"toggle")
	if stage == "packs":
		var overlay: String = host.controller.mods.root.path_join("Mods/CustomSpellIconsOverlay")
		package = manifest("review.spell-icons-overlay"); package.dependencies = [{"id":"review.spell-icons","version":"1.0.0"}]; package.content = ["patch.json"]; package.capabilities = ["data."+Packs.VERSION]
		write(overlay.path_join("patch.json"),JSON.stringify({"domain":Packs.DOMAIN,"path":"packs","operation":"patch","entries":[{"id":PACK,"value":{"label":"Package Arcana"}}]}))
		write(overlay.path_join("mod.json"),JSON.stringify(package)); host.controller.mods.rescan()
		if not host.controller.mods.pending().entries.any(func(e: Dictionary): return e.id == package.id and e.enabled): host.controller.mods.edit(package.id,"toggle")
		write(host.controller.mods.root.path_join("Overrides/spell-icons.json"),JSON.stringify({"domain":Packs.DOMAIN,"path":"packs","operation":"patch","entries":[{"id":PACK,"value":{"label":"Loose Arcana","order":5}}]}))
func select_pack(view: Control, id: String) -> void:
	var selector: OptionButton = view._popup.pack_selector
	for index in selector.item_count:
		if selector.get_item_metadata(index) != id: continue
		# Controlled semantic selection through the actual OptionButton handler.
		# Popup opening/geometry is checked separately in the rendered course.
		selector.select(index); selector.item_selected.emit(index); selector.get_popup().hide(); await frames(2); return
	check("required stable pack exists in actual selector",true,false)
func selected_icon(view: Control) -> Variant: return view._rows[view._row_indexes[view.selected]].icon
func run(h: Control, input: Dictionary) -> Dictionary:
	configure(h)
	if stage not in ["packs-reader","packs-missing"]: install_packs()
	if DisplayServer.get_name() != "headless": host.get_window().size = Vector2i(1280,800)
	var preparation := Time.get_ticks_usec()
	host.controller.select_folder(input.classic_source)
	observations.preparation_usec = Time.get_ticks_usec()-preparation
	if stage == "packs-invalid": await invalid_packs(); return result()
	check("complete custom-icon composition validates",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok: observations.failure = host.controller.prepared_content; return result()
	host.controller.continue_to_menu("save"); host.render(); shell.synchronize_startup()
	if stage in ["packs-reader","packs-missing"]: await read_packs(); return result()
	var listing: Dictionary = core.magic.definitions.point_query(Packs.DOMAIN,{"op":"packs"})
	check("published pack listing available",true,listing.ok)
	check("classic choices do not constrain added pack size",150,core.magic.definitions.point_query(Packs.DOMAIN,{"op":"page","pack":PACK,"offset":0,"limit":1}).count)
	if stage == "packs":
		check("captured loose pack label wins dependent package","Loose Arcana",listing.packs.filter(func(p: Dictionary): return p.id == PACK)[0].label)
		check("winning pack keeps loose provenance","@loose",listing.packs.filter(func(p: Dictionary): return p.id == PACK)[0].winner.provider)
		write(host.controller.mods.root.path_join("Overrides/spell-icons.json"),JSON.stringify({"domain":Packs.DOMAIN,"path":"packs","operation":"patch","entries":[{"id":PACK,"value":{"label":"Uncaptured edit"}}]}))
		check("locked loose edit does not change active pack","Loose Arcana",core.magic.definitions.point_query(Packs.DOMAIN,{"op":"packs"}).packs.filter(func(p: Dictionary): return p.id == PACK)[0].label)
	check("modded native spell defaults accept stable custom reference",CHOICE,core.magic.definition("review-icon-default").spell.icon)
	if stage == "packs-scale": measure_points()
	select_control("Explore Privateer's Hold"); await wait_entry(); await frames(4)
	check("ordinary PH is ready",true,core.snapshot().ready)
	if not core.snapshot().ready: return result()
	var hold: int = core.gates.acquire("icon-packs",core.snapshot().session,["simulation"])
	if DisplayServer.get_name() != "headless": shell.focus_changed(true)
	var before := facts(); var rng: Dictionary = core.randomness.snapshot()
	await press(KEY_F); await frames(2); var view: Control = shell.spellbook_view
	view.highlight(entry_for("starter-fire-dart")); await frames(2)
	var exact: Dictionary = view.intent.duplicate(true)
	await pointer(view._icon_button.get_global_rect().get_center()); await frames(2)
	check("classic pack remains available",69,view._popup.choice_buttons.size())
	await select_pack(view,PACK)
	check("native pack selection uses stable metadata",PACK,view._popup.pack)
	check("large pack realizes only its first page",78,view._popup.choice_buttons.size())
	if view._popup.pack != PACK:
		observations.failure = {"pack":view._popup.pack,"options":view._popup.pack_selector.item_count}
		view.close(); core.gates.release(hold,"icon-packs"); await return_title(); return result()
	check("pack picker fits actual viewport",true,inside_popup(view))
	await shot("custom-pack-first-page")
	var old_page: Callable = view._popup.choice_buttons[0].pressed.get_connections()[0].callable
	await pointer(view._popup_buttons.next.get_global_rect().get_center()); await frames(2)
	check("Next drives actual bounded page",1,view._popup.page)
	check("last page contains remaining icons",72,view._popup.choice_buttons.size())
	old_page.call()
	check("retired page callback cannot apply an icon",true,view.modal() and selected_icon(view) == 0)
	await shot("custom-pack-last-page")
	var texture: AtlasTexture = view._popup_buttons["custom-glyph-149"].get_child(0).texture
	check("custom atlas uses declared stable cell",Rect2(160,288,32,32),texture.region)
	await pointer(view._popup_buttons["custom-glyph-149"].get_global_rect().get_center()); await frames(2)
	check("real picker applies custom identity",CHOICE,selected_icon(view))
	check("details display exact custom atlas cell",Rect2(160,288,32,32),view._icons.icon.texture.region)
	check("custom choice preserves gameplay intent",exact,core.magic.capture(exact.session,exact.actor,exact.entry).intent)
	var detached: Dictionary = core.magic.browse(exact.session,exact.actor)
	detached.entries.filter(func(e: Dictionary): return e.id == exact.entry)[0].icon["icon"] = "tampered"
	check("browse cosmetic references are detached",CHOICE,selected_icon(view))
	check("owner reference cannot be mutated through browse",CHOICE,core.magic.browse(exact.session,exact.actor).entries.filter(func(e: Dictionary): return e.id == exact.entry)[0].icon)
	check("unknown custom choice rejects","missing_spell_icon",core.magic.set_icon(exact,CHOICE,{"pack":PACK,"icon":"missing"}).kind)
	check("unknown pack selection rejects","missing_icon_pack",core.magic.set_icon(exact,CHOICE,{"pack":"missing","icon":"symbol"}).kind)
	check("classic cannot be impersonated by a custom pack","invalid_spell_icon",core.magic.set_icon(exact,CHOICE,{"pack":"classic","icon":"symbol"}).kind)
	var request := CHOICE.duplicate(true); var changed: Dictionary = core.magic.set_icon(exact,CHOICE,request); request.icon = "changed-after-submit"
	check("same custom choice is a no-op",false,changed.changed)
	check("owner stores detached canonical custom choice",CHOICE,core.magic.browse(exact.session,exact.actor).entries.filter(func(e: Dictionary): return e.id == exact.entry)[0].icon)
	await shot("spellbook-custom-icon")
	view.choose_icon(); await frames(2)
	check("reopening locates selected stable icon page",1,view._popup.page)
	check("reopening focuses selected stable ID","custom-glyph-149",str(view.get_viewport().gui_get_focus_owner().name))
	await select_pack(view,"review.secondary")
	check("another pack remains distinct with similar icon IDs","review.secondary",view._popup.pack)
	check("shared atlas realizes once",1,host.controller.providers.spellbook_art._pack_textures.size())
	view._popup_buttons["default"].grab_focus(); await press(KEY_TAB)
	check("Tab skips disabled page controls","cancel",str(view.get_viewport().gui_get_focus_owner().name))
	await pointer(view._popup_buttons["custom-glyph-149"].get_global_rect().get_center()); await frames(2)
	check("equal local IDs preserve their pack identity",{"pack":"review.secondary","icon":"glyph-149"},selected_icon(view))
	check("equal local IDs resolve different atlas cells",Rect2(0,0,32,32),view._icons.icon.texture.region)
	core.magic.set_icon(exact,selected_icon(view),CHOICE); view.reload(); view.choose_icon(); await frames(2)
	await press(KEY_ESCAPE); check("cancel preserves chosen custom icon",CHOICE,selected_icon(view))
	view.choose_icon(); await frames(2); view._popup_buttons["custom-glyph-149"].grab_focus(); await press(KEY_LEFT); await press(KEY_ENTER); await frames(2)
	check("keyboard applies a neighboring stable custom ID",{"pack":PACK,"icon":"glyph-148"},selected_icon(view))
	check("owner can restore desired custom identity",true,core.magic.set_icon(exact,selected_icon(view),CHOICE).ok); view.reload()
	check("cosmetic owner state remains JSON-plain",true,preload("res://scripts/save/bounded_json.gd").plain(core.magic._actors))
	var payload := native_payload()
	check("native custom appearance validates",true,core.magic.persistence.save_validate(payload).ok)
	payload.actors[exact.actor].entries[exact.entry].icon["icon"] = "retired-symbol"
	check("retired cosmetic IDs remain valid native facts",true,core.magic.persistence.save_validate(payload).ok)
	payload.actors[exact.actor].entries[exact.entry].icon["icon"] = 3
	check("malformed native custom identity rejects",false,core.magic.persistence.save_validate(payload).ok)
	check("custom appearance leaves pools/practice/time",before,facts())
	check("custom appearance draws no RNG",rng,core.randomness.snapshot())
	if DisplayServer.get_name() != "headless":
		# Native subwindow capture follows page/selection checks. Its manual
		# dismissal must not masquerade as a subsequent physical page click.
		view.choose_icon(); await frames(2)
		await pointer(view._popup.pack_selector.get_global_rect().get_center()); await frames(2)
		var menu: PopupMenu = view._popup.pack_selector.get_popup()
		check("actual pack dropdown opens",true,menu.visible)
		await shot("custom-pack-menu")
		var image: Image = menu.get_texture().get_image()
		check("pack menu has a rendered viewport",true,not image.is_empty())
		image.save_png(sandbox.path_join("custom-pack-menu-window.png")); menu.hide(); view.dismiss()
	if input.get("interactive",false):
		view.choose_icon()
		while is_instance_valid(host): await host.get_tree().process_frame
	view.close(); core.gates.release(hold,"icon-packs")
	if stage == "packs-native": await save_packs()
	else: await return_title()
	check("retirement releases current picker draft",true,view._icon_edit.is_empty() and view._popup == null)
	host.controller.providers.spellbook_art.dispose()
	check("AV disposal releases pack atlas textures",0,host.controller.providers.spellbook_art._pack_textures.size())
	return result()
func measure_points() -> void:
	var adapter: RefCounted = host.controller.providers.definitions._adapters[Packs.DOMAIN].adapter
	var builds: int = adapter.builds; var start := Time.get_ticks_usec(); var okay := true
	for index in 1000:
		var read: Dictionary = core.magic.definitions.point_query(Packs.DOMAIN,{"op":"icon","pack":"scale-%03d" % (index%128),"icon":"glyph-%03d" % (index%128)})
		okay = okay and read.ok and not read.value.has("icons") and not read.value.has("order")
	observations.scaling = {"added_icons":16384,"complete_composition":true,"queries":1000,"query_usec":Time.get_ticks_usec()-start,"index_builds":builds}
	check("realistic-volume point reads remain narrow",true,okay)
	check("point queries do not rebuild pack index",builds,adapter.builds)
func invalid_packs() -> void:
	var cases := []
	var bad := _catalog.duplicate(true); bad.entries[0].value.icons.append(bad.entries[0].value.icons[0].duplicate(true)); cases.append({"name":"duplicate stable icon","value":bad})
	bad = _catalog.duplicate(true); bad.entries[0].value.icons[0].cell = [16,0]; cases.append({"name":"out-of-grid cell","value":bad})
	bad = _catalog.duplicate(true); bad.entries[0].value.atlas.key = "missing"; cases.append({"name":"missing export","value":bad})
	bad = _catalog.duplicate(true); bad.entries[0].value.columns = 17; cases.append({"name":"nonintegral cells","value":bad})
	bad = _catalog.duplicate(true); bad.entries[0].id = "classic"; cases.append({"name":"reserved classic identity","value":bad})
	for item: Dictionary in cases:
		write(_module.path_join("packs.json"),JSON.stringify(item.value)); host.controller.mods.rescan(); host.controller.check_content()
		check("invalid pack rejects "+item.name,false,host.controller.prepared_content.ok)
		check("invalid pack installs no partial icon index "+item.name,true,host.controller.providers.definitions._adapters[Packs.DOMAIN].adapter._packs.is_empty())
	write(_module.path_join("packs.json"),JSON.stringify(_catalog)); host.controller.mods.rescan(); host.controller.check_content()
	check("repaired package validates through normal pipeline",true,host.controller.prepared_content.ok)
func save_packs() -> void:
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	var expected: Dictionary = core.magic._actors.duplicate(true)
	var slot: Dictionary = await save_named("Custom spell icon pack")
	check("native custom appearance generation commits",false,slot.is_empty())
	if slot.is_empty(): return
	write(sandbox.path_join("packs-expected.json"),JSON.stringify({"slot":slot,"actors":expected,"module":_module}))
	await load_slot(slot); check("same-process custom appearance restores",expected,core.magic._actors)
	await return_title()
func read_packs() -> void:
	var decoded: Dictionary = preload("res://scripts/save/bounded_json.gd").new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("packs-expected.json")))
	check("native custom facts decode",true,decoded.ok)
	if not decoded.ok: return
	var expected: Dictionary = decoded.value
	await load_slot(expected.slot); check("cold native session restores",true,core.snapshot().ready)
	if not core.snapshot().ready: return
	check("cold current appearance survives pack change",expected.actors,core.magic._actors)
	shell.open_spellbook(); await frames(2); var view: Control = shell.spellbook_view
	view.highlight(entry_for("starter-fire-dart")); await frames(2)
	check("saved stable custom reference is preserved",CHOICE,selected_icon(view))
	if stage == "packs-reader":
		check("reordered pack still resolves correct cell",Rect2(160,288,32,32),view._icons.icon.texture.region)
		view.choose_icon(); await frames(2)
		check("reordered icon selection uses new display position",0,view._popup.page)
		check("reordered icon focus keeps stable ID","custom-glyph-149",str(view.get_viewport().gui_get_focus_owner().name))
		await shot("custom-pack-reordered-restored"); await press(KEY_ESCAPE)
	else:
		check("removed pack has no silent classic substitution",true,view._icons.icon.texture == null and view._icon_button.text == "?")
		check("removed cosmetic pack is disclosed",true,view._icon_button.tooltip_text.contains(PACK))
		await shot("custom-pack-missing-restored")
		view.choose_icon(); await frames(2); await pointer(view._popup_buttons["default"].get_global_rect().get_center())
		check("Default safely clears missing custom appearance",0,selected_icon(view))
	view.close(); await return_title()
