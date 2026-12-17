extends RefCounted
## Exercise inline lighting and the selecting scenario through the real MOD/DATA path.
const Lighting = preload("res://scripts/data/dungeon_lighting.gd")
const Scenario = preload("res://scripts/data/m2_scenarios.gd")
const A := "test.lighting-a"
const B := "test.lighting-b"
const CUSTOM := "gallery-lighting"

static func legacy(stock: Dictionary) -> Dictionary:
	var profile := stock.merged({"light_limit":8,"view_distance":22},true)
	for field in ["view_bias","turn_degrees","snap_degrees","swap_seconds"]: profile.erase(field)
	return profile

static func _fixtures(archive: int, record: int, key := "") -> Dictionary:
	if key.is_empty(): key = Lighting.flat_id(archive,record)
	return {key:{"archive":archive,"record":record,"color":[1,0.8,0.5],"energy":1,"range_metres":4,"height_metres":0}}

static func selectors(t: RefCounted) -> void:
	var adapter := Lighting.new()
	var stock: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Lighting.FILE)).entries[0].value
	t.check("inline shipped profile","",adapter.validate_record(Lighting.STOCK,stock))
	if not t.result().ok: return
	t.check("original v1 profile","",adapter.validate_record(Lighting.STOCK,legacy(stock)))
	for patch: Dictionary in [{"view_distance":12,"light_limit":1,"shadow_limit":1,"view_bias":0,"swap_seconds":0,"turn_degrees":1,"snap_degrees":1},
			{"view_distance":64,"light_limit":12,"shadow_limit":2,"view_bias":8,"swap_seconds":0.5,"turn_degrees":15,"snap_degrees":180}]:
		t.check("inclusive bounds "+str(patch),"",adapter.validate_record(Lighting.STOCK,stock.merged(patch,true)))
	var failures := {"view_distance":[11.99,64.01,"51.5",null,INF,NAN],"view_bias":[-1,8.1,true,NAN],
		"turn_degrees":[0,15.1,INF],"snap_degrees":[2.9,181,"30"],"swap_seconds":[-1,0.51,NAN],
		"light_limit":[0,13,1.5,INF,"12"],"shadow_limit":[-1,3,0.5,NAN],"unknown":[1]}
	for field: String in failures:
		for value: Variant in failures[field]:
			var invalid := stock.duplicate()
			invalid[field] = value
			t.check("reject "+field+" "+str(value),false,adapter.validate_record(Lighting.STOCK,invalid).is_empty())
	t.check("shadow budget cannot exceed pool",false,adapter.validate_record(Lighting.STOCK,stock.merged({"light_limit":1,"shadow_limit":2},true)).is_empty())
	for vector: Array in [[0,0,true],[511,127,true],[512,0,false],[999,1,false],[-1,1,false],[0,-1,false],[210,128,false],[210,1,false,"flat-210-2"]]:
		var fixtures := _fixtures(vector[0],vector[1],vector[3] if vector.size() > 3 else "")
		var patched: Dictionary = adapter.patch_record(stock,{"fixtures":fixtures}).value
		var reason := adapter.validate_record(Lighting.STOCK,patched)
		t.check("selector %s %s" % [str(vector),fixtures.keys()[0]],"" if vector[2] else "Invalid dungeon flat selector: "+fixtures.keys()[0],reason)
		t.check("replace fixtures alone "+str(vector),true,patched.fixtures == fixtures and patched.classic == stock.classic)

static func _patch(t: RefCounted, path: String, entries: Array, scenario := false) -> void:
	t.write(path,JSON.stringify({"domain":Scenario.DOMAIN if scenario else Lighting.DOMAIN,
		"path":"catalog" if scenario else Lighting.PATH,"operation":"patch","entries":entries}))

static func install(t: RefCounted, mods: RefCounted) -> void:
	for id: String in [A,B]:
		var folder: String = mods.root.path_join("Mods/"+id)
		var package: Dictionary = t.manifest(id)
		package.capabilities = ["data."+Lighting.VERSION,"data."+Scenario.VERSION]
		package.content = ["profile.json","scenario.json"]
		t.write(folder.path_join("mod.json"),JSON.stringify(package))
		# The first change must disappear together with A's invalid second entry.
		var entries := [{"id":Lighting.STOCK,"value":{"view_distance":35}},
			{"id":Lighting.STOCK,"value":{"fixtures":_fixtures(512,0)}}] if id == A else [
			{"id":Lighting.STOCK,"value":{"light_limit":6,"shadow_limit":1,"view_bias":2,"swap_seconds":0.25}}]
		_patch(t,folder.path_join("profile.json"),entries)
		var fields := {"lighting":{"profile":"absent"}} if id == A else {"provenance":{"source":"later fixture"}}
		_patch(t,folder.path_join("scenario.json"),[{"id":Scenario.ENTRY_KEY,"value":fields}],true)
	_patch(t,mods.root.path_join("Overrides/lighting.json"),[{"id":Lighting.STOCK,"value":{"light_limit":5,"turn_degrees":6,"snap_degrees":45}}])
	mods.rescan()
	mods.edit(A,"toggle")
	mods.edit(B,"toggle")
	t.check("ordered lighting packages",[A,B],mods.validate_dependencies().get("order",[]))

