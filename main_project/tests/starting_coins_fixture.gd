extends RefCounted
## Existing source-loot/equipment courses deliberately isolate their old roster.
## The kit-focus course separately exercises the unmodified starting purse.
static func source_only(host: Control) -> void:
	var value: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry.json")).entries[0].value
	value.requirements.possessions.erase("coins")
	for outfit: Dictionary in value.outfits: outfit.kit.erase("coins")
	var path: String = host.controller.mods.root.path_join("Overrides/source-only-kit.json")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify({"domain":"session.scenarios","path":"catalog","operation":"patch","entries":[{"id":"privateers-hold-geometry","value":{"requirements":value.requirements,"outfits":value.outfits}}]})); file.close()
