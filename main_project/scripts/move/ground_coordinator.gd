extends RefCounted
## Session-scoped single ground coordinator. TIME/traits/restrictions are required
## explicit suppliers; stock entry does not invent their missing policies.
signal committed(result: Dictionary)
signal failed(result: Dictionary)
const Gait = preload("res://scripts/move/ground_gait.gd")
const Placement = preload("res://scripts/move/placement_authority.gd")
var gait := Gait.new()
var core: SessionLifecycle
var input: RefCounted
var view: RefCounted
var placement: Node3D
var scope := ""
var actor := ""
var time_owner: RefCounted
var traits_owner: RefCounted
var restriction_owner: RefCounted
var _trait_identity := ""
var _restriction_identity := ""
var _trait_snapshot: Dictionary = {}
var _restriction_snapshot: Dictionary = {}
var profile: Dictionary = {}
var _gait_profile: Dictionary = {}
var _content := -1
var _sequence := 0
var _pending: Dictionary = {}
var _after_pending: Dictionary = {}
var _attempted := false
var _must_settle := false
var _captured_revisions: Dictionary = {}
var _proof: Dictionary = {}
var _hold := 0
var _busy := false
var last: Dictionary = {}
var _formula_operation: Dictionary = {}
var _view_height := NAN
var _view_base_y := NAN
var _physical_base_y := NAN
var reason := "Ground interval/traits/restriction providers unavailable."
var air_policy: Dictionary = {}
var _jump_edge: Dictionary = {}
var _jump_sequence := 0 # Durable jump operation high-water, independent of input.
var _jump_input_sequence := 0 # Current binding's transient input replay fence.
var _jump_debt: Dictionary = {}
var _jump_proof: Dictionary = {}
var _landing_request: Dictionary = {}
var _landing_hold := 0
signal landed(outcome: Dictionary)
var _air_sources: Dictionary = {}
var _platform: Dictionary = {}
var _air_effect_snapshot: Dictionary = {}
var feedback := preload("res://scripts/move/movement_feedback.gd").new()
signal feedback_ready(session: String, policy: Dictionary)
signal presentation_reset(session: String, serial: int, cue_sequence: int)
var mechanisms := preload("res://scripts/move/mechanism_motion.gd").new()
var crush_pending: Dictionary = {}
var crush_outcomes: Dictionary = {}
var _crush_request: Dictionary = {}
var _crush_hold := 0
var _crush_sequence := 0
var _mechanism_hold := 0
var measure_source_motion := false # One current opt-in sample, never native/history.
var source_costs := {}
var climbing := preload("res://scripts/move/climbing.gd").new(self)
var traversal := preload("res://scripts/move/traversal_motor.gd").new(self)

func bind_mechanism(provider: RefCounted, source: String, definition: String) -> Dictionary:
	if _busy or not _pending.is_empty() or not crush_pending.is_empty() or not mechanisms.attachment.is_empty(): return {"ok":false,"reason":"Settled detached mechanism binding required."}
	return mechanisms.bind(core,scope,provider,source,definition)

## Narrow MOVE mode/provider handoff. The real specialist must attest successful
## control/entry; input requests alone never protect. No specialist is implemented.
func protection_transition(provider: RefCounted, r: Dictionary) -> Dictionary:
	if _busy or r.size() != 8 or r.get("session") != scope or not preload("res://scripts/mod/package_library.gd").valid_id(r.get("source")) or typeof(r.get("revision")) != TYPE_INT or r.revision < 1 or r.revision > 1000000000 or r.get("kind") not in ["climb","rappel","levitation","water"] or typeof(r.get("active")) != TYPE_BOOL or typeof(r.get("success")) != TYPE_BOOL or not r.get("evidence") is Dictionary or r.get("placement_serial") != placement.snapshot().get("serial"): return {"ok":false,"reason":"Complete current protection transition required."}
	if not core.activity_owner(scope,provider,r.source,"motion") or not provider.has_method("air_transition_current"): return {"ok":false,"reason":"Unbound MOVE protection provider."}
	var old: Dictionary = _air_sources.get(r.source,{})
	if not old.is_empty():
		if old.owner.get_ref() != provider or r.revision < old.request.revision or (r.revision == old.request.revision and r != old.request): return {"ok":false,"reason":"Changed/stale protection source."}
		if r == old.request: return old.result.duplicate(true)
	if _air_sources.size() >= 64 and old.is_empty(): return {"ok":false,"reason":"Protection retention exhausted."}
	_busy = true
	var valid: Variant = provider.air_transition_current(r.duplicate(true))
	_busy = false
	if typeof(valid) != TYPE_BOOL or not valid or not core.activity_owner(scope,provider,r.source,"motion"): return {"ok":false,"reason":"Protection attestation failed."}
	if not r.success: return {"ok":false,"reason":"Failed mode request does not protect."}
	if r.kind == "water" and r.active:
		var e: Dictionary = r.evidence
		if e.size() != 5 or typeof(e.get("entered")) != TYPE_BOOL or not e.entered or typeof(e.get("solid_first")) != TYPE_BOOL or e.solid_first or typeof(e.get("surface_only")) != TYPE_BOOL or typeof(e.get("sufficient_depth")) != TYPE_BOOL or not (e.surface_only or e.sufficient_depth) or not preload("res://scripts/mod/package_library.gd").valid_id(e.get("volume")): return {"ok":false,"reason":"Actual valid water entry without intervening solids required."}
	elif not r.evidence.is_empty(): return {"ok":false,"reason":"Unexpected protection evidence."}
	var body: Dictionary = placement.ground_context(scope)
	if not body.ok: return body
	placement.air.protection(r.source,r.active,body.position.y-placement.snapshot().shape.height*0.5)
	var result := {"ok":true,"active":r.active,"native_save_ready":false}
	_air_sources[r.source] = {"owner":weakref(provider),"request":r.duplicate(true),"result":result.duplicate(true)}
	return result

## Point velocity is linear + angular(rad/s) cross radius(m), sampled by the
## support owner. This is inheritance only, never platform carriage/crushing.
func platform_velocity(provider: RefCounted, r: Dictionary) -> Dictionary:
	if mechanisms.provider != null: return {"ok":false,"reason":"The current coordinated mechanism binding supplies actual support samples."}
	if _busy or r.size() != 9 or r.get("session") != scope or not preload("res://scripts/mod/package_library.gd").valid_id(r.get("source")) or not preload("res://scripts/mod/package_library.gd").valid_id(r.get("support")) or typeof(r.get("revision")) != TYPE_INT or r.revision < 1 or r.revision > 1000000000 or r.get("placement_serial") != placement.snapshot().get("serial") or not core.activity_owner(scope,provider,r.source,"motion") or not provider.has_method("air_transition_current"): return {"ok":false,"reason":"Current bound support-point provider required."}
	var checked := _point_motion(r)
	if not checked.ok: return checked
	var point_velocity: Vector3 = checked.velocity
	if not _platform.is_empty() and (_platform.owner.get_ref() != provider or r.revision < _platform.request.revision or (r.revision == _platform.request.revision and r != _platform.request)): return {"ok":false,"reason":"Stale/changed support sample."}
	_busy = true
	var valid: Variant = provider.air_transition_current(r.duplicate(true))
	_busy = false
	if typeof(valid) != TYPE_BOOL or not valid or not core.activity_owner(scope,provider,r.source,"motion"): return {"ok":false,"reason":"Support-point attestation failed."}
	var body: Dictionary = placement.air_context(self,scope,profile.surface)
	if not body.ok or not body.supported or body.airborne or r.point.distance_to(body.base) > profile.surface.contact_gap*4: return {"ok":false,"reason":"Actual current support point required."}
	_platform = {"owner":weakref(provider),"request":r.duplicate(true),"velocity":point_velocity,"sequence":_sequence+1}
	return {"ok":true,"velocity":point_velocity}

func _point_motion(r: Dictionary) -> Dictionary:
	for field in ["linear","angular","point","center"]:
		if not r.get(field) is Vector3 or not r[field].is_finite() or r[field].length() > 10000.0: return {"ok":false,"reason":"Finite support-point motion required."}
	var velocity: Vector3 = r.linear+r.angular.cross(r.point-r.center)
	return {"ok":true,"velocity":velocity} if velocity.length() <= 1000.0 else {"ok":false,"reason":"Platform point speed exceeds collision envelope."}

func _inherit_platform(detach := true) -> Vector3:
	var inherited := Vector3.ZERO
	if not _platform.is_empty() and _platform.sequence == _sequence+1 and air_policy.inherit_platform: inherited = _platform.velocity
	if detach: _platform = {} # Only a committed takeoff detaches.
	if not mechanisms.attachment.is_empty() and air_policy.inherit_platform:
		var attached: Dictionary = mechanisms.attachment
		var center: Vector3 = attached.center
		if mechanisms.previous.get("family") != "source-mesh-group" and mechanisms.previous.get("revision") == attached.revision: center = mechanisms.previous.to.origin
		var state: Dictionary = placement.snapshot()
		var foot: Vector3 = state.position-Vector3.UP*state.shape.height*0.5
		inherited = attached.linear+attached.angular.cross(foot-center)
	if detach: mechanisms.detach()
	return inherited

func frame_ready() -> bool:
	if _busy or _attempted or not _after_pending.is_empty() or not crush_pending.is_empty() or not placement.air.pending.is_empty() or not _jump_debt.is_empty() or not climbing.pending.is_empty(): return false
	if mechanisms.provider == null: return true
	var bridge: RefCounted = preload("res://scripts/move/source_support_native.gd").bridge(placement,self)
	return bridge != null and not mechanisms._busy and mechanisms.pending_commit.is_empty() and not mechanisms.reconstruction_required and not bridge.mechanism_checkpoint().is_empty()

func origin_shift(provider: RefCounted, r: Dictionary) -> Dictionary:
	if _busy or r.get("session") != scope or r.get("placement_serial") != placement.placement_serial() or not r.get("delta") is Vector3 or not r.delta.is_finite() or core.gates.simulation():
		return {"ok":false,"reason":"Bound gated coherent-origin adapter required."}
	if provider == core.world.spatial:
		if not provider.authorizes(r) or not placement.frame_matches(scope,core.world._ticket,r.placement_serial,r.pose) or not frame_ready():
			return {"ok":false,"reason":"Spatial placement or mechanism changed."}
	else:
		# Legacy isolated air owner. Never bypass the active WORLD frame.
		if core.world.spatial.active() or mechanisms.provider != null or r.size() != 5 or typeof(r.get("revision")) != TYPE_INT or r.revision < 1 or r.revision > 1000000000 or not core.activity_owner(scope,provider,str(r.get("source","")),"motion") or not provider.has_method("air_transition_current"):
			return {"ok":false,"reason":"Bound isolated origin provider required."}
		_busy = true
		var valid: Variant = provider.air_transition_current(r.duplicate(true))
		_busy = false
		if typeof(valid) != TYPE_BOOL or not valid or not core.activity_owner(scope,provider,r.source,"motion"): return {"ok":false,"reason":"Origin provider failed attestation."}
	var delta: Vector3 = r.delta
	var result: Dictionary = placement.rebase_air(self,scope,delta)
	if not result.ok: return result
	_view_base_y += delta.y
	_physical_base_y += delta.y
	if not _platform.is_empty():
		_platform.request.placement_serial = result.serial
		_platform.request.center += delta
		_platform.request.point += delta
	if mechanisms.attachment.has("center"): mechanisms.attachment.center += delta
	if mechanisms.previous.has("to"): mechanisms.previous.to.origin += delta
	climbing.translate_frame(delta)
	feedback.serial = result.serial
	return result

func _init(lifecycle: SessionLifecycle, actions: RefCounted, facing: RefCounted, body: Node3D) -> void:
	core = lifecycle
	input = actions
	view = facing
	placement = body
	placement.bind_ground(self)
	gait.formula = _formula
	input.invalidated.connect(gait.interrupt)
	input.invalidated.connect(_interrupt_jump)
	input.invalidated.connect(traversal.reset)
	core.retiring.connect(retire)
	placement.pose_committed.connect(_placed)
