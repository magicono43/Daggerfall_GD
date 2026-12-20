extends RefCounted
## Exercise inline lighting and the selecting scenario through the real MOD/DATA path.
const Lighting = preload("res://scripts/data/dungeon_lighting.gd")
const Scenario = preload("res://scripts/data/m2_scenarios.gd")
const A := "test.lighting-a"
const B := "test.lighting-b"
const CUSTOM := "gallery-lighting"

# Independent full-layout oracle, including sources outside the local cells.
static func expected_ids(rig: Node3D, eye: Vector3, cap: int) -> Array:
	var distances := {}
	for bucket: Array in rig._cells.values():
		for source: Dictionary in bucket:
			var d := eye.distance_squared_to(source.position)
			if d < rig._view_distance**2: distances[source.id] = d
	var ids := distances.keys()
	if cap > 0:
		ids.sort_custom(func(a,b): return a < b if distances[a] == distances[b] else distances[a] < distances[b])
		ids.resize(mini(ids.size(),cap))
	return ids

static func previous(stock: Dictionary) -> Dictionary:
	var profile := stock.merged({"light_limit":12,"classic":stock.classic.merged({"range_scale":2.35,"max_metres":11.5},true)},true)
	profile.erase("cluster_depth_metres")
	return profile

static func legacy(stock: Dictionary) -> Dictionary:
	var profile := previous(stock).merged({"light_limit":8,"view_distance":22},true)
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
	t.check("stock has no cap or directional fields",true,not stock.has("light_limit") and not stock.has("view_bias") and not stock.has("swap_seconds"))
	t.check("original v1 profile","",adapter.validate_record(Lighting.STOCK,legacy(stock)))
	for patch: Dictionary in [{"view_distance":12,"light_limit":1,"shadow_limit":1,"view_bias":0,"swap_seconds":0,"turn_degrees":1,"snap_degrees":1},
			{"light_limit":0,"shadow_limit":2},{"light_limit":13,"cluster_depth_metres":0},{"light_limit":48},{"light_limit":2147483647},{"view_distance":64,"light_limit":24,"shadow_limit":2,"view_bias":8,"swap_seconds":0.5,"turn_degrees":15,"snap_degrees":180,"cluster_depth_metres":4000}]:
		t.check("inclusive bounds "+str(patch),"",adapter.validate_record(Lighting.STOCK,stock.merged(patch,true)))
	var failures := {"view_distance":[11.99,64.01,"51.5",null,INF,NAN],"view_bias":[-1,8.1,true,NAN],
		"cluster_depth_metres":[-1,4001,"512",null,true,INF,NAN],
		"turn_degrees":[0,15.1,INF],"snap_degrees":[2.9,181,"30"],"swap_seconds":[-1,0.51,NAN],
		"light_limit":[-1,2147483648,1.5,INF,NAN,"24",null,true],"shadow_limit":[-1,3,0.5,NAN],"unknown":[1]}
	for field: String in failures:
		for value: Variant in failures[field]:
			var invalid := stock.duplicate()
			invalid[field] = value
			t.check("reject "+field+" "+str(value),false,adapter.validate_record(Lighting.STOCK,invalid).is_empty())
	t.check("shadow budget cannot exceed pool",false,adapter.validate_record(Lighting.STOCK,stock.merged({"light_limit":1,"shadow_limit":2},true)).is_empty())
	for field: String in ["range_scale","min_metres","max_metres"]:
		for value: Variant in [-1,INF,NAN,"3",null,21]:
			var classic: Dictionary = stock.classic.merged({field:value},true)
			t.check("invalid "+field+" "+str(value),false,adapter.validate_record(Lighting.STOCK,stock.merged({"classic":classic},true)).is_empty())
	_distance(t,stock)
	_depth(t,stock)
	_materials(t)
	for vector: Array in [[0,0,true],[511,127,true],[512,0,false],[999,1,false],[-1,1,false],[0,-1,false],[210,128,false],[210,1,false,"flat-210-2"]]:
		var fixtures := _fixtures(vector[0],vector[1],vector[3] if vector.size() > 3 else "")
		var patched: Dictionary = adapter.patch_record(stock,{"fixtures":fixtures}).value
		var reason := adapter.validate_record(Lighting.STOCK,patched)
		t.check("selector %s %s" % [str(vector),fixtures.keys()[0]],"" if vector[2] else "Invalid dungeon flat selector: "+fixtures.keys()[0],reason)
		t.check("replace fixtures alone "+str(vector),true,patched.fixtures == fixtures and patched.classic == stock.classic)

