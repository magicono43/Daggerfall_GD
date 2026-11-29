extends Node3D
## Actor-scoped MOVE placement. Independent capsules never reuse the player body.
## This bounded path supports dry ground. Other support providers fail explicitly.
const Frame = preload("res://scripts/data/layout_geometry_frame.gd")
var assembly: Node
var _core: WeakRef
var _bodies := {}
var _receipts := {}
var _busy := false

func bind(core: RefCounted, locations: Node) -> void:
	_core = weakref(core)
	assembly = locations

func failure(kind: String, reason := "") -> Dictionary:
	return {"ok":false,"kind":kind,"reason":reason,"placement_committed":false}

func _current(r: Dictionary) -> bool:
	if not is_inside_tree() or not r.get("layout_ticket") is Dictionary: return false
	var core: RefCounted = _core.get_ref() if _core != null else null
	if core == null or not core.enemy_operation_current(r.get("session",""),r.get("operation",""),r.get("actor","")) or not is_instance_valid(assembly): return false
	var ready: Dictionary = assembly.readiness(r.get("layout_ticket",{}))
	return ready.get("ok",false) and ready.get("activated",false) and ready.get("collision_ready",false) and r.get("content") == r.get("layout_ticket",{}).get("request",{}).get("content_ticket") and get_world_3d().direct_space_state == assembly.placement_space(r.layout_ticket)

func _shape(body: Dictionary) -> CapsuleShape3D:
	var shape := CapsuleShape3D.new()
	shape.radius = body.radius
	shape.height = body.height
	return shape

func _query(shape: Shape3D, position: Vector3, excluded: Array[RID] = []) -> PhysicsShapeQueryParameters3D:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform.origin = position
	query.margin = 0.005
	query.collision_mask = 0xffffffff
	query.exclude = excluded
	return query

func validate(r: Dictionary, body: Dictionary, sole: Vector3, excluded: Array[RID] = []) -> Dictionary:
	if not _current(r): return failure("stale")
	if body.get("locomotion") != "ground" or body.get("water") != "dry": return failure("support_provider_unavailable")
	if not Frame.bounded(sole) or not preload("res://scripts/data/enemy_archetypes.gd").number(body.get("radius"),0.05,1.0) or not preload("res://scripts/data/enemy_archetypes.gd").number(body.get("height"),float(body.radius)*2,3.0): return failure("unsupported_shape_or_pose")
	var shape := _shape(body)
	var centre := sole+Vector3.UP*(float(body.height)*0.5+0.01)
	var environment: Dictionary = assembly.actor_environment(r.layout_ticket)
	if not environment.get("ok",false): return failure("actor_environment_unavailable")
	if environment.water != body.water: return failure("water_context_mismatch")
	var extent := Vector3(float(body.radius)+0.005,float(body.height)*0.5+0.005,float(body.radius)+0.005)
	if not environment.bounds.has_point(centre-extent) or not environment.bounds.has_point(centre+extent): return failure("outside_declared_environment")
	var space: PhysicsDirectSpaceState3D = assembly.placement_space(r.layout_ticket)
	if not space.intersect_shape(_query(shape,centre,excluded),1).is_empty(): return failure("blocked")
	# Full capsule sweep establishes usable support; a floor ray alone is insufficient.
	var query := _query(shape,centre,excluded)
	query.motion = Vector3.DOWN*0.08
	var travel := space.cast_motion(query)
	if travel.size() != 2 or travel[0] >= 1.0: return failure("unsupported_support")
	query.transform.origin += query.motion*travel[1]
	query.motion = Vector3.ZERO
	var contact := space.get_rest_info(query)
	if contact.is_empty() or contact.normal.dot(Vector3.UP) < cos(deg_to_rad(45.0)): return failure("unsupported_support")
	# Occupants can stand at the identical pose before the server registers a newly
	# attached body. Check MOVE's committed registry as well as actual physics.
	for actor in _bodies:
		if actor == r.actor: continue
		var incumbent: Dictionary = _bodies[actor]
		var delta: Vector3 = centre-incumbent.position
		if absf(delta.y) < (float(body.height)+float(incumbent.body.height))*0.5 and Vector2(delta.x,delta.z).length() < float(body.radius)+float(incumbent.body.radius)+0.01: return failure("occupied")
	return {"ok":true,"kind":"valid","position":centre,"sole":sole,"shape":{"radius":body.radius,"height":body.height},"placement_committed":false}

