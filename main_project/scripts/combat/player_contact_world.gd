extends RefCounted
## Production adapter: MOVE physical/resolved aim, NPC roster, CHAR living state,
## LOC collision classification. No scene-name, opacity or action-code guessing.
var _core: WeakRef
var _view: WeakRef
var core: RefCounted:
	get: return _core.get_ref()
var view: RefCounted:
	get: return _view.get_ref()
var placement: Node3D
var assembly: Node
func _init(lifecycle: RefCounted, resolved_view: RefCounted, body: Node3D, locations: Node) -> void:
	_core = weakref(lifecycle); _view = weakref(resolved_view); placement = body; assembly = locations
func failure() -> Dictionary: return {"ok":false,"kind":"contact_world_unavailable"}
func contact_capture(r: Dictionary) -> Dictionary:
	if core.snapshot().session != r.session or not is_instance_valid(placement): return failure()
	var pose: Dictionary = placement.ground_context(r.session)
	var aim: Dictionary = view.combat_aim(r.session,r.aim)
	if not pose.ok or not aim.ok: return failure()
	return {"ok":true,"session":r.session,"position":pose.position,"origin":aim.origin,"forward":aim.forward,"context":{"ticket":pose.ticket,"serial":pose.serial,"frame":preload("res://scripts/data/layout_geometry_frame.gd").FRAME}}
func contact_context(r: Dictionary) -> Dictionary:
	if core.snapshot().session != r.session or not is_instance_valid(placement) or not is_instance_valid(assembly): return failure()
	var pose: Dictionary = placement.ground_context(r.session)
	if not pose.ok or r.context.get("ticket") != pose.ticket or r.context.get("serial") != pose.serial or r.context.get("frame") != preload("res://scripts/data/layout_geometry_frame.gd").FRAME: return failure()
	var physical: Dictionary = placement.sensory_pose(r.session,pose.ticket)
	var space: PhysicsDirectSpaceState3D = assembly.placement_space(pose.ticket)
	if not physical.ok or space == null: return failure()
	return {"ok":true,"context":r.context.duplicate(true),"space":space,"exclude":[physical.rid],"synchronized":true}
func contact_roster(r: Dictionary) -> Dictionary:
	if not contact_context(r).ok: return failure()
	return {"ok":true,"actors":core.enemies.sensory_roster(r.session)}
func contact_actor(r: Dictionary) -> Dictionary:
	if core.snapshot().session != r.session: return failure()
	var npc: Dictionary = core.enemies.sensory_actor(r.session,r.actor)
	if not npc.ok: return {"ok":true,"actor":r.actor,"exists":false}
	var vital: Dictionary = core.actors.perception_capabilities(r.session,r.actor)
	if not vital.ok: return failure()
	if not vital.living or not npc.activated: return {"ok":true,"actor":r.actor,"exists":true,"living":vital.living,"eligible":npc.activated,"category":"enemy","components":[]}
	var collider: Dictionary = core.enemies.placement.combat_colliders(r.session,r.actor,npc.layout_ticket)
	if not collider.ok: return failure()
	return {"ok":true,"actor":r.actor,"exists":true,"living":vital.living,"eligible":npc.activated,"category":"enemy","components":collider.components}
func contact_classify(r: Dictionary) -> Dictionary:
	if not contact_context(r).ok: return failure()
	var body: Object = r.hit.get("collider")
	# Indexed MOVE body identity avoids copying/linear scanning the whole roster
	# for every surface witness. Player was excluded by contact_context.
	var actor: Dictionary = core.enemies.placement.combat_actor(r.session,body)
	if actor.ok: return {"ok":true,"id":actor.actor,"kind":"actor","targetable":true}
	return assembly.attack_surface(r.context.ticket,r.hit)
