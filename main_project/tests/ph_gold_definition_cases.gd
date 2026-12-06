extends "res://tests/ph_gold_cases.gd"
## Focused real installed-package rejection and selected-source conversion fence.
func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage; classic_root = fixture.classic_source
	var Scenario = preload("res://scripts/data/m2_scenarios.gd")
	for invalid: Variant in ["untyped",{"slot":"ph-g1-opening-rat"}]:
		var scenario: Dictionary = stock("scenarios/ph_geometry.json",Scenario.ENTRY_KEY)
		scenario.requirements.opponents = [invalid]
		check("G1 malformed authored opponent rejects before reference traversal "+str(invalid),"Typed authored opponent required.",Scenario.new().validate_record(Scenario.ENTRY_KEY,scenario))
	var root: String = preload("res://tests/ph_gold_mods.gd").install(self,"mod")
	var path := root.path_join("money.json")
	var good: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var first := true
	for defect: String in ["missing-label","missing-display","wrong-icon-kind","incompatible-unit","fractional-weight","zero-weight","zero-value"]:
		var candidate := good.duplicate(true)
		match defect:
			"missing-label": candidate.entries[1].value.singular.key = "missing_required_currency_label"
			"missing-display": candidate.entries.pop_back()
			"wrong-icon-kind": candidate.entries[1].value.icon = "inventory.equip.plate"
			"incompatible-unit": candidate.entries[0].value.unit = "unrelated-accounting-unit"
			"fractional-weight": candidate.entries[0].value.nanokg = 0.5
			"zero-weight": candidate.entries[0].value.nanokg = 0
			"zero-value": candidate.entries[0].value.value = 0
		# The captured loose weight deliberately wins this field. Invalid weight
		# cases modify gold, which has no loose physical-weight override.
		if defect in ["fractional-weight","zero-weight"]:
			candidate = good.duplicate(true)
			var patch: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("money-patch.json")))
			patch.entries[0].value.nanokg = 0.5 if defect == "fractional-weight" else 0
			write(root.path_join("money-patch.json"),JSON.stringify(patch))
		write(path,JSON.stringify(candidate)); host.controller.mods.rescan()
		if first: host.controller.select_folder(classic_root); first = false
		else: host.controller.check_content()
		check("G1 installed invalid "+defect+" rejects atomically",false,host.controller.prepared_content.get("ok",false))
		check("G1 invalid "+defect+" publishes no DATA",true,host.controller.providers.definitions._active.is_empty())
		observations[defect] = host.controller.prepared_content.get("issues",[])
		var restored_patch := {"domain":"item.capacity-tender","path":"profiles","operation":"patch","entries":[{"id":"gold","value":{"unit":"minims","value":7}},{"id":"baseline-money","value":{"unit":"minims","order":["gold","silver"],"gold_value":3}},{"id":"display-gold","value":{"unit_label":{"collection":"currency","key":"minim_unit"}}}]}
		write(root.path_join("money-patch.json"),JSON.stringify(restored_patch))
	# A valid denomination can still fail selected gold conversion. Do not round
	# 36 accounting units into a value-five coin or publish only ordinary rewards.
	var unrepresentable := good.duplicate(true); unrepresentable.entries[0].value.value = 5
	write(path,JSON.stringify(unrepresentable)); host.controller.mods.rescan(); host.controller.check_content()
	check("G1 integral monetary definitions publish independently of source amount",true,host.controller.prepared_content.get("ok",false))
	if not host.controller.prepared_content.get("ok",false): return result()
	host.controller.continue_to_menu("run"); host.render(); shell.synchronize_startup()
	select_control("Explore Privateer's Hold"); await wait_entry()
	check("G1 nonintegral selected gold rejects entry",false,core.snapshot().ready)
	check("G1 nonintegral source never publishes a shortened reward",true,core.items._possessions.is_empty() and core.items.loot._assigned.is_empty())
	check("G1 conversion reports truthful failure","unrepresentable_loot_gold",core.provider.timings.get("initialization_failure",{}).get("kind"))
	return result()
