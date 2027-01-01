extends RefCounted
## Candidate-validated profiles indexed by committed site and setting.
const DOMAIN := "av.dungeon-music"
const VERSION := "dungeon-music-v1"
const DEFAULT := "dungeon"
const PLAYLISTS := "playlists"
const ENVIRONMENTS := "settings"
const SITES := "sites"
const APPROACHES := "approaches"
const FILE := "res://content/av/dungeon_music.json"
const E = preload("res://scripts/data/enemy_archetypes.gd")
const Geo = preload("res://scripts/data/geography_inputs.gd")
const Media = preload("res://scripts/data/media_replacements.gd")
const HMI := ["DUNGEON","DUNGEON5","DUNGEON6","DUNGEON7","DUNGEON8","DUNGEON9",
	"GDNGN10","GDNGN11","GDUNGN4","GDUNGN9","04","05","07","15","28"]
var media: RefCounted
var _ticket := -1
var _playlists := {}
var _sites := {}
var _approaches := {}
const SETTINGS := ["sunny","cloudy","overcast","rain","snow","night","tavern","shop","mages","interior","knight","palace","castle","court","temple-good","temple-neutral","temple-bad"]
const ADDITIONAL := ["GDAY___D","SWIMMING","GSUNNY2","SUNNYDAY","02","03","22","29","12","13","GPALAC","OVERCAST","OVERLONG","RAINING","08","20","GSNOW__B","OVERSNOW","SNOWING","10","11","GCURSE","GEERIE","GRUINS","18","21","SQUARE_2","TAVERN","FOLK1","FOLK2","FOLK3","GSHOP","GMAGE_3","MAGIC_2","23","17","06","GGOOD","GNEUT","GBAD"]

func declare_targets(classic: RefCounted) -> Dictionary:
	for title: String in HMI+ADDITIONAL:
		var target := "song."+title.to_lower()
		var checked: Dictionary = media.register_target(target,"midi",[],classic.dungeon_score_input.bind(title+".HMI"),true)
		if not checked.ok: return checked
	return {"ok":true}

func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"reference_domains":[DOMAIN,Media.DOMAIN,Geo.DOMAIN],
		"reference_projection":{Media.DOMAIN:"selected_values",Geo.DOMAIN:"selected_values"},
		"operations":["add","replace","patch"],"required_resources":[PLAYLISTS,ENVIRONMENTS],"capabilities":["data."+VERSION]}

func validate_resource_path(path: String) -> String:
	return "" if path in [PLAYLISTS,ENVIRONMENTS,SITES,APPROACHES] else "Music uses playlists, settings, sites and approaches."

func bundled_contributions() -> Array:
	var sources := []
	for path: String in [FILE,FILE.get_base_dir()+"/setting_music.json"]:
		sources.append({"root":path.get_base_dir(),"file":path.get_file(),"version":VERSION,"bytes":FileAccess.get_file_as_bytes(path)})
	return sources

func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary:
	return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}

func validate_record(_id: String, value: Dictionary) -> String:
	if value.get("schema") != VERSION or not value.get("provenance") is Dictionary or value.provenance.is_empty():
		return "Versioned dungeon music record and provenance required."
	if value.get("kind") == "approach":
		if not E.keys(value,["schema","kind","location","tiles","priority","provenance"]) or not Geo.valid_ref(value.location):
			return "Music approach requires a location reference, padding and priority."
		if not E.N.integer(value.tiles,0,128) or not E.N.integer(value.priority,-32768,32767):
			return "Use 0–128 extra tiles and a signed 16-bit priority."
		return ""
	if value.get("kind") == "site":
		var fields := ["schema","kind","location","playlist","seed","provenance"]
		if value.has("setting"):
			if value.setting not in SETTINGS+[DEFAULT] or value.setting=="court": return "Unknown or reserved site setting."
			fields.append("setting")
		if not E.keys(value,fields) or not Geo.valid_ref(value.location) or not E.IDs.valid_id(value.playlist):
			return "Site requires a location reference and playlist ID."
		return "" if value.seed == null or E.N.integer(value.seed,0,65535) else "Site seed must be null or an unsigned 16-bit compatible seed."
	var keys := ["schema","kind","tracks","selection","switch_at","blend_seconds","fallback","provenance"]
	if value.has("weather_switch"):
		if value.weather_switch not in ["prompt","boundary"]: return "Invalid outdoor music switch."
		keys.append("weather_switch")
	if not E.keys(value,keys) or value.kind != "playlist":
		return "Complete dungeon playlist required."
	if not E.ids(value.tracks) or value.tracks.is_empty() or value.selection not in ["classic-dungeon","fixed","shuffle","daily","rotation","random"]:
		return "Playlist requires 1–64 distinct logical tracks and a supported selection policy."
	if value.selection == "fixed" and value.tracks.size() != 1: return "A fixed theme requires one track."
	if value.switch_at not in ["prompt","boundary"]: return "Use prompt or boundary switching for a distinct playlist."
	if not E.number(value.blend_seconds,0,5): return "Blend duration must be finite and within 0–5 seconds."
	if value.fallback != null and (not E.IDs.valid_id(value.fallback) or value.fallback in value.tracks):
		return "Optional fallback must be a distinct logical track."
	return ""

