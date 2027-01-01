extends Node3D
signal pose_committed(state: Dictionary)
## MOVE owns the only committed actor pose. Queries never move the actor.
const Frame = preload("res://scripts/data/layout_geometry_frame.gd")
const Policy = preload("res://scripts/data/placement_policy.gd")
var core: RefCounted
var assembly: Node
var _actor: CharacterBody3D
var _shape: CollisionShape3D
var _actor_scope := ""
var _state := {}
var _receipts := {}
var _serial := 0
var _committing := false
var _provisional := {} # Current crossing only, through the final owner join.
var _ground_owner: WeakRef
func swimming(scope: String) -> bool:
	return not scope.is_empty() and scope == _actor_scope and _state.get("physical",{}).get("mode") == "swimming"

## LOC may change CHAR practice only after MOVE delivers performed activity.
## This never advances time, fabricates an interval or clears unfinished work.
func prepare_mechanism_attempt(requester: Object, scope: String, actor: String) -> Dictionary:
	if not is_instance_valid(assembly) or requester != assembly.mechanism_owner() or scope != _actor_scope or scope != core.snapshot().session or actor != core.player_actor or _committing or _ground_owner == null or _ground_owner.get_ref() == null: return {"ok":false,"reason":"Current LOC/MOVE actor boundary required."}
	return _ground_owner.get_ref().retry_activity()
var _ground_sequence := 0
var _ground_last: Dictionary = {}
var air := preload("res://scripts/move/air_history.gd").new()
var _takeoff_sequence := 0
var _takeoff_receipt: Dictionary = {}
var _water_policy_source := 0
var _water_policy_content := -1
var _water_policies := {} # Immutable DATA definitions only; never water/pose facts.

func _water_policy(domain: String) -> Dictionary:
	var definitions: RefCounted = core.actors.definitions
	var script: Script = definitions.get_script()
	var pure: bool = prepared_player_queries() and script != null and script.resource_path == "res://scripts/data/definition_registry.gd"
	var content: int = definitions.content_ticket()
	if _water_policy_source != definitions.get_instance_id() or _water_policy_content != content or not pure:
		_water_policies.clear(); _water_policy_source = definitions.get_instance_id(); _water_policy_content = content
	if pure and _water_policies.has(domain): return {"ok":true,"value":_water_policies[domain]}
	var read: Dictionary = definitions.query(domain,"policy","player")
	if not read.ok: return read
	# Private borrowed policy. All public outputs remain detached; custom DATA
	# providers retain every query and may change facts at an unchanged ticket.
	if pure and content >= 0: _water_policies[domain] = read.record.value
	return {"ok":true,"value":read.record.value}

func _water_point(position: Vector3, excluded: Array[RID]) -> Dictionary:
	var script: Script = assembly.get_script()
	if script != null and script.resource_path in ["res://scripts/loc/dungeon_assembly.gd","res://scripts/loc/location_assembly.gd"] and prepared_player_queries():
		return assembly.movement_water(_state.ticket,Frame.FRAME,position,excluded)
	return assembly.spatial_context(_state.ticket,Frame.FRAME,position,excluded)

## Stable view sample, independent of the breathing margin and camera sway.
func immersed_view(scope: String) -> Dictionary:
	if scope!=_actor_scope or not is_instance_valid(_actor): return {"ok":false}
	var ground := _water_policy("move.ground")
	var swim := _water_policy("move.traversal")
	if not ground.ok or not swim.ok: return {"ok":false}
	var surface: Dictionary = ground.value.surface
	var eye: float = surface.crouched_eye if _state.physical.posture=="crouched" else surface.standing_eye
	if _state.physical.mode=="swimming": eye = swim.value.swim_eye
	var point: Vector3 = _actor.position+Vector3.UP*(eye-_shape.shape.height*0.5)
	var excluded: Array[RID] = [_actor.get_rid()]
	var result := _water_point(point,excluded)
	if not result.ok: return result
	return {"ok":true,"immersed":not result.water.is_empty() and result.water.get("mode")!="surface-only" and point.y<result.water.surface}

## Current physical breathing point, never cosmetic eye/bob. LOC proves wet
## columns against intervening solid geometry before MOVE may consume them.
func traversal_water_context(breath_only := false) -> Dictionary:
	if not is_instance_valid(_actor) or _actor_scope.is_empty(): return {"ok":false,"reason":"Current physical water query required."}
	var p := _water_policy("move.traversal")
	if not p.ok: return p
	var settings: Dictionary = p.value
	var base: Vector3 = _actor.position-Vector3.UP*_shape.shape.height*0.5
	var excluded: Array[RID] = [_actor.get_rid()]
	var wet := {"ok":true} if breath_only else _water_point(base+Vector3.UP*0.02,excluded)
	if not wet.ok: return wet
	var swimming: bool = _state.physical.mode == "swimming"
	var eye: float = settings.swim_eye
	if not swimming:
		var ground := _water_policy("move.ground")
		if not ground.ok: return ground
		eye = ground.value.surface.crouched_eye if _state.physical.posture == "crouched" else ground.value.surface.standing_eye
	var breath := _water_point(base+Vector3.UP*(eye+settings.submerge_margin),excluded)
	if not breath.ok: return breath
	var submerged: bool = not breath.water.is_empty() and breath.water.get("mode") != "surface-only"
	if breath_only: return {"ok":true,"submerged":submerged}
	var depth: float = float(wet.water.get("surface",base.y))-base.y
	var threshold: float = settings.exit_depth if swimming else settings.entry_depth
	var safe_landing := false
	if not wet.water.is_empty() and (wet.water.get("mode")!="surface-only" or depth>=threshold):
		var surface: Vector3 = Vector3(base.x,float(wet.water.surface)-settings.submerge_margin,base.z)
		var receiving: Dictionary = assembly.geometry_ray(_state.ticket,surface,surface-Vector3.UP*settings.receiving_depth,excluded)
		if not receiving.ok: return receiving
		if wet.water.get("mode") == "surface-only":
			safe_landing = not receiving.found or (receiving.has("terrain") and receiving.position.y < base.y)
		elif not receiving.found:
			var bottom: Dictionary = assembly.spatial_context(_state.ticket,Frame.FRAME,surface-Vector3.UP*settings.receiving_depth,excluded)
			if not bottom.ok: return bottom
			safe_landing = bottom.water.get("pool") == wet.water.pool
	return {"ok":true,"water":wet.water.duplicate(true),"swimming":not wet.water.is_empty() and depth >= threshold,"submerged":submerged,"safe_landing":safe_landing,"depth":depth,"eye":eye,"policy":settings.duplicate(true)}

func prepare_swim_posture(owner: RefCounted, scope: String, desired: String, tuning: Dictionary) -> Dictionary:
	if _ground_owner == null or _ground_owner.get_ref() != owner or scope != _actor_scope or _committing: return {"ok":false,"reason":"Current MOVE swim posture required."}
	var read: Dictionary = core.actors.definitions.query("move.traversal","policy","player")
	if not read.ok: return read
	var height: float = read.record.value.swim_height
	var p: Dictionary = _receipts[_state.handoff_id].policy.duplicate()
	p.height = height; p.margin = tuning.motion_margin
	if height < p.radius*2.0 or read.record.value.swim_eye+tuning.camera_radius >= height: return {"ok":false,"reason":"Swim geometry incompatible with current capsule/camera."}
	# Resize about the feet, as for ordinary posture. The old and new
	# capsules are nested. Buoyancy moves the checked body by sweep below.
	var shape := _capsule(p)
	var center: Vector3 = _actor.position+Vector3.UP*(shape.height-_shape.shape.height)*0.5
	if not _volume(_actor.get_world_3d().direct_space_state,shape,center,p) or not _current_actor_volume(shape,center,p.margin): return {"ok":false,"reason":"Swim shape obstructed."}
	return {"ok":true,"session":scope,"serial":_serial,"from":_actor.position,"from_height":_shape.shape.height,"position":center,"height":height,"actual":"swimming","desired":desired,"pending_stand":false,"tuning":tuning.duplicate(true)}

## Flight retains the actual land capsule, including a deferred stand. Keep
## the desired land posture separate until the ordinary exit clearance check.
func prepare_flight_posture(owner: RefCounted, scope: String, tuning: Dictionary, mechanism: Dictionary = {}) -> Dictionary:
	var desired: String = _state.get("desired_posture","standing")
	var actual: String = _state.get("physical",{}).get("posture","")
	var posture := prepare_ground_posture(owner,scope,desired if actual == "swimming" else actual,tuning,mechanism)
	if posture.ok:
		posture.desired = desired
		posture.pending_stand = desired == "standing" and posture.actual == "crouched"
	return posture

## Full-shape swept free motion. The ground coordinator supplies the sole
## sequence and CHAR performed interval; this never charges or advances time.
func advance_traversal(owner: RefCounted, r: Dictionary) -> Dictionary:
	if _ground_owner == null or _ground_owner.get_ref() != owner or _committing or r.get("session") != _actor_scope or r.get("placement_serial") != _serial or r.get("sequence") != _ground_sequence+1 or r.get("mode") not in ["levitation","swimming"] or not r.get("velocity") is Vector3 or not r.velocity.is_finite() or r.velocity.length() > 100.000001 or not r.get("delta") is float or r.delta <= 0.0 or r.delta > 0.1 or not core.gates.simulation(): return {"ok":false,"reason":"Current bounded traversal authority required."}
	var caps: Dictionary = preload("res://scripts/magic/traversal.gd").capabilities(core.timed_effects,core.player_actor)
	var water := traversal_water_context()
	if not water.ok or (r.mode == "levitation" and not caps.levitation) or (r.mode == "swimming" and (caps.levitation or not water.swimming)): return {"ok":false,"reason":"Actual current traversal capability/context required."}
	var checked: Dictionary = prepare_swim_posture(owner,r.session,r.posture.desired,r.posture.tuning) if r.mode == "swimming" else prepare_flight_posture(owner,r.session,r.posture.tuning)
	if not checked.ok or checked != r.posture or not air.pending.is_empty(): return {"ok":false,"reason":"Traversal posture changed or landing unfinished."}
	_committing = true
	var p: Dictionary = _receipts[_state.handoff_id].policy.duplicate(); p.height = checked.height; p.margin = checked.tuning.motion_margin
	_shape.shape = _capsule(p); _actor.position = checked.position
	_state.shape.height = checked.height; _state.physical.posture = checked.actual; _state.desired_posture = checked.desired; _state.pending_stand = checked.pending_stand
	var start: Vector3 = _actor.position
	var source := "@effect/levitation" if r.mode == "levitation" else "@move/swimming"
	var other := "@move/swimming" if r.mode == "levitation" else "@effect/levitation"
	# Restore retains this physical marker, so rebuilding never repeats entry.
	if not air.protections.has(source):
		if not air.airborne: air.begin(start.y-checked.height*0.5,Vector3.ZERO,{"kind":r.mode})
		air.velocity = Vector3.ZERO
		air.protection(source,true,start.y-checked.height*0.5)
	air.protection(other,false,start.y-checked.height*0.5)
	air.protection("@effect/slow-fall",caps.slow_fall,start.y-checked.height*0.5)
	var velocity: Vector3 = r.velocity
	var remaining: float = r.delta
	var collisions := 0
	var recovery := false
	var left_water := false
	var entering: bool = r.mode=="swimming" and _state.physical.mode!="swimming"
	while remaining > 0.00000001:
		var dt := minf(remaining,1.0/240.0)
		var before: Vector3 = _actor.position
		var displacement := velocity*dt
		if r.mode == "swimming":
			var ceiling: float = water.water.surface+checked.height*0.5-water.policy.swim_eye
			if water.water.get("mode") == "surface-only":
				# Keep the physical eye clear of the visible plane, inside
				# the hysteresis band even with a custom exit threshold.
				var target: float = maxf(water.policy.exit_depth+0.001,water.policy.swim_eye-checked.tuning.camera_radius)
				ceiling = water.water.surface+checked.height*0.5-target
				displacement.y = clampf(ceiling-_actor.position.y,0.0,water.policy.maximum_speed*dt)
			if displacement.y > 0.0: displacement.y = minf(displacement.y,maxf(0.0,ceiling-_actor.position.y))
		var residual := displacement
		var planes: Array[Vector3] = []
		for slide in 4:
			if residual.length_squared() < 1e-18: break
			var hit := _air_sweep(residual,p)
			if not hit.hit: break
			if hit.get("recovery",false): recovery = true; break
			collisions += 1
			residual = _air_slide(hit.remainder,hit.normal,planes)
			planes.append(hit.normal)
		air.observe(_actor.position.y-checked.height*0.5)
		remaining -= dt
		if recovery: break
		if r.mode == "swimming" and _actor.position!=before:
			var excluded: Array[RID] = [_actor.get_rid()]
			var current_water: Dictionary = _water_point(_actor.position-Vector3.UP*checked.height*0.5+Vector3.UP*0.02,excluded)
			if not current_water.ok: recovery = true; break
			if current_water.water.is_empty() or float(current_water.water.surface)-(_actor.position.y-checked.height*0.5) < water.policy.exit_depth:
				# A low lip can admit a swimming body but neither land
				# posture. Keep the last swept wet pose and allow retreat.
				var land := _ground_posture_current(r.session,checked.desired,checked.tuning)
				if not land.ok and checked.desired=="standing": land = _ground_posture_current(r.session,"crouched",checked.tuning)
				if not land.ok:
					_actor.position = before
					air.observe(before.y-checked.height*0.5)
					collisions += 1
				else: left_water = true
				break
			water.water = current_water.water
	air.velocity = (_actor.position-start)/r.delta
	_actor.velocity = air.velocity; _actor.basis = Basis.looking_at(r.forward,Vector3.UP)
	_state.forward = r.forward
	_publish_air(); _state.physical.mode = r.mode
	_ground_sequence = r.sequence
	var travel: Vector3 = _actor.position-start
	var result := {"ok":true,"session":r.session,"sequence":r.sequence,"position":_actor.position,"base":_actor.position-Vector3.UP*checked.height*0.5,"posture":checked,"requested_displacement":velocity*r.delta,"voluntary_displacement":travel,"passive_displacement":Vector3.ZERO,"actual_metres_per_second":travel.length()/r.delta,"surface_distance":0.0,"stair_correction":0.0,"collisions":collisions,"steps":0,"placement_serial":_serial,"handoff_pending":false,"airborne":true,"velocity":air.velocity,"landing":{},"contact_recovery":recovery,"traversal":r.mode}
	if r.mode=="swimming":
		if entering: result.swim_entry = water.water.pool
		# Surface correction and resizing are never voluntary strokes.
		var performed := Vector3(travel.x,0,travel.z)
		if velocity.y!=0 and water.water.get("mode")!="surface-only" and travel.y*velocity.y>0: performed.y = travel.y
		result.voluntary_displacement = performed
		result.passive_displacement = travel-performed
		result.actual_metres_per_second = performed.length()/r.delta
		result.stroke_distance = performed.length()
	_ground_last = {"request":r.duplicate(true),"result":result.duplicate(true)}
	_committing = false
	if left_water:
		var exit := end_traversal(owner,r.session,checked.desired,checked.tuning)
		if not exit.ok: result.contact_recovery = true
		result.position = _actor.position; result.base = _actor.position-Vector3.UP*_shape.shape.height*0.5; result.airborne = air.airborne; result.velocity = air.velocity
		result.posture = prepare_ground_posture(owner,r.session,checked.desired,checked.tuning)
		# The centre shift from enlargement is not travel.
		_ground_last.result = result.duplicate(true)
	return result

func end_traversal(owner: RefCounted, scope: String, desired: String, tuning: Dictionary) -> Dictionary:
	if _ground_owner == null or _ground_owner.get_ref() != owner or scope != _actor_scope or _committing: return {"ok":false,"reason":"Current traversal exit required."}
	if _state.physical.mode not in ["levitation","swimming"]: return {"ok":true}
	var posture := prepare_ground_posture(owner,scope,desired,tuning)
	if not posture.ok: posture = prepare_ground_posture(owner,scope,"crouched",tuning)
	if not posture.ok: return posture
	var p: Dictionary = _receipts[_state.handoff_id].policy.duplicate(); p.height = posture.height; p.margin = tuning.motion_margin
	_shape.shape = _capsule(p); _actor.position = posture.position; _state.shape.height = posture.height
	_state.physical.posture = posture.actual; _state.desired_posture = desired; _state.pending_stand = desired == "standing" and posture.actual != "standing"
	var base: float = _actor.position.y-posture.height*0.5
	air.protection("@effect/levitation",false,base); air.protection("@move/swimming",false,base)
	air.velocity.y = 0.0
	var supported := _ground_support(_actor.get_world_3d().direct_space_state,_actor.position,p,tuning,tuning.contact_gap*3)
	if supported.ok: air.airborne = false; air.takeoff.clear()
	else: air.airborne = true; air.takeoff = {"kind":"traversal-exit"}; air.peak = base+air.origin_y
	_actor.velocity = air.velocity; _publish_air()
	return {"ok":true}
var persistence := preload("res://scripts/move/native_persistence.gd").new(self)

## Pure stock query implementation, not a gameplay setting. Existing derived
## player/LOC providers keep their original query dispatch unless they opt in.
func prepared_player_queries() -> bool:
	return get_script().resource_path == "res://scripts/move/placement_authority.gd" and is_instance_valid(assembly) and assembly.has_method("prepared_actor_queries") and assembly.prepared_actor_queries() == true

func sensory_pose(scope: String, ticket: Dictionary) -> Dictionary:
	if scope != _actor_scope or _state.get("ticket") != ticket or not is_instance_valid(_actor): return {"ok":false,"kind":"pose_unavailable"}
	var space: PhysicsDirectSpaceState3D = assembly.placement_space(ticket)
	return _sensory_pose(scope,ticket,space)

