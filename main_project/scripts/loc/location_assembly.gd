extends "res://scripts/loc/dungeon_assembly.gd"
## RMB and dungeon assembly share one transactional LOC owner. No MOVE pose.
const RMB_SIDE = 4096
const PROFILE = "rmb-assembly-metres-v1"
const GROUND_UV_PROFILE = "rmb-ground-top-left-uv-v1"
const Routes = preload("res://scripts/world/arrival_routes.gd")
const Traversal = preload("res://scripts/loc/dungeon_traversal.gd")
var _directories := {}
# Only private child assemblers borrow a qualified host floor.
var _floor_host: WeakRef
const Streets = preload("res://scripts/data/settlement_inputs.gd")
var street := {}
var street_tiles := PackedByteArray() # Assigned only to a private, single-placement worker.
var shared_street := {}
const StreetPreparation = preload("res://scripts/loc/street_preparation.gd")
var street_thread: RefCounted

## The terrain patch carries only the current decorative view until its
## occurrence replaces it. No geometry, door, actor or gameplay bindings.
func patch_scenery(site: String, placement: String, version: String, season: String) -> Node3D:
	if presentation==null or not layouts.has_method("street_scenery"): return null
	var layer: Dictionary = layouts.street_scenery(registry,variants,site,placement,version)
	if layer.is_empty(): return null
	var items := Traversal.seasonal_plants(layer.identity,record_key(placement,"@ground"),layer.archive,layer.bytes)
	if items.is_empty(): return null
	var art := preload("res://scripts/av/exterior_view.gd").new()
	if not art.configure(presentation,core.gates,site,season).ok: return null
	var root := Node3D.new()
	root.transform = _rmb_placement(layer.placement)
	if not art.nature(root,items).ok:
		root.free()
		return null
	root.set_meta("exterior_art",art)
	return root

func street_preparation() -> RefCounted:
	if not _supports_model_reuse() or layouts.get_script()!=preload("res://scripts/data/m2_layout_inputs.gd"): return null
	if street_thread == null: street_thread = StreetPreparation.new()
	return street_thread if street_thread.start() else null

func _exit_tree() -> void:
	if street_thread != null:
		street_thread.shutdown()
		street_thread = null

func dispose() -> void:
	_exit_tree()
	super.dispose()

func _layout_input(request: Dictionary) -> Dictionary:
	var area: Dictionary = request.get("area",{})
	var generated: bool = area.get("kind") == "interior" and request.get("preparation") in ["world-arrival-v1","native-local"] and layouts.has_method("point_query")
	if generated or street.get("automatic",false):
		if request.content_ticket != registry.content_ticket() or (not street.is_empty() and request.layout != street.layout): return _result("stale")
		var placement: String = area.placement if generated else street.placement
		var input: Dictionary = registry.point_query("layout.inputs",{"op":"street-input","site":request.layout,"placement":placement,"interior":area.instance if generated else ""})
		if generated and input.get("kind") == "not_classic": return super._layout_input(request)
		if not input.ok or not generated: return input
		var doors: Dictionary = input.data.location_assembly.doorways
		doors.interiors = doors.interiors.filter(func(item: Dictionary): return item.id == area.instance)
		var ids := {}
		for link: Dictionary in doors.links:
			if link.get("interior") == area.instance: ids[link.id] = true
		doors.links = doors.links.filter(func(link: Dictionary): return ids.has(link.get("entry_alias_of",link.id)))
		if doors.interiors.size() != 1: return _result("missing","Required placed room absent.")
		return input
	if street.is_empty(): return super._layout_input(request)
	if request.layout != street.layout or request.content_ticket != registry.content_ticket(): return _result("stale")
	if shared_street.has("input"): return shared_street.input.duplicate(true)
	var read := super._layout_input(request)
	if not read.ok: return read
	var grid: Dictionary = read.data.get("location_assembly",{}).get("streets",{})
	if grid.is_empty(): return _result("missing","Street assembly absent.")
	var problem := Streets.check_grid(grid,read.data.placements)
	if not problem.is_empty(): return _result("incompatible_binding",problem)
	shared_street.input = read.duplicate(true)
	return read

func prepare_occurrence(owner: RefCounted, ticket: Dictionary) -> Node:
	if owner == null or core == null or (owner != core.world.residency and not core.world.crossing.owns_residency(owner)): return null
	if not owner.owns_area(self,ticket): return null
	var unit: Node = get_script().new()
	unit._floor_host = weakref(self)
	unit.core = core
	unit.layouts = layouts
	unit.registry = registry
	unit.geography = geography
	unit.variants = variants
	unit.presentation = presentation
	return unit

func _has_arrivals(input: Dictionary, request: Dictionary) -> bool:
	if not request.has("area"): return super._has_arrivals(input,request)
	if input.data.get("location_assembly",{}).has("doorways"): return true
	return request.area is Dictionary and request.area.get("kind") == "exterior" and not Routes.new(registry).for_layout(request.layout,"exterior").is_empty()

func _request_extra(request: Dictionary) -> int:
	return int(request.has("area"))

func _select_placements(input: Dictionary, request: Dictionary) -> Dictionary:
	if not request.has("area"): return super._select_placements(input,request)
	var area: Variant = request.area
	if not area is Dictionary or area.get("kind") not in ["exterior","interior"]: return _result("invalid","Explicit exterior or scoped interior area required.")
	if area.kind == "exterior" and area.size() != 1: return _result("invalid","Exterior area has only kind.")
	if area.kind == "interior":
		var occupied: bool = request.preparation in ["world-arrival-v1","native-local"]
		if occupied and (not Streets.Geo.valid_ref(area.get("site")) or not Streets.Geo.valid_ref(area.get("host"))): return _result("invalid","Occupied interior requires an actual settlement and street host.")
		if area.size() != (6 if occupied else 4): return _result("invalid","Interior requires placement, building and independent instance identity.")
		for field in ["placement","building","instance"]:
			if not preload("res://scripts/mod/package_library.gd").valid_id(area.get(field)): return _result("invalid","Stable scoped interior identity required.")
	var selected: Array = input.data.placements.filter(func(p: Dictionary): return p.context == "exterior" or (p.context == "interior" and area.kind == "interior"))
	if area.kind == "interior": selected = selected.filter(func(p: Dictionary): return p.id == area.placement)
	if not street.is_empty(): selected = selected.filter(func(p: Dictionary): return p.id == street.placement)
	if selected.is_empty(): return _result("missing","Requested RMB placement is absent; no substitute destination.")
	if not input.data.has("location_assembly"): return _result("unsupported","Required RMB assembly profile unavailable.")
	# Dungeon context/arrival declarations never qualify an exterior/interior.
	input.data.erase("context")
	input.data.erase("arrivals")
	return {"ok":true,"placements":selected,"assembly":{"schema":"dungeon-assembly-declarations-v1","connections":[],"door_relationships":[],"required_bindings":input.data.location_assembly.required_bindings.duplicate(true)}}

func _rmb() -> bool:
	return not _stage.is_empty() and _stage.ticket.request.has("area")

## Called only by a single-placement WORLD worker, after variant
## selection and before step. The block is private to this preparation.
func install_prepared_street(prepared: Dictionary) -> bool:
	if _stage.variant.has("layout_inputs") or not _stage.variant.get("blocks",{}).is_empty(): return true
	var p: Dictionary = _stage.placements[0]
	if p.id!=prepared.placement.id or p.block!=prepared.placement.block or prepared.block.content_context!=_stage.input.content_context:
		return false
	_stage.blocks[p.block] = prepared.block
	_stage.block_versions[p.block] = _block_version(p.block,prepared.block.definition)
	_stage.street_models = prepared.models
	_stage.street_ground = prepared.ground
	return true

func _stage_block(block: Dictionary, p: Dictionary) -> Dictionary:
	if not _rmb(): return super._stage_block(block,p)
	if block.definition.format != "RMB": return _result("unsupported","RMB area requires RMB inputs.")
	var area: Dictionary = _stage.ticket.request.area
	if area.kind == "interior" and not block.definition.building_inputs.has(area.building): return _result("missing","Required interior building absent.")
	if not _stage.has("location_doors"):
		_stage.location_doors = {}
		_stage.location_action_doors = {}
		_stage.location_buildings = {}
		_stage.location_markers = {}
		_stage.palette = {"material_slots":{}}
		var assembly: Dictionary = _stage.input.data.location_assembly
		var grid: Dictionary = assembly.get("streets",{})
		var shipped: bool = str(_stage.input.winner.provider).begins_with("@shipped/") and _stage.ticket.request.layout in ["packs/ph#exterior","packs/classic#place-04328"]
		if area.kind == "exterior" and presentation != null and core != null and assembly.get("seasonal_art",shipped or _stage.input.get("derived_art",false)):
			var request: Dictionary = _stage.ticket.request
			var date: Dictionary
			if request.preparation == "fresh-exterior-v1":
				date = core.calendar.opening_context(request.core_ticket,registry,request.content_ticket)
			else:
				date = core.calendar.query()
			if not date.ok: return date
			var art := preload("res://scripts/av/exterior_view.gd").new()
			var selected := art.configure(presentation,core.gates,_stage.input.data.location,date.calendar.season)
			if not selected.ok: return selected
			_stage.root.set_meta("exterior_art",art)
			_stage.exterior_art = art
			_stage.materials.exterior = art
		if not grid.is_empty():
			var problem := Streets.check_grid(grid,_stage.input.data.placements)
			if not problem.is_empty(): return _result("incompatible_binding",problem)
			_stage.materials.automatic = _stage.input.get("automatic",false)
			_stage.model_guards = {}
			for guard: Dictionary in grid.models:
				if guard.placement == p.id: _stage.model_guards[guard.record] = guard
			_stage.palette.material_slots = grid.climate
			if area.kind == "interior":
				if area.has("site"): _stage.fixture_shapes = {}
				if _stage.input.data.location_assembly.get("actor_environment",{}).get("water") != "dry": return _result("unsupported","Dry interior environment required.")
				_stage.environment = preload("res://scripts/loc/dungeon_environment.gd").new()
				return _stage.environment.prepare({"areas":[],"water":[]})
			if not street.is_empty():
				_stage.street = street
				_stage.materials.share_images(shared_street)
	return {"ok":true}

