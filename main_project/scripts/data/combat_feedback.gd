extends RefCounted
const DOMAIN := "av.combat-feedback"
const VERSION := "combat-feedback-v1"
const E = preload("res://scripts/data/enemy_archetypes.gd")
var include_m2 := false
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"reference_domains":[DOMAIN,"media.assets","combat.physical","av.local-audio"],"operations":["add","replace","patch"],"required_resources":["profiles"],"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path == "profiles" else "Combat feedback uses profiles."
func bundled_contributions() -> Array:
	var result := []
	for file in ["feedback.json"]+(["m2_feedback.json"] if include_m2 else []):
		result.append({"root":"res://content/combat","file":file,"version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/combat/"+file)})
	return result
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary: return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}
func validate_record(_id: String, v: Dictionary) -> String:
	if v.has("shield_melee"):
		var shield: Variant = v.shield_melee
		if not shield is Dictionary: return "Player Shield melee feedback must be a dictionary."
		for key in shield:
			if key in ["enabled","flash","voice"]:
				if typeof(shield[key]) != TYPE_BOOL: return "Shield melee switches must be boolean."
			elif key in ["impact","natural_impact"]:
				if not clips(shield[key]): return "Bounded Shield melee sound alternatives required."
			else: return "Unknown Shield melee feedback field."
		v = v.duplicate(); v.erase("shield_melee")
	if v.has("environment"):
		if not E.keys(v.environment,["natural","weapon"]) or not clips(v.environment.natural) or not clips(v.environment.weapon): return "Explicit ordinary environment impact clips required."
		v = v.duplicate(); v.erase("environment")
	if v.has("audio"):
		var audio: Variant = v.audio.duplicate() if v.audio is Dictionary else v.audio
		if audio is Dictionary: audio.erase("player_voice"); audio.erase("draw")
		if not E.keys(audio,["swing","impact","voice"]): return "Explicit combat audio profiles required."
		for id in v.audio.values():
			if not E.IDs.valid_id(id): return "Invalid combat audio profile."
		v = v.duplicate(); v.erase("audio")
	if not v.has("player_flash"): return "Explicit player flash policy required."
	if not E.keys(v.get("priorities"),["impact","voice","swing"]): return "Explicit cue priorities required."
	for priority in v.priorities.values():
		if not E.N.integer(priority,0,8): return "Cue priorities must be in 0..8."
	v = v.duplicate(); v.erase("priorities")
	if v.has("swing_sources"):
		if not v.swing_sources is Dictionary or v.swing_sources.size() > 256: return "Bounded source sound mappings required."
		for id in v.swing_sources:
			if not E.IDs.valid_id(id) or not clips(v.swing_sources[id]): return "Explicit source swing clips required."
		v = v.duplicate(); v.erase("swing_sources")
	if v.has("player_flash"):
		var flash: Variant = v.player_flash
		if not E.keys(flash,["duration","normal_alpha","reduced_alpha"]) or not E.number(flash.duration,0.05,0.5) or not E.number(flash.normal_alpha,0,0.6) or not E.number(flash.reduced_alpha,0,0.15) or flash.reduced_alpha > flash.normal_alpha: return "Bounded normal/steady reduced flash required."
		v = v.duplicate(); v.erase("player_flash")
	if v.has("player_voices"):
		if not v.player_voices is Dictionary or v.player_voices.size() > 256: return "Bounded race/gender voice mappings required."
		for mapping in v.player_voices.values():
			if not E.keys(mapping,["light","heavy"]) or not clips(mapping.light) or not clips(mapping.heavy): return "Explicit voice alternatives required."
		v = v.duplicate(); v.erase("player_voices")
	if not E.keys(v,["schema","models","profiles","swing","provenance"]) or v.schema != VERSION or not v.provenance is Dictionary or v.provenance.is_empty() or not v.models is Dictionary or not v.profiles is Dictionary or v.profiles.size() > 256: return "Complete bounded feedback policy required."
	for model in v.models:
		if not E.IDs.valid_id(model) or not v.profiles.has(v.models[model]): return "Explicit model feedback mapping required."
	for id in v.profiles:
		var p: Variant = v.profiles[id]
		if p is Dictionary and p.has("body_fall"):
			if not clips(p.body_fall): return "Bounded optional remains sound alternatives required."
			p = p.duplicate(); p.erase("body_fall")
		if not E.keys(p,["blood","parry","impact","light_voice","heavy_voice","voice_chance","heavy_threshold","humanoid","anatomy"]) or typeof(p.humanoid) != TYPE_BOOL or not E.N.integer(p.voice_chance,0,100) or not p.anatomy is String or p.anatomy.is_empty(): return "Explicit anatomy, sounds and voice predicates required."
		if not E.keys(p.heavy_threshold,["numerator","denominator"]) or not E.N.integer(p.heavy_threshold.denominator,1,1000) or not E.N.integer(p.heavy_threshold.numerator,0,p.heavy_threshold.denominator): return "Bounded rational heavy-voice threshold required."
		for key in ["parry","impact","light_voice","heavy_voice"]:
			if not clips(p[key]): return "Bounded sound ordinals required; empty permits silence."
		var b: Variant = p.blood
		if b is Dictionary and b.has("images"):
			if not b.images is Array or b.images.is_empty() or b.images.size() > 256: return "Bounded replacement cue sequence required."
			for image in b.images:
				if not preload("res://scripts/data/first_person_visuals.gd").media_reference(image): return "Exact replacement cue exports required."
			b = b.duplicate(); b.erase("images")
		if not E.keys(b,["archive","record","fps","size","blood","flashing","required"]) or not E.N.integer(b.archive,0,999) or not E.N.integer(b.record,-1,4095) or not E.number(b.fps,0.1,60) or not E.number(b.size,0.01,4): return "Bounded classic blood visual required; record -1 omits."
		for key in ["blood","flashing","required"]:
			if typeof(b[key]) != TYPE_BOOL: return "Accessibility/requiredness tags required."
	return "" if clips(v.swing) else "Swing sounds required."