## MOVE-internal read after the caller resolved this operation's LOC space.
## Recheck the actual player binding/body; never retain a physical snapshot.
func _sensory_pose(scope: String, ticket: Dictionary, space: PhysicsDirectSpaceState3D) -> Dictionary:
	if scope != _actor_scope or _state.get("ticket") != ticket or not is_instance_valid(_actor): return {"ok":false,"kind":"pose_unavailable"}
	if space == null or _actor.get_world_3d().direct_space_state != space: return {"ok":false,"kind":"pose_unavailable"}
	return {"ok":true,"position":_actor.global_position,"eye":_actor.global_position+Vector3.UP*float(_shape.shape.height)*0.35,"shape":{"radius":float(_shape.shape.radius),"height":float(_shape.shape.height)},"forward":-_actor.global_basis.z,"rid":_actor.get_rid()}

## Zero-time physical event. CHAR settles this retained actual takeoff before
## any eligible flight duration is advanced. This is not a second body/controller.
func commit_takeoff(owner: RefCounted, raw: Dictionary) -> Dictionary:
	if _ground_owner == null or _ground_owner.get_ref() != owner or _committing or raw.size() != 5 or raw.get("session") != _actor_scope or raw.get("placement_serial") != _serial or not raw.get("posture") is Dictionary or not raw.get("takeoff") is Dictionary or not raw.get("velocity") is Vector3 or not raw.velocity.is_finite() or raw.velocity.length() > 2000.0: return {"ok":false,"reason":"Current checked takeoff required."}
	var event: Variant = raw.takeoff.get("event_sequence")
	if typeof(event) != TYPE_INT or event < 1 or event > 1000000000: return {"ok":false,"reason":"Bounded takeoff identity required."}
	if raw.takeoff.size() != 6 or raw.takeoff.get("id") != "jump-"+str(event) or raw.takeoff.get("kind") != "jump" or not raw.takeoff.get("gait") is Dictionary or not preload("res://scripts/rule/air_formulas.gd").valid_input("move.jump-impulse",raw.takeoff.get("snapshot")) or not raw.takeoff.get("impulse") is float or not is_finite(raw.takeoff.impulse) or raw.takeoff.impulse <= 0.0 or raw.takeoff.impulse > 100.0: return {"ok":false,"reason":"Complete bounded takeoff snapshot required."}
	if event == _takeoff_sequence: return _takeoff_receipt.result.duplicate(true) if _takeoff_receipt.get("request") == raw else {"ok":false,"reason":"Changed takeoff identity."}
	if event < _takeoff_sequence or air.airborne or not air.pending.is_empty() or not core.gates.simulation() or air.segment >= 1000000000: return {"ok":false,"reason":"Takeoff unavailable or already committed."}
	var checked := prepare_ground_posture(owner,raw.session,raw.posture.get("desired",""),raw.posture.get("tuning",{}))
	if not checked.get("ok",false) or checked != raw.posture: return {"ok":false,"reason":"Takeoff posture changed."}
	var context := air_context(owner,raw.session,checked.tuning)
	if not context.ok or not context.supported or context.physical.mode != "standing" or context.physical.transport != "foot": return {"ok":false,"reason":"Actual ordinary foot support required at takeoff."}
	_committing = true
	var p: Dictionary = _receipts[_state.handoff_id].policy.duplicate()
	if _shape.shape.height != checked.height:
		p.height = checked.height
		_shape.shape = _capsule(p)
		_actor.position = checked.position
	_state.physical.posture = checked.actual
	_state.desired_posture = checked.desired
	_state.pending_stand = checked.pending_stand
	_state.shape.height = checked.height
	air.begin(_actor.position.y-checked.height*0.5,raw.velocity,raw.takeoff)
	_actor.velocity = raw.velocity
	_publish_air()
	_takeoff_sequence = event
	var result := {"ok":true,"takeoff_committed":true,"session":raw.session,"position":_actor.position,"base":_actor.position-Vector3.UP*checked.height*0.5,"posture":checked.duplicate(true),"airborne":true,"velocity":air.velocity,"stair_correction":0.0,"actual_metres_per_second":0.0}
	_takeoff_receipt = {"request":raw.duplicate(true),"result":result.duplicate(true)}
	_committing = false
	return result

## Same MOVE body and sequence as surface travel. Queries do not commit takeoff.
func air_context(owner: RefCounted, scope: String, tuning: Dictionary) -> Dictionary:
	if _ground_owner == null or _ground_owner.get_ref() != owner or _committing: return {"ok":false,"reason":"Unbound air context."}
	var context := ground_context(scope)
	if not context.ok: return context
	return _air_context(context,tuning)

## Called after gait/provider preparation, never reuses the earlier posture's
## grant. Body and air projections share only this synchronous current LOC read.
func ground_air_context(owner: RefCounted, scope: String, tuning: Dictionary) -> Dictionary:
	if _ground_owner == null or _ground_owner.get_ref() != owner or _committing: return {"ok":false,"reason":"Unbound air context."}
	var context := ground_context(scope)
	if not context.ok: return context
	return {"ok":true,"body":context,"air":_air_context(context.duplicate(true),tuning)}

## The coordinator only needs velocity and serial alongside support. Keep the
## public pair of complete, independently editable projections for other callers.
func ground_step_context(owner: RefCounted, scope: String, tuning: Dictionary) -> Dictionary:
	if _ground_owner == null or _ground_owner.get_ref() != owner or _committing: return {"ok":false,"reason":"Unbound air context."}
	var ready := _ground_query_ready(scope)
	if not ready.ok: return ready
	var body := {"serial":_serial,"velocity":_actor.velocity}
	return {"ok":true,"body":body,"air":_air_context({},tuning)}

## Read the same committed height as snapshot(), including after a mode exit.
func ground_base(scope: String) -> Dictionary:
	var ready := _ground_query_ready(scope)
	if not ready.ok: return ready
	return {"ok":true,"y":_actor.position.y-_state.shape.height*0.5}

func frame_position() -> Vector3:
	return _state.get("position",Vector3.INF)

func frame_matches(scope: String, ticket: Dictionary, serial: int, pose: Vector3) -> bool:
	return not _committing and _provisional.is_empty() and _actor_scope == scope and _serial == serial and _state.get("ticket") == ticket and is_instance_valid(_actor) and _actor.is_inside_tree() and _actor.position == pose and _state.position == pose

func placement_serial() -> int:
	return _state.serial

func _air_context(context: Dictionary, tuning: Dictionary) -> Dictionary:
	var p: Dictionary = _receipts[_state.handoff_id].policy.duplicate()
	p.margin = tuning.motion_margin
	var support := _ground_support(_actor.get_world_3d().direct_space_state,_actor.position,p,tuning,tuning.contact_gap*3,float(_ground_last.get("result",{}).get("support_hint_ny",1.0))) if not air.airborne else {"ok":false}
	context.supported = support.ok
	context.support_collider = support.get("collider",0)
	context.base = _actor.position-Vector3.UP*_shape.shape.height*0.5
	context.airborne = air.airborne
	return context

func _publish_air() -> void:
	_state.position = _actor.position
	_state.physical.velocity = _actor.velocity
	_state.physical.mode = "airborne" if air.airborne else "standing"
	_state.physical.fall_history = {"segment":air.segment,"peak":air.peak,"origin_y":air.origin_y,"protected":air.protections.keys()} if air.airborne else {}

func _air_slide(vector: Vector3, normal: Vector3, planes: Array[Vector3]) -> Vector3:
	var result := vector.slide(normal)
	for plane: Vector3 in planes:
		if result.dot(plane) >= -0.00000001: continue
		# A second witnessed plane must not project motion back into the first.
		# Their shared crease preserves free motion (vertical at a wall pinch).
		var crease := normal.cross(plane)
		if crease.length_squared() < 1e-12: return Vector3.ZERO
		result = crease*(vector.dot(crease)/crease.length_squared())
		for previous: Vector3 in planes:
			if result.dot(previous) < -0.00000001: return Vector3.ZERO
	return result

func _air_sweep(displacement: Vector3, p: Dictionary) -> Dictionary:
	var space := _actor.get_world_3d().direct_space_state
	var start := _actor.position
	var hit := KinematicCollision3D.new()
	var blocked := _actor.test_move(_actor.global_transform,displacement,hit,p.margin*2.0)
	var travel := hit.get_travel() if blocked else displacement
	var normal := hit.get_normal() if blocked and hit.get_collision_count() > 0 else Vector3.ZERO
	var q := _query(_shape.shape,start,p.margin)
	q.motion = displacement
	var fractions := space.cast_motion(q)
	if fractions.size() == 2 and fractions[0] < 1.0:
		blocked = true
		if displacement.length()*fractions[0] < travel.length(): travel = displacement*fractions[0]
		q.transform.origin += displacement*fractions[1]
		q.motion = Vector3.ZERO
		var contact := space.get_rest_info(q)
		if not contact.is_empty(): normal = contact.normal
	if not blocked and not _volume(space,_shape.shape,start+displacement,p):
		blocked = true
		q = _query(_shape.shape,start+displacement,p.margin)
		var endpoint_contact := space.get_rest_info(q)
		if not endpoint_contact.is_empty(): normal = endpoint_contact.normal
	var enemies: Variant = core.get("enemies") if core != null else null
	var residents: Node = enemies.placement if is_instance_valid(enemies) and is_instance_valid(enemies.get("placement")) else null
	if residents != null and _state.has("ticket") and residents.has_method("current_route_contact"):
		var current: Dictionary = residents.current_route_contact(_actor_scope,_state.ticket,start,start+displacement,_shape.shape.height,_shape.shape.radius,float(p.margin))
		if current.blocked and (not blocked or displacement.length()*float(current.fraction) < travel.length()):
			if current.recovery: return {"hit":true,"normal":Vector3.ZERO,"remainder":Vector3.ZERO,"recovery":true}
			blocked = true; travel = displacement*float(current.fraction); normal = current.normal
	if blocked and normal.length_squared() < 0.5:
		# A short cast can miss contact tolerance. Obtain a real normal from a
		# longer read-only witness, never extend the committed displacement.
		# Include safe-margin recovery contacts: at a finite stair-side lip the
		# cast can already be blocked while its unsafe fraction is just outside
		# rest-info tolerance. Discarding the body's real recovery contact then
		# loses its normal. No witness travel/recovery displacement is committed.
		var witness := KinematicCollision3D.new()
		if _actor.test_move(_actor.global_transform,displacement.normalized()*(displacement.length()+p.margin*8.0),witness,p.margin*2.0,true) and witness.get_collision_count() > 0: normal = witness.get_normal()
		if not normal.is_finite() or normal.length_squared() < 0.5: return {"hit":true,"normal":Vector3.ZERO,"remainder":Vector3.ZERO,"recovery":true}
	if not blocked:
		_actor.position += displacement
		return {"hit":false}
	var backoff := minf(travel.length(),p.margin*2.0/maxf(0.000001,-displacement.normalized().dot(normal)))
	travel -= displacement.normalized()*backoff
	var target := start+travel
	if not _current_actor_route(_shape.shape,start,target,p.margin) or not _clear_route(space,start,target,p):
		var low := 0.0
		var high := 1.0
		for index in 16:
			var mid := (low+high)*0.5
			if _current_actor_route(_shape.shape,start,start+travel*mid,p.margin) and _clear_route(space,start,start+travel*mid,p): low = mid
			else: high = mid
		target = start+travel*low
	_actor.position = target
	return {"hit":true,"normal":normal,"remainder":displacement-(_actor.position-start)}

## A start is an already checked once-only takeoff, never an input callback.
func advance_air(owner: RefCounted, raw: Dictionary) -> Dictionary:
	if _ground_owner == null or _ground_owner.get_ref() != owner or _committing: return {"ok":false,"reason":"Unbound/reentrant air authority."}
	if raw.size() != 11 or typeof(raw.get("slow_fall")) != TYPE_BOOL or raw.get("session") != _actor_scope or typeof(raw.get("sequence")) != TYPE_INT or raw.get("placement_serial") != _serial or not raw.get("posture") is Dictionary or not raw.get("start") is Dictionary or not raw.get("policy") is Dictionary or not raw.get("steering") is Vector3 or not raw.steering.is_finite() or raw.steering.length() > 1000.00001 or typeof(raw.get("enhanced")) != TYPE_BOOL or not raw.get("forward") is Vector3 or not raw.forward.is_finite() or absf(raw.forward.length()-1.0) > 0.000001 or absf(raw.forward.y) > 0.000001 or not raw.get("delta") is float or not is_finite(raw.delta) or raw.delta <= 0.0 or raw.delta > 0.1: return {"ok":false,"reason":"Malformed air step."}
	if raw.sequence == _ground_sequence: return _ground_last.result.duplicate(true) if raw == _ground_last.request else {"ok":false,"reason":"Changed air step identity."}
	if raw.sequence != _ground_sequence+1 or not core.gates.simulation() or not preload("res://scripts/data/air_policy.gd").reason(raw.policy).is_empty(): return {"ok":false,"reason":"Stale/suspended/invalid air step."}
	var checked := prepare_ground_posture(owner,raw.session,raw.posture.get("desired",""),raw.posture.get("tuning",{}))
	if not checked.get("ok",false) or checked != raw.posture or not air.pending.is_empty(): return {"ok":false,"reason":"Air posture changed or landing awaits settlement."}
	if not raw.start.is_empty():
		if air.airborne or raw.start.size() != 2 or not raw.start.get("velocity") is Vector3 or not raw.start.velocity.is_finite() or raw.start.velocity.length() > 2000.0 or not raw.start.get("takeoff") is Dictionary: return {"ok":false,"reason":"Invalid/repeated takeoff."}
		var departure := air_context(owner,raw.session,checked.tuning)
		if not departure.ok or departure.supported or departure.physical.transport != "foot" or raw.start.takeoff.get("kind") != "walk-off": return {"ok":false,"reason":"Actual unsupported foot departure required."}
	elif not air.airborne: return {"ok":false,"reason":"No active air segment."}
	if air.segment >= 1000000000: return {"ok":false,"reason":"Air segment identity exhausted."}
	_committing = true
	var p: Dictionary = _receipts[_state.handoff_id].policy.duplicate()
	p.margin = checked.tuning.motion_margin
	if _shape.shape.height != checked.height:
		var dimensions := p.duplicate()
		dimensions.height = checked.height
		_shape.shape = _capsule(dimensions)
		_actor.position = checked.position
	_state.physical.posture = checked.actual
	_state.desired_posture = checked.desired
	_state.pending_stand = checked.pending_stand
	_state.shape.height = checked.height
	var start: Vector3 = _actor.position
	if not raw.start.is_empty(): air.begin(start.y-checked.height*0.5,raw.start.velocity,raw.start.takeoff)
	air.protection("@effect/slow-fall",raw.slow_fall,start.y-checked.height*0.5)
	var steering_limit: float = raw.policy.steering_speed*raw.policy.metres_per_reference_unit
	var steering_acceleration: float = raw.policy.steering_acceleration*raw.policy.metres_per_reference_unit
	var gravity: float = raw.policy.gravity*raw.policy.metres_per_reference_unit
	var terminal: float = raw.policy.maximum_downward_speed*raw.policy.metres_per_reference_unit
	air.velocity.y = maxf(air.velocity.y,-terminal)
	# Integrate at <= 1/240 s, splitting exactly at apex and terminal speed. Full
	# capsule sweeps constrain every fragment; no endpoint-only teleport is used.
	var remaining: float = raw.delta
	var ceilings := 0
	var collisions := 0
	var landed := false
	var contact_recovery := false
	var water_handoff := false
	while remaining > 0.00000001:
		var dt := minf(remaining,1.0/240.0)
		var horizontal := Vector3(air.velocity.x,0,air.velocity.z)
		var steered := horizontal
		var steering_target: Vector3 = raw.steering.limit_length(steering_limit)
		var can_steer: bool = raw.enhanced and horizontal.length() <= steering_limit+0.000001
		if can_steer and horizontal.distance_to(steering_target) > 0.000000001: dt = minf(dt,horizontal.distance_to(steering_target)/steering_acceleration)
		if air.velocity.y > 0.0: dt = minf(dt,air.velocity.y/gravity)
		elif air.velocity.y > -terminal: dt = minf(dt,(air.velocity.y+terminal)/gravity)
		if dt < 0.000000001: dt = minf(remaining,1.0/240.0)
		# Above the voluntary limit retain inherited momentum without pumping or
		# deleting it. Within the limit integrate bounded steering over swept time.
		if can_steer: steered = horizontal.move_toward(steering_target,steering_acceleration*dt).limit_length(steering_limit)
		var next_y: float = maxf(-terminal,air.velocity.y-gravity*dt)
		var displacement := Vector3((horizontal.x+steered.x)*0.5,(air.velocity.y+next_y)*0.5,(horizontal.z+steered.z)*0.5)*dt
		air.velocity.x = steered.x
		air.velocity.z = steered.z
		air.velocity.y = next_y
		var residual := displacement
		var contact_planes: Array[Vector3] = []
		for slide in 4:
			if residual.length_squared() < 1e-18: break
			var hit := _air_sweep(residual,p)
			if not hit.hit: break
			if hit.get("recovery",false):
				contact_recovery = true
				remaining = 0.0
				break
			collisions += 1
			var normal: Vector3 = hit.normal
			if normal.y < -0.01 and air.velocity.y > 0.0:
				air.velocity.y = 0.0
				ceilings += 1
			# Landing is relative to the contacted surface, not world-down. A
			# rising jump can already meet an uphill tread/ramp with its feet.
			if normal.y >= cos(deg_to_rad(checked.tuning.support_degrees)) and displacement.dot(normal) <= 0.00000001:
				var support := _ground_support(_actor.get_world_3d().direct_space_state,_actor.position,p,checked.tuning,checked.tuning.contact_gap*3)
				if support.ok:
					landed = true
					break
			residual = _air_slide(hit.remainder,normal,contact_planes)
			# Ordinary jumps retain their launch command through a temporary
			# obstruction. Only this fragment's swept travel is clipped; input
			# cannot replace the command. Vertical collision response still
			# applies, without turning a slope contact into an upward impulse.
			var previous_y: float = air.velocity.y
			var constrained := _air_slide(air.velocity,normal,contact_planes)
			if raw.enhanced or air.takeoff.get("kind") != "jump":
				air.velocity.x = constrained.x
				air.velocity.z = constrained.z
			air.velocity.y = minf(previous_y,constrained.y)
			if normal.y < -0.01: air.velocity.y = minf(0.0,air.velocity.y)
			contact_planes.append(normal)
		air.observe(_actor.position.y-checked.height*0.5)
		remaining -= dt
		# Observe actual solid-resolved fragments before the next fall fragment,
		# so a fast descent cannot skip a sufficiently deep receiving pool.
		if landed: break
		if prepared_player_queries():
			var wet_entry := traversal_water_context()
			if not wet_entry.ok: contact_recovery = true; break
			if wet_entry.swimming and wet_entry.safe_landing:
				water_handoff = true
				air.protection("@move/swimming",true,_actor.position.y-checked.height*0.5)
				air.velocity = Vector3.ZERO
				break
	var landing := air.land(_actor.position.y-checked.height*0.5,raw.policy.metres_per_reference_unit) if landed else {}
	_actor.velocity = air.velocity
	_actor.basis = Basis.looking_at(raw.forward,Vector3.UP)
	_state.forward = raw.forward
	_publish_air()
	_ground_sequence = raw.sequence
	var travel := _actor.position-start
	var result := {"ok":true,"session":raw.session,"sequence":raw.sequence,"position":_actor.position,"base":_actor.position-Vector3.UP*checked.height*0.5,"posture":checked.duplicate(true),"requested_displacement":displacement_for_report(raw.delta),"voluntary_displacement":Vector3.ZERO,"passive_displacement":travel,"actual_metres_per_second":0.0,"surface_distance":0.0,"stair_correction":0.0,"collisions":collisions,"ceilings":ceilings,"steps":0,"placement_serial":_serial,"handoff_pending":false,"airborne":air.airborne,"velocity":air.velocity,"landing":landing}
	result.contact_recovery = contact_recovery
	result.water_handoff = water_handoff
	_ground_last = {"request":raw.duplicate(true),"result":result.duplicate(true)}
	_committing = false
	return result

