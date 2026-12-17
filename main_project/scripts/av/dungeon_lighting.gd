extends Node3D
## View-local presentation rebuilt from the committed layout on entry and load.
## Only a bounded pool reaches the renderer. No per-frame scene queries.
const Data = preload("res://scripts/data/dungeon_lighting.gd")
const RESAMPLE_METRES := 0.75
const FADE_METRES := 5.0
const RETAIN_METRES := 1.0
# Reserve space beyond the full layout diagonal for props, movement and
# camera offsets. Even a 64 × 64 m corner-pivoted billboard fits inside it.
const DEPTH_MARGIN := 128.0

var scope := ""
var _cells := {}
var _active := {}
var _pool: Array[OmniLight3D] = []
var _last_sample := Vector3.INF
var _forward := Vector3.FORWARD
var _nearby: Array[Dictionary] = []
var _view_bias := 0.0
var _turn_cos := 1.0
var _snap_cos := 0.0
var _swap_seconds := 0.0
var _pending := {}
var _view_distance := 0.0
var _extent := AABB()
var _cluster_depth := 0.0
var _camera: Camera3D
var _original_far := 0.0
var _applied_far := 0.0
var _materials: RefCounted
var _shadow_limit := 0
var _attenuation := 1.0
var inventory := {}

func _init() -> void:
	set_process(false)

func prepare(profile: Dictionary, input: Dictionary) -> void:
	scope = input.session
	_view_distance = profile.view_distance
	_cluster_depth = profile.get("cluster_depth_metres",0.0)
	_extent = input.get("extent",AABB())
	_view_bias = profile.get("view_bias",0.0)
	_turn_cos = cos(deg_to_rad(profile.get("turn_degrees",Data.DEFAULT_TURN)))
	_snap_cos = cos(deg_to_rad(profile.get("snap_degrees",Data.DEFAULT_SNAP)))
	_swap_seconds = profile.get("swap_seconds",0.0)
	_shadow_limit = int(profile.shadow_limit)
	_attenuation = profile.classic.attenuation
	var atmosphere := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Data.color(profile.ambient.background)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Data.color(profile.ambient.color)
	environment.ambient_light_energy = profile.ambient.energy
	atmosphere.environment = environment
	add_child(atmosphere)
	var emitters := _resolve_sources(profile,input)
	for emitter: Dictionary in emitters:
		if emitter.energy <= 0: continue
		emitter.erase("fixture_distance")
		var cell := _cell_at(emitter.position)
		if not _cells.has(cell): _cells[cell] = []
		_cells[cell].append(emitter)
	for _index in mini(int(profile.light_limit),emitters.size()):
		var light := OmniLight3D.new()
		light.hide()
		light.light_bake_mode = Light3D.BAKE_DISABLED
		light.light_specular = 0.0
		light.omni_attenuation = _attenuation
		light.distance_fade_enabled = true
		light.distance_fade_begin = _view_distance-FADE_METRES-RESAMPLE_METRES
		light.distance_fade_length = FADE_METRES
		light.distance_fade_shadow = light.distance_fade_begin
		add_child(light)
		_pool.append(light)

func _resolve_sources(profile: Dictionary, input: Dictionary) -> Array[Dictionary]:
	var emitters: Array[Dictionary] = []
	var by_placement := {}
	var classic: Dictionary = profile.classic
	var match_squared := float(profile.match_metres)**2
	for source: Dictionary in input.lights:
		if source.radius_metres <= 0: continue
		var emitter := {"id":source.id,"position":source.position,"color":Data.color(classic.color),
			"energy":float(classic.energy),"range":clampf(source.radius_metres*classic.range_scale,classic.min_metres,classic.max_metres),
			"fixture":"","fixture_distance":INF}
		if not by_placement.has(source.placement): by_placement[source.placement] = []
		by_placement[source.placement].append(emitter)
		emitters.append(emitter)
	var classic_count := emitters.size()
	var matched := 0
	var fixture_only := 0
	for fixture: Dictionary in input.fixtures:
		var rule: Dictionary = profile.fixtures.get(Data.flat_id(fixture.archive,fixture.record),{})
		if rule.is_empty(): continue
		var paired := {}
		var nearest := INF
		for emitter: Dictionary in by_placement.get(fixture.placement,[]):
			var distance: float = fixture.position.distance_squared_to(emitter.position)
			if distance > match_squared or distance > nearest: continue
			if distance == nearest and emitter.id > paired.id: continue
			paired = emitter
			nearest = distance
		if paired.is_empty():
			emitters.append({"id":fixture.id,"position":fixture.position+Vector3.UP*rule.height_metres,
				"color":Data.color(rule.color),"energy":float(rule.energy),"range":float(rule.range_metres),"fixture":fixture.id})
			fixture_only += 1
		else:
			matched += 1
			# Several flats can surround one authored light. The nearest
			# contributes its tint and energy while the RDB keeps its position/range.
			if nearest > paired.fixture_distance or (nearest == paired.fixture_distance and fixture.id > paired.fixture): continue
			paired.color = Data.color(rule.color)
			paired.energy = float(rule.energy)
			paired.fixture = fixture.id
			paired.fixture_distance = nearest
	inventory = {"classic":classic_count,"zero_radius":input.lights.size()-classic_count,"matched_flats":matched,"fixture_only":fixture_only,"sources":emitters.size()}
	return emitters

func _cell_at(position: Vector3) -> Vector3i:
	return Vector3i((position/_view_distance).floor())

