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
	first.content = ["references.json","routing.json"]
	t.write(a.path_join("mod.json"),JSON.stringify(first))
	_patch(t,a,"references.json",[
		{"id":"flat-210-1","value":{"sound":{"provider":B,"key":"missing"}}},
		{"id":"flat-210-6","value":{"profile":"missing-profile"}},
		{"id":"flat-210-16","value":{"sound":{"provider":B,"key":"corners"}}},
		{"id":"flat-210-17","value":{"profile":"player-step"}}])
	_patch(t,a,"routing.json",[{"id":"dungeon-fire","value":{"routing":"listener"}}],"profiles")
	var second: Dictionary = t.manifest(B)
	second.capabilities = ["data.local-audio-v1","data.media-v1"]
	second.content = ["later.json","gain.json","exports.json"]
	t.write(b.path_join("mod.json"),JSON.stringify(second))
	_patch(t,b,"later.json",[
		{"id":"flat-210-1","value":{"profile":"world-impact"}},
		{"id":"flat-210-6","value":{"sound":421}},
		{"id":"flat-210-16","value":{"profile":"creature-voice"}},
		{"id":"flat-210-17","value":{"sound":422}}])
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
	_verify(t,mods,data)
	media.dispose()
	data.dispose()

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
	t.check("clean rebuild after both omissions",true,rebuilt.ok and rebuilt.omitted.size() == 2)
	if not rebuilt.ok: return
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