## Climb/rappel use this same capsule, sequence and authority phase. The local
## solver only proposes routes; every fragment is shape-swept before commitment.
func commit_climb_grip(owner: RefCounted, posture: Dictionary) -> bool:
	if _ground_owner == null or _ground_owner.get_ref() != owner or _committing or posture.get("session") != _actor_scope or posture.get("serial") != _serial: return false
	var checked := prepare_ground_posture(owner,_actor_scope,"standing",posture.get("tuning",{}))
	if not checked.ok or checked.actual != "standing" or checked.position != posture.position: return false
	var p: Dictionary = _receipts[_state.handoff_id].policy.duplicate()
	p.height = checked.height
	_shape.shape = _capsule(p); _actor.position = checked.position
	_state.position = checked.position; _state.shape.height = checked.height
	_state.physical.posture = "standing"; _state.desired_posture = posture.desired; _state.pending_stand = false
	return true

func advance_climb(owner: RefCounted, request: Dictionary) -> Dictionary:
	if _ground_owner == null or _ground_owner.get_ref() != owner or _committing or request.sequence != _ground_sequence+1 or request.placement_serial != _serial or not core.gates.simulation(): return {"ok":false,"reason":"Current single MOVE climbing phase required."}
	var climb: RefCounted = owner.climbing
	var posture: Dictionary = request.posture
	var checked := prepare_ground_posture(owner,_actor_scope,"standing",posture.tuning)
	if not checked.ok or checked.position != posture.position or checked.actual != "standing": return {"ok":false,"reason":"Standing climbing clearance changed."}
	var surface: RefCounted = climb.solver(posture)
	var start: Vector3 = _actor.position
	_committing = true
	_shape.shape = surface.shape
	_actor.position = checked.position
	_state.shape.height = checked.height; _state.physical.posture = "standing"
	_state.desired_posture = posture.desired; _state.pending_stand = false
	var mode: String = climb.state.mode
	var travel := {"position":_actor.position,"contact":climb.state.contact,"distance":0.0,"blocked":false}
	var ground_exit := false
	var edge_attempt := {}
	if mode in ["rappel","top-out"]:
		travel = climb.advance_rappel(surface,request.delta)
		_actor.position = travel.position
		if travel.get("abort",false): climb.release(Vector3.ZERO,true)
		elif travel.get("complete",false): climb.complete_route(surface)
		if _actor_scope != request.session or not is_instance_valid(_actor):
			_committing = false
			return {"ok":false,"retired":true,"reason":"Climbing scope retired at route handoff."}
	elif mode in ["secure","slipping"]:
		var intent: Vector2 = request.intent
		var metres: float = request.speed*request.delta*intent.length()
		if mode == "slipping":
			var gravity: float = owner.air_policy.gravity*owner.air_policy.metres_per_reference_unit
			var n: Vector3 = climb.state.contact.normal
			var down := -n.cross(Vector3.UP.cross(n).normalized()).normalized()
			var vertical := down.dot(Vector3.DOWN)
			var previous_speed: float = climb.state.velocity
			climb.state.velocity = minf(owner.air_policy.maximum_downward_speed*owner.air_policy.metres_per_reference_unit/vertical,previous_speed+gravity*vertical*request.delta)
			metres = (previous_speed+climb.state.velocity)*0.5*request.delta
			intent = Vector2(0,1)
			air.velocity = down*climb.state.velocity
		if metres > 0.0: travel = surface.follow(_actor.position,climb.state.contact,intent,metres)
		_actor.position = travel.position
		climb.state.contact = travel.contact
		if mode == "slipping":
			var n: Vector3 = climb.state.contact.normal
			air.velocity = -n.cross(Vector3.UP.cross(n).normalized()).normalized()*climb.state.velocity
		if mode == "slipping" and travel.blocked:
			var below: Vector3 = _actor.position+Vector3.DOWN*float(climb.policy.stride)
			if surface.route(_actor.position,below) and surface.probe(below,-climb.state.contact.normal,climb.state.contact).is_empty(): climb.release()
		# A real supported return does not require a roll or a fake landing.
		if intent.y > 0:
			var support := _ground_support(surface.space,_actor.position,surface.dimensions,posture.tuning,posture.tuning.contact_gap*3)
			ground_exit = support.ok
		if mode == "secure" and intent.y < 0 and travel.blocked:
			var top: Dictionary = climb.top_out(surface,_actor.position,request.speed)
			if _actor_scope != request.session or not is_instance_valid(_actor):
				_committing = false
				return {"ok":false,"retired":true,"reason":"Climbing scope retired at ledge admission."}
			edge_attempt = top
			if top.get("ok",false):
				_actor.position = top.position; travel.distance += top.distance; ground_exit = top.grounded
	_actor.basis = Basis.looking_at(request.forward,Vector3.UP)
	_state.forward = request.forward
	air.observe(_actor.position.y-_shape.shape.height*0.5)
	var landing := {}
	if ground_exit:
		if mode == "slipping": landing = air.land(_actor.position.y-_shape.shape.height*0.5,owner.air_policy.metres_per_reference_unit)
		else: air.airborne = false; air.velocity = Vector3.ZERO; air.takeoff.clear()
		air.protection("@move/climb",false,_actor.position.y-_shape.shape.height*0.5)
		climb.state.mode = ""; climb.state.contact = {}; climb.state.phase = 0.0; climb.state.entry = 0.0
	_actor.velocity = air.velocity if climb.state.mode == "slipping" else (_actor.position-start)/request.delta
	_publish_air()
	if climb.state.mode in ["secure","slipping"]: _state.physical.mode = "climbing" if climb.state.mode == "secure" else "slipping"
	elif climb.state.mode in ["rappel","top-out"]: _state.physical.mode = "rappel"
	_ground_sequence = request.sequence
	var displacement := _actor.position-start
	var result := {"ok":true,"session":_actor_scope,"sequence":request.sequence,"position":_actor.position,"base":_actor.position-Vector3.UP*_shape.shape.height*0.5,"posture":posture.duplicate(true),"voluntary_displacement":displacement if mode == "secure" else Vector3.ZERO,"passive_displacement":displacement if mode != "secure" else Vector3.ZERO,"surface_distance":0.0,"actual_metres_per_second":float(travel.distance)/request.delta if mode == "secure" else 0.0,"stair_correction":0.0,"placement_serial":_serial,"airborne":air.airborne,"velocity":_actor.velocity,"landing":landing,"climbing":true,"climb_mode":climb.state.mode,"climb_distance":travel.distance,"blocked":travel.blocked}
	_ground_last = {} # No completed movement request/result tree needed by climbing.
	if not edge_attempt.is_empty(): result.edge_attempt = edge_attempt
	if travel.has("transition"): result.climb_transition = travel.transition; result.transition_target = travel.get("target",_actor.position)
	_committing = false
	return result

func displacement_for_report(delta: float) -> Vector3:
	return air.velocity*delta

func finish_walkoff(owner: RefCounted, sequence: int, takeoff: Dictionary, inherited: Vector3) -> Dictionary:
	if _ground_owner == null or _ground_owner.get_ref() != owner or _committing or sequence != _ground_sequence or not air.airborne or air.takeoff.get("kind") != "walk-off" or air.takeoff.has("inherited") or not inherited.is_finite() or inherited.length() > 1000.0: return {"ok":false,"reason":"Current once-only walk-off inheritance required."}
	air.takeoff = takeoff.duplicate(true)
	air.takeoff.inherited = inherited
	air.velocity += inherited
	_actor.velocity = air.velocity
	_publish_air()
	return {"ok":true}

## A coordinate rebase is not swept travel. The external owner must already have
## rebased geometry; the destination capsule must be clear. Absolute peak stays.
func rebase_air(owner: RefCounted, scope: String, delta: Vector3) -> Dictionary:
	if _ground_owner == null or _ground_owner.get_ref() != owner or _committing or core.gates.simulation() or scope != _actor_scope or not delta.is_finite() or delta.length() > 8192.0: return {"ok":false,"reason":"Gated current finite origin shift required."}
	var context := ground_context(scope)
	if not context.ok: return context
	var p: Dictionary = _receipts[_state.handoff_id].policy.duplicate()
	if core.world.spatial.active():
		if not core.world.spatial.authorized_pose(scope,_serial,_actor.position,delta): return {"ok":false,"reason":"Current WORLD transaction required."}
		p.margin = owner.profile.surface.motion_margin
	if not _volume(_actor.get_world_3d().direct_space_state,_shape.shape,_actor.position+delta,p) or not _current_actor_volume(_shape.shape,_actor.position+delta,p.margin): return {"ok":false,"reason":"Rebased collision capsule unavailable."}
	_actor.position += delta
	air.origin_y -= delta.y
	_serial += 1
	_state.serial = _serial
	_actor.force_update_transform()
	_actor.reset_physics_interpolation()
	_state.position = _actor.position
	if not _state.physical.fall_history.is_empty(): _state.physical.fall_history.origin_y = air.origin_y
	return {"ok":true,"serial":_serial}

func bind_ground(owner: RefCounted) -> bool:
	if _ground_owner != null and _ground_owner.get_ref() != null and _ground_owner.get_ref() != owner: return false
	_ground_owner = weakref(owner)
	return true

## Recall changes current pose only, through the full current capsule and bounded
## DATA placement corrections. It never restores old resources or world state.
func recall_arrival(owner: RefCounted, anchor: Dictionary) -> Dictionary:
	if core.recall != owner or not owner.arrival_current(anchor) or _committing or core.gates.simulation() or _actor_scope != core.snapshot().session or _ground_owner == null or _ground_owner.get_ref() == null or not preload("res://scripts/magic/recall.gd")._valid_anchor(anchor): return {"ok":false,"reason":"Current gated Recall arrival required."}
	if core.world.spatial.active() and not core.world.residency.ready(ContextVector(anchor.position),4.0):
		return {"ok":false,"reason":"Recall destination collision unavailable."}
	return _arrive(anchor,true)

## Only moving ticks within a trigger cell reach physics. Walk-on uses the
## actual floor under the capsule. Side contacts require the body's own
## registered shape. A billboard uses its non-solid interaction volume.
func dungeon_contacts(ground: RefCounted, loc: Node, nearby: Array, flats: Dictionary) -> Dictionary:
	var result := {}
	if _ground_owner == null or ground != _ground_owner.get_ref() or loc != assembly.mechanism_owner() or _state.ticket != loc.ticket or not loc.live(): return result
	var centre := _actor.global_position
	var capsule: CapsuleShape3D = _shape.shape
	var extent := Vector3(capsule.radius,capsule.height*0.5,capsule.radius)
	var volume := AABB(centre-extent,extent*2.0)
	var space := _actor.get_world_3d().direct_space_state
	var floor_key := ""
	var sides := {}
	var checked := false
	for key: String in nearby:
		var op: Dictionary = loc.program[key]
		if op.flat:
			if flat_contact(flats[key],volume): result[key] = "on" if op.trigger == 1 else "into"
			continue
		if not checked:
			checked = true
			var ray := PhysicsRayQueryParameters3D.create(centre,centre-Vector3.UP*(extent.y+0.09),1,[_actor.get_rid()])
			var floor_hit := space.intersect_ray(ray)
			if floor_hit.get("normal",Vector3.ZERO).y > 0.5: floor_key = loc.key_for(floor_hit.collider)
			var query := _query(capsule,centre,0.035)
			for hit: Dictionary in space.intersect_shape(query,24):
				sides[loc.key_for(hit.collider)] = true
		if floor_key == key: result[key] = "on"
		elif sides.has(key): result[key] = "into"
	return result

static func flat_contact(flat: Dictionary, volume: AABB) -> bool:
	# The actor capsule is world-space. A shifted layout still uses
	# local metres for the contact index and authored start pose.
	var box: AABB = flat.box
	box.position += flat.area.global_position-flat.start
	return box.intersects(volume)

func dungeon_arrival(owner: RefCounted, anchor: Dictionary, layout: Dictionary) -> Dictionary:
	if owner != core.world.crossing or not owner.teleport_current(anchor) or _actor_scope != core.snapshot().session or _state.ticket != layout or _committing or core.gates.simulation() or _ground_owner == null or _ground_owner.get_ref() == null:
		return {"ok":false,"reason":"Current gated dungeon landing required."}
	# An original destination can be suspended above a pit. Keep the actual
	# anchor and begin a fresh fall if it has no support, as with Recall.
	var result := _arrive(anchor,true,true)
	if result.ok: result.kind = "teleported"
	return result

func local_arrival(owner: RefCounted, ticket: Dictionary, target: Dictionary) -> Dictionary:
	if owner != core.world.crossing or not owner.placing(ticket,target) or _actor_scope != ticket.scope or _committing or core.gates.simulation():
		return {"ok":false,"reason":"Current gated WORLD landing required."}
	return _arrive(target,false)