static func recover(t: RefCounted, c: RefCounted) -> void:
	var data: RefCounted = c.providers.definitions
	var bad: Dictionary = c.prepared_content
	t.observations.issues = bad.get("issues",[])
	t.check("recovery before publication",true,c.route == "package_recovery" and not bad.ok and not c.menu_entered and data.content_ticket() < 0)
	t.check("two failed files",2,t.observations.issues.size())
	if not t.result().ok: return
	t.check("failed ticket cannot reserve",false,data.reserve_commit(bad.ticket,c.mods).ok)
	var tokens := {}
	for issue: Dictionary in bad.issues:
		var file := "scenario.json" if issue.get("target") == "absent" else "profile.json"
		var reason := "Selected dungeon lighting profile is absent." if file == "scenario.json" else "Invalid dungeon flat selector: flat-512-0"
		var source: Dictionary = issue.get("provider",{})
		t.check("responsible contribution "+file,[A,file,reason,true],[source.get("provider"),source.get("file"),issue.reason,issue.omittable])
		t.check("exact omission token "+file,true,not issue.token.is_empty() and issue.token == source.get("token"))
		tokens[file] = issue.token
	t.check("both A contributions identified",2,tokens.size())
	if not t.result().ok: return
	t.check("omit invalid profile patch",true,data.omit(tokens["profile.json"],bad.ticket,c.mods).ok)
	c.check_content()
	var missing: Dictionary = c.prepared_content
	t.check("missing selection alone still blocks entry",true,not missing.ok and missing.issues.size() == 1 and missing.issues[0].token == tokens["scenario.json"] and data.content_ticket() < 0)
	if not t.result().ok: return
	t.check("old omission ticket rejected",false,data.omit(tokens["scenario.json"],bad.ticket,c.mods).ok)
	t.check("omit bad reference explicitly",true,data.omit(tokens["scenario.json"],missing.ticket,c.mods).ok)
	c.check_content()
	var rebuilt: Dictionary = c.prepared_content
	t.check("clean candidate after two omissions",true,rebuilt.ok and rebuilt.omitted.size() == 2 and data.candidate_current(rebuilt.ticket,c.mods) and data.content_ticket() < 0)

static func published(t: RefCounted, c: RefCounted) -> void:
	var data: RefCounted = c.providers.definitions
	t.check("menu locks repaired content",true,c.menu_entered and c.mods.locked and data.content_ticket() >= 0 and not c.mods.edit(B,"toggle").ok and not data.preparation_gate().ok)
	if not t.result().ok: return
	var profile: Dictionary = data.query(Lighting.DOMAIN,Lighting.PATH,Lighting.STOCK).record
	var scenario: Dictionary = data.query(Scenario.DOMAIN,"catalog",Scenario.ENTRY_KEY).record
	t.check("A dropped atomically, B survives, loose wins",[51.5,1,B,5,"@loose"],[profile.value.view_distance,int(profile.value.shadow_limit),profile.fields.shadow_limit.provider,int(profile.value.light_limit),profile.fields.light_limit.provider])
	t.check("B scenario patch preserved with shipped selection",[B,Lighting.STOCK],[scenario.fields.provenance.provider,scenario.value.lighting.get("profile")])
	t.check("stable lighting ID and field attribution",[Lighting.STOCK,B,"@loose"],[profile.identity.record,profile.fields.view_bias.provider,profile.fields.turn_degrees.provider])

static func renderer(t: RefCounted, rig: Node3D) -> void:
	t.check("B and loose selection reach the installed renderer",true,rig._view_bias == 2 and rig._swap_seconds == 0.25 and is_equal_approx(rig._turn_cos,cos(deg_to_rad(6))) and is_equal_approx(rig._snap_cos,cos(deg_to_rad(45))))
	var view: RefCounted = t.shell.view
	var start: Vector2 = view.facing
	var direction: Vector3 = rig._forward
	for offset in [4,8]:
		view.place_facing(rig.scope,{"version":1,"yaw":start.x+offset,"pitch":start.y})
		t.check("loose turn threshold "+str(offset),offset == 4,rig._forward == direction)
