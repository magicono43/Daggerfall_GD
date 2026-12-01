extends "res://tests/mod_cases.gd"
const Data = preload("res://scripts/data/world_presentation.gd")
const Billboards = preload("res://scripts/av/world_billboards.gd")
const AV = preload("res://scripts/av/replacement_instances.gd")
const Geometry = preload("res://scripts/loc/dungeon_geometry.gd")
var observations := {}
var materials: RefCounted
var host: Control
func bytes(path: String, value: PackedByteArray) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var output := FileAccess.open(path,FileAccess.WRITE); output.store_buffer(value); output.close()
func envelope(entries: Array, domain := Data.DOMAIN, path := "catalog", operation := "add") -> String:
	return JSON.stringify({"domain":domain,"path":path,"operation":operation,"entries":entries})
func profile(phase := "independent", durations: Array = [0.2,0.2]) -> Dictionary:
	return {"schema":Data.VERSION,"kind":"billboard","frames":[{"kind":"media","provider":"@loose","key":"red"},{"kind":"media","provider":"@loose","key":"blue"}],"durations":durations,"static_frame":-1,"phase":phase,"group":"review-group" if phase == "synchronized" else "","size":[1,2],"pivot":[0.5,1.0],"alpha":"cutout","facing":"fixed-y","independent":false,"shadows":false,"provenance":{"source":"Project-authored transparent fixture; declared durations in seconds"}}
func setup_inputs(controller: RefCounted) -> void:
	var overrides: String = controller.mods.root.path_join("Overrides")
	var entries: Array = []
	for name in ["red","blue","normal"]:
		var image := Image.create(8,8,false,Image.FORMAT_RGBA8)
		image.fill(Color.RED if name == "red" else Color.BLUE if name == "blue" else Color(0.5,0.5,1))
		if name == "normal":
			for y in 8:
				for x in 8: image.set_pixel(x,y,Color(0.8 if x < 4 else 0.2,0.5,0.9))
		if name != "normal":
			for y in 4:
				for x in 4: image.set_pixel(x,y,Color.TRANSPARENT)
		bytes(overrides.path_join("media/"+name+".png"),image.save_png_to_buffer())
		entries.append({"id":name,"value":{"schema":"media-declarations-v1","kind":"export","type":"image","file":"media/"+name+".png","profile":"png-v1"}})
	bytes(overrides.path_join("media/model.glb"),FileAccess.get_file_as_bytes("res://content/media/verification/triangle.glb.bytes"))
	entries.append({"id":"model","value":{"schema":"media-declarations-v1","kind":"export","type":"model","file":"media/model.glb","profile":"static-glb-v1"}})
	write(overrides.path_join("media.json"),envelope(entries,"media.assets","exports"))
	var uniform := profile()
	var group := profile("synchronized",[0.1,0.3])
	var static_profile := profile(); static_profile.static_frame = 1
	var blended := profile(); blended.alpha = "blend"
	var light := profile(); light.durations = [1.0/12.0,1.0/12.0]
	var surface := {"schema":Data.VERSION,"kind":"surface","normal":{"kind":"media","provider":"@loose","key":"normal"},"emission":[1,0.1,0],"energy":0.3,"variants":[{"priority":1,"when":{"daylight":"night"},"normal":{},"emission":[0,0.1,1],"energy":0.6}],"provenance":{"source":"Project-authored surface/map fixture"}}
	write(overrides.path_join("atlas-surface.json"),envelope([{"id":"surface-2-0","value":surface}]))
	write(overrides.path_join("world.json"),envelope([{"id":"animal","value":uniform},{"id":"light","value":light},{"id":"group","value":group},{"id":"static","value":static_profile},{"id":"blend","value":blended},{"id":"window","value":surface},{"id":"smooth-mod","value":{"schema":Data.VERSION,"kind":"preset","label":"Authored smooth","filter":"linear-mipmap","normal_maps":true,"provenance":{"source":"Loose override fixture"}}}]))
	write(overrides.path_join("stock-patch.json"),envelope([{"id":"enhanced","value":{"label":"Enhanced override"}}],Data.DOMAIN,"catalog","patch"))
	bytes(overrides.path_join("media/broken.png"),PackedByteArray([1,2,3]))
	write(overrides.path_join("invalid-selected.json"),envelope([{"id":"broken-selected","value":{"schema":"media-declarations-v1","kind":"export","type":"image","file":"media/broken.png","profile":"png-v1"}}],"media.assets","exports"))
	var layout_data = preload("res://scripts/data/layout_inputs.gd")
	var pose: Dictionary = preload("res://scripts/data/layout_formats.gd").transform([0,0,0],[0,0,0])
	var records: Array = [{"id":"model","type":"model","resource":{"provider":"@loose","key":"model","type":"model"},"transform":pose,"trigger_starting_lock":0,"sound_index":0,"description":""}]
	for archive in [201,210,199]:
		var flat_pose := pose.duplicate(true)
		flat_pose.position = [-80,-44,0] if archive == 201 else [80,-26,0] if archive == 210 else [0,0,0]
		records.append({"id":"flat-"+str(archive),"type":"flat","texture":{"archive":archive,"record":0,"raw":archive*128},"flags":0,"marker_purpose":"editor-other" if archive == 199 else "","transform":flat_pose})
	var block: Dictionary = layout_data.value("block",{"mode":"authored","format":"RDB","records":records,"structure":{"width":1,"height":1,"model_references":[],"roots":[records.map(func(r: Dictionary): return r.id)]}})
	var layout: Dictionary = layout_data.value("layout",{"mode":"authored","location":"packs/classic#place-00016","placements":[{"id":"room","context":"dungeon","block":"packs/world.fixture#block","transform":pose}],"assembly":{"schema":"dungeon-assembly-declarations-v1","connections":[],"door_relationships":[],"required_bindings":[]}})
	var pack := manifest("world.fixture"); pack.content = ["layout.json"]
	write(controller.mods.root.path_join("Mods/world/mod.json"),JSON.stringify(pack))
	write(controller.mods.root.path_join("Mods/world/layout.json"),envelope([{"id":"block","value":block},{"id":"room","value":layout}],"layout.inputs","packs/world.fixture"))
	controller.mods.rescan()
	controller.mods.edit("world.fixture","toggle")
