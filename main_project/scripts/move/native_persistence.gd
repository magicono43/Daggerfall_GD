extends RefCounted
## MOVE's saved centre, active shape and fall history. Native pose validation is
## independent of doorway/marker selection and never invokes fresh arrival.
const VERSION := "movement-native-v6"
const SourceSupport = preload("res://scripts/move/source_support_native.gd")
const Context = preload("res://scripts/save/native_context.gd")
const Plain = preload("res://scripts/save/bounded_json.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
const E = preload("res://scripts/data/enemy_archetypes.gd")
const Air = preload("res://scripts/move/air_history.gd")
const NPCFalls = preload("res://scripts/move/npc_falls.gd")
const Policy = preload("res://scripts/data/placement_policy.gd")
const Frame = preload("res://scripts/data/layout_geometry_frame.gd")
const History = preload("res://scripts/move/native_history.gd")
const Climbing = preload("res://scripts/move/climbing.gd")
var _owner: WeakRef
var _ground: WeakRef
var _view: WeakRef
var _payload := {}
var _published := {}
var _placement := {}

func _init(owner: Node) -> void: _owner = weakref(owner)
func bind_collaborators(ground: RefCounted, view: RefCounted) -> void:
	_ground = weakref(ground); _view = weakref(view)
func restored_clock(scope: String) -> Dictionary:
	return _payload.get("ground",{}).get("clock",{}).duplicate(true) if _published.get("scope") == scope and _placement.get("scope") == scope else {}
func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"invalid_native_movement","reason":reason}

func save_revision(scope: String) -> String:
	var a: Node = _owner.get_ref()
	if a._actor_scope != scope: return ""
	var poses := {}
	for actor in a.core.enemies.placement._bodies:
		var body: Dictionary = a.core.enemies.placement._bodies[actor]
		if is_instance_valid(body.node): poses[actor] = [body.node.global_position,body.node.velocity,body.node.global_basis]
	var facing: Variant = _view.get_ref().facing if _view != null and _view.get_ref() != null else null
	var falls: RefCounted = a.core.movement.falls
	var descent: Dictionary = falls.native_rows()
	return str(hash([a._state,a.air.snapshot(),_ground.get_ref().climbing.state if _ground != null else {},poses,facing,descent]))

## A live LOC rebuild can preserve the existing physical pose only after the
## actual replacement collision passes this owner check. No spawn/arrival reset.
func adopt_local_geometry(owner: Object, scope: String, ticket: Dictionary) -> Dictionary:
	var a: Node = _owner.get_ref()
	var core: RefCounted = a.core
	if owner != core.provider or not core.snapshot().ready or core.busy() or core.gates.simulation() or scope != a._actor_scope or not is_instance_valid(a._actor): return fail("Current gated MOVE geometry adoption required.")
	var world: Dictionary = core.world.projection(scope)
	if not world.ok or ticket != core.world.native_layout_ticket(world.state.layout): return fail("Actual WORLD/LOC geometry binding required.")
	var ready: Dictionary = a.assembly.readiness(ticket)
	var policy: Dictionary = a._receipts[a._state.handoff_id].policy.duplicate(true)
	policy.height = a._shape.shape.height
	var space: PhysicsDirectSpaceState3D = a.assembly.placement_space(ticket)
	if not ready.get("collision_ready",false) or space == null or not a._volume(space,a._shape.shape,a._actor.position,policy) or (not a.air.airborne and not a._support(space,a._shape.shape,a._actor.position,policy).ok): return fail("Existing pose cannot adopt replacement collision.")
	var ground: RefCounted = _ground.get_ref() if _ground != null else null
	if ground != null and ground.climbing.active():
		if ground.climbing.state.mode not in ["secure","slipping"]: return fail("Finish current ledge positioning before geometry adoption.")
		var surface := preload("res://scripts/move/climb_surface.gd").new(a)
		policy.margin = ground.profile.surface.motion_margin
		surface.prepare(policy,ground.climbing.policy,ticket,ground.profile.surface)
		var held: Dictionary = ground.climbing.state.contact
		var contact: Dictionary = surface.probe(a._actor.position,-held.normal,held)
		if contact.is_empty() or contact.record != held.record or contact.definition != held.definition: return fail("Existing climbing support cannot adopt replacement collision.")
	a._state.ticket = ticket.duplicate(true)
	a._serial += 1
	a._state.serial = a._serial
	return {"ok":true,"position":Context.vector(a._actor.position)}

func save_capture(request: Dictionary) -> Dictionary:
	var a: Node = _owner.get_ref()
	if not a.core._save_capture: return fail("Actual SAVE capture fence required.")
	return capture_records(a.core.provider,request.get("session",""))

