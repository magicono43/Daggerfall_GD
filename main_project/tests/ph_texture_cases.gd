extends "res://tests/ph_geometry_cases.gd"
## Focused real-composition appearance course; no pose/door writes or gameplay RNG.
const TextureObservation = preload("res://scripts/data/actor_input_formats.gd")
func result() -> Dictionary:
	var r := super.result(); r.fixture = "ph-textures-v1"; return r

func texture_checks(label: String) -> void:
	var a: Node = shell.dungeon_assembly
	var expected: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/ph_texture_observation.json"))
	check(label+" exterior mapping ID is not the texture seed",50049,int(expected.exterior_location_id))
	check(label+" embedded dungeon header supplies texture seed",50050,int(expected.dungeon_seed))
	check(label+" location-derived dungeon slots",true,TextureObservation.equal_input(expected.slots,a._committed.palette.slots))
	check(label+" climate banner mapping",374,int(a._committed.palette.material_slots["74"]))
	check(label+" story palette remains fixed",true,a._committed.palette.fixed)
	check(label+" five unchanged placements",5,a._committed.occurrences.size())
	check(label+" source models retained",365,a.measurements.geometry_instances)
	check(label+" ordinary source doors retained",58,a._committed.door_bindings.size())
	var mappings: Dictionary = expected.slots.duplicate(); mappings.merge(expected.additional_slots,true)
	var receipts: Dictionary = a._committed.material_assets
	var seen := {}; var checked := 0; var wrong := []; var sizes := []
	for visual: MeshInstance3D in a._live.find_children("*","MeshInstance3D",true,false):
		if not visual.has_meta("world_palette"): continue
		var palette: Dictionary = visual.get_meta("world_palette")
		for index in palette.keys.size():
			var key: String = palette.keys[index]
			var token := str(palette.image.get_instance_id())+"/"+key
			if seen.has(token): continue
			seen[token] = true; checked += 1
			var archive: String = key.get_slice("/",0)
			var effective := str(int(mappings.get(archive,int(archive))))+"/"+key.get_slice("/",1)
			var region: Vector4 = palette.regions[index]
			var pixels: Image = palette.image.get_region(Rect2i(int(region.x),int(region.y),int(region.z),int(region.w)))
			if not receipts.has(effective) or TextureObservation.sha256(pixels.get_data()) != receipts[effective].rgba_sha256: wrong.append({"source":key,"effective":effective})
			if not receipts.has(key) or palette.source_sizes[index] != Vector2(receipts[key].size[0],receipts[key].size[1]): sizes.append(key)
	check(label+" actual model atlas bindings checked",true,checked >= 81)
	check(label+" actual atlas pixels use resolved archives",[],wrong)
	check(label+" original UV dimensions retained",[],sizes)
	check(label+" texture selection draws no gameplay RNG",0,core.randomness.snapshot().sources.combat.logical_count)
	observations[label] = {"palette":a._committed.palette.duplicate(true),"bindings_checked":checked,"materials":receipts.duplicate(true),"geometry_version":a._committed.geometry_version,"context_version":a._committed.context_version,"measurements":a.measurements.duplicate(true)}

func texture_review() -> void:
	select_control("Explore Privateer's Hold"); await wait_entry(); await frames(6)
	check("ordinary texture review entry",true,core.snapshot().ready)
	if not core.snapshot().ready: return
	texture_checks("opening")
	await labelled_capture("textures-opening","Privateer's Hold — source-seeded dungeon textures")
	shell.pause(); await save_checks()
	await return_title()
	for route: String in ["Upper central hall","Physical lock — review landing"]:
		select_control("Survey: "+route); await wait_entry(); await frames(6)
		check("actual texture survey ready "+route,true,core.snapshot().ready)
		if not core.snapshot().ready: return
		texture_checks(route)
		if route.begins_with("Physical"):
			var door: Dictionary = shell.dungeon_assembly.mechanism_owner()._states["placement-00001/record-00284"]
			var d: Vector3 = (door.node.global_transform*door.centre-shell.view.combat_aim(core.snapshot().session).origin).normalized()
			shell.view.place_facing(core.snapshot().session,{"version":1,"yaw":rad_to_deg(atan2(d.x,-d.z)),"pitch":-rad_to_deg(asin(d.y))})
			key(KEY_3,true); await frames(1); key(KEY_3,false); await frames(2)
			for pressed in [true,false]:
				var input := InputEventMouseButton.new(); input.button_index = MOUSE_BUTTON_LEFT; input.pressed = pressed; input.position = host.get_viewport().get_visible_rect().get_center(); host.get_viewport().push_input(input); await frames(1)
			check("stock Info still reaches actual physical door","handled",core.interactions.last_result.kind)
			check("Info keeps physical source lock",2,door.lock)
		await labelled_capture("textures-"+("hall" if route.begins_with("Upper") else "door"),route+" — source-seeded materials")
		await return_title()

func restored_boundary_checks(_expected: Dictionary) -> void:
	texture_checks("native-restored")