func _placed(state: Dictionary) -> void:
	# Placement reset is independent of ordinary input suspension.
	last.clear()
	_sequence = 0
	_view_height = NAN
	_view_base_y = NAN
	_physical_base_y = NAN
	feedback.reset(state.session,state.serial)
	view.reset_feedback()
	presentation_reset.emit(state.session,state.serial,feedback.cue_sequence)
	if gait._scope != state.session: gait.reset(state.session)
	gait.crouch_selected = state.get("desired_posture",state.physical.posture) == "crouched"

func crossing_ready(session: String) -> bool:
	return _pending.is_empty() and _crossing_clear(session)

## Reading the World Map in live mode can leave a batch of ordinary
## locomotion waiting for its next CHAR boundary. Preview must not flush it.
func travel_preview_ready(session: String) -> bool:
	return _crossing_clear(session) and frame_ready() and not _must_settle

func _crossing_clear(session: String) -> bool:
	return session == scope and reason.is_empty() and not _busy and _after_pending.is_empty() and _jump_debt.is_empty() and placement.air.pending.is_empty() and crush_pending.is_empty() and climbing.pending.is_empty() and not climbing.completion_pending and climbing.state.mode not in ["rappel","top-out"] and mechanisms.pending_commit.is_empty() and not mechanisms.reconstruction_required

func crossed(owner: Object, ticket: Dictionary) -> void:
	if owner != core.world.crossing or not core.crossing_current(ticket): return
	var checks: int = climbing.state.check_sequence
	var rappels: int = climbing.state.rappel_sequence
	climbing.retire()
	climbing.state.check_sequence = checks
	climbing.state.rappel_sequence = rappels
	_platform.clear()
	_jump_edge.clear()
	gait.reset(scope)
	mechanisms.detach()
	mechanisms.provider = null
	mechanisms.previous.clear()
	mechanisms.scope = ""

## Placement resets the legitimate eye origin, not an old transition history.
func placement_view_position(state: Dictionary) -> Vector3:
	if profile.is_empty() or state.session != scope: return state.position
	var tuning: Dictionary = profile.surface
	var eye: float = tuning.crouched_eye if state.physical.posture == "crouched" else tuning.standing_eye
	if state.physical.posture == "swimming":
		eye = core.actors.definitions.query("move.traversal","policy","player").record.value.swim_eye
	if tuning.camera_radius >= state.shape.radius or eye+tuning.camera_radius >= state.shape.height: return state.position
	_view_height = eye
	_view_base_y = state.position.y-state.shape.height*0.5
	_physical_base_y = _view_base_y
	return Vector3(state.position.x,_view_base_y+eye,state.position.z)

func can_configure(candidate: Dictionary) -> bool: return gait.can_configure(candidate)
func configure(candidate: Dictionary) -> bool: return gait.configure(candidate)
func _dungeon_actions() -> RefCounted:
	if not is_instance_valid(placement) or not is_instance_valid(placement.assembly) or not placement.assembly.has_method("mechanism_owner"): return null
	var loc: Node = placement.assembly.mechanism_owner()
	return loc.scripts if loc != null else null

func edge(value: Dictionary) -> bool:
	if value.get("kind") == "released": traversal.released(value.get("action",""))
	if value.get("action") in ["float_up","float_down"] and not scope.is_empty() and core.timed_effects.traversal_for(actor).levitation: return true
	if value.get("action") in ["jump","crouch","autorun"]:
		var actions := _dungeon_actions()
		if actions != null and actions.landing_hold(): return true
	if value.get("action") in ["jump","crouch"] and traversal.active(): return true
	if value.get("action") == "crouch" and climbing.active():
		if value.get("kind") == "started" and input.context_current(value):
			climbing.crouch_edge = value.duplicate(true)
			climbing.crouch_consumed = true; climbing.release_posture = placement.snapshot().get("desired_posture","standing")
		return true # The release/abort edge cannot also toggle desired posture.
	if value.get("action") == "jump":
		if not _busy and input.context_current(value) and value.get("session") == scope and typeof(value.get("sequence")) == TYPE_INT and value.sequence > _jump_input_sequence:
			_jump_input_sequence = value.sequence
			if value.get("kind") == "started" and _jump_sequence < 1000000000:
				_jump_sequence += 1
				_jump_edge = value.duplicate(true)
		return true
	if _busy: return value.get("action") in ["run","sneak","autorun","crouch"]
	return gait.edge(value,input)
func _interrupt_jump(_reason: String) -> void:
	_jump_edge.clear()
	climbing.crouch_edge.clear()
func reset_after_load(session: String) -> Dictionary:
	if _busy or not _pending.is_empty() or not _after_pending.is_empty() or session != scope or core.snapshot().session != session or core.snapshot().phase != "initializing": return {"ok":false,"reason":"Gated current load initialization with settled activity required."}
	input.invalidate("ground load boundary")
	_jump_input_sequence = 0
	var desired: String = placement.snapshot().get("desired_posture","standing")
	gait.reset(session)
	gait.crouch_selected = desired == "crouched"
	_view_height = NAN
	_view_base_y = NAN
	_physical_base_y = NAN
	return {"ok":true,"native_save_ready":false}
func service_binding(session: String) -> Dictionary:
	return {"role":"ground_motion","owner":"MOVE","lifetime":"session","required":true,"ready":session == scope,"provider":self,"random_purposes":["climbing"],"formula_hooks":["move.ground-speed","move.jump-impulse","move.landing-damage","move.climbing-chance"],"actor_activity":{"id":"ground-motion","roles":["motion"]},"vital_intake":"move-landings"}

func formula_operation_current(operation: Dictionary) -> bool:
	return _busy and not scope.is_empty() and core.snapshot().session == scope and operation == _formula_operation
func _formula(value: Dictionary) -> Dictionary:
	return core.formulas.invoke("move.ground-speed",value,core,self,scope,_formula_operation)

## Suppliers must already be qualified by CORE before an eligible physics step.
## This interface enables no story entry or native restore bypass.
func bind(session: String, player: String, clock: RefCounted, traits: RefCounted, restrictions: RefCounted) -> Dictionary:
	if _busy or not _pending.is_empty() or session.is_empty() or core.snapshot().session != session or clock == null or traits == null or restrictions == null or not clock.has_method("ground_interval") or not clock.has_method("capture_ground") or not clock.has_method("activity_current") or not traits.has_method("ground_traits") or not restrictions.has_method("ground_restrictions"): return {"ok":false,"reason":"Required scoped ground suppliers unavailable."}
	var trait_identity: Variant = traits.get("id")
	var restriction_identity: Variant = restrictions.get("id")
	if not preload("res://scripts/mod/package_library.gd").valid_id(trait_identity) or not preload("res://scripts/mod/package_library.gd").valid_id(restriction_identity): return {"ok":false,"reason":"Stable scoped trait/restriction supplier identities required."}
	var definition: Dictionary = core.actors.definitions.query("move.ground","policy","player")
	if not definition.ok: return definition
	var air_definition: Dictionary = core.actors.definitions.query("move.air","policy","player")
	if not air_definition.ok: return air_definition
	air_policy = air_definition.record.value.duplicate(true)
	var climb_definition: Dictionary = core.actors.definitions.query("move.climb","policy","player")
	if not climb_definition.ok: return climb_definition
	climbing.policy = climb_definition.record.value.duplicate(true)
	var feedback_definition: Dictionary = core.actors.definitions.query("move.feedback","policy","player")
	if not feedback_definition.ok: return feedback_definition
	if not feedback.bind(session,feedback_definition.record.value,player): return {"ok":false,"reason":"Invalid movement feedback definition."}
	profile = definition.record.value.duplicate(true)
	_gait_profile = profile.duplicate()
	_gait_profile.erase("connectors")
	_gait_profile = _gait_profile.duplicate(true)
	_content = core.actors.definitions.content_ticket()
	scope = session
	actor = player
	time_owner = clock
	traits_owner = traits
	restriction_owner = restrictions
	_jump_input_sequence = 0
	_trait_identity = trait_identity
	_restriction_identity = restriction_identity
	_trait_snapshot = {}
	_restriction_snapshot = {}
	gait.reset(scope)
	reason = ""
	_busy = true
	feedback_ready.emit(session,feedback.policy.duplicate(true))
	_busy = false
	if not _scope_current(session): return _retired_result()
	return {"ok":true}

func _scope_current(expected: String) -> bool:
	return not expected.is_empty() and scope == expected and core.snapshot().session == expected

func _retired_result() -> Dictionary:
	return {"ok":false,"retired":true,"reason":"Movement scope retired during required delivery."}

func _stop(message: String) -> Dictionary:
	var changed := reason != message
	reason = message
	if _hold == 0 and not scope.is_empty(): _hold = core.gates.acquire("ground-continuation",scope,["simulation","input","save"])
	var result := {"ok":false,"reason":reason,"performed_debt":not _pending.is_empty() or not _jump_debt.is_empty() or not placement.air.pending.is_empty()}
	if changed:
		var was_busy := _busy
		_busy = true
		failed.emit(result.duplicate(true))
		_busy = was_busy
	return result

func activity_current(request: Dictionary) -> bool:
	if request.get("kind") in ["jump","climb-check","rappel-complete"]: return request == _jump_proof and request.session == scope and core.snapshot().session == scope
	if request.get("kind") == "exhaustion":
		if request.get("session") != scope or request.get("actor") != actor or scope.is_empty() or core.snapshot().session != scope or request.providers.get("motion") != {"id":"ground-motion","revision":_sequence}: return false
		var capability: Dictionary = core.actors.ground_capabilities(scope,actor)
		return capability.ok and request.content == capability.content and not capability.voluntary_allowed
	return request == _proof and request.session == scope and core.snapshot().session == scope

func activity_snapshot(request: Dictionary) -> Dictionary:
	if not activity_current(request) or not placement.ground_context(scope).get("ok",false): return {"ok":false}
	return {"ok":true,"revision":_sequence,"swimming":false}

func activity_execute(request: Dictionary) -> Dictionary:
	if not activity_current(request) or not _pending.is_empty() or request.get("continuation",{}).get("step") != "stop": return {"ok":false}
	# Stop voluntary advancement, preserving velocity and future passive history.
	return {"ok":true,"revision":_sequence,"stopped":true}

## Project only real stops. Ordinary batched travel and hold acquisition
## during synchronous landing settlement are not failed requests.
func recovery_kind() -> String:
	if scope.is_empty() or (_hold == 0 and _mechanism_hold == 0 and _landing_hold == 0 and _crush_hold == 0): return ""
	if _attempted or not _jump_debt.is_empty(): return "activity"
	if not placement.air.pending.is_empty(): return "landing"
	if not crush_pending.is_empty(): return "crush"
	if _crush_hold != 0: return "clearance"
	if not mechanisms.pending_commit.is_empty() and not mechanisms.reconstruction_required: return "mechanism"
	return "stopped"

func retry_recovery(session: String) -> Dictionary:
	if _busy or not _scope_current(session): return {"ok":false,"kind":"stale"}
	match recovery_kind():
		"activity": return retry_activity()
		"landing","crush","mechanism":
			var settled := retry_activity()
			if not settled.ok or not _scope_current(session): return settled
			if not placement.air.pending.is_empty(): return retry_landing()
			if not crush_pending.is_empty(): return retry_crush()
			return retry_mechanism()
	return {"ok":false,"kind":"no_replayable_motion"}

func retry_activity() -> Dictionary:
	if _busy: return {"ok":false,"reason":"Ground delivery reentrant."}
	if _pending.is_empty() and _jump_debt.is_empty(): return {"ok":true,"unchanged":true}
	_busy = true
	var pending_event := not _jump_debt.is_empty()
	var result := {}
	for index in 2:
		if _pending.is_empty(): break
		result = _settle_one()
		if not result.get("ok",false) or _pending.is_empty(): break
	if (result.is_empty() or result.get("ok",false)) and _pending.is_empty() and not _jump_debt.is_empty(): result = _settle_jump()
	if pending_event and result.get("ok",false) and _pending.is_empty() and _jump_debt.is_empty() and time_owner.has_method("discard_ground_proposal"):
		if not time_owner.discard_ground_proposal(self,scope): result = _stop("TIME could not release the unperformed interval proposal.")
	_busy = false
	return result

