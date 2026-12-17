extends RefCounted
## MOVE resolved facing; UI context owns eligibility. Degrees, seconds and UI pixels.
signal origin_committed(eye: Vector3)
signal direction_committed(forward: Vector3)
const Configuration = preload("res://scripts/input/binding_configuration.gd")
var input: RefCounted
var viewport: Viewport
var camera: Camera3D
var composition: Node # Checked display-to-actual-camera geometry, when composed.
var cursor_mode := false
var requested_mouse_mode := Input.MOUSE_MODE_VISIBLE
var cursor := Vector2.ZERO
var facing := Vector2.ZERO # yaw, pitch; positive pitch looks down.
var _presented_facing := Vector2.ZERO
var _response := Configuration.response_defaults()
var _motion := Vector2.ZERO
var _mouse_received := false
var _tail := Vector2.ZERO
var _velocity := Vector2.ZERO
var _source := ""
var _eligible := false
var _fence := true
var _scope := ""
var _serial := 0
var _gestures := {}
var _death_scope := ""
var _death_position := Vector3.ZERO
var committed_eye := Vector3.ZERO
var cosmetic_offset := Vector3.ZERO
var _landing_offset := 0.0

## Actual resolved gameplay view; the independent map camera never reaches here.
func automap_context(scope: String) -> Dictionary:
	if scope != input.core.snapshot().session or not is_instance_valid(camera): return {"ok":false}
	return {"ok":true,"eye":camera.global_position-cosmetic_offset,"forward":-camera.global_basis.z,"right":camera.global_basis.x}

## Add support yaw to the actual retained facing; pending look remains additive.
func carry_yaw(session: String, radians: float) -> bool:
	if session != input.core.snapshot().session or not input.core.gates.simulation() or not is_finite(radians) or absf(radians) > PI: return false
	facing.x = wrapf(facing.x-rad_to_deg(radians),-180,180)
	_present()
	return true

func feedback_landing(session: String) -> void:
	if session == input.core.snapshot().session: _landing_offset = 1.0

func reset_feedback() -> void:
	cosmetic_offset = Vector3.ZERO
	_landing_offset = 0.0

func movement_offset(session: String, delta: float, phase: float, eligible: bool, mounted: bool, policy: Dictionary) -> Vector3:
	if session != input.core.snapshot().session or not input.core.gates.simulation() or not is_finite(delta) or delta <= 0: return cosmetic_offset
	var target := Vector3.ZERO
	if not cursor_mode:
		if eligible:
			var strength: float = _response.mounted_bob_percent*policy.mounted_metres if mounted else _response.gait_bob_percent*policy.gait_metres
			target = Vector3(sin(phase*TAU)*0.5,sin(phase*TAU*2.0),0)*strength/100.0
		target.y -= _landing_offset*policy.landing_metres*_response.landing_camera_percent/100.0
	_landing_offset = maxf(0,_landing_offset-delta/0.18)
	cosmetic_offset = cosmetic_offset.lerp(target,1.0-exp(-delta/0.06))
	return cosmetic_offset

## The actual camera receives the safe offset. Targeting removes only that
## declared positional treatment from its actual projected origin; facing and
## projection remain the displayed camera's, never a hidden future look target.
func place_origin(baseline: Vector3, offset := Vector3.ZERO) -> void:
	if not _death_scope.is_empty(): return
	cosmetic_offset = offset
	if is_instance_valid(camera): camera.position = baseline+offset
	if baseline == committed_eye: return
	committed_eye = baseline
	origin_committed.emit(committed_eye)

func death_lower(scope: String, progress: float) -> bool:
	if scope != input.core.snapshot().session or input.core.snapshot().status != "dead" or not is_finite(progress) or progress < 0 or progress > 1: return false
	if not is_instance_valid(camera): return false
	if _death_scope.is_empty():
		_death_scope = scope
		_death_position = camera.global_position
	if _death_scope != scope: return false
	# Cosmetic local camera offset only; MOVE's physical pose never changes.
	var target := _death_position+Vector3(0,-0.65*progress,0)
	if progress > 0 and camera.is_inside_tree():
		var world := camera.get_world_3d()
		if world != null:
			var hit := world.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(_death_position,target))
			if not hit.is_empty(): target.y = minf(_death_position.y,hit.position.y+0.05)
	camera.global_position = target
	return true

