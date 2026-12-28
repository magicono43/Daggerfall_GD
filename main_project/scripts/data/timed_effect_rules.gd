extends RefCounted
## Timed families. DATA declares safe models; MAGIC owns lifetimes and pulses.
const D = preload("res://scripts/magic/definitions.gd")
const DOMAIN := "magic.timed"
const VERSION := "magic-timed-v1"
const PERIODIC := ["regeneration","damage-over-time"]
const COUNTERS := ["spell-absorption","spell-reflection","spell-resistance"]
const POWERS := ["elemental-resistance","comprehend-languages"]+COUNTERS
const TRAVERSAL := preload("res://scripts/magic/traversal_profiles.gd").ACTIONS
const UTILITY := preload("res://scripts/data/utility_rules.gd").ACTIONS
const ACTIONS := ["fortify","paralysis","silence","free-action","shield","elemental-resistance"]+PERIODIC+COUNTERS+TRAVERSAL+UTILITY
const POLICIES := ["extend","refresh","replace","independent","strongest"]
const ATTRIBUTES := ["strength","intelligence","willpower","agility","endurance","personality","speed","luck"]
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"operations":["add","replace","patch"],"required_resources":["profiles"],"reference_domains":[DOMAIN,D.DOMAIN,"magic.casting","time.calendar"],"reference_projection":{"time.calendar":"values"},"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path == "profiles" else "Timed profiles required."
func bundled_contributions() -> Array:
	var result := []
	for file in ["timed.json","defense_models.json","counter_models.json","utility_models.json","movement_models.json","resource_timed_models.json","additional_models.json"]: result.append({"root":"res://content/magic","file":file,"version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/magic/"+file)})
	return result
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary: return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}
func validate_record(_id: String, v: Dictionary) -> String:
	if not D.keys(v,["schema","kind","value","provenance"]) or v.schema != VERSION or not v.provenance is Dictionary or v.provenance.is_empty(): return "Complete timed schema/provenance required."
	var p: Variant = v.value
	if v.kind == "timing":
		if not D.keys(p,["clock","alignment","unit_ms","simulated"]) or p.clock not in ["calendar","gameplay"] or p.alignment not in ["shared","relative"] or not D.N.integer(p.unit_ms,1,86400000) or p.simulated not in ["advance","freeze"]: return "Explicit bounded clock, alignment, units and simulated-time policy required."
		if p.clock == "gameplay" and p.alignment != "relative": return "Gameplay time uses an application-relative lifetime."
		if p.alignment == "shared" and p.simulated == "freeze": return "Frozen simulated time requires an explicit relative phase."
	elif v.kind == "effect":
		var fields := ["action","school","recipients","save_modifier","attribute","cap_bonus","timing","stacking","maximum_units","warning_units"]
		if p is Dictionary and p.get("action") in COUNTERS: fields.append("counter")
		if p is Dictionary and p.get("action") in TRAVERSAL: fields.append("traversal")
		if p is Dictionary and p.get("action") in UTILITY: fields.append_array(preload("res://scripts/data/utility_rules.gd").fields(p.action))
		if p is Dictionary and p.has("continue_from"):
			if not D.ids(p.continue_from) or p.continue_from.is_empty() or p.get("timing") in p.continue_from: return "Distinct supported timing IDs required."
			fields.append("continue_from")
		if p is Dictionary and p.has("spell_icon") and p.spell_icon is bool: fields.append("spell_icon")
		if p is Dictionary and p.has("dispellable"): fields.append("dispellable")
		if p is Dictionary and p.has("curable"): fields.append("curable")
		if p is Dictionary and p.get("action") in PERIODIC: fields.append("pulse")
		if p is Dictionary and p.get("action") in PERIODIC:
			if p.has("pool"): fields.append("pool")
			if p.has("unit"): fields.append("unit")
		if p is Dictionary and p.get("action") == "shield": fields.append("shield")
		if p is Dictionary and p.get("action") == "elemental-resistance": fields.append("element")
		if not D.keys(p,fields) or p.action not in ACTIONS or p.school not in preload("res://scripts/data/casting_rules.gd").SCHOOLS or p.recipients not in ["living-any","living-self","living-others"] or not D.N.integer(p.save_modifier,-1000000,1000000) or not D.IDs.valid_id(p.timing) or p.stacking not in POLICIES or not D.N.integer(p.maximum_units,1,1000000) or not D.N.integer(p.warning_units,0,p.maximum_units) or not D.N.integer(p.cap_bonus,0,1000000): return "Explicit supported timed family required."
		if (p.action == "fortify" and p.attribute not in ATTRIBUTES) or (p.action != "fortify" and (p.attribute != "none" or p.cap_bonus != 0)): return "Only fortification contributes declared attribute/cap values."
		if p.has("curable") and (p.action != "paralysis" or not p.curable is bool): return "Only paralysis has an explicit cure permission."
		if p.has("dispellable") and not p.dispellable is bool: return "Explicit dispellability must be boolean."
		if p.action in COUNTERS:
			var keys := ["self","schools"]
			if p.counter is Dictionary:
				for key in ["scaling","sources","effects"]:
					if p.counter.has(key): keys.append(key)
			if not D.keys(p.counter,keys) or not p.counter.self is bool or not D.strings(p.counter.schools,preload("res://scripts/data/casting_rules.gd").SCHOOLS): return "Explicit interception source permissions required."
			if p.counter.get("scaling","captured") not in ["captured","defender"]: return "Unknown defense scaling."
			if p.counter.has("sources") and not D.strings(p.counter.sources,preload("res://scripts/data/counter_rules.gd").ORIGINS): return "Unknown defense source."
			if p.counter.has("effects") and (not D.ids(p.counter.effects) or p.counter.effects.is_empty()): return "Explicit eligible effects required."
		if p.action in TRAVERSAL:
			var reason: String = preload("res://scripts/magic/traversal_profiles.gd").validate(p)
			if not reason.is_empty(): return reason
		if p.action in UTILITY:
			var reason: String = preload("res://scripts/data/utility_rules.gd").reason(p)
			if not reason.is_empty(): return reason
		if p.action in PERIODIC and (not D.keys(p.pulse,["interval_units","magnitude","defense"]) or not D.N.integer(p.pulse.interval_units,1,1000000) or p.pulse.magnitude not in ["per-tick","fixed"] or p.pulse.defense not in ["retained","full-after-admission","save-each-pulse"]): return "Periodic health requires a positive interval, explicit magnitude and supported defense policy."
		if p.action in PERIODIC and p.pulse.defense=="save-each-pulse" and p.recipients!="living-others": return "Recurring saves require an external recipient."
		if p.action in PERIODIC:
			var reason: String = preload("res://scripts/magic/resource_effects.gd").reason(p)
			if not reason.is_empty(): return reason
		if p.action == "elemental-resistance" and p.element not in D.ELEMENTS: return "Declared supported resistance element required."
		if p.action == "shield":
			if not D.keys(p.shield,["coverage","refill","depletion","priority","ai_refill_percent"]) or not D.strings(p.shield.coverage,["physical","magic","fall"]) or p.shield.coverage.is_empty() or p.shield.refill not in ["top-up","none"] or p.shield.depletion not in ["expire","retain"] or not D.N.integer(p.shield.priority,-1000000,1000000) or not D.N.integer(p.shield.ai_refill_percent,0,100): return "Complete supported Shield coverage/refill/depletion/order/AI policy required."
	else: return "Unknown timed record kind."
	return ""
