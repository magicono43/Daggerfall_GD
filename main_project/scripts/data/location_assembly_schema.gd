extends RefCounted
## Validated replaceable assembly inputs; gameplay bindings remain later owners.
static func reason(value: Variant) -> String:
	if not value is Dictionary or value.size() != 4+int(value.has("seasonal_art"))+int(value.has("streets"))+int(value.has("doorways"))+int(value.has("placement_policy"))+int(value.has("actor_environment"))+int(value.has("nature_archive"))+int(value.has("nature_border")) or value.get("schema") != "location-assembly-declarations-v1" or not preload("res://scripts/data/actor_input_formats.gd").integer(value.get("ground_archive"),0,511) or not value.get("required_bindings") is Array or not value.get("hit_rules") is Array: return "Complete location assembly declarations required."
	if value.has("seasonal_art") and (not value.seasonal_art is bool or (value.seasonal_art and not value.has("nature_archive"))): return "Seasonal exteriors require a nature source."
	if value.has("nature_archive") and not preload("res://scripts/data/actor_input_formats.gd").integer(value.nature_archive,0,999): return "Invalid nature texture archive."
	if value.has("nature_border"):
		if not value.has("nature_archive") or not value.nature_border is Array or value.nature_border.is_empty(): return "An exterior border needs a nature archive and records."
		for record: Variant in value.nature_border:
			if not preload("res://scripts/data/actor_input_formats.gd").integer(record,0,4095): return "Invalid border texture record."
	if value.has("actor_environment"):
		var environment: Variant = value.actor_environment
		if not environment is Dictionary or environment.size() != 4 or environment.get("schema") != "authored-actor-environment-v1" or environment.get("water") not in ["dry","water"] or not environment.get("provenance") is Dictionary or environment.provenance.is_empty(): return "Explicit authored actor environment required."
		var bounds: Variant = environment.get("bounds")
		if not bounds is Dictionary or bounds.size() != 2: return "Bounded actor environment required."
		for field in ["minimum","maximum"]:
			if not bounds.get(field) is Array or bounds[field].size() != 3: return "Three metre environment coordinates required."
			for number in bounds[field]:
				if not (number is float or number is int) or not is_finite(float(number)) or absf(float(number)) > 8192: return "Finite bounded environment coordinates required."
		for axis in 3:
			if bounds.minimum[axis] >= bounds.maximum[axis]: return "Ordered nonempty environment bounds required."
	if value.has("placement_policy"):
		var problem := preload("res://scripts/data/placement_policy.gd").reason(value.placement_policy)
		if not problem.is_empty(): return problem
	if value.has("doorways"):
		var problem := preload("res://scripts/data/location_doorway_schema.gd").reason(value.doorways)
		if not problem.is_empty(): return problem
	if value.has("streets"):
		var problem := preload("res://scripts/data/settlement_inputs.gd").layout_reason(value.streets,value.get("doorways",{}))
		if not problem.is_empty(): return problem
	var owners := {}
	for binding in value.required_bindings:
		if not binding is Dictionary or binding.size() != 2 or not binding.get("record") is String or binding.record.is_empty() or not binding.get("owner") is String or binding.owner.is_empty() or owners.has(binding.record): return "Distinct complete required scoped binding required."
		owners[binding.record] = true
	var regions := {}
	for rule in value.hit_rules:
		if not rule is Dictionary or rule.size() != 2 or not rule.get("candidates") is Array or rule.candidates.size() < 2 or not rule.get("selected") is String or not rule.candidates.has(rule.selected): return "Explicit overlapping hit candidates and selected identity required."
		var unique := {}
		for id in rule.candidates:
			if not id is String or id.is_empty() or unique.has(id) or regions.has(id): return "Duplicate/conflicting hit selection declaration."
			unique[id] = true
			regions[id] = true
	return ""