## Deliver only actual performed custody/consequences while the shell is paused.
## No physics, TIME interval, input, history reset or manufactured elapsed time.
func prepare_save_capture(session: String) -> Dictionary:
	if _busy or scope != session or core.snapshot().session != session or not core.snapshot().ready or core.busy(): return {"ok":false,"reason":"Current nonreentrant MOVE save preparation required."}
	var settled := retry_activity()
	if settled.get("ok",false): settled = retry_landing()
	if settled.get("ok",false): settled = retry_crush()
	if not settled.get("ok",false): return settled
	var ready: bool = _pending.is_empty() and _after_pending.is_empty() and _jump_debt.is_empty() and placement.air.pending.is_empty() and crush_pending.is_empty()
	ready = ready and climbing.pending.is_empty() and not climbing.completion_pending and climbing.state.mode not in ["rappel","top-out"]
	return {"ok":ready,"reason":"" if ready else "Retained MOVE activity/landing/crush work remains unresolved."}

func _settle_jump() -> Dictionary:
	if _jump_debt.is_empty(): return {"ok":true}
	var operation_scope := scope
	if not _jump_debt.has("admitted"):
		var cap: Dictionary = core.actors.ground_capabilities(scope,actor)
		if not cap.ok: return _stop("Jump activity actor unavailable.")
		_jump_debt.request.revision = cap.revision
		_jump_proof = _jump_debt.request.duplicate(true)
		_jump_debt.admitted = true
	if not _jump_debt.get("captured",false):
		if not time_owner.has_method("capture_ground_event"): return _stop("TIME jump event proof unavailable; takeoff debt retained.")
		var captured: Variant = time_owner.capture_ground_event(_jump_proof.duplicate(true))
		if not _scope_current(operation_scope): return _retired_result()
		if typeof(captured) != TYPE_BOOL or not captured: return _stop("TIME jump event proof unavailable; takeoff debt retained.")
		_jump_debt.captured = true
	var result: Dictionary = core.actors.activity_intake({"motion":self,"interval":time_owner,"traits":traits_owner},_jump_debt.request)
	if not _scope_current(operation_scope): return _retired_result()
	if not result.get("ok",false): return _stop("Jump activity remains unsettled: "+str(result.get("reason","owner failure")))
	var acknowledged: Dictionary = core.actors.acknowledge_activity({"motion":self,"interval":time_owner},_jump_debt.request,result)
	if not _scope_current(operation_scope): return _retired_result()
	if not acknowledged.get("ok",false): return _stop("Jump activity acknowledgement remains pending.")
	if _jump_debt.has("climb_plan"):
		var plan: Dictionary = _jump_debt.climb_plan
		if plan.get("award",false): climbing.completion_pending = false
		elif plan.jump: climbing.release(plan.impulse,true)
		else: climbing.apply_check(plan)
		climbing.state.entry = 0.0 if climbing.active() else plan.entry; climbing.state.phase = plan.phase
	_jump_proof.clear()
	_jump_debt.clear()
	if _pending.is_empty(): core.actors.release_motion_activity(self,scope,actor)
	if _hold != 0:
		core.gates.release(_hold,"ground-continuation")
		_hold = 0
	reason = "Mechanism acknowledgment pending; performed carriage retained." if not mechanisms.pending_commit.is_empty() else ""
	return result

func _movement_event(activity: Dictionary, plan: Dictionary, context: Dictionary) -> Dictionary:
	var kind := "rappel-complete" if plan.get("award",false) else "jump" if plan.jump else "climb-check"
	var sequence := _jump_sequence
	var success := true
	var cap: Dictionary = core.actors.ground_capabilities(scope,actor)
	if not cap.ok: return cap
	var custody: Dictionary = core.actors.reserve_motion_activity(self,cap)
	if not custody.ok: return custody # Blocked admission draws nothing.
	if plan.get("award",false): sequence = climbing.state.rappel_sequence
	elif not plan.jump:
		var resolved := climbing.resolve_check(plan,context)
		if not resolved.ok:
			core.actors.release_motion_activity(self,scope,actor)
			return resolved
		sequence = resolved.sequence; success = resolved.success
	var event := activity.duplicate(true)
	event.revision = cap.revision; event.kind = kind; event.operation = kind+"-"+str(sequence)
	event.context.event = event.operation; event.context.success = success; event.context.motion.climbing = true
	event.source = {"source":"ground-motion","cause":kind,"component":event.operation}
	event.clock.interval = event.operation; event.clock.end_game = event.clock.start_game; event.clock.end_sim = event.clock.start_sim
	_jump_debt = {"request":event,"climb_plan":plan.duplicate(true)}
	return _settle_jump()

func _settle_one() -> Dictionary:
	_attempted = true
	var operation_scope := scope
	var result: Dictionary = core.actors.activity_intake({"motion":self,"interval":time_owner,"traits":traits_owner},_pending)
	if not _scope_current(operation_scope): return _retired_result()
	if not result.get("ok",false): return _stop("Committed ground interval remains unsettled: "+str(result.get("reason","provider failure")))
	var acknowledged: Dictionary = core.actors.acknowledge_activity({"motion":self,"interval":time_owner},_pending,result)
	if not _scope_current(operation_scope): return _retired_result()
	if not acknowledged.get("ok",false): return _stop("Performed activity acknowledgement remains pending: "+str(acknowledged.get("reason","")))
	# Completed activity has been acknowledged by both owners. These
	# MOVE-only revision observations are needed only by still-performed work.
	_captured_revisions.erase(_pending.operation)
	if not _after_pending.is_empty():
		# The queued segment has never been admitted to CHAR. Its original physical
		# capability revision remains in _captured_revisions and TIME's proof;
		# assign only its first intake's expected actor-write revision here.
		var renewed: Dictionary = core.actors.advance_motion_activity(self,scope,actor)
		if not renewed.ok: return _stop("Performed ground custody retired during settlement.")
		_pending = _after_pending
		_after_pending = {}
		_pending.revision = renewed.revision
		_proof = _pending.duplicate(true)
	else:
		core.actors.release_motion_activity(self,scope,actor)
		_pending.clear()
		# A same-step rappel completion may still need its local clock.
		_proof = {}
		last.erase("activity"); last.erase("activity_operation")
	_attempted = false
	_must_settle = false
	if _hold != 0:
		core.gates.release(_hold,"ground-continuation")
		_hold = 0
	reason = "Mechanism acknowledgment pending; performed carriage retained." if not mechanisms.pending_commit.is_empty() else ""
	return result

## Cover even a new direction before action dispatch. Include inherited
## velocity, ground queries and the full one-metre maximum capsule radius.
func exterior_reach(seconds: float) -> float:
	var speed := maxf(profile.maximum,placement.air.velocity.length())
	if not _platform.is_empty(): speed += _platform.velocity.length()
	if mechanisms.provider != null: speed += 1000.0
	return maxf(3.0,1.25+seconds*(speed+air_policy.boost_speed*air_policy.metres_per_reference_unit))

func physics_step(delta: Variant) -> Dictionary:
	if _busy: return {"ok":false,"reason":"Ground physics reentrant."}
	if scope.is_empty(): return {"ok":false,"reason":reason}
	var step_scope := scope
	if not _jump_debt.is_empty(): return {"ok":false,"reason":"Settle committed jump before further travel."}
	if not placement.air.pending.is_empty(): return {"ok":false,"reason":"Settle committed landing before further travel."}
	if not crush_pending.is_empty(): return {"ok":false,"reason":"Settle retained compression before further travel."}
	if _attempted or not _after_pending.is_empty(): return {"ok":false,"reason":"Settle committed activity before further travel."}
	if not core.gates.simulation():
		# CORE suspends character writes during replacement decisions.
		# Keep the performed interval until cancellation restores authority,
		# or retire it with the outgoing session on confirmed replacement.
		if _hold == 0 and not _pending.is_empty() and not core.busy(): retry_activity()
		return {"ok":true,"suspended":true}
	if typeof(delta) != TYPE_FLOAT or not is_finite(delta) or delta <= 0.0 or delta > 0.1: return _stop("Unsupported physics interval.")
	var rate: float = core.gates.intended_rate
	if not is_finite(rate) or rate < 0.0: return _stop("Unsupported CORE intended simulation rate.")
	if rate == 0.0:
		if not _pending.is_empty(): retry_activity()
		return {"ok":true,"rate_held":true}
	delta *= rate
	if not is_finite(delta) or delta > 0.1: return _stop("Scaled CORE physics interval requires a supported smaller step.")
	# Keep support physics, falling and owner clocks live while the player
	# motor is briefly held at a teleporter exit. Never queue a jump.
	var actions := _dungeon_actions()
	gait.landing_hold = actions != null and actions.landing_hold()
	_busy = true
	var result := _advance_coordinated(delta)
	_busy = false
	gait.landing_hold = false
	if not _scope_current(step_scope): return _retired_result()
	if not result.get("ok",false):
		if climbing.state.mode in ["rappel","top-out"]:
			climbing.release(Vector3.ZERO,true)
			if not _scope_current(step_scope): return _retired_result()
		if not mechanisms.pending_commit.is_empty() and _mechanism_hold == 0: _mechanism_hold = core.gates.acquire("move-mechanism",scope,["simulation","input","save"])
		return _stop(str(result.get("reason","Ground provider failure.")))
	if not result.get("continuation_error","").is_empty(): _stop(result.continuation_error)
	if _hold != 0: result.activity = {"ok":false,"phase":"performed-debt","reason":reason}
	elif not _pending.is_empty() and (_must_settle or _pending.clock.end_sim-_pending.clock.start_sim >= 1000000):
		var settlement := retry_activity()
		result.activity = settlement
	elif not _pending.is_empty(): result.activity = {"ok":true,"phase":"performed-awaiting-boundary","operation":_pending.operation}
	if not _scope_current(step_scope): return _retired_result()
	if result.get("contact_recovery",false):
		_stop("Air collision contact requires owner recovery; motion history retained.")
		core.required_service_lost(scope,"air-contact")
		result.ok = false
		result.reason = reason
	# Integration momentum can survive a blocked ordinary jump. Consumers of
	# performed motion (notably perception) must receive actual clipped travel.
	var performed_seconds: float = result.get("eligible_seconds",delta)
	result.performed_velocity = (result.get("voluntary_displacement",Vector3.ZERO)+result.get("passive_displacement",Vector3.ZERO))/performed_seconds if performed_seconds > 0 else Vector3.ZERO
	last = result.duplicate(true)
	if _pending.is_empty() and _jump_debt.is_empty(): last.erase("activity"); last.erase("activity_operation")
	if result.get("landing",{}).size() > 0:
		var settlement := retry_activity()
		if settlement.get("ok",false): result.landing_settlement = retry_landing()
	if not crush_pending.is_empty():
		var settlement := retry_activity()
		if settlement.get("ok",false): result.crush_settlement = retry_crush()
	if not _scope_current(step_scope): return _retired_result()
	# Both physical and gait/activity outcomes are committed before observers.
	if result.has("gait"):
		_busy = true
		var supported: bool = not placement.air.airborne and result.get("landing",{}).is_empty()
		var surface := "unclassified"
		if placement.assembly.has_method("movement_feedback_context"):
			var resolved: Variant = placement.assembly.movement_feedback_context(placement.snapshot().ticket,result.base)
			if resolved is Dictionary and resolved.get("ok") == true and preload("res://scripts/mod/package_library.gd").valid_id(resolved.get("category")): surface = resolved.category
		if result.has("stroke_distance"): surface = "swimming"
		elif result.get("wading",false): surface = "shallow-water"
		if not _scope_current(step_scope):
			_busy = false
			return _retired_result()
		# surface_distance already contains only actually supported voluntary
		# fragments, including a ledge prefix when this update ends in flight.
		feedback.movement(result,surface,result.get("surface_distance",0.0) > 0.0)
		if not _scope_current(step_scope):
			_busy = false
			return _retired_result()
		var offset: Vector3 = view.movement_offset(scope,delta,feedback.phase,supported and result.get("surface_distance",0.0) > 0,false,feedback.policy)
		var baseline: Vector3 = result.get("view_position",result.position)
		if not placement.ground_view_route(self,baseline,baseline+offset,profile.surface.camera_radius): offset = Vector3.ZERO
		result.cosmetic_offset = offset
		_busy = false
	if not result.get("continuation_error","").is_empty():
		result.ok = false
		result.reason = result.continuation_error
		result.performed_prefix = true
	# Synchronize after every physical slice and settlement, once per tick.
	if core.world.spatial.active():
		core.world.spatial.synchronize(placement,result)
		if not core.gates.safe or not _scope_current(step_scope): return _retired_result()
	last = result.duplicate(true)
	if _pending.is_empty() and _jump_debt.is_empty(): last.erase("activity"); last.erase("activity_operation")
	_busy = true
	committed.emit(last.duplicate(true))
	_busy = false
	if actions != null and _scope_current(step_scope) and core.gates.simulation() and (gait.autorun or not input.movement().is_zero_approx()):
		actions.movement(self)
	return result