func capture_records(owner: Object, scope: String) -> Dictionary:
	var a: Node = _owner.get_ref()
	var core: RefCounted = a.core
	if owner != core.provider or not core.snapshot().ready or core.gates.simulation() or a._committing or scope != a._actor_scope or not is_instance_valid(a._actor) or _view == null or _view.get_ref() == null: return fail("Current gated settled physical MOVE boundary required.")
	var world: Dictionary = core.world.projection(scope)
	if not world.ok: return world
	var ground: RefCounted = _ground.get_ref()
	var source: RefCounted = SourceSupport.bridge(a,ground)
	if ground._busy or not ground._pending.is_empty() or not ground._after_pending.is_empty() or not ground._jump_debt.is_empty() or not ground.crush_pending.is_empty() or not ground.crush_outcomes.is_empty() or (ground.mechanisms.provider != null and source == null) or not ground._air_sources.is_empty() or (not ground._platform.is_empty() and source == null) or not ground.climbing.pending.is_empty() or ground.climbing.completion_pending or ground.climbing.state.mode in ["rappel","top-out"]: return fail("Movement work/support effects require settled qualified native providers; ledge positioning cannot save.")
	var policy: Dictionary = a._receipts.get(a._state.handoff_id,{}).get("policy",{}).duplicate(true)
	if policy.is_empty(): return fail("Original physical placement policy missing.")
	var offsets := []
	for offset: Vector3 in policy.offsets: offsets.append(Context.vector(offset))
	policy.offsets = offsets
	var facing: Dictionary = _view.get_ref().capture_facing(scope)
	if not facing.get("ok",false): return fail("Actual saved facing unavailable.")
	facing.erase("ok")
	var air: Dictionary = a.air.snapshot()
	air.velocity = Context.vector(air.velocity)
	var physical: Dictionary = a._state.physical.duplicate(true)
	physical.velocity = Context.vector(a._actor.velocity)
	var player := {"actor":core.player_actor,"position":Context.vector(a._actor.position),"forward":Context.vector(-a._actor.basis.z),"shape":{"radius":a._shape.shape.radius,"height":a._shape.shape.height},"facing":facing,"physical":physical,"air":air,"desired_posture":a._state.get("desired_posture",physical.posture),"pending_stand":a._state.get("pending_stand",false)}
	player.climb = Climbing.portable(ground.climbing.state)
	var npcs := {}
	for actor in core.enemies._actors:
		if core.enemies._defeated.has(actor): continue
		var body: Dictionary = core.enemies.placement._bodies.get(actor,{})
		if body.is_empty() or body.session != scope: return fail("Current NPC physical continuation required.")
		var pose: Dictionary = core.enemies.placement.sensory_pose(scope,actor,body.layout_ticket)
		if not pose.ok: return pose
		if pose.shape.height != float(Vector2(body.body.height,0).x): return fail("Temporary NPC clearance must settle before native capture.")
		var volume := PhysicsShapeQueryParameters3D.new(); volume.shape = body.motor._shape.shape; volume.transform.origin = pose.position; volume.margin = 0.0; volume.exclude = [body.node.get_rid()]
		var space: PhysicsDirectSpaceState3D = body.node.get_world_3d().direct_space_state
		if not space.intersect_shape(volume,1).is_empty():
			const Motor = preload("res://scripts/move/npc_kinematic_motor.gd")
			volume.exclude = volume.exclude + Motor.separating_members(a.assembly,body.layout_ticket,space,volume)
			if not space.intersect_shape(volume,1).is_empty() and not Motor.tiny_contacts(space,volume,0.001): return fail("NPC "+actor+" current capsule is not clear for native reconstruction.")
		npcs[actor] = {"position":Context.vector(pose.position),"forward":Context.vector(pose.forward),"velocity":Context.vector(body.node.velocity),"body":body.body.duplicate(true)}
		if not body.last.is_empty(): return fail("NPC physical movement delivery is unfinished: "+actor)
		if body.sequence != 0:
			# Capture is a settled owner boundary. The body retains only its current
			# sequence across load; actual pose/shape above are authoritative. An
			# earlier move result can precede a legitimate clearance resize.
			npcs[actor]["motion"] = {"schema":"npc-body-motion-v2","sequence":body.sequence}
	var payload := {"schema":VERSION,"layout":world.state.layout,"visit":world.state.area.get("visit",world.state.visit.id),"frame":Frame.FRAME,"policy":policy,"player":player,"npcs":npcs,"ground":{"sequence":ground._sequence,"jump_sequence":ground._jump_sequence,"landing_request":ground._landing_request.duplicate(true)}}
	if not core.movement.falls.active.is_empty():
		payload.npc_falls = core.movement.falls.native_capture()
	payload.ground.climb_policy = ground.climbing.policy.duplicate(true)
	payload.ground.traversal_policy = core.actors.definitions.query("move.traversal","policy","player").record.value.duplicate(true)
	payload.ground.climb_formula = core.formulas.persistence_compatibility([],["move.climbing-chance"])
	if source != null:
		var support: Dictionary = SourceSupport.capture(a,ground)
		if not support.ok: return support
		payload.ground.source_mechanism = support.state
	if ground.time_owner != null and ground.time_owner.has_method("native_capture"):
		var clock: Dictionary = ground.time_owner.native_capture(scope)
		if not clock.ok: return clock
		payload.ground.clock = clock.state
	payload = Plain.normalize(Context.rebind(History.encode(payload),scope,Context.SCOPE,core.actors.definitions.content_ticket(),0))
	var checked := save_validate(payload)
	return {"ok":true,"payload":payload,"labels":{}} if checked.ok else checked

