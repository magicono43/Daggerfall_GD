extends "res://tests/enemy_pose_snapshot_cases.gd"
## A moving minority must not rebuild every resident's detached physical pose.
class CountedPlacement extends PosePlacement:
	var requested_actors: Array = []
	func sensory_poses(scope: String, requested: Dictionary) -> Dictionary:
		requested_actors = requested.keys()
		return super.sensory_poses(scope,requested)
func run() -> void:
	var scene := Node3D.new(); root.add_child(scene)
	var geometry := PoseGeometry.new(); scene.add_child(geometry)
	var core := PoseOwners.new(); core.enemies = Directory.new()
	var owner := CountedPlacement.new(); scene.add_child(owner); owner.bind(core,geometry); core.enemies.placement = owner
	var visuals := preload("res://scripts/av/enemy_visuals.gd").new(); scene.add_child(visuals); visuals.set_process(false); visuals.core = core; visuals._scope = "course"
	for index in 35:
		var id := "enemy-"+str(index)
		var body := CharacterBody3D.new(); var collider := CollisionShape3D.new(); var shape := CapsuleShape3D.new()
		shape.radius = 0.3; shape.height = 0.85; collider.shape = shape; body.add_child(collider); owner.add_child(body); body.position = Vector3(index*2,0.44,0)
		var motor := preload("res://scripts/move/actor_motor.gd").new(); motor.configure(body,collider,null,{})
		owner._bodies[id] = {"node":body,"motor":motor,"body":{"radius":0.3,"height":0.85},"session":"course","layout_ticket":{"id":1},"position":body.position,"sequence":0,"last":{}}
		owner._invalidate_pose(id)
		var visual := Node3D.new(); visuals.add_child(visual)
		visuals.instances[id] = {"binding":{"layout_ticket":{"id":1}},"root":visual}
	var first: Dictionary = visuals._poses()
	check("first presentation reads all 35 residents",35,owner.requested_actors.size())
	var count := owner.reads; visuals._poses()
	check("unchanged draw performs no body batch",count,owner.reads)
	owner._commit_motion(owner._bodies["enemy-0"],{"actor":"enemy-0","sequence":1,"forward":Vector3.RIGHT},{"ok":false},{})
	var next: Dictionary = visuals._poses()
	check("one changed body refreshes only that body",["enemy-0"],owner.requested_actors)
	check("blocked turn remains current",Vector3.RIGHT,next["enemy-0"].forward)
	check("unchanged peer retains exact pose",first["enemy-34"],next["enemy-34"])
	var requested := visuals._requested_poses()
	var versions: Dictionary = owner.presentation_versions("course",requested)
	versions["enemy-0"] = -99
	check("generation projection is detached",true,owner.presentation_versions("course",requested)["enemy-0"] >= 0)
	for index in 5:
		var id := "enemy-"+str(index)
		owner._commit_motion(owner._bodies[id],{"actor":id,"sequence":2,"forward":Vector3.BACK},{"ok":false},{})
	visuals._poses()
	check("five changed bodies exclude the 30 stationary residents",5,owner.requested_actors.size())
	check("changed subset contains all five",true,range(5).all(func(i): return owner.requested_actors.has("enemy-"+str(i))))
	for actor: String in visuals.instances:
		check("incremental pose equals independent live owner "+actor,owner.sensory_pose("course",actor,{"id":1}),visuals._poses()[actor])
	owner.remove("course","enemy-3"); visuals._poses()
	check("removal refreshes only the missing body",["enemy-3"],owner.requested_actors)
	check("missing body cannot retain a living pose",false,visuals._poses()["enemy-3"].ok)
	check("body removal releases its generation",false,owner._pose_versions.has("enemy-3"))
	geometry.revision += 1; visuals._poses()
	check("location replacement revalidates every binding",35,owner.requested_actors.size())
	core.version += 1; visuals._poses()
	check("CORE transition revalidates every binding",35,owner.requested_actors.size())
	owner._commit_motion(owner._bodies["enemy-1"],{"actor":"enemy-1","sequence":3,"forward":Vector3.RIGHT},{"ok":false},{})
	owner.during_read = func(): owner._commit_motion(owner._bodies["enemy-2"],{"actor":"enemy-2","sequence":3,"forward":Vector3.RIGHT},{"ok":false},{})
	visuals._poses()
	check("mid-read peer change cannot publish partial stale cache",{},visuals._pose_stamp)
	visuals._poses()
	check("subsequent read catches changed peer",Vector3.RIGHT,visuals._poses()["enemy-2"].forward)
	check("stamp fences the current physical world",owner.get_world_3d().get_instance_id(),owner.presentation_stamp("course").world)
	owner.position += Vector3.RIGHT*2
	check("parent-frame movement refreshes stationary peers",owner.sensory_pose("course","enemy-34",{"id":1}),visuals._poses()["enemy-34"])
	check("parent-frame movement refreshes all bindings",35,owner.requested_actors.size())
	owner.rotation.y = 0.2
	check("parent-frame rotation refreshes world facing",owner.sensory_pose("course","enemy-34",{"id":1}).forward,visuals._poses()["enemy-34"].forward)
	visuals.retire_scope("course")
	check("retirement releases per-body AV versions",{},visuals._pose_versions)
	for actor: String in owner._bodies.keys(): owner.remove("course",actor)
	check("MOVE retirement releases per-body versions",{},owner._pose_versions)
	scene.free()
	print(JSON.stringify({"suite":"enemy-pose-incremental","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