## Same-layout requests share the active physical policy, traversal support,
## facing and displacement commit. Only Recall permits fresh unsupported air.
func _arrive(anchor: Dictionary, recall: bool, dungeon := false) -> Dictionary:
	var ground: RefCounted = _ground_owner.get_ref()
	if ground._busy or not ground._pending.is_empty() or not ground._after_pending.is_empty() or not air.pending.is_empty() or not ground._air_sources.is_empty() or not ground._platform.is_empty() or not ground.mechanisms.attachment.is_empty() or not ground.crush_pending.is_empty() or not ground.crush_outcomes.is_empty() or not ground._jump_debt.is_empty(): return {"ok":false,"reason":"Settle physical movement/support providers before arrival."}
	# A registered PH source bridge is present even far from its moving
	# supports. Validate that bridge at this gated displacement only.
	if ground.mechanisms.provider != null:
		var bridge: RefCounted = preload("res://scripts/move/source_support_native.gd").bridge(self,ground)
		if bridge == null or ground.mechanisms._busy or ground.mechanisms.reconstruction_required or not ground.mechanisms.pending_commit.is_empty() or bridge.mechanism_checkpoint().is_empty(): return {"ok":false,"reason":"Settle mechanism movement before Recall arrival."}
	var world: Dictionary = core.world.projection(_actor_scope)
	if not world.ok or world.state.layout != anchor.layout: return {"ok":false,"reason":"Required cross-location reconstruction provider unavailable; anchor retained."}
	var p: Dictionary = _receipts[_state.handoff_id].policy.duplicate()
	var desired: String = _state.get("desired_posture","standing")
	if desired == "crouched": p.height = ground.profile.surface.crouch_height
	p.margin = ground.profile.surface.motion_margin
	var shape := _capsule(p)
	var land_height: float = p.height
	var caps: Dictionary = preload("res://scripts/magic/traversal.gd").capabilities(core.timed_effects,core.player_actor)
	var traversal_policy: Dictionary = core.actors.definitions.query("move.traversal","policy","player").record.value
	var intended: Vector3 = ContextVector(anchor.position)+core.world.spatial.translation
	var forward := Vector3.FORWARD.rotated(Vector3.UP,deg_to_rad(-float(anchor.facing.yaw)))
	var right := forward.cross(Vector3.UP)
	var space := _actor.get_world_3d().direct_space_state
	if dungeon:
		# Some RDB teleporter anchors lie between the sole and centre.
		# Raise only to clear directly underlying support. Never search
		# laterally, cross a ceiling or relocate around an occupied exit.
		var ray := PhysicsRayQueryParameters3D.create(intended+Vector3.UP*0.02,intended-Vector3.UP*land_height*0.5,1,[_actor.get_rid()])
		ray.hit_from_inside = true
		var floor_hit := space.intersect_ray(ray)
		if floor_hit.get("normal",Vector3.ZERO).y > 0.7:
			intended.y = floor_hit.position.y+land_height*0.5+0.01
	if anchor.has("threshold"):
		# As with a paired exterior exit, turn the actual aperture's bottom
		# edge into a supported capsule centre, retaining its outside face.
		var bottom := INF
		for point: Vector3 in anchor.threshold.points: bottom = minf(bottom,point.y)
		intended.y = bottom+core.world.spatial.translation.y+land_height*0.5+p.margin*2
	var positions: Array[Vector3] = [intended]
	if not dungeon:
		for offset: Vector3 in p.offsets: positions.append(intended+right*offset.x+forward*offset.y+Vector3.UP*offset.z)
	var selected := Vector3.ZERO
	var found := false
	var correction := 0
	var selected_mode := ""
	var selected_posture := desired
	for index in positions.size():
		var position: Vector3 = positions[index]
		var excluded: Array[RID] = [_actor.get_rid()]
		var wet: Dictionary = assembly.spatial_context(_state.ticket,Frame.FRAME,position-Vector3.UP*land_height*0.5+Vector3.UP*0.02,excluded)
		if not wet.ok: return {"ok":false,"reason":"Recall destination water geometry is unavailable; anchor retained."}
		var swimming: bool = not caps.levitation and not wet.water.is_empty() and float(wet.water.surface)-(position.y-land_height*0.5) >= traversal_policy.entry_depth
		p.height = traversal_policy.swim_height if swimming else land_height
		shape = _capsule(p)
		if not _volume(space,shape,position,p) or not _current_actor_volume(shape,position,p.margin): continue
		if index > 0 and (not _route(space,shape,intended,position,p) or not _current_actor_route(shape,intended,position,p.margin)): continue
		if not recall and not caps.levitation and not swimming and not _support(space,shape,position,p).ok: continue
		if anchor.has("bounds") and not anchor.bounds.has_point(position-core.world.spatial.translation): continue
		if anchor.has("threshold") and (position-core.world.spatial.translation-anchor.threshold.position).dot(anchor.threshold.normal)<p.radius+p.margin: continue
		if anchor.has("travel_pixel") and (swimming or not core.world.crossing.matches_landing(anchor,position)): continue
		selected_mode = "levitation" if caps.levitation else "swimming" if swimming else ""
		selected_posture = "swimming" if swimming else desired
		selected = position; found = true; correction = index; break
	if not found: return {"ok":false,"unplaceable":true,"reason":"The teleporter destination is obstructed." if dungeon else "Recall destination and declared bounded corrections are obstructed; anchor retained." if recall else "No clear, supported landing within the declared correction policy."}
	if not core.world.spatial.accepts_placement(_actor_scope,_state.ticket,selected):
		return {"ok":false,"reason":"Recall is outside the current geographic assignment."}
	if not ground.view.place_facing(_actor_scope,anchor.facing): return {"ok":false,"reason":"Recall facing owner unavailable; anchor retained."}
	_committing = true
	_actor.position = selected; _actor.velocity = Vector3.ZERO; _actor.basis = Basis.looking_at(forward,Vector3.UP)
	_shape.shape = shape; _state.shape.height = shape.height; _state.physical.posture = selected_posture; _state.pending_stand = false
	if ground.climbing.active(): ground.climbing.release()
	ground.mechanisms.detach(); ground._platform.clear()
	air.velocity = Vector3.ZERO; air.pending.clear(); air.takeoff.clear(); air.protections.clear(); air.origin_y = -core.world.spatial.translation.y
	air.segment += 1; air.peak = selected.y-p.height*0.5+air.origin_y
	var support := _ground_support(space,selected,p,ground.profile.surface,ground.profile.surface.contact_gap*3)
	air.airborne = not selected_mode.is_empty() or not support.ok
	if caps.levitation: air.protection("@effect/levitation",true,air.peak-air.origin_y)
	if selected_mode == "swimming": air.protection("@move/swimming",true,air.peak-air.origin_y)
	if caps.slow_fall: air.protection("@effect/slow-fall",true,air.peak-air.origin_y)
	_state.forward = forward; _serial += 1; _state.serial = _serial
	_publish_air()
	if not selected_mode.is_empty(): _state.physical.mode = selected_mode
	_ground_sequence = 0; _ground_last.clear(); _takeoff_receipt.clear()
	_committing = false
	pose_committed.emit(snapshot())
	return {"ok":true,"kind":"recall-arrived" if recall else "arrived","placement":"exact" if correction == 0 else "corrected","position":preload("res://scripts/save/native_context.gd").vector(selected),"correction":correction,"displacement":selected-intended}

static func ContextVector(value: Array) -> Vector3: return Vector3(float(value[0]),float(value[1]),float(value[2]))

func ground_context(scope: String) -> Dictionary:
	var ready := _ground_query_ready(scope)
	if not ready.ok: return ready
	return {"ok":true,"position":_actor.position,"velocity":_actor.velocity,"serial":_serial,"ticket":_state.ticket.duplicate(true),"physical":_state.physical.duplicate(true)}
## Same current body/LOC fence without constructing an unused pose projection.
## Internal stock reads consume this only within their synchronous invocation.
func _ground_query_ready(scope: String) -> Dictionary:
	if not is_instance_valid(_actor) or not is_instance_valid(_shape) or scope != _actor_scope or _state.get("session") != scope: return {"ok":false,"reason":"Committed MOVE body unavailable."}
	var ready: Dictionary = assembly.geometry_context(_state.ticket) if assembly.has_method("geometry_context") else assembly.readiness(_state.ticket)
	if typeof(ready.get("ok")) != TYPE_BOOL or not ready.ok: return {"ok":false,"reason":"Current collision geometry unavailable."}
	return {"ok":true}

## Read-only committed physical pose and exact self-exclusion for LOC scans.
func automap_context(scope: String, ticket: Dictionary) -> Dictionary:
	if scope != _actor_scope or not is_instance_valid(_actor) or ticket != _state.get("ticket") or not assembly.geometry_context(ticket).get("ok",false): return {"ok":false}
	var excluded: Array[RID] = [_actor.get_rid()]
	return {"ok":true,"position":_actor.global_position,"excluded":excluded}

## Ordinary placement: 0.30 x 0.08 x 0.30 m directly below the player,
## at most 1 m down from 0.30 m above the feet. Never relocate laterally.
func prepare_ground_pile(owner: Object, scope: String) -> Dictionary:
	if owner != core.world or scope != _actor_scope or not core.snapshot().ready or _committing: return {"ok":false,"kind":"ground_drop_rejected","reason":"Current MOVE placement required."}
	var pose := sensory_pose(scope,_state.get("ticket",{}))
	if not pose.ok: return pose
	var sole: Vector3 = pose.position-Vector3.UP*(float(pose.shape.height)*0.5+0.01)
	var centre: Vector3 = sole+Vector3.UP*0.30
	var checked := _ground_pile_support(_state.ticket,centre,1.0,[pose.rid])
	if not checked.ok: return checked
	var eye: Vector3 = pose.eye
	var ray := PhysicsRayQueryParameters3D.create(eye,Vector3(checked.position[0],checked.position[1]+0.04,checked.position[2]),0xFFFFFFFF & ~(1<<20),[pose.rid])
	var hit: Dictionary = assembly.placement_space(_state.ticket).intersect_ray(ray)
	if not hit.is_empty() and eye.distance_to(hit.position)+0.002 < eye.distance_to(ray.to): return {"ok":false,"kind":"ground_drop_rejected","reason":"The drop position is blocked."}
	checked.position = preload("res://scripts/save/native_context.gd").vector(ContextVector(checked.position)-assembly.layout_offset(_state.ticket))
	checked.serial = _serial
	checked.ticket = _state.ticket.duplicate(true)
	return checked

func _ground_pile_support(ticket: Dictionary, centre: Vector3, depth: float, excluded: Array[RID]) -> Dictionary:
	var failure := {"ok":false,"kind":"ground_drop_rejected","reason":"No clear reachable ground support for this pile."}
	var ready: Dictionary = assembly.readiness(ticket)
	var environment: Dictionary = assembly.actor_environment(ticket)
	var shape := BoxShape3D.new(); shape.size = Vector3(0.30,0.08,0.30)
	if not ready.get("activated",false) or not ready.get("collision_ready",false) or not environment.get("ok",false) or environment.water != "dry": return failure
	var landscape: RefCounted = assembly.terrain_owner(ticket) if assembly.has_method("terrain_owner") else null
	if not environment.bounds.encloses(AABB(centre-shape.size/2,shape.size)) and (landscape == null or not landscape.covers(centre,0.15)): return failure
	var space: PhysicsDirectSpaceState3D = assembly.placement_space(ticket)
	if space == null: return failure
	var query := PhysicsShapeQueryParameters3D.new(); query.shape = shape
	query.transform.origin = centre; query.margin = 0.001; query.exclude = excluded
	query.collision_mask = 0xFFFFFFFF & ~(1<<20)
	if not space.intersect_shape(query,1).is_empty(): return failure
	query.motion = Vector3.DOWN*depth
	var cast := space.cast_motion(query)
	if cast.size() != 2 or cast[0] >= 1.0: return failure
	query.transform.origin += query.motion*cast[1]; query.motion = Vector3.ZERO
	var contact := space.get_rest_info(query)
	if contact.is_empty() or contact.normal.dot(Vector3.UP) < cos(deg_to_rad(45.0)): return failure
	var collider := instance_from_id(contact.collider_id)
	var support: Dictionary
	if landscape != null and is_instance_valid(collider) and collider.has_meta("terrain_pixel"):
		var ground: Dictionary = landscape.contact(contact.merged({"collider":collider}))
		if ground.is_empty() or not ground.water.is_empty(): return failure
		support = {"ok":true,"policy":"terrain-static-v1","surface":ground.surface,"ticket":ticket.duplicate(true)}
	else: support = assembly.corpse_support(ticket,contact)
	if not support.get("ok",false): return failure
	var position: Vector3 = centre+Vector3.DOWN*depth*cast[0]
	return {"ok":true,"position":[position.x,position.y,position.z],"support":support}

func validate_ground_pile(owner: Object, scope: String, ticket: Dictionary, record: Dictionary) -> Dictionary:
	if owner != core.world or core.world._scope != scope: return {"ok":false,"kind":"ground_drop_rejected"}
	var p: Array = record.placement
	var excluded: Array[RID] = []
	if is_instance_valid(_actor): excluded.append(_actor.get_rid())
	var checked := _ground_pile_support(ticket,Vector3(p[0],p[1],p[2])+assembly.layout_offset(ticket),0.02,excluded)
	if checked.ok: checked.support.erase("ticket")
	return {"ok":true} if checked.ok and checked.support == record.support else {"ok":false,"kind":"ground_drop_rejected","reason":"Saved ground-pile support changed."}

## Authored source horizontal pose is exact. Only the declared bounded vertical
## bottom interpretation/sweep is permitted; no player-position fallback.
func prepare_dungeon_treasure(owner: Object, scope: String, ticket: Dictionary, source: Dictionary) -> Dictionary:
	if owner != core.world or scope != core.world._scope or core.world.native_layout_ticket(core.world._state.layout) != ticket: return {"ok":false,"kind":"stale_treasure_source"}
	var current: Dictionary = assembly.treasure_source(ticket,source.get("id",""))
	if not current.ok or current.source != source: return {"ok":false,"kind":"stale_treasure_source"}
	var policy: Dictionary = source.declaration.placement_policy
	var up: Vector3 = source.basis*Vector3.UP
	if up.distance_to(Vector3.UP) > 0.0001: return {"ok":false,"kind":"unsupported_treasure_tilt"}
	var centre: Vector3 = source.position+assembly.layout_offset(ticket)+Vector3.UP*(float(policy.lift)+0.04-float(policy.bottom_offset))
	var excluded: Array[RID] = []
	if is_instance_valid(_actor): excluded.append(_actor.get_rid())
	var result := _ground_pile_support(ticket,centre,float(policy.depth),excluded)
	if result.ok: result.position = preload("res://scripts/save/native_context.gd").vector(ContextVector(result.position)-assembly.layout_offset(ticket))
	return result

## Detached posture preparation, revalidated after all external preflight callbacks.
## The existing placement capsule supplies standing dimensions. No pose is changed.
func prepare_ground_posture(owner: RefCounted, scope: String, desired: String, tuning: Dictionary, mechanism: Dictionary = {}) -> Dictionary:
	if _ground_owner == null or _ground_owner.get_ref() != owner or _committing or desired not in ["standing","crouched"]: return {"ok":false,"reason":"Unbound/reentrant posture request."}
	var context := _ground_query_ready(scope) if prepared_player_queries() else ground_context(scope)
	if not context.ok: return context
	return _ground_posture_current(scope,desired,tuning,mechanism)

## Admission/body/LOC were checked by this call's public entry point. No
## callback may separate that check from this private preparation.
func _ground_posture_current(scope: String, desired: String, tuning: Dictionary, mechanism: Dictionary = {}) -> Dictionary:
	if desired not in ["standing","crouched"]: return {"ok":false,"reason":"Unbound/reentrant posture request."}
	if not preload("res://scripts/data/ground_policy.gd").surface_reason(tuning).is_empty(): return {"ok":false,"reason":"Invalid surface tuning."}
	var standing: Dictionary = _receipts[_state.handoff_id].policy.duplicate()
	standing.margin = tuning.motion_margin
	if tuning.camera_radius >= standing.radius or tuning.crouch_height < standing.radius*2 or tuning.crouch_height >= standing.height or tuning.standing_eye+tuning.camera_radius >= standing.height or tuning.crouched_eye+tuning.camera_radius >= tuning.crouch_height: return {"ok":false,"reason":"Posture tuning incompatible with placement dimensions."}
	# Stationary source groups delegate to the ordinary posture query, which
	# performs the complete current-volume checks itself. Do not do them twice.
	if prepared_player_queries() and not mechanism.is_empty() and mechanism.sample.get("family") == "source-mesh-group" and mechanism.sample.members.all(func(member: Dictionary): return member.from == member.to):
		return preload("res://scripts/move/mechanism_collision.gd").prepare(self,mechanism,desired,tuning)
	var space := _actor.get_world_3d().direct_space_state
	if not _current_actor_volume(_shape.shape,_actor.position,standing.margin) or not _volume(space,_shape.shape,_actor.position,standing): return {"ok":false,"reason":"Initial capsule overlap requires placement recovery."}
	if not mechanism.is_empty(): return preload("res://scripts/move/mechanism_collision.gd").prepare(self,mechanism,desired,tuning)
	var base: Vector3 = _actor.position-Vector3.UP*_shape.shape.height*0.5
	var target := standing.duplicate()
	target.height = tuning.crouch_height if desired == "crouched" else standing.height
	var actual := desired
	var center: Vector3 = base+Vector3.UP*target.height*0.5
	# Native capsule dimensions use engine precision. Compare exact native
	# values and the exact centre; even a representable position change retries.
	var intended := _capsule(target)
	var same_volume: bool = prepared_player_queries() and center == _actor.position and intended.height == _shape.shape.height and intended.radius == _shape.shape.radius
	if not same_volume and (not _current_actor_volume(intended,center,standing.margin) or not _volume(space,intended,center,standing)):
		if desired != "standing" or _state.physical.posture != "crouched": return {"ok":false,"reason":"Intended posture volume obstructed."}
		actual = "crouched"
		target.height = _shape.shape.height
		center = _actor.position
	return {"ok":true,"session":scope,"serial":_serial,"from":_actor.position,"from_height":_shape.shape.height,"position":center,"height":target.height,"actual":actual,"desired":desired,"pending_stand":desired == "standing" and actual == "crouched","tuning":tuning.duplicate(true)}

# Optional per-step counters owned and reset by the encounter observer.
var ground_sample: Variant = null

## A full capsule sweep establishes contact; a centre support ray additionally
## prevents the capsule rim from bridging a gap. Walkability is separate from support.
func _connector(hit: Dictionary, ticket: Dictionary = {}) -> bool:
	return assembly != null and assembly.has_method("ground_surface") and assembly.ground_surface(_state.get("ticket",{}) if ticket.is_empty() else ticket,hit)

func _connector_contact(space: PhysicsDirectSpaceState3D, point: Vector3, normal: Vector3, ticket: Dictionary = {}, excluded: Array[RID] = []) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(point+normal*0.03,point-normal*0.03)
	ray.exclude = excluded if not excluded.is_empty() else ([_actor.get_rid()] if is_instance_valid(_actor) else [])
	var hit := space.intersect_ray(ray)
	return not hit.is_empty() and _connector(hit,ticket)

