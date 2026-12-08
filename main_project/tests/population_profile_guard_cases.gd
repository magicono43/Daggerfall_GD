extends SceneTree
## Durable DATA policy used by WORLD; installation location is not content.
const Registry = preload("res://scripts/data/definition_registry.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
func _init() -> void:
	var source := {"provider":"flight.review","file":"population.json","version":"1.0.0","root":"C:/first/Mods/FlightReview","token":"first-publication"}
	var record := {"identity":{"package":"flight.review","record":"flight-population"},"value":{"candidates":[{"archetype":"dungeon-bat","weight":1}]},"winner":source.duplicate(true),"fields":{"candidates":source.duplicate(true)},"contributors":[source.duplicate(true)]}
	var original := record.duplicate(true)
	var failures := []
	var before := Hash.digest(Registry.persistence_record(record))
	if record != original: failures.append("projection changed source diagnostics")
	var detached := Registry.persistence_record(record)
	detached.value.candidates[0].weight = 99
	if record.value.candidates[0].weight != 1: failures.append("projection is not detached")
	for origin: Dictionary in [record.winner,record.fields.candidates,record.contributors[0]]:
		origin.root = "D:/moved/Mods/FlightReview"; origin.token = "another-publication"
	if before != Hash.digest(Registry.persistence_record(record)): failures.append("identical relocated content differs")
	for field: String in ["provider","file","version"]:
		var changed := record.duplicate(true); changed.fields.candidates[field] += "-changed"
		if before == Hash.digest(Registry.persistence_record(changed)): failures.append("field precedence lost "+field)
	var changed := record.duplicate(true); changed.value.candidates[0].weight = 2
	if before == Hash.digest(Registry.persistence_record(changed)): failures.append("changed policy accepted")
	print(JSON.stringify({"suite":"population-profile-guard","checks":7,"ok":failures.is_empty(),"failures":failures}))
	quit(0 if failures.is_empty() else 1)
