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
var _capsule_bounds := false # Explicit composition proof; custom rosters stay full.
func _init(lifecycle: RefCounted, resolved_view: RefCounted, body: Node3D, locations: Node, capsule_bounds := false) -> void:
	_core = weakref(lifecycle); _view = weakref(resolved_view); placement = body; assembly = locations
	_capsule_bounds = capsule_bounds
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
## Optional bounded-roster extension. Legacy providers keep contact_roster().
func contact_candidates(r: Dictionary) -> Dictionary:
	if not _capsule_bounds: return contact_roster({"session":r.get("session",""),"context":r.get("context",{})})
	if not contact_context(r).ok or not r.get("origin") is Vector3 or not r.origin.is_finite() or not preload("res://scripts/data/enemy_archetypes.gd").number(r.get("reach"),0.01,20): return failure()
	return core.enemies.placement.contact_candidates(r.session,r.context.ticket,core.enemies.sensory_roster(r.session),r.origin,float(r.reach))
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
	if body is Area3D and core.interactions.pickup_area(r.session,r.context.ticket,body):
		return {"ok":true,"id":"pickup","kind":"trigger","targetable":false}
	if body is StaticBody3D and not core.placed_people.generated.is_empty():
		var person: Dictionary = core.placed_people.target(r.context.ticket,body)
		if core.placed_people.generated.has(person.get("actor")):
			return {"ok":true,"id":person.actor,"kind":"solid","targetable":false,"handling":"static-impact"}
	return assembly.attack_surface(r.context.ticket,r.hit)
