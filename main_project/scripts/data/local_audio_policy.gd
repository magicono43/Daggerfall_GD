extends RefCounted
## Replaceable AV engineering policy. No hearing, geometry or cue eligibility.
const DOMAIN := "av.local-audio"
const VERSION := "local-audio-v1"
const SCENERY := "dungeon-scenery"
const SCENERY_SCHEMA := "dungeon-scenery-audio-v1"
const E = preload("res://scripts/data/enemy_archetypes.gd")
const Clip = preload("res://scripts/av/audio_clip.gd")
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"reference_domains":[DOMAIN,"media.assets"],
		"reference_projection":{"media.assets":"selected_values"},"operations":["add","replace","patch"],
		"required_resources":["profiles"],"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String:
	return "" if path in ["profiles",SCENERY] else "Local audio uses profiles and dungeon-scenery."
func bundled_contributions() -> Array:
	var result := []
	for file in ["local_audio.json","dungeon_scenery_audio.json"]:
		result.append({"root":"res://content/av","file":file,"version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/av/"+file)})
	return result
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary: return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}
static func scenery_id(archive: int, record: int) -> String:
	return "flat-%d-%d" % [archive,record]

func validate_record(id: String, p: Dictionary) -> String:
	if p.get("schema") == SCENERY_SCHEMA:
		if not E.keys(p,["schema","archive","record","sound","profile","provenance"]) or not E.N.integer(p.archive,0,999) or not E.N.integer(p.record,0,4095) or id != scenery_id(int(p.archive),int(p.record)) or not E.IDs.valid_id(p.profile) or not p.provenance is Dictionary or p.provenance.is_empty():
			return "A dungeon scenery loop requires a matching flat selector, profile and provenance."
		if p.sound != null and (not Clip.valid_reference(p.sound) or (p.sound is Dictionary and p.sound.has("target"))):
			return "Use a classic sound ordinal/ID, exact audio export, or null for silence."
		return ""
	var fields := ["schema","routing","gain","near_metres","far_metres","exponent","muffling","obstructed_gain","cutoff_hz","response_seconds","max_seconds","priority","provenance"]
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
	var expected := SCENERY_SCHEMA if path == SCENERY else VERSION
	if value.schema == expected: return {"ok":true}
	return {"ok":false,"kind":"invalid","reason":"Incorrect schema for local audio resource path.","referring":identity,"provider":source}

func reference_targets(_domain: String, resources: Dictionary) -> Array:
	var targets := []
	var scenery: Dictionary = resources.get(DOMAIN+":"+SCENERY,{}).get("records",{})
	for id: String in scenery:
		var sound: Variant = scenery[id].value.sound
		if sound is Dictionary and sound.has("provider"):
			targets.append("exports/"+sound.provider+"#"+sound.key)
	return targets

func validate_references(resources: Dictionary) -> Array:
	var records: Dictionary = resources.get(DOMAIN+":profiles",{}).get("records",{})
	var issues: Array = []
	for id in ["player-step","player-landing","player-swing","world-impact","creature-voice","interface"]:
		if not records.has(id): issues.append({"source":DOMAIN,"target":id,"reason":"Required stock audio profile missing."})
	var scenery: Dictionary = resources.get(DOMAIN+":"+SCENERY,{}).get("records",{})
	for id: String in scenery:
		var record: Dictionary = scenery[id]
		var v: Dictionary = record.value
		if v.sound == null: continue
		var profile: Dictionary = records.get(v.profile,{})
		if profile.is_empty():
			issues.append(_scenery_issue(record,record.fields.profile,v.profile,"Required scenery profile is absent."))
		elif profile.value.routing != "world":
			# A replacement routing can break an unchanged shipped binding.
			# A selector choosing a listener/interface profile owns that choice.
			var source: Dictionary = record.fields.profile
			if str(source.provider).begins_with("@shipped/"): source = profile.fields.routing
			issues.append(_scenery_issue(record,source,v.profile,"Dungeon scenery requires a world audio profile."))
		if v.sound is Dictionary and v.sound.has("provider"):
			var target: String = v.sound.provider+"/"+v.sound.key
			var exports: Dictionary = resources.get("media.assets:exports/"+v.sound.provider,{}).get("records",{})
			if not exports.has(v.sound.key):
				issues.append(_scenery_issue(record,record.fields.sound,target,"Required scenery audio export is absent."))
			elif exports[v.sound.key].value.type != "audio":
				issues.append(_scenery_issue(record,record.fields.sound,target,"Selected scenery export is not audio."))
	return issues

static func _scenery_issue(record: Dictionary, winner: Dictionary, target: String, reason: String) -> Dictionary:
	return {"source":record.identity.record,"referring":record.identity.duplicate(true),"target":target,"reason":reason,"provider":winner.duplicate(true),"token":winner.get("token",""),"omittable":not str(winner.provider).begins_with("@shipped/")}
