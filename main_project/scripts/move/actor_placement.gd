extends Node3D
## Actor-scoped MOVE placement. Independent capsules never reuse the player body.
## Dry ground and innate flight share the same current capsule registry.
const AirSweep = preload("res://scripts/move/npc_kinematic_motor.gd").AirSweep
const Frame = preload("res://scripts/data/layout_geometry_frame.gd")
const MovingRemains = preload("res://scripts/move/moving_remains.gd")
var assembly: Node
var _core: WeakRef
var _bodies := {}
var _combat_bodies := {} # Object identity -> stable actor; maintained with custody.
var _enemy_groups: Array[Dictionary] = [] # One RID array per bound scope and layout.
var _body_cells := {} # Current capsule cells only; no past positions or SAVE data.
var _cell_bodies := {}
var _pose_revision := 0 # Current physical presentation generation; never SAVE/history.
var _pose_versions := {} # Current body generation only; removed with that body.
var _membership_revision := 0
const BODY_CELL_METRES := 2.0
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
	var sole: Vector3 = pose.position-assembly.layout_offset(ticket)-Vector3.UP*(float(pose.shape.height)*0.5+0.01)
	var node: CharacterBody3D = _bodies[actor].node
	# Living collision is retired only after the actual current pose is captured.
	node.collision_layer = 0; node.collision_mask = 0
	_unbind_enemy(_bodies[actor])
	_index_body(actor)
	_invalidate_pose(actor)
	return {"ok":true,"sole":[sole.x,sole.y,sole.z],"forward":[pose.forward.x,pose.forward.y,pose.forward.z],"shape":pose.shape.duplicate(true)}