func _wall_bounded_floor(space: PhysicsDirectSpaceState3D, position: Vector3, offset: Vector3, depth: float, p: Dictionary, tuning: Dictionary, capsule: CapsuleShape3D = null, excluded: Array[RID] = []) -> Dictionary:
	if capsule == null: capsule = _shape.shape
	# Some source treads end just short of their enclosing wall. A footprint
	# ray in that seam is not an open ledge: require the actual blocking wall
	# near the capsule boundary, then observe a real floor inside it. Full-body
	# clearance and the centre/remaining footprint checks are unchanged.
	var wall_reach: float = capsule.radius+maxf(capsule.radius*0.25,tuning.contact_gap+p.margin*2.0)
	var wall_ray := PhysicsRayQueryParameters3D.create(position,position+offset*wall_reach)
	wall_ray.exclude = excluded if not excluded.is_empty() else ([_actor.get_rid()] if is_instance_valid(_actor) else [])
	var wall := space.intersect_ray(wall_ray)
	if wall.is_empty() or absf(wall.normal.y) > 0.01 or wall.normal.dot(offset) > -0.9: return {}
	var inside: Vector3 = wall.position+wall.normal*capsule.radius*0.5
	inside.y = position.y
	var floor_ray := PhysicsRayQueryParameters3D.create(inside,inside+Vector3.DOWN*depth)
	floor_ray.exclude = excluded if not excluded.is_empty() else ([_actor.get_rid()] if is_instance_valid(_actor) else [])
	var floor_hit := space.intersect_ray(floor_ray)
	return floor_hit if not floor_hit.is_empty() and floor_hit.normal.y >= cos(deg_to_rad(tuning.support_degrees)) else {}

func _ground_support(space: PhysicsDirectSpaceState3D, position: Vector3, p: Dictionary, tuning: Dictionary, depth: float, support_hint_ny := 1.0, capsule: CapsuleShape3D = null, ticket: Dictionary = {}, excluded: Array[RID] = []) -> Dictionary:
	# Native placement supplies a detached capsule and actual LOC ticket. Queries
	# share ordinary stair/footprint rules without creating a temporary actor.
	if ground_sample != null: ground_sample.support += 1
	if capsule == null: capsule = _shape.shape
	var query := _query(capsule,position,p.margin)
	if not excluded.is_empty(): query.exclude = excluded
	query.motion = Vector3.DOWN*depth
	var fractions := space.cast_motion(query)
	if fractions.size() != 2 or fractions[0] >= 1.0: return {"ok":false,"reason":"capsule_support_cast_missing"}
	query.transform.origin += query.motion*fractions[1]
	query.motion = Vector3.ZERO
	var contact := space.get_rest_info(query)
	if contact.is_empty():
		# The cast's unsafe endpoint can still fall just outside Jolt's contact
		# reporting tolerance at a finite triangle lip. This is an observation
		# only; no actor displacement or clearance relaxation is performed.
		query.transform.origin += Vector3.DOWN*p.margin*2.0
		contact = space.get_rest_info(query)
	# A concave stair edge may report its vertical triangle's normal even
	# though the actual contact is on the capsule's lower hemisphere. Certify
	# that geometry from the measured contact point; a cylinder-side contact
	# has no upward component and cannot supply ground support this way.
	var cap_contact_support := false
	if not contact.is_empty() and contact.normal.y < cos(deg_to_rad(tuning.support_degrees)):
		var cap_centre: Vector3 = query.transform.origin-Vector3.UP*(capsule.height*0.5-capsule.radius)
		var cap_delta: Vector3 = cap_centre-contact.point
		# The terrain angle is checked by the centre/footprint floor rays. A
		# rounded cap can touch a valid stair edge almost horizontally; its
		# contact-vector angle is not the terrain's slope. Require a genuine
		# lower-hemisphere point outside the margin-sized equatorial band.
		cap_contact_support = cap_delta.y > p.margin*2.0 and absf(cap_delta.length()-capsule.radius) <= p.margin*3.0
		if cap_contact_support:
			# Confirm an upward tread at that finite edge. A near-tangent wall
			# point alone cannot become support just because its contact is noisy.
			var inward: Vector3 = Vector3(-cap_delta.x,0,-cap_delta.z).normalized()*p.margin*2.0
			var witness := PhysicsRayQueryParameters3D.create(contact.point+inward+Vector3.UP*tuning.contact_gap,contact.point+inward+Vector3.DOWN*tuning.contact_gap)
			witness.exclude = excluded if not excluded.is_empty() else ([_actor.get_rid()] if is_instance_valid(_actor) else [])
			var floor_witness := space.intersect_ray(witness)
			cap_contact_support = not floor_witness.is_empty() and floor_witness.normal.y >= cos(deg_to_rad(tuning.support_degrees))
	var physical_contact: bool = not contact.is_empty() and contact.normal.y < 0.99999 and contact.normal.y >= cos(deg_to_rad(tuning.support_degrees))
	var contact_connector: bool = physical_contact and _connector_contact(space,contact.point,contact.normal,ticket,excluded)
	var ray_depth: float = capsule.height+depth
	if support_hint_ny >= cos(deg_to_rad(tuning.support_degrees)) and support_hint_ny < 1.0:
		ray_depth = maxf(ray_depth,capsule.height*0.5-capsule.radius+(capsule.radius+p.margin)/support_hint_ny+capsule.radius*sqrt(1.0/(support_hint_ny*support_hint_ny)-1.0)+depth)
	if physical_contact:
		# A vertical capsule on a steep plane can have its centre and rear
		# footprint much farther above the floor than its own height. Extend
		# observations only for actual upward contact; the full-shape cast and
		# separate contact-depth limit still establish real nearby support.
		var ny: float = contact.normal.y
		ray_depth = maxf(ray_depth,capsule.height*0.5-capsule.radius+(capsule.radius+p.margin)/ny+capsule.radius*sqrt(1.0/(ny*ny)-1.0)+depth)
	var ray := PhysicsRayQueryParameters3D.create(position,position+Vector3.DOWN*ray_depth)
	ray.exclude = excluded if not excluded.is_empty() else ([_actor.get_rid()] if is_instance_valid(_actor) else [])
	var centre := space.intersect_ray(ray)
	if centre.is_empty() or centre.normal.y < cos(deg_to_rad(tuning.support_degrees)): return {"ok":false,"reason":"centre_support_missing"}
	var centre_connector: bool = not _walkable(centre.normal,tuning) and _connector(centre,ticket)
	# Beyond an incline's upper lip, a higher ordinary tread under the centre
	# supplies footing even while the capsule's rear cap still touches the ramp.
	# Do not extrapolate that finite incline upward through the staircase.
	if contact_connector and _walkable(centre.normal,tuning) and centre.position.y >= contact.point.y-p.margin:
		contact_connector = false
	if centre.normal.y < 0.99999:
		var ny: float = centre.normal.y
		ray_depth = maxf(ray_depth,capsule.height*0.5-capsule.radius+(capsule.radius+p.margin)/ny+capsule.radius*sqrt(1.0/(ny*ny)-1.0)+depth)
	# Require centre footing and an opposing pair across the capsule footprint.
	# A narrow continuous stair-side ramp need not fill the capsule's entire
	# horizontal AABB. One isolated rim/post, or a gap under the centre, still
	# cannot supply this footprint. The real capsule cast remains mandatory.
	var observed_support_ny: float = centre.normal.y
	var terrain_ny: float = centre.normal.y
	if physical_contact: observed_support_ny = minf(observed_support_ny,contact.normal.y)
	var footprint := 0
	var footprint_index := 0
	# Reuse only the ray parameters. Each footprint position still gets its
	# own live hit, optional deeper search and independent wall check.
	var edge_ray := PhysicsRayQueryParameters3D.new()
	edge_ray.exclude = excluded if not excluded.is_empty() else ([_actor.get_rid()] if is_instance_valid(_actor) else [])
	var minimum_y := cos(deg_to_rad(tuning.support_degrees))
	var flat_span: float = maxf(tuning.step_up,tuning.step_down)+tuning.contact_gap
	for offset in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
		var footprint_bit := 1<<footprint_index
		footprint_index += 1
		var edge_position: Vector3 = position+offset*capsule.radius
		edge_ray.from = edge_position
		edge_ray.to = edge_position+Vector3.DOWN*ray_depth
		var edge := space.intersect_ray(edge_ray)
		if edge.is_empty():
			# Discovery does not depend on a cached hint (for example just after
			# placement). A longer retry accepts only an upward floor and retains
			# the floor-span bound below.
			var ny := minimum_y
			var discovery_depth: float = capsule.height*0.5-capsule.radius+(capsule.radius+p.margin)/ny+capsule.radius*sqrt(1.0/(ny*ny)-1.0)+depth
			edge_ray.to = edge_position+Vector3.DOWN*discovery_depth
			var discovered := space.intersect_ray(edge_ray)
			if not discovered.is_empty() and discovered.normal.y >= ny: edge = discovered
		if edge.is_empty() or edge.normal.y < minimum_y:
			var bounded_floor := _wall_bounded_floor(space,position,offset,ray_depth,p,tuning,capsule,excluded)
			if not bounded_floor.is_empty(): edge = bounded_floor
		if edge.is_empty() or edge.normal.y < minimum_y: continue
		var span_ny: float = minf(minf(observed_support_ny,edge.normal.y),support_hint_ny)
		var floor_span := flat_span
		if span_ny < 0.99999: floor_span += capsule.radius*sqrt(1.0/(span_ny*span_ny)-1.0)
		if absf(centre.position.y-edge.position.y) > floor_span: continue
		footprint |= footprint_bit
		terrain_ny = minf(terrain_ny,edge.normal.y)
		if edge.normal.y < 0.99999: observed_support_ny = minf(observed_support_ny,edge.normal.y)
	if (footprint&3) != 3 and (footprint&12) != 12: return {"ok":false,"reason":"footprint_support_missing","footprint":footprint}
	# A wall can win get_rest_info at a floor/wall seam. The centre's measured
	# upward plane distinguishes support from that wall; capsule sweep is still
	# mandatory, and distance includes the spherical cap on an inclined plane.
	var height: float = capsule.height
	var radius: float = capsule.radius
	var support_normal: Vector3 = centre.normal
	var ground_y: float = centre.position.y
	var connector := centre_connector
	# At a flat/ramp seam the spherical cap touches the incline before the
	# centre ray reaches it. Only a real, source-qualified floor contact can
	# supply that plane; footprint rays and the capsule sweep still must pass.
	if contact_connector:
		support_normal = contact.normal
		ground_y = contact.point.y-(support_normal.x*(position.x-contact.point.x)+support_normal.z*(position.z-contact.point.z))/support_normal.y
		connector = true
	elif connector and not contact.is_empty() and _walkable(contact.normal,tuning):
		# At the upper lip an ordinary landing can become the actual support
		# before the centre sample leaves the corridor's last triangle.
		support_normal = contact.normal
	var required_y: float = ground_y+height*0.5-radius+(radius+p.margin)/support_normal.y
	var distance: float = position.y-required_y
	if connector and not contact.is_empty() and contact.normal.y >= cos(deg_to_rad(tuning.support_degrees)):
		# Jolt's rest point is approximate, particularly on the rounded-cap lip.
		# The full-shape downward cast is the measured clearance, not an infinite
		# plane extrapolated from that approximate point.
		distance = depth*fractions[0]
		required_y = position.y-distance
	if not contact.is_empty() and (contact.normal.y >= cos(deg_to_rad(tuning.support_degrees)) or cap_contact_support):
		# Rounded capsule contact may rest on the edge of a validated step.
		# Still require nearby ground under the centre, never an open gap.
		var contact_span: float = maxf(tuning.step_up,tuning.step_down)+tuning.contact_gap
		if terrain_ny < 0.99999: contact_span += capsule.radius*sqrt(1.0/(terrain_ny*terrain_ny)-1.0)
		if absf(contact.point.y-centre.position.y) <= contact_span:
			# Adjacent treads can have parallel normals at different heights.
			# Their normal agreement cannot replace the actual capsule clearance.
			var same_flat: bool = support_normal.y > 0.99999 and contact.normal.y > 0.99999 and absf(contact.point.y-centre.position.y) <= p.margin*3.0
			if same_flat: distance = minf(distance,depth*fractions[0])
			else:
				# Finite tread/ramp lips are not infinite planes. Use the actual
				# capsule descent rather than a centre-plane extrapolation that
				# can put an already clear body below an imaginary extension.
				distance = depth*fractions[0]
				required_y = position.y-distance
	if distance < -p.margin or distance > depth: return {"ok":false,"reason":"support_distance_outside_bound","distance":distance,"depth":depth,"normal":support_normal,"contact":contact,"centre":centre,"connector":connector}
	var result := {"ok":true,"normal":support_normal,"distance":maxf(0,distance),"collider":centre.collider_id,"plane_y":required_y,"ground_y":centre.position.y,"connector":connector,"support_ny":observed_support_ny}
	# The lower cap reaches the next face before the centre at a hollow.
	# At a crest it rolls around the shared edge. The contact tangent governs
	# travel, while a real floor face (never the radial edge normal) governs
	# uphill permission. Keep authored connector qualification independent.
	if not connector and physical_contact:
		var face: Vector3 = centre.normal
		if contact.normal.dot(face) < 0.99999:
			# A rounded stair lip can report the same radial normal. Require
			# an inclined face at the witness before replacing a level tread.
			var point: Vector3 = contact.point
			ray.from = point+Vector3.UP*tuning.contact_gap
			ray.to = point+Vector3.DOWN*tuning.contact_gap
			var touched := space.intersect_ray(ray)
			if not touched.is_empty() and touched.collider_id == contact.collider_id and touched.normal.y >= minimum_y and touched.normal.y < 0.99999:
				if _walkable(face,tuning): result.normal = touched.normal
				face = touched.normal
		if face.y < 0.99999:
			# Jolt can return the triangle normal even at a finite convex
			# edge. Recover the radius there from the actual cast witness.
			var radial: Vector3 = query.transform.origin-Vector3.UP*(height*0.5-radius)-contact.point
			result.tangent_normal = face
			if radial.y > p.margin*2 and absf(radial.length()-radius) <= p.margin*3:
				radial = radial.normalized()
				if radial.dot(face) < 0.99999: result.tangent_normal = radial
	# A rear lip can still carry the cap above a *sloping* lower tread.
	# At a continuous convex join the edge lies on the downhill plane.
	# Require a distinct height discontinuity and keep its direction so a
	# hollow or an approach into the higher face cannot grant free lift.
	if not connector and (physical_contact or cap_contact_support) and contact.point.y > centre.position.y+tuning.contact_gap:
		var gap: Vector3 = contact.point-centre.position
		if _walkable(centre.normal,tuning) and gap.dot(centre.normal) > tuning.contact_gap and gap.dot(result.normal) > tuning.contact_gap:
			result.step_away = Vector3(-gap.x,0,-gap.z)
	if ground_sample != null and ground_sample.has("contacts"):
		ground_sample.contacts.append([position,depth*fractions[0],contact.get("normal"),contact.get("point"),centre.normal,footprint,result.normal,_walkable(result.normal,tuning),connector,result.get("tangent_normal",result.normal)])
		if ground_sample.has("detail"): ground_sample.detail.append([centre.position,result,query.transform.origin-Vector3.UP*(height*0.5-radius)-contact.get("point",Vector3.ZERO)])
	if centre.collider.has_meta("terrain_pixel") or centre.collider.has_meta("rmb_floor"):
		var owner: RefCounted = assembly.terrain_owner(ticket if not ticket.is_empty() else _state.ticket)
		if owner == null and centre.collider.has_meta("rmb_floor"): return result
		var ground: Dictionary = owner.floor_contact(centre) if owner != null else {}
		if ground.is_empty(): return {"ok":false,"reason":"terrain_support_obsolete"}
		result.surface = ground.surface
	return result

func _walkable(normal: Vector3, tuning: Dictionary) -> bool:
	# Float32 packed normals at the exact configured limit (notably 45 degrees)
	# can lie a few ulps below its double-precision cosine.
	return normal.y+0.000001 >= cos(deg_to_rad(tuning.walk_degrees))

func _surface_tangent(direction: Vector3, normal: Vector3) -> Vector3:
	# Walking intent is an azimuth. Orthogonal projection reduces its uphill
	# horizontal component but retains the contour component, steering the
	# actor sideways on ramps. Preserve X/Z, solve the plane's Y, then let the
	# caller normalize against the existing surface-distance gait budget.
	if normal.y <= 0.000001: return direction.slide(normal)
	return Vector3(direction.x,-(normal.x*direction.x+normal.z*direction.z)/normal.y,direction.z)

func _cap_floor_normal(space: PhysicsDirectSpaceState3D, start: Vector3, point: Vector3, normal: Vector3, p: Dictionary, tuning: Dictionary) -> Vector3:
	# A cap touching a finite ramp edge gets a radial response normal with a
	# sideways component. That is not a new wall or the floor's slope. Resolve
	# the real upward face just inside the edge, toward the supported centre.
	if normal.y <= 0.01 or point.y >= start.y-_shape.shape.height*0.5+_shape.shape.radius-p.margin*2.0: return normal
	var inward: Vector3 = Vector3(start.x-point.x,0,start.z-point.z).normalized()*p.margin*2.0
	var ray := PhysicsRayQueryParameters3D.create(point+inward+Vector3.UP*tuning.contact_gap*2.0,point+inward+Vector3.DOWN*tuning.contact_gap*2.0)
	ray.exclude = [_actor.get_rid()]
	var floor := space.intersect_ray(ray)
	return floor.normal if not floor.is_empty() and _walkable(floor.normal,tuning) else normal

func _clear_route(space: PhysicsDirectSpaceState3D, start: Vector3, end: Vector3, p: Dictionary) -> bool:
	if ground_sample != null: ground_sample.routes += 1
	if not _volume(space,_shape.shape,start,p): return false
	var prepared := prepared_player_queries()
	# On a level tread the follow fragment can be exactly zero. Its endpoint
	# is the same full capsule, with no intervening callback or displacement.
	if prepared and start == end: return true
	if not _volume(space,_shape.shape,end,p): return false
	# Both endpoint volumes were just checked. The pure stock sweep needs no
	# third check of that same start; independent route calls still validate it.
	return _route_from_clear_start(space,_shape.shape,start,end,p) if prepared else _route(space,_shape.shape,start,end,p)

