extends "res://scripts/data/layout_inputs.gd"
## Same DATA owner/validators/override precedence, with the shipping M2 layout.
func bundled_contributions() -> Array:
	var contributions: Array = super.bundled_contributions()
	contributions.append({"root":"res://content/scenarios","file":"m2_layout.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/scenarios/m2_layout.json")})
	contributions.append({"root":"res://content/scenarios","file":"ph_geometry_layout.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/scenarios/ph_geometry_layout.json")})
	return contributions
