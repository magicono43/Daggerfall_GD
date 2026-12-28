extends RefCounted
## DATA owns type-independent poison/disease lifecycle policies, never live ticks.
const D = preload("res://scripts/magic/definitions.gd")
const DOMAIN := "magic.conditions"
const VERSION := "magic-conditions-v1"
const ATTRIBUTES := ["strength","intelligence","willpower","agility","endurance","personality","speed","luck"]
const ACTIONS := ["poison","disease","cure-poison","cure-disease"]
var classic: RefCounted

# Read only the selected installation's requested plain health paragraph.
# The existing reader checks the directory, record extent and control stream.
func point_query(_ticket: int, context: Dictionary) -> Dictionary:
	var unavailable := {"ok":false,"kind":"unavailable_condition_text"}
	if classic == null or not D.N.integer(context.get("status_record"),0,65534): return unavailable
	var read := preload("res://scripts/data/structured_text.gd").read(classic,int(context.status_record))
	if not read.ok or read.variants.size() != 1: return unavailable
	var lines := PackedStringArray()
	var line := ""
	for token: Dictionary in read.variants[0].tokens:
		match token.kind:
			"text": line += token.text
			"justify_center","justify_left","line_break":
				lines.append(line.strip_edges())
				line = ""
			_: return unavailable
	if not line.is_empty(): lines.append(line.strip_edges())
	var text := "\n".join(lines).strip_edges()
	if text.is_empty() or text.length() > 1000: return unavailable
	return {"ok":true,"text":text}

func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"operations":["add","replace","patch"],"required_resources":["profiles"],"reference_domains":[DOMAIN,D.DOMAIN,"magic.casting"],"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path == "profiles" else "Condition profiles required."
func bundled_contributions() -> Array:
	var result := []
	for file in ["condition_profiles.json","condition_models.json","condition_contacts.json"]: result.append({"root":"res://content/magic","file":file,"version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/magic/"+file)})
	return result
func patch_record(old: Dictionary, fields: Dictionary) -> Dictionary: return {"ok":true,"value":old.merged(fields,true).duplicate(true)}
static func bounds(v: Variant, low: int, high: int) -> bool:
	return v is Array and v.size() == 2 and D.N.integer(v[0],low,high) and D.N.integer(v[1],v[0],high)
func validate_record(_id: String, v: Dictionary) -> String:
	if not D.keys(v,["schema","kind","value","provenance"]) or v.schema != VERSION or not v.provenance is Dictionary or v.provenance.is_empty(): return "Versioned condition record/provenance required."
	var p: Variant = v.value
	if v.kind == "contact":
		if D.keys(p,["fatigue_per_damage"]):
			if not D.N.integer(p.fatigue_per_damage,1,64): return "Positive fatigue loss per damage point required."
		elif D.keys(p,["paralysis_spell"]):
			if not D.IDs.valid_id(p.paralysis_spell): return "Paralysis spell ID required."
		elif not D.keys(p,["model"]) or not D.IDs.valid_id(p.model): return "Explicit ordinary exposure model binding required."
	elif v.kind == "model":
		if not D.keys(p,["action","school","recipients","save_modifier","save_type","candidates","cure_profiles"]) or p.action not in ACTIONS or p.school not in preload("res://scripts/data/casting_rules.gd").SCHOOLS or p.recipients not in ["living-any","living-self","living-others"] or not D.N.integer(p.save_modifier,-1000000,1000000) or p.save_type not in ["spell","poison","disease"] or not p.candidates is Array or p.candidates.size() > 256 or not D.ids(p.cure_profiles): return "Complete supported exposure/remedy model required."
		var total := 0; var seen := {}
		for candidate: Variant in p.candidates:
			if not D.keys(candidate,["profile","weight"]) or not D.IDs.valid_id(candidate.profile) or seen.has(candidate.profile) or not D.N.integer(candidate.weight,1,1000000): return "Unique weighted condition candidates required."
			seen[candidate.profile] = true; total += int(candidate.weight)
		if total > 2147483647 or ((p.action in ["poison","disease"]) != (total > 0)) or (total > 0 and not p.cure_profiles.is_empty()): return "Exposure candidates and remedy selectors are distinct."
	elif v.kind == "lifecycle":
		if not D.keys(p,["family","label","actors","minimum_level","clock","simulated","unit_ms","alignment","onset","cadence","ticks","until_cured","reexposure","completion","cure_eligible","tick_roll","payloads","knowledge"]) or p.family not in ["poison","disease"] or not p.label is String or p.label.is_empty() or p.label.length() > 256 or not D.strings(p.actors,["player","npc"]) or p.actors.is_empty() or not D.N.integer(p.minimum_level,1,1000000) or p.clock not in ["calendar","gameplay"] or p.simulated not in ["advance","freeze"] or not D.N.integer(p.unit_ms,1,86400000) or p.alignment not in ["relative","next-boundary"] or not bounds(p.onset,0,1000000) or not D.N.integer(p.cadence,1,1000000) or not bounds(p.ticks,1,1000000) or typeof(p.until_cured) != TYPE_BOOL or p.reexposure not in ["redundant","independent","replace","refresh","accumulate"] or p.completion not in ["residual","clear"] or typeof(p.cure_eligible) != TYPE_BOOL or not bounds(p.tick_roll,0,1000000) or not p.payloads is Array or p.payloads.is_empty() or p.payloads.size() > 32: return "Complete bounded ordinary condition lifecycle required."
		if p.reexposure in ["refresh","accumulate"] and (p.until_cured or p.ticks[0]!=p.ticks[1]): return "Refresh and accumulation require a fixed finite course."
		if p.clock == "gameplay" and p.alignment != "relative": return "Gameplay condition time requires relative alignment."
		var fields := ["initial","symptoms","identify_on_tick"]
		if p.knowledge is Dictionary and p.knowledge.has("status_record"):
			if not D.N.integer(p.knowledge.status_record,0,65534): return "Condition Status requires a valid TEXT.RSC record number."
			fields.append("status_record")
		if not D.keys(p.knowledge,fields) or p.knowledge.initial not in ["hidden","symptomatic","identified"] or not p.knowledge.symptoms is String or p.knowledge.symptoms.is_empty() or p.knowledge.symptoms.length() > 256 or typeof(p.knowledge.identify_on_tick) != TYPE_BOOL: return "Explicit knowledge-safe symptom policy required."
		for payload: Variant in p.payloads:
			if not D.keys(payload,["kind","target","action","unit","roll","scale","healable"]) or payload.kind not in ["pool","attribute"] or not bounds(payload.roll,0,1000000) or not D.N.integer(payload.scale,1,64) or typeof(payload.healable) != TYPE_BOOL or int(p.tick_roll[1])*int(payload.roll[1])*int(payload.scale) > 1000000000: return "Bounded ordered typed condition payload required."
			if payload.kind == "attribute" and (payload.target not in ATTRIBUTES or payload.action not in ["penalty","bonus"] or payload.unit != "points"): return "Source-owned attribute payload required."
			if payload.action == "bonus" and payload.healable: return "Positive bonuses end with their condition; attribute healing repairs penalties only."
			if payload.kind == "pool" and (payload.target not in ["health","magicka","fatigue"] or payload.action not in ["damage","heal"] or payload.unit != ("internal-sixty-fourths" if payload.target == "fatigue" else "points")): return "Explicit authoritative pool units required."
			if payload.kind == "pool" and not payload.healable: return "Pool changes remain ordinary healable resource state; protected repairability applies to attribute penalties only."
	else: return "Unsupported condition record kind."
	return ""
