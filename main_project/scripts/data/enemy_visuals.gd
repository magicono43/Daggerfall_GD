extends RefCounted
## DATA definitions for AV. No actor, attack, movement or collision authority.
const DOMAIN := "av.enemy-visuals"
const VERSION := "enemy-visuals-v1"
const E = preload("res://scripts/data/enemy_archetypes.gd")
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"reference_domains":[DOMAIN,"media.assets","av.local-audio"],"operations":["add","replace","patch"],"required_resources":["catalog"],"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path == "catalog" else "Visual definitions use catalog."
func bundled_contributions() -> Array:
	var result := []
	for file in ["visuals.json","classic_visuals.json","flying_visuals.json","enemy_audio.json","caster_images.json","casting_visuals.json","archer_visuals.json","stronghold_visuals.json","warrior_visuals.json"]:
		result.append({"root":"res://content/npc","file":file,"version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/npc/"+file)})
	result.append({"root":"res://content/combat","file":"corpse_images.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/combat/corpse_images.json")})
	return result
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary: return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}
func validate_record(_id: String, v: Dictionary) -> String:
	if v.has("spectral") or v.has("no_shadow"):
		if v.get("kind") != "profile" or not v.get("spectral",false) is bool or not v.get("no_shadow",false) is bool:
			return "Spectral palette and shadow switches require boolean profile values."
		v = v.duplicate()
		v.erase("spectral")
		v.erase("no_shadow")
	if v.has("audio"):
		var audio: Variant = v.audio
		var fields := ["profile","move","bark","attack","move_ns"]
		if audio is Dictionary and audio.has("attract"):
			fields.append("attract")
			var attract: Variant = audio.attract
			if not E.keys(attract,["delay_seconds","radius_metres","move_chance"]) or not attract.delay_seconds is Array or attract.delay_seconds.size() != 2 or not E.N.integer(attract.delay_seconds[0],1,60) or not E.N.integer(attract.delay_seconds[1],attract.delay_seconds[0],60) or not E.number(attract.radius_metres,0.1,64) or not probability(attract.move_chance): return "Bounded attract delay, radius and move/bark chance required."
		if audio is Dictionary and audio.has("attack_chance"):
			fields.append("attack_chance")
			if not probability(audio.attack_chance): return "Bounded cosmetic attack chance required."
		if v.get("kind") != "profile" or not E.keys(audio,fields) or not E.IDs.valid_id(audio.profile) or not E.N.integer(audio.move_ns,50000000,10000000000): return "Bounded explicit creature audio policy required."
		for field in ["move","bark","attack"]:
			if not silent_clip(audio[field]) and not preload("res://scripts/data/combat_feedback.gd").clips([audio[field]]): return "Creature clip must be an ordinal, audio export or explicit -1 omission."
		v = v.duplicate(); v.erase("audio")
	if v.has("hurt_blood"):
		if typeof(v.hurt_blood) != TYPE_BOOL or v.get("kind") != "profile": return "Explicit profile hurt accessibility tag required."
		v = v.duplicate(); v.erase("hurt_blood")
	if v.get("schema") != VERSION or not v.get("provenance") is Dictionary or v.provenance.is_empty(): return "Versioned visual and provenance required."
	match v.get("kind"):
		"appearance":
			if not E.keys(v,["schema","kind","classic_id","label","profiles","provenance"]) or not E.N.integer(v.classic_id,0,255) or not v.label is String or v.label.is_empty() or v.label.length() > 120 or not E.keys(v.profiles,["male","female"]): return "Explicit classic appearance selector required."
			for profile in v.profiles.values():
				if not E.IDs.valid_id(profile): return "Stable appearance profile ID required."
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
			if v.states is Dictionary and v.states.has("cast"): required.append("cast")
			if v.states is Dictionary and v.states.has("transform"):
				required.append_array(["transform","winged","winged-attack"])
				if v.states.has("winged-cast"): required.append("winged-cast")
			if v.states is Dictionary and v.states.has("bow"): required.append("bow")
			if v.death == "cue": required.append("death")
			if not E.keys(v.states,required): return "Complete supported states required."
			for state in v.states:
				var value: Variant = v.states[state]
				if not E.keys(value,["directions"] if state in ["attack","cast","bow","winged-attack","winged-cast"] else ["fps","directions"]): return "Only looping/cue states declare fps; attacks/casts use owner phases."
				if state not in ["attack","cast","bow","winged-attack","winged-cast"] and not E.number(value.fps,0.1,120): return "Finite bounded fps required."
				var count := 1 if state in ["transform","winged","winged-attack","winged-cast"] else 8
				if not value.directions is Array or value.directions.size() != count: return "Explicit direction count required."
				for direction in value.directions:
					if not E.keys(direction,["images","mirror","strike"]) or typeof(direction.mirror) != TYPE_BOOL or not direction.images is Array or direction.images.is_empty() or direction.images.size() > 256: return "Bounded sequence and explicit mirroring required."
					if not E.N.integer(direction.strike,1 if state in ["attack","cast","bow","winged-attack","winged-cast"] else 0,direction.images.size()-1): return "Attack/cast requires a visible release after wind-up; other states require index zero."
					if state not in ["attack","cast","bow","winged-attack","winged-cast"] and direction.strike != 0: return "Strike belongs only to attack/cast."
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
			if value.has("audio"):
				if not resources.get("av.local-audio:profiles",{}).get("records",{}).has(value.audio.profile): issues.append({"source":id,"target":value.audio.profile,"reason":"Required creature local audio policy absent."})
				for field in ["move","bark","attack"]:
					var clip: Variant = value.audio[field]
					if clip is Dictionary and resources.get("media.assets:exports/"+clip.provider,{}).get("records",{}).get(clip.key,{}).get("value",{}).get("type") != "audio": issues.append({"source":id,"reason":"Compatible creature audio export required."})
			for state in value.states.values():
				for direction in state.directions:
					for image in direction.images:
						if records.get(image,{}).get("value",{}).get("kind") != "image": issues.append({"source":id,"target":image,"reason":"Required visual image absent."})
		elif value.kind == "appearance":
			for profile in value.profiles.values():
				if profile != "none" and records.get(profile,{}).get("value",{}).get("kind") != "profile": issues.append({"source":id,"target":profile,"reason":"Required appearance profile absent."})
		elif value.source.kind == "media":
			var source: Dictionary = value.source
			if resources.get("media.assets:exports/"+source.provider,{}).get("records",{}).get(source.key,{}).get("value",{}).get("type") != "image": issues.append({"source":id,"target":source.provider+"/"+source.key,"reason":"Required image export absent or wrong type."})
	for issue in issues:
		issue.referring = records[issue.source].identity.duplicate(true)
		issue.provider = records[issue.source].winner.duplicate(true)
	return issues

static func silent_clip(value: Variant) -> bool:
	return (value is int or value is float) and value == -1
static func probability(value: Variant) -> bool:
	return E.keys(value,["numerator","denominator"]) and E.N.integer(value.denominator,1,1000) and E.N.integer(value.numerator,0,value.denominator)

static func appearance(definitions: RefCounted, classic_id: int, gender: String) -> Dictionary:
	# Read-only point selector. NPC/content owner must explicitly bind the result;
	# pictures do not select actor stats, locomotion, identity or gameplay routes.
	if classic_id < 0 or classic_id > 255 or gender not in ["male","female"]: return {"ok":false,"kind":"invalid_appearance_selector"}
	var read: Dictionary = definitions.query(DOMAIN,"catalog","classic-"+str(classic_id))
	if not read.get("ok",false): return read
	if read.record.value.get("kind") != "appearance": return {"ok":false,"kind":"wrong_appearance_kind"}
	var profile: String = read.record.value.profiles[gender]
	return {"ok":true,"profile":profile,"omitted":profile == "none","identity":read.record.identity.duplicate(true),"provider":read.record.winner.duplicate(true),"content":definitions.content_ticket()}