static func clips(values: Variant) -> bool:
	if not values is Array or values.size() > 32: return false
	for value in values:
		if not E.N.integer(value,0,10000) and not preload("res://scripts/data/first_person_visuals.gd").media_reference(value): return false
	return true
func validate_references(resources: Dictionary) -> Array:
	var records: Dictionary = resources.get(DOMAIN+":profiles",{}).get("records",{})
	var issues: Array = []
	if not records.has("stock"): issues.append({"source":"combat-feedback","target":"stock","reason":"Stock feedback policy required."})
	for id in records:
		var v: Dictionary = records[id].value
		for audio_profile in v.get("audio",{}).values():
			if not resources.get("av.local-audio:profiles",{}).get("records",{}).has(audio_profile):
				issues.append(_cue_issue(records[id],"audio",audio_profile,"Audio profile missing."))
		for model_id in v.models:
			if model_id not in ["humanoid","monster"] and resources.get("combat.physical:profiles",{}).get("records",{}).get(model_id,{}).get("value",{}).get("kind") != "model": issues.append({"source":id,"target":model_id,"reason":"Explicit physical feedback model must exist."})
		_check_exports(resources,records[id],"swing",v.swing,issues)
		for sounds in v.get("swing_sources",{}).values(): _check_exports(resources,records[id],"swing_sources",sounds,issues)
		var audio: Array = []
		for key in ["impact","natural_impact"]: audio.append_array(v.get("shield_melee",{}).get(key,[]))
		for environment_clips in v.get("environment",{}).values(): audio.append_array(environment_clips)
		var images: Array = []
		for p in v.profiles.values():
			audio.append_array(p.get("body_fall",[]))
			for key in ["parry","impact","light_voice","heavy_voice"]: audio.append_array(p[key])
			images.append_array(p.blood.get("images",[]))
		for mapping in v.get("player_voices",{}).values(): audio.append_array(mapping.light); audio.append_array(mapping.heavy)
		for references in [audio,images]:
			for reference in references:
				if not reference is Dictionary: continue
				var expected := "audio" if is_same(references,audio) else "image"
				if resources.get("media.assets:exports/"+reference.provider,{}).get("records",{}).get(reference.key,{}).get("value",{}).get("type") != expected: issues.append({"source":id,"target":reference.provider+"/"+reference.key,"reason":"Compatible cue export required."})
	return issues

static func _check_exports(resources: Dictionary, record: Dictionary, field: String, references: Array, issues: Array) -> void:
	for reference in references:
		if not reference is Dictionary: continue
		var target: Dictionary = resources.get("media.assets:exports/"+reference.provider,{}).get("records",{}).get(reference.key,{})
		if target.get("value",{}).get("type") == "audio": continue
		var issue := _cue_issue(record,field,reference.provider+"/"+reference.key,"Compatible cue export required.")
		if not target.is_empty(): issue.target_provider = target.fields.type
		issues.append(issue)

static func _cue_issue(record: Dictionary, field: String, target: String, reason: String) -> Dictionary:
	# A later patch to a different field does not own this reference.
	var source: Dictionary = record.fields[field]
	return {"source":record.identity.record,"referring":record.identity,"field":field,"target":target,"reason":reason,
		"provider":source,"token":source.get("token",""),"omittable":not str(source.provider).begins_with("@shipped/")}