func validate_references(resources: Dictionary) -> Array:
	var records: Dictionary = resources.get(DOMAIN+":profiles",{}).get("records",{})
	var effects: Dictionary = resources.get(D.DOMAIN+":catalog",{}).get("records",{})
	var costs: Dictionary = resources.get("magic.casting:profiles",{}).get("records",{})
	var issues := []
	for id: String in records:
		var row: Dictionary = records[id].value
		if row.kind == "contact" and row.value.has("model"):
			if records.get(row.value.model,{}).get("value",{}).get("kind") != "model" or records.get(row.value.model,{}).get("value",{}).get("value",{}).get("action") not in ["poison","disease"]: issues.append({"source":id,"reason":"Required executable ordinary contact exposure model missing."})
			elif records[row.value.model].value.value.save_type not in ["poison","disease"]: issues.append({"source":id,"reason":"Physical contacts require an explicit poison/disease resistance type; no spell element exists."})
		if row.kind != "model": continue
		var p: Dictionary = row.value
		var d: Dictionary = effects.get(id,{}).get("value",{})
		var provider: String = "magic.condition-"+p.action
		if d.get("kind") != "effect" or d.get("provider") != provider or d.get("provider_version") != "1.0.0" or d.get("components",[]) != (["chance"] if p.action.begins_with("cure-") else []) or costs.get(id,{}).get("value",{}).get("value",{}).get("school") != p.school: issues.append({"source":id,"reason":"Matching executable condition definition/cost required."})
		for candidate: Dictionary in p.candidates:
			if records.get(candidate.profile,{}).get("value",{}).get("kind") != "lifecycle" or records.get(candidate.profile,{}).get("value",{}).get("value",{}).get("family") != p.action: issues.append({"source":id,"target":candidate.profile,"reason":"Matching ordinary lifecycle required."})
		for profile: String in p.cure_profiles:
			if records.get(profile,{}).get("value",{}).get("kind") != "lifecycle" or records.get(profile,{}).get("value",{}).get("value",{}).get("family") != p.action.trim_prefix("cure-"): issues.append({"source":id,"target":profile,"reason":"Matching remedy lifecycle selector required."})
	for id: String in effects:
		var d: Dictionary = effects[id].value
		if d.get("kind") == "effect" and str(d.get("provider","")).begins_with("magic.condition-") and records.get(id,{}).get("value",{}).get("kind") != "model": issues.append({"source":id,"reason":"Executable condition family requires its model."})
	return issues