func validate_source_record(_id: String, value: Dictionary, _fields: Dictionary, path: String, _source: Dictionary, _identity: Dictionary) -> Dictionary:
	if value.kind == {SITES:"site",APPROACHES:"approach"}.get(path,"playlist"): return {"ok":true}
	return {"ok":false,"kind":"invalid","reason":"Dungeon music record kind does not match the resource path."}

func reference_targets(domain: String, resources: Dictionary) -> Array:
	var targets := {}
	if domain == Geo.DOMAIN:
		for path: String in [SITES,APPROACHES]:
			for record: Dictionary in _records(resources,path).values(): targets[record.value.location] = true
	else:
		for record: Dictionary in _records(resources,PLAYLISTS).values()+_records(resources,ENVIRONMENTS).values():
			for track: String in _tracks(record.value):
				targets["targets#"+media.target_declaration(track).id] = true
	return targets.keys()

func validate_references(resources: Dictionary) -> Array:
	var issues := []
	var playlists := _records(resources,PLAYLISTS).duplicate()
	var settings := _records(resources,ENVIRONMENTS)
	for id: String in settings:
		if id in SETTINGS and settings[id].value.selection=="classic-dungeon":
			issues.append(_issue(settings[id],"selection","A stock non-dungeon setting has no dungeon seed."))
		if playlists.has(id):
			# Point at the conflicting declaration, even if another package
			# later changed its tracks. A shipped ID owns its original path.
			var conflict: Dictionary = settings[id] if id==DEFAULT else playlists[id]
			issues.append(_issue(conflict,"kind","Ambiguous setting playlist "+id))
		else: playlists[id] = settings[id]
	for setting: String in [DEFAULT]+SETTINGS:
		var path := PLAYLISTS if setting==DEFAULT else ENVIRONMENTS
		if _records(resources,path).has(setting): continue
		var source: Dictionary = resources.get(DOMAIN+":"+path,{}).get("replacement_source",{})
		var issue := {"source":DOMAIN+":"+path+"#"+setting,"reason":"Missing setting playlist "+setting}
		if not source.is_empty():
			# Setup and Content Diagnostics display source and reason directly.
			issue.target = issue.source
			issue.source = str(source.provider)+"/"+str(source.file)
			issue.provider = source
			issue.token = source.get("token","")
			issue.omittable = not issue.token.is_empty() and not str(source.provider).begins_with("@shipped/")
		issues.append(issue)
	for record: Dictionary in playlists.values():
		for track: String in _tracks(record.value):
			if not media.candidate_music_target(resources,track):
				var field := "fallback" if track == record.value.fallback else "tracks"
				issues.append(_issue(record,field,"Track must resolve to a declared MIDI or recorded music target: "+track))
	var seen := {}
	for record: Dictionary in _records(resources,SITES).values()+_records(resources,APPROACHES).values():
		var site: Dictionary = record.value
		var path: String = site.location.get_slice("#",0)
		var id: String = site.location.get_slice("#",1)
		var location: Dictionary = resources.get(Geo.DOMAIN+":"+path,{}).get("records",{}).get(id,{})
		if location.get("value",{}).get("kind") != "location":
			issues.append(_issue(record,"location","Dungeon music site must refer to a published location."))
		var match_key := [site.location,"approach" if site.kind=="approach" else site.get("setting",DEFAULT)]
		if seen.has(match_key): issues.append(_issue(record,"location","Ambiguous dungeon music site mapping."))
		seen[match_key] = true
		if site.kind=="approach": continue
		if not playlists.has(site.playlist): issues.append(_issue(record,"playlist","Dungeon music site requires a declared playlist."))
		elif site.get("setting",DEFAULT)!=DEFAULT and playlists[site.playlist].value.selection=="classic-dungeon" and site.seed==null:
			issues.append(_issue(record,"seed","Non-dungeon settings require an explicit dungeon seed."))
	return issues

