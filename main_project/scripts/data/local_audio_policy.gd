extends RefCounted
## Replaceable AV engineering policy. No hearing, geometry or cue eligibility.
const DOMAIN := "av.local-audio"
const VERSION := "local-audio-v1"
const SCENERY := "dungeon-scenery"
const AMBIENCE := "dungeon-ambience"
const PROGRAM := "dungeon-ambience-v1"
const SPOT := "dungeon-spot-v1"
const SCENERY_SCHEMA := "dungeon-scenery-audio-v1"
const E = preload("res://scripts/data/enemy_archetypes.gd")
const Clip = preload("res://scripts/av/audio_clip.gd")
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"reference_domains":[DOMAIN,"media.assets"],
		"reference_projection":{"media.assets":"selected_values"},"operations":["add","replace","patch"],
		"required_resources":["profiles",AMBIENCE],"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String:
	return "" if path in ["profiles",SCENERY,AMBIENCE] else "Local audio uses profiles, dungeon-scenery and dungeon-ambience."
func bundled_contributions() -> Array:
	var result := []
	for file in ["local_audio.json","dungeon_scenery_audio.json","dungeon_ambience.json"]:
		result.append({"root":"res://content/av","file":file,"version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/av/"+file)})
	return result
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary: return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}
static func scenery_id(archive: int, record: int) -> String:
	return "flat-%d-%d" % [archive,record]

static func _ambience_reason(id: String, p: Dictionary) -> String:
	if not p.get("provenance") is Dictionary or p.provenance.is_empty(): return "Dungeon ambience requires provenance."
	if p.schema == SPOT:
		if id == "dungeon" or not E.keys(p,["schema","sound","weight","provenance"]) or not E.N.integer(p.weight,0,10000):
			return "A named dungeon cue needs a weight from 0 to 10000."
		if not Clip.valid_reference(p.sound) or (p.sound is Dictionary and p.sound.has("target")):
			return "Dungeon cues require a classic sound ordinal/ID or exact audio export."
		return ""
	if id != "dungeon" or not E.keys(p,["schema","enabled","interval_seconds","distance_metres","placement","profile","cues","provenance"]):
		return "A complete dungeon ambience program is required."
	if typeof(p.enabled) != TYPE_BOOL or not E.IDs.valid_id(p.profile) or p.placement not in ["sphere","horizontal"]:
		return "Invalid dungeon ambience switch, profile or placement."
	var times: Variant = p.interval_seconds
	var distances: Variant = p.distance_metres
	if not times is Array or times.size() != 2 or not E.N.integer(times[0],1,3600) or not E.N.integer(times[1],int(times[0]),3600):
		return "Use two ordered whole seconds from 1 to 3600."
	if not distances is Array or distances.size() != 2 or not E.number(distances[0],0,500) or not E.number(distances[1],float(distances[0]),500):
		return "Use two ordered finite distances from 0 to 500 metres."
	if not E.ids(p.cues) or "dungeon" in p.cues: return "Use up to 64 unique dungeon cue IDs."
	return ""

func validate_record(id: String, p: Dictionary) -> String:
	if p.get("schema") in [PROGRAM,SPOT]: return _ambience_reason(id,p)
	if p.get("schema") == SCENERY_SCHEMA:
		if not E.keys(p,["schema","archive","record","sound","profile","provenance"]) or not E.N.integer(p.archive,0,999) or not E.N.integer(p.record,0,4095) or id != scenery_id(int(p.archive),int(p.record)) or not E.IDs.valid_id(p.profile) or not p.provenance is Dictionary or p.provenance.is_empty():
			return "A dungeon scenery loop requires a matching flat selector, profile and provenance."
		if p.sound != null and (not Clip.valid_reference(p.sound) or (p.sound is Dictionary and p.sound.has("target"))):
			return "Use a classic sound ordinal/ID, exact audio export, or null for silence."
		return ""
	var fields := ["schema","routing","gain","near_metres","far_metres","exponent","muffling","obstructed_gain","cutoff_hz","response_seconds","max_seconds","priority","provenance"]
	if p.has("rolloff"):
		fields.append("rolloff")
		if p.rolloff not in ["power","inverse"]: return "Unsupported distance rolloff."
	if p.has("loop_repair"):
		fields.append("loop_repair")
		var repair: Variant = p.loop_repair
		if not E.keys(repair,["pcm_sha256","seam_frames","spans"]) or not repair.pcm_sha256 is String or repair.pcm_sha256.length() != 64 or repair.pcm_sha256.left(1) in ["+","-"] or not repair.pcm_sha256.is_valid_hex_number(false):
			return "Loop repair needs an exact SHA-256 PCM identity."
		if not E.N.integer(repair.seam_frames,1,512) or not repair.spans is Array or repair.spans.size() > 64: return "Bounded loop repair required."
		var last := 0
		for span in repair.spans:
			if not span is Array or span.size() != 2 or not E.N.integer(span[0],last+1,100000000) or not E.N.integer(span[1],int(span[0]),int(span[0])+31): return "Ordered, short, inclusive PCM click spans required."
			last = int(span[1])+1
	if not E.keys(p,fields) or p.schema != VERSION: return "Complete local audio profile required."
	if p.routing not in ["world","listener","interface"] or typeof(p.muffling) != TYPE_BOOL or not p.provenance is Dictionary or p.provenance.is_empty(): return "Explicit routing, muffling and provenance required."
	for bounds in [["gain",0,2],["near_metres",0.1,100],["far_metres",0.2,500],["exponent",0.1,8],["obstructed_gain",0,1],["cutoff_hz",100,20000],["response_seconds",0.02,2],["max_seconds",0.1,120]]:
		if not E.number(p[bounds[0]],bounds[1],bounds[2]): return "Invalid local audio tuning: "+bounds[0]
	if p.far_metres <= p.near_metres or not E.N.integer(p.priority,0,8): return "Ordered falloff and bounded priority required."
	return ""