func _placement_pose(p: Dictionary) -> Transform3D:
	if not _rmb(): return super._placement_pose(p)
	# An exterior occurrence locates the building in the settlement, never its
	# interior. Authored interior occurrences instead place pieces in that space.
	if _stage.ticket.request.area.kind == "interior" and p.context == "exterior": return Transform3D.IDENTITY
	if p.has("transform"): return Frame.pose(p.transform)
	return Transform3D(Basis.IDENTITY,Frame.point([int(p.grid[0])*RMB_SIDE,0,int(p.grid[1])*RMB_SIDE]))

static func building_pose(building: Dictionary, classic_source: bool) -> Transform3D:
	var pose: Dictionary = building.transform.duplicate(true)
	if classic_source: pose.position[2] = RMB_SIDE-int(pose.position[2])
	return Frame.pose(pose)

func _records(block: Dictionary, p: Dictionary) -> Array:
	if not _rmb(): return super._records(block,p)
	var area: Dictionary = _stage.ticket.request.area
	if _stage.has("street_records"): return _stage.street_records
	var records: Array = block.definition.records.filter(func(r: Dictionary): return r.get("record_context","exterior") == area.kind and (area.kind == "exterior" or r.get("building_id","") == area.building))
	if _stage.has("street"):
		# A street worker owns exactly one exterior placement.
		_stage.street_records = records
	if area.kind == "interior" and _stage.input.get("automatic",false):
		for i in records.size():
			if records[i].type == "door":
				# DFU AddActionDoors instantiates ordinary, initially unlocked
				# leaves. Preserve the raw RMB rotation and record independently.
				records[i] = records[i].merged({"door_metadata":{"candidate":true},"trigger_starting_lock":0})
	return records

func _record_pose(record: Dictionary, block: Dictionary, p: Dictionary, resource: Dictionary = {}) -> Transform3D:
	if not _rmb(): return super._record_pose(record,block,p,resource)
	return _rmb_record_pose(record,block,_stage.ticket.request.area,resource)

static func _rmb_record_pose(record: Dictionary, block: Dictionary, area: Dictionary, resource: Dictionary = {}) -> Transform3D:
	var result := Frame.pose(record.transform)
	if area.kind == "exterior" and block.definition.get("mode") != "authored" and not record.has("building_id"):
		# RMBLayout.AddProps uses a different block-local origin from building
		# models. The -4 source-unit prop offset is a documented DFU baseline.
		result.origin += Vector3(0,-4*Frame.CLASSIC_METRES,-RMB_SIDE*Frame.CLASSIC_METRES)
	if area.kind == "exterior" and record.has("building_id"):
		var parent := building_pose(block.definition.building_inputs[record.building_id],block.definition.get("mode") != "authored")
		if block.definition.get("mode") != "authored" and record.type in ["flat","person"]:
			# Source exterior flat coordinates already encode their orientation;
			# RMBLayout.AddBlockFlats adds the parent translation without yaw.
			result.origin += parent.origin
		else: result = parent * result
	# DFU Interior.AddModels: type-3 props use encoded positive Y, bottom aligned.
	if area.kind == "interior" and block.definition.get("mode") != "authored" and record.type == "model" and record.get("object_type",0) == 3 and (resource.has("value") or resource.has("street_doors")):
		var source: Dictionary = resource.street_doors if resource.has("street_doors") else resource.value.projection()
		var bottom := INF
		for point: Array in source.points_source: bottom = minf(bottom,Frame.model_point(point).y)
		result.origin.y = float(record.transform.position[1])*Frame.CLASSIC_METRES-bottom
	return result

func _geometry_record(record: Dictionary) -> bool:
	return record.type in ["model","door"] if _rmb() else super._geometry_record(record)

func _binding_identity(p: Dictionary, record: Dictionary) -> Dictionary:
	var identity := super._binding_identity(p,record)
	if _rmb():
		identity.building = record.get("building_id","")
		identity.interior = _stage.ticket.request.area.get("instance","")
	return identity

func _after_record(binding: Dictionary, resource: Dictionary, p: Dictionary) -> Dictionary:
	if not _rmb(): return super._after_record(binding,resource,p)
	var r: Dictionary = binding.record
	binding.area = _stage.ticket.request.area.duplicate(true)
	binding.composition_profile = PROFILE
	binding.building = r.get("building_id","")
	if r.type == "door":
		_stage.location_action_doors[record_key(p.id,r.id)] = {"identity":binding.identity.duplicate(true),"record":r.duplicate(true),"transform":binding.transform,"gameplay_owner_ready":false}
		if r.get("door_metadata",{}).get("candidate",false): return {"ok":true}
	if not resource.has("value") and not resource.has("street_doors"): return {"ok":true} # Replacement needs explicit qualified regions.
	var source := _door_model(resource)
	for plane: Dictionary in source.planes:
		if not StreetPreparation.is_door_plane(plane): continue
		var id := "%s/%s/plane-%d" % [p.id,r.id,plane.source_plane]
		var triangles := PackedVector3Array()
		for at: int in plane.triangles:
			triangles.append(binding.transform * Frame.model_point(source.points_source[plane.point_indices[at]]))
		_stage.location_doors[id] = {"id":id,"identity":{"layout":_stage.input.identity.duplicate(true),"placement":p.id,"building":binding.building,"record":r.id,"plane":int(plane.source_plane),"interior":_stage.ticket.request.area.get("instance","")},"triangles":triangles,"normal":(binding.transform.basis*Frame.normal(plane.normal_source)).normalized(),"binding_ready":false,"destination_ready":false,"provenance":{"model":source.provenance.duplicate(true),"plane":plane.position,"classification":"dfu-static-door-texture-v1"}}
	return {"ok":true}

func _after_block(block: Dictionary, p: Dictionary, placed: Node3D) -> Dictionary:
	if not _rmb(): return super._after_block(block,p,placed)
	if _stage.has("street_nature"):
		return Traversal.nature(self,_stage,_stage.street_nature,placed,record_key(p.id,"@ground"))
	if _stage.has("street_flats"): return _ground(block,p,placed)
	if _stage.has("flat_progress"): return _street_flats(block,p,placed,_stage.ticket.request.area)
	var area: Dictionary = _stage.ticket.request.area
	for building: Dictionary in block.definition.building_inputs.values():
		if area.kind == "interior" and building.id != area.building: continue
		var key := record_key(p.id,building.id)
		_stage.location_buildings[key] = {"id":key,"identity":{"location":_stage.input.data.location,"layout":_stage.input.identity.duplicate(true),"placement":p.id,"building":building.id},"template":{"block":block.identity.duplicate(true),"building":building.id},"metadata":building.metadata.duplicate(true),"transform":placed.transform*building_pose(building,block.definition.get("mode") != "authored"),"interior_instance":area.get("instance",""),"service_binding_ready":false,"provenance":{"definition":block.identity.duplicate(true),"winner":block.winner.duplicate(true),"contributors":block.contributors.duplicate(true)}}
		_stage.location_buildings[key].exterior_parent_transform = _stage.location_buildings[key].transform
		if area.kind == "interior": _stage.location_buildings[key].transform = placed.transform
	for r: Dictionary in _records(block,p):
		if not r.get("marker_purpose","").is_empty() or r.has("marker_roles"):
			var key := record_key(p.id,r.id)
			_stage.location_markers[key] = {"identity":_stage.bindings[key].identity.duplicate(true),"interior":area.get("instance",""),"building":r.get("building_id",""),"roles":_marker_roles(r,area.kind),"transform":_stage.bindings[key].transform,"binding_ready":false,"record":r.duplicate(true)}
	if _stage.input.data.location_assembly.has("streets"):
		if not street.is_empty(): return _street_flats(block,p,placed,area)
		var props := _placed_flats(block,p,placed,area)
		if not props.ok: return props
	if area.kind == "interior":
		if not _records(block,p).any(func(r: Dictionary): return r.type == "model"): return _result("missing","Interior has no required models.")
		return {"ok":true}
	if _floor_host != null and street.is_empty(): return {"ok":true}
	return _ground(block,p,placed)

func _street_flats(block: Dictionary, p: Dictionary, placed: Node3D, area: Dictionary) -> Dictionary:
	var result := _placed_flats(block,p,placed,area)
	if not result.ok or result.has("pending"): return result
	_stage.street_flats = true
	return {"ok":true,"pending":true}

