extends SceneTree
## Controlled solids isolate production capsule/contact solver from skill RNG.
const Authority = preload("res://scripts/move/placement_authority.gd")
const Surface = preload("res://scripts/move/climb_surface.gd")
class Locations extends Node:
	func placement_space(_ticket: Dictionary) -> PhysicsDirectSpaceState3D: return get_viewport().world_3d.direct_space_state
	func climb_surface(_ticket: Dictionary, hit: Dictionary) -> Dictionary:
		var body: Variant = hit.get("collider")
		return {"ok":true,"record":{"fixture":str(body.name)},"definition":"a".repeat(64)} if body is StaticBody3D else {"ok":false}
	func climb_contact(ticket: Dictionary, hit: Dictionary, center: Vector3, radius: float, wall_y: float) -> Dictionary:
		var collision: CollisionShape3D = hit.collider.shape_owner_get_owner(hit.collider.shape_find_owner(int(hit.shape)))
		var index: RefCounted = collision.get_meta("index",null)
		if index == null: return {}
		var contact: Dictionary = index.nearest(center,radius,collision.global_transform,wall_y)
		if not contact.is_empty():
			var identity := climb_surface(ticket,hit); contact.record = identity.record; contact.definition = identity.definition
		return contact
var a: Node3D
var locations: Node
var policy: Dictionary
var checks := []
func _initialize() -> void: call_deferred("run")
func check(label: String, pass_value: bool, detail: Variant = null) -> void:
	checks.append({"label":label,"ok":pass_value,"detail":str(detail)})
	print("PASS " if pass_value else "FAIL ",label," ",detail if detail != null else "")
