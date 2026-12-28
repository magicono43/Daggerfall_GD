extends RefCounted
## Countermagic/removal policy is published with the same locked DATA candidate.
const D = preload("res://scripts/magic/definitions.gd")
const DOMAIN := "magic.counter"
const VERSION := "magic-counter-v1"
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"operations":["add","replace","patch"],"required_resources":["profiles"],"reference_domains":[DOMAIN,D.DOMAIN,"magic.casting"],"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path == "profiles" else "Counter profiles required."
func bundled_contributions() -> Array:
	var result := []
	for file in ["counter_policy.json","recall_models.json"]: result.append({"root":"res://content/magic","file":file,"version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/magic/"+file)})
	return result
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary: return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}
func validate_record(id: String, v: Dictionary) -> String:
	if not D.keys(v,["schema","kind","value","provenance"]) or v.schema != VERSION or not v.provenance is Dictionary or v.provenance.is_empty(): return "Complete counter schema/provenance required."
	var p: Variant = v.value
	if id == "default" and v.kind == "policy":
		if not valid_policy(p): return "Finite reflection limit and explicit stage order required. Check independent gates, valuation, sources and return geometry."
	elif v.kind == "effect":
		var fields := ["action","school","recipients","save_modifier"]
		if p is Dictionary and p.get("action") == "recall": fields.append("recall")
		if not D.keys(p,fields) or p.action not in ["cure-paralysis","dispel-magic","recall"] or p.school not in preload("res://scripts/data/casting_rules.gd").SCHOOLS or p.recipients not in ["living-any","living-self","living-others"] or not D.N.integer(p.save_modifier,-1000000,1000000): return "Explicit supported cure/dispel model required."
		if p.action == "recall" and (not D.keys(p.recall,["consume"]) or not p.recall.consume is bool): return "Explicit Recall consumption policy required."
	else: return "Unknown counter record."
	return ""
func validate_references(resources: Dictionary) -> Array:
	var rows: Dictionary = resources.get(DOMAIN+":profiles",{}).get("records",{})
	var effects: Dictionary = resources.get(D.DOMAIN+":catalog",{}).get("records",{})
	var issues := []
	if not rows.has("default"): issues.append({"source":DOMAIN,"reason":"Required counter policy missing."})
	for id: String in rows:
		var v: Dictionary = rows[id].value
		if v.kind == "policy":
			for effect in v.value.permissions:
				if effects.get(effect,{}).get("value",{}).get("kind") != "effect": issues.append(reference_issue(rows[id],effect,"Counter permission references missing effect."))
			continue
		var d: Dictionary = effects.get(id,{}).get("value",{})
		var components: Array = ["chance"] if v.value.action == "dispel-magic" else []
		if v.value.action == "cure-paralysis" and d.get("components") == ["chance"]: components = ["chance"]
		if d.get("kind") != "effect" or d.get("provider") != "magic."+v.value.action or d.get("provider_version") != "1.0.0" or d.get("components") != components or resources.get("magic.casting:profiles",{}).get("records",{}).get(id,{}).get("value",{}).get("value",{}).get("school") != v.value.school: issues.append({"source":id,"reason":"Matching cure/dispel definition and cost required."})
		if v.value.action in ["dispel-magic","recall"] and (d.get("targets") != ["self"] or v.value.recipients != "living-self"): issues.append({"source":id,"reason":"Dispel/Recall require the qualified self-target choice adapter."})
	for id: String in effects:
		var definition: Dictionary = effects[id].value
		if definition.get("kind") == "effect" and definition.get("provider") in ["magic.cure-paralysis","magic.dispel-magic","magic.recall"] and rows.get(id,{}).get("value",{}).get("kind") != "effect": issues.append({"source":id,"reason":"Reserved counter provider requires its explicit qualified model."})
	return issues

const STAGES := ["absorption","reflection","resistance"]
const SOURCES := ["ward","career","persistent"]
const ORIGINS := ["spell","item","potion","trap","contact"]
const GATES := ["chance","save","immunity","absorption","reflection","resistance"]
const SCHOOLS = preload("res://scripts/data/casting_rules.gd").SCHOOLS

static func valid_policy(p: Variant) -> bool:
	if not p is Dictionary: return false
	var fields := ["reflection_limit","order","permissions"]
	for name in ["source_order","sources","absorption","physical_return"]:
		if p.has(name): fields.append(name)
	if not D.keys(p,fields) or not D.N.integer(p.reflection_limit,0,16): return false
	if not D.strings(p.order,STAGES) or "absorption" not in p.order or "reflection" not in p.order: return false
	if not D.strings(p.get("source_order",SOURCES),SOURCES): return false
	if not p.permissions is Dictionary or not p.get("sources",{}) is Dictionary: return false
	for effect in p.permissions:
		var gates: Variant = p.permissions[effect]
		if not D.IDs.valid_id(effect) or not gates is Dictionary or not D.strings(gates.keys(),GATES) or not gates.values().all(func(x): return x is bool): return false
	for origin in p.get("sources",{}):
		var gates: Variant = p.sources[origin]
		if origin not in ORIGINS or not gates is Dictionary or not D.strings(gates.keys(),GATES) or not gates.values().all(func(x): return x is bool): return false
	if p.has("absorption"):
		var a: Variant = p.absorption
		if not D.keys(a,["schools","self","value","capacity","refund"]) or not D.strings(a.schools,SCHOOLS) or not a.self is bool: return false
		if not (a.value is String and a.value == "normal") and not D.N.integer(a.value,1,1000000000): return false
		if a.capacity not in ["full","partial","cancel"] or a.refund not in ["debit","uncapped"]: return false
	if p.has("physical_return"):
		if not D.keys(p.physical_return,["speed","radius","lifetime_ms"]) or not preload("res://scripts/data/spell_delivery.gd").check(p.physical_return).is_empty(): return false
	return true

# A later patch to provenance must not take ownership of a nested value.
static func reference_issue(row: Dictionary, target: String, reason: String) -> Dictionary:
	var source: Dictionary = row.fields.value
	var token: String = source.get("token","")
	return {"source":row.identity.local,"provider":source,"record":"value","reason":reason,"target":target,
		"referring":row.identity,"token":token,"omittable":not token.is_empty() and not str(source.provider).begins_with("@shipped/")}