func validate_source_record(_id: String, value: Dictionary, _fields: Dictionary, path: String, source: Dictionary, identity: Dictionary) -> Dictionary:
	var allowed := [PROGRAM,SPOT] if path == AMBIENCE else ([SCENERY_SCHEMA] if path == SCENERY else [VERSION])
	if value.get("schema") in allowed: return {"ok":true}
	return {"ok":false,"kind":"invalid","reason":"Incorrect schema for local audio resource path.","referring":identity,"provider":source}

func reference_targets(_domain: String, resources: Dictionary) -> Array:
	var targets := []
	for path: String in [SCENERY,AMBIENCE]:
		for row: Dictionary in resources.get(DOMAIN+":"+path,{}).get("records",{}).values():
			var sound: Variant = row.value.get("sound")
			if sound is Dictionary and sound.has("provider"):
				targets.append("exports/"+sound.provider+"#"+sound.key)
	return targets

func validate_references(resources: Dictionary) -> Array:
	var records: Dictionary = resources.get(DOMAIN+":profiles",{}).get("records",{})
	var issues: Array = []
	for id in ["player-step","player-landing","player-swing","world-impact","creature-voice","interface"]:
		if not records.has(id): issues.append({"source":DOMAIN,"target":id,"reason":"Required stock audio profile missing."})
	var program: Dictionary = resources.get(DOMAIN+":"+AMBIENCE,{}).get("records",{})
	if not program.has("dungeon"):
		issues.append({"source":DOMAIN,"target":"dungeon","reason":"Required dungeon ambience program missing."})
	else:
		var schedule: Dictionary = program.dungeon
		for id: String in schedule.value.cues:
			if not program.has(id): issues.append(_audio_issue(schedule,schedule.fields.cues,id,"Missing ambient cue."))
	for path: String in [SCENERY,AMBIENCE]:
		var label := "scenery" if path == SCENERY else "ambient"
		for record: Dictionary in resources.get(DOMAIN+":"+path,{}).get("records",{}).values():
			var v: Dictionary = record.value
			if path == SCENERY and v.sound == null: continue
			if v.has("profile"):
				var profile: Dictionary = records.get(v.profile,{})
				var source: Dictionary = record.fields.profile
				if profile.is_empty():
					issues.append(_audio_issue(record,source,v.profile,"Required "+label+" profile is absent."))
				elif profile.value.routing != "world":
					# A changed routing can break an unchanged shipped selector.
					if str(source.provider).begins_with("@shipped/"): source = profile.fields.routing
					issues.append(_audio_issue(record,source,v.profile,"Dungeon "+label+" requires a world audio profile."))
			var sound: Variant = v.get("sound")
			if sound is Dictionary and sound.has("provider"):
				var target: String = sound.provider+"/"+sound.key
				var exports: Dictionary = resources.get("media.assets:exports/"+sound.provider,{}).get("records",{})
				if not exports.has(sound.key):
					issues.append(_audio_issue(record,record.fields.sound,target,"Required "+label+" audio export is absent."))
				elif exports[sound.key].value.type != "audio":
					issues.append(_audio_issue(record,record.fields.sound,target,"Selected "+label+" export is not audio."))
	return issues

static func _audio_issue(record: Dictionary, winner: Dictionary, target: String, reason: String) -> Dictionary:
	return {"source":record.identity.record,"referring":record.identity.duplicate(true),"target":target,"reason":reason,"provider":winner.duplicate(true),"token":winner.get("token",""),"omittable":not str(winner.provider).begins_with("@shipped/")}
