extends Node
## A camera-local override. The underlying environment continues to receive
## light and weather changes while this view is below the surface.
var _camera: Camera3D
var _base: Environment
var _overlay: Environment
var _move: Node
var _scope: String
var _last := Vector3.INF
var _posture := ""
var _mode := ""
var _blend := 0.0
var _profile := {}
var immersed := false
signal changed(value: bool)
var samples := 0

func bind(camera: Camera3D, move: Node, scope: String, base: Environment, profile: Dictionary) -> bool:
	_camera = camera
	_move = move
	_scope = scope
	_base = base
	_profile = profile
	return snap()

func snap() -> bool:
	set_process(false)
	if not refresh(): return false
	_blend = float(immersed)
	if immersed: _compose()
	else: _exit_tree()
	return true

func refresh() -> bool:
	if not is_instance_valid(_move) or _move._actor_scope!=_scope: return false
	var pos: Vector3 = _move.frame_position()
	var physical: Dictionary = _move._state.physical
	if pos==_last and _mode==physical.mode and _posture==physical.posture: return true
	var sample: Dictionary = _move.immersed_view(_scope)
	samples += 1
	if not sample.ok: return false
	_last = pos
	_posture = physical.posture
	_mode = physical.mode
	if immersed!=sample.immersed:
		immersed = sample.immersed
		changed.emit(immersed)
		set_process(true)
	return true

func _physics_process(_delta: float) -> void:
	refresh()

func _process(delta: float) -> void:
	var seconds: float = _profile.get("blend",0.2)
	_blend = move_toward(_blend,float(immersed),delta/seconds if seconds>0 else 1.0)
	if _blend>0: _compose()
	else:
		_exit_tree()
		set_process(false)

func _compose() -> void:
	if _overlay==null: _overlay = _base.duplicate()
	var tint: Array = _profile.get("color",[14.0/255,25.0/255,21.0/255])
	_overlay.fog_enabled = true
	_overlay.fog_density = lerpf(_base.fog_density if _base.fog_enabled else 0.0,_profile.get("fog",0.25),_blend)
	_overlay.fog_light_color = _base.fog_light_color.lerp(Color(tint[0],tint[1],tint[2]),_blend)
	_overlay.fog_sky_affect = _blend
	_overlay.ambient_light_energy = _base.ambient_light_energy*lerpf(1.0,_profile.get("attenuation",0.55),_blend)
	_camera.environment = _overlay

func _exit_tree() -> void:
	if is_instance_valid(_camera) and _overlay!=null and _camera.environment==_overlay: _camera.environment = null
	_overlay = null
