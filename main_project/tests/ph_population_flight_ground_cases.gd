extends "res://tests/ph_population_performance_cases.gd"
## Exact original 32-resident control under the new production composition.
func before_population_prepare(_fixture: Dictionary) -> bool:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry_layout.json")).entries[0].value.data
	for source: Dictionary in data.population.sources:
		if source.selection.id == "dungeon-bat":
			source.selection = {"kind":"excluded","id":"classic-giant-bat","pending":["flying"]}
			source.support.erase("flying_centre_y")
	write(host.controller.mods.root.path_join("Overrides/flight-ground-control.json"),JSON.stringify({"domain":"layout.inputs","path":"packs/ph","operation":"patch","entries":[{"id":"privateers-hold","value":{"data":data}}]}))
	return true
