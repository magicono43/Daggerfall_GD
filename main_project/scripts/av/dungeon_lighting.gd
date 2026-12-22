extends Node3D
## View-local presentation rebuilt from the committed layout on entry and load.
## All nearby emitters by default. Only committed movement changes membership.
const Data = preload("res://scripts/data/dungeon_lighting.gd")
const RESAMPLE_METRES := 0.75
const FADE_METRES := 5.0
# On PH a bounded shortlist is cheaper than sorting every candidate for
# the original v1 cap range. Larger caps use a single sort on overflow.
const SHORTLIST_MAX := 24
# Reserve space beyond the full layout diagonal for props, movement and
# camera offsets. Even a 64 × 64 m corner-pivoted billboard fits inside it.
const DEPTH_MARGIN := 128.0

var scope := ""
var _cells := {}
var _active := {}
var _pool: Array[OmniLight3D] = []
var _last_sample := Vector3.INF
var _light_limit := 0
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

func prepare(profile: Dictionary, input: Dictionary) -> void:
	scope = input.session
	_view_distance = profile.view_distance
	_cluster_depth = profile.get("cluster_depth_metres",0.0)
	_extent = input.get("extent",AABB())
	_light_limit = int(profile.get("light_limit",0))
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

func _new_light() -> OmniLight3D:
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
	return light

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

func update_anchor(position: Vector3) -> void:
	position -= self.position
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
	var radius_squared := _view_distance**2
	var wanted := {}
	# Stock has neither cap nor shadows. Only a mod that needs a nearest
	# subset pays for ranking. Never size a collection from an authored cap.
	var rank_count := _light_limit if _light_limit > 0 else _shadow_limit
	var nearest: Array[Dictionary] = []
	for x in range(-1,2):
		for y in range(-1,2):
			for z in range(-1,2):
				var bucket: Variant = _cells.get(centre+Vector3i(x,y,z))
				if bucket == null: continue
				for source: Dictionary in bucket:
					var squared := position.distance_squared_to(source.position)
					if squared >= radius_squared: continue
					if _light_limit == 0: wanted[source.id] = source
					if rank_count == 0: continue
					source.squared = squared
					if rank_count > SHORTLIST_MAX:
						nearest.append(source)
						continue
					if nearest.size() == rank_count:
						if not _closer(source,nearest.back()): continue
						nearest.pop_back()
					nearest.insert(nearest.bsearch_custom(source,_closer),source)
	if _light_limit > 0:
		# Repeated sorted insertion scales quadratically for large mod caps.
		if _light_limit > SHORTLIST_MAX and (nearest.size() > _light_limit or _shadow_limit > 0):
			nearest.sort_custom(_closer)
			if nearest.size() > _light_limit: nearest.resize(_light_limit)
		for source: Dictionary in nearest: wanted[source.id] = source
	_apply(wanted,nearest)

static func _closer(a: Dictionary, b: Dictionary) -> bool:
	if a.squared == b.squared: return a.id < b.id
	return a.squared < b.squared

func _apply(wanted: Dictionary, nearest: Array[Dictionary]) -> void:
	# Grow only to peak simultaneous local demand. Retain each binding until
	# its source leaves the set. Reuse hidden nodes before adding another.
	for id: String in _active.keys():
		if wanted.has(id): continue
		var light: OmniLight3D = _active[id]
		light.hide()
		light.shadow_enabled = false
		_active.erase(id)
	var free_at := 0
	for id: String in wanted:
		if not _active.has(id):
			while free_at < _pool.size() and _pool[free_at].visible: free_at += 1
			var light := _new_light() if free_at == _pool.size() else _pool[free_at]
			var source: Dictionary = wanted[id]
			light.position = source.position
			light.light_color = source.color
			light.light_energy = source.energy
			light.omni_range = source.range
			light.set_meta("source",id)
			light.set_meta("fixture",source.fixture)
			light.show()
			_active[id] = light
		if _shadow_limit > 0:
			var light: OmniLight3D = _active[id]
			var shadow: bool = nearest[0].id == id or (_shadow_limit > 1 and nearest.size() > 1 and nearest[1].id == id)
			if light.shadow_enabled != shadow: light.shadow_enabled = shadow
