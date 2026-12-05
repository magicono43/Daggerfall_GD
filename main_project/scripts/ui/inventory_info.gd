extends RefCounted
## Read-only physical disclosure. No generic macro execution or hidden state.
static func describe(view: RefCounted, record: Dictionary, compact := false) -> String:
	var configured: Dictionary = view.shell.core.items.definitions.query("item.equipment","profiles","item-info")
	if not configured.ok: return view._name(record)
	var policy: Dictionary = configured.record.value
	var family: String = record.kind if record.kind in ["weapon","armor","ammo"] else "misc"
	var mapping: Dictionary = view.shell.core.items.definitions.query("item.equipment","profiles",view.context.layout+"-"+record.profile)
	if family == "armor" and mapping.ok and (mapping.record.value.get("hand_role") == "shield" or mapping.record.value.placements.any(func(place): return place.slot == "head")): family = "armor-no-material"
	var classic: RefCounted = view.shell.host.controller.providers.inventory_art.classic
	var decoded: Dictionary = preload("res://scripts/data/structured_text.gd").read(classic,int(policy.records[family]))
	var authored: String = policy.fallback
	if decoded.ok:
		authored = ""
		for token: Dictionary in decoded.variants[0].tokens:
			if token.kind == "text": authored += token.text
			elif token.kind in ["line_break","justify_left","justify_center","page_break"]: authored += "\n"
	var names: Dictionary = view._name_facts(record)
	var material: String = names.material if record.kind == "weapon" else (record.material if not record.material.is_empty() else (record.category if record.category in ["leather","chain"] else "")).capitalize()
	var durable: bool = mapping.ok and mapping.record.value.durability == "durable"
	var condition := "%d%%" % (100*record.condition/maxi(1,record.maximum_condition)) if durable and record.maximum_condition > 0 else "Not applicable"
	if compact and durable and record.maximum_condition > 0:
		for level in policy.get("condition_labels",[]):
			if 100*record.condition/maxi(1,record.maximum_condition) <= level.maximum: condition = level.label; break
		condition += " (%d / %d)" % [record.condition,record.maximum_condition]
	elif durable and record.maximum_condition > 0:
		condition = "%d / %d%s" % [record.condition,record.maximum_condition," (Broken)" if record.condition == 0 else ""]
	var macros := {"%mat":material,"%arm":names.base,"%wep":names.base,"%mit":names.base,"%it":names.name,"%qua":condition,"%kg":"%.2f" % (record.weight_kg*record.quantity if compact else record.weight_kg),"%wth":str(record.value)}
	var lines: PackedStringArray = []
	for line in authored.split("\n"):
		# Unknown gameplay macros never leak or fabricate a combat/protection stat.
		var probe: String = line
		for key: String in macros: probe = probe.replace(key,"")
		if probe.contains("%") or line.strip_edges().is_empty(): continue
		for key: String in macros: line = line.replace(key,macros[key])
		if compact: line = line.replace("kilograms","kg")
		lines.append(line.strip_edges())
	return "\n".join(lines) if not lines.is_empty() else view._name(record)
