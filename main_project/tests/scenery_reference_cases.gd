extends RefCounted
## Isolated production MOD + DATA. No PH assembly or menu needed for these failures.
const Policy = preload("res://scripts/data/local_audio_policy.gd")
const Media = preload("res://tests/replacement_fixture.gd")
const A := "test.audio-a"
const B := "test.audio-b"

static func _patch(t: RefCounted, root: String, file: String, entries: Array, path := Policy.SCENERY) -> void:
	t.write(root.path_join(file),JSON.stringify({"domain":Policy.DOMAIN,"path":path,"operation":"patch","entries":entries}))

static func run(t: RefCounted, mods: RefCounted) -> void:
	var a: String = mods.root.path_join("Mods/A")
	var b: String = mods.root.path_join("Mods/B")
	var first: Dictionary = t.manifest(A)
	first.capabilities = ["data.local-audio-v1"]
	first.content = ["references.json","routing.json","ambience.json"]
	t.write(a.path_join("mod.json"),JSON.stringify(first))
	_patch(t,a,"references.json",[
		{"id":"flat-210-1","value":{"sound":{"provider":B,"key":"missing"}}},
		{"id":"flat-210-6","value":{"profile":"missing-profile"}},
		{"id":"flat-210-16","value":{"sound":{"provider":B,"key":"corners"}}},
		{"id":"flat-210-17","value":{"profile":"player-step"}}])
	_patch(t,a,"routing.json",[{"id":"dungeon-fire","value":{"routing":"listener"}}],"profiles")
	_patch(t,a,"ambience.json",[
		{"id":"dungeon","value":{"cues":["drip-short","missing-cue"],"profile":"player-step"}},
		{"id":"drip-short","value":{"sound":{"provider":B,"key":"corners"}}},
		{"id":"wind-moan","value":{"sound":{"provider":B,"key":"absent"}}}],Policy.AMBIENCE)
	var second: Dictionary = t.manifest(B)
	second.capabilities = ["data.local-audio-v1","data.media-v1"]
	second.content = ["later.json","gain.json","exports.json","later-ambience.json"]
	t.write(b.path_join("mod.json"),JSON.stringify(second))
	_patch(t,b,"later.json",[
		{"id":"flat-210-1","value":{"profile":"world-impact"}},
		{"id":"flat-210-6","value":{"sound":421}},
		{"id":"flat-210-16","value":{"profile":"creature-voice"}},
		{"id":"flat-210-17","value":{"sound":422}}])
	_patch(t,b,"later-ambience.json",[
		{"id":"dungeon","value":{"interval_seconds":[8,9]}},
		{"id":"drip-short","value":{"weight":2}},
		{"id":"wind-moan","value":{"weight":0}}],Policy.AMBIENCE)
	_patch(t,b,"gain.json",[{"id":"dungeon-fire","value":{"gain":0.3}}],"profiles")
	t.write(b.path_join("exports.json"),JSON.stringify(Media.envelope("exports","add",[Media.export_entry("corners","corners.png.bytes")])))
	var image := FileAccess.open(b.path_join("corners.png.bytes"),FileAccess.WRITE)
	image.store_buffer(FileAccess.get_file_as_bytes(Media.ROOT+"/corners.png.bytes"))
	image.close()
	mods.rescan()
	mods.edit(A,"toggle")
	mods.edit(B,"toggle")
	t.check("two ordered packages",[A,B],mods.validate_dependencies().get("order",[]))
	if not t.result().ok: return
	var data := preload("res://scripts/data/definition_registry.gd").new()
	var media := preload("res://scripts/data/media_replacements.gd").new()
	data.register_adapter(Policy.new(),"",[])
	data.register_adapter(media,"",[])
	_review_ambience(t,mods,data)
	if t.result().ok: _verify(t,mods,data)
	media.dispose()
	data.dispose()

