extends RefCounted
## DATA owns the supported immediate-health families and resistance parameters.
const D = preload("res://scripts/magic/definitions.gd")
const DOMAIN := "magic.health"
const VERSION := "magic-health-v1"
const FLAGS := ["resistance","immunity","low_tolerance","critical_weakness","spell_absorption"]
const ELEMENT_BITS := {"magic":2,"poison":4,"fire":8,"cold":16,"shock":32}
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"operations":["add","replace","patch"],"required_resources":["profiles"],"reference_domains":[DOMAIN,D.DOMAIN,"magic.casting","npc.archetypes"],"reference_projection":{"npc.archetypes":"kinds"},"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path == "profiles" else "Health profiles required."
func bundled_contributions() -> Array:
	var result := []
	for file in ["health.json","utility_social_models.json","resource_health_models.json"]: result.append({"root":"res://content/magic","file":file,"version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/magic/"+file)})
	return result
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary: return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}
static func flags_valid(v: Variant) -> bool:
	if not D.keys(v,FLAGS): return false
	for key in FLAGS:
		if not D.N.integer(v[key],0,7 if key == "spell_absorption" else 127): return false
	return true
func validate_record(id: String, v: Dictionary) -> String:
	if not D.keys(v,["schema","kind","value","provenance"]) or v.schema != VERSION or not v.provenance is Dictionary or v.provenance.is_empty(): return "Complete health schema/provenance required."
	var p: Variant = v.value
	if v.kind == "effect" and id != "default":
		var fields := ["action","school","recipients","save_modifier"]
		if p is Dictionary and p.get("action") in ["charm","pacify"]: fields.append("social")
		if p is Dictionary and (p.has("pool") or p.has("unit")): fields.append_array(["pool","unit"])
		if p is Dictionary and p.get("action") == "transfer": fields.append("transfer")
		if not D.keys(p,fields) or p.action not in ["heal","damage","transfer","charm","pacify","disintegrate"] or p.school not in preload("res://scripts/data/casting_rules.gd").SCHOOLS or p.recipients not in ["living-any","living-self","living-others"] or not D.N.integer(p.save_modifier,-1000000,1000000): return "Explicit supported immediate-health family required."
		var resource_reason: String = preload("res://scripts/magic/resource_effects.gd").reason(p)
		if not resource_reason.is_empty(): return resource_reason
		if p.action == "transfer" and (not p.has("pool") or not D.keys(p.transfer,["numerator","denominator","missing_receiver"]) or not D.N.integer(p.transfer.numerator,0,1000) or not D.N.integer(p.transfer.denominator,1,1000) or p.transfer.missing_receiver not in ["reject","damage-only"]): return "Explicit safe same-pool transfer ratio and missing-receiver policy required."
		if p.action in ["charm","pacify","disintegrate"] and p.has("pool"): return "Binary effects do not take a resource pool."
		if p.action in ["charm","pacify"] and (not D.keys(p.social,["categories","break_on_hostile"]) or not D.strings(p.social.categories,["class","animals","humanoid","undead","daedra"]) or not p.social.break_on_hostile is bool): return "Explicit social categories/break policy required."
	elif v.kind == "policy" and id == "default":
		if not D.keys(p,["save","races","npc_default","npcs","absorption_minimum"]) or not p.races is Dictionary or p.races.is_empty() or not p.npcs is Dictionary or not flags_valid(p.npc_default) or not D.N.integer(p.absorption_minimum,0,1000000): return "Complete resistance and defender policy required."
		if not D.keys(p.save,["base","racial_resistant","racial_immunity","racial_low","racial_critical","career_immune","career_critical","career_low","career_resistant","early","willpower_divisor","minimum","maximum","margin"]): return "Complete RULE-017 parameters required."
		for key in p.save:
			if not D.N.integer(p.save[key],1 if key in ["willpower_divisor","margin"] else -1000000,1000000): return "Unsafe save parameter."
		if not D.N.integer(p.save.minimum,0,100) or not D.N.integer(p.save.maximum,p.save.minimum,100): return "Ordered main save limits required."
		for group in [p.races,p.npcs]:
			for key in group:
				if not D.IDs.valid_id(key) or not flags_valid(group[key]): return "Complete explicit defender flags required."
		for flags: Dictionary in p.races.values():
			if flags.spell_absorption != 0: return "Racial absorption needs its live-grant owner; this profile supports career/template absorption only."
	else: return "Unknown health record kind/identity."
	return ""
func validate_references(resources: Dictionary) -> Array:
	var issues := []
	var records: Dictionary = resources.get(DOMAIN+":profiles",{}).get("records",{})
	var effects: Dictionary = resources.get(D.DOMAIN+":catalog",{}).get("records",{})
	if records.get("default",{}).get("value",{}).get("kind") != "policy": issues.append({"source":DOMAIN,"reason":"Required health policy missing."})
	for id in records:
		var v: Dictionary = records[id].value
		if v.kind == "effect":
			var effect: Dictionary = effects.get(id,{}).get("value",{})
			var costs: Dictionary = resources.get("magic.casting:profiles",{}).get("records",{}).get(id,{}).get("value",{}).get("value",{})
			var provider: String = "magic.resource-"+v.value.action if v.value.has("pool") else "magic."+("heal-health" if v.value.action == "heal" else "damage-health" if v.value.action == "damage" else v.value.action)
			var components: Array = ["chance"] if v.value.action in ["charm","pacify","disintegrate"] else ["magnitude"]
			if v.value.action == "disintegrate" and ("self" in effect.get("targets",[]) or v.value.recipients != "living-any"): issues.append({"source":id,"reason":"Disintegrate requires other-target delivery with living return recipients."})
			var declared: Array = effect.get("components",[]).duplicate()
			if v.value.action in ["heal","damage","transfer"]: declared.erase("chance")
			if effect.get("kind") != "effect" or effect.get("provider") != provider or effect.get("provider_version") != "1.0.0" or declared != components or costs.get("school") != v.value.school: issues.append({"source":id,"reason":"Required matching executable health definition/cost school missing."})
		else:
			for template in v.value.npcs:
				if resources.get("npc.archetypes:catalog",{}).get("records",{}).get(template,{}).get("value",{}).get("kind") != "archetype": issues.append({"source":id,"target":template,"reason":"Missing actual NPC defender template."})
	for id in effects:
		var effect: Dictionary = effects[id].value
		if effect.get("kind") == "effect" and effect.get("provider") in ["magic.heal-health","magic.damage-health","magic.resource-heal","magic.resource-damage","magic.resource-transfer","magic.charm","magic.pacify","magic.disintegrate"] and not records.has(id): issues.append({"source":id,"reason":"Executable health family requires its explicit model."})
	return issues