func _air(value: Dictionary) -> Dictionary:
	var result: Dictionary = History.decode(value)
	result.velocity = Context.unpack(result.velocity)
	result.peak = float(result.peak); result.origin_y = float(result.origin_y)
	return result

func _portable_policy(value: Dictionary) -> Dictionary:
	var result: Dictionary = Policy.resolved(value)
	if result.is_empty(): return result
	var offsets := []
	for offset: Vector3 in result.offsets: offsets.append(Context.vector(offset))
	result.offsets = offsets
	return Plain.normalize(result)

## Optional extension of movement-native-v6. One shared policy for all
## airborne actors. The rules participant separately binds the formula hooks.
func _validate_npc_falls(value: Variant, poses: Dictionary) -> Dictionary:
	if not E.keys(value,["schema","policy","actors"]) or value.schema != NPCFalls.SAVE_SCHEMA or not value.actors is Dictionary or value.actors.is_empty():
		return fail("Complete current NPC fall state required.")
	var read: Dictionary = _owner.get_ref().core.actors.definitions.query("move.air","policy","player")
	if not read.ok or not N.equal_input(value.policy,read.record.value):
		return fail("Saved NPC fall policy differs from locked content.")
	var policy: Dictionary = read.record.value
	var terminal: float = policy.maximum_downward_speed*policy.metres_per_reference_unit
	for actor in value.actors:
		var row: Variant = value.actors[actor]
		var pose: Dictionary = poses.get(actor,{})
		if not E.keys(row,["peak","down_speed"]) or not pose.has("motion") or not E.number(pose.body.get("height"),0.1,3.0):
			return fail("NPC fall requires its living MOVE body and sequence.")
		var feet: float = pose.position[1]-float(pose.body.height)*0.5
		if not E.number(row.peak,feet-0.00001,Frame.MAX_LOCAL_METRES) or not E.number(row.down_speed,0,Vector2(terminal,0).x):
			return fail("Invalid NPC fall peak or downward speed.")
	return {"ok":true}