## Stationary placed people are scoped to their actual room. Require the
## authored identity, body and image together. No service, dialogue or AI
## eligibility is inferred from a classic faction number.
func _placed_flats(block: Dictionary, p: Dictionary, placed: Node3D, area: Dictionary) -> Dictionary:
	var grid: Dictionary = _stage.input.data.location_assembly.streets
	var progress: Dictionary = _stage.get("flat_progress",{"next":0,"people":{}})
	var people: Dictionary = progress.people
	if progress.next==0:
		for person: Dictionary in grid.people:
			if person.interior == area.get("instance",""): people[person.record] = person
		_stage.occupants = {}
	var sources := {}
	var props := {}
	var records := _records(block,p)
	var started := Time.get_ticks_usec()
	for i in range(progress.next,records.size()):
		if not street.is_empty() and i>progress.next and Time.get_ticks_usec()>=_stage.get("street_deadline",started+3000):
			progress.next = i
			_stage.flat_progress = progress
			return {"ok":true,"pending":true}
		var r: Dictionary = records[i]
		if r.type=="model" and area.has("site") and (r.get("object_type")==3 or block.definition.get("mode")=="authored"):
			props[r.id] = r
		if r.type not in ["flat","person"]: continue
		var t: Dictionary = r.get("texture",{})
		var actor: bool = r.type == "person"
		if not actor and not t.is_empty():
			if _stage.has("exterior_art") and t.archive >= 500 and t.archive <= 511: continue
			if area.kind=="exterior" and t.archive==210 and core!=null:
				var lamp := OmniLight3D.new()
				lamp.position = _record_pose(r,block,p).origin+Vector3.UP*1.6
				lamp.light_color = Color("ffbf77")
				lamp.light_energy = 2.0
				lamp.omni_range = 7.0
				lamp.distance_fade_enabled = true
				lamp.distance_fade_begin = 45.0
				lamp.distance_fade_length = 6.5
				lamp.visible = core.climate.view.get("city_lights",false)
				core.climate.lamps_changed.connect(lamp.set_visible)
				placed.add_child(lamp)
			if t.archive == 199:
				if t.record in [15,16,19]: return _result("provider_pending","Required encounter or treasure marker "+r.id)
				continue
			var selector: Dictionary = registry.point_query("av.world-presentation",{"archive":t.archive,"record":t.record})
			if not selector.ok: return selector
			if not selector.profile.is_empty(): continue # Already bound by _prepare_scenery.
		elif actor:
			var expected: Variant = people.get(r.id,{}).get("texture")
			var actual: Variant = r.resource if r.has("resource") else [t.archive,t.record]
			if not people.has(r.id) or people[r.id].faction!=r.faction_id or not Streets.N.equal_input(expected,actual):
				return _result("provider_pending","Required placed person changed at "+p.id+"/"+r.id)
			if area.has("site"):
				sources[r.id] = r
				people.erase(r.id)
				continue
		var anchor := _record_pose(r,block,p).origin
		var pixels: Dictionary = _stage.materials.exported_image(r.resource) if r.has("resource") else _stage.materials.image(t.archive,t.record,0)
		if not pixels.ok: return _result("required_asset_failed","Missing flat %s at %s/%s: %s" % [t,p.id,r.id,pixels.get("reason","")])
		Traversal.static_flat(placed,pixels,anchor)
		if not actor: continue
		if _stage.body_nodes.size() >= _stage.body_limit: return _result("physics_capacity","No occupant body available.")
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var capsule := CapsuleShape3D.new()
		capsule.radius = 0.3
		capsule.height = 1.8
		shape.shape = capsule
		shape.position = anchor+Vector3.UP*0.9
		var key := record_key(p.id,r.id)
		shape.set_meta("scoped_record",key)
		body.add_child(shape)
		placed.add_child(body)
		_stage.body_nodes[body.get_instance_id()] = body
		_stage.occupants[key] = {"identity":_stage.bindings[key].identity,"faction":r.faction_id,"services":false}
		people.erase(r.id)
	if not people.is_empty(): return _result("missing","Missing required occupant "+str(people.keys()))
	if area.has("site"):
		var room := preload("res://scripts/loc/room_population.gd").new()
		_stage.map_runtime.people = room
		return room.prepare(self,_stage,area,sources,props)
	return {"ok":true}

static func _marker_roles(record: Dictionary, context: String) -> Array:
	if record.has("marker_roles"): return record.marker_roles.duplicate()
	if record.get("texture",{}).get("archive",-1) == 199:
		var code := int(record.texture.record)
		if context == "interior":
			if code == 4: return ["rest"]
			if code == 8: return ["entry"]
		elif code == 8: return ["exterior-arrival"]
	return [record.get("marker_purpose","editor-other")]

func _ground(block: Dictionary, p: Dictionary, placed: Node3D) -> Dictionary:
	var ground: Dictionary = block.definition.get("ground",block.definition.get("structure",{}).get("ground",{}))
	var raw: PackedByteArray = ground.tiles if ground.get("tiles") is PackedByteArray else str(ground.get("tiles","")).hex_decode()
	if raw.size() != 256: return _result("missing","Required complete RMB ground tiles absent.")
	if _stage.body_nodes.size() >= _stage.body_limit: return _result("physics_capacity","Required ground exceeds Jolt body capacity.")
	if not _stage.has("ground_cache"): _stage.ground_cache = {}
	var archive: int = _stage.input.data.location_assembly.ground_archive
	var cache_key := Hash.digest([raw,archive])
	if not _stage.ground_cache.has(cache_key):
		var buffers: Dictionary = _stage.get("street_ground",{})
		if buffers.is_empty(): buffers = StreetPreparation.ground_arrays(raw)
		var groups: Dictionary = buffers.groups
		var probes: Array = buffers.probes
		var points: PackedVector3Array = buffers.points
		var mesh: ArrayMesh = _stage.street_mesh if _stage.has("street_mesh") else ArrayMesh.new()
		var keys: Array = groups.keys()
		keys.sort()
		var textures: Array = _stage.get("street_textures",[])
		var start := Time.get_ticks_usec()
		var textures_at_start := textures.size()
		for i in range(textures_at_start,keys.size()):
			if not street.is_empty() and i>textures_at_start and Time.get_ticks_usec()>=_stage.get("street_deadline",start+3000):
				_stage.street_mesh = mesh
				_stage.street_textures = textures
				_stage.street_ground = buffers
				return {"ok":true,"pending":true}
			var record: int = keys[i]
			var image: Dictionary = _stage.materials.image(archive,record)
			if not image.ok: return image
			if _stage.has("exterior_art"):
				image = _stage.exterior_art.pixels(_stage.exterior_art.selection.ground,record)
				if not image.ok: return image
			textures.append(ImageTexture.create_from_image(image.image))
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = groups[record].vertices
			var normals := PackedVector3Array()
			normals.resize(groups[record].vertices.size())
			normals.fill(Vector3.UP)
			arrays[Mesh.ARRAY_NORMAL] = normals
			arrays[Mesh.ARRAY_TEX_UV] = groups[record].uv
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var shape: ConcavePolygonShape3D
		if street.is_empty():
			shape = ConcavePolygonShape3D.new()
			shape.backface_collision = true
			shape.set_faces(points)
		_stage.ground_cache[cache_key] = {"mesh":mesh,"shape":shape,"textures":textures,"records":keys,"probes":probes,"points":points}
	var cached: Dictionary = _stage.ground_cache[cache_key]
	for point: Vector3 in cached.points:
		if not Frame.bounded(placed.transform*point): return _result("unsupported_geometry","Required ground exceeds qualified local precision extent.")
	var visual := MeshInstance3D.new()
	visual.mesh = cached.mesh
	if _stage.has("exterior_art"): _stage.exterior_art.floors.append({"node":visual,"records":cached.records})
	for index in cached.textures.size():
		var material := StandardMaterial3D.new()
		material.albedo_texture = cached.textures[index]
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		visual.set_surface_override_material(index,material)
	if presentation != null:
		var applied: Dictionary = presentation.bind_root(visual,_presentation_context(),not street.is_empty())
		if not applied.ok:
			Geometry.release(visual)
			return applied
	placed.add_child(visual)
	if not street.is_empty():
		street_tiles = raw
		# WORLD owns the entire fitted collision bed.
		if presentation != null and _stage.input.data.location_assembly.has("nature_archive"):
			_stage.street_nature = ground
			return {"ok":true,"pending":true}
		return {"ok":true}
	var body := StaticBody3D.new()
	placed.add_child(body)
	_stage.body_nodes[body.get_instance_id()] = body
	var collision := CollisionShape3D.new()
	collision.shape = cached.shape
	var key := record_key(p.id,"@ground")
	body.set_meta("rmb_floor",true)
	collision.set_meta("scoped_record",key)
	body.add_child(collision)
	_stage.bindings[key] = {"identity":{"layout":_stage.input.identity.duplicate(true),"placement":p.id,"record":"@ground"},"record":{"type":"ground","source":ground.duplicate(true)},"transform":placed.transform,"probes":cached.probes.duplicate(true),"provenance":{"profile":PROFILE,"uv_profile":GROUND_UV_PROFILE,"ground_archive":archive},"attack_handling":"static-impact"}
	_stage.triangles += 512
	if presentation != null and _stage.input.data.location_assembly.has("nature_archive"):
		return Traversal.nature(self,_stage,ground,placed,key)
	return {"ok":true}

