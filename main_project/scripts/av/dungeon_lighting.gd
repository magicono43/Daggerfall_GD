extends Node3D
## View-local presentation rebuilt from the committed layout on entry and load.
## Only a bounded pool reaches the renderer. MOVE only supplies a view anchor.
const Data = preload("res://scripts/data/dungeon_lighting.gd")
const RESAMPLE_METRES := 0.75
const FADE_METRES := 5.0
const RETAIN_METRES := 1.0

var scope := ""
var _cells := {}
var _active := {}
var _pool: Array[OmniLight3D] = []
var _last_sample := Vector3.INF
var _view_distance := 0.0
var _shadow_limit := 0
var _attenuation := 1.0
var inventory := {}

func prepare(profile: Dictionary, input: Dictionary) -> void:
	scope = input.session
	_view_distance = profile.view_distance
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

func update_anchor(position: Vector3) -> void:
	if not position.is_finite() or position.distance_squared_to(_last_sample) < RESAMPLE_METRES**2: return
	_last_sample = position
	var centre := _cell_at(position)
	var nearby: Array[Dictionary] = []
	for x in range(-1,2):
		for y in range(-1,2):
			for z in range(-1,2):
				var bucket: Variant = _cells.get(centre+Vector3i(x,y,z))
				if bucket == null: continue
				for source: Dictionary in bucket:
					var distance: float = position.distance_squared_to(source.position)
					if distance >= _view_distance**2: continue
					# Rank by the distance to the lit volume. Retaining a small
					# margin for current sources avoids ties churning pool slots.
					var score := sqrt(distance)-float(source.range)
					if _active.has(source.id): score -= RETAIN_METRES
					nearby.append({"source":source,"score":score})
	nearby.sort_custom(func(a: Dictionary,b: Dictionary):
		if a.score == b.score: return a.source.id < b.source.id
		return a.score < b.score)
	var selected := {}
	for index in mini(nearby.size(),_pool.size()):
		var source: Dictionary = nearby[index].source
		selected[source.id] = {"source":source,"shadow":index < _shadow_limit}
	for id: String in _active.keys():
		if selected.has(id): continue
		_active[id].hide()
		_active.erase(id)
	var free_at := 0
	for id: String in selected:
		if not _active.has(id):
			while _pool[free_at].visible: free_at += 1
			var light := _pool[free_at]
			var source: Dictionary = selected[id].source
			light.position = source.position
			light.light_color = source.color
			light.light_energy = source.energy
			light.omni_range = source.range
			light.set_meta("source",source.id)
			light.set_meta("fixture",source.fixture)
			light.show()
			_active[id] = light
		var light: OmniLight3D = _active[id]
		if light.shadow_enabled != selected[id].shadow: light.shadow_enabled = selected[id].shadow
