extends "res://tests/ph_geometry_cases.gd"
## Stock PH view and fixture projection, cosmetic DATA override and cold SAVE.
const LightingData = preload("res://scripts/data/dungeon_lighting.gd")
const References = preload("res://tests/lighting_reference_cases.gd")
const OpeningLight := "placement-00001/record-00281"
const OpeningFlat := "placement-00001/record-00282"
const OpeningFire := Vector3(16.3,1.0,-42.125)
const StockInventory := {"classic":71,"zero_radius":0,"matched_flats":93,"fixture_only":7,"sources":78}
var _scope := ""
var _magic_active := false
var _first_view_ready := false
var movement_focus := "lighting"

func _observe_first_view(_previous: Dictionary, state: Dictionary, _reason: String) -> void:
	if not state.ready: return
	var lighting: Node3D = core.provider._lighting
	_first_view_ready = is_instance_valid(lighting) and lighting.scope == state.session and not lighting._active.is_empty()

func result() -> Dictionary:
	var report := super.result()
	report.fixture = "ph-lighting-v1"
	return report

func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage
	if stage == "selectors":
		References.selectors(self)
		return result()
	if stage == "sampler":
		await preload("res://tests/held_view_sampler.gd").smoke(self)
		return result()
	if stage == "walk":
		preload("res://tests/lighting_walk_cases.gd").install(self)
		if not result().ok: return result()
	if stage == "writer":
		var stock: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LightingData.FILE)).entries[0].value
		write(host.controller.mods.root.path_join("Overrides/ph-lighting.json"),JSON.stringify({
			"domain":LightingData.DOMAIN,"path":LightingData.PATH,"operation":"replace",
			"entries":[{"id":LightingData.STOCK,"value":References.legacy(stock)}]}))
	if stage in ["range","gpu"]:
		preload("res://tests/lighting_range_cases.gd").install(self,host.controller.mods)
		if not result().ok: return result()
	if stage == "references":
		References.install(self,host.controller.mods)
		if not result().ok: return result()
	if stage == "invalid":
		write(host.controller.mods.root.path_join("Overrides/ph-invalid-lighting.json"),JSON.stringify({
			"domain":LightingData.DOMAIN,"path":LightingData.PATH,"operation":"patch",
			"entries":[{"id":LightingData.STOCK,"value":{"light_limit":-1}}]}))
		write(host.controller.mods.root.path_join("Overrides/ph-invalid-scenario.json"),JSON.stringify({
			"domain":Scenario.DOMAIN,"path":"catalog","operation":"patch",
			"entries":[{"id":Scenario.KEY,"value":{"lighting":{"profile":"absent"}}}]}))
		write(host.controller.mods.root.path_join("Overrides/ph-remove.json"),JSON.stringify({
			"domain":LightingData.DOMAIN,"path":LightingData.PATH,"operation":"replace","entries":[]}))
		var custom: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LightingData.FILE)).entries[0]
		custom.id = "survivor"
		write(host.controller.mods.root.path_join("Overrides/ph-survivor.json"),JSON.stringify({
			"domain":LightingData.DOMAIN,"path":LightingData.PATH,"operation":"add","entries":[custom]}))
	host.controller.select_folder(fixture.classic_source)
	if stage == "references":
		References.recover(self,host.controller)
		if not result().ok: return result()
	var content: Dictionary = host.controller.prepared_content
	if stage == "invalid":
		check("invalid lighting prevents menu publication",false,content.ok)
		var issues: Array = content.get("issues",[])
		check("invalid light limit identifies its contribution",true,issues.any(func(i: Dictionary): return "local light budget" in i.reason and i.omittable))
		check("bad selection points to its own field",true,issues.any(func(i: Dictionary): return i.get("target") == "absent" and i.omittable and i.provider.provider == "@loose" and i.provider.file == "ph-invalid-scenario.json"))
		observations.issues = issues
		var removed := issues.filter(func(i: Dictionary): return i.get("target") == LightingData.STOCK)
		check("removed profile points to replacement despite subsequent add",true,removed.size() == 1 and removed[0].omittable and removed[0].provider.file == "ph-remove.json" and removed[0].token == removed[0].provider.token)
		if not result().ok: return result()
		var registry: RefCounted = host.controller.providers.definitions
		var before: int = registry.catalog_counts().records
		check("replacement omission",true,registry.omit(removed[0].token,content.ticket,host.controller.mods).ok)
		host.controller.check_content()
		var retry: Dictionary = host.controller.prepared_content
		check("only unrelated failures remain and later add survives",true,not retry.ok and retry.issues.size() == 2 and registry.catalog_counts().records == before+1 and registry.content_ticket() < 0)
		return result()
	check("complete provider composition prepares",true,content.ok)
	if not content.ok:
		observations.failure = content
		return result()
	host.controller.continue_to_menu("run"); host.render(); shell.synchronize_startup()
	if stage == "references":
		References.published(self,host.controller)
		if not result().ok: return result()
	check("title creates no dungeon lighting",false,host.has_node("DungeonLighting"))
	var saved := {}
	var original_far: float = shell.view.camera.far
	core.state_changed.connect(_observe_first_view)
	if stage == "reader":
		saved = JSON.parse_string(FileAccess.get_file_as_string(sandbox.path_join("lighting-slot.json")))
		await load_slot(saved.identity)
	elif stage in ["range","gpu"]:
		check("checked gallery marker accepted","pending",shell.start_m2("border-0").get("kind"))
		await wait_entry()
	elif stage == "survey":
		check("authored upper hall arrival accepted","pending",shell.start_m2("survey-1").get("kind"))
		await wait_entry()
	else:
		select_control("Start M2 Encounter")
		await wait_entry()
	core.state_changed.disconnect(_observe_first_view)
	if shell._focus_hold != 0: shell.focus_changed(true)
	check("ordinary PH session reveals",true,core.snapshot().ready)
	if not core.snapshot().ready:
		observations.entry = core.snapshot()
		return result()
	_scope = core.snapshot().session
	check("lighting initialized before the session became ready",true,_first_view_ready)
	var lighting: Node3D = core.provider._lighting
	var ticket: Dictionary = shell.dungeon_assembly._committed.ticket
	check("actual authored lighting root exists",true,is_instance_valid(lighting) and lighting.name == "DungeonLighting")
	if lighting == null or lighting.name != "DungeonLighting": return result()
	check("stock PH has no camera inspection light",false,is_instance_valid(core.provider._light))
	check("light rig initialized for the revealed scope",_scope,lighting.scope)
	_inventory(lighting,ticket)
	var expected_far := original_far if stage == "writer" else 701.0 if stage == "references" else 640.0 if stage == "reader" else 512.0
	observations.depth = {"original":original_far,"active":shell.view.camera.far,"extent":str(lighting._extent)}
	check("camera follows layout and current lighting profile",expected_far,shell.view.camera.far)
	check("fixed atlas until a spell light is present",shell.utility_presentation.lights.is_empty(),shell.dungeon_assembly.presentation._fixed_only)
	if stage == "range":
		if result().ok: await preload("res://tests/lighting_range_cases.gd").run(self,lighting,ticket)
	elif stage == "gpu":
		if result().ok: await preload("res://tests/lighting_gpu_cases.gd").run(self,lighting,ticket)
	elif stage == "held":
		if result().ok: await preload("res://tests/lighting_view_cases.gd").run(self,lighting,ticket)
	elif stage == "walk":
		if result().ok: await preload("res://tests/lighting_walk_cases.gd").new().run(self,lighting)
	elif stage == "costs":
		if result().ok: preload("res://tests/lighting_cost_cases.gd").run(self,ticket)
	elif stage == "references":
		check("AV consumes surviving shadow setting",1,lighting._active.values().filter(func(light): return light.shadow_enabled).size())
		References.renderer(self,lighting)
	elif stage == "reader":
		await _reader(lighting,saved)
	elif stage == "survey":
		if DisplayServer.get_name() != "headless":
			await frames(4)
			await _capture("upper-central-hall")
	else:
		var rendered := DisplayServer.get_name() != "headless"
		if stage == "stock" and rendered: await _rendered_contrast(lighting)
		if not result().ok:
			await return_title()
			return result()
		var original: Vector3 = lighting._last_sample
		key(KEY_W,true); await frames(25); key(KEY_W,false); await frames(2)
		check("ordinary MOVE resamples at a new stable view position",true,original.distance_to(lighting._last_sample) >= lighting.RESAMPLE_METRES)
		if stage == "stock":
			_sample_layout(lighting)
		if stage == "writer" or rendered:
			await _cast_light(lighting)
		if stage == "writer" and result().ok:
			core.saves.terminal.connect(_record_save_terminal)
			var identity := await save_named("PH authored light and spell")
			if not identity.is_empty():
				var p: Vector3 = shell.placement.snapshot().position
				write(sandbox.path_join("lighting-slot.json"),JSON.stringify({"identity":identity,"position":[p.x,p.y,p.z]}))
				await load_slot(identity,true)
				check("canceled replacement retains the same environment",true,core.provider._lighting == lighting and core.snapshot().session == _scope)
				# The next process may prepare content during bootstrap before
				# the fixture starts. Publish the loose input before it launches.
				_write_reader_override()
	await return_title()
	check("retirement releases environment, pool and MOVE subscription",false,is_instance_valid(lighting))
	check("retirement restores the camera and ordinary shaders",true,shell.view.camera.far == original_far and not shell.dungeon_assembly.presentation._fixed_only)
	check("retired LOC ticket cannot supply light sources",false,shell.dungeon_assembly.dungeon_light_sources(ticket).ok)
	check("title clears separately owned magical lights",{},shell.utility_presentation.lights)
	return result()