func _doors() -> Dictionary:
	# Static regions are selected against actual hit triangles. Ambiguity is a
	# checked no-action result, never enumeration-order selection.
	var request: Dictionary = _stage.ticket.request
	var side: String = request.get("area",{}).get("kind","dungeon")
	if side != "interior":
		var routes := Routes.new(registry).for_layout(request.layout,side)
		if side == "dungeon" and _stage.input.data.has("classic_dungeon"):
			# Alternative exterior gates can share one interior aperture.
			var chosen: String = request.get("arrival",{}).get("doorway","")
			routes = routes.filter(func(r: Dictionary): return r.doorway == chosen)
			if routes.size() != 1: return _result("missing_route","Exact originating dungeon gate required.")
		if not routes.is_empty():
			var traversal := Traversal.prepare(self,_stage,routes,side)
			if not traversal.ok: return traversal
		elif side == "exterior" and _floor_host == null:
			var frames := Routes.new(registry).anchors(request.layout,side)
			if not frames.is_empty():
				var bounded := Traversal._bound_exterior(_stage,frames[0].extent)
				if not bounded.ok: return bounded
				_stage.exterior_frame = frames[0].coverage
	if not _rmb(): return super._doors()
	var started := Time.get_ticks_usec()
	var prepared := _prepare_doorways()
	if prepared.ok and not street.is_empty():
		for item: Dictionary in street.buildings:
			if item.placement != street.placement: continue
			if _stage.input.has("building_metadata"):
				var m: Dictionary = _stage.input.building_metadata.get(item.building,{})
				if m.is_empty() or m.building_type != item.access.type or m.quality != item.access.quality or m.name_seed != item.access.name_seed or m.faction_id != item.access.faction: return _result("incompatible_binding","Changed building "+item.building)
				_stage.location_buildings[record_key(item.placement,item.building)].metadata = m.duplicate(true)
				continue
			var source := {}
			for p: Dictionary in _stage.input.data.location_assembly.streets.blocks:
				var decoded: Dictionary
				if p.id == item.placement or _stage.variant.get("blocks",{}).has(p.id):
					decoded = _link_block(p)
				else:
					if not shared_street.has("headers"): shared_street.headers = {}
					if not shared_street.headers.has(p.block):
						var read: Dictionary = layouts.street_headers(registry,p)
						if not read.ok: return read
						shared_street.headers[p.block] = read
					decoded = shared_street.headers[p.block]
				if not decoded.ok: return decoded
				source[p.block] = decoded
				if p.id == item.placement: break
			var meta := Streets.metadata(_stage.input.data,source,item)
			var a: Dictionary = item.access
			if meta.is_empty() or meta.building_type != a.type or meta.quality != a.quality or meta.name_seed != a.name_seed or meta.faction_id != a.faction:
				return _result("incompatible_binding","Building source mismatch at "+item.placement+"/"+item.building)
			_stage.location_buildings[record_key(item.placement,item.building)].metadata = meta.duplicate(true)
	if not prepared.ok: return prepared
	for rule: Dictionary in _stage.input.data.location_assembly.hit_rules:
		for id: String in rule.candidates:
			if not _hit_region_exists(id): return _result("missing","Declared hit selector region absent: "+id)
	if prepared.ok: _stage.doorway_prepare_usec = Time.get_ticks_usec()-started
	return prepared

func _hit_region_exists(id: String) -> bool:
	if _stage.location_doors.has(id): return true
	# A shared layout's selector can qualify an exterior while an interior is
	# staged. Validate the named source plane without instantiating that space.
	if not _stage.input.data.location_assembly.has("doorways"): return false
	var parts := id.split("/")
	if parts.size() != 3 or not parts[2].begins_with("plane-") or not parts[2].trim_prefix("plane-").is_valid_int(): return false
	var placements := {}
	for p: Dictionary in _stage.input.data.placements: placements[p.id] = p
	if not placements.has(parts[0]): return false
	var p: Dictionary = placements[parts[0]]
	var block := _link_block(p)
	if not block.ok: return false
	var records: Array = block.definition.records.filter(func(r: Dictionary): return r.id == parts[1])
	if records.size() != 1 or records[0].type != "model": return false
	var r: Dictionary = records[0]
	var resource := _link_resource(r,block)
	if not resource.get("ok",false) or not (resource.has("value") or resource.has("street_doors")): return false
	var published: Dictionary = layouts.lookup(registry,p.block)
	if not published.ok: return false
	var payload: String = published.record.value.get("input",{}).get("payload_sha256","") if published.record.value.data.mode == "classic-source" else ""
	var guard := {"payload_sha256":payload,"transform":r.transform,"model_sha256":_door_model(resource).provenance.sha256}
	return _link_door({"placement":p.id,"record":r.id,"plane":int(parts[2].trim_prefix("plane-")),"guard":guard},r.get("building_id",""),r.get("record_context","exterior"),placements).ok

func _bind_location_doors(candidate: Dictionary) -> void:
	candidate.doors = _stage.location_doors.duplicate(true)
	candidate.action_doors = _stage.location_action_doors.duplicate(true)
	candidate.pending_door_bindings = candidate.doors.keys()+candidate.action_doors.keys()
	for key: String in candidate.operating_door_bindings:
		if candidate.action_doors.has(key):
			candidate.action_doors[key].gameplay_owner_ready = true
			candidate.pending_door_bindings.erase(key)
	candidate.doorway_links = _stage.get("doorway_links",{}).duplicate(true)
	candidate.pending_static_door_bindings = candidate.doors.keys().filter(func(id: String): return candidate.bindings[record_key(candidate.doors[id].identity.placement,candidate.doors[id].identity.record)].record.type == "model")
	candidate.binding_ready = not candidate.doorway_links.is_empty() and (candidate.area.kind == "exterior" or candidate.doorway_links.values().any(func(link: Dictionary): return link.interior.id == candidate.area.instance and link.interior.placement == candidate.area.placement and link.interior.building == candidate.area.building))
	for link: Dictionary in candidate.doorway_links.values():
		if candidate.area.kind == "exterior" and link.get("return_only",false): continue
		if candidate.area.kind == "interior" and link.has("entry_alias_of"): continue
		if candidate.area.kind == "interior" and (candidate.area.instance != link.interior.id or candidate.area.placement != link.interior.placement or candidate.area.building != link.interior.building): continue
		var door_id: String = link.exterior.id if candidate.area.kind == "exterior" else link.exit.id
		if candidate.doors.has(door_id):
			candidate.doors[door_id].binding_ready = true
			candidate.doors[door_id].link = link.id
			candidate.pending_door_bindings.erase(door_id)
			candidate.pending_static_door_bindings.erase(door_id)
		if candidate.area.kind == "interior" and candidate.area.get("instance") == link.interior.id:
			var key: String = record_key(link.landing.marker.placement,link.landing.marker.record)
			if candidate.markers.has(key):
				candidate.markers[key].binding_ready = true
				if link.landing.additional_entry and not candidate.markers[key].roles.has("entry"): candidate.markers[key].roles.append("entry")
	if not street.is_empty():
		# Every unlinked static surface remains solid and explicitly unavailable.
		# Action doors and other required owners can never use this classification.
		candidate.unavailable_doors = candidate.pending_static_door_bindings.duplicate()
		# A portal can be structurally paired without owning a qualified visit.
		# Never activate an unrelated dungeon through the standing PH route.
		candidate.dungeon_portals = _stage.input.get("portals",[]).duplicate(true)
		candidate.binding_ready = candidate.action_doors.is_empty() and candidate.pending_action_bindings.is_empty()