## Candidate step route: full shape up, across, down; no endpoint-only teleport.
func _wall_direction(space: PhysicsDirectSpaceState3D, start: Vector3, requested: Vector3, distance: float, p: Dictionary, tuning: Dictionary, contact_normal: Vector3) -> Dictionary:
	# Probe above any legal riser, so a stair face is not mistaken for an
	# enclosing wall. Resolve these constraints against original intent, not
	# a succession of rounded contact normals that can reverse that intent.
	var origin: Vector3 = start+Vector3.UP*(maxf(_shape.shape.height-_shape.shape.radius,tuning.step_up+tuning.contact_gap*2)-_shape.shape.height*0.5)
	var directions: Array[Vector3] = [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]
	var contact_direction := -Vector3(contact_normal.x,0,contact_normal.z).normalized()
	if contact_direction.length_squared() > 0.5: directions.append(contact_direction)
	var direction := requested
	var found := false
	for axis: Vector3 in directions:
		var ray := PhysicsRayQueryParameters3D.create(origin,origin+axis*(_shape.shape.radius+distance+p.margin*3.0))
		ray.exclude = [_actor.get_rid()]
		var hit := space.intersect_ray(ray)
		if hit.is_empty() or absf(hit.normal.y) > 0.01 or direction.dot(hit.normal) >= -0.000001: continue
		direction = direction.slide(hit.normal)
		found = true
	if direction.dot(requested) < 0.000001: direction = Vector3.ZERO
	return {"direction":direction} if found else {}

func _step_route(space: PhysicsDirectSpaceState3D, start: Vector3, horizontal: Vector3, p: Dictionary, tuning: Dictionary, obstacle_normal := Vector3.ZERO) -> Dictionary:
	# Measure the obstacle top independently of intermediate capsule-cap contacts.
	# At an angle, the leading cap reaches the riser before a ray projected
	# along the input direction reaches its tread. Sample across the measured
	# obstacle normal, while the actual swept route retains the requested angle.
	var approach := Vector3(obstacle_normal.x,0,obstacle_normal.z)
	var toe: Vector3 = -approach.normalized() if approach.length_squared() > 1e-12 and horizontal.dot(approach) < 0 else horizontal.normalized()
	var ahead: Vector3 = start+horizontal+toe*p.radius
	var top_ray := PhysicsRayQueryParameters3D.create(ahead+Vector3.UP*tuning.step_up,ahead+Vector3.DOWN*(_shape.shape.height*0.5+tuning.step_down))
	top_ray.exclude = [_actor.get_rid()]
	var top := space.intersect_ray(top_ray)
	var base_ray := PhysicsRayQueryParameters3D.create(start,start+Vector3.DOWN*(_shape.shape.height+tuning.step_up))
	base_ray.exclude = [_actor.get_rid()]
	var base := space.intersect_ray(base_ray)
	# On a short/sloping tread the lower capsule cap already rests above the
	# centre ray's floor. Bound the actual lift from the current sole; comparing
	# two floor rays instead can count the preceding riser a second time.
	if top.is_empty() or base.is_empty() or not _walkable(top.normal,tuning) or top.position.y-(start.y-_shape.shape.height*0.5) > tuning.step_up+0.00001: return {"ok":false,"reason":"obstacle_top_outside_step_policy","start":start,"ahead":ahead,"top":top.get("position"),"base":base.get("position"),"normal":top.get("normal"),"obstacle":obstacle_normal}
	# Lift only as far as the measured tread requires. A larger configured
	# allowance must not invent extra headroom requirements on smaller stairs.
	var lift: float = clampf(top.position.y-(start.y-_shape.shape.height*0.5)+tuning.contact_gap,0,tuning.step_up)
	var raised: Vector3 = start+Vector3.UP*lift
	var across: Vector3 = raised+horizontal
	if not _clear_route(space,start,raised,p) or not _clear_route(space,raised,across,p): return {"ok":false,"reason":"step_up_across_clearance"}
	var drop_query := _query(_shape.shape,across,p.margin)
	drop_query.motion = Vector3.DOWN*(lift+tuning.step_down+tuning.contact_gap*2)
	var fractions := space.cast_motion(drop_query)
	if fractions.size() != 2 or fractions[0] >= 1: return {"ok":false,"reason":"step_destination_missing"}
	var destination: Vector3 = across+drop_query.motion*fractions[0]+Vector3.UP*maxf(0,tuning.contact_gap-p.margin)
	# Qualify support at the intended landing, not the temporarily raised probe.
	var support := _ground_support(space,destination,p,tuning,tuning.contact_gap*3)
	if not support.ok: return {"ok":false,"reason":"step_destination_support","position":destination,"support_reason":support.get("reason",""),"support_distance":support.get("distance",0.0),"normal":support.get("normal",Vector3.ZERO)}
	destination.y = maxf(destination.y,support.plane_y+maxf(0,tuning.contact_gap-p.margin))
	var rise: float = destination.y-start.y
	if rise > tuning.step_up+0.00001 or rise < -tuning.step_down-0.00001: return {"ok":false,"reason":"step_height_bound"}
	if not _clear_route(space,across,destination,p): return {"ok":false,"reason":"step_down_clearance"}
	return {"ok":true,"position":destination,"normal":support.normal,"rise":rise,"ground_y":support.ground_y,"raised":raised,"across":across,"support":support}

## Shared pure capsule descent, including rounded stair-lip clearance.
func _follow_ground_route(space: PhysicsDirectSpaceState3D, candidate: Vector3, p: Dictionary, tuning: Dictionary, support: Dictionary) -> Dictionary:
	# Down following is a bounded correction after the swept voluntary path.
	var drop: float = maxf(0,support.distance-maxf(0,tuning.contact_gap-p.margin))
	if drop > tuning.step_down+0.00001:
		return {"ok":false,"kind":"unsafe_drop"}
	var followed := candidate+Vector3.DOWN*drop
	var follow_route_clear := false
	if support.normal.y > 0.99999 and support.has("plane_y"):
		var level := followed
		level.y = support.plane_y+maxf(0,tuning.contact_gap-p.margin)
		# A clear flat landing has an exact height. Keep cast quantization
		# from accumulating hover; a rounded stair lip can still obstruct
		# this route, in which case retain its measured capsule clearance.
		follow_route_clear = _clear_route(space,candidate,level,p)
		if follow_route_clear: followed = level
		else: followed.y = maxf(followed.y,level.y)
	if not follow_route_clear and not _clear_route(space,candidate,followed,p):
		# Mixed tread/riser contacts can make the centre plane propose a
		# descent through the preceding lip. Find a clear prefix of this
		# bounded downward route, then require real nearby support again.
		var clear_fraction := 0.0
		var blocked_fraction := 1.0
		for probe in 12:
			var middle: float = (clear_fraction+blocked_fraction)*0.5
			if _clear_route(space,candidate,candidate.lerp(followed,middle),p): clear_fraction = middle
			else: blocked_fraction = middle
		var limited: Vector3 = candidate.lerp(followed,clear_fraction)
		var limited_support := _ground_support(space,limited,p,tuning,tuning.contact_gap*3,float(support.get("support_ny",1.0)))
		if not limited_support.ok or not _clear_route(space,candidate,limited,p):
			return {"ok":false,"kind":"support_follow_blocked"}
		followed = limited
		support = limited_support
	return {"ok":true,"position":followed,"support":support}