## Moving geometry and the player share bounded swept slices. Providers prepare
## candidates read-only; only admitted slices commit their next revision. The
## final projection retains every performed distance, even if a later slice fails.
func _advance_coordinated(delta: float) -> Dictionary:
	if mechanisms.provider == null: return _advance(delta)
	# Source meshes validate their complete path with bounded interior probes and
	# swept capsule routes. One ordinary TIME interval is consumed exactly once.
	if mechanisms.policy.shape == "source-mesh-group":
		var started: int = Time.get_ticks_usec() if measure_source_motion else 0
		var outcome := _advance(delta)
		if started:
			var elapsed := Time.get_ticks_usec()-started
			source_costs.calls = source_costs.get("calls",0)+1
			source_costs.total_usec = source_costs.get("total_usec",0)+elapsed
			source_costs.maximum_usec = maxi(source_costs.get("maximum_usec",0),elapsed)
			if not source_costs.has("samples"): source_costs.samples = []
			if source_costs.samples.size() < 512: source_costs.samples.append(elapsed)
		return outcome
	var origin := scope
	var remaining := delta
	var aggregate: Dictionary = {}
	var distance := 0.0
	var speed_distance := 0.0
	var voluntary := Vector3.ZERO
	var passive := Vector3.ZERO
	var correction := 0.0
	var mechanism_metres := 0.0
	var voluntary_end_sequence := 0
	var elapsed := 0.0
	var count := 0
	while remaining > 0.00000001:
		var packet: Dictionary = mechanisms.prepare(_sequence+1,placement.snapshot().serial,remaining)
		if not packet.ok:
			mechanisms.detach()
			if aggregate.is_empty(): return packet
			aggregate.continuation_error = packet.reason
			break
		if not _scope_current(origin): return _retired_result()
		var bound: float = packet.linear.length()*remaining+packet.sample.dimensions.length()*0.5*absf(packet.yaw)
		# Bound a rounded-contact graze between samples below one quarter of the
		# existing collision margin, as well as bounding actual box-corner travel.
		var stride: float = minf(profile.surface.probe_stride,sqrt(8.0*placement.snapshot().shape.radius*profile.surface.motion_margin)*0.5)
		var slices := maxi(1,maxi(int(ceil(bound/stride)),int(ceil(absf(packet.yaw)/deg_to_rad(1.0)))))
		if slices+count > 2048:
			if aggregate.is_empty(): return {"ok":false,"reason":"Mechanism interval exceeds the bounded coordinated slice envelope."}
			aggregate.continuation_error = "Mechanism interval exceeds the bounded coordinated slice envelope."
			break
		var duration := remaining/slices
		var part := _advance(duration)
		if not _scope_current(origin): return _retired_result()
		if not part.get("ok",false):
			if aggregate.is_empty(): return part
			aggregate.continuation_error = str(part.get("reason","Mechanism slice failed."))
			break
		count += 1
		elapsed += duration
		remaining = maxf(0,remaining-duration)
		distance += float(part.get("surface_distance",0.0))
		speed_distance += float(part.get("actual_metres_per_second",0.0))*duration
		if part.get("surface_distance",0.0) > 0.0: voluntary_end_sequence = part.sequence
		voluntary += part.get("voluntary_displacement",Vector3.ZERO)
		passive += part.get("passive_displacement",Vector3.ZERO)
		correction += float(part.get("stair_correction",0.0))
		mechanism_metres += part.get("mechanism",{}).get("passive",Vector3.ZERO).length()
		aggregate = part
		if not core.gates.simulation() or not crush_pending.is_empty() or not placement.air.pending.is_empty(): break
		if _must_settle and not _pending.is_empty():
			var settled := _settle_one()
			aggregate.activity = settled
			if not settled.ok or not core.gates.simulation(): break
	aggregate.surface_distance = distance
	aggregate.actual_metres_per_second = speed_distance/elapsed if elapsed > 0 else 0.0
	aggregate.voluntary_displacement = voluntary
	aggregate.passive_displacement = passive
	aggregate.stair_correction = correction
	aggregate.eligible_seconds = elapsed
	aggregate.mechanism_slices = count
	aggregate.mechanism_metres = mechanism_metres
	aggregate.separate_step_contact = not aggregate.get("landing",{}).is_empty() and voluntary_end_sequence > 0 and voluntary_end_sequence < aggregate.sequence
	return aggregate

## Only stock CHAR's pure schema check may see the private envelope that
## becomes MOVE's performed proof. A replacement may retain its argument.
static func _valid_ground_proposal(actors: RefCounted, activity: Dictionary) -> bool:
	if actors.get_script() == preload("res://scripts/char/actor_state.gd"):
		return actors.activity_request_valid(activity)
	return actors.activity_request_valid(activity.duplicate(true))

