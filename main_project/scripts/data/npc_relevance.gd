extends RefCounted
## DATA owns replaceable scheduling policy; no actor lifetime or awareness state.
const DOMAIN := "npc.relevance"
const VERSION := "npc-relevance-v1"
const E = preload("res://scripts/data/enemy_archetypes.gd")
var include_m2 := false
var _ticket := -1
var _index := {}
# DFU checks activation bands on its classic clock while active LOS/movement
# remain continuous. Zero is the explicit every-interval compatibility option.
static func band_interval(policy: Dictionary) -> int: return int(policy.get("band_ns",62500000))

func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"reference_domains":[DOMAIN,"npc.archetypes"],"reference_projection":{DOMAIN:"full","npc.archetypes":"kinds"},"operations":["add","replace","patch"],"required_resources":["profiles"],"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path == "profiles" else "NPC relevance uses profiles."
func bundled_contributions() -> Array:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/relevance.json"))
	if not include_m2:
		for entry: Dictionary in data.entries:
			entry.value.archetypes = []
			entry.value.erase("full_updates")
	return [{"root":"res://content/npc","file":"relevance.json","version":VERSION,"bytes":JSON.stringify(data).to_utf8_buffer()}]
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary: return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}
func validate_record(_id: String, v: Dictionary) -> String:
	if v.has("full_updates"):
		if not E.ids(v.full_updates): return "Full-update bindings require unique archetype IDs."
		v = v.duplicate(); v.erase("full_updates")
	if v.has("band_ns"):
		if not E.N.integer(v.band_ns,0,1000000000): return "Bounded eligible activation-band nanoseconds required."
		v = v.duplicate(); v.erase("band_ns")
	if not E.keys(v,["schema","units","mode","archetypes","source_index","fallback_band","distance_limit","probe_ns","bands","provenance"]) or v.schema != VERSION or v.units != "metres" or v.mode not in ["always","distance-or-sight"]: return "Complete explicit NPC relevance profile required."
	if not E.ids(v.archetypes,256) or typeof(v.source_index) != TYPE_BOOL or not E.N.integer(v.probe_ns,1000000,1000000000) or not E.number(v.distance_limit,0.01,2048): return "Bounded relevance bindings, range and eligible probe interval required."
	if not v.bands is Array or v.bands.is_empty() or v.bands.size() > 256 or not E.N.integer(v.fallback_band,0,v.bands.size()-1): return "Explicit indexed bands and fallback required."
	for band in v.bands:
		if not band is Dictionary or not E.keys(band,["enter_radius","enter_lower","enter_upper","retain_radius","retain_lower","retain_upper"]): return "Complete radius/vertical band required."
		for field in band:
			if not E.number(band[field],0.01 if field.ends_with("radius") else -2048,2048): return "Finite metre band required."
		if band.enter_lower > band.enter_upper or band.retain_lower > band.enter_lower or band.retain_upper < band.enter_upper or band.retain_radius < band.enter_radius: return "Retention must contain the entry band."
	if not v.provenance is Dictionary or v.provenance.is_empty(): return "Relevance provenance required."
	return ""
func validate_references(resources: Dictionary) -> Array:
	var issues := []; var claimed := {}
	var actors: Dictionary = resources.get("npc.archetypes:catalog",{}).get("records",{})
	for id: String in resources.get(DOMAIN+":profiles",{}).get("records",{}):
		# Only the policy record needs field provenance. Referenced archetypes
		# remain kind-only. Attribute a patched list to its own winning file.
		var record: Dictionary = resources[DOMAIN+":profiles"].records[id]
		for field: String in ["archetypes","full_updates"]:
			for actor: String in record.value.get(field,[]):
				var missing: bool = actors.get(actor,{}).get("value",{}).get("kind") != "archetype"
				if missing or claimed.has(actor):
					var context := {"source":id,"record":id,"field":field,"target":actor,
						"provider":record.get("fields",{}).get(field,{})}
					if missing: issues.append(context.merged({"reason":"Relevance binding requires a resolved NPC archetype."}))
					if claimed.has(actor): issues.append(context.merged({"reason":"An archetype has more than one relevance policy."}))
				claimed[actor] = id
	return issues
func begin_candidate(_mods: RefCounted, ticket: int, _registry: RefCounted) -> void:
	_ticket = ticket; _index.clear()
func finish_candidate(resources: Dictionary, valid: bool) -> void:
	_index.clear()
	if not valid: return
	for id: String in resources.get(DOMAIN+":profiles",{}).get("records",{}):
		var record: Dictionary = resources[DOMAIN+":profiles"].records[id]
		var value: Dictionary = record.value
		for actor: String in value.archetypes + value.get("full_updates",[]):
			_index[actor] = {"profile":id,"value":value.duplicate(true),"identity":record.identity.duplicate(true)}
func point_query(ticket: int, context: Dictionary) -> Dictionary:
	if ticket != _ticket: return {"ok":false,"kind":"unpublished_relevance"}
	if not E.keys(context,["archetype"]) or not E.IDs.valid_id(context.archetype): return {"ok":false,"kind":"invalid_relevance_query"}
	var selected: Dictionary = _index.get(context.archetype,{})
	return {"ok":true,"bound":false} if selected.is_empty() else {"ok":true,"bound":true,"profile":selected.profile,"value":selected.value.duplicate(true),"identity":selected.identity.duplicate(true)}