func box(label: String, position: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new(); body.name = label; body.position = position
	var shape := BoxShape3D.new(); shape.size = size
	var collision := CollisionShape3D.new(); collision.shape = shape; body.add_child(collision); root.add_child(body)
	var mesh := BoxMesh.new(); mesh.size = size
	collision.set_meta("index",preload("res://scripts/loc/climb_mesh.gd").new(mesh.get_faces()))
	return body
func course(label: String, surface: RefCounted, start: Vector3, toward: Vector3, sign_value: float, distance: float) -> Dictionary:
	var position := start; var contact: Dictionary = surface.probe(position,toward)
	check(label+" initial contact",not contact.is_empty(),contact)
	if contact.is_empty(): return {}
	var normals := {}; var spent := 0.0; var blocked := false; var safe := true
	for i in int(ceil(distance/0.02)):
		var part: Dictionary = surface.follow(position,contact,Vector2(sign_value,0),minf(0.02,distance-spent))
		if part.distance < 0.0001:
			blocked = true
			var sphere := SphereShape3D.new(); sphere.radius = 0.365
			print("BLOCK CONTACT ",position," support ",contact," rest ",surface.space.get_rest_info(a._query(sphere,position,0.0))," raw probe ",surface.probe(position,-contact.normal))
			var found: Dictionary = surface.probe(position,-contact.normal)
			var mid: Vector3 = (contact.point+found.point)*0.5
			var norm: Vector3 = (contact.normal+found.normal).normalized()
			print("JOIN ",surface.connected(contact,found,position)," witness ",surface.ray(mid+norm*0.365,mid-norm*0.05)," midpoint ",mid)
			break
		safe = safe and surface.clear(part.position) and part.distance <= 0.020001
		position = part.position; contact = part.contact; spent += part.distance
		normals[str(Vector3(snappedf(contact.normal.x,0.1),0,snappedf(contact.normal.z,0.1)))] = true
	check(label+" completes bounded route",not blocked and spent > distance-0.05,{"position":position,"spent":spent,"contact":contact})
	check(label+" all committed volumes clear and speed bounded",safe)
	return {"position":position,"contact":contact,"spent":spent,"normals":normals.size()}
func leaning_corner(surface: RefCounted, gap: float) -> void:
	# Two inward-leaning planes on ONE collider. Removing the middle strip
	# leaves both mathematical planes and the initial contacts unchanged.
	var bottom := Vector3(7,0,-40)
	var top := bottom+Vector3(1.025,6.4,0.175)
	var first := Vector3(0.21,0,-0.98).normalized()
	var second := Vector3(0.622165,0,0.775515).normalized()
	var points := PackedVector3Array()
	for axis: Vector3 in [first,second]:
		var start := bottom+axis*gap
		var end := bottom+axis*4
		var high := top+axis*gap
		var far := top+axis*4
		points.append_array(PackedVector3Array([start,end,high,end,far,high]))
	var wall := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var mesh := ConcavePolygonShape3D.new()
	mesh.set_faces(points)
	mesh.backface_collision = true
	collision.shape = mesh
	collision.set_meta("index",preload("res://scripts/loc/climb_mesh.gd").new(points))
	wall.add_child(collision)
	root.add_child(wall)
	await physics_frame
	await physics_frame
	var normal := first.cross(top-bottom).normalized()
	var position := bottom.lerp(top,0.56)+first*1.25+normal*0.312-Vector3.UP*0.6
	var held: Dictionary = surface.probe(position,-normal)
	var ready: bool = surface.clear(position) and not held.is_empty() and absf(held.offset-0.6) < 0.001
	check("leaning upper-cap approach, cut "+str(gap),ready,held)
	if not ready:
		wall.free()
		return
	var safe := true
	var peak := 0
	var rounded := 0
	var switches := 0
	var stopped := false
	for tick in 100:
		surface.work = Surface.Work.new()
		var travel: Dictionary = surface.follow(position,held,Vector2.LEFT,0.024613)
		peak = maxi(peak,surface.work.attempts)
		rounded += surface.work.rounded
		if travel.contact.normal.dot(held.normal) < 0.95: switches += 1
		held = travel.contact
		position = travel.position
		safe = safe and surface.clear(position) and travel.distance <= 0.024614
		if travel.blocked:
			stopped = true
			break
	surface.work = null
	var detail := {"pose":position,"peak":peak,"rounded":rounded,"changes":switches}
	if gap > 0:
		check("infinite planes cannot bridge missing angled seam",safe and switches == 0 and held.normal.dot(normal) > 0.999 and stopped,detail)
		surface.work = Surface.Work.new()
		var blocked: Dictionary = surface.follow(position,held,Vector2.LEFT,0.024613)
		check("cut seam stays blocked without repeated shortening",blocked.blocked and blocked.distance == 0.0 and surface.work.attempts <= 3,[surface.work.attempts,surface.work.rays,blocked])
		surface.work = null
	else:
		check("one smooth change across leaning faces",safe and not stopped and switches == 1 and position.z > -39.4,detail)
		check("no repeated shortening on unobstructed tangent",peak <= 4,detail)
	wall.free()

func run() -> void:
	locations = Locations.new(); root.add_child(locations)
	a = Authority.new(); a.assembly = locations; a._state = {"ticket":{}}; root.add_child(a)
	policy = JSON.parse_string(FileAccess.get_file_as_string("res://content/move/climb.json")).entries[0].value
	var pillar := box("square",Vector3(0,4,0),Vector3(4,8,4))
	await physics_frame; await physics_frame
	var surface := Surface.new(a); surface.prepare({"radius":0.3,"height":1.8,"margin":0.001},policy)
	await leaning_corner(surface,0.0)
	await leaning_corner(surface,0.08)
	var perimeter := 16.0+TAU*(0.3+float(policy.gap))
	var collar := StaticBody3D.new(); collar.name = "collar"
	var bevel_points := PackedVector3Array([Vector3(97,0,2),Vector3(103,0,2),Vector3(103,0.8,1.6),Vector3(97,0,2),Vector3(103,0.8,1.6),Vector3(97,0.8,1.6)])
	var bevel_shape := CollisionShape3D.new(); var bevel := ConcavePolygonShape3D.new(); bevel.set_faces(bevel_points); bevel.backface_collision = true; bevel_shape.shape = bevel
	bevel_shape.set_meta("index",preload("res://scripts/loc/climb_mesh.gd").new(bevel_points)); collar.add_child(bevel_shape); root.add_child(collar)
	var shaft := box("shaft",Vector3(100,4.4,-0.4),Vector3(6,7.2,4))
	await physics_frame; await physics_frame
	var collar_pose := Vector3(100,1.4,1.938)
	var collar_contact: Dictionary = surface.probe(collar_pose,Vector3.FORWARD)
	check("collar approach starts with clear standing capsule",surface.clear(collar_pose),collar_contact)
	var collar_start := collar_pose; var collar_safe := true
	for frame in 100:
		if collar_contact.is_empty(): collar_safe = false; break
		var part: Dictionary = surface.follow(collar_pose,collar_contact,Vector2(0,-1),0.016)
		collar_safe = collar_safe and surface.clear(part.position) and part.distance <= 0.016001
		collar_pose = part.position; collar_contact = part.contact
	check("limiting lower collar contact reaches shaft",collar_safe and collar_pose.y > 2.7,{"from":collar_start,"to":collar_pose,"contact":collar_contact})
	for frame in 100:
		var part: Dictionary = surface.follow(collar_pose,collar_contact,Vector2(0,1),0.016)
		collar_safe = collar_safe and surface.clear(part.position) and part.distance <= 0.016001
		collar_pose = part.position; collar_contact = part.contact
	check("shaft descends through collar with bounded clearance",collar_safe and collar_pose.y < 1.6,collar_pose)
	collar.free(); shaft.free()
	var lower_wall := box("lower-wall",Vector3(120,1,-0.5),Vector3(6,2,1))
	var upper_wall := box("upper-wall",Vector3(120,3.1,-0.5),Vector3(6,2,1))
	await physics_frame; await physics_frame
	var split_pose := Vector3(120,2.05,0.312)
	var lower_contact: Dictionary = surface.probe(split_pose,Vector3.FORWARD,{},[-0.3])
	var upper_contact: Dictionary = surface.probe(split_pose,Vector3.FORWARD,{},[0.3])
	check("height resampling cannot bridge disconnected vertical gap",not lower_contact.is_empty() and not upper_contact.is_empty() and not surface.sample_bridge(split_pose,lower_contact,upper_contact))
	lower_wall.free(); upper_wall.free()
	for separation: float in [0.302,0.325,0.345,0.363]:
		var position := Vector3(0,4,2+separation)
		var contact: Dictionary = surface.probe(position,Vector3.FORWARD)
		var start := position
		var safe := not contact.is_empty()
		for frame in 60:
			if contact.is_empty(): break
			var part: Dictionary = surface.follow(position,contact,Vector2(0,-1),0.016)
			safe = safe and surface.clear(part.position) and part.distance <= 0.016001
			position = part.position; contact = part.contact
		check("reachable grip closes bounded separation "+str(separation),safe and position.y > start.y+0.7,{"from":start,"to":position})
	for sign_value: float in [-1.0,1.0]:
		var start := Vector3(0,4,2.312)
		var result := course("square circuit "+str(sign_value),surface,start,Vector3.FORWARD,sign_value,perimeter)
		if not result.is_empty():
			check("full square circuit returns "+str(sign_value),result.position.distance_to(start) < 0.12,result)
			check("square uses radial corner normals "+str(sign_value),result.normals > 12,result.normals)
	var front := box("front",Vector3(20,4,-0.5),Vector3(10,8,1))
	var side := box("side",Vector3(25.5,4,5),Vector3(1,8,10))
	await physics_frame; await physics_frame
	course("distinct collider concave 90",surface,Vector3(23,4,0.312),Vector3.FORWARD,1.0,5.0)
	course("distinct collider concave reverse",surface,Vector3(24.688,4,3),Vector3.RIGHT,-1.0,5.0)
	var facets := StaticBody3D.new(); facets.name = "facets"; facets.position = Vector3(40,4,0)
	var mesh := CylinderMesh.new(); mesh.height = 8; mesh.top_radius = 2; mesh.bottom_radius = 2; mesh.radial_segments = 8
	var collision := CollisionShape3D.new(); var poly := ConcavePolygonShape3D.new(); poly.set_faces(mesh.get_faces()); collision.shape = poly
	collision.set_meta("index",preload("res://scripts/loc/climb_mesh.gd").new(mesh.get_faces())); facets.add_child(collision); root.add_child(facets)
	await physics_frame; await physics_frame
	for sign_value: float in [-1.0,1.0]:
		var result := course("faceted pillar circuit "+str(sign_value),surface,Vector3(40,4,2.312),Vector3.FORWARD,sign_value,8*4*sin(PI/8)+TAU*0.312)
		check("faceted full circuit returns "+str(sign_value),not result.is_empty() and result.position.distance_to(Vector3(40,4,2.312)) < 0.15,result)
	var gap_left := box("gap-left",Vector3(58,4,-0.5),Vector3(4,8,1))
	var gap_right := box("gap-right",Vector3(62.1,4,-0.5),Vector3(4,8,1))
	await physics_frame; await physics_frame
	var left := surface.probe(Vector3(59.99,4,0.312),Vector3.FORWARD)
	var right := surface.probe(Vector3(60.11,4,0.312),Vector3.FORWARD)
	check("unconnected coplanar gap never grants continuation",not left.is_empty() and not right.is_empty() and not surface.connected(left,right,Vector3(60.05,4,0.312)))
	var split_left := box("split-left",Vector3(79,4,0),Vector3(2,8,4))
	var split_right := box("split-right",Vector3(81,4,0),Vector3(2,8,4))
	await physics_frame; await physics_frame
	for sign_value: float in [-1.0,1.0]:
		var start := Vector3(79,4,2.312)
		var result := course("distinct collider exposed circuit "+str(sign_value),surface,start,Vector3.FORWARD,sign_value,perimeter)
		check("split solid full circuit returns "+str(sign_value),not result.is_empty() and result.position.distance_to(start) < 0.12,result)
	var diagonal := Vector3(0,4,2.312)
	var diagonal_contact: Dictionary = surface.probe(diagonal,Vector3.FORWARD)
	var diagonal_safe := true
	for i in 250:
		var result: Dictionary = surface.follow(diagonal,diagonal_contact,Vector2(1,-0.5),0.02)
		diagonal_safe = diagonal_safe and surface.clear(result.position) and result.distance <= 0.020001
		diagonal = result.position; diagonal_contact = result.contact
	check("diagonal crosses outside corner with bounded full capsule",diagonal_safe and diagonal.y > 5.0 and absf(diagonal_contact.normal.x) > 0.7,diagonal)
	var ceiling := box("ceiling",Vector3(0,5,3),Vector3(6,0.1,4))
	await physics_frame; await physics_frame
	var contact: Dictionary = surface.probe(Vector3(0,4,2.312),Vector3.FORWARD)
	var rise: Dictionary = surface.follow(Vector3(0,4,2.312),contact,Vector2(0,-1),0.5)
	check("ceiling blocks full standing capsule while preserving support",rise.blocked and surface.clear(rise.position) and not rise.contact.is_empty() and rise.position.y < 4.1)
	surface.work = Surface.Work.new()
	var blocked: Dictionary = surface.follow(rise.position,rise.contact,Vector2.UP,0.024613)
	check("blocked tangent exits at each sample",blocked.blocked and blocked.distance == 0 and surface.work.attempts <= 3,surface.work.attempts)
	surface.work = null
	ceiling.free(); facets.free(); gap_left.free(); gap_right.free(); split_left.free(); split_right.free()
	await physics_frame
	await physics_frame
	var resumed: Dictionary = surface.follow(rise.position,rise.contact,Vector2.UP,0.024613)
	check("removing obstruction wakes same held intent immediately",not resumed.blocked and resumed.distance > 0.0246)
	pillar.free(); front.free(); side.free(); a.free(); locations.free()
	var output := JSON.stringify({"ok":checks.all(func(c): return c.ok),"checks":checks},"\t")
	var path := "res://tests/.checks/climb-surface-result.json"
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--climb-surface-report="): path = argument.trim_prefix("--climb-surface-report=")
	var file := FileAccess.open(path,FileAccess.WRITE); file.store_string(output); file.close()
	quit(0 if checks.all(func(c): return c.ok) else 1)