func _advance(delta: float) -> Dictionary:
	if core.snapshot().session != scope or core.actors.definitions.content_ticket() != _content: return {"ok":false,"reason":"Ground scope/content retired."}
	if placement.has_method("advance_traversal") and traits_owner.has_method("traversal_traits"):
		var mode := traversal.inspect()
		if not mode.ok: return mode
		if not mode.mode.is_empty(): return _advance_traversal(delta,mode)
		var ended: Dictionary = placement.end_traversal(self,scope,gait.desired_posture(input),profile.surface)
		if not ended.ok: return ended
		traversal.leave()
		var base_y: float
		if placement.get_script() == Placement:
			var base: Dictionary = placement.ground_base(scope)
			if not base.ok: return base
			base_y = base.y
		else:
			var current_pose: Dictionary = placement.ground_context(scope)
			if not current_pose.ok: return current_pose
			base_y = current_pose.position.y-placement.snapshot().shape.height*0.5
		placement.air.protection("@effect/slow-fall",mode.capabilities.slow_fall,base_y)
		placement._publish_air()
	if placement.air.segment >= 1000000000: return {"ok":false,"reason":"Air segment identity exhausted."}
	for source: String in placement.air.protections:
		if source in ["@effect/slow-fall","@effect/levitation","@move/swimming"] or (source == "@move/climb" and climbing.active()): continue
		var retained: Dictionary = _air_sources.get(source,{})
		if retained.is_empty() or not core.activity_owner(scope,retained.owner.get_ref(),source,"motion"): return {"ok":false,"reason":"Active protective mode provider unavailable."}
	var jump_pressed: bool = not _jump_edge.is_empty() and input.context_current(_jump_edge)
	_jump_edge.clear() # Every rejected press expires on this eligible delivery.
	if jump_pressed and not _pending.is_empty():
		var settled := _settle_one()
		if not settled.ok: return settled
	var capability: Dictionary = core.actors.ground_capabilities(scope,actor)
	if not capability.ok: return capability
	if capability.revision > 1000000000-32: return {"ok":false,"reason":"CHAR revision exhausted."}
	var context := {"session":scope,"actor":actor,"content":_content,"revision":capability.revision,"sequence":_sequence+1,"rate":core.gates.intended_rate}
	_formula_operation = context.duplicate(true)
	var restrictions: Variant = restriction_owner.ground_restrictions(context.duplicate(true))
	if not restrictions is Dictionary or restrictions.size() != 4 or restrictions.get("ok") != true or typeof(restrictions.get("ok")) != TYPE_BOOL or typeof(restrictions.get("revision")) != TYPE_INT or restrictions.revision < 1 or restrictions.revision > 1000000000 or typeof(restrictions.get("voluntary")) != TYPE_BOOL or not restrictions.get("run") is String or restrictions.run not in ["allow","walk","stop"]: return {"ok":false,"reason":"Required movement restriction state unavailable."}
	if not _restriction_snapshot.is_empty() and (restrictions.revision < _restriction_snapshot.revision or (restrictions.revision == _restriction_snapshot.revision and restrictions != _restriction_snapshot)): return {"ok":false,"reason":"Stale or changed same-revision restriction facts."}
	var traits: Variant = traits_owner.ground_traits(context.duplicate(true))
	if not traits is Dictionary or traits.size() != 5 or typeof(traits.get("ok")) != TYPE_BOOL or not traits.ok or typeof(traits.get("revision")) != TYPE_INT or traits.revision < 1 or traits.revision > 1000000000: return {"ok":false,"reason":"Required effective movement traits unavailable."}
	for field in ["athleticism","improved_athleticism","argonian"]:
		if typeof(traits.get(field)) != TYPE_BOOL: return {"ok":false,"reason":"Strict effective trait booleans required."}
	if not _trait_snapshot.is_empty() and (traits.revision < _trait_snapshot.revision or (traits.revision == _trait_snapshot.revision and traits != _trait_snapshot)): return {"ok":false,"reason":"Stale or changed same-revision trait facts."}
	_trait_snapshot = traits.duplicate(true)
	_restriction_snapshot = restrictions.duplicate(true)
	var desired := gait.desired_posture(input)
	if climbing.crouch_consumed:
		if not input.continuous_held("crouch"): climbing.crouch_consumed = false
		else: desired = climbing.release_posture
	var serial: int = placement.placement_serial() if placement.get_script() == Placement else placement.snapshot().serial
	var mechanism_packet: Dictionary = mechanisms.prepare(_sequence+1,serial,delta)
	if not mechanism_packet.ok:
		mechanisms.detach()
		return mechanism_packet
	var sample: Dictionary = mechanism_packet.sample
	var mechanism_grounded: bool = not sample.is_empty() and not placement.air.airborne and not jump_pressed
	var posture: Dictionary = placement.prepare_ground_posture(self,scope,"standing" if climbing.active() else desired,profile.surface,mechanism_packet if mechanism_grounded and not climbing.active() else {})
	if not posture.ok: return posture
	if climbing.active(): posture.desired = desired
	var selected := gait.resolve(input,capability,_gait_profile,"",posture.actual)
	if not selected.ok: return selected
	if not capability.voluntary_allowed or not restrictions.voluntary: selected.direction = Vector2.ZERO
	if selected.gait == "run" and restrictions.run != "allow":
		# A provider must explicitly select its supported fallback.
		if restrictions.run == "stop": selected.direction = Vector2.ZERO
		else:
			# Re-resolve through gait owner to preserve independent Walk modifiers.
			var fallback := gait.resolve(input,capability,_gait_profile,"walk",posture.actual)
			if not fallback.ok: return fallback
			selected.gait = fallback.gait
			selected.target_metres_per_second = fallback.target_metres_per_second
	var facing: Dictionary = view.capture_facing(scope)
	if not facing.get("ok",false): return {"ok":false,"reason":"Actual view facing unavailable."}
	if posture.has("mechanism"): facing.yaw -= rad_to_deg(posture.mechanism.yaw)
	var body: Dictionary
	var air_context: Dictionary
	if placement.has_method("prepared_player_queries") and placement.prepared_player_queries() == true:
		var prepared: Dictionary
		if placement.get_script() == Placement:
			prepared = placement.ground_step_context(self,scope,profile.surface)
		else:
			prepared = placement.ground_air_context(self,scope,profile.surface)
		if not prepared.ok: return prepared
		body = prepared.body; air_context = prepared.air
	else:
		body = placement.ground_context(scope)
		if not body.ok: return body
		air_context = placement.air_context(self,scope,profile.surface)
		if not air_context.ok: return air_context
	var forward_intent := Vector3.FORWARD.rotated(Vector3.UP,deg_to_rad(-float(facing.yaw)))
	# A crouched approach may enter only if the real standing volume fits. The
	# desired posture remains with gait and is restored safely after release.
	if not climbing.active() and posture.actual == "crouched" and selected.direction.y < -0.3:
		var standing: Dictionary = placement.prepare_ground_posture(self,scope,"standing",profile.surface)
		if standing.ok and standing.actual == "standing":
			var query := climbing.solver(standing)
			if not query.probe(standing.position,forward_intent).is_empty(): posture = standing; posture.desired = desired
	var climb_plan := climbing.plan(delta,posture,selected,forward_intent,capability.voluntary_allowed and restrictions.voluntary,context)
	if not climb_plan.ok: return climb_plan
	climb_plan.award = climbing.completion_pending
	if (not climb_plan.check.is_empty() or climb_plan.award) and not _pending.is_empty():
		var settled := _settle_one()
		if not settled.ok: return settled
		capability = core.actors.ground_capabilities(scope,actor)
		if not capability.ok: return capability
		context.revision = capability.revision; _formula_operation = context.duplicate(true)
	if jump_pressed and climbing.active() and climbing.state.mode in ["secure","slipping"]:
		var exit_quote: Dictionary = core.actors.quote_jump(self,capability,traits)
		if not exit_quote.ok: return exit_quote
		if exit_quote.eligible:
			climb_plan.jump = true; climb_plan.check = ""; climb_plan.handled = false
			climb_plan.phase = 0.0; climb_plan.entry = 0.0
			climb_plan.impulse = climbing.state.contact.normal*climbing.policy.exit_out+Vector3.UP*climbing.policy.exit_up
	var effects: Dictionary = {}
	if traits_owner.has_method("air_traits"):
		var supplied: Variant = traits_owner.air_traits(context.duplicate(true))
		if not supplied is Dictionary or supplied.size() != 5 or supplied.get("ok") != true or typeof(supplied.get("revision")) != TYPE_INT or supplied.revision != traits.revision or typeof(supplied.get("enhanced")) != TYPE_BOOL or typeof(supplied.get("slow_fall")) != TYPE_BOOL or not (supplied.get("slow_fall_speed") is float or supplied.get("slow_fall_speed") is int) or not is_finite(float(supplied.slow_fall_speed)) or supplied.slow_fall_speed <= 0.0 or supplied.slow_fall_speed > 100.0: return {"ok":false,"reason":"Invalid live air effect projection."}
		effects = supplied.duplicate(true)
		if not _air_effect_snapshot.is_empty() and (effects.revision < _air_effect_snapshot.revision or (effects.revision == _air_effect_snapshot.revision and effects != _air_effect_snapshot)): return {"ok":false,"reason":"Stale or changed same-revision air effects."}
		_air_effect_snapshot = effects.duplicate(true)
	elif jump_pressed or air_context.airborne or not air_context.supported: return {"ok":false,"reason":"Required air effect provider unavailable."}
	var starting_air: bool = not air_context.airborne and not air_context.supported
	if starting_air and posture.has("mechanism"):
		# Ground support can disappear before this interval (including the first
		# settled spawn contact). Flight validates a plain posture; geometry/push
		# commits once afterward through the coordinated air mechanism path.
		posture = placement.prepare_ground_posture(self,scope,desired,profile.surface)
		if not posture.ok: return posture
	if not sample.is_empty() and not air_context.airborne:
		var member: Dictionary = mechanisms.member_for_collider(sample,int(air_context.get("support_collider",0)))
		if air_context.supported and not member.is_empty():
			var linear: Vector3 = ((member.to.origin-member.from.origin)/delta).limit_length(2.0) if sample.get("family") == "source-mesh-group" else mechanism_packet.linear
			var support_request := {"session":scope,"source":sample.source,"support":member.support,"revision":sample.revision,"placement_serial":body.serial,"linear":linear,"angular":mechanism_packet.angular,"point":air_context.base,"center":member.from.origin}
			var point := _point_motion(support_request)
			if not point.ok: return point
			var radial: Vector3 = air_context.base-sample.from.origin
			radial.y = 0.0
			if mechanism_packet.linear.length()+mechanism_packet.angular.length()*(radial.length()+selected.direction.length()*selected.target_metres_per_second*delta) > 1000.0: return {"ok":false,"reason":"Prospective support-point velocity exceeds the inherited-motion envelope."}
			# Same nine-field platform_velocity contract, attested here by the
			# current mechanism sample plus the actual collision support witness.
			_platform = {"owner":mechanisms.provider,"request":support_request,"velocity":point.velocity,"sequence":_sequence+1}
			mechanisms.attachment = {"support":member.support,"revision":sample.revision,"local_point":member.from.affine_inverse()*air_context.base,"velocity":point.velocity,"linear":linear,"angular":mechanism_packet.angular,"center":member.from.origin}
		else:
			mechanisms.detach()
			_platform.clear()
	if not air_context.airborne and not _platform.is_empty() and (_platform.sequence != _sequence+1 or not core.activity_owner(scope,_platform.owner.get_ref(),_platform.request.source,"motion")): return {"ok":false,"reason":"Current moving-support point sample unavailable."}
	var jumping: bool = jump_pressed and not climbing.active() and not climb_plan.jump and not air_context.airborne and air_context.supported and capability.voluntary_allowed and restrictions.voluntary and not (effects.slow_fall and air_policy.slow_fall_blocks_jump)
	var takeoff := {}
	var initial_velocity := Vector3(body.velocity.x,0,body.velocity.z)
	if jumping:
		var quote: Dictionary = core.actors.quote_jump(self,capability,traits)
		if not quote.ok: return quote
		jumping = quote.eligible
		if jumping:
			var values := {"profile":air_policy.duplicate(true),"jumping":capability.jumping,"athleticism":traits.athleticism,"improved_athleticism":traits.improved_athleticism,"enhanced":effects.enhanced,"crouched":posture.actual == "crouched"}
			var impulse: Dictionary = core.formulas.invoke("move.jump-impulse",values,core,self,scope,_formula_operation)
			if not impulse.ok: return impulse
			initial_velocity.y = minf(impulse.value,air_policy.maximum_impulse)*air_policy.metres_per_reference_unit
			takeoff = {"id":"jump-"+str(_jump_sequence),"event_sequence":_jump_sequence,"kind":"jump","snapshot":values,"gait":selected.duplicate(true),"impulse":initial_velocity.y}
			initial_velocity += Vector3.FORWARD.rotated(Vector3.UP,deg_to_rad(-float(facing.yaw)))*air_policy.boost_speed*air_policy.metres_per_reference_unit
	if not jumping and not starting_air and not air_context.airborne and not sample.is_empty() and not posture.has("mechanism"):
		# A consumed but rejected Jump remains an ordinary carried ground step.
		posture = placement.prepare_ground_posture(self,scope,desired,profile.surface,mechanism_packet)
		if not posture.ok: return posture
		selected = gait.resolve(input,capability,_gait_profile,"",posture.actual)
		if not selected.ok: return selected
		if not capability.voluntary_allowed or not restrictions.voluntary: selected.direction = Vector2.ZERO
		if selected.gait == "run" and restrictions.run != "allow":
			if restrictions.run == "stop": selected.direction = Vector2.ZERO
			else:
				var fallback := gait.resolve(input,capability,_gait_profile,"walk",posture.actual)
				if not fallback.ok: return fallback
				selected.gait = fallback.gait
				selected.target_metres_per_second = fallback.target_metres_per_second
		facing.yaw -= rad_to_deg(posture.mechanism.yaw)
	if starting_air: takeoff = {"id":"walk-off-"+str(_sequence+1),"kind":"walk-off","gait":selected.duplicate(true)}
	if jumping or starting_air: initial_velocity += _inherit_platform(false)
	var interval: Variant = time_owner.ground_interval(context.duplicate(true),delta)
	if not interval is Dictionary or interval.size() != 3 or typeof(interval.get("ok")) != TYPE_BOOL or not interval.ok or not interval.get("clock") is Dictionary or not interval.get("provider") is Dictionary: return {"ok":false,"reason":"Eligible TIME interval unavailable."}
	# Validate the exact CHAR envelope before any irreversible physical travel.
	var op: String = interval.clock.get("interval","")
	var activity := {"schema":"actor-activity-v2","session":scope,"actor":actor,"caller":interval.provider.get("id",""),"operation":op,"content":capability.content,"revision":capability.revision,"kind":"segment","context":{"motion":{"climbing":false,"running":false,"voluntary_motion":false,"passive_motion":false,"swimming":false,"riding":false,"athleticism":traits.athleticism,"improved_athleticism":traits.improved_athleticism},"argonian":traits.argonian,"event":op,"success":true,"breath":{"holding":false,"breathable":false}},"clock":interval.clock.duplicate(true),"providers":{"motion":{"id":"ground-motion","revision":_sequence+1},"interval":interval.provider.duplicate(true),"traits":{"id":_trait_identity,"revision":traits.revision}},"source":{"source":"ground-motion","cause":"committed-ground","component":op}}
	var wet_feet := false
	if placement.has_method("traversal_water_context"):
		var breathing: Dictionary = placement.traversal_water_context()
		if not breathing.ok: return breathing
		wet_feet = not breathing.get("water",{}).is_empty()
		var magic: Dictionary = preload("res://scripts/magic/traversal.gd").capabilities(core.timed_effects,actor)
		activity.context.breath = {"holding":breathing.submerged and not magic.water_breathing,"breathable":not breathing.submerged,"water_breathing":magic.water_breathing}
	if not _valid_ground_proposal(core.actors,activity): return {"ok":false,"reason":"Malformed TIME/activity envelope; no physical travel performed."}
	var c: Dictionary = activity.clock
	var expected_game: int = capability.activity_game if _pending.is_empty() else _pending.clock.end_game
	var expected_sim: int = capability.activity_sim if _pending.is_empty() else _pending.clock.end_sim
	if c.start_game != expected_game or c.start_sim != expected_sim or capability.activity_owner not in ["",activity.caller]: return {"ok":false,"reason":"TIME cursor/interval ownership conflicts with CHAR."}
	if c.ownership != "ordinary" or c.end_sim-c.start_sim <= 0 or absf(float(c.end_sim-c.start_sim)-delta*1000000.0) > 1.001 or c.end_game-c.start_game <= 0 or c.end_game-c.start_game > 1000000000 or (c.end_game-c.start_game)*c.denominator != (c.end_sim-c.start_sim)*c.numerator: return {"ok":false,"reason":"TIME interval does not represent the eligible bounded physics step."}
	for role: String in ["motion","interval","traits"]:
		var supplier: RefCounted = self if role == "motion" else time_owner if role == "interval" else traits_owner
		if not core.activity_owner(scope,supplier,activity.providers[role].id,role): return {"ok":false,"reason":"Required CORE activity service binding absent: "+role}
	if core.snapshot().session != scope or not core.gates.simulation() or core.gates.intended_rate != context.rate or core.actors.ground_capabilities(scope,actor) != capability: return {"ok":false,"reason":"Ground supplier changed capability/scope/gates/rate during preparation."}
	if view.origin_clearance_radius() > profile.surface.camera_radius: return {"ok":false,"reason":"Camera near plane exceeds the validated posture-clearance envelope."}
	var direction: Vector2 = selected.direction
	var velocity: Vector3 = Vector3(direction.x,0,direction.y).rotated(Vector3.UP,deg_to_rad(-float(facing.yaw)))*selected.target_metres_per_second
	# Resolve and bill one real check before physical attachment. The assigned
	# outcome remains in climbing.pending until CHAR acknowledgement succeeds.
	if not climb_plan.check.is_empty() or climb_plan.jump or climb_plan.award:
		var settled: Dictionary = _movement_event(activity,climb_plan,context)
		if not settled.ok: return settled
		capability = core.actors.ground_capabilities(scope,actor)
		if not capability.ok: return capability
		activity.revision = capability.revision
		context.revision = capability.revision; _formula_operation = context.duplicate(true)
		if not core.gates.simulation():
			# An exhausting wall Jump has already committed its bounded launch
			# and CHAR event. Preserve it behind CHAR's own recovery hold; do not
			# attempt another physical writer or invent a MOVE failure hold.
			var state: Dictionary = placement.snapshot()
			if time_owner.has_method("discard_ground_proposal") and not time_owner.discard_ground_proposal(self,scope): return _stop("TIME could not close the unperformed depletion interval.")
			var launch := {"ok":true,"session":scope,"position":state.position,"base":state.position-Vector3.UP*state.shape.height*0.5,"posture":posture,"gait":selected,"airborne":placement.air.airborne,"velocity":placement.air.velocity,"eligible_seconds":0.0,"voluntary_displacement":Vector3.ZERO,"passive_displacement":Vector3.ZERO,"surface_distance":0.0,"actual_metres_per_second":0.0,"stair_correction":0.0,"activity":{"ok":true,"phase":"CHAR-depletion-hold"}}
			_present_origin(launch,0.0)
			return launch
	climbing.state.entry = 0.0 if climbing.active() else climb_plan.entry; climbing.state.phase = climb_plan.phase
	climb_plan.handled = climbing.active()
	if not climb_plan.handled and posture.desired != posture.actual:
		posture = placement.prepare_ground_posture(self,scope,desired,profile.surface)
		if not posture.ok: return posture
	if jumping:
		var jump_custody: Dictionary = core.actors.reserve_motion_activity(self,capability)
		if not jump_custody.ok: return jump_custody
		var launch: Dictionary = placement.commit_takeoff(self,{"session":scope,"placement_serial":body.serial,"posture":posture,"velocity":initial_velocity,"takeoff":takeoff})
		if not launch.ok:
			core.actors.release_motion_activity(self,scope,actor)
			return launch
		_platform.clear()
		var event := activity.duplicate(true)
		mechanisms.detach()
		event.kind = "jump"
		event.operation = takeoff.id
		event.context.event = takeoff.id
		event.source = {"source":"ground-motion","cause":"jump","component":takeoff.id}
		event.clock.interval = takeoff.id
		event.clock.end_game = event.clock.start_game
		event.clock.end_sim = event.clock.start_sim
		_jump_debt = {"request":event}
		launch.gait = selected.duplicate(true)
		launch.activity = {"ok":true,"phase":"takeoff-awaiting-charge","operation":takeoff.id}
		_present_origin(launch,0.0)
		last = launch.duplicate(true)
		var paid := _settle_jump()
		launch.activity = paid.duplicate(true)
		if not paid.get("ok",false) or not core.gates.simulation(): return launch
		# The zero-time event advances CHAR revision but neither TIME cursor.
		capability = core.actors.ground_capabilities(scope,actor)
		if not capability.ok: return capability
		activity.revision = capability.revision
		body = placement.ground_context(scope)
		posture = placement.prepare_ground_posture(self,scope,desired,profile.surface)
		if not body.ok or not posture.ok: return {"ok":false,"reason":"Paid takeoff requires physical recovery."}
	var custody: Dictionary = core.actors.reserve_motion_activity(self,capability)
	if not custody.ok: return custody
	var forward := Vector3.FORWARD.rotated(Vector3.UP,deg_to_rad(-float(facing.yaw)))
	var motion: Dictionary
	var flying: bool = air_context.airborne or jumping or starting_air
	if climb_plan.handled:
		var speed := climbing.speed(selected,context)
		if not speed.ok: return speed
		motion = placement.advance_climb(self,{"session":scope,"sequence":_sequence+1,"placement_serial":body.serial,"posture":posture,"forward":forward,"intent":climb_plan.intent,"speed":speed.value,"delta":delta})
	elif flying:
		if starting_air:
			_platform.clear()
			mechanisms.detach()
		var flight_policy := air_policy.duplicate(true)
		if effects.slow_fall: flight_policy.maximum_downward_speed = minf(flight_policy.maximum_downward_speed,effects.slow_fall_speed/flight_policy.metres_per_reference_unit)
		motion = placement.advance_air(self,{"session":scope,"sequence":_sequence+1,"delta":delta,"forward":forward,"placement_serial":body.serial,"posture":posture,"start":{"velocity":initial_velocity,"takeoff":takeoff} if starting_air else {},"policy":flight_policy,"steering":velocity,"enhanced":effects.enhanced and capability.voluntary_allowed and restrictions.voluntary,"slow_fall":effects.slow_fall})
		if motion.ok and not placement.air.takeoff.get("gait",{}).is_empty(): selected = placement.air.takeoff.gait.duplicate(true)
	else:
		motion = placement.advance_ground(self,{"session":scope,"sequence":_sequence+1,"delta":delta,"velocity":velocity,"forward":forward,"placement_serial":body.serial,"posture":posture})
		if motion.get("handoff_pending",false):
			var inherited := _inherit_platform()
			var detached: Dictionary = placement.finish_walkoff(self,_sequence+1,{"id":"walk-off-"+str(_sequence+1),"kind":"walk-off","gait":selected.duplicate(true)},inherited)
			if not detached.ok: return detached
			climbing.try_rappel(posture,forward,selected.direction.y)
	if not motion.ok:
		if _pending.is_empty(): core.actors.release_motion_activity(self,scope,actor)
		return motion
	if (flying or climb_plan.handled) and not sample.is_empty():
		# Flight first uses its inherited velocity. The mechanism then advances
		# and resolves any remaining actual overlap as a separate passive push;
		# a rising support is not applied once as carry and again as inheritance.
		var contact: Dictionary = placement.commit_air_mechanism(self,scope,mechanism_packet,profile.surface)
		if not _scope_current(context.session): return _retired_result()
		if contact.ok:
			motion.position = contact.position
			motion.base = contact.base
			motion.posture = contact.posture
			motion.passive_displacement += contact.passive
			motion.mechanism = contact.mechanism
			motion.mechanism_supported = contact.get("mechanism_supported",false)
			motion.mechanism_failure = contact.get("mechanism_failure","")
		else: motion.mechanism_failure = contact.get("reason","Air mechanism collision requires retained recovery.")
	if not sample.is_empty() and not placement.air.airborne and not motion.get("mechanism",{}).get("lethal",false):
		if motion.get("mechanism_supported",false) and not placement.air.airborne:
			var member: Dictionary = mechanisms.member_for_collider(sample,int(motion.get("mechanism_support_collider",sample.geometry.get_instance_id())))
			var linear: Vector3 = ((member.to.origin-member.from.origin)/delta).limit_length(2.0) if sample.get("family") == "source-mesh-group" else mechanism_packet.linear
			mechanisms.attachment = {"support":member.support,"revision":sample.revision,"local_point":member.to.affine_inverse()*motion.base,"velocity":linear+mechanism_packet.angular.cross(motion.base-member.to.origin),"linear":linear,"angular":mechanism_packet.angular,"center":member.to.origin}
		else: mechanisms.detach()
	if not motion.get("landing",{}).is_empty():
		placement.air.pending.session = scope
		placement.air.pending.actor = actor
		placement.air.pending.content = _content
		placement.air.pending.placement_serial = motion.placement_serial
		motion.landing = placement.air.pending.duplicate(true)
	_sequence += 1
	if wet_feet and motion.get("surface_distance",0.0)>0: motion.wading = true
	var moving: bool = motion.actual_metres_per_second > profile.moving_metres_per_second
	activity.context.motion.climbing = motion.get("climbing",false)
	activity.context.motion.running = selected.gait == "run" and moving and not activity.context.motion.climbing
	activity.context.motion.voluntary_motion = moving and (not flying or activity.context.motion.climbing)
	activity.context.motion.passive_motion = motion.passive_displacement.length_squared() > 0.000000001
	# A segment can grow only before its first delivery, while context and all
	# captured source revisions agree. Collision classification boundaries split it.
	var compatible: bool = not _pending.is_empty() and _pending.context.motion == activity.context.motion and _pending.context.breath == activity.context.breath and _pending.context.argonian == activity.context.argonian and _pending.providers.traits == activity.providers.traits and _pending.providers.interval == activity.providers.interval and _pending.revision == activity.revision and _pending.clock.numerator == activity.clock.numerator and _pending.clock.denominator == activity.clock.denominator and _captured_revisions[_pending.operation].speed_sources == selected.source_revisions
	if compatible and _captured_revisions[_pending.operation].restriction != restrictions: compatible = false
	if compatible and activity.clock.end_game-_pending.clock.start_game > 1000000000: compatible = false
	if compatible:
		activity.operation = _pending.operation
		activity.context.event = _pending.operation
		activity.source.component = _pending.operation
		activity.clock.interval = _pending.operation
		activity.clock.start_game = _pending.clock.start_game
		activity.clock.start_sim = _pending.clock.start_sim
		activity.providers.motion = _pending.providers.motion.duplicate(true)
	if not _captured_revisions.has(activity.operation): _captured_revisions[activity.operation] = {"capabilities":[capability.revision],"speed_sources":selected.source_revisions.duplicate(),"restriction_source":_restriction_identity,"restriction":restrictions.duplicate(true)}
	elif capability.revision not in _captured_revisions[activity.operation].capabilities: _captured_revisions[activity.operation].capabilities.append(capability.revision)
	if not _pending.is_empty() and not compatible:
		_after_pending = activity.duplicate(true)
	else:
		_pending = activity.duplicate(true)
		# The local envelope already owns its clock/provider copies. Transfer
		# it to the private proof. Pending and TIME still get independent trees.
		_proof = activity
	_present_origin(motion,delta)
	motion.performed_velocity = (motion.get("voluntary_displacement",Vector3.ZERO)+motion.get("passive_displacement",Vector3.ZERO))/delta
	motion.gait = selected.duplicate(true)
	motion.activity_operation = activity.operation
	motion.activity = {"ok":true,"phase":"performed-awaiting-boundary","operation":activity.operation}
	# Stage coherent physical/gait/performed results before any supplier or CHAR
	# callback can notify a scoped observer. Settlement updates follow by identity.
	last = motion.duplicate(true)
	# Capture original eligible proof even if a later owner rejects delivery.
	var captured: Variant = time_owner.capture_ground(activity.duplicate(true))
	if not _scope_current(activity.session): return _retired_result()
	if typeof(captured) != TYPE_BOOL or not captured: _stop("TIME failed to retain performed interval proof.")
	if motion.get("mechanism",{}).get("lethal",false):
		if not crush_outcomes.is_empty(): return _stop("Current crush still needs collision recovery.")
		_crush_sequence += 1
		crush_pending = {"id":"crush-"+str(_crush_sequence),"session":scope,"actor":actor,"content":_content,"source":sample.source,"support":sample.support,"revision":sample.revision,"evidence":motion.mechanism.duplicate(true),"phase":"health"}
		_crush_hold = core.gates.acquire("move-crush",scope,["simulation","input","save"])
	if not motion.get("mechanism_failure","").is_empty():
		if not mechanisms.pending_commit.is_empty() and _mechanism_hold == 0: _mechanism_hold = core.gates.acquire("move-mechanism",scope,["simulation","input","save"])
		_stop(motion.mechanism_failure)
	# TIME first retains the already performed eligible interval. Its proof then
	# permits CHAR settlement under the new landing continuation hold.
	if not motion.get("landing",{}).is_empty() and _landing_hold == 0: _landing_hold = core.gates.acquire("move-landing",scope,["simulation","input","save"])
	if not _after_pending.is_empty():
		var settled := _settle_one()
		if not settled.ok: return motion
	var preview: Dictionary = core.actors.preview_ground_activity(self,_pending)
	if not preview.ok: _stop("Performed ground prediction requires recovery: "+str(preview.get("reason","unavailable")))
	else: _must_settle = preview.settle or jumping or not motion.get("landing",{}).is_empty() or motion.get("contact_recovery",false) or not crush_pending.is_empty()
	if climbing.completion_pending:
		var settled := _settle_one()
		if not settled.ok: return motion
		var completion := activity.duplicate(true)
		completion.clock.start_game = completion.clock.end_game; completion.clock.start_sim = completion.clock.end_sim
		var award := {"jump":false,"award":true,"entry":climbing.state.entry,"phase":climbing.state.phase}
		settled = _movement_event(completion,award,context)
		if not settled.ok: _stop("Rappel practice delivery remains pending.")
	return motion