func _write_reader_override() -> void:
	var ambient := {"background":[0.012,0.013,0.018],"color":[0.72,0.75,0.85],"energy":0.46}
	var profile: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LightingData.FILE)).entries[0].value
	var custom := profile.merged({"ambient":ambient,"view_distance":60,"light_limit":5,"shadow_limit":1,"view_bias":3,"cluster_depth_metres":640},true)
	write(host.controller.mods.root.path_join("Overrides/ph-lighting.json"),JSON.stringify({
		"domain":LightingData.DOMAIN,"path":LightingData.PATH,"operation":"add",
		"entries":[{"id":References.CUSTOM,"value":custom}]}))
	write(host.controller.mods.root.path_join("Overrides/ph-scenario.json"),JSON.stringify({
		"domain":Scenario.DOMAIN,"path":"catalog","operation":"patch",
		"entries":[{"id":Scenario.ENTRY_KEY,"value":{"lighting":{"profile":References.CUSTOM}}}]}))

func _inventory(lighting: Node3D, ticket: Dictionary) -> void:
	var projection: Dictionary = shell.dungeon_assembly.dungeon_light_sources(ticket)
	check("all committed classic light records are available to AV",71,projection.lights.size())
	var by_occurrence := {}
	for source: Dictionary in projection.lights:
		by_occurrence[source.placement] = by_occurrence.get(source.placement,0)+1
	check("light counts across the five pinned occurrences",[39,5,7,11,9],by_occurrence.values())
	check("nearby fixtures share authored sources and seven get local lights",StockInventory,lighting.inventory)
	var indexed := {}
	for bucket: Array in lighting._cells.values():
		for source: Dictionary in bucket:
			indexed[source.id] = source.fixture
	check("west gallery hanging lamp uses its authored RDB source","placement-00002/record-00022",indexed.get("placement-00002/record-00023"))
	check("candle without a nearby RDB source gets a local emitter","placement-00001/record-00273",indexed.get("placement-00001/record-00273"))
	check("decorative cold hanging sphere contributes no emitter",false,indexed.has("placement-00001/record-00077"))
	var cap := 5 if stage in ["reader","references"] else 8 if stage == "writer" else 0
	if cap == 0:
		var actual := {}
		for bucket: Array in lighting._cells.values():
			for source: Dictionary in bucket: actual[source.id] = source.range
		check("all classic radii at three times converted metres",true,projection.lights.all(func(row): return is_equal_approx(actual[row.id],3.0*row.radius_metres)))
		check("unpaired candle keeps authored metres",true,is_equal_approx(actual["placement-00001/record-00273"],profile_fixture_range(projection.fixtures)))
	check("renderer budget follows published profile",cap,lighting._light_limit)
	var expected := References.expected_ids(lighting,lighting._last_sample,cap)
	check("every eligible light up to the optional cap",true,lighting._active.size() == expected.size() and lighting._active.has_all(expected))
	check("cap bounds allocation even after movement",true,cap == 0 or lighting._pool.size() <= cap)
	if stage == "writer":
		check("legacy v1 distance, fade and immediate distance-only selection",true,lighting._view_distance == 22 and lighting._pool[0].distance_fade_begin == 16.25 and not lighting.is_processing())
	check("revealed view has a bounded active set",true,lighting._active.size() > 0 and lighting._active.size() <= lighting._pool.size())
	observations.inventory = lighting.inventory
	observations.opening_active = lighting._active.keys()
	if stage in ["reader","survey","range","gpu"]: return
	var local: OmniLight3D = lighting._active.get(OpeningLight)
	check("opening fire uses its nearby original light record",true,is_instance_valid(local))
	if local == null: return
	var radius := 2.75*2.35 if stage == "writer" else 4.0 if stage == "references" else 2.75*3.0
	check("opening record pose, radius and mod clamp use LOC metres",true,local.global_position.distance_to(OpeningFire) < 0.001 and is_equal_approx(local.omni_range,radius))
	check("opening flame tints the RDB light",OpeningFlat,local.get_meta("fixture"))
	var current: Array = lighting._active.keys()
	var eye: Vector3 = shell.view.committed_eye
	var previous_sample: Vector3 = lighting._last_sample
	shell.view.place_origin(eye+Vector3(0.1,0,0))
	check("subthreshold motion retains the same pool bindings",current,lighting._active.keys())
	shell.view.place_origin(eye,Vector3(1,0,0))
	check("offset-only camera motion leaves the fixed light sample unchanged",previous_sample,lighting._last_sample)
	shell.view.place_origin(eye)