static func _distance(t: RefCounted, stock: Dictionary) -> void:
	var lights := []
	for point: Array in [["z",4],["a",-4],["near",1],["edge",51.49],["outside",51.51],["remote",500]]:
		lights.append({"id":point[0],"position":Vector3(point[1],0,0),"placement":"trial","radius_metres":1})
	var capped := stock.merged({"light_limit":2,"shadow_limit":2,"view_bias":8,"swap_seconds":0.4},true)
	var cleared: Dictionary = Lighting.new().patch_record(capped,{"light_limit":0}).value
	for profile: Dictionary in [stock,capped,cleared,stock.merged({"light_limit":2147483647},true),capped.merged({"light_limit":48},true)]:
		var rig := preload("res://scripts/av/dungeon_lighting.gd").new()
		rig.prepare(profile,{"session":"test","lights":lights,"fixtures":[]})
		rig.update_anchor(Vector3.ZERO)
		var limited: bool = profile.get("light_limit",0) == 2
		var ids := ["near","a"] if limited else ["near","a","z","edge"]
		t.check("distance, ID tie, boundary and local allocation "+str(profile.get("light_limit")),true,rig._active.has_all(ids) and rig._active.size() == ids.size() and rig._pool.size() == ids.size())
		if not t.result().ok:
			rig.free()
			return
		var shadows := rig._active.values().filter(func(light): return light.shadow_enabled)
		t.check("independent nearest shadows",true,shadows.size() == profile.shadow_limit and (shadows.is_empty() or (rig._active.near.shadow_enabled and rig._active.a.shadow_enabled)))
		var retained: OmniLight3D = rig._active.near
		rig.update_anchor(Vector3.RIGHT)
		t.check("retained light stays bound and new nearest enters",true,rig._active.near == retained and rig._active.has("z") and (not limited or not rig._active.has("a")))
		rig.update_anchor(Vector3.RIGHT*500)
		t.check("jump clears prior cell",["remote"],rig._active.keys())
		rig.update_anchor(Vector3.ZERO)
		t.check("return is independent of approach",true,rig._active.has_all(ids) and rig._active.size() == ids.size() and not rig.is_processing())
		rig.free()
		lights.reverse()