func save_validate(payload: Dictionary) -> Dictionary:
	if not Plain.plain(payload):
		var fields := []
		for field in payload:
			if not Plain.plain(payload[field]): fields.append(str(field))
		return fail("Non-portable native MOVE fields: "+str(fields))
	if payload.size() != 8+int(payload.has("npc_falls")) or payload.get("schema") != VERSION or payload.get("frame") != Frame.FRAME or not payload.get("layout") is String or not payload.get("visit") is String or payload.visit.is_empty(): return fail("Complete native movement frame/layout/visit required.")
	if not History.valid(payload): return fail("Invalid retained MOVE gait direction.")
	if not payload.get("player") is Dictionary or not payload.get("npcs") is Dictionary or not payload.get("ground") is Dictionary or not Policy.reason(payload.get("policy")).is_empty(): return fail("Complete saved player, policy and motion retention required.")
	var p: Dictionary = payload.player
	if p.size() != 10 or not p.get("actor") is String or not Context.finite_vector(p.get("position"),Frame.MAX_LOCAL_METRES) or not Context.finite_vector(p.get("forward"),1.0) or not p.get("shape") is Dictionary or not p.get("facing") is Dictionary or not p.get("physical") is Dictionary or not p.get("air") is Dictionary: return fail("Complete bounded native physical pose required.")
	var climb_policy: Dictionary = _owner.get_ref().core.actors.definitions.query("move.climb","policy","player")
	if not climb_policy.ok or not Climbing.valid(Climbing.runtime(p.get("climb")),climb_policy.record.value): return fail("Invalid current climbing state.")
	var climb: Dictionary = Climbing.runtime(p.climb)
	if not N.equal_input(payload.ground.get("climb_policy"),climb_policy.record.value) or not N.equal_input(payload.ground.get("climb_formula"),_owner.get_ref().core.formulas.persistence_compatibility([],["move.climbing-chance"])): return fail("Saved climbing tuning/formula selection differs from locked content.")
	if absf(Context.unpack(p.forward).length()-1.0) > 0.000001 or absf(float(p.forward[1])) > 0.000001: return fail("Saved physical facing must be horizontal and normalized.")
	if p.shape.size() != 2 or not E.number(p.shape.get("radius"),0.05,1.0) or not E.number(p.shape.get("height"),float(p.shape.radius)*2,3.0) or p.shape.radius != float(Vector2(payload.policy.radius,0).x): return fail("Invalid active saved collision shape.")
	if p.facing.size() != 3 or p.facing.get("version") != 1 or not E.number(p.facing.get("yaw"),-180,180) or not E.number(p.facing.get("pitch"),-89,89): return fail("Invalid saved view orientation.")
	var physical: Dictionary = p.physical
	if physical.size() != 7 or physical.get("mode") not in ["standing","airborne","climbing","slipping","levitation","swimming"] or physical.get("transport") != "foot" or physical.get("effects") != [] or physical.get("posture") not in ["standing","crouched","swimming"] or not physical.get("fall_history") is Dictionary or not Context.finite_vector(physical.get("velocity"),2000): return fail("Required movement mode/effects/support provider unavailable.")
	if (physical.mode == "climbing") != (climb.mode == "secure") or (physical.mode == "slipping") != (climb.mode == "slipping") or (not climb.mode.is_empty() and physical.posture != "standing"): return fail("Climbing mode and physical state disagree.")
	if p.desired_posture not in ["standing","crouched"] or typeof(p.pending_stand) != TYPE_BOOL or (p.pending_stand and (p.desired_posture != "standing" or physical.posture != "crouched")): return fail("Invalid retained desired posture.")
	var a: Node = _owner.get_ref()
	var input: Dictionary = a.assembly.layouts.location_inputs(a.assembly.registry,payload.layout)
	if not input.ok: return fail("Saved physical layout policy is unavailable.")
	var matched_policy: bool = N.equal_input(_portable_policy(input.data.get("location_assembly",{}).get("placement_policy",Policy.baseline())),payload.policy)
	# A review landing may publish a distinct bounded correction policy. Native
	# restore keeps that exact DATA policy and validates the saved pose; it never
	# chooses the landing or uses its arrival anchor as a replacement pose.
	for landing: Dictionary in input.data.get("arrivals",{}).get("landings",[]):
		if landing.has("placement_policy") and N.equal_input(_portable_policy(landing.placement_policy),payload.policy): matched_policy = true
	if not matched_policy: return fail("Saved physical placement policy differs from resolved DATA.")
	var height: float = payload.policy.height
	if physical.posture == "crouched":
		var ground: Dictionary = a.core.actors.definitions.query("move.ground","policy","player")
		if not ground.ok: return fail("Current crouch policy unavailable.")
		height = ground.record.value.surface.crouch_height
	var traversal_policy: Dictionary = a.core.actors.definitions.query("move.traversal","policy","player")
	if not traversal_policy.ok or not N.equal_input(payload.ground.get("traversal_policy"),traversal_policy.record.value): return fail("Required native traversal policy changed.")
	if physical.posture == "swimming": height = traversal_policy.record.value.swim_height
	if (physical.posture == "swimming") != (physical.mode == "swimming"): return fail("Swim shape requires its actual movement mode.")
	if p.shape.height != float(Vector2(height,0).x): return fail("Saved posture and collision height differ.")
	var protections := {"@move/climb":true} if climb.mode == "secure" else {}
	if physical.mode == "levitation": protections["@effect/levitation"] = true
	if physical.mode == "swimming": protections["@move/swimming"] = true
	if p.air.get("protections",{}).get("@effect/slow-fall",false): protections["@effect/slow-fall"] = true
	if not Context.finite_vector(p.air.get("velocity"),2000) or not Air.valid(_air(p.air)) or not p.air.pending.is_empty() or p.air.protections != protections or (physical.mode in ["airborne","climbing","slipping","levitation","swimming"]) != p.air.airborne: return fail("Invalid/unsupported retained air history or landing debt.")
	if climb.mode == "secure" and Context.unpack(p.air.velocity) != Vector3.ZERO: return fail("Secure grip cannot retain a passive fall velocity.")
	if climb.mode == "slipping":
		var normal: Vector3 = climb.contact.normal
		var expected := -normal.cross(Vector3.UP.cross(normal).normalized()).normalized()*float(climb.velocity)
		if Context.unpack(p.air.velocity).distance_to(expected) > 0.00001: return fail("Slip descent and current fall velocity disagree.")
	if p.air.airborne:
		if (climb.mode != "secure" and physical.velocity != p.air.velocity) or not N.equal_input(physical.fall_history,{"segment":p.air.segment,"peak":p.air.peak,"origin_y":p.air.origin_y,"protected":protections.keys()}): return fail("Air velocity or fall history differs from actual MOVE state.")
	elif not physical.fall_history.is_empty(): return fail("Grounded record carries unresolved fall history.")
	for pose in payload.npcs.values():
		if not pose is Dictionary or pose.size() != 4+int(pose.has("motion")) or not Context.finite_vector(pose.get("position"),Frame.MAX_LOCAL_METRES) or not Context.finite_vector(pose.get("forward"),1.0) or not Context.finite_vector(pose.get("velocity"),2000) or not pose.get("body") is Dictionary or pose.body.get("locomotion") not in ["ground","flying","swimming"] or pose.body.get("water") != ("required" if pose.body.locomotion == "swimming" else "dry"): return fail("Unsupported native NPC physical pose.")
		if absf(Context.unpack(pose.forward).length()-1.0) > 0.000001 or absf(float(pose.forward[1])) > 0.000001: return fail("Invalid saved NPC facing.")
		if pose.has("motion"):
			var m: Variant = pose.motion
			if not m is Dictionary or not preload("res://scripts/save/native_records.gd").shape(m,"npc-body-motion-v2",[],["sequence"]) or m.sequence < 1: return fail("Invalid native NPC physical sequence.")
	if payload.has("npc_falls"):
		var falling := _validate_npc_falls(payload.npc_falls,payload.npcs)
		if not falling.ok: return falling
	var g: Dictionary = payload.ground
	if g.size() != 6+int(g.has("clock"))+int(g.has("source_mechanism")) or not N.integer(g.get("sequence"),0,1000000000) or not N.integer(g.get("jump_sequence"),0,1000000000) or not g.get("landing_request") is Dictionary: return fail("Retained MOVE sequence and performed outcomes required.")
	if g.has("source_mechanism") and not SourceSupport.validate(g.source_mechanism): return fail("Invalid stable native mechanism/support state.")
	if g.has("clock"):
		var clock: Variant = g.clock
		if not clock is Dictionary or clock.size() != 5 or clock.get("schema") != "native-local-clock-v1" or not N.integer(clock.get("game"),0,9007199254740991) or not N.integer(clock.get("simulation"),0,9007199254740991) or not N.integer(clock.get("remainder_ns"),0,999) or not N.integer(clock.get("serial"),0,1000000000): return fail("Invalid retained native movement clock; integer-rate bridge requires a sub-microsecond remainder.")
	return {"ok":true}