func profile_fixture_range(fixtures: Array) -> float:
	for flat: Dictionary in fixtures:
		if flat.id == "placement-00001/record-00273":
			var profile: Dictionary = host.controller.providers.definitions.query(LightingData.DOMAIN,LightingData.PATH,LightingData.STOCK).record.value
			return profile.fixtures[LightingData.flat_id(flat.archive,flat.record)].range_metres
	return -1.0

func _sample_layout(lighting: Node3D) -> void:
	var original: Vector3 = shell.view.committed_eye
	var peak := 0
	var activated := {}
	var started := Time.get_ticks_usec()
	for bucket: Array in lighting._cells.values():
		for source: Dictionary in bucket:
			lighting.update_anchor(source.position)
			for id: String in lighting._active: activated[id] = true
			peak = maxi(peak,lighting._active.size())
	var elapsed := Time.get_ticks_usec()-started
	# The same view-origin boundary is called by MOVE's discontinuous placement
	# and Recall path. This controlled anchor does not move the physical actor.
	shell.view.place_origin(Vector3(400,0,400))
	check("no runner or registered local light far from the layout",true,lighting._active.is_empty() and not lighting.is_processing())
	shell.view.place_origin(original)
	check("all sources can present and nodes grow only to peak demand",true,activated.size() == StockInventory.sources and peak == 60 and lighting._pool.size() == peak)
	observations.sampling = {"represented":activated.size(),"max_active":peak,"whole_layout_anchor_walk_us":elapsed}