## Only the coordinator advances this body. Travel is subdivided spatially,
## preventing endpoint probes from catching a distant floor across a gap.
func advance_ground(owner: RefCounted, raw: Variant) -> Dictionary:
	if _ground_owner == null or _ground_owner.get_ref() != owner or _committing: return {"ok":false,"reason":"Unbound or reentrant ground authority."}
	if not raw is Dictionary or raw.size() != 7 or typeof(raw.get("sequence")) != TYPE_INT or raw.sequence < 1 or raw.sequence > 1000000000 or raw.get("session") != _actor_scope or not raw.get("velocity") is Vector3 or not raw.velocity.is_finite() or absf(raw.velocity.y) > 0.000001 or raw.velocity.length() > 1000.000001 or not raw.get("forward") is Vector3 or not raw.forward.is_finite() or absf(raw.forward.y) > 0.000001 or absf(raw.forward.length()-1.0) > 0.000001 or not raw.get("delta") is float or not is_finite(raw.delta) or raw.delta <= 0 or raw.delta > 0.1 or typeof(raw.get("placement_serial")) != TYPE_INT or raw.placement_serial != _serial or not raw.get("posture") is Dictionary or typeof(raw.posture.get("desired")) != TYPE_STRING or not raw.posture.get("tuning") is Dictionary: return {"ok":false,"reason":"Malformed/stale ground step."}
	if raw.sequence == _ground_sequence: return _ground_last.result.duplicate(true) if _ground_last.get("request") == raw else {"ok":false,"reason":"Changed ground step identity."}
	if raw.sequence != _ground_sequence+1 or not core.gates.simulation(): return {"ok":false,"reason":"Out-of-order or suspended ground step."}
	if ground_sample != null: ground_sample.start = Time.get_ticks_usec()
	# Check live geometry again after all suppliers. The stock owner can read
	# the mode directly here, without exporting a ticket or full pose.
	var stock: bool = get_script().resource_path == "res://scripts/move/placement_authority.gd"
	var context := _ground_query_ready(raw.session) if stock else ground_context(raw.session)
	if not context.ok: return context
	var physical: Dictionary = _state.physical if stock else context.physical
	if physical.get("mode") != "standing" or physical.get("transport") != "foot" or not physical.get("fall_history",{}).is_empty(): return {"ok":false,"reason":"Ground request cannot replace active air/special-mode history."}
	var checked: Dictionary
	if prepared_player_queries() and raw.posture.get("mechanism",{}).is_empty():
		checked = _ground_posture_current(raw.session,raw.posture.desired,raw.posture.tuning)
	else: checked = prepare_ground_posture(owner,raw.session,raw.posture.get("desired",""),raw.posture.get("tuning",{}),raw.posture.get("mechanism",{}).get("packet",{}))
	if not checked.get("ok",false) or checked != raw.posture: return {"ok":false,"reason":"Posture/geometry changed during ground preparation."}
	var tuning: Dictionary = checked.tuning
	var p: Dictionary = _receipts[_state.handoff_id].policy.duplicate()
	p.margin = tuning.motion_margin
	var space := _actor.get_world_3d().direct_space_state
	var support := _ground_support(space,_actor.position,p,tuning,tuning.contact_gap*3,float(_ground_last.get("result",{}).get("support_hint_ny",1.0)))
	if not support.ok: return {"ok":false,"reason":"Ground support lost; coordinator must select checked flight.","support_observation":str(support)}
	_committing = true
	_actor.safe_margin = p.margin*2.0
	var old_height: float = _shape.shape.height
	var passive := Vector3.ZERO
	var mechanism_failure := ""
	var mechanism_support_lost := false
	if checked.has("mechanism") and not checked.mechanism.lethal:
		var mechanism_commit: Dictionary = owner.mechanisms.commit(checked.mechanism.packet.sample)
		if _actor_scope != raw.session or core.snapshot().session != raw.session or not is_instance_valid(_actor):
			_committing = false
			return {"ok":false,"retired":true,"reason":"Physical mechanism scope retired during commitment."}
		if not mechanism_commit.ok:
			_committing = false
			return {"ok":false,"reason":mechanism_commit.reason,"mechanism_changed":mechanism_commit.get("changed",false)}
		if mechanism_commit.get("receipt_pending",false): mechanism_failure = "Mechanism acknowledgment pending; performed carriage retained."
	if absf(old_height-checked.height) > 0.000001:
		var dimensions := p.duplicate()
		dimensions.height = checked.height
		_shape.shape = _capsule(dimensions)
		_actor.position = checked.position
	_state.physical.posture = checked.actual
	_state.desired_posture = checked.desired
	_state.pending_stand = checked.pending_stand
	_state.shape.height = checked.height
	if checked.has("mechanism"):
		var plan: Dictionary = checked.mechanism
		# Crush admission retains a safe crouched pose and the unadvanced provider
		# sample under a global consequence hold; it never embeds the survivor.
		if not plan.lethal:
			_actor.position = checked.position
			passive = plan.passive
			if plan.attached: owner.view.carry_yaw(raw.session,plan.yaw)
		else:
			_actor.position = checked.position
		_state.position = _actor.position
		var forced_reasons: Dictionary = _state.get("forced_posture",{}).duplicate(true)
		if plan.forced: forced_reasons[plan.packet.sample.source] = "crouched"
		else: forced_reasons.erase(plan.packet.sample.source)
		_state.forced_posture = forced_reasons
		# Actual support is observed only after mechanism geometry commitment.
		support = _ground_support(space,_actor.position,p,tuning,tuning.contact_gap*3)
		if not support.ok: mechanism_support_lost = true
	if ground_sample != null: ground_sample.travel = Time.get_ticks_usec()
	var motion_start := _actor.position
	var takeoff_velocity := _actor.velocity
	var budget: float = raw.velocity.length()*raw.delta if mechanism_failure.is_empty() and not mechanism_support_lost and not checked.get("mechanism",{}).get("lethal",false) else 0.0
	var horizontal: Vector3 = raw.velocity.normalized()
	var requested_horizontal := horizontal
	# Project original intent without restoring the blocked component's speed.
	# Keep direction and remaining speed separate so repeated contacts with the
	# same wall do not attenuate the tangential component a second time.
	var motion_scale := 1.0
	var surface_distance := 0.0
	var collisions := 0
	var handoff_pending := mechanism_support_lost
	var steps := 0
	var stair_correction := 0.0
	var contact_reason := ""
	var blocked_redirects := 0
	# At the supported max speed/delta/stride this bounded loop is <= 20,000.
	while budget > 0.00000001:
		var distance: float = minf(budget,minf(tuning.probe_stride,p.radius*0.25))
		var normal: Vector3 = support.normal
		if not _walkable(normal,tuning) and horizontal.dot(normal) < -0.000001 and not support.get("connector",false):
			# Do not convert the blocked component into extra contour speed.
			var contour := horizontal.slide(Vector3(normal.x,0,normal.z).normalized())
			var scale := contour.length()
			contact_reason = "ordinary_uphill_restricted"
			if scale < 0.000001: break
			motion_scale *= scale
			budget *= scale
			distance = minf(budget,distance)
			horizontal = contour/scale
		var leaving_step: bool = support.has("step_away") and horizontal.dot(support.step_away) > 0.000001
		var tangent := _surface_tangent(horizontal,normal if leaving_step else support.get("tangent_normal",normal))
		if tangent.length_squared() < 1e-12: break
		tangent = tangent.normalized()*distance
		var start := _actor.position
		var sweep := KinematicCollision3D.new()
		var candidate := start+tangent
		var blocked := _actor.test_move(_actor.global_transform,tangent,sweep,p.margin*2.0)
		var contact_normal := sweep.get_normal() if sweep.get_collision_count() > 0 else Vector3.ZERO
		var contact_point := sweep.get_position() if sweep.get_collision_count() > 0 else Vector3.ZERO
		var contact_travel := sweep.get_travel()
		# Very short gait fragments can miss test_move's contact tolerance while
		# the authoritative query-margin sweep already meets a floor or wall.
		if not blocked and not _clear_route(space,start,candidate,p):
			blocked = true
			var query := _query(_shape.shape,start,p.margin)
			query.motion = tangent
			var fractions := space.cast_motion(query)
			if fractions.size() == 2 and fractions[0] < 1.0:
				contact_travel = tangent*fractions[0]
				query.transform.origin += tangent*fractions[1]
				query.motion = Vector3.ZERO
				var contact := space.get_rest_info(query)
				if not contact.is_empty():
					contact_normal = contact.normal
					contact_point = contact.point
		# Follow the surface actually touched by the capsule. At a stair's upper
		# lip the centre ray can already see a lower tread while the rear cap is
		# still on the landing. Its downward tangent must first clear that finite
		# landing. Steep faces still require their explicit source qualification.
		# All prefix/across sweeps remain mandatory and consume the gait budget.
		if blocked: contact_normal = _cap_floor_normal(space,start,contact_point,contact_normal,p,tuning)
		var walkable_contact: bool = _walkable(contact_normal,tuning)
		if blocked and tangent.dot(contact_normal) < -0.00000001 and contact_normal.y >= cos(deg_to_rad(tuning.support_degrees)) and (walkable_contact or _connector_contact(space,contact_point,contact_normal)):
			var approach: float = maxf(0.000001,-tangent.normalized().dot(contact_normal))
			var backoff: float = minf(contact_travel.length(),p.margin*2.0/approach)
			var prefix := start+contact_travel-tangent.normalized()*backoff
			var remaining: float = maxf(0,distance-prefix.distance_to(start))
			var redirected := prefix+_surface_tangent(horizontal,contact_normal).normalized()*remaining
			if _clear_route(space,start,prefix,p) and _clear_route(space,prefix,redirected,p) and _clear_route(space,start,redirected,p):
				tangent = redirected-start
				candidate = redirected
				blocked = false
		if blocked:
			# test_move reports contact travel, not a guaranteed query-margin gap.
			# Back off along the intended route, never push out along a new axis.
			var approach: float = maxf(0.000001,-tangent.normalized().dot(contact_normal))
			var backoff: float = minf(contact_travel.length(),p.margin*2.0/approach)
			candidate = start+contact_travel-tangent.normalized()*backoff
		# The step solver qualifies its own landing. A redirect or a stop
		# discards this prefix entirely. Only pure queries may defer the
		# candidate's support until we know the prefix will be considered.
		var deferred_support := blocked and prepared_player_queries()
		if ground_sample != null and ground_sample.has("detail"): ground_sample.detail.append([start,tangent,budget,distance,blocked,candidate,contact_normal])
		var target_support: Dictionary
		if not deferred_support:
			target_support = _ground_support(space,candidate,p,tuning,tuning.step_down+tuning.contact_gap*2,float(support.get("support_ny",1.0)))
		var stepped := false
		if blocked:
			var route := _step_route(space,start,Vector3(tangent.x,0,tangent.z),p,tuning,contact_normal)
			contact_reason = route.get("reason","")
			# The same complete up/across/down route can clear a finite lip
			# with zero lift or a small descent. Discarding those valid routes
			# reclassified cap contacts as walls and steered off narrow ramps.
			if route.ok and _walkable(route.normal,tuning):
				candidate = route.position
				target_support = route.support
				stepped = true
		if blocked and not stepped and blocked_redirects < 4:
			var wall_motion := _wall_direction(space,start,requested_horizontal,distance,p,tuning,contact_normal)
			if not wall_motion.is_empty():
				var constrained: Vector3 = wall_motion.direction
				var scale: float = minf(motion_scale,constrained.length())
				# Preserve a reachable approach prefix when every component is
				# blocked; probing a wall ahead must not stop the body short of it.
				if scale > 0.000001 and constrained.normalized().dot(horizontal) < 0.9999:
					budget *= scale/motion_scale
					motion_scale = scale
					horizontal = constrained.normalized()
					blocked_redirects += 1
					collisions += 1
					continue
		if blocked and not stepped and candidate.distance_to(start) <= p.margin*3.0:
			var wall := Vector3(contact_normal.x,0,contact_normal.z)
			var along_wall: Vector3 = requested_horizontal.slide(wall.normalized()) if wall.length_squared() > 1e-12 else Vector3.ZERO
			if along_wall.dot(requested_horizontal) < 0.000001: along_wall = Vector3.ZERO
			# A zero-length blocked prefix cannot leave valid ground. Resolve
			# its wall constraint before probing an unreachable destination.
			if along_wall.length_squared() < 1e-12:
				collisions += 1
				break
			if blocked_redirects < 4 and along_wall.normalized().dot(horizontal) < 0.9999:
				var scale: float = minf(motion_scale,along_wall.length())
				budget *= scale/motion_scale
				motion_scale = scale
				horizontal = along_wall.normalized()
				blocked_redirects += 1
				collisions += 1
				continue
		if deferred_support and not stepped:
			target_support = _ground_support(space,candidate,p,tuning,tuning.step_down+tuning.contact_gap*2,float(support.get("support_ny",1.0)))
		if target_support.ok and support.ground_y-target_support.ground_y > tuning.step_down+0.00001:
			handoff_pending = true
			break
		if not target_support.ok:
			contact_reason = "target_"+str(target_support.get("reason","support_missing"))
			# A walk-off prefix needs the same current NPC occupancy proof as
			# supported ground and subsequent air travel, before native snapshots
			# necessarily contain the NPCs moved earlier in this packet.
			if not _current_actor_route(_shape.shape,start,candidate,p.margin):
				contact_reason = "actor_occupied"; collisions += 1; break
			# A swept unsupported prefix is real departure, not a blocked ground
			# frame whose zero average velocity can strand the player on the rim.
			# Keep the last performed fragment's velocity at the support boundary.
			if _clear_route(space,start,candidate,p) and candidate.distance_to(start) > 0.00000001:
				_actor.position = candidate
				takeoff_velocity = (candidate-start)*(raw.velocity.length()*motion_scale/distance)
				surface_distance += minf(candidate.distance_to(start),distance)
				budget -= distance
			handoff_pending = true
			break
		var before_following := candidate
		if not stepped:
			var following := _follow_ground_route(space,candidate,p,tuning,target_support)
			if not following.ok:
				if following.kind == "unsafe_drop": handoff_pending = true
				else: contact_reason = "follow_clearance"
				break
			candidate = following.position
			target_support = following.support
		var connector_motion: bool = not stepped and (support.get("connector",false) or target_support.get("connector",false))
		var slope_motion: bool = not stepped and (support.has("tangent_normal") or target_support.has("tangent_normal"))
		if slope_motion and candidate.y < before_following.y and (leaving_step or (target_support.has("step_away") and horizontal.dot(target_support.step_away) > 0.000001)):
			# Keep the qualified across and down sweeps. A shorter diagonal
			# can cut straight through the lip. Only the tangent is voluntary.
			slope_motion = false
		if (connector_motion or slope_motion) and candidate.distance_to(start) > distance+(0.0 if connector_motion else 0.00001):
			# Following a continuous incline consumes the same gait budget
			# as the tangent. Recheck the shortened chord independently.
			var bounded := start+(candidate-start).limit_length(distance)
			if ground_sample != null and ground_sample.has("detail"): ground_sample.detail.append(["bounded",before_following,candidate,bounded,slope_motion,connector_motion])
			if not _clear_route(space,start,bounded,p): break
			var bounded_support := _ground_support(space,bounded,p,tuning,tuning.contact_gap*3,minf(float(support.get("support_ny",1.0)),float(target_support.get("support_ny",1.0))))
			if not bounded_support.ok:
				handoff_pending = true
				contact_reason = "bounded_connector_support" if connector_motion else "bounded_slope_support"
				break
			candidate = bounded
			target_support = bounded_support
		# A new steep contact cannot turn a wall into uphill ground.
		if not _walkable(target_support.normal,tuning) and candidate.y > start.y+0.00001 and not target_support.get("connector",false):
			contact_reason = "ordinary_uphill_restricted"
			break
		# NPC MOVE precedes player MOVE in this interval. Its newly committed
		# transforms may not yet be in Godot's physics query snapshot. Reject an
		# occupied ground fragment without committing it or creating activity debt.
		var enemies: Variant = core.get("enemies") if core != null else null
		if is_instance_valid(enemies) and is_instance_valid(enemies.get("placement")) and not enemies.placement.ground_route_clear(_actor_scope,_state.ticket,start,candidate,_shape.shape.height,_shape.shape.radius,p.margin):
			contact_reason = "actor_occupied"; collisions += 1; break
		if stepped:
			_actor.position = candidate # All three full-shape route fragments qualified.
			steps += 1
		else:
			# Commit the qualified across/follow route, not a different diagonal
			# motion through its corner. A second solver's recovery could otherwise
			# leave the capsule overlapping a tall stair lip after a valid sweep.
			# Unblocked across motion and following/bounded motion were already
			# checked above. Only a shortened collision prefix needs this check.
			if blocked and not _clear_route(space,start,before_following,p):
				contact_reason = "collision_prefix_clearance"
				break
			_actor.position = candidate
		var next_scale := motion_scale
		if blocked and not stepped:
			collisions += 1
			var wall := Vector3(contact_normal.x,0,contact_normal.z)
			if wall.length_squared() > 1e-12 and requested_horizontal.dot(wall) < -0.000001:
				var projected := requested_horizontal.slide(wall.normalized())
				next_scale = minf(motion_scale,projected.length())
				horizontal = projected.normalized()
		var performed: float = _actor.position.distance_to(start)
		if performed < 0.00000001:
			if blocked and horizontal.length_squared() > 1e-12 and absf(horizontal.dot(tangent.normalized())) < 0.9999:
				budget -= distance
				budget *= next_scale/motion_scale
				motion_scale = next_scale
				continue
			break
		# Count only the swept prefix of voluntary surface motion. A blocked
		# incline cannot retain the requested, unperformed vertical component.
		var intended_horizontal := Vector2(tangent.x,tangent.z)
		var actual_horizontal := Vector2(_actor.position.x-start.x,_actor.position.z-start.z)
		var fraction: float = clampf(actual_horizontal.dot(intended_horizontal)/maxf(1e-20,intended_horizontal.length_squared()),0,1)
		var performed_surface := tangent*fraction
		if connector_motion or slope_motion: performed_surface = _actor.position-start
		takeoff_velocity = performed_surface*(raw.velocity.length()*motion_scale/distance)
		stair_correction += _actor.position.y-start.y-performed_surface.y
		# Float32 committed positions can exceed an exact fragment by a few
		# micrometres. Activity cannot receive more than the consumed gait budget;
		# independent fixtures also bound the actual physical displacement.
		surface_distance += minf(performed_surface.length(),distance)
		budget -= distance
		budget *= next_scale/motion_scale
		motion_scale = next_scale
		support = target_support
		if horizontal.length_squared() < 1e-12: break
	if ground_sample != null:
		ground_sample.end = Time.get_ticks_usec()
		ground_sample.steps = steps
		ground_sample.collisions = collisions
		ground_sample.redirects = blocked_redirects
	var travel := _actor.position-motion_start
	_actor.velocity = travel/raw.delta
	_actor.basis = Basis.looking_at(raw.forward,Vector3.UP)
	_state.position = _actor.position
	_state.physical.velocity = _actor.velocity
	_state.forward = raw.forward
	if handoff_pending:
		air.begin(_actor.position.y-checked.height*0.5,Vector3(takeoff_velocity.x,0,takeoff_velocity.z),{"kind":"walk-off"})
		_actor.velocity = air.velocity
		_publish_air()
	_ground_sequence = raw.sequence
	# A nonlethal source packet is consumed at commit. The coordinator
	# retains its private sample for the support join, not in player results.
	var reported := checked
	if checked.has("mechanism") and checked.mechanism.packet.sample.get("family") == "source-mesh-group":
		reported = checked.duplicate()
		reported.mechanism = checked.mechanism.duplicate()
		reported.mechanism.erase("packet")
	var result := {"ok":true,"session":raw.session,"sequence":raw.sequence,"position":_actor.position,"base":_actor.position-Vector3.UP*checked.height*0.5,"posture":reported.duplicate(true),"requested_displacement":raw.velocity*raw.delta,"voluntary_displacement":travel,"passive_displacement":Vector3.ZERO,"actual_metres_per_second":surface_distance/raw.delta,"surface_distance":surface_distance,"stair_correction":stair_correction,"contact_reason":contact_reason,"collisions":collisions,"steps":steps,"placement_serial":_serial,"handoff_pending":handoff_pending,"unsupported_remainder":horizontal*budget if handoff_pending else Vector3.ZERO}
	result.support_hint_ny = float(support.get("support_ny",1.0))
	result.passive_displacement = passive
	result.mechanism = reported.get("mechanism",{}).duplicate(true)
	result.mechanism_failure = mechanism_failure
	if checked.has("mechanism") and not handoff_pending:
		var actual_support := _ground_support(space,_actor.position,p,tuning,tuning.contact_gap*3,float(support.get("support_ny",1.0)))
		result.mechanism_support_collider = int(actual_support.get("collider",0))
		result.mechanism_supported = actual_support.get("ok",false) and not owner.mechanisms.member_for_collider(checked.mechanism.packet.sample,result.mechanism_support_collider).is_empty()
	_ground_last = {"request":raw.duplicate(true),"result":result.duplicate(true)}
	_committing = false
	return result

## Ordered by the coordinator after swept flight, before performed-work capture.
## This is the same capsule, never an independent mechanism collision callback.
func commit_air_mechanism(owner: RefCounted, scope: String, packet: Dictionary, tuning: Dictionary) -> Dictionary:
	if _committing or _ground_owner == null or _ground_owner.get_ref() != owner or scope != _actor_scope: return {"ok":false,"reason":"Current coordinated air mechanism authority required."}
	var checked := prepare_flight_posture(owner,scope,tuning,packet) if _state.physical.mode=="levitation" else prepare_ground_posture(owner,scope,_state.get("desired_posture",_state.physical.posture),tuning,packet)
	if not checked.ok: return checked
	var plan: Dictionary = checked.mechanism
	_committing = true
	var acknowledgment_pending := false
	if not plan.lethal:
		var committed: Dictionary = owner.mechanisms.commit(packet.sample)
		if _actor_scope != scope or core.snapshot().session != scope or not is_instance_valid(_actor):
			_committing = false
			return {"ok":false,"retired":true,"reason":"Air mechanism scope retired during commitment."}
		if not committed.ok:
			_committing = false
			return committed
		acknowledgment_pending = committed.get("receipt_pending",false)
	if _shape.shape.height != checked.height:
		var dimensions: Dictionary = _receipts[_state.handoff_id].policy.duplicate()
		dimensions.height = checked.height
		_shape.shape = _capsule(dimensions)
	_actor.position = checked.position
	_state.shape.height = checked.height
	_state.physical.posture = checked.actual
	_state.desired_posture = checked.desired
	_state.pending_stand = checked.pending_stand
	var reasons: Dictionary = _state.get("forced_posture",{}).duplicate(true)
	if plan.forced: reasons[packet.sample.source] = "crouched"
	else: reasons.erase(packet.sample.source)
	_state.forced_posture = reasons
	if plan.attached:
		owner.view.carry_yaw(scope,plan.yaw)
		_actor.basis = Basis(Vector3.UP,plan.yaw)*_actor.basis
		_state.forward = -_actor.basis.z
	var base: Vector3 = _actor.position-Vector3.UP*checked.height*0.5
	if air.airborne: air.observe(base.y)
	_publish_air()
	owner.climbing.revalidate_external_motion(checked,plan.passive)
	if _actor_scope != scope or not is_instance_valid(_actor):
		_committing = false
		return {"ok":false,"retired":true,"reason":"Source push scope retired during climb revalidation."}
	if owner.climbing.state.mode in ["secure","slipping"]: _state.physical.mode = "climbing" if owner.climbing.state.mode == "secure" else "slipping"
	elif owner.climbing.state.mode in ["rappel","top-out"]: _state.physical.mode = "rappel"
	var support: Dictionary = {}
	if not air.airborne:
		var support_policy: Dictionary = _receipts[_state.handoff_id].policy.duplicate()
		support_policy.margin = tuning.motion_margin
		support = _ground_support(_actor.get_world_3d().direct_space_state,_actor.position,support_policy,tuning,tuning.contact_gap*3)
	_committing = false
	return {"ok":true,"position":_actor.position,"base":base,"posture":checked,"passive":plan.passive,"mechanism":plan,"mechanism_support_collider":int(support.get("collider",0)),"mechanism_supported":support.get("ok",false) and not owner.mechanisms.member_for_collider(packet.sample,int(support.get("collider",0))).is_empty(),"mechanism_failure":"Mechanism acknowledgment pending; performed air push retained." if acknowledgment_pending else ""}

## Geometry-safe view-origin proposal. A near-plane enclosing sphere is swept
## from the validated actual eye; only its clear prefix may be presented.
func ground_view_route(owner: RefCounted, start: Vector3, target: Vector3, radius: float) -> bool:
	return ground_view_fraction(owner,start,target,radius) >= 1.0

## Read-only enclosing-sphere clearance. No physical pose is modified.
func ground_view_fraction(owner: RefCounted, start: Vector3, target: Vector3, radius: float) -> float:
	if _ground_owner == null or _ground_owner.get_ref() != owner or not is_instance_valid(_actor): return 0.0
	var sphere := SphereShape3D.new()
	sphere.radius = radius
	var space := _actor.get_world_3d().direct_space_state
	var p := {"margin":0.001}
	if not _volume(space,sphere,start,p): return 0.0
	var motion := target-start
	if motion.length_squared() < 1e-20: return 1.0
	var query := _query(sphere,start,p.margin); query.motion = motion
	var cast := space.cast_motion(query)
	if cast.size() != 2: return 0.0
	var fraction: float = clampf(cast[0],0,1)
	if fraction < 1.0: fraction = maxf(0,fraction-p.margin/motion.length())
	var end := start+motion*fraction
	if _volume(space,sphere,end,p):
		# The initial sphere is clear in this same synchronous stock query.
		# Only an identical end can use the full cast. A clipped/rounded prefix
		# gets its own sweep, and custom providers retain the independent route.
		if prepared_player_queries():
			if (fraction == 1.0 and end == target) or _route_from_clear_start(space,sphere,start,end,p): return fraction
		elif _route(space,sphere,start,end,p): return fraction
	var clear := 0.0; var blocked := fraction
	for probe in 12:
		var middle := (clear+blocked)*0.5
		var candidate := start+motion*middle
		if _volume(space,sphere,candidate,p) and _route(space,sphere,start,candidate,p): clear = middle
		else: blocked = middle
	return clear

func snapshot() -> Dictionary:
	if not _provisional.is_empty() and core.world.crossing.phase() == "constructing":
		return _provisional.state.duplicate(true)
	return _state.duplicate(true)

func placement_ready(layout_ticket: Dictionary, session: String) -> bool:
	if _state.get("intent") == "native": return persistence.placement_ready(layout_ticket,session)
	if not is_instance_valid(_actor) or _state.get("ticket") != layout_ticket or _state.get("session") != session: return false
	var value: Dictionary = assembly.marker_candidate(layout_ticket,_state.route,0)
	if value.get("handoff_id") != _state.handoff_id: return false
	var receipt: Dictionary = _receipts[_state.handoff_id]
	var checked := validate(value,receipt.physical,receipt.policy)
	return checked.get("kind") in ["exact","corrected"] and checked.position == _state.position

func _current(value: Dictionary) -> bool:
	if assembly == null or core == null or not value.get("route_intent_bound",false): return false
	if not value.get("ticket") is Dictionary or not value.get("route") is String or not value.get("handoff_id") is String: return false
	return assembly.marker_candidate(value.ticket,value.route,0) == value

func _result(value: Dictionary, reason: String) -> Dictionary:
	return {"kind":"rejected","reason":reason,"handoff_id":value.get("handoff_id",""),"marker":value.marker.duplicate(true) if value.get("marker") is Dictionary else {},"frame":value.get("frame","")}