func result(fixture: Dictionary) -> Dictionary:
	var passed := not checks.is_empty()
	var ids := {}
	for item in checks:
		passed = passed and item.expected == item.actual and not ids.has(item.scenario)
		ids[item.scenario] = true
	return {"ok":passed,"fixture":"world-presentation-v1","count":checks.size(),"checks":checks,"observations":observations,"engine":Engine.get_version_info(),"display":DisplayServer.get_name(),"inputs":fixture.get("inputs",{})}
func run(shell: Control, fixture: Dictionary) -> Dictionary:
	host = shell; sandbox = fixture.sandbox
	var controller: RefCounted = shell.controller
	setup_inputs(controller)
	var started := Time.get_ticks_usec()
	controller.select_folder(fixture.classic_source)
	check("invalid selected bytes block publication",false,controller.menu_entered)
	var rejected: Dictionary = controller.providers.definitions.projection()
	check("invalid selected asset reports recovery",false,rejected.get("ok",true))
	check("invalid selected asset cannot expose content",-1,controller.providers.definitions.content_ticket())
	var failure: Dictionary = rejected.get("issues",[{}])[0]
	check("stale recovery ticket rejected",false,controller.providers.definitions.omit(failure.get("token",""),int(rejected.get("ticket",0))-1,controller.mods).ok)
	check("explicit contribution recovery admitted",true,controller.providers.definitions.omit(failure.get("token",""),rejected.get("ticket",0),controller.mods).ok)
	controller.providers.faults.menu = true
	check("failed menu publication rejected",false,controller.continue_to_menu("run").ok)
	check("failed publication retains unpublished content",-1,controller.providers.definitions.content_ticket())
	controller.providers.faults.clear()
	var published: Dictionary = controller.continue_to_menu("run")
	observations.full_composition_preparation_usec = Time.get_ticks_usec()-started
	observations.publication = published
	check("complete production composition publishes",true,published.ok)
	if not published.ok: return result(fixture)
	materials = controller.providers.world_materials
	materials.media = controller.providers.media
	check("saved Classic preset applies",true,materials.recover_saved().ok)
	observations.invalid_contribution = controller.mods.root.path_join("Overrides/invalid-selected.json")
	observations.storage_root = controller.storage.context.root
	observations.definition_publication = controller.providers.definitions.timings.duplicate(true)
	check("real classic animal profile declared",true,materials.definition("classic-scenery-201-0","billboard").ok)
	check("real classic light profile declared",true,materials.definition("classic-scenery-210-0","billboard").ok)
	check("valid loose patch reaches preset consumer","Enhanced override",materials.definition("enhanced","preset").value.label)
	check("mod preset enumerated through narrow index",true,controller.providers.definitions.domain_index(Data.DOMAIN).presets.any(func(p: Dictionary): return p.id == "smooth-mod"))
	var decoded: Dictionary = controller.providers.media.export_resource("@loose","model","model",controller.providers.definitions.content_ticket())
	check("real validated GLB reaches AV",true,decoded.ok)
	if not decoded.ok: return result(fixture)
	var first := Geometry.model(decoded,{}, {},materials)
	var second := Geometry.model(decoded,{}, {},materials)
	check("real LOC geometry consumer binds presentation",true,first.ok and second.ok)
	if not first.ok or not second.ok: return result(fixture)
	var visual: MeshInstance3D = first.node.find_children("*","MeshInstance3D",true,false)[0]
	var sibling: MeshInstance3D = second.node.find_children("*","MeshInstance3D",true,false)[0]
	var points: PackedVector3Array = first.points.duplicate()
	var collision: Shape3D = first.collision.shape
	check("immutable model mesh shares",true,visual.mesh == sibling.mesh)
	check("Classic nearest reaches actual material",BaseMaterial3D.TEXTURE_FILTER_NEAREST,visual.get_surface_override_material(0).texture_filter)
	visual.get_surface_override_material(0).next_pass = StandardMaterial3D.new()
	visual.get_surface_override_material(0).albedo_color = Color.BLUE
	check("instance material mutation isolated",Color.WHITE,sibling.get_surface_override_material(0).albedo_color)
	check("Enhanced live update succeeds",true,materials.select("enhanced").ok)
	check("Enhanced filtering reaches actual consumer",BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC,visual.get_surface_override_material(0).texture_filter)
	check("Enhanced generates color mipmaps",true,visual.get_surface_override_material(0).albedo_texture.get_image().has_mipmaps())
	check("preset preserves collision resource",true,collision == first.collision.shape)
	check("preset preserves geometry",points,first.points)
	var committed: Material = visual.get_surface_override_material(0)
	check("invalid selected preset rejected",false,materials.select("absent").ok)
	check("failed selection retains committed materials",true,committed == visual.get_surface_override_material(0))
	check("mod preset reaches material consumer",true,materials.select("smooth-mod").ok)
	var control: RefCounted = shell.session_shell
	control.render_settings({"data":{}})
	var selector: OptionButton = shell.panel.find_child("WorldMaterialPreset",true,false)
	check("stock preset control exists",true,selector != null)
	if selector != null:
		var choices: Array = controller.providers.definitions.domain_index(Data.DOMAIN).presets
		var enhanced_index := -1
		for index in choices.size():
			if choices[index].id == "enhanced": enhanced_index = index
		selector.item_selected.emit(enhanced_index)
		check("stock control applies through owner","enhanced",materials.selected)
	controller.storage.adapter.faults.settings_publish = true
	var unsaved: Dictionary = materials.select("classic")
	check("save failure separates application from persistence","accepted",unsaved.application)
	check("failed save reported",false,unsaved.ok)
	check("failed save still applies visuals","classic",materials.selected)
	controller.storage.adapter.faults.clear()
	check("save retry succeeds",true,controller.settings.save_accepted().ok)
	var saved := preload("res://scripts/startup/settings_owner.gd").new(controller.storage.adapter,controller.settings.path.get_base_dir())
	var preferences := preload("res://scripts/av/world_materials.gd").new(); preferences.declare_settings(saved)
	check("fresh settings owner reload succeeds",true,saved.initialize().ok)
	check("saved preset reloads","classic",saved.effective[materials.SETTING])
	var image: Dictionary = controller.providers.media.export_resource("@loose","red","image")
	var mat_a := AV.image_material(image)
	var mat_b := AV.image_material(image)
	var surface_a := MeshInstance3D.new(); surface_a.mesh = PlaneMesh.new(); surface_a.set_surface_override_material(0,mat_a.material)
	var surface_b := MeshInstance3D.new(); surface_b.mesh = surface_a.mesh; surface_b.set_surface_override_material(0,mat_b.material)
	check("declared surface binds through AV",true,materials.bind_root(surface_a,{"surface":"window","daylight":"day"}).ok)
	check("second independent window style binds",true,materials.bind_root(surface_b,{"surface":"window","daylight":"night"}).ok)
	var day: StandardMaterial3D = surface_a.get_surface_override_material(0)
	var night: StandardMaterial3D = surface_b.get_surface_override_material(0)
	check("authored day emission",true,absf(day.emission_energy_multiplier-0.3) < 0.000001)
	check("authored night emission",true,absf(night.emission_energy_multiplier-0.6) < 0.000001)
	day.next_pass.albedo_color = Color.GREEN
	check("nested surface material remains independent",Color.WHITE,night.next_pass.albedo_color)
	check("Enhanced authored normal update",true,materials.select("enhanced").ok)
	check("compatible authored normal enabled",true,surface_a.get_surface_override_material(0).normal_enabled)
	check("omitted optional normal still renders",false,surface_b.get_surface_override_material(0).normal_enabled)
	var old_context: Dictionary = materials.token()
	check("live context update commits",true,materials.context_update(surface_a,{"surface":"window","daylight":"night"},old_context).ok)
	check("live context updates visible material",true,absf(surface_a.get_surface_override_material(0).emission_energy_multiplier-0.6) < 0.000001)
	check("superseded context rejected",false,materials.context_update(surface_a,{"surface":"window","daylight":"day"},old_context).ok)
	check("stale context retains latest surface",true,absf(surface_a.get_surface_override_material(0).emission_energy_multiplier-0.6) < 0.000001)
	var tiny := Image.create(2,2,false,Image.FORMAT_RGBA8); tiny.fill(Color.WHITE)
	var bad_surface := MeshInstance3D.new(); bad_surface.mesh = PlaneMesh.new()
	var bad_material := StandardMaterial3D.new(); bad_material.albedo_texture = ImageTexture.create_from_image(tiny); bad_surface.set_surface_override_material(0,bad_material)
	check("incompatible selected map rejected",false,materials.bind_root(bad_surface,{"surface":"window"}).ok)
	check("failed map bind retains original material",true,bad_surface.get_surface_override_material(0) == bad_material)
	var neighbour: Image = controller.providers.media.export_resource("@loose","blue","image").resource.image
	var palette := AV.dungeon_palette({"2/0":{"image":image.resource.image,"source_size":Vector2i(8,8),"alpha":Image.ALPHA_BIT},"neighbour":{"image":neighbour,"source_size":Vector2i(8,8),"alpha":Image.ALPHA_BIT}})
	var atlas_arrays: Array = PlaneMesh.new().surface_get_arrays(0)
	var atlas_uv: PackedVector2Array = atlas_arrays[Mesh.ARRAY_TEX_UV]
	var indices := PackedVector2Array()
	for index in atlas_uv.size(): atlas_uv[index] *= 32; indices.append(Vector2.ZERO)
	atlas_arrays[Mesh.ARRAY_TEX_UV] = atlas_uv; atlas_arrays[Mesh.ARRAY_TEX_UV2] = indices
	var atlas_mesh := ArrayMesh.new(); atlas_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,atlas_arrays)
	var atlas_visual := MeshInstance3D.new(); atlas_visual.mesh = atlas_mesh; atlas_visual.set_meta("world_palette",palette)
	check("classic atlas authored maps bind",true,materials.bind_root(atlas_visual).ok)
	check("atlas authored emission reaches shader",true,atlas_visual.get_surface_override_material(0).get_shader_parameter("surface_emission")[0].x > 0.29)
	check("atlas compatible normal reaches shader",true,atlas_visual.get_surface_override_material(0).get_shader_parameter("normal_layers") is Texture2DArray)
	if DisplayServer.get_name() != "headless": await atlas_raster(shell,fixture,atlas_visual)
	var query_started := Time.get_ticks_usec()
	for index in 10000: materials.definition("classic","preset")
	observations.preset_point_queries_10000_usec = Time.get_ticks_usec()-query_started
	Geometry.release(surface_a); Geometry.release(surface_b); Geometry.release(bad_surface); Geometry.release(atlas_visual)
	var lifetime_visual := MeshInstance3D.new(); lifetime_visual.mesh = BoxMesh.new(); shell.add_child(lifetime_visual)
	check("lifetime material binding succeeds",true,materials.bind_root(lifetime_visual).ok)
	var retained_bindings: int = materials.resource_counts().bindings
	Geometry.release(lifetime_visual)
	await shell.get_tree().process_frame
	await shell.get_tree().process_frame
	check("retired node releases AV binding resources",true,materials.resource_counts().bindings < retained_bindings)
	var invalid := profile(); invalid.durations[0] = 0
	check("missing Classic recovery preset fails DATA",true,not Data.new().validate_references({Data.DOMAIN+":catalog":{"records":{},"winner":{"provider":"fixture","token":"fixture"}}}).is_empty())
	check("invalid duration rejected",false,Data.new().validate_record("invalid",invalid).is_empty())
	invalid = profile(); invalid.static_frame = 99
	check("invalid static frame rejected",false,Data.new().validate_record("invalid",invalid).is_empty())
	var uniform := profile("synchronized",[0.2,0.2])
	check("animal 5 fps half-open before",0,Billboards.frame(uniform,0.199999,"a","animal"))
	check("animal 5 fps half-open boundary",1,Billboards.frame(uniform,0.2,"a","animal"))
	check("animal 5 fps wrap",0,Billboards.frame(uniform,0.4,"a","animal"))
	var light := profile("synchronized",[1.0/12.0,1.0/12.0])
	check("light 12 fps boundary",1,Billboards.frame(light,1.0/12.0,"a","light"))
	var unequal := profile("synchronized",[0.1,0.3])
	check("unequal duration before",0,Billboards.frame(unequal,0.099999,"a","group"))
	check("unequal duration boundary",1,Billboards.frame(unequal,0.1,"a","group"))
	var gates := preload("res://scripts/session/session_gates.gd").new()
	gates.ready = true; gates.session = "review"
	var billboards := Billboards.new(); billboards.resources = materials; billboards.gates = gates
	shell.add_child(billboards); billboards.set_process(false); billboards.begin("review")
	var placements: Array = [{"id":"animal-a","profile":"animal","anchor":Vector3(-1,0,0)},{"id":"animal-b","profile":"animal","anchor":Vector3(1,0,0)},{"id":"group-a","profile":"group","anchor":Vector3(-2,0,0)},{"id":"group-b","profile":"group","anchor":Vector3(2,0,0)},{"id":"static","profile":"static","anchor":Vector3(0,0,0)},{"id":"blend","profile":"blend","anchor":Vector3(0,0,-1)}]
	var ticket: Dictionary = billboards.token()
	var prepared: Dictionary = billboards.prepare(placements,ticket)
	check("production billboard resources prepare",true,prepared.ok)
	if not prepared.ok: observations.billboard_failure = prepared; return result(fixture)
	check("obsolete preparation rejected",false,billboards.commit(ticket).ok)
	check("current preparation commits",true,billboards.commit(prepared.token).ok)
	billboards.child_entered_tree.connect(func(_node: Node): billboards._generation += 1,CONNECT_ONE_SHOT)
	check("obsolete attachment rejects rebuilt view",false,billboards.rebatch(true).ok)
	check("obsolete attachment retains committed batch","batch",billboards.projection("animal-a").path)
	check("compatible cutouts share batch",true,billboards._instances["animal-a"].batch == billboards._instances["animal-b"].batch)
	check("declared shadow policy reaches batch",GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,billboards._instances["animal-a"].batch.cast_shadow)
	check("blended sorting uses independent path","independent",billboards.projection("blend").path)
	billboards.advance(0.3); billboards.render(Vector3(0,2,5),Basis.IDENTITY)
	check("explicit synchronized group shares frame",billboards.projection("group-a").frame,billboards.projection("group-b").frame)
	check("explicit static substitution",1,billboards.projection("static").frame)
	var phase: int = billboards.projection("animal-a").frame
	var hold := gates.acquire("pause","review",["simulation"])
	check("pause stops decorative time",false,billboards.advance(10))
	check("pause retains elapsed",0.3,billboards.elapsed)
	gates.release(hold,"pause")
	check("resume advances elapsed",true,billboards.advance(0.2))
	billboards.set_culled("animal-a",true); billboards.advance(0.6); billboards.set_culled("animal-a",false); billboards.render(Vector3(0,2,5),Basis.IDENTITY)
	phase = billboards.projection("animal-a").frame
	check("cull return evaluates current phase",Billboards.frame(profile(),1.1,"animal-a","animal"),phase)
	check("rebatch switches path",true,billboards.rebatch(true).ok)
	check("rebatch preserves phase",phase,billboards.projection("animal-a").frame)
	check("independent path active","independent",billboards.projection("animal-a").path)
	billboards.shift_origin(Vector3(100,0,0)); billboards.render(Vector3(-100,2,5),Basis.IDENTITY)
	check("origin shift preserves stable anchor",Vector3(-1,0,0),billboards.projection("animal-a").anchor)
	check("origin shift preserves phase",phase,billboards.projection("animal-a").frame)
	var reordered: Array = placements.duplicate(true); reordered.reverse()
	prepared = billboards.prepare(reordered,billboards.token())
	check("reverse insertion prepares",true,prepared.ok)
	check("reverse insertion commits",true,billboards.commit(prepared.token).ok)
	billboards.render(Vector3(-100,2,5),Basis.IDENTITY)
	check("reverse insertion preserves independent phase",phase,billboards.projection("animal-a").frame)
	var hold_presentation := gates.acquire("cover","review",["presentation"])
	check("presentation hold freezes decorative time",false,billboards.advance(10))
	gates.release(hold_presentation,"cover")
	gates.safe = false
	check("suspension freezes decorative time",false,billboards.advance(10))
	gates.safe = true
	var common_time: float = materials.presentation_time(0.2,gates)
	check("shared clock samples once per engine frame",common_time,materials.presentation_time(0.2,gates))
	var bad: Array = [{"id":"missing","profile":"absent","anchor":Vector3.ZERO}]
	check("invalid selected billboard fails",false,billboards.prepare(bad,billboards.token()).ok)
	check("failed billboard prepare retains view",phase,billboards.projection("animal-a").frame)
	check("invalid elapsed rejected",false,billboards.advance(INF))
	await location_boundary(shell)
	if DisplayServer.get_name() != "headless":
		await raster(shell,fixture,billboards,first)
		await model_raster(shell,fixture,first)
		await billboard_raster(shell,fixture)
	Geometry.release(first.node); Geometry.release(second.node)
	billboards.retire_scope("review")
	check("scope retirement removes presentation","missing_billboard",billboards.projection("animal-a").kind)
	check("retired preparation rejected",false,billboards.commit(prepared.token).ok)
	billboards.free()
	observations.saved_preset_before_exit = controller.settings.effective[materials.SETTING]
	return result(fixture)

