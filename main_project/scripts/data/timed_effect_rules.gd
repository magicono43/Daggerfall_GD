extends RefCounted
## Timed families. DATA declares safe models; MAGIC owns lifetimes and pulses.
const D = preload("res://scripts/magic/definitions.gd")
const DOMAIN := "magic.timed"
const VERSION := "magic-timed-v1"
const PERIODIC := ["regeneration","damage-over-time"]
const ACTIONS := ["fortify","paralysis","silence","free-action","shield","elemental-resistance"]+PERIODIC
const POLICIES := ["extend","refresh","replace","independent","strongest"]
const ATTRIBUTES := ["strength","intelligence","willpower","agility","endurance","personality","speed","luck"]
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"operations":["add","replace","patch"],"required_resources":["profiles"],"reference_domains":[DOMAIN,D.DOMAIN,"magic.casting","time.calendar"],"reference_projection":{"time.calendar":"values"},"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path == "profiles" else "Timed profiles required."
func bundled_contributions() -> Array:
	var result := []
	for file in ["timed.json","defense_models.json"]: result.append({"root":"res://content/magic","file":file,"version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/magic/"+file)})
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
		if p is Dictionary and p.get("action") in PERIODIC: fields.append("pulse")
		if p is Dictionary and p.get("action") == "shield": fields.append("shield")
		if p is Dictionary and p.get("action") == "elemental-resistance": fields.append("element")
		if not D.keys(p,fields) or p.action not in ACTIONS or p.school not in preload("res://scripts/data/casting_rules.gd").SCHOOLS or p.recipients not in ["living-any","living-self","living-others"] or not D.N.integer(p.save_modifier,-1000000,1000000) or not D.IDs.valid_id(p.timing) or p.stacking not in POLICIES or not D.N.integer(p.maximum_units,1,1000000) or not D.N.integer(p.warning_units,0,p.maximum_units) or not D.N.integer(p.cap_bonus,0,1000000): return "Explicit supported timed family required."
		if (p.action == "fortify" and p.attribute not in ATTRIBUTES) or (p.action != "fortify" and (p.attribute != "none" or p.cap_bonus != 0)): return "Only fortification contributes declared attribute/cap values."
		if p.action in PERIODIC and (not D.keys(p.pulse,["interval_units","magnitude","defense"]) or not D.N.integer(p.pulse.interval_units,1,1000000) or p.pulse.magnitude not in ["per-tick","fixed"] or p.pulse.defense != "retained"): return "Periodic health requires a positive interval, explicit magnitude policy and admission-time retained defense; recurring saves are not qualified."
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
		var definition: Dictionary = effects.get(id,{}).get("value",{})
		if rows.get(p.timing,{}).get("value",{}).get("kind") != "timing": issues.append({"source":id,"reason":"Required timed clock profile absent."})
		elif rows[p.timing].value.value.clock == "gameplay" and float(resources.get("time.calendar:policy",{}).get("records",{}).get("world",{}).get("value",{}).get("rate",0)) < 1.0: issues.append({"source":id,"reason":"Gameplay-second timing requires calendar rate >=1 in this millisecond-clock slice; slower rates need the finer chronological bridge."})
		var required := ["duration","chance"] if p.action == "elemental-resistance" else ["duration","magnitude"] if p.action in ["fortify","shield"] or p.action in PERIODIC else ["duration"]
		var components: Array = definition.get("components",[]).duplicate()
		if p.action != "elemental-resistance": components.erase("chance")
		components.sort(); required.sort()
		if definition.get("kind") != "effect" or definition.get("provider") != "magic.timed-"+p.action or definition.get("provider_version") != "1.0.0" or components != required or costs.get(id,{}).get("value",{}).get("value",{}).get("school") != p.school: issues.append({"source":id,"reason":"Matching executable timed definition and cost school required."})
	for id: String in effects:
		var v: Dictionary = effects[id].value
		if v.get("kind") == "effect" and str(v.get("provider","")).begins_with("magic.timed-") and rows.get(id,{}).get("value",{}).get("kind") != "effect": issues.append({"source":id,"reason":"Executable timed effect requires its qualified model."})
	return issues