## A replaceable resolved policy is captured per query, never read during commit.
## Dimensions are metres; offsets are in doorway-inward/right/up coordinates.
func baseline_policy() -> Dictionary:
	return Policy.resolved(Policy.baseline())

func policy_valid(p: Dictionary) -> bool:
	return Policy.reason(p).is_empty()

func _capsule(p: Dictionary) -> CapsuleShape3D:
	var shape := CapsuleShape3D.new()
	shape.radius = p.radius
	shape.height = p.height
	return shape

func _query(shape: Shape3D, position: Vector3, margin: float) -> PhysicsShapeQueryParameters3D:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY,position)
	query.margin = margin
	query.collision_mask = 0xffffffff
	if is_instance_valid(_actor): query.exclude = [_actor.get_rid()]
	return query

## A platform can pass through a bat. Its rider still needs a clear capsule.
## Replace lagging Jolt proxies only after proving the current MOVE corridor.
func rider_clearance(query: PhysicsShapeQueryParameters3D, target: Vector3) -> bool:
	var shape: CapsuleShape3D = query.shape
	if not _current_actor_route(shape,query.transform.origin,target,query.margin): return false
	var enemies: Variant = core.get("enemies") if core != null else null
	var residents: Node = enemies.get("placement") if is_instance_valid(enemies) else null
	if is_instance_valid(residents) and residents.has_method("exclude_enemies") and _state.has("ticket"):
		var excluded := query.exclude
		if residents.exclude_enemies(_actor_scope,_state.ticket,excluded): query.exclude = excluded
	return true

func _current_actor_volume(shape: CapsuleShape3D, position: Vector3, margin: float) -> bool:
	return _current_actor_route(shape,position,position,margin)

func _current_actor_route(shape: CapsuleShape3D, from: Vector3, to: Vector3, margin: float) -> bool:
	var enemies: Variant = core.get("enemies") if core != null else null
	if not is_instance_valid(enemies) or not is_instance_valid(enemies.get("placement")) or not _state.has("ticket"): return true
	return enemies.placement.ground_route_clear(_actor_scope,_state.ticket,from,to,shape.height,shape.radius,margin)

func _volume(space: PhysicsDirectSpaceState3D, shape: Shape3D, position: Vector3, p: Dictionary) -> bool:
	if ground_sample != null: ground_sample.volumes += 1
	var query := _query(shape,position,p.margin)
	var enemies: Variant = core.get("enemies") if core != null else null
	var residents: Node = enemies.placement if is_instance_valid(enemies) and is_instance_valid(enemies.get("placement")) else null
	if not shape is CapsuleShape3D or residents == null or not _state.has("ticket"):
		return space.intersect_shape(query,1).is_empty()
	# Posture and committed ground routes separately check the current registry.
	# Here only an actual query hit needs resolution; do not rescan every resident
	# for each floor/clearance subquery. Unknown/static bodies remain solid.
	while true:
		var hits := space.intersect_shape(query,1)
		if hits.is_empty(): return true
		if not residents.current_body(_actor_scope,_state.ticket,hits[0].collider): return false
		if residents.current_body_overlaps(_actor_scope,_state.ticket,hits[0].collider,shape,position,float(p.margin)): return false
		if query.exclude.has(hits[0].rid): return false
		var excluded := query.exclude; excluded.append(hits[0].rid); query.exclude = excluded
	return false

func _support(space: PhysicsDirectSpaceState3D, shape: Shape3D, position: Vector3, p: Dictionary) -> Dictionary:
	var q := _query(shape,position,p.margin)
	q.motion = Vector3.DOWN*p.support_depth
	var fractions := space.cast_motion(q)
	if fractions.size() != 2 or fractions[0] >= 1.0: return {"ok":false,"reason":"missing_ground"}
	q.transform.origin += q.motion*fractions[1]
	q.motion = Vector3.ZERO
	var contact := space.get_rest_info(q)
	if contact.is_empty(): return {"ok":false,"reason":"missing_ground_contact"}
	if contact.normal.dot(Vector3.UP) < cos(deg_to_rad(p.max_slope_degrees)): return {"ok":false,"reason":"unsupported_slope"}
	return {"ok":true,"normal":contact.normal,"distance":p.support_depth*fractions[0]}

func _side(value: Dictionary, position: Vector3, radius: float) -> bool:
	if value.get("desired_context",{}).get("doorway_side") == "marker": return true
	# Preserve the entire shape on the declared side of the bound door plane.
	var door: Dictionary = value.exit if value.desired_context.doorway_side == "interior" else value.entrance
	var normal: Vector3 = door.normal
	return (position-door.position).dot(normal) >= radius

## Conservative correction route: full-shape sweep from a clear exact pose.
## An initially overlapping volume cannot be certified as an escape corridor.
func _route(space: PhysicsDirectSpaceState3D, shape: Shape3D, start: Vector3, target: Vector3, p: Dictionary) -> bool:
	if not _volume(space,shape,start,p): return false
	return _route_from_clear_start(space,shape,start,target,p)

func _route_from_clear_start(space: PhysicsDirectSpaceState3D, shape: Shape3D, start: Vector3, target: Vector3, p: Dictionary) -> bool:
	var q := _query(shape,start,p.margin)
	q.motion = target-start
	var fractions := space.cast_motion(q)
	return fractions.size() == 2 and fractions[0] >= 1.0

func validate(value: Dictionary, physical: Dictionary, policy: Dictionary = {}) -> Dictionary:
	var failed := _result(value,"stale")
	if not _current(value): return failed
	if not value.ticket.request.core_ticket.is_empty() and not core.require_placement(value.ticket.request.core_ticket,value.ticket): return _result(value,"placement_operation_conflict")
	var marker: bool = value.get("route_kind") in ["opening","general","named","doorway"] and value.get("pose_kind") == "source-marker-anchor" and value.get("desired_context",{}).get("doorway_side") == "marker"
	if value.get("frame") != Frame.FRAME or not value.has("desired_context") or (not marker and not value.has("exit")): return _result(value,"unsupported_context")
	if not value.forward.is_finite() or absf(value.forward.length()-1.0) > 0.000001 or absf(value.forward.y) > 0.000001: return _result(value,"unsupported_facing")
	# Missing advanced owners never turn saved/falling/effect state into standing.
	if physical != {"intent":"doorway","mode":"standing","transport":"foot","effects":[],"fall_history":{},"velocity":Vector3.ZERO,"posture":"standing"}: return _result(value,"physical_owner_unavailable")
	var p: Dictionary = Policy.resolved(value.get("placement_policy",{}) if policy.is_empty() else policy)
	if not policy_valid(p): return _result(value,"invalid_policy")
	if marker and p.anchor_mode != "sole": return _result(value,"marker_sole_policy_required")
	var space: PhysicsDirectSpaceState3D = assembly.placement_space(value.ticket)
	if space == null: return _result(value,"physics_unavailable")
	var shape := _capsule(p)
	# Source marker is a sole anchor. Exterior anchors are door-centre-height;
	# recover their explicitly declared floor reference before adding half-height.
	var sole: Vector3 = value.position
	if value.pose_kind == "authored-doorway-anchor":
		var floor_height := INF
		for point: Vector3 in value.entrance.points: floor_height = minf(floor_height,point.y)
		sole.y = floor_height
	var normal: Vector3 = value.forward if marker else (value.exit.normal if value.desired_context.doorway_side == "interior" else value.entrance.normal)
	if absf(normal.y) > 0.000001: return _result(value,"unsupported_door_orientation")
	var right := normal.cross(Vector3.UP).normalized()
	if right.length() < 0.99: return _result(value,"unsupported_door_orientation")
	var anchor_adjustment := Vector3.ZERO
	if p.anchor_mode == "door-aperture-clearance":
		var door: Dictionary = value.exit if value.desired_context.doorway_side == "interior" else value.entrance
		var low := INF
		var high := -INF
		for point: Vector3 in door.points:
			low = minf(low,point.dot(right))
			high = maxf(high,point.dot(right))
		var clearance: float = p.radius+p.margin*2
		if high-low < clearance*2: return _result(value,"aperture_too_narrow")
		anchor_adjustment = right*(clampf(sole.dot(right),low+clearance,high-clearance)-sole.dot(right))
		if anchor_adjustment.length() > p.max_distance: return _result(value,"anchor_conversion_bound")
		sole += anchor_adjustment
	if value.get("classic_threshold",false):
		# MAPDITEM Start flats can float above their floor. Project at the
		# exact marker XZ (outside, the selected front-face offset). This
		# converts the anchor only. Capsule, side, route and support checks
		# below still apply. Never cross an intervening floor to find a fit.
		var ray := PhysicsRayQueryParameters3D.create(sole+Vector3.UP*0.25,sole-Vector3.UP*2.0,1)
		var floor_hit := space.intersect_ray(ray)
		if floor_hit.is_empty() or floor_hit.normal.y < cos(deg_to_rad(p.max_slope_degrees)):
			return _result(value,"unsupported_classic_threshold")
		anchor_adjustment.y = floor_hit.position.y-sole.y
		sole.y = floor_hit.position.y
	var exact: Vector3 = sole+Vector3.UP*(p.height*0.5+p.margin*2)
	var candidates: Array[Vector3] = [exact]
	for offset: Vector3 in p.offsets: candidates.append(exact+right*offset.x+normal*offset.y+Vector3.UP*offset.z)
	var attempts: Array = []
	for index in candidates.size():
		var position := candidates[index]
		var reason := ""
		if not Frame.bounded(position): reason = "coordinate_extent"
		elif not _side(value,position,p.radius+p.margin): reason = "doorway_side"
		elif not _volume(space,shape,position,p): reason = "shape_overlap"
		elif index > 0 and not _route(space,shape,exact,position,p): reason = "blocked_route"
		var support := {}
		if reason.is_empty():
			support = _support(space,shape,position,p)
			if not support.ok: reason = support.reason
		attempts.append({"index":index,"position":position,"reason":reason})
		if not reason.is_empty(): continue
		if not _current(value): return failed
		return {"kind":"exact" if index == 0 else "corrected","handoff_id":value.handoff_id,"marker":value.marker.duplicate(true),"frame":Frame.FRAME,"position":position,"forward":value.forward,"physical":physical.duplicate(true),"policy":p,"attempts":attempts,"support":support,"anchor":value.position,"conversion":{"id":"sole-anchor-to-capsule-centre-v1","aperture_adjustment":anchor_adjustment,"half_height":p.height*0.5,"sole_margin":p.margin*2},"provenance":{"policy":p.id,"candidate":index,"displacement":position-exact,"attempts":attempts.duplicate(true)},"placement_committed":false}
	failed.reason = "candidate_budget_exhausted"
	failed.attempts = attempts
	return failed

## Commitment requires an activated receipt, fresh physics and a final access
## check. Validation-only callbacks are never allowed to publish physical state.
func commit(value: Dictionary, checked: Dictionary, access: Callable) -> Dictionary:
	if _committing or not _provisional.is_empty() or (core != null and core.has_method("crossing_current") and core.crossing_current(value.get("ticket",{}).get("request",{}).get("core_ticket",{}))): return _result(value,"commit_in_progress")
	_committing = true
	var result := _commit(value,checked,access)
	_committing = false
	return result

## Stage the actual player capsule for destination spawn tests. No signal may
## escape until WORLD, the visit owners and LOC are ready together.
func stage_crossing(owner: Object, value: Dictionary, checked: Dictionary) -> Dictionary:
	var ticket: Dictionary = value.get("ticket",{})
	if owner != core.world.crossing or not owner.activating(ticket.get("request",{}).get("core_ticket",{})) or not owner.owns_layout(ticket) or not _provisional.is_empty() or _committing or not is_instance_valid(_actor): return _result(value,"stale_crossing")
	_provisional = {"ticket":ticket,"state":_state,"receipts":_receipts,"serial":_serial,"transform":_actor.transform,"velocity":_actor.velocity,"shape":_shape.shape,"air":air,"ground_sequence":_ground_sequence,"ground_last":_ground_last.duplicate(true),"takeoff_sequence":_takeoff_sequence,"takeoff_receipt":_takeoff_receipt.duplicate(true)}
	_committing = true
	var result := _commit(value,checked,core.world.entry_access)
	_committing = false
	if not result.get("placement_committed",false): _provisional = {}
	return result

func crossing_pose_current(owner: Object, ticket: Dictionary) -> bool:
	if owner != core.world.crossing or _provisional.get("ticket") != ticket or _state.get("ticket") != ticket or _committing: return false
	return prepared_capsule_current(_state,_state.shape)

## Receipts alone cannot attest a body that crossed a physics frame. Check
## both the placed node and its actual collider before admitting the pose.
func prepared_capsule_current(pose: Dictionary, dimensions: Dictionary) -> bool:
	if not is_instance_valid(_actor) or not _actor.is_inside_tree() or _actor.collision_layer == 0: return false
	if not is_instance_valid(_shape) or _shape.disabled or _shape.get_parent() != _actor or not _shape.shape is CapsuleShape3D: return false
	if _actor.position != pose.position or _actor.velocity != Vector3.ZERO or not _actor.basis.is_equal_approx(Basis.looking_at(pose.forward,Vector3.UP)): return false
	return _shape.transform == Transform3D.IDENTITY and is_equal_approx(_shape.shape.height,dimensions.height) and is_equal_approx(_shape.shape.radius,dimensions.radius)

func finish_crossing(owner: Object, ticket: Dictionary, success: bool) -> bool:
	if owner != core.world.crossing or _provisional.get("ticket") != ticket or _committing: return false
	var source := _provisional
	_provisional = {}
	if success:
		_actor.reset_physics_interpolation()
		pose_committed.emit(snapshot())
	else:
		_state = source.state
		_receipts = source.receipts
		_serial = source.serial
		_actor.transform = source.transform
		_actor.velocity = source.velocity
		_shape.shape = source.shape
		air = source.air
		_ground_sequence = source.ground_sequence
		_ground_last = source.ground_last
		_takeoff_sequence = source.takeoff_sequence
		_takeoff_receipt = source.takeoff_receipt
	return true

func _commit(value: Dictionary, checked: Dictionary, access: Callable) -> Dictionary:
	if ((air.airborne and _provisional.is_empty()) or not air.pending.is_empty()) and _actor_scope == value.get("activation_session"): return _result(value,"unresolved_air_requires_explicit_owner_transfer")
	if not _current(value) or str(value.get("activation_session","")).is_empty(): return _result(value,"activation_pending_or_stale")
	if not core.layout_operation_owns(value.ticket.request.core_ticket): return _result(value,"original_operation_required")
	var key: String = value.handoff_id
	if checked.get("handoff_id") != key or checked.get("kind") not in ["exact","corrected"] or not checked.get("position") is Vector3: return _result(value,"invalid_validation")
	if _receipts.has(key):
		var receipt: Dictionary = _receipts[key]
		for field in ["kind","position","policy","physical"]:
			if checked.get(field) != receipt.get(field): return _result(value,"identity_reused_with_changed_placement")
		return receipt.duplicate(true)
	if not access.is_valid(): return _result(value,"access_provider_unavailable")
	# Tree notifications can reenter CORE. Allocate a dormant body before the
	# final callback/scope/physics checks, never inside the publication section.
	if not is_instance_valid(_actor):
		_actor = CharacterBody3D.new()
		_actor.collision_mask = 0xffffffff
		_actor_scope = value.activation_session
		_actor.name = "PlacementActor"
		_actor.collision_mask = 0xffffffff
		_shape = CollisionShape3D.new()
		_actor.add_child(_shape)
		add_child(_actor)
	if not _current(value): return _result(value,"stale")
	var allowed: Variant = access.call(value.duplicate(true))
	if not _current(value): return _result(value,"stale")
	if not allowed is Dictionary or not allowed.get("ok",false) or allowed.get("handoff_id") != key: return _result(value,"access_rejected")
	var fresh := validate(value,checked.get("physical",{}),checked.get("policy",{}))
	if fresh.get("kind") not in ["exact","corrected"] or fresh.position != checked.position: return _result(value,"physical_state_changed")
	if not _current(value) or not is_instance_valid(_actor): return _result(value,"stale")
	_shape.shape = _capsule(fresh.policy)
	_actor.position = fresh.position
	_actor.velocity = Vector3.ZERO
	_actor.basis = Basis.looking_at(fresh.forward,Vector3.UP)
	_serial += 1
	_ground_sequence = 0
	_ground_last.clear()
	air = preload("res://scripts/move/air_history.gd").new()
	_takeoff_sequence = 0
	_takeoff_receipt.clear()
	_state = {"serial":_serial,"session":value.activation_session,"ticket":value.ticket.duplicate(true),"handoff_id":key,"position":fresh.position,"forward":fresh.forward,"shape":{"radius":fresh.policy.radius,"height":fresh.policy.height},"physical":fresh.physical.duplicate(true),"desired_context":value.desired_context.duplicate(true),"entrance":value.get("entrance",{}).duplicate(true),"exit":value.get("exit",{}).duplicate(true),"return":value["return"].duplicate(true),"marker":value.marker.duplicate(true),"camera_reset_serial":_serial,"placement_committed":true,"destination_ready":false}
	_state.route = value.route
	fresh.placement_committed = true
	fresh.commit_serial = _serial
	_receipts = {key:fresh.duplicate(true)}
	if _provisional.is_empty(): pose_committed.emit(_state.duplicate(true))
	return fresh

func retire_scope(scope: String) -> void:
	if _actor_scope != scope: return
	_water_policies.clear(); _water_policy_source = 0; _water_policy_content = -1
	if is_instance_valid(_actor): _actor.free()
	_actor = null
	_shape = null
	_actor_scope = ""
	_provisional.clear()
	_state.clear()
	_receipts.clear()
	_ground_sequence = 0
	_ground_last.clear()
