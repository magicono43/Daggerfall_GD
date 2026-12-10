extends RefCounted
## Detached current source projection. No cached capabilities or activation replay.
const Profiles = preload("res://scripts/magic/traversal_profiles.gd")
static func capabilities(timed: RefCounted, actor: String) -> Dictionary:
	return from_records(timed._states.get(actor,{}))
static func from_records(records: Dictionary) -> Dictionary:
	var result := {"slow_fall":false,"slow_fall_speed":100.0,"levitation":false,"levitation_speed":0.0,"water_walking":false,"water_breathing":false,"breath_end":"preserve","sources":{}}
	var ids: Array = preload("res://scripts/magic/timed_effects.gd").effective_ids(records)
	ids.sort_custom(func(a,b): return int(records[a].order) < int(records[b].order))
	for id: String in ids:
		var r: Dictionary = records[id]
		if r.model.action not in Profiles.ACTIONS: continue
		result.sources[id] = r.model.action
		match r.model.action:
			"slow-fall":
				result.slow_fall = true
				result.slow_fall_speed = minf(result.slow_fall_speed,float(r.model.traversal.speed))
			"levitation":
				result.levitation = true
				result.levitation_speed = maxf(result.levitation_speed,float(r.model.traversal.speed))
			"water-walking": result.water_walking = true
			"water-breathing":
				if not result.water_breathing: result.breath_end = r.model.traversal.reserve
				result.water_breathing = true
	return result