func save_validate_links(payloads: Dictionary) -> Dictionary:
	var p: Dictionary = payloads.get("base/movement",{})
	var world: Dictionary = payloads.get("base/world",{})
	var chars: Dictionary = payloads.get("base/character",{})
	var npc: Dictionary = payloads.get("base/npc",{})
	if p.get("schema") != VERSION or p.layout != world.get("layout") or p.visit != world.get("area",{}).get("visit",world.get("visit",{}).get("id")) or p.player.actor != chars.get("player"): return fail("Required native WORLD/CHAR pose context differs.")
	var caps: Dictionary = preload("res://scripts/magic/traversal.gd").from_records(payloads.get("base/active-effects",{}).get("states",{}).get(p.player.actor,{}))
	if (p.player.air.protections.has("@effect/slow-fall") and not caps.slow_fall) or (p.player.physical.mode == "levitation" and not caps.levitation): return fail("Saved magical physical support requires its current source owner.")
	var activity: Dictionary = chars.records[p.player.actor].record.get("activity",{})
	if p.ground.has("clock") and (activity.get("interval_owner","") not in ["","native-local-motion"] or p.ground.clock.game != activity.get("game",chars.records[p.player.actor].record.progression.activity_baseline.instant*1000) or p.ground.clock.simulation != activity.get("simulation",0)): return fail("Saved movement clock differs from CHAR's performed activity.")
	if activity.get("interval_owner","") == "native-local-motion" and not p.ground.has("clock"): return fail("Required native movement clock is missing.")
	if int(activity.get("last_events",{}).get("jump",0)) > int(p.ground.get("jump_sequence",0)): return fail("Saved MOVE jump sequence would reuse an applied activity event.")
	for pair in [["climb-check","check_sequence"],["rappel-complete","rappel_sequence"]]:
		if int(activity.get("last_events",{}).get(pair[0],0)) != int(p.player.climb.get(pair[1],0)): return fail("Saved climbing practice cursor differs from settled CHAR.")
	var falling: Dictionary = p.get("npc_falls",{}).get("actors",{})
	var states: Dictionary = payloads.get("base/rules",{}).get("owners",{}).get("motion",{}).get("states",{})
	for actor in npc.get("actors",{}):
		if npc.get("defeated",{}).has(actor):
			if p.npcs.has(actor): return fail("Defeated NPC cannot have a live physical body.")
			continue
		if not p.npcs.has(actor): return fail("Living NPC lacks its saved MOVE pose.")
		var state: Dictionary = npc.records[npc.actors[actor]]
		if not N.equal_input(state.body,p.npcs[actor].body): return fail("NPC body shape differs from its saved construction.")
		var sequence: int = int(p.npcs[actor].get("motion",{}).get("sequence",0))
		var motion: Dictionary = states.get(actor,{})
		if int(motion.get("sequence",0)) != sequence: return fail("NPC AI/MOVE current sequence differs or is absent.")
		var airborne: bool = motion.get("result",{}).get("airborne",false) == true
		if airborne != falling.has(actor): return fail("NPC forced descent and physical continuation disagree.")
	for actor in p.npcs:
		if not npc.get("actors",{}).has(actor): return fail("Saved NPC pose has no registered actor.")
	return SourceSupport.validate_links(_owner.get_ref(),payloads)

