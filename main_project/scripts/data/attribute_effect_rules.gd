extends RefCounted
const D = preload("res://scripts/magic/definitions.gd")
const DOMAIN := "magic.attribute"
const VERSION := "magic-attribute-v1"
const ACTIONS := ["drain-attribute","heal-attribute","transfer-attribute"]
func declaration() -> Dictionary: return {"id":VERSION,"domain":DOMAIN,"operations":["add","replace","patch"],"required_resources":["profiles"],"reference_domains":[DOMAIN,D.DOMAIN,"magic.casting"],"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path == "profiles" else "Attribute profiles required."
func bundled_contributions() -> Array: return [{"root":"res://content/magic","file":"attribute_models.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/magic/attribute_models.json")}]
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary: return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}
func validate_record(_id: String, v: Dictionary) -> String:
	if not D.keys(v,["schema","kind","value","provenance"]) or v.schema != VERSION or v.kind != "effect" or not v.provenance is Dictionary or v.provenance.is_empty(): return "Complete attribute schema/provenance required."
	var p: Variant = v.value
	if not D.keys(p,["action","school","recipients","save_modifier","attribute","healable","ordinary_limit","dispellable","repair_order"]+(["link"] if p is Dictionary and p.has("link") else [])) or p.action not in ACTIONS or p.school not in preload("res://scripts/data/casting_rules.gd").SCHOOLS or p.recipients not in ["living-any","living-self","living-others"] or not D.N.integer(p.save_modifier,-1000000,1000000) or p.attribute not in preload("res://scripts/data/timed_effect_rules.gd").ATTRIBUTES or not p.healable is bool or not p.ordinary_limit is bool or not p.dispellable is bool or p.repair_order not in ["oldest","newest"]: return "Explicit supported attribute action, source permissions and repair order required."
	if p.has("link"):
		var link: Variant = p.link
		if p.action!="transfer-attribute" or p.attribute!="agility" or p.recipients!="living-others" or p.dispellable or p.healable:
			return "Links require an external Agility transfer without separate repair or dispel."
		if not link is Dictionary or not D.N.integer(link.get("minutes"),1,1440) or not D.N.integer(link.get("metres"),1,100) or link!={"clock":"calendar","endpoints":"player-from-enemy","range":"admission","end":"deadline-or-endpoint","budget":"equal","source":"released","power":"after-defense","pause":"freeze","transition":"while-resident"}.merged({"minutes":link.minutes,"metres":link.metres}):
			return "Specify the conserved pair, release, range and calendar lifetime."
	return ""
func validate_references(resources: Dictionary) -> Array:
	var issues := []
	var rows: Dictionary = resources.get(DOMAIN+":profiles",{}).get("records",{})
	var definitions: Dictionary = resources.get(D.DOMAIN+":catalog",{}).get("records",{})
	for id: String in rows:
		var p: Dictionary = rows[id].value.value
		var d: Dictionary = resources.get(D.DOMAIN+":catalog",{}).get("records",{}).get(id,{}).get("value",{})
		var parts: Array = d.get("components",[]).duplicate(); parts.erase("chance")
		var provider: String = {"drain-attribute":"magic.attribute-drain","heal-attribute":"magic.attribute-repair","transfer-attribute":"magic.attribute-transfer"}[p.action]
		if d.get("provider") != provider or d.get("provider_version") != "1.0.0" or parts != ["magnitude"] or resources.get("magic.casting:profiles",{}).get("records",{}).get(id,{}).get("value",{}).get("value",{}).get("school") != p.school: issues.append({"source":id,"reason":"Matching typed attribute definition and cost school required."})
	for id: String in definitions:
		var d: Dictionary = definitions[id].value
		if d.get("kind") == "effect" and str(d.get("provider","")).begins_with("magic.attribute-") and rows.get(id,{}).get("value",{}).get("kind") != "effect": issues.append({"source":id,"reason":"Reserved executable attribute provider requires its qualified model."})
	return issues