func location_boundary(shell: Control) -> void:
	var core: RefCounted = shell.session_shell.core
	shell.session_shell.synchronize_startup()
	core.provider = preload("res://tests/controlled_calendar_entry.gd").new(); core.provider.core = core
	check("real CORE controlled entry starts","Succeeded",core.request({"id":"world-room","mode":"new","origin":"","selection":{}}).kind)
	shell.session_shell.synchronize_startup()
	var owner: Node = shell.session_shell.dungeon_assembly
	check("actual location consumer uses new material owner",true,owner.presentation == materials)
	var request := {"id":"world-room","requester":"world-presentation-fixture","layout":"packs/world.fixture#room","preparation":"world-room","session":core.snapshot().session,"core_ticket":{},"content_ticket":owner.registry.content_ticket()}
	var admitted: Dictionary = owner.begin(request)
	check("actual location request admitted",true,admitted.ok)
	if not admitted.ok: observations.location = admitted; return
	var progress := {"kind":"staging"}
	while progress.kind == "staging":
		progress = owner.step(admitted.ticket)
		if not progress.ok: break
	check("actual location scenery and GLB stage",true,progress.ok)
	if not progress.ok: observations.location = progress; return
	var finished: Dictionary = await owner.finish(admitted.ticket)
	check("actual location presentation commits",true,finished.ok)
	if not finished.ok: observations.location = finished; return
	observations.location = {"measurements":owner.measurements,"collision_ready":finished.collision_ready,"save_compatible":finished.save_compatible}
	var visuals: Array = owner._live.find_children("*","Node3D",true,false).filter(func(node: Node): return node.get_script() == Billboards)
	check("actual LOC source selector creates billboard consumer",1,visuals.size())
	if not visuals.is_empty():
		check("actual LOC animals and lights realized",2,visuals[0]._instances.size())
		for id in visuals[0]._instances:
			var projected: Dictionary = visuals[0].projection(id)
			check("classic frame provenance "+projected.profile,true,projected.provenance[0].get("provider") == "classic")
	var mesh: MeshInstance3D = owner._live.find_children("*","MeshInstance3D",true,false)[0]
	var node: Node3D = mesh.get_parent()
	node.rotation.y = 0.4 # Simulated owner-set live door/model pose.
	var transform: Transform3D = node.transform
	var camera: Transform3D = shell.session_shell.view_camera.transform
	check("actual location preset update",true,materials.select("enhanced").ok)
	check("actual location preserves owner-set pose",transform,node.transform)
	check("actual location preserves aim",camera,shell.session_shell.view_camera.transform)
	check("actual location collision remains ready",true,owner.readiness(finished.ticket).collision_ready)
	check("presentation does not establish SAVE compatibility",false,finished.save_compatible)
	if DisplayServer.get_name() != "headless": await location_raster(shell,owner,visuals)