func _cast_light(lighting: Node3D) -> void:
	var actor: String = core.player_actor
	var spells: Dictionary = core.magic.browse(_scope,actor)
	var known: Array = spells.get("entries",[]).filter(func(e: Dictionary): return e.spell == "starter-light")
	check("ordinary learned Light spell exists",1,known.size())
	if known.is_empty(): return
	var choice: Dictionary = core.magic.capture(_scope,actor,known[0].id)
	var ready: Dictionary = core.casting.ready(core.magic,choice.intent)
	check("real MAGIC accepts Light selection",true,ready.ok)
	if not ready.ok: return
	var cast: Dictionary = core.casting.attempt(core.provider,{"session":_scope,"actor":actor,
		"ready":core.casting.ready_context(_scope,actor),"origin":"coordinator","sequence":1})
	check("real MAGIC begins Light cast",true,cast.ok)
	if not cast.ok: return
	await frames(45)
	await _verify_magic(lighting)
	if _magic_active and DisplayServer.get_name() != "headless": await _capture("magic-light")

func _verify_magic(lighting: Node3D) -> void:
	var actor: String = core.player_actor
	for _frame in 6:
		if shell.utility_presentation.lights.has(actor): break
		await frames(1)
	_magic_active = shell.utility_presentation.lights.has(actor)
	check("MAGIC adds its own live light while local lights remain active",true,_magic_active and not lighting._active.is_empty())
	if _magic_active:
		var node: Node3D = shell.utility_presentation.lights[actor]
		check("magic restores the ordinary atlas for highlights and shadows",false,shell.dungeon_assembly.presentation._fixed_only)
		check("MAGIC light and fixed-light palette use separate nodes",true,node.get_child(0) is OmniLight3D and node.get_parent() != lighting)

