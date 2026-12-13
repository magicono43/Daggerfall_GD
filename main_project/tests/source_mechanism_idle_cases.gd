extends SceneTree
## Actual source triangles and MOVE protocol, with controlled LOC activation.
const Source = preload("res://scripts/move/source_mechanisms.gd")
const Motion = preload("res://scripts/move/mechanism_motion.gd")
var checks := 0
var failures := []
class Enemies extends RefCounted:
	var placement: Node
class Core extends RefCounted:
	var placement: Node
	var enemies := Enemies.new()
	var session := "fixture"
	var current := true
	func snapshot() -> Dictionary: return {"session":session}
	func activity_owner(scope: String, _owner: RefCounted, _source: String, _role: String) -> bool: return current and scope == session
class Assembly extends Node3D:
	var core: RefCounted
	func placement_space(_ticket: Dictionary) -> PhysicsDirectSpaceState3D: return get_world_3d().direct_space_state
class Placement extends Node:
	var _ground_owner: WeakRef
	var _actor: CharacterBody3D
	var _shape: CollisionShape3D
	var pure := true
	func prepared_player_queries() -> bool: return pure
class Ground extends RefCounted:
	var _busy := true
	var mechanisms: RefCounted
	var scope := "fixture"
	var _platform := {}
class Loc extends "res://scripts/loc/mechanisms.gd":
	var valid := true
	func live() -> bool: return valid
	func scope() -> String: return "fixture"
	func _pose(s: Dictionary, progress: float) -> Transform3D: return Transform3D(Basis.IDENTITY,s.rest+Vector3.UP*progress*0.1)
class LegacySource extends "res://scripts/move/source_mechanisms.gd":
	var calls := 0
	func mechanism_sample(context: Dictionary, delta: float) -> Dictionary:
		calls += 1
		return super.mechanism_sample(context,delta)
class RetiringProvider extends RefCounted:
	var core: RefCounted
	var helper: RefCounted
	var reentrant := {}
	func mechanism_idle(_context: Dictionary) -> bool:
		reentrant = helper.prepare(1,1,0.02)
		core.session = "replacement"
		return true
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func _init() -> void: call_deferred("run")
func proof(provider: RefCounted, helper: RefCounted) -> bool:
	helper._busy = true
	var result: bool = provider.mechanism_idle({"session":"fixture"})
	helper._busy = false
	return result