func location_raster(shell: Control, owner: Node, visuals: Array) -> void:
	var viewport := SubViewport.new(); viewport.size = Vector2i(640,360); viewport.own_world_3d = true; viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	shell.add_child(viewport)
	var world := WorldEnvironment.new(); world.environment = Environment.new(); world.environment.background_mode = Environment.BG_COLOR; world.environment.background_color = Color(0.12,0.16,0.2)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; world.environment.ambient_light_color = Color.WHITE; world.environment.ambient_light_energy = 1; viewport.add_child(world)
	var camera := Camera3D.new(); camera.projection = Camera3D.PROJECTION_ORTHOGONAL; camera.size = 6
	viewport.add_child(camera); camera.position = Vector3(0,2,8); camera.look_at(Vector3(0,1,0)); camera.current = true
	var parent: Node = owner._live.get_parent(); owner._live.reparent(viewport)
	for view in visuals: view.set_process(false)
	for preset in ["classic","enhanced"]:
		materials.select(preset)
		for view in visuals:
			view.elapsed = 0.2
			view.render(view.to_local(camera.global_position),view.global_basis.inverse()*camera.global_basis)
		for frame in 4: await shell.get_tree().process_frame
		await RenderingServer.frame_post_draw
		var pixels := viewport.get_texture().get_image()
		var colors := {}
		for y in range(0,360,4):
			for x in range(0,640,4): colors[pixels.get_pixel(x,y).to_rgba32()] = true
		check("actual stock scenery visible "+preset,true,colors.size() > 20)
		check("actual LOC stock capture "+preset,OK,pixels.save_png(sandbox.path_join("location-"+preset+".png")))
	owner._live.reparent(parent)
	for view in visuals: view.set_process(true)
	viewport.free()
