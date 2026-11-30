extends RefCounted
## DATA definitions for AV. No actor, attack, movement or collision authority.
const DOMAIN := "av.enemy-visuals"
const VERSION := "enemy-visuals-v1"
const E = preload("res://scripts/data/enemy_archetypes.gd")
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"reference_domains":[DOMAIN,"media.assets"],"operations":["add","replace","patch"],"required_resources":["catalog"],"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path == "catalog" else "Visual definitions use catalog."
func bundled_contributions() -> Array:
	return [{"root":"res://content/npc","file":"visuals.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/npc/visuals.json")}]
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary: return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}
func validate_record(_id: String, v: Dictionary) -> String:
	if v.has("hurt_blood"):
		if typeof(v.hurt_blood) != TYPE_BOOL or v.get("kind") != "profile": return "Explicit profile hurt accessibility tag required."
		v = v.duplicate(); v.erase("hurt_blood")
	if v.get("schema") != VERSION or not v.get("provenance") is Dictionary or v.provenance.is_empty(): return "Versioned visual and provenance required."
	match v.get("kind"):
		"image":
			if not E.keys(v,["schema","kind","source","world_size","pivot","provenance"]) or not v.source is Dictionary: return "Explicit image source, metre size and normalized pivot required."
			if not v.world_size is Array or v.world_size.size() != 2 or not v.pivot is Array or v.pivot.size() != 2: return "Two-dimensional size and pivot required."
			for size in v.world_size:
				if not E.number(size,0.001,64): return "Finite positive image extent required."
			for pivot in v.pivot:
				if not E.number(pivot,0,1): return "Pivot must lie within the image."
			if v.source.get("kind") == "classic":
				if not E.keys(v.source,["kind","archive","record","frame"]) or not E.N.integer(v.source.archive,0,999) or not E.N.integer(v.source.record,0,4095) or not E.N.integer(v.source.frame,0,255): return "Bounded classic address required."
			elif v.source.get("kind") == "media":
				if not E.keys(v.source,["kind","provider","key"]) or not v.source.provider is String or not E.IDs.valid_id(v.source.key): return "Exact media provider/export required."
			else: return "Unsupported visual source; only classic images and declared media image exports are supported."
		"profile":
			if not E.keys(v,["schema","kind","scale","sampling","states","death","provenance"]) or not E.number(v.scale,0.01,16) or v.sampling not in ["nearest","linear"] or v.death not in ["omit","cue"]: return "Explicit bounded sprite profile required; models/shaders are unsupported."
			var required := ["idle","move","attack","hurt"]
			if v.death == "cue": required.append("death")
			if not E.keys(v.states,required): return "Complete supported states required."
			for state in v.states:
				var value: Variant = v.states[state]
				if not E.keys(value,["directions"] if state == "attack" else ["fps","directions"]): return "Only looping/cue states declare fps; attacks use captured COMBAT phases."
				if state != "attack" and not E.number(value.fps,0.1,120): return "Finite bounded fps required."
				if not value.directions is Array or value.directions.size() != 8: return "Eight explicit directions required."
				for direction in value.directions:
					if not E.keys(direction,["images","mirror","strike"]) or typeof(direction.mirror) != TYPE_BOOL or not direction.images is Array or direction.images.is_empty() or direction.images.size() > 256: return "Bounded sequence and explicit mirroring required."
					if not E.N.integer(direction.strike,1 if state == "attack" else 0,direction.images.size()-1): return "Attack requires a visible strike after wind-up; other states require index zero."
					if state != "attack" and direction.strike != 0: return "Strike belongs only to attack."
					for id in direction.images:
						if not E.IDs.valid_id(id): return "Stable image identities required."
		_: return "Unsupported visual definition kind."
	return ""
func validate_references(resources: Dictionary) -> Array:
	var records: Dictionary = resources.get(DOMAIN+":catalog",{}).get("records",{})
	var issues: Array = []
	for id in records:
		var value: Dictionary = records[id].value
		if value.kind == "profile":
			for state in value.states.values():
				for direction in state.directions:
					for image in direction.images:
						if records.get(image,{}).get("value",{}).get("kind") != "image": issues.append({"source":id,"target":image,"reason":"Required visual image absent."})
		elif value.source.kind == "media":
			var source: Dictionary = value.source
			if resources.get("media.assets:exports/"+source.provider,{}).get("records",{}).get(source.key,{}).get("value",{}).get("type") != "image": issues.append({"source":id,"target":source.provider+"/"+source.key,"reason":"Required image export absent or wrong type."})
	for issue in issues:
		issue.referring = records[issue.source].identity.duplicate(true)
		issue.provider = records[issue.source].winner.duplicate(true)
	return issues