func validate_references(resources: Dictionary) -> Array:
	var rows: Dictionary = resources.get(DOMAIN+":profiles",{}).get("records",{})
	var effects: Dictionary = resources.get(D.DOMAIN+":catalog",{}).get("records",{})
	var costs: Dictionary = resources.get("magic.casting:profiles",{}).get("records",{})
	var issues := []
	for id: String in rows:
		var v: Dictionary = rows[id].value
		if v.kind != "effect": continue
		var p: Dictionary = v.value
		for effect in p.get("counter",{}).get("effects",[]):
			if effects.get(effect,{}).get("value",{}).get("kind") != "effect": issues.append(preload("res://scripts/data/counter_rules.gd").reference_issue(rows[id],effect,"Missing incoming defense effect."))
		var definition: Dictionary = effects.get(id,{}).get("value",{})
		for clock in p.get("continue_from",[]):
			var old: Dictionary = rows.get(clock,{}).get("value",{})
			if old.get("kind") != "timing" or (old.value.clock == "gameplay" and float(resources.get("time.calendar:policy",{}).get("records",{}).get("world",{}).get("value",{}).get("rate",0)) < 1.0):
				issues.append(preload("res://scripts/data/counter_rules.gd").reference_issue(rows[id],clock,"Unsupported continuation clock."))
		if rows.get(p.timing,{}).get("value",{}).get("kind") != "timing": issues.append(preload("res://scripts/data/counter_rules.gd").reference_issue(rows[id],p.timing,"Required timed clock profile absent."))
		elif rows[p.timing].value.value.clock == "gameplay" and float(resources.get("time.calendar:policy",{}).get("records",{}).get("world",{}).get("value",{}).get("rate",0)) < 1.0: issues.append({"source":id,"reason":"Gameplay-second timing requires calendar rate >=1 in this millisecond-clock slice; slower rates need the finer chronological bridge."})
		var required := ["duration","chance"] if p.action in POWERS else ["duration","magnitude"] if p.action in ["fortify","shield"] or p.action in PERIODIC else ["duration"]
		var components: Array = definition.get("components",[]).duplicate()
		if p.action not in POWERS: components.erase("chance")
		components.sort(); required.sort()
		if p.action == "comprehend-languages" and definition.get("targets") != ["self"]: issues.append({"source":id,"reason":"Comprehension only supports caster delivery."})
		if definition.get("kind") != "effect" or definition.get("provider") != "magic.timed-"+p.action or definition.get("provider_version") != "1.0.0" or components != required or costs.get(id,{}).get("value",{}).get("value",{}).get("school") != p.school: issues.append({"source":id,"reason":"Matching executable timed definition and cost school required."})
	for id: String in effects:
		var v: Dictionary = effects[id].value
		if v.get("kind") == "effect" and str(v.get("provider","")).begins_with("magic.timed-") and rows.get(id,{}).get("value",{}).get("kind") != "effect": issues.append({"source":id,"reason":"Executable timed effect requires its qualified model."})
	return issues