func raster(shell: Control, fixture: Dictionary, billboards: Node3D, model: Dictionary) -> void:
	var viewport := SubViewport.new(); viewport.size = Vector2i(640,360); viewport.own_world_3d = true; viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	shell.add_child(viewport)
	var world := WorldEnvironment.new(); world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR; world.environment.background_color = Color(0.12,0.16,0.2)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; world.environment.ambient_light_color = Color.WHITE; world.environment.ambient_light_energy = 1
	viewport.add_child(world)
	var camera := Camera3D.new(); camera.position = Vector3(0,2,7); camera.projection = Camera3D.PROJECTION_ORTHOGONAL; camera.size = 7
	viewport.add_child(camera); camera.look_at(Vector3(0,1,0)); camera.current = true
	billboards.reparent(viewport); billboards.shift_origin(Vector3.ZERO); billboards.render(camera.position,camera.basis)
	viewport.add_child(model.node); model.node.position = -model.bounds.get_center()+Vector3(0,0.5,-1)
	for preset in ["classic","enhanced"]:
		check("raster preset applies "+preset,true,materials.select(preset).ok)
		check("raster cutout rebatch "+preset,true,billboards.rebatch(false).ok)
		billboards.render(camera.position,camera.basis)
		for frame in 4: await shell.get_tree().process_frame
		await RenderingServer.frame_post_draw
		var pixels := viewport.get_texture().get_image()
		var colors := {"red":0,"blue":0}
		for y in range(0,pixels.get_height(),2):
			for x in range(0,pixels.get_width(),2):
				var color := pixels.get_pixel(x,y)
				if color.r > 0.6 and color.b < 0.2: colors.red += 1
				if color.b > 0.6 and color.r < 0.2: colors.blue += 1
		check("raster visible transparent frames "+preset,true,colors.red+colors.blue > 500)
		check("review capture "+preset,OK,pixels.save_png(str(fixture.sandbox).path_join(preset+".png")))
		observations[preset+"_pixels"] = colors
	model.node.reparent(shell); billboards.reparent(shell); viewport.free()