func bind_view(view: RefCounted) -> void:
	# Forward+ divides depth by the camera far plane. Fit its slices to
	# the whole dungeon, independently of selection and illumination radii.
	if _cluster_depth > 0.0 and _extent.has_volume():
		_camera = view.camera
		_original_far = _camera.far
		_applied_far = _original_far
		_cluster_depth = minf(_original_far,ceilf(maxf(_cluster_depth,_extent.size.length()+DEPTH_MARGIN)))
	if _view_bias > 0:
		_forward = -view.camera.global_basis.z
		view.direction_committed.connect(update_direction)
	update_anchor(view.committed_eye)
	view.origin_committed.connect(update_anchor)

func bind_materials(materials: RefCounted, utility: Node3D) -> void:
	_materials = materials
	utility.light_activity.connect(_on_light_activity)
	_on_light_activity(scope,not utility.lights.is_empty())

func _on_light_activity(session: String, active: bool) -> void:
	if session == scope: _materials.set_fixed_lights_only(not active)

func _exit_tree() -> void:
	if _materials != null: _materials.set_fixed_lights_only(false)
	if is_instance_valid(_camera) and _camera.far == _applied_far:
		_camera.far = _original_far

func update_direction(forward: Vector3) -> void:
	var alignment := _forward.dot(forward)
	if alignment > _turn_cos: return
	_forward = forward
	if _nearby.size() > _pool.size(): _select(alignment > _snap_cos)

func update_anchor(position: Vector3) -> void:
	var moved := position.distance_squared_to(_last_sample)
	if not position.is_finite() or moved < RESAMPLE_METRES**2: return
	_last_sample = position
	# A later camera override owns its chosen projection from then on.
	if is_instance_valid(_camera) and _camera.far != _applied_far:
		_camera = null
	if is_instance_valid(_camera):
		_applied_far = _cluster_depth if _extent.has_point(position) else _original_far
		if _camera.far != _applied_far: _camera.far = _applied_far
	var centre := _cell_at(position)
	_nearby.clear()
	var radius_squared := _view_distance**2
	for x in range(-1,2):
		for y in range(-1,2):
			for z in range(-1,2):
				var bucket: Variant = _cells.get(centre+Vector3i(x,y,z))
				if bucket == null: continue
				for source: Dictionary in bucket:
					var offset: Vector3 = source.position-position
					var squared := offset.length_squared()
					if squared >= radius_squared: continue
					source.gap = sqrt(squared)-float(source.range)
					source.direction = offset.normalized()
					_nearby.append(source)
	_select(moved <= (2.0*RESAMPLE_METRES)**2)

static func _before(a: Dictionary,b: Dictionary) -> bool:
	if a.score == b.score: return a.id < b.id
	return a.score < b.score

func _select(continuous: bool) -> void:
	# Retain the nearest lit volumes, penalizing only the gap outside them.
	# A light containing the eye keeps its full priority even directly behind it.
	var ranked: Array[Dictionary] = []
	var limit := _pool.size()
	var crowded := _nearby.size() > limit and _view_bias > 0.0
	var retained := _active if _pending.is_empty() else _pending
	for source: Dictionary in _nearby:
		var score: float = source.gap
		if crowded and score > 0.0:
			score *= 1.0 + _view_bias*(1.0-clampf(_forward.dot(source.direction),0.0,1.0))
		if retained.has(source.id): score -= RETAIN_METRES
		source.score = score
		if ranked.size() == limit:
			if not _before(source,ranked.back()): continue
			ranked.pop_back()
		ranked.insert(ranked.bsearch_custom(source,_before),source)
	# Retarget from the lights actually on screen. Entry, jumps and fast
	# reversals must show the new view immediately, including during restore.
	_pending.clear()
	for index in ranked.size():
		var source: Dictionary = ranked[index]
		_pending[source.id] = {"source":source,"shadow":index < _shadow_limit}
	_apply(0.0 if continuous and _swap_seconds > 0.0 and is_inside_tree() else 1.0)

func _process(delta: float) -> void:
	_apply(minf(1.0,2.0*delta/_swap_seconds))

func _apply(step: float) -> void:
	# Each half uses the same slot. Retire the old contribution before
	# admitting the new one, so neither light nor shadow budgets can overflow.
	var blending := false
	for id: String in _active.keys():
		if _pending.has(id): continue
		var light: OmniLight3D = _active[id]
		light.shadow_enabled = false
		if step < 1.0:
			light.light_energy = maxf(0.0,light.light_energy-step*float(light.get_meta("energy")))
			if light.light_energy > 0.0:
				blending = true
				continue
		light.hide()
		_active.erase(id)
	var free_at := 0
	for id: String in _pending:
		var source: Dictionary = _pending[id].source
		if not _active.has(id):
			while free_at < _pool.size() and _pool[free_at].visible: free_at += 1
			if free_at == _pool.size(): continue
			var light := _pool[free_at]
			light.position = source.position
			light.light_color = source.color
			light.light_energy = 0.0
			light.omni_range = source.range
			light.set_meta("source",source.id)
			light.set_meta("fixture",source.fixture)
			light.set_meta("energy",source.energy)
			light.show()
			_active[id] = light
		var light: OmniLight3D = _active[id]
		if light.shadow_enabled != _pending[id].shadow: light.shadow_enabled = _pending[id].shadow
		var energy := float(source.energy)
		if not is_equal_approx(light.light_energy,energy):
			var next := minf(energy,light.light_energy+step*energy)
			light.light_energy = next
			if next < energy: blending = true
	if not blending: _pending.clear()
	set_process(blending)
