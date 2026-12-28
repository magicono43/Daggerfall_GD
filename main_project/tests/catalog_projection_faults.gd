extends RefCounted
## The stock coverage check and the validator course use this same dispatch table.
const MUSIC := "av.dungeon-music"
const PLAYLISTS := MUSIC+":playlists"
const TRACK_SOURCE := {"provider":"probe.music","file":"tracks.json","token":"probe-missing-track"}

static func cases() -> Dictionary:
	return {
		"layout.inputs": _remove_geography,
		"faction-quest.inputs": _quest_reference,
		"loc.automap": _automap,
		"geography.inputs": _remove_geography,
		"readables.works": _map_rule,
		"world.variants": _variant,
		"world.arrivals": _remove_geography,
		"world.terrain": _remove_geography,
		"av.world-presentation": _exterior,
		"rule.holidays": _holiday,
		"npc.archetypes": _slot,
		"session.scenarios": _scenario,
		"npc.relevance": _remove.bind("npc.archetypes:catalog"),
		"time.rest": _remove.bind("npc.archetypes:catalog"),
		"combat.archery": _remove.bind("item.equipment:profiles"),
		"av.local-audio": _audio,
		MUSIC: _music,
		"magic.definitions": _holy_site,
		"magic.timed": _remove.bind("magic.definitions:catalog"),
		"magic.casting": _remove.bind("magic.casting:profiles"),
		"magic.health": _remove.bind("magic.health:profiles"),
		"av.spells": _remove.bind("av.spells:profiles"),
		"npc.spellcasting": _remove.bind("npc.spellcasting:profiles"),
	}

static func fault(resources: Dictionary, domain: String) -> Dictionary:
	var changed := resources.duplicate()
	cases()[domain].call(changed)
	return changed

static func _remove(changed: Dictionary, key: String) -> void:
	changed.erase(key)

static func _exterior(changed: Dictionary) -> void:
	var row: Dictionary = _copy_records(changed,"av.world-presentation:catalog")["exterior-ocean"]
	row.value.erase("category")
	row.value.region = "packs/classic#missing"
	row.fields.region = {"provider":"probe.art","file":"missing.json","token":"art-region"}

static func _quest_reference(changed: Dictionary) -> void:
	var record: Dictionary = _copy_records(changed,"faction-quest.inputs:packs/dfu")["quest-001"]
	record.value.data.text = "Quest: __DEMO02\nQRC:\nQBN:\nhas item missing 1"
	record.value.data.line_count = 4
	record.fields.data = {"provider":"test.quest","file":"broken.json"}

static func _remove_geography(changed: Dictionary) -> void:
	for key: String in changed.keys():
		if key.begins_with("geography.inputs:"): changed.erase(key)

static func _variant(changed: Dictionary) -> void:
	var missing := "packs/classic#missing"
	var target := {"scope":"location-layout","location":missing,"layout":missing}
	var record := {"identity":{"domain":"world.variants","record":"broken"},
		"winner":{"provider":"probe.mod","file":"broken.json"},
		"value":{"kind":"variant","target":target,"alternate":missing}}
	changed["world.variants:packs/probe"] = {"domain":"world.variants","path":"packs/probe","records":{"broken":record}}

static func _copy_records(changed: Dictionary, key: String) -> Dictionary:
	changed[key] = changed[key].duplicate(true)
	return changed[key].records

static func _holy_site(changed: Dictionary) -> void:
	var row: Dictionary = _copy_records(changed,"magic.definitions:catalog")["career-passives"]
	row.value.holy_interiors = ["packs/classic#missing"]
	row.fields.holy_interiors = {"provider":"test.career","file":"holy.json","token":"test-missing-holy-site"}

static func _holiday(changed: Dictionary) -> void:
	var records := _copy_records(changed,"rule.holidays:annual")
	records[records.keys()[0]].value.regions = ["packs/classic#missing"]

static func _map_rule(changed: Dictionary) -> void:
	var row: Dictionary = _copy_records(changed,"readables.works:catalog")["map-stock"]
	row.value.fixed = "packs/classic#missing"
	row.fields.fixed = {"provider":"test.reading","file":"map.json","token":"test-missing-site"}

static func _slot(changed: Dictionary) -> void:
	for record: Dictionary in _copy_records(changed,"npc.archetypes:catalog").values():
		if record.value.kind == "slot":
			record.value.layout = "packs/classic#missing"
			break

static func _scenario(changed: Dictionary) -> void:
	var records := _copy_records(changed,"session.scenarios:catalog")
	records[records.keys()[0]].value.layout = "packs/classic#missing"

static func _automap(changed: Dictionary) -> void:
	var row: Dictionary = _copy_records(changed,"loc.automap:profiles")["default"]
	row.value.art.frame = "missing-map-frame"
	row.fields.art = {"provider":"test.automap","token":"test-frame-reference"}

static func _audio(changed: Dictionary) -> void:
	var row: Dictionary = _copy_records(changed,"av.local-audio:dungeon-scenery")["flat-210-1"]
	row.value.sound = {"provider":"test.audio","key":"missing"}
	row.fields.sound = {"provider":"test.audio","token":"test-audio-reference"}

static func _music(changed: Dictionary) -> void:
	var row: Dictionary = _copy_records(changed,PLAYLISTS).dungeon
	row.value.tracks = ["song.missing"]
	row.fields.tracks = TRACK_SOURCE.duplicate()
