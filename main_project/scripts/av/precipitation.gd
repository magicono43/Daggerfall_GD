extends Node3D
## A view-local shower, or a fixed column inside an authored opening.
var _precipitation: CPUParticles3D
var _showers := {}
var _quads := {}
var _fall := ""
var camera: Camera3D
var _bounds := AABB()

func prepare_precipitation(bounds := AABB()) -> void:
	_bounds = bounds
	set_process(false)
	# Register the two transparent draw variants with the renderer while
	# covered. No particles, RNG or per-frame work until precipitation.
	if DisplayServer.get_name()!="headless":
		for kind in ["rain","snow"]:
			_quads[kind] = _quad(kind=="snow")

## At most one emitter per kind, even if a new front interrupts a fade.
## Retarget in place so individual drops and flakes retain their phase.
func _weather(sky: String, seconds: float) -> void:
	if DisplayServer.get_name()=="headless" or not is_instance_valid(camera):
		set_process(false)
		return
	var next := "snow" if sky=="Snow" else ("rain" if sky in ["Rain","Thunder"] else "")
	if next==_fall and seconds>0: return
	_fall = next
	if next!="" and not _showers.has(next):
		_showers[next] = _shower(next,seconds==0)
	_precipitation = null if next=="" else _showers[next].node
	for kind: String in _showers.keys():
		var shower: Dictionary = _showers[kind]
		var alpha: float = shower.opacity if kind==next else 0.0
		if shower.tween!=null: shower.tween.kill()
		if seconds==0:
			shower.material.albedo_color.a = alpha
			if alpha==0: _remove_shower(kind)
		else:
			shower.tween = create_tween()
			shower.tween.tween_property(shower.material,"albedo_color:a",alpha,seconds)
			if alpha==0: shower.tween.tween_callback(_remove_shower.bind(kind))
	set_process(not _bounds.has_volume() and not _showers.is_empty())

func _remove_shower(kind: String) -> void:
	_showers[kind].node.free()
	_showers.erase(kind)
	if _showers.is_empty(): set_process(false)

func _shower(next: String, covered: bool) -> Dictionary:
	var flakes := next=="snow"
	# Small, bounded showers. Avoid compiling a particle compute pipeline
	# on the first live transition. Like PlayerAdvanced, move the whole
	# volume with its frame so a rebase cannot strand drops at the old origin.
	var particles := CPUParticles3D.new()
	particles.local_coords = true
	particles.fixed_fps = 30
	particles.amount = 768 if flakes else 1152
	particles.lifetime = 4.0 if flakes else 0.85
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	particles.emission_box_extents = Vector3(9,0.25,9)
	particles.direction = Vector3(0.08,-1.0,0.04)
	particles.spread = 16 if flakes else 2
	particles.gravity = Vector3(0,-0.16 if flakes else -2.4,0)
	particles.initial_velocity_min = 1.6 if flakes else 9.5
	particles.initial_velocity_max = 2.1 if flakes else 10.5
	var quad: QuadMesh = _quads[next]
	var material: StandardMaterial3D = quad.material
	var opacity := 0.68 if flakes else 0.34
	material.albedo_color.a = opacity if covered else 0.0
	particles.mesh = quad
	if _bounds.has_volume():
		# Vertical, constant speed. Reserve room for the quad and a simulation
		# step at either end so a shower never crosses into the floor below.
		var size := _bounds.size
		var speed := minf(size.y*3,2.0 if flakes else 10.0)
		particles.amount = clampi(ceili(size.x*size.z*3),1,particles.amount)
		particles.position = _bounds.get_center()+Vector3.UP*(size.y*0.5-0.1)
		particles.emission_box_extents = Vector3(size.x*0.5-0.02,0,size.z*0.5-0.02)
		particles.direction = Vector3.DOWN
		particles.spread = 0
		particles.gravity = Vector3.ZERO
		particles.initial_velocity_min = speed
		particles.initial_velocity_max = speed
		particles.lifetime = (size.y-0.2)/speed-1.0/particles.fixed_fps
	else:
		particles.position = camera.global_position+Vector3.UP*4.0
	particles.preprocess = particles.lifetime if covered else 0.0
	add_child(particles)
	return {"node":particles,"material":material,"opacity":opacity,"tween":null}

static func _quad(flakes: bool) -> QuadMesh:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED if flakes else BaseMaterial3D.BILLBOARD_FIXED_Y
	material.albedo_color = Color(0.88,0.9,0.97,0)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.024,0.024) if flakes else Vector2(0.007,0.18)
	quad.material = material
	quad.get_rid()
	return quad

func _process(_delta: float) -> void:
	if not is_instance_valid(camera):
		set_process(false)
		return
	var point := camera.global_position+Vector3.UP*4.0
	for kind: String in _showers: _showers[kind].node.position = point
