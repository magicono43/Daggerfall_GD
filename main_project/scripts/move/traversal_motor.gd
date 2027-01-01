extends RefCounted
## One specialist in ground_coordinator's authority phase; never a second motor.
var owner: WeakRef
var _mode := ""
var _blocked := {} # Only vertical actions already held on entry.
func _init(ground: RefCounted) -> void: owner = weakref(ground)
func reset(_reason := "") -> void:
	_blocked.clear()

func released(action: String) -> void:
	# Release and a fresh press can both arrive between physics ticks.
	_blocked.erase(action)

func inspect() -> Dictionary:
	var g: RefCounted = owner.get_ref()
	# Reuse MOVE's immutable DATA lookup, never its current physical water facts.
	# Legacy/custom placement keeps the original point-query dispatch.
	var policy: Dictionary
	if g.placement.has_method("prepared_player_queries") and g.placement.prepared_player_queries() == true and g.placement.has_method("_water_policy"):
		policy = g.placement._water_policy("move.traversal")
	else:
		var read: Dictionary = g.core.actors.definitions.query("move.traversal","policy","player")
		policy = {"ok":true,"value":read.record.value} if read.ok else read
	if not policy.ok: return policy
	var caps: Dictionary = preload("res://scripts/magic/traversal.gd").capabilities(g.core.timed_effects,g.actor)
	var water: Dictionary = g.placement.traversal_water_context()
	if not water.ok: return water
	var may_receive: bool = not g.placement.air.airborne or g.placement.air.protections.has("@move/swimming") or water.safe_landing
	var mode := "levitation" if caps.levitation else "swimming" if water.swimming and may_receive else ""
	return {"ok":true,"mode":mode,"capabilities":caps,"water":water,"policy":policy.value.duplicate(true)}
func active() -> bool:
	var g: RefCounted = owner.get_ref()
	if g.scope.is_empty(): return false
	var read := inspect()
	return read.ok and not read.mode.is_empty()
func intent(mode: String, facing: Dictionary, allowed: bool) -> Vector3:
	var g: RefCounted = owner.get_ref()
	if _mode != mode:
		_mode = mode
		reset()
		for action in ["jump","crouch","float_up","float_down"]:
			if g.input.held(action): _blocked[action] = true
	if not allowed or g.gait.landing_hold: return Vector3.ZERO
	var pair: Vector2 = g.input.movement()
	var up: bool = g.input.held("jump") and not _blocked.has("jump")
	var down: bool = g.input.held("crouch") and not _blocked.has("crouch")
	var value := Vector3(pair.x,0.0,pair.y)
	if mode == "levitation":
		up = up or (g.input.held("float_up") and not _blocked.has("float_up"))
		down = down or (g.input.held("float_down") and not _blocked.has("float_down"))
		# View pitch is positive looking down. Camera forward is local -Z.
		value = value.rotated(Vector3.RIGHT,deg_to_rad(-float(facing.pitch)))
	value.y += int(up)-int(down)
	return value.rotated(Vector3.UP,deg_to_rad(-float(facing.yaw))).limit_length()
func leave() -> void: _mode = ""; reset()
