extends RefCounted
## Explicit authored sessions. DATA publication owns values and attribution.
const DOMAIN := "session.scenarios"
const VERSION := "m2-scenario-v1"
const KEY := "m2-walking-room"
const ROOT := "res://content/scenarios/"
const N = preload("res://scripts/data/actor_input_formats.gd")
const Actor = preload("res://scripts/data/actor_baseline.gd")
static func native_identity(record: Dictionary) -> Dictionary:
	var values := {}; var sources := {}
	for field in ["schema","layout","location","route","actor","requirements"]:
		values[field] = record.value[field]
		sources[field] = record.get("fields",{}).get(field,{})
	return {"capability":"m2-walking-native-v1","key":KEY,"definition":preload("res://scripts/data/variant_resolution.gd").digest(values),"origin":preload("res://scripts/save/native_vectors.gd").encode({"identity":record.identity,"fields":sources})}
static func captured_actor(v: Dictionary) -> Dictionary:
	# JSON input numbers are validated integral values; CHAR's runtime request
	# intentionally requires actual integer types. Normalize only these fields.
	var actor: Dictionary = v.actor.duplicate(true)
	actor.level = int(actor.level)
	for group in ["attributes","skills"]:
		for key in actor[group]: actor[group][key] = int(actor[group][key])
	return actor
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"reference_domains":[DOMAIN,"layout.inputs","actor.inputs","actor.baseline"],"operations":["add","replace","patch"],"required_resources":["catalog"],"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path == "catalog" else "Scenario catalog required."
func bundled_contributions() -> Array:
	return [{"root":ROOT,"file":"m2.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes(ROOT+"m2.json")}]
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary:
	return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}
func validate_record(_id: String, v: Dictionary) -> String:
	if not preload("res://scripts/save/bounded_json.gd").plain(v) or v.size() != 10 or v.get("schema") != VERSION: return "Complete versioned authored scenario required."
	for field in ["label","description","layout","location","route"]:
		if not v.get(field) is String or v[field].is_empty() or v[field].length() > 1024: return "Explicit bounded scenario field required: "+field
	if v.get("requirements") != {"effects":[],"possessions":[],"opponents":[],"save":true}: return "P2 supports persisted walking without required effects, possessions or opponents."
	if not v.get("provenance") is Dictionary or v.provenance.is_empty(): return "Scenario provenance required."
	var a: Variant = v.get("actor")
	if not a is Dictionary or a.size() != 10 or a.get("schema") != "captured-actor-v1" or a.get("actor") != "player" or a.get("level") != 1 or a.get("initialization") != {"skills_finalized":true,"grants":"external-owner-pending"} or a.get("policy") != {"schema":"captured-progression-policy-v1","mode":"vanilla-ranked-v1"}: return "Explicit level-one authored actor required; full creation/grants remain pending."
	if not a.get("identity") is Dictionary or a.identity.size() != 7: return "Complete actor identity required."
	for field in ["name","race","gender","portrait","reflexes","biography","creation_receipt"]:
		if not a.identity.get(field) is String or a.identity[field].is_empty(): return "Explicit authored actor identity required."
	if not a.get("choices") is Dictionary or a.choices.size() != 4 or not a.choices.get("template") is String or not a.choices.get("answers") is Array or not a.choices.get("outcomes") is Array or a.choices.get("custom_career") != {}: return "Authored actor choices required."
	if not a.get("attributes") is Dictionary or not a.get("skills") is Dictionary: return "Permanent actor assignments required."
	var light: Variant = v.get("lighting")
	if not light is Dictionary or light.size() != 3 or not preload("res://scripts/data/enemy_archetypes.gd").number(light.get("ambient"),0.05,1.0) or not preload("res://scripts/data/enemy_archetypes.gd").number(light.get("energy"),0,3) or not preload("res://scripts/data/enemy_archetypes.gd").number(light.get("range"),2,20): return "Bounded presentation lighting required."
	return ""
func validate_references(resources: Dictionary) -> Array:
	var issues := []
	for id in resources.get(DOMAIN+":catalog",{}).get("records",{}):
		var record: Dictionary = resources[DOMAIN+":catalog"].records[id]
		var v: Dictionary = record.value
		var parts: PackedStringArray = v.layout.split("#")
		var layout: Dictionary = resources.get("layout.inputs:"+parts[0],{}).get("records",{}).get(parts[1] if parts.size() == 2 else "",{}).get("value",{})
		var career: Dictionary = resources.get("actor.inputs:catalog",{}).get("records",{}).get(v.actor.get("career",""),{}).get("value",{})
		var policy: Dictionary = resources.get("actor.baseline:policy",{}).get("records",{}).get("player",{}).get("value",{})
		var reason := ""
		if parts.size() != 2 or layout.get("kind") != "layout" or layout.get("data",{}).get("location") != v.location: reason = "Required scenario layout/location absent or changed."
		elif career.get("kind") != "class": reason = "Required playable career absent."
		else:
			for group in ["attributes","skills"]:
				var bounds: Dictionary = policy.get(group,{})
				if v.actor[group].size() != bounds.size(): reason = "Actor assignment identities differ from CHAR policy."
				for key in bounds:
					if not N.integer(v.actor[group].get(key),bounds[key].min,bounds[key].max): reason = "Actor assignment violates CHAR policy."
			var arrivals: Dictionary = layout.data.get("arrivals",{})
			if arrivals.get("routes",[]).filter(func(r: Dictionary): return r.id == v.route and r.kind == "opening").size() != 1: reason = "Required explicit opening route absent."
		if not reason.is_empty(): issues.append({"source":DOMAIN+":catalog","target":id,"reason":reason,"referring":record.identity,"provider":record.winner,"omittable":false})
	return issues
