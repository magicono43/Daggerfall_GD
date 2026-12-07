extends Node3D
## Actor-scoped MOVE placement. Independent capsules never reuse the player body.
## This bounded path supports dry ground. Other support providers fail explicitly.
const Frame = preload("res://scripts/data/layout_geometry_frame.gd")
var assembly: Node
var _core: WeakRef
var _bodies := {}
var _combat_bodies := {} # Object identity -> stable actor; maintained with custody.
var _receipts := {}
var _busy := false
var _native_permit := {}
var measure_motion := false # Opt-in focused diagnostics; never native/gameplay state.
var motion_costs := {} # Caller starts a sample; no per-tick/action history.

func capture_death(owner: RefCounted, scope: String, actor: String, ticket: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if owner != core.corpses or not core.actors.terminal_projection(scope,actor).get("dead",false): return failure("unconfirmed_death")
	var pose := sensory_pose(scope,actor,ticket)
	if not pose.ok: return failure("death_pose_unavailable")
	var sole: Vector3 = pose.position-Vector3.UP*(float(pose.shape.height)*0.5+0.01)
	var node: CharacterBody3D = _bodies[actor].node
	# Living collision is retired only after the actual current pose is captured.
	node.collision_layer = 0; node.collision_mask = 0
	return {"ok":true,"sole":[sole.x,sole.y,sole.z],"forward":[pose.forward.x,pose.forward.y,pose.forward.z],"shape":pose.shape.duplicate(true)}

## Native validation preserves the settled remains centre. It neither repeats
## the death drop nor creates a living body, transfers contents or emits death.
func native_validate_corpse(owner: Object, packet: Dictionary, s: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if owner != core.placement.persistence or not core.reconstruction.participant_current(owner,packet) or packet.phase != "placement" or not core.corpses.current(packet.ticket.scope,s.actor): return failure("stale_native_corpse")
	var ticket: Dictionary = s.source.layout_ticket
	var ready: Dictionary = assembly.readiness(ticket)
	if not ready.get("collision_ready",false) or not ready.get("activated",false): return failure("native_corpse_geometry_unavailable")
	var position := Vector3(s.placement.position[0],s.placement.position[1],s.placement.position[2])
	var shape := BoxShape3D.new()
	shape.size = Vector3(float(s.policy.radius)*2,float(s.policy.height),float(s.policy.radius)*2)
	var environment: Dictionary = assembly.actor_environment(ticket)
	if not environment.get("ok",false) or environment.water != "dry" or not environment.bounds.encloses(AABB(position-shape.size*0.5,shape.size)): return failure("native_corpse_environment_unavailable")
	var space: PhysicsDirectSpaceState3D = assembly.placement_space(ticket)
	if space == null: return failure("native_corpse_geometry_unavailable")
	var query := _query(shape,position)
	query.margin = 0.001
	if not space.intersect_shape(query,1).is_empty(): return failure("native_corpse_obstructed")
	query.motion = Vector3.DOWN*float(s.policy.drop)
	var cast := space.cast_motion(query)
	if cast.size() != 2 or cast[0] >= 1.0: return failure("native_corpse_unsupported")
	query.transform.origin += query.motion*cast[1]; query.motion = Vector3.ZERO
	var contact := space.get_rest_info(query)
	if contact.is_empty() or contact.normal.dot(Vector3.UP) < cos(deg_to_rad(float(s.policy.slope))): return failure("native_corpse_unsupported")
	var support: Dictionary = assembly.corpse_support(ticket,contact)
	if not support.get("ok",false) or support.get("record") != s.placement.support.get("record") or support.get("policy") != s.placement.support.get("policy"): return failure("native_corpse_support_changed")
	return {"ok":true,"position":s.placement.position.duplicate(),"blocking":false,"support":support}

## Exact horizontal death position; only a bounded downward full-volume sweep.
## This conservative profile cannot cross a wall, room or locked barrier.
func place_corpse(owner: RefCounted, s: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if owner != core.corpses or not core.corpses.current(s.session,s.actor) or not is_instance_valid(assembly): return failure("stale_corpse_geometry")
	var ticket: Dictionary = s.source.layout_ticket
	var ready: Dictionary = assembly.readiness(ticket)
	if not ready.get("activated",false) or not ready.get("collision_ready",false) or s.source.content != ticket.get("request",{}).get("content_ticket"): return failure("death_geometry_unavailable")
	if s.source.body.locomotion != "ground" or s.source.body.water != "dry": return failure("corpse_support_provider_unavailable")
	var pose: Dictionary = s.source.pose
	if not pose.get("ok",false): return failure("death_pose_unavailable")
	var sole := Vector3(pose.sole[0],pose.sole[1],pose.sole[2])
	if not Frame.bounded(sole): return failure("invalid_death_pose")
	var policy: Dictionary = s.policy
	var shape := BoxShape3D.new()
	shape.size = Vector3(policy.radius*2,policy.height,policy.radius*2)
	var centre: Vector3 = sole+Vector3.UP*(policy.height*0.5+0.01)
	var environment: Dictionary = assembly.actor_environment(ticket)
	if not environment.get("ok",false) or environment.water != "dry" or not environment.bounds.encloses(AABB(centre-shape.size*0.5,shape.size)): return failure("corpse_environment_unavailable")
	var space: PhysicsDirectSpaceState3D = assembly.placement_space(ticket)
	if space == null or space != get_world_3d().direct_space_state: return failure("death_geometry_unavailable")
	var query := _query(shape,centre)
	if _bodies.has(s.actor): query.exclude = [_bodies[s.actor].node.get_rid()]
	if not space.intersect_shape(query,1).is_empty(): return failure("corpse_obstructed")
	query.motion = Vector3.DOWN*float(policy.drop)
	var cast := space.cast_motion(query)
	if cast.size() != 2 or cast[0] >= 1.0: return failure("corpse_unsupported","No full-volume support in bounded downward sweep: "+str(cast))
	query.transform.origin += query.motion*cast[1]; query.motion = Vector3.ZERO
	var contact := space.get_rest_info(query)
	if contact.is_empty() or contact.normal.dot(Vector3.UP) < cos(deg_to_rad(float(policy.slope))): return failure("corpse_unsupported","First-contact support normal unavailable or too steep: "+str(contact.get("normal")))
	if not contact.get("collider_id",0): return failure("corpse_support_identity_unavailable")
	var support: Object = instance_from_id(contact.collider_id)
	if not support is StaticBody3D: return failure("corpse_moving_support_unavailable")
	if not assembly.has_method("corpse_support"): return failure("corpse_support_identity_unavailable")
	var support_identity: Dictionary = assembly.corpse_support(ticket,contact)
	if not support_identity.get("ok",false): return failure(support_identity.get("kind","corpse_support_identity_unavailable"))
	var position: Vector3 = centre+Vector3.DOWN*float(policy.drop)*cast[0]
	return {"ok":true,"position":[position.x,position.y,position.z],"sole":[position.x,position.y-float(policy.height)*0.5,position.z],"layout_ticket":ticket.duplicate(true),"content":s.source.content,"support":support_identity,"correction_metres":float(policy.drop)*cast[0],"shape":{"radius":policy.radius,"height":policy.height},"blocking":false,"targeting":"increment-3"}

func _exit_tree() -> void:
	# Motors reuse a Node-based MOVE kernel without joining the scene tree. Live
	# actor shutdown must dispose them as well as the owned CharacterBody children.
	for entry: Dictionary in _bodies.values():
		if is_instance_valid(entry.motor): entry.motor.free()
	_bodies.clear(); _combat_bodies.clear(); _receipts.clear()

func bind(core: RefCounted, locations: Node) -> void:
	_core = weakref(core)
	assembly = locations

func failure(kind: String, reason := "") -> Dictionary:
	return {"ok":false,"kind":kind,"reason":reason,"placement_committed":false}

func _current(r: Dictionary) -> bool:
	if not is_inside_tree() or not r.get("layout_ticket") is Dictionary: return false
	var core: RefCounted = _core.get_ref() if _core != null else null
	if core == null or not is_instance_valid(assembly): return false
	var native: bool = not _native_permit.is_empty() and _native_permit.request == r and core.reconstruction.participant_current(_native_permit.owner,_native_permit.packet) and core.enemies.persistence.native_actor_current(r.get("session",""),r.get("operation",""),r.get("actor",""))
	if not native and not core.enemy_operation_current(r.get("session",""),r.get("operation",""),r.get("actor","")): return false
	if assembly.has_method("actor_space"):
		var current: Dictionary = assembly.actor_space(r.layout_ticket)
		return current.get("ok",false) and current.get("activated",false) and current.get("collision_ready",false) and r.get("content") == r.layout_ticket.get("request",{}).get("content_ticket") and get_world_3d().direct_space_state == current.space
	var ready: Dictionary = assembly.readiness(r.get("layout_ticket",{}))
	return ready.get("ok",false) and ready.get("activated",false) and ready.get("collision_ready",false) and r.get("content") == r.get("layout_ticket",{}).get("request",{}).get("content_ticket") and get_world_3d().direct_space_state == assembly.placement_space(r.layout_ticket)

func native_commit(owner: Object, packet: Dictionary, r: Dictionary, body: Dictionary, sole: Vector3, forward: Vector3, continued := false) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if not _native_permit.is_empty() or owner != core.placement.persistence or packet.phase != "placement" or not core.reconstruction.participant_current(owner,packet): return failure("unauthorized_native_placement")
	_native_permit = {"owner":owner,"packet":packet,"request":r.duplicate(true)}
	if continued:
		var selected: Dictionary = core.movement.profile(r.actor)
		if not selected.ok: _native_permit.clear(); return selected
		_native_permit["margin"] = selected.value.surface.motion_margin
		_native_permit["surface"] = selected.value.surface.duplicate(true)
	var result := commit(r,body,sole,forward,func(_r): return {"ok":core.reconstruction.participant_current(owner,packet)})
	if result.ok: release_construction(r) # Native link consumed placement; current body survives.
	_native_permit.clear()
	return result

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

## Ground a source marker only vertically, then validate the complete selected
## body. No lateral search or unsupported-support success is supplied here.
func ground_source(r: Dictionary, body: Dictionary, marker: Vector3, policy: Dictionary) -> Dictionary:
	if not _current(r): return failure("stale")
	var space: PhysicsDirectSpaceState3D = assembly.placement_space(r.layout_ticket)
	if space == null: return failure("actor_environment_unavailable")
	var from := marker+Vector3.UP*float(policy.lift)
	var original: Vector3 = r.get("source_marker",marker)
	if marker.distance_squared_to(original) > 0.000001:
		var traverse := PhysicsRayQueryParameters3D.create(original+Vector3.UP*float(body.height)*0.5,marker+Vector3.UP*float(body.height)*0.5)
		traverse.hit_from_inside = true
		if not space.intersect_ray(traverse).is_empty(): return failure("source_alternative_obstructed")
	var ray := PhysicsRayQueryParameters3D.create(from,from-Vector3.UP*float(policy.depth))
	ray.hit_from_inside = true
	var hit := space.intersect_ray(ray)
	if hit.is_empty() or not hit.collider is StaticBody3D or hit.normal.dot(Vector3.UP) < cos(deg_to_rad(45)): return failure("unsupported_source_ground",str(hit.get("position","no hit"))+" / "+str(hit.get("normal")))
	var support: Dictionary = assembly.attack_surface(r.layout_ticket,hit)
	if not support.ok or support.get("handling") != "static-impact": return failure("unsupported_source_ground","Source requires an unqualified moving/action support owner.")
	# The ray identifies the floor, but a capsule's rounded footprint can touch
	# an ascending stair before its centre ray does. Ground the full chosen shape
	# from the declared lift; keep its safe sweep fraction, never embed its uphill side.
	var sweep_start: Vector3 = hit.position+Vector3.UP*float(policy.lift)
	var volume := _query(_shape(body),sweep_start+Vector3.UP*(float(body.height)*0.5+0.01))
	if not space.intersect_shape(volume,1).is_empty(): return failure("source_lift_obstructed")
	volume.motion = Vector3.DOWN*minf(float(policy.depth),sweep_start.y-(from.y-float(policy.depth)))
	var travel := space.cast_motion(volume)
	if travel.size() != 2 or travel[0] >= 1: return failure("unsupported_source_ground")
	var sole: Vector3 = sweep_start+volume.motion*travel[0]
	var checked := validate(r,body,sole)
	return checked if not checked.ok else {"ok":true,"sole":sole}

func release_construction(r: Dictionary) -> void:
	_receipts.erase(str(r.get("session",""))+":"+str(r.get("operation","")))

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
	var volume := _query(shape,centre,excluded)
	if _native_permit.get("request") == r and _native_permit.has("margin"): volume.margin = _native_permit.margin
	var overlaps := space.intersect_shape(volume,4)
	if not overlaps.is_empty(): return failure("blocked","Capsule "+str(sole)+" height "+str(body.height)+" overlaps "+str(overlaps.map(func(hit: Dictionary): return assembly._hit_record(hit.collider,hit.shape))))
	var support_policy: Dictionary = _native_permit.get("surface",{}) if _native_permit.get("request") == r else r.get("surface",{})
	if not support_policy.is_empty():
		# Use the existing live MOVE kernel for continued poses, including Jolt's
		# finite-triangle endpoint tolerance. The dormant capsule never joins the
		# world, and this query cannot displace a saved actor or relax its volume.
		var dormant := CharacterBody3D.new()
		var collider := CollisionShape3D.new(); collider.shape = shape; dormant.add_child(collider)
		var motor := preload("res://scripts/move/actor_motor.gd").new()
		motor.configure(dormant,collider,assembly,r.layout_ticket)
		var support: Dictionary = motor.certify_ground_support(space,centre,support_policy,0.08)
		motor.free(); dormant.free()
		if not support.get("ok",false): return failure("unsupported_support",str(support.get("reason","")))
	else:
		# Fresh authored placement keeps its existing support qualification.
		var query := _query(shape,centre,excluded)
		query.margin = volume.margin
		query.motion = Vector3.DOWN*0.08
		var travel := space.cast_motion(query)
		if travel.size() != 2 or travel[0] >= 1.0: return failure("unsupported_support","No capsule support at "+str(sole)+": "+str(travel))
		query.transform.origin += query.motion*travel[1]
		query.motion = Vector3.ZERO
		var contact := space.get_rest_info(query)
		if contact.is_empty() or contact.normal.dot(Vector3.UP) < cos(deg_to_rad(45.0)): return failure("unsupported_support","Capsule contact at "+str(sole)+": "+str(contact.get("normal","empty")))
	# Occupants can stand at the identical pose before the server registers a newly
	# attached body. Check MOVE's committed registry as well as actual physics.
	for actor in _bodies:
		if actor == r.actor: continue
		var incumbent: Dictionary = _bodies[actor]
		# Confirmed-dead capsules have retired blocking layers. Their retained
		# death/placement associations must not act as invisible occupants.
		if incumbent.node.collision_layer == 0: continue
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
	var motor := preload("res://scripts/move/actor_motor.gd").new()
	motor.configure(actor,collider,assembly,r.layout_ticket)
	_bodies[r.actor] = {"node":actor,"motor":motor,"request":r.duplicate(true),"sequence":0,"last":{},"session":r.session,"layout_ticket":r.layout_ticket.duplicate(true),"position":fresh.position,"body":body.duplicate(true)}
	_combat_bodies[actor.get_instance_id()] = r.actor
	_receipts[key] = {"input":input,"result":result.duplicate(true)}
	_busy = false
	return result

func remove(scope: String, actor: String) -> void:
	if not _bodies.has(actor) or _bodies[actor].session != scope: return
	var body: Node = _bodies[actor].node
	if is_instance_valid(body): _combat_bodies.erase(body.get_instance_id())
	_bodies[actor].motor.free()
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
	if _bodies.is_empty(): measure_motion = false; motion_costs.clear()

## Narrow live physical snapshot. Historical placement centres are not live poses.
func sensory_pose(scope: String, actor: String, ticket: Dictionary) -> Dictionary:
	if not _bodies.has(actor) or _bodies[actor].session != scope or _bodies[actor].layout_ticket != ticket or not is_instance_valid(assembly): return failure("stale")
	var space: PhysicsDirectSpaceState3D = assembly.placement_space(ticket)
	return _sensory_pose(scope,actor,ticket,space)
func _sensory_pose(scope: String, actor: String, ticket: Dictionary, space: PhysicsDirectSpaceState3D) -> Dictionary:
	if not _bodies.has(actor) or _bodies[actor].session != scope or _bodies[actor].layout_ticket != ticket: return failure("stale")
	if space == null: return failure("stale")
	var node: CharacterBody3D = _bodies[actor].node
	if not is_instance_valid(node) or node.get_world_3d().direct_space_state != space: return failure("stale")
	var shape := {"radius":float(_bodies[actor].motor._shape.shape.radius),"height":float(_bodies[actor].motor._shape.shape.height)}
	return {"ok":true,"position":node.global_position,"eye":node.global_position+Vector3.UP*float(shape.height)*0.35,"shape":shape,"forward":-node.global_basis.z,"rid":node.get_rid()}

## Invocation-local batch: validate each requested binding/body, resolving each
## identical LOC space once. No cached poses survive a movement or callback.
func sensory_poses(scope: String, requested: Dictionary) -> Dictionary:
	var result := {}; var tickets := []; var spaces := []
	for actor: String in requested:
		var ticket: Dictionary = requested[actor]
		var index := tickets.find(ticket)
		if index < 0:
			index = tickets.size(); tickets.append(ticket)
			spaces.append(assembly.placement_space(ticket) if is_instance_valid(assembly) else null)
		result[actor] = _sensory_pose(scope,actor,ticket,spaces[index])
	return result

## Conservative bounds for contact candidates, using actual current capsules.
## Returned IDs still require ordinary CHAR/COMBAT eligibility/contact checks.
func contact_candidates(scope: String, ticket: Dictionary, actors: Array, origin: Vector3, reach: float) -> Dictionary:
	if not origin.is_finite() or not is_finite(reach) or reach < 0 or not is_instance_valid(assembly): return failure("invalid_contact_bounds")
	var space: PhysicsDirectSpaceState3D = assembly.placement_space(ticket)
	if space == null: return failure("stale")
	var candidates := []
	for actor: String in actors:
		var state: Dictionary = _bodies.get(actor,{})
		if state.is_empty() or state.session != scope or state.layout_ticket != ticket or not is_instance_valid(state.node) or state.node.get_world_3d().direct_space_state != space: return failure("stale")
		var shape: CapsuleShape3D = state.motor._shape.shape
		# Same enclosing-sphere exclusion used by player_contacts.contact().
		if state.node.global_position.distance_to(origin)-float(shape.height)*0.5 <= reach: candidates.append(actor)
	return {"ok":true,"actors":candidates}

## Stable MOVE component binding, distinct from decorative or interaction shapes.
func combat_colliders(scope: String, actor: String, ticket: Dictionary) -> Dictionary:
	var pose := sensory_pose(scope,actor,ticket)
	if not pose.ok: return pose
	var capsule := _shape(pose.shape)
	return {"ok":true,"components":[{"id":"body","shape":capsule,"transform":Transform3D(Basis.IDENTITY,pose.position),"rid":pose.rid}]}

func combat_actor(scope: String, body: Object) -> Dictionary:
	if not is_instance_valid(body): return failure("absent")
	var actor: String = _combat_bodies.get(body.get_instance_id(),"")
	if actor.is_empty() or not _bodies.has(actor) or _bodies[actor].session != scope: return failure("absent")
	return {"ok":true,"actor":actor}

## Same-frame physical occupancy. Godot can defer body transform publication
## until the next physics frame, so current MOVE poses close that query gap.
static func capsule_route_overlaps(from: Vector3, to: Vector3, height: float, radius: float, other_position: Vector3, other_height: float, other_radius: float, margin: float) -> bool:
	var axis := maxf(0,height*0.5-radius)+maxf(0,other_height*0.5-other_radius)
	var combined := radius+other_radius+margin
	if maxf(from.x,to.x)+combined < other_position.x or minf(from.x,to.x)-combined > other_position.x or maxf(from.z,to.z)+combined < other_position.z or minf(from.z,to.z)-combined > other_position.z: return false
	var closest := Geometry3D.get_closest_points_between_segments(from,to,other_position-Vector3.UP*axis,other_position+Vector3.UP*axis)
	return closest[0].distance_squared_to(closest[1]) < combined*combined
func ground_route_clear(scope: String, ticket: Dictionary, from: Vector3, to: Vector3, height: float, radius: float, margin: float) -> bool:
	for state: Dictionary in _bodies.values():
		if state.session != scope or state.layout_ticket != ticket or not is_instance_valid(state.node) or state.node.collision_layer == 0: continue
		var shape: CapsuleShape3D = state.motor._shape.shape
		if capsule_route_overlaps(from,to,height,radius,state.node.global_position,shape.height,shape.radius,margin): return false
	return true

func _motion_current(owner: RefCounted, scope: String, actor: String, ticket: Dictionary) -> bool:
	var core: RefCounted = _core.get_ref() if _core != null else null
	return core != null and owner == core.movement and core.snapshot().session == scope and core.gates.simulation() and _bodies.has(actor) and _bodies[actor].session == scope and _bodies[actor].layout_ticket == ticket and _current(_bodies[actor].request)

## Pure bounded route probe; shares the player's capsule support/step kernel.
func probe_motion(owner: RefCounted, scope: String, actor: String, ticket: Dictionary, displacement: Vector3, tuning: Dictionary, mode: String, clearance_height := 0.0, ground_motor := "certified") -> Dictionary:
	if not measure_motion: return _probe_motion(owner,scope,actor,ticket,displacement,tuning,mode,clearance_height,ground_motor)
	var started := Time.get_ticks_usec()
	var result := _probe_motion(owner,scope,actor,ticket,displacement,tuning,mode,clearance_height,ground_motor)
	if not motion_costs.has(actor): motion_costs[actor] = {"calls":0,"long_calls":0,"usec":0,"segments":0,"motor_usec":0,"results":{}}
	var sample: Dictionary = motion_costs[actor]
	sample.calls += 1; sample.long_calls += int(displacement.length() > 0.5); sample.usec += Time.get_ticks_usec()-started
	var kind: String = result.get("kind","clear" if result.ok else "unavailable")
	sample.results[kind] = int(sample.results.get(kind,0))+1
	return result
func _probe_motion(owner: RefCounted, scope: String, actor: String, ticket: Dictionary, displacement: Vector3, tuning: Dictionary, mode: String, clearance_height := 0.0, ground_motor := "certified") -> Dictionary:
	if not _motion_current(owner,scope,actor,ticket): return failure("stale")
	if not displacement.is_finite() or displacement.length() > 8.0 or mode not in ["ground","aquatic","air"] or ground_motor not in ["certified","flat-sweep"]: return failure("invalid_segment")
	if mode == "ground" and absf(displacement.y) > 0.000001: return failure("ground_vertical_request")
	var state: Dictionary = _bodies[actor]
	var position: Vector3 = state.node.global_position
	if clearance_height == 0.0: return _probe_body_motion(scope,actor,displacement,tuning,mode,position,ground_motor)
	var original: CollisionShape3D = state.motor._shape
	if not is_finite(clearance_height) or clearance_height < float(state.body.radius)*2 or clearance_height > float(state.body.height): return failure("invalid_clearance")
	position += Vector3.UP*(clearance_height-float(original.shape.height))*0.5
	if not state.motor.resize(clearance_height,position,tuning): return failure("clearance_blocked")
	# A detached query shape, never installed on the physical body. Only the
	# synchronous pure geometry kernel borrows this view; no callback can run here.
	var query_shape := CollisionShape3D.new()
	query_shape.shape = _shape({"radius":state.body.radius,"height":clearance_height})
	state.motor._shape = query_shape
	var result := _probe_body_motion(scope,actor,displacement,tuning,mode,position,ground_motor)
	state.motor._shape = original
	query_shape.free()
	return result

func _probe_body_motion(scope: String, actor: String, displacement: Vector3, tuning: Dictionary, mode: String, position: Vector3, ground_motor := "certified") -> Dictionary:
	var motor: Node3D = _bodies[actor].motor
	motor.begin_query_scope(tuning,ground_motor)
	var result := _probe_body_motion_checked(scope,actor,displacement,tuning,mode,position)
	motor.end_query_scope()
	return result
func _probe_body_motion_checked(scope: String, actor: String, displacement: Vector3, tuning: Dictionary, mode: String, position: Vector3) -> Dictionary:
	var state: Dictionary = _bodies[actor]
	var core: RefCounted = _core.get_ref()
	var player: Dictionary = core.placement.sensory_pose(scope,state.layout_ticket) if is_instance_valid(core.placement) and not core.player_actor.is_empty() else {}
	var path: Array = [position]
	var pieces: int = maxi(1,ceili(displacement.length()/minf(float(tuning.probe_stride),float(state.body.radius)*0.25)))
	if pieces > 1024: return failure("segment_capacity")
	var lean: bool = mode == "ground" and state.motor._ground_motor == "flat-sweep"
	# These bodies cannot commit/move during this synchronous pure probe. Take
	# current primitive values once, preserving registry order and exact tests.
	# Rebuild after every handoff/probe; no occupancy observation crosses a frame.
	var occupants := []
	var travel := displacement.length()
	# Each kernel fragment follows at most its requested horizontal length.
	# Vertical following additionally permits a bounded step/drop per fragment.
	# Float32 roundoff padding only enlarges this candidate set; the original
	# per-position occupancy test below still decides whether motion is blocked.
	var roundoff := (1.0+position.length()+travel)*0.000001*float(pieces)
	var vertical := travel+float(pieces)*(maxf(float(tuning.step_up),float(tuning.step_down))+float(tuning.contact_gap)+float(tuning.motion_margin)*3.0)+roundoff
	for other in _bodies:
		if other == actor or _bodies[other].session != scope: continue
		var occupied: Dictionary = _bodies[other]
		if occupied.node.collision_layer == 0: continue
		var centre: Vector3 = occupied.node.global_position
		var radius: float = float(state.body.radius)+float(occupied.body.radius)+float(tuning.motion_margin)
		var delta: Vector3 = centre-position
		if absf(delta.x) > travel+radius+roundoff or absf(delta.z) > travel+radius+roundoff: continue
		var height: float = occupied.motor._shape.shape.height
		if absf(delta.y) > vertical+(float(state.motor._shape.shape.height)+height)*0.5: continue
		occupants.append([centre,height,radius])
	if lean:
		# DFU treats other actors as obstacles, rather than searching for a step
		# onto them. Check current MOVE capsules before expensive terrain recovery;
		# this also covers bodies not yet visible in the physics broad phase.
		var sole_y: float = position.y-float(state.motor._shape.shape.height)*0.5
		for occupied: Array in occupants:
			if absf(sole_y-(Vector3(occupied[0]).y-float(occupied[1])*0.5)) > float(tuning.contact_gap)*2: continue
			if capsule_route_overlaps(position,position+displacement,state.motor._shape.shape.height,state.motor._shape.shape.radius,occupied[0],occupied[1],float(occupied[2])-float(state.body.radius)-float(tuning.motion_margin),float(tuning.motion_margin)): return failure("occupied")
	var flat: Dictionary = state.motor.flat_route(position,displacement,tuning) if lean else {}
	# A failed whole-route fast path must not add another speculative attempt at
	# every detailed fragment. Query observations still end at this pure probe.
	state.motor._ground_motor = "certified"
	if flat.get("ok",false):
		var flat_path: Array = [position,position+displacement,flat.position]
		# Check the performed across/down segments, not their diagonal chord.
		for index in 2:
			if player.get("ok",false) and capsule_route_overlaps(flat_path[index],flat_path[index+1],state.motor._shape.shape.height,state.motor._shape.shape.radius,player.position,player.shape.height,player.shape.radius,float(tuning.motion_margin)): return failure("occupied")
			for occupied: Array in occupants:
				if capsule_route_overlaps(flat_path[index],flat_path[index+1],state.motor._shape.shape.height,state.motor._shape.shape.radius,occupied[0],occupied[1],float(occupied[2])-float(state.body.radius)-float(tuning.motion_margin),float(tuning.motion_margin)): return failure("occupied")
		return {"ok":true,"position":flat.position,"path":flat_path,"shape":{"radius":float(state.motor._shape.shape.radius),"height":float(state.motor._shape.shape.height)}}
	for index in pieces:
		var previous := position
		var started: int = Time.get_ticks_usec() if measure_motion else 0
		var checked: Dictionary = state.motor.segment(position,displacement/float(pieces),tuning,mode == "ground")
		if measure_motion:
			if not motion_costs.has(actor): motion_costs[actor] = {"calls":0,"long_calls":0,"usec":0,"segments":0,"motor_usec":0,"results":{}}
			motion_costs[actor].segments += 1; motion_costs[actor].motor_usec += Time.get_ticks_usec()-started
		if not checked.ok: return checked
		path.append_array(checked.get("via",[]))
		position = checked.position
		path.append(position)
		if player.get("ok",false) and capsule_route_overlaps(previous,position,state.motor._shape.shape.height,state.motor._shape.shape.radius,player.position,player.shape.height,player.shape.radius,float(tuning.motion_margin)): return failure("occupied")
		# Newly committed/moved occupants can precede the physics server's broad
		# phase synchronization. The live MOVE registry closes that same-frame gap.
		for occupied: Array in occupants:
			var delta: Vector3 = position-Vector3(occupied[0])
			if absf(delta.y) < (float(state.motor._shape.shape.height)+float(occupied[1]))*0.5 and Vector2(delta.x,delta.z).length() < float(occupied[2]): return failure("occupied")
	return {"ok":true,"position":position,"path":path,"shape":{"radius":float(state.motor._shape.shape.radius),"height":float(state.motor._shape.shape.height)}}

## Each sequence has one physical result. Retrying cannot repeat travel.
func advance_actor(owner: RefCounted, r: Dictionary, tuning: Dictionary, ground_motor := "certified") -> Dictionary:
	var valid := _advance_request(owner,r)
	if not valid.ok: return valid
	if valid.has("result"): return valid.result
	var checked := probe_motion(owner,r.session,r.actor,r.layout_ticket,r.motion,tuning,r.mode,0.0,ground_motor)
	return _commit_motion(_bodies[r.actor],r,checked)

func _advance_request(owner: RefCounted, r: Dictionary) -> Dictionary:
	if not _motion_current(owner,r.get("session",""),r.get("actor",""),r.get("layout_ticket",{})): return failure("stale")
	var s: Dictionary = _bodies[r.actor]
	if r.get("sequence") == s.sequence: return {"ok":true,"result":s.last.result.duplicate(true)} if s.last.get("request") == r else failure("identity_conflict")
	if r.get("from") != s.node.global_position: return failure("pose_changed")
	if r.get("sequence") != s.sequence+1 or not r.get("motion") is Vector3 or not r.get("forward") is Vector3 or not r.forward.is_finite() or absf(r.forward.y) > 0.000001 or absf(r.forward.length()-1) > 0.000001: return failure("invalid_motion")
	return {"ok":true}

## A dry environment is authorized before entry. This entire operation is pure
## geometry through commitment: no callbacks or cross-frame proof caching.
## A rejected attempt leaves heading/sequence untouched for ordinary detours.
func try_advance_actor(owner: RefCounted, r: Dictionary, tuning: Dictionary, bounds: AABB, ground_motor := "certified") -> Dictionary:
	var valid := _advance_request(owner,r)
	if not valid.ok: return valid
	if valid.has("result"): return {"ok":true,"available":true,"committed":true,"result":valid.result,"checked":{}}
	if r.get("mode") != "ground" or not bounds.position.is_finite() or not bounds.size.is_finite() or bounds.size.x <= 0 or bounds.size.y <= 0 or bounds.size.z <= 0: return failure("invalid_dry_environment")
	var loaded: Dictionary = assembly.actor_environment(r.layout_ticket)
	if not loaded.get("ok",false): return failure("loaded_geometry_unavailable")
	var checked := probe_motion(owner,r.session,r.actor,r.layout_ticket,r.motion,tuning,r.mode,0.0,ground_motor)
	if checked.ok:
		var extent := Vector3(float(checked.shape.radius),float(checked.shape.height)*0.5,float(checked.shape.radius))
		for position: Vector3 in checked.path:
			if not loaded.bounds.has_point(position-extent) or not loaded.bounds.has_point(position+extent): checked = failure("outside_loaded_geometry"); break
			if not bounds.has_point(position-extent) or not bounds.has_point(position+extent): checked = failure("outside_media_scope"); break
	if not checked.ok: return {"ok":true,"available":true,"committed":false,"checked":checked}
	return {"ok":true,"available":true,"committed":true,"checked":checked,"result":_commit_motion(_bodies[r.actor],r,checked)}

func _commit_motion(s: Dictionary, r: Dictionary, checked: Dictionary) -> Dictionary:
	var start: Vector3 = s.node.global_position
	if checked.ok:
		# The complete subdivided full-capsule route was checked synchronously.
		# MOVE commits only that measured path, never an arbitrary destination.
		s.node.global_position = checked.position
		s.position = checked.position
	s.node.basis = Basis.looking_at(r.forward,Vector3.UP)
	var result := {"ok":true,"kind":"moved" if checked.ok else checked.get("kind","blocked"),"position":s.node.global_position,"travel":s.node.global_position-start,"blocked":not checked.ok}
	result.path = checked.get("path",[start]).duplicate()
	result.shape = {"radius":float(s.motor._shape.shape.radius),"height":float(s.motor._shape.shape.height)}
	s.sequence = r.sequence
	s.last = {"request":r.duplicate(true),"result":result.duplicate(true)}
	return result

func clearance(owner: RefCounted, scope: String, actor: String, ticket: Dictionary, height: float, tuning: Dictionary) -> Dictionary:
	if not _motion_current(owner,scope,actor,ticket): return failure("stale")
	var s: Dictionary = _bodies[actor]
	if not is_finite(height) or height < float(s.body.radius)*2 or height > float(s.body.height): return failure("invalid_clearance")
	var shape: CapsuleShape3D = s.motor._shape.shape
	var centre: Vector3 = s.node.global_position+Vector3.UP*(height-shape.height)*0.5
	if not s.motor.resize(height,centre,tuning): return failure("clearance_blocked")
	shape.height = height
	s.node.global_position = centre
	s.position = centre
	return {"ok":true,"height":height}
