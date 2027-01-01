extends RefCounted
## Controlled packages through MOD discovery and DATA validation.
const Policy = preload("res://scripts/data/dungeon_music_policy.gd")
const Media = preload("res://tests/replacement_fixture.gd")
const A := "test.music-a"
const B := "test.music-b"
const SITES := ["packs/classic#place-04310","packs/classic#place-04311","packs/classic#place-04312","packs/classic#place-04313"]
const SONGS := ["song.dungeon","song.dungeon5","song.dungeon6","song.dungeon7","song.dungeon8"]

static func _playlist(id: String, tracks: Array) -> Dictionary:
	return {"id":id,"value":{"schema":Policy.VERSION,"kind":"playlist","tracks":tracks,
		"selection":"fixed" if tracks.size() == 1 else "shuffle","switch_at":"prompt",
		"blend_seconds":5.0,"fallback":null,"provenance":{"source":"fixture"}}}

static func _write(t: RefCounted, file: String, op: String, entries: Array, path := "playlists") -> void:
	t.write(file,JSON.stringify({"domain":Policy.DOMAIN,"path":path,"operation":op,"entries":entries}))

static func _package(t: RefCounted, mods: RefCounted, id: String, files: Array) -> String:
	var root: String = mods.root.path_join("Mods/"+id)
	var package: Dictionary = t.manifest(id)
	package.capabilities = ["data."+Policy.VERSION,"data.media-v1"]
	package.content = files
	t.write(root.path_join("mod.json"),JSON.stringify(package))
	return root

static func references(t: RefCounted, mods: RefCounted) -> void:
	var a := _package(t,mods,A,["remove.json"])
	var b := _package(t,mods,B,["other.json"])
	_write(t,a+"/remove.json","replace",[_playlist("theme",[SONGS[1]])])
	_write(t,b+"/other.json","add",[_playlist("other",[SONGS[2]])])
	var c := _package(t,mods,"test.music-c",["restore.json"])
	_write(t,c+"/restore.json","add",[_playlist("dungeon",[SONGS[3]])])
	var collision := _package(t,mods,"test.music-d",["collision.json"])
	var later := _package(t,mods,"test.music-e",["tracks.json"])
	_write(t,collision+"/collision.json","add",[_playlist("rain",[SONGS[1]])])
	_write(t,later+"/tracks.json","patch",[{"id":"rain","value":{"tracks":[SONGS[2]]}}])
	mods.rescan()
	mods.edit(A,"toggle")
	mods.edit(B,"toggle")
	t.check("ordered playlist packages",[A,B],mods.validate_dependencies().get("order",[]))
	if not t.result().ok: return
	var registry := preload("res://scripts/data/definition_registry.gd").new()
	var policy := Policy.new()
	var approach := {"schema":Policy.VERSION,"kind":"approach","location":SITES[0],
		"tiles":0,"priority":-32768,"provenance":{"source":"test"}}
	t.check("zero padding allowed","",policy.validate_record("edge",approach))
	for fields: Dictionary in [{"priority":32768},{"priority":-32769},{"tiles":-1},{"tiles":129},{"tiles":0.5},{"location":"unknown"},{"extra":true}]:
		t.check("reject invalid approach "+str(fields),true,policy.validate_record("edge",approach.merged(fields,true))!="")
	policy.media = preload("res://scripts/data/media_replacements.gd").new()
	for name: String in Policy.HMI+Policy.ADDITIONAL: policy.media.register_target("song."+name.to_lower(),"midi",[],Callable(),true)
	registry.register_adapter(policy,"",[])
	registry.register_adapter(policy.media,"",[])
	mods.edit(A,"toggle")
	mods.edit("test.music-d","toggle")
	mods.edit("test.music-e","toggle")
	var rejected: Dictionary = registry.prepare(mods)
	var issues: Array = rejected.get("issues",[])
	t.check("ambiguous setting blocks publication",true,not rejected.ok and issues.size()==1 and not registry.reserve_commit(rejected.ticket,mods).ok)
	if issues.size()==1:
		t.check("declaration conflict attributed before later track patch",true,
			issues[0].get("provider",{}).get("file")=="collision.json" and issues[0].reason.contains("Ambiguous setting playlist rain"))
	mods.edit("test.music-e","toggle")
	mods.edit("test.music-d","toggle")
	mods.edit(A,"toggle")
	_recovery(t,mods,registry)
	policy.media.dispose()
	registry.dispose()