func commit(r: Dictionary, body: Dictionary, sole: Vector3, forward: Vector3, access: Callable) -> Dictionary:
	if _busy: return failure("busy")
	var key: String = str(r.get("session",""))+":"+str(r.get("operation",""))
	var input := {"request":r.duplicate(true),"body":body.duplicate(true),"sole":sole,"forward":forward}
	if _receipts.has(key): return _receipts[key].result.duplicate(true) if _receipts[key].input == input and _current(r) else failure("identity_conflict_or_stale")
	if not forward.is_finite() or absf(forward.length()-1.0) > 0.000001 or absf(forward.y) > 0.000001 or _bodies.has(r.get("actor")): return failure("invalid_actor_or_forward")
	var checked := validate(r,body,sole)
	if not checked.ok: return checked
	if not access.is_valid(): return failure("access_provider_unavailable")
	_busy = true
	var actor := CharacterBody3D.new()
	actor.name = "EnemyBody"
	var collider := CollisionShape3D.new()
	actor.add_child(collider)
	# Tree notifications occur before final authorization/physics checks. The
	# dormant node has no collision shape and cannot become available by itself.
	add_child(actor)
	var allowed: Variant = access.call(r.duplicate(true))
	var fresh := validate(r,body,sole)
	if not allowed is Dictionary or allowed.get("ok") != true or not fresh.ok or not _current(r):
		actor.free()
		_busy = false
		return failure("stale_or_blocked_after_callback")
	actor.position = fresh.position
	actor.basis = Basis.looking_at(forward,Vector3.UP)
	collider.shape = _shape(body)
	var result := fresh.merged({"kind":"committed","actor":r.actor,"placement_committed":true,"forward":forward},true)
	_bodies[r.actor] = {"node":actor,"session":r.session,"layout_ticket":r.layout_ticket.duplicate(true),"position":fresh.position,"body":body.duplicate(true)}
	_receipts[key] = {"input":input,"result":result.duplicate(true)}
	_busy = false
	return result

func remove(scope: String, actor: String) -> void:
	if not _bodies.has(actor) or _bodies[actor].session != scope: return
	var body: Node = _bodies[actor].node
	_bodies.erase(actor)
	if is_instance_valid(body): body.free()

func recheck(r: Dictionary) -> Dictionary:
	var key: String = str(r.get("session",""))+":"+str(r.get("operation",""))
	if not _receipts.has(key) or not _bodies.has(r.get("actor")): return failure("stale")
	var receipt: Dictionary = _receipts[key]
	if receipt.input.request != r: return failure("identity_conflict")
	var body: CharacterBody3D = _bodies[r.actor].node
	var excluded: Array[RID] = [body.get_rid()]
	return validate(r,receipt.input.body,receipt.input.sole,excluded)

func projection(scope: String, actor: String) -> Dictionary:
	if not _bodies.has(actor) or _bodies[actor].session != scope: return failure("stale")
	return {"ok":true,"actor":actor,"position":_bodies[actor].position,"shape":_bodies[actor].body.duplicate(true)}

func retire_scope(scope: String) -> void:
	for actor in _bodies.keys(): remove(scope,actor)
	for key in _receipts.keys():
		if _receipts[key].input.request.session == scope: _receipts.erase(key)

## Narrow live physical snapshot. Historical placement centres are not live poses.
func sensory_pose(scope: String, actor: String, ticket: Dictionary) -> Dictionary:
	if not _bodies.has(actor) or _bodies[actor].session != scope or _bodies[actor].layout_ticket != ticket or not is_instance_valid(assembly) or assembly.placement_space(ticket) == null: return failure("stale")
	var node: CharacterBody3D = _bodies[actor].node
	if not is_instance_valid(node) or node.get_world_3d().direct_space_state != assembly.placement_space(ticket): return failure("stale")
	return {"ok":true,"position":node.global_position,"eye":node.global_position+Vector3.UP*float(_bodies[actor].body.height)*0.35,"forward":-node.global_basis.z,"rid":node.get_rid()}
