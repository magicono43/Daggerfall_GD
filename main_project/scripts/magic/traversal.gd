extends RefCounted
## Detached current source projection rebuilt at timed publication and restore.
const Profiles = preload("res://scripts/magic/traversal_profiles.gd")
static func capabilities(timed: RefCounted, actor: String) -> Dictionary:
	return timed.traversal_for(actor)
static func from_records(records: Dictionary) -> Dictionary:
	var result := {"climbing":false,"jumping":false,"slow_fall":false,"slow_fall_speed":100.0,"levitation":false,"levitation_speed":0.0,"water_walking":false,"water_breathing":false,"breath_end":"preserve","sources":{}}
	if records.is_empty(): return result
	var ids: Array = preload("res://scripts/magic/timed_effects.gd").effective_ids(records)
	ids.sort_custom(func(a,b): return int(records[a].order) < int(records[b].order))
	for id: String in ids:
		var r: Dictionary = records[id]
		if r.model.action not in Profiles.ACTIONS: continue
		result.sources[id] = r.model.action
		match r.model.action:
			"climbing", "jumping": result[r.model.action] = true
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