static func _recovery(t: RefCounted, mods: RefCounted, registry: RefCounted) -> void:
	var key := Policy.DOMAIN+":playlists"
	var bad: Dictionary = registry.prepare(mods)
	t.check("missing default blocks reservation",true,not bad.ok and bad.get("issues",[]).size() == 1 and not registry.reserve_commit(bad.ticket,mods).ok and registry.content_ticket() < 0)
	if not t.result().ok:
		t.observations.failure = bad.get("issues",bad.get("reason",""))
		return
	var issue: Dictionary = bad.issues[0]
	var resource: Dictionary = bad.resources[key]
	var responsible: Dictionary = resource.records.theme.winner
	t.observations.issue = issue
	t.check("later valid edit won resource",B,resource.winner.provider)
	t.check("setup identifies the responsible file",A+"/remove.json",issue.source)
	t.check("omission points at actual replacement",[A,"remove.json",responsible.token,true],
		[issue.get("provider",{}).get("provider"),issue.get("provider",{}).get("file"),issue.token,issue.omittable])
	if not t.result().ok: return
	t.check("unrelated contributor cannot be omitted",false,registry.omit(resource.winner.token,bad.ticket,mods).ok)
	t.check("explicit omission succeeds",true,registry.omit(issue.token,bad.ticket,mods).ok)
	var clean: Dictionary = registry.prepare(mods)
	t.check("fresh candidate after omission",true,clean.ok and clean.ticket != bad.ticket and clean.omitted.size() == 1)
	if not clean.ok: return
	var rows: Dictionary = clean.resources[key].records
	t.check("only A removed",true,not rows.has("theme") and rows.dungeon.winner.provider.begins_with("@shipped/") and rows.other.winner.provider == B)
	mods.edit("test.music-c","toggle")
	var restored: Dictionary = registry.prepare(mods)
	t.check("later package may restore default",true,restored.ok and restored.omitted.is_empty() and restored.resources[key].records.has("theme"))
	if not restored.ok: return
	t.check("stale omission cannot change repaired candidate",false,registry.omit(issue.token,bad.ticket,mods).ok)
	t.check("publish only repaired candidate",true,registry.reserve_commit(restored.ticket,mods).ok and registry.commit(restored.ticket).ok)
	t.check("repaired default is active",[SONGS[3]],registry.point_query(Policy.DOMAIN,{}).profile.tracks)
	t.check("published order stays locked",false,registry.preparation_gate().ok)

static func recordings(t: RefCounted, mods: RefCounted) -> void:
	var root := _package(t,mods,A,["exports.json","targets.json","playlists.json","sites.json"])
	var output := FileAccess.open(root+"/long.wav",FileAccess.WRITE)
	output.store_buffer(FileAccess.get_file_as_bytes("res://content/media/native/clicks.wav.bytes"))
	output.close()
	t.write(root+"/exports.json",JSON.stringify(Media.envelope("exports","add",[Media.export_entry("long","long.wav","pcm-wav-v1","audio")])))
	var targets := []
	for song: String in SONGS: targets.append(Media.target(song,A,"long","audio"))
	t.write(root+"/targets.json",JSON.stringify(Media.envelope("targets","add",targets)))
	var playlists := []
	var sites := []
	for i in SITES.size():
		var id := "dungeon" if i == 0 else "theme-"+str(i)
		playlists.append(_playlist(id,[SONGS[i]] if i < 3 else SONGS.slice(3)))
		sites.append({"id":"site-"+str(i),"value":{"schema":Policy.VERSION,"kind":"site","location":SITES[i],
			"playlist":id,"seed":null,"provenance":{"source":"fixture"}}})
	_write(t,root+"/playlists.json","replace",playlists)
	_write(t,root+"/sites.json","add",sites,"sites")
	mods.rescan()
	mods.edit(A,"toggle")

static func same_score(t: RefCounted, controller: RefCounted) -> void:
	var mods: RefCounted = controller.mods
	var providers: RefCounted = controller.providers
	var root := _package(t,mods,A,["playlists.json","sites.json"])
	var playlists := []
	var sites := []
	for i in 3:
		var track := "probe.score-"+str(i)
		var id := "dungeon" if i == 0 else "theme-"+str(i)
		var registration: Dictionary = providers.media.register_target(track,"midi",[],providers.classic.dungeon_score_input.bind("DUNGEON.HMI"),true)
		t.check("register distinct score "+track,true,registration.ok)
		playlists.append(_playlist(id,[track]))
		sites.append({"id":"site-"+str(i),"value":{"schema":Policy.VERSION,"kind":"site","location":SITES[i],
			"playlist":id,"seed":null,"provenance":{"source":"fixture"}}})
	_write(t,root+"/playlists.json","replace",playlists)
	_write(t,root+"/sites.json","add",sites,"sites")
	mods.rescan()
	mods.edit(A,"toggle")