func begin_candidate(_mods: RefCounted, ticket: int, _registry: RefCounted) -> void:
	_ticket = ticket
	_playlists.clear()
	_sites.clear()
	_approaches.clear()

func finish_candidate(resources: Dictionary, valid: bool) -> void:
	if not valid: return
	var playlists := _records(resources,PLAYLISTS).merged(_records(resources,ENVIRONMENTS))
	for record: Dictionary in _records(resources,APPROACHES).values():
		_approaches[record.value.location] = {"tiles":int(record.value.tiles),"priority":int(record.value.priority),"winner":record.winner}
	for id: String in playlists:
		var record: Dictionary = playlists[id]
		_playlists[id] = {"profile":record.value,"winner":record.winner,"fields":record.fields}
	for record: Dictionary in _records(resources,SITES).values():
		var key := [record.value.location,record.value.get("setting",DEFAULT)]
		_sites[key] = {"playlist":record.value.playlist,"seed":record.value.seed,"winner":record.winner}

func point_query(ticket: int, context: Dictionary) -> Dictionary:
	if ticket != _ticket or _playlists.is_empty(): return {"ok":false,"reason":"Committed dungeon music definitions required."}
	if context.get("op")=="approach":
		return {"ok":true}.merged(_approaches.get(context.get("site"),{}))
	var site: Dictionary = _sites.get([context.get("site"),context.get("setting",DEFAULT)],{})
	var id: String = site.get("playlist",context.get("setting",DEFAULT))
	if context.get("setting")=="court": id = "court"
	if not _playlists.has(id): return {"ok":false,"reason":"Missing music setting."}
	return {"ok":true,"playlist":id,"binding":site}.merged(_playlists[id])

static func outdoor_setting(type: int) -> String:
	if type in [4,7,10,11,13]: return "dungeon"
	if type==12: return "graveyard"
	return "ordinary"

static func setting(context: Dictionary) -> String:
	if context.get("court",false): return "court"
	if context.get("castle",false): return "castle"
	if context.kind=="dungeon": return DEFAULT
	if context.kind=="building":
		var faction := int(context.faction)
		match int(context.type):
			0,2,3,5,6,7,8,9,10,12,13: return "shop"
			11: return "mages" if faction==40 else "interior"
			14:
				if faction in [41,849]: return "knight"
				if faction in [82,88,98,21,24,29]: return "temple-good"
				if faction in [84,94,106,22,27,33]: return "temple-bad"
				return "temple-neutral"
			15: return "tavern"
			16: return "palace"
		return "interior"
	if outdoor_setting(context.type)!="ordinary" or not context.daylight: return "night"
	match context.weather:
		"Thunder","Rain": return "rain"
		"Overcast","Fog": return "overcast"
		"Cloudy": return "cloudy"
		"Snow": return "snow"
	return "sunny"

static func _records(resources: Dictionary, path: String) -> Dictionary:
	return resources.get(DOMAIN+":"+path,{}).get("records",{})

static func _tracks(profile: Dictionary) -> Array:
	var tracks: Array = profile.tracks.duplicate()
	if profile.fallback != null: tracks.append(profile.fallback)
	return tracks

static func _issue(record: Dictionary, field: String, reason: String) -> Dictionary:
	var source: Dictionary = record.fields[field]
	return {"source":record.identity.record,"referring":record.identity,"reason":reason,"provider":source,
		"token":source.get("token",""),"omittable":not str(source.provider).begins_with("@shipped/")}