static func _review_ambience(t: RefCounted, mods: RefCounted, data: RefCounted) -> void:
	var bad: Dictionary = data.prepare(mods)
	t.check("invalid ambience blocks publication",true,not bad.ok and bad.has("ticket") and not data.reserve_commit(bad.ticket,mods).ok)
	if not t.result().ok: return
	var expected := {"missing-cue":"Missing ambient cue.","player-step":"Dungeon ambient requires a world audio profile.",
		B+"/corners":"Selected ambient export is not audio.",B+"/absent":"Required ambient audio export is absent."}
	var token := ""
	for issue: Dictionary in bad.issues:
		if not str(issue.get("referring",{}).get("local","")).begins_with(Policy.AMBIENCE+"#"): continue
		var winner: Dictionary = issue.provider
		if token.is_empty(): token = winner.token
		t.check("ambient field attribution "+issue.target,[A,"ambience.json",token,true,expected.get(issue.target)],
			[winner.provider,winner.file,issue.token,issue.omittable,issue.reason])
		expected.erase(issue.target)
	t.check("all four ambient errors reported",true,expected.is_empty() and not token.is_empty())
	if not t.result().ok: return
	t.check("omit offending audio file only",true,data.omit(token,bad.ticket,mods).ok)

static func _verify(t: RefCounted, mods: RefCounted, data: RefCounted) -> void:
	var bad: Dictionary = data.prepare(mods)
	t.check("broken candidate cannot publish",true,not bad.ok and bad.has("ticket") and not data.reserve_commit(bad.ticket,mods).ok and data.content_ticket() < 0)
	if not t.result().ok:
		t.observations.failure = bad.get("reason","")
		return
	var tokens := {}
	var expected := {"flat-210-1":B+"/missing","flat-210-6":"missing-profile","flat-210-16":B+"/corners","flat-210-17":"player-step"}
	var seen := {}
	for issue: Dictionary in bad.issues:
		var id: String = issue.source
		var file := "references.json" if expected.has(id) else "routing.json"
		var provider: Dictionary = issue.get("provider",{})
		t.check("responsible field for "+id,[A,file,expected.get(id,"dungeon-fire"),true],
			[provider.get("provider"),provider.get("file"),issue.get("target"),issue.omittable])
		t.check("exact omission token for "+id,true,not issue.token.is_empty() and issue.token == provider.get("token"))
		if id == "flat-210-1": t.check("missing exact key is absent","Required scenery audio export is absent.",issue.reason)
		if id == "flat-210-16": t.check("image key is present but incompatible","Selected scenery export is not audio.",issue.reason)
		seen[id] = true
		tokens[file] = issue.token
	t.check("four bad references and four broken profile consumers",8,seen.size())
	if not t.result().ok: return
	t.check("explicit reference omission",true,data.omit(tokens["references.json"],bad.ticket,mods).ok)
	var remaining: Dictionary = data.prepare(mods)
	t.check("target routing still blocks publication",true,not remaining.ok and remaining.issues.size() == 6 and remaining.issues.all(func(i: Dictionary): return i.token == tokens["routing.json"]))
	if not t.result().ok: return
	t.check("stale omission rejected",false,data.omit(tokens["routing.json"],bad.ticket,mods).ok)
	t.check("explicit target omission",true,data.omit(tokens["routing.json"],remaining.ticket,mods).ok)
	var rebuilt: Dictionary = data.prepare(mods)
	t.check("clean rebuild after three omissions",true,rebuilt.ok and rebuilt.omitted.size() == 3)
	if not rebuilt.ok: return
	var program: Dictionary = rebuilt.resources[Policy.DOMAIN+":"+Policy.AMBIENCE].records
	t.check("clean ambient rebuild retains later contributors",[[8.0,9.0],2.0,0.0,63.0],
		[program.dungeon.value.interval_seconds,program["drip-short"].value.weight,program["wind-moan"].value.weight,program["drip-short"].value.sound])
	var adapter := Policy.new()
	var schedule: Dictionary = program.dungeon.value
	for fields in [{"placement":"other"},{"enabled":1},{"cues":["grind","grind"]},{"cues":["dungeon"]},{"interval_seconds":[2,1]},{"interval_seconds":[0,2]},{"interval_seconds":[1,1.2]},{"distance_metres":[10,9]}]:
		t.check("reject "+str(fields),false,adapter.validate_record("dungeon",schedule.merged(fields,true)).is_empty())
	t.check("empty pool allowed","",adapter.validate_record("dungeon",schedule.merged({"cues":[]},true)))
	t.check("disabled program allowed","",adapter.validate_record("dungeon",schedule.merged({"enabled":false},true)))
	for fields in [{"weight":-1},{"weight":10001},{"weight":0.5},{"sound":{"target":"not-exact"}},{"sound":null}]:
		t.check("invalid cue "+str(fields),false,adapter.validate_record("grind",program.grind.value.merged(fields,true)).is_empty())
	t.check("wrong path rejected",false,adapter.validate_source_record("dungeon",schedule,{},"profiles",{},{}).ok)
	var rows: Dictionary = rebuilt.resources[Policy.DOMAIN+":"+Policy.SCENERY].records
	t.check("later sound and profile patches survive",["world-impact",420.0,"dungeon-fire",421.0,B,B],
		[rows["flat-210-1"].value.profile,rows["flat-210-1"].value.sound,rows["flat-210-6"].value.profile,
		rows["flat-210-6"].value.sound,rows["flat-210-1"].fields.profile.provider,rows["flat-210-6"].fields.sound.provider])
	var profiles: Dictionary = rebuilt.resources[Policy.DOMAIN+":profiles"].records
	t.check("later gain remains on repaired target",0.3,profiles["dungeon-fire"].value.gain)
	rows["flat-210-0"].value.profile = "absent"
	var issues := Policy.new().validate_references(rebuilt.resources)
	t.check("shipped reference cannot be omitted",true,issues.size() == 1 and not issues[0].omittable)
	t.check("detached mutation cannot affect candidate","dungeon-fire",data.projection().resources[Policy.DOMAIN+":"+Policy.SCENERY].records["flat-210-0"].value.profile)
	if not t.result().ok: return
	# The same precedence change as the documented loose override. A rescan
	# invalidates both the old preparation and the per-revision omissions.
	mods.edit(A,"toggle")
	_patch(t,mods.root.path_join("Overrides"),"dungeon-spots.json",[
		{"id":"dungeon","value":{"interval_seconds":[8,16],"distance_metres":[8,12],"placement":"horizontal","cues":["drip-short","drip-long","door-close"]}},
		{"id":"drip-short","value":{"weight":2}}],Policy.AMBIENCE)
	mods.rescan()
	t.check("changed winners invalidate old ambient candidate",false,data.reserve_commit(rebuilt.ticket,mods).ok)
	var latest: Dictionary = data.prepare(mods)
	t.check("rescan clears stale omissions while retaining initial loose intake",true,
		latest.ok and latest.omitted.is_empty() and latest.resources[Policy.DOMAIN+":"+Policy.AMBIENCE].records.dungeon.fields.interval_seconds.provider == B)
	if not t.result().ok: return
	var fresh := preload("res://scripts/data/definition_registry.gd").new()
	var media := preload("res://scripts/data/media_replacements.gd").new()
	fresh.register_adapter(Policy.new(),"",[])
	fresh.register_adapter(media,"",[])
	_verify_fresh_intake(t,mods,fresh)
	media.dispose()
	fresh.dispose()

static func _verify_fresh_intake(t: RefCounted, mods: RefCounted, data: RefCounted) -> void:
	var latest: Dictionary = data.prepare(mods)
	t.check("changed envelope prepares and publishes",true,latest.ok and latest.omitted.is_empty() and data.reserve_commit(latest.ticket,mods).ok and data.commit(latest.ticket,false).ok)
	if not t.result().ok: return
	var current: Dictionary = data.query(Policy.DOMAIN,Policy.AMBIENCE,"dungeon").record
	t.check("documented loose patch wins at fresh intake",["@loose",[8.0,16.0],["drip-short","drip-long","door-close"]],
		[current.fields.interval_seconds.provider,current.value.interval_seconds,current.value.cues])
	current.value.cues.clear()
	t.check("locked candidate rejects re-preparation","locked",data.prepare(mods).kind)
	t.check("published pool remains detached and usable",3,data.query(Policy.DOMAIN,Policy.AMBIENCE,"dungeon").record.value.cues.size())