## Native validation preserves the settled remains centre. It neither repeats
## the death drop nor creates a living body, transfers contents or emits death.
func native_validate_corpse(owner: Object, packet: Dictionary, s: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if owner != core.placement.persistence or not core.reconstruction.participant_current(owner,packet) or packet.phase != "placement" or not core.corpses.current(packet.ticket.scope,s.actor): return failure("stale_native_corpse")
	return validate_remains(core.corpses,s)

func validate_remains(owner: RefCounted, s: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if owner!=core.corpses or not core.corpses.current(s.session,s.actor): return failure("stale_corpse_geometry")
	var ticket: Dictionary = s.source.layout_ticket
	var ready: Dictionary = assembly.readiness(ticket)
	if not ready.get("collision_ready",false) or not ready.get("activated",false): return failure("native_corpse_geometry_unavailable")
	if MovingRemains.attached(s.placement):
		var checked := MovingRemains.qualify(self,s,s.placement,false)
		if checked.ok: core.corpses.bind_support(s)
		return checked
	var position: Vector3 = Vector3(s.placement.position[0],s.placement.position[1],s.placement.position[2])+assembly.layout_offset(s.source.layout_ticket)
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

## Exact horizontal death position. Preserve any attached first landing
## across retries, even if the lift has since travelled beyond drop range.
## This conservative profile cannot cross a wall, room or locked barrier.
func place_corpse(owner: RefCounted, s: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if owner != core.corpses or not core.corpses.current(s.session,s.actor) or not is_instance_valid(assembly): return failure("stale_corpse_geometry")
	var ticket: Dictionary = s.source.layout_ticket
	var ready: Dictionary = assembly.readiness(ticket)
	if not ready.get("activated",false) or not ready.get("collision_ready",false) or s.source.content != ticket.get("request",{}).get("content_ticket"): return failure("death_geometry_unavailable")
	if s.source.body.locomotion not in ["ground","flying","swimming"] or s.source.body.water != ("required" if s.source.body.locomotion == "swimming" else "dry"): return failure("corpse_support_provider_unavailable")
	var pose: Dictionary = s.source.pose
	if not pose.get("ok",false): return failure("death_pose_unavailable")
	if MovingRemains.attached(s.placement): return MovingRemains.qualify(self,s,s.placement,false)
	if s.has("landing"): return MovingRemains.qualify(self,s,s.landing,true)
	var sole: Vector3 = Vector3(pose.sole[0],pose.sole[1],pose.sole[2])+assembly.layout_offset(ticket)
	if not Frame.bounded(sole): return failure("invalid_death_pose")
	var policy: Dictionary = s.policy
	var shape := BoxShape3D.new()
	shape.size = Vector3(policy.radius*2,policy.height,policy.radius*2)
	# A capsule's inferred sole can intersect a stair nose despite a legal body
	# pose. Policy may start at its captured centre; exact death X/Z, first real
	# static support and the bounded full remains volume still govern placement.
	var centre: Vector3 = sole+Vector3.UP*preload("res://scripts/data/corpses.gd").origin_height(policy,s.source.body,pose)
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
	if support_identity.get("policy") == MovingRemains.TYPE: return failure("corpse_death_support_changed")
	var position: Vector3 = centre+Vector3.DOWN*float(policy.drop)*cast[0]-assembly.layout_offset(ticket)
	return {"ok":true,"position":[position.x,position.y,position.z],"sole":[position.x,position.y-float(policy.height)*0.5,position.z],"layout_ticket":ticket.duplicate(true),"content":s.source.content,"support":support_identity,"correction_metres":float(policy.drop)*cast[0],"shape":{"radius":policy.radius,"height":policy.height},"blocking":false,"targeting":"increment-3"}

func _notification(what: int) -> void:
	# Stock bodies are direct children. Reparenting invalidates AV's proof
	# of world membership even if no movement was requested.
	if what == NOTIFICATION_CHILD_ORDER_CHANGED: _membership_revision += 1

func _exit_tree() -> void:
	# Motors reuse a Node-based MOVE kernel without joining the scene tree. Live
	# actor shutdown must dispose them as well as the owned CharacterBody children.
	for entry: Dictionary in _bodies.values():
		if is_instance_valid(entry.motor): entry.motor.free()
	_bodies.clear(); _combat_bodies.clear(); _receipts.clear()
	_enemy_groups.clear()
	_body_cells.clear(); _cell_bodies.clear()
	_pose_revision += 1
	_membership_revision += 1
	_pose_versions.clear()

func bind(core: RefCounted, locations: Node) -> void:
	_core = weakref(core)
	assembly = locations

func failure(kind: String, reason := "") -> Dictionary:
	return {"ok":false,"kind":kind,"reason":reason,"placement_committed":false}

func _current(r: Dictionary) -> bool:
	return _current_query(r).ok

func _current_query(r: Dictionary, motion := false) -> Dictionary:
	if not is_inside_tree() or not r.get("layout_ticket") is Dictionary: return failure("stale")
	var core: RefCounted = _core.get_ref() if _core != null else null
	if core == null or not is_instance_valid(assembly): return failure("stale")
	var native: bool = not _native_permit.is_empty() and _native_permit.request == r and core.reconstruction.participant_current(_native_permit.owner,_native_permit.packet) and core.enemies.persistence.native_actor_current(r.get("session",""),r.get("operation",""),r.get("actor",""))
	if not native and not core.enemy_operation_current(r.get("session",""),r.get("operation",""),r.get("actor","")): return failure("stale")
	if assembly.has_method("actor_space"):
		var combined: bool = motion and assembly.has_method("prepared_actor_queries") and assembly.prepared_actor_queries() == true
		var current: Dictionary = assembly.actor_motion_context(r.layout_ticket) if combined else assembly.actor_space(r.layout_ticket)
		if not current.get("ok",false) or not current.get("activated",false) or not current.get("collision_ready",false) or r.get("content") != r.layout_ticket.get("request",{}).get("content_ticket") or get_world_3d().direct_space_state != current.space: return failure("stale")
		return {"ok":true,"space":current.space,"environment":current.get("environment",{}) if combined else {},"prepared":combined}
	var ready: Dictionary = assembly.readiness(r.get("layout_ticket",{}))
	return {"ok":ready.get("ok",false) and ready.get("activated",false) and ready.get("collision_ready",false) and r.get("content") == r.get("layout_ticket",{}).get("request",{}).get("content_ticket") and get_world_3d().direct_space_state == assembly.placement_space(r.layout_ticket)}

func native_commit(owner: Object, packet: Dictionary, r: Dictionary, body: Dictionary, sole: Vector3, forward: Vector3, continued := false) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if not _native_permit.is_empty() or owner != core.placement.persistence or packet.phase != "placement" or not core.reconstruction.participant_current(owner,packet): return failure("unauthorized_native_placement")
	_native_permit = {"owner":owner,"packet":packet,"request":r.duplicate(true)}
	if continued:
		var selected: Dictionary = core.movement.placement_surface(r.actor)
		if not selected.ok: _native_permit.clear(); return selected
		# A continued native contact is not an overlap of the actual capsule.
		# Motion uses its skin; restore must not expand a settled body into a wall.
		_native_permit["margin"] = 0.0
		_native_permit["surface"] = selected.surface
		# The incoming MOVE participant has validated this exact actor's
		# unresolved segment and linked it to the saved motion cursor.
		_native_permit["falling"] = packet.payload.get("npc_falls",{}).get("actors",{}).has(r.actor)
		_native_permit["winged"] = core.movement.winged(r.actor)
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
	if body.get("locomotion") in ["flying","swimming"]:
		# Imported flying markers are centres, with a declared source/controller
		# offset. They never ask a floor ray to invent their initial altitude.
		var centre := marker+Vector3.UP*float(policy.get("flying_centre_y",0.0))
		var sole := centre-Vector3.UP*(float(body.height)*0.5+0.01)
		var original: Vector3 = r.get("source_marker",marker)+Vector3.UP*float(policy.get("flying_centre_y",0.0))
		if not centre.is_equal_approx(original):
			var volume := _query(_shape(body),original)
			if not space.intersect_shape(volume,1).is_empty(): return failure("source_alternative_obstructed")
			volume.motion = centre-original
			var cast := space.cast_motion(volume)
			if cast.size() != 2 or cast[0] < 1: return failure("source_alternative_obstructed")
		var checked := validate(r,body,sole)
		return checked if not checked.ok else {"ok":true,"sole":sole}
	var from := marker+Vector3.UP*float(policy.lift)
	var original: Vector3 = r.get("source_marker",marker)
	if marker.distance_squared_to(original) > 0.000001:
		var traverse := PhysicsRayQueryParameters3D.create(original+Vector3.UP*float(body.height)*0.5,marker+Vector3.UP*float(body.height)*0.5)
		traverse.hit_from_inside = true
		if not space.intersect_ray(traverse).is_empty(): return failure("source_alternative_obstructed")
	var ray := PhysicsRayQueryParameters3D.create(from,from-Vector3.UP*float(policy.depth))
	ray.hit_from_inside = true
	if r.get("replacing",false): ray.exclude = _core.get_ref().enemies.quest.exclude(r)
	var hit := space.intersect_ray(ray)
	if hit.is_empty() or not hit.collider is StaticBody3D or hit.normal.dot(Vector3.UP) < cos(deg_to_rad(45)): return failure("unsupported_source_ground",str(hit.get("position","no hit"))+" / "+str(hit.get("normal")))
	var support: Dictionary = assembly.attack_surface(r.layout_ticket,hit)
	if not support.ok or support.get("handling") != "static-impact": return failure("unsupported_source_ground","Source requires an unqualified moving/action support owner.")
	# The ray identifies the floor, but a capsule's rounded footprint can touch
	# an ascending stair before its centre ray does. Ground the full chosen shape
	# from the declared lift; keep its safe sweep fraction, never embed its uphill side.
	var sweep_start: Vector3 = hit.position+Vector3.UP*float(policy.lift)
	var volume := _query(_shape(body),sweep_start+Vector3.UP*(float(body.height)*0.5+0.01))
	if r.get("replacing",false): volume.exclude = ray.exclude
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
	if body.get("locomotion") not in ["ground","flying","swimming"] or body.get("water") != ("required" if body.locomotion == "swimming" else "dry"): return failure("support_provider_unavailable")
	if not Frame.bounded(sole) or not preload("res://scripts/data/enemy_archetypes.gd").number(body.get("radius"),0.05,1.0) or not preload("res://scripts/data/enemy_archetypes.gd").number(body.get("height"),float(body.radius)*2,3.0): return failure("unsupported_shape_or_pose")
	var shape := _shape(body)
	var centre := sole+Vector3.UP*(float(body.height)*0.5+0.01)
	var environment: Dictionary = assembly.actor_environment(r.layout_ticket)
	if not environment.get("ok",false): return failure("actor_environment_unavailable")
	var extent := Vector3(float(body.radius)+0.005,float(body.height)*0.5+0.005,float(body.radius)+0.005)
	var submerged := false
	for wet: AABB in environment.get("volumes",[]):
		if body.water == "dry" and wet.has_point(sole): return failure("water_context_mismatch")
		if wet.encloses(AABB(centre-extent,extent*2.0)): submerged = true
	if body.water == "required" and not submerged: return failure("water_context_mismatch")
	if body.water == "dry" and environment.water != "dry": return failure("water_context_mismatch")
	if not environment.bounds.has_point(centre-extent) or not environment.bounds.has_point(centre+extent): return failure("outside_declared_environment")
	var space: PhysicsDirectSpaceState3D = assembly.placement_space(r.layout_ticket)
	var replacing: Array[RID] = []
	if r.get("replacing",false):
		replacing = _core.get_ref().enemies.quest.exclude(r)
		excluded = excluded + replacing
	var volume := _query(shape,centre,excluded)
	if _native_permit.get("request") == r and _native_permit.has("margin"): volume.margin = _native_permit.margin
	var overlaps := space.intersect_shape(volume,4)
	var separating: Array[RID] = []
	if not overlaps.is_empty() and _native_permit.get("request") == r and _native_permit.has("surface"):
		separating = preload("res://scripts/move/npc_kinematic_motor.gd").separating_members(assembly,r.layout_ticket,space,volume)
		if not separating.is_empty():
			volume.exclude = excluded + separating
			overlaps = space.intersect_shape(volume,4)
	if not overlaps.is_empty():
		var touching: bool = _native_permit.get("request") == r and _native_permit.has("surface") and preload("res://scripts/move/npc_kinematic_motor.gd").tiny_contacts(space,volume,minf(0.001,float(_native_permit.surface.motion_margin)))
		if not touching:
			var contacts := space.collide_shape(volume,32); var depth := 0.0
			for index in range(0,contacts.size()-1,2): depth = maxf(depth,contacts[index].distance_to(contacts[index+1]))
			return failure("blocked","Capsule "+str(sole)+" height "+str(body.height)+" penetration "+str(depth)+" m overlaps "+str(overlaps.map(func(hit: Dictionary): return assembly._hit_record(hit.collider,hit.shape))))
	var support_policy: Dictionary = _native_permit.get("surface",{}) if _native_permit.get("request") == r else r.get("surface",{})
	if body.locomotion in ["flying","swimming"] or (_native_permit.get("request") == r and (_native_permit.get("falling",false) or _native_permit.get("winged",false))):
		pass # Full volume, bounds and occupants still apply to airborne poses.
	elif not support_policy.is_empty():
		# Use the existing live MOVE kernel for continued poses, including Jolt's
		# finite-triangle endpoint tolerance. The dormant capsule never joins the
		# world, and this query cannot displace a saved actor or relax its volume.
		var dormant := CharacterBody3D.new()
		var collider := CollisionShape3D.new(); collider.shape = shape; dormant.add_child(collider)
		var motor := preload("res://scripts/move/actor_motor.gd").new()
		motor.configure(dormant,collider,assembly,r.layout_ticket)
		motor._separating = separating + replacing
		# After a physics frame the candidate collider is in this space.
		# The detached support witness must exclude exactly the same actor
		# as the full-volume recheck, never a neighbor or a floor collider.
		var incumbent := RID()
		if not excluded.is_empty() and _bodies.has(r.actor):
			var own: RID = _bodies[r.actor].node.get_rid()
			if own in excluded: incumbent = own
		var support: Dictionary = motor.certify_ground_support(space,centre,support_policy,0.08,incumbent)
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
		if not replacing.is_empty() and incumbent.node.get_rid() in replacing: continue
		if _native_permit.get("request") == r and _native_permit.has("margin"):
			var actual_shape: CapsuleShape3D = incumbent.motor._shape.shape
			if capsule_route_overlaps(centre,centre,shape.height,shape.radius,incumbent.node.global_position,actual_shape.height,actual_shape.radius,0.0): return failure("occupied")
			continue # Continued contact uses the rounded capsule, not fresh source padding.
		var delta: Vector3 = centre-incumbent.position
		if absf(delta.y) < (float(body.height)+float(incumbent.body.height))*0.5 and Vector2(delta.x,delta.z).length() < float(body.radius)+float(incumbent.body.radius)+0.01: return failure("occupied")
	var core: RefCounted = _core.get_ref() if _core != null else null
	var player_owner: Node = core.placement if core != null else null
	var player: Dictionary = player_owner.sensory_pose(r.session,r.layout_ticket) if is_instance_valid(player_owner) else {}
	if player.get("ok",false) and capsule_route_overlaps(centre,centre,shape.height,shape.radius,player.position,player.shape.height,player.shape.radius,0.0): return failure("occupied")
	return {"ok":true,"kind":"valid","position":centre,"sole":sole,"shape":{"radius":body.radius,"height":body.height},"placement_committed":false}

## One ambient placement attempt. Probe a horizontal direction from the player,
## stop short of the first obstruction, then find a walkable floor. The normal
## commit path still checks the exact capsule, movement support and occupants.
func rest_candidate(r: Dictionary, body: Dictionary, policy: Dictionary, source: RefCounted) -> Dictionary:
	var current := _current_query(r)
	if not current.ok: return current
	var player: Dictionary = _core.get_ref().placement.sensory_pose(r.session,r.layout_ticket)
	if not player.ok: return player
	var angle: Dictionary = source.bounded(65536)
	if not angle.ok: return angle
	var direction := Vector3.FORWARD.rotated(Vector3.UP,TAU*float(angle.value)/65536.0)
	var origin: Vector3 = player.position
	var space: PhysicsDirectSpaceState3D = assembly.placement_space(r.layout_ticket)
	var far: float = policy.max_metres
	var ray := PhysicsRayQueryParameters3D.create(origin,origin+direction*far,0xffffffff,[player.rid])
	var wall := space.intersect_ray(ray)
	if not wall.is_empty():
		var cosine: float = -direction.dot(wall.normal)
		if cosine < 0.000001: return failure("blocked")
		far = origin.distance_to(wall.position)-1.25/cosine
	if far < float(policy.min_metres): return failure("blocked")
	var roll: Dictionary = source.bounded(65536)
	if not roll.ok: return roll
	var low := float(policy.min_metres) if wall.is_empty() else maxf(float(policy.min_metres),far-2.0)
	var start := origin+direction*lerpf(low,far,float(roll.value)/65535.0)
	var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(start,start+Vector3.DOWN*4.0))
	if floor_hit.is_empty() or floor_hit.normal.y < 0.70710678: return failure("blocked")
	var sole: Vector3 = floor_hit.position
	if body.locomotion == "flying": sole.y += 1.5
	return {"ok":true,"sole":sole,"forward":-direction}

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
	_bind_enemy(_bodies[r.actor])
	_index_body(r.actor)
	_invalidate_pose(r.actor)
	_receipts[key] = {"input":input,"result":result.duplicate(true)}
	_busy = false
	return result

func remove(scope: String, actor: String) -> void:
	if not _bodies.has(actor) or _bodies[actor].session != scope: return
	_unbind_enemy(_bodies[actor])
	_unindex_body(actor)
	var body: Node = _bodies[actor].node
	if is_instance_valid(body): _combat_bodies.erase(body.get_instance_id())
	_bodies[actor].motor.free()
	_bodies.erase(actor)
	_pose_revision += 1
	_membership_revision += 1
	_pose_versions.erase(actor)
	if is_instance_valid(body): body.free()

## Same encounter, feet and facing. Check the complete replacement capsule
## against live occupants and collision before publishing any change.
func change_form(owner: RefCounted, actor: String, body: Dictionary, surface: Dictionary) -> Dictionary:
	if owner!=_core.get_ref().enemies or not owner._busy or not _bodies.has(actor): return failure("stale")
	var state: Dictionary = _bodies[actor]
	if not state.last.is_empty(): return failure("pending_motion")
	var r: Dictionary = state.request.duplicate(true)
	r.surface = surface
	var sole: Vector3 = state.node.global_position-Vector3.UP*(float(state.motor._shape.shape.height)*0.5+0.01)
	var checked := validate(r,body,sole,[state.node.get_rid()])
	if not checked.ok: return checked
	state.body = body.duplicate(true)
	state.motor._shape.shape = _shape(body)
	state.node.global_position = checked.position
	state.position = checked.position
	state.node.velocity = Vector3.ZERO
	_index_body(actor)
	_invalidate_pose(actor)
	return {"ok":true}

func recheck(r: Dictionary) -> Dictionary:
	var key: String = str(r.get("session",""))+":"+str(r.get("operation",""))
	if not _receipts.has(key) or not _bodies.has(r.get("actor")): return failure("stale")
	var receipt: Dictionary = _receipts[key]
	if receipt.input.request != r: return failure("identity_conflict")
	if not _bodies[r.actor].motor.prepared_capsule_current(receipt.result,receipt.input.body): return failure("stale")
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

## NPC's first fragment needs the current centre and heading, not a sensory
## packet. Read LOC once for this pose and optional planning environment.
## No space handle escapes. Actual motion still requires its own admission.
func movement_pose(scope: String, actor: String, ticket: Dictionary, planning: bool, needs_transform := true) -> Dictionary:
	var state: Dictionary = _bodies.get(actor,{})
	if state.is_empty() or state.session != scope or state.layout_ticket != ticket or not is_instance_valid(assembly): return failure("stale")
	var location: Dictionary = assembly.actor_motion_context(ticket) if planning else {}
	var space: PhysicsDirectSpaceState3D = location.get("space") if planning else assembly.placement_space(ticket)
	var node: CharacterBody3D = state.node
	if space == null or not is_instance_valid(node) or node.get_world_3d().direct_space_state != space: return failure("stale")
	if not is_instance_valid(state.motor._shape) or not state.motor._shape.shape is CapsuleShape3D: return failure("stale")
	if not planning and not needs_transform: return {"ok":true}
	return {"ok":true,"position":node.global_position,"forward":-node.global_basis.z,"environment":location.get("environment",{})}

## AV may reuse a detached physical snapshot only while this stamp remains
## current. LOC and CORE fences are checked afresh, including across restore.
func presentation_stamp(scope: String) -> Dictionary:
	var core: RefCounted = _core.get_ref() if _core != null else null
	if core == null or _busy or not is_inside_tree() or not is_instance_valid(assembly) or not assembly.has_method("presentation_stamp"): return {}
	var state: Dictionary = core.snapshot()
	if not state.ready or state.session != scope or not core.gates.safe or core.busy(): return {}
	var location: Dictionary = assembly.presentation_stamp(scope)
	if location.is_empty(): return {}
	var stamp := {"owner":get_instance_id(),"world":get_world_3d().get_instance_id(),"frame":global_transform,"session":scope,"state":state.version,"revision":_pose_revision,"location":location}
	if get_script().resource_path == "res://scripts/move/actor_placement.gd": stamp.membership = _membership_revision
	return stamp

## Only for an AV snapshot with the same binding and membership stamp.
## Return IDs, never live bodies or authorization to read a previous pose.
## One integer comparison per resident, no list of past changes.
func presentation_changes(scope: String, after_revision: int) -> Array:
	var changed := []
	for actor: String in _pose_versions:
		if _pose_versions[actor] > after_revision and _bodies[actor].session == scope:
			changed.append(actor)
	return changed

func in_flight() -> bool:
	return _busy or _bodies.values().any(func(body): return not body.last.is_empty())

func exterior_sweeps(seconds: float, margins := {}) -> Array:
	var result := []
	for actor: String in _bodies:
		var s: Dictionary = _bodies[actor]
		# Include the full 8 m MOVE planning/forced segment and any
		# preceding voluntary fragments (NPC's 8 m/s locomotion ceiling).
		result.append({"position":s.node.global_position,"radius":8.0+float(s.body.radius)+8.0*seconds+float(margins.get(actor,0.0))})
	return result

func frame_ready(scope: String, ticket: Dictionary, delta: Vector3) -> bool:
	if _busy or not is_inside_tree(): return false
	for s: Dictionary in _bodies.values():
		if s.session != scope or s.layout_ticket != ticket or not s.last.is_empty(): return false
		if not is_instance_valid(s.node) or not s.node.is_inside_tree() or s.node.get_parent() != self or not Frame.bounded(s.node.global_position+delta): return false
		if not is_instance_valid(s.motor._shape) or s.motor._shape.disabled: return false
	return true

func translate_bodies(delta: Vector3) -> void:
	for actor: String in _bodies:
		var s: Dictionary = _bodies[actor]
		s.node.global_position += delta
		s.node.force_update_transform()
		s.node.reset_physics_interpolation()
		s.position = s.node.global_position
		_index_body(actor)
		_invalidate_pose(actor)

func _invalidate_pose(actor: String) -> void:
	_pose_revision += 1
	_pose_versions[actor] = _pose_revision

## A stamp-qualified AV read can refresh only bodies whose current generation
## changed. Missing/foreign bodies use -1 and must never establish pose reuse.
func presentation_versions(scope: String, requested: Dictionary) -> Dictionary:
	if presentation_stamp(scope).is_empty(): return {}
	var result := {}
	for actor: String in requested:
		var state: Dictionary = _bodies.get(actor,{})
		# Registered stock bodies are direct children. An unchanged body therefore
		# shares the stamp's current World3D without repeating native space lookups
		# for every sleeping resident. Other provider compositions get fresh poses.
		var valid: bool = not state.is_empty() and state.session == scope and state.layout_ticket == requested[actor] and is_instance_valid(state.node) and state.node.get_parent() == self
		result[actor] = _pose_versions.get(actor,0) if valid else -1
	return result

## Opt-in pure contact reads. Derived providers retain sensory_pose dispatch
## unless they explicitly implement this complete batch contract.
func prepared_contact_queries() -> bool:
	return get_script().resource_path == "res://scripts/move/actor_placement.gd" and is_instance_valid(assembly) and assembly.has_method("prepared_actor_queries") and assembly.prepared_actor_queries() == true
## Invocation-local batch validates each binding/body and resolves each identical
## LOC space once. Returned poses are detached from owned state.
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

## The world sweep must exclude every current body, even those too far
## away to enter the exact actor test. Keep the caster for eye validation.
## This view is only for one swept sphere, never a reusable sensory roster.
func touch_poses(scope: String, ticket: Dictionary, actors: Array, caster: String, start: Vector3, end: Vector3, radius: float) -> Dictionary:
	if not start.is_finite() or not end.is_finite() or not is_finite(radius) or radius < 0 or not is_instance_valid(assembly): return failure("invalid_contact_bounds")
	var space: PhysicsDirectSpaceState3D = assembly.placement_space(ticket)
	if space == null: return failure("stale")
	# Enclose the actual segment in a sphere about its start. Include a
	# millimetre of slack at the boundary. The exact sweep decides all hits.
	var reach := start.distance_to(end)+radius+0.001
	var poses := {}
	var excluded: Array[RID] = []
	for actor: String in actors:
		var state: Dictionary = _bodies.get(actor,{})
		if state.is_empty() or state.session != scope or state.layout_ticket != ticket: return failure("stale")
		var node: CharacterBody3D = state.node
		if not is_instance_valid(node) or not node.is_inside_tree() or node.get_world_3d().direct_space_state != space: return failure("stale")
		if not is_instance_valid(state.motor) or not is_instance_valid(state.motor._shape): return failure("stale")
		var shape := state.motor._shape.shape as CapsuleShape3D
		if shape == null: return failure("stale")
		excluded.append(node.get_rid())
		if actor != caster and node.global_position.distance_to(start) > reach+maxf(shape.radius,shape.height*0.5): continue
		var pose := _sensory_pose(scope,actor,ticket,space)
		if not pose.ok: return pose
		poses[actor] = pose
	return {"ok":true,"poses":poses,"exclude":excluded}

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
## A conservative broad phase owned by MOVE. Capsule movement/resize publishes
## membership synchronously; each candidate is still tested at its live pose.
static func _cell_range(bounds: AABB) -> Array:
	return [Vector3i((bounds.position/BODY_CELL_METRES).floor()),Vector3i((bounds.end/BODY_CELL_METRES).floor())]
func _unindex_body(actor: String) -> void:
	for cell: Vector3i in _body_cells.get(actor,[]):
		_cell_bodies[cell].erase(actor)
		if _cell_bodies[cell].is_empty(): _cell_bodies.erase(cell)
	_body_cells.erase(actor)
func _index_body(actor: String) -> void:
	var state: Dictionary = _bodies[actor]
	var shape: CapsuleShape3D = state.motor._shape.shape
	var extent := Vector3(shape.radius,shape.height*0.5,shape.radius)
	var limits := _cell_range(AABB(state.node.global_position-extent,extent*2))
	var cells := []
	if state.node.collision_layer != 0:
		# Membership is the complete inclusive box in XYZ order. A short
		# step within those same limits needs no replacement cell list.
		var prior: Array = _body_cells.get(actor,[])
		if not prior.is_empty() and prior.front() == limits[0] and prior.back() == limits[1]: return
		for x in range(limits[0].x,limits[1].x+1):
			for y in range(limits[0].y,limits[1].y+1):
				for z in range(limits[0].z,limits[1].z+1): cells.append(Vector3i(x,y,z))
	_unindex_body(actor)
	_body_cells[actor] = cells
	for cell: Vector3i in cells:
		if not _cell_bodies.has(cell): _cell_bodies[cell] = {}
		_cell_bodies[cell][actor] = true
func _nearby_bodies(bounds: AABB) -> Array:
	# Controlled/legacy compositions without indexed construction stay complete.
	if _body_cells.size() != _bodies.size(): return _bodies.keys()
	var limits := _cell_range(bounds)
	if limits[0] == limits[1]: return _cell_bodies.get(limits[0],{}).keys()
	var size: Vector3i = limits[1]-limits[0]+Vector3i.ONE
	if size.x*size.y*size.z >= maxi(1,ceili(_bodies.size()*0.5)): return _bodies.keys()
	var actors := {}
	for x in range(limits[0].x,limits[1].x+1):
		for y in range(limits[0].y,limits[1].y+1):
			for z in range(limits[0].z,limits[1].z+1):
				for actor: String in _cell_bodies.get(Vector3i(x,y,z),{}): actors[actor] = true
	return actors.keys()
func ground_route_clear(scope: String, ticket: Dictionary, from: Vector3, to: Vector3, height: float, radius: float, margin: float) -> bool:
	var lo := from.min(to); var hi := from.max(to)
	var extent := Vector3(radius+margin,height*0.5+margin,radius+margin)
	for actor: String in _nearby_bodies(AABB(lo-extent,hi-lo+extent*2)):
		var state: Dictionary = _bodies[actor]
		if state.session != scope or state.layout_ticket != ticket or not is_instance_valid(state.node) or state.node.collision_layer == 0: continue
		var shape: CapsuleShape3D = state.motor._shape.shape
		var position: Vector3 = state.node.global_position
		var combined := radius+shape.radius+margin
		if position.x < lo.x-combined or position.x > hi.x+combined or position.z < lo.z-combined or position.z > hi.z+combined: continue
		if position.y < lo.y-(height+shape.height)*0.5-margin or position.y > hi.y+(height+shape.height)*0.5+margin: continue
		if capsule_route_overlaps(from,to,height,radius,position,shape.height,shape.radius,margin): return false
	return true

## The physics query snapshot can retain a body's old pose during this packet.
## Callers first check current registry capsules, then may exclude only these
## exact owned bodies from the stale snapshot; unknown bodies remain blocking.
func current_route_contact(scope: String, ticket: Dictionary, from: Vector3, to: Vector3, height: float, radius: float, margin: float) -> Dictionary:
	# Air and ground share current MOVE occupancy, even before native snapshots
	# publish a newly committed NPC pose. Only an obstructed corridor needs the
	# bounded first-contact refinement; no contact result survives this query.
	if ground_route_clear(scope,ticket,from,to,height,radius,margin): return {"blocked":false}
	if not ground_route_clear(scope,ticket,from,from,height,radius,margin): return {"blocked":true,"fraction":0.0,"normal":Vector3.ZERO,"recovery":true}
	var low := 0.0; var high := 1.0
	for index in 16:
		var mid := (low+high)*0.5
		if ground_route_clear(scope,ticket,from,from.lerp(to,mid),height,radius,margin): low = mid
		else: high = mid
	var endpoint := from.lerp(to,high)
	var extent := Vector3(radius+margin,height*0.5+margin,radius+margin)
	var normal := Vector3.ZERO; var opposition := 0.0
	var bounds := AABB(from.min(endpoint)-extent,(endpoint-from).abs()+extent*2)
	for actor: String in _nearby_bodies(bounds):
		var state: Dictionary = _bodies[actor]
		if state.session != scope or state.layout_ticket != ticket or not is_instance_valid(state.node) or state.node.collision_layer == 0: continue
		var shape: CapsuleShape3D = state.motor._shape.shape
		var centre: Vector3 = state.node.global_position
		if not capsule_route_overlaps(from,endpoint,height,radius,centre,shape.height,shape.radius,margin): continue
		var axis := maxf(0,height*0.5-radius)+maxf(0,shape.height*0.5-shape.radius)
		var points := Geometry3D.get_closest_points_between_segments(from,endpoint,centre-Vector3.UP*axis,centre+Vector3.UP*axis)
		var candidate: Vector3 = (points[0]-points[1]).normalized()
		if candidate.dot(to-from) < opposition: normal = candidate; opposition = candidate.dot(to-from)
	return {"blocked":true,"fraction":low,"normal":normal,"recovery":normal.length_squared() < 0.5}

## Only commit() after the live enemy/native permit can populate this index.
## It deliberately tracks membership, independent of AI state and proxy pose.
func _enemy_group(scope: String, ticket: Dictionary) -> Dictionary:
	for group in _enemy_groups:
		if group.scope == scope and group.ticket == ticket: return group
	return {}

func _bind_enemy(state: Dictionary) -> void:
	var group := _enemy_group(state.session,state.layout_ticket)
	if group.is_empty():
		var bodies: Array[RID] = []
		group = {"scope":state.session,"ticket":state.layout_ticket.duplicate(true),"bodies":bodies}
		_enemy_groups.append(group)
	state.enemy_rid = state.node.get_rid()
	group.bodies.append(state.enemy_rid)

func _unbind_enemy(state: Dictionary) -> void:
	if not state.has("enemy_rid"): return
	var group := _enemy_group(state.session,state.layout_ticket)
	group.bodies.erase(state.enemy_rid)
	state.erase("enemy_rid")
	if group.bodies.is_empty(): _enemy_groups.erase(group)

func exclude_enemies(scope: String, ticket: Dictionary, excluded: Array[RID]) -> bool:
	var group := _enemy_group(scope,ticket)
	if group.is_empty(): return false
	excluded.append_array(group.bodies)
	return true

func current_body(scope: String, ticket: Dictionary, node: Object) -> bool:
	if not is_instance_valid(node): return false
	var actor: String = _combat_bodies.get(node.get_instance_id(),"")
	return _bodies.has(actor) and _bodies[actor].node == node and _bodies[actor].session == scope and _bodies[actor].layout_ticket == ticket

## Door closure consults current MOVE poses before a same-packet flight commit
## necessarily reaches the native snapshot. No occupancy proof is retained.
## Current capsule projection for moving source geometry. Native space queries
## may still see the previous pose after an NPC commits in this same interval.
## Narrow spatial lookup; no actor mutation or retained query proof.
func source_occupants(scope: String, ticket: Dictionary, bounds: AABB) -> Array:
	var result := []
	for actor: String in _nearby_bodies(bounds):
		var s: Dictionary = _bodies[actor]
		if s.session != scope or s.layout_ticket != ticket or s.node.collision_layer == 0: continue
		var shape: CapsuleShape3D = s.motor._shape.shape
		var extent := Vector3(shape.radius,shape.height*0.5,shape.radius)
		if not bounds.intersects(AABB(s.node.global_position-extent,extent*2)): continue
		result.append({"actor":actor,"position":s.node.global_position,"height":shape.height,"radius":shape.radius})
	return result

func current_box_occupied(scope: String, ticket: Dictionary, transform: Transform3D, size: Vector3) -> bool:
	var bounds := transform*AABB(-size*0.5,size)
	for actor: String in _nearby_bodies(bounds.grow(0.005)):
		var s: Dictionary = _bodies[actor]
		if s.session != scope or s.layout_ticket != ticket or s.node.collision_layer == 0: continue
		var shape: CapsuleShape3D = s.motor._shape.shape
		if _capsule_box(s.node.global_position,shape.height,shape.radius,transform,size): return true
	return player_box_occupied(scope,ticket,transform,size)

func player_box_occupied(scope: String, ticket: Dictionary, transform: Transform3D, size: Vector3) -> bool:
	var core: RefCounted = _core.get_ref()
	if is_instance_valid(core.placement):
		var player: Dictionary = core.placement.sensory_pose(scope,ticket)
		if player.get("ok",false) and _capsule_box(player.position,player.shape.height,player.shape.radius,transform,size): return true
	return false

static func _capsule_box(position: Vector3, height: float, radius: float, transform: Transform3D, size: Vector3) -> bool:
	# Qualified stock doors have unit upright bases. Other boxes conservatively
	# keep collision pending instead of licensing overlap with an actual body.
	if transform.basis.y.distance_to(Vector3.UP) > 0.00001 or absf(transform.basis.x.length()-1) > 0.00001 or absf(transform.basis.z.length()-1) > 0.00001: return (transform*AABB(-size*0.5,size)).intersects(AABB(position-Vector3(radius,height*0.5,radius),Vector3(radius*2,height,radius*2)))
	var p: Vector3 = transform.affine_inverse()*position
	var half := size*0.5
	var segment_half := maxf(0,height*0.5-radius)
	var separation := Vector3(maxf(0,absf(p.x)-half.x),maxf(0,absf(p.y)-half.y-segment_half),maxf(0,absf(p.z)-half.z))
	return separation.length_squared() <= (radius+0.005)*(radius+0.005)

func current_body_overlaps(scope: String, ticket: Dictionary, node: Object, shape: CapsuleShape3D, position: Vector3, margin: float) -> bool:
	if not current_body(scope,ticket,node): return true
	var state: Dictionary = _bodies[_combat_bodies[node.get_instance_id()]]
	if node.collision_layer == 0: return false
	var other: CapsuleShape3D = state.motor._shape.shape
	return capsule_route_overlaps(position,position,shape.height,shape.radius,node.global_position,other.height,other.radius,margin)

func _motion_current(owner: RefCounted, scope: String, actor: String, ticket: Dictionary) -> bool:
	return _motion_context(owner,scope,actor,ticket).ok

func _motion_context(owner: RefCounted, scope: String, actor: String, ticket: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref() if _core != null else null
	if core == null or owner != core.movement or core.snapshot().session != scope or not core.gates.simulation() or not _bodies.has(actor) or _bodies[actor].session != scope or _bodies[actor].layout_ticket != ticket: return failure("stale")
	return _current_query(_bodies[actor].request,true)

## A remembered destination can be close in metres but behind a frame.
## Only the first solid counts. This probe cannot select or operate a door.
func static_route_blocker(owner: RefCounted, scope: String, actor: String, ticket: Dictionary, start: Vector3, destination: Vector3) -> Dictionary:
	var current := _motion_context(owner,scope,actor,ticket)
	if not current.ok: return current
	var body: CharacterBody3D = _bodies[actor].node
	if not is_instance_valid(body) or body.global_position != start or not destination.is_finite(): return failure("stale")
	var space: PhysicsDirectSpaceState3D = current.get("space")
	if space == null: space = assembly.placement_space(ticket)
	if space == null or space != body.get_world_3d().direct_space_state: return failure("stale")
	var ray := PhysicsRayQueryParameters3D.create(start,destination,0xffffffff,[body.get_rid()])
	ray.hit_from_inside = true
	if measure_motion:
		var sample := _motion_sample(actor)
		sample.route_rays = sample.get("route_rays",0)+1
	var hit := space.intersect_ray(ray)
	if not hit.get("collider") is StaticBody3D: return {"ok":true,"blocked":false}
	# An earlier mover may already occupy the line in this interval,
	# before its new pose reaches the physics snapshot. Check only the
	# segment up to the hit, treating the ray as a zero-radius capsule.
	var end: Vector3 = hit.position
	var bounds := AABB(start.min(end),(end-start).abs()).grow(0.001)
	for other: Dictionary in source_occupants(scope,ticket,bounds):
		if other.actor != actor and capsule_route_overlaps(start,end,0,0,other.position,other.height,other.radius,0):
			return {"ok":true,"blocked":false}
	var placement: Node = _core.get_ref().placement
	if is_instance_valid(placement):
		var player: Dictionary = placement._sensory_pose(scope,ticket,space)
		if player.ok and capsule_route_overlaps(start,end,0,0,player.position,player.shape.height,player.shape.radius,0):
			return {"ok":true,"blocked":false}
	return {"ok":true,"blocked":true}

## Pure bounded native NPC route; planning never moves the physical body.
func probe_motion(owner: RefCounted, scope: String, actor: String, ticket: Dictionary, displacement: Vector3, tuning: Dictionary, mode: String, clearance_height := 0.0) -> Dictionary:
	if not measure_motion: return _probe_motion(owner,scope,actor,ticket,displacement,tuning,mode,clearance_height)
	var started := Time.get_ticks_usec()
	var result := _probe_motion(owner,scope,actor,ticket,displacement,tuning,mode,clearance_height)
	_record_probe(actor,displacement,started,result)
	return result
func _record_probe(actor: String, displacement: Vector3, started: int, result: Dictionary) -> void:
	var sample := _motion_sample(actor)
	sample.calls += 1; sample.long_calls += int(displacement.length() > 0.5); sample.usec += Time.get_ticks_usec()-started
	var kind: String = result.get("kind","clear" if result.ok else "unavailable")
	sample.results[kind] = int(sample.results.get(kind,0))+1
func _motion_sample(actor: String) -> Dictionary:
	if not motion_costs.has(actor): motion_costs[actor] = {"calls":0,"long_calls":0,"usec":0,"segments":0,"motor_usec":0,"results":{},"searches":0,"candidates":0}
	return motion_costs[actor]
func _probe_motion(owner: RefCounted, scope: String, actor: String, ticket: Dictionary, displacement: Vector3, tuning: Dictionary, mode: String, clearance_height := 0.0) -> Dictionary:
	var prepared := _motion_context(owner,scope,actor,ticket)
	if not prepared.ok: return failure("stale")
	return _probe_current_motion(scope,actor,displacement,tuning,mode,clearance_height,prepared)

## Called only after this operation's admission, with no intervening callback.
## No authorization token or query result survives this synchronous call.
func _admitted_probe(scope: String, actor: String, displacement: Vector3, tuning: Dictionary, mode: String, prepared: Dictionary = {}) -> Dictionary:
	if not measure_motion: return _probe_current_motion(scope,actor,displacement,tuning,mode,0.0,prepared)
	var started := Time.get_ticks_usec()
	var result := _probe_current_motion(scope,actor,displacement,tuning,mode,0.0,prepared)
	_record_probe(actor,displacement,started,result)
	return result
func _probe_current_motion(scope: String, actor: String, displacement: Vector3, tuning: Dictionary, mode: String, clearance_height := 0.0, prepared: Dictionary = {}) -> Dictionary:
	if not displacement.is_finite() or displacement.length() > 8.0 or mode not in ["ground","aquatic","air"]: return failure("invalid_segment")
	if mode == "ground" and absf(displacement.y) > 0.000001: return failure("ground_vertical_request")
	var state: Dictionary = _bodies[actor]
	if (mode == "aquatic") != (state.body.locomotion == "swimming"): return failure("locomotion_mismatch")
	if mode == "air" and state.body.locomotion != "flying" and not _core.get_ref().movement.winged(actor): return failure("locomotion_mismatch")
	var position: Vector3 = state.node.global_position
	if clearance_height == 0.0: return _probe_body_motion(scope,actor,displacement,tuning,mode,position,prepared)
	var original: CollisionShape3D = state.motor._shape
	if not is_finite(clearance_height) or clearance_height < float(state.body.radius)*2 or clearance_height > float(state.body.height): return failure("invalid_clearance")
	position += Vector3.UP*(clearance_height-float(original.shape.height))*0.5
	if not state.motor.resize(clearance_height,position,tuning): return failure("clearance_blocked")
	# A detached query shape, never installed on the physical body. Only the
	# synchronous pure geometry kernel borrows this view; no callback can run here.
	var query_shape := CollisionShape3D.new()
	query_shape.shape = _shape({"radius":state.body.radius,"height":clearance_height})
	state.motor._shape = query_shape
	var result := _probe_body_motion(scope,actor,displacement,tuning,mode,position,prepared)
	state.motor._shape = original
	query_shape.free()
	return result

## Read-only bounded polyline from the current body. Each leg sweeps the full
## capsule and current occupancy, including prospective vertical clearance.
## NPC consumes the detached plan only as a clue; execution always probes again.
func probe_air_route(owner: RefCounted, scope: String, actor: String, ticket: Dictionary, points: Array, tuning: Dictionary) -> Dictionary:
	var admitted := _motion_context(owner,scope,actor,ticket)
	if not admitted.ok: return admitted
	var s: Dictionary = _bodies[actor]
	if (s.body.locomotion != "flying" and not owner.winged(actor)) or points.is_empty() or points.size() > 3: return failure("invalid_air_route")
	var position: Vector3 = s.node.global_position
	var length := 0.0
	var path: Array = [position]
	var shape := {}
	for point: Variant in points:
		if not point is Vector3 or not point.is_finite(): return failure("invalid_air_route")
		length += position.distance_to(point)
		if length > 8.0: return failure("invalid_air_route")
		var checked := _probe_body_motion(scope,actor,point-position,tuning,"air",position,admitted)
		if not checked.ok: return checked
		path.append_array(checked.path.slice(1)); position = checked.position; shape = checked.shape
	return {"ok":true,"position":position,"path":path,"shape":shape}

func _route_context(owner: RefCounted, scope: String, actor: String, ticket: Dictionary, start: Vector3) -> Dictionary:
	var prepared := _motion_context(owner,scope,actor,ticket)
	if not prepared.ok: return failure("stale")
	var state: Dictionary = _bodies[actor]
	var motor: Node = state.motor
	var player: Node = _core.get_ref().placement
	if (not prepared.get("prepared",false) or motor.get_script() != preload("res://scripts/move/actor_motor.gd")
			or motor.assembly != assembly or not motor._stock_floor_queries()
			or not is_instance_valid(player) or player.get_script() != preload("res://scripts/move/placement_authority.gd")):
		return {"ok":true,"available":false}
	if (not is_instance_valid(state.node) or state.node != motor._actor or state.node.get_world_3d().direct_space_state != prepared.space
			or not is_instance_valid(motor._shape) or motor._shape.get_parent() != state.node or not motor._shape.shape is CapsuleShape3D):
		return failure("stale")
	if state.node.global_position != start: return failure("pose_changed")
	var loaded: Dictionary = prepared.environment
	if not loaded.get("ok",false): return failure("loaded_geometry_unavailable")
	prepared.available = true
	return prepared

## One read-only dry search. A successful endpoint has already passed the
## same full-volume test that a fresh segment would perform at its start.
## Keep both the player and the common vertical leg local to this call.
func first_air_route(owner: RefCounted, scope: String, actor: String, ticket: Dictionary, start: Vector3, across: Vector3, offsets: Array[Vector3], angles: Array[float], tuning: Dictionary, bounds: AABB, level: Array[Vector3] = [], directions: Array[Vector3] = []) -> Dictionary:
	if offsets.size() > 16 or angles.size() > 17 or level.size() > 16 or directions.size() > 16 or not across.is_finite(): return failure("invalid_air_route")
	for motion: Vector3 in directions:
		if not motion.is_finite() or motion.length() > 8.0: return failure("invalid_air_route")
	for offset: Vector3 in offsets:
		if not offset.is_finite(): return failure("invalid_air_route")
	for angle: float in angles:
		if not is_finite(angle): return failure("invalid_air_route")
	var prepared := _route_context(owner,scope,actor,ticket,start)
	if not prepared.ok or not prepared.available: return prepared
	var state: Dictionary = _bodies[actor]
	if state.body.locomotion != "flying" and not owner.winged(actor): return failure("invalid_air_route")
	var motor: Node = state.motor
	if not motor.start_clear(prepared.space,start,tuning): return {"ok":true,"available":true}
	var selected := _air_search(scope,actor,ticket,start,across,offsets,angles,tuning,bounds,level,directions,prepared,motor)
	motor.finish_probe()
	return selected

func _air_search(scope: String, actor: String, ticket: Dictionary, start: Vector3, across: Vector3, offsets: Array[Vector3], angles: Array[float], tuning: Dictionary, bounds: AABB, level: Array[Vector3], directions: Array[Vector3], prepared: Dictionary, motor: Node) -> Dictionary:
	var sweep := AirSweep.new(motor,prepared.space,tuning)
	var sample: Dictionary = _motion_sample(actor) if measure_motion else {}
	if measure_motion: sample.searches += 1
	prepared.search = {"sweep":sweep,"player":_player_capsule(scope,ticket,prepared)}
	for offset: Vector3 in offsets:
		var align := start+offset
		var length := start.distance_to(align)
		var rise := _air_leg(scope,actor,start,align,length,sweep,sample,prepared,bounds)
		if not rise.ok: continue
		var crossing := across.limit_length(8.0-length)
		for angle: float in angles:
			var next := align+crossing.rotated(Vector3.UP,angle)
			var total := length+Vector3(rise.position).distance_to(next)
			if _air_leg(scope,actor,rise.position,next,total,sweep,sample,prepared,bounds).ok:
				return {"ok":true,"available":true,"route":align,"end":next,"length":length+crossing.length()}
	# Explicit single legs replace the height × yaw grid for local flight.
	# The full capsule, bounds and current occupancy still apply to each.
	if not directions.is_empty():
		for motion: Vector3 in directions:
			var next := start+motion
			var length := start.distance_to(next)
			if _air_leg(scope,actor,start,next,length,sweep,sample,prepared,bounds).ok:
				return {"ok":true,"available":true,"route":next,"length":length}
		return {"ok":true,"available":true}
	# Preserve the original addition order and yaw order. The horizontal
	# endpoint is common to all heights in this one search.
	var ends: Array[Vector3] = []
	for angle: float in angles: ends.append(start+across.rotated(Vector3.UP,angle))
	for offset: Vector3 in offsets:
		for end: Vector3 in ends:
			var next := end+offset
			var length := start.distance_to(next)
			if _air_leg(scope,actor,start,next,length,sweep,sample,prepared,bounds).ok:
				return {"ok":true,"available":true,"route":next,"length":length}
	# Final level proposals use the requested displacement directly (as in
	# probe_motion), then the native endpoint as the waypoint.
	for motion: Vector3 in level:
		var checked := _admitted_probe(scope,actor,motion,tuning,"air",prepared)
		if checked.ok and checked.position.distance_to(start) > 0.3 and _dry_bounds(checked,prepared.environment.bounds,bounds).ok:
			return {"ok":true,"available":true,"route":checked.position,"level":true}
	return {"ok":true,"available":true}

func _air_leg(scope: String, actor: String, start: Vector3, end: Vector3, length: float, sweep: AirSweep, sample: Dictionary, prepared: Dictionary, bounds: AABB) -> Dictionary:
	if length > 8.0 or not end.is_finite(): return failure("invalid_air_route")
	var displacement := end-start
	var started: int = Time.get_ticks_usec() if measure_motion else 0
	var checked := sweep.probe(start,displacement)
	if measure_motion:
		sample.candidates += 1
		sample.segments += 1; sample.motor_usec += Time.get_ticks_usec()-started
	if not checked.ok: return checked
	checked = _check_occupancy(scope,actor,checked,sweep.motor._shape.shape,prepared.search.player,sweep.tuning)
	if not checked.ok: return checked
	return _dry_bounds(checked,prepared.environment.bounds,bounds)

## Only NPC's qualified dry, nonstationary ground proposals enter here.
## Fresh admission after a failed step or on reaching a waypoint. Return a waypoint only,
## never a commitment or proof for the next (usually much shorter) step.
func first_ground_route(owner: RefCounted, scope: String, actor: String, ticket: Dictionary, start: Vector3, motions: Array[Vector3], tuning: Dictionary, bounds: AABB, follow_edge := false) -> Dictionary:
	if motions.size() > 16: return failure("invalid_segment")
	var prepared := _route_context(owner,scope,actor,ticket,start)
	if not prepared.ok or not prepared.available: return prepared
	var motor: Node = _bodies[actor].motor
	var selected := _ground_search(scope,actor,ticket,start,motions,tuning,bounds,prepared,motor,follow_edge)
	motor.finish_probe()
	return selected

func _ground_search(scope: String, actor: String, ticket: Dictionary, start: Vector3, motions: Array[Vector3], tuning: Dictionary, bounds: AABB, prepared: Dictionary, motor: Node, follow_edge: bool) -> Dictionary:
	var loaded: Dictionary = prepared.environment
	if measure_motion: _motion_sample(actor).searches += 1
	var support: Dictionary = motor._ground_start(prepared.space,start,tuning,false)
	if not support.ok: return {"ok":true,"available":true}
	prepared.search = {
		"space":prepared.space,"start":start,"normal":support.normal,
		"parameters":PhysicsTestMotionParameters3D.new(),"hit":PhysicsTestMotionResult3D.new(),
		"player":_player_capsule(scope,ticket,prepared)
	}
	for motion: Vector3 in motions:
		if motion.length_squared() < 1e-12: return {"ok":true,"available":false}
		if measure_motion: _motion_sample(actor).candidates += 1
		if follow_edge: prepared.search.check_edge = true
		var checked := _admitted_probe(scope,actor,motion,tuning,"ground",prepared)
		if follow_edge:
			# The first leg is a direct test. Resume normal tactics unless
			# the current capsule still encounters a low static edge.
			if not prepared.search.get("low_edge",false): return {"ok":true,"available":true}
			prepared.search.erase("check_edge")
			follow_edge = false
			continue
		if checked.ok and checked.position.distance_to(start) > 0.3 and _dry_bounds(checked,loaded.bounds,bounds).ok:
			return {"ok":true,"available":true,"route":checked.position}
	return {"ok":true,"available":true}

func _player_capsule(scope: String, ticket: Dictionary, prepared: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if is_instance_valid(core.placement) and not core.player_actor.is_empty():
		var script: Script = core.placement.get_script()
		var stock: bool = script != null and script.resource_path == "res://scripts/move/placement_authority.gd"
		return core.placement._sensory_pose(scope,ticket,prepared.space) if prepared.get("prepared",false) and stock else core.placement.sensory_pose(scope,ticket)
	return {}

func _probe_body_motion(scope: String, actor: String, displacement: Vector3, tuning: Dictionary, mode: String, position: Vector3, prepared: Dictionary = {}) -> Dictionary:
	var state: Dictionary = _bodies[actor]
	var candidate := prepared.has("search")
	var player: Dictionary = prepared.search.player if candidate else _player_capsule(scope,state.layout_ticket,prepared)
	var started: int = Time.get_ticks_usec() if measure_motion else 0
	var checked: Dictionary
	if candidate and mode == "ground": checked = state.motor._ground_candidate(prepared.search,displacement,tuning)
	elif candidate: checked = prepared.search.sweep.probe(position,displacement)
	else: checked = state.motor.segment(position,displacement,tuning,mode == "ground")
	if measure_motion:
		var sample := _motion_sample(actor)
		sample.segments += 1; sample.motor_usec += Time.get_ticks_usec()-started
	if not checked.ok: return checked
	return _check_occupancy(scope,actor,checked,state.motor._shape.shape,player,tuning)

# The engine handles static contacts. MOVE's current registry additionally
# catches neighboring actors moved earlier in this same physics packet.
func _check_occupancy(scope: String, actor: String, checked: Dictionary, shape: CapsuleShape3D, player: Dictionary, tuning: Dictionary) -> Dictionary:
	if checked.path.size() > 1 and _route_occupied(scope,actor,checked.path,shape,player,float(tuning.motion_margin)): return failure("occupied")
	return {"ok":true,"position":checked.position,"path":checked.path,"deflected":checked.get("deflected",false),"shape":{"radius":float(shape.radius),"height":float(shape.height)}}

func _route_occupied(scope: String, actor: String, path: Array, shape: CapsuleShape3D, player: Dictionary, margin: float) -> bool:
	var height := shape.height
	var radius := shape.radius
	if player.get("ok",false) and _path_overlaps(path,height,radius,player.position,player.shape.height,player.shape.radius,margin): return true
	var route_bounds := AABB(path[0],Vector3.ZERO)
	for point: Vector3 in path: route_bounds = route_bounds.expand(point)
	var query_extent := Vector3(radius+margin,height*0.5+margin,radius+margin)
	for other in _nearby_bodies(AABB(route_bounds.position-query_extent,route_bounds.size+query_extent*2)):
		if other == actor: continue
		var occupied: Dictionary = _bodies[other]
		if occupied.session != scope or occupied.node.collision_layer == 0: continue
		var combined: float = radius+float(occupied.body.radius)+margin
		var centre: Vector3 = occupied.node.global_position
		if centre.x < route_bounds.position.x-combined or centre.x > route_bounds.end.x+combined or centre.z < route_bounds.position.z-combined or centre.z > route_bounds.end.z+combined: continue
		var other_height: float = occupied.motor._shape.shape.height
		var vertical := (height+other_height)*0.5+margin
		if centre.y < route_bounds.position.y-vertical or centre.y > route_bounds.end.y+vertical: continue
		if _path_overlaps(path,height,radius,centre,other_height,occupied.body.radius,margin): return true
	return false

static func _path_overlaps(path: Array, height: float, radius: float, centre: Vector3, other_height: float, other_radius: float, margin: float) -> bool:
	for i in range(1,path.size()):
		if capsule_route_overlaps(path[i-1],path[i],height,radius,centre,other_height,other_radius,margin): return true
	return false

## Each sequence has one physical result. Retrying cannot repeat travel.
func advance_actor(owner: RefCounted, r: Dictionary, tuning: Dictionary) -> Dictionary:
	var valid := _advance_request(owner,r)
	if not valid.ok: return valid
	if valid.has("result"): return valid.result
	var checked := _admitted_probe(r.session,r.actor,r.motion,tuning,r.mode,valid.context)
	return _commit_motion(_bodies[r.actor],r,checked,tuning)

func resting_on_ground(owner: RefCounted, scope: String, actor: String, ticket: Dictionary, tuning: Dictionary) -> bool:
	if not _motion_context(owner,scope,actor,ticket).ok: return false
	var state: Dictionary = _bodies[actor]
	return state.motor.certify_ground_support(state.node.get_world_3d().direct_space_state,state.node.global_position,tuning,float(tuning.contact_gap)*2).ok

## As with voluntary travel, the current actor registry supplements the native
## sweeps. Occupancy can block a push without cancelling gravity on later ticks.
func advance_forced(owner: RefCounted, r: Dictionary, tuning: Dictionary) -> Dictionary:
	var valid := _advance_request(owner,r)
	if not valid.ok: return valid
	if valid.has("result"): return valid.result
	var state: Dictionary = _bodies[r.actor]
	if not r.motion.is_finite() or r.motion.length() > 8.0 or r.motion.y != 0 or not is_finite(r.drop) or r.drop < 0 or r.drop > 5.00001: return failure("invalid_forced_segment")
	if r.mode not in ["ground","air"] or (r.mode == "air" and state.body.locomotion != "flying" and not owner.winged(r.actor)): return failure("locomotion_mismatch")
	var player := _player_capsule(r.session,r.layout_ticket,valid.context)
	var shape: CapsuleShape3D = state.motor._shape.shape
	var checked: Dictionary = state.motor.forced_segment(r.from,r.motion,tuning,r.airborne,r.drop)
	if checked.ok:
		if _route_occupied(r.session,r.actor,checked.path,shape,player,float(tuning.motion_margin)):
			checked = failure("occupied")
		else:
			checked.shape = {"radius":float(shape.radius),"height":float(shape.height)}
			var loaded: Dictionary = valid.context.get("environment",{})
			if loaded.is_empty(): loaded = assembly.actor_environment(r.layout_ticket)
			if not loaded.get("ok",false): return failure("loaded_geometry_unavailable")
			checked = _dry_bounds(checked,loaded.bounds,loaded.bounds)
	var result := _commit_motion(state,r,checked,tuning)
	result.airborne = checked.get("airborne",r.airborne)
	state.last.result.airborne = result.airborne
	return result

func _advance_request(owner: RefCounted, r: Dictionary) -> Dictionary:
	var prepared := _motion_context(owner,r.get("session",""),r.get("actor",""),r.get("layout_ticket",{}))
	if not prepared.ok: return failure("stale")
	var s: Dictionary = _bodies[r.actor]
	if r.get("sequence") == s.sequence: return {"ok":true,"result":s.last.result.duplicate(true)} if s.last.get("request") == r else failure("identity_conflict")
	if r.get("from") != s.node.global_position: return failure("pose_changed")
	if r.get("sequence") != s.sequence+1 or not r.get("motion") is Vector3 or not r.get("forward") is Vector3 or not r.forward.is_finite() or absf(r.forward.y) > 0.000001 or absf(r.forward.length()-1) > 0.000001: return failure("invalid_motion")
	return {"ok":true,"context":prepared}

## A dry environment is authorized before entry. This entire operation is pure
## geometry through commitment: no callbacks or cross-frame proof caching.
## A rejected attempt leaves heading/sequence untouched for ordinary detours.
func try_advance_actor(owner: RefCounted, r: Dictionary, tuning: Dictionary, bounds: AABB) -> Dictionary:
	var valid := _advance_request(owner,r)
	if not valid.ok: return valid
	if valid.has("result"): return {"ok":true,"available":true,"committed":true,"result":valid.result,"checked":{}}
	if r.get("mode") not in ["ground","air"] or not bounds.position.is_finite() or not bounds.size.is_finite() or bounds.size.x <= 0 or bounds.size.y <= 0 or bounds.size.z <= 0: return failure("invalid_dry_environment")
	var pure_facts: bool = assembly.has_method("actor_environment_facts")
	var loaded: Dictionary = valid.context.get("environment",{})
	if loaded.is_empty(): loaded = assembly.actor_environment_facts(r.layout_ticket) if pure_facts else assembly.actor_environment(r.layout_ticket)
	if not loaded.get("ok",false): return failure("loaded_geometry_unavailable")
	# Compact LOC facts are a pure owner projection. Legacy collaborators may
	# perform callbacks, so retain fresh admission after their handoff.
	if not pure_facts and not _motion_current(owner,r.session,r.actor,r.layout_ticket): return failure("stale")
	var checked := _admitted_probe(r.session,r.actor,r.motion,tuning,r.mode,valid.context if pure_facts else {})
	if checked.ok: checked = _dry_bounds(checked,loaded.bounds,bounds)
	if not checked.ok: return {"ok":true,"available":true,"committed":false,"checked":checked}
	return {"ok":true,"available":true,"committed":true,"checked":checked,"result":_commit_motion(_bodies[r.actor],r,checked,tuning)}

func _dry_bounds(checked: Dictionary, loaded: AABB, bounds: AABB) -> Dictionary:
	var extent := Vector3(float(checked.shape.radius),float(checked.shape.height)*0.5,float(checked.shape.radius))
	var distinct := bounds != loaded
	for position: Vector3 in checked.path:
		if not loaded.has_point(position-extent) or not loaded.has_point(position+extent): return failure("outside_loaded_geometry")
		if distinct and (not bounds.has_point(position-extent) or not bounds.has_point(position+extent)): return failure("outside_media_scope")
	return checked

## The consumer has advanced its cursor and owns any copied media/contact work.
## Keep a physical result only until that handoff, never for the body's lifetime.
func release_motion(owner: RefCounted, scope: String, actor: String, sequence: int) -> bool:
	var core: RefCounted = _core.get_ref()
	if owner != core.movement or not _bodies.has(actor): return false
	var s: Dictionary = _bodies[actor]
	if s.session != scope or core.snapshot().session != scope or s.sequence != sequence: return false
	s.last.clear()
	return true

## Horizontal yaw of an upright capsule changes neither occupancy nor support.
## Keep normal admission, sequence, pose invalidation and release without a sweep.
func turn_actor(owner: RefCounted, r: Dictionary) -> Dictionary:
	if r.get("motion") != Vector3.ZERO: return failure("invalid_motion")
	var valid := _advance_request(owner,r)
	if not valid.ok: return valid
	if valid.has("result"): return valid.result
	return _commit_pose(_bodies[r.actor],r,r.from,"turned",{"path":[r.from],"blocked":false})

func _commit_motion(s: Dictionary, r: Dictionary, checked: Dictionary, tuning: Dictionary) -> Dictionary:
	var node: CharacterBody3D = s.node
	var start := node.global_position
	var performed: Dictionary
	if checked.ok:
		performed = s.motor.perform(checked,tuning)
		s.position = node.global_position
		_index_body(r.actor)
	else:
		performed = {"path":[start],"blocked":true}
	return _commit_pose(s,r,start,"moved" if checked.ok else checked.get("kind","blocked"),performed)

func _commit_pose(s: Dictionary, r: Dictionary, start: Vector3, kind: String, performed: Dictionary) -> Dictionary:
	var node: CharacterBody3D = s.node
	var basis := node.basis
	node.basis = Basis.looking_at(r.forward,Vector3.UP)
	var position := node.global_position
	if position != start or node.basis != basis: _invalidate_pose(r.actor)
	var result := {"ok":true,"kind":kind,"position":position,"travel":position-start,"blocked":performed.blocked}
	result.path = performed.path.duplicate()
	result.shape = {"radius":float(s.motor._shape.shape.radius),"height":float(s.motor._shape.shape.height)}
	s.sequence = r.sequence
	s.last = {"request":r.duplicate(true),"result":result.duplicate(true)}
	return result

func clearance(owner: RefCounted, scope: String, actor: String, ticket: Dictionary, height: float, tuning: Dictionary) -> Dictionary:
	if not _motion_current(owner,scope,actor,ticket): return failure("stale")
	var s: Dictionary = _bodies[actor]
	if not is_finite(height) or height < float(s.body.radius)*2 or height > float(s.body.height): return failure("invalid_clearance")
	var shape: CapsuleShape3D = s.motor._shape.shape
	var previous_height := shape.height
	var centre: Vector3 = s.node.global_position+Vector3.UP*(height-shape.height)*0.5
	if not s.motor.resize(height,centre,tuning): return failure("clearance_blocked")
	shape.height = height
	s.node.global_position = centre
	s.position = centre
	_index_body(actor)
	if height != previous_height: _invalidate_pose(actor)
	return {"ok":true,"height":height}