static func replacement(t: RefCounted, mods: RefCounted) -> void:
	var root := _package(t,mods,A,["exports.json","targets.json"])
	# SMF 0, 96 PPQ. 8,192 note pairs followed by one end-of-track.
	var bytes := "4d546864000000060000000100604d54726b00010004".hex_decode()
	var pair := PackedByteArray([0,144,60,85,24,128,60,0])
	for i in 8192: bytes.append_array(pair)
	bytes.append_array(PackedByteArray([0,255,47,0]))
	var output := FileAccess.open(root+"/large.mid",FileAccess.WRITE)
	output.store_buffer(bytes)
	output.close()
	t.write(root+"/exports.json",JSON.stringify(Media.envelope("exports","add",[Media.export_entry("large","large.mid","midi-v1","midi")])))
	t.write(root+"/targets.json",JSON.stringify(Media.envelope("targets","add",[Media.target(SONGS[0],A,"large","midi")])))
	mods.rescan()
	mods.edit(A,"toggle")

const GATE := "asset.test.music-a.gate"
const WEST := "asset.test.music-a.west"

static func _gate(t, root: String, playlist: String) -> void:
	var gate := {"schema":Policy.VERSION,"kind":"site","location":SITES[0],"setting":"night",
		"playlist":playlist,"seed":null,"provenance":{"source":"entrance test"}}
	var west := gate.merged({"location":"packs/hamlets#west","setting":"sunny","playlist":"river"},true)
	_write(t,root+"/sites.json","add",[{"id":"arch","value":gate},{"id":"river","value":west}],"sites")

static func entrance(t, mods: RefCounted) -> void:
	var root := _package(t,mods,A,["exports.json","targets.json","playlists.json","sites.json","approaches.json"])
	for row in [["pulse.mid","sequence.mid"],["clicks.wav","clicks.wav"]]:
		var output := FileAccess.open(root+"/"+row[0],FileAccess.WRITE)
		output.store_buffer(FileAccess.get_file_as_bytes("res://content/media/native/"+row[1]+".bytes"))
		output.close()
	t.write(root+"/exports.json",JSON.stringify(Media.envelope("exports","add",[
		Media.export_entry("pulse","pulse.mid","midi-v1","midi"),Media.export_entry("clicks","clicks.wav","pcm-wav-v1","audio")])))
	t.write(root+"/targets.json",JSON.stringify(Media.envelope("targets","add",[
		Media.target(GATE,A,"pulse","midi"),Media.target(WEST,A,"pulse","midi")])))
	var arch := _playlist("gate",[GATE])
	arch.value.blend_seconds = 0.25
	var river := _playlist("river",[WEST])
	river.value.blend_seconds = 0.0
	_write(t,root+"/playlists.json","add",[arch,river])
	_write(t,root+"/approaches.json","add",[{"id":"threshold","value":{"schema":Policy.VERSION,"kind":"approach",
		"location":SITES[0],"tiles":15,"priority":2,"provenance":{"source":"test"}}}],"approaches")
	_gate(t,root,"missing")
	_write(t,mods.root+"/Overrides/seed.json","patch",[{"id":"arch","value":{"seed":301}}],"sites")
	t.write(mods.root+"/Overrides/recording.json",JSON.stringify(Media.envelope("targets","patch",[
		{"id":GATE,"value":{"type":"audio","asset":{"provider":A,"key":"clicks"}}}])))
	mods.rescan()
	mods.edit(A,"toggle")

static func repair_entrance(t, c: RefCounted) -> void:
	var registry: RefCounted = c.providers.definitions
	var bad: Dictionary = c.prepared_content
	var issues: Array = bad.get("issues",[])
	t.observations.rejection = issues
	t.check("invalid mapping cannot commit",true,not bad.ok and registry.content_ticket()<0 and not c.providers.media.resolve_music(GATE).ok)
	t.check("original installed reference, not later loose patch",true,issues.size()==1 and issues[0].get("provider",{}).get("file")=="sites.json" and issues[0].provider.provider==A and issues[0].omittable and not issues[0].token.is_empty())
	if not t.result().ok: return
	_gate(t,c.mods.root.path_join("Mods/"+A),"gate")
	c.mods.rescan()
	c.check_content()
	t.check("corrected generation",true,c.prepared_content.ok and c.prepared_content.ticket!=bad.ticket and not registry.omit(issues[0].token,bad.ticket,c.mods).ok)