func save_restore_dependencies(payload: Dictionary) -> Dictionary:
	var ids := [{"scope":"movement","kind":"body","id":payload.player.actor}]
	var refs := [{"participant":"base/character","scope":"character","kind":"actor","id":payload.player.actor},{"participant":"base/world","scope":"world","kind":"visit","id":payload.visit}]
	for actor in payload.npcs:
		ids.append({"scope":"movement","kind":"body","id":actor})
		refs.append({"participant":"base/npc","scope":"npc","kind":"actor","id":actor})
	return {"ok":true,"identities":ids,"references":refs,"later":[]}

func save_reconstruction_validate(packet: Dictionary) -> Dictionary:
	return {"ok":save_validate(packet.payload).ok,"request":packet,"phases":["hydrate","link","placement"]}

func save_reconstruct(packet: Dictionary) -> Dictionary:
	var a: Node = _owner.get_ref()
	if not a.core.reconstruction.participant_current(self,packet): return fail("Exact active MOVE reconstruction phase required.")
	if packet.phase == "hydrate":
		if is_instance_valid(a._actor): return fail("Native MOVE hydration requires clean physical scope.")
		var checked := save_validate(packet.payload)
		if not checked.ok: return checked
		_payload = packet.payload.duplicate(true)
		# The placement packet supplies the airborne rows directly. Do not
		# retain a second copy in the runtime binding after reconstruction.
		_payload.erase("npc_falls")
		_published = packet.ticket.duplicate(true)
		return {"ok":true,"request":packet,"identities":save_restore_dependencies(packet.payload).identities}
	if packet.phase == "link" and _published == packet.ticket:
		return {"ok":true,"request":packet,"linked":not a.core.world.native_layout_ticket(_payload.layout).is_empty() and a.core.actors.vital_projection(packet.ticket.scope,_payload.player.actor).ok}
	if packet.phase == "placement" and _published == packet.ticket:
		call_deferred("_place",packet.duplicate(true))
		return {"pending":true,"request":packet}
	return fail("Unsupported or unhydrated MOVE phase.")

func validate_pose(payload: Dictionary, ticket: Dictionary) -> Dictionary:
	var a: Node = _owner.get_ref()
	var ready: Dictionary = a.assembly.readiness(ticket)
	if not ready.get("activated",false) or not ready.get("collision_ready",false): return fail("Required actual activated collision unavailable.")
	var p: Dictionary = payload.player
	var policy: Dictionary = Policy.resolved(payload.policy)
	policy.height = p.shape.height
	var tuning := {}
	# A performed native-motion pose uses MOVE's published surface clearance,
	# not the larger doorway-entry clearance. Keep the saved placement policy
	# and its provenance intact; these are only collision/support query values.
	if payload.ground.has("clock"):
		var ground_policy: Dictionary = a.core.actors.definitions.query("move.ground","policy","player")
		if not ground_policy.ok: return fail("Required native surface policy unavailable.")
		tuning = ground_policy.record.value.surface.duplicate(true)
		policy.margin = tuning.motion_margin
		policy.max_slope_degrees = ground_policy.record.value.surface.support_degrees
	var shape: CapsuleShape3D = a._capsule(policy)
	var space: PhysicsDirectSpaceState3D = a.assembly.placement_space(ticket)
	if space == null: return fail("Required actual physics space unavailable.")
	var environment: Dictionary = a.assembly.actor_environment(ticket)
	if not environment.get("ok",false): return fail("Required native movement context unavailable.")
	var exact := Context.unpack(p.position)
	var landscape: RefCounted = a.assembly.terrain_owner(ticket) if a.assembly.has_method("terrain_owner") else null
	var wilderness: bool = landscape != null and not environment.bounds.has_point(exact)
	var forward := Context.unpack(p.forward)
	var right := forward.cross(Vector3.UP)
	var climb: Dictionary = Climbing.runtime(p.climb)
	var climb_settings: Dictionary = a.core.actors.definitions.query("move.climb","policy","player")
	var climb_surface := preload("res://scripts/move/climb_surface.gd").new(a)
	if not climb_settings.ok: return fail("Climbing geometry policy unavailable.")
	climb_surface.prepare(policy,climb_settings.record.value,ticket,tuning)
	var positions: Array[Vector3] = [exact]
	for offset: Vector3 in policy.offsets:
		if wilderness or p.physical.mode=="swimming": break # Neither a changed bed nor a neighboring pool can replace saved support.
		if not payload.ground.get("source_mechanism",{}).get("attachment",{}).is_empty(): continue # Exact saved relative support; no unrelated correction.
		if p.air.airborne and offset.z != 0.0: continue
		positions.append(exact+right*offset.x+forward*offset.y+Vector3.UP*offset.z)
	var attempts := []
	for index in positions.size():
		var position: Vector3 = positions[index]
		var extent := Vector3(policy.radius+policy.margin,policy.height*0.5+policy.margin,policy.radius+policy.margin)
		var reason := ""
		if p.physical.mode == "swimming":
			var wet: Dictionary = a.assembly.spatial_context(ticket,Frame.FRAME,position-Vector3.UP*float(p.shape.height)*0.5+Vector3.UP*0.02)
			if not wet.ok or wet.water.is_empty() or wet.water.surface-(position.y-float(p.shape.height)*0.5)<payload.ground.traversal_policy.exit_depth:
				reason = "saved_swimmer_missing_checked_water"
		if reason.is_empty() and not environment.bounds.encloses(AABB(position-extent,extent*2)) and (landscape == null or not landscape.covers(position,extent.x)): reason = "outside_saved_area"
		elif reason.is_empty() and not a._volume(space,shape,position,policy): reason = "shape_overlap"
		elif index > 0 and not a._route(space,shape,exact,position,policy): reason = "blocked_correction_route"
		elif not climb.mode.is_empty():
			var contact: Dictionary = climb_surface.probe(position,-climb.contact.normal,climb.contact)
			if contact.is_empty() or contact.record != climb.contact.record or contact.definition != climb.contact.definition or contact.point.distance_to(climb.contact.point) > climb_settings.record.value.reach or contact.normal.dot(climb.contact.normal) < 0.98: reason = "missing_or_changed_climbing_support"
		elif not p.air.airborne:
			var support: Dictionary = a._support(space,shape,position,policy) if tuning.is_empty() else a._ground_support(space,position,policy,tuning,maxf(float(policy.support_depth),float(tuning.contact_gap)*3.0),1.0,shape,ticket)
			if not support.ok: reason = "missing_ground:"+str(support.get("reason","unsupported"))
			elif not payload.ground.get("source_mechanism",{}).get("attachment",{}).is_empty():
				var source: Node = a.assembly.mechanism_owner()
				var key: String = payload.ground.source_mechanism.attachment.key
				if source == null or not source._states.has(key) or support.get("collider") != source._states[key].body.get_instance_id(): reason = "missing_exact_saved_mechanism_support"
		attempts.append({"index":index,"position":Context.vector(position),"reason":reason})
		if reason.is_empty(): return {"ok":true,"kind":"exact" if index == 0 else "corrected","position":Context.vector(position),"attempts":attempts,"displacement":Context.vector(position-exact)}
	return fail("Saved pose and declared local corrections exhausted. Exact pose: "+str(attempts[0].reason)+"; final candidate: "+str(attempts[-1].reason)+".").merged({"attempts":attempts})