func model_raster(shell: Control, fixture: Dictionary, model: Dictionary) -> void:
	var viewport := SubViewport.new(); viewport.size = Vector2i(256,256); viewport.own_world_3d = true; viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	shell.add_child(viewport)
	var world := WorldEnvironment.new(); world.environment = Environment.new(); world.environment.background_mode = Environment.BG_COLOR; world.environment.background_color = Color(0.12,0.16,0.2)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; world.environment.ambient_light_color = Color.WHITE; world.environment.ambient_light_energy = 1
	viewport.add_child(world)
	model.node.reparent(viewport); model.node.position = Vector3.ZERO
	var camera := Camera3D.new(); camera.projection = Camera3D.PROJECTION_ORTHOGONAL; camera.size = 2.6
	viewport.add_child(camera); camera.position = model.bounds.get_center()+Vector3(0,0,4); camera.look_at(model.bounds.get_center()); camera.current = true
	for preset in ["classic","enhanced"]:
		materials.select(preset)
		for frame in 4: await shell.get_tree().process_frame
		await RenderingServer.frame_post_draw
		var pixels := viewport.get_texture().get_image()
		var points: PackedVector3Array = model.points
		var red := pixels.get_pixelv(Vector2i(camera.unproject_position(points[0]*0.5+points[1]*0.25+points[2]*0.25)))
		var blue := pixels.get_pixelv(Vector2i(camera.unproject_position(points[0]*0.1+points[1]*0.7+points[2]*0.2)))
		check("known model front red UV corner "+preset,true,red.r > red.g+0.2 and red.r > red.b+0.2)
		check("known model front blue UV corner "+preset,true,blue.b > blue.r+0.2 and blue.b > blue.g+0.2)
		check("known model capture "+preset,OK,pixels.save_png(str(fixture.sandbox).path_join("model-"+preset+".png")))
		observations["model-"+preset] = {"red":str(red),"blue":str(blue),"points":str(points)}
		camera.position = model.bounds.get_center()-Vector3(0,0,4); camera.look_at(model.bounds.get_center())
		for frame in 4: await shell.get_tree().process_frame
		await RenderingServer.frame_post_draw
		var back := viewport.get_texture().get_image()
		var back_color := back.get_pixelv(Vector2i(camera.unproject_position(points[0]*0.5+points[1]*0.25+points[2]*0.25)))
		check("known model back winding culls "+preset,true,back_color.r < 0.5 and back_color.b < 0.5)
		check("known model back capture "+preset,OK,back.save_png(str(fixture.sandbox).path_join("model-back-"+preset+".png")))
		camera.position = model.bounds.get_center()+Vector3(0,0,4); camera.look_at(model.bounds.get_center())
	model.node.reparent(shell); viewport.free()