## Specialist movement shares the same sequence, TIME proof, CHAR custody and
## settlement. Immediate settlement keeps water/breath boundaries exact and does
## not retain completed movement intervals.
func _advance_traversal(delta: float, mode: Dictionary) -> Dictionary:
	if not _pending.is_empty():
		var settled := _settle_one()
		if not settled.ok: return settled
	_jump_edge.clear()
	# Specialist flight/water owns its physical mode. A prior deck contact is
	# not a continuing grounded attachment; actual geometry may still push it.
	mechanisms.detach()
	_platform.clear()
	if climbing.active(): climbing.release(Vector3.ZERO)
	var capability: Dictionary = core.actors.ground_capabilities(scope,actor)
	if not capability.ok: return capability
	var context := {"session":scope,"actor":actor,"content":_content,"revision":capability.revision,"sequence":_sequence+1,"rate":core.gates.intended_rate}
	_formula_operation = context.duplicate(true)
	var restrictions: Dictionary = restriction_owner.ground_restrictions(context.duplicate(true))
	var traits: Dictionary = traits_owner.ground_traits(context.duplicate(true))
	if not restrictions.get("ok",false) or not traits.get("ok",false): return {"ok":false,"reason":"Required traversal trait/restriction provider unavailable."}
	var posture: Dictionary
	if mode.mode == "swimming":
		posture = placement.prepare_swim_posture(self,scope,gait.desired_posture(input),profile.surface)
	else:
		posture = placement.prepare_flight_posture(self,scope,profile.surface)
	if not posture.ok: return posture
	var selected := gait.resolve(input,capability,_gait_profile,"walk","standing")
	if not selected.ok: return selected
	var facing: Dictionary = view.capture_facing(scope)
	if not facing.ok: return facing
	var intent := traversal.intent(mode.mode,facing,capability.voluntary_allowed and restrictions.voluntary)
	var speed: float = mode.capabilities.levitation_speed if mode.mode == "levitation" else minf(mode.policy.maximum_speed,selected.reference_metres_per_second*(1.0 if mode.capabilities.water_walking else float(capability.swimming)/mode.policy.skill_divisor+mode.policy.skill_add))
	var interval: Dictionary = time_owner.ground_interval(context.duplicate(true),delta)
	if not interval.get("ok",false): return interval
	var op: String = interval.clock.get("interval","")
	var activity := {"schema":"actor-activity-v2","session":scope,"actor":actor,"caller":interval.provider.get("id",""),"operation":op,"content":capability.content,"revision":capability.revision,"kind":"segment","context":{"motion":{"climbing":false,"running":false,"voluntary_motion":false,"passive_motion":false,"swimming":mode.mode == "swimming","riding":false,"athleticism":traits.athleticism,"improved_athleticism":traits.improved_athleticism},"argonian":traits.argonian,"event":op,"success":true,"breath":{"holding":mode.water.submerged and not mode.capabilities.water_breathing,"breathable":not mode.water.submerged,"water_breathing":mode.capabilities.water_breathing}},"clock":interval.clock.duplicate(true),"providers":{"motion":{"id":"ground-motion","revision":_sequence+1},"interval":interval.provider.duplicate(true),"traits":{"id":_trait_identity,"revision":traits.revision}},"source":{"source":"ground-motion","cause":"committed-traversal","component":op}}
	if not core.actors.activity_request_valid(activity): return {"ok":false,"reason":"Malformed traversal activity; no travel performed."}
	var cursor: Dictionary = activity.clock
	if cursor.start_game != capability.activity_game or cursor.start_sim != capability.activity_sim or capability.activity_owner not in ["",activity.caller] or cursor.ownership != "ordinary" or absf(float(cursor.end_sim-cursor.start_sim)-delta*1000000.0) > 1.001: return {"ok":false,"reason":"Traversal TIME/activity cursor mismatch."}
	for role: String in ["motion","interval","traits"]:
		var supplier: RefCounted = self if role == "motion" else time_owner if role == "interval" else traits_owner
		if not core.activity_owner(scope,supplier,activity.providers[role].id,role): return {"ok":false,"reason":"Required traversal provider binding absent."}
	var mechanism_packet: Dictionary = mechanisms.prepare(_sequence+1,placement.snapshot().serial,delta)
	if not mechanism_packet.ok: return mechanism_packet
	if not _scope_current(context.session) or not core.gates.simulation() or core.actors.ground_capabilities(scope,actor) != capability: return {"ok":false,"reason":"Traversal preparation changed its actor/scope."}
	var custody: Dictionary = core.actors.reserve_motion_activity(self,capability)
	if not custody.ok: return custody
	var forward := Vector3.FORWARD.rotated(Vector3.UP,deg_to_rad(-float(facing.yaw)))
	var motion: Dictionary = placement.advance_traversal(self,{"session":scope,"sequence":_sequence+1,"placement_serial":placement.snapshot().serial,"mode":mode.mode,"posture":posture,"velocity":intent*speed,"forward":forward,"delta":delta})
	if not motion.ok: core.actors.release_motion_activity(self,scope,actor); return motion
	if not mechanism_packet.sample.is_empty():
		var contact: Dictionary = placement.commit_air_mechanism(self,scope,mechanism_packet,profile.surface)
		if not _scope_current(context.session): return _retired_result()
		if contact.ok:
			motion.position = contact.position; motion.base = contact.base; motion.posture = contact.posture
			motion.passive_displacement += contact.passive; motion.mechanism = contact.mechanism
			motion.mechanism_failure = contact.get("mechanism_failure","")
			placement._state.physical.mode = mode.mode
		else: motion.mechanism_failure = contact.get("reason","Traversal push requires retained collision recovery.")
	_sequence += 1
	activity.context.motion.voluntary_motion = mode.mode == "swimming" and motion.actual_metres_per_second > profile.moving_metres_per_second
	activity.context.motion.passive_motion = motion.passive_displacement.length_squared() > 0.000000001
	_captured_revisions[activity.operation] = {"capabilities":[capability.revision],"speed_sources":selected.source_revisions.duplicate(),"restriction_source":_restriction_identity,"restriction":restrictions.duplicate(true)}
	_pending = activity.duplicate(true); _proof = activity.duplicate(true)
	_present_origin(motion,delta)
	motion.gait = selected; motion.activity_operation = activity.operation; motion.activity = {"ok":true,"phase":"performed-awaiting-boundary","operation":activity.operation}
	last = motion.duplicate(true)
	var captured: Variant = time_owner.capture_ground(activity.duplicate(true))
	if typeof(captured) != TYPE_BOOL or not captured: return _stop("TIME failed to retain traversal proof.")
	if motion.get("mechanism",{}).get("lethal",false):
		_crush_sequence += 1
		crush_pending = {"id":"crush-"+str(_crush_sequence),"session":scope,"actor":actor,"content":_content,"source":mechanism_packet.sample.source,"support":mechanism_packet.sample.support,"revision":mechanism_packet.sample.revision,"evidence":motion.mechanism.duplicate(true),"phase":"health"}
		_crush_hold = core.gates.acquire("move-crush",scope,["simulation","input","save"])
	if not motion.get("mechanism_failure","").is_empty(): _stop(motion.mechanism_failure)
	var settled := _settle_one()
	motion.activity = settled
	return motion

