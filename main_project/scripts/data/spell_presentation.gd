extends RefCounted
## Cosmetic mappings only. MAGIC/COMBAT alone authorize release and contact.
const D = preload("res://scripts/magic/definitions.gd")
const DOMAIN := "av.spells"
const VERSION := "spell-presentation-v1"
var media: RefCounted # Read-only owner target declarations, including aliases.
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"operations":["add","replace","patch"],"required_resources":["profiles"],"reference_domains":[DOMAIN,D.DOMAIN,"item-spell.inputs","av.local-audio","media.assets"],"reference_projection":{D.DOMAIN:"kinds","item-spell.inputs":"kinds"},"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path == "profiles" else "Spell presentation profiles required."
func bundled_contributions() -> Array:
	return [{"root":"res://content/magic","file":"presentation.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/magic/presentation.json")}]
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary: return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}
static func number(n: Variant, low: float, high: float) -> bool: return preload("res://scripts/data/casting_rules.gd").number(n,low,high)
static func media_ref(v: Variant) -> bool:
	return D.keys(v,["provider","key"]) and (v.provider == "@loose" or D.IDs.valid_id(v.provider)) and D.IDs.valid_id(v.key)
static func visual(v: Variant, impact: bool) -> bool:
	if v == null: return true
	var fields := ["source","height_metres","fps","blood","flashing","steady_frame"]
	if impact: fields.append("max_ms")
	if not D.keys(v,fields) or not number(v.height_metres,0.01,30) or not number(v.fps,0.1,120) or not v.blood is bool or not v.flashing is bool or not v.source is Dictionary: return false
	if impact and not D.N.integer(v.max_ms,1,10000): return false
	var s: Dictionary = v.source
	if s.get("kind") == "classic": return D.keys(s,["kind","archive","record"]) and D.N.integer(s.archive,0,999) and D.N.integer(s.record,0,4095) and D.N.integer(v.steady_frame,0,0)
	if s.get("kind") != "images" or not D.keys(s,["kind","frames"]) or not s.frames is Array or s.frames.is_empty() or s.frames.size() > 128 or not D.N.integer(v.steady_frame,0,s.frames.size()-1): return false
	return s.frames.all(func(r): return media_ref(r))
static func clip(v: Variant) -> bool: return v == null or preload("res://scripts/av/audio_clip.gd").valid_reference(v)
func validate_record(id: String, v: Dictionary) -> String:
	if v.get("schema") != VERSION or not v.get("provenance") is Dictionary or v.provenance.is_empty(): return "Spell presentation schema/provenance required."
	if v.get("kind") == "policy" and id == "default":
		if not D.keys(v,["schema","kind","elements","spells","budget","queue_ms","provenance"]) or not D.keys(v.elements,D.ELEMENTS) or not v.spells is Dictionary or not D.keys(v.budget,["flights","impacts","audio"]) or not D.N.integer(v.queue_ms,50,5000): return "Complete spell cue mapping/budget required."
		for limit in v.budget.values():
			if not D.N.integer(limit,1,256): return "Bounded cosmetic budget required."
		for key in v.spells:
			if not D.IDs.valid_id(key): return "Stable spell mapping required."
		for value in v.elements.values()+v.spells.values():
			if not D.IDs.valid_id(value): return "Stable presentation profile required."
	elif v.get("kind") == "profile" and id != "default":
		if not D.keys(v,["schema","kind","flight","impact","impact_modes","cast_audio","impact_audio","provenance"]) or not visual(v.flight,false) or not visual(v.impact,true) or not D.strings(v.impact_modes,D.TARGETS,true): return "Complete supported spell sprite profiles required."
		if not D.keys(v.cast_audio,["clip","player","npc","priority"]) or not D.keys(v.impact_audio,["clip","profile","priority"]): return "Explicit cast/impact audio routing required."
		for sound in [v.cast_audio,v.impact_audio]:
			if not clip(sound.clip) or not D.N.integer(sound.priority,0,8): return "Supported audio reference and priority required."
		for key in [v.cast_audio.player,v.cast_audio.npc,v.impact_audio.profile]:
			if not D.IDs.valid_id(key): return "Stable local-audio profile required."
	else: return "Unknown spell presentation kind/identity."
	return ""
func validate_references(resources: Dictionary) -> Array:
	var rows: Dictionary = resources.get(DOMAIN+":profiles",{}).get("records",{})
	var issues := []
	if rows.get("default",{}).get("value",{}).get("kind") != "policy": return [{"source":DOMAIN,"reason":"Required spell presentation policy missing."}]
	var policy: Dictionary = rows.default.value
	for id in policy.elements.values()+policy.spells.values():
		if rows.get(id,{}).get("value",{}).get("kind") != "profile": issues.append({"source":"default","target":id,"reason":"Required presentation profile missing."})
	for id in policy.spells:
		if resources.get(D.DOMAIN+":catalog",{}).get("records",{}).get(id,{}).get("value",{}).get("kind") != "spell" and resources.get("item-spell.inputs:catalog",{}).get("records",{}).get(id,{}).get("value",{}).get("kind") != "spell_source": issues.append({"source":"default","target":id,"reason":"Required mapped spell identity absent."})
	for id in rows:
		var p: Dictionary = rows[id].value
		if p.kind != "profile": continue
		for audio in [p.cast_audio.player,p.cast_audio.npc,p.impact_audio.profile]:
			if not resources.get("av.local-audio:profiles",{}).get("records",{}).has(audio): issues.append({"source":id,"target":audio,"reason":"Required local audio profile absent."})
		var refs := []
		for cue in [p.flight,p.impact]:
			if cue != null and cue.source.kind == "images":
				for ref in cue.source.frames: refs.append({"ref":ref,"type":"image"})
		for audio in [p.cast_audio,p.impact_audio]:
			if audio.clip is Dictionary: refs.append({"ref":audio.clip,"type":"audio"})
		for selected in refs:
			var ref: Dictionary = selected.ref
			var actual_type: Variant
			var identity: String
			if ref.has("target"):
				var declared: Dictionary = media.target_declaration(ref.target) if media != null else {"id":ref.target,"type":""}
				identity = ref.target
				var row: Dictionary = resources.get("media.assets:targets",{}).get("records",{}).get(declared.id,{}).get("value",{})
				actual_type = row.get("type",declared.type)
			else:
				identity = ref.provider+"/"+ref.key
				actual_type = resources.get("media.assets:exports/"+ref.provider,{}).get("records",{}).get(ref.key,{}).get("value",{}).get("type")
			if actual_type != selected.type: issues.append({"source":id,"target":identity,"reason":"Required compatible spell media reference absent."})
	return issues
