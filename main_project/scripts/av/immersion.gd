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
	if immersed:
		_compose()
		set_process(true)
	else:
		_clear_overlay()
		set_process(false)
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
	# At full depth the only changing base input is ambient energy.
	if immersed and _blend==1 and _overlay!=null:
		var energy: float = _base.ambient_light_energy*_profile.get("attenuation",0.55)
		if not is_equal_approx(_overlay.ambient_light_energy,energy): _overlay.ambient_light_energy = energy
		return
	var seconds: float = _profile.get("blend",0.2)
	_blend = move_toward(_blend,float(immersed),delta/seconds if seconds>0 else 1.0)
	if _blend>0: _compose()
	else:
		_clear_overlay()
		set_process(false)

func _compose() -> void:
	if _overlay==null:
		_overlay = _base.duplicate()
		# Water is a density overlay, even above a depth-fogged exterior.
		_overlay.fog_mode = Environment.FOG_MODE_EXPONENTIAL
		_overlay.fog_enabled = true
		_camera.environment = _overlay
	var tint: Array = _profile.get("color",[14.0/255,25.0/255,21.0/255])
	var density := 0.0
	if _base.fog_enabled:
		density = _base.fog_density
		if _base.fog_mode==Environment.FOG_MODE_DEPTH:
			density /= maxf(1.0,_base.fog_depth_end)
	_overlay.fog_density = lerpf(density,_profile.get("fog",0.25),_blend)
	_overlay.fog_light_color = _base.fog_light_color.lerp(Color(tint[0],tint[1],tint[2]),_blend)
	_overlay.fog_sky_affect = lerpf(_base.fog_sky_affect,1.0,_blend)
	_overlay.ambient_light_energy = _base.ambient_light_energy*lerpf(1.0,_profile.get("attenuation",0.55),_blend)

func _exit_tree() -> void:
	_clear_overlay()

func _clear_overlay() -> void:
	if is_instance_valid(_camera) and _overlay!=null and _camera.environment==_overlay: _camera.environment = null
	_overlay = null
