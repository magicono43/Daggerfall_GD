extends RefCounted
## Replaceable preparation policy; presentation never selects possessions.
const DOMAIN := "combat.corpses"
const VERSION := "corpse-preparation-v1"
const E = preload("res://scripts/data/enemy_archetypes.gd")
var include_m2 := false
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"reference_domains":[DOMAIN,"av.enemy-visuals","move.interactions"],"operations":["add","replace","patch"],"required_resources":["profiles"],"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path == "profiles" else "Corpse policies use profiles."
func bundled_contributions() -> Array:
	var result := []
	var files := ["corpses.json"]
	if include_m2: files.append_array(["m2_corpses.json","caster_corpses.json","archer_corpses.json"])
	for file in files: result.append({"root":"res://content/combat","file":file,"version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/combat/"+file)})
	return result
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary: return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}
func validate_record(_id: String, v: Dictionary) -> String:
	var fields := ["schema","kind","art","female","variants","fallback","radius","height","drop","slope","work","cleanup","provenance"]
	if v.has("origin"):
		fields.append("origin")
		if v.origin not in ["sole","actor-centre"]: return "Explicit supported death sweep origin required."
	if v.has("target_radius"):
		fields.append("target_radius")
	if v.has("target_center_height"):
		fields.append("target_center_height")
		if not v.has("target_radius") or not E.number(v.target_center_height,0,1): return "Spherical remains require a radius and a bounded centre height in metres."
	if v.has("interaction"):
		fields.append("interaction")
		if not E.IDs.valid_id(v.interaction): return "Typed interaction profile required."
	if not E.keys(v,fields) or v.schema != VERSION or v.kind != "preparation" or not v.provenance is Dictionary or v.provenance.is_empty(): return "Complete corpse preparation policy required."
	if not v.art is String or not v.female is String or not v.variants is Dictionary or v.variants.size() > 32 or v.fallback != "generic-remains-v1" or v.cleanup != "retain": return "Declared art/fallback and retained cleanup required."
	for id in [v.art,v.female]+v.variants.values():
		if id != "" and not E.IDs.valid_id(id): return "Typed optional image references required."
	for key in v.variants:
		if not E.IDs.valid_id(key): return "Stable body variant required."
	if not E.number(v.radius,0.05,0.5) or not E.number(v.height,0.02,0.25) or not E.number(v.drop,0.02,16) or not E.number(v.slope,0,55): return "Bounded metre shape/drop and degree slope required."
	if v.has("target_radius") and not E.number(v.target_radius,v.radius,0.6 if v.has("target_center_height") else 0.5): return "Bounded query-only target radius required."
	if not E.ids(v.work) or v.work.size() > 8: return "Bounded explicit ordered death obligations required; empty declares ordinary non-quest work."
	if "first-injury" in v.work and "killed" in v.work and v.work.find("first-injury") > v.work.find("killed"): return "First injury precedes killed."
	return ""
## One policy interpretation for live placement and native geometric bounds.
static func uses_actor_centre(policy: Dictionary, body: Dictionary) -> bool:
	return policy.get("origin","actor-centre" if body.get("locomotion") == "flying" else "sole") == "actor-centre"
static func origin_height(policy: Dictionary, body: Dictionary, pose: Dictionary) -> float:
	return float(pose.shape.height if uses_actor_centre(policy,body) else policy.height)*0.5+0.01
func validate_references(resources: Dictionary) -> Array:
	var issues: Array = []
	var records: Dictionary = resources.get(DOMAIN+":profiles",{}).get("records",{})
	for id in records:
		var v: Dictionary = records[id].value
		if v.has("interaction") and not resources.get("move.interactions:profiles",{}).get("records",{}).has(v.interaction): issues.append({"source":id,"target":v.interaction,"reason":"Typed interaction profile absent.","referring":records[id].identity,"provider":records[id].winner})
		for image in [v.art,v.female]+v.variants.values():
			if image != "" and resources.get("av.enemy-visuals:catalog",{}).get("records",{}).get(image,{}).get("value",{}).get("kind") != "image": issues.append({"source":id,"target":image,"reason":"Typed corpse image absent.","referring":records[id].identity,"provider":records[id].winner})
	return issues
