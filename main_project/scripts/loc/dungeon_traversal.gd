extends RefCounted
## A staging-time join of the selected WORLD routes and the actual LOC bodies.
## Nothing here grants access, advances a visit, or commits the player.
const Frame = preload("res://scripts/data/layout_geometry_frame.gd")
const Common = preload("res://scripts/data/actor_input_formats.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const PROFILE = "bounded-rmb-dry-v1"

static func failure(reason: String) -> Dictionary:
	return {"ok":false,"kind":"incompatible_binding","reason":reason}

static func prepare(owner: Node, stage: Dictionary, routes: Array, side: String) -> Dictionary:
	var outdoor := side == "exterior"
	var request: Dictionary = stage.ticket.request
	var graph := {"surfaces":{},"doors":{},"arrivals":{}}
	var versions := []
	for route: Dictionary in routes:
		if route.site != stage.input.data.location or route[side] != request.layout:
			return failure("Crossing belongs to another layout or site.")
		if graph.doors.has(route.doorway) or graph.arrivals.has(route.arrival):
			return failure("Ambiguous dungeon doorway or arrival.")
		var endpoint: Dictionary = route.entrance if outdoor else route.exit
		var key: String = owner.record_key(endpoint.placement,endpoint.record)
		var binding: Dictionary = stage.bindings.get(key,{})
		var record: Dictionary = binding.get("record",{})
		if record.get("type") != "model" or record.get("door_metadata",{}).get("candidate",false) or binding.get("attack_handling") != "static-impact" or binding.get("solidity") != "solid":
			return failure("A static solid model is required for "+key)
		var declared: Dictionary = stage.blocks.get(endpoint.block,{})
		if declared.is_empty() or declared.identity != binding.definition or not Common.equal_input(record.transform,endpoint.guard.transform):
			return failure("Effective block or doorway pose changed for "+key)
		var published: Dictionary = owner.layouts.lookup(owner.registry,endpoint.block)
		if not published.ok: return failure("Doorway block is unavailable.")
		var value: Dictionary = published.record.value
		var payload: String = value.input.payload_sha256 if value.data.mode == "classic-source" else ""
		if payload != endpoint.guard.payload_sha256 or binding.geometry_provenance.sha256 != endpoint.guard.model_sha256:
			return failure("Required doorway block or model guard changed for "+key)
		var resource: Dictionary = owner._link_resource(record,declared)
		if not resource.has("value"): return failure("No qualified doorway topology for "+key)
		var door := _door(resource.value.projection(),binding,endpoint,outdoor)
		if not door.ok: return door
		if outdoor:
			var offset := Frame.vector(route.outside_offset)
			if offset.dot(door.normal) <= Frame.POSITION_TOLERANCE or not Frame.bounded(door.position+offset):
				return failure("Landing must stand on the exterior face of "+key)
			if not stage.location_doors.has(door.id):
				return failure("RMB static plane missing for "+key)
			for existing: Dictionary in stage.input.data.location_assembly.get("doorways",{}).get("links",[]):
				var entrance: Dictionary = existing.exterior
				if existing.id == route.arrival or (entrance.placement == endpoint.placement and entrance.record == endpoint.record and entrance.plane == endpoint.plane):
					return failure("Ambiguous building and dungeon doorway.")
		if not graph.surfaces.has(key): graph.surfaces[key] = []
		door.route = route
		door.doorway = route.doorway
		graph.surfaces[key].append(route.doorway)
		graph.doors[route.doorway] = door
		graph.arrivals[route.arrival] = route.doorway
		versions.append(route.version)
	if not outdoor and routes.size() == 1 and routes[0].get("automatic_dungeon",false):
		var extra := _other_exits(owner,stage,graph,routes[0],versions)
		if not extra.ok: return extra
	var distinct := distinct_apertures(graph.doors.values())
	if not distinct.ok: return distinct
	var intent: Dictionary = request.get("arrival",{})
	if not intent.is_empty() and graph.arrivals.has(intent.route):
		if intent.kind != "doorway" or intent.doorway != graph.arrivals[intent.route]:
			return failure("Original arrival intent does not match the doorway.")
	if outdoor:
		var bounded := _bound_exterior(stage,routes[0].extent)
		if not bounded.ok: return bounded
	stage.traversal = graph
	graph.version = Hash.digest([PROFILE,versions])
	return {"ok":true}

## A dungeon can have other exit surfaces away from the starting marker.
## All discharge the current visit through its original exterior entrance.
static func _other_exits(owner: Node, stage: Dictionary, graph: Dictionary, route: Dictionary, versions: Array) -> Dictionary:
	for key: String in stage.get("exit_models",{}):
		var binding: Dictionary = stage.bindings[key]
		var block: Dictionary = stage.blocks[stage.exit_models[key]]
		var resource: Dictionary = owner._link_resource(binding.record,block)
		if not resource.has("value"): return failure("Original exit model unavailable for "+key)
		var model: Dictionary = resource.value.projection()
		if model.provenance.sha256 != binding.geometry_provenance.sha256: return failure("Exit model changed for "+key)
		for plane: Dictionary in model.planes:
			if int(plane.texture_archive)%100 != 95: continue
			var endpoint := {"placement":binding.identity.placement,"record":binding.identity.record,"plane":plane.source_plane}
			var face := _door(model,binding,endpoint,false)
			if not face.ok: return face
			if face.id == graph.doors[route.doorway].id: continue
			face.route = route
			face.doorway = route.doorway
			if not graph.surfaces.has(key): graph.surfaces[key] = []
			graph.surfaces[key].append(face.id)
			graph.doors[face.id] = face
			versions.append([face.id,model.provenance.sha256])
	return {"ok":true}

## Different record IDs can still put two declared doors on the same patch
## of wall. Reject the whole preparation before Jolt can pick one by tie order.
## Sweep along the widest axis at load time. No extra index survives staging.
static func distinct_apertures(doors: Array) -> Dictionary:
	if doors.size() < 2: return {"ok":true}
	var regions := []
	var extent := AABB(doors[0].points[0],Vector3.ZERO)
	for door: Dictionary in doors:
		var bounds := AABB(door.points[0],Vector3.ZERO)
		for p: Vector3 in door.points: bounds = bounds.expand(p)
		extent = extent.merge(bounds)
		regions.append({"door":door,"box":bounds.grow(Frame.POSITION_TOLERANCE)})
	var axis := extent.get_longest_axis_index()
	regions.sort_custom(func(a: Dictionary,b: Dictionary): return a.box.position[axis] < b.box.position[axis])
	for i in regions.size():
		var a: Dictionary = regions[i]
		for j in range(i+1,regions.size()):
			var b: Dictionary = regions[j]
			if b.box.position[axis] > a.box.end[axis]: break
			if a.box.intersects(b.box) and _coincident(a.door,b.door):
				return failure("Overlapping static doorway planes: %s and %s." % [a.door.id,b.door.id])
	return {"ok":true}

static func _coincident(a: Dictionary, b: Dictionary) -> bool:
	if absf(a.normal.dot(b.normal)) < 0.999: return false
	for point: Vector3 in b.points:
		if absf(a.normal.dot(point-a.position)) > Frame.POSITION_TOLERANCE: return false
	# Both faces are upright. Compare the actual triangles in the same wall
	# plane so a shared edge or overlapping model bounds alone do not reject.
	var along: Vector3 = a.normal.cross(Vector3.UP)
	var projected := []
	for door: Dictionary in [a,b]:
		var faces := []
		for offset in range(0,door.triangles.size(),3):
			var face := PackedVector2Array()
			for i in 3:
				var delta: Vector3 = door.triangles[offset+i]-a.position
				face.append(Vector2(along.dot(delta),delta.y))
			faces.append(face)
		projected.append(faces)
	for left: PackedVector2Array in projected[0]:
		for right: PackedVector2Array in projected[1]:
			if not Geometry2D.intersect_polygons(left,right).is_empty(): return true
	return false

static func _door(model: Dictionary, binding: Dictionary, endpoint: Dictionary, outdoor: bool) -> Dictionary:
	var matches: Array = model.planes.filter(func(p: Dictionary): return int(p.source_plane) == int(endpoint.plane))
	if matches.size() != 1: return failure("Required original doorway plane absent.")
	var plane: Dictionary = matches[0]
	var archive: int = plane.texture_archive
	var dungeon_entrance: bool = (archive != 156 and archive % 100 == 56) or (archive == 331 and plane.texture_record > 0)
	var dungeon_exit: bool = archive % 100 == 95
	if not (dungeon_entrance if outdoor else dungeon_exit):
		return failure("Door plane has the wrong traversal role.")
	var transform: Transform3D = binding.transform
	var normal := (transform.basis*Frame.normal(plane.normal_source)).normalized()
	if absf(normal.y) > 0.000001: return failure("Door plane must be upright.")
	var points := PackedVector3Array()
	var triangles := PackedVector3Array()
	var centre := Vector3.ZERO
	for index: int in plane.point_indices:
		var point := transform*Frame.model_point(model.points_source[index])
		if not Frame.bounded(point): return failure("Doorway outside qualified local frame.")
		points.append(point)
		centre += point
	for index: int in plane.triangles: triangles.append(points[index])
	if points.size() < 3 or triangles.is_empty(): return failure("Degenerate doorway plane.")
	var id := "%s/%s/plane-%d" % [endpoint.placement,endpoint.record,endpoint.plane]
	return {"ok":true,"id":id,"plane":int(endpoint.plane),"placement":endpoint.placement,"record":endpoint.record,
		"points":points,"triangles":triangles,"normal":normal,"position":centre/points.size(),"geometry_ready":true}

static func candidate(view: Dictionary, route_id: String, marker: Dictionary, remote := {}) -> Dictionary:
	var door: Dictionary = remote if not remote.is_empty() else view.traversal.doors[view.traversal.arrivals[route_id]]
	var route: Dictionary = door.route
	var outdoor: bool = view.has("area")
	var surface := door.duplicate()
	surface.erase("route")
	surface = surface.duplicate(true)
	var out := marker
	if outdoor:
		var offset: Vector3 = door.normal*route.outside_distance if not remote.is_empty() else Frame.vector(route.outside_offset)
		out = {"ok":true,"kind":"marker_anchor","ticket":view.ticket.duplicate(true),"route":route_id,
			"route_kind":"doorway","doorway":route.doorway,"entrance":surface,"exit":route.exit.duplicate(true),
			"marker":{"layout":view.layout.duplicate(true),"placement":door.placement,"record":door.record,"plane":door.plane,"kind":"exterior-door-anchor"},
			"return":route.exit.duplicate(true),"position":door.position+offset,
			"forward":door.normal,"frame":Frame.FRAME,"pose_kind":"authored-doorway-anchor",
			"desired_context":{"space":{"kind":"exterior","layout":view.layout.duplicate(true)},"doorway_side":"exterior","movement_owner_pending":true},
			"placement_policy":view.placement_policy.duplicate(true),"layout_version":view.layout_version,
			"geometry_version":view.geometry_version,"context_version":view.context_version,"marker_version":view.marker_version,
			"activation_session":view.get("activation_session",""),"activation_version":view.get("activation_version",""),
			"geometry_ready":true,"context_ready":true,"binding_ready":true,"marker_ready":true,
			"route_intent_bound":view.ticket.request.has("arrival"),"destination_ready":false,"owner_state_ready":false,
			"placement_validated":false,"placement_committed":false,"save_compatible":false,"events":[],"provenance":route.provenance.duplicate(true)}
	else:
		if not marker.ok: return marker
		var link: Dictionary = marker["return"]
		if marker.doorway != route.doorway or marker.purpose != "dungeon-start" or not link.record_resolved or link.id != route.doorway or link.layout.local != (route.site if route.get("automatic_dungeon",false) else route.exterior) or link.placement != route.entrance.placement or link.record != route.entrance.record:
			return failure("The resolved Start and exterior return link do not agree.")
		out.entrance = route.entrance.duplicate(true)
		out.exit = surface
		out.desired_context.doorway_side = "interior"
		out.binding_ready = true
		out.activation_version = view.get("activation_version","")
	if route.get("automatic_dungeon",false): out.classic_threshold = true
	out.handoff_id = Hash.digest([view.ticket,out.activation_session,out.activation_version,view.layout_version,
		view.geometry_version,out.marker_version,route.version,route_id,out.marker,out.placement_policy])
	return out

## The first bounded provider admits an axis-aligned rectangle fully supported
## by one stock RMB. A different provider may replace the entire preparation.
static func _bound_exterior(stage: Dictionary, extent: Dictionary) -> Dictionary:
	var environment: Dictionary = stage.input.data.location_assembly.actor_environment
	if environment.water != "dry" or environment.bounds != extent: return failure("Explicit dry bounded RMB environment required.")
	var low := Frame.vector(extent.minimum)
	var high := Frame.vector(extent.maximum)
	var size := high-low
	var supported := false
	var whole_floor := false
	for occurrence: Dictionary in stage.occurrences:
		var pose: Transform3D = occurrence.transform
		if not pose.basis.is_equal_approx(Basis.IDENTITY): continue
		var floor_y := pose.origin.y-Frame.CLASSIC_METRES
		# Use the same stored Vector3 precision as the vertices and bounds.
		var side := Frame.point([4096,0,0]).x
		if low.x >= pose.origin.x and low.z >= pose.origin.z-side and high.x <= pose.origin.x+side and high.z <= pose.origin.z and low.y < floor_y and high.y > floor_y:
			supported = true
			whole_floor = low.x == pose.origin.x and low.z == pose.origin.z-side and high.x == pose.origin.x+side and high.z == pose.origin.z and pose.origin.y == 0.0
	if not supported: return failure("No prepared RMB floor covers the exterior extent.")
	if stage.body_nodes.size() >= stage.body_limit: return failure("No capacity for the traversal boundary.")
	var body := StaticBody3D.new()
	body.name = "ExteriorBoundary"
	var middle := (low+high)*0.5
	# Place the boundary just inside the declared extent so current surface
	# clearance and native saved-capsule margins cannot exceed the WORLD bounds.
	for axis in 3:
		for direction: int in [-1,1]:
			if axis == 1 and direction < 0: continue
			var box := BoxShape3D.new()
			var dimensions := size+Vector3.ONE*2.0
			dimensions[axis] = 1.0
			box.size = dimensions
			var collision := CollisionShape3D.new()
			collision.shape = box
			var point := middle
			point[axis] += direction*(0.5*size[axis]+0.45)
			collision.position = point
			body.add_child(collision)
	stage.root.add_child(body)
	stage.body_nodes[body.get_instance_id()] = body
	if whole_floor and stage.occurrences.size() == 1:
		stage.map_runtime["perimeter"] = body
		stage.map_runtime["terrain_art"] = {"seasonal":stage.has("exterior_art"),"ground_archive":stage.input.data.location_assembly.ground_archive,
			"nature_archive":stage.input.data.location_assembly.get("nature_archive",0),
			"nature_border":stage.input.data.location_assembly.get("nature_border",[])}
	stage.environment = preload("res://scripts/loc/dungeon_environment.gd").new()
	return stage.environment.prepare({"water":[],"areas":[]})

static func static_flat(placed: Node3D, pixels: Dictionary, anchor: Vector3) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.texture = ImageTexture.create_from_image(pixels.image)
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.pixel_size = Frame.CLASSIC_METRES
	sprite.position = anchor+Vector3.UP*sprite.pixel_size*pixels.size.y*0.5
	placed.add_child(sprite)
	return sprite

static func seasonal_plants(identity: Dictionary, key: String, archive: int, bytes: PackedByteArray) -> Array:
	var placements := []
	for slot in bytes.size():
		var record := (int(bytes[slot])>>2)-1
		if bytes[slot] == 255 or record < 1: continue
		placements.append({"id":"nature-"+Hash.digest([identity,key,slot]),"original":archive,"record":record,
			"anchor":Frame.point([256*(slot%16),2,256*(16-floori(slot/16.0))])})
	return placements

static func nature(owner: Node, stage: Dictionary, ground: Dictionary, placed: Node3D, key: String) -> Dictionary:
	var archive: int = stage.input.data.location_assembly.nature_archive
	var bytes: PackedByteArray = ground.scenery if ground.scenery is PackedByteArray else str(ground.scenery).hex_decode()
	if bytes.size() != 256: return failure("Complete RMB ground scenery required.")
	var seasonal := stage.has("exterior_art")
	var placements := seasonal_plants(stage.input.identity,key,archive,bytes) if seasonal else []
	for slot in (0 if seasonal else bytes.size()):
		var record := (int(bytes[slot])>>2)-1
		if bytes[slot] == 255 or record < 1: continue
		var selector: Dictionary = owner.registry.point_query("av.world-presentation",{"archive":archive,"record":record})
		if selector.ok and selector.profile.is_empty() and stage.input.get("automatic",false):
			var pixels: Dictionary = stage.materials.image(archive,record,0)
			if not pixels.ok: return failure("Missing classic ground scenery %d/%d." % [archive,record])
			static_flat(placed,pixels,Frame.point([256*(slot%16),2,256*(16-floori(slot/16.0))]))
			continue
		if not selector.ok or selector.profile.is_empty(): return failure("RMB ground scenery profile missing at %s slot %d, TEXTURE.%03d/%d." % [key,slot,archive,record])
		var anchor := Frame.point([256*(slot%16),2,256*(16-floori(slot/16.0))])
		placements.append({"id":"nature-"+Hash.digest([stage.input.identity,key,slot]),"profile":selector.profile,"anchor":anchor})
	# A complete paired floor uses its border records for generated scenery.
	# Keep the former perimeter only on isolated bounded hosts.
	var border: Array = stage.input.data.location_assembly.get("nature_border",[])
	if stage.ticket.request.get("area",{}).get("kind") == "exterior" and not preload("res://scripts/world/arrival_routes.gd").new(owner.registry).for_layout(stage.ticket.request.layout,"exterior").is_empty():
		border = []
	if not border.is_empty():
		var profiles := {}
		var centre := Frame.point([2048,2,2048])
		for index in 96:
			var record := int(border[index%border.size()])
			if not stage.has("exterior_art") and not profiles.has(record):
				var read: Dictionary = owner.registry.point_query("av.world-presentation",{"archive":archive,"record":record})
				if not read.ok or read.profile.is_empty(): return failure("Unresolved woodland border profile.")
				profiles[record] = read.profile
			var along := ((index%24)+0.5)/24.0-0.5
			var distance := 2048+48+(index*79)%185
			var side := floori(index/24.0)
			var delta := Frame.point([along*4096,0,distance]).rotated(Vector3.UP,side*PI*0.5)
			if stage.has("exterior_art"):
				placements.append({"id":"border-"+str(index),"original":archive,"record":record,"anchor":centre+delta})
			else: placements.append({"id":"border-"+str(index),"profile":profiles[record],"anchor":centre+delta})
	if stage.has("exterior_art"): return stage.exterior_art.nature(placed,placements)
	if placements.is_empty(): return {"ok":true}
	var visuals := preload("res://scripts/av/world_billboards.gd").new()
	visuals.resources = owner.presentation
	visuals.gates = owner.core.gates if owner.core != null else null
	visuals.begin("loc-"+str(stage.ticket.serial))
	var prepared: Dictionary = visuals.prepare(placements,visuals.token())
	if not prepared.ok: visuals.free(); return prepared
	var committed: Dictionary = visuals.commit(prepared.token)
	if not committed.ok: visuals.free(); return committed
	placed.add_child(visuals)
	return {"ok":true}
