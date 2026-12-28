extends RefCounted
## Keep the pre-map traversal fingerprint for stock streets. Fill cosmetic
## slots with the original bundled values, never with the current mod's
## spelling. Only the data adapter supplies these defaults. No game read or
## naming operation uses a compatibility value.
const Registry = preload("res://scripts/data/definition_registry.gd")
var _banks := {}
var _signs := {}

func remember(source: PackedByteArray) -> void:
	var doc: Variant = JSON.parse_string(source.get_string_from_utf8())
	if not doc is Dictionary or not doc.get("entries") is Array: return
	for entry: Variant in doc.entries:
		if not entry is Dictionary or not entry.get("value") is Dictionary: continue
		var v: Dictionary = entry.value
		if v.get("building_rules") is Dictionary: _banks = v.building_rules
		if v.get("kind")!="settlement" or not v.get("buildings") is Array: continue
		for b: Variant in v.buildings:
			if b is Dictionary and b.has_all(["placement","building","name"]):
				_signs[[v.get("site"),b.placement,b.building]] = b.name.get("previous","") if b.name is Dictionary else b.name

func rules(value: Dictionary) -> Dictionary:
	var copy := value.duplicate(true)
	copy.erase("recipes")
	for key in ["prefix","tavern","bank","title","redguard_regions","residence"]:
		copy[key] = _banks.get(key,"")
	for id: String in copy.types:
		var original: Dictionary = _banks.get("types",{}).get(id,{})
		for field in ["name","suffix"]: copy.types[id][field] = original.get(field,"")
	for id: String in copy.overrides.keys():
		copy.overrides[id].erase("name")
		if copy.overrides[id].is_empty(): copy.overrides.erase(id)
	return copy

func crossing(row: Dictionary) -> Dictionary:
	var record := Registry.persistence_record(row)
	var v: Dictionary = record.value
	# Rates, visuals and future weather draws do not change a doorway.
	# Exclude their leaf provenance too, including a new loose contributor.
	if v.has("travel") or v.has("civilians") or v.has("placed"):
		v.erase("travel")
		# A new name-only file changes the record winner and contributors
		# as well as its value. Keep the winning provenance of the crossing
		# fields only. DATA retains the complete publication for diagnostics.
		v.erase("civilians")
		v.erase("placed")
		for field: String in record.fields.keys():
			if field.get_slice(".",0) in ["civilians","placed","travel"]: record.fields.erase(field)
		var sources: Array = record.fields.values()
		record.contributors = record.contributors.filter(func(source): return source in sources)
		record.winner = record.contributors.back()
	if v.has("building_rules"): v.building_rules = rules(v.building_rules)
	if v.get("kind")=="settlement":
		for b: Dictionary in v.buildings: b.name = _signs.get([v.site,b.placement,b.building],"")
	return record

static func geography(row: Dictionary) -> Dictionary:
	var record := Registry.persistence_record(row)
	record.value.data.erase("map_text")
	return record
