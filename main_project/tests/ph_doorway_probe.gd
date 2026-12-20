extends "res://tests/m2_persistence_cases.gd"
## Ordinary publication, independent LOC and MOVE owners in an isolated Jolt
## space. This tests geometry readiness only. No activation, visit or player.
const Frame = preload("res://scripts/data/layout_geometry_frame.gd")
const Traversal = preload("res://scripts/loc/dungeon_traversal.gd")
const STANDING = {"intent":"doorway","mode":"standing","transport":"foot","effects":[],"fall_history":{},"velocity":Vector3.ZERO,"posture":"standing"}
class ProbeAdmission extends RefCounted:
	var gates: RefCounted
	var enemies: RefCounted
	func layout_request_current(scope: String, ticket: Dictionary) -> bool:
		return scope == "pose-probe" and layout_operation_owns(ticket)
	func layout_operation_owns(ticket: Dictionary) -> bool:
		return ticket == {"id":"probe","scope":"pose-probe","generation":1}
	func require_placement(ticket: Dictionary, layout: Dictionary) -> bool:
		return layout_operation_owns(ticket) and layout.request.core_ticket == ticket

func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core
	sandbox = fixture.sandbox; stage = fixture.stage
	host.controller.select_folder(fixture.classic_source)
	check("stock publication preconditions",true,host.controller.prepared_content.ok)
	if host.controller.prepared_content.ok:
		host.controller.continue_to_menu("run"); host.render(); shell.synchronize_startup()
		var assembly := preload("res://scripts/loc/location_assembly.gd").new()
		assembly.core = ProbeAdmission.new()
		assembly.core.gates = core.gates
		for field in ["layouts","registry","geography","variants","presentation"]:
			assembly.set(field,shell.dungeon_assembly.get(field))
		host.add_child(assembly)
		var move := preload("res://scripts/move/placement_authority.gd").new()
		move.assembly = assembly; move.core = assembly.core
		for side in (["dungeon","exterior"] if stage == "both" else [stage]):
			var before: Array = [assembly.presentation._billboards.size(),assembly.presentation.resource_counts().bindings]
			await _probe(assembly,move,side)
			assembly.dispose()
			await frames(2)
			var after: Array = [assembly.presentation._billboards.size(),assembly.presentation.resource_counts().bindings]
			check(side+" released billboards and meshes",before,after)
		move.free(); assembly.free()
	else:
		observations.failure = {"reason":host.controller.prepared_content.get("reason"),"issues":host.controller.prepared_content.get("issues",[])}
	var report := result()
	report.fixture = "ph-doorway-probe-v1"
	return report