func clear_death_view(scope: String) -> void:
	if scope != _death_scope: return
	if is_instance_valid(camera): camera.global_position = _death_position
	_death_scope = ""

func _init(actions: RefCounted, target: Viewport, presentation: Camera3D) -> void:
	input = actions
	viewport = target
	camera = presentation
	input.invalidated.connect(_invalidated)
	input.mouse_motion.connect(_mouse)
	input.pointer_observed.connect(_pointer_observed)
	input.core.retiring.connect(_retire)
	_sync()

func dispose() -> void:
	input.invalidated.disconnect(_invalidated)
	input.mouse_motion.disconnect(_mouse)
	input.pointer_observed.disconnect(_pointer_observed)
	if input.pointer_guard == Callable(self,"_pointer_allowed"): input.pointer_guard = Callable()
	input.core.retiring.disconnect(_retire)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func can_configure(candidate: Dictionary) -> bool:
	return Configuration.valid(candidate)

func configure(candidate: Dictionary) -> bool:
	if not can_configure(candidate): return false
	_response = candidate.response.duplicate(true)
	if is_instance_valid(camera) and _death_scope.is_empty(): camera.position -= cosmetic_offset
	reset_feedback()
	clear_pending()
	return true

func clear_pending() -> void:
	_motion = Vector2.ZERO
	_mouse_received = false
	_tail = Vector2.ZERO
	_velocity = Vector2.ZERO
	_source = ""
	_fence = true

func _invalidated(_reason: String) -> void:
	clear_pending()
	_gestures.clear(); _stick_reservations.clear()
	_sync()

func _retire(_old_scope: String) -> void:
	reset_feedback()
	clear_death_view(_old_scope)
	cursor_mode = false
	_scope = ""
	facing = Vector2.ZERO
	clear_pending()
	_gestures.clear(); _stick_reservations.clear()
	_present()

func _sync() -> void:
	var scope: String = input.core.gates.session
	if scope != _scope:
		_scope = scope
		cursor_mode = false
		clear_pending()
	var eligible: bool = input.core.gates.gameplay_input() and input.windows.top().is_empty()
	if eligible != _eligible:
		_eligible = eligible
		clear_pending()
		if eligible and cursor_mode: _center_cursor()
	var mode := Input.MOUSE_MODE_CAPTURED if eligible and not cursor_mode else Input.MOUSE_MODE_VISIBLE
	if not eligible and input.windows.top().get("data",{}).get("cursor") == "hidden": mode = Input.MOUSE_MODE_HIDDEN
	requested_mouse_mode = mode
	if Input.mouse_mode != mode: Input.mouse_mode = mode

func _center_cursor() -> void:
	cursor = composition.world_center() if is_instance_valid(composition) else viewport.get_visible_rect().get_center()
	if DisplayServer.get_name() != "headless": viewport.warp_mouse(cursor)

func _mouse(event: InputEventMouseMotion) -> void:
	_sync()
	if not _eligible or _fence: return
	if cursor_mode:
		cursor = _clamp_cursor(event.position)
	elif _gestures.is_empty():
		_motion += event.relative
		_mouse_received = not event.relative.is_zero_approx() or _mouse_received

func _pointer_observed(point: Vector2) -> void:
	_sync()
	if _eligible and cursor_mode: cursor = _clamp_cursor(point)

func _pointer_allowed(point: Vector2) -> bool:
	if not cursor_mode: return true
	if not is_instance_valid(composition) or not composition.geometry.get("ok",false): return viewport.get_visible_rect().has_point(point)
	return composition.world_point(point).ok

func toggle() -> bool:
	_sync()
	if not _eligible: return false
	cursor_mode = not cursor_mode
	input.invalidate("gameplay cursor changed")
	clear_pending()
	if cursor_mode: _center_cursor()
	_sync()
	return true

func center() -> void:
	facing.y = 0.0
	clear_pending()
	_present()

func capture_facing(scope: String) -> Dictionary:
	if scope.is_empty() or scope != input.core.gates.session: return {"ok":false}
	return {"ok":true,"version":1,"yaw":facing.x,"pitch":facing.y}

func place_facing(scope: String, value: Dictionary, native_load := false) -> bool:
	if scope.is_empty() or scope != input.core.gates.session or value.get("version") != 1: return false
	for field: String in ["yaw","pitch"]:
		if typeof(value.get(field)) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(float(value[field])): return false
	if absf(value.pitch) > 89.0: return false
	facing = Vector2(wrapf(value.yaw,-180.0,180.0),value.pitch)
	if is_instance_valid(composition): composition.reset_temporal()
	input.invalidate("explicit facing changed")
	clear_pending()
	_gestures.clear(); _stick_reservations.clear()
	if native_load: cursor_mode = false
	_present()
	_sync()
	return true