func _candidate_extension(candidate: Dictionary) -> void:
	if not candidate.has("layout_version") and _stage.has("street_models"):
		_bind_location_doors(candidate)
		return
	if _stage.has("traversal"): candidate.traversal = _stage.traversal
	if not _rmb():
		super._candidate_extension(candidate)
		return
	candidate.actor_environment = _stage.input.data.location_assembly.get("actor_environment",{}).duplicate(true)
	candidate.schema = "location-assembly-v1"
	candidate.placement_policy = preload("res://scripts/data/placement_policy.gd").resolved(_stage.input.data.location_assembly.get("placement_policy",preload("res://scripts/data/placement_policy.gd").baseline()))
	candidate.area = _stage.ticket.request.area.duplicate(true)
	candidate.buildings = _stage.location_buildings.duplicate(true)
	candidate.markers = _stage.location_markers.duplicate(true)
	candidate.context_ready = true
	candidate.context_version = Hash.digest({"area":candidate.area,"layout":candidate.layout_version,"profile":PROFILE})
	candidate.binding_ready = false
	candidate.pending_providers = ["WORLD-terrain","WORLD-routes","MOVE-placement","entrance-exit-bindings","gameplay-owner-state"]
	_bind_location_doors(candidate)
	candidate.doorway_version = Hash.digest_plain(candidate.doorway_links) if _stage.has("street") else Hash.digest(candidate.doorway_links)
	candidate.doorway_prepare_usec = _stage.get("doorway_prepare_usec",0)
	candidate.declared_bindings_ready = not candidate.doorway_links.is_empty()
	if candidate.area.kind == "interior" and _stage.input.data.location_assembly.has("streets"):
		candidate.environment_version = Hash.digest([PROFILE,candidate.actor_environment])
		candidate.marker_ready = candidate.binding_ready
		candidate.marker_version = candidate.doorway_version
		candidate.binding_ready = candidate.binding_ready and candidate.pending_door_bindings.is_empty()
		candidate.occupants = _stage.get("occupants",{}).duplicate(true)
		if _stage.map_runtime.has("people"):
			_stage.map_runtime.people.project(candidate)
	elif street.is_empty():
		candidate.binding_ready = candidate.binding_ready and candidate.pending_static_door_bindings.is_empty()
	if candidate.binding_ready: candidate.pending_providers.erase("entrance-exit-bindings")
	candidate.geometry_version = Hash.digest([candidate.geometry_version,PROFILE,_stage.materials.asset_version()])
	if candidate.area.kind == "exterior":
		candidate.ground_uv_profile = GROUND_UV_PROFILE
		candidate.geometry_version = Hash.digest([candidate.geometry_version,GROUND_UV_PROFILE])
		if candidate.has("traversal") or _stage.has("exterior_frame"):
			candidate.environment_version = Hash.digest([Traversal.PROFILE,candidate.actor_environment])
			candidate.context_version = Hash.digest([candidate.context_version,candidate.environment_version])
		if candidate.has("traversal"):
			candidate.marker_ready = true
			candidate.marker_version = candidate.traversal.version
			for door: Dictionary in candidate.traversal.doors.values():
				candidate.doors[door.id].binding_ready = true
				candidate.doors[door.id].link = door.doorway
				candidate.pending_door_bindings.erase(door.id)
				candidate.pending_static_door_bindings.erase(door.id)
			candidate.binding_ready = candidate.pending_static_door_bindings.is_empty()
			candidate.declared_bindings_ready = true
			if candidate.binding_ready: candidate.pending_providers.erase("entrance-exit-bindings")
	candidate.hit_rules = _stage.input.data.location_assembly.hit_rules.duplicate(true)
	candidate.door_index = {}
	for key: String in candidate.bindings:
		var binding: Dictionary = candidate.bindings[key]
		if not binding.has("bounds"): continue
		var candidates: Array = []
		for id: String in candidate.doors:
			var door: Dictionary = candidate.doors[id]
			var bounds := AABB(door.triangles[0],Vector3.ZERO)
			for point: Vector3 in door.triangles: bounds = bounds.expand(point)
			if binding.bounds.grow(Frame.POSITION_TOLERANCE).intersects(bounds.grow(Frame.POSITION_TOLERANCE)): candidates.append(id)
		candidate.door_index[key] = candidates
	# A declared selector must refer to actual regions in this exact preparation.
	# Validation happens before publication through _doors().

func _link_failure(kind: String, link: Variant, target: Variant, reason: String) -> Dictionary:
	return _result(kind,"Doorway %s -> %s: %s" % [str(link),str(target),reason])

## The streamed unit already checked its immutable grid, edition and exact
## block bytes. Never serialize every other room twice just to identify this
## private mesh. Authored and variant records retain the full digest.
func _block_version(ref_: String, definition: Dictionary) -> String:
	if not street.is_empty() and _stage.variant.get("blocks",{}).is_empty():
		for block: Dictionary in _stage.input.data.location_assembly.streets.blocks:
			if block.block == ref_ and not block.payload.is_empty():
				return Hash.digest([street.version,ref_,block.payload,PROFILE])
	return super._block_version(ref_,definition)

## Preparation-only resource reuse. Point queries use the published narrow index.
func _link_block(p: Dictionary) -> Dictionary:
	if not _stage.blocks.has(p.block):
		_stage.blocks[p.block] = _stage.variant.blocks[p.id] if _stage.variant.get("blocks",{}).has(p.id) else layouts.decode_block(registry,p.block)
		if _stage.blocks[p.block].ok: _stage.block_versions[p.block] = _block_version(p.block,_stage.blocks[p.block].definition)
	return _stage.blocks[p.block]

func _link_record(p: Dictionary, building: String, record: String, context: String, guard: Dictionary) -> Dictionary:
	var block := _link_block(p)
	if not block.ok: return block
	# One lookup per endpoint. Keep duplicate matches so ambiguity still fails.
	if not _stage.has("link_records"): _stage.link_records = {}
	if not _stage.link_records.has(p.block):
		var index := {}
		for row: Dictionary in block.definition.records:
			if not index.has(row.id): index[row.id] = []
			index[row.id].append(row)
		_stage.link_records[p.block] = index
	var found: Array = _stage.link_records[p.block].get(record,[]).filter(func(r: Dictionary): return r.get("building_id","") == building and r.get("record_context","") == context)
	if found.size() != 1: return _result("missing","Required scoped record absent: "+record)
	var r: Dictionary = found[0]
	if not _stage.has("link_sources"): _stage.link_sources = {}
	if not _stage.link_sources.has(p.block):
		_stage.link_sources[p.block] = layouts.lookup(registry,p.block)
	var published: Dictionary = _stage.link_sources[p.block]
	if not published.ok: return published
	var payload: String = published.record.value.get("input",{}).get("payload_sha256","") if published.record.value.data.mode == "classic-source" else ""
	if payload != guard.payload_sha256 or not preload("res://scripts/data/actor_input_formats.gd").equal_input(r.transform,guard.transform): return _result("incompatible_binding","Effective source/record pose differs from its explicit guard: "+record)
	return {"ok":true,"record":r,"block":block}

func _link_resource(r: Dictionary, block: Dictionary) -> Dictionary:
	var key := Hash.digest(r.get("resource",{"model_id":r.get("model_id"),"door_model_index":r.get("door_model_index")}))
	if not _stage.cache.has(key):
		var request: Dictionary = r.duplicate(true)
		request.definition_identity = block.identity.duplicate(true)
		request.content_context = block.content_context.duplicate(true)
		var ready: Dictionary = _stage.get("street_models",{}).get(r.get("model_id"),{})
		var resource: Dictionary = ready.get("resource",{})
		if resource.is_empty():
			resource = layouts.street_model(request,_stage.model_guards[r.id]) if _stage.get("model_guards",{}).has(r.id) else layouts.classic_resource(request)
		if not resource.ok: return resource
		_stage.cache[key] = resource
		_stage.resource_decodes += 1
	return _stage.cache[key]

# Repeated instances and entry/exit links share the same checked model.
# Only the active preparation owns the detached projection.
func _door_model(resource: Dictionary) -> Dictionary:
	if resource.has("street_doors"): return resource.street_doors
	if not _stage.has("street"): return resource.value.projection()
	if not _stage.has("door_models"): _stage.door_models = {}
	if not _stage.door_models.has(resource.value):
		_stage.door_models[resource.value] = resource.value.projection()
	return _stage.door_models[resource.value]

func _link_door(endpoint: Dictionary, building: String, context: String, placements: Dictionary) -> Dictionary:
	if not placements.has(endpoint.placement): return _result("missing","Required placed doorway absent.")
	var p: Dictionary = placements[endpoint.placement]
	if context == "exterior" and p.context != "exterior": return _result("incompatible_binding","Exterior target is not an exterior occurrence.")
	var checked := _link_record(p,building,endpoint.record,context,endpoint.guard)
	if not checked.ok: return checked
	var r: Dictionary = checked.record
	if r.type != "model": return _result("incompatible_binding","Action doors cannot substitute for static traversal exits.")
	var resource := _link_resource(r,checked.block)
	if not resource.ok: return resource
	if not resource.has("value") and not resource.has("street_doors"): return _result("incompatible_binding","Replacement needs qualified static-door topology.")
	var model := _door_model(resource)
	if model.provenance.sha256 != endpoint.guard.model_sha256: return _result("incompatible_binding","Static-door model changed.")
	var planes: Array = model.planes.filter(func(plane: Dictionary): return int(plane.source_plane) == int(endpoint.plane))
	# Classic source planes are numbered consecutively. A compact worker
	# result omits non-door polygons, preserving the distinct refusal.
	if planes.is_empty() and model.has("plane_count") and int(endpoint.plane) >= 0 and int(endpoint.plane) < model.plane_count:
		return _result("incompatible_binding","Plane is not a source static doorway.")
	if planes.size() != 1: return _result("missing","Required original model plane absent.")
	var plane: Dictionary = planes[0]
	if not StreetPreparation.is_door_plane(plane): return _result("incompatible_binding","Plane is not a source static doorway.")
	var occurrence := Transform3D.IDENTITY if context == "interior" and p.context == "exterior" else _rmb_placement(p)
	var pose := occurrence * _rmb_record_pose(r,checked.block,{"kind":context},resource)
	var points := PackedVector3Array()
	for index: int in plane.point_indices: points.append(pose*Frame.model_point(model.points_source[index]))
	if points.size() < 3: return _result("incompatible_binding","Degenerate doorway.")
	var centre := Vector3.ZERO
	for point: Vector3 in points:
		if not Frame.bounded(point): return _result("unsupported_geometry","Doorway exceeds local precision extent.")
		centre += point
	centre /= points.size()
	return {"ok":true,"id":"%s/%s/plane-%d" % [p.id,r.id,endpoint.plane],"layout":_stage.input.identity.duplicate(true),"location":_stage.input.data.location,"placement":p.id,"record":r.id,"building":building,"plane":int(endpoint.plane),"position":centre,"normal":(pose.basis*Frame.normal(plane.normal_source)).normalized(),"points":points,"provenance":{"model":model.provenance.duplicate(true),"guard":endpoint.guard.duplicate(true)},"geometry_ready":false}