static func _materials(t: RefCounted) -> void:
	# Isolate a live preset change and an external shader replacement without
	# rebuilding a dungeon just to cover one atlas binding.
	var owner := preload("res://tests/world_shader_specialization_cases.gd").Materials.new()
	owner.emitting = true
	owner.mapped = true
	var image := Image.create(8,8,false,Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	var palette := preload("res://scripts/av/replacement_instances.gd").dungeon_palette({"1/0":{"image":image,"source_size":Vector2i(8,8),"alpha":Image.ALPHA_BIT}})
	var node := MeshInstance3D.new()
	node.mesh = QuadMesh.new()
	node.set_meta("world_palette",palette)
	var preset := {"filter":"linear-mipmap","normal_maps":true}
	owner.set_fixed_lights_only(true)
	var prepared: Dictionary = owner.prepare(node,[],{},preset)
	t.check("smooth cutout, normal and emission preset",true,prepared.ok)
	if not prepared.ok:
		node.free()
		return
	var material: ShaderMaterial = prepared.materials[0]
	node.set_surface_override_material(0,material)
	owner._bindings[node.get_instance_id()] = {"node":weakref(node)}
	var variant := material.shader
	var parameters := preload("res://tests/world_atlas_reference.gd").parameters(material)
	t.check("specialization keeps authored shading",true,variant.code.contains("specular_disabled") and variant.code.contains("discard;") and parameters.has("normal_layers") and parameters.has("surface_emission") and parameters.has("albedo_layers"))
	owner.set_fixed_lights_only(false)
	t.check("restore highlights and every uniform",true,not material.shader.code.contains("specular_disabled") and preload("res://tests/world_atlas_reference.gd").parameters(material) == parameters)
	owner.set_fixed_lights_only(true)
	t.check("reuse fixed shader and every uniform",true,variant == material.shader and preload("res://tests/world_atlas_reference.gd").parameters(material) == parameters)
	var external := Shader.new()
	external.code = "shader_type spatial; void fragment() { ALBEDO = vec3(0.5); }"
	material.shader = external
	owner.set_fixed_lights_only(false)
	owner.set_fixed_lights_only(true)
	t.check("only AV-generated shaders may be specialized",true,material.shader == external)
	node.free()
	owner.dispose()

static func _depth(t: RefCounted, stock: Dictionary) -> void:
	var camera: Camera3D = t.shell.view.camera
	var before := camera.far
	for length: float in [300,900,1200,5000]:
		var rig := preload("res://scripts/av/dungeon_lighting.gd").new()
		var extent := AABB(t.shell.view.committed_eye-Vector3.ONE,Vector3(length,10,10))
		rig.prepare(stock,{"session":"depth","extent":extent,"lights":[],"fixtures":[]})
		t.host.add_child(rig)
		rig.bind_view(t.shell.view)
		var desired := minf(before,maxf(512,ceilf(extent.size.length()+rig.DEPTH_MARGIN)))
		t.check("entire custom extent and padding "+str(length),desired,camera.far)
		rig.update_anchor(extent.end+Vector3.ONE)
		t.check("outside covered extent "+str(length),before,camera.far)
		rig.update_anchor(t.shell.view.committed_eye)
		t.check("back inside "+str(length),desired,camera.far)
		if length in [900.0,1200.0]:
			var external := 2048.0 if length == 900 else before
			camera.far = external
			rig.update_anchor(extent.get_center())
			t.check("external camera projection survives movement",external,camera.far)
			rig.free()
			t.check("external camera override retains ownership",external,camera.far)
			camera.far = before
			continue
		rig.free()
		t.check("release fitted camera "+str(length),before,camera.far)

static func _patch(t: RefCounted, path: String, entries: Array, scenario := false) -> void:
	t.write(path,JSON.stringify({"domain":Scenario.DOMAIN if scenario else Lighting.DOMAIN,
		"path":"catalog" if scenario else Lighting.PATH,"operation":"patch","entries":entries}))

static func install(t: RefCounted, mods: RefCounted) -> void:
	var classic: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Lighting.FILE)).entries[0].value.classic
	classic.range_scale = 1.5
	classic.max_metres = 4
	for id: String in [A,B]:
		var folder: String = mods.root.path_join("Mods/"+id)
		var package: Dictionary = t.manifest(id)
		package.capabilities = ["data."+Lighting.VERSION,"data."+Scenario.VERSION]
		package.content = ["profile.json","scenario.json"]
		t.write(folder.path_join("mod.json"),JSON.stringify(package))
		# The first change must disappear together with A's invalid second entry.
		var entries := [{"id":Lighting.STOCK,"value":{"view_distance":35}},
			{"id":Lighting.STOCK,"value":{"fixtures":_fixtures(512,0)}}] if id == A else [
			{"id":Lighting.STOCK,"value":{"light_limit":6,"shadow_limit":1,"view_bias":2,"swap_seconds":0.25,"classic":classic,"cluster_depth_metres":600}}]
		_patch(t,folder.path_join("profile.json"),entries)
		var fields := {"lighting":{"profile":"absent"}} if id == A else {"provenance":{"source":"later fixture"}}
		_patch(t,folder.path_join("scenario.json"),[{"id":Scenario.ENTRY_KEY,"value":fields}],true)
	_patch(t,mods.root.path_join("Overrides/lighting.json"),[{"id":Lighting.STOCK,"value":{"light_limit":5,"turn_degrees":6,"snap_degrees":45,"cluster_depth_metres":700.25}}])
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
	t.check("package radius and loose camera depth",[B,1.5,"@loose",700.25],[profile.fields.classic.provider,profile.value.classic.range_scale,profile.fields.cluster_depth_metres.provider,profile.value.cluster_depth_metres])

static func renderer(t: RefCounted, rig: Node3D) -> void:
	var view: RefCounted = t.shell.view
	var start: Vector2 = view.facing
	var active: Dictionary = rig._active.duplicate()
	for offset in [4,8,90,180,0]:
		view.place_facing(rig.scope,{"version":1,"yaw":start.x+offset,"pitch":start.y})
		t.check("legacy turn fields cannot change the capped selection "+str(offset),true,rig._active == active and not rig.is_processing())
