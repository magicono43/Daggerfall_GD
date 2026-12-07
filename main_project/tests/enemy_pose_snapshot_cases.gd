extends "res://tests/npc_direct_motion_cases.gd"
## Reuse is bounded by current MOVE/LOC/CORE state, never by a timer.
class Gates extends RefCounted:
	var safe := true
class Terminal extends RefCounted:
	func terminal_projection(_scope: String, _actor: String) -> Dictionary: return {"dead":true}
class PoseOwners extends Owners:
	var gates := Gates.new()
	var actors := Terminal.new()
	var corpses := RefCounted.new()
	var version := 1
	var held := false
	var ready := true
	func snapshot() -> Dictionary: return {"ready":ready,"session":"course","version":version}
	func busy() -> bool: return held
class PoseGeometry extends Geometry:
	var revision := 1
	var available := true
	func presentation_stamp(scope: String) -> Dictionary: return {"revision":revision} if available and scope == "course" else {}
	func placement_space(_ticket: Dictionary) -> PhysicsDirectSpaceState3D: return get_viewport().find_world_3d().direct_space_state
class PosePlacement extends Placement:
	var reads := 0
	var during_read: Callable
	func sensory_poses(scope: String, requested: Dictionary) -> Dictionary:
		reads += 1
		var result := super.sensory_poses(scope,requested)
		if during_read.is_valid():
			var callback := during_read; during_read = Callable(); callback.call()
		return result
class LegacyPlacement extends Node3D:
	var reads := 0
	func sensory_pose(_scope: String, _actor: String, _ticket: Dictionary) -> Dictionary:
		reads += 1; return {"ok":false}
class Registry extends RefCounted:
	var content := 1
	func content_ticket() -> int: return content
class Classic extends RefCounted:
	var available := true
	func ready() -> bool: return available
class Layouts extends RefCounted:
	var classic := Classic.new()
class LocationCore extends RefCounted:
	var active := true
	func layout_request_current(_scope: String, _request: Dictionary) -> bool: return active