static func _rmb_placement(p: Dictionary) -> Transform3D:
	return Frame.pose(p.transform) if p.has("transform") else Transform3D(Basis.IDENTITY,Frame.point([int(p.grid[0])*RMB_SIDE,0,int(p.grid[1])*RMB_SIDE]))

func _generated_link(link: Dictionary, interior: Dictionary, template: Dictionary, exterior: Dictionary, exit: Dictionary) -> Dictionary:
	# Use the actual door normal and sill. The extent of the street and the
	# building's yaw never enter room space. MOVE still checks both landings.
	var facing := Vector3(exit.normal.x,0,exit.normal.z).normalized()
	var outward := Vector3(exterior.normal.x,0,exterior.normal.z).normalized()
	if facing.is_zero_approx() or outward.is_zero_approx():
		return _link_failure("unsupported_geometry",link.id,exit.id,"Vertical doorway normal.")
	var sole: Vector3 = exit.position+facing*0.9
	sole.y = INF
	for point: Vector3 in exit.points: sole.y = minf(sole.y,point.y)
	var outside: Vector3 = exterior.position+outward*0.9
	if not Frame.bounded(sole) or not Frame.bounded(outside):
		return _link_failure("unsupported_geometry",link.id,exit.id,"Doorway landing exceeds coordinate extent.")
	var marker := {"layout":_stage.input.identity.duplicate(true),"placement":interior.placement,
		"record":exit.record,"plane":exit.plane,"interior":interior.duplicate(true)}
	var landing := {"marker":marker,"position":sole,"forward":facing,"roles":["entry"],
		"additional_entry":false,"provenance":link.provenance.duplicate(true)}
	_stage.doorway_links[link.id] = {"id":link.id,"interior":interior.duplicate(true),"template":template.identity.duplicate(true),
		"interior_provenance":template.provenance.duplicate(true),"exterior":exterior,"exit":exit,"landing":landing,
		"outside_position":outside,"outside_forward":outward,"return_only":link.get("return_only",false),
		"provenance":link.provenance.duplicate(true)}
	return {"ok":true}

func _prepare_doorways() -> Dictionary:
	_stage.doorway_links = {}
	var definition: Dictionary = _stage.input.data.location_assembly.get("doorways",{})
	var crossing: bool = _stage.has("traversal") and _stage.ticket.request.get("arrival",{}).get("route","") in _stage.traversal.arrivals
	if not street.is_empty() and not definition.is_empty():
		definition = {"interiors":definition.interiors.filter(func(item: Dictionary): return item.placement == street.placement),
			"links":definition.links.filter(func(item: Dictionary): return item.exterior.placement == street.placement)}
	if definition.is_empty():
		return _result("missing_binding","Arrival requires explicit location doorway declarations.") if _stage.ticket.request.has("arrival") and not crossing else {"ok":true}
	var placements := {}
	for p: Dictionary in _stage.input.data.placements: placements[p.id] = p
	var interiors := {}
	var templates := {}
	for item: Dictionary in definition.interiors:
		if not placements.has(item.placement): return _link_failure("missing",item.id,item.placement,"Interior occurrence absent.")
		var block := _link_block(placements[item.placement])
		if not block.ok: return block
		var building: Dictionary = block.definition.get("building_inputs",{}).get(item.building,{})
		if building.is_empty() or not preload("res://scripts/data/actor_input_formats.gd").equal_input(building.transform,item.parent): return _link_failure("incompatible_binding",item.id,item.building,"Building/parent guard mismatch.")
		interiors[item.id] = {"id":item.id,"location":_stage.input.data.location,"layout":_stage.input.identity.duplicate(true),"placement":item.placement,"building":item.building}
		templates[item.id] = {"identity":{"block":block.identity.duplicate(true),"building":item.building},"provenance":item.provenance.duplicate(true)}
	for link: Dictionary in definition.links:
		if link.has("entry_alias_of"): continue
		var interior: Dictionary = interiors[link.interior]
		if link.exit.placement != interior.placement: return _link_failure("incompatible_binding",link.id,link.exit,"Exit leaves its declared interior occurrence.")
		var exterior := _link_door(link.exterior,interior.building,"exterior",placements)
		if not exterior.ok: return _link_failure(exterior.kind,link.id,link.exterior,exterior.reason)
		var exit := _link_door(link.exit,interior.building,"interior",placements)
		if not exit.ok: return _link_failure(exit.kind,link.id,link.exit,exit.reason)
		exit.interior = interior.duplicate(true)
		var p: Dictionary = placements[interior.placement]
		if link.landing.get("from_plane",false) and _stage.input.get("automatic",false):
			var built := _generated_link(link,interior,templates[interior.id],exterior,exit)
			if not built.ok: return built
			continue
		var marker := _link_record(p,interior.building,link.landing.record,"interior",link.landing.guard)
		if not marker.ok: return _link_failure(marker.kind,link.id,link.landing.record,marker.reason)
		var r: Dictionary = marker.record
		var roles := _marker_roles(r,"interior")
		if r.type != "flat" or r.get("texture",{}).get("archive") != link.landing.guard.texture.archive or r.get("texture",{}).get("record") != link.landing.guard.texture.record or (not roles.has("entry") and not (roles.has("rest") and link.landing.additional_entry)): return _link_failure("incompatible_binding",link.id,r.id,"Entry role/texture mismatch; rest promotion requires explicit evidence.")
		var occurrence := Transform3D.IDENTITY if p.context == "exterior" else _rmb_placement(p)
		var pose := occurrence*Frame.pose(r.transform)
		if not Frame.bounded(pose.origin): return _link_failure("unsupported_geometry",link.id,r.id,"Required marker anchor exceeds the qualified local coordinate extent.")
		var forward := (occurrence.basis*Frame.vector(link.landing.forward)).normalized()
		# Side is geometric; explicit authored unit facing is a separate fact.
		if (pose.origin-exit.position).dot(exit.normal) <= Frame.POSITION_TOLERANCE: return _link_failure("incompatible_binding",link.id,r.id,"Landing is not on the declared interior doorway side.")
		var projected: Vector3 = pose.origin-exit.normal*(pose.origin-exit.position).dot(exit.normal)
		# Some classic planes begin one layout unit above the sole marker.
		# Verify the exact declared sill. Keep the original sole for MOVE.
		if link.landing.has("sill_mm"):
			var bottom := INF
			for point: Vector3 in exit.points: bottom = minf(bottom,point.y)
			projected.y += float(link.landing.sill_mm)*0.001
			if absf(projected.y-bottom) > Frame.POSITION_TOLERANCE: return _link_failure("incompatible_binding",link.id,r.id,"Measured sill guard mismatch.")
		var in_aperture := false
		for at in range(1,exit.points.size()-1):
			if _on_triangle(projected,exit.points[0],exit.points[at],exit.points[at+1]): in_aperture = true
		if not in_aperture: return _link_failure("incompatible_binding",link.id,r.id,"Marker's perpendicular projection misses the intended door aperture.")
		var offset := Frame.vector(link.outside_offset)
		# Offset is authored in the exterior occurrence frame, independent of live nodes.
		offset = _rmb_placement(placements[link.exterior.placement]).basis*offset
		if not Frame.bounded(exterior.position+offset): return _link_failure("unsupported_geometry",link.id,exterior.id,"Required exterior anchor exceeds the qualified local coordinate extent.")
		if offset.dot(exterior.normal) <= Frame.POSITION_TOLERANCE: return _link_failure("incompatible_binding",link.id,exterior.id,"Exterior landing must remain on the outward doorway side.")
		var landing := {"marker":{"layout":_stage.input.identity.duplicate(true),"placement":p.id,"record":r.id,"interior":interior.duplicate(true)},"position":pose.origin,"forward":forward,"roles":roles,"additional_entry":link.landing.additional_entry,"provenance":link.provenance.duplicate(true)}
		_stage.doorway_links[link.id] = {"id":link.id,"interior":interior.duplicate(true),"template":templates[interior.id].identity.duplicate(true),"interior_provenance":templates[interior.id].provenance.duplicate(true),"exterior":exterior,"exit":exit,"landing":landing,"outside_position":exterior.position+offset,"outside_forward":exterior.normal,"provenance":link.provenance.duplicate(true)}
	# Entry aliases inherit a qualified landing and return destination, never a new exit.
	# Resolve in a second pass so declaration order cannot select the destination.
	for link: Dictionary in definition.links:
		if not link.has("entry_alias_of"): continue
		var canonical: Dictionary = _stage.doorway_links[link.entry_alias_of]
		var exterior := _link_door(link.exterior,canonical.interior.building,"exterior",placements)
		if not exterior.ok: return _link_failure(exterior.kind,link.id,link.exterior,exterior.reason)
		if link.exterior.placement != canonical.interior.placement: return _link_failure("incompatible_binding",link.id,link.exterior,"Entry alias leaves its declared building occurrence.")
		var alias: Dictionary = canonical.duplicate(true)
		alias.id = link.id
		alias.entry_alias_of = link.entry_alias_of
		alias.return_exterior = canonical.exterior.duplicate(true)
		alias.exterior = exterior
		alias.provenance = link.provenance.duplicate(true)
		_stage.doorway_links[link.id] = alias
	# Every static exit in a supported interior must retain its own return link.
	# Action-door surfaces remain gameplay metadata, not traversal exits.
	for interior: Dictionary in interiors.values():
		if street.get("automatic",false): continue # Full room inventory is checked on entering.
		var p: Dictionary = placements[interior.placement]
		var block := _link_block(p)
		for r: Dictionary in block.definition.records:
			if r.type != "model" or r.get("building_id") != interior.building or r.get("record_context") != "interior": continue
			var resource := _link_resource(r,block)
			if not resource.ok: return resource
			if not resource.has("value"): return _link_failure("incompatible_binding",interior.id,r.id,"Unqualified replacement exit topology.")
			var model: Dictionary = resource.value.projection()
			for plane: Dictionary in model.planes:
				if not StreetPreparation.is_door_plane(plane): continue
				var id := "%s/%s/plane-%d" % [p.id,r.id,plane.source_plane]
				if not _stage.doorway_links.values().any(func(link: Dictionary): return link.interior.id == interior.id and link.exit.id == id): return _link_failure("missing_binding",interior.id,id,"Usable static interior exit has no explicit exterior destination.")
	for link: Dictionary in _stage.doorway_links.values():
		var area: Dictionary = _stage.ticket.request.area
		if area.kind == "exterior" and link.get("return_only",false): continue
		if area.kind == "interior" and link.has("entry_alias_of"): continue
		if area.kind == "interior" and (area.instance != link.interior.id or area.placement != link.interior.placement or area.building != link.interior.building): continue
		var selected: Dictionary = link.exterior if _stage.ticket.request.area.kind == "exterior" else link.exit
		if not _stage.location_doors.has(selected.id): continue
		var coincident: Array = []
		for door: Dictionary in _stage.location_doors.values():
			if not _on_triangle(selected.position,door.triangles[0],door.triangles[1],door.triangles[2]): continue
			coincident.append(door.id)
		if coincident.size() > 1:
			coincident.sort()
			var qualified := false
			for rule: Dictionary in _stage.input.data.location_assembly.hit_rules:
				var candidates: Array = rule.candidates.duplicate()
				candidates.sort()
				if candidates == coincident and rule.selected == selected.id: qualified = true
			if not qualified: return _link_failure("ambiguous_binding",link.id,coincident,"Coincident doorway requires an exact validated hit selector.")
	var request: Dictionary = _stage.ticket.request
	if request.has("arrival") and not crossing:
		var intended: Dictionary = request.arrival
		if intended.kind != "doorway" or intended.doorway != intended.route or not _stage.doorway_links.has(intended.route): return _link_failure("missing_binding",intended.route,intended.doorway,"Original selected entrance/exit is not bound.")
		if request.area.kind == "exterior" and _stage.doorway_links[intended.route].has("entry_alias_of"): return _link_failure("entry_only",intended.route,intended.doorway,"Entry alias has no independent interior exit; select the canonical exit for return.")
		if request.area.kind == "interior" and _stage.doorway_links[intended.route].get("return_only",false):
			return _link_failure("return_only",intended.route,intended.doorway,"This exit has no independent entrance.")
		var target: Dictionary = _stage.doorway_links[intended.route].interior
		if request.area.kind == "interior" and (request.area.placement != target.placement or request.area.building != target.building or request.area.instance != target.id): return _link_failure("incompatible_binding",intended.route,request.area,"Arrival cannot retarget interior identity.")
	return {"ok":true}