func billboard_raster(shell: Control, fixture: Dictionary) -> void:
	var viewport := SubViewport.new(); viewport.size = Vector2i(128,128); viewport.own_world_3d = true; viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	shell.add_child(viewport)
	var world := WorldEnvironment.new(); world.environment = Environment.new(); world.environment.background_mode = Environment.BG_COLOR; world.environment.background_color = Color(0.12,0.16,0.2); viewport.add_child(world)
	var camera := Camera3D.new(); camera.projection = Camera3D.PROJECTION_ORTHOGONAL; camera.size = 4
	viewport.add_child(camera); camera.position = Vector3(0,1,4); camera.look_at(Vector3(0,1,0)); camera.current = true
	var view := Billboards.new(); view.resources = materials; viewport.add_child(view); view.set_process(false); view.begin("isolated-raster")
	var prepared := view.prepare([{"id":"static","profile":"static","anchor":Vector3.ZERO}],view.token())
	check("isolated raster resources prepare",true,prepared.ok)
	check("isolated raster resources commit",true,view.commit(prepared.token).ok)
	for preset in ["classic","enhanced"]:
		materials.select(preset)
		var images: Array[Image] = []
		for independent in [false,true]:
			view.rebatch(independent); view.render(camera.position,camera.basis)
			for frame in 4: await shell.get_tree().process_frame
			await RenderingServer.frame_post_draw
			var pixels := viewport.get_texture().get_image(); images.append(pixels)
			var label: String = preset+("-independent" if independent else "-batch")
			check("billboard opaque sample "+label,true,pixels.get_pixel(72,80).b > 0.8 and pixels.get_pixel(72,80).r < 0.1)
			check("billboard transparent sample "+label,true,pixels.get_pixel(56,48).b < 0.5)
			var fringe := 0
			for y in 128:
				for x in 128:
					var color := pixels.get_pixel(x,y)
					if color.r > 0.4 and color.g > 0.4 and color.b > 0.6: fringe += 1
			check("billboard filtered edge has no pale fringe "+label,0,fringe)
			check("billboard raster capture "+label,OK,pixels.save_png(str(fixture.sandbox).path_join(label+".png")))
		var differences := 0
		for y in 128:
			for x in 128:
				var a: Color = images[0].get_pixel(x,y); var b: Color = images[1].get_pixel(x,y)
				if maxf(absf(a.r-b.r),maxf(absf(a.g-b.g),absf(a.b-b.b))) > 0.05: differences += 1
		check("batch independent raster agreement "+preset,true,differences <= 128)
		observations["path_difference_pixels_"+preset] = differences
	view.retire_scope("isolated-raster"); viewport.free()