func reserve_mouse(requester: String, scope: String, eligible_gesture: bool) -> Dictionary:
	_sync()
	if requester.is_empty() or scope != _scope or not _eligible or not eligible_gesture: return {}
	_serial += 1
	var token := {"id":_serial,"requester":requester,"scope":scope}
	_gestures[_serial] = token.duplicate(true)
	clear_pending()
	return token

func release_mouse(token: Dictionary) -> bool:
	if not _gestures.has(token.get("id")) or _gestures[token.id] != token: return false
	_gestures.erase(token.id)
	clear_pending()
	return true

var _stick_reservations := {}
func reserve_stick(requester: String, scope: String, eligible_gesture: bool) -> Dictionary:
	_sync()
	if requester.is_empty() or scope != _scope or not _eligible or not eligible_gesture: return {}
	_serial += 1
	var token := {"id":_serial,"requester":requester,"scope":scope}
	_stick_reservations[_serial] = token.duplicate(true)
	clear_pending()
	return token
func release_stick(token: Dictionary) -> bool:
	if not _stick_reservations.has(token.get("id")) or _stick_reservations[token.id] != token: return false
	_stick_reservations.erase(token.id); clear_pending()
	return true

func _clamp_cursor(value: Vector2) -> Vector2:
	var rect := viewport.get_visible_rect()
	return value.clamp(rect.position,rect.end)

func advance(delta: float) -> void:
	_sync()
	if not is_finite(delta) or delta < 0.0: return
	if not _eligible:
		clear_pending()
		return
	if _fence:
		_fence = false
		_motion = Vector2.ZERO
		return
	if cursor_mode:
		# UI reference space is 1280 wide; viewport stretch maps it to the screen.
		var scale := viewport.get_visible_rect().size.x / 1280.0
		var move: Vector2 = (input.stick(true) if _stick_reservations.is_empty() else Vector2.ZERO) * _response.cursor_speed * delta * scale
		cursor = _clamp_cursor(cursor + move)
		if not move.is_zero_approx() and DisplayServer.get_name() != "headless": viewport.warp_mouse(cursor)
		return
	var keyboard: Dictionary = input.keyboard_look()
	var source := "mouse" if _mouse_received else ("keyboard" if keyboard.held else "controller")
	var rate := Vector2.ZERO
	var impulse := Vector2.ZERO
	if source == "mouse":
		impulse = _motion * Vector2(_response.mouse_x,_response.mouse_y)
		if _response.mouse_invert: impulse.y = -impulse.y
	elif source == "keyboard": rate = keyboard.value * _response.keyboard_look
	else:
		rate = (input.stick(true) if _stick_reservations.is_empty() else Vector2.ZERO) * Vector2(_response.controller_x,_response.controller_y)
		if _response.controller_invert: rate.y = -rate.y
	_motion = Vector2.ZERO
	_mouse_received = false
	if source != _source:
		# A mouse impulse's tail remains eligible while there is no competing input.
		if _source == "mouse" and source == "controller" and rate.is_zero_approx() and not keyboard.held:
			source = "mouse"
		else:
			_tail = Vector2.ZERO
			_velocity = Vector2.ZERO
		_source = source
	var smoothing: bool = _response[source + "_smoothing"]
	var change := impulse if source == "mouse" else rate * delta
	if smoothing:
		var tau: float = _response[source + "_smoothing_seconds"]
		var decay := exp(-delta/tau)
		if source == "mouse":
			_tail += impulse
			change = _tail * (1.0-decay)
			_tail *= decay
		else:
			# Exact integral of dv/dt=(rate-v)/tau for a constant eligible rate.
			change = rate * delta + (_velocity-rate) * tau * (1.0-decay)
			_velocity = rate + (_velocity-rate) * decay
	else:
		_tail = Vector2.ZERO
		_velocity = Vector2.ZERO
	facing.x = wrapf(facing.x + change.x,-180.0,180.0)
	facing.y = clampf(facing.y + change.y,-89.0,89.0)
	if absf(facing.y) >= 89.0:
		_tail.y = 0.0
		_velocity.y = 0.0
	_present()