func building_link(ticket: Dictionary, id: String) -> Dictionary:
	var view := _view(ticket)
	if view.get("area",{}).get("kind") != "interior" or not view.get("binding_ready",false): return {}
	var link: Dictionary = view.doorway_links.get(id,{})
	if link.is_empty() or link.interior.id != view.area.instance: return {}
	return link.duplicate(true)

func marker_candidate(ticket: Dictionary, route: String, index := 0) -> Dictionary:
	var view := _view(ticket)
	if view.is_empty(): return _result("stale")
	if index == 0 and view.get("area",{}).get("kind") == "exterior" and core != null and core.get("world") != null and core.world.crossing != null:
		var street_link: Dictionary = core.world.crossing.street_link(ticket,route)
		if street_link.has("route"): return Traversal.candidate(view,route,{},street_link)
		if not street_link.is_empty(): return _door_anchor(view,ticket,route,street_link,true)
	if view.get("traversal",{}).get("arrivals",{}).has(route):
		if index != 0: return _result("exhausted","A named doorway has no substitute landing.")
		if ticket.request.has("arrival") and ticket.request.arrival.route != route: return _result("route_mismatch","Original doorway intent changed.")
		var marker := {} if view.has("area") else super.marker_candidate(ticket,route,index)
		return Traversal.candidate(view,route,marker)
	if view.get("schema") != "location-assembly-v1": return super.marker_candidate(ticket,route,index)
	if ticket.request.has("arrival") and route != ticket.request.arrival.route: return _result("route_mismatch","Original selected doorway cannot be retargeted.")
	if index != 0: return _result("exhausted","Doorway links have one intended landing, no fallback.")
	if not view.doorway_links.has(route): return _result("missing_binding","Selected doorway has no verified binding: "+route)
	return _door_anchor(view,ticket,route,view.doorway_links[route],ticket.request.has("arrival"))

func _door_anchor(view: Dictionary, ticket: Dictionary, route: String, link: Dictionary, bound: bool) -> Dictionary:
	var entering: bool = view.area.kind == "interior"
	if entering and link.get("return_only",false): return _result("return_only","This exit has no independent entrance.")
	if not entering and link.has("entry_alias_of"): return _result("entry_only","Entry alias has no independent interior exit.")
	if entering and (view.area.instance != link.interior.id or view.area.building != link.interior.building or view.area.placement != link.interior.placement): return _result("incompatible_binding","Prepared geometry belongs to another interior instance.")
	var marker: Dictionary = link.landing.marker.duplicate(true) if entering else {"layout":view.layout.duplicate(true),"placement":link.exterior.placement,"record":link.exterior.record,"plane":link.exterior.plane,"kind":"exterior-door-anchor"}
	var result := {"ok":true,"kind":"marker_anchor","ticket":ticket.duplicate(true),"route":route,"route_kind":"doorway","doorway":route,"entrance":link.exterior.duplicate(true),"exit":link.exit.duplicate(true),"interior":link.interior.duplicate(true),"marker":marker,"return":link.exterior.duplicate(true),"position":link.landing.position if entering else link.outside_position,"forward":link.landing.forward if entering else link.outside_forward,"frame":Frame.FRAME,"pose_kind":"source-marker-anchor" if entering else "authored-doorway-anchor","desired_context":{"space":link.interior.duplicate(true) if entering else {"layout":view.layout.duplicate(true),"kind":"exterior"},"doorway_side":"interior" if entering else "exterior","movement_owner_pending":true},"layout_version":view.layout_version,"geometry_version":view.geometry_version,"context_version":view.context_version,"marker_version":view.doorway_version,"activation_session":view.get("activation_session",""),"geometry_ready":true,"context_ready":true,"binding_ready":true,"route_intent_bound":bound,"destination_ready":false,"owner_state_ready":false,"placement_validated":false,"placement_committed":false,"save_compatible":false,"events":[],"provenance":link.provenance.duplicate(true)}
	result.activation_version = view.get("activation_version","")
	result.placement_policy = view.placement_policy.duplicate(true)
	result.handoff_id = Hash.digest([ticket,result.activation_session,result.activation_version,result.layout_version,result.marker_version,route,marker,result.desired_context,link.exterior.id,link.exit.id,result.placement_policy])
	result.template = link.template.duplicate(true)
	if link.has("entry_alias_of"):
		result.entry_alias_of = link.entry_alias_of
		result["return"] = link.return_exterior.duplicate(true)
	return result

func readiness(ticket: Dictionary) -> Dictionary:
	var result := super.readiness(ticket)
	if result.ok:
		var view := _view(ticket)
		result.binding_ready = view.get("binding_ready",false)
		result.doorway_version = view.get("doorway_version","")
	return result

func check_marker_candidate(ticket: Dictionary, route: String, index: int, access: Callable, placement: Callable) -> Dictionary:
	if _view(ticket).get("schema") == "location-assembly-v1":
		var selected := marker_candidate(ticket,route,index)
		if not selected.ok: return selected
	return super.check_marker_candidate(ticket,route,index,access,placement)