func atlas_raster(shell: Control, fixture: Dictionary, visual: MeshInstance3D) -> void:
	var viewport := SubViewport.new(); viewport.size = Vector2i(128,128); viewport.own_world_3d = true; viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	shell.add_child(viewport)
	var world := WorldEnvironment.new(); world.environment = Environment.new(); world.environment.background_mode = Environment.BG_COLOR; world.environment.background_color = Color(0.12,0.16,0.2)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; world.environment.ambient_light_color = Color.WHITE; world.environment.ambient_light_energy = 0.1; viewport.add_child(world)
	viewport.add_child(visual)
	var light := DirectionalLight3D.new(); light.light_energy = 0.5; light.rotation_degrees = Vector3(-40,-30,0); viewport.add_child(light)
	var camera := Camera3D.new(); camera.projection = Camera3D.PROJECTION_ORTHOGONAL; camera.size = 2
	viewport.add_child(camera); camera.position = Vector3(0,2,0); camera.look_at(Vector3.ZERO,Vector3.BACK); camera.current = true
	for preset in ["classic","enhanced"]:
		check("array surface raster preset "+preset,true,materials.select(preset).ok)
		for frame in 4: await shell.get_tree().process_frame
		await RenderingServer.frame_post_draw
		var pixels := viewport.get_texture().get_image()
		var counts := {"red":0,"blue":0,"background":0}
		for y in 128:
			for x in 128:
				var color := pixels.get_pixel(x,y)
				if color.r > 0.6 and color.b < 0.3: counts.red += 1
				if color.b > 0.6 and color.r < 0.3: counts.blue += 1
				if color.r < 0.4 and color.b < 0.5: counts.background += 1
		check("array repeated UV cutout foreground "+preset,true,counts.red > 8000 and counts.background > 2000)
		check("array isolated mip neighbour cannot bleed "+preset,0,counts.blue)
		check("array authored normal/emission capture "+preset,OK,pixels.save_png(str(fixture.sandbox).path_join("atlas-"+preset+".png")))
		observations["atlas_"+preset] = counts
	visual.reparent(shell); viewport.free()