func vital_operation_current(request: Dictionary) -> bool:
	return request.get("session") == scope and core.snapshot().session == scope and ((request == _landing_request and not placement.air.pending.is_empty()) or (request == _crush_request and not crush_pending.is_empty()))

func retry_crush() -> Dictionary:
	if _busy or not _pending.is_empty() or not _jump_debt.is_empty(): return {"ok":false,"reason":"Settle performed activity before crush health."}
	if crush_pending.is_empty(): return {"ok":true,"unchanged":true}
	var origin := scope
	_busy = true
	if _crush_request.is_empty():
		var cap: Dictionary = core.actors.vital_projection(scope,actor)
		if not cap.ok:
			_busy = false
			return _stop("Crush CHAR unavailable; evidence retained.")
		_crush_request = {"schema":"vital-intake-v1","session":scope,"actor":actor,"caller":"move-landings","operation":crush_pending.id,"content":cap.content,"revision":cap.revision,"action":"damage","pool":"health","unit":"points","amount":cap.current.health,"attribution":{"source":crush_pending.source,"cause":"grounded-compression","component":crush_pending.id}}
	var health: Dictionary = core.actors.vital_intake(self,_crush_request)
	if not _scope_current(origin):
		_busy = false
		return _retired_result()
	crush_pending.health = health.duplicate(true)
	var dead: bool = health.get("schema") == "lethal-outcome-v1" and health.get("phase") == "dead"
	if not health.get("ok",false) and not dead:
		_busy = false
		return _stop("Crush health pending: "+str(health.get("reason","owner failure")))
	if not dead:
		var acknowledgment: Dictionary = core.actors.acknowledge_vital(self,_crush_request)
		if not _scope_current(origin):
			_busy = false
			return _retired_result()
		if not acknowledgment.get("ok",false):
			_busy = false
			return _stop("Crush acknowledgment pending.")
	crush_pending.phase = "committed"
	var released: Dictionary = core.actors.release_vital(self,_crush_request)
	if not _scope_current(origin):
		_busy = false
		return _retired_result()
	if not released.ok:
		_busy = false
		return _stop("Crush result release remains pending.")
	if not dead: crush_outcomes[crush_pending.id] = crush_pending.duplicate(true)
	var outcome := crush_pending.duplicate(true)
	crush_pending.clear()
	_crush_request.clear()
	# A prevented survivor still needs collision-owner recovery before the
	# retained unadvanced mechanism sample can proceed. No immunity or replay.
	if dead:
		core.gates.release(_crush_hold,"move-crush")
		_crush_hold = 0
	if _hold != 0 and reason.begins_with("Crush"):
		core.gates.release(_hold,"ground-continuation")
		_hold = 0
	reason = "" if dead else "Crush prevented; safe mechanism recovery required."
	_busy = false
	return {"ok":true,"outcome":outcome,"recovery_required":not dead}

## Prevention grants survival, not collision immunity. Only the current mechanism
## owner can qualify a new safe proposal while gated; no time or pose is replayed.
func recover_crush(provider: RefCounted, outcome: String, delta: float) -> Dictionary:
	if _busy or not crush_pending.is_empty() or not _pending.is_empty() or not crush_outcomes.has(outcome) or crush_outcomes[outcome].get("health",{}).get("phase") != "prevented" or mechanisms.provider == null or mechanisms.provider.get_ref() != provider or not core.activity_owner(scope,provider,mechanisms.source,"motion") or not is_finite(delta) or delta <= 0 or delta > 0.1: return {"ok":false,"reason":"Settled current prevented crush and original mechanism owner required."}
	if _crush_hold == 0 or core.gates.simulation(): return {"ok":false,"reason":"Retained crush recovery gate required."}
	var origin := scope
	_busy = true
	var packet: Dictionary = mechanisms.prepare(_sequence+1,placement.snapshot().serial,delta)
	if not _scope_current(origin):
		_busy = false
		return _retired_result()
	if not packet.ok:
		_busy = false
		return packet
	var posture: Dictionary = placement.prepare_ground_posture(self,scope,placement.snapshot().get("desired_posture","standing"),profile.surface,packet)
	if not _scope_current(origin):
		_busy = false
		return _retired_result()
	if not posture.ok or posture.get("mechanism",{}).get("lethal",true):
		_busy = false
		return {"ok":false,"reason":"New provider proposal still lacks full collision-valid body clearance."}
	crush_outcomes.erase(outcome) # Collision recovery fulfilled this obligation.
	core.gates.release(_crush_hold,"move-crush")
	_crush_hold = 0
	reason = ""
	_busy = false
	return {"ok":true,"native_save_ready":false}

func retry_mechanism() -> Dictionary:
	if _busy or not _pending.is_empty() or not crush_pending.is_empty(): return {"ok":false,"reason":"Settle activity/consequences before mechanism acknowledgment."}
	var had_pending: bool = not mechanisms.pending_commit.is_empty()
	var own_message := reason.begins_with("Mechanism acknowledgment")
	_busy = true
	var result := mechanisms.retry_commit()
	_busy = false
	if had_pending and result.ok and _mechanism_hold != 0:
		core.gates.release(_mechanism_hold,"move-mechanism")
		_mechanism_hold = 0
	if had_pending and result.ok and _hold != 0 and own_message:
		core.gates.release(_hold,"ground-continuation")
		_hold = 0
	if had_pending and result.ok and own_message: reason = ""
	return result

func capture_ground_state() -> Dictionary:
	if mechanisms.provider == null or core.gates.simulation() or not crush_pending.is_empty() or not mechanisms.pending_commit.is_empty(): return {"ok":false,"reason":"Settled gated mechanism/consequence checkpoint required; plain motion uses its air checkpoint."}
	var mechanism := mechanisms.checkpoint()
	if not mechanism.get("ok",false): return mechanism
	var state := _capture_air_checkpoint()
	if not state.ok: return state
	if not mechanisms.checkpoint_current(mechanism): return {"ok":false,"reason":"Mechanism state changed during checkpoint preparation."}
	return {"ok":true,"air":state,"mechanism":mechanism,"crush_outcomes":crush_outcomes.duplicate(true),"crush_sequence":_crush_sequence,"desired":placement.snapshot().get("desired_posture"),"forced":placement.snapshot().get("forced_posture",{}),"native_save_ready":false}