func _place(packet: Dictionary) -> void:
	var a: Node = _owner.get_ref()
	var core: RefCounted = a.core
	if not core.reconstruction.participant_current(self,packet): return
	var ticket: Dictionary = core.world.native_layout_ticket(_payload.layout)
	var checked := validate_pose(_payload,ticket)
	if not checked.ok:
		core.reconstruction.complete(self,packet,checked.merged({"request":packet})); return
	var player: CharacterBody3D = CharacterBody3D.new()
	var collider := CollisionShape3D.new()
	player.add_child(collider)
	a.add_child(player) # Dormant shape while notifications can reenter CORE.
	if not core.reconstruction.participant_current(self,packet): player.free(); return
	var fresh := validate_pose(_payload,ticket)
	if not fresh.ok or fresh.position != checked.position:
		player.free(); core.reconstruction.complete(self,packet,fail("Saved pose changed during dormant-body creation.").merged({"request":packet})); return
	var p: Dictionary = _payload.player
	var policy: Dictionary = Policy.resolved(_payload.policy)
	var active: Dictionary = policy.duplicate(true); active.height = p.shape.height
	collider.shape = a._capsule(active)
	player.position = Context.unpack(fresh.position)
	player.basis = Basis.looking_at(Context.unpack(p.forward),Vector3.UP)
	player.velocity = Context.unpack(p.physical.velocity)
	a._actor = player; a._shape = collider; a._actor_scope = packet.ticket.scope
	a._serial += 1
	var handoff: String = "native-"+packet.ticket.id
	var physical: Dictionary = p.physical.duplicate(true); physical.velocity = player.velocity
	a._state = {"intent":"native","serial":a._serial,"session":packet.ticket.scope,"ticket":ticket.duplicate(true),"handoff_id":handoff,"position":player.position,"forward":Context.unpack(p.forward),"shape":p.shape.duplicate(true),"physical":physical,"desired_posture":p.desired_posture,"pending_stand":p.pending_stand,"desired_context":{"layout":_payload.layout,"visit":_payload.visit},"camera_reset_serial":a._serial,"placement_committed":true,"destination_ready":false}
	a._receipts[handoff] = {"kind":fresh.kind,"position":player.position,"policy":policy,"physical":physical.duplicate(true),"placement_committed":true,"provenance":fresh.duplicate(true)}
	a.air.restore(_air(p.air))
	a._ground_sequence = int(_payload.ground.sequence)
	a._takeoff_sequence = int(_payload.ground.jump_sequence)
	if _view == null or _view.get_ref() == null or not _view.get_ref().place_facing(packet.ticket.scope,p.facing,true):
		core.reconstruction.complete(self,packet,fail("Actual MOVE facing owner rejected saved orientation.").merged({"request":packet})); return
	# Body is committed but gameplay and input remain behind CORE's load holds.
	await a.get_tree().physics_frame
	if not core.reconstruction.participant_current(self,packet): return
	var airborne: Dictionary = packet.payload.get("npc_falls",{}).get("actors",{})
	for actor in _payload.npcs:
		var pose: Dictionary = _payload.npcs[actor]
		var state: Dictionary = core.enemies._residents[core.enemies._actors[actor]]
		var r := {"session":packet.ticket.scope,"operation":state.request.operation,"actor":actor,"content":packet.content,"layout_ticket":ticket.duplicate(true)}
		var sole := Context.unpack(pose.position)-Vector3.UP*(float(pose.body.height)*0.5+0.01)
		# Every native body is a saved current pose. Collision qualification must
		# not depend on retaining a completed move or having a nonzero cursor.
		var committed: Dictionary = core.enemies.placement.native_commit(self,packet,r,pose.body,sole,Context.unpack(pose.forward),true)
		if not committed.ok:
			core.reconstruction.complete(self,packet,fail("Saved NPC "+actor+" pose "+str(Context.unpack(pose.position))+" failed actual MOVE collision commitment: "+str(committed.get("kind","invalid"))+" / "+str(committed.get("reason",""))).merged({"request":packet})); return
		core.enemies.placement._bodies[actor].node.velocity = Context.unpack(pose.velocity)
		if pose.has("motion"):
			core.enemies.placement._bodies[actor].sequence = int(pose.motion.sequence)
			core.enemies.placement._bodies[actor].last = {} # Completed move delivery is never reconstructed.
		if airborne.has(actor):
			var restored: Dictionary = core.movement.falls.restore_placed(self,packet,actor)
			if not restored.ok:
				core.reconstruction.complete(self,packet,fail("Cannot resume saved fall for "+actor).merged({"request":packet}))
				return
	for actor in core.corpses._deaths:
		var corpse: Dictionary = core.enemies.placement.native_validate_corpse(self,packet,core.corpses._deaths[actor])
		if not corpse.ok:
			core.reconstruction.complete(self,packet,fail("Saved corpse pose failed actual MOVE/LOC support validation: "+str(corpse.get("kind","invalid"))).merged({"request":packet})); return
	_placement = packet.ticket.duplicate(true)
	var result := {"ok":true,"request":packet,"geometry":core.world.geometry(packet.ticket.scope),"placement":{"committed":true,"session":packet.ticket.scope,"position":fresh.position,"kind":fresh.kind,"provenance":fresh.duplicate(true)}}
	core.reconstruction.complete(self,packet,result)