func _directory(layout: String) -> Dictionary:
	if registry == null or layouts == null or not layouts.classic.ready(): return _result("stale")
	var ticket: int = registry.content_ticket()
	if _directories.get("ticket",-1) != ticket: _directories = {"ticket":ticket,"layouts":{}}
	if _directories.layouts.has(layout): return _directories.layouts[layout]
	var input: Dictionary = layouts.location_inputs(registry,layout)
	if not input.ok: return input
	var blocks := {}
	var records := {}
	var types := {}
	var factions := {}
	var versions := {}
	for p: Dictionary in input.data.placements:
		if p.context == "dungeon": continue
		if not blocks.has(p.block): blocks[p.block] = layouts.decode_block(registry,p.block)
		var block: Dictionary = blocks[p.block]
		if not block.ok: return block
		versions[p.block] = Hash.digest(block.definition)
		for building: Dictionary in block.definition.get("building_inputs",{}).values():
			var key := record_key(p.id,building.id)
			if records.has(key): return _result("ambiguous","Duplicate scoped building: "+key)
			var record := {"identity":{"location":input.data.location,"layout":input.identity.duplicate(true),"placement":p.id,"building":building.id},"template":{"block":block.identity.duplicate(true),"building":building.id},"metadata":building.metadata.duplicate(true),"service_binding_ready":false,"geometry_ready":false,"provenance":{"winner":block.winner.duplicate(true),"contributors":block.contributors.duplicate(true)}}
			records[key] = record
			for pair in [[types,building.metadata.building_type],[factions,building.metadata.faction_id]]:
				if not pair[0].has(pair[1]): pair[0][pair[1]] = []
				pair[0][pair[1]].append(key)
	for index: Dictionary in [types,factions]:
		for keys: Array in index.values(): keys.sort()
	var result := {"ok":true,"records":records,"types":types,"factions":factions,"content_ticket":ticket,"layout":input.identity.duplicate(true),"version":Hash.digest({"layout":input.data,"blocks":versions}),"provenance":{"winner":input.winner.duplicate(true),"contributors":input.contributors.duplicate(true),"content_context":input.content_context.duplicate(true)}}
	_directories.layouts[layout] = result
	return result

func building_definition(layout: String, placement: String, building: String) -> Dictionary:
	var directory := _directory(layout)
	if not directory.ok: return directory
	var key := record_key(placement,building)
	if not directory.records.has(key): return _result("missing","Scoped building absent.")
	return {"ok":true,"record":directory.records[key].duplicate(true),"content_ticket":directory.content_ticket,"layout_version":directory.version,"provenance":directory.provenance.duplicate(true)}

func building_candidates(layout: String, field: String, value: int) -> Dictionary:
	if field not in ["type","faction"]: return _result("invalid","Supported definition classification required.")
	var directory := _directory(layout)
	if not directory.ok: return directory
	var keys: Array = directory["types" if field == "type" else "factions"].get(value,[])
	var records: Array = []
	for key: String in keys: records.append(directory.records[key].duplicate(true))
	return {"ok":true,"records":records,"content_ticket":directory.content_ticket,"layout_version":directory.version,"provenance":directory.provenance.duplicate(true)}

static func _on_triangle(point: Vector3, a: Vector3, b: Vector3, c: Vector3) -> bool:
	var normal := (b-a).cross(c-a)
	if normal.length_squared() < 0.00000001: return false
	normal = normal.normalized()
	var distance := normal.dot(point-a)
	if absf(distance) > Frame.POSITION_TOLERANCE: return false
	# Evaluate each shared edge in scalar (double) precision. Two separately
	# rounded Vector3 barycentric sums could both reject the door diagonal.
	var projected := point-normal*distance
	var x := (normal.abs().max_axis_index()+1)%3
	var y := (x+1)%3
	var ab := _edge_side(a,b,projected,x,y)
	var bc := _edge_side(b,c,projected,x,y)
	var ca := _edge_side(c,a,projected,x,y)
	return (ab >= 0 and bc >= 0 and ca >= 0) or (ab <= 0 and bc <= 0 and ca <= 0)

static func _edge_side(a: Vector3, b: Vector3, point: Vector3, x: int, y: int) -> float:
	return (a[x]-point[x])*(b[y]-point[y])-(a[y]-point[y])*(b[x]-point[x])

func geometry_ray(ticket: Dictionary, from: Vector3, to: Vector3, excluded: Array[RID] = []) -> Dictionary:
	var hit := super.geometry_ray(ticket,from,to,excluded)
	if not hit.get("found",false) or hit.has("exterior_area") or hit.has("terrain"): return hit
	var view := _view(ticket)
	if view.has("traversal"): hit.distance = from.distance_to(hit.position)
	if view.get("schema") != "location-assembly-v1": return hit
	var candidates: Array = []
	for id: String in view.door_index.get(record_key(hit.record.placement,hit.record.record),[]):
		var door: Dictionary = view.doors[id]
		for at in range(0,door.triangles.size(),3):
			if _on_triangle(hit.position-layout_offset(ticket),door.triangles[at],door.triangles[at+1],door.triangles[at+2]):
				candidates.append(id)
				break
	candidates.sort()
	var selected := ""
	if candidates.size() == 1: selected = candidates[0]
	elif candidates.size() > 1:
		for rule: Dictionary in view.hit_rules:
			var declared: Array = rule.candidates.duplicate()
			declared.sort()
			if declared == candidates: selected = rule.selected
	hit.entrance = view.doors[selected].duplicate(true) if not selected.is_empty() else {}
	hit.hit_kind = "entrance" if not selected.is_empty() else ("ambiguous" if candidates.size() > 1 else "geometry")
	hit.candidates = candidates
	hit.door_action = false # Access/traversal consumers and links remain pending.
	hit.layout_version = view.layout_version
	hit.activation = view.get("activation_session","")
	return hit

## Reuse MOVE's nearest body contact without another physics query. The actual
## traversal still requires a fresh scoped geometry_ray at commitment.
func traversal_contact(ticket: Dictionary, origin: Vector3, hit: Dictionary) -> Dictionary:
	var view := _view(ticket)
	var body: Variant = hit.get("collider")
	if not view.has("traversal") or not is_instance_valid(body) or not body is StaticBody3D or body.collision_layer == 0: return {"ok":false}
	if typeof(hit.get("shape")) != TYPE_INT or hit.shape < 0 or hit.shape >= PhysicsServer3D.body_get_shape_count(body.get_rid()): return {"ok":false}
	if not hit.get("position") is Vector3 or not hit.get("normal") is Vector3 or not Frame.bounded(origin) or not Frame.bounded(hit.position): return {"ok":false}
	var root: Node3D = _prepared_root if _prepared.get("ticket") == ticket else _live
	if root == null or not root.is_ancestor_of(body): return {"ok":false}
	var key := _hit_record(body,hit.shape)
	if not view.bindings.has(key): return {"ok":false}
	return _traversal_surface(view.traversal,key,hit,origin.distance_to(hit.position),root.position)

## Accept a first contact only on a bound, front-facing source triangle.
func traversal_hit(ticket: Dictionary, hit: Dictionary) -> Dictionary:
	if hit.has("exterior_area") or not hit.get("found",false) or hit.get("ticket") != ticket or not hit.has_all(["normal","record","position","distance"]):
		return {"ok":false,"reason":"No scoped static hit."}
	var view := _view(ticket)
	var graph: Dictionary = view.get("traversal",{})
	if graph.is_empty(): return {"ok":false,"reason":"No doorway declaration."}
	var key := record_key(hit.record.placement,hit.record.record)
	return _traversal_surface(graph,key,hit,hit.distance,layout_offset(ticket))

static func _traversal_surface(graph: Dictionary, key: String, hit: Dictionary, distance: float, translation := Vector3.ZERO) -> Dictionary:
	var selected := ""
	for name_: String in graph.surfaces.get(key,[]):
		var door: Dictionary = graph.doors[name_]
		if hit.normal.dot(door.normal) < 0.999: continue
		var triangles: PackedVector3Array = door.triangles
		for at in range(0,triangles.size(),3):
			if _on_triangle(hit.position-translation,triangles[at],triangles[at+1],triangles[at+2]):
				if not selected.is_empty(): return {"ok":false,"reason":"Ambiguous doorway hit."}
				selected = name_
				break
	if selected.is_empty(): return {"ok":false,"reason":"Outside the doorway aperture."}
	var route: Dictionary = graph.doors[selected].route
	return {"ok":true,"doorway":graph.doors[selected].doorway,"distance":distance,"route":{"site":route.site,"version":route.version}}

func traversal_binding(ticket: Dictionary, doorway: String) -> Dictionary:
	var door: Dictionary = _view(ticket).get("traversal",{}).get("doors",{}).get(doorway,{})
	if door.is_empty(): return _result("missing_binding","No qualified doorway in the selected layout.")
	var result := door.duplicate(true)
	result.layout_position = result.position
	var offset := layout_offset(ticket)
	result.position += offset
	for i in result.triangles.size(): result.triangles[i] += offset
	return result

func binding(ticket: Dictionary, placement: String, record: String) -> Dictionary:
	var result := super.binding(ticket,placement,record)
	if result.ok:
		var view := _view(ticket)
		result.layout_version = view.layout_version
		result.content_ticket = ticket.request.content_ticket
		result.activation = view.get("activation_session","")
		result.activation_version = view.get("activation_version","")
	return result

func marker_candidates(ticket: Dictionary, interior: String, role: String) -> Dictionary:
	var view := _view(ticket)
	if view.is_empty(): return _result("stale")
	if view.get("schema") != "location-assembly-v1" or view.area.get("instance","") != interior: return _result("missing","Exact interior instance required.")
	var records: Array = []
	var keys: Array = view.markers.keys()
	keys.sort()
	for key: String in keys:
		if view.markers[key].roles.has(role): records.append(view.markers[key].duplicate(true))
	return {"ok":true,"records":records,"layout_version":view.layout_version,"content_ticket":ticket.request.content_ticket,"activation":view.get("activation_session",""),"activation_version":view.get("activation_version",""),"binding_ready":view.get("binding_ready",false),"placement_committed":false}