func _probe(assembly: Node, move: Node, side: String) -> void:
	var outdoor := side == "exterior"
	var request := {"id":"probe-"+side,"requester":"probe","content_ticket":assembly.registry.content_ticket(),
		"session":"pose-probe","core_ticket":{"id":"probe","scope":"pose-probe","generation":1},
		"layout":"packs/ph#exterior" if outdoor else "packs/ph#privateers-hold","preparation":side,
		"arrival":{"route":"ordinary-return","kind":"doorway","doorway":"main-entrance"}}
	if outdoor: request.area = {"kind":"exterior"}
	var read: Dictionary = assembly.begin(request)
	var ticket: Dictionary = read.get("ticket",{})
	while read.get("kind") == "staging": read = assembly.step(ticket)
	if read.get("kind") == "staged": read = await assembly.finish(ticket)
	check(side+" preparation",true,read.ok)
	if not read.ok:
		observations[side] = read
		return
	var report := {}
	observations[side] = report
	var anchor: Dictionary = assembly.marker_candidate(ticket,request.arrival.route)
	check(side+" arrival handoff",true,anchor.ok)
	if not anchor.ok:
		report.failure = anchor
		return
	var centre := Vector3(65.286816,0.9605,-70.643) if outdoor else Vector3(27.825,39.575,-11.425)
	var normal := Vector3(-1,0,1).normalized() if outdoor else Vector3(1,0,-1).normalized()
	var right := normal.cross(Vector3.UP)
	var door: Dictionary = assembly.traversal_binding(ticket,"main-entrance")
	check(side+" qualified static plane",true,door.ok)
	if not door.ok: return
	check(side+" plane address",17 if outdoor else 0,door.plane)
	check(side+" observed centre",true,centre.distance_to(door.position) < Frame.POSITION_TOLERANCE)
	check(side+" observed normal",true,normal.distance_to(door.normal) < Frame.NORMAL_TOLERANCE)
	check(side+" observed record","record-00000" if outdoor else "record-00172",door.record)
	check(side+" wrong doorway",false,assembly.traversal_binding(ticket,"missing-doorway").ok)
	# A second authored record must not win by physical registration order.
	check(side+" coincident declared records",false,Traversal.distinct_apertures([door,_other(door,Vector3.ZERO)]).ok)
	check(side+" partially overlapping records",false,Traversal.distinct_apertures([_other(door,right*0.2),door]).ok)
	check(side+" parallel separate records",true,Traversal.distinct_apertures([door,_other(door,normal*0.15)]).ok)
	check(side+" side by side records",true,Traversal.distinct_apertures([_other(door,right*1.5),door]).ok)
	report.faces = []
	var space: PhysicsDirectSpaceState3D = assembly.placement_space(ticket)
	for offset in [0.0,-0.45,0.45,-0.8,0.8]:
		var point: Vector3 = centre+right*offset
		var hit: Dictionary = assembly.geometry_ray(ticket,point+normal*1.2,point-normal*0.8)
		report.faces.append([offset,hit.get("record",{}).get("record"),hit.get("position"),hit.get("normal"),hit.get("face")])
		var hit_door: Dictionary = assembly.traversal_hit(ticket,hit)
		check(side+" aperture "+str(offset),absf(offset) < 0.5,hit_door.ok)
		var query := PhysicsRayQueryParameters3D.create(point+normal*1.2,point-normal*0.8)
		var raw := space.intersect_ray(query)
		var contact: Dictionary = assembly.traversal_contact(ticket,query.from,raw)
		check(side+" same nearest surface "+str(offset),hit_door.ok,contact.ok)
		if hit_door.ok:
			check(side+" same doorway, distance and route "+str(offset),hit_door,contact)
			check(side+" selected source "+str(offset),door.doorway,hit_door.doorway)
			check(side+" distance "+str(offset),true,absf(hit_door.distance-1.2) < Frame.POSITION_TOLERANCE)
		elif not outdoor:
			check("adjacent stone arch "+str(offset),"record-00206",hit.get("record",{}).get("record"))
	var floor_hit: Dictionary = assembly.geometry_ray(ticket,anchor.position+Vector3.UP,anchor.position-Vector3.UP*2.0)
	var roof_hit: Dictionary = assembly.geometry_ray(ticket,anchor.position+Vector3.UP*0.25,anchor.position+Vector3.UP*3.0)
	report.floor_hit = [floor_hit.get("record"),floor_hit.get("position")]
	report.roof_hit = [roof_hit.get("record"),roof_hit.get("position")]
	report.anchor = anchor.position; report.forward = anchor.forward
	var pose: Dictionary = move.validate(anchor,STANDING)
	report.pose = pose
	check(side+" capsule and support",true,pose.kind in ["exact","corrected"])
	check(side+" faces away",true,anchor.forward.distance_to(normal) < Frame.NORMAL_TOLERANCE)
	if not outdoor:
		var former: Dictionary = move.validate(anchor,STANDING,read.placement_policy)
		check("old correction policy exhausted","candidate_budget_exhausted",former.get("reason"))
		report.previous_attempts = former.get("attempts",[])
		if pose.kind == "corrected":
			check("exact sole too far above floor","missing_ground",pose.attempts.front().reason)
			check("23 source units down",true,pose.provenance.displacement.distance_to(Vector3.DOWN*0.575) < Frame.POSITION_TOLERANCE)
			check("actual arch floor and overhead",true,absf(floor_hit.position.y-38.4) < Frame.POSITION_TOLERANCE and absf(roof_hit.position.y-41.6) < Frame.POSITION_TOLERANCE)
	else:
		check("actual exterior ground","@ground",floor_hit.get("record",{}).get("record"))
		check("temporary edge body registered",3,assembly.measurements.physics_bodies)
		var excluded: Array[RID] = []
		check("qualified dry movement",{},assembly.movement_water(ticket,Frame.FRAME,anchor.position,excluded).get("water"))
		var count := 0
		var border_count := 0
		for placed in assembly._prepared_root.get_children():
			for child in placed.get_children():
				if child.get_script() == preload("res://scripts/av/world_billboards.gd"):
					for id: String in child._instances:
						if id.begins_with("nature-"): count += 1
						if id.begins_with("border-"): border_count += 1
		check("all original woodland placements",29,count)
		check("presentation-only woodland perimeter",96,border_count)
		var bounds: AABB = assembly.actor_environment(ticket).bounds
		for direction in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK,Vector3.UP]:
			var capsule: CapsuleShape3D = move._capsule(anchor.placement_policy)
			var query: PhysicsShapeQueryParameters3D = move._query(capsule,bounds.get_center(),0.005)
			query.motion = direction*110
			var travel := space.cast_motion(query)
			check("full-height sealed edge "+str(direction),true,travel.size() == 2 and travel[0] > 0 and travel[0] < 1)
		if DisplayServer.get_name() != "headless" and pose.has("position"):
			await _outside_views(assembly,pose,centre,normal)
	# An unrelated collider between the crosshair and the actual door must win.
	var obstacle := StaticBody3D.new()
	var shape := CollisionShape3D.new(); shape.shape = BoxShape3D.new()
	obstacle.add_child(shape)
	obstacle.position = centre+normal*0.8
	assembly._prepared_root.add_child(obstacle)
	await frames(2)
	var blocked: Dictionary = assembly.geometry_ray(ticket,centre+normal*1.7,centre-normal*0.5)
	check(side+" obstruction wins",false,assembly.traversal_hit(ticket,blocked).ok)
	var blocked_ray := PhysicsRayQueryParameters3D.create(centre+normal*1.7,centre-normal*0.5)
	check(side+" obstruction wins on nearest contact",false,assembly.traversal_contact(ticket,blocked_ray.from,space.intersect_ray(blocked_ray)).ok)
	obstacle.free()
	await frames(2)
	var clear: Dictionary = assembly.geometry_ray(ticket,centre+normal*1.7,centre-normal*0.5)
	check(side+" clear again",true,assembly.traversal_hit(ticket,clear).ok)

