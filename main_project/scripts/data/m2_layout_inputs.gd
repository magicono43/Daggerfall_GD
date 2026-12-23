extends "res://scripts/data/layout_inputs.gd"
## Same DATA owner/validators/override precedence, with the shipping M2 layout.
func _generate_baseline(direct: bool, cache: RefCounted = null) -> Array:
	var contributions: Array = super._generate_baseline(direct,cache)
	contributions.append({"root":"res://content/scenarios","file":"m2_layout.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/scenarios/m2_layout.json")})
	contributions.append({"root":"res://content/scenarios","file":"ph_geometry_layout.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/scenarios/ph_geometry_layout.json")})
	contributions.append({"root":"res://content/scenarios","file":"gothway_layout.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/scenarios/gothway_layout.json")})
	return contributions