func restore_ground_state(state: Dictionary) -> Dictionary:
	if _busy or state.size() != 8 or state.get("native_save_ready") != false or not state.get("air") is Dictionary or not state.get("mechanism") is Dictionary or not mechanisms.checkpoint_current(state.mechanism) or state.get("crush_outcomes") != crush_outcomes or state.get("crush_sequence") != _crush_sequence or state.get("desired") != placement.snapshot().get("desired_posture") or state.get("forced") != placement.snapshot().get("forced_posture",{}): return {"ok":false,"reason":"Current mechanism/geometry must precede exact owner reconstruction."}
	var restored := _restore_air_checkpoint(state.get("air",{}))
	if restored.ok:
		gait.crouch_selected = state.desired == "crouched"
	return restored

## Supported settled in-memory owner boundary, deliberately not a native SAVE
## reconstruction API. CHAR revision and physical checkpoint prevent rewinding a
## newer consequence. Input and camera interpolation are never durable authority.
func capture_air_state() -> Dictionary:
	if mechanisms.provider != null: return {"ok":false,"reason":"Bound mechanisms require the complete ground owner checkpoint."}
	return _capture_air_checkpoint()

func _capture_air_checkpoint() -> Dictionary:
	if _busy or not _pending.is_empty() or not _jump_debt.is_empty() or not placement.air.pending.is_empty(): return {"ok":false,"reason":"Settle required movement consequences before snapshot."}
	var body: Dictionary = placement.ground_context(scope)
	var cap: Dictionary = core.actors.vital_projection(scope,actor)
	if not body.ok or not cap.ok: return {"ok":false,"reason":"Current owner checkpoint unavailable."}
	return {"ok":true,"schema":"move-air-checkpoint-v2","session":scope,"actor":actor,"content":_content,"actor_revision":cap.revision,"sequence":_sequence,"serial":body.serial,"position":body.position,"posture":body.physical.posture,"air":placement.air.snapshot(),"native_save_ready":false}

func restore_air_state(s: Dictionary) -> Dictionary:
	if mechanisms.provider != null: return {"ok":false,"reason":"Bound mechanisms require the complete ground owner checkpoint."}
	return _restore_air_checkpoint(s)

func _restore_air_checkpoint(s: Dictionary) -> Dictionary:
	if _busy or core.gates.simulation() or not _pending.is_empty() or not _jump_debt.is_empty() or not placement.air.pending.is_empty() or s.size() != 12 or s.get("schema") != "move-air-checkpoint-v2" or s.get("session") != scope or s.get("actor") != actor or s.get("content") != _content or s.get("sequence") != _sequence or s.get("native_save_ready") != false or not preload("res://scripts/move/air_history.gd").valid(s.get("air")): return {"ok":false,"reason":"Gated settled current owner checkpoint required."}
	var body: Dictionary = placement.ground_context(scope)
	var cap: Dictionary = core.actors.vital_projection(scope,actor)
	if not body.ok or not cap.ok or cap.revision != s.get("actor_revision") or body.serial != s.get("serial") or body.position != s.get("position") or body.physical.posture != s.get("posture") or s.air != placement.air.snapshot(): return {"ok":false,"reason":"Changed owner/CHAR checkpoint cannot rewind motion or consequences."}
	placement.air.restore(s.air)
	input.invalidate("air owner restore")
	gait.reset(scope)
	gait.crouch_selected = body.physical.posture == "crouched"
	_view_height = NAN
	_view_base_y = NAN
	_physical_base_y = NAN
	feedback.reset(scope,body.serial,_sequence)
	view.reset_feedback()
	presentation_reset.emit(scope,body.serial,feedback.cue_sequence)
	return {"ok":true,"native_save_ready":false}

## Pull required health outcome; optional feedback observes only settled results.
## Exact retries keep the original CHAR request even if its revision has advanced.
func retry_landing() -> Dictionary:
	if _busy or not _pending.is_empty() or not _jump_debt.is_empty(): return {"ok":false,"reason":"Settle movement activity before landing health."}
	var operation_scope := scope
	var outcome: Dictionary = placement.air.pending
	if outcome.is_empty(): return {"ok":true,"unchanged":true}
	if _landing_hold == 0: _landing_hold = core.gates.acquire("move-landing",scope,["simulation","input","save"])
	_busy = true
	if outcome.phase == "resolved-distance":
		_formula_operation = {"session":scope,"landing":outcome.id,"sequence":_sequence}
		var damage: Dictionary = core.formulas.invoke("move.landing-damage",{"profile":air_policy.duplicate(true),"distance":outcome.distance},core,self,scope,_formula_operation)
		if not _scope_current(operation_scope):
			_busy = false
			return _retired_result()
		if not damage.ok:
			_busy = false
			return _stop("Landing formula failed; retained distance requires recovery.")
		outcome.damage = int(damage.value)
		outcome.hard = outcome.distance > air_policy.hard_distance
		outcome.phase = "health"
	if _landing_request.is_empty():
		var cap: Dictionary = core.actors.vital_projection(scope,actor)
		if not cap.ok:
			_busy = false
			return _stop("Landing CHAR unavailable.")
		_landing_request = {"schema":"vital-intake-v1","session":scope,"actor":actor,"caller":"move-landings","operation":outcome.id,"content":cap.content,"revision":cap.revision,"action":"damage","pool":"health","unit":"points","amount":outcome.damage,"attribution":{"source":"ground-motion","cause":"fall","component":outcome.id}}
	var result: Dictionary = core.actors.vital_intake(self,_landing_request)
	if not _scope_current(operation_scope):
		_busy = false
		return _retired_result()
	outcome.health = result.duplicate(true)
	var death: bool = result.get("schema") == "lethal-outcome-v1" and result.get("phase") == "dead"
	if not result.get("ok",false) and not death:
		_busy = false
		return _stop("Landing health remains pending: "+str(result.get("reason","owner failure")))
	if not death:
		var acknowledged: Dictionary = core.actors.acknowledge_vital(self,_landing_request)
		if not _scope_current(operation_scope):
			_busy = false
			return _retired_result()
		if not acknowledged.get("ok",false):
			_busy = false
			return _stop("Landing acknowledgment remains pending.")
	outcome.phase = "committed"
	var released: Dictionary = core.actors.release_vital(self,_landing_request)
	if not _scope_current(operation_scope):
		_busy = false
		return _retired_result()
	if not released.ok:
		_busy = false
		return _stop("Landing result release remains pending.")
	placement.air.pending = {}
	placement.air.takeoff = {}
	_landing_request = {}
	core.gates.release(_landing_hold,"move-landing")
	_landing_hold = 0
	if _hold != 0:
		core.gates.release(_hold,"ground-continuation")
		_hold = 0
	reason = ""
	landed.emit(outcome.duplicate(true))
	if not _scope_current(operation_scope):
		_busy = false
		return _retired_result()
	feedback.landing(outcome,_sequence)
	if not _scope_current(operation_scope):
		_busy = false
		return _retired_result()
	if outcome.hard: view.feedback_landing(scope)
	_busy = false
	return {"ok":true,"outcome":outcome.duplicate(true)}

## Physical commitment precedes presentation. Smoothing uses eligible simulated
## delta only. A blocked visual path snaps; it cannot move the body or facing.
func _present_origin(motion: Dictionary, delta: float) -> void:
	var tuning: Dictionary = profile.surface
	var target_height: float = tuning.crouched_eye if motion.posture.actual == "crouched" else tuning.standing_eye
	if motion.posture.actual == "swimming": target_height = core.actors.definitions.query("move.traversal","policy","player").record.value.swim_eye
	var base_y: float = motion.base.y
	if is_nan(_view_height): _view_height = target_height
	if is_nan(_view_base_y): _view_base_y = base_y
	if is_nan(_physical_base_y): _physical_base_y = base_y
	var vertical_correction: float = motion.get("stair_correction",0.0)
	if not placement.air.airborne and motion.get("landing",{}).is_empty():
		# Cap rolling and finite tread following are also automatic grounded
		# height changes. Only smoothing explicit lifts misses these stair arcs.
		vertical_correction = base_y-_physical_base_y-motion.get("passive_displacement",Vector3.ZERO).y
	_view_base_y += base_y-_physical_base_y-vertical_correction
	_physical_base_y = base_y
	# Several treads can pass inside the smoothing interval at running speed.
	# A one-step clamp repeatedly snapped accumulated lag at every next riser.
	_view_base_y = clampf(_view_base_y,base_y-tuning.step_up*3.0,base_y+tuning.step_down*3.0)
	_view_height = move_toward(_view_height,target_height,absf(tuning.standing_eye-tuning.crouched_eye)*delta/tuning.posture_seconds)
	var decay := exp(-delta/tuning.stair_seconds)
	_view_base_y = base_y+(_view_base_y-base_y)*decay
	var safe := Vector3(motion.position.x,base_y+target_height,motion.position.z)
	var visual := Vector3(motion.position.x,_view_base_y+_view_height,motion.position.z)
	if delta > 0 and not placement.air.airborne and absf(visual.y-safe.y) > tuning.contact_gap:
		var travel: Vector3 = motion.get("voluntary_displacement",Vector3.ZERO)
		travel.y = 0
		var ahead: Vector3 = (travel*(tuning.stair_seconds*2.0/delta)).limit_length(tuning.step_up+tuning.step_down)
		if ahead.length_squared() > 0.000001:
			# Begin shortening excess lag before the eye crosses a lower stair
			# arch/ceiling. This is only a bounded presentation clearance probe.
			var future_clear: float = placement.ground_view_fraction(self,safe+ahead,visual+ahead,tuning.camera_radius)
			var limit: float = lerpf(safe.y,visual.y,future_clear)
			if visual.y > safe.y and _view_height == target_height:
				# On a fast descent the eye can lag several risers behind.
				# Start closing excess lag before reaching an arch. Blend in
				# the forecast instead of applying a second full drop there.
				limit = minf(lerpf(visual.y,limit,0.5),safe.y+tuning.step_down*0.5)
			visual.y = lerpf(visual.y,limit,1.0-decay)
	# A full enclosing-sphere route, rather than collider height, bounds the
	# temporary visual eye. Open-room crouching can therefore remain smooth.
	var clear: float = placement.ground_view_fraction(self,safe,visual,tuning.camera_radius)
	visual = safe.lerp(visual,clear)
	_view_base_y = visual.y-_view_height
	motion.view_position = visual

func retire(session: String) -> void:
	if session != scope: return
	measure_source_motion = false; source_costs.clear()
	climbing.retire()
	traversal.leave()
	last.clear()
	feedback.reset("",-1)
	mechanisms.detach()
	mechanisms.provider = null
	mechanisms.previous.clear()
	mechanisms.pending_commit.clear()
	mechanisms.scope = ""
	crush_pending.clear()
	crush_outcomes.clear()
	_crush_sequence = 0
	_crush_request.clear()
	_crush_hold = 0
	_mechanism_hold = 0
	# Scoped work ends here; callbacks cannot enter a replacement session.
	_pending.clear()
	_after_pending.clear()
	_captured_revisions.clear()
	_attempted = false
	_must_settle = false
	_proof = {}
	_jump_edge.clear()
	_jump_sequence = 0
	_jump_input_sequence = 0
	_jump_proof.clear()
	_jump_debt.clear()
	_landing_request.clear()
	_air_sources.clear()
	_air_effect_snapshot.clear()
	_platform.clear()
	_landing_hold = 0
	gait.reset("")
	scope = ""
	time_owner = null
	traits_owner = null
	restriction_owner = null
	_hold = 0
	reason = "Ground scope retired."

func dispose() -> void:
	gait.formula = Callable()
	input.invalidated.disconnect(gait.interrupt)
	input.invalidated.disconnect(_interrupt_jump)
	input.invalidated.disconnect(traversal.reset)
	core.retiring.disconnect(retire)
	placement.pose_committed.disconnect(_placed)
	for event: Signal in [committed,failed,landed,feedback_ready,presentation_reset,feedback.cue,feedback.noise_distance]:
		for connection: Dictionary in event.get_connections(): event.disconnect(connection.callable)
	mechanisms.core = null
	mechanisms.previous.clear()
	mechanisms.pending_commit.clear()