func _other(door: Dictionary, offset: Vector3) -> Dictionary:
	var other := door.duplicate()
	other.id = "second-placement/second-record/plane-0"
	other.record = "second-record"
	other.position += offset
	for field in ["points","triangles"]:
		other[field] = door[field].duplicate()
		for i in other[field].size(): other[field][i] += offset
	return other

func _outside_views(assembly: Node, pose: Dictionary, centre: Vector3, normal: Vector3) -> void:
	var viewport: SubViewport = assembly._prepared_viewport
	viewport.size = Vector2i(960,600)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var lighting := preload("res://scripts/av/exterior_lighting.gd").new()
	var result_: Dictionary = lighting.prepare(assembly.registry)
	check("daylight profile",true,result_.ok)
	if not result_.ok: lighting.free(); return
	viewport.add_child(lighting)
	var camera := Camera3D.new()
	camera.fov = shell.view.camera.fov
	viewport.add_child(camera)
	camera.current = true
	for label in ["landing","entrance"]:
		camera.position = pose.position+Vector3.UP*0.7
		if label == "entrance":
			camera.position += normal*5.0
			camera.look_at(centre,Vector3.UP)
		else: camera.look_at(camera.position+normal,Vector3.UP)
		for i in 4: await host.get_tree().process_frame
		RenderingServer.force_draw(false)
		var image := viewport.get_texture().get_image()
		check(label+" rendered",OK,image.save_png(sandbox.path_join(label+".png")))