func _present() -> void:
	if not is_instance_valid(camera): return
	camera.rotation = Vector3(deg_to_rad(-facing.y),deg_to_rad(-facing.x),0.0)
	if facing != _presented_facing:
		_presented_facing = facing
		if camera.is_inside_tree(): direction_committed.emit(-camera.global_basis.z)

## Radius enclosing the perspective near plane, including its corners. MOVE's
## validated eye-clearance envelope must contain it before physical commitment.
func origin_clearance_radius() -> float:
	if not is_instance_valid(camera) or not camera.is_inside_tree(): return INF
	var projection := camera.get_camera_projection()
	if camera.projection != Camera3D.PROJECTION_PERSPECTIVE or not is_finite(projection.x.x) or not is_finite(projection.y.y) or projection.x.x <= 0 or projection.y.y <= 0: return INF
	return Vector3(camera.near/projection.x.x,camera.near/projection.y.y,camera.near).length()

func ray_context(scope: String) -> Dictionary:
	_sync()
	if scope != _scope or scope.is_empty() or not _eligible or not is_instance_valid(camera) or not camera.is_inside_tree(): return {"ok":false}
	var mapped := _camera_point(cursor_mode)
	if not mapped.ok: return {"ok":false}
	var point: Vector2 = mapped.point
	return {"ok":true,"scope":scope,"ticket":input.context_ticket(),"cursor_mode":cursor_mode,"point":point,"origin":camera.project_ray_origin(point)-cosmetic_offset,"displayed_origin":camera.project_ray_origin(point),"cosmetic_offset":cosmetic_offset,"direction":camera.project_ray_normal(point),"yaw":facing.x,"pitch":facing.y}

## Combat uses resolved camera-forward even in cursor mode. This projection is
## valid during a scoped recovery hold; input eligibility is an admission gate.
func combat_aim(scope: String, policy := "camera-forward") -> Dictionary:
	if scope.is_empty() or scope != input.core.snapshot().session or not is_instance_valid(camera) or not camera.is_inside_tree() or policy not in ["camera-forward","cursor"]: return {"ok":false}
	var mapped := _camera_point(policy == "cursor" and cursor_mode)
	if not mapped.ok: return {"ok":false}
	var point: Vector2 = mapped.point
	var parent_basis := Basis.IDENTITY
	if camera.get_parent() is Node3D: parent_basis = camera.get_parent().global_basis
	return {"ok":true,"origin":camera.project_ray_origin(point)-parent_basis*cosmetic_offset,"forward":camera.project_ray_normal(point).normalized()}

func ray_context_current(value: Dictionary) -> bool:
	var mapped := _camera_point(cursor_mode)
	if not mapped.ok: return false
	var point: Vector2 = mapped.point
	return is_instance_valid(camera) and camera.is_inside_tree() and value.get("origin") == camera.project_ray_origin(point)-cosmetic_offset and value.get("displayed_origin") == camera.project_ray_origin(point) and value.get("cosmetic_offset") == cosmetic_offset and value.get("direction") == camera.project_ray_normal(point) and value.get("ok",false) and input.context_current(value.get("ticket",{})) and value.get("yaw") == facing.x and value.get("pitch") == facing.y and value.get("point") == point and value.get("cursor_mode") == cursor_mode

func _camera_point(use_cursor: bool) -> Dictionary:
	if is_instance_valid(composition) and composition.geometry.get("ok",false): return composition.world_point(cursor if use_cursor else composition.world_center())
	return {"ok":true,"point":cursor if use_cursor else viewport.get_visible_rect().get_center()}

## Passive UI projection of the same resolved camera and displayed aim reference.
## Project north is -Z, east +X. Actual camera basis also includes parent facing.
func hud_projection(session: String) -> Dictionary:
	if session.is_empty() or session != input.core.snapshot().session or not is_instance_valid(camera) or not camera.is_inside_tree(): return {"ok":false}
	var forward := -camera.global_basis.z
	var heading := fposmod(rad_to_deg(atan2(forward.x,-forward.z)),360.0)
	var aim: Vector2 = cursor if cursor_mode else (composition.world_center() if is_instance_valid(composition) else viewport.get_visible_rect().get_center())
	var mapped := _camera_point(cursor_mode)
	return {"ok":mapped.ok,"heading":heading,"cardinal":["N","E","S","W"][posmod(roundi(heading/90.0),4)],"aim":aim,"cursor_mode":cursor_mode}
