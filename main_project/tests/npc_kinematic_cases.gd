extends SceneTree
var checks := 0
var failures := []
func _init() -> void: call_deferred("run")
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func box(scene: Node3D, point: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new(); var shape := BoxShape3D.new(); var collider := CollisionShape3D.new()
	shape.size = size; collider.shape = shape; body.add_child(collider); scene.add_child(body); body.position = point
	return body
func run() -> void:
	var scene := Node3D.new(); root.add_child(scene)
	var floor := box(scene,Vector3(0,-0.5,0),Vector3(20,1,20))
	box(scene,Vector3(3,1,-2),Vector3(0.1,2,3))
	box(scene,Vector3(1.5,0.125,3),Vector3(0.8,0.25,2))
	var body := CharacterBody3D.new(); var collider := CollisionShape3D.new(); var shape := CapsuleShape3D.new()
	shape.radius = 0.3; shape.height = 0.85; collider.shape = shape; body.add_child(collider); scene.add_child(body)
	body.position = Vector3(0,0.435,0)
	var motor := preload("res://scripts/move/npc_kinematic_motor.gd").new(); scene.add_child(motor); motor.configure(body,collider,null,{})
	var tuning: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/movement.json")).entries[0].value.surface
	await physics_frame; await physics_frame
	var before := body.position
	var plan := motor.ground_route(before,Vector3(0.1,0,0),tuning)
	check("flat native plan succeeds",true,plan.ok)
	check("planning cannot move the physical body",before,body.position)
	if plan.ok:
		var actual := motor.perform(plan,tuning)
		check("native commitment reports its actual physical pose",body.position,actual.position)
		check("native commitment reaches the qualified route",true,body.position.distance_to(plan.position) < 0.0001)
		check("ordinary native route does not report blockage",false,actual.blocked)
	body.position = Vector3(0,0.435,-2)
	plan = motor.ground_route(body.position,Vector3(4,0,0),tuning)
	check("wall admits safe partial travel",true,plan.ok and plan.position.x < 2.7 and plan.position.x > 2.5)
	check("partial planning is still read-only",Vector3(0,0.435,-2),body.position)
	plan = motor.ground_route(body.position,Vector3(4,0,1),tuning)
	check("native contact permits wall sliding",true,plan.ok and plan.position.x < 2.7 and plan.position.z > -1.2)
	body.position = Vector3(0.5,0.435,3)
	plan = motor.ground_route(body.position,Vector3(0.9,0,0),tuning)
	check("bounded stair plan succeeds",true,plan.ok and plan.position.y > 0.6)
	if plan.ok:
		var actual := motor.perform(plan,tuning)
		check("engine executes the across/up/down stair route",true,actual.position.distance_to(plan.position) < 0.0001)
		check("performed stair pose remains restorable support",true,motor.certify_ground_support(scene.get_world_3d().direct_space_state,actual.position,tuning,0.08).ok)
	body.position = Vector3(9,0.435,5)
	plan = motor.ground_route(body.position,Vector3(2,0,0),tuning)
	check("unsupported ledge cannot authorize travel",false,plan.ok)
	check("rejected ledge leaves exact pose",Vector3(9,0.435,5),body.position)
	box(scene,Vector3(1.5,1.0,3),Vector3(2,0.1,2))
	await physics_frame; await physics_frame
	body.position = Vector3(0.5,0.435,3)
	plan = motor.ground_route(body.position,Vector3(0.9,0,0),tuning)
	check("ceiling prevents climbing onto the stair",true,not plan.ok or plan.position.y < 0.6)
	for i in 14: box(scene,Vector3(0.2+float(i)*0.4,float(i+1)*0.2,-6),Vector3(0.4,float(i+1)*0.4,2))
	await physics_frame; await physics_frame
	body.position = Vector3(-1,0.435,-6)
	var climbed := true; var restorable := true; var performed := true
	for tick in 105:
		plan = motor.ground_route(body.position,Vector3(4.0/60,0,0),tuning)
		if not plan.ok: print({"blocked_tick":tick,"position":body.position,"plan":plan}); climbed = false; break
		var actual := motor.perform(plan,tuning)
		if actual.blocked: print({"partial_tick":tick,"expected":plan.position,"actual":actual.position,"difference":actual.position.distance_to(plan.position)})
		performed = performed and not actual.blocked and actual.position.distance_to(plan.position) <= float(tuning.motion_margin)*3
		var support: Dictionary = motor.certify_ground_support(scene.get_world_3d().direct_space_state,actual.position,tuning,0.08)
		if restorable and not support.ok: print({"first_unrestorable_tick":tick,"position":actual.position,"support":support})
		restorable = restorable and support.ok
	check("native movement repeatedly climbs forty-centimetre treads",true,climbed and body.position.x > 4 and body.position.y > 4)
	check("stair plans agree with actual engine commitments",true,performed)
	check("every performed stair pose has native restore support",true,restorable)
	var ramp := box(scene,Vector3(-4,0.1,4),Vector3(4,0.2,2)); ramp.rotation.z = deg_to_rad(15)
	await physics_frame; await physics_frame
	body.position = Vector3(-4,0.75,4)
	plan = motor.ground_route(body.position,Vector3(0.1,0,0),tuning)
	check("inclined floor uses bounded native following",true,plan.ok and plan.position.y > 0.6)
	floor.position.y -= 3
	await physics_frame; await physics_frame
	body.position = Vector3(0,0.435,7)
	plan = motor.ground_route(body.position,Vector3(0.1,0,0),tuning)
	check("new query observes removed support",false,plan.ok)
	scene.free()
	print(JSON.stringify({"suite":"npc-kinematic","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