func run() -> void:
	var assembly := Assembly.new(); root.add_child(assembly)
	var core := Core.new(); assembly.core = core
	var placement := Placement.new(); assembly.add_child(placement); core.placement = placement
	var ground := Ground.new(); placement._ground_owner = weakref(ground)
	var helper := Motion.new(); ground.mechanisms = helper
	helper.core = core; helper.scope = "fixture"; helper.source = "fixture-motion"; helper.policy = {"shape":"source-mesh-group"}
	var loc := Loc.new(); assembly.add_child(loc); loc.set_physics_process(false); loc.assembly = assembly
	var player := CharacterBody3D.new(); assembly.add_child(player); player.collision_layer = 0; player.position = Vector3(10,2,10)
	var player_shape := CollisionShape3D.new(); player.add_child(player_shape); player_shape.shape = CapsuleShape3D.new(); player_shape.shape.radius = 0.4; player_shape.shape.height = 1.8
	placement._actor = player; placement._shape = player_shape
	var mesh := Node3D.new(); assembly.add_child(mesh)
	var body := StaticBody3D.new(); mesh.add_child(body)
	var collision := CollisionShape3D.new(); body.add_child(collision)
	var triangles := ConcavePolygonShape3D.new(); var box_mesh := BoxMesh.new(); box_mesh.size = Vector3.ONE*2
	triangles.set_faces(box_mesh.get_faces()); triangles.set_meta("climb_pristine",true); collision.shape = triangles
	var box := BoxShape3D.new(); box.size = Vector3.ONE*2
	var state := {"key":"member","node":mesh,"body":body,"collision":collision,"rest":Vector3.ZERO,"box":box,"centre":Vector3.ZERO,"motion":{},"open":false,"blocked":false,"definition":"fixture-motion","link":"","sweep_contacts":[],"motion_definition":{"family":"translation","policy":"fixture-policy","amount":0.1,"duration":0.1,"label":"fixture lift"}}
	state.revision = 0
	state.motion_definition.axis = [0,1,0]
	state.motion_definition.link_timing = "activation"
	loc._states.member = state
	loc.ticket = {"request":{"layout":"fixture-layout"}}
	loc.definition = "fixture-definition"
	loc.plan = loc.Plan.build([{"key":"member","link":"","motion":state.motion_definition}],"fixture-layout")
	var provider := Source.new(loc); loc.motion_provider = provider; helper.provider = weakref(provider)
	var admitted: Dictionary = provider.prepare_geometry()
	check("actual source geometry admitted",true,admitted.ok)
	if not admitted.ok:
		assembly.free()
		quit(1)
		return
	await physics_frame; await physics_frame
	var checkpoint: Dictionary = provider.mechanism_checkpoint()
	provider.measure_motion = true
	var idle: Dictionary = helper.prepare(1,1,0.02)
	check("remote idle group produces no motion work",[true,true],[idle.ok,idle.sample.is_empty()])
	check("qualified idle avoids even discarded proposals",0,provider.costs.get("calls",0))
	check("idle proof does not create a proposal or cursor",[true,0,0],[provider.proposal.is_empty(),provider.revision,provider.acknowledged])
	check("idle leaves native checkpoint unchanged",true,provider.mechanism_checkpoint_current(checkpoint))
	var ray := PhysicsRayQueryParameters3D.create(Vector3(0,4,0),Vector3(0,-4,0),1)
	check("unsampled native source remains solid",body,assembly.get_world_3d().direct_space_state.intersect_ray(ray).get("collider"))
	state.motion = {"from":0.0,"to":1.0,"elapsed":0.0,"duration":0.1}
	for index in range(5):
		var moving: Dictionary = helper.prepare(index+1,index+1,0.02)
		check("activation immediately supplies current motion "+str(index),[true,false],[moving.ok,moving.get("sample",{}).is_empty()])
		if not moving.ok: break
		check("normal motion commits through existing protocol "+str(index),true,helper.commit(moving.sample).ok)
	check("ordinary endpoint finishes exact source motion",[true,true],[state.open,state.motion.is_empty()])
	check("activation produced and committed actual motion work",true,provider.costs.get("calls",0) > 0 and provider.costs.get("commit_calls",0) > 0)
	provider.measure_motion = false
	provider.costs.clear()
	check("completed motion can become idle without losing checkpoint",[true,true],[helper.prepare(6,6,0.02).sample.is_empty(),not provider.mechanism_checkpoint().is_empty()])
	player.global_position = Vector3(0,2.0005,0)
	var near: Dictionary = helper.prepare(7,7,0.02)
	check("near capsule retains full support and collision sample",[true,false],[near.ok,near.get("sample",{}).is_empty()])
	if near.ok: check("near stationary sample acknowledges normally",true,helper.commit(near.sample).ok)
	player.global_position = Vector3(10,2,10)
	ground._platform = {"support":"current-platform"}
	check("existing ground support cannot skip",false,proof(provider,helper)); ground._platform.clear()
	helper.attachment = {"support":"current-platform"}
	var attached: Dictionary = helper.prepare(8,8,0.02)
	check("existing relative attachment retains normal sample",[true,false],[attached.ok,attached.get("sample",{}).is_empty()])
	if attached.ok: helper.commit(attached.sample)
	helper.attachment.clear()
	loc.chains = {"pending":{"members":["member"],"age":0.0}}
	check("pending linked completion cannot skip",false,proof(provider,helper)); loc.chains.clear()
	provider.acknowledged -= 1
	check("unacknowledged source cursor cannot skip",false,proof(provider,helper)); provider.acknowledged = provider.revision
	helper.pending_commit = {"pending":true}
	check("outstanding MOVE acknowledgement still blocks prepare",false,helper.prepare(9,9,0.02).ok); helper.pending_commit.clear()
	helper.reconstruction_required = true
	var reconstruct: Dictionary = helper.prepare(9,9,0.02)
	check("reconstruction cannot use idle shortcut",[true,false],[reconstruct.ok,reconstruct.get("sample",{}).is_empty()])
	helper.reconstruction_required = false
	if reconstruct.ok: helper.commit(reconstruct.sample)
	placement.pure = false
	check("custom player query dispatch cannot be bypassed",false,proof(provider,helper)); placement.pure = true
	var changed: Transform3D = body.global_transform; changed.origin.x += 0.02
	PhysicsServer3D.body_set_state(body.get_rid(),PhysicsServer3D.BODY_STATE_TRANSFORM,changed)
	check("native collision drift rejects full prepare",false,helper.prepare(10,10,0.02).ok)
	PhysicsServer3D.body_set_state(body.get_rid(),PhysicsServer3D.BODY_STATE_TRANSFORM,body.global_transform); provider.proposal.clear()
	collision.shape = triangles.duplicate(); collision.shape.set_meta("climb_pristine",true)
	check("replacement collision resource rejects full prepare",false,helper.prepare(10,10,0.02).ok); collision.shape = triangles; provider.proposal.clear()
	collision.disabled = true
	check("disabled geometry cannot skip",false,proof(provider,helper)); collision.disabled = false
	mesh.position.x += 0.02; mesh.force_update_transform(); body.force_update_transform()
	check("changed scene transform cannot skip",false,proof(provider,helper))
	mesh.position.x -= 0.02; mesh.force_update_transform(); body.force_update_transform()
	PhysicsServer3D.body_set_state(body.get_rid(),PhysicsServer3D.BODY_STATE_TRANSFORM,body.global_transform)
	loc.valid = false
	check("retired layout cannot supply idle proof",false,proof(provider,helper)); loc.valid = true
	var legacy := LegacySource.new(loc); loc.motion_provider = legacy; helper.provider = weakref(legacy); helper.previous.clear()
	check("custom source uses original admission",true,legacy.prepare_geometry().ok)
	var fallback: Dictionary = helper.prepare(11,11,0.02)
	check("custom source retains original sample dispatch",[true,false,1],[fallback.ok,fallback.get("sample",{}).is_empty(),legacy.calls])
	if fallback.ok: check("custom source still commits",true,helper.commit(fallback.sample).ok)
	var retiring := RetiringProvider.new(); retiring.core = core; retiring.helper = helper; helper.provider = weakref(retiring)
	check("scope replacement during optional proof rejects",false,helper.prepare(12,12,0.02).ok)
	check("optional idle callback cannot reenter MOVE",false,retiring.reentrant.ok)
	helper.provider = null; helper.core = null; retiring.helper = null; retiring.core = null; core.placement = null
	assembly.free()
	print(JSON.stringify({"suite":"source-mechanism-idle","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
