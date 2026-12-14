extends RefCounted
## Candidate-validated dungeon profiles and a narrow index by committed site.
const DOMAIN := "av.dungeon-music"
const VERSION := "dungeon-music-v1"
const DEFAULT := "dungeon"
const PLAYLISTS := "playlists"
const SITES := "sites"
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

func declare_targets(classic: RefCounted) -> Dictionary:
	for title: String in HMI:
		var target := "song."+title.to_lower()
		var checked: Dictionary = media.register_target(target,"midi",[],classic.dungeon_score_input.bind(title+".HMI"),true)
		if not checked.ok: return checked
	return {"ok":true}

func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"reference_domains":[DOMAIN,Media.DOMAIN,Geo.DOMAIN],
		"reference_projection":{Media.DOMAIN:"selected_values",Geo.DOMAIN:"selected_values"},
		"operations":["add","replace","patch"],"required_resources":[PLAYLISTS],"capabilities":["data."+VERSION]}

func validate_resource_path(path: String) -> String:
	return "" if path in [PLAYLISTS,SITES] else "Dungeon music uses playlists and sites."

func bundled_contributions() -> Array:
	return [{"root":FILE.get_base_dir(),"file":FILE.get_file(),"version":VERSION,"bytes":FileAccess.get_file_as_bytes(FILE)}]

func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary:
	return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}

func validate_record(_id: String, value: Dictionary) -> String:
	if value.get("schema") != VERSION or not value.get("provenance") is Dictionary or value.provenance.is_empty():
		return "Versioned dungeon music record and provenance required."
	if value.get("kind") == "site":
		if not E.keys(value,["schema","kind","location","playlist","seed","provenance"]) or not Geo.valid_ref(value.location) or not E.IDs.valid_id(value.playlist):
			return "Site requires a location reference and playlist ID."
		return "" if value.seed == null or E.N.integer(value.seed,0,65535) else "Site seed must be null or an unsigned 16-bit compatible seed."
	if not E.keys(value,["schema","kind","tracks","selection","switch_at","blend_seconds","fallback","provenance"]) or value.kind != "playlist":
		return "Complete dungeon playlist required."
	if not E.ids(value.tracks) or value.tracks.is_empty() or value.selection not in ["classic-dungeon","fixed","shuffle"]:
		return "Playlist requires 1–64 distinct logical tracks and a supported selection policy."
	if value.selection == "fixed" and value.tracks.size() != 1: return "A fixed theme requires one track."
	if value.switch_at not in ["prompt","boundary"]: return "Use prompt or boundary switching for a distinct playlist."
	if not E.number(value.blend_seconds,0,5): return "Blend duration must be finite and within 0–5 seconds."
	if value.fallback != null and (not E.IDs.valid_id(value.fallback) or value.fallback in value.tracks):
		return "Optional fallback must be a distinct logical track."
	return ""

func validate_source_record(_id: String, value: Dictionary, _fields: Dictionary, path: String, _source: Dictionary, _identity: Dictionary) -> Dictionary:
	if value.kind == ("playlist" if path == PLAYLISTS else "site"): return {"ok":true}
	return {"ok":false,"kind":"invalid","reason":"Dungeon music record kind does not match the resource path."}

func reference_targets(domain: String, resources: Dictionary) -> Array:
	var targets := {}
	if domain == Geo.DOMAIN:
		for record: Dictionary in _records(resources,SITES).values(): targets[record.value.location] = true
	else:
		for record: Dictionary in _records(resources,PLAYLISTS).values():
			for track: String in _tracks(record.value):
				targets["targets#"+media.target_declaration(track).id] = true
	return targets.keys()

func validate_references(resources: Dictionary) -> Array:
	var issues := []
	var playlists := _records(resources,PLAYLISTS)
	if not playlists.has(DEFAULT):
		var source: Dictionary = resources.get(DOMAIN+":"+PLAYLISTS,{}).get("replacement_source",{})
		var issue := {"source":DOMAIN+":"+PLAYLISTS+"#"+DEFAULT,"reason":"Default dungeon playlist is missing."}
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
	for record: Dictionary in _records(resources,SITES).values():
		var site: Dictionary = record.value
		var path: String = site.location.get_slice("#",0)
		var id: String = site.location.get_slice("#",1)
		var location: Dictionary = resources.get(Geo.DOMAIN+":"+path,{}).get("records",{}).get(id,{})
		if location.get("value",{}).get("kind") != "location":
			issues.append(_issue(record,"location","Dungeon music site must refer to a published location."))
		if seen.has(site.location): issues.append(_issue(record,"location","Ambiguous dungeon music site mapping."))
		seen[site.location] = true
		if not playlists.has(site.playlist): issues.append(_issue(record,"playlist","Dungeon music site requires a declared playlist."))
	return issues

func begin_candidate(_mods: RefCounted, ticket: int, _registry: RefCounted) -> void:
	_ticket = ticket
	_playlists.clear()
	_sites.clear()

func finish_candidate(resources: Dictionary, valid: bool) -> void:
	if not valid: return
	var playlists := _records(resources,PLAYLISTS)
	for id: String in playlists:
		var record: Dictionary = playlists[id]
		_playlists[id] = {"profile":record.value,"winner":record.winner,"fields":record.fields}
	for record: Dictionary in _records(resources,SITES).values():
		_sites[record.value.location] = {"playlist":record.value.playlist,"seed":record.value.seed,"winner":record.winner}

func point_query(ticket: int, context: Dictionary) -> Dictionary:
	if ticket != _ticket or _playlists.is_empty(): return {"ok":false,"reason":"Committed dungeon music definitions required."}
	var site: Dictionary = _sites.get(context.get("site"),{})
	var id: String = site.get("playlist",DEFAULT)
	return {"ok":true,"playlist":id,"binding":site}.merged(_playlists[id])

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