func run() -> void:
	var scene := Node3D.new(); root.add_child(scene)
	box(scene,Vector3(0,-0.5,0),Vector3(40,1,40))
	var geometry := PoseGeometry.new(); scene.add_child(geometry)
	var core := PoseOwners.new(); core.enemies = Directory.new()
	var owner := PosePlacement.new(); scene.add_child(owner); owner.bind(core,geometry); core.enemies.placement = owner
	var body := CharacterBody3D.new(); var collider := CollisionShape3D.new(); var shape := CapsuleShape3D.new()
	shape.radius = 0.3; shape.height = 0.85; collider.shape = shape; body.add_child(collider); scene.add_child(body); body.position = Vector3(0,0.44,0)
	var motor := preload("res://scripts/move/actor_motor.gd").new(); motor.configure(body,collider,null,{})
	var state := {"node":body,"motor":motor,"body":{"radius":0.3,"height":0.85},"session":"course","layout_ticket":{"id":1},"position":body.position,"sequence":0,"last":{}}
	owner._bodies.enemy = state
	var visuals := preload("res://scripts/av/enemy_visuals.gd").new(); scene.add_child(visuals); visuals.set_process(false); visuals.core = core; visuals._scope = "course"
	visuals.instances.enemy = {"binding":{"layout_ticket":{"id":1}},"root":Node3D.new()}; visuals.add_child(visuals.instances.enemy.root)
	var first: Dictionary = visuals._poses(); visuals._poses()
	check("physics/render share unchanged detached poses",1,owner.reads)
	check("cached pose matches independent owner snapshot",owner.sensory_pose("course","enemy",{"id":1}),first.enemy)
	var request := {"actor":"enemy","sequence":1,"forward":Vector3.RIGHT}
	owner._commit_motion(state,request,{"ok":false},{})
	check("blocked heading change invalidates immediately",Vector3.RIGHT,visuals._poses().enemy.forward)
	check("heading invalidation performs one new batch",2,owner.reads)
	owner._commit_motion(state,request,{"ok":false},{})
	visuals._poses(); check("identical blocked pose preserves reuse",2,owner.reads)
	var tuning: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/movement.json")).entries[0].value.surface
	await physics_frame; await physics_frame
	check("resize uses actual owner interface",true,owner.clearance(core,"course","enemy",{"id":1},0.6,tuning).ok)
	check("shape change refreshes snapshot",true,is_equal_approx(0.6,visuals._poses().enemy.shape.height))
	request = {"session":"course","actor":"enemy","layout_ticket":{"id":1},"sequence":2,"from":body.position,"motion":Vector3.RIGHT*0.1,"forward":Vector3.RIGHT,"mode":"ground"}
	check("ordinary movement commits",true,owner.advance_actor(core,request,tuning).ok)
	check("motion refreshes current position",body.global_position,visuals._poses().enemy.position)
	for key in ["version","held","ready"]:
		var before := owner.reads
		if key == "version": core.version += 1
		elif key == "held": core.held = true
		else: core.ready = false
		visuals._poses(); check("CORE "+key+" invalidates snapshot",before+1,owner.reads)
		core.held = false; core.ready = true
	visuals._poses(); core.gates.safe = false; visuals._poses()
	check("unsafe scope cannot retain a shortcut",{},visuals._pose_stamp); core.gates.safe = true
	visuals._poses(); geometry.revision += 1; var before := owner.reads; visuals._poses()
	check("location generation invalidates snapshot",before+1,owner.reads)
	geometry.available = false; visuals._poses(); check("unavailable geometry releases shortcut",{},visuals._pose_stamp); geometry.available = true
	visuals._poses(); visuals._corpse_changed({}); check("remains event releases snapshot",{},visuals._pose_snapshot)
	owner.during_read = func(): geometry.revision += 1
	visuals._poses(); check("mid-read owner change cannot publish shortcut",{},visuals._pose_stamp)
	visuals._poses(); visuals.retry(); check("explicit retry releases snapshot",{},visuals._pose_snapshot)
	owner.during_read = func(): visuals._corpse_changed({})
	visuals._poses(); check("mid-read binding callback cannot publish shortcut",{},visuals._pose_stamp)
	visuals._poses(); before = owner.reads
	check("death captures current pose",true,owner.capture_death(core.corpses,"course","enemy",{"id":1}).ok)
	visuals._poses(); check("collision retirement changes generation",before+1,owner.reads)
	owner.remove("course","enemy")
	check("body removal cannot leave a cached living pose",false,visuals._poses().enemy.ok)
	var legacy := LegacyPlacement.new(); scene.add_child(legacy); core.enemies.placement = legacy
	visuals._poses(); visuals._poses(); check("unstamped legacy providers always read fresh",2,legacy.reads)
	visuals.retire_scope("course"); check("scope retirement releases cached projection",{},visuals._pose_snapshot)
	var location := preload("res://scripts/loc/dungeon_assembly.gd").new()
	location.registry = Registry.new(); location.layouts = Layouts.new(); location.core = LocationCore.new()
	location._committed = {"ticket":{"serial":1,"request":{"content_ticket":1,"core_ticket":{}}},"activation_session":"course","geometry_version":"geometry","activation_version":"activation"}
	check("real LOC establishes a small current stamp",false,location.presentation_stamp("course").is_empty())
	check("wrong LOC scope cannot reuse poses",{},location.presentation_stamp("other"))
	location.registry.content += 1
	check("content replacement invalidates real LOC stamp",{},location.presentation_stamp("course")); location.registry.content = 1
	location.layouts.classic.available = false
	check("source loss invalidates real LOC stamp",{},location.presentation_stamp("course")); location.layouts.classic.available = true
	location.core.active = false
	check("retired activation invalidates real LOC stamp",{},location.presentation_stamp("course"))
	location.free()
	scene.free()
	print(JSON.stringify({"suite":"enemy-pose-snapshot","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