func placement_ready(ticket: Dictionary, scope: String) -> bool:
	var a: Node = _owner.get_ref()
	return _placement.get("scope") == scope and a._actor_scope == scope and a._state.get("ticket") == ticket and is_instance_valid(a._actor) and a.assembly.readiness(ticket).get("collision_ready",false)

func bind_runtime(owner: Object, packet: Dictionary, clock: RefCounted, traits: RefCounted, restrictions: RefCounted) -> Dictionary:
	var a: Node = _owner.get_ref()
	var core: RefCounted = a.core
	if not core.completion.participant_current(owner,packet,"runtime") or _published != packet.ticket or _placement != packet.ticket or _ground == null or _ground.get_ref() == null: return fail("Exact placed native runtime required.")
	var ground: RefCounted = _ground.get_ref()
	var before: Dictionary = a.ground_context(packet.ticket.scope)
	var result: Dictionary = ground.bind(packet.ticket.scope,_payload.player.actor,clock,traits,restrictions)
	if not result.ok: return result
	if _payload.ground.has("source_mechanism"):
		var loc: Node = a.assembly.mechanism_owner()
		if loc == null or loc.motion_provider == null: return fail("Required native source motion bridge absent.")
		result = ground.bind_mechanism(loc.motion_provider,"source-mechanism-motion",loc.motion_provider.policy_id)
		if not result.ok: return result
	ground._sequence = int(_payload.ground.sequence)
	ground._jump_sequence = int(_payload.ground.jump_sequence)
	ground.climbing.state = Climbing.runtime(_payload.player.climb)
	for key in ["check_sequence","rappel_sequence"]: ground.climbing.state[key] = int(ground.climbing.state[key])
	ground._landing_request = History.decode(Context.rebind(_payload.ground.landing_request,Context.SCOPE,packet.ticket.scope,0,packet.content))
	result = ground.reset_after_load(packet.ticket.scope)
	if not result.ok or not N.equal_input(before,a.ground_context(packet.ticket.scope)): return fail("Native runtime binding changed physical pose or failed input reset.")
	if _payload.ground.has("source_mechanism"):
		result = SourceSupport.restore(a,ground,_payload.ground.source_mechanism)
		if not result.ok: return result
	return {"ok":true}