func _reader(lighting: Node3D, saved: Dictionary) -> void:
	var profile: Dictionary = host.controller.providers.definitions.query(LightingData.DOMAIN,LightingData.PATH,References.CUSTOM)
	check("fresh process selects added cosmetic profile",true,profile.ok and lighting._view_distance == 60 and lighting._pool[0].distance_fade_begin == 54.25 and lighting._light_limit == 5 and not lighting.is_processing())
	if not result().ok: return
	check("native reader uses current loose lighting profile","@loose",profile.record.fields.ambient.provider)
	var environment: Environment = lighting.get_child(0).environment
	check("native reader applies the current ambient tuning",true,is_equal_approx(environment.ambient_light_energy,0.46))
	check("native reader rebuilds the view around the saved pose",true,shell.placement.snapshot().position.distance_to(Frame.vector(saved.position)) < 0.08)
	check("overridden shadow budget applies without touching MAGIC",1,lighting._active.values().filter(func(light: OmniLight3D): return light.shadow_enabled).size())
	await _verify_magic(lighting)

func _capture(file: String) -> Image:
	await RenderingServer.frame_post_draw
	var image: Image = host.controller.providers.view_composition.world.get_texture().get_image()
	check("draw has world pixels "+file,true,not image.is_empty())
	if not image.is_empty(): image.save_png(sandbox.path_join(file+".png"))
	return image

func _face_fire() -> void:
	var toward: Vector3 = OpeningFire-shell.view.camera.global_position
	var heading := rad_to_deg(atan2(toward.x,-toward.z))
	var pitch := -rad_to_deg(atan2(toward.y,Vector2(toward.x,toward.z).length()))
	shell.view.place_facing(_scope,{"version":1,"yaw":heading,"pitch":pitch})

func _rendered_contrast(lighting: Node3D) -> void:
	await frames(4)
	await _capture("opening")
	var original: Vector2 = shell.view.facing
	_face_fire()
	await frames(3)
	var lit := await _capture("opening-fire")
	# Same camera, texture and ambient floor. Only fixed light submission is
	# suppressed for this observation, then immediately restored.
	var lights: Array = lighting._active.values()
	for light: OmniLight3D in lights: light.hide()
	await frames(2)
	var ambient := await _capture("opening-ambient-control")
	for light: OmniLight3D in lights: light.show()
	shell.view.place_facing(_scope,{"version":1,"yaw":original.x,"pitch":original.y})
	_check_contrast(lit,ambient)

func _check_contrast(lit: Image, ambient: Image) -> void:
	if lit.is_empty() or ambient.is_empty(): return
	var changed := 0
	var readable := 0
	var total := 0
	for x in range(0,lit.get_width(),4):
		for y in range(0,lit.get_height(),4):
			var floor_luma := ambient.get_pixel(x,y).get_luminance()
			if lit.get_pixel(x,y).get_luminance() > floor_luma+0.04: changed += 1
			if floor_luma > 0.04: readable += 1
			total += 1
	check("fixed light increases luminance across part of the same view",true,float(changed)/total > 0.05)
	check("ambient floor leaves readable geometry",true,float(readable)/total > 0.2)
	observations.contrast = {"brighter_fraction":float(changed)/total,"readable_ambient_fraction":float(readable)/total}
