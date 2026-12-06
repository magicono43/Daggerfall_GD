extends "res://tests/ph_gold_stock_cases.gd"
## Actual installed inputs, atomic DATA validation and selected image failure.
func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage; classic_root = fixture.classic_source
	install_stock_mod()
	var root: String = host.controller.mods.root.path_join("Mods/GoldReview")
	var view_path: String = root.path_join("currency-view.json")
	var choice_path: String = root.path_join("pile-choice.json")
	var image_path: String = root.path_join("pile.json")
	var view_good: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(view_path))
	var choice_good: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(choice_path))
	var image_good: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(image_path))
	var first := true
	for defect: String in ["mode","primary","sound-kind","caption","caption-signature","no-variants","duplicate-variants","missing-billboard","frame-kind"]:
		var view := view_good.duplicate(true); var choice := choice_good.duplicate(true); var image := image_good.duplicate(true)
		match defect:
			"mode": view.entries[0].value.mode = "unrecognized"
			"primary": view.entries[0].value.primary = "missing-denomination"
			"sound-kind": view.entries[0].value.pickup_sound = "inventory.coin.gold"
			"caption","caption-signature":
				view.entries[0].value["text"] = stock("items/capacity_tender.json","inventory-currency").text
				view.entries[0].value.text.prompt = {"collection":"currency","key":"missing-caption" if defect == "caption" else "gold_plural"}
			"no-variants": choice.entries[0].value.variants = []
			"duplicate-variants": choice.entries[0].value.variants = ["mod-loot","mod-loot"]
			"missing-billboard": choice.entries[0].value.variants = ["missing-billboard"]
			"frame-kind": image.entries[0].value.frames = [{"kind":"media","provider":"gold.review","key":"coin-cue"}]
		write(view_path,JSON.stringify(view)); write(choice_path,JSON.stringify(choice)); write(image_path,JSON.stringify(image))
		host.controller.mods.rescan()
		if first: host.controller.select_folder(classic_root); first = false
		else: host.controller.check_content()
		check("Stock invalid "+defect+" rejects publication",false,host.controller.prepared_content.get("ok",false))
		check("Stock invalid "+defect+" publishes no DATA",true,host.controller.providers.definitions._active.is_empty())
		observations[defect] = host.controller.prepared_content.get("issues",[])
	# A structurally valid external selector is decoded before money leaves ITEM.
	write(view_path,JSON.stringify(view_good)); write(choice_path,JSON.stringify(choice_good))
	var missing := image_good.duplicate(true); missing.entries[0].value.frames = [{"kind":"classic","archive":216,"record":999,"frame":0}]
	write(image_path,JSON.stringify(missing)); host.controller.mods.rescan(); host.controller.check_content()
	check("Stock valid selector shape publishes",true,host.controller.prepared_content.get("ok",false))
	if not host.controller.prepared_content.get("ok",false): observations.failure = host.controller.prepared_content; return result()
	host.controller.continue_to_menu("save"); host.render(); shell.synchronize_startup()
	select_control("Explore Privateer's Hold"); await wait_entry()
	check("Stock unavailable pile art does not fabricate source readiness",true,core.snapshot().ready)
	if not core.snapshot().ready: return result()
	key(KEY_B,true); await frames(3); key(KEY_B,false); shell.render(); await frames(2)
	var view: RefCounted = shell.inventory_view
	# Test ordinary Remove as well as currency: no mint/test funds are needed.
	var gear: Dictionary = core.items.collections._records(view.context.inventory)[0]
	var before: Dictionary = core.items._possessions.duplicate(true)
	view.set_mode("remove"); shell.render(); await frames(2)
	var rejected: Dictionary = view.activate(view._capture(gear,view.context))
	check("Stock missing selected pile image rejects drop",false,rejected.ok)
	check("Stock missing image preserves custody and no hidden pile",true,Equal.equal_input(before,core.items._possessions) and core.world.piles.records.is_empty())
	observations.image_failure = rejected
	await close_inventory_gold()
	return finish_course()
